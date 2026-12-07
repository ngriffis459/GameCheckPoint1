--!strict
-- One egg per layer plus the Party Egg and the Rift Egg (game1 spec section 3).

local Types = require(script.Parent.Parent.Parent.Types)

local eggs: { Types.EggDef } = {
	{
		id = "GlimmerEgg",
		displayName = "Glimmer Egg",
		areaId = "GlimmerBurrows",
		currency = "Coins",
		price = 100,
		hugeChance = 0,
		pity = { hatches = 400, guarantee = "Legendary" },
		entries = {
			{ petId = "Pebblepup", weight = 60 },
			{ petId = "Rootmole", weight = 25 },
			{ petId = "Lanternbug", weight = 10 },
			{ petId = "Quartzfox", weight = 4 },
			{ petId = "Glimmerowl", weight = 0.9 },
			{ petId = "Burrowking", weight = 0.1 },
		},
	},
	{
		id = "GeodeEgg",
		displayName = "Geode Egg",
		areaId = "GeodeGrotto",
		currency = "Coins",
		price = 4_000,
		hugeChance = 0,
		pity = { hatches = 400, guarantee = "Legendary" },
		entries = {
			{ petId = "Geodecat", weight = 60 },
			{ petId = "Amethystsnail", weight = 25 },
			{ petId = "Shardhare", weight = 10 },
			{ petId = "Prismbat", weight = 4 },
			{ petId = "Gemgolem", weight = 0.9 },
			{ petId = "Amethystdrake", weight = 0.1 },
		},
	},
	{
		id = "SporeEgg",
		displayName = "Spore Egg",
		areaId = "FungalHollow",
		currency = "Coins",
		price = 200_000,
		hugeChance = 100_000,
		pity = { hatches = 350, guarantee = "Legendary" },
		entries = {
			{ petId = "Capling", weight = 60 },
			{ petId = "Glowtoad", weight = 25 },
			{ petId = "Mossling", weight = 10 },
			{ petId = "Sporemoth", weight = 4 },
			{ petId = "Myceliumelk", weight = 0.89 },
			{ petId = "Fungalwyrm", weight = 0.1 },
			{ petId = "Hollowsprite", weight = 0.01 },
		},
	},
	{
		id = "MagmaEgg",
		displayName = "Magma Egg",
		areaId = "MagmaVeins",
		currency = "Coins",
		price = 15_000_000,
		hugeChance = 100_000,
		pity = { hatches = 350, guarantee = "Legendary" },
		entries = {
			{ petId = "Cindercrab", weight = 60 },
			{ petId = "Embersalamander", weight = 25 },
			{ petId = "Obsidianram", weight = 10 },
			{ petId = "Magmahound", weight = 4 },
			{ petId = "Forgephoenix", weight = 0.89 },
			{ petId = "Veintitan", weight = 0.1 },
			{ petId = "Coreserpent", weight = 0.01 },
		},
	},
	{
		id = "VoidEgg",
		displayName = "Void Egg",
		areaId = "VoidCore",
		currency = "Coins",
		price = 1_800_000_000,
		hugeChance = 100_000,
		pity = { hatches = 300, guarantee = "Secret" },
		entries = {
			{ petId = "Nullwisp", weight = 70 },
			{ petId = "Riftlynx", weight = 25 },
			{ petId = "Gravitywhale", weight = 4.9999 },
			{ petId = "Starfallstag", weight = 0.0001 },
			{ petId = "Cometkit", weight = 0.00005 },
			{ petId = "Voidmaw", weight = 0.000004 },
		},
	},
	{
		-- Needs 3+ players hatching together, shared reveal.
		id = "PartyEgg",
		displayName = "Party Egg",
		areaId = "GlimmerBurrows",
		currency = "Coins",
		price = 500,
		hugeChance = 0,
		minPlayers = 3,
		entries = {
			{ petId = "Lanternbug", weight = 55 },
			{ petId = "Quartzfox", weight = 30 },
			{ petId = "Shardhare", weight = 10 },
			{ petId = "Partymole", weight = 5 },
		},
	},
	{
		-- Only hatchable while Void Rift weather is up (layers 4-5).
		id = "RiftEgg",
		displayName = "Rift Egg",
		areaId = "MagmaVeins",
		currency = "Coins",
		price = 30_000_000,
		hugeChance = 50_000,
		requiresWeather = "VoidRift",
		entries = {
			{ petId = "Magmahound", weight = 70 },
			{ petId = "Forgephoenix", weight = 25 },
			{ petId = "Veintitan", weight = 4.9 },
			{ petId = "Riftmoth", weight = 0.1 },
		},
	},
}

return eggs
