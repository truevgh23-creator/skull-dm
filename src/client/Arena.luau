local Rules = require(script.Parent.Rules)
local TARGET_HP = Rules.MAX_HP + Rules.MAX_SHIELD
local M=require(script.Parent.Mathx)
local V=Vector3.new
local Sirocco = require(script.Parent.Sirocco)
local Bloom = require(script.Parent.Bloom)
local R={names={"CITY","FREIGHT","REACTOR","BLOOM","SIROCCO"}, RANGE=6, SIROCCO=5, BLOOM=4}
local rgb=Color3.fromRGB
function R.build(world,crates)
	world.rooms={}
	for i=2,R.RANGE do
		local y=(i-1)*100
		local model=Instance.new("Model")
		model.Name=R.names[i] or "FIRING RANGE"
		local room={model=model,spawns={},y=y,targets={}}
		world.rooms[i]=room
		if i==R.BLOOM then
			Bloom(world,room,crates)
			continue
		end
		local base=rgb(39,44,55)
		local light=rgb(138,151,162)
		local accent=if i==2 then rgb(244,111,46) elseif i==3 then rgb(39,206,190) else rgb(255,182,40)
		local function box(x,h,z,w,t,d,color,decor)
			local pos=V(x,y+h,z)
			local s=V(w,t,d)
			if not decor then world:add(CFrame.new(pos),s) end
			if game:GetService("RunService"):IsServer() then return end
			local p=Instance.new("Part")
			p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
			p.Size=s*M.S p.CFrame=CFrame.new(pos*M.S) p.Color=color
			p.Material=if decor and i~=R.RANGE then Enum.Material.Neon else Enum.Material.SmoothPlastic
			p.Parent=model
			return p
		end
		if i==R.SIROCCO then
			Sirocco(world,room)
			continue
		end
		if i~=R.RANGE then
			local b=31
			box(0,-.5,0,b*2+2,1,b*2+2,light)
			box(0,14,0,b*2+2,1,b*2+2,base)
			for _,k in {-1,1} do
				box(b*k,7,0,1,14,b*2,base)
				box(0,7,b*k,b*2+1,14,1,base)
				box((b-.53)*k,3,0,.045,.18,b*2,accent,true)
				box(0,3,(b-.53)*k,b*2,.18,.045,accent,true)
				for _,a in {-1,1} do
					table.insert(room.spawns,V(k*(b-4),y+1.05,a*(b-4)))
				end
			end
			for x=-b+3,b-3,6 do
				box(x,13.43,0,.28,.08,b*1.94,rgb(224,239,255),true)
				box(x,.014,0,.055,.02,b*1.9,base,true)
			end
		end
		if i==2 then
			for r=-2,2 do
				for z=-2,2 do
					if (z+r)%2~=0 then continue end
					local h=if r==0 then 2.4 else 3.4
					local w,d=if z==0 then 4 else 10,if z==0 then 10 else 4
					box(r*10,h/2,z*10,w,h,d,if r%2==0 then accent else rgb(44,91,126))
					for side=-1,1,2 do
						for a=-w/2+.5,w/2-.4,.8 do box(r*10+a,h/2,z*10+side*(d/2+.04),.07,h-.2,.09,base,true) end
					end
				end
			end
		elseif i==3 then
			box(0,2,0,8,4,8,base)
			box(0,7,0,3,10,3,accent)
			for _,k in {-1,1} do
				for _,a in {-1,1} do
					box(13*k,1.3,13*a,7,2.6,7,base)
					box(13*k,2.62,13*a,6.8,.04,6.8,accent,true)
					box(20*k,2,6*a,2,4,7,base)
					box(5*k,1,21*a,7,2,2,base)
				end
				for n=1,8 do box(0,n*.25,k*(12.5-n),6,n*.5,1,base) end
			end
		else
			-- Interior spans x +/-14, z -55 to 12. The last row is at z -52.
			local white, steel, rubber = rgb(255,255,255), rgb(77,88,102), rgb(29,34,41)
			box(0,-.5,-21.5,29,1,68,rgb(103,112,123))
			box(0,8.25,-21.5,29,.5,68,steel)
			for _,side in {-1,1} do
				box(14.25*side,4,-21.5,.5,8,67,base)
				box(0,4,-21.5+33.75*side,29,8,.5,steel)
				box(13.96*side,.22,-21.5,.08,.44,67,rubber,true)
				box(7*side,7.94,-21.5,.62,.12,65,white,true)
				table.insert(room.spawns,V(4*side,y+1.05,8))
			end
			for z=-51,9,10 do
				box(0,7.74,z,28,.26,.3,base,true)
			end
			for x=-12,12,3 do
				box(x,3,-54.93,2.95,6,.14,rubber,true)
			end
			box(0,.009,7,27.8,.018,.11,white,true)
			-- Cabinet, recessed drawer faces, pulls, work mat and a parts tray.
			box(-2,.53,8,1.3,1.06,2.4,base)
			box(-2,1.11,8,1.42,.10,2.52,rgb(164,117,77),true)
			box(-2,1.17,8,1.16,.02,2.25,rubber,true)
			for _,side in {-1,1} do
				for j=0,2 do
					local h=.23+.31*j
					box(-1.33,h,8+side*.85,.04,.28,.62,steel,true)
					box(-1.29,h+.055,8+side*.85,.04,.035,.28,light,true)
				end
				box(-2,1.245,8+side*.55,.84,.13,.105,steel,true)
				box(-2.2,1.245,8+side*.55+.145,.13,.13,.19,base,true)
				box(-1.52,1.245,8+side*.55,.12,.07,.07,light,true)
			end
			box(-2.4,1.21,8,.24,.06,.64,steel,true)
			for n=-2,2 do box(-2.4,1.27,8+n*.1,.14,.06,.06,rgb(204,158,78),true) end
			local function sign(part,side,text)
				if not part then return end
				local face=Instance.new("SurfaceGui")
				part.Material=Enum.Material.SmoothPlastic
				face.Face=side
				face.CanvasSize=Vector2.new(420,104)
				face.LightInfluence=0
				local label=Instance.new("TextLabel")
				label.Size=UDim2.fromScale(1,1)
				label.Text=text
				label.TextColor3=white
				label.BackgroundTransparency=1
				label.Font=Enum.Font.GothamBold
				label.TextSize=65
				label.Parent=face
				face.Parent=part
			end
			sign(box(-1.33,.63,8,.04,.42,1.03,rubber,true),Enum.NormalId.Right,"WORKBENCH")
			for _,side in {-1,1} do
				for m=10,60,10 do
					local plaque=box(side*13.94,2.35,8-m,.12,.72,2.8,rubber,true)
					sign(plaque,if side<0 then Enum.NormalId.Right else Enum.NormalId.Left,m.." M")
					box(side*12.45,.009,8-m,2.9,.018,.11,white,true)
				end
			end
			for n,z in {-1,-4,-7,-12,-17,-22,-27,-32,-37,-42,-47,-52} do
				local x=({-6,6,-3,3,-10,10,-7,7,-4,4,-1,1})[n]
				box(x,.015,z,1.9,.03,1.25,white,true)
				local pos=V(x,y+1,z)
				local target={pos=pos,id=-n,hp=TARGET_HP,shield=0,flags=0,parts={},boxes={},dummy=true,present=true,dead=false}
				local function piece(dy,w,h,color,zone)
					local part=box(x,1+dy,z,w,h,.42,color,true)
					if part then table.insert(target.parts,part) end
					local hit=require(script.Parent.World).makeBox(CFrame.new(pos+V(0,dy,0)),V(w,h,.42))
					hit.zone=zone table.insert(target.boxes,hit)
				end
				piece(.68,.46,.46,white,"head") piece(-.02,.76,.92,base,"body") piece(-.72,.47,.54,base,"body")
				function target:take_damage(v)
					self.hp=math.max(0,self.hp-v)
					if self.hp==0 then
						for _,p in self.parts do p.Transparency=.9 end
						task.delay(1.2,function() self.hp=TARGET_HP for _,p in self.parts do p.Transparency=0 end end)
					end
				end
				table.insert(room.targets,target)
			end
		end
	end
