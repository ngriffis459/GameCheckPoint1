--!strict
-- Layers of Crystal Depths (game1 spec section 2). Numbers from design spec
-- section 2; the balance test is the source of truth.

local Types = require(script.Parent.Parent.Parent.Types)

local areas: { Types.AreaDef } = {
	{
		id = "GlimmerBurrows",
		displayName = "Glimmer Burrows",
		order = 1,
		unlockCost = 0,
		baseHp = 10,
		baseCoins = 12, -- tuned by tests/balance.spec.luau: Geode Grotto at ~5 min
		maxBreakables = 60,
		theme = nil, -- set by the look-and-feel pass
	},
	{
		id = "GeodeGrotto",
		displayName = "Geode Grotto",
		order = 2,
		unlockCost = 5_000,
		baseHp = 600,
		baseCoins = 120,
		maxBreakables = 60,
		theme = nil, -- set by the look-and-feel pass
	},
	{
		id = "FungalHollow",
		displayName = "Fungal Hollow",
		order = 3,
		unlockCost = 250_000,
		baseHp = 40_000,
		baseCoins = 4_000,
		maxBreakables = 60,
		theme = nil, -- set by the look-and-feel pass
	},
	{
		id = "MagmaVeins",
		displayName = "Magma Veins",
		order = 4,
		unlockCost = 20_000_000,
		baseHp = 3_000_000,
		baseCoins = 200_000,
		maxBreakables = 60,
		theme = nil, -- set by the look-and-feel pass
	},
	{
		id = "VoidCore",
		displayName = "The Void Core",
		order = 5,
		unlockCost = 2_500_000_000,
		baseHp = 250_000_000,
		baseCoins = 15_000_000,
		maxBreakables = 60,
		theme = nil, -- set by the look-and-feel pass
	},
}

return areas
