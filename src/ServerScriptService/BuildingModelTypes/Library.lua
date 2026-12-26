-- BuildingModelTypes/Library (ModuleScript) - procedural model for Library
local function build(ctx)
    local add, addCyl, addBall, addDisc, addWedge = ctx.add, ctx.addCyl, ctx.addBall, ctx.addDisc, ctx.addWedge
    local ownerColor, level, model, tile, base, t, building, def = ctx.ownerColor, ctx.level, ctx.model, ctx.tile, ctx.base, ctx.t, ctx.building, ctx.def
-- Medieval monastery library: sandstone-brick lower storey, plastered
-- timber upper storey, terracotta gable roof (ridge along X) with owner
-- ridge cap, glowing ridge-lantern cupola + owner pennant, arched glowing
-- windows, arched fanlight doorway, owner book banner; yard with lantern
-- post, topiary cypress, lectern with open book, book stack; L2 writing
-- table; L3 carved stone owl on a pedestal.
local E = Enum.Material
local w,v,b,c,p,s,m,n,f,x,d,k,g = E.Wood,E.WoodPlanks,E.Brick,E.Cobblestone,E.Plaster,E.Slate,E.Metal,E.Neon,E.Fabric,E.SmoothPlastic,E.Sand,E.Concrete,E.Grass
local ST,SL,PL,WD,W2,W3,SLT,RC,IR,STL,GD,GL,SK,CR,CM,DK,OW,G1,G2 = Color3.fromRGB(150,136,116),Color3.fromRGB(192,178,154),Color3.fromRGB(232,218,192),Color3.fromRGB(66,46,32),Color3.fromRGB(122,86,52),Color3.fromRGB(154,118,76),Color3.fromRGB(62,72,92),Color3.fromRGB(158,88,68),Color3.fromRGB(58,62,72),Color3.fromRGB(176,184,196),Color3.fromRGB(244,202,90),Color3.fromRGB(255,196,108),Color3.fromRGB(200,172,120),Color3.fromRGB(194,74,58),Color3.fromRGB(240,228,202),Color3.fromRGB(26,28,36),Color3.fromRGB(202,192,170),Color3.fromRGB(84,132,72),Color3.fromRGB(100,148,82)
local OC = ownerColor
local function A(n,a,b,d1,X,Y,Z,C,M,y) return add("Lb"..n,Vector3.new(a,b,d1),Vector3.new(X,Y,Z),C,M,y) end
local function Y(n,q,h,X,Y,Z,C,M) addCyl("Lb"..n,q,h,Vector3.new(X,Y,Z),C,M) end
local function O(n,q,X,Y,Z,C,M) addBall("Lb"..n,q,Vector3.new(X,Y,Z),C,M) end
local function V(n,a,b,d1,X,Y,Z,C,M,y) addWedge("Lb"..n,Vector3.new(a,b,d1),Vector3.new(X,Y,Z),C,M,y) end
local function Q(n,t,q,X,Y,Z,C,M) add("Lb"..n,Vector3.new(t,q,q),Vector3.new(X,Y,Z),C,M,90,{Shape=Enum.PartType.Cylinder}) end
local function R(n,t,q,X,Y,Z,C,M) add("Lb"..n,Vector3.new(t,q,q),Vector3.new(X,Y,Z),C,M,0,{Shape=Enum.PartType.Cylinder}) end
local HX,HZ,HW,HD = -.35,-.80,3.10,2.40
local EAVE,RH,RUN,LEN = 2.905,1.20,1.50,3.44
local RIDGE = EAVE+RH
local FZ,UZ,RW,RXU = HZ+HD/2,HZ+(HD-.08)/2,HX+HW/2,HX+(HW-.08)/2
local GXR,GXL = HX+LEN/2+.04,HX-LEN/2-.04
local function WZ(nm,x,ys,w1,h)
	local zc = FZ+.03
	A(nm.."F",w1+.16,h+.08,.08,x,ys+h/2,zc,SL,k)
	Q(nm.."Fa",.08,w1+.16,x,ys+h+.04,zc,SL,k)
	A(nm.."G",w1,h,.06,x,ys+h/2,zc+.035,GL,n)
	Q(nm.."Ga",.06,w1,x,ys+h,zc+.035,GL,n)
	A(nm.."V",.045,h+w1/2,.045,x,ys+(h+w1/2)/2,zc+.07,W3,w)
	A(nm.."H",w1,.05,.045,x,ys+h*.62,zc+.07,W3,w)
