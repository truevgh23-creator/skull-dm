-- BLOOM V2 / terraced sanctuary. Local coordinates in game metres, +Z is the south gate.
-- The server and the client generate the same collision volumes. Art never enters World.
local M=require(script.Parent.Mathx)
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local rgb,mat=Color3.fromRGB,Enum.Material
local pi,sin,cos=math.pi,math.sin,math.cos
local up=Vector3.yAxis
local plaster,cream,granite=rgb(248,221,179),rgb(255,239,201),rgb(103,125,149)
local paving,flag,edge=rgb(167,168,173),rgb(224,201,170),rgb(61,86,114)
local tile,glaze,timber,cedar=rgb(32,59,91),rgb(40,128,152),rgb(95,44,41),rgb(193,88,44)
local vermilion,brass,indigo,jade=rgb(222,60,37),rgb(247,173,57),rgb(62,71,160),rgb(14,150,129)
local grass,leaf=rgb(146,191,65),rgb(39,131,88)
local stone,wood,metal,smooth=mat.Limestone,mat.Wood,mat.Metal,mat.SmoothPlastic

return function(world,room,crates)
	local server=game:GetService("RunService"):IsServer()
	local origin=C(0,room.y,0)
	local area=room.model
	local function district(name)
		if server then return end
		area=Instance.new("Folder")
		area.Name=name
		area.Parent=room.model
	end
	local function solid(cf,size)
		return world:add(origin*cf,size)
	end
	local function part(cf,size,color,material,name,shadow,kind)
		if server then return end
		local p=Instance.new(kind or "Part")
		p.Name=name
		p.Anchored=true
		p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
		p.CastShadow=shadow==true
		p.Color,p.Material=color,material
		p.Size,p.CFrame=size*M.S,M.studs(origin*cf)
		p.Parent=area
		return p
	end
	local function body(cf,size,color,material,name)
		solid(cf,size)
		return part(cf,size,color,material,name,true)
	end
	local function beam(a,b,w,h,color,material,name,hit)
		local back=(a-b).Unit
		local right=up:Cross(back).Unit
		local line=CFrame.fromMatrix((a+b)*.5,right,back:Cross(right),back)
		local size=V(w,h,(b-a).Magnitude)
		if hit then solid(line,size) end
		return part(line,size,color,material,name,true)
	end
	local function column(cf,h,r,color)
		solid(cf*C(0,h/2,0),V(r,h,r))
		part(cf*C(0,(h+.5)/2,0),V(r,h-.5,r),color,wood,"Column",true)
		part(cf*C(0,.27,0),V(r+.15,.54,r+.15),edge,mat.Slate,"Shoe")
		part(cf*C(0,h-.3,0),V(r+.27,.31,r+.27),cedar,wood,"Corbel")
		part(cf*C(0,h-.52,0),V(r+.06,.13,r+.06),brass,metal,"Ferrule")
	end
	-- Warm lower wall, continuous quiet value behind player silhouettes.
	local function wall(cf,w,h,d)
		solid(cf*C(0,h/2,0),V(w,h,d))
		local tone=if cf.X< -20 then indigo elseif cf.Z< -18 then vermilion else jade
		part(cf*C(0,.24,0),V(w,.48,d),edge,mat.Concrete,"Base")
		if h<4 then
			for _,s in {-1,1} do
				part(cf*C(s*(w*.5-.155),h*.5,0),V(.32,h-.08,d+.055),tone,wood,"EndStile",true)
				part(cf*C(s*(w*.5-.155),h-.39,0),V(.34,.18,d+.075),brass,metal,"EndClip")
			end
			part(cf*C(0,h-.34,0),V(w-.62,.22,d+.026),tone,wood,"CapRail")
		end
		local finish=if h>=4 then stone elseif tone==indigo then mat.Slate elseif tone==vermilion then mat.Sandstone else mat.Concrete
		local face=if h>=4 then plaster elseif tone==indigo then rgb(164,179,198) elseif tone==vermilion then rgb(238,179,123) else rgb(167,213,193)
		part(cf*C(0,(h+.24)/2,0),V(w,h-.72,d),face,finish,"Plaster",true)
		part(cf*C(0,h-.12,0),V(w,.24,d+.09),tile,mat.Slate,"Crest")
	end
	local function eaves(cf,w,d,rise,tone)
		-- Pitched, climbable ceramic roof. Short ridge cover hides the bevel.
		local slope=math.atan2(rise,d*.5)
		local len=math.sqrt(rise^2+d*d*.25)
		for _,s in {-1,1} do
			local plane=cf*C(0,rise*.5,s*d*.25)*A(s*slope,0,0)
			body(plane,V(w+.026*s,.24,len),tone,mat.Slate,"TileRoof")
			part(plane*C(0,-.17,0),V(w-.18,.10,len-.19),cedar,wood,"Soffit")
			part(plane*C(0,-.088,s*(len*.5-.062)),V(w+.08,.43,.16),glaze,metal,"Eave")
			for _,k in {-1,1} do
				part(plane*C(k*(w*.5-.095),.128,0),V(.21,.11,len-.19),glaze,mat.Slate,"Verge")
			end
			if not server then
				local n=math.ceil(w/2.5)
				for i=1,n-1 do
					part(plane*C(w*(i/n-.5),.152,0),V(.085,.064,len-.30),tone:Lerp(glaze,.5),mat.Slate,"Seam")
				end
			end
		end
		part(cf*C(0,rise+.07,0),V(w+.32,.31,.52),glaze,mat.Slate,"Ridge",true)
		for _,s in {-1,1} do
			part(cf*C(s*(w*.5+.1),rise+.09,0),V(.14,.36,.55),brass,metal,"EndCap")
		end
	end
	local function portal(cf,width,height,tone)
		-- The entire lintel and both posts accept the hook.
		for _,s in {-1,1} do
			local leg=cf*C(width*s*.5,0,0)
			column(leg,height,.76,tone)
			part(leg*C(0,.66,0),V(.94,.24,.94),brass,metal,"Collar")
			part(leg*C(0,height-.32,0),V(1.48,.36,1.12),tone,wood,"Capital")
		end
		body(cf*C(0,height,0),V(width+3,.52,1.06),tone,wood,"Lintel")
		body(cf*C(0,height-1.6,0),V(width+2.35,.42,.49),tone,wood,"Tie")
		part(cf*C(0,height-.77,0),V(1.12,1.22,.65),brass,metal,"Plaque")
		part(cf*C(0,height-.77,0),V(.94,1.06,.7),tile,mat.Slate,"Seal")
		local points={-1.9,-1.23,-.76,0,.76,1.23,1.9}
		local function crest(u)
			return cf*V(u*(width+4)/3.8,height+.439+.34*(u/1.9)^4,0)
		end
		for i=1,#points-1 do
			local a,b=crest(points[i]),crest(points[i+1])
			beam(a,b,1.39+.015*math.abs(i-3.5),.38,tile,mat.Slate,"Kasagi",true)
			beam(a+up*.212,b+up*.212,1.45+.015*math.abs(i-3.5),.055,brass,metal,"Crown")
		end
	end

	-- A fan of trapezoids: full faces for wall rides, no protruding vertical seams.
	local function arc(x,z,r,axis,span,h,w,boundary)
		local n=math.ceil(r*span/(if boundary then 3.9 else 2.5))
		local da=span/n
		local t=math.tan(da*.5)
		for j=1,n do
			local base=C(x,0,z)*A(0,axis-span*.5+da*(j-.5),0)*C(0,0,r)
			solid(base*C(0,h/2,0),V((r+w*.5)*2*t,h,w))
			if boundary then solid(base*C(0,14,0),V((r+w*.5)*2*t,18,w)) end
			if server then continue end
			local function course(y,ht,depth,color,m,name)
				local half=(r-depth*.5)*t
				local wing=depth*t
				local at=base*C(0,y+ht*.5,0)
				part(at,V(2*half,ht,depth),color,m,name,true)
				for _,s in {-1,1} do
					part(at*C(s*(half+.5*wing),0,0)*A(0,0,-s*pi/2),V(ht,wing,depth),color,m,name,false,"WedgePart")
				end
			end
			if h>2 then
				course(0,.41,w,granite,mat.Concrete,"Toe")
				course(.41,h-1.10,w,plaster,stone,"GardenWall")
				course(h-.69,.5,w,boundary or (if h>5 then vermilion else jade),smooth,"GlazedTile")
			else
				course(0,h-.19,w,granite,stone,"GardenWall")
			end
			course(h-.19,.19,w+.11,if h>2 then glaze else cream,mat.Concrete,"Coping")
		end
	end
	local function grade(a,b,w,stairs)
		local u=(b-a).Unit
		local across=u:Cross(up).Unit
		local normal=across:Cross(u)
		local cf=CFrame.fromMatrix((a+b)*.5,across,normal,-u)
		local len=(a-b).Magnitude
		solid(cf*C(0,-.16,0),V(w,.32,len))
		-- Back the incline so neither players nor projectiles can enter the wedge.
		local segments=math.ceil((b.Y-a.Y)/.26)
		for i=1,segments-1 do
			local height=(b.Y-a.Y)*i/segments
			local half=(len*u:Dot(Vector3.new(u.X,0,u.Z).Unit))/segments*.5
			local p=a:Lerp(b,(i+.5)/segments)
			solid(CFrame.fromMatrix(V(p.X,a.Y+height*.5,p.Z),across,up,across:Cross(up)),V(w-.03,height,2*half))
		end
		if server then return end
		-- Continuous physics even on the short ceremonial steps.
		local run=V(b.X-a.X,0,b.Z-a.Z)
		local base=CFrame.fromMatrix(a,across,up,-run.Unit)
		if stairs then
			local step=run.Magnitude/stairs
			for i=1,stairs do
				local y=i*(b.Y-a.Y)/stairs
				part(base*C(0,(y+.01)/2,-(i-.5)*step),V(w-.012,y-.01,step),if i%2==0 then flag else flag:Lerp(cream,.09),mat.Concrete,"Tread",true)
			end
		else
			part(cf*C(0,-.088,0),V(w,.176,len),flag,mat.Concrete,"Slide",true)
			-- A solid triangular cheek beneath the slab, tall end at the landing.
			part(base*C(0,(b.Y-a.Y)/2-.16,-run.Magnitude*.5)*A(0,pi,0),V(w-.05,b.Y-a.Y,run.Magnitude),granite,stone,"Cheek",false,"WedgePart")
			for _,s in {-1,1} do
				part(cf*C(s*(w/2-.23),.007,0),V(.23,.014,len-.03),edge,mat.Slate,"Shoulder")
			end
		end
	end
	local function terrace(x,z,w,d,h)
		solid(C(x,h/2,z),V(w,h,d))
		part(C(x,(h-.16)/2,z),V(w,h-.16,d),granite,stone,"Podium",true)
		part(C(x,h-.08,z),V(w+.035,.16,d+.035),flag,mat.Concrete,"Apron")
	end
	local garden=if server then nil else require(script.Parent.GardenArt)
	-- A tree owns its entire well: drawing, foot inlay and physical rim share
	-- one centre. The cloister already has a raised deck so its inset is flush.
	local function tree(x,z,key,k,angle,d,h,paving,deck)
		local base=C(x,deck or 0,z)*A(0,angle,0)
		if h>0 then
			-- Ten crossed chords approximate a regular 20-sided ring to within
			-- 6 cm at the largest planter. No box corners outside the kerb.
			local half=pi/20
			local size=V(d*sin(half),h,d*cos(half))
			for j=0,9 do solid(base*C(0,h/2,0)*A(0,j*pi/10,0),size) end
		end
		local root=base*C(0,h+.03,0)
		local p=V(-.46,1.4,.09)*k
		local q=V(.23,2.77,.16)*k
		for _,link in {{Vector3.zero,p,.54},{p,q,.39}} do
			local a,b,r=link[1],link[2],link[3]*k
			local u=(b-a).Unit
			local right=u:Cross(Vector3.zAxis).Unit
			solid(root*CFrame.fromMatrix((a+b)/2,right,u:Cross(right),u),V(r,r,(b-a).Magnitude+.03))
		end
		if garden then
			garden.bed(part,base,d,paving,h,key)
			garden.tree(part,root,key,k)
		end
	end
	local function rock(cf,w,h,d)
		solid(cf*C(0,h*.5,0),V(w,h,d))
		part(cf*C(0,h*.39,0),V(w,h*.78,d),granite,mat.Rock,"Boulder",true)
		part(cf*C(-.03,h*.846,0)*A(.055,.105,.094),V(w*.84,h*.26,d*.86),edge:Lerp(flag,.43),mat.Rock,"Facet")
	end

	district("Paving")
	solid(C(0,-.6,0),V(132,1.2,118))
	part(C(0,-.64,0),V(132,1.08,118),granite,mat.Concrete,"Backing")
	-- Merge contiguous bays. Material texels retain their world-space scale.
	local sections={-66,-54,-42,-36,-24,-18,-12,0,12,24,36,48,60,66}
	local tracks={-60,-48,-36,-24,-18,-12,0,12,18,30,42,54,60}
	for i=2,#sections do
		for j=2,#tracks do
			local x,z=(sections[i]+sections[i-1])/2,(tracks[j]+tracks[j-1])/2
			local dx,dz=sections[i]-sections[i-1],tracks[j]-tracks[j-1]
			local lane=(math.abs(x)<12 or math.abs(z)<12)
			local meadow=(x>12 and x<36 and math.abs(z)<18)
				or (x< -18 and math.abs(z)<18 and x> -36)
				or (x> -36 and x< -18 and z>18 and z<30)
				or (x>18 and x<36 and z>18 and z<30)
				or (x< -36 and x> -54 and z< -18 and z> -36)
			local tint=if meadow then grass elseif lane then flag elseif x< -36 then rgb(135,148,174)
				elseif z< -24 then rgb(222,161,122) elseif x>36 then rgb(133,181,173) else paving
			local style=if meadow then mat.Grass elseif lane then stone else mat.Concrete
			part(C(x,-.06,z),V(dx-.018,.12,dz-.018),tint:Lerp(cream,((3*i+j)%4)*.03),style,"Paving")
		end
	end
	solid(C(0,23,0),V(134,1,122))
	for _,s in {-1,1} do
		-- Hard bounds above the tiled parapet stop grapple escapes.
		solid(C(65.5*s,14,0),V(1,18,118))
		solid(C(0,14,58.5*s),V(130,18,1))
		-- Tangent quarter turns replace the straight diagonal corner walls.
		-- Keep the long wallride faces continuous and the outside guard closed.
		wall(C(65.5*s,0,0)*A(0,pi/2,0),85,5,1)
		wall(C(0,0,58.5*s),99,5,1)
		for _,t in {-1,1} do
			local axis=math.atan2(s,t)
			arc(49.5*s,42.5*t,16,axis,pi/2,5.4,1,if s==1 then jade else indigo)
		end
	end

	district("Crescent")
	tree(-6,1,"Court",1.82,.21,8.9,.60,12.9)
	rock(C(-8.66,.61,-.4)*A(0,.15,0),1.35,1.12,1.73)
	arc(-9,0,18,pi/2,1.86,6.1,1.06)
	arc(-6,1,10.8,.33,1.42,1.14,.86)
	arc(-6,1,10.8,-1.69,1.09,1.35,.86)
	arc(-6,1,10.8,-2.8,.59,1.16,.86)
	-- Paired mirrored-curvature bends, separated by an eight metre transfer lane.
	district("Serpentine")
	for _,x in {-34,-25} do
		local a=.55
		local r=18
		arc(x-r*cos(a),-r*sin(a),r,pi/2,2*a,4.7,.86)
		arc(x+r*cos(a),r*sin(a),r,-pi/2,2*a,4.7,.86)
	end
	-- Sweep off the bridge towards the eastern torii. Keep the two faces
	-- unobstructed for a wall ride, with a continuous ceramic coping.
	local bend=pi/2+.24
	arc(40-15*sin(bend),-2-15*cos(bend),15,bend,1.04,4.2,.88)
	portal(C(51,0,-4),10,7.35,vermilion)
	portal(C(-31,0,43)*A(0,-.21,0),12,8.25,vermilion)
	portal(C(-3,0,-43),11,7.8,vermilion)
	-- Reusable timber bays. The central door and both end doors stay open.
	local function lantern(cf,tone)
		part(cf*C(0,.52,0),V(.07,.54,.07),timber,wood,"Hook")
		part(cf,V(.51,.68,.51),tone,smooth,"Paper")
		for _,s in {-1,1} do
			part(cf*C(0,s*.369,0),V(.43,.08,.43),tile,metal,"Finial")
		end
	end
	local function light(cf,w,drop)
		if server then return end
		for _,s in {-1,1} do
			part(cf*C(.41*w*s,drop*.5,0),V(.062,drop,.062),tile,metal,"Rod")
		end
		local lamp=part(cf,V(w,.072,.46),cream,smooth,"Skylight")
		local l=Instance.new("PointLight")
		l.Color,l.Range,l.Brightness,l.Shadows=rgb(255,235,203),24,.68,false
		l.Parent=lamp
	end
	local floors={}
	local function boards(cf,w,d,name)
		table.insert(floors,{cf,w*.5,d*.5})
		part(cf*C(0,.012,0),V(w,.024,d),rgb(189,124,78),mat.WoodPlanks,name)
	end
	local function shop(cf,w,d,tone)
		local h=4.2
		boards(cf,w-.92,d-.92,"Floorboards")
		for _,s in {-1,1} do
			part(cf*C(0,.018,s*(d-.49)*.5),V(4,.036,.68),edge,mat.Slate,"Threshold")
			part(cf*C(s*(w-.49)*.5,.018,0),V(.68,.036,4),edge,mat.Slate,"Threshold")
		end
		local function face(at,width,windows)
			local side=(width-4)*.5
			for _,s in {-1,1} do
				local wing=at*C(s*(2+side/2),0,0)
				if windows then
					local ww=side*.51
					local border=(side-ww)/2
					body(wing*C(0,.58,0),V(side,1.16,.52),plaster,stone,"Sill")
					body(wing*C(0,3.54,0),V(side,1.32,.52),tone,wood,"Frieze")
					part(wing*C(0,2.95,0),V(side,.12,.6),brass,metal,"Transom")
					part(wing*C(0,1.115,0),V(side,.15,.65),tone,wood,"WindowApron")
					for _,j in {-1,1} do
						body(wing*C((ww+border)*.5*j,2.02,0),V(border,1.72,.52),plaster,stone,"Jamb")
					end
					part(wing*C(0,1.16,0),V(ww+.28,.08,.68),cedar,wood,"Sash")
					part(wing*C(0,2.85,0),V(ww+.28,.12,.68),timber,wood,"Sash")
					part(wing*C(0,.26,0),V(side-.04,.48,.56),granite,mat.Concrete,"Base")
				else
					wall(wing,side,h,.52)
				end
				part(at*C(s*2.08,1.655,0),V(.23,3.26,.6),timber,wood,"Frame")
			end
			body(at*C(0,3.73,0),V(4,.94,.52),timber,wood,"DoorBeam")
			part(at*C(0,3.79,0),V(4.73,.63,.622),tone,wood,"Lintel")
			if windows then
				for j=-1,1 do
					part(at*C(j*1.03,3.48,.38),V(.992,.73,.16),tone,mat.Fabric,"Noren")
				end
				part(at*C(-2.66,4.1,.52),V(.16,.16,1.04),timber,wood,"LanternArm")
				lantern(at*C(-2.66,3.34,.73),brass)
			end
		end
		for _,s in {-1,1} do
			face(cf*C(0,0,s*(d-.52)/2)*A(0,if s==1 then 0 else pi,0),w,true)
			face(cf*C(s*(w-.52)/2,0,0)*A(0,s*pi/2,0),d-1.04,false)
			for _,j in {-1,1} do
				part(cf*C(s*(w/2-.17),2.14,j*(d/2-.17)),V(.44,4.24,.44),timber,wood,"Corner")
				local f=cf*C(s*(w/2-.19),4.21+.91,j*(d+1.7)*.25)*A(0,if j==1 then pi else 0,0)
				part(f,V(.34,1.82,(d+1.7)*.5),tone,wood,"Gable",true,"WedgePart")
				solid(cf*C(s*(w/2-.19),4.56,j*d*.134),V(.34,.72,d*.268))
			end
			part(cf*C(0,4.19,s*(d/2-.1)),V(w+.36,.26,.51),cedar,wood,"SillBeam")
		end
		eaves(cf*C(0,4.21,0),w+1.62,d+1.7,1.82,tile)
		light(cf*C(0,4.63,0),3.12,1.41)
		-- Split sight lines across the room, leave two metres past each counter.
		for _,s in {-1,1} do
			local counter=cf*C(s*w*.241,0,s*1.59)
			body(counter*C(0,.59,0),V(3.1,1.18,1.12),cedar,wood,"Counter")
			part(counter*C(0,1.19,0),V(3.19,.1,1.21),tone,wood,"Worktop")
		end
	end
	local function gallery(cf,w,bays,tone)
		for j=0,bays do
			local x=w*(j/bays-.5)
			column(cf*C(x,0,1.94),3.83,.43,timber)
			column(cf*C(x,0,-1.94),3.83,.43,timber)
			if j<bays and j%2==0 then lantern(cf*C(x+.71,3.05,1.94),tone) end
		end
		for _,s in {-1,1} do
			part(cf*C(0,3.75,1.94*s),V(w+.68,.35,.46),tone,wood,"Rail")
		end
		eaves(cf*C(0,3.87,0),w+1.6,5.62,1.18,tile)
	end
	district("West inn")
	shop(C(-51,0,-9),19,11,indigo)
	shop(C(-49,0,19),21,11,indigo)
	gallery(C(-59,0,5)*A(0,pi/2,0),12.2,2,indigo)
	wall(C(-50,0,4.5)*A(0,.4,0),6.6,2.48,.63)
	-- Roofed bell frame, set high enough to swing past the edge of the inn.
	do
		local cf=C(-43,0,-.37)
		for _,s in {-1,1} do column(cf*C(2.05*s,0,0),8.65,.53,timber) end
		body(cf*C(0,8.48,0),V(5.3,.51,.69),cedar,wood,"BellBeam")
		eaves(cf*C(0,8.72,0),6,4.29,1.26,tile)
		solid(cf*C(0,6.74,0),V(1.86,3.04,1.86))
		if not server then
			for _,b in {{8.03,.62,.48},{7.59,1.36,.41},{6.51,1.72,1.76},{5.67,1.86,.13},{5.41,2.07,.42}} do
				local p=part(cf*C(0,b[1],0)*A(0,0,pi/2),V(b[3],b[2],b[2]),if b[2]>1.8 then brass else rgb(124,109,67),metal,"Bell",true)
				p.Shape=Enum.PartType.Cylinder
			end
		end
	end
	district("East pottery")
	shop(C(26,0,42),23,10.6,jade)
	shop(C(51,0,28)*A(0,pi/2,0),23,10.6,jade)
	gallery(C(42,0,43.6),5.6,1,jade)
	wall(C(37,0,31)*A(0,-.52,0),6.1,2.85,.74)
	tree(30,26,"Wide",1.24,-.26,6.1,.86,9.3)
	gallery(C(49,0,10),10,2,jade)

	district("North cloister")
	shop(C(-38,0,-46),21,10.6,vermilion)
	gallery(C(-13,0,-54),22,4,vermilion)
	gallery(C(6,0,-53)*A(0,-.14,0),13,2,vermilion)
	gallery(C(-59,0,-32)*A(0,pi/2,0),16,3,indigo)
	terrace(-19,-32,23,10,1.08)
	grade(V(-19,0,-23),V(-19,1.08,-27),9,6)
	grade(V(-4,0,-32),V(-7.5,1.08,-32),6)
	grade(V(-36,0,-32),V(-30.5,1.08,-32),5)
	tree(-19,-32,"Leaning",1.41,.7,3.8,0,4.24,1.08)
	rock(C(-22,1.08,-31)*A(0,-.48,0),2.66,1.35,1.97)
	arc(-6.8,-34,10,.08,.97,2.54,.8)
	gallery(C(6,0,-28)*A(0,.59,0),14,3,vermilion)
	district("Lotus hall")
	terrace(34,-37,36,23,1.44)
	grade(V(34,0,-20.4),V(34,1.44,-25.5),13,8)
	grade(V(9,0,-38),V(16,1.44,-38),7)
	grade(V(61,0,-34),V(52,1.44,-34),8)
	grade(V(32,0,-55),V(32,1.44,-48.5),9)
	local hall=C(34,1.44,-38)
	boards(hall,30,14,"SanctuaryFloor")
	for _,s in {-1,1} do
		part(hall*C(0,.016,s*7.08),V(30.42,.032,.17),cedar,wood,"Threshold")
		part(hall*C(s*15.1,.016,0),V(.2,.032,14),cedar,wood,"Threshold")
	end
	-- Keep the entire threshold open in front of the main stairs.
	for _,x in {-14.64,-8.7,-3.62,3.62,8.7,14.64} do
		for _,s in {-1,1} do
			local leg=hall*C(x,0,6.65*s)
			column(leg,5.4,.74,vermilion)
			part(leg*C(0,4.87,0),V(1.47,.31,.94),cedar,wood,"Bracket")
			part(leg*C(0,4.69,0),V(.9,.1,.84),brass,metal,"Leaf")
			if math.abs(x)>4 then lantern(leg*C(-math.sign(x),4.48,0),brass) end
		end
	end
	for _,s in {-1,1} do
		column(hall*C(s*14.64,0,0),5.4,.74,vermilion)
		part(hall*C(0,5.25,s*6.65),V(31.3,.57,.84),timber,wood,"Girt")
		part(hall*C(s*14.64,5.22,0),V(.66,.38,12.4),timber,wood,"Beam")
		local screen=hall*C(8.95*s,0,0)
		wall(screen,5.7,5.33,.75)
		for _,j in {-1,1} do
			part(screen*C(2.66*j,2.7,0),V(.41,5.38,.83),vermilion,wood,"Mullion")
			part(screen*C(0,3.8,.4*j),V(4.95,1.33,.072),jade,wood,"Carving")
		end
		light(hall*C(s*4.9,5.6,0),4,.89)
	end
	-- An open central nave with a stepped clerestory supporting the second roof.
	eaves(hall*C(0,5.51,0),34,17.2,2.18,tile)
	body(hall*C(0,7.93,0),V(24.4,2.98,9.3),timber,wood,"Attic")
	part(hall*C(0,9.19,0),V(25.24,.33,9.62),vermilion,wood,"Lintel")
	for _,s in {-1,1} do
		for i=-4,4 do
			part(hall*C(i*2.83,8.97,s*4.9),V(.48,.33,1.05),cedar,wood,"Bracket")
		end
	end
	for _,s in {-1,1} do
		for i=-3,3 do
			part(hall*C(i*3.4,7.86,s*4.68),V(3.12,1.15,.095),cream,smooth,"PaperScreen")
			part(hall*C(i*3.4,7.86,s*4.74),V(.088,1.16,.071),cedar,wood,"Lattice")
		end
	end
	eaves(hall*C(0,8.94,0),28,12,2.77,glaze)
	for _,s in {-1,1} do
		-- End trusses, ridge finials and upward swept corner rafters.
		for _,roof in {{5.51,34,17.2,2.18},{8.94,28,12,2.77}} do
			local root=hall*C(s*(roof[2]/2-.87),roof[1],0)
			part(root*C(0,roof[4]+.17,0),V(.38,.57,.67),brass,metal,"Finial")
			part(root*C(0,.17,0),V(.38,.38,roof[3]-.4),timber,wood,"Truss")
			part(root*C(0,roof[4]*.5,0),V(.35,roof[4],.4),vermilion,wood,"KingPost")
			for _,k in {-1,1} do
				local corner=k*roof[3]*.5
				beam(root*V(0,.04,corner),root*V(2.42*s,.72,corner),.37,.35,tile,mat.Slate,"Rafter",false)
				beam(root*V(0,.28,corner*.44),root*V(0,roof[4]-.11,0),.21,.23,cedar,wood,"Brace",false)
			end
		end
	end
	wall(C(56,0,-15)*A(0,.27,0),10,2.97,.91)
	tree(58,-45,"Maple",1.33,.43,4.8,.74,6.34)

	district("South slopes")
	terrace(-49,32,20,5,2.25)
	grade(V(-50,0,50),V(-50,2.25,34.5),9)
	-- Leave an open turn across the mouth of the arcade.
	grade(V(-30,0,32),V(-39,2.25,32),4.8)
	grade(V(-49,0,26),V(-49,2.25,29.5),5.2,10)
	terrace(-10,36,16,7,1.35)
	grade(V(-10,0,48),V(-10,1.35,39.5),7.6)
	grade(V(-10,0,27.5),V(-10,1.35,32.5),8,7)
	wall(C(-14,1.35,36)*A(0,pi/2,0),5.2,3.7,.8)
	wall(C(-11.6,1.35,38.2),4,3.7,.8)
	terrace(15,21,11,7,1.65)
	grade(V(-1,0,21),V(9.5,1.65,21),6.5)
	grade(V(15,0,14.4),V(15,1.65,17.5),7,8)
	grade(V(25.1,0,21),V(20.5,1.65,21),5)
	terrace(60,15,7,9,2.12)
	grade(V(60,0,35),V(60,2.12,19.5),6.8)
	grade(V(60,0,-3.5),V(60,2.12,10.5),6.8)
	-- A covered transfer between the S-bend and the long southern slide.
	-- The barrel vault can be traversed across its crown or hooked from
	-- either mouth. Only the four piers and structural roof block movement.
	district("Copper arcade")
	do
		local at=C(-25,0,24.7)
		local radius,half,depth=9.6,.76,8.2
		local center=4.58-radius*cos(half)
		local steps=10
		local slice=half*2/steps
		local copper=rgb(201,82,42)
		local enamel=rgb(30,99,116)
		local rise=radius*sin(half)-.23
		-- Entry mat follows the vault axis, with bronze drainage channels
		-- at its spring lines. The surface remains level for slides.
		part(at*C(0,.009,0),V(10.98,.023,depth+.46),rgb(195,168,132),stone,"Apron")
		for _,s in {-1,1} do
			part(at*C(s*5.61,.011,0),V(.23,.026,depth+.46),edge,mat.DiamondPlate,"Gutter")
		end
		for _,s in {-1,1} do
			local side=at*C(s*rise,0,0)
			for _,t in {-1,1} do
				local leg=side*C(0,0,t*3.27)
				column(leg,4.55,.76,copper)
				part(leg*C(0,.61,0),V(.83,.17,.83),brass,metal,"Ferrule")
				part(leg*C(0,4.14,0),V(.97,.54,1.44),tile,metal,"Bracket")
				beam(leg*V(0,3.54,0),leg*V(-s*1.74,5.79,0),.32,.32,timber,wood,"Knee",false)
			end
			body(side*C(0,4.38,0),V(.85,.46,depth+.2),timber,wood,"Girder")
			part(side*C(s*.435,4.41,0),V(.057,.24,depth+.15),brass,metal,"Lip")
		end
		for j=1,steps do
			local angle=-half+slice*(j-.5)
			local plane=at*C(0,center,0)*A(0,0,angle)*C(0,radius,0)
			local function width(y) return (radius+y)*2*math.tan(slice*.5) end
			body(plane,V(width(.16),.32,depth),if j==5 or j==6 then glaze else enamel,metal,"Vault")
			local clerestory=j==5 or j==6
			part(plane*C(0,-.202,0),V(width(-.16),.096,depth-.34),
				if clerestory then cream else cedar,if clerestory then smooth else mat.WoodPlanks,
				if clerestory then "RicePaper" else "VaultLining")
			for _,t in {-1,1} do
				part(plane*C(0,-.303,t*3.27),V(width(-.22),.19,.28),tile,metal,"ArchRib")
			end
			for _,t in {-1,1} do
				local band=plane*C(0,0,t*depth*.5)
				part(band,V(width(.22),.46,.38),copper,metal,"Arch")
				part(band*C(0,.018,t*.199),V(width(.064),.109,.054),brass,metal,"ArchInlay")
			end
			if j<steps then
				local seam=at*C(0,center,0)*A(0,0,angle+slice*.5)*C(0,radius+.192,0)
				part(seam,V(.11,.085,depth-.39),tile,metal,"StandingSeam")
			end
		end
	end

	district("Stone brook")
	-- A shallow ornamental stream, flush with the paving. No trench or trapped low lane.
	local water=rgb(30,178,198)
	for _,s in {-1,1} do
		local basin=C(26,0,s*7)
		part(basin*C(0,.026,0),V(6,.052,14),water,smooth,"Brook")
		for _,side in {-1,1} do
			part(basin*C(side*2.7,.04,0),V(.58,.04,13.96),rgb(95,222,210),smooth,"Shallows")
		end
		for _,k in {-1,1} do
			local bank=basin*C(3.2*k,0,0)
			part(bank*C(0,.064,0),V(.42,.128,13.95),granite,mat.Slate,"Bank")
			if k==s then rock(bank*C(0,0,2.4*s)*A(0,.4,0),2.1,1.34,2.4) end
		end
		if s==1 then
			rock(basin*C(0,0,6)*A(0,-.4,0),4.4,1.77,2.86)
		else
			-- A mill in the old rock footprint. Fixed stone cheeks support
			-- the axle; the moving blades stay within the casing.
			local mill=C(26,0,-12.63)
			body(mill*C(0,2.05,-.65),V(4.58,4.1,.42),edge,mat.Slate,"Sluice")
			for _,side in {-1,1} do
				local pier=mill*C(2.42*side,0,0)
				body(pier*C(0,2.13,0),V(.57,4.26,1.64),granite,stone,"Pier")
				part(pier*C(0,4.26,0),V(.73,.18,1.83),cream,stone,"Cap")
				part(pier*C(0,1.85,.85),V(.39,3.66,.102),water,mat.Glacier,"Spillway")
				part(pier*C(0,3.79,.79),V(.51,.21,.56),tile,metal,"Spout")
				part(pier*C(0,.094,1.01),V(.47,.129,.45),rgb(155,226,217),smooth,"Foam")
			end
			body(mill*C(0,.37,.72),V(4.35,.74,.39),tile,mat.Slate,"SluiceSill")
			part(mill*C(0,.75,.73),V(4.39,.109,.46),cedar,wood,"CillCap")
			body(mill*C(0,4.16,0),V(4.36,.27,1.31),timber,wood,"AxleFrame")
			if not server then
				local hub=mill*C(0,2.04,.01)
				local function axle(z,d,length,tone)
					local p=part(hub*C(0,0,z)*A(0,pi/2,0),V(length,d,d),tone,metal,"Boss")
					p.Shape=Enum.PartType.Cylinder
				end
				axle(.10,.79,1.31,vermilion)
				axle(.77,.49,.15,brass)
				local pieces,poses,targets={},{},{}
				local function paddle(cf,size,tone,material)
					local p=part(hub*cf,size,tone,material,"Waterwheel")
					table.insert(pieces,p)
					table.insert(poses,M.studs(cf))
				end
				for j=0,11 do
					local rot=A(0,0,j*pi/6)
					if j%2==0 then
						paddle(rot*C(0,.93,.21),V(.137,1.74,.19),cedar,wood)
					end
					paddle(rot*C(0,1.68,.37),V(.93,.18,.21),vermilion,wood)
					paddle(rot*C(0,1.78,0)*A(0,0,.24),V(.21,.435,.74),brass,metal)
				end
				local pivot=M.studs(origin*hub)
				local clock,elapsed=0,0
				room.mill=function(dt,eye)
					if (eye-pivot.Position).Magnitude>82*M.S then return end
					elapsed+=dt
					if elapsed<1/30 then return end
					clock=(clock+.38*elapsed)%(pi*2)
					elapsed=0
					local turn=pivot*A(0,0,clock)
					for i,localPose in poses do targets[i]=turn*localPose end
					workspace:BulkMoveTo(pieces,targets,Enum.BulkMoveMode.FireCFrameChanged)
				end
			end
		end
		if not server then
			for i=1,5 do
				local ripple=basin*C(-s*1.35+.37*math.sin(i*3),.059,i-2.8)
				part(ripple,V(.7+.24*(i%3),.018,.111),water:Lerp(cream,.35),smooth,"Ripple")
			end
		end
		part(basin*C(0,.104,7*s),V(6.84,.18,.4),granite,mat.Slate,"Weir")
		arc(26,7*s,10,if s==1 then .13 else pi+.13,1.93,1.12,.62)
	end
	terrace(26,0,7,6.6,.72)
	for _,s in {-1,1} do
		grade(V(26+7.5*s,0,0),V(26+3.5*s,.72,0),5.6)
		for _,k in {-1,1} do
			column(C(26+k*3.24,.72,s*3.07),1.25,.31,vermilion)
			local post=C(26+k*7.08,0,s*3.07)
			body(post*C(0,.49,0),V(.29,.98,.29),vermilion,wood,"Newel")
			part(post*C(0,1,0),V(.37,.13,.37),brass,metal,"Cap")
			local pos=C(26+k*5.31,.94,s*3.07)*A(0,0,-k*.18)
			body(pos,V(3.82,.18,.2),vermilion,wood,"Handrail")
		end
		body(C(26,1.69,3.07*s),V(6.18,.19,.25),vermilion,wood,"Handrail")
		body(C(26,1.21,3.07*s),V(.19,.98,.19),vermilion,wood,"Baluster")
		part(C(26,1.28,3.07*s),V(6.18,.13,.18),cedar,wood,"Rail")
	end
	-- Flush cedar crossing laid over the central stone span.
	part(C(26,.733,0),V(6.98,.026,5.94),rgb(192,139,92),mat.WoodPlanks,"BridgeDeck")
	-- Lower cover linking open gardens, distinct from the uninterrupted run walls.
	wall(C(15,0,-12)*A(0,-.37,0),8,2.45,.8)
	tree(-48,-21,"Young",1.17,.14,4.6,.87,7.3)
	arc(5,41.65,8.6,.23,.95,2.41,.7)

	district("Shelters")
	-- Offset baffles break peripheral sight lines, without closing the outer loop.
	for _,p in {
		{-51,-39,6.6,.59},{-36,-21,6.3,-.48},{-2,-52,5.2,pi/2},
		{14,-47,7.3,1.08},{50,-51,6.1,-.28},{58,-26,5,.43},
		{42,6,6.4,-.54},{41,19,7.7,1.02},{56,39,6.8,-.4},
		{31,51,5,pi/2},{-33,51,5.8,-.54},{-58,23.3,4.6,pi/2},
		{-54,-1,5.5,.36},{-21,-44,5,pi/2},{-56,-34,5.4,1.49},{-17,-14,5.6,1.06},
		{18,-6,5.3,-1.1},{-5,49,6.15,1.62},{-21,41,5.8,-.25},{-57,37,3.8,pi/2},
	} do
		wall(C(p[1],0,p[2])*A(0,p[4],0),p[3],2.65,.69)
	end
	-- Keep the presentation stage on level paving, away from the ramp.
	room.stage=V(0,room.y,29)
	room.lobby=room.stage+up*.96
	for _,p in {
		{-52,-46},{-41,-55},{-24,-47},{-4,-53},{10,-55},{23,-50},{49,-53},{62,-44},
		{60,-25},{59,-11},{58,15,2.12},{50,30},{48,43},{37,52},{23,51},{5,53},
		{-17,50},{-35,52},{-59,37},{-57,20},{-61,3},{-60,-18},{-61,-36},{-35,8},
		{-33,-12},{-15,-30,1.08},{7,-28},{44,-24},{38,21},{8,39},{-20,30},{-47,-11}
	} do
		table.insert(room.spawns,V(p[1],room.y+(p[3] or 0)+1.05,p[2]))
	end
	district("Caches")
	-- Pickup colours stay independent of the surrounding architecture.
	local saffron,rouge,carbon,ivory=rgb(255,168,32),rgb(235,77,24),rgb(38,35,48),rgb(255,226,144)
	local function stampChest(cf,base)
		-- Opposing faces share the same inlaid parts. All relief fits within
		-- 0.72 m of centre, including the enamel skull's recessed eye marks.
		local function trim(at,sz,tone,material,name)
			part(cf*at,sz,tone,material,name).Parent=base
		end
		trim(C(0,.01,0),V(1.345,.635,1.345),carbon,smooth,"Lacquer")
		for _,s in {-1,1} do
			trim(C(0,s*.533,0),V(1.386,.163,1.386),saffron,smooth,"Bumper")
			trim(C(0,s*.418,0),V(1.359,.047,1.359),ivory,mat.Neon,"LightSeam")
		end
		for _,turn in {0,pi/2} do
			local face=A(0,turn,0)
			trim(face*C(0,.073,0),V(.444,.318,1.39),ivory,mat.Neon,"Skull")
			trim(face*C(0,-.139,0),V(.253,.119,1.384),ivory,mat.Neon,"Jaw")
			for _,s in {-1,1} do
				trim(face*C(s*.103,.035,0)*A(0,0,s*.19),V(.116,.115,1.405),carbon,smooth,"Socket")
			end
		end
		trim(C(0,.662,0),V(1.35,.072,1.35),carbon,smooth,"Lid")
		trim(C(0,.703,0)*A(0,pi/4,0),V(.741,.031,.741),saffron,smooth,"Latch")
		trim(C(0,.721,0)*A(0,pi/4,0),V(.435,.023,.435),ivory,mat.Neon,"Seal")
	end
	if crates then
		for _,p in {
			{-36,-43},{-12,-32,1.08},{-46,-26},{-54,-12.5},{-50,10},{-46,22.5},
			{-56,32,2.25},{-35,40},{-20,46},{-5,36,1.35},{13,50},{29,39},
			{40,36},{54.5,23.3},{46.5,6.1},{60,-18},{45,-29.4,1.44},{26,-42,1.44},
			{9,-46},{-9,-41},{-39,-1},{-19,-7},{-14,6},{-3,-14},
			{8,12},{16,5},{34,-6},{34.5,16.9},{17,-19},{-27,19},
		} do
			local center=V(p[1],(p[3] or 0)+.66,p[2])
			local cf=C(center)
			local size=V(1.32,1.32,1.32)
			local box=solid(cf,size)
			-- The base collider meets the structural floor. Trim only the
			-- underside of the timber shell where there is a finished deck.
			local inset=0
			for _,floor in floors do
				local q=floor[1]:PointToObjectSpace(center)
				if math.abs(q.X)<floor[2] and math.abs(q.Z)<floor[3] then
					inset=.024
					break
				end
			end
			local base=part(cf*C(0,inset/2,0),size-up*inset,rouge,wood,"BloomCrate",true)
			local id=#crates+1
			box.crate=id
			crates[id]={at=origin*center,box=box,reach=size.Magnitude/2+.3,part=base}
			if not server then stampChest(cf,base) end
		end
	end
	if server then return end

	district("Eaves and garden")
	-- An inset crest above each door. Visually identify the two market lanes
	-- by their fabric colour and silhouette, keeping walls clear below 3 m.
	local function blossom(cf,r,tone)
		for j=0,4 do
			local at=cf*A(0,0,j*pi*.4)*C(0,.52*r,0)
			part(at*A(0,0,pi/4),V(.54*r,.54*r,.11),tone,smooth,"Petal")
		end
	end
	for _,facade in {
		C(-51,0,-9),C(-49,0,19),C(-38,0,-46),
		C(26,0,42),C(51,0,28)*A(0,pi/2,0)
	} do
		local dist=if facade.Z==-46 or facade.X>0 then 5.49 else 5.69
		for _,s in {-1,1} do
			blossom(facade*C(0,3.54,dist*s),.33,cream)
		end
	end
	for _,s in {-1,1} do
		local banner=hall*C(0,4.35,s*6.86)
		part(banner,V(6.56,1.52,.19),jade,mat.Fabric,"Silk")
		part(banner*C(0,-.61,0),V(6.52,.096,.21),brass,smooth,"Border")
		blossom(banner*C(0,.076,s*.115),.69,cream)
		for _,j in {-1,1} do
			part(banner*C(j*1.95,.04,0),V(1.8,.084,.23),brass,smooth,"Ornament")
		end
	end
	-- Water plants.
	local function disk(x,z,y,d,tone,material,name)
		local p=part(C(x,(y-.03)*.5,z)*A(0,0,pi/2),V(y+.03,d,d),tone,material,name)
		p.Shape=Enum.PartType.Cylinder
	end
	-- Water lilies sit directly on the surface.
	local function petal(cf,w,h,d,tone)
		local p=part(cf*C(0,h*.31,0),V(w,h,d),tone,smooth,"WaterLily")
		local mesh=Instance.new("SpecialMesh")
		mesh.MeshType=Enum.MeshType.Sphere
		mesh.Parent=p
	end
	-- Reed pools and stepping stones alongside the arched bridge.
	for _,s in {-1,1} do
		for i=0,3 do
			local x,z=26+s*(.69+.87*cos(i*2.7)),s*(5.2+1.53*i)
			disk(x,z,.08,1.05-.12*(i%3),leaf:Lerp(grass,.32+.1*i),smooth,"LotusPad")
			if i%2==0 then
				for j=0,4 do
					petal(C(x,.074,z)*A(0,j*1.257,0)*C(0,.02,.128),.18,.21,.3,rgb(255,155,183))
				end
				petal(C(x,.18,z),.19,.16,.19,brass)
			end
			local stoneAt=C(21.54,.02,s*(5.3+i*2.12))*A(0,s*.14*sin(i*3.4),0)
			part(stoneAt,V(1.63,.092,1.94),flag,stone,"SteppingStone")
		end
	end
	-- Broad painted lintel bays punctuate the high perimeter. Flush reveals,
	-- no poles on the playable side and no writing on the walls.
	for _,s in {-1,1} do
		for _,lane in {
			{C(0,0,s*58.5)*A(0,if s==1 then 0 else pi,0),99,if s==1 then jade else vermilion},
			{C(s*65.5,0,0)*A(0,s*pi/2,0),85,if s==1 then jade else indigo},
		} do
			local base,w,tone=table.unpack(lane)
			part(base*C(0,4.35,-.502),V(w,.8,.046),tone,wood,"GlazeBand")
			part(base*C(0,3.91,-.512),V(w,.094,.061),brass,metal,"Cornice")
			for i=-3,3 do
				local bay=base*C(i*w/7,0,0)
				local ht=1.1+.36*math.cos(1.53*i+s)
				if (i+s)%3~=0 then
					part(bay*C(0,5+ht*.5,.34),V(w/7-.08,ht,.73),tone,wood,"Parapet")
					part(bay*C(0,5+ht,.32),V(w/7,.19,1.06),tile,mat.Slate,"Eave")
					part(bay*C(0,5+ht*.46,-.04),V(w/7-1.1,ht*.55,.065),glaze,smooth,"Inset")
				end
				for _,side in {-1,1} do
					part(bay*C(side*(w/14-.12),2.52,-.5),V(.204,4.97,.112),tile,metal,"Reveal")
				end
			end
		end
	end
	district("Foothills")
	-- An enclosed alpine lake ties the far shore and the arena foundation
	-- together. All landscape silhouettes grow out of the shore or cliff.
	part(C(0,-5,0),V(380,2,380),rgb(43,142,163),smooth,"Lake")
	part(C(0,-2.61,0),V(132,3.09,118),edge,mat.Rock,"Foundation")
	for i=0,17 do
		local frame=A(0,2*pi*i/18,0)
		local far=frame*C(0,0,144+11*cos(i*3.6))*A(0,.27*sin(i*1.7),0)
		local h=31+13*cos(i*.84)+8*sin(i*3)
		local blue=rgb(89,127,164):Lerp(rgb(182,185,216),.32+.25*cos(i*1.8))
		for _,s in {-1,1} do
			local depth=36+s*12*sin(i)
			local side=far*C(depth*s*.5,h/2-5,0)*A(0,-s*pi/2,0)
			part(side,V(34,h+10,depth),blue,mat.Rock,"Ridge",false,"WedgePart")
			if h>37 then
				local cap=far*C(depth*s*.132,h-.132*(h+10),0)*A(0,-s*pi/2,0)
				part(cap,V(34.15,(h+10)*.28,depth*.264),rgb(230,239,250),smooth,"Snow",false,"WedgePart")
			end
		end
		local at=frame*C(0,0,99+sin(i*2.3)*3)
		local height=6+3*cos(i*1.63)
		for k=-1,1 do
			local shelf=at*C(k*11,0,cos(i+k*1.5)*3)*A(0,.23*sin(k+i),0)
			local top=height+2.7*sin(i*2.35+k)
			part(shelf*C(0,top*.5-3,0),V(13,top+6,19),rgb(87,120,134),mat.Rock,"Cliffs")
			part(shelf*C(0,top+.2,0),V(13.13,.42,19.1),leaf,mat.Grass,"Shore")
			local base=shelf*C(0,top+.4,-2)
			if k==0 and i==12 then
				-- Landmark on the western shore: a three-storey watch temple.
				part(base*C(0,10,0),V(8,20,8),vermilion,wood,"Tower")
				for level=0,2 do
					local width=16-2*level
					local tier=base*C(0,7+level*6,0)
					part(tier*C(0,-1.67,0),V(8.15,1.63,8.15),cream,smooth,"Clerestory")
					part(tier*C(0,-.49,0),V(width,.63,width),tile,mat.Slate,"Skirt")
					for _,j in {-1,1} do
						part(tier*C(0,.87,j*width*.25)*A(0,if j==1 then pi else 0,0),V(width,2.18,width*.5),glaze,mat.Slate,"Pagoda",false,"WedgePart")
					end
				end
				part(base*C(0,23,0),V(.47,6,.47),brass,metal,"Spire")
			elseif (i%2==0 and k==-1) or (i%2==1 and k==1) or (k==0 and i%5==1) then
				local turn=.47*math.sin(1.7*i)+.43*k
				local scale=1.11+.42*math.cos(1.13*i+2*k)
				garden.shore(part,base*A(0,turn,0),scale,3*i+2*k+1+i%4)
			end
		end
	end
end
