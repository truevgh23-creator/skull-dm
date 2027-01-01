-- From the project root: tools/lune run scripts/check-bloom.luau
local load = require("./test-runtime")
local roblox = require("@lune/roblox")
local V, world = roblox.Vector3.new, load("World").new()
local room = {y=300, spawns={}}
local crates = {}
load("Bloom")(world,room,crates)
assert(#room.spawns==24 and #crates==34)
local up = V(0,1,0)
local function floorAt(p)
	return world:raycast(p,p-up*2)
end
for _,p in room.spawns do
	assert(world:fits(p,1.96,.5) and floorAt(p).normal.Y>.99, tostring(p))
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
	assert(exits>=2,"Blocked spawn "..tostring(p))
end
for i,c in crates do
	assert(c.box.crate==i)
	c.box.off=true
	local foot=c.at-up*.66
	assert(world:fits(c.at,1.3,.63),"Blocked crate "..i)
	for x=-1,1 do
		for z=-1,1 do
			local f=floorAt(foot+V(x*.66,.2,z*.66))
			assert(f and math.abs(f.position.Y-foot.Y)<.003,"Unsupported crate "..i)
		end
	end
	c.box.off=false
end
assert(world:fits(room.lobby,1.9,.4))
local function walk(a,z)
	local d=V(z.X-a.X,0,z.Z-a.Z)
	local b={pos=a+up*.96,height=1.9,radius=.4,on_floor=true,floor_normal=up}
	for _=1,math.ceil(d.Magnitude*10) do
		b.vel=d.Unit*8
		world:move(b,1/60)
		if (b.pos-a):Dot(d.Unit)>=d.Magnitude-.08 then break end
	end
	assert((b.pos-z-up*.95).Magnitude<.36,"Blocked from "..tostring(a).." to "..tostring(z).." at "..tostring(b.pos))
end
local s=math.sqrt(1.5)
local function point(x,y,z) return V(x*s,300+y,z*s) end
local function both(a,b) walk(a,b) walk(b,a) end
for _,x in {-1,1} do
	both(point(-30,0,17*x),point(30,0,17*x))
	for _,z in {-1,1} do
		local h=if x==z then 8 else 6
		both(point(28*x,0,19*z),point(28*x,h/2,33*z))
		both(point(26*x,h/2,34*z),point(16*x,h,34*z))
		both(point(15.1*x,h,32*z),point(15.1*x,9,21*z))
		both(point(15.7*x,9,21.5*z),point(15.7*x,9,15.65*z))
		both(point(43*x,0,29*z),point(43*x,5,12*z))
		both(point((43-2.65*z)*x,5,-5.4*z),point((43-2.65*z)*x,10,9.6*z))
	end
end
-- Exercise the inside and outside of each wall with the actual movement controller.
local Wall=load("Wall")
local rides=0
local function arc(x,z,r,axis)
	for _,side in {-1,1} do
		for _,dir in {-1,1} do
			local angle=axis-dir*.39
			local radial=V(math.sin(angle),0,math.cos(angle))
			local ahead=V(math.cos(angle),0,-math.sin(angle))*dir
			local start=point(x,if r<7 then 1.85 else 2.1,z)+radial*(r*s+side*1.17)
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
for _,k in {-1,1} do
	local axis=if k==1 then 0 else math.pi
	arc(0,32*k,12,axis)
	arc(0,32*k,17.4,axis)
	arc(20*k,0,9,axis+math.pi/2)
	arc(20*k,0,14.4,axis+math.pi/2)
	arc(0,0,6.4,axis-.415)
	for _,t in {-1,1} do
		arc(29*k,29*t,13,math.atan2(k,t))
		arc(29*k,29*t,18.3,math.atan2(k,t))
	end
end
assert(rides==72,"Failed wall transfer")
print("Wall run probes",rides,"/ 72")
local count=0
for x=-76,76,.5 do
	for z=-76,76,.5 do
		local hit=world:raycast(V(x,323,z),V(x,299,z))
		assert(hit and hit.position.Y>=299.998,"Missing floor")
		count+=1
	end
end
print("BLOOM OK",count,"floor rays",#world.boxes,"boxes",#room.spawns,"spawns",#crates,"crates")
