-- BuildingModels (ModuleScript) - procedural models for every building type
local Util = require(script.Parent.GameUtil)
local Buildings = require(script.Parent.Buildings)
local BuildingModels = {}

function BuildingModels.build(game, tile, building)
	local self = game
	if not tile or not building then return end
	self:destroyBuildingModel(tile)
	local def = Buildings.DEFS[building.type]
	if not def then return end
	local ownerId = tile.owner
	local pd = ownerId and self.playerData[ownerId] or nil
	local ownerColor = pd and pd.color or Color3.fromRGB(180, 180, 180)
	local folder = self.buildingsFolder
	if not folder then return end
	local base = Vector3.new(tile.position.X, tile.position.Y + 0.3, tile.position.Z)
	local model = Instance.new("Model")
	model.Name = "Building_" .. tostring(building.type) .. "_" .. tostring(tile.key)
	model:SetAttribute("TileKey", tile.key)
	model:SetAttribute("BuildingType", building.type)

	local function add(name, size, pos, color, material, yaw, props)
		local p = Util.makePart({
			Name = name, Size = size, Color = color, Material = material or Enum.Material.Slate,
			CFrame = CFrame.new(base + pos) * CFrame.Angles(0, math.rad(yaw or 0), 0),
		})
		if props then for k, v in pairs(props) do p[k] = v end end
		p.Parent = model
		p:SetAttribute("TileKey", tile.key)
		return p
	end

	local function addCyl(name, dia, height, pos, color, material)
		local p = add(name, Vector3.new(height, dia, dia), pos, color, material)
		p.Shape = Enum.PartType.Cylinder
		p.CFrame = CFrame.new(base + pos) * CFrame.Angles(0, 0, math.rad(90))
		return p
	end

	local function addBall(name, size, pos, color, material, props)
		local p = add(name, Vector3.new(size, size, size), pos, color, material, 0, { Shape = Enum.PartType.Ball })
		if props then for k, v in pairs(props) do p[k] = v end end
		return p
	end

	local function addDisc(name, dia, thickness, pos, color, material)
		return add(name, Vector3.new(dia, dia, thickness), pos, color, material, 0, { Shape = Enum.PartType.Ball })
	end

	local function addWedge(name, size, pos, color, material, yaw)
		local p = Instance.new("WedgePart")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Size = size
		p.Color = color
		p.Material = material or Enum.Material.Slate
		p.CFrame = CFrame.new(base + pos) * CFrame.Angles(0, math.rad(yaw or 0), 0)
		p.Parent = model
		p:SetAttribute("TileKey", tile.key)
		return p
	end

	add("Pad", Vector3.new(5.6, 0.45, 5.6), Vector3.new(0, 0.22, 0), Color3.fromRGB(64, 68, 78), Enum.Material.Slate)
	add("OwnerTrim", Vector3.new(5.9, 0.18, 0.55), Vector3.new(0, 0.48, 2.55), ownerColor, Enum.Material.Neon)
	local level = math.max(1, math.min(3, building.level or 1))
	local t = building.type

local function buildFarm()
	-- Medieval half-timbered farmhouse with a steep thatched roof, wheat
	-- field, split-rail fence, haystack and (L2+) a scarecrow.
	local HX, HZ = -1.15, -0.85
	local STONE = Color3.fromRGB(118, 110, 100)
	local PLST = Color3.fromRGB(228, 214, 184)
	local WD = Color3.fromRGB(82, 56, 36)
	local WD2 = Color3.fromRGB(126, 92, 58)
	local THATCH = Color3.fromRGB(196, 156, 86)
	local THATCH_D = Color3.fromRGB(150, 112, 58)
	local GLOW = Color3.fromRGB(255, 204, 112)
	local STRAW = Color3.fromRGB(224, 188, 100)
	local SOIL = Color3.fromRGB(98, 74, 52)
	local LEAF = Color3.fromRGB(118, 170, 80)
	local GRAIN = Color3.fromRGB(236, 198, 100)
	local STONEL = Color3.fromRGB(176, 168, 152)

	-- farmhouse plinth + cream plaster walls
	add("FarmPlinth", Vector3.new(2.9, 0.5, 2.6), Vector3.new(HX, 0.70, HZ), STONE, Enum.Material.Cobblestone)
	add("FarmWalls", Vector3.new(2.6, 1.3, 2.3), Vector3.new(HX, 1.60, HZ), PLST, Enum.Material.Plaster)
	-- corner timber posts
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			add("FarmPost", Vector3.new(0.22, 1.32, 0.22), Vector3.new(HX + sx * 1.24, 1.60, HZ + sz * 1.09), WD, Enum.Material.Wood)
		end
	end
	-- horizontal timber rails
	for _, sz in ipairs({ -1, 1 }) do
		add("FarmRailTop", Vector3.new(2.72, 0.16, 0.14), Vector3.new(HX, 2.12, HZ + sz * 1.19), WD, Enum.Material.Wood)
		add("FarmRailLow", Vector3.new(2.72, 0.14, 0.14), Vector3.new(HX, 1.06, HZ + sz * 1.19), WD, Enum.Material.Wood)
	end
	for _, sx in ipairs({ -1, 1 }) do
		add("FarmRailSide", Vector3.new(0.14, 0.16, 2.44), Vector3.new(HX + sx * 1.24, 2.12, HZ), WD, Enum.Material.Wood)
	end
	-- door, frame, iron strap + gold knob, stone steps
	add("FarmDoorFrame", Vector3.new(0.82, 1.2, 0.1), Vector3.new(-1.42, 1.55, 0.315), WD, Enum.Material.Wood)
	add("FarmDoor", Vector3.new(0.62, 1.06, 0.12), Vector3.new(-1.42, 1.50, 0.345), WD2, Enum.Material.WoodPlanks)
	add("FarmDoorStrap", Vector3.new(0.62, 0.09, 0.05), Vector3.new(-1.42, 1.72, 0.415), Color3.fromRGB(54, 56, 66), Enum.Material.Metal)
	addBall("FarmDoorKnob", 0.13, Vector3.new(-1.22, 1.46, 0.42), Color3.fromRGB(244, 202, 90), Enum.Material.Metal)
	add("FarmStep", Vector3.new(1.15, 0.26, 0.5), Vector3.new(-1.42, 0.58, 0.62), STONEL, Enum.Material.Concrete)
	add("FarmStepTop", Vector3.new(0.92, 0.16, 0.36), Vector3.new(-1.42, 0.79, 0.47), STONEL, Enum.Material.Concrete)
	-- glowing mullioned windows on the front (+Z) and field side (+X)
	add("FarmWinFrameZ", Vector3.new(0.64, 0.58, 0.06), Vector3.new(-0.55, 1.64, 0.315), WD, Enum.Material.Wood)
	add("FarmWinZ", Vector3.new(0.48, 0.42, 0.08), Vector3.new(-0.55, 1.64, 0.34), GLOW, Enum.Material.Neon)
	add("FarmWinMullZ", Vector3.new(0.06, 0.44, 0.1), Vector3.new(-0.55, 1.64, 0.37), WD, Enum.Material.Wood)
	add("FarmWinFrameX", Vector3.new(0.06, 0.58, 0.64), Vector3.new(0.16, 1.64, HZ), WD, Enum.Material.Wood)
	add("FarmWinX", Vector3.new(0.08, 0.42, 0.48), Vector3.new(0.185, 1.64, HZ), GLOW, Enum.Material.Neon)
	add("FarmWinMullX", Vector3.new(0.1, 0.44, 0.06), Vector3.new(0.21, 1.64, HZ), WD, Enum.Material.Wood)
	-- cobblestone chimney + soft smoke puffs
	add("FarmChimney", Vector3.new(0.42, 2.5, 0.42), Vector3.new(-2.05, 2.75, -1.7), STONE, Enum.Material.Cobblestone)
	add("FarmChimneyCap", Vector3.new(0.56, 0.14, 0.56), Vector3.new(-2.05, 3.98, -1.7), Color3.fromRGB(92, 88, 86), Enum.Material.Slate)
	addBall("FarmSmoke1", 0.36, Vector3.new(-2.05, 4.36, -1.7), Color3.fromRGB(232, 228, 220), Enum.Material.SmoothPlastic, { Transparency = 0.35 })
	addBall("FarmSmoke2", 0.46, Vector3.new(-1.9, 4.78, -1.72), Color3.fromRGB(232, 228, 220), Enum.Material.SmoothPlastic, { Transparency = 0.5 })
	-- steep thatched gable roof (ridge along Z, gable facing front)
	local EAVE = 2.25
	local ROOF_H = 1.35
	local RUN = 1.55
	local LEN = 2.78
	local RIDGE = EAVE + ROOF_H
	addWedge("FarmRoofL", Vector3.new(LEN, ROOF_H, RUN), Vector3.new(HX - RUN / 2, EAVE + ROOF_H / 2, HZ), THATCH, Enum.Material.Sand, 90)
	addWedge("FarmRoofR", Vector3.new(LEN, ROOF_H, RUN), Vector3.new(HX + RUN / 2, EAVE + ROOF_H / 2, HZ), THATCH, Enum.Material.Sand, -90)
	add("FarmRidgeCap", Vector3.new(0.26, 0.2, LEN + 0.04), Vector3.new(HX, RIDGE + 0.05, HZ), THATCH_D, Enum.Material.Wood)
	-- loft hatch + hay tuft on the front gable
	add("FarmLoftDoor", Vector3.new(0.5, 0.44, 0.08), Vector3.new(HX, 2.78, HZ + LEN / 2 + 0.02), WD, Enum.Material.WoodPlanks)
	add("FarmLoftHay", Vector3.new(0.42, 0.18, 0.12), Vector3.new(HX, 2.62, HZ + LEN / 2 + 0.08), STRAW, Enum.Material.Sand)
	-- owner pennant on the ridge
	add("FarmFlagPole", Vector3.new(0.07, 0.9, 0.07), Vector3.new(HX, RIDGE + 0.42, HZ + LEN / 2 - 0.12), WD, Enum.Material.Wood)
	add("FarmFlag", Vector3.new(0.46, 0.3, 0.06), Vector3.new(HX + 0.26, RIDGE + 0.68, HZ + LEN / 2 - 0.12), ownerColor, Enum.Material.SmoothPlastic)
	-- stepping stones from the door toward the yard
	addDisc("FarmPathStone1", 0.52, 0.12, Vector3.new(-1.42, 0.47, 1.04), STONEL, Enum.Material.Concrete)
	addDisc("FarmPathStone2", 0.46, 0.12, Vector3.new(-1.42, 0.47, 1.42), STONEL, Enum.Material.Concrete)

	-- tilled soil plot + golden wheat rows (more rows per level)
	local FX, FZ = 1.50, 1.15
	add("FarmSoil", Vector3.new(2.12, 0.14, 2.68), Vector3.new(FX, 0.515, FZ), SOIL, Enum.Material.Ground)
	local rows = level + 2
	local spacing = 2.0 / rows
	local rowW = math.min(0.34, spacing - 0.14)
	for i = 1, rows do
		local rx = 0.5 + (i - 0.5) * spacing
		add("FarmStems" .. i, Vector3.new(rowW, 0.42, 2.05), Vector3.new(rx, 0.795, FZ), LEAF, Enum.Material.Grass)
		add("FarmWheat" .. i, Vector3.new(rowW * 0.94, 0.42, 2.05), Vector3.new(rx, 1.215, FZ), GRAIN, Enum.Material.Sand)
	end
	-- split-rail fence along the front and right edge of the field
	for _, fx in ipairs({ 0.55, 1.6, 2.66 }) do
		add("FarmFencePost", Vector3.new(0.14, 0.66, 0.14), Vector3.new(fx, 0.77, 2.66), WD2, Enum.Material.Wood)
	end
	for _, fz in ipairs({ -0.15, 1.24 }) do
		add("FarmFencePostR", Vector3.new(0.14, 0.66, 0.14), Vector3.new(2.66, 0.77, fz), WD2, Enum.Material.Wood)
	end
	for _, ry in ipairs({ 0.64, 0.9 }) do
		add("FarmFenceRailF", Vector3.new(2.2, 0.1, 0.09), Vector3.new(1.6, ry, 2.66), WD2, Enum.Material.WoodPlanks)
		add("FarmFenceRailR", Vector3.new(0.09, 0.1, 2.9), Vector3.new(2.66, ry, 1.255), WD2, Enum.Material.WoodPlanks)
	end
	-- haystack in the yard between house and field
	local HAY_X, HAY_Z = -0.35, 1.3
	addCyl("HayBase", 1.0, 0.62, Vector3.new(HAY_X, 0.755, HAY_Z), STRAW, Enum.Material.Sand)
	addCyl("HayMid", 0.82, 0.5, Vector3.new(HAY_X, 1.2, HAY_Z), STRAW, Enum.Material.Sand)
	addBall("HayTop", 0.54, Vector3.new(HAY_X, 1.52, HAY_Z), Color3.fromRGB(232, 196, 108), Enum.Material.Sand)
	if level >= 2 then
		-- scarecrow standing at the front of the field
		add("ScarePole", Vector3.new(0.1, 1.55, 0.1), Vector3.new(2.2, 1.32, 2.36), WD, Enum.Material.Wood)
		add("ScareArms", Vector3.new(0.9, 0.1, 0.1), Vector3.new(2.2, 1.62, 2.36), WD, Enum.Material.Wood)
		add("ScareTorso", Vector3.new(0.46, 0.56, 0.22), Vector3.new(2.2, 1.62, 2.36), Color3.fromRGB(150, 76, 62), Enum.Material.Fabric)
		addBall("ScareHandL", 0.2, Vector3.new(1.77, 1.62, 2.36), STRAW, Enum.Material.Sand)
		addBall("ScareHandR", 0.2, Vector3.new(2.63, 1.62, 2.36), STRAW, Enum.Material.Sand)
		addBall("ScareHead", 0.34, Vector3.new(2.2, 2.1, 2.36), Color3.fromRGB(228, 204, 144), Enum.Material.Fabric)
		addCyl("ScareHatBrim", 0.58, 0.07, Vector3.new(2.2, 2.27, 2.36), WD, Enum.Material.WoodPlanks)
		addCyl("ScareHatTop", 0.32, 0.22, Vector3.new(2.2, 2.4, 2.36), WD, Enum.Material.WoodPlanks)
		-- hay bale beside the stack
		add("HayBale1", Vector3.new(0.56, 0.42, 0.42), Vector3.new(-0.32, 0.655, 2.15), STRAW, Enum.Material.Sand, 12)
	end
	if level >= 3 then
		add("HayBale2", Vector3.new(0.5, 0.37, 0.4), Vector3.new(-0.32, 1.055, 2.15), Color3.fromRGB(214, 178, 92), Enum.Material.Sand, -8)
		-- second smaller haystack at the back-right corner
		addCyl("HayBase2", 0.82, 0.5, Vector3.new(2.05, 0.695, -1.85), STRAW, Enum.Material.Sand)
		addCyl("HayMid2", 0.64, 0.42, Vector3.new(2.05, 1.08, -1.85), STRAW, Enum.Material.Sand)
		addBall("HayTop2", 0.42, Vector3.new(2.05, 1.34, -1.85), Color3.fromRGB(232, 196, 108), Enum.Material.Sand)
	end
