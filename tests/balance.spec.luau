--!strict
-- Balance targets (design spec section 16) and roll accuracy (section 3).
--   luau tests/balance.spec.luau
-- The data below mirrors src/shared/Games/Template. Keep them in sync when
-- tuning; the CLI can't load Roblox-typed config directly.

local PetMath = require("../src/shared/PetMath")
local Balance = require("../src/shared/Balance")

local failures = 0
local function check(name: string, cond: boolean, detail: string?)
	if not cond then
		failures += 1
		print(`FAIL {name} {detail or ""}`)
	else
		print(`ok   {name} {detail or ""}`)
	end
end

-- Deterministic RNG so results are reproducible (Luau's math.random is PCG).
local function makeRng(seed: number): () -> number
	math.randomseed(seed)
	return function()
		return math.random()
	end
end

local rarities = {
	Common = { order = 1, luckAffected = false },
	Uncommon = { order = 2, luckAffected = false },
	Rare = { order = 3, luckAffected = true },
	Epic = { order = 4, luckAffected = true },
	Legendary = { order = 5, luckAffected = true },
	Mythic = { order = 6, luckAffected = true },
}
local pets = {
	Bunny = { rarity = "Common", basePower = 1 },
	Fox = { rarity = "Uncommon", basePower = 2 },
	Owl = { rarity = "Rare", basePower = 5 },
	GemMole = { rarity = "Epic", basePower = 12 },
	EmberPup = { rarity = "Legendary", basePower = 40 },
	CloverStag = { rarity = "Mythic", basePower = 150 },
}
local meadowEgg = {
	price = 100,
	entries = {
		{ petId = "Bunny", weight = 60 },
		{ petId = "Fox", weight = 25 },
		{ petId = "Owl", weight = 10 },
		{ petId = "GemMole", weight = 4 },
		{ petId = "EmberPup", weight = 0.9 },
		{ petId = "CloverStag", weight = 0.1 },
	},
}
local breakables = {
	{ hpMultiplier = 1, coinMultiplier = 1, spawnWeight = 70 },
	{ hpMultiplier = 4, coinMultiplier = 5, spawnWeight = 25 },
	{ hpMultiplier = 25, coinMultiplier = 30, spawnWeight = 5 },
}
local areas = {
	{ id = "Meadow", order = 1, unlockCost = 0, baseHp = 10, baseCoins = 12 },
	{ id = "CrystalCaves", order = 2, unlockCost = 5_000, baseHp = 600, baseCoins = 120 },
}

-- 1. Displayed odds match rolls within 2% (relative) over 1,000,000 rolls.
do
	local rng = makeRng(42)
	local counts: { [string]: number } = {}
	local N = 1_000_000
	for _ = 1, N do
		local id = PetMath.rollEntry(meadowEgg, pets, rarities, 1, 10, rng, nil)
		counts[id] = (counts[id] or 0) + 1
	end
	for _, o in PetMath.odds(meadowEgg, pets, rarities, 1, 10) do
		local observed = (counts[o.petId] or 0) / N
		-- Relative 2% for common tiers; rare tiers get a 3-sigma band instead.
		local sigma = math.sqrt(o.chance * (1 - o.chance) / N)
		local tol = math.max(o.chance * 0.02, 3 * sigma)
		check(
			`odds {o.petId}`,
			math.abs(observed - o.chance) <= tol,
			`expected {o.chance} got {observed}`
		)
	end
end

-- 2. Luck multiplies only luck-affected tiers and respects the cap.
do
	local base = PetMath.odds(meadowEgg, pets, rarities, 1, 10)
	local lucky = PetMath.odds(meadowEgg, pets, rarities, 50, 10)
	local capped = PetMath.odds(meadowEgg, pets, rarities, 10, 10)
	check("luck raises Rare", lucky[3].chance > base[3].chance)
	check("luck lowers Common", lucky[1].chance < base[1].chance)
	check("luck cap", math.abs(lucky[3].chance - capped[3].chance) < 1e-12)
end

-- 3. Onboarding/pity floor: forced minimum tier always lands.
do
	local rng = makeRng(7)
	local ok = true
	for _ = 1, 10_000 do
		local id = PetMath.rollEntry(meadowEgg, pets, rarities, 1, 10, rng, 3)
		if rarities[pets[id].rarity].order < 3 then
			ok = false
		end
	end
	check("Rare floor holds", ok)
	-- A floor above anything in the egg is ignored instead of breaking.
	local id = PetMath.rollEntry(meadowEgg, pets, rarities, 1, 10, makeRng(1), 99)
	check("floor above egg ignored", pets[id] ~= nil)
end

-- 4. Trait roll respects area restrictions.
do
	local traits = {
		{ id = "Swift", weight = 30 },
		{ id = "Voidtouched", weight = 1000, onlyFromAreas = { "TheVoid" } },
	}
	local rng = makeRng(3)
	local sawVoid = false
	for _ = 1, 5000 do
		if PetMath.rollTrait(traits, 1, "Meadow", rng) == "Voidtouched" then
			sawVoid = true
		end
	end
	check("Voidtouched only in The Void", not sawVoid)
end

-- 5. Balance: first hatch <= 30 s, Crystal Caves in 4-6 min (+-25%).
do
	local firstHatch, caves = {}, {}
	for seed = 1, 25 do
		local r = Balance.simulate({
			petMath = PetMath,
			pets = pets,
			rarities = rarities,
			breakables = breakables,
			areas = areas,
			eggs = { Meadow = meadowEgg },
			starterCoins = 150,
			slots = 3,
			guaranteedRareByHatch = 3,
			guaranteedEpicByHatch = 15,
			hatchesPerArea = 15,
			efficiency = 0.75,
			rng = makeRng(seed),
			maxSeconds = 3600,
		})
		table.insert(firstHatch, r.firstHatchSeconds or math.huge)
		table.insert(caves, r.areaUnlockSeconds.CrystalCaves or math.huge)
	end
	table.sort(caves)
	local median = caves[13]
	check("first hatch <= 30s", math.max(table.unpack(firstHatch)) <= 30)
	check("Crystal Caves median in 3-7.5 min", median >= 180 and median <= 450, `median {median}s`)
end

if failures > 0 then
	error(`{failures} check(s) failed`)
end
print("All balance checks passed")
