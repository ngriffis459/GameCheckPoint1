--!strict
-- Every luck/chance modifier is a buff, so potions, weather, friends, the
-- Pet Index, events and passes all stack through one formula (capped by
-- petSystem.maxLuckMultiplier).

local Types = require(script.Parent.Parent.Parent.Types)

local buffs: { Types.BuffDef } = {
	-- Potions (developer products / server shop)
	{
		id = "LuckPotion",
		displayName = "Luck Potion",
		source = "Potion",
		effect = { luck = 1 },
		durationSeconds = 900,
		stackable = true,
	},
	{
		id = "ShinyPotion",
		displayName = "Shiny Potion",
		source = "Potion",
		effect = { shinyChance = 2 },
		durationSeconds = 900,
		stackable = true,
	},
	{
		id = "ServerLuck",
		displayName = "Server Luck",
		source = "ServerLuck",
		effect = { luck = 1 },
		durationSeconds = 1800,
		stackable = true,
	},

	-- Weather
	{
		id = "MeteorShower",
		displayName = "Crystal Bloom",
		source = "Weather",
		effect = { goldenChance = 3 },
		stackable = false,
	},
	{
		id = "Eclipse",
		displayName = "Starfall",
		source = "Weather",
		effect = { shinyChance = 2 },
		stackable = false,
	},
	{
		id = "GeodeBurst",
		displayName = "Geode Burst",
		source = "Weather",
		effect = { breakableSpawn = 2 },
		stackable = false,
	},
	{
		id = "Rainbow",
		displayName = "Prism Glow",
		source = "Weather",
		effect = { luck = 0.5 },
		stackable = false,
	},

	-- Passes
	{
		id = "Lucky",
		displayName = "Lucky",
		source = "Pass",
		effect = { luck = 0.5 },
		stackable = false,
	},
	{
		id = "SuperLucky",
		displayName = "Super Lucky",
		source = "Pass",
		effect = { luck = 1 },
		stackable = false,
	},
	{
		id = "ShinyHunter",
		displayName = "Shiny Hunter",
		source = "Pass",
		effect = { shinyChance = 2 },
		stackable = false,
	},
	{
		id = "HugeHunter",
		displayName = "Huge Hunter",
		source = "Pass",
		effect = { hugeChance = 2 },
		stackable = false,
	},
	{
		id = "FastHatch",
		displayName = "Fast Hatch",
		source = "Pass",
		effect = { hatchSpeed = 2 },
		stackable = false,
	},

	-- Pet Index set rewards (permanent)
	{
		id = "IndexCommon",
		displayName = "Common Collector",
		source = "Index",
		effect = { coins = 0.1 },
		stackable = false,
	},
	{
		id = "IndexLegendary",
		displayName = "Legend Collector",
		source = "Index",
		effect = { luck = 0.1 },
		stackable = false,
	},
	{
		id = "IndexGolden",
		displayName = "Golden Collector",
		source = "Index",
		effect = { goldenChance = 1.5 },
		stackable = false,
	},
	{
		id = "IndexShiny",
		displayName = "Shiny Collector",
		source = "Index",
		effect = { shinyChance = 1.25 },
		stackable = false,
	},

	-- Events
	{
		id = "LuckStorm",
		displayName = "Luck Storm",
		source = "Event",
		effect = { luck = 2, shinyChance = 2 },
		stackable = false,
	},
}

return buffs
