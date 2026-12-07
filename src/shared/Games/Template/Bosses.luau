--!strict
-- World Boss: spawns on a timer, everyone's pets fight it together, and
-- anyone who dealt at least minDamageShare of its health gets rewards.

local Types = require(script.Parent.Parent.Parent.Types)

local bosses: { Types.BossDef } = {
	{
		id = "MeadowKing",
		displayName = "Meadow King",
		areaId = "Meadow",
		health = 50_000,
		spawnEverySeconds = 1_800,
		fightSeconds = 180,
		minDamageShare = 0.02,
		rewardEgg = "MeadowEgg",
		rewardCoins = 2_500,
	},
	{
		id = "MagmaTitan",
		displayName = "Magma Titan",
		areaId = "Volcano",
		health = 50_000_000,
		spawnEverySeconds = 1_800,
		fightSeconds = 180,
		minDamageShare = 0.02,
		rewardEgg = "RiftEgg",
		rewardCoins = 1_000_000,
	},
}

return bosses
