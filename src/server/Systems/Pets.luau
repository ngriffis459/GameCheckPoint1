--!strict
-- Pet inventory: storage, equip, lock, crafting, power and the Pet Index.
-- Hatching and other systems add pets only through Pets.add.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ActiveGame = require(Shared.ActiveGame)
local Guard = require(Shared.Util.Guard)
local PetMath = require(Shared.PetMath)
local Types = require(Shared.Types)
local Events = require(script.Parent.Parent.Events)
local Net = require(script.Parent.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)
local Buffs = require(script.Parent.Buffs)
local Purchases = require(script.Parent.Purchases)

type Profile = Types.PlayerProfile
type OwnedPet = Types.OwnedPet

local CRAFT_COST = 5
local EXTRA_STORAGE = 100
local EXTRA_SLOTS = 2
local MAX_UID_LENGTH = 16

local Pets = {}

local petSystem = ActiveGame.petSystem

Pets.petsById = {} :: { [string]: Types.PetDef }
Pets.raritiesById = {} :: { [string]: Types.RarityDef }
Pets.variantsById = {} :: { [string]: Types.VariantDef }
Pets.traitsById = {} :: { [string]: Types.TraitDef }

for _, def in ActiveGame.pets do
	Pets.petsById[def.id] = def
end
for _, def in ActiveGame.rarities do
	Pets.raritiesById[def.id] = def
end
for _, def in ActiveGame.variants do
	Pets.variantsById[def.id] = def
end
for _, def in ActiveGame.traits do
	Pets.traitsById[def.id] = def
end

-- Variant that a craft turns this variant into ("Normal" -> "Golden").
local craftsInto: { [string]: Types.VariantId } = {}
for _, def in ActiveGame.variants do
	if def.craftFrom then
		craftsInto[def.craftFrom] = def.id
	end
end

function Pets.capacity(player: Player): number
	return petSystem.baseStorage
		+ (if Purchases.hasPass(player, "ExtraStorage") then EXTRA_STORAGE else 0)
end

function Pets.slots(player: Player): number
	return petSystem.baseEquipSlots
		+ (if Purchases.hasPass(player, "ExtraEquipSlots") then EXTRA_SLOTS else 0)
end

function Pets.count(profile: Profile): number
	local n = 0
	for _ in profile.pets do
		n += 1
	end
	return n
end

function Pets.power(pet: OwnedPet): number
	local def = Pets.petsById[pet.petId]
	if not def then
		return 0
	end
	local variant = Pets.variantsById[pet.variant]
	local trait = pet.trait and Pets.traitsById[pet.trait]
	return PetMath.power({
		basePower = def.basePower,
		variantMult = if variant then variant.multiplier else 1,
		shiny = pet.shiny,
		shinyMult = petSystem.shinyMultiplier,
		huge = pet.huge,
		hugeMult = petSystem.hugeMultiplier,
		level = pet.level,
		levelBonus = petSystem.levelPowerBonus,
		traitPower = if trait then trait.effect.power or 0 else 0,
	})
end

function Pets.equipped(profile: Profile): { OwnedPet }
	local list = {}
	for _, uid in profile.equipped do
		local pet = profile.pets[uid]
		if pet then
			table.insert(list, pet)
		end
	end
	return list
end

-- Player-wide trait effect from equipped pets, respecting each trait's cap.
function Pets.traitBonus(profile: Profile, field: "luck" | "goldenChance"): number
	local perTrait: { [string]: number } = {}
	for _, pet in Pets.equipped(profile) do
		local trait = pet.trait and Pets.traitsById[pet.trait]
		local value = trait and (trait.effect :: any)[field]
		if trait and value then
			perTrait[trait.id] = (perTrait[trait.id] or 0) + value
		end
	end
	local total = 0
	for traitId, value in perTrait do
		local cap = Pets.traitsById[traitId].stackCap
		total += if cap then math.min(value, cap) else value
	end
	return total
end

local function indexKey(petId: string, variant: string, shiny: boolean): string
	return `{petId}:{variant}:{if shiny then "S" else "N"}`
end

local function indexComplete(profile: Profile, reward: Types.IndexReward): boolean
	for _, def in ActiveGame.pets do
		if reward.rarity == nil or def.rarity == reward.rarity then
			local variant = reward.variant or "Normal"
			if not profile.index[indexKey(def.id, variant, reward.shiny == true)] then
				return false
			end
		end
	end
	return true
end

local function applyIndexRewards(player: Player, profile: Profile)
	for i, reward in ActiveGame.indexRewards do
		if indexComplete(profile, reward) then
			Buffs.setExternal(player, `Index_{i}`, reward.buff)
		end
	end
end

export type NewPet = {
	petId: string,
	variant: Types.VariantId?,
	shiny: boolean?,
	huge: boolean?,
	trait: string?,
	serial: number?,
}

