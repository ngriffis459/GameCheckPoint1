--!strict
-- World Boss (design spec section 7c). Spawns at :00 and :30 UTC on every
-- server at once. Rewards go to everyone with >= 1% damage or >= 45 s in
-- the arena; a failed fight still pays 30%.

local Types = require(script.Parent.Parent.Parent.Types)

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
		{
			id = "MeadowKing",
			displayName = "Meadow King",
			modelName = "MeadowKing",
			baseHp = 20_000,
			tierAreaId = "Meadow",
			attacks = { { id = "Slam", cooldown = 12, radius = 14, stunSeconds = 3 } },
			rewards = { gems = 20, traitShards = 5 },
			drops = {
				{ petId = "CloverStag", chance = 40 },
				{ petId = "CloverStag", chance = 4_000, huge = true },
			},
		},
		{
			id = "MagmaTitan",
			displayName = "Magma Titan",
			modelName = "MagmaTitan",
			baseHp = 80_000_000,
			tierAreaId = "Volcano",
			attacks = { { id = "Slam", cooldown = 10, radius = 18, stunSeconds = 3 } },
			rewards = { gems = 60, voidShards = 5, traitShards = 10 },
			drops = {
				{ petId = "CloverStag", chance = 40 },
				{ petId = "CloverStag", chance = 4_000, huge = true },
			},
		},
	},
}

return worldBoss
