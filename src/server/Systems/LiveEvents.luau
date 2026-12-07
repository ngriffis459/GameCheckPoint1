--!strict
-- Live timers (design spec section 7): Area Weather, the server shop, the
-- Giant Chest and the weekly Luck Storm. Every value comes from Shared.Clock,
-- so all servers show the same weather, stock and countdowns.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ActiveGame = require(Shared.ActiveGame)
local Clock = require(Shared.Clock)
local Guard = require(Shared.Util.Guard)
local MapTags = require(Shared.MapTags)
local Types = require(Shared.Types)
local Events = require(script.Parent.Parent.Events)
local Net = require(script.Parent.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)
local Buffs = require(script.Parent.Buffs)
local Economy = require(script.Parent.Economy)
local Hatching = require(script.Parent.Hatching)
local Breakables = require(script.Parent.Breakables)
local Pets = require(script.Parent.Pets)

local SHOP_RANGE = 20

local LiveEvents = {}

local gameId = ActiveGame.id
local weatherById: { [string]: Types.WeatherDef } = {}
for _, w in ActiveGame.weather do
	weatherById[w.id] = w
end

local currentWeather: { [string]: { id: string?, endsAt: number } } = {}
local stormActive = false
local stormEndsAt = 0
local giantNextAt: { [string]: number } = {}
local giantAlive: { [string]: number } = {} -- area id -> breakable id

function LiveEvents.weather(areaId: string): string?
	local w = currentWeather[areaId]
	return if w then w.id else nil
end

function LiveEvents.isStorm(): boolean
	return stormActive
end

-- Which area zone a player is standing in, from the map's AreaZone parts.
function LiveEvents.areaOf(player: Player): string?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil
	end
	for _, zone in CollectionService:GetTagged(MapTags.AreaZone) do
		if zone:IsA("BasePart") then
			local localPos = zone.CFrame:PointToObjectSpace(root.Position)
			local half = zone.Size / 2
			if
				math.abs(localPos.X) <= half.X
				and math.abs(localPos.Z) <= half.Z
				and localPos.Y >= -half.Y
			then
				return zone:GetAttribute("AreaId") :: string?
			end
		end
	end
	return nil
end

local function shopState(now: number)
	local cfg = ActiveGame.serverShop
	local picks, restock, restockAt =
		Clock.shop(gameId, cfg.stock, cfg.slots, now, cfg.restockSeconds)
	return picks, restock, restockAt
end

local function snapshot(now: number)
	local weather = {}
	for areaId, w in currentWeather do
		weather[areaId] = { id = w.id, endsAt = w.endsAt }
	end
	local picks, _, restockAt = shopState(now)
	local giant = {}
	for areaId, at in giantNextAt do
		giant[areaId] = { nextAt = at, alive = giantAlive[areaId] ~= nil }
	end
	return {
		now = now,
		weather = weather,
		shop = { slots = picks, restockAt = restockAt },
		giantChest = giant,
		storm = { active = stormActive, endsAt = stormEndsAt },
	}
end

local function broadcast(now: number)
	Net.fireAll("LiveState", snapshot(now))
end

local function updateWeather(now: number): boolean
	local changed = false
	for _, area in ActiveGame.areas do
		local id, endsAt =
			Clock.weather(gameId, ActiveGame.weather, area.id, now, ActiveGame.weatherSlotSeconds)
		local prev = currentWeather[area.id]
		if not prev or prev.id ~= id then
			changed = true
			Events.WeatherChanged:Fire(area.id, id)
			local def = id and weatherById[id]
			local buff = def and def.buff and Buffs.getDef(def.buff)
			Breakables.setSpawnMultiplier(
				area.id,
				if buff then buff.effect.breakableSpawn or 1 else 1
			)
		end
		currentWeather[area.id] = { id = id, endsAt = endsAt }
	end
	return changed
end

local function updateStorm(now: number): boolean
	local cfg = ActiveGame.weeklyEvent
	local active, untilTime = Clock.weeklyEvent(cfg.weekday, cfg.hourUtc, cfg.durationHours, now)
	local changed = active ~= stormActive
	stormActive = active
	stormEndsAt = untilTime
	return changed
end

