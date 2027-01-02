local load = require("./test-runtime")
local roblox = require("@lune/roblox")
local V, CF = roblox.Vector3, roblox.CFrame
local Arsenal, Mods, Rules = load("Arsenal"), load("Mods"), load("Rules")
local n = 0
for id,gun in Arsenal.GUNS do
	n += 1
	for _,mods in {{},{muzzle="silencer"},{muzzle="longbarrel"},{muzzle="choke"}} do
		local spec = Mods.spec(id,mods)
		local last = 1
		for i=0,800 do
			local factor = Arsenal.falloff(id,i*.25,spec)
			assert(factor <= last + 1e-6 and factor >= .6999,id)
			if id == "railgun" or i == 0 then assert(factor == 1) end
			last = factor
		end
		if id ~= "railgun" then assert(last<1,id) end
	end
end
assert(n==29 and Arsenal.GUNS.vector.mag==20 and Mods.spec("vector",{mag="extmag"}).mag==30)
print("Damage curves incl. muzzle options",n)

local Match,World=load("Match"),load("World")
local function noop() end
local function one() return 1 end
local fired=0
local shooter={id=1,kind="player",player={},pos=V.zero,yaw=0,alive=true,deployed=true,guard=Rules.GUARD_HP,
	hp=100,shield=100,potions=Rules.POTION_MAX,safe=0,calm=0,loadout={"vector"},specs={},tokens={vector=10},
	perks={more=one,stack=function() return 0 end}}
local target={id=2,kind="bot",pos=V.new(0,0,-10),alive=true,safe=0,hp=100,shield=100,history={},anchor=V.zero}
local match=setmetatable({world=World.new(),actors={shooter,target},time=1,
	send={others=noop,all=noop,to=function(_,key) if key=="damageNumber" then fired+=1 end end}},Match)
local function fire(point,body,origin)
	local count=fired
	match:shot(shooter,"vector",{point},{{2,0,1,0,point}},{},body,origin)
	return fired>count
end
local chest=V.new(.2,.45,0)
-- Bunched delivery of an entire magazine at the normal cadence.
for i=1,20 do
	if i%4==1 and i>1 then
		for j=1,9 do match:step_players(1/60) end
	end
	assert(fire(target.pos,V.zero,chest))
	assert(target.hp+target.shield==200-i*10 and target.alive==(i<20))
end
print("Vector 20 body hits / 200 HP, TTK",19*Arsenal.GUNS.vector.delay)
target.alive,target.hp,target.shield=true,100,100
local wall=match.world:add(CF.new(0,0,-1),V.new(1.6,5,.1))
local side=V.new(1,0,0)
target.pos=V.new(1,0,-10)
shooter.tokens.vector=10
-- Server pose is behind cover, the new shoulder is already outside.
assert(not fire(target.pos,nil,nil))
assert(fire(target.pos,side,side+chest))
assert(not fire(target.pos,V.zero,chest))
assert(not fire(target.pos,side*12,side*12+chest))
-- A relocated shot cannot bypass a wall between the shooter and muzzle.
assert(not fire(target.pos,V.new(0,0,-1.5),V.new(.2,.45,-1.5)))
wall.off=true
target.history={{at=.87,pos=V.new(-2,0,-10)},{at=.97,pos=V.new(2,0,-10)}}
target.pos=V.new(4,0,-10)
local midpoint=V.new(0,.35,-10)
assert(fire(midpoint,V.zero,chest))
target.history[1].pos=V.new(-5,0,-10)
assert(not fire(midpoint,V.zero,chest))
match.time=2
assert(not fire(target.history[1].pos,V.zero,chest))
target.safe=1
assert(not fire(target.pos,V.zero,chest))
target.safe=0
shooter.tokens.vector=0
assert(not fire(target.pos,V.zero,chest))
print("Cover, move/shot reordering, interpolation, expired history, immunity, fire rate passed")

