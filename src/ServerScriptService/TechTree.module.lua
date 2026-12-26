-- TechTree (ModuleScript) - Minute Civ research tree (research points from Libraries)
local TechTree = {}

-- Three tycoon-style upgrade tracks, one per key building. Each track has
-- three sequential marks (MK I -> MK II -> MK III); a mark can only be
-- researched once the previous mark in the same branch is complete.
-- `cost` is research points required (Libraries generate points in real
-- time; Research AP and ultimates add bonus points).
TechTree.BRANCHES = {
    food = { "agriculture", "irrigation", "harvest" },
    gold = { "trade", "minting", "bazaar" },
    army = { "military", "fortification", "logistics" },
}

TechTree.TECHS = {
    { id = "agriculture", branch = "food", tier = 1, name = "Agriculture", desc = "All Farms +25% Food", cost = 30 },
    { id = "irrigation", branch = "food", tier = 2, name = "Irrigation", desc = "All Farms +25% Food", cost = 55 },
    { id = "harvest", branch = "food", tier = 3, name = "Bumper Harvest", desc = "All Farms +25% Food", cost = 80 },
    { id = "trade", branch = "gold", tier = 1, name = "Trade Guilds", desc = "Markets +25% Gold · Workshops +25% Prod", cost = 40 },
    { id = "minting", branch = "gold", tier = 2, name = "Minting Rights", desc = "All Markets +25% Gold", cost = 65 },
    { id = "bazaar", branch = "gold", tier = 3, name = "Grand Bazaar", desc = "Markets +25% Gold · +10% all income", cost = 90 },
    { id = "military", branch = "army", tier = 1, name = "Drill Manuals", desc = "Warriors +2 ATK · cheap Settlers", cost = 40 },
    { id = "fortification", branch = "army", tier = 2, name = "Fortified Barracks", desc = "All units +10 HP", cost = 60 },
    { id = "logistics", branch = "army", tier = 3, name = "Logistics Corps", desc = "All units +1 move", cost = 80 },
}

TechTree.byId = {}
for _, t in ipairs(TechTree.TECHS) do
    TechTree.byId[t.id] = t
    local branchList = TechTree.BRANCHES[t.branch]
    t.prevId = (branchList and t.tier and t.tier > 1) and branchList[t.tier - 1] or nil
end

function TechTree:get(id)
    return self.byId[id]
end

return TechTree
