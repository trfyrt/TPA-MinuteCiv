-- HexMap (ModuleScript) - hex grid, ground, chests & Mirror of Prophecy for Minute Civ
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HexMap = {}

HexMap.GRID_SIZE = 48
HexMap.WORLD_SEED = 20261220
HexMap.TILE_SIZE = 7
HexMap.TILE_THICKNESS = 0.6
HexMap.GROUND_TOP = 0.3

HexMap.TILE_OVERLAP = 1.003
HexMap.TILE_INSET = 0.94
HexMap.TILE_TOP_LIFT = 0.04
HexMap.TILE_OUTLINE_COLOR = Color3.fromRGB(12, 18, 34)

-- Deterministic per-tile quality (0.5x - 1.5x) so the same world seed always
-- gives the same land values without disturbing the resource RNG sequence.
local function tileQuality(row, col)
    local h = (row * 374761393 + col * 668265263) % 1000
    return 0.5 + h / 1000
end
HexMap.ResourceType = { Food = "Food", Production = "Production", Gold = "Gold", None = "None" }

HexMap.RESOURCE_CHANCES = {
    {type = "Food", chance = 0.30},
    {type = "Production", chance = 0.20},
    {type = "Gold", chance = 0.15},
    {type = "None", chance = 0.35},
}

HexMap.RESOURCE_COLORS = {
    Food = Color3.fromRGB(88, 152, 94),
    Production = Color3.fromRGB(196, 114, 64),
    Gold = Color3.fromRGB(222, 180, 80),
    None = Color3.fromRGB(74, 108, 150),
}

HexMap.ARENA = {
    halfX = 302,
    halfZ = 252,
    outerSize = 1600,
    trimColor = Color3.fromRGB(86, 188, 255),
    panelColor = Color3.fromRGB(18, 26, 42),
    pillarColor = Color3.fromRGB(34, 48, 78),
}

local hexTemplate = nil
local hexTemplateTried = false

local function buildHexTemplate()
    if hexTemplateTried then return hexTemplate end
    hexTemplateTried = true
    local saved = ReplicatedStorage:FindFirstChild("HexTileTemplate")
    if saved and saved:IsA("MeshPart") and saved.MeshId ~= "" then
        hexTemplate = saved
        return hexTemplate
    end
    warn("[MinuteCiv] HexTileTemplate missing from ReplicatedStorage - tiles will fall back to boxes")
    return nil
end

local function newPart(props)
    local p = Instance.new("Part")
    p.Anchored = true
    p.CanCollide = false
    p.CastShadow = false
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    for k, v in pairs(props or {}) do
        p[k] = v
    end
    return p
end

function HexMap:new(o)
    o = o or {}
    setmetatable(o, self)
    self.__index = self
    o.tiles = {}
    o.tileIndex = {}
    return o
end

function HexMap:createGround(parent)
    local existing = parent:FindFirstChild("GroundPlate")
    if existing then existing:Destroy() end
    local oldSea = parent:FindFirstChild("ArenaSea")
    if oldSea then oldSea:Destroy() end

    local sea = Instance.new("Part")
    sea.Name = "ArenaSea"
    sea.Size = Vector3.new(self.ARENA.outerSize, 2, self.ARENA.outerSize)
    sea.Position = Vector3.new(0, -1.8, 0)
    sea.Anchored = true
    sea.CanCollide = false
    sea.CastShadow = false
    sea.Color = Color3.fromRGB(11, 18, 32)
    sea.Material = Enum.Material.SmoothPlastic
    sea.TopSurface = Enum.SurfaceType.Smooth
    sea.BottomSurface = Enum.SurfaceType.Smooth
    sea.Parent = parent

    local plate = Instance.new("Part")
    plate.Name = "GroundPlate"
    plate.Size = Vector3.new(660, 1, 560)
    plate.Position = Vector3.new(0, -0.5, 0)
    plate.Anchored = true
    plate.CanCollide = true
    plate.Color = self.ARENA.panelColor
    plate.Material = Enum.Material.Slate
    plate.Parent = parent

    local spawn = parent:FindFirstChild("SpawnLocation")
    if spawn then spawn:Destroy() end
    local sl = Instance.new("SpawnLocation")
    sl.Name = "SpawnLocation"
    sl.Size = Vector3.new(10, 0.2, 10)
    sl.Position = Vector3.new(0, 0.05, 0)
    sl.Anchored = true
    sl.CanCollide = false
    sl.Transparency = 0.55
    sl.Color = Color3.fromRGB(86, 188, 255)
    sl.Material = Enum.Material.Neon
    sl.Neutral = true
    sl.Duration = 0
    sl.Parent = parent
    return plate
