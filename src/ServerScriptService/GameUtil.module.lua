-- GameUtil (ModuleScript) - shared helpers for Minute Civ server modules
local ServerScriptService = game:GetService("ServerScriptService")
local TechTree = require(ServerScriptService:WaitForChild("TechTree"))
local LeaderGacha = require(ServerScriptService:WaitForChild("LeaderGacha"))

local Util = {}

function Util.makePart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props or {}) do p[k] = v end
	return p
end

function Util.lightenColor(color, amount)
	amount = amount or 0.35
	return Color3.new(
		color.R + (1 - color.R) * amount,
		color.G + (1 - color.G) * amount,
		color.B + (1 - color.B) * amount
	)
end

function Util.hasTech(pd, id)
	return pd ~= nil and pd.techs ~= nil and pd.techs[id] == true
end

-- Number of completed marks at the start of an upgrade branch (MK I..III).
function Util.branchTier(pd, branch)
	local n = 0
	for _, id in ipairs((TechTree.BRANCHES and TechTree.BRANCHES[branch]) or {}) do
		if Util.hasTech(pd, id) then n += 1 else break end
	end
	return n
end

function Util.charHas(pd, key)
	if not pd or not pd.chars then return false end
	for _, slot in ipairs({ "starter", "mid", "endgame" }) do
		local id = pd.chars[slot]
		if id then
			local data = LeaderGacha:charData(id)
			if data and data.passiveKey == key then return true end
		end
	end
	return false
end

function Util.sortedKeys(set)
	local out = {}
	for k in pairs(set or {}) do table.insert(out, k) end
	table.sort(out)
	return out
end

return Util
