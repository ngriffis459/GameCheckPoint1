--!strict
-- Server-side hatching (design spec section 3). The client sends intent
-- ("hatch egg X, 1 or 3"); the server checks range, cost, storage, cooldown
-- and passes, then rolls in the spec's order:
--   pet (luck) -> pity -> onboarding guarantee -> Golden -> Shiny -> Huge -> trait

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ActiveGame = require(Shared.ActiveGame)
local Guard = require(Shared.Util.Guard)
local MapTags = require(Shared.MapTags)
local PetMath = require(Shared.PetMath)
local Types = require(Shared.Types)
local Events = require(script.Parent.Parent.Events)
local Net = require(script.Parent.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)
local Buffs = require(script.Parent.Buffs)
local Economy = require(script.Parent.Economy)
local Pets = require(script.Parent.Pets)
local Purchases = require(script.Parent.Purchases)

type Profile = Types.PlayerProfile
type OwnedPet = Types.OwnedPet

local EGG_STAND_TAG = MapTags.EggStand

local Hatching = {}

local petSystem = ActiveGame.petSystem
local onboarding = ActiveGame.onboarding
local random = Random.new()
local function rng(): number
	return random:NextNumber()
end

local eggsById: { [string]: Types.EggDef } = {}
for _, egg in ActiveGame.eggs do
	eggsById[egg.id] = egg
end

local lastHatch: { [Player]: number } = {}

-- Live systems (weather, step 4) plug in here.
local weatherProvider: (areaId: string, weatherId: string) -> boolean = function(
	_areaId: string,
	_weatherId: string
): boolean
	return false
end

function Hatching.setWeatherProvider(provider: (areaId: string, weatherId: string) -> boolean)
	weatherProvider = provider
end

local function rarityOrder(id: Types.RarityId): number
	local def = Pets.raritiesById[id]
	return if def then def.order else 0
end

local function characterPosition(player: Player): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

-- Position of the stand for this egg, from the map's CollectionService tags.
local function standPosition(eggId: string): Vector3?
	for _, stand in CollectionService:GetTagged(EGG_STAND_TAG) do
		if stand:GetAttribute("EggId") == eggId then
			if stand:IsA("BasePart") then
				return stand.Position
			elseif stand:IsA("Model") then
				return stand:GetPivot().Position
			end
		end
	end
	return nil
end

local function inRange(player: Player, eggId: string, range: number): boolean
	local stand = standPosition(eggId)
	local pos = characterPosition(player)
	return stand ~= nil and pos ~= nil and (pos - stand).Magnitude <= range
end

local function playersNear(eggId: string, range: number): number
	local n = 0
	for _, other in Players:GetPlayers() do
		if inRange(other, eggId, range) then
			n += 1
		end
	end
	return n
end

function Hatching.luck(player: Player, profile: Profile): number
	return 1 + Buffs.sumAdditive(player, profile, "luck") + Pets.traitBonus(profile, "luck")
end

function Hatching.odds(player: Player, profile: Profile, egg: Types.EggDef): { PetMath.Odds }
	return PetMath.odds(
		egg,
		Pets.petsById,
		Pets.raritiesById,
		Hatching.luck(player, profile),
		petSystem.maxLuckMultiplier
	)
end

-- One roll. hatchNumber is the player's lifetime hatch count including this one.
local function rollOne(
	player: Player,
	profile: Profile,
	egg: Types.EggDef,
	hatchNumber: number,
	partyBonus: number
)
	local luck = Hatching.luck(player, profile) + partyBonus

	-- Pity: the meter for this egg fills each hatch; full = guaranteed tier.
	local minOrder: number? = nil
	local pity = egg.pity
	local meter = (profile.pity[egg.id] or 0) + 1
	if pity and meter >= pity.hatches then
		minOrder = rarityOrder(pity.guarantee)
	end

	-- Onboarding guarantees for fresh profiles.
	if hatchNumber == onboarding.guaranteedRareByHatch then
		minOrder = math.max(minOrder or 0, rarityOrder("Rare"))
	elseif hatchNumber == onboarding.guaranteedEpicByHatch then
		minOrder = math.max(minOrder or 0, rarityOrder("Epic"))
	end

	local petId = PetMath.rollEntry(
		egg,
		Pets.petsById,
		Pets.raritiesById,
		luck,
		petSystem.maxLuckMultiplier,
		rng,
		minOrder
	)
	local def = Pets.petsById[petId]

	-- Reset the pity meter when the guarantee tier (or better) lands.
	if pity and rarityOrder(def.rarity) >= rarityOrder(pity.guarantee) then
		meter = 0
	end
	profile.pity[egg.id] = meter

	local goldenMult = Buffs.product(player, profile, "goldenChance")
		* (1 + Pets.traitBonus(profile, "goldenChance"))
	local golden = PetMath.oneIn(petSystem.goldenOnHatchChance, goldenMult, rng)
	local shiny =
		PetMath.oneIn(petSystem.shinyChance, Buffs.product(player, profile, "shinyChance"), rng)
	local huge = def.canBeHuge
		and PetMath.oneIn(egg.hugeChance, Buffs.product(player, profile, "hugeChance"), rng)
	local trait = PetMath.rollTrait(ActiveGame.traits, ActiveGame.traitChance, egg.areaId, rng)

	return {
		petId = petId,
		variant = if golden then "Golden" else "Normal",
		shiny = shiny,
		huge = huge,
		trait = trait,
	}
