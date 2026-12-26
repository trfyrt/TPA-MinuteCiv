-- BuildingModelTypes/Farm (ModuleScript) - procedural model for Farm
local function build(ctx)
    local add, addCyl, addBall, addDisc, addWedge = ctx.add, ctx.addCyl, ctx.addBall, ctx.addDisc, ctx.addWedge
    local ownerColor, level, model, tile, base, t, building, def = ctx.ownerColor, ctx.level, ctx.model, ctx.tile, ctx.base, ctx.t, ctx.building, ctx.def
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

return build
