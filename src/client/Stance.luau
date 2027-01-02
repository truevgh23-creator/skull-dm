-- Как держат и двигают новые стволы. Одна и та же логика для своего персонажа и для чужих.
-- s: state (см. Weapon:stance и Others:stance): t перезарядка 0..1, ammo, ready, sprint, phase, breath,
-- kick {правая, левая}, draw, charge, spin, drum, belt (где пояс, в координатах ствола), swing {i, t}
local Mathx = require(script.Parent.Mathx)
local Guns = require(script.Parent.Guns)
local Fx = require(script.Parent.Fx)
local Kits = require(script.Parent.Kits)

local V = Vector3.new
local C = Color3.new
local rotX, rotY, rotZ, smoothstep = Mathx.rotX, Mathx.rotY, Mathx.rotZ, Mathx.smoothstep
local clamp, sin, pi = math.clamp, math.sin, math.pi

local Stance = {}

Stance.SWING_TIME = 0.36
Stance.SWING_HIT = 0.13

-- Плавный переход между точками: { {доля, значение}, ... }
local function keys(t: number, list)
	for i = 2, #list do
		if t <= list[i][1] then
			return list[i - 1][2]:Lerp(list[i][2], smoothstep(list[i - 1][1], list[i][1], t))
		end
	end
	return list[#list][2]
end

-- Удары катаной: замах, удар, проводка. { позиция, углы }
local SWINGS = {
	-- наискось справа сверху вниз влево
	{ { V(0.34, 0.58, -0.12), V(1.35, -0.65, -0.7) }, { V(-0.1, 0.14, -0.42), V(-0.45, 1.05, -1.15) } },
	-- горизонтально слева направо
	{ { V(-0.12, 0.38, -0.26), V(0.1, 1.5, 1.45) }, { V(0.38, 0.33, -0.3), V(0.0, -1.15, 1.45) } },
	-- сверху через голову
	{ { V(0.12, 0.76, -0.02), V(2.2, 0.1, 0) }, { V(0.1, 0.12, -0.46), V(-0.85, 0.05, 0) } },
}
local BLADE_REST = { V(0.2, 0.2, -0.3), V(0.78, 0.42, -0.18) }

-- насколько лук поднят: пока вкладывают стрелу, он остаётся наверху
function Stance.bow_up(s): number
	local t = s.t
	return math.max(s.ready, smoothstep(0, 0.2, t) * (1 - smoothstep(0.85, 1, t)))
end

local function swing_pose(i: number, t: number): (Vector3, Vector3)
	local swing = SWINGS[i] or SWINGS[1]
	local wind, strike = swing[1], swing[2]
	local k = clamp(t / Stance.SWING_TIME, 0, 1)
	local position = keys(k, { { 0, BLADE_REST[1] }, { 0.2, wind[1] }, { 0.55, strike[1] }, { 0.7, strike[1] }, { 1, BLADE_REST[1] } })
	local angles = keys(k, { { 0, BLADE_REST[2] }, { 0.2, wind[2] }, { 0.55, strike[2] }, { 0.7, strike[2] }, { 1, BLADE_REST[2] } })
	return position, angles
end

-- Поза всего ствола вместо обычной: позиция и углы в координатах корпуса. nil: как у всех.
-- free 0..1: насколько ствол не следит за взглядом (бег и опущенное оружие)
function Stance.carry(kind: string, s): (Vector3?, Vector3?, number?)
	local step = sin(s.phase)
	local bob = math.abs(step) * 0.035
	local breathe = V(0, sin(s.breath - 0.7) * 0.012, 0)
	if kind == "katana" then
		if s.swing then
			local position, angles = swing_pose(s.swing.i, s.swing.t)
			return position, angles, 0
		end
		if s.sprint then
			-- клинок назад, как бегут ниндзя
			return V(0.3, 0.1 + bob, 0.02), V(-0.42, 2.55 + step * 0.06, 0.15), 1
		end
		return BLADE_REST[1] + breathe, BLADE_REST[2], 0
	elseif kind == "bow" then
		if s.sprint then
			-- лук в левой у бедра и чуть ходит с шагом, правая свободна
			local swing = sin(s.phase + pi)
			return V(-0.38, 0.14 + bob, -0.08 - 0.16 * swing), V(-0.3 - 0.2 * swing, 0.1, 0.25), 1
		end
		local k = Stance.bow_up(s)
		local rest = Guns.REST.bow:Lerp(Guns.AIMED.bow, s.draw or 0)
		-- опущен: в левой у бедра. Поднят: справа от корпуса и чуть накренён, чтобы из-за плеча
		-- было видно и лук, и тетиву
		return V(-0.4, 0.14, -0.14):Lerp(rest, k) + breathe, V(-0.3, 0.1, 0.3):Lerp(V(0, 0, -0.42), k), 1 - k
	elseif Guns.AKIMBO[kind] then
		if s.sprint then
			return V(0, 0.19 + bob, -0.12), Vector3.zero, 1
		end
		local k = s.ready
		local rest = Guns.REST[kind]:Lerp(Guns.AIMED[kind], s.ads or 0)
		-- в покое руки почти прямые у бёдер, стволы вниз
		return V(0, -0.02, -0.2):Lerp(rest, k) + breathe, V(-0.85 * (1 - k), 0, 0), 1 - k
	elseif kind == "minigun" then
		if s.sprint then
			return V(0.28, 0.17 + bob, -0.26), V(-0.12, 0.2 + step * 0.05, 0), 1
		end
	elseif kind == "rpg" then
		if s.sprint then
			return Guns.REST.rpg + V(0, bob, 0), V(0.08, step * 0.05, 0), 1
		end
	end
	return nil
end

-- Парные стволы: каждый отдаёт, бежит и перезаряжается сам
local function akimbo(parts, s)
	local t = s.t
	local low = 1 - (s.ready or 1)
	for i, group in parts.guns do
		local side = if i == 1 then 1 else -1
		local kick = s.kick[i] or 0
		-- разведены пошире плеч: из-за спины видно оба ствола
		local offset = V(parts.gun_x[i] * (1.3 - 0.1 * low), 0.035 * kick, 0.075 * kick)
		local turn = rotY(-0.12 * side * low) * rotX(0.55 * kick) * rotZ(-0.07 * side * kick)
		if s.sprint then
			-- руки ходят в такт ногам
			local swing = sin(s.phase + (if i == 1 then 0 else pi))
			offset = V(parts.gun_x[i] * 1.22, -0.05 + 0.1 * swing, 0.1 - 0.22 * swing)
			turn = rotX(-0.6 + 0.35 * swing) * rotZ(-0.1 * side)
		end
		local mag_at, mag_shown = 0, true
		if t > 0 then
			-- щелчок: пустые падают, оба ствола вниз к поясу, там в них входят новые, и прокрутом обратно
			local flick = smoothstep(0, 0.09, t) * (1 - smoothstep(0.14, 0.26, t))
			local dip = smoothstep(0.16, 0.36, t) * (1 - smoothstep(0.58, 0.72, t))
			local slam = smoothstep(0.46, 0.5, t) * (1 - smoothstep(0.52, 0.6, t))
			local twirl = smoothstep(0.68, 0.9, t)
			offset += V(-0.02 * side * dip, -0.36 * dip - 0.05 * slam, 0.2 * dip)
			local spin = if twirl > 0 and twirl < 1 then -2 * pi * twirl else 0
			turn = turn * rotX(0.45 * flick + 1.15 * dip + spin) * rotZ(0.35 * side * (flick + dip))
			if t < 0.38 then
				mag_at = -0.55 * smoothstep(0.08, 0.34, t)
				mag_shown = t < 0.32
			else
				mag_at = -0.16 * (1 - smoothstep(0.38, 0.5, t))
			end
		end
		group.cf = CFrame.new(offset) * turn
		local back = if s.ammo == 0 then 0.07 else kick * 0.065
		parts.slides[i].cf = CFrame.new(parts.slide_pos + V(0, 0, back))
		local mag = parts.mags[i]
		mag.visible = mag_shown
		mag.cf = CFrame.new(parts.mag_pos + V(0, mag_at, 0))
	end
	local right, left = parts.guns[1], parts.guns[2]
	return left.cf:PointToWorldSpace(parts.grip), right.cf:PointToWorldSpace(parts.grip)
end

-- The grip stays in the hand. Only the weapon travels along the throw arc.
local function sawedOffs(parts,s)
	local t = s.t
	for i,hand in parts.guns do
		local side = if i==1 then 1 else -1
		local kick = s.kick[i] or 0
		local swing = if s.sprint then sin(s.phase)*side else 0
		local load = smoothstep(0,.12,t) - smoothstep(.12,.25,t)
		local toss = smoothstep(.12,.3,t) - smoothstep(.3,.57,t)
		local dip = smoothstep(.28,.53,t) - smoothstep(.63,.94,t)
		local snap = smoothstep(.65,.81,t) - smoothstep(.81,1,t)
		local at = V(side*(.33-.049*load+.16*toss),.04*kick+.1*swing+.105*toss-.43*dip,
			.086*kick-.18*swing+.12*load+.27*dip)
		hand.cf = CFrame.new(at)*rotX(.51*kick-.35*load+.29*toss-.84*dip+.18*snap+.22*swing)
			*rotZ(side*(.38*toss-.15*dip))
		local gun = parts.barrels[i]
		local flight = clamp((t-.23)/.25,0,1)
		gun.visible = t < .48 or t >= .55
		gun.cf = if t < .48 then CFrame.new(side*flight*1.35,flight*(.96-1.42*flight),-.6*flight)
			*rotZ(-side*flight*3.1)*rotX(flight*4.4) else CFrame.identity
	end
	return parts.guns[2].cf*parts.grip, parts.guns[1].cf*parts.grip
end

local function magnum(parts,s)
	local t = s.t
	local open = smoothstep(.4,.51,t) - smoothstep(.78,.89,t)
	local center = parts.cylinderAt + V(-.123,-.028,0)*open
	local index = (5-s.ammo)*math.pi*.4
	parts.cylinder.cf = CFrame.new(center)*rotZ(index + math.pi*2*smoothstep(.48,.74,t))
	local seat = center + V(0,0,.117)
	local hand = keys(t,{
		{0,parts.left_rest}, {.16,V(-.18,-.18,.07)}, {.32,s.belt},
		{.46,s.belt}, {.59,seat+V(-.045,-.06,.139)}, {.69,seat}, {.73,seat},
		{.78,seat+V(-.058,0,.08)}, {.88,V(-.091,.028,-.02)}, {1,parts.left_rest},
	})
	parts.loader.visible = t>.45 and t<.755
	parts.loader.cf = CFrame.new(hand - V(0,0,.042))
	return hand,parts.right_rest
end

-- Long Hunter: выстрел спускает курок, потом револьвер прокручивают на пальце вперёд, и на обороте
-- курок взведён, а барабан стоит на следующей каморе. Всё внутри задержки между выстрелами.
-- s.since: секунды после выстрела
Stance.SPIN = { from = .11, click = .4, to = .47 }
local HAMMER_DOWN, HAMMER_HALF = -.62, -.3

-- угол прокрутки и насколько ствол сейчас отведён в сторону, чтобы не задеть руку
function Stance.spin(since: number?): (number, number)
	local at = Stance.SPIN
	if not since or since <= at.from or since >= at.to then return 0, 0 end
	local k = smoothstep(at.from, at.to, since)
	return -2 * pi * k, sin(pi * k)
end

local function cowboy(parts, s)
	local hand, right = magnum(parts, s)
	local at, since = Stance.SPIN, s.since or 10
	local angle = 0
	if s.t > 0 then
		-- заряжают на полувзводе, к концу курок снова взведён
		angle = HAMMER_HALF * smoothstep(.02,.1,s.t) * (1 - smoothstep(.9,.98,s.t))
	elseif s.ammo <= 0 then
		angle = HAMMER_DOWN
	elseif since < at.to then
		local pull = smoothstep(at.click - .14, at.click, since)
		angle = HAMMER_DOWN * (1 - pull)
		-- камор пять: поворот на одну незаметен в начале и виден на обороте
		parts.cylinder.cf *= rotZ(-pi*.4*(1-pull))
	end
	parts.hammer.cf = CFrame.new(parts.hammer_pos) * rotX(angle)
	return hand, right
end

-- Двустволка переламывается, в казённик кладут два патрона
local function break_open(parts, s)
	local t = s.t
	local open = smoothstep(0.06, 0.16, t) * (1 - smoothstep(0.82, 0.9, t))
	parts.barrels.cf = CFrame.new(parts.barrels_pos) * rotX(-0.72 * open)
	local under = parts.barrels.cf:PointToWorldSpace(parts.left_rest - parts.barrels_pos)
	local breech = parts.barrels.cf:PointToWorldSpace(V(0, 0.07, 0.1))
	parts.shells.visible = t > 0.47 and t < 0.84
	if t <= 0 then
		return under, parts.right_rest
	end
	local belt = s.belt
	local left = keys(t, {
		{ 0.0, parts.left_rest }, { 0.14, under }, { 0.24, under }, { 0.42, belt }, { 0.48, belt },
		{ 0.66, breech + V(-0.03, 0.08, 0.05) }, { 0.76, breech }, { 0.86, under }, { 1.0, parts.left_rest } })
	if t <= 0.72 then
		parts.shells.cf = CFrame.new(left + V(0.03, -0.02, -0.06)) * parts.barrels.cf.Rotation
	else
		local seat = 0.09 * (1 - smoothstep(0.72, 0.8, t))
		parts.shells.cf = parts.barrels.cf * CFrame.new(0, 0.058, seat - 0.02)
	end
	return left, parts.right_rest
end

local function minigun(parts, s)
	parts.spin.cf = CFrame.new(parts.spin_pos) * rotZ(s.spin or 0)
	local t = s.t
	local left = parts.left_rest
	local shown, belt = true, true
	local at = parts.mag_pos
	if t > 0 then
		local box_at = parts.mag_pos + V(-0.08, 0.0, 0)
		local away = box_at + V(-0.34, 0.1, 0.05)
		left = keys(t, {
			{ 0.0, parts.left_rest }, { 0.16, box_at }, { 0.22, box_at }, { 0.3, away }, { 0.45, s.belt }, { 0.5, s.belt },
			{ 0.66, box_at }, { 0.74, box_at + V(0.05, 0.12, 0) }, { 0.84, box_at + V(0.06, 0.13, -0.02) }, { 1.0, parts.left_rest } })
		if t > 0.22 and t < 0.66 then
			at = left + V(0.08, -0.01, 0)
		end
		shown = t < 0.3 or t > 0.45
		belt = t < 0.2 or t > 0.76
	end
	parts.mag.cf = CFrame.new(at)
	parts.mag.visible = shown
	parts.belt.visible = belt and s.ammo > 0
	return left, parts.right_rest
end

local function pack(parts, s)
	local t = s.t
	parts.mag.visible = if t > 0 then t > .41 else s.ammo > 0
	local reach = if t > 0 then keys(t, {
		{0, V(0,.06,-.18)}, {.12,V(0,.1,-.235)}, {.39,V(.06,-.16,.135)},
		{.56,V(.04,-.11,.08)}, {1, Vector3.zero}
	}) else Vector3.zero
	if t == 0 and s.ammo == 0 then
		local elapsed = s.sinceThrow or 1
		reach = V(0,.08,-.21)*(smoothstep(0,.085,elapsed)-smoothstep(.085,.31,elapsed))
	end
	parts.mag.cf = CFrame.new(reach)
	return parts.left_rest + reach, parts.right_rest + reach
end

local function drum(parts, s)
	local t = s.t
	local left = parts.left_rest
	local open = 0
	if t > 0 then
		open = smoothstep(0.08, 0.18, t) * (1 - smoothstep(0.8, 0.88, t))
		local face = parts.drum_pos + V(-0.11, 0.0, -0.14)
		local belt = s.belt
		left = keys(t, {
			{ 0.0, parts.left_rest }, { 0.1, parts.drum_pos + V(-0.1, 0, 0) }, { 0.2, belt }, { 0.3, face }, { 0.38, belt },
			{ 0.46, face }, { 0.54, belt }, { 0.62, face }, { 0.7, face + V(0, 0, 0.04) }, { 0.8, parts.drum_pos + V(-0.19, 0, 0) },
			{ 0.88, parts.drum_pos + V(-0.08, 0, 0) }, { 1.0, parts.left_rest } })
	end
	local turns = (s.drum or 0) + (if t > 0 then smoothstep(0.28, 0.7, t) * 2 * pi else 0)
	parts.drum.cf = CFrame.new(parts.drum_pos + V(-0.1 * open, -0.015 * open, 0)) * rotZ(turns)
	return left, parts.right_rest
end

local function crossbow(parts, s)
	local t = s.t
	local left = parts.left_rest
	local pull = if s.ammo > 0 then 1 else 0
	local bolt = s.ammo > 0
	local at = parts.mag_pos
	if t > 0 then
		pull = smoothstep(0.24, 0.44, t)
		local front = V(0, 0.075, parts.loose)
		local back = V(0, 0.075, parts.cocked)
		local seat = parts.mag_pos + V(0, 0.03, 0.08)
		left = keys(t, {
			{ 0.0, parts.left_rest }, { 0.2, front }, { 0.24, front }, { 0.44, back }, { 0.56, s.belt }, { 0.62, s.belt },
			{ 0.82, seat }, { 0.9, seat }, { 1.0, parts.left_rest } })
		bolt = t > 0.6
		if t > 0.6 and t < 0.82 then
			at = left + V(0.02, 0.02, -0.1)
		end
	end
	Guns.string(parts, pull)
	parts.mag.cf = CFrame.new(at)
	parts.mag.visible = bolt
	return left, parts.right_rest
end

-- Правая рука: тянет тетиву, отпускает с отмашкой, лезет за стрелой за плечо и кладёт на тетиву
local function bow(parts, s)
	local draw = s.draw or 0
	Guns.string(parts, draw)
	parts.glow.alpha = 1 - clamp((draw - 0.85) / 0.15, 0, 0.75)
	if s.sprint then
		parts.arrow.visible = false
		return parts.left_rest, s.free
	end
	local t = s.t
	local nock = parts.right_rest
	-- отпустил: рука отлетает назад и так и остаётся, пока не полезет за новой стрелой
	local back = nock + V(0.05, 0.03, 0.3)
	if t <= 0 then
		-- опущенный лук держит одна левая, правая висит и чуть ходит в такт шагам
		local k = smoothstep(0, 1, s.ready)
		parts.arrow.visible = s.ammo > 0
		return parts.left_rest, s.free:Lerp(if s.ammo > 0 then nock else back, k)
	end
	local hand = keys(t, { { 0.0, back }, { 0.08, back }, { 0.42, s.quiver }, { 0.5, s.quiver }, { 0.88, nock }, { 1.0, nock } })
	parts.arrow.visible = t > 0.46
	if t > 0.46 then
		-- стрела в пальцах: из колчана остриём вверх, к луку разворачивается вперёд
		local join = smoothstep(0.6, 0.88, t)
		parts.arrow.cf = CFrame.new((hand - V(0, 0, 0.012)):Lerp(V(0.026, 0, 0.1), join)) * rotX(1.2 * (1 - join))
	end
	return parts.left_rest, hand
end

local POSES = {
	hunter = cowboy, duals = sawedOffs, uzis = akimbo, doublebarrel = break_open, minigun = minigun, rpg = pack, launcher = drum,
	crossbow = crossbow, bow = bow,
}

local AKIMBO_POLES = { V(-0.6, -0.75, 0.25), V(0.6, -0.75, 0.25) }
local AKIMBO_RUN = { V(-0.15, -0.3, 1), V(0.15, -0.3, 1) }
local BOW_POLES = { V(-0.35, -0.9, 0.15), V(1.0, 0.1, 0.55) }
local BOW_LOW = { V(-0.45, -0.85, 0.1), V(0.6, -0.75, 0.3) }
local BOW_RUN = { V(-0.3, -0.6, 0.8), V(0.2, -0.25, 1) }

-- Как стоит тело под ствол: разворот плеч и локти. nil: как с автоматом
local longGun = { awp=true, badger=true, val=true, fal=true, mp5=true, mp7=true, rifle=true, ak=true, burst=true, smg=true, vector=true, shotgun=true,
	doublebarrel=true, autoshotgun=true, sniper=true, lmg=true, railgun=true, crossbow=true, launcher=true }
Stance.longGun = longGun
local RUN_ARMS = { V(-.57,-.78,.24), V(.77,-.65,.36) }
local AIM_ARMS = { V(-.39,-.96,.14), V(.71,-.78,.23) }

-- Blend only changes of carry stance. Aim and recoil still update every frame.
function Stance.carryTransition(model, gun, sprint, target, delta, aiming)
	if model.carryGun ~= gun then
		model.carryGun,model.carryFrom = gun,nil
	elseif model.wasRunning ~= sprint then
		model.carryFrom,model.carryTime = model.carryPose,0
	end
	model.wasRunning = sprint
	if model.carryFrom then
		model.carryTime += delta
		local t = smoothstep(0,.16,model.carryTime)
		target = model.carryFrom:Lerp(target,t+(1-t)*aiming)
		if t >= 1 or aiming >= 1 then model.carryFrom = nil end
	end
	model.carryPose = target
	return target
end

-- Keep the same lateral hold through the last step. Relax vertically.
function Stance.lowReady(rest, stride, ready)
	local idle = V(.178,rest.Y,-.333)
	return idle:Lerp(V(.172,.35,-.347),stride):Lerp(rest,ready)
end

-- Щит во второй руке. Место задано от тела, а не от ствола, поэтому отдача и перезарядка его не мотают.
-- raise: поднят перед стволом (0..1), run: бег (0..1), reload: перезарядка (0..1).
-- Отдаёт место левой кисти в координатах ствола
local SHIELD_LOW = CFrame.new(-.5,.14,-.4) * rotY(.6)
local SHIELD_RUN = CFrame.new(-.52,.1,-.22) * rotY(.95)
local SHIELD_UP = V(-.04,-.06,-.46) -- от ствола: так он стоит в прицеле
function Stance.offhand(parts, raise: number, run: number, phase: number, whole: boolean, reload: number): Vector3
	local gun, hold = parts.node.cf, parts.offhand
	local low = SHIELD_LOW:Lerp(SHIELD_RUN, run) + V(0, sin(phase*2)*.018*run, 0)
	-- перед глушителем или тормозом щит встаёт дальше, а рукоять остаётся под рукой
	local depth = math.min(SHIELD_UP.Z, parts.muzzle.Z - .045)
	local at = low
	if raise > 0 then
		-- на перезарядке ствол заваливается набок, а щит остаётся стоять прямо
		local up = (gun * CFrame.new(SHIELD_UP.X, SHIELD_UP.Y, depth))
			:Lerp(CFrame.new(Guns.AIMED.smg + V(SHIELD_UP.X, SHIELD_UP.Y, depth)), reload)
		at = low:Lerp(up, raise)
	end
	local grip = Kits.OFFHAND
	local reach = grip.Z + (SHIELD_UP.Z - depth) * raise
	hold.arm.scale = V(1, 1, reach / grip.Z)
	hold.cf = gun:Inverse() * at
	hold.visible = true
	-- разбитый щит остаётся без стекла
	hold.pane.visible = whole
	local hand = hold.cf * CFrame.new(grip.X, grip.Y, reach)
	parts.left_hand.cf = hand
	return hand.Position
end

function Stance.mp7Carry(model,sprint,delta)
	model.oneHand,model.oneHandV = Mathx.damp(model.oneHand or 0,model.oneHandV,if sprint then 1 else 0,30,delta)
	return model.oneHand
end

function Stance.support(sprint: boolean, walk: number, ready: number, ads: number): number
	return if sprint then 1 else smoothstep(.25, .95, walk) * (1-ready) * (1-ads)
end

-- повороты груди и куда смотрят локти у пистолетов. REST_TURN совпадает с Stickman.CHEST_TURN
local REST_TURN, PISTOL_TURN, DUEL_TURN = -.5, -.12, .55
local PISTOL_POLES = { V(-.45, -.9, .12), V(.4, -.92, .12) }
local DUEL_POLES = { V(-.15, -.35, 1), V(.12, -1, .1) }
function Stance.body(kind: string, s): (number?, any)
	if longGun[kind] and s.t==0 then
		local aim = if s.sprint then 0 else math.max(s.ads or 0,s.ready or 0)
		return nil, { RUN_ARMS[1]:Lerp(AIM_ARMS[1],aim), RUN_ARMS[2]:Lerp(AIM_ARMS[2],aim) }
	end
	if Guns.PISTOL[kind] and not s.sprint and s.t==0 then
		-- целятся почти грудью к цели, из ковбойского револьвера стоят правым плечом вперёд
		local k = math.max(s.ads or 0, s.ready or 0)
		local one = Guns.ONE_HANDED[kind]
		local turn = if one then DUEL_TURN else PISTOL_TURN
		return REST_TURN + (turn - REST_TURN) * k, if k > .5 then (if one then DUEL_POLES else PISTOL_POLES) else nil
	end
	if Guns.AKIMBO[kind] then
		-- плечи прямо, обе руки одинаковые
		return 0, if s.sprint then AKIMBO_RUN else AKIMBO_POLES
	elseif kind == "bow" then
		-- лучник боком: чем сильнее поднят лук, тем больше
		local k = Stance.bow_up(s)
		return -0.2 - 0.75 * k, if s.sprint then BOW_RUN elseif k > 0.5 then BOW_POLES else BOW_LOW
	end
	return nil, nil
end

-- Точки вокруг тела для лука (в координатах корпуса): колчан за плечом и свободная рука на бегу
Stance.QUIVER = V(0.2, 0.68, 0.24)
function Stance.free_hand(s): Vector3
	local swing = sin(s.phase)
	if s.sprint then
		return V(0.3, 0.18 + 0.1 * swing, -0.06 - 0.24 * swing)
	end
	return V(0.32, 0.02, -0.04 - 0.12 * swing * s.walk)
end

function Stance.has(kind: string): boolean
	return POSES[kind] ~= nil or kind == "katana"
end

local COLD, HOT = C(0.1, 0.3, 0.36), C(0.45, 1.0, 1.0)

-- Свои детали у ствола, которые не про руки: катушки рельсотрона и огонёк огнемёта
function Stance.glow(parts, s)
	if parts.coils then
		local charge = s.charge or 0
		for i, coil in parts.coils do
			coil.color = COLD:Lerp(HOT, clamp(charge * 1.6 - (math.ceil(i / 2) - 1) * 0.12, 0, 1))
		end
		parts.core.color = COLD:Lerp(HOT, charge)
	end
	if parts.pilot then
		local flicker = Mathx.randf_range(0.8, 1.35)
		parts.pilot.size = V(0.02, 0.026, 0.02) * flicker
	end
end

-- След клинка, пока идёт удар. world: где катана в мире, last: прошлые точки. Отдаёт новые
function Stance.trail(parts, world: CFrame, swing, last)
	if not swing or not parts.tip then
		return nil
	end
	local k = swing.t / Stance.SWING_TIME
	if k < 0.16 or k > 0.68 then
		return nil
	end
	local tip, mid = world:PointToWorldSpace(parts.tip), world:PointToWorldSpace(parts.tip:Lerp(parts.hilt, 0.45))
	if last then
		Fx.streak(last[1], tip, C(1, 0.35, 0.3), 0.07, 0.16)
		Fx.streak(last[2], mid, C(0.8, 0.04, 0.06), 0.11, 0.13)
		Fx.streak(tip, mid, C(1, 0.1, 0.08), 0.025, 0.09)
	end
	return { tip, mid }
end

-- Подвижные детали и где кисти (в координатах ствола)
function Stance.parts(parts, kind: string, s): (Vector3, Vector3)
	local pose = POSES[kind]
	if pose then
		return pose(parts, s)
	end
	return parts.left_rest, parts.right_rest
end

return Stance
