local Arena=require(script.Parent.Arena)
-- Инвентарь на 5 ячеек, стрельба, отдача, тряска камеры и анимации рук (weapon.gd)
local Mathx = require(script.Parent.Mathx)
local Perks = require(script.Parent.Perks)
local Recoil = require(script.Parent.Recoil)
local Config = require(script.Parent.Config)
local Gadgets = require(script.Parent.GadgetRules)
local Input = require(script.Parent.Input)
local Audio = require(script.Parent.Audio)
local Sounds = require(script.Parent.Sounds)
local Guns = require(script.Parent.Guns)
local Fx = require(script.Parent.Fx)
local Rules = require(script.Parent.Rules)
local Arsenal = require(script.Parent.Arsenal)
local Mods = require(script.Parent.Mods)
local Skins = require(script.Parent.Skins)
local Stickman = require(script.Parent.Stickman)
local Stance = require(script.Parent.Stance)

local V = Vector3.new
local C = Color3.new
local UP = V(0, 1, 0)
local PI, TAU = math.pi, math.pi * 2
local rad, sin, cos, min, max, abs, clamp, floor, sign = math.rad, math.sin, math.cos, math.min, math.max, math.abs, math.clamp, math.floor, math.sign
local lerp, smoothstep, randf_range, pick = Mathx.lerp, Mathx.smoothstep, Mathx.randf_range, Mathx.pick
local rotX, rotY, euler, move_toward = Mathx.rotX, Mathx.rotY, Mathx.euler, Mathx.move_toward

local function round(x: number): number
	return floor(x + 0.5)
end

-- Числа каждого оружия лежат в Arsenal
local CLICK_BUFFER = 0.2 -- одиночные: нажатие чуть раньше готовности не пропадает

-- Дробовик
local SG_VOLUME = -13.0
local SG_SHELL_TIME = 0.5
local SG_START_TIME = 0.25

-- Щит-зелье
local POTION_SHIELD = Rules.POTION_SHIELD
local POTION_MAX = Rules.POTION_MAX
local POTION_REGEN = Rules.POTION_REGEN
local DRINK_TIME = Rules.DRINK_TIME
local POTION_POS = V(0.12, 0.3, -0.33)
local MOUTH_POS = V(0.02, 0.645, -0.275)
local POTION_COLOR = C(0.2, 0.7, 1.0)

local ZONE_DAMAGE = Rules.ZONE
local BOB_POWER = .48
local COMBO_TIME = 0.6
local GIBS = 12
local RELOAD_TURN = -0.95
local WALL_ROLL = 7.0
local WALL_AIM = 1.3
local AIM_FAR = 45 -- где ствол сходится с прицелом, м
local BLOOD = C(0.75, 0.03, 0.03)
local SHIELD_SPARK = C(0.25, 0.7, 1.0)
local RANGE = 200.0
local FOV_NORMAL = 75.0
local FOV_AIM = 50.0
local FOV_SPRINT = 84.0
local FOV_STIM = 100.0 -- под стимулятором картинка растягивается
local FOV_SLIDE = 92.0
local SLIDE_AIM_TIME = 0.09
local studio = game:GetService("RunService"):IsStudio()
local SLIDE_ROLL = 3.0
local LEAN_ROLL = 6.0

local PATTERN_RESET = 0.25

local GUN_POS = Guns.REST.rifle
local THIRD_AIM_DISTANCE = .66
local THIRD_AIM_SIDE = .86
local THIRD_AIM_HEIGHT = -.105 -- смещение от точки обзора к линии глаз
local THIRD_AIM_WIDER = 4.0 -- и на сколько градусов приближает слабее, чем от первого

-- Шаги перезарядки у каждой пушки: доля времени и что происходит
local RELOADS = {
	rifle = {
		{ 0.07, "release" }, { 0.17, "out" }, { 0.28, "drop" }, { 0.40, "cloth" },
		{ 0.65, "insert" }, { 0.80, "back" }, { 0.89, "forward" },
	},
	-- пистолет-пулемёт: сначала затвор назад, в конце шлепок по нему
	smg = {
		{ 0.06, "release" }, { 0.16, "back" }, { 0.24, "out" }, { 0.30, "drop" }, { 0.42, "cloth" },
		{ 0.64, "insert" }, { 0.81, "slap" },
	},
	hunter = { { .11,"release" }, { .43,"cover_open" }, { .51,"ejectDrum" }, { .68,"d_in" }, { .86,"cover_close" } },
	fiveseven = {
		{ 0.08, "release" }, { 0.16, "d_out" }, { 0.19, "drop" }, { 0.40, "cloth" },
		{ 0.62, "d_in" }, { 0.84, "d_slide" },
	},
	lmg = {
		{ 0.06, "cover_open" }, { 0.20, "box_out" }, { 0.25, "drop" }, { 0.44, "cloth" }, { 0.56, "box_in" },
		{ 0.68, "belt" }, { 0.80, "cover_close" }, { 0.89, "back" }, { 0.93, "forward" },
	},
	-- Kar98k: затвор, обойма сверху, три нажима, затвор
	sniper = {
		{ 0.05, "bolt_up" }, { 0.11, "bolt_back" }, { 0.30, "clip_in" }, { 0.45, "push" }, { 0.55, "push" },
		{ 0.65, "push" }, { 0.75, "clip_out" }, { 0.84, "bolt_fwd" }, { 0.92, "bolt_down" },
	},
	uzis = { { 0.08, "release" }, { 0.12, "d_out" }, { 0.30, "drop" }, { 0.36, "cloth" }, { 0.48, "d_in" }, { 0.86, "d_slide" } },
	doublebarrel = { { 0.06, "cover_open" }, { 0.16, "drop" }, { 0.40, "cloth" }, { 0.76, "shell" }, { 0.85, "cover_close" } },
	minigun = {
		{ 0.08, "release" }, { 0.18, "box_out" }, { 0.26, "drop" }, { 0.46, "cloth" }, { 0.66, "box_in" },
		{ 0.77, "belt" }, { 0.88, "cover_close" },
	},
	rpg = { { 0.14, "release" }, { 0.36, "cloth" }, { 0.76, "insert" }, { 0.90, "forward" } },
	launcher = {
		{ 0.08, "release" }, { 0.16, "cover_open" }, { 0.30, "shell" }, { 0.46, "shell" }, { 0.62, "shell" },
		{ 0.82, "cover_close" }, { 0.92, "forward" },
	},
	crossbow = { { 0.20, "release" }, { 0.40, "back" }, { 0.58, "cloth" }, { 0.80, "insert" } },
	bow = { { 0.4, "cloth" } },
	katana = {},
}
RELOADS.vector = RELOADS.smg
RELOADS.revolver = RELOADS.fiveseven
RELOADS.duals = { { .13,"cloth" }, { .24,"release" }, { .55,"cloth" }, { .74,"cover_close" } }
RELOADS.mp5, RELOADS.mp7 = RELOADS.smg, RELOADS.smg

-- толчок камеры на каждый шаг перезарядки
local STEP_KICK = {
	release = V(0, 0, 0.8), out = V(-1.4, 0.5, 0.6), insert = V(2.2, -0.4, -1.8), back = V(-0.6, -1.0, 1.2),
	forward = V(1.6, 0.8, -1.6), slap = V(1.8, 1.2, -2.4), d_out = V(-1.0, 0.3, -1.4), d_in = V(3.0, -0.2, -2.0),
	d_slide = V(1.4, 0.8, 2.0), cover_open = V(-1.2, 1.0, 1.0), box_out = V(-2.0, 0.6, 1.2), box_in = V(3.0, -0.6, -1.6),
	belt = V(0.5, 0.4, -0.5), cover_close = V(2.8, 0.2, -1.2), bolt_up = V(-0.4, -0.7, -1.0), bolt_back = V(-0.9, -0.7, 1.3),
	bolt_fwd = V(1.2, 0.6, -1.1), bolt_down = V(0.6, 0.9, 0.7), clip_in = V(1.0, 0, 0.6), push = V(1.1, 0.2, -0.6),
	clip_out = V(-0.5, -0.5, 0.5), shell = V(0.7, 0.2, -0.6),
}

-- Как оружие сидит в руках: где, насколько его отбрасывает (back), задирает (up), треплет (jitter),
-- как быстро встаёт на место (settle) и как наклоняется на перезарядке (tilt)
local FEEL = {
	rifle = { rest = Guns.REST.rifle, back = 0.14, up = 0.22, jitter = 1.0, settle = 20, tilt = V(0.3, 0.3, 0.5) },
	shotgun = { rest = Guns.REST.shotgun, back = 0.14, up = 0.22, jitter = 1.0, settle = 20, tilt = V(0.3, 0.3, 0.5) },
	smg = { rest = Guns.REST.smg, back = 0.08, up = 0.1, jitter = 1.9, settle = 24, tilt = V(0.3, 0.45, 0.75) },
	revolver = { rest = Guns.REST.revolver, back = 0.16, up = 0.78, jitter = 0.7, settle = 8, tilt = V(0.36, 0.15, -0.48) },
	hunter = { rest = Guns.REST.hunter, back = 0.16, up = 0.78, jitter = 0.7, settle = 8, tilt = V(0.55, 0.15, -0.75) },
	lmg = { rest = Guns.REST.lmg, back = 0.13, up = 0.13, jitter = 2.4, settle = 16, tilt = V(0.12, 0.2, 0.3) },
	sniper = { rest = Guns.REST.sniper, back = 0.14, up = 0.24, jitter = 0.4, settle = 7, tilt = V(0.22, 0.22, -0.5) },
}
do
	-- новые стволы: назад, вверх, дрожь, возврат и наклон на перезарядке
	local plain = V(0.28, 0.24, 0.4)
	for id, f in {
		awp = {.18,.29,.45,7,plain}, badger = {.14,.32,1.3,17,plain}, val = {.06,.12,1,24,plain},
		mp7 = {.065,.11,.95,24,plain}, mp5 = {.072,.12,.8,23,plain}, fal = {.16,.27,.87,13,plain},
		fiveseven = {.09,.42,.55,16,V(.36,.15,-.48)},
		ak = { 0.15, 0.3, 1.5, 17, plain }, burst = { 0.11, 0.17, 0.8, 22, plain }, vector = { 0.05, 0.07, 1.8, 28, V(0.3, 0.45, 0.75) },
		duals = { 0.0, 0.0, 0.6, 14, Vector3.zero }, uzis = { 0.0, 0.0, 1.2, 24, Vector3.zero },
		doublebarrel = { 0.22, 0.42, 1.0, 11, V(0.25, 0.1, 0.25) }, autoshotgun = { 0.14, 0.2, 1.4, 16, plain },
		minigun = { 0.035, 0.02, 2.6, 30, V(0.1, 0.15, 0.2) }, rpg = { 0.03, 0.02, 0.5, 8, V(0.08, 0.14, 0.05) },
		launcher = { 0.18, 0.3, 0.8, 11, V(0.2, 0.25, 0.3) }, flamethrower = { 0.01, 0.01, 2.0, 24, plain },
		railgun = { 0.22, 0.26, 0.6, 9, plain }, bow = { 0.03, 0.05, 0.3, 12, Vector3.zero },
		crossbow = { 0.11, 0.18, 0.5, 13, V(0.35, 0.2, 0.3) }, katana = { 0.0, 0.0, 0.0, 12, Vector3.zero },
	} do
		FEEL[id] = { rest = Guns.REST[id], back = f[1], up = f[2], jitter = f[3], settle = f[4], tilt = f[5] }
	end
end
local BRASS = C(0.85, 0.66, 0.26)

local RIFLE_MAG_COLOR = C(0.12, 0.12, 0.14)

-- Затвор Kar98k после выстрела, по секундам: звук, рывок камеры и рывок самой винтовки
-- (сдвиг по Z, клевок, крен). Удары приходятся на упор затвора, а не на начало движения
local KAR_BOLT = {
	{ 0.27, sound = "bolt_up", camera = V(-0.5, -0.8, -1.2), jolt = V(0, 0.02, -0.12) },
	{ 0.36, sound = "bolt_back" },
	{ 0.47, camera = V(-1.6, -1.0, 2.2), jolt = V(0.055, 0.1, -0.06), eject = true },
	{ 0.55, sound = "bolt_fwd" },
	{ 0.65, camera = V(1.8, 0.7, -1.7), jolt = V(-0.045, -0.07, 0.04) },
	{ 0.745, sound = "bolt_down", camera = V(0.9, 1.3, 1.2), jolt = V(0.008, -0.03, 0.14) },
}

-- у тяжёлого патроны на всю жизнь: сколько в оружии и сколько ещё в запасе
local function stock(item, left: number)
	item.ammo = math.clamp(left, 0, item.mag_size)
	item.reserve = math.max(left - item.ammo, 0)
end

local Weapon = {}
Weapon.__index = Weapon
Weapon.POTION_SHIELD = POTION_SHIELD
Weapon.DASH_PAUSE = 2.4 -- отдых выпада катаной
Weapon.DRINK_TIME = DRINK_TIME
Weapon.SG_VOLUME = SG_VOLUME

local function newItem(kind, title, rarity, mag, draw_time, parts)
	return {
		kind = kind, title = title, rarity = rarity, mag_size = mag, ammo = mag, reserve = 0,
		equip_time = draw_time, cooldown = 0, parts = parts,
	}
end

-- bots: объект с методом ray(from, dir) по хитбоксам живых ботов
function Weapon.new(player, bots, skin: Color3)
	local self = setmetatable({
		player = player, bots = bots, skin = skin,
		slots = {}, slot = 1, item = nil, specs = {}, mods = {}, equip_left = 0, number_was = { false, false, false, false, false },
		left_pos = Guns.LEFT_HAND, right_pos = Guns.RIGHT_HAND, drink_left = 0, drink_gulps = 0,
		potion_timer = 0, full_hint = 0, side_now = Config.values.cam_side * Config.values.cam_shoulder,
		shoulder_was = false, reload_left = 0, shots = 0, rest = 10,
		lobby = "", lobby_blend = 0, draw_k = 0,
		recoilState = Recoil.new(), slide_kick = 0,
		fov = FOV_NORMAL, shake = 0, punch = 0, roll = 0, gun_kick = 0, sg_kick = 0, flash = 0,
		hit_time = 0, hit_kill = false, hit_head = false, hit_shield = false, walk = 0,
		aim_info = nil, aiming = false, bolt_jolt = Vector3.zero, ads = 0, ads_k = 0, fov_wide = FOV_NORMAL, trigger_was = false, click_left = 0, combo = 0, combo_left = 0, combo_target = nil,
		pitch_share = 0, reload_t = 0, reload_blend = 0, reload_event = 0, sg_total = 0, sg_count = 0, sg_loaded = 0,
		-- очередь, раскрутка, заряд, натяжение, удар катаной, парные стволы
		burst_left = 0, spin = 0, spin_angle = 0, charge = 0, draw = 0, drawing = false, swing = nil, swing_i = 0,
		side = 2, kicks = { 0, 0 }, drum = 0, drum_goal = 0, dash_left = 0, aim_was = false, trail = nil,
		projectiles = nil, on_launch = nil, on_impact = nil, on_melee = nil, stance_state = {},
		sg_empty = false, pump_time = 10, pump_event = 9, cam_kick = Vector3.zero, mag_bump = 0,
		-- камера: смещение кронштейна, длина и поворот (тряска)
		arm = V(1.2, 0, 0), arm_length = 3.1, cam_rot = CFrame.identity, cam_fov = FOV_NORMAL,
		cameraAim = 0, cameraSpeed = 0, fp = 0, third_aim = 0, third_cf = CFrame.identity, view_was = false, view_hint = 0,
	}, Weapon)

	local model = player.model
	self.items = {}
	for _, id in Arsenal.ORDER do
		local spec = Arsenal.GUNS[id]
		local parts = Guns[id](model.upper, skin)
		parts.node.weaponKind,parts.node.decorBodies=id,parts.guns
		-- в дереве модели висит только то, что в руках: остальное не стоит ни кадра, ни деталей
		parts.node:remove()
		self.items[id] = newItem(id, spec.title, spec.color, spec.mag, spec.equip, parts)
		self.specs[id] = Mods.spec(id, nil)
		self.mods[id] = {}
	end
	self.items.potion = newItem("potion", "Shield Potion", POTION_COLOR, POTION_MAX, 0.3, Guns.potion(model.upper, skin))
	for _, item in self.items do
		item.parts.node.visible = false
		item.parts.node.nohit = true
	end
	self.items.potion.parts.node:remove()
	for _, id in Arsenal.ORDER do
		self:fill(self.items[id])
	end
	self.slots = { self.items.rifle, self.items.shotgun, self.items.launcher, self.items.potion }
	self.item = self.slots[1]
	self:take_out(self.item)
	self.item.parts.node.cf = CFrame.new(GUN_POS)
	self.wall_hand = Guns.hand(model.upper, Vector3.zero, skin, "fist")
	self.wall_hand.visible = false
	self.wall_hand.nohit = true
	self.launcher = Guns.hookLauncher(model.upper)
	self.hookHand = Guns.hand(model.upper, Vector3.zero, skin, "fist")
	self.hookHand.nohit = true
	self.launcher.visible, self.hookHand.visible = false, false

	self.lamps = {
		rifle = Fx.lamp(5.0, C(1, 0.7, 0.3)),
		shotgun = Fx.lamp(9.0, C(1, 0.7, 0.3)),
		potion = Fx.lamp(1.6, C(0.3, 0.65, 1.0)),
	}
	self.lamp_energy = 0
	self:build_sounds()
	return self
end

function Weapon:gun()
	return self.item.parts.node
end

function Weapon:take_out(item)
	local node = item.parts.node
	local upper = self.player.model.upper
	if not table.find(upper.children, node) then
		upper:add(node)
	end
	node.visible = true
end

function Weapon:put_away(item)
	local node = item.parts.node
	node.visible = false
	if table.find(self.player.model.upper.children, node) then
		node:remove()
	end
end

-- всё, что копится и летит у оружия в руках, сбрасывается при смене и перезарядке
function Weapon:stop_actions()
	self.burst_left, self.charge, self.draw, self.drawing, self.swing, self.trail = 0, 0, 0, false, nil, nil
end

-- числа оружия вместе с обвесами (у зелья их нет)
function Weapon:spec(kind: string?)
	return self.specs[kind or self.item.kind]
end