end
-- Preserve the place's lighting and the user's bloom/shadow switches between arenas.
local savedLight
local skyClouds
local function bloomLight(enabled)
	if enabled == (savedLight ~= nil) then return end
	if not enabled then
		for obj,properties in savedLight do
			if obj.Parent then
				for key,value in properties do obj[key]=value end
			end
		end
		if skyClouds then skyClouds:Destroy() skyClouds=nil end
		savedLight=nil
		return
	end
	local light=game:GetService("Lighting")
	savedLight={}
	local function apply(obj,properties)
		if not obj then return end
		local original={}
		for key,value in properties do
			original[key]=obj[key]
			obj[key]=value
		end
		savedLight[obj]=original
	end
	apply(light:FindFirstChildOfClass("Sky"),{StarCount=0,SunAngularSize=9})
	if workspace and workspace.Terrain then
		local terrain=workspace.Terrain
		local clouds=terrain:FindFirstChildOfClass("Clouds")
		local cfg={Enabled=true,Cover=.34,Density=.48,Color=rgb(248,251,255)}
		if clouds then
			apply(clouds,cfg)
		else
			skyClouds=Instance.new("Clouds")
			for key,v in cfg do skyClouds[key]=v end
			skyClouds.Parent=terrain
		end
	end
	apply(light,{
		ClockTime=15.05, GeographicLatitude=30, Brightness=2.46, ExposureCompensation=-.26,
		Ambient=rgb(98,114,142), OutdoorAmbient=rgb(133,155,183),
		EnvironmentDiffuseScale=.49, EnvironmentSpecularScale=.29, ShadowSoftness=.27,
		ColorShift_Top=rgb(13,7,1), ColorShift_Bottom=rgb(2,4,9),
	})
	apply(light:FindFirstChildOfClass("ColorCorrectionEffect"),{
		Enabled=true, Brightness=.001, Contrast=.069, Saturation=.081, TintColor=rgb(255,251,249),
	})
	apply(light:FindFirstChildOfClass("Atmosphere"),{
		Density=.19, Offset=.07, Haze=.33, Glare=.026, Color=rgb(162,207,249), Decay=rgb(175,161,184),
	})
	apply(light:FindFirstChildOfClass("BloomEffect"),{Intensity=.055, Size=11, Threshold=1.35})
	apply(light:FindFirstChildOfClass("SunRaysEffect"),{Enabled=true, Intensity=.016, Spread=.65})
