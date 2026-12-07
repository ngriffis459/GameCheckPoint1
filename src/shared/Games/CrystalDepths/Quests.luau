--!strict
-- Quest pools (design spec section 8). Each player draws dailyCount daily
-- and weeklyCount weekly quests, with targets scaled to their highest area.
-- A daily set should take 15-25 minutes of normal play and never needs Robux.

local Types = require(script.Parent.Parent.Parent.Types)

local function byArea(
	meadow: number,
	caves: number,
	volcano: number,
	sky: number,
	void: number
): { [string]: number }
	return {
		GlimmerBurrows = meadow,
		GeodeGrotto = caves,
		FungalHollow = volcano,
		MagmaVeins = sky,
		VoidCore = void,
	}
end

local quests: Types.QuestConfig = {
	dailyCount = 3,
	weeklyCount = 5,
	freeRerollsPerDay = 1,
	dailyCompletionBonus = { gems = 30, buffId = "LuckPotion" },
	daily = {
		{
			id = "D_Hatch",
			type = "HatchEggs",
			weight = 30,
			countByArea = byArea(30, 50, 50, 60, 60),
			rewards = { gems = 10, seasonXp = 150 },
		},
		{
			id = "D_Break",
			type = "BreakBreakables",
			weight = 30,
			countByArea = byArea(200, 300, 300, 400, 400),
			rewards = { gems = 10, seasonXp = 150 },
		},
		{
			id = "D_Crystals",
			type = "BreakBreakables",
			weight = 15,
			countByArea = byArea(40, 60, 60, 80, 80),
			filter = { kind = "Crystal" },
			rewards = { gems = 12, seasonXp = 150 },
		},
		{
			id = "D_Giant",
			type = "BreakGiantChest",
			weight = 15,
			countByArea = byArea(1, 1, 1, 1, 1),
			rewards = { gems = 15, seasonXp = 150 },
		},
		{
			id = "D_Boss",
			type = "JoinBoss",
			weight = 20,
			countByArea = byArea(1, 1, 1, 1, 1),
			rewards = { gems = 15, seasonXp = 150, buffId = "LuckPotion" },
		},
		{
			id = "D_Golden",
			type = "CraftVariant",
			weight = 10,
			countByArea = byArea(1, 1, 1, 1, 1),
			filter = { variant = "Golden" },
			rewards = { gems = 15, seasonXp = 150 },
		},
		{
			id = "D_Friend",
			type = "PlayWithFriend",
			weight = 15,
			countByArea = byArea(10, 10, 10, 10, 10),
			rewards = { gems = 15, seasonXp = 150, buffId = "LuckPotion" },
		},
		{
			id = "D_Coins",
			type = "EarnCoins",
			weight = 20,
			countByArea = byArea(5_000, 150_000, 8_000_000, 600_000_000, 50_000_000_000),
			rewards = { gems = 10, seasonXp = 150 },
		},
		{
			id = "D_Weather",
			type = "HatchDuringWeather",
			weight = 10,
			countByArea = byArea(10, 10, 10, 10, 10),
			filter = { weatherId = "MeteorShower" },
			rewards = { gems = 12, seasonXp = 150 },
		},
	},
	weekly = {
		{
			id = "W_Hatch",
			type = "HatchEggs",
			weight = 30,
			countByArea = byArea(500, 1_000, 1_000, 1_000, 1_000),
			rewards = { gems = 60, seasonXp = 1_000 },
		},
		{
			id = "W_Break",
			type = "BreakBreakables",
			weight = 30,
			countByArea = byArea(3_000, 5_000, 5_000, 5_000, 5_000),
			rewards = { gems = 60, seasonXp = 1_000 },
		},
		{
			id = "W_Giant",
			type = "BreakGiantChest",
			weight = 20,
			countByArea = byArea(10, 10, 10, 10, 10),
			rewards = { gems = 80, seasonXp = 1_000 },
		},
		{
			id = "W_Boss",
			type = "JoinBoss",
			weight = 25,
			countByArea = byArea(8, 8, 8, 8, 8),
			rewards = { gems = 80, seasonXp = 1_000, buffId = "ShinyPotion" },
		},
		{
			id = "W_Rainbow",
			type = "CraftVariant",
			weight = 15,
			countByArea = byArea(1, 3, 3, 3, 3),
			filter = { variant = "Rainbow" },
			rewards = { gems = 80, seasonXp = 1_000 },
		},
		{
			id = "W_Friend",
			type = "PlayWithFriend",
			weight = 20,
			countByArea = byArea(60, 60, 60, 60, 60),
			rewards = { gems = 80, seasonXp = 1_000 },
		},
		{
			id = "W_Weather",
			type = "HatchDuringWeather",
			weight = 15,
			countByArea = byArea(100, 100, 100, 100, 100),
			filter = { weatherId = "Eclipse" },
			rewards = { gems = 60, seasonXp = 1_000 },
		},
	},
}

return quests