-- Поставить обвесы: числа, модель и размер магазина
function Weapon:set_mods(id: string, equipped)
	local clean = Mods.clean(id, equipped)
	if Mods.same(clean, self.mods[id]) then
		local held = self.items[id]
		if held and held.parts.volt and held.voltShown~=Config.values.volt then
			Guns.attach(held.parts,id,clean)
			held.voltShown=Config.values.volt
			return true
		end
		return false
	end
	self.mods[id] = clean
	local spec = Mods.spec(id, clean)
	self.specs[id] = spec
	local item = self.items[id]
	Guns.attach(item.parts, id, clean)
 item.voltShown=Config.values.volt
	item.equip_time = spec.equip
	item.title = spec.title
	local size = spec.mag + self.player.perks:mag_extra(spec.mag_bonus)
	-- смена обвеса посреди жизни не добавляет тяжёлых патронов
	local left = if spec.total then math.min(item.ammo + item.reserve, spec.total) else size
	item.mag_size = if spec.total then math.min(size, spec.total) else size
	stock(item, left)
	return true
end

-- полный боезапас
function Weapon:fill(item)
	local spec = self.specs[item.kind]
	if spec and spec.total then
		item.mag_size = math.min(spec.mag, spec.total)
		stock(item, spec.total)
	else
		item.ammo, item.reserve = item.mag_size, 0
	end
end

-- щит выдвинут (миниган и Riot): целимся из него, и он цел
function Weapon:guarding(): boolean
	local item = self.item
	local spec = item and self.specs[item.kind]
	return spec ~= nil and spec.shield == true and self.ads_k > 0.5 and self.player.guard > 0 and not self.player.dead
end

function Weapon:guard_broke()
	self.break_audio.pitch_scale = 0.8
	self.break_audio:play()
end

-- по цели сейчас бьют в защиту, а не в тело (цвет вспышки)
function Weapon:plated(target): boolean
	return target.shield > 0 or (target.guards ~= nil and target:guards(self.player.body.pos))
end

function Weapon:drinking(): boolean
	return self.drink_left > 0
end

function Weapon:build_sounds()
	local function audio(stream, volume, bus)
		return Audio.player(stream, volume, bus or "Weapon", 8)
	end
	-- у каждой пушки свой выстрел, по три варианта, чтобы очередь не звучала как пулемётная запись
	self.voice_streams = {}
	for id in Arsenal.VOICES do
			local list = {}
			for i = 1, if id == "rifle" then 1 else 3 do
				list[i] = Arsenal.shot_sound(Sounds, id)
			end
			self.voice_streams[id] = list
	end
	self.shot_audio = audio(self.voice_streams.rifle[1], -8.0)
	self.quiet_audio = audio(self.voice_streams.rifle[1], -13.0)
	self.quiet_audio.muffle = true
	self.boom_sounds, self.head_sounds, self.kill_sounds = {}, {}, {}
	for i = 1, 3 do
		self.boom_sounds[i] = Sounds.shotgun()
		self.head_sounds[i] = Sounds.meat(0.24, 0.6)
		task.wait()
	end
	for i = 1, 2 do
		self.kill_sounds[i] = Sounds.meat(0.85, 1.0)
		task.wait()
	end
	self.boom_audio = audio(self.boom_sounds[1], SG_VOLUME)
	self.big_audio = audio(self.boom_sounds[1], SG_VOLUME)
	self.shield_audio = audio(Sounds.shield_hit(), -4.0, "Hits")
	self.break_audio = audio(Sounds.shield_break(), -2.0, "Hits")
	self.hit_audio = audio(Sounds.hit(), -5.0, "Hits")
	self.hurt_shield_audio = audio(self.shield_audio.stream, -4.0, "Hits")
	self.hurt_hp_audio = audio(self.hit_audio.stream, -5.0, "Hits")
	self.head_audio = audio(self.head_sounds[1], -4.0, "Hits")
	self.kill_audio = audio(self.kill_sounds[1], -1.0, "Hits")
	task.wait()
	self.reload_sounds = {
		release = Sounds.clicks(0.09, { { 0.0, 0.7, 2300, 160 } }, 0.0),
		out = Sounds.clicks(0.2, { { 0.0, 0.5, 600, 60 }, { 0.11, 0.6, 1500, 120 } }, 0.35),
		cloth = Sounds.clicks(0.24, {}, 0.45),
		insert = Sounds.clicks(0.22, { { 0.0, 0.6, 900, 90 }, { 0.04, 1.2, 170, 35 }, { 0.045, 0.8, 1900, 110 } }, 0.0),
		back = Sounds.clicks(0.14, { { 0.0, 0.7, 1400, 70 }, { 0.05, 0.6, 2600, 90 } }, 0.25),
		forward = Sounds.clicks(0.2, { { 0.0, 1.1, 1100, 50 }, { 0.012, 0.9, 3100, 90 } }, 0.0),
		equip = Sounds.clicks(0.25, { { 0.05, 0.5, 800, 70 }, { 0.16, 0.6, 1900, 100 } }, 0.4),
		pump_back = Sounds.clicks(0.18, { { 0.0, 1.0, 850, 55 }, { 0.07, 0.8, 1700, 75 } }, 0.55),
		pump_forward = Sounds.clicks(0.2, { { 0.0, 1.3, 650, 40 }, { 0.012, 1.0, 2300, 90 } }, 0.25),
		shell = Sounds.clicks(0.15, { { 0.0, 0.9, 420, 60 }, { 0.06, 0.8, 2000, 130 } }, 0.15),
		-- пистолет-пулемёт
		slap = Sounds.foley(0.2, { { 0.0, 1.0, 1700, 90 }, { 0.015, 0.8, 4000, 140 }, { 0.05, 0.4, 900, 60 } }, 0.1),
		-- Five-seveN
		d_out = Sounds.foley(0.2, { { 0.0, 0.8, 1200, 80 }, { 0.035, 0.45, 600, 60 } }, 0.2),
		d_in = Sounds.foley(0.22, { { 0.0, 0.8, 700, 70 }, { 0.035, 1.2, 240, 40 }, { 0.04, 0.6, 2100, 120 } }, 0.0),
		d_slide = Sounds.foley(0.24, { { 0.0, 1.1, 1500, 60 }, { 0.022, 0.9, 3400, 100 }, { 0.065, 0.5, 900, 50 } }, 0.0),
		-- пулемёт
		cover_open = Sounds.foley(0.3, { { 0.0, 0.9, 700, 40 }, { 0.08, 0.5, 2200, 90 } }, 0.25),
		box_out = Sounds.foley(0.35, { { 0.0, 0.8, 300, 25 }, { 0.1, 0.6, 900, 60 } }, 0.4),
		box_in = Sounds.foley(0.35, { { 0.0, 1.0, 220, 22 }, { 0.09, 0.8, 800, 60 } }, 0.2),
		belt = Sounds.foley(0.4, { { 0.0, 0.4, 3100, 150 }, { 0.06, 0.4, 2700, 150 }, { 0.12, 0.45, 3300, 150 }, { 0.19, 0.4, 2900, 150 } }, 0.3),
		cover_close = Sounds.foley(0.25, { { 0.0, 1.2, 480, 35 }, { 0.012, 0.8, 1900, 80 } }, 0.1),
		-- Kar98k: затвор звучит по фазам
		-- два щелчка курка: полувзвод и боевой
		cock = Sounds.clicks(0.22, { { 0.0, 0.9, 1500, 80 }, { 0.085, 1.2, 2300, 95 }, { 0.09, 0.6, 520, 50 } }, 0.0),
		bolt_up = Sounds.bolt(1),
		bolt_back = Sounds.bolt(2),
		bolt_fwd = Sounds.bolt(3),
		bolt_down = Sounds.bolt(4),
		clip_in = Sounds.foley(0.35, { { 0.0, 0.6, 2600, 100 }, { 0.12, 0.7, 1800, 90 }, { 0.2, 0.9, 600, 50 } }, 0.3),
		push = Sounds.foley(0.12, { { 0.0, 0.9, 520, 55 }, { 0.03, 0.5, 2400, 140 } }, 0.15),
		clip_out = Sounds.foley(0.18, { { 0.0, 0.6, 3600, 110 }, { 0.06, 0.3, 4100, 140 } }, 0.0),
	}
	self.gulp_sound = Sounds.gulp()
	self.shield_up_sound = Sounds.shield_up()
	self.drink_audio = audio(self.gulp_sound, -8.0, "Hits")
	self.reload_audio = audio(self.reload_sounds.release, -6.0)
	self.floor_audio = audio(Sounds.clicks(0.3, { { 0.0, 0.8, 1250, 45 }, { 0.09, 0.45, 1500, 55 }, { 0.15, 0.25, 1700, 70 } }, 0.0), -12.0)
	self.shell_audio = audio(Sounds.clicks(0.3, { { 0.0, 0.6, 2600, 60 }, { 0.08, 0.35, 2900, 70 }, { 0.14, 0.2, 3100, 80 } }, 0.0), -13.0)
	self.brass_audio = audio(Sounds.brass(), -11.0)
	self.charge_audio = audio(Sounds.charge(), -10.0)
	self.creak_audio = audio(Sounds.creak(), -13.0)
	self.whirr_audio = audio(Sounds.whirr(), -18.0)
	self.dash_audio = audio(Sounds.whoosh(), -5.0, "Moves")
	self.blade_audio = audio(Sounds.blade_hit(), -6.0, "Hits")
end

local function play(audio_player, stream)
	audio_player.stream = stream
	audio_player.pitch_scale = randf_range(0.95, 1.05)
	audio_player:play()
end

-- Куда смотрит камера без тряски
function Weapon:pivot(at: Vector3?): CFrame
	local player = self.player
	return CFrame.new(at or player.body.pos) * CFrame.new(0, player.pivot_y, 0) * euler(player.pitch, player.yaw, 0)
end

-- Ровно центр экрана: пуля летит туда, где стоит прицел
function Weapon:aim_forward(): Vector3
	return self:camera_cframe().LookVector
end

function Weapon:camera_cframe(pivot_cf: CFrame?): CFrame
	if not pivot_cf and self.firingView then return self.firingView end
	local base = pivot_cf or self:pivot()
	local third = base * CFrame.new(self.arm.X, self.arm.Y, self.arm.Z) * CFrame.new(0, 0, self.arm_length) * self.cam_rot
	if self.fp <= 0 then
		return third
	end
	-- прицеливание от первого лица: камера съезжает из-за плеча в глаза
	return third:Lerp(base * CFrame.new(self.player.lean_x, 0, 0) * self.cam_rot, self.fp)
end

-- Прицеливание от первого лица: перед самой отрисовкой ствол ставится у глаза, линией прицела
-- Align the optic in camera space after all body and camera animation.
function Weapon:view_model(view: CFrame, root: CFrame, alpha: number?)
	local player = self.player
	local model = player.model
	local item = self.item
	local spec = self.specs[item.kind]
	local playing = self.lobby == "" and not player.dead
	local t = alpha or 1
	local k = if playing and spec then lerp(self.prevFP or self.fp,self.fp,t) else 0
	-- Fade the local helmet and vest only when they cross the sightline.
	local fade = smoothstep(.26,.65,k)
	local crossing = max(smoothstep(0,.2,abs(player.lean or 0)),smoothstep(0,.25,k))
	if playing and crossing>0 and k<.65 then
		local head = model.head:world(root):PointToWorldSpace(V(0,.15,0))
		local eye = view:PointToObjectSpace(head)
		if eye.Z<.2 then
			fade = max(fade,crossing*(1-smoothstep(.22,.41,math.sqrt(eye.X*eye.X+eye.Y*eye.Y))))
		end
	end
	-- The 5x lens replaces the physical tube only for the local shooter.
	local lens=if item.kind=="awp" and (self.reload_left or 0)<=0 and not self.launcher.visible then smoothstep(.58,.85,k) else 0
	self.scopeBlend=lens
	if item.kind=="awp" then item.parts.node.viewFade=if lens>0 then lens else nil end
	if lens>0 or self.lensArms then
		for _,chain in model.arms do
			for _,joint in chain do joint.viewFade=if lens>0 then lens else nil end
		end
		self.lensArms=lens>0
	end
	model:first_person(k>=.65, item.kind == "bow" and not self.launcher.visible,fade)
	if self.lobby ~= "" then
		self.placed = false
		item.parts.node.visible = false
		self.wall_hand.visible, self.launcher.visible, self.hookHand.visible = false, false, false
		if model.dartGun then model.dartGun.visible = false end
		model:hands_on_hips()
		return
	end
	if model.lobbyHands and model.lobbyHands.visible then
		model.lobbyHands.visible = false
		item.parts.node.visible = not self.launcher.visible and not player.dead
	end
	if self.launcher.visible then
		self.placed = false
		if k > 0 then
			local first = model.upper:world(root):ToObjectSpace(view * CFrame.new(.22,-.32,-.49))
			self:pose_hook(CFrame.new(.19,.36,-.38):Lerp(first,k))
		end
		return
	end
	local node = item.parts.node
	if k <= 0 then
		if self.placed then
			self.placed = false
			if item == self.placed_item and not player.dead then
				node.cf = self.third_cf
				self:pose_arms()
			end
		end
		return
	end
	local line = Guns.SIGHTS[item.kind] or Guns.SIGHTS.rifle
	local optic = spec.sight ~= nil or spec.zoom ~= nil
	local point = if optic then item.parts.optic or item.parts.scopeAxis or line.optic else item.parts.iron or line.iron
	local distance = line.near + .035
	if spec.zoom then
		distance = .27 + .048 * max(0,spec.zoom-2)
	elseif optic then
		distance = if spec.sight=="scope" then .27 else .23
	end
	-- чуть дальше от глаза: прицел не должен нависать над экраном
	distance *= 1.04
	-- отдача бьёт назад и чуть задирает ствол вокруг линии прицела: точка прицела остаётся в центре
	local feel = FEEL[item.kind] or FEEL.rifle
	local kick = lerp(self.prevSightKick or 0,self.sightKick or 0,t)
	local drop = if optic then 0 else .024 + .032*distance
	local held = CFrame.new(0,-drop,-distance + min(.019,feel.back*.12)*kick)
		* CFrame.Angles(min(.008,feel.up*.018)*kick,0,0) * CFrame.new(-point)
	-- на перезарядке и при доставании ствол опускается вбок: видно, что с ним делают
	local away = max(self.reload_blend, if self.equip_left > 0 then self.equip_left / item.equip_time else 0)
	if away > 0 then
		held = held:Lerp(CFrame.new(0.1, -0.2, -0.45) * euler(0.3, 0.35, -0.35), min(away, 1))
	end
	if self.reload_left>0 then
  local a,b=Guns.flourish(item.kind,self.reload_t)
  held=held*euler(a.X*.52,a.Y*.52,a.Z*.52)+b*.42
 end
 local _,aside = self:cock_spin()
	-- на прокрутке ствол уходит вниз и вправо, чтобы не закрывать прицел
 if aside>0 then held=CFrame.new(.13*aside,-.17*aside,-.07*aside)*held end
 -- Let the camera approach the shoulder before bringing the optic to the eye.
	local raise = smoothstep(.26,.98,k)
	node.cf = self.third_cf:Lerp(model.upper:world(root):ToObjectSpace(view * held),raise)
	self.placed, self.placed_item = true, item
	self:pose_arms()
	if item.kind=="hunter" and self.twirl and self.twirl~=0 then
		item.parts.left_hand.cf = CFrame.new(self.left_pos)
		Guns.twirl(item.parts,self.twirl)
	end
end

-- Камера «как в игре» по текущим настройкам, без качания: для примерки в меню
function Weapon:rig_cframe(): CFrame
	local values = Config.values
	local base = self:pivot()
	local offset = self:clear_side(values.cam_side * values.cam_shoulder * (self.frameScale or 1), base)
	local origin = base * CFrame.new(offset, values.cam_height, 0)
	local length = values.cam_distance
	local hit = self.player.world:raycast(origin.Position, origin.Position - base.LookVector * length)
	if hit then
		length = max(hit.distance - 0.2, 0.3)
	end
	return origin * CFrame.new(0, 0, length)
end

-- Новый матч: всё как при входе в игру
function Weapon:reset()
	self:stop_actions()
	self.player.model.lobbyRest = 0
	self.spin, self.dash_left = 0, 0
	self.drum, self.drum_goal = 0, 0
	self:refill()
	self:equip(1)
	self.shake, self.punch, self.roll, self.gun_kick, self.sg_kick, self.flash = 0, 0, 0, 0, 0, 0
	self.cam_kick = Vector3.zero
	self.cam_rot = CFrame.identity
	self.cameraAim,self.cameraSpeed,self.fp,self.third_aim = 0,0,0,0
	self.prevFP,self.sightKick,self.prevSightKick = 0,0,0
	self.prevZoom,self.focusFov,self.prevFocusFov = 0,nil,nil
	self.lastRight,self.lastLook,self.lastOrigin,self.lastPivot = nil,nil,nil,nil
	self.prevCameraOffset,self.lastCameraOffset,self.cameraPos = nil,nil,nil
	self.sideLimit,self.rearLimit,self.viewMode,self.aimFov = nil,nil,nil,nil
	self.bobX,self.bobY,self.punchFov = 0,0,0
	self.sideSpeed,self.wideSpeed,self.modeSpeed,self.aimFovSpeed = 0,0,0,0
	self.crack = 0
	self.shots, self.hit_time, self.combo, self.combo_left = 0, 0, 0, 0
	self.pump_time, self.pump_event = 10, 9
	self.equip_left = 0
	self.aim_info = nil
end

-- Что лежит в первых трёх ячейках. Зелье всегда в четвёртой
function Weapon:set_loadout(loadout, mods)
	local picked = Arsenal.loadout(loadout)
	self:stop_reload()
	self:stop_drink()
	self:stop_actions()
	self.spin = 0
	self:put_away(self.item)
	if mods then
		local changed = false
		for _, id in Arsenal.ORDER do
			changed = self:set_mods(id, mods[id]) or changed
		end
		if changed then
			Skins.apply(self.player.model, self)
		end
	end
	self.slots[1], self.slots[2], self.slots[3] = self.items[picked[1]], self.items[picked[2]], self.items[picked[3]]
	self.slot = 1
	self.item = self.slots[1]
	self.item.cooldown = max(self.item.cooldown, 0)
	self:take_out(self.item)
	self:gun().cf = CFrame.new(GUN_POS)
	self.equip_left, self.pump_time, self.pump_event = 0, 10, 9
end

-- Примерка в меню: взять в руки любое оружие. nil возвращает своё
function Weapon:preview(id: string?)
	local want = if id then self.items[id] else self.slots[self.slot]
	if want == self.item then
		return
	end
	self:stop_reload()
	self:stop_actions()
	self.spin = 0
	self:put_away(self.item)
	self.item = want
	self:take_out(want)
	self.equip_left, self.pump_time, self.pump_event = 0, 10, 9
end