end

local function buildWorkshop()
	-- Medieval stone-and-timber smithy: gabled hall with cream gable,
	-- open forge yard (hearth, tall chimney, anvil, quench barrel),
	-- firewood stack, porch banner; L2 grindstone; L3 weapon rack.
	local STONE = Color3.fromRGB(112, 106, 98)
	local STONE_L = Color3.fromRGB(150, 142, 128)
	local STONE_D = Color3.fromRGB(84, 80, 76)
	local PLST = Color3.fromRGB(224, 208, 180)
	local WD = Color3.fromRGB(70, 48, 32)
	local WD2 = Color3.fromRGB(124, 88, 54)
	local SHINGLE = Color3.fromRGB(128, 92, 60)
	local SHINGLE_D = Color3.fromRGB(78, 58, 44)
	local GLOW = Color3.fromRGB(255, 190, 98)
	local FIRE = Color3.fromRGB(255, 104, 34)
	local FIRE_HOT = Color3.fromRGB(255, 166, 56)
	local METAL = Color3.fromRGB(74, 78, 90)
	local STEEL = Color3.fromRGB(176, 182, 190)
	local GOLD = Color3.fromRGB(244, 202, 90)
	local LOG = Color3.fromRGB(132, 96, 60)
	local LOGEND = Color3.fromRGB(208, 170, 112)
	local WATER = Color3.fromRGB(86, 150, 200)

	local HX, HZ = -0.85, -0.85
	local EAVE, ROOF_H, RUN, LEN = 2.60, 1.40, 1.72, 2.82
	local RIDGE = EAVE + ROOF_H
	local FRONT = HZ + 1.15

	-- main hall: cobblestone lower storey + plastered timber upper
	add("WsBaseTrim", Vector3.new(3.1, 0.3, 2.5), Vector3.new(HX, 0.595, HZ), STONE_D, Enum.Material.Slate)
	add("WsLower", Vector3.new(2.9, 1.35, 2.3), Vector3.new(HX, 1.12, HZ), STONE, Enum.Material.Cobblestone)
	add("WsUpper", Vector3.new(2.9, 0.8, 2.3), Vector3.new(HX, 2.195, HZ), PLST, Enum.Material.Plaster)
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			add("WsPost", Vector3.new(0.24, 2.2, 0.24), Vector3.new(HX + sx * 1.42, 1.545, HZ + sz * 1.12), WD, Enum.Material.Wood)
		end
	end
	for _, sz in ipairs({ -1, 1 }) do
		add("WsMidRailZ", Vector3.new(3.05, 0.16, 0.16), Vector3.new(HX, 1.80, HZ + sz * 1.16), WD, Enum.Material.Wood)
	end
	for _, sx in ipairs({ -1, 1 }) do
		add("WsMidRailX", Vector3.new(0.16, 0.16, 2.5), Vector3.new(HX + sx * 1.42, 1.80, HZ), WD, Enum.Material.Wood)
	end
	add("WsStudF1", Vector3.new(0.14, 0.8, 0.12), Vector3.new(-1.55, 2.195, FRONT + 0.02), WD, Enum.Material.Wood)
	add("WsStudF2", Vector3.new(0.14, 0.8, 0.12), Vector3.new(0.35, 2.195, FRONT + 0.02), WD, Enum.Material.Wood)

	-- stone-framed double door with iron straps + gold ring pulls
	add("WsDoorJambL", Vector3.new(0.2, 1.85, 0.14), Vector3.new(-1.68, 1.37, FRONT + 0.05), STONE_L, Enum.Material.Concrete)
	add("WsDoorJambR", Vector3.new(0.2, 1.85, 0.14), Vector3.new(-0.62, 1.37, FRONT + 0.05), STONE_L, Enum.Material.Concrete)
	add("WsDoorLintel", Vector3.new(1.42, 0.24, 0.2), Vector3.new(-1.15, 2.35, FRONT + 0.07), STONE_L, Enum.Material.Concrete)
	add("WsDoor", Vector3.new(0.95, 1.78, 0.12), Vector3.new(-1.15, 1.335, FRONT + 0.07), WD2, Enum.Material.WoodPlanks)
	add("WsDoorStrapLo", Vector3.new(0.95, 0.1, 0.05), Vector3.new(-1.15, 0.88, FRONT + 0.14), METAL, Enum.Material.Metal)
	add("WsDoorStrapHi", Vector3.new(0.95, 0.1, 0.05), Vector3.new(-1.15, 1.55, FRONT + 0.14), METAL, Enum.Material.Metal)
	add("WsDoorSeam", Vector3.new(0.04, 1.78, 0.04), Vector3.new(-1.15, 1.335, FRONT + 0.14), WD, Enum.Material.Wood)
	addBall("WsDoorRingL", 0.13, Vector3.new(-1.36, 1.28, FRONT + 0.17), GOLD, Enum.Material.Metal)
	addBall("WsDoorRingR", 0.13, Vector3.new(-0.94, 1.28, FRONT + 0.17), GOLD, Enum.Material.Metal)

	-- glowing mullioned upper window
	add("WsWinFrame", Vector3.new(0.70, 0.60, 0.07), Vector3.new(0.0, 2.12, FRONT + 0.035), WD, Enum.Material.Wood)
	add("WsWinGlow", Vector3.new(0.56, 0.46, 0.06), Vector3.new(0.0, 2.12, FRONT + 0.075), GLOW, Enum.Material.Neon)
	add("WsWinMullV", Vector3.new(0.06, 0.48, 0.04), Vector3.new(0.0, 2.12, FRONT + 0.11), WD, Enum.Material.Wood)
	add("WsWinMullH", Vector3.new(0.58, 0.06, 0.04), Vector3.new(0.0, 2.12, FRONT + 0.11), WD, Enum.Material.Wood)

	-- steep wooden-shingle gable roof, ridge along Z
	addWedge("WsRoofL", Vector3.new(LEN, ROOF_H, RUN), Vector3.new(HX - RUN / 2, EAVE + ROOF_H / 2, HZ), SHINGLE, Enum.Material.WoodPlanks, 90)
	addWedge("WsRoofR", Vector3.new(LEN, ROOF_H, RUN), Vector3.new(HX + RUN / 2, EAVE + ROOF_H / 2, HZ), SHINGLE, Enum.Material.WoodPlanks, -90)
	add("WsRidgeCap", Vector3.new(0.28, 0.18, LEN + 0.04), Vector3.new(HX, RIDGE + 0.06, HZ), SHINGLE_D, Enum.Material.Wood)
	local GZ = HZ + LEN / 2 + 0.04
	addWedge("WsGableL", Vector3.new(0.08, ROOF_H, RUN), Vector3.new(HX - RUN / 2, EAVE + ROOF_H / 2, GZ), PLST, Enum.Material.Plaster, 90)
	addWedge("WsGableR", Vector3.new(0.08, ROOF_H, RUN), Vector3.new(HX + RUN / 2, EAVE + ROOF_H / 2, GZ), PLST, Enum.Material.Plaster, -90)
	add("WsGableBeam", Vector3.new(1.8, 0.12, 0.08), Vector3.new(HX, 2.67, GZ + 0.05), WD, Enum.Material.Wood)
	add("WsGableFrame", Vector3.new(0.12, 0.84, 0.84), Vector3.new(HX, 3.13, GZ + 0.07), WD, Enum.Material.Wood, 90, { Shape = Enum.PartType.Cylinder })
	add("WsGableGlow", Vector3.new(0.08, 0.58, 0.58), Vector3.new(HX, 3.13, GZ + 0.12), GLOW, Enum.Material.Neon, 90, { Shape = Enum.PartType.Cylinder })
	addBall("WsFinial", 0.22, Vector3.new(HX, RIDGE + 0.2, HZ + LEN / 2 - 0.02), GOLD, Enum.Material.Metal)

	-- Narrow lean-to porch tucked under the hall roof's right eave. Keeping
	-- it narrow leaves the forge hearth and anvil out in the open, visible
	-- from the top-down strategy camera (a wide roof hid them completely).
	addWedge("WsForgeRoof", Vector3.new(3.05, 0.36, 0.95), Vector3.new(1.175, 2.56, -0.85), SHINGLE, Enum.Material.WoodPlanks, -90)
	add("WsForgeFascia", Vector3.new(0.12, 0.16, 3.1), Vector3.new(1.64, 2.35, -0.85), WD, Enum.Material.Wood)
	for _, pz in ipairs({ -2.3, 0.6 }) do
		add("WsForgePost", Vector3.new(0.16, 1.82, 0.16), Vector3.new(1.56, 1.355, pz), WD, Enum.Material.Wood)
	end
	-- workbench with hammer and ingot under the porch
	add("WsBenchTop", Vector3.new(0.62, 0.1, 1.7), Vector3.new(1.12, 1.22, -1.2), WD2, Enum.Material.WoodPlanks)
	for _, lx in ipairs({ 0.9, 1.34 }) do
		for _, lz in ipairs({ -1.95, -0.45 }) do
			add("WsBenchLeg", Vector3.new(0.1, 0.725, 0.1), Vector3.new(lx, 0.8075, lz), WD, Enum.Material.Wood)
		end
	end
	add("WsBenchHammerHandle", Vector3.new(0.06, 0.06, 0.46), Vector3.new(1.12, 1.3, -1.55), WD, Enum.Material.Wood)
	add("WsBenchHammerHead", Vector3.new(0.18, 0.12, 0.12), Vector3.new(1.12, 1.31, -1.79), METAL, Enum.Material.Metal)
	add("WsBenchIngot", Vector3.new(0.3, 0.08, 0.16), Vector3.new(1.12, 1.31, -0.72), STEEL, Enum.Material.Metal)
	-- owner-colored guild banner with gold hammer emblem on the porch front
	add("WsBannerRod", Vector3.new(0.62, 0.08, 0.08), Vector3.new(1.17, 2.42, 0.68), WD, Enum.Material.Wood)
	add("WsBanner", Vector3.new(0.54, 0.72, 0.06), Vector3.new(1.17, 2.03, 0.68), ownerColor, Enum.Material.Fabric)
	add("WsBannerGlyphH", Vector3.new(0.08, 0.3, 0.04), Vector3.new(1.17, 1.95, 0.73), GOLD, Enum.Material.Metal)
	add("WsBannerGlyphTop", Vector3.new(0.32, 0.1, 0.04), Vector3.new(1.17, 2.12, 0.73), GOLD, Enum.Material.Metal)

	-- stone forge hearth, glowing embers/coals, forge light
	local FX, FZ = 2.02, -0.55
	add("WsHearth", Vector3.new(1.2, 0.88, 1.12), Vector3.new(FX, 0.885, FZ), Color3.fromRGB(102, 96, 90), Enum.Material.Cobblestone)
	add("WsEmbers", Vector3.new(0.8, 0.14, 0.7), Vector3.new(FX, 1.36, FZ), FIRE, Enum.Material.Neon)
	addBall("WsCoal1", 0.24, Vector3.new(FX - 0.2, 1.48, FZ - 0.1), FIRE_HOT, Enum.Material.Neon)
	addBall("WsCoal2", 0.19, Vector3.new(FX + 0.2, 1.47, FZ + 0.1), FIRE_HOT, Enum.Material.Neon)
	addBall("WsCoal3", 0.15, Vector3.new(FX, 1.56, FZ - 0.22), FIRE, Enum.Material.Neon)
	local embers = model:FindFirstChild("WsEmbers")
	if embers then
		local light = Instance.new("PointLight")
		light.Name = "ForgeGlow"
		light.Color = Color3.fromRGB(255, 148, 70)
		light.Brightness = 1.1
		light.Range = 7
		light.Shadows = false
		light.Parent = embers
	end

	-- tall freestanding chimney rising behind the hearth + smoke puffs
	local CZ = -1.22
	add("WsChimney", Vector3.new(0.58, 3.88, 0.58), Vector3.new(FX, 2.385, CZ), Color3.fromRGB(116, 108, 100), Enum.Material.Cobblestone)
	add("WsChimneyCap", Vector3.new(0.74, 0.14, 0.74), Vector3.new(FX, 4.395, CZ), STONE_D, Enum.Material.Slate)
	add("WsChimneyFlue", Vector3.new(0.44, 0.26, 0.44), Vector3.new(FX, 4.595, CZ), Color3.fromRGB(108, 100, 92), Enum.Material.Cobblestone)
	add("WsChimneyCap2", Vector3.new(0.6, 0.1, 0.6), Vector3.new(FX, 4.775, CZ), STONE_D, Enum.Material.Slate)
	addBall("WsSmoke1", 0.36, Vector3.new(FX + 0.05, 5.12, CZ), Color3.fromRGB(226, 220, 212), Enum.Material.SmoothPlastic, { Transparency = 0.4 })
	addBall("WsSmoke2", 0.46, Vector3.new(FX + 0.2, 5.48, CZ - 0.04), Color3.fromRGB(226, 220, 212), Enum.Material.SmoothPlastic, { Transparency = 0.55 })

	-- iron anvil on a stone block out in the open yard (horn toward +Z)
	local AX, AZ = 1.7, 1.0
	add("WsAnvilBase", Vector3.new(0.6, 0.58, 0.6), Vector3.new(AX, 0.735, AZ), Color3.fromRGB(126, 120, 112), Enum.Material.Cobblestone)
	add("WsAnvilFoot", Vector3.new(0.46, 0.1, 0.36), Vector3.new(AX, 1.075, AZ), METAL, Enum.Material.Metal)
	add("WsAnvilBody", Vector3.new(0.86, 0.24, 0.36), Vector3.new(AX, 1.245, AZ), METAL, Enum.Material.Metal)
	add("WsAnvilHorn", Vector3.new(0.42, 0.2, 0.2), Vector3.new(AX, 1.24, AZ + 0.38), METAL, Enum.Material.Metal, 90, { Shape = Enum.PartType.Cylinder })
	add("WsHammerHandle", Vector3.new(0.62, 0.07, 0.07), Vector3.new(AX - 0.02, 1.40, AZ - 0.02), WD2, Enum.Material.Wood)
	add("WsHammerHead", Vector3.new(0.18, 0.17, 0.24), Vector3.new(AX - 0.36, 1.41, AZ - 0.02), METAL, Enum.Material.Metal)

	-- quench barrel with water + iron hoops
	local BX, BZ = 2.2, 1.85
	addCyl("WsBarrel", 0.74, 0.78, Vector3.new(BX, 0.835, BZ), Color3.fromRGB(104, 70, 44), Enum.Material.WoodPlanks)
	addCyl("WsBarrelHoopLo", 0.78, 0.08, Vector3.new(BX, 0.60, BZ), METAL, Enum.Material.Metal)
	addCyl("WsBarrelHoopHi", 0.78, 0.08, Vector3.new(BX, 1.05, BZ), METAL, Enum.Material.Metal)
	addCyl("WsBarrelWater", 0.62, 0.05, Vector3.new(BX, 1.22, BZ), WATER, Enum.Material.SmoothPlastic)

	-- firewood pile (logs along X, cut ends facing the camera)
	local FWX = -2.05
	local function addLog(i, ly, lz)
		add("WsLog" .. i, Vector3.new(1.0, 0.28, 0.28), Vector3.new(FWX, ly, lz), LOG, Enum.Material.Wood, 0, { Shape = Enum.PartType.Cylinder })
		add("WsLogEnd" .. i, Vector3.new(0.05, 0.23, 0.23), Vector3.new(FWX + 0.52, ly, lz), LOGEND, Enum.Material.WoodPlanks, 0, { Shape = Enum.PartType.Cylinder })
	end
	addLog(1, 0.585, 0.82); addLog(2, 0.585, 1.14); addLog(3, 0.585, 1.46)
	addLog(4, 0.827, 0.98); addLog(5, 0.827, 1.30)
	addLog(6, 1.069, 1.14)

	-- stepping stones from the doorway
	addCyl("WsStone1", 0.56, 0.12, Vector3.new(-1.15, 0.475, 1.05), STONE_L, Enum.Material.Concrete)
	addCyl("WsStone2", 0.5, 0.12, Vector3.new(-1.15, 0.475, 1.5), STONE_L, Enum.Material.Concrete)

	if level >= 2 then
		-- grindstone on a timber trestle
		local GX, GZ = 0.15, 1.65
		add("WsGrindSupportL", Vector3.new(0.14, 0.62, 0.52), Vector3.new(GX - 0.37, 0.755, GZ), WD2, Enum.Material.Wood)
		add("WsGrindSupportR", Vector3.new(0.14, 0.62, 0.52), Vector3.new(GX + 0.37, 0.755, GZ), WD2, Enum.Material.Wood)
		add("WsGrindAxle", Vector3.new(0.9, 0.08, 0.08), Vector3.new(GX, 0.98, GZ), WD, Enum.Material.Wood)
		add("WsGrindWheel", Vector3.new(0.16, 0.58, 0.58), Vector3.new(GX, 0.98, GZ), Color3.fromRGB(170, 166, 158), Enum.Material.Concrete, 0, { Shape = Enum.PartType.Cylinder })
		add("WsGrindTrough", Vector3.new(0.94, 0.14, 0.3), Vector3.new(GX, 0.515, GZ + 0.02), WD2, Enum.Material.Wood)
	end

	if level >= 3 then
		-- weapon rack with two swords and an owner-colored round shield
		local RX, RZ = 1.05, 2.1
		add("WsRackPostL", Vector3.new(0.13, 1.25, 0.13), Vector3.new(RX - 0.42, 1.07, RZ), WD, Enum.Material.Wood)
		add("WsRackPostR", Vector3.new(0.13, 1.25, 0.13), Vector3.new(RX + 0.42, 1.07, RZ), WD, Enum.Material.Wood)
		add("WsRackBarLo", Vector3.new(0.97, 0.1, 0.1), Vector3.new(RX, 0.95, RZ), WD2, Enum.Material.WoodPlanks)
		add("WsRackBarHi", Vector3.new(0.97, 0.1, 0.1), Vector3.new(RX, 1.58, RZ), WD2, Enum.Material.WoodPlanks)
		for _, sx in ipairs({ -0.26, 0.26 }) do
			local bx = RX + sx
			add("WsSwordBlade", Vector3.new(0.09, 1.04, 0.05), Vector3.new(bx, 1.0, RZ + 0.08), STEEL, Enum.Material.Metal)
			add("WsSwordGuard", Vector3.new(0.3, 0.08, 0.09), Vector3.new(bx, 1.55, RZ + 0.08), GOLD, Enum.Material.Metal)
			add("WsSwordGrip", Vector3.new(0.07, 0.2, 0.07), Vector3.new(bx, 1.68, RZ + 0.08), WD, Enum.Material.Wood)
			addBall("WsSwordPommel", 0.14, Vector3.new(bx, 1.81, RZ + 0.08), GOLD, Enum.Material.Metal)
		end
		add("WsRackShield", Vector3.new(0.1, 0.52, 0.52), Vector3.new(RX, 1.28, RZ + 0.15), ownerColor, Enum.Material.SmoothPlastic, 90, { Shape = Enum.PartType.Cylinder })
		addBall("WsRackBoss", 0.16, Vector3.new(RX, 1.28, RZ + 0.21), GOLD, Enum.Material.Metal)
	end
