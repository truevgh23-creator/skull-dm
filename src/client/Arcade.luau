-- Append only. The order of character sets is persisted in profiles.
local street=require(script.Parent.Streetwear)
local V,rgb=Vector3.new,Color3.fromRGB
local ink,paper=rgb(23,21,35),rgb(255,244,219)
local glow={neon=true}
local function outfit(id,name,tier,about,base,trim,pop,hat,pack)
	local lofi,sundae=id=="lofi",id=="sundae"
	local cat,ace,sun=id=="catbyte",id=="cardsharp",id=="solstice"

	local function head(m,_,k)
		local h=m.head
		if lofi then
			k.box(h,V(.27,.105,.27),V(0,.253,.02),trim)
			k.box(h,V(.246,.149,.081),V(0,.151,.117),trim)
			for i=-2,2 do
				k.box(h,V(.056,.09,.056),V(i*.049,.239-.022*math.cos(i*2),-.106),trim,{rz=-.2})
			end
			k.box(h,V(.338,.042,.118),V(0,.341,0),base)
			for _,s in {-1,1} do
				k.box(h,V(.026,.19,.09),V(.156*s,.236,0),ink)
				k.box(h,V(.091,.178,.168),V(.169*s,.134,0),base).primitive=Enum.PartType.Cylinder
				k.box(h,V(.013,.077,.075),V(.215*s,.134,0),pop,{rz=0,rx=.785,neon=true})
			end
		elseif sundae then
			for i=0,3 do
				local w=.338-i*.061
				k.box(h,V(w,.082,w),V(.021*math.sin(i*3),.25+i*.065,0),if i%2==0 then trim else paper,{ry=.13*i})
			end
			k.box(h,V(.084,.082,.084),V(.026,.5,0),pop,{rz=.24}).oval=true
			k.box(h,V(.263,.171,.123),V(0,.131,.078),rgb(106,45,56))
			for _,s in {-1,1} do
				k.box(h,V(.068,.139,.129),V(.125*s,.151,.018),rgb(106,45,56),{rz=s*.107})
				k.box(h,V(.098,.084,.116),V(.154*s,.077,.066),rgb(130,57,65),{rz=s*.47})
			end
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
			k.box(h,V(.281,.086,.276),V(0,.244,0),trim)
			k.box(h,V(.293,.016,.285),V(0,.251,0),pop)
			k.box(h,V(.069,.069,.021),V(0,.227,-.144),pop,{rz=.785})
			k.box(h,V(.034,.034,.014),V(0,.227,-.163),paper,glow)
			for _,s in {-1,1} do
				k.box(h,V(.063,.19,.218),V(s*.133,.134,.017),base,{rz=-s*.12})
				k.box(h,V(.02,.169,.018),V(s*.123,.124,-.101),pop,{rz=-s*.12})
			end
			for i=0,11 do
				local a=i*math.pi/6
				local blade=k.box(h,V(.044,if i%2==0 then .146 else .085,.041),V(),pop,glow)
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
				k.box(m.head,V(.09,.064,.021),V(s*.057,.145,-.141),base)
				k.box(m.head,V(.046,.009,.009),V(s*.057,.161,-.155),pop,{rz=.12})
			end
		end
	end

	local function top(m,_,k)
		local chest=m.chest
		if ace then
			k.box(chest,V(.36,.07,.233),V(0,.488,0),trim)
			k.box(m.waist,V(.337,.091,.224),V(0,.145,0),pop)
			k.box(m.waist,V(.344,.022,.23),V(0,.166,0),base)
			local brass=rgb(255,195,82)
			for _,s in {-1,1} do
				k.box(chest,V(.087,.232,.027),V(.077*s,.389,-.117),paper,{rz=-s*.45})
				k.box(chest,V(.088,.054,.047),V(.04*s,.469,-.149),pop,{rz=.18*s})
				k.box(chest,V(.153,.09,.186),V(s*.188,.497,.012),ink,{rz=-s*.22})
				k.box(m.waist,V(.027,.027,.014),V(s*.085,.206,-.113),brass,{metal=true})
				local tail=k.box(m.waist,V(.158,.496,.047),V(),base)
				k.box(tail,V(.164,.067,.053),V(0,-.196,0),pop)
				k.box(tail,V(.07,.07,.056),V(0,-.229,0),brass,{rz=.785})
				k.anim(function(t,motion)
					tail.cf=CFrame.new(s*.088,.188,.113)*CFrame.Angles(-.31-motion.lift,.09*s,.21*s+motion.sway+.045*math.sin(t*3))*CFrame.new(0,-.248,0)
				end)
			end
			k.box(chest,V(.041,.045,.051),V(0,.47,-.15),ink)
		elseif lofi then
			k.cut(m.abdomen,V(.058,.034,.044))
			k.box(chest,V(.416,.148,.259),V(0,.464,.036),trim)
			k.box(chest,V(.329,.188,.036),V(0,.365,-.123),ink)
			k.box(m.waist,V(.379,.043,.249),V(0,.139,0),trim)
			for i=-3,3 do
				local bar=k.box(chest,V(.022,.09,.011),V(i*.038,.35,-.148),if i%2==0 then pop else base)
				k.anim(function(t)
					local n=.081+.046*math.sin(5*t+i*1.72)*math.sin(t*2+i)
					bar.size=V(.022,n,.011)
					bar.cf=CFrame.new(i*.038,.298+n*.5,-.148)
				end)
			end
			for i,arm in m.arms do
				local s=2*i-3
				k.box(chest,V(.077,.293,.277),V(.182*s,.353,0),base,{rz=-s*.094})
				k.box(chest,V(.019,.258,.019),V(.144*s,.354,-.142),paper,{rz=-s*.094})
				k.panel(arm[1],.222,.213,0,0,-.04,.45,base)
				k.panel(arm[1],.212,.209,0,0,.47,.925,base)
				k.panel(arm[1],.226,.218,0,0,.31,.39,pop)
				k.panel(arm[2],.187,.192,0,0,0,.41,base)
			end
		elseif sundae then
			k.box(chest,V(.263,.228,.029),V(0,.367,-.121),paper)
			k.box(m.waist,V(.31,.179,.033),V(0,.16,-.107),paper)
			for _,s in {-1,1} do
				k.box(chest,V(.044,.27,.031),V(.136*s,.382,-.12),trim,{rz=-.147*s})
				k.box(chest,V(.068,.063,.029),V(.038*s,.37,-.148),pop).oval=true
				k.box(chest,V(.014,.064,.012),V(.022*s,.417,-.147),rgb(41,143,89),{rz=s*.52})
				k.box(m.waist,V(.164,.105,.065),V(.086*s,.118,.123),trim,{rz=.24*s})
			end
			k.box(m.waist,V(.36,.048,.253),V(0,.112,0),trim)
			for _,arm in m.arms do
				k.panel(arm[1],.193,.19,0,0,0,.63,base)
				k.panel(arm[1],.209,.208,0,0,.51,.67,paper)
				k.panel(arm[1],.214,.212,0,0,.55,.61,trim)
			end
		elseif cat then
			k.box(chest,V(.424,.164,.243),V(0,.468,.054),trim)
			k.box(chest,V(.328,.107,.253),V(0,.461,-.011),base)
			k.box(m.waist,V(.365,.09,.232),V(0,.245,0),ink)
			k.box(m.waist,V(.34,.094,.212),V(0,.156,0),trim)
			k.box(chest,V(.31,.052,.022),V(0,.356,-.124),ink,{rz=.4})
			for i,arm in m.arms do
				local s=2*i-3
				local accent=if i==1 then pop else trim
				k.box(chest,V(.016,.145,.018),V(.075*s,.4,-.14),accent,{rz=-.1*s})
				k.box(chest,V(.03,.043,.019),V(.068*s,.326,-.144),accent,glow)
				k.panel(arm[1],.194,.197,0,0,0,.625,ink)
				k.panel(arm[1],.206,.202,0,0,.45,.595,accent)
				k.panel(arm[2],.174,.177,0,0,-.014,.40,base)
			end
		else
			k.box(chest,V(.29,.138,.235),V(0,.489,.03),base)
			k.box(chest,V(.258,.023,.24),V(0,.532,.03),pop)
			k.box(chest,V(.151,.151,.025),V(0,.369,-.127),pop,{rz=.785})
			k.box(chest,V(.119,.119,.022),V(0,.369,-.145),ink,{rz=.785})
			k.box(chest,V(.067,.067,.02),V(0,.369,-.162),paper,glow).oval=true
			for i,arm in m.arms do
				local s=2*i-3
				k.box(chest,V(.257,.087,.243),V(s*.209,.485,.01),trim,{rz=s*.42})
				k.box(chest,V(.27,.025,.25),V(s*.192,.527,.01),pop,{rz=s*.42})
				k.box(chest,V(.147,.045,.219),V(s*.266,.425,.01),pop,{rz=s*.42})
				k.panel(arm[1],.165,.169,0,0,.38,.53,trim)
				k.panel(arm[1],.168,.171,0,0,.57,.63,pop,glow)
				local robe=k.box(m.waist,V(.154,.543,.039),V(),base)
				k.box(robe,V(.161,.024,.044),V(0,-.219,0),pop)
				k.box(robe,V(.029,.543,.044),V(.065*s,0,0),trim)
				k.anim(function(t,motion)
					robe.cf=CFrame.new(s*.14,.12,.083)*CFrame.Angles(-.29-motion.lift-.05*math.sin(t*2),0,s*.26+motion.sway)*CFrame.new(0,-.27,0)
				end)
			end
		end
	end

	local function back(m,_,k)
		local p=m.chest
		if ace then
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
			k.box(p,V(.126,.126,.024),V(0,.326,.233),pop,{rz=math.pi/4})
			k.box(p,V(.087,.087,.027),V(0,.326,.25),paper,glow).oval=true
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
			local root=k.box(p,V(.084,.092,.252),V(0,.104,.223),base)
			local curl=k.box(root,V(.083,.084,.253),V(),base)
			local tip=k.box(curl,V(.081,.081,.235),V(),trim)
			k.box(tip,V(.089,.089,.092),V(0,0,.079),pop,glow)
			k.anim(function(t,motion)
				root.cf=CFrame.new(0,.151,.124)*CFrame.Angles(.79-motion.lift,.7+.21*math.sin(3*t)+motion.sway,0)*CFrame.new(0,0,.123)
				curl.cf=CFrame.new(0,0,.113)*CFrame.Angles(-.57,.412,0)*CFrame.new(0,0,.117)
				tip.cf=CFrame.new(0,0,.113)*CFrame.Angles(-1.22+.24*math.sin(3*t-.6),.2,0)*CFrame.new(0,0,.106)
			end)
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
		if sundae then
			k.box(m.hips[1],V(.429,.139,.287),V(0,-.013,0),trim)
			k.box(m.hips[2],V(.142,.073,.039),V(0,0,-.15),paper)
		elseif cat then
			k.box(m.hips[2],V(.426,.078,.28),V(),ink)
			k.box(m.hips[2],V(.083,.061,.024),V(0,0,-.146),pop)
		elseif sun then
			k.box(m.hips[2],V(.412,.084,.269),V(),trim)
			k.box(m.hips[2],V(.094,.094,.035),V(0,0,-.14),pop,{rz=.785})
		end
		for i,leg in m.legs do
			local s=2*i-3
			local a,b=leg[1],leg[2]
			if lofi then
				k.panel(a,.256,.276,.021*s,0,0,.98,trim)
				k.panel(a,.065,.185,.133*s,.012,.22,.71,base)
				k.panel(a,.076,.191,.132*s,.012,.23,.33,pop)
				k.panel(b,.221,.243,.012*s,0,0,.69,trim)
				k.panel(b,.237,.256,.012*s,0,.61,.742,base)
				k.panel(b,.212,.233,.012*s,0,.755,.835,pop)
			elseif sundae then
				k.cut(b,V(-.029,-.035,0))
				k.cut(a,V(-.051,-.052,0))
				k.panel(a,.248,.278,s*.019,0,.03,.537,trim)
				k.panel(a,.194,.019,s*.003,.148,.02,.56,paper)
				k.panel(a,.249,.282,s*.019,0,.49,.574,base)
				k.panel(b,.168,.182,0,0,.12,.194,trim)
				k.panel(b,.168,.182,0,0,.225,.285,base)
			elseif cat then
				local stripe=if i==1 then pop else trim
				k.panel(a,.236,.253,s*.013,0,0,.63,base)
				k.panel(a,.248,.264,s*.013,0,.49,.628,stripe)
				k.panel(a,.211,.234,0,0,.736,.847,ink)
				k.panel(b,.197,.217,0,0,0,.41,base)
				k.panel(b,.138,.059,0,.103,.08,.374,ink)
				k.panel(b,.084,.015,0,.138,.19,.247,stripe,glow)
			elseif ace then
				k.panel(a,.014,.066,s*.106,0,.024,.98,pop)
				k.panel(b,.012,.063,s*.092,0,.01,.98,pop)
				k.panel(b,.203,.212,0,0,.57,.87,base)
			else
				k.panel(a,.218,.233,0,0,.04,.72,base)
				k.panel(a,.228,.243,0,0,.69,.78,pop)
				k.panel(b,.188,.207,0,0,0,.66,base)
				k.panel(b,.104,.044,0,.119,.054,.262,pop,{ry=.785})
				k.panel(b,.196,.214,0,0,.35,.406,trim)
			end
		end
	end
	local function shoes(m,_,k)
		for i,leg in m.legs do
			local p=leg[3]
			if sundae then
				k.cut(p,V(0,-.015,0),V(0,.039,0))
				k.cut(leg[4],V(-.059,-.014,-.027),V(0,.052,0))
				k.box(p,V(.201,.043,.322),V(0,-.008,0),paper)
				for _,s in {-1,1} do
					k.box(p,V(.227,.082,.082),V(0,-.049,s*.096),trim).primitive=Enum.PartType.Cylinder
					k.box(p,V(.234,.038,.038),V(0,-.049,s*.096),pop).primitive=Enum.PartType.Cylinder
				end
				k.box(p,V(.13,.027,.063),V(0,.093,-.061),paper)
			elseif ace then
				k.box(p,V(.212,.153,.197),V(0,.065,.044),paper)
				k.box(p,V(.209,.037,.316),V(0,-.058,0),ink)
				k.box(p,V(.024,.043,.046),V(.111*(2*i-3),.074,.039),pop,{rx=.785})
			else
				local accent=if cat and i==2 then trim else pop
				k.box(p,V(.208,.051,.334),V(0,-.048,0),if sun then trim else ink)
				k.box(p,V(.214,.018,.339),V(0,-.022,0),accent,glow)
				k.box(p,V(.219,.149,.22),V(0,.076,.029),base)
				k.box(p,V(.229,.039,.232),V(0,.133,.029),accent)
				k.box(p,V(.124,.033,.052),V(0,.05,-.101),if sun then pop else paper)
			end
		end
	end
	return {id=id,name=name,about=about,case=tier,collection="arcade",parts={
		head={hat,{covers=true,swatch=base,build=head,lift=if sundae then .27 else .14}},
		face={name.." / Face",{skin=if sun or cat then ink elseif ace then paper else rgb(206,151,115),swatch=pop,build=face}},
		top={name.." / Jacket",{jacket=base,sleeve=base,belt=trim,build=top}},
		back={pack,{swatch=trim,build=back}},
		hands={name.." / Cuffs",{hands=trim,build=hands}},
		legs={name.." / Pants",{pants=if sundae then paper elseif sun then rgb(48,31,60) else trim,build=pants}},
		shoes={name.." / Kicks",{shoe=base,build=shoes}},
	}}
end

return {
	street.kickflip,
	outfit("lofi","Lo-Fi","rare","Big headphones, tape deck and an equalizer.",rgb(115,93,207),rgb(37,34,65),rgb(67,240,217),"Stereo Set","Mixtape"),
	outfit("sundae","Sundae","rare","Cherry counter uniform, striped socks and quad skates.",rgb(64,186,183),rgb(255,152,188),rgb(216,42,72),"Soft Serve","Milkshake"),
	outfit("catbyte","Catbyte","epic","A neon alley cat with a pocket arcade.",rgb(46,34,85),rgb(212,60,159),rgb(77,242,242),"Pixel Ears","Pocket Arcade"),
	outfit("cardsharp","Wild Card","epic","A stage magician with five aces.",rgb(81,28,58),ink,rgb(239,49,80),"False Bottom","Fifth Ace"),
	outfit("solstice","Solstice","legendary","A living eclipse with a turning sunburst.",rgb(37,26,51),rgb(162,68,31),rgb(255,178,42),"Sunburst","Corona"),
	street.backlot,
	street.slipstream,
	require(script.Parent.Polo),
}
