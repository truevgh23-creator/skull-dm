local load = require("./test-runtime")
local roblox = require("@lune/roblox")
local V, CF = roblox.Vector3, roblox.CFrame
local Weapon, Guns, Stance = load("Weapon"),load("Guns"),load("Stance")
local model = load("Stickman").new()
local values = load("Config").values
values.aim_view,values.cam_distance,values.cam_side,values.cam_shoulder = 2,2.1,.9,1
values.cam_height,values.fov,values.shake = .05,80,0
local player = {
	model=model, body={pos=V.zero,on_floor=true}, wall={blend=0,side=1},
	world=load("World").new(), utility={boost=0}, pivot_y=.78,
	pitch=0,yaw=0,slide_blend=0,lean_x=0,lean=0,land=0,
}
local spec = {fov=50}
local weapon=setmetatable({
	player=player,recoilState=load("Recoil").new(),specs={rifle=spec},item={kind="rifle"},lobby="",ads_k=1,cameraAim=1,cameraSpeed=0,
	walk=0,fov_wide=80,side_now=.9,reload_blend=0,reload_t=0,
	cam_kick=V.zero,shake=0,punch=0,roll=0,
},Weapon)
for _,side in {-1,1} do
	values.cam_shoulder=side
	weapon.side_now=.9*side
	weapon:shake_camera(1/60)
	local camera=weapon:camera_cframe()
	assert(math.abs(camera.X*side-.774)<.001 and math.abs(camera.Z-1.386)<.001 and math.abs(camera.Y-.725)<.001)
	assert(camera.LookVector:Dot(V.new(0,0,-1))>.999)
	weapon.ads_k,weapon.cameraAim=0,0
	weapon:shake_camera(1/60)
	local hip=weapon:camera_cframe()
	assert(math.abs(hip.X*side-.9)<.001 and math.abs(hip.Z-2.1)<.001)
	weapon.ads_k,weapon.cameraAim=1,1
	player.world:add(CF.new(.75*side,.7,0),V.new(.1,2,3))
	player.world:add(CF.new(0,.7,1.1),V.new(3,2,.1))
	weapon:shake_camera(1/60)
	local blocked=weapon:camera_cframe()
	assert(math.abs(blocked.X*side-.5)<.001 and math.abs(blocked.Z-.85)<.001)
	local edge=weapon:render_camera(weapon:pivot(),0)
	assert(math.abs(edge.X)<=.501 and edge.Z<=.851)
	player.world=load("World").new()
	for frame=1,36 do
		weapon:shake_camera(1/60)
		local clear=weapon:camera_cframe()
		assert(clear.Z>=blocked.Z-.0001 and clear.Z-blocked.Z<.1)
		assert(math.abs(clear.X-blocked.X)<.06)
		blocked=clear
	end
	assert(math.abs(blocked.X*side-.774)<.001 and math.abs(blocked.Z-1.386)<.001)
end
spec.sight="scope"
weapon:shake_camera(1/60)
assert(weapon.fp>0 and weapon.fp<.2)
for _=1,36 do weapon:shake_camera(1/60) end
assert(weapon.fp==1 and weapon:camera_cframe().Z==0)
spec.sight=nil
values.aim_view=1
weapon:shake_camera(1/60)
assert(weapon.fp==1)
values.aim_view=2
for _,fps in {30,60,120} do
	weapon.ads_k,weapon.cameraAim,weapon.cameraSpeed=0,0,0
	weapon:shake_camera(1/fps)
	for _,target in {1,0} do
		weapon.ads_k=target
		for i=1,fps do
			local old=weapon:camera_cframe()
			local fov=weapon.cam_fov
			local previous=weapon.cameraAim
			weapon:shake_camera(1/fps)
			assert(math.abs(target-weapon.cameraAim)<=math.abs(target-previous))
			local nextView=weapon:camera_cframe()
			local pivot=weapon:pivot()
			local mid,midFov=weapon:render_camera(pivot,.5)
			if previous~=weapon.cameraAim then
				assert((mid.Position-old.Position:Lerp(nextView.Position,.5)).Magnitude<.0001)
				assert(math.abs(midFov-(fov+weapon.cam_fov)*.5)<.0001)
			end
			local rotated=pivot*CF.Angles(0,.7,0)
			assert(weapon:render_camera(rotated,.5).LookVector:Dot(rotated.LookVector)>.999)
		end
		assert(weapon.cameraAim==target)
	end
	-- Reverse before settling and check that motion stays bounded.
	for frame=1,fps do
		weapon.ads_k=if math.floor(frame*10/fps)%2==0 then 1 else 0
		local previous=weapon.cameraAim
		weapon:shake_camera(1/fps)
		assert(math.abs(previous-weapon.cameraAim)*fps<13)
	end
