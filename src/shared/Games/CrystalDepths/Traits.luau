--!strict
-- 1 in traitChance hatches rolls a trait (design spec section 4). Traits are
-- a second axis of chase, so a Legendary with a great trait can beat a
-- Mythic with none.

local Types = require(script.Parent.Parent.Parent.Types)

local traits: { Types.TraitDef } = {
	{
		id = "Swift",
		displayName = "Swift",
		weight = 30,
		effect = { attackSpeed = 0.25 },
		announce = false,
	},
	{
		id = "Greedy",
		displayName = "Greedy",
		weight = 25,
		effect = { coins = 0.2 },
		announce = false,
	},
	{
		id = "Miner",
		displayName = "Miner",
		weight = 20,
		effect = { damageVs = { Crystal = 0.5 } },
		announce = false,
	},
	{
		id = "Titan",
		displayName = "Titan",
		weight = 12,
		effect = { bossDamage = 0.6 },
		announce = false,
	},
	{
		id = "Treasure",
		displayName = "Treasure",
		weight = 8,
		effect = { gemDrop = 1 },
		announce = false,
	},
	{
		id = "Lucky",
		displayName = "Lucky",
		weight = 4,
		effect = { luck = 0.03 },
		stackCap = 0.15,
		announce = false,
	},
	{
		id = "Midas",
		displayName = "Midas",
		weight = 0.8,
		effect = { goldenChance = 0.25 },
		stackCap = 0.5,
		announce = false,
	},
	{
		id = "Voidtouched",
		displayName = "Voidtouched",
		weight = 0.2,
		effect = { power = 1 },
		onlyFromAreas = { "VoidCore" },
		announce = true,
	},
}

return traits
