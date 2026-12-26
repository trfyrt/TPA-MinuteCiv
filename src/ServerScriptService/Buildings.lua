-- Buildings (ModuleScript) - Minute Civ tycoon building definitions & cost math
local Buildings = {}

Buildings.MAX_LEVEL = 3
Buildings.COPY_COST_MULT = 1.4
Buildings.RESOURCES = { "Food", "Production", "Gold" }
local RESOURCES = Buildings.RESOURCES
local DEFAULT_UPGRADE_COST_MULT = { 2.2, 4.5 }
local DEFAULT_UPGRADE_TIME_MULT = { 1.8, 3.2 }

-- Resource costs use kingdom resources: Food / Production / Gold.
Buildings.DEFS = {
    TownHall = {
        name = "Town Hall", order = 1, maxLevel = 3, buildable = false, upgradable = true,
        desc = "Trains units here. Level raises unit cap and queue. Claims tiles, stores supplies and adds DEF.",
        baseCost = { Food = 80, Production = 60, Gold = 40 }, baseTime = 480,
        baseDef = 24, defPerLevel = 8, storagePerLevel = 100, radiusByLevel = { 1, 2, 2 },
        color = Color3.fromRGB(156, 150, 138),
    },
    Farm = {
        name = "Farm", order = 2, maxLevel = 3, buildable = true, upgradable = true,
        desc = "+2 per minute. +25% output on matching tiles.",
        baseCost = { Production = 20, Gold = 10 }, baseTime = 60,
        resource = "Food", baseRate = 2, matchResource = "Food",
        color = Color3.fromRGB(104, 172, 88),
    },
    Workshop = {
        name = "Workshop", order = 3, maxLevel = 3, buildable = true, upgradable = true,
        desc = "+1 per minute. +25% output on matching tiles.",
        baseCost = { Food = 30, Gold = 15 }, baseTime = 90,
        resource = "Production", baseRate = 1, matchResource = "Production",
        color = Color3.fromRGB(186, 122, 66),
    },
    Market = {
        name = "Market", order = 4, maxLevel = 3, buildable = true, upgradable = true,
        desc = "+1 per minute. +25% output on matching tiles.",
        baseCost = { Food = 25, Production = 20 }, baseTime = 90,
        resource = "Gold", baseRate = 1, matchResource = "Gold",
        color = Color3.fromRGB(224, 186, 92),
    },
    Barracks = {
        name = "Barracks", order = 5, maxLevel = 3, buildable = true, upgradable = true,
        desc = "Optional! Units train at the Town Hall. Barracks makes training 15% faster per level.",
        baseCost = { Food = 40, Production = 30 }, baseTime = 180,
        color = Color3.fromRGB(178, 76, 68),
    },
    Library = {
        name = "Library", order = 6, maxLevel = 3, buildable = true, upgradable = true,
        desc = "+1 per minute toward your selected tech.",
        baseCost = { Food = 30, Production = 30, Gold = 20 }, baseTime = 240,
        resource = "Research", baseRate = 1,
        color = Color3.fromRGB(112, 108, 196),
    },
    Storehouse = {
        name = "Storehouse", order = 7, maxLevel = 3, buildable = true, upgradable = true,
        desc = "+150 storage per level.",
        baseCost = { Production = 35, Gold = 20 }, baseTime = 150,
        color = Color3.fromRGB(146, 106, 70),
    },
    Watchtower = {
        name = "Watchtower", order = 8, maxLevel = 3, buildable = true, upgradable = true,
        desc = "+8 settlement DEF per level.",
        baseCost = { Food = 25, Production = 35 }, baseTime = 150,
        defPerLevel = 8,
        color = Color3.fromRGB(120, 136, 156),
    },
}

Buildings.ORDER = { "Farm", "Workshop", "Market", "Barracks", "Library", "Storehouse", "Watchtower" }

function Buildings.levelOutputMult(level)
    level = math.clamp(math.floor(tonumber(level) or 1), 1, 3)
    return 1 + 0.5 * (level - 1) -- L1 1.0, L2 1.5, L3 2.0
end

function Buildings.roundCost(cost, mult)
    local out = {}
    for _, res in ipairs(RESOURCES) do
        local base = (cost and cost[res]) or 0
        out[res] = math.max(0, math.floor(base * mult + 0.5))
    end
    return out
end

