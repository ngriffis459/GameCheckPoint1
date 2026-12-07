--!strict
-- One World Boss per layer tier (game1 spec section 4). Each slot picks the
-- boss for the highest layer any player in the server has unlocked, so new
-- players fight Pebble Titan while veterans get The Hollow Eye.

local Types = require(script.Parent.Parent.Parent.Types)

local function boss(
	id: string,
	name: string,
	tier: string,
	hp: number,
	gems: number,
	voidShards: number?,
	petId: string
): Types.BossDef
	return {
		id = id,
		displayName = name,
		modelName = id,
		baseHp = hp,
		tierAreaId = tier,
		attacks = {
			{ id = "Slam", cooldown = 12, radius = 14, stunSeconds = 3 },
			{ id = "AddWave", cooldown = 30, radius = 0, stunSeconds = 0 },
			{ id = "Sweep", cooldown = 18, radius = 30, stunSeconds = 2 },
		},
		rewards = { gems = gems, voidShards = voidShards, traitShards = 5 },
		drops = { { petId = petId, chance = 40 }, { petId = petId, chance = 4_000, huge = true } },
	}
end

local worldBoss: Types.WorldBossConfig = {
	intervalSeconds = 1800,
	stormIntervalSeconds = 900,
	warnSeconds = 120,
	maxFightSeconds = 240,
	arenaRadius = 80,
	participationMinDamageShare = 0.01,
	participationMinSeconds = 45,
	hpPerExtraPlayer = 0.6,
	failRewardShare = 0.3,
	topDamageGemMultiplier = 1.5,
	bosses = {
		boss("PebbleTitan", "Pebble Titan", "GlimmerBurrows", 20_000, 20, nil, "PebbleTitanJr"),
		boss("GeodeTyrant", "Geode Tyrant", "GeodeGrotto", 1_200_000, 30, nil, "TyrantShard"),
		boss("SporeMother", "Spore Mother", "FungalHollow", 80_000_000, 40, nil, "SporeChild"),
		boss("MagmaWyrm", "Magma Wyrm", "MagmaVeins", 6_000_000_000, 50, 5, "Wyrmling"),
		boss("HollowEye", "The Hollow Eye", "VoidCore", 500_000_000_000, 70, 15, "LittleEye"),
	},
}

return worldBoss