-- Buffs from weather (by the zone the player stands in) and the storm.
local function applyPlayerBuffs()
	for _, player in Players:GetPlayers() do
		local areaId = LiveEvents.areaOf(player)
		local weatherId = areaId and LiveEvents.weather(areaId)
		local def = weatherId and weatherById[weatherId]
		Buffs.setExternal(player, "Weather", if def then def.buff else nil)
		Buffs.setExternal(player, "Event", if stormActive then ActiveGame.weeklyEvent.buff else nil)
	end
end

local function updateGiantChests(now: number): boolean
	local cfg = ActiveGame.giantChest
	local interval = if stormActive then cfg.stormIntervalSeconds else cfg.intervalSeconds
	local changed = false
	for _, area in ActiveGame.areas do
		local _, _, nextAt = Clock.slot(now, interval)
		if giantNextAt[area.id] ~= nextAt then
			-- A new slot began: spawn this area's chest if none is alive.
			if giantNextAt[area.id] ~= nil and not giantAlive[area.id] then
				local b = Breakables.spawn(area.id, "GiantChest")
				if b then
					giantAlive[area.id] = b.id
				end
			end
			giantNextAt[area.id] = nextAt
			changed = true
		end
		local aliveId = giantAlive[area.id]
		if aliveId and not Breakables.isAlive(aliveId) then
			giantAlive[area.id] = nil
			changed = true
		end
	end
	return changed
end

local function onBuyShopItem(player: Player, slot: unknown)
	local cfg = ActiveGame.serverShop
	if not Guard.isInteger(slot, 1, cfg.slots) then
		return
	end
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	-- Must be at the shop stand.
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local near = false
	for _, shop in CollectionService:GetTagged(MapTags.ServerShop) do
		local pos = if shop:IsA("Model")
			then shop:GetPivot().Position
			elseif shop:IsA("BasePart") then shop.Position
			else nil
		if
			pos
			and root
			and root:IsA("BasePart")
			and (root.Position - pos).Magnitude <= SHOP_RANGE
		then
			near = true
		end
	end
	if not near then
		return
	end

	local now = os.time()
	local picks, restock = shopState(now)
	local item = cfg.stock[picks[slot :: number]]
	if not item then
		return
	end
	local key = `{slot}:{item.itemId}`
	if profile.shopPurchases.restock ~= restock then
		profile.shopPurchases = { restock = restock, counts = {} }
	end
	local bought = profile.shopPurchases.counts[key] or 0
	if bought >= item.quantity then
		return
	end

	if item.kind == "Egg" then
		local egg = Hatching.getEgg(item.itemId)
		if not egg or not Economy.hasArea(profile, egg.areaId) then
			return
		end
		if not Pets.hasRoom(player, profile, 1) then
			Net.fire("Notify", player, "StorageFull")
			return
		end
		if not Economy.spend(player, item.currency, item.price) then
			return
		end
		profile.shopPurchases.counts[key] = bought + 1
		Hatching.hatch(player, profile, egg, 1, 0)
	else
		if not Buffs.getDef(item.itemId) then
			return
		end
		if not Economy.spend(player, item.currency, item.price) then
			return
		end
		profile.shopPurchases.counts[key] = bought + 1
		Buffs.grant(player, item.itemId)
	end
	PlayerData.markDirty(player)
end

function LiveEvents.init()
	Hatching.setWeatherProvider(function(areaId, weatherId)
		return LiveEvents.weather(areaId) == weatherId
	end)
	Net.on("BuyShopItem", { rate = 3, burst = 5 }, onBuyShopItem)
	PlayerData.Loaded:Connect(function(player)
		Net.fire("LiveState", player, snapshot(os.time()))
	end)
end

function LiveEvents.start()
	local lastShopRestock = -1
	while true do
		local now = os.time()
		local changed = updateStorm(now)
		changed = updateWeather(now) or changed
		changed = updateGiantChests(now) or changed
		local _, restock = shopState(now)
		if restock ~= lastShopRestock then
			lastShopRestock = restock
			changed = true
		end
		applyPlayerBuffs()
		if changed then
			broadcast(now)
		end
		task.wait(1)
	end
end

return LiveEvents
