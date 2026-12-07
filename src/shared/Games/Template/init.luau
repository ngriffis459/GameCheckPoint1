--!strict
-- Template game. Copy this folder to start a new simulator; every system
-- reads content from here, so a new game is config + assets, not new code.

local Types = require(script.Parent.Parent.Types)

local config: Types.GameConfig = {
	id = "Template",
	displayName = "Template Simulator",
	currencyName = "Coins",
	rarities = require(script.Rarities),
	variants = require(script.Variants),
	pets = require(script.Pets),
	eggs = require(script.Eggs),
	areas = require(script.Areas),
	petSystem = {
		shinyChance = 500,
		shinyMultiplier = 2,
		hugeMultiplier = 5,
		baseEquipSlots = 3,
		baseStorage = 50,
		maxLuckMultiplier = 10,
	},
	monetization = require(script.Monetization),
}

return table.freeze(config)
