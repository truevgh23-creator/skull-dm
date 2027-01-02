-- Обвесы: пять мест на стволе, у каждого обвеса есть плюс и минус. Читают и клиент, и сервер
local Arsenal = require(script.Parent.Arsenal)

local Mods = {}

Mods.SLOTS = {
	-- конверсия меняет ствол целиком: вид, режим огня, урон
	{ id = "kit", title = "Conversion" },
	{ id = "sight", title = "Optic" },
	{ id = "muzzle", title = "Muzzle" },
	{ id = "mag", title = "Magazine" },
	{ id = "grip", title = "Underbarrel" },
	{ id = "stock", title = "Stock" },
}

-- порядок в мастерской
Mods.ORDER = { "wrap", "reddot", "scope", "comp", "silencer", "longbarrel", "choke", "extmag", "quickmag", "vgrip", "laser", "lightstock", "heavystock", "marksman", "badger", "rpk", "slug", "carbine",
	"draco", "hyper", "obrez", "fifty", "hunter", "chicago", "riot", "quad", "frag", "boom", "repeater", "odachi", "pulse", "lance" }

Mods.LIST = {
 wrap={slot="grip",title="Grip tape",guns=table.clone(Arsenal.ORDER),pro="12% faster equip",con="Uses grip slot"},
	reddot = {
		slot = "sight", title = "Red Dot", guns = { "rifle", "smg", "revolver", "lmg", "shotgun", "ak", "burst", "vector", "railgun", "minigun", "autoshotgun", "launcher", "crossbow" },
		pro = "clean dot, more zoom", con = "12% slower to aim",
	},
	scope = {
		slot = "sight", title = "2x Scope", guns = { "rifle", "lmg", "ak", "burst", "railgun", "crossbow" },
		pro = "much more zoom", con = "60% slower to aim",
	},
	comp = {
		slot = "muzzle", title = "Compensator", guns = { "rifle", "smg", "revolver", "lmg", "ak", "burst", "vector" },
		pro = "28% less climb, less shake", con = "20% more side kick",
	},
	silencer = {
		slot = "muzzle", title = "Suppressor", guns = { "rifle", "smg", "revolver", "sniper", "ak", "burst", "vector" },
		pro = "quiet, no tracers", con = "shorter range",
	},
	longbarrel = {
		slot = "muzzle", title = "Long Barrel", guns = { "rifle", "smg", "lmg", "shotgun", "ak", "burst", "vector" },
		pro = "more range, less kick", con = "30% slower to aim, slower move",
	},
	choke = {
		slot = "muzzle", title = "Choke", guns = { "shotgun", "doublebarrel", "autoshotgun", "duals" },
		pro = "tight spread, one shot further", con = "harder to hit point blank",
	},
	extmag = {
		slot = "mag", title = "Extended Mag", guns = { "rifle", "shotgun", "smg", "fiveseven", "lmg", "sniper", "ak", "burst", "vector", "uzis", "autoshotgun", "minigun" },
		pro = "50% more rounds", con = "25% slower reload, slower move",
	},
	quickmag = {
		slot = "mag", title = "Quick Mag", guns = { "rifle", "smg", "fiveseven", "lmg", "sniper", "ak", "burst", "vector", "uzis" },
		pro = "30% faster reload", con = "25% fewer rounds",
	},
	vgrip = {
		slot = "grip", title = "Vertical Grip", guns = { "rifle", "smg", "lmg", "ak", "burst", "vector" },
		pro = "less side kick, 30% less shake", con = "slower draw and move",
	},
	laser = {
		slot = "grip", title = "Laser Sight", guns = { "shotgun", "smg", "revolver", "lmg", "sniper", "autoshotgun", "rpg" },
		pro = "28% faster aim, tight hip", con = "everyone sees the beam",
	},
	lightstock = {
		slot = "stock", title = "Light Stock", guns = { "rifle", "shotgun", "smg", "lmg", "sniper", "ak", "burst", "autoshotgun" },
		pro = "20% faster aim, faster run", con = "18% more kick",
	},
	heavystock = {
		slot = "stock", title = "Heavy Stock", guns = { "rifle", "shotgun", "smg", "lmg", "sniper", "ak", "burst", "autoshotgun" },
		pro = "22% less kick, 35% less shake", con = "20% slower to aim and move",
	},
}

