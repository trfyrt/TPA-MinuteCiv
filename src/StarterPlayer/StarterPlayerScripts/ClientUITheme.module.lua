-- ClientUITheme (ModuleScript) - shared colors, fonts and widget factories
local Theme = {}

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

Theme.C = C
Theme.RARITY_DARK = RARITY_DARK
Theme.RARITY_LIGHT = RARITY_LIGHT
Theme.F_TITLE = F_TITLE
Theme.F_BOLD = F_BOLD
Theme.F_BLACK = F_BLACK
Theme.F_BODY = F_BODY
Theme.TICK_LENGTH = TICK_LENGTH
Theme.economyTarget = economyTarget
Theme.fmt = fmt
Theme.new = new
Theme.corner = corner
Theme.stroke = stroke
Theme.mkLabel = mkLabel
Theme.mkButton = mkButton
Theme.RES_ICON_IDS = RES_ICON_IDS
Theme.RES_META = RES_META
Theme.RES_KEY_ALIAS = RES_KEY_ALIAS
Theme.makeResIcon = makeResIcon
Theme.clearIconHolder = clearIconHolder
Theme.makePanel = makePanel
Theme.makeHeader = makeHeader
Theme.addCloseButton = addCloseButton

return Theme
