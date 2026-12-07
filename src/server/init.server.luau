--!strict
-- Base_Game_Architecture server entry point. The only server Script.
-- Two-phase bootstrap: init() every system (wire dependencies, synchronous),
-- then start() every system (long-running work).

local Net = require(script.Net)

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
