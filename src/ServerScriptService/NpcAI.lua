-- NpcAI (ModuleScript) - bot kingdom planning and unit behaviour
local Buildings = require(script.Parent.Buildings)
local NpcAI = {}

function NpcAI:botCountType(s, btype)
	local n = 0
	for _, b in pairs((s and s.buildings) or {}) do
		if b.type == btype then n += 1 end
	end
	return n
end

function NpcAI:botBestBuildTile(pd, s, btype)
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

function NpcAI:npcBuildStep(pd, s, now)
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

function NpcAI:npcTrainStep(pd, s, now)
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
		warriorTarget += 1 + math.max(1, t) -- 2 at Town Hall L1, matching the seeded garrison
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

function NpcAI:npcUnitStep(pd, now)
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
	-- Calm grace: no attacks/chases/raids right after server start, and
	-- player cities founded in the last few minutes (plus a small zone
	-- around them) are left in peace.
	local aggressionOff = now < (pd.aggressionUnlockAt or 0)
	local function nearGracedCity(tile)
		if not tile then return false end
		for _, opd in pairs(self.playerData or {}) do
			if not opd.isBot then
				for _, s in pairs(opd.settlements or {}) do
					if now - (tonumber(s.createdAt) or tonumber(s.foundedAt) or 0) < (self.NPC_NEW_CITY_GRACE or 300) then
						local ct = s.tileKey and self.map.tileIndex[s.tileKey]
						if ct and self:hexDistance(tile, ct) <= 3 then return true end
					end
				end
			end
		end
		return false
	end
	local function cityIsGraced(tile)
		if not tile or not tile.cityOwner then return false end
		local opd = self.playerData[tile.cityOwner]
		local s = opd and opd.settlements and tile.settlementId and opd.settlements[tile.settlementId]
		if s then
			return now - (tonumber(s.createdAt) or tonumber(s.foundedAt) or 0) < (self.NPC_NEW_CITY_GRACE or 300)
		end
		return nearGracedCity(tile)
	end
	for _, u in ipairs(pd.units or {}) do
		if not u.dead and u.tile then
			-- Stationary self-heal for all units lives in Units:healStationaryUnits.
			if self:unitRestLeft(u, now) <= 0 then
				if u.kind == "warrior" then
					local atkKind, target = self:warriorAdjacentTarget(u)
					local acted = false
					if atkKind == "unit" and target and not aggressionOff
						and not (self.playerData[target.owner] and self.playerData[target.owner].isBot)
						and not nearGracedCity(target.tile)
						and distToBot(u.tile) <= 2 then
						self:unitCombatOrder(u, pd.id, pd)
						if not u.dead then self:restUnit(pd, u) end
						self:cleanupUnits(pd)
						acted = true
					elseif atkKind == "city" and target and target.cityOwner ~= pd.id and not aggressionOff
						and not cityIsGraced(target)
						and not (self.playerData[target.cityOwner] and self.playerData[target.cityOwner].isBot)
						and now >= (pd.nextRaidAt or 0)
						and (target.cityDefense or 0) > 25
						and not (self.playerData[target.cityOwner] and self:isShielded(self.playerData[target.cityOwner])) then
						self:unitCombatOrder(u, pd.id, pd)
						if not u.dead then self:restUnit(pd, u) end
						pd.nextRaidAt = now + (self.NPC_RAID_COOLDOWN or 2400)
						acted = true
					end
					if not acted and not u.dead then
						if (u.hp / math.max(1, u.maxHp)) < 0.35 then
							local home = nearestBotCity(u.tile)
							if home then self:stepToward(u, home, pd) end
						else
							local intruder, intruderD = nil, math.huge
							for other, opd in pairs(self.playerData) do
								if other ~= pd.id and not opd.isBot and not aggressionOff and not self:isShielded(opd) then
									for _, eu in ipairs(opd.units or {}) do
										if not eu.dead and eu.tile and not nearGracedCity(eu.tile) and distToBot(eu.tile) <= 2 then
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

function NpcAI:updateBotKingdoms(now)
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

return NpcAI
