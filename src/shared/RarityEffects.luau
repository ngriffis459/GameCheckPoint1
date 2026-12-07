--!strict
-- Shared rarity look. Each rarity keeps every effect layer below it and adds
-- its own (Rarities.luau `addsLayer`), so a Void pet carries all nine tiers.
-- Variants (Golden, Rainbow), Shiny and Huge add on top.
--
-- Client-only: call from controllers (pet followers, hatch reveal, index).
-- Built from Highlights, lights, particles, trails and Parts with built-in
-- textures only; no uploaded assets.
--
-- Cost control: every applied effect registers with one shared updater that
-- runs a few times a second and turns layers off with distance, and caps
-- Highlights (Roblox renders at most 31 at once).

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ActiveGame = require(script.Parent.ActiveGame)
local Types = require(script.Parent.Types)

export type Look = {
	rarity: Types.RarityId,
	variant: Types.VariantId?,
	shiny: boolean?,
	huge: boolean?,
}

export type Handle = {
	destroy: (self: Handle) -> (),
}

local NEAR = 45 -- all layers
local MID = 110 -- light layers only (outline, glow, cheap particles)
local MAX_HIGHLIGHTS = 24 -- leave headroom under the engine's 31
local UPDATE_INTERVAL = 0.3
local SPARKLE_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds" -- ships with the client

type Tracked = {
	root: BasePart,
	near: { Instance }, -- enabled only when near
	mid: { Instance }, -- enabled when near or mid
	highlights: { Highlight },
	rings: {
		{
			part: BasePart,
			radius: number,
			speed: number,
			angle: number,
			index: number,
			count: number,
		}
	},
	glitch: Highlight?,
	baseFill: number,
	rainbow: { BasePart }?,
	instances: { Instance },
	alive: boolean,
}

local RarityEffects = {}

local raritiesById: { [string]: Types.RarityDef } = {}
for _, r in ActiveGame.rarities do
	raritiesById[r.id] = r
end

local tracked: { Tracked } = {}
local updaterRunning = false

local function setEnabled(instance: Instance, on: boolean)
	if instance:IsA("ParticleEmitter") or instance:IsA("Trail") or instance:IsA("Light") then
		instance.Enabled = on
	elseif instance:IsA("Highlight") then
		instance.Enabled = on
	elseif instance:IsA("BasePart") then
		instance.LocalTransparencyModifier = if on then 0 else 1
	end
end

local function cameraPosition(): Vector3
	local camera = Workspace.CurrentCamera
	return if camera then camera.CFrame.Position else Vector3.zero
end

local function step()
	local camPos = cameraPosition()
	local withDistance: { { t: Tracked, d: number } } = {}
	for i = #tracked, 1, -1 do
		local t = tracked[i]
		if not t.alive or not t.root.Parent then
			table.remove(tracked, i)
			continue
		end
		table.insert(withDistance, { t = t, d = (t.root.Position - camPos).Magnitude })
	end
	table.sort(withDistance, function(a, b)
		return a.d < b.d
	end)

	local highlightsUsed = 0
	for _, entry in withDistance do
		local t, d = entry.t, entry.d
		local near, mid = d <= NEAR, d <= MID
		for _, inst in t.near do
			setEnabled(inst, near)
		end
		for _, inst in t.mid do
			setEnabled(inst, mid)
		end
		for _, h in t.highlights do
			local allow = mid and highlightsUsed < MAX_HIGHLIGHTS
			h.Enabled = allow
			if allow then
				highlightsUsed += 1
			end
		end
	end
end

local function animate(dt: number)
	local now = os.clock()
	for _, t in tracked do
		if not t.alive then
			continue
		end
		local center = t.root.Position
		for _, ring in t.rings do
			ring.angle += ring.speed * dt
			local a = ring.angle + (ring.index / ring.count) * math.pi * 2
			ring.part.CFrame = CFrame.new(
				center
					+ Vector3.new(
						math.cos(a) * ring.radius,
						-t.root.Size.Y * 0.5,
						math.sin(a) * ring.radius
					)
			) * CFrame.Angles(0, -a, 0)
		end
		if t.glitch and t.glitch.Enabled then
			local flick = math.floor(now * 12) % 7 == 0
			t.glitch.FillTransparency = if flick then 0.2 else t.baseFill
			t.glitch.FillColor = if math.floor(now * 30) % 2 == 0
				then Color3.new(1, 1, 1)
				else Color3.new(0, 0, 0)
		end
		if t.rainbow then
			local color = Color3.fromHSV((now * 0.25) % 1, 0.7, 1)
			for _, p in t.rainbow do
				p.Color = color
			end
		end
	end
end

local function ensureUpdater()
	if updaterRunning then
		return
	end
	updaterRunning = true
	task.spawn(function()
		while true do
			step()
			task.wait(UPDATE_INTERVAL)
		end
	end)
	RunService.RenderStepped:Connect(animate)
end

