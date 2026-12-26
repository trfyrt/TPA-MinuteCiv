-- Game (ModuleScript) - Minute Civ persistent tycoon world core
local SSS = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local HexMap = require(SSS:WaitForChild("HexMap"))
local TechTree = require(SSS:WaitForChild("TechTree"))
local LeaderGacha = require(SSS:WaitForChild("LeaderGacha"))
local Buildings = require(SSS:WaitForChild("Buildings"))
local Persistence = require(SSS:WaitForChild("Persistence"))

local Game = {}

Game.map = nil
Game.playerData = {}       -- [ownerId string] = pd (online + offline bases)
Game.neutralCities = {}
Game.chests = {}
Game.events = {}
Game.matchActive = true
Game.cityCounter = 0
Game.unitCounter = 0
Game.cityNameIndex = 0
Game.construction = {}     -- [tileKey] = { model, label, job }

Game.UNIT_REST_SECONDS = 6
Game.ENERGY_MAX = 100
Game.PROPHECY_COST = { mid = 20, endgame = 40 }
Game.MIRROR_COOLDOWN = 24 * 3600
Game.CHEST_COUNT = 12
Game.CHEST_RESPAWN_MIN = 6 * 3600
Game.CHEST_RESPAWN_MAX = 12 * 3600

Game.STORAGE_BASE = 400
Game.STORAGE_STOREHOUSE = 150
Game.OFFLINE_CAP = 8 * 3600
Game.SHIELD_SECONDS = 24 * 3600
Game.PASSIVE_RESEARCH = 1 -- base RP/min every kingdom earns without any Library
Game.NEW_KINGDOM_SHIELD = 24 * 3600
Game.CAPTURE_DAMAGE_SECONDS = 30 * 60
Game.DAMAGE_OUTPUT_MULT = 0.5
Game.RESPAWN_SECONDS = 60
Game.UNIT_CAP = 30
Game.MAX_SETTLEMENTS = 3
Game.TRAIN_QUEUE_MAX = 5
Game.SETTLEMENT_MIN_DIST = 5
Game.NEUTRAL_MIN_DIST = 4
Game.LOOT_RATE = 0.25
Game.LOOT_CAP = { Food = 150, Production = 100, Gold = 100 }
Game.START_RESOURCES = { Food = 200, Production = 100, Gold = 200 }
Game.TOWN_HALL_BASE_RATE = 1 -- base resource rate per Town Hall (Food/Prod/Gold per min)
Game.NEUTRAL_CITY_COUNT = 10
Game.NEUTRAL_DEF = 12
Game.NEUTRAL_EXPAND_SECONDS = 600 -- NPC cities claim one tile every 10 minutes
Game.NEUTRAL_CLAIM_CAP = 12 -- legacy cap for old neutral claims (bots now use Town Hall caps)
Game.NPC_AI_SECONDS = 30 -- how often each NPC kingdom thinks
Game.NPC_OUTPOST_COOLDOWN = 1800
Game.NPC_RAID_COOLDOWN = 900
Game.NPC_LEASH = 5
Game.NPC_SIGHT = 4
Game.CHEST_RESOURCE_REWARD = 20 -- chest gives this much of your lowest-stock resource

Game.CITY_NAMES = {
	"Aurelia", "Riverton", "Oakvale", "Kestrel", "Highwater", "Redcliff",
	"Sunspire", "Emberfall", "Dawnhold", "Mistford", "Ironhaven", "Goldcrest",
	"Thornwick", "Silverbrook", "Cindervale", "Northwatch", "Larkspur", "Stormgate",
	"Brightwater", "Fallowfield", "Greymoor", "Hollowmere", "Ashford", "Windmere",
}

Game.PLAYER_COLORS = {
	Color3.fromRGB(225, 65, 65),
	Color3.fromRGB(70, 125, 235),
	Color3.fromRGB(65, 205, 105),
	Color3.fromRGB(235, 200, 60),
	Color3.fromRGB(180, 90, 225),
	Color3.fromRGB(60, 200, 205),
	Color3.fromRGB(240, 130, 60),
	Color3.fromRGB(235, 105, 165),
}

Game.UNIT_TYPES = {
	settler = { name = "Settler", food = 40, prod = 30, hp = 10, attack = 0, moves = 1 },
	scout   = { name = "Scout", food = 20, prod = 15, hp = 12, attack = 2, moves = 3 },
	warrior = { name = "Warrior", food = 30, prod = 25, hp = 25, attack = 6, moves = 2 },
}
Game.UNIT_MOVE_CAPS = { settler = 1, scout = 3, warrior = 2 }
-- Fog of war sight radii (in hexes). Explored tiles stay remembered forever;
-- only tiles currently within sight render at full color.
Game.UNIT_SIGHT = { settler = 1, scout = 3, warrior = 1 }
Game.SETTLEMENT_SIGHT = 2
Game.UNIT_ORDER = { "settler", "scout", "warrior" }
Game.BARRACKS_TIME = { scout = 90, settler = 180, warrior = 240 }

-- Territory expansion: settlements grow one tile at a time (every few turns,
-- or instantly for Gold) and the Town Hall level caps the claimed tiles.
Game.EXPAND_TURNS = 5
Game.EXPAND_CAP = { [1] = 12, [2] = 19, [3] = 37 }
Game.EXPAND_GOLD_BASE = 40
Game.EXPAND_GOLD_STEP = 15

-- Every owned tile contributes to its city by resource type. Quality varies
-- per tile (HexMap assigns tile.yieldMult), so the same tile can be a great
-- Food tile and a mediocre Gold tile.
Game.TILE_YIELDS = {
	Food = { food = 0.4 },
	Production = { production = 0.3 },
	Gold = { gold = 0.3 },
	None = {},
}

-- Real-time claim growth (works while AFK) and the prestige layer.
Game.EXPAND_SECONDS = 300
Game.PRESTIGE_MIN_EARNED = 500
Game.PRESTIGE_BONUS_PER_POINT = 0.05

local function makePart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props or {}) do p[k] = v end
	return p
end

local function lightenColor(color, amount)
	amount = amount or 0.35
	return Color3.new(
		color.R + (1 - color.R) * amount,
		color.G + (1 - color.G) * amount,
		color.B + (1 - color.B) * amount
	)
end

local function hasTech(pd, id)
	return pd ~= nil and pd.techs ~= nil and pd.techs[id] == true
end

-- Number of completed marks at the start of an upgrade branch (MK I..III).
local function branchTier(pd, branch)
	local n = 0
	for _, id in ipairs((TechTree.BRANCHES and TechTree.BRANCHES[branch]) or {}) do
		if hasTech(pd, id) then n += 1 else break end
	end
	return n
end

local function charHas(pd, key)
	if not pd or not pd.chars then return false end
	for _, slot in ipairs({ "starter", "mid", "endgame" }) do
		local id = pd.chars[slot]
		if id then
			local data = LeaderGacha:charData(id)
			if data and data.passiveKey == key then return true end
		end
	end
	return false
end

function Game:addEvent(text)
	table.insert(self.events, tostring(text))
	while #self.events > 24 do table.remove(self.events, 1) end
end

function Game:ownerId(playerOrId)
	if type(playerOrId) == "string" then return playerOrId end
	if type(playerOrId) == "number" then return tostring(playerOrId) end
	if playerOrId and playerOrId.UserId then return tostring(playerOrId.UserId) end
	return tostring(playerOrId)
end

function Game:getData(playerOrId)
	return self.playerData[self:ownerId(playerOrId)]
end

