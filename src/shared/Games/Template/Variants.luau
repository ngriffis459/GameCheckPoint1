--!strict
-- Variants stack on top of rarity. Shiny and Huge are separate rolls
-- (see petSystem in init.luau), so a Huge Shiny Rainbow Void is possible.

local Types = require(script.Parent.Parent.Parent.Types)

local variants: { Types.VariantDef } = {
	{ id = "Normal", multiplier = 1 },
	{ id = "Golden", multiplier = 1.5, craftFrom = "Normal", craftCost = 5 },
	{ id = "Rainbow", multiplier = 3, craftFrom = "Golden", craftCost = 5 },
}

return variants
