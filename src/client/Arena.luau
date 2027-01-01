local Rules = require(script.Parent.Rules)
local TARGET_HP = Rules.MAX_HP + Rules.MAX_SHIELD
local M=require(script.Parent.Mathx)
local V=Vector3.new
local Sirocco = require(script.Parent.Sirocco)
local Bloom = require(script.Parent.Bloom)
local BloomV2 = require(script.Parent.BloomV2)
local Yard = require(script.Parent.Yard)
local R={names={"CITY","FREIGHT","REACTOR","BLOOM","SIROCCO","BLOOM V2","YARD 02"}, RANGE=8, YARD=7, BLOOM_V2=6, SIROCCO=5, BLOOM=4}
function R.garden(id)
	return id==R.BLOOM or id==R.BLOOM_V2
end
local rgb=Color3.fromRGB
function R.build(world,crates)
	world.rooms={}
	for i=2,R.RANGE do
		-- Preserve the existing practice layer at 500 m.
		local y=if i==R.RANGE then 500 elseif i==R.YARD then 550 elseif i==R.BLOOM_V2 then 600 else (i-1)*100
		local model=Instance.new("Model")
		model.Name=R.names[i] or "FIRING RANGE"
		local room={model=model,spawns={},y=y,targets={}}
		world.rooms[i]=room
		if i==R.YARD then room.stage=V(0,y,6)
		elseif i==2 then room.stage=V(0,y,7)
		elseif i==3 then room.stage=V(9,y,0) end
		if i==R.YARD then Yard(world,room) continue end
		if R.garden(i) then
			local build=if i==R.BLOOM then Bloom else BloomV2
			build(world,room,crates)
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
			-- Dedicated traversal line, outside the target lanes.
   for i,h in { .6,1.35,2.1,1.1,2.6,1.8,3,2,3.2,2.4,1.25 } do
    local x=if i%3==0 then 11.9 else 12.75
    local z=6-(i-1)*5.5
    local pad=box(x,h/2,z,2.25,h,2.55,steel)
    box(x,h+.012,z,2.25,.024,2.55,if i==11 then white else accent,true)
    if i==1 or i==11 then sign(pad,Enum.NormalId.Back,if i==1 then "RUN" else "FINISH") end
   end
   local blue=rgb(61,188,242)
   box(-6,.015,8,2.7,.03,2,blue,true)
   sign(box(-6,.28,6.85,2.6,.56,.05,rubber,true),Enum.NormalId.Back,"TRACK  /  15s")
   for n,z in {-1,-4,-7,-12,-17,-22,-27,-32,-37,-42,-47,-52} do
				local x=({-2,6,-3,3,-10,10,-7,7,-4,4,-1,1})[n]
				local pad=box(x,.015,z,1.9,.03,1.25,white,true)
				local pos=V(x,y+1,z)
				local target={pos=pos,id=-n,hp=TARGET_HP,shield=0,flags=0,parts={},boxes={},dummy=true,present=true,dead=false}
				target.origin=x target.pad=pad
    if n==7 then
     target.track=true
     if pad then pad.Color=blue end
    end
    local function piece(dy,w,h,color,zone)
					local part=box(x,1+dy,z,w,h,.42,color,true)
					if part then table.insert(target.parts,part) end
					local hit=require(script.Parent.World).makeBox(CFrame.new(pos+V(0,dy,0)),V(w,h,.42))
					hit.zone=zone table.insert(target.boxes,hit)
				end
				piece(.68,.46,.46,white,"head") piece(-.02,.76,.92,if target.track then blue else base,"body") piece(-.72,.47,.54,base,"body")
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
-- Move the visual and the exact same three hit volumes in one update.
function R.practice(room,dt,player,camera)
 local t=(room.clock or 0)+dt
 room.clock=t
 for n,target in room.targets do
  local offset
  if n==7 then offset=math.sin(t*1.21)*3.2
  elseif n==4 or n==9 or n==12 then
   offset=math.sin(t*1.53+n)*1.6
  elseif n==2 or n==8 or n==10 then
   offset=1.05*math.sin(3*t+n)+.45*math.sin(t*5.31)+.17*math.sin(t*7)
  else continue end
  local dx=target.origin+offset-target.pos.X
  local d=V(dx,0,0)
  target.pos+=d
  for _,hit in target.boxes do
   hit.c+=d hit.minx+=dx hit.maxx+=dx
  end
  if target.pad then target.pad.CFrame+=d*M.S end
  for _,p in target.parts do p.CFrame+=d*M.S end
 end
 local hud=player.rangeHud
 local p=player.body.pos
 local onPad=math.abs(p.X+6)<1.36 and math.abs(p.Z-8)<1.06
 if not onPad and room.tracking then room.tracking=nil hud.drill="TRACKING   /   Return to blue pad" end
 if onPad and not room.onPad then room.tracking=0 room.lock=0 room.lap=nil end
 room.onPad=onPad
 if p.X>11.5 and math.abs(p.Z-6)<1.3 and p.Y>room.y+1.35 and p.Y<room.y+1.75 then
  room.lap=t room.tracking=nil
 end
 if room.lap then
  if p.X<10.5 or p.Y<room.y+1.15 then
   room.lap=nil hud.drill="COURSE   /   Return to RUN"
  elseif p.Z < -47.8 and p.Z > -50.2 and p.Y>=room.y+2.10 and p.Y<room.y+2.5 then
   hud.drill=string.format("FINISH   /   %.2f s",t-room.lap) room.lap=nil
  else hud.drill=string.format("COURSE   /   %.2f s",t-room.lap) end
 elseif room.tracking then
  local target=room.targets[7]
  local cf=camera.CFrame
  local ray=cf.LookVector
  local eye=cf.Position/M.S
  local depth=if ray.Z<-.01 then (target.pos.Z-eye.Z)/ray.Z else -1
  local delta=eye+ray*depth-target.pos
  local width=if delta.Y>.44 then .23 elseif delta.Y<-.48 then .235 else .38
  local elapsed=math.min(dt,15-room.tracking)
  if depth>0 and math.abs(delta.X)<width and delta.Y>-.99 and delta.Y<.91 then room.lock+=elapsed end
  room.tracking+=elapsed
  hud.drill=string.format("TRACK BLUE   /   %.1f s   /   %.0f%% ON TARGET",15-room.tracking,100*room.lock/math.max(.001,room.tracking))
  if room.tracking>=15 then room.tracking=nil end
 end
