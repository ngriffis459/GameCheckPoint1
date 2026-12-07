--!strict
-- Timed and permanent buffs. Potions, passes, weather, friends, events and
-- the Pet Index all resolve to BuffDefs from the game config, so every bonus
-- stacks through one place. Step 3 adds luck/shiny/huge stacking on top.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ActiveGame = require(Shared.ActiveGame)
local Types = require(Shared.Types)
local PlayerData = require(script.Parent.PlayerData)
local Economy = require(script.Parent.Economy)

type Profile = Types.PlayerProfile

local Buffs = {}

local defs: { [string]: Types.BuffDef } = {}
for _, def in ActiveGame.buffs do
	defs[def.id] = def
end

-- Permanent buffs from non-profile sources (passes, weather, friends),
-- registered per player by other systems: player -> source key -> buff id.
local external: { [Player]: { [string]: string } } = {}

function Buffs.getDef(buffId: string): Types.BuffDef?
	return defs[buffId]
end

-- Grants a timed buff stored in the profile. Stackable buffs extend the
-- remaining time; others refresh it. Returns false for unknown buffs.
function Buffs.grant(player: Player, buffId: string, durationSeconds: number?): boolean
	local def = defs[buffId]
	if not def then
		return false
	end
	local duration = durationSeconds or def.durationSeconds
	if not duration then
		return false
	end
	return PlayerData.update(player, function(profile)
		local now = os.time()
		local current = profile.activeBuffs[buffId]
		if def.stackable and current and current > now then
			profile.activeBuffs[buffId] = current + duration
		else
			profile.activeBuffs[buffId] = now + duration
		end
	end)
end

function Buffs.setExternal(player: Player, sourceKey: string, buffId: string?)
	local map = external[player]
	if not map then
		map = {}
		external[player] = map
	end
	map[sourceKey] = buffId
end

-- Every buff currently affecting the player.
function Buffs.active(player: Player, profile: Profile): { Types.BuffDef }
	local now = os.time()
	local list = {}
	for buffId, expiry in profile.activeBuffs do
		local def = defs[buffId]
		if def and expiry > now then
			table.insert(list, def)
		end
	end
	local map = external[player]
	if map then
		for _, buffId in map do
			local def = defs[buffId]
			if def then
				table.insert(list, def)
			end
		end
	end
	return list
end

-- Sum of one additive effect field (luck, coins) across active buffs.
function Buffs.sumAdditive(player: Player, profile: Profile, field: "luck" | "coins"): number
	local total = 0
	for _, def in Buffs.active(player, profile) do
		total += (def.effect :: any)[field] or 0
	end
	return total
end

-- Product of one multiplicative effect field (shinyChance etc.).
function Buffs.product(
	player: Player,
	profile: Profile,
	field: "goldenChance" | "shinyChance" | "hugeChance" | "hatchSpeed"
): number
	local total = 1
	for _, def in Buffs.active(player, profile) do
		total *= (def.effect :: any)[field] or 1
	end
	return total
end

local function pruneExpired(profile: Profile)
	local now = os.time()
	for buffId, expiry in profile.activeBuffs do
		if expiry <= now then
			profile.activeBuffs[buffId] = nil
		end
	end
end

function Buffs.init()
	Economy.addCoinBonusProvider(function(player, profile)
		return Buffs.sumAdditive(player, profile, "coins")
	end)
	PlayerData.Loaded:Connect(function(player, _profile)
		PlayerData.update(player, pruneExpired)
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		external[player] = nil
	end)
end

return Buffs
