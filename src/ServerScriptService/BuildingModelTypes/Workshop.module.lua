-- BuildingModelTypes/Workshop (ModuleScript) - procedural model for Workshop
local function build(ctx)
    local add, addCyl, addBall, addDisc, addWedge = ctx.add, ctx.addCyl, ctx.addBall, ctx.addDisc, ctx.addWedge
    local ownerColor, level, model, tile, base, t, building, def = ctx.ownerColor, ctx.level, ctx.model, ctx.tile, ctx.base, ctx.t, ctx.building, ctx.def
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

return build
