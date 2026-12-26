-- BuildingModelTypes/Watchtower (ModuleScript) - procedural model for Watchtower
local function build(ctx)
    local add, addCyl, addBall, addDisc, addWedge = ctx.add, ctx.addCyl, ctx.addBall, ctx.addDisc, ctx.addWedge
    local ownerColor, level, model, tile, base, t, building, def = ctx.ownerColor, ctx.level, ctx.model, ctx.tile, ctx.base, ctx.t, ctx.building, ctx.def
-- Medieval stone watchtower: cobble shaft with light stone pilasters, string
-- course, crenellated parapet with owner stripe, beacon brazier + owner
-- pennant, arched door, torch post, palisade fence + alarm bell;
-- L2 stone well; L3 owner banners + corner fire bowls.
local E = Enum.Material
local w,v,c,s,m,n,f,x,d,k = E.Wood,E.WoodPlanks,E.Cobblestone,E.Slate,E.Metal,E.Neon,E.Fabric,E.SmoothPlastic,E.Sand,E.Concrete
local STN,SL,WD,W2,W3,IR,GD,GL,SK,DK,FIRE,GLOR,WTR = Color3.fromRGB(142,134,122),Color3.fromRGB(198,186,164),Color3.fromRGB(64,44,30),Color3.fromRGB(118,82,50),Color3.fromRGB(164,124,80),Color3.fromRGB(56,60,68),Color3.fromRGB(244,202,90),Color3.fromRGB(255,196,108),Color3.fromRGB(188,160,116),Color3.fromRGB(30,28,26),Color3.fromRGB(255,120,48),Color3.fromRGB(255,206,104),Color3.fromRGB(64,112,140)
local OC = ownerColor
local function A(nm,a,b,d1,X,Y,Z,C,M,y) return add("Wt"..nm,Vector3.new(a,b,d1),Vector3.new(X,Y,Z),C,M,y) end
local function Y(nm,q,h,X,Y,Z,C,M) addCyl("Wt"..nm,q,h,Vector3.new(X,Y,Z),C,M) end
local function O(nm,q,X,Y,Z,C,M) return addBall("Wt"..nm,q,Vector3.new(X,Y,Z),C,M) end
local function Q(nm,t,q,X,Y,Z,C,M) add("Wt"..nm,Vector3.new(t,q,q),Vector3.new(X,Y,Z),C,M,90,{Shape=Enum.PartType.Cylinder}) end
local HX,HZ = -.35,-.55
local FZ,RX = HZ+1.20,HX+1.20
-- plinth, cobble shaft, stone corner pilasters, string course, cornice, deck
A("Pl",2.70,.32,2.70,HX,.605,HZ,SL,k)
A("Sh",2.40,3.30,2.40,HX,2.415,HZ,STN,c)
for sd=-1,1,2 do for q=-1,1,2 do A("Qn",.24,3.30,.24,HX+sd*1.20,2.415,HZ+q*1.20,SL,k) end end
A("Sc",2.52,.14,2.52,HX,2.40,HZ,SL,k)
A("Cn",2.60,.16,2.60,HX,4.05,HZ,SL,k)
A("Cb",2.76,.14,2.76,HX,4.155,HZ,SL,k)
A("Dk",2.84,.14,2.84,HX,4.26,HZ,SL,k)
A("Wd",2.46,.06,2.46,HX,4.36,HZ,W2,v)
-- crenellated parapet with owner stripe + merlons
for sd=-1,1,2 do
	A("PpS",.18,.42,2.86,HX+sd*1.34,4.54,HZ,STN,c)
	A("PpF",2.50,.42,.18,HX,4.54,HZ+sd*1.34,STN,c)
	A("OBdF",2.44,.13,.03,HX,4.54,HZ+sd*1.44,OC,x)
	A("OBdS",.03,.13,2.44,HX+sd*1.44,4.54,HZ,OC,x)
end
for _,q in ipairs({-1.02,-.34,.34,1.02}) do
	for sd=-1,1,2 do
		A("MrF",.38,.30,.20,HX+q,4.90,HZ+sd*1.34,SL,k)
		A("MrS",.20,.30,.38,HX+sd*1.34,4.90,HZ+q,SL,k)
	end
end
-- stone-framed arrow slits on all four faces
for sd=-1,1,2 do
	for q=-1,1,2 do
		A("SlF",.26,.66,.06,HX+q*.42,3.05,HZ+sd*1.235,SL,k)
		A("SlD",.10,.50,.05,HX+q*.42,3.05,HZ+sd*1.26,DK,s)
		A("SlSF",.06,.66,.26,HX+sd*1.235,3.05,HZ+q*.42,SL,k)
		A("SlSD",.05,.50,.10,HX+sd*1.26,3.05,HZ+q*.42,DK,s)
	end
