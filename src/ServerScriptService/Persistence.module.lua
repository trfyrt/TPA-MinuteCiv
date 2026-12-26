-- Persistence (ModuleScript) - per-player persistent profile + kingdom data
-- One DataStore key per player: p_<userId>. Uses UpdateAsync with a session lock,
-- throttled autosave, save-on-leave, BindToClose, and migrates legacy gacha profiles.
-- In Studio (or if DataStore is unavailable) it uses an in-memory store so the same
-- Play session can still test leave/rejoin persistence.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Persistence = {}

Persistence.STORE_NAME = "MinuteCivWorldV1"
Persistence.LEGACY_STORE_NAME = "MinuteCivProfileV1"
Persistence.AUTOSAVE_INTERVAL = 45
Persistence.LOCK_STALE_SECONDS = 180
Persistence.STARTING_COINS = 300

Persistence.data = {}      -- [player] = live combined data table
Persistence.tokens = {}    -- [player] = session lock token
Persistence.dirty = {}     -- [player] = true
Persistence.locks = {}     -- [userId] = token (for release)
Persistence.memory = {}    -- [userId] = serialized copy (Studio / fallback)
Persistence.beforeSave = nil
Persistence.started = false

local store = nil
local legacyStore = nil
if not RunService:IsStudio() then
    local ok, s = pcall(function()
        return DataStoreService:GetDataStore(Persistence.STORE_NAME)
    end)
    if ok then store = s end
    local ok2, ls = pcall(function()
        return DataStoreService:GetDataStore(Persistence.LEGACY_STORE_NAME)
    end)
    if ok2 then legacyStore = ls end
end

local function deepCopy(v)
    if type(v) ~= "table" then return v end
    local out = {}
    for k, val in pairs(v) do
        out[k] = deepCopy(val)
    end
    return out
end
Persistence.deepCopy = deepCopy

local function defaultProfile()
    return {
        coins = Persistence.STARTING_COINS,
        shards = 0,
        owned = {},
        active = nil,
        pity = 0,
    }
end

local function defaultData()
    return {
        version = 2,
        profile = defaultProfile(),
        kingdom = nil,
    }
end
Persistence.defaultData = defaultData

local function normalizeProfile(p)
    if type(p) ~= "table" then p = defaultProfile() end
    p.coins = tonumber(p.coins) or Persistence.STARTING_COINS
    p.shards = tonumber(p.shards) or 0
    p.owned = type(p.owned) == "table" and p.owned or {}
    p.pity = tonumber(p.pity) or 0
    if type(p.active) ~= "string" or not p.owned[p.active] then
        p.active = nil
        for id, owned in pairs(p.owned) do
            if owned == true then
                p.active = id
                break
            end
        end
    end
    return p
end

local function normalizeLoaded(raw)
    if type(raw) ~= "table" then return nil end
    local d
    if type(raw.profile) == "table" or raw.version == 2 or raw.kingdom ~= nil then
        d = {
            version = 2,
            profile = normalizeProfile(raw.profile),
            kingdom = type(raw.kingdom) == "table" and raw.kingdom or nil,
            sessionLock = raw.sessionLock,
            lockTime = tonumber(raw.lockTime) or 0,
        }
    else
        -- Legacy MinuteCivProfileV1 shape: { coins, shards, owned, active, pity }.
        d = {
            version = 2,
            profile = normalizeProfile({
                coins = raw.coins,
                shards = raw.shards,
                owned = raw.owned,
                active = raw.active,
                pity = raw.pity,
            }),
            kingdom = type(raw.kingdom) == "table" and raw.kingdom or nil,
        }
    end
    d.profile = normalizeProfile(d.profile)
    return d
end

function Persistence:get(player)
    return self.data[player]
end

function Persistence:isDirty(player)
    return self.dirty[player] == true
end

function Persistence:markDirty(player)
    if self.data[player] then
        self.dirty[player] = true
    end
end

local function makeToken(player)
    return tostring(game.JobId or "studio") .. "_" .. tostring(player.UserId) .. "_"
        .. tostring(os.time()) .. "_" .. tostring(math.random(100000, 999999))
end

