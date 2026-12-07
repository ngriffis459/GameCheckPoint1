--!strict
-- Daily and weekly quests (design spec section 8). Progress comes only from
-- server events on the bus. Dailies reset at 00:00 UTC, weeklies on Monday.
-- Picks are seeded per player and day, so a rejoin shows the same quests.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ActiveGame = require(Shared.ActiveGame)
local Clock = require(Shared.Clock)
local Guard = require(Shared.Util.Guard)
local Types = require(Shared.Types)
local Events = require(script.Parent.Parent.Events)
local Net = require(script.Parent.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)
local Buffs = require(script.Parent.Buffs)
local Economy = require(script.Parent.Economy)
local Hatching = require(script.Parent.Hatching)
local LiveEvents = require(script.Parent.LiveEvents)
local Season = require(script.Parent.Season)
local Social = require(script.Parent.Social)

type Profile = Types.PlayerProfile
type Cadence = "Daily" | "Weekly"

local cfg = ActiveGame.quests
local seasonXp = ActiveGame.season.xpSources

local Quests = {}

local defsById: { [string]: Types.QuestDef } = {}
for _, q in cfg.daily do
	defsById[q.id] = q
end
for _, q in cfg.weekly do
	defsById[q.id] = q
end

local areaOrder: { [string]: number } = {}
for _, area in ActiveGame.areas do
	areaOrder[area.id] = area.order
end

local function highestArea(profile: Profile): string
	local best, bestOrder = ActiveGame.areas[1].id, 0
	for _, id in profile.unlockedAreas do
		if (areaOrder[id] or 0) > bestOrder then
			best, bestOrder = id, areaOrder[id]
		end
	end
	return best
end

local function targetFor(def: Types.QuestDef, profile: Profile): number
	return def.countByArea[highestArea(profile)] or def.countByArea[ActiveGame.areas[1].id] or 1
end

