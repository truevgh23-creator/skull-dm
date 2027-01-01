-- Прицелы 2x/3x, марки и гашение тряски обвесами
local load = require("./test-runtime")
local roblox = require("@lune/roblox")
local guns, mods, recoil = load("Guns"), load("Mods"), load("Recoil")

-- комбо-прицелов больше нет: сохранённый в профиле комбо просто снимается
for _, id in { "magnifier", "hybrid" } do
	assert(not mods.valid(id) and not table.find(mods.track("rifle"), id))
	assert(mods.clean("rifle", { sight = id }).sight == nil)
	assert(not mods.spec("rifle", { sight = id }).swap)
end
assert(mods.spec("rifle", { sight = "scope" }).zoom == 2)
assert(mods.spec("rifle", { sight = "prism3" }).zoom == 3)

-- ровно шесть прицелов, новые стоят в конце дорожки
local sights = mods.options("rifle", "sight")
assert(#sights == 6, #sights)
local track = mods.track("rifle")
assert(track[#track - 1] == "reflex" and track[#track] == "tube")
assert(not mods.fits("fiveseven", "reflex") and not mods.fits("revolver", "tube"))
for _, id in sights do
	local parts = guns.rifle(nil, roblox.Color3.new(.5, .4, .3))
	guns.attach(parts, "rifle", { sight = id })
	assert(parts.optic, "no optic point " .. id)
end

assert(mods.spec("rifle", {}).shake == 1)
assert(mods.spec("rifle", { muzzle = "comp", grip = "vgrip", stock = "heavystock" }).shake >= .45)
local function peak(equipped)
	local state, spec = recoil.new(), mods.spec("rifle", equipped)
	local player = { yaw = 0, pitch = 0 }
	local top = 0
	for n = 1, 12 do
		state:fire("rifle", spec, n, 1, 0, 0, 1)
		for _ = 1, 6 do
			state:step(player, 1 / 60)
			top = math.max(top, math.abs(state.tilt))
		end
	end
	return top
end
local bare, braced = peak({}), peak({ stock = "heavystock" })
assert(braced < bare * .75, `heavy stock shake {braced} against {bare}`)
print("Optics passed: 2x/3x zoom, shake reduction", bare, braced)

-- марки прицелов рисуются без ошибок
local Hud = load("Hud")
local drawn = {}
local canvas = setmetatable({ w = 1280, h = 720 }, { __index = function(_, name)
	return function() drawn[name] = (drawn[name] or 0) + 1 end
end })
local utility = { holding = function() return false end, throwReady = function() return false end,
	trackingOrb = function() return false end, state = "idle" }
for _, id in { "reddot", "holo", "reflex", "tube", "scope", "prism3" } do
	local spec = mods.spec("rifle", { sight = id })
	local weapon = { player = { utility = utility, sprinting = false }, item = { kind = "rifle" }, fp = 1,
		scopeBlend = 0, reload_left = 0, spec = function() return spec end,
		drinking = function() return false end, hit_time = 0, shots = 0 }
	drawn = {}
	Hud.crosshair(setmetatable({ weapon = weapon, cross = canvas, fingers = function() return false end }, Hud),
		{ w = 1280, h = 720 }, nil, 1 / 60)
	assert((drawn.circle or 0) + (drawn.line or 0) > 0, "empty reticle " .. id)
end
print("Reticles passed")

-- из надульников тряску гасит только компенсатор
for _, id in { "brake", "silencer", "longbarrel" } do
	assert(mods.spec("rifle", { muzzle = id }).shake == 1, id)
	assert(not mods.LIST[id].pro:find("shake"), id)
end
assert(mods.spec("rifle", { muzzle = "comp" }).shake < 1)
