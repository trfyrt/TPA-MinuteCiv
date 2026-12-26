-- BuildingModelTypes/Storehouse (ModuleScript) - procedural model for Storehouse
local function build(ctx)
    local add, addCyl, addBall, addDisc, addWedge = ctx.add, ctx.addCyl, ctx.addBall, ctx.addDisc, ctx.addWedge
    local ownerColor, level, model, tile, base, t, building, def = ctx.ownerColor, ctx.level, ctx.model, ctx.tile, ctx.base, ctx.t, ctx.building, ctx.def
-- Medieval timber granary: stone base, honey plank walls, moss slate roof,
-- gable medallion, loft door + hoist, big barn doors; crates/barrels/sacks;
-- L2 loaded handcart; L3 owner banners, weathervane, extra sacks.
local E = Enum.Material
local w,v,c,s,m,n,f,x,d,k = E.Wood,E.WoodPlanks,E.Cobblestone,E.Slate,E.Metal,E.Neon,E.Fabric,E.SmoothPlastic,E.Sand,E.Concrete
local ST,HN,WD,W2,W3,MS,IR,SL,GD,GL,SK,CM,DK = Color3.fromRGB(132,122,108),Color3.fromRGB(152,108,66),Color3.fromRGB(64,44,30),Color3.fromRGB(118,82,50),Color3.fromRGB(166,126,82),Color3.fromRGB(88,110,84),Color3.fromRGB(56,60,68),Color3.fromRGB(190,178,156),Color3.fromRGB(244,202,90),Color3.fromRGB(255,196,108),Color3.fromRGB(204,174,122),Color3.fromRGB(224,202,162),Color3.fromRGB(28,26,24)
local OC = ownerColor
local function A(nm,a,b,d1,X,Y,Z,C,M,y) return add("Sh"..nm,Vector3.new(a,b,d1),Vector3.new(X,Y,Z),C,M,y) end
local function Y(nm,q,h,X,Y,Z,C,M) addCyl("Sh"..nm,q,h,Vector3.new(X,Y,Z),C,M) end
local function O(nm,q,X,Y,Z,C,M) addBall("Sh"..nm,q,Vector3.new(X,Y,Z),C,M) end
local function V(nm,a,b,d1,X,Y,Z,C,M,y) addWedge("Sh"..nm,Vector3.new(a,b,d1),Vector3.new(X,Y,Z),C,M,y) end
local function Q(nm,t,q,X,Y,Z,C,M) add("Sh"..nm,Vector3.new(t,q,q),Vector3.new(X,Y,Z),C,M,90,{Shape=Enum.PartType.Cylinder}) end
local function R(nm,t,q,X,Y,Z,C,M) add("Sh"..nm,Vector3.new(t,q,q),Vector3.new(X,Y,Z),C,M,0,{Shape=Enum.PartType.Cylinder}) end
local HX,HZ,HW,HD = -.45,-.62,3.14,2.60
local EAVE,RH,RUN,LEN = 2.27,1.42,1.86,2.86
local RIDGE = EAVE+RH
local FZ,GZ,GZB,RX = HZ+HD/2,HZ+LEN/2+.04,HZ-LEN/2-.04,HX+HW/2
-- shell: plinth, rubble stone base, honey plank walls, dark timber frame
A("Pl",3.34,.30,2.80,HX,.595,HZ,ST,k)
A("Lo",HW,.50,HD,HX,.995,HZ,ST,c)
A("Up",HW,1.02,HD,HX,1.755,HZ,HN,v)
for sx=-1,1,2 do for sz=-1,1,2 do
	A("Cp",.18,1.02,.18,HX+sx*1.48,1.755,HZ+sz*1.21,WD,w)