end
print("Zoom interpolation, rapid reversals and mouse rotation passed")

-- Verify fixed-tick interpolation outside ADS, including roll and FOV.
weapon.ads_k,weapon.cameraAim,weapon.cameraSpeed=0,0,0
weapon:shake_camera(1/60)
player.sprinting,player.lean,player.lean_x=true,1,.45
for _=1,15 do
	local old,fov=weapon:camera_cframe(),weapon.cam_fov
	-- Lean is read directly from the player, so save the last sampled offset.
	local offset=weapon.lastCameraOffset
	weapon:shake_camera(1/60)
	for _,alpha in {0,.25,.5,.75,1} do
		local pivot=weapon:pivot()*CF.Angles(.17,.61,0)
		local cam,midFov=weapon:render_camera(pivot,alpha)
		local localView=pivot:ToObjectSpace(cam)
		assert((localView.Position-offset:Lerp(weapon.lastCameraOffset,alpha)).Magnitude<.0001)
		assert(localView.UpVector:Dot(old.Rotation:Lerp(weapon.cam_rot,alpha).UpVector)>.99999)
		assert(math.abs(midFov-(fov+(weapon.cam_fov-fov)*alpha))<.0001)
	end
end
player.sprinting,player.lean,player.lean_x=false,0,0

-- Strafe past a thin pillar behind the right shoulder.
player.world:add(CF.new(1.7,.8,1.3),V.new(.4,3,.2))
local shortest,largest,early=3,0,false
for frame=0,60 do
	local x=frame*.1
	player.body.pos=V.new(x,0,0)
	local last=weapon.arm_length
	weapon:shake_camera(1/60)
	if x<.59 and weapon.arm_length<2.08 then early=true end
	local origin=weapon:pivot():PointToWorldSpace(weapon.arm)
	assert(not player.world:raycast(origin,weapon:camera_cframe().Position),"camera behind pillar")
	if origin.X>=1.501 and origin.X<=1.899 then assert(weapon.arm_length<=1.001) end
	shortest=math.min(shortest,weapon.arm_length)
	largest=math.max(largest,math.abs(last-weapon.arm_length))
end
assert(early and shortest<=1.001 and largest<.5 and math.abs(weapon.arm_length-2.1)<.001)
player.body.pos=V.new(40,0,0)
weapon:shake_camera(1/60)
assert(weapon.prevCameraOffset==nil)
print("Camera tick interpolation, corner approach and teleport reset passed")
for _,fps in {30,60,120} do
	model:acrobat("flip")
	local last=CF.identity
	for frame=1,fps do
		model:animate(1/fps,V.new(0,0,-9),0,0,1)
		local _,angle=last:ToObjectSpace(model.root.cf):ToAxisAngle()
		assert(math.abs(angle)<18/fps)
		last=model.root.cf
		if frame==math.floor(.25*fps) then
			assert(model.flipFold>.99 and last.UpVector.Y<-.9)
			for _,leg in model.legs do
				assert(leg[1].cf.Y>.08 and leg[3].cf.Y>-.4)
			end
		end
		if not model.trick then
			assert(frame/fps>=.499 and frame/fps<.50+1.01/fps)
			break
		end
	end
	assert(model.root.cf==CF.identity and model.flipFold==0)
