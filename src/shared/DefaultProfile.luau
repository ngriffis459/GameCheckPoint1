--!strict
-- New-player template. ProfileStore deep-copies and reconciles it, so new
-- fields added here appear for existing players automatically. Renames or
-- removals need a migration in PlayerData.

local Config = require(script.Parent.Config)

return table.freeze({
	version = Config.PROFILE_VERSION,
	currencies = { Coins = 0, Gems = 0, VoidShards = 0, TraitShards = 0 },
	rebirths = 0,
	unlockedAreas = { "Meadow" },
	pets = {},
	nextPetId = 1,
	equipped = {},
	pity = {},
	totalHatches = 0,
	index = {},
	activeBuffs = {},
	ownedPasses = {},
	processedReceipts = {},
	receiptOrder = {},
	loginStreak = 0,
	lastLogin = 0,
	lastCoinRate = 0,
	starterPackSeen = false,
	shopPurchases = { restock = 0, counts = {} },
	onboarded = false,
	onboardingStep = 1,
	onboardingProgress = 0,
	quests = {
		daily = {},
		weekly = {},
		dailyAt = 0,
		weeklyAt = 0,
		rerollsUsed = 0,
		bonusClaimed = false,
	},
	season = {
		id = "",
		xp = 0,
		premium = false,
		claimedFree = {},
		claimedPremium = {},
		capDay = 0,
		bossXpToday = 0,
		chestXpToday = 0,
	},
	titles = {},
	eggSkins = {},
})
