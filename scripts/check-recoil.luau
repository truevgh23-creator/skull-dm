local load = require("./test-runtime")
local roblox = require("@lune/roblox")
local V, CF = roblox.Vector3, roblox.CFrame
local Recoil, Weapon = load("Recoil"),load("Weapon")
local mods, arsenal = load("Mods"),load("Arsenal")
local values = load("Config").values

local function setup(id,ads,equipped)
	local spec = mods.spec(id,equipped or {})
	local player = {
		pitch=0,yaw=0,body={real=V.zero,pos=V.zero},pivot_y=0,lean_x=0,
		perks={less=function() return 1 end},model={shot=function() end},
	}
	local w = setmetatable({
		player=player,shots=0,side=1,recoilState=Recoil.new(),ads_k=ads,
		arm=V.zero,arm_length=0,cam_rot=CF.identity,fp=0,cam_fov=65,
	},Weapon)
	return w,player,spec
end

local tested = 0
for _,id in arsenal.ORDER do
	local w,p,spec = setup(id,0)
	if spec.fire=="flame" or spec.fire=="melee" then continue end
	w:recoil(id,spec)
	local peak,roll,pulse = 0,0,0
	for _=1,60 do
		w.recoilState:step(p,1/60)
		local base = w:camera_cframe()
		values.shake = 1
		local shaken,fov = w:render_camera(w:pivot(),1)
		assert((base.LookVector-shaken.LookVector).Magnitude<math.rad(1.2) and math.abs(fov-65)<2.5,id)
		pulse=math.max(pulse,math.abs(fov-65))
		values.shake = 0
		assert(w:render_camera(w:pivot(),1)==base,id)
		roll = math.max(roll,math.abs(w.recoilState.roll))
		peak = math.max(peak,p.pitch)
	end
	assert(pulse>0 and w.recoilState.pulse==0,id)
	assert(roll>0 and roll<1.4 and w.recoilState.roll==0,id)
	assert(w.recoilState.tilt==0 and w.recoilState.turn==0,id)
	assert(p.pitch>=0 and p.pitch<peak and w.recoilState.back==0,id)
	tested+=1
end

local function burst(fps,compensate,ads,mods)
	local w,p,spec = setup("rifle",ads,mods)
	local state = w.recoilState
	local peak,roll = 0,0
	for _=1,12 do
		w:recoil("rifle",spec)
		for _=1,fps/10 do
			local old = p.pitch
			state:step(p,1/fps)
			peak = math.max(peak,p.pitch)
			roll = math.max(roll,math.abs(state.roll))
			if compensate then
				state:compensate(p.pitch-old)
				p.pitch = old
			end
		end
	end
	for _=1,fps do
		state:step(p,1/fps)
		if compensate then assert(p.pitch>=-1e-7,"camera pulled below target") end
	end
	return math.deg(peak),math.deg(p.pitch),math.deg(p.yaw),roll
end
local peak,after,yaw,hipRoll = burst(60,false,0)
for _,fps in {30,60,120,240} do
	local up,rest,side = burst(fps,false,0)
	assert(math.abs(up-peak)<.002 and math.abs(rest-after)<.002 and math.abs(side-yaw)<.002)
	local _,controlled = burst(fps,true,0)
	assert(math.abs(controlled)<.01)
end
local aimed,_,_,adsRoll = burst(60,false,1)
assert(aimed<peak and adsRoll<hipRoll)
assert(burst(60,false,1,{stock="heavystock"})<aimed)
local w,p,spec = setup("awp",1)
p.pitch = .9
w:recoil("awp",spec)
for _=1,90 do w.recoilState:step(p,1/60) end
assert(math.abs(p.pitch-.9)<1e-6)
print("Recoil, return, pitch limit and cosmetic shake passed",tested)
print(string.format("12 rifle shots: hip %.2f ADS %.2f, peak roll %.3f / %.3f degrees",peak,aimed,hipRoll,adsRoll))

-- Range KICK is the last impulse, even mid-burst with residual spring motion.
local checked=0
for _,id in arsenal.ORDER do
	if arsenal.GUNS[id].fire=="melee" or arsenal.GUNS[id].fire=="flame" then continue end
	for _,ads in {0,1} do
		local w,p,spec=setup(id,ads)
		p.rangeHud={}
		p.body.real=V.new(4,0,0)
		p.perks.less=function() return .85 end
		for i=1,5 do
			local r=w.recoilState
			local x,y=r.x,r.y
			w:recoil(id,spec)
			local kick=math.sqrt((r.x-x)^2+(r.y-y)^2)
			assert(kick>0 and math.abs(p.rangeHud.lastKick-kick)<1e-6,id)
			r:step(p,1/60)
			checked+=1
		end
	end
end
print("Range shot impulses checked",checked)

do
	local gun,player,spec=setup("rifle",1)
	gun.item,gun.specs={kind="rifle"},{rifle=spec}
	local first=gun:hip_angle()
	gun.shots=10
	local burstAngle=gun:hip_angle()
	player.body.real=V.new(6,0,0)
	assert(first>.16 and first<burstAngle and burstAngle>.30 and burstAngle<gun:hip_angle() and gun:hip_angle()<.4)
	local moving=gun:hip_angle()
	gun.specs.rifle=mods.spec("rifle",{sight="prism3"})
	assert(gun.specs.rifle.zoom==3 and gun:hip_angle()==moving)
	gun.specs.awp=mods.spec("awp",{})
	gun.item.kind="awp"
	assert(gun:hip_angle()<.08)
	local left,right=false,false
	for i=0,12 do
		local state=Recoil.new()
		local x=state:fire("rifle",spec,i,1,1,0,1)
		left=left or x<0
		right=right or x>0
		if x~=0 then
			state:compensate(0,math.rad(-x))
			assert(state.x==x)
			state:compensate(0,math.rad(x))
			assert(math.abs(state.x)<math.abs(x))
		end
	end
	assert(left and right)
	print("ADS bloom and horizontal counter-steering passed")
end
