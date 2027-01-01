-- Shared tailoring for the two skate cuts and the track set. Each slot works alone.
local V, rgb = Vector3.new, Color3.fromRGB
local CF, rot = CFrame.new, CFrame.Angles
local sides = {-1,1}
local ink, coal, chalk = rgb(19,19,25), rgb(39,40,47), rgb(246,239,215)
local steel, metal = rgb(195,204,217), {metal=true}
local denim, wash, seam = rgb(46,66,100), rgb(59,83,122), rgb(108,132,161)
local green, lime = rgb(20,103,78), rgb(195,242,80)
local wine, cherry, amber = rgb(99,22,44), rgb(167,43,48), rgb(254,149,35)
local khaki = rgb(117,113,89)
local canvas, pocket, flap = rgb(168,155,131), rgb(158,145,121), rgb(145,133,111)
local midnight, blue, red, ice = rgb(16,28,58), rgb(36,74,177), rgb(231,39,50), rgb(235,247,252)
local hair = rgb(39,24,42)

local function badge(k,p,at,size,color)
	local mark=k.box(p,V(size,size,.012),at,color,{rz=math.pi/4})
	k.box(mark,V(size*.46,size*.46,.009),V(0,0,-.008),ink)
end

local function cap(m,_,k)
	local h=m.head
	k.box(h,V(.279,.162,.179),V(0,.162,.058),coal)
	for _,s in sides do
		k.box(h,V(.058,.136,.104),V(s*.126,.138,.016),coal,{rz=.22*s})
		k.box(h,V(.071,.109,.085),V(s*.122,.083,.101),ink,{rz=-.29*s})
	end
	local crown=k.box(h,V(.311,.111,.301),V(0,.249,.005),green,{rz=-.085,ry=-.38})
	k.box(crown,V(.258,.055,.254),V(0,.064,0),green)
	k.box(crown,V(.041,.02,.041),V(0,.097,0),ink)
	k.box(crown,V(.298,.024,.153),V(0,-.036,.209),ink,{rx=-.12})
	k.box(crown,V(.115,.046,.017),V(0,-.038,-.15),ink)
	k.box(crown,V(.087,.012,.022),V(0,-.046,-.155),chalk)
	badge(k,crown,V(.088,.007,-.157),.047,lime)
end

local function shades(m,_,k)
	k.box(m.head,V(.262,.021,.029),V(0,.153,-.127),ink)
	for _,s in sides do
		k.box(m.head,V(.106,.066,.027),V(s*.061,.141,-.144),ink,{rz=s*.09})
		k.box(m.head,V(.064,.009,.009),V(s*.061,.155,-.16),steel,{rz=.15})
		k.box(m.head,V(.025,.034,.023),V(s*.13,.066,-.03),steel,metal)
	end
end

local function skullTee(m,_,k)
	local c=m.chest
	k.cut(m.torso,V(.027,.016,.028))
	k.cut(m.abdomen,V(.066,.049,.035))
	k.box(m.waist,V(.387,.038,.245),V(0,.087,0),coal)
	k.box(c,V(.22,.047,.234),V(0,.505,0),ink)
	for i,arm in m.arms do
		local s=2*i-3
		k.panel(arm[1],.192,.191,0,0,-.013,.81,ink)
		k.panel(arm[1],.198,.197,0,0,.76,.86,coal)
		k.panel(arm[1],.165,.164,0,0,.855,1,chalk)
		k.panel(arm[2],.131,.13,0,0,0,.87,rgb(202,199,183))
		k.box(c,V(.018,.155,.012),V(.059*s,.458,-.134),steel,{rz=-s*.94})
		k.box(c,V(.28,.023,.012),V(0,.335,-.133),green,{rz=s*.53})
	end
	-- Screen printed skull with a slanted split jaw.
	k.box(c,V(.148,.085,.014),V(0,.348,-.144),chalk)
	k.box(c,V(.094,.038,.014),V(0,.296,-.144),chalk)
	for _,s in sides do
		k.box(c,V(.044,.029,.01),V(.039*s,.34,-.155),ink,{rz=.28*s})
		k.box(c,V(.011,.023,.01),V(.017*s,.285,-.155),ink)
	end
	badge(k,c,V(0,.413,-.149),.038,lime)
