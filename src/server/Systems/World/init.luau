--!strict
-- Builds a placeholder map from ActiveGame config: one floor per area laid
-- out along +Z, a gate wall between areas, an egg stand per egg, a breakable
-- region and teleport point per area, boss arenas, the server shop and
-- leaderboards. Everything is plain Parts made here, so the place has no
-- outside models, meshes, decals, sounds or scripts.
--
-- To use a hand-built map instead, put a Folder named "Map" in Workspace
-- with the same tags (see Shared/MapTags). This system then leaves it alone.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ActiveGame = require(Shared.ActiveGame)
local MapTags = require(Shared.MapTags)
local Types = require(Shared.Types)
local Decor = require(script.Decor)

local AREA_SIZE = 160 -- each area is a square floor this many studs wide
local HALF = AREA_SIZE / 2
local WALL_HEIGHT = 24
local CEILING_HEIGHT = 48 -- roof height for cave themes
local GATE_WIDTH = 32
local FLOOR_THICKNESS = 4

-- Used for areas whose config has no theme.
local DEFAULT_THEME: Types.AreaTheme = {
	floorColor = Color3.fromRGB(110, 170, 90),
	floorMaterial = Enum.Material.Grass,
	wallColor = Color3.fromRGB(90, 90, 100),
	accentColor = Color3.fromRGB(255, 200, 60),
	decor = "Trees",
	clockTime = 14,
	ambient = Color3.fromRGB(110, 110, 110),
	outdoorAmbient = Color3.fromRGB(150, 150, 150),
	brightness = 2,
	fogColor = Color3.fromRGB(200, 225, 255),
	haze = 0.5,
	density = 0.25,
}

local World = {}

local function formatNumber(n: number): string
	local s = tostring(math.floor(n))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if formatted:sub(1, 1) == "," then
		formatted = formatted:sub(2)
	end
	return formatted
end

local function makePart(props: {
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3?,
	material: Enum.Material?,
	transparency: number?,
	canCollide: boolean?,
	shape: Enum.PartType?,
	parent: Instance,
}): Part
	local part = Instance.new("Part")
	part.Name = props.name
	part.Anchored = true
	part.Size = props.size
	part.CFrame = props.cframe
	part.Color = props.color or Color3.fromRGB(163, 162, 165)
	part.Material = props.material or Enum.Material.SmoothPlastic
	part.Transparency = props.transparency or 0
	part.CanCollide = if props.canCollide == nil then true else props.canCollide
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if props.shape then
		part.Shape = props.shape
	end
	part.Parent = props.parent
	return part
end

-- Invisible marker parts: never collide, never block clicks or raycasts.
local function makeMarker(name: string, size: Vector3, cframe: CFrame, parent: Instance): Part
	local part = makePart({
		name = name,
		size = size,
		cframe = cframe,
		transparency = 1,
		canCollide = false,
		parent = parent,
	})
	part.CanQuery = false
	part.CanTouch = false
	return part
end

local function addLabel(adornee: BasePart, text: string, offsetY: number)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(220, 50)
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.MaxDistance = 120
	gui.AlwaysOnTop = false
	gui.Adornee = adornee

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Text = text
	label.Parent = gui

	gui.Parent = adornee
end

local function areaCenterZ(area: Types.AreaDef): number
	return (area.order - 1) * AREA_SIZE
end

local function themeOf(area: Types.AreaDef): Types.AreaTheme
	return area.theme or DEFAULT_THEME
end