end
print("Shoulder camera, scope, first person and flip timing passed")
local rifle=Guns.rifle(model.upper,roblox.Color3.new(1,1,1))
for _,sprinting in {true,false} do
	local _,poles=Stance.body("rifle",{t=0,sprint=sprinting,ready=1})
	model.poles=poles
	for i=1,60 do
		model:animate(1/60,V.new(0,0,if sprinting then -10 else 0),0)
		local pos,angles=Guns.sprint_pose(model.phase)
		rifle.node.cf=if sprinting then load("Mathx").euler(angles.X,angles.Y,angles.Z)+pos
			else model.upper.cf.Rotation:Inverse()+Guns.shoulder("rifle")
		Guns.keep_out(rifle,model,if sprinting then 0 else 1)
		model:hold(rifle.node,rifle.left_rest,rifle.right_rest)
		local upper,lower=model.arms[2][1].cf,model.arms[2][2].cf
		local support=Stance.support(sprinting,1,if sprinting then 0 else 1,if sprinting then 0 else 1)
		model:hold(rifle.node,rifle.left_rest,rifle.right_rest,support)
		assert(model.arms[2][1].cf==upper and model.arms[2][2].cf==lower)
		if sprinting then
			local left=model.arms[1]
			assert(left[1].cf.LookVector:Dot(left[2].cf.LookVector)<.8)
		end
		for _,arm in model.arms do
			local limit = if i<=8 then .41 else .35
			assert(arm[1].size.Z<limit and arm[2].size.Z<limit)
		end
	end
end
print("Rifle sprint and shoulder grip passed")