end

local function denimShorts(m,_,k)
	local belt=m.hips[2]
	k.box(belt,V(.44,.077,.296),V(0,-.008,0),ink)
	k.box(belt,V(.138,.088,.027),V(0,-.006,-.156),steel,metal).oval=true
	k.box(belt,V(.104,.062,.021),V(0,-.006,-.168),coal).oval=true
	k.box(belt,V(.018,.06,.012),V(0,-.006,-.178),chalk)
	k.box(belt,V(.05,.016,.012),V(0,.002,-.179),chalk)
	k.box(m.hips[1],V(.446,.174,.283),V(0,-.057,0),denim)
	for i,leg in m.legs do
		local s=2*i-3
		local thigh,shin=leg[1],leg[2]
		k.cut(shin,V(-.043,-.055,0))
		k.box(belt,V(.029,.09,.019),V(.136*s,-.013,-.15),wash)
		-- Split at the knee: the below-knee hem swings with the shin.
		k.panel(thigh,.241,.291,.018*s,0,.005,.73,denim)
		k.panel(thigh,.258,.303,.023*s,0,.39,1.05,wash)
		k.panel(thigh,.012,.018,.151*s,.02,.06,1,seam)
		k.panel(thigh,.15,.16,.047*s,-.088,.12,.48,denim)
		k.panel(thigh,.15,.016,.047*s,-.17,.13,.159,seam)
		k.panel(thigh,.098,.013,.066*s,.149,.135,.165,seam,{ry=.41*s})
		k.panel(thigh,.017,.017,.027*s,.151,.094,.129,steel,metal)
		k.panel(thigh,.013,.012,.13*s,.08,.42,.965,seam)
		k.panel(thigh,.015,.017,-.071*s,.146,.035,.317,wash)
		k.panel(shin,.264,.308,.024*s,0,-.03,.319,wash)
		k.panel(shin,.274,.317,.025*s,0,.283,.36,denim)
		k.panel(shin,.276,.32,.025*s,0,.311,.327,seam)
		k.panel(shin,.15,.157,0,0,.33,.98,ink)
		k.panel(shin,.156,.163,0,0,.41,.438,coal)
	end
	for i=0,8 do
		local t=i/8
		local link=k.box(belt,V(.018,.038,.019),V(.045+.135*t,-.029-.107*math.sin(math.pi*t),-.183+.012*t^3),steel,metal)
		link.cf*=rot(0,0,math.cos(t*math.pi)*.86)
	end
end

local function deck(m,_,k)
	local p=k.box(m.chest,V(.212,.695,.034),V(0,.319,.184),ink,{rz=-.56})
	k.box(p,V(.216,.693,.018),V(0,0,.021),green)
	k.box(p,V(.125,.282,.012),V(0,0,.036),lime,{rz=-.32})
	k.box(p,V(.097,.097,.012),V(0,0,.044),ink,{rz=.785})
	for _,s in sides do
		k.box(p,V(.209,.117,.037),V(0,.389*s,.022),green,{rx=.37*s})
		k.box(p,V(.166,.047,.038),V(0,.455*s,.049),ink,{rx=.4*s})
		k.box(p,V(.084,.106,.045),V(0,.244*s,.04),coal)
		k.box(p,V(.23,.026,.032),V(0,.244*s,.073),steel,metal)
		for _,x in sides do
			k.box(p,V(.05,.079,.079),V(x*.104,s*.244,.072),chalk).primitive=Enum.PartType.Cylinder
			k.box(p,V(.012,.036,.036),V(x*.131,s*.244,.072),ink).primitive=Enum.PartType.Cylinder
		end
	end
end