local function buildFloor(area: Types.AreaDef, parent: Instance)
	local z = areaCenterZ(area)
	local theme = themeOf(area)
	local floor = makePart({
		name = "Floor",
		size = Vector3.new(AREA_SIZE, FLOOR_THICKNESS, AREA_SIZE),
		cframe = CFrame.new(0, -FLOOR_THICKNESS / 2, z),
		color = theme.floorColor,
		material = theme.floorMaterial,
		parent = parent,
	})
	floor:SetAttribute("AreaId", area.id)
	CollectionService:AddTag(floor, MapTags.AreaZone)

	-- Side walls so players can't walk off the map; caves get a roof.
	local wallHeight = if theme.ceiling then CEILING_HEIGHT else WALL_HEIGHT
	for _, side in { -1, 1 } do
		makePart({
			name = "SideWall",
			size = Vector3.new(2, wallHeight, AREA_SIZE),
			cframe = CFrame.new(side * (HALF + 1), wallHeight / 2, z),
			color = theme.wallColor,
			material = Enum.Material.Slate,
			parent = parent,
		})
	end
	if theme.ceiling then
		makePart({
			name = "Ceiling",
			size = Vector3.new(AREA_SIZE + 4, 4, AREA_SIZE),
			cframe = CFrame.new(0, CEILING_HEIGHT + 2, z),
			color = theme.wallColor,
			material = Enum.Material.Rock,
			parent = parent,
		})
	end

	local spawnPoint =
		makeMarker("AreaSpawn", Vector3.new(4, 1, 4), CFrame.new(0, 3, z - HALF + 15), parent)
	spawnPoint:SetAttribute("AreaId", area.id)
	CollectionService:AddTag(spawnPoint, MapTags.AreaSpawn)

	local region =
		makeMarker("BreakableRegion", Vector3.new(90, 1, 50), CFrame.new(-15, 0.5, z + 40), parent)
	region:SetAttribute("AreaId", area.id)
	CollectionService:AddTag(region, MapTags.BreakableRegion)
end

-- Wall across the +Z edge of `fromArea` with a gate into `toArea`.
local function buildGateWall(fromArea: Types.AreaDef, toArea: Types.AreaDef, parent: Instance)
	local z = areaCenterZ(fromArea) + HALF
	local theme = themeOf(toArea)
	local wallWidth = (AREA_SIZE - GATE_WIDTH) / 2
	for _, side in { -1, 1 } do
		makePart({
			name = "GateWall",
			size = Vector3.new(wallWidth, WALL_HEIGHT, 2),
			cframe = CFrame.new(side * (GATE_WIDTH / 2 + wallWidth / 2), WALL_HEIGHT / 2, z),
			color = theme.wallColor,
			material = Enum.Material.Slate,
			parent = parent,
		})
	end

	-- Caves: close the gap between the gate wall and the roof.
	if themeOf(fromArea).ceiling or theme.ceiling then
		local h = CEILING_HEIGHT - WALL_HEIGHT
		makePart({
			name = "GateLintel",
			size = Vector3.new(AREA_SIZE, h, 2),
			cframe = CFrame.new(0, WALL_HEIGHT + h / 2, z),
			color = theme.wallColor,
			material = Enum.Material.Rock,
			parent = parent,
		})
	end

	local gate = makePart({
		name = "Gate",
		size = Vector3.new(GATE_WIDTH, WALL_HEIGHT, 1),
		cframe = CFrame.new(0, WALL_HEIGHT / 2, z),
		color = theme.accentColor,
		material = Enum.Material.ForceField,
		transparency = 0.3,
		canCollide = false,
		parent = parent,
	})
	gate:SetAttribute("AreaId", toArea.id)
	gate:SetAttribute("Cost", toArea.unlockCost)
	CollectionService:AddTag(gate, MapTags.AreaGate)
	addLabel(
		gate,
		`{toArea.displayName}: {formatNumber(toArea.unlockCost)} {ActiveGame.currencyName}`,
		6
	)
end

