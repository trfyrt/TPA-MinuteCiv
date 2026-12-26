-- ClientUI (LocalScript) - Minute Civ lobby and match interface (Civ-style redesign)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local cam = workspace.CurrentCamera
local UI = {}
local remotes = RS:WaitForChild("Remotes")

local clientReady = remotes:WaitForChild("ClientReady")
local gachaFn = remotes:WaitForChild("GachaPull")
local prophecyFn = remotes:WaitForChild("ProphecyPull")
local unitActionEvent = remotes:WaitForChild("UnitAction")
local trainEvent = remotes:WaitForChild("TrainUnit")
local researchEvent = remotes:WaitForChild("Research")
local ultimateEvent = remotes:WaitForChild("Ultimate")
local selectLeaderEvent = remotes:WaitForChild("SelectLeader")
local startMatchEvent = remotes:WaitForChild("StartMatch")
local returnLobbyEvent = remotes:WaitForChild("ReturnLobby")
local gameState = remotes:WaitForChild("GameState")
local playerState = remotes:WaitForChild("PlayerState")
local playerProfile = remotes:WaitForChild("PlayerProfile")
local buildEvent = remotes:WaitForChild("Build")
local moveEvent = remotes:WaitForChild("MoveUnit")
local mintCoinsFn = remotes:WaitForChild("MintCoins")

local RES_ICON_IDS = {
    Food = "rbxassetid://116058834544343",
    Production = "rbxassetid://133724666415042",
    Gold = "rbxassetid://81698570471619",
    Research = "rbxassetid://96964255724768",
    Energy = "rbxassetid://116884639050179",
    Token = "rbxassetid://113906290006201",
    Coins = "rbxassetid://73202892728924",
    Shards = "rbxassetid://94079303151820",
    Pity = "rbxassetid://77316730313513",
    Army = "rbxassetid://122397432138919",
}

-- Toy-box bright theme: sky blue, cloud cream, sunny yellow, grass green.
local C = {
    navy = Color3.fromRGB(56, 150, 235),
    navyDark = Color3.fromRGB(38, 98, 190),
    teal = Color3.fromRGB(66, 184, 190),
    paper = Color3.fromRGB(255, 251, 240),
    paperDark = Color3.fromRGB(255, 240, 203),
    paperDarker = Color3.fromRGB(255, 225, 165),
    textDark = Color3.fromRGB(43, 52, 84),
    textMuted = Color3.fromRGB(110, 118, 145),
    textLight = Color3.fromRGB(255, 255, 255),
    textLightMuted = Color3.fromRGB(210, 235, 255),
    gold = Color3.fromRGB(255, 196, 38),
    goldDark = Color3.fromRGB(240, 164, 10),
    goldDeep = Color3.fromRGB(198, 124, 0),
    good = Color3.fromRGB(58, 168, 84),
    goodLight = Color3.fromRGB(130, 224, 150),
    bad = Color3.fromRGB(238, 84, 84),
    badLight = Color3.fromRGB(255, 140, 140),
    food = Color3.fromRGB(96, 190, 84),
    foodDark = Color3.fromRGB(58, 148, 52),
    prod = Color3.fromRGB(245, 140, 63),
    prodDark = Color3.fromRGB(208, 104, 32),
    goldRes = Color3.fromRGB(255, 196, 38),
    energy = Color3.fromRGB(255, 210, 63),
    energyLight = Color3.fromRGB(255, 224, 110),
    token = Color3.fromRGB(168, 102, 232),
    tokenDark = Color3.fromRGB(128, 70, 200),
    tokenLight = Color3.fromRGB(216, 178, 255),
    plum = Color3.fromRGB(128, 70, 200),
    accent = Color3.fromRGB(78, 168, 235),
    disabled = Color3.fromRGB(214, 218, 230),
    shadow = Color3.fromRGB(43, 52, 84),
}

local RARITY_DARK = {
    Common = Color3.fromRGB(104, 96, 84),
    Rare = Color3.fromRGB(36, 92, 164),
    Epic = Color3.fromRGB(116, 58, 168),
    Mythic = Color3.fromRGB(170, 110, 18),
}

local RARITY_LIGHT = {
    Common = Color3.fromRGB(212, 216, 222),
    Rare = Color3.fromRGB(122, 182, 255),
    Epic = Color3.fromRGB(200, 152, 255),
    Mythic = Color3.fromRGB(255, 212, 102),
}

local F_TITLE = Enum.Font.GothamBlack
local F_BOLD = Enum.Font.GothamBold
local F_BLACK = Enum.Font.GothamBlack
local F_BODY = Enum.Font.GothamBold
pcall(function() F_BODY = Enum.Font.GothamMedium end)

local TICK_LENGTH = 40
local economyTarget = 600

local function fmt(n)
    return tostring(math.floor(tonumber(n) or 0))
end

local function new(class, props, parent)
    local inst = Instance.new(class)
    for k, v in pairs(props or {}) do
        inst[k] = v
    end
    if parent then
        inst.Parent = parent
    end
    return inst
end

local function corner(inst, r)
    return new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, inst)
end

local function stroke(inst, color, thickness, trans)
    return new("UIStroke", {
        Color = color or C.gold,
        Thickness = thickness or 1.5,
        Transparency = trans or 0,
    }, inst)
end

local function mkLabel(parent, text, textSize, color, pos, sizeU, xAlign, font, wrapped)
    local l = new("TextLabel", {
        BackgroundTransparency = 1,
        Text = tostring(text),
        Font = font or F_BODY,
        TextSize = math.max(textSize or 16, 15),
        TextColor3 = color or C.textDark,
        TextXAlignment = xAlign or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        Position = pos or UDim2.new(0, 0, 0, 0),
        Size = sizeU or UDim2.new(1, 0, 0, 20),
        TextWrapped = wrapped == true,
        TextTruncate = wrapped == true and Enum.TextTruncate.None or Enum.TextTruncate.AtEnd,
    }, parent)
    return l
end

local function mkButton(parent, text, textSize, pos, sizeU, bg, textColor, font)
    local b = new("TextButton", {
        Text = tostring(text),
        Font = font or F_BOLD,
        TextSize = math.max(textSize or 17, 16),
        TextColor3 = textColor or C.textDark,
        BackgroundColor3 = bg or C.gold,
        BorderSizePixel = 0,
        AutoButtonColor = true,
        Position = pos or UDim2.new(0, 0, 0, 0),
        Size = sizeU or UDim2.new(0, 120, 0, 40),
    }, parent)
    corner(b, 14)
    return b
end

-- ============ RESOURCE LOGOS ============
local RES_ICON_IDS = {
    Food = "rbxassetid://116058834544343",
    Production = "rbxassetid://133724666415042",
    Gold = "rbxassetid://81698570471619",
    Research = "rbxassetid://96964255724768",
    Energy = "rbxassetid://116884639050179",
    Tokens = "rbxassetid://113906290006201",
    Token = "rbxassetid://113906290006201",
    Coins = "rbxassetid://73202892728924",
    Shards = "rbxassetid://94079303151820",
    Pity = "rbxassetid://77316730313513",
    Army = "rbxassetid://122397432138919",
}
local RES_META = {
    Food = { color = Color3.fromRGB(238, 84, 84), dark = Color3.fromRGB(196, 48, 48), label = "Food" },
    Production = { color = Color3.fromRGB(245, 140, 63), dark = Color3.fromRGB(196, 96, 30), label = "Production" },
    Gold = { color = Color3.fromRGB(255, 196, 38), dark = Color3.fromRGB(222, 158, 0), label = "Gold" },
    Coins = { color = Color3.fromRGB(255, 196, 38), dark = Color3.fromRGB(222, 158, 0), label = "Coins" },
    Research = { color = Color3.fromRGB(168, 102, 232), dark = Color3.fromRGB(128, 70, 200), label = "Research" },
    Energy = { color = Color3.fromRGB(255, 210, 63), dark = Color3.fromRGB(222, 168, 0), label = "Energy" },
    Tokens = { color = Color3.fromRGB(168, 102, 232), dark = Color3.fromRGB(128, 70, 200), label = "Tokens" },
    Token = { color = Color3.fromRGB(168, 102, 232), dark = Color3.fromRGB(128, 70, 200), label = "Tokens" },
    Shards = { color = Color3.fromRGB(168, 102, 232), dark = Color3.fromRGB(128, 70, 200), label = "Shards" },
    Pity = { color = Color3.fromRGB(255, 196, 38), dark = Color3.fromRGB(222, 158, 0), label = "Pity" },
    Army = { color = Color3.fromRGB(238, 84, 84), dark = Color3.fromRGB(196, 48, 48), label = "Army" },
}
local RES_KEY_ALIAS = { Token = "Tokens" }
local function makeResIcon(parent, res, x, y, s)
    res = RES_KEY_ALIAS[res] or res
    local meta = RES_META[res] or RES_META.Gold
    local root = new("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.new(0, x, 0, y), Size = UDim2.new(0, s, 0, s) }, parent)
    local imgId = RES_ICON_IDS[res] or RES_ICON_IDS.Tokens
    if imgId and imgId ~= "" then
        local img = Instance.new("ImageLabel")
        img.Name = "ResIcon"
        img.BackgroundTransparency = 1
        img.BorderSizePixel = 0
        img.Image = imgId
        img.ScaleType = Enum.ScaleType.Fit
        img.Size = UDim2.fromScale(1, 1)
        img.Parent = root
    else
        local badge = new("Frame", { BackgroundColor3 = meta.color, BorderSizePixel = 0, Position = UDim2.new(0, 2, 0, 2), Size = UDim2.new(1, -4, 0, s - 4) }, root)
        corner(badge, s / 2)
        mkLabel(badge, string.sub(res, 1, 1), math.max(14, s * 0.55), Color3.new(1, 1, 1), UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), Enum.TextXAlignment.Center, F_BLACK)
    end
    return root
end
local function clearIconHolder(holder)
    if not holder then return end
    for _, ch in ipairs(holder:GetChildren()) do
        if ch:IsA("Frame") or ch:IsA("ImageLabel") or ch:IsA("TextLabel") then ch:Destroy() end
    end
end

local function makePanel(parent, name, pos, sizeU, anchor)
    local f = new("Frame", {
        Name = name,
        BackgroundColor3 = C.paper,
        BorderSizePixel = 0,
        Position = pos,
        Size = sizeU,
        ClipsDescendants = true,
    }, parent)
    if anchor then
        f.AnchorPoint = anchor
    end
    corner(f, 22)
    stroke(f, C.gold, 3, 0.1)
    return f
end

local function makeHeader(panel, title, height, rightText)
    local h = new("Frame", {
        BackgroundColor3 = C.navy,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 0),
        Size = UDim2.new(1, 0, 0, height or 38),
    }, panel)
    corner(h, 22)
    new("Frame", { BackgroundColor3 = C.navy, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, math.floor((height or 38) / 2)), Size = UDim2.new(1, 0, 0, math.ceil((height or 38) / 2)) }, h)
    new("Frame", {
        BackgroundColor3 = C.gold,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 1, -2),
        Size = UDim2.new(1, 0, 0, 2),
    }, h)
    local titleSize = (height or 38) >= 48 and 27 or 17
    local lbl = mkLabel(h, title, titleSize, C.textLight, UDim2.new(0, 16, 0, 0), UDim2.new(0.72, 0, 1, -2), Enum.TextXAlignment.Left, F_TITLE)
    local r = nil
    if rightText ~= nil then
        r = mkLabel(h, rightText, 15, C.textLightMuted, UDim2.new(0.55, 0, 0, 0), UDim2.new(0.45, -16, 1, -2), Enum.TextXAlignment.Right, F_BOLD)
    end
    return h, lbl, r
end

local function addCloseButton(panel, headerH, onClose)
    local b = mkButton(panel, "X", 18, UDim2.new(1, -58, 0, math.floor(((headerH or 54) - 34) / 2)), UDim2.new(0, 42, 0, 34), C.navyDark, C.textLight, F_BOLD)
    stroke(b, C.gold, 1, 0.6)
    b.MouseButton1Click:Connect(onClose)
    return b
end

