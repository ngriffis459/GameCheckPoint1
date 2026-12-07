--!strict
-- Pet Universe: Crystal Depths launch roster (game1 spec section 3).
-- Powers are first-pass; the balance test adjusts them. modelName points at
-- ReplicatedStorage/Assets/Pets; placeholder parts until art exists.

local Types = require(script.Parent.Parent.Parent.Types)

local function pet(
	id: string,
	name: string,
	rarity: Types.RarityId,
	power: number,
	huge: boolean
): Types.PetDef
	return {
		id = id,
		displayName = name,
		rarity = rarity,
		basePower = power,
		modelName = id,
		canBeHuge = huge,
	}
end

local pets: { Types.PetDef } = {
	-- Layer 1: Glimmer Burrows
	pet("Pebblepup", "Pebblepup", "Common", 1, false),
	pet("Rootmole", "Root Mole", "Uncommon", 2, false),
	pet("Lanternbug", "Lantern Bug", "Rare", 5, false),
	pet("Quartzfox", "Quartz Fox", "Epic", 12, false),
	pet("Glimmerowl", "Glimmer Owl", "Legendary", 40, false),
	pet("Burrowking", "Burrow King", "Mythic", 150, true),
	-- Layer 2: Geode Grotto
	pet("Geodecat", "Geode Cat", "Common", 40, false),
	pet("Amethystsnail", "Amethyst Snail", "Uncommon", 80, false),
	pet("Shardhare", "Shard Hare", "Rare", 200, false),
	pet("Prismbat", "Prism Bat", "Epic", 480, false),
	pet("Gemgolem", "Gem Golem", "Legendary", 1_600, false),
	pet("Amethystdrake", "Amethyst Drake", "Mythic", 6_000, true),
	-- Layer 3: Fungal Hollow
	pet("Capling", "Capling", "Common", 1_600, false),
	pet("Glowtoad", "Glow Toad", "Uncommon", 3_200, false),
	pet("Mossling", "Mossling", "Rare", 8_000, false),
	pet("Sporemoth", "Spore Moth", "Epic", 19_000, false),
	pet("Myceliumelk", "Mycelium Elk", "Legendary", 64_000, false),
	pet("Fungalwyrm", "Fungal Wyrm", "Mythic", 240_000, true),
	pet("Hollowsprite", "Hollow Sprite", "Secret", 1_600_000, true),
	-- Layer 4: Magma Veins
	pet("Cindercrab", "Cinder Crab", "Common", 64_000, false),
	pet("Embersalamander", "Ember Salamander", "Uncommon", 130_000, false),
	pet("Obsidianram", "Obsidian Ram", "Rare", 320_000, false),
	pet("Magmahound", "Magma Hound", "Epic", 770_000, false),
	pet("Forgephoenix", "Forge Phoenix", "Legendary", 2_600_000, false),
	pet("Veintitan", "Vein Titan", "Mythic", 9_600_000, true),
	pet("Coreserpent", "Core Serpent", "Secret", 64_000_000, true),
	-- Layer 5: The Void Core
	pet("Nullwisp", "Null Wisp", "Mythic", 380_000_000, true),
	pet("Riftlynx", "Rift Lynx", "Mythic", 500_000_000, true),
	pet("Gravitywhale", "Gravity Whale", "Secret", 2_500_000_000, true),
	pet("Starfallstag", "Starfall Stag", "Celestial", 15_000_000_000, true),
	pet("Cometkit", "Comet Kit", "Celestial", 18_000_000_000, true),
	pet("Voidmaw", "The Void Maw", "Void", 100_000_000_000, true),
	-- Specials
	pet("Partymole", "Party Mole", "Legendary", 1_200, false),
	pet("Riftmoth", "Rift Moth", "Secret", 40_000_000, true),
	pet("Drillpup", "Drill Pup", "Epic", 24, true), -- Season 1 "Deep Dig"
	-- World Boss drops (one per tier)
	pet("PebbleTitanJr", "Pebble Titan Jr.", "Mythic", 180, true),
	pet("TyrantShard", "Tyrant Shard", "Mythic", 7_200, true),
	pet("SporeChild", "Spore Child", "Mythic", 290_000, true),
	pet("Wyrmling", "Wyrmling", "Mythic", 11_500_000, true),
	pet("LittleEye", "Little Eye", "Mythic", 450_000_000, true),
}

return pets
