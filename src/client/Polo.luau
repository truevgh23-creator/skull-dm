-- Stadium race kit. The goggles belong to the cap, leaving the face free to mix.
local V, rgb = Vector3.new, Color3.fromRGB
local CF, rot = CFrame.new, CFrame.Angles
local sides = {-1,1}
local black, graphite, piping = rgb(24,28,37), rgb(39,44,55), rgb(65,72,89)
local scarlet, red, wine = rgb(202,48,57), rgb(168,34,43), rgb(115,24,36)
local white, steel = rgb(246,242,230), rgb(161,170,174)
local leather, blue, glass = rgb(29,46,61), rgb(71,97,128), rgb(36,58,77)
local metal = {metal=true}

local function cap(m,_,k)
	local h=m.head
	k.box(h,V(.262,.212,.1),V(0,.112,.095),black)
	k.box(h,V(.276,.083,.281),V(0,.239,0),red)
	k.box(h,V(.314,.207,.335),V(0,.263,.004),red).oval=true
	k.box(h,V(.104,.214,.346),V(0,.264,.006),graphite).oval=true
	k.box(h,V(.265,.024,.094),V(0,.205,-.125),black,{rx=.08})
	k.box(h,V(.309,.048,.29),V(0,.236,0),piping)
	k.box(h,V(.046,.026,.046),V(0,.265,-.172),steel,metal)
	for _,s in sides do
		k.box(h,V(.05,.17,.213),V(.129*s,.173,.006),red)
		k.box(h,V(.052,.182,.162),V(.132*s,.068,.015),graphite,{rx=-.12})
		k.box(h,V(.054,.065,.187),V(.136*s,.126,.003),black)
		for i=-1,1 do
			k.box(h,V(.012,.035,.023),V(.162*s,.128,.004+i*.033),white,{rx=-.18})
		end
		k.box(h,V(.019,.032,.032),V(.161*s,.015,.013),steel,metal).primitive=Enum.PartType.Cylinder
		local tab=k.box(h,V(.021,.086,.03),V(.143*s,-.043,.022),leather)
		k.anim(function(t,motion)
			tab.cf=CF(.143*s,-.009,.022)*rot(-.17-motion.lift,.04,.05*math.sin(3*t)+motion.sway)*CF(0,-.041,0)
		end)
		local frame=k.box(h,V(.133,.087,.055),V(.072*s,.265,-.143),black,{ry=-s*.28,rz=-s*.26})
		k.box(frame,V(.127,.079,.023),V(0,0,-.025),steel,metal)
		k.box(frame,V(.108,.058,.015),V(0,0,-.04),glass)
		k.box(frame,V(.076,.01,.006),V(-.007,.016,-.05),rgb(155,205,216),{rz=.08})
		k.box(h,V(.014,.056,.03),V(.158*s,.232,-.064),steel,metal)
	end
end

local function face(m,_,k)
	local h=m.head
	for _,s in sides do
		k.box(h,V(.071,.014,.009),V(.061*s,.176,-.123),black,{rz=.17*s})
		k.box(h,V(.06,.029,.01),V(.057*s,.144,-.124),white)
		k.box(h,V(.029,.032,.011),V(.054*s,.145,-.132),rgb(55,32,28))
		k.box(h,V(.07,.011,.011),V(.063*s,.157,-.135),black,{rz=.095*s})
		k.box(h,V(.01,.01,.006),V(.054*s+.006,.149,-.141),white)
	end
	k.box(h,V(.076,.014,.009),V(.008,.055,-.124),rgb(124,49,44),{rz=.025})
end

