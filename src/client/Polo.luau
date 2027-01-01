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
	-- Wrap the ear flaps around the nape, including when worn over a different face.
	k.box(h,V(.295,.207,.079),V(0,.104,.096),graphite)
	k.box(h,V(.299,.149,.061),V(0,.143,.112),red)
	k.box(h,V(.289,.027,.049),V(0,.069,.121),wine)
	-- Flat crown with stepped corners and a woven goggle band.
	k.box(h,V(.3,.102,.289),V(0,.248,.001),red)
	k.box(h,V(.257,.041,.249),V(0,.311,.008),red)
	k.box(h,V(.076,.044,.252),V(0,.312,.008),graphite)
	k.box(h,V(.076,.066,.296),V(0,.269,.001),graphite)
	k.box(h,V(.265,.024,.094),V(0,.205,-.125),black,{rx=.08})
	k.box(h,V(.309,.048,.303),V(0,.236,.004),piping)
	k.box(h,V(.084,.057,.014),V(0,.236,.159),black)
	k.box(h,V(.053,.028,.008),V(0,.236,.168),steel,metal)
	k.box(h,V(.046,.026,.046),V(0,.265,-.172),steel,metal)
	for _,s in sides do
		k.box(h,V(.05,.17,.213),V(.129*s,.173,.006),red)
		k.box(h,V(.052,.182,.162),V(.132*s,.068,.015),graphite,{rx=-.12})
		k.box(h,V(.054,.065,.187),V(.136*s,.126,.003),black)
		for i=-1,1 do
			k.box(h,V(.012,.035,.023),V(.162*s,.128,.004+i*.033),white,{rx=-.18})
		end
		k.box(h,V(.014,.028,.028),V(.161*s,.015,.013),steel,metal)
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

-- All equipped jackets and wardrobe cards share one local, immutable print.
local printContent
local function loadPrint()
	local encoder=game:GetService("EncodingService")
	local packed=encoder:Base64Decode(buffer.fromstring(script.Parent.PoloPixels.Value))
	local pixels=encoder:DecompressBuffer(packed,Enum.CompressionAlgorithm.Zstd)
	local size=Vector2.new(320,256)
	local image=game:GetService("AssetService"):CreateEditableImage({Size=size})
	if not image then return false end
	image:WritePixelsBuffer(Vector2.zero,size,pixels)
	return Content.fromObject(image)
end

local function racePrint(part)
	if printContent==nil then
		local ok,content=pcall(loadPrint)
		printContent=if ok then content else false
	end
	if printContent then
		local decal=Instance.new("Decal")
		decal.Face=Enum.NormalId.Front
		decal.ColorMapContent=printContent
		decal.Parent=part
		return decal
	end
	-- EditableImage memory can be exhausted on mobile. Keep flat type even there.
	local gui=Instance.new("SurfaceGui")
	gui.Face=Enum.NormalId.Front
	gui.CanvasSize=Vector2.new(320,256)
	gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
	gui.LightInfluence=1
	local function label(text,y,h,bg,fg,font)
		local line=Instance.new("TextLabel")
		line.Size=UDim2.fromOffset(320,h)
		line.Position=UDim2.fromOffset(0,y)
		line.BackgroundColor3=bg
		line.BorderSizePixel=0
		line.TextColor3=fg
		line.Font=font
		line.TextScaled=true
		line.Text=text
		line.Parent=gui
	end
	label("POLO",0,85,graphite,white,Enum.Font.Antique)
	label("1992",85,171,white,black,Enum.Font.GothamBlack)
	gui.Parent=part
	return gui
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
	local bib=k.box(c,V(.265,.258,.009),V(0,.344,-.124),graphite)
	bib.decorate=racePrint
	for i,arm in m.arms do
		local s=2*i-3
		k.box(c,V(.128,.047,.193),V(.21*s,.486,.005),red,{rz=-s*.21})
		k.panel(arm[1],.159,.163,0,0,.015,.98,graphite)
		k.panel(arm[1],.038,.148,.072*s,0,.015,.991,red)
		k.panel(arm[1],.02,.089,.092*s,0,.19,.54,white)
		k.panel(arm[1],.012,.052,.107*s,0,.24,.46,scarlet)
		k.panel(arm[2],.145,.147,0,0,-.02,.84,graphite)
		k.panel(arm[2],.033,.136,.066*s,0,0,.84,red)
		k.panel(arm[2],.013,.111,.084*s,0,.62,.712,white)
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
		face={"Trackside",{skin=rgb(187,121,85),swatch=rgb(187,121,85),solid=true}},
		top={"Polo 1992",{jacket=graphite,sleeve=graphite,belt=red,build=jacket}},
		back={"Stadium Pouch",{swatch=wine,build=beltPack}},
		hands={"Driving Gloves",{hands=blue,build=gloves}},
		legs={"Alpine Track Pants",{pants=black,build=pants}},
		shoes={"Two-Tone Boots",{shoe=leather,build=boots}},
	}}