end

local function buildMarket()
	local mW,mV,mS,mF,mN,mM,mC,mB,mX,mD = Enum.Material.Wood,Enum.Material.WoodPlanks,Enum.Material.Slate,Enum.Material.Fabric,Enum.Material.Neon,Enum.Material.Metal,Enum.Material.Concrete,Enum.Material.Cobblestone,Enum.Material.SmoothPlastic,Enum.Material.Sand
	local st,sl,sd,wd,wd2,wd3,cr,gl,gd,ir,br,ap,cb,pk,ch,jc = Color3.fromRGB(124,116,106),Color3.fromRGB(170,160,144),Color3.fromRGB(104,98,90),Color3.fromRGB(74,50,34),Color3.fromRGB(132,94,58),Color3.fromRGB(174,132,86),Color3.fromRGB(240,228,202),Color3.fromRGB(255,196,108),Color3.fromRGB(244,202,90),Color3.fromRGB(58,62,72),Color3.fromRGB(206,152,82),Color3.fromRGB(204,58,48),Color3.fromRGB(118,164,76),Color3.fromRGB(232,132,48),Color3.fromRGB(244,210,108),Color3.fromRGB(154,94,62)
	local L = 0.08
	local Rc = 1.68
	local function S(a,x,z,y)
		local t = math.rad(a)
		local rr = Rc + z
		return Vector3.new(math.cos(t)*rr + math.sin(t)*x, y + L, math.sin(t)*rr - math.cos(t)*x)
	end
	addCyl("MkPlaza",5.12,0.08,Vector3.new(0,0.485,0),sl,mB)
	addCyl("MkStep1",1.04,0.14,Vector3.new(0,0.595,0),st,mB)
	addCyl("MkStep2",0.80,0.14,Vector3.new(0,0.735,0),sl,mB)
	addCyl("MkStep3",0.56,0.14,Vector3.new(0,0.875,0),sd,mC)
	addCyl("MkShaft",0.26,1.35,Vector3.new(0,1.62,0),sl,mC)
	addCyl("MkCollar",0.40,0.10,Vector3.new(0,1.02,0),sd,mC)
	addCyl("MkCrossCap",0.40,0.12,Vector3.new(0,2.30,0),st,mB)
	local orb = addBall("MkOrb",0.28,Vector3.new(0,2.46,0),gd,mM)
	add("MkCrossV",Vector3.new(0.075,0.48,0.075),Vector3.new(0,2.82,0),gd,mM)
	add("MkCrossH",Vector3.new(0.42,0.075,0.075),Vector3.new(0,2.88,0),gd,mM)
	local cl = Instance.new("PointLight")
	cl.Color = gl; cl.Brightness = 0.9; cl.Range = 9; cl.Parent = orb
	local N = level + 3
	local start = 45 - 180/N
	local astep = 360/N
	local fc = {gd,Color3.fromRGB(92,164,96),Color3.fromRGB(190,72,58),Color3.fromRGB(110,160,210),cr,ownerColor}
	for i=1,N do
		local a = start + (i-1)*astep
		local yw = 90 - a
		local function W(x,z,y)
			return S(a,x,z,y)
		end
		add("MkTop"..i,Vector3.new(1.26,0.10,0.66),W(0,0,1.10),wd3,mV,yw)
		add("MkLegL"..i,Vector3.new(0.11,0.60,0.56),W(-0.50,0,0.745),wd,mW,yw)
		add("MkLegR"..i,Vector3.new(0.11,0.60,0.56),W(0.50,0,0.745),wd,mW,yw)
		add("MkSkirt"..i,Vector3.new(1.18,0.42,0.05),W(0,0.365,0.83),cr,mF,yw)
		add("MkRunner"..i,Vector3.new(0.20,0.43,0.05),W(0,0.395,0.83),ownerColor,mF,yw)
		add("MkCoin"..i,Vector3.new(0.04,0.17,0.17),W(0,0.43,0.86),gd,mM,yw+90,{Shape=Enum.PartType.Cylinder})
		for _,px in ipairs({-0.60,0.60}) do
			local side = px < 0 and "L" or "R"
			add("MkPB"..i..side,Vector3.new(0.10,1.855,0.10),W(px,-0.42,1.3725),wd,mW,yw)
			add("MkPF"..i..side,Vector3.new(0.10,1.60,0.10),W(px,0.38,1.245),wd,mW,yw)
		end
		add("MkRod"..i,Vector3.new(1.46,0.06,0.06),W(0,0.58,1.99),wd,mW,yw)
		local sw = 1.38/5
		for j=1,5 do
			addWedge("MkAwn"..i.."_"..j,Vector3.new(sw,0.30,1.00),W(-0.69+(j-0.5)*sw,0.07,2.16),(j%2==1) and ownerColor or cr,mF,yw+180)
		end
		add("MkLCh"..i,Vector3.new(0.035,0.15,0.035),W(0.40,0.58,1.89),ir,mM,yw)
		add("MkLTop"..i,Vector3.new(0.17,0.05,0.17),W(0.40,0.58,1.79),ir,mM,yw)
		add("MkLGlow"..i,Vector3.new(0.13,0.22,0.13),W(0.40,0.58,1.66),gl,mN,yw)
		add("MkLBot"..i,Vector3.new(0.17,0.05,0.17),W(0.40,0.58,1.53),ir,mM,yw)
		local th = ((i-1)%4)+1
		if th == 1 then
			add("MkCrate"..i,Vector3.new(0.46,0.14,0.34),W(-0.27,-0.01,1.22),wd2,mV,yw)
			for j,p in ipairs({{-0.11,-0.06},{-0.11,0.06},{0.11,-0.06},{0.11,0.06}}) do
				addBall("MkApple"..i.."_"..j,0.15,W(-0.27+p[1],-0.01+p[2],1.31),ap,mX)
			end
			addBall("MkBreadA"..i,0.20,W(0.18,-0.06,1.25),br,mD)
			addBall("MkBreadB"..i,0.18,W(0.38,-0.03,1.24),br,mD)
			addBall("MkBreadC"..i,0.18,W(0.26,0.11,1.24),br,mD)
		elseif th == 2 then
			addCyl("MkCheeseA"..i,0.36,0.18,W(-0.24,-0.04,1.24),ch,mX)
			addCyl("MkCheeseB"..i,0.26,0.14,W(-0.24,-0.04,1.40),ch,mX)
			add("MkCheeseCut"..i,Vector3.new(0.20,0.12,0.16),W(-0.03,0.11,1.21),ch,mX,yw+15)
			addBall("MkCabA"..i,0.20,W(0.22,-0.07,1.25),cb,mX)
			addBall("MkCabB"..i,0.20,W(0.42,-0.03,1.25),cb,mX)
			addBall("MkCabC"..i,0.20,W(0.28,0.11,1.25),cb,mX)
		elseif th == 3 then
			addCyl("MkBasket"..i,0.40,0.10,W(-0.26,0,1.20),jc,mV)
			addBall("MkBreadA"..i,0.18,W(-0.37,-0.04,1.30),br,mD)
			addBall("MkBreadB"..i,0.18,W(-0.17,-0.05,1.30),br,mD)
			addBall("MkBreadC"..i,0.18,W(-0.27,0.10,1.30),br,mD)
			addBall("MkPumpA"..i,0.28,W(0.25,-0.03,1.29),pk,mX)
			addBall("MkPumpB"..i,0.22,W(0.47,0.02,1.26),pk,mX)
			addCyl("MkStemA"..i,0.05,0.07,W(0.25,-0.03,1.46),cb,mX)
			addCyl("MkStemB"..i,0.05,0.06,W(0.47,0.02,1.40),cb,mX)
		else
			add("MkCrate"..i,Vector3.new(0.46,0.14,0.34),W(-0.27,-0.01,1.22),wd2,mV,yw)
			addBall("MkCabA"..i,0.18,W(-0.38,-0.07,1.285),cb,mX)
			addBall("MkCabB"..i,0.18,W(-0.16,-0.07,1.285),cb,mX)
			addBall("MkCabC"..i,0.18,W(-0.27,0.07,1.285),cb,mX)
			addBall("MkBreadA"..i,0.20,W(0.18,-0.06,1.25),br,mD)
			addBall("MkBreadB"..i,0.18,W(0.38,-0.03,1.24),br,mD)
			addBall("MkBreadC"..i,0.18,W(0.26,0.11,1.24),br,mD)
		end
		if level >= 3 then
			for j=0,1 do
				add("MkBan"..i.."_"..j,Vector3.new(0.16,0.20,0.035),W(-0.42+j*0.34,0.58,1.86),fc[((i-1)*2+j)%#fc+1],mF,yw)
			end
		end
	end
	if level >= 3 then
		addCyl("MkPoleUp",0.065,0.90,Vector3.new(0,3.50,0),wd,mW)
		addBall("MkPoleBall",0.16,Vector3.new(0,4.03,0),gd,mM)
		add("MkFlag",Vector3.new(0.62,0.30,0.05),Vector3.new(0.226,3.68,-0.226),ownerColor,mF,45)
		add("MkFlagEmb",Vector3.new(0.04,0.15,0.15),Vector3.new(0.247,3.68,-0.205),gd,mM,135,{Shape=Enum.PartType.Cylinder})
	end
end

local function buildBarracks()
	-- Medieval stone-and-timber guardhouse with a training yard
	-- (L2 archery butt, L3 armored knight stand + rooftop pennant).
	local E = Enum.Material
	local w,v,b,c,p,s,m,n,f,x,d,k = E.Wood,E.WoodPlanks,E.Brick,E.Cobblestone,E.Plaster,E.Slate,E.Metal,E.Neon,E.Fabric,E.SmoothPlastic,E.Sand,E.Concrete
	local ST,SL,PL,WD,W2,W3,SLT,IR,STL,GD,GL,SK,CR,CM,DK = Color3.fromRGB(132,122,110),Color3.fromRGB(168,158,142),Color3.fromRGB(230,216,190),Color3.fromRGB(66,46,32),Color3.fromRGB(122,86,52),Color3.fromRGB(154,118,76),Color3.fromRGB(62,72,92),Color3.fromRGB(58,62,72),Color3.fromRGB(176,184,196),Color3.fromRGB(244,202,90),Color3.fromRGB(255,196,108),Color3.fromRGB(200,172,120),Color3.fromRGB(194,74,58),Color3.fromRGB(240,228,202),Color3.fromRGB(26,28,36)
	local OC = ownerColor
	local function A(n,a,b,d1,X,Y,Z,C,M,y) return add("Bk"..n,Vector3.new(a,b,d1),Vector3.new(X,Y,Z),C,M,y) end
	local function Y(n,q,h,X,Y,Z,C,M) addCyl("Bk"..n,q,h,Vector3.new(X,Y,Z),C,M) end
	local function O(n,q,X,Y,Z,C,M) addBall("Bk"..n,q,Vector3.new(X,Y,Z),C,M) end
	local function V(n,a,b,d1,X,Y,Z,C,M,y) addWedge("Bk"..n,Vector3.new(a,b,d1),Vector3.new(X,Y,Z),C,M,y) end
	local function Q(n,t,q,X,Y,Z,C,M) add("Bk"..n,Vector3.new(t,q,q),Vector3.new(X,Y,Z),C,M,90,{Shape=Enum.PartType.Cylinder}) end
	local function R(n,t,q,X,Y,Z,C,M) add("Bk"..n,Vector3.new(t,q,q),Vector3.new(X,Y,Z),C,M,0,{Shape=Enum.PartType.Cylinder}) end
	local HX,HZ,HW,HD = -.82,-.96,2.64,2.34
	local EAVE,RH,RUN,LEN = 2.855,1.16,1.5,2.68
	local RIDGE = EAVE+RH
	local FZ,UZ,GZ = HZ+HD/2,HZ+(HD-.06)/2,HZ+LEN/2+.04
	-- plinth, brick lower storey, quoins, timber beam, plastered upper storey
	A("Pl",2.82,.3,2.52,HX,.595,HZ,ST,c)
	A("Lo",HW,1.35,HD,HX,1.42,HZ,ST,b)
	for sx=-1,1,2 do for sz=-1,1,2 do
		A("Q",.24,1.35,.24,HX+sx*1.29,1.42,HZ+sz*1.14,SL,k)
	end end
	A("Bm",HW+.14,.12,HD+.14,HX,2.155,HZ,WD,w)
	A("Up",HW-.06,.64,HD-.06,HX,2.535,HZ,PL,p)
	for _,sx in ipairs({-1.22,-.56,.56,1.22}) do A("StF",.13,.64,.09,HX+sx,2.535,UZ+.045,WD,w) end
	for _,sz in ipairs({-.75,.75}) do A("StR",.09,.64,.13,HX+1.335,2.535,HZ+sz,WD,w) end
	A("PlF",2.74,.1,.12,HX,2.82,UZ+.06,WD,w)
	-- facade: owner shield flanked by owner banners
	Q("ShRm",.1,.58,HX,2.5,UZ+.06,W3,w)
	Q("ShFc",.06,.46,HX,2.5,UZ+.1,OC,x)
	O("ShBs",.17,HX,2.5,UZ+.14,GD,m)
	for sx=-1,1,2 do
		local bx = HX+sx*.89
		A("BnRd",.44,.06,.06,bx,2.7,UZ+.07,WD,w)
		A("Bn",.34,.42,.045,bx,2.44,UZ+.07,OC,f)
		A("BnHm",.34,.07,.05,bx,2.265,UZ+.075,GD,m)
		Q("BnEm",.035,.14,bx,2.45,UZ+.1,GD,m)
	end
	-- stone-framed plank door, iron straps, gold pulls, steps, arrow slits
	A("DmL",.18,1.16,.14,HX-.54,1.325,.26,SL,k)
	A("DmR",.18,1.16,.14,HX+.54,1.325,.26,SL,k)
	A("DmLt",1.36,.2,.17,HX,2.005,.26,SL,k)
	A("Door",.9,1.16,.1,HX,1.325,.255,W2,v)
	for _,sy in ipairs({1,1.64}) do A("DmSt",.9,.09,.045,HX,sy,.325,IR,m) end
	for sx=-.12,.12,.24 do O("DmPl",.12,HX+sx,1.32,.345,GD,m) end
	A("Stp1",1.44,.22,.34,HX,.555,.455,SL,k)
	A("Stp2",1.76,.14,.3,HX,.515,.775,SL,k)
	for sx=-.94,.94,1.88 do
		A("SlF",.2,.6,.08,HX+sx,1.62,FZ+.03,SL,k)
		A("Sl",.075,.48,.05,HX+sx,1.62,FZ+.075,DK,s)
	end
	-- glowing mullioned window on the yard-facing side wall
	A("WnF",.08,.64,.74,.53,1.55,-.8,WD,w)
	A("WnG",.06,.5,.6,.57,1.55,-.8,GL,n)
	A("WnV",.045,.5,.06,.605,1.55,-.8,WD,w)
	A("WnH",.045,.06,.6,.605,1.55,-.8,WD,w)
	-- slate gable roof, owner ridge cap, gold finial, round gable window
	V("RfL",LEN,RH,RUN,HX-RUN/2,EAVE+RH/2,HZ,SLT,s,90)
	V("RfR",LEN,RH,RUN,HX+RUN/2,EAVE+RH/2,HZ,SLT,s,-90)
	V("GbL",.08,RH,RUN,HX-RUN/2,EAVE+RH/2,GZ,PL,p,90)
	V("GbR",.08,RH,RUN,HX+RUN/2,EAVE+RH/2,GZ,PL,p,-90)
	A("RdC",.28,.16,LEN+.06,HX,RIDGE+.055,HZ,OC,s)
	O("Fin",.2,HX,RIDGE+.19,HZ+LEN/2-.05,GD,m)
	local WY = EAVE+.485
	A("GbBm",1.84,.11,.1,HX,EAVE+.085,GZ+.06,WD,w)
	Q("GbWf",.1,.76,HX,WY,GZ+.08,WD,w)
	Q("GbWg",.06,.56,HX,WY,GZ+.135,GL,n)
	A("GbWv",.045,.54,.055,HX,WY,GZ+.18,WD,w)
	A("GbWh",.54,.055,.045,HX,WY,GZ+.18,WD,w)
	-- yard: stepping stones, flagpole
	Y("Stn1",.64,.1,HX+.02,.495,1.22,SL,k)
	Y("Stn2",.52,.1,HX+.22,.485,1.66,SL,k)
	local PX,PZ = -2.36,1.68
	Y("PlBs",.36,.16,PX,.525,PZ,SL,k)
	Y("Pole",.085,2.5,PX,1.82,PZ,WD,w)
	O("PlBl",.16,PX,3.11,PZ,GD,m)
	A("Flag",.6,.34,.045,PX+.32,2.8,PZ,OC,f)
	Q("FlEm",.04,.17,PX+.32,2.8,PZ+.035,GD,m)
	-- armory rack with two spears
	local RX,RZ = 1.82,.44
	for sx=-.44,.44,.88 do A("RkP",.11,1.12,.11,RX+sx,1.005,RZ,WD,w) end
	for _,sy in ipairs({.86,1.4}) do A("RkB",1,.09,.09,RX,sy,RZ,W2,v) end
	for sx=-.2,.2,.4 do
		local bx = RX+sx
		A("SpS",.055,1.42,.055,bx,1.155,RZ+.09,W3,w)
		A("SpC",.085,.08,.085,bx,1.885,RZ+.09,GD,m)
		A("SpT",.11,.26,.07,bx,2.055,RZ+.09,STL,m)
	end
	-- training dummy
	local DX,DZ = 1.22,1.82
	Y("DmBs",.44,.16,DX,.525,DZ,ST,c)
	Y("DmPl",.09,1.42,DX,1.315,DZ,WD,w)
	A("DmAr",1.12,.09,.09,DX,1.63,DZ,W2,v)
	for _,sx in ipairs({-.58,.58}) do O("DmHd",.19,DX+sx,1.63,DZ,SK,d) end
	A("DmBd",.46,.62,.3,DX,1.37,DZ,SK,f)
	A("DmBt",.49,.09,.33,DX,1.24,DZ,WD,w)
	Q("DmT1",.045,.32,DX,1.47,DZ+.165,CR,f)
	Q("DmT2",.045,.21,DX,1.47,DZ+.195,CM,f)
	Q("DmT3",.04,.1,DX,1.47,DZ+.222,CR,f)
	O("DmH",.34,DX,1.92,DZ,SK,f)
	-- arrow barrel with steel-tipped arrows
	local BX,BZ = -1.92,1.22
	Y("Brl",.58,.58,BX,.735,BZ,W2,v)
	for _,sy in ipairs({.62,.9}) do Y("BrlH",.62,.07,BX,sy,BZ,IR,m) end
	for i,q in ipairs({{-.09,-.06,.5},{.1,.01,.42},{0,.12,.36}}) do
		local ax,az,al = BX+q[1],BZ+q[2],q[3]
		local ay = 1.025+al/2-.1
		A("Arr"..i,.05,al,.05,ax,ay,az,W3,w)
		A("ArrT"..i,.07,.1,.07,ax,ay+al/2+.05,az,STL,m)
		A("ArrF"..i,.12,.12,.045,ax,ay+al/2-.14,az,CM,f)
	end
	if level >= 2 then
		-- archery butt on a timber frame, target face toward the yard
		local AX,AZ = 2.1,-.7
		A("AtB",.12,.1,1,AX-.1,.495,AZ,WD,w)
		for _,sz in ipairs({-.4,.4}) do A("AtP",.11,1.18,.11,AX-.1,1.035,AZ+sz,WD,w) end
		A("AtT",.1,.09,.96,AX-.1,1.56,AZ,W2,v)
		A("AtBt",.36,.96,.86,AX+.06,.925,AZ,SK,d)
		for _,sy in ipairs({.68,1.24}) do A("AtSt",.38,.06,.88,AX+.06,sy,AZ,W2,w) end
		R("AtD1",.06,.7,AX+.25,.94,AZ,CR,f)
		R("AtD2",.05,.5,AX+.285,.94,AZ,CM,f)
		R("AtD3",.05,.3,AX+.32,.94,AZ,CR,f)
		R("AtD4",.045,.12,AX+.355,.94,AZ,GD,m)
	end
	if level >= 3 then
		-- armored knight stand with owner surcoat, shield and spear
		local KX,KZ = 2.24,1.2
		Y("KnBs",.58,.15,KX,.52,KZ,SL,k)
		for sx=-.115,.115,.23 do
			A("KnFt",.15,.1,.26,KX+sx,.645,KZ+.02,STL,m)
			A("KnLg",.13,.44,.15,KX+sx,.915,KZ,STL,m)
		end
		A("KnFl",.38,.14,.26,KX,1.17,KZ,IR,m)
		A("KnTo",.44,.44,.28,KX,1.4,KZ,STL,m)
		A("KnSc",.36,.52,.045,KX,1.35,KZ+.16,OC,f)
		Q("KnEm",.035,.15,KX,1.46,KZ+.2,GD,m)
		A("KnBl",.47,.08,.31,KX,1.24,KZ,WD,w)
		A("KnBk",.1,.1,.045,KX,1.24,KZ+.195,GD,m)
		for _,sx in ipairs({-.29,.29}) do
			A("KnAr",.12,.4,.14,KX+sx,1.32,KZ,IR,m)
			O("KnPl",.25,KX+sx*.98,1.56,KZ,STL,m)
		end
		O("KnGh",.155,KX-.35,1.14,KZ+.08,STL,m)
		Y("KnSp",.06,2.12,KX-.35,1.54,KZ+.08,W3,w)
		Y("KnSC",.095,.08,KX-.35,2.52,KZ+.08,GD,m)
		A("KnST",.12,.3,.07,KX-.35,2.75,KZ+.08,STL,m)
		R("KnSR",.09,.64,KX+.345,1.34,KZ+.02,W3,w)
		R("KnSF",.07,.52,KX+.39,1.34,KZ+.02,OC,x)
		O("KnSB",.17,KX+.46,1.34,KZ+.02,GD,m)
		Y("KnGg",.24,.1,KX,1.65,KZ,IR,m)
		O("KnHd",.36,KX,1.84,KZ,STL,m)
		A("KnVs",.29,.06,.05,KX,1.87,KZ+.165,DK,s)
		A("KnVv",.06,.2,.05,KX,1.79,KZ+.17,DK,s)
		O("KnP1",.2,KX,2.1,KZ+.04,OC,f)
		O("KnP2",.24,KX,2.14,KZ-.04,OC,f) O("KnP3",.2,KX,2.11,KZ-.16,OC,f) O("KnP4",.14,KX,2.05,KZ-.26,OC,f)
		local TZ = HZ+.86
		Y("TP",.07,.8,HX,RIDGE+.48,TZ,WD,w)
		O("TB",.15,HX,RIDGE+.92,TZ,GD,m)
		A("TF",.62,.3,.05,HX+.33,RIDGE+.74,TZ,OC,f)
		Q("TE",.035,.15,HX+.33,RIDGE+.74,TZ+.035,GD,m)
	end
end

local function buildLibrary()
-- Medieval monastery library: sandstone-brick lower storey, plastered
-- timber upper storey, terracotta gable roof (ridge along X) with owner
-- ridge cap, glowing ridge-lantern cupola + owner pennant, arched glowing
-- windows, arched fanlight doorway, owner book banner; yard with lantern
-- post, topiary cypress, lectern with open book, book stack; L2 writing
-- table; L3 carved stone owl on a pedestal.
local E = Enum.Material
local w,v,b,c,p,s,m,n,f,x,d,k,g = E.Wood,E.WoodPlanks,E.Brick,E.Cobblestone,E.Plaster,E.Slate,E.Metal,E.Neon,E.Fabric,E.SmoothPlastic,E.Sand,E.Concrete,E.Grass
local ST,SL,PL,WD,W2,W3,SLT,RC,IR,STL,GD,GL,SK,CR,CM,DK,OW,G1,G2 = Color3.fromRGB(150,136,116),Color3.fromRGB(192,178,154),Color3.fromRGB(232,218,192),Color3.fromRGB(66,46,32),Color3.fromRGB(122,86,52),Color3.fromRGB(154,118,76),Color3.fromRGB(62,72,92),Color3.fromRGB(158,88,68),Color3.fromRGB(58,62,72),Color3.fromRGB(176,184,196),Color3.fromRGB(244,202,90),Color3.fromRGB(255,196,108),Color3.fromRGB(200,172,120),Color3.fromRGB(194,74,58),Color3.fromRGB(240,228,202),Color3.fromRGB(26,28,36),Color3.fromRGB(202,192,170),Color3.fromRGB(84,132,72),Color3.fromRGB(100,148,82)
local OC = ownerColor
local function A(n,a,b,d1,X,Y,Z,C,M,y) return add("Lb"..n,Vector3.new(a,b,d1),Vector3.new(X,Y,Z),C,M,y) end
local function Y(n,q,h,X,Y,Z,C,M) addCyl("Lb"..n,q,h,Vector3.new(X,Y,Z),C,M) end
local function O(n,q,X,Y,Z,C,M) addBall("Lb"..n,q,Vector3.new(X,Y,Z),C,M) end
local function V(n,a,b,d1,X,Y,Z,C,M,y) addWedge("Lb"..n,Vector3.new(a,b,d1),Vector3.new(X,Y,Z),C,M,y) end
local function Q(n,t,q,X,Y,Z,C,M) add("Lb"..n,Vector3.new(t,q,q),Vector3.new(X,Y,Z),C,M,90,{Shape=Enum.PartType.Cylinder}) end
local function R(n,t,q,X,Y,Z,C,M) add("Lb"..n,Vector3.new(t,q,q),Vector3.new(X,Y,Z),C,M,0,{Shape=Enum.PartType.Cylinder}) end
local HX,HZ,HW,HD = -.35,-.80,3.10,2.40
local EAVE,RH,RUN,LEN = 2.905,1.20,1.50,3.44
local RIDGE = EAVE+RH
local FZ,UZ,RW,RXU = HZ+HD/2,HZ+(HD-.08)/2,HX+HW/2,HX+(HW-.08)/2
local GXR,GXL = HX+LEN/2+.04,HX-LEN/2-.04
local function WZ(nm,x,ys,w1,h)
	local zc = FZ+.03
	A(nm.."F",w1+.16,h+.08,.08,x,ys+h/2,zc,SL,k)
	Q(nm.."Fa",.08,w1+.16,x,ys+h+.04,zc,SL,k)
	A(nm.."G",w1,h,.06,x,ys+h/2,zc+.035,GL,n)
	Q(nm.."Ga",.06,w1,x,ys+h,zc+.035,GL,n)
	A(nm.."V",.045,h+w1/2,.045,x,ys+(h+w1/2)/2,zc+.07,W3,w)
	A(nm.."H",w1,.05,.045,x,ys+h*.62,zc+.07,W3,w)
end
local function WX(nm,z,ys,w1,h)
	local xc = RW+.03
	A(nm.."F",.08,h+.08,w1+.16,xc,ys+h/2,z,SL,k)
	R(nm.."Fa",.08,w1+.16,xc,ys+h+.04,z,SL,k)
	A(nm.."G",.06,h,w1,xc+.035,ys+h/2,z,GL,n)
	R(nm.."Ga",.06,w1,xc+.035,ys+h,z,GL,n)
	A(nm.."V",.045,h+w1/2,.045,xc+.07,ys+(h+w1/2)/2,z,W3,w)
	A(nm.."H",.045,.05,w1,xc+.07,ys+h*.62,z,W3,w)
end
local function SZ(nm,x)
	A(nm.."F",.42,.42,.08,x,2.575,UZ+.03,WD,w)
	A(nm.."G",.30,.32,.06,x,2.575,UZ+.065,GL,n)
	A(nm.."M",.05,.34,.05,x,2.575,UZ+.095,WD,w)
	A(nm.."N",.30,.05,.05,x,2.575,UZ+.095,WD,w)
end
local function SX(nm,z)
	A(nm.."F",.08,.42,.42,RXU+.03,2.575,z,WD,w)
	A(nm.."G",.06,.32,.30,RXU+.065,2.575,z,GL,n)
	A(nm.."M",.05,.34,.05,RXU+.095,2.575,z,WD,w)
	A(nm.."N",.05,.05,.30,RXU+.095,2.575,z,WD,w)
end
-- shell: plinth, sandstone brick lower storey, quoins, beam, plastered upper storey
A("Pl",3.30,.30,2.60,HX,.595,HZ,ST,c)
A("Lo",HW,1.38,HD,HX,1.435,HZ,ST,b)
for sx=-1,1,2 do for sz=-1,1,2 do
	A("Q",.24,1.38,.24,HX+sx*1.43,1.435,HZ+sz*1.08,SL,k)
end end
A("Bm",HW+.12,.12,HD+.12,HX,2.185,HZ,WD,w)
A("Up",HW-.08,.66,HD-.08,HX,2.575,HZ,PL,p)
for _,sx in ipairs({-1.44,-.42,.42,1.44}) do A("StF",.13,.66,.09,HX+sx,2.575,UZ+.045,WD,w) end
for _,sz in ipairs({-.70,.70}) do A("StR",.09,.66,.13,RXU+.045,2.575,HZ+sz,WD,w) end
A("PlF",3.10,.10,.12,HX,2.855,UZ+.06,WD,w)
A("PlR",.12,.10,2.40,RXU+.06,2.855,HZ,WD,w)
-- owner banner with gold open-book emblem
A("BnRd",.66,.06,.06,HX,2.80,UZ+.07,WD,w)
A("Bn",.52,.42,.045,HX,2.56,UZ+.07,OC,f)
A("BnHm",.52,.06,.05,HX,2.375,UZ+.075,GD,m)
A("BnPL",.16,.18,.035,HX-.085,2.57,UZ+.105,GD,m)
A("BnPR",.16,.18,.035,HX+.085,2.57,UZ+.105,GD,m)
A("BnSp",.035,.19,.04,HX,2.57,UZ+.11,WD,w)
-- arched stone doorway with glowing fanlight, iron straps + gold pulls
A("DmL",.16,.88,.14,HX-.47,1.185,.43,SL,k)
A("DmR",.16,.88,.14,HX+.47,1.185,.43,SL,k)
A("Door",.78,.88,.10,HX,1.185,.435,W2,v)
Q("DmAr",.12,1.10,HX,1.625,.41,SL,k)
Q("DmArG",.07,.78,HX,1.625,.455,GL,n)
A("DmArV",.05,.36,.045,HX,1.80,.49,W3,w)
for _,sy in ipairs({.96,1.43}) do A("DmSt",.78,.08,.04,HX,sy,.50,IR,m) end
for sx=-.11,.11,.22 do O("DmPl",.11,HX+sx,1.15,.515,GD,m) end
A("Stp1",1.34,.22,.34,HX,.555,.655,SL,k)
A("Stp2",1.66,.14,.30,HX,.515,.975,SL,k)
-- arched glowing windows: two on the front, two on the yard-facing wall
WZ("WF1",HX-1.02,.92,.46,.72)
WZ("WF2",HX+1.02,.92,.46,.72)
WX("WS1",HZ-.48,.92,.46,.72)
WX("WS2",HZ+.48,.92,.46,.72)
-- small upper-storey glowing windows between the timber studs
SZ("SZ1",HX-.93) SZ("SZ2",HX+.93)
SX("SX1",HZ-.33) SX("SX2",HZ+.33)
-- terracotta roof (ridge along X), cream gables, owner ridge cap, eave fascia
V("RfF",LEN,RH,RUN,HX,EAVE+RH/2,HZ+RUN/2,RC,s,180)
V("RfB",LEN,RH,RUN,HX,EAVE+RH/2,HZ-RUN/2,RC,s,0)
V("GbRF",.08,RH,RUN,GXR,EAVE+RH/2,HZ+RUN/2,PL,p,180)
V("GbRB",.08,RH,RUN,GXR,EAVE+RH/2,HZ-RUN/2,PL,p,0)
V("GbLF",.08,RH,RUN,GXL,EAVE+RH/2,HZ+RUN/2,PL,p,180)
V("GbLB",.08,RH,RUN,GXL,EAVE+RH/2,HZ-RUN/2,PL,p,0)
A("RdC",LEN+.08,.16,.28,HX,RIDGE+.055,HZ,OC,s)
A("EfF",LEN,.10,.12,HX,EAVE-.02,HZ+RUN-.06,WD,w)
-- round glowing gable windows with cross mullions on both ends
local GWY = EAVE+.46
R("GbWR",.10,.64,GXR+.07,GWY,HZ,WD,w)
R("GbWGR",.06,.46,GXR+.12,GWY,HZ,GL,n)
A("GbWVR",.045,.46,.05,GXR+.155,GWY,HZ,WD,w)
A("GbWHR",.045,.05,.46,GXR+.155,GWY,HZ,WD,w)
R("GbWL",.10,.64,GXL-.07,GWY,HZ,WD,w)
R("GbWGL",.06,.46,GXL-.12,GWY,HZ,GL,n)
A("GbWVL",.045,.46,.05,GXL-.155,GWY,HZ,WD,w)
A("GbWHL",.045,.05,.46,GXL-.155,GWY,HZ,WD,w)
-- glowing ridge-lantern cupola, gold finial + owner pennant
local CY = RIDGE
A("CpBs",.78,.10,.78,HX,CY+.115,HZ,WD,w)
for sx=-.27,.27,.54 do for sz=-.27,.27,.54 do
	A("CpP",.07,.42,.07,HX+sx,CY+.38,HZ+sz,WD,w)
end end
A("CpG",.38,.40,.38,HX,CY+.365,HZ,GL,n)
A("CpTr",.80,.06,.80,HX,CY+.575,HZ,OC,s)
A("CpCp",.88,.10,.88,HX,CY+.635,HZ,SLT,s)
O("CpBl",.20,HX,CY+.785,HZ,GD,m)
Y("CpPl",.055,.62,HX,CY+1.06,HZ,WD,w)
O("CpBt",.12,HX,CY+1.40,HZ,GD,m)
A("CpFl",.46,.24,.045,HX+.255,CY+1.19,HZ,OC,f)
Q("CpEm",.035,.13,HX+.255,CY+1.19,HZ+.035,GD,m)
-- yard: stepping stones, lantern post with warm light, topiary, lectern
Y("Stn1",.66,.10,HX+.02,.495,1.43,SL,k)
Y("Stn2",.54,.10,HX+.14,.485,1.90,SL,k)
local PX,PZ = -1.82,1.42
Y("LpBs",.32,.14,PX,.515,PZ,SL,k)
A("LpP",.10,1.50,.10,PX,1.195,PZ,WD,w)
A("LpA",.46,.07,.07,PX+.20,1.88,PZ,WD,w)
A("LpH",.04,.10,.04,PX+.36,1.80,PZ,IR,m)
A("LpT",.20,.05,.20,PX+.36,1.74,PZ,IR,m)
local lamp = A("LpG",.15,.22,.15,PX+.36,1.615,PZ,GL,n)
A("LpB",.19,.05,.19,PX+.36,1.49,PZ,IR,m)
if lamp then
	local pl = Instance.new("PointLight")
	pl.Color = Color3.fromRGB(255,190,110)
	pl.Brightness = .9 pl.Range = 7.5 pl.Shadows = false
	pl.Parent = lamp
end
Y("TrTk",.16,.52,2.30,.695,-1.72,WD,w)
O("TrF1",.64,2.30,1.23,-1.72,G1,g)
O("TrF2",.50,2.30,1.67,-1.72,G2,g)
O("TrF3",.34,2.30,2.02,-1.72,G1,g)
local LX,LZ = 2.0,1.38
Y("LcBs",.44,.14,LX,.515,LZ,SL,k)
Y("LcCl",.26,.74,LX,.955,LZ,SL,k)
A("LcCp",.44,.08,.44,LX,1.345,LZ,SL,k)
A("LcTp",.64,.10,.50,LX,1.425,LZ,WD,w)
A("LcCv",.56,.035,.42,LX,1.4925,LZ,OC,f)
A("LcPl",.25,.05,.36,LX-.135,1.535,LZ,CM,f)
A("LcPr",.25,.05,.36,LX+.135,1.535,LZ,CM,f)
A("LcSp",.05,.09,.40,LX,1.525,LZ,W2,v)
A("LcBm",.05,.02,.22,LX+.10,1.565,LZ+.10,OC,f)
Y("LcDs",.12,.035,LX+.21,1.4925,LZ-.12,GD,m)
Y("LcCd",.06,.17,LX+.21,1.595,LZ-.12,CM,f)
O("LcFl",.10,LX+.21,1.73,LZ-.12,GL,n)
A("BkC1",.62,.13,.46,2.38,.51,1.96,CR,f)
A("BkP1",.56,.095,.48,2.415,.51,1.96,CM,f)
A("BkC2",.56,.12,.42,2.37,.635,1.95,SLT,f,14)
A("BkP2",.50,.085,.44,2.40,.635,1.95,CM,f,14)
A("BkC3",.48,.11,.36,2.39,.75,1.97,GD,m,-10)
A("BkP3",.42,.08,.38,2.42,.75,1.97,CM,f,-10)
if level >= 2 then
	-- scholar's writing table: scroll, inkwell + quill, closed book
	local TX,TZ = 2.05,-.55
	A("TbTp",.74,.10,.86,TX,1.02,TZ,W2,v)
	for _,q in ipairs({{TX-.29,TZ-.36},{TX+.29,TZ-.36},{TX-.29,TZ+.36},{TX+.29,TZ+.36}}) do
		A("TbLg",.09,.525,.09,q[1],.7075,q[2],WD,w)
	end
	A("TbSc",.44,.05,.22,TX-.13,1.095,TZ-.17,CM,f)
	A("TbSb1",.05,.06,.23,TX-.25,1.095,TZ-.17,OC,f)
	A("TbSb2",.05,.06,.23,TX-.01,1.095,TZ-.17,OC,f)
	Y("TbIn",.13,.11,TX+.19,1.125,TZ-.07,IR,m)
	A("TbQu",.035,.34,.035,TX+.19,1.32,TZ-.07,CM,f)
	A("TbQf",.10,.20,.03,TX+.24,1.40,TZ-.07,CM,f)
	A("TbBkC",.36,.12,.28,TX+.09,1.13,TZ+.19,SLT,f)
	A("TbBkP",.33,.09,.30,TX+.125,1.13,TZ+.19,CM,f)
end
if level >= 3 then
	-- carved stone owl statue on a pedestal (wisdom)
	local OX,OZ = 2.46,.52
	Y("OwBs",.46,.14,OX,.515,OZ,SL,k)
	Y("OwCl",.24,.58,OX,.875,OZ,SL,k)
	A("OwCp",.44,.08,.44,OX,1.205,OZ,SL,k)
	for sx=-.09,.09,.18 do A("OwFt",.09,.05,.14,OX+sx,1.27,OZ+.02,GD,m) end
	O("OwBd",.46,OX,1.48,OZ,OW,k)
	for sx=-.225,.225,.45 do A("OwWg",.10,.36,.30,OX+sx,1.46,OZ-.02,OW,k) end
	A("OwTl",.12,.22,.10,OX,1.34,OZ-.20,OW,k)
	O("OwHd",.34,OX,1.74,OZ+.01,OW,k)
	for sx=-.12,.12,.24 do A("OwEr",.07,.14,.06,OX+sx,1.90,OZ-.02,OW,k) end
	for sx=-.08,.08,.16 do Q("OwEy",.035,.12,OX+sx,1.755,OZ+.18,GL,n) end
	A("OwBk",.07,.09,.07,OX,1.68,OZ+.185,GD,m)
end

local function buildStorehouse()
-- Medieval timber granary: stone base, honey plank walls, moss slate roof,
-- gable medallion, loft door + hoist, big barn doors; crates/barrels/sacks;
-- L2 loaded handcart; L3 owner banners, weathervane, extra sacks.
local E = Enum.Material
local w,v,c,s,m,n,f,x,d,k = E.Wood,E.WoodPlanks,E.Cobblestone,E.Slate,E.Metal,E.Neon,E.Fabric,E.SmoothPlastic,E.Sand,E.Concrete
local ST,HN,WD,W2,W3,MS,IR,SL,GD,GL,SK,CM,DK = Color3.fromRGB(132,122,108),Color3.fromRGB(152,108,66),Color3.fromRGB(64,44,30),Color3.fromRGB(118,82,50),Color3.fromRGB(166,126,82),Color3.fromRGB(88,110,84),Color3.fromRGB(56,60,68),Color3.fromRGB(190,178,156),Color3.fromRGB(244,202,90),Color3.fromRGB(255,196,108),Color3.fromRGB(204,174,122),Color3.fromRGB(224,202,162),Color3.fromRGB(28,26,24)
local OC = ownerColor
local function A(nm,a,b,d1,X,Y,Z,C,M,y) return add("Sh"..nm,Vector3.new(a,b,d1),Vector3.new(X,Y,Z),C,M,y) end
local function Y(nm,q,h,X,Y,Z,C,M) addCyl("Sh"..nm,q,h,Vector3.new(X,Y,Z),C,M) end
local function O(nm,q,X,Y,Z,C,M) addBall("Sh"..nm,q,Vector3.new(X,Y,Z),C,M) end
local function V(nm,a,b,d1,X,Y,Z,C,M,y) addWedge("Sh"..nm,Vector3.new(a,b,d1),Vector3.new(X,Y,Z),C,M,y) end
local function Q(nm,t,q,X,Y,Z,C,M) add("Sh"..nm,Vector3.new(t,q,q),Vector3.new(X,Y,Z),C,M,90,{Shape=Enum.PartType.Cylinder}) end
local function R(nm,t,q,X,Y,Z,C,M) add("Sh"..nm,Vector3.new(t,q,q),Vector3.new(X,Y,Z),C,M,0,{Shape=Enum.PartType.Cylinder}) end
local HX,HZ,HW,HD = -.45,-.62,3.14,2.60
local EAVE,RH,RUN,LEN = 2.27,1.42,1.86,2.86
local RIDGE = EAVE+RH
local FZ,GZ,GZB,RX = HZ+HD/2,HZ+LEN/2+.04,HZ-LEN/2-.04,HX+HW/2
-- shell: plinth, rubble stone base, honey plank walls, dark timber frame
A("Pl",3.34,.30,2.80,HX,.595,HZ,ST,k)
A("Lo",HW,.50,HD,HX,.995,HZ,ST,c)
A("Up",HW,1.02,HD,HX,1.755,HZ,HN,v)
for sx=-1,1,2 do for sz=-1,1,2 do
	A("Cp",.18,1.02,.18,HX+sx*1.48,1.755,HZ+sz*1.21,WD,w)
end end
A("Bm",HW+.12,.14,HD+.12,HX,1.255,HZ,WD,w)
A("Tp",HW+.12,.14,HD+.12,HX,2.215,HZ,WD,w)
for _,sz in ipairs({-.75,.75}) do A("SdR",.12,1.02,.14,RX-.01,1.755,HZ+sz,WD,w) end
-- moss slate gable roof, back gables, owner ridge cap, stone chimney
V("RfL",LEN,RH,RUN,HX-RUN/2,EAVE+RH/2,HZ,MS,s,90)
V("RfR",LEN,RH,RUN,HX+RUN/2,EAVE+RH/2,HZ,MS,s,-90)
V("GbL",.08,RH,RUN,HX-RUN/2,EAVE+RH/2,GZ,HN,v,90)
V("GbR",.08,RH,RUN,HX+RUN/2,EAVE+RH/2,GZ,HN,v,-90)
V("GbBL",.08,RH,RUN,HX-RUN/2,EAVE+RH/2,GZB,HN,v,90)
V("GbBR",.08,RH,RUN,HX+RUN/2,EAVE+RH/2,GZB,HN,v,-90)
A("RdC",.30,.16,LEN+.06,HX,RIDGE+.055,HZ,OC,s)
A("ChSt",.44,1.06,.44,HX-1.10,3.10,HZ-.55,ST,c)
A("ChCp",.56,.10,.56,HX-1.10,3.68,HZ-.55,MS,s)
-- gable hoist beam (offset right), pulley, rope + hanging strapped crate
local BX = HX+.56
A("HbBm",.13,.14,1.0,BX,3.12,FZ+.36,WD,w)
R("HbWh",.08,.30,BX,3.03,1.42,WD,w)
R("HbHb",.12,.12,BX,3.03,1.42,GD,m)
A("HbRp",.04,.56,.04,BX,2.74,1.465,SK,f)
A("HbCr",.28,.26,.28,BX,2.31,1.465,W3,v)
for _,sy in ipairs({2.24,2.38}) do A("HbSt",.30,.055,.30,BX,sy,1.465,WD,w) end
-- hayloft door in the gable with strap hinges, gold pull + owner roundel
A("LfFm",.86,.72,.10,HX,2.66,GZ+.07,WD,w)
A("LfPl",.70,.56,.08,HX,2.66,GZ+.12,W3,v)
A("LfSm",.04,.56,.04,HX,2.66,GZ+.17,WD,w)
for _,sy in ipairs({2.52,2.80}) do A("LfHg",.20,.07,.045,HX-.30,sy,GZ+.165,IR,m) end
O("LfPu",.11,HX+.22,2.64,GZ+.21,GD,m)
Q("MdRm",.08,.42,HX,2.68,GZ+.19,WD,w)
Q("MdFc",.05,.30,HX,2.68,GZ+.235,OC,x)
O("MdBs",.11,HX,2.68,GZ+.28,GD,m)
-- big double barn doors: timber frame, iron straps, owner bands, gold pulls
A("DmLt",1.66,.18,.16,HX,2.09,FZ+.05,WD,w)
for sx=-.74,.74,1.48 do A("DmJm",.18,1.30,.16,HX+sx,1.41,FZ+.05,WD,w) end
for sx=-.32,.32,.64 do
	A("DmLf",.62,1.24,.12,HX+sx,1.385,FZ+.03,W3,v)
	for _,sy in ipairs({.98,1.80}) do A("DmHg",.62,.09,.045,HX+sx,sy,FZ+.105,IR,m) end
	A("DmBd",.56,.10,.03,HX+sx,1.42,FZ+.125,OC,f)
	O("DmPl",.14,HX+sx*.31,1.30,FZ+.17,GD,m)
end
A("DmSm",.05,1.24,.05,HX,1.385,FZ+.105,WD,w)
A("Stp1",1.86,.22,.40,HX,.555,FZ+.24,SL,k)
A("Stp2",2.12,.14,.32,HX,.515,FZ+.58,SL,k)
-- barred vents in stone base, glowing side window, wall lantern + point light
for _,vx in ipairs({-1.65,.75}) do
	A("VnR",.34,.26,.06,vx,1.0,FZ+.02,DK,s)
	for _,vy in ipairs({.94,1.06}) do A("VnB",.34,.045,.05,vx,vy,FZ+.055,IR,m) end
end
A("SwF",.08,.56,.46,RX+.02,1.72,HZ,WD,w)
A("SwG",.06,.40,.30,RX+.055,1.72,HZ,GL,n)
A("SwV",.045,.42,.05,RX+.09,1.72,HZ,WD,w)
A("SwH",.045,.05,.32,RX+.09,1.72,HZ,WD,w)
A("LtBr",.06,.06,.30,.86,2.02,FZ+.13,IR,m)
A("LtCp",.16,.05,.16,.86,1.99,FZ+.24,IR,m)
local lamp = A("LtG",.13,.20,.13,.86,1.86,FZ+.24,GL,n)
A("LtBs",.14,.04,.14,.86,1.74,FZ+.24,IR,m)
if lamp then
	local pl = Instance.new("PointLight")
	pl.Color = Color3.fromRGB(255,190,110)
	pl.Brightness = .8 pl.Range = 6.5 pl.Shadows = false
	pl.Parent = lamp
end
local function Cr(nm,X,Y,Z,a,b1,d1)
	A(nm,a,b1,d1,X,Y,Z,W3,v)
	A(nm.."B1",a+.02,.07,d1+.02,X,Y+b1*.28,Z,WD,w)
	A(nm.."B2",a+.02,.07,d1+.02,X,Y-b1*.28,Z,WD,w)
end
local function Bl(nm,X,Z,q,h)
	Y(nm,q,h,X,.445+h/2,Z,W3,v)
	Y(nm.."H1",q+.03,.07,X,.445+h*.24,Z,IR,m)
	Y(nm.."H2",q+.03,.07,X,.445+h*.76,Z,IR,m)
end
local function Sk(nm,X,Z,q)
	O(nm,q,X,.445+q*.44,Z,CM,d)
	O(nm.."K",q*.32,X,.445+q*.88,Z,SK,d)
end
-- yard: stepping stones, stacked crates, barrels, grain sacks
Y("Stn1",.58,.10,HX+.02,.495,1.72,SL,k)
Y("Stn2",.46,.10,.50,.485,1.78,SL,k)
Cr("Cr1",-2.20,.76,1.50,.70,.63,.66)
Cr("Cr2",-2.20,1.325,1.50,.58,.50,.56)
Cr("Cr3",-1.35,.695,1.75,.54,.50,.52)
Bl("Bl1",1.88,1.40,.52,.78)
Bl("Bl2",2.40,1.90,.50,.72)
Sk("Sk1",1.05,1.68,.36)
Sk("Sk2",1.38,1.42,.30)
if level >= 2 then
	-- loaded handcart with crates, sack, wheels + gold hubs
	local CX = 2.12
	A("CtBd",.78,.12,1.10,CX,.86,-.75,W2,v)
	for sx=-.38,.38,.76 do A("CtRl",.08,.26,1.10,CX+sx,.99,-.75,WD,w) end
	for sz=-.54,.54,1.08 do A("CtEn",.78,.24,.08,CX,.98,-.75+sz,WD,w) end
	for sx=-.48,.48,.96 do
		R("CtWh",.10,.56,CX+sx,.72,-.75,WD,w)
		R("CtHb",.12,.16,CX+sx,.72,-.75,GD,m)
	end
	A("CtC1",.52,.44,.46,CX-.02,1.14,-1.02,W3,v)
	A("CtC1B1",.54,.06,.48,CX-.02,1.26,-1.02,WD,w)
	A("CtC1B2",.54,.06,.48,CX-.02,1.02,-1.02,WD,w)
	A("CtC2",.46,.38,.44,CX-.02,1.11,-.50,W3,v)
	A("CtC2B1",.48,.06,.46,CX-.02,1.21,-.50,WD,w)
	A("CtC2B2",.48,.06,.46,CX-.02,1.01,-.50,WD,w)
	O("CtSk",.30,CX-.02,1.51,-1.02,CM,d)
	O("CtSkK",.10,CX-.02,1.68,-1.02,SK,d)
	for sx=-.24,.24,.48 do A("CtHl",.08,.08,.80,CX+sx,.90,.24,WD,w) end
	A("CtGr",.64,.08,.08,CX,.90,.62,WD,w)
end
if level >= 3 then
	-- owner banners flanking loft, extra grain sacks, gable weathervane
	for _,sx in ipairs({-1.02,1.02}) do
		local bx = HX+sx
		A("BnRd",.50,.06,.06,bx,2.03,FZ+.06,WD,w)
		A("BnCl",.40,.50,.045,bx,1.74,FZ+.06,OC,f)
		A("BnHm",.40,.06,.05,bx,1.50,FZ+.065,GD,m)
		Q("BnEm",.04,.16,bx,1.76,FZ+.095,GD,m)
	end
	Sk("Sk3",1.60,1.88,.32)
	O("Sk4",.28,1.62,.90,1.86,CM,d)
	O("Sk4K",.09,1.62,1.02,1.86,SK,d)
	Y("WvPl",.06,.85,HX,RIDGE+.32,GZ,IR,m)
	A("WvAr",.80,.05,.05,HX,4.22,GZ,GD,m)
	O("WvTp",.11,HX+.42,4.22,GZ,GD,m)
	A("WvTl",.16,.18,.03,HX-.40,4.22,GZ,GD,m)
	A("WvCr",.05,.05,.56,HX,4.06,GZ,IR,m)
	O("WvNb",.07,HX,4.06,GZ+.30,GD,m)
	O("WvSb",.07,HX,4.06,GZ-.30,GD,m)
	O("WvCb",.10,HX,4.22,GZ,GD,m)
end
end

local function buildWatchtower()
-- Medieval stone watchtower: cobble shaft with light stone pilasters, string
-- course, crenellated parapet with owner stripe, beacon brazier + owner
-- pennant, arched door, torch post, palisade fence + alarm bell;
-- L2 stone well; L3 owner banners + corner fire bowls.
local E = Enum.Material
local w,v,c,s,m,n,f,x,d,k = E.Wood,E.WoodPlanks,E.Cobblestone,E.Slate,E.Metal,E.Neon,E.Fabric,E.SmoothPlastic,E.Sand,E.Concrete
local STN,SL,WD,W2,W3,IR,GD,GL,SK,DK,FIRE,GLOR,WTR = Color3.fromRGB(142,134,122),Color3.fromRGB(198,186,164),Color3.fromRGB(64,44,30),Color3.fromRGB(118,82,50),Color3.fromRGB(164,124,80),Color3.fromRGB(56,60,68),Color3.fromRGB(244,202,90),Color3.fromRGB(255,196,108),Color3.fromRGB(188,160,116),Color3.fromRGB(30,28,26),Color3.fromRGB(255,120,48),Color3.fromRGB(255,206,104),Color3.fromRGB(64,112,140)
local OC = ownerColor
local function A(nm,a,b,d1,X,Y,Z,C,M,y) return add("Wt"..nm,Vector3.new(a,b,d1),Vector3.new(X,Y,Z),C,M,y) end
local function Y(nm,q,h,X,Y,Z,C,M) addCyl("Wt"..nm,q,h,Vector3.new(X,Y,Z),C,M) end
local function O(nm,q,X,Y,Z,C,M) return addBall("Wt"..nm,q,Vector3.new(X,Y,Z),C,M) end
local function Q(nm,t,q,X,Y,Z,C,M) add("Wt"..nm,Vector3.new(t,q,q),Vector3.new(X,Y,Z),C,M,90,{Shape=Enum.PartType.Cylinder}) end
local HX,HZ = -.35,-.55
local FZ,RX = HZ+1.20,HX+1.20
-- plinth, cobble shaft, stone corner pilasters, string course, cornice, deck
A("Pl",2.70,.32,2.70,HX,.605,HZ,SL,k)
A("Sh",2.40,3.30,2.40,HX,2.415,HZ,STN,c)
for sd=-1,1,2 do for q=-1,1,2 do A("Qn",.24,3.30,.24,HX+sd*1.20,2.415,HZ+q*1.20,SL,k) end end
A("Sc",2.52,.14,2.52,HX,2.40,HZ,SL,k)
A("Cn",2.60,.16,2.60,HX,4.05,HZ,SL,k)
A("Cb",2.76,.14,2.76,HX,4.155,HZ,SL,k)
A("Dk",2.84,.14,2.84,HX,4.26,HZ,SL,k)
A("Wd",2.46,.06,2.46,HX,4.36,HZ,W2,v)
-- crenellated parapet with owner stripe + merlons
for sd=-1,1,2 do
	A("PpS",.18,.42,2.86,HX+sd*1.34,4.54,HZ,STN,c)
	A("PpF",2.50,.42,.18,HX,4.54,HZ+sd*1.34,STN,c)
	A("OBdF",2.44,.13,.03,HX,4.54,HZ+sd*1.44,OC,x)
	A("OBdS",.03,.13,2.44,HX+sd*1.44,4.54,HZ,OC,x)
end
for _,q in ipairs({-1.02,-.34,.34,1.02}) do
	for sd=-1,1,2 do
		A("MrF",.38,.30,.20,HX+q,4.90,HZ+sd*1.34,SL,k)
		A("MrS",.20,.30,.38,HX+sd*1.34,4.90,HZ+q,SL,k)
	end
end
-- stone-framed arrow slits on all four faces
for sd=-1,1,2 do
	for q=-1,1,2 do
		A("SlF",.26,.66,.06,HX+q*.42,3.05,HZ+sd*1.235,SL,k)
		A("SlD",.10,.50,.05,HX+q*.42,3.05,HZ+sd*1.26,DK,s)
		A("SlSF",.06,.66,.26,HX+sd*1.235,3.05,HZ+q*.42,SL,k)
		A("SlSD",.05,.50,.10,HX+sd*1.26,3.05,HZ+q*.42,DK,s)
	end
end
-- stone doorway: jambs, lintel + gold boss, oak door, iron straps, pull, steps
for sd=-1,1,2 do A("DmJm",.20,1.14,.14,HX+sd*.47,1.34,FZ+.04,SL,k) end
A("DmLt",1.24,.20,.16,HX,2.00,FZ+.05,SL,k)
O("DmBs",.12,HX,2.0,FZ+.15,GD,m)
A("Door",.72,1.12,.10,HX,1.33,FZ+.05,W2,v)
for _,sy in ipairs({1.02,1.66}) do A("DmSt",.72,.08,.045,HX,sy,FZ+.115,IR,m) end
O("DmPl",.12,HX+.16,1.30,FZ+.16,GD,m)
A("Stp1",1.40,.22,.38,HX,.555,FZ+.24,SL,k)
A("Stp2",1.66,.14,.30,HX,.515,FZ+.57,SL,k)
-- beacon brazier on stone pedestal, iron bowl, embers + flames + light
Y("BcPd",.56,.34,HX,4.56,HZ,SL,k)
Y("BcBw",.88,.26,HX,4.86,HZ,IR,m)
Y("BcRm",.96,.08,HX,4.99,HZ,IR,m)
local em = O("BcEm",.52,HX,5.06,HZ,FIRE,n)
O("BcF1",.46,HX,5.26,HZ,GLOR,n)
O("BcF2",.30,HX+.07,5.50,HZ-.05,FIRE,n)
O("BcF3",.20,HX-.10,5.44,HZ+.09,GLOR,n)
if em then
	local bl = Instance.new("PointLight")
	bl.Color = Color3.fromRGB(255,150,64)
	bl.Brightness = 1.4 bl.Range = 11 bl.Shadows = false
	bl.Parent = em
end
-- owner pennant on pole beside the beacon
local FX,FZ2 = HX-.98,HZ-.98
Y("PlP",.07,1.80,FX,5.29,FZ2,WD,w)
O("PlBl",.17,FX,6.27,FZ2,GD,m)
A("Fl",.60,.34,.045,FX+.33,5.99,FZ2,OC,f)
Q("FlEm",.04,.17,FX+.33,5.99,FZ2+.035,GD,m)
-- yard: palisade fence, standing torch with light, alarm bell frame
for _,z in ipairs({1.02,1.28,1.54,1.80}) do Y("FnP",.15,.95,-2.55,.92,z,W3,v) end
for _,y in ipairs({.72,1.12}) do A("FnR",.08,.10,1.00,-2.55,y,1.41,WD,w) end
Y("TcBs",.32,.14,-1.40,.515,1.62,SL,k)
A("TcP",.10,1.30,.10,-1.40,1.23,1.62,WD,w)
Y("TcDs",.36,.10,-1.40,1.90,1.62,IR,m)
local tf = O("TcF1",.24,-1.40,2.04,1.62,FIRE,n)
O("TcF2",.14,-1.40,2.16,1.62,GLOR,n)
if tf then
	local tl = Instance.new("PointLight")
	tl.Color = Color3.fromRGB(255,150,70)
	tl.Brightness = 1.0 tl.Range = 7.5 tl.Shadows = false
	tl.Parent = tf
end
for sd=-1,1,2 do A("BlP",.11,1.60,.11,2.05+sd*.43,1.245,1.55,WD,w) end
A("BlCb",1.20,.12,.12,2.05,2.06,1.55,WD,w)
Y("BlHk",.10,.10,2.05,1.99,1.55,GD,m)
O("BlBl",.36,2.05,1.76,1.55,GD,m)
Y("BlRm",.34,.06,2.05,1.585,1.55,GD,m)
O("BlCl",.10,2.05,1.54,1.55,IR,m)
A("BlRp",.035,.46,.035,2.05,1.30,1.55,SK,d)
O("BlPn",.09,2.05,1.05,1.55,GD,m)
if level >= 2 then
	-- stone well with timber frame, rope + hanging bucket
	local WX,WZ = 2.15,-.65
	Y("WlBs",.82,.66,WX,.775,WZ,STN,c)
	Y("WlWt",.66,.05,WX,1.10,WZ,WTR,x)
	for sd=-1,1,2 do A("WlP",.10,1.05,.10,WX+sd*.48,1.545,WZ,WD,w) end
	A("WlCb",1.16,.10,.10,WX,2.02,WZ,WD,w)
	A("WlRp",.045,.50,.045,WX,1.69,WZ,SK,d)
	A("WlBk",.26,.28,.26,WX,1.31,WZ,W3,v)
	A("WlBdB",.28,.06,.28,WX,1.39,WZ,IR,m)
end
if level >= 3 then
	-- owner banners on the tower front + fire bowls on front merlons
	for sd=-1,1,2 do
		local bx = HX+sd*.86
		A("BnRd",.46,.06,.06,bx,3.62,FZ+.06,WD,w)
		A("BnCl",.38,.92,.045,bx,3.12,FZ+.06,OC,f)
		A("BnHm",.38,.07,.05,bx,2.70,FZ+.065,GD,m)
		Q("BnEm",.04,.16,bx,3.24,FZ+.095,GD,m)
		local cx = HX+sd*1.02
		Y("CbBw",.24,.08,cx,5.09,HZ+1.34,IR,m)
		O("CbFl",.20,cx,5.22,HZ+1.34,GLOR,n)
	end
end
end

	local builders = {
	Farm = buildFarm,
	Workshop = buildWorkshop,
	Market = buildMarket,
	Barracks = buildBarracks,
	Library = buildLibrary,
	Storehouse = buildStorehouse,
	Watchtower = buildWatchtower,
	}
	local builder = builders[t]
	if builder then builder() end
	for i = 1, level do
		add("Level" .. i, Vector3.new(0.45, 0.45, 0.45), Vector3.new(-2.4 + (i - 1) * 0.65, 0.85, 2.3), Color3.fromRGB(255, 214, 92), Enum.Material.Neon, 0, { Shape = Enum.PartType.Ball })
	end
	model.PrimaryPart = model:FindFirstChild("Pad")
	model.Parent = folder
	tile.buildingModel = model
end
end

return BuildingModels
