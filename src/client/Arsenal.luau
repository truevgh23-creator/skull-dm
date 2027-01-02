-- Всё оружие: уровни открытия, числа боя и подписи для меню. Читают и клиент, и сервер
local Rules = require(script.Parent.Rules)

local Arsenal = {}

-- Группы для меню и стены в оружейной
Arsenal.CATEGORIES = {
	{ id = "rifles", title = "RIFLES", list = { "rifle", "ak", "burst", "badger", "val" } },
	{ id = "small", title = "SMG", list = { "smg", "vector", "uzis", "mp7", "mp5" } },
	{ id = "pistols", title = "PISTOLS", list = { "revolver", "hunter", "fiveseven" } },
	{ id = "shotguns", title = "SHOTGUNS", list = { "shotgun", "doublebarrel", "autoshotgun", "duals" } },
	{ id = "machine", title = "MACHINE GUNS", list = { "lmg", "minigun" } },
	{ id = "heavy", title = "HEAVY", list = { "launcher", "rpg", "flamethrower" } },
	{ id = "special", title = "SPECIAL", list = { "bow", "crossbow", "katana" } },
	{ id = "marksman", title = "MARKSMAN", list = { "sniper", "awp", "fal", "railgun" } },
}
-- порядок в лодауте и магазине
Arsenal.ORDER = {}
for _, group in Arsenal.CATEGORIES do
	for _, id in group.list do
		table.insert(Arsenal.ORDER, id)
	end
end
-- третья ячейка только под тяжёлое: патронов на одну жизнь в обрез
Arsenal.HEAVY = { "launcher", "rpg", "flamethrower" }
Arsenal.DEFAULT_LOADOUT = { "rifle", "shotgun", "launcher" }

function Arsenal.is_heavy(id: string): boolean
	return table.find(Arsenal.HEAVY, id) ~= nil
end

-- встанет ли оружие в эту ячейку
function Arsenal.fits(slot: number, id: string): boolean
	return (slot == 1 or slot == 2 or slot == 3) and Arsenal.valid(id) and Arsenal.is_heavy(id) == (slot == 3)
end

-- любой сохранённый набор к трём ячейкам: чужое для ячейки заменяется обычным
function Arsenal.loadout(saved): { string }
	local out = table.clone(Arsenal.DEFAULT_LOADOUT)
	if type(saved) ~= "table" then
		return out
	end
	-- раньше тяжёлое стояло в первых двух: переезжает в третью
	for i = 1, 2 do
		if Arsenal.valid(saved[i]) and Arsenal.is_heavy(saved[i]) then
			out[3] = saved[i]
		end
	end
	for slot = 1, 3 do
		if Arsenal.fits(slot, saved[slot]) then
			out[slot] = saved[slot]
		end
	end
	if out[1] == out[2] then
		out[2] = if out[1] == "shotgun" then "rifle" else "shotgun"
	end
	return out
end

function Arsenal.category(id: string): string
	for _, group in Arsenal.CATEGORIES do
		if table.find(group.list, id) then
			return group.id
		end
	end
	return "rifles"
end

