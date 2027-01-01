-- Append only. The order of character sets is persisted in profiles.
local V,rgb=Vector3.new,Color3.fromRGB
local ink,paper=rgb(23,21,35),rgb(255,244,219)
local glow={neon=true}
local function outfit(id,name,tier,about,base,trim,pop,hat,pack)
	local skate,lofi,sundae=id=="kickflip",id=="lofi",id=="sundae"
	local cat,ace,sun=id=="catbyte",id=="cardsharp",id=="solstice"

	local function head(m,_,k)
		local h=m.head
		if skate then
			k.box(h,V(.284,.095,.297),V(0,.248,.01),base)
			k.box(h,V(.216,.04,.235),V(0,.302,.015),base)
			k.box(h,V(.28,.023,.174),V(.034,.219,-.179),trim,{rz=.08})
			k.box(h,V(.074,.05,.012),V(0,.257,-.14),paper)
			k.box(h,V(.04,.04,.015),V(0,.256,-.143),pop,{rz=.785})
		elseif lofi then
			k.box(h,V(.26,.086,.255),V(0,.24,.02),trim)
			for i=-2,2 do
				k.box(h,V(.056,.09,.056),V(i*.049,.239-.022*math.cos(i*2),-.106),trim,{rz=-.2})
			end
			k.box(h,V(.318,.035,.092),V(0,.306,0),base)
			for _,s in {-1,1} do
				k.box(h,V(.026,.167,.09),V(.146*s,.227,0),ink)
				k.box(h,V(.077,.141,.132),V(.154*s,.134,0),base)
				k.box(h,V(.013,.077,.075),V(.195*s,.134,0),pop,{rz=0,rx=.785,neon=true})
			end
		elseif sundae then
			for i=0,3 do
				local w=.338-i*.061
				k.box(h,V(w,.082,w),V(.021*math.sin(i*3),.25+i*.065,0),if i%2==0 then trim else paper,{ry=.13*i})
			end
			k.box(h,V(.084,.082,.084),V(.026,.5,0),pop,{rz=.24})
			k.box(h,V(.016,.09,.016),V(.056,.561,0),rgb(64,126,69),{rz=-.46})
			for i=-2,2 do k.box(h,V(.013,.044,.014),V(i*.058,.255,-.17),if i%2==0 then pop else base,{rz=i*.6}) end
		elseif cat then
			k.box(h,V(.315,.097,.315),V(0,.25,0),base)
			k.box(h,V(.284,.184,.073),V(0,.151,.113),base)
			for _,s in {-1,1} do
				k.box(h,V(.066,.19,.276),V(s*.131,.148,0),base)
				for i=0,2 do k.box(h,V(.103-.03*i,.042,.074),V(s*(.116+.011*i),.32+.037*i,-.039),base) end
				k.box(h,V(.05,.056,.011),V(s*.12,.32,-.081),pop,glow)
			end
		elseif ace then
			k.box(h,V(.413,.028,.38),V(0,.218,0),ink)
			k.box(h,V(.26,.206,.253),V(0,.323,0),base)
			k.box(h,V(.272,.053,.26),V(0,.268,0),pop)
			k.box(h,V(.285,.028,.275),V(0,.431,0),ink)
			k.box(h,V(.079,.118,.012),V(.082,.317,-.137),paper,{rz=-.25})
			k.box(h,V(.038,.038,.009),V(.082,.319,-.149),pop,{rz=.785})
		else
			k.box(h,V(.28,.082,.276),V(0,.244,0),trim)
			for i=0,11 do
				local a=i*math.pi/6
				local blade=k.box(h,V(.055,if i%2==0 then .146 else .085,.041),V(),pop,{metal=true})
				k.anim(function(t)
					blade.cf=CFrame.new(0,.152,.113)*CFrame.Angles(0,0,a+t*.37)*CFrame.new(0,.282,0)
				end)
			end
		end
	end

	local function face(m,_,k)
		if cat or sun then
			k.box(m.head,V(.235,.171,.033),V(0,.132,-.13),ink)
			for _,s in {-1,1} do
				k.box(m.head,V(.027,.051,.011),V(s*.053,.145,-.151),pop,glow)
				if cat then
					k.box(m.head,V(.035,.013,.012),V(.018*s,.097,-.15),paper,{rz=s*.26})
					k.box(m.head,V(.038,.011,.01),V(.082*s,.107,-.151),trim)
				end
			end
		elseif ace then
			k.box(m.head,V(.223,.09,.027),V(0,.15,-.125),paper)
			for _,s in {-1,1} do k.box(m.head,V(.06,.022,.014),V(s*.055,.144,-.142),ink,{rz=s*.25}) end
			k.box(m.head,V(.028,.028,.011),V(.055,.113,-.143),pop,{rz=.785})
		elseif sundae then
			k.eyes(ink,false,.024)
			for _,s in {-1,1} do k.box(m.head,V(.042,.019,.008),V(s*.076,.115,-.121),trim) end
		else
			k.box(m.head,V(.218,.017,.024),V(0,.151,-.128),ink)
			for _,s in {-1,1} do
				k.box(m.head,V(.09,.064,.021),V(s*.057,.145,-.141),if skate then ink else base)
				k.box(m.head,V(.046,.009,.009),V(s*.057,.161,-.155),pop,{rz=.12})
			end
		end
	end

	local function top(m,_,k)
		local chest=m.chest
		k.box(chest,V(.36,.07,.233),V(0,.488,0),trim)
		if ace then
			for _,s in {-1,1} do
				k.box(chest,V(.087,.232,.027),V(.077*s,.389,-.117),paper,{rz=-s*.45})
				k.box(chest,V(.088,.054,.047),V(.04*s,.469,-.149),pop,{rz=.18*s})
			end
			k.box(chest,V(.041,.045,.051),V(0,.47,-.15),ink)
		elseif lofi then
			for i=-3,3 do
				local n=.055+.116*math.abs(math.sin(i*2+.32))
				k.box(chest,V(.024,n,.017),V(i*.038,.296+n*.5,-.121),if i%2==0 then pop else trim)
			end
		elseif skate then
			for i=-3,3 do
				for j=0,1 do k.box(chest,V(.044,.045,.02),V(i*.044,.35+j*.045,-.12),if (i+j)%2==0 then paper else ink) end
			end
		else
			k.box(chest,V(.145,.145,.024),V(0,.371,-.12),trim,{rz=.785})
			k.box(chest,V(.078,.078,.024),V(0,.371,-.135),pop,{rz=.785,neon=sun or cat})
			if sundae then k.box(m.waist,V(.305,.14,.039),V(0,.147,-.102),paper) end
		end
		for i,arm in m.arms do
			k.band(arm[1],.165,.165,0,0,.62,if i==1 and cat then pop else trim)
			k.band(arm[1],.17,.17,0,0,.15,pop)
		end
	end

	local function back(m,_,k)
		local p=m.chest
		if skate then
			local function deck(w,h,d,x,y,z,c,angle)
				k.box(p,V(w,h,d),V(0,.313,.178)+CFrame.Angles(0,0,-.55):VectorToWorldSpace(V(x,y,z)),c,{rz=-.55,rx=angle})
			end
			deck(.193,.67,.042,0,0,0,base)
			deck(.198,.15,.016,0,0,.025,paper)
			deck(.102,.102,.016,0,0,.036,pop)
			for _,s in {-1,1} do
				deck(.192,.105,.04,0,s*.369,.022,trim,s*.4)
				deck(.217,.034,.057,0,s*.237,.041,ink)
				for _,x in {-1,1} do deck(.044,.076,.073,x*.1,s*.237,.064,pop) end
			end
		elseif ace then
			for i=-2,2 do
				local cf=CFrame.new(0,.21,.17+i*.017)*CFrame.Angles(0,0,i*.53)
				local card=k.box(p,V(.199,.29,.014),V(),paper)
				local suit=k.box(p,V(.081,.081,.013),V(),if i%2==0 then pop else ink)
				card.cf=cf*CFrame.new(0,.213,0)
				suit.cf=cf*CFrame.new(0,.285,.014)*CFrame.Angles(0,0,math.pi/4)
			end
		elseif sun then
			for i=0,15 do
				local a=i*math.pi/8
				local arc=k.box(p,V(.135,.049,.043),V(),if i%4==0 then paper else pop,glow)
				arc.cf=CFrame.new(0,.326,.197)*CFrame.Angles(0,0,a)*CFrame.new(0,.318,0)
			end
			k.box(p,V(.2,.2,.05),V(0,.326,.197),trim,{rz=math.pi/4})
		elseif sundae then
			k.box(p,V(.26,.32,.153),V(0,.334,.174),base)
			k.box(p,V(.29,.045,.18),V(0,.51,.174),paper)
			k.box(p,V(.038,.2,.04),V(.057,.604,.174),pop,{rz=-.32})
			for i=-1,1 do k.box(p,V(.035,.31,.019),V(i*.085,.335,.253),paper) end
		elseif lofi then
			k.box(p,V(.41,.272,.144),V(0,.337,.181),trim)
			k.box(p,V(.345,.197,.025),V(0,.337,.261),ink)
			for _,s in {-1,1} do
				k.box(p,V(.096,.096,.026),V(.088*s,.347,.277),paper,{rz=.785})
				k.box(p,V(.048,.048,.025),V(.088*s,.347,.293),ink)
			end
			k.box(p,V(.22,.017,.024),V(0,.263,.277),pop)
		else
			k.box(p,V(.342,.273,.139),V(0,.315,.177),base)
			k.box(p,V(.279,.212,.031),V(0,.326,.261),ink)
			for _,s in {-1,1} do
				k.box(p,V(.039,.079,.014),V(s*.072,.335,.284),pop,glow)
				k.box(p,V(.083,.084,.085),V(s*.114,.475,.161),trim,{rz=s*.26})
			end
		end
	end

	local function hands(m,_,k)
		for _,arm in m.arms do
			k.band(arm[2],.135,.135,0,0,.32,trim)
			k.band(arm[2],.141,.141,0,0,.09,pop)
		end
	end
	local function pants(m,_,k)
		for i,leg in m.legs do
			local s=if i==1 then -1 else 1
			k.band(leg[1],.017,.086,s*.105,0,.94,base)
			k.band(leg[2],.167,.167,0,0,if skate then .64 else .19,if ace then ink else base)
			k.band(leg[2],.173,.173,0,0,.08,pop)
		end
	end
	local function shoes(m,_,k)
		for _,leg in m.legs do
			k.box(leg[3],V(.195,.034,.31),V(0,-.038,0),paper)
			k.box(leg[3],V(.125,.021,.062),V(0,.057,-.061),pop)
		end
	end
	return {id=id,name=name,about=about,case=tier,collection="arcade",parts={
		head={hat,{covers=true,swatch=base,build=head,lift=if sundae then .27 else .14}},
		face={name.." / Face",{skin=if sun or cat then ink elseif ace then paper else rgb(206,151,115),swatch=pop,build=face}},
		top={name.." / Jacket",{jacket=base,sleeve=base,belt=trim,build=top}},
		back={pack,{swatch=trim,build=back}},
		hands={name.." / Cuffs",{hands=trim,build=hands}},
		legs={name.." / Pants",{pants=if sundae then paper else trim,build=pants}},
		shoes={name.." / Kicks",{shoe=base,build=shoes}},
	}}
end

return {
	outfit("kickflip","Kickflip","rare","Checkered tee and a street deck.",rgb(28,135,105),rgb(39,44,65),rgb(255,154,42),"Sideways Cap","Street Deck"),
	outfit("lofi","Lo-Fi","rare","Big headphones, tape deck and an equalizer.",rgb(115,93,207),rgb(37,34,65),rgb(67,240,217),"Stereo Set","Mixtape"),
	outfit("sundae","Sundae","rare","Strawberry swirl with a cherry on top.",rgb(64,186,183),rgb(255,152,188),rgb(216,42,72),"Soft Serve","Milkshake"),
	outfit("catbyte","Catbyte","epic","A neon alley cat with a pocket arcade.",rgb(46,34,85),rgb(212,60,159),rgb(77,242,242),"Pixel Ears","Pocket Arcade"),
	outfit("cardsharp","Wild Card","epic","A stage magician with five aces.",rgb(81,28,58),ink,rgb(239,49,80),"False Bottom","Fifth Ace"),
	outfit("solstice","Solstice","legendary","A living eclipse with a turning sunburst.",rgb(37,26,51),rgb(162,68,31),rgb(255,178,42),"Sunburst","Corona"),
}
