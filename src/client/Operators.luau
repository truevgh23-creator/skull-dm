-- Modular equipment. Headgear owns its shell and mounts, masks own their lenses.
local V, rgb = Vector3.new, Color3.fromRGB
local rubber, carbon, steel = rgb(13,16,20),rgb(33,38,44),rgb(93,101,103)
local snow, bone = rgb(224,233,238),rgb(195,191,169)
local sides = {-1,1}

local function operator(id,name,tier,about,cloth,armor,web,glass)
	local ranger, winter, gas = id=="laner",id=="chill",id=="split"
	local police, diver, skull = id=="pacer",id=="hush",id=="reaper"
	local label = if winter then carbon elseif skull then bone else snow
	local function head(m,look,k)
		local h,box = m.head,k.box
		if look.face.id=="bare" then k.eyes(rubber,false,.04) end
		if winter or diver then
			-- Padded overhood or close-fitting wetsuit hood.
			local width = if winter then .344 else .277
			box(h,V(width,.093,.316),V(0,.239,.014),cloth)
			box(h,V(width-.048,.033,.246),V(0,.296,.018),armor)
			box(h,V(width-.016,.209,.081),V(0,.139,.126),cloth)
			for _,s in sides do
				box(h,V(width/2-.113,.201,.226),V(s*(width/4+.057),.136,.005),cloth)
				if winter then
					box(h,V(.053,.21,.062),V(s*.147,.133,-.119),snow,{rz=-s*.12})
					box(h,V(.038,.101,.082),V(s*.17,.14,.012),armor)
				else
					box(h,V(.016,.099,.085),V(s*.145,.127,.016),armor)
					box(h,V(.019,.024,.299),V(.059*s,.282,.008),web)
				end
			end
			box(h,V(width+.008,.043,.045),V(0,.211,-.143),if winter then snow else web)
			return
		end
		local width = if police then .333 else .303
		box(h,V(width,.104,.309),V(0,.245,.006),armor)
		box(h,V(width-.046,.036,.255),V(0,.303,.01),cloth)
		box(h,V(.28,.158,.067),V(0,.149,.124),armor)
		box(h,V(width+.008,.024,.33),V(0,.201,.003),web)
		for _,s in sides do
			box(h,V(.044,.109,.209),V(.136*s,.176,.015),web)
			box(h,V(.059,.102,.107),V(.154*s,.123,.012),rubber)
			box(h,V(.029,.086,.084),V(.181*s,.123,.012),armor)
			box(h,V(.024,.03,.184),V(.158*s,.235,.029),carbon)
			if police then
				box(h,V(.05,.061,.069),V(.17*s,.207,-.101),steel)
				box(h,V(.027,.031,.106),V(.164*s,.204,-.154),rubber)
			elseif ranger then
				for i=0,2 do
					box(h,V(.044,.033,.081),V((.042+i*.045)*s,.319-i*.009,.02+i*.036),
						if i==1 then web else armor,{rz=-s*.22,ry=s*.44})
				end
			end
		end
		if police then
			box(h,V(.339,.03,.064),V(0,.214,-.18),carbon)
			box(h,V(.136,.028,.008),V(0,.259,-.152),label)
		elseif gas then
			box(h,V(.059,.055,.158),V(-.175,.246,-.027),carbon)
			box(h,V(.043,.043,.013),V(-.175,.246,-.11),snow)
			box(h,V(.047,.014,.254),V(.058,.325,.01),web)
		else
			box(h,V(.085,.061,.04),V(0,.245,-.161),rubber)
			box(h,V(.044,.036,.026),V(0,.245,-.188),steel,{metal=true})
			box(h,V(.156,.068,.04),V(0,.218,.173),web)
			if skull then
				box(h,V(.068,.026,.097),V(0,.329,.043),carbon)
				box(h,V(.046,.009,.05),V(0,.344,.043),glass)
			end
		end
	end

	local function face(m,_,k)
		local function mask(w,h,d,x,y,z,c,opts)
			k.box(m.head,V(w,h,d),V(x,y,z-k.push),c,opts)
		end
		mask(.249,.105,.052,0,.063,-.112,if winter then armor else web)
		mask(.258,.089,.045,0,.151,-.138,rubber)
		if ranger or skull then
			mask(.043,.086,.047,0,.197,-.179,carbon)
			mask(.158,.026,.038,0,.184,-.191,carbon)
			for _,s in sides do
				if ranger and s==1 then
					mask(.089,.043,.009,.064,.148,-.164,steel,{rz=.09})
				else
					local x = .061*s
					mask(.092,.091,.119,x,.147,-.208,carbon)
					mask(.103,.101,.036,x,.147,-.247,rubber)
					mask(.076,.074,.012,x,.147,-.269,steel,{metal=true})
					mask(.056,.054,.009,x,.147,-.279,glass,{neon=true})
					mask(.021,.013,.005,x-.011,.159,-.285,snow)
				end
				if skull then
					mask(.083,.034,.013,s*.072,.089,-.141,bone,{rz=s*.26})
					for i=0,2 do
						mask(.017,.05-.009*i,.014,s*(.012+i*.024),.055,-.142,bone)
					end
				else
					mask(.091,.018,.009,s*.064,.069,-.141,armor,{rz=s*.34})
				end
			end
		elseif gas then
			for _,s in sides do
				mask(.109,.095,.044,.064*s,.145,-.169,carbon,{rz=s*.16})
				mask(.081,.068,.012,.064*s,.145,-.195,glass,{rz=s*.16,metal=true})
				mask(.061,.039,.006,.064*s,.14,-.204,web,{rz=s*.16})
			end
			mask(.105,.081,.079,0,.072,-.171,rubber)
			mask(.091,.086,.089,.085,.067,-.207,armor,{ry=-.26})
			for i=-1,1 do
				mask(.06,.009,.009,.096,.067+i*.016,-.25,rubber,{ry=-.26})
			end
			mask(.051,.042,.022,-.04,.073,-.207,steel)
		elseif police then
			mask(.199,.023,.009,0,.148,-.163,glass)
			mask(.316,.141,.02,0,.134,-.196,rgb(97,167,197),{alpha=.42,rx=-.09})
			mask(.314,.017,.024,0,.063,-.19,web)
			for _,s in sides do
				mask(.012,.139,.071,.153*s,.134,-.169,carbon,{rx=-.09})
			end
		else
			mask(.232,.062,.015,0,.15,-.166,glass,{metal=true})
			mask(.207,.012,.006,0,.166,-.176,if winter then rgb(255,230,167) else rgb(255,135,130))
			mask(.047,.036,.025,0,.115,-.166,rubber,{rz=.785})
			if winter then
				mask(.265,.051,.041,0,.044,-.139,cloth,{rz=.095})
				mask(.26,.021,.022,0,.066,-.153,snow,{rz=-.08})
			else
				mask(.114,.064,.055,0,.064,-.163,carbon)
				mask(.069,.042,.014,0,.064,-.195,rubber)
				for _,s in sides do
					mask(.088,.037,.043,s*.085,.054,-.157,web,{rz=-s*.31})
					mask(.03,.04,.046,s*.057,.062,-.172,steel)
				end
			end
		end
	end

	local function top(m,_,k)
		local chest,box = m.chest,k.box
		box(chest,V(.38,.236,.065),V(0,.372,-.132),armor)
		box(m.waist,V(.345,.162,.062),V(0,.175,-.117),web)
		for i,s in sides do
			local arm = m.arms[i]
			box(chest,V(.067,.093,.271),V(.132*s,.465,0),web)
			box(chest,V(.052,.031,.039),V(.132*s,.473,-.143),carbon)
			box(chest,V(.166,.094,.201),V(.23*s,.468,0),armor,{rz=-s*.22})
			box(arm[1],V(.032,.155,.132),V(.081*s,0,.027),web)
			box(arm[1],V(.009,.094,.047),V(.1*s,0,.042),label)
			k.guard(arm[2],V(.159,.162,.123),V(0,0,-.026),web)
			k.guard(arm[2],V(.025,.109,.084),V(.081*s,0,-.02),armor)
			if police then
				k.band(arm[2],.155,.166,0,0,.65,armor)
				box(chest,V(.043,.142,.209),V(.309*s,.425,0),web,{rz=s*.26})
			elseif winter or gas then
				box(chest,V(.115,.101,.26),V(s*.077,.485,0),cloth,{rz=s*.22})
			end
			if diver then
				box(chest,V(.073,.25,.081),V(.127*s,.393,-.174),web,{rz=s*.155})
				box(chest,V(.038,.19,.042),V(.098*s,.445,-.215),rubber,{rz=-s*.27})
				box(chest,V(.049,.041,.045),V(.119*s,.376,-.217),steel)
			end
			box(m.waist,V(.095,.12,.064),V(.125*s,.172,-.164),armor)
			box(m.waist,V(.099,.041,.066),V(.125*s,.209,-.17),cloth)
		end
		if diver then
			box(chest,V(.179,.154,.064),V(0,.36,-.192),carbon)
			for i=0,2 do
				box(chest,V(.133,.015,.013),V(0,.32+i*.037,-.228),web)
			end
			box(chest,V(.04,.012,.008),V(0,.4,-.237),glass)
		else
			local count = if ranger then 4 elseif winter or gas then 2 else 3
			local pitch = (if gas then .214 else .336)/count
			for i=1,count do
				local x = (i-(count+1)/2)*pitch + (if gas then -.057 else 0)
				box(chest,V(pitch-.009,.118,.058),V(x,.325,-.187),web)
				box(chest,V(pitch-.005,.043,.071),V(x,.363,-.192),cloth)
				if police then
					box(chest,V(pitch-.017,.018,.012),V(x,.322,-.223),armor)
				else
					box(chest,V(.021,.055,.013),V(x,.341,-.232),armor)
				end
			end
			if gas then
				-- Twin spare filter canisters.
				for i=0,1 do
					local x=.082+.058*i
					box(chest,V(.05,.133,.066),V(x,.325,-.191),carbon)
					box(chest,V(.052,.026,.067),V(x,.364,-.195),steel)
					box(chest,V(.041,.032,.053),V(x,.401,-.19),web)
				end
			elseif skull then
				box(chest,V(.051,.366,.029),V(.03,.389,-.225),web,{rz=-.87})
				box(chest,V(.068,.041,.016),V(.047,.402,-.244),steel,{rz=-.87})
			elseif police then
				box(chest,V(.363,.094,.045),V(0,.438,-.177),web)
				box(chest,V(.21,.02,.014),V(0,.44,-.204),snow)
			end
			if not police and not skull then
				box(chest,V(.134,.051,.017),V(.021,.438,-.169),rubber)
				for i=0,2 do
					box(chest,V(.022,.023,.006),V(-.013+.033*i,.438,-.18),label,{rz=-.2})
				end
			end
			if not police then
				box(chest,V(.061,.091,.044),V(-.132,.438,-.177),carbon)
				box(chest,V(.012,.111,.013),V(-.15,.531,-.181),rubber)
				box(chest,V(.034,.012,.006),V(-.132,.453,-.201),glass)
			end
		end
		if skull or winter or police then
			box(m.waist,V(.138,.125,.082),V(0,.147,-.173),armor)
			box(m.waist,V(.126,.025,.009),V(0,.18,-.216),web)
			if skull then
				box(m.waist,V(.064,.015,.006),V(0,.14,-.217),bone)
				box(m.waist,V(.016,.064,.006),V(0,.14,-.218),bone)
			end
		end
	end

	local function back(m,_,k)
		local c,b = m.chest,k.box
		b(c,V(.293,.237,.065),V(0,.365,.135),web)
		if diver then
			for _,s in sides do
				b(c,V(.117,.306,.11),V(.08*s,.34,.204),armor)
				b(c,V(.054,.052,.044),V(.08*s,.508,.204),steel)
				for _,y in {.26,.42} do
					b(c,V(.127,.036,.122),V(.08*s,y,.204),rubber)
				end
			end
		elseif police then
			for _,s in sides do
				b(c,V(.028,.365,.031),V(.083*s,.387,.186),steel,{rz=-s*.27})
				b(c,V(.069,.089,.057),V(.04*s,.535,.186),carbon,{rz=-s*.27})
			end
			b(c,V(.303,.064,.062),V(0,.381,.187),armor)
		else
			local height = if winter then .356 elseif skull then .213 else .284
			b(c,V(.249,height,.104),V(0,.351,.195),armor)
			b(c,V(.233,.117,.045),V(0,.32,.256),cloth)
			for _,s in sides do
				b(c,V(.033,height+.005,.042),V(.081*s,.351,.262),web)
				b(c,V(.042,.037,.018),V(.081*s,.348,.289),carbon)
			end
			if winter then
				b(c,V(.343,.087,.09),V(0,.531,.213),snow)
			elseif gas then
				b(c,V(.054,.291,.071),V(-.142,.374,.19),carbon)
				b(c,V(.015,.166,.019),V(-.142,.585,.19),rubber)
			end
		end
	end

	local function hands(m,_,k)
		for i,arm in m.arms do
			k.band(arm[2],.139,.139,0,0,.41,web)
			k.band(arm[2],.144,.144,0,0,.119,carbon)
			if i==1 then
				k.box(arm[2],V(.029,.073,.064),V(-.074,0,0),rubber)
				k.box(arm[2],V(.009,.048,.045),V(-.091,0,0),glass)
			end
		end
	end
	local function legs(m,_,k)
		for i,s in sides do
			local leg = m.legs[i]
			k.band(leg[1],.216,.234,0,0,.18,web)
			local width = if i==1 then .07 else .056
			k.box(leg[1],V(width,.153,.185),V(s*.126,0,0),armor)
			k.box(leg[1],V(width+.009,.161,.053),V(s*.128,0,.063),web)
			k.guard(leg[2],V(.204,.226,.143),V(0,0,-.054),web)
			k.guard(leg[2],V(.165,.068,.137),V(0,.112,-.039),armor)
			k.guard(leg[2],V(.105,.014,.026),V(0,.147,-.04),carbon)
			if winter then k.band(leg[2],.195,.214,0,0,.56,snow) end
		end
	end
	local function shoes(m,_,k)
		for _,leg in m.legs do
			k.box(leg[3],V(.201,.081,.099),V(0,.002,-.113),rubber)
			k.box(leg[3],V(.158,.018,.057),V(0,.058,-.043),armor)
			k.box(leg[3],V(.057,.088,.021),V(0,.019,.152),cloth)
		end
	end
	return {id=id,name=name,case=tier,about=about,collection=if skull then nil else "sweat",parts={
		head={name.." / Headgear",{covers=true,swatch=armor,build=head}},
		face={name.." / Mask",{skin=web,swatch=glass,build=face}},
		top={name.." / Carrier",{jacket=cloth,sleeve=cloth,belt=web,build=top}},
		back={name.." / Pack",{swatch=armor,build=back}},
		hands={name.." / Gloves",{hands=web,build=hands}},
		legs={name.." / Pants",{pants=cloth,build=legs}},
		shoes={name.." / Boots",{shoe=web,build=shoes}},
	}}
