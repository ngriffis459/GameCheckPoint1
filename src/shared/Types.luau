--!strict
-- Shared type definitions. Anything that crosses the client/server boundary
-- (remote payloads, profile schema, game config) is typed here so both sides agree.

export type RarityId =
	"Common"
	| "Uncommon"
	| "Rare"
	| "Epic"
	| "Legendary"
	| "Mythic"
	| "Secret"
	| "Celestial"
	| "Void"

export type CurrencyId = "Coins" | "Gems" | "VoidShards" | "TraitShards"

export type VariantId = "Normal" | "Golden" | "Rainbow"

-- Effect layers stack: each rarity keeps every layer below it and adds one.
export type EffectLayer =
	"Outline"
	| "Glow"
	| "Particles"
	| "Trail"
	| "RuneRing"
	| "Glitch"
	| "StarCloak"
	| "VoidInversion"

export type RarityDef = {
	id: RarityId,
	order: number, -- 1 = most common; used for sorting and luck math
	color: Color3,
	addsLayer: EffectLayer?,
	announce: boolean, -- server-wide hatch announcement
	serialized: boolean, -- tracks "#N of M ever hatched"
	luckAffected: boolean, -- luck boosts multiply this tier's weight
}

export type VariantDef = {
	id: VariantId,
	multiplier: number,
	craftFrom: VariantId?, -- crafted from 5 of this variant
	craftCost: number?,
}

export type PetDef = {
	id: string,
	displayName: string,
	rarity: RarityId,
	basePower: number,
	modelName: string, -- asset name under ReplicatedStorage/Assets/Pets
	canBeHuge: boolean,
}

export type BuffEffect = {
	luck: number?, -- multiplier added to the luck stack (0.2 = +20%)
	goldenChance: number?, -- multiplier on Golden-on-hatch chance
	shinyChance: number?, -- multiplier on Shiny chance
	hugeChance: number?,
	coins: number?, -- multiplier on currency earned
	hatchSpeed: number?,
}

export type BuffSource =
	"Potion"
	| "Weather"
	| "Friends"
	| "ServerLuck"
	| "Index"
	| "Group"
	| "Event"
	| "Pass"

export type BuffDef = {
	id: string,
	displayName: string,
	source: BuffSource,
	effect: BuffEffect,
	durationSeconds: number?, -- nil = permanent while the source lasts
	stackable: boolean, -- potions stack duration; others refresh
}

export type EggEntry = {
	petId: string,
	weight: number,
}

export type EggDef = {
	id: string,
	displayName: string,
	areaId: string,
	currency: "Coins" | "Robux",
	price: number, -- coins, or developer product id when currency == "Robux"
	entries: { EggEntry },
	hugeChance: number, -- 1 in N, 0 = never
	pity: { hatches: number, guarantee: RarityId }?, -- meter fills per hatch; full = guaranteed tier or better
	minPlayers: number?, -- Party Egg: needs this many players hatching nearby
	requiresWeather: string?, -- only hatchable during this weather (e.g. Void Rift)
	availableUntil: number?, -- unix time; limited event eggs
}

export type WeatherDef = {
	id: string,
	displayName: string,
	areaIds: { string }, -- areas this weather can roll in
	weight: number,
	durationSeconds: number,
	buff: string?, -- BuffDef id applied to everyone in the area
	opensEgg: string?, -- EggDef id that becomes hatchable
}

export type ShopStock = {
	itemId: string, -- egg id or buff (potion) id
	kind: "Egg" | "Potion",
	weight: number,
	price: number,
	quantity: number, -- per player per restock
}

export type ServerShopConfig = {
	restockSeconds: number,
	slots: number,
	stock: { ShopStock },
}

export type OnboardingConfig = {
	guaranteedRareByHatch: number, -- first Rare no later than this hatch
	guaranteedEpicByHatch: number,
	starterCoins: number, -- enough for the first hatch within ~30s
	starterPackDelaySeconds: number,
}

export type SocialConfig = {
	friendLuckPerFriend: number,
	friendLuckCap: number,
	groupId: number, -- 0 = none
	groupLuckBonus: number,
	partyLuckBonus: number,
	crossServerAnnounceMinRarity: RarityId,
}

export type IndexReward = {
	rarity: RarityId?, -- complete every pet of this rarity
	variant: VariantId?, -- ...in this variant
	shiny: boolean?,
	buff: string, -- permanent BuffDef id
}

export type ProgressionConfig = {
	areaCostGrowth: number, -- each area costs roughly this multiple of the last
	rebirthBaseCost: number,
	rebirthCostGrowth: number,
	rebirthCoinBonus: number, -- permanent coin multiplier per rebirth
	offlineEarningsCapHours: number,
	dailyStreakDays: number,
}

export type WeeklyEventConfig = {
	weekday: number, -- 1 = Sunday ... 7 = Saturday, UTC
	hourUtc: number,
	durationHours: number,
	buff: string,
}

-- Look of an area: floor, props and the lighting the client blends to when a
-- player walks in. Purely visual; nothing here affects gameplay.
export type AreaDecor =
	"Trees"
	| "Crystals"
	| "Lava"
	| "Clouds"
	| "VoidShards"
	| "Burrow" -- roots and hanging lanterns
	| "Geodes" -- cracked hollow geodes lined with crystals
	| "Mushrooms" -- glowing mushroom forest

