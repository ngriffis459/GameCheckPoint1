--!strict
-- Pure balance simulation (design spec section 16). Simulates an idle,
-- no-Robux player who equips their best pets, hatches the current area's
-- egg while building a team, then saves for the next area.
-- No Roblox services; PetMath and the game data are passed in, so this
-- runs in Studio (TestEZ) and in the Luau CLI test.

export type Params = {
	petMath: any,
	pets: { [string]: { rarity: string, basePower: number } },
	rarities: { [string]: { order: number, luckAffected: boolean } },
	breakables: { { hpMultiplier: number, coinMultiplier: number, spawnWeight: number } },
	areas: { { id: string, order: number, unlockCost: number, baseHp: number, baseCoins: number } },
	eggs: { [string]: { price: number, entries: { { petId: string, weight: number } } } }, -- by area id
	starterCoins: number,
	slots: number,
	guaranteedRareByHatch: number,
	guaranteedEpicByHatch: number,
	hatchesPerArea: number, -- hatches before the player starts saving
	efficiency: number, -- fraction of time pets are actually hitting (travel, retargeting)
	rng: () -> number,
	maxSeconds: number,
}

export type Result = {
	firstHatchSeconds: number?,
	areaUnlockSeconds: { [string]: number },
}

local Balance = {}

-- Average coins earned per point of damage in an area, weighted by the
-- spawn mix of breakables.
function Balance.coinsPerDamage(params: Params, area: { baseHp: number, baseCoins: number }): number
	local coins, hp = 0, 0
	for _, def in params.breakables do
		coins += def.spawnWeight * def.coinMultiplier * area.baseCoins
		hp += def.spawnWeight * def.hpMultiplier * area.baseHp
	end
	return if hp > 0 then coins / hp else 0
end

function Balance.simulate(params: Params): Result
	local result: Result = { firstHatchSeconds = nil, areaUnlockSeconds = {} }
	local coins = params.starterCoins
	local powers: { number } = {}
	local totalHatches = 0
	local areaIndex = 1
	local hatchesHere = 0
	local rareOrder = params.rarities.Rare.order
	local epicOrder = params.rarities.Epic.order

	local function teamPower(): number
		table.sort(powers, function(a, b)
			return a > b
		end)
		local sum = 0
		for i = 1, math.min(params.slots, #powers) do
			sum += powers[i]
		end
		return sum
	end

	local power = 0
	for t = 1, params.maxSeconds do
		local area = params.areas[areaIndex]
		local nextArea = params.areas[areaIndex + 1]
		local egg = params.eggs[area.id]

		coins += power * params.efficiency * Balance.coinsPerDamage(params, area)

		local building = #powers < params.slots or hatchesHere < params.hatchesPerArea
		if egg and building and coins >= egg.price then
			coins -= egg.price
			totalHatches += 1
			hatchesHere += 1
			local minOrder = nil
			if totalHatches == params.guaranteedRareByHatch then
				minOrder = rareOrder
			elseif totalHatches == params.guaranteedEpicByHatch then
				minOrder = epicOrder
			end
			local petId = params.petMath.rollEntry(
				egg,
				params.pets,
				params.rarities,
				1,
				1,
				params.rng,
				minOrder
			)
			table.insert(powers, params.pets[petId].basePower)
			power = teamPower()
			result.firstHatchSeconds = result.firstHatchSeconds or t
		elseif nextArea and not building and coins >= nextArea.unlockCost then
			coins -= nextArea.unlockCost
			areaIndex += 1
			hatchesHere = 0
			result.areaUnlockSeconds[nextArea.id] = t
		end

		if not nextArea and not building then
			break
		end
	end
	return result
end

return Balance
