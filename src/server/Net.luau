--!strict
-- Server side of the remote boundary. Creates every remote from the shared
-- list and routes client events through one place, so validation and rate
-- limiting (added in step 2) wrap every handler automatically.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)

type RemoteName = Remotes.RemoteName

local Net = {}

local events: { [string]: RemoteEvent } = {}

function Net.init()
	local folder = Instance.new("Folder")
	folder.Name = Config.REMOTES_FOLDER
	for _, name in Remotes do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		events[name] = remote
	end
	folder.Parent = ReplicatedStorage
end

local function get(name: RemoteName): RemoteEvent
	local remote = events[name]
	assert(remote, `Unknown remote {name}; call Net.init() first`)
	return remote
end

-- Handlers receive the player first. Arguments are untrusted and must be
-- type-checked by the handler before use.
function Net.on(name: RemoteName, handler: (player: Player, ...unknown) -> ())
	get(name).OnServerEvent:Connect(function(player: Player, ...: unknown)
		handler(player, ...)
	end)
end

function Net.fire(name: RemoteName, player: Player, ...: any)
	get(name):FireClient(player, ...)
end

function Net.fireAll(name: RemoteName, ...: any)
	get(name):FireAllClients(...)
end

return Net
