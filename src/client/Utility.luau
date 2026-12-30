local Impulse=require(script.Parent.Impulse)
local Dart = require(script.Parent.Dart)
local Arena=require(script.Parent.Arena)
-- Приблуды на клавише G (вкладка UTILITY): крюк-кошка, световая граната и стимулятор
local Mathx = require(script.Parent.Mathx)
local Config = require(script.Parent.Config)
local Input = require(script.Parent.Input)
local Audio = require(script.Parent.Audio)
local Sounds = require(script.Parent.Sounds)
local Guns = require(script.Parent.Guns)
local Fx = require(script.Parent.Fx)

local V = Vector3.new
local C = Color3.new
local S = Mathx.S
local exp, max = math.exp, math.max

local Utility = {}
Utility.__index = Utility

local Gadgets=require(script.Parent.GadgetRules)
local GRIP = Gadgets.grapple
Utility.ORDER = Gadgets.order
Utility.LIST = {
	dart = {title="Venom Dart",tag="VENOM",cooldown=Dart.cooldown,color=C(.61,1,.06),
		about="Quick-fire a 35 damage dart. Poison locks sprint, stamina and gadgets for 4s.",
		how="Aim and press the gadget key."},
 blink={title="Teleport",tag="BLINK",cooldown=14,color=C(.23,.89,1),about="Throw a low-gravity grenade. Warp to its second bounce.",how="Select, hold RMB to preview, then LMB to throw."},
	impulse = { title="Impulse Grenade", tag="PULSE", cooldown=Impulse.cooldown, color=Impulse.color,
		about="Launch yourself or knock enemies away on impact. No damage.",
		how="Hold RMB to preview. LMB to throw. Aim just behind your feet to jump forward." },
	grapple = { title = "Suction Grappler", tag = "GRIP", charges = GRIP.charges, cooldown = GRIP.reload, color = C(1,.31,.21),
		about = "Pull yourself past ledges. Fire again in midair to chain launches. Reloads after 15 shots.",
		how = "LMB to launch. Jump to detach early. Switch weapons or tap the gadget key to put it away." },
	flash = { title = "Flashbang", tag = "FLASH", cooldown = 18.0, color = C(1.0, 0.93, 0.55),
		about = "Blinds for up to 3 seconds anyone who looks at it, you too.",
		how = "Throw it around a corner and push. Pops after a second. Turn away to save your eyes." },
	stim = { title = "Stim", tag = "STIM", cooldown = 20.0, color = C(0.78, 0.42, 1.0),
		about = "A violent burst of speed for 1.2 seconds. You cannot shoot.",
		how = "Press the key. Close the gap, flank or run away." },
}
for id,spec in Gadgets.extra do
	Utility.LIST[id]=spec
end
Utility.RANGE = GRIP.range
Utility.HOOK_SPEED = GRIP.speed

local THROW_SPEED = 17.0
local STIM_TIME = 1.2
local STIM_SPEED = 1.8
local STIM_SLIDE = 1.35 -- подкат и так быстрый, ему прибавка скромнее
local TAIL = 0.55 -- шлейф крюка тянется ещё столько после отцепа
Utility.STIM_TIME = STIM_TIME

function Utility.equipped(): string
	if Config.rangeGadget and Utility.LIST[Config.rangeGadget] then return Config.rangeGadget end
	return if Utility.LIST[Config.values.utility] then Config.values.utility else "grapple"
end

function Utility.info()
	return Utility.LIST[Utility.equipped()]
end

-- Трос и крюк ----------------------------------------------------------------

local function part(parent: Instance, size: Vector3, color: Color3, material: Enum.Material?)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = material or Enum.Material.Metal
	p.Color = color
	p.Size = size * S
	p.Parent = parent
	return p
end

local Rope = {}
Rope.__index = Rope

function Utility.make_rope(folder: Instance)
	local model = Instance.new("Model")
	model.Name = "Rope"
	local steel = C(0.09, 0.1, 0.12)
	local rope = setmetatable({ folder = folder, model = model, shown = false }, Rope)
	rope.cord = part(model, V(0.03, 0.03, 1), steel)
	rope.core = part(model, V(0.012, 0.012, 1), Utility.LIST.grapple.color, Enum.Material.Neon)
	rope.hub = part(model, V(0.11, 0.11, 0.14), steel)
	rope.cup = {}
	for i,diameter in {.32,.255,.18,.11} do
		local ring=part(model,V(.043,diameter,diameter),if i==1 then C(.6,.06,.04) else Utility.LIST.grapple.color)
		ring.Shape=Enum.PartType.Cylinder
		rope.cup[i]=ring
	end
	rope.eye = part(model, V(0.06, 0.06, 0.04), Utility.LIST.grapple.color, Enum.Material.Neon)
	return rope
