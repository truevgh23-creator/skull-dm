-- Движение, здоровье, прокачка и смерть (player.gd)
local Mathx = require(script.Parent.Mathx)
local Config = require(script.Parent.Config)
local Gadgets = require(script.Parent.GadgetRules)
local Input = require(script.Parent.Input)
local Audio = require(script.Parent.Audio)
local Sounds = require(script.Parent.Sounds)
local Stickman = require(script.Parent.Stickman)
local Wall = require(script.Parent.Wall)
local Perks = require(script.Parent.Perks)
local Utility = require(script.Parent.Utility)
local Rules = require(script.Parent.Rules)

local V = Vector3.new
local UP = V(0, 1, 0)
local clamp, abs, min, max, lerp = math.clamp, math.abs, math.min, math.max, Mathx.lerp
local move_toward, smoothstep, rotY = Mathx.move_toward, Mathx.smoothstep, Mathx.rotY

local SPEED = 6.3
local SPRINT_SPEED = 9.4
local LEAN_DISTANCE = 0.45
local LEAN_RATE = 21
local SLIDE_SPEED = 12.0
local SLIDE_END_SPEED = 6.3
local SLIDE_TIME = 1.1
local SLIDE_EXTENSION = 0.25 -- секунды за выстрел прямо назад
local SLIDE_MAX_TIME = SLIDE_TIME + 2 * SLIDE_EXTENSION
local SLIDE_RECOIL_MAX = 10 -- м/с сверх скорости подката за оба выстрела
local SLIDE_RECOIL_DECEL = 6 -- м/с²
local SLIDE_COOLDOWN = 1.5 -- секунд между подкатами: цепочкой их больше не сделать
local SLIDE_RECHARGE = 1.0
local PRESS_BUFFER = 0.25
local CROUCH_SPEED = 3.2
local CROUCH_HOLD = 0.25
local CROUCH_HEIGHT = 1.18
local CROUCH_CAMERA_HEIGHT = 0.22
local SLIDE_STEER = 1.6
local STAND_HEIGHT = 1.9
local SLIDE_HEIGHT = 1.0
local CAMERA_HEIGHT = 0.78
local SLIDE_CAMERA_HEIGHT = 0.15
local GRAVITY = 20.0
local JUMP_SPEED = 7.0
local AIR_JUMP_SPEED = 6.5
local SECOND_JUMP_CARRY = .65
local MAX_JUMPS = 2
local REPEAT_JUMP_KEEP = .85
local JUMP_RECOVERY = .25
local COYOTE_TIME = 0.1
local JUMP_BUFFER = 0.1
local MAX_HP = Rules.MAX_HP
local MAX_SHIELD = Rules.MAX_SHIELD
local RESPAWN_TIME = Rules.RESPAWN_TIME
local SAFE_TIME = Rules.SAFE_TIME
local TURN_SPEED = 10.5
-- в воздухе скорость не переключается мгновенно, а доворачивается (м/с за секунду)
local AIR_ACCEL = 30.0
-- на земле скорость меняется не мгновенно: разгон и остановка быстрые, а разворот назад
-- занимает около трети секунды, чтобы нельзя было дёргаться влево-вправо
local GROUND_ACCEL = 75.0
local STOP_ACCEL = 60.0
local TURN_ACCEL = 40.0
-- разгон сверх обычной скорости (слайд, толчок от стены, двухстволка, взрыв) не сгорает о землю:
-- пока держишь ту же сторону, он тает плавно
local MOMENTUM_DECEL = 4.5
local MOMENTUM_IDLE = 22.0 -- клавиши отпущены: тормозим быстрее, но не колом
local MOMENTUM_STEER = 7.0
local MAX_CARRY = 21
local SLIDE_JUMP = 1.65
local LEDGE_BOOST = 2.1
-- стамина: деление на каждый толчок от стены и на каждый прыжок в воздухе
local STAMINA = 4
local STAMINA_REGEN = 2.6 -- делений в секунду, только стоя на полу
local STAMINA_DELAY = 0.2 -- пауза после касания пола

local PERK_KEYS = { "perk1", "perk2", "perk3" }

local Player = {}
Player.__index = Player

function Player.new(world, spawn: Vector3)
	local self = setmetatable({
		world = world, spawn = spawn,
		body = { pos = spawn, vel = Vector3.zero, height = STAND_HEIGHT, radius = 0.4, on_floor = true, floor_normal = UP, real = Vector3.zero },
		height = STAND_HEIGHT,
		yaw = 0, pitch = 0, pivot_y = CAMERA_HEIGHT, -- камера
		model_cf = CFrame.identity, model_yaw = 0,
		hp = MAX_HP, shield = MAX_SHIELD, target_yaw = 0, sprinting = false, lean = 0, lean_x = 0,
		sliding = false, slide_time = 0, slide_duration = SLIDE_TIME, slide_dir = Vector3.zero, slide_blend = 0, slide_cooldown = 0,
		slide_boost = SLIDE_SPEED, slide_carry = 0, slide_recoil = 0, boost_after = 0, since_slide = 10, slide_key_was = false, press_buffer = 0, shift_was = false,
		crouching = false, crouch_blend = 0, crouch_held = 0, want_stand = false,
		shift_from_slide = false, sprint_locked = false, jumps_used = 0, off_floor = 0, jump_buffer = 0,
		admin = {}, slope_gain = 0, mantle_wait = 0,
		jump_key_was = false, air_speed = SPEED, air_blend = 0, tuck = 0, land = 0,
		stamina = STAMINA, grounded_time = 0, stamina_denied = 0, looted = 0, loot_flash = 0,
		dead = false, dead_left = 0, fall_amount = 0, invulnerable = 0, hurt = 0, hurt_hp = false,
		hit_from = Vector3.zero, hit_from_time = 0, shield_glow = 0,
		perks = Perks.new(), perk_was = { false, false, false }, kill_flash = 0, skull_flash = 0, guard = Rules.GUARD_HP,
		perk_flash = 0, perk_taken = "", calm_time = 0, regen_left = 0, pad_launch = 0,
		weapon = nil,
	}, Player)
	self.model = Stickman.new()
	self.model.on_step = function(sprint)
		self:on_footstep(sprint)
	end
	self.wall = Wall.new(self)
	-- В звуковом атласе длина фрагмента фиксирована. Останавливаем его в end_slide.
	local scrape = Sounds.slide(0.75)
	scrape.loop = true
	self.slide_audio = Audio.player(scrape, -12, "Moves")
	self.step_sounds = {}
	for i = 1, 4 do
		self.step_sounds[i] = Sounds.step()
	end
	self.step_audio = Audio.player(self.step_sounds[1], -8, "Moves", 4)
	self.land_audio = Audio.player(Sounds.thud(0.25, 75, 0.9), -6, "Moves", 4)
	self.jump_audio = Audio.player(Sounds.whoosh(), -12, "Moves", 4)
	self.skull_audio = Audio.player(Sounds.skull_take(), -5, "Hits", 4)
	self.perk_audio = Audio.player(Sounds.perk_take(), -9, "UI", 4)
	self.utility = Utility.new(self)
	return self