end

function R.show(world,n)
	if not game:GetService("RunService"):IsServer() then bloomLight(n==R.BLOOM) end
	-- Keep the city available for previews and the finale, outside the active scene.
	if world.city then world.city.Parent = if n==1 then workspace else nil end
	for id,room in world.rooms do room.model.Parent=if id==n then workspace else nil end
end
local UP = V(0,1,0)
local axes = {V(1,0,0),V(0,0,1)}

function R.throwOrigin(world,center,look)
	local chest = center + UP*.35
	local right = look:Cross(UP)
	if right.Magnitude > .001 then right = right.Unit end
	local hand = chest + look*.53 - right*.28 + UP*.14
	local hit = world:raycast(chest,hand)
	if hit then return chest:Lerp(hand,math.max(0,(hit.distance-.12)/(hand-chest).Magnitude)) end
	return hand
end

function R.advance(world,g)
	g.start = g.start or g.pos
	local dt=1/60
	g.vel-=V(0,10.5*dt,0)
	local nextPos=g.pos+g.vel*dt
	local hit=world:raycast(g.pos,nextPos)
	-- Reflect at the playable edge before a throw can fall into the void.
	for _,axis in axes do
		local after=nextPos:Dot(axis)
		if math.abs(after)>78.9 then
			local before=g.pos:Dot(axis)
			local sign=math.sign(after)
			if before*sign<=78.9 then
				local t=(78.9*sign-before)/(after-before)
				local at=g.pos:Lerp(nextPos,t)
				if not hit or (at-g.pos).Magnitude<hit.distance then
					hit={position=at,normal=-axis*sign,distance=(at-g.pos).Magnitude}
				end
			end
		end
	end
	if hit then
		local norm=hit.normal
		local dot=g.vel:Dot(norm)
		g.pos=hit.position+norm*.09
		if dot<0 then
			g.vel=(g.vel-norm*dot)*.82-norm*dot*.62
			if g.bounces==0 then g.first=g.pos end
			g.bounces+=1
			if g.bounces>=2 then return norm end
		end
	else g.pos=nextPos end
end
-- Position is the centre of the capsule. The other results describe the ground under it.
function R.landing(world,pos,normal,allowed)
	local offset = V(normal.X,0,normal.Z)*.49
	local function try(delta)
		local probe = pos + delta
		if math.abs(probe.X)>=79 or math.abs(probe.Z)>=79 then return end
		if delta.Magnitude>.001 and world:raycast(pos,probe) then return end
		local hit = world:raycast(probe,probe-UP*46)
		if not hit or hit.normal.Y<.68 or hit.position.Y< -10 then return end
		local center = hit.position + UP*(.57+.41/hit.normal.Y)
		if not world:fits(center,1.92,.41) then return end
		if allowed and not allowed(center) then return end
		return center,hit.position,hit.normal
	end
	local dst,at,n = try(offset)
	if dst then return dst,at,n end
	for _,radius in {.59,1.12,1.85,2.65,3.8} do
		for i=0,11 do
			local angle=i*math.pi/6
			dst,at,n=try(V(math.cos(angle)*radius,0,math.sin(angle)*radius))
			if dst then return dst,at,n end
		end
	end
end

function R.resolve(world,g,normal,origin,allowed)
	local function valid(p)
		return math.abs(p.Y-origin.Y)<45 and (not allowed or allowed(p))
	end
	local dst,at,n = R.landing(world,g.pos,normal or UP,valid)
	if dst then return dst,at,n end
	for _,point in {g.first or g.start,g.start,origin} do
		if point then
			dst,at,n=R.landing(world,point,UP,valid)
			if dst then return dst,at,n end
		end
	end
end
function R.blade(origin,look,center,reach,world)
	local side=Vector3.new(look.X,0,look.Z)
	if side.Magnitude<.01 then side=look else side=side.Unit end
	local hit=nil
	for _,dy in {.25,.63,-.23,-.61} do
		local point=center+V(0,dy,0)
		local v=point-origin
		local forward=v:Dot(side)
		local vertical=math.abs(v.Y-look.Y*math.max(0,forward))
		if forward>=-.1 and (v.Magnitude<.72 or v:Dot(side)>.42*Vector3.new(v.X,0,v.Z).Magnitude)
			and v.Magnitude<=reach+.31 and vertical<1.04 and not world:raycast(origin,point) then hit=point break end
	end
	return hit
end
return R
