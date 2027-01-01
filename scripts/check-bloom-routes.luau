-- Inspect every incline using the same body and collision integrator as the game.
local load=require("./test-runtime")
local r=require("@lune/roblox")
local V,up=r.Vector3.new,r.Vector3.yAxis
local world=load("World").new()
local room={y=300,spawns={}}
local crates={}
load("Bloom")(world,room,crates)
local s=math.sqrt(1.5)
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
  if rate==60 and speed==8 then print("blocked",math.round(start.X/s*10)/10,math.round(start.Z/s*10)/10,math.round(finish.X/s*10)/10,math.round(finish.Z/s*10)/10,math.round(b.pos.X/s*10)/10,math.round(b.pos.Z/s*10)/10,lane,unsupported) end
 else passed+=1 end
end
for _,box in world.boxes do
 if box.u.Y<.9999 and box.u.Y>.8 and box.hx>1.3 and box.hz>3 then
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
print("BLOOM ramps",ramps,"passed",passed,"failures",failed,"max unsupported ticks",air)
assert(ramps>=24 and failed==0)
