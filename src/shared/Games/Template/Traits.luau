--!strict
-- Every hatch rolls one trait. Traits make duplicates worth keeping and
-- create a "god roll" to chase (e.g. Shiny Void with Lucky).

local Types = require(script.Parent.Parent.Parent.Types)

local traits: { Types.TraitDef } = {
	{ id = "None", displayName = "", weight = 70, effect = {} },
	{ id = "Greedy", displayName = "Greedy", weight = 10, effect = { coins = 0.15 } },
	{ id = "Speedy", displayName = "Speedy", weight = 10, effect = {}, powerMultiplier = 1.1 },
	{ id = "Lucky", displayName = "Lucky", weight = 6, effect = { luck = 0.05 } },
	{
		id = "Giant",
		displayName = "Giant",
		weight = 3,
		effect = {},
		powerMultiplier = 1.25,
		scale = 1.4,
	},
	{
		id = "Radiant",
		displayName = "Radiant",
		weight = 1,
		effect = { shinyChance = 1.1, coins = 0.1 },
		powerMultiplier = 1.2,
	},
}

return traits
