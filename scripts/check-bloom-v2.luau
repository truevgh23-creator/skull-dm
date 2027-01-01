-- From the project root: tools/lune run scripts/check-bloom-v2.luau
local load = require("./test-runtime")
local roblox = require("@lune/roblox")
local V, world = roblox.Vector3.new, load("World").new()
local room = {y=600, spawns={}}
local crates = {}
load("BloomV2")(world,room,crates)
assert(#room.spawns==32 and #crates==30)
local up = V(0,1,0)
local function floorAt(p)
	return world:raycast(p,p-up*2)
end
for _,p in room.spawns do
	assert(world:fits(p,1.96,.5) and floorAt(p) and floorAt(p).normal.Y>.99,tostring(p))
	local exits=0
	for i=1,8 do
		local d=V(math.cos(i*math.pi/4),0,math.sin(i*math.pi/4))
		local b={pos=p,height=1.9,radius=.4,on_floor=true,floor_normal=up}
		for _=1,18 do
			b.vel=d*8
			world:move(b,1/60)
		end
		if (b.pos-p):Dot(d)>2 then exits+=1 end
	end
	assert(exits>=2,tostring(p))
end
for i,c in crates do
	assert(c.box.crate==i)
	c.box.off=true
	local foot=c.at-up*.66
	assert(world:fits(c.at,1.3,.63),tostring(c.at))
	for x=-1,1 do
		for z=-1,1 do
			local f=floorAt(foot+V(x*.66,.2,z*.66))
			assert(f and math.abs(f.position.Y-foot.Y)<.003,tostring(c.at))
		end
	end
	c.box.off=false
end
assert(world:fits(room.lobby,1.9,.4))
-- Keep the passage between the crescent and the southern ramp clear.
for step=-6,6 do
	local pos=V(-17+step*.5,room.y+1,15-step*.23)
	assert(world:fits(pos,1.9,.4) and floorAt(pos).normal.Y>.99,"Blocked garden lane")
end
for _,p in {{-43,7.36},{18,30},{-43,-30},{21,-22},{49,-22},{-24,24},{-25,50},{4,38}} do
 local pos=V(p[1],room.y+1,p[2])
 assert(world:fits(pos,1.9,.4) and math.abs(floorAt(pos).position.Y-room.y)<.003,"Old planter collision")
end
for _,well in {{-6,1,8.9,.6},{30,26,6.1,.86},{58,-45,4.8,.74},{-48,-21,4.6,.87}} do
 local center=V(well[1],room.y+1,well[2])
 for j=0,71 do
  local direction=V(math.sin(j*math.pi/36),0,math.cos(j*math.pi/36))
  local reach=well[3]/2
  local rim=floorAt(center+direction*(reach-.064))
  assert(rim and math.abs(rim.position.Y-room.y-well[4])<.003,"Rim gap")
  assert(world:fits(center+direction*(reach+.45),1.9,.4),"Invisible corner")
 end
end
local ramps,failed,passed,air=0,0,0,0
local function run(start,finish,speed,rate,lane)
 local diff=finish-start
 local axis=V(diff.X,0,diff.Z).Unit
 local b={pos=start+up*.951,height=1.9,radius=.4,on_floor=true,floor_normal=up}
 local dt=1/rate
 local unsupported=0
 for i=1,math.ceil(diff.Magnitude/speed*rate*1.14)+2 do
  b.vel=axis*speed
  world:move(b,dt)
  if not b.on_floor then unsupported+=1 end
  if (b.pos-finish):Dot(axis)>=-.08 then break end
 end
 air=math.max(air,unsupported)
 if (b.pos-finish-up*.95).Magnitude>speed*dt+.15 or unsupported>1 then
  failed+=1
  print("blocked",math.round(start.X*10)/10,math.round(start.Z*10)/10,math.round(finish.X*10)/10,math.round(finish.Z*10)/10,math.round(b.pos.X*10)/10,math.round(b.pos.Z*10)/10,lane,unsupported)
 else passed+=1 end
end
for _,box in world.boxes do
 if box.u.Y<.9999 and box.u.Y>.8 and box.hx>1.3 and math.abs(box.hy-.16)<.001 then
  ramps+=1
  local surface=box.c+box.u*box.hy
  local entry=V(box.b.X,0,box.b.Z).Unit*.62
  for _,fraction in {-.999,-.55,0,.55,.999} do
   local lane=surface+box.r*(box.hx-.47)*fraction
   local a=lane+box.b*box.hz+entry
   local z=lane-box.b*box.hz-entry
   for _,mode in {{8,60},{14,60},{14,120}} do
    run(a,z,mode[1],mode[2],fraction)
    run(z,a,mode[1],mode[2],fraction)
   end
  end
 end
end
assert(ramps==19 and failed==0 and passed==570)
print("BLOOM V2 ramps",ramps,"passed",passed,"failures",failed,"max unsupported ticks",air)

local function point(x,y,z) return V(x,room.y+y,z) end
local Wall=load("Wall")
local rides=0
local function arc(x,z,r,axis)
	for _,side in {-1,1} do
		for _,dir in {-1,1} do
			local angle=axis-dir*.22
			local radial=V(math.sin(angle),0,math.cos(angle))
			local ahead=V(math.cos(angle),0,-math.sin(angle))*dir
			local start=point(x,2.1,z)+radial*(r+side*1.02)
			local b={pos=start,vel=ahead*10+up*2,real=ahead*10,on_floor=false,radius=.4,height=1.9}
			local player={yaw=0,world=world,body=b,perks={more=function()return 1 end}}
			local wall=setmetatable({player=player,coyote=0,scrape={play=function()end,stop=function()end}},Wall)
			wall:try_grab((ahead-radial*side*.17).Unit)
			for _=1,24 do
				if not wall.riding then break end
				wall:move(1/60)
				world:move(b,1/60)
				wall:update(1/60,wall.grabTangent)
			end
			if not wall.riding then print("wall fail",x,z,r,side,dir,start) else rides+=1 end
		end
	end
end
for _,x in {-34,-25} do
 arc(x-18*math.cos(.55),-18*math.sin(.55),18,math.pi/2)
 arc(x+18*math.cos(.55),18*math.sin(.55),18,-math.pi/2)
end
arc(-9,0,18,math.pi/2)
local bend=math.pi/2+.24
arc(40-15*math.sin(bend),-2-15*math.cos(bend),15,bend)
print("rides",rides)
for _,c in crates do c.box.off=true end
local pairsSeen=0
local worst=0
for i,p in room.spawns do
 local live={}
 for j,q in room.spawns do
  if j~=i and not world:raycast(p+up*.51,q+up*.51) then
   pairsSeen+=1
   table.insert(live,j)
  end
 end
 worst=math.max(worst,#live)
 if #live>5 then print("exposed",i,p,table.concat(live," ")) end
end
print("visible pairs",pairsSeen/2,"worst",worst)
assert(worst<=4 and pairsSeen<=40 and rides==24)

local Utility=load("Utility")
local function hook(x,z,a,y,b)
 local eye=point(x,1.6,z)
 local target=point(a,y,b)
 local player={world=world,body={pos=eye-up*.35},weapon={camera_cframe=function()
  return {Position=eye,LookVector=(target-eye).Unit}
 end}}
 local hit=setmetatable({player=player},Utility):find_anchor()
 assert(hit and (hit-target).Magnitude<1.6,"Hook missed "..tostring(target).." got "..tostring(hit))
end
hook(-31,32,-31,8.25,43)
hook(-3,-34,-3,7.8,-43)
hook(51,-11,51,7.35,-4)
hook(-43,8,-43,6.6,-.37)
print("Grapple targets OK")
local count=0
for x=-64,64,.5 do
 for z=-57,57,.5 do
  local h=world:raycast(point(x,22,z),point(x,-1,z))
  assert(h and h.position.Y>=room.y-.001)
  count+=1
 end
end
print(count,"floor rays")
-- Verify actual visual client against the collision-only server.
load("RunService").IsServer=function() return false end
local client=load("World").new()
local scene={model=roblox.Instance.new("Model"),spawns={},y=room.y}
local caches={}
load("BloomV2")(client,scene,caches)
assert(#client.boxes==#world.boxes)
for i,box in client.boxes do
 local other=world.boxes[i]
 assert(box.c==other.c and box.r==other.r and box.u==other.u and box.hx==other.hx and box.hy==other.hy and box.hz==other.hz)
end
for i,c in caches do assert(c.at==crates[i].at and c.part and c.box.crate==i) end
local faces=load("MapSurfaces")
faces(scene.model)
assert(not next(faces(scene.model)))
local parts,lights=0,0
for _,p in scene.model:GetDescendants() do
 if p:IsA("BasePart") then
  assert(p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery)
  -- Lune does not derive Position from CFrame on offline instances.
  p.Position=p.CFrame.Position
  parts+=1
 elseif p:IsA("PointLight") then lights+=1 end
end
assert(parts<5500 and lights<=8)
print("client",parts,"parts",lights,"lights, colliders match",#client.boxes)
local arena=load("Arena")
assert(arena.names[arena.BLOOM_V2]=="BLOOM V2" and not arena.names[arena.RANGE])
client.rooms={[arena.BLOOM_V2]=scene}
local pane=roblox.Instance.new("Frame")
load("MapPreview")(pane,client,arena.BLOOM_V2,"BLOOM V2")
assert(#pane:GetDescendants()>250)
print("Map vote thumbnail OK")

local service=load("RunService")
service.IsServer=function() return true end
local Match=load("Match")
local host=load("World").new()
local registry={}
arena.build(host,registry)
local noop=function() end
load("ServerBots").new=function()return {bullets={},list={},step=noop} end
local function new()
 return Match.new(host,{spawn=V(0,1,0),spawns={V(0,1,0)},crates=registry},{all=noop})
end
assert(new().arena==arena.BLOOM)
service.IsStudio=function()return true end
local match=new()
assert(match.arena==arena.BLOOM and match.spawns==host.rooms[arena.BLOOM].spawns)
-- Exercise the V2 spawn set independently of the default arena.
match.arena,match.spawns=arena.BLOOM_V2,host.rooms[arena.BLOOM_V2].spawns
assert(match.spawns==host.rooms[arena.BLOOM_V2].spawns and host.rooms[arena.RANGE].y==500)
local net=load("Net")
math.randomseed(765)
local closest=math.huge
for trial=1,16 do
 table.clear(match.actors)
 for id=1,20 do
  local p=match:pick_spawn(nil)
  for _,other in match.actors do closest=math.min(closest,(p-other.pos).Magnitude) end
  match.actors[id]={id=id,kind="player",deployed=true,alive=true,pos=p,yaw=0,pitch=0,model_yaw=0,flags=0,slot=1,lean=0,hp=100,shield=100,max_hp=100,max_shield=100}
 end
 local decoded=net.unpack(net.pack(match.actors,1,20,1))
 for _,a in decoded do assert((a.pos-match.actors[a.id].pos).Magnitude<.025) end
end
assert(closest>8)
print("20-way spawn trials, closest pair",closest)
match.step_scores=noop
match.step_players=noop
match.worldStep=noop
match.snapshot=noop
match.progress.step=noop
for _,choice in {arena.BLOOM,arena.BLOOM_V2} do
 match.finale={left=0}
 match:step(.01)
 local f=match.finale
 assert(#f.count==6)
 match.actors[1]={deployed=true}
 match:message({UserId=1},"vote",choice)
 assert(f.count[choice]==1)
 table.clear(match.actors)
 f.left=0
 match:step(.01)
 assert(match.arena==choice and match.spawns==host.rooms[choice].spawns)
end
print("Studio default and round-trip vote OK")