end

-- Fictional uniforms inspired by field, polar, counter-terror and maritime units.
return {
	laner=operator("laner","Lane Eight","rare","75th Ranger-inspired patrol. Scrim helmet, single-tube night vision and four mag pouches.",
		rgb(85,94,69),rgb(119,119,84),rgb(45,53,42),rgb(159,224,255)),
	chill=operator("chill","Cold Queue","rare","MJK-inspired arctic patrol. Insulated hood, amber snow goggles and a winter pack.",
		snow,rgb(146,164,179),rgb(66,80,96),rgb(255,154,53)),
	split=operator("split","Split Time","rare","SAS-inspired counter-terror kit. Sealed respirator, helmet light and radio pack.",
		rgb(57,61,83),rgb(81,87,99),rgb(23,28,37),rgb(171,217,96)),
	pacer=operator("pacer","Pacer","epic","GIGN-inspired intervention kit. Ballistic visor, reinforced sleeves and entry tools.",
		rgb(39,53,76),rgb(81,106,131),rgb(21,31,45),rgb(90,235,240)),
	hush=operator("hush","Hush","legendary","SEAL-inspired combat diver. Red dive mask, breathing unit and twin tanks.",
		rgb(16,23,29),rgb(55,66,73),rgb(35,44,51),rgb(221,40,61)),
	reaper=operator("reaper","Reaper","epic","GROM-inspired night raid. Skull balaclava, dual night vision and a trauma kit.",
		rgb(20,21,24),rgb(53,54,55),rgb(31,32,34),rgb(103,255,158)),
}
