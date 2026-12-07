--!strict
-- One shop for the whole server, restocked on a timer with a small chance
-- of rare stock. Same stock for everyone so players call it out.

local Types = require(script.Parent.Parent.Parent.Types)

local shop: Types.ServerShopConfig = {
	restockSeconds = 420,
	slots = 4,
	stock = {
		{
			itemId = "LuckPotion",
			kind = "Potion",
			weight = 40,
			price = 15,
			currency = "Gems",
			quantity = 2,
		},
		{
			itemId = "ShinyPotion",
			kind = "Potion",
			weight = 15,
			price = 60,
			currency = "Gems",
			quantity = 1,
		},
		{
			itemId = "GlimmerEgg",
			kind = "Egg",
			weight = 40,
			price = 80,
			currency = "Coins",
			quantity = 10,
		},
		{
			itemId = "RiftEgg",
			kind = "Egg",
			weight = 2,
			price = 750_000,
			currency = "Coins",
			quantity = 1,
		}, -- rare stock
	},
}

return shop
