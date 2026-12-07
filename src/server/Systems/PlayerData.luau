--!strict
-- The only module that touches DataStores. Uses ProfileStore for session
-- locking, retries, autosave and BindToClose. Gameplay reads and writes the
-- in-memory profile through PlayerData.get/update, never DataStores.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local DefaultProfile = require(Shared.DefaultProfile)
local Signal = require(Shared.Util.Signal)
local Types = require(Shared.Types)
local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore)
local Net = require(script.Parent.Parent.Net)

type Profile = Types.PlayerProfile

local STORE_NAME = "PlayerData_v1"
local SNAPSHOT_MIN_INTERVAL = 0.25

-- Migrations run on load. Key = version being upgraded FROM.
local MIGRATIONS: { [number]: (any) -> any } = {
	-- [1] = function(data) data.newField = data.oldField; data.oldField = nil; return data end,
}

local PlayerData = {}

PlayerData.Loaded = Signal.new() :: Signal.Signal<Player, Profile>
-- Handlers run synchronously right before the final save; they must not yield.
PlayerData.Releasing = Signal.new() :: Signal.Signal<Player, Profile>

local store = ProfileStore.New(STORE_NAME, DefaultProfile)
local sessions: { [Player]: any } = {}
local dirty: { [Player]: boolean } = {}
local loading: { [Player]: boolean } = {}

local function migrate(data: any)
	while (data.version or 1) < Config.PROFILE_VERSION do
		local from = data.version or 1
		local step = MIGRATIONS[from]
		if not step then
			error(`Missing profile migration from v{from}`)
		end
		data = step(data)
		data.version = from + 1
	end
	return data
end

function PlayerData.get(player: Player): Profile?
	local session = sessions[player]
	return if session then session.Data :: Profile else nil
end

-- The profile ProfileStore saves. Exposed for Purchases, which must wait for
-- a receipt to be saved before confirming it.
function PlayerData.getSession(player: Player): any
	return sessions[player]
end

-- Mutate a player's profile and schedule replication to their client.
function PlayerData.update(player: Player, mutate: (Profile) -> ()): boolean
	local profile = PlayerData.get(player)
	if not profile then
		return false
	end
	mutate(profile)
	dirty[player] = true
	return true
end

function PlayerData.markDirty(player: Player)
	dirty[player] = true
end

local function onPlayerAdded(player: Player)
	-- Guard against the PlayerAdded/GetPlayers overlap at startup.
	if loading[player] or sessions[player] then
		return
	end
	loading[player] = true
	local session = store:StartSessionAsync(`Player_{player.UserId}`, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	loading[player] = nil

	if session == nil then
		-- Load failed or another server still holds the lock. Never let the
		-- player play on a default profile: the next save would wipe real data.
		player:Kick("Your data couldn't load. Please rejoin in a moment.")
		return
	end

	session:AddUserId(player.UserId)
	session:Reconcile()

	local ok, err = pcall(function()
		session.Data = migrate(session.Data)
	end)
	if not ok then
		warn(`[PlayerData] migration failed for {player.UserId}: {err}`)
		session:EndSession()
		player:Kick("Your data needs an update. Please rejoin in a moment.")
		return
	end

	session.OnSessionEnd:Connect(function()
		sessions[player] = nil
		dirty[player] = nil
		player:Kick("Your data was opened in another server. Please rejoin.")
	end)

	if player.Parent ~= Players then
		session:EndSession()
		return
	end

	sessions[player] = session
	dirty[player] = true
	PlayerData.Loaded:Fire(player, session.Data :: Profile)
end

local function onPlayerRemoving(player: Player)
	local session = sessions[player]
	if session then
		-- Synchronous so final writes land before the session ends.
		PlayerData.Releasing:FireSync(player, session.Data :: Profile)
		sessions[player] = nil
		dirty[player] = nil
		session:EndSession()
	end
end

function PlayerData.init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
end

function PlayerData.start()
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	-- Batched replication: at most one snapshot per player per interval.
	while true do
		task.wait(SNAPSHOT_MIN_INTERVAL)
		for player in dirty do
			dirty[player] = nil
			local profile = PlayerData.get(player)
			if profile then
				Net.fire("StateSnapshot", player, profile)
			end
		end
	end
end

return PlayerData
