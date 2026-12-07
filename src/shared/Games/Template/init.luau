--!strict
-- Template game. Copy this folder to start a new simulator; every system
-- reads content from here, so a new game is config + assets, not new code.

local Types = require(script.Parent.Parent.Types)

local config: Types.GameConfig = {
	id = "Template",
	displayName = "Template Simulator",
	currencyName = "Coins",
	rarities = require(script.Rarities),
	variants = require(script.Variants),
	pets = require(script.Pets),
	eggs = require(script.Eggs),
	areas = require(script.Areas),
	petSystem = {
		shinyChance = 500,
		goldenOnHatchChance = 40,
		shinyMultiplier = 2,
		hugeMultiplier = 5,
		baseEquipSlots = 3,
		baseStorage = 50,
		maxLuckMultiplier = 10,
		hatchCooldown = 1.5,
		hatchRange = 15,
		partyRange = 25,
		levelPowerBonus = 0.05,
	},
	buffs = require(script.Buffs),
	weather = require(script.Weather),
	serverShop = require(script.ServerShop),
	onboarding = {
		guaranteedRareByHatch = 3,
		guaranteedEpicByHatch = 15,
		starterCoins = 150, -- first Meadow Egg costs 100: hatch within ~30s
		starterPackDelaySeconds = 600,
		firstAreaTargetSeconds = 300,
		steps = {
			{
				id = "FirstHatch",
				text = "Walk up to the egg to hatch your first pet!",
				completeOn = "Hatch",
				count = 1,
			},
			{
				id = "Focus",
				text = "Tap a crystal to send your pets after it.",
				completeOn = "FocusBreakable",
				count = 1,
			},
			{
				id = "ThreePets",
				text = "Hatch 3 pets to fill your team.",
				completeOn = "Hatch",
				count = 3,
			},
			{
				id = "UnlockCaves",
				text = "Save up and open the Crystal Caves!",
				completeOn = "UnlockArea",
				count = 1,
			},
		},
	},
	social = {
		friendLuckPerFriend = 0.1,
		friendLuckCap = 0.5,
		groupId = 0,
		groupLuckBonus = 0.1,
		partyLuckBonus = 0.5,
		crossServerAnnounceMinRarity = "Secret",
	},
	indexRewards = {
		{ rarity = "Common", buff = "IndexCommon" },
		{ rarity = "Legendary", buff = "IndexLegendary" },
		{ variant = "Golden", buff = "IndexGolden" },
		{ shiny = true, buff = "IndexShiny" },
	},
	progression = {
		areaCostGrowth = 50,
		rebirthBaseCost = 1_000_000,
		rebirthCostGrowth = 3,
		rebirthCoinBonus = 0.25,
		offlineEarningsCapHours = 4,
		dailyStreakDays = 7,
	},
	weeklyEvent = {
		weekday = 7, -- Saturday
		hourUtc = 17, -- noon US Eastern
		durationHours = 2,
		buff = "LuckStorm",
	},
	traits = require(script.Traits),
	traitChance = 8,
	breakables = require(script.Breakables),
	worldBoss = require(script.Bosses),
	giantChest = { intervalSeconds = 600, stormIntervalSeconds = 180, warnSeconds = 30 },
	weatherSlotSeconds = 900,
	quests = require(script.Quests),
	dailyQuestCount = 3,
	weeklyQuestCount = 3,
	season = require(script.Season),
	monetization = require(script.Monetization),
}

return table.freeze(config)