end


function HexMap:buildArenaDecor(parent)
    local old = parent:FindFirstChild("ArenaDecor")
    if old then old:Destroy() end
    local folder = Instance.new("Folder")
    folder.Name = "ArenaDecor"
    folder.Parent = parent

    local A = self.ARENA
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


function HexMap:generate(parent)
    parent = parent or workspace
    local map = HexMap:new()
    local s = self.TILE_SIZE
    local dx = math.sqrt(3) * s
    local dz = 1.5 * s
    local half = math.floor(self.GRID_SIZE / 2)
    local minRow, maxRow = -half, half - 1
    local minCol, maxCol = -half, half - 1

    local existing = parent:FindFirstChild("HexGrid")
    if existing then existing:Destroy() end
    for _, legacyName in ipairs({ "Baseplate", "Leaders" }) do
        local legacy = parent:FindFirstChild(legacyName)
        if legacy then legacy:Destroy() end
    end
    local stray = parent:FindFirstChild("Part")
    if stray and stray:IsA("BasePart") and stray.Size == Vector3.new(4, 1.2, 2) then
        stray:Destroy()
    end

    self:createGround(parent)

    local folder = Instance.new("Folder")
    folder.Name = "HexGrid"
    folder.Parent = parent

    local template = buildHexTemplate()
    map.usingHexMesh = template ~= nil

    for row = minRow, maxRow do
        for col = minCol, maxCol do
            local offset = 0
            if row % 2 == 1 then offset = dx / 2 end
            local x = col * dx + offset
            local z = row * dz

            local hexPart
            local useMesh = template ~= nil and template:IsA("MeshPart")
            local ov = self.TILE_OVERLAP or 1.003
            local inset = self.TILE_INSET or 0.94
            local lift = self.TILE_TOP_LIFT or 0.04
            if useMesh then
                -- One mesh per tile: the inset top tile over the dark ground
                -- plate already reads as a hex outline, so the full-size
                -- underlay mesh is not needed.
                hexPart = template:Clone()
                hexPart.Name = "Hex_" .. row .. "_" .. col
                hexPart.Size = Vector3.new(2 * s * ov * inset, self.TILE_THICKNESS, dx * ov * inset)
                hexPart.CFrame = CFrame.new(x, lift, z) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(math.rad(180), 0, 0)
                hexPart.Anchored = true
                hexPart.CanCollide = false
                hexPart.CanQuery = true
                hexPart.CastShadow = false
                hexPart.Material = Enum.Material.SmoothPlastic
                hexPart.Color = Color3.fromRGB(70, 130, 180)
                hexPart.Parent = folder
            else
                hexPart = Instance.new("Part")
                hexPart.Name = "Hex_" .. row .. "_" .. col
                hexPart.Size = Vector3.new(dx * inset, 0.55, 2 * s * inset)
                hexPart.Position = Vector3.new(x, 0.02, z)
                hexPart.Anchored = true
                hexPart.CanCollide = false
                hexPart.CanQuery = true
                hexPart.CastShadow = false
                hexPart.Material = Enum.Material.SmoothPlastic
                hexPart.Color = Color3.fromRGB(70, 130, 180)
                hexPart.Parent = folder
            end

            local key = row .. ":" .. col
            hexPart:SetAttribute("TileKey", key)
            hexPart:SetAttribute("Row", row)
            hexPart:SetAttribute("Col", col)

            local tile = {
                row = row,
                col = col,
                key = key,
                position = Vector3.new(x, 0, z),
                part = hexPart,
                yieldMult = tileQuality(row, col),
                resource = "None",
                baseResource = "None",
                owner = nil,
                settlementId = nil,
                building = nil,
                isCity = false,
                cityOwner = nil,
                chest = nil,
            }
            table.insert(map.tiles, tile)
            map.tileIndex[key] = tile
        end
    end

    self:assignResources(map)
    self:buildArenaDecor(parent)
    return map
end

