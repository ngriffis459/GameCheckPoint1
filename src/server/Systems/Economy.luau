--!strict
-- Currencies (Coins, Gems, Void Shards, Trait Shards), area unlocks,
-- rebirths, login streak, offline earnings and starter coins. Every currency
-- change goes through Economy.add / Economy.spend.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ActiveGame = require(Shared.ActiveGame)
local Formulas = require(Shared.Formulas)
local Guard = require(Shared.Util.Guard)
local Types = require(Shared.Types)
local Events = require(script.Parent.Parent.Events)
local Net = require(script.Parent.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)

type Profile = Types.PlayerProfile
type CurrencyId = Types.CurrencyId

local progression = ActiveGame.progression
local MAX_AMOUNT = 1e300 -- stays well inside double range

local Economy = {}

-- Extra multipliers other systems contribute (buffs, pets, traits).
-- Each returns a bonus added to 1, e.g. 0.25 = +25%.
local coinBonusProviders: { (Player, Profile) -> number } = {}

local sessionEarned: { [Player]: { coins: number, since: number } } = {}

local areasById: { [string]: Types.AreaDef } = {}
for _, area in ActiveGame.areas do
	areasById[area.id] = area
end

function Economy.addCoinBonusProvider(provider: (Player, Profile) -> number)
	table.insert(coinBonusProviders, provider)
end

function Economy.coinMultiplier(player: Player, profile: Profile): number
	local mult = Formulas.rebirthCoinMultiplier(progression.rebirthCoinBonus, profile.rebirths)
	local bonus = 0
	for _, provider in coinBonusProviders do
		bonus += provider(player, profile)
	end
	return mult * (1 + bonus)
end

function Economy.balance(profile: Profile, currency: CurrencyId): number
	return profile.currencies[currency] or 0
end

-- Grants currency and returns the amount granted. Coin multipliers (rebirth,
-- buffs, pets) apply to Coins only; pass applyMultipliers = false for fixed
-- rewards such as purchases and quests.
function Economy.add(
	player: Player,
	currency: CurrencyId,
	amount: number,
	source: string,
	applyMultipliers: boolean?
): number
	if not Guard.isFiniteNumber(amount) or amount <= 0 then
		return 0
	end
	local granted = 0
	PlayerData.update(player, function(profile)
		local mult = if currency == "Coins" and applyMultipliers ~= false
			then Economy.coinMultiplier(player, profile)
			else 1
		granted = math.floor(amount * mult)
		profile.currencies[currency] =
			math.min(Economy.balance(profile, currency) + granted, MAX_AMOUNT)
	end)
	if granted > 0 then
		local tracker = sessionEarned[player]
		if tracker and currency == "Coins" then
			tracker.coins += granted
		end
		Events.CurrencyEarned:Fire(player, currency, granted, source)
	end
	return granted
end

function Economy.spend(player: Player, currency: CurrencyId, amount: number): boolean
	if not Guard.isFiniteNumber(amount) or amount < 0 then
		return false
	end
	local ok = false
	PlayerData.update(player, function(profile)
		local balance = Economy.balance(profile, currency)
		if balance >= amount then
			profile.currencies[currency] = balance - amount
			ok = true
		end
	end)
	return ok
end

function Economy.hasArea(profile: Profile, areaId: string): boolean
	return table.find(profile.unlockedAreas, areaId) ~= nil
end

local function onUnlockArea(player: Player, areaId: unknown)
	if not Guard.isString(areaId, 64) then
		return
	end
	local area = areasById[areaId :: string]
	local profile = PlayerData.get(player)
	if not area or not profile or Economy.hasArea(profile, area.id) then
		return
	end
	-- Areas unlock in order: the previous area must be owned.
	for _, other in ActiveGame.areas do
		if other.order == area.order - 1 and not Economy.hasArea(profile, other.id) then
			return
		end
	end
	if not Economy.spend(player, "Coins", area.unlockCost) then
		return
	end
	PlayerData.update(player, function(p)
		table.insert(p.unlockedAreas, area.id)
	end)
	Events.AreaUnlocked:Fire(player, area.id)
end

local function onRebirth(player: Player)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local cost = Formulas.rebirthCost(
		progression.rebirthBaseCost,
		progression.rebirthCostGrowth,
		profile.rebirths
	)
	if Economy.balance(profile, "Coins") < cost then
		return
	end
	-- Rebirth resets coins and areas; pets, index and purchases are kept.
	PlayerData.update(player, function(p)
		p.currencies.Coins = 0
		p.unlockedAreas = { ActiveGame.areas[1].id }
		p.rebirths += 1
	end)
	Events.Rebirthed:Fire(player, profile.rebirths)
end

local function onLoaded(player: Player, profile: Profile)
	local now = os.time()
	sessionEarned[player] = { coins = 0, since = now }

	if not profile.onboarded then
		PlayerData.update(player, function(p)
			p.onboarded = true
			p.currencies.Coins = ActiveGame.onboarding.starterCoins
			p.lastLogin = now
			p.loginStreak = 1
		end)
		return
	end

	local away = now - profile.lastLogin
	local offline =
		Formulas.offlineCoins(profile.lastCoinRate, away, progression.offlineEarningsCapHours)
	if offline > 0 then
		Economy.add(player, "Coins", offline, "Offline", false)
		Net.fire("Notify", player, "OfflineEarnings", offline)
	end

	local streak, advanced = Formulas.nextStreak(
		profile.lastLogin,
		now,
		profile.loginStreak,
		progression.dailyStreakDays
	)
	PlayerData.update(player, function(p)
		p.loginStreak = streak
		p.lastLogin = now
	end)
	if advanced then
		local reward = 250 * streak * #profile.unlockedAreas
		Economy.add(player, "Coins", reward, "LoginStreak", false)
		Net.fire("Notify", player, "LoginStreak", streak, reward)
	end
end

local function onReleasing(player: Player, profile: Profile)
	local tracker = sessionEarned[player]
	sessionEarned[player] = nil
	local now = os.time()
	profile.lastLogin = now
	if tracker then
		local seconds = math.max(now - tracker.since, 1)
		-- Only count passive earning sessions longer than 2 minutes.
		if seconds > 120 then
			profile.lastCoinRate = tracker.coins / seconds
		end
	end
end

function Economy.init()
	PlayerData.Loaded:Connect(onLoaded)
	PlayerData.Releasing:Connect(onReleasing)
	Net.on("UnlockArea", { rate = 1, burst = 3 }, onUnlockArea)
	Net.on("Rebirth", { rate = 0.5, burst = 2 }, onRebirth)
end

return Economy
