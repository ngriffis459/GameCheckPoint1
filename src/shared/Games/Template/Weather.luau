--!strict
-- Each area rotates weather every rollout. Adding a weather is one entry.

local Types = require(script.Parent.Parent.Parent.Types)

local weather: { Types.WeatherDef } = {
	{
		id = "Clear",
		displayName = "Clear",
		areaIds = { "Meadow", "CrystalCaves", "Volcano", "SkyKingdom", "TheVoid" },
		weight = 50,
		durationSeconds = 900,
	},
	{
		id = "MeteorShower",
		displayName = "Meteor Shower",
		areaIds = { "Meadow", "CrystalCaves", "Volcano" },
		weight = 20,
		durationSeconds = 600,
		buff = "MeteorShower",
	},
	{
		id = "Eclipse",
		displayName = "Eclipse",
		areaIds = { "CrystalCaves", "SkyKingdom", "TheVoid" },
		weight = 15,
		durationSeconds = 600,
		buff = "Eclipse",
	},
	{
		id = "RainbowSkies",
		displayName = "Rainbow Skies",
		areaIds = { "Meadow", "SkyKingdom" },
		weight = 12,
		durationSeconds = 600,
		buff = "Rainbow",
	},
	{
		id = "VoidRift",
		displayName = "Void Rift",
		areaIds = { "Volcano", "TheVoid" },
		weight = 3,
		durationSeconds = 300,
		opensEgg = "RiftEgg",
	},
}

return weather