for _,hz in {60,120,180,240} do
	local model=load("Stickman").new()
	local prev=CF.identity
	model:acrobat("flip")
	for tick=1,60 do
		model:savePose()
		if tick==20 then model:acrobat("roll") end
		model:animate(1/60,V.new(0,0,-8),0)
		local current=model.root.cf
		for i=0,hz/60-1 do
			assert(model:blendPose(i*60/hz))
			local _,angle=prev:ToObjectSpace(model.root.cf):ToAxisAngle()
			assert(math.abs(angle)*hz<22)
			prev=model.root.cf
			model:restorePose()
			assert(model.root.cf==current)
		end
	end
	assert(model.root.cf==CF.identity and model.trick==nil)
end
print("Fixed simulation, interpolated double jump/roll at 60/120/180/240 Hz passed")

-- Exercise the render scheduler using an instrumented BulkMoveTo, without Studio.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local counts = {batches=0,rigs=0}
local workspace = {}
function workspace:BulkMoveTo(parts, frames)
	assert(#parts == #frames and #parts > 0)
	counts.batches += 1
	counts.rigs += #parts
end
local services = {}
function services:GetService() return self end
function services:WaitForChild(name) return if name=="Net" then "Net" else self end
local env = {
	workspace=workspace, Vector3=V, CFrame=CF, Color3=roblox.Color3, Enum=roblox.Enum,
	game=services, require=load, script={Parent=setmetatable({}, {__index=function(_,k)return k end})},
}
local Other=luau.load(fs.readFile("src/client/Others.luau"),{environment=env})()
local scene=setmetatable({time=0,list={},actors={}},Other)
local function queue(_,cf,holder,parts,frames)
	holder.frame=scene.frame_no
	table.insert(parts,holder)
	table.insert(frames,cf)
end
for i=1,20 do
	local pos = V.new(0,0,if i<=10 then -24 else 24)
	local a={id=i,kind="player",skin=1,gun_skin={vector=8},wear={top="test"},present=true,pos=pos,
		model={root={queueRender=queue}},root=CF.new(pos),holder={}}
	scene.list[i], scene.actors[i] = a,a
end
local changes=0
scene.dress=function()changes+=1 end
for i=1,20 do scene:look(i,1,{vector=8},nil,nil,{top="test"}) end
assert(changes==0)
scene:look(1,1,{vector=9},nil,nil,{top="test"})
assert(changes==1)
for frame=1,240 do
	scene.time,scene.frame_no=frame/240,frame
	for _,a in scene.list do a.poseFrame=frame end
	local camera=if frame>120 then CF.Angles(0,math.pi,0) else CF.identity
	scene:drawModels(camera,75,.75,roblox.Vector2.new(1920,1080))
	for i,a in scene.list do
		if (i<=10)==(frame<=120) then assert(a.holder.frame==frame) end
	end
end
assert(counts.batches==240 and counts.rigs<2700)
print("20 remote models, 240 frames including 180-degree turn: batches",counts.batches,"rig updates",counts.rigs,"vs",20*240)

-- Four actors with delayed hit reports: aim at a transverse moving player
-- as sampled in the displayed frame. Other players don't block the lane.
local function fighter(id,pos)
	local a=table.clone(shooter)
	a.id,a.player,a.pos,a.history,a.state_at=id,{UserId=id},pos,{},match.time
	a.flags,a.pitch,a.model_yaw,a.lean,a.slot=0,0,0,0,1
	a.hp,a.max_hp,a.shield,a.max_shield=100,100,100,100
	a.shells,a.tokens,a.used,a.rounds={},{},{},{}
	a.guard,a.safe=0,0
	return a
end
match.crates={}
match.packs={}
local hits=0
for _,ping in {30,85,155,240} do
	for id,spec in Arsenal.GUNS do
		local origin=V.new(0,.35,0)
		local dt=1/30
		local point=V.new(0,.35,-12)
		local travel=0
		local velocity
		if spec.fire=="flame" then point=V.new(0,.1,-6)
		elseif spec.fire=="melee" then point=V.new(0,.25,-2)
		elseif spec.fire=="projectile" then
			velocity=V.new(0,0,-spec.speed)
			travel=math.ceil(10/spec.speed/dt)*dt
			if spec.drag then point=Arsenal.arrowStep(origin,velocity,spec,travel)
			else point=origin+velocity*travel-V.new(0,.5*spec.gravity*travel*travel,0) end
		end
		local p=fighter(1,V.zero)
		local victim=fighter(2,point-V.new(0,.25,0))
		match.actors={p,victim,fighter(3,V.new(-9,0,-10)),fighter(4,V.new(9,0,-10))}
		p.loadout,p.tokens={id},{[id]=spec.burst}
		local surface
		if spec.fuse then
			-- A timed pack must stick to geometry. Client impact cannot detonate it.
			surface=match.world:add(CF.new(0,-2,-10),V.new(6,10,.1))
			victim.pos=V.new(0,-3,-9) -- exposed side of the wall
		end
		if velocity then
			match:message(p.player,"launch",id,17,origin,velocity)
			match.time+=travel
		end
		local start=victim.pos
		local steps=math.ceil((ping/1000+.06)/dt)
		for j=0,steps do
			local move=if spec.fuse then .16 else .46
			match:state(victim.player,start+V.new(j*move,0,0),0,0,0,0,1,0)
			match.time+=dt
		end
		if spec.fire=="melee" then
			match:message(p.player,"melee",id,{{2,point}},{},{})
		elseif velocity then
			match:message(p.player,"impact",17,point,2,"body",0)
			if spec.fuse then
				assert(victim.hp+victim.shield==200 and #match.packs==1)
				match.time=match.packs[1].due
				match:stepPacks()
				surface.off=true
			end
		else
			local points=table.create(spec.pellets or 1,point)
			match:message(p.player,"shot",id,points,{{2,0,#points,0,point}},{},V.zero,origin)
		end
		assert(victim.hp+victim.shield<200, id.." ping "..ping)
		hits+=1
	end
end
print("Four actors, 28 weapons, simulated RTT 30/85/155/240 ms, accepted",hits)

-- A 60 Hz simulation tick can move the shooter past a narrow silhouette
-- that was under the crosshair when the trigger was pressed.
local eye=V.new(0,.45,0)
local player={body={pos=V.zero},yaw=0,pitch=0,world=World.new(),lean_x=0,slide_blend=0,crouch_blend=0,pivot_y=.45}
local part={cf=CF.new(0,.45,-14),size=V.new(.2,.3,.2),zone="head",coreHalf=V.new(.1,.15,.1)}
local foe={hp=100,pos=part.cf.Position,present=true,flags=0,boxes={},model={hit_parts=function() return {part} end}}
local sample=setmetatable({frame_no=1,list={foe}},Other)
local weapon=setmetatable({player=player,bots=sample,arm=V.zero,cam_rot=CF.identity,arm_length=0,fp=0},load("Weapon"))
for _,third in {false,true} do
	local camera=if third then CF.new(eye+V.new(.9,0,2))*CF.Angles(0,math.atan(.9/16),0) else CF.new(eye)
	assert(camera.LookVector:Dot((part.cf.Position-camera.Position).Unit)>.99999)
	player.body.pos=V.zero
	weapon:rememberView(camera,CF.new(eye))
	player.body.pos=V.new(.27,0,0)
	weapon.firingView=weapon:shotView()
	local shot=weapon:trace(weapon:aim_forward())
	assert(shot.target==foe and shot.zone=="head")
	local barrier=player.world:add(CF.new(0,.5,-5),V.new(4,4,.2))
	assert(not weapon:trace(weapon:aim_forward()).target)
	barrier.off=true
	player.yaw=.35
	weapon.firingView=weapon:shotView()
	assert(not weapon:trace(weapon:aim_forward()).target)
	player.yaw=0
	player.body.pos=V.new(5,0,0)
	assert(weapon:shotView()==nil)
end
print("Crosshair, fresh input, wall and teleport in first/third person passed")