-- Weighted picks without repeats, seeded so the same player gets the same
-- set for a given day or week.
local function pick(
	pool: { Types.QuestDef },
	count: number,
	seed: number,
	exclude: { [string]: boolean }?
): { Types.QuestDef }
	local rng = Clock.rng(seed)
	local remaining = {}
	for _, q in pool do
		if not (exclude and exclude[q.id]) then
			table.insert(remaining, q)
		end
	end
	local out = {}
	for _ = 1, math.min(count, #remaining) do
		local total = 0
		for _, q in remaining do
			total += q.weight
		end
		local r = rng() * total
		for i, q in remaining do
			r -= q.weight
			if r < 0 or i == #remaining then
				table.insert(out, q)
				table.remove(remaining, i)
				break
			end
		end
	end
	return out
end

local function build(defs: { Types.QuestDef }, profile: Profile): { Types.ActiveQuest }
	local list = {}
	for _, def in defs do
		table.insert(
			list,
			{ id = def.id, target = targetFor(def, profile), progress = 0, claimed = false }
		)
	end
	return list
end

-- Rolls new quest sets when the day or week has turned. Safe to call often;
-- it also handles players who stay online across midnight.
local function ensureFresh(player: Player, profile: Profile): boolean
	local now = os.time()
	local day, week = Clock.dayStart(now), Clock.weekStart(now)
	local q = profile.quests
	local changed = false
	if q.dailyAt ~= day then
		q.daily =
			build(pick(cfg.daily, cfg.dailyCount, Clock.hash(player.UserId, "daily", day)), profile)
		q.dailyAt = day
		q.rerollsUsed = 0
		q.bonusClaimed = false
		changed = true
	end
	if q.weeklyAt ~= week then
		q.weekly = build(
			pick(cfg.weekly, cfg.weeklyCount, Clock.hash(player.UserId, "weekly", week)),
			profile
		)
		q.weeklyAt = week
		changed = true
	end
	return changed
end

-- Adds progress to every unclaimed quest of a type whose filter matches.
local function progress(
	player: Player,
	questType: Types.QuestType,
	amount: number,
	matches: ((Types.QuestDef) -> boolean)?
)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	ensureFresh(player, profile)
	local changed = false
	for _, list in { profile.quests.daily, profile.quests.weekly } do
		for _, active in list do
			local def = defsById[active.id]
			if
				def
				and def.type == questType
				and not active.claimed
				and active.progress < active.target
			then
				if matches == nil or matches(def) then
					active.progress = math.min(active.progress + amount, active.target)
					changed = true
				end
			end
		end
	end
	if changed then
		PlayerData.markDirty(player)
	end
end

local function onClaim(player: Player, cadence: unknown, index: unknown)
	if cadence ~= "Daily" and cadence ~= "Weekly" then
		return
	end
	local max = if cadence == "Daily" then cfg.dailyCount else cfg.weeklyCount
	if not Guard.isInteger(index, 1, max) then
		return
	end
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	ensureFresh(player, profile)
	local list = if cadence == "Daily" then profile.quests.daily else profile.quests.weekly
	local active = list[index :: number]
	local def = active and defsById[active.id]
	if not active or not def or active.claimed or active.progress < active.target then
		return
	end
	active.claimed = true -- before granting, so a repeat request can't claim twice
	Economy.add(player, "Gems", def.rewards.gems, "Quest", false)
	if def.rewards.buffId then
		Buffs.grant(player, def.rewards.buffId)
	end
	Season.addXp(player, if cadence == "Daily" then seasonXp.daily else seasonXp.weekly, "Quest")
	Events.QuestClaimed:Fire(player, def.id)

	-- All dailies claimed: bonus chest, once per day.
	if cadence == "Daily" and not profile.quests.bonusClaimed then
		local all = true
		for _, q in profile.quests.daily do
			all = all and q.claimed
		end
		if all then
			profile.quests.bonusClaimed = true
			Economy.add(player, "Gems", cfg.dailyCompletionBonus.gems, "QuestBonus", false)
			if cfg.dailyCompletionBonus.buffId then
				Buffs.grant(player, cfg.dailyCompletionBonus.buffId)
			end
			Season.addXp(player, seasonXp.dailyBonus, "Quest")
		end
	end
	PlayerData.markDirty(player)
end

local function onReroll(player: Player, index: unknown)
	if not Guard.isInteger(index, 1, cfg.dailyCount) then
		return
	end
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	ensureFresh(player, profile)
	local q = profile.quests
	local active = q.daily[index :: number]
	if not active or active.claimed or q.rerollsUsed >= cfg.freeRerollsPerDay then
		return
	end
	local exclude = {}
	for _, other in q.daily do
		exclude[other.id] = true
	end
	local seed = Clock.hash(player.UserId, "reroll", q.dailyAt, q.rerollsUsed, index :: number)
	local replacement = pick(cfg.daily, 1, seed, exclude)[1]
	if not replacement then
		return
	end
	q.rerollsUsed += 1
	q.daily[index :: number] = {
		id = replacement.id,
		target = targetFor(replacement, profile),
		progress = 0,
		claimed = false,
	}
	PlayerData.markDirty(player)
end

function Quests.init()
	Net.on("ClaimQuest", { rate = 4, burst = 8 }, onClaim)
	Net.on("RerollQuest", { rate = 1, burst = 2 }, onReroll)

	Events.PetHatched:Connect(function(player, _pet, eggId)
		progress(player, "HatchEggs", 1)
		local egg = Hatching.getEgg(eggId)
		local weather = egg and LiveEvents.weather(egg.areaId)
		if weather then
			progress(player, "HatchDuringWeather", 1, function(def)
				return def.filter == nil
					or def.filter.weatherId == nil
					or def.filter.weatherId == weather
			end)
		end
	end)
	Events.BreakableBroken:Connect(function(player, kind)
		progress(player, "BreakBreakables", 1, function(def)
			return def.filter == nil or def.filter.kind == nil or def.filter.kind == kind
		end)
	end)
	Events.GiantChestBroken:Connect(function(player)
		progress(player, "BreakGiantChest", 1)
	end)
	Events.BossJoined:Connect(function(player)
		progress(player, "JoinBoss", 1)
	end)
	Events.PetCrafted:Connect(function(player, pet)
		progress(player, "CraftVariant", 1, function(def)
			return def.filter == nil
				or def.filter.variant == nil
				or def.filter.variant == pet.variant
		end)
	end)
	Events.CurrencyEarned:Connect(function(player, currency, amount)
		if currency == "Coins" then
			progress(player, "EarnCoins", amount)
		end
	end)
	PlayerData.Loaded:Connect(function(player, profile)
		if ensureFresh(player, profile) then
			PlayerData.markDirty(player)
		end
	end)
end

function Quests.start()
	-- Once a minute: friend minutes, and resets for players online at midnight.
	while true do
		task.wait(60)
		for _, player in Players:GetPlayers() do
			local profile = PlayerData.get(player)
			if profile then
				if ensureFresh(player, profile) then
					PlayerData.markDirty(player)
				end
				if Social.friendsInServer(player) > 0 then
					progress(player, "PlayWithFriend", 1)
				end
			end
		end
	end
end

return Quests