end

function Player:model_world(): CFrame
	return CFrame.new(self.body.pos) * self.model_cf
end

-- Прокачка
function Player:max_hp(): number
	return self.perks:max_hp()
end

function Player:max_shield(): number
	return self.perks:max_shield()
end

function Player:max_jumps(): number
	return MAX_JUMPS + self.perks:level("jump")
end

-- «Extra Jump» добавляет и прыжок, и деление стамины на него
function Player:max_stamina(): number
	return STAMINA + self.perks:level("jump")
end

function Player:spend_stamina(): boolean
	if self.utility:poisoned() then self.stamina_denied=.35 return false end
	if self.admin.stamina then return true end
	if self.stamina < 0.999 then
		self.stamina_denied = 0.35
		return false
	end
	self.stamina = max(self.stamina - 1, 0)
	return true
end

-- В трясине всё медленнее
function Player:drag(): number
	return if self.in_mud then Rules.MUD_SPEED else 1
end

-- в трясине разгон гаснет сразу
function Player:drag_mult(): number
	return if self.in_mud then 5 else 1
end

-- Оружие в руках: тяжёлое замедляет, лёгкое разгоняет, в прицеле идёшь ещё медленнее
function Player:carry(): number
	local weapon = self.weapon
	local spec = weapon and weapon.item and weapon.specs[weapon.item.kind]
	if not spec then
		return 1
	end
	return spec.move * Mathx.lerp(1, spec.aim_move, weapon.ads)
end

function Player:run_speed(): number
	return SPEED * self.perks:more("speed", Perks.STEP.speed) * self.perks:more("potion", -Perks.POTION_SLOW) * self:drag() * self:carry() * self.utility:speed_mult()
end

function Player:sprint_speed(): number
	return SPRINT_SPEED * (if Gadgets.perk(Config)=="runner" then 1.06 else 1) * self.perks:more("speed", Perks.STEP.speed) * self.perks:more("potion", -Perks.POTION_SLOW) * self:drag() * self:carry() * self.utility:speed_mult()
end

function Player:launch(power: number)
	if not self.dead then
		self.pad_launch = power
	end
end

function Player:do_launch()
	self.mantle, self.mantle_wait = nil, 0.15
	if self.sliding then
		self:end_slide()
	end
	if self.crouching then
		self:stand_up()
	end
	if self.wall.riding then
		self.wall:release()
	end
	self.wall:landed()
	local body = self.body
	body.vel = Mathx.withY(body.vel, self.pad_launch)
	self.pad_launch = 0
	self.jumps_used = 1
	self.off_floor = COYOTE_TIME + 1
	self.air_speed = max(Vector2.new(body.vel.X, body.vel.Z).Magnitude, self:run_speed())
	self.jump_audio.pitch_scale = 0.65
	self.jump_audio:play()
end

-- Толчок: взрывом или выпадом катаны
function Player:push(velocity: Vector3)
	if self.dead then
		return
	end
	if self.sliding then
		self:end_slide()
	end
	if self.wall.riding then
		self.wall:release()
	end
	local body = self.body
	self.mantle, self.mantle_wait = nil, 0.15
	local up = if velocity.Y > 0 then math.max(body.vel.Y, 0) + velocity.Y else body.vel.Y + velocity.Y
	body.vel = V(body.vel.X + velocity.X, math.min(up, 22), body.vel.Z + velocity.Z)
	self.air_speed = max(Vector2.new(body.vel.X, body.vel.Z).Magnitude, self:run_speed())
	self.off_floor = COYOTE_TIME + 1
	self.jumps_used = math.max(self.jumps_used, 1)
end

-- Сервер подтвердил килл: всё восстановилось
function Player:on_kill(partly: boolean?)
	if self.dead then
		return
	end
	self.kill_partly = partly == true
	self.shield_glow = 1
	self.kill_flash = 1
end

-- килл: череп сразу на балансе
function Player:collect_skull(value: number?)
	self.skull_flash = 1
	self.skull_gain = value
	self:pick_skull()
end

-- череп, подобранный с земли (не за килл): считается в HUD
function Player:loot_skull(value: number?)
	self.looted += value or 1
	self.loot_flash = 1
	self:pick_skull()
end

-- подобрал череп с земли: это усиление, а не деньги
function Player:pick_skull()
	self.skull_audio.pitch_scale = Mathx.randf_range(0.95, 1.05)
	self.skull_audio:play()
end

function Player:update_perks(delta: number)
	self.kill_flash = max(self.kill_flash - delta * 0.8, 0)
	self.skull_flash = max(self.skull_flash - delta * 1.2, 0)
	self.loot_flash = max(self.loot_flash - delta * 2.5, 0)
	self.perk_flash = max(self.perk_flash - delta * 0.6, 0)
	for i = 1, 3 do
		local down = Input.held(PERK_KEYS[i])
		if down and not self.perk_was[i] and self.perks.offer[i] and self.on_pick then
			self.on_pick(i)
		end
		self.perk_was[i] = down
	end
end

-- Список усилений с сервера. taken: только что взятое
function Player:set_perks(levels, total: number, pending: number, offer, taken: string?, charge: number?)
	local perks = self.perks
	perks.levels, perks.total, perks.pending, perks.offer = levels, total, pending, offer
	perks.charge = charge or 0
	self.weapon:grow_mags()
	if taken then
		self.perk_taken = taken
		self.perk_flash = 1
		self.perk_audio:play()
		if taken == "shield" or taken == "potion" then
			self.shield_glow = 1
		end
	end
