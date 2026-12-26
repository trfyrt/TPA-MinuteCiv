-- BuildingModelTypes/Market (ModuleScript) - procedural model for Market
local function build(ctx)
    local add, addCyl, addBall, addDisc, addWedge = ctx.add, ctx.addCyl, ctx.addBall, ctx.addDisc, ctx.addWedge
    local ownerColor, level, model, tile, base, t, building, def = ctx.ownerColor, ctx.level, ctx.model, ctx.tile, ctx.base, ctx.t, ctx.building, ctx.def
	local mW,mV,mS,mF,mN,mM,mC,mB,mX,mD = Enum.Material.Wood,Enum.Material.WoodPlanks,Enum.Material.Slate,Enum.Material.Fabric,Enum.Material.Neon,Enum.Material.Metal,Enum.Material.Concrete,Enum.Material.Cobblestone,Enum.Material.SmoothPlastic,Enum.Material.Sand
	local st,sl,sd,wd,wd2,wd3,cr,gl,gd,ir,br,ap,cb,pk,ch,jc = Color3.fromRGB(124,116,106),Color3.fromRGB(170,160,144),Color3.fromRGB(104,98,90),Color3.fromRGB(74,50,34),Color3.fromRGB(132,94,58),Color3.fromRGB(174,132,86),Color3.fromRGB(240,228,202),Color3.fromRGB(255,196,108),Color3.fromRGB(244,202,90),Color3.fromRGB(58,62,72),Color3.fromRGB(206,152,82),Color3.fromRGB(204,58,48),Color3.fromRGB(118,164,76),Color3.fromRGB(232,132,48),Color3.fromRGB(244,210,108),Color3.fromRGB(154,94,62)
	local L = 0.08
	local Rc = 1.68
	local function S(a,x,z,y)
		local t = math.rad(a)
		local rr = Rc + z
		return Vector3.new(math.cos(t)*rr + math.sin(t)*x, y + L, math.sin(t)*rr - math.cos(t)*x)
	end
	addCyl("MkPlaza",5.12,0.08,Vector3.new(0,0.485,0),sl,mB)
	addCyl("MkStep1",1.04,0.14,Vector3.new(0,0.595,0),st,mB)
	addCyl("MkStep2",0.80,0.14,Vector3.new(0,0.735,0),sl,mB)
	addCyl("MkStep3",0.56,0.14,Vector3.new(0,0.875,0),sd,mC)
	addCyl("MkShaft",0.26,1.35,Vector3.new(0,1.62,0),sl,mC)
	addCyl("MkCollar",0.40,0.10,Vector3.new(0,1.02,0),sd,mC)
	addCyl("MkCrossCap",0.40,0.12,Vector3.new(0,2.30,0),st,mB)
	local orb = addBall("MkOrb",0.28,Vector3.new(0,2.46,0),gd,mM)
	add("MkCrossV",Vector3.new(0.075,0.48,0.075),Vector3.new(0,2.82,0),gd,mM)
	add("MkCrossH",Vector3.new(0.42,0.075,0.075),Vector3.new(0,2.88,0),gd,mM)
	local cl = Instance.new("PointLight")
	cl.Color = gl; cl.Brightness = 0.9; cl.Range = 9; cl.Parent = orb
	local N = level + 3
	local start = 45 - 180/N
	local astep = 360/N
	local fc = {gd,Color3.fromRGB(92,164,96),Color3.fromRGB(190,72,58),Color3.fromRGB(110,160,210),cr,ownerColor}
	for i=1,N do
		local a = start + (i-1)*astep
		local yw = 90 - a
		local function W(x,z,y)
			return S(a,x,z,y)
		end
		add("MkTop"..i,Vector3.new(1.26,0.10,0.66),W(0,0,1.10),wd3,mV,yw)
		add("MkLegL"..i,Vector3.new(0.11,0.60,0.56),W(-0.50,0,0.745),wd,mW,yw)
		add("MkLegR"..i,Vector3.new(0.11,0.60,0.56),W(0.50,0,0.745),wd,mW,yw)
		add("MkSkirt"..i,Vector3.new(1.18,0.42,0.05),W(0,0.365,0.83),cr,mF,yw)
		add("MkRunner"..i,Vector3.new(0.20,0.43,0.05),W(0,0.395,0.83),ownerColor,mF,yw)
		add("MkCoin"..i,Vector3.new(0.04,0.17,0.17),W(0,0.43,0.86),gd,mM,yw+90,{Shape=Enum.PartType.Cylinder})
		for _,px in ipairs({-0.60,0.60}) do
			local side = px < 0 and "L" or "R"
			add("MkPB"..i..side,Vector3.new(0.10,1.855,0.10),W(px,-0.42,1.3725),wd,mW,yw)
			add("MkPF"..i..side,Vector3.new(0.10,1.60,0.10),W(px,0.38,1.245),wd,mW,yw)
		end
		add("MkRod"..i,Vector3.new(1.46,0.06,0.06),W(0,0.58,1.99),wd,mW,yw)
		local sw = 1.38/5
		for j=1,5 do
			addWedge("MkAwn"..i.."_"..j,Vector3.new(sw,0.30,1.00),W(-0.69+(j-0.5)*sw,0.07,2.16),(j%2==1) and ownerColor or cr,mF,yw+180)
		end
		add("MkLCh"..i,Vector3.new(0.035,0.15,0.035),W(0.40,0.58,1.89),ir,mM,yw)
		add("MkLTop"..i,Vector3.new(0.17,0.05,0.17),W(0.40,0.58,1.79),ir,mM,yw)
		add("MkLGlow"..i,Vector3.new(0.13,0.22,0.13),W(0.40,0.58,1.66),gl,mN,yw)
		add("MkLBot"..i,Vector3.new(0.17,0.05,0.17),W(0.40,0.58,1.53),ir,mM,yw)
		local th = ((i-1)%4)+1
		if th == 1 then
			add("MkCrate"..i,Vector3.new(0.46,0.14,0.34),W(-0.27,-0.01,1.22),wd2,mV,yw)
			for j,p in ipairs({{-0.11,-0.06},{-0.11,0.06},{0.11,-0.06},{0.11,0.06}}) do
				addBall("MkApple"..i.."_"..j,0.15,W(-0.27+p[1],-0.01+p[2],1.31),ap,mX)
			end
			addBall("MkBreadA"..i,0.20,W(0.18,-0.06,1.25),br,mD)
			addBall("MkBreadB"..i,0.18,W(0.38,-0.03,1.24),br,mD)
			addBall("MkBreadC"..i,0.18,W(0.26,0.11,1.24),br,mD)
		elseif th == 2 then
			addCyl("MkCheeseA"..i,0.36,0.18,W(-0.24,-0.04,1.24),ch,mX)
			addCyl("MkCheeseB"..i,0.26,0.14,W(-0.24,-0.04,1.40),ch,mX)
			add("MkCheeseCut"..i,Vector3.new(0.20,0.12,0.16),W(-0.03,0.11,1.21),ch,mX,yw+15)
			addBall("MkCabA"..i,0.20,W(0.22,-0.07,1.25),cb,mX)
			addBall("MkCabB"..i,0.20,W(0.42,-0.03,1.25),cb,mX)
			addBall("MkCabC"..i,0.20,W(0.28,0.11,1.25),cb,mX)
		elseif th == 3 then
			addCyl("MkBasket"..i,0.40,0.10,W(-0.26,0,1.20),jc,mV)
			addBall("MkBreadA"..i,0.18,W(-0.37,-0.04,1.30),br,mD)
			addBall("MkBreadB"..i,0.18,W(-0.17,-0.05,1.30),br,mD)
			addBall("MkBreadC"..i,0.18,W(-0.27,0.10,1.30),br,mD)
			addBall("MkPumpA"..i,0.28,W(0.25,-0.03,1.29),pk,mX)
			addBall("MkPumpB"..i,0.22,W(0.47,0.02,1.26),pk,mX)
			addCyl("MkStemA"..i,0.05,0.07,W(0.25,-0.03,1.46),cb,mX)
			addCyl("MkStemB"..i,0.05,0.06,W(0.47,0.02,1.40),cb,mX)
		else
			add("MkCrate"..i,Vector3.new(0.46,0.14,0.34),W(-0.27,-0.01,1.22),wd2,mV,yw)
			addBall("MkCabA"..i,0.18,W(-0.38,-0.07,1.285),cb,mX)
			addBall("MkCabB"..i,0.18,W(-0.16,-0.07,1.285),cb,mX)
			addBall("MkCabC"..i,0.18,W(-0.27,0.07,1.285),cb,mX)
			addBall("MkBreadA"..i,0.20,W(0.18,-0.06,1.25),br,mD)
			addBall("MkBreadB"..i,0.18,W(0.38,-0.03,1.24),br,mD)
			addBall("MkBreadC"..i,0.18,W(0.26,0.11,1.24),br,mD)
		end
		if level >= 3 then
			for j=0,1 do
				add("MkBan"..i.."_"..j,Vector3.new(0.16,0.20,0.035),W(-0.42+j*0.34,0.58,1.86),fc[((i-1)*2+j)%#fc+1],mF,yw)
			end
		end
	end
	if level >= 3 then
		addCyl("MkPoleUp",0.065,0.90,Vector3.new(0,3.50,0),wd,mW)
		addBall("MkPoleBall",0.16,Vector3.new(0,4.03,0),gd,mM)
		add("MkFlag",Vector3.new(0.62,0.30,0.05),Vector3.new(0.226,3.68,-0.226),ownerColor,mF,45)
		add("MkFlagEmb",Vector3.new(0.04,0.15,0.15),Vector3.new(0.247,3.68,-0.205),gd,mM,135,{Shape=Enum.PartType.Cylinder})
	end
end

return build
