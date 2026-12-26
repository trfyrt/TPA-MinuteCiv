-- Buildings (ModuleScript) - Minute Civ tycoon building definitions & cost math
local Buildings = {}

Buildings.MAX_LEVEL = 3
Buildings.COPY_COST_MULT = 1.4

-- Resource costs use kingdom resources: Food / Production / Gold.
Buildings.DEFS = {
    TownHall = {
        name = "Town Hall", order = 1, maxLevel = 3, buildable = false, upgradable = true,
        desc = "Trains units here. Town Hall level raises unit cap (10/30/50) and queue (4/6/8). Claims tiles, stores resources and adds DEF.",
        baseCost = { Food = 80, Production = 60, Gold = 40 }, baseTime = 480,
        upgradeCostMult = { 2.2, 4.5 }, upgradeTimeMult = { 1.8, 3.2 },
        baseDef = 24, defPerLevel = 8, storagePerLevel = 100, radiusByLevel = { 1, 2, 2 },
        color = Color3.fromRGB(156, 150, 138),
    },
    Farm = {
        name = "Farm", order = 2, maxLevel = 3, buildable = true, upgradable = true,
        desc = "+2 Food/min. +25% output on Food tiles.",
        baseCost = { Production = 20, Gold = 10 }, baseTime = 60,
        upgradeCostMult = { 2.2, 4.5 }, upgradeTimeMult = { 1.8, 3.2 },
        resource = "Food", baseRate = 2, matchResource = "Food",
        color = Color3.fromRGB(104, 172, 88),
    },
    Workshop = {
        name = "Workshop", order = 3, maxLevel = 3, buildable = true, upgradable = true,
        desc = "+1 Production/min. +25% output on Production tiles.",
        baseCost = { Food = 30, Gold = 15 }, baseTime = 90,
        upgradeCostMult = { 2.2, 4.5 }, upgradeTimeMult = { 1.8, 3.2 },
        resource = "Production", baseRate = 1, matchResource = "Production",
        color = Color3.fromRGB(186, 122, 66),
    },
    Market = {
        name = "Market", order = 4, maxLevel = 3, buildable = true, upgradable = true,
        desc = "+1 Gold/min. +25% output on Gold tiles.",
        baseCost = { Food = 25, Production = 20 }, baseTime = 90,
        upgradeCostMult = { 2.2, 4.5 }, upgradeTimeMult = { 1.8, 3.2 },
        resource = "Gold", baseRate = 1, matchResource = "Gold",
        color = Color3.fromRGB(224, 186, 92),
    },
    Barracks = {
        name = "Barracks", order = 5, maxLevel = 3, buildable = true, upgradable = true,
        desc = "Optional! Units train at the Town Hall. Barracks makes training 15% faster per level.",
        baseCost = { Food = 40, Production = 30 }, baseTime = 180,
        upgradeCostMult = { 2.2, 4.5 }, upgradeTimeMult = { 1.8, 3.2 },
        color = Color3.fromRGB(178, 76, 68),
    },
    Library = {
        name = "Library", order = 6, maxLevel = 3, buildable = true, upgradable = true,
        desc = "+1 Research point/min toward your selected tech.",
        baseCost = { Food = 30, Production = 30, Gold = 20 }, baseTime = 240,
        upgradeCostMult = { 2.2, 4.5 }, upgradeTimeMult = { 1.8, 3.2 },
        resource = "Research", baseRate = 1,
        color = Color3.fromRGB(112, 108, 196),
    },
    Storehouse = {
        name = "Storehouse", order = 7, maxLevel = 3, buildable = true, upgradable = true,
        desc = "+150 storage per level for every resource.",
        baseCost = { Production = 35, Gold = 20 }, baseTime = 150,
        upgradeCostMult = { 2.2, 4.5 }, upgradeTimeMult = { 1.8, 3.2 },
        color = Color3.fromRGB(146, 106, 70),
    },
    Watchtower = {
        name = "Watchtower", order = 8, maxLevel = 3, buildable = true, upgradable = true,
        desc = "+8 settlement DEF per level.",
        baseCost = { Food = 25, Production = 35 }, baseTime = 150,
        upgradeCostMult = { 2.2, 4.5 }, upgradeTimeMult = { 1.8, 3.2 },
        defPerLevel = 8,
        color = Color3.fromRGB(120, 136, 156),
    },
}

Buildings.ORDER = { "Farm", "Workshop", "Market", "Barracks", "Library", "Storehouse", "Watchtower" }

function Buildings.levelOutputMult(level)
    level = math.clamp(math.floor(tonumber(level) or 1), 1, 3)
    return 1 + 0.5 * (level - 1) -- L1 1.0, L2 1.5, L3 2.0
end

function Buildings.get(type)
    return Buildings.DEFS[type]
end

function Buildings.roundCost(cost, mult)
    local out = {}
    for _, res in ipairs({ "Food", "Production", "Gold" }) do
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
        costMult *= def.upgradeCostMult and def.upgradeCostMult[idx] or 2.2
        timeMult *= def.upgradeTimeMult and def.upgradeTimeMult[idx] or 1.8
    end
    local cost = Buildings.roundCost(def.baseCost, costMult)
    local time = math.max(1, math.floor(def.baseTime * timeMult + 0.5))
    return cost, time
end

function Buildings.costText(cost)
    local parts = {}
    for _, res in ipairs({ "Food", "Production", "Gold" }) do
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
    if type == "Farm" then return "+" .. string.format("%.1f", 2 * mult) .. " Food/min" end
    if type == "Workshop" then return "+" .. string.format("%.1f", 1 * mult) .. " Prod/min" end
    if type == "Market" then return "+" .. string.format("%.1f", 1 * mult) .. " Gold/min" end
    if type == "Library" then return "+" .. string.format("%.1f", 1 * mult) .. " Research/min" end
    if type == "Storehouse" then return "+" .. tostring(150 * level) .. " storage" end
    if type == "Watchtower" then return "+" .. tostring(8 * level) .. " DEF" end
    if type == "TownHall" then
        local radius = def.radiusByLevel[level] or 1
        return "Radius " .. tostring(radius) .. " · +" .. tostring(100 * level) .. " storage"
    end
    if type == "Barracks" then
        return "Training " .. tostring(math.floor(0.15 * level * 100 + 0.5)) .. "% faster"
    end
    return ""
end

return Buildings