end

-- Урон посчитал сервер: здесь только здоровье и ощущения
function Player:hurt_by(hp: number, shield: number, from: Vector3?, broke: boolean, hp_hit: boolean)
	if self.dead then
		return
	end
	self.hp, self.shield = hp, shield
	self.hurt = 1
	self.hurt_hp = hp_hit
	if from then
		self.hit_from = from
		self.hit_from_time = 1.2
	end
	local weapon = self.weapon
	weapon.shake = min(weapon.shake + 0.5, 1.2)
	if broke then
		weapon.break_audio:play()
	elseif not hp_hit then
		weapon.hurt_shield_audio.pitch_scale = Mathx.randf_range(0.72, 0.8)
		weapon.hurt_shield_audio:play()
	else
		weapon.hurt_hp_audio.pitch_scale = Mathx.randf_range(0.7, 0.8)
		weapon.hurt_hp_audio:play()
	end
end

function Player:die()
	self.model:acrobat(nil)
	self.mantle = nil
	self.model:set_spree(0)
	self.utility:cancel()
	self.dead = true
	Config.frozen = true
	self.dead_left = RESPAWN_TIME
	self.fall_amount = 0
	if self.sliding then
		self:end_slide()
	end
	if self.crouching then
		self:stand_up()
	end
	if self.wall.riding then
		self.wall:release()
	end
	self.wall:landed()
	self.wall.blend = 0
	self.lean = 0
	self.lean_x = 0
	self.slide_blend = 0
	self.height = STAND_HEIGHT
	self.crouch_blend = 0
	self.sprinting = false
	self.weapon:on_death()
	self.weapon.kill_audio:play()
end

-- Появление там, где назначил сервер (или на старом месте, если без него)
function Player:respawn(pos: Vector3?, yaw: number?)
	self.utility:reset()
	self.dead = false
	self.pad_launch = 0
	Config.frozen = false
	if pos then
		self.spawn = pos
		self.yaw = yaw or self.yaw
		self.pitch = -0.1
	end
	self.mantle, self.mantle_wait, self.slope_gain = nil, 0, 0
	self.body.pos = self.spawn
	self.body.vel = Vector3.zero
	self.body.on_floor = true
	self.height = STAND_HEIGHT
	if not Perks.KEEP_AFTER_DEATH then
		self.perks:reset()
		self.weapon:grow_mags()
	end
	self.fall_amount = 0
	self.pivot_y = CAMERA_HEIGHT
	self.kill_flash = 0
	self.guard = Rules.GUARD_HP
	self.stamina, self.grounded_time, self.stamina_denied = self:max_stamina(), 0, 0
	self.jumpLimit, self.jumps_used, self.jump_buffer = nil, 0, 0
	self.stepOffset = 0
	self.leanV, self.slideV, self.airV, self.tuckV, self.crouchV = 0,0,0,0,0
	self.air_blend, self.tuck, self.land = 0,0,0
	self.hp = self:max_hp()
	self.shield = self:max_shield()
	self.hurt = 0
	self.hit_from_time = 0
	self.invulnerable = SAFE_TIME
	self.model_yaw = self.yaw
	self.model_cf = rotY(self.yaw)
	self.target_yaw = self.yaw
	self.weapon:refill()
end

-- Новый матч: всё как при входе в игру
function Player:reset()
	if self.sliding then
		self:end_slide()
	end
	if self.crouching then
		self:stand_up()
	end
	if self.wall.riding then
		self.wall:release()
	end
	self.wall:landed()
	self.wall.blend = 0
	self.lean, self.lean_x = 0, 0
	self.slide_blend, self.crouch_blend = 0, 0
	self.sprinting, self.sprint_locked = false, false
	self.aimedInAir=false
	if Input.resetSprint then Input.resetSprint() end
	self.perks:reset()
	self.yaw, self.pitch = 0, -0.3
	self.fall_amount = 0
	self:respawn()
	self.weapon:grow_mags()
	self.body.on_floor = true
	self.pivot_y = CAMERA_HEIGHT
	self.invulnerable, self.skull_flash, self.perk_flash, self.shield_glow = 0, 0, 0, 0
	self.looted, self.loot_flash = 0, 0
	self.air_blend, self.tuck, self.land = 0, 0, 0
	self.model:acrobat(nil)
end

function Player:move()
	self.body.height = self.height
	-- хитбокс уменьшается сверху, ноги остаются на полу
	local offset = V(0, (self.height - STAND_HEIGHT) / 2, 0)
	self.body.pos += offset
	self.world:move(self.body, self.delta)
	self.body.pos -= offset
end

function Player:update_death(delta: number)
	self.dead_left -= delta
	self.fall_amount = min(self.fall_amount + delta * 2.4, 1)
	local body = self.body
	local vy = body.vel.Y
	if not body.on_floor then
		vy -= GRAVITY * delta
	end
	body.vel = V(0, vy, 0)
	self:move()
	local k = self.fall_amount * self.fall_amount
	local turned = rotY(self.target_yaw) * Mathx.rotX(1.5 * k)
	local feet = V(0, -0.95, 0)
	self.model_cf = CFrame.new(feet - turned:VectorToWorldSpace(feet) + V(0, 0.13 * k, 0)) * turned
	self.pivot_y = lerp(self.pivot_y, SLIDE_CAMERA_HEIGHT, 1 - math.exp(-4 * delta))
	-- появление присылает сервер
end

function Player:wants_fire(): boolean
	if self.dead or self.weapon.item.kind == "potion" then
		return false
	end
	return Input.fire() or Input.aim()
end