end
local function WX(nm,z,ys,w1,h)
	local xc = RW+.03
	A(nm.."F",.08,h+.08,w1+.16,xc,ys+h/2,z,SL,k)
	R(nm.."Fa",.08,w1+.16,xc,ys+h+.04,z,SL,k)
	A(nm.."G",.06,h,w1,xc+.035,ys+h/2,z,GL,n)
	R(nm.."Ga",.06,w1,xc+.035,ys+h,z,GL,n)
	A(nm.."V",.045,h+w1/2,.045,xc+.07,ys+(h+w1/2)/2,z,W3,w)
	A(nm.."H",.045,.05,w1,xc+.07,ys+h*.62,z,W3,w)
end
local function SZ(nm,x)
	A(nm.."F",.42,.42,.08,x,2.575,UZ+.03,WD,w)
	A(nm.."G",.30,.32,.06,x,2.575,UZ+.065,GL,n)
	A(nm.."M",.05,.34,.05,x,2.575,UZ+.095,WD,w)
	A(nm.."N",.30,.05,.05,x,2.575,UZ+.095,WD,w)
end
local function SX(nm,z)
	A(nm.."F",.08,.42,.42,RXU+.03,2.575,z,WD,w)
	A(nm.."G",.06,.32,.30,RXU+.065,2.575,z,GL,n)
	A(nm.."M",.05,.34,.05,RXU+.095,2.575,z,WD,w)
	A(nm.."N",.05,.05,.30,RXU+.095,2.575,z,WD,w)
end
-- shell: plinth, sandstone brick lower storey, quoins, beam, plastered upper storey
A("Pl",3.30,.30,2.60,HX,.595,HZ,ST,c)
A("Lo",HW,1.38,HD,HX,1.435,HZ,ST,b)
for sx=-1,1,2 do for sz=-1,1,2 do
	A("Q",.24,1.38,.24,HX+sx*1.43,1.435,HZ+sz*1.08,SL,k)