-- Достать оружие из ячейки. Обрывает перезарядку и передёргивание
function Weapon:equip(index: number)
	if self.slots[index] then self.player.utility:deselect() end
	if not self.slots[index] or (index == self.slot and self.item == self.slots[index]) then
		return
	end
	self:stop_reload()
	self:stop_drink()
	self:stop_actions()
	self.spin = 0
	self:put_away(self.item)
	self.slot = index
	self.item = self.slots[index]
	self:take_out(self.item)
	-- пока ствол лежал, темп ушёл в минус: без этого он выплюнул бы несколько выстрелов разом
	self.item.cooldown = max(self.item.cooldown, 0)
	self.equip_left = self.item.equip_time
	self.pump_time = 10
	self.pump_event = 9
	self.shots = 0
	self.rest = 10
	self.recoilState = Recoil.new()
	self.ads, self.ads_k = 0, 0
	-- Let the view finish zooming out after a weapon swap.
	play(self.reload_audio, self.reload_sounds.equip)
end

function Weapon:scroll(step: number)
	if self.player.dead or step == 0 then
		return
	end
	for i = 1, 3 do
		local nxt = (self.slot - 1 + step * i) % 4 + 1
		if self.slots[nxt] then
			self:equip(nxt)
			return
		end
	end
end

-- Read the current trigger after reload processing, including auto-reload
-- and interrupted shell loading. Releasing aim mid-reload cancels re-entry.
function Weapon:update_aim(delta: number, held: boolean)
	local kind = self.item.kind
	local canAim = kind ~= "potion" and kind ~= "katana"
	local loading = self.reload_left > 0
	self.aiming = held and canAim and not loading
	local spec = self.specs[kind]
	local duration = (spec and spec.ads) or .2
	if loading then
		duration = .11
	elseif self.player.sliding and canAim then
		duration = SLIDE_AIM_TIME
	elseif not self.aiming then
		duration *= .6
	end
	if self.aiming and Gadgets.perk(Config)=="quickdraw" then duration *= .8 end
	self.ads = move_toward(self.ads, if self.aiming then 1 else 0, delta/duration)
	self.ads_k = smoothstep(0,1,self.ads)
end

function Weapon:step(delta: number)
	local player = self.player
	local model = player.model
	local active = Input.captured() and not player.dead
	-- Удержание Shift не блокирует повторные нажатия ПКМ в подкате.
	local sprinting = player.sprinting and not player.sliding
	-- на крюке и под стимулятором не постреляешь
	local hooked = player.utility:busy() or player.utility.waitRelease==true
	local firing = active and not sprinting and not hooked and Input.fire()
	-- у катаны кнопка прицела это выпад, а не прицел
	local aimDown = Input.aim() and not player.utility:trackingOrb()
	local aim_key = active and not sprinting and not hooked and aimDown

	for i = 1, 5 do
		local down = Input.number(i)
		if down and not self.number_was[i] then
			self:equip(i)
		end
		self.number_was[i] = down
	end

	self.shake *= math.exp(-12 * delta)
	self.punch *= math.exp(-18 * delta)
	self.roll *= math.exp(-10 * delta)
	self.gun_kick *= math.exp(-(FEEL[self.item.kind] or FEEL.rifle).settle * delta)
	self.slide_kick *= math.exp(-26 * delta)
	self.sg_kick *= math.exp(-8 * delta)
	self.flash *= math.exp(-22 * delta)
	self.cam_kick *= math.exp(-9 * delta)
	self.mag_bump *= math.exp(-14 * delta)
	self.hit_time -= delta
	self.crack = max(0, (self.crack or 0) - delta)
	self.combo_left -= delta
	self.equip_left = max(self.equip_left - delta, 0)

	local haste = player.perks:more("firerate", Perks.STEP.firerate) * (if (player.utility.buffUntil or 0)>os.clock() then 1.15 else 1)
	for _, it in self.items do
		it.cooldown -= delta * haste
	end
	self.rest += delta
	if self.rest > PATTERN_RESET then
		self.shots = 0
	end

	local view_key = Input.held("aim_view")
	if view_key and not self.view_was then
		Config.values.aim_view = if Config.values.aim_view == 1 then 2 else 1
		Config.settingsChanged=true
		self.view_hint = 1.6
	end
	self.view_was = view_key
	self.view_hint = max(self.view_hint - delta, 0)

	local swap = Input.held("shoulder")
	if swap and not self.shoulder_was then
		Config.values.cam_shoulder = -Config.values.cam_shoulder
		Config.settingsChanged=true
	end
	self.shoulder_was = swap

	self:update_pump(delta)
	self:update_reload(delta, firing)
	self:update_aim(delta, aim_key)
	self:update_drink(delta, active and not hooked and Input.fire())

	local item = self.item
	local spec = self.specs[item.kind]
	if firing and not self.trigger_was then
		self.click_left = CLICK_BUFFER
	end
	self.trigger_was = firing
	self.click_left = if firing or self.click_left > 0 then max(self.click_left - delta, 0) else 0
	self.firingView = if active then self:shotView() else nil
	self:update_trigger(delta, item, spec, firing, not sprinting and not hooked)
	self:update_extras(delta, item, aim_key)
	self.firingView = nil

	self.recoilState:step(player,delta)

	self.reload_blend = 0
	if self.reload_left > 0 then
		local total = if self.item.kind == "shotgun" then self.sg_total else self:spec().reload
		local passed = total - self.reload_left
		self.reload_blend = smoothstep(0, min(.27,total*.21), passed) * smoothstep(0, min(.28,total*.22), self.reload_left)
	end
	-- с парными и луком на перезарядке не отворачиваемся: руки работают перед собой и за плечом
	local square = Guns.AKIMBO[self.item.kind] or self.item.kind == "bow"
	model.torso_turn = if square then 0 else RELOAD_TURN * self.reload_blend
	local chest, poles = Stance.body(self.item.kind, self:stance())
	if self.lobby_blend > 0.5 then
		chest, poles = nil, nil
	end
	model.chest_goal, model.poles = chest or Stickman.CHEST_TURN, poles
	local wall = player.wall
	model.aim_turn = clamp(Mathx.angle_difference(player.model_yaw, player.yaw), -WALL_AIM, WALL_AIM) * wall.blend
	-- смотришь вверх или вниз: персонаж наклоняется туда же
	local share = if self.lobby ~= "" or player.dead then 0
		elseif player.sprinting then 0.25
		elseif player.sliding then 0.4
		elseif wall.riding then 0.5
		else 1
	self.pitch_share = move_toward(self.pitch_share, share, delta * 5)
	model.aim_pitch = player.pitch * self.pitch_share

	self:shake_camera(delta)
	if studio then
		if player.sliding and (not self.wasSliding or self.slideAimDown ~= aimDown or self.slideZoomed ~= (self.ads_k >= 1)) then
			print("[SlideAim]", self.item.kind, "t", math.round(player.slide_time * 1000), "input", aimDown,
				"active", active, "busy", hooked, "aim", self.aiming, "FOV", math.round(self.cam_fov))
		elseif self.wasSliding and not player.sliding then
			print("[SlideAim] end", math.round(player.slide_time * 1000), "ms", "input", aimDown)
		elseif not player.sliding and aimDown and not self.slideAimDown then
			print("[SlideAim] outside", "sprinting", sprinting, "aim", self.aiming)
		end
		self.wasSliding = player.sliding
		self.slideAimDown = aimDown
		self.slideZoomed = self.ads_k >= 1
	end
	self.full_hint -= delta
	self.lobby_blend = move_toward(self.lobby_blend, if self.lobby ~= "" then 1 else 0, delta * 3)
	model.lobbyRest = if self.lobby ~= "" then 1 else 0
	local engaged = self.lobby == "" and (self.reload_left > 0 or firing or self.aiming or player.lean ~= 0 or player.sliding or player.crouching or wall.riding or self.rest < 1.2)
	self.engaged = engaged
	player.model.compact = self.lobby == ""
	-- пистолет: руки выпрямляются мгновенно, опускаются не спеша
	local drawn = if engaged then 1 else 0
	self.draw_k = lerp(self.draw_k, drawn, 1 - math.exp(-(if engaged then 26 else 7) * delta))
	local utility = player.utility
	if self.lobby ~= "" then
		self.aim_info = nil
		return
	end
	local grapple = not player.dead and (utility:holding() or (utility:targeting() and not utility:throwReady()))
	if self.launcher.visible and not grapple then self.wall_hand.visible = false end
	self.launcher.visible, self.hookHand.visible = grapple, grapple
	if not player.dead then
		self:pose_gun(engaged,delta,firing)
		self:gun().visible = not grapple
		if grapple then self:pose_hook(CFrame.new(.19,.36,-.38)) end
	end
	self.aim_info = if player.dead then nil else self:trace(self:aim_forward())
end

-- Перезарядка
function Weapon:update_reload(delta: number, firing: boolean)
	if self.item.kind == "katana" then
		return
	end
	local player = self.player
	local item = self.item
	if item.kind == "potion" or player.dead or player.utility.inject then
		return
	end
	local held=Input.held("reload")
	local u=player.utility
	if self.reload_left>0 and held and not self.reloadHeld and not self.timingTried and Gadgets.perk(Config)=="perfect" and (u.perfectReady or 0)<=os.clock() and not self.specs[item.kind].total then
		self.timingTried=true
		local t=1-self.reload_left/(if item.kind=="shotgun" then self.sg_total else self.specs[item.kind].reload)
		if math.abs(t-.62)<=Gadgets.window(item.mag_size) and u.request then u.request("perfect",item.kind) end
	end
	self.reloadHeld=held
	if item.kind == "shotgun" and self.reload_left > 0 and firing and item.ammo > 0 and item.cooldown <= 0 then
		self:stop_reload()
	end
	if self.reload_left > 0 then
		self.reload_left -= delta * player.perks:more("reload", Perks.STEP.reload) * (if Gadgets.perk(Config)=="handling" then 1.06 else 1)
		if self.reload_left<=0 and u.request then u.request("finish",item.kind) end
		if item.kind == "shotgun" then
			self:update_shells()
		else
			self.reload_t = clamp(1 - self.reload_left / self.specs[item.kind].reload, 0, 1)
			local events = RELOADS[item.kind] or RELOADS.rifle
			while self.reload_event < #events and self.reload_t >= events[self.reload_event + 1][1] do
				self:reload_step(events[self.reload_event + 1][2])
				self.reload_event += 1
			end
			if self.reload_left <= 0 then
				if self.specs[item.kind].total and not player.rangeHud then
					stock(item, item.ammo + item.reserve)
				else
					item.ammo = item.mag_size
				end
				self.reload_t = 0
			end
		end
		return
	end
	local wants = Input.held("reload") and item.ammo < item.mag_size
	-- пустой магазин: сначала доиграть помпу или затвор
	if item.ammo == 0 and (item.kind ~= "shotgun" or self.pump_time > 0.6) and ((item.kind ~= "sniper" and item.kind ~= "awp") or self.pump_time > 0.85) then
		wants = true
	end
	-- после ракеты или болта сначала видно отдачу, потом руки берутся за новый
	local spec = self.specs[item.kind]
	-- у тяжёлого перезаряжать нечем, когда запас вышел
	if spec.total and item.reserve <= 0 and not player.rangeHud then
		wants = false
	end
	if wants and self.equip_left <= 0 and (spec.fire ~= "projectile" or self.rest > 0.25) then
		self:start_reload()
	end
end

-- Курок: обычный, очередью, с раскруткой, с зарядом или с натяжением
-- затвор передёргивается после выстрела; самозарядная конверсия обходится без этого
function Weapon:bolt_action(kind: string): boolean
	local spec = self.specs[kind]
	return (kind == "sniper" or kind == "awp") and not (spec and spec.semi)
end

function Weapon:update_trigger(delta: number, item, spec, firing: boolean, free: boolean)
	local trigger = spec and spec.trigger
	-- смена оружия стрелять не мешает: выстрел сразу вскидывает ствол (темп самой пушки остаётся)
	local ready = spec ~= nil and free and self.reload_left <= 0 and item.ammo > 0
	if trigger == "spin" then
		local winding = ready and (firing or self.aiming)
		self.spin = move_toward(self.spin, if winding then 1 else 0, delta / (if winding then spec.spin else spec.spin * 1.6))
		if not (firing and ready and self.spin >= 1) then
			item.cooldown = max(item.cooldown, 0)
			return
		end
		local shots = 0
		while item.cooldown <= 0 and item.ammo > 0 and shots < 3 do
			self:shoot()
			item.cooldown += spec.delay
			shots += 1
		end
		return
	elseif trigger == "charge" then
		if ready and firing and item.cooldown <= 0 then
			if self.charge == 0 then
				self.charge_audio:play()
			end
			self.charge = min(self.charge + delta / spec.charge, 1)
			if self.charge >= 1 then
				self.charge = 0
				self:shoot()
				item.cooldown += spec.delay
			end
		else
			if self.charge > 0 then
				self.charge_audio:stop()
			end
			self.charge = max(self.charge - delta * 4, 0)
			item.cooldown = max(item.cooldown, 0)
		end
		return
	elseif trigger == "draw" then
		if self.drawing then
			if not ready then
				self.drawing, self.draw = false, 0
			elseif firing then
				self.draw = min(self.draw + delta / spec.draw, 1)
			else
				-- отпустил: чуть тронутая тетива стрелу не бросает
				if self.draw >= 0.12 then
					self:shoot()
					item.cooldown += spec.delay
				end
				self.drawing, self.draw = false, 0
			end
		elseif ready and (firing or self.click_left > 0) and item.cooldown <= 0 then
			self.drawing, self.draw, self.click_left = true, 0, 0
			self.creak_audio:play()
		end
		item.cooldown = max(item.cooldown, 0)
		return
	elseif trigger == "burst" then
		if self.burst_left > 0 and not ready then
			self.burst_left = 0
		end
		if ready and self.burst_left == 0 and (firing or self.click_left > 0) and item.cooldown <= 0 then
			self.burst_left, self.click_left = spec.shots_per_burst, 0
		end
		if self.burst_left > 0 then
			if item.cooldown <= 0 then
				self:shoot()
				self.burst_left -= 1
				item.cooldown += if self.burst_left > 0 and item.ammo > 0 then spec.burst_gap else spec.burst_pause
			end
		else
			item.cooldown = max(item.cooldown, 0)
		end
		return
	end
	-- автоматы стреляют, пока держишь, одиночные по клику
	local wants = if spec and not spec.auto then self.click_left > 0 and free else firing
	if wants and ready then
		if item.cooldown <= 0 then
			self:shoot()
			item.cooldown += spec.delay
			self.click_left = 0
		end
	else
		item.cooldown = max(item.cooldown, 0)
	end
end

-- То, что идёт своим чередом: раскрутка стволов, удар катаной, выпад, отдача парных
function Weapon:update_extras(delta: number, item, aim_key: boolean)
	if item.kind ~= "minigun" then
		self.spin = max(self.spin - delta, 0)
	end
	self.spin_angle = (self.spin_angle + self.spin * 34 * delta) % TAU
	-- щит выезжает вместе с прицеливанием
	for kind, carried in self.items do
		local plate = carried.parts and carried.parts.guard
		if plate then
			local spec = self.specs[kind]
			local up = carried == item and spec ~= nil and spec.shield and self.player.guard > 0
			Guns.deploy(plate, if up then self.ads_k else 0)
		end
	end
	if item.kind == "minigun" and self.spin > 0.05 then
		if self.rest > 0.1 and os.clock() >= (self.whirr_next or 0) then
			self.whirr_next = os.clock() + 0.11
			self.whirr_audio.pitch_scale = 0.55 + 0.75 * self.spin
			self.whirr_audio:play()
		end
	end
	for i = 1, 2 do
		self.kicks[i] *= math.exp(-13 * delta)
	end
	self.drum += (self.drum_goal - self.drum) * min(14 * delta, 1)

	if self.swing then
		self.swing.t += delta
		if not self.swing.hit and self.swing.t >= Stance.SWING_HIT then
			self.swing.hit = true
			self:melee_hit()
		end
		if self.swing.t >= Stance.SWING_TIME then
			self.swing, self.trail = nil, nil
		end
	end
	self.dash_left = if self.player.admin.abilities then 0 else max(self.dash_left - delta, 0)
	if item.kind == "katana" and aim_key and not self.aim_was and self.dash_left <= 0 then
		self.equip_left = 0
		-- выпад туда, куда смотришь
		self.dash_left = Weapon.DASH_PAUSE
		local way = Mathx.normalized(Mathx.flat(self:aim_forward()))
		self.player:push(way * 17 + V(0, 3.2, 0))
		self.dash_audio.pitch_scale = randf_range(1.1, 1.25)
		self.dash_audio:play()
		self.cam_kick += V(-0.8, 0, 2.2)
	end
	self.aim_was = aim_key
end

function Weapon:start_reload()
	self.timingTried=false
	if self.player.utility.request then self.player.utility.request("reload",self.item.kind) end
	self.reload_event = 0
	self.reload_t = 0
	if self.item.kind == "shotgun" then
		self.sg_count = self.item.mag_size - self.item.ammo
		self.sg_loaded = 0
		self.sg_empty = self.item.ammo == 0
		self.sg_total = SG_START_TIME + self.sg_count * SG_SHELL_TIME + (if self.sg_empty then 0.5 else 0.2)
		self.reload_left = self.sg_total
	else
		self.reload_left = self:spec().reload
	end
end

function Weapon:stop_reload()
	self.reload_left = 0
	self.reload_t = 0
	self.reload_blend = 0
end

function Weapon:update_shells()
	local passed = self.sg_total - self.reload_left
	self.reload_t = clamp(passed / self.sg_total, 0, 1)
	while self.sg_loaded < self.sg_count and passed >= SG_START_TIME + (self.sg_loaded + 0.8) * SG_SHELL_TIME do
		self.sg_loaded += 1
		self.item.ammo += 1
		play(self.reload_audio, self.reload_sounds.shell)
		self.cam_kick += V(0.7, randf_range(-0.3, 0.3), -0.7)
		self.mag_bump = 0.7
	end
	if self.sg_empty then
		local last = SG_START_TIME + self.sg_count * SG_SHELL_TIME
		if self.reload_event == 0 and passed >= last + 0.08 then
			self.reload_event = 1
			play(self.reload_audio, self.reload_sounds.pump_back)
			self.cam_kick += V(-0.8, -0.8, 1.2)
		end
		if self.reload_event == 1 and passed >= last + 0.28 then
			self.reload_event = 2
			play(self.reload_audio, self.reload_sounds.pump_forward)
			self.cam_kick += V(1.4, 0.6, -1.4)
		end
	end
	if self.reload_left <= 0 then
		self.reload_t = 0
	end
