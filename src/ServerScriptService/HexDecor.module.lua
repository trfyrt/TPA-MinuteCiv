-- HexDecor (ModuleScript) - arena decorations and the Mirror of Prophecy landmark
local newPart = require(script.Parent.GameUtil).makePart
local HexDecor = {}

function HexDecor.buildArenaDecor(arena, parent)
	    local old = parent:FindFirstChild("ArenaDecor")
	    if old then old:Destroy() end
	    local folder = Instance.new("Folder")
	    folder.Name = "ArenaDecor"
	    folder.Parent = parent

	    local A = arena
	    local trimColor = A.trimColor
	    local function strip(name, size, pos)
	        local p = newPart({
	            Name = name,
	            Size = size,
	            Color = trimColor,
	            Material = Enum.Material.Neon,
	            Transparency = 0.12,
	            CFrame = CFrame.new(pos),
	        })
	        p.Parent = folder
	        return p
	    end

	    local y = 0.08
	    strip("ArenaTrim_N", Vector3.new(A.halfX * 2 + 1.4, 0.12, 1.2), Vector3.new(0, y, -A.halfZ))
	    strip("ArenaTrim_S", Vector3.new(A.halfX * 2 + 1.4, 0.12, 1.2), Vector3.new(0, y, A.halfZ))
	    strip("ArenaTrim_W", Vector3.new(1.2, 0.12, A.halfZ * 2 + 1.4), Vector3.new(-A.halfX, y, 0))
	    strip("ArenaTrim_E", Vector3.new(1.2, 0.12, A.halfZ * 2 + 1.4), Vector3.new(A.halfX, y, 0))

	    local spots = {
	        Vector3.new(-A.halfX - 4, 0, -A.halfZ - 4),
	        Vector3.new(A.halfX + 4, 0, -A.halfZ - 4),
	        Vector3.new(-A.halfX - 4, 0, A.halfZ + 4),
	        Vector3.new(A.halfX + 4, 0, A.halfZ + 4),
	    }
	    for i, p in ipairs(spots) do
	        local accent = (i % 2 == 0) and Color3.fromRGB(255, 205, 90) or trimColor
	        local base = newPart({
	            Name = "PylonBase",
	            Size = Vector3.new(5.4, 1.4, 5.4),
	            Color = Color3.fromRGB(38, 54, 86),
	            Material = Enum.Material.Slate,
	            CFrame = CFrame.new(p + Vector3.new(0, 0.7, 0)),
	        })
	        base.Parent = folder
	        local col = newPart({
	            Name = "PylonColumn",
	            Size = Vector3.new(2.2, 8.6, 2.2),
	            Color = A.pillarColor,
	            Material = Enum.Material.SmoothPlastic,
	            CFrame = CFrame.new(p + Vector3.new(0, 5.6, 0)),
	        })
	        col.Parent = folder
	        local band = newPart({
	            Name = "PylonBand",
	            Size = Vector3.new(2.7, 0.5, 2.7),
	            Color = accent,
	            Material = Enum.Material.Neon,
	            Transparency = 0.1,
	            CFrame = CFrame.new(p + Vector3.new(0, 8.25, 0)),
	        })
	        band.Parent = folder
	        local crystal = newPart({
	            Name = "PylonCrystal",
	            Size = Vector3.new(2.2, 2.2, 2.2),
	            Color = accent,
	            Material = Enum.Material.Neon,
	            CFrame = CFrame.new(p + Vector3.new(0, 10.7, 0)) * CFrame.Angles(math.rad(35), math.rad(45), math.rad(35)),
	        })
	        crystal.Parent = folder
	    end
end

