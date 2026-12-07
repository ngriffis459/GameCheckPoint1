--!strict
-- Weights are relative within an egg. Ultra-rare tiers only appear in
-- later areas' eggs. Odds shown to players are derived from these weights.

local Types = require(script.Parent.Parent.Parent.Types)

local eggs: { Types.EggDef } = {
	{
		id = "MeadowEgg",
		displayName = "Meadow Egg",
		areaId = "Meadow",
		currency = "Coins",
		price = 100,
		hugeChance = 0,
		pityLegendaryAfter = 400,
		entries = {
			{ petId = "Bunny", weight = 60 },
			{ petId = "Fox", weight = 25 },
			{ petId = "Owl", weight = 10 },
			{ petId = "GemMole", weight = 4 },
			{ petId = "EmberPup", weight = 0.9 },
			{ petId = "CloverStag", weight = 0.1 },
		},
	},
	{
		id = "VoidEgg",
		displayName = "Void Egg",
		areaId = "TheVoid",
		currency = "Coins",
		price = 50_000_000,
		hugeChance = 100_000,
		pityLegendaryAfter = 300,
		entries = {
			{ petId = "GemMole", weight = 70 },
			{ petId = "EmberPup", weight = 25 },
			{ petId = "CloverStag", weight = 4.9 },
			{ petId = "PrismGolem", weight = 0.0001 }, -- ~1 in 1M
			{ petId = "AstralPhoenix", weight = 0.00002 }, -- ~1 in 5M
			{ petId = "NullLeviathan", weight = 0.000004 }, -- ~1 in 25M
		},
	},
}

return eggs