-- Конверсии. set: что меняется в числах ствола, drop: что у ствола отнимается,
-- blocks: места и обвесы, которые уже встроены в конверсию
Mods.LIST.marksman = { slot = "kit", title = "Marksman Kit", guns = { "rifle" },
	pro = "semi-auto, 50 damage, long range", con = "slow fire, slow aim",
	blocks = { stock = true, longbarrel = true },
	drop = { "trigger", "shots_per_burst" },
	set = { damage = 50, delay = .27, auto = false, mag = 20, mag_bonus = 5, reload = 2.1, kick = 1.25, recover = .64,
		full = 55, half = 125, floor = .93, burst = 3, equip = .5, ads = .3, move = .95, aim_move = .7, hip = 4.4, fov = 44,
		weight = 2.0, pattern = "fal", voice_of = "fal" },
}
Mods.LIST.badger = { slot = "kit", title = "Badger .300", guns = { "rifle" },
	pro = "silent, full auto, fast on its feet", con = "climbs hard, short range",
	blocks = { muzzle = true, stock = true },
	drop = { "trigger", "shots_per_burst" },
	set = { damage = 29, delay = .11, auto = true, mag = 20, mag_bonus = 7, reload = 1.75, suppressed = true, kick = 1.7,
		full = 22, half = 56, floor = .78, burst = 6, equip = .28, ads = .17, move = 1.06, aim_move = .9, hip = 2.6, fov = 52,
		weight = 1.4, pattern = "badger", voice_of = "badger" },
}
Mods.LIST.rpk = { slot = "kit", title = "RPK Kit", guns = { "ak" },
	pro = "75-round drum, more range", con = "slow to aim and move",
	blocks = { mag = true, stock = true, longbarrel = true },
	set = { damage = 25, delay = .112, mag = 75, mag_bonus = 25, reload = 3.4, kick = 1.05, full = 42, half = 100, floor = .9,
		equip = .62, ads = .38, move = .87, aim_move = .6, hip = 5, weight = 1.5, pattern = "lmg", voice_of = "lmg" },
}
Mods.LIST.slug = { slot = "kit", title = "Slug Barrel", guns = { "shotgun" },
	pro = "one accurate slug, long range", con = "no pellets, must aim",
	blocks = { muzzle = true },
	drop = { "fire", "pellets", "pellet_spread", "pellet_spread_aim" },
	set = { damage = 105, kick = 1.5, recover = .75, full = 30, half = 70, floor = .7, equip = .45, ads = .26,
		move = .95, aim_move = .8, hip = 3.2, fov = 46, pellet_kick = 5, weight = 2.4, voice_of = "boom" },
}
Mods.LIST.carbine = { slot = "kit", title = "Auto Carbine", guns = { "fiveseven" },
	pro = "full auto, 30 rounds", con = "weak hits, slower aim",
	blocks = {},
	drop = { "recover" },
	set = { damage = 17, delay = .072, auto = true, mag = 30, mag_bonus = 10, reload = 1.75, kick = 1.05, full = 20, half = 58,
		floor = .78, burst = 8, equip = .3, ads = .19, move = 1.07, aim_move = .92, hip = 3.1, weight = .6,
		pattern = "smg", voice_of = "mp5" },
}