function Persistence:load(player)
    local existing = self.data[player]
    if existing then return existing end
    local userId = tostring(player.UserId)
    local key = "p_" .. userId
    local token = makeToken(player)
    local result = nil

    if store then
        local legacyProfile = nil
        if legacyStore then
            local okL, lp = pcall(function() return legacyStore:GetAsync(key) end)
            if okL and type(lp) == "table" then legacyProfile = lp end
        end
        for attempt = 1, 5 do
            local ok, res = pcall(function()
                return store:UpdateAsync(key, function(old)
                    local now = os.time()
                    local base = normalizeLoaded(old)
                    if base and base.sessionLock and base.sessionLock ~= token then
                        local lockTime = tonumber(base.lockTime) or 0
                        if now - lockTime < self.LOCK_STALE_SECONDS then
                            return nil -- held by another live session; cancel this write
                        end
                    end
                    if not base then
                        if legacyProfile then
                            base = normalizeLoaded(legacyProfile)
                        else
                            base = defaultData()
                        end
                    end
                    base.version = 2
                    base.sessionLock = token
                    base.lockTime = now
                    return base
                end)
            end)
            if ok and type(res) == "table" then
                result = res
                break
            end
            task.wait(2)
        end
        if not result then
            warn("[MinuteCiv] DataStore load failed/locked for " .. tostring(player.Name) .. " - using temporary profile")
            result = normalizeLoaded(self.memory[userId]) or defaultData()
        end
    else
        -- Studio / in-memory fallback (survives leave/rejoin during the same server run).
        result = normalizeLoaded(self.memory[userId]) or defaultData()
    end

    result = normalizeLoaded(result) or defaultData()
    result.profile = normalizeProfile(result.profile)
    -- Keep runtime lock metadata out of the live table? It's fine to keep, saves overwrite it.
    self.data[player] = result
    self.tokens[player] = token
    self.locks[userId] = token
    self.dirty[player] = false
    return result
end

function Persistence:save(player, unlock)
    local d = self.data[player]
    if not d then return false end
    local userId = tostring(player.UserId)
    local key = "p_" .. userId
    local token = self.tokens[player] or self.locks[userId]
    local payload = deepCopy(d)
    payload.version = 2
    payload.lockTime = os.time()
    payload.sessionLock = unlock and nil or token

    if store then
        local ok, res = pcall(function()
            return store:UpdateAsync(key, function(old)
                if old and type(old) == "table" and old.sessionLock and old.sessionLock ~= token then
                    return nil -- another server took the lock; don't clobber it
                end
                return payload
            end)
        end)
        if ok and res ~= nil then
            self.dirty[player] = false
            return true
        end
        warn("[MinuteCiv] DataStore save failed for " .. tostring(player.Name))
        return false
    else
        self.memory[userId] = deepCopy(payload)
        self.dirty[player] = false
        return true
    end
end

function Persistence:release(player)
    if not self.data[player] then return end
    if self.beforeSave then
        pcall(self.beforeSave, player)
    end
    self:save(player, true)
    local userId = tostring(player.UserId)
    self.data[player] = nil
    self.tokens[player] = nil
    self.dirty[player] = nil
    self.locks[userId] = nil
end

function Persistence:saveOffline(userId, data)
    if type(data) ~= "table" then return false end
    userId = tostring(userId)
    local key = "p_" .. userId
    local payload = deepCopy(data)
    payload.version = 2
    payload.sessionLock = nil
    payload.lockTime = os.time()
    if store then
        local ok, res = pcall(function()
            return store:UpdateAsync(key, function(old)
                if old and type(old) == "table" and old.sessionLock then
                    local lockTime = tonumber(old.lockTime) or 0
                    if os.time() - lockTime < self.LOCK_STALE_SECONDS then
                        return nil
                    end
                end
                return payload
            end)
        end)
        return ok and res ~= nil
    else
        self.memory[userId] = deepCopy(payload)
        return true
    end
end

function Persistence:saveAll(unlock)
    for player, _ in pairs(self.data) do
        if self.beforeSave then
            pcall(self.beforeSave, player)
        end
        self:save(player, unlock)
    end
end

function Persistence:start(beforeSave)
    if self.started then return end
    self.started = true
    self.beforeSave = beforeSave
    task.spawn(function()
        while true do
            task.wait(self.AUTOSAVE_INTERVAL)
            for player, _ in pairs(self.data) do
                if self.dirty[player] and player.Parent then
                    if self.beforeSave then
                        pcall(self.beforeSave, player)
                    end
                    self:save(player, false)
                end
            end
        end
    end)
    game:BindToClose(function()
        for player, _ in pairs(self.data) do
            if self.beforeSave then
                pcall(self.beforeSave, player)
            end
            self:save(player, true)
        end
        task.wait(1)
    end)
end

return Persistence
