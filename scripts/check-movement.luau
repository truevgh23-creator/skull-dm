local load = require("./test-runtime")
local roblox = require("@lune/roblox")
local V, CF = roblox.Vector3, roblox.CFrame
local Player,Wall,World = load("Player"),load("Wall"),load("World")
local forward = V.new(0,0,-1)
local function fixture()
	local b = {pos=V.new(0,.95,0),radius=.4,vel=forward*7,real=forward*7,on_floor=false}
	return setmetatable({
		body=b,world=World.new(),mantle_wait=0,wall={},yaw=0,height=1.9,
		utility={holding=function() return false end},
		perks={more=function() return 1 end},
	},Player)
end

local function climb(height, ceiling, dt)
	local p=fixture()
	p.delta=dt
	p.model=load("Stickman").new()
	p.model:acrobat("flip")
	p.model:animate(.18,forward,0,0,1)
	p.world:add(CF.new(0,height/2,-1.52),V.new(4,height,2))
	if ceiling then p.world:add(CF.new(0,2.7,0),V.new(4,.25,4)) end
	p:climb(dt,forward)
	if not p.mantle then return false end
	assert(not p.model.trick and not p.model.trickExit and p.model.root.cf==CF.identity)
	for _=1,90 do
		p:move()
		p:climb(dt,forward)
		if not p.mantle then break end
	end
	return p.body.pos.Y>=height+.946 and p.body.pos.Z<-.92
end
for _,fps in {30,60,120} do
	assert(climb(2.1,false,1/fps),"Failed to mount at "..fps)
	assert(not climb(2.2,false,1/fps),"Climbed above threshold")
	assert(not climb(1.3,true,1/fps),"Climbed under ceiling")
end

for _,fps in {30,60,120} do
	local p = fixture()
	p.slide_blend,p.crouch_blend = 0,0
	p:crouch()
	p:blend_stance(1/fps)
	assert(p.height > 1.18 and p.height < 1.9)
	for _=1,fps do p:blend_stance(1/fps) end
	assert(math.abs(p.height-1.18)<.001)
	p:stand_up()
	p:blend_stance(1/fps)
	assert(p.height > 1.18 and p.height < 1.9)
	p.world:add(CF.new(0,1.52,0),V.new(4,.2,4))
	for _=1,fps do p:blend_stance(1/fps) end
	assert(p.height<1.42 and p.crouching and p.want_stand)
end
print("Gradual crouch and interrupted rise passed")

local function slide(direction)
	local p=fixture()
	p.world:add(CF.new(1,1,0),V.new(1,8,16))
	local sound = {play=function() end,stop=function() end}
	local wall=setmetatable({player=p,scrape=sound,coyote=0},Wall)
	wall:try_grab(forward)
	assert(wall.riding)
	wall:update(1/60,direction)
	if wall.riding then
		wall:move(1/60)
		assert(math.abs(p.body.vel.X)<.13)
	else
		wall:try_grab(direction)
		assert(not wall.riding)
	end
	return wall.riding,p.body.vel
end
assert(slide(forward))
assert(not slide(V.zero))
local riding,vel=slide(V.new(-1,0,-1).Unit)
assert(not riding and vel.X< -2)
print("Wall steering, grab threshold and roof clearance passed")

local input,mathx = load("Input"),load("Mathx")
load("Perks").POTION_SLOW = 0
local key = "sprint"
input.held = function(name) return name == key end
input.aim=function() return false end
local function jumper()
	local p = fixture()
	p.body.vel = forward*9.4
	p.jumps_used = 0
	p.body.on_floor = true
	p.utility.poisoned = function() return false end
	p.utility.speed_mult = function() return 1 end
	p.weapon={ads=0}
	p.jump_audio = {play=function() end}
	p.wall.air_jumped = function() end
	p.model = load("Stickman").new()
	return p
end
local adsJump=jumper()
adsJump.jumps_used=1
adsJump.weapon.ads=1
adsJump:jump(forward)
assert(not adsJump.model.trick)
for _,direction in {forward,V.zero,V.new(1,0,0)} do
	local p = jumper()
	p:jump(forward)
	assert(math.abs(p.air_speed-9.4)<.001 and p.body.vel.Y==7)
	p.body.on_floor = false
	for i=1,3 do
		p.body.vel = mathx.flat(p.body.vel)
		p:jump(direction)
		assert(math.abs(mathx.flat(p.body.vel).Magnitude-9.4)<.001 and math.abs(p.air_speed-9.4)<.001)
		assert(p.body.vel.Y==6.5)
	end