end

local function onHatch(player: Player, eggId: unknown, count: unknown)
	if not Guard.isString(eggId, 64) or not Guard.isInteger(count, 1, 3) then
		return
	end
	local n = count :: number
	if n == 2 then
		return
	end
	local egg = eggsById[eggId :: string]
	local profile = PlayerData.get(player)
	if not egg or not profile then
		return
	end

	-- Robux eggs go through Purchases (and the paid-random-item policy gate).
	if egg.currency ~= "Coins" then
		return
	end
	if egg.availableUntil and os.time() > egg.availableUntil then
		return
	end
	if not Economy.hasArea(profile, egg.areaId) then
		return
	end
	if egg.requiresWeather and not weatherProvider(egg.areaId, egg.requiresWeather) then
		return
	end
	if n == 3 and not Purchases.hasPass(player, "TripleHatch") then
		return
	end
	if not inRange(player, egg.id, petSystem.hatchRange) then
		return
	end

	local partyBonus = 0
	if egg.minPlayers then
		if playersNear(egg.id, petSystem.partyRange) < egg.minPlayers then
			Net.fire("Notify", player, "PartyEggNeedsPlayers", egg.minPlayers)
			return
		end
		partyBonus = ActiveGame.social.partyLuckBonus
	end

	-- Cooldown: FastHatch halves it.
	local now = os.clock()
	local cooldown = petSystem.hatchCooldown / Buffs.product(player, profile, "hatchSpeed")
	if lastHatch[player] and now - lastHatch[player] < cooldown * 0.9 then
		return
	end

	-- Storage full blocks hatching and never deletes pets.
	if not Pets.hasRoom(player, profile, n) then
		Net.fire("Notify", player, "StorageFull")
		return
	end
	if not Economy.spend(player, "Coins", egg.price * n) then
		return
	end
	lastHatch[player] = now
	Hatching.hatch(player, profile, egg, n, partyBonus)
end

-- Rolls and grants n pets from an egg with no cost or range checks. Callers
-- (the hatch remote, the server shop, boss rewards) must check those first.
function Hatching.hatch(
	player: Player,
	profile: Profile,
	egg: Types.EggDef,
	n: number,
	partyBonus: number
): { OwnedPet }
	local results: { OwnedPet } = {}
	for _ = 1, n do
		local hatchNumber = profile.totalHatches + 1
		local roll = rollOne(player, profile, egg, hatchNumber, partyBonus)
		local pet = Pets.add(player, roll)
		if pet then
			profile.totalHatches = hatchNumber
			table.insert(results, pet)
		end
	end
	PlayerData.markDirty(player)

	Net.fire("HatchResult", player, egg.id, results)
	for _, pet in results do
		Events.PetHatched:Fire(player, pet, egg.id)
		local rarity = Pets.raritiesById[Pets.petsById[pet.petId].rarity]
		if
			rarity.announce
			or (pet.shiny and rarity.order >= rarityOrder("Legendary"))
			or pet.huge
		then
			Net.fireAll("Announce", player.DisplayName, pet)
		end
	end
end

function Hatching.init()
	Net.on("HatchEgg", { rate = 3, burst = 4 }, onHatch)
	Players.PlayerRemoving:Connect(function(player)
		lastHatch[player] = nil
	end)
end

return Hatching
