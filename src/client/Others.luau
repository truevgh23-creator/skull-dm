-- Все остальные бойцы, как их видит этот клиент: игроки и боты.
-- Положение приходит с сервера, здесь оно сглаживается, одевается и ловит лучи выстрелов
local Mathx = require(script.Parent.Mathx)
local Config = require(script.Parent.Config)
local Rules = require(script.Parent.Rules)
local Audio = require(script.Parent.Audio)
local Sounds = require(script.Parent.Sounds)
local Stickman = require(script.Parent.Stickman)
local Skins = require(script.Parent.Skins)
local Guns = require(script.Parent.Guns)
local World = require(script.Parent.World)
local Marks = require(script.Parent.Marks)
local Arsenal = require(script.Parent.Arsenal)
local Mods = require(script.Parent.Mods)
local Fx = require(script.Parent.Fx)
local Utility = require(script.Parent.Utility)
local Ghosts = require(script.Parent.Ghosts)
local Stance = require(script.Parent.Stance)
local Net = require(game:GetService("ReplicatedStorage"):WaitForChild("SkullDM"):WaitForChild("Net"))

local V = Vector3.new
local C = Color3.new
local S = Mathx.S
local randf_range, rotY, euler = Mathx.randf_range, Mathx.rotY, Mathx.euler
local angle_difference, move_toward = Mathx.angle_difference, Mathx.move_toward
local min, max, exp, sin, clamp = math.min, math.max, math.exp, math.sin, math.clamp

-- Leave a little over one 20 Hz snapshot between rendering and the server.
local MIN_DELAY = .06
local GONE = 0.45
local BULLET_SPEED = 55.0
local FALL_SHOWN = 2.4 -- сколько лежит тело игрока
local POTION_POS = V(0.12, 0.3, -0.33)
local BOT_COLORS = { suit = C(0.62, 0.12, 0.1), sleeve = C(0.72, 0.17, 0.13), pants = C(0.3, 0.08, 0.08) }

local Others = {}
Others.__index = Others

local Actor = {}
Actor.__index = Actor

-- world: стены, folder: куда складывать модели, player: свой персонаж (для свиста пуль)
function Others.new(world, folder: Instance, player)
	local self = setmetatable({
		world = world, folder = folder, player = player, actors = {}, list = {}, bullets = {},
		me = 0, time = 0, offset = nil, frame_no = 0, watched = 0, step_count = 0,
	}, Others)
	self.shot = Sounds.shot(0.24, 1.0, 110.0, 0.8, 22.0)
	self.rifle_shot = Sounds.shot(0.22, 1.1, 120.0, 0.8, 24.0)
	self.gun_shots = {}
	for id in Arsenal.VOICES do
		if id ~= "rifle" then
			self.gun_shots[id] = Arsenal.shot_sound(Sounds, id)
		end
	end
	self.boom = Sounds.shotgun()
	self.steps = player.step_sounds
	self.impact = Sounds.clicks(0.09, { { 0.0, 0.8, 1300, 90 } }, 0.0)
	self.whiz_audio = Audio.player(Sounds.whiz(), -12.0, "Hits", 3)
	self.impact_audio = Audio.player(self.impact, -10.0, "Hits", 8)
	self.step_audio = Audio.player(self.steps[1], -10.0, "Moves", 8)
	self.land_audio = Audio.player(Sounds.thud(0.25, 75, 0.9), -10.0, "Moves", 4)
	self.rope_audio = Audio.player(player.utility.launch_audio.stream, -8.0, "Moves", 4)
	self.rope_audio.pitch_scale = 1.9
	self.stim_audio = Audio.player(player.utility.stim_audio.stream, -8.0, "Moves", 3)
	self.stim_audio.pitch_scale = 0.55
	return self
end

function Others:set_me(id: number)
	self.me = id
	if self.actors[id] then
		self:remove(id)
	end
end

function Others:add(info)
	if info.id == self.me or self.actors[info.id] then
		return
	end
	local bot = info.kind == "bot"
	local model = Stickman.new(if bot then BOT_COLORS else nil)
	model.compact = true -- в бою крылья и прочее на спине сложены
	model.idle_stance = not bot
	model.sprint_from = 7.2
	local actor = setmetatable({
		owner = self, id = info.id, kind = info.kind, name = info.name, skin = info.skin or 1, gun_skin = info.gun_skin or 1, wear = info.wear or {}, talent=info.talent,
		model = model, guns = {}, samples = {}, hp = Rules.MAX_HP, shield = Rules.MAX_SHIELD,
		max_hp = Rules.MAX_HP, max_shield = Rules.MAX_SHIELD, pos = Vector3.zero, root = CFrame.identity,
		model_yaw = 0, pitch = 0, flags = 0, slot = 1, lean_x = 0, present = false, dead = false, pitch_share = 1,
		dead_time = 0, hold = 0, confirmed = 0, seen = false, blink = 10, kick = 0, draw_k = 0,
		slide = 0, crouch = 0, air = 0, wall = 0, wall_side = -1, reload = 0, reload_t = 0, twirl = 0, pose_yaw = 0, tuck = 0, last_ground = true,
		velocity = Vector3.zero, boxes = {}, boxes_frame = -1,
		-- новые стволы: что о чужом оружии можно узнать по его выстрелам
		stance = {}, kicks = { 0, 0 }, side = 2, spin = 0, fired = 10, drum = 0, drum_goal = 0, empty = false, swing_i = 0,
	}, Actor)
	actor.loadout = info.loadout or Arsenal.DEFAULT_LOADOUT
	actor.mods = info.mods or { {}, {}, {} }
	self:arm(actor)
	actor.wall_hand = Guns.hand(model.upper, Vector3.zero, Stickman.SKIN, "fist")
	actor.wall_hand.visible = false
	actor.wall_hand.nohit = true
	if not bot then
		self:dress(actor)
		model.on_step = function(sprint)
			self:footstep(actor, sprint)
		end
	end
	actor.holder = Instance.new("Model")
	actor.holder.Name = if bot then "Bot" else "Player"
	actor.holder.Parent = self.folder
	actor.line = Marks.outline(actor.holder, Config.outline)
	actor.show_bars, actor.anchor = Marks.bars(self.folder, Vector3.zero, if bot then nil else info.name)
	actor.show_bars(1, 1, false)
	actor.shot_audio = Audio.player(if bot then self.shot else self.rifle_shot, -9.0, "Weapon", 6)
	actor.boom_audio = Audio.player(self.boom, -13.0, "Weapon", 2)
	self.actors[actor.id] = actor
	table.insert(self.list, actor)
	return actor
end

-- Оружие в руках по его лодауту
function Others:arm(actor)
	for _, gun in actor.guns do
		gun.node:remove()
	end
	table.clear(actor.guns)
	local kinds = { actor.loadout[1], actor.loadout[2], actor.loadout[3] or Arsenal.DEFAULT_LOADOUT[3], "potion" }
	for i, kind in kinds do
		if i < 4 and not Arsenal.valid(kind) then
			kind = Arsenal.DEFAULT_LOADOUT[i]
		end
		local gun = Guns[kind](actor.model.upper, Stickman.SKIN)
		if i < 4 then
			Guns.attach(gun, kind, Mods.clean(kind, actor.mods[i]))
			local spec = Mods.spec(kind, actor.mods[i])
			gun.reloadTime, gun.quiet, gun.voice_of, gun.spec = spec.reload, spec.silenced, spec.voice_of, spec
		end
		gun.node.nohit = true
		gun.node.visible = i == 1
		actor.guns[i] = gun
	end
