--!strict
-- Client side of the remote boundary. Never creates remotes; only waits for
-- the folder the server made.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)

type RemoteName = Remotes.RemoteName

local folder = ReplicatedStorage:WaitForChild(Config.REMOTES_FOLDER)

local Net = {}

local function get(name: RemoteName): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end

function Net.fire(name: RemoteName, ...: any)
	get(name):FireServer(...)
end

function Net.on(name: RemoteName, handler: (...any) -> ())
	get(name).OnClientEvent:Connect(handler)
end

return Net
