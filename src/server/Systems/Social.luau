--!strict
-- Social hooks (design spec sections 3 and 12): friend luck, group luck, the
-- Server Luck product, and cross-server announcements for the rarest hatches.

local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ActiveGame = require(Shared.ActiveGame)
local Types = require(Shared.Types)
local Events = require(script.Parent.Parent.Events)
local Net = require(script.Parent.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)
local Buffs = require(script.Parent.Buffs)
local Pets = require(script.Parent.Pets)
local Purchases = require(script.Parent.Purchases)

local FRIEND_REFRESH = 30
local PUBLISH_INTERVAL = 2
local MAX_PER_MESSAGE = 5
local MAX_QUEUE = 20

local social = ActiveGame.social
local topic = `Announce_{ActiveGame.id}`

local Social = {}

local friendCache: { [Player]: { [Player]: boolean } } = {}
local inGroup: { [Player]: boolean } = {}
local serverLuckUntil = 0
local serverLuckBuyer: string? = nil
local queue: { { any } } = {}

local crossOrder = 0
for _, r in ActiveGame.rarities do
	if r.id == social.crossServerAnnounceMinRarity then
		crossOrder = r.order
	end
end

-- Counts friends in this server. IsFriendsWith yields, so results are
-- cached per pair and refreshed on a timer, never inside a hot path.
local function refreshFriends(player: Player)
	local cache = friendCache[player] or {}
	friendCache[player] = cache
	for _, other in Players:GetPlayers() do
		if other ~= player and cache[other] == nil then
			local ok, isFriend = pcall(player.IsFriendsWith, player, other.UserId)
			cache[other] = ok and isFriend == true
		end
	end
end

local function friendCount(player: Player): number
	local cache = friendCache[player]
	local n = 0
	if cache then
		for other, isFriend in cache do
			if isFriend and other.Parent == Players then
				n += 1
			end
		end
	end
	return n
end

function Social.friendsInServer(player: Player): number
	return friendCount(player)
end

local function applyLuck(player: Player)
	local friends = friendCount(player)
	local friendLuck = math.min(friends * social.friendLuckPerFriend, social.friendLuckCap)
	Buffs.setExternalEffect(
		player,
		"Friends",
		if friendLuck > 0 then { luck = friendLuck } else nil
	)
	Buffs.setExternalEffect(
		player,
		"Group",
		if inGroup[player] then { luck = social.groupLuckBonus } else nil
	)
	Buffs.setExternal(
		player,
		"ServerLuck",
		if os.time() < serverLuckUntil then "ServerLuck" else nil
	)
end

local function onPlayerAdded(player: Player)
	if social.groupId ~= 0 then
		local ok, member = pcall(player.IsInGroup, player, social.groupId)
		inGroup[player] = ok and member == true
	end
	refreshFriends(player)
	-- Everyone else learns about the newcomer too.
	for _, other in Players:GetPlayers() do
		if other ~= player and friendCache[other] then
			task.spawn(refreshFriends, other)
		end
	end
end

-- Server Luck (dev product): luck for everyone in this server; names the buyer.
local function grantServerLuck(player: Player, _profile: Types.PlayerProfile): boolean
	local def = Buffs.getDef("ServerLuck")
	local duration = def and def.durationSeconds or 1800
	serverLuckUntil = math.max(serverLuckUntil, os.time()) + duration
	serverLuckBuyer = player.DisplayName
	for _, other in Players:GetPlayers() do
		applyLuck(other)
	end
	Net.fireAll("Notify", "ServerLuck", serverLuckBuyer, serverLuckUntil)
	return true
end

local function shouldCrossServer(pet: Types.OwnedPet): boolean
	local def = Pets.petsById[pet.petId]
	local rarity = def and Pets.raritiesById[def.rarity]
	if not rarity then
		return false
	end
	return rarity.order >= crossOrder or (pet.huge and pet.shiny)
end

local function onHatched(player: Player, pet: Types.OwnedPet)
	if shouldCrossServer(pet) and #queue < MAX_QUEUE then
		table.insert(
			queue,
			{ player.DisplayName, pet.petId, pet.variant, pet.shiny, pet.huge, pet.trait or "" }
		)
	end
end

local function publishLoop()
	while true do
		task.wait(PUBLISH_INTERVAL)
		if #queue > 0 then
			local batch = {}
			for _ = 1, math.min(MAX_PER_MESSAGE, #queue) do
				table.insert(batch, table.remove(queue, 1))
			end
			-- Excess beyond the cap is dropped (MessagingService limits).
			if #queue > MAX_QUEUE / 2 then
				table.clear(queue)
			end
			pcall(
				MessagingService.PublishAsync,
				MessagingService,
				topic,
				{ job = game.JobId, entries = batch }
			)
		end
	end
end

local function onMessage(message: any)
	local data = message and message.Data
	if typeof(data) ~= "table" or data.job == game.JobId or typeof(data.entries) ~= "table" then
		return
	end
	for _, entry in data.entries do
		if
			typeof(entry) == "table"
			and typeof(entry[1]) == "string"
			and Pets.petsById[entry[2]]
		then
			Net.fireAll("Announce", entry[1], {
				petId = entry[2],
				variant = entry[3],
				shiny = entry[4] == true,
				huge = entry[5] == true,
				trait = if entry[6] ~= "" then entry[6] else nil,
			}, true)
		end
	end
end

function Social.init()
	Purchases.registerProduct("ServerLuck", grantServerLuck)
	Events.PetHatched:Connect(onHatched)
	PlayerData.Loaded:Connect(function(player)
		onPlayerAdded(player)
		applyLuck(player)
		if os.time() < serverLuckUntil then
			Net.fire("Notify", player, "ServerLuck", serverLuckBuyer, serverLuckUntil)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		friendCache[player] = nil
		inGroup[player] = nil
		for _, cache in friendCache do
			cache[player] = nil
		end
	end)
end

function Social.start()
	task.spawn(function()
		pcall(MessagingService.SubscribeAsync, MessagingService, topic, onMessage)
	end)
	task.spawn(publishLoop)
	local elapsed = 0
	while true do
		task.wait(5)
		elapsed += 5
		for _, player in Players:GetPlayers() do
			if elapsed % FRIEND_REFRESH == 0 then
				refreshFriends(player)
			end
			applyLuck(player)
		end
	end
end

return Social
