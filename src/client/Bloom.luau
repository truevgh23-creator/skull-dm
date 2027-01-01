-- Bloom: a pair of copper galleries around a sunken blossom court.
-- Dimensions are in movement metres. Only solid architecture enters the shared World.
local M = require(script.Parent.Mathx)
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb, pi, sin, cos = Color3.fromRGB, math.pi, math.sin, math.cos
local stone, pearl, cap = rgb(234,213,181), rgb(255,235,201), rgb(255,242,212)
local ash, ink, bronze = rgb(122,139,150), rgb(57,66,79), rgb(147,88,64)
local copper, ember, glow = rgb(184,92,57), rgb(223,145,78), rgb(255,222,174)
local moss, bark, pool = rgb(106,143,110), rgb(97,68,64), rgb(93,169,170)
local petals = {rgb(249,137,182),rgb(255,166,202),rgb(255,217,232),rgb(255,241,246)}
local jade, indigo, saffron = rgb(62,144,148), rgb(103,112,159), rgb(211,139,69)
local paving, sand = rgb(164,178,188), rgb(208,187,154)
local function district(x,z)
	if math.abs(x)>math.abs(z) then return if x>0 then jade else indigo end
	return if z>0 then copper else saffron
end
local smooth, rock, metal, neon = Enum.Material.SmoothPlastic, Enum.Material.Concrete, Enum.Material.Metal, Enum.Material.Neon

-- Scale the footprint, keeping climb heights and pickup dimensions intact.
local SCALE = math.sqrt(1.5)
local function ground(v)
	return V(v.X*SCALE,v.Y,v.Z*SCALE)
end

