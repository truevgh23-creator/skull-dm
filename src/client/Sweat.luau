-- Original competitive outfits. IDs and order are persistent.
local Operators = require(script.Parent.Operators)
local rgb,V = Color3.fromRGB,Vector3.new
local coal,black = rgb(27,30,37),rgb(9,10,14)
local function outfit(id,name,tier,shape,body,trim,signal,about)
	local heavy = shape=="helmet"
	local function head(m,look,k)
		if look.face.id=="bare" and shape~="visor" then k.eyes(black,false,.043) end
		if heavy then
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
		else
			-- The shell stays complete even when the face slot is empty.
			k.box(m.head,V(.282,.069,.29),V(0,.235,.001),body)
			k.box(m.head,V(.23,.031,.253),V(0,.277,.01),body)
			k.box(m.head,V(.261,.16,.054),V(0,.14,.121),trim)
			k.box(m.head,V(.278,.023,.052),V(0,.201,-.129),black)
			for _,s in {-1,1} do
				k.box(m.head,V(.033,.04,.235),V(s*.112,.274,.038),trim,{rx=-.17})
				k.box(m.head,V(.012,.008,.148),V(s*.112,.297,.039),signal,{rx=-.17})
				k.box(m.head,V(.061,.012,.008),V(.098*s,.229,-.146),signal,{rz=s*.38})
			end
			if look.face.id=="bare" then
				k.box(m.head,V(.26,.08,.033),V(0,.15,-.125),black)
				k.box(m.head,V(.188,.012,.008),V(0,.154,-.144),signal)
			end
		end
		for _,s in {-1,1} do
			k.box(m.head,V(.034,.144,.206),V(s*.136,.138,.005),body)
			k.box(m.head,V(.028,.079,.102),V(s*.141,.082,-.071),trim,{rx=.41})
			k.box(m.head,V(.01,.023,.095),V(s*.157,.157,-.022),signal,{rx=.22})
		end
	end
	local function face(m,_,k)
		k.box(m.head,V(.245,.112,.049),V(0,.062,-.107-k.push),trim)
		for _,s in {-1,1} do
			k.box(m.head,V(.048,.011,.008),V(s*.065,.069,-.134-k.push),body,{rz=s*.44})
		end
		if heavy then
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
		else
			k.box(m.head,V(.251,.078,.024),V(0,.143,-.126-k.push),black)
			k.box(m.head,V(.206,.012,.008),V(0,.149,-.142-k.push),signal,{neon=true})
			k.box(m.head,V(.011,.042,.008),V(.059,.149,-.143-k.push),signal,{neon=true})
		end
	end
	local function top(m,_,k)
		for i,arm in m.arms do
			local s = if i==1 then -1 else 1
			local width = if heavy then .204 else .185
			k.box(m.chest,V(width,.102,.21),V(.232*s,.466,0),trim,{rz=-s*.22})
			k.box(m.chest,V(.033,.115,.18),V(.313*s,.411,0),body,{rz=s*.26})
			k.box(m.chest,V(.038,.022,.13),V(.318*s,.413,0),signal,{rz=s*.26})
			k.guard(arm[2],V(.163,.168,.117),V(0,0,-.021),trim)
			k.guard(arm[2],V(.026,.126,.089),V(.081*s,0,-.022),body)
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
		else
			for i=1,3 do
				k.box(m.chest,V(.38,.049,.245),V(0,.276+i*.055,0),trim)
			end
			k.box(m.chest,V(.016,.14,.012),V(-.104,.391,-.129),signal,{neon=true})
			for _,s in {-1,1} do
				k.box(m.waist,V(.15,.128,.045),V(s*.08,.176,-.114),trim,{rz=s*.18})
				k.box(m.chest,V(.17,.066,.049),V(s*.078,.39,-.147),body,{rz=s*.44})
				k.box(m.chest,V(.137,.012,.008),V(s*.078,.382,-.174),signal,{rz=s*.44,neon=true})
			end
		end
	end
	local function back(m,_,k)
		if id=="null" then
			for _,s in {-1,1} do
				local tilt = -.24*s
				k.box(m.chest,V(.101,.31,.095),V(.089*s,.365,.155),trim,{rz=tilt})
				k.box(m.chest,V(.027,.222,.012),V(.089*s,.365,.205),signal,{rz=tilt})
			end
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
			k.guard(leg[2],V(.204,.226,.143),V(0,0,-.054),trim)
			k.guard(leg[2],V(.159,.066,.139),V(0,.112,-.039),body)
			k.guard(leg[2],V(.093,.012,.022),V(0,.147,-.028),if heavy then trim else signal)
			if heavy and i==2 then
				local side = if i==1 then -1 else 1
				k.box(leg[1],V(.076,.171,.189),V(side*.129,0,0),trim)
				k.box(leg[1],V(.079,.176,.052),V(side*.135,0,.065),black)
			end
			k.band(leg[1],.218,.238,0,0,.27,trim)
			k.band(leg[1],.012,.084,if i==1 then -.112 else .112,0,.115,signal)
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
	Operators.laner,
	outfit("checkpoint","Checkpoint","rare","helmet",rgb(97,92,76),coal,rgb(246,180,69),"Twin amber optics, field radio and ammo pouches."),
	Operators.chill,
	Operators.split,
	outfit("breach","Breach","epic","helmet",black,rgb(49,54,60),rgb(255,66,46),"Quad night vision and a heavy plate carrier."),
	Operators.pacer,
	outfit("null","Zero Ping","legendary","visor",black,rgb(25,17,37),rgb(198,84,255),"Violet slit and segmented armor."),
	Operators.hush,
	silhouette("whiteout","Whiteout",30,rgb(255,255,255)),
	silhouette("blackout","Blackout",50,rgb(0,0,0)),
}
