--!strict
-- Replace id = 0 with real ids from the Creator Dashboard per game.
-- robux is the target price from the research pricing ladder.
-- Purchases are always verified server-side. Areas are never sold.

local Types = require(script.Parent.Parent.Parent.Types)

local monetization: Types.MonetizationConfig = {
	gamePasses = {
		-- Convenience (99-299)
		TripleHatch = { id = 0, robux = 249 },
		FastHatch = { id = 0, robux = 149, grantsBuff = "FastHatch" },
		AutoHatch = { id = 0, robux = 199 },
		ExtraEquipSlots = { id = 0, robux = 199 },
		ExtraStorage = { id = 0, robux = 99 },
		-- Luck (stack)
		Lucky = { id = 0, robux = 299, grantsBuff = "Lucky" },
		SuperLucky = { id = 0, robux = 799, grantsBuff = "SuperLucky" },
		-- Season premium track (re-sold each season)
		SeasonPass = { id = 0, robux = 399 },
		-- Anchor
		ShinyHunter = { id = 0, robux = 1_199, grantsBuff = "ShinyHunter" },
		HugeHunter = { id = 0, robux = 1_499, grantsBuff = "HugeHunter" },
	},
	developerProducts = {
		StarterPack = { id = 0, robux = 79 }, -- shown once after ~10 min
		LuckPotion = { id = 0, robux = 49, grantsBuff = "LuckPotion" },
		ShinyPotion = { id = 0, robux = 99, grantsBuff = "ShinyPotion" },
		ServerLuck = { id = 0, robux = 199, grantsBuff = "ServerLuck" }, -- announces the buyer
	},
}

return monetization