-- ============ SCREEN ROOT ============
local gui = new("ScreenGui", {
    Name = "MinuteCivUI",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 5,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local canvas = new("Frame", {
    Name = "Canvas",
    BackgroundTransparency = 1,
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.new(0, 1280, 0, 720),
}, gui)

local canvasScale = new("UIScale", { Scale = 1 }, canvas)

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

goldCard, goldCardStroke, resGoldLabel, resGoldRate = resourceCard(0, 84, C.gold, "Gold", "GOLD", true)
foodCard, foodCardStroke, resFoodLabel, resFoodRate = resourceCard(94, 84, Color3.fromRGB(130, 198, 118), "Food", "FOOD", true)
prodCard, prodCardStroke, resProdLabel, resProdRate = resourceCard(188, 72, Color3.fromRGB(255, 178, 110), "Production", "PRODUCTION", false)
researchCard, researchCardStroke, resResearchLabel, resResearchRate = resourceCard(270, 72, C.tokenLight, "Research", "RESEARCH", false)
energyCard, energyCardStroke, resEnergyLabel, resEnergyRate = resourceCard(352, 72, C.energyLight, "Energy", "ENERGY", false)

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
UI.ctxLine = mkLabel(UI.contextPanel, "Tap your land to build or upgrade, a settlement to train, or a unit to move it.", 16, C.textDark, UDim2.new(0, 20, 0, 35), UDim2.new(0, 700, 0, 54), Enum.TextXAlignment.Left, F_BODY, true)
UI.ctxLine.TextYAlignment = Enum.TextYAlignment.Top

UI.contextActions = new("Frame", {
    Name = "ContextActions",
    BackgroundTransparency = 1,
    Position = UDim2.new(0, 20, 0, 94),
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
for i, kind in ipairs({ "settler", "scout", "warrior" }) do
    local b = mkButton(UI.contextActions, "", 15, UDim2.new(0, (i - 1) * 237, 0, 0), UDim2.new(0, 224, 0, 44), C.navy, C.textLight, F_BOLD)
    b.Visible = false
    UI.trainButtons[kind] = b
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
    local nameL = mkLabel(row, "", 19, C.textDark, UDim2.new(0, 62, 0, 6), UDim2.new(0, 220, 0, 24), Enum.TextXAlignment.Left, F_BOLD)
    local descL = mkLabel(row, "", 15, C.textMuted, UDim2.new(0, 62, 0, 31), UDim2.new(0, 380, 0, 24), Enum.TextXAlignment.Left, F_BODY)
    local costL = mkLabel(row, "", 15, C.goldDeep, UDim2.new(0, 448, 0, 8), UDim2.new(0, 216, 0, 22), Enum.TextXAlignment.Right, F_BOLD)
    local timeL = mkLabel(row, "", 15, C.textMuted, UDim2.new(0, 448, 0, 32), UDim2.new(0, 216, 0, 22), Enum.TextXAlignment.Right, F_BODY)
    local btn = mkButton(row, "BUILD", 16, UDim2.new(0, 676, 0, 9), UDim2.new(0, 104, 0, 42), C.navy, C.textLight, F_BOLD)
    stroke(btn, C.gold, 1.2, 0.4)
    UI.buildRows[i] = { row = row, name = nameL, desc = descL, cost = costL, time = timeL, btn = btn, type = btype }
    btn.MouseButton1Click:Connect(function()
        if requestBuildFromPanel then
            requestBuildFromPanel(btype)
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
UI.techClose = addCloseButton(UI.techPanel, 54, function() UI.techPanel.Visible = false; refreshModal() end)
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
            local nameL = mkLabel(node, "", 21, C.textLight, UDim2.new(0, 16, 0, 31), UDim2.new(0, 288, 0, 27), Enum.TextXAlignment.Left, F_BOLD)
            local descL = mkLabel(node, "", 15, C.textLightMuted, UDim2.new(0, 16, 0, 59), UDim2.new(0, 288, 0, 38), Enum.TextXAlignment.Left, F_BODY, true)
            descL.TextYAlignment = Enum.TextYAlignment.Top
            local footL = mkLabel(node, "", 13, MUTED_ON_DARK, UDim2.new(0, 16, 0, 98), UDim2.new(0, 288, 0, 20), Enum.TextXAlignment.Left, F_BODY)
            for _, lbl in ipairs({ tierL, stateL, nameL, descL, footL }) do lbl.ZIndex = 3 end

            node.MouseButton1Click:Connect(function()
                techTree.selected = techId
                if refreshTechSelection then refreshTechSelection() end
            end)

            techTree.nodes[techId] = {
                id = techId, branch = branch, tier = tier,
                node = node, stroke = nodeStroke, topBar = topBar,
                tierL = tierL, stateL = stateL, nameL = nameL, descL = descL, footL = footL,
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
UI.techDetailCost = mkLabel(UI.techDetail, "", 15, C.goldDeep, UDim2.new(0, 714, 0, 12), UDim2.new(0, 378, 0, 21), Enum.TextXAlignment.Center, F_BOLD)
UI.techDetailBtn = mkButton(UI.techDetail, "SELECT A NODE", 17, UDim2.new(0, 714, 0, 40), UDim2.new(0, 378, 0, 50), C.navyDark, C.textLight, F_BOLD)
UI.techDetailBtn.Active = false
UI.techDetailBtn.AutoButtonColor = false
UI.techDetailBtn.MouseButton1Click:Connect(function()
    if techTree.buyReady and techTree.selected then
        researchEvent:FireServer(techTree.selected)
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

-- ============ STATE & HELPERS ============
local currentState = "Lobby"
local profile = nil
local latestState = nil
-- Fog of war: explored is remembered, visible is only what is in sight now.
local exploredTiles = {}
local visibleTiles = {}
local lastChestSeenAt = nil
local lastTick = -1
local toastToken = 0
local bannerToken = 0
-- (no AP: units act instantly and rest briefly)
local coachDismissed = false
local coachStep = 1
local hasEnteredMatch = false
local turnEndsClock = 0

local selectedKind = nil
local selectedCityId = nil
local selectedUnitUid = nil
local selectedTileKey = nil
-- unit orders are instant now; nothing queues
-- No AP pool anymore: units act instantly and rest briefly (server-enforced).
local prestigeArmed = false
local prestigeArmToken = 0

local function timeText(seconds)
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    local s = seconds % 60
    if h > 0 then
        return tostring(h) .. "h " .. string.format("%02d", m) .. "m"
    elseif m > 0 then
        return tostring(m) .. "m " .. string.format("%02d", s) .. "s"
    end
    return tostring(s) .. "s"
end

local function rateText(v)
    return string.format("%.1f", tonumber(v) or 0)
end

-- Tiles can carry several resource types ("Food,Gold" from the server or the
-- Resources attribute on the hex part).
local function splitResources(resStr)
    local out = {}
    if type(resStr) ~= "string" or resStr == "" then return out end
    for part in string.gmatch(resStr, "[^,]+") do table.insert(out, part) end
    return out
end

local function resourceText(resStr, upper, sep)
    local list = splitResources(resStr)
    if #list == 0 then return "None" end
    if upper then
        for i, v in ipairs(list) do list[i] = string.upper(v) end
    end
    return table.concat(list, sep or " + ")
end

local COACH_STEPS = {
    {
        title = "1. Build your kingdom",
        body = "You start with a Town Hall, Farm, Workshop and Market. Tap any owned tile to open BUILD, or tap a building to upgrade it. Each settlement builds one thing at a time; matching tile colors give +25% output.",
    },
    {
        title = "2. Tap a unit to move it",
        body = "Tap a unit, then tap a highlighted tile to move. Moves: Settler 1, Warrior 2, Scout 3 hexes. After moving or attacking a unit rests 6 seconds. Tap your Town Hall to train more units!",
    },
    {
        title = "3. Income, upgrades and shields",
        body = "Income and Research run in real time, even offline (up to 8 hours). Spend Research Points on building upgrades in UPGRADES. Your kingdom is saved and shielded for 24 hours when you leave.",
    },
}


local function artClear()
    for _, ch in ipairs(UI.coachArt:GetChildren()) do
        ch:Destroy()
    end
end

local function artBox(x, y, w, h, color, r)
    local f = new("Frame", {
        BackgroundColor3 = color,
        BorderSizePixel = 0,
        Position = UDim2.new(0, x, 0, y),
        Size = UDim2.new(0, w, 0, h),
    }, UI.coachArt)
    if r then corner(f, r) end
    return f
end

local function artLabel(text, x, y, w, h, size, color, font, align)
    return mkLabel(UI.coachArt, text, size, color, UDim2.new(0, x, 0, y), UDim2.new(0, w, 0, h), align or Enum.TextXAlignment.Center, font or F_BOLD)
end

local function artHex(x, y, color, caption, captionColor)
    local h = artBox(x, y, 54, 38, color, 12)
    stroke(h, C.paper, 2, 0.15)
    if caption then artLabel(caption, x, y, 54, 38, 10, captionColor or C.textDark) end
    return h
end

local function drawBuildArt()
    local rows = {
        { y = 8, shift = 0, colors = { Color3.fromRGB(198, 220, 178), Color3.fromRGB(232, 216, 176), Color3.fromRGB(190, 212, 228) } },
        { y = 48, shift = 27, colors = { Color3.fromRGB(232, 216, 176), C.gold, Color3.fromRGB(198, 220, 178) } },
        { y = 88, shift = 0, colors = { Color3.fromRGB(190, 212, 228), Color3.fromRGB(198, 220, 178), Color3.fromRGB(232, 216, 176) } },
    }
    for _, row in ipairs(rows) do
        for i, col in ipairs(row.colors) do
            artHex(14 + row.shift + (i - 1) * 58, row.y, col)
        end
    end
    local thX = 14 + 27 + 58
    artHex(thX, 48, C.gold)
    local roof = artBox(thX + 16, 56, 22, 22, C.goldDark, 3)
    roof.Rotation = 45
    local body = artBox(thX + 14, 68, 26, 14, C.paper, 3)
    stroke(body, C.goldDark, 1.5, 0)
    local callout = artBox(14, 132, 192, 20, C.paper, 6)
    stroke(callout, C.paperDarker, 1, 0.1)
    artLabel("TAP TILE  →  BUILD / UPGRADE", 14, 132, 192, 20, 10, C.textDark)
end

local function drawUnitArt()
    local pill = artBox(12, 10, 196, 34, C.navy, 8)
    stroke(pill, C.gold, 1.2, 0.2)
    artLabel("SCOUT  ·  3 MOVES", 12, 10, 196, 34, 13, C.gold)
    local chips = {
        { "SETTLE", C.gold, C.textDark },
        { "MOVE", C.teal, C.textLight },
        { "ATTACK", Color3.fromRGB(168, 68, 58), C.textLight },
    }
    for i, ch in ipairs(chips) do
        artBox(12 + (i - 1) * 66, 52, 60, 26, ch[2], 7)
        artLabel(ch[1], 12 + (i - 1) * 66, 52, 60, 26, 10, ch[3])
    end
    artLabel("REST", 12, 84, 40, 18, 11, C.textMuted, F_BOLD, Enum.TextXAlignment.Left)
    artLabel("6s AFTER ACTING", 56, 84, 152, 18, 10, C.textMuted, F_BOLD, Enum.TextXAlignment.Left)
    for i = 1, 3 do
        artBox(12 + (i - 1) * 34, 112, 28, 24, i == 3 and C.gold or C.paper, 8)
    end
    artLabel("★", 80, 112, 28, 24, 14, C.textDark)
    artLabel("MOVE  →  CHEST", 112, 112, 96, 24, 10, C.textMuted, F_BOLD, Enum.TextXAlignment.Left)
    artLabel("INSTANT · NO WAITING FOR TURNS", 12, 140, 196, 14, 10, C.goldDeep)
end

local function drawTurnArt()
    local clock = artBox(12, 10, 88, 64, C.paper, 10)
    stroke(clock, C.goldDark, 1.2, 0.3)
    artLabel("RP", 12, 14, 88, 34, 26, C.textDark, F_BLACK)
    artLabel("RESEARCH", 12, 46, 88, 18, 10, C.textMuted)
    artBox(108, 10, 100, 28, C.gold, 7)
    artLabel("UPGRADE", 108, 10, 100, 28, 11, C.textDark)
    local incomes = {
        { "+2.5 FOOD", Color3.fromRGB(104, 172, 88) },
        { "+1.6 PROD", Color3.fromRGB(186, 122, 66) },
        { "+1.2 GOLD", Color3.fromRGB(224, 186, 92) },
    }
    for i, inc in ipairs(incomes) do
        local y = 46 + (i - 1) * 22
        artBox(108, y, 100, 18, inc[2], 5)
        artLabel(inc[1], 108, y, 100, 18, 10, C.textDark)
    end
    artBox(12, 82, 88, 28, Color3.fromRGB(70, 110, 160), 7)
    artLabel("24h SHIELD", 12, 82, 88, 28, 10, C.textLight)
    artLabel("REAL-TIME  ·  OFFLINE 8H", 12, 122, 196, 16, 10, C.textMuted)
    artLabel("PROGRESS SAVED", 12, 140, 196, 14, 10, C.goldDeep)
end

local function drawCoachArt(step)
    artClear()
    if step == 1 then
        drawBuildArt()
    elseif step == 2 then
        drawUnitArt()
    else
        drawTurnArt()
    end
end

local feedbackToken = 0
local function setFeedback(text, ttl)
    local msg = tostring(text or "")
    feedbackToken += 1
    local token = feedbackToken
    UI.feedbackLabel.Text = msg
    UI.feedbackLabel.Visible = msg ~= "" and currentState == "Match" and UI.hudRoot.Visible
    if msg ~= "" then
        task.delay(ttl or 5, function()
            if token == feedbackToken then
                UI.feedbackLabel.Text = ""
                UI.feedbackLabel.Visible = false
            end
        end)
    end
end

local function updateCoach()
    local step = COACH_STEPS[coachStep] or COACH_STEPS[1]
    UI.coachStepLabel.Text = "STEP " .. coachStep .. " OF " .. #COACH_STEPS
    UI.coachTitle.Text = step.title
    UI.coachBody.Text = step.body; drawCoachArt(coachStep)
    UI.coachNext.Text = coachStep >= #COACH_STEPS and "GOT IT" or "NEXT"
end

local function anyOverlayVisible()
    return UI.buildPanel.Visible or UI.worldPanel.Visible or UI.empirePanel.Visible or UI.techPanel.Visible or UI.prophecyPanel.Visible
        or UI.helpPanel.Visible or UI.coachFrame.Visible
end

local function refreshModal()
    UI.modalLayer.Visible = anyOverlayVisible()
end

local function hidePanels(keep)
    if keep ~= UI.buildPanel then UI.buildPanel.Visible = false end
    if keep ~= UI.worldPanel then UI.worldPanel.Visible = false end
    if keep ~= UI.empirePanel then UI.empirePanel.Visible = false end
    if keep ~= UI.techPanel then UI.techPanel.Visible = false end
    if keep ~= UI.prophecyPanel then UI.prophecyPanel.Visible = false end
    if keep ~= UI.helpPanel then UI.helpPanel.Visible = false end
    if keep ~= UI.coachFrame then UI.coachFrame.Visible = false end
end

local function openPanel(panel)
    if panel ~= UI.coachFrame then coachDismissed = true end
    hidePanels(panel)
    panel.Visible = true
    -- Panels are only refreshed while visible, so refresh on open.
    if latestState then
        if panel == UI.worldPanel then updateWorldPanel(latestState)
        elseif panel == UI.empirePanel then updateEmpirePanel(latestState)
        elseif panel == UI.techPanel then updateTechPanel(latestState)
        elseif panel == UI.prophecyPanel then updateMirrorPanel(latestState)
        end
    end
    refreshModal()
end

local function closeOverlay(panel)
    panel.Visible = false
    if panel == UI.coachFrame then coachDismissed = true end
    refreshModal()
end

local function togglePanel(panel)
    if panel.Visible then
        closeOverlay(panel)
    else
        openPanel(panel)
    end
end

-- ============ SELECTION BOX ============
local selectionBox = Instance.new("SelectionBox")
selectionBox.Name = "MinuteCivSelection"
selectionBox.Color3 = C.gold
selectionBox.LineThickness = 0.12
selectionBox.SurfaceTransparency = 0.95
selectionBox.Parent = gui

local UNIT_PICK_RADIUS = 34

local function findCityModel(cityId)
    local folder = workspace:FindFirstChild("Cities")
    if not folder or not cityId then return nil end
    for _, model in ipairs(folder:GetChildren()) do
        if model:GetAttribute("CityId") == cityId then
            return model
        end
    end
    return nil
end

local function findUnitModel(uid)
    local folder = workspace:FindFirstChild("Units")
    if not folder or not uid then return nil end
    for _, model in ipairs(folder:GetChildren()) do
        if model:GetAttribute("UnitUid") == uid then
            return model
        end
    end
    return nil
end

local tilePartIndex = nil
local tilePartFolder = nil
local function findTilePart(tileKey)
    local folder = workspace:FindFirstChild("HexGrid")
    if not folder or not tileKey then return nil end
    if not tilePartIndex or tilePartFolder ~= folder then
        tilePartIndex = {}
        tilePartFolder = folder
        for _, part in ipairs(folder:GetChildren()) do
            local key = part:GetAttribute("TileKey")
            if key then tilePartIndex[key] = part end
        end
    end
    local part = tilePartIndex[tileKey]
    if part and part.Parent then return part end
    return nil
end

-- ============ FOG OF WAR RENDER ============
-- Tiles are shared server instances, so fog is applied locally on this client:
-- unexplored = parchment brown, explored but out of sight = desaturated,
-- currently in sight = the tile's real color.
local FOG_UNEXPLORED = Color3.fromRGB(112, 92, 66)
local TILE_INSET = 0.94
local TILE_RESOURCE_MATERIALS = {
    Food = Enum.Material.Grass,
    Production = Enum.Material.Ground,
    Gold = Enum.Material.Sand,
    None = Enum.Material.Slate,
}
local ownerRimFolder = nil
local ownerRimByKey = {}

local function removeOwnerRim(key)
    local rim = ownerRimByKey[key]
    if rim then
        rim:Destroy()
        ownerRimByKey[key] = nil
    end
end

-- A full-size hex clone sits a hair under the inset terrain tile, so only a
-- thin owner-colored rim shows in the gap between hexes. Terrain stays visible.
local function ensureOwnerRim(key, part, ownerColor, visible)
    if not ownerRimFolder or not ownerRimFolder.Parent then
        ownerRimFolder = workspace:FindFirstChild("OwnerRims")
        if not ownerRimFolder then
            ownerRimFolder = Instance.new("Folder")
            ownerRimFolder.Name = "OwnerRims"
            ownerRimFolder.Parent = workspace
        end
    end
    local rim = ownerRimByKey[key]
    if not rim or not rim.Parent then
        rim = part:Clone()
        rim.Name = "OwnerRim"
        rim.Anchored = true
        rim.CanCollide = false
        rim.CanQuery = false
        rim.CanTouch = false
        rim.CastShadow = false
        rim.Material = Enum.Material.Neon
        rim.Size = Vector3.new(part.Size.X / TILE_INSET, 0.6, part.Size.Z / TILE_INSET)
        rim.CFrame = part.CFrame - Vector3.new(0, 0.07, 0)
        rim:SetAttribute("TileKey", nil)
        rim:SetAttribute("OwnerColor", nil)
        rim:SetAttribute("OwnerRim", true)
        rim.Parent = ownerRimFolder
        ownerRimByKey[key] = rim
    end
    if rim.Color ~= ownerColor then rim.Color = ownerColor end
    local transparency = visible and 0.1 or 0.5
    if rim.Transparency ~= transparency then rim.Transparency = transparency end
end

local function applyFog()
    local folder = workspace:FindFirstChild("HexGrid")
    if not folder then return end
    local seenRims = {}
    for _, part in ipairs(folder:GetChildren()) do
        local key = part:GetAttribute("TileKey")
        if key then
            local base = part:GetAttribute("BaseColor")
            if typeof(base) ~= "Color3" then base = part.Color end
            local ownerColor = part:GetAttribute("OwnerColor")
            if typeof(ownerColor) ~= "Color3" then ownerColor = nil end
            local explored = exploredTiles[key] == true
            local visible = visibleTiles[key] == true
            local color
            local material = Enum.Material.SmoothPlastic
            local row = tonumber(part:GetAttribute("Row")) or 0
            local col = tonumber(part:GetAttribute("Col")) or 0
            local n = ((row % 16) * 73 + (col % 16) * 37) % 23
            if not explored then
                -- Parchment-brown terra incognita with a cloth weave and a
                -- slight per-tile value shift so the big fog field is not flat.
                local shade = 0.95 + (n / 22) * 0.09
                color = Color3.new(FOG_UNEXPLORED.R * shade, FOG_UNEXPLORED.G * shade, FOG_UNEXPLORED.B * shade)
                material = Enum.Material.Fabric
            else
                -- Terrain material follows the primary resource so the map
                -- shows grass / earth / sand / stone grain instead of one
                -- flat plastic surface; a small per-tile shade breaks the grid.
                local res = part:GetAttribute("Resource")
                material = TILE_RESOURCE_MATERIALS[res] or Enum.Material.SmoothPlastic
                local shade = 0.97 + (n / 22) * 0.05
                local varied = Color3.new(base.R * shade, base.G * shade, base.B * shade)
                if not visible then
                    local lum = varied.R * 0.3 + varied.G * 0.59 + varied.B * 0.11
                    color = varied:Lerp(Color3.new(lum, lum, lum), 0.62)
                    color = Color3.new(color.R * 0.82, color.G * 0.82, color.B * 0.82)
                elseif ownerColor then
                    color = varied:Lerp(ownerColor, 0.16)
                else
                    color = varied
                end
            end
            if part.Color ~= color then part.Color = color end
            if part.Material ~= material then part.Material = material end
            if ownerColor and explored then
                seenRims[key] = true
                ensureOwnerRim(key, part, ownerColor, visible)
            elseif ownerRimByKey[key] then
                removeOwnerRim(key)
            end
        end
    end
    for key in pairs(ownerRimByKey) do
        if not seenRims[key] then removeOwnerRim(key) end
    end
end

-- Hex tiles must be highlighted with their own mesh shape: a SelectionBox
-- draws the rectangular bounding box, which covers neighboring hexes.
local moveHighlightFolder = Instance.new("Folder")
moveHighlightFolder.Name = "MoveHighlights"
moveHighlightFolder.Parent = workspace
local moveHighlightByKey = {}
local tileSelectionHighlight = nil
local tileSelectionKey = nil
local moveModeUid = nil
local movePending = false
local refreshMoveHighlights = function() end
local refreshProdBadges = function() end

local function buildHexHighlight(tileKey, color, transparency)
    local part = findTilePart(tileKey)
    if not part then return nil end
    local overlay = part:Clone()
    overlay.Name = "HexHighlight"
    overlay.Anchored = true
    overlay.CanCollide = false
    overlay.CanQuery = false
    overlay.CanTouch = false
    overlay.CastShadow = false
    overlay.Material = Enum.Material.Neon
    overlay.Color = color or Color3.fromRGB(96, 230, 144)
    overlay.Transparency = transparency or 0.5
    overlay.CFrame = part.CFrame + Vector3.new(0, 0.04, 0)
    overlay:SetAttribute("TileKey", nil)
    overlay:SetAttribute("HighlightOverlay", true)
    return overlay
end

local function findBuildingModel(tileKey)
    local folder = workspace:FindFirstChild("Buildings")
    if not folder or not tileKey then return nil end
    for _, model in ipairs(folder:GetChildren()) do
        if model:GetAttribute("TileKey") == tileKey then
            return model
        end
    end
    return nil
end

local function unitHitbox(model)
    if not model then return nil end
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BasePart") and d.Name == "Hitbox" then
            return d
        end
    end
    return model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
end

-- Units are small at strategy zoom and city keeps can occlude them. Pick the
-- nearest friendly unit by screen distance before falling back to the raycast.
local function screenPickUnit(screenX, screenY, noCycle)
    if not cam or not latestState then return nil end
    local candidates = {}
    for _, u in ipairs(latestState.unitList or {}) do
        local model = findUnitModel(u.uid)
        if model then
            local pos = model:GetPivot().Position
            -- screenX/screenY are InputObject screen coordinates (GUI inset
            -- accounted for), so compare with WorldToScreenPoint, not viewport.
            local vp, onScreen = cam:WorldToScreenPoint(pos)
            if onScreen and vp.Z > 0 then
                local dx, dy = vp.X - screenX, vp.Y - screenY
                local dist = math.sqrt(dx * dx + dy * dy)
                if dist <= UNIT_PICK_RADIUS then
                    table.insert(candidates, { uid = u.uid, dist = dist })
                end
            end
        end
    end
    if #candidates == 0 then return nil end
    table.sort(candidates, function(a, b)
        if a.dist == b.dist then return a.uid < b.uid end
        return a.dist < b.dist
    end)
    -- Clicking the same cluster again cycles through stacked units.
    if not noCycle and selectedKind == "unit" and selectedUnitUid then
        for i, c in ipairs(candidates) do
            if c.uid == selectedUnitUid then
                return candidates[(i % #candidates) + 1].uid
            end
        end
    end
    return candidates[1].uid
end

local function updateSelectionBox()
    local target = nil
    if selectedKind == "city" then
        local model = findCityModel(selectedCityId)
        if model then
            target = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
        end
    elseif selectedKind == "tile" then
        local model = findBuildingModel(selectedTileKey)
        if model then
            -- Outline the building; empty tiles get a hex-shaped overlay below.
            target = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
        end
    elseif selectedKind == "unit" then
        local model = findUnitModel(selectedUnitUid)
        if model then
            -- Outline the visible body, not the large invisible click-assist hitbox.
            target = model.PrimaryPart or unitHitbox(model)
        end
    end
    selectionBox.Adornee = target
    refreshMoveHighlights()
    refreshProdBadges()
end

local function unitMovesLeft(uid)
    for _, u in ipairs((latestState and latestState.unitList) or {}) do
        if u.uid == uid then
            if u.own ~= true or (tonumber(u.restLeft) or 0) > 0 then return 0 end
            return tonumber(u.moves) or 0
        end
    end
    return 0
end

local function selectUnit(uid)
    selectedKind = "unit"
    selectedUnitUid = uid
    selectedCityId = nil
    selectedTileKey = nil
    -- Selecting a ready unit arms one-tap movement: tap any highlighted tile.
    moveModeUid = (unitMovesLeft(uid) > 0) and uid or nil
    updateSelectionBox()
    refreshContext()
end

local function selectCity(cityId)
    selectedKind = "city"
    selectedCityId = cityId
    selectedUnitUid = nil
    selectedTileKey = nil
    moveModeUid = nil
    updateSelectionBox()
    refreshContext()
end

local function selectTile(tileKey)
    selectedKind = "tile"
    selectedTileKey = tileKey
    selectedUnitUid = nil
    selectedCityId = nil
    moveModeUid = nil
    updateSelectionBox()
    refreshContext()
end

-- Hide undiscovered city models entirely (server only sends discovered cities
-- in cityList; the shared 3D models still exist in the DataModel).
local function setCityModelVisible(model, visible)
    if not model then return end
    model:SetAttribute("MinuteCivHidden", not visible)
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BasePart") then
            if visible then
                local orig = d:GetAttribute("MinuteCivOrigTransparency")
                if orig ~= nil then d.Transparency = orig end
                local cq = d:GetAttribute("MinuteCivOrigCanQuery")
                if cq ~= nil then d.CanQuery = cq end
            else
                if d:GetAttribute("MinuteCivOrigTransparency") == nil then
                    d:SetAttribute("MinuteCivOrigTransparency", d.Transparency)
                end
                if d:GetAttribute("MinuteCivOrigCanQuery") == nil then
                    d:SetAttribute("MinuteCivOrigCanQuery", d.CanQuery)
                end
                d.Transparency = 1
                d.CanQuery = false
            end
        elseif d:IsA("BillboardGui") or d:IsA("SurfaceGui") or d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("ParticleEmitter") or d:IsA("Highlight") or d:IsA("Beam") or d:IsA("Trail") then
            if visible then
                local orig = d:GetAttribute("MinuteCivOrigEnabled")
                if orig ~= nil then d.Enabled = orig end
            else
                if d:GetAttribute("MinuteCivOrigEnabled") == nil then
                    d:SetAttribute("MinuteCivOrigEnabled", d.Enabled)
                end
                d.Enabled = false
            end
        end
    end
end


-- Chests stay hidden until their tile has been explored (fog of war).
local function refreshChestVisibility()
    local folder = workspace:FindFirstChild("Chests")
    if not folder then return end
    for _, model in ipairs(folder:GetChildren()) do
        local key = model:GetAttribute("TileKey")
        if key then
            local vis = exploredTiles[key] == true
            local hidden = model:GetAttribute("MinuteCivHidden") == true
            if vis and hidden then
                setCityModelVisible(model, true)
                for _, d in ipairs(model:GetDescendants()) do
                    if d:IsA("BillboardGui") then d.Enabled = true end
                end
            elseif not vis and not hidden then
                setCityModelVisible(model, false)
            end
        end
    end
end

-- Fog of war for everything a settlement owns: buildings, construction
-- scaffolds and unit models on unexplored tiles stay completely hidden
-- (the server only sends enemy units on explored tiles in unitList).
local function refreshFogVisibility()
    if currentState ~= "Match" or not latestState then return end
    local bfolder = workspace:FindFirstChild("Buildings")
    if bfolder then
        for _, model in ipairs(bfolder:GetChildren()) do
            local key = model:GetAttribute("TileKey")
            if key then
                local vis = exploredTiles[key] == true
                local hidden = model:GetAttribute("MinuteCivHidden") == true
                if vis and hidden then
                    setCityModelVisible(model, true)
                elseif not vis and not hidden then
                    setCityModelVisible(model, false)
                end
            end
        end
    end
    local seenUnits = {}
    for _, u in ipairs(latestState.unitList or {}) do seenUnits[u.uid] = true end
    local ufolder = workspace:FindFirstChild("Units")
    if ufolder then
        for _, model in ipairs(ufolder:GetChildren()) do
            local uid = model:GetAttribute("UnitUid")
            if uid then
                local vis = seenUnits[uid] == true
                local hidden = model:GetAttribute("MinuteCivHidden") == true
                if vis and hidden then
                    setCityModelVisible(model, true)
                elseif not vis and not hidden then
                    setCityModelVisible(model, false)
                end
            end
        end
    end
end

-- City nameplates: hidden far away, a small name pill up close, and the
-- full plate (owner + DEF) only for the clicked city.
local function refreshCityPlates()
    if currentState ~= "Match" or not latestState or not cam then return end
    local discoveredCities = {}
    for _, c in ipairs(latestState.cityList or {}) do
        discoveredCities[c.id] = true
    end
    local citiesFolder = workspace:FindFirstChild("Cities")
    if citiesFolder then
        for _, model in ipairs(citiesFolder:GetChildren()) do
            local cid = model:GetAttribute("CityId")
            if cid and not discoveredCities[cid] and not model:GetAttribute("MinuteCivHidden") then
                setCityModelVisible(model, false)
            end
        end
    end
    local camPos = cam.CFrame.Position
    for _, c in ipairs(latestState.cityList or {}) do
        local model = findCityModel(c.id)
        if model and model:GetAttribute("MinuteCivHidden") then
            setCityModelVisible(model, true)
        end
        if model then
            local anchor = model:FindFirstChild("NameAnchor", true)
            local bb = anchor and anchor:FindFirstChild("CityNameplate")
            if bb then
                local dist = (model:GetPivot().Position - camPos).Magnitude
                local selected = selectedKind == "city" and selectedCityId == c.id
                if selected then
                    if not bb.Enabled then bb.Enabled = true end
                    bb.Size = UDim2.new(0, 204, 0, 64)
                elseif dist < 200 then
                    -- Compact name-only pill: strategy camera sits ~150 studs
                    -- from its focus city, so keep this small there and shrink
                    -- away, gone beyond ~200 studs.
                    local sc = math.clamp(1.15 - dist / 220, 0.35, 0.62)
                    if not bb.Enabled then bb.Enabled = true end
                    bb.Size = UDim2.new(0, math.floor(204 * sc), 0, math.floor(64 * sc))
                else
                    if bb.Enabled then bb.Enabled = false end
                end
                for _, lblName in ipairs({ "CityOwner", "CityDefense" }) do
                    local l = bb:FindFirstChild(lblName, true)
                    if l and l.Visible ~= selected then l.Visible = selected end
                end
                local nameLbl = bb:FindFirstChild("CityName", true)
                if nameLbl then
                    if selected then
                        nameLbl.Position = UDim2.new(0, 8, 0, 2)
                        nameLbl.Size = UDim2.new(1, -16, 0, 23)
                    else
                        local nameH = math.max(10, bb.Size.Y.Offset - 6)
                        nameLbl.Position = UDim2.new(0, 6, 0, 3)
                        nameLbl.Size = UDim2.new(1, -12, 0, nameH)
                    end
                end
            end
        end
    end
end

-- ============ UNIT MARKERS ============
-- Small always-visible clickable pills above units. City nameplates and
-- keeps can cover the small 3D figures at this camera angle, so these markers
-- give every unit a reliable visual handle and click target.
local markerGui = Instance.new("ScreenGui")
markerGui.Name = "MinuteCivUnitMarkers"
markerGui.ResetOnSpawn = false
markerGui.IgnoreGuiInset = true
markerGui.DisplayOrder = 4
markerGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
markerGui.Parent = playerGui

local unitMarkers = {}
local unitHighlights = {}
local MARKER_LABEL_MAX = 12
local markerColorIdle = Color3.fromRGB(110, 145, 180)
local markerColorSelected = Color3.fromRGB(255, 205, 90)
local markerColorEnemy = Color3.fromRGB(214, 96, 84)
local markerColorOwn = Color3.fromRGB(92, 230, 178)

local function getUnitHighlight(uid, model)
    local body = model.PrimaryPart or model:FindFirstChild("Body", true)
    if not body then return nil end
    local hl = unitHighlights[uid]
    if hl and hl.Adornee == body and hl.Parent then return hl end
    if hl then hl:Destroy(); unitHighlights[uid] = nil end
    hl = Instance.new("Highlight")
    hl.Name = "MinuteCivUnitHighlight"
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.FillTransparency = 0.55
    hl.OutlineTransparency = 0.1
    hl.Adornee = body
    hl.Parent = model
    unitHighlights[uid] = hl
    return hl
end
-- ScreenGui positions render GuiInset pixels above camera viewport coordinates here;
-- add the inset back so markers sit right above their units and match input space.
local guiService = game:GetService("GuiService")

local function getUnitMarker(uid)
    local btn = unitMarkers[uid]
    if btn then return btn end
    btn = Instance.new("TextButton")
    btn.Name = "UnitMarker_" .. tostring(uid)
    btn.AnchorPoint = Vector2.new(0.5, 0.5)
    btn.Size = UDim2.fromOffset(88, 24)
    btn.AutoButtonColor = false
    btn.BackgroundColor3 = Color3.fromRGB(16, 22, 32)
    btn.BackgroundTransparency = 0.1
    btn.BorderSizePixel = 0
    btn.Font = F_BOLD
    btn.TextSize = 13
    btn.TextColor3 = Color3.fromRGB(240, 244, 250)
    btn.Text = ""
    btn.Visible = false
    btn.Parent = markerGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = btn

    local stroke = Instance.new("UIStroke")
    stroke.Name = "Stroke"
    stroke.Color = markerColorIdle
    stroke.Thickness = 1.5
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = btn

    btn.MouseButton1Click:Connect(function()
        if currentState ~= "Match" or not btn.Visible then return end
        selectUnit(uid)
    end)
    unitMarkers[uid] = btn
    return btn
end

local markerSeen = {}
local markerPlaced = {}
local markerModelByUid = {}
local markerExisting = {}
local markerCityTiles = {}

local function refreshUnitMarkers()
    -- While a unit is armed to move, marker pills must not intercept clicks on
    -- reachable tiles under them: hide them until move mode ends.
    local show = currentState == "Match" and UI.hudRoot.Visible and not UI.modalLayer.Visible and latestState ~= nil and cam ~= nil and not moveModeUid
    if not show then
        for _, btn in pairs(unitMarkers) do
            if btn.Visible then btn.Visible = false end
        end
        for _, hl in pairs(unitHighlights) do
            if hl.Enabled then hl.Enabled = false end
        end
        return
    end
    table.clear(markerSeen)
    table.clear(markerPlaced)
    local vpSize = cam.ViewportSize
    local markerInsetY = guiService:GetGuiInset().Y
    -- One pass over the folder instead of a GetChildren scan per unit.
    table.clear(markerModelByUid)
    local unitsFolder = workspace:FindFirstChild("Units")
    if unitsFolder then
        for _, model in ipairs(unitsFolder:GetChildren()) do
            local uid = model:GetAttribute("UnitUid")
            if uid then markerModelByUid[uid] = model end
        end
    end
    table.clear(markerCityTiles)
    for _, c in ipairs(latestState.cityList or {}) do
        if c.tileKey then markerCityTiles[c.tileKey] = true end
    end
    -- Full text labels only for the units nearest the screen center (cap);
    -- other on-screen units get a small dot pill plus their 3D highlight.
    local labelCandidates = {}
    for _, u in ipairs(latestState.unitList or {}) do
        local m = markerModelByUid[u.uid]
        if m then
            local vp0, on0 = cam:WorldToViewportPoint(m:GetPivot().Position)
            if on0 and vp0.Z > 0 then
                local dx = vp0.X - vpSize.X / 2
                local dy = vp0.Y - vpSize.Y / 2
                table.insert(labelCandidates, { uid = u.uid, d2 = dx * dx + dy * dy, own = u.own == true })
            end
        end
    end
    table.sort(labelCandidates, function(a, b) return a.d2 < b.d2 end)
    local labeledUnits = {}
    for i = 1, math.min(MARKER_LABEL_MAX, #labelCandidates) do
        labeledUnits[labelCandidates[i].uid] = true
    end
    -- Enemy NPC Warriors always get a text label so garrisons are readable.
    for _, cand in ipairs(labelCandidates) do
        if not cand.own then labeledUnits[cand.uid] = true end
    end
    if selectedUnitUid then labeledUnits[selectedUnitUid] = true end
    table.clear(markerExisting)
    for _, u in ipairs(latestState.unitList or {}) do
        markerExisting[u.uid] = true
        local model = markerModelByUid[u.uid]
        if model then
            local vp, onScreen = cam:WorldToViewportPoint(model:GetPivot().Position)
            if onScreen and vp.Z > 0 then
                -- Units on a city ring sit directly under the city nameplate:
                -- put their pill below the unit so it cannot cover the city label.
                local onCity = markerCityTiles[u.tileKey] == true
                local showLabel = labeledUnits[u.uid] == true
                local x, y = vp.X, onCity and (vp.Y + 52) or (vp.Y - 26)
                -- Fan clashing pills sideways, never vertically: a label must
                -- not appear to sit on a different hex than its unit.
                local guard = 0
                while showLabel and guard < 8 do
                    local clash = false
                    for _, p in ipairs(markerPlaced) do
                        if math.abs(p.X - x) < 84 and math.abs(p.Y - y) < 22 then
                            clash = true
                            break
                        end
                    end
                    if not clash then break end
                    local step = math.ceil((guard + 1) / 2) * 92
                    x = vp.X + (guard % 2 == 0 and step or -step)
                    guard += 1
                end
                if x > 48 and x < vpSize.X - 48 and y > 20 and y < vpSize.Y - 20 then
                    if showLabel then table.insert(markerPlaced, Vector2.new(x, y)) end
                    markerSeen[u.uid] = true
                    local btn = getUnitMarker(u.uid)
                    -- Keep sub-pixel positions: rounding to whole pixels made the
                    -- pill snap while the world-anchored labels glided smoothly.
                    local pos = UDim2.fromOffset(x, y + markerInsetY)
                    if btn.Position ~= pos then btn.Position = pos end
                    local wantSize = showLabel and UDim2.fromOffset(88, 24) or UDim2.fromOffset(20, 20)
                    if btn.Size ~= wantSize then btn.Size = wantSize end
                    local txt = ""
                    if showLabel then
                        txt = string.upper(u.kind or "unit")
                        if u.own == true and (tonumber(u.restLeft) or 0) > 0 then
                            txt ..= " · " .. tostring(math.ceil(tonumber(u.restLeft) or 0)) .. "s"
                        end
                    end
                    if btn.Text ~= txt then btn.Text = txt end
                    local selected = selectedKind == "unit" and selectedUnitUid == u.uid
                    local enemy = u.own == false
                    local bg = selected and Color3.fromRGB(58, 44, 18) or Color3.fromRGB(16, 22, 32)
                    if btn.BackgroundColor3 ~= bg then btn.BackgroundColor3 = bg end
                    local bgTransparency = selected and 0.02 or 0.12
                    if btn.BackgroundTransparency ~= bgTransparency then btn.BackgroundTransparency = bgTransparency end
                    local fg = selected and Color3.fromRGB(255, 226, 140) or (enemy and Color3.fromRGB(255, 196, 186) or Color3.fromRGB(240, 244, 250))
                    if btn.TextColor3 ~= fg then btn.TextColor3 = fg end
                    local stroke = btn:FindFirstChild("Stroke")
                    if stroke then
                        local strokeColor = selected and markerColorSelected or (enemy and markerColorEnemy or markerColorIdle)
                        if stroke.Color ~= strokeColor then stroke.Color = strokeColor end
                        local thickness = selected and 2.8 or 1.5
                        if stroke.Thickness ~= thickness then stroke.Thickness = thickness end
                    end
                    local hl = getUnitHighlight(u.uid, model)
                    if hl then
                        local hlColor = selected and markerColorSelected or (enemy and markerColorEnemy or markerColorOwn)
                        if hl.FillColor ~= hlColor then hl.FillColor = hlColor end
                        if hl.OutlineColor ~= hlColor then hl.OutlineColor = hlColor end
                        if not hl.Enabled then hl.Enabled = true end
                    end
                    if not btn.Visible then btn.Visible = true end
                end
            end
        end
    end
    local stale = nil
    for uid, btn in pairs(unitMarkers) do
        if not markerExisting[uid] then
            stale = stale or {}
            table.insert(stale, uid)
        elseif not markerSeen[uid] and btn.Visible then
            btn.Visible = false
            local hl = unitHighlights[uid]
            if hl and hl.Enabled then hl.Enabled = false end
        end
    end
    if stale then
        for _, uid in ipairs(stale) do
            local btn = unitMarkers[uid]
            if btn then btn:Destroy() end
            unitMarkers[uid] = nil
            local hl = unitHighlights[uid]
            if hl then hl:Destroy() end
            unitHighlights[uid] = nil
        end
    end
end

-- ============ RESOURCE SYMBOLS ============
-- Optional on-tile glyphs (F/P/G) for every resource type a hex carries.
-- Off by default; a bounded BillboardGui pool keeps this cheap on a 48x48 map.
local resourceSymbolsOn = false
local SYMBOL_MAX = 120
local SYMBOL_DIST = 320
local symbolFolder = nil
local symbolPool = {}
local SYMBOL_COLORS = {
    Food = Color3.fromRGB(126, 226, 138),
    Production = Color3.fromRGB(255, 178, 110),
    Gold = Color3.fromRGB(255, 224, 110),
}

local function ensureSymbolPool()
    if symbolFolder then return end
    symbolFolder = Instance.new("Folder")
    symbolFolder.Name = "MinuteCivResourceSymbols"
    symbolFolder.Parent = workspace
    for i = 1, SYMBOL_MAX do
        local bb = Instance.new("BillboardGui")
        bb.Name = "ResourceSymbol"
        bb.Size = UDim2.fromOffset(24, 20)
        bb.AlwaysOnTop = true
        bb.LightInfluence = 0
        bb.MaxDistance = SYMBOL_DIST
        bb.StudsOffset = Vector3.new(0, 1.1, 0)
        bb.Enabled = false
        local pill = Instance.new("Frame")
        pill.Name = "Pill"
        pill.Size = UDim2.fromScale(1, 1)
        pill.BackgroundColor3 = Color3.fromRGB(12, 18, 30)
        pill.BackgroundTransparency = 0.3
        pill.BorderSizePixel = 0
        pill.Parent = bb
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 10)
        corner.Parent = pill
        local icons = {}
        for j = 1, 3 do
            local img = Instance.new("ImageLabel")
            img.Name = "Icon" .. j
            img.BackgroundTransparency = 1
            img.Position = UDim2.fromOffset(4 + (j - 1) * 18, 2)
            img.Size = UDim2.fromOffset(16, 16)
            img.ScaleType = Enum.ScaleType.Fit
            img.Visible = false
            img.Parent = pill
            icons[j] = img
        end
        bb.Parent = symbolFolder
        symbolPool[i] = { gui = bb, pill = pill, icons = icons }
    end
end

local function refreshResourceSymbols()
    if not resourceSymbolsOn or currentState ~= "Match" then
        for _, slot in ipairs(symbolPool) do slot.gui.Enabled = false end
        return
    end
    ensureSymbolPool()
    local folder = workspace:FindFirstChild("HexGrid")
    local camera = workspace.CurrentCamera
    if not folder or not camera then return end
    local camPos = camera.CFrame.Position
    local candidates = {}
    for _, part in ipairs(folder:GetChildren()) do
        local key = part:GetAttribute("TileKey")
        if key and exploredTiles[key] then
            local dist = (part.Position - camPos).Magnitude
            if dist <= SYMBOL_DIST then
                local res = part:GetAttribute("Resources")
                if type(res) == "string" and res ~= "" then
                    table.insert(candidates, { key = key, part = part, dist = dist, res = res })
                end
            end
        end
    end
    table.sort(candidates, function(a, b) return a.dist < b.dist end)
    for i, slot in ipairs(symbolPool) do
        local c = candidates[i]
        if c then
            local list = splitResources(c.res)
            local n = math.min(#list, 3)
            if n > 0 then
                slot.gui.Size = UDim2.fromOffset(8 + n * 16 + (n - 1) * 2, 20)
                slot.gui.Adornee = c.part
                slot.gui.Parent = c.part
                local inSight = visibleTiles[c.key] == true
                for j = 1, 3 do
                    local img = slot.icons[j]
                    if j <= n then
                        img.Image = RES_ICON_IDS[list[j]] or ""
                        img.ImageTransparency = inSight and 0 or 0.45
                        img.Visible = true
                    else
                        img.Visible = false
                    end
                end
                slot.pill.BackgroundTransparency = inSight and 0.25 or 0.6
                slot.gui.Enabled = true
            else
                slot.gui.Enabled = false
            end
        else
            slot.gui.Enabled = false
        end
    end
end

local badgePool = {}
local tilePartByKey = nil
local BADGE_MAX = 24
local BADGE_DIST = 300

local function ensureBadgePool()
    if #badgePool > 0 then return end
    local folder = Instance.new("Folder")
    folder.Name = "ProdBadges"
    folder.Parent = workspace
    for i = 1, BADGE_MAX do
        local bb = Instance.new("BillboardGui")
        bb.Name = "ProdBadge"
        bb.Size = UDim2.fromOffset(118, 32)
        bb.AlwaysOnTop = true
        bb.LightInfluence = 0
        bb.MaxDistance = BADGE_DIST
        bb.StudsOffset = Vector3.new(0, 5.2, 0)
        bb.Enabled = false
        local pill = Instance.new("Frame")
        pill.Name = "Pill"
        pill.Size = UDim2.fromScale(1, 1)
        pill.BackgroundColor3 = Color3.fromRGB(12, 18, 30)
        pill.BackgroundTransparency = 0.15
        pill.BorderSizePixel = 0
        pill.Parent = bb
        local pc = Instance.new("UICorner")
        pc.CornerRadius = UDim.new(0, 10)
        pc.Parent = pill
        local ps = Instance.new("UIStroke")
        ps.Thickness = 1.5
        ps.Parent = pill
        local iconHolder = Instance.new("Frame")
        iconHolder.Name = "IconHolder"
        iconHolder.BackgroundTransparency = 1
        iconHolder.BorderSizePixel = 0
        iconHolder.Position = UDim2.new(0, 3, 0.5, -13)
        iconHolder.Size = UDim2.new(0, 26, 0, 26)
        iconHolder.Parent = pill
        local label = Instance.new("TextLabel")
        label.Name = "Text"
        label.BackgroundTransparency = 1
        label.Position = UDim2.new(0, 32, 0, 0)
        label.Size = UDim2.new(1, -36, 1, 0)
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Font = F_BOLD
        label.TextSize = 15
        label.TextColor3 = Color3.new(1, 1, 1)
        label.Text = ""
        label.Parent = pill
        bb.Parent = folder
        badgePool[i] = { gui = bb, pill = pill, stroke = ps, label = label, iconHolder = iconHolder }
    end
end

-- Building payout pops: a "+1 GOLD/FOOD/PROD" float rises off the building
-- that just earned a whole unit, at that building's own cadence.
local popPool = {}
local popAcc = {}
local lastPopClock = os.clock()
local POP_MAX = 16

local function ensurePopPool()
    if #popPool > 0 then return end
    local folder = Instance.new("Folder")
    folder.Name = "ProdPops"
    folder.Parent = workspace
    for i = 1, POP_MAX do
        local bb = Instance.new("BillboardGui")
        bb.Name = "ProdPop"
        bb.Size = UDim2.fromOffset(92, 34)
        bb.AlwaysOnTop = true
        bb.LightInfluence = 0
        bb.MaxDistance = BADGE_DIST
        bb.StudsOffset = Vector3.new(0, 6.8, 0)
        bb.Enabled = false
        -- No box: just the resource logo + amount floating over the building.
        local pill = Instance.new("Frame")
        pill.Name = "Pill"
        pill.Size = UDim2.fromScale(1, 1)
        pill.BackgroundTransparency = 1
        pill.BorderSizePixel = 0
        pill.Parent = bb
        local iconHolder = Instance.new("Frame")
        iconHolder.Name = "IconHolder"
        iconHolder.BackgroundTransparency = 1
        iconHolder.BorderSizePixel = 0
        iconHolder.Position = UDim2.new(0, 2, 0.5, -14)
        iconHolder.Size = UDim2.new(0, 28, 0, 28)
        iconHolder.Parent = pill
        local label = Instance.new("TextLabel")
        label.Name = "Text"
        label.BackgroundTransparency = 1
        label.Position = UDim2.new(0, 34, 0, 0)
        label.Size = UDim2.new(1, -36, 1, 0)
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Font = F_BLACK
        label.TextSize = 20
        label.TextColor3 = Color3.new(1, 1, 1)
        label.TextStrokeColor3 = Color3.fromRGB(35, 45, 75)
        label.TextStrokeTransparency = 0.15
        label.Text = ""
        label.Parent = pill
        bb.Parent = folder
        popPool[i] = { gui = bb, label = label, iconHolder = iconHolder, active = false, t0 = 0 }
    end
end

local function spawnPop(part, text, color, resKey)
    ensurePopPool()
    for _, slot in ipairs(popPool) do
        if not slot.active then
            slot.active = true
            slot.t0 = os.clock()
            slot.gui.Adornee = part
            slot.gui.Parent = part
            slot.gui.StudsOffset = Vector3.new(0, 6.8, 0)
            slot.gui.Size = UDim2.fromOffset(92, 34)
            -- Symbol + amount only: strip any resource word from the text.
            local amt = tostring(text):match("%d+%.?%d*") or "1"
            slot.label.Text = "+" .. amt
            slot.label.TextColor3 = Color3.new(1, 1, 1)
            slot.label.TextTransparency = 0
            if slot.iconHolder then
                clearIconHolder(slot.iconHolder)
                makeResIcon(slot.iconHolder, resKey or "Gold", 1, 1, 26)
                slot.iconHolder.Visible = true
            end
            slot.gui.Enabled = true
            return true
        end
    end
    return false
end

local function updateProdPops()
    if #popPool == 0 then return end
    local now = os.clock()
    for _, slot in ipairs(popPool) do
        if slot.active then
            local t = (now - slot.t0) / 1.1
            if t >= 1 then
                slot.active = false
                slot.gui.Enabled = false
            else
                slot.gui.StudsOffset = Vector3.new(0, 6.8 + t * 2.4, 0)
                local grow = 1 + 0.35 * math.sin(t * math.pi)
                slot.gui.Size = UDim2.fromOffset(92 * grow, 34 * grow)
                slot.label.TextTransparency = t < 0.55 and 0 or (t - 0.55) / 0.45
            end
        end
    end
end

refreshProdBadges = function()
    if currentState ~= "Match" or not latestState then
        for _, slot in ipairs(badgePool) do slot.gui.Enabled = false end
        lastPopClock = os.clock()
        return
    end
    ensureBadgePool()
    local nowClock = os.clock()
    local dt = math.min(2, math.max(0, nowClock - lastPopClock))
    lastPopClock = nowClock
    local folder = workspace:FindFirstChild("HexGrid")
    local camera = workspace.CurrentCamera
    if not folder or not camera then return end
    if not tilePartByKey then
        tilePartByKey = {}
        for _, part in ipairs(folder:GetChildren()) do
            local key = part:GetAttribute("TileKey")
            if key then tilePartByKey[key] = part end
        end
    end
    local camPos = camera.CFrame.Position
    local branches = latestState.techBranches or {}
    local function branchMult(branch)
        local info = branches[branch]
        local tier = info and tonumber(info.tier) or 0
        return 1.25 ^ tier
    end
    local capVal = tonumber(latestState.storageCap) or 400
    local candidates = {}
    for _, b in ipairs(latestState.buildingList or {}) do
        if (b.type == "Farm" or b.type == "Market" or b.type == "Workshop") and not b.underConstruction and b.tileKey and visibleTiles[b.tileKey] then
            local part = tilePartByKey[b.tileKey]
            if part then
                local dist = (part.Position - camPos).Magnitude
                if dist <= BADGE_DIST then
                    local levelMult = 1 + 0.5 * math.max(0, (tonumber(b.level) or 1) - 1)
                    local matchMult = b.matchesTile and 1.25 or 1
                    local rate, text, color, popText, field, resKey
                    if b.type == "Farm" then
                        rate = 2 * levelMult * matchMult * branchMult("food")
                        text = "+" .. string.format("%.1f", rate) .. "/min"
                        color = Color3.fromRGB(130, 224, 150)
                        popText = "+1"
                        field = "food"
                        resKey = "Food"
                    elseif b.type == "Market" then
                        rate = 1 * levelMult * matchMult * branchMult("gold")
                        text = "+" .. string.format("%.1f", rate) .. "/min"
                        color = C.goldDeep
                        popText = "+1"
                        field = "gold"
                        resKey = "Gold"
                    else
                        local goldTier = branches.gold and tonumber(branches.gold.tier) or 0
                        rate = 1 * levelMult * matchMult * (goldTier >= 1 and 1.25 or 1)
                        text = "+" .. string.format("%.1f", rate) .. "/min"
                        color = Color3.fromRGB(255, 178, 110)
                        popText = "+1"
                        field = "production"
                        resKey = "Production"
                    end
                    local popped = false
                    if (tonumber(latestState[field]) or 0) < capVal then
                        local acc = (popAcc[b.tileKey] or 0) + rate * dt / 60
                        if acc >= 1 then
                            popped = spawnPop(part, popText, color, resKey)
                            acc -= math.floor(acc)
                        end
                        popAcc[b.tileKey] = acc
                    else
                        popAcc[b.tileKey] = 0
                    end
                    table.insert(candidates, { b = b, part = part, dist = dist, text = text, color = color, popped = popped, resKey = resKey })
                end
            end
        end
    end
    table.sort(candidates, function(a, c) return a.dist < c.dist end)
    -- Rate badges are selection-only: at most the selected building's badge shows.
    local selectedBadgeKey = (selectedKind == "tile") and selectedTileKey or nil
    local badgeCandidates = {}
    for _, cand in ipairs(candidates) do
        if cand.b.tileKey == selectedBadgeKey then table.insert(badgeCandidates, cand) end
    end
    for i, slot in ipairs(badgePool) do
        local cand = badgeCandidates[i]
        if cand then
            slot.gui.Adornee = cand.part
            slot.gui.Parent = cand.part
            slot.label.Text = cand.text
            slot.label.TextColor3 = cand.color
            slot.stroke.Color = cand.color
            if slot.iconHolder and slot.resKey ~= cand.resKey then
                slot.resKey = cand.resKey
                clearIconHolder(slot.iconHolder)
                makeResIcon(slot.iconHolder, cand.resKey or "Gold", 1, 1, 24)
            end
            slot.gui.Size = cand.popped and UDim2.fromOffset(136, 38) or UDim2.fromOffset(118, 32)
            slot.gui.Enabled = true
        else
            slot.gui.Enabled = false
        end
    end
end

local function toggleResourceSymbols()
    resourceSymbolsOn = not resourceSymbolsOn
    UI.resBtn.Text = resourceSymbolsOn and "RES · ON" or "RES · OFF"
    refreshResourceSymbols()
end

local function clearSelection()
    selectedKind = nil
    selectedCityId = nil
    selectedUnitUid = nil
    selectedTileKey = nil
    moveModeUid = nil
    updateSelectionBox()
    refreshContext()
end

-- Snapshot lookup indexes: rebuilt once per snapshot so context/panel refreshes
-- do not rescan the (large) tile list for every lookup.
local stateIndex = { cities = {}, citiesByTile = {}, units = {}, tiles = {}, buildings = {} }

local function rebuildStateIndex(s)
    local cities, citiesByTile, units, tiles, buildings = {}, {}, {}, {}, {}
    for _, c in ipairs((s and s.cityList) or {}) do
        cities[c.id] = c
        if c.tileKey then citiesByTile[c.tileKey] = c end
    end
    for _, u in ipairs((s and s.unitList) or {}) do units[u.uid] = u end
    for _, t in ipairs((s and s.tileList) or {}) do tiles[t.key] = t end
    for _, b in ipairs((s and s.buildingList) or {}) do buildings[b.tileKey] = b end
    stateIndex.cities = cities
    stateIndex.citiesByTile = citiesByTile
    stateIndex.units = units
    stateIndex.tiles = tiles
    stateIndex.buildings = buildings
end

local function cityById(id)
    if not latestState or not id then return nil end
    return stateIndex.cities[id]
end

local function cityByTileKey(tileKey)
    if not latestState or not tileKey then return nil end
    return stateIndex.citiesByTile[tileKey]
end

local function unitByUid(uid)
    if not latestState or not uid then return nil end
    return stateIndex.units[uid]
end

local function tileByKey(tileKey)
    if not latestState or not tileKey then return nil end
    return stateIndex.tiles[tileKey]
end

local function buildingByTileKey(tileKey)
    if not latestState or not tileKey then return nil end
    return stateIndex.buildings[tileKey]
end

refreshMoveHighlights = function()
    local wanted = {}
    local active = currentState == "Match" and not UI.modalLayer.Visible and UI.hudRoot.Visible
        and not movePending and moveModeUid and selectedKind == "unit" and selectedUnitUid == moveModeUid
    if active then
        local unit = unitByUid(moveModeUid)
        if unit and unit.own and unit.reach then
            for _, key in ipairs(unit.reach) do wanted[key] = true end
        else
            active = false
        end
    end
    -- Reuse hex overlays across snapshots: only create/destroy on set changes.
    for key, overlay in pairs(moveHighlightByKey) do
        if not wanted[key] then
            overlay:Destroy()
            moveHighlightByKey[key] = nil
        end
    end
    if active then
        for key in pairs(wanted) do
            if not moveHighlightByKey[key] then
                local overlay = buildHexHighlight(key, Color3.fromRGB(96, 230, 144), 0.48)
                if overlay then
                    overlay.Parent = moveHighlightFolder
                    moveHighlightByKey[key] = overlay
                end
            end
        end
    end
    -- Empty selected tile gets the same hex-shaped overlay in gold.
    local wantSelected = currentState == "Match" and selectedKind == "tile" and selectedTileKey
        and not findBuildingModel(selectedTileKey)
    if tileSelectionHighlight and (not wantSelected or tileSelectionKey ~= selectedTileKey) then
        tileSelectionHighlight:Destroy()
        tileSelectionHighlight = nil
        tileSelectionKey = nil
    end
    if wantSelected and not tileSelectionHighlight then
        local overlay = buildHexHighlight(selectedTileKey, Color3.fromRGB(255, 214, 96), 0.35)
        if overlay then
            overlay.Parent = moveHighlightFolder
            tileSelectionHighlight = overlay
            tileSelectionKey = selectedTileKey
        end
    end
end

local function settlementById(id)
    for _, sset in ipairs((latestState and latestState.settlements) or {}) do
        if sset.id == id then return sset end
    end
    return nil
end

-- Hex layout constants (must match HexMap): pointy-top, odd-r offset rows.
local HEX_SIZE = 7
local HEX_HALF = 24

local function hexFromWorld(x, z)
    local q = (math.sqrt(3) / 3 * x - z / 3) / HEX_SIZE
    local r = (2 / 3 * z) / HEX_SIZE
    local cx, cz = q, r
    local cy = -cx - cz
    local rx, ry, rz = math.floor(cx + 0.5), math.floor(cy + 0.5), math.floor(cz + 0.5)
    local dx, dy, dz = math.abs(rx - cx), math.abs(ry - cy), math.abs(rz - cz)
    if dx > dy and dx > dz then
        rx = -ry - rz
    elseif dy > dz then
        ry = -rx - rz
    else
        rz = -rx - ry
    end
    local row = rz
    local col = rx + math.floor((rz - (rz % 2)) / 2)
    return math.floor(row + 0.5), math.floor(col + 0.5)
end

-- Map a screen-space input ray onto the board plane so clicks in the gap
-- between the inset hex meshes still select the intended tile. InputObject
-- positions use inset-aware screen coordinates, so the ray must be built with
-- ScreenPointToRay (ViewportPointToRay ignores the top-bar inset and shifts
-- every click upward by one or two hex rows).
local TILE_TOP_Y = 0.34
local function hexKeyFromWorld(x, z)
    local row, col = hexFromWorld(x, z)
    if row < -HEX_HALF or row > HEX_HALF - 1 or col < -HEX_HALF or col > HEX_HALF - 1 then return nil end
    return row .. ":" .. col
end

local function tileKeyAtRay(ray)
    if math.abs(ray.Direction.Y) < 1e-4 then return nil end
    local t = (TILE_TOP_Y - ray.Origin.Y) / ray.Direction.Y
    if t <= 0 then return nil end
    local hit = ray.Origin + ray.Direction * t
    return hexKeyFromWorld(hit.X, hit.Z)
end

local function pickAt(screenX, screenY, ignoreUnits)
    local ray = cam:ScreenPointToRay(screenX, screenY)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local filter = { player.Character }
    if ignoreUnits and latestState then
        for _, u in ipairs(latestState.unitList or {}) do
            local m = findUnitModel(u.uid)
            if m then table.insert(filter, m) end
        end
    end
    params.FilterDescendantsInstances = filter
    local result = workspace:Raycast(ray.Origin, ray.Direction * 4000, params)
    local inst = result and result.Instance
    local kind, id = nil, nil
    while inst and inst ~= workspace do
        local uid = inst:GetAttribute("UnitUid")
        if uid then
            kind, id = "unit", uid
            break
        end
        local cid = inst:GetAttribute("CityId")
        if cid then
            kind, id = "city", cid
            break
        end
        local tkey = inst:GetAttribute("TileKey")
        if tkey then
            kind, id = "tile", tkey
            break
        end
        inst = inst.Parent
    end
    if not kind then
        -- Resolve the tile from the board plane under the cursor rather than
        -- the surface point of a chest/decor, so tall props cannot skew the hex.
        local key = tileKeyAtRay(ray)
        if key then kind, id = "tile", key end
    end
    return kind, id
end

local function selectAt(screenX, screenY)
    if not cam then return end
    if movePending then return end
    if moveModeUid then
        -- Movement is tile-exact: resolve the hex under the cursor on the board
        -- plane and ignore unit hitboxes, buildings, chests and decor in the way.
        -- screenX/screenY are InputObject screen coordinates (inset-aware).
        local ray = cam:ScreenPointToRay(screenX, screenY)
        local id = tileKeyAtRay(ray)
        local unit = unitByUid(moveModeUid)
        if id and unit and unit.own and unit.reach then
            for _, key in ipairs(unit.reach) do
                if key == id then
                    moveEvent:FireServer(moveModeUid, id)
                    movePending = true
                    refreshMoveHighlights()
                    return
                end
            end
        end
        -- Not a reachable tile: cancel move mode and fall through so this same
        -- click can still select whatever is under the cursor.
        moveModeUid = nil
        refreshMoveHighlights()
    end
    -- Resolve the unit and the building/city independently (unit models are
    -- excluded from the structure raycast) so neither hides the other when a
    -- unit stands on a building tile.
    local assistUid = screenPickUnit(screenX, screenY, true)
    local kind, id = pickAt(screenX, screenY, true)
    local unit = assistUid and unitByUid(assistUid)
    local structKind, structId = nil, nil
    if kind == "city" then
        structKind, structId = "city", id
    elseif kind == "tile" then
        local city = cityByTileKey(id)
        if city then
            structKind, structId = "city", city.id
        elseif buildingByTileKey(id) then
            structKind, structId = "tile", id
        end
    end
    local sameTile = false
    if unit and structKind then
        local structTileKey = structId
        if structKind == "city" then
            local city = cityById(structId)
            structTileKey = city and city.tileKey or nil
        end
        sameTile = unit.tileKey ~= nil and unit.tileKey == structTileKey
    end
    if assistUid and sameTile then
        -- Both are under the click: alternate between them. The currently
        -- selected one gives way; with neither selected the building/city
        -- wins this click and the next click cycles to the unit.
        local unitSelected = selectedKind == "unit" and selectedUnitUid == assistUid
        local structSelected = (structKind == "city" and selectedKind == "city" and selectedCityId == structId)
            or (structKind == "tile" and selectedKind == "tile" and selectedTileKey == structId)
        if structSelected and not unitSelected then
            selectUnit(assistUid)
        elseif structKind == "city" then
            selectCity(structId)
        else
            selectTile(structId)
        end
        return
    end
    if assistUid then
        -- Cycling form preserves click-again cycling through stacked units.
        selectUnit(screenPickUnit(screenX, screenY) or assistUid)
        return
    end
    if kind == "unit" then
        selectUnit(id)
    elseif kind == "city" then
        selectCity(id)
    elseif kind == "tile" then
        local city = cityByTileKey(id)
        if city then
            selectCity(city.id)
        else
            selectTile(id)
        end
    else
        clearSelection()
    end
end

-- ============ AP / CONTEXT BAR ============


local function hideContextActions()
    UI.actBtn1.Visible = false
    UI.actBtn2.Visible = false
    UI.actBtn3.Visible = false
    UI.actBtn1.Position = UDim2.new(0, 0, 0, 0)
    UI.actBtn1.Size = UDim2.new(0, 225, 0, 44)
    UI.actBtn1.TextWrapped = false
    UI.actBtn1.TextSize = 15
    UI.actBtn2.Position = UDim2.new(0, 237, 0, 0)
    UI.actBtn2.Size = UDim2.new(0, 225, 0, 44)
    UI.actBtn2.TextWrapped = false
    UI.actBtn2.TextSize = 15
    UI.actBtn3.Position = UDim2.new(0, 474, 0, 0)
    UI.actBtn3.Size = UDim2.new(0, 226, 0, 44)
    UI.actBtn3.TextWrapped = false
    UI.actBtn3.TextSize = 15
    UI.queuedBtn.Visible = false
    local defaultX = { settler = 0, scout = 237, warrior = 474 }
    for kind, b in pairs(UI.trainButtons) do
        b.Visible = false
        b.Position = UDim2.new(0, defaultX[kind] or 0, 0, 0)
        b.Size = UDim2.new(0, 224, 0, 44)
        b.TextSize = 15
    end
end

local actionSlotNames = { nil, nil }

local function setActionButton(button, index, text, action, enabled)
    if not text then
        button.Visible = false
        actionSlotNames[index] = nil
        return
    end
    actionSlotNames[index] = action
    button.Text = text
    button.Visible = true
    if button == UI.actBtn1 or button == UI.actBtn2 then
        button.TextWrapped = false
        button.TextSize = 15
    end
    if enabled then
        button.BackgroundColor3 = index == 1 and C.gold or C.navy
        button.TextColor3 = index == 1 and C.textDark or C.gold
        button.Active = true
        button.AutoButtonColor = true
    else
        button.BackgroundColor3 = C.navyDark
        button.TextColor3 = C.textLight
        button.Active = false
        button.AutoButtonColor = false
    end
end


local function shortCostText(cost)
    cost = cost or {}
    local parts = {}
    local f = tonumber(cost.Food or 0) or 0
    local p = tonumber(cost.Production or 0) or 0
    local g = tonumber(cost.Gold or 0) or 0
    if f > 0 then table.insert(parts, fmt(f) .. "F") end
    if p > 0 then table.insert(parts, fmt(p) .. "P") end
    if g > 0 then table.insert(parts, fmt(g) .. "G") end
    if #parts == 0 then return tostring(cost) end
    return table.concat(parts, " · ")
end

local function fullCostText(cost)
    cost = cost or {}
    local parts = {}
    local f = tonumber(cost.Food or 0) or 0
    local p = tonumber(cost.Production or 0) or 0
    local g = tonumber(cost.Gold or 0) or 0
    if f > 0 then table.insert(parts, fmt(f) .. " Food") end
    if p > 0 then table.insert(parts, fmt(p) .. " Prod") end
    if g > 0 then table.insert(parts, fmt(g) .. " Gold") end
    return table.concat(parts, " + ")
end

local function refreshContext()
    local s = latestState
    hideContextActions()
    actionSlotNames[1] = nil
    actionSlotNames[2] = nil
    if not s or currentState ~= "Match" then return end

    if selectedKind == "city" and selectedCityId then
        local city = cityById(selectedCityId)
        if city then
            local title = string.upper(tostring(city.name or "City"))
            if city.isCapital then
                title = "★ " .. title
            end
            local defText = "DEF " .. fmt(city.defense or 0) .. "/" .. fmt(city.maxDefense or 0)
            if city.isOwn then
                UI.ctxTitle.Text = title .. "  ·  YOUR SETTLEMENT  ·  " .. defText
                UI.ctxTitle.TextColor3 = C.goldDeep
                local sset = settlementById(city.settlementId)
                local bl = sset and sset.barracksLevel or 0
                local thLvl = (sset and tonumber(sset.townHallLevel)) or 1
                local hallForLvl = buildingByTileKey(city.tileKey)
                if hallForLvl and hallForLvl.level then thLvl = math.max(thLvl, math.clamp(tonumber(hallForLvl.level) or 1, 1, 3)) end
                local dynamicCap = (sset and tonumber(sset.unitCap)) or tonumber(s.unitCap) or (10 + 20 * math.max(0, thLvl - 1))
                local queueLimit = (sset and tonumber(sset.queueLimit)) or (2 + 2 * thLvl)
                -- Town Hall upgrade button.
                local hall = buildingByTileKey(city.tileKey)
                local hallUpgrade = (hall and hall.upgrade and not hall.underConstruction) and hall.upgrade or nil
                if hallUpgrade then
                    local up = hallUpgrade
                    local label = "UPGRADE TOWN HALL L" .. tostring(up.targetLevel) .. "\n"
                        .. shortCostText(up.cost) .. "  ·  " .. tostring(up.timeText)
                    setActionButton(UI.actBtn1, 1, label, "upgrade", up.canAfford == true)
                    UI.actBtn1.TextWrapped = true
                    UI.actBtn1.TextSize = 14
                    UI.actBtn1.Size = UDim2.new(0, 166, 0, 44)
                elseif hall and hall.underConstruction then
                    UI.ctxLine.Text = "Your Town Hall is upgrading. It will be ready in " .. timeText(hall.remaining or 0) .. "."
                end
                do
                    local queueText = ""
                    local qn = sset and sset.trainQueue and #sset.trainQueue or 0
                    if qn > 0 then
                        local q = sset.trainQueue[1]
                        queueText = " Training " .. tostring(q.name) .. " (ready in " .. timeText(q.remaining or 0) .. ")"
                            .. (qn > 1 and (" (" .. tostring(qn - 1) .. " more queued)") or "") .. "." .. " Queue " .. tostring(qn) .. "/" .. tostring(queueLimit) .. "."
                    end
                    local speedText = bl > 0 and (" Barracks L" .. tostring(bl) .. " makes training " .. tostring(math.floor(0.15 * bl * 100)) .. "% faster.") or " Tip: a Barracks makes training faster!"
                    if not (hall and hall.underConstruction) then
                        UI.ctxLine.Text = "Town Hall L" .. tostring(thLvl) .. " trains units - Units " .. fmt(s.units or 0) .. "/" .. fmt(dynamicCap) .. "." .. queueText .. speedText
                    end
                    local names = { settler = "SETTLER", scout = "SCOUT", warrior = "WARRIOR" }
                    local full = (s.units or 0) + (s.queuedUnits or 0) >= dynamicCap
                    local compactX = { settler = 176, scout = 352, warrior = 528 }
                    for kind, button in pairs(UI.trainButtons) do
                        local cost = s.costs and s.costs[kind]
                        if cost then
                            local afford = (s.food or 0) >= cost.food and (s.production or 0) >= cost.prod and not full
                            button.Text = names[kind] .. " · " .. fmt(cost.food) .. "F " .. fmt(cost.prod) .. "P"
                            button.BackgroundColor3 = afford and C.navy or C.disabled
                            button.TextColor3 = afford and C.gold or C.textMuted
                            button.Active = afford
                            button.AutoButtonColor = afford
                        end
                        button.Visible = true
                        button.Position = UDim2.new(0, compactX[kind] or 0, 0, 0)
                        button.Size = UDim2.new(0, 170, 0, 44)
                        button.TextSize = 15
                    end
                end
                local claimCount = tonumber(city.claimCount) or 0
                local claimCap = tonumber(city.claimCap) or 0
                UI.ctxLine.Text = UI.ctxLine.Text .. " Land " .. fmt(claimCount) .. "/" .. fmt(claimCap) .. ". Next tile in " .. timeText(city.nextExpandIn or 0) .. "."
                if claimCount < claimCap then
                    setActionButton(UI.actBtn2, 2, "EXPAND NOW · " .. fmt(city.expandCost or 0) .. "G", "expand", city.canBuyExpand == true)
                end
            elseif city.isNeutral then
                UI.ctxTitle.Text = title .. "  ·  FREE CITY  ·  " .. defText
                UI.ctxTitle.TextColor3 = C.textDark
                UI.ctxLine.Text = "Free city - it grows, builds and trains guards on its own. Bring a Warrior next to it and use ATTACK to lower its defense to 0, then capture it (with its buildings!)."
            else
                UI.ctxTitle.Text = title .. "  ·  " .. string.upper(tostring(city.ownerName or "RIVAL")) .. " CITY  ·  " .. defText
                UI.ctxTitle.TextColor3 = C.bad
                if city.shielded then
                    UI.ctxLine.Text = "This city is shielded for 24 hours. It cannot be attacked right now."
                else
                    UI.ctxLine.Text = "Rival city. Bring a Warrior next to it and use ATTACK. Only your own cities can train units."
                end
            end
            return
        end
    end

    if selectedKind == "tile" and selectedTileKey then
        local tile = tileByKey(selectedTileKey)
        if not tile then
            local part = findTilePart(selectedTileKey)
            local resStr = part and tostring(part:GetAttribute("Resources") or part:GetAttribute("Resource") or "") or ""
            local resName = resourceText(resStr, true)
            if not exploredTiles[selectedTileKey] then
                UI.ctxTitle.Text = "UNEXPLORED TERRITORY"
                UI.ctxTitle.TextColor3 = C.textMuted
                UI.ctxLine.Text = "Move a unit here to reveal this part of the map."
            else
                UI.ctxTitle.Text = "TILE  ·  " .. resName
                UI.ctxTitle.TextColor3 = C.goldDeep
                local boost = resName ~= "None"
                    and ("Matching " .. resourceText(resStr, false, "/") .. " buildings get +25% output here.")
                    or "No resource bonus on this tile."
                UI.ctxLine.Text = boost .. "\nThis tile is not part of your kingdom yet. Found a settlement nearby to claim it."
            end
            return
        end
        local yieldText = ""
        if tile.yield then
            local bits = {}
            if (tile.yield.food or 0) > 0 then table.insert(bits, "+" .. rateText(tile.yield.food) .. " Food") end
            if (tile.yield.production or 0) > 0 then table.insert(bits, "+" .. rateText(tile.yield.production) .. " Production") end
            if (tile.yield.gold or 0) > 0 then table.insert(bits, "+" .. rateText(tile.yield.gold) .. " Gold") end
            if #bits > 0 then
                    yieldText = "\nLand income: " .. table.concat(bits, ", ") .. " per minute."
                else
                    yieldText = "\nThis land gives no income by itself."
                end
        end
        local b = buildingByTileKey(selectedTileKey)
        if b then
            if b.underConstruction then
                UI.ctxTitle.Text = string.upper(tostring(b.name)) .. "  ·  UNDER CONSTRUCTION"
                UI.ctxTitle.TextColor3 = C.goldDeep
                UI.ctxLine.Text = "This will be ready in " .. timeText(b.remaining or 0) .. ". Your settlement can only build one thing at a time." .. yieldText
                return
            end
            local dmgText = b.damaged and ("\nDamaged: working at 50% for " .. timeText(math.max(0, (b.damagedUntil or 0) - os.time())) .. ".") or ""
            UI.ctxTitle.Text = tostring(b.name or "Building") .. " · Level " .. tostring(b.level) .. "/" .. tostring(b.maxLevel or 3)
            UI.ctxTitle.TextColor3 = C.goldDeep
            UI.ctxLine.Text = tostring(b.desc or "") .. "\nCurrent output: " .. tostring(b.outputText or "") .. (b.matchesTile and " (tile match bonus included)" or "") .. "." .. dmgText .. yieldText
            if b.upgrade then
                local up = b.upgrade
                local label = "UPGRADE TO L" .. tostring(up.targetLevel) .. "\n"
                    .. shortCostText(up.cost) .. "  ·  " .. tostring(up.timeText)
                setActionButton(UI.actBtn1, 1, label, "upgrade", up.canAfford == true)
                UI.actBtn1.TextWrapped = true
                UI.actBtn1.TextSize = 15
            end
            return
        end
        if tile.underConstruction then
            local sset = settlementById(tile.settlementId)
            local job = sset and sset.buildJob
            local nm = (job and job.name) or tile.constructionType or "Building"
            UI.ctxTitle.Text = string.upper(tostring(nm)) .. "  ·  UNDER CONSTRUCTION"
            UI.ctxTitle.TextColor3 = C.goldDeep
            UI.ctxLine.Text = "This will be ready in " .. timeText(job and job.remaining or 0) .. ". Your settlement can only build one thing at a time." .. yieldText
            return
        end
        UI.ctxTitle.Text = "EMPTY TILE  ·  " .. resourceText(tile.resources or tile.resource, true)
            .. (#splitResources(tile.resources or tile.resource) > 1 and " RESOURCES" or " RESOURCE")
        UI.ctxTitle.TextColor3 = C.goldDeep
        UI.ctxLine.Text = "You can build a Farm, Workshop, Market, Barracks, Library, Storehouse or Watchtower here.\nMatching tiles give +25% output." .. yieldText
        setActionButton(UI.actBtn1, 1, "BUILD HERE", "build", true)
        return
    end

    if selectedKind == "unit" and selectedUnitUid then
        local unit = unitByUid(selectedUnitUid)
        if not unit then
            UI.ctxTitle.Text = "UNIT"
            UI.ctxTitle.TextColor3 = C.bad
            UI.ctxLine.Text = "This unit is no longer on the map."
            return
        end
        if not unit.own then
            UI.ctxTitle.Text = string.upper(tostring(unit.kind or "UNIT")) .. "  ·  " .. string.upper(tostring(unit.ownerName or "RIVAL")) .. "  ·  HP " .. fmt(unit.hp) .. "/" .. fmt(unit.maxHp)
            UI.ctxTitle.TextColor3 = C.bad
            UI.ctxLine.Text = "This unit belongs to a rival. You can only give orders to your own units."
            return
        end
        local kindName = string.upper(tostring(unit.kind or "UNIT"))
        local rest = tonumber(unit.restLeft) or 0
        local ready = rest <= 0
        UI.ctxTitle.Text = kindName .. "  ·  HP " .. fmt(unit.hp) .. "/" .. fmt(unit.maxHp) .. "  ·  " .. fmt(unit.moves or 0) .. " MOVES"
            .. (ready and "" or ("  ·  READY IN " .. tostring(math.ceil(rest)) .. "s"))
        UI.ctxTitle.TextColor3 = C.goldDeep
        if unit.kind == "settler" then
            if unit.canSettleHere then
                UI.ctxLine.Text = "You can found a new settlement on this tile."
                setActionButton(UI.actBtn1, 1, ready and "SETTLE" or ("READY IN " .. tostring(math.ceil(rest)) .. "s"), "settle", ready)
            else
                UI.ctxLine.Text = "You cannot settle here. This tile is too close to a city or blocked. Move to a clearer tile first."
                setActionButton(UI.actBtn1, 1, "CANNOT SETTLE HERE", "settle", false)
            end
        elseif unit.kind == "scout" then
            UI.ctxLine.Text = "Tap a highlighted tile to move. Scouts can see 3 tiles around them and open chests they land on. Scouts cannot fight."
        elseif unit.kind == "warrior" then
            if unit.attackTarget then
                UI.ctxLine.Text = "An enemy is right next to you. Use ATTACK to strike it. Cities are captured when their defense reaches 0."
                setActionButton(UI.actBtn1, 1, ready and "ATTACK" or ("READY IN " .. tostring(math.ceil(rest)) .. "s"), "combat", ready)
            else
                UI.ctxLine.Text = "Tap a highlighted tile to move. ATTACK becomes available when you are next to an enemy."
                setActionButton(UI.actBtn1, 1, "MOVE NEXT TO A TARGET", "combat", false)
            end
        else
            UI.ctxLine.Text = "This unit has no available actions."
        end
        if movePending then
            setActionButton(UI.actBtn3, 3, "MOVING...", "move", false)
        elseif moveModeUid == unit.uid then
            UI.ctxLine.Text = "Tap a highlighted tile to move up to " .. fmt(unit.moves or 0) .. " tiles."
            setActionButton(UI.actBtn3, 3, "CANCEL MOVE", "move", true)
        else
            setActionButton(UI.actBtn3, 3, "MOVE", "move", ready)
        end
        UI.ctxLine.Text = UI.ctxLine.Text .. "\nTile " .. tostring(unit.tileKey) .. "."
        return
    end

    UI.ctxTitle.Text = "COMMAND"
    UI.ctxTitle.TextColor3 = C.goldDeep
    UI.ctxLine.Text = "Tap your land to build or upgrade. Tap your settlement to train units. Tap a unit to move it."
end

-- ============ BUILD PANEL ============
local function refreshBuildPanel()
    local s = latestState
    local tileKey = UI.buildPanel:GetAttribute("TileKey")
    if not s or not tileKey then return end
    local tile = tileByKey(tileKey)
    local resStr = tile and tostring(tile.resources or tile.resource or "") or ""
    local resName = resourceText(resStr, true)
    UI.buildHeaderRight.Text = "TILE " .. resName
    UI.buildSubLabel.Text = "Tile " .. tostring(tileKey) .. "  ·  " .. (resName ~= "None" and ("Matching " .. resourceText(resStr, false, "/") .. " buildings get +25% output.") or "No resource bonus on this tile.")
    local options = {}
    for _, o in ipairs(s.buildOptions or {}) do
        options[o.type] = o
    end
    for _, row in ipairs(UI.buildRows) do
        local o = options[row.type]
        if o then
            local copies = tonumber(o.ownedCount) or 0
            row.name.Text = tostring(o.name) .. (copies > 0 and ("  (owned " .. tostring(copies) .. ")") or "")
            row.desc.Text = tostring(o.desc or "") .. "  |  " .. tostring(o.outputText or "")
            local fullCost = fullCostText(o.cost)
            row.cost.Text = fullCost ~= "" and fullCost or tostring(o.costText or "")
            row.time.Text = "Time " .. tostring(o.timeText or "")
            if o.canAfford then
                row.btn.BackgroundColor3 = C.navy
                row.btn.TextColor3 = C.gold
                row.btn.Active = true
                row.btn.AutoButtonColor = true
                row.btn.Text = "BUILD"
            else
                row.btn.BackgroundColor3 = C.navyDark
                row.btn.TextColor3 = C.textLight
                row.btn.Active = false
                row.btn.AutoButtonColor = false
                row.btn.Text = "NEED RES"
            end
            row.row.Visible = true
        else
            row.row.Visible = false
        end
    end
end

local function openBuildPanel(tileKey)
    if not latestState or not tileKey then return end
    UI.buildPanel:SetAttribute("TileKey", tileKey)
    refreshBuildPanel()
    openPanel(UI.buildPanel)
end

local function requestBuildFromPanel(btype)
    local state = latestState
    local tileKey = UI.buildPanel:GetAttribute("TileKey")
    if not state or not tileKey then return end
    local option = nil
    for _, o in ipairs(state.buildOptions or {}) do
        if o.type == btype then option = o break end
    end
    if option and not option.canAfford then
        setFeedback("Not enough resources for " .. tostring(option.name) .. " (" .. tostring(option.costText) .. ")")
        return
    end
    buildEvent:FireServer("build", tileKey, btype)
    closeOverlay(UI.buildPanel)
end

-- ============ LOBBY ============
local function refreshLobby(p)
    if not p then return end
    coinsLabel.Text = fmt(p.coins)
    shardsLabel.Text = fmt(p.shards)
    pityLabel.Text = fmt(p.pity) .. "/" .. fmt(p.pityLimit)
    local active = p.active and p.leaders and p.leaders[p.active] or nil
    if active then
        activeName.Text = tostring(active.name)
        activeRarity.Text = string.upper(tostring(active.rarity))
        activeRarity.TextColor3 = RARITY_DARK[active.rarity] or C.textMuted
        activePassive.Text = "Passive: " .. tostring(active.passive)
        activeUlt.Text = "Ultimate: " .. tostring(active.ultimate) .. " (" .. fmt(active.energyCost) .. " Energy)\n" .. tostring(active.ultimateDesc)
    else
        activeName.Text = "No Starter"
        activeRarity.Text = "-"
        activeRarity.TextColor3 = C.textMuted
        activePassive.Text = "A random Common starter is assigned when your kingdom is founded."
        activeUlt.Text = ""
    end

    for _, child in ipairs(grid:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end

    local ids = {}
    if p.leaders then
        for id in pairs(p.leaders) do
            table.insert(ids, id)
        end
    end
    local order = { Common = 1, Rare = 2, Epic = 3, Mythic = 4 }
    table.sort(ids, function(a, b)
        local da = p.leaders[a]
        local db = p.leaders[b]
        local oa = order[da.rarity] or 9
        local ob = order[db.rarity] or 9
        if oa ~= ob then return oa < ob end
        return da.name < db.name
    end)

    local ownedCount = 0
    for i, id in ipairs(ids) do
        local data = p.leaders[id]
        local owned = p.owned and p.owned[id] == true
        if owned then ownedCount += 1 end
        local isActive = p.active == id
        local rc = RARITY_DARK[data.rarity] or C.textMuted
        local card = new("TextButton", {
            Text = "",
            BackgroundColor3 = isActive and Color3.fromRGB(252, 244, 220) or (owned and C.paper or C.paperDark),
            BorderSizePixel = 0,
            AutoButtonColor = owned,
            Active = owned,
            Position = UDim2.new(0, (i - 1) * 160, 0, 0),
            Size = UDim2.new(0, 152, 0, 112),
            ClipsDescendants = true,
        }, grid)
        corner(card, 9)
        stroke(card, isActive and C.gold or rc, isActive and 2.5 or (owned and 1.2 or 0.8), isActive and 0 or (owned and 0.25 or 0.55))
        new("Frame", { BackgroundColor3 = rc, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 0, 4) }, card)
        mkLabel(card, tostring(data.name), 18, owned and C.textDark or C.textMuted, UDim2.new(0, 10, 0, 12), UDim2.new(1, -20, 0, 22), Enum.TextXAlignment.Left, F_BOLD)
        mkLabel(card, string.upper(tostring(data.rarity)), 12, rc, UDim2.new(0, 10, 0, 36), UDim2.new(1, -20, 0, 16), Enum.TextXAlignment.Left, F_BOLD)
        mkLabel(card, isActive and "ACTIVE" or (owned and "Owned" or "Locked"), 15, isActive and C.goldDeep or (owned and C.good or C.textMuted), UDim2.new(0, 10, 0, 68), UDim2.new(1, -20, 0, 20), Enum.TextXAlignment.Left, F_BOLD)
        if owned then
            card.MouseButton1Click:Connect(function()
                selectLeaderEvent:FireServer(id)
            end)
        end
    end
    collectionCount.Text = ownedCount .. "/" .. #ids
end

-- ============ MATCH UPDATES ============
local function updateSpyMarkers(active)
    local chestsFolder = workspace:FindFirstChild("Chests")
    if not chestsFolder then return end
    for _, chest in ipairs(chestsFolder:GetChildren()) do
        local target = chest:IsA("Model") and (chest.PrimaryPart or chest:FindFirstChildWhichIsA("BasePart")) or nil
        local chestKey = chest:GetAttribute("TileKey")
        local chestVisible = chestKey and exploredTiles[chestKey] == true
        if target then
            local marker = target:FindFirstChild("SpyMarker")
            if active and chestVisible and not marker then
                local bb = Instance.new("BillboardGui")
                bb.Name = "SpyMarker"
                bb.Size = UDim2.new(0, 84, 0, 24)
                bb.StudsOffset = Vector3.new(0, 4, 0)
                bb.AlwaysOnTop = true
                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1, 0, 1, 0)
                lbl.BackgroundTransparency = 1
                lbl.Text = "CHEST"
                lbl.Font = F_BOLD
                lbl.TextSize = 12
                lbl.TextColor3 = C.gold
                lbl.TextStrokeColor3 = C.navyDark
                lbl.TextStrokeTransparency = 0
                lbl.Parent = bb
                bb.Parent = target
            elseif marker and (not active or not chestVisible) then
                marker:Destroy()
            end
        end
    end
end

local function updateMatch(s)
    if not s then return end
    latestState = s
    rebuildStateIndex(s)
    if s.explored then
        exploredTiles = {}
        for _, key in ipairs(s.explored) do exploredTiles[key] = true end
    end
    if s.exploredNew then
        for _, key in ipairs(s.exploredNew) do exploredTiles[key] = true end
    end
    if s.visible then
        visibleTiles = {}
        for _, key in ipairs(s.visible) do visibleTiles[key] = true end
    end
    applyFog()
    refreshChestVisibility()
    refreshFogVisibility()
    if s.lastChest and s.lastChest.at and s.lastChest.at ~= lastChestSeenAt then
        local firstSeen = lastChestSeenAt ~= nil
        lastChestSeenAt = s.lastChest.at
        if firstSeen and s.lastChest.tileKey and tilePartByKey and tilePartByKey[s.lastChest.tileKey] then
            local resName = tostring(s.lastChest.res or "Gold")
            local resColor = (RES_META[resName] and RES_META[resName].color) or C.gold
            spawnPop(tilePartByKey[s.lastChest.tileKey], "+" .. tostring(s.lastChest.gained or 0), resColor, resName)
            task.delay(0.35, function()
                if tilePartByKey and spawnPop and tilePartByKey[s.lastChest.tileKey] then
                    spawnPop(tilePartByKey[s.lastChest.tileKey], "+" .. tostring(s.lastChest.tokens or 0), C.tokenLight, "Tokens")
                end
            end)
        end
    end
    refreshResourceSymbols()
    refreshProdBadges()
    refreshCityPlates()
    movePending = false
    -- Move mode lasts only while the selected unit is ready (not resting).
    if moveModeUid then
        local modeUnit = unitByUid(moveModeUid)
        if not modeUnit or not modeUnit.own or (tonumber(modeUnit.restLeft) or 0) > 0 then
            moveModeUid = nil
        end
    end
    if selectedKind == "unit" and selectedUnitUid and not unitByUid(selectedUnitUid) then
        selectedKind = nil
        selectedUnitUid = nil
        updateSelectionBox()
    end

    local y = s.yields or { food = 0, production = 0, gold = 0, research = 0 }
    resGoldLabel.Text = fmt(s.gold)
    resGoldRate.Text = "+" .. rateText(y.gold) .. "/min"
    resFoodLabel.Text = fmt(s.food)
    resFoodRate.Text = "+" .. rateText(y.food) .. "/min"
    resProdLabel.Text = fmt(s.production)
    resProdRate.Text = "+" .. rateText(y.production) .. "/min"
    resResearchLabel.Text = fmt(s.researchPoints or 0)
    resResearchRate.Text = "+" .. rateText(y.research) .. "/min"
    resEnergyLabel.Text = fmt(s.energy)
    resEnergyRate.Text = "/" .. fmt(s.energyMax or 100) .. " MAX"

    local rpNow = math.floor(tonumber(s.researchPoints) or 0)
    local anyAffordable = false
    for _, t in ipairs(s.techs or {}) do
        if not t.done and t.unlocked and rpNow >= (tonumber(t.required) or 1) then
            anyAffordable = true
            break
        end
    end
    UI.techBtn.BackgroundColor3 = anyAffordable and C.gold or C.navy
    UI.techBtn.TextColor3 = anyAffordable and C.navyDark or C.gold
    UI.techBtn.Text = "UPGRADES"
    UI.prophecyBtn.Text = "MIRROR " .. fmt(s.tokens or 0)

    updateSpyMarkers(s.spy == true)
    if UI.worldPanel.Visible then updateWorldPanel(s) end
    if UI.empirePanel.Visible then updateEmpirePanel(s) end
    if UI.techPanel.Visible then updateTechPanel(s) end
    if UI.prophecyPanel.Visible then updateMirrorPanel(s) end
    if UI.buildPanel.Visible then refreshBuildPanel() end
    refreshContext()
    updateSelectionBox()

    if s.feedback and s.feedback ~= "" then
        setFeedback(s.feedback, 2)
    elseif s.events and #s.events > 0 then
        setFeedback(s.events[#s.events], 5)
    end
end

local function updateWorldPanel(s)
    if not s then return end
    local y = s.yields or {}
    local names = {}
    for _, sset in ipairs(s.settlements or {}) do
        table.insert(names, (sset.isCapital and "★ " or "") .. tostring(sset.name))
    end
    UI.worldKingdomLabel.Text = fmt(s.settlementCount or s.cities or 0) .. "/" .. fmt(s.maxSettlements or 3) .. " settlements · "
        .. fmt(s.tiles or 0) .. " tiles · " .. fmt(s.techCount or 0) .. "/" .. fmt(s.techMax or 9) .. " upgrades"
        .. (#names > 0 and ("\n" .. table.concat(names, ", ")) or "\nNo settlements yet - move a Settler and tap SETTLE.")
    if s.shielded then
        UI.worldShieldLabel.Text = "Active for " .. timeText(s.shieldLeft or 0) .. ". Rivals cannot attack you. Attacking breaks your shield."
    else
        UI.worldShieldLabel.Text = "Off - rivals can attack your cities. Leaving the world starts a 24h shield."
    end
    UI.worldIncomeLabel.Text = "Food +" .. rateText(y.food) .. "/min · Production +" .. rateText(y.production) .. "/min\n"
        .. "Gold +" .. rateText(y.gold) .. "/min · Research +" .. rateText(y.research) .. "/min\n"
        .. "Storage cap " .. fmt(s.storageCap or 400) .. " each"
    local timerParts = {}
    if (s.respawnLeft or 0) > 0 then
        table.insert(timerParts, "Free Settler in " .. timeText(s.respawnLeft))
    end
    for _, sset in ipairs(s.settlements or {}) do
        if sset.buildJob then
            table.insert(timerParts, tostring(sset.name) .. ": " .. tostring(sset.buildJob.name) .. " L" .. tostring(sset.buildJob.targetLevel) .. " in " .. timeText(sset.buildJob.remaining or 0))
        end
        if sset.trainQueue and #sset.trainQueue > 0 then
            local q = sset.trainQueue[1]
            table.insert(timerParts, tostring(sset.name) .. ": training " .. tostring(q.name) .. " in " .. timeText(q.remaining or 0))
        end
    end
    UI.worldTimersLabel.Text = #timerParts > 0 and table.concat(timerParts, " · ") or "Nothing building right now."
    local lines = {}
    for _, r in ipairs(s.rivals or {}) do
        local status = r.offline and "offline · shielded" or (r.shielded and "shielded" or "online")
        table.insert(lines, tostring(r.name) .. " - " .. fmt(r.cities) .. " settlements [" .. status .. "]")
    end
    UI.worldRivalsLabel.Text = #lines > 0 and table.concat(lines, "\n") or "No rival kingdoms here yet."
end

local function updateEmpirePanel(s)
    if not s then return end
    local y = s.yields or {}
    UI.empireFood.Text = "Food " .. fmt(s.food) .. "  ·  +" .. rateText(y.food) .. "/min"
    UI.empireProd.Text = "Production " .. fmt(s.production) .. "  ·  +" .. rateText(y.production) .. "/min"
    UI.empireGold.Text = "Gold " .. fmt(s.gold) .. "  ·  +" .. rateText(y.gold) .. "/min"
    UI.empireResearch.Text = "Research " .. fmt(s.researchPoints or 0) .. "  ·  +" .. rateText(y.research) .. "/min"
    UI.empireStorage.Text = "Storage cap " .. fmt(s.storageCap or 400) .. " each"
    UI.empireMintBtn.Text = "MINT 10 GOLD -> 5 COINS"
    local energy = s.energy or 0
    local energyMax = s.energyMax or 100
    UI.empireEnergyTop.Text = "ENERGY " .. fmt(energy) .. "/" .. fmt(energyMax)
    UI.empireEnergyFill.Size = UDim2.new(math.clamp(energy / math.max(1, energyMax), 0, 1), 0, 1, 0)
    local legacy = tonumber(s.legacyPoints) or 0
    local prestigeGain = tonumber(s.prestigeGain) or 0
    if UI.empireLegacyBtn and not prestigeArmed then
        if prestigeGain > 0 then
            UI.empireLegacyBtn.Text = "PRESTIGE · +" .. prestigeGain .. " LEGACY"
            UI.empireLegacyBtn.Active = true
            UI.empireLegacyBtn.AutoButtonColor = true
        else
            UI.empireLegacyBtn.Text = "PRESTIGE · NEED " .. fmt(s.prestigeMin or 500) .. " GOLD EARNED"
            UI.empireLegacyBtn.Active = false
            UI.empireLegacyBtn.AutoButtonColor = false
        end
    end
    UI.empirePrestigeHint.Text = "Legacy " .. fmt(legacy) .. " · income x" .. string.format("%.2f", tonumber(s.legacyMult) or 1)
        .. ". Prestige restarts your kingdom stronger."
    for i, card in ipairs(UI.empireCards) do
        local c = s.chars and s.chars[i] or nil
        if c and not c.empty then
            card.name.Text = tostring(c.name)
            card.name.TextColor3 = C.textDark
            card.rarity.Text = string.upper(tostring(c.rarity)) .. " " .. string.upper(card.slot)
            card.rarity.TextColor3 = RARITY_DARK[c.rarity] or C.textMuted
            card.passive.Text = tostring(c.passive)
            card.passive.TextColor3 = C.textMuted
            card.ult.Text = tostring(c.ultimate) .. ": " .. tostring(c.ultimateDesc)
            card.ult.TextColor3 = C.goldDeep
            local cost = tonumber(c.cost) or 40
            local ready = c.ready == true
            card.cast.Visible = true
            card.cost.Text = fmt(cost) .. " Energy"
            if ready then
                card.cast.Text = "CAST · " .. fmt(cost)
                card.cast.BackgroundColor3 = C.gold
                card.cast.TextColor3 = C.textDark
            else
                card.cast.Text = "NEED " .. fmt(math.max(0, cost - energy))
                card.cast.BackgroundColor3 = C.paperDarker
                card.cast.TextColor3 = C.textMuted
            end
            card.cast.Active = ready
            card.cast.AutoButtonColor = ready
        else
            card.name.Text = "Empty Slot"
            card.name.TextColor3 = C.textMuted
            card.rarity.Text = string.upper(card.slot)
            card.rarity.TextColor3 = C.textMuted
            card.passive.Text = card.slot == "starter" and "Your starter hero." or "Recruit at the Mirror."
            card.passive.TextColor3 = C.textMuted
            card.ult.Text = ""
            card.cast.Visible = false
            card.cost.Text = ""
        end
    end
end

local function refreshTechSelection()
    if latestState then updateTechPanel(latestState) end
end

local function updateTechPanel(s)
    if not s or not s.techs or not techTree then return end
    local y = s.yields or {}
    local rp = math.floor(tonumber(s.researchPoints) or 0)
    local rate = tonumber(y.research) or 0
    UI.techCountLabel.Text = fmt(rp) .. " RP  ·  +" .. rateText(rate) .. " RP/min"
    local byId = {}
    for _, t in ipairs(s.techs) do byId[t.id] = t end

    local chains = {
        food = { "agriculture", "irrigation", "harvest" },
        gold = { "trade", "minting", "bazaar" },
        army = { "military", "fortification", "logistics" },
    }
    local lanesUI = {
        food = { title = "Farm", accent = Color3.fromRGB(130, 198, 118) },
        gold = { title = "Market", accent = C.gold },
        army = { title = "Barracks", accent = Color3.fromRGB(232, 116, 102) },
    }
    local LOCKED_TEXT = Color3.fromRGB(190, 200, 208)
    local SOFT_TEXT = Color3.fromRGB(166, 178, 190)
    local DIM_TEXT = Color3.fromRGB(154, 168, 180)
    local LINK_OFF = Color3.fromRGB(72, 92, 110)

    if not techTree.selected or not byId[techTree.selected] then
        techTree.selected = nil
        for _, t in ipairs(s.techs) do
            if not t.done and t.unlocked then techTree.selected = t.id break end
        end
        if not techTree.selected then
            for _, t in ipairs(s.techs) do
                if not t.done then techTree.selected = t.id break end
            end
        end
        if not techTree.selected then
            for _, t in ipairs(s.techs) do techTree.selected = t.id break end
        end
    end

    local anyAffordable = false
    for _, t in ipairs(s.techs) do
        local nd = techTree.nodes[t.id]
        if nd then
            local laneUI = lanesUI[nd.branch]
            local accent = laneUI and laneUI.accent or C.gold
            local chain = chains[nd.branch] or {}
            local cost = math.max(1, tonumber(t.required) or 1)
            local done = t.done == true
            local unlocked = t.unlocked == true
            local affordable = rp >= cost
            local prevT = nd.tier > 1 and byId[chain[nd.tier - 1]] or nil
            local nextT = nd.tier < #chain and byId[chain[nd.tier + 1]] or nil
            if unlocked and not done and affordable then anyAffordable = true end

            nd.nameL.Text = tostring(t.name or "Upgrade")
            nd.descL.Text = tostring(t.desc or "")
            nd.tierL.Text = "TIER " .. tostring(nd.tier)
            nd.tierL.TextColor3 = accent

            if done then
                nd.stateL.Text = "✓ OWNED"
                nd.stateL.TextColor3 = C.goodLight
                nd.nameL.TextColor3 = C.textLight
                nd.descL.TextColor3 = C.textLight
                nd.footL.Text = nextT and ("Next: " .. tostring(nextT.name)) or "Branch complete"
                nd.footL.TextColor3 = accent
                nd.node.BackgroundColor3 = Color3.fromRGB(30, 52, 66)
                nd.stroke.Color = accent
                nd.stroke.Thickness = 2.5
                nd.stroke.Transparency = 0
                nd.topBar.Visible = true
            elseif unlocked then
                nd.stateL.Text = affordable and ("READY · " .. fmt(cost) .. " RP") or (fmt(cost) .. " RP")
                nd.stateL.TextColor3 = affordable and C.gold or C.textLight
                nd.nameL.TextColor3 = C.textLight
                nd.descL.TextColor3 = C.textLight
                nd.footL.Text = nextT and ("Then: " .. tostring(nextT.name)) or "Final tier in this branch"
                nd.footL.TextColor3 = DIM_TEXT
                nd.node.BackgroundColor3 = Color3.fromRGB(38, 60, 82)
                nd.stroke.Color = accent
                nd.stroke.Thickness = 2
                nd.stroke.Transparency = 0.1
                nd.topBar.Visible = true
            else
                nd.stateL.Text = "LOCKED"
                nd.stateL.TextColor3 = DIM_TEXT
                nd.nameL.TextColor3 = LOCKED_TEXT
                nd.descL.TextColor3 = SOFT_TEXT
                nd.footL.Text = prevT and ("First buy " .. tostring(prevT.name)) or "Locked"
                nd.footL.TextColor3 = DIM_TEXT
                nd.node.BackgroundColor3 = Color3.fromRGB(20, 34, 48)
                nd.stroke.Color = LINK_OFF
                nd.stroke.Thickness = 1.5
                nd.stroke.Transparency = 0.25
                nd.topBar.Visible = false
            end

            if techTree.selected == t.id then
                nd.stroke.Color = C.textLight
                nd.stroke.Thickness = 3
                nd.stroke.Transparency = 0
                nd.footL.Text = "▶ " .. nd.footL.Text
                nd.footL.TextColor3 = C.gold
            end
        end
    end

    for branch, links in pairs(techTree.links) do
        local accent = (lanesUI[branch] and lanesUI[branch].accent) or C.gold
        local chain = chains[branch] or {}
        for tier, link in pairs(links) do
            local srcT = byId[chain[tier]]
            local col = (srcT and srcT.done == true) and accent or LINK_OFF
            link.bar.BackgroundColor3 = col
            link.tip.BackgroundColor3 = col
        end
    end

    for branch, lane in pairs(techTree.lanes) do
        local doneCount = 0
        for _, id in ipairs(chains[branch] or {}) do
            if byId[id] and byId[id].done then doneCount += 1 end
        end
        lane.level.Text = "Level " .. fmt(doneCount) .. "/3"
        if branch == "food" or branch == "gold" then
            local info = s.techBranches and s.techBranches[branch]
            local pct = info and tonumber(info.bonusPct) or math.floor(((1.25 ^ doneCount) - 1) * 100 + 0.5)
            lane.summary.Text = "Bonus +" .. fmt(pct) .. "%"
        else
            lane.summary.Text = doneCount >= 3 and "Fully upgraded" or ("Upgrades " .. fmt(doneCount) .. "/3")
        end
    end

    local sel = techTree.selected and byId[techTree.selected] or nil
    local selNode = techTree.selected and techTree.nodes[techTree.selected] or nil
    if sel and selNode then
        local laneUI = lanesUI[selNode.branch] or lanesUI.food
        local chain = chains[selNode.branch] or {}
        local cost = math.max(1, tonumber(sel.required) or 1)
        local nextT = selNode.tier < #chain and byId[chain[selNode.tier + 1]] or nil
        local prevT = selNode.tier > 1 and byId[chain[selNode.tier - 1]] or nil
        UI.techDetailStroke.Color = laneUI.accent
        UI.techDetailKicker.Text = string.upper(laneUI.title) .. " TREE  ·  TIER " .. tostring(selNode.tier) .. " OF 3"
        UI.techDetailKicker.TextColor3 = laneUI.accent
        UI.techDetailName.Text = tostring(sel.name or "Upgrade")
        local desc = tostring(sel.desc or "")
        if sel.done then
            if nextT then
                desc = desc .. "\nOwned. Next in this branch: " .. tostring(nextT.name) .. " (" .. fmt(nextT.required or 0) .. " RP)."
            else
                desc = desc .. "\nOwned. This branch is complete."
            end
        elseif sel.unlocked then
            desc = desc .. "\nCost " .. fmt(cost) .. " RP."
            if nextT then desc = desc .. " Leads to " .. tostring(nextT.name) .. " (" .. fmt(nextT.required or 0) .. " RP)." end
        else
            desc = desc .. "\nLocked. Buy " .. tostring(prevT and prevT.name or "the previous tier") .. " first."
        end
        UI.techDetailDesc.Text = desc
        local btn = UI.techDetailBtn
        techTree.buyReady = false
        if sel.done then
            btn.Text = nextT and "OWNED ✓" or "BRANCH MAXED ✓"
            btn.BackgroundColor3 = C.navyDark
            btn.TextColor3 = C.goodLight
            btn.Active = false
            btn.AutoButtonColor = false
            UI.techDetailCost.TextColor3 = C.gold
            UI.techDetailCost.Text = nextT and ("Next: " .. tostring(nextT.name) .. " · " .. fmt(nextT.required or 0) .. " RP") or "All tiers in this branch are owned"
        elseif not sel.unlocked then
            btn.Text = "LOCKED"
            btn.BackgroundColor3 = C.navyDark
            btn.TextColor3 = C.textLightMuted
            btn.Active = false
            btn.AutoButtonColor = false
            UI.techDetailCost.TextColor3 = C.textLightMuted
            UI.techDetailCost.Text = "Buy " .. tostring(prevT and prevT.name or "the previous tier") .. " first"
        elseif rp >= cost then
            btn.Text = "UPGRADE · " .. fmt(cost) .. " RP"
            btn.BackgroundColor3 = C.gold
            btn.TextColor3 = C.navyDark
            btn.Active = true
            btn.AutoButtonColor = true
            techTree.buyReady = true
            UI.techDetailCost.TextColor3 = C.gold
            UI.techDetailCost.Text = "You have " .. fmt(rp) .. " RP  ·  You can afford this"
        else
            btn.Text = "NEED " .. fmt(cost) .. " RP · HAVE " .. fmt(rp)
            btn.BackgroundColor3 = C.navyDark
            btn.TextColor3 = C.textLight
            btn.Active = false
            btn.AutoButtonColor = false
            UI.techDetailCost.TextColor3 = C.textLight
            UI.techDetailCost.Text = "You have " .. fmt(rp) .. " RP  ·  " .. fmt(math.max(0, cost - rp)) .. " more RP needed"
        end
    end

    UI.techRateLabel.Text = "Income: +" .. rateText(rate) .. " RP/min (passive income + Libraries)  ·  You have " .. fmt(rp) .. " RP"
    if UI.techBtn then
        UI.techBtn.BackgroundColor3 = anyAffordable and C.gold or C.navy
        UI.techBtn.TextColor3 = anyAffordable and C.navyDark or C.gold
        UI.techBtn.Text = "UPGRADES"
    end
end

local function updateMirrorPanel(s)
    if not s then return end
    UI.tokenLabel.Text = fmt(s.tokens or 0) .. " TOKENS"
    local m = s.mirror or {}
    local midCost = m.midCost or 20
    local endCost = m.endgameCost or 40
    local midFilled = m.midFilled == true
    local endFilled = m.endgameFilled == true
    local midCd = tonumber(m.midCooldown) or 0
    local endCd = tonumber(m.endgameCooldown) or 0
    local tokens = s.tokens or 0
    local function label(prefix, filled, cd, cost)
        if filled then return prefix .. " HERO CLAIMED" end
        if cd > 0 then return prefix .. " REOPENS IN " .. timeText(cd) end
        return "PULL · " .. fmt(cost)
    end
    UI.midBtn.Text = label("MID", midFilled, midCd, midCost)
    UI.endgameBtn.Text = label("ENDGAME", endFilled, endCd, endCost)
    local function styleBtn(b, disabled, enough)
        if disabled or not enough then
            b.BackgroundColor3 = C.paperDarker
            b.TextColor3 = C.textMuted
            b.Active = false
            b.AutoButtonColor = false
        else
            b.BackgroundColor3 = C.gold
            b.TextColor3 = C.textDark
            b.Active = true
            b.AutoButtonColor = true
        end
    end
    styleBtn(UI.midBtn, midFilled or midCd > 0, tokens >= midCost)
    styleBtn(UI.endgameBtn, endFilled or endCd > 0, tokens >= endCost)
    local lines = {}
    for _, c in ipairs(s.chars or {}) do
        local slotName = c.slot == "starter" and "★" or (c.slot == "mid" and "Mid" or "Endgame")
        if c.empty then
            table.insert(lines, slotName .. ": Empty slot")
        else
            table.insert(lines, slotName .. " " .. tostring(c.name) .. " (" .. tostring(c.rarity) .. ") — " .. tostring(c.passive))
            table.insert(lines, "    " .. tostring(c.ultimate) .. " (" .. fmt(c.cost) .. " Energy): " .. tostring(c.ultimateDesc))
        end
    end
    UI.mirrorCharsLabel.Text = table.concat(lines, "\n")
end

-- ============ FEEDBACK / BANNERS ============
local function showRevealToast(res)
    toastToken += 1
    local myToken = toastToken
    local col = RARITY_DARK[res.rarity] or C.textDark
    UI.revealName.Text = tostring(res.name)
    UI.revealName.TextColor3 = col
    UI.revealRarity.Text = string.upper(tostring(res.rarity)) .. "  ·  " .. (res.slot == "mid" and "MID" or "ENDGAME") .. " SLOT"
    UI.revealRarity.TextColor3 = col
    UI.revealPassive.Text = "Passive: " .. tostring(res.passive)
    UI.revealUlt.Text = tostring(res.ultimate) .. " (" .. fmt(res.energyCost) .. " Energy) - " .. tostring(res.ultimateDesc)
    UI.revealToast.Visible = true
    task.delay(4, function()
        if toastToken == myToken then UI.revealToast.Visible = false end
    end)
end

local function showUltimateBanner(text)
    bannerToken += 1
    local myToken = bannerToken
    UI.ultimateBanner.Text = tostring(text)
    UI.ultimateBanner.Visible = true
    if cam then cam:SetAttribute("ShakeUntil", os.clock() + 0.3) end
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local pos = hrp and (hrp.Position + Vector3.new(0, 2, 0)) or Vector3.new(0, 4, 0)
    local burst = Instance.new("Part")
    burst.Size = Vector3.new(1, 1, 1)
    burst.Transparency = 1
    burst.Anchored = true
    burst.CanCollide = false
    burst.Position = pos
    burst.Parent = workspace
    local pe = Instance.new("ParticleEmitter")
    pe.Color = ColorSequence.new(C.gold)
    pe.Lifetime = NumberRange.new(0.3, 0.7)
    pe.Speed = NumberRange.new(8, 16)
    pe.SpreadAngle = Vector2.new(180, 180)
    pe.Rate = 0
    pe.Parent = burst
    pe:Emit(36)
    task.delay(1, function() burst:Destroy() end)
    task.delay(1.8, function()
        if bannerToken == myToken then UI.ultimateBanner.Visible = false end
    end)
end

-- ============ SCREEN FLOW ============
local function showLobby()
    currentState = "Lobby"
    latestState = nil
    selectedKind, selectedCityId, selectedUnitUid, selectedTileKey = nil, nil, nil, nil
    orders = {}
    researchOrders = 0
    selectionBox.Adornee = nil
    lobby.Visible = true
    UI.matchFrame.Visible = false
    UI.hudRoot.Visible = true
    UI.restoreBtn.Visible = false
    hidePanels(nil)
    refreshModal()
    if cam then cam:SetAttribute("LobbyView", true) end
    updateSpyMarkers(false)
    UI.feedbackLabel.Visible = false
    UI.revealToast.Visible = false
end

local function showMatch()
    currentState = "Match"
    lastTick = -1
    orders = {}
    researchOrders = 0
    selectedKind, selectedCityId, selectedUnitUid, selectedTileKey = nil, nil, nil, nil
    selectionBox.Adornee = nil
    lobby.Visible = false
    UI.matchFrame.Visible = true
    UI.hudRoot.Visible = true
    UI.restoreBtn.Visible = false
    hidePanels(nil)
    refreshModal()
    if cam then
        cam:SetAttribute("LobbyView", false)
        cam:SetAttribute("CameraMode", "Strategy")
        if UI.camBtn then UI.camBtn.Text = "CAM · ISO" end
    end
    turnEndsClock = os.clock() + (TICK_LENGTH or 40)
    refreshContext()
    if not hasEnteredMatch then
        hasEnteredMatch = true
        if not coachDismissed then
            coachStep = 1
            updateCoach()
            UI.coachFrame.Visible = true
            refreshModal()
        end
    end
end

local function doPull(count)
    local ok, res = pcall(function()
        return gachaFn:InvokeServer(count)
    end)
    if not ok or not res then
        lobbyNotice.Text = "Gacha is unavailable right now."
        return
    end
    if not res.ok then
        lobbyNotice.Text = tostring(res.reason or "Pull failed")
        return
    end
    local results = res.results or {}
    if #results == 0 then
        lobbyNotice.Text = "No results"
        return
    end
    if #results == 1 then
        local r = results[1]
        if r.duplicate then
            lobbyNotice.Text = "Duplicate " .. tostring(r.name) .. " (" .. tostring(r.rarity) .. ")  ->  +" .. fmt(r.shards) .. " Shards"
        else
            lobbyNotice.Text = "Recruited " .. tostring(r.name) .. " (" .. tostring(r.rarity) .. ")! Set them active from your collection."
        end
    else
        local newCount, shards = 0, 0
        for _, r in ipairs(results) do
            if r.duplicate then
                shards += r.shards or 0
            else
                newCount += 1
            end
        end
        lobbyNotice.Text = "Pulled " .. #results .. ": " .. newCount .. " new leaders, +" .. fmt(shards) .. " Shards."
    end
end

local function doProphecy(tier)
    local ok, res = pcall(function()
        return prophecyFn:InvokeServer(tier)
    end)
    if not ok or not res then
        UI.prophecyNotice.Text = "The Mirror is silent."
        return
    end
    if res.ok then
        if res.duplicate then
            UI.prophecyNotice.Text = "Duplicate " .. tostring(res.name) .. "  -  refunded " .. fmt(res.refund) .. " tokens, +10 Energy"
        else
            UI.prophecyNotice.Text = "Revealed " .. tostring(res.name) .. " (" .. tostring(res.rarity) .. ") as " .. (res.slot == "mid" and "Mid" or "Endgame") .. "!"
            showRevealToast(res)
        end
    else
        UI.prophecyNotice.Text = tostring(res.reason or "Pull failed")
    end
end

local function doMint(amount)
    local ok, res = pcall(function()
        return mintCoinsFn:InvokeServer(amount)
    end)
    if not ok or not res then
        setFeedback("Minting is unavailable right now.")
        return
    end
    if not res.ok then
        setFeedback(tostring(res.reason or "Could not mint Gold"))
        return
    end
    setFeedback("Minted " .. fmt(res.gold) .. " Gold into " .. fmt(res.coins) .. " Coins")
end

-- ============ WIRING ============
pull1.MouseButton1Click:Connect(function() doPull(1) end)
pull10.MouseButton1Click:Connect(function() doPull(10) end)
startBtn.MouseButton1Click:Connect(function() startMatchEvent:FireServer() end)

UI.goalsBtn.MouseButton1Click:Connect(function() togglePanel(UI.worldPanel) end)
UI.empireBtn.MouseButton1Click:Connect(function() togglePanel(UI.empirePanel) end)
for _, card in ipairs({ foodCard, goldCard, prodCard, energyCard }) do
    local b = Instance.new("TextButton")
    b.Name = "OpenEmpire"
    b.Text = ""
    b.BackgroundTransparency = 1
    b.Size = UDim2.fromScale(1, 1)
    b.Parent = card
    b.MouseButton1Click:Connect(function() togglePanel(UI.empirePanel) end)
end
do
    local b = Instance.new("TextButton")
    b.Name = "OpenTech"
    b.Text = ""
    b.BackgroundTransparency = 1
    b.Size = UDim2.fromScale(1, 1)
    b.Parent = researchCard
    b.MouseButton1Click:Connect(function() togglePanel(UI.techPanel) end)
end
UI.techBtn.MouseButton1Click:Connect(function() togglePanel(UI.techPanel) end)
UI.prophecyBtn.MouseButton1Click:Connect(function() togglePanel(UI.prophecyPanel) end)
UI.helpBtn.MouseButton1Click:Connect(function() togglePanel(UI.helpPanel) end)

UI.buildClose.MouseButton1Click:Connect(function() closeOverlay(UI.buildPanel) end)
UI.worldClose.MouseButton1Click:Connect(function() closeOverlay(UI.worldPanel) end)
UI.empireClose.MouseButton1Click:Connect(function() closeOverlay(UI.empirePanel) end)
UI.techClose.MouseButton1Click:Connect(function() closeOverlay(UI.techPanel) end)
UI.mirrorClose.MouseButton1Click:Connect(function() closeOverlay(UI.prophecyPanel) end)
UI.helpClose.MouseButton1Click:Connect(function() closeOverlay(UI.helpPanel) end)
UI.helpGotIt.MouseButton1Click:Connect(function() closeOverlay(UI.helpPanel) end)

UI.leaveWorldBtn.MouseButton1Click:Connect(function()
    closeOverlay(UI.worldPanel)
    returnLobbyEvent:FireServer()
end)

UI.empireMintBtn.MouseButton1Click:Connect(function()
    doMint(10)
end)

UI.empireLegacyBtn.MouseButton1Click:Connect(function()
    local gain = latestState and tonumber(latestState.prestigeGain) or 0
    if gain <= 0 then
        setFeedback("Earn more Gold before you can prestige.")
        return
    end
    if not prestigeArmed then
        prestigeArmed = true
        prestigeArmToken += 1
        local token = prestigeArmToken
        UI.empireLegacyBtn.Text = "CONFIRM PRESTIGE  ·  +" .. gain
        task.delay(4, function()
            if token == prestigeArmToken and prestigeArmed then
                prestigeArmed = false
                if latestState then updateEmpirePanel(latestState) end
            end
        end)
    else
        prestigeArmed = false
        prestigeArmToken += 1
        buildEvent:FireServer("prestige")
    end
end)

UI.hideBtn.MouseButton1Click:Connect(function()
    UI.hudRoot.Visible = false
    UI.restoreBtn.Visible = true
    UI.feedbackLabel.Visible = false
end)
UI.restoreBtn.MouseButton1Click:Connect(function()
    UI.hudRoot.Visible = true
    UI.restoreBtn.Visible = false
end)

local function setCameraMode(mode)
    cam:SetAttribute("CameraMode", mode)
    if UI.camBtn then
        UI.camBtn.Text = mode == "MMO" and "CAM · 3RD" or "CAM · ISO"
    end
end

local function toggleCameraMode()
    local mode = cam:GetAttribute("CameraMode") == "MMO" and "Strategy" or "MMO"
    setCameraMode(mode)
    if mode == "MMO" then
        setFeedback("Third-person camera - right-drag to orbit, scroll to zoom. Press C or CAM to return.")
    else
        setFeedback("Isometric camera - right-drag to rotate, scroll to zoom.")
    end
end

UI.camBtn.MouseButton1Click:Connect(function()
    if currentState ~= "Match" then return end
    toggleCameraMode()
end)

UI.resBtn.MouseButton1Click:Connect(function()
    toggleResourceSymbols()
end)

for index, button in ipairs({ UI.actBtn1, UI.actBtn2, UI.actBtn3 }) do
    button.MouseButton1Click:Connect(function()
        local action = actionSlotNames[index]
        if not action then return end
        if action == "build" then
            if selectedKind == "tile" and selectedTileKey then
                openBuildPanel(selectedTileKey)
            end
            return
        end
        if action == "upgrade" then
            local key = nil
            if selectedKind == "tile" then
                key = selectedTileKey
            elseif selectedKind == "city" and selectedCityId then
                local c = cityById(selectedCityId)
                key = c and c.tileKey
            end
            if key then
                buildEvent:FireServer("upgrade", key)
            end
            return
        end
        if action == "expand" then
            if selectedKind == "city" and selectedCityId then
                local c = cityById(selectedCityId)
                if c and c.settlementId then
                    buildEvent:FireServer("expand", c.settlementId)
                end
            end
            return
        end
        if action == "move" then
            if selectedKind == "unit" and selectedUnitUid then
                moveModeUid = (moveModeUid == selectedUnitUid) and nil or selectedUnitUid
                refreshContext()
                refreshMoveHighlights()
            end
            return
        end
        if action == "settle" or action == "combat" then
            if selectedKind == "unit" and selectedUnitUid then
                unitActionEvent:FireServer(selectedUnitUid, action)
            end
            return
        end
    end)
end

for kind, button in pairs(UI.trainButtons) do
    local unitKind = kind
    button.MouseButton1Click:Connect(function()
        if selectedKind ~= "city" or not selectedCityId then return end
        local city = cityById(selectedCityId)
        if not city or not city.isOwn then
            setFeedback("You can only train in a settlement you own.")
            return
        end
        trainEvent:FireServer(unitKind, selectedCityId)
    end)
end

UI.midBtn.MouseButton1Click:Connect(function() doProphecy("mid") end)
UI.endgameBtn.MouseButton1Click:Connect(function() doProphecy("endgame") end)

UI.coachNext.MouseButton1Click:Connect(function()
    if coachStep < #COACH_STEPS then
        coachStep += 1
        updateCoach()
    else
        closeOverlay(UI.coachFrame)
    end
end)
UI.coachSkip.MouseButton1Click:Connect(function() closeOverlay(UI.coachFrame) end)

for _, card in ipairs(UI.empireCards) do
    local slot = card.slot
    card.cast.MouseButton1Click:Connect(function()
        if card.cast.Active then
            ultimateEvent:FireServer(slot)
        end
    end)
end

-- Map selection: click a unit, city, building or tile on the map.
local UserInputService = game:GetService("UserInputService")
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if currentState ~= "Match" then return end
    if input.KeyCode == Enum.KeyCode.C then
        toggleCameraMode()
        return
    end
    if input.KeyCode == Enum.KeyCode.R then
        toggleResourceSymbols()
        return
    end
    if UI.modalLayer.Visible then return end
    if not UI.hudRoot.Visible then return end
    -- Map selection works in both camera modes; right-drag orbit is handled by
    -- IsoCamera and never reaches this handler as a selection.
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        selectAt(input.Position.X, input.Position.Y)
    elseif input.UserInputType == Enum.UserInputType.Touch then
        selectAt(input.Position.X, input.Position.Y)
    end
end)

playerProfile.OnClientEvent:Connect(function(p)
    profile = p
    refreshLobby(p)
end)

playerState.OnClientEvent:Connect(function(s)
    if not s then return end
    updateMatch(s)
end)

gameState.OnClientEvent:Connect(function(payload)
    if not payload then return end
    if payload.economyTarget then
        economyTarget = payload.economyTarget
    end
    if payload.tickDuration then
        tickLength = payload.tickDuration
    end
    if payload.notice then
        lobbyNotice.Text = tostring(payload.notice)
        if currentState == "Match" then
            setFeedback(payload.notice)
        end
    end
    if payload.banner then
        showUltimateBanner(payload.banner)
    end
    if payload.state == "Lobby" then
        if currentState ~= "Lobby" then showLobby() end
    elseif payload.state == "Match" then
        if currentState ~= "Match" then showMatch() end
    end
end)

local markerFrame = 0
RunService.RenderStepped:Connect(function(dt)
    updateProdPops()
    -- Unit pills are screen-space UI pinned to moving 3D positions, so they
    -- must follow every rendered frame. Updating them only every 3rd frame
    -- (20 Hz) made them visibly jitter against world-anchored labels such as
    -- city nameplates while the camera or the unit was moving.
    markerFrame += 1
    refreshUnitMarkers()
    if resourceSymbolsOn and markerFrame % 12 == 0 then
        refreshResourceSymbols()
    end
    if currentState == "Match" and markerFrame % 18 == 0 then
        refreshProdBadges()
    end
    if currentState == "Match" and markerFrame % 12 == 0 then
        refreshCityPlates()
        refreshFogVisibility()
    end
end)

-- Initial state
showLobby()
refreshContext()
clientReady:FireServer()

-- Responsive scaling: fixed 1280x720 canvas scaled to fit any viewport
local function rescale()
    local size = gui.AbsoluteSize
    if size.X > 0 and size.Y > 0 then
        canvasScale.Scale = math.min(size.X / 1280, size.Y / 720)
    end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale)
cam:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()
task.defer(rescale)