local function emitter(parent: Instance, color: Color3, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARKLE_TEXTURE
	e.Color = ColorSequence.new(color)
	e.LightEmission = 0.8
	e.Rate = 6
	e.Lifetime = NumberRange.new(0.8, 1.4)
	e.Speed = NumberRange.new(1, 2)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	for key, value in props do
		(e :: any)[key] = value
	end
	e.Parent = parent
	return e
end

local function bodyParts(model: Model): { BasePart }
	local parts = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			table.insert(parts, d)
		end
	end
	return parts
end

type LayerBuilder = (model: Model, t: Tracked, color: Color3) -> ()

local layers: { [Types.EffectLayer]: LayerBuilder } = {
	Outline = function(model, t, color)
		local h = Instance.new("Highlight")
		h.FillTransparency = 1
		h.OutlineColor = color
		h.OutlineTransparency = 0
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Adornee = model
		h.Parent = model
		table.insert(t.highlights, h)
		table.insert(t.instances, h)
	end,
	Glow = function(_model, t, color)
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 8 + t.root.Size.Magnitude
		light.Brightness = 1.2
		light.Parent = t.root
		table.insert(t.mid, light)
		table.insert(t.instances, light)
	end,
	Particles = function(_model, t, color)
		local e = emitter(t.root, color, {})
		table.insert(t.mid, e)
		table.insert(t.instances, e)
	end,
	Trail = function(_model, t, color)
		local size = t.root.Size
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, size.Y * 0.3, 0)
		a0.Parent = t.root
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -size.Y * 0.3, 0)
		a1.Parent = t.root
		local trail = Instance.new("Trail")
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Color = ColorSequence.new(color)
		trail.LightEmission = 0.7
		trail.Lifetime = 0.5
		trail.Transparency = NumberSequence.new(0.3, 1)
		trail.FaceCamera = true
		trail.Parent = t.root
		table.insert(t.near, trail)
		table.insert(t.instances, a0)
		table.insert(t.instances, a1)
		table.insert(t.instances, trail)
	end,
	RuneRing = function(model, t, color)
		local radius = math.max(t.root.Size.X, t.root.Size.Z) * 0.9 + 1
		local count = 6
		for i = 1, count do
			local p = Instance.new("Part")
			p.Name = "Rune"
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Material = Enum.Material.Neon
			p.Color = color
			p.Size = Vector3.new(0.6, 0.15, 0.6)
			p.Parent = model
			table.insert(
				t.rings,
				{ part = p, radius = radius, speed = 1.5, angle = 0, index = i, count = count }
			)
			table.insert(t.near, p)
			table.insert(t.instances, p)
		end
	end,
	Glitch = function(_model, t, _color)
		-- Flickers the Outline layer's Highlight (one Highlight per pet).
		t.glitch = t.highlights[1]
	end,
	StarCloak = function(_model, t, color)
		local e = emitter(t.root, color, {
			Rate = 14,
			Lifetime = NumberRange.new(2, 3),
			Speed = NumberRange.new(0.2, 0.6),
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.25),
				NumberSequenceKeypoint.new(0.5, 0.5),
				NumberSequenceKeypoint.new(1, 0),
			}),
			LightEmission = 1,
		})
		table.insert(t.near, e)
		table.insert(t.instances, e)
	end,
	VoidInversion = function(_model, t, color)
		-- Darkens the Outline layer's Highlight fill: the pet reads as a hole.
		local h = t.highlights[1]
		if h then
			h.FillColor = Color3.new(0, 0, 0)
			t.baseFill = 0.35
			h.FillTransparency = t.baseFill
		end
		-- Particles pulled inward instead of drifting out.
		local e = emitter(t.root, color, {
			Rate = 20,
			Speed = NumberRange.new(-3, -2),
			Lifetime = NumberRange.new(0.6, 0.9),
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		})
		table.insert(t.near, e)
		table.insert(t.instances, e)
	end,
}

local GOLD = Color3.fromRGB(255, 200, 60)

-- Applies the rarity look to `model` (needs a PrimaryPart). Returns a handle;
-- call handle:destroy() before reusing or removing the model.
function RarityEffects.apply(model: Model, look: Look): Handle
	local root = model.PrimaryPart
	assert(root, "RarityEffects.apply needs model.PrimaryPart")
	local rarity = raritiesById[look.rarity]
	local t: Tracked = {
		root = root,
		near = {},
		mid = {},
		highlights = {},
		rings = {},
		glitch = nil,
		baseFill = 1,
		rainbow = nil,
		instances = {},
		alive = true,
	}

	if rarity then
		for _, r in ActiveGame.rarities do
			if r.order <= rarity.order and r.addsLayer then
				local build = layers[r.addsLayer]
				if build then
					build(model, t, rarity.color)
				end
			end
		end
	end

	if look.variant == "Golden" then
		for _, p in bodyParts(model) do
			p.Color = p.Color:Lerp(GOLD, 0.75)
			p.Material = Enum.Material.Foil
		end
	elseif look.variant == "Rainbow" then
		t.rainbow = bodyParts(model)
	end
	if look.shiny then
		local e = emitter(root, Color3.new(1, 1, 1), { Rate = 10, LightEmission = 1 })
		table.insert(t.mid, e)
		table.insert(t.instances, e)
	end
	if look.huge then
		model:ScaleTo(model:GetScale() * 2.5)
	end

	table.insert(tracked, t)
	ensureUpdater()

	local handle = {}
	function handle.destroy(_self: Handle)
		t.alive = false
		for _, inst in t.instances do
			inst:Destroy()
		end
		table.clear(t.instances)
	end
	return (handle :: any) :: Handle
end

-- Rarity color for UI (odds panel, inventory, announcements).
function RarityEffects.color(rarityId: Types.RarityId): Color3
	local r = raritiesById[rarityId]
	return if r then r.color else Color3.new(1, 1, 1)
end

return RarityEffects
