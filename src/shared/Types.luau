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
	breakableSpawn: number?, -- area-wide breakable spawn rate multiplier (weather)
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
	currency: CurrencyId,
	quantity: number, -- per player per restock
}

export type ServerShopConfig = {
	restockSeconds: number,
	slots: number,
	stock: { ShopStock },
}

export type OnboardingStep = {
	id: string,
	text: string,
	completeOn: "Hatch" | "FocusBreakable" | "EquipPet" | "UnlockArea" | "ClaimQuest",
	count: number?,
}

export type OnboardingConfig = {
	guaranteedRareByHatch: number, -- first Rare no later than this hatch
	guaranteedEpicByHatch: number,
	starterCoins: number, -- enough for the first hatch within ~30s
	starterPackDelaySeconds: number,
	steps: { OnboardingStep },
	firstAreaTargetSeconds: number, -- balance target used by the balance test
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
	baseHp: number, -- CoinPile HP in this area
	baseCoins: number, -- CoinPile reward in this area
	maxBreakables: number, -- alive at once in this area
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
	hatchCooldown: number, -- seconds per open; FastHatch halves it
	hatchRange: number, -- studs from the egg stand
	partyRange: number, -- studs: players near a Party Egg count toward minPlayers
	levelPowerBonus: number, -- +fraction power per level above 1
}

export type ProductDef = {
	id: number, -- Creator Dashboard id (0 until created)
	robux: number, -- target price, for reference and balancing
	grantsBuff: string?,
	-- Roblox treats paid luck boosts like paid random items: show the numeric
	-- effect before purchase and hide them where ArePaidRandomItemsRestricted.
	paidRandom: boolean?,
}

export type MonetizationConfig = {
	gamePasses: { [string]: ProductDef },
	developerProducts: { [string]: ProductDef },
}

export type BreakableKind = "CoinPile" | "Crystal" | "Chest" | "GiantChest"

export type TraitEffect = {
	power: number?, -- +fraction, e.g. 1 = x2 power
	attackSpeed: number?,
	coins: number?, -- +fraction on coins from this pet's hits
	damageVs: { [BreakableKind]: number }?,
	bossDamage: number?,
	gemDrop: number?,
	luck: number?, -- player-wide, capped by stackCap
	goldenChance: number?, -- player-wide, capped by stackCap
}

export type TraitDef = {
	id: string,
	displayName: string,
	weight: number,
	effect: TraitEffect,
	stackCap: number?, -- cap for player-wide effects (luck, goldenChance)
	onlyFromAreas: { string }?,
	announce: boolean,
}

export type BreakableDef = {
	kind: BreakableKind,
	hpMultiplier: number, -- x area baseHp
	coinMultiplier: number, -- x area baseCoins
	gemChance: number, -- 0-1
	gems: number?,
	potionTable: { { buffId: string, weight: number } }?,
	potionChance: number?, -- 0-1
	spawnWeight: number, -- 0 for timed kinds (GiantChest)
	respawnSeconds: number?,
	modelName: string,
}

export type BossDef = {
	id: string,
	displayName: string,
	modelName: string,
	baseHp: number,
	tierAreaId: string, -- HP scales up if participants have later areas
	attacks: { { id: string, cooldown: number, radius: number, stunSeconds: number } }, -- client telegraphs
	rewards: { gems: number, voidShards: number?, traitShards: number },
	drops: { { petId: string, chance: number, huge: boolean? } }, -- chance = 1 in N
}

export type WorldBossConfig = {
	intervalSeconds: number,
	stormIntervalSeconds: number, -- during the weekly event
	warnSeconds: number,
	maxFightSeconds: number,
	arenaRadius: number, -- studs from the arena Center that count as joined
	participationMinDamageShare: number,
	participationMinSeconds: number,
	hpPerExtraPlayer: number,
	failRewardShare: number,
	topDamageGemMultiplier: number,
	bosses: { BossDef },
}

export type GiantChestConfig = {
	intervalSeconds: number,
	stormIntervalSeconds: number,
	warnSeconds: number,
}

export type QuestType =
	"HatchEggs"
	| "BreakBreakables"
	| "BreakGiantChest"
	| "JoinBoss"
	| "CraftVariant"
	| "PlayWithFriend" -- minutes in a server with a friend
	| "EarnCoins"
	| "HatchDuringWeather"

export type QuestDef = {
	id: string,
	type: QuestType,
	weight: number,
	countByArea: { [string]: number }, -- player's highest area id -> target
	filter: { kind: BreakableKind?, variant: VariantId?, weatherId: string? }?,
	rewards: { gems: number, seasonXp: number, buffId: string? },
}

export type QuestConfig = {
	dailyCount: number,
	weeklyCount: number,
	daily: { QuestDef },
	weekly: { QuestDef },
	dailyCompletionBonus: { gems: number, buffId: string? },
	freeRerollsPerDay: number,
}

export type SeasonReward = {
	gems: number?,
	buffId: string?,
	petId: string?,
	huge: boolean?,
	traitShards: number?,
	title: string?,
	eggSkin: string?,
}

export type SeasonDef = {
	id: string,
	displayName: string,
	startsAt: number, -- unix, UTC
	endsAt: number,
	xpPerTier: number,
	tiers: number,
	free: { [number]: SeasonReward },
	premium: { [number]: SeasonReward },
	premiumProduct: string, -- developer product name
	tierSkipProducts: { [string]: number }, -- product name -> tiers granted
	premiumXpBonus: number,
	xpSources: {
		daily: number,
		dailyBonus: number,
		weekly: number,
		boss: number,
		bossDailyCap: number,
		giantChest: number,
		giantChestDailyCap: number,
	},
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
	traitChance: number, -- 1 in N hatches gets a trait
	breakables: { BreakableDef },
	worldBoss: WorldBossConfig,
	giantChest: GiantChestConfig,
	weatherSlotSeconds: number, -- each area rolls weather once per slot
	quests: QuestConfig,
	season: SeasonDef,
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
	locked: boolean,
}

export type PlayerProfile = {
	version: number,
	currencies: { [CurrencyId]: number },
	rebirths: number,
	unlockedAreas: { string },
	pets: { [string]: OwnedPet }, -- keyed by uid
	nextPetId: number,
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
	onboardingStep: number, -- index of the current onboarding step; > #steps when done
	onboardingProgress: number,
	starterPackSeen: boolean,
	shopPurchases: { restock: number, counts: { [string]: number } }, -- per-player stock limits
	quests: QuestState,
	season: SeasonState,
	titles: { string },
	eggSkins: { string },
}

export type ActiveQuest = { id: string, target: number, progress: number, claimed: boolean }

export type QuestState = {
	daily: { ActiveQuest },
	weekly: { ActiveQuest },
	dailyAt: number, -- UTC day start these dailies belong to
	weeklyAt: number, -- UTC week start (Monday)
	rerollsUsed: number,
	bonusClaimed: boolean,
}

export type SeasonState = {
	id: string,
	xp: number,
	premium: boolean,
	claimedFree: { number },
	claimedPremium: { number },
	capDay: number, -- UTC day start for the daily XP caps
	bossXpToday: number,
	chestXpToday: number,
}

return nil