-- Lobby hands are independent of weapon geometry and disappear on deployment.
local actor = load("Stickman").new()
local lobby = setmetatable({
	player={model=actor}, specs={}, fp=0, launcher={}, hookHand={}, wall_hand={},
}, Weapon)
local pair
for _,kind in load("Arsenal").ORDER do
	local parts = Guns[kind](actor.upper,roblox.Color3.new(1,1,1))
	lobby.item = {kind=kind,parts=parts}
	lobby.lobby = "rest"
	actor.lobbyRest = 1
	for _,t in {0,3,8,11,12.99} do
		actor.idle_time = t
		actor:animate(1/60,V.zero,0)
		lobby:view_model(CF.identity,CF.identity)
		assert(not parts.node.visible and actor.lobbyHands.visible,kind)
		pair = pair or actor.lobbyHands
		assert(pair == actor.lobbyHands and #pair.children == 2)
		for i,hand in pair.children do
			local side = if i==1 then -1 else 1
			assert(math.abs(hand.cf.Y-.055)<.03 and hand.cf.X*side>.19,kind)
			assert(actor.arms[i][1].cf.X*side > .31,kind)
		end
	end
	lobby.lobby = ""
	lobby:view_model(CF.identity,CF.identity)
	assert(parts.node.visible and not pair.visible,kind)
	parts.node:remove()
end
print("Unarmed lobby pose and weapon restoration passed")

local mathx = load("Mathx")
for _,fps in {30,60,120} do
	for _,mode in {"roll","landing","slide","interrupt"} do
		local m = load("Stickman").new()
		local dt,v = 1/fps,V.new(0,0,-10)
		for _=1,fps do m:animate(dt,v,0) end
		if mode~="slide" then m:acrobat(if mode=="roll" then "roll" else "flip") end
		local sl,sv,air,av = 0,0,0,0
		for i=1,fps do
			local before,hips = m.root.cf,m.upper.cf.Position
			if mode=="landing" and i==math.floor(.34*fps) then m:acrobat("roll") end
			local sliding = mode=="slide" or (mode=="interrupt" and i*dt>.24)
			sl,sv = mathx.damp(sl,sv,if sliding then 1 else 0,25,dt)
			air,av = mathx.damp(air,av,if m.trick=="flip" then 1 else 0,34,dt)
			m:animate(dt,v,0,sl,air)
			local _,angle = before:ToObjectSpace(m.root.cf):ToAxisAngle()
			assert(math.abs(angle)*fps<22,mode)
			assert((m.upper.cf.Position-hips).Magnitude*fps<11,mode)
		end
		assert(m.root.cf==CF.identity and m.flipFold==0,mode)
	end
end
print("Roll, early touchdown, sprint to slide and interruptions passed")


-- Both shoulders, incl. opposite-side peeks, must clear the avatar and
-- restore the saved shoulder. The eye still respects a wall on the left.
player.world=load("World").new()
player.body.pos=V.zero
player.pitch,player.yaw,player.lean,player.lean_x=0,0,0,0
weapon.ads,weapon.ads_k,weapon.reload_left=0,0,0
spec.ads,spec.reload=.22,1.6
local function advance(seconds,held,fps)
	for i=1,math.ceil(seconds*fps) do
		weapon:update_aim(1/fps,held)
		weapon:shake_camera(1/fps)
	end
end
for _,shoulder in {-1,1} do
	values.cam_shoulder,values.aim_view=shoulder,2
	for _,lean in {-1,1} do
		player.lean,player.lean_x=lean,.45*lean
		advance(.65,true,60)
		local cam=weapon:camera_cframe()
		assert(cam.X*lean>.91 and weapon.fp==0)
		player.lean,player.lean_x=0,0
		advance(.65,false,60)
		assert(math.abs(weapon:camera_cframe().X-.9*shoulder)<.001)
	end
end
player.lean,player.lean_x=-1,-.45
player.world:add(CF.new(-.85,.7,0),V.new(.1,2,4))
advance(.5,true,60)
assert(math.abs(weapon:camera_cframe().X+.6)<.001)
player.world=load("World").new()
for _,fps in {30,60,120} do
	for _,forced in {true,false} do
		spec.sight=if forced then "scope" else nil
		values.aim_view=if forced then 2 else 1
		advance(.8,true,fps)
		assert(weapon.fp==1 and math.abs(weapon:camera_cframe().X+.45)<.001)
		weapon:start_reload()
		advance(.12,true,fps)
		assert(not weapon.aiming and weapon.fp<.12)
		advance(.32,true,fps)
		assert(weapon.fp==0 and weapon.ads==0 and weapon:camera_cframe().Z>1.8)
		weapon:stop_reload()
		advance(.7,false,fps)
		assert(weapon.fp==0)
		advance(.7,true,fps)
		weapon:start_reload()
		advance(.4,true,fps)
		weapon:stop_reload()
		advance(.7,true,fps)
		assert(weapon.fp==1 and values.aim_view==(if forced then 2 else 1))
	end
end
print("Lean clearance, shoulder restore, scoped reload and held aim passed")


-- Screen displacement at the reticle stays constant through optical zoom.
-- Sample between simulation ticks, including a quick release and re-aim.
values.aim_sens,values.aim_view=1,1
player.lean,player.lean_x=0,0
local function projection(fov)
	return math.tan(math.rad(fov)*.5)
end
for _,base in {65,80,95} do
	values.fov=base
	for _,power in {1,2,3,5} do
		spec.sight=nil
		spec.zoom=if power>1 then power else nil
		advance(1,false,60)
		for _,held in {true,false,true} do
			for i=1,(if held then 44 else 6) do
				weapon:update_aim(1/60,held)
				weapon:shake_camera(1/60)
				for _,alpha in {0,.25,.5,.75,1} do
					local _,fov=weapon:render_camera(weapon:pivot(),alpha)
					local scale=weapon:look_scale()
					assert(math.abs(scale*projection(base)/projection(fov)-1)<1e-5)
				end
			end
		end
		local steady=weapon:look_scale()
		if spec.zoom then assert(math.abs(steady-1/power)<1e-5) end
		values.aim_sens=.72
		assert(math.abs(weapon:look_scale()-steady*.72)<1e-6)
		values.aim_sens=1
	end
end
player.sprinting=true
advance(1,false,60)
weapon:render_camera(weapon:pivot(),1)
assert(weapon:look_scale()==1)
print("Linear aim sensitivity, zoom reversals, scopes and sprint passed")

-- The thigh leads the boot. Contact comes before the leg retracts and plants.
for _,fps in {30,60,120} do
	local rig=load("Stickman").new()
	local leg=rig.legs[2]
	local function pose(t)
		rig.kickStart=os.clock()-t
		rig:animate(1/fps,V.zero,0)
		local knee=leg[1].cf.Position+leg[1].cf.LookVector*(leg[1].size.Z-.04)/2
		return knee,leg[3].cf.Position
	end
	local knee,boot=pose(.155)
	assert(knee.Y>.22 and boot.Z>-.39 and boot.Y<knee.Y-.4)
	local impact,heel=pose(.245)
	assert(heel.Z< -1.08 and heel.Y>-.02 and impact.Y<knee.Y,tostring(heel).." "..tostring(impact))
	local _,back=pose(.415)
	assert(back.Z>-.45 and back.Y<0)
	local previous
	for frame=0,math.ceil(.58*fps) do
		local _,foot=pose(frame/fps)
		if previous then assert((foot-previous).Magnitude<23/fps) end
		assert(math.abs(leg[1].size.Z-.54)<.002 and math.abs(leg[2].size.Z-.58)<.002)
		previous=foot
	end
	assert(rig.kickStart==nil and previous.Y<-.84)
end
print("Kick chamber, strike, retraction and stable limb lengths passed")