function HexDecor.placeMirror(map)
	    local parent = map.parent or workspace
	    local existing = parent:FindFirstChild("MirrorOfProphecy")
	    if existing then existing:Destroy() end

	    local centerTile = map.tileIndex["0:0"]
	    local basePos = (centerTile and centerTile.position or Vector3.new(0, 0, 0)) + Vector3.new(0, 0, -22)

	    local model = Instance.new("Model")
	    model.Name = "MirrorOfProphecy"

	    local frame = newPart({
	        Name = "Frame",
	        Size = Vector3.new(12, 16, 1),
	        Color = Color3.fromRGB(95, 65, 170),
	        Material = Enum.Material.Neon,
	        CFrame = CFrame.new(basePos + Vector3.new(0, 9.4, 0)),
	    })
	    frame.Parent = model

	    local glass = newPart({
	        Name = "Glass",
	        Size = Vector3.new(9, 13, 0.3),
	        Color = Color3.fromRGB(160, 220, 255),
	        Material = Enum.Material.ForceField,
	        Transparency = 0.25,
	        CFrame = CFrame.new(basePos + Vector3.new(0, 9.4, -0.7)),
	    })
	    glass.Parent = model

	    local light = Instance.new("PointLight")
	    light.Color = Color3.fromRGB(150, 120, 255)
	    light.Range = 36
	    light.Brightness = 2
	    light.Parent = frame

	    local up = Vector3.new(0, 1, 0)
	    local function addHexDais(name, radius, height, yCenter, color, material, transparency)
	        local folder = Instance.new("Folder")
	        folder.Name = name
	        folder.Parent = model

	        local apothem = radius * math.sqrt(3) / 2
	        local halfSide = radius / 2
	        local overlap = 1.004
	        local segIndex = 0

	        local function addWedge(corner, e1, l1, e2, l2)
	            segIndex += 1
	            l1 *= overlap
	            l2 *= overlap
	            local center = corner + e1 * (l1 / 2) + e2 * (l2 / 2)
	            local wedge = Instance.new("WedgePart")
	            wedge.Name = name .. "_Seg" .. tostring(segIndex)
	            wedge.Anchored = true
	            wedge.CanCollide = false
	            wedge.CastShadow = false
	            wedge.Material = material
	            wedge.Color = color
	            wedge.Transparency = transparency or 0
	            wedge.Size = Vector3.new(height, l1, l2)
	            -- Lay the wedge's triangular face flat; its right-angle corner sits at `corner`,
	            -- with legs along e1 (length l1) and e2 (length l2). Local +Y is the e1 leg and
	            -- local -Z is the e2 leg; local X (thickness) must be -up so X x Y = Z stays right-handed.
	            wedge.CFrame = CFrame.fromMatrix(basePos + Vector3.new(center.X, yCenter, center.Z), -up, e1, -e2)
	            wedge.Parent = folder
	        end

	        for i = 0, 5 do
	            local a0 = math.rad(90 + i * 60)
	            local a1 = math.rad(90 + (i + 1) * 60)
	            local v0 = Vector3.new(math.cos(a0) * radius, 0, math.sin(a0) * radius)
	            local v1 = Vector3.new(math.cos(a1) * radius, 0, math.sin(a1) * radius)
	            local m = (v0 + v1) * 0.5
	            local eSide0 = (v0 - m).Unit
	            local eIn = (-m).Unit
	            local eSide1 = (v1 - m).Unit
	            -- Two right-triangle halves per side: 12 wedge segments per hexagon layer.
	            addWedge(m, eSide0, halfSide, eIn, apothem)
	            addWedge(m, eIn, apothem, eSide1, halfSide)
	        end
	        return folder
	    end

	    -- Hexagonal pedestal under the frame (the old rectangular base is gone).
	    addHexDais("Base", 9.0, 0.70, 1.00, Color3.fromRGB(40, 28, 78), Enum.Material.Marble, 0)

	    -- Three stepped hexagonal daises. The bright rim is a full hex layer below
	    -- the inner top, so it reads as six straight edges instead of a round ring.
	    addHexDais("DaisOuter", 22.5, 0.42, 0.21, Color3.fromRGB(26, 20, 52), Enum.Material.Slate, 0)
	    addHexDais("DaisGlow", 21.9, 0.22, 0.52, Color3.fromRGB(108, 190, 255), Enum.Material.Neon, 0.05)
	    addHexDais("DaisInner", 18.6, 0.30, 0.78, Color3.fromRGB(58, 44, 112), Enum.Material.Marble, 0)

	    -- Shards sit along the six straight edges of the outer hexagon (not a circle).
	    for i = 0, 5 do
	        local a0 = math.rad(90 + i * 60)
	        local a1 = math.rad(90 + (i + 1) * 60)
	        local v0 = Vector3.new(math.cos(a0) * 22.0, 0, math.sin(a0) * 22.0)
	        local v1 = Vector3.new(math.cos(a1) * 22.0, 0, math.sin(a1) * 22.0)
	        for j = 1, 2 do
	            local p = v0:Lerp(v1, j / 3)
	            local idx = i * 2 + j
	            local h = (idx % 2 == 0) and 2.6 or 1.8
	            local shard = newPart({
	                Name = "MirrorShard",
	                Size = Vector3.new(0.65, h, 0.65),
	                Color = (idx % 2 == 0) and Color3.fromRGB(130, 205, 255) or Color3.fromRGB(185, 130, 255),
	                Material = Enum.Material.Neon,
	                Transparency = 0.05,
	                CFrame = CFrame.new(basePos + p + Vector3.new(0, 0.85 + h / 2, 0))
	                    * CFrame.Angles(math.rad(18), -math.atan2(p.Z, p.X), 0),
	            })
	            shard.Parent = model
	        end
	    end

	    local finial = newPart({
	        Name = "Finial",
	        Size = Vector3.new(2.2, 2.2, 2.2),
	        Color = Color3.fromRGB(150, 220, 255),
	        Material = Enum.Material.Neon,
	        CFrame = CFrame.new(basePos + Vector3.new(0, 19.3, 0)) * CFrame.Angles(math.rad(45), math.rad(45), 0),
	    })
	    finial.Parent = model

	    model.PrimaryPart = frame
	    model.Parent = parent
	    return model
end

return HexDecor
