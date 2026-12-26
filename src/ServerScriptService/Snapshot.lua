-- Snapshot (ModuleScript) - builds the read-only client state payload
local Util = require(script.Parent.GameUtil)
local LeaderGacha = require(script.Parent.LeaderGacha)
local TechTree = require(script.Parent.TechTree)
local HexMap = require(script.Parent.HexMap)
local Buildings = require(script.Parent.Buildings)

local charHas = Util.charHas
local sortedKeys = Util.sortedKeys
local branchTier = Util.branchTier

local Snapshot = {}

function Snapshot.build(self, player)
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
			cost = t.cost,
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
			createdAt = tonumber(s.createdAt) or tonumber(s.foundedAt) or 0,
			foundedAt = tonumber(s.foundedAt) or tonumber(s.createdAt) or 0,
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
				outputInfo = Buildings.outputInfo(b.type, level),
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
					costInfo = Buildings.costInfo(ucost),
					outputInfo = Buildings.outputInfo(b.type, level + 1),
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
				costInfo = Buildings.costInfo(cost),
				costText = Buildings.costText(cost),
				time = time,
				timeText = Buildings.timeText(time),
				outputInfo = Buildings.outputInfo(btype, 1),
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
				restLeft = self:unitRestLeft(u, now),
				healIn = (u.hp < u.maxHp) and math.max(0, ((tonumber(u.stationarySince) or now) + (self.UNIT_HEAL_DELAY or 180)) - now) or 0,
				healing = u.hp < u.maxHp and now >= ((tonumber(u.stationarySince) or now) + (self.UNIT_HEAL_DELAY or 180)),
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
			odds = { mid = LeaderGacha:poolOdds("mid"), endgame = LeaderGacha:poolOdds("endgame") },
		},

		world = {
			seed = HexMap.WORLD_SEED,
			gridSize = HexMap.GRID_SIZE,
			chests = chestCount,
			players = #game:GetService("Players"):GetPlayers(),
		},
	}
end

return Snapshot