end

-- Передёргивание после выстрела: назад с гильзой, потом вперёд
function Weapon:update_pump(delta: number)
	local player = self.player
	self.pump_time += delta * player.perks:more("firerate", Perks.STEP.firerate)
	self.bolt_jolt *= math.exp(-16 * delta)
	if self:bolt_action(self.item.kind) then
		if self.pump_event >= 9 then
			return
		end
		local step = KAR_BOLT[self.pump_event + 1]
		if self.pump_time < step[1] then
			return
		end
		self.pump_event += 1
		if step.sound then
			play(self.reload_audio, self.reload_sounds[step.sound])
		end
		if step.camera then
			self.cam_kick += step.camera
		end
		if step.jolt then
			self.bolt_jolt += step.jolt
		end
		if step.eject then
			self:eject(1.7, true)
		end
		if self.pump_event == #KAR_BOLT then
			self.pump_event = 9
		end
		return
	end
	-- щелчок взвода под конец прокрутки
	if self.item.kind == "hunter" then
		if self.pump_event == 0 and self.pump_time >= Stance.SPIN.click - .03 and self.item.ammo > 0 then
			self.pump_event = 1
			play(self.reload_audio, self.reload_sounds.cock)
			self.cam_kick += V(-0.4, -0.3, 0.45)
		end
		return
	end
	if self.item.kind ~= "shotgun" then
		return
	end
	if self.pump_event == 0 and self.pump_time >= 0.24 then
		self.pump_event = 1
		play(self.reload_audio, self.reload_sounds.pump_back)
		self.cam_kick += V(-0.9, -0.5, 1.4)
		local out = self:pivot().RightVector * randf_range(1.6, 2.4) + UP * 2.2 + player.body.real * 0.6
		local at = self:gun():world(player:model_world()) * CFrame.new(0.08, 0.04, 0)
		Fx.drop(V(0.05, 0.05, 0.11), at, out, C(0.8, 0.1, 0.08), false, 3.0, self.shell_audio)
	elseif self.pump_event == 1 and self.pump_time >= 0.46 then
		self.pump_event = 2
		play(self.reload_audio, self.reload_sounds.pump_forward)
		self.cam_kick += V(1.3, 0.4, -1.2)
	end
end

-- Камера в сторону не уходит сквозь стену
function Weapon:clear_side(x: number, pivot_cf: CFrame): number
	if abs(x) < 0.05 then
		return x
	end
	local from = pivot_cf.Position
	local hit = self.player.world:raycast(from, from + pivot_cf.RightVector * (x + 0.2 * sign(x)))
	if hit then
		return sign(x) * max(hit.distance - 0.2, 0)
	end
	return x
end

-- Critically damp the visual zoom only. Preserve velocity across quick aim reversals.
function Weapon:step_camera_aim(delta: number): number
	local target = if (self.reload_left or 0)>0 then 0 else self.ads_k
	local omega = 34
	local offset = self.cameraAim - target
	local slope = self.cameraSpeed + omega * offset
	local decay = math.exp(-omega * delta)
	self.cameraSpeed = (self.cameraSpeed - omega * slope * delta) * decay
	self.cameraAim = clamp(target + (offset + slope * delta) * decay, 0, 1)
	if abs(self.cameraAim-target)<.0001 and abs(self.cameraSpeed)<.005 then
		self.cameraAim, self.cameraSpeed = target, 0
	end
	return self.cameraAim
end

-- Match displacement near the center of the image. Only optical zoom
-- affects sensitivity, never the temporary FOV effects of recoil or sprint.
function Weapon:look_scale(): number
	local t = self.lookAlpha or 1
	local zoom = lerp(self.prevZoom or 0,self.cameraAim,t)
	if zoom == 0 then return 1 end
	local values = Config.values
	local fov = lerp(self.prevFocusFov or values.fov,self.focusFov,t)
	local ratio = math.tan(rad(fov)*.5) / math.tan(rad(values.fov)*.5)
	return ratio * lerp(1,values.aim_sens,zoom)
end

-- Keep the rendered eye in the same frame as the remote targets. Apply
-- the latest mouse rotation without replacing it with a previous-frame yaw.
function Weapon:shotView()
	local player = self.player
	if not self.presentedView or (player.body.pos - self.presentedBody).Magnitude >= 1 then return nil end
	return CFrame.new(self.presentedPivot) * euler(player.pitch,player.yaw,0) * self.presentedView
end

function Weapon:rememberView(view, pivot)
	local player = self.player
	self.presentedBody = player.body.pos
	self.presentedPivot = pivot.Position
	local basis = CFrame.new(pivot.Position) * euler(player.pitch, player.yaw, 0)
	self.presentedView = basis:ToObjectSpace(view)
end

-- Keep mouse rotation current while filling the gaps between physics ticks.
function Weapon:render_camera(pivot: CFrame, alpha: number): (CFrame, number)
	-- GetMouseDelta on the next frame corresponds to this displayed zoom,
	-- including frames between simulation ticks and reversals out of ADS.
	self.lookAlpha = if self.prevCameraOffset then alpha else 1
	local view, fov
	if self.prevCameraOffset then
		local offset = self.prevCameraOffset:Lerp(self.lastCameraOffset,alpha)
		local rotation = self.prevCameraRot:Lerp(self.cam_rot,alpha)
		view = pivot * CFrame.new(offset) * rotation
		fov = lerp(self.prevCameraFov,self.cam_fov,alpha)
	else
		view,fov = self:camera_cframe(pivot),self.cam_fov
	end
	-- Purely visual: neither the kick nor the zoom punch feeds aim or sensitivity.
	local pulse=lerp(self.recoilState.lastPulse,self.recoilState.pulse,alpha)
	fov+=pulse*Config.values.shake
	local roll = self.recoilState:visualRoll(alpha,Config.values.shake)
	local up,side = self.recoilState:visualKick(alpha,Config.values.shake)
	if up~=0 or side~=0 then view *= CFrame.Angles(up,side,0) end
	if roll~=0 then view *= Mathx.rotZ(roll) end
	return view,fov
end

-- Never ease through a wall. Start closing before a corner and ease back
-- out when space opens. The normal unobstructed aim path stays unchanged.
local function recover(previous, velocity, allowed, desired, dt, ahead)
	local target = if ahead then min(ahead,allowed) else allowed
	local current = previous or allowed
	if previous or target < allowed then
		local eased,v = Mathx.damp(current,velocity,target,if target < current then 33 else 24,dt)
		if eased < allowed then return eased,eased,v end
	end
	return allowed,if allowed < desired then allowed else nil,0
end

-- Sweep the boom a short distance along the player's motion and camera orbit.
-- Limit prediction so rapid mouse turns never sample across the room.
local function anticipate(world,origin,boom,travel,orbit,delta)
	local motion = max(travel.Magnitude,(travel+orbit).Magnitude)
	if motion < .008 then return nil end
	local lead = min(.095/max(delta,.001),.8/motion)
	local start = origin+travel*lead
	local direction = boom+orbit*lead
	local hit = world:raycast(start,start+direction)
	if hit then return max(0,hit.distance-.2) end
	return nil
end

function Weapon:shake_camera(delta: number)
	local player = self.player
	if self.cameraPos and (player.body.pos-self.cameraPos).Magnitude > 3 then
		self.lastCameraOffset,self.sideLimit,self.rearLimit = nil,nil,nil
		self.lastRight,self.lastLook,self.lastOrigin,self.lastPivot = nil,nil,nil,nil
	end
	self.cameraPos = player.body.pos
	self.prevCameraOffset,self.prevCameraRot,self.prevCameraFov = self.lastCameraOffset,self.cam_rot,self.cam_fov
	self.prevZoom,self.prevFocusFov = self.cameraAim,self.focusFov
	local zoom = self:step_camera_aim(delta)
	local model = player.model
	local wall = player.wall
	local values = Config.values
	local wide = if player.sprinting or wall.riding then FOV_SPRINT else FOV_NORMAL
	if player.sliding and not self.aiming then
		wide = FOV_SLIDE
	end
	if player.utility.boost > 0 then
		wide = FOV_STIM
	end
	local slide = player.slide_blend
	local extra = values.fov - FOV_NORMAL
	local spec = self.specs[self.item.kind]
	local aim_fov = (if spec then spec.fov else FOV_AIM) + extra * 0.5
	local first = spec ~= nil and (values.aim_view == 1 or spec.sight == "scope" or spec.zoom ~= nil) and self.item.kind ~= "potion"
	local mode = if first then 1 else 0
	if not self.viewMode or zoom == 0 then
		self.viewMode,self.modeSpeed = mode,0
	else
		self.viewMode,self.modeSpeed = Mathx.damp(self.viewMode,self.modeSpeed,mode,28,delta)
	end
	local aiming = if spec and self.lobby == "" then zoom else 0
	self.prevFP = self.fp
	self.fp = aiming*self.viewMode
	self.prevSightKick = self.sightKick or 0
	self.sightKick = lerp(self.prevSightKick,min(1.5,(self.gun_kick or 0)+(self.sg_kick or 0)),1-math.exp(-36*delta))
	self.third_aim = aiming*(1-self.viewMode)
	if not first and spec then
		aim_fov += THIRD_AIM_WIDER
	end
	-- оптика от первого лица приближает по-настоящему
	if first and spec.zoom then
		aim_fov = math.deg(2 * math.atan(math.tan(rad(values.fov) / 2) / (spec.zoom or 2)))
	else
		aim_fov = lerp(aim_fov, min(aim_fov * 0.9, values.fov * 0.8), slide)
	end
	self.fov_wide,self.wideSpeed = Mathx.damp(self.fov_wide,self.wideSpeed,wide+extra,26,delta)
	if not self.aimFov or zoom == 0 then
		self.aimFov,self.aimFovSpeed = aim_fov,0
	else
		self.aimFov,self.aimFovSpeed = Mathx.damp(self.aimFov,self.aimFovSpeed,aim_fov,28,delta)
	end
	self.fov = lerp(self.fov_wide,self.aimFov,zoom)
	self.focusFov = lerp(values.fov,self.aimFov,zoom)
	local lean_x, lean = player.lean_x, player.lean
	local grounded = player.body.on_floor and not player.sliding
	self.walk = lerp(self.walk, if grounded then model.stride / model.RUN_STRIDE else 0, 1 - math.exp(-10 * delta))
	local bob = self.walk * BOB_POWER * lerp(1, 0.3, zoom) * (1 + .4 * (model.run_k or 0))
	bob *= lerp(1, .5, self.third_aim)
	local progress = model:step_progress()
	local dip = sin(progress * PI)^2
	local side = model:stance_side() * sin(progress * PI)
	self.side_now,self.sideSpeed = Mathx.damp(self.side_now,self.sideSpeed,values.cam_side*values.cam_shoulder,24,delta)
	-- Lean already has a damped input curve. Carry the camera to the
	-- peeking shoulder without changing the saved shoulder preference.
	local shoulder = self.side_now
	local leanAmount = abs(lean)
	local peek = clamp(values.cam_side,.55,.88)
	shoulder = lerp(shoulder,sign(lean)*peek,leanAmount)
	if sign(self.side_now) == wall.side then
		shoulder = lerp(shoulder, -self.side_now * .8, wall.blend)
	end
	local pivot_cf = self:pivot()
	local follow = 1-math.exp(-27*delta)
	self.bobX = lerp(self.bobX or 0,side*.02*bob + .24*clamp(shoulder*2,-1,1)*self.reload_blend,follow)
	self.bobY = lerp(self.bobY or 0,-dip*.032*bob,follow)
	local offset = shoulder * (self.frameScale or 1) * lerp(1, THIRD_AIM_SIDE, self.third_aim)
		+ lean_x * .8 + self.bobX
	local clear = self:clear_side(offset,pivot_cf)
	local travel = pivot_cf.Position-(self.lastPivot or pivot_cf.Position)
	local sideOrbit = (pivot_cf.RightVector-(self.lastRight or pivot_cf.RightVector))*offset
	local sideAhead
	if clear == offset and abs(offset)>.05 and self.fp<.99 then
		sideAhead = anticipate(player.world,pivot_cf.Position,pivot_cf.RightVector*(offset+sign(offset)*.2),travel,sideOrbit,delta)
	end
	if self.blockedSide ~= sign(offset) then self.sideLimit = nil end
	self.blockedSide = sign(offset)
	local sideDistance
	sideDistance,self.sideLimit,self.sideV = recover(self.sideLimit,self.sideV,abs(clear),abs(offset),delta,sideAhead)
	self.arm = V(sign(offset)*sideDistance,
		self.bobY - (model.landing or 0)*.62 + values.cam_height + THIRD_AIM_HEIGHT*self.third_aim,0)
	local origin = pivot_cf:PointToWorldSpace(self.arm)
	local length = values.cam_distance * lerp(1, THIRD_AIM_DISTANCE, self.third_aim)
	local hit = player.world:raycast(origin, origin - pivot_cf.LookVector * (length+.2))
	local room = if hit then clamp(hit.distance-.2,0,length) else length
	-- When just the shoulder catches a corner, trade a small lateral shift
	-- for a much larger jump in camera distance. Test the new path first.
	local rearAhead
	if hit and self.prevCameraOffset and room+.10 < self.prevCameraOffset.Z and sideDistance>.02 then
		for _,inset in {.08,.19,.32} do
			local distance = max(sideDistance-inset,0)
			local arm = V(sign(offset)*distance,self.arm.Y,0)
			local start = pivot_cf:PointToWorldSpace(arm)
			local probe = player.world:raycast(start,start-pivot_cf.LookVector*(length+.2))
			local space = if probe then clamp(probe.distance-.2,0,length) else length
			if space >= self.prevCameraOffset.Z-.08 then
				-- Keep easing inward even while the shoulder has room to slide.
				rearAhead = room
				self.arm,origin,hit,room = arm,start,probe,space
				self.sideLimit,self.sideV = distance,0
				break
			end
			if distance==0 then break end
		end
	end
	if not rearAhead and not hit and self.fp<.99 then
		local orbit = ((self.lastLook or pivot_cf.LookVector)-pivot_cf.LookVector)*length
		local advance = origin-(self.lastOrigin or origin)
		rearAhead = anticipate(player.world,origin,-pivot_cf.LookVector*(length+.2),advance,orbit,delta)
	end
	self.lastPivot,self.lastOrigin = pivot_cf.Position,origin
	self.lastRight,self.lastLook = pivot_cf.RightVector,pivot_cf.LookVector
	self.arm_length,self.rearLimit,self.rearV = recover(self.rearLimit,self.rearV,room,length,delta,rearAhead)
	-- Clamp both samples at an obstruction, including on high refresh displays.
	local prev = self.prevCameraOffset
	if prev and (hit or clear ~= offset) then
		local x = if clear ~= offset and prev.X*offset>0 then sign(offset)*min(abs(prev.X),abs(clear)) else prev.X
		self.prevCameraOffset = V(x,prev.Y,if hit then min(prev.Z,room) else prev.Z)
	end
	local power = values.shake * lerp(.58, .08, self.ads_k)
	self.shakePhase = ((self.shakePhase or 0)+delta*32)%TAU
	local swayRoll = sin(self.shakePhase)*min(self.shake,2)*.08
	local impulse = if spec and spec.shot_shake then lerp(spec.shot_shake, spec.ads_shake, self.ads_k) else 1
	self.punchFov = lerp(self.punchFov or 0,self.punch*.32*power*impulse - 4*self.reload_blend,follow)
	self.cam_fov = self.fov + self.punchFov
	local blend = self.reload_blend
	local sway = sin(self.reload_t * TAU * 1.5) * blend
	local kick = self.cam_kick * (.35 * (1 - self.fp))
	local rotation = euler(
		rad(kick.X - 0.8 * blend + 0.2 * sway),
		rad(kick.Y + 0.35 * sway),
		rad((self.roll * .35 * impulse + swayRoll) * power - lean * LEAN_ROLL + slide * SLIDE_ROLL * (1 - self.ads_k)
			+ wall.side * wall.blend * WALL_ROLL
			+ side * 0.3 * bob * (1 - self.fp) + kick.Z + 1.5 * blend + 0.5 * sway))
	self.cam_rot = (self.cam_rot or CFrame.identity):Lerp(rotation,follow)
	self.lastCameraOffset = self:camera_cframe(CFrame.identity).Position
end

-- Зелье щита
function Weapon:update_drink(delta: number, wants: boolean)
	local player = self.player
	local potion = self.slots[4]
	if potion.ammo < POTION_MAX then
		self.potion_timer += delta
		if self.potion_timer >= POTION_REGEN then
			self.potion_timer = 0
			potion.ammo += 1
		end
	else
		self.potion_timer = 0
	end
	local item = self.item
	if item.kind ~= "potion" then
		return
	end
	if self.drink_left <= 0 then
		if wants and self.equip_left <= 0 and item.ammo > 0 then
			if player.shield >= player:max_shield() then
				self.full_hint = 1
			else
				self.drink_left = DRINK_TIME
				self.drink_gulps = 0
				play(self.drink_audio, self.reload_sounds.shell)
			end
		end
		return
	end
	self.drink_left -= delta * player.perks:more("potion", 3.0)
	local passed = DRINK_TIME - self.drink_left
	if self.drink_gulps < 3 and passed >= 0.42 + self.drink_gulps * 0.34 then
		self.drink_gulps += 1
		play(self.drink_audio, self.gulp_sound)
		self.cam_kick += V(0.5, 0, 0.3)
	end
	if self.drink_left <= 0 then
		self.drink_left = 0
		item.ammo -= 1
		player.shield = min(player.shield + POTION_SHIELD, player:max_shield())
		if self.on_drink then
			self.on_drink()
		end
		self.drink_audio.stream = self.shield_up_sound
		self.drink_audio.pitch_scale = if player.shield < player:max_shield() then 1 else 1.12
		self.drink_audio:play()
		self:sparkle()
		player.shield_glow = 1
	end
end

function Weapon:sparkle()
	local center = self.player.body.pos
	for _ = 1, 40 do
		Fx.bit({
			pos = center + V(randf_range(-0.36, 0.36), randf_range(-0.75, 0.75), randf_range(-0.36, 0.36)),
			vel = V(randf_range(-0.05, 0.05), 1, randf_range(-0.05, 0.05)) * randf_range(0.5, 1.5),
			gravity = Vector3.zero, size = V(0.05, 0.05, 0.05), life = 0.8 * randf_range(0.7, 1.0), fade = true,
			colors = { C(0.75, 0.95, 1.0), C(0.15, 0.6, 1.0), C(0.1, 0.3, 1.0) },
		})
	end
end

function Weapon:stop_drink()
	self.drink_left = 0