local function highTops(m,_,k)
	for i,leg in m.legs do
		local shoe,s=leg[3],2*i-3
		k.box(shoe,V(.201,.165,.176),V(0,.073,.047),ink)
		k.box(shoe,V(.208,.044,.329),V(0,-.054,-.003),chalk)
		k.box(shoe,V(.21,.011,.331),V(0,-.047,-.003),coal)
		k.box(shoe,V(.198,.074,.08),V(0,-.005,-.124),chalk)
		k.box(shoe,V(.014,.069,.069),V(.102*s,.082,.046),chalk).primitive=Enum.PartType.Cylinder
		k.box(shoe,V(.017,.032,.032),V(.104*s,.082,.046),ink,{rx=.785})
		for j=0,3 do
			k.box(shoe,V(.138,.013,.017),V(0,.058+.021*j,-.095+.017*j),chalk,{ry=if j%2==0 then .14 else -.14})
		end
	end
end

local function beanie(m,_,k)
	local h=m.head
	k.box(h,V(.273,.21,.153),V(0,.121,.083),ink)
	for _,s in sides do
		k.box(h,V(.066,.201,.133),V(.124*s,.111,.008),ink,{rz=-.14*s})
		k.box(h,V(.051,.12,.064),V(.144*s,.068,.084),wine,{rz=.22*s})
	end
	k.box(h,V(.32,.078,.321),V(0,.222,0),amber)
	k.box(h,V(.298,.105,.28),V(0,.292,.012),amber)
	k.box(h,V(.245,.061,.254),V(-.014,.343,.026),amber,{rz=-.1})
	k.box(h,V(.081,.061,.012),V(-.065,.219,-.166),chalk)
	k.box(h,V(.051,.019,.012),V(-.065,.22,-.176),wine,{rz=-.27})
end

local function hockey(m,_,k)
	local c=m.chest
	k.cut(m.torso,V(.036,.029,.049))
	k.cut(m.abdomen,V(.072,.086,.058))
	k.box(c,V(.368,.132,.193),V(0,.484,.086),coal,{rx=.29})
	k.box(c,V(.291,.087,.264),V(0,.485,-.015),coal)
	k.box(m.waist,V(.33,.058,.249),V(0,.076,0),chalk)
	k.box(m.waist,V(.386,.025,.266),V(0,.116,0),amber)
	for i,arm in m.arms do
		local s=2*i-3
		k.panel(arm[1],.203,.201,0,0,-.045,.76,wine)
		k.panel(arm[1],.208,.206,0,0,.49,.62,chalk)
		k.panel(arm[1],.203,.196,0,0,.71,1,amber)
		k.panel(arm[2],.179,.178,0,0,0,.69,wine)
		k.panel(arm[2],.185,.184,0,0,.55,.64,chalk)
		k.box(c,V(.235,.046,.017),V(.095*s,.413,-.143),chalk,{rz=.47*s})
		k.box(c,V(.013,.127,.014),V(.049*s,.438,-.162),amber,{rz=-.1*s})
	end
	k.box(c,V(.123,.123,.026),V(0,.328,-.153),wine,{rz=.785})
	k.box(c,V(.025,.109,.016),V(-.016,.324,-.175),chalk,{rz=-.5})
	k.box(c,V(.025,.068,.016),V(.025,.317,-.175),amber,{rz=-.5})
end

local function cargos(m,_,k)
	k.box(m.hips[1],V(.449,.205,.289),V(0,-.046,0),canvas)
	for i,leg in m.legs do
		local s=2*i-3
		local a,b=leg[1],leg[2]
		k.panel(a,.247,.293,.017*s,0,0,1.04,canvas)
		k.panel(a,.073,.215,.142*s,0,.32,.78,pocket)
		k.panel(a,.084,.221,.145*s,0,.32,.43,flap)
		k.panel(a,.016,.047,.188*s,0,.395,.51,ink)
		k.panel(b,.239,.29,.018*s,0,-.04,.87,canvas)
		k.panel(b,.249,.299,.018*s,0,.54,.64,canvas,{rx=.09})
		k.panel(b,.244,.286,.018*s,0,.69,.879,canvas,{rx=-.08})
		k.panel(b,.226,.274,.017*s,0,.849,.95,canvas)
	end
	local strap=k.box(m.hips[1],V(.052,.311,.019),V(-.146,-.138,-.188),ink)
	k.anim(function(t,motion)
		strap.cf=CF(-.146,0,-.189)*rot(-motion.lift*.37,0,-.19+.085*math.sin(3*t)+motion.sway)*CF(0,-.143,0)
	end)
