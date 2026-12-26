-- UnitModels (ModuleScript) - procedural Settler, Scout and Warrior models
local UnitModels = {}

local function mk(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props or {}) do p[k] = v end
	return p
end

local function shade(c, f)
	return Color3.new(math.clamp(c.R * f, 0, 1), math.clamp(c.G * f, 0, 1), math.clamp(c.B * f, 0, 1))
end

local function tint(c, t)
	return Color3.new(c.R + (1 - c.R) * t, c.G + (1 - c.G) * t, c.B + (1 - c.B) * t)
end

local function P(parent, nm, size, x, y, z, col, mat, rot)
	local cf = CFrame.new(x, y, z)
	if rot then cf = cf * rot end
	local p = mk({ Name = nm, Size = size, Color = col, Material = mat, CFrame = cf })
	p.Parent = parent
	return p
end

local function Ball(parent, nm, dia, x, y, z, col, mat)
	local p = mk({ Name = nm, Size = Vector3.new(dia, dia, dia), Color = col, Material = mat, CFrame = CFrame.new(x, y, z), Shape = Enum.PartType.Ball })
	p.Parent = parent
	return p
end

local function CR(parent, nm, len, dia, x, y, z, col, mat, rot)
	local cf = CFrame.new(x, y, z)
	if rot then cf = cf * rot end
	local p = mk({ Name = nm, Size = Vector3.new(len, dia, dia), Color = col, Material = mat, CFrame = cf, Shape = Enum.PartType.Cylinder })
	p.Parent = parent
	return p
end

-- Named by the axis they rotate around.
local ROT_ABOUT_Z = CFrame.Angles(0, 0, math.rad(90))
local ROT_ABOUT_Y = CFrame.Angles(0, math.rad(90), 0)

local function buildSettler(model, color)
	local COL = color
	local COL_D = shade(color, 0.62)
	local SKIN = Color3.fromRGB(232, 198, 164)
	local LINEN = Color3.fromRGB(212, 198, 168)
	local LEATH = Color3.fromRGB(96, 66, 42)
	local LEATH_D = Color3.fromRGB(64, 44, 30)
	local WOOD = Color3.fromRGB(124, 84, 48)
	local GOLD = Color3.fromRGB(238, 196, 92)
	local STRW = Color3.fromRGB(190, 166, 112)
	local HAIR = Color3.fromRGB(92, 62, 40)
	local DARK = Color3.fromRGB(36, 30, 26)
	local F = Enum.Material.Fabric
	local S = Enum.Material.SmoothPlastic
	local W = Enum.Material.Wood
	local M = Enum.Material.Metal
	for _, sx in ipairs({ -1, 1 }) do
		P(model, "Boot", Vector3.new(0.62, 0.56, 0.96), sx * 0.46, -1.42, -0.06, LEATH_D, S)
		P(model, "Sleeve", Vector3.new(0.52, 1.28, 0.66), sx * 1.20, 0.06, 0, LINEN, F)
		P(model, "Cuff", Vector3.new(0.56, 0.18, 0.70), sx * 1.22, -0.50, 0, COL_D, F)
		Ball(model, "Hand", 0.42, sx * 1.24, -0.74, 0, SKIN, S)
	end
	P(model, "Hem", Vector3.new(1.86, 0.52, 1.30), 0, -0.82, 0, LINEN, F)
	local body = P(model, "Body", Vector3.new(2.00, 1.90, 1.36), 0, 0, 0, COL, F)
	P(model, "Belt", Vector3.new(2.08, 0.24, 1.44), 0, -0.50, 0, LEATH, S)
	P(model, "Buckle", Vector3.new(0.36, 0.28, 0.10), 0, -0.50, -0.74, GOLD, M)
	P(model, "Cape", Vector3.new(1.70, 1.55, 0.14), 0, -0.10, 0.78, COL_D, F)
	Ball(model, "Head", 1.36, 0, 1.56, 0, SKIN, S)
	for _, sx in ipairs({ -1, 1 }) do
		Ball(model, "Eye", 0.14, sx * 0.24, 1.64, -0.645, DARK, S)
	end
	P(model, "Beard", Vector3.new(0.58, 0.34, 0.26), 0, 1.20, -0.52, HAIR, S)
	Ball(model, "Hair", 1.42, 0, 1.64, 0.10, HAIR, S)
	CR(model, "HatBrim", 0.14, 2.06, 0, 2.30, 0, STRW, F, ROT_ABOUT_Z)
	CR(model, "HatCrown", 0.66, 1.26, 0, 2.66, 0, STRW, F, ROT_ABOUT_Z)
	CR(model, "HatBand", 0.17, 1.31, 0, 2.48, 0, COL_D, F, ROT_ABOUT_Z)
	-- tall banner pole with hanging faction pennant
	CR(model, "Pole", 5.00, 0.20, 1.50, 1.55, 0.10, WOOD, W, ROT_ABOUT_Z)
	CR(model, "Ferrule", 0.22, 0.26, 1.50, -0.88, 0.10, GOLD, M, ROT_ABOUT_Z)
	Ball(model, "Finial", 0.36, 1.50, 4.17, 0.10, GOLD, M)
	CR(model, "Crossbar", 1.50, 0.14, 2.22, 3.55, 0.10, WOOD, W)
	P(model, "Banner", Vector3.new(1.34, 1.60, 0.08), 2.20, 2.72, 0.10, COL, F)
	P(model, "Fringe", Vector3.new(1.34, 0.14, 0.10), 2.20, 1.88, 0.10, GOLD, M)
	P(model, "Emblem", Vector3.new(0.44, 0.44, 0.07), 2.20, 2.80, 0.045, GOLD, M, CFrame.Angles(0, 0, math.rad(45)))
	CR(model, "EmblemDot", 0.10, 0.22, 2.20, 2.80, 0.025, GOLD, M, ROT_ABOUT_Y)
	return body