end

function Others:dress(actor)
	local nodes = {}
	for i, gun in actor.guns do
		nodes[actor.loadout[i] or "potion"]=gun.node
	end
	Guns.tint(actor.wall_hand, Skins.dress(actor.model, nodes, actor.skin, actor.gun_skin, actor.wear))
end

-- Network tables are fresh instances even on respawns with unchanged cosmetics.
local function same_wear(a, b): boolean
	if a == b then return true end
	if type(a) ~= "table" or type(b) ~= "table" then return false end
	for slot, id in a do
		if b[slot] ~= id then
			return false
		end
	end
	for slot, id in b do
		if a[slot] ~= id then
			return false
		end
	end
	return true
end

function Others:look(id: number, skin: number, gun_skin, loadout, mods, wear,talent)
	local actor = self.actors[id]
	if not actor or actor.kind ~= "player" then
		return
	end
	actor.talent=talent
	mods = mods or actor.mods
	local rearm = false
	if loadout then
		for i = 1, 3 do
			rearm = rearm or loadout[i] ~= actor.loadout[i] or not Mods.same(mods[i] or {}, actor.mods[i] or {})
		end
	end
	if rearm then
		actor.loadout, actor.mods = loadout, mods
		self:arm(actor)
	end
	wear = wear or {}
	if rearm or actor.skin ~= skin or not same_wear(actor.gun_skin, gun_skin) or not same_wear(actor.wear, wear) then
		actor.skin, actor.gun_skin, actor.wear = skin, gun_skin, wear
		self:dress(actor)
	end
end

local function destroy(actor)
	actor.holder:Destroy()
	if actor.ghosts then
		actor.ghosts:destroy()
	end
	if actor.rope then
		actor.rope:destroy()
	end
	require(script.Parent.Projection).release(actor.anchor)
	actor.anchor:Destroy()
	actor.model.root:destroy()
end

-- чужой крюк: зацепился за anchor или отпустил (nil)
function Others:rope(id: number, anchor: Vector3?)
	local actor = self.actors[id]
	if not actor then
		return
	end
	actor.rope_to, actor.rope_at = anchor, self.time
	actor.ropeFlight = if anchor then math.max((anchor-actor.pos).Magnitude/Utility.HOOK_SPEED,.01) else nil
	if anchor then
		if actor.present then
			self.rope_audio:play(actor.pos, 6, -2, 45)
		end
	elseif actor.rope then
		actor.rope:hide()
	end
end

local function drop_rope(actor)
	actor.rope_to = nil
	if actor.rope then
		actor.rope:hide()
	end
end

function Others:remove(id: number)
	local actor = self.actors[id]
	if not actor then
		return
	end
	self.actors[id] = nil
	table.remove(self.list, table.find(self.list, actor))
	destroy(actor)
end