end

local function sling(m,_,k)
	local bag=k.box(m.chest,V(.358,.222,.145),V(0,.312,.214),ink,{rz=.23})
	k.box(bag,V(.284,.115,.045),V(-.018,-.018,.083),wine)
	k.box(bag,V(.233,.012,.014),V(-.018,.009,.11),amber)
	k.box(bag,V(.044,.045,.013),V(.071,-.042,.112),chalk,{rz=.785})
	for _,s in sides do
		k.box(m.chest,V(.071,.23,.041),V(.136*s,.409,.166),coal,{rz=-s*.18})
	end
	local can=k.box(bag,V(.216,.084,.084),V(.174,.041,.105),amber,{rz=1.53})
	can.primitive=Enum.PartType.Cylinder
	k.box(can,V(.051,.086,.086),V(.099,0,0),ink).primitive=Enum.PartType.Cylinder
	k.box(can,V(.036,.031,.031),V(.141,0,0),chalk)
end

local function trainers(m,_,k)
	for i,leg in m.legs do
		local s,p=2*i-3,leg[3]
		k.box(p,V(.225,.062,.35),V(0,-.048,-.008),ink)
		k.box(p,V(.23,.041,.344),V(0,-.024,-.009),chalk)
		k.box(p,V(.22,.08,.221),V(0,.029,-.045),wine)
		k.box(p,V(.154,.077,.109),V(0,.083,-.062),chalk,{rx=.28})
		k.box(p,V(.013,.037,.164),V(.111*s,.024,-.035),amber,{rx=.22})
		for j=0,2 do k.box(p,V(.154,.017,.024),V(0,.081+.014*j,-.124+.03*j),ink) end
	end
end

local function ponytail(m,_,k)
	local h=m.head
	k.box(h,V(.278,.153,.28),V(0,.223,.014),hair)
	k.box(h,V(.305,.059,.298),V(0,.234,0),red)
	k.box(h,V(.311,.017,.302),V(0,.248,0),ice)
	k.box(h,V(.232,.069,.209),V(.008,.296,.039),hair,{rx=-.11})
	k.box(h,V(.197,.068,.145),V(-.047,.315,.014),hair,{rz=-.29})
	k.box(h,V(.049,.084,.173),V(-.126,.31,.087),red,{rz=.22})
	for _,s in sides do
		k.box(h,V(.049,.179,.153),V(.128*s,.13,.043),hair,{rz=-s*.15})
		k.box(h,V(.034,.21,.045),V(.137*s,.072,-.098),hair,{rz=-s*.16})
		k.box(h,V(.032,.083,.073),V(.147*s,.125,.007),midnight)
		k.box(h,V(.02,.047,.048),V(.166*s,.126,.007),red).primitive=Enum.PartType.Cylinder
	end
	local root=k.box(h,V(.129,.115,.122),V(-.084,.326,.124),midnight)
	local pony=k.box(root,V(.167,.146,.219),V(0,.022,.122),hair)
	local tip=k.box(pony,V(.123,.14,.253),V(0,0,.184),hair)
	k.box(tip,V(.144,.152,.045),V(0,0,.059),red)
	k.box(tip,V(.052,.073,.193),V(.062,-.01,-.007),rgb(95,40,65),{ry=-.16})
	k.box(tip,V(.093,.082,.132),V(0,.006,.171),cherry,{rx=.24})
	k.anim(function(t,motion)
		local sway=.11*math.sin(3*t)+motion.sway
		pony.cf=rot(.27-.43*motion.lift,-.97+sway,0)*CF(0,.01,.111)
		tip.cf=CF(0,0,.086)*rot(.89-.53*motion.lift+.085*math.sin(3*t-.6),sway,0)*CF(0,0,.116)
	end)