end

function Weapon:pose_potion()
	local player = self.player
	local model = player.model
	local drinking = self:drinking()
	local passed = DRINK_TIME - self.drink_left
	local lift = if drinking then smoothstep(0, 0.32, passed) * smoothstep(0, 0.22, self.drink_left) else 0
	local calm = model.calm
	local position = POTION_POS + V(0, sin(model.breath - 0.7) * 0.02 * calm + sin(model.phase * 2) * 0.02 * self.walk, 0)
	if self.equip_left > 0 then
		position += V(0.05, -0.24, 0.1) * (self.equip_left / self.item.equip_time) ^ 1.5
	end
	position = position:Lerp(MOUTH_POS, lift)
	local wall = player.wall
	if wall.side > 0 then
		position = Mathx.withY(position, position.Y)
		position = V(lerp(position.X, -position.X, wall.blend), position.Y, position.Z)
	end
	local gun = self:gun()
	gun.cf = CFrame.new(position) * rotX(1.9 * lift)
	local head = model.head
	head.cf = CFrame.new(head.cf.Position) * rotX(0.34 * lift) * head.cf.Rotation

	local liquid = self.item.parts.liquid
	local left = if drinking then 1 - smoothstep(0.4, 1.4, passed) else (if self.item.ammo > 0 then 1 else 0)
	liquid.visible = left > 0.02
	liquid.size = V(0.096, 0.124 * max(left, 0.02), 0.096)
	liquid.cf = CFrame.new(0, -0.008 - 0.124 * (1 - left) * 0.5, 0)
	self.left_pos = Guns.POTION_LEFT
	self.right_pos = Guns.POTION_RIGHT
	self.item.parts.left_hand.cf = CFrame.new(self.left_pos)
	self:pose_arms()
	self.lamp_energy = if self.item.ammo > 0 then 0.35 + lift * 0.3 else 0
end

-- Возрождение: всё снова полное
function Weapon:refill()
	self:stop_reload()
	self:stop_drink()
	self.recoilState = Recoil.new()
	for _, it in self.items do
		self:fill(it)
	end
end

function Weapon:grow_mags()
	for _, id in Arsenal.ORDER do
		local it, spec = self.items[id], self.specs[id]
		if spec.total then
			continue
		end
		local size = spec.mag + self.player.perks:mag_extra(spec.mag_bonus)
		it.ammo = clamp(it.ammo + max(size - it.mag_size, 0), 0, size)
		it.mag_size = size
	end
end

function Weapon:on_death()
	self:stop_reload()
	self:stop_drink()
	self:stop_actions()
	self.spin = 0
	self.player.model.torso_turn = 0
	self.player.model.aim_turn = 0
	self.player.model.aim_pitch = 0
	self.aim_info = nil
	self.lamp_energy = 0
end

-- Руки и оружие
function Weapon:pose_gun(engaged: boolean, delta: number, firing: boolean)
	local item = self.item
	self.player.model.carry = 0
	if item.kind == "potion" then
		self:pose_potion()
		return
	end
	local player = self.player
	local model = player.model
	self.right_pos = item.parts.right_rest or Guns.RIGHT_HAND
	self.left_pos = item.parts.left_rest
	local shotgun = item.kind == "shotgun"
	local feel = FEEL[item.kind] or FEEL.rifle
	local rest_pos = feel.rest
	local position = rest_pos
	local pistol = Guns.PISTOL[item.kind]
	-- сверх наведения на прицел: отдача, затвор, дыхание
	local angles = Vector3.zero
	local mp7 = item.kind == "mp7"
	local oneHand = Stance.mp7Carry(model,mp7 and player.sprinting and self.reload_left<=0,delta)
	if mp7 then model.carry = oneHand end
	if player.sprinting and (pistol or mp7) then
		local hand, turn = Guns.pistol_carry(model.phase, 1, true)
		angles = turn
		position = hand - euler(turn.X, turn.Y, turn.Z):VectorToWorldSpace(item.parts.right_rest)
	elseif player.sprinting then
		position, angles = Guns.sprint_pose(model.phase)
	else
		-- в прицеле ствол поднят к глазу и придвинут к центру
		local sway = self.walk * lerp(1, 0.3, self.ads_k)
		if pistol then
			sway *= self.draw_k -- пока не целишься, шаг уже в самом беге
		end
		local target = Guns.AIMED[item.kind] or Guns.AIMED.rifle
		if Stance.longGun[item.kind] then
			target = target:Lerp(Guns.shoulder(item.kind), self.third_aim)
			local stride = math.min(self.walk,1) * (1-self.draw_k) * (1-self.ads_k)
			position = Stance.lowReady(position,stride,self.draw_k)
			angles = V(.035,.36,-.055)*stride
		end
		position = position:Lerp(target, self.ads_k)
		angles *= 1 - self.ads_k
		position += V(
			self.recoilState.roll * .047 * feel.jitter + sin(model.phase) * 0.018 * sway,
			self.recoilState.pulse * .036 * feel.jitter + sin(model.phase * 2) * 0.02 * sway,
			feel.back * 0.6 * self.gun_kick + 0.1 * self.sg_kick)
		-- пистолет подбрасывает вместе с руками, а не заламывает в кисти
		local up = feel.up
		if pistol then
			up *= 0.55
			position += V(0, 0.05 * self.gun_kick, 0)
		end
		-- у длинных стволов дуло задирается вокруг приклада (ниже), пистолет ломается в кисти
		if pistol then
			angles += V(up * self.gun_kick + 0.6 * self.sg_kick, 0, 0)
		end
		angles += V(0, 0, self.recoilState.roll * .23 * feel.jitter)
		-- пока передёргиваешь затвор, винтовка чуть заваливается набок
		if self:bolt_action(item.kind) and self.pump_time < 0.95 then
			local tip = smoothstep(0.16, 0.3, self.pump_time) * (1 - smoothstep(0.76, 0.94, self.pump_time))
			angles += V(0.13 * tip, 0.12 * tip, -0.45 * tip)
			position += V(-0.02 * tip, 0.015 * tip, 0.03 * tip)
		end
		if self:bolt_action(item.kind) then
			position += V(0, 0, self.bolt_jolt.X)
			angles += V(self.bolt_jolt.Y, 0, self.bolt_jolt.Z)
		end
		local calm = model.calm
		local inhale = sin(model.breath - 0.7)
		local free = 1 - .75*self.draw_k
		position += V(0, inhale * 0.012, 0) * calm * free
		if pistol then
			-- камера за левым плечом: пистолет переезжает влево, иначе прячется за головой
			local leftward = math.clamp(-self.side_now / math.max(Config.values.cam_side, 0.1), 0, 1) * self.draw_k
			position = V(lerp(position.X, -position.X * 0.55, leftward), position.Y, position.Z)
			-- прямые руки поднимаются и опускаются вместе со взглядом
			position = Guns.pistol_orbit(position, player.pitch - model.aim_pitch * Stickman.TORSO_PITCH)
		else
			-- задрал ствол: чуть отодвигаем его от груди
			position += V(0, 0, -0.07 * math.max(player.pitch, 0))
			-- целишься из-за левого плеча: ствол на левую сторону, иначе он за головой
			local leftward = math.clamp(-self.side_now / math.max(Config.values.cam_side, 0.1), 0, 1) * self.third_aim
			position = V(lerp(position.X, -position.X, leftward), position.Y, position.Z)
		end
	end
	-- на крюке ствол опущен: видно, что стрелять нельзя
	local down = player.utility.lower
	if down > 0 then
		position += V(0.03, -0.14, 0.06) * down
		angles -= V(0.75 * down, -0.25 * down, 0)
	end
	if self.equip_left > 0 then
		local low = (self.equip_left / item.equip_time) ^ 1.5
		position += V(0.05, -0.24, 0.1) * low
		angles -= V(1.1 * low, 0, 0)
	end
	-- у клинка, лука, парных и тяжёлых своя поза вместо обычной
	local kind = item.kind
	local own, turn_to, free = Stance.carry(kind, self:stance())
	if own then
		position = own + V(0, 0, feel.back * 0.6 * self.gun_kick)
		angles = turn_to
	end
	-- корпус наклоняется и крутится, а ствол всё равно смотрит по взгляду
	local basis = euler(angles.X, angles.Y, angles.Z)
	if own then
		if free < 1 then
			local aimed = self:aim_basis(position) * basis
			basis = if free > 0 then aimed:Lerp(basis, free) else aimed
		end
	elseif not player.sprinting then
		basis = self:aim_basis(position) * basis
	end
	if pistol then
		-- не стреляешь и не целишься: пистолет в опущенной правой, руки работают при беге
		local k = if player.sprinting then self.reload_blend else smoothstep(0, 1, self.draw_k)
		if k < 1 and self.lobby_blend < 0.5 then
			local hand, turn = Guns.pistol_carry(model.phase, self.walk, player.sprinting)
			local low = euler(turn.X, turn.Y, turn.Z)
			basis = low:Lerp(basis, k)
			position = (hand - low:VectorToWorldSpace(item.parts.right_rest)):Lerp(position, k)
			model.carry = (1-k)*(1-self.reload_blend)
		end
	end
	-- лук и стрелу достают, не убирая его с прицела
	if self.reload_blend > 0 and kind ~= "bow" then
		local tilted = euler(feel.tilt.X + player.pitch * 0.1, feel.tilt.Y, feel.tilt.Z)
		basis = basis:Lerp(tilted, self.reload_blend)
		-- парные и лук остаются посередине
		local held = if Guns.AKIMBO[kind] then rest_pos
			elseif kind == "rpg" then rest_pos + V(-0.07, -0.06, 0.04)
			elseif pistol then Guns.PISTOL_RELOAD else rest_pos + V(-0.08, 0.045, -0.115)
		position = position:Lerp(held, self.reload_blend)
	end
	position += V(0, self.mag_bump * 0.021, 0)
	local spin, aside = self:cock_spin()
	position += V(0.07, 0.025, 0.02) * aside
	local wall = player.wall
	if wall.side > 0 then
		position = V(lerp(position.X, -position.X, wall.blend), position.Y, position.Z)
	end
	local twirl = spin
	if self.reload_left > 0 then
		local angles_add, shift, turn = Guns.flourish(item.kind, self.reload_t)
		basis = basis * euler(angles_add.X, angles_add.Y, angles_add.Z)
		position += shift
		twirl = turn
	end
	-- на обороте ствол довёрнут наружу, чтобы не проходил сквозь предплечье
	basis *= euler(0, 0.42 * aside, 0)
	item.parts.node.cf = Stance.carryTransition(model,item.parts.node,player.sprinting,basis + position,
		delta,if firing then 1 else max(self.ads_k,self.reload_blend))
	if model.flipFold and model.flipFold > 0 and Stance.longGun[kind] then
		item.parts.node.cf = Guns.fold_pose(item.parts.node.cf, model.flipFold)
	end
	-- пока копится заряд, ствол мелко дрожит
	if self.charge > 0 then
		local shiver = self.charge * 0.006
		item.parts.node.cf += V(randf_range(-shiver, shiver), randf_range(-shiver, shiver), 0)
	end
	if not pistol and not player.sprinting and not Stance.has(kind) then
		Guns.climb(item.parts, feel.up * self.gun_kick + 0.6 * self.sg_kick)
	end
	if kind ~= "katana" and kind ~= "bow" and not item.parts.guns then
		local seat = if Stance.longGun[kind] then max(self.third_aim, (1-self.walk)*(1-self.draw_k)) * (1-self.reload_blend) else 0
		Guns.keep_out(item.parts, model, seat, self.reload_blend)
	end
	self.third_cf = item.parts.node.cf
	if Stance.has(kind) then
		self:pose_special()
	elseif shotgun then
		self:pose_shotgun()
	elseif item.kind == "fiveseven" or item.kind == "revolver" then
		self:pose_pistol()
	elseif item.kind == "smg" or item.kind == "vector" or item.kind == "mp5" or item.kind == "mp7" then
		self:pose_smg()
	elseif item.kind == "lmg" then
		self:pose_lmg()
	elseif item.kind == "sniper" then
		self:pose_kar()
	else
		self:pose_rifle()
		if kind == "awp" and self.reload_left <= 0 and self:bolt_action(kind) then
			local t = self.pump_time
			local pull = smoothstep(.29,.47,t) - smoothstep(.55,.65,t)
			local lift = smoothstep(.19,.28,t) - smoothstep(.65,.76,t)
			local at = item.parts.handle_pos + V(0,.04*lift,.13*pull)
			item.parts.handle.cf = CFrame.new(at)
			self.right_pos = self.right_pos:Lerp(at+V(.041,0,0),smoothstep(.15,.27,t)-smoothstep(.73,.88,t))
		end
	end
	Stance.glow(item.parts, self:stance())
	local offhand = item.parts.offhand
	if offhand then
		local whole = player.guard > 0
		self.left_pos = Stance.offhand(item.parts, if whole then self.ads_k else 0, model.oneHand or 0,
			model.phase, whole, self.reload_blend)
	end
	self:pose_arms()
	-- левая занята (бросок, шприц, трос, стена): щит убран вместе с ней
	if offhand then offhand.visible = item.parts.left_hand.visible end
	self:pose_laser()
	self:pose_trail()
	self.twirl = twirl
	if twirl ~= 0 then
		Guns.twirl(item.parts, twirl)
	end
	local glow = if item.kind == "revolver" or item.kind == "hunter" then 5 else 3
	self.lamp_energy = if shotgun then 9 * self.flash else (if self.gun_kick > 0.3 then glow * self.gun_kick else 0)
end

-- Луч лазера упирается в то, на что смотрит ствол
function Weapon:pose_hook(cf)
	if self.launcher.cup then self.launcher.cup.visible=not self.player.utility:holding() end
	local model = self.player.model
	local left = cf * CFrame.new(-.135,.045,-.18)
	self.launcher.cf, self.hookHand.cf = cf, cf
	self.wall_hand.visible = true
	self.wall_hand.cf = left
	model:reach_arm(1,left.Position)
	model:reach_arm(2,cf.Position)
	model.rope_hand = cf * V(0,.115,-.34)
end

function Weapon:pose_laser()
	local parts = self.item.parts
	if parts.beam then
		-- точка лазера там, куда полетит пуля
		local info = self.aim_info
		Guns.beam(parts, self:gun():world(self.player:model_world()), self.player.world, not self.launcher.visible, info and info.point)
	end
end

-- Обычно обе руки на оружии. На стене ближняя ладонь скользит по стене
-- прокрутка ковбойского револьвера после выстрела: угол и насколько он отведён в сторону
function Weapon:cock_spin(): (number, number)
	local item = self.item
	if item.kind ~= "hunter" or self.reload_left > 0 or item.ammo <= 0 then return 0, 0 end
	return Stance.spin(self.pump_time)
end

function Weapon:pose_arms()
	local model = self.player.model
	local wall = self.player.wall
	local gun = self:gun()
	local parts = self.item.parts
	local akimbo = parts.guns ~= nil
	-- лук и катану держат двумя руками и на стене
	local on_wall = wall.blend > 0.01 and self.item.kind ~= "bow" and self.item.kind ~= "katana"
	if parts.right_hand and not akimbo then
		parts.right_hand.cf = CFrame.new(self.right_pos)
	end
	parts.left_hand.visible = not on_wall or wall.blend < 0.5
	self.wall_hand.visible = on_wall
	local utility = self.player.utility
	model.rope_hand = nil
	if akimbo then
		-- занятая рука отпускает свой ствол
		local busy = utility.dartTime ~= nil or utility:throwReady() or (utility.thrown or 0)>0 or utility.inject ~= nil or (not on_wall and utility:holding() and self.reload_left <= 0)
		local leaning = on_wall and wall.blend >= 0.5
		parts.guns[2].visible = not busy and not (leaning and wall.side < 0)
		parts.guns[1].visible = not (leaning and wall.side > 0)
	end
	if model.dartGun then model.dartGun.visible = false end
	if utility.dartTime then
		Guns.dart_pose(model,parts,self.wall_hand,utility.dartTime)
		model:reach_arm(2,gun.cf:PointToWorldSpace(self.right_pos))
		return
	end
	model.blinkHand=nil
 if utility:throwReady() or (utility.thrown or 0)>0 then
  local t=math.clamp((utility.thrown or 0)/.24,0,1)
  local hand=if Input.aim() then V(-.28,.49,-.36) else V(-.29,.29,-.39)
  if t>0 then hand=V(-.32,.19+.29*t,-.26-.28*t) end
  model.blinkHand=hand
  self.item.parts.left_hand.visible=false
  self.wall_hand.visible=true self.wall_hand.cf=CFrame.new(hand)
  model:reach_arm(1,hand)
  model:reach_arm(2,gun.cf:PointToWorldSpace(self.right_pos))
  return
 end
 if utility.inject then
  -- левая занята шприцем, оружие в правой
		local hand, turn = utility:pose_syringe(gun.cf:PointToWorldSpace(self.left_pos))
		self.item.parts.left_hand.visible = false
		self.wall_hand.visible = true
		self.wall_hand.cf = turn
		model:reach_arm(1, hand)
		model:reach_arm(2, gun.cf:PointToWorldSpace(self.right_pos))
		return
	end
	if not on_wall then
		if utility:holding() and self.reload_left <= 0 then
			-- левая рука держит трос, оружие остаётся в правой
			local anchor = model.upper:world(self.player:model_world()):PointToObjectSpace(utility.anchor)
			local shoulder = V(-0.26, 0.43, 0)
			local hand = shoulder + Mathx.normalized(anchor - shoulder) * 0.52
			model.rope_hand = hand
			self.item.parts.left_hand.visible = false
			self.wall_hand.visible = true
			self.wall_hand.cf = CFrame.new(hand)
			model:reach_arm(1, hand)
			model:reach_arm(2, gun.cf:PointToWorldSpace(self.right_pos))
			return
		end
		if self.reload_left <= 0 and self.item.kind ~= "bow" and self.item.kind ~= "katana"
			and model:brace(parts, self.wall_hand, self.left_pos, self.right_pos) then return end
		-- ковбойский револьвер: левая висит сама по себе, за ствол берётся только на перезарядке
		if Guns.ONE_HANDED[self.item.kind] and self.reload_blend < 0.999 then
			local _, _, free = Guns.pistol_carry(model.phase, if self.player.sprinting then 1 else self.walk,
				self.player.sprinting)
			local hand = Guns.LOOSE_HAND:Lerp(free, model.carry)
				:Lerp(gun.cf:PointToWorldSpace(self.left_pos), self.reload_blend)
			self.item.parts.left_hand.visible = false
			self.wall_hand.visible = true
			self.wall_hand.cf = CFrame.new(hand)
			model:reach_arm(1, hand)
			model:reach_arm(2, gun.cf:PointToWorldSpace(self.right_pos))
			return
		end
		-- бежишь или просто идёшь с пистолетом: он в правой, левая работает при ходьбе
		local joined = 1 - model.carry
		if model.carry > 0.03 and not parts.offhand then
			local _, _, free = Guns.pistol_carry(model.phase, if self.player.sprinting then 1 else self.walk,
				self.player.sprinting)
			local hand = free:Lerp(gun.cf:PointToWorldSpace(self.left_pos), joined)
			self.item.parts.left_hand.visible = false
			self.wall_hand.visible = true
			self.wall_hand.cf = CFrame.new(hand)
			model:reach_arm(1, hand)
			model:reach_arm(2, gun.cf:PointToWorldSpace(self.right_pos))
			return
		end
		local support = if Stance.longGun[self.item.kind] and not parts.offhand and self.reload_left <= 0 and self.lobby == ""
			then Stance.support(self.player.sprinting, self.walk, self.draw_k, self.ads_k) else 0
		model:hold(gun, self.left_pos, self.right_pos, support)
		return
	end
	local touch = model.upper.cf:PointToObjectSpace(model:wall_point(wall.side, wall.gap))
	local grip = gun.cf:PointToWorldSpace(self.right_pos)
	local support = gun.cf:PointToWorldSpace(self.left_pos)
	if wall.side < 0 then
		local hand = support:Lerp(touch, wall.blend)
		model:reach_arm(1, hand)
		model:reach_arm(2, grip)
		self.wall_hand.cf = CFrame.new(hand)
	else
		local hand = grip:Lerp(touch, wall.blend)
		model:reach_arm(2, hand)
		model:reach_arm(1, support:Lerp(grip, wall.blend))
		self.wall_hand.cf = CFrame.new(hand)
	end