end
local hop = jumper()
hop:jump(forward)
hop.jumps_used = 0
hop:jump(forward)
assert(math.abs(hop.air_speed-9.4*.85)<.001 and hop.body.vel.Y==7)

for i=2,5 do
	hop.body.on_floor = false
	hop:jump(forward)
	assert(math.abs(hop.air_speed-9.4*.85^(i-1))<.001)
	hop.body.on_floor,hop.jumps_used = true,0
	hop:jump(forward)
	assert(math.abs(hop.air_speed-9.4*.85^i)<.001)
end

for _,fps in {30,60,120} do
	local p = fixture()
	p.lean,p.lean_x,p.crouch_blend = 0,0,0
	key = "lean_left"
	for _=1,fps/2 do p:update_lean(1/fps) end
	assert(p.lean == -1)
	key = "lean_right"
	for _=1,fps/2 do
		local last = p.lean
		p:update_lean(1/fps)
		assert(p.lean>=last and p.lean<=1 and (p.lean-last)*fps<20)
	end
	assert(p.lean==1)
	key = ""
	for _=1,fps/2 do p:update_lean(1/fps) end
	assert(p.lean==0 and p.lean_x==0)
end
print("Jump momentum, rapid hops and lean reversals passed")

-- Rotate the camera through a full turn while holding the same movement input.
local function ride(side, speed)
	local p = jumper()
	p.body.on_floor = false
	p.pitch,p.jumpLimit = 0,3
	p.body.vel,p.body.real = forward*speed,forward*speed
	p.world:add(CF.new(side,1,0),V.new(1,8,120))
	local sound = {play=function() end,stop=function() end}
	local wall = setmetatable({player=p,scrape=sound,kick=sound,coyote=0},Wall)
	p.wall = wall
	wall:try_grab(forward)
	assert(wall.riding and not p.jumpLimit)
	return p,wall
end
key = "forward"
for _,side in {-1,1} do
	for _,speed in {9,12.5,17} do
		for _,yaw in {0, math.pi/2, -math.pi/2, math.pi} do
			local p,wall = ride(side,speed)
			for i=1,36 do
				p.yaw = i*math.pi/18
				wall:update(1/60,mathx.rotY(p.yaw).LookVector)
				assert(wall.riding and wall.tangent:Dot(forward)>.99)
				wall:move(1/60)
				p.body.real = p.body.vel
				p.body.pos += p.body.vel/60
			end
			p.yaw = yaw
			local before = mathx.flat(p.body.vel).Magnitude
			wall:jump()
			local out = mathx.flat(p.body.vel)
			assert(out.Magnitude>=before-.001 and out:Dot(wall.normal)>0)
			assert(not p.jumpLimit)
			p:jump(out.Unit)
			assert(math.abs(mathx.flat(p.body.vel).Magnitude-out.Magnitude)<.002)
		end
	end
	local p,wall = ride(side,14)
	wall:move(1/60)
	wall:release()
	wall.coyote = 0
	local speed = mathx.flat(p.body.vel).Magnitude
	p:jump(forward)
	assert(mathx.flat(p.body.vel).Magnitude>=speed-.001)
end
print("Wall ride free look, kick momentum and delayed jump passed")

-- Exercise the pending wall action as well as manual slide requests.
for _,cd in {1.5,.4,.001,0} do
 for _,bypass in {false,true} do
  local p=fixture()
  p.sliding=false
  p.since_slide=2
  p.slide_cooldown=cd
  p.admin={slide=bypass}
  p.sprint_speed=function()return 9 end
  local starts=0
  p.slide_audio={play=function()starts+=1 end,stop=function()end}
  local wall=setmetatable({player=p,action="slide",flight=true},Wall)
  assert(wall:landed() and not wall:landed())
  p:start_slide(forward)
  assert(p.sliding==(cd==0 or bypass) and p.slide_cooldown==cd)
  if not p.sliding then
   assert(starts==0 and p.height==1.9)
   p.slide_cooldown=0
   p:start_slide(forward)
  end
  p:start_slide(-forward)
  assert(p.sliding and p.slide_dir==forward and starts==1)
 end
end
print("OK pending wall slides respect the cooldown and Instant Slide")