export type AreaTheme = {
	floorColor: Color3,
	floorMaterial: Enum.Material,
	wallColor: Color3,
	accentColor: Color3, -- gates, glowing props
	decor: AreaDecor,
	ceiling: boolean?, -- enclose the area (caves); taller walls and a rock roof
	clockTime: number, -- 0-24
	ambient: Color3,
	outdoorAmbient: Color3,
	brightness: number,
	fogColor: Color3, -- Atmosphere color
	haze: number, -- Atmosphere haze, 0-10
	density: number, -- Atmosphere density, 0-1
}

export type AreaDef = {
	id: string,
	displayName: string,
	order: number,
	unlockCost: number,
	theme: AreaTheme?,
}

export type PetSystemConfig = {
	shinyChance: number, -- 1 in N, independent roll on every hatch
	goldenOnHatchChance: number, -- 1 in N, hatch directly as Golden
	shinyMultiplier: number,
	hugeMultiplier: number,
	baseEquipSlots: number,
	baseStorage: number,
	maxLuckMultiplier: number,
}

export type ProductDef = {
	id: number, -- Creator Dashboard id (0 until created)
	robux: number, -- target price, for reference and balancing
	grantsBuff: string?,
}

export type MonetizationConfig = {
	gamePasses: { [string]: ProductDef },
	developerProducts: { [string]: ProductDef },
}

export type TraitDef = {
	id: string,
	displayName: string,
	weight: number, -- relative chance among traits
	effect: BuffEffect, -- applied while the pet is equipped
	powerMultiplier: number?,
	scale: number?, -- visual size, e.g. Giant
}

export type BreakableDef = {
	id: string,
	displayName: string,
	areaId: string,
	health: number, -- damage needed, dealt by equipped pets' power
	coins: number,
	spawnWeight: number,
	eggDropChance: number?, -- 1 in N to drop an egg
	eggDrop: string?,
}

export type BossDef = {
	id: string,
	displayName: string,
	areaId: string,
	health: number, -- scaled by player count at spawn
	spawnEverySeconds: number,
	fightSeconds: number,
	minDamageShare: number, -- fraction of health needed to earn rewards
	rewardEgg: string,
	rewardCoins: number,
}

export type QuestGoal =
	"HatchEggs"
	| "BreakObjects"
	| "DefeatBoss"
	| "EarnCoins"
	| "CraftPets"
	| "PlayWithFriends"

export type QuestDef = {
	id: string,
	cadence: "Daily" | "Weekly",
	goal: QuestGoal,
	target: number,
	areaId: string?,
	rewardCoins: number?,
	rewardBuff: string?,
	seasonXp: number,
}

export type SeasonTier = {
	xp: number, -- cumulative XP to reach this tier
	free: { coins: number?, buff: string?, egg: string?, petId: string? }?,
	premium: { coins: number?, buff: string?, egg: string?, petId: string? }?,
}

export type SeasonConfig = {
	id: string,
	displayName: string,
	startsAt: number, -- unix time
	endsAt: number,
	premiumProduct: string, -- key in monetization.gamePasses
	tiers: { SeasonTier },
}

export type GameConfig = {
	id: string,
	displayName: string,
	currencyName: string,
	rarities: { RarityDef },
	variants: { VariantDef },
	pets: { PetDef },
	eggs: { EggDef },
	areas: { AreaDef },
	petSystem: PetSystemConfig,
	buffs: { BuffDef },
	weather: { WeatherDef },
	serverShop: ServerShopConfig,
	onboarding: OnboardingConfig,
	social: SocialConfig,
	indexRewards: { IndexReward },
	progression: ProgressionConfig,
	weeklyEvent: WeeklyEventConfig,
	traits: { TraitDef },
	breakables: { BreakableDef },
	bosses: { BossDef },
	quests: { QuestDef },
	dailyQuestCount: number,
	weeklyQuestCount: number,
	season: SeasonConfig,
	monetization: MonetizationConfig,
}

export type OwnedPet = {
	uid: string,
	petId: string,
	variant: VariantId,
	shiny: boolean,
	huge: boolean,
	trait: string?,
	level: number,
	xp: number,
	serial: number?,
}

export type PlayerProfile = {
	version: number,
	currencies: { [CurrencyId]: number },
	rebirths: number,
	unlockedAreas: { string },
	pets: { [string]: OwnedPet }, -- keyed by uid
	equipped: { string }, -- list of uids
	pity: { [string]: number }, -- eggId -> pity meter progress
	totalHatches: number,
	index: { [string]: boolean }, -- "petId:variant:shiny" discovered
	activeBuffs: { [string]: number }, -- buff id -> expiry unix time
	ownedPasses: { string },
	processedReceipts: { [string]: boolean }, -- purchase ids already granted
	receiptOrder: { string }, -- oldest first, capped so the profile can't grow forever
	loginStreak: number,
	lastLogin: number,
	lastCoinRate: number, -- coins/sec when last seen, for offline earnings
	onboarded: boolean,
	starterPackSeen: boolean,
	quests: { [string]: number }, -- active quest id -> progress
	questsResetAt: { daily: number, weekly: number },
	season: {
		id: string,
		xp: number,
		premium: boolean,
		claimedFree: { number },
		claimedPremium: { number },
	},
}

return nil
