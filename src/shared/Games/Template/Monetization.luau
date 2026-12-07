--!strict
-- Replace the 0s with real ids from the Creator Dashboard per game.
-- Purchases are always verified server-side (step 2).

local Types = require(script.Parent.Parent.Parent.Types)

local monetization: Types.MonetizationConfig = {
	gamePasses = {
		TripleHatch = 0,
		FastHatch = 0,
		AutoHatch = 0,
		Lucky = 0,
		ShinyHunter = 0,
		ExtraEquipSlots = 0,
		ExtraStorage = 0,
	},
	developerProducts = {
		LuckPotion = 0,
		ShinyPotion = 0,
	},
}

return monetization