end

function Rope:draw(from: Vector3, to: Vector3)
	local span = to - from
	local length = span.Magnitude
	if length < 0.05 then
		self:hide()
		return
	end
	local along = CFrame.lookAt(to, to + span)
	local middle = CFrame.lookAt((from + to) / 2, to)
	self.cord.Size = V(0.03, 0.03, length) * S
	self.core.Size = V(0.012, 0.012, length) * S
	self.cord.CFrame = Mathx.studs(middle)
	self.core.CFrame = Mathx.studs(middle * CFrame.new(0, 0.018, 0))
	self.hub.CFrame = Mathx.studs(along * CFrame.new(0, 0, 0.06))
	self.eye.CFrame = Mathx.studs(along * CFrame.new(0, 0, 0.15))
	for i,ring in self.cup do
		ring.CFrame=Mathx.studs(along*CFrame.new(0,0,.02+(i-1)*.04)*CFrame.Angles(0,math.pi/2,0))
	end
	if not self.shown then
		self.shown = true
		self.model.Parent = self.folder
	end
end

function Rope:hide()
	if self.shown then
		self.shown = false
		self.model.Parent = nil
	end
end

function Rope:destroy()
	self.shown = false
	self.model:Destroy()
end

-- Своя приблуда --------------------------------------------------------------

function Utility.new(player)
	return setmetatable({
		player = player, charges = GRIP.charges, cycle = 0, cooldown = 0, total = 1, state = "", time = 0, anchor = Vector3.zero, flight = 0,
		was = false, stuck = 0, deny = 0, rope = nil, on_rope = nil, on_throw = nil, on_stim = nil, flash = nil, boost = 0, lower = 0, tail = 0,
		inject = nil, flashed = 0, syringe = nil,
		click_audio = Audio.player(Sounds.clicks(0.09, { { 0.0, 0.8, 1300, 90 } }, 0.0), -6, "UI", 2),
		launch_audio = Audio.player(player.jump_audio.stream, -6, "Moves", 2),
		hit_audio = Audio.player(player.land_audio.stream, -5, "Moves", 2),
		stim_audio = Audio.player(Sounds.shield_up(), -9, "UI", 2),
	}, Utility)
end

local function throwable()
	local id=Utility.equipped()
	return id=="blink" or id=="impulse"
end

function Utility:throwReady()
 return self.state=="target" and throwable()
end
function Utility:trackingOrb()
	return self.flightOrb ~= nil and not self.flightOrb.done
end

function Utility:previewPath()
	local orb = if self:trackingOrb() then self.flightOrb else nil
	local look = self.player.weapon:camera_cframe().LookVector
	local body, world = self.player.body, self.player.world
	local now = os.clock()
	if self.path and now < self.pathUntil and self.pathSource == orb and
		((orb and self.pathBounce==orb.bounces) or (not orb and self.pathLook:Dot(look)>.99999 and (self.pathOrigin-body.pos).Magnitude<.03)) then
		if orb then self.path[1].pos=orb.pos end
		return self.path
	end
	self.pathUntil = now + .025
	self.pathLook, self.pathOrigin = look, body.pos
	self.pathSource, self.pathBounce = orb, orb and orb.bounces
	if (orb and orb.impulse) or (not orb and Utility.equipped()=="impulse") then
		self.path=Impulse.path(world,orb or Impulse.launch(world,body.pos,look))
		return self.path
	end
	local g = if orb then {pos=orb.pos,vel=orb.vel,bounces=orb.bounces,start=orb.start,first=orb.first}
		else {pos=Arena.throwOrigin(world,body.pos,look),vel=look*12+V(0,2.4,0),bounces=0}
	local path = {{pos=g.pos}}
	local steps = math.max(1,math.ceil((8-(orb and orb.time or 0))*60))
	for i=1,steps do
		local previous = g.bounces
		local normal = Arena.advance(world,g)
		if normal or i==steps then
			local dest,ground,up = Arena.resolve(world,g,normal,body.pos)
			table.insert(path,{pos=g.pos,last=true,dest=dest,ground=ground,up=up,safe=dest~=nil})
			break
		elseif i%3==0 or g.bounces~=previous then
			table.insert(path,{pos=g.pos,bounce=g.bounces~=previous})
		end
	end
	self.path = path
	return path
