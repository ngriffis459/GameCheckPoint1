--!strict
-- Rarity ladder. Each tier keeps every effect layer below it and adds one,
-- so rarity reads the same at a glance in every game built on this base.

local Types = require(script.Parent.Parent.Parent.Types)

local rarities: { Types.RarityDef } = {
	{
		id = "Common",
		order = 1,
		color = Color3.fromRGB(200, 200, 200),
		addsLayer = nil,
		announce = false,
		serialized = false,
		luckAffected = false,
	},
	{
		id = "Uncommon",
		order = 2,
		color = Color3.fromRGB(90, 200, 90),
		addsLayer = "Outline",
		announce = false,
		serialized = false,
		luckAffected = false,
	},
	{
		id = "Rare",
		order = 3,
		color = Color3.fromRGB(60, 140, 255),
		addsLayer = "Glow",
		announce = false,
		serialized = false,
		luckAffected = true,
	},
	{
		id = "Epic",
		order = 4,
		color = Color3.fromRGB(170, 80, 255),
		addsLayer = "Particles",
		announce = false,
		serialized = false,
		luckAffected = true,
	},
	{
		id = "Legendary",
		order = 5,
		color = Color3.fromRGB(255, 170, 30),
		addsLayer = "Trail",
		announce = false,
		serialized = false,
		luckAffected = true,
	},
	{
		id = "Mythic",
		order = 6,
		color = Color3.fromRGB(255, 50, 90),
		addsLayer = "RuneRing",
		announce = true,
		serialized = false,
		luckAffected = true,
	},
	{
		id = "Secret",
		order = 7,
		color = Color3.fromRGB(20, 20, 20),
		addsLayer = "Glitch",
		announce = true,
		serialized = true,
		luckAffected = true,
	},
	{
		id = "Celestial",
		order = 8,
		color = Color3.fromRGB(150, 230, 255),
		addsLayer = "StarCloak",
		announce = true,
		serialized = true,
		luckAffected = true,
	},
	{
		id = "Void",
		order = 9,
		color = Color3.fromRGB(110, 0, 200),
		addsLayer = "VoidInversion",
		announce = true,
		serialized = true,
		luckAffected = true,
	},
}

return rarities
