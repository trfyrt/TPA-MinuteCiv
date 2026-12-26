-- BuildingModels (ModuleScript) - procedural models for every building type
local Util = require(script.Parent.GameUtil)
local Buildings = require(script.Parent.Buildings)
local Types = script.Parent:WaitForChild("BuildingModelTypes")
local BuildingModels = {}

local BUILDERS = {
    Farm = require(Types:WaitForChild("Farm")),
    Workshop = require(Types:WaitForChild("Workshop")),
    Market = require(Types:WaitForChild("Market")),
    Barracks = require(Types:WaitForChild("Barracks")),
    Library = require(Types:WaitForChild("Library")),
    Storehouse = require(Types:WaitForChild("Storehouse")),
    Watchtower = require(Types:WaitForChild("Watchtower")),
}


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


	local ctx = {
		def = def, ownerColor = ownerColor, level = level, model = model, tile = tile,
		base = base, t = t, building = building, folder = folder, ownerId = ownerId, pd = pd,
		add = add, addCyl = addCyl, addBall = addBall, addDisc = addDisc, addWedge = addWedge,
	}
	local builder = BUILDERS[t]
	if builder then builder(ctx) end
	for i = 1, level do
		add("Level" .. i, Vector3.new(0.45, 0.45, 0.45), Vector3.new(-2.4 + (i - 1) * 0.65, 0.85, 2.3), Color3.fromRGB(255, 214, 92), Enum.Material.Neon, 0, { Shape = Enum.PartType.Ball })
	end
	model.PrimaryPart = model:FindFirstChild("Pad")
	model.Parent = folder
	tile.buildingModel = model
end

return BuildingModels
