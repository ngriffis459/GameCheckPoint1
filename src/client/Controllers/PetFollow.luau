--!strict
-- Renders every nearby player's equipped pets following them, with rarity
-- effects. Purely visual and local: reads the "EquippedPets" player
-- attribute the server sets ("petId|variant|s|h|trait;...").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PetModels = require(Shared.PetModels)
local RarityEffects = require(Shared.RarityEffects)
local Types = require(Shared.Types)

local RENDER_DISTANCE = 160
local FOLLOW_DISTANCE = 6
local SPACING = 3.2
local SMOOTHING = 10 -- higher = snappier
local OTHER_PLAYER_CAP = 6 -- UI rules: at most 6 pets per other player; yours all show

type Pet = { model: Model, effects: RarityEffects.Handle, cf: CFrame }
type Owner = { key: string, pets: { Pet } }

local PetFollow = {}

local owners: { [Player]: Owner } = {}
local folder: Folder

local function parse(value: unknown, cap: number): { { petId: string, look: RarityEffects.Look } }
	local out = {}
	if typeof(value) ~= "string" then
		return out
	end
	for entry in string.gmatch(value, "[^;]+") do
		local fields = string.split(entry, "|")
		local def = PetModels.def(fields[1])
		if def then
			local variant = fields[2]
			table.insert(out, {
				petId = def.id,
				look = {
					rarity = def.rarity,
					variant = if variant == "Golden" or variant == "Rainbow"
						then variant :: Types.VariantId
						else nil,
					shiny = fields[3] == "1",
					huge = fields[4] == "1" and def.canBeHuge,
				},
			})
		end
		if #out >= cap then
			break
		end
	end
	return out
end

local function clear(owner: Owner)
	for _, pet in owner.pets do
		pet.effects:destroy()
		pet.model:Destroy()
	end
	table.clear(owner.pets)
end

local function rebuild(player: Player, owner: Owner, value: unknown)
	clear(owner)
	local root = player.Character and player.Character.PrimaryPart
	local start = if root then root.CFrame else CFrame.new()
	local cap = if player == Players.LocalPlayer then 12 else OTHER_PLAYER_CAP
	for _, entry in parse(value, cap) do
		local model = PetModels.build(entry.petId)
		model:PivotTo(start)
		model.Parent = folder
		table.insert(owner.pets, {
			model = model,
			effects = RarityEffects.apply(model, entry.look),
			cf = start,
		})
	end
end

local function sync(player: Player)
	local root = player.Character and player.Character.PrimaryPart
	local local_ = Players.LocalPlayer.Character and Players.LocalPlayer.Character.PrimaryPart
	local inRange = root ~= nil
		and (
			player == Players.LocalPlayer
			or (local_ ~= nil and (root.Position - local_.Position).Magnitude <= RENDER_DISTANCE)
		)
	local value = player:GetAttribute("EquippedPets")
	local key = if inRange and typeof(value) == "string" then value else ""
	local owner = owners[player]
	if not owner then
		owner = { key = "", pets = {} }
		owners[player] = owner
	end
	if owner.key ~= key then
		owner.key = key
		rebuild(player, owner, key)
	end
end

local function follow(dt: number)
	local alpha = 1 - math.exp(-SMOOTHING * dt)
	local t = os.clock()
	for player, owner in owners do
		local root = player.Character and player.Character.PrimaryPart
		if not root then
			continue
		end
		local count = #owner.pets
		for i, pet in owner.pets do
			-- Arc behind the player, gently bobbing.
			local offsetX = (i - (count + 1) / 2) * SPACING
			local bob = math.sin(t * 3 + i) * 0.35
			local target = root.CFrame
				* CFrame.new(offsetX, -1.5 + bob, FOLLOW_DISTANCE + math.abs(offsetX) * 0.3)
			pet.cf = pet.cf:Lerp(target, alpha)
			pet.model:PivotTo(pet.cf)
		end
	end
end

function PetFollow.init()
	folder = Instance.new("Folder")
	folder.Name = "ClientPets"
	folder.Parent = Workspace
end

function PetFollow.start()
	Players.PlayerRemoving:Connect(function(player)
		local owner = owners[player]
		if owner then
			clear(owner)
			owners[player] = nil
		end
	end)
	RunService.RenderStepped:Connect(follow)
	while true do
		for _, player in Players:GetPlayers() do
			sync(player)
		end
		task.wait(0.5)
	end
end

return PetFollow