-- full и half: до скольки метров полный урон и где он падает до floor. burst: запас выстрелов для сети.
-- move и aim_move: во сколько раз с этим оружием медленнее бег (и бег в прицеле). hip: разброс от бедра,
-- градусы. fov: приближение в прицеле. weight: сила вспышки, тряски и толчка камеры.
-- fire: чем стреляет (bullet, pellets, beam, flame, projectile, melee). trigger: как нажимается курок
-- (burst: очередь, spin: раскрутка, charge: накопить и само выстрелит, draw: натянуть и отпустить)
Arsenal.GUNS = {
	rifle = {
		title = "Assault Rifle", unlockLevel = 1, about = "Steady recoil. Reliable at medium range.",
		shot_shake = 1, ads_shake = 2.4,
		damage = Rules.RIFLE_DAMAGE, delay = Rules.RIFLE_DELAY, mag = 30, mag_bonus = 15, reload = 1.6, auto = true,
		kick = 1.3, full = 30, half = 80, floor = 0.86, burst = 6, equip = 0.35, ads = 0.22,
		move = 1.0, aim_move = 0.82, hip = 3.15, fov = 50, weight = 1.0,
		color = Color3.new(0.25, 0.55, 0.95),
	},
	ak = {
		title = "AKM", unlockLevel = 4, about = "Heavy rounds. Control the recoil.",
		shot_shake = 1, ads_shake = 2.1,
		damage = 25, delay = 0.118, mag = 30, mag_bonus = 10, reload = 2.0, auto = true,
		kick = 1.3, full = 32, half = 82, floor = 0.86, burst = 6, equip = 0.4, ads = 0.26,
		move = 0.97, aim_move = 0.78, hip = 3.75, fov = 50, weight = 1.6,
		color = Color3.new(1.0, 0.45, 0.15),
	},
	burst = {
		title = "Burst Rifle", unlockLevel = 7, about = "Three rounds per click. Aim between bursts.",
		shot_shake = 1, ads_shake = 2.6,
		damage = 25, delay = 0.135, mag = 30, mag_bonus = 12, reload = 1.7, auto = false, trigger = "burst",
		shots_per_burst = 3, burst_gap = 0.062, burst_pause = 0.28,
		kick = 1.4, full = 34, half = 85, floor = 0.88, burst = 6, equip = 0.35, ads = 0.2,
		move = 1.0, aim_move = 0.85, hip = 2.85, fov = 48, weight = 0.9,
		color = Color3.new(0.2, 0.75, 0.95),
	},
	sniper = {
		title = "Kar98k", unlockLevel = 9, about = "Bolt action, iron sights. Aim for the head.",
		shot_shake = 1.23, ads_shake = 2.25,
		damage = 94, delay = 1.15, mag = 5, mag_bonus = 1, reload = 2.7, auto = false,
		kick = 1.0, recover = 0.8, full = 56, half = 112, floor = 0.94, burst = 1,
		equip = 0.55, ads = 0.36, move = 0.95, aim_move = 0.65, hip = 3.85, fov = 42, weight = 2.8,
		color = Color3.new(1.0, 0.7, 0.1),
	},
	railgun = {
		title = "Railgun", unlockLevel = 28, about = "High energy beam with a long reload.",
		damage = 180, delay = 1.0, mag = 1, mag_bonus = 0, reload = 3.2, auto = true, fire = "beam",
		trigger = "charge", charge = 0.7, kick = 1.0, recover = 0.85, full = 200, half = 200, floor = 1.0, burst = 1,
		equip = 0.6, ads = 0.3, move = 0.92, aim_move = 0.65, hip = 3.0, fov = 40, weight = 3.2,
		color = Color3.new(0.3, 0.95, 1.0),
	},
	smg = {
		title = "SMG", unlockLevel = 2, about = "Drum-fed .45. Hits hard and reaches further.",
		shot_shake = 1.15, ads_shake = 2.9,
		damage = 21, delay = 0.085, mag = 30, mag_bonus = 10, reload = 1.8, auto = true,
		kick = 1.15, full = 24, half = 66, floor = 0.8, burst = 8, equip = 0.32, ads = 0.2,
		move = 1.0, aim_move = 0.85, hip = 3.0, fov = 56, weight = 0.9, voice_of = "mp5",
		color = Color3.new(0.3, 0.9, 0.35),
	},
	vector = {
		title = "Vector", unlockLevel = 20, about = "Twenty rounds. Make every shot count.",
		shot_shake = 1.2, ads_shake = 3.2,
		damage = 10, delay = 0.042 / 1.10, mag = 20, mag_bonus = 10, reload = 1.35, auto = true,
		kick = 1.4, full = 18, half = 58, floor = 0.8, burst = 10, equip = 0.24, ads = 0.14,
		move = 1.11, aim_move = 0.93, hip = 3.0, fov = 58, weight = 0.45,
		color = Color3.new(0.85, 0.3, 1.0),
	},
	revolver = {
		title = "Deagle", unlockLevel = 8, about = "Big-bore semi-auto. Devastating headshots.",
		damage = 46, delay = 0.32, mag = 5, mag_bonus = 0, reload = 2.1, auto = false,
		kick = 1.55, recover = 0.75, full = 26, half = 78, floor = 0.84, burst = 2, equip = 0.28, ads = 0.22,
		move = 1.03, aim_move = 0.88, hip = 3.8, fov = 52, weight = 3.0,
		color = Color3.new(0.72, 0.38, 1.0),
	},
	-- одинарное действие: после каждого выстрела курок взводят рукой (анимация укладывается в delay)
	hunter = {
		title = "Long Hunter", unlockLevel = 8, about = "Single action. Cock the hammer, land the shot.",
		damage = 62, delay = 0.55, mag = 5, mag_bonus = 0, reload = 2.1, auto = false,
		kick = 1.9, recover = 0.8, full = 45, half = 105, floor = 0.85, burst = 2, equip = 0.38, ads = 0.3,
		move = 0.97, aim_move = 0.88, hip = 3.8, fov = 42, weight = 3.0, pattern = "revolver",
		color = Color3.new(0.72, 0.38, 1.0),
	},
	duals = {
		title = "Twin Sawed-Offs", unlockLevel = 13, about = "Four shells. Alternate hands, then toss both guns.",
		damage = 12, pellets = 8, delay = .24, mag = 4, mag_bonus = 0, reload = 1.9, auto = false, akimbo = true,
		fire = "pellets", pellet_spread = 5.2, pellet_spread_aim = 3.1, pellet_kick = 2.4, range_scale = .8,
		shot_shake = 1, ads_shake = 1.6, boom_pitch = 1.1, boom_volume = -14,
		kick = 1, full = 6, half = 35, floor = 0.7, burst = 3, equip = .3, ads = .18,
		move = 1.1, aim_move = .92, hip = 0, fov = 60, weight = 1.35,
		color = Color3.new(1,.85,.3),
	},
	awp = {
		title = "AWP", unlockLevel = 26, about = "Heavy bolt action. Built-in 5x optic.",
		damage = 150, delay = 1.38, mag = 5, mag_bonus = 0, reload = 3, auto = false, zoom = 5,
		kick = 1.26, recover = .85, full = 62, half = 115, floor = 0.95, burst = 1, equip = .6, ads = .43,
		move = .89, aim_move = .56, hip = 5, fov = 18, weight = 3.2, color = Color3.new(.62,.77,.29),
	},
	badger = {
		title = "Honey Badger", unlockLevel = 18, about = "Suppressed. Hard hits and a steep climb.",
		damage = 30, delay = .115, mag = 20, mag_bonus = 6, reload = 1.92, auto = true, suppressed = true,
		kick = 2.15, full = 24, half = 70, floor = 0.83, burst = 6, equip = .34, ads = .22,
		move = 1.02, aim_move = .84, hip = 3.5, fov = 50, weight = 1.65, color = Color3.new(.85,.71,.47),
	},
	val = {
		title = "AS VAL", unlockLevel = 16, about = "Quiet, light rounds. 1,000 RPM.",
		damage = 14, delay = .06, mag = 20, mag_bonus = 7, reload = 1.8, auto = true, suppressed = true,
		kick = 1.16, full = 22, half = 66, floor = 0.82, burst = 9, equip = .32, ads = .19,
		move = 1.04, aim_move = .86, hip = 3, fov = 52, weight = .7, color = Color3.new(.58,.68,.62),
	},
	mp7 = {
		title = "MP7", unlockLevel = 10, about = "Sprint one-handed. High mobility and balanced firepower.",
		damage = 16, delay = .07, mag = 30, mag_bonus = 10, reload = 1.48, auto = true,
		kick = 1.3, full = 19, half = 65, floor = 0.81, burst = 7, equip = .21, ads = .15,
		move = 1.23, aim_move = .95, hip = 3.2, fov = 58, weight = .6, color = Color3.new(.27,.86,.96),
	},
	fiveseven = {
		title = "Five-seveN", unlockLevel = 3, about = "Five headshots through full shields at close range.",
		damage = 27, delay = .16, mag = 10, mag_bonus = 0, reload = 1.42, auto = false,
		kick = 1, recover = .7, full = 24, half = 70, floor = 0.82, burst = 3, equip = .23, ads = .16,
		move = 1, aim_move = .9, hip = 2.7, fov = 55, weight = .88, color = Color3.new(.45,.64,.92),
	},
	fal = {
		title = "FN FAL", unlockLevel = 14, about = "Semi-auto battle rifle. Pace your shots at range.",
		damage = 48, delay = .225, mag = 20, mag_bonus = 5, reload = 2.25, auto = false,
		kick = 1.3, recover = .64, full = 46, half = 102, floor = 0.92, burst = 3, equip = .42, ads = .28,
		move = .95, aim_move = .75, hip = 4, fov = 45, weight = 1.86, color = Color3.new(.81,.51,.31),
	},
	mp5 = {
		title = "MP5", unlockLevel = 6, about = "Low recoil. Accurate on the move.",
		damage = 19, delay = .08, mag = 30, mag_bonus = 10, reload = 1.7, auto = true,
		kick = .92, full = 20, half = 66, floor = 0.82, burst = 7, equip = .28, ads = .17,
		move = 1.08, aim_move = .91, hip = 2.45, fov = 56, weight = .7, color = Color3.new(.45,.81,.72),
	},
	uzis = {
		title = "Dual Uzis", unlockLevel = 19, about = "Twin streams of lead. Get close.",
		shot_shake = 1.42, ads_shake = 3.6,
		damage = 9, delay = 0.034, mag = 64, mag_bonus = 20, reload = 2.3, auto = true, akimbo = true,
		kick = 1.2, full = 15, half = 55, floor = 0.78, burst = 12, equip = 0.3, ads = 0.16,
		move = 1.12, aim_move = 0.95, hip = 4.4, fov = 62, weight = 0.55,
		color = Color3.new(1.0, 0.35, 0.6),
	},
	shotgun = {
		title = "SPAS-12", unlockLevel = 1, about = "Tight spread. Most effective up close.",
		shot_shake = 1.24, ads_shake = 2.35,
		damage = Rules.SG_PELLET_DAMAGE, pellets = Rules.SG_PELLETS, delay = Rules.SG_DELAY, mag = 5, mag_bonus = 2,
		reload = 3.0, auto = true, full = 8, half = 42, floor = 0.73, burst = 2,
		fire = "pellets", pellet_spread = 4.2, pellet_spread_aim = 1.7, pellet_kick = 4.5, shells = true,
		ads = 0.2, equip = 0.4, move = 0.97, aim_move = 0.85, hip = 0, fov = 50, weight = 2.1,
		color = Color3.new(1.0, 0.65, 0.1),
	},
	doublebarrel = {
		title = "Double Barrel", unlockLevel = 21, about = "Shoot behind you mid-slide to boost forward.",
		shot_shake = 1.3, ads_shake = 2.55,
		damage = 15, pellets = 10, delay = 0.22, mag = 2, mag_bonus = 0, reload = 2.8, auto = false, range_scale = 1.15,
		full = 8, half = 44, floor = 0.74, burst = 2, kick = 1.0,
		fire = "pellets", pellet_spread = 4.8, pellet_spread_aim = 2.2, pellet_kick = 6.5, shove = 5.95, boom_pitch = 0.82, boom_volume = -11,
		ads = 0.2, equip = 0.38, move = 1.0, aim_move = 0.85, hip = 0, fov = 52, weight = 3.0,
		color = Color3.new(0.95, 0.5, 0.2),
	},
	autoshotgun = {
		title = "AA-12", unlockLevel = 22, about = "Hold the trigger. Everything in front of you goes.",
		shot_shake = 1.15, ads_shake = 1.15,
		damage = 9, pellets = 8, delay = 0.34 / 1.15, mag = 10, mag_bonus = 4, reload = 2.4, auto = true, range_scale = 0.9,
		full = 7, half = 39, floor = 0.72, burst = 2, kick = 1.0,
		fire = "pellets", pellet_spread = 4.6, pellet_spread_aim = 2.4, pellet_kick = 1.9, boom_pitch = 1.18, boom_volume = -15,
		ads = 0.24, equip = 0.45, move = 0.94, aim_move = 0.8, hip = 0, fov = 52, weight = 1.7,
		color = Color3.new(0.9, 0.25, 0.2),
	},
	lmg = {
		title = "LMG", unlockLevel = 12, about = "75 rounds. Heavy: kicks hard, then sways.",
		shot_shake = 1.25, ads_shake = 2.6, ads_spread = 0.23,
		damage = 20, delay = 0.085, mag = 75, mag_bonus = 25, reload = 3.6, auto = true,
		kick = 1.25, full = 32, half = 88, floor = 0.87, burst = 6, equip = 0.65, ads = 0.42,
		move = 0.86, aim_move = 0.55, hip = 5.5, fov = 52, weight = 1.35,
		color = Color3.new(0.72, 0.38, 1.0),
	},
	minigun = {
		title = "Minigun", unlockLevel = 30, about = "Spin it up and nothing survives. Aim to raise its shield.",
		shot_shake = 1.45, ads_shake = 3.6, ads_spread = 0.38,
		damage = 10, delay = 0.033, mag = 200, mag_bonus = 60, reload = 5.0, auto = true, trigger = "spin", spin = 0.65,
		kick = 1.3, full = 24, half = 78, floor = 0.83, burst = 14, equip = 0.8, ads = 0.35, shield = true,
		move = 0.74, aim_move = 0.7, hip = 3.2, fov = 56, weight = 0.8,
		color = Color3.new(1.0, 0.25, 0.15),
	},
	-- Retain the saved slot key for ownership, mastery and finishes.
	rpg = {
		title = "C4", unlockLevel = 24, about = "Throw a heavy sticky pack. Detonates 1.25s after landing. Three per life.",
		damage = 132, delay = 1.05, mag = 1, mag_bonus = 0, total = 3, reload = 1.65, auto = false, fire = "projectile",
		speed = 16, gravity = 22, radius = 4.6, life = 2.4, fuse = 1.25, kick = 0.18, recover = 0.65,
		full = 10, half = 16, floor = 0.9, burst = 1, equip = 0.44, ads = 0.24, move = 0.95, aim_move = 0.8, hip = 0, fov = 66, weight = 1.6,
		color = Color3.new(1, .52, .14),

	},
	launcher = {
		title = "Grenade Launcher", unlockLevel = 1, about = "Six bouncing grenades a life.",
		damage = 96, delay = 0.55, mag = 6, mag_bonus = 0, total = 6, reload = 3.0, auto = true, fire = "projectile",
		speed = 23, gravity = 17, radius = 3.6, life = 1.7, bounce = true, kick = 1.0, recover = 0.8,
		full = 24, half = 65, floor = 0.89, burst = 2, equip = 0.55, ads = 0.28, move = 0.92, aim_move = 0.7,
		hip = 2.0, fov = 54, weight = 2.4,
		color = Color3.new(0.4, 0.8, 0.45),
	},
	flamethrower = {
		title = "Flamethrower", unlockLevel = 17, about = "Short, focused jet. Strongest within 3.5 m.",
		damage = 8, delay = 0.075, mag = 40, mag_bonus = 0, total = 40, reload = 3.0, auto = true, fire = "flame", range = 7.5, cone = 8.5,
		kick = 1.0, full = 3.5, half = 7.5, floor = 0.8, burst = 6, equip = 0.5, ads = 0.3, move = 0.95, aim_move = 0.9,

		hip = 0, fov = 62, weight = 0.35,
		color = Color3.new(1.0, 0.55, 0.1),
	},
	bow = {
		title = "Bow", unlockLevel = 5, about = "Hold to draw, release to loose. Full draw deals maximum damage.",
		damage = 92, min_damage = 35, delay = 0.45, mag = 1, mag_bonus = 0, reload = 0.45, auto = true,
		fire = "projectile", trigger = "draw", draw = 0.73, min_speed = 25, speed = 108, gravity = 18, drag = .035, life = 3.0,
		kick = 1.0, full = 34, half = 88, floor = 0.88, burst = 2, equip = 0.3, ads = 0.2, move = 1.08,
		aim_move = 0.8, hip = 0.8, fov = 54, weight = 0.8,
		color = Color3.new(0.95, 0.75, 0.35),
	},
	crossbow = {
		title = "Crossbow", unlockLevel = 11, about = "Silent bolt. Aim for the head.",
		damage = 83, delay = 0.5, mag = 1, mag_bonus = 1, reload = 1.45, auto = false, fire = "projectile",
		speed = 66, gravity = 9.81, drag = .067, life = 3.0, kick = 1.0, recover = 0.8, full = 38, half = 90, floor = 0.9, burst = 1,
		equip = 0.45, ads = 0.24, move = 1.0, aim_move = 0.75, hip = 1.5, fov = 46, weight = 1.3,
		color = Color3.new(0.6, 0.9, 0.55),
	},
	katana = {
		title = "Katana", unlockLevel = 15, about = "Fast strikes. Aim button to dash.",
		damage = 74, delay = 0.42, mag = 1, mag_bonus = 0, reload = 0.1, auto = true, fire = "melee", range = 2.6,
		kick = 1.0, full = 1.7, half = 2.6, floor = 0.94, burst = 2, equip = 0.25, ads = 0.2, move = 1.2, aim_move = 1.0,
		hip = 0, fov = 75, weight = 1.4,
		color = Color3.new(1.0, 0.2, 0.25),
	},
}

