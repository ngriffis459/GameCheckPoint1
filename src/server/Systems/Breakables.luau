--!strict
-- The core earning loop (design spec section 2). The server owns every
-- breakable; equipped pets deal damage on a 0.5 s tick; rewards are split by
-- damage share. Clients get batched spawn/hp/despawn updates and only send
-- FocusBreakable(id) as intent.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ActiveGame = require(Shared.ActiveGame)
local Guard = require(Shared.Util.Guard)
local MapTags = require(Shared.MapTags)
local Types = require(Shared.Types)
local Events = require(script.Parent.Parent.Events)
local Net = require(script.Parent.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)
local Buffs = require(script.Parent.Buffs)
local Economy = require(script.Parent.Economy)
local Pets = require(script.Parent.Pets)

type Profile = Types.PlayerProfile

local REGION_TAG = MapTags.BreakableRegion
local TICK = 0.5
local BATCH_INTERVAL = 0.2
local FOCUS_RANGE = 60
local AUTO_RANGE = 40
local SPAWN_INTERVAL = 1
local MAX_ID = 2 ^ 30
local GIANT_MIN_SHARE = 0.01

export type Breakable = {
	id: number,
	kind: Types.BreakableKind,
	areaId: string,
	position: Vector3,
	hp: number,
	maxHp: number,
	damageBy: { [Player]: number },
}

local Breakables = {}

local defsByKind: { [string]: Types.BreakableDef } = {}
local spawnTable: { Types.BreakableDef } = {}
local spawnTotal = 0
for _, def in ActiveGame.breakables do
	defsByKind[def.kind] = def
	if def.spawnWeight > 0 then
		table.insert(spawnTable, def)
		spawnTotal += def.spawnWeight
	end
end

local areasById: { [string]: Types.AreaDef } = {}
for _, area in ActiveGame.areas do
	areasById[area.id] = area
end

local random = Random.new()
local alive: { [number]: Breakable } = {}
local aliveCount: { [string]: number } = {}
local nextId = 1
local focus: { [Player]: number } = {}
local spawnMultiplier: { [string]: number } = {}

-- Area-wide spawn rate boost (e.g. Geode Burst weather), set by LiveEvents.
function Breakables.setSpawnMultiplier(areaId: string, mult: number)
	spawnMultiplier[areaId] = mult
end

-- Pending client updates, flushed every BATCH_INTERVAL.
local pendingSpawns: { { any } } = {}
local pendingHp: { [number]: number } = {}
local pendingDespawns: { number } = {}

local function characterPosition(player: Player): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function regionsFor(areaId: string): { BasePart }
	local list = {}
	for _, inst in CollectionService:GetTagged(REGION_TAG) do
		if inst:IsA("BasePart") and inst:GetAttribute("AreaId") == areaId then
			table.insert(list, inst)
		end
	end
	return list
end

local function randomPointOn(part: BasePart): Vector3
	local size = part.Size
	local offset = Vector3.new(
		(random:NextNumber() - 0.5) * size.X,
		size.Y / 2,
		(random:NextNumber() - 0.5) * size.Z
	)
	return part.CFrame:PointToWorldSpace(offset)
end