local function buildEggStand(
	egg: Types.EggDef,
	area: Types.AreaDef,
	index: number,
	parent: Instance
)
	local z = areaCenterZ(area) - 20
	local x = -50 + (index - 1) * 25
	local origin = CFrame.new(x, 0, z)

	local model = Instance.new("Model")
	model.Name = egg.id
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic

	local base = makePart({
		name = "Base",
		size = Vector3.new(2, 10, 10),
		cframe = origin * CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.rad(90)),
		color = Color3.fromRGB(230, 230, 235),
		shape = Enum.PartType.Cylinder,
		parent = model,
	})

	local eggPart = makePart({
		name = "Egg",
		size = Vector3.new(5, 7, 5),
		cframe = origin * CFrame.new(0, 5.5, 0),
		color = Color3.fromRGB(250, 240, 210),
		canCollide = false,
		parent = model,
	})
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = eggPart

	-- Reveal camera: in front of the egg on the side players walk up from.
	local eggPos = eggPart.Position
	makeMarker(
		"HatchCamera",
		Vector3.new(1, 1, 1),
		CFrame.lookAt(eggPos + Vector3.new(0, 2, -14), eggPos),
		model
	)

	local priceText = if egg.currency == "Robux"
		then "Robux: tap for odds"
		else `{formatNumber(egg.price)} {ActiveGame.currencyName}`
	addLabel(eggPart, `{egg.displayName}\n{priceText}`, 6)

	model.PrimaryPart = base
	model:SetAttribute("EggId", egg.id)
	CollectionService:AddTag(model, MapTags.EggStand)
	model.Parent = parent
end

local function buildBossArena(boss: Types.BossDef, area: Types.AreaDef, parent: Instance)
	local z = areaCenterZ(area) + 40
	local model = Instance.new("Model")
	model.Name = `{boss.id}Arena`
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic

	makePart({
		name = "Floor",
		size = Vector3.new(1, 40, 40),
		cframe = CFrame.new(55, 0.5, z) * CFrame.Angles(0, 0, math.rad(90)),
		color = Color3.fromRGB(120, 40, 40),
		material = Enum.Material.Basalt,
		shape = Enum.PartType.Cylinder,
		parent = model,
	})
	local center = makeMarker("Center", Vector3.new(2, 2, 2), CFrame.new(55, 4, z), model)
	addLabel(center, boss.displayName, 10)

	model.PrimaryPart = center
	model:SetAttribute("AreaId", area.id)
	CollectionService:AddTag(model, MapTags.BossArena)
	model.Parent = parent
end

local function buildHub(firstArea: Types.AreaDef, parent: Instance)
	local z = areaCenterZ(firstArea)

	local shop = Instance.new("Model")
	shop.Name = "ServerShop"
	shop.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local counter = makePart({
		name = "Counter",
		size = Vector3.new(12, 4, 4),
		cframe = CFrame.new(65, 2, z - 30) * CFrame.Angles(0, math.rad(90), 0),
		color = Color3.fromRGB(150, 100, 60),
		material = Enum.Material.Wood,
		parent = shop,
	})
	makePart({
		name = "Awning",
		size = Vector3.new(14, 1, 8),
		cframe = CFrame.new(65, 10, z - 30) * CFrame.Angles(0, math.rad(90), 0),
		color = Color3.fromRGB(200, 60, 60),
		parent = shop,
	})
	addLabel(counter, "Traveling Shop", 10)
	shop.PrimaryPart = counter
	CollectionService:AddTag(shop, MapTags.ServerShop)
	shop.Parent = parent

	local boards = { "Hatches", "Rebirths", "Rarest" }
	for i, board in boards do
		local part = makePart({
			name = `{board}Board`,
			size = Vector3.new(1, 14, 12),
			cframe = CFrame.new(-70, 9, z - 50 + (i - 1) * 18),
			color = Color3.fromRGB(30, 30, 40),
			parent = parent,
		})
		part:SetAttribute("Board", board)
		CollectionService:AddTag(part, MapTags.Leaderboard)
		addLabel(part, `Top {board}`, 9)
	end
end