-- Adds a pet if there is room. Returns the new pet, or nil if storage is full.
-- Callers must check room before taking payment (see Pets.hasRoom).
function Pets.add(player: Player, new: NewPet): OwnedPet?
	if not Pets.petsById[new.petId] then
		return nil
	end
	local added: OwnedPet? = nil
	PlayerData.update(player, function(profile)
		if Pets.count(profile) >= Pets.capacity(player) then
			return
		end
		local uid = `p{profile.nextPetId}`
		profile.nextPetId += 1
		local pet: OwnedPet = {
			uid = uid,
			petId = new.petId,
			variant = new.variant or "Normal",
			shiny = new.shiny == true,
			huge = new.huge == true,
			trait = new.trait,
			level = 1,
			xp = 0,
			serial = new.serial,
			locked = false,
		}
		profile.pets[uid] = pet
		profile.index[indexKey(pet.petId, pet.variant, pet.shiny)] = true
		if #profile.equipped < Pets.slots(player) then
			table.insert(profile.equipped, uid)
		end
		added = pet
	end)
	local profile = PlayerData.get(player)
	if added and profile then
		applyIndexRewards(player, profile)
	end
	return added
end

function Pets.hasRoom(player: Player, profile: Profile, count: number): boolean
	return Pets.count(profile) + count <= Pets.capacity(player)
end

local function validUid(value: unknown): boolean
	return Guard.isString(value, MAX_UID_LENGTH)
end

local function onEquip(player: Player, uid: unknown, equip: unknown)
	if not validUid(uid) or not Guard.isBoolean(equip) then
		return
	end
	local equippedNow = false
	PlayerData.update(player, function(profile)
		local id = uid :: string
		if not profile.pets[id] then
			return
		end
		local index = table.find(profile.equipped, id)
		if equip and not index and #profile.equipped < Pets.slots(player) then
			table.insert(profile.equipped, id)
			equippedNow = true
		elseif not equip and index then
			table.remove(profile.equipped, index)
		end
	end)
	if equippedNow then
		Events.PetEquipped:Fire(player, uid :: string)
	end
end

local function onEquipBest(player: Player)
	PlayerData.update(player, function(profile)
		local list = {}
		for _, pet in profile.pets do
			table.insert(list, pet)
		end
		table.sort(list, function(a, b)
			return Pets.power(a) > Pets.power(b)
		end)
		local equipped = {}
		for i = 1, math.min(Pets.slots(player), #list) do
			table.insert(equipped, list[i].uid)
		end
		profile.equipped = equipped
	end)
end

local function onLock(player: Player, uid: unknown, locked: unknown)
	if not validUid(uid) or not Guard.isBoolean(locked) then
		return
	end
	PlayerData.update(player, function(profile)
		local pet = profile.pets[uid :: string]
		if pet then
			pet.locked = locked :: boolean
		end
	end)
end

-- Crafts CRAFT_COST matching pets (same pet, variant, shiny and huge) into
-- one of the next variant. One atomic profile update: all or nothing.
-- Locked and equipped pets are never consumed.
local function onCraft(player: Player, uid: unknown)
	if not validUid(uid) then
		return
	end
	local crafted: OwnedPet? = nil
	PlayerData.update(player, function(profile)
		local base = profile.pets[uid :: string]
		local target = base and craftsInto[base.variant]
		if not base or not target then
			return
		end
		local picks = {}
		for id, pet in profile.pets do
			if
				pet.petId == base.petId
				and pet.variant == base.variant
				and pet.shiny == base.shiny
				and pet.huge == base.huge
				and not pet.locked
				and not table.find(profile.equipped, id)
			then
				table.insert(picks, pet)
			end
		end
		if #picks < CRAFT_COST then
			return
		end
		-- Prefer consuming untraited, low-level pets; keep the best trait.
		table.sort(picks, function(a, b)
			return (a.trait ~= nil and 1 or 0) < (b.trait ~= nil and 1 or 0)
		end)
		local keepTrait: string? = nil
		for i = 1, CRAFT_COST do
			keepTrait = keepTrait or picks[i].trait
			profile.pets[picks[i].uid] = nil
		end
		local newUid = `p{profile.nextPetId}`
		profile.nextPetId += 1
		local pet: OwnedPet = {
			uid = newUid,
			petId = base.petId,
			variant = target,
			shiny = base.shiny,
			huge = base.huge,
			trait = keepTrait,
			level = 1,
			xp = 0,
			locked = false,
		}
		profile.pets[newUid] = pet
		profile.index[indexKey(pet.petId, pet.variant, pet.shiny)] = true
		crafted = pet
	end)
	local profile = PlayerData.get(player)
	if crafted and profile then
		applyIndexRewards(player, profile)
		Events.PetCrafted:Fire(player, crafted)
	end
end

-- Compact equipped-pet list for other clients to render followers:
-- "petId|variant|shiny|huge|trait;..." with shiny/huge as 1/0.
function Pets.publishEquipped(player: Player, profile: Profile)
	local parts = {}
	for _, pet in Pets.equipped(profile) do
		table.insert(
			parts,
			`{pet.petId}|{pet.variant}|{if pet.shiny then 1 else 0}|{if pet.huge then 1 else 0}|{pet.trait or ""}`
		)
	end
	local value = table.concat(parts, ";")
	if player:GetAttribute("EquippedPets") ~= value then
		player:SetAttribute("EquippedPets", value)
	end
end

function Pets.init()
	Net.on("EquipPet", { rate = 5, burst = 10 }, onEquip)
	Net.on("EquipBest", { rate = 1, burst = 2 }, onEquipBest)
	Net.on("LockPet", { rate = 5, burst = 10 }, onLock)
	Net.on("CraftPet", { rate = 2, burst = 4 }, onCraft)
	PlayerData.Loaded:Connect(function(player, profile)
		applyIndexRewards(player, profile)
	end)
end

return Pets