end

local function visor(m,_,k)
	local h=m.head
	k.box(h,V(.288,.092,.047),V(0,.152,-.128),midnight)
	k.box(h,V(.239,.066,.023),V(0,.15,-.158),rgb(254,102,18))
	k.box(h,V(.242,.026,.014),V(0,.167,-.172),rgb(255,209,59))
	k.box(h,V(.06,.013,.008),V(-.067,.154,-.182),ice,{rz=.44})
	for _,s in sides do
		k.box(h,V(.046,.079,.117),V(.13*s,.15,-.088),blue,{ry=-s*.21})
		k.box(h,V(.037,.023,.014),V(s*.077,.082,-.122),red,{rz=.16*s})
	end
end

local function jacket(m,_,k)
	local c=m.chest
	k.cut(m.abdomen,V(-.093,.022,-.036))
	k.cut(m.torso,V(-.018,.015,.021))
	k.box(c,V(.088,.041,.018),V(.097,.284,-.125),red)
	k.box(m.waist,V(.253,.042,.192),V(0,.164,0),blue)
	k.box(m.waist,V(.229,.158,.18),V(0,.161,0),midnight)
	k.box(m.waist,V(.251,.045,.19),V(0,.12,0),red)
	k.box(c,V(.328,.067,.228),V(0,.254,0),blue)
	k.box(c,V(.306,.031,.214),V(0,.21,0),midnight)
	k.box(c,V(.267,.092,.228),V(0,.486,0),midnight)
	k.box(c,V(.274,.019,.232),V(0,.518,0),ice)
	k.box(c,V(.021,.307,.017),V(0,.358,-.137),midnight)
	for i,arm in m.arms do
		local s=2*i-3
		k.box(c,V(.159,.066,.014),V(.092*s,.401,-.127),red,{rz=s*.44})
		k.box(c,V(.158,.021,.014),V(.092*s,.35,-.127),blue,{rz=s*.44})
		k.box(c,V(.113,.087,.213),V(.178*s,.481,0),red,{rz=-s*.19})
		k.panel(arm[1],.17,.174,0,0,-.05,.5,red)
		k.panel(arm[1],.177,.179,0,0,.36,.48,ice)
		k.panel(arm[1],.161,.165,0,0,.5,.98,blue)
		k.panel(arm[2],.145,.147,0,0,0,.57,midnight)
		k.panel(arm[2],.151,.155,0,0,.34,.47,red)
	end
	-- Our own two-slash team insignia.
	k.box(c,V(.076,.056,.014),V(-.091,.303,-.13),midnight)
	for i=0,1 do k.box(c,V(.012,.036,.009),V(-.104+.023*i,.303,-.141),ice,{rz=-.35}) end
end

local function trackPants(m,_,k)
	k.box(m.hips[1],V(.416,.137,.263),V(0,-.006,0),midnight)
	k.box(m.hips[2],V(.42,.062,.274),V(),blue)
	k.box(m.hips[2],V(.107,.048,.024),V(0,0,-.143),ice)
	for i,leg in m.legs do
		local s=2*i-3
		k.cut(leg[1],V(-.016,-.016,0))
		k.cut(leg[2],V(-.039,-.041,0))
		k.panel(leg[1],.046,.164,.094*s,-.012,0,.69,blue)
		k.panel(leg[1],.028,.03,.095*s,.074,0,.71,ice)
		k.panel(leg[1],.041,.19,.096*s,0,.69,.84,red)
		k.panel(leg[2],.142,.042,0,.079,0,.238,coal)
		k.panel(leg[2],.157,.168,0,0,.32,.426,red)
		k.panel(leg[2],.15,.164,0,0,.426,.499,ice)
	end
end