Mods.LIST.draco = { slot = "kit", title = "Draco Pistol", guns = { "ak" },
	pro = "short and fast, quick to aim", con = "weak at range, kicks wide",
	blocks = { muzzle = true, stock = true },
	set = { damage = 23, delay = .095, reload = 1.75, kick = 1.75, full = 18, half = 50, floor = .72, equip = .25, ads = .17,
		move = 1.08, aim_move = .95, hip = 2.6, fov = 54, weight = 1.3, pattern = "ak", voice_of = "ak" },
}
Mods.LIST.hyper = { slot = "kit", title = "Hyperburst", guns = { "burst" },
	pro = "two rounds at once, tight grouping", con = "33 damage pairs need aim",
	blocks = { muzzle = true, stock = true },
	set = { damage = 33, delay = .1, shots_per_burst = 2, burst_gap = .028, burst_pause = .24, full = 40, half = 95,
		floor = .9, kick = 1.2, ads = .24, move = .97, pattern = "burst", voice_of = "burst" },
}
Mods.LIST.obrez = { slot = "kit", title = "Obrez", guns = { "sniper" },
	pro = "pistol-fast bolt gun", con = "no long range, two hits to kill",
	blocks = { muzzle = true, stock = true },
	set = { damage = 72, delay = .85, reload = 2.4, kick = 1.7, recover = .75, full = 18, half = 50, floor = .6,
		equip = .24, ads = .2, move = 1.07, aim_move = .9, hip = 2.2, fov = 55, voice_of = "sniper" },
}
Mods.LIST.fifty = { slot = "kit", title = ".50 Cal", guns = { "awp" },
	pro = "semi-auto, 8 heavy rounds", con = "no body one-shot, very slow",
	blocks = { muzzle = true, stock = true },
	set = { damage = 105, delay = .6, semi = true, mag = 8, reload = 3.4, kick = 1.6, recover = .8, full = 70, half = 130,
		equip = .75, ads = .5, move = .84, aim_move = .5, voice_of = "awp" },
}
Mods.LIST.hunter = { slot = "kit", title = "Long Hunter", guns = { "revolver" },
	pro = "62 damage far out, deep zoom", con = "slow follow-up shots",
	blocks = { muzzle = true },
	set = { damage = 62, delay = .55, kick = 1.9, recover = .8, full = 45, half = 105, floor = .85, equip = .38,
		ads = .3, move = .97, fov = 42, voice_of = "revolver" },
}
Mods.LIST.chicago = { slot = "kit", title = ".45 Chicago", guns = { "smg" },
	pro = "hits harder, reaches further", con = "slower fire and movement",
	blocks = { muzzle = true, stock = true, vgrip = true, angled = true, stop = true },
	set = { damage = 21, delay = .085, mag = 30, mag_bonus = 10, reload = 1.8, kick = 1.15, full = 24, half = 66,
		floor = .8, equip = .32, ads = .2, move = 1.0, aim_move = .85, hip = 3.0, fov = 56, weight = .9,
		pattern = "smg", voice_of = "mp5" },
}
Mods.LIST.riot = { slot = "kit", title = "Riot Shield", guns = { "mp7" },
	pro = "aim to raise a 50 HP shield", con = "slower, softer hits",
	blocks = { grip = true },
	set = { shield = true, damage = 15, delay = .08, equip = .38, ads = .26, move = 1.02, aim_move = .7,
		voice_of = "mp7" },
}
Mods.LIST.quad = { slot = "kit", title = "Quad Barrel", guns = { "doublebarrel" },
	pro = "four barrels in one huge blast", con = "one shot, then reload",
	blocks = { muzzle = true },
	set = { damage = 19, pellets = 12, mag = 1, reload = 2.6, pellet_spread = 6.4, pellet_spread_aim = 3.6,
		pellet_kick = 10, shove = 9, kick = 1.6, boom_pitch = .66, boom_volume = -9, equip = .45, ads = .24,
		move = .96, voice_of = "boom" },
}
Mods.LIST.frag = { slot = "kit", title = "FRAG-12", guns = { "autoshotgun" },
	pro = "full-auto explosive shells", con = "slow shells, can hurt you",
	blocks = { muzzle = true, mag = true },
	drop = { "pellets", "pellet_spread", "pellet_spread_aim", "pellet_kick", "boom_pitch", "boom_volume", "range_scale" },
	set = { fire = "projectile", damage = 48, radius = 1.9, speed = 46, gravity = 6, life = 2.5, delay = .45, mag = 8,
		mag_bonus = 0, reload = 2.8, full = 30, half = 60, floor = .85, hip = 1.5, kick = 1.1, equip = .55, ads = .3,
		move = .9, aim_move = .75, weight = 1.8, voice_of = "launcher" },
}
Mods.LIST.boom = { slot = "kit", title = "Boom Arrows", guns = { "bow" },
	pro = "arrows explode", con = "slower draw and flight",
	blocks = {},
	set = { damage = 85, min_damage = 35, radius = 1.8, draw = .9, delay = .6, reload = .8, speed = 80, gravity = 20,
		move = 1.02, voice_of = "bow" },
}
Mods.LIST.repeater = { slot = "kit", title = "Repeater", guns = { "crossbow" },
	pro = "six bolts, fires while held", con = "42 damage per bolt",
	blocks = {},
	set = { damage = 42, delay = .3, auto = true, mag = 6, mag_bonus = 0, reload = 2.4, speed = 60, burst = 2,
		ads = .28, move = .95, voice_of = "crossbow" },
}
Mods.LIST.odachi = { slot = "kit", title = "Odachi", guns = { "katana" },
	pro = "longer reach, 105 damage", con = "slow swings",
	blocks = {},
	set = { damage = 105, delay = .62, range = 3.4, full = 2.4, half = 3.4, equip = .45, move = 1.08, voice_of = "katana" },
}
Mods.LIST.pulse = { slot = "kit", title = "Pulse Rifle", guns = { "railgun" },
	pro = "full-auto energy, no charge", con = "28 damage, visible beams",
	blocks = {},
	drop = { "trigger", "charge" },
	set = { damage = 28, delay = .14, mag = 24, reload = 2.4, kick = .6, recover = .7, full = 40, half = 90, floor = .8,
		burst = 6, equip = .45, ads = .26, move = .96, aim_move = .75, fov = 48, weight = 1.0, pattern = "val", voice_of = "pulse" },
}
Mods.LIST.lance = { slot = "kit", title = "Lance Nozzle", guns = { "flamethrower" },
	pro = "12 m reach", con = "needle-thin jet, aim well",
	blocks = {},
	set = { damage = 10, delay = .09, range = 12, cone = 3.5, full = 6, half = 12, equip = .6, move = .9, aim_move = .8,
		voice_of = "flamethrower" },
}

