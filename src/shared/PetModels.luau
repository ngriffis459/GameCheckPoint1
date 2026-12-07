--!strict
-- Builds the visual model for a pet. Uses the owner's own model at
-- ReplicatedStorage/Assets/Pets/<modelName> when it exists, otherwise a
-- simple placeholder made of Parts, colored per pet. Client-only use.
-- Models placed in Assets must be the owner's own work (see COMPLIANCE.md).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActiveGame = require(script.Parent.ActiveGame)
local Types = require(script.Parent.Types)

local PetModels = {}

local petsById: { [string]: Types.PetDef } = {}
for _, pet in ActiveGame.pets do
	petsById[pet.id] = pet
end

function PetModels.def(petId: string): Types.PetDef?
	return petsById[petId]
end

local function hashHue(text: string): number
	local h = 0
	for i = 1, #text do
		h = (h * 31 + string.byte(text, i)) % 1000
	end
	return h / 1000
end

local function prep(p: BasePart)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
end

local function placeholder(petId: string): Model
	local model = Instance.new("Model")
	local hue = hashHue(petId)
	local bodyColor = Color3.fromHSV(hue, 0.45, 0.95)

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.one * 2.4
	body.Color = bodyColor
	body.Material = Enum.Material.SmoothPlastic
	prep(body)
	body.Parent = model

	local function attach(name: string, size: Vector3, offset: CFrame, color: Color3, ball: boolean)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		if ball then
			p.Shape = Enum.PartType.Ball
		end
		prep(p)
		p.CFrame = body.CFrame * offset
		p.Parent = model
	end

	local earColor = Color3.fromHSV(hue, 0.6, 0.75)
	attach(
		"EarL",
		Vector3.new(0.5, 1, 0.3),
		CFrame.new(-0.6, 1.2, 0) * CFrame.Angles(0, 0, math.rad(15)),
		earColor,
		false
	)
	attach(
		"EarR",
		Vector3.new(0.5, 1, 0.3),
		CFrame.new(0.6, 1.2, 0) * CFrame.Angles(0, 0, math.rad(-15)),
		earColor,
		false
	)
	attach(
		"EyeL",
		Vector3.one * 0.4,
		CFrame.new(-0.45, 0.25, -1.05),
		Color3.new(0.05, 0.05, 0.05),
		true
	)
	attach(
		"EyeR",
		Vector3.one * 0.4,
		CFrame.new(0.45, 0.25, -1.05),
		Color3.new(0.05, 0.05, 0.05),
		true
	)

	model.PrimaryPart = body
	return model
end

-- Returns a new Model with PrimaryPart set; all parts anchored and
-- non-colliding so the client can CFrame it freely.
function PetModels.build(petId: string): Model
	local def = petsById[petId]
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("Pets")
	local source = def and folder and folder:FindFirstChild(def.modelName)
	if source and source:IsA("Model") and source.PrimaryPart then
		local model = source:Clone()
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				prep(d)
			elseif d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") then
				d:Destroy() -- pet models are visuals only; never run code from them
			end
		end
		model.Name = petId
		return model
	end
	local model = placeholder(petId)
	model.Name = petId
	return model
end

return PetModels
