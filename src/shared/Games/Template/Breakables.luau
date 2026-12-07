--!strict
-- The core earning loop: equipped pets attack breakables in the area.
-- Health is in pet-power units; coins scale with area.

local Types = require(script.Parent.Parent.Parent.Types)

local breakables: { Types.BreakableDef } = {
	{
		id = "MeadowPile",
		displayName = "Coin Pile",
		areaId = "Meadow",
		health = 10,
		coins = 5,
		spawnWeight = 70,
	},
	{
		id = "MeadowChest",
		displayName = "Chest",
		areaId = "Meadow",
		health = 200,
		coins = 150,
		spawnWeight = 25,
	},
	{
		id = "MeadowGiantChest",
		displayName = "Giant Chest",
		areaId = "Meadow",
		health = 5_000,
		coins = 5_000,
		spawnWeight = 5,
		eggDropChance = 20,
		eggDrop = "MeadowEgg",
	},
	{
		id = "CaveCrystal",
		displayName = "Crystal",
		areaId = "CrystalCaves",
		health = 500,
		coins = 250,
		spawnWeight = 70,
	},
	{
		id = "CaveGeode",
		displayName = "Geode",
		areaId = "CrystalCaves",
		health = 25_000,
		coins = 15_000,
		spawnWeight = 5,
	},
}

return breakables