-- конверсии даются сразу вместе со стволом: опыт и пороги обвесов не меняются
function Mods.free_keys(): { string }
	local out = {}
	for _, id in Mods.ORDER do
		local mod = Mods.LIST[id]
		if mod and mod.slot == "kit" then
			for _, gun in mod.guns do
				table.insert(out, gun .. ":" .. id)
			end
		end
	end
	return out
end

-- название конверсии, если она уже закрывает это место или обвес
function Mods.blocked(equipped, slot: string, mod: string?): string?
	local kit = equipped and equipped.kit and Mods.LIST[equipped.kit]
	if kit and slot ~= "kit" and (kit.blocks[slot] or (mod and kit.blocks[mod])) then
		return kit.title
	end
	return nil
end

local compatibility = {
	badger = {"reddot","scope","vgrip","laser","extmag","quickmag","lightstock","heavystock"},
	val = {"reddot","scope","vgrip","laser","extmag","quickmag","lightstock","heavystock"},
	fal = {"reddot","scope","comp","longbarrel","silencer","vgrip","laser","extmag","quickmag","lightstock","heavystock"},
	mp7 = {"reddot","comp","silencer","laser","extmag","quickmag","lightstock","heavystock"},
	mp5 = {"reddot","comp","silencer","longbarrel","vgrip","laser","extmag","quickmag","lightstock","heavystock"},
	awp = {"silencer","laser","heavystock","lightstock"},
	fiveseven = {"reddot","comp","silencer","laser"},
}
for gun, options in compatibility do
	for _,id in options do table.insert(Mods.LIST[id].guns,gun) end
end