-- Низкие препятствия берём шагом, высокие — с разбега или прыжка.
local PROBE_HEIGHTS = { 0.2, 0.85, 1.43, 1.88 }
local function ledge(self, dir: Vector3)
	local b, world = self.body, self.world
	local feet = b.pos - UP * (STAND_HEIGHT / 2)
	local reach = if self.sprinting then 0.88 else 0.72
	local face
	for _, level in PROBE_HEIGHTS do
		local at = feet + UP * level
		face = world:raycast(at, at + dir * reach)
		if face then break end
	end
	if not face or abs(face.normal.Y) > 0.15 or -face.normal:Dot(dir) < 0.56 then return end

	-- Пробуем прямо за кромкой: дальняя точка может уже лежать за тонкой оградой.
	local limit = if not b.on_floor then 2.12 elseif self.sprinting then 1.8 else 1.18
	local edge = feet + dir * (face.distance + 0.04)
	local top = world:raycast(edge + UP * (limit + 0.06), edge)
	if not top or top.normal.Y < 0.88 then return end
	local rise = top.position.Y - feet.Y
	if rise < 0.2 or rise > limit then return end
	local lift = rise + 0.04
	local high = b.pos + UP * lift
	local distance = face.distance + (b.radius + 0.08) / -face.normal:Dot(dir)
	local target = high + dir * distance
	-- Вертикальный участок проверяем одной вытянутой капсулой, затем весь путь над краем.
	if not world:fits(b.pos + UP * (lift / 2 + 0.006), STAND_HEIGHT + lift - 0.012, b.radius) then return end
	local steps = math.ceil(distance / 0.18)
	for i = 1, steps do
		if not world:fits(high:Lerp(target, i / steps), STAND_HEIGHT, b.radius) then return end
	end
	-- Не переносим за парапет в пустоту. Спрыгнуть вручную по-прежнему можно.
	local landing = world:raycast(target, target - UP * (STAND_HEIGHT / 2 + lift + 0.85))
	if not landing or landing.normal.Y < 0.7 then return end
	return {
		target = target, dir = dir, time = 0, lift = lift, top = top.box, edge = top.position,
		speed = clamp(b.vel:Dot(dir), 4.8, 11), progress = 0,
	}
end

function Player:climb(delta: number, dir: Vector3)
	local b = self.body
	self.mantle_wait = max(0, self.mantle_wait - delta)
	local m = self.mantle
	if self.sliding or self.crouching or self.wall.riding or self.utility:holding()
		or dir == Vector3.zero or Input.held("crouch") then
		if m then
			self.mantle = nil
			b.vel = Mathx.withY(b.vel, min(b.vel.Y, 0))
		end
		return
	end
	if not m then
		if self.mantle_wait > 0 or b.vel.Y > 4.5 or b.vel.Y < -9 or dir:Dot(rotY(self.yaw).LookVector) < 0.4 then return end
		m = ledge(self, dir)
		if not m then return end
		self.mantle = m
		if self.model then self.model:acrobat(nil) end
	end
	local gap = m.target - b.pos
	local remaining = gap:Dot(m.dir)
	m.time += delta
	if m.top.off or m.time > 0.62 or remaining < 0.04 or dir:Dot(m.dir) < 0.35 or gap.Magnitude > 2.85 then
		self.mantle, self.mantle_wait = nil, 0.08
		b.vel = Mathx.withY(b.vel, min(b.vel.Y, 0))
		return
	end

	-- До кромки идём вперёд, у края подтягиваемся, над ним возвращаем скорость.
	-- Двигает только World:move, поэтому подвижная преграда всё ещё может остановить нас.
	local over = smoothstep(0, 0.38, 0.38 - gap.Y)
	local entry = max(0, (m.edge - b.pos):Dot(m.dir) - b.radius - 0.04)
	local speed = lerp(clamp(entry * 14, 1.2, m.speed), m.speed, over)
	local lift = clamp(gap.Y / delta, 0, lerp(4.4, 6.4, smoothstep(0.25, 1.5, m.lift)))
	m.progress = 0.7 * clamp(1 - gap.Y / m.lift, 0, 1) + 0.3 * (1 - smoothstep(0, 0.75, remaining))
	b.vel = m.dir * speed + UP * lift
end