function HexMap:assignResources(map)
    -- Deterministic home-region resource layout so every parallel world shard
    -- and every returning player sees the same 48x48 map coordinates.
    -- Each tile rolls 1-3 distinct resource types (55% / 30% / 15%).
    local rng = Random.new(self.WORLD_SEED or 20261220)
    local pool = { "Food", "Production", "Gold" }
    for _, tile in ipairs(map.tiles) do
        local roll = rng:NextNumber()
        local count = roll < 0.55 and 1 or (roll < 0.85 and 2 or 3)
        local shuffled = { pool[1], pool[2], pool[3] }
        for i = #shuffled, 2, -1 do
            local j = rng:NextInteger(1, i)
            shuffled[i], shuffled[j] = shuffled[j], shuffled[i]
        end
        local resources = {}
        local cr, cg, cb = 0, 0, 0
        for i = 1, count do
            resources[i] = shuffled[i]
            local rc = self.RESOURCE_COLORS[shuffled[i]] or self.RESOURCE_COLORS.None
            cr += rc.R
            cg += rc.G
            cb += rc.B
        end
        tile.resources = resources
        tile.resource = resources[1]
        tile.baseResource = tile.resource
        tile.baseColor = Color3.new(cr / count, cg / count, cb / count)
        tile.part.Color = tile.baseColor
        tile.part:SetAttribute("Resource", tile.resource)
        tile.part:SetAttribute("Resources", table.concat(resources, ","))
        tile.part:SetAttribute("BaseColor", tile.baseColor)
    end
end

function HexMap:buildChest(tile, parent)
    local model = Instance.new("Model")
    model.Name = "Chest"
    model:SetAttribute("TileKey", tile.key)

    local OAK = Color3.fromRGB(128, 86, 50)
    local OAKD = Color3.fromRGB(74, 48, 30)
    local BRASS = Color3.fromRGB(208, 160, 72)
    local GOLD = Color3.fromRGB(247, 206, 96)
    local IRON = Color3.fromRGB(52, 50, 58)
    local STONE = Color3.fromRGB(86, 80, 72)
    local MOSS = Color3.fromRGB(88, 118, 76)
    local GEM = Color3.fromRGB(255, 176, 70)
    local function place(nm, sz, x, y, z, col, mat, rot, props)
        local cf = CFrame.new(tile.position + Vector3.new(x, y, z))
        if rot then cf = cf * rot end
        local data = { Name = nm, Size = sz, Color = col, Material = mat, CFrame = cf }
        if props then for k, v in pairs(props) do data[k] = v end end
        local p = newPart(data)
        p.Parent = model
        return p
    end
    local function P(nm, sz, x, y, z, col, mat)
        return place(nm, sz, x, y, z, col, mat, nil, nil)
    end
    local function CY(nm, thick, dia, x, y, z, col, mat, yaw)
        return place(nm, Vector3.new(thick, dia, dia), x, y, z, col, mat, yaw and CFrame.Angles(0, math.rad(yaw), 0) or nil, { Shape = Enum.PartType.Cylinder })
    end
    local function BL(nm, d, x, y, z, col, mat)
        return place(nm, Vector3.new(d, d, d), x, y, z, col, mat, nil, { Shape = Enum.PartType.Ball })
    end

    -- stone plinth + oak body with dark corner posts, iron-wood frame + brass bands
    P("Plinth", Vector3.new(3.34, 0.22, 2.34), 0, 0.81, 0, STONE, Enum.Material.Concrete)
    local base = P("Base", Vector3.new(2.90, 1.24, 1.98), 0, 1.54, 0, OAK, Enum.Material.WoodPlanks)
    P("BaseFoot", Vector3.new(3.02, 0.14, 2.10), 0, 0.99, 0, OAKD, Enum.Material.Wood)
    P("BaseRim", Vector3.new(3.06, 0.14, 2.14), 0, 2.10, 0, OAKD, Enum.Material.Wood)
    for _, sx in ipairs({ -1, 1 }) do
        for _, sz in ipairs({ -1, 1 }) do
            P("Post", Vector3.new(0.20, 1.28, 0.20), sx * 1.41, 1.54, sz * 0.95, OAKD, Enum.Material.Wood)
            for _, gy in ipairs({ 1.32, 1.78 }) do
                P("Groove", Vector3.new(2.60, 0.04, 0.04), 0, gy, sz * 0.995, OAKD, Enum.Material.Wood)
            end
        end
    end
    for _, bx in ipairs({ -0.86, 0.86 }) do
        for _, sz in ipairs({ -1, 1 }) do
            P("Band", Vector3.new(0.22, 1.26, 0.06), bx, 1.54, sz * 1.015, BRASS, Enum.Material.Metal)
        end
        for _, sy in ipairs({ 1.06, 2.02 }) do
            BL("Stud", 0.11, bx, sy, 1.08, GOLD, Enum.Material.Metal)
        end
    end
    -- brass end medallions on the body (carry bosses)
    for _, sx in ipairs({ -1, 1 }) do
        CY("Boss", 0.10, 0.36, sx * 1.50, 1.62, 0, BRASS, Enum.Material.Metal)
        CY("BossPin", 0.08, 0.16, sx * 1.57, 1.62, 0, GOLD, Enum.Material.Metal)
    end
    -- barrel-vault lid with brass hoops, medallion caps and glowing cap gems
    place("Lid", Vector3.new(3.02, 2.02, 2.02), 0, 2.14, 0, OAK, Enum.Material.WoodPlanks, nil, { Shape = Enum.PartType.Cylinder })
    for _, sx in ipairs({ -1, 1 }) do
        CY("LidCap", 0.10, 1.10, sx * 1.52, 2.14, 0, BRASS, Enum.Material.Metal)
        CY("CapGem", 0.10, 0.36, sx * 1.59, 2.14, 0, GEM, Enum.Material.Neon)
    end
    for _, hx in ipairs({ -1.0, 0, 1.0 }) do
        CY("Hoop", 0.16, 2.10, hx, 2.14, 0, BRASS, Enum.Material.Metal)
    end
    -- arcane lock on the front hoop: gold ring + glowing orb
    CY("LockRing", 0.12, 0.64, 0, 2.14, 1.06, GOLD, Enum.Material.Metal, 90)
    BL("LockOrb", 0.34, 0, 2.14, 1.11, GEM, Enum.Material.Neon)
    -- brass hasp plate with dark inset, gold keyhole + iron slot
    P("LockPlate", Vector3.new(0.58, 0.66, 0.10), 0, 1.72, 1.03, BRASS, Enum.Material.Metal)
    P("LockInset", Vector3.new(0.38, 0.46, 0.06), 0, 1.72, 1.08, IRON, Enum.Material.Metal)
    BL("KeyTop", 0.14, 0, 1.82, 1.13, GOLD, Enum.Material.Metal)
    P("KeySlot", Vector3.new(0.09, 0.18, 0.05), 0, 1.65, 1.135, Color3.fromRGB(16, 14, 18), Enum.Material.Metal)
    -- glowing arcane runes flanking the lock + mossy patches
    for _, sx in ipairs({ -1, 1 }) do
        P("Rune", Vector3.new(0.07, 0.24, 0.04), sx * 0.60, 1.42, 1.0, GEM, Enum.Material.Neon)
        P("RuneDot", Vector3.new(0.09, 0.09, 0.04), sx * 0.60, 1.64, 1.0, GEM, Enum.Material.Neon)
    end
    P("MossA", Vector3.new(0.46, 0.06, 0.20), -1.28, 0.94, 1.10, MOSS, Enum.Material.Grass)
    P("MossB", Vector3.new(0.34, 0.06, 0.24), 1.32, 0.94, -1.10, MOSS, Enum.Material.Grass)
    P("MossC", Vector3.new(0.44, 0.05, 0.28), -1.12, 3.16, 0.06, MOSS, Enum.Material.Grass)

    model.PrimaryPart = base
    model.Parent = parent
    return model
