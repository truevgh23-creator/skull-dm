-- Original competitive outfits. IDs and order are persistent.
local rgb,V = Color3.fromRGB,Vector3.new
local coal,black,ice = rgb(27,30,37),rgb(9,10,14),rgb(232,242,251)
local function outfit(id,name,tier,shape,body,trim,signal,about)
	local heavy = shape=="helmet"
	local armored = heavy or shape=="visor"
	local cargo = id=="laner" or id=="chill" or id=="split" or id=="hush"
	local function head(m,look,k)
		if look.face.id=="bare" and shape~="visor" then k.eyes(black,false,.043) end
		if id=="laner" then
			-- Ballistic shell with a woven cover and a front mounting plate.
			k.box(m.head,V(.297,.108,.293),V(0,.239,.01),body)
			k.box(m.head,V(.278,.153,.083),V(0,.145,.116),trim)
			k.box(m.head,V(.312,.022,.311),V(0,.197,.005),trim)
			for i=-2,2 do
				k.box(m.head,V(.011,.009,.296),V(.054*i,.295,.01),trim)
				k.box(m.head,V(.298,.008,.012),V(0,.299,.01+.054*i),coal:Lerp(ice,.19))
				k.box(m.head,V(.011,.09,.009),V(.054*i,.25,-.138),trim)
			end
			k.box(m.head,V(.072,.059,.022),V(0,.246,-.15),coal,{metal=true})
			k.box(m.head,V(.041,.01,.006),V(0,.25,-.163),signal)
		elseif shape=="runner" then
			k.box(m.head,V(.269,.092,.271),V(0,.222,0),body)
			k.box(m.head,V(.246,.013,.126),V(0,.196,if id=="split" then .145 else -.139),trim,{rx=if id=="split" then .16 else -.13})
			k.box(m.head,V(.271,.019,.273),V(0,.19,0),trim)
			for i=0,1 do
				k.box(m.head,V(.015,.043,.007),V(.059+i*.024,.233,-.137),signal,{rz=-.32})
			end
		elseif shape=="helmet" then
			k.box(m.head,V(.297,.099,.303),V(0,.24,.012),body)
			k.box(m.head,V(.264,.034,.256),V(0,.298,.012),trim)
			k.box(m.head,V(.259,.147,.05),V(0,.144,.123),body)
			k.box(m.head,V(.285,.024,.079),V(0,.205,-.116),trim)
			if id=="breach" then
				k.box(m.head,V(.084,.057,.032),V(0,.243,-.153),black,{metal=true})
				k.box(m.head,V(.045,.009,.006),V(0,.25,-.17),signal)
			else
				k.box(m.head,V(.033,.009,.26),V(.065,.317,.012),signal)
				k.box(m.head,V(.033,.048,.008),V(.065,.268,-.142),signal)
			end
		elseif shape=="hood" then
			k.box(m.head,V(.294,.08,.29),V(0,.247,.009),body)
			k.box(m.head,V(.281,.218,.088),V(0,.122,.115),body)
			for _,s in {-1,1} do k.box(m.head,V(.047,.24,.247),V(s*.131,.12,.015),body,{rz=-s*.12}) end
			for _,s in {-1,1} do
				k.box(m.head,V(.158,.033,.052),V(s*.074,.219,-.131),trim,{rz=s*.16})
			end
			k.box(m.head,V(.026,.01,.238),V(-.068,.29,0),trim)
			if id=="hush" then
				k.box(m.head,V(.052,.012,.008),V(-.092,.236,-.159),signal,{rz=-.16})
			end
		else
			-- The shell stays complete even when the face slot is empty.
			k.box(m.head,V(.282,.069,.29),V(0,.235,.001),body)
			k.box(m.head,V(.23,.031,.253),V(0,.277,.01),body)
			k.box(m.head,V(.261,.16,.054),V(0,.14,.121),trim)
			k.box(m.head,V(.278,.023,.052),V(0,.201,-.129),black)
			if id=="null" then
				for _,s in {-1,1} do
					k.box(m.head,V(.033,.04,.235),V(s*.112,.274,.038),trim,{rx=-.17})
					k.box(m.head,V(.012,.008,.148),V(s*.112,.297,.039),signal,{rx=-.17})
					k.box(m.head,V(.061,.012,.008),V(.098*s,.229,-.146),signal,{rz=s*.38})
				end
			else
				k.box(m.head,V(.047,.009,.255),V(-.057,.295,.01),trim)
				k.box(m.head,V(.015,.01,.257),V(-.04,.296,.009),signal)
				k.box(m.head,V(.024,.043,.007),V(.081,.246,-.146),signal,{rz=-.28})
			end
			if look.face.id=="bare" then
				k.box(m.head,V(.26,.08,.033),V(0,.15,-.125),black)
				k.box(m.head,V(.188,.012,.008),V(0,.154,-.144),signal)
			end
		end
		for _,s in {-1,1} do
			if shape=="visor" or shape=="helmet" then
				k.box(m.head,V(.034,.144,.206),V(s*.136,.138,.005),body)
				k.box(m.head,V(.028,.079,.102),V(s*.141,.082,-.071),trim,{rx=.41})
				k.box(m.head,V(.01,.023,.095),V(s*.157,.157,-.022),signal,{rx=.22})
			elseif shape=="runner" then
				k.box(m.head,V(.032,.086,.084),V(.143*s,.131,.018),trim)
				k.box(m.head,V(.009,.051,.041),V(.163*s,.131,.018),signal)
			end
		end
	end
	local function face(m,_,k)
		local function mask(w,h,d,x,y,z,color,angle)
			k.box(m.head,V(w,h,d),V(x,y,z-k.push),color,{rz=angle})
		end
		if id=="chill" then
			-- Snow goggles and a sealed respirator with two cartridges.
			mask(.247,.103,.057,0,.137,-.127,coal)
			mask(.136,.117,.088,0,.062,-.148,body)
			for _,s in {-1,1} do
				mask(.102,.062,.019,s*.056,.149,-.164,black,s*.09)
				mask(.072,.011,.006,s*.055,.161,-.176,ice,s*.09)
				mask(.066,.075,.069,s*.091,.052,-.166,coal,-s*.28)
				mask(.069,.06,.012,s*.091,.052,-.203,trim,-s*.28)
				for i=-1,1 do mask(.041,.006,.005,s*.092,.052+i*.014,-.212,black,-s*.28) end
			end
			mask(.046,.044,.023,0,.058,-.198,coal,.785)
			return
		elseif id=="hush" then
			mask(.249,.172,.051,0,.101,-.126,body)
			for _,s in {-1,1} do
				mask(.102,.1,.036,s*.061,.138,-.166,trim,s*.19)
				mask(.081,.076,.021,s*.061,.138,-.193,black,s*.19)
				k.box(m.head,V(.055,.014,.008),V(s*.061,.143,-.208-k.push),signal,{rz=s*.26,neon=true})
				mask(.047,.079,.068,.084*s,.055,-.155,trim,-s*.35)
			end
			mask(.097,.084,.085,0,.057,-.184,coal,.785)
			mask(.079,.071,.019,0,.057,-.232,black,.785)
			for i=-2,2 do mask(.051,.005,.006,0,.056+i*.011,-.244,signal) end
			return
		end
		k.box(m.head,V(.245,.112,.049),V(0,.062,-.107-k.push),trim)
		if shape~="hood" then
			for _,s in {-1,1} do
				k.box(m.head,V(.048,.011,.008),V(s*.065,.069,-.134-k.push),body,{rz=s*.44})
			end
		end
		if id=="laner" then
			mask(.246,.066,.037,0,.144,-.132,black)
			mask(.186,.018,.009,0,.149,-.155,signal)
			mask(.121,.087,.051,0,.061,-.147,body)
			for i=-2,2 do mask(.009,.051,.011,i*.021,.065,-.175,trim,i*.12) end
		elseif id=="split" then
			k.eyes(signal,false,.061)
			mask(.074,.073,.065,-.069,.063,-.149,black,.785)
			mask(.058,.058,.013,-.069,.063,-.186,signal,.785)
			mask(.045,.044,.01,-.069,.063,-.196,coal,.785)
			for i=0,2 do mask(.061,.007,.012,.055,.041+.018*i,-.135,signal,.23) end
		elseif shape=="helmet" then
			for _,s in {-1,1} do
				k.box(m.head,V(.123,.078,.041),V(s*.061,.15,-.134-k.push),black)
				-- Twin optics for Checkpoint, four compact tubes for Breach.
				local quad = id=="breach"
				local width = if quad then .071 else .096
				local count = if quad then 2 else 1
				for n=1,count do
					local x = if quad then .041+(n-1)*.079 else .065
					local at = V(s*x,.15,-.184-k.push)
					k.box(m.head,V(width,width,.09),at,trim,{metal=true})
					k.box(m.head,V(width*.81,width*.81,.018),at-V(0,0,.048),black)
					k.box(m.head,V(width*.57,width*.57,.009),at-V(0,0,.059),signal,{neon=true})
				end
			end
		elseif shape=="hood" then
			for _,s in {-1,1} do
				k.box(m.head,V(.084,.014,.009),V(s*.05,.146,-.125-k.push),signal,{rz=s*.26,neon=true})
				k.box(m.head,V(.014,.054,.009),V(s*.039,.071,-.135-k.push),body,{rz=s*.38})
			end
		else
			k.box(m.head,V(.251,.078,.024),V(0,.143,-.126-k.push),black)
			k.box(m.head,V(.206,.012,.008),V(0,.149,-.142-k.push),signal,{neon=true})
			if id=="pacer" then
				for _,s in {-1,1} do
					mask(.097,.083,.045,s*.074,.066,-.153,body,-s*.35)
					mask(.067,.017,.007,s*.073,.068,-.179,trim,-s*.35)
					mask(.024,.121,.043,s*.116,.113,-.139,body,s*.07)
				end
				mask(.05,.106,.064,0,.068,-.151,coal)
				for i=0,3 do mask(.041,.006,.009,0,.038+i*.017,-.186,signal) end
			elseif id=="null" then
				k.box(m.head,V(.011,.042,.008),V(.059,.149,-.143-k.push),signal,{neon=true})
			end
		end
	end
	local function top(m,_,k)
		for i,arm in m.arms do
			local s = if i==1 then -1 else 1
			if armored or (id=="hush" and i==1) or (id=="split" and i==2) then
				local width = if heavy then .204 else .185
				k.box(m.chest,V(width,.102,.21),V(.232*s,.466,0),trim,{rz=-s*.22})
				k.box(m.chest,V(.033,.115,.18),V(.313*s,.411,0),body,{rz=s*.26})
				k.box(m.chest,V(.038,.022,.13),V(.318*s,.413,0),signal,{rz=s*.26})
			end
			if armored or shape=="hood" or i==2 then
				k.guard(arm[2],V(.163,.168,.117),V(0,0,-.021),trim)
				k.guard(arm[2],V(.026,.126,.089),V(.081*s,0,-.022),body)
			end
		end
		if id=="pacer" then
			for i,arm in m.arms do
				local s = if i==1 then -1 else 1
				k.guard(arm[2],V(.046,.153,.184),V(.083*s,0,-.077),ice)
				k.guard(arm[2],V(.012,.099,.034),V(.107*s,0,-.074),signal)
			end
		elseif id=="split" then
			k.box(m.waist,V(.32,.107,.099),V(0,.16,-.107),trim)
			for i=-1,1 do
				k.box(m.waist,V(.086,.126,.069),V(i*.098,.162,-.153),body)
				k.box(m.waist,V(.022,.056,.021),V(i*.098,.193,-.19),signal)
			end
			k.box(m.chest,V(.077,.132,.066),V(.118,.387,-.138),coal)
			k.box(m.chest,V(.01,.14,.012),V(.138,.509,-.14),black)
		end
		if heavy then
			k.box(m.chest,V(.376,.235,.061),V(0,.373,-.131),trim)
			k.box(m.waist,V(.353,.179,.063),V(0,.169,-.115),trim)
			for _,s in {-1,1} do
				k.box(m.chest,V(.065,.094,.263),V(.133*s,.466,0),trim)
				k.box(m.waist,V(.107,.102,.067),V(.113*s,.154,-.17),body)
				k.box(m.waist,V(.11,.031,.072),V(.113*s,.187,-.176),coal)
			end
			for i=-1,1 do
				k.box(m.chest,V(.1,.123,.062),V(i*.112,.324,-.187),body)
				k.box(m.chest,V(.105,.039,.069),V(i*.112,.37,-.192),coal)
				k.box(m.chest,V(.022,.052,.014),V(i*.112,.348,-.229),trim)
			end
			k.box(m.chest,V(.103,.023,.012),V(.043,.437,-.165),signal)
			if id=="checkpoint" then
				k.box(m.chest,V(.058,.096,.051),V(-.119,.439,-.166),black)
				k.box(m.chest,V(.012,.124,.012),V(-.135,.529,-.166),coal)
			else
				k.box(m.waist,V(.098,.145,.074),V(0,.14,-.178),coal)
				k.box(m.waist,V(.058,.015,.008),V(0,.166,-.218),signal)
			end
		elseif shape=="runner" then
			for _,s in {-1,1} do
				if id=="laner" then
					k.box(m.chest,V(.058,.248,.041),V(.111*s,.377,-.12),trim,{rz=-.18*s})
					k.box(m.chest,V(.072,.103,.057),V(.103*s,.33,-.148),coal)
				end
				k.stripes(m.arms[if s<0 then 1 else 2][1],signal)
				k.box(m.chest,V(.023,if id=="laner" then .092 else .213,.014),V(s*.102,if id=="laner" then .332 else .375,if id=="laner" then -.179 else -.119),signal,{rz=-.18*s})
			end
		elseif shape=="hood" then
			if id=="chill" then
				k.box(m.chest,V(.413,.095,.298),V(0,.47,0),trim)
				k.box(m.waist,V(.269,.114,.072),V(0,.164,-.131),trim)
				k.box(m.waist,V(.185,.014,.009),V(0,.184,-.17),signal)
			else
				k.box(m.chest,V(.38,.063,.272),V(0,.48,0),trim)
				for i=0,2 do
					k.box(m.chest,V(.048,.122,.054),V(.047+i*.057,.307,-.139),trim,{rz=-.23})
					k.box(m.chest,V(.038,.017,.056),V(.057+i*.057,.349,-.14),signal,{rz=-.23})
				end
			end
			k.box(m.chest,V(.075,.29,.04),V(.03,.347,-.129),trim,{rz=-.64})
			k.box(m.chest,V(.056,.05,.023),V(.034,.359,-.159),signal,{rz=-.64})
		else
			for i=1,3 do
				k.box(m.chest,V(.38,.049,.245),V(0,.276+i*.055,0),trim)
			end
			k.box(m.chest,V(.016,.14,.012),V(-.104,.391,-.129),signal,{neon=true})
			for _,s in {-1,1} do
				k.box(m.waist,V(.15,.128,.045),V(s*.08,.176,-.114),trim,{rz=s*.18})
				if id=="null" then
					k.box(m.chest,V(.17,.066,.049),V(s*.078,.39,-.147),body,{rz=s*.44})
					k.box(m.chest,V(.137,.012,.008),V(s*.078,.382,-.174),signal,{rz=s*.44,neon=true})
				end
			end
		end
	end
	local function back(m,_,k)
		if id=="null" or id=="pacer" then
			for _,s in {-1,1} do
				local tilt = if id=="null" then -.24*s else 0
				k.box(m.chest,V(.101,.31,.095),V(.089*s,.365,.155),trim,{rz=tilt})
				k.box(m.chest,V(.027,.222,.012),V(.089*s,.365,.205),signal,{rz=tilt})
			end
		elseif id=="hush" then
			k.box(m.chest,V(.358,.085,.081),V(0,.465,.141),trim)
			for i=0,1 do
				local length = .39-i*.124
				k.box(m.chest,V(.086,length,.038),V(.124-i*.102,.465-length/2,.168),trim,{rz=.22})
				k.box(m.chest,V(.087,.024,.041),V(.16-i*.114,.502-length,.17),signal,{rz=.22})
			end
		elseif shape=="runner" or shape=="hood" then
			k.box(m.chest,V(.297,.118,.053),V(0,.344,.133),trim,{rz=-.32})
			k.box(m.chest,V(.194,.014,.009),V(.018,.355,.162),signal,{rz=-.32})
			k.box(m.chest,V(.041,.062,.013),V(-.095,.374,.164),body,{rz=-.32})
		else
			k.box(m.chest,V(.218,.254,.067),V(0,.347,.137),trim)
			for _,s in {-1,1} do
				k.box(m.chest,V(.042,.207,.042),V(.112*s,.345,.155),body)
				k.box(m.chest,V(.02,.15,.014),V(.05*s,.345,.177),signal,{rz=s*.23})
			end
		end
	end
	local function hands(m,_,k)
		for _,arm in m.arms do
			k.band(arm[2],.128,.128,0,0,.42,trim)
			k.band(arm[2],.133,.133,0,0,.075,signal)
		end
	end
	local function legs(m,_,k)
		for i,leg in m.legs do
			if cargo and not (id=="split" and i==1) then
				local side = if i==1 then -1 else 1
				local width = if id=="chill" then .079 else .058
				k.band(leg[1],.21,.224,0,0,.52,body)
				k.box(leg[1],V(width,.152,.181),V(side*.12,0,-.007),trim)
				k.box(leg[1],V(width+.011,.16,.053),V(side*.122,0,.055),body)
				k.box(leg[1],V(.011,.033,.052),V(side*(.127+width/2),0,.032),signal)
			end
			if armored or shape=="hood" or i==1 then
				k.guard(leg[2],V(.204,.226,.143),V(0,0,-.054),trim)
				k.guard(leg[2],V(.159,.066,.139),V(0,.112,-.039),body)
				k.guard(leg[2],V(.093,.012,.022),V(0,.147,-.028),if heavy then trim else signal)
			end
			if (heavy and i==2) or (id=="split" and i==1) then
				local side = if i==1 then -1 else 1
				k.box(leg[1],V(.076,.171,.189),V(side*.129,0,0),trim)
				k.box(leg[1],V(.079,.176,.052),V(side*.135,0,.065),black)
			end
			if shape=="runner" then
				k.band(leg[1],.012,.045,if i==1 then -.106 else .106,0,.95,signal)
			else
				k.band(leg[1],.218,.238,0,0,.27,trim)
				k.band(leg[1],.012,.084,if i==1 then -.112 else .112,0,.115,signal)
			end
		end
	end
	local function shoes(m,_,k)
		for _,leg in m.legs do
			k.box(leg[3],V(.201,.025,.173),V(0,0,.061),signal)
			k.box(leg[3],V(.147,.017,.05),V(0,.057,-.06),body)
			k.box(leg[3],V(.048,.072,.012),V(0,.02,.157),signal)
		end
	end
	return {id=id,name=name,case=tier,about=about,collection="sweat",parts={
		head={name.." / Headgear",{covers=true,swatch=body,build=head}},
		face={name.." / Mask",{skin=body,swatch=signal,build=face}},
		top={name.." / Shell",{jacket=body,sleeve=body,belt=trim,build=top}},
		back={name.." / Pack",{swatch=trim,build=back}},
		hands={name.." / Gloves",{hands=trim,build=hands}},
		legs={name.." / Pants",{pants=body,build=legs}},
		shoes={name.." / Shoes",{shoe=trim,build=shoes}},
	}}