end
-- stone doorway: jambs, lintel + gold boss, oak door, iron straps, pull, steps
for sd=-1,1,2 do A("DmJm",.20,1.14,.14,HX+sd*.47,1.34,FZ+.04,SL,k) end
A("DmLt",1.24,.20,.16,HX,2.00,FZ+.05,SL,k)
O("DmBs",.12,HX,2.0,FZ+.15,GD,m)
A("Door",.72,1.12,.10,HX,1.33,FZ+.05,W2,v)
for _,sy in ipairs({1.02,1.66}) do A("DmSt",.72,.08,.045,HX,sy,FZ+.115,IR,m) end
O("DmPl",.12,HX+.16,1.30,FZ+.16,GD,m)
A("Stp1",1.40,.22,.38,HX,.555,FZ+.24,SL,k)
A("Stp2",1.66,.14,.30,HX,.515,FZ+.57,SL,k)
-- beacon brazier on stone pedestal, iron bowl, embers + flames + light
Y("BcPd",.56,.34,HX,4.56,HZ,SL,k)
Y("BcBw",.88,.26,HX,4.86,HZ,IR,m)
Y("BcRm",.96,.08,HX,4.99,HZ,IR,m)
local em = O("BcEm",.52,HX,5.06,HZ,FIRE,n)
O("BcF1",.46,HX,5.26,HZ,GLOR,n)
O("BcF2",.30,HX+.07,5.50,HZ-.05,FIRE,n)
O("BcF3",.20,HX-.10,5.44,HZ+.09,GLOR,n)
if em then
	local bl = Instance.new("PointLight")
	bl.Color = Color3.fromRGB(255,150,64)
	bl.Brightness = 1.4 bl.Range = 11 bl.Shadows = false
	bl.Parent = em
end
-- owner pennant on pole beside the beacon
local FX,FZ2 = HX-.98,HZ-.98
Y("PlP",.07,1.80,FX,5.29,FZ2,WD,w)
O("PlBl",.17,FX,6.27,FZ2,GD,m)
A("Fl",.60,.34,.045,FX+.33,5.99,FZ2,OC,f)
Q("FlEm",.04,.17,FX+.33,5.99,FZ2+.035,GD,m)
-- yard: palisade fence, standing torch with light, alarm bell frame
for _,z in ipairs({1.02,1.28,1.54,1.80}) do Y("FnP",.15,.95,-2.55,.92,z,W3,v) end
for _,y in ipairs({.72,1.12}) do A("FnR",.08,.10,1.00,-2.55,y,1.41,WD,w) end
Y("TcBs",.32,.14,-1.40,.515,1.62,SL,k)
A("TcP",.10,1.30,.10,-1.40,1.23,1.62,WD,w)
Y("TcDs",.36,.10,-1.40,1.90,1.62,IR,m)
local tf = O("TcF1",.24,-1.40,2.04,1.62,FIRE,n)
O("TcF2",.14,-1.40,2.16,1.62,GLOR,n)
if tf then
	local tl = Instance.new("PointLight")
	tl.Color = Color3.fromRGB(255,150,70)
	tl.Brightness = 1.0 tl.Range = 7.5 tl.Shadows = false
	tl.Parent = tf
end
for sd=-1,1,2 do A("BlP",.11,1.60,.11,2.05+sd*.43,1.245,1.55,WD,w) end
A("BlCb",1.20,.12,.12,2.05,2.06,1.55,WD,w)
Y("BlHk",.10,.10,2.05,1.99,1.55,GD,m)
O("BlBl",.36,2.05,1.76,1.55,GD,m)
Y("BlRm",.34,.06,2.05,1.585,1.55,GD,m)
O("BlCl",.10,2.05,1.54,1.55,IR,m)
A("BlRp",.035,.46,.035,2.05,1.30,1.55,SK,d)
O("BlPn",.09,2.05,1.05,1.55,GD,m)
if level >= 2 then
	-- stone well with timber frame, rope + hanging bucket
	local WX,WZ = 2.15,-.65
	Y("WlBs",.82,.66,WX,.775,WZ,STN,c)
	Y("WlWt",.66,.05,WX,1.10,WZ,WTR,x)
	for sd=-1,1,2 do A("WlP",.10,1.05,.10,WX+sd*.48,1.545,WZ,WD,w) end
	A("WlCb",1.16,.10,.10,WX,2.02,WZ,WD,w)
	A("WlRp",.045,.50,.045,WX,1.69,WZ,SK,d)
	A("WlBk",.26,.28,.26,WX,1.31,WZ,W3,v)
	A("WlBdB",.28,.06,.28,WX,1.39,WZ,IR,m)
end
if level >= 3 then
	-- owner banners on the tower front + fire bowls on front merlons
	for sd=-1,1,2 do
		local bx = HX+sd*.86
		A("BnRd",.46,.06,.06,bx,3.62,FZ+.06,WD,w)
		A("BnCl",.38,.92,.045,bx,3.12,FZ+.06,OC,f)
		A("BnHm",.38,.07,.05,bx,2.70,FZ+.065,GD,m)
		Q("BnEm",.04,.16,bx,3.24,FZ+.095,GD,m)
		local cx = HX+sd*1.02
		Y("CbBw",.24,.08,cx,5.09,HZ+1.34,IR,m)
		O("CbFl",.20,cx,5.22,HZ+1.34,GLOR,n)
	end
end
end

return build