end

function HexMap:spawnChests(map, count, parent)
    local chests = {}
    local candidates = {}
    local mirrorPos = Vector3.new(0, 0, -22)
    for _, t in ipairs(map.tiles) do
        if not t.isCity and t.owner == nil and (t.position - mirrorPos).Magnitude > 42 then
            table.insert(candidates, t)
        end
    end
    if #candidates == 0 then return chests end

    local placed = 0
    local attempts = 0
    while placed < count and attempts < count * 120 do
        attempts += 1
        local t = candidates[math.random(#candidates)]
        if not t.chest then
            local ok = true
            for _, other in ipairs(chests) do
                if (other.tile.position - t.position).Magnitude < 40 then
                    ok = false
                    break
                end
            end
            if ok then
                local chest = { tile = t, opened = false, model = self:buildChest(t, parent) }
                t.chest = chest
                table.insert(chests, chest)
                placed += 1
            end
        end
    end
    return chests
end

function HexMap:placeMirror(map)
    local existing = workspace:FindFirstChild("MirrorOfProphecy")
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
    model.Parent = workspace
    return model
end

function HexMap:getTile(map, row, col)
    return map.tileIndex[row .. ":" .. col]
end

function HexMap:getAllTiles(map)
    return map.tiles
end

return HexMap