-- Raised lettering survives both the game camera and wardrobe ViewportFrames.
-- Local +X is on the left when viewed from the front.
local glyphs={
	P={{0,0,1,0},{0,0,0,2},{1,0,1,1},{0,1,1,1}},
	O={{0,0,1,0},{0,0,0,2},{1,0,1,2},{0,2,1,2}},
	L={{0,0,0,2},{0,2,1,2}},
	["1"]={{.58,0,.58,2},{.1,.3,.58,0},{.17,2,1,2}},
	["9"]={{0,0,1,0},{0,0,0,1},{1,0,1,2},{0,1,1,1},{0,2,1,2}},
	["2"]={{0,0,1,0},{1,0,1,1},{0,1,1,1},{0,1,0,2},{0,2,1,2}},
}
local function printLine(k,p,word,at,step,w,h,stroke,color)
	for i=1,#word do
		local x=(2.5-i)*step+w/2
		for _,line in glyphs[word:sub(i,i)] do
			local x1,y1,x2,y2=table.unpack(line)
			local dx,dy=(x2-x1)*w,(y2-y1)*h/2
			local center=at+V(x-(x1+x2)*w*.5,h*(.5-(y1+y2)*.25),0)
			k.box(p,V(math.sqrt(dx*dx+dy*dy)+stroke,stroke,.006),center,color,{rz=math.atan2(dy,dx)})
		end
	end
end

local function jacket(m,_,k)
	local c=m.chest
	k.cut(m.abdomen,V(-.072,.013,-.024))
	k.cut(m.torso,V(-.031,.003,.008))
	k.box(c,V(.22,.094,.21),V(0,.49,.004),black)
	k.box(c,V(.014,.061,.014),V(0,.509,-.105),steel,metal)
	k.box(c,V(.35,.133,.237),V(0,.308,0),red)
	k.box(m.waist,V(.26,.162,.194),V(0,.178,0),red)
	k.box(m.waist,V(.28,.031,.209),V(0,.12,0),wine)
	k.box(m.waist,V(.012,.149,.011),V(0,.169,-.101),black)
	printLine(k,c,"POLO",V(0,.428,-.12),.073,.043,.063,.01,white)
	local bib=k.box(c,V(.26,.153,.015),V(0,.29,-.13),white)
	printLine(k,bib,"1992",V(0,-.006,-.014),.056,.031,.078,.01,black)
	k.box(bib,V(.043,.014,.007),V(.087,.058,-.012),red)
	k.box(bib,V(.021,.014,.008),V(.1,.061,-.016),leather)
	k.box(bib,V(.113,.012,.008),V(-.015,.057,-.013),graphite)
	k.box(bib,V(.164,.006,.007),V(0,-.064,-.012),piping)
	for i,arm in m.arms do
		local s=2*i-3
		k.box(c,V(.128,.047,.193),V(.21*s,.486,.005),red,{rz=-s*.21})
		k.panel(arm[1],.159,.163,0,0,.015,.98,graphite)
		k.panel(arm[1],.038,.148,.072*s,0,.015,.991,red)
		k.panel(arm[1],.02,.089,.092*s,0,.19,.54,white)
		k.panel(arm[1],.012,.052,.107*s,0,.24,.46,scarlet)
		k.panel(arm[2],.145,.147,0,0,-.02,.84,graphite)
		k.panel(arm[2],.033,.136,.066*s,0,0,.84,red)
		for j=0,3 do
			k.panel(arm[2],.016,.082,.084*s,0,.066+.14*j,.171+.14*j,white)
		end
	end
end

local function beltPack(m,_,k)
	-- The back slot is a low belt pouch, keeping the jacket silhouette clear.
	local p=k.box(m.chest,V(.289,.146,.1),V(0,.136,.149),wine)
	k.box(p,V(.272,.085,.042),V(0,.035,.052),red)
	k.box(p,V(.279,.023,.013),V(0,0,.078),black)
	for _,s in sides do
		k.box(p,V(.026,.121,.016),V(.089*s,0,.076),graphite)
		k.box(p,V(.036,.029,.018),V(.089*s,0,.089),steel,metal)
	end
end

