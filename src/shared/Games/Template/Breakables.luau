--!strict
-- Breakable kinds (design spec section 2). HP and coins scale with each
-- area's baseHp and baseCoins, so a new area needs no new breakables.

local Types = require(script.Parent.Parent.Parent.Types)

local breakables: { Types.BreakableDef } = {
	{
		kind = "CoinPile",
		hpMultiplier = 1,
		coinMultiplier = 1,
		gemChance = 0,
		spawnWeight = 70,
		modelName = "CoinPile",
	},
	{
		kind = "Crystal",
		hpMultiplier = 4,
		coinMultiplier = 5,
		gemChance = 0.02,
		gems = 1,
		spawnWeight = 25,
		modelName = "Crystal",
	},
	{
		kind = "Chest",
		hpMultiplier = 25,
		coinMultiplier = 30,
		gemChance = 0.5,
		gems = 3,
		potionChance = 0.05,
		potionTable = { { buffId = "LuckPotion", weight = 1 } },
		spawnWeight = 5,
		modelName = "Chest",
	},
	{
		kind = "GiantChest",
		hpMultiplier = 400,
		coinMultiplier = 500,
		gemChance = 1,
		gems = 25,
		potionChance = 1,
		potionTable = {
			{ buffId = "LuckPotion", weight = 3 },
			{ buffId = "ShinyPotion", weight = 1 },
		},
		spawnWeight = 0, -- timed: spawned by the live timers system
		respawnSeconds = 600,
		modelName = "GiantChest",
	},
}

return breakables