-- Keep existing finish thresholds when adding new options.
local extra = {"holo","prism3","brake","ported","angled","stop","coupler","fieldstock","reflex","tube"}
local function option(id, base, title, pro, con)
	local source = Mods.LIST[base]
	Mods.LIST[id] = {slot=source.slot, guns=source.guns, title=title, pro=pro, con=con}
	table.insert(Mods.ORDER,id)
end
option("holo","reddot","Holo","open ring, faster aim","slightly more kick")
option("prism3","scope","3x Prism","3x zoom","slower aim and strafe")
option("reflex","reddot","Reflex","tall window, less shake","slower to aim")
option("tube","reddot","Tube Dot","less climb","slowest dot to aim")
-- крупные корпуса на пистолет не ставятся
for _, id in {"reflex","tube"} do
	local guns = {}
	for _, gun in Mods.LIST[id].guns do
		if gun ~= "fiveseven" and gun ~= "revolver" then table.insert(guns,gun) end
	end
	Mods.LIST[id].guns = guns
end
option("brake","comp","Side Brake","less side kick","15% more climb")
option("ported","choke","Spreader","wider pellet fan","shorter reach")
option("angled","vgrip","Angled Grip","faster aim, less climb and shake","more side kick")
option("stop","vgrip","Hand Stop","tighter hip fire, less shake","slower to aim")
option("coupler","quickmag","Pull Tab","15% faster reload","slower equip")
option("fieldstock","lightstock","Field Stock","faster aim strafe, less shake","slower sprint")

-- насколько оружие управляемо без обвесов (полоска Control)
local CONTROL = { awp=.18, mp7=.67, fiveseven=.72, badger=.4, val=.63, fal=.39, mp5=.75, rifle = 0.55, shotgun = 0.32, smg = 0.62, revolver = 0.24, lmg = 0.38, sniper = 0.2,
	ak = 0.3, burst = 0.58, vector = 0.66, duals = 0.42, uzis = 0.4, doublebarrel = 0.18, autoshotgun = 0.45,
	minigun = 0.5, railgun = 0.3, flamethrower = 0.9, rpg = 0.25, launcher = 0.4, bow = 0.6, crossbow = 0.55, katana = 1 }

function Mods.valid(id): boolean
	return type(id) == "string" and Mods.LIST[id] ~= nil
end

function Mods.fits(gun: string, mod: string): boolean
	return Mods.valid(mod) and table.find(Mods.LIST[mod].guns, gun) ~= nil
end

-- ключ разблокировки: обвес открывается для конкретного ствола
function Mods.key(gun: string, mod: string): string
	return gun .. ":" .. mod
end

function Mods.options(gun: string, slot: string)
	local out = {}
	for _, id in Mods.ORDER do
		if Mods.LIST[id].slot == slot and Mods.fits(gun, id) then
			table.insert(out, id)
		end
	end
	return out
end

-- Reuse the two former magazine ranks on guns with a fixed chamber count.
Mods.replacements = {
	duals = {extmag="choke",quickmag="ported"},
	revolver = {extmag="holo",quickmag="brake"},
}
Mods.FINISH = { kintsugi = "GOLD FAULT", prism = "ICE PRISM", eclipse = "ECLIPSE" }
local tracks = {}
for _, gun in Arsenal.ORDER do
	local track = {}
	for _, id in Mods.ORDER do
		local replacement = Mods.replacements[gun] and Mods.replacements[gun][id]
		if replacement then
			if not table.find(track,replacement) then table.insert(track,replacement) end
		elseif not table.find(extra,id) and Mods.fits(gun,id) and Mods.LIST[id].slot ~= "kit" then
			table.insert(track,id)
		end
	end
	for _, id in {"kintsugi","prism","eclipse"} do table.insert(track,id) end
	for _,id in extra do
		if Mods.fits(gun,id) and not table.find(track,id) then table.insert(track,id) end
	end
	tracks[gun] = track
end

function Mods.track(gun)
	return tracks[gun]
end

function Mods.threshold(rank)
	return 100 * rank + 25 * rank * (rank-1)
end