end end
A("Bm",HW+.12,.14,HD+.12,HX,1.255,HZ,WD,w)
A("Tp",HW+.12,.14,HD+.12,HX,2.215,HZ,WD,w)
for _,sz in ipairs({-.75,.75}) do A("SdR",.12,1.02,.14,RX-.01,1.755,HZ+sz,WD,w) end
-- moss slate gable roof, back gables, owner ridge cap, stone chimney
V("RfL",LEN,RH,RUN,HX-RUN/2,EAVE+RH/2,HZ,MS,s,90)
V("RfR",LEN,RH,RUN,HX+RUN/2,EAVE+RH/2,HZ,MS,s,-90)
V("GbL",.08,RH,RUN,HX-RUN/2,EAVE+RH/2,GZ,HN,v,90)
V("GbR",.08,RH,RUN,HX+RUN/2,EAVE+RH/2,GZ,HN,v,-90)
V("GbBL",.08,RH,RUN,HX-RUN/2,EAVE+RH/2,GZB,HN,v,90)
V("GbBR",.08,RH,RUN,HX+RUN/2,EAVE+RH/2,GZB,HN,v,-90)
A("RdC",.30,.16,LEN+.06,HX,RIDGE+.055,HZ,OC,s)
A("ChSt",.44,1.06,.44,HX-1.10,3.10,HZ-.55,ST,c)
A("ChCp",.56,.10,.56,HX-1.10,3.68,HZ-.55,MS,s)
-- gable hoist beam (offset right), pulley, rope + hanging strapped crate
local BX = HX+.56
A("HbBm",.13,.14,1.0,BX,3.12,FZ+.36,WD,w)
R("HbWh",.08,.30,BX,3.03,1.42,WD,w)
R("HbHb",.12,.12,BX,3.03,1.42,GD,m)
A("HbRp",.04,.56,.04,BX,2.74,1.465,SK,f)
A("HbCr",.28,.26,.28,BX,2.31,1.465,W3,v)
for _,sy in ipairs({2.24,2.38}) do A("HbSt",.30,.055,.30,BX,sy,1.465,WD,w) end
-- hayloft door in the gable with strap hinges, gold pull + owner roundel
A("LfFm",.86,.72,.10,HX,2.66,GZ+.07,WD,w)
A("LfPl",.70,.56,.08,HX,2.66,GZ+.12,W3,v)
A("LfSm",.04,.56,.04,HX,2.66,GZ+.17,WD,w)
for _,sy in ipairs({2.52,2.80}) do A("LfHg",.20,.07,.045,HX-.30,sy,GZ+.165,IR,m) end
O("LfPu",.11,HX+.22,2.64,GZ+.21,GD,m)
Q("MdRm",.08,.42,HX,2.68,GZ+.19,WD,w)
Q("MdFc",.05,.30,HX,2.68,GZ+.235,OC,x)
O("MdBs",.11,HX,2.68,GZ+.28,GD,m)
-- big double barn doors: timber frame, iron straps, owner bands, gold pulls
A("DmLt",1.66,.18,.16,HX,2.09,FZ+.05,WD,w)
for sx=-.74,.74,1.48 do A("DmJm",.18,1.30,.16,HX+sx,1.41,FZ+.05,WD,w) end
for sx=-.32,.32,.64 do
	A("DmLf",.62,1.24,.12,HX+sx,1.385,FZ+.03,W3,v)
	for _,sy in ipairs({.98,1.80}) do A("DmHg",.62,.09,.045,HX+sx,sy,FZ+.105,IR,m) end
	A("DmBd",.56,.10,.03,HX+sx,1.42,FZ+.125,OC,f)
	O("DmPl",.14,HX+sx*.31,1.30,FZ+.17,GD,m)
end
A("DmSm",.05,1.24,.05,HX,1.385,FZ+.105,WD,w)
A("Stp1",1.86,.22,.40,HX,.555,FZ+.24,SL,k)
A("Stp2",2.12,.14,.32,HX,.515,FZ+.58,SL,k)
-- barred vents in stone base, glowing side window, wall lantern + point light
for _,vx in ipairs({-1.65,.75}) do
	A("VnR",.34,.26,.06,vx,1.0,FZ+.02,DK,s)
	for _,vy in ipairs({.94,1.06}) do A("VnB",.34,.045,.05,vx,vy,FZ+.055,IR,m) end
end
A("SwF",.08,.56,.46,RX+.02,1.72,HZ,WD,w)
A("SwG",.06,.40,.30,RX+.055,1.72,HZ,GL,n)
A("SwV",.045,.42,.05,RX+.09,1.72,HZ,WD,w)
A("SwH",.045,.05,.32,RX+.09,1.72,HZ,WD,w)
A("LtBr",.06,.06,.30,.86,2.02,FZ+.13,IR,m)
A("LtCp",.16,.05,.16,.86,1.99,FZ+.24,IR,m)
local lamp = A("LtG",.13,.20,.13,.86,1.86,FZ+.24,GL,n)
A("LtBs",.14,.04,.14,.86,1.74,FZ+.24,IR,m)
if lamp then
	local pl = Instance.new("PointLight")
	pl.Color = Color3.fromRGB(255,190,110)
	pl.Brightness = .8 pl.Range = 6.5 pl.Shadows = false
	pl.Parent = lamp
