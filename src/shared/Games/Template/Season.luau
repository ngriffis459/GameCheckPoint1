--!strict
-- Season pass (design spec section 9). 6 weeks, 40 tiers, 1,000 XP each.
-- Tuned so dailies 5 days a week plus weeklies reach tier 40 in ~5 weeks.
-- Swap this file each season; season pets are never sold again afterwards.

local Types = require(script.Parent.Parent.Parent.Types)

local TIERS = 40
local SEASON_PET = "CloverStag" -- placeholder for the season-exclusive pet
local FREE_EPIC = "GemMole"

local free: { [number]: Types.SeasonReward } = {}
local premium: { [number]: Types.SeasonReward } = {}

for tier = 1, TIERS do
	-- Free track is never empty: gems every tier, potions and shards between.
	if tier % 5 == 0 then
		free[tier] = { buffId = "LuckPotion", gems = 10 }
	elseif tier % 3 == 0 then
		free[tier] = { traitShards = 10 }
	else
		free[tier] = { gems = 15 }
	end
	if tier % 4 == 0 then
		premium[tier] = { buffId = "ShinyPotion", gems = 25 }
	elseif tier % 2 == 0 then
		premium[tier] = { buffId = "LuckPotion" }
	else
		premium[tier] = { gems = 40 }
	end
end

free[20] = { petId = FREE_EPIC }
free[TIERS] = { title = "Season 1 Veteran", gems = 100 }
premium[1] = { petId = SEASON_PET } -- instant value
premium[25] = { eggSkin = "Season1Egg" }
premium[TIERS] = { petId = SEASON_PET, huge = true } -- deterministic, never random

local season: Types.SeasonDef = {
	id = "S1",
	displayName = "Season 1",
	startsAt = 1796601600, -- 2026-12-07 00:00 UTC
	endsAt = 1800230400, -- +6 weeks
	xpPerTier = 1_000,
	tiers = TIERS,
	free = free,
	premium = premium,
	premiumProduct = "SeasonPremium",
	tierSkipProducts = { SeasonTierSkip1 = 1, SeasonTierSkip10 = 10 },
	premiumXpBonus = 0.1,
	xpSources = {
		daily = 150,
		dailyBonus = 150,
		weekly = 1_000,
		boss = 50,
		bossDailyCap = 10,
		giantChest = 25,
		giantChestDailyCap = 10,
	},
}

return season
