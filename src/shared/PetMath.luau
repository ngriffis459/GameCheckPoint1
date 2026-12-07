--!strict
-- Pure pet math: egg odds, rolls, traits and pet power. No Roblox services
-- and no requires, so the server, the odds UI, the balance test and the
-- unit tests all use the exact same functions.
--
-- `rng` is a function returning a float in [0, 1), e.g. function() return
-- random:NextNumber() end. Tests pass a seeded or forced one.

export type Rng = () -> number

type Entry = { petId: string, weight: number }
type Egg = { entries: { Entry } }
type PetLite = { rarity: string, basePower: number }
type RarityLite = { order: number, luckAffected: boolean }
type TraitLite = { id: string, weight: number, onlyFromAreas: { string }? }

export type Odds = { petId: string, chance: number }

local PetMath = {}

-- Effective weights after luck. Luck multiplies the weight of luck-affected
-- tiers, capped at maxLuck. minOrder (pity/onboarding) drops lower tiers.
local function weights(
	egg: Egg,
	pets: { [string]: PetLite },
	rarities: { [string]: RarityLite },
	luck: number,
	maxLuck: number,
	minOrder: number?
): ({ number }, number)
	local list = {}
	local total = 0
	local mult = math.clamp(luck, 1, maxLuck)
	for i, entry in egg.entries do
		local pet = pets[entry.petId]
		local rarity = pet and rarities[pet.rarity]
		local w = 0
		if rarity and (minOrder == nil or rarity.order >= minOrder) then
			w = if rarity.luckAffected then entry.weight * mult else entry.weight
		end
		list[i] = w
		total += w
	end
	return list, total
end

-- Odds shown to players. Generated from the same weights the server rolls.
function PetMath.odds(
	egg: Egg,
	pets: { [string]: PetLite },
	rarities: { [string]: RarityLite },
	luck: number,
	maxLuck: number
): { Odds }
	local list, total = weights(egg, pets, rarities, luck, maxLuck, nil)
	local out = {}
	for i, entry in egg.entries do
		table.insert(
			out,
			{ petId = entry.petId, chance = if total > 0 then list[i] / total else 0 }
		)
	end
	return out
end

-- Highest rarity order available in an egg (used to clamp guarantees).
function PetMath.maxOrder(
	egg: Egg,
	pets: { [string]: PetLite },
	rarities: { [string]: RarityLite }
): number
	local best = 0
	for _, entry in egg.entries do
		local pet = pets[entry.petId]
		local rarity = pet and rarities[pet.rarity]
		if rarity and rarity.order > best then
			best = rarity.order
		end
	end
	return best
end

-- Picks a pet id. If minOrder is above anything the egg has, it is ignored.
function PetMath.rollEntry(
	egg: Egg,
	pets: { [string]: PetLite },
	rarities: { [string]: RarityLite },
	luck: number,
	maxLuck: number,
	rng: Rng,
	minOrder: number?
): string
	local floor = minOrder
	if floor and floor > PetMath.maxOrder(egg, pets, rarities) then
		floor = nil
	end
	local list, total = weights(egg, pets, rarities, luck, maxLuck, floor)
	local pick = rng() * total
	for i, entry in egg.entries do
		pick -= list[i]
		if pick < 0 and list[i] > 0 then
			return entry.petId
		end
	end
	-- Floating point edge: return the last entry with weight.
	for i = #egg.entries, 1, -1 do
		if list[i] > 0 then
			return egg.entries[i].petId
		end
	end
	return egg.entries[1].petId
end

-- "1 in n" roll with a chance multiplier. n <= 0 means never.
function PetMath.oneIn(n: number, chanceMult: number, rng: Rng): boolean
	if n <= 0 then
		return false
	end
	return rng() < math.min(chanceMult / n, 1)
end

-- Rolls a trait: 1 in traitChance hatches get one, then a weighted pick of
-- traits allowed in this area.
function PetMath.rollTrait(
	traits: { TraitLite },
	traitChance: number,
	areaId: string,
	rng: Rng
): string?
	if not PetMath.oneIn(traitChance, 1, rng) then
		return nil
	end
	local allowed = {}
	local total = 0
	for _, trait in traits do
		if trait.onlyFromAreas == nil or table.find(trait.onlyFromAreas, areaId) then
			table.insert(allowed, trait)
			total += trait.weight
		end
	end
	local pick = rng() * total
	for _, trait in allowed do
		pick -= trait.weight
		if pick < 0 then
			return trait.id
		end
	end
	return if #allowed > 0 then allowed[#allowed].id else nil
end

export type PowerParams = {
	basePower: number,
	variantMult: number,
	shiny: boolean,
	shinyMult: number,
	huge: boolean,
	hugeMult: number,
	level: number,
	levelBonus: number,
	traitPower: number, -- +fraction from the trait's power effect
}

function PetMath.power(p: PowerParams): number
	return p.basePower
		* p.variantMult
		* (if p.shiny then p.shinyMult else 1)
		* (if p.huge then p.hugeMult else 1)
		* (1 + p.levelBonus * (p.level - 1))
		* (1 + p.traitPower)
end

return PetMath