function Game:colorForId(ownerId)
	local n = tonumber(ownerId) or 0
	return self.PLAYER_COLORS[(math.abs(n) % #self.PLAYER_COLORS) + 1]
end

function Game:init(active)
	self.map = HexMap:generate(workspace)
	self.playerData = {}
	self.neutralCities = {}
	self.botPds = {}
	self.chests = {}
	self.events = {}
	self.construction = {}
	self.cityCounter = 0
	self.unitCounter = 0
	self.cityNameIndex = 0
	self.matchActive = active ~= false

	for _, name in ipairs({ "Units", "Cities", "Chests", "Heroes", "Buildings" }) do
		local old = workspace:FindFirstChild(name)
		if old then old:Destroy() end
		local folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = workspace
		if name == "Units" then self.unitsFolder = folder
		elseif name == "Cities" then self.citiesFolder = folder
		elseif name == "Chests" then self.chestsFolder = folder
		elseif name == "Buildings" then self.buildingsFolder = folder end
	end

	if self.matchActive then
		self:spawnNeutralCities(self.NEUTRAL_CITY_COUNT)
		self.chests = HexMap:spawnChests(self.map, self.CHEST_COUNT, self.chestsFolder)
		self.mirror = HexMap:placeMirror(self.map)
	else
		local mirror = workspace:FindFirstChild("MirrorOfProphecy")
		if mirror then mirror:Destroy() end
	end
	return self.map
end

function Game:nextCityName()
	self.cityNameIndex = (self.cityNameIndex or 0) + 1
	local names = self.CITY_NAMES
	local idx = ((self.cityNameIndex - 1) % #names) + 1
	local suffix = math.floor((self.cityNameIndex - 1) / #names)
	local name = names[idx]
	if suffix > 0 then name = name .. " " .. tostring(suffix + 1) end
	return name
end

function Game:neighbors(row, col)
	local offs
	if row % 2 == 0 then
		offs = { {-1,-1}, {-1,0}, {0,-1}, {0,1}, {1,-1}, {1,0} }
	else
		offs = { {-1,0}, {-1,1}, {0,-1}, {0,1}, {1,0}, {1,1} }
	end
	local res = {}
	for _, o in ipairs(offs) do
		local t = self.map.tileIndex[(row + o[1]) .. ":" .. (col + o[2])]
		if t then table.insert(res, t) end
	end
	return res
end

function Game:hexDistance(a, b)
	if not a or not b then return 999 end
	local function cube(t)
		local r = t.row
		local q = t.col - math.floor((r - (r % 2)) / 2)
		-- Lua modulo for negative rows: normalize parity
		local odd = (r % 2 == 1) and 1 or 0
		q = t.col - math.floor((r - odd) / 2)
		return q, r
	end
	local q1, r1 = cube(a)
	local q2, r2 = cube(b)
	local dq, dr = q1 - q2, r1 - r2
	return (math.abs(dq) + math.abs(dr) + math.abs(dq + dr)) / 2
end

function Game:tilesInRadius(center, radius)
	local seen = { [center.key] = true }
	local frontier = { center }
	local out = { center }
	for _ = 1, radius do
		local nextFrontier = {}
		for _, t in ipairs(frontier) do
			for _, n in ipairs(self:neighbors(t.row, t.col)) do
				if not seen[n.key] then
					seen[n.key] = true
					table.insert(out, n)
					table.insert(nextFrontier, n)
				end
			end
		end
		frontier = nextFrontier
	end
	return out
end

function Game:tileResources(tile)
	if not tile then return {} end
	if tile.resources and #tile.resources > 0 then return tile.resources end
	if tile.resource and tile.resource ~= "None" then return { tile.resource } end
	return {}
end

function Game:tileHasResource(tile, res)
	if not res then return false end
	for _, r in ipairs(self:tileResources(tile)) do
		if r == res then return true end
	end
	return false
end

function Game:tileResourceText(tile, sep)
	local list = self:tileResources(tile)
	if #list == 0 then return "None" end
	return table.concat(list, sep or "/")
end

function Game:refreshTileColor(tile)
	if not tile or not tile.part then return end
	local pd = tile.owner and self.playerData[tile.owner] or nil
	-- Keep the terrain/resource color on the shared tile part. Ownership is sent
	-- as an attribute so the client can draw an owner rim + tint without hiding
	-- whether a tile is Food, Production or Gold.
	local base = tile.baseColor or HexMap.RESOURCE_COLORS[tile.baseResource or "None"] or HexMap.RESOURCE_COLORS.None
	if tile.part.Color ~= base then tile.part.Color = base end
	tile.part:SetAttribute("BaseColor", base)
	local ownerColor = (pd and tile.owner) and pd.color or nil
	if not ownerColor and tile.owner and string.sub(tostring(tile.owner), 1, 8) == "neutral:" then
		ownerColor = Color3.fromRGB(150, 165, 185)
	end
	tile.part:SetAttribute("OwnerColor", ownerColor)
end

-- ============ FOG OF WAR ============
-- Explored is permanent memory per player; visible is recomputed from the
-- current sight of units and settlements. The client renders:
--   not explored -> parchment brown, explored but not visible -> desaturated,
--   visible -> the tile's real color.
function Game:visibilityFor(pd, owned)
	local vis = {}
	if not pd then return vis end
	local function reveal(t, radius)
		if not t then return end
		for _, x in ipairs(self:tilesInRadius(t, radius)) do vis[x.key] = true end
	end
	for _, u in ipairs(pd.units or {}) do
		if not u.dead and u.tile then reveal(u.tile, self.UNIT_SIGHT[u.kind] or 1) end
	end
	for _, s in pairs(pd.settlements or {}) do
		local t = self.map.tileIndex[s.tileKey]
		if t then reveal(t, self.SETTLEMENT_SIGHT) end
	end
	-- Territory you own is always in sight.
	for _, t in ipairs(owned or self:ownedTiles(pd.id)) do vis[t.key] = true end
	return vis
end

function Game:refreshVision(pd, owned)
	if not pd then return end
	local vis = self:visibilityFor(pd, owned)
	pd.visible = vis
	pd.explored = pd.explored or {}
	pd.exploredNew = pd.exploredNew or {}
	for key in pairs(vis) do
		if not pd.explored[key] then
			pd.explored[key] = true
			table.insert(pd.exploredNew, key)
		end
	end
end

local function sortedKeys(set)
	local out = {}
	for k in pairs(set or {}) do table.insert(out, k) end
	table.sort(out)
	return out
end

function Game:settlementRadius(settlement)
	return math.max(1, (settlement and settlement.radius) or 1)
end

function Game:townHallRadius(settlement)
	local th = settlement and settlement.buildings and settlement.buildings[settlement.tileKey]
	if not th then return 1 end
	local level = math.clamp(tonumber(th.level) or 1, 1, 3)
	local def = Buildings.DEFS.TownHall
	return def.radiusByLevel[level] or 1
end

function Game:settlementCap(settlement)
	local th = settlement and settlement.buildings and settlement.buildings[settlement.tileKey]
	local level = math.clamp(tonumber(th and th.level) or 1, 1, 3)
	return self.EXPAND_CAP[level] or self.EXPAND_CAP[1]
end

function Game:claimCount(settlement)
	local n = 0
	for _ in pairs((settlement and settlement.claimed) or {}) do n += 1 end
	return n
end

function Game:updateSettlementRadius(settlement)
	local center = settlement and self.map.tileIndex[settlement.tileKey]
	if not center then return end
	local radius = 1
	for tileKey in pairs(settlement.claimed or {}) do
		local t = self.map.tileIndex[tileKey]
		if t then radius = math.max(radius, self:hexDistance(center, t)) end
	end
	settlement.radius = radius
end

function Game:settlementMaxDefense(pd, settlement)
	local maxDef = 0
	local th = settlement and settlement.buildings and settlement.buildings[settlement.tileKey]
	if not th then return 0 end
	local thDef = Buildings.DEFS.TownHall
	if (th.finishAt or 0) > os.time() then
		maxDef = 12
	else
		maxDef = thDef.baseDef + thDef.defPerLevel * (math.max(1, th.level or 1) - 1)
	end
	for _, b in pairs(settlement.buildings) do
		if b.type == "Watchtower" then
			maxDef += 8 * math.max(1, b.level or 1)
		end
	end
	return maxDef
end

function Game:cityMaxDefense(tile)
	if not tile then return self.NEUTRAL_DEF end
	if tile.isCity and tile.cityOwner and tile.settlementId then
		local pd = self.playerData[tile.cityOwner]
		local s = pd and pd.settlements[tile.settlementId] or nil
		if s then return self:settlementMaxDefense(pd, s) end
	end
	return self.NEUTRAL_DEF
end

function Game:resetCityDefense(tile)
	if not tile then return end
	tile.cityMaxDefense = self:cityMaxDefense(tile)
	tile.cityDefense = tile.cityMaxDefense
	if tile.isCity and tile.cityOwner and tile.settlementId then
		local pd = self.playerData[tile.cityOwner]
		local s = pd and pd.settlements[tile.settlementId] or nil
		if s then
			s.defense = tile.cityDefense
			s.maxDefense = tile.cityMaxDefense
		end
	end
end

function Game:cityDefenseText(tile)
	if not tile then return "" end
	if tile.cityDefense == nil or tile.cityMaxDefense == nil then
		self:resetCityDefense(tile)
	end
	return "DEF " .. tostring(math.floor(tile.cityDefense)) .. "/" .. tostring(math.floor(tile.cityMaxDefense))
end

function Game:refreshCityDefense(tile)
	if not tile then return end
	if tile.cityDefense == nil or tile.cityMaxDefense == nil then self:resetCityDefense(tile) end
	local label = tile.cityDefenseLabel
	if label and label.Parent then
		label.Text = self:cityDefenseText(tile)
		label.TextColor3 = tile.cityDefense < tile.cityMaxDefense and Color3.fromRGB(255, 168, 130) or Color3.fromRGB(244, 226, 166)
	end
end

function Game:refreshCityOwnerLabel(tile)
	if not tile or not tile.isCity or not tile.cityOwner then return end
	local pd = self.playerData[tile.cityOwner]
	local label = tile.cityOwnerLabel
	if not label or not label.Parent or not pd then return end
	local shielded = (pd.shieldUntil or 0) > os.time()
	local isCap = pd.capitalId and tile.settlementId == pd.capitalId
	label.Text = string.upper(tostring(pd.name or "Owner")) .. (isCap and "  ·  CAPITAL" or "  ·  SETTLEMENT")
	if shielded then label.Text = label.Text .. "  ·  SHIELDED" end
	label.TextColor3 = lightenColor(pd.color, 0.35)
end

function Game:buildCityModel(tile)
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
		local p = makePart({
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
	light.Color = isNeutral and Color3.fromRGB(255, 224, 150) or lightenColor(ownerColor, 0.25)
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
	subLbl.TextColor3 = isNeutral and Color3.fromRGB(188, 198, 214) or lightenColor(ownerColor, 0.35)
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

local BOT_COLORS = {
	Color3.fromRGB(140, 155, 180), Color3.fromRGB(150, 160, 140), Color3.fromRGB(165, 150, 135),
	Color3.fromRGB(145, 140, 175), Color3.fromRGB(160, 145, 160), Color3.fromRGB(135, 165, 160),
	Color3.fromRGB(170, 155, 120), Color3.fromRGB(150, 150, 150), Color3.fromRGB(155, 140, 125),
	Color3.fromRGB(140, 160, 155),
}

-- A free-city NPC kingdom: a synthetic playerData record marked isBot so all
-- the normal systems (income, building, training, expansion, combat) just work.
function Game:createBotKingdom(tile, cityName, idx)
	local now = os.time()
	local botId = "npc" .. tostring(idx)
	local pd = {
		id = botId, player = nil, name = cityName or ("Free City " .. tostring(idx)),
		color = BOT_COLORS[((idx - 1) % #BOT_COLORS) + 1],
		offline = false, isBot = true, kingdom = {}, data = nil,
		resources = { Food = 280, Production = 200, Gold = 260 },
		chars = {}, techs = {}, researchPoints = 0,
		settlements = {}, mirrorCooldown = { mid = 0, endgame = 0 },
		units = {}, energy = 0, tokens = 0, prophecyPulls = 0,
		legacyPoints = 0, totalGoldEarned = 0,
		explored = {}, exploredNew = {}, visible = {}, exploredSent = true,
		frozenUntil = 0, marchTicks = 0, blitzTicks = 0, goldRushTicks = 0, incomeMultTicks = 0,
		incomeMultUntil = 0, goldRushUntil = 0,
		capitalId = nil, startTileKey = tile and tile.key or nil,
		shieldUntil = 0, respawnAt = 0, lastAccrual = now, logoutAt = 0,
		unitCounter = 0, settlementCounter = 0, cityNameIndex = 0,
		pendingFeedback = nil, lastOfflineSave = 0, heroGroup = nil,
		townHallBaseRate = self.TOWN_HALL_BASE_RATE or 1,
		nextAiAt = now + math.random(5, 30),
		nextRaidAt = now + (self.NPC_RAID_COOLDOWN or 900),
		nextOutpostAt = now + (self.NPC_OUTPOST_COOLDOWN or 1800),
	}
	self.playerData[botId] = pd
	table.insert(self.botPds, pd)
	return pd
end

function Game:spawnNeutralCities(count)
	self.neutralCities = {}
	local half = math.floor(HexMap.GRID_SIZE / 2)
	local placed, attempts = 0, 0
	local rng = Random.new((HexMap.WORLD_SEED or 20261220) + 77)
	while placed < count and attempts < count * 140 do
		attempts += 1
		local r = rng:NextInteger(-half + 2, half - 3)
		local c = rng:NextInteger(-half + 2, half - 3)
		local t = self.map.tileIndex[r .. ":" .. c]
		if t and not t.isCity and t.owner == nil and not t.chest then
			local tooClose = false
			if (t.position - Vector3.new(0, 0, -22)).Magnitude < 58 then tooClose = true end
			if not tooClose then
				for _, other in ipairs(self.neutralCities) do
					if self:hexDistance(other, t) < 8 then tooClose = true; break end
				end
			end
			if not tooClose then
				local cityName = self:nextCityName()
				self.cityCounter = (self.cityCounter or 0) + 1
				local bot = self:createBotKingdom(t, cityName, self.cityCounter)
				self:createSettlement(bot, t, { prebuilt = true, makeCapital = true, name = cityName })
				-- Seed a Warrior garrison so every NPC town is defended (and
				-- visibly has Warriors) from server start; the AI keeps them
				-- topped up to its per-settlement target after this.
				for _ = 1, 3 do
					self:spawnUnit(bot.id, bot, "warrior", t)
				end
				self:cleanupUnits(bot)
				table.insert(self.neutralCities, t)
				placed += 1
			end
		end
	end
end

-- ============ BUILDING MODELS ============
function Game:destroyBuildingModel(tile)
	if not tile then return end
	if tile.buildingModel then
		tile.buildingModel:Destroy()
		tile.buildingModel = nil
	end
end

function Game:buildBuildingModel(tile, building)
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
		local p = makePart({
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
	if t == "Farm" then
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
	elseif t == "Workshop" then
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
	elseif t == "Market" then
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
		elseif t == "Barracks" then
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
		elseif t == "Library" then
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
	end	elseif t == "Storehouse" then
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
	elseif t == "Watchtower" then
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
	for i = 1, level do
		add("Level" .. i, Vector3.new(0.45, 0.45, 0.45), Vector3.new(-2.4 + (i - 1) * 0.65, 0.85, 2.3), Color3.fromRGB(255, 214, 92), Enum.Material.Neon, 0, { Shape = Enum.PartType.Ball })
	end
	model.PrimaryPart = model:FindFirstChild("Pad")
	model.Parent = folder
	tile.buildingModel = model
end

function Game:destroyConstruction(tile)
	if not tile then return end
	local c = self.construction[tile.key]
	if c then
		if c.model then
			-- buildConstructionModel stores the scaffold in tile.buildingModel;
			-- clear it so nothing keeps pointing at a destroyed instance.
			if tile.buildingModel == c.model then tile.buildingModel = nil end
			c.model:Destroy()
		end
		self.construction[tile.key] = nil
	end
end

function Game:buildConstructionModel(tile, job, ownerId)
	if not tile or not job then return end
	self:destroyConstruction(tile)
	local pd = ownerId and self.playerData[ownerId] or nil
	local color = pd and pd.color or Color3.fromRGB(200, 200, 200)
	local folder = self.buildingsFolder
	if not folder then return end
	local base = Vector3.new(tile.position.X, tile.position.Y + 0.3, tile.position.Z)
	local model = Instance.new("Model")
	model.Name = "Construction_" .. tostring(tile.key)
	model:SetAttribute("TileKey", tile.key)
	local pad = makePart({
		Name = "Site", Size = Vector3.new(4.8, 0.4, 4.8), Color = Color3.fromRGB(92, 88, 80),
		Material = Enum.Material.Slate, CFrame = CFrame.new(base + Vector3.new(0, 0.2, 0)),
	})
	pad.Parent = model
	pad:SetAttribute("TileKey", tile.key)
	local frame = makePart({
		Name = "Scaffold", Size = Vector3.new(3.2, 2.6, 3.2), Color = color, Material = Enum.Material.Neon,
		Transparency = 0.72, CFrame = CFrame.new(base + Vector3.new(0, 1.5, 0)),
	})
	frame.Parent = model
	frame:SetAttribute("TileKey", tile.key)
	model.PrimaryPart = pad
	model.Parent = folder
	tile.buildingModel = model
	self.construction[tile.key] = { model = model, job = job }
end

-- ============ CLAIMS / STORAGE / RATES ============
function Game:allSettlements()
	local out = {}
	for ownerId, pd in pairs(self.playerData) do
		for sid, s in pairs(pd.settlements or {}) do
			local tile = self.map.tileIndex[s.tileKey]
			if tile then table.insert(out, { ownerId = ownerId, pd = pd, settlement = s, tile = tile }) end
		end
	end
	return out
end

function Game:settlementAtTile(tile)
	if not tile or not tile.isCity or not tile.cityOwner or not tile.settlementId then return nil end
	local pd = self.playerData[tile.cityOwner]
	local s = pd and pd.settlements and pd.settlements[tile.settlementId] or nil
	return pd, s
end

function Game:claimTileForSettlement(pd, settlement, tile)
	if not pd or not settlement or not tile then return false end
	if tile.owner ~= nil and tile.owner ~= pd.id then return false end
	if tile.isCity and tile.cityOwner ~= pd.id then return false end
	if tile.settlementId and tile.settlementId ~= settlement.id then return false end
	tile.owner = pd.id
	tile.settlementId = settlement.id
	settlement.claimed = settlement.claimed or {}
	settlement.claimed[tile.key] = true
	self:refreshTileColor(tile)
	return true
end

function Game:claimInitialSettlementTiles(pd, settlement)
	local center = self.map.tileIndex[settlement.tileKey]
	if not center then return end
	settlement.claimed = settlement.claimed or {}
	for _, t in ipairs(self:tilesInRadius(center, 1)) do
		self:claimTileForSettlement(pd, settlement, t)
	end
	self:updateSettlementRadius(settlement)
end

-- Rebuild claim bookkeeping for a loaded/captured settlement without expanding it.
function Game:restoreSettlementClaims(pd, settlement)
	local center = self.map.tileIndex[settlement.tileKey]
	if not center then return end
	settlement.claimed = settlement.claimed or {}
	for _, t in ipairs(self.map.tiles) do
		if t.settlementId == settlement.id and t.owner == pd.id then
			settlement.claimed[t.key] = true
		end
	end
	-- The map is regenerated on every server boot, so re-apply saved claims.
	for tileKey in pairs(settlement.claimed) do
		local t = self.map.tileIndex[tileKey]
		if t then self:claimTileForSettlement(pd, settlement, t) end
	end
	if self:claimCount(settlement) == 0 then
		-- Legacy save (no saved claim list): fall back to the old Town Hall
		-- radius once, then keep expanding incrementally.
		for _, t in ipairs(self:tilesInRadius(center, self:townHallRadius(settlement))) do
			self:claimTileForSettlement(pd, settlement, t)
		end
	end
	self:claimTileForSettlement(pd, settlement, center)
	self:updateSettlementRadius(settlement)
end

function Game:nextExpandTile(settlement)
	local best, bestScore, bestKey = nil, -math.huge, nil
	for tileKey in pairs(settlement.claimed or {}) do
		local t = self.map.tileIndex[tileKey]
		if t then
			for _, n in ipairs(self:neighbors(t.row, t.col)) do
				if n.owner == nil and not n.isCity and not n.chest then
					local score = (n.yieldMult or 1) * 10
					for _, res in ipairs(self:tileResources(n)) do
						if res == "Food" then
							score += 3
						elseif res == "Production" then
							score += 2
						elseif res == "Gold" then
							score += 1.5
						end
					end
					if score > bestScore or (score == bestScore and (bestKey == nil or n.key < bestKey)) then
						bestScore = score
						best = n
						bestKey = n.key
					end
				end
			end
		end
	end
	return best
end

function Game:neutralOwnerId(cityTile)
	return "neutral:" .. tostring(cityTile and cityTile.cityId)
end

function Game:claimTileForNeutral(cityTile, tile)
	if not cityTile or not tile then return false end
	if tile.owner ~= nil and tile.owner ~= self:neutralOwnerId(cityTile) then return false end
	if tile.isCity and tile ~= cityTile then return false end
	cityTile.neutralClaimed = cityTile.neutralClaimed or { [cityTile.key] = true }
	cityTile.neutralClaimed[tile.key] = true
	tile.owner = self:neutralOwnerId(cityTile)
	tile.settlementId = cityTile.cityId
	self:refreshTileColor(tile)
	return true
end

function Game:neutralClaimCount(cityTile)
	local n = 0
	for _ in pairs((cityTile and cityTile.neutralClaimed) or {}) do n += 1 end
	return n
end

-- ============ NPC KINGDOM AI ============
-- Free-city kingdoms expand (slowly), build/upgrade, train units at their
-- Town Hall, found outposts, defend their land and occasionally raid nearby
-- player cities. They never capture player cities and never open chests.

function Game:botCountType(s, btype)
	local n = 0
	for _, b in pairs((s and s.buildings) or {}) do
		if b.type == btype then n += 1 end
	end
	return n
end

function Game:botBestBuildTile(pd, s, btype)
	local def = Buildings.DEFS[btype]
	local best, bestScore = nil, -math.huge
	for tileKey in pairs(s.claimed or {}) do
		if not s.buildings[tileKey] then
			local t = self.map.tileIndex[tileKey]
			if t and t.owner == pd.id and not t.isCity and not t.building and not t.chest then
				local score = (t.yieldMult or 1) * 2 + #self:tileResources(t)
				if def and def.matchResource and self:tileHasResource(t, def.matchResource) then score += 10 end
				if score > bestScore then bestScore = score; best = t end
			end
		end
	end
	return best
end

function Game:npcBuildStep(pd, s, now)
	if s.buildJob then return end
	local bl, thLvl = self:barracksLevel(s, now)
	if thLvl <= 0 then thLvl = 1 end
	if thLvl < 3 then
		local cap = self:settlementCap(s)
		if cap > 0 and self:claimCount(s) >= math.floor(cap * 0.75) then
			local ok = self:startUpgrade(pd.id, s.tileKey)
			if ok then return end
		end
	end
	local capRes = self:storageCap(pd)
	local nearCap = (pd.resources.Food or 0) >= capRes * 0.8 or (pd.resources.Production or 0) >= capRes * 0.8 or (pd.resources.Gold or 0) >= capRes * 0.8
	local tryOrder = {}
	local function push(t) table.insert(tryOrder, t) end
	for _, t in ipairs({ "Farm", "Workshop", "Market" }) do if self:botCountType(s, t) == 0 then push(t) end end
	if self:botCountType(s, "Barracks") == 0 then push("Barracks") end
	if self:botCountType(s, "Library") == 0 then push("Library") end
	if nearCap and self:botCountType(s, "Storehouse") == 0 then push("Storehouse") end
	for _, t in ipairs({ "Farm", "Workshop", "Market" }) do push(t) end
	if thLvl >= 2 and self:botCountType(s, "Watchtower") == 0 then push("Watchtower") end
	if self:botCountType(s, "Storehouse") == 0 then push("Storehouse") end
	for _, t in ipairs(tryOrder) do
		local tile = self:botBestBuildTile(pd, s, t)
		if tile then
			local ok = self:startBuild(pd.id, tile.key, t)
			if ok then return end
		end
	end
	local rich = (pd.resources.Food or 0) > 150 and (pd.resources.Production or 0) > 120 and (pd.resources.Gold or 0) > 120
	if rich then
		local bestKey, bestLvl = nil, 99
		for tileKey, b in pairs(s.buildings or {}) do
			local def = Buildings.DEFS[b.type]
			local lvl = tonumber(b.level) or 1
			if def and def.upgradable and lvl < (def.maxLevel or 3) and lvl < bestLvl and (b.finishAt or 0) <= now then
				bestKey, bestLvl = tileKey, lvl
			end
		end
		if bestKey then self:startUpgrade(pd.id, bestKey) end
	end
end

function Game:npcTrainStep(pd, s, now)
	local bl, thLvl = self:barracksLevel(s, now)
	if thLvl <= 0 then thLvl = 1 end
	s.trainQueue = s.trainQueue or {}
	if #s.trainQueue >= self:townHallQueueLimit(thLvl) then return end
	local cap = self:kingdomUnitCap(pd, now)
	if self:unitTotal(pd) + self:queuedUnitCount(pd) >= cap then return end
	local counts = self:unitCounts(pd)
	local warriorTarget = 0
	for _, ss in pairs(pd.settlements or {}) do
		local _, t = self:barracksLevel(ss, now)
		warriorTarget += 2 + 2 * math.max(1, t)
	end
	local settlementCount = 0
	for _ in pairs(pd.settlements or {}) do settlementCount += 1 end
	local kind = nil
	if counts.warrior < warriorTarget then
		kind = "warrior"
	elseif counts.scout < settlementCount then
		kind = "scout"
	elseif thLvl >= 2 and now >= (pd.nextOutpostAt or 0) and settlementCount < self.MAX_SETTLEMENTS
		and counts.warrior >= warriorTarget
		and (pd.resources.Food or 0) > 140 and (pd.resources.Production or 0) > 110 then
		kind = "settler"
	elseif counts.warrior < warriorTarget + 2 then
		kind = "warrior"
	end
	if kind then self:enqueueTrain(pd.id, kind, s.id) end
end

function Game:npcUnitStep(pd, now)
	if not pd.units then return end
	local botCities = {}
	local nearBot = {}
	for _, s in pairs(pd.settlements or {}) do
		local ct = self.map.tileIndex[s.tileKey]
		if ct then table.insert(botCities, ct) end
		for tileKey in pairs(s.claimed or {}) do
			local t = self.map.tileIndex[tileKey]
			if t then nearBot[t] = true end
		end
	end
	local function distToBot(tile)
		local best = math.huge
		for bt in pairs(nearBot) do
			local d = self:hexDistance(bt, tile)
			if d < best then best = d end
			if best <= 1 then break end
		end
		return best
	end
	local function nearestBotCity(tile)
		local best, bd = nil, math.huge
		for _, ct in ipairs(botCities) do
			local d = self:hexDistance(ct, tile)
			if d < bd then bd = d; best = ct end
		end
		return best
	end
	for _, u in ipairs(pd.units or {}) do
		if not u.dead and u.tile then
			if u.tile.owner == pd.id and u.hp < u.maxHp then
				u.hp = math.min(u.maxHp, u.hp + 1)
			end
			if self:unitRestLeft(u, now) <= 0 then
				if u.kind == "warrior" then
					local atkKind, target = self:warriorAdjacentTarget(u)
					local acted = false
					if atkKind == "unit" and target and not (self.playerData[target.owner] and self.playerData[target.owner].isBot) then
						self:unitCombatOrder(u, pd.id, pd)
						if not u.dead then self:restUnit(pd, u) end
						self:cleanupUnits(pd)
						acted = true
					elseif atkKind == "city" and target and target.cityOwner ~= pd.id
						and not (self.playerData[target.cityOwner] and self.playerData[target.cityOwner].isBot)
						and now >= (pd.nextRaidAt or 0)
						and (target.cityDefense or 0) > 10
						and not (self.playerData[target.cityOwner] and self:isShielded(self.playerData[target.cityOwner])) then
						self:unitCombatOrder(u, pd.id, pd)
						if not u.dead then self:restUnit(pd, u) end
						pd.nextRaidAt = now + (self.NPC_RAID_COOLDOWN or 900)
						acted = true
					end
					if not acted and not u.dead then
						if (u.hp / math.max(1, u.maxHp)) < 0.35 then
							local home = nearestBotCity(u.tile)
							if home then self:stepToward(u, home, pd) end
						else
							local intruder, intruderD = nil, math.huge
							for other, opd in pairs(self.playerData) do
								if other ~= pd.id and not opd.isBot and not self:isShielded(opd) then
									for _, eu in ipairs(opd.units or {}) do
										if not eu.dead and eu.tile and distToBot(eu.tile) <= (self.NPC_SIGHT or 4) then
											local d = self:hexDistance(u.tile, eu.tile)
											if d < intruderD then intruderD = d; intruder = eu end
										end
									end
								end
							end
							if intruder and intruderD <= (self.NPC_LEASH or 5) + 1 then
								self:stepToward(u, intruder.tile, pd)
							else
								local home = nearestBotCity(u.tile)
								if home then
									local claimedList = {}
									for tileKey in pairs((home.settlementId and (pd.settlements[home.settlementId] or {}).claimed) or {}) do
										local t = self.map.tileIndex[tileKey]
										if t then table.insert(claimedList, t) end
									end
									if #claimedList > 0 then
										local dest = claimedList[((now + u.slot) % #claimedList) + 1]
										if dest ~= u.tile then self:stepToward(u, dest, pd) end
									end
								end
							end
						end
					end
				elseif u.kind == "settler" then
					local tgt = self:bestSettleTile(pd.id, u.tile)
					if tgt then
						if u.tile == tgt then
							self:unitSettleOrder(u, pd.id, pd)
							pd.nextOutpostAt = now + (self.NPC_OUTPOST_COOLDOWN or 1800)
						else
							local moved = self:stepToward(u, tgt, pd)
							if not moved and self:canSettle(u.tile, pd.id) then
								if self:unitSettleOrder(u, pd.id, pd) then
									pd.nextOutpostAt = now + (self.NPC_OUTPOST_COOLDOWN or 1800)
								end
							end
						end
					end
				elseif u.kind == "scout" then
					if distToBot(u.tile) > 6 then
						local home = nearestBotCity(u.tile)
						if home then self:stepToward(u, home, pd) end
					else
						local tgt = self:scoutTarget(u, pd.id)
						if tgt and self:hexDistance(tgt, u.tile) <= 8 then
							self:stepToward(u, tgt, pd)
						end
					end
				end
			end
		end
	end
end

function Game:updateBotKingdoms(now)
	for i = #(self.botPds or {}), 1, -1 do
		local pd = self.botPds[i]
		if pd then
			local nSettlements = 0
			for _ in pairs(pd.settlements or {}) do nSettlements += 1 end
			if nSettlements <= 0 then
				for _, u in ipairs(pd.units or {}) do self:consumeUnit(u) end
				pd.units = {}
				self.playerData[pd.id] = nil
				table.remove(self.botPds, i)
			else
				local ok, err = pcall(function()
					self:accrueFor(pd, now, now)
					self:processKingdom(pd, now, false)
					if now >= (pd.nextAiAt or 0) then
						pd.nextAiAt = now + (self.NPC_AI_SECONDS or 30) + math.random(0, 10)
						for _, s in pairs(pd.settlements or {}) do
							self:npcBuildStep(pd, s, now)
							self:npcTrainStep(pd, s, now)
						end
						self:npcUnitStep(pd, now)
					end
				end)
				if not ok then warn("[MinuteCiv] NPC update error for " .. tostring(pd.name) .. ": " .. tostring(err)) end
			end
		end
	end
end

-- NPC cities grow their territory slowly (one tile per NEUTRAL_EXPAND_SECONDS),
-- up to NEUTRAL_CLAIM_CAP tiles. Claimed tiles block player expansion/settling.
function Game:updateNeutralCities(now)
	now = now or os.time()
	self:updateBotKingdoms(now)
	for _, cityTile in ipairs(self.neutralCities or {}) do
		if cityTile and cityTile.isCity and cityTile.cityOwner == nil then
			cityTile.neutralClaimed = cityTile.neutralClaimed or { [cityTile.key] = true }
			if not cityTile.neutralNextExpandAt then
				cityTile.neutralNextExpandAt = now + self.NEUTRAL_EXPAND_SECONDS
			end
			if now >= cityTile.neutralNextExpandAt then
				if self:neutralClaimCount(cityTile) < self.NEUTRAL_CLAIM_CAP then
					local fakeSettlement = { id = cityTile.cityId, claimed = cityTile.neutralClaimed }
					local tile = self:nextExpandTile(fakeSettlement)
					if tile then self:claimTileForNeutral(cityTile, tile) end
				end
				cityTile.neutralNextExpandAt = now + self.NEUTRAL_EXPAND_SECONDS
			end
		end
	end
end

function Game:expandSettlement(pd, settlement, paid)
	if not pd or not settlement then return nil, "No settlement" end
	local count = self:claimCount(settlement)
	local cap = self:settlementCap(settlement)
	if count >= cap then return nil, "Settlement is at its Town Hall claim cap" end
	local tile = self:nextExpandTile(settlement)
	if not tile then return nil, "No open land next to this settlement" end
	self:claimTileForSettlement(pd, settlement, tile)
	self:updateSettlementRadius(settlement)
	if paid then
		self:addEvent(pd.name .. " bought land for " .. tostring(settlement.name) .. " (" .. tostring(count + 1) .. "/" .. tostring(cap) .. " tiles)")
	end
	self:markDirty(pd)
	return tile
end

function Game:expandGoldCost(settlement)
	local count = self:claimCount(settlement)
	return self.EXPAND_GOLD_BASE + self.EXPAND_GOLD_STEP * math.max(0, count - 7)
end

function Game:advanceSettlementExpansion(pd, settlement)
	if self:claimCount(settlement) >= self:settlementCap(settlement) then return end
	settlement.expandProgress = (settlement.expandProgress or 0) + 1
	if settlement.expandProgress >= self.EXPAND_TURNS then
		local tile = self:expandSettlement(pd, settlement, false)
		if tile then settlement.expandProgress = 0 end
	end
end

function Game:buyExpansion(player, settlementId)
	local pd = self:getData(player)
	if not pd or pd.offline then return false, "Not in world" end
	if type(settlementId) ~= "string" then return false, "Invalid request" end
	local s = pd.settlements and pd.settlements[settlementId]
	if not s then return false, "Unknown settlement" end
	local cost = self:expandGoldCost(s)
	if (pd.resources.Gold or 0) < cost then return false, "Need " .. cost .. " Gold" end
	local tile, err = self:expandSettlement(pd, s, true)
	if not tile then return false, err or "Cannot expand" end
	pd.resources.Gold -= cost
	return true, "Expanded " .. tostring(s.name) .. " onto a " .. self:tileResourceText(tile) .. " tile (-" .. cost .. " Gold)"
end

function Game:legacyMultiplier(pd)
	local points = math.max(0, tonumber(pd and pd.legacyPoints) or 0)
	return 1 + points * self.PRESTIGE_BONUS_PER_POINT
end

function Game:prestigeGain(pd)
	local earned = math.max(0, tonumber(pd and pd.totalGoldEarned) or 0)
	if earned < self.PRESTIGE_MIN_EARNED then return 0 end
	return math.max(1, math.floor(math.sqrt(earned / self.PRESTIGE_MIN_EARNED)))
end

function Game:prestige(player)
	local pd = self:getData(player)
	if not pd or pd.offline then return false, "Not in world" end
	local gain = self:prestigeGain(pd)
	if gain <= 0 then
		return false, "Earn " .. tostring(self.PRESTIGE_MIN_EARNED) .. " Gold before prestiging"
	end
	local now = os.time()
	for _, s in pairs(pd.settlements or {}) do
		self:releaseSettlementClaims(pd, s)
	end
	pd.settlements = {}
	pd.kingdom.settlements = pd.settlements
	for _, u in ipairs(pd.units or {}) do
		if u.part then u.part:Destroy() end
	end
	pd.units = {}
	pd.kingdom.units = {}
	pd.capitalId = nil
	pd.startTileKey = nil
	pd.resources.Food = self.START_RESOURCES.Food
	pd.resources.Production = self.START_RESOURCES.Production
	pd.resources.Gold = self.START_RESOURCES.Gold
	pd.techs = {}
	pd.kingdom.techs = pd.techs
	pd.researchPoints = 0
	pd.kingdom.researchPoints = 0
	pd.researchProgress = nil
	pd.kingdom.researchProgress = nil
	pd.research = nil
	pd.kingdom.research = nil
	pd.frozenUntil = 0
	pd.legacyPoints = (pd.legacyPoints or 0) + gain
	pd.totalGoldEarned = 0
	pd.kingdom.legacyPoints = pd.legacyPoints
	pd.kingdom.totalGoldEarned = 0
	local center = self:findStartTile(pd.id)
	pd.startTileKey = center.key
	pd.kingdom.startTileKey = center.key
	local s = self:createSettlement(pd, center, { prebuilt = true, makeCapital = true })
	pd.capitalId = s.id
	s.isCapital = true
	center.isCapital = true
	self:spawnStarterUnits(pd, center)
	self:spawnHeroes(player, pd, center)
	self:addEvent(pd.name .. " prestiged (+" .. tostring(gain) .. " Legacy)")
	self:syncKingdom(pd)
	self:markDirty(pd)
	return true, "Prestige! +" .. tostring(gain) .. " Legacy · income x" .. string.format("%.2f", self:legacyMultiplier(pd))
end

function Game:releaseSettlementClaims(pd, settlement)
	for _, t in ipairs(self.map.tiles) do
		if t.settlementId == settlement.id then
			self:destroyBuildingModel(t)
			self:destroyConstruction(t)
			if t.buildingModel then t.buildingModel:Destroy(); t.buildingModel = nil end
			if t.cityModel then t.cityModel:Destroy(); t.cityModel = nil end
			t.owner = nil
			t.settlementId = nil
			t.building = nil
			t.isCity = false
			t.cityOwner = nil
			t.cityId = nil
			t.cityName = nil
			t.isCapital = false
			t.cityDefense = nil
			t.cityMaxDefense = nil
			t.cityDefenseLabel = nil
			t.cityOwnerLabel = nil
			t.cityModel = nil
			self:refreshTileColor(t)
		end
	end
end

function Game:storageCap(pd)
	local cap = self.STORAGE_BASE
	for _, s in pairs(pd.settlements or {}) do
		for _, b in pairs(s.buildings or {}) do
			if b.type == "TownHall" then
				if (b.finishAt or 0) <= os.time() then
					cap += (Buildings.DEFS.TownHall.storagePerLevel or 100) * math.max(1, b.level or 1)
				end
			elseif b.type == "Storehouse" then
				cap += (self.STORAGE_STOREHOUSE or 150) * math.max(1, b.level or 1)
			end
		end
	end
	return cap
end

function Game:incomeMultiplier(pd, res)
	local m = 1
	if res == "Production" and charHas(pd, "production25") then m *= 1.25 end
	if res == "Gold" then
		if charHas(pd, "gold30") then m *= 1.30 end
		if charHas(pd, "gold20") then m *= 1.20 end
		if charHas(pd, "gold30m") then m *= 1.30 end
	end
	if charHas(pd, "sovereign") then m *= 1.20 end
	if hasTech(pd, "bazaar") then m *= 1.10 end
	local now = os.time()
	if (pd.incomeMultUntil or 0) > now then m *= 2 end
	if res == "Production" and (pd.goldRushUntil or 0) > now then m *= 1.5 end
	return m
end

function Game:computeRates(pd, now)
	now = now or os.time()
	local y = { food = 0, production = 0, gold = 0, research = 0 }
	for _, s in pairs(pd.settlements or {}) do
		for tileKey, b in pairs(s.buildings or {}) do
			local def = Buildings.DEFS[b.type]
			if def and def.baseRate and (b.finishAt or 0) <= now then
				local mult = Buildings.levelOutputMult(b.level)
				local tile = self.map.tileIndex[tileKey]
				if def.matchResource and tile and self:tileHasResource(tile, def.matchResource) then mult *= 1.25 end
				if (b.damagedUntil or 0) > now then mult *= self.DAMAGE_OUTPUT_MULT end
				if b.type == "Farm" then mult *= 1.25 ^ branchTier(pd, "food")
				elseif b.type == "Workshop" and hasTech(pd, "trade") then mult *= 1.25
				elseif b.type == "Market" then mult *= 1.25 ^ branchTier(pd, "gold") end
				local amount = def.baseRate * mult
				if b.type == "Farm" then y.food += amount
				elseif b.type == "Workshop" then y.production += amount
				elseif b.type == "Market" then y.gold += amount
				elseif b.type == "Library" then y.research += amount end
			end
		end
		for tileKey in pairs(s.claimed or {}) do
			local t = self.map.tileIndex[tileKey]
			if t and t.owner == pd.id then
				local ty = self:tileYield(t)
				y.food += ty.food
				y.production += ty.production
				y.gold += ty.gold
			end
		end
	end
	y.food *= self:incomeMultiplier(pd, "Food")
	y.production *= self:incomeMultiplier(pd, "Production")
	y.gold *= self:incomeMultiplier(pd, "Gold")
	local legacyMult = self:legacyMultiplier(pd)
	if legacyMult > 1 then
		y.food *= legacyMult
		y.production *= legacyMult
		y.gold *= legacyMult
	end
	-- Town Hall base income: every kingdom earns resources from its Town Hall each minute
	y.food += (pd.townHallBaseRate or self.TOWN_HALL_BASE_RATE or 1)
	y.production += (pd.townHallBaseRate or self.TOWN_HALL_BASE_RATE or 1)
	y.gold += (pd.townHallBaseRate or self.TOWN_HALL_BASE_RATE or 1)
	-- Passive research: every kingdom earns a base trickle of Research Points,
	-- so the upgrade tree keeps moving even before a Library is built.
	y.research += self.PASSIVE_RESEARCH or 1
	local rm = 1
	if charHas(pd, "research25") then rm *= 1.25 end
	if charHas(pd, "research30") then rm *= 1.30 end
	y.research *= rm
	return y
end

function Game:tileYield(tile)
	local out = { food = 0, production = 0, gold = 0 }
	local mult = (tile and tile.yieldMult) or 1
	for _, res in ipairs(self:tileResources(tile)) do
		local ydef = self.TILE_YIELDS[res] or {}
		out.food += (ydef.food or 0) * mult
		out.production += (ydef.production or 0) * mult
		out.gold += (ydef.gold or 0) * mult
	end
	return out
end

-- ============ TECH ============
function Game:techRequired(pd, techId)
	local def = TechTree.byId[techId]
	if not def then return 99 end
	local req = def.cost or 30
	if charHas(pd, "techDiscount1") then
		req = math.floor(req * 0.85)
	end
	return math.max(1, req)
end

function Game:techUnlocked(pd, techId)
	local def = TechTree.byId[techId]
	if not def or not pd then return false end
	if not def.prevId then return true end
	return pd.techs ~= nil and pd.techs[def.prevId] == true
end

-- Next upgrade that can be bought (used by leader ultimates).
function Game:nextAvailableTech(pd)
	for _, t in ipairs(TechTree.TECHS) do
		if not pd.techs[t.id] and self:techUnlocked(pd, t.id) then return t.id end
	end
	return nil
end

function Game:addResearchPoints(pd, points)
	if not points or points <= 0 then return end
	pd.researchPoints = math.max(0, tonumber(pd.researchPoints) or 0) + points
end

local function unitRestLeft(unit, now)
	return math.max(0, (unit and tonumber(unit.cooldownUntil) or 0) - (now or os.time()))
end

function Game:unitRestLeft(unit, now)
	return unitRestLeft(unit, now)
end

function Game:isFrozen(pd, now)
	return (tonumber(pd and pd.frozenUntil) or 0) > (now or os.time())
end

function Game:applyTechEffects(pd, techId)
	if techId == "military" then
		for _, u in ipairs(pd.units or {}) do
			if not u.dead and u.kind == "warrior" then u.attack += 2 end
		end
	elseif techId == "fortification" then
		for _, u in ipairs(pd.units or {}) do
			if not u.dead then u.maxHp += 10; u.hp += 10 end
		end
	end
end

function Game:completeTech(pd, techId)
	local def = TechTree.byId[techId]
	if not def or pd.techs[techId] then return end
	pd.techs[techId] = true
	self:applyTechEffects(pd, techId)
	self:addEvent(pd.name .. " upgraded " .. def.name)
	self:markDirty(pd)
end

-- Buy the next upgrade in a branch with banked Research Points. Instant.
function Game:buyUpgrade(player, techId)
	local pd = self:getData(player)
	if not pd then return false, "Not in world" end
	local def = TechTree.byId[techId]
	if not def then return false, "Unknown upgrade" end
	if pd.techs[techId] then return false, def.name .. " is already owned" end
	if not self:techUnlocked(pd, techId) then return false, "Buy the previous upgrade first" end
	local cost = self:techRequired(pd, techId)
	local have = math.floor(tonumber(pd.researchPoints) or 0)
	if have < cost then return false, "Need " .. cost .. " Research Points" end
	pd.researchPoints = have - cost
	self:completeTech(pd, techId)
	return true, def.name .. " purchased"
end

function Game:selectResearch(player, techId)
	return self:buyUpgrade(player, techId)
end

-- ============ ACCRUAL ============
function Game:accrueFor(pd, now, capTime)
	now = now or os.time()
	capTime = capTime or now
	local last = pd.lastAccrual or now
	local endT = math.min(now, capTime)
	local elapsed = endT - last
	if elapsed <= 0 then
		pd.lastAccrual = math.max(last, endT)
		return 0
	end
	elapsed = math.min(elapsed, self.OFFLINE_CAP)
	local minutes = elapsed / 60
	local rates = self:computeRates(pd, now)
	local cap = self:storageCap(pd)
	local function add(res, amount)
		local cur = pd.resources[res] or 0
		local newValue = math.min(cap, cur + amount)
		pd.resources[res] = newValue
		return newValue - cur
	end
	add("Food", rates.food * minutes)
	add("Production", rates.production * minutes)
	local goldGained = add("Gold", rates.gold * minutes)
	if goldGained > 0 then
		pd.totalGoldEarned = (pd.totalGoldEarned or 0) + goldGained
		if pd.kingdom then pd.kingdom.totalGoldEarned = pd.totalGoldEarned end
	end
	if rates.research > 0 then
		self:addResearchPoints(pd, rates.research * minutes)
	end
	-- Slow defense regeneration: +1 DEF per minute up to max.
	for _, s in pairs(pd.settlements or {}) do
		local tile = self.map.tileIndex[s.tileKey]
		if tile and tile.isCity then
			local maxDef = self:settlementMaxDefense(pd, s)
			s.maxDefense = maxDef
			local cur = tonumber(s.defense) or maxDef
			local newDef = math.min(maxDef, cur + elapsed / 60)
			if newDef ~= cur then
				s.defense = newDef
				tile.cityDefense = newDef
				tile.cityMaxDefense = maxDef
				self:refreshCityDefense(tile)
			end
		end
	end
	pd.lastAccrual = math.max(last, endT)
	return elapsed
end

-- ============ KINGDOM CREATE / LOAD / SAVE ============
function Game:findStartTile(ownerId)
	local centers = {}
	for _, e in ipairs(self:allSettlements()) do
		table.insert(centers, e.tile)
	end
	for _, n in ipairs(self.neutralCities or {}) do
		table.insert(centers, n)
	end
	local count = #centers
	local n = tonumber(ownerId) or 1
	local angle = math.rad((n * 47 + count * 137.5) % 360)
	local radius = 115 + (count % 3) * 50
	local target = Vector3.new(math.clamp(math.cos(angle) * radius, -230, 230), 0, math.clamp(math.sin(angle) * radius, -205, 205))
	local mirrorPos = Vector3.new(0, 0, -22)
	local best, bestScore = nil, -math.huge
	local fallback, fallbackScore = nil, -math.huge
	for _, t in ipairs(self.map.tiles) do
		if not t.isCity and t.owner == nil and not t.chest then
			local ok = true
			for _, e in ipairs(self:allSettlements()) do
				if self:hexDistance(t, e.tile) < self.SETTLEMENT_MIN_DIST then ok = false; break end
			end
			if ok then
				for _, nc in ipairs(self.neutralCities or {}) do
					if self:hexDistance(t, nc) < self.NEUTRAL_MIN_DIST then ok = false; break end
				end
			end
			if ok and (t.position - mirrorPos).Magnitude > 50 then
				local score = -(t.position - target).Magnitude
				score += 8 * #self:tileResources(t)
				for _, nb in ipairs(self:neighbors(t.row, t.col)) do
					if not nb.isCity then score += 1.5 * #self:tileResources(nb) end
				end
				if score > bestScore then bestScore = score; best = t end
			else
				local ok2 = true
				for _, e in ipairs(self:allSettlements()) do
					if self:hexDistance(t, e.tile) < 3 then ok2 = false; break end
				end
				for _, nc in ipairs(self.neutralCities or {}) do
					if self:hexDistance(t, nc) < 2 then ok2 = false; break end
				end
				if ok2 then
					local score = -(t.position - target).Magnitude
					if score > fallbackScore then fallbackScore = score; fallback = t end
				end
			end
		end
	end
	return best or fallback or self.map.tileIndex["0:0"]
end

function Game:createSettlement(pd, center, opts)
	opts = opts or {}
	local now = os.time()
	pd.settlementCounter = (pd.settlementCounter or 0) + 1
	local sid = (pd.isBot and (tostring(pd.id) .. "_") or "s") .. tostring(pd.settlementCounter)
	self.cityNameIndex = math.max(self.cityNameIndex or 0, pd.cityNameIndex or 0) + 1
	pd.cityNameIndex = self.cityNameIndex
	local name = opts.name or self:nextCityName()
	local s = {
		id = sid, name = name, tileKey = center.key, isCapital = false,
		defense = 0, maxDefense = 0, radius = 1, claimed = {}, expandProgress = 0,
		buildings = {}, buildJob = nil,
	}
	local thRecord = {
		type = "TownHall", level = 1, finishAt = opts.finishAt or 0, damagedUntil = 0, builtAt = now,
	}
	s.buildings[center.key] = thRecord
	center.building = thRecord
	pd.settlements[sid] = s
	center.isCity = true
	center.cityOwner = pd.id
	center.cityId = sid
	center.cityName = name
	center.settlementId = sid
	if opts.makeCapital or not pd.capitalId or not pd.settlements[pd.capitalId] then
		pd.capitalId = sid
	end
	if not pd.startTileKey then pd.startTileKey = center.key end
	s.isCapital = pd.capitalId == sid
	center.isCapital = s.isCapital
	self:claimInitialSettlementTiles(pd, s)
	s.maxDefense = self:settlementMaxDefense(pd, s)
	s.defense = opts.defense or s.maxDefense
	center.cityDefense = s.defense
	center.cityMaxDefense = s.maxDefense
	self:buildCityModel(center)

	if opts.prebuilt then
		local picks = {}
		local used = { [center.key] = true }
		for _, kind in ipairs({ "Farm", "Workshop", "Market", "Library" }) do
			local def = Buildings.DEFS[kind]
			local best, bestScore = nil, -math.huge
			for _, nb in ipairs(self:neighbors(center.row, center.col)) do
				if not used[nb.key] and not nb.isCity and not nb.chest and (nb.owner == nil or nb.owner == pd.id) then
					local score = 0
					if self:tileHasResource(nb, def.matchResource) then score += 10 end
					score += #self:tileResources(nb)
					score += math.random() * 0.01
					if score > bestScore then bestScore = score; best = nb end
				end
			end
			if best then
				used[best.key] = true
				table.insert(picks, best)
				local b = { type = kind, level = 1, finishAt = 0, damagedUntil = 0, builtAt = now }
				s.buildings[best.key] = b
				best.building = b
				self:buildBuildingModel(best, b)
			end
		end
	end
	return s
end

function Game:makePd(player, kingdom, data)
	local ownerId = tostring(player.UserId)
	local now = os.time()
	kingdom.ownerId = ownerId
	kingdom.name = player.Name
	kingdom.resources = kingdom.resources or { Food = 100, Production = 50, Gold = 100 }
	for _, res in ipairs({ "Food", "Production", "Gold" }) do
		kingdom.resources[res] = tonumber(kingdom.resources[res]) or self.START_RESOURCES[res]
	end
	kingdom.chars = kingdom.chars or {}
	kingdom.techs = kingdom.techs or {}
	kingdom.researchPoints = tonumber(kingdom.researchPoints) or 50 -- TEMP TEST SEED
	kingdom.researchProgress = kingdom.researchProgress or {}
	-- Banked-RP migration: old per-tech progress becomes Research Points.
	do
		local banked = 0
		for _, v in pairs(kingdom.researchProgress) do banked += math.floor(tonumber(v) or 0) end
		if banked > 0 then kingdom.researchPoints += banked end
		kingdom.researchProgress = {}
		kingdom.research = nil
	end
	-- Migrate the old flat techs into branch marks: Expansion folds into
	-- Drill Manuals (army MK I) and Mining into Trade Guilds (gold MK I).
	if kingdom.techs.expansion then kingdom.techs.military = true; kingdom.techs.expansion = nil end
	if kingdom.techs.mining then kingdom.techs.trade = true; kingdom.techs.mining = nil end
	kingdom.settlements = kingdom.settlements or {}
	kingdom.mirrorCooldown = kingdom.mirrorCooldown or { mid = 0, endgame = 0 }
	kingdom.mirrorCooldown.mid = tonumber(kingdom.mirrorCooldown.mid) or 0
	kingdom.mirrorCooldown.endgame = tonumber(kingdom.mirrorCooldown.endgame) or 0
	kingdom.unitCounter = tonumber(kingdom.unitCounter) or 0
	kingdom.settlementCounter = tonumber(kingdom.settlementCounter) or 0
	kingdom.cityNameIndex = tonumber(kingdom.cityNameIndex) or 0
	kingdom.units = type(kingdom.units) == "table" and kingdom.units or {}
	self.cityNameIndex = math.max(self.cityNameIndex or 0, kingdom.cityNameIndex)

	local pd = {
		id = ownerId, player = player, name = player.Name, color = self:colorForId(ownerId),
		offline = false, kingdom = kingdom, data = data,
		resources = kingdom.resources, chars = kingdom.chars, techs = kingdom.techs,
		researchPoints = kingdom.researchPoints or 0,
		settlements = kingdom.settlements, mirrorCooldown = kingdom.mirrorCooldown,
		units = {},
		energy = tonumber(kingdom.energy) or 0,
		tokens = tonumber(kingdom.tokens) or 0,
		prophecyPulls = tonumber(kingdom.prophecyPulls) or 0,
		legacyPoints = tonumber(kingdom.legacyPoints) or 0,
		totalGoldEarned = tonumber(kingdom.totalGoldEarned) or 0,
		explored = kingdom.explored or {}, exploredNew = {}, visible = {}, exploredSent = false,
		frozenUntil = tonumber(kingdom.frozenUntil) or 0, marchTicks = 0, blitzTicks = 0, goldRushTicks = 0, incomeMultTicks = 0,
		incomeMultUntil = tonumber(kingdom.incomeMultUntil) or 0,
		goldRushUntil = tonumber(kingdom.goldRushUntil) or 0,
		capitalId = kingdom.capitalId, startTileKey = kingdom.startTileKey,
		shieldUntil = tonumber(kingdom.shieldUntil) or 0,
		respawnAt = tonumber(kingdom.respawnAt) or 0,
		lastAccrual = tonumber(kingdom.lastAccrual) or now,
		logoutAt = tonumber(kingdom.logoutAt) or 0,
		unitCounter = kingdom.unitCounter, settlementCounter = kingdom.settlementCounter,
		cityNameIndex = kingdom.cityNameIndex,
		pendingFeedback = nil, lastOfflineSave = 0, heroGroup = nil,
	}
	return pd
end

function Game:syncKingdom(pd)
	local k = pd.kingdom
	if not k then return end
	local now = os.time()
	k.ownerId = pd.id
	k.name = pd.name
	k.energy = pd.energy or 0
	k.tokens = pd.tokens or 0
	k.researchPoints = math.floor(tonumber(pd.researchPoints) or 0)
	k.researchProgress = {}
	k.research = nil
	k.prophecyPulls = pd.prophecyPulls or 0
	k.legacyPoints = pd.legacyPoints or 0
	k.totalGoldEarned = pd.totalGoldEarned or 0
	k.mirrorCooldown = pd.mirrorCooldown
	k.shieldUntil = pd.shieldUntil or 0
	k.respawnAt = (pd.respawnAt and pd.respawnAt > 0) and pd.respawnAt or nil
	k.capitalId = pd.capitalId
	k.startTileKey = pd.startTileKey
	k.unitCounter = pd.unitCounter or 0
	k.settlementCounter = pd.settlementCounter or 0
	k.cityNameIndex = pd.cityNameIndex or 0
	k.explored = pd.explored
	k.lastAccrual = pd.lastAccrual or now
	k.logoutAt = pd.logoutAt or 0
	k.lastSeen = now
	k.frozenUntil = pd.frozenUntil or 0
	k.incomeMultUntil = (pd.incomeMultUntil and pd.incomeMultUntil > 0) and pd.incomeMultUntil or nil
	k.goldRushUntil = (pd.goldRushUntil and pd.goldRushUntil > 0) and pd.goldRushUntil or nil
	if not pd.offline then
		k.units = {}
		for _, u in ipairs(pd.units or {}) do
			if not u.dead and u.tile then
				table.insert(k.units, {
					uid = u.uid, kind = u.kind, tileKey = u.tile.key,
					hp = math.floor(u.hp + 0.5), maxHp = math.floor(u.maxHp + 0.5),
				})
			end
		end
	end
end

function Game:markDirty(pd)
	if not pd then return end
	self:syncKingdom(pd)
	if pd.player then
		Persistence:markDirty(pd.player)
	elseif pd.offline and pd.data and Persistence.saveOffline then
		local now = os.clock()
		if now - (pd.lastOfflineSave or 0) >= 5 then
			pd.lastOfflineSave = now
			local data = pd.data
			task.spawn(function()
				Persistence:saveOffline(pd.id, data)
			end)
		end
	end
end

function Game:beforeSave(player)
	local pd = self:getData(player)
	if pd and not pd.offline then
		self:syncKingdom(pd)
	end
end

function Game:removePresence(pd)
	if not pd then return end
	for _, u in ipairs(pd.units or {}) do
		if u.part then u.part:Destroy() end
	end
	pd.units = {}
	if pd.heroGroup then pd.heroGroup:Destroy(); pd.heroGroup = nil end
	for _, t in ipairs(self.map.tiles) do
		if t.owner == pd.id or t.cityOwner == pd.id then
			self:destroyBuildingModel(t)
			self:destroyConstruction(t)
			if t.cityModel then t.cityModel:Destroy(); t.cityModel = nil end
			t.owner = nil
			t.settlementId = nil
			t.building = nil
			t.isCity = false
			t.cityOwner = nil
			t.cityId = nil
			t.cityName = nil
			t.isCapital = false
			t.cityDefense = nil
			t.cityMaxDefense = nil
			t.cityDefenseLabel = nil
			t.cityOwnerLabel = nil
			t.cityModel = nil
			self:refreshTileColor(t)
		end
	end
end

function Game:applyKingdomToMap(pd)
	for sid, s in pairs(pd.settlements or {}) do
		local center = self.map.tileIndex[s.tileKey]
		if center then
			s.id = s.id or sid
			s.buildings = s.buildings or {}
			if not s.buildings[s.tileKey] then
				s.buildings[s.tileKey] = { type = "TownHall", level = 1, finishAt = 0, damagedUntil = 0, builtAt = os.time() }
			end
			center.isCity = true
			center.cityOwner = pd.id
			center.cityId = s.id
			center.cityName = s.name
			center.settlementId = s.id
			center.isCapital = pd.capitalId == s.id
			self:restoreSettlementClaims(pd, s)
			local maxDef = self:settlementMaxDefense(pd, s)
			s.maxDefense = maxDef
			s.defense = math.clamp(tonumber(s.defense) or maxDef, 0, maxDef)
			center.cityDefense = s.defense
			center.cityMaxDefense = maxDef
			self:buildCityModel(center)
			for tileKey, b in pairs(s.buildings) do
				if tileKey ~= s.tileKey then
					local tile = self.map.tileIndex[tileKey]
					if tile then
						tile.building = b
						self:buildBuildingModel(tile, b)
					end
				end
			end
			-- The Town Hall lives on the city tile itself; keep tile.building in
			-- sync so upgrades through the normal tile path find it.
			center.building = s.buildings[s.tileKey]
			if s.buildJob then
				local jt = self.map.tileIndex[s.buildJob.tileKey]
				if jt then self:buildConstructionModel(jt, s.buildJob, pd.id) end
			end
		end
	end
end

function Game:restoreUnits(pd, now)
	local fallbackTile = nil
	if pd.capitalId and pd.settlements[pd.capitalId] then
		fallbackTile = self.map.tileIndex[pd.settlements[pd.capitalId].tileKey]
	end
	fallbackTile = fallbackTile or self.map.tileIndex[pd.startTileKey or ""] or self:findStartTile(pd.id)
	local recs = pd.kingdom.units or {}
	for _, rec in ipairs(recs) do
		local tile = self.map.tileIndex[rec.tileKey or ""]
		if not tile or (tile.isCity and tile.cityOwner ~= pd.id) then tile = fallbackTile end
		if tile then
			local num = tonumber(tostring(rec.uid or ""):match("%d+")) or 0
			if num > (pd.unitCounter or 0) then pd.unitCounter = num end
			self:spawnUnit(pd.id, pd, rec.kind, tile, { uid = rec.uid, hp = rec.hp, maxHp = rec.maxHp })
		end
	end
end

function Game:spawnStarterUnits(pd, center)
	local spawnTiles = {}
	local used = {}
	for _, nb in ipairs(self:neighbors(center.row, center.col)) do
		if not nb.building and not used[nb.key] then
			table.insert(spawnTiles, nb)
			used[nb.key] = true
		end
	end
	if #spawnTiles < 3 then
		for _, t in ipairs(self:tilesInRadius(center, 2)) do
			if #spawnTiles >= 3 then break end
			if not used[t.key] and not t.building and not t.isCity then
				table.insert(spawnTiles, t)
				used[t.key] = true
			end
		end
	end
	for i, kind in ipairs({ "settler", "scout", "warrior" }) do
		self:spawnUnit(pd.id, pd, kind, spawnTiles[i] or center)
	end
end

function Game:joinWorld(player, data)
	local ownerId = tostring(player.UserId)
	local existing = self.playerData[ownerId]
	if existing then
		self:removePresence(existing)
		self.playerData[ownerId] = nil
	end
	local now = os.time()
	local k = data.kingdom
	local isNew = false
	if type(k) ~= "table" or not k.createdAt then
		isNew = true
		k = {
			version = 1, createdAt = now, lastSeen = now, logoutAt = 0,
			shieldUntil = now + self.NEW_KINGDOM_SHIELD,
			resources = { Food = self.START_RESOURCES.Food, Production = self.START_RESOURCES.Production, Gold = self.START_RESOURCES.Gold },
			chars = {}, energy = 0, tokens = 0, techs = {}, researchPoints = 50, -- TEMP TEST SEED
			settlements = {}, units = {}, unitCounter = 0, settlementCounter = 0,
			cityNameIndex = 0, capitalId = nil, startTileKey = nil,
			lastAccrual = now, respawnAt = nil, prophecyPulls = 0,
			mirrorCooldown = { mid = 0, endgame = 0 },
		}
		data.kingdom = k
		local profile = data.profile or {}
		local starterId = profile.active
		if not starterId or not LeaderGacha.LeaderData[starterId] then
			local commons = { "Steward", "Merchant", "Scholar" }
			starterId = commons[math.random(#commons)]
		end
		k.chars.starter = starterId
		local pd = self:makePd(player, k, data)
		pd.shieldUntil = k.shieldUntil
		self.playerData[ownerId] = pd
		local center = self:findStartTile(ownerId)
		k.startTileKey = center.key
		self:createSettlement(pd, center, { prebuilt = true, makeCapital = true })
		self:spawnStarterUnits(pd, center)
		self:spawnHeroes(player, pd, center)
		self:markDirty(pd)
		return pd, true
	end

	local pd = self:makePd(player, k, data)
	pd.offline = false
	pd.player = player
	pd.name = player.Name
	k.name = player.Name
	self.playerData[ownerId] = pd

	local logoutAt = tonumber(k.logoutAt) or 0
	if logoutAt <= 0 then logoutAt = tonumber(k.lastSeen) or now end
	local capTime = math.min(now, logoutAt + self.OFFLINE_CAP)
	pd.lastAccrual = tonumber(k.lastAccrual) or logoutAt
	local beforeF = pd.resources.Food or 0
	local beforeP = pd.resources.Production or 0
	local beforeG = pd.resources.Gold or 0
	local accrued = self:accrueFor(pd, now, capTime)
	pd.offlineGain = {
		Food = math.floor(math.max(0, (pd.resources.Food or 0) - beforeF)),
		Production = math.floor(math.max(0, (pd.resources.Production or 0) - beforeP)),
		Gold = math.floor(math.max(0, (pd.resources.Gold or 0) - beforeG)),
		seconds = accrued or 0,
	}
	pd.lastAccrual = now

	pd.exploredSent = false
	pd.exploredNew = {}
	pd.frozenUntil = 0; pd.marchTicks = 0; pd.blitzTicks = 0; pd.incomeMultTicks = 0; pd.goldRushTicks = 0

	self:applyKingdomToMap(pd)
	self:restoreUnits(pd, now)
	self:processKingdom(pd, now, true)
	self:ensureCapital(pd)
	if not pd.capitalId and (not pd.respawnAt or pd.respawnAt <= 0) then
		pd.respawnAt = now + self.RESPAWN_SECONDS
	end
	if pd.respawnAt and pd.respawnAt > 0 and pd.respawnAt <= now then
		self:respawnSettler(pd, now)
	end
	local focusTile = nil
	if pd.capitalId and pd.settlements[pd.capitalId] then
		focusTile = self.map.tileIndex[pd.settlements[pd.capitalId].tileKey]
	end
	focusTile = focusTile or self.map.tileIndex[pd.startTileKey or ""]
	self:spawnHeroes(player, pd, focusTile)
	for _, s in pairs(pd.settlements) do
		local t = self.map.tileIndex[s.tileKey]
		if t then self:refreshCityOwnerLabel(t) end
	end
	self:markDirty(pd)
	return pd, false
end

function Game:leaveWorld(player)
	local pd = self:getData(player)
	if not pd or pd.offline then return end
	local now = os.time()
	self:accrueFor(pd, now, now)
	self:processKingdom(pd, now, false)
	pd.lastAccrual = now
	pd.logoutAt = now
	pd.shieldUntil = now + self.SHIELD_SECONDS
	self:syncKingdom(pd)
	if pd.player then Persistence:markDirty(pd.player) end
	pd.data = Persistence:get(player) or pd.data
	pd.offline = true
	pd.player = nil
	for _, u in ipairs(pd.units or {}) do
		if u.part then u.part:Destroy() end
	end
	pd.units = {}
	if pd.heroGroup then pd.heroGroup:Destroy(); pd.heroGroup = nil end
	for _, s in pairs(pd.settlements) do
		local t = self.map.tileIndex[s.tileKey]
		if t then self:refreshCityOwnerLabel(t) end
	end
end

-- ============ UNITS ============
Game.SLOT_MODELS = { starter = "Lion", mid = "Owl", endgame = "Beetle" }

function Game:spawnHeroes(player, pd, tile)
	local models = game:GetService("ReplicatedStorage"):FindFirstChild("CharModels")
	if not models or not tile or not player then return end
	local root = workspace:FindFirstChild("Heroes")
	if not root then
		root = Instance.new("Folder")
		root.Name = "Heroes"
		root.Parent = workspace
	end
	local group = Instance.new("Model")
	group.Name = "Heroes_" .. tostring(player.Name)
	local offsets = {
		starter = Vector3.new(-4.4, 0, -2.0),
		mid = Vector3.new(0, 0, -4.4),
		endgame = Vector3.new(4.4, 0, -2.0),
	}
	if pd.heroGroup then
		pd.heroGroup:Destroy()
		pd.heroGroup = nil
	end
	for slot, modelName in pairs(Game.SLOT_MODELS) do
		local srcModel = models:FindFirstChild(modelName)
		if srcModel and pd.chars[slot] then
			local hero = srcModel:Clone()
			hero.Name = slot .. "_" .. modelName
			pcall(function() hero:ScaleTo(0.5) end)
			for _, d in ipairs(hero:GetDescendants()) do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
					d.CanQuery = false
					d.CastShadow = false
				end
			end
			local pos = tile.position + offsets[slot]
			hero:PivotTo(CFrame.new(pos + Vector3.new(0, 2.6, 0)))
			hero.Parent = group

			local ring = Instance.new("Part")
			ring.Name = "Ring_" .. slot
			ring.Shape = Enum.PartType.Cylinder
			ring.Size = Vector3.new(0.2, 5.2, 5.2)
			ring.CFrame = CFrame.new(pos + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90))
			ring.Anchored = true
			ring.CanCollide = false
			ring.CanQuery = false
			ring.CastShadow = false
			ring.Material = Enum.Material.Neon
			ring.Color = pd.color
			ring.Transparency = 0.25
			ring.Parent = group
		end
	end
	group.Parent = root
	pd.heroGroup = group
end

function Game:ownedTiles(ownerId)
	local res = {}
	for _, t in ipairs(self.map.tiles) do
		if t.owner == ownerId then table.insert(res, t) end
	end
	return res
end

function Game:ownedCities(ownerId)
	local res = {}
	for _, t in ipairs(self.map.tiles) do
		if t.isCity and t.cityOwner == ownerId then table.insert(res, t) end
	end
	return res
end

function Game:unitCounts(pd)
	local counts = { settler = 0, scout = 0, warrior = 0 }
	for _, u in ipairs(pd.units or {}) do
		if not u.dead then
			counts[u.kind] = (counts[u.kind] or 0) + 1
		end
	end
	return counts
end

function Game:unitTotal(pd)
	local counts = self:unitCounts(pd)
	return counts.settler + counts.scout + counts.warrior
end

function Game:queuedUnitCount(pd)
	local n = 0
	for _, s in pairs(pd.settlements or {}) do
		for _ in ipairs(s.trainQueue or {}) do n += 1 end
	end
	return n
end

function Game:unitCost(pd, kind)
	local def = self.UNIT_TYPES[kind]
	if not def then return 0, 0 end
	local food, prod = def.food, def.prod
	if kind == "settler" and (hasTech(pd, "expansion") or hasTech(pd, "military")) then
		food, prod = 40, 24
	end
	if charHas(pd, "foodCost15") then
		food = math.floor(food * 0.85)
	end
	if charHas(pd, "prodCost20") then
		prod = math.floor(prod * 0.8)
	end
	return food, prod
end

function Game:unitMoves(pd, kind)
	local def = self.UNIT_TYPES[kind]
	local moves = def and def.moves or 1
	if hasTech(pd, "logistics") then
		moves += 1
	end
	if (kind == "scout" or kind == "settler") and charHas(pd, "pathfinder") then
		moves += 1
	end
	if pd and (pd.marchTicks or 0) > 0 then
		moves += 1
	end
	local cap = self.UNIT_MOVE_CAPS[kind]
	if cap then
		moves = math.min(moves, cap)
	end
	return math.max(1, moves)
end

function Game:buildUnitModel(kind, color)
	return require(script.Parent:WaitForChild("UnitModels")).build(kind, color)
end
function Game:spawnUnit(ownerId, pd, kind, tile, opts)
	opts = opts or {}
	local def = self.UNIT_TYPES[kind]
	if not def or not tile then return nil end
	local maxHp = def.hp
	if hasTech(pd, "fortification") then maxHp += 10 end
	if charHas(pd, "unitHp5") then maxHp += 5 end
	local attack = def.attack
	if kind == "warrior" then
		if hasTech(pd, "military") then attack += 2 end
		if charHas(pd, "warriorAtk2") then attack += 2 end
	end

	local uidPrefix = ownerId .. "_"
	local uid = opts.uid
	if not uid then
		pd.unitCounter = (pd.unitCounter or 0) + 1
		uid = "u" .. tostring(pd.unitCounter)
	else
		uid = tostring(uid)
		if string.sub(uid, 1, #uidPrefix) == uidPrefix then
			uid = string.sub(uid, #uidPrefix + 1)
		end
		local num = tonumber(uid:match("%d+")) or 0
		if num > (pd.unitCounter or 0) then pd.unitCounter = num end
	end
	uid = uidPrefix .. tostring(uid)
	local model = self:buildUnitModel(kind, pd.color)
	model:SetAttribute("UnitUid", uid)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d:SetAttribute("UnitUid", uid)
			d.CanQuery = true
		end
	end
	model.Parent = self.unitsFolder

	local unit = {
		uid = uid,
		kind = kind,
		owner = ownerId,
		tile = tile,
		hp = tonumber(opts.hp) or maxHp,
		maxHp = tonumber(opts.maxHp) or maxHp,
		attack = attack,
		part = model,
		dead = false,
		cooldownUntil = 0,
		slot = #pd.units + 1,
	}
	table.insert(pd.units, unit)
	self:refreshUnitPosition(unit)
	return unit
end

local UNIT_MODEL_HALF_HEIGHT = { settler = 1.7, scout = 1.4, warrior = 2.2 }
local CITY_UNIT_RING = {
	Vector3.new(0, 0, 5.1),
	Vector3.new(-4.42, 0, -2.55),
	Vector3.new(4.42, 0, -2.55),
}

function Game:refreshUnitPosition(unit)
	if not unit.part or not unit.part.Parent then return end
	local tile = unit.tile
	if not tile then return end
	-- Seat the body on the tile top (lift 0.04 + thickness 0.6 / 2 = 0.34)
	-- so the model cannot appear to hover over a neighboring hex.
	local restY = 0.34 + (UNIT_MODEL_HALF_HEIGHT[unit.kind] or 1.5)
	if tile.isCity then
		local off = CITY_UNIT_RING[((unit.slot - 1) % #CITY_UNIT_RING) + 1]
		unit.part:PivotTo(CFrame.new(tile.position + Vector3.new(0, restY, 0) + off))
		return
	end
	local offsets = { Vector3.new(0, 0, 0), Vector3.new(2.5, 0, 1.5), Vector3.new(-2.5, 0, 1.5) }
	local off = offsets[((unit.slot - 1) % 3) + 1]
	unit.part:PivotTo(CFrame.new(tile.position + Vector3.new(0, restY, 0) + off))
end

function Game:consumeUnit(unit)
	unit.dead = true
	if unit.part then
		unit.part:Destroy()
		unit.part = nil
	end
end

function Game:destroyUnit(unit)
	if unit.dead then return end
	unit.dead = true
	if unit.part then
		local pos = unit.part:GetPivot().Position
		local color = unit.part.PrimaryPart and unit.part.PrimaryPart.Color or Color3.fromRGB(255, 90, 90)
		self:deathBurst(pos, color)
		unit.part:Destroy()
		unit.part = nil
	end
end

function Game:cleanupUnits(pd)
	for i = #pd.units, 1, -1 do
		local u = pd.units[i]
		if u.dead or not u.part or not u.part.Parent then
			if u.part then u.part:Destroy() end
			table.remove(pd.units, i)
		end
	end
	for i, u in ipairs(pd.units) do
		u.slot = i
		self:refreshUnitPosition(u)
	end
end

function Game:deathBurst(pos, color)
	local part = Instance.new("Part")
	part.Size = Vector3.new(1, 1, 1)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.Position = pos
	part.Parent = workspace
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(color)
	pe.Lifetime = NumberRange.new(0.3, 0.6)
	pe.Speed = NumberRange.new(6, 12)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Rate = 0
	pe.Parent = part
	pe:Emit(24)
	task.delay(1, function()
		part:Destroy()
	end)
end

function Game:showDamage(tile, amount, color)
	if not tile or not tile.part then return end
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.new(0, 60, 0, 30)
	billboard.StudsOffset = Vector3.new(0, 4, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = tile.part

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.TextColor3 = color or Color3.fromRGB(255, 80, 80)
	label.TextStrokeTransparency = 0
	label.TextScaled = true
	label.Font = Enum.Font.BuilderSansExtraBold
	label.Text = "-" .. tostring(amount)
	label.Parent = billboard

	local tween = TweenService:Create(billboard, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		StudsOffset = Vector3.new(0, 9, 0),
	})
	local fade = TweenService:Create(label, TweenInfo.new(0.8), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	tween:Play()
	fade:Play()
	task.delay(0.9, function()
		billboard:Destroy()
	end)
end

function Game:enemyUnitOn(tile, ownerId)
	for other, opd in pairs(self.playerData) do
		if other ~= ownerId then
			for _, u in ipairs(opd.units or {}) do
				if not u.dead and u.tile == tile then
					return u
				end
			end
		end
	end
	return nil
end

function Game:findUnitByUid(pd, uid)
	if not pd or not uid then return nil end
	for _, u in ipairs(pd.units or {}) do
		if not u.dead and u.uid == uid then return u end
	end
	return nil
end

function Game:isShielded(pd)
	return pd ~= nil and (pd.shieldUntil or 0) > os.time()
end

function Game:isHostileCity(tile, ownerId)
	if tile == nil or tile.isCity ~= true or tile.cityOwner == ownerId then return false end
	if tile.cityOwner ~= nil then
		local opd = self.playerData[tile.cityOwner]
		if opd and self:isShielded(opd) then return false end
	end
	return true
end

function Game:movesLeft(pd, unit, now)
	if not pd or not unit then return 0 end
	if unitRestLeft(unit, now) > 0 then return 0 end
	return self:unitMoves(pd, unit.kind)
end

function Game:restUnit(pd, unit)
	unit.cooldownUntil = os.time() + self.UNIT_REST_SECONDS
end

-- Shortest path up to maxSteps, blocked by enemy units and hostile cities.
function Game:pathTo(fromTile, targetTile, ownerId, maxSteps)
	if not fromTile or not targetTile then return nil end
	if fromTile == targetTile then return {} end
	local prev = { [fromTile.key] = false }
	local frontier = { fromTile }
	for _ = 1, math.max(0, maxSteps) do
		local nextFrontier = {}
		for _, t in ipairs(frontier) do
			for _, n in ipairs(self:neighbors(t.row, t.col)) do
				if prev[n.key] == nil then
					local hostileCity = n.isCity and n.cityOwner ~= ownerId
					if not hostileCity and not self:enemyUnitOn(n, ownerId) then
						prev[n.key] = t
						if n == targetTile then
							local path = {}
							local cur = n
							while cur and cur ~= fromTile do
								table.insert(path, 1, cur)
								cur = prev[cur.key]
							end
							return path
						end
						table.insert(nextFrontier, n)
					end
				end
			end
		end
		frontier = nextFrontier
	end
	return nil
end

function Game:reachableTiles(pd, unit)
	local out = {}
	if not pd or not unit or not unit.tile then return out end
	local maxSteps = self:movesLeft(pd, unit)
	if maxSteps <= 0 then return out end
	local seen = { [unit.tile.key] = true }
	local frontier = { unit.tile }
	for _ = 1, maxSteps do
		local nextFrontier = {}
		for _, t in ipairs(frontier) do
			for _, n in ipairs(self:neighbors(t.row, t.col)) do
				if not seen[n.key] then
					local hostileCity = n.isCity and n.cityOwner ~= pd.id
					if not hostileCity and not self:enemyUnitOn(n, pd.id) then
						seen[n.key] = true
						table.insert(out, n.key)
						table.insert(nextFrontier, n)
					end
				end
			end
		end
		frontier = nextFrontier
	end
	table.sort(out)
	return out
end

function Game:moveUnit(player, uid, targetKey)
	local pd = self:getData(player)
	if not pd or pd.offline then return false, "Not in world" end
	if type(uid) ~= "string" or type(targetKey) ~= "string" then return false, "Invalid request" end
	local unit = self:findUnitByUid(pd, uid)
	if not unit or not unit.tile then return false, "No unit" end
	local target = self.map.tileIndex[targetKey]
	if not target then return false, "Unknown tile" end
	if self:isFrozen(pd) then return false, "Your units are frozen" end
	local rest = unitRestLeft(unit)
	if rest > 0 then return false, "Unit is resting - ready in " .. rest .. "s" end
	local left = self:movesLeft(pd, unit)
	if left <= 0 then return false, "This unit cannot move" end
	local path = self:pathTo(unit.tile, target, pd.id, left)
	if not path then return false, "Cannot reach that tile" end
	if #path == 0 then return false, "Already there" end
	local steps = math.min(#path, left)
	for i = 1, steps do unit.tile = path[i] end
	self:restUnit(pd, unit)
	self:addEnergy(pd, 5)
	local chestText = ""
	local chest = unit.tile.chest
	if chest and not chest.opened then
		local tokens, gained, rewardRes = self:openChest(pd.id, pd, chest)
		if tokens and tokens > 0 then
			chestText = " · opened a chest (+" .. tokens .. " tokens, +" .. tostring(gained or 0) .. " " .. tostring(rewardRes or "") .. ")"
		end
	end
	self:refreshUnitPosition(unit)
	self:markDirty(pd)
	local def = self.UNIT_TYPES[unit.kind]
	return true, string.format("%s moved %d hex%s%s",
		def and def.name or "Unit", steps, steps == 1 and "" or "es", chestText)
end

-- Instant unit actions (no turns/AP): settle here or attack adjacent target.
function Game:unitAction(player, uid, action)
	local pd = self:getData(player)
	if not pd or pd.offline then return false, "Not in world" end
	if type(uid) ~= "string" then return false, "Invalid request" end
	local unit = self:findUnitByUid(pd, uid)
	if not unit or unit.dead or not unit.tile then return false, "No unit" end
	if self:isFrozen(pd) then return false, "Your units are frozen" end
	local rest = unitRestLeft(unit)
	if rest > 0 then return false, "Unit is resting - ready in " .. rest .. "s" end
	if action == "settle" then
		if unit.kind ~= "settler" then return false, "Only a Settler can settle" end
		if not self:unitSettleOrder(unit, pd.id, pd) then
			return false, "Cannot settle here - too close to a city or no room"
		end
		self:addEnergy(pd, 10)
		self:markDirty(pd)
		return true, "New settlement founded"
	elseif action == "combat" then
		if unit.kind ~= "warrior" then return false, "Only a Warrior can attack" end
		local targetKind = self:warriorAdjacentTarget(unit)
		if not targetKind then return false, "No adjacent enemy - move next to one first" end
		local kills, captures = self:unitCombatOrder(unit, pd.id, pd)
		self:addEnergy(pd, 15 + kills * 10 + captures * 10)
		if not unit.dead then self:restUnit(pd, unit) end
		self:cleanupUnits(pd)
		self:markDirty(pd)
		return true, "Attacked"
	end
	return false, "Unknown action"
end

function Game:breakShield(pd)
	if pd and (pd.shieldUntil or 0) > os.time() then
		pd.shieldUntil = 0
		self:addEvent(pd.name .. "'s shield is broken (they attacked)")
	end
end

function Game:isAdjacentToTerritory(tile, ownerId)
	for _, n in ipairs(self:neighbors(tile.row, tile.col)) do
		if n.owner == ownerId then return true end
	end
	return false
end

-- ============ MOVEMENT / TARGETS ============
function Game:canSettle(tile, ownerId)
	local pd = self.playerData[ownerId]
	if not tile or not pd or tile.isCity or tile.building then return false end
	if tile.chest then return false end
	if self:enemyUnitOn(tile, ownerId) then return false end
	if tile.owner ~= nil and tile.owner ~= ownerId then return false end
	local count = 0
	for _ in pairs(pd.settlements or {}) do count += 1 end
	if count >= self.MAX_SETTLEMENTS then return false end
	for _, e in ipairs(self:allSettlements()) do
		if e.ownerId ~= ownerId and self:hexDistance(e.tile, tile) < self.SETTLEMENT_MIN_DIST then
			return false
		end
		if e.ownerId == ownerId and self:hexDistance(e.tile, tile) < 3 then
			return false
		end
	end
	for _, nc in ipairs(self.neutralCities or {}) do
		if self:hexDistance(nc, tile) < 3 then return false end
	end
	return true
end

function Game:canFoundAt(tile, ownerId)
	return self:canSettle(tile, ownerId)
end

function Game:bestSettleTile(ownerId, fromTile)
	local mine = self:ownedTiles(ownerId)
	local pd = self.playerData[ownerId]
	local count = 0
	for _ in pairs((pd and pd.settlements) or {}) do count += 1 end
	if count >= self.MAX_SETTLEMENTS then return nil end
	local best, bestValue = nil, -math.huge
	for _, tile in ipairs(self.map.tiles) do
		if tile.owner == nil and self:canSettle(tile, ownerId) then
			local adjacent = (#mine == 0)
			local adjCount = 0
			for _, n in ipairs(self:neighbors(tile.row, tile.col)) do
				if n.owner == ownerId then
					adjacent = true
					adjCount += 1
				end
			end
			if adjacent then
				local score = 1 + adjCount
				for _, res in ipairs(self:tileResources(tile)) do
					score += res == "Food" and 2 or 1
				end
				local d = 0
				if fromTile then d = (tile.position - fromTile.position).Magnitude end
				local value = score * 10 - d / 4
				if value > bestValue then
					bestValue = value
					best = tile
				end
			end
		end
	end
	return best
end

function Game:stepToward(unit, targetTile, pd)
	if not targetTile or not unit.tile then return false end
	local curDist = (targetTile.position - unit.tile.position).Magnitude
	if curDist < 0.1 then return false end
	local best, bestDist = nil, math.huge
	for _, t in ipairs(self:neighbors(unit.tile.row, unit.tile.col)) do
		local hostileCity = t.isCity and t.cityOwner ~= unit.owner
		if not self:enemyUnitOn(t, unit.owner) and not hostileCity then
			local d = (targetTile.position - t.position).Magnitude
			if d < bestDist then
				bestDist = d
				best = t
			end
		end
	end
	if not best or bestDist >= curDist - 0.01 then
		return false
	end
	unit.tile = best
	self:refreshUnitPosition(unit)
	return true
end

function Game:scoutTarget(unit, ownerId)
	local best, bestD = nil, math.huge
	for _, chest in ipairs(self.chests or {}) do
		if not chest.opened then
			local d = (chest.tile.position - unit.tile.position).Magnitude
			if d < bestD then
				bestD = d
				best = chest.tile
			end
		end
	end
	if best then return best end
	for _, t in ipairs(self.map.tiles) do
		if t.isCity and t.cityOwner == nil then
			local d = (t.position - unit.tile.position).Magnitude
			if d < bestD then
				bestD = d
				best = t
			end
		end
	end
	if best then return best end
	for _, t in ipairs(self.map.tiles) do
		if t.owner == nil then
			local d = (t.position - unit.tile.position).Magnitude
			if d < bestD then
				bestD = d
				best = t
			end
		end
	end
	return best
end

function Game:warriorTarget(unit)
	local best, bestD = nil, math.huge
	for _, t in ipairs(self.map.tiles) do
		if self:isHostileCity(t, unit.owner) then
			local d = (t.position - unit.tile.position).Magnitude
			if d < bestD then
				bestD = d
				best = t
			end
		end
	end
	for other, opd in pairs(self.playerData) do
		if other ~= unit.owner then
			for _, u in ipairs(opd.units or {}) do
				if not u.dead and u.tile then
					local d = (u.tile.position - unit.tile.position).Magnitude
					if d < bestD then
						bestD = d
						best = u.tile
					end
				end
			end
		end
	end
	if best then return best end
	for _, t in ipairs(self.map.tiles) do
		if t.owner == nil and not t.isCity then
			local d = (t.position - unit.tile.position).Magnitude
			if d < bestD then
				bestD = d
				best = t
			end
		end
	end
	return best
end

function Game:warriorAdjacentTarget(unit)
	local city = nil
	for _, t in ipairs(self:neighbors(unit.tile.row, unit.tile.col)) do
		local enemy = self:enemyUnitOn(t, unit.owner)
		if enemy then
			return "unit", enemy
		end
		if not city and self:isHostileCity(t, unit.owner) then
			city = t
		end
	end
	if city then return "city", city end
	return nil, nil
end

function Game:attackUnit(unit, enemy)
	local pd = self.playerData[unit.owner]
	local dmg = unit.attack or 1
	if unit.kind == "warrior" and (pd.blitzTicks or 0) > 0 then
		dmg += 4
	end
	enemy.hp -= dmg
	self:showDamage(enemy.tile, dmg, pd and pd.color)
	if enemy.part and enemy.part.PrimaryPart then
		local body = enemy.part.PrimaryPart
		local orig = body.Color
		body.Color = Color3.fromRGB(255, 255, 255)
		task.delay(0.1, function()
			if body and body.Parent then
				body.Color = orig
			end
		end)
	end
	local epd = self.playerData[enemy.owner]
	if epd and epd ~= pd then
		self:breakShield(pd)
		if not epd.offline then Persistence:markDirty(epd.player) end
	end
	if enemy.hp <= 0 then
		self:destroyUnit(enemy)
		return true
	end
	return false
end

function Game:attackCity(unit, city)
	local pd = self.playerData[unit.owner]
	if not pd or not city or not city.isCity then return 0, 0 end
	local cityName = tostring(city.cityName or "city")
	local defOwner = city.cityOwner
	if defOwner ~= nil then
		local opd = self.playerData[defOwner]
		if opd and self:isShielded(opd) then
			self:addEvent(pd.name .. " cannot attack " .. cityName .. " - shielded")
			return 0, 0
		end
		self:breakShield(pd)
	end
	local dmg = unit.attack or 1
	if unit.kind == "warrior" and (pd.blitzTicks or 0) > 0 then
		dmg += 4
	end
	if city.cityDefense == nil or city.cityMaxDefense == nil then
		self:resetCityDefense(city)
	end
	city.cityDefense = math.max(0, city.cityDefense - dmg)
	if city.cityOwner and city.settlementId then
		local opd = self.playerData[city.cityOwner]
		local s = opd and opd.settlements and opd.settlements[city.settlementId]
		if s then s.defense = city.cityDefense end
	end
	self:showDamage(city, dmg, pd.color)
	self:refreshCityDefense(city)
	if city.cityDefense <= 0 then
		local ok, capMsg = self:captureCity(unit.owner, city)
		if ok then return 0, 1 end
		self:addEvent(capMsg or ("Could not capture " .. cityName))
		return 0, 0
	end
	self:addEvent(pd.name .. " attacked " .. cityName .. " for " .. dmg .. " (DEF " .. math.floor(city.cityDefense) .. "/" .. math.floor(city.cityMaxDefense) .. ")")
	return 0, 0
end

function Game:unitExploreOrder(unit, ownerId, pd)
	local opened = 0
	local moves = self:unitMoves(pd, unit.kind)
	for _ = 1, moves do
		if unit.dead then break end
		local chest = unit.tile.chest
		if chest and not chest.opened then
			self:openChest(ownerId, pd, chest)
			opened += 1
			break
		end
		local target = self:scoutTarget(unit, ownerId)
		if not target then break end
		if not self:stepToward(unit, target, pd) then break end
	end
	return opened
end

function Game:unitSettleOrder(unit, ownerId, pd)
	if not unit or unit.dead or not unit.tile then return false end
	if not self:canSettle(unit.tile, ownerId) then return false end
	if self:foundCity(ownerId, unit.tile) then
		self:consumeUnit(unit)
		return true
	end
	return false
end

function Game:unitCombatOrder(unit, ownerId, pd)
	if not unit or unit.dead or not unit.tile then return 0, 0 end
	pd = pd or self.playerData[unit.owner]
	local kills, captures = 0, 0
	-- Attacks only strike an adjacent target; movement is player-controlled.
	local targetKind, target = self:warriorAdjacentTarget(unit)
	if targetKind then
		if targetKind == "unit" then
			if self:attackUnit(unit, target) then kills += 1 end
		else
			local k, c = self:attackCity(unit, target)
			kills += k
			captures += c
		end
	else
		self:addEvent(pd.name .. "'s Warrior has no adjacent target")
	end
	return kills, captures
end

function Game:exploreAct(ownerId, pd)
	local opened = 0
	for _, unit in ipairs(pd.units) do
		if not unit.dead and (unit.kind == "scout" or unit.kind == "settler") then
			local chest = unit.tile.chest
			if chest and not chest.opened then
				self:openChest(ownerId, pd, chest)
				opened += 1
			else
				local moves = self:unitMoves(pd, unit.kind)
				for _ = 1, moves do
					if unit.dead then break end
					if unit.kind == "settler" then
						if self:canSettle(unit.tile, ownerId) then
							if self:foundCity(ownerId, unit.tile) then
								self:consumeUnit(unit)
								break
							end
							break
						end
						local target = self:bestSettleTile(ownerId, unit.tile)
						if not target then break end
						if not self:stepToward(unit, target, pd) then break end
						if self:canSettle(unit.tile, ownerId) and self:foundCity(ownerId, unit.tile) then
							self:consumeUnit(unit)
							break
						end
					else
						local chest2 = unit.tile.chest
						if chest2 and not chest2.opened then
							self:openChest(ownerId, pd, chest2)
							opened += 1
							break
						end
						local target = self:scoutTarget(unit, ownerId)
						if not target then break end
						if not self:stepToward(unit, target, pd) then break end
					end
				end
			end
		end
	end
	return opened
end

function Game:combatAct(ownerId, pd)
	local kills, captures = 0, 0
	for _, unit in ipairs(pd.units) do
		if not unit.dead and unit.kind == "warrior" then
			local k, c = self:unitCombatOrder(unit, ownerId, pd)
			kills += k
			captures += c
		end
	end
	return kills, captures
end

function Game:openChest(ownerId, pd, chest)
	if not chest or chest.opened then return 0 end
	chest.opened = true
	local now = os.time()
	chest.respawnAt = now + math.random(self.CHEST_RESPAWN_MIN, self.CHEST_RESPAWN_MAX)
	local tokens = math.random(10, 20)
	pd.tokens += tokens
	local cap = self:storageCap(pd)
	-- Reward the player's lowest-stock resource so a chest always helps where it hurts.
	local rewardRes, lowest = nil, math.huge
	for _, res in ipairs({ "Food", "Production", "Gold" }) do
		local amt = tonumber(pd.resources[res]) or 0
		if amt < lowest then
			lowest = amt
			rewardRes = res
		end
	end
	local before = tonumber(pd.resources[rewardRes]) or 0
	local after = math.min(cap, before + (self.CHEST_RESOURCE_REWARD or 20))
	pd.resources[rewardRes] = after
	local gained = after - before
	local bonus = ", +" .. tostring(gained) .. " " .. rewardRes
	if chest.model then
		local pivot = chest.model:GetPivot()
		self:deathBurst(pivot.Position, Color3.fromRGB(255, 205, 80))
		chest.model:Destroy()
		chest.model = nil
	end
	self:addEvent(pd.name .. " opened a chest: +" .. tokens .. " tokens" .. bonus)
	pd.lastChest = { tokens = tokens, gained = gained, res = rewardRes, tileKey = chest.tile and chest.tile.key, at = now }
	return tokens, gained, rewardRes
end

function Game:updateChests(now)
	now = now or os.time()
	for _, chest in ipairs(self.chests or {}) do
		if chest.opened and chest.respawnAt and now >= chest.respawnAt then
			local t = chest.tile
			if t and t.chest == chest and not t.isCity and not t.building and not t.owner then
				chest.opened = false
				chest.respawnAt = nil
				if not chest.model then
					chest.model = HexMap:buildChest(t, self.chestsFolder)
				end
			else
				chest.respawnAt = now + 1800
			end
		end
	end
end

-- ============ FOUND / CAPTURE ============
function Game:foundCity(ownerId, tile)
	local pd = self.playerData[ownerId]
	if not pd or not tile then return false end
	if not self:canSettle(tile, ownerId) then return false end
	local isNewCapital = not pd.capitalId or not pd.settlements[pd.capitalId]
	local s = self:createSettlement(pd, tile, { makeCapital = isNewCapital, prebuilt = false })
	if isNewCapital then
		self:addEvent(pd.name .. " founded Capital " .. tostring(s.name))
	else
		self:addEvent(pd.name .. " founded " .. tostring(s.name))
	end
	self:markDirty(pd)
	return true
end

function Game:ensureCapital(pd)
	if not pd then return end
	local has = pd.capitalId and pd.settlements[pd.capitalId] ~= nil
	if not has then
		local firstSid = nil
		for sid in pairs(pd.settlements or {}) do firstSid = sid; break end
		pd.capitalId = firstSid
		for sid, s in pairs(pd.settlements or {}) do
			local t = self.map.tileIndex[s.tileKey]
			local cap = (sid == firstSid)
			s.isCapital = cap
			if t and not pd.offline then
				t.isCapital = cap
				if t.cityModel then self:buildCityModel(t) end
			end
		end
	end
	if not pd.capitalId then
		if (pd.respawnAt or 0) <= 0 then
			pd.respawnAt = os.time() + self.RESPAWN_SECONDS
		end
	else
		pd.respawnAt = 0
	end
end

function Game:captureCity(ownerId, tile)
	local pd = self.playerData[ownerId]
	if not pd or not tile or not tile.isCity then return false, "Not a city" end
	local now = os.time()
	local defOwner = tile.cityOwner
	if defOwner == ownerId then return false, "Already yours" end
	local opd = defOwner and self.playerData[defOwner] or nil
	if opd and self:isShielded(opd) then
		return false, "That kingdom is shielded"
	end
	local loot = { Food = 0, Production = 0, Gold = 0 }

	if defOwner == nil then
		-- Neutral (PvE) city: convert into a new settlement if under the cap, else raid it.
		local count = 0
		for _ in pairs(pd.settlements or {}) do count += 1 end
		if count >= self.MAX_SETTLEMENTS then
			local cap = self:storageCap(pd)
			pd.resources.Gold = math.min(cap, (pd.resources.Gold or 0) + 60)
			pd.tokens = (pd.tokens or 0) + 8
			tile.cityDefense = self.NEUTRAL_DEF
			tile.cityMaxDefense = self.NEUTRAL_DEF
			self:refreshCityDefense(tile)
			self:addEvent(pd.name .. " raided free city " .. tostring(tile.cityName) .. " (+60 Gold, +8 tokens) - settlement cap reached")
			self:markDirty(pd)
			return true, "Raided " .. tostring(tile.cityName) .. " (+60 Gold, +8 tokens). Settlement cap reached (" .. self.MAX_SETTLEMENTS .. ")."
		end
		for i = #(self.neutralCities or {}), 1, -1 do
			if self.neutralCities[i] == tile then table.remove(self.neutralCities, i) end
		end
		local name = tile.cityName
		-- Release the NPC city's claimed territory so the new settlement can claim it.
		local neutralClaims = {}
		for k in pairs(tile.neutralClaimed or { [tile.key] = true }) do
			neutralClaims[k] = true
			local ct = self.map.tileIndex[k]
			if ct then
				ct.owner = nil
				ct.settlementId = nil
				self:refreshTileColor(ct)
			end
		end
		tile.neutralClaimed = nil
		tile.neutralNextExpandAt = nil
		if tile.cityModel then tile.cityModel:Destroy(); tile.cityModel = nil end
		tile.cityOwner = ownerId
		tile.isCapital = false
		local isNewCapital = not pd.capitalId or not pd.settlements[pd.capitalId]
		local s = self:createSettlement(pd, tile, { makeCapital = isNewCapital, prebuilt = false, name = name, def = nil })
		for k in pairs(neutralClaims) do
			if k ~= tile.key then
				local ct = self.map.tileIndex[k]
				if ct then self:claimTileForSettlement(pd, s, ct) end
			end
		end
		self:updateSettlementRadius(s)
		if isNewCapital then pd.capitalId = s.id end
		tile.isCapital = pd.capitalId == s.id
		s.isCapital = tile.isCapital
		self:buildCityModel(tile)
		if charHas(pd, "conqueror") then
			pd.resources.Gold = math.min(self:storageCap(pd), (pd.resources.Gold or 0) + 30)
		end
		self:addEvent(pd.name .. " captured free city " .. tostring(name))
		self:markDirty(pd)
		return true, "Captured " .. tostring(name) .. "!"
	end

	if not opd then return false, "No defender data" end
	local sid = tile.settlementId
	local s = sid and opd.settlements and opd.settlements[sid] or nil
	if not s then return false, "No settlement data" end

	-- Loot (capped).
	local defRes = opd.resources or {}
	for _, res in ipairs({ "Food", "Production", "Gold" }) do
		local take = math.floor((tonumber(defRes[res]) or 0) * self.LOOT_RATE)
		take = math.min(take, self.LOOT_CAP[res] or 0)
		if charHas(pd, "conqueror") and res == "Gold" then take = math.floor(take * 1.5) end
		take = math.max(0, take)
		defRes[res] = math.max(0, (tonumber(defRes[res]) or 0) - take)
		loot[res] = take
	end
	local cap = self:storageCap(pd)
	pd.resources.Food = math.min(cap, (pd.resources.Food or 0) + loot.Food)
	pd.resources.Production = math.min(cap, (pd.resources.Production or 0) + loot.Production)
	pd.resources.Gold = math.min(cap, (pd.resources.Gold or 0) + loot.Gold)

	-- Release defender's claim on these tiles (clears old models).
	self:releaseSettlementClaims(opd, s)
	opd.settlements[sid] = nil
	if opd.capitalId == sid then
		local newCap = nil
		for nsid in pairs(opd.settlements) do newCap = nsid; break end
		opd.capitalId = newCap
		for nsid, ns in pairs(opd.settlements) do
			local nt = self.map.tileIndex[ns.tileKey]
			local isCap = (nsid == newCap)
			ns.isCapital = isCap
			if nt then
				nt.isCapital = isCap
				if not opd.offline and nt.cityModel then self:buildCityModel(nt) end
			end
		end
	end
	if not opd.capitalId and not opd.offline then
		opd.respawnAt = now + self.RESPAWN_SECONDS
	elseif not opd.capitalId then
		opd.respawnAt = now + self.RESPAWN_SECONDS
	end

	-- Transfer settlement to capturer under a fresh settlement id.
	pd.settlementCounter = (pd.settlementCounter or 0) + 1
	local newSid = "s" .. tostring(pd.settlementCounter)
	s.id = newSid
	s.tileKey = tile.key
	s.isCapital = false
	s.buildJob = nil
	s.trainQueue = {}
	s.buildings = s.buildings or {}
	for tileKey, b in pairs(s.buildings) do
		b.damagedUntil = now + self.CAPTURE_DAMAGE_SECONDS
		b.finishAt = 0
		if tileKey == tile.key then b.type = "TownHall"; b.level = math.max(1, math.min(3, b.level or 1)) end
	end
	if not s.buildings[tile.key] then
		s.buildings[tile.key] = { type = "TownHall", level = 1, finishAt = 0, damagedUntil = now + self.CAPTURE_DAMAGE_SECONDS, builtAt = now }
	end
	tile.building = s.buildings[tile.key]
	pd.settlements[newSid] = s
	tile.owner = ownerId
	tile.isCity = true
	tile.cityOwner = ownerId
	tile.cityId = newSid
	tile.settlementId = newSid
	tile.isCapital = false
	tile.cityDefense = nil
	tile.cityMaxDefense = nil
	s.claimed = s.claimed or {}
	for tileKey in pairs(s.claimed) do
		local bt = self.map.tileIndex[tileKey]
		if bt then
			bt.owner = ownerId
			bt.settlementId = newSid
			self:refreshTileColor(bt)
		end
	end
	self:restoreSettlementClaims(pd, s)
	for tileKey, b in pairs(s.buildings) do
		local bt = self.map.tileIndex[tileKey]
		if bt and tileKey ~= tile.key then
			bt.building = b
			self:buildBuildingModel(bt, b)
		end
	end
	s.maxDefense = self:settlementMaxDefense(pd, s)
	s.defense = s.maxDefense
	tile.cityDefense = s.defense
	tile.cityMaxDefense = s.maxDefense
	self:buildCityModel(tile)
	self:addEvent(pd.name .. " captured " .. tostring(s.name) .. " from " .. tostring(opd.name)
		.. " (loot: " .. loot.Food .. "F " .. loot.Production .. "P " .. loot.Gold .. "G)")
	self:syncKingdom(pd)
	Persistence:markDirty(pd.player)
	self:markDirty(opd)
	return true, "Captured " .. tostring(s.name) .. "!"
end

function Game:respawnSettler(pd, now)
	if not pd then return end
	if pd.capitalId and pd.settlements[pd.capitalId] then
		pd.respawnAt = 0
		return
	end
	if self:unitTotal(pd) >= self:kingdomUnitCap(pd, now) then
		pd.respawnAt = now + 30
		return
	end
	local startTile = self.map.tileIndex[pd.startTileKey or ""]
	local spawnTile = nil
	if startTile then
		if not startTile.isCity and not startTile.building and (startTile.owner == nil or startTile.owner == pd.id) then
			spawnTile = startTile
		else
			for _, t in ipairs(self:tilesInRadius(startTile, 4)) do
				if not t.isCity and not t.building and not t.chest and (t.owner == nil or t.owner == pd.id) then
					spawnTile = t
					break
				end
			end
		end
	end
	spawnTile = spawnTile or self:findStartTile(pd.id)
	pd.respawnAt = 0
	self:spawnUnit(pd.id, pd, "settler", spawnTile)
	self:addEvent(pd.name .. " received a free Settler to rebuild")
	self:markDirty(pd)
end

-- ============ BUILDINGS / TRAINING ACTIONS ============
function Game:countBuildingType(pd, btype, excludeSid, excludeTileKey)
	local n = 0
	for sid, s in pairs(pd.settlements or {}) do
		for tileKey, b in pairs(s.buildings or {}) do
			if b.type == btype and not (sid == excludeSid and tileKey == excludeTileKey) then
				n += 1
			end
		end
	end
	return n
end

function Game:canAfford(pd, cost)
	if not cost then return true end
	return (pd.resources.Food or 0) >= (cost.Food or 0)
		and (pd.resources.Production or 0) >= (cost.Production or 0)
		and (pd.resources.Gold or 0) >= (cost.Gold or 0)
end

function Game:payCost(pd, cost)
	if not self:canAfford(pd, cost) then return false end
	pd.resources.Food -= cost.Food or 0
	pd.resources.Production -= cost.Production or 0
	pd.resources.Gold -= cost.Gold or 0
	return true
end

function Game:startBuild(player, tileKey, btype)
	local pd = self:getData(player)
	if not pd or pd.offline then return false, "Not in world" end
	if type(tileKey) ~= "string" or type(btype) ~= "string" then return false, "Invalid request" end
	local def = Buildings.DEFS[btype]
	if not def or not def.buildable then return false, "Cannot build that" end
	local tile = self.map.tileIndex[tileKey]
	if not tile then return false, "Unknown tile" end
	if tile.owner ~= pd.id then return false, "You do not own that tile" end
	if tile.isCity or tile.building then return false, "That tile already has a building" end
	if tile.chest then return false, "Open the chest on that tile first" end
	local s = tile.settlementId and pd.settlements[tile.settlementId] or nil
	if not s then return false, "That tile is not part of a settlement" end
	if s.buildJob then
		local jdef = Buildings.DEFS[s.buildJob.type]
		return false, "This settlement is already building " .. tostring(jdef and jdef.name or s.buildJob.type)
	end
	local otherCount = self:countBuildingType(pd, btype)
	local cost, time = Buildings.costFor(btype, 1, otherCount)
	if not self:canAfford(pd, cost) then return false, "Need " .. Buildings.costText(cost) end
	self:payCost(pd, cost)
	local now = os.time()
	local job = { type = btype, tileKey = tileKey, targetLevel = 1, finishAt = now + time, startedAt = now, isUpgrade = false }
	s.buildJob = job
	self:buildConstructionModel(tile, job, pd.id)
	if not pd.isBot then self:addEvent(pd.name .. " started " .. def.name .. " (" .. Buildings.timeText(time) .. ")") end
	self:markDirty(pd)
	return true, def.name .. " started (" .. Buildings.timeText(time) .. ")"
end

function Game:startUpgrade(player, tileKey)
	local pd = self:getData(player)
	if not pd or pd.offline then return false, "Not in world" end
	if type(tileKey) ~= "string" then return false, "Invalid request" end
	local tile = self.map.tileIndex[tileKey]
	if not tile then return false, "Unknown tile" end
	if tile.owner ~= pd.id then return false, "You do not own that tile" end
	local s = tile.settlementId and pd.settlements[tile.settlementId] or nil
	if not s then return false, "Not part of a settlement" end
	-- Town Hall records live in the settlement table; other buildings also
	-- mirror onto the tile. Accept either so the city tile can be upgraded.
	local b = tile.building or s.buildings[tileKey]
	if not b then return false, "No building on that tile" end
	local def = Buildings.DEFS[b.type]
	if not def then return false, "Unknown building" end
	local now = os.time()
	if (b.finishAt or 0) > now then return false, "Still under construction" end
	if s.buildJob then return false, "This settlement is already building" end
	local level = math.clamp(tonumber(b.level) or 1, 1, def.maxLevel or 3)
	if level >= (def.maxLevel or 3) then return false, def.name .. " is already max level" end
	local targetLevel = level + 1
	local otherCount = self:countBuildingType(pd, b.type, s.id, tileKey)
	local cost, time = Buildings.costFor(b.type, targetLevel, otherCount)
	if not self:canAfford(pd, cost) then return false, "Need " .. Buildings.costText(cost) end
	self:payCost(pd, cost)
	local job = { type = b.type, tileKey = tileKey, targetLevel = targetLevel, finishAt = now + time, startedAt = now, isUpgrade = true }
	s.buildJob = job
	self:destroyBuildingModel(tile)
	self:buildConstructionModel(tile, job, pd.id)
	if not pd.isBot then self:addEvent(pd.name .. " started upgrading " .. def.name .. " to L" .. tostring(targetLevel) .. " (" .. Buildings.timeText(time) .. ")") end
	self:markDirty(pd)
	return true, def.name .. " L" .. tostring(targetLevel) .. " upgrade started (" .. Buildings.timeText(time) .. ")"
end

function Game:completeBuildJob(pd, s, now)
	local job = s.buildJob
	if not job then return false end
	if now < (job.finishAt or 0) then return false end
	local online = not pd.offline
	local tile = self.map.tileIndex[job.tileKey]
	s.buildJob = nil
	local def = Buildings.DEFS[job.type]
	if job.isUpgrade then
		local b = s.buildings[job.tileKey]
		if b then
			b.level = math.clamp(job.targetLevel or ((b.level or 1) + 1), 1, (def and def.maxLevel) or 3)
			b.finishAt = job.finishAt or now
			if b.type == "TownHall" then
				if tile then tile.building = b end
				if online and tile then
					self:destroyConstruction(tile)
					self:updateSettlementRadius(s)
					self:buildCityModel(tile)
				end
			elseif online and tile then
				self:destroyConstruction(tile)
				self:buildBuildingModel(tile, b)
			end
		end
	else
		local b = { type = job.type, level = job.targetLevel or 1, finishAt = job.finishAt or now, damagedUntil = 0, builtAt = now }
		s.buildings[job.tileKey] = b
		if online and tile then
			self:destroyConstruction(tile)
			tile.building = b
			self:buildBuildingModel(tile, b)
		end
	end
	if online and tile and tile.isCity then
		local maxDef = self:settlementMaxDefense(pd, s)
		local old = s.maxDefense or maxDef
		s.maxDefense = maxDef
		s.defense = math.min(maxDef, math.max(0, (s.defense or 0) + math.max(0, maxDef - old)))
		tile.cityMaxDefense = maxDef
		tile.cityDefense = s.defense
		self:refreshCityDefense(tile)
	end
	if online and not pd.isBot then
		self:addEvent(pd.name .. " completed " .. ((def and def.name) or job.type) .. (job.isUpgrade and (" L" .. tostring(job.targetLevel)) or ""))
	end
	return true
end

function Game:barracksLevel(s, now)
	local lvl = 0
	local thLvl = 0
	for _, b in pairs((s and s.buildings) or {}) do
		if b.type == "Barracks" and (b.finishAt or 0) <= now then
			lvl = math.max(lvl, math.clamp(tonumber(b.level) or 1, 1, 3))
		end
		if b.type == "TownHall" and (b.finishAt or 0) <= now then
			thLvl = math.max(thLvl, math.clamp(tonumber(b.level) or 1, 1, 3))
		end
	end
	return lvl, thLvl
end

-- Town Hall owns training: unit cap and queue size come from Town Hall level.
-- Barracks is optional and only speeds training up (15% faster per level).
function Game:townHallUnitCap(thLvl)
	thLvl = math.clamp(math.floor(tonumber(thLvl) or 1), 1, 3)
	return 10 + 20 * (thLvl - 1)
end

function Game:townHallQueueLimit(thLvl)
	thLvl = math.clamp(math.floor(tonumber(thLvl) or 1), 1, 3)
	return 2 + 2 * thLvl
end

function Game:trainingDuration(kind, bl, thLvl)
	local baseTime = self.BARRACKS_TIME[kind] or 120
	bl = math.clamp(math.floor(tonumber(bl) or 0), 0, 3)
	thLvl = math.clamp(math.floor(tonumber(thLvl) or 1), 1, 3)
	local mult = (1 - 0.15 * bl) * (0.9 ^ math.max(0, thLvl - 1))
	return math.max(10, math.floor(baseTime * mult + 0.5))
end

function Game:kingdomTownHallLevel(pd, now)
	now = now or os.time()
	local best = 1
	for _, s in pairs((pd and pd.settlements) or {}) do
		local _, th = self:barracksLevel(s, now)
		best = math.max(best, th)
	end
	return best
end

function Game:kingdomUnitCap(pd, now)
	return self:townHallUnitCap(self:kingdomTownHallLevel(pd, now))
end


function Game:processKingdom(pd, now, isJoin)
	now = now or os.time()
	local online = not pd.offline
	local changed = false
	for _, s in pairs(pd.settlements or {}) do
		if s.buildJob and now >= (s.buildJob.finishAt or 0) then
			if self:completeBuildJob(pd, s, now) then changed = true end
		end
		-- Real-time claim growth, so an AFK kingdom keeps expanding.
		local expandInterval = pd.isBot and (self.NEUTRAL_EXPAND_SECONDS or 600) or self.EXPAND_SECONDS
		if self:claimCount(s) < self:settlementCap(s) then
			if (s.expandAt or 0) <= 0 then s.expandAt = now + expandInterval end
			if now >= s.expandAt then
				local expanded = self:expandSettlement(pd, s, false)
				s.expandAt = now + expandInterval
				if expanded then changed = true end
			end
		end
		local q = s.trainQueue
		if q and #q > 0 then
			local center = self.map.tileIndex[s.tileKey]
			local guard = 0
			while #q > 0 and now >= (q[1].finishAt or 0) and guard < 8 do
				guard += 1
				if online then
					if self:unitTotal(pd) >= self:kingdomUnitCap(pd, now) then break end
					local entry = table.remove(q, 1)
					local tile = center
					if not tile or (tile.isCity and tile.cityOwner ~= pd.id) then tile = nil end
					tile = tile or self:findStartTile(pd.id)
					local unit = self:spawnUnit(pd.id, pd, entry.kind, tile)
					if unit then
						local def = self.UNIT_TYPES[entry.kind]
						if not pd.isBot then self:addEvent(pd.name .. " trained " .. (def and def.name or entry.kind)) end
						changed = true
					end
				else
					local k = pd.kingdom
					if not k then break end
					k.units = type(k.units) == "table" and k.units or {}
					if #k.units >= self:kingdomUnitCap(pd, now) then break end
					local entry = table.remove(q, 1)
					local def = self.UNIT_TYPES[entry.kind]
					pd.unitCounter = (pd.unitCounter or 0) + 1
					local maxHp = (def and def.hp or 10)
					if hasTech(pd, "fortification") then maxHp += 10 end
					if charHas(pd, "unitHp5") then maxHp += 5 end
					table.insert(k.units, {
						uid = "u" .. tostring(pd.unitCounter), kind = entry.kind,
						tileKey = s.tileKey, hp = maxHp, maxHp = maxHp,
					})
					changed = true
				end
			end
		end
	end
	if online then self:cleanupUnits(pd) end
	return changed
end

function Game:resolveOwnedSettlement(pd, cityId)
	if not pd then return nil end
	if cityId ~= nil then
		local s = pd.settlements[cityId]
		if s then return s end
		for _, ss in pairs(pd.settlements) do
			local t = self.map.tileIndex[ss.tileKey]
			if t and t.cityId == cityId then return ss end
		end
		return nil
	end
	if pd.capitalId and pd.settlements[pd.capitalId] then return pd.settlements[pd.capitalId] end
	for _, ss in pairs(pd.settlements) do return ss end
	return nil
end

function Game:enqueueTrain(player, kind, cityId)
	local pd = self:getData(player)
	if not pd or pd.offline then return false, "Not in world" end
	local def = self.UNIT_TYPES[kind]
	if not def then return false, "Unknown unit" end
	local now = os.time()
	local s = self:resolveOwnedSettlement(pd, cityId)
	if not s then return false, "Found or capture a settlement first" end
	local bl, thLvl = self:barracksLevel(s, now)
	if thLvl <= 0 then thLvl = 1 end
	local dynamicCap = self:kingdomUnitCap(pd, now)
	s.trainQueue = s.trainQueue or {}
	local queueLimit = self:townHallQueueLimit(thLvl)
	if #s.trainQueue >= queueLimit then
		return false, "Training queue is full (" .. queueLimit .. ")"
	end
	if self:unitTotal(pd) + self:queuedUnitCount(pd) >= dynamicCap then
		return false, "Unit cap reached (" .. dynamicCap .. ")"
	end
	local food, prod = self:unitCost(pd, kind)
	if (pd.resources.Food or 0) < food or (pd.resources.Production or 0) < prod then
		return false, "Need " .. food .. " Food + " .. prod .. " Production"
	end
	pd.resources.Food -= food
	pd.resources.Production -= prod
	local duration = self:trainingDuration(kind, bl, thLvl)
	local startAt = now
	local last = s.trainQueue[#s.trainQueue]
	if last and (last.finishAt or 0) > startAt then startAt = last.finishAt end
	table.insert(s.trainQueue, { kind = kind, startedAt = startAt, finishAt = startAt + duration })
	if not pd.isBot then self:addEvent(pd.name .. " queued " .. def.name .. " at " .. tostring(s.name)) end
	self:markDirty(pd)
	return true, def.name .. " queued (" .. Buildings.timeText(duration) .. ")"
end

function Game:trainUnit(player, kind, free, cityId)
	local pd = self:getData(player)
	if not pd then return false, "Not in world" end
	local def = self.UNIT_TYPES[kind]
	if not def then return false, "Unknown unit" end
	if not free then return self:enqueueTrain(player, kind, cityId) end
	if self:unitTotal(pd) >= self:kingdomUnitCap(pd, os.time()) then return false, "Unit cap reached (" .. self:kingdomUnitCap(pd, os.time()) .. ")" end
	local s = self:resolveOwnedSettlement(pd, cityId)
	if not s then return false, "Found a settlement first" end
	local tile = self.map.tileIndex[s.tileKey]
	if not tile then return false, "Settlement tile missing" end
	self:spawnUnit(pd.id, pd, kind, tile)
	self:cleanupUnits(pd)
	return true, def.name .. " trained in " .. tostring(s.name)
end

-- ============ ENERGY / TECHS / TURNS ============
function Game:addEnergy(pd, amount)
	local bonus = 0
	if charHas(pd, "sovereign") then bonus += 5 end
	if charHas(pd, "oracle") then bonus += 1 end
	pd.energy = math.min(self.ENERGY_MAX, (pd.energy or 0) + amount + bonus)
end

function Game:applyCharPassiveToUnits(pd, id)
	if id == "Guardian" then
		for _, u in ipairs(pd.units or {}) do
			if not u.dead then
				u.maxHp += 5
				u.hp += 5
			end
		end
	end
end

-- ============ ULTIMATES / MIRROR ============
function Game:castUltimate(player, slot)
	local ownerId = self:ownerId(player)
	local pd = self.playerData[ownerId]
	if not pd or pd.offline then return false, "Not in world" end
	if slot ~= "starter" and slot ~= "mid" and slot ~= "endgame" then
		return false, "Unknown character slot"
	end
	local id = pd.chars[slot]
	if not id then return false, "No character in that slot yet" end
	local data = LeaderGacha:charData(id)
	if not data then return false, "Unknown character" end
	local cost = data.energyCost or 40
	if pd.energy < cost then return false, "Need " .. cost .. " Energy" end
	local ok, msg = self:applyUltimate(ownerId, pd, id, data)
	if not ok then return false, msg end
	pd.energy -= cost
	self:addEvent(pd.name .. " cast " .. tostring(data.ultimate))
	self:markDirty(pd)
	return true, data.ultimate .. "! " .. msg, data.ultimate
end

function Game:applyUltimate(ownerId, pd, id, data)
	local ultimate = data.ultimate
	local now = os.time()
	if ultimate == "Muster" then
		return self:trainUnit(ownerId, "settler", true)
	elseif ultimate == "Trade Wind" then
		pd.resources.Gold = math.min(self:storageCap(pd), (pd.resources.Gold or 0) + 50)
		return true, "+50 Gold"
	elseif ultimate == "Insight" then
		self:addResearchPoints(pd, 10)
		return true, "+10 Research Points"
	elseif ultimate == "Forced March" then
		for _, u in ipairs(pd.units or {}) do
			if u.kind == "scout" or u.kind == "settler" then u.cooldownUntil = 0 end
		end
		self:exploreAct(ownerId, pd)
		self:cleanupUnits(pd)
		return true, "Scouts and Settlers acted again"
	elseif ultimate == "Fortify" then
		for _, unit in ipairs(pd.units or {}) do
			if not unit.dead then
				unit.maxHp += 8
				unit.hp = unit.maxHp
			end
		end
		return true, "Units healed and gained +8 max HP"
	elseif ultimate == "Sabotage" then
		local stolen = 0
		for other, opd in pairs(self.playerData) do
			if other ~= ownerId and not opd.offline and not self:isShielded(opd) then
				local take = math.floor((opd.resources.Gold or 0) * 0.15)
				opd.resources.Gold -= take
				stolen += take
				opd.frozenUntil = os.time() + 30
				self:markDirty(opd)
			end
		end
		pd.resources.Gold = math.min(self:storageCap(pd), (pd.resources.Gold or 0) + stolen)
		return true, "Stole " .. stolen .. " Gold; rivals frozen 30s"
	elseif ultimate == "Decree" then
		local techId = self:nextAvailableTech(pd)
		if techId and self:techUnlocked(pd, techId) then self:completeTech(pd, techId) end
		local ok, msg = self:trainUnit(ownerId, "warrior", true)
		return true, "Upgrade completed" .. (ok and " and a free Warrior trained" or (" (" .. tostring(msg) .. ")"))
	elseif ultimate == "Supply Drop" then
		local cap = self:storageCap(pd)
		pd.resources.Food = math.min(cap, (pd.resources.Food or 0) + 40)
		pd.resources.Production = math.min(cap, (pd.resources.Production or 0) + 30)
		return true, "+40 Food, +30 Production"
	elseif ultimate == "Hidden Cache" then
		pd.tokens += 15
		return true, "+15 Prophecy Tokens"
	elseif ultimate == "Rally" or ultimate == "Blitz" then
		for _, u in ipairs(pd.units or {}) do u.cooldownUntil = 0 end
		local kills, captures = self:combatAct(ownerId, pd)
		self:cleanupUnits(pd)
		return true, "Warriors acted again (" .. kills .. " kills, " .. captures .. " cities)"
	elseif ultimate == "Tithes" then
		pd.resources.Gold = math.min(self:storageCap(pd), (pd.resources.Gold or 0) + 60)
		return true, "+60 Gold"
	elseif ultimate == "Blueprint" then
		local techId = self:nextAvailableTech(pd)
		if not techId then return false, "All upgrades owned" end
		self:completeTech(pd, techId)
		return true, "Completed an upgrade instantly"
	elseif ultimate == "Premonition" then
		for _, u in ipairs(pd.units or {}) do u.cooldownUntil = 0 end
		pd.tokens += 20
		return true, "All units ready now, +20 Tokens"
	elseif ultimate == "Aegis" then
		for _, unit in ipairs(pd.units or {}) do
			if not unit.dead then unit.hp = unit.maxHp end
		end
		local reinforced = 0
		for _, s in pairs(pd.settlements or {}) do
			local t = self.map.tileIndex[s.tileKey]
			if t and t.isCity then
				local maxDef = self:settlementMaxDefense(pd, s)
				s.maxDefense = maxDef
				s.defense = maxDef
				t.cityMaxDefense = maxDef
				t.cityDefense = maxDef
				self:refreshCityDefense(t)
				reinforced += 1
			end
		end
		return true, "Healed units and restored DEF in " .. reinforced .. " settlements"
	elseif ultimate == "Domination" then
		for _ = 1, 2 do self:combatAct(ownerId, pd) end
		local hit = 0
		for other, opd in pairs(self.playerData) do
			if other ~= ownerId then
				for _, u in ipairs(opd.units or {}) do
					if not u.dead and u.tile and self:isAdjacentToTerritory(u.tile, ownerId) then
						u.hp -= 8
						hit += 1
						if u.hp <= 0 then self:destroyUnit(u) end
					end
				end
				if not opd.offline then self:cleanupUnits(opd) end
			end
		end
		self:cleanupUnits(pd)
		return true, "Warriors acted twice; " .. hit .. " enemies hit"
	elseif ultimate == "Singularity" then
		local count = 0
		for _, t in ipairs(TechTree.TECHS) do
			if not pd.techs[t.id] then count += 1 end
		end
		self:addResearchPoints(pd, count * 5)
		return true, "+" .. (count * 5) .. " Research Points"
	elseif ultimate == "Golden Age" then
		pd.incomeMultUntil = math.max(pd.incomeMultUntil or 0, now) + 10 * 60
		return true, "Income doubled for 10 minutes"
	end
	return false, "No effect"
end

function Game:prophecyPull(player, tier)
	local ownerId = self:ownerId(player)
	local pd = self.playerData[ownerId]
	if not pd or pd.offline then
		return { ok = false, reason = "Enter the world first" }
	end
	if tier ~= "mid" and tier ~= "endgame" then
		return { ok = false, reason = "Unknown Prophecy pool" }
	end
	local now = os.time()
	pd.mirrorCooldown = pd.mirrorCooldown or { mid = 0, endgame = 0 }
	local readyAt = tonumber(pd.mirrorCooldown[tier]) or 0
	if readyAt > now then
		local label = (tier == "mid" and "Mid" or "Endgame")
		return { ok = false, reason = label .. " pool reopens in " .. Buildings.timeText(readyAt - now), cooldown = readyAt - now }
	end
	local cost = self.PROPHECY_COST[tier]
	if charHas(pd, "oracle") and (pd.prophecyPulls or 0) == 0 then
		cost = math.max(0, cost - 10)
	end
	if pd.tokens < cost then
		return { ok = false, reason = "Need " .. cost .. " Prophecy Tokens" }
	end
	local entry = LeaderGacha:rollProphecy(tier)
	if not entry then
		return { ok = false, reason = "The pool is empty" }
	end
	pd.tokens -= cost
	pd.prophecyPulls = (pd.prophecyPulls or 0) + 1
	pd.mirrorCooldown[tier] = now + self.MIRROR_COOLDOWN
	if self:hasChar(pd, entry.id) then
		local refund = math.floor(cost / 2)
		pd.tokens += refund
		pd.energy = math.min(self.ENERGY_MAX, (pd.energy or 0) + 10)
		self:addEvent(pd.name .. " pulled duplicate " .. entry.name .. " (+" .. refund .. " tokens, +10 Energy)")
		self:markDirty(pd)
		return {
			ok = true, duplicate = true, slot = tier, id = entry.id, name = entry.name,
			rarity = entry.rarity, refund = refund, cost = cost, tokens = pd.tokens,
			energy = math.floor(pd.energy), cooldown = self.MIRROR_COOLDOWN,
			reason = "Duplicate converted to tokens and Energy",
		}
	end
	pd.chars[tier] = entry.id
	self:applyCharPassiveToUnits(pd, entry.id)
	local focus = nil
	if pd.capitalId and pd.settlements[pd.capitalId] then
		focus = self.map.tileIndex[pd.settlements[pd.capitalId].tileKey]
	end
	focus = focus or self.map.tileIndex[pd.startTileKey or ""] or self:findStartTile(pd.id)
	self:spawnHeroes(pd.player, pd, focus)
	self:addEvent(pd.name .. " pulled " .. entry.name .. " (" .. entry.rarity .. ")")
	self:markDirty(pd)
	return {
		ok = true, duplicate = false, slot = tier, id = entry.id, name = entry.name,
		rarity = entry.rarity, passive = entry.passive, ultimate = entry.ultimate,
		ultimateDesc = entry.ultimateDesc, energyCost = entry.energyCost, cost = cost,
		tokens = pd.tokens, energy = math.floor(pd.energy), cooldown = self.MIRROR_COOLDOWN,
	}
end

-- ============ SNAPSHOT ============
function Game:snapshot(player)
	local ownerId = self:ownerId(player)
	local pd = self.playerData[ownerId]
	if not pd then return nil end
	local now = os.time()
	local owned = self:ownedTiles(ownerId)
	self:refreshVision(pd, owned)
	local counts = self:unitCounts(pd)
	local unitTotal = counts.settler + counts.scout + counts.warrior
	local queued = self:queuedUnitCount(pd)
	local rates = self:computeRates(pd, now)
	local cap = self:storageCap(pd)
	local hasSpy = charHas(pd, "spy")

	local chars = {}
	for _, slot in ipairs({ "starter", "mid", "endgame" }) do
		local id = pd.chars[slot]
		local data = id and LeaderGacha:charData(id) or nil
		if data then
			table.insert(chars, {
				slot = slot,
				id = id,
				name = data.name,
				rarity = data.rarity,
				passive = data.passive,
				ultimate = data.ultimate,
				ultimateDesc = data.ultimateDesc,
				cost = data.energyCost or 40,
				ready = (pd.energy or 0) >= (data.energyCost or 40),
			})
		else
			table.insert(chars, { slot = slot, name = "Empty Slot", rarity = "-", empty = true })
		end
	end

	local techList = {}
	local techCount = 0
	for _, t in ipairs(TechTree.TECHS) do
		local done = pd.techs[t.id] == true
		if done then techCount += 1 end
		table.insert(techList, {
			id = t.id,
			name = t.name,
			desc = t.desc,
			branch = t.branch,
			tier = t.tier,
			unlocked = self:techUnlocked(pd, t.id),
			required = self:techRequired(pd, t.id),
			done = done,
		})
	end

	local techBranches = {}
	for _, branch in ipairs({ "food", "gold", "army" }) do
		local tier = branchTier(pd, branch)
		techBranches[branch] = {
			tier = tier,
			bonusPct = math.floor(((1.25 ^ tier) - 1) * 100 + 0.5),
		}
	end

	local costs = {}
	for _, kind in ipairs(self.UNIT_ORDER) do
		local f, p = self:unitCost(pd, kind)
		costs[kind] = { food = f, prod = p, time = self.BARRACKS_TIME[kind] or 120 }
	end

	-- Settlements, owned tiles, buildings, build options.
	local settlements = {}
	local buildingList = {}
	local tileList = {}
	local settlementCount = 0
	for sid, s in pairs(pd.settlements or {}) do
		settlementCount += 1
		local bl, thLvlS = self:barracksLevel(s, now)
		if thLvlS <= 0 then thLvlS = 1 end
		local qList = {}
		for i, q in ipairs(s.trainQueue or {}) do
			local udef = self.UNIT_TYPES[q.kind]
			table.insert(qList, {
				kind = q.kind,
				name = udef and udef.name or tostring(q.kind),
				startedAt = q.startedAt or now,
				finishAt = q.finishAt or now,
				remaining = math.max(0, (q.finishAt or 0) - now),
				duration = math.max(1, (q.finishAt or 0) - (q.startedAt or now)),
				active = i == 1,
			})
		end
		local job = nil
		if s.buildJob then
			local jdef = Buildings.DEFS[s.buildJob.type]
			job = {
				type = s.buildJob.type,
				name = jdef and jdef.name or tostring(s.buildJob.type),
				tileKey = s.buildJob.tileKey,
				targetLevel = s.buildJob.targetLevel or 1,
				isUpgrade = s.buildJob.isUpgrade == true,
				finishAt = s.buildJob.finishAt or now,
				startedAt = s.buildJob.startedAt or now,
				remaining = math.max(0, (s.buildJob.finishAt or 0) - now),
				duration = math.max(1, (s.buildJob.finishAt or 0) - (s.buildJob.startedAt or now)),
			}
		end
		local maxDef = self:settlementMaxDefense(pd, s)
		table.insert(settlements, {
			id = sid,
			name = s.name,
			tileKey = s.tileKey,
			isCapital = pd.capitalId == sid,
			radius = self:settlementRadius(s),
			claimCount = self:claimCount(s),
			claimCap = self:settlementCap(s),
			nextExpandIn = math.max(0, (s.expandAt or now) - now),
			expandCost = self:expandGoldCost(s),
			canBuyExpand = (pd.resources.Gold or 0) >= self:expandGoldCost(s) and self:claimCount(s) < self:settlementCap(s),
			defense = math.floor(tonumber(s.defense) or 0),
			maxDefense = math.floor(maxDef),
			barracksLevel = bl,
			townHallLevel = thLvlS,
			unitCap = self:kingdomUnitCap(pd, now),
			queueLimit = self:townHallQueueLimit(thLvlS),
			trainSpeedPct = math.floor((1 - (1 - 0.15 * math.clamp(bl, 0, 3)) * (0.9 ^ math.max(0, thLvlS - 1))) * 100 + 0.5),
			buildJob = job,
			trainQueue = qList,
			buildingCount = (function()
				local n = 0
				for _ in pairs(s.buildings or {}) do n += 1 end
				return n
			end)(),
		})
		for tileKey, b in pairs(s.buildings or {}) do
			local def = Buildings.DEFS[b.type]
			local tile = self.map.tileIndex[tileKey]
			local built = (b.finishAt or 0) <= now
			local level = math.clamp(tonumber(b.level) or 1, 1, (def and def.maxLevel) or 3)
			local entry = {
				tileKey = tileKey,
				settlementId = sid,
				type = b.type,
				name = def and def.name or tostring(b.type),
				desc = def and def.desc or "",
				level = level,
				maxLevel = (def and def.maxLevel) or 3,
				finishAt = b.finishAt or 0,
				remaining = math.max(0, (b.finishAt or 0) - now),
				underConstruction = not built,
				damaged = (b.damagedUntil or 0) > now,
				damagedUntil = b.damagedUntil or 0,
				outputText = Buildings.outputText(b.type, level),
				resource = tile and self:tileResourceText(tile) or "None",
				matchesTile = (def ~= nil and def.matchResource ~= nil and tile ~= nil and self:tileHasResource(tile, def.matchResource)),
				isCity = tile ~= nil and tile.isCity == true,
				tileKeyAttr = tileKey,
			}
			if built and def and def.upgradable and level < ((def.maxLevel) or 3) then
				local otherCount = self:countBuildingType(pd, b.type, sid, tileKey)
				local ucost, utime = Buildings.costFor(b.type, level + 1, otherCount)
				entry.upgrade = {
					targetLevel = level + 1,
					cost = ucost,
					time = utime,
					costText = Buildings.costText(ucost),
					timeText = Buildings.timeText(utime),
					canAfford = self:canAfford(pd, ucost),
				}
			end
			table.insert(buildingList, entry)
		end
		local seenTile = {}
		for _, t in ipairs(self.map.tiles) do
			if t.settlementId == sid and t.owner == ownerId and not seenTile[t.key] then
				seenTile[t.key] = true
				local b = s.buildings[t.key]
				local cons = self.construction[t.key]
				table.insert(tileList, {
					key = t.key,
					row = t.row,
					col = t.col,
					resource = t.resource or "None",
					resources = self:tileResourceText(t, ","),
					yieldMult = t.yieldMult or 1,
					yield = self:tileYield(t),
					settlementId = sid,
					isCity = t.isCity == true,
					hasBuilding = b ~= nil,
					buildingType = b and b.type or nil,
					buildingLevel = b and b.level or 0,
					underConstruction = cons ~= nil,
					constructionType = cons and cons.job and cons.job.type or nil,
					isCapital = t.isCapital == true,
				})
			end
		end
	end
	table.sort(settlements, function(a, b)
		if a.isCapital ~= b.isCapital then return a.isCapital end
		return tostring(a.name) < tostring(b.name)
	end)
	table.sort(buildingList, function(a, b)
		if a.tileKey ~= b.tileKey then return a.tileKey < b.tileKey end
		return tostring(a.type) < tostring(b.type)
	end)
	table.sort(tileList, function(a, b) return a.key < b.key end)

	local buildOptions = {}
	for _, btype in ipairs(Buildings.ORDER) do
		local def = Buildings.DEFS[btype]
		if def then
			local otherCount = self:countBuildingType(pd, btype)
			local cost, time = Buildings.costFor(btype, 1, otherCount)
			table.insert(buildOptions, {
				type = btype,
				name = def.name,
				desc = def.desc,
				cost = cost,
				costText = Buildings.costText(cost),
				time = time,
				timeText = Buildings.timeText(time),
				outputText = Buildings.outputText(btype, 1),
				canAfford = self:canAfford(pd, cost),
				ownedCount = otherCount,
			})
		end
	end

	-- Cities the viewer has discovered (own cities always; others only once explored).
	local cityList = {}
	for _, t in ipairs(self.map.tiles) do
		if t.isCity then
			local own = t.cityOwner == ownerId
			if own or (pd.explored and pd.explored[t.key]) then
			if t.cityDefense == nil or t.cityMaxDefense == nil then self:resetCityDefense(t) end
			local opd = t.cityOwner and self.playerData[t.cityOwner] or nil
			table.insert(cityList, {
				id = t.cityId,
				name = t.cityName,
				tileKey = t.key,
				row = t.row,
				col = t.col,
				isOwn = own,
				isNeutral = t.cityOwner == nil or (opd ~= nil and opd.isBot == true),
				isCapital = t.isCapital == true,
				capitalOfSelf = own and t.isCapital == true or false,
				ownerId = t.cityOwner,
				ownerName = (opd and not opd.isBot) and opd.name or nil,
				defense = math.floor(t.cityDefense or 0),
				maxDefense = math.floor(t.cityMaxDefense or 0),
				shielded = opd ~= nil and self:isShielded(opd) or false,
				settlementId = own and t.settlementId or nil,
				isRival = t.cityOwner ~= nil and not own,
			})
			end
		end
	end

	-- Own units always; rival units only on explored tiles (fog of war).
	local unitList = {}
	for _, u in ipairs(pd.units or {}) do
		if not u.dead and u.tile then
			local attackKind, attackTargetInst = nil, nil
			if u.kind == "warrior" then
				attackKind, attackTargetInst = self:warriorAdjacentTarget(u)
			end
			table.insert(unitList, {
				uid = u.uid,
				kind = u.kind,
				tileKey = u.tile.key,
				row = u.tile.row,
				col = u.tile.col,
				hp = math.floor(u.hp + 0.5),
				maxHp = math.floor(u.maxHp + 0.5),
				moves = self:unitMoves(pd, u.kind),
				restLeft = unitRestLeft(u, now),
				reach = self:reachableTiles(pd, u),
				canSettleHere = self:canSettle(u.tile, ownerId),
				attackTarget = attackKind ~= nil,
				attackSupported = attackKind ~= nil,
				own = true,
				ownerId = ownerId,
				ownerName = pd.name,
			})
		end
	end
	for other, opd in pairs(self.playerData) do
		if other ~= ownerId then
			for _, u in ipairs(opd.units or {}) do
				if not u.dead and u.tile and pd.explored and pd.explored[u.tile.key] then
					table.insert(unitList, {
						uid = u.uid,
						kind = u.kind,
						tileKey = u.tile.key,
						row = u.tile.row,
						col = u.tile.col,
						hp = math.floor(u.hp + 0.5),
						maxHp = math.floor(u.maxHp + 0.5),
						moves = 0,
						own = false,
						ownerId = other,
						ownerName = opd.isBot and nil or opd.name,
					})
				end
			end
		end
	end

	local rivals = {}
	for other, opd in pairs(self.playerData) do
		if other ~= ownerId and not opd.isBot then
			local otherTechs = 0
			for _ in pairs(opd.techs or {}) do otherTechs += 1 end
			local otherCities = 0
			for _ in pairs(opd.settlements or {}) do otherCities += 1 end
			local otherTiles = 0
			if not opd.offline then otherTiles = #self:ownedTiles(other) end
			table.insert(rivals, {
				name = opd.name,
				isBot = false,
				offline = opd.offline == true,
				shielded = self:isShielded(opd),
				cities = otherCities,
				tiles = otherTiles,
				techs = otherTechs,
				gold = hasSpy and math.floor(opd.resources.Gold or 0) or nil,
				units = hasSpy and self:unitTotal(opd) or nil,
			})
		end
	end
	table.sort(rivals, function(a, b) return tostring(a.name) < tostring(b.name) end)

	local intel = nil
	if hasSpy then
		local openChests = 0
		for _, ch in ipairs(self.chests or {}) do
			if not ch.opened then openChests += 1 end
		end
		intel = { chests = openChests, rivals = {} }
		for _, r in ipairs(rivals) do
			table.insert(intel.rivals, { name = r.name, cities = r.cities, tiles = r.tiles, units = r.units or 0, gold = r.gold or 0 })
		end
	end

	local mc = pd.mirrorCooldown or { mid = 0, endgame = 0 }
	local midReadyAt = tonumber(mc.mid) or 0
	local endReadyAt = tonumber(mc.endgame) or 0
	local shieldUntil = tonumber(pd.shieldUntil) or 0
	local respawnAt = tonumber(pd.respawnAt) or 0
	local hasCapital = pd.capitalId ~= nil and pd.settlements[pd.capitalId] ~= nil
	local goldNow = math.floor(pd.resources.Gold or 0)
	local scoreNow = settlementCount * 50 + #owned * 10 + techCount * 25 + goldNow
	local chestCount = 0
	for _, ch in ipairs(self.chests or {}) do
		if not ch.opened then chestCount += 1 end
	end

	return {
		inWorld = true,
		inMatch = true,
		name = pd.name,
		ownerId = ownerId,
		food = math.floor(pd.resources.Food or 0),
		production = math.floor(pd.resources.Production or 0),
		gold = goldNow,
		storageCap = cap,
		cities = settlementCount,
		tiles = #owned,
		units = unitTotal,
		unitCounts = counts,
		unitCap = self:kingdomUnitCap(pd, now),
		queuedUnits = queued,
		energy = math.floor(pd.energy or 0),
		energyMax = self.ENERGY_MAX,
		tokens = math.floor(pd.tokens or 0),
		chars = chars,
		techs = techList,
		techCount = techCount,
		techMax = 9,
		techBranches = techBranches,
		researchPoints = math.floor(tonumber(pd.researchPoints) or 0),
		frozenLeft = math.max(0, (tonumber(pd.frozenUntil) or 0) - now),
		comeback = 0,
		eliminated = false,
		spy = hasSpy,
		hasCapital = hasCapital,
		capitalId = pd.capitalId,
		capitalTileKey = hasCapital and pd.settlements[pd.capitalId].tileKey or pd.startTileKey,
		yields = {
			food = rates.food,
			production = rates.production,
			gold = rates.gold,
			research = rates.research,
		},
		rivals = rivals,
		war = {
			ownCapital = hasCapital,
			captured = 0,
			required = #rivals,
		},
		score = scoreNow,
		legacyPoints = pd.legacyPoints or 0,
		legacyMult = self:legacyMultiplier(pd),
		prestigeGain = self:prestigeGain(pd),
		prestigeMin = self.PRESTIGE_MIN_EARNED,
		costs = costs,
		intel = intel,
		settlements = settlements,
		settlementCount = settlementCount,
		maxSettlements = self.MAX_SETTLEMENTS,
		buildingList = buildingList,
		tileList = tileList,
		visible = sortedKeys(pd.visible),
		explored = (not pd.exploredSent) and sortedKeys(pd.explored) or nil,
		exploredNew = pd.exploredNew,
		buildOptions = buildOptions,
		cityList = cityList,
		unitList = unitList,
		shieldUntil = shieldUntil,
		shieldLeft = math.max(0, shieldUntil - now),
		shielded = shieldUntil > now,
		respawnAt = respawnAt,
		respawnLeft = math.max(0, respawnAt - now),
		offlineGain = pd.offlineGain,
		lastChest = pd.lastChest,
		mirror = {
			midCost = self.PROPHECY_COST.mid,
			endgameCost = self.PROPHECY_COST.endgame,
			midFilled = pd.chars.mid ~= nil,
			endgameFilled = pd.chars.endgame ~= nil,
			midReadyAt = midReadyAt,
			endgameReadyAt = endReadyAt,
			midCooldown = math.max(0, midReadyAt - now),
			endgameCooldown = math.max(0, endReadyAt - now),
			odds = { mid = { Rare = 70, Epic = 30 }, endgame = { Epic = 60, Mythic = 40 } },
		},

		world = {
			seed = HexMap.WORLD_SEED,
			gridSize = HexMap.GRID_SIZE,
			chests = chestCount,
			players = #game:GetService("Players"):GetPlayers(),
		},
	}
end

return Game

