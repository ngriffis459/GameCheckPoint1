--!strict
-- Base_Game_Architecture server entry point. The only server Script.
-- Two-phase bootstrap: init() every system (wire dependencies, synchronous),
-- then start() every system (long-running work).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(script.Net)

-- Fail fast on broken game content (unknown ids, empty eggs, typos).
do
	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local problems = require(Shared.ValidateConfig)(require(Shared.ActiveGame))
	for _, problem in problems do
		warn(`[Config] {problem}`)
	end
	if #problems > 0 and RunService:IsStudio() then
		error(`[Config] {#problems} problem(s) in the active game config; see warnings above`)
	end
end

Net.init()

local loaded: { [string]: any } = {}
for _, child in script.Systems:GetChildren() do
	if child:IsA("ModuleScript") then
		loaded[child.Name] = require(child) :: any
	end
end

for _, system in loaded do
	if typeof(system.init) == "function" then
		system.init()
	end
end

for _, system in loaded do
	if typeof(system.start) == "function" then
		task.spawn(system.start)
	end
end

print("[Base] server started")
