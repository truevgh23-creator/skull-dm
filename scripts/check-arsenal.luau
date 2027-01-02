-- Run real pose, reload and attachment code without a Studio client.
local load = require("./test-runtime")
local roblox = require("@lune/roblox")
local V,CF = roblox.Vector3,roblox.CFrame
local Guns,Arsenal,Mods = load("Guns"),load("Arsenal"),load("Mods")
local Weapon,Stance,Rules = load("Weapon"),load("Stance"),load("Rules")
local stats = Arsenal.GUNS
assert(stats.awp.damage==150 and stats.awp.mag==5 and stats.awp.zoom==5)
assert(stats.badger.mag==20 and stats.badger.kick > stats.ak.kick)
assert(stats.val.delay < stats.rifle.delay and stats.val.damage < stats.rifle.damage)
assert(stats.mp7.move > stats.smg.move)
assert(stats.fiveseven.mag==10 and stats.fiveseven.move==1)
local head = math.round(stats.fiveseven.damage*Rules.ZONE.head)
assert(math.ceil((Rules.MAX_SHIELD+Rules.MAX_HP)/head)==5)
assert(stats.duals.fire=="pellets" and not stats.duals.shove and stats.duals.mag==4)
assert(stats.revolver.mag==5 and stats.revolver.kick>1)
assert(stats.flamethrower.damage<14)
local function no() return false end
local function one() return 1 end
local model = load("Stickman").new()
local skin = roblox.Color3.new(.72,.58,.47)
local player = {
	model=model, body={pos=V.zero,on_floor=true,real=V.zero}, wall={blend=0,side=1},
	world=load("World").new(), utility={lower=0,holding=no,throwReady=no},
	pivot_y=.78,pitch=0,yaw=0,slide_blend=0,lean_x=0,lean=0,land=0,
	model_world=function() return CF.identity end, perks={more=one,less=one},
}
local w = setmetatable({
	player=player,recoilState=load("Recoil").new(),specs={},lobby="",ads_k=0,draw_k=0,third_aim=0,lobby_blend=0,
	walk=0,side_now=.9,reload_blend=0,reload_t=0,reload_left=0,equip_left=0,
	arm=V.new(.9,0,0),arm_length=2.1,cam_rot=CF.identity,fp=0,
	cam_kick=V.zero,shake=0,punch=0,roll=0,gun_kick=0,sg_kick=0,slide_kick=0,
	mag_bump=0,pump_time=10,charge=0,flash=0,bolt_jolt=V.zero,draw=0,drum=0,spin_angle=0,
	kicks={0,0},stance_state={},wall_hand=Guns.hand(model.upper,V.zero,skin,"fist"),
	reload_sounds={},reload_audio={play=no},launcher={visible=false},
},Weapon)
load("Config").values.cam_side=.9
load("Fx").drop = no
local fx = load("Fx")
fx.flash,fx.tracer,fx.smoke = no,no,no
load("Config").values.shake = 0
local others = setmetatable({},load("Others"))
local count = 0
for _,kind in Arsenal.ORDER do
	local parts = Guns[kind](model.upper,skin)
	local spec = Mods.spec(kind,{})
	w.item = {kind=kind,parts=parts,ammo=0,mag_size=spec.mag}
	w.specs[kind] = spec
	model:animate(1/60,V.zero,0)
	w:pose_gun(false,1/60,false)
	if Stance.longGun[kind] then assert(parts.node.cf.X<.2,kind) end
	-- Every optic stays on the crosshair during lean and visual recoil.
	local tilted=CF.new(-.45,.78,0)*CF.Angles(.1,.18,.1)
	local function checkOptic()
		w.fp,w.sightKick=1,1
		w:view_model(tilted,CF.identity)
		local point=assert(parts.optic or parts.scopeAxis,kind)
		local axis=tilted:PointToObjectSpace(parts.node:world(CF.identity)*point)
		assert(math.abs(axis.X)+math.abs(axis.Y)<.001 and axis.Z<0,kind)
		w.fp,w.sightKick=0,0
		w:view_model(tilted,CF.identity)
	end
	if spec.zoom then checkOptic() end
	for _,sight in Mods.options(kind,"sight") do
		local equipped = {sight=sight}
		Guns.attach(parts,kind,equipped)
		w.specs[kind] = Mods.spec(kind,equipped)
		checkOptic()
	end
	Guns.attach(parts,kind,{})
	w.specs[kind] = spec
	if kind=="mp7" then
		player.sprinting = true
		for _=1,20 do w:pose_gun(false,1/60,false) end
		assert(model.carry>.99 and not parts.left_hand.visible)
		player.sprinting = false
		for _=1,20 do w:pose_gun(false,1/60,false) end
		assert(model.carry<.01 and parts.left_hand.visible)
	end
	if spec.fire~="melee" and not spec.total then
		w:start_reload()
		local dt = w.reload_left/90
		local previous
		for i=1,91 do
			w:update_reload(dt,false)
			w.reload_blend = math.clamp(math.min(w.reload_t,1-w.reload_t)*8,0,1)
			w:pose_gun(true,dt,false)
			if previous and Stance.longGun[kind] then
				assert((parts.node.cf.Position-previous).Magnitude<.065,kind.." jumped during reload")
			end
			previous = parts.node.cf.Position
			assert(w.left_pos.Magnitude<3 and w.right_pos.Magnitude<3,kind)
			if kind=="hunter" and i==56 then
				assert(parts.cylinder.cf.X<-.1 and parts.loader.visible)
			elseif kind=="duals" and i==36 then
				assert(parts.barrels[1].cf.X>.65 and parts.barrels[2].cf.X<-.65)
			end
		end
		assert(w.item.ammo==spec.mag and w.reload_left<=0,kind)
		if kind=="duals" then
			assert(parts.barrels[1].visible and parts.barrels[1].cf==CF.identity)
			w.side,w.shots,w.recoilState = 2,0,load("Recoil").new()
			w.boom_audio,w.boom_sounds = {play=no},{1}
			w.trace = function(_,forward) return {origin=V.zero,point=forward*50,distance=50,sky=true} end
			w.on_shot = function(id,points) assert(id==kind and #points==spec.pellets) end
			for i=1,4 do
				w:shoot()
				assert(w.item.ammo==4-i and w.side==2-i%2 and w.kicks[w.side]==1)
			end
			assert(player.body.real==V.zero)
			w.trace,w.on_shot=nil,nil
			w.sg_kick,w.pump_time,w.flash=0,10,0
		end
		count+=1
	end
	local remote = {model=model,flags=0,slot=1,guns={parts},loadout={kind},stance={},kicks={0,0},
		draw_k=1,wall=0,wall_side=1,reload=0,pose_yaw=0,model_yaw=0,kick=0,pos=V.zero,
		wall_hand=w.wall_hand,drum=0}
	for _,t in {0,.18,.4,.55,.72,.93,0} do
		remote.reload_t,remote.reload=t,if t==0 then 0 else 1
		others:pose_gun(remote,0,1/60)
	end
	parts.node:remove()
end
-- Long Hunter: после выстрела курок спущен, прокрутка его взводит и успевает внутри задержки выстрела
do
	local parts = Guns.hunter(model.upper,skin)
	local function cocked(since,ammo)
		local hand = Stance.parts(parts,"hunter",{t=0,ammo=ammo,since=since,belt=V.zero,kick={0,0}})
		-- левая рука взвод не трогает
		assert((hand-parts.left_rest).Magnitude<.001)
		return (parts.hammer.cf:ToOrientation())
	end
	assert(Stance.SPIN.to<stats.hunter.delay)
	assert(cocked(0,4)<-.5 and cocked(Stance.SPIN.from,4)<-.5)
	assert(math.abs(cocked(stats.hunter.delay,4))<.001)
	-- пустой барабан: курок остаётся спущенным до перезарядки
	assert(cocked(10,0)<-.5)
	local mid = Stance.spin((Stance.SPIN.from+Stance.SPIN.to)/2)
	assert(math.abs(mid+math.pi)<.001 and Stance.spin(0)==0 and Stance.spin(stats.hunter.delay)==0)
	parts.node:remove()
end
print("Stats, idle holds, AWP alignment, MP7 sprint and reloads passed",count)
