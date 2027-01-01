local load = require("./test-runtime")
local roblox = require("@lune/roblox")
local V, CF = roblox.Vector3, roblox.CFrame
local Others, World = load("Others"),load("World")
local remote = setmetatable({time=0,frame_no=0,hidden=true},Others)
remote:update(.01)
remote:snapshot({},900)
remote:update(.01)
assert(math.abs(remote.renderTime-899.95)<1e-5)
local last = remote.renderTime
for frame=1,240 do
	if frame%3==0 then
		local time = 900+frame/60+.01
		if frame==12 then time-=.035 end
		remote:snapshot({},time)
		local offset = remote.offset
		remote:snapshot({},time)
		assert(offset==remote.offset)
	end
	remote:update(1/60)
	assert(remote.renderTime-last>.014 and remote.renderTime-last<.02)
	last=remote.renderTime
end
assert(math.abs(remote.time-remote.offset-last-.06)<.001)
print("Snapshot delay, jitter recovery and split packets passed")

local model=load("Stickman").new()
model:wear(load("Wardrobe").compose({top="breach",head="pacer"}))
local before=model:hit_parts(CF.identity)
local rifle=load("Guns").rifle(model.upper,roblox.Color3.new(1,1,1))
rifle.node.nohit=true
local after=model:hit_parts(CF.identity)
assert(#before==#after)
for i,part in before do
	assert(part.zone==after[i].zone and part.cf==after[i].cf and part.size==after[i].size)
end
local actor={model=model,root=CF.new(0,0,-12),pos=V.new(0,0,-12),present=true,hp=100,flags=0,boxes={}}
remote.list={actor}
local start,finish=V.new(0,.35,0),V.new(0,.35,-30)
assert(not remote:ray(start,finish,4) and #actor.boxes==0)
assert(remote:ray(start,finish).bot==actor)
local cachedBox = actor.boxes[1]
local cachedPart = actor.hitScratch[1]
remote.frame_no += 1
assert(remote:ray(start,finish).bot==actor)
assert(actor.boxes[1]==cachedBox and actor.hitScratch[1]==cachedPart)
print("Wall occlusion, reusable and weapon-independent hitboxes passed")

-- Probe individual faces in local space, including rotated limbs and close shots.
local function probe(parts,origin,dir,wallDistance)
	local target={pos=V.zero,present=true,hp=100,flags=0,boxes={},model={hit_parts=function() return parts end}}
	local view=setmetatable({frame_no=1,list={target}},Others)
	return view:ray(origin,origin+dir,wallDistance)
end
local seen={}
for _,part in after do
	local margin=if part.zone=="head" then .008 else .012
	local extra=part.size*.5-part.coreHalf
	assert((extra-V.one*margin).Magnitude<1e-5)
	seen[part.zone]=true
	local frame=part.cf.Rotation*CF.Angles(.2,.6,0)
	local test={cf=frame,size=part.size,zone=part.zone,coreHalf=part.coreHalf}
	local function fire(offset,z,wallDistance)
		local from=frame*V.new(part.coreHalf.X+offset,0,z or 2)
		return probe({test},from,frame.LookVector*4,wallDistance)
	end
	assert(fire(margin-.001).zone==part.zone)
	assert(not fire(margin+.001))
	assert(not fire(margin-.001,2,2-part.size.Z*.5-.001))
	local close=fire(-.001,part.coreHalf.Z+margin*.5)
	assert(close and math.abs(close.distance-margin*.5)<1e-5)
end
assert(seen.head and seen.body and seen.limb)
-- A grazing arm must not turn a direct headshot into body damage, or vice versa.
local function block(zone,x,z,pad)
	return {zone=zone,cf=CF.new(x,0,z),coreHalf=V.one*.1,size=V.one*(.2+2*pad)}
end
local arm,head=block("body",.11,.5,.012),block("head",0,0,.008)
for _,parts in {{arm,head},{head,arm}} do
	local hit=probe(parts,V.new(0,0,2),V.new(0,0,-4))
	assert(hit.zone=="head" and math.abs(hit.distance-1.9)<1e-5)
end
local inside=probe({head},V.zero,V.new(0,0,-2))
assert(inside and inside.zone=="head" and inside.distance==0)
assert(not probe({head},V.new(.104,0,0),V.new(2,0,0)))
local graze=block("head",.106,.5,.008)
assert(probe({graze,block("body",0,0,.012)},V.new(0,0,2),V.new(0,0,-4)).zone=="body")
assert(not probe({head},V.new(0,0,2),V.new(0,0,-4),1.896))
print("Hit margins, cover, close shots and direct-hit priority passed")

-- Cross-check grid traversal against direct intersections, including cell edges.
local world=World.new()
local function check(a,b)
	local nearest=2
	for _,box in world.boxes do
		if not box.off then
			local t=World.rayBox(box,a,b-a)
			if t then nearest=math.min(t,nearest) end
		end
	end
	local hit=world:raycast(a,b)
	if nearest==2 then assert(not hit) else
		assert(hit and math.abs(hit.distance-(b-a).Magnitude*nearest)<.0001)
	end
end
local corner=world:add(CF.new(3,24,3),V.new(2,2,2))
check(V.new(0,21,8),V.new(8,29,0))
check(V.new(8,29,0),V.new(4,25,4))
check(V.new(4,25,4),V.new(0,21,0))
corner.off=true
check(V.new(3,24,0),V.new(3,24,6))
math.randomseed(381)
local function point()
	return V.new(math.random(-30,30),math.random(-40,120),math.random(-30,30))
end
for i=1,60 do
	local box=world:add(CF.new(point())*CF.Angles(math.random(),math.random(),0),V.new(1+i%12,4,10))
	box.off=i%11==0
end
for i=1,600 do
	local a,b=point(),point()
	check(a,b)
	check(a,V.new(a.X,b.Y,a.Z))
	check(a,V.new(b.X,a.Y,b.Z))
end
print("Grid matches direct ray tests on tilted blocks and stacked maps")

local Arena=load("Arena")
local scene={city={},rooms={{model={}},{model={}},{model={}},{model={}},{model={}}}}
scene.rooms[1]=nil
for _,id in {4,5,1,2,1} do
	Arena.show(scene,id)
	assert((scene.city.Parent~=nil)==(id==1))
	for index,room in scene.rooms do assert((room.model.Parent~=nil)==(id==index)) end
end
print("Map visibility and finale return passed")

local Match=load("Match")
local events={}
local function record(event) table.insert(events,event) end
local shooter={id=1,kind="player",player={},pos=V.zero,yaw=0,alive=true,loadout={"rifle"},
	specs={},tokens={rifle=3},kills=0,profile=load("Profiles").blank(),hp=100,max_hp=100,
	shield=100,max_shield=100,perks={stack=function() return 0 end,more=function() return 1 end}}
local target={id=2,kind="bot",pos=V.new(0,0,-10),alive=true,safe=0,hp=1,shield=0,history={}}
local match=setmetatable({world=World.new(),actors={shooter,target},time=1,
	send={others=function() end,all=record,to=function(_,event) record(event) end},
	drop_skull=function() end,progress={on_kill=function() end}},Match)
local wall=match.world:add(CF.new(0,0,-4),V.new(5,5,.3))
local function shoot()
	match:shot(shooter,"rifle",{target.pos},{{2,0,1,0,target.pos}},{})
end
shoot()
assert(target.hp==1 and target.alive and not table.find(events,"damageNumber"))
wall.off=true
shoot()
assert(target.hp==0 and not target.alive)
assert(table.find(events,"damageNumber")<table.find(events,"death"))
assert(table.find(events,"death")<table.find(events,"profile"))
target.hp,target.shield,target.alive = 100,100,true
shooter.loadout,shooter.tokens = {"fiveseven"},{fiveseven=5}
for i=1,5 do
	match:shot(shooter,"fiveseven",{target.pos},{{2,1,0,0,target.pos}},{})
	assert(target.alive==(i<5))
end
print("Server line of sight, same-tick damage and confirmation order passed")
