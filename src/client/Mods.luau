-- Обвесы: пять мест на стволе, у каждого обвеса есть плюс и минус. Читают и клиент, и сервер
local Arsenal = require(script.Parent.Arsenal)

local Mods = {}

Mods.SLOTS = {
	{ id = "sight", title = "Optic" },
	{ id = "muzzle", title = "Muzzle" },
	{ id = "mag", title = "Magazine" },
	{ id = "grip", title = "Underbarrel" },
	{ id = "stock", title = "Stock" },
}

-- порядок в мастерской
Mods.ORDER = { "wrap", "reddot", "scope", "comp", "silencer", "longbarrel", "choke", "extmag", "quickmag", "vgrip", "laser", "lightstock", "heavystock" }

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
		pro = "quiet, no tracers, less shake", con = "shorter range",
	},
	longbarrel = {
		slot = "muzzle", title = "Long Barrel", guns = { "rifle", "smg", "lmg", "shotgun", "ak", "burst", "vector" },
		pro = "more range, less kick and shake", con = "30% slower to aim, slower move",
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
local extra = {"holo","prism3","brake","ported","angled","stop","coupler","fieldstock","magnifier","hybrid"}
local function option(id, base, title, pro, con)
	local source = Mods.LIST[base]
	Mods.LIST[id] = {slot=source.slot, guns=source.guns, title=title, pro=pro, con=con}
	table.insert(Mods.ORDER,id)
end
option("holo","reddot","Holo","open ring, faster aim","slightly more kick")
option("prism3","scope","3x Prism","3x zoom","slower aim and strafe")
option("brake","comp","Side Brake","less side kick and shake","15% more climb")
option("ported","choke","Spreader","wider pellet fan","shorter reach")
option("angled","vgrip","Angled Grip","faster aim, less climb and shake","more side kick")
option("stop","vgrip","Hand Stop","tighter hip fire, less shake","slower to aim")
option("coupler","quickmag","Pull Tab","15% faster reload","slower equip")
option("fieldstock","lightstock","Field Stock","faster aim strafe, less shake","slower sprint")
-- комбо: два прицела сразу, переключаются клавишей
option("magnifier","scope","Holo + 2x","holo that flips to a 2x lens","slower aim and draw")
option("hybrid","scope","3x + Dot","3x lens with a top red dot","much slower aim")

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
		elseif not table.find(extra,id) and Mods.fits(gun,id) then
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
	local spec = table.clone(base)
	local on = Mods.clean(gun, equipped)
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
	if has(on,"magnifier") then
		spec.sight = "holo"
		spec.ads *= 1.3
		spec.aim_move *= .82
		spec.equip *= 1.15
	elseif has(on,"hybrid") then
		spec.sight = "prism3"
		spec.zoom, spec.fov = 3, 28
		spec.ads *= 1.8
		spec.aim_move *= .7
		spec.equip *= 1.15
	elseif has(on,"holo") then
		spec.ads *= .92
		spec.recoil_y *= 1.08
	elseif has(on,"prism3") then
		spec.zoom, spec.fov = 3, 28
		spec.ads *= 1.72
		spec.aim_move *= .72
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

	local shake = { comp=.75, brake=.82, silencer=.85, longbarrel=.9, vgrip=.7, angled=.82, stop=.9, heavystock=.65, fieldstock=.85 }
	for _, id in { on.muzzle or "", on.grip or "", on.stock or "" } do
		spec.shake *= shake[id] or 1
	end
	spec.shake = math.max(spec.shake, .45)

	spec.control = math.clamp(spec.control / (spec.recoil_y * 0.65 + spec.recoil_x * 0.35), 0.05, 1)
	-- перезарядку обвесы меняют только у магазинных: у дробовика патроны вставляются по одному
	spec.has_mag_mod = mag_bonus == 1
	-- второй режим комбо-прицела: те же числа, другое приближение. swap ведёт обратно
	if on.sight == "magnifier" or on.sight == "hybrid" then
		local other = table.clone(spec)
		if on.sight == "magnifier" then
			other.sight, other.zoom, other.fov = "scope", 2, spec.fov - 18
		else
			other.sight, other.zoom, other.fov = "reddot", nil, base.fov - 6
		end
		other.alt = true
		spec.swap, other.swap = other, spec
	end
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