end

-- Плавный переход между точками: { {доля времени, место}, ... }
local function keys(t: number, list): Vector3
	for i = 2, #list do
		if t <= list[i][1] then
			return list[i - 1][2]:Lerp(list[i][2], smoothstep(list[i - 1][1], list[i][1], t))
		end
	end
	return list[#list][2]
end

function Weapon:pose_rifle()
	local parts = self.item.parts
	self.left_pos = parts.left_rest
	local mag_at = parts.mag_pos
	local mag_shown = true
	local handle_at = parts.handle_pos
	local mag_turn = CFrame.identity
	if self.reload_left > 0 then
		local t = self.reload_t
		local under = parts.mag_pos + V(0, -0.1, 0)
		local wind = parts.mag_pos + V(0.02, -0.21, 0.07)
		local toss = parts.mag_pos + V(-0.3, -0.02, -0.04)
		local follow = parts.mag_pos + V(-0.38, 0.13, 0)
		local belt = self:gun().cf:PointToObjectSpace(V(-0.2, 0.03, -0.14))
		local grip = parts.handle_pos + V(-0.04, 0, 0)
		local pull = V(0, 0, 0.14)
		self.left_pos = keys(t, {
			{ 0.0, parts.left_rest }, { 0.13, under }, { 0.17, under }, { 0.22, wind }, { 0.28, toss }, { 0.33, follow },
			{ 0.43, belt }, { 0.49, belt },
			{ 0.60, under + V(-0.04, -0.1, 0) }, { 0.65, under }, { 0.71, under },
			{ 0.79, grip }, { 0.86, grip + pull }, { 0.89, grip }, { 0.92, grip }, { 1.0, parts.left_rest } })
		if t > 0.17 and t < 0.65 then
			local hop, turn = V(0,0,.047)*sin(math.pi*smoothstep(.49,.65,t)), rotX(-.32*(1-smoothstep(.48,.65,t)))
			mag_at = self.left_pos + V(0, 0.1, 0) + hop
			mag_turn = turn
		end
		mag_shown = t < 0.28 or t > 0.45
		if t > 0.79 and t < 0.89 then
			handle_at += pull * (smoothstep(.79,.86,t)-smoothstep(.86,.89,t))
		end
	end
	parts.mag.cf = CFrame.new(mag_at) * mag_turn
	parts.mag.visible = mag_shown
	parts.handle.cf = CFrame.new(handle_at)
	parts.left_hand.cf = CFrame.new(self.left_pos)
end

-- точка у пояса, откуда берут новый магазин
function Weapon:pouch(): Vector3
	return self:gun().cf:PointToObjectSpace(V(-0.2, 0.03, -0.14))
end

function Weapon:pose_smg()
	local parts = self.item.parts
	local left, mag_at, handle_at = parts.left_rest, parts.mag_pos, parts.handle_pos
	local mag_shown = true
	local mag_turn = CFrame.identity
	if self.reload_left > 0 and parts.offhand then
		-- левая держит щит: пустой магазин выпадает сам, новый заезжает снизу
		local t = self.reload_t
		local away = if t < .42 then smoothstep(.12,.34,t) else 1 - smoothstep(.48,.68,t)
		mag_at = parts.mag_pos + V(0,-.3,.02) * away
		mag_shown = t < .34 or t > .48
	elseif self.reload_left > 0 then
		local t = self.reload_t
		local notch = parts.handle_pos + V(-0.035, 0.03, 0)
		local pulled = notch + V(0, 0, 0.1)
		local under = parts.mag_pos + V(0, -0.1, 0)
		local belt = self:pouch()
		left = keys(t, {
			{ 0.0, parts.left_rest }, { 0.1, notch }, { 0.16, pulled }, { 0.22, under }, { 0.26, under + V(0, -0.11, -0.04) },
			{ 0.30, parts.mag_pos + V(-0.2, 0.1, 0.12) }, { 0.35, parts.mag_pos + V(-0.26, 0.2, 0.22) },
			{ 0.43, belt }, { 0.5, belt }, { 0.6, under + V(0, -0.12, 0) }, { 0.66, under }, { 0.72, under },
			{ 0.78, pulled + V(0, 0.15, 0.02) }, { 0.81, notch + V(0, -0.02, -0.02) }, { 0.9, notch }, { 1.0, parts.left_rest } })
		if t > 0.22 and t < 0.66 then
			local hop, turn = V(0,0,.05)*sin(math.pi*smoothstep(.5,.66,t)), rotX(-.38*(1-smoothstep(.5,.66,t)))
			mag_at = left + V(0, 0.11, 0) + hop
			mag_turn = turn
		end
		mag_shown = t < 0.3 or t > 0.48
		if t >= 0.1 and t < 0.81 then
			handle_at += V(0,.012,.1) * (smoothstep(.1,.16,t)-smoothstep(.78,.81,t))
		end
	end
	self.left_pos, self.right_pos = left, parts.right_rest
	parts.mag.cf = CFrame.new(mag_at) * mag_turn
	parts.mag.visible = mag_shown
	parts.handle.cf = CFrame.new(handle_at)
	parts.left_hand.cf = CFrame.new(left)
end

function Weapon:pose_pistol()
	local parts = self.item.parts
	local left, mag_at = parts.left_rest, parts.mag_pos
	local mag_shown = true
	local mag_turn = CFrame.identity
	-- на пустом магазине затвор остаётся сзади
	local slide = if self.item.ammo == 0 then 0.085 else self.slide_kick * 0.11
	if self.reload_left > 0 then
		local t = self.reload_t
		local under = parts.mag_pos + V(0, -0.13, 0.03)
		local belt = self:pouch()
		local rack = parts.slide_pos + V(-0.02, 0.05, 0.13)
		left = keys(t, {
			{ 0.0, parts.left_rest }, { 0.1, under }, { 0.22, belt }, { 0.42, belt }, { 0.55, under + V(-0.03, -0.14, 0.02) },
			{ 0.62, under }, { 0.7, under + V(0, 0.06, -0.02) }, { 0.8, rack + V(0, 0, -0.08) }, { 0.86, rack },
			{ 0.9, rack + V(-0.07, 0.02, 0.05) }, { 1.0, parts.left_rest } })
		-- пустой магазин выскакивает из рукоятки вниз
		if t > 0.16 and t < 0.19 then
			mag_at = parts.mag_pos + V(0, -0.16 * (t - 0.16) / 0.03, 0.02)
		end
		mag_shown = t < 0.19 or t > 0.42
		if t > 0.42 and t < 0.66 then
			local hop, turn = V(0,0,.04)*sin(math.pi*smoothstep(.44,.62,t)), rotX(-.36*(1-smoothstep(.44,.62,t)))
			mag_at = (left + V(0, 0.13, -0.03) + hop):Lerp(parts.mag_pos,smoothstep(.57,.62,t))
			mag_turn = turn
		end
		slide = if self.item.ammo == 0 then 0.085 else 0
		if t > 0.8 then
			slide = max(slide,.1*smoothstep(.8,.86,t)) * (1-smoothstep(.86,.9,t))
		end
	end
	self.left_pos, self.right_pos = left, parts.right_rest
	parts.slide.cf = CFrame.new(parts.slide_pos + V(0, 0, slide))
	parts.mag.cf = CFrame.new(mag_at) * rotX(-0.26) * mag_turn
	parts.mag.visible = mag_shown
	parts.left_hand.cf = CFrame.new(left)
end

function Weapon:pose_lmg()
	local parts = self.item.parts
	local left, right, mag_at, handle_at = parts.left_rest, parts.right_rest, parts.mag_pos, parts.handle_pos
	local mag_shown, belt_shown, cover = true, true, 0
	if self.reload_left > 0 then
		local t = self.reload_t
		local lid = parts.cover_pos + V(-0.02, 0.06, -0.22)
		local lifted = parts.cover_pos + V(-0.02, 0.22, -0.12)
		local box_at = parts.mag_pos + V(-0.07, -0.03, 0)
		local top = parts.cover_pos + V(-0.07, 0.03, -0.18)
		local charge = parts.handle_pos + V(0.04, 0, -0.01)
		local belt = self:pouch() + V(-0.03, -0.04, 0)
		left = keys(t, {
			{ 0.0, parts.left_rest }, { 0.06, lid }, { 0.14, lifted }, { 0.2, box_at }, { 0.25, box_at + V(-0.26, -0.04, 0) },
			{ 0.31, box_at + V(-0.38, 0.14, 0.04) },
			{ 0.44, belt }, { 0.48, belt }, { 0.56, box_at }, { 0.62, top + V(-0.07, -0.07, 0) }, { 0.68, top },
			{ 0.73, top + V(0.05, 0, 0) }, { 0.77, lifted }, { 0.8, lid }, { 0.9, parts.left_rest }, { 1.0, parts.left_rest } })
		right = keys(t, {
			{ 0.0, parts.right_rest }, { 0.82, parts.right_rest }, { 0.89, charge }, { 0.93, charge + V(0, 0, 0.16) },
			{ 0.95, charge }, { 1.0, parts.right_rest } })
		if t > 0.2 and t < 0.56 then
			mag_at = left + V(0.07, 0.03, 0)
		end
		mag_shown = t < 0.25 or t > 0.48
		belt_shown = t < 0.2 or t > 0.66
		cover = smoothstep(0.06, 0.14, t) * (1 - smoothstep(0.76, 0.8, t))
		if t > 0.89 and t < 0.95 then
			handle_at += V(0, 0, 0.16 * (smoothstep(.89,.93,t)-smoothstep(.93,.95,t)))
		end
	end
	self.left_pos, self.right_pos = left, right
	parts.cover.cf = CFrame.new(parts.cover_pos) * rotX(1.35 * cover)
	parts.belt.visible = belt_shown
	parts.mag.cf = CFrame.new(mag_at)
	parts.mag.visible = mag_shown
	parts.handle.cf = CFrame.new(handle_at)
	parts.left_hand.cf = CFrame.new(left)
end

function Weapon:pose_kar()
	local parts = self.item.parts
	local left, right = parts.left_rest, parts.right_rest
	local lift, back, sink, clip_shown = 0, 0, 0, false
	local knob = parts.bolt_pos + V(0.11, -0.01, 0.01)
	local raised = knob + V(-0.02, 0.06, 0)
	local open = raised + V(0, 0, 0.13)
	if self.reload_left > 0 then
		local t = self.reload_t
		local top = parts.clip_pos + V(0.02, 0.11, 0)
		lift = smoothstep(0.04, 0.07, t) * (1 - smoothstep(0.9, 0.93, t))
		back = smoothstep(0.08, 0.13, t) * (1 - smoothstep(0.82, 0.86, t))
		right = keys(t, {
			{ 0.0, parts.right_rest }, { 0.04, knob }, { 0.07, raised }, { 0.13, open }, { 0.22, top + V(0.1, 0.02, 0.02) },
			{ 0.3, top }, { 0.41, top }, { 0.45, top + V(0, -0.05, 0) }, { 0.5, top }, { 0.55, top + V(0, -0.075, 0) },
			{ 0.6, top }, { 0.65, top + V(0, -0.1, 0) }, { 0.71, top }, { 0.75, top + V(0.15, 0.05, 0) }, { 0.82, open },
			{ 0.86, raised }, { 0.93, knob }, { 1.0, parts.right_rest } })
		clip_shown = t > 0.27 and t < 0.75
		sink = 0.025 * (smoothstep(0.42, 0.45, t) + smoothstep(0.52, 0.55, t) + smoothstep(0.62, 0.65, t))
	elseif self.pump_time < 0.95 then
		local p = self.pump_time
		lift = smoothstep(0.27, 0.31, p) * (1 - smoothstep(0.7, 0.745, p))
		-- рывком с разгоном: назад до удара об упор и так же вперёд
		local pull = clamp((p - 0.36) / 0.11, 0, 1)
		local push = clamp((p - 0.55) / 0.1, 0, 1)
		back = pull * pull - push * push
		right = keys(p, {
			{ 0.0, parts.right_rest }, { 0.15, parts.right_rest }, { 0.26, knob }, { 0.31, raised }, { 0.36, raised },
			{ 0.47, open + V(0, 0.01, 0.025) }, { 0.55, open }, { 0.65, raised + V(0, 0, -0.012) }, { 0.7, raised },
			{ 0.745, knob + V(0, -0.015, 0) }, { 0.82, knob }, { 0.95, parts.right_rest } })
	end
	self.left_pos, self.right_pos = left, right
	parts.bolt.cf = CFrame.new(parts.bolt_pos + V(0, 0, 0.13 * back)) * CFrame.Angles(0, 0, 1.2 * lift)
	parts.clip.visible = clip_shown
	parts.clip.cf = CFrame.new(parts.clip_pos - V(0, sink, 0))
	parts.left_hand.cf = CFrame.new(left)
end

-- Всё, что нужно позам новых стволов
function Weapon:stance()
	local model = self.player.model
	local s = self.stance_state
	s.t = if self.reload_left > 0 then self.reload_t else 0
	s.ammo, s.sprint = self.item.ammo, self.player.sprinting
	s.sinceThrow = self.rest
	s.since = self.pump_time
	s.phase, s.breath = model.phase, model.breath
	s.ready, s.ads = smoothstep(0, 1, self.draw_k), self.ads_k
	s.walk = math.min(self.walk, 1)
	s.kick, s.draw, s.charge = self.kicks, self.draw, self.charge
	s.spin, s.drum, s.swing = self.spin_angle, self.drum, self.swing
	return s
end

function Weapon:pose_special()
	local parts = self.item.parts
	local s = self:stance()
	s.belt = self:pouch()
	if self.item.kind == "bow" then
		local into = self:gun().cf:Inverse()
		s.quiver, s.free = into * Stance.QUIVER, into * Stance.free_hand(s)
	end
	self.left_pos, self.right_pos = Stance.parts(parts, self.item.kind, s)
	-- у парных кисти сидят на своих стволах
	if not parts.guns then
		parts.left_hand.cf = CFrame.new(self.left_pos)
	end
end

function Weapon:pose_shotgun()
	local parts = self.item.parts
	local back = 0
	local shell = parts.shell
	shell.visible = false
	local pump_time = self.pump_time
	if pump_time < 0.7 then
		back = smoothstep(0.22, 0.34, pump_time) * (1 - smoothstep(0.44, 0.56, pump_time))
	end
	local left_pos = Guns.PUMP_HAND
	if self.reload_left > 0 then
		local passed = self.sg_total - self.reload_left
		local port = V(0, -0.11, -0.02)
		local belt = self:gun().cf:PointToObjectSpace(V(-0.2, 0.03, -0.14))
		local feed = SG_START_TIME + self.sg_count * SG_SHELL_TIME
		if passed < SG_START_TIME then
			left_pos = Guns.PUMP_HAND:Lerp(port, smoothstep(0, SG_START_TIME, passed))
		elseif passed < feed then
			local t = ((passed - SG_START_TIME) % SG_SHELL_TIME) / SG_SHELL_TIME
			left_pos = keys(t, { { 0.0, port }, { 0.35, belt }, { 0.45, belt }, { 0.72, port + V(0, -0.09, 0) }, { 0.85, port + V(0, 0.04, 0) }, { 1.0, port } })
			if t > 0.45 and t < 0.85 then
				shell.cf = CFrame.new(left_pos + V(0, 0.08, 0))
				shell.visible = true
			end
		else
			local t = passed - feed
			left_pos = port:Lerp(Guns.PUMP_HAND, smoothstep(0, 0.1, t))
			if self.sg_empty then
				back = smoothstep(0.08, 0.2, t) * (1 - smoothstep(0.26, 0.38, t))
			end
		end
		if passed >= feed then
			left_pos += V(0, 0, 0.13 * back)
		end
	else
		left_pos += V(0, 0, 0.13 * back)
	end
	self.left_pos = left_pos
	parts.pump.cf = CFrame.new(Guns.PUMP_POS + V(0, 0, 0.13 * back))
	parts.left_hand.cf = CFrame.new(left_pos)
end

function Weapon:reload_step(step: string)
	local player = self.player
	local parts = self.item.parts
	if step == "ejectDrum" then
		local origin = parts.cylinder:world(player:model_world())
		for i=1,self.item.mag_size-self.item.ammo do
			local angle = i*TAU/5
			local out = V(.033*sin(angle),.033*math.cos(angle),.085)
			Fx.drop(V(.022,.022,.065),origin*CFrame.new(out),player.body.real*.6 +
				origin:VectorToWorldSpace(out*16),BRASS,false,2,self.shell_audio)
		end
		return
	end
	if step == "drop" and self.item.kind == "doublebarrel" then
		-- из стволов вылетают две пустые гильзы
		local pivot = self:pivot()
		for _, x in { -0.025, 0.025 } do
			local velocity = player.body.real * 0.6 + pivot.RightVector * randf_range(-1.2, 1.2) + UP * 1.8 - pivot.LookVector * 1.2
			local at = self:gun():world(player:model_world()) * parts.barrels.cf * CFrame.new(x, 0.058, 0.06)
			Fx.drop(V(0.04, 0.04, 0.09), at, velocity, C(0.8, 0.1, 0.08), false, 3.0, self.shell_audio)
		end
		self.cam_kick += V(-1.0, 0.4, 0.8)
		return
	end
	if step == "drop" and parts.mags then
		local pivot = self:pivot()
		for i, mag in parts.mags do
			local side = if i == 1 then 1 else -1
			local velocity = player.body.real * 0.6 + pivot.RightVector * (2.2 * side) + V(0, 0.6, 0)
			Fx.drop(parts.mag_size_block, mag:world(player:model_world()), velocity, RIFLE_MAG_COLOR, false, 4.0, self.floor_audio,
				V(randf_range(-9, 9), 3, 8 * side))
		end
		return
	end
	if step == "drop" then
		local toss = Guns.TOSS[self.item.kind] or Guns.TOSS.rifle
		local pivot = self:pivot()
		local velocity = player.body.real * 0.6 + pivot.RightVector * toss[1].X + V(0, toss[1].Y, 0) + pivot.LookVector * -toss[1].Z
		local mag = parts.mag
		Fx.drop(parts.mag_size_block, mag:world(player:model_world()), velocity, mag.color or RIFLE_MAG_COLOR, false, 4.0, self.floor_audio, toss[2])
		return
	end
	if step == "clip_out" then
		local velocity = self:pivot().RightVector * 2.8 + V(0, 3.2, 0) + player.body.real * 0.5
		Fx.drop(V(0.022, 0.015, 0.09), parts.clip:world(player:model_world()), velocity, C(0.6, 0.62, 0.66), false, 3.0, self.shell_audio, V(18, 4, 6))
	end
	if self.reload_sounds[step] then
		play(self.reload_audio, self.reload_sounds[step])
	end
	self.cam_kick += (STEP_KICK[step] or Vector3.zero)*.56
	if step == "insert" or step == "d_in" or step == "box_in" or step == "slap" then
		self.mag_bump = 1
	elseif step == "forward" or step == "push" or step == "cover_close" then
		self.mag_bump = 0.6
	end
end

-- Гильза из окна выброса. ring: звякнет об пол
function Weapon:eject(size: number, ring: boolean)
	local parts = self.item.parts
	if not parts.port then
		return
	end
	local player = self.player
	local out = self:pivot().RightVector * randf_range(1.4, 2.6) + UP * randf_range(1.4, 2.4) + player.body.real * 0.6
	local at = self:gun():world(player:model_world()) * CFrame.new(parts.port)
	local ping = if self.item.kind == "rifle" then self.shell_audio else self.brass_audio
	Fx.drop(V(0.022, 0.022, 0.06) * size, at, out, BRASS, false, 1.6, if ring then ping else nil)
end

-- Разброс от бедра у неточных пушек, градусы: по нему летит пуля и расходится перекрестие
local function movement(weapon)
	return clamp(Mathx.flat(weapon.player.body.real).Magnitude / 6, 0, 1)
end

function Weapon:hip_angle(): number
	local spec = self.specs[self.item.kind]
	if not spec or spec.hip <= 0 then return 0 end
	local bloom = if spec.auto then 1 + clamp((self.shots - 3) * .03, 0, .22) else 1
	local hip = spec.hip * spec.hip_spread * Gadgets.hipSpread(Gadgets.perk(Config)) * bloom * (.32 + .09 * movement(self))
	local sustained=spec.auto or spec.trigger=="burst"
	local heat=if sustained then smoothstep(0,8,self.shots) else 0
	-- An attached magnifier changes the field of view, not the barrel's accuracy.
	local precision=self.item.kind=="awp" or self.item.kind=="sniper"
	local aimed=spec.ads_spread or (if precision then .035 elseif sustained then .18 else .095)
	aimed+=heat*.145+movement(self)*(if precision then .035 else .07)
	return lerp(hip, aimed, self.ads_k) * self.player.perks:less("accuracy", Perks.STEP.accuracy)
end

function Weapon:spread(): number
	local spec = self.specs[self.item.kind]
	if not spec or spec.fire ~= "pellets" then
		spec = self.specs.shotgun
	end
	return lerp(spec.pellet_spread * spec.hip_spread * Gadgets.hipSpread(Gadgets.perk(Config)) * (.82 + .1 * movement(self)), spec.pellet_spread_aim * .9, self.ads_k) * spec.spread
		* self.player.perks:less("accuracy", Perks.STEP.accuracy)
end

function Weapon:pellet_angle(): number
	local info = self.aim_info
	local camera = self:camera_cframe()
	local from_gun = max(if info then info.distance else RANGE, 0.5)
	local point = if info then info.point else camera.Position + camera.LookVector * RANGE
	local from_camera = max((camera.Position - point).Magnitude, from_gun)
	return math.atan(math.tan(rad(self:spread())) * from_gun / from_camera)
end

-- Сообщить серверу о выстреле: куда летели пули и в кого, по нашим хитбоксам, попали
function Weapon:report(kind: string, points, hits, crates, origin: Vector3?)
	if self.on_shot then
		self.on_shot(kind, points, hits, crates or {}, origin and self.player.body.pos, origin)
	end
end

-- Ближайшее из стен и бойцов
function Weapon:ray(from: Vector3, to: Vector3)
	local hit = self.player.world:raycast(from, to)
	local bot = self.bots:ray(from, to, if hit then hit.distance else nil)
	if bot and (not hit or bot.distance < hit.distance) then
		return bot
	end
	return hit
end

-- Поворот ствола относительно корпуса. Ствол сведён с прицелом в дальней точке,
-- одной и той же, что бы ни было под перекрестием: тогда он не виляет и не дёргается,
-- а на экране всё равно смотрит в центр
function Weapon:aim_basis(at: Vector3): CFrame
	local player = self.player
	local world = player.model.upper:world(player:model_world())
	local camera = self:camera_cframe()
	local target = camera.Position + camera.LookVector * AIM_FAR
	local direction = world:VectorToObjectSpace((target - world:PointToWorldSpace(at)).Unit)
	local yaw = clamp(math.atan2(-direction.X, -direction.Z), -1.2, 1.2)
	local pitch = clamp(math.asin(clamp(direction.Y, -1, 1)), -1.3, 1.3)
	return euler(pitch, yaw, 0)
end

-- Сначала ограничиваем боковой вынос: луч, начатый внутри стены, её не увидит.
function Weapon:shot_origin(): Vector3
	local player = self.player
	local height = lerp(lerp(0.45, -0.05, player.crouch_blend), -0.25, player.slide_blend)
	local center = player.body.pos + V(0, height, 0)
	local offset = self:pivot().RightVector * (player.lean_x + 0.2)
	local chest = center + offset
	if offset.Magnitude > 0.001 then
		local hit = player.world:raycast(center, chest)
		if hit then return center + offset.Unit * max(hit.distance - 0.02, 0) end
	end
	return chest
end

-- Прячем начало трассера за корпусом, если анимация вынесла ствол за укрытие.
function Weapon:clear_muzzle(shot, muzzle: Vector3): Vector3
	local origin = shot.origin
	if (shot.point - muzzle):Dot(shot.point - origin) <= 0 or self.player.world:raycast(origin, muzzle) then
		return origin
	end
	return muzzle
end

-- Камера задаёт цель, а первое препятствие на пути от игрока определяет попадание.
function Weapon:trace(forward: Vector3, origin: Vector3?)
	local player = self.player
	local chest = origin or self:shot_origin()

	local from = self:camera_cframe().Position
	local start = from + forward * max((chest - from):Dot(forward), 0)
	local far = from + forward * RANGE
	local aim_hit = self:ray(start, far)
	local point = if aim_hit then aim_hit.position else far
	local target, zone, blocked = nil, "body", false
	local crate = if aim_hit and aim_hit.box then aim_hit.box.crate else nil
	if aim_hit and aim_hit.bot then
		target = aim_hit.bot
		zone = aim_hit.zone
	end
	-- стена между персонажем и этой точкой: сквозь укрытие стрелять нельзя
	local wall_hit = player.world:raycast(chest, point)
	-- Погрешность допускается только при попадании в ту же поверхность.
	local same = wall_hit and aim_hit and aim_hit.box == wall_hit.box
		and (wall_hit.position - point).Magnitude < 0.01
	if wall_hit and not same then
		point = wall_hit.position
		target, zone = nil, "body"
		blocked = true
		crate = wall_hit.box.crate
	end
	local distance = (chest - point).Magnitude
	-- При стрельбе в упор камера и персонаж могут видеть одну и ту же стену.
	local closeWall = aim_hit ~= nil and not target and not crate and distance < 0.85
	return { origin = chest, point = point, target = target, zone = zone, blocked = blocked or closeWall,
		crate = crate, sky = not aim_hit and not blocked, distance = distance }
end

-- Пуля по ящику: щепки и глухой удар. Сломает его сервер
function Weapon:crate_mark(point: Vector3)
	self.hit_time = 0.12
	self.hit_kill, self.hit_head, self.hit_shield = false, false, false
	self.hit_audio.pitch_scale = randf_range(0.55, 0.65)
	self.hit_audio:play()
	for _ = 1, 5 do
		local size = randf_range(0.04, 0.09)
		local velocity = V(randf_range(-2.5, 2.5), randf_range(1.0, 4.0), randf_range(-2.5, 2.5))
		Fx.drop(V(size, size * 0.4, size * 1.6), CFrame.new(point), velocity, C(0.55, 0.36, 0.17), false, randf_range(0.7, 1.2))
	end
end

function Weapon:shoot()
	local item = self.item
	local fire = self.specs[item.kind].fire
	if fire ~= "melee" then
		-- При выстреле вбок направляем модель по прицелу, не меняя траекторию подката.
		local player = self.player
		if not player.wall.riding and (player.sliding or fire == "pellets") then
			player.target_yaw = player.yaw
		end
		item.ammo -= 1
  if self.emitCase then self.emitCase(item.kind,self:gun():world(player:model_world()),if self.side==1 then 2 else 1) end
 end
 self.rest = 0
	self.equip_left = 0
	if fire == "pellets" then
		self:shoot_pellets()
	elseif fire == "projectile" then
		self:shoot_projectile()
	elseif fire == "flame" then
		self:shoot_flame()
	elseif fire == "melee" then
		self:shoot_melee()
	else
		self:shoot_bullet()
	end
end

function Weapon:muzzle(local_point: Vector3): Vector3
	return self:gun():world(self.player:model_world()):PointToWorldSpace(local_point)
end

-- Shared by hitscan, projectile and pellet weapons. Body and gun animations
-- remain independent of the camera shake setting.
function Weapon:recoil(id: string, spec)
	local player = self.player
	local dx,dy = self.recoilState:fire(spec.pattern or id,spec,self.shots,self.side,self.ads_k,movement(self),
		player.perks:less("recoil",Perks.STEP.recoil))
	if player.rangeHud then
		player.rangeHud.lastKick = math.sqrt(dx*dx + dy*dy)
	end
	self.shots += 1
	if spec.pellet_kick then
		self.sg_kick = min(spec.weight / 2.1,1.4)
	else
		self.gun_kick = min(spec.weight,1.6)
		self.slide_kick = 1
	end
	player.model:shot(Guns.BODY_KICK[id] or (if spec.pellet_kick then 2 else 1))
	self.pump_time,self.pump_event = 0,0
end

function Weapon:voice(id: string, spec, pitch: number?)
	-- у конверсии свой голос; "boom" это раскат дробовика, ниже обычного
	local key = spec.voice_of or id
	if key == "boom" then
		self.boom_audio.stream = pick(self.boom_sounds)
		self.boom_audio.volume_db = SG_VOLUME
		self.boom_audio.pitch_scale = randf_range(.72, .8) * (pitch or 1)
		self.boom_audio:play()
		return
	end
	local voice = Arsenal.VOICES[key]
	local audio = if spec.silenced then self.quiet_audio else self.shot_audio
	audio.stream = pick(self.voice_streams[key])
	audio.volume_db = voice[1] - (if spec.silenced then 5 else 0)
	audio.pitch_scale = randf_range(voice[2], voice[3]) * (if spec.silenced then 1.18 else 1) * (pitch or 1)
	audio:play()
end

function Weapon:shoot_bullet()
	local player = self.player
	local id = self.item.kind
	local spec = self.specs[id]
	local parts = self.item.parts
	-- парные стреляют по очереди
	local muzzle_at, port = parts.muzzle, parts.port
	if parts.guns then
		self.side = if self.side == 1 then 2 else 1
		self.kicks[self.side] = 1
		-- дуло там, где сейчас сам ствол, а не где он был бы в покое
		muzzle_at = parts.guns[self.side].cf * (parts.muzzles[self.side] - V(parts.gun_x[self.side], 0, 0))
		parts.port = V(parts.gun_x[self.side] + 0.04, port.Y, port.Z)
	end
	local forward = self:aim_forward()
	local spread = rad(self:hip_angle())
	if spread > 0 then
		-- ровно по кругу перекрестия: куда дотянулись его палки, туда и может уйти пуля
		local view = self:camera_cframe()
		local off, turn = math.tan(spread) * math.sqrt(Mathx.randf()), Mathx.randf() * TAU
		forward = (forward + view.RightVector * (math.cos(turn) * off) + view.UpVector * (math.sin(turn) * off)).Unit
	end
	local shot = self:trace(forward)
	local point = shot.point
	local crates = if shot.crate then { shot.crate } else {}
	if shot.target then
		local spark = if self:plated(shot.target) then SHIELD_SPARK else BLOOD
		self:report(id, { point }, { {
			shot.target.id, if shot.zone == "head" then 1 else 0, if shot.zone == "body" then 1 else 0,
			if shot.zone == "limb" then 1 else 0, point,
		} }, crates, shot.origin)
		local amount = spec.damage * Gadgets.damage(Gadgets.perk(Config),spec) * ZONE_DAMAGE[shot.zone] * Arsenal.falloff(id, shot.distance, spec) * player.perks:more("damage", Perks.STEP.damage)
		self:hit(shot.target, round(amount), shot.zone == "head", point, spec.damage >= 40)
		Fx.flash(point, 0.08, spark, 0.1)
	else
		if not shot.sky then
			Fx.flash(point, 0.05, C(1, 0.9, 0.3), 0.6)
		end
		self:report(id, { point }, {}, crates)
		if shot.crate then
			self:crate_mark(point)
		end
	end

	local muzzle = self:clear_muzzle(shot, self:muzzle(muzzle_at))
	local weight = spec.weight
	if spec.fire == "beam" and spec.trigger ~= "charge" then
		-- импульсная винтовка: короткие тонкие фиолетовые вспышки
		local violet = C(0.74, 0.38, 1.0)
		Fx.streak(muzzle, point, violet, 0.07, 0.12)
		Fx.streak(muzzle, point, C(0.96, 0.9, 1.0), 0.025, 0.12)
		Fx.flash(point, 0.13, violet, 0.08)
		Fx.flash(muzzle, 0.1, violet, 0.05)
	elseif spec.fire == "beam" then
		-- рельса: толстый луч, белая сердцевина и искры по всей длине
		local cyan = C(0.3, 0.95, 1.0)
		Fx.streak(muzzle, point, cyan, 0.17, 0.4)
		Fx.streak(muzzle, point, C(0.92, 1.0, 1.0), 0.055, 0.55)
		local way = point - muzzle
		for i = 1, math.min(floor(way.Magnitude * 2), 44) do
			local at = muzzle + way.Unit * (i * 0.5)
			Fx.bit({
				pos = at, vel = V(randf_range(-0.7, 0.7), randf_range(-0.5, 0.7), randf_range(-0.7, 0.7)), gravity = Vector3.zero,
				size = V(0.045, 0.045, 0.045), life = randf_range(0.25, 0.6), shrink = true, colors = { C(0.9, 1, 1), cyan, C(0.1, 0.4, 1) },
			})
		end
		Fx.flash(point, 0.4, cyan, 0.12)
		Fx.flash(muzzle, 0.2, cyan, 0.08)
	else
		-- с глушителем нет вспышки: только тонкий след пули
		if not spec.silenced then
			Fx.flash(muzzle, 0.09 * math.sqrt(weight), C(1, 0.75, 0.25), 0.035)
		end
		Fx.tracer(muzzle, point)
	end
	if id == "revolver" or id == "hunter" then
		if not spec.silenced then
			-- пламя рвётся ещё и вбок, из газоотвода
			local right = self:camera_cframe().RightVector
			for _, side in { -1, 1 } do
				Fx.flash(muzzle + right * (0.1 * side) - forward * 0.03, 0.07, C(1, 0.55, 0.12), 0.05)
			end
		end
		-- пуля такого калибра выбивает из стены сноп крошки
		if not shot.target and not shot.sky then
			Fx.flash(point, 0.13, C(1, 0.7, 0.25), 0.09)
			Fx.smoke(point, -forward)
		end
	end
	if weight > 2 and not spec.silenced and spec.fire ~= "beam" then
		-- тяжёлый ствол: второй язык пламени и дым
		Fx.flash(muzzle + forward * 0.18, 0.08, C(1, 0.95, 0.7), 0.045)
		Fx.smoke(muzzle, forward)
	end

	self:recoil(id, spec)
	if not self:bolt_action(id) and parts.port then
		-- у Kar98k гильза вылетает позже, когда передёргиваешь затвор
		self:eject(if Arsenal.category(id) == "small" then .8 else 1, self.shots % 3 == 1)
	end
	if parts.guns then
		parts.port = port
	end
	self:voice(id, spec)
end

-- Fixed, centered patterns in units of the sight radius. Inner and outer
-- pairs use different widths so the whole rim cannot miss at once.
local P = Vector2.new
local patterns = {
	[8] = { Vector2.zero, P(-.215,.40), P(.215,.40), P(-.442,-.355), P(.442,-.355),
		P(0,-.85), P(-.845,.38), P(.845,.38) },
	[10] = { Vector2.zero, P(-.225,.305), P(.225,.305), P(-.338,-.33), P(.338,-.33),
		P(0,-.81), P(-.546,.68), P(.546,.68), P(-.90,-.25), P(.90,-.25) },
}

function Weapon:shoot_pellets()
	local player = self.player
	local id = self.item.kind
	local view = self:camera_cframe()
	self.aim_info = self:trace(view.LookVector)
	local radius = math.tan(self:pellet_angle())
	local spec = self.specs[id]
	local parts = self.item.parts
	local muzzleAt = parts.muzzle
	if parts.guns then
		self.side = 3-self.side
		self.kicks[self.side] = 1
		muzzleAt = parts.guns[self.side].cf * (parts.muzzles[self.side] - V(parts.gun_x[self.side],0,0))
	end
	local muzzle = self:clear_muzzle(self.aim_info, self:muzzle(muzzleAt))
	local hits, order, points = {}, {}, {}
	local crates, crate_at = {}, nil
	for i,slot in patterns[spec.pellets] do
		local offset = slot * radius
		local direction = (view.LookVector + view.RightVector * offset.X + view.UpVector * offset.Y).Unit
		local shot = if i == 1 then self.aim_info else self:trace(direction, self.aim_info.origin)
		local point = shot.point
		if shot.target then
			local sum = hits[shot.target]
			if not sum then
				sum = { count = 0, heads = 0, bodies = 0, limbs = 0, point = point }
				hits[shot.target] = sum
				table.insert(order, shot.target)
			end
			sum.count += 1
			if shot.zone == "head" then
				sum.heads += 1
			elseif shot.zone == "limb" then
				sum.limbs += 1
			else
				sum.bodies += 1
			end
			Fx.flash(point, 0.07, if self:plated(shot.target) then SHIELD_SPARK else BLOOD, 0.12)
		elseif not shot.sky then
			Fx.flash(point, 0.045, C(1, 0.85, 0.3), 0.5)
		end
		local start = if (point - muzzle):Dot(direction) > 0 then muzzle else shot.origin
		Fx.tracer(start, point)
		table.insert(points, point)
		-- весь залп по ящику это одно попадание
		if shot.crate and not table.find(crates, shot.crate) then
			table.insert(crates, shot.crate)
			crate_at = point
		end
	end
	local report = {}
	for _, target in order do
		local sum = hits[target]
		table.insert(report, { target.id, sum.heads, sum.bodies, sum.limbs, sum.point })
	end
	self:report(id, points, report, crates, self.aim_info.origin)
	if crate_at then
		self:crate_mark(crate_at)
	end
	for _, target in order do
		local sum = hits[target]
		local weight = Rules.hitWeight(spec,sum.heads,sum.bodies,sum.limbs)
		local damage = spec.damage * Gadgets.damage(Gadgets.perk(Config),spec) * weight
			* Arsenal.falloff(id,(sum.point - self.aim_info.origin).Magnitude,spec)
		self:hit(target,round(damage * player.perks:more("damage",Perks.STEP.damage)),sum.heads * 2 >= sum.count,sum.point,true)
	end

	local force = spec.weight / 2.1
	Fx.flash(muzzle, 0.2 * force, C(1, 0.6, 0.15), 0.05)
	Fx.flash(muzzle + view.LookVector * 0.2, 0.13 * force, C(1, 0.95, 0.7), 0.05)
	Fx.smoke(muzzle, view.LookVector)
	if id == "doublebarrel" then
		-- два ствола сразу: пламя с обоих и много дыма
		for _, side in { -1, 1 } do
			Fx.flash(muzzle + view.RightVector * (0.09 * side) + view.LookVector * 0.1, 0.17, C(1, 0.5, 0.1), 0.07)
			Fx.smoke(muzzle + view.RightVector * (0.05 * side), view.LookVector)
		end
	elseif id == "autoshotgun" and self.item.parts.port then
		local out = self:pivot().RightVector * randf_range(1.6, 2.4) + UP * 2.0 + player.body.real * 0.6
		local at = self:gun():world(player:model_world()) * CFrame.new(self.item.parts.port)
		Fx.drop(V(0.05, 0.05, 0.11), at, out, C(0.8, 0.1, 0.08), false, 2.5, self.shell_audio)
	end
	self:recoil(id,spec)
	self.flash = 1
	self.boom_audio.stream = pick(self.boom_sounds)
	self.boom_audio.volume_db = spec.boom_volume or SG_VOLUME
	self.boom_audio.pitch_scale = randf_range(0.95, 1.04) * (spec.boom_pitch or 1)
	self.boom_audio:play()
	if spec.shove then
		player:shotgun_recoil(view.LookVector, spec.shove)
	end
end

-- Огнемёт: короткий конус, достаёт того, на кого смотришь
function Weapon:shoot_flame()
	local player = self.player
	local id = self.item.kind
	local spec = self.specs[id]
	local view = self:camera_cframe()
	local forward = view.LookVector
	local chest = player.body.pos + V(0, 0.4, 0)
	local best, nearest = nil, spec.range * (spec.reach or 1)
	for _, actor in self.bots:targets() do
		local center = actor.pos + V(0, 0.1, 0)
		local distance = (center - chest).Magnitude
		local way = center - view.Position
		if distance < nearest and math.acos(clamp(way.Unit:Dot(forward), -1, 1)) <= rad(spec.cone) + math.atan(0.39 / way.Magnitude)
			and not player.world:raycast(chest, center) then
			best, nearest = actor, distance
		end
	end
	local muzzle = self:muzzle(self.item.parts.muzzle)
	local shot = self:trace(forward)
	local crates = {}
	if shot.crate and shot.distance <= spec.range then
		crates = { shot.crate }
		if self.shots % 4 == 0 then
			self:crate_mark(shot.point)
		end
	end
	if best then
		local point = best.pos + V(0, 0.1, 0)
		self:report(id, { point }, { { best.id, 0, 1, 0, point } }, crates, chest)
		local amount = spec.damage * Arsenal.falloff(id, nearest, spec) * player.perks:more("damage", Perks.STEP.damage)
		self:hit(best, round(amount), false, point, false)
	else
		local reach = math.min((shot.point - muzzle).Magnitude, spec.range)
		self:report(id, { muzzle + forward * reach }, {}, crates)
	end
	self:flames(muzzle, forward, spec.range)
	self.shots += 1
	self.shake = min(self.shake + 0.12, 0.45)
	self.gun_kick = 0.5
	self.player.model:shot(Guns.BODY_KICK[id] or 0.2)
	self.flash = 1
	self:voice(id, spec)
end

function Weapon:flames(from: Vector3, forward: Vector3, range: number)
	local hit = self.player.world:raycast(from, from + forward * range)
	Fx.flames(from, forward, if hit then (hit.position - from).Magnitude else range, self.player.body.real * 0.5)
	if hit and Mathx.randf() < 0.35 then
		Fx.flash(hit.position, 0.22, C(1, 0.4, 0.05), 0.12)
	end
end

-- Катана: замах, а попадание чуть позже, когда клинок доходит
function Weapon:shoot_melee()
	local id = self.item.kind
	self.swing_i = self.swing_i % 3 + 1
	self.swing = { i = self.swing_i, t = 0, hit = false }
	self.trail = nil
	self.roll = if self.swing_i == 2 then -1.4 elseif self.swing_i == 1 then 1.4 else 0
	self.cam_kick += V(if self.swing_i == 3 then -1.2 else 0.3, 0, self.roll)
	self:voice(id, self.specs[id], 0.95 + self.swing_i * 0.05)
end

function Weapon:melee_hit()
	local player = self.player
	local id = self.item.kind
	local spec = self.specs[id]
	local view = self:camera_cframe()
	local chest = player.body.pos + V(0, 0.35, 0)
	local ahead = Mathx.normalized(Mathx.flat(view.LookVector))
	local hits, list = {}, {}
	local reach=Gadgets.meleeReach(Gadgets.perk(Config),spec.range)
	for _, actor in self.bots:targets() do
		local center=Arena.blade(chest,view.LookVector,actor.pos,reach,player.world)
  if center then
			table.insert(hits, actor)
			table.insert(list, { actor.id, center })
		end
	end
	local crates, points = {}, {}
	local wall = player.world:raycast(chest, chest + view.LookVector * reach)
	if wall then
		if wall.box.crate then
			crates, points = { wall.box.crate }, { wall.position }
			self:crate_mark(wall.position)
		elseif #hits == 0 then
			Fx.flash(wall.position, 0.09, C(1, 0.9, 0.5), 0.08)
		end
	end
	if self.on_melee and (#list > 0 or #crates > 0) then
		self.on_melee(id, list, points, crates)
	end
	local baseDamage = spec.damage * player.perks:more("damage", Perks.STEP.damage)
	if #hits > 0 then
		self.blade_audio:play()
	end
	for _, actor in hits do
		local point = actor.pos + V(0, 0.25, 0)
		local amount = round(baseDamage * Arsenal.falloff(id, (actor.pos - chest).Magnitude, spec))
		self:hit(actor, amount, false, point, true)
		Fx.flash(point, 0.16, if self:plated(actor) then SHIELD_SPARK else BLOOD, 0.12)
		self.shake = min(self.shake + 0.9, 2.0)
		self.punch = 1.6
	end
end

-- След клинка, пока идёт удар
function Weapon:pose_trail()
	local parts = self.item.parts
	self.trail = if self.swing then Stance.trail(parts, self:gun():world(self.player:model_world()), self.swing, self.trail)
		else nil
end

-- Ракета, граната, стрела, болт: летят сами, о попадании узнаём из Projectiles
function Weapon:shoot_projectile()
	local id = self.item.kind
	local spec = self.specs[id]
	local shot = self:trace(self:aim_forward())
	local muzzle = self:clear_muzzle(shot, self:muzzle(self.item.parts.muzzle))
	local way = shot.point - muzzle
	local direction = if way.Magnitude > 0.001 then way.Unit else self:aim_forward()
	if spec.fuse or id == "launcher" then
		direction = (direction + V(0, if spec.fuse then .245 else .055, 0)).Unit
	end
	local speed = spec.speed
	if spec.min_speed then
		speed = lerp(spec.min_speed, spec.speed, self.draw ^ 1.25)
	end
	local velocity = direction * speed
	if self.projectiles then
		local pid = self.projectiles:fire(id, muzzle, velocity)
		if pid and self.on_launch then
			self.on_launch(id, pid, muzzle, velocity)
		end
	end

	if id == "launcher" then
		Fx.flash(muzzle, 0.13, C(1, 0.75, 0.3), 0.05)
		Fx.smoke(muzzle, direction)
		self.drum_goal += TAU / 6
	end
	self:recoil(id, spec)
	self:voice(id, spec, if id == "bow" then 0.85 + 0.3 * self.draw else 1)
end

-- Свой снаряд долетел: серверу сообщить, самому сразу показать попадание
function Weapon:projectile_hit(projectile, point: Vector3, actor, zone: string?, crate)
	local player = self.player
	local spec = projectile.spec
	if self.on_impact and not spec.fuse then
		self.on_impact(projectile.pid, point, if actor then actor.id else 0, zone or "body", crate or 0)
	end
	local boost = player.perks:more("damage", Perks.STEP.damage)
	boost *= Arsenal.falloff(projectile.kind, (point - projectile.origin).Magnitude, spec)
	if spec.radius then
		boost *= Gadgets.damage(Gadgets.perk(Config),spec)
		-- кого накрыло взрывом
		for _, target in self.bots:targets() do
			local center = target.pos + V(0, 0.1, 0)
			local distance = if target == actor then 0 else (center - point).Magnitude
			if distance <= spec.radius and (target == actor or not player.world:raycast(point, center)) then
				local amount = if target == actor and spec.direct then spec.direct else Rules.blast(spec.damage, distance, spec.radius)
				self:hit(target, round(amount * boost), false, center, true)
			end
		end
	elseif actor then
		local amount = Rules.arrow(projectile.speed, spec) * ZONE_DAMAGE[zone or "body"] * boost
		self:hit(actor, round(amount), zone == "head", point, amount >= 60)
		Fx.flash(point, 0.09, if self:plated(actor) then SHIELD_SPARK else BLOOD, 0.12)
	elseif crate then
		self:crate_mark(point)
	end
end

-- Взрыв рядом: трясёт и подбрасывает, свой или чужой толчок
function Weapon:blast_felt(at: Vector3, radius: number, own: boolean)
	local player = self.player
	if player.dead then
		return
	end
	local center = player.body.pos
	local distance = (center - at).Magnitude
	local near = 1 - clamp(distance / (radius * 3.5), 0, 1)
	if near > 0 then
		self.shake = min(self.shake + 2.6 * near, 3.0)
		self.cam_kick += V(2.5 * near, randf_range(-1.5, 1.5) * near, randf_range(-2.5, 2.5) * near)
	end
	-- ракетный прыжок: свой взрыв под ногами подбрасывает сразу, чужой толчок присылает сервер
	if own and distance <= radius and not player.world:raycast(at, center) then
		player:push(Rules.push(at, center, radius))
	end
end

-- Урон, нарастающий звук и разлёт при смерти
function Weapon:confirmed_kill(pos, gun, point, heavy)
	if heavy == nil then heavy = Arsenal.is_heavy(gun) end
	self.combo_left = 0
	self.hit_kill, self.hit_time = true, 0.25
	self.kill_audio.stream = pick(self.kill_sounds)
	self.kill_audio.pitch_scale = if heavy then randf_range(0.82, 0.9) else randf_range(0.92, 1.05)
	self.kill_audio:play()
	if pos then self:burst(pos, point or pos + V(0, 0.45, 0), if heavy then GIBS * 2 else GIBS, if heavy then 1.7 else 1.0) end
end

function Weapon:hit(target, damage: number, head: boolean, point: Vector3, heavy: boolean)
	if target.hp <= 0 then
		return
	end
	if target.guards and target:guards(self.player.body.pos) then
		local stopped = math.min(target.guard, damage)
		target.guard -= stopped
		target.hold = 0.45
		damage -= stopped
		if target.guard <= 0 then
			self.break_audio.pitch_scale = 0.8
			self.break_audio:play()
			self:shatter(point)
		else
			self.shield_audio.pitch_scale = 0.75
			self.shield_audio:play()
		end
		if damage <= 0 then
			self.hit_head, self.hit_shield, self.hit_kill, self.hit_time = false, true, false, 0.12
			return
		end
	end
	local had_shield = target.shield > 0
	if target.dummy then
  local dealt = min(target.hp, damage)
  local hud=self.player.rangeHud
  if hud then
   local now=os.clock()
   local r=hud.practice
   if not r or r.id~=target.id or r.kind~=self.item.kind or r.ttk or now-r.last>5 then
    r={id=target.id,kind=self.item.kind,start=now,amount=0}
    hud.practice=r
   end
   r.last=now r.amount+=dealt
   r.distance=(target.pos-self.player.body.pos).Magnitude
   r.dps=r.amount/math.max(self:spec().delay,now-r.start+self:spec().delay)
   if target.hp<=damage then r.ttk=now-r.start end
  end
  target:take_damage(damage)
  if self.player.rangeHud then
   self.player.rangeHud:damageNumber(target.id, target.pos, 0, dealt, head)
   self.player.rangeHud:say((if head then "HEAD   " else "HIT   ")..math.round(damage).." DMG")
   if target.hp==0 then
    self.player.rangeHud:kill_confirm("Training dummy",head)
    if self.player.utility.request and Gadgets.perk(Config)=="chain" then
     self.player.utility.request("chain",self.item.kind)
    end
    local paint=Skins.gun(self.item.kind)
    if (Config.values.killFx or 0)>0 then require(script.Parent.Finishers).world(target.pos,Config.values.killFx)
    elseif paint and paint.effect then require(script.Parent.EliminationFx)(paint.effect,target.pos,true)
    elseif (self.item.kind=="revolver" or self.item.kind=="hunter") and Config.values.volt then require(script.Parent.Finishers).world(target.pos,"volt") end
   end
  end
 else target:take_damage(damage) end
	local broke = had_shield and target.shield <= 0
	self.combo = if self.combo_left > 0 and target == self.combo_target then self.combo + 1 else 0
	self.combo_left = COMBO_TIME
	self.combo_target = target
	self.hit_head = head
	self.hit_shield = had_shield
	self.hit_kill = target.hp <= 0
	self.hit_time = if self.hit_kill or broke then 0.3 else 0.12
	local rise = min(self.combo, 6)
	if broke then
		self.crack = .42
		self.break_audio.pitch_scale = randf_range(0.95, 1.05)
		self.break_audio:play()
		self:shatter(point)
	end
	if self.hit_kill then
		self:confirmed_kill(target.pos, self.item.kind, point, heavy)
	elseif broke then
		-- крак слышно сам по себе
	elseif had_shield then
		self.shield_audio.pitch_scale = (if heavy then 0.82 else 1) * (1 + rise * 0.05) * (if head then 1.12 else 1)
		self.shield_audio:play()
	elseif head or heavy then
		self.head_audio.stream = pick(self.head_sounds)
		self.head_audio.pitch_scale = if heavy then (if head then 1.0 else 0.8) else 1 + rise * 0.13
		self.head_audio.volume_db = if heavy then -3 else -5 + rise * 0.8
		self.head_audio:play()
	else
		self.hit_audio.pitch_scale = 1 + rise * 0.1
		self.hit_audio:play()
	end
end

-- Осколки щита
function Weapon:shatter(point: Vector3)
	for _ = 1, 30 do
		local size = V(randf_range(0.07, 0.17), randf_range(0.07, 0.17), 0.02)
		local from = point + V(randf_range(-0.4, 0.4), randf_range(-0.6, 0.45), randf_range(-0.4, 0.4))
		local velocity = V(randf_range(-3.5, 3.5), randf_range(0.5, 5.0), randf_range(-3.5, 3.5))
		local color = C(randf_range(0.2, 0.55), randf_range(0.65, 0.95), 1.0)
		Fx.drop(size, CFrame.new(from), velocity, color, true, randf_range(0.6, 1.1))
	end
end

-- Красные куски из мишени
function Weapon:burst(at: Vector3, point: Vector3, count: number, force: number)
	local away = Mathx.normalized(Mathx.flat(point - self.player.body.pos))
	for _ = 1, count do
		local size = randf_range(0.06, 0.15)
		local from = at + V(randf_range(-0.2, 0.2), randf_range(-0.2, 0.9), randf_range(-0.2, 0.2))
		local velocity = away * randf_range(0.5, 4.0) * force + V(randf_range(-2.5, 2.5), randf_range(1.5, 6.0), randf_range(-2.5, 2.5))
		local color = C(randf_range(0.35, 0.75), 0.03, 0.03)
		Fx.drop(V(size, size, size), CFrame.new(from), velocity, color, false, randf_range(2.0, 3.0))
	end
end

-- Свет от дула, раз в кадр
function Weapon:render_lamp()
	local kind = self.item.kind
	local group = if kind == "potion" or kind == "shotgun" then kind else "rifle"
	for name, lamp in self.lamps do
		if name == group and self.lamp_energy > 0.01 and not self.player.dead then
			lamp(self:muzzle(self.item.parts.muzzle or Vector3.zero), self.lamp_energy)
		else
			lamp(nil, 0)
		end
	end
end

return Weapon