-- Rectangles {minX, maxX, minZ, maxZ} (Z relative to the area's center)
-- where decor must not go: paths, stands, regions and arenas stay clear.
local function clearZones(area: Types.AreaDef, eggs: number, boss: boolean): { { number } }
	local zones: { { number } } = {
		{ -16, 16, -HALF, HALF }, -- main path
		{ -HALF, HALF, -HALF, -HALF + 8 }, -- along the back/gate walls
		{ -HALF, HALF, HALF - 8, HALF },
		{ -64, 32, 12, 68 }, -- breakable region
	}
	if eggs > 0 then
		table.insert(zones, { -62, -50 + (eggs - 1) * 25 + 10, -36, -4 })
	end
	if boss then
		table.insert(zones, { 30, HALF, 16, 64 })
	end
	if area.order == 1 then
		table.insert(zones, { 54, HALF, -46, -14 }) -- shop
		table.insert(zones, { -HALF, -60, -64, -4 }) -- leaderboards
	end
	return zones
end

function World.init()
	if Workspace:FindFirstChild("Map") then
		print("[World] using hand-built Workspace.Map")
		return
	end

	local map = Instance.new("Folder")
	map.Name = "Map"

	local areas = table.clone(ActiveGame.areas)
	table.sort(areas, function(a, b)
		return a.order < b.order
	end)
	local areaById: { [string]: Types.AreaDef } = {}
	local areaFolders: { [string]: Folder } = {}

	for i, area in areas do
		areaById[area.id] = area
		local folder = Instance.new("Folder")
		folder.Name = area.id
		folder.Parent = map
		areaFolders[area.id] = folder
		buildFloor(area, folder)
		local nextArea = areas[i + 1]
		if nextArea then
			buildGateWall(area, nextArea, folder)
		end
	end

	-- Back wall behind the first area and end wall after the last.
	if #areas > 0 then
		local first, last = areas[1], areas[#areas]
		for _, z in { areaCenterZ(first) - HALF, areaCenterZ(last) + HALF } do
			makePart({
				name = "EndWall",
				size = Vector3.new(AREA_SIZE, CEILING_HEIGHT, 2),
				cframe = CFrame.new(0, CEILING_HEIGHT / 2, z),
				color = themeOf(if z < 0 then first else last).wallColor,
				material = Enum.Material.Slate,
				parent = map,
			})
		end
		buildHub(first, areaFolders[first.id])
	end

	local eggCount: { [string]: number } = {}
	for _, egg in ActiveGame.eggs do
		local area = areaById[egg.areaId]
		if not area then
			warn(`[World] egg {egg.id} names unknown area {egg.areaId}; skipped`)
			continue
		end
		eggCount[area.id] = (eggCount[area.id] or 0) + 1
		buildEggStand(egg, area, eggCount[area.id], areaFolders[area.id])
	end

	local hasBoss: { [string]: boolean } = {}
	for _, boss in ActiveGame.bosses do
		local area = areaById[boss.areaId]
		if area then
			hasBoss[area.id] = true
			buildBossArena(boss, area, areaFolders[area.id])
		else
			warn(`[World] boss {boss.id} names unknown area {boss.areaId}; skipped`)
		end
	end

	for _, area in areas do
		local keepClear = clearZones(area, eggCount[area.id] or 0, hasBoss[area.id] == true)
		local z = areaCenterZ(area)
		local function isFree(x: number, pz: number): boolean
			local localZ = pz - z
			for _, r in keepClear do
				if x >= r[1] and x <= r[2] and localZ >= r[3] and localZ <= r[4] then
					return false
				end
			end
			return true
		end
		Decor.build(themeOf(area), {
			centerZ = z,
			halfSize = HALF - 4,
			seed = area.order,
			isFree = isFree,
			parent = areaFolders[area.id],
		})
	end

	map.Parent = Workspace
	print(`[World] built placeholder map: {#areas} areas, {#ActiveGame.eggs} eggs`)
end

return World
