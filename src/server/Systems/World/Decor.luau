--!strict
-- Scatters themed props over an area: trees, crystals, lava rocks, clouds or
-- void shards. Plain Parts and built-in materials only. Placement is seeded
-- by the area's order, so every server builds the same layout.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage:WaitForChild("Shared").Types)

export type Options = {
	centerZ: number,
	halfSize: number,
	seed: number,
	isFree: (x: number, z: number) -> boolean,
	parent: Instance,
}

local PROP_COUNT = 22
local MAX_LIGHTS = 6 -- PointLights cost performance; keep a few per area

local Decor = {}

local function part(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	parent: Instance,
	solid: boolean
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material
	p.CanCollide = solid
	p.CanQuery = solid
	p.CanTouch = false
	p.CastShadow = solid
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function ball(
	name: string,
	diameter: number,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	parent: Instance,
	solid: boolean
): Part
	local p = part(name, Vector3.one * diameter, cframe, color, material, parent, solid)
	p.Shape = Enum.PartType.Ball
	return p
end

local function light(p: BasePart, color: Color3, range: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = 1.5
	l.Parent = p
end

local function vary(color: Color3, rng: Random, amount: number): Color3
	local h, s, v = color:ToHSV()
	return Color3.fromHSV(
		(h + rng:NextNumber(-amount, amount) * 0.1) % 1,
		math.clamp(s + rng:NextNumber(-amount, amount), 0, 1),
		math.clamp(v + rng:NextNumber(-amount, amount), 0, 1)
	)
end

type Builder = (
	theme: Types.AreaTheme,
	at: Vector3,
	rng: Random,
	parent: Instance,
	lit: boolean
) -> ()

local builders: { [Types.AreaDecor]: Builder } = {
	Trees = function(theme, at, rng, parent, _lit)
		local height = rng:NextNumber(7, 12)
		part(
			"Trunk",
			Vector3.new(1.6, height, 1.6),
			CFrame.new(at + Vector3.new(0, height / 2, 0)),
			Color3.fromRGB(110, 75, 50),
			Enum.Material.Wood,
			parent,
			true
		)
		local leaf = vary(theme.floorColor:Lerp(Color3.fromRGB(40, 120, 40), 0.5), rng, 0.08)
		local size = rng:NextNumber(7, 10)
		ball(
			"Canopy",
			size,
			CFrame.new(at + Vector3.new(0, height + size * 0.25, 0)),
			leaf,
			Enum.Material.Grass,
			parent,
			false
		)
		ball(
			"Canopy",
			size * 0.7,
			CFrame.new(
				at + Vector3.new(rng:NextNumber(-2, 2), height + size * 0.6, rng:NextNumber(-2, 2))
			),
			leaf,
			Enum.Material.Grass,
			parent,
			false
		)
	end,

	Crystals = function(theme, at, rng, parent, lit)
		for i = 1, rng:NextInteger(2, 4) do
			local h = rng:NextNumber(4, 14)
			local cf = CFrame.new(
				at + Vector3.new(rng:NextNumber(-2, 2), h / 2 - 0.5, rng:NextNumber(-2, 2))
			) * CFrame.Angles(
				math.rad(rng:NextNumber(-20, 20)),
				rng:NextNumber(0, math.pi),
				math.rad(rng:NextNumber(-20, 20))
			)
			local glowing = i == 1
			local p = part(
				"Crystal",
				Vector3.new(rng:NextNumber(1.5, 3), h, rng:NextNumber(1.5, 3)),
				cf,
				vary(theme.accentColor, rng, 0.1),
				if glowing then Enum.Material.Neon else Enum.Material.Glass,
				parent,
				true
			)
			if glowing and lit then
				light(p, theme.accentColor, 14)
			end
		end
	end,

	Lava = function(theme, at, rng, parent, lit)
		if rng:NextNumber() < 0.4 then
			local pool = part(
				"LavaPool",
				Vector3.new(0.3, rng:NextNumber(8, 14), rng:NextNumber(8, 14)),
				CFrame.new(at + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
				theme.accentColor,
				Enum.Material.Neon,
				parent,
				false
			)
			pool.Shape = Enum.PartType.Cylinder
			if lit then
				light(pool, theme.accentColor, 18)
			end
		else
			local s = rng:NextNumber(3, 8)
			part(
				"Rock",
				Vector3.new(s, s * rng:NextNumber(0.6, 1.4), s * rng:NextNumber(0.7, 1.3)),
				CFrame.new(at + Vector3.new(0, s * 0.35, 0))
					* CFrame.Angles(
						rng:NextNumber(0, 0.6),
						rng:NextNumber(0, math.pi),
						rng:NextNumber(0, 0.6)
					),
				vary(theme.wallColor, rng, 0.05),
				Enum.Material.Basalt,
				parent,
				true
			)
		end
	end,

	Clouds = function(theme, at, rng, parent, _lit)
		if rng:NextNumber() < 0.3 then
			local h = rng:NextNumber(10, 18)
			local pillar = part(
				"Pillar",
				Vector3.new(h, 3, 3),
				CFrame.new(at + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
				theme.wallColor,
				Enum.Material.Marble,
				parent,
				true
			)
			pillar.Shape = Enum.PartType.Cylinder
			return
		end
		local y = rng:NextNumber(2, 9)
		for _ = 1, rng:NextInteger(3, 5) do
			ball(
				"Cloud",
				rng:NextNumber(4, 8),
				CFrame.new(
					at
						+ Vector3.new(
							rng:NextNumber(-4, 4),
							y + rng:NextNumber(-1, 1),
							rng:NextNumber(-3, 3)
						)
				),
				Color3.new(1, 1, 1),
				Enum.Material.SmoothPlastic,
				parent,
				false
			)
		end
	end,

	VoidShards = function(theme, at, rng, parent, lit)
		local h = rng:NextNumber(5, 12)
		local p = part(
			"Shard",
			Vector3.new(rng:NextNumber(0.8, 2), h, rng:NextNumber(0.8, 2)),
			CFrame.new(at + Vector3.new(0, rng:NextNumber(4, 14), 0))
				* CFrame.Angles(
					rng:NextNumber(-0.8, 0.8),
					rng:NextNumber(0, math.pi),
					rng:NextNumber(-0.8, 0.8)
				),
			if rng:NextNumber() < 0.5 then theme.accentColor else Color3.fromRGB(10, 5, 20),
			if rng:NextNumber() < 0.5 then Enum.Material.Neon else Enum.Material.Glass,
			parent,
			false
		)
		if lit then
			light(p, theme.accentColor, 12)
		end
	end,

	Burrow = function(theme, at, rng, parent, lit)
		if rng:NextNumber() < 0.55 then
			-- Arching roots poking out of the dirt.
			for _ = 1, rng:NextInteger(2, 3) do
				local len = rng:NextNumber(6, 12)
				local root = part(
					"Root",
					Vector3.new(len, 1, 1),
					CFrame.new(at + Vector3.new(rng:NextNumber(-2, 2), 0.6, rng:NextNumber(-2, 2)))
						* CFrame.Angles(
							0,
							rng:NextNumber(0, math.pi * 2),
							math.rad(rng:NextNumber(10, 35))
						),
					Color3.fromRGB(95, 65, 45),
					Enum.Material.Wood,
					parent,
					true
				)
				root.Shape = Enum.PartType.Cylinder
			end
		else
			-- Lantern hanging on a post.
			part(
				"Post",
				Vector3.new(0.6, 9, 0.6),
				CFrame.new(at + Vector3.new(0, 4.5, 0)),
				Color3.fromRGB(80, 60, 45),
				Enum.Material.Wood,
				parent,
				true
			)
			part(
				"Arm",
				Vector3.new(3, 0.4, 0.4),
				CFrame.new(at + Vector3.new(1.3, 8.8, 0)),
				Color3.fromRGB(80, 60, 45),
				Enum.Material.Wood,
				parent,
				false
			)
			local lamp = ball(
				"Lantern",
				1.3,
				CFrame.new(at + Vector3.new(2.5, 7.6, 0)),
				theme.accentColor,
				Enum.Material.Neon,
				parent,
				false
			)
			if lit then
				light(lamp, theme.accentColor, 18)
			end
		end
	end,

	Geodes = function(theme, at, rng, parent, lit)
		local size = rng:NextNumber(7, 12)
		ball(
			"Geode",
			size,
			CFrame.new(at + Vector3.new(0, size * 0.2, 0)),
			vary(theme.wallColor, rng, 0.05),
			Enum.Material.Rock,
			parent,
			true
		)
		for i = 1, rng:NextInteger(3, 6) do
			local h = rng:NextNumber(2, 5)
			local yaw = rng:NextNumber(0, math.pi * 2)
			local p = part(
				"GeodeCrystal",
				Vector3.new(0.9, h, 0.9),
				CFrame.new(at + Vector3.new(0, size * 0.35, 0))
					* CFrame.Angles(0, yaw, 0)
					* CFrame.new(0, 0, -size * 0.45)
					* CFrame.Angles(math.rad(-50 + rng:NextNumber(-15, 15)), 0, 0),
				vary(theme.accentColor, rng, 0.08),
				if i == 1 then Enum.Material.Neon else Enum.Material.Glass,
				parent,
				false
			)
			if i == 1 and lit then
				light(p, theme.accentColor, 14)
			end
		end
	end,

	Mushrooms = function(theme, at, rng, parent, lit)
		for i = 1, rng:NextInteger(1, 3) do
			local h = if i == 1 then rng:NextNumber(6, 12) else rng:NextNumber(2, 4)
			local pos = at
				+ (
					if i == 1
						then Vector3.zero
						else Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3))
				)
			part(
				"Stem",
				Vector3.new(h * 0.15 + 0.4, h, h * 0.15 + 0.4),
				CFrame.new(pos + Vector3.new(0, h / 2, 0)),
				Color3.fromRGB(225, 220, 200),
				Enum.Material.SmoothPlastic,
				parent,
				i == 1
			)
			local capSize = h * 0.7 + 1.5
			local cap = part(
				"Cap",
				Vector3.new(capSize, capSize * 0.45, capSize),
				CFrame.new(pos + Vector3.new(0, h, 0)),
				vary(theme.accentColor, rng, 0.08),
				Enum.Material.Neon,
				parent,
				false
			)
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = cap
			if i == 1 and lit then
				light(cap, theme.accentColor, 16)
			end
		end
	end,
}

function Decor.build(theme: Types.AreaTheme, options: Options)
	local builder = builders[theme.decor]
	if not builder then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Decor"
	local rng = Random.new(options.seed * 7919)
	local placed, lights = 0, 0
	for _ = 1, PROP_COUNT * 10 do
		if placed >= PROP_COUNT then
			break
		end
		local x = rng:NextNumber(-options.halfSize, options.halfSize)
		local z = options.centerZ + rng:NextNumber(-options.halfSize, options.halfSize)
		if options.isFree(x, z) then
			local lit = lights < MAX_LIGHTS and rng:NextNumber() < 0.5
			if lit then
				lights += 1
			end
			builder(theme, Vector3.new(x, 0, z), rng, folder, lit)
			placed += 1
		end
	end
	folder.Parent = options.parent
end

return Decor
