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
	pityLegendaryAfter: number?, -- guaranteed Legendary+ after N misses
}

export type AreaDef = {
	id: string,
	displayName: string,
	order: number,
	unlockCost: number,
}

export type PetSystemConfig = {
	shinyChance: number, -- 1 in N, independent roll on every hatch
	shinyMultiplier: number,
	hugeMultiplier: number,
	baseEquipSlots: number,
	baseStorage: number,
	maxLuckMultiplier: number,
}

export type MonetizationConfig = {
	gamePasses: { [string]: number }, -- name -> game pass id
	developerProducts: { [string]: number }, -- name -> product id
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
	monetization: MonetizationConfig,
}

export type OwnedPet = {
	uid: string,
	petId: string,
	variant: VariantId,
	shiny: boolean,
	huge: boolean,
	level: number,
	xp: number,
	serial: number?,
}

export type PlayerProfile = {
	version: number,
	coins: number,
	rebirths: number,
	unlockedAreas: { string },
	pets: { [string]: OwnedPet }, -- keyed by uid
	equipped: { string }, -- list of uids
	pity: { [string]: number }, -- eggId -> hatches since last Legendary+
}

return nil
