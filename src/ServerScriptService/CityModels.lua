-- CityModels (ModuleScript) - procedural city models and world labels
local Util = require(script.Parent.GameUtil)
local CityModels = {}

function CityModels.build(game, tile)
	local self = game
	if not tile then return end
	local folder = self.citiesFolder
	if not folder then return end
	local ownerId = tile.cityOwner
	if not tile.cityId then
		self.cityCounter = (self.cityCounter or 0) + 1
		tile.cityId = "c" .. tostring(self.cityCounter)
	end
	if tile.cityModel then tile.cityModel:Destroy(); tile.cityModel = nil end
	tile.capitalBeam = nil
	tile.cityDefenseLabel = nil
	tile.cityOwnerLabel = nil
	if tile.cityDefense == nil or tile.cityMaxDefense == nil then self:resetCityDefense(tile) end

	local pd = ownerId and self.playerData[ownerId] or nil
	local isNeutral = ownerId == nil
	local ownerColor = pd and pd.color or Color3.fromRGB(132, 142, 160)
	local isCapital = tile.isCapital == true
	local base = Vector3.new(tile.position.X, tile.position.Y + 0.3, tile.position.Z)

	local model = Instance.new("Model")
	model.Name = "City_" .. tostring(tile.cityId)
	model:SetAttribute("CityId", tile.cityId)

	local function addPart(name, size, pos, color, material, yaw, props)
		local p = Util.makePart({
			Name = name, Size = size, Color = color,
			Material = material or Enum.Material.Slate,
			CFrame = CFrame.new(base + pos) * CFrame.Angles(0, math.rad(yaw or 0), 0),
		})
		if props then for k, v in pairs(props) do p[k] = v end end
		p.Parent = model
		p:SetAttribute("CityId", tile.cityId)
		return p
	end

	local function addCyl(name, dia, height, pos, color, material)
		local p = addPart(name, Vector3.new(height, dia, dia), pos, color, material)
		p.Shape = Enum.PartType.Cylinder
		p.CFrame = CFrame.new(base + pos) * CFrame.Angles(0, 0, math.rad(90))
		return p
	end

	local function addBall(name, size, pos, color, material)
		return addPart(name, Vector3.new(size, size, size), pos, color, material, 0, { Shape = Enum.PartType.Ball })
	end

	local function addDisc(name, dia, thickness, pos, color, material)
		return addPart(name, Vector3.new(dia, dia, thickness), pos, color, material, 0, { Shape = Enum.PartType.Ball })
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
		p:SetAttribute("CityId", tile.cityId)
		return p
	end

	-- ===== Medieval Town Hall =====
	-- Warm limestone + cream plaster with dark timber framing, steep blue-slate
	-- gables, round battlemented corner turrets and a central bell lantern.
	-- Owner identity lives on the ward ring, roof ridge, banners, turret trim
	-- and pennants so the stonework stays medieval instead of neon-roofed.
	local STONE_DARK = Color3.fromRGB(78, 80, 92)
	local STONE_MID = Color3.fromRGB(146, 140, 128)
	local STONE_LIGHT = Color3.fromRGB(188, 180, 164)
	local PLASTER = Color3.fromRGB(234, 222, 198)
	local WOOD_DARK = Color3.fromRGB(76, 52, 34)
	local ROOF_SLATE = Color3.fromRGB(66, 74, 96)
	local ROOF_DARK = Color3.fromRGB(50, 56, 76)
	local WINDOW_GLOW = Color3.fromRGB(255, 204, 112)
	local TORCH_GLOW = Color3.fromRGB(255, 168, 74)
	local IRON = Color3.fromRGB(54, 56, 66)
	local GOLD = Color3.fromRGB(244, 202, 90)
	local FLAG_COLOR = isNeutral and Color3.fromRGB(150, 160, 178) or ownerColor
	local FLAG_MAT = Enum.Material.SmoothPlastic

	-- Owner ward ring around the town (kept for faction readability).
	addPart("CityRing", Vector3.new(0.18, 11.2, 11.2), Vector3.new(0, 0.12, 0), ownerColor, Enum.Material.Neon, 0, {
		Shape = Enum.PartType.Cylinder,
		CFrame = CFrame.new(base + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Transparency = isNeutral and 0.45 or 0.2,
	})

	-- Stone base slab + raised dais under the keep.
	local basePart = addPart("CityBase", Vector3.new(8.9, 0.9, 8.9), Vector3.new(0, 0.45, 0), STONE_DARK, Enum.Material.Slate)
	addPart("Dais", Vector3.new(5.2, 0.3, 5.2), Vector3.new(0, 1.05, 0), STONE_MID, Enum.Material.Concrete)
	addPart("DaisTrim", Vector3.new(5.4, 0.12, 5.4), Vector3.new(0, 0.92, 0), STONE_LIGHT, Enum.Material.Concrete)

	-- ---- Central keep: stone ground floor + jettied plaster upper floor ----
	addPart("Keep", Vector3.new(4.6, 2.55, 4.6), Vector3.new(0, 2.475, 0), STONE_MID, Enum.Material.Brick)
	addPart("KeepStringCourse", Vector3.new(4.86, 0.2, 4.86), Vector3.new(0, 3.76, 0), STONE_LIGHT, Enum.Material.Slate)
	addPart("JettySill", Vector3.new(5.08, 0.2, 5.08), Vector3.new(0, 3.94, 0), WOOD_DARK, Enum.Material.WoodPlanks)
	-- cream plaster upper storey (spans y 4.04 .. 5.04)
	addPart("KeepUpper", Vector3.new(4.85, 1.0, 4.85), Vector3.new(0, 4.54, 0), PLASTER, Enum.Material.Plaster)
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			addPart("TimberCorner", Vector3.new(0.3, 1.0, 0.3), Vector3.new(sx * 2.37, 4.54, sz * 2.37), WOOD_DARK, Enum.Material.Wood)
		end
	end
	-- timber rails, studs, mullioned glowing windows and stone arrow slits
	for _, sign in ipairs({ -1, 1 }) do
		for _, y in ipairs({ 4.14, 4.94 }) do
			addPart("TimberRailZ", Vector3.new(4.96, 0.16, 0.14), Vector3.new(0, y, sign * 2.45), WOOD_DARK, Enum.Material.Wood)
			addPart("TimberRailX", Vector3.new(0.14, 0.16, 4.96), Vector3.new(sign * 2.45, y, 0), WOOD_DARK, Enum.Material.Wood)
		end
		for _, off in ipairs({ -1.35, 1.35 }) do
			addPart("TimberStudZ", Vector3.new(0.2, 1.0, 0.12), Vector3.new(off, 4.54, sign * 2.44), WOOD_DARK, Enum.Material.Wood)
			addPart("TimberStudX", Vector3.new(0.12, 1.0, 0.2), Vector3.new(sign * 2.44, 4.54, off), WOOD_DARK, Enum.Material.Wood)
		end
		addPart("WindowZ", Vector3.new(0.95, 0.62, 0.1), Vector3.new(0, 4.56, sign * 2.43), WINDOW_GLOW, Enum.Material.Neon)
		addPart("MullionZ", Vector3.new(0.08, 0.64, 0.12), Vector3.new(0, 4.56, sign * 2.45), WOOD_DARK, Enum.Material.Wood)
		addPart("SillZ", Vector3.new(1.14, 0.1, 0.18), Vector3.new(0, 4.2, sign * 2.47), WOOD_DARK, Enum.Material.Wood)
		addPart("WindowX", Vector3.new(0.1, 0.62, 0.95), Vector3.new(sign * 2.43, 4.56, 0), WINDOW_GLOW, Enum.Material.Neon)
		addPart("MullionX", Vector3.new(0.12, 0.64, 0.08), Vector3.new(sign * 2.45, 4.56, 0), WOOD_DARK, Enum.Material.Wood)
		addPart("SillX", Vector3.new(0.18, 0.1, 1.14), Vector3.new(sign * 2.47, 4.2, 0), WOOD_DARK, Enum.Material.Wood)
		for _, off in ipairs({ -1.5, 1.5 }) do
			addPart("SlitZ", Vector3.new(0.2, 0.82, 0.08), Vector3.new(off, 2.55, sign * 2.31), Color3.fromRGB(28, 30, 40), Enum.Material.SmoothPlastic)
			addPart("SlitX", Vector3.new(0.08, 0.82, 0.2), Vector3.new(sign * 2.31, 2.55, off), Color3.fromRGB(28, 30, 40), Enum.Material.SmoothPlastic)
		end
	end

	-- ---- Steep slate gable roof, ridge running front-to-back ----
	local ROOF_EAVE = 5.04
	local ROOF_H = 2.0
	local ROOF_RUN = 3.05
	local ROOF_LEN = 5.65
	local RIDGE_Y = ROOF_EAVE + ROOF_H
	-- WedgePart ramp rises toward local +Z; yaw +90 maps that to +X (high edge at the ridge).
	addWedge("KeepRoofLeft", Vector3.new(ROOF_LEN, ROOF_H, ROOF_RUN), Vector3.new(-ROOF_RUN / 2, ROOF_EAVE + ROOF_H / 2, 0), ROOF_SLATE, Enum.Material.Slate, 90)
	addWedge("KeepRoofRight", Vector3.new(ROOF_LEN, ROOF_H, ROOF_RUN), Vector3.new(ROOF_RUN / 2, ROOF_EAVE + ROOF_H / 2, 0), ROOF_SLATE, Enum.Material.Slate, -90)
	-- owner-colored ridge cap + timber ridge-end finials + round gable windows
	addPart("RoofRidge", Vector3.new(0.34, 0.24, ROOF_LEN + 0.1), Vector3.new(0, RIDGE_Y + 0.08, 0), FLAG_COLOR, Enum.Material.Neon)
	for _, sign in ipairs({ -1, 1 }) do
		addPart("RidgeFinial", Vector3.new(0.16, 0.78, 0.16), Vector3.new(0, RIDGE_Y + 0.32, sign * (ROOF_LEN / 2 - 0.12)), WOOD_DARK, Enum.Material.Wood)
		addBall("RidgeFinialTip", 0.22, Vector3.new(0, RIDGE_Y + 0.74, sign * (ROOF_LEN / 2 - 0.12)), GOLD, Enum.Material.Metal)
		addDisc("GableWindowFrame", 0.98, 0.16, Vector3.new(0, 5.98, sign * (ROOF_LEN / 2 - 0.02)), STONE_LIGHT, Enum.Material.Slate)
		addDisc("GableWindow", 0.68, 0.1, Vector3.new(0, 5.98, sign * (ROOF_LEN / 2 + 0.07)), WINDOW_GLOW, Enum.Material.Neon)
	end

	-- ---- Front gatehouse on +Z ----
	for _, sign in ipairs({ -1, 1 }) do
		addPart("GatePillar", Vector3.new(0.62, 2.3, 0.62), Vector3.new(sign * 0.94, 2.05, 2.55), STONE_LIGHT, Enum.Material.Brick)
		addPart("GatePillarCap", Vector3.new(0.8, 0.16, 0.8), Vector3.new(sign * 0.94, 3.25, 2.55), STONE_LIGHT, Enum.Material.Slate)
		addPart("GatePillarBase", Vector3.new(0.8, 0.24, 0.8), Vector3.new(sign * 0.94, 1.02, 2.55), STONE_MID, Enum.Material.Slate)
	end
	addPart("GateLintel", Vector3.new(2.62, 0.4, 0.72), Vector3.new(0, 3.12, 2.5), STONE_MID, Enum.Material.Slate)
	addWedge("GateHood", Vector3.new(3.5, 1.0, 1.05), Vector3.new(0, 3.7, 2.625), ROOF_DARK, Enum.Material.Slate, 180)
	addPart("GateCrest", Vector3.new(0.44, 0.44, 0.12), Vector3.new(0, 3.12, 2.88), GOLD, Enum.Material.Metal, 0, {
		CFrame = CFrame.new(base + Vector3.new(0, 3.12, 2.88)) * CFrame.Angles(0, 0, math.rad(45)),
	})
	addPart("GateCrestInner", Vector3.new(0.24, 0.24, 0.08), Vector3.new(0, 3.12, 2.97), FLAG_COLOR, FLAG_MAT, 0, {
		CFrame = CFrame.new(base + Vector3.new(0, 3.12, 2.97)) * CFrame.Angles(0, 0, math.rad(45)),
	})
	for _, sign in ipairs({ -1, 1 }) do
		addPart("GateDoor", Vector3.new(0.68, 1.92, 0.16), Vector3.new(sign * 0.35, 1.86, 2.35), WOOD_DARK, Enum.Material.WoodPlanks)
		addBall("DoorHandle", 0.17, Vector3.new(sign * 0.1, 1.95, 2.46), GOLD, Enum.Material.Metal)
	end
	for _, y in ipairs({ 1.28, 1.86, 2.44 }) do
		addPart("DoorBand", Vector3.new(1.46, 0.1, 0.06), Vector3.new(0, y, 2.44), IRON, Enum.Material.Metal)
	end
	addPart("GateStep", Vector3.new(2.9, 0.22, 0.8), Vector3.new(0, 1.01, 3.25), STONE_LIGHT, Enum.Material.Concrete)
	addPart("GateStepTop", Vector3.new(2.3, 0.2, 0.45), Vector3.new(0, 1.12, 2.95), STONE_LIGHT, Enum.Material.Concrete)
	-- wall torches flanking the doors (emissive flame only; no extra lights)
	for _, sign in ipairs({ -1, 1 }) do
		addPart("TorchBracket", Vector3.new(0.12, 0.5, 0.12), Vector3.new(sign * 1.5, 2.45, 2.38), WOOD_DARK, Enum.Material.Wood)
		addPart("TorchCup", Vector3.new(0.28, 0.2, 0.28), Vector3.new(sign * 1.5, 2.74, 2.42), IRON, Enum.Material.Metal)
		addBall("TorchFlame", 0.36, Vector3.new(sign * 1.5, 2.98, 2.42), TORCH_GLOW, Enum.Material.Neon)
	end
	-- hanging owner banners on the upper front wall
	for _, sign in ipairs({ -1, 1 }) do
		addPart("Banner", Vector3.new(0.56, 0.98, 0.08), Vector3.new(sign * 0.93, 4.56, 2.56), FLAG_COLOR, FLAG_MAT)
		addPart("BannerRod", Vector3.new(0.72, 0.1, 0.14), Vector3.new(sign * 0.93, 5.08, 2.56), WOOD_DARK, Enum.Material.Wood)
		addPart("BannerStripe", Vector3.new(0.56, 0.1, 0.08), Vector3.new(sign * 0.93, 4.24, 2.61), GOLD, Enum.Material.Metal)
		addDisc("BannerEmblem", 0.28, 0.06, Vector3.new(sign * 0.93, 4.7, 2.62), GOLD, Enum.Material.Metal)
	end

	-- ---- Four round battlemented corner turrets with slate cones + pennants ----
	for _, corner in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
		local tx, tz = corner[1] * 3.0, corner[2] * 3.0
		addCyl("TowerBody", 2.2, 4.3, Vector3.new(tx, 3.05, tz), STONE_MID, Enum.Material.Cobblestone)
		addCyl("TowerPlinth", 2.52, 0.45, Vector3.new(tx, 1.125, tz), STONE_DARK, Enum.Material.Slate)
		addCyl("TowerParapet", 2.74, 0.4, Vector3.new(tx, 5.36, tz), STONE_LIGHT, Enum.Material.Slate)
		for i = 0, 7 do
			local ang = i * 45
			local a = math.rad(ang)
			local mx = tx + math.cos(a) * 1.31
			local mz = tz + math.sin(a) * 1.31
			addPart("Merlon", Vector3.new(0.48, 0.4, 0.28), Vector3.new(mx, 5.76, mz), STONE_LIGHT, Enum.Material.Slate, 90 - ang)
		end
		addCyl("TowerTrim", 2.86, 0.12, Vector3.new(tx, 5.94, tz), FLAG_COLOR, Enum.Material.Neon)
		addCyl("TowerCone1", 2.84, 0.58, Vector3.new(tx, 6.2, tz), ROOF_SLATE, Enum.Material.Slate)
		addCyl("TowerCone2", 1.96, 0.54, Vector3.new(tx, 6.7, tz), ROOF_DARK, Enum.Material.Slate)
		addCyl("TowerCone3", 1.12, 0.58, Vector3.new(tx, 7.21, tz), ROOF_SLATE, Enum.Material.Slate)
		addPart("PennantPole", Vector3.new(0.08, 1.0, 0.08), Vector3.new(tx, 7.95, tz), WOOD_DARK, Enum.Material.Wood)
		addPart("Pennant", Vector3.new(0.62, 0.34, 0.07), Vector3.new(tx + 0.35, 8.2, tz), FLAG_COLOR, FLAG_MAT)
	end

	-- ---- Central bell lantern + steep four-sided spire ----
	addPart("BelfryShaft", Vector3.new(1.7, 1.15, 1.7), Vector3.new(0, 7.35, 0), STONE_MID, Enum.Material.Brick)
	addPart("BelfryCorniceLow", Vector3.new(1.94, 0.16, 1.94), Vector3.new(0, 7.96, 0), STONE_LIGHT, Enum.Material.Slate)
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			addPart("BelfryPost", Vector3.new(0.26, 0.56, 0.26), Vector3.new(sx * 0.66, 8.3, sz * 0.66), WOOD_DARK, Enum.Material.Wood)
		end
	end
	addCyl("Bell", 0.48, 0.42, Vector3.new(0, 8.25, 0), GOLD, Enum.Material.Metal)
	addBall("BellClapper", 0.16, Vector3.new(0, 8.02, 0), GOLD, Enum.Material.Metal)
	addPart("BelfryCorniceTop", Vector3.new(1.86, 0.18, 1.86), Vector3.new(0, 8.67, 0), STONE_LIGHT, Enum.Material.Slate)
	local SPIRE_EAVE = 8.76
	local SPIRE_H = 1.35
	local SPIRE_RUN = 1.25
	local SPIRE_LEN = 2.55
	-- two crossed gables = four-sided steep spire silhouette
	addWedge("SpireWL", Vector3.new(SPIRE_LEN, SPIRE_H, SPIRE_RUN), Vector3.new(-SPIRE_RUN / 2, SPIRE_EAVE + SPIRE_H / 2, 0), ROOF_SLATE, Enum.Material.Slate, 90)
	addWedge("SpireWR", Vector3.new(SPIRE_LEN, SPIRE_H, SPIRE_RUN), Vector3.new(SPIRE_RUN / 2, SPIRE_EAVE + SPIRE_H / 2, 0), ROOF_SLATE, Enum.Material.Slate, -90)
	addWedge("SpireS1", Vector3.new(SPIRE_LEN, SPIRE_H, SPIRE_RUN), Vector3.new(0, SPIRE_EAVE + SPIRE_H / 2, -SPIRE_RUN / 2), ROOF_DARK, Enum.Material.Slate, 0)
	addWedge("SpireS2", Vector3.new(SPIRE_LEN, SPIRE_H, SPIRE_RUN), Vector3.new(0, SPIRE_EAVE + SPIRE_H / 2, SPIRE_RUN / 2), ROOF_DARK, Enum.Material.Slate, 180)
	local SPIRE_APEX = SPIRE_EAVE + SPIRE_H
	local beacon = addBall("CityBeacon", 0.66, Vector3.new(0, SPIRE_APEX + 0.24, 0), Color3.fromRGB(255, 224, 130), Enum.Material.Neon)
	if isCapital then
		addPart("CapitalSpire", Vector3.new(0.32, 1.5, 0.32), Vector3.new(0, SPIRE_APEX + 0.95, 0), GOLD, Enum.Material.Neon)
		addBall("CapitalFinial", 0.3, Vector3.new(0, SPIRE_APEX + 1.72, 0), GOLD, Enum.Material.Neon)
		addPart("CapitalFlag", Vector3.new(0.74, 0.4, 0.07), Vector3.new(0.42, SPIRE_APEX + 1.5, 0), FLAG_COLOR, Enum.Material.Neon)
		local beam = addPart("CapitalBeam", Vector3.new(1.0, 38, 1.0), Vector3.new(0, 19.5, 0), ownerColor, Enum.Material.Neon, 0, { Transparency = 0.5 })
		beam.CanQuery = false
		tile.capitalBeam = beam
	end
	local light = Instance.new("PointLight")
	light.Color = isNeutral and Color3.fromRGB(255, 224, 150) or Util.lightenColor(ownerColor, 0.25)
	light.Range = isCapital and 32 or 24
	light.Brightness = isCapital and 2.0 or 1.5
	light.Parent = beacon

	-- Kept high enough that unit markers standing on the city ring never cover the label.
	local anchorY = isCapital and 16.2 or 14.5
	local anchor = addPart("NameAnchor", Vector3.new(0.2, 0.2, 0.2), Vector3.new(0, anchorY, 0), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic)
	anchor.Transparency = 1
	anchor.CanQuery = false
	local bb = Instance.new("BillboardGui")
	bb.Name = "CityNameplate"
	bb.Adornee = anchor
	bb.Size = UDim2.new(0, 204, 0, 64)
	bb.MaxDistance = 800
	bb.AlwaysOnTop = false
	bb.Parent = anchor
	local frame = Instance.new("Frame")
	frame.Name = "Plate"
	frame.Size = UDim2.new(1, 0, 1, 0)
	frame.BackgroundColor3 = Color3.fromRGB(16, 28, 40)
	frame.BackgroundTransparency = 0.08
	frame.BorderSizePixel = 0
	frame.Parent = bb
	local uic = Instance.new("UICorner")
	uic.CornerRadius = UDim.new(0, 9)
	uic.Parent = frame
	local uistroke = Instance.new("UIStroke")
	uistroke.Color = isNeutral and Color3.fromRGB(168, 178, 194) or ownerColor
	uistroke.Thickness = 2
	uistroke.Transparency = 0.05
	uistroke.Parent = frame

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Name = "CityName"
	nameLbl.BackgroundTransparency = 1
	nameLbl.Position = UDim2.new(0, 8, 0, 2)
	nameLbl.Size = UDim2.new(1, -16, 0, 23)
	nameLbl.Font = Enum.Font.BuilderSansBold
	nameLbl.TextScaled = true
	nameLbl.TextColor3 = isCapital and Color3.fromRGB(255, 221, 132) or Color3.fromRGB(248, 246, 238)
	nameLbl.Text = (isCapital and "★ " or "") .. tostring(tile.cityName or "Settlement")
	nameLbl.Parent = frame

	local subLbl = Instance.new("TextLabel")
	subLbl.Name = "CityOwner"
	subLbl.BackgroundTransparency = 1
	subLbl.Position = UDim2.new(0, 8, 0, 24)
	subLbl.Size = UDim2.new(1, -16, 0, 17)
	subLbl.Font = Enum.Font.BuilderSansBold
	subLbl.TextScaled = true
	subLbl.TextColor3 = isNeutral and Color3.fromRGB(188, 198, 214) or Util.lightenColor(ownerColor, 0.35)
	if isNeutral then
		subLbl.Text = "FREE CITY"
	else
		local shielded = pd and (pd.shieldUntil or 0) > os.time()
		subLbl.Text = string.upper(tostring(pd and pd.name or "Owner")) .. (isCapital and "  ·  CAPITAL" or "  ·  SETTLEMENT")
		if shielded then subLbl.Text = subLbl.Text .. "  ·  SHIELDED" end
	end
	subLbl.Parent = frame
	tile.cityOwnerLabel = subLbl

	local defLbl = Instance.new("TextLabel")
	defLbl.Name = "CityDefense"
	defLbl.BackgroundTransparency = 1
	defLbl.Position = UDim2.new(0, 8, 0, 42)
	defLbl.Size = UDim2.new(1, -16, 0, 17)
	defLbl.Font = Enum.Font.BuilderSansBold
	defLbl.TextScaled = true
	defLbl.Text = self:cityDefenseText(tile)
	defLbl.TextColor3 = (tile.cityDefense or 0) < (tile.cityMaxDefense or 0) and Color3.fromRGB(255, 168, 130) or Color3.fromRGB(244, 226, 166)
	defLbl.Parent = frame
	tile.cityDefenseLabel = defLbl

	model.PrimaryPart = basePart
	model.Parent = folder
	tile.cityModel = model
	tile.cityPart = basePart
end

return CityModels