end
-- Preserve the place's lighting and the user's bloom/shadow switches between arenas.
local savedLight
local skyClouds
local activeV2,daySky
local function bloomLight(enabled,v2)
	if enabled == (savedLight ~= nil) and (not enabled or activeV2==v2) then return end
	if savedLight then
		for obj,properties in savedLight do
			if obj.Parent then
				for key,value in properties do obj[key]=value end
			end
		end
		if skyClouds then skyClouds:Destroy() skyClouds=nil end
		if daySky then daySky:Destroy() daySky=nil end
		savedLight=nil
	end
	if not enabled then return end
	activeV2=v2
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
	if v2 and not light:FindFirstChildOfClass("Sky") then
		daySky=Instance.new("Sky")
		daySky.Parent=light
	end
	apply(light:FindFirstChildOfClass("Sky"),{StarCount=0,SunAngularSize=9})
	if workspace and workspace.Terrain then
		local terrain=workspace.Terrain
		local clouds=terrain:FindFirstChildOfClass("Clouds")
		local cfg=if v2 then {Enabled=true,Cover=.295,Density=.62,Color=rgb(255,247,233)} else {Enabled=true,Cover=.41,Density=.41,Color=rgb(243,245,251)}
		if clouds then
			apply(clouds,cfg)
		else
			skyClouds=Instance.new("Clouds")
			for key,v in cfg do skyClouds[key]=v end
			skyClouds.Parent=terrain
		end
	end
	if v2 then
		apply(light,{
			ClockTime=14.45,GeographicLatitude=26,Brightness=2.46,ExposureCompensation=-.24,
			Ambient=rgb(112,122,154),OutdoorAmbient=rgb(140,161,189),
			EnvironmentDiffuseScale=.58,EnvironmentSpecularScale=.26,ShadowSoftness=.29,
			ColorShift_Top=rgb(20,10,1),ColorShift_Bottom=rgb(0,5,16),
		})
		apply(light:FindFirstChildOfClass("ColorCorrectionEffect"),{
			Enabled=true,Brightness=.008,Contrast=.049,Saturation=.104,TintColor=rgb(255,254,250),
		})
		apply(light:FindFirstChildOfClass("Atmosphere"),{
			Density=.259,Offset=.17,Haze=.56,Glare=.055,Color=rgb(148,205,252),Decay=rgb(243,192,161),
		})
		apply(light:FindFirstChildOfClass("BloomEffect"),{Intensity=.043,Size=13,Threshold=1.46})
		apply(light:FindFirstChildOfClass("SunRaysEffect"),{Enabled=true,Intensity=.029,Spread=.73})
		return
	end
	apply(light,{
		ClockTime=15.35, GeographicLatitude=30, Brightness=2.06, ExposureCompensation=-.21,
		Ambient=rgb(129,134,149), OutdoorAmbient=rgb(151,162,177),
		EnvironmentDiffuseScale=.54, EnvironmentSpecularScale=.19, ShadowSoftness=.47,
		ColorShift_Top=rgb(13,7,1), ColorShift_Bottom=rgb(2,4,9),
	})
	apply(light:FindFirstChildOfClass("ColorCorrectionEffect"),{
		Enabled=true, Brightness=.002, Contrast=-.026, Saturation=.012, TintColor=rgb(255,253,250),
	})
	apply(light:FindFirstChildOfClass("Atmosphere"),{
		Density=.215, Offset=.11, Haze=.46, Glare=.016, Color=rgb(191,211,228), Decay=rgb(186,172,174),
	})
	apply(light:FindFirstChildOfClass("BloomEffect"),{Intensity=.039, Size=10, Threshold=1.48})
	apply(light:FindFirstChildOfClass("SunRaysEffect"),{Enabled=true, Intensity=.016, Spread=.65})
end

function R.show(world,n)
	if not game:GetService("RunService"):IsServer() then bloomLight(R.garden(n),n==R.BLOOM_V2) end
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
