-- Units (ModuleScript) - unit models, movement, combat, exploration and settling
local TweenService = game:GetService("TweenService")
local Util = require(script.Parent.GameUtil)
local HexMap = require(script.Parent.HexMap)
local Persistence = require(script.Parent.Persistence)
local charHas = Util.charHas
local hasTech = Util.hasTech
local function unitRestLeft(unit, now)
	return math.max(0, (unit and tonumber(unit.cooldownUntil) or 0) - (now or os.time()))
end
local UNIT_MODEL_HALF_HEIGHT = { settler = 1.7, scout = 1.4, warrior = 2.2 }
local CITY_UNIT_RING = {
	Vector3.new(0, 0, 5.1),
	Vector3.new(-4.42, 0, -2.55),
	Vector3.new(4.42, 0, -2.55),
}

local Units = {}

function Units:ownedTiles(ownerId)
	local res = {}
	for _, t in ipairs(self.map.tiles) do
		if t.owner == ownerId then table.insert(res, t) end
	end
	return res
end

function Units:ownedCities(ownerId)
	local res = {}
	for _, t in ipairs(self.map.tiles) do
		if t.isCity and t.cityOwner == ownerId then table.insert(res, t) end
	end
	return res
end

function Units:unitCounts(pd)
	local counts = { settler = 0, scout = 0, warrior = 0 }
	for _, u in ipairs(pd.units or {}) do
		if not u.dead then
			counts[u.kind] = (counts[u.kind] or 0) + 1
		end
	end
	return counts
end

function Units:unitTotal(pd)
	local counts = self:unitCounts(pd)
	return counts.settler + counts.scout + counts.warrior
end

function Units:queuedUnitCount(pd)
	local n = 0
	for _, s in pairs(pd.settlements or {}) do
		for _ in ipairs(s.trainQueue or {}) do n += 1 end
	end
	return n
end

function Units:unitCost(pd, kind)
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

function Units:unitMoves(pd, kind)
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

function Units:buildUnitModel(kind, color)
	return require(script.Parent:WaitForChild("UnitModels")).build(kind, color)
end

function Units:spawnUnit(ownerId, pd, kind, tile, opts)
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

	local now0 = os.time()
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
		lastTileKey = tile.key,
		stationarySince = now0,
		nextHealAt = 0,
	}
	table.insert(pd.units, unit)
	self:refreshUnitPosition(unit)
	return unit
end

-- Any tile change restarts the stationary self-heal timer.
function Units:noteUnitMoved(unit)
	if not unit or not unit.tile then return end
	unit.lastTileKey = unit.tile.key
	unit.stationarySince = os.time()
	unit.nextHealAt = 0
end

-- Units left on the same tile heal themselves: after UNIT_HEAL_DELAY
-- seconds without moving, +1 HP every UNIT_HEAL_INTERVAL until full.
function Units:healStationaryUnits(now)
	now = now or os.time()
	local delay = self.UNIT_HEAL_DELAY or 180
	local interval = self.UNIT_HEAL_INTERVAL or 5
	for _, pd in pairs(self.playerData or {}) do
		for _, u in ipairs(pd.units or {}) do
			if not u.dead and u.tile then
				if u.lastTileKey ~= u.tile.key or not u.stationarySince then
					u.lastTileKey = u.tile.key
					u.stationarySince = now
					u.nextHealAt = 0
				elseif u.hp < u.maxHp and now - u.stationarySince >= delay and now >= (u.nextHealAt or 0) then
					u.hp = math.min(u.maxHp, u.hp + 1)
					u.nextHealAt = now + interval
				end
			end
		end
	end
end

function Units:refreshUnitPosition(unit)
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

function Units:consumeUnit(unit)
	unit.dead = true
	if unit.part then
		unit.part:Destroy()
		unit.part = nil
	end
end

function Units:destroyUnit(unit)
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

function Units:cleanupUnits(pd)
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

function Units:deathBurst(pos, color)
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

function Units:showDamage(tile, amount, color)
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

function Units:enemyUnitOn(tile, ownerId)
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

function Units:findUnitByUid(pd, uid)
	if not pd or not uid then return nil end
	for _, u in ipairs(pd.units or {}) do
		if not u.dead and u.uid == uid then return u end
	end
	return nil
end

function Units:isShielded(pd)
	return pd ~= nil and (pd.shieldUntil or 0) > os.time()
end

function Units:isHostileCity(tile, ownerId)
	if tile == nil or tile.isCity ~= true or tile.cityOwner == ownerId then return false end
	if tile.cityOwner ~= nil then
		local opd = self.playerData[tile.cityOwner]
		if opd and self:isShielded(opd) then return false end
	end
	return true
end

function Units:movesLeft(pd, unit, now)
	if not pd or not unit then return 0 end
	if unitRestLeft(unit, now) > 0 then return 0 end
	return self:unitMoves(pd, unit.kind)
end

function Units:restUnit(pd, unit)
	unit.cooldownUntil = os.time() + self.UNIT_REST_SECONDS
end

function Units:pathTo(fromTile, targetTile, ownerId, maxSteps)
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

function Units:reachableTiles(pd, unit)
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

function Units:moveUnit(player, uid, targetKey)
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
	self:noteUnitMoved(unit)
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

function Units:unitAction(player, uid, action)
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

function Units:breakShield(pd)
	if pd and (pd.shieldUntil or 0) > os.time() then
		pd.shieldUntil = 0
		self:addEvent(pd.name .. "'s shield is broken (they attacked)")
	end
end

function Units:isAdjacentToTerritory(tile, ownerId)
	for _, n in ipairs(self:neighbors(tile.row, tile.col)) do
		if n.owner == ownerId then return true end
	end
	return false
end

function Units:canSettle(tile, ownerId)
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

function Units:canFoundAt(tile, ownerId)
	return self:canSettle(tile, ownerId)
end

function Units:bestSettleTile(ownerId, fromTile)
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

function Units:stepToward(unit, targetTile, pd)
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
	self:noteUnitMoved(unit)
	self:refreshUnitPosition(unit)
	return true
end

function Units:scoutTarget(unit, ownerId)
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

function Units:warriorTarget(unit)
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

function Units:warriorAdjacentTarget(unit)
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

function Units:attackUnit(unit, enemy)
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

function Units:attackCity(unit, city)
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

function Units:unitExploreOrder(unit, ownerId, pd)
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

function Units:unitSettleOrder(unit, ownerId, pd)
	if not unit or unit.dead or not unit.tile then return false end
	if not self:canSettle(unit.tile, ownerId) then return false end
	if self:foundCity(ownerId, unit.tile) then
		self:consumeUnit(unit)
		return true
	end
	return false
end

function Units:unitCombatOrder(unit, ownerId, pd)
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

function Units:exploreAct(ownerId, pd)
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

function Units:combatAct(ownerId, pd)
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

function Units:openChest(ownerId, pd, chest)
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

function Units:updateChests(now)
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

function Units:foundCity(ownerId, tile)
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

function Units:ensureCapital(pd)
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

return Units