end

local function buildScout(model, color)
	local COL = color
	local COL_D = shade(color, 0.62)
	local COL_L = tint(color, 0.35)
	local SKIN = Color3.fromRGB(232, 198, 164)
	local LEATH_D = Color3.fromRGB(58, 40, 28)
	local WOOD = Color3.fromRGB(118, 80, 48)
	local GOLD = Color3.fromRGB(238, 196, 92)
	local CREAM = Color3.fromRGB(230, 220, 196)
	local DARK = Color3.fromRGB(24, 22, 28)
	local F = Enum.Material.Fabric
	local S = Enum.Material.SmoothPlastic
	local W = Enum.Material.Wood
	local M = Enum.Material.Metal
	for _, sx in ipairs({ -1, 1 }) do
		P(model, "Boot", Vector3.new(0.52, 0.62, 0.72), sx * 0.40, -1.09, -0.08, LEATH_D, S)
		P(model, "Sleeve", Vector3.new(0.38, 1.12, 0.46), sx * 0.96, 0.02, 0.02, COL_D, F)
		Ball(model, "Hand", 0.30, sx * 0.96, -0.56, 0.02, SKIN, S)
	end
	P(model, "Hem", Vector3.new(1.60, 0.42, 1.16), 0, -0.66, 0, COL_D, F)
	local body = P(model, "Body", Vector3.new(1.55, 1.50, 1.12), 0, 0, 0, COL, F)
	P(model, "Belt", Vector3.new(1.62, 0.18, 1.18), 0, -0.36, 0, LEATH_D, S)
	P(model, "Buckle", Vector3.new(0.26, 0.20, 0.08), 0, -0.36, -0.60, GOLD, M)
	P(model, "Strap", Vector3.new(0.20, 1.75, 0.10), 0, 0.05, -0.58, LEATH_D, S, CFrame.Angles(0, 0, math.rad(34)))
	Ball(model, "StrapClasp", 0.18, 0, 0.05, -0.63, GOLD, M)
	P(model, "Cape", Vector3.new(1.42, 1.55, 0.12), 0, -0.12, 0.66, COL_D, F)
	Ball(model, "Clasp", 0.20, 0, 0.60, -0.55, GOLD, M)
	Ball(model, "Head", 1.12, 0, 1.20, -0.18, SKIN, S)
	for _, sx in ipairs({ -1, 1 }) do
		Ball(model, "Eye", 0.11, sx * 0.20, 1.28, -0.69, DARK, S)
	end
	P(model, "Mask", Vector3.new(0.70, 0.28, 0.22), 0, 1.06, -0.66, COL_D, F)
	Ball(model, "Hood", 1.42, 0, 1.28, 0.10, COL, F)
	P(model, "Feather", Vector3.new(0.14, 0.95, 0.32), 0.34, 1.80, 0.05, CREAM, F, CFrame.Angles(0, 0, math.rad(-24)))
	-- quiver on back with two fletched arrows
	local QROT = CFrame.Angles(0, 0, math.rad(74))
	CR(model, "Quiver", 1.30, 0.46, 0.45, 0.45, 0.88, WOOD, W, QROT)
	CR(model, "QuiverRim", 0.15, 0.54, 0.63, 1.075, 0.88, GOLD, M, QROT)
	CR(model, "Arrow1", 0.95, 0.09, 0.56, 1.34, 0.80, WOOD, W, QROT)
	CR(model, "Arrow2", 0.95, 0.09, 0.64, 1.34, 0.97, WOOD, W, QROT)
	P(model, "Fletch1", Vector3.new(0.18, 0.30, 0.16), 0.66, 1.78, 0.80, CREAM, F, QROT)
	P(model, "Fletch2", Vector3.new(0.18, 0.30, 0.16), 0.74, 1.78, 0.97, COL_L, F, QROT)
	return body
