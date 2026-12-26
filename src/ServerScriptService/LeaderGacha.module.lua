-- LeaderGacha (ModuleScript) - Minute Civ lobby gacha, profiles & prophecy pools
local LeaderGacha = {}

local Persistence = require(game:GetService("ServerScriptService"):WaitForChild("Persistence"))

LeaderGacha.STARTING_COINS = Persistence.STARTING_COINS
LeaderGacha.PULL_COST = 100
LeaderGacha.PITY_LIMIT = 50
LeaderGacha.ODDS = { Common = 0.70, Rare = 0.20, Epic = 0.08, Mythic = 0.02 }

LeaderGacha.RarityColor = {
    Common = Color3.fromRGB(160, 160, 160),
    Rare = Color3.fromRGB(90, 170, 255),
    Epic = Color3.fromRGB(180, 100, 255),
    Mythic = Color3.fromRGB(255, 200, 60),
}

LeaderGacha.LeaderData = {
    Steward = { id = "Steward", name = "Steward", rarity = "Common", passive = "+25% Production income", passiveKey = "production25",
        ultimate = "Muster", ultimateDesc = "Train a free Settler instantly", energyCost = 40 },
    Merchant = { id = "Merchant", name = "Merchant", rarity = "Common", passive = "+30% Gold income", passiveKey = "gold30",
        ultimate = "Trade Wind", ultimateDesc = "Gain 50 Gold", energyCost = 40 },
    Scholar = { id = "Scholar", name = "Scholar", rarity = "Common", passive = "+25% Research Points", passiveKey = "research25",
        ultimate = "Insight", ultimateDesc = "Gain 10 Research Points", energyCost = 40 },
    Pathfinder = { id = "Pathfinder", name = "Pathfinder", rarity = "Rare", passive = "Scouts & Settlers +1 move", passiveKey = "pathfinder",
        ultimate = "Forced March", ultimateDesc = "Scouts and Settlers move again now", energyCost = 70 },
    Architect = { id = "Architect", name = "Architect", rarity = "Rare", passive = "Unit Production costs -20%", passiveKey = "prodCost20",
        ultimate = "Fortify", ultimateDesc = "Heal all units and +8 max HP", energyCost = 70 },
    Spymaster = { id = "Spymaster", name = "Spymaster", rarity = "Epic", passive = "See chests and enemy details", passiveKey = "spy",
        ultimate = "Sabotage", ultimateDesc = "Steal 15% of rivals Gold, freeze them 30s", energyCost = 100 },
    Sovereign = { id = "Sovereign", name = "Sovereign", rarity = "Mythic", passive = "+20% all income, +5 Energy per action", passiveKey = "sovereign",
        ultimate = "Decree", ultimateDesc = "Free next upgrade + free Warrior", energyCost = 100 },
}

LeaderGacha.MidPool = {
    { id = "Quartermaster", name = "Quartermaster", rarity = "Rare", passive = "Unit Food costs -15%", passiveKey = "foodCost15",
        ultimate = "Supply Drop", ultimateDesc = "+40 Food and +30 Production", energyCost = 70, weight = 17.5 },
    { id = "Cartographer", name = "Cartographer", rarity = "Rare", passive = "Explore acts give +5 Energy", passiveKey = "exploreEnergy5",
        ultimate = "Hidden Cache", ultimateDesc = "+15 Prophecy Tokens", energyCost = 70, weight = 17.5 },
    { id = "Drillmaster", name = "Drillmaster", rarity = "Rare", passive = "Warriors +2 attack", passiveKey = "warriorAtk2",
        ultimate = "Rally", ultimateDesc = "All Warriors attack again now", energyCost = 70, weight = 17.5 },
    { id = "Treasurer", name = "Treasurer", rarity = "Rare", passive = "+20% Gold income", passiveKey = "gold20",
        ultimate = "Tithes", ultimateDesc = "Gain 60 Gold", energyCost = 70, weight = 17.5 },
    { id = "Engineer", name = "Engineer", rarity = "Epic", passive = "Upgrades cost 15% less Research", passiveKey = "techDiscount1",
        ultimate = "Blueprint", ultimateDesc = "Complete the next upgrade free", energyCost = 100, weight = 15 },
    { id = "Warlord", name = "Warlord", rarity = "Epic", passive = "Combat acts give +5 Energy", passiveKey = "combatEnergy5",
        ultimate = "Blitz", ultimateDesc = "All Warriors attack again now", energyCost = 100, weight = 15 },
}

LeaderGacha.EndgamePool = {
    { id = "Oracle", name = "Oracle", rarity = "Epic", passive = "First Prophecy pull costs 10 less; +1 Energy per action", passiveKey = "oracle",
        ultimate = "Premonition", ultimateDesc = "+20 Tokens, all units ready now", energyCost = 100, weight = 30 },
    { id = "Guardian", name = "Guardian", rarity = "Epic", passive = "All units +5 max HP", passiveKey = "unitHp5",
        ultimate = "Aegis", ultimateDesc = "Heal all units and reinforce every settlement", energyCost = 100, weight = 30 },
    { id = "Conqueror", name = "Conqueror", rarity = "Mythic", passive = "Captured cities give +50% Gold", passiveKey = "conqueror",
        ultimate = "Domination", ultimateDesc = "Warriors attack twice; nearby enemies take 8 damage", energyCost = 100, weight = 13.4 },
    { id = "Visionary", name = "Visionary", rarity = "Mythic", passive = "+30% Research Points", passiveKey = "research30",
        ultimate = "Singularity", ultimateDesc = "+5 Research per unfinished upgrade", energyCost = 100, weight = 13.3 },
    { id = "Magnate", name = "Magnate", rarity = "Mythic", passive = "+30% Gold income", passiveKey = "gold30m",
        ultimate = "Golden Age", ultimateDesc = "Income x2 for the next 2 turns", energyCost = 100, weight = 13.3 },
}

