--!strict
local Types = require(script.Parent.Parent.Parent.Types)

local areas: { Types.AreaDef } = {
	{ id = "Meadow", displayName = "Meadow", order = 1, unlockCost = 0 },
	{ id = "CrystalCaves", displayName = "Crystal Caves", order = 2, unlockCost = 5_000 },
	{ id = "Volcano", displayName = "Volcano", order = 3, unlockCost = 250_000 },
	{ id = "SkyKingdom", displayName = "Sky Kingdom", order = 4, unlockCost = 20_000_000 },
	{ id = "TheVoid", displayName = "The Void", order = 5, unlockCost = 2_500_000_000 },
}

return areas
