-- ClientUILayout (ModuleScript) - builds the lobby, HUD and modal panels
local RS = game:GetService("ReplicatedStorage")
local Theme = require(script.Parent:WaitForChild("ClientUITheme"))
local C = Theme.C
local RARITY_DARK = Theme.RARITY_DARK
local RARITY_LIGHT = Theme.RARITY_LIGHT
local F_TITLE = Theme.F_TITLE
local F_BOLD = Theme.F_BOLD
local F_BLACK = Theme.F_BLACK
local F_BODY = Theme.F_BODY
local TICK_LENGTH = Theme.TICK_LENGTH
local economyTarget = Theme.economyTarget
local fmt = Theme.fmt
local new = Theme.new
local corner = Theme.corner
local stroke = Theme.stroke
local mkLabel = Theme.mkLabel
local mkButton = Theme.mkButton
local RES_ICON_IDS = Theme.RES_ICON_IDS
local RES_META = Theme.RES_META
local RES_KEY_ALIAS = Theme.RES_KEY_ALIAS
local makeResIcon = Theme.makeResIcon
local clearIconHolder = Theme.clearIconHolder
local makePanel = Theme.makePanel
local makeHeader = Theme.makeHeader
local addCloseButton = Theme.addCloseButton

local Layout = {}

function Layout.build(UI, canvas, Hooks)
    Hooks = Hooks or {}
    -- ============ CHARACTER AVATARS ============
    local CHAR_MODELS = { starter = "Lion", mid = "Owl", endgame = "Beetle" }
    local charModelFolder = RS:FindFirstChild("CharModels")

    local function setCardAvatar(vp, slot)
        if not vp or not charModelFolder then return end
        local wm = vp:FindFirstChild("WM")
        if wm then wm:Destroy() end
        wm = Instance.new("WorldModel")
        wm.Name = "WM"
        wm.Parent = vp
        local src = charModelFolder:FindFirstChild(CHAR_MODELS[slot] or "")
        if not src then return end
        local model = src:Clone()
        for _, d in ipairs(model:GetDescendants()) do
            if d:IsA("BasePart") then
                d.Anchored = true
                d.CanCollide = false
                d.CastShadow = false
            end
        end
        pcall(function() model:ScaleTo(0.5) end)
        local cf, size = model:GetBoundingBox()
        local center = cf.Position
        for _, d in ipairs(model:GetDescendants()) do
            if d:IsA("BasePart") then
                d.CFrame = CFrame.new(d.Position - center) * (d.CFrame - d.CFrame.Position)
            end
        end
        model.Parent = wm
        local vcam = vp:FindFirstChildOfClass("Camera")
        if not vcam then
            vcam = Instance.new("Camera")
            vcam.Parent = vp
        end
        vp.CurrentCamera = vcam
        vp.Ambient = Color3.fromRGB(200, 200, 205)
        vp.LightColor = Color3.fromRGB(255, 245, 235)
        vp.LightDirection = Vector3.new(-0.4, -1, -0.6)
        vcam.FieldOfView = 40
        local dist = math.max(size.Y * 1.55, 3)
        vcam.CFrame = CFrame.lookAt(Vector3.new(0, size.Y * 0.12, dist), Vector3.new(0, 0, 0))
    end

    -- ============ LOBBY ============
    local lobby = new("Frame", {
        Name = "Lobby",
        BackgroundColor3 = C.paper,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 40, 0, 20),
        Size = UDim2.new(0, 1200, 0, 680),
        ClipsDescendants = true,
    }, canvas)
    corner(lobby, 16)
    stroke(lobby, C.gold, 2.5, 0.05)

    local lobbyHeader = new("Frame", {
        BackgroundColor3 = C.navy,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 0),
        Size = UDim2.new(1, 0, 0, 86),
    }, lobby)
    new("Frame", { BackgroundColor3 = C.gold, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -3), Size = UDim2.new(1, 0, 0, 3) }, lobbyHeader)

    local titleLabel = mkLabel(lobbyHeader, "MINUTE CIV", 42, C.textLight, UDim2.new(0, 32, 0, 6), UDim2.new(0, 520, 0, 48), Enum.TextXAlignment.Left, F_TITLE)
    local subtitleLabel = mkLabel(lobbyHeader, "Build your kingdom, grow your land, and explore with friends!", 17, C.textLightMuted, UDim2.new(0, 34, 0, 52), UDim2.new(0, 690, 0, 22), Enum.TextXAlignment.Left, F_BODY)

    local function statBox(x, title, valueColor, iconKey)
        local f = new("Frame", {
            BackgroundColor3 = C.navyDark,
            BorderSizePixel = 0,
            Position = UDim2.new(0, x, 0, 12),
            Size = UDim2.new(0, 138, 0, 62),
        }, lobbyHeader)
        corner(f, 14)
        stroke(f, C.gold, 2, 0.4)
        mkLabel(f, title, 12, C.textLightMuted, UDim2.new(0, 10, 0, 4), UDim2.new(0, 80, 0, 16), Enum.TextXAlignment.Left, F_BOLD)
        local v = mkLabel(f, "0", 24, valueColor, UDim2.new(0, 10, 0, 20), UDim2.new(0, 80, 0, 32), Enum.TextXAlignment.Left, F_BOLD)
        new("ImageLabel", {
            BackgroundTransparency = 1,
            Image = RES_ICON_IDS[iconKey] or "",
            Position = UDim2.new(0, 92, 0, 13),
            Size = UDim2.new(0, 36, 0, 36),
            ScaleType = Enum.ScaleType.Fit,
        }, f)
        return v
    end

    local coinsLabel = statBox(754, "COINS", C.textLight, "Coins")
    local shardsLabel = statBox(900, "SHARDS", C.tokenLight, "Shards")
    local pityLabel = statBox(1046, "PITY", C.textLight, "Pity")

    local function paperCard(parent, x, y, w, h, bg)
        local f = new("Frame", {
            BackgroundColor3 = bg or C.paperDark,
            BorderSizePixel = 0,
            Position = UDim2.new(0, x, 0, y),
            Size = UDim2.new(0, w, 0, h),
        }, parent)
        corner(f, 12)
        stroke(f, C.goldDark, 1.2, 0.45)
        return f
    end

    local starterPanel = paperCard(lobby, 28, 100, 432, 334)
    mkLabel(starterPanel, "ACTIVE STARTER", 15, C.goldDeep, UDim2.new(0, 18, 0, 12), UDim2.new(0, 220, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
    mkLabel(starterPanel, "Leads your kingdom", 14, C.textMuted, UDim2.new(0, 240, 0, 12), UDim2.new(0, 174, 0, 20), Enum.TextXAlignment.Right, F_BODY)

    local starterPreview = new("ViewportFrame", {
        BackgroundColor3 = C.paperDarker,
        BackgroundTransparency = 0.25,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 18, 0, 44),
        Size = UDim2.new(0, 160, 0, 210),
    }, starterPanel)
    corner(starterPreview, 10)
    stroke(starterPreview, C.goldDark, 1.2, 0.4)
    setCardAvatar(starterPreview, "starter")

    local activeName = mkLabel(starterPanel, "-", 30, C.textDark, UDim2.new(0, 194, 0, 44), UDim2.new(0, 224, 0, 38), Enum.TextXAlignment.Left, F_TITLE)
    local activeRarity = mkLabel(starterPanel, "-", 16, C.textMuted, UDim2.new(0, 196, 0, 84), UDim2.new(0, 220, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
    local activePassive = mkLabel(starterPanel, "", 16, C.textDark, UDim2.new(0, 196, 0, 112), UDim2.new(0, 222, 0, 54), Enum.TextXAlignment.Left, F_BODY, true)
    local activeUlt = mkLabel(starterPanel, "", 15, C.goldDeep, UDim2.new(0, 196, 0, 168), UDim2.new(0, 222, 0, 80), Enum.TextXAlignment.Left, F_BODY, true)
    local starterHint = mkLabel(starterPanel, "Click an owned leader in your collection below to change your starter. Your starter is locked in once your kingdom is founded.", 13, C.textMuted, UDim2.new(0, 18, 0, 282), UDim2.new(0, 396, 0, 44), Enum.TextXAlignment.Left, F_BODY, true)

    local gachaPanel = paperCard(lobby, 476, 100, 696, 334)
    mkLabel(gachaPanel, "RECRUIT LEADERS", 15, C.goldDeep, UDim2.new(0, 18, 0, 12), UDim2.new(0, 300, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
    mkLabel(gachaPanel, "Spend Coins on new leaders. Duplicates become Shards. Pull 50 guarantees a Mythic.", 14, C.textMuted, UDim2.new(0, 18, 0, 32), UDim2.new(0, 660, 0, 20), Enum.TextXAlignment.Left, F_BODY)

    local oddsDefs = {
        { name = "Common 70%", color = RARITY_DARK.Common },
        { name = "Rare 20%", color = RARITY_DARK.Rare },
        { name = "Epic 8%", color = RARITY_DARK.Epic },
        { name = "Mythic 2%", color = RARITY_DARK.Mythic },
    }
    for i, o in ipairs(oddsDefs) do
        local dot = new("Frame", {
            BackgroundColor3 = o.color,
            BorderSizePixel = 0,
            Position = UDim2.new(0, 18 + (i - 1) * 162, 0, 64),
            Size = UDim2.new(0, 12, 0, 12),
        }, gachaPanel)
        corner(dot, 6)
        mkLabel(gachaPanel, o.name, 15, o.color, UDim2.new(0, 36 + (i - 1) * 162, 0, 56), UDim2.new(0, 140, 0, 26), Enum.TextXAlignment.Left, F_BOLD)
    end

    local pull1 = mkButton(gachaPanel, "PULL 1  ·  100 COINS", 20, UDim2.new(0, 18, 0, 94), UDim2.new(0, 322, 0, 64), C.gold, C.textDark, F_BOLD)
    stroke(pull1, C.goldDark, 1.5, 0.2)
    local pull10 = mkButton(gachaPanel, "PULL 10  ·  1,000 COINS", 20, UDim2.new(0, 356, 0, 94), UDim2.new(0, 322, 0, 64), C.navy, C.textLight, F_BOLD)
    stroke(pull10, C.gold, 1.5, 0.35)

    local lobbyNotice = mkLabel(gachaPanel, "Welcome, ruler. Recruit a leader or enter your kingdom.", 18, C.textDark, UDim2.new(0, 18, 0, 170), UDim2.new(0, 660, 0, 46), Enum.TextXAlignment.Left, F_BOLD, true)
    mkLabel(gachaPanel, "• Pulls cost 100 Coins each. You start with 300 Coins; mint Gold into Coins inside your kingdom.", 14, C.textMuted, UDim2.new(0, 18, 0, 228), UDim2.new(0, 660, 0, 20), Enum.TextXAlignment.Left, F_BODY)
    mkLabel(gachaPanel, "• Each leader has a passive bonus and an Energy-cost ultimate. Only your active starter leads your kingdom.", 14, C.textMuted, UDim2.new(0, 18, 0, 250), UDim2.new(0, 660, 0, 20), Enum.TextXAlignment.Left, F_BODY)
    mkLabel(gachaPanel, "• Duplicates give Shards: Common 50, Rare 100, Epic 150, Mythic 200.", 14, C.textMuted, UDim2.new(0, 18, 0, 272), UDim2.new(0, 660, 0, 20), Enum.TextXAlignment.Left, F_BODY)

    local collectionPanel = paperCard(lobby, 28, 446, 1144, 176)
    mkLabel(collectionPanel, "STARTER COLLECTION", 15, C.goldDeep, UDim2.new(0, 18, 0, 10), UDim2.new(0, 190, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
    local collectionCount = mkLabel(collectionPanel, "0/7", 15, C.textMuted, UDim2.new(0, 196, 0, 10), UDim2.new(0, 70, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
    mkLabel(collectionPanel, "Click an owned leader to make them your starter", 14, C.textMuted, UDim2.new(0, 400, 0, 10), UDim2.new(0, 726, 0, 20), Enum.TextXAlignment.Right, F_BODY)
    local grid = new("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 16, 0, 40),
        Size = UDim2.new(0, 1112, 0, 120),
    }, collectionPanel)

    local startBtn = mkButton(lobby, "ENTER WORLD", 22, UDim2.new(0, 912, 0, 630), UDim2.new(0, 260, 0, 46), C.gold, C.textDark, F_BOLD)
    stroke(startBtn, C.goldDark, 1.5, 0.15)
    mkLabel(lobby, "Tip: Your kingdom is saved automatically. Open chests in the world to earn Prophecy Tokens for the Mirror.", 15, C.textMuted, UDim2.new(0, 32, 0, 630), UDim2.new(0, 850, 0, 44), Enum.TextXAlignment.Left, F_BODY)

    -- ============ MATCH HUD ============
    UI.matchFrame = new("Frame", {
        Name = "Match",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0),
        Visible = false,
    }, canvas)

    UI.hudRoot = new("Frame", {
        Name = "HudRoot",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0),
    }, UI.matchFrame)

    -- Compact status pill: phase, tick and timer only.
    UI.statusPill = new("Frame", {
        Name = "StatusPill",
        BackgroundColor3 = C.navy,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 20, 0, 16),
        Size = UDim2.new(0, 340, 0, 42),
    }, UI.hudRoot)
    corner(UI.statusPill, 21)
    stroke(UI.statusPill, C.gold, 1.6, 0.2)
    UI.phaseTickLabel = mkLabel(UI.statusPill, "WORLD · LIVE", 15, C.textLight, UDim2.new(0, 18, 0, 0), UDim2.new(0, 238, 1, 0), Enum.TextXAlignment.Left, F_BOLD)
    new("Frame", { BackgroundColor3 = C.gold, BackgroundTransparency = 0.55, BorderSizePixel = 0, Position = UDim2.new(0, 258, 0, 9), Size = UDim2.new(0, 1, 0, 24) }, UI.statusPill)
    UI.timerLabel = mkLabel(UI.statusPill, "", 20, C.textLight, UDim2.new(0, 266, 0, 0), UDim2.new(0, 64, 1, 0), Enum.TextXAlignment.Center, F_BLACK)
    UI.timerLabel.Visible = false

    -- Left rail: chunky tycoon resource cards stacked vertically.
    UI.resourceChip = new("Frame", {
        Name = "ResourceCards",
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 20, 0, 64),
        Size = UDim2.new(0, 256, 0, 424),
    }, UI.hudRoot)

    local function resourceCard(y, h, accent, iconKey, title, big)
        local card = new("Frame", {
            BackgroundColor3 = C.paper,
            BorderSizePixel = 0,
            Position = UDim2.new(0, 0, 0, y),
            Size = UDim2.new(0, 256, 0, h),
        }, UI.resourceChip)
        corner(card, 18)
        local cardStroke = stroke(card, accent, big and 3 or 2.2, 0.15)
        new("Frame", { BackgroundColor3 = accent, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 0, 5) }, card)
        -- Gold/Food/Production are symbol-only in the main HUD; Research/Energy keep titles.
        local symbolOnly = iconKey == "Gold" or iconKey == "Food" or iconKey == "Production"
        local textAccent = accent
        if iconKey == "Gold" then textAccent = C.goldDeep
        elseif iconKey == "Food" then textAccent = C.foodDark
        elseif iconKey == "Production" then textAccent = C.prodDark
        elseif iconKey == "Research" then textAccent = C.tokenDark
        elseif iconKey == "Energy" then textAccent = C.goldDeep end
        local badgeSize = symbolOnly and 52 or 48
        local badge = new("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            Position = UDim2.new(0, 10, 0, math.floor((h - badgeSize) / 2)),
            Size = UDim2.new(0, badgeSize, 0, badgeSize),
        }, card)
        corner(badge, badgeSize / 2)
        stroke(badge, accent, 2.5, 0.1)
        new("ImageLabel", {
            BackgroundTransparency = 1,
            Image = RES_ICON_IDS[iconKey] or "",
            Position = UDim2.new(0, 3, 0, 3),
            Size = UDim2.new(0, badgeSize - 6, 0, badgeSize - 6),
            ScaleType = Enum.ScaleType.Fit,
        }, badge)
        local textX = 10 + badgeSize + 10
        local valY, rateY = 0, 0
        if symbolOnly then
            valY = big and 14 or 10
            rateY = valY + (big and 36 or 30)
        else
            mkLabel(card, title, 15, textAccent, UDim2.new(0, textX, 0, big and 10 or 8), UDim2.new(1, -textX - 8, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
            valY = big and 30 or 27
            rateY = big and 63 or 55
        end
        local val = mkLabel(card, "0", big and 30 or 25, C.textDark, UDim2.new(0, textX, 0, valY), UDim2.new(1, -textX - 8, 0, big and 34 or 30), Enum.TextXAlignment.Left, F_BLACK)
        local rateX = textX
        if symbolOnly then
            makeResIcon(card, iconKey, textX, rateY + (big and 1 or 0), big and 17 or 15)
            rateX = textX + (big and 22 or 19)
        end
        local rate = mkLabel(card, "+0/min", 15, textAccent, UDim2.new(0, rateX, 0, rateY), UDim2.new(1, -rateX - 8, 0, 18), Enum.TextXAlignment.Left, F_BOLD)
        return card, cardStroke, val, rate
    end

    local goldCard, goldCardStroke, resGoldLabel, resGoldRate = resourceCard(0, 84, C.gold, "Gold", "GOLD", true)
    local foodCard, foodCardStroke, resFoodLabel, resFoodRate = resourceCard(94, 84, Color3.fromRGB(130, 198, 118), "Food", "FOOD", true)
    local prodCard, prodCardStroke, resProdLabel, resProdRate = resourceCard(188, 72, Color3.fromRGB(255, 178, 110), "Production", "PRODUCTION", false)
    local researchCard, researchCardStroke, resResearchLabel, resResearchRate = resourceCard(270, 72, C.tokenLight, "Research", "RESEARCH", false)
    local energyCard, energyCardStroke, resEnergyLabel, resEnergyRate = resourceCard(352, 72, C.energyLight, "Energy", "ENERGY", false)
    UI.goldCard, UI.goldCardStroke, UI.resGoldLabel, UI.resGoldRate = goldCard, goldCardStroke, resGoldLabel, resGoldRate
    UI.foodCard, UI.foodCardStroke, UI.resFoodLabel, UI.resFoodRate = foodCard, foodCardStroke, resFoodLabel, resFoodRate
    UI.prodCard, UI.prodCardStroke, UI.resProdLabel, UI.resProdRate = prodCard, prodCardStroke, resProdLabel, resProdRate
    UI.researchCard, UI.researchCardStroke, UI.resResearchLabel, UI.resResearchRate = researchCard, researchCardStroke, resResearchLabel, resResearchRate
    UI.energyCard, UI.energyCardStroke, UI.resEnergyLabel, UI.resEnergyRate = energyCard, energyCardStroke, resEnergyLabel, resEnergyRate

    -- Training queue widget: visible whenever any town hall is training.
    UI.trainPanel = new("Frame", {
        Name = "TrainingPanel",
        BackgroundColor3 = C.paper,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 20, 0, 496),
        Size = UDim2.new(0, 256, 0, 118),
        Visible = false,
    }, UI.hudRoot)
    corner(UI.trainPanel, 18)
    stroke(UI.trainPanel, C.gold, 2.5, 0.1)
    mkLabel(UI.trainPanel, "TRAINING", 15, C.goldDeep, UDim2.new(0, 14, 0, 8), UDim2.new(0, 120, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
    UI.trainCityLabel = mkLabel(UI.trainPanel, "", 15, C.textMuted, UDim2.new(0, 14, 0, 28), UDim2.new(1, -28, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
    UI.trainUnitLabel = mkLabel(UI.trainPanel, "", 19, C.textDark, UDim2.new(0, 14, 0, 47), UDim2.new(1, -28, 0, 24), Enum.TextXAlignment.Left, F_BLACK)
    local trainBarBg = new("Frame", { BackgroundColor3 = C.paperDarker, BorderSizePixel = 0, Position = UDim2.new(0, 14, 0, 74), Size = UDim2.new(0, 228, 0, 12) }, UI.trainPanel)
    corner(trainBarBg, 6)
    UI.trainFill = new("Frame", { BackgroundColor3 = C.gold, BorderSizePixel = 0, Size = UDim2.new(0, 0, 1, 0) }, trainBarBg)
    corner(UI.trainFill, 6)
    UI.trainTimeLabel = mkLabel(UI.trainPanel, "", 16, C.textDark, UDim2.new(0, 14, 0, 90), UDim2.new(1, -28, 0, 22), Enum.TextXAlignment.Left, F_BOLD)

    -- Right rail: vertical menu.
    UI.goalsBtn = mkButton(UI.hudRoot, "WORLD", 15, UDim2.new(0, 1136, 0, 64), UDim2.new(0, 124, 0, 44), C.paper, C.textDark, F_BOLD)
    stroke(UI.goalsBtn, C.goldDeep, 1.2, 0.35)
    UI.empireBtn = mkButton(UI.hudRoot, "EMPIRE", 15, UDim2.new(0, 1136, 0, 116), UDim2.new(0, 124, 0, 44), C.paper, C.textDark, F_BOLD)
    stroke(UI.empireBtn, C.goldDeep, 1.2, 0.35)
    UI.techBtn = mkButton(UI.hudRoot, "UPGRADES", 15, UDim2.new(0, 1136, 0, 168), UDim2.new(0, 124, 0, 44), C.paper, C.textDark, F_BOLD)
    stroke(UI.techBtn, C.goldDeep, 1.2, 0.35)
    UI.prophecyBtn = mkButton(UI.hudRoot, "MIRROR 0", 15, UDim2.new(0, 1136, 0, 220), UDim2.new(0, 124, 0, 44), C.paper, C.textDark, F_BOLD)
    stroke(UI.prophecyBtn, C.goldDeep, 1.2, 0.35)
    UI.camBtn = mkButton(UI.hudRoot, "CAM · ISO", 15, UDim2.new(0, 1136, 0, 272), UDim2.new(0, 124, 0, 36), C.paper, C.textDark, F_BOLD)
    stroke(UI.camBtn, C.goldDeep, 1.2, 0.35)
    UI.resBtn = mkButton(UI.hudRoot, "RES · OFF", 15, UDim2.new(0, 1136, 0, 316), UDim2.new(0, 124, 0, 36), C.paper, C.textDark, F_BOLD)
    stroke(UI.resBtn, C.goldDeep, 1.2, 0.35)
    UI.helpBtn = mkButton(UI.hudRoot, "?", 19, UDim2.new(0, 1136, 0, 360), UDim2.new(0, 124, 0, 44), C.paper, C.textDark, F_BOLD)
    stroke(UI.helpBtn, C.goldDeep, 1.2, 0.35)
    UI.hideBtn = mkButton(UI.hudRoot, "HIDE", 15, UDim2.new(0, 1136, 0, 412), UDim2.new(0, 124, 0, 36), C.paper, C.textMuted, F_BOLD)
    stroke(UI.hideBtn, C.goldDeep, 1.2, 0.45)

    UI.restoreBtn = mkButton(UI.matchFrame, "SHOW UI", 13, UDim2.new(0, 1178, 0, 16), UDim2.new(0, 82, 0, 34), C.paper, C.textDark, F_BOLD)
    stroke(UI.restoreBtn, C.gold, 1.2, 0.3)
    UI.restoreBtn.Visible = false

    -- Bottom command bar: changes with the selected unit or city.
    UI.contextPanel = new("Frame", {
        Name = "ContextPanel",
        BackgroundColor3 = C.paper,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, -16),
        Size = UDim2.new(0, 740, 0, 158),
        ClipsDescendants = true,
    }, UI.hudRoot)
    corner(UI.contextPanel, 12)
    stroke(UI.contextPanel, C.gold, 2, 0.1)

    UI.ctxTitle = mkLabel(UI.contextPanel, "COMMAND", 20, C.goldDeep, UDim2.new(0, 20, 0, 10), UDim2.new(0, 700, 0, 24), Enum.TextXAlignment.Left, F_BOLD)
    UI.ctxLine = mkLabel(UI.contextPanel, "Tap your land to build or upgrade, a settlement to train, or a unit to move it.", 16, C.textDark, UDim2.new(0, 20, 0, 35), UDim2.new(0, 700, 0, 36), Enum.TextXAlignment.Left, F_BODY, true)
    UI.ctxLine.TextYAlignment = Enum.TextYAlignment.Top

    -- Logo chips row (resource costs / outputs for the current selection).
    UI.ctxChips = new("Frame", {
        Name = "ContextChips",
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 20, 0, 73),
        Size = UDim2.new(0, 700, 0, 20),
    }, UI.contextPanel)
    new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center }, UI.ctxChips)

    UI.contextActions = new("Frame", {
        Name = "ContextActions",
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 20, 0, 100),
        Size = UDim2.new(0, 700, 0, 44),
    }, UI.contextPanel)

    UI.actBtn1 = mkButton(UI.contextActions, "", 15, UDim2.new(0, 0, 0, 0), UDim2.new(0, 225, 0, 44), C.gold, C.textDark, F_BOLD)
    UI.actBtn1.Visible = false
    UI.actBtn2 = mkButton(UI.contextActions, "", 15, UDim2.new(0, 237, 0, 0), UDim2.new(0, 225, 0, 44), C.navy, C.textLight, F_BOLD)
    UI.actBtn2.Visible = false
    UI.actBtn3 = mkButton(UI.contextActions, "", 15, UDim2.new(0, 474, 0, 0), UDim2.new(0, 226, 0, 44), C.navy, C.textLight, F_BOLD)
    UI.actBtn3.Visible = false
    UI.queuedBtn = mkButton(UI.contextActions, "", 15, UDim2.new(0, 0, 0, 0), UDim2.new(0, 480, 0, 44), C.good, C.textLight, F_BOLD)
    UI.queuedBtn.Visible = false

    UI.trainButtons = {}
    UI.trainChipLabels = {}
    for i, kind in ipairs({ "settler", "scout", "warrior" }) do
        local b = mkButton(UI.contextActions, "", 15, UDim2.new(0, (i - 1) * 237, 0, 0), UDim2.new(0, 224, 0, 44), C.navy, C.textLight, F_BOLD)
        b.Visible = false
        UI.trainButtons[kind] = b
        -- Logo-chip cost overlays inside the button (icon + amount).
        local chips = {}
        local cx = 104
        for _, resKey in ipairs({ "Food", "Production" }) do
            makeResIcon(b, resKey, cx, 12, 20)
            chips[resKey] = mkLabel(b, "", 15, C.textDark, UDim2.new(0, cx + 22, 0, 12), UDim2.new(0, 34, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
            cx += 58
        end
        UI.trainChipLabels[kind] = chips
    end

    -- (No AP / end-turn controls: units act instantly, then rest briefly.)

    UI.feedbackLabel = new("TextLabel", {
        Name = "Feedback",
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, -176),
        Size = UDim2.new(0, 900, 0, 28),
        Text = "",
        Font = F_BOLD,
        TextSize = 17,
        TextColor3 = C.gold,
        TextStrokeColor3 = C.navyDark,
        TextStrokeTransparency = 0,
        TextWrapped = true,
        Visible = false,
    }, UI.hudRoot)

    -- Reveal toast
    UI.revealToast = new("Frame", {
        Name = "RevealToast",
        BackgroundColor3 = C.paper,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 78),
        Size = UDim2.new(0, 560, 0, 154),
        Visible = false,
        ZIndex = 40,
        ClipsDescendants = true,
    }, canvas)
    corner(UI.revealToast, 14)
    stroke(UI.revealToast, C.gold, 2.5, 0)
    UI.revealHeader = new("Frame", {
        BackgroundColor3 = C.navy,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 0),
        Size = UDim2.new(1, 0, 0, 30),
    }, UI.revealToast)
    new("Frame", { BackgroundColor3 = C.gold, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 2) }, UI.revealHeader)
    mkLabel(UI.revealHeader, "MIRROR OF PROPHECY  ·  CHARACTER REVEALED", 14, C.textLight, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, -2), Enum.TextXAlignment.Center, F_BOLD)
    UI.revealName = mkLabel(UI.revealToast, "", 28, C.textDark, UDim2.new(0, 14, 0, 34), UDim2.new(1, -28, 0, 34), Enum.TextXAlignment.Center, F_TITLE)
    UI.revealRarity = mkLabel(UI.revealToast, "", 15, C.textMuted, UDim2.new(0, 14, 0, 70), UDim2.new(1, -28, 0, 20), Enum.TextXAlignment.Center, F_BOLD)
    UI.revealPassive = mkLabel(UI.revealToast, "", 15, C.textDark, UDim2.new(0, 14, 0, 92), UDim2.new(1, -28, 0, 22), Enum.TextXAlignment.Center, F_BODY, true)
    UI.revealUlt = mkLabel(UI.revealToast, "", 15, C.goldDeep, UDim2.new(0, 14, 0, 116), UDim2.new(1, -28, 0, 32), Enum.TextXAlignment.Center, F_BOLD, true)

    UI.ultimateBanner = new("TextLabel", {
        Name = "UltimateBanner",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.35, 0),
        Size = UDim2.new(0, 900, 0, 64),
        BackgroundTransparency = 1,
        Text = "",
        Font = F_BLACK,
        TextSize = 36,
        TextColor3 = C.gold,
        TextStrokeColor3 = Color3.fromRGB(20, 16, 8),
        TextStrokeTransparency = 0,
        Visible = false,
        ZIndex = 41,
    }, canvas)

    -- ============ MODALS ============
    UI.modalLayer = new("Frame", {
        Name = "ModalLayer",
        BackgroundColor3 = Color3.fromRGB(10, 14, 20),
        BackgroundTransparency = 0.45,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0),
        Visible = false,
        Active = true,
        ZIndex = 30,
    }, canvas)

    local function modalPanel(name, w, h)
        local p = makePanel(UI.modalLayer, name, UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, w, 0, h), Vector2.new(0.5, 0.5))
        p.Active = true
        p.Visible = false
        return p
    end

    -- ============ BUILD PANEL ============
    UI.buildPanel = modalPanel("BuildPanel", 840, 620)
    UI.buildHeader = makeHeader(UI.buildPanel, "BUILD", 54)
    UI.buildHeaderRight = mkLabel(UI.buildHeader, "TILE", 16, C.textLightMuted, UDim2.new(0, 520, 0, 0), UDim2.new(0, 184, 0, 52), Enum.TextXAlignment.Right, F_BOLD)
    UI.buildClose = addCloseButton(UI.buildPanel, 54, function() UI.buildPanel.Visible = false; end)
    UI.buildSubLabel = mkLabel(UI.buildPanel, "", 16, C.textMuted, UDim2.new(0, 24, 0, 64), UDim2.new(0, 792, 0, 28), Enum.TextXAlignment.Left, F_BODY)

    UI.buildRowsFrame = new("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 24, 0, 96),
        Size = UDim2.new(0, 792, 0, 458),
    }, UI.buildPanel)
    new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, UI.buildRowsFrame)

    UI.BUILD_ROW_ORDER = { "Farm", "Workshop", "Market", "Barracks", "Library", "Storehouse", "Watchtower" }
    UI.buildRows = {}
    for i, btype in ipairs(UI.BUILD_ROW_ORDER) do
        local row = new("Frame", {
            BackgroundColor3 = C.paperDark,
            BorderSizePixel = 0,
            LayoutOrder = i,
            Size = UDim2.new(1, 0, 0, 60),
        }, UI.buildRowsFrame)
        corner(row, 14)
        local iconBadge = new("Frame", { BackgroundColor3 = C.paper, BorderSizePixel = 0, Position = UDim2.new(0, 12, 0, 10), Size = UDim2.new(0, 40, 0, 40) }, row)
        corner(iconBadge, 20)
        stroke(iconBadge, C.goldDark, 1.5, 0.3)
        local bIconMap = { Farm = "Food", Workshop = "Production", Market = "Gold", Barracks = "Army", Library = "Research", Storehouse = "Production", Watchtower = "Energy" }
        local bIcon = bIconMap[btype] or "Gold"
        makeResIcon(iconBadge, bIcon, 5, 5, 30)
        local nameL = mkLabel(row, "", 19, C.textDark, UDim2.new(0, 62, 0, 6), UDim2.new(0, 300, 0, 24), Enum.TextXAlignment.Left, F_BOLD)
        local descL = mkLabel(row, "", 15, C.textMuted, UDim2.new(0, 62, 0, 31), UDim2.new(0, 300, 0, 24), Enum.TextXAlignment.Left, F_BODY)
        local outputChips = new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 372, 0, 7), Size = UDim2.new(0, 292, 0, 22) }, row)
        new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center }, outputChips)
        local costChips = new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 372, 0, 33), Size = UDim2.new(0, 200, 0, 22) }, row)
        new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center }, costChips)
        local timeL = mkLabel(row, "", 15, C.textMuted, UDim2.new(0, 578, 0, 36), UDim2.new(0, 90, 0, 20), Enum.TextXAlignment.Right, F_BODY)
        local btn = mkButton(row, "BUILD", 16, UDim2.new(0, 676, 0, 9), UDim2.new(0, 104, 0, 42), C.gold, C.textDark, F_BOLD)
        stroke(btn, C.goldDeep, 1.2, 0.3)
        UI.buildRows[i] = { row = row, name = nameL, desc = descL, cost = costChips, outputChips = outputChips, time = timeL, btn = btn, type = btype }
        btn.MouseButton1Click:Connect(function()
            if Hooks.requestBuild then
                Hooks.requestBuild(btype)
            end
        end)
    end
    UI.buildHintLabel = mkLabel(UI.buildPanel, "One build job per settlement at a time. Costs rise 1.4x for each copy of the same building you already own.", 15, C.textMuted, UDim2.new(0, 24, 0, 566), UDim2.new(0, 792, 0, 36), Enum.TextXAlignment.Center, F_BODY, true)

    -- ============ WORLD PANEL ============
    UI.worldPanel = modalPanel("WorldPanel", 800, 600)
    UI.worldHeader = makeHeader(UI.worldPanel, "WORLD", 54)
    UI.worldClose = addCloseButton(UI.worldPanel, 54, function() UI.worldPanel.Visible = false; end)
    mkLabel(UI.worldPanel, "Your kingdom at a glance. Income keeps flowing while you are away (up to 8 hours).", 15, C.textMuted, UDim2.new(0, 24, 0, 64), UDim2.new(0, 752, 0, 22), Enum.TextXAlignment.Left, F_BODY)

    mkLabel(UI.worldPanel, "YOUR KINGDOM", 15, C.goldDeep, UDim2.new(0, 24, 0, 98), UDim2.new(0, 400, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
    UI.worldKingdomLabel = mkLabel(UI.worldPanel, "", 17, C.textDark, UDim2.new(0, 24, 0, 122), UDim2.new(0, 752, 0, 64), Enum.TextXAlignment.Left, F_BODY, true)
    UI.worldKingdomLabel.TextYAlignment = Enum.TextYAlignment.Top

    mkLabel(UI.worldPanel, "SHIELD", 15, C.goldDeep, UDim2.new(0, 24, 0, 200), UDim2.new(0, 400, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
    UI.worldShieldLabel = mkLabel(UI.worldPanel, "", 17, C.textDark, UDim2.new(0, 24, 0, 224), UDim2.new(0, 752, 0, 44), Enum.TextXAlignment.Left, F_BODY, true)
    UI.worldShieldLabel.TextYAlignment = Enum.TextYAlignment.Top

    mkLabel(UI.worldPanel, "INCOME PER MINUTE", 15, C.goldDeep, UDim2.new(0, 24, 0, 282), UDim2.new(0, 400, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
    UI.worldIncomeLabel = mkLabel(UI.worldPanel, "", 17, C.textDark, UDim2.new(0, 24, 0, 306), UDim2.new(0, 752, 0, 66), Enum.TextXAlignment.Left, F_BODY, true)
    UI.worldIncomeLabel.TextYAlignment = Enum.TextYAlignment.Top

    mkLabel(UI.worldPanel, "BUILDING NOW", 15, C.goldDeep, UDim2.new(0, 24, 0, 386), UDim2.new(0, 400, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
    UI.worldTimersLabel = mkLabel(UI.worldPanel, "", 16, C.textDark, UDim2.new(0, 24, 0, 410), UDim2.new(0, 752, 0, 44), Enum.TextXAlignment.Left, F_BODY, true)
    UI.worldTimersLabel.TextYAlignment = Enum.TextYAlignment.Top

    mkLabel(UI.worldPanel, "OTHER KINGDOMS", 15, C.goldDeep, UDim2.new(0, 24, 0, 468), UDim2.new(0, 400, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
    UI.worldRivalsLabel = mkLabel(UI.worldPanel, "", 15, C.textDark, UDim2.new(0, 24, 0, 492), UDim2.new(0, 752, 0, 60), Enum.TextXAlignment.Left, F_BODY, true)
    UI.worldRivalsLabel.TextYAlignment = Enum.TextYAlignment.Top

    UI.leaveWorldBtn = mkButton(UI.worldPanel, "LEAVE WORLD · SAVE & SHIELD", 15, UDim2.new(0, 24, 0, 554), UDim2.new(0, 320, 0, 36), C.navy, C.textLight, F_BOLD)
    stroke(UI.leaveWorldBtn, C.gold, 1.2, 0.35)
    UI.worldHint = mkLabel(UI.worldPanel, "Leaving saves your kingdom and shields it for 24 hours.", 13, C.textMuted, UDim2.new(0, 360, 0, 554), UDim2.new(0, 416, 0, 36), Enum.TextXAlignment.Right, F_BODY, true)

    -- ============ EMPIRE PANEL ============
    UI.empirePanel = modalPanel("EmpirePanel", 900, 620)
    UI.empireHeader = makeHeader(UI.empirePanel, "YOUR EMPIRE", 54)
    UI.empireClose = addCloseButton(UI.empirePanel, 54, function() UI.empirePanel.Visible = false; end)

    UI.empireLeft = new("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 24, 0, 72),
        Size = UDim2.new(0, 300, 0, 500),
    }, UI.empirePanel)
    mkLabel(UI.empireLeft, "RESOURCES", 15, C.goldDeep, UDim2.new(0, 0, 0, 0), UDim2.new(0, 300, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
    UI.empireFood = mkLabel(UI.empireLeft, "Food 0", 17, C.textDark, UDim2.new(0, 0, 0, 28), UDim2.new(0, 300, 0, 24), Enum.TextXAlignment.Left, F_BOLD)
    UI.empireProd = mkLabel(UI.empireLeft, "Production 0", 17, C.textDark, UDim2.new(0, 0, 0, 56), UDim2.new(0, 300, 0, 24), Enum.TextXAlignment.Left, F_BOLD)
    UI.empireGold = mkLabel(UI.empireLeft, "Gold 0", 17, C.textDark, UDim2.new(0, 0, 0, 84), UDim2.new(0, 300, 0, 24), Enum.TextXAlignment.Left, F_BOLD)
    UI.empireResearch = mkLabel(UI.empireLeft, "Research 0", 17, C.textDark, UDim2.new(0, 0, 0, 112), UDim2.new(0, 300, 0, 24), Enum.TextXAlignment.Left, F_BOLD)
    UI.empireStorage = mkLabel(UI.empireLeft, "", 14, C.textMuted, UDim2.new(0, 0, 0, 140), UDim2.new(0, 300, 0, 20), Enum.TextXAlignment.Left, F_BODY)

    new("Frame", { BackgroundColor3 = C.paperDarker, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 176), Size = UDim2.new(1, 0, 0, 1) }, UI.empireLeft)
    mkLabel(UI.empireLeft, "MINT GOLD INTO COINS", 15, C.goldDeep, UDim2.new(0, 0, 0, 190), UDim2.new(0, 300, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
    UI.empireMintBtn = mkButton(UI.empireLeft, "MINT 10 GOLD -> 5 COINS", 14, UDim2.new(0, 0, 0, 216), UDim2.new(0, 300, 0, 40), C.gold, C.textDark, F_BOLD)
    stroke(UI.empireMintBtn, C.goldDark, 1.2, 0.3)
    UI.empireMintLabel = mkLabel(UI.empireLeft, "Coins recruit leaders in the lobby.", 13, C.textMuted, UDim2.new(0, 0, 0, 262), UDim2.new(0, 300, 0, 20), Enum.TextXAlignment.Left, F_BODY)

    new("Frame", { BackgroundColor3 = C.paperDarker, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 300), Size = UDim2.new(1, 0, 0, 1) }, UI.empireLeft)
    mkLabel(UI.empireLeft, "PRESTIGE", 15, C.goldDeep, UDim2.new(0, 0, 0, 314), UDim2.new(0, 300, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
    UI.empireLegacyBtn = mkButton(UI.empireLeft, "PRESTIGE", 14, UDim2.new(0, 0, 0, 340), UDim2.new(0, 300, 0, 40), C.navy, C.textLight, F_BOLD)
    stroke(UI.empireLegacyBtn, C.gold, 1.2, 0.4)
    UI.empirePrestigeHint = mkLabel(UI.empireLeft, "", 13, C.textMuted, UDim2.new(0, 0, 0, 386), UDim2.new(0, 300, 0, 44), Enum.TextXAlignment.Left, F_BODY, true)
    UI.empirePrestigeHint.TextYAlignment = Enum.TextYAlignment.Top

    new("Frame", { BackgroundColor3 = C.paperDarker, BorderSizePixel = 0, Position = UDim2.new(0, 348, 0, 72), Size = UDim2.new(0, 1, 0, 500) }, UI.empirePanel)

    mkLabel(UI.empirePanel, "HEROES", 15, C.goldDeep, UDim2.new(0, 374, 0, 72), UDim2.new(0, 300, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
    UI.empireEnergyTop = mkLabel(UI.empirePanel, "ENERGY 0/100", 16, C.goldDeep, UDim2.new(0, 374, 0, 96), UDim2.new(0, 494, 0, 22), Enum.TextXAlignment.Left, F_BOLD)
    UI.empireEnergyBg = new("Frame", {
        BackgroundColor3 = C.paperDarker,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 374, 0, 122),
        Size = UDim2.new(0, 494, 0, 12),
    }, UI.empirePanel)
    corner(UI.empireEnergyBg, 6)
    UI.empireEnergyFill = new("Frame", {
        BackgroundColor3 = C.energy,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 0, 1, 0),
    }, UI.empireEnergyBg)
    corner(UI.empireEnergyFill, 6)

    UI.empireCards = {}
    for i, slot in ipairs({ "starter", "mid", "endgame" }) do
        local y = 148 + (i - 1) * 140
        local card = new("Frame", {
            BackgroundColor3 = C.paperDark,
            BorderSizePixel = 0,
            Position = UDim2.new(0, 374, 0, y),
            Size = UDim2.new(0, 494, 0, 128),
            ClipsDescendants = true,
        }, UI.empirePanel)
        corner(card, 10)
        stroke(card, C.goldDark, 1.2, 0.45)
        local nameL = mkLabel(card, "Empty Slot", 19, C.textDark, UDim2.new(0, 16, 0, 10), UDim2.new(0, 320, 0, 26), Enum.TextXAlignment.Left, F_BOLD)
        local rarityL = mkLabel(card, "", 12, C.textMuted, UDim2.new(0, 16, 0, 38), UDim2.new(0, 320, 0, 16), Enum.TextXAlignment.Left, F_BOLD)
        local passiveL = mkLabel(card, "", 13, C.textMuted, UDim2.new(0, 16, 0, 58), UDim2.new(0, 320, 0, 32), Enum.TextXAlignment.Left, F_BODY, true)
        passiveL.TextYAlignment = Enum.TextYAlignment.Top
        local ultL = mkLabel(card, "", 13, C.goldDeep, UDim2.new(0, 16, 0, 92), UDim2.new(0, 320, 0, 32), Enum.TextXAlignment.Left, F_BODY, true)
        ultL.TextYAlignment = Enum.TextYAlignment.Top
        local cast = mkButton(card, "", 13, UDim2.new(0, 348, 0, 22), UDim2.new(0, 130, 0, 48), C.gold, C.textDark, F_BOLD)
        stroke(cast, C.goldDark, 1.2, 0.3)
        cast.Visible = false
        local costL = mkLabel(card, "", 12, C.textMuted, UDim2.new(0, 348, 0, 74), UDim2.new(0, 130, 0, 18), Enum.TextXAlignment.Center, F_BOLD)
        UI.empireCards[i] = { slot = slot, card = card, name = nameL, rarity = rarityL, passive = passiveL, ult = ultL, cast = cast, cost = costL }
    end

    -- ============ UPGRADE TREE ============
    UI.techPanel = modalPanel("TechPanel", 1160, 680)
    UI.techPanel.BackgroundColor3 = Color3.fromRGB(16, 28, 40)
    UI.techHeader = makeHeader(UI.techPanel, "UPGRADES", 54)
    UI.techCountLabel = mkLabel(UI.techHeader, "0 RP", 18, C.textLight, UDim2.new(0, 520, 0, 0), UDim2.new(0, 320, 0, 52), Enum.TextXAlignment.Right, F_BOLD)
    UI.techClose = addCloseButton(UI.techPanel, 54, function() UI.techPanel.Visible = false; if Hooks.refreshModal then Hooks.refreshModal() end end)
    mkLabel(UI.techPanel, "Passive income and Libraries earn Research Points every minute. Click any node to inspect it, then buy it.", 16, C.textLightMuted, UDim2.new(0, 24, 0, 58), UDim2.new(0, 888, 0, 24), Enum.TextXAlignment.Left, F_BODY)
    mkLabel(UI.techPanel, "Scroll sideways →", 15, C.goldDeep, UDim2.new(0, 920, 0, 58), UDim2.new(0, 216, 0, 24), Enum.TextXAlignment.Right, F_BOLD)

    local techTree = { selected = nil, buyReady = false, nodes = {}, links = {}, lanes = {} }
    do
        local BRANCHES = { "food", "gold", "army" }
        local CHAINS = {
            food = { "agriculture", "irrigation", "harvest" },
            gold = { "trade", "minting", "bazaar" },
            army = { "military", "fortification", "logistics" },
        }
        local UI = {
            food = { title = "Farm", sub = "FOOD", iconKey = "Food", accent = Color3.fromRGB(130, 198, 118), accentDark = Color3.fromRGB(60, 106, 44) },
            gold = { title = "Market", sub = "GOLD", iconKey = "Gold", accent = C.gold, accentDark = C.goldDark },
            army = { title = "Barracks", sub = "ARMY", iconKey = "Army", accent = Color3.fromRGB(232, 116, 102), accentDark = Color3.fromRGB(150, 52, 44) },
        }
        local MUTED_ON_DARK = Color3.fromRGB(154, 168, 180)
        local LINK_OFF = Color3.fromRGB(72, 92, 110)
        local NODE_W, NODE_H, NODE_X0, NODE_GAP = 320, 124, 196, 56
        local LANE_Y0, LANE_GAP = 12, 12
        local CANVAS_W = NODE_X0 + 3 * NODE_W + 2 * NODE_GAP + 24
        local CANVAS_H = LANE_Y0 * 2 + 3 * NODE_H + 2 * LANE_GAP + 12

        techScroll = new("ScrollingFrame", {
            Name = "UpgradeTree",
            BackgroundColor3 = C.navyDark,
            BorderSizePixel = 0,
            Position = UDim2.new(0, 24, 0, 90),
            Size = UDim2.new(0, 1112, 0, 424),
            CanvasSize = UDim2.new(0, CANVAS_W, 0, CANVAS_H),
            ScrollingDirection = Enum.ScrollingDirection.X,
            ScrollBarThickness = 10,
            ScrollBarImageColor3 = C.gold,
            ScrollBarImageTransparency = 0.1,
            AutomaticCanvasSize = Enum.AutomaticSize.None,
            ClipsDescendants = true,
            Active = true,
        }, UI.techPanel)
        corner(techScroll, 14)
        stroke(techScroll, C.gold, 1.6, 0.5)

        local treeCanvas = new("Frame", {
            Name = "TreeCanvas",
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 0, 0, 0),
            Size = UDim2.new(0, CANVAS_W, 0, CANVAS_H),
        }, techScroll)

        for li, branch in ipairs(BRANCHES) do
            local ui = UI[branch]
            local laneY = LANE_Y0 + (li - 1) * (NODE_H + LANE_GAP)

            local lane = new("Frame", {
                Name = "Lane_" .. branch,
                BackgroundColor3 = Color3.fromRGB(28, 46, 64),
                BorderSizePixel = 0,
                Position = UDim2.new(0, 14, 0, laneY),
                Size = UDim2.new(0, 166, 0, NODE_H),
            }, treeCanvas)
            corner(lane, 12)
            stroke(lane, ui.accent, 2, 0.15)
            new("Frame", { BackgroundColor3 = ui.accent, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(0, 6, 1, 0) }, lane)
            local icon = new("Frame", { BackgroundColor3 = Color3.fromRGB(10, 20, 32), BorderSizePixel = 0, Position = UDim2.new(0, 15, 0, 12), Size = UDim2.new(0, 40, 0, 40) }, lane)
            corner(icon, 10)
            stroke(icon, ui.accent, 1.5, 0.25)
            new("ImageLabel", {
                BackgroundTransparency = 1,
                Image = RES_ICON_IDS[ui.iconKey] or "",
                Position = UDim2.new(0, 3, 0, 3),
                Size = UDim2.new(0, 34, 0, 34),
                ScaleType = Enum.ScaleType.Fit,
            }, icon)
            mkLabel(lane, ui.title, 22, C.textLight, UDim2.new(0, 60, 0, 12), UDim2.new(0, 102, 0, 28), Enum.TextXAlignment.Left, F_BOLD)
            mkLabel(lane, ui.sub, 14, ui.accent, UDim2.new(0, 60, 0, 38), UDim2.new(0, 102, 0, 18), Enum.TextXAlignment.Left, F_BOLD)
            local lvl = mkLabel(lane, "Level 0/3", 16, C.textLight, UDim2.new(0, 18, 0, 64), UDim2.new(0, 140, 0, 22), Enum.TextXAlignment.Left, F_BOLD)
            local sum = mkLabel(lane, "", 14, MUTED_ON_DARK, UDim2.new(0, 18, 0, 88), UDim2.new(0, 142, 0, 20), Enum.TextXAlignment.Left, F_BODY)
            techTree.lanes[branch] = { lane = lane, level = lvl, summary = sum, ui = ui }

            for tier, techId in ipairs(CHAINS[branch]) do
                local nodeX = NODE_X0 + (tier - 1) * (NODE_W + NODE_GAP)

                if tier < #CHAINS[branch] then
                    local linkBar = new("Frame", {
                        BackgroundColor3 = LINK_OFF,
                        BorderSizePixel = 0,
                        Position = UDim2.new(0, nodeX + NODE_W + 8, 0, laneY + NODE_H / 2 - 3),
                        Size = UDim2.new(0, NODE_GAP - 24, 0, 6),
                        ZIndex = 1,
                    }, treeCanvas)
                    corner(linkBar, 3)
                    local linkTip = new("Frame", {
                        BackgroundColor3 = LINK_OFF,
                        BorderSizePixel = 0,
                        Rotation = 45,
                        Position = UDim2.new(0, nodeX + NODE_W + NODE_GAP - 22, 0, laneY + NODE_H / 2 - 8),
                        Size = UDim2.new(0, 16, 0, 16),
                        ZIndex = 1,
                    }, treeCanvas)
                    corner(linkTip, 4)
                    techTree.links[branch] = techTree.links[branch] or {}
                    techTree.links[branch][tier] = { bar = linkBar, tip = linkTip }
                end

                local node = new("TextButton", {
                    Name = "Node_" .. techId,
                    Text = "",
                    AutoButtonColor = false,
                    BackgroundColor3 = C.navyDark,
                    BorderSizePixel = 0,
                    Position = UDim2.new(0, nodeX, 0, laneY),
                    Size = UDim2.new(0, NODE_W, 0, NODE_H),
                    ZIndex = 2,
                }, treeCanvas)
                corner(node, 12)
                local nodeStroke = stroke(node, ui.accent, 1.5, 0.55)
                local topBar = new("Frame", { BackgroundColor3 = ui.accent, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 0, 5), ZIndex = 3 }, node)
                local tierL = mkLabel(node, "TIER " .. tostring(tier), 14, ui.accent, UDim2.new(0, 16, 0, 11), UDim2.new(0, 120, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
                local stateL = mkLabel(node, "", 14, C.textLightMuted, UDim2.new(0, 136, 0, 11), UDim2.new(0, 168, 0, 20), Enum.TextXAlignment.Right, F_BOLD)
                local costIcon = makeResIcon(node, "Research", 238, 10, 22)
                costIcon.ZIndex = 3
                local nameL = mkLabel(node, "", 21, C.textLight, UDim2.new(0, 16, 0, 31), UDim2.new(0, 288, 0, 27), Enum.TextXAlignment.Left, F_BOLD)
                local descL = mkLabel(node, "", 15, C.textLightMuted, UDim2.new(0, 16, 0, 59), UDim2.new(0, 288, 0, 38), Enum.TextXAlignment.Left, F_BODY, true)
                descL.TextYAlignment = Enum.TextYAlignment.Top
                local footL = mkLabel(node, "", 13, MUTED_ON_DARK, UDim2.new(0, 16, 0, 98), UDim2.new(0, 288, 0, 20), Enum.TextXAlignment.Left, F_BODY)
                for _, lbl in ipairs({ tierL, stateL, nameL, descL, footL }) do lbl.ZIndex = 3 end

                node.MouseButton1Click:Connect(function()
                    techTree.selected = techId
                    if Hooks.refreshTechSelection then Hooks.refreshTechSelection() end
                end)

                techTree.nodes[techId] = {
                    id = techId, branch = branch, tier = tier,
                    node = node, stroke = nodeStroke, topBar = topBar,
                    tierL = tierL, stateL = stateL, costIcon = costIcon, nameL = nameL, descL = descL, footL = footL,
                }
            end
        end
    end

    UI.techDetail = new("Frame", {
        Name = "NodeDetail",
        BackgroundColor3 = Color3.fromRGB(28, 46, 64),
        BorderSizePixel = 0,
        Position = UDim2.new(0, 24, 0, 526),
        Size = UDim2.new(0, 1112, 0, 110),
    }, UI.techPanel)
    corner(UI.techDetail, 14)
    UI.techDetailStroke = stroke(UI.techDetail, C.gold, 2, 0.25)
    new("Frame", { BackgroundColor3 = C.gold, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(0, 6, 1, 0) }, UI.techDetail)
    UI.techDetailKicker = mkLabel(UI.techDetail, "SELECT AN UPGRADE", 14, C.goldDeep, UDim2.new(0, 22, 0, 8), UDim2.new(0, 660, 0, 18), Enum.TextXAlignment.Left, F_BOLD)
    UI.techDetailName = mkLabel(UI.techDetail, "", 24, C.textLight, UDim2.new(0, 22, 0, 25), UDim2.new(0, 668, 0, 29), Enum.TextXAlignment.Left, F_BOLD)
    UI.techDetailDesc = mkLabel(UI.techDetail, "", 16, C.textLight, UDim2.new(0, 22, 0, 56), UDim2.new(0, 676, 0, 48), Enum.TextXAlignment.Left, F_BODY, true)
    UI.techDetailDesc.TextYAlignment = Enum.TextYAlignment.Top
    UI.techDetailCostIcon = makeResIcon(UI.techDetail, "Research", 714, 9, 22)
    UI.techDetailCost = mkLabel(UI.techDetail, "", 15, C.textLight, UDim2.new(0, 740, 0, 12), UDim2.new(0, 352, 0, 21), Enum.TextXAlignment.Left, F_BOLD)
    UI.techDetailBtn = mkButton(UI.techDetail, "SELECT A NODE", 17, UDim2.new(0, 714, 0, 40), UDim2.new(0, 378, 0, 50), C.navyDark, C.textLight, F_BOLD)
    UI.techDetailBtn.Active = false
    UI.techDetailBtn.AutoButtonColor = false
    UI.techDetailBtn.MouseButton1Click:Connect(function()
        if Hooks.researchEvent and techTree.buyReady and techTree.selected then
            Hooks.researchEvent:FireServer(techTree.selected)
        end
    end)

    UI.techRateLabel = mkLabel(UI.techPanel, "", 15, C.goldDeep, UDim2.new(0, 24, 0, 646), UDim2.new(0, 1112, 0, 22), Enum.TextXAlignment.Center, F_BOLD)

    -- ============ MIRROR OF PROPHECY PANEL ============
    UI.prophecyPanel = modalPanel("ProphecyPanel", 860, 620)
    UI.mirrorHeader = makeHeader(UI.prophecyPanel, "MIRROR", 54)
    UI.tokenLabel = mkLabel(UI.mirrorHeader, "0 TOKENS", 19, C.textLight, UDim2.new(0, 500, 0, 0), UDim2.new(0, 238, 0, 52), Enum.TextXAlignment.Right, F_BOLD)
    UI.tokenIcon = new("ImageLabel", {
        BackgroundTransparency = 1,
        Image = RES_ICON_IDS.Token,
        Position = UDim2.new(0, 744, 0, 13),
        Size = UDim2.new(0, 28, 0, 28),
        ScaleType = Enum.ScaleType.Fit,
    }, UI.mirrorHeader)
    UI.mirrorClose = addCloseButton(UI.prophecyPanel, 54, function() UI.prophecyPanel.Visible = false; end)
    mkLabel(UI.prophecyPanel, "Spend Prophecy Tokens from chests to recruit a hero.", 15, C.textMuted, UDim2.new(0, 24, 0, 64), UDim2.new(0, 812, 0, 22), Enum.TextXAlignment.Left, F_BODY)

    local function mirrorPullCard(x, title, costText, oddsText, stripe)
        local f = new("Frame", {
            BackgroundColor3 = C.paperDark,
            BorderSizePixel = 0,
            Position = UDim2.new(0, x, 0, 96),
            Size = UDim2.new(0, 396, 0, 176),
            ClipsDescendants = true,
        }, UI.prophecyPanel)
        corner(f, 10)
        new("Frame", { BackgroundColor3 = stripe, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 0, 6) }, f)
        mkLabel(f, title, 20, C.textDark, UDim2.new(0, 18, 0, 16), UDim2.new(0, 360, 0, 28), Enum.TextXAlignment.Left, F_BOLD)
        mkLabel(f, costText, 15, C.goldDeep, UDim2.new(0, 18, 0, 46), UDim2.new(0, 360, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
        mkLabel(f, oddsText, 14, stripe, UDim2.new(0, 18, 0, 68), UDim2.new(0, 360, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
        return f
    end

    UI.midCard = mirrorPullCard(24, "MID HERO", "20 TOKENS", "Rare 70% · Epic 30%", RARITY_DARK.Rare)
    UI.midBtn = mkButton(UI.midCard, "PULL · 20", 18, UDim2.new(0, 18, 0, 108), UDim2.new(0, 360, 0, 48), C.gold, C.textDark, F_BOLD)
    stroke(UI.midBtn, C.goldDark, 1.2, 0.3)
    UI.endgameCard = mirrorPullCard(440, "ENDGAME HERO", "40 TOKENS", "Epic 60% · Mythic 40%", RARITY_DARK.Mythic)
    UI.endgameBtn = mkButton(UI.endgameCard, "PULL · 40", 18, UDim2.new(0, 18, 0, 108), UDim2.new(0, 360, 0, 48), C.gold, C.textDark, F_BOLD)
    stroke(UI.endgameBtn, C.goldDark, 1.2, 0.3)

    mkLabel(UI.prophecyPanel, "YOUR HEROES", 16, C.goldDeep, UDim2.new(0, 24, 0, 298), UDim2.new(0, 400, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
    UI.mirrorCharsLabel = mkLabel(UI.prophecyPanel, "", 15, C.textDark, UDim2.new(0, 24, 0, 324), UDim2.new(0, 812, 0, 150), Enum.TextXAlignment.Left, F_BODY, true)
    UI.mirrorCharsLabel.TextYAlignment = Enum.TextYAlignment.Top
    UI.prophecyNotice = mkLabel(UI.prophecyPanel, "", 16, C.tokenDark, UDim2.new(0, 24, 0, 482), UDim2.new(0, 812, 0, 26), Enum.TextXAlignment.Center, F_BOLD, true)
    mkLabel(UI.prophecyPanel, "Duplicates refund half your tokens + 10 Energy. Each pool reopens 24h after a pull.", 14, C.textMuted, UDim2.new(0, 24, 0, 560), UDim2.new(0, 812, 0, 24), Enum.TextXAlignment.Center, F_BODY)

    -- ============ HELP PANEL ============
    UI.helpPanel = modalPanel("HelpPanel", 920, 620)
    makeHeader(UI.helpPanel, "HOW TO PLAY", 54)
    UI.helpClose = addCloseButton(UI.helpPanel, 54, function() UI.helpPanel.Visible = false; end)

    local function helpBlock(x, y, w, title, body, bodyH)
        mkLabel(UI.helpPanel, title, 16, C.goldDeep, UDim2.new(0, x, 0, y), UDim2.new(0, w, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
        local b = mkLabel(UI.helpPanel, body, 14, C.textDark, UDim2.new(0, x, 0, y + 22), UDim2.new(0, w, 0, bodyH), Enum.TextXAlignment.Left, F_BODY, true)
        b.TextYAlignment = Enum.TextYAlignment.Top
    end

    HLX, HLW = 28, 408
    HRX, HRW = 470, 422
    helpBlock(HLX, 68, HLW, "BUILD & GROW",
        "Tap any owned tile to build a Farm, Workshop, Market, Barracks, Library, Storehouse or Watchtower. One build at a time per settlement. Upgrade buildings to L3; matching tile colors give +25% output.", 86)
    helpBlock(HLX, 178, HLW, "INCOME",
        "Buildings make Food, Production, Gold and Research every minute, even offline (up to 8 hours). Watch the +1 popups over your buildings. Storage caps each resource - build Storehouses to raise it.", 76)
    helpBlock(HLX, 276, HLW, "TRAIN & EXPAND",
        "Tap your Town Hall to train Settlers, Scouts and Warriors. Town Hall levels raise your unit cap (10/30/50) and training queue (4/6/8). A Barracks is optional - it just makes training 15% faster per level. Settlements claim a new tile every 5 minutes (or instantly with EXPAND NOW for Gold).", 86)
    helpBlock(HLX, 386, HLW, "UNITS & REST",
        "Tap a unit, then a highlighted tile to move it instantly. After moving, attacking or settling it rests 6 seconds. A move covers Settler 1, Warrior 2, Scout 3 hexes.", 76)

    helpBlock(HRX, 68, HRW, "UPGRADES",
        "You earn Research Points every minute from passive income and Libraries. Open UPGRADES to see the upgrade tree: pick a node to read its description, then buy tiers from left to right. Each upgrade applies instantly to every building of that type.", 86)
    helpBlock(HRX, 178, HRW, "ENERGY & HEROES",
        "Moving and attacking build Energy (max 100). Open EMPIRE to see your heroes and cast their ultimates for 40, 70 or 100 Energy.", 60)
    helpBlock(HRX, 262, HRW, "SHIELDS & LOOT",
        "New and logged-out kingdoms are shielded for 24 hours. Attacking breaks your shield. Move any unit onto a chest to earn Prophecy Tokens plus 20 of your lowest resource (Food, Production or Gold) to spend at the Mirror.", 86)
    helpBlock(HRX, 372, HRW, "COINS & CONTROLS",
        "Mint Gold into Coins in EMPIRE (10 Gold -> 5 Coins) to recruit leaders in the lobby. Click tiles, buildings and units to select them. HIDE collapses the HUD.", 86)

    UI.helpGotIt = mkButton(UI.helpPanel, "GOT IT", 19, UDim2.new(0, 350, 0, 552), UDim2.new(0, 220, 0, 44), C.gold, C.textDark, F_BOLD)
    stroke(UI.helpGotIt, C.goldDark, 1.5, 0.2)

    -- ============ COACH MARKS ============
    UI.coachFrame = modalPanel("CoachFrame", 760, 330)
    UI.coachHeader = makeHeader(UI.coachFrame, "QUICK START", 42)
    UI.coachStepLabel = mkLabel(UI.coachHeader, "STEP 1 OF 3", 15, C.textLight, UDim2.new(0, 550, 0, 0), UDim2.new(0, 180, 0, 40), Enum.TextXAlignment.Right, F_BOLD)
    UI.coachTitle = mkLabel(UI.coachFrame, "", 22, C.textDark, UDim2.new(0, 24, 0, 54), UDim2.new(0, 712, 0, 30), Enum.TextXAlignment.Left, F_BOLD)
    UI.coachArt = new("Frame", {
        BackgroundColor3 = C.paperDark,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 24, 0, 92),
        Size = UDim2.new(0, 220, 0, 160),
    }, UI.coachFrame)
    corner(UI.coachArt, 10)
    stroke(UI.coachArt, C.paperDarker, 1.5, 0.15)
    UI.coachBody = mkLabel(UI.coachFrame, "", 16, C.textDark, UDim2.new(0, 264, 0, 92), UDim2.new(0, 472, 0, 160), Enum.TextXAlignment.Left, F_BODY, true)
    UI.coachBody.TextYAlignment = Enum.TextYAlignment.Top
    UI.coachSkip = mkButton(UI.coachFrame, "SKIP", 16, UDim2.new(0, 24, 0, 262), UDim2.new(0, 140, 0, 44), C.paperDark, C.textMuted, F_BOLD)
    UI.coachNext = mkButton(UI.coachFrame, "NEXT", 17, UDim2.new(0, 560, 0, 262), UDim2.new(0, 176, 0, 44), C.gold, C.textDark, F_BOLD)
    stroke(UI.coachNext, C.goldDark, 1.5, 0.2)

    return {
        lobby = lobby,
        coinsLabel = coinsLabel,
        shardsLabel = shardsLabel,
        pityLabel = pityLabel,
        activeName = activeName,
        activeRarity = activeRarity,
        activePassive = activePassive,
        activeUlt = activeUlt,
        pull1 = pull1,
        pull10 = pull10,
        lobbyNotice = lobbyNotice,
        collectionCount = collectionCount,
        grid = grid,
        startBtn = startBtn,
        techTree = techTree,
    }
end

return Layout