end

local function buildWarrior(model, color)
	local COL = color
	local COL_D = shade(color, 0.60)
	local COL_L = tint(color, 0.25)
	local STEEL = Color3.fromRGB(150, 156, 168)
	local STEEL_L = Color3.fromRGB(196, 202, 212)
	local STEEL_D = Color3.fromRGB(92, 96, 108)
	local IRON_D = Color3.fromRGB(58, 40, 28)
	local GOLD = Color3.fromRGB(238, 196, 92)
	local DARK = Color3.fromRGB(22, 20, 24)
	local F = Enum.Material.Fabric
	local S = Enum.Material.SmoothPlastic
	local M = Enum.Material.Metal
	local N = Enum.Material.Neon
	for _, sx in ipairs({ -1, 1 }) do
		P(model, "Boot", Vector3.new(0.76, 0.46, 1.06), sx * 0.54, -1.97, -0.10, STEEL_D, M)
		P(model, "Greave", Vector3.new(0.68, 0.95, 0.78), sx * 0.54, -1.68, 0, STEEL, M)
		Ball(model, "Pauldron", 1.02, sx * 1.28, 0.94, 0, STEEL, M)
		Ball(model, "PauldronStud", 0.22, sx * 1.28, 1.42, 0, GOLD, M)
		P(model, "Arm", Vector3.new(0.64, 1.35, 0.72), sx * 1.30, 0.02, 0, STEEL_D, M)
		Ball(model, "Gauntlet", 0.62, sx * 1.30, -0.82, -0.04, STEEL_D, M)
	end
	P(model, "Tasset", Vector3.new(2.05, 0.78, 1.36), 0, -0.98, 0, STEEL_D, M)
	P(model, "TabardHem", Vector3.new(1.00, 0.95, 0.10), 0, -1.00, -0.73, COL, F)
	P(model, "TabardTrim", Vector3.new(1.04, 0.12, 0.11), 0, -1.42, -0.73, GOLD, M)
	local body = P(model, "Body", Vector3.new(2.35, 1.85, 1.55), 0, 0, 0, COL, F)
	CR(model, "EmblemRing", 0.10, 0.66, 0, 0.22, -0.80, GOLD, M, ROT_ABOUT_Y)
	Ball(model, "EmblemGem", 0.26, 0, 0.22, -0.87, COL_L, N)
	P(model, "Belt", Vector3.new(2.45, 0.28, 1.64), 0, -0.72, 0, IRON_D, S)
	P(model, "Buckle", Vector3.new(0.42, 0.32, 0.12), 0, -0.72, -0.85, GOLD, M)
	P(model, "Cape", Vector3.new(1.98, 2.55, 0.16), 0, 0.05, 0.92, COL_D, F)
	CR(model, "Gorget", 0.34, 1.16, 0, 1.02, 0, STEEL_D, M, ROT_ABOUT_Z)
	CR(model, "Helm", 1.42, 1.36, 0, 1.78, 0, STEEL, M, ROT_ABOUT_Z)
	CR(model, "HelmCap", 0.16, 1.44, 0, 2.50, 0, GOLD, M, ROT_ABOUT_Z)
	P(model, "Visor", Vector3.new(1.10, 0.22, 0.18), 0, 1.98, -0.64, DARK, S)
	CR(model, "BrowBand", 0.18, 1.40, 0, 2.36, 0, GOLD, M, ROT_ABOUT_Z)
	for _, pz in ipairs({ -0.45, 0, 0.45 }) do
		Ball(model, "Plume", 0.62, 0, 2.86, pz, COL, F)
	end
	-- kite shield on left arm (owner color face, gold rim, boss + glow gem)
	local DROT = CFrame.Angles(0, 0, math.rad(45))
	P(model, "ShieldRim", Vector3.new(1.26, 1.26, 0.12), -1.42, -0.05, -1.00, GOLD, M, DROT)
	P(model, "ShieldFace", Vector3.new(1.10, 1.10, 0.16), -1.42, -0.05, -1.04, COL, F, DROT)
	Ball(model, "ShieldBoss", 0.40, -1.42, -0.05, -1.14, GOLD, M)
	Ball(model, "ShieldGem", 0.22, -1.42, -0.05, -1.26, COL_L, N)
	-- upright broadsword in right hand
	P(model, "Blade", Vector3.new(0.34, 2.00, 0.14), 1.74, 1.06, -0.52, STEEL_L, M)
	P(model, "BladeTip", Vector3.new(0.24, 0.24, 0.14), 1.74, 2.14, -0.52, STEEL_L, M, DROT)
	P(model, "Guard", Vector3.new(1.15, 0.22, 0.28), 1.74, 0.0, -0.52, GOLD, M)
	CR(model, "Grip", 0.86, 0.24, 1.74, -0.48, -0.52, IRON_D, S, ROT_ABOUT_Z)
	Ball(model, "Pommel", 0.32, 1.74, -0.96, -0.52, GOLD, M)
	return body
end

function UnitModels.build(kind, color)
	local model = Instance.new("Model")
	model.Name = "Unit_" .. kind
	local body
	if kind == "settler" then
		body = buildSettler(model, color)
	elseif kind == "scout" then
		body = buildScout(model, color)
	elseif kind == "warrior" then
		body = buildWarrior(model, color)
	else
		error("UnitModels.build: unknown unit kind " .. tostring(kind))
	end
	local hitbox = mk({
		Name = "Hitbox",
		Size = Vector3.new(11, 9, 11),
		Color = Color3.new(1, 1, 1),
		Material = Enum.Material.SmoothPlastic,
		CFrame = CFrame.new(0, 3, 0),
		Transparency = 1,
		CanTouch = false,
	})
	hitbox.Parent = model
	model.PrimaryPart = body
	return model
end

return UnitModels