function Player:step(delta: number)
	self.delta = delta
	self.invulnerable = max(self.invulnerable - delta, 0)
	self.hurt = max(self.hurt - delta * 2.4, 0)
	self.shield_glow = max(self.shield_glow - delta * 1.6, 0)
	self.hit_from_time -= delta
	if self.dead then
		self:update_death(delta)
		return
	end
	local body = self.body
	local wall = self.wall
	if body.pos.Y < -15 then
		body.pos = self.spawn
		body.vel = Vector3.zero
	end
	self:update_perks(delta)
	local ix, iz = 0, 0
	if Input.held("left") then
		ix -= 1
	end
	if Input.held("right") then
		ix += 1
	end
	if Input.held("forward") then
		iz -= 1
	end
	if Input.held("back") then
		iz += 1
	end
	local direction = Mathx.normalized(rotY(self.yaw):VectorToWorldSpace(V(ix, 0, iz)))

	self.in_mud = self.world:in_mud(body.pos - V(0, 0.9, 0))
	local utility = self.utility
	utility:update(delta)
	self.boost_after = if utility.boost > 0 then 0.6 else max(self.boost_after - delta, 0)
	if not utility:pulling() and not self.mantle then
		wall:update(delta, direction)
	elseif wall.riding then
		wall:release()
	end
	self:update_stance(delta, direction)
	local wants_sprint = not utility:poisoned() and Input.held("sprint") and direction ~= Vector3.zero

	local on_floor = body.on_floor
	if on_floor then
		body.vel = Mathx.withY(body.vel, min(body.vel.Y, 0))
		self.off_floor = 0
		self.jumps_used = 0
	else
		self.off_floor += delta
		if self.off_floor > COYOTE_TIME and self.jumps_used == 0 then
			self.jumps_used = 1
		end
	end
	if self.admin.stamina then self.stamina = self:max_stamina() end
	self.grounded_time = if on_floor then self.grounded_time + delta else 0
	if self.grounded_time >= JUMP_RECOVERY then self.jumpLimit = nil end
	if self.grounded_time > STAMINA_DELAY then
		self.stamina = min(self.stamina + STAMINA_REGEN * delta, self:max_stamina())
	end
	self.stamina_denied = max(self.stamina_denied - delta, 0)
	local jump_key = Input.held("jump")
	self.jump_buffer -= delta
	if jump_key and not self.jump_key_was then
		self.jump_buffer = JUMP_BUFFER
	end
	self.jump_key_was = jump_key
	if self.jump_buffer > 0 and utility:pulling() then
		utility:release(true)
		self.jump_buffer = 0
	elseif self.jump_buffer > 0 and wall:can_jump() and not on_floor then
		if self:spend_stamina() then
			-- Отталкивание от стены начинает новую серию со скоростью стены.
			wall:jump()
		end
		self.jump_buffer = 0
	elseif self.jump_buffer > 0 and self.jumps_used < self:max_jumps() and ((not self.sliding and not self.crouching) or self:can_stand()) then
		-- прыжок с пола бесплатный, в воздухе тратит деление. Без стамины нажатие ждёт приземления
		if self.jumps_used == 0 or self:spend_stamina() then
			self:jump(direction)
		end
	end
	if self.pad_launch > 0 then
		self:do_launch()
	end
	local airborne = not on_floor or body.vel.Y > 0

	if airborne and self:wants_fire() and Input.held("sprint") then
		self.shift_from_slide = true
	end
	if not Input.held("sprint") or Config.values.sprint_toggle then
		self.shift_from_slide = false
		self.sprint_locked = false
	elseif self.shift_from_slide and self:wants_fire() then
		self.sprint_locked = true
	end

	-- ПКМ прерывает спринт, даже если Shift удерживается до или после подката.
	local kind = self.weapon.item.kind
	local aiming = kind ~= "potion" and kind ~= "katana" and Input.aim() and not utility:busy()
	if airborne and (aiming or (self.weapon.ads or 0)>.05) then self.aimedInAir=true end
	self.sprinting = wants_sprint and not aiming and not self.sliding and not self.crouching and not self.sprint_locked
		and not wall:busy() and not self.weapon:drinking() and not utility:pulling()

	if utility:pulling() then
		-- Utility:drive handles the entire pull.
	elseif wall.riding then
		wall:move(delta)
	elseif self.sliding then
		if direction ~= Vector3.zero then
			local angle = math.atan2(self.slide_dir:Cross(direction):Dot(UP), self.slide_dir:Dot(direction))
			if abs(angle) < 1.8 then
				self.slide_dir = rotY(clamp(angle, -SLIDE_STEER * delta, SLIDE_STEER * delta)):VectorToWorldSpace(self.slide_dir)
			end
		end
		local t = min(self.slide_time / self.slide_duration, 1)
		local speed = lerp(self.slide_boost, SLIDE_END_SPEED, t * t)
		if self.slide_time > self.slide_duration then
			speed = 4
		end
		speed *= self.perks:more("slide", Perks.STEP.slide) * self.perks:more("speed", Perks.STEP.speed * 0.6) * self:drag() * self.utility:slide_mult()
		-- влетел в подкат быстрее обычного: излишек едет вместе с тобой
		speed += self.slide_carry * (1 - 0.3 * t)
		self.slide_recoil = max(0, self.slide_recoil - SLIDE_RECOIL_DECEL * delta)
		local grade = if on_floor then self.slide_dir:Dot(body.floor_normal) else 0
		self.slope_gain = clamp(self.slope_gain + (GRAVITY * grade - 0.8) * delta, 0, 6)
		speed = min(speed + self.slope_gain, MAX_CARRY) + self.slide_recoil
		body.vel = V(self.slide_dir.X * speed, body.vel.Y, self.slide_dir.Z * speed)
	elseif not airborne then
		local speed
		if self.sprinting then
			speed = self:sprint_speed()
		elseif self.crouching then
			speed = CROUCH_SPEED * self.perks:more("speed", Perks.STEP.speed) * self:drag() * self:carry() * self.utility:speed_mult()
		else
			speed = self:run_speed()
		end
		local flat = Vector2.new(body.vel.X, body.vel.Z)
		local want = Vector2.new(direction.X, direction.Z) * speed
		local pace = flat.Magnitude
		-- после стимулятора излишек не тянется хвостом
		local fading = self.boost_after > 0 and utility.boost <= 0
		-- бережём только то, что выше спринта: отпустил Shift или прицелился, скорость падает как раньше
		local keep = max(speed, SPRINT_SPEED)
		local extra = pace > keep + 0.3 and not self.crouching and not fading
		if extra and want.Magnitude > 0 and flat.Unit:Dot(want.Unit) > 0.5 then
			local drop = MOMENTUM_DECEL * (1 + 2 * self.weapon.ads) * self:drag_mult()
			local way = flat.Unit:Lerp(want.Unit, min(MOMENTUM_STEER * delta, 1)).Unit
			flat = way * max(keep, pace - drop * delta)
		else
			-- разворотом считается всё, что круче примерно 70 градусов от того, куда бежишь
			local turning = pace > 1 and want.Magnitude > 0 and flat.Unit:Dot(want.Unit) < 0.35
			local rate = if want.Magnitude == 0 then (if extra then MOMENTUM_IDLE else STOP_ACCEL)
				elseif turning then TURN_ACCEL else GROUND_ACCEL
			local gap = want - flat
			flat = if gap.Magnitude <= rate * delta then want else flat + gap.Unit * rate * delta
		end
		body.vel = V(flat.X, body.vel.Y, flat.Y)
		self.air_speed = max(speed, min(flat.Magnitude, MAX_CARRY))
	elseif direction ~= Vector3.zero then
		local flat = V(body.vel.X, 0, body.vel.Z)
		local pace = flat.Magnitude
		local target = min(self.air_speed, MAX_CARRY)
		local alignment = if pace > 0.01 then flat.Unit:Dot(direction) else 0
		if pace > 1 and (alignment > -0.45 or (wall.flight and iz < 0)) then
			local angle = math.atan2(flat:Cross(direction).Y, alignment)
			-- Holding forward after a kick should not immediately cancel its lateral impulse.
			local steering = if wall.flight then (if ix == 0 then 2.4 else 5.2) else 4.1
			local turn = delta * steering * min(1, 10 / pace)
			local way = if abs(angle) <= turn then direction else rotY(math.sign(angle) * turn):VectorToWorldSpace(flat.Unit)
			flat = way * max(0, pace + clamp(target - pace, -1.6 * delta, AIR_ACCEL * delta))
		else
			local gap = direction * target - flat
			local step = AIR_ACCEL * delta
			flat += if gap.Magnitude <= step then gap else gap.Unit * step
		end
		body.vel = flat + UP * body.vel.Y
	end

	self:climb(delta, direction)
	utility:drive(delta, direction)

	self:blend_stance(delta)
	self:update_lean(delta)

	if wall.riding then
		self.target_yaw = math.atan2(-wall.tangent.X, -wall.tangent.Z)
	elseif wall.flight and Vector2.new(body.vel.X, body.vel.Z).Magnitude > 1 then
		self.target_yaw = math.atan2(-body.vel.X, -body.vel.Z)
	elseif self.sliding then
		self.target_yaw = math.atan2(-self.slide_dir.X, -self.slide_dir.Z)
	elseif direction ~= Vector3.zero then
		self.target_yaw = math.atan2(-direction.X, -direction.Z)
	end
	-- с оружием в руках смотрим туда же, куда камера (как в Fortnite): ствол всегда по прицелу.
	-- отворачиваемся только в спринте, на стене и в подкате без стрельбы
	-- Между выстрелами очереди не разворачиваем ствол обратно вдоль подката.
	local ready = Input.captured() and (not self.sliding or self.weapon.rest < 0.18)
	if not self.sprinting and not wall.riding and (ready or self:wants_fire() or self.lean ~= 0) then
		self.target_yaw = self.yaw
	end
	local diff = Mathx.angle_difference(self.model_yaw, self.target_yaw)
	local rate = if self:wants_fire() then 17 else TURN_SPEED
	self.model_yaw += clamp(diff * (1 - math.exp(-rate * 1.35 * delta)), -rate * delta, rate * delta)
	self.model_yaw = (self.model_yaw + math.pi) % (2 * math.pi) - math.pi
	self.model_cf = rotY(self.model_yaw)

	if not body.on_floor and not wall.riding and not utility:pulling() and not self.mantle then
		body.vel = Mathx.withY(body.vel, body.vel.Y - GRAVITY * delta)
	end

	local impactSpeed = Vector2.new(body.vel.X, body.vel.Z).Magnitude
	local fall = body.vel.Y
	local floorY = body.pos.Y
	self:move()
	-- Absorb small step-ups and floor snaps without delaying jumps or falling.
	local rise = body.pos.Y-floorY
	local correction = self.stepOffset or 0
	if on_floor and body.on_floor and body.floor_normal.Y > .999 and abs(rise) < .45 then
		correction = clamp(correction-rise,-.32,.32)
	end
	self.stepOffset = correction*math.exp(-21*delta)
	self.pivot_y += self.stepOffset*(1-self.slide_blend)*(1-self.crouch_blend)
	if on_floor and not body.on_floor and self.sliding and fall <= 0 and self:can_stand() and not utility:pulling()
		and body.vel:Dot(self.slide_dir) > 3 then
		local pace = body.vel:Dot(self.slide_dir)
		self:end_slide()
		self.air_speed = max(pace, min(MAX_CARRY, pace + LEDGE_BOOST))
		body.vel = self.slide_dir * self.air_speed + UP * 1.65
	end
	if not on_floor and body.on_floor and fall < -3 then
		self.land = clamp(-fall * 0.022, 0.06, 0.22)
		self.land_audio.pitch_scale = Mathx.randf_range(0.92, 1.08)
		self.land_audio:play()
	end
	if not on_floor and body.on_floor and not self.sliding and not Input.held("crouch")
		and not self.aimedInAir and not aiming and (self.weapon.ads or 0)<.05
		and not self.mantle and self.mantle_wait<=0 and not self.model.climbing
		and (fall < -15 or (fall < -1 and impactSpeed > self:sprint_speed() + .05)) then
		self.model:acrobat("roll")
	end
	if body.on_floor then
		if self.aimedInAir and self.model.trick=="flip" then self.model:releaseTrick() end
		self.aimedInAir=false
	end
	self.land *= math.exp(-9 * delta)
	if body.on_floor and wall:landed() then
		local flat = V(body.vel.X, 0, body.vel.Z)
		self.press_buffer = 0
		if flat.Magnitude > 1 and not utility:pulling() and not self.crouching then
			self:start_slide(flat.Unit)
		end
	end
	-- зажал C или Ctrl ещё в воздухе: приземление сразу переходит в подкат.
	-- короткий отрыв на ступеньке прыжком не считается, на месте без разгона остаётся присед
	if not on_floor and body.on_floor and self.off_floor > COYOTE_TIME and Input.held("crouch")
		and not self.sliding and not self.crouching and self.slide_cooldown <= 0 and not utility:pulling() then
		local flat = V(body.vel.X, 0, body.vel.Z)
		if flat.Magnitude > 2 then
			self.press_buffer = 0
			self:start_slide(flat.Unit)
		end
	end
	self.air_blend,self.airV = Mathx.damp(self.air_blend,self.airV,if body.on_floor then 0 else 1,34,delta)
	local real = body.real
	if self.sliding and self.slide_time > 0.1 and Vector2.new(real.X, real.Z).Magnitude < 3 then
		self:finish_slide(Input.held("crouch"))
	end
	local moved = body.real
	local loc = rotY(-self.model_yaw):VectorToWorldSpace(V(moved.X, moved.Y, moved.Z))
	local second = if self.jumps_used > 1 and not body.on_floor then 1 else 0
	self.tuck,self.tuckV = Mathx.damp(self.tuck,self.tuckV,second,30,delta)
	self.model.sprint_from = 7.2 * self.perks:more("speed", Perks.STEP.speed)
	self.model.climbing = self.mantle ~= nil
	local m = self.mantle
	self.model.mantleProgress = if m then m.progress else nil
	self.model.mantleEdge = if m then self.model_cf:VectorToObjectSpace(m.edge - body.pos) else nil
	self.model:animate(delta, loc, self.lean_x, self.slide_blend, self.air_blend, self.tuck, self.land,
		self.crouch_blend, wall.blend, wall.side, wall.gap)
	wall:effects(delta)