local function gloves(m,_,k)
	for _,arm in m.arms do
		k.panel(arm[2],.15,.152,0,0,.79,.904,black)
		k.panel(arm[2],.14,.135,0,0,.9,1,blue)
		k.panel(arm[3],.137,.14,0,0,0,.65,leather)
		k.panel(arm[3],.084,.014,0,.075,.025,.6,blue)
	end
end

local function pants(m,_,k)
	local belt=m.hips[2]
	k.cut(m.hips[1],V(-.018,0,-.014))
	k.cut(belt,V(-.046,0,-.042))
	k.box(belt,V(.377,.09,.239),V(),red)
	k.box(belt,V(.385,.053,.249),V(),black)
	k.box(belt,V(.084,.056,.024),V(0,0,-.133),piping,{metal=true})
	for i,leg in m.legs do
		local s=2*i-3
		local a,b=leg[1],leg[2]
		k.cut(a,V(-.021,-.024,0))
		k.cut(b,V(-.026,-.036,0))
		k.box(belt,V(.023,.081,.017),V(.116*s,0,-.125),wine)
		k.panel(a,.028,.147,.09*s,.003,.02,.78,red)
		k.panel(a,.021,.021,.081*s,.102,.335,.827,scarlet,{ry=-s*.096})
		k.panel(a,.198,.216,0,0,.745,.826,red)
		k.panel(a,.195,.211,0,0,.837,.978,black)
		k.panel(b,.19,.212,0,0,-.025,.623,red)
		k.panel(b,.193,.213,0,0,.024,.094,wine)
		k.panel(b,.068,.04,.037*s,.11,.14,.437,red)
		k.panel(b,.079,.045,.037*s,.109,.131,.207,wine)
		k.panel(b,.021,.015,.036*s,.134,.176,.273,steel,metal)
		k.panel(b,.203,.221,0,0,.564,.671,red,{rx=.076})
		k.panel(b,.183,.193,0,0,.653,.737,wine)
		k.panel(b,.016,.045,-.096*s,.017,.445,.655,white)
	end
	local tail=k.box(belt,V(.044,.412,.018),V(),black)
	k.anim(function(t,motion)
		tail.cf=CF(-.191,.012,-.117)*rot(-.09-motion.lift,.18,-.21+.047*math.sin(t*3)+motion.sway*.33)*CF(0,-.206,0)
	end)
end

local function boots(m,_,k)
	for i,leg in m.legs do
		local s,p=2*i-3,leg[3]
		k.cut(p,V(-.014,-.012,-.015))
		k.cut(leg[4],V(-.01,0,-.006))
		k.box(p,V(.163,.185,.18),V(0,.112,.044),leather)
		k.box(p,V(.169,.031,.189),V(0,.188,.044),black)
		k.box(p,V(.186,.043,.322),V(0,-.038,-.003),white)
		k.box(p,V(.183,.059,.079),V(0,-.002,-.123),white)
		k.box(p,V(.019,.176,.069),V(-.08*s,.103,.071),white,{rx=.16})
		k.box(p,V(.11,.024,.056),V(0,.051,-.063),graphite,{rx=.19})
		for j=-1,1 do k.box(p,V(.015,.01,.043),V(.029*j,.061,-.074),white,{rx=.23,ry=.14}) end
	end
end

return {id="polo",name="Polo Prodigy",case="legendary",collection="arcade",
	about="Stadium 1992. Racing cap, raised goggles and two-tone boots.",parts={
		head={"Stadium Cap",{covers=true,swatch=red,build=cap,lift=.12}},
		face={"Trackside",{skin=rgb(187,121,85),swatch=leather,build=face}},
		top={"Polo 1992",{jacket=graphite,sleeve=graphite,belt=red,build=jacket}},
		back={"Stadium Pouch",{swatch=wine,build=beltPack}},
		hands={"Driving Gloves",{hands=blue,build=gloves}},
		legs={"Alpine Track Pants",{pants=black,build=pants}},
		shoes={"Two-Tone Boots",{shoe=leather,build=boots}},
	}}