end end
A("Bm",HW+.12,.12,HD+.12,HX,2.185,HZ,WD,w)
A("Up",HW-.08,.66,HD-.08,HX,2.575,HZ,PL,p)
for _,sx in ipairs({-1.44,-.42,.42,1.44}) do A("StF",.13,.66,.09,HX+sx,2.575,UZ+.045,WD,w) end
for _,sz in ipairs({-.70,.70}) do A("StR",.09,.66,.13,RXU+.045,2.575,HZ+sz,WD,w) end
A("PlF",3.10,.10,.12,HX,2.855,UZ+.06,WD,w)
A("PlR",.12,.10,2.40,RXU+.06,2.855,HZ,WD,w)
-- owner banner with gold open-book emblem
A("BnRd",.66,.06,.06,HX,2.80,UZ+.07,WD,w)
A("Bn",.52,.42,.045,HX,2.56,UZ+.07,OC,f)
A("BnHm",.52,.06,.05,HX,2.375,UZ+.075,GD,m)
A("BnPL",.16,.18,.035,HX-.085,2.57,UZ+.105,GD,m)
A("BnPR",.16,.18,.035,HX+.085,2.57,UZ+.105,GD,m)
A("BnSp",.035,.19,.04,HX,2.57,UZ+.11,WD,w)
-- arched stone doorway with glowing fanlight, iron straps + gold pulls
A("DmL",.16,.88,.14,HX-.47,1.185,.43,SL,k)
A("DmR",.16,.88,.14,HX+.47,1.185,.43,SL,k)
A("Door",.78,.88,.10,HX,1.185,.435,W2,v)
Q("DmAr",.12,1.10,HX,1.625,.41,SL,k)
Q("DmArG",.07,.78,HX,1.625,.455,GL,n)
A("DmArV",.05,.36,.045,HX,1.80,.49,W3,w)
for _,sy in ipairs({.96,1.43}) do A("DmSt",.78,.08,.04,HX,sy,.50,IR,m) end
for sx=-.11,.11,.22 do O("DmPl",.11,HX+sx,1.15,.515,GD,m) end
A("Stp1",1.34,.22,.34,HX,.555,.655,SL,k)
A("Stp2",1.66,.14,.30,HX,.515,.975,SL,k)
-- arched glowing windows: two on the front, two on the yard-facing wall
WZ("WF1",HX-1.02,.92,.46,.72)
WZ("WF2",HX+1.02,.92,.46,.72)
WX("WS1",HZ-.48,.92,.46,.72)
WX("WS2",HZ+.48,.92,.46,.72)
-- small upper-storey glowing windows between the timber studs
SZ("SZ1",HX-.93) SZ("SZ2",HX+.93)
SX("SX1",HZ-.33) SX("SX2",HZ+.33)
-- terracotta roof (ridge along X), cream gables, owner ridge cap, eave fascia
V("RfF",LEN,RH,RUN,HX,EAVE+RH/2,HZ+RUN/2,RC,s,180)
V("RfB",LEN,RH,RUN,HX,EAVE+RH/2,HZ-RUN/2,RC,s,0)
V("GbRF",.08,RH,RUN,GXR,EAVE+RH/2,HZ+RUN/2,PL,p,180)
V("GbRB",.08,RH,RUN,GXR,EAVE+RH/2,HZ-RUN/2,PL,p,0)
V("GbLF",.08,RH,RUN,GXL,EAVE+RH/2,HZ+RUN/2,PL,p,180)
V("GbLB",.08,RH,RUN,GXL,EAVE+RH/2,HZ-RUN/2,PL,p,0)
A("RdC",LEN+.08,.16,.28,HX,RIDGE+.055,HZ,OC,s)
A("EfF",LEN,.10,.12,HX,EAVE-.02,HZ+RUN-.06,WD,w)
-- round glowing gable windows with cross mullions on both ends
local GWY = EAVE+.46
R("GbWR",.10,.64,GXR+.07,GWY,HZ,WD,w)
R("GbWGR",.06,.46,GXR+.12,GWY,HZ,GL,n)
A("GbWVR",.045,.46,.05,GXR+.155,GWY,HZ,WD,w)
A("GbWHR",.045,.05,.46,GXR+.155,GWY,HZ,WD,w)
R("GbWL",.10,.64,GXL-.07,GWY,HZ,WD,w)
R("GbWGL",.06,.46,GXL-.12,GWY,HZ,GL,n)
A("GbWVL",.045,.46,.05,GXL-.155,GWY,HZ,WD,w)
A("GbWHL",.045,.05,.46,GXL-.155,GWY,HZ,WD,w)
-- glowing ridge-lantern cupola, gold finial + owner pennant
local CY = RIDGE
A("CpBs",.78,.10,.78,HX,CY+.115,HZ,WD,w)
for sx=-.27,.27,.54 do for sz=-.27,.27,.54 do
	A("CpP",.07,.42,.07,HX+sx,CY+.38,HZ+sz,WD,w)
end end
A("CpG",.38,.40,.38,HX,CY+.365,HZ,GL,n)
A("CpTr",.80,.06,.80,HX,CY+.575,HZ,OC,s)
A("CpCp",.88,.10,.88,HX,CY+.635,HZ,SLT,s)
O("CpBl",.20,HX,CY+.785,HZ,GD,m)
Y("CpPl",.055,.62,HX,CY+1.06,HZ,WD,w)
O("CpBt",.12,HX,CY+1.40,HZ,GD,m)
A("CpFl",.46,.24,.045,HX+.255,CY+1.19,HZ,OC,f)
Q("CpEm",.035,.13,HX+.255,CY+1.19,HZ+.035,GD,m)
-- yard: stepping stones, lantern post with warm light, topiary, lectern
Y("Stn1",.66,.10,HX+.02,.495,1.43,SL,k)
Y("Stn2",.54,.10,HX+.14,.485,1.90,SL,k)
local PX,PZ = -1.82,1.42
Y("LpBs",.32,.14,PX,.515,PZ,SL,k)
A("LpP",.10,1.50,.10,PX,1.195,PZ,WD,w)
A("LpA",.46,.07,.07,PX+.20,1.88,PZ,WD,w)
A("LpH",.04,.10,.04,PX+.36,1.80,PZ,IR,m)
A("LpT",.20,.05,.20,PX+.36,1.74,PZ,IR,m)
local lamp = A("LpG",.15,.22,.15,PX+.36,1.615,PZ,GL,n)
A("LpB",.19,.05,.19,PX+.36,1.49,PZ,IR,m)
if lamp then
	local pl = Instance.new("PointLight")
	pl.Color = Color3.fromRGB(255,190,110)
	pl.Brightness = .9 pl.Range = 7.5 pl.Shadows = false
	pl.Parent = lamp
