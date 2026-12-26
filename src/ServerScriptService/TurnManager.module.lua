-- TurnManager (ModuleScript) - tick-based turns & phases for Minute Civ
local TurnManager = {}

TurnManager.TICK_DURATION = 40
TurnManager.maxPlayers = 3

TurnManager.currentPhase = "Expand"
TurnManager.currentTick = 0
TurnManager.ticksInCurrentPhase = 0
TurnManager.players = {}

TurnManager.PHASE_ORDER = {"Expand", "Clash", "Final"}
TurnManager.phaseConfigs = {
    Expand = {maxTicks = 7, desc = "Settle cities, train units, explore"},
    Clash = {maxTicks = 10, desc = "Fight for cities, chests and techs"},
    Final = {maxTicks = 7, desc = "Final Era - income doubled"},
}

function TurnManager:reset()
    self.currentPhase = "Expand"
    self.currentTick = 0
    self.ticksInCurrentPhase = 0
    self.players = {}
end

function TurnManager:addPlayer(player, isBot)
    self.players[player] = {
        id = player.UserId,
        isBot = isBot == true,
        isReady = isBot == true,
        score = 0,
        tilesControlled = 0,
        cities = 0,
        gold = 0,
    }
end

function TurnManager:removePlayer(player)
    self.players[player] = nil
end

function TurnManager:playerDone(player)
    if self.players[player] then
        self.players[player].isReady = true
    end
end

function TurnManager:allPlayersDone()
    local count = 0
    for _, p in pairs(self.players) do
        count = count + 1
        if not p.isReady then
            return false
        end
    end
    return count > 0
end

function TurnManager:resetReady()
    for _, p in pairs(self.players) do
        if not p.isBot then
            p.isReady = false
        end
    end
end

function TurnManager:nextTick()
    self.currentTick = self.currentTick + 1
    self.ticksInCurrentPhase = self.ticksInCurrentPhase + 1
    local cfg = self.phaseConfigs[self.currentPhase]
    if cfg and self.ticksInCurrentPhase > cfg.maxTicks then
        if self:transitionPhase() then
            self.ticksInCurrentPhase = 1
        else
            self.ticksInCurrentPhase = cfg.maxTicks
        end
    end
end

function TurnManager:transitionPhase()
    local idx = 1
    for i, name in ipairs(self.PHASE_ORDER) do
        if name == self.currentPhase then
            idx = i
            break
        end
    end
    local nextName = self.PHASE_ORDER[idx + 1]
    if nextName then
        self.currentPhase = nextName
        self.ticksInCurrentPhase = 0
        return true
    end
    return false
end

function TurnManager:getPhaseDescription()
    local cfg = self.phaseConfigs[self.currentPhase]
    if cfg then
        return cfg.desc
    end
    return ""
end

function TurnManager:totalTicks()
    local total = 0
    for _, name in ipairs(self.PHASE_ORDER) do
        total += self.phaseConfigs[name].maxTicks
    end
    return total
end

return TurnManager