end

function Player:update_stance(delta: number, direction: Vector3)
	local key = Input.held("crouch")
	local pressed = key and not self.slide_key_was
	local released = self.slide_key_was and not key
	self.slide_key_was = key
	local shift = Input.held("sprint")
	local shift_pressed = shift and not self.shift_was
	self.shift_was = shift
	self.slide_cooldown = if self.admin.slide then 0 else max(0,self.slide_cooldown - delta)
	self.since_slide += delta
	self.press_buffer -= delta
	local on_floor = self.body.on_floor
	if self.wall:busy() and not on_floor then
		if pressed then
			self.wall:crouch_press()
		end
		self.press_buffer = 0
	elseif pressed then
		self.press_buffer = PRESS_BUFFER
	elseif key and not on_floor then
		self.press_buffer = max(self.press_buffer, 0.1)
	end
	if self.utility:pulling() then
		self.press_buffer = 0
	end

	if self.sliding then
		-- Spend the normal slide first, then coast until the downhill contact ends.
		local downhill = on_floor and self.slide_dir:Dot(self.body.floor_normal) > 0.035
		self.slide_time += delta
		if downhill then
			self.slide_time = min(self.slide_time, self.slide_duration - 0.035)
		end
		if pressed then
			self.press_buffer = 0
			self:finish_slide(false)
		elseif self.slide_time >= self.slide_duration then
			self:finish_slide(key)
		end
	elseif self.press_buffer > 0 and on_floor then
		if self.crouching then
			if pressed then
				self.press_buffer = 0
				self.want_stand = true
			end
		elseif (shift or Input.virtual.slide_run) and direction ~= Vector3.zero then
			if self.slide_cooldown <= 0 then
				self.press_buffer = 0
				self:start_slide(direction)
			end
		else
			self.press_buffer = 0
			self:crouch()
			if key and not pressed then
				self.crouch_held = CROUCH_HOLD + 1
			end
		end
	end

	if not self.crouching then
		return
	end
	if key then
		self.crouch_held += delta
	elseif released and self.crouch_held > CROUCH_HOLD then
		self.want_stand = true
	end
	if shift_pressed then
		self.want_stand = true
	end
	if self.want_stand and self:can_stand() then
		self:stand_up()
	end
