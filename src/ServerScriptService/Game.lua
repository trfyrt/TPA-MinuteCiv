-- Game (ModuleScript) - Minute Civ persistent tycoon world core
local SSS = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local HexMap = require(SSS:WaitForChild("HexMap"))
local TechTree = require(SSS:WaitForChild("TechTree"))
local LeaderGacha = require(SSS:WaitForChild("LeaderGacha"))
local Buildings = require(SSS:WaitForChild("Buildings"))
local Persistence = require(SSS:WaitForChild("Persistence"))
local Util = require(SSS:WaitForChild("GameUtil"))
local CityModels = require(SSS:WaitForChild("CityModels"))
local BuildingModels = require(SSS:WaitForChild("BuildingModels"))
local Snapshot = require(SSS:WaitForChild("Snapshot"))
local NpcAI = require(SSS:WaitForChild("NpcAI"))
local Units = require(SSS:WaitForChild("Units"))
local Economy = require(SSS:WaitForChild("Economy"))
local Prophecy = require(SSS:WaitForChild("Prophecy"))

local makePart = Util.makePart
local lightenColor = Util.lightenColor
local hasTech = Util.hasTech
local branchTier = Util.branchTier
local charHas = Util.charHas
local sortedKeys = Util.sortedKeys

local Game = {}

for _, module in ipairs({ NpcAI, Units, Economy, Prophecy }) do
	for name, fn in pairs(module) do
		Game[name] = fn
	end
end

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
Game.NPC_RAID_COOLDOWN = 2400 -- 40 min between bot raids on player cities
Game.NPC_LEASH = 3
Game.NPC_SIGHT = 3
Game.NPC_SEED_WARRIORS = 2 -- Warriors each NPC town starts with
Game.NPC_START_GRACE = 300 -- bots do not attack/chase/raid for 5 min after server start
Game.NPC_NEW_CITY_GRACE = 300 -- cities founded <5 min ago are left alone nearby
Game.UNIT_HEAL_DELAY = 180 -- seconds stationary before self-heal starts
Game.UNIT_HEAL_INTERVAL = 5 -- +1 HP every 5s while stationary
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
	CityModels.build(self, tile)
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
		aggressionUnlockAt = now + (self.NPC_START_GRACE or 300),
		nextRaidAt = now + (self.NPC_RAID_COOLDOWN or 2400) + (self.NPC_START_GRACE or 300),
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
				for _ = 1, (self.NPC_SEED_WARRIORS or 2) do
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
	BuildingModels.build(self, tile, building)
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
		createdAt = now, foundedAt = now,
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

-- ============ MOVEMENT / TARGETS ============
-- ============ FOUND / CAPTURE ============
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
-- Town Hall owns training: unit cap and queue size come from Town Hall level.
-- Barracks is optional and only speeds training up (15% faster per level).

-- ============ ENERGY / TECHS / TURNS ============
-- ============ ULTIMATES / MIRROR ============
-- ============ SNAPSHOT ============
function Game:snapshot(player)
	return Snapshot.build(self, player)
end
return Game

