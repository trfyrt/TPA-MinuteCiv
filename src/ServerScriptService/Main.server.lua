-- Main (Script) - Minute Civ persistent world server entry point
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Persistence = require(SSS:WaitForChild("Persistence"))
local LeaderGacha = require(SSS:WaitForChild("LeaderGacha"))
local Game = require(SSS:WaitForChild("Game"))
local TechTree = require(SSS:WaitForChild("TechTree"))
local Buildings = require(SSS:WaitForChild("Buildings"))

local remotes = RS:WaitForChild("Remotes")

local function ensureRemote(className, name)
    local r = remotes:FindFirstChild(name)
    if not r then
        r = Instance.new(className)
        r.Name = name
        r.Parent = remotes
    end
    return r
end

local REMOTE_DEFS = {
    { "ClientReady", "RemoteEvent" },
    { "GachaPull", "RemoteFunction" },
    { "ProphecyPull", "RemoteFunction" },
    { "UnitAction", "RemoteEvent" },
    { "TrainUnit", "RemoteEvent" },
    { "Research", "RemoteEvent" },
    { "Ultimate", "RemoteEvent" },
    { "SelectLeader", "RemoteEvent" },
    { "StartMatch", "RemoteEvent" },
    { "ReturnLobby", "RemoteEvent" },
    { "GameState", "RemoteEvent" },
    { "PlayerState", "RemoteEvent" },
    { "PlayerProfile", "RemoteEvent" },
    { "Build", "RemoteEvent" },
    { "MoveUnit", "RemoteEvent" },
    { "MintCoins", "RemoteFunction" },
    { "EndTurn", "RemoteEvent" },
}
local R = {}
for _, def in ipairs(REMOTE_DEFS) do
    R[def[1]] = ensureRemote(def[2], def[1])
end
local clientReady = R.ClientReady
local gachaFn = R.GachaPull
local prophecyFn = R.ProphecyPull
local unitActionEvent = R.UnitAction
local trainEvent = R.TrainUnit
local researchEvent = R.Research
local ultimateEvent = R.Ultimate
local selectLeaderEvent = R.SelectLeader
local startMatchEvent = R.StartMatch
local returnLobbyEvent = R.ReturnLobby
local gameState = R.GameState
local playerState = R.PlayerState
local playerProfile = R.PlayerProfile
local buildEvent = R.Build
local moveEvent = R.MoveUnit
local mintCoinsFn = R.MintCoins

local STATE_LOBBY = "Lobby"
local STATE_WORLD = "Match" -- client uses "Match" for the in-world screen

local pendingFeedback = {}
local feedbackUntil = {}
local loadingPlayers = {}