-- Звук выстрела: какой (ключ в Sounds), громкость, разброс высоты и подмешанный бас дробовика
Arsenal.VOICES = {
	rifle = { sound = "rifle", -8, 0.93, 1.07 },
	pulse = { sound = "rail", -15, 1.55, 1.7 },
	smg = { sound = "smg", -9, 0.94, 1.08 },
	lmg = { sound = "lmg", -12, 0.93, 1.04 },
	revolver = { sound = "deagle", -8, 0.96, 1.03 },
	hunter = { sound = "deagle", -8, 0.96, 1.03 },
	sniper = { sound = "kar", -9, 0.97, 1.02 },
	ak = { sound = "ak", -8, 0.95, 1.05 },
	burst = { sound = "burst", -9, 0.97, 1.05 },
	vector = { sound = "vector", -10, 0.94, 1.08 },
	fiveseven = { sound = "pistol", -8, .97, 1.08 },
	awp = { sound = "kar", -6, .75, .81 },
	badger = { sound = "ak", -10, .81, .88 },
	val = { sound = "vector", -11, .83, .92 },
	mp7 = { sound = "uzi", -10, 1, 1.09 },
	mp5 = { sound = "smg", -9, .88, .96 },
	fal = { sound = "ak", -8, .72, .79 },
	uzis = { sound = "uzi", -10, 0.92, 1.1 },
	minigun = { sound = "minigun", -11, 0.94, 1.06 },
	railgun = { sound = "rail", -6, 0.97, 1.03 },
	flamethrower = { sound = "flame", -12, 0.9, 1.1 },
	rpg = { sound = "whoosh", -4, 0.74, 0.85 },
	launcher = { sound = "thump", -7, 0.95, 1.05 },
	bow = { sound = "bow", -7, 0.95, 1.08 },
	crossbow = { sound = "crossbow", -7, 0.96, 1.06 },
	katana = { sound = "swing", -8, 0.9, 1.12 },
}

