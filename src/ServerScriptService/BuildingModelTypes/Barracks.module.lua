-- BuildingModelTypes/Barracks (ModuleScript) - procedural model for Barracks
local function build(ctx)
    local add, addCyl, addBall, addDisc, addWedge = ctx.add, ctx.addCyl, ctx.addBall, ctx.addDisc, ctx.addWedge
    local ownerColor, level, model, tile, base, t, building, def = ctx.ownerColor, ctx.level, ctx.model, ctx.tile, ctx.base, ctx.t, ctx.building, ctx.def
	-- Medieval stone-and-timber guardhouse with a training yard
	-- (L2 archery butt, L3 armored knight stand + rooftop pennant).
	local E = Enum.Material
	local w,v,b,c,p,s,m,n,f,x,d,k = E.Wood,E.WoodPlanks,E.Brick,E.Cobblestone,E.Plaster,E.Slate,E.Metal,E.Neon,E.Fabric,E.SmoothPlastic,E.Sand,E.Concrete
	local ST,SL,PL,WD,W2,W3,SLT,IR,STL,GD,GL,SK,CR,CM,DK = Color3.fromRGB(132,122,110),Color3.fromRGB(168,158,142),Color3.fromRGB(230,216,190),Color3.fromRGB(66,46,32),Color3.fromRGB(122,86,52),Color3.fromRGB(154,118,76),Color3.fromRGB(62,72,92),Color3.fromRGB(58,62,72),Color3.fromRGB(176,184,196),Color3.fromRGB(244,202,90),Color3.fromRGB(255,196,108),Color3.fromRGB(200,172,120),Color3.fromRGB(194,74,58),Color3.fromRGB(240,228,202),Color3.fromRGB(26,28,36)
	local OC = ownerColor
	local function A(n,a,b,d1,X,Y,Z,C,M,y) return add("Bk"..n,Vector3.new(a,b,d1),Vector3.new(X,Y,Z),C,M,y) end
	local function Y(n,q,h,X,Y,Z,C,M) addCyl("Bk"..n,q,h,Vector3.new(X,Y,Z),C,M) end
	local function O(n,q,X,Y,Z,C,M) addBall("Bk"..n,q,Vector3.new(X,Y,Z),C,M) end
	local function V(n,a,b,d1,X,Y,Z,C,M,y) addWedge("Bk"..n,Vector3.new(a,b,d1),Vector3.new(X,Y,Z),C,M,y) end
	local function Q(n,t,q,X,Y,Z,C,M) add("Bk"..n,Vector3.new(t,q,q),Vector3.new(X,Y,Z),C,M,90,{Shape=Enum.PartType.Cylinder}) end
	local function R(n,t,q,X,Y,Z,C,M) add("Bk"..n,Vector3.new(t,q,q),Vector3.new(X,Y,Z),C,M,0,{Shape=Enum.PartType.Cylinder}) end
	local HX,HZ,HW,HD = -.82,-.96,2.64,2.34
	local EAVE,RH,RUN,LEN = 2.855,1.16,1.5,2.68
	local RIDGE = EAVE+RH
	local FZ,UZ,GZ = HZ+HD/2,HZ+(HD-.06)/2,HZ+LEN/2+.04
	-- plinth, brick lower storey, quoins, timber beam, plastered upper storey
	A("Pl",2.82,.3,2.52,HX,.595,HZ,ST,c)
	A("Lo",HW,1.35,HD,HX,1.42,HZ,ST,b)
	for sx=-1,1,2 do for sz=-1,1,2 do
		A("Q",.24,1.35,.24,HX+sx*1.29,1.42,HZ+sz*1.14,SL,k)
	end end
	A("Bm",HW+.14,.12,HD+.14,HX,2.155,HZ,WD,w)
	A("Up",HW-.06,.64,HD-.06,HX,2.535,HZ,PL,p)
	for _,sx in ipairs({-1.22,-.56,.56,1.22}) do A("StF",.13,.64,.09,HX+sx,2.535,UZ+.045,WD,w) end
	for _,sz in ipairs({-.75,.75}) do A("StR",.09,.64,.13,HX+1.335,2.535,HZ+sz,WD,w) end
	A("PlF",2.74,.1,.12,HX,2.82,UZ+.06,WD,w)
	-- facade: owner shield flanked by owner banners
	Q("ShRm",.1,.58,HX,2.5,UZ+.06,W3,w)
	Q("ShFc",.06,.46,HX,2.5,UZ+.1,OC,x)
	O("ShBs",.17,HX,2.5,UZ+.14,GD,m)
	for sx=-1,1,2 do
		local bx = HX+sx*.89
		A("BnRd",.44,.06,.06,bx,2.7,UZ+.07,WD,w)
		A("Bn",.34,.42,.045,bx,2.44,UZ+.07,OC,f)
		A("BnHm",.34,.07,.05,bx,2.265,UZ+.075,GD,m)
		Q("BnEm",.035,.14,bx,2.45,UZ+.1,GD,m)
	end
	-- stone-framed plank door, iron straps, gold pulls, steps, arrow slits
	A("DmL",.18,1.16,.14,HX-.54,1.325,.26,SL,k)
	A("DmR",.18,1.16,.14,HX+.54,1.325,.26,SL,k)
	A("DmLt",1.36,.2,.17,HX,2.005,.26,SL,k)
	A("Door",.9,1.16,.1,HX,1.325,.255,W2,v)
	for _,sy in ipairs({1,1.64}) do A("DmSt",.9,.09,.045,HX,sy,.325,IR,m) end
	for sx=-.12,.12,.24 do O("DmPl",.12,HX+sx,1.32,.345,GD,m) end
	A("Stp1",1.44,.22,.34,HX,.555,.455,SL,k)
	A("Stp2",1.76,.14,.3,HX,.515,.775,SL,k)
	for sx=-.94,.94,1.88 do
		A("SlF",.2,.6,.08,HX+sx,1.62,FZ+.03,SL,k)
		A("Sl",.075,.48,.05,HX+sx,1.62,FZ+.075,DK,s)
	end
	-- glowing mullioned window on the yard-facing side wall
	A("WnF",.08,.64,.74,.53,1.55,-.8,WD,w)
	A("WnG",.06,.5,.6,.57,1.55,-.8,GL,n)
	A("WnV",.045,.5,.06,.605,1.55,-.8,WD,w)
	A("WnH",.045,.06,.6,.605,1.55,-.8,WD,w)
	-- slate gable roof, owner ridge cap, gold finial, round gable window
	V("RfL",LEN,RH,RUN,HX-RUN/2,EAVE+RH/2,HZ,SLT,s,90)
	V("RfR",LEN,RH,RUN,HX+RUN/2,EAVE+RH/2,HZ,SLT,s,-90)
	V("GbL",.08,RH,RUN,HX-RUN/2,EAVE+RH/2,GZ,PL,p,90)
	V("GbR",.08,RH,RUN,HX+RUN/2,EAVE+RH/2,GZ,PL,p,-90)
	A("RdC",.28,.16,LEN+.06,HX,RIDGE+.055,HZ,OC,s)
	O("Fin",.2,HX,RIDGE+.19,HZ+LEN/2-.05,GD,m)
	local WY = EAVE+.485
	A("GbBm",1.84,.11,.1,HX,EAVE+.085,GZ+.06,WD,w)
	Q("GbWf",.1,.76,HX,WY,GZ+.08,WD,w)
	Q("GbWg",.06,.56,HX,WY,GZ+.135,GL,n)
	A("GbWv",.045,.54,.055,HX,WY,GZ+.18,WD,w)
	A("GbWh",.54,.055,.045,HX,WY,GZ+.18,WD,w)
	-- yard: stepping stones, flagpole
	Y("Stn1",.64,.1,HX+.02,.495,1.22,SL,k)
	Y("Stn2",.52,.1,HX+.22,.485,1.66,SL,k)
	local PX,PZ = -2.36,1.68
	Y("PlBs",.36,.16,PX,.525,PZ,SL,k)
	Y("Pole",.085,2.5,PX,1.82,PZ,WD,w)
	O("PlBl",.16,PX,3.11,PZ,GD,m)
	A("Flag",.6,.34,.045,PX+.32,2.8,PZ,OC,f)
	Q("FlEm",.04,.17,PX+.32,2.8,PZ+.035,GD,m)
	-- armory rack with two spears
	local RX,RZ = 1.82,.44
	for sx=-.44,.44,.88 do A("RkP",.11,1.12,.11,RX+sx,1.005,RZ,WD,w) end
	for _,sy in ipairs({.86,1.4}) do A("RkB",1,.09,.09,RX,sy,RZ,W2,v) end
	for sx=-.2,.2,.4 do
		local bx = RX+sx
		A("SpS",.055,1.42,.055,bx,1.155,RZ+.09,W3,w)
		A("SpC",.085,.08,.085,bx,1.885,RZ+.09,GD,m)
		A("SpT",.11,.26,.07,bx,2.055,RZ+.09,STL,m)
	end
	-- training dummy
	local DX,DZ = 1.22,1.82
	Y("DmBs",.44,.16,DX,.525,DZ,ST,c)
	Y("DmPl",.09,1.42,DX,1.315,DZ,WD,w)
	A("DmAr",1.12,.09,.09,DX,1.63,DZ,W2,v)
	for _,sx in ipairs({-.58,.58}) do O("DmHd",.19,DX+sx,1.63,DZ,SK,d) end
	A("DmBd",.46,.62,.3,DX,1.37,DZ,SK,f)
	A("DmBt",.49,.09,.33,DX,1.24,DZ,WD,w)
	Q("DmT1",.045,.32,DX,1.47,DZ+.165,CR,f)
	Q("DmT2",.045,.21,DX,1.47,DZ+.195,CM,f)
	Q("DmT3",.04,.1,DX,1.47,DZ+.222,CR,f)
	O("DmH",.34,DX,1.92,DZ,SK,f)
	-- arrow barrel with steel-tipped arrows
	local BX,BZ = -1.92,1.22
	Y("Brl",.58,.58,BX,.735,BZ,W2,v)
	for _,sy in ipairs({.62,.9}) do Y("BrlH",.62,.07,BX,sy,BZ,IR,m) end
	for i,q in ipairs({{-.09,-.06,.5},{.1,.01,.42},{0,.12,.36}}) do
		local ax,az,al = BX+q[1],BZ+q[2],q[3]
		local ay = 1.025+al/2-.1
		A("Arr"..i,.05,al,.05,ax,ay,az,W3,w)
		A("ArrT"..i,.07,.1,.07,ax,ay+al/2+.05,az,STL,m)
		A("ArrF"..i,.12,.12,.045,ax,ay+al/2-.14,az,CM,f)
	end
	if level >= 2 then
		-- archery butt on a timber frame, target face toward the yard
		local AX,AZ = 2.1,-.7
		A("AtB",.12,.1,1,AX-.1,.495,AZ,WD,w)
		for _,sz in ipairs({-.4,.4}) do A("AtP",.11,1.18,.11,AX-.1,1.035,AZ+sz,WD,w) end
		A("AtT",.1,.09,.96,AX-.1,1.56,AZ,W2,v)
		A("AtBt",.36,.96,.86,AX+.06,.925,AZ,SK,d)
		for _,sy in ipairs({.68,1.24}) do A("AtSt",.38,.06,.88,AX+.06,sy,AZ,W2,w) end
		R("AtD1",.06,.7,AX+.25,.94,AZ,CR,f)
		R("AtD2",.05,.5,AX+.285,.94,AZ,CM,f)
		R("AtD3",.05,.3,AX+.32,.94,AZ,CR,f)
		R("AtD4",.045,.12,AX+.355,.94,AZ,GD,m)
	end
	if level >= 3 then
		-- armored knight stand with owner surcoat, shield and spear
		local KX,KZ = 2.24,1.2
		Y("KnBs",.58,.15,KX,.52,KZ,SL,k)
		for sx=-.115,.115,.23 do
			A("KnFt",.15,.1,.26,KX+sx,.645,KZ+.02,STL,m)
			A("KnLg",.13,.44,.15,KX+sx,.915,KZ,STL,m)
		end
		A("KnFl",.38,.14,.26,KX,1.17,KZ,IR,m)
		A("KnTo",.44,.44,.28,KX,1.4,KZ,STL,m)
		A("KnSc",.36,.52,.045,KX,1.35,KZ+.16,OC,f)
		Q("KnEm",.035,.15,KX,1.46,KZ+.2,GD,m)
		A("KnBl",.47,.08,.31,KX,1.24,KZ,WD,w)
		A("KnBk",.1,.1,.045,KX,1.24,KZ+.195,GD,m)
		for _,sx in ipairs({-.29,.29}) do
			A("KnAr",.12,.4,.14,KX+sx,1.32,KZ,IR,m)
			O("KnPl",.25,KX+sx*.98,1.56,KZ,STL,m)
		end
		O("KnGh",.155,KX-.35,1.14,KZ+.08,STL,m)
		Y("KnSp",.06,2.12,KX-.35,1.54,KZ+.08,W3,w)
		Y("KnSC",.095,.08,KX-.35,2.52,KZ+.08,GD,m)
		A("KnST",.12,.3,.07,KX-.35,2.75,KZ+.08,STL,m)
		R("KnSR",.09,.64,KX+.345,1.34,KZ+.02,W3,w)
		R("KnSF",.07,.52,KX+.39,1.34,KZ+.02,OC,x)
		O("KnSB",.17,KX+.46,1.34,KZ+.02,GD,m)
		Y("KnGg",.24,.1,KX,1.65,KZ,IR,m)
		O("KnHd",.36,KX,1.84,KZ,STL,m)
		A("KnVs",.29,.06,.05,KX,1.87,KZ+.165,DK,s)
		A("KnVv",.06,.2,.05,KX,1.79,KZ+.17,DK,s)
		O("KnP1",.2,KX,2.1,KZ+.04,OC,f)
		O("KnP2",.24,KX,2.14,KZ-.04,OC,f) O("KnP3",.2,KX,2.11,KZ-.16,OC,f) O("KnP4",.14,KX,2.05,KZ-.26,OC,f)
		local TZ = HZ+.86
		Y("TP",.07,.8,HX,RIDGE+.48,TZ,WD,w)
		O("TB",.15,HX,RIDGE+.92,TZ,GD,m)
		A("TF",.62,.3,.05,HX+.33,RIDGE+.74,TZ,OC,f)
		Q("TE",.035,.15,HX+.33,RIDGE+.74,TZ+.035,GD,m)
	end
end

return build