end
function Utility:targeting(): boolean
	return self.state == "target"
end

function Utility:deselect()
	self.rearm=false
	self.followUp=0
	if self:targeting() then
		self.state, self.deny = "", 0
	end
end

function Utility:holding(): boolean
	return self.state == "fly" or self.state == "pull"
end

function Utility:pulling(): boolean
	return self.state == "pull"
end

function Utility:chest(): Vector3
	return self.player.body.pos + V(0, 0.35, 0)
end

-- Куда зацепится крюк, если выстрелить прямо сейчас (nil: некуда)
function Utility:find_anchor(): Vector3?
	local camera = self.player.weapon:camera_cframe()
	local from = camera.Position
	local hit = self.player.world:raycast(from, from + camera.LookVector * (Utility.RANGE + 8))
	if not hit then
		return nil
	end
	local distance = (hit.position - self:chest()).Magnitude
	if distance < 3 or distance > Utility.RANGE then
		return nil
	end
	local block=self.player.world:raycast(self:chest(),hit.position)
	if block and (block.position-hit.position).Magnitude>.1 then return nil end
	return hit.position
end

function Utility:refuse()
	self.deny = 0.4
end

function Utility:use()
	if self:poisoned() or self.cooldown > 0 or (throwable() and self:trackingOrb()) then
		self:refuse()
		return
	end
	local kind = Utility.equipped()
	if Gadgets.extra[kind] then
		self.request("activate")
		return
	end
	if kind == "grapple" then
		if self.cycle>0 or self.charges==0 or self:holding() then return end
		local anchor = self:find_anchor()
		if not anchor then
			self:refuse()
			return
		end
		self.waitRelease, self.rearm = true, true
		self.deny, self.cycle = 0, GRIP.cycle
		if not self.player.admin.abilities then
			self.charges-=1
			if self.charges==0 then self.cooldown,self.total=GRIP.reload,GRIP.reload end
		end
		self.state, self.time, self.anchor = "fly", 0, anchor
		self.flight = (anchor - self:chest()).Magnitude / GRIP.speed
		self.launch_audio.pitch_scale = 1.9
		self.launch_audio:play()
		if self.on_rope then
			self.on_rope(anchor)
		end
		return
	end
	local info = Utility.LIST[kind]
	self.cooldown, self.total = info.cooldown, info.cooldown
	if kind=="dart" then
		self.dartTime = 0
		self.player.weapon:stop_actions()
		self.player.weapon:stop_reload()
		self.player.weapon:stop_drink()
	elseif throwable() then
  self:deselect()
  self.thrown=.24 self.waitRelease=true
  local look=self.player.weapon:camera_cframe().LookVector
  self.launch_audio:play()
  if kind=="impulse" then self.onImpulse(look)
  elseif self.onBlink then self.onBlink(look) end
 elseif kind == "flash" then
		-- бросок по взгляду, чуть вверх; из руки, но не сквозь стену
		local look = self.player.weapon:camera_cframe().LookVector
		local chest = self:chest()
		local hand = chest + V(0, 0.3, 0)
		local origin = hand + look * 0.6
		local hit = self.player.world:raycast(hand, origin)
		if hit then
			origin = hand
		end
		local velocity = look * THROW_SPEED + V(0, 3.0, 0)
		self.launch_audio.pitch_scale = 1.15
		self.launch_audio:play()
		if self.flash then
			self.flash:throw(origin, velocity)
		end
		if self.on_throw then
			self.on_throw(origin, velocity)
		end
	else
		-- сначала укол: шприц в руке, перезарядка и зелье прерываются
		self.inject = 0
		self.player.weapon:stop_reload()
		self.player.weapon:stop_drink()
		self.click_audio.pitch_scale = 0.8
		self.click_audio:play()
		if self.on_stim then
			self.on_stim()
		end
	end
end

