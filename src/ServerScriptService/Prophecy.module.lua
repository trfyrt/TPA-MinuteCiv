-- Prophecy (ModuleScript) - Mirror of Prophecy rolls and ultimate effects
local Util = require(script.Parent.GameUtil)
local TechTree = require(script.Parent.TechTree)
local Buildings = require(script.Parent.Buildings)
local LeaderGacha = require(script.Parent.LeaderGacha)
local charHas = Util.charHas
local Prophecy = {}

function Prophecy:applyUltimate(ownerId, pd, id, data)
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

function Prophecy:prophecyPull(player, tier)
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

return Prophecy