-- otherCount = number of owned same-type copies excluding the building being upgraded
-- (for a new build, the number of copies already owned).
function Buildings.costFor(type, targetLevel, otherCount)
    local def = Buildings.DEFS[type]
    if not def then return { Food = 0, Production = 0, Gold = 0 }, 0 end
    otherCount = math.max(0, math.floor(tonumber(otherCount) or 0))
    targetLevel = math.clamp(math.floor(tonumber(targetLevel) or 1), 1, def.maxLevel or 3)
    local copyMult = Buildings.COPY_COST_MULT ^ otherCount
    if type == "TownHall" then
        -- 2nd Town Hall is the listed base cost (80/60/40, 8 min); the 3rd escalates x1.4.
        copyMult = Buildings.COPY_COST_MULT ^ math.max(0, otherCount - 1)
    end
    local costMult = copyMult
    local timeMult = copyMult
    if targetLevel > 1 then
        local idx = targetLevel - 1
        local costMults = def.upgradeCostMult or DEFAULT_UPGRADE_COST_MULT
        local timeMults = def.upgradeTimeMult or DEFAULT_UPGRADE_TIME_MULT
        costMult *= costMults[idx] or DEFAULT_UPGRADE_COST_MULT[idx] or 2.2
        timeMult *= timeMults[idx] or DEFAULT_UPGRADE_TIME_MULT[idx] or 1.8
    end
    local cost = Buildings.roundCost(def.baseCost, costMult)
    local time = math.max(1, math.floor(def.baseTime * timeMult + 0.5))
    return cost, time
end

function Buildings.costText(cost)
    local parts = {}
    for _, res in ipairs(RESOURCES) do
        local v = cost and cost[res] or 0
        if v > 0 then
            local label = res == "Production" and "Prod" or res
            table.insert(parts, tostring(v) .. " " .. label)
        end
    end
    return #parts > 0 and table.concat(parts, " + ") or "Free"
end

function Buildings.timeText(seconds)
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))
    local m = math.floor(seconds / 60)
    local s = seconds % 60
    if m >= 60 then
        return tostring(math.floor(m / 60)) .. "h " .. tostring(m % 60) .. "m"
    end
    return tostring(m) .. ":" .. string.format("%02d", s)
end

function Buildings.outputText(type, level)
    local def = Buildings.DEFS[type]
    if not def then return "" end
    local mult = Buildings.levelOutputMult(level)
    if def.resource and def.baseRate then
        local unit = def.resource == "Production" and "Prod" or def.resource
        return "+" .. string.format("%.1f", def.baseRate * mult) .. " " .. unit .. "/min"
    end
    if type == "Storehouse" then
        return "+" .. tostring((def.storagePerLevel or 150) * level) .. " storage"
    end
    if type == "Watchtower" then
        return "+" .. tostring((def.defPerLevel or 8) * level) .. " DEF"
    end
    if type == "TownHall" then
        local radius = (def.radiusByLevel and def.radiusByLevel[level]) or 1
        return "Radius " .. tostring(radius) .. " · +" .. tostring((def.storagePerLevel or 100) * level) .. " storage"
    end
    if type == "Barracks" then
        return "Training " .. tostring(math.floor(0.15 * level * 100 + 0.5)) .. "% faster"
    end
    return ""
end

-- Structured output for logo-chip rendering on the client. Entries:
-- { key = "Food"|"Production"|"Gold"|"Research"|"Storage"|"DEF"|"TrainingSpeed",
--   amount = number, perMin = boolean, suffix = string? }
function Buildings.outputInfo(type, level)
    local def = Buildings.DEFS[type]
    if not def then return {} end
    level = math.clamp(math.floor(tonumber(level) or 1), 1, def.maxLevel or 3)
    local mult = Buildings.levelOutputMult(level)
    if def.resource and def.baseRate then
        return { { key = def.resource, amount = def.baseRate * mult, perMin = true } }
    end
    if type == "Storehouse" then
        return { { key = "Storage", amount = (def.storagePerLevel or 150) * level } }
    end
    if type == "Watchtower" then
        return { { key = "DEF", amount = (def.defPerLevel or 8) * level } }
    end
    if type == "TownHall" then
        local radius = (def.radiusByLevel and def.radiusByLevel[level]) or 1
        return {
            { key = "DEF", amount = (def.baseDef or 24) + (def.defPerLevel or 8) * (level - 1) },
            { key = "Storage", amount = (def.storagePerLevel or 100) * level },
            { key = "Radius", amount = radius },
        }
    end
    if type == "Barracks" then
        return { { key = "TrainingSpeed", amount = math.floor(0.15 * level * 100 + 0.5), suffix = "% faster" } }
    end
    return {}
end

-- Structured cost for logo-chip rendering: {{ key = "Food", amount = n }, ...}
function Buildings.costInfo(cost)
    local out = {}
    for _, res in ipairs(RESOURCES) do
        local v = cost and cost[res] or 0
        if v > 0 then table.insert(out, { key = res, amount = v }) end
    end
    return out
end

return Buildings
