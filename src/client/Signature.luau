-- Stable per-weapon finishes. IDs stay independent of universal paints and mastery.
local Mods=require(script.Parent.Mods)
local T={byGun={},byId={}}
local function rgb(s) return Color3.fromRGB(tonumber(s:sub(1,2),16),tonumber(s:sub(3,4),16),tonumber(s:sub(5),16)) end
local function pair(n,id,a,b)
	T.byGun[id]={}
	for i,encoded in {a,b} do
		local name,body,trim,grip,light,style=encoded:match("(.+)|(%x+) (%x+) (%x+) (%x+) (%d)")
		local code=200+n*2+i
		local look={name=name,gun=id,code=code,metal=rgb(body),wood=rgb(grip),accent=rgb(light),mod=rgb(trim),
			style=tonumber(style),shine=i==1,glow=i==2}
		if i==1 then look.rank=math.min(2+n%3,#Mods.track(id)) else look.price=45+5*(n%5) end
		T.byId[code]=look
		table.insert(T.byGun[id],look)
	end
end
pair(0,"rifle","Copperhead|193c36 c36f36 091b20 f6ca74 1","Cloud Circuit|ceeaff 354caa 212040 00feee 2")
pair(1,"ak","Tiger Ash|e58321 141821 432522 ffffbd 3","Koi Garden|efebe3 d73226 19344b ff9066 4")
pair(2,"burst","Lunar Guard|929aac efd998 293247 fff6dd 5","Poison Dart|123139 c6fd3b 071217 48ff99 6")
pair(3,"badger","Dust Devil|c4a878 453f36 614732 f0903d 4","Night Runner|281e49 b53b90 11112a fe46d2 1")
pair(4,"val","Birch Ghost|d2d3b8 353c36 6e7045 f2cb4e 3","Deep Freeze|09405b 91e4f2 052d44 74fdff 5")
pair(5,"smg","Redline|78192d efdab6 23222b ffa05b 2","Pop Soda|2383ed ff3794 fbf9e3 fff351 4")
pair(6,"vector","Ceramic|e6ded6 af442b 313640 f4ad39 5","Ultraviolet|261952 573bdf 13102e c06bff 6")
pair(7,"uzis","Midas Twins|282328 e9b753 633e32 fff799 1","Bubblegum|f87fbe 64dceb 60418b ffdbf5 3")
pair(8,"mp7","Waspline|343234 f6c531 22242c ffeb9f 3","Ion Drift|49628e 30d0ee 172132 74fff0 2")
pair(9,"mp5","Black Forest|233c25 759255 302820 d4b782 4","Hot Wire|23232a fc4e24 492530 ffbe40 6")
pair(10,"revolver","High Roller|681c26 f5cc77 1c1114 fff0cd 5","Supernova|4b2b70 ff643d 280c38 ffc352 1")
pair(11,"fiveseven","Blue Steel|224772 c0cce6 0f1b34 f4db78 2","Lime Zest|b6e752 186750 24342c e4ff66 4")
pair(12,"shotgun","Pit Boss|782e18 d69f60 282126 ffc866 6","Heatwave|300e0b e65315 120f11 ff981c 3")
pair(13,"doublebarrel","Outlaw|663822 ccac70 291d17 f8d178 5","Cherry Bomb|bc182f 412534 271128 ff6791 2")
pair(14,"autoshotgun","Ironclad|454659 8897a5 292427 e6af6b 1","Radioactive|4d7032 202c1c 2a3229 99ff14 6")
pair(15,"duals","Porcelain|ece8dc 365188 85aace e2be6e 4","Sugar Rush|e058ca 69399c f9ab82 53ffff 2")
pair(16,"lmg","Badlands|ab7042 5d402c 33251c f4c352 3","Industrial|30343b edab19 1c2226 fff050 5")
pair(17,"minigun","Titanium|86949f 273349 161e2d dfe6ff 2","Magma Core|312327 a42b10 161319 ff5e1b 1")
pair(18,"launcher","Hazmat|e6bd36 242834 444537 ffe889 6","Starfall|232652 7b63e5 14192b e5c1ff 4")
pair(19,"rpg","Crocodile|4d5e30 232e22 6a5a36 c0c557 1","Solar Flare|9e3426 f7ac2b 421723 fff262 5")
pair(20,"flamethrower","Boiler Room|753825 cf8755 372620 fbc98d 2","Blue Inferno|18385b 185bce 07162a 40cdff 3")
pair(21,"bow","Willow|b18c57 344633 4a3121 d6ed8f 5","Moon Petal|aca4ed f47ab5 53234f ffe0fb 4")
pair(22,"crossbow","Ravenwing|292838 715988 13131e cab6e7 6","Toxic Bloom|216354 ef56ae 0b2f32 85ff81 2")
pair(23,"katana","Ronin|e5e3d3 c51e21 231c23 ead184 3","Spirit Tide|a6ebee 187da0 113852 55faff 5")
pair(24,"sniper","Old Glory|91412c 32405e 4f2b1d fde0b0 4","Aurora|18304b 278782 181d32 71ffbe 1")
pair(25,"awp","Snow Leopard|dedbe0 525967 313544 ffa645 4","Dragon Fruit|d7246e 302036 4e1f37 9cfd57 3")
pair(26,"fal","Brass Falcon|9f723f 403126 211b19 f5cc87 5","Deep Signal|164254 127493 0e232b ffa35a 2")
pair(27,"railgun","Obsidian|171620 564870 29273d e4d9ff 6","Pulsar|443d93 f989c8 2e2358 a5ffff 1")
pair(28,"hunter","Saddle Tan|8a5226 e0b25a 2a1a10 ffe2a6 3","Night Marshal|1d2a44 9fb8d8 111722 7fd8ff 2")
-- Fixed IDs per weapon, three new finishes apiece. Keep previous 201–256 intact.
-- Each line gives receiver, furniture, grip and inlay colours. The cut of
-- the backing plate is independent of the subject of the enamel miniature.
local function trio(n,id,a,b,c)
	local entries=T.byGun[id]
	for i,data in {a,b,c} do
		local name,body,trim,grip,light=data:match("^(.+)|(%x+) (%x+) (%x+) (%x+)$")
		local code=301+n*3+i-1
		-- первые 28 стволов заняли все пары из семи оправ и двенадцати эмблем, дальше своя оправа
		local cut=if n<28 then (math.floor(n/4)+i-1)%7+1 else 8
		local motif=n%4*3+i
		local look={code=code,gun=id,name=name,metal=rgb(body),mod=rgb(trim),wood=rgb(grip),accent=rgb(light),
			cut=cut,motif=motif,style=cut,shine=cut==1 or cut==3 or cut==6,glow=cut==4 or cut==7}
		if i==1 then
			look.rank=math.min(#Mods.track(id),entries[1].rank+3)
		else
			look.price=if i==2 then 70 else 95
		end
		T.byId[code]=look
		table.insert(entries,look)
	end
end
-- Scarab / crossed blades / lunar transit
trio(0,"rifle","Nile Regent|164846 d89c45 13232c 93ebc4","Pit Viper|e4dfc8 b82f20 29252e f89024","Night Transit|172348 a56ab9 0d152f fbe6b9")
-- Faceted stone / ship's wheel / firebird
trio(1,"ak","Ruby Court|531526 b58a4d 291717 f45f68","Dockyard 08|215071 e6c58e 121d30 f56229","Vermilion|b72324 2b2737 271621 ffd27b")
-- Flower / comet / horned mask
trio(2,"burst","Plum Pavilion|ece1d4 77284c 351d33 dc5992","Ion Sprint|163439 49b7b0 101c26 ffbd3d","Blue Oni|163a84 4f79af 131726 fbd4ac")
-- Wave / fleur-de-lis / ice crystal
trio(3,"badger","Old Harbour|214a5d c5a36d 1e2d32 91e8f4","Grand Prix|1a2934 b13432 191b1d f9d679","Polar Mist|bde1f1 345484 131b3d e7ffff")
trio(4,"val","Stag Beetle|382e24 8d993d 171d12 f5c151","Ember Steel|34353d c46140 241c20 ffd6ac","Red Orbit|301b33 941d3d 180d1c ff516a")
trio(5,"smg","Cut Glass|13353f b6e4df 1b2635 6effe1","Captain Flint|1c2232 bd8146 523526 fae7b0","Cinderbird|431b25 e75121 1c111c ffb542")
trio(6,"vector","Peony GT|f7d8df bf3769 38192e fff2b0","Star Chaser|432b70 c662ac 1b1638 83f8ff","Shogun Zero|181e25 b59c75 11141d ff4637")
trio(7,"uzis","Poolside|20aabc f59471 103652 fff9c6","Prince Twins|5e347b e0b674 301a42 fff2d9","Cryo Coil|143750 4873a0 191a3a 49faff")
trio(8,"mp7","Scarab Jade|385f56 9c7541 13221c 75e6b1","Duelist|561831 e9a57c 282131 f56466","Crescent Vale|302961 bd93d1 171635 fbd894")
trio(9,"mp5","Garnet Reef|662b36 d18375 302236 ffa781","Dry Dock|b3b4aa 354252 18212f ffd260","Firecrest|5b1422 bf5633 241720 ffd184")
trio(10,"revolver","Desert Rose|ebb38c 734536 431c21 ef3855","Sixth Sun|161c3c bf8543 392941 ffd553","Hannya|b52c39 efe0bf 31172a 29182c")
trio(11,"fiveseven","High Tide|0b4764 7abeb9 0b223d f2d18a","Kings Guard|272e42 8e7950 211d27 ffc342","Wintermint|b5e5d7 608fb2 143034 f5fffc")
trio(12,"shotgun","Scarab Works|363841 92805b 231d1d fcad32","Rust Ronin|943a25 d29969 312126 ffdb8f","Sea of Tranquility|425d91 cbd3de 27284a fff6dc")
trio(13,"doublebarrel","Vault Breaker|242937 697993 171820 55ecd0","Black Sail|273538 a68b6f 302419 ead6a4","Ashen Wings|88283a d8bc84 381821 ffb178")
trio(14,"autoshotgun","Iron Orchid|25222e 8b7690 171726 ff75c7","Meteor Rain|342a4b b66b62 221931 f9ac66","Frostbite|c1def3 455577 222942 76c9ef")
trio(15,"duals","Undertow|272951 426cc7 181932 36e7cf","Velvet Pair|7c1f46 bd7f57 271625 fbd2b9","Snow Angels|f4eee1 99abc6 34495b 60cceb")
trio(16,"lmg","Jungle Idol|304336 b29853 172522 fbb353","Lancer|7c99b7 d3d7c8 2a364c ffe890","Dark Crescent|37224c 846bb3 16122e f09dff")
trio(17,"minigun","Bloodstone|38262a a13d39 1d191c ff9e87","Arctic Fleet|adcbd4 456786 172936 e8fff9","Plasma Roc|501643 d05190 17132c ffc16c")
trio(18,"launcher","Marigold|374336 df883a 42261c ffe273","White Comet|cad8eb 475071 22253e fffffa","Hellmouth|331f26 a04439 1e111e ff902f")
trio(19,"rpg","Tsunami|193848 497393 192632 64f8f2","Silver Throne|96a9b5 3c475f 232837 f8de97","Zero Kelvin|1a4167 337bb8 111934 a1ffff")
trio(20,"flamethrower","Amber Fossil|a54829 e4ad68 3e2725 fcdf97","Flareblade|28182b c04059 201629 ffd358","Solar Occult|2c2933 bd954e 47252b fcb65a")
trio(21,"bow","Quartz Veil|debfc4 97677c 4d3048 ffeadb","North Star|202b56 5784ba 171a35 9bfdfc","Phoenix Song|8c162a d39d42 331621 ffe497")
trio(22,"crossbow","Lilac Hunt|7970b4 d2acd2 252842 fff1f4","Sky Piercer|233551 764fa8 1c1432 67edff","Red Seer|451b26 b57954 21191e fcc86d")
trio(23,"katana","White Rapids|d3dfeb 26789a 122642 93f7ff","Astral Lily|332859 9d77c5 151632 f4b7ed","Frozen Oath|d2e7ec 718c99 30405a f9ffff")
trio(24,"sniper","Scarab Nebula|2c254c 427c82 141831 88fbce","Highland|3b4239 c99f60 532f26 dfdcd2","Night Rally|252b3e ff9955 141925 f1e5ab")
trio(25,"awp","Amethyst|402562 ae75c9 191430 f2ceff","Admiralty|142e49 b49052 17233c f1edca","Blaze GT|e14717 1c2538 181923 ffe177")
trio(26,"fal","Midnight Iris|191c45 48598a 16152e 89baff","Astronomer|704528 b88a4e 312020 ffdf8a","Redline Mask|f2e7d5 ca272d 262130 373545")
trio(28,"hunter","Bison Trail|6b3f22 d9c9a3 2b1c12 ffb457","Ghost Town|cfd3cf 5a5f66 24282c 9ef0d0","Tin Star|8d949c d8a93a 3a2a18 fff1a8")
trio(27,"railgun","Gravity Well|1f3760 6c57bc 16162e 64f4ff","Imperial Dawn|ebd8b8 a07443 382030 fff4ca","Ice Circuit|313749 7d9bac 172238 5dfaff")
-- Match the finish to the machined part, never to a random coordinate.
local Node=require(script.Parent.Node)
local metal,matte,light=Enum.Material.Metal,Enum.Material.SmoothPlastic,Enum.Material.Neon
local black,white=rgb("10121b"),rgb("fff6df")
local V=Vector3.new
local sin,cos,tau,pi=math.sin,math.cos,math.pi*2,math.pi
local function binding(look)
	return look.mod or look.metal:Lerp(look.accent,.43)
end
function T.finish(look,p)
	local role,d=p.role,p.size
	local trim=binding(look)
	local span=math.max(d.X,d.Y,d.Z)
	local detail=math.min(d.Y,d.Z)<.019 or span<.058
	local steel=look.metal
	local base=p.base
	local luma=base.R*.28+base.G*.6+base.B*.12
	local color,material=steel,if look.shine then metal else matte
	if role=="wood" then
		color,material=look.wood,matte
	elseif role=="accent" then
		color,material=look.accent,if look.glow and span<.17 then light else metal
	elseif role=="mod" or role=="trim" then
		color,material=trim,metal
	elseif detail then
		color,material=if span<.046 then look.accent else trim,metal
	elseif d.Z>3.6*d.Y and d.Y<.074 then
		color,material=trim:Lerp(black,.36),metal
	elseif d.Y>d.Z*1.35 then
		color=if look.style==4 then trim else look.wood:Lerp(steel,.32)
	elseif look.style==3 and span<.175 then
		color=trim
	elseif look.style==6 then
		color=steel:Lerp(trim,.17)
	end
	-- Separate blued steel, lacquer, grip and polished fittings. Recesses
	-- keep the lightness of the factory part, even on pale ivory finishes.
	local finish=look.cut or look.style or 1
	local relief=math.min(d.Y,d.Z)
	if role=="mod" or role=="trim" then
		if span<.032 then
			color=look.accent:Lerp(white,.16)
		elseif relief<.014 and span>.055 then
			color=if finish==1 or finish==5 then trim:Lerp(look.accent,.32) else trim:Lerp(black,.53)
		elseif span>.154 and relief>.041 then
			color=if finish==2 or finish==4 then trim else steel:Lerp(trim,.4)
			material=if finish==3 then metal else matte
		end
	elseif role=="metal" and not detail then
		if d.Y>d.Z*1.35 then
			color=if finish==7 then trim:Lerp(steel,.32) else color:Lerp(trim,.24)
			material=metal
		elseif d.Z>.22 and d.Y>.05 then
			color=if finish==5 then steel:Lerp(black,.18) else steel
		elseif d.Z<.14 and d.Y>.035 then
			color=if finish==3 then look.wood:Lerp(trim,.37) else color:Lerp(trim,.24)
		end
	elseif role=="wood" and d.Z>.16 and finish~=4 then
		color=look.wood:Lerp(steel,.16)
	end
	if material~=light then
		color=if luma<.2 then color:Lerp(black,(.2-luma)*.85) else color:Lerp(white,math.min(.14,(luma-.2)*.24))
	end
	return color,material,if material==metal then .085 else 0
end

-- Fit in the largest free patch on BOTH sides of the actual receiver.
-- Includes the protrusions of the current attachment set in panel coordinates.
local function mount(root)
	local all,candidates={},{}
	local function visit(parent,frame,shown)
		for _,p in parent.children do
			if p.role=="hand" or p.cosmetic then continue end
			local cf=frame*p.cf
			if p.size and p.alpha<.5 then
				local d=p.size+(p.visualGrow or Vector3.zero)
				local item={p=p,cf=cf*CFrame.new(p.visualShift or Vector3.zero),d=d}
				table.insert(all,item)
				if shown and p.visible and (p.role=="metal" or p.role=="wood" or p.role=="mod" or p.role=="trim") then
					item.r=math.min(d.Y,d.Z)*.43
					item.factor=if p.role=="metal" then 1 else .8
					table.insert(candidates,item)
				end
			end
			if #p.children>0 then visit(p,cf,shown and p.visible) end
		end
	end
	visit(root,CFrame.identity,true)
	table.sort(candidates,function(a,b) return a.r>b.r end)
	local score,best=0,nil
	local patches={}
	for _,a in candidates do
		if best and a.r<math.max(.012,score*.35) then break end
		local capacity,patch=0,nil
		local d,z=a.d,a.d.X*.5
		local obstacles={}
		for _,b in all do
			if a==b then continue end
			local rel=a.cf:ToObjectSpace(b.cf)
			local pos=rel.Position
			local function extent(dir)
				return (math.abs(dir.X)*b.d.X+math.abs(dir.Y)*b.d.Y+math.abs(dir.Z)*b.d.Z)*.5
			end
			local x=extent(rel:VectorToObjectSpace(Vector3.xAxis))
			if math.abs(pos.X)+x<z-.0001 or math.abs(pos.X)-x>z+.016 then continue end
			local y=extent(rel:VectorToObjectSpace(Vector3.yAxis))
			local w=extent(rel:VectorToObjectSpace(Vector3.zAxis))
			if math.abs(pos.Y)<y+d.Y*.5 and math.abs(pos.Z)<w+d.Z*.5 then
				table.insert(obstacles,{pos.Y,pos.Z,y,w})
			end
		end
		for _,fy in {0,-.17,.17,-.30,.30} do
			for _,fz in {0,-.18,.18,-.31,.31,-.4,.4} do
				local y,w=d.Y*fy,d.Z*fz
				local r=math.min(a.r,d.Y*.49-math.abs(y),d.Z*.49-math.abs(w))
				for _,box in obstacles do
					local dy=math.max(0,math.abs(y-box[1])-box[3])
					local dz=math.max(0,math.abs(w-box[2])-box[4])
					r=math.min(r,math.sqrt(dy*dy+dz*dz)-.001)
					if r<=capacity then break end
				end
				if r>capacity then
					capacity=r
					patch={p=a.p,center=(a.p.visualShift or Vector3.zero)+V(0,y,w),r=r,width=d.X,
						pos=a.cf*V(0,y,w),value=r*a.factor}
				end
			end
		end
		if patch then
			-- Clearance along each of the two axes of the selected plate.
			-- Keep the entire ornament inside one face, including its tips.
			local localPoint=patch.center-(a.p.visualShift or Vector3.zero)
			local y,z0=localPoint.Y,localPoint.Z
			local spans={d.Z*.5-z0,d.Z*.5+z0,d.Y*.5-y,d.Y*.5+y}
			for _,box in obstacles do
				local dy,dz=box[1]-y,box[2]-z0
				if math.abs(dy)<box[3]+patch.r*.54 then
					local j=if dz>=0 then 1 else 2
					spans[j]=math.min(spans[j],math.abs(dz)-box[4])
				end
				if math.abs(dz)<box[4]+patch.r*.54 then
					local j=if dy>=0 then 3 else 4
					spans[j]=math.min(spans[j],math.abs(dy)-box[3])
				end
			end
			patch.spans=spans
			if patch.value>score then score,best=patch.value,patch end
			table.insert(patches,patch)
		end
	end
	if best then
		local pins={}
		table.sort(patches,function(a,b) return a.value>b.value end)
		for _,p in patches do
			if p.r<.012 or (p.pos-best.pos).Magnitude<math.max(.105,3*best.r) then continue end
			if pins[1] and (p.pos-pins[1].pos).Magnitude<.14 then continue end
			p.r=math.min(p.r*.9,best.r*.62)
			table.insert(pins,p)
			if #pins==2 then break end
		end
		best.pins=pins
	end
	return best
end

-- Stable art direction per pair, in catalog order. All contours are solid
-- castings. No line segments, texture uploads or player asset permissions.
local seals={
	"eye","atom", "claw","koi", "moon","drop", "vortex","star",
	"leaf","ice", "wing","bubble", "lotus","atom", "crown","bubble",
	"bee","vortex", "leaf","spark", "dice","sun", "shield","citrus",
	"dice","sun", "star","cherry", "shield","hazard", "lotus","citrus",
	"sun","gear", "gear","atom", "hazard","star", "eye","sun",
	"gear","drop", "leaf","moon", "wing","lotus", "sun","koi",
	"star","ice", "paw","leaf", "wing","atom", "shield","vortex",
	"paw","star"
}
local universal={Volt="spark",Gold="crown",Arctic="ice",Blood="drop",Neon="atom",Bone="paw",Toxic="hazard",
	Void="vortex",Sunfall="sun",["Glacier Pulse"]="ice",["Gold Fault"]="royal",Prism="star",Eclipse="moon"}
-- Eight settings, twelve miniature emblems. Each pairing occurs only once.
-- Dimensions are fractions of the *clear* radius, measured after attachments.
local function miniature(look,stamp,disc,rim,gem,warm,enamel)
	local cut,id=look.cut,look.motif
	local function leaf(y,z,h,w,color,angle,l)
		stamp(l or 4,y,z,h,w,color,angle,"petal")
	end
	if cut==1 then -- gilt compass bezel
		disc(1,0,0,1,rim)
		disc(2,0,0,.855,enamel)
		for j=0,3 do disc(3,.865*cos(j*pi/2),.865*sin(j*pi/2),.062,warm) end
	elseif cut==2 then -- lozenge number plate
		stamp(1,0,0,1.39,1.39,rim,.785)
		stamp(2,0,0,1.23,1.23,enamel,.785)
	elseif cut==3 then -- shell and pearls
		disc(1,0,0,.91,rim)
		disc(2,0,0,.8,enamel)
		for i=-1,1 do disc(3,-.84+.12*math.abs(i),i*.39,.082,warm) end
	elseif cut==4 then -- split armour
		for side=-1,1,2 do
			stamp(1,0,.55*side,1.18,.39,rim,side*.11)
		end
		stamp(2,0,0,1.27,1.22,enamel,0)
	elseif cut==5 then -- lacquer
		disc(1,0,0,.96,gem)
		disc(2,0,0,.87,rim)
		disc(3,0,0,.77,enamel)
	elseif cut==6 then -- crystalline
		stamp(1,0,0,1.4,1.4,rim,0)
		stamp(2,0,0,1.39,1.39,rim,.785)
		disc(3,0,0,.73,enamel)
	elseif cut==8 then -- marshal's badge: five-point rim with rivets
		for j=0,4 do
			local a=j*tau/5
			stamp(1,.47*cos(a),.47*sin(a),.94,.34,rim,a,"petal")
			disc(3,.92*cos(a),.92*sin(a),.07,warm)
		end
		disc(2,0,0,.78,enamel)
	else -- orbital
		disc(1,0,0,.82,enamel)
		for i=0,2 do
			local a=i*tau/3+.51
			leaf(cos(a)*.815,sin(a)*.815,.58,.135,rim,a+1.57,2)
			disc(3,cos(a+.49)*.84,sin(a+.49)*.84,.086,gem)
		end
	end
	-- Vary the silhouette inside each setting as well as its metalwork.
	local phase=(cut-4)/3
	if id==1 then -- beetle with split wing cases
		disc(4,.31,0,.172,warm)
		for side=-1,1,2 do
			leaf(-.12,(.174+.035*phase)*side,.74,.25,gem,-(.19+.125*phase)*side,5)
			if cut==2 or cut==5 then leaf(.45,.12*side,.26,.081,warm,.59*side,6) end
			leaf(.1,.387*side,.48,.12,rim,.55*side)
		end
	elseif id==2 then
		local slope=.74+phase*.21
		for sign=-1,1,2 do
			stamp(if sign==1 then 4 else 5,0,0,1.18,.135,if sign==1 then warm else gem,sign*slope)
			stamp(6,-.36*cos(slope),-.36*sin(slope)*sign,.093,.35+phase*.092,rim,sign*slope)
		end
		disc(7,0,0,.11,enamel)
	elseif id==3 then
		disc(4,0,0,.54,gem)
		local offset=.145+.078*phase
		disc(5,.11,offset,.426,enamel)
		stamp(6,.11,offset,.24,.24,warm,.785+.76*phase)
	elseif id==4 then
		stamp(4,0,0,.815,.815,gem,.785)
		stamp(5,0,0,.545,.545,rim,.785+.35*phase)
		stamp(6,.095*phase,-.065,.284,.284,warm,if cut%2==0 then 0 else .785)
	elseif id==5 then
		local spokes=2+cut%4
		for i=0,spokes-1 do stamp(4+i,0,0,1.21,.077,gem,i*pi/spokes+.31*phase) end
		disc(9,0,0,.432,rim)
		disc(10,0,0,.317,enamel)
		disc(11,0,0,.135,warm)
	elseif id==6 then
		for side=-1,1,2 do
			leaf(.155+.072*phase,side*.293,.762,.201,gem,(.82-.28*phase)*side)
			leaf(-.113,side*.315,.486,.142,rim,1.24*side)
		end
		leaf(-.061,0,.95,.185,warm,0,5)
		disc(6,.302,0,.126,gem)
	elseif id==7 then
		local petals=3+cut
		for i=1,petals do
			local a=tau*i/petals
			leaf(.32*cos(a),.32*sin(a),.52,1.5/petals,gem,a+.24*phase)
		end
		disc(6,0,0,.137,warm)
	elseif id==8 then
		leaf(-.09,-.135,.91,.138,rim,.85+.3*phase)
		leaf(-.214,.027,.69,.095,gem,.85+.3*phase)
		if cut%2==0 then disc(5,.36,-.31,.064,warm) end
		disc(6,.196,.221,.245,gem)
		disc(7,.236,.192,.125,warm)
	elseif id==9 then
		stamp(4,-.085,0,.696,.696,gem,.785)
		for side=-1,1,2 do
			leaf(.292,side*.307,.601,.173,gem,(.43+.34*phase)*side)
			leaf(-.01,side*.195,.288,.119,enamel,side*(1.12+.31*phase),6)
		end
		stamp(6,-.28,0,.121,.25,enamel,0)
	elseif id==10 then
		disc(4,-.066,0,.524,gem)
		disc(5,.018,.105,.419,enamel)
		disc(6,-.049,.135,.242+.065*phase,rim)
		disc(7,.044,.058,.157+.05*phase,warm)
		disc(8,.382,-.28,.101,warm)
	elseif id==11 then
		leaf(.031,0,1.13,.205,warm,0)
		for side=-1,1,2 do leaf(.035+.127*phase,side*.276,.723,.228,gem,(.75+.32*phase)*side) end
		stamp(6,-.188,0,.134,.67,rim,0)
		stamp(7,-.196,0,.195,.195,warm,.785)
	elseif id==12 then
		local rays=3+cut
		for i=1,rays do
			local a=tau*i/rays
			stamp(4,.39*cos(a),.39*sin(a),.43,.101,gem,a)
		end
		if rays<=6 then
			for i=1,rays do
				local a=tau*(i-.5)/rays
				disc(5,.48*cos(a),.48*sin(a),.067,warm)
			end
		end
		disc(5,0,0,.24,rim)
		stamp(6,0,0,.244,.244,warm,.785)
	end
end

local function cast(main,look,marks)
	local m=main
	local kind=if look.cut then "miniature" elseif look.code then seals[look.code-200] else universal[look.name]
	assert(kind,look.name)
	local rim=if look.name=="Gold Fault" then rgb("db9a37") else binding(look)
	local gem=look.accent
	local enamel=look.metal:Lerp(black,.69)
	local warm=gem:Lerp(white,.44)
	local function stamp(layer,y,z,h,w,color,angle,form)
		local pos=m.center+V(0,y*m.r,z*m.r)
		local function place(x,depth)
			local node=Node.box(m.p,V(depth,h*m.r,w*m.r),pos+V(x,0,0),color,"inlay")
			node.cf*=CFrame.Angles(angle or 0,0,0)
			node.cosmetic=true
			if form=="round" then node.primitive=Enum.PartType.Cylinder end
			if form=="petal" then node.oval=true end
			node.material=if color==gem and look.glow then light elseif color==enamel then matte else metal
			node.reflect=if node.material==metal then .08 else 0
			table.insert(marks,node)
		end
		local edge=m.width*.5+.0015*layer
		if form=="petal" then
			for side=-1,1,2 do place(side*edge,.004) end
		else
			place(0,2*edge)
		end
	end
	local function disc(l,y,z,r,c) stamp(l,y,z,2*r,2*r,c,0,"round") end
	local function bloom(n,dist,len,width,angle,c)
		for i=1,n do
			local a=tau*i/n+angle
			stamp(3,cos(a)*dist,sin(a)*dist,len,width,c,a,"petal")
		end
	end
	local function jewel()
		disc(5,0,0,.235,rim)
		disc(6,0,0,.155,gem)
	end
	local function furniture()
		local maxIndex,reach=1,0
		for i,space in m.spans do
			if space>reach then maxIndex,reach=i,space end
		end
		local run=math.min(5.2,(reach-.003)/m.r)-1.12
		if run<.81 then return end
		local dir=if maxIndex%2==1 then 1 else -1
		local vertical=maxIndex>2
		local function place(l,u,v,length,w,col,shape)
			local along=dir*(1.12+run*u)
			local y,z=if vertical then along else v,if vertical then v else along
			stamp(l,y,z,if vertical then length else w,if vertical then w else length,col,0,shape)
		end
		-- Sculpted fluting, single-piece enamel spears or a recessed clasp.
		local style=look.cut or look.style or (if look.glow then 7 elseif look.shine then 1 else 3)
		if style==1 or style==5 then
			place(1,.5,0,run,.88,rim,"petal")
			place(2,.48,0,run*.80,.60,enamel,"petal")
			place(3,.41,0,run*.49,.19,warm,"petal")
		elseif style==2 or style==4 then
			place(1,.5,0,run,.79,enamel)
			place(2,.45,0,run*.79,.42,rim)
			place(3,.24,0,run*.31,.22,gem)
		elseif style==3 or style==6 then
			place(1,.45,-.21,run*.89,.33,rim,"petal")
			place(1,.55,.21,run*.89,.33,gem,"petal")
		else
			place(1,.5,0,run,.69,enamel)
			place(2,.50,0,run*.87,.35,rim,"petal")
			place(3,.50,0,run*.68,.12,gem,"petal")
		end
	end
	furniture()
	if not look.cut then
		disc(1,0,0,1,rim)
		disc(2,0,0,.88,enamel)
	end
	if look.cut then
		miniature(look,stamp,disc,rim,gem,warm,enamel)
	elseif kind=="royal" or kind=="lotus" or kind=="citrus" then
		bloom(if kind=="royal" then 9 elseif kind=="lotus" then 6 else 8,.49,.65,if kind=="lotus" then .34 else .245,0,gem)
		jewel()
	elseif kind=="moon" or kind=="vortex" then
		disc(3,0,0,.71,gem)
		disc(4,.13,.14,.575,enamel)
		if kind=="vortex" then bloom(3,.4,.7,.21,.65,rim) end
		stamp(6,.12,.19,.32,.32,warm,.785)
	elseif kind=="star" or kind=="sun" or kind=="ice" or kind=="gear" then
		local n=if kind=="ice" then 6 elseif kind=="star" then 4 elseif kind=="gear" then 8 else 10
		for i=1,n do
			local a=tau*i/n
			stamp(3,.57*cos(a),.57*sin(a),.44,if kind=="gear" then .24 else .125,gem,a)
		end
		disc(4,0,0,.47,rim)
		disc(5,0,0,.33,if kind=="sun" then gem else enamel)
		if kind~="gear" then stamp(6,0,0,.31,.31,warm,.785) end
	elseif kind=="paw" or kind=="bubble" or kind=="cherry" then
		if kind=="paw" then
			disc(3,-.24,0,.39,gem)
			for i=-1.5,1.5 do disc(3,.54-.15*i*i,.375*i,.157,warm) end
		elseif kind=="bubble" then
			disc(3,-.22,-.2,.43,gem) disc(4,.32,.36,.25,rim) disc(3,.49,-.23,.14,warm)
			disc(4,-.07,-.32,.081,white)
		else
			for side=-1,1,2 do
				disc(3,-.26,side*.33,.30,gem)
				stamp(4,.22,side*.18,.73,.106,warm,-side*.44,"petal")
				disc(5,-.17,side*.33-.075,.063,white)
			end
		end
	elseif kind=="eye" or kind=="atom" or kind=="bee" or kind=="wing" then
		for side=-1,1,2 do
			if kind=="atom" then stamp(3,0,0,1.6,.24,gem,side*.85,"petal")
			else
				for i=0,2 do
					stamp(3,.24-.2*i,side*(.46-.06*i),.71-i*.12,.147,if i==0 then warm else rim,side*(if kind=="wing" then .91 else 1.22),"petal")
				end
			end
		end
		disc(5,0,0,.34,gem)
		if kind=="eye" then stamp(6,0,0,.58,.13,enamel,0,"petal") else disc(6,0,0,.16,enamel) end
	elseif kind=="claw" or kind=="leaf" or kind=="crown" then
		for i=-1,1 do
			stamp(3,0,i*.37,if i==0 then 1.42 else 1.01,.26,if i==0 then warm else gem,if kind=="claw" then .38 else i*.36,"petal")
		end
		if kind=="crown" then stamp(5,-.4,0,.19,1.06,rim,0) end
	elseif kind=="hazard" then
		for i=1,3 do
			local a=i*tau/3
			disc(3,.5*cos(a),.5*sin(a),.31,gem)
			disc(4,.6*cos(a),.6*sin(a),.17,enamel)
		end
		jewel()
	elseif kind=="dice" then
		stamp(3,0,0,1.1,1.1,warm,.3)
		for i=0,3 do
			local a=i*tau/4+1.085
			disc(4,cos(a)*.465,sin(a)*.465,.108,enamel)
		end
		disc(4,0,0,.108,enamel)
	elseif kind=="koi" then
		for side=-1,1,2 do
			disc(3,.35*side,0,.33,if side==1 then warm else rim)
			disc(4,.37*side,0,.092,enamel)
			stamp(3,.14*side,.49*side,.75,.32,if side==1 then warm else rim,.57,"petal")
		end
	else
		stamp(3,0,0,.98,.98,rim,.785)
		if kind=="drop" then disc(4,-.21,0,.42,gem)
		elseif kind=="spark" then stamp(4,0,0,1.27,.28,gem,.36)
		else stamp(4,0,0,.72,.72,enamel,.785) jewel() end
	end
	-- Smaller furniture is cast on separate free faces, usually stock and
	-- magazine. The outline sits below the enamel, with a raised center pin.
	for index,pin in main.pins do
		m=pin
		if index==1 then furniture() end
		if look.cut==2 or look.cut==4 or look.cut==6 or kind=="royal" or kind=="shield" or kind=="star" or kind=="dice" or kind=="ice" then
			stamp(1,0,0,1.35,1.35,rim,pi/4)
			stamp(2,0,0,.98,.98,enamel,pi/4)
			stamp(3,0,0,.57,.57,gem,pi/4)
		elseif look.cut==5 or look.cut==7 or kind=="lotus" or kind=="leaf" or kind=="wing" or kind=="paw" or kind=="cherry" then
			for i=-1,1 do
				stamp(2,0,i*.41,if i==0 then 1.65 else 1,.33,if i==0 then gem else rim,i*.46,"petal")
			end
		else
			disc(1,0,0,.94,rim)
			disc(2,0,0,.72,enamel)
			disc(3,0,0,.42,gem)
		end
	end
end

function T.inlay(root,look)
	if root.lookKey==look then return end
	if root.paintMarks then for _,n in root.paintMarks do n:remove() end end
	root.lookKey=look
	root.paintMarks={}
	if root.volt and not look.metal then
		look={name="Volt",metal=rgb("0b173f"),mod=rgb("378edc"),accent=rgb("9aefff"),glow=true}
	end
	if not look.metal then return end
	for _,body in root.decorBodies or {root} do
		local m=mount(body)
		if m then cast(m,look,root.paintMarks) end
	end
end
return T