return function(world, room, crates)
	room.lobby = ground(V(-4.2,room.y+4.96,17))
	local server = game:GetService("RunService"):IsServer()
	local origin = CF(0,room.y,0)
	local seed = 3759
	local function rand()
		seed = seed*16807%2147483647
		return seed/2147483647
	end
	local groups={}
	local function place(cf,size,color,solid,material,name,kind)
		local at = origin*cf
		local hit = if solid then world:add(at,size) else nil
		if server then return nil,hit end
		local p = Instance.new(kind or "Part")
		p.Name = name or (if solid then "Stone" else "Detail")
		p.Size, p.CFrame = size*M.S, M.studs(at)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true,false,false,false
		p.Color,p.Material = color,material or (if solid then rock else smooth)
		p.CastShadow = (solid == true and name~="BloomCrate") or name=="Canopy" or name=="Cornice" or (name=="Roof" and not kind)
		if name=="Canopy" then p.Name="Blossom" end
		local group=if name=="BloomCrate" then "Caches" elseif math.max(math.abs(cf.X),math.abs(cf.Z))>79 then "Skyline"
			elseif math.max(math.abs(cf.X),math.abs(cf.Z))<17 then "Court"
			elseif math.abs(cf.X)>math.abs(cf.Z) then (if cf.X>0 then "Tide" else "Iris")
			elseif cf.Z>0 then "Torii" else "Sunrise"
		if not groups[group] then
			local folder=Instance.new("Folder")
			folder.Name=group
			folder.Parent=room.model
			groups[group]=folder
		end
		p.Parent=groups[group]
		return p,hit
	end

	local function part(cf,size,color,solid,material,name)
		if color==pearl or color==stone or color==cap then
			color=if color==stone then rgb(211,209,201) else rgb(230,225,215)
			if material==rock or material==nil then material=Enum.Material.Limestone end
		elseif color==copper and not name then
			color=district(cf.X,cf.Z)
		end
		return place(cf.Rotation+ground(cf.Position),ground(size),color,solid,material,name)
	end
	local function block(x,y,z,w,h,d,c,rot)
		return part(CF(x,y,z)*A(0,rot or 0,0),V(w,h,d),c,true)
	end
	local function trim(x,y,z,w,h,d,c,mat)
		-- Recess the cut ends of face-mounted metalwork from the masonry edges.
		if mat==metal or mat==neon then
			if w>1 then w-=.048 end
			if d>1 then d-=.048 end
		end
		return part(CF(x,y,z),V(w,h,d),c,false,mat)
	end
	local function light(p)
		if not p then return end
		local bulb=Instance.new("PointLight")
		bulb.Color=glow bulb.Range=15 bulb.Brightness=.59 bulb.Shadows=false bulb.Parent=p
	end
	-- Printed wayfinding uses the face of the sign, never a second layer of geometry.
	local function sign(cf,w,h,hue,number,title)
		if server then return end
		local board=part(cf,V(w,h,.085),hue,false,metal,"Wayfinding")
		local gui=Instance.new("SurfaceGui")
		gui.Name="Print"
		gui.Face=Enum.NormalId.Front
		gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize=Vector2.new(640,math.floor(640*h/(w*SCALE)))
		gui.LightInfluence=.35
		gui.MaxDistance=260
		gui.Parent=board
		local function text(value,x,width,font)
			local t=Instance.new("TextLabel")
			t.BackgroundTransparency=1
			t.Position=UDim2.fromScale(x,.16)
			t.Size=UDim2.fromScale(width,.68)
			t.Font=font
			t.TextScaled=true
			t.TextColor3=cap
			t.Text=value
			t.Parent=gui
		end
		if title=="COURT" then title="BLOOM" number="CENTER" end
		local sector=({TORII=1,TIDE=2,SUNRISE=3,IRIS=4,BLOOM=5})[title]
		if not sector then
			text(number,.04,.22,Enum.Font.GothamBlack)
			text(title,.29,.66,Enum.Font.GothamBold)
			return
		end
		local icon=Instance.new("Frame")
		icon.AnchorPoint=Vector2.new(.5,.5)
		icon.Position=UDim2.fromScale(.114,.5)
		icon.Size=UDim2.fromOffset(93,93)
		icon.BackgroundTransparency=1
		icon.Parent=gui
		local function stroke(x,y,w,h,angle)
			local line=Instance.new("Frame")
			line.AnchorPoint=Vector2.new(.5,.5)
			line.Position=UDim2.fromScale(x,y)
			line.Size=UDim2.fromScale(w,h)
			line.BackgroundColor3=cap
			line.BorderSizePixel=0
			line.Rotation=angle
			line.Parent=icon
		end
		if sector==1 then
			for i=-2,2 do
				stroke(.5+.39*sin(i*.68),.7-.39*cos(i*.68),.296,.115,i*39)
			end
		elseif sector==2 then
			for i=0,8 do stroke(.12+.094*i,.5+.125*sin(i*.78),.164,.106,41*cos(i*.78)) end
		else
			local n=if sector==3 then 8 elseif sector==4 then 4 else 5
			for i=1,n do
				local t=i*2*pi/n+(if sector==4 then pi/4 else 0)
				stroke(.5+.31*sin(t),.5-.31*cos(t),if sector==4 then .68 else .125,
					if sector==5 then .32 else .155,math.deg(t))
			end
			if sector==3 then stroke(.5,.5,.21,.21,45) end
		end
		text(number,.225,if sector==5 then .28 else .17,Enum.Font.GothamBlack)
		text(title,if sector==5 then .54 else .42,if sector==5 then .42 else .54,Enum.Font.GothamBold)
	end
	local function rib(cf,w,h,d,color)
		part(cf,V(w,h,d),color,false,metal,"Batten")
	end
	-- A five-petal crest in relief on the garden screens.
	local function crest(cf,hue)
		if server then return end
		for i=0,4 do
			local angle=i*pi*.4
			local tile=cf*A(0,0,angle)*CF(0,.425,-.012)
			part(tile,V(.174,.46,.064),hue,false,smooth,"Petal")
		end
		local hub=part(cf*CF(0,0,-.025)*A(0,pi/2,0),V(.09,.34,.28),glow,false,smooth,"Seal")
		hub.Shape=Enum.PartType.Cylinder
	end
	-- The presentation layer has a separate random stream. The original seed
	-- still drives every tree collider on both client and server.
	local ivory, shell, alloy = rgb(223,218,206), rgb(228,222,211), rgb(186,191,191)
	local steel, carbon, lacquer = rgb(90,99,106), rgb(64,73,81), rgb(185,83,60)
	local cedar, leaf, foam = rgb(169,114,80), rgb(136,169,100), rgb(179,226,217)
	local wood=Enum.Material.Wood
	local plant,finishFlora
	if not server then
		plant,finishFlora=require(script.Parent.BloomFlora).batch(place,origin,M.S,room.model)
	end
	local function orb(cf,size,tone,mat,shadow)
		if mat==Enum.Material.Grass and tone~=ash then
			plant("Fern",cf,size)
			return
		end
		local p=place(cf,size,tone,false,mat,if shadow then "Canopy" else "Blossom")
		local mesh=Instance.new("SpecialMesh")
		mesh.MeshType=Enum.MeshType.Sphere
		mesh.Parent=p
		return p
	end
	-- Camera-facing ribbons taper and fade before the cloud deck. Child
	-- attachments are local to the support so the effect leaves with the arena.
	local function stream(host,top,finish,width,reverse,fade)
		local path=finish-top
		local axis=path.Unit
		local right=axis:Cross(if math.abs(axis.Z)<.9 then V(0,0,1) else V(1,0,0)).Unit
		for i=0,2 do
			local a=Instance.new("Attachment")
			local b=Instance.new("Attachment")
			local f=if i==0 then 0 else (i-1.5)*.51
			a.CFrame=CF((top+right*(f*width))*M.S)
			b.CFrame=CF((finish+right*(f*width*1.28))*M.S)
			a.Parent=host
			b.Parent=host
			local beam=Instance.new("Beam")
			beam.Attachment0=a
			beam.Attachment1=b
			beam.FaceCamera=true
			beam.Width0=width*M.S*(if i==0 then 1 else .018+.016*i)
			beam.Width1=beam.Width0*(if i==0 then .61 else .26)
			beam.Color=ColorSequence.new(if i==0 then rgb(23,189,207) else foam,if i==0 then rgb(96,221,240) else ivory)
			beam.Transparency=NumberSequence.new({
				NumberSequenceKeypoint.new(0,.23),NumberSequenceKeypoint.new(.37,.32),NumberSequenceKeypoint.new(.77,if fade then .68 else .36),
				NumberSequenceKeypoint.new(1,if fade then 1 else .45)})
			beam.LightInfluence=.22
			beam.Segments=5
			beam.CurveSize0=width*M.S*(if i==0 then .054 else -.07)
			beam.CurveSize1=width*M.S*(if i==0 then -.038 else .1)
			beam.Parent=host
		end
		local count=if fade then 1 else 2
		for j=1,count do
			local t=j/(count+1)
			local pos=top+path*t+right*(width*.31*cos(j*4))
			local drift=host.CFrame:VectorToWorldSpace(axis)*math.min(path.Magnitude*.2,2.1)*(if reverse then -1 else 1)
			local at=host.CFrame:PointToWorldSpace(pos*M.S)/M.S-V(0,room.y,0)
			local drop=orb(CFrame.lookAt(at,at+drift),V(.1,.1,.61)*math.min(width,1.8),foam,smooth)
			drop:SetAttribute("Flow",drift)
			drop.Name=if reverse then "Upstream" else "Downstream"
			drop.Transparency=.27
		end
	end
	-- Two triangular prisms complete each trapezoid. A wedge has its tall end at +Z.
	local function arch(base,radius,thickness,depth,start,span,count,tone,material)
		local step=span/count
		local slope=math.tan(step*.5)
		local half=(radius-thickness*.5)*slope
		local tail=thickness*slope
		for i=1,count do
			local mid=base*A(0,0,start+(i-.5)*step)*CF(0,radius,0)
			place(mid,V(half*2,thickness,depth),tone,false,material,"Halo")
			for _,s in {-1,1} do
				local at=CFrame.fromMatrix(V(s*(half+.5*tail),0,0),V(0,0,s),V(s,0,0),V(0,1,0))
				place(mid*at,V(depth,tail,thickness),tone,false,material,"Halo","WedgePart")
			end
		end
	end
	local function ribbon(x,z,r,start,span,segments,bottom,h)
		local step=span/segments
		local slope=math.tan(math.abs(step)*.5)
		for j=1,segments do
			local cf=CF(x,bottom,z)*A(0,start+(j-.5)*step,0)*CF(0,0,r)
			local function layer(lo,hi,depth,c,mat,kind)
				local half=(r-depth/2)*slope
				local wing=depth*slope
				local mid=cf*CF(0,(lo+hi)/2,0)
				part(mid,V(half*2,hi-lo,depth),c,false,mat,kind)
				for _,side in {-1,1} do
					local at=mid*CF(side*(half+wing*.5),0,0)*A(0,0,-side*pi/2)
					place(at.Rotation+ground(at.Position),V(hi-lo,wing*SCALE,depth*SCALE),c,false,mat,kind,"WedgePart")
				end
			end
			if r>8 then
				-- Pale, uninterrupted running surfaces. A tapered strip is set
				-- just proud of the stone on the two faces facing the jump lane.
				local inner=(r==9 or r==12 or r==13)
				local side=if inner then 1 else -1
				local chalk=if inner then ivory else shell
				layer(-.035,h,1.1,chalk,Enum.Material.Limestone,"Roof")
				local pigment=if inner then copper else district(x,z):Lerp(bronze,.22)
				local inset=if inner then 1 else 2
				if j>inset and j<=segments-inset then
					local radius=r+.55*side
					local breadth=2*radius*slope
					local tall=math.min(2.16,h*.31)
					local level=math.min(h-.65-tall*.5,3.8)
					local first,last=j==inset+1,j==segments-inset
					local face=cf*CF(0,level,side*.576)
					-- Bevel the two ends of the copper inlay in elevation.
					if first or last then
						local dir=if first then -1 else 1
						local endCF=CFrame.fromMatrix(face.Position,face.ZVector*dir,face.XVector*dir,face.YVector)
						place(endCF.Rotation+ground(endCF.Position),V(.052*SCALE,(breadth-.018)*SCALE,tall),pigment,false,smooth,"Scarf","WedgePart")
					else
						part(face,V(breadth-.012,tall,.052),pigment,false,smooth,"WallRun")
					end
					if not first and not last and inner then
						part(face*CF(0,-tall*.5+.075,side*.029),V(breadth-.021,.046,.014),glow,false,neon,"LightCut")
					end
				end
				continue
			end
			local low=.43
			layer(-.055,low,1.04,steel,metal,"Reveal")
			layer(low,h,1.1,ivory,Enum.Material.Limestone,"Roof")
		end
	end
	local function tree(x,y,z,k)
		local near = math.max(math.abs(x),math.abs(z))<60
		local root=CF(ground(V(x,y,z)))*A(0,rand()*6.28,0)
		local function limb(a,b,r,solid)
			local axis=(b-a).Unit
			local side=axis:Cross(if math.abs(axis.Y)>.9 then V(0,0,1) else V(0,1,0)).Unit
			local branch=CFrame.fromMatrix((a+b)*(.5*k),side,axis:Cross(side),axis)
			if solid and near then world:add(origin*(root*branch),V(r*k,r*k,(a-b).Magnitude*k+.08)) end
		end
		-- A bent trunk with a broad lower branch, an offset middle tier and a light crown.
		local bend, fork=V(-.46,1.4,.09),V(.23,2.77,.16)
		limb(V(0,0,0),bend,.51,true)
		limb(bend,fork,.37,true)
		if server then return end
		local key=if x==0 and z==0 then "Court" elseif z< -20 and math.abs(x)<30 and x>0 then "Maple"
			elseif x<0 then "Leaning" elseif z>20 then "Young" else "Wide"
		plant(key,root,V(k,k,k))
	end
	-- The visual wall and hit planes share their chord angles and radial seams.
	local function arc(x,z,r,start,span,count,bottom,h)
		count=math.max(count,math.ceil(math.abs(span)/(if r>8 then .14 else .114)))
		local step=span/count
		local w=2*(r+.55)*math.tan(math.abs(step)/2)
		if not server then ribbon(x,z,r,start,span,count,bottom,h) end
		for i=1,count do
			local cf=CF(x,bottom,z)*A(0,start+(i-.5)*step,0)*CF(0,0,r)
			world:add(origin*(cf.Rotation+ground(cf.Position))*CF(0,h/2,0),ground(V(w,h,1.1)))
		end
	end
	local function rampBetween(a,b,width)
		a,b,width=ground(a),ground(b),width*SCALE
		local u=(b-a).Unit
		local across=u:Cross(V(0,1,0)).Unit
		local up=across:Cross(u)
		local cf=CFrame.fromMatrix((a+b)/2,across,up,-u)
		local len=(b-a).Magnitude
		-- End faces meet the landing at its exact height. The inset steel
		-- stringer closes plate joints without adding collision lips.
		if len>9 and width>4 then
			for _,side in {-1,1} do
				place(cf*CF(side*.382,.009,len*.33)*A(0,-side*.5,0),V(.80,.028,.105),cap,false,smooth,"Arrow")
			end
		end
		world:add(origin*cf*CF(0,-.22,0),V(width,.44,len))

		do
			place(cf*CF(0,-.144,0),V(width-.036,.16,len),steel,false,metal,"Roof")
			for i=1,5 do
				local dist=len*(i-3)/5
				place(cf*CF(0,-.032,dist),V(width-.012,.064,len/5-.016),if i==1 then alloy else ivory,false,rock,"RampPlate")
			end
			place(cf*CF(0,-.332,0),V(width-.444,.216,len-.14),steel,false,metal,"Stringer")
			for _,side in {-1,1} do
				place(cf*CF(side*(width/2-.132),-.28,0),V(.18,.112,len-.11),district(a.X,a.Z),false,smooth,"Nosing")
			end
		end
		for _,side in {-1,1} do
			place(cf*CF(side*(width/2-.16),.004,0),V(.125,.012,len-.11),if math.abs(a.Z-17*SCALE)<.01 then lacquer else district(a.X,a.Z),false,metal,"Edge")
		end
	end
	local function terrace(x,z,w,h,d,finish)
		local at=origin*CF(ground(V(x,h/2,z)))
		world:add(at,ground(V(w,h,d)))
		if server then return end
		-- End supports below the bridge slab. Avoid solid trim buried inside a deck.
		local top=h-(finish or 0)
		local plinth=math.min(.42,top*.18)

		local lip=math.min(.24,top*.11)

		-- The plinth and coping are inset at the ends of rows.
		do
			part(CF(x,plinth/2,z),V(w,plinth,d),steel,false,metal,"Foot")
			part(CF(x,(top+plinth-lip)/2,z),V(w,top-plinth-lip,if finish and d==2 then d-.034 else d),ivory,false,Enum.Material.Limestone,"Roof")
			part(CF(x,top-lip*.74,z),V(w-.062,.52*lip,d-.062),carbon,false,metal,"Joint")
			part(CF(x,top-lip*.24,z),V(w,lip*.48,d),alloy,false,smooth,"Coping")
			return
		end
	end
	-- Record intended pads first. Some ramps and walls are built after these calls.
	local pads={}
	local function crate(x,y,z)
		table.insert(pads,ground(V(x,y,z)))
	end

	local function clearPad(foot)
		local at=foot+V(0,room.y,0)
		-- Conservative bounds include the glowing bands and the damage shake.
		for _,b in world.boxes do
			if b.maxy>at.Y+.002 and b.miny<at.Y+2.55 and b.minx<at.X+.84 and b.maxx>at.X-.84
				and b.minz<at.Z+.84 and b.maxz>at.Z-.84 then return false end
		end
		for i=-1,1 do
			for j=-1,1 do
				local probe=at+V(i*.72,.25,j*.72)
				local floor=world:raycast(probe,probe-V(0,.5,0))
				if not floor or floor.normal.Y<.999 or math.abs(floor.position.Y-at.Y)>.005 then return false end
			end
		end
		local sides=0
		for _,dir in {V(1,0,0),V(-1,0,0),V(0,0,1),V(0,0,-1)} do
			local near=at+dir*1.35+V(0,.99,0)
			if world:fits(near,1.92,.41) and world:raycast(near,near-V(0,1.25,0)) then sides+=1 end
		end
		return sides>=2
	end
	local function addCrate(pad)
		local foot=pad
		if not clearPad(foot) then
			local found=false
			for _,r in {1,2,3,4} do
				for i=0,7 do
					local angle=i*pi/4
					foot=pad+V(cos(angle)*r,0,sin(angle)*r)
					if clearPad(foot) then found=true break end
				end
				if found then break end
			end
			if not found then
				warn("BLOOM: blocked crate pad",pad)
				return
			end
		end
		local pos=foot+V(0,.66,0)
		local size=V(1.32,1.32,1.32)
		local upgraded=math.max(math.abs(pos.X),math.abs(pos.Z))<14*SCALE or pos.Z>=math.abs(pos.X)
		local p,hit=place(CF(pos),size,if upgraded then steel else bronze,true,metal,"BloomCrate")
		local id=#crates+1
		hit.crate=id
		crates[id]={at=pos+V(0,room.y,0),box=hit,reach=size.Magnitude/2+.3,part=p}
		if server then return end
		for _,side in {-1,1} do
			if upgraded then
				place(CF(pos+V(0,.515*side,0)),V(1.35,.18,1.35),lacquer,false,smooth).Parent=p
				for _,rot in {0,pi/2} do
					local panel=CF(pos)*A(0,rot,0)*CF(0,0,.67*side)
					place(panel,V(1.18,.68,.038),carbon,false,metal).Parent=p
					place(panel*CF(0,0,.026*side)*A(0,0,pi/4),V(.31,.31,.03),glow,false,smooth).Parent=p
				end
				continue
			end
			place(CF(pos+V(0,.51*side,0)),V(1.36,.1,1.36),ink,false).Parent=p
			place(CF(pos+V(0,0,.67*side)),V(.32,.32,.032),ember,false,neon).Parent=p
			place(CF(pos+V(.67*side,0,0)),V(.032,.32,.32),ember,false,neon).Parent=p
		end
	end

	-- Open roof with a high play limit for grapples. The two sides rotate by 180 degrees.
	world:add(origin*CF(0,-.55,0),ground(V(127,1.1,127)))
	-- Single backing slab, with wide, flush paving fields on the playable side.
	trim(0,-.65,0,127,1.1,127,ash,rock)
	local bounds={-63.5,-50,-36,-29,-20,-12,12,20,29,36,50,63.5}
	for i=1,#bounds-1 do
		for j=1,#bounds-1 do
			local x,z=(bounds[i]+bounds[i+1])/2,(bounds[j]+bounds[j+1])/2
			local radial=math.max(math.abs(x),math.abs(z))
			local tone=if radial<13 then rgb(226,199,163) elseif radial>50 then rgb(146,164,179)
				elseif math.abs(x)<12 or math.abs(z)<12 then rgb(184,193,194)
				elseif i==3 or i==9 or j==3 or j==9 then rgb(189,182,169) else paving

			local w,d=bounds[i+1]-bounds[i],bounds[j+1]-bounds[j]
			if radial>50 and math.abs(x)>20 and math.abs(z)>20 then
				part(CF(x,-.05,z),V(w,.1,d),tone,false,smooth,"Paving")
				continue
			end
			if radial==0 then
				-- Four fields surround an open well. The backing slab is continuous.
				for k=0,3 do
					local rot=A(0,pi*k/2,0)
					part(rot*CF(3.6,-.065,8.4),V(16.8,.07,7.2),steel,false,metal,"Subfloor")
					for j=-1,1 do
						part(rot*CF(3.6+j*5.6,-.015,8.4),V(5.55,.03,7.15),if j==0 then alloy else rgb(177,195,205),false,smooth,"Plaza")
					end
				end
				continue
			end
			-- A graphite subfloor is exposed through expansion joints. Physics
			-- remains the original continuous plane even at the water's edge.
			part(CF(x,-.065,z),V(w,.07,d),steel,false,metal,"Subfloor")
			local nx,nz=math.ceil(w/10),math.ceil(d/11)
			local dx,dz=w/nx,d/nz
			for u=1,nx do
				for v=1,nz do
					local px,pz=x-w/2+(u-.5)*dx,z-d/2+(v-.5)*dz
					local vault=pz>12 and pz<20 and math.abs(px)<12

					local walk=math.abs(px)<4 or math.abs(pz)<4
					local bank=math.abs(px)>17 and math.abs(pz)>23 and math.abs(pz)<30
					local tint=if bank then cedar elseif z< -21 and math.abs(x)<12 then rgb(204,195,178) elseif x< -20 then rgb(173,179,191) elseif x>20 then rgb(170,189,187) elseif vault then rgb(146,160,169)
						elseif walk then rgb(206,203,191)
						elseif math.abs(px)<12 then alloy else rgb(154,176,188)
					local seam=.021
					part(CF(px,-.015,pz),V(dx-seam,.03,dz-seam),tint,false,if bank then wood else rock,"Tile")
				end
			end
			if math.abs(z)>20 and math.abs(z)<29 and math.abs(x)<12 then
				for _,side in {-1,1} do
					part(CF(side*2.15,.007,z+d*.095),V(.106,.014,d*.56),steel,false,metal,"Runway")
					part(CF(side*2.15,.008,z-d*.314),V(.11,.016,d*.19),district(x,z),false,smooth,"Index")
				end
			end
		end
	end
	world:add(origin*CF(0,24,0),ground(V(128,1,128)))
	for _,s in {-1,1} do
		world:add(origin*CF(63*SCALE*s,12,0),ground(V(1,24,127)))
		world:add(origin*CF(0,12,63*SCALE*s),ground(V(125,24,1)))
	end
	for _,s in {-1,1} do
		for i=-5,5 do
			local h=6+((i+4)*7%5)
			-- Individually sized parapets over continuous, flush perimeter courses.
			world:add(origin*CF(ground(V(61*s,h/2,i*11))),ground(V(3.2,h,11)))
			world:add(origin*CF(ground(V(i*11,h/2,61*s))),ground(V(11,h,3.2)))
			for _,rot in {0,pi/2} do
				local sign=if rot==0 then 1 else -1
				local cf=CF(0,0,0)*A(0,rot,0)*CF(i*11*sign,0,61*s)
				local len=if rot==0 then 11 else (if math.abs(i)==5 then 9.9 else 11)
				local shift=if len<11 then math.sign(i)*.55 else 0
				local top=cf*CF(shift,0,0)
				part(top*CF(0,h/2,0),V(len,h,3.2),if i%3==0 then pearl else stone,false,rock,"Roof")
				part(top*CF(0,h-.19,-s*1.63),V(len-.30,.26,.1),cap,false,smooth,"Lintel")
			end
		end
		for _,rot in {0,pi/2} do
			local edge=A(0,rot,0)*CF(0,0,59.36*s)
			local hue=district(edge.Position.X,edge.Position.Z)
			part(edge*CF(0,2.4,0),V(118.58,2.1,.12),hue,false,metal,"Frieze")
			part(edge*CF(0,3.47,-s*.043),V(118.48,.055,.062),glow,false,neon,"FriezeLight")
			part(edge*CF(0,.34,0),V(118.54,.6,.14),ash,false,rock,"Skirt")
		end
		-- High galleries over low flanking lanes. The central tunnel stays clear.
		local z=17*s
		local hue=district(0,z)
		local facing=if s==1 then 0 else pi
		-- Paired lacquer portal frames bracket the bridge without narrowing its openings.
		if s<0 then
			for _,t in {-1,1} do
				local column=CF(12*t,0,z)*A(0,facing,0)
				local front=column*CF(0,0,-4.7)
				rib(front*CF(0,7.88,0),3.49,.28,.2,ink)
				for i=-2,2 do
					rib(front*CF(i*.59,6.83,0),.21,1.77,.16,hue)
				end
				sign(front*CF(0,6.86,-.1),2.93,1.08,ink,if s==1 then "01" else "03",if s==1 then "TORII" else "SUNRISE")
				for _,k in {-1,1} do
					rib(column*CF(1.63*k,1.81,4.835),.18,2.68,.112,hue)
				end
				sign(column*CF(0,2.16,4.835)*A(0,pi,0),2.93,1.05,hue,"↑","COURT")
			end
			for i=-2,2 do
				rib(CF(i*3.6,3.165,z),.24,.134,5.55,steel)
			end
			for _,side in {-1,1} do
				local x=side*12
				trim(x,2.24,z-2.82*s,3.54,1.43,.09,bronze,metal)
				trim(x,2.98,z-2.873*s,3.58,.069,.061,glow,neon)
				for _,dz in {-1,1} do
					trim(x+side*1.81,1.8,z+dz*2.18,.08,3.45,.11,ash,metal)
				end
			end
		end
		if s==1 and not server then
			-- A recessed timber vault and split outriggers support a flush runway.
			for i=-3,3 do
				part(CF(0,3.257,z+i*.704),V(20.24,.126,.68),if i%2==0 then cedar else rgb(192,119,76),false,wood,"Soffit")
			end
			for _,side in {-1,1} do
				local x=12*side
				for _,edge in {-1,1} do
					if side==1 then
						local rail=CF(0,3.66,z+edge*2.8)
						part(rail*CF(0,-.12,edge*.084),V(32.97,.44,.168),carbon,false,metal,"Truss")
						part(rail*CF(0,.202,edge*.106),V(32.97,.204,.212),ivory,false,smooth,"Lip")
						part(rail*CF(0,.021,edge*.171),V(19.22,.052,.04),glow,false,neon,"Slot")
					end
					local brace=CF(side*9.52,2.52,z+edge*2.18)*A(0,0,side*.77)
					part(brace,V(.32,1.98,.49),steel,false,metal,"VBrace")
					if side==1 then part(CF(0,3.156,z+edge*2.63),V(20.3,.328,.318),steel,false,metal,"Spine") end
				end
				local front=CF(x,0,12.256)
				part(front*CF(0,4.35,-.091),V(3.42,7.94,.18),carbon,false,metal,"Socket")
				part(front*CF(-side*.91,4.36,-.235),V(1.37,7.74,.11),lacquer,false,smooth,"Shield")
				for j=0,4 do
					part(front*CF(side*(.06+j*.35),4.34,-.226),V(.29,7.72,.09),cedar,false,wood,"Fins")
				end
				part(front*CF(-side*.153,4.34,-.225),V(.058,7.68,.04),glow,false,neon,"Reveal")
				sign(front*CF(0,6.42,-.33),3.12,1.04,steel,"01","TORII")
				part(CF(x,8.10,14.51),V(3.52,.42,1.29),steel,false,metal,"Cantilever")
				part(CF(x,8.55,12.10),V(5.1,.38,.16),lacquer,false,smooth,"Keystone")
				local pier=CF(x-side*1.8,0,13.07)*A(0,side*pi/2,0)
				part(pier*CF(0,4.2,-.024),V(1.48,7.26,.092),cedar,false,wood,"Gable")
				part(pier*CF(0,4.2,-.091),V(.92,7.1,.042),steel,false,metal,"GableInset")
				local rear=CF(x,0,21.8)*A(0,pi,0)
				part(rear*CF(0,4.17,-.061),V(3.36,8.16,.12),cedar,false,wood,"Veneer")
				sign(rear*CF(0,2.3,-.155),2.9,1,steel,"↑","COURT")
			end
		end
		if s==1 then
			world:add(origin*CF(ground(V(0,3.66,z))),ground(V(33,.68,5.6)))
			part(CF(0,3.54,z),V(33,.44,5.6),steel,false,metal,"Roof")
			part(CF(0,3.83,z),V(33,.14,5.6),steel,false,metal,"Tray")
			for i=-4,4 do
				local x=i*33/9
				part(CF(x,3.945,z),V(33/9-.046,.09,1.14),if i%3==0 then carbon else cedar,false,if i%3==0 then metal else wood,"SpineTile")
				for _,side in {-1,1} do
					part(CF(x,3.95,z+side*1.48),V(33/9-.046,.1,1.75),if math.abs(i)==4 then alloy else ivory,false,smooth,"FlightDeck")
				end
			end
			for _,side in {-1,1} do
				part(CF(0,3.948,z+side*2.595),V(33,.096,.41),carbon,false,metal,"EdgeSocket")
				for i=-1,1 do
					part(CF(i*11,4.008,z+side*2.6),V(10.82,.024,.13),if i==0 then cedar else lacquer,false,smooth,"EdgeMark")
				end
			end
			for _,side in {-1,1} do
				for i=-2,2 do
					part(CF(i*3.9,3.492,z+side*2.977),V(3.83,.27,.018),cedar,false,wood,"Veneer")
				end
			end
		else
			world:add(origin*CF(ground(V(0,3.66,z))),ground(V(33,.68,5.6)))
			part(CF(0,3.61,z),V(33,.58,5.6),steel,false,metal,"Roof")
			for i=-5,5 do
				for _,side in {-1,1} do
					part(CF(i*3,3.95,z+side*1.52),V(2.964,.1,2.52),if i%3==0 then rgb(195,126,69) else shell,false,if i%3==0 then wood else smooth,"SunDeck")
				end
			end
			part(CF(0,3.948,z),V(32.95,.096,.45),saffron,false,metal,"Axis")
			for j=-1,1 do
				part(CF(0,3.276,z+1.68*j),V(20.3,.088,1.3),cedar,false,wood,"Vault")
			end
		end
		for _,side in {-1,1} do
			if s<0 then
				trim(0,4.012,z+side*2.55,32.85,.034,.16,district(0,z),metal)
				trim(0,3.64,z+side*2.824,33,.47,.07,district(0,z),metal)
				trim(0,3.9,z+side*2.862,32.9,.052,.05,glow,neon)
			end
			local x=side*12
			terrace(x,z,3.6,4,5.6,.68)
			terrace(x,z+3.8*s,3.6,9,2,.68)
			if s<0 then
				trim(x,6.65,z+4.83*s,3.54,2.24,.08,bronze,metal)
				trim(x,5.51,z+4.88*s,3.42,.065,.05,glow,neon)
			end
			trim(x,6.6,z+2.76*s,3.49,2.2,.12,bronze,metal)
			light(trim(x,5.47,z+2.71*s,3.32,.09,.09,glow,neon))
			rampBetween(V(28.5*side,0,z),V(16.5*side,4,z),5.6)
			-- Brackets beneath the bridge and a flush, two-tone soffit.
			if s<0 then
				local frame=CF(x,0,z)
				for _,k in {-1,1} do
					rib(frame*CF(-side*1.824,1.82,k*2),.1,2.86,.24,bronze)
					rib(frame*CF(-side*2.15,2.94,k*2)*A(0,0,-side*.75),.19,1.02,.29,hue)
				end
			end
			-- Spawn screens, exit lanes and elevated blossom beds.
			local gardenX=21.5*side
			terrace(gardenX,27*s,7.6,4.6,3)
			if s==1 and not server then
				for j=-4,4 do
					local bed=CF(ground(V(gardenX+j*.79,4.68,27+.57*cos(j*2.7))))
					orb(bed*A(.13,j,.2),V(1.63,.69+.26*cos(j),1.27),leaf:Lerp(moss,.45+.37*cos(j*4)),Enum.Material.Grass)
				end
			end
			local planter=CF(gardenX,0,27*s)*A(0,facing,0)
			for _,k in {-1,1} do
				rib(planter*CF(0,3.93,1.53*k),7.54,.76,.096,hue)
				rib(planter*CF(0,3.48,1.54*k),7.48,.084,.12,ink)
				for j=-1,1 do
					rib(planter*CF(j*2.36,1.93,1.525*k),.16,2.91,.083,bronze)
				end
			end
			trim(gardenX,4.62,27*s,7.24,.07,2.65,moss)
			tree(gardenX,4.66,27*s,1.04)
			terrace(5.5*side,25.8*s,6,3.45,1.4)
			for _,face in {-1,1} do
				if s==1 then
					local panel=CF(5.5*side,1.71,25.8+face*.7)
					part(panel*CF(0,0,face*.03),V(5.84,2.46,.06),steel,false,metal,"CoverInset")
					part(panel*CF(-side*.81,0,face*.074),V(4.09,2.35,.028),shell,false,smooth,"CoverPlate")
					part(panel*CF(side*2.08,0,face*.074),V(1.48,2.35,.028),lacquer,false,smooth,"EndPlate")
					for j=-1,1 do
						part(panel*CF(side*(2.08+j*.33),0,face*.11)*A(0,0,side*.26),V(.12,.95,.044),carbon,false,metal,"Vent")
					end
					continue
				end
				trim(5.5*side,2.15,(25.8+face*.72)*s,5.82,.94,.06,copper)
				trim(5.5*side,1.65,(25.8+face*.76)*s,5.82,.08,.05,glow,neon)
			end
			crate(8.7*side,0,20.7*s)
			crate(31*side,0,22*s)
			table.insert(room.spawns,V(19*side,room.y+1.05,32*s))
			table.insert(room.spawns,V(10.3*side,room.y+1.05,30*s))
		end
		terrace(0,33.6*s,5,7.8,4)
		local beacon=CF(0,0,31.6*s)*A(0,facing,0)
		if s==1 then
			for _,side in {-1,1} do
				local wing=beacon*CF(2.07*side,3.98,-.085)
				local cheek=CF(side*2.5,3.94,33.6)*A(0,-side*pi/2,0)
				part(cheek*CF(0,0,-.045),V(3.8,6.85,.09),steel,false,metal,"Reveal")
				part(cheek*CF(.37,0,-.12),V(3,6.76,.06),ivory,false,smooth,"Shell")
				for j=-1,1 do
					part(cheek*CF(-1.54,j*1.98,-.136),V(.57,1.91,.092),cedar,false,wood,"Infill")
				end
				part(wing,V(.69,7.14,.17),lacquer,false,smooth,"Stile")
				part(wing*CF(-side*.48,0,0),V(.19,7.02,.16),steel,false,metal,"Stile")
				part(wing*CF(-side*.48,0,-.096),V(.052,6.74,.036),glow,false,neon,"Lightwell")
			end
			for j=-3,3 do
				part(beacon*CF(.39*j,3.91,-.054),V(.35,6.84,.108),cedar,false,wood,"Louver")
			end
			sign(beacon*CF(0,2.24,-.18),2.72,.94,carbon,"01","TORII")
			-- The exterior and soffit use shared radial end planes. Local +Z
			-- of each triangular prism points away from the crown centre.
			if not server then
				local base=CF(0,9.96,34*SCALE)
				arch(base,8.43,.94,2.1,-1.34,2.94,24,lacquer,smooth)
				arch(base,7.78,.36,1.76,-1.45,3.05,25,steel,metal)
				arch(base,7.39,.42,1.42,-1.06,2.66,22,ivory,smooth)
				for i=1,7 do
					local t=i/7
					local size=1.02-.88*t
					local at=base*A(0,0,-1.34-t*.38)*CF(.22*sin(i),8.43+t*t*1.6,t*t*2)
					place(at,V(size*.43,size,size*1.8),if i<5 then lacquer else alloy,false,smooth,if i>4 then "Suspended" else "Pixel")
				end
				for _,side in {-1,1} do
					for i=1,3 do
						local d=.52-i*.083
						place(base*CF(side*(8.92+i*.58),-.62+i*.72,side*sin(i))*A(.23,i,.4),V(d,d,d),if i==2 then alloy else lacquer,false,smooth,"Pixel")
					end
					local bracket=base*CF(8.2*side,-1.96,0)
					place(bracket,V(1.48,.44,2.76),carbon,false,metal,"Cradle")
					place(bracket*CF(0,.43,0),V(1.22,.42,2.35),shell,false,smooth,"Cradle")
				end
			end
		else
			rib(beacon*CF(0,4.1,-.05),3.52,6.08,.14,ink)
			rib(beacon*CF(0,6.91,-.14),3.84,.22,.21,hue)
			sign(beacon*CF(0,2.02,-.15),3.14,1.16,hue,if s==1 then "01" else "03",if s==1 then "TORII" else "SUNRISE")
			for _,k in {-1,1} do
				rib(beacon*CF(k*2.08,4,-.052),.24,6.45,.16,hue)
			end
			for j=-1,1 do
				trim(j*.62,4.3,31.45*s,.18,2.6-.54*math.abs(j),.06,glow,neon)
			end
		end
		-- The curved outer run and the straight inner run meet at a jump gap.
		arc(20*s,0,9,s*pi/2-1.23,2.46,14,0,6.6)
		terrace(11.9*s,0,2.2,5.15,18)
		for _,side in {-1,1} do
			trim(11.9*s,2.58,side*9.02,1.94,4.96,.06,bronze,metal)
			trim(11.9*s,3.64,side*9.06,2,.075,.05,glow,neon)
		end
		local wall=CF(10.8*s,0,0)*A(0,s*pi/2,0)
		for j=-1,2 do
			local facade=wall*CF(j*3.58,2.47,-.034)
			part(facade,V(3.55,3.88,.068),steel,false,metal,"Mortise")
			part(facade*CF(0,.35,-.054),V(3.53,3.14,.04),if j==0 then district(s,0) else shell,false,smooth,"Runner")
			part(facade*CF(0,-1.57,-.045),V(3.52,.62,.022),cedar,false,wood,"Kick")
		end
		trim(13.04*s,1,0,.1,.33,17.95,bronze)
		terrace(18.9*s,1.6*s,4.2,2.45,6.2)
		trim(18.9*s,2.46,1.6*s,4,.06,6,moss)
		for _,k in {-1,1} do
			rib(CF(18.9*s+2.132*k,1.77,1.6*s),.1,.59,6.14,district(s,0))
		end
		tree(18.9*s,2.51,1.6*s,1.24)
		crate(16*s,0,-5*s)
		crate(31*s,0,4*s)
		crate(6*s,4,z+1.83*s)
		table.insert(room.spawns,V(33*s,room.y+1.05,-10*s))
		-- Wide takeoffs from the pool to the inner wall. Two short transfers
		-- let a runner reverse direction or drop onto the bridge.
		terrace(5.8*s,8.35*s,2.8,1.44,2.9)
		terrace(8.15*s,8.35*s,1.9,2.92,2.9)
		terrace(9.95*s,8.35*s,1.7,4.38,2.9)
		arc(0,0,6.4,(if s==1 then 0 else pi)-.98,1.13,7,0,2.55)
		crate(-4.2*s,0,8.4*s)
	end

	local function deck(x,y,z,w,d)
		world:add(origin*CF(ground(V(x,y-.34,z))),ground(V(w,.68,d)))
		if server then return end
		do
			part(CF(x,y-.48,z),V(w-.12,.4,d-.12),steel,false,metal,"Roof")
			part(CF(x,y-.21,z),V(w,.14,d),if y>7 or math.abs(x)>36 then district(x,z) else cedar,false,if y>7 then smooth else wood,"Rim")
			part(CF(x,y-.096,z),V(w,.088,d),steel,false,metal,"Tray")
			-- Keep all soffit details within the existing roof silhouette.
			if d>6 and w>3 and d<15 then
				local accent=district(x,z)
				local warm=math.abs(z)>math.abs(x)
				local base=CF(x,y-.68,z)
				part(base*CF(0,-.021,0),V(w*.52,.042,3.8),if warm then cedar else alloy,false,if warm then wood else smooth,"Lining")
				for _,side in {-1,1} do
					part(base*CF(side*w*.29,-.036,0),V(.14,.072,3.8),accent,false,metal,"Rebate")
				end
				for j=-1,1 do
					local angle=if warm then .12*j elseif x<0 then .65 else 0
					part(base*CF(0,-.068,j*1.33)*A(0,angle,0),V(1.34,.052,.15),accent,false,smooth,"Joint")
				end
			end
			local panels=math.ceil(d/4)
			for i=1,panels do
				local dz=d/panels
				part(CF(x,y-.026,z+(i-.5-panels*.5)*dz),V(w-.095,.052,dz-.031),if i%3==0 then alloy else ivory,false,rock,"DeckTop")
			end
			return
		end
	end
	-- Open-sided gatehouses. Roofs form a second transfer above the bridge runners.
	for _,s in {-1,1} do
		for _,t in {-1,1} do
			local x=12*t
			terrace(x,13.07*s,3.55,9,1.58,.68)
			deck(x,9,16.98*s,5.25,9.7)
			deck(11.9*t,5.15,10.64*s,2.2,3.28)
			if s<0 then
				trim(x,6.45,12.24*s,3.39,1.35,.1,copper,metal)
				trim(x,5.75,12.19*s,3.41,.074,.04,glow,neon)
			end
			block(x+2*t,10.26,18*s,1.15,2.52,3.8,pearl)
			trim(x+1.4*t,10.36,18*s,.08,1.03,3.78,bronze,metal)
			trim(x+1.36*t,10.90,18*s,.065,.074,3.8,glow,neon)
			-- Keep the low lane open under the roof shortcut.
			deck(8.9*t,4.56,11.67*s,2.6,3.74)
			block(9.23*t,1.94,11.67*s,1.55,3.88,2.1,stone)
			-- Carry the outside half of the sky walk around the parapet.
			-- A 1.92 m dead end used to force a blind turn at the crest.
			deck(15.7*t,9,18.43*s,2.15,6.8)
			deck(16.4*t,5.55,22.58*s,3.3,2.85)
			deck(19.2*t,7.23,22.58*s,2.3,2.85)
			block(19.2*t,3.275,22.58*s,1.35,6.55,1.95,stone)
			block(16.2*t,2.435,22.58*s,1.12,4.87,1.95,stone)
			trim(19.2*t,4.3,21.57*s,1.28,3.2,.09,bronze,metal)
			-- The colour and the silhouette both identify this route.
			local sideHue=district(t,0)
			local fascia=CF(43*t,0,15*s)*A(0,if s==1 then pi else 0,0)
			sign(fascia*CF(0,9.655,-.059),3.35,.61,ink,if t==1 then "02" else "04",if t==1 then "TIDE" else "IRIS")
			for j=-1,1 do
				rib(fascia*CF(4.5+j*.41,9.66,-.077)*A(0,0,-.38),.19,.54,.11,glow)
			end
			-- Two paths on the side viaduct: climb one edge and descend the other.
			rampBetween(V((43-2.65*s)*t,5,-4.8*s),V((43-2.65*s)*t,10,9*s),2.56)
			deck(43*t,10,12*s,13.6,6)
			world:add(origin*CF(ground(V(48.9*t,5,12*s))),ground(V(1.7,10,6)))
			part(CF(48.9*t,4.632,12*s),V(1.7,9.376,6),stone,false,rock,"Roof")
			trim(48*t,7,12*s,.13,2.3,5.85,copper,metal)
			trim(47.93*t,8.17,12*s,.065,.078,5.87,glow,neon)
			-- A corner pavilion shelters the garden and screens long diagonal shots.
			deck(48*t,10.3,48*s,14,14)
			local garden=CF(48*t,0,48*s)*A(0,if s==1 then 0 else pi,0)
			-- Louvered eaves and a central lintel, all well above player clearance.
			for i=-3,3 do
				rib(garden*CF(i*1.52,9.46,0),.26,.36,13.8,bronze)
			end
			rib(garden*CF(0,9.02,-6.7),13.75,.52,.45,sideHue)
			sign(garden*CF(0,9.05,-6.95),4.4,1.05,ink,"05","GARDEN")
			for _,k in {-1,1} do
				local upright=garden*CF(5.8*k,0,-2.85)
				rib(upright*CF(0,8.94,-.09),1.85,.29,.28,sideHue)
				for j=-1,1 do
					rib(upright*CF(.39*j,6.12,-.109),.115,4.97,.16,if j==0 then glow else sideHue)
				end
			end
			for _,side in {-1,1} do
				terrace((48+side*5.8)*t,48*s,1.6,9.62,5.7)
				trim((48+side*5.8)*t,6.1,45.12*s,1.48,5.6,.09,bronze,metal)
			end
			terrace(48*t,53.8*s,5,9.62,1.6)
			block(48*t,11.24,53.8*s,5,1.88,1.6,pearl)
		end
	end

	-- Four outer courtyards, connected by two-level routes along each cardinal axis.
	for _,s in {-1,1} do
		-- Twin sweeping walls face one another across a jump lane.
		local axis=if s==1 then 0 else pi
		arc(0,32*s,12,axis-1.17,2.34,14,0,7.3)
		arc(0,32*s,17.4,axis-.94,1.88,12,0,4.2)
		arc(20*s,0,14.4,axis+pi/2-.88,1.76,12,0,8.2)
		deck(43*s,5,0,8,26)
		for _,t in {-1,1} do
			terrace(43*s,10*t,6,5,3.4,.68)
			rampBetween(V(43*s,0,26.65*t),V(43*s,5,13*t),5.6)
			terrace(37*s,16*t,2.2,9.32,12)
			trim(35.85*s,6.2,16*t,.11,2.3,11.8,copper,metal)
			trim(35.78*s,7.38,16*t,.08,.085,11.68,glow,neon)
			terrace(52*s,14*t,4.8,6,9)
			local viaduct=CF(52*s,0,18.5*t)*A(0,if t==1 then pi else 0,0)
			local hue=district(s,0)
			sign(viaduct*CF(0,3.38,-.035),4.16,1.62,hue,if s==1 then "02" else "04",if s==1 then "TIDE" else "IRIS")
			for _,k in {-1,1} do
				rib(viaduct*CF(2.2*k,3,-.05),.13,5.2,.15,ink)
			end
			rib(viaduct*CF(0,4.38,-.075),4.28,.19,.22,hue)
			if s>0 then
				local spout=part(viaduct*CF(0,2.48,-.152),V(3.55,.18,.38),steel,false,metal,"SpillLip")
				part(viaduct*CF(0,.084,-.56),V(4.14,.168,1.11),alloy,false,smooth,"Catch")
				part(viaduct*CF(0,.18,-.56),V(3.99,.038,.96),pool,false,smooth,"Weir")
				if not server then stream(spout,V(0,-.09,-.1),V(0,-2.31,-.42),2.44,t<0,false) end
				for j=-1,1,2 do
					part(CF(39.93,2.36,10*t+j*1.05),V(.16,3.26,.72),jade,false,metal,"Fin")
				end
			else
				for j=-2,2 do
					rib(viaduct*CF(j*.66,1.53,-.067)*A(0,0,-.57),.32,1.12,.13,if j%2==0 then hue else rgb(145,140,188))
				end
				for j=-1,1 do
					part(CF(-35.848,3.08,16*t+j*2.35)*A(.62,0,0),V(.069,4.52,.84),if j==0 then carbon else indigo,false,metal,"Slash")
				end
			end
			crate(43*s,5,6.8*t)
			table.insert(room.spawns,V(54*s,room.y+1.05,23*t))

			local a=math.atan2(s,t)
			arc(29*s,29*t,13,a-.86,1.72,11,0,if s==t then 6.4 else 9.2)
			arc(29*s,29*t,18.3,a-.72,1.44,10,0,5.2)
			-- A high pavilion and an open underpass reached from the inner court.
			local h=if s==t then 8 else 6
			terrace(28*s,34*t,6,h/2,7)
			local landing=CF(28*s,0,34*t)*A(0,-s*pi/2,0)
			sign(landing*CF(0,h*.29,-3.03),4.54,1.07,ink,"↑","SKY WALK")
			for _,edge in {-1,1} do
				rib(landing*CF(edge*3.18,h*.25,-3.045),.28,h/2-.16,.13,district(s,0))
			end
			rampBetween(V(28*s,0,21.1*t),V(28*s,h/2,30.5*t),4.6)
			rampBetween(V(25*s,h/2,34*t),V(18.5*s,h,34*t),4.6)
			deck(15*s,h,40*t,7,17)
			rampBetween(V(15.1*s,h,31.5*t),V(15.1*s,9,21.83*t),2.86)
			terrace(15*s,46*t,5,h,3.6,.68)
			terrace(17.7*s,34*t,1.6,h-.68,3.6)
			terrace(12.4*s,39*t,1.4,h-.68,4)
			block(12.4*s,h+1.5,39*t,1.4,3,4,stone)
			trim(13.13*s,h+1.6,39*t,.084,1.6,3.9,copper,metal)
			crate(29*s,h/2,36*t)
			crate(16.7*s,h,44*t)
			-- Roof garden and offset corner gates.
			terrace(48*s,48*t,7,3.2,7)
			trim(48*s,3.23,48*t,6.9,.06,6.9,moss)
			tree(48*s,3.28,48*t,.94)
			terrace(55.4*s,36*t,7.8,5.4,2.2)
			for _,k in {-1,1} do
				local door=CF(55.4*s,0,36*t+1.1*k)*A(0,if k==1 then pi else 0,0)
				rib(door*CF(0,3.25,-.029),7.71,1.62,.087,district(s,0))
				rib(door*CF(0,4.24,-.05),7.75,.19,.15,ink)
				for j=-1,1 do
					rib(door*CF(2.94*s+j*.29,3.21,-.087)*A(0,0,.26),.125,1.21,.06,cap)
				end
			end
			terrace(36*s,55.4*t,2.2,5.4,7.8)
			for _,k in {-1,1} do
				local wing=CF(36*s,0,55.4*t)*A(0,k*pi/2,0)
				rib(wing*CF(0,3.17,-1.125),7.68,1.34,.09,district(0,t))
				rib(wing*CF(0,4.05,-1.14),7.74,.13,.135,ink)
			end
			terrace(26*s,49*t,9,3.2,3.4)
			local screen=CF(26*s,0,49*t)*A(0,if t==1 then pi else 0,0)
			local dye=district(0,t)
			rib(screen*CF(0,2.77,-1.747),8.94,.18,.118,dye)
			rib(screen*CF(0,1.58,-1.738),8.92,1.87,.094,ink)
			rib(screen*CF(-3.42,1.58,-1.809),1.81,1.78,.065,dye)
			crest(screen*CF(-3.42,1.58,-1.847),cap)
			sign(screen*CF(.11,1.58,-1.815),4.37,1.29,ink,if t==1 then "01" else "03",if t==1 then "TORII" else "SUNRISE")
			for j=0,2 do
				rib(screen*CF(2.93+j*.39,1.58,-1.817)*A(0,0,.32),.15,1.18,.086,dye)
			end
			local lane=CF(26*s,0,51.25*t)
			rib(lane,8.9,.034,.095,dye)
			rib(lane*CF(0,0,.23*t),8.8,.032,.054,cap)
			local loft=CF(15*s,0,47.8*t)*A(0,if t==1 then pi else 0,0)
			rib(loft*CF(0,h-1.42,-.038),4.94,.72,.089,dye)
			sign(loft*CF(0,2.83,-.032),3.94,1.49,district(s,0),if s==1 then "02" else "04","SKY WALK")
			for _,k in {-1,1} do
				rib(loft*CF(2.23*k,h/2,-.066),.17,h-1.49,.19,ink)
			end
			crate(50*s,0,39*t)
			table.insert(room.spawns,V(53*s,room.y+1.05,52*t))
			table.insert(room.spawns,V(24*s,room.y+1.05,54*t))
		end
		terrace(43*s,0,2.4,4.32,4.3)
		block(43*s,6,0,2.4,2,4.3,stone)
		for _,side in {-1,1} do
			local core=CF(43*s,0,0)*A(0,side*pi/2,0)
			sign(core*CF(0,2.61,-1.23),3.66,1.33,district(s,0),if s==1 then "02" else "04",if s==1 then "TIDE" else "IRIS")
		end
		terrace(54*s,0,4.6,3.8,8)
		tree(54*s,3.8,0,1.08)
		terrace(0,55*s,12,3,3.4)
		crate(3*s,0,51.7*s)
		table.insert(room.spawns,V(8*s,room.y+1.05,55*s))
	end
	-- Shallow reflecting rills sit inside the toe of the wall. Keep the low
	-- foliage below knee height and leave the full wall available to runners.
	if not server then
		local function bed(base,length,phase)
			part(base*CF(0,.035,0),V(length,.07,1.22),steel,false,metal,"Drain")
			part(base*CF(0,.075,0),V(length-.12,.04,1.05),rgb(72,134,144),false,smooth,"Rill")
			local sheet=part(base*CF(0,.111,0),V(length-.16,.032,1.02),rgb(105,187,181),false,Enum.Material.Glass,"Sheen")
			sheet.Transparency=.34
			sheet.Reflectance=.1
			for i=1,5 do
				part(base*CF(length/2-.16-i*.138,.103,0),V(.059,.071,1.12),carbon,false,metal,"Grille")
			end
			local patch=base*CF(-length*.27,.163,0)
			part(patch,V(length*.39,.068,1.11),moss,false,Enum.Material.Grass,"Turf")
			for i=0,6 do
				local wave=sin(i*4.3+phase)
				local pt=ground((patch*CF((i-3)*length*.047,.07,.29*wave)).Position)
				local stoneBed=i%4==0
				local size=.96+wave*.28
				local tuft=orb(CF(pt)*A(.42,i,.41),V(size,.38+wave*.16,.51),
					if stoneBed then ash else leaf:Lerp(moss,.45+.37*wave),if stoneBed then Enum.Material.Slate else Enum.Material.Grass)
				if tuft and i==1 then tuft.Name="Frond" end
				if i==3 or i==5 then
					for j=-1,1 do
						place(CF(pt+V(j*.135,.16+wave*.07,.08*cos(j*3)))*A(.14,j,.3),V(.17,.09,.18),petals[3+math.abs(j)],false,smooth,"Bud","WedgePart")
					end
				end
			end
		end
		local function spray(at,hue,seed)
			for i=0,3 do
				local a=seed+i*2.4
				local len=.42+.17*sin(a*3)
				local tf=at*A(0,a,0)*A(.52+.21*cos(a),0,0)*CF(0,0,-len*.44)
				local blade=place(tf,V(.145,.065,len),if i==0 then hue else leaf:Lerp(moss,.28*i),false,smooth,"Leaf","WedgePart")
				if i==0 and seed%2==0 then blade.Name="Frond" end
			end
		end
		for _,s in {-1,1} do
			local tone=if s==1 then rgb(236,245,222) else rgb(182,143,249)
			bed(CF(s*46.78,0,9.3)*A(0,pi/2,0),5.6,s+2)
			bed(CF(s*21.5,0,-24.76),7.28,3*s)
			for i=-1,1 do
				local a=CF(ground(V(s*51+i*1.14,.11,19.96)))
				spray(a,tone,3+i)
				orb(a*CF(.28,.019,.08)*A(.27,i,.18),V(.6,.35,.47),ash,Enum.Material.Slate)
				local b=CF(ground(V(21.5*s+i*1.8,4.76,-27.65)))
				spray(b,rgb(255,209,71),i+4)
				for j=-1,1 do
					orb(b*CF(.18*j,.16,.17*cos(j*4)),V(.16,.18,.2),if j==1 then shell else glow,smooth)
				end
			end
			for i=-1,1 do
				local anchor=CF(ground(V(10*s,.17,i*2.42)))
				spray(anchor,if s==1 then leaf else rgb(143,125,184),i+7)
			end
		end
		for i=0,3 do
			local at=A(0,pi*i/2,0)
			local badge=district(at.ZVector.X,at.ZVector.Z)
			for _,s in {-1,1} do
				part(at*CF(s*.345,.009,5.24)*A(0,.52*s,0),V(.65,.018,.116),badge,false,metal,"Compass")
			end
			local root=at*CF(0,2.29,1.66)
			spray(CF(ground(root.Position)),petals[3],i)
		end
		for _,s in {-1,1} do
			bed(CF(s*10.02,0,0)*A(0,s*pi/2,0),10.4,s)
			bed(CF(s*21.5,0,24.83)*A(0,if s==1 then pi else 0,0),7.28,s+2)
			bed(CF(s*7,0,58.62),9,s+4)
			for i=1,3 do
				local cf=CF(s*(4.4+i*1.72),.024,23.13)
				part(cf,V(1.7,.048,1.05),if i==2 then moss else leaf,false,Enum.Material.Grass,"Garden")
				for j=1,2 do
					orb(CF(ground(cf.Position)+V(.43*j-.61,.063,sin(j*i)*.24)),V(.98,.29+j*.082,1.1),if i==j then ash else moss:Lerp(leaf,.34*j),Enum.Material.Grass)
				end
			end
			local at=CF(0,0,0)*A(0,if s==1 then 0 else pi,0)
			for i=0,4 do
				local bank=at*A(0,-.86+i*.194,0)*CF(0,.026,7.56)
				part(bank,V(1.35,.052,1.08),leaf:Lerp(moss,.08*i),false,Enum.Material.Grass,"Verge")
				orb(CF(ground(bank.Position))*A(.1,i,.15),V(1.55,.47+.17*sin(i),1.07),moss:Lerp(leaf,.71),Enum.Material.Grass)
			end
			local roof=CF(s*12,9,16.98)
			part(roof*CF(-2.26*s,.022,0),V(.51,.044,8.85),leaf,false,Enum.Material.Grass,"GreenRoof")
			for i=1,4 do
				local tuft=ground(V(s*9.74,9.045,12.86+i*.91))
				orb(CF(tuft)*A(0,i*.16,0),V(.76,.42,.98),moss:Lerp(leaf,.17*i),Enum.Material.Grass)
			end
			-- Water steps at the outer edge of the runway, clear of the takeoff.
			local sill=CF(21*s,0,20.56)
			part(sill*CF(-4.64*s,3.29,-.48),V(.64,.14,1.52),steel,false,metal,"Outlet")
			part(sill*CF(0,.039,0),V(10,.078,1.36),carbon,false,metal,"Sluice")
			part(sill*CF(0,.079,0),V(9.86,.046,1.2),pool,false,smooth,"Channel")
			for i=1,3 do
				local jet=part(sill*CF(-s*(4.48+i*.09),1.68,-.32+i*.17),V(.074,3.18,.16),foam,false,Enum.Material.Glass,"Spring")
				jet.Transparency=.31
			end
			local patch=CF(s*4.74,0,34)
			bed(patch*A(0,s*pi/2,0),7.8,2*s)
		end
		for i=1,7 do
			local angle=i*.12-.41
			local at=CF(0,0,32)*A(0,angle,0)*CF(0,.026,10.81)
			part(at,V(1.22,.052,.86),leaf:Lerp(moss,i*.08),false,Enum.Material.Grass,"Verge")
			orb(CF(ground(at.Position))*A(.1,angle,.15),V(1.56,.36+.17*sin(i),.91),moss:Lerp(leaf,.65),Enum.Material.Grass)
		end
	end

	-- Central pool and tree.
	-- One circular water surface and one drum cover the original collision facets.
	for i=0,15 do
		local cf=A(0,pi*i/8,0)
		local at=cf*CF(0,1.1,2.28)
		world:add(origin*(at.Rotation+ground(at.Position)),ground(V(1.08,2.2,.67)))
	end
	world:add(origin*CF(0,1.1,0),ground(V(3.94,2.2,3.94)))
	local function disc(y,h,r,color,material)
		if server then return end
		local d=place(CF(0,y,0)*A(0,0,pi/2),V(h,2*r*SCALE,2*r*SCALE),color,false,material,"Basin")
		d.Shape=Enum.PartType.Cylinder
		return d
	end
	-- The continuous physics floor covers a recessed twelve-centimetre pool.
	disc(-.101,.026,4.79,carbon,metal)
	disc(-.080,.016,4.54,rgb(62,125,137),smooth)
	disc(-.064,.016,4.18,rgb(73,154,158),smooth)
	disc(-.048,.016,3.54,rgb(62,138,143),smooth)
	local surface=disc(.007,.088,4.51,rgb(93,182,178),Enum.Material.Glass)
	if surface then
		surface.Transparency=.37
		surface.Reflectance=.09
		for _,s in {-1,1} do
			local root=A(0,if s==1 then 0 else pi,0)
			for i=1,6 do
				local t=i*.18-.73
				local at=root*A(0,t,0)*CF(0,.068,2.95*SCALE)
				local stone=i%3==1
				orb(at*A(.11,i,.27),V(.98,.34+.12*cos(i),.82),if stone then ash else leaf:Lerp(moss,.45+.37*cos(i)),if stone then Enum.Material.Slate else Enum.Material.Grass)
			end
			local edge=root*CF(0,0,5.64*SCALE)
			for j=-1,1 do
				orb(edge*CF(j*1.1,.052,0)*A(.08,j,.09),V(1.6,.41,.8),if j==1 then moss else leaf,Enum.Material.Grass)
			end
		end
		for j=0,23 do
			local a=j*pi/12
			local cf=A(0,a,0)
			local mid=cf*CF(0,.003,4.65*SCALE)
			local half=4.51*SCALE*math.tan(pi/24)
			local wing=.28*SCALE*math.tan(pi/24)
			local tone=if j%3==0 then steel else ivory
			place(mid,V(half*2,.124,.28*SCALE),tone,false,smooth,"RimBlock")
			for _,side in {-1,1} do
				local at=mid*CF(side*(half+wing*.5),0,0)*A(0,0,-side*pi/2)
				place(at,V(.124,wing,.28*SCALE),tone,false,smooth,"RimBlock","WedgePart")
			end
			local d=3.45+.53*sin(j*4.72)
			local glint=part(cf*CF(0,.067,d),V(.2+.12*cos(a*7),.007,.036),foam,false,smooth,"Ripple")
			glint.Transparency=.43
			if j%4==0 then glint.Name="WaterMotion" end
		end
	end
	disc(.196,.364,2.67,steel,metal)
	disc(.473,.19,2.62,cedar,wood)
	disc(1.09,1.044,2.58,shell,Enum.Material.Limestone)
	disc(1.729,.234,2.59,carbon,metal)
	disc(1.816,.04,2.605,foam,neon)
	disc(2.023,.354,2.65,ivory,Enum.Material.Limestone)
	disc(2.215,.03,2.43,rgb(82,154,79),Enum.Material.Grass)
	if not server then
		for j=0,15 do
			local angle=j*2.39996
			local d=3.12+(j%8)*.162
			part(CF(cos(angle)*d,.083,sin(angle)*d)*A(0,angle,0),V(.106,.012,.057),petals[2+j%3],false,smooth,"Petal")
			local base=A(0,angle,0)*CF(0,2.23,2.24+.32*sin(j*4))
			orb(base*A(.14,0,.24),V(1.42,.51+.33*cos(j),.92),if j%4==0 then ash else leaf:Lerp(moss,j%3*.37),Enum.Material.Grass)
			if j%2==0 then
				for f=-1,1 do
					place(base*CF(f*.16,.22+.06*cos(j+f),.14)*A(.14,f,.31),V(.18,.09,.19),petals[3+math.abs(f)],false,smooth,"Bud","WedgePart")
				end
			end
		end
		-- Small windborne clusters stay above head height.
		for i=1,12 do
			local a=i*2.4
			local petal=place(CF(cos(a)*(3+i%3),3.3+i%5*.6,sin(a)*3.9)*A(a,.3,a),V(.14,.042,.076),petals[2+i%3],false,smooth,"Drift","WedgePart")
			petal.Name="Drift"
		end
	end
	tree(0,2.27,0,1.62)
	for i=1,2 do
		light(trim(2.59*cos(i*pi),1.72,0,.045,.08,.14,foam,neon))
	end
	for i,pos in room.spawns do room.spawns[i]=ground(pos) end
	if crates then
		for _,pad in pads do addCrate(pad) end
	end
	if server then return end
	-- Columnar basalt at the ends of the galleries. All four outcrops
	-- sit beyond the collision perimeter, below the floating gardens.
	for _,sx in {-1,1} do
		for _,sz in {-1,1} do
			local ridge=CF(68*SCALE*sx,0,45*SCALE*sz)
			local cool=rgb(113,131,144):Lerp(if sx==1 then jade else indigo,.13)
			for i,h in {9.7,12.5,17.4,15.2,19.1,13.3,10.6} do
				local top=h+sin(i*sz+sx)*1.3
				local depth=4+.21*i
				local cf=ridge*CF(cos(i*2.7)*1.7,(top-depth)*.5,(i-4)*3.15*sz)*A(0,.27*i,0)
				local tint=cool:Lerp(shell,.08+.04*(i%4))
				place(cf,V(5.2,top+depth,4.35),tint,false,Enum.Material.Basalt,"Basalt")
				if i%2==1 then
					place(cf*CF(-2.8*sx,-2.36,.63)*A(0,.52,0),V(2.94,top+depth,2.7),tint:Lerp(ash,.37),false,Enum.Material.Basalt,"Basalt")
				end
			end
		end
	end
	-- Landmarks sit above the active sight lines. Dimensions below are
	-- already in movement metres to keep circular profiles circular.
	do
		local tide=CF(64,20,0)*A(0,pi/2,0)
		for j=0,3 do
			local angle=.18+pi*j/2
			local span=pi/2-.24
			arch(tide,10.6,1.26,2.52,angle,span,8,ivory,smooth)
			arch(tide,9.73,.48,2.08,angle,span,8,steel,metal)
			arch(tide,9.01,.96,2.31,angle,span,8,rgb(68,160,169),smooth)
			local lock=place(tide*A(0,0,angle)*CF(0,9.83,0),V(.18,2.95,2.79),steel,false,metal,"Coupler")
			stream(lock,V(.09,0,0),V(2.42,-.28,0),1.31,j%2==0,false)
			local fin=tide*A(0,0,angle+.22)
			place(fin*CF(0,11.76,0),V(2.98,.49,1.81),jade,false,metal,"Hydrofin")
		end
		for _,s in {-1,1} do
			local lock=place(tide*CF(s*9.58,0,-.55),V(1.82,.48,2.03),jade,false,metal,"Spout")
			stream(lock,V(0,-.24,0),V(s*1.1,-15,0),1.48,s==1,true)
		end
	end
	do
		local north=CF(0,19,-49)
		local orange=rgb(248,105,29)
		for j=0,5 do
			local angle=j*pi/3
			arch(north,7.98,1.09,1.72,angle+.056,.934,5,saffron,smooth)
			arch(north,6.99,.89,1.23,angle+.056,.934,5,steel,metal)
			arch(north,4.92,1.2,1.96,angle-.34,.94,5,orange,metal)
			local ray=north*A(0,0,angle)
			place(ray*CF(0,6,0),V(.56,.82,1.42),alloy,false,metal,"Hub")
			place(ray*CF(0,10.36,0),V(1.03,3.33,1.55),shell,false,smooth,"Collector")
			place(ray*CF(0,10.28,.82),V(.45,2.69,.09),saffron,false,metal,"Cell")
			for i=1,2 do
				place(ray*A(0,0,i*pi/9)*CF(0,9.82,0),V(.48,1.95,1.21),saffron,false,smooth,"Ray")
			end
		end
		for _,d in {{3.79,1.25,steel},{3.26,1.62,ivory},{2.91,1.83,saffron},{1.17,2.04,rgb(255,215,119)}} do
			local p=place(north*A(0,pi/2,0),V(d[2],d[1]*2,d[1]*2),d[3],false,smooth,"SolarDisc")
			p.Shape=Enum.PartType.Cylinder
		end
	end
	do
		local core=CF(-64,20,0)*A(0,-pi/2,0)
		for layer=1,3 do
			local r=12.4-layer*2.7
			local frame=core*A(.13*layer-.19,(layer-2)*.34,({pi*.25,.09,-.53})[layer])
			for i=0,3 do
				local axis=frame*A(0,0,i*pi/2)*CF(0,r,0)
				local tint=if layer==1 then indigo elseif layer==2 then ivory else rgb(144,135,194)
				place(axis*CF(-.45,0,0),V(r*2-2.22,1.08,1.55),tint,false,smooth,"Fold")
				place(axis*CF(.28,-.73,0),V(r*1.59,.38,1.28),steel,false,metal,"Facet")
				place(axis*CF(r-.41,0,0)*A(0,pi/2,0),V(1.44,.95,1.47),tint,false,metal,"Shards","WedgePart")
			end
		end
		place(core*A(.61,.74,.46),V(3.43,3.43,3.43),indigo,false,metal,"Nucleus")
		for i=1,13 do
			local d=.24+i%4*.19
			place(core*A(0,0,i*2.4)*CF(0,12+i%5,cos(i)*1.8)*A(.16,i,.62),V(d,d,d),
				if i%2==1 then ivory else indigo,false,smooth,if i%3==0 then "Suspended" else "Pixel")
		end
	end
	-- Silhouette LOD: forked trunks and irregular sprays at the horizon.
	local function distantTree(at,scale,seed)
		plant("Horizon",at*A(0,seed*2.4,0),V(scale,scale,scale))
	end
	for i=0,15 do
		local axis=A(0,i*pi/8,0)
		local ridge=axis*CF(0,-29+8*sin(i*3),123+11*cos(i))
		orb(ridge*A(.08,i,.06),V(69+15*cos(i),12+5*sin(i),58),rgb(228,239,250),smooth).Name=if i%4==0 then "CloudDrift" else "Mist"
		orb(axis*CF(23,-51+6*sin(i),94),V(94,16,101),rgb(192,219,240),smooth).Name="Mist"
		local far=axis*CF(0,0,196+24*cos(i*5))
		if i%4~=1 then
			local h=43+18*cos(i*1.87)
			local gap=if i%3==0 then 8 else 4
			local blue=rgb(164,193,215)
			local chalk=rgb(200,218,234)
			place(far*CF(0,h-90,0),V(22,88,26),blue,false,smooth,"Plinth")
			place(far*CF(0,h-23+gap*.5,2),V(17,46-gap,20),blue,false,smooth,"Spire")
			for _,side in {-1,1} do
				local fall=if side==1 then 0 else i%4*3
				place(far*CF(8.7*side,h-23+gap*.5-fall*.5,-11),V(4,46-gap-fall,6),chalk,false,smooth,"Fin")
			end
			place(far*CF(-2,h-10-gap,-9),V(7,19,2),rgb(132,166,193),false,metal,"Recess")
			place(far*CF(0,h-45,0),V(27,2,30),chalk,false,smooth,"Collar")
			place(far*CF(0,h+1.36,0),V(26,2.72,31),rgb(126,161,191),false,metal,"ShadowLine")
			place(far*CF(-3,h+7,2),V(17,8.56,22),rgb(208,228,240),false,smooth,"Crown")
			place(far*CF(14,h-34,0),V(6,61,17),rgb(155,191,218),false,metal,"Buttress")
			if i%3==0 then place(far*CF(-31,h-11,0),V(41,4,12),alloy,false,smooth,"Skyway") end
		end
		local base=axis*CF(0,17+10*sin(i*2.6),118+6*cos(i))
		local kind=i%6
		if kind==0 or kind==5 then
			local garden=place(base,V(22,2.2,15),shell,false,smooth,"Garden")
			place(base*CF(0,-2.16,0),V(19,2.12,12),steel,false,metal,"Keel")
			place(base*CF(0,1.25,0),V(21,.3,14),leaf,false,Enum.Material.Grass,"Meadow")
			distantTree(base*CF(-5,1.4,1),1.46,i)
			place(base*CF(3,1.43,-1),V(3.6,.08,13.16),pool,false,smooth,"Spring")
			stream(garden,V(3,1.45,-7.59),V(6,-51,-13),3.6,i==6,true)
			if i==6 then
				place(base*CF(5,-3.38,1),V(8,.32,9),moss,false,smooth,"Inversion")
				distantTree(base*CF(5,-3.54,1)*A(0,0,pi),1.25,8)
			end
			if kind==5 then
				place(base*CF(15,-3,3),V(11,2,11),alloy,false,smooth,"Wing")
				place(base*CF(15,-1.92,3),V(10,.16,10),moss,false,Enum.Material.Grass,"Lawn")
				distantTree(base*CF(15,-1.84,3),.95,i+2)
			end
		elseif kind==1 then
			for j=-3,3 do
				local slab=base*CF(4.5*j,-j*.7,2*sin(j))*A(0,.035*j,-.06*j)
				place(slab,V(3.94,1.42,16-2*math.abs(j)),ivory,false,smooth,"DriftPlate")
				place(slab*CF(0,-1,0),V(3.48,.58,9),steel,false,metal,"Socket")
				place(slab*CF(0,2.41+j*.3,3),V(1.42,1.42,1.42),alloy,false,smooth,"Pixel")
			end
		elseif kind==2 then
			place(base*CF(0,-36,0),V(14,72,16),alloy,false,smooth,"Tower")
			for j=0,2 do
				place(base*CF(0,-14*j,0),V(21+j*2,2.45,22),ivory,false,smooth,"Terrace")
				place(base*CF(0,-14*j-1.94,0),V(19+j*2,1.43,20),steel,false,metal,"Reveal")
			end
		elseif kind==3 then
			for j=1,2 do
				local frame=base*A(.21*j,.37*j,j*.69)
				for k=0,3 do
					place(frame*A(0,0,k*pi/2)*CF(0,j*7,0),V(13*j-2,1.6,2.7),if j==1 then alloy else ivory,false,metal,"Fold")
				end
			end
		else
			local head=place(base,V(21,2.4,12),ivory,false,smooth,"Span")
			place(base*CF(0,1.26,0),V(20,.12,11),leaf,false,Enum.Material.Grass,"Bank")
			place(base*CF(23,-4,0)*A(0,0,-.17),V(16,2,12),alloy,false,metal,"BrokenSpan")
			stream(head,V(9,1.24,-6.12),V(10,-10,-8),2.7,true,true)
			stream(head,V(10,-13,-8),V(13,-43,-11),2.1,false,true)
		end
	end
	-- Animate a bounded set of purely decorative parts only while BLOOM is shown.
	-- Parent transitions stop the interpolators before another arena becomes active.
	finishFlora()
	if workspace and TweenInfo then
		local motion={
			Drift={7,V(.46,-2.14,.32)}, WaterMotion={3,V(.09,0,.06)},
			Suspended={6,V(0,.23,0)}, CloudDrift={45,V(7,0,2)},
			Upstream={2.2,V(0,1.42,0)}, Downstream={1.7,V(0,-1.65,0)},
			Frond={5,V(.041,0,0)},
		}
		local service=game:GetService("TweenService")
		local tweens={}
		for _,p in room.model:GetDescendants() do
			local m=motion[p.Name]
			if m and p:IsA("BasePart") then
				local fall=p.Name=="Drift" or p.Name=="Upstream" or p.Name=="Downstream"
				local duration=m[1]*(1+(#tweens%7)*.09)
				local info=TweenInfo.new(duration,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,not fall)
				local goal={CFrame=p.CFrame+(p:GetAttribute("Flow") or m[2])*M.S}
				if fall then goal.Transparency=1 end
				table.insert(tweens,service:Create(p,info,goal))
			end
		end
		local function refresh()
			for _,t in tweens do
				if room.model.Parent then t:Play() else t:Pause() end
			end
		end
		room.model:GetPropertyChangedSignal("Parent"):Connect(refresh)
		if room.model.Parent then refresh() end
	end
end
