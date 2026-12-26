-- Economy (ModuleScript) - buildings, training queue, kingdom production and ultimates
local Util = require(script.Parent.GameUtil)
local Buildings = require(script.Parent.Buildings)
local LeaderGacha = require(script.Parent.LeaderGacha)
local charHas = Util.charHas
local hasTech = Util.hasTech
local Economy = {}

function Economy:countBuildingType(pd, btype, excludeSid, excludeTileKey)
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

function Economy:canAfford(pd, cost)
	if not cost then return true end
	return (pd.resources.Food or 0) >= (cost.Food or 0)
		and (pd.resources.Production or 0) >= (cost.Production or 0)
		and (pd.resources.Gold or 0) >= (cost.Gold or 0)
end

function Economy:payCost(pd, cost)
	if not self:canAfford(pd, cost) then return false end
	pd.resources.Food -= cost.Food or 0
	pd.resources.Production -= cost.Production or 0
	pd.resources.Gold -= cost.Gold or 0
	return true
end

function Economy:startBuild(player, tileKey, btype)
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

function Economy:startUpgrade(player, tileKey)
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

function Economy:completeBuildJob(pd, s, now)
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

function Economy:barracksLevel(s, now)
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

function Economy:townHallUnitCap(thLvl)
	thLvl = math.clamp(math.floor(tonumber(thLvl) or 1), 1, 3)
	return 10 + 20 * (thLvl - 1)
end

function Economy:townHallQueueLimit(thLvl)
	thLvl = math.clamp(math.floor(tonumber(thLvl) or 1), 1, 3)
	return 2 + 2 * thLvl
end

function Economy:trainingDuration(kind, bl, thLvl)
	local baseTime = self.BARRACKS_TIME[kind] or 120
	bl = math.clamp(math.floor(tonumber(bl) or 0), 0, 3)
	thLvl = math.clamp(math.floor(tonumber(thLvl) or 1), 1, 3)
	local mult = (1 - 0.15 * bl) * (0.9 ^ math.max(0, thLvl - 1))
	return math.max(10, math.floor(baseTime * mult + 0.5))
end

function Economy:kingdomTownHallLevel(pd, now)
	now = now or os.time()
	local best = 1
	for _, s in pairs((pd and pd.settlements) or {}) do
		local _, th = self:barracksLevel(s, now)
		best = math.max(best, th)
	end
	return best
end

function Economy:kingdomUnitCap(pd, now)
	return self:townHallUnitCap(self:kingdomTownHallLevel(pd, now))
end

function Economy:processKingdom(pd, now, isJoin)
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

function Economy:resolveOwnedSettlement(pd, cityId)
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

function Economy:enqueueTrain(player, kind, cityId)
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

function Economy:trainUnit(player, kind, free, cityId)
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

function Economy:addEnergy(pd, amount)
	local bonus = 0
	if charHas(pd, "sovereign") then bonus += 5 end
	if charHas(pd, "oracle") then bonus += 1 end
	pd.energy = math.min(self.ENERGY_MAX, (pd.energy or 0) + amount + bonus)
end

function Economy:applyCharPassiveToUnits(pd, id)
	if id == "Guardian" then
		for _, u in ipairs(pd.units or {}) do
			if not u.dead then
				u.maxHp += 5
				u.hp += 5
			end
		end
	end
end

function Economy:castUltimate(player, slot)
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

return Economy