function Mods.rank(gun,xp)
	local rank = 0
	while rank < #tracks[gun] and xp >= Mods.threshold(rank+1) do rank += 1 end
	return rank
end

function Mods.unlocked(gun,xp,id)
	local rank = table.find(tracks[gun],id)
	return rank ~= nil and xp >= Mods.threshold(rank)
end

-- только то, что подходит к стволу и стоит в своём месте
function Mods.clean(gun: string, equipped): { [string]: string }
	local out = {}
	if type(equipped) == "table" then
		if Mods.FINISH[equipped.finish] then out.finish = equipped.finish end
		for _, slot in Mods.SLOTS do
			local mod = equipped[slot.id]
			if Mods.valid(mod) and Mods.fits(gun, mod) and Mods.LIST[mod].slot == slot.id then
				out[slot.id] = mod
			end
		end
		for slot, mod in table.clone(out) do
			if slot ~= "finish" and Mods.blocked(out, slot, mod) then
				out[slot] = nil
			end
		end
	end
	return out
end

function Mods.same(a, b): boolean
	if (a and a.finish) ~= (b and b.finish) then return false end
	for _, slot in Mods.SLOTS do
		if (a and a[slot.id]) ~= (b and b[slot.id]) then
			return false
		end
	end
	return true
end

local function has(equipped, mod: string): boolean
	return equipped[Mods.LIST[mod].slot] == mod
end

