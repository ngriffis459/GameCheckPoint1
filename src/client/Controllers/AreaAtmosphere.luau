--!strict
-- Blends lighting and atmosphere to the theme of the area the player is in,
-- and shows the area's name when they walk into it. Client-only and purely
-- visual: Lighting changes made here are seen by this player alone.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ActiveGame = require(Shared.ActiveGame)
local MapTags = require(Shared.MapTags)
local Types = require(Shared.Types)

local CHECK_INTERVAL = 0.25
local BLEND = TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local BANNER_IN = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local BANNER_OUT = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local player = Players.LocalPlayer

local AreaAtmosphere = {}

local areasById: { [string]: Types.AreaDef } = {}
local zones: { BasePart } = {}
local currentAreaId: string? = nil
local atmosphere: Atmosphere
local bannerLabel: TextLabel

local function addZone(instance: Instance)
	if instance:IsA("BasePart") then
		table.insert(zones, instance)
	end
end

local function removeZone(instance: Instance)
	local index = table.find(zones, instance :: any)
	if index then
		table.remove(zones, index)
	end
end

local function zoneAt(position: Vector3): string?
	for _, zone in zones do
		local offset = zone.CFrame:PointToObjectSpace(position)
		local half = zone.Size / 2
		if math.abs(offset.X) <= half.X and math.abs(offset.Z) <= half.Z then
			local id = zone:GetAttribute("AreaId")
			if typeof(id) == "string" then
				return id
			end
		end
	end
	return nil
end

local function makeBanner()
	local gui = Instance.new("ScreenGui")
	gui.Name = "AreaBanner"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 5

	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.22)
	label.Size = UDim2.fromScale(0.5, 0.08)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextTransparency = 1
	label.TextStrokeTransparency = 1
	label.Parent = gui

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Transparency = 1
	stroke.Parent = label

	local scale = Instance.new("UIScale")
	scale.Parent = label

	gui.Parent = player:WaitForChild("PlayerGui")
	bannerLabel = label
end

local bannerToken = 0
local function showBanner(text: string, color: Color3)
	bannerToken += 1
	local token = bannerToken
	local label = bannerLabel
	local stroke = label:FindFirstChildOfClass("UIStroke") :: UIStroke
	local scale = label:FindFirstChildOfClass("UIScale") :: UIScale
	label.Text = text
	stroke.Color = color:Lerp(Color3.new(0, 0, 0), 0.5)
	scale.Scale = 0.6
	TweenService:Create(label, BANNER_IN, { TextTransparency = 0 }):Play()
	TweenService:Create(stroke, BANNER_IN, { Transparency = 0 }):Play()
	TweenService:Create(scale, BANNER_IN, { Scale = 1 }):Play()
	task.delay(2.2, function()
		if token ~= bannerToken then
			return
		end
		TweenService:Create(label, BANNER_OUT, { TextTransparency = 1 }):Play()
		TweenService:Create(stroke, BANNER_OUT, { Transparency = 1 }):Play()
	end)
end

local function applyTheme(area: Types.AreaDef, instant: boolean)
	local theme = area.theme
	if not theme then
		return
	end
	local lightingGoal = {
		ClockTime = theme.clockTime,
		Ambient = theme.ambient,
		OutdoorAmbient = theme.outdoorAmbient,
		Brightness = theme.brightness,
	}
	local atmosphereGoal = {
		Color = theme.fogColor,
		Decay = theme.fogColor:Lerp(Color3.new(0, 0, 0), 0.5),
		Haze = theme.haze,
		Density = theme.density,
	}
	if instant then
		for key, value in lightingGoal do
			(Lighting :: any)[key] = value
		end
		for key, value in atmosphereGoal do
			(atmosphere :: any)[key] = value
		end
	else
		TweenService:Create(Lighting, BLEND, lightingGoal):Play()
		TweenService:Create(atmosphere, BLEND, atmosphereGoal):Play()
	end
end

local function update()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local areaId = zoneAt(root.Position)
	if not areaId or areaId == currentAreaId then
		return
	end
	local area = areasById[areaId]
	if not area then
		return
	end
	local first = currentAreaId == nil
	currentAreaId = areaId
	applyTheme(area, first)
	local color = if area.theme then area.theme.accentColor else Color3.new(1, 1, 1)
	showBanner(area.displayName, color)
end

function AreaAtmosphere.init()
	for _, area in ActiveGame.areas do
		areasById[area.id] = area
	end
	local existing = Lighting:FindFirstChildOfClass("Atmosphere")
	if existing then
		atmosphere = existing
	else
		atmosphere = Instance.new("Atmosphere")
		atmosphere.Parent = Lighting
	end
end

function AreaAtmosphere.start()
	makeBanner()
	for _, zone in CollectionService:GetTagged(MapTags.AreaZone) do
		addZone(zone)
	end
	CollectionService:GetInstanceAddedSignal(MapTags.AreaZone):Connect(addZone)
	CollectionService:GetInstanceRemovedSignal(MapTags.AreaZone):Connect(removeZone)

	while true do
		update()
		task.wait(CHECK_INTERVAL)
	end
end

return AreaAtmosphere
