--!strict
-- Season pass: free and premium tracks over ~4 weeks. Swap this file each
-- season; the exclusive pet goes on the last premium tier.

local Types = require(script.Parent.Parent.Parent.Types)

local season: Types.SeasonConfig = {
	id = "S1",
	displayName = "Season 1",
	startsAt = 0, -- set before launch
	endsAt = 0,
	premiumProduct = "SeasonPass",
	tiers = {
		{ xp = 0, free = { coins = 500 }, premium = { buff = "LuckPotion" } },
		{ xp = 500, free = { buff = "LuckPotion" }, premium = { egg = "MeadowEgg" } },
		{ xp = 1_500, free = { coins = 10_000 }, premium = { buff = "ShinyPotion" } },
		{ xp = 3_500, free = { egg = "MeadowEgg" }, premium = { buff = "ServerLuck" } },
		{ xp = 7_000, free = { buff = "ShinyPotion" }, premium = { petId = "CloverStag" } }, -- placeholder for the season-exclusive pet
	},
}

return season