end

local function silhouette(id,name,level,color)
	return {id=id,name=name,level=level,about=`Reach level {level}.`,parts={
		head={name.." / Head",{covers=true,reward=true,swatch=color}},
		face={name.." / Face",{skin=color,swatch=color,solid=true}},
		top={name.." / Body",{jacket=color,sleeve=color}},
		back={name.." / Back",{swatch=color}},
		hands={name.." / Gloves",{hands=color}},
		legs={name.." / Legs",{pants=color}},
		shoes={name.." / Shoes",{shoe=color,solid=true}},
	}}
end

return {
	outfit("laner","Lane Eight","rare","runner",coal,black,ice,"Net-covered helmet, ballistic goggles and cargo pockets."),
	outfit("checkpoint","Checkpoint","rare","helmet",rgb(97,92,76),coal,rgb(246,180,69),"Twin amber optics, field radio and ammo pouches."),
	outfit("chill","Cold Queue","rare","hood",rgb(171,181,189),ice,coal,"Winter shell, sealed goggles and twin filters."),
	outfit("split","Split Time","rare","runner",rgb(42,43,69),coal,rgb(153,255,86),"Lime filter, field radio and utility belt."),
	outfit("breach","Breach","epic","helmet",black,rgb(49,54,60),rgb(255,66,46),"Quad night vision and a heavy plate carrier."),
	outfit("pacer","Pacer","epic","visor",ice,rgb(144,162,183),rgb(33,255,231),"Ceramic face plates, cyan visor and forearm guards."),
	outfit("null","Zero Ping","legendary","visor",black,rgb(25,17,37),rgb(198,84,255),"Violet slit and segmented armor."),
	outfit("hush","Hush","legendary","hood",black,coal,rgb(255,33,66),"Crimson gas mask, split scarf and cargo pants."),
	silhouette("whiteout","Whiteout",30,rgb(255,255,255)),
	silhouette("blackout","Blackout",50,rgb(0,0,0)),
}