end

function Player:blend_stance(delta)
	self.slide_blend,self.slideV = Mathx.damp(self.slide_blend,self.slideV,if self.sliding then 1 else 0,
		if self.sliding then 24 else 15,delta)
	self.crouch_blend,self.crouchV = Mathx.damp(self.crouch_blend,self.crouchV,if self.crouching then 1 else 0,16,delta)
	local low = lerp(STAND_HEIGHT,CROUCH_HEIGHT,self.crouch_blend)
	local height = if self.sliding then SLIDE_HEIGHT else lerp(low,SLIDE_HEIGHT,self.slide_blend)
	-- A low beam can enter the capsule while we are still rising.
	if height > self.height and not self:can_fit(height) then
		self:crouch()
		self.want_stand = true
		self.crouch_blend,self.crouchV = 1,0
		height = min(self.height,CROUCH_HEIGHT)
	end
	self.height = height
	self.pivot_y = lerp(lerp(CAMERA_HEIGHT,CROUCH_CAMERA_HEIGHT,self.crouch_blend),SLIDE_CAMERA_HEIGHT,self.slide_blend)
end

function Player:crouch()
	self.crouching = true
	self.crouch_held = 0
	self.want_stand = false
end

function Player:stand_up()
	self.crouching = false
	self.want_stand = false
end

function Player:finish_slide(hold: boolean)
	local standing = self:can_stand()
	if (hold or not standing) and self:can_fit(CROUCH_HEIGHT) then
		self:end_slide()
		self:crouch()
		-- Transfer the seated pose without briefly lifting the torso.
		self.crouch_blend,self.crouchV = max(self.crouch_blend,self.slide_blend),0
		if hold then
			self.crouch_held = CROUCH_HOLD + 1
		else
			self.want_stand = true
		end
	elseif standing then
		self:end_slide()
	end
end

-- Повторный толчок ограничивает и текущую скорость, и разгон в воздухе.
-- Вертикальный импульс и запас прыжков считаются отдельно.
function Player:jump_momentum(before: number)
	if self.jumpLimit then
		local speed = min(self.jumpLimit,self.air_speed)
		if before > .1 then speed = min(speed,before) end
		self.air_speed = speed * REPEAT_JUMP_KEEP
		local flat = Mathx.flat(self.body.vel)
		if flat.Magnitude > self.air_speed then
			self.body.vel = flat.Unit*self.air_speed + UP*self.body.vel.Y
		end
	end
	self.jumpLimit = self.air_speed
end