-- Persistent world setup: one live world per server, shared by everyone on it.
Game:init(true)
Persistence:start(function(player)
    Game:beforeSave(player)
end)
print("[MinuteCiv] Persistent world ready with " .. #Game.map.tiles .. " hex tiles, "
    .. #Game.neutralCities .. " free cities, " .. #Game.chests .. " chests")

local function onlineCount()
    local n = 0
    for _, pd in pairs(Game.playerData) do
        if not pd.offline then n += 1 end
    end
    return n
end

local function sendProfile(player)
    if player and player.Parent then
        playerProfile:FireClient(player, LeaderGacha:profilePayload(player))
    end
end

local function statePayload(state, notice)
    return {
        state = state,
        phase = "World",
        tick = 0,
        ticksInPhase = 0,
        maxTicks = 0,
        totalTicks = 0,
        tickDuration = 0,
        techs = TechTree.TECHS,
        humans = onlineCount(),
        notice = notice,
    }
end

local function lobbyPayload(notice)
    return statePayload(STATE_LOBBY, notice)
end

local function worldPayload(notice)
    return statePayload(STATE_WORLD, notice)
end

local function sendSnapshot(player, feedback)
    if not player or not player.Parent then return end
    local pd = Game:getData(player)
    if not pd or pd.offline then return end
    local snap = Game:snapshot(player)
    if not snap then return end
    if feedback ~= nil then
        pendingFeedback[player] = feedback
        feedbackUntil[player] = os.clock() + 5
        snap.feedback = feedback
    elseif pendingFeedback[player] and os.clock() <= (feedbackUntil[player] or 0) then
        snap.feedback = pendingFeedback[player]
    end
    snap.events = Game.events
    playerState:FireClient(player, snap)
    -- Fog deltas are drained only after they are actually sent; the first
    -- snapshot after joining carries the full explored set instead.
    pd.exploredSent = true
    pd.exploredNew = {}
end

local function moveAvatar(player, position)
    if not player or not position then return end
    local function move(char)
        if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart") or char:WaitForChild("HumanoidRootPart", 5)
        if hrp then
            char:PivotTo(CFrame.new(position))
        end
    end
    if player.Character then
        task.spawn(move, player.Character)
    else
        player.CharacterAdded:Once(function(char) task.spawn(move, char) end)
    end
end

local function enterWorld(player)
    local data = Persistence:get(player)
    if not data then
        data = Persistence:load(player)
    end
    if not data then
        gameState:FireClient(player, lobbyPayload("Could not load your profile. Please rejoin."))
        return
    end
    local existing = Game:getData(player)
    if existing and not existing.offline then
        sendSnapshot(player, "You are already in the world")
        return
    end
    LeaderGacha:getProfile(player)
    local pd, isNew = Game:joinWorld(player, data)
    if not pd then
        gameState:FireClient(player, lobbyPayload("Could not enter the world. Please try again."))
        return
    end
    Persistence:markDirty(player)
    local capTile = nil
    if pd.capitalId and pd.settlements[pd.capitalId] then
        capTile = Game.map.tileIndex[pd.settlements[pd.capitalId].tileKey]
    end
    capTile = capTile or Game.map.tileIndex[pd.startTileKey or ""]
    if capTile then
        moveAvatar(player, capTile.position + Vector3.new(0, 4, 16))
    end
    local msg
    if isNew then
        msg = "Welcome to your new kingdom! Tap a tile to build, upgrade your Town Hall, and expand."
    else
        local g = pd.offlineGain
        if g and (g.seconds or 0) >= 60 and ((g.Food or 0) + (g.Production or 0) + (g.Gold or 0)) > 0 then
            msg = "Welcome back! While away (" .. Buildings.timeText(g.seconds) .. "): +"
                .. tostring(g.Food or 0) .. " Food, +" .. tostring(g.Production or 0) .. " Prod, +"
                .. tostring(g.Gold or 0) .. " Gold."
        else
            msg = "Welcome back to your kingdom!"
        end
    end
    gameState:FireClient(player, worldPayload(msg))
    sendSnapshot(player, msg)
    print("[MinuteCiv] " .. player.Name .. (isNew and " founded a new kingdom" or " entered the world")
        .. " (" .. onlineCount() .. " online)")
end

local function leaveWorld(player, silent)
    local pd = Game:getData(player)
    if not pd or pd.offline then
        if not silent then
            sendProfile(player)
            gameState:FireClient(player, lobbyPayload("You are in the lobby"))
        end
        return
    end
    Game:leaveWorld(player)
    Persistence:markDirty(player)
    pendingFeedback[player] = nil
    if not silent then
        moveAvatar(player, Vector3.new(0, 4, 0))
        sendProfile(player)
        gameState:FireClient(player, lobbyPayload("Left the world - your kingdom is saved and shielded for 24 hours."))
    end
    print("[MinuteCiv] " .. player.Name .. " left the world")
end

local function onPlayerAdded(player)
    if loadingPlayers[player] then return end
    loadingPlayers[player] = true
    task.spawn(function()
        local ok, err = pcall(function()
            Persistence:load(player)
            LeaderGacha:getProfile(player)
        end)
        loadingPlayers[player] = nil
        if not ok then
            warn("[MinuteCiv] Failed to load " .. tostring(player.Name) .. ": " .. tostring(err))
            return
        end
        if not player.Parent then return end
        sendProfile(player)
        local pd = Game:getData(player)
        if pd and not pd.offline then
            gameState:FireClient(player, worldPayload(nil))
            sendSnapshot(player)
        else
            gameState:FireClient(player, lobbyPayload("Choose a leader, then enter the world."))
        end
    end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
    task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
    pendingFeedback[player] = nil
    feedbackUntil[player] = nil
    loadingPlayers[player] = nil
    local ok, err = pcall(function()
        leaveWorld(player, true)
        Persistence:release(player)
    end)
    if not ok then
        warn("[MinuteCiv] Error saving " .. tostring(player.Name) .. " on leave: " .. tostring(err))
    end
end)

-- ============ WORLD LOOP ============
-- One shared world: real-time income/research/timers, personal 40s turns.
local lastChestUpdate = 0
local lastOfflineProcess = 0
task.spawn(function()
    while true do
        task.wait(1)
        local now = os.time()
        local clock = os.clock()
        do
            local ok, err = pcall(function() Game:healStationaryUnits(now) end)
            if not ok then warn("[MinuteCiv] stationary heal error: " .. tostring(err)) end
        end
        for _, player in ipairs(Players:GetPlayers()) do
            local pd = Game:getData(player)
            if pd and not pd.offline then
                local ok, err = pcall(function()
                    Game:processKingdom(pd, now, false)
                    Game:accrueFor(pd, now, now)
                    Game:ensureCapital(pd)
                    if not pd.capitalId and (pd.respawnAt or 0) > 0 and pd.respawnAt <= now then
                        Game:respawnSettler(pd, now)
                    end
                end)
                if not ok then
                    warn("[MinuteCiv] world loop error for " .. tostring(player.Name) .. ": " .. tostring(err))
                end
                sendSnapshot(player)
            end
        end

        if clock - lastChestUpdate >= 10 then
            lastChestUpdate = clock
            local function tick(label, fn)
                local ok, err = pcall(fn)
                if not ok then warn("[MinuteCiv] " .. label .. " error: " .. tostring(err)) end
            end
            tick("chest update", function() Game:updateChests(now) end)
            tick("neutral city update", function() Game:updateNeutralCities(now) end)
        end

        if clock - lastOfflineProcess >= 10 then
            lastOfflineProcess = clock
            for _, pd in pairs(Game.playerData) do
                if pd.offline then
                    local ok, err = pcall(function()
                        Game:processKingdom(pd, now, false)
                    end)
                    if not ok then
                        warn("[MinuteCiv] offline process error: " .. tostring(err))
                    end
                end
            end
        end

        -- Events were broadcast with this tick's snapshots; clear them so the
        -- client never re-displays an old message on every later snapshot.
        if #Game.events > 0 then
            table.clear(Game.events)
        end
    end
end)

-- ============ REMOTE HANDLERS ============
startMatchEvent.OnServerEvent:Connect(function(player)
    enterWorld(player)
end)

returnLobbyEvent.OnServerEvent:Connect(function(player)
    leaveWorld(player, false)
end)

clientReady.OnServerEvent:Connect(function(player)
    if not Persistence:get(player) then
        task.spawn(onPlayerAdded, player)
        return
    end
    sendProfile(player)
    local pd = Game:getData(player)
    if pd and not pd.offline then
        gameState:FireClient(player, worldPayload(nil))
        sendSnapshot(player)
    else
        gameState:FireClient(player, lobbyPayload())
    end
end)

unitActionEvent = ensureRemote("RemoteEvent", "UnitAction")
unitActionEvent.OnServerEvent:Connect(function(player, uid, action)
    if type(uid) ~= "string" or type(action) ~= "string" then return end
    local ok, msg = Game:unitAction(player, uid, action)
    sendSnapshot(player, msg)
end)

trainEvent.OnServerEvent:Connect(function(player, kind, cityId)
    if type(kind) ~= "string" then return end
    if cityId ~= nil and type(cityId) ~= "string" then return end
    local ok, msg = Game:trainUnit(player, kind, false, cityId)
    sendSnapshot(player, msg)
end)

researchEvent.OnServerEvent:Connect(function(player, techId)
    if type(techId) ~= "string" then return end
    local ok, msg = Game:selectResearch(player, techId)
    sendSnapshot(player, msg)
end)

ultimateEvent.OnServerEvent:Connect(function(player, slot)
    if type(slot) ~= "string" then return end
    local ok, msg, ultName = Game:castUltimate(player, slot)
    sendSnapshot(player, msg)
    if ok then
        local banner = player.Name .. "  -  " .. tostring(ultName)
        local notice = player.Name .. " cast " .. tostring(ultName) .. " - " .. tostring(msg)
        for _, p in ipairs(Players:GetPlayers()) do
            local opd = Game:getData(p)
            if opd and not opd.offline then
                gameState:FireClient(p, {
                    state = STATE_WORLD,
                    banner = banner,
                    notice = notice,
                })
            end
        end
    end
end)

buildEvent.OnServerEvent:Connect(function(player, action, a, b)
    local ok, msg
    if action == "build" then
        if type(a) ~= "string" or type(b) ~= "string" then return end
        ok, msg = Game:startBuild(player, a, b)
    elseif action == "upgrade" then
        if type(a) ~= "string" then return end
        ok, msg = Game:startUpgrade(player, a)
    elseif action == "expand" then
        if type(a) ~= "string" then return end
        ok, msg = Game:buyExpansion(player, a)
    elseif action == "prestige" then
        ok, msg = Game:prestige(player)
    else
        ok, msg = false, "Unknown build action"
    end
    sendSnapshot(player, msg)
end)

moveEvent.OnServerEvent:Connect(function(player, uid, tileKey)
    if type(uid) ~= "string" or type(tileKey) ~= "string" then return end
    local ok, msg = Game:moveUnit(player, uid, tileKey)
    sendSnapshot(player, msg)
end)

selectLeaderEvent.OnServerEvent:Connect(function(player, id)
    if type(id) ~= "string" then return end
    local pd = Game:getData(player)
    if pd and not pd.offline then
        sendSnapshot(player, "Leader selection is locked once your kingdom is founded")
        return
    end
    local ok, msg = LeaderGacha:selectLeader(player, id)
    sendProfile(player)
    gameState:FireClient(player, lobbyPayload(msg))
end)

gachaFn.OnServerInvoke = function(player, count)
    local results, err = LeaderGacha:pullLobby(player, count)
    sendProfile(player)
    if err then
        return { ok = false, reason = err, results = results }
    end
    return { ok = true, results = results }
end

mintCoinsFn.OnServerInvoke = function(player, goldAmount)
    local pd = Game:getData(player)
    if not pd or pd.offline then
        return { ok = false, reason = "Enter the world to mint Gold into Coins" }
    end
    local amount = math.floor(tonumber(goldAmount) or 10)
    if amount < 10 then
        return { ok = false, reason = "Mint at least 10 Gold" }
    end
    if amount > 5000 then amount = 5000 end
    if (pd.resources.Gold or 0) < amount then
        return { ok = false, reason = "Not enough Gold (need " .. tostring(amount) .. ")" }
    end
    local coins = math.floor(amount / 2)
    pd.resources.Gold -= amount
    LeaderGacha:addCoins(player, coins)
    Game:markDirty(pd)
    sendProfile(player)
    sendSnapshot(player, "Minted " .. tostring(amount) .. " Gold into " .. tostring(coins) .. " Coins")
    return { ok = true, coins = coins, gold = amount, goldLeft = math.floor(pd.resources.Gold) }
end

prophecyFn.OnServerInvoke = function(player, tier)
    local res = Game:prophecyPull(player, tier)
    if res.ok then
        local msg
        if res.duplicate then
            msg = "Duplicate " .. tostring(res.name) .. " (+" .. tostring(res.refund) .. " tokens, +10 Energy)"
        else
            msg = tostring(res.name) .. " joined as " .. (res.slot == "mid" and "Mid" or "Endgame") .. " (" .. tostring(res.rarity) .. ")"
        end
        sendSnapshot(player, msg)
    else
        sendSnapshot(player, res.reason)
    end
    return res
end