-- Игла вошла: отсюда начинается ускорение
function Utility:stab()
	self.boost = STIM_TIME
	self.flashed = 1
	self.click_audio.pitch_scale = 1.5
	self.click_audio:play()
	self.stim_audio.pitch_scale = 0.55
	self.stim_audio:play()
	-- в прыжке тоже разгоняемся, не дожидаясь земли
	local player = self.player
	player.air_speed = math.max(player.air_speed, player:run_speed())
	player.weapon.cam_kick += V(2.2, -1.4, 3.0)
	local neck = player.model.upper:world(player:model_world()) * V(-0.09, 0.5, 0)
	for _ = 1, 9 do
		Fx.bit({
			pos = neck, vel = V(Mathx.randf_range(-1.6, 0.4), Mathx.randf_range(-0.4, 1.8), Mathx.randf_range(-1.2, 1.2)),
			gravity = V(0, -4, 0), size = Vector3.one * Mathx.randf_range(0.018, 0.036), life = Mathx.randf_range(0.18, 0.34),
			colors = { C(1.0, 0.85, 1.0), C(0.75, 0.3, 1.0), C(0.3, 0.0, 0.8) }, shrink = true,
		})
	end
end

-- Во сколько раз быстрее бегаем и скользим под стимулятором
function Utility:speed_mult(): number
	return if self.boost > 0 then STIM_SPEED elseif (self.chainUntil or 0)>os.clock() then 1.12 else 1
end

function Utility:slide_mult(): number
	return if self.boost > 0 then STIM_SLIDE else 1
end

-- Руки заняты: на крюке, во время укола и под стимулятором стрелять нельзя
function Utility:busy(): boolean
	return self.dartTime ~= nil or (self.thrown or 0)>0 or self:targeting() or self:holding() or self.inject ~= nil or self.boost > 0
end

-- Каким цветом сейчас тянется шлейф копий
function Utility:trail(): string?
	if self.boost > 0 then
		return "purple"
	end
	return if self.tail > 0 then "blue" else nil
end

-- Auto-release leaves the launcher in hand for another shot in midair.
function Utility:release(jumped: boolean, chained: boolean?)
	if not self:holding() then
		return
	end
	local pulling = self.state == "pull"
	self.state = if (chained or jumped) and self.rearm and self.charges>0 then "target" else ""
	self.rearm=false
	if not self:targeting() then self.followUp=0 end
	if self.on_rope then
		self.on_rope(nil)
	end
	if not pulling then
		return
	end
	local player = self.player
	local body = player.body
	local flat = V(body.vel.X,0,body.vel.Z)
	local lift = math.clamp(body.vel.Y,-12,16)
	if jumped then
		lift = math.min(16,max(lift,6)+3)
		player.jump_audio.pitch_scale = 1.2
		player.jump_audio:play()
	end
	body.vel = flat * math.min(1,GRIP.carrySpeed/max(.001,flat.Magnitude)) + V(0,lift,0)
	-- Keep the air jump available.
	player.air_speed = max(Vector2.new(body.vel.X, body.vel.Z).Magnitude, player:run_speed())
	player.jumps_used = 1
end

function Utility:poisoned()
	return (self.poisonUntil or 0) > os.clock()
end

function Utility:cancel()
	self.followUp=0
	self.rearm=false
	self.dartTime = nil
	if self.player.model.dartGun then self.player.model.dartGun.visible = false end
	if self:holding() and self.on_rope then
		self.on_rope(nil)
	end
	self.state = ""
 self.flightOrb=nil self.pathSource=nil self.path=nil self.waitRelease=false self.thrown=0
	self.boost, self.lower, self.tail, self.flashed = 0, 0, 0, 0
	self.inject = nil
	if self.syringe then
		self.syringe.node.visible = false
	end
end

function Utility:reset()
	self.chainUntil,self.buffUntil,self.effectUntil,self.perfectReady=nil,nil,nil,nil
	self.poisonUntil = nil
	self:cancel()
	self.charges, self.cycle = GRIP.charges, 0
	self.cooldown, self.deny = 0, 0
end

