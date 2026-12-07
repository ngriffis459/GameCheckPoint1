--!strict
-- Area numbers are first-pass guesses; the balance test is the source of truth.

local Types = require(script.Parent.Parent.Parent.Types)

local areas: { Types.AreaDef } = {
	{
		id = "Meadow",
		displayName = "Meadow",
		order = 1,
		unlockCost = 0,
		baseHp = 10,
		baseCoins = 12, -- tuned by tests/balance.spec.luau: Crystal Caves at ~5 min
		maxBreakables = 60,
	},
	{
		id = "CrystalCaves",
		displayName = "Crystal Caves",
		order = 2,
		unlockCost = 5_000,
		baseHp = 600,
		baseCoins = 120,
		maxBreakables = 60,
	},
	{
		id = "Volcano",
		displayName = "Volcano",
		order = 3,
		unlockCost = 250_000,
		baseHp = 40_000,
		baseCoins = 4_000,
		maxBreakables = 60,
	},
	{
		id = "SkyKingdom",
		displayName = "Sky Kingdom",
		order = 4,
		unlockCost = 20_000_000,
		baseHp = 3_000_000,
		baseCoins = 200_000,
		maxBreakables = 60,
	},
	{
		id = "TheVoid",
		displayName = "The Void",
		order = 5,
		unlockCost = 2_500_000_000,
		baseHp = 250_000_000,
		baseCoins = 15_000_000,
		maxBreakables = 60,
	},
}

return areas
