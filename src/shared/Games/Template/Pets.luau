--!strict
-- Placeholder roster: one pet per tier so every system can be tested.
-- The full roster and models come in step 4.

local Types = require(script.Parent.Parent.Parent.Types)

local pets: { Types.PetDef } = {
	{
		id = "Bunny",
		displayName = "Bunny",
		rarity = "Common",
		basePower = 1,
		modelName = "Bunny",
		canBeHuge = false,
	},
	{
		id = "Fox",
		displayName = "Fox",
		rarity = "Uncommon",
		basePower = 2,
		modelName = "Fox",
		canBeHuge = false,
	},
	{
		id = "Owl",
		displayName = "Owl",
		rarity = "Rare",
		basePower = 5,
		modelName = "Owl",
		canBeHuge = false,
	},
	{
		id = "GemMole",
		displayName = "Gem Mole",
		rarity = "Epic",
		basePower = 12,
		modelName = "GemMole",
		canBeHuge = false,
	},
	{
		id = "EmberPup",
		displayName = "Ember Pup",
		rarity = "Legendary",
		basePower = 40,
		modelName = "EmberPup",
		canBeHuge = false,
	},
	{
		id = "CloverStag",
		displayName = "Clover Stag",
		rarity = "Mythic",
		basePower = 150,
		modelName = "CloverStag",
		canBeHuge = true,
	},
	{
		id = "PrismGolem",
		displayName = "Prism Golem",
		rarity = "Secret",
		basePower = 1_000,
		modelName = "PrismGolem",
		canBeHuge = true,
	},
	{
		id = "AstralPhoenix",
		displayName = "Astral Phoenix",
		rarity = "Celestial",
		basePower = 6_000,
		modelName = "AstralPhoenix",
		canBeHuge = true,
	},
	{
		id = "NullLeviathan",
		displayName = "Null Leviathan",
		rarity = "Void",
		basePower = 40_000,
		modelName = "NullLeviathan",
		canBeHuge = true,
	},
}

return pets