-- Spawns one breakable of a kind in an area. Returns nil without a region.
function Breakables.spawn(areaId: string, kind: Types.BreakableKind): Breakable?
	local def = defsByKind[kind]
	local area = areasById[areaId]
	local regions = regionsFor(areaId)
	if not def or not area or #regions == 0 then
		return nil
	end
	local id = nextId
	nextId = if nextId >= MAX_ID then 1 else nextId + 1
	local hp = area.baseHp * def.hpMultiplier
	local b: Breakable = {
		id = id,
		kind = kind,
		areaId = areaId,
		position = randomPointOn(regions[random:NextInteger(1, #regions)]),
		hp = hp,
		maxHp = hp,
		damageBy = {},
	}
	alive[id] = b
	aliveCount[areaId] = (aliveCount[areaId] or 0) + 1
	table.insert(pendingSpawns, { id, kind, areaId, b.position, hp })
	return b
end

function Breakables.isAlive(id: number): boolean
	return alive[id] ~= nil
end

local function pickKind(): Types.BreakableKind
	local pick = random:NextNumber() * spawnTotal
	for _, def in spawnTable do
		pick -= def.spawnWeight
		if pick < 0 then
			return def.kind
		end
	end
	return spawnTable[1].kind
end

local function despawn(b: Breakable)
	alive[b.id] = nil
	aliveCount[b.areaId] = math.max((aliveCount[b.areaId] or 1) - 1, 0)
	pendingHp[b.id] = nil
	table.insert(pendingDespawns, b.id)
end

local function rollPotion(def: Types.BreakableDef): string?
	if not def.potionTable or not def.potionChance or random:NextNumber() >= def.potionChance then
		return nil
	end
	local total = 0
	for _, entry in def.potionTable do
		total += entry.weight
	end
	local pick = random:NextNumber() * total
	for _, entry in def.potionTable do
		pick -= entry.weight
		if pick < 0 then
			return entry.buffId
		end
	end
	return nil
end

local function reward(b: Breakable)
	local def = defsByKind[b.kind]
	local area = areasById[b.areaId]
	local coins = area.baseCoins * def.coinMultiplier
	local total = 0
	for _, dmg in b.damageBy do
		total += dmg
	end
	for player, dmg in b.damageBy do
		if player.Parent == Players and total > 0 then
			local share = dmg / total
			local giant = b.kind == "GiantChest"
			if not giant or share >= GIANT_MIN_SHARE then
				-- Giant Chest: full reward to every contributor (the social moment).
				local portion = if giant then 1 else share
				Economy.add(player, "Coins", coins * portion, "Breakable")
				if def.gems and random:NextNumber() < def.gemChance then
					Economy.add(
						player,
						"Gems",
						math.max(1, math.floor(def.gems * portion + 0.5)),
						"Breakable",
						false
					)
				end
				local potion = rollPotion(def)
				if potion then
					Buffs.grant(player, potion)
				end
				Events.BreakableBroken:Fire(player, b.kind)
				if giant then
					Events.GiantChestBroken:Fire(player, b.areaId)
				end
			end
		end
	end
end

local function damage(b: Breakable, player: Player, amount: number)
	if amount <= 0 or b.hp <= 0 then
		return
	end
	local dealt = math.min(amount, b.hp)
	b.hp -= dealt
	b.damageBy[player] = (b.damageBy[player] or 0) + dealt
	if b.hp <= 0 then
		reward(b)
		despawn(b)
	else
		pendingHp[b.id] = b.hp
	end
end

local function nearestInRange(pos: Vector3, profile: Profile, range: number): Breakable?
	local best: Breakable? = nil
	local bestDist = range
	for _, b in alive do
		local dist = (b.position - pos).Magnitude
		if dist <= bestDist and Economy.hasArea(profile, b.areaId) then
			best = b
			bestDist = dist
		end
	end
	return best
end

-- Each equipped pet hits once per tick. Pets go to the focused target first,
-- otherwise the nearest breakable around the player.
local function tickPlayer(player: Player)
	local profile = PlayerData.get(player)
	local pos = characterPosition(player)
	if not profile or not pos then
		return
	end
	local equipped = Pets.equipped(profile)
	if #equipped == 0 then
		return
	end
	local target: Breakable? = nil
	local focusId = focus[player]
	if focusId then
		target = alive[focusId]
		if not target or (target.position - pos).Magnitude > FOCUS_RANGE then
			focus[player] = nil
			target = nil
		end
	end
	target = target or nearestInRange(pos, profile, AUTO_RANGE)
	if not target then
		return
	end
	for _, pet in equipped do
		if target.hp <= 0 then
			target = nearestInRange(pos, profile, AUTO_RANGE)
			if not target then
				return
			end
		end
		local trait = pet.trait and Pets.traitsById[pet.trait]
		local mult = 1
		if trait then
			mult += trait.effect.attackSpeed or 0
			local vs = trait.effect.damageVs
			mult += if vs then vs[target.kind] or 0 else 0
		end
		damage(target, player, Pets.power(pet) * TICK * mult)
	end
end

local function onFocus(player: Player, id: unknown)
	if not Guard.isInteger(id, 1, MAX_ID) then
		return
	end
	local b = alive[id :: number]
	local profile = PlayerData.get(player)
	local pos = characterPosition(player)
	if not b or not profile or not pos then
		return
	end
	if not Economy.hasArea(profile, b.areaId) or (b.position - pos).Magnitude > FOCUS_RANGE then
		return
	end
	focus[player] = b.id
	Events.BreakableFocused:Fire(player, b.id)
end

local function flush()
	if #pendingSpawns == 0 and #pendingDespawns == 0 and next(pendingHp) == nil then
		return
	end
	local hp = {}
	for id, value in pendingHp do
		table.insert(hp, { id, value })
	end
	Net.fireAll("BreakableEvents", pendingSpawns, hp, pendingDespawns)
	pendingSpawns = {}
	pendingHp = {}
	pendingDespawns = {}
end

-- Late joiners get every live breakable once.
local function sendAll(player: Player)
	local spawns = {}
	for _, b in alive do
		table.insert(spawns, { b.id, b.kind, b.areaId, b.position, b.hp })
	end
	Net.fire("BreakableEvents", player, spawns, {}, {})
end

function Breakables.init()
	Net.on("FocusBreakable", { rate = 10, burst = 10 }, onFocus)
	PlayerData.Loaded:Connect(function(player, _profile)
		sendAll(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		focus[player] = nil
		for _, b in alive do
			b.damageBy[player] = nil
		end
	end)
end

function Breakables.start()
	task.spawn(function()
		while true do
			task.wait(SPAWN_INTERVAL)
			for _, area in ActiveGame.areas do
				local mult = spawnMultiplier[area.id] or 1
				local cap = math.floor(area.maxBreakables * mult)
				local missing = cap - (aliveCount[area.id] or 0)
				for _ = 1, math.min(missing, math.ceil(5 * mult)) do
					if not Breakables.spawn(area.id, pickKind()) then
						break
					end
				end
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(BATCH_INTERVAL)
			flush()
		end
	end)
	while true do
		task.wait(TICK)
		for _, player in Players:GetPlayers() do
			tickPlayer(player)
		end
	end
end

return Breakables