LeaderGacha.profiles = setmetatable({}, { __mode = "k" })

local charById = {}
for id, data in pairs(LeaderGacha.LeaderData) do charById[id] = data end
for _, entry in ipairs(LeaderGacha.MidPool) do charById[entry.id] = entry end
for _, entry in ipairs(LeaderGacha.EndgamePool) do charById[entry.id] = entry end

local function poolOdds(pool)
    local total, out = 0, {}
    for _, entry in ipairs(pool) do total += entry.weight or 1 end
    for _, entry in ipairs(pool) do
        local pct = math.floor(((entry.weight or 1) / total) * 100 + 0.5)
        out[entry.rarity] = (out[entry.rarity] or 0) + pct
    end
    return out
end

local POOL_ODDS = {
    mid = poolOdds(LeaderGacha.MidPool),
    endgame = poolOdds(LeaderGacha.EndgamePool),
}

function LeaderGacha:getProfile(player)
    local p = self.profiles[player]
    if p then return p end
    local data = Persistence:get(player)
    if not data then
        data = Persistence:load(player)
    end
    p = Persistence.normalizeProfile(type(data.profile) == "table" and data.profile or Persistence.newProfile())
    data.profile = p
    local hasAny = false
    for _ in pairs(p.owned) do
        hasAny = true
        break
    end
    if not hasAny then
        local commons = { "Steward", "Merchant", "Scholar" }
        local pick = commons[math.random(#commons)]
        p.owned[pick] = true
        p.active = pick
        Persistence:markDirty(player)
    end
    if not p.active or not p.owned[p.active] then
        for id, owned in pairs(p.owned) do
            if owned == true then
                p.active = id
                break
            end
        end
    end
    self.profiles[player] = p
    return p
end

function LeaderGacha:saveProfile(player)
    Persistence:markDirty(player)
end

function LeaderGacha:addCoins(player, amount)
    local p = self:getProfile(player)
    p.coins = math.max(0, p.coins + amount)
    self:saveProfile(player)
    return p.coins
end

function LeaderGacha:duplicateToShards(rarity)
    if rarity == "Common" then return 50 end
    if rarity == "Rare" then return 100 end
    if rarity == "Epic" then return 150 end
    if rarity == "Mythic" then return 200 end
    return 0
end

function LeaderGacha:rollRarity(pity)
    if pity >= self.PITY_LIMIT then
        return "Mythic"
    end
    local roll = math.random()
    local acc = 0
    for _, rarity in ipairs({ "Common", "Rare", "Epic", "Mythic" }) do
        acc += self.ODDS[rarity]
        if roll <= acc then
            return rarity
        end
    end
    return "Common"
end

function LeaderGacha:selectLeader(player, id)
    local p = self:getProfile(player)
    if not p.owned[id] or not self.LeaderData[id] then
        return false, "You do not own that character"
    end
    p.active = id
    self:saveProfile(player)
    return true, "Starter set to " .. self.LeaderData[id].name
end

function LeaderGacha:pullLobby(player, count)
    local p = self:getProfile(player)
    count = math.clamp(math.floor(tonumber(count) or 1), 1, 10)
    local results = {}
    local totalCost = count * self.PULL_COST
    if p.coins < totalCost then
        return results, "Need " .. totalCost .. " Coins"
    end
    for _ = 1, count do
        p.coins -= self.PULL_COST
        p.pity += 1
        local rarity = self:rollRarity(p.pity)
        if rarity == "Mythic" then
            p.pity = 0
        end
        local pool = {}
        for id, data in pairs(self.LeaderData) do
            if data.rarity == rarity then
                table.insert(pool, id)
            end
        end
        local id = pool[math.random(#pool)]
        local data = self.LeaderData[id]
        if p.owned[id] then
            local shards = self:duplicateToShards(rarity)
            p.shards += shards
            table.insert(results, { id = id, name = data.name, rarity = rarity, duplicate = true, shards = shards })
        else
            p.owned[id] = true
            table.insert(results, { id = id, name = data.name, rarity = rarity, duplicate = false })
        end
    end
    self:saveProfile(player)
    return results, nil
end

function LeaderGacha:rollProphecy(tier)
    local pool = (tier == "endgame") and self.EndgamePool or self.MidPool
    local total = 0
    for _, entry in ipairs(pool) do
        total += entry.weight or 1
    end
    local roll = math.random() * total
    local acc = 0
    for _, entry in ipairs(pool) do
        acc += entry.weight or 1
        if roll <= acc then
            return entry
        end
    end
    return pool[#pool]
end

function LeaderGacha:charData(id)
    return charById[id]
end

function LeaderGacha:poolOdds(tier)
    return POOL_ODDS[tier]
end

function LeaderGacha:profilePayload(player)
    local p = self:getProfile(player)
    return {
        coins = p.coins,
        shards = p.shards,
        active = p.active,
        pity = p.pity,
        pityLimit = self.PITY_LIMIT,
        owned = p.owned,
        odds = self.ODDS,
        leaders = self.LeaderData,
    }
end

return LeaderGacha