function Player:jump(direction: Vector3)
	local body = self.body
	local flat = Vector2.new(body.vel.X, body.vel.Z).Magnitude
	local from_slide = self.sliding
	local floorJump = body.on_floor and self.jumps_used == 0
	self.mantle, self.mantle_wait = nil, 0.15
	if self.sliding then
		self:end_slide()
	end
	if self.crouching then
		self:stand_up()
	end
	local spring = self.perks:more("spring", Perks.STEP.spring)
	local up = (if self.jumps_used == 0 then JUMP_SPEED else AIR_JUMP_SPEED) * spring
	if self.jumps_used == 1 and body.vel.Y > 0 then
		-- Height is proportional to squared speed. Carry part of the unspent ascent
		-- without multiplying an external launch from a pad, hook or shotgun.
		local rising = min(body.vel.Y, JUMP_SPEED * spring)
		up = max(body.vel.Y, math.sqrt(up*up + SECOND_JUMP_CARRY*rising*rising))
	end
	if self.in_mud and self.jumps_used == 0 then
		up *= 0.85
	end
	local normal = if not self.utility:poisoned() and Input.held("sprint") and not self.sprint_locked then self:sprint_speed() else self:run_speed()
	self.air_speed = if from_slide then normal else clamp(flat, self:run_speed(), max(normal, self:run_speed()))
	local vx, vz = body.vel.X, body.vel.Z
	-- набранная скорость остаётся в прыжке, пока не жмёшь назад или вбок
	if direction == Vector3.zero or flat < 1 or Vector2.new(vx, vz).Unit:Dot(Vector2.new(direction.X, direction.Z)) > 0.5 then
		self.air_speed = max(self.air_speed, min(flat, MAX_CARRY))
	end
	if direction ~= Vector3.zero and self.jumps_used > 0 then
		-- двойной прыжок толкает в сторону клавиш, но мгновенно развернуться назад не даёт
		local current = Vector2.new(vx, vz)
		local gap = Vector2.new(direction.X, direction.Z) * self.air_speed - current
		if gap.Magnitude > self.air_speed then
			gap = gap.Unit * self.air_speed
		end
		vx, vz = current.X + gap.X, current.Y + gap.Y
	elseif direction ~= Vector3.zero then
		vx, vz = direction.X * self.air_speed, direction.Z * self.air_speed
	end
	if from_slide then
		local base = max(flat, SLIDE_END_SPEED)
		self.air_speed = max(base, min(MAX_CARRY, base + SLIDE_JUMP))
		vx, vz = self.slide_dir.X * self.air_speed, self.slide_dir.Z * self.air_speed
	end
	-- Air steering may change heading, but cannot undo the last floor penalty
	-- or eat momentum gained from a wall, launch pad or grapple.
	if not floorJump then
		local speed = max(flat, min(self.air_speed, self.jumpLimit or self.air_speed))
		local travel = V(vx,0,vz)
		if travel.Magnitude > .01 then
			local keep = travel.Unit * speed
			vx,vz = keep.X,keep.Z
		elseif flat > .01 then
			vx,vz = body.vel.X,body.vel.Z
		end
		self.air_speed = speed
	end
	body.vel = V(vx, up, vz)
	if floorJump then self:jump_momentum(flat) end
	self.jump_audio.pitch_scale = if self.jumps_used == 0 then 1 else 1.5
	self.jump_audio:play()
	if self.jumps_used == 1 and not self.mantle and not self.aimedInAir
		and not Input.aim() and (self.weapon.ads or 0)<.05 then self.model:acrobat("flip") end
	self.jumps_used += 1
	self.jump_buffer = 0
	self.wall:air_jumped()
end

function Player:on_footstep(sprint: boolean)
	if not self.body.on_floor then
		return
	end
	self.step_audio.stream = self.step_sounds[Mathx.randi_range(1, #self.step_sounds)]
	self.step_audio.pitch_scale = Mathx.randf_range(0.9, 1.1)
	self.step_audio.volume_db = if self.crouching then -17 elseif sprint then -6 else -9
	if Gadgets.perk(Config)=="ninja" then self.step_audio.volume_db-=12 end
	self.step_audio:play()
end

-- Сколько ещё ждать до следующего подката, от 1 (только что) до 0 (готов)
function Player:slide_wait(): number
	return if self.sliding then 1 else math.clamp(self.slide_cooldown / SLIDE_COOLDOWN, 0, 1)
end

function Player:start_slide(direction: Vector3)
	-- A wall can queue a slide in midair. Recheck at actual takeoff,
	-- even when the request did not go through update_stance.
	if self.sliding or (self.slide_cooldown>0 and not self.admin.slide) then return end
	-- При приземлении спринт уже рассчитан. Освобождаем оружие до шага стрельбы.
	self.sprinting = false
	self.sliding = true
	self.slide_time = 0
	self.slope_gain = 0
	self.slide_duration = SLIDE_TIME
	self.slide_recoil = 0
	self.slide_dir = direction
	self.slide_boost = lerp(SPRINT_SPEED + 0.5, SLIDE_SPEED, clamp(self.since_slide / SLIDE_RECHARGE, 0, 1))
	local pace = Vector2.new(self.body.vel.X, self.body.vel.Z).Magnitude
	self.slide_carry = clamp(pace - self:sprint_speed(), 0, MAX_CARRY - SLIDE_SPEED + 2)
	self.height = SLIDE_HEIGHT
	self.slide_audio:play()
end

-- Пока скользим, отдача не ставит на ноги. Только проекция вдоль движения
-- добавляет скорость и время, в том числе при выстреле в конце подката.
function Player:shotgun_recoil(forward: Vector3, force: number)
	if self.sliding and (self.body.on_floor or self.off_floor <= COYOTE_TIME) then
		local impulse = -forward:Dot(self.slide_dir) * force
		if impulse <= 0.01 or self.slide_time >= self.slide_duration then
			return
		end
		self.slide_duration = min(SLIDE_MAX_TIME, self.slide_duration + SLIDE_EXTENSION * (impulse / force))
		local gain = min(impulse, SLIDE_RECOIL_MAX - self.slide_recoil)
		self.slide_recoil += gain
		-- Выстрел идёт после шага движения. Импульс нужен и при прыжке на следующем шаге.
		self.body.vel += self.slide_dir * gain
		return
	end
	local back = -forward * force
	self:push(V(back.X, max(back.Y, 0) + 2.2, back.Z))
end

function Player:end_slide()
	self.sliding = false
	self.slide_recoil = 0
	self.shift_from_slide = true
	self.slide_cooldown = if self.admin.slide then 0 else SLIDE_COOLDOWN
	self.since_slide = 0
	self.slide_audio:stop()
end

function Player:can_stand(): boolean
	return self:can_fit(STAND_HEIGHT)
end

function Player:can_fit(height: number): boolean
	return self.world:fits(self.body.pos + V(0, (height - STAND_HEIGHT) / 2 + 0.05, 0), height - 0.1, 0.38)
end

function Player:update_lean(delta: number)
	local want = 0
	if not self.sprinting and not self.sliding and not self.wall.riding then
		if Input.held("lean_left") then
			want -= 1
		end
		if Input.held("lean_right") then
			want += 1
		end
	end
	self.lean,self.leanV = Mathx.damp(self.lean,self.leanV,want,LEAN_RATE,delta)
	self.lean_x = self.lean * LEAN_DISTANCE
	if self.lean_x == 0 then
		return
	end
	local head = self.body.pos + V(0, lerp(0.75, 0.15, self.crouch_blend), 0)
	local side = rotY(self.yaw).RightVector * math.sign(self.lean_x)
	local hit = self.world:raycast(head, head + side * (abs(self.lean_x) + 0.25))
	if hit then
		self.lean_x = math.sign(self.lean_x) * max(hit.distance - 0.25, 0)
		self.lean,self.leanV = self.lean_x / LEAN_DISTANCE,0
	end
end

return Player
