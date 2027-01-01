-- Комбо-прицелы, кратная линза и гашение тряски обвесами
local load = require("./test-runtime")
local roblox = require("@lune/roblox")
local guns, mods, recoil = load("Guns"), load("Mods"), load("Recoil")

for _, id in { "magnifier", "hybrid" } do
	local spec = mods.spec("rifle", { sight = id })
	assert(spec.swap and spec.swap.swap == spec and spec.swap.alt and not spec.alt)
	assert((spec.zoom == nil) ~= (spec.swap.zoom == nil), "one mode magnifies, the other does not")
	local parts = guns.rifle(nil, roblox.Color3.new(.5, .4, .3))
	guns.attach(parts, "rifle", { sight = id })
	local main = parts.optic
	guns.use_sight(parts, true)
	assert(parts.optic ~= main and parts.optic == parts.opticAlt)
	guns.use_sight(parts, false)
	assert(parts.optic == main)
	guns.attach(parts, "rifle", {})
	assert(not parts.flip and not parts.opticAlt)
end
assert(mods.spec("rifle", { sight = "scope" }).zoom == 2)
assert(mods.spec("rifle", { sight = "prism3" }).zoom == 3)

-- новые обвесы встают в конец дорожки: открытые раньше ранги не двигаются
local track = mods.track("rifle")
assert(track[#track - 1] == "magnifier" and track[#track] == "hybrid")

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
print("Optics passed: combo modes, 2x/3x lens zoom, shake reduction", bare, braced)

-- сетки в линзе и подсказка комбо рисуются без ошибок
local Hud = load("Hud")
load("Config").keys = { sight_mode = { Name = "Y" } }
local drawn = {}
local canvas = setmetatable({ w = 1280, h = 720 }, { __index = function(_, name)
	return function() drawn[name] = (drawn[name] or 0) + 1 end
end })
local utility = { holding = function() return false end, throwReady = function() return false end,
	trackingOrb = function() return false end, state = "idle" }
for _, id in { "scope", "prism3", "magnifier", "hybrid" } do
	for _, spec in { mods.spec("rifle", { sight = id }), mods.spec("rifle", { sight = id }).swap } do
		local weapon = { player = { utility = utility, sprinting = false }, item = { kind = "rifle" }, fp = 1,
			scopeBlend = if spec.zoom then 1 else 0, reload_left = 0, spec = function() return spec end,
			drinking = function() return false end, hit_time = 0, shots = 0 }
		drawn = {}
		Hud.crosshair(setmetatable({ weapon = weapon, cross = canvas, fingers = function() return false end }, Hud),
			{ w = 1280, h = 720 }, nil, 1 / 60)
		assert((drawn.circle or 0) + (drawn.line or 0) > 0, "empty reticle " .. id)
		assert((drawn.text == 1) == (spec.swap ~= nil), "sight hint " .. id)
	end
end
print("Reticles passed")