-- Клавиша и перезарядка
function Utility:update(delta: number)
	local kick=Input.held("kick")
	if kick and not self.kickHeld and Input.captured() and not self.player.dead and os.clock()>=(self.kickAt or 0) then
		self.kickAt=os.clock()+.65
		self.player.model.kickStart=os.clock()
		if self.request then self.request("kick") end
	end
	self.kickHeld=kick
	if self.dartTime then
		local t = self.dartTime
		self.dartTime += delta
		if t < .13 and self.dartTime >= .13 then
			local weapon = self.player.weapon
			local info = weapon:trace(weapon:aim_forward(),self:chest())
			self.launch_audio.pitch_scale = 2.3
			self.launch_audio:play()
			if self.onDart then self.onDart(info) end
		end
		if self.dartTime >= .51 then self.dartTime = nil end
	end
	self.boost = max(self.boost - delta, 0)
	self.flashed = max(self.flashed - delta * 4, 0)
	if self.inject then
		local before = self.inject
		self.inject += delta
		if before < Guns.INJECT_AT and self.inject >= Guns.INJECT_AT then
			self:stab()
		end
		if before < Guns.INJECT_TOSS and self.inject >= Guns.INJECT_TOSS then
			self:drop_syringe()
		end
		if self.inject >= Guns.INJECT_TIME then
			self.inject = nil
		end
	end
	self.tail = if self:holding() then TAIL else max(self.tail - delta, 0)
	-- насколько опущен ствол, пока стрелять нельзя
	self.lower = math.clamp(self.lower + (if self:busy() then delta else -delta) * 9, 0, 1)
	if self.player.admin.abilities then self.perfectReady=nil end
	self.cycle=max(0,self.cycle-delta)
	self.followUp=max(0,(self.followUp or 0)-delta)
	self.cooldown = if self.player.admin.abilities then 0 else max(self.cooldown - delta, 0)
	if self.charges==0 and self.cooldown<=0 then self.charges=GRIP.charges end
	self.deny = max(self.deny - delta, 0)
	local down, fire = Input.held("utility"), Input.fire()
	self.thrown=max(0,(self.thrown or 0)-delta)
 if not fire and not Input.aim() then self.waitRelease=false end
 if self:poisoned() then
		if down and not self.was then self:refuse() end
	elseif down and not self.was then
		if self:holding() then
			self:release(false)
		elseif self:targeting() then
			self:deselect()
		elseif (Utility.equipped()=="grapple" or throwable()) and self.cooldown<=0 and not self:trackingOrb() then
   self.path=nil
			local weapon = self.player.weapon
			weapon:stop_actions()
   weapon:stop_reload()
			weapon:stop_drink()
			weapon.click_left = 0
			self.state = "target"
		else
			self:use()
		end
	elseif self:pulling() and self.rearm and fire and not self.fireWas and Input.captured() then
		self.followUp=.16
	elseif self:targeting() then
		if not Input.captured() or (Utility.equipped() ~= "grapple" and not self:throwReady()) then
			self:deselect()
		elseif (fire and not self.fireWas) or self.followUp>0 then
			if self.cycle>0 and Utility.equipped()=="grapple" then
				if fire and not self.fireWas then self.followUp=.16 end
			else
				self.followUp=0
				self:use()
			end
		end
	end
	self.fireWas = fire
	self.was = down
end

-- Левая рука колет шприц в шею. Отдаёт, где кисть и как повёрнута
function Utility:pose_syringe(rest: Vector3): (Vector3, CFrame)
	local model = self.player.model
	if not self.syringe or self.syringe.node.parent ~= model.upper then
		self.syringe = Guns.syringe(model.upper)
	end
	local hand, turn, push, shown, tilt = Guns.inject_pose(self.inject, rest)
	self.syringe.node.cf = turn
	self.syringe.node.visible = shown
	Guns.syringe_push(self.syringe, push)
	-- голову отклоняет, подставляя шею
	model.head.cf = model.head.cf * CFrame.Angles(0.1 * tilt, 0, -0.24 * tilt)
	return hand, turn
end

function Utility:drop_syringe()
	local syringe = self.syringe
	if not syringe then
		return
	end
	local player = self.player
	syringe.node.visible = false
	local turn = CFrame.Angles(0, player.model_yaw, 0)
	local velocity = turn.RightVector * -2.4 + V(0, 1.9, 0) + player.body.real * 0.6
	local at = syringe.node:world(player:model_world())
	Fx.drop(V(0.2, 0.05, 0.05), at, velocity, C(0.85, 0.87, 0.92), false, 3.0, nil, V(5, 4, 17))
end