-- Числа оружия вместе с обвесами
function Mods.spec(gun: string, equipped)
	local base = Arsenal.GUNS[gun]
	local on = Mods.clean(gun, equipped)
	-- конверсия переписывает сам ствол, остальные обвесы считаются уже от него
	local kit = on.kit and Mods.LIST[on.kit]
	if kit then
		base = table.clone(base)
		for _, key in kit.drop or {} do base[key] = nil end
		for key, value in kit.set do base[key] = value end
		base.title = kit.title
	end
	local spec = table.clone(base)
	if on.grip=="wrap" then spec.equip*=.88 end
 local mag_bonus = if on.mag then 1 else 0
	spec.recoil_x, spec.recoil_y = 1, 1
	spec.spread, spec.hip_spread, spec.reach = 1, 1, 1
	-- shake: сколько от визуального пинка камеры остаётся при стрельбе
	spec.shake = 1
	spec.silenced, spec.laser, spec.sight = base.suppressed == true, false, on.sight
	spec.control = CONTROL[gun] / (spec.kick or 1)
	spec.mods = on

	-- ads: сколько секунд вскидывать ствол к прицелу
	if has(on,"holo") then
		spec.ads *= .92
		spec.recoil_y *= 1.08
	elseif has(on,"prism3") then
		spec.zoom, spec.fov = 3, 28
		spec.ads *= 1.72
		spec.aim_move *= .72
	elseif has(on,"reflex") then
		spec.fov -= 6
		spec.ads *= 1.16
		spec.shake *= .9
	elseif has(on,"tube") then
		spec.fov -= 6
		spec.ads *= 1.2
		spec.recoil_y *= .94
	elseif has(on, "reddot") then
		spec.fov -= 6
		spec.ads *= 1.12
	elseif has(on, "scope") then
		spec.fov -= 18
		spec.zoom = 2
		spec.aim_move *= 0.82
		spec.equip *= 1.12
		spec.ads *= 1.6
	end

	if has(on,"brake") then
		spec.recoil_x *= .65
		spec.recoil_y *= 1.15
	elseif has(on,"ported") then
		spec.spread *= 1.23
		spec.reach *= .85
	elseif has(on, "comp") then
		spec.recoil_y *= 0.72
		spec.recoil_x *= 1.2
	elseif has(on, "silencer") then
		spec.silenced = true
		-- с глушителем пуля слабеет вдали даже у дальнобойных
		spec.full = math.min(spec.full * 0.75, 30)
		spec.half = math.min(spec.half * 0.75, 65)
		spec.floor = math.max(.74, spec.floor - .04)
		spec.recoil_y *= 0.92
		spec.ads *= 1.1
	elseif has(on, "longbarrel") then
		spec.reach = 1.4
		spec.full *= 1.4
		spec.half *= 1.4
		spec.spread *= 0.85
		spec.recoil_y *= 0.88
		spec.recoil_x *= 0.88
		spec.move *= 0.95
		spec.ads *= 1.3
	elseif has(on, "choke") then
		spec.spread *= 0.65
		spec.reach = 1.25
		spec.hip_spread *= 1.1
	end

	if has(on,"coupler") then
		spec.reload *= .85
		spec.equip *= 1.12
	elseif has(on, "extmag") then
		spec.mag = math.ceil(base.mag * 1.5)
		spec.mag_bonus = math.ceil(base.mag_bonus * 1.5)
		spec.reload *= 1.25
		spec.move *= 0.95
		spec.ads *= 1.1
	elseif has(on, "quickmag") then
		spec.mag = math.max(math.floor(base.mag * 0.75), 1)
		spec.reload *= 0.7
	end

	if has(on,"angled") then
		spec.ads *= .9
		spec.recoil_y *= .84
		spec.recoil_x *= 1.12
	elseif has(on,"stop") then
		spec.hip_spread *= .68
		spec.ads *= 1.08
	elseif has(on, "vgrip") then
		spec.recoil_x *= 0.65
		spec.recoil_y *= 0.94
		spec.equip *= 1.2
		spec.move *= 0.96
	elseif has(on, "laser") then
		spec.laser = true
		spec.hip_spread *= 0.55
		spec.ads *= 0.75
	end

	if has(on,"fieldstock") then
		spec.aim_move *= 1.17
		spec.move *= .96
	elseif has(on, "lightstock") then
		spec.move *= 1.06
		spec.aim_move = math.min(spec.aim_move * 1.08, 1.05)
		spec.equip *= 0.85
		spec.recoil_y *= 1.18
		spec.recoil_x *= 1.18
		spec.ads *= 0.8
	elseif has(on, "heavystock") then
		spec.recoil_y *= 0.78
		spec.recoil_x *= 0.78
		spec.move *= 0.95
		spec.ads *= 1.2
	end

	-- из надульников тряску гасит только компенсатор
	local shake = { comp=.75, vgrip=.7, angled=.82, stop=.9, heavystock=.65, fieldstock=.85 }
	for _, id in { on.muzzle or "", on.grip or "", on.stock or "" } do
		spec.shake *= shake[id] or 1
	end
	spec.shake = math.max(spec.shake, .45)

	spec.control = math.clamp(spec.control / (spec.recoil_y * 0.65 + spec.recoil_x * 0.35), 0.05, 1)
	-- перезарядку обвесы меняют только у магазинных: у дробовика патроны вставляются по одному
	spec.has_mag_mod = mag_bonus == 1
	return spec
end

-- Полоски мастерской (0..1)
function Mods.stats(gun: string, spec)
	local per_shot = spec.damage * (spec.pellets or 1)
	local range: number = if spec.pellets then 0.12 * (spec.reach :: number) * (spec.range_scale or 1)
		elseif spec.range then (spec.range :: number) / 100
		else (spec.half :: number) / 140 * (0.4 + 0.6 * (spec.floor :: number))
	local reload: number = if spec.shells then 3.0 + ((spec.mag :: number) - 5) * 0.5 else spec.reload :: number
	return {
		{ "Damage", math.clamp(per_shot / 170, 0.06, 1) },
		{ "Magazine", math.clamp(spec.mag / 115, 0.04, 1) },
		{ "Range", math.clamp(range, 0.06, 1) },
		{ "Control", spec.control },
		{ "Reload", math.clamp(1 - (reload - 0.8) / 4, 0.06, 1) },
		{ "Aim speed", math.clamp(1 - (spec.ads :: number - 0.1) / 0.5, 0.06, 1) },
		{ "Mobility", math.clamp((spec.move * (0.6 + 0.4 * spec.aim_move) - 0.65) / 0.55, 0.06, 1) },
	}
end

return Mods
