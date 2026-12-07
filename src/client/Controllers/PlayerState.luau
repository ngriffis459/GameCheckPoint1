--!strict
-- Client mirror of the player's profile. Read-only display state: the
-- server is authoritative and sends snapshots whenever data changes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Signal = require(Shared.Util.Signal)
local Types = require(Shared.Types)
local Net = require(script.Parent.Parent.Net)

local PlayerState = {}

PlayerState.Changed = Signal.new() :: Signal.Signal<Types.PlayerProfile>
PlayerState.Notified = Signal.new() :: Signal.Signal<string, ...any>

local current: Types.PlayerProfile? = nil

function PlayerState.get(): Types.PlayerProfile?
	return current
end

function PlayerState.init()
	Net.on("StateSnapshot", function(profile: Types.PlayerProfile)
		current = profile
		PlayerState.Changed:Fire(profile)
	end)
	Net.on("Notify", function(kind: string, ...: any)
		PlayerState.Notified:Fire(kind, ...)
	end)
end

return PlayerState
