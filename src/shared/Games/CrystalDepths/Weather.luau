--!strict
-- Crystal Depths weather (game1 spec section 5): reskins of the Template
-- weather plus Geode Burst. Ids stay stable; display names are themed.

local Types = require(script.Parent.Parent.Parent.Types)

local weather: { Types.WeatherDef } = {
	{
		id = "Clear",
		displayName = "Clear",
		areaIds = { "GlimmerBurrows", "GeodeGrotto", "FungalHollow", "MagmaVeins", "VoidCore" },
		weight = 50,
		durationSeconds = 900,
	},
	{
		id = "MeteorShower",
		displayName = "Crystal Bloom",
		areaIds = { "GlimmerBurrows", "GeodeGrotto", "FungalHollow" },
		weight = 20,
		durationSeconds = 600,
		buff = "MeteorShower",
	},
	{
		id = "Eclipse",
		displayName = "Starfall",
		areaIds = { "GeodeGrotto", "MagmaVeins", "VoidCore" },
		weight = 15,
		durationSeconds = 600,
		buff = "Eclipse",
	},
	{
		id = "RainbowSkies",
		displayName = "Prism Glow",
		areaIds = { "GlimmerBurrows", "MagmaVeins" },
		weight = 12,
		durationSeconds = 600,
		buff = "Rainbow",
	},
	{
		id = "VoidRift",
		displayName = "Void Rift",
		areaIds = { "MagmaVeins", "VoidCore" }, -- opens the Rift Egg in layers 4-5
		weight = 3,
		durationSeconds = 300,
		opensEgg = "RiftEgg",
	},
	{
		id = "GeodeBurst",
		displayName = "Geode Burst",
		areaIds = { "GlimmerBurrows", "GeodeGrotto", "FungalHollow", "MagmaVeins", "VoidCore" },
		weight = 10,
		durationSeconds = 300,
		buff = "GeodeBurst",
	},
}

return weather