-- Поток звука выстрела этого оружия. У винтовки прежний, у остальных свой
function Arsenal.shot_sound(sounds, id: string)
	local voice = Arsenal.VOICES[id]
	if not voice or voice.sound == "rifle" then
		return sounds.shot(0.22, 1.1, 120.0, 0.8, 24.0)
	end
	return sounds[voice.sound]()
end

function Arsenal.valid(id): boolean
	return type(id) == "string" and Arsenal.GUNS[id] ~= nil
end

-- Насколько слабеет пуля с расстоянием
function Arsenal.falloff(id: string, distance: number, spec): number
	local gun = spec or Arsenal.GUNS[id]
	if gun.pellets then distance /= (gun.reach or 1) end
	local t = math.clamp((distance - gun.full) / math.max(.001, gun.half - gun.full), 0, 1)
	return 1 - (1 - gun.floor) * t * t * (3 - 2 * t)
end

-- Полоски в меню: урон, темп, магазин, дальность (0..1)
function Arsenal.stats(id: string, spec)
	local gun = spec or Arsenal.GUNS[id]
	local per_shot = gun.damage * (gun.pellets or 1)
	return {
		{ "Damage", math.clamp(per_shot / 170, 0.06, 1) },
		{ "Fire rate", math.clamp(0.06 / gun.delay + 0.04, 0.06, 1) },
		{ "Magazine", math.clamp(gun.mag / 115, 0.04, 1) },
		{ "Range", math.clamp(if gun.fire == "pellets" then 0.12 else gun.half / 100 * (0.4 + 0.6 * gun.floor), 0.06, 1) },
		{ "Aim speed", math.clamp(1 - (gun.ads - 0.1) / 0.5, 0.06, 1) },
		{ "Mobility", math.clamp((gun.move - 0.8) / 0.32, 0.06, 1) },
	}
end

function Arsenal.arrowStep(pos,velocity,spec,dt)
 local terminal=Vector3.new(0,-spec.gravity/spec.drag,0)
 local rel=velocity-terminal
 local decay=math.exp(-spec.drag*dt)
 return pos+terminal*dt+rel*((1-decay)/spec.drag),terminal+rel*decay
end
return Arsenal