function Others:footstep(actor, sprint: boolean)
	if actor.air > 0.5 or (actor.pos - self.player.body.pos).Magnitude > 30 then
		return
	end
	self.step_audio.stream = self.steps[Mathx.randi_range(1, #self.steps)]
	self.step_audio.pitch_scale = randf_range(0.9, 1.1)
	self.step_audio.volume_db = if sprint then -5 else -9
	if actor.talent=="ninja" then self.step_audio.volume_db-=12 end
	self.step_audio:play(actor.pos, 6, -4, 45)
end

-- Снимок с сервера
function Others:snapshot(list, time: number)
	-- Multiple packets can carry the same snapshot. Update timing just once.
	if not self.lastSnapshot or time > self.lastSnapshot then
		if not self.lastSnapshot then self.renderTime = nil end
		local sample = self.time - time
		self.offset = if self.offset then min(self.offset + .002, sample) else sample
		local late = max(0, sample-self.offset)
		self.jitter = max((self.jitter or 0)*.91, min(late,.04))
		self.lastSnapshot = time
	end
	for _, entry in list do
		local actor = self.actors[entry.id]
		if not actor then
			continue
		end
		entry.time = time
		local samples = actor.samples
		local last = samples[#samples]
		if last and (last.time >= time) then
			continue
		end
		actor.last_seen = self.time
		-- Protection is server state, not an interpolated part of the pose.
		actor.safeFlag = bit32.band(entry.flags, Net.SAFE)
		actor.flags = bit32.bor(bit32.band(actor.flags, bit32.bnot(Net.SAFE)), actor.safeFlag)
		-- телепорт (появление): не тянем модель через весь город
		if not last or (entry.pos - last.pos).Magnitude > 6 then
			table.clear(samples)
			actor.drawAt, actor.seen_at = nil, nil
		end
		table.insert(samples, entry)
		if #samples > 20 then
			table.remove(samples, 1)
		end
		actor.present = true
		actor.model:set_spree(entry.spree)
		actor.max_hp, actor.max_shield = entry.max_hp, entry.max_shield
		local dead = bit32.band(entry.flags, Net.DEAD) ~= 0
		-- своё предсказание попадания держим, пока сервер не ответил
		if actor.hold > 0 and not dead then
			actor.hp = min(actor.hp, entry.hp)
			actor.shield = min(actor.shield, entry.shield)
		elseif self.time >= actor.confirmed then
			actor.hp, actor.shield, actor.guard = entry.hp, entry.shield, entry.guard
			if dead then
				actor.hp = 0
				self:fall(actor)
			elseif actor.dead then
				self:revive(actor)
			end
		end
	end
end

-- Соперник уколол стимулятор
function Others:stim(id: number)
	local actor = self.actors[id]
	if actor then
		actor.inject = 0
	end
end

-- Чужой укол: тот же шприц и та же рука, ускорение с момента, когда вошла игла
function Others:pose_stim(actor, delta: number)
	if not actor.inject then
		return
	end
	local before = actor.inject
	actor.inject += delta
	local model = actor.model
	if actor.inject >= Guns.INJECT_TIME or actor.dead then
		actor.inject = nil
		if actor.syringe then
			actor.syringe.node.visible = false
		end
		return
	end
	if not actor.syringe or actor.syringe.node.parent ~= model.upper then
		actor.syringe = Guns.syringe(model.upper)
	end
	local gun = actor.guns[actor.slot] or actor.guns[1]
	local rest = gun.node.cf:PointToWorldSpace(gun.left_rest or Guns.LEFT_HAND)
	local hand, turn, push, shown, tilt = Guns.inject_pose(actor.inject, rest)
	actor.syringe.node.cf = turn
	actor.syringe.node.visible = shown
	Guns.syringe_push(actor.syringe, push)
	model.head.cf = model.head.cf * CFrame.Angles(0.1 * tilt, 0, -0.24 * tilt)
	gun.left_hand.visible = false
	actor.wall_hand.visible = true
	actor.wall_hand.cf = turn
	model:reach_arm(1, hand)
	if before < Guns.INJECT_AT and actor.inject >= Guns.INJECT_AT then
		actor.stim_left = Utility.STIM_TIME
		self.stim_audio:play(actor.pos, 5, -4, 40)
	end
end

local function drop_trail(actor)
	actor.stim_left, actor.tail, actor.inject = 0, 0, nil
	if actor.syringe then
		actor.syringe.node.visible = false
	end
	if actor.ghosts then
		actor.ghosts:clear()
	end
end

function Others:hide(actor)
	drop_rope(actor)
	drop_trail(actor)
	if actor.holder.Parent and actor.model.root.visible then
		actor.model.root.visible = false
		actor.model.root:render(actor.root, actor.holder)
	end
	actor.drawAt = nil
	actor.seen = false
	actor.line.Enabled = false
	actor.show_bars(0, 0, false)
end

function Others:fall(actor)
	if actor.dead then
		return
	end
	actor.dead = true
	actor.trick = nil
	actor.model:acrobat(nil)
	drop_rope(actor)
	actor.dartTime = nil
	if actor.model.dartGun then actor.model.dartGun.visible=false end
	drop_trail(actor)
	actor.dead_time = 0
	actor.seen = false
	actor.line.Enabled = false
	actor.show_bars(0, 0, false)
	if actor.kind == "bot" then
		self:hide(actor)
	end
end

function Others:revive(actor)
	actor.dead = false
	actor.blink = 10
	actor.model.root.visible = true
end

-- Сервер подтвердил смерть
function Others:die(id: number)
	local actor = self.actors[id]
	if actor then
		actor.hp = 0
		actor.confirmed = self.time + 1.0
		actor.hold = 0
		self:fall(actor)
	end
end

function Others:position(id: number): Vector3?
	local actor = self.actors[id]
	return if actor and actor.present then actor.pos else nil
end

-- поймает ли его щит минигана выстрел из этой точки
function Actor:guards(from: Vector3): boolean
	if (self.guard or 0) <= 0 or bit32.band(self.flags, Net.GUARD) == 0 then
		return false
	end
	local way = Mathx.flat(from - self.pos)
	return way.Magnitude > 0.05 and way.Unit:Dot(Mathx.rotY(self.model_yaw).LookVector) >= Rules.GUARD_CONE
end

-- Своё попадание: сразу показываем, не дожидаясь сервера
function Actor:take_damage(amount: number)
	if self.hp <= 0 then
		return
	end
	local soaked = min(self.shield, amount)
	self.shield -= soaked
	-- Only a death event or a dead snapshot can put a remote actor down.
	self.hp = max(self.hp - (amount - soaked), 1)
	self.hold = 0.16
	self.blink = 0
	self.show_bars(self.shield / self.max_shield, self.hp / self.max_hp, self.seen, self.max_shield, self.max_hp)
end

-- Все, по кому сейчас можно попасть
local function teammate(self,actor)
	local teams=self.teams
	return teams and teams[self.me] and teams[self.me]==teams[actor.id]
end

function Others:targets()
 local out={}
 if self.training then
  for _,a in self.training do if a.hp>0 then table.insert(out,a) end end
  return out
 end
	for _, actor in self.list do
		if not teammate(self,actor) and actor.present and not actor.dead and actor.hp > 0 and bit32.band(actor.flags, Net.SAFE) == 0 then
			table.insert(out, actor)
		end
	end
	return out
end

-- Ближайшее попадание луча по живому бойцу
function Others:ray(from: Vector3, to: Vector3, wallDistance: number?)
	local dir = to - from
	local length2 = dir:Dot(dir)
	if length2 < 1e-8 then
		return nil
	end
	local best, result = 2, nil
	local bestEdge, edgeResult = 2, nil
	local visibleEnd = if wallDistance then min(1,wallDistance/math.sqrt(length2)) else 1
	for _,actor in self.training or self.list do
		if teammate(self,actor) or not actor.present or actor.dead or actor.hp <= 0 or bit32.band(actor.flags, Net.SAFE) ~= 0 then
			continue
		end
		local t = clamp((actor.pos - from):Dot(dir) / length2, 0, visibleEnd)
		if (from + dir * t - actor.pos).Magnitude > 1.8 then
			continue
		end
		-- хитбокс на каждый видимый блок в той позе, что на экране
		if not actor.dummy and actor.boxes_frame ~= self.frame_no then
			actor.boxes_frame = self.frame_no
			local parts = actor.model:hit_parts(actor.root, actor.hitScratch)
			actor.hitScratch = parts
			-- Ray-only boxes don't need the spatial grid's world bounds.
			for i, part in parts do
				local box = actor.boxes[i] or {}
				local cf, half = part.cf, part.size * .5
				box.c, box.r, box.u, box.b = cf.Position, cf.RightVector, cf.UpVector, -cf.LookVector
				box.hx, box.hy, box.hz = half.X, half.Y, half.Z
				box.zone, box.coreHalf = part.zone, part.coreHalf
				actor.boxes[i] = box
			end
			for i = #actor.boxes, #parts+1, -1 do actor.boxes[i] = nil end
		end
		for _, box in actor.boxes do
			local at, normal, inside = World.rayBox(box, from, dir)
			if not at and not inside then continue end
			if at and (at > visibleEnd or at >= best) then continue end

			-- Край рукава не должен перехватывать точный выстрел в голову.
			local direct, face = at, normal
			if box.coreHalf then
				local inCore
				direct, face, inCore = World.rayBox(box, from, dir, box.coreHalf)
				if inCore then direct, face = 0, -dir.Unit end
			elseif inside then
				direct, face = 0, -dir.Unit
			end
			if direct and direct < best and direct <= visibleEnd then
				best = direct
				result = { bot = actor, zone = box.zone, normal = face }
			elseif not direct and not result and at and at < bestEdge then
				bestEdge = at
				edgeResult = { bot = actor, zone = box.zone, normal = normal }
			end
		end
	end
	if not result then best, result = bestEdge, edgeResult end
	if result then
		result.position = from + dir * best
		result.distance = (result.position - from).Magnitude
	end
	return result
end

local function lerp_angle(a: number, b: number, t: number): number
	return a + angle_difference(a, b) * t
end

-- Интерполяция по времени сервера.
local function sample_at(actor, time: number)
	local samples = actor.samples
	local count = #samples
	if count == 0 then
		return nil
	end
	for i = count, 1, -1 do
		local a = samples[i]
		if a.time <= time then
			local b = samples[i + 1]
			if not b then
				return a.pos, a.yaw, a.pitch, a.model_yaw, a.flags, a.slot, a.lean, Vector3.zero
			end
			local span = max(b.time - a.time, 1e-3)
			local t = clamp((time - a.time) / span, 0, 1)
			return a.pos:Lerp(b.pos, t), lerp_angle(a.yaw, b.yaw, t), Mathx.lerp(a.pitch, b.pitch, t),
				lerp_angle(a.model_yaw, b.model_yaw, t), b.flags, b.slot, Mathx.lerp(a.lean, b.lean, t), (b.pos - a.pos) / span
		end
	end
	local a = samples[1]
	return a.pos, a.yaw, a.pitch, a.model_yaw, a.flags, a.slot, a.lean, Vector3.zero
end

local function has(flags: number, bit: number): number
	assert(flags)
	return if bit32.band(flags, bit) ~= 0 then 1 else 0
end

-- Чужая перезарядка проще своей: рука уносит магазин в сторону, швыряет и несёт новый
function Others:pose_reload(actor, gun, kind: string): Vector3?
	local t = actor.reload_t
	local marks = Guns.DROP_AT[kind]
	if not gun.mag or not marks then
		return nil
	end
	local turn = if kind == "fiveseven" or kind == "revolver" then CFrame.Angles(-0.26, 0, 0) else CFrame.identity
	if t <= 0 then
		gun.mag.visible = true
		gun.mag.cf = CFrame.new(gun.mag_pos) * turn
		actor.tossed = false
		return nil
	end
	local drop, fresh = marks[1], marks[2]
	local toss = Guns.TOSS[kind]
	if gun.offhand then
		-- левая держит щит: магазин меняется без неё
		local away = if t < drop then Mathx.smoothstep(.1,drop,t) else 1 - Mathx.smoothstep(fresh,.7,t)
		gun.mag.visible = t < drop or t >= fresh
		gun.mag.cf = CFrame.new(gun.mag_pos + V(0,-.3,.02) * away) * turn
		if t >= drop and not actor.tossed then
			actor.tossed = true
			local face = rotY(actor.pose_yaw)
			local velocity = face.RightVector * toss[1].X + V(0, toss[1].Y, 0) - face.LookVector * toss[1].Z
			local at = gun.mag:world(CFrame.new(actor.pos) * rotY(actor.model_yaw))
			Fx.drop(gun.mag_size_block, at, velocity, gun.mag.color or C(0.12, 0.12, 0.14), false, 4.0, nil, toss[2])
		end
		return nil
	end
	local under = gun.mag_pos + V(0, -0.11, 0)
	local out = gun.mag_pos + V(math.sign(toss[1].X) * 0.3, 0, 0.04)
	local belt = V(-0.22, -0.24, -0.02)
	local list = { { 0, gun.left_rest }, { 0.14, under }, { drop, out }, { fresh, belt }, { 0.63, under }, { 0.82, under }, { 1, gun.left_rest } }
	local hand = gun.left_rest
	for i = 2, #list do
		if t <= list[i][1] then
			hand = list[i - 1][2]:Lerp(list[i][2], Mathx.smoothstep(list[i - 1][1], list[i][1], t))
			break
		end
	end
	local carried = (t > 0.14 and t < drop) or (t >= fresh and t < 0.66)
	gun.mag.visible = carried or t <= 0.14 or t >= 0.66
	gun.mag.cf = CFrame.new(if carried then hand + V(0, 0.1, 0) else gun.mag_pos) * turn
	if t >= drop and not actor.tossed then
		actor.tossed = true
		local face = rotY(actor.pose_yaw)
		local velocity = face.RightVector * toss[1].X + V(0, toss[1].Y, 0) - face.LookVector * toss[1].Z
		local at = gun.mag:world(CFrame.new(actor.pos) * rotY(actor.model_yaw))
		Fx.drop(gun.mag_size_block, at, velocity, gun.mag.color or C(0.12, 0.12, 0.14), false, 4.0, nil, toss[2])
	end
	return hand
end

function Others:pose_gun(actor, pitch: number, delta: number)
	local model = actor.model
	local flags = actor.flags
	local slot = actor.slot
	local gun = actor.guns[slot] or actor.guns[1]
	for i, other in actor.guns do
		other.node.visible = i == (if actor.guns[slot] then slot else 1)
	end
	local sprinting = bit32.band(flags, Net.SPRINT) ~= 0
	local right, left = Guns.RIGHT_HAND, Guns.LEFT_HAND
	local kind = if slot == 4 then "potion" else actor.loadout[slot] or actor.loadout[1]
	local special = slot ~= 4 and Stance.has(kind)
	local state = actor.stance
	state.t, state.ammo = actor.reload_t, if actor.empty then 0 else 1
	state.sprint, state.phase, state.breath = sprinting, model.phase, model.breath
	state.ready, state.ads = actor.draw_k, 0
	state.sinceThrow = actor.fired
	state.since = actor.fired
	state.walk = math.min(model.stride / model.RUN_STRIDE, 1)
	state.kick, state.charge, state.spin, state.drum = actor.kicks, 0, actor.spin_angle or 0, actor.drum
	-- чужой лук натянут, пока он целится
	state.draw = if kind == "bow" and not actor.empty then actor.draw_k * 0.85 else 0
	state.swing = actor.swing
	local rest = if slot == 4 then POTION_POS else (Guns.REST[kind] or Guns.REST.rifle)
	local position = rest
	local pistol = slot ~= 4 and Guns.PISTOL[kind]
	if gun.right_rest then right = gun.right_rest end
	local angles = V(pitch, 0, 0)
	if slot == 4 then
		right, left = Guns.POTION_RIGHT, Guns.POTION_LEFT
		angles = Vector3.zero
		if gun.left_hand then
			gun.left_hand.cf = CFrame.new(left)
		end
	elseif sprinting and (pistol or kind=="mp7") then
		local hand, turn = Guns.pistol_carry(model.phase, 1, true)
		angles = turn
		position = hand - euler(turn.X, turn.Y, turn.Z):VectorToWorldSpace(gun.right_rest)
	elseif sprinting then
		position, angles = Guns.sprint_pose(model.phase)
	else
		if Stance.longGun[kind] then
			local stride = state.walk * (1-actor.draw_k)
			position = Stance.lowReady(rest,stride,actor.draw_k):Lerp(Guns.shoulder(kind),actor.draw_k)
			angles += V(.035,.36,-.055)*stride
		end
		local calm = model.calm
		position += V(0, sin(model.breath - 0.7) * 0.012, 0) * calm
		position += V(0, 0, 0.14 * actor.kick - (if pistol then 0 else 0.07 * math.max(pitch, 0)))
		angles += V(0.22 * actor.kick, 0, 0)
		if pistol then
			position = Guns.pistol_orbit(position, pitch - model.aim_pitch * Stickman.TORSO_PITCH)
		end
		left = gun.left_rest or left
	end
	local own, turn_to, loose = nil, nil, 0
	if special then
		own, turn_to, loose = Stance.carry(kind, state)
		if own then
			position, angles = own + V(0, 0, 0.1 * actor.kick), turn_to
			if loose < 1 then
				angles += V(pitch * (1 - loose), 0, 0)
			end
		end
	end
	local basis = euler(angles.X, angles.Y, angles.Z)
	if not sprinting and not (own and loose >= 1) then
		if actor.kind ~= "bot" then
			basis = model.tilt:Inverse() * basis
		end
		-- корпус уже наклонён на свою долю взгляда, стволу остаётся остальное
		basis = Mathx.rotX(-model.aim_pitch * Stickman.TORSO_PITCH) * basis
	end
	local chest, poles = Stance.body(if slot == 4 then "potion" else kind, state)
	model.chest_goal, model.poles = chest or Stickman.CHEST_TURN, poles
	local carry = Stance.mp7Carry(model,kind=="mp7" and sprinting and actor.reload_t==0,delta)
	model.carry = if kind=="mp7" then carry else 0
	if pistol then
		local k = if sprinting then 0 else actor.draw_k
		if k < 1 then
			local hand, turn = Guns.pistol_carry(model.phase, if sprinting then 1 else model.stride / model.RUN_STRIDE, sprinting)
			local low = euler(turn.X, turn.Y, turn.Z)
			basis = low:Lerp(basis, k)
			position = (hand - low:VectorToWorldSpace(gun.right_rest)):Lerp(position, k)
			if actor.reload < 0.5 then
				model.carry = 1 - k
			end
		end
	end
	if actor.reload > 0 and slot ~= 4 and kind ~= "bow" then
		basis = basis:Lerp(if gun.guns then euler(pitch * 0.1, 0, 0) else euler(0.3 + pitch * 0.1, 0.3, 0.5), actor.reload)
		position = position:Lerp(if pistol then Guns.PISTOL_RELOAD elseif gun.guns then rest else rest + V(-0.08, 0.045, -0.115), actor.reload)
	end
	actor.twirl = 0
	if kind == "hunter" and slot ~= 4 and actor.reload_t == 0 and not actor.empty then
		local spin, aside = Stance.spin(actor.fired)
		actor.twirl = spin
		position += V(0.07, 0.025, 0.02) * aside
		basis *= euler(0, 0.42 * aside, 0)
	end
	if gun.right_hand and gun.right_rest and not gun.guns then
		gun.right_hand.cf = CFrame.new(gun.right_rest)
	end
	if actor.reload_t > 0 and slot ~= 4 then
		local add, shift, spin = Guns.flourish(kind, actor.reload_t)
		basis = basis * euler(add.X, add.Y, add.Z)
		position += shift
		actor.twirl = spin
	end
	local wall, side = actor.wall, actor.wall_side
	if side > 0 and wall > 0 then
		position = V(Mathx.lerp(position.X, -position.X, wall), position.Y, position.Z)
	end
	gun.node.cf = Stance.carryTransition(model,gun.node,sprinting,basis + position,delta,actor.reload)
	if model.flipFold and model.flipFold > 0 and Stance.longGun[kind] then
		gun.node.cf = Guns.fold_pose(gun.node.cf, model.flipFold)
	end
	if special then
		if kind ~= "katana" and kind ~= "bow" and not gun.guns then
			Guns.keep_out(gun, model, if not sprinting and Stance.longGun[kind] then max(actor.draw_k,1-state.walk) * (1-actor.reload) else 0, actor.reload)
		end
		state.belt = gun.node.cf:PointToObjectSpace(V(-0.2, 0.03, -0.14))
		if kind == "bow" then
			local into = gun.node.cf:Inverse()
			state.quiver, state.free = into * Stance.QUIVER, into * Stance.free_hand(state)
		end
		left, right = Stance.parts(gun, kind, state)
		if not gun.guns then
			gun.left_hand.cf = CFrame.new(left)
			gun.right_hand.cf = CFrame.new(right)
		end
	elseif slot ~= 4 then
		Guns.keep_out(gun, model, if not sprinting and Stance.longGun[kind] then max(actor.draw_k,1-state.walk) * (1-actor.reload) else 0, actor.reload)
		local thrown = self:pose_reload(actor, gun, kind)
		if thrown then
			left = thrown
		end
		gun.left_hand.cf = CFrame.new(thrown or gun.left_rest)
	end
	if slot ~= 4 then
		Stance.glow(gun, state)
	end
	if gun.offhand then
		left = Stance.offhand(gun, actor.guard_k or 0, carry, model.phase, (actor.guard or 0) > 0, actor.reload)
	end
	local on_wall = wall > 0.01 and kind ~= "bow" and kind ~= "katana"
	gun.left_hand.visible = not on_wall or wall < 0.5
	actor.wall_hand.visible = on_wall
	actor.rope_hand = nil
	if gun.guns then
		local leaning = on_wall and wall >= 0.5
		gun.guns[2].visible = not (leaning and side < 0) and not (not on_wall and actor.rope_to ~= nil)
		gun.guns[1].visible = not (leaning and side > 0)
	end
	if not on_wall then
		if actor.rope_to and actor.reload < 0.5 then
			-- левая рука держит трос
			local world = model.upper:world(CFrame.new(actor.pos) * rotY(actor.model_yaw))
			local shoulder = V(-0.26, 0.43, 0)
			local hand = shoulder + Mathx.normalized(world:PointToObjectSpace(actor.rope_to) - shoulder) * 0.52
			actor.rope_hand = hand
			gun.left_hand.visible = false
			actor.wall_hand.visible = true
			actor.wall_hand.cf = CFrame.new(hand)
			model:reach_arm(1, hand)
			model:reach_arm(2, gun.node.cf:PointToWorldSpace(right))
			return
		end
		if actor.reload < 0.5 and kind ~= "bow" and kind ~= "katana"
			and model:brace(gun, actor.wall_hand, left, right) then return end
		if slot ~= 4 and Guns.ONE_HANDED[kind] and actor.reload < 0.999 then
			local _, _, free = Guns.pistol_carry(model.phase, if sprinting then 1 else model.stride / model.RUN_STRIDE,
				sprinting)
			local hand = Guns.LOOSE_HAND:Lerp(free, model.carry)
				:Lerp(gun.node.cf:PointToWorldSpace(left), actor.reload)
			gun.left_hand.visible = false
			actor.wall_hand.visible = true
			actor.wall_hand.cf = CFrame.new(hand)
			model:reach_arm(1, hand)
			model:reach_arm(2, gun.node.cf:PointToWorldSpace(right))
			return
		end
		local joined = 1 - model.carry
		if model.carry > 0.03 and not gun.offhand then
			local _, _, free = Guns.pistol_carry(model.phase, if sprinting then 1 else model.stride / model.RUN_STRIDE,
				sprinting)
			local hand = free:Lerp(gun.node.cf:PointToWorldSpace(left), joined)
			gun.left_hand.visible = false
			actor.wall_hand.visible = true
			actor.wall_hand.cf = CFrame.new(hand)
			model:reach_arm(1, hand)
			model:reach_arm(2, gun.node.cf:PointToWorldSpace(right))
			return
		end
		local support = if Stance.longGun[kind] and not gun.offhand and actor.reload <= 0
			then Stance.support(sprinting, state.walk, actor.draw_k, 0) else 0
		model:hold(gun.node, left, right, support)
		return
	end
	local touch = model.upper.cf:PointToObjectSpace(model:wall_point(side, 0.45))
	local grip = gun.node.cf:PointToWorldSpace(right)
	local support = gun.node.cf:PointToWorldSpace(left)
	local hand = (if side < 0 then support else grip):Lerp(touch, wall)
	if side < 0 then
		model:reach_arm(1, hand)
		model:reach_arm(2, grip)
	else
		model:reach_arm(2, hand)
		model:reach_arm(1, support:Lerp(grip, wall))
	end
	actor.wall_hand.cf = CFrame.new(hand)
end

local function update_outline(actor, delta: number)
	if actor.blink <= 1 then
		actor.blink += delta
		if actor.blink >= 0.4 then
			actor.blink = 10
		end
	end
	local color = if actor.friendly then Color3.fromRGB(71,211,255) else Config.outline
	local shown = actor.friendly or Config.outline_on
	if actor.blink <= 1 then
		actor.line.FillColor = color
		shown = true
	end
	local fill = 1 - .63 * (1 - clamp((actor.blink - .065) / .32, 0, 1))
	if actor.lastFill ~= fill then actor.line.FillTransparency, actor.lastFill = fill, fill end
	if actor.line.OutlineColor ~= color then
		actor.line.OutlineColor = color
	end
	local alpha = if shown then 0 else 1
	if actor.line.OutlineTransparency ~= alpha then
		actor.line.OutlineTransparency = alpha
	end
end

function Others:update_actor(actor, delta: number, time: number)
	actor.hold = max(actor.hold - delta, 0)
	actor.kick *= exp(-16 * delta)
	actor.fired += delta
	for i = 1, 2 do
		actor.kicks[i] *= exp(-13 * delta)
	end
	actor.spin = move_toward(actor.spin, if actor.fired < 0.25 then 1 else 0, delta * 3)
	actor.spin_angle = ((actor.spin_angle or 0) + actor.spin * 34 * delta) % (math.pi * 2)
	local up = bit32.band(actor.flags, Net.GUARD) ~= 0 and (actor.guard or 0) > 0
	actor.guard_k = move_toward(actor.guard_k or 0, if up then 1 else 0, delta * 6)
	for _, gun in actor.guns do
		if gun.guard then
			Guns.deploy(gun.guard, actor.guard_k)
		end
	end
	actor.drum += (actor.drum_goal - actor.drum) * min(14 * delta, 1)
	if actor.swing then
		actor.swing.t += delta
		if actor.swing.t >= Stance.SWING_TIME then
			actor.swing, actor.trail = nil, nil
		end
	end
	-- руки с пистолетом: выпрямлены, пока он целится или стреляет
	local busy = bit32.band(actor.flags, Net.ENGAGED) ~= 0 or actor.kick > 0.05
	actor.draw_k = Mathx.lerp(actor.draw_k, if busy then 1 else 0, 1 - exp(-(if busy then 26 else 7) * delta))
	local pos, yaw, pitch, model_yaw, flags, slot, lean, velocity = sample_at(actor, time)
	if not pos or not flags then
		return
	end
	if actor.dead then
		-- тело остаётся в той позе и падает на спину
		if actor.kind == "bot" then
			return
		end
		actor.dead_time += delta
		if actor.dead_time > FALL_SHOWN then
			self:hide(actor)
			return
		end
		local k = min(actor.dead_time * 2.4, 1) ^ 2
		local turned = rotY(actor.model_yaw) * Mathx.rotX(1.5 * k)
		local feet = V(0, -0.95, 0)
		actor.root = CFrame.new(actor.pos) * (CFrame.new(feet - turned:VectorToWorldSpace(feet) + V(0, 0.13 * k, 0)) * turned)
		actor.model.root:render(actor.root, actor.holder)
		return
	end
	-- чужие разворачиваются плавно, а не щелчком; стреляющий доворачивает быстрее, чтобы ствол не врал
	if actor.seen_at and (pos - actor.pos).Magnitude < 6 and time - actor.seen_at < 0.5 then
		local rate = if bit32.band(flags, Net.ENGAGED) ~= 0 then 18 else 9
		local diff = angle_difference(actor.model_yaw, model_yaw)
		model_yaw = actor.model_yaw + clamp(diff * (1 - exp(-18 * delta)), -rate * delta, rate * delta)
		velocity = actor.velocity:Lerp(velocity, 1 - exp(-10 * delta))
	end
	actor.seen_at = time
	flags = bit32.bor(bit32.band(flags, bit32.bnot(Net.SAFE)), actor.safeFlag or 0)
	actor.pos, actor.pitch, actor.model_yaw, actor.flags, actor.slot, actor.velocity = pos, pitch, model_yaw, flags, slot, velocity
	actor.lean_x,actor.leanV = Mathx.damp(actor.lean_x,actor.leanV,lean,40,delta)
	actor.slide,actor.slideV = Mathx.damp(actor.slide,actor.slideV,has(flags, Net.SLIDE),if has(flags, Net.SLIDE)==1 then 24 else 15,delta)
	if has(flags, Net.CROUCH)==1 and actor.slide > actor.crouch then
		actor.crouch,actor.crouchV = actor.slide,0
	end
	actor.crouch,actor.crouchV = Mathx.damp(actor.crouch,actor.crouchV,has(flags, Net.CROUCH),16,delta)
	actor.air,actor.airV = Mathx.damp(actor.air,actor.airV,has(flags, Net.AIR),34,delta)
	actor.wall = move_toward(actor.wall, has(flags, Net.WALL), delta * 8)
	actor.reload,actor.reloadV = Mathx.damp(actor.reload,actor.reloadV,has(flags, Net.RELOAD),24,delta)
	-- доля перезарядки: чужая идёт по тем же ключам, что и своя
	local spec = Arsenal.GUNS[actor.loadout[actor.slot] or actor.loadout[1]]
	if spec and actor.slot ~= 4 and has(flags, Net.RELOAD) > 0 then
		actor.reload_t = min(actor.reload_t + delta / (actor.guns[actor.slot].reloadTime or spec.reload), 1)
		if actor.reload_t > 0.8 then
			actor.empty = false
		end
	else
		actor.reload_t = 0
		-- лук и болт перезаряжаются быстрее, чем приходит флаг
		if actor.empty and actor.fired > (if spec then spec.reload + 0.6 else 1) then
			actor.empty = false
		end
	end
	if actor.wall > 0 and bit32.band(flags, Net.WALL) ~= 0 then
		actor.wall_side = if bit32.band(flags, Net.WALL_RIGHT) ~= 0 then 1 else -1
	end
	local grounded = bit32.band(flags, Net.AIR) == 0
	if grounded and not actor.last_ground and (pos - self.player.body.pos).Magnitude < 30 then
		self.land_audio:play(pos, 6, -4, 45)
	end
	actor.last_ground = grounded

	local model = actor.model
	model.root.visible = true
	local carried = actor.loadout[actor.slot] or actor.loadout[1]
	local square = actor.slot ~= 4 and (Guns.AKIMBO[carried] or carried == "bow")
	model.torso_turn = if square then 0 else -0.95 * actor.reload
	model.aim_turn = clamp(angle_difference(model_yaw, yaw), -1.3, 1.3) * actor.wall
	local loc = rotY(-model_yaw):VectorToWorldSpace(velocity)
	local share = if bit32.band(flags, Net.SPRINT) ~= 0 then 0.25
		elseif actor.slide > 0.5 then 0.4
		elseif actor.wall > 0.5 then 0.5
		else 1
	actor.pitch_share = move_toward(actor.pitch_share, share, delta * 5)
	model.aim_pitch = pitch * actor.pitch_share
	model.climbing = bit32.band(flags, Net.MANTLE) ~= 0
	local trick = if bit32.band(flags, Net.ROLL) ~= 0 then "roll" elseif bit32.band(flags, Net.FLIP) ~= 0 then "flip" else nil
	if trick and trick ~= actor.trick then model:acrobat(trick) end
	actor.trick = trick
	model:animate(delta, loc, actor.lean_x, actor.slide, actor.air, 0, 0, actor.crouch, actor.wall, actor.wall_side, 0.45)
	actor.pose_yaw = yaw
	self:pose_gun(actor, pitch, delta)
	-- щит держит левая: если она занята, щита не видно
	local held = actor.guns[actor.slot] or actor.guns[1]
	if held.offhand then held.offhand.visible = held.left_hand.visible end
	if actor.twirl ~= 0 then
		Guns.twirl(actor.guns[actor.slot] or actor.guns[1], actor.twirl)
	end
	self:pose_stim(actor, delta)
	if model.dartGun then model.dartGun.visible=false end
	if actor.dartTime then
		actor.dartTime += delta
		Guns.dart_pose(model,actor.guns[actor.slot] or actor.guns[1],actor.wall_hand,actor.dartTime)
		if actor.dartTime >= .51 then actor.dartTime = nil end
	end
	actor.root = CFrame.new(pos) * rotY(model_yaw)
	local blade = actor.guns[actor.slot] or actor.guns[1]
	actor.trail = if actor.swing then Stance.trail(blade, blade.node:world(actor.root), actor.swing, actor.trail) else nil
	-- чужой лазерный прицел светит: по лучу видно, откуда целятся
	if blade.beam then
		Guns.beam(blade, blade.node:world(actor.root), self.world)
	end
	actor.poseFrame = self.frame_no
	if actor.rope_to then
		actor.rope = actor.rope or Utility.make_rope(self.folder)
		local from = model.upper:world(actor.root) * (actor.rope_hand or V(-0.2, 0.35, -0.3))
		local flight = actor.ropeFlight
		local k = clamp((self.time - actor.rope_at) / flight, 0, 1)
		actor.rope:draw(from, from:Lerp(actor.rope_to, k))
		-- если «отпустил» потерялось, трос не висит вечно
		if self.time - actor.rope_at > 3.5 then
			drop_rope(actor)
		end
	end
	actor.anchor.CFrame = CFrame.new((actor.root.Position + V(0, 1.36, 0)) * S)
	actor.friendly=teammate(self,actor)
	update_outline(actor, delta)
	-- шлейф копий: фиолетовый под стимулятором, синий за крюком
	actor.stim_left = max((actor.stim_left or 0) - delta, 0)
	actor.tail = if actor.rope_to then 0.55 else max((actor.tail or 0) - delta, 0)
	local trail = if actor.stim_left > 0 then "purple" elseif actor.tail > 0 then "blue" else nil
	if trail and (pos - self.player.body.pos).Magnitude > 55 then
		trail = nil
	end
	if trail and not actor.ghosts then
		actor.ghosts = Ghosts.new(self.folder)
	end
	if actor.ghosts then
		actor.ghosts:update(delta, trail, model, actor.root.Position)
	end
end

function Others:impact_at(at: Vector3, normal: Vector3)
	for _ = 1, 4 do
		local away = normal * randf_range(0.2, 0.55) + V(randf_range(-0.3, 0.3), randf_range(-0.2, 0.35), randf_range(-0.3, 0.3))
		local color = C(1.0, randf_range(0.6, 0.9), 0.25)
		Fx.bit({
			pos = at + normal * 0.03, vel = away / 0.22, gravity = Vector3.zero, size = V(0.035, 0.035, 0.035),
			life = 0.22, shrink = true, colors = { color, color, color },
		})
	end
	self.impact_audio.pitch_scale = randf_range(0.8, 1.25)
	self.impact_audio:play(at, 7, -4, 90)
end

local function tracerPart(folder)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = C(1.0, 0.72, 0.25)
	part.Size = V(0.04, 0.04, 0.85) * S
	part.Transparency = 1
	part.Parent = folder
	return part
end

-- Чужой выстрел: трассер, вспышка, звук. Урон считает сервер
function Others:fire(id: number, kind: string, points)
	local actor = self.actors[id]
	if not actor or not actor.present then
		return
	end
	actor.kick, actor.fired = 1, 0
	actor.model:shot(Guns.BODY_KICK[kind] or 1)
	local slot = table.find(actor.loadout, kind) or 1
	local held = actor.guns[slot]
	local muzzle_at = held.muzzle
	if held.muzzles then
		actor.side = if actor.side == 1 then 2 else 1
		actor.kicks[actor.side] = 1
		muzzle_at = held.guns[actor.side].cf * (held.muzzles[actor.side] - V(held.gun_x[actor.side], 0, 0))
	end
	local gunFrame = held.node:world(actor.root)
	if self.emitCase then self.emitCase(kind,gunFrame,actor.side) end
	local muzzle = gunFrame:PointToWorldSpace(muzzle_at)
	local gun = held.spec or Arsenal.GUNS[kind]
	if kind == "bot" then
		local from, direction = points[1], points[2]
		table.insert(self.bullets, {
			part = tracerPart(self.folder), at = from, origin = from, direction = direction, life = 70, heard = false,
		})
		actor.shot_audio.pitch_scale = randf_range(0.82, 0.92)
		actor.shot_audio:play(from, 7, -4, 90)
		return
	end
	local me = self.player.body.pos + V(0, 0.6, 0)
	local silenced = (gun and gun.suppressed) or held.quiet
	local fire = gun and gun.fire
	for _, point in points do
		if fire == "beam" and gun.trigger ~= "charge" then
			Fx.streak(muzzle, point, C(0.74, 0.38, 1.0), 0.07, 0.12)
			Fx.flash(point, 0.13, C(0.74, 0.38, 1.0), 0.08)
		elseif fire == "beam" then
			Fx.streak(muzzle, point, C(0.3, 0.95, 1.0), 0.17, 0.4)
			Fx.streak(muzzle, point, C(0.92, 1.0, 1.0), 0.055, 0.55)
			Fx.flash(point, 0.4, C(0.3, 0.95, 1.0), 0.12)
		elseif fire == "flame" then
			local way = point - muzzle
			if way.Magnitude > 0.2 then
				Fx.flames(muzzle, way.Unit, min(way.Magnitude, gun.range), Vector3.zero)
			end
			continue
		elseif not silenced then
			Fx.tracer(muzzle, point)
		end
		Fx.flash(point, 0.05, C(1, 0.9, 0.3), 0.12)
		-- свист, если прошло рядом с головой
		local way = point - muzzle
		local t = clamp((me - muzzle):Dot(way) / max(way:Dot(way), 1e-9), 0, 1)
		if t > 0.05 and (muzzle + way * t - me).Magnitude < 1.3 then
			self.whiz_audio.pitch_scale = randf_range(0.85, 1.2)
			self.whiz_audio:play()
		end
	end
	local shotgun = fire == "pellets"
	local sound = if held.voice_of and Arsenal.VOICES[held.voice_of] then held.voice_of else kind
	local voice = Arsenal.VOICES[sound]
	if silenced then
		-- глушитель: ни вспышки, ни трассера, и слышно только вблизи
		actor.quiet_audio = actor.quiet_audio or Audio.player(self.rifle_shot, -15, "Weapon", 4)
		actor.quiet_audio.muffle = true
		actor.quiet_audio.stream = self.gun_shots[sound] or self.rifle_shot
		actor.quiet_audio.pitch_scale = randf_range(1.12, 1.24)
		actor.quiet_audio:play(muzzle, 5, -6, 45)
		return
	end
	if fire ~= "flame" then
		Fx.flash(muzzle, if shotgun or kind == "sniper" or kind == "awp" then 0.2 else 0.09, C(1, 0.75, 0.25), 0.04)
	end
	local audio = if shotgun then actor.boom_audio else actor.shot_audio
	if shotgun then
		audio.pitch_scale = randf_range(0.93, 1.07) * (gun.boom_pitch or 1)
	elseif voice then
		audio.stream = self.gun_shots[sound] or self.rifle_shot
		audio.volume_db = voice[1] - 1
		audio.pitch_scale = randf_range(voice[2], voice[3])
	else
		audio.pitch_scale = randf_range(0.93, 1.07)
	end
	audio:play(muzzle, 9, -2, 140)
end

-- Чужой пуск ракеты, гранаты, стрелы или болта: вспышка и звук. Сам снаряд рисует Projectiles
-- числа ствола чужого бойца вместе с его конверсией: для полёта его снарядов
function Others:spec_of(id: number, kind: string)
	local actor = self.actors[id]
	local held = actor and actor.guns[table.find(actor.loadout, kind) or 0]
	return held and held.spec
end

function Others:launch(id: number, kind: string)
	local actor = self.actors[id]
	if not actor or not actor.present then
		return
	end
	actor.kick, actor.fired, actor.empty = 1, 0, true
	actor.model:shot(Guns.BODY_KICK[kind] or 1)
	local held = actor.guns[table.find(actor.loadout, kind) or 1]
	if self.emitCase then self.emitCase(kind,held.node:world(actor.root)) end
 local muzzle = held.node:world(actor.root):PointToWorldSpace(held.muzzle)
	if kind == "launcher" then
		Fx.flash(muzzle, 0.25, C(1, 0.65, 0.2), 0.07)
		Fx.smoke(muzzle, V(0, 1, 0))
		actor.drum_goal += math.pi / 3
	end
	local sound = if held.voice_of and Arsenal.VOICES[held.voice_of] then held.voice_of else kind
	local voice = Arsenal.VOICES[sound]
	if voice then
		actor.shot_audio.stream = self.gun_shots[sound] or self.rifle_shot
		actor.shot_audio.volume_db = voice[1] - 1
		actor.shot_audio.pitch_scale = randf_range(voice[2], voice[3])
		actor.shot_audio:play(muzzle, 9, -2, 140)
	end
end

-- Чужой взмах катаной
function Others:swing(id: number, kind: string)
	local actor = self.actors[id]
	if not actor or not actor.present then
		return
	end
	actor.swing_i = actor.swing_i % 3 + 1
	actor.swing, actor.trail, actor.fired = { i = actor.swing_i, t = 0 }, nil, 0
	local voice = Arsenal.VOICES[kind]
	if voice then
		actor.shot_audio.stream = self.gun_shots[kind] or self.rifle_shot
		actor.shot_audio.volume_db = voice[1]
		actor.shot_audio.pitch_scale = randf_range(voice[2], voice[3])
		actor.shot_audio:play(actor.pos, 6, -3, 45)
	end
end

function Others:move_bullets(delta: number)
	local player = self.player
	for i = #self.bullets, 1, -1 do
		local bullet = self.bullets[i]
		local from = bullet.at
		local step = min(BULLET_SPEED * delta, bullet.life)
		local to = from + bullet.direction * step
		local wall = self.world:raycast(from, to)
		local stop = if wall then wall.position else to
		local gone = false
		local head = player.body.pos + V(0, 0.6, 0)
		local way = stop - from
		local t = clamp((head - from):Dot(way) / max(way:Dot(way), 1e-9), 0, 1)
		local passing = from + way * t
		-- пуля дошла до меня: дальше не летит (урон присылает сервер)
		if not player.dead and Vector2.new(passing.X - head.X, passing.Z - head.Z).Magnitude < 0.3
			and passing.Y < head.Y + 0.35 and passing.Y > player.body.pos.Y - 0.95 then
			gone = true
		end
		if not bullet.heard and (passing - head).Magnitude < 1.3 then
			bullet.heard = true
			self.whiz_audio.pitch_scale = randf_range(0.85, 1.2)
			self.whiz_audio:play()
		end
		if not gone and wall then
			self:impact_at(wall.position, wall.normal or Vector3.yAxis)
			gone = true
		end
		bullet.at = to
		bullet.life -= step
		if gone or bullet.life <= 0 then
			bullet.part:Destroy()
			table.remove(self.bullets, i)
			continue
		end
		local back = to - bullet.direction * 0.42
		bullet.part.CFrame = CFrame.lookAt(back * S, (back + bullet.direction) * S)
		bullet.part.Transparency = if (to - bullet.origin).Magnitude > 0.8 then 0 else 1
	end
end

-- Раз в кадр: сгладить положения и пошевелить модели
-- На время катсцены чужих не видно: на экране только победитель
function Others:set_hidden(on: boolean)
	self.hidden = on
	if on then
		for _, actor in self.list do
			self:hide(actor)
		end
		self:clear_bullets()
	end
end

function Others:update(delta: number)
	self.time += delta
	self.frame_no += 1
	-- Slow down briefly on jitter instead of rewinding an already displayed target.
	local goal = self.time - (self.offset or 0) - MIN_DELAY - (self.jitter or 0)
	local time = goal
	if self.renderTime and math.abs(goal - self.renderTime) < GONE then
		-- Absorb jitter gradually; don't stop the whole roster for a late packet.
		local nominal = self.renderTime + delta
		time = nominal + clamp(goal - nominal, -delta*.15, delta*.15)
	end
	self.renderTime = time
	if self.hidden then
		return
	end
	for _, actor in self.list do
		if actor.present and self.time - actor.last_seen > GONE then
			-- ушёл в хаб или вышел: снимки о нём больше не приходят
			actor.present = false
			table.clear(actor.samples)
			self:hide(actor)
		elseif actor.present then
			self:update_actor(actor, delta, time)
		end
	end
	self:move_bullets(delta)
end

-- Use the final camera, including spectating and stretch. Never throttle
-- simulation, hitboxes, nearby rigs or a rig crossing the edge of the view.
local function inView(camera, pos, xSlope, ySlope)
	local p = camera:PointToObjectSpace(pos * S) / S
	if p.Magnitude < 10 then return true end
	local z = -p.Z
	return z > -3 and math.abs(p.X) <= (z+3)*xSlope+3 and math.abs(p.Y) <= (z+3)*ySlope+3
end

function Others:drawModels(camera, fov, scale, viewport)
	if self.hidden or #self.list == 0 then return end
	local slope = math.tan(math.rad(fov)*.5)
	local xSlope = slope * viewport.X / max(viewport.Y, 1)
	local ySlope = slope / scale
	local parts, frames = self.drawParts, self.drawFrames
	if not parts then
		parts, frames = {}, {}
		self.drawParts, self.drawFrames = parts, frames
	end
	table.clear(parts)
	table.clear(frames)
	for _,actor in self.list do
		if actor.poseFrame ~= self.frame_no or not actor.present or actor.dead then continue end
		actor.inView = inView(camera, actor.pos, xSlope, ySlope)
		if actor.inView or not actor.drawAt or self.time >= actor.drawAt
			or inView(camera, actor.lastDrawPos, xSlope, ySlope) then
			actor.model.root:queueRender(actor.root, actor.holder, parts, frames)
			actor.lastDrawPos = actor.pos
			actor.drawAt = self.time + .05 + (actor.id % 7) * .003
		end
	end
	if #parts > 0 then workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged) end
end

-- Кто сейчас на виду у камеры (eye в метрах). За кадр проверяем по нескольку бойцов
function Others:watch(eye: Vector3, count: number)
	if self.hidden then
		return
	end
	for _ = 1, min(count, #self.list) do
		self.watched = self.watched % #self.list + 1
		local actor = self.list[self.watched]
		local seen = false
		if actor.present and not actor.dead and actor.inView ~= false then
			local side = rotY(actor.model_yaw).RightVector * 0.24
			seen = Marks.seen(self.world, eye, {
				actor.pos + V(0, 0.82, 0), actor.pos + V(0, 0.35, 0), actor.pos + V(0, 0.45, 0) + side,
				actor.pos + V(0, 0.45, 0) - side, actor.pos - V(0, 0.15, 0), actor.pos - V(0, 0.65, 0),
			})
			-- в кустах не подсвечивается и без полоски здоровья
			if seen and self.world:hidden(eye, actor.pos + V(0, 0.6, 0)) and self.world:hidden(eye, actor.pos - V(0, 0.3, 0)) then
				seen = false
			end
		end
		local changed = seen ~= actor.seen
		if changed then
			actor.seen = seen
			actor.line.Enabled = seen
		end
		if changed or seen then
			actor.show_bars(actor.shield / actor.max_shield, max(actor.hp, 0) / actor.max_hp,
				seen, actor.max_shield, actor.max_hp, bit32.band(actor.flags, Net.SAFE) ~= 0)
		end
	end
end

-- Цвет обводки поменяли в настройках
function Others:recolor()
	for _, actor in self.list do
		actor.line.OutlineColor = Config.outline
		actor.line.OutlineTransparency = if Config.outline_on then 0 else 1
	end
end

-- Вышли в хаб: летящие пули больше не нужны
function Others:clear_bullets()
	for _, bullet in self.bullets do
		bullet.part:Destroy()
	end
	table.clear(self.bullets)
end

return Others