local function boots(m,_,k)
	for i,leg in m.legs do
		local p,s=leg[3],2*i-3
		k.box(p,V(.184,.211,.183),V(0,.104,.044),blue)
		k.box(p,V(.191,.054,.191),V(0,.186,.044),ice)
		k.box(p,V(.203,.032,.321),V(0,-.054,0),midnight)
		k.box(p,V(.198,.078,.088),V(0,-.004,-.117),red)
		k.box(p,V(.163,.035,.041),V(0,.066,-.065),midnight)
		k.box(p,V(.017,.077,.044),V(.094*s,.106,.064),red,{rx=-.4})
	end
end

local function spoiler(m,_,k)
	local p=k.box(m.chest,V(.221,.297,.12),V(0,.335,.182),midnight)
	k.box(p,V(.151,.236,.05),V(0,0,.069),ice)
	for _,s in sides do
		k.box(p,V(.044,.119,.11),V(.078*s,.103,.096),blue)
		k.box(p,V(.022,.091,.163),V(.23*s,.155,.137),red,{rx=-.22})
		k.box(p,V(.024,.088,.012),V(.024*s,-.006,.104),blue,{rz=-.27})
	end
	k.box(p,V(.458,.032,.121),V(0,.153,.137),midnight,{rx=-.22})
	k.box(p,V(.251,.021,.02),V(0,.141,.201),red,{neon=true})
end

local function cuffs(color,trim)
	return function(m,_,k)
		for _,arm in m.arms do
			k.panel(arm[2],.148,.146,0,0,.69,.95,color)
			k.panel(arm[2],.153,.151,0,0,.75,.814,trim)
		end
	end
end

return {
	kickflip={id="kickflip",name="Kickflip",case="rare",collection="arcade",about="Washed jorts, canvas highs and a tail-scarred deck.",parts={
		head={"Switch Cap",{covers=true,swatch=green,build=cap,lift=.12}},
		face={"Night Lenses",{skin=rgb(199,141,100),swatch=ink,build=shades}},
		top={"Bone Print",{jacket=ink,sleeve=ink,belt=ink,build=skullTee}},
		back={"Street Deck",{swatch=green,build=deck}},
		hands={"Wrist Tape",{hands=ink,build=cuffs(ink,steel)}},
		legs={"Deep Indigo Jorts",{pants=denim,build=denimShorts}},
		shoes={"Canvas Highs",{shoe=ink,build=highTops}},
	}},
	backlot={id="backlot",name="Backlot",case="epic",collection="arcade",about="Oversized hockey jersey, stacked cargos and a paint sling.",parts={
		head={"Traffic Beanie",{covers=true,swatch=amber,build=beanie,lift=.17}},
		face={"After Hours",{skin=rgb(131,80,54),swatch=wine,build=function(m,_,k)
			k.eyes(ink,false,.031)
			k.box(m.head,V(.076,.029,.014),V(.026,.106,-.123),chalk,{rz=.18})
			k.box(m.head,V(.032,.027,.014),V(.027,.106,-.131),khaki,{rz=.18})
		end}},
		top={"Home Team",{jacket=wine,sleeve=wine,belt=ink,build=hockey}},
		back={"Paint Sling",{swatch=wine,build=sling}},
		hands={"Bench Cuffs",{hands=coal,build=cuffs(coal,amber)}},
		legs={"Stacked Cargos",{pants=canvas,build=cargos}},
		shoes={"Fat Tongues",{shoe=chalk,build=trainers}},
	}},
	slipstream={id="slipstream",name="Slipstream",case="legendary",collection="arcade",about="Race-day windbreaker, amber goggles and a carbon wing.",parts={
		head={"Redline Pony",{covers=true,swatch=red,build=ponytail,lift=.19}},
		face={"Sunset Visor",{skin=rgb(178,106,75),swatch=amber,build=visor}},
		top={"Split Apex",{jacket=ice,sleeve=midnight,belt=midnight,build=jacket}},
		back={"Carbon Wing",{swatch=midnight,build=spoiler}},
		hands={"Pit Gloves",{hands=midnight,build=cuffs(ice,blue)}},
		legs={"Track Suit",{pants=midnight,build=trackPants}},
		shoes={"Pit Boots",{shoe=ice,build=boots}},
	}},
}
