--!strict
-- World Boss (design spec section 7c). Spawns at the start of every boss
-- slot (:00 and :30 UTC, every 15 min during the Luck Storm) on every server.
-- Equipped pets of players in the arena hit it every tick. Rewards go to
-- everyone with enough damage or time in the arena; a failed fight still pays.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ActiveGame = require(Shared.ActiveGame)
local Clock = require(Shared.Clock)
local MapTags = require(Shared.MapTags)
local Types = require(Shared.Types)
local Events = require(script.Parent.Parent.Events)
local Net = require(script.Parent.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)
local Economy = require(script.Parent.Economy)
local Pets = require(script.Parent.Pets)
local LiveEvents = require(script.Parent.LiveEvents)

local TICK = 0.5

local cfg = ActiveGame.worldBoss

local WorldBoss = {}

type Fight = {
	boss: Types.BossDef,
	slot: number,
	hp: number,
	maxHp: number,
	endsAt: number,
	damageBy: { [Player]: number },
	timeIn: { [Player]: number },
}

local fight: Fight? = nil
local lastSlot = -1
local random = Random.new()

local areaOrder: { [string]: number } = {}
local areaHp: { [string]: number } = {}
for _, area in ActiveGame.areas do
	areaOrder[area.id] = area.order
	areaHp[area.id] = area.baseHp
end

local function interval(): number
	return if LiveEvents.isStorm() then cfg.stormIntervalSeconds else cfg.intervalSeconds
end

local function arenaCenter(): Vector3?
	for _, arena in CollectionService:GetTagged(MapTags.BossArena) do
		if arena:IsA("Model") then
			return arena:GetPivot().Position
		elseif arena:IsA("BasePart") then
			return arena.Position
		end
	end
	return nil
end

local function inArena(player: Player, center: Vector3): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil
		and root:IsA("BasePart")
		and (root.Position - center).Magnitude <= cfg.arenaRadius
end

local function highestAreaOf(profile: Types.PlayerProfile): string
	local best, bestOrder = ActiveGame.areas[1].id, 0
	for _, id in profile.unlockedAreas do
		local order = areaOrder[id] or 0
		if order > bestOrder then
			best, bestOrder = id, order
		end
	end
	return best
end

local function state()
	local now = os.time()
	local _, _, nextAt = Clock.slot(now, interval())
	local f = fight
	return {
		nextAt = nextAt,
		active = f ~= nil,
		bossId = if f then f.boss.id else nil,
		hp = if f then f.hp else nil,
		maxHp = if f then f.maxHp else nil,
		endsAt = if f then f.endsAt else nil,
	}
end