end
local function Cr(nm,X,Y,Z,a,b1,d1)
	A(nm,a,b1,d1,X,Y,Z,W3,v)
	A(nm.."B1",a+.02,.07,d1+.02,X,Y+b1*.28,Z,WD,w)
	A(nm.."B2",a+.02,.07,d1+.02,X,Y-b1*.28,Z,WD,w)
end
local function Bl(nm,X,Z,q,h)
	Y(nm,q,h,X,.445+h/2,Z,W3,v)
	Y(nm.."H1",q+.03,.07,X,.445+h*.24,Z,IR,m)
	Y(nm.."H2",q+.03,.07,X,.445+h*.76,Z,IR,m)
end
local function Sk(nm,X,Z,q)
	O(nm,q,X,.445+q*.44,Z,CM,d)
	O(nm.."K",q*.32,X,.445+q*.88,Z,SK,d)
end
-- yard: stepping stones, stacked crates, barrels, grain sacks
Y("Stn1",.58,.10,HX+.02,.495,1.72,SL,k)
Y("Stn2",.46,.10,.50,.485,1.78,SL,k)
Cr("Cr1",-2.20,.76,1.50,.70,.63,.66)
Cr("Cr2",-2.20,1.325,1.50,.58,.50,.56)
Cr("Cr3",-1.35,.695,1.75,.54,.50,.52)
Bl("Bl1",1.88,1.40,.52,.78)
Bl("Bl2",2.40,1.90,.50,.72)
Sk("Sk1",1.05,1.68,.36)
Sk("Sk2",1.38,1.42,.30)
if level >= 2 then
	-- loaded handcart with crates, sack, wheels + gold hubs
	local CX = 2.12
	A("CtBd",.78,.12,1.10,CX,.86,-.75,W2,v)
	for sx=-.38,.38,.76 do A("CtRl",.08,.26,1.10,CX+sx,.99,-.75,WD,w) end
	for sz=-.54,.54,1.08 do A("CtEn",.78,.24,.08,CX,.98,-.75+sz,WD,w) end
	for sx=-.48,.48,.96 do
		R("CtWh",.10,.56,CX+sx,.72,-.75,WD,w)
		R("CtHb",.12,.16,CX+sx,.72,-.75,GD,m)
	end
	A("CtC1",.52,.44,.46,CX-.02,1.14,-1.02,W3,v)
	A("CtC1B1",.54,.06,.48,CX-.02,1.26,-1.02,WD,w)
	A("CtC1B2",.54,.06,.48,CX-.02,1.02,-1.02,WD,w)
	A("CtC2",.46,.38,.44,CX-.02,1.11,-.50,W3,v)
	A("CtC2B1",.48,.06,.46,CX-.02,1.21,-.50,WD,w)
	A("CtC2B2",.48,.06,.46,CX-.02,1.01,-.50,WD,w)
	O("CtSk",.30,CX-.02,1.51,-1.02,CM,d)
	O("CtSkK",.10,CX-.02,1.68,-1.02,SK,d)
	for sx=-.24,.24,.48 do A("CtHl",.08,.08,.80,CX+sx,.90,.24,WD,w) end
	A("CtGr",.64,.08,.08,CX,.90,.62,WD,w)
end
if level >= 3 then
	-- owner banners flanking loft, extra grain sacks, gable weathervane
	for _,sx in ipairs({-1.02,1.02}) do
		local bx = HX+sx
		A("BnRd",.50,.06,.06,bx,2.03,FZ+.06,WD,w)
		A("BnCl",.40,.50,.045,bx,1.74,FZ+.06,OC,f)
		A("BnHm",.40,.06,.05,bx,1.50,FZ+.065,GD,m)
		Q("BnEm",.04,.16,bx,1.76,FZ+.095,GD,m)
	end
	Sk("Sk3",1.60,1.88,.32)
	O("Sk4",.28,1.62,.90,1.86,CM,d)
	O("Sk4K",.09,1.62,1.02,1.86,SK,d)
	Y("WvPl",.06,.85,HX,RIDGE+.32,GZ,IR,m)
	A("WvAr",.80,.05,.05,HX,4.22,GZ,GD,m)
	O("WvTp",.11,HX+.42,4.22,GZ,GD,m)
	A("WvTl",.16,.18,.03,HX-.40,4.22,GZ,GD,m)
	A("WvCr",.05,.05,.56,HX,4.06,GZ,IR,m)
	O("WvNb",.07,HX,4.06,GZ+.30,GD,m)
	O("WvSb",.07,HX,4.06,GZ-.30,GD,m)
	O("WvCb",.10,HX,4.22,GZ,GD,m)
end
end

return build
