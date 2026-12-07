--!strict
-- Quest pool. Each reset, dailyQuestCount daily and weeklyQuestCount weekly
-- quests are drawn per player. Quests feed season XP.

local Types = require(script.Parent.Parent.Parent.Types)

local quests: { Types.QuestDef } = {
	{
		id = "D_Hatch25",
		cadence = "Daily",
		goal = "HatchEggs",
		target = 25,
		rewardCoins = 1_000,
		seasonXp = 100,
	},
	{
		id = "D_Break200",
		cadence = "Daily",
		goal = "BreakObjects",
		target = 200,
		rewardCoins = 1_000,
		seasonXp = 100,
	},
	{
		id = "D_Boss1",
		cadence = "Daily",
		goal = "DefeatBoss",
		target = 1,
		rewardBuff = "LuckPotion",
		seasonXp = 150,
	},
	{
		id = "D_Friends10",
		cadence = "Daily",
		goal = "PlayWithFriends",
		target = 10,
		rewardBuff = "LuckPotion",
		seasonXp = 150,
	}, -- minutes
	{
		id = "W_Hatch500",
		cadence = "Weekly",
		goal = "HatchEggs",
		target = 500,
		rewardBuff = "ShinyPotion",
		seasonXp = 600,
	},
	{
		id = "W_Craft5",
		cadence = "Weekly",
		goal = "CraftPets",
		target = 5,
		rewardBuff = "LuckPotion",
		seasonXp = 500,
	},
	{
		id = "W_Boss5",
		cadence = "Weekly",
		goal = "DefeatBoss",
		target = 5,
		rewardBuff = "ShinyPotion",
		seasonXp = 700,
	},
}

return quests