-- The cup travels first. Once it sticks, commit to a launch direction.
-- Looking around during the pull never steers or brakes the player.
function Utility:drive(delta: number, direction: Vector3)
	if not self:holding() then return end
	local player, body = self.player, self.player.body
	self.time += delta
	local chest = self:chest()
	local to = self.anchor - chest
	local distance = to.Magnitude
	if self.state=="fly" and self.time<self.flight then return end

	-- Break the cable if the player moved behind cover during flight.
	local hit = player.world:raycast(chest,self.anchor)
	if distance<.05 or (hit and (hit.position-self.anchor).Magnitude>.14) then
		self:release(false,true)
		return
	end
	if self.state=="fly" then
		self.state,self.time,self.stuck="pull",0,0
		self.hit_audio.pitch_scale=1.8
		self.hit_audio:play()
		if player.sliding then player:finish_slide(false) end
		if player.crouching and player:can_stand() then player:stand_up() end
		if player.wall and player.wall.riding then player.wall:release() end
		local axis=to.Unit
		self.pullAxis=axis
		self.detach=math.clamp(distance*.24,1.6,6)
		-- Give low shots enough loft to skim the floor. Retain sideways momentum.
		local carry=body.vel-axis*body.vel:Dot(axis)
		local speed=math.clamp(12+distance*.36,14,22)
		body.vel=axis*speed+carry*.54
		if axis.Y>-.32 then
			body.vel=Mathx.withY(body.vel,max(body.vel.Y,5.7))
		end
		if body.vel.Magnitude>GRIP.pullSpeed then body.vel=body.vel.Unit*GRIP.pullSpeed end
		body.on_floor=false
		return
	end

	local axis=self.pullAxis
	local remaining=to:Dot(axis)
	self.stuck=if body.real.Magnitude<3 then self.stuck+delta else 0
	if remaining<=self.detach or self.time>=1.05 or self.stuck>.12 then
		-- Let go before the wall so the last part is a free ballistic arc.
		if remaining<=self.detach and axis.Y>-.32 then
			body.vel=Mathx.withY(body.vel,max(body.vel.Y,if axis.Y>.12 then 8 else 4.8))
		end
		self:release(false,true)
		return
	end
	local lateral=direction-axis*direction:Dot(axis)
	local lift=V(0,4.6,0)
	local target=axis*GRIP.pullSpeed + lateral*7 + lift-axis*lift:Dot(axis)
	body.vel=body.vel:Lerp(target.Unit*GRIP.pullSpeed,1-exp(-8*delta))
	body.on_floor=false
end

-- Трос от левой руки. root: где стоит персонаж в этом кадре
function Utility:draw(root: CFrame, folder: Instance)
 self.previewHand=nil
 local hand=self.player.model.blinkHand
 if self:throwReady() and hand then
  if not self.heldBlink then
   local body=part(folder,V(.12,.17,.12),C(.04,.12,.19))
   local band=part(folder,V(.133,.038,.133),C(.14,.92,1),Enum.Material.Neon)
   local pin=part(folder,V(.065,.033,.065),C(.34,.44,.53))
   self.heldBlink={body,band,pin}
  end
  local body,band=self.heldBlink[1],self.heldBlink[2]
  local pulse=Utility.equipped()=="impulse"
  body.Shape=if pulse then Enum.PartType.Ball else Enum.PartType.Block
  body.Size=(if pulse then V(.2,.2,.2) else V(.12,.17,.12))*S
  band.Size=(if pulse then V(.195,.035,.195) else V(.133,.038,.133))*S
  band.Color=Utility.info().color
  local cf=self.player.model.upper:world(root)*CFrame.new(hand+V(0,.045,-.061))*CFrame.Angles(-.24,0,.17)
  self.previewHand=cf.Position
  for i,obj in self.heldBlink do obj.Transparency=0 obj.CFrame=Mathx.studs(cf*CFrame.new(0,if i==3 then .1 else 0,0)) end
 elseif self.heldBlink then
  for _,obj in self.heldBlink do obj.Transparency=1 end
 end
	if not self:holding() then
		if self.rope then
			self.rope:hide()
		end
		return
	end
	self.rope = self.rope or Utility.make_rope(folder)
	local model = self.player.model
	local from = model.upper:world(root) * (model.rope_hand or V(-0.2, 0.35, -0.3))
	local to = self.anchor
	if self.state == "fly" then
		to = from:Lerp(to, math.clamp(self.time / max(self.flight, 0.01), 0, 1))
	end
	self.rope:draw(from, to)
end

return Utility