end
Y("TrTk",.16,.52,2.30,.695,-1.72,WD,w)
O("TrF1",.64,2.30,1.23,-1.72,G1,g)
O("TrF2",.50,2.30,1.67,-1.72,G2,g)
O("TrF3",.34,2.30,2.02,-1.72,G1,g)
local LX,LZ = 2.0,1.38
Y("LcBs",.44,.14,LX,.515,LZ,SL,k)
Y("LcCl",.26,.74,LX,.955,LZ,SL,k)
A("LcCp",.44,.08,.44,LX,1.345,LZ,SL,k)
A("LcTp",.64,.10,.50,LX,1.425,LZ,WD,w)
A("LcCv",.56,.035,.42,LX,1.4925,LZ,OC,f)
A("LcPl",.25,.05,.36,LX-.135,1.535,LZ,CM,f)
A("LcPr",.25,.05,.36,LX+.135,1.535,LZ,CM,f)
A("LcSp",.05,.09,.40,LX,1.525,LZ,W2,v)
A("LcBm",.05,.02,.22,LX+.10,1.565,LZ+.10,OC,f)
Y("LcDs",.12,.035,LX+.21,1.4925,LZ-.12,GD,m)
Y("LcCd",.06,.17,LX+.21,1.595,LZ-.12,CM,f)
O("LcFl",.10,LX+.21,1.73,LZ-.12,GL,n)
A("BkC1",.62,.13,.46,2.38,.51,1.96,CR,f)
A("BkP1",.56,.095,.48,2.415,.51,1.96,CM,f)
A("BkC2",.56,.12,.42,2.37,.635,1.95,SLT,f,14)
A("BkP2",.50,.085,.44,2.40,.635,1.95,CM,f,14)
A("BkC3",.48,.11,.36,2.39,.75,1.97,GD,m,-10)
A("BkP3",.42,.08,.38,2.42,.75,1.97,CM,f,-10)
if level >= 2 then
	-- scholar's writing table: scroll, inkwell + quill, closed book
	local TX,TZ = 2.05,-.55
	A("TbTp",.74,.10,.86,TX,1.02,TZ,W2,v)
	for _,q in ipairs({{TX-.29,TZ-.36},{TX+.29,TZ-.36},{TX-.29,TZ+.36},{TX+.29,TZ+.36}}) do
		A("TbLg",.09,.525,.09,q[1],.7075,q[2],WD,w)
	end
	A("TbSc",.44,.05,.22,TX-.13,1.095,TZ-.17,CM,f)
	A("TbSb1",.05,.06,.23,TX-.25,1.095,TZ-.17,OC,f)
	A("TbSb2",.05,.06,.23,TX-.01,1.095,TZ-.17,OC,f)
	Y("TbIn",.13,.11,TX+.19,1.125,TZ-.07,IR,m)
	A("TbQu",.035,.34,.035,TX+.19,1.32,TZ-.07,CM,f)
	A("TbQf",.10,.20,.03,TX+.24,1.40,TZ-.07,CM,f)
	A("TbBkC",.36,.12,.28,TX+.09,1.13,TZ+.19,SLT,f)
	A("TbBkP",.33,.09,.30,TX+.125,1.13,TZ+.19,CM,f)
end
if level >= 3 then
	-- carved stone owl statue on a pedestal (wisdom)
	local OX,OZ = 2.46,.52
	Y("OwBs",.46,.14,OX,.515,OZ,SL,k)
	Y("OwCl",.24,.58,OX,.875,OZ,SL,k)
	A("OwCp",.44,.08,.44,OX,1.205,OZ,SL,k)
	for sx=-.09,.09,.18 do A("OwFt",.09,.05,.14,OX+sx,1.27,OZ+.02,GD,m) end
	O("OwBd",.46,OX,1.48,OZ,OW,k)
	for sx=-.225,.225,.45 do A("OwWg",.10,.36,.30,OX+sx,1.46,OZ-.02,OW,k) end
	A("OwTl",.12,.22,.10,OX,1.34,OZ-.20,OW,k)
	O("OwHd",.34,OX,1.74,OZ+.01,OW,k)
	for sx=-.12,.12,.24 do A("OwEr",.07,.14,.06,OX+sx,1.90,OZ-.02,OW,k) end
	for sx=-.08,.08,.16 do Q("OwEy",.035,.12,OX+sx,1.755,OZ+.18,GL,n) end
	A("OwBk",.07,.09,.07,OX,1.68,OZ+.185,GD,m)
	end
end

return build