-- The boss for a slot is the tier matching the highest area any player in
-- the server has unlocked; ties between bosses of one tier rotate per slot.
local function pickBoss(slot: number, highestOrder: number): Types.BossDef?
	local bestOrder = 0
	for _, boss in cfg.bosses do
		local order = areaOrder[boss.tierAreaId] or 0
		if order <= highestOrder and order > bestOrder then
			bestOrder = order
		end
	end
	local tier = {}
	for _, boss in cfg.bosses do
		if (areaOrder[boss.tierAreaId] or 0) == bestOrder then
			table.insert(tier, boss)
		end
	end
	if #tier == 0 then
		return cfg.bosses[1]
	end
	return tier[Clock.rotate(ActiveGame.id, "boss", #tier, slot)]
end

local function start(slot: number)
	local count = 0
	local highest = 1
	local highestArea = ActiveGame.areas[1].id
	for _, player in Players:GetPlayers() do
		local profile = PlayerData.get(player)
		if profile then
			count += 1
			local area = highestAreaOf(profile)
			if (areaOrder[area] or 0) > highest then
				highest = areaOrder[area]
				highestArea = area
			end
		end
	end
	local boss = pickBoss(slot, highest)
	if not boss then
		return
	end
	-- HP scales up only if players are past the boss's tier (e.g. a pool
	-- with fewer bosses than areas), and with player count.
	local scale = math.max(1, (areaHp[highestArea] or 1) / (areaHp[boss.tierAreaId] or 1))
	local hp = boss.baseHp * scale * (1 + cfg.hpPerExtraPlayer * math.max(count - 1, 0))
	fight = {
		boss = boss,
		slot = slot,
		hp = hp,
		maxHp = hp,
		endsAt = os.time() + cfg.maxFightSeconds,
		damageBy = {},
		timeIn = {},
	}
end

local function rollDrops(player: Player, boss: Types.BossDef)
	for _, drop in boss.drops do
		if drop.chance > 0 and random:NextNumber() < 1 / drop.chance then
			local profile = PlayerData.get(player)
			if profile and Pets.hasRoom(player, profile, 1) then
				local pet = Pets.add(player, { petId = drop.petId, huge = drop.huge == true })
				if pet then
					Net.fireAll("Announce", player.DisplayName, pet)
				end
			end
		end
	end
end

local function finish(f: Fight, killed: boolean)
	fight = nil
	local total = 0
	for _, dmg in f.damageBy do
		total += dmg
	end
	-- Top 3 by damage get bonus gems.
	local ranked = {}
	for player, dmg in f.damageBy do
		table.insert(ranked, { player = player, dmg = dmg })
	end
	table.sort(ranked, function(a, b)
		return a.dmg > b.dmg
	end)
	local top: { [Player]: boolean } = {}
	for i = 1, math.min(3, #ranked) do
		top[ranked[i].player] = true
	end

	local share = if killed then 1 else cfg.failRewardShare
	local rewards = f.boss.rewards
	local seen: { [Player]: boolean } = {}
	local function consider(player: Player)
		if seen[player] or player.Parent ~= Players then
			return
		end
		seen[player] = true
		local dmgShare = if total > 0 then (f.damageBy[player] or 0) / total else 0
		local eligible = dmgShare >= cfg.participationMinDamageShare
			or (f.timeIn[player] or 0) >= cfg.participationMinSeconds
		if not eligible then
			return
		end
		local gemMult = if top[player] then cfg.topDamageGemMultiplier else 1
		Economy.add(player, "Gems", math.floor(rewards.gems * share * gemMult), "WorldBoss", false)
		Economy.add(
			player,
			"TraitShards",
			math.floor(rewards.traitShards * share),
			"WorldBoss",
			false
		)
		if rewards.voidShards then
			Economy.add(
				player,
				"VoidShards",
				math.floor(rewards.voidShards * share),
				"WorldBoss",
				false
			)
		end
		if killed then
			rollDrops(player, f.boss)
			Events.BossDefeated:Fire(player, f.boss.id)
		end
	end
	for player in f.damageBy do
		consider(player)
	end
	for player in f.timeIn do
		consider(player)
	end
	Net.fireAll("Notify", "WorldBossEnded", f.boss.id, killed)
end

local function tick(f: Fight, center: Vector3)
	for _, player in Players:GetPlayers() do
		local profile = PlayerData.get(player)
		if profile and inArena(player, center) then
			if not f.timeIn[player] then
				f.timeIn[player] = 0
				Events.BossJoined:Fire(player, f.boss.id)
			end
			f.timeIn[player] += TICK
			local dmg = 0
			for _, pet in Pets.equipped(profile) do
				local trait = pet.trait and Pets.traitsById[pet.trait]
				dmg += Pets.power(pet) * TICK * (1 + (if trait
					then trait.effect.bossDamage or 0
					else 0))
			end
			dmg = math.min(dmg, f.hp)
			if dmg > 0 then
				f.hp -= dmg
				f.damageBy[player] = (f.damageBy[player] or 0) + dmg
				Events.BossDamaged:Fire(player, f.boss.id, dmg)
			end
			if f.hp <= 0 then
				return
			end
		end
	end
end

function WorldBoss.init()
	PlayerData.Loaded:Connect(function(player)
		Net.fire("Notify", player, "WorldBoss", state())
	end)
	Players.PlayerRemoving:Connect(function(player)
		local f = fight
		if f then
			f.damageBy[player] = nil
			f.timeIn[player] = nil
		end
	end)
end

function WorldBoss.start()
	local warned = -1
	local lastBroadcast = 0
	while true do
		task.wait(TICK)
		local now = os.time()
		local slot, _, nextAt = Clock.slot(now, interval())
		if slot ~= lastSlot then
			if lastSlot ~= -1 and fight == nil then
				start(slot)
			end
			lastSlot = slot
		end
		if nextAt - now <= cfg.warnSeconds and warned ~= slot then
			warned = slot
			Net.fireAll("Notify", "WorldBossWarning", nextAt)
		end
		local f = fight
		local center = arenaCenter()
		if f and center then
			tick(f, center)
			if f.hp <= 0 then
				finish(f, true)
			elseif now >= f.endsAt then
				finish(f, false)
			end
		end
		if os.clock() - lastBroadcast >= 1 then
			lastBroadcast = os.clock()
			Net.fireAll("Notify", "WorldBoss", state())
		end
	end
end

return WorldBoss
