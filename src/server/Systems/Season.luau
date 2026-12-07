--!strict
-- Season pass (design spec section 9). XP from quests, bosses and Giant
-- Chests (with daily caps), free and premium tracks, a premium product that
-- unlocks every already-reached premium tier, and tier skips.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ActiveGame = require(Shared.ActiveGame)
local Clock = require(Shared.Clock)
local Guard = require(Shared.Util.Guard)
local Types = require(Shared.Types)
local Events = require(script.Parent.Parent.Events)
local Net = require(script.Parent.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)
local Buffs = require(script.Parent.Buffs)
local Economy = require(script.Parent.Economy)
local Pets = require(script.Parent.Pets)
local Purchases = require(script.Parent.Purchases)

type Profile = Types.PlayerProfile

local def = ActiveGame.season

local Season = {}

function Season.isActive(now: number?): boolean
	local t = now or os.time()
	return t >= def.startsAt and t < def.endsAt
end

-- Resets the player's season state when a new season starts.
local function ensureSeason(profile: Profile)
	if profile.season.id ~= def.id then
		profile.season = {
			id = def.id,
			xp = 0,
			premium = false,
			claimedFree = {},
			claimedPremium = {},
			capDay = 0,
			bossXpToday = 0,
			chestXpToday = 0,
		}
	end
	local today = Clock.dayStart(os.time())
	if profile.season.capDay ~= today then
		profile.season.capDay = today
		profile.season.bossXpToday = 0
		profile.season.chestXpToday = 0
	end
end

function Season.tier(profile: Profile): number
	return math.min(math.floor(profile.season.xp / def.xpPerTier), def.tiers)
end

export type XpSource = "Quest" | "Boss" | "GiantChest" | "TierSkip"

function Season.addXp(player: Player, amount: number, source: XpSource)
	if not Season.isActive() or amount <= 0 then
		return
	end
	PlayerData.update(player, function(profile)
		ensureSeason(profile)
		local s = profile.season
		if source == "Boss" then
			if s.bossXpToday >= def.xpSources.bossDailyCap then
				return
			end
			s.bossXpToday += 1
		elseif source == "GiantChest" then
			if s.chestXpToday >= def.xpSources.giantChestDailyCap then
				return
			end
			s.chestXpToday += 1
		end
		local bonus = if s.premium and source ~= "TierSkip" then 1 + def.premiumXpBonus else 1
		s.xp = math.min(s.xp + math.floor(amount * bonus), def.xpPerTier * def.tiers)
	end)
end

-- Grants one reward. Returns false (and grants nothing) if a pet reward
-- can't fit in storage, so the tier stays claimable.
local function grant(player: Player, profile: Profile, reward: Types.SeasonReward): boolean
	if reward.petId then
		if not Pets.hasRoom(player, profile, 1) then
			Net.fire("Notify", player, "StorageFull")
			return false
		end
		Pets.add(player, { petId = reward.petId, huge = reward.huge == true })
	end
	if reward.gems then
		Economy.add(player, "Gems", reward.gems, "Season", false)
	end
	if reward.traitShards then
		Economy.add(player, "TraitShards", reward.traitShards, "Season", false)
	end
	if reward.buffId then
		Buffs.grant(player, reward.buffId)
	end
	PlayerData.update(player, function(p)
		if reward.title and not table.find(p.titles, reward.title) then
			table.insert(p.titles, reward.title)
		end
		if reward.eggSkin and not table.find(p.eggSkins, reward.eggSkin) then
			table.insert(p.eggSkins, reward.eggSkin)
		end
	end)
	return true
end

local function claim(player: Player, track: "Free" | "Premium", tier: number): boolean
	local profile = PlayerData.get(player)
	if not profile then
		return false
	end
	ensureSeason(profile)
	local s = profile.season
	if tier < 1 or tier > Season.tier(profile) then
		return false
	end
	if track == "Premium" and not s.premium then
		return false
	end
	local claimed = if track == "Free" then s.claimedFree else s.claimedPremium
	if table.find(claimed, tier) then
		return false
	end
	local reward = (if track == "Free" then def.free else def.premium)[tier]
	-- Mark first so a yield inside grant can't let a second request double-claim.
	table.insert(claimed, tier)
	if reward and not grant(player, profile, reward) then
		table.remove(claimed, table.find(claimed, tier) :: number)
		return false
	end
	PlayerData.markDirty(player)
	return true
end

local function onClaim(player: Player, track: unknown, tier: unknown)
	if (track ~= "Free" and track ~= "Premium") or not Guard.isInteger(tier, 1, def.tiers) then
		return
	end
	claim(player, track :: any, tier :: number)
end

-- Season ended while the same config is live: auto-grant anything reached
-- but unclaimed on the player's next join.
local function settleEnded(player: Player, profile: Profile)
	if Season.isActive() or profile.season.id ~= def.id then
		return
	end
	for tier = 1, Season.tier(profile) do
		claim(player, "Free", tier)
		if profile.season.premium then
			claim(player, "Premium", tier)
		end
	end
end

function Season.init()
	Purchases.registerProduct(def.premiumProduct, function(_player, profile)
		if not Season.isActive() then
			return false -- refused: Roblox retries, and the product should be off sale
		end
		ensureSeason(profile)
		profile.season.premium = true
		-- Already-reached premium tiers become claimable immediately.
		return true
	end)
	for productName, tiers in def.tierSkipProducts do
		Purchases.registerProduct(productName, function(_player, profile)
			if not Season.isActive() then
				return false
			end
			ensureSeason(profile)
			profile.season.xp =
				math.min(profile.season.xp + tiers * def.xpPerTier, def.xpPerTier * def.tiers)
			return true
		end)
	end

	Net.on("ClaimSeasonReward", { rate = 4, burst = 8 }, onClaim)

	local x = def.xpSources
	Events.BossJoined:Connect(function(player)
		Season.addXp(player, x.boss, "Boss")
	end)
	Events.GiantChestBroken:Connect(function(player)
		Season.addXp(player, x.giantChest, "GiantChest")
	end)
	PlayerData.Loaded:Connect(function(player, profile)
		PlayerData.update(player, ensureSeason)
		settleEnded(player, profile)
	end)
end

return Season
