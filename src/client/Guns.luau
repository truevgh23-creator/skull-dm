-- Модели оружия из блоков
local Node = require(script.Parent.Node)
local Kits = require(script.Parent.Kits)
local Mods = require(script.Parent.Mods)
local Mathx = require(script.Parent.Mathx)

local V = Vector3.new
local C = Color3.new

local Guns = {}

Guns.RIGHT_HAND = V(0, -0.11, 0.15)
Guns.HAND_SIZE = V(0.145, 0.12, 0.132)
Guns.LEFT_HAND = V(0, -0.08, -0.17)
Guns.MAG_POS = V(0, -0.18, -0.1)
Guns.HANDLE_POS = V(-0.07, 0.04, 0.08)
Guns.MUZZLE = V(0, 0.03, -0.66)
Guns.PUMP_POS = V(0, -0.04, -0.3)
Guns.PUMP_HAND = V(0, -0.135, -0.3)
Guns.SG_MUZZLE = V(0, 0.04, -0.74)
Guns.POTION_RIGHT = V(0.035, -0.035, 0.075)
Guns.POTION_LEFT = V(-0.045, -0.055, -0.07)

-- где держат каждый ствол (в координатах корпуса): близко к груди, как в старом Fortnite
Guns.REST = {
	rifle = V(0.26, 0.31, -0.25),
	shotgun = V(0.24, 0.31, -0.2),
	smg = V(0.24, 0.33, -0.25),
	-- пистолет двумя руками на вытянутых перед глазами, ковбойский револьвер одной правой
	revolver = V(0.12, 0.555, -0.595),
	hunter = V(0.18, 0.615, -0.775),
	lmg = V(0.28, 0.27, -0.25),
	sniper = V(0.25, 0.32, -0.23),
}

-- в прицеле ствол поднят к щеке и придвинут к глазам: видно, что целишься, а не стреляешь от бедра
Guns.AIMED = {
	rifle = V(0.2, 0.46, -0.31),
	shotgun = V(0.19, 0.46, -0.26),
	smg = V(0.19, 0.47, -0.32),
	revolver = V(0.105, 0.585, -0.605),
	hunter = V(0.16, 0.63, -0.79),
	lmg = V(0.21, 0.43, -0.31),
	sniper = V(0.2, 0.47, -0.29),
}

-- пистолет: пока не стреляешь, бежишь с ним в правой как обычный человек - руки согнуты и
-- качаются в противоход ногам, ствол вперёд-вниз. Стреляешь или целишься - обе руки вперёд
Guns.PISTOL = { revolver = true, hunter = true, fiveseven = true }
Guns.PISTOL_PIVOT = V(0.02, 0.43, 0.02) -- вокруг плеч руки ходят вверх и вниз за взглядом
Guns.PISTOL_RELOAD = V(0.1, 0.44, -0.4)
-- держат одной правой: левая висит вдоль тела и берётся за ствол только на перезарядке
Guns.ONE_HANDED = { hunter = true }
Guns.LOOSE_HAND = V(-0.27, -0.12, 0.08)

-- Прицеливание от первого лица: точка ствола на линии взгляда (без обвеса и с прицелом)
-- и сколько от неё до глаза. Оружие ставится так, чтобы эта точка была в центре экрана
Guns.SIGHTS = {
	rifle = { iron = V(0, 0.118, 0.19), optic = V(0, 0.118, -0.04), near = 0.24, far = 0.3 },
	shotgun = { iron = V(0, 0.115, -0.72), optic = V(0, 0.112, 0.0), near = 0.86, far = 0.3 },
	smg = { iron = V(0, 0.142, 0.11), optic = V(0, 0.142, -0.02), near = 0.25, far = 0.3 },
	revolver = { iron = V(0, 0.146, 0.092), optic = V(0, 0.168, -0.19), near = 0.46, far = 0.55 },
	-- целик сидит на уменьшенной модели ближе к кисти
	hunter = { iron = V(0, 0.0935, 0.0302), optic = V(0, 0.149, -0.14), near = 0.46, far = 0.55 },
	lmg = { iron = V(0, 0.192, 0.06), optic = V(0, 0.2, 0.05), near = 0.26, far = 0.34 },
	sniper = { iron = V(0, 0.099, -0.11), optic = V(0, 0.099, -0.11), near = 0.3, far = 0.3 },
}

-- Куда уезжает пистолет, когда смотришь вверх или вниз (pitch: что не взял на себя корпус)
function Guns.pistol_orbit(position: Vector3, pitch: number): Vector3
	local pivot = Guns.PISTOL_PIVOT
	return pivot + Mathx.rotX(pitch):VectorToWorldSpace(position - pivot)
end

-- Руки с пистолетом на ходу: где правая кисть, как наклонён ствол и где левая кисть.
-- walk 0 - стоишь (руки висят), 1 - бежишь. Левая нога впереди, когда sin(phase) > 0,
-- значит вперёд в этот момент идёт правая рука, а левая назад
function Guns.pistol_carry(phase: number, walk: number, sprint: boolean): (Vector3, Vector3, Vector3)
	local k = math.clamp(walk, 0, 1)
	local s = math.sin(phase + .34)
	local reach, rise = if sprint then .205 else .14, if sprint then .095 else .06
	local right = V(0.35, -0.06, -0.04):Lerp(V(0.355 - s * 0.03, 0.21 + s * rise, -0.08 - s * reach), k)
	local left = V(-0.33, -0.06, -0.02):Lerp(V(-0.33 - s * 0.035, 0.19 - s * rise, -0.10 + s * reach * 1.18), k)
	local run_pitch = -.38 + s * (if sprint then .19 else .12)
	return right, V(-1.0 + (run_pitch + 1.0) * k, 0.2, -0.06), left
end

-- Shoulder rotation drives the carry. The hands absorb the landing.
function Guns.sprint_pose(phase: number): (Vector3, Vector3)
	local swing = math.sin(phase + .34)
	local load = -math.cos(2 * phase - .88)
	return V(.099 - .034*swing, .337 + .016*load, -.388 + .022*swing),
		V(.19 - .042*load, .72 + .092*swing, -.08 + .052*swing)
end

-- Keep both wrists on their grips while the upper body curls over the knees.
function Guns.fold_pose(cf: CFrame, fold: number): CFrame
	return cf:Lerp(CFrame.new(.055,.465,-.363) * Mathx.euler(.06,1.31,-.1), fold)
end

function Guns.shoulder(kind: string): Vector3
	local at = Guns.AIMED[kind] or Guns.AIMED.rifle
	return at + V(.012,.065,-.059)
end

local box = Node.box

-- Коробка затвора с фасками и углублённым окном. Симметричные элементы
-- проходят сквозь корпус одной деталью и видны с обеих сторон.
local graphite, satin = C(0.065, 0.075, 0.095), C(0.39, 0.43, 0.48)
-- Shared finish and centered profiles. Detail nodes inherit animation and visibility.
local finishArt = {
	sand = C(.68,.57,.405), bronze = C(.47,.385,.27), iron = C(.255,.275,.29),
	carbon = C(.145,.16,.18), rubber = C(.064,.074,.086), nickel = C(.55,.59,.62),
	walnut = C(.42,.255,.155), sage = C(.33,.37,.295), copper = C(.67,.33,.18),
}
local function panel(parent, w, h, d, y, z, color, angle, role)
	local part = box(parent,V(w,h,d),V(0,y,z),color,role or "trim")
	if angle then part.cf *= Mathx.rotX(angle) end
	return part
end

local function pin(parent, w, y, z, color)
	return panel(parent,w,.009,.009,y,z,color or finishArt.iron,.785)
end
local function receiver(node, width, height, length, y, z, finish)
	box(node, V(width, height, length), V(0, y, z), finish)
	for _, s in { -1, 1 } do
		local bevel = box(node, V(width * 0.28, height * 0.31, length * 0.94),
			V(s * width * 0.4, y + height * 0.38, z), finish)
		bevel.cf *= Mathx.rotZ(s * 0.6)
	end
	box(node, V(width + 0.005, height * 0.29, length * 0.44), V(0, y, z - length * 0.08), graphite, "trim")
	box(node, V(width + 0.008, height * 0.16, length * 0.29), V(0, y, z - length * 0.125), satin, "trim")
	box(node, V(width + 0.016, height * 0.2, 0.016), V(0, y, z + length * 0.08), graphite, "mod")
end

local function vents(node, width, y, z, step, height, count)
	for i = 0, count - 1 do
		local slot = box(node, V(width, height, step * 0.48), V(0, y, z + step * i), graphite, "trim")
		slot.cf *= Mathx.rotX(-0.38)
	end
end

-- Кисти: цельный блок без пальцев, но посаженный так, что обхватывает то, за что держится
--   "trigger", "grip"  на рукояти (w её полуширина, d где её перёд)
--   "under"            снизу под цевьём (w полуширина цевья, d на сколько выше кисти его низ)
--   "cup"              левая поддерживает пистолет сбоку
--   "fist"             просто кулак: трос, стена, шприц
function Guns.reshape(hand, style: string, w: number?, d: number?)
	local key = `{style} {w} {d}`
	if hand.shape == key then
		return
	end
	hand.shape = key
	local color = hand.skin
	for _, child in hand.children do
		color = child.color
		child:destroy()
	end
	table.clear(hand.children)
	local half, at = w or 0.03, d or 0
	if style == "under" then
		box(hand, V(half * 2 + 0.042, 0.088, 0.122), V(0, at - 0.009, 0), color, "hand")
	elseif style == "trigger" or style == "grip" then
		local front = at - 0.016
		box(hand, V(half * 2 + 0.058, 0.108, 0.064 - front), V(0, 0, (0.064 + front) / 2), color, "hand")
	elseif style == "cup" then
		-- прижата к правой сбоку и чуть выступает вперёд: вместе это один хват, а не два кубика
		box(hand, V(0.075, 0.1, 0.12), V(0.004, -0.004, 0.008), color, "hand")
	else
		box(hand, V(0.12, 0.11, 0.116), Vector3.zero, color, "hand")
	end
end

-- Оружие не должно уходить в тело: если угол ствола оказался в туловище или голове,
-- всё оружие выталкивается вперёд или вбок, куда ближе
local SKIN_GAP = 0.012
-- насколько выстрел толкает тело
Guns.BODY_KICK = { rifle = 1.0, smg = 0.6, lmg = 0.8, revolver = 1.8, hunter = 1.8, shotgun = 2.8, sniper = 2.6 }
local function solids(model)
	local list = {}
	local function add(node, size: Vector3, at: Vector3)
		local scale = node.scale or Vector3.one
		table.insert(list, { cf = node.cf * CFrame.new(at * scale), half = size * scale / 2 })
	end
	add(model.chest, V(0.37, 0.25, 0.22), V(0, 0.375, 0))
	add(model.waist, V(0.31, 0.19, 0.2), V(0, 0.175, 0))
	add(model.head, V(0.25, 0.3, 0.245), V(0, 0.14, 0))
	for _, x in { -0.215, 0.215 } do
		add(model.chest, V(0.135, 0.115, 0.17), V(x, 0.442, 0))
	end
	return list
end

local function corners(node, cf: CFrame, out)
	local at = cf * node.cf
	if node.size and node.role ~= "hand" and node.visible then
		-- не только углы: длинный блок может зайти в тело боком
		local h = node.size / 2
		local steps = math.clamp(math.ceil(node.size.Z / 0.07), 1, 8)
		for x = -1, 1, 2 do
			for y = -1, 1, 2 do
				for i = 0, steps do
					table.insert(out, at * V(h.X * x, h.Y * y, h.Z * (2 * i / steps - 1)))
				end
			end
		end
	end
	for _, child in node.children do
		if child.role ~= "hand" and child.visible and not child.loose then
			corners(child, at, out)
		end
	end
end

function Guns.keep_out(parts, model, shoulder: number?, reload: number?)
	-- During reload the off-hand carries parts through the belt. Those parts
	-- must never push the receiver away from the torso.
	local weight = 1 - Mathx.smoothstep(0,.82,reload or 0)
	if weight <= 0 then return end
	local held = parts.node.cf
	local points = {}
	corners(parts.node, CFrame.identity, points)
	local boxes = solids(model)
	-- The stock can seat against the shoulder. Keep the receiver and barrel clear.
	if shoulder and shoulder > 0 then
		local cf = parts.node.cf
		for i,point in points do
			local rear = -(point-cf.Position):Dot(cf.LookVector)
			if rear > .18 then
				points[i] = point + cf.LookVector * ((rear-.18)*shoulder)
			end
		end
	end
	for _ = 1, 2 do
		local total = Vector3.zero
		for _, solid in boxes do
			local inverse = solid.cf:Inverse()
			local half = solid.half + Vector3.one * SKIN_GAP
			local forward, side = 0, 0
			for _, point in points do
				local q = inverse * point
				if math.abs(q.X) < half.X and math.abs(q.Y) < half.Y and math.abs(q.Z) < half.Z then
					local out_front = q.Z + half.Z
					local out_side = half.X - math.abs(q.X)
					if (shoulder and shoulder >= .75) or out_front <= out_side then
						forward = math.max(forward, out_front)
					else
						local need = if q.X < 0 then -out_side else out_side
						if math.abs(need) > math.abs(side) then
							side = need
						end
					end
				end
			end
			if forward > 0 or side ~= 0 then
				local shift = solid.cf:VectorToWorldSpace(V(side, 0, -forward))
				total += shift
				for i, point in points do
					points[i] = point + shift
				end
			end
		end
		if total == Vector3.zero then
			break
		end
		parts.node.cf += total
	end
	if weight < 1 then parts.node.cf = held:Lerp(parts.node.cf,weight) end
end

-- Задирает ствол вокруг затыльника: приклад стоит на месте, дуло прыгает вверх
local BUTT = V(0, 0.02, 0.26)
function Guns.climb(parts, angle: number)
	parts.node.cf = parts.node.cf * CFrame.new(BUTT) * CFrame.Angles(angle, 0, 0) * CFrame.new(-BUTT)
end

function Guns.hand(parent, at: Vector3, skin: Color3, style: string, w: number?, d: number?)
	local hand = Node.new(parent)
	hand.cf = CFrame.new(at)
	hand.skin = skin
	Guns.reshape(hand, style, w, d)
	return hand
end

-- Перекрасить кисть (скин персонажа)
function Guns.tint(hand, color: Color3)
	hand.skin = color
	for _, child in hand.children do
		child.color, child.base = color, color
	end
end

-- Эффектная перезарядка: поверх обычного наклона оружие подкидывают, крутят и подбивают.
-- Тайминг не меняется, всё посажено на доли той же перезарядки и на те же звуки.
-- ключ: { доля, поворот (вверх, вбок, крен), сдвиг }
local Z = Vector3.zero
local FLOURISH = {
	rifle = {
		{ 0, Z, Z }, { 0.07, V(0.05, 0, -0.25), V(0, 0.01, 0) }, { 0.17, V(0.35, -0.15, -0.65), V(0.03, 0.06, 0.02) },
		{ 0.23, V(0.5, 0.1, 0.5), V(0, 0.08, 0.02) }, { 0.28, V(0.3, 0.15, 0.3), V(0, 0.06, 0) },
		{ 0.44, V(0.6, -0.1, -0.2), V(-0.02, 0.11, 0.02) }, { 0.61, V(0.4, 0, 0.1), V(0, 0.07, 0) },
		{ 0.65, V(0.8, 0, 0.1), V(0, 0.14, 0.01) }, { 0.73, V(0.2, 0, -0.1), V(0, 0.04, 0) },
		{ 0.80, V(0.2, 0.25, -0.55), V(0.02, 0.03, 0.04) }, { 0.86, V(0.2, 0.25, -0.55), V(0.02, 0.03, 0.05) },
		{ 0.916, V(-0.12, -0.05, 0.16), V(0, -0.01, -0.04) }, { 0.95, V(0.07, 0, -0.06), Z }, { 1, Z, Z },
	},
	smg = {
		{ 0, Z, Z }, { 0.06, Z, Z }, { 0.16, V(0.2, 0.2, -0.5), V(0, 0.02, 0.02) },
		{ 0.24, V(0.75, 0.1, 0.2), V(0, 0.09, 0.04) }, { 0.30, V(0.95, 0.1, 0.4), V(0, 0.11, 0.05) },
		{ 0.42, V(0.45, -0.2, -0.4), V(0, 0.06, 0) }, { 0.60, V(0.4, -0.1, -0.2), V(0, 0.06, 0) },
		{ 0.64, V(0.75, 0, -0.05), V(0, 0.12, 0) }, { 0.72, V(0.3, 0.05, 0.1), V(0, 0.05, 0) },
		{ 0.78, V(0.25, 0.1, 0.5), V(0, 0.04, 0) }, { 0.835, V(-0.09, -0.1, -0.26), V(0, -0.01, -0.03) },
		{ 0.90, V(0.08, 0, 0.08), Z }, { 1, Z, Z },
	},
	hunter = {
		{ 0, Z, Z }, { 0.08, V(0.1, 0, -0.5), Z }, { 0.15, V(0.3, 0, -0.95), V(0, 0.04, 0.03) },
		{ 0.19, V(0.75, 0, 0.35), V(0, 0.09, 0.03) }, { 0.40, V(0.35, 0, 0), V(0, 0.06, 0.02) },
		{ 0.54, V(0.5, 0, 0.35), V(0, 0.07, 0.02) }, { 0.62, V(0.8, 0, 0.3), V(0, 0.13, 0.02) },
		{ 0.70, V(0.3, 0, 0.1), V(0, 0.05, 0.02) }, { 0.84, V(0.35, 0.2, -0.45), V(0, 0.04, 0.05) },
		{ 0.91, V(-0.22, 0, 0.1), V(0, 0, -0.06) }, { 1, Z, Z },
	},
	lmg = {
		{ 0, Z, Z }, { 0.06, V(0.05, 0, -0.15), Z }, { 0.20, V(0.25, 0.1, -0.45), V(0, 0.04, 0) },
		{ 0.25, V(0.4, 0.1, 0.3), V(0, 0.07, 0.02) }, { 0.44, V(0.3, -0.1, -0.2), V(0, 0.05, 0) },
		{ 0.56, V(0.55, 0, 0.1), V(0, 0.1, 0) }, { 0.62, V(0.15, 0, -0.1), V(0, 0.04, 0) },
		{ 0.79, V(0.3, 0, -0.1), V(0, 0.06, 0) }, { 0.82, V(-0.12, 0, 0), V(0, -0.04, 0) },
		{ 0.89, V(0.15, 0.2, -0.4), V(0, 0.02, 0.03) }, { 0.93, V(-0.14, -0.05, 0.2), V(0, 0, -0.08) }, { 1, Z, Z },
	},
	sniper = {
		{ 0, Z, Z }, { 0.05, V(0.1, 0, -0.25), Z }, { 0.11, V(0.35, 0.1, -0.65), V(0, 0.06, 0.02) },
		{ 0.30, V(0.45, 0, -0.5), V(0, 0.08, 0) }, { 0.42, V(0.3, 0, -0.45), V(0, 0.06, 0) },
		{ 0.45, V(0.5, 0, -0.45), V(0, 0.04, 0) }, { 0.52, V(0.3, 0, -0.45), V(0, 0.06, 0) },
		{ 0.55, V(0.52, 0, -0.45), V(0, 0.04, 0) }, { 0.62, V(0.3, 0, -0.45), V(0, 0.06, 0) },
		{ 0.65, V(0.55, 0, -0.45), V(0, 0.03, 0) }, { 0.71, V(0.3, 0, -0.3), V(0, 0.06, 0) },
		{ 0.76, V(0.75, 0.2, 0.35), V(0, 0.11, 0.04) }, { 0.84, V(0.2, 0.1, -0.4), V(0, 0.04, 0) },
		{ 0.92, V(-0.14, 0, 0.2), V(0, 0, -0.07) }, { 1, Z, Z },
	},
	-- дробовик заряжают по патрону: доли здесь от всей перезарядки
	shotgun = {
		{ 0, Z, Z }, { 0.08, V(0.3, 0, -0.55), V(0, 0.05, 0) }, { 0.45, V(0.22, 0, -0.45), V(0, 0.05, 0) },
		{ 0.80, V(0.28, 0, -0.55), V(0, 0.06, 0) }, { 0.90, V(0.6, 0.1, 0.55), V(0, 0.1, 0.02) },
		{ 0.96, V(-0.14, 0, -0.1), V(0, 0, -0.05) }, { 1, Z, Z },
	},
}
-- куда улетает пустой магазин: вправо, вверх, назад; и как крутится
Guns.TOSS = {
	rifle = { V(-2.6, 2.6, 0.6), V(3, 7, 15) },
	smg = { V(-1.1, 3.8, 2.0), V(17, 3, 5) },
	revolver = { V(2.0, 2.1, 0.4), V(12, 4, -14) },
	lmg = { V(-2.0, 1.7, 0.3), V(5, 6, 9) },
}
-- на какой доле перезарядки его откидывают и когда в руке уже новый
Guns.DROP_AT = { rifle = { 0.28, 0.45 }, smg = { 0.30, 0.48 }, revolver = { 0.19, 0.42 }, lmg = { 0.25, 0.48 } }

-- Поворот и сдвиг на доле t; третьим числом прокрутка пистолета на пальце
local function flourish(kind: string, t: number): (Vector3, Vector3, number)
	local list = FLOURISH[kind]
	local twirl = 0
	if kind == "hunter" then
		local k = Mathx.smoothstep(0.135, 0.40, t)
		twirl = if k < 1 then -2 * math.pi * k else 0
	end
	if not list or t <= 0 then
		return Z, Z, twirl
	end
	for i = 2, #list do
		if t <= list[i][1] then
			local a, b = list[i - 1], list[i]
			local k = Mathx.smoothstep(a[1], b[1], t)
			local scale = .44
			return a[2]:Lerp(b[2], k)*scale, a[3]:Lerp(b[3], k)*scale, twirl
		end
	end
	return Z, Z, twirl
end

-- Пистолет прокручивают на пальце: крутится ствол, а кисти остаются на месте
local Arsenal = require(script.Parent.Arsenal)
local reloadPoses = {
 -- pitch, yaw, roll, lift, pull back, second impulse time
 rifles={.14,.28,-.38,.04,.04,.73}, small={.27,-.16,-.51,.06,.02,.66},
 pistols={.44,.32,.26,.06,.08,.78}, shotguns={-.12,.17,.56,-.03,.08,.63},
 machine={-.24,-.26,-.32,-.05,.11,.80}, heavy={.36,.41,-.14,-.07,.15,.69},
 special={-.17,.13,.61,.025,.06,.70}, marksman={.09,-.34,.32,.01,.095,.84},
}
function Guns.flourish(kind,t)
 local a,b,spin=flourish(kind,t)
 local p=reloadPoses[Arsenal.category(kind)]
 if not p or t<=0 or t>=1 then return a,b,spin end
 local k=Mathx.smoothstep(0,.23,t)*(1-Mathx.smoothstep(p[6],1,t))
 local insert=math.max(0,1-math.abs(t-p[6])/.09)^2
 local pull=math.sin(math.pi*Mathx.smoothstep(.22,p[6],t))
 return a+V(p[1]*k+.13*insert,p[2]*pull,p[3]*k),b+V(-.045*pull,p[4]*k+.033*insert,p[5]*pull),spin
end
local TWIRL_AT = V(0, -0.045, 0.031)
-- выдвижной щит: раскрывается из середины, k 0..1
function Guns.deploy(plate, k: number)
	plate.visible = k > 0.03
	plate.scale = Vector3.new(math.max(k, 0.01), math.max(k, 0.01), 1)
end

function Guns.twirl(parts, angle: number)
	local turn = CFrame.new(TWIRL_AT) * CFrame.Angles(angle, 0, 0) * CFrame.new(-TWIRL_AT)
	local back = turn:Inverse()
	parts.node.cf = parts.node.cf * turn
	parts.left_hand.cf = back * parts.left_hand.cf
	if parts.right_hand then
		parts.right_hand.cf = back * parts.right_hand.cf
	end
end

-- Шприц стимулятора ------------------------------------------------------------
-- Игла смотрит по +X, кулак держит его за задний конец (начало координат)
Guns.INJECT_TIME = 0.55 -- вся анимация
Guns.INJECT_AT = 0.22 -- на этой секунде игла входит: отсюда и ускорение
Guns.INJECT_TOSS = 0.43 -- пустой шприц выбрасывают

local NECK = V(-0.06, 0.535, -0.015) -- левый бок шеи, в координатах корпуса
local STAB = V(1, 0.03, 0.06).Unit

function Guns.hookLauncher(parent)
	local node = Node.new(parent)
	node.nohit = true
	local dark, iron, blue = C(.065,.092,.13), C(.42,.54,.67), C(.15,.82,1)
	box(node,V(.07,.17,.073),V(0,.01,0),dark)
	box(node,V(.135,.12,.27),V(0,.11,-.085),dark)
	box(node,V(.09,.09,.16),V(0,.115,-.28),iron)
	box(node,V(.11,.11,.039),V(0,.115,-.29),blue)
	for _,side in {-1,1} do
		box(node,V(.019,.032,.17),V(side*.068,.12,-.08),blue)
	end
	local cup=Node.new(node)
	node.cup=cup
	local rubber=C(.96,.22,.13)
	box(cup,V(.092,.092,.074),V(0,.115,-.37),rubber)
	for i=0,9 do
		local turn=CFrame.new(0,.115,-.4)*CFrame.Angles(0,0,i*math.pi/5)
		box(cup,V(.072,.11,.032),Vector3.zero,rubber).cf=turn*CFrame.new(0,.089,-.018)*CFrame.Angles(-.6,0,0)
		box(cup,V(.093,.031,.034),Vector3.zero,C(.68,.065,.035)).cf=turn*CFrame.new(0,.135,-.056)
	end
	for i=0,3 do
		local spool = box(node,V(.177,.142,.06),V(0,.115,.008),iron)
		spool.cf *= Mathx.rotX(i*math.pi/4)
	end
	box(node,V(.19,.07,.07),V(0,.115,.008),dark)
	box(node,V(.194,.038,.038),V(0,.115,.008),blue)
	node.visible = false
	return node
end

function Guns.dart(parent)
	local node = Node.new(parent)
	node.nohit = true
	local BLACKOUT = C(.05,.06,.073)
	local steel,blue = C(.105,.13,.16),C(.075,.28,.42)
	box(node,V(.052,.15,.062),V(0,0,.009),BLACKOUT).cf *= Mathx.rotX(-.23)
	box(node,V(.066,.054,.21),V(0,.075,-.061),steel)
	box(node,V(.071,.047,.155),V(0,.114,-.065),C(.87,.57,.17))
	box(node,V(.069,.018,.2),V(0,.146,-.055),BLACKOUT)
	box(node,V(.076,.072,.036),V(0,.111,.022),blue)
	for _,s in {-1,1} do
		box(node,V(.012,.087,.033),V(s*.037,.108,-.154),steel)
		box(node,V(.012,.024,.088),V(s*.037,.141,-.196),blue)
		box(node,V(.007,.012,.104),V(s*.038,.111,-.061),C(.68,1,.08)).material=Enum.Material.Neon
	end
	box(node,V(.034,.033,.075),V(0,.109,-.18),BLACKOUT)
	box(node,V(.015,.048,.014),V(0,.028,-.096),steel)
	box(node,V(.015,.012,.067),V(0,.005,-.062),steel)
	return node
end

function Guns.dart_pose(model,gun,hand,t)
	local node = model.dartGun or Guns.dart(model.upper)
	model.dartGun = node
	node.visible = true
	local reach = math.clamp(t/.13,0,1)*math.clamp((.51-t)/.21,0,1)
	local kick = if t < .13 then 0 else math.exp(-17*(t-.13))
	local pos = V(-.26,.08+.29*reach+.055*kick,-.2-.34*reach+.085*kick)
	node.cf = CFrame.new(pos)*CFrame.Angles(-.93*(1-reach)+.32*kick+model.aim_pitch*.45,0,.49*(1-reach))
	gun.left_hand.visible = false
	if gun.guns then gun.guns[2].visible = false end
	hand.visible,hand.cf = true,node.cf
	model:reach_arm(1,pos)
end

function Guns.syringe(parent)
	local node = Node.new(parent)
	node.nohit = true
	local steel, white = C(0.6, 0.63, 0.68), C(0.92, 0.94, 0.97)
	local purple = C(0.74, 0.28, 1.0)
	local barrel = box(node, V(0.15, 0.064, 0.064), V(0.095, 0, 0), white)
	barrel.alpha = 0.62
	local liquid = box(node, V(0.13, 0.042, 0.042), V(0.1, 0, 0), purple)
	liquid.material = Enum.Material.Neon
	box(node, V(0.016, 0.1, 0.034), V(0.016, 0, 0), white)
	box(node, V(0.028, 0.04, 0.04), V(0.182, 0, 0), steel)
	box(node, V(0.062, 0.012, 0.012), V(0.226, 0, 0), white)
	local rod = box(node, V(0.08, 0.02, 0.02), V(-0.09, 0, 0), steel)
	local thumb = box(node, V(0.02, 0.058, 0.058), V(-0.135, 0, 0), purple)
	node.visible = false
	return { node = node, liquid = liquid, rod = rod, thumb = thumb }
end

-- push: насколько вдавлен поршень, жидкости остаётся всё меньше
function Guns.syringe_push(syringe, push: number)
	local length = 0.13 * (1 - 0.93 * push)
	syringe.liquid.size = V(length, 0.042, 0.042)
	syringe.liquid.cf = CFrame.new(0.165 - length / 2, 0, 0)
	syringe.rod.cf = CFrame.new(-0.09 + 0.05 * push, 0, 0)
	syringe.thumb.cf = CFrame.new(-0.135 + 0.05 * push, 0, 0)
end

local function along(t: number, list): Vector3
	for i = 2, #list do
		if t <= list[i][1] then
			return list[i - 1][2]:Lerp(list[i][2], Mathx.smoothstep(list[i - 1][1], list[i][1], t))
		end
	end
	return list[#list][2]
end

-- Укол на t-й секунде. rest: откуда ушла левая кисть и куда вернётся
-- Отдаёт: где кисть, как повёрнут шприц, поршень, виден ли он, наклон головы
function Guns.inject_pose(t: number, rest: Vector3): (Vector3, CFrame, number, boolean, number)
	local jab = NECK - STAB * 0.232
	local ready = jab - STAB * 0.2 + V(-0.02, 0.02, -0.08)
	local hand = along(t, {
		{ 0, rest }, { 0.07, V(-0.24, 0.07, -0.18) }, { 0.15, ready }, { 0.18, ready - STAB * 0.03 },
		{ Guns.INJECT_AT, jab }, { 0.38, jab }, { Guns.INJECT_TOSS, jab - STAB * 0.17 + V(-0.02, 0, -0.05) },
		{ Guns.INJECT_TIME, rest },
	})
	local aim = along(t, {
		{ 0, V(0.2, 0.9, -0.4) }, { 0.07, V(0.3, 0.9, -0.3) }, { 0.14, STAB }, { Guns.INJECT_TOSS, STAB },
		{ 0.5, V(0.2, 0.9, -0.4) },
	}).Unit
	local side = aim:Cross(Vector3.yAxis).Unit
	local turn = CFrame.fromMatrix(hand, aim, side:Cross(aim), side)
	local push = Mathx.smoothstep(Guns.INJECT_AT + 0.02, 0.37, t)
	local shown = t >= 0.05 and t < Guns.INJECT_TOSS
	local tilt = Mathx.smoothstep(0.07, Guns.INJECT_AT, t) * (1 - Mathx.smoothstep(0.37, 0.5, t))
	return hand, turn, push, shown, tilt
end

function Guns.rifle(parent, skin: Color3)
	local node = Node.new(parent)
	local dark, metal, sand = C(.085,.096,.115), C(.22,.255,.29), finishArt.sand
	local function tilt(size, pos, color, angle, role)
		local part = box(node,size,pos,color,role)
		part.cf *= Mathx.rotX(angle)
		return part
	end
	-- Split receiver and floating fore-end.
	receiver(node,.098,.079,.407,.031,.005,sand)
	box(node,V(.089,.064,.305),V(0,-.032,.024),metal,"wood")
	box(node,V(.096,.089,.133),V(0,-.052,-.096),dark)
	box(node,V(.105,.026,.153),V(0,.033,.011),dark)
	box(node,V(.11,.009,.071),V(0,.032,.029),metal)
	box(node,V(.077,.086,.306),V(0,.024,-.345),metal,"wood")
	box(node,V(.065,.027,.265),V(0,-.024,-.327),dark)
	box(node,V(.051,.014,.654),V(0,.076,-.145),dark)
	for i=0,4 do
		box(node,V(.081,.016,.034),V(0,.034,-.228-i*.054),dark)
	end
	for i=0,7 do
		box(node,V(.06,.009,.018),V(0,.086,.153-i*.04),metal)
	end
	local barrel = box(node,V(.036,.036,.159),V(0,.03,-.558),dark)
	box(node,V(.014,.047,.016),V(0,.082,-.46),dark)
	local nose = {
		box(node,V(.055,.055,.07),V(0,.03,-.625),metal,"accent"),
		box(node,V(.034,.034,.008),V(0,.03,-.658),dark),
	}
	box(node,V(.042,.028,.022),V(0,.098,.169),dark)
	local stock = {
		box(node,V(.06,.052,.234),V(0,.03,.301),dark),
		box(node,V(.083,.068,.162),V(0,.034,.385),sand,"wood"),
		tilt(V(.053,.034,.187),V(0,-.032,.374),metal,.46,"wood"),
		box(node,V(.078,.135,.04),V(0,-.016,.45),dark),
		box(node,V(.082,.154,.02),V(0,-.02,.478),metal,"trim"),
	}
	tilt(V(.054,.147,.066),V(0,-.118,.155),dark,-.3,"wood")
	box(node,V(.022,.015,.1),V(0,-.108,.081),dark)
	box(node,V(.019,.059,.014),V(0,-.084,.034),dark)
	tilt(V(.014,.036,.014),V(0,-.079,.089),metal,.27,"accent")
	panel(node,.093,.041,.117,-.057,-.104,metal,-.06)
	panel(node,.075,.016,.28,.066,-.343,dark)
	for j=0,5 do panel(node,.059,.009,.019,.082,-.21-j*.041,metal) end
	panel(node,.06,.085,.043,-.134,.161,metal,-.3)
	panel(node,.063,.016,.07,-.187,.176,dark,-.3)
	pin(node,.112,.049,.093)
	pin(node,.112,.01,-.159)
	panel(stock[4],.083,.028,.022,.024,0,finishArt.carbon)
	local mag = Node.new(node)
	mag.cf = CFrame.new(Guns.MAG_POS)
	box(mag,V(.061,.144,.095),V(0,.049,0),dark)
	local base = box(mag,V(.061,.115,.095),V(0,-.058,-.014),dark)
	base.cf *= Mathx.rotX(.23)
	for i=0,2 do
		box(mag,V(.064,.102,.008),V(0,.028,-.024+i*.024),metal)
	end
	local heel = box(mag,V(.069,.018,.102),V(0,-.112,-.027),sand,"accent")
	heel.cf *= Mathx.rotX(.23)
	local right = Guns.hand(node,Guns.RIGHT_HAND,skin,"trigger",.025,-.038)
	return {
		node = node, mag = mag,
		handle = box(node,V(.053,.026,.039),Guns.HANDLE_POS,dark,"accent"),
		left_hand = Guns.hand(node, Guns.LEFT_HAND, skin, "under", 0.055, 0.005),
		left_style = { "under", 0.055, 0.005 },
		right_hand = right,
		floorplate = heel.cf, mag_pos = Guns.MAG_POS, handle_pos = Guns.HANDLE_POS, left_rest = Guns.LEFT_HAND, muzzle = Guns.MUZZLE,
		right_rest = Guns.RIGHT_HAND, port = V(0.07, 0.05, 0.02),
		mag_size_block = V(0.07, 0.24, 0.11), stock = stock, barrel = barrel, nose = nose,
	}
end

function Guns.shotgun(parent, skin: Color3)
	local node = Node.new(parent)
	local steel = C(0.16, 0.16, 0.18)
	local polymer = finishArt.rubber
	local gold = finishArt.iron
	receiver(node, 0.115, 0.14, 0.3, 0, 0, C(0.29, 0.28, 0.27))
	box(node, V(.12,.007,.127), V(0, -0.043, 0), gold, "accent")
	local barrel = box(node, V(0.07, 0.07, 0.6), V(0, 0.04, -0.44), steel)
	box(node, V(0.05, 0.05, 0.48), V(0, -0.035, -0.38), steel)
	local nose = {
		box(node, V(0.079, 0.079, 0.05), V(0, 0.04, -0.72), gold, "accent"),
		box(node, V(0.02, 0.035, 0.03), V(0, 0.095, -0.72), gold, "accent"),
	}
	-- SPAS-12: vented heat shield, skeleton butt and ribbed sliding fore-end.
	local stock = Node.new(node)
	panel(stock,.065,.102,.045,-.012,.154,steel)
	panel(stock,.048,.024,.219,.022,.261,steel,.14)
	panel(stock,.038,.018,.218,-.052,.26,steel,.35)
	panel(stock,.081,.153,.022,-.057,.365,polymer)
	panel(stock,.026,.017,.089,-.125,.332,steel,-.18)
	for i=0,5 do pin(stock,.054,.031-i*.004,.193+i*.029,polymer) end
	panel(node,.065,.144,.078,-.119,.133,polymer,-.31,"wood")
	panel(node,.104,.063,.425,.048,-.36,finishArt.iron)
	for row=0,1 do
		for i=0,9 do panel(node,.108,.016,.023,.032+row*.03,-.546+i*.041,polymer) end
	end
	local pump = box(node,V(.117,.084,.216),Guns.PUMP_POS,polymer,"wood")
	for i=-4,4 do panel(pump,.124,.076,.01,-.004,i*.022,steel,.13) end
	panel(pump,.114,.017,.202,-.044,0,steel)
	panel(node,.066,.092,.03,.004,-.574,steel)
	panel(node,.059,.059,.029,-.035,-.61,finishArt.iron)
	panel(node,.049,.01,.405,.078,-.375,finishArt.carbon)
	panel(node,.025,.014,.108,-.106,.037,steel)
	panel(node,.022,.052,.014,-.085,-.013,steel)
	panel(node,.016,.039,.012,-.084,.044,gold,.3)
	pin(node,.121,-.015,.104)
	pin(node,.121,-.015,-.112)
	local right = Guns.hand(node, Guns.RIGHT_HAND, skin, "trigger", 0.035, -0.066)
	local shell = box(node, V(0.05, 0.05, 0.1), Vector3.zero, C(0.8, 0.1, 0.08), "shell")
	shell.visible = false
	return {
		node = node,
		pump = pump,
		left_hand = Guns.hand(node, Guns.PUMP_HAND, skin, "under", 0.0525, 0.047),
		left_style = { "under", 0.0525, 0.047 },
		right_hand = right,
		shell = shell,
		left_rest = Guns.PUMP_HAND, right_rest = Guns.RIGHT_HAND, muzzle = Guns.SG_MUZZLE, stock = { stock },
		barrel = barrel, nose = nose,
	}
end

-- Остальные пушки: у каждой свои места магазина, рукоятки затвора, рук, дула и выброса гильз
local function finish(parts, node, mag_at: Vector3, mag_size: Vector3, mag_color: Color3, handle_at: Vector3, left_at: Vector3, right_at: Vector3, muzzle: Vector3, skin: Color3, hands)
	parts.node = node
	parts.mag = box(node, mag_size, mag_at, mag_color)
	parts.handle = parts.handle or box(node, V(0.05, 0.035, 0.05), handle_at, mag_color, "accent")
	parts.left_style = hands.left
	parts.left_hand = Guns.hand(node, left_at, skin, table.unpack(hands.left))
	parts.right_hand = Guns.hand(node, right_at, skin, table.unpack(hands.right))
	parts.mag_pos, parts.handle_pos, parts.left_rest, parts.muzzle = mag_at, handle_at, left_at, muzzle
	parts.right_rest = right_at
	parts.mag_size_block = mag_size
	return parts
end

-- Группа блоков, которая двигается целиком: затвор, крышка
local function group(parent, at: Vector3)
	local node = Node.new(parent)
	node.cf = CFrame.new(at)
	return node
end

-- Томмиган М1928: деревянный приклад, передняя рукоять, ребристый ствол с компенсатором и барабан
function Guns.smg(parent, skin: Color3)
	local node = Node.new(parent)
	local blued, dark = C(.17,.19,.215), C(.09,.1,.115)
	local steel, brass = finishArt.iron, finishArt.bronze
	local wood, grain = finishArt.walnut, C(.31,.185,.105)
	local function solid(w, h, d, x, y, z, color, role)
		return box(node,V(w,h,d),V(x,y,z),color,role)
	end

	-- ствольная коробка, верхняя крышка и спусковая рама
	receiver(node, .08, .092, .32, .036, 0, blued)
	solid(.056,.012,.3, 0,.086,0, dark)
	solid(.064,.05,.14, 0,-.028,.085, blued)
	pin(node,.084,.012,.1,brass)
	pin(node,.084,.012,-.11)
	pin(node,.07,-.03,.11,steel)
	solid(.004,.012,.05, -.043,.012,.062, steel,"accent")
	solid(.016,.01,.07, 0,-.09,.055, dark)
	solid(.016,.042,.01, 0,-.07,.022, dark)
	solid(.01,.026,.01, 0,-.066,.05, steel,"accent")

	-- рукоятка взвода сверху: грибок на ножке ходит вдоль крышки
	local handle = Node.new(node)
	handle.cf = CFrame.new(0,.104,-.1)
	box(handle,V(.018,.02,.018),V(0,-.006,0),steel,"accent")
	box(handle,V(.036,.016,.028),V(0,.008,0),steel,"accent")

	-- целик Лаймана: две щёчки и перемычка с окном
	local rear = { solid(.044,.016,.05, 0,.098,.11, dark, "mod") }
	for _, side in {-1,1} do
		table.insert(rear, solid(.008,.056,.022, side*.019,.122,.11, dark,"mod"))
	end
	table.insert(rear, solid(.03,.008,.008, 0,.122,.11, steel,"accent"))

	-- ствол, рёбра охлаждения, хомут мушки и компенсатор Каттса
	local barrel = solid(.032,.032,.29, 0,.02,-.3, dark)
	for i = 0,6 do
		local z = -.176-i*.021
		solid(.058,.04,.009, 0,.02,z, steel,"mod")
		solid(.04,.058,.0088, 0,.02,z, steel,"mod")
	end
	local nose = {
		solid(.046,.046,.022, 0,.02,-.424, dark,"mod"),
		solid(.026,.022,.05, 0,.05,-.424, dark,"mod"),
		solid(.018,.022,.034, 0,.071,-.424, dark,"mod"),
		solid(.008,.062,.012, 0,.11,-.424, dark,"mod"),
		solid(.052,.05,.062, 0,.022,-.475, blued),
		solid(.022,.022,.004, 0,.02,-.508, C(.01,.01,.01),"accent"),
	}
	for i = 0,2 do
		table.insert(nose, solid(.03,.018,.008, 0,.039,-.458-i*.017, C(.02,.02,.025),"accent"))
	end

	-- деревянная планка под стволом: на ней стоит передняя рукоять
	solid(.054,.042,.16, 0,-.017,-.238, wood,"wood")
	solid(.058,.008,.15, 0,-.012,-.238, grain,"accent")
	local fore = Node.new(node)
	local function grip(w, h, d, y, color, role)
		return box(fore,V(w,h,d),V(0,y,-.245),color,role)
	end
	grip(.048,.014,.072,-.044,dark,"mod")
	grip(.042,.104,.048,-.1,wood,"wood")
	for i = 0,2 do grip(.048,.009,.052,-.076-i*.027,grain,"accent") end
	grip(.046,.012,.054,-.156,steel,"accent")

	-- пистолетная рукоять
	local pistol = box(node,V(.048,.108,.064),V(0,-.096,.118),wood,"wood")
	pistol.cf *= Mathx.rotX(-.28)
	panel(pistol,.053,.07,.04,-.004,0,grain,nil,"accent")

	-- приклад: шейка, гребень, пятка и затыльник
	local function tilted(w, h, d, y, z, angle, color, role)
		local part = solid(w,h,d, 0,y,z, color,role)
		part.cf *= Mathx.rotX(angle)
		return part
	end
	local stock = {
		tilted(.05,.064,.17,-.025,.23,.27,wood,"wood"),
		tilted(.058,.128,.12,-.062,.375,0,wood,"wood"),
		tilted(.052,.03,.13,-.008,.36,.12,grain,"wood"),
		tilted(.064,.142,.016,-.062,.442,0,steel,"accent"),
	}
	panel(stock[2],.062,.012,.09,.012,0,grain,nil,"accent")
	pin(stock[2],.064,-.02,.02,brass)

	local parts = finish({ port = V(0.06, 0.04, -0.02), stock = stock, barrel = barrel, nose = nose, handle = handle,
		fore = fore, rear = rear }, node, V(0, -.098, -.062), V(0.04, 0.05, 0.06), dark,
		V(0, .104, -.1), V(0, -.09, -.245), V(0, -0.11, 0.13), V(0, 0.02, -0.51), skin,
		{ left = { "grip", 0.021, -0.024 }, right = { "trigger", 0.025, -0.048 } })
	-- барабан: ось вдоль ствола, круглым он виден сзади и спереди
	local mag = parts.mag
	local drum = Node.new(mag)
	drum.cf = Mathx.rotY(math.pi/2)
	for i = 0,3 do
		local rim = box(drum,V(.104-i*.0004,.17,.071),Vector3.zero,blued)
		rim.cf *= Mathx.rotX(i*math.pi/4)
		local face = box(drum,V(.112-i*.0004,.13,.054),Vector3.zero,steel)
		face.cf *= Mathx.rotX(i*math.pi/4)
	end
	local hub = box(drum,V(.124,.052,.052),Vector3.zero,dark)
	hub.cf *= Mathx.rotX(.785)
	box(drum,V(.132,.016,.062),Vector3.zero,brass,"accent")
	for i = 0,5 do
		local a = i*math.pi/3
		pin(drum,.118,.047*math.sin(a),.047*math.cos(a),dark)
	end
	box(mag,V(.046,.044,.08),V(0,.084,0),blued,"mod")
	parts.drum = drum
	parts.mag_size_block = V(.17,.17,.11)
	return parts
end

-- Дигл: угловатый ствол с планкой, косая насечка на затворе, квадратная скоба и толстая чёрная рукоять
function Guns.revolver(parent, skin: Color3)
	local node = Node.new(parent)
	local chrome, shade = finishArt.nickel, C(.46,.495,.53)
	local iron, dark, black = finishArt.iron, finishArt.rubber, C(.08,.085,.095)
	local hole, red = C(.01,.01,.01), C(.78,.12,.09)

	-- неподвижный ствол: гранёный брус, под дулом срезанный подбородок
	panel(node,.076,.062,.24,.067,-.188,chrome,nil,"metal")
	panel(node,.0756,.04,.03,.078,-.321,chrome,nil,"metal")
	panel(node,.0752,.018,.036,.0535,-.317,chrome,.666,"metal")
	panel(node,.05,.022,.268,.108,-.202,chrome,nil,"metal")
	for _,side in {-1,1} do
		local bevel = box(node,V(.018,.02,.2678),V(side*.027,.1,-.202),chrome,"metal")
		bevel.cf *= Mathx.rotZ(side*.785)
	end
	panel(node,.032,.032,.004,.082,-.337,hole,nil,"accent")
	panel(node,.032,.032,.0038,.082,-.3372,hole,nil,"accent").cf *= Mathx.rotZ(.785)
	-- планка с зубьями
	panel(node,.042,.006,.214,.121,-.19,iron,nil,"mod")
	for i=0,6 do panel(node,.046,.011,.015,.128,-.282+i*.031,chrome,nil,"metal") end
	-- мушка
	panel(node,.026,.01,.028,.127,-.318,black,nil,"mod")
	panel(node,.012,.018,.018,.138,-.32,black,nil,"mod")
	-- круглый казённик виден сверху в окне затвора
	panel(node,.04,.044,.096,.096,-.018,shade,nil,"metal")
	panel(node,.026,.05,.0958,.096,-.018,chrome,nil,"metal")

	-- затвор: щёки, спинка и длинные боковины вдоль ствола, всё ездит вместе
	local center = V(0,.079,.02)
	local slide = group(node,center)
	local function ride(w,h,d,x,y,z,color,role)
		return box(slide,V(w,h,d),V(x,y,z)-center,color,role or "metal")
	end
	for _,side in {-1,1} do
		ride(.016,.082,.172,side*.029,.079,.02,chrome)
		ride(.006,.036,.216,side*.0395,.055,-.172,chrome)
		ride(.004,.005,.216,side*.0412,.0748,-.172,iron,"accent")
		-- косая насечка у задней части
		for i=0,4 do
			ride(.005,.06,.007,side*.0375,.077,.034+i*.015,iron,"accent").cf *= Mathx.rotX(-.32)
		end
		-- флажок предохранителя и целик
		ride(.008,.014,.046,side*.041,.108,.07,iron,"mod").cf *= Mathx.rotX(.12)
		ride(.009,.019,.019,side*.0415,.106,.09,shade,"mod").cf *= Mathx.rotX(.785)
		ride(.014,.014,.02,side*.015,.141,.092,black,"mod")
	end
	ride(.002,.009,.009,-.0385,.086,.076,red,"accent")
	ride(.043,.05,.1718,0,.062,.02,chrome)
	ride(.05,.036,.088,0,.102,.062,chrome)
	ride(.056,.012,.086,0,.122,.062,chrome)
	ride(.073,.074,.012,0,.075,.106,shade).cf *= Mathx.rotX(-.28)
	ride(.044,.012,.028,0,.131,.089,black,"mod")

	-- рамка: нижняя полка под стволом, «бобровый хвост», затворная задержка
	panel(node,.062,.028,.222,.023,-.184,chrome,nil,"metal")
	panel(node,.0618,.02,.03,.028,-.297,chrome,.6,"metal")
	panel(node,.068,.031,.19,.022,.012,chrome,nil,"metal")
	panel(node,.0702,.004,.188,.0365,.012,iron,nil,"accent")
	panel(node,.046,.017,.062,.026,.128,chrome,-.05,"metal")
	panel(node,.042,.014,.03,.017,.156,chrome,.45,"metal")
	box(node,V(.007,.013,.072),V(-.037,.026,.012),iron,"mod")
	pin(node,.076,.018,-.07,iron)
	pin(node,.074,-.012,.027,iron)
	-- курок
	panel(node,.018,.048,.019,.084,.119,iron,.42,"mod")
	panel(node,.024,.013,.03,.107,.132,iron,-.15,"mod")
	-- квадратная скоба с выступом спереди и крючок
	panel(node,.026,.092,.017,-.031,-.087,chrome,.08,"metal")
	panel(node,.0258,.032,.012,-.05,-.097,chrome,-.35,"metal")
	panel(node,.0262,.016,.118,-.074,-.031,chrome,nil,"metal")
	panel(node,.012,.048,.017,-.028,-.024,black,.22,"mod")
	panel(node,.0118,.015,.022,-.052,-.018,black,-.4,"mod")

	-- рукоять: стальные спинка и передняя кромка, на боках чёрные щёчки с насечкой и медальоном
	panel(node,.058,.196,.05,-.085,.05,chrome,-.05,"metal")
	panel(node,.0576,.196,.056,-.085,.09,chrome,-.14,"metal")
	panel(node,.07,.154,.07,-.09,.072,dark,-.1,"wood")
	panel(node,.0696,.074,.03,-.134,.104,dark,-.18,"wood")
	panel(node,.0712,.018,.07,-.092,.072,black,.7,"accent")
	for i=0,3 do panel(node,.0716,.005,.046,-.042-i*.031,.067+i*.003,iron,-.1,"accent") end
	panel(node,.0735,.026,.026,-.092,.072,iron,nil,"accent")
	panel(node,.0733,.026,.026,-.092,.072,iron,.785,"accent")
	panel(node,.066,.016,.094,-.182,.08,chrome,nil,"metal")

	local parts = { slide = slide, slide_pos = center, port = V(0.05, 0.11, -0.03) }
	parts.handle = box(node, V(0.001, 0.001, 0.001), V(0, 0.08, 0.02), dark)
	finish(parts, node, V(0, -0.1, 0.075), V(0.046, 0.168, 0.06), iron,
		V(0, 0.08, 0.02), V(-0.048, -0.092, 0.035), V(0.004, -0.095, 0.08), V(0, .082, -.34), skin,
		{ left = { "cup" }, right = { "trigger", 0.036, -0.049 } })
	parts.mag.cf *= Mathx.rotX(-.26)
	box(parts.mag,V(.064,.016,.092),V(0,-.09,0),black)
	-- светящиеся полосы VOLT
	parts.volt = { {V(.003,.008,.19),V(.0395,.05,-.19)}, {V(.003,.008,.19),V(-.0395,.05,-.19)} }
	return parts
end

-- Long Hunter: большой стальной револьвер одинарного действия с белой рукоятью «птичья голова».
-- Курок взводят после каждого выстрела (поза в Stance), барабан при этом проворачивается
function Guns.hunter(parent, skin: Color3)
	local n = Node.new(parent)
	local y = .069
	local NICKEL, DRUM, BONE = finishArt.nickel, C(.46,.495,.53), C(.8,.745,.625)
	local IRON, BLACK, BRONZE = finishArt.iron, C(.08,.085,.095), finishArt.bronze
	local BRASS, HOLE = C(.85,.66,.26), C(.01,.01,.01)
	-- рисуем крупно и сразу ужимаем к ладони: K вокруг точки хвата
	local K = .7
	local right, left = V(.004,-.099,.103), V(-.048,-.095,.055)
	local hold, pivot = V(0,-.12,.178), V(0,right.Y,right.Z)
	local function fit(at) return pivot + (at - hold) * K end
	local function put(w,h,d,x,py,z,color,role)
		return box(n,V(w,h,d)*K,fit(V(x,py,z)),color,role or "metal")
	end
	local function tilted(w,h,d,py,z,angle,color,role)
		local block = put(w,h,d,0,py,z,color,role)
		block.cf *= Mathx.rotX(angle)
		return block
	end
	-- восьмигранник из двух скрещённых брусков
	local function round(wide,tall,depth,py,z,color,role)
		put(wide,tall*.68,depth,0,py,z,color,role)
		return put(wide*.68,tall,depth*.998,0,py,z,color,role)
	end

	-- ствол: толстый восьмигранник, тёмное кольцо у дула и у рамки
	local tip, back = -.6, -.115
	round(.08, .08, back - tip, y, (tip + back) / 2, NICKEL, "metal")
	round(.09, .09, .034, y, tip + .017, IRON, "mod")
	round(.094, .094, .03, y, -.135, IRON, "mod")
	put(.036, .036, .004, 0, y, tip + .001, HOLE, "accent")
	for _, side in { -1, 1 } do
		put(.004, .018, .27, side * .0395, y, -.33, IRON, "accent")
	end
	-- мушка
	put(.032, .018, .1, 0, .112, tip + .07, IRON, "mod")
	put(.022, .018, .062, 0, .128, tip + .058, IRON, "mod")
	put(.014, .022, .03, 0, .145, tip + .044, BLACK, "mod")
	-- шомпол: тёмная трубка с крупной головкой
	round(.034, .034, .24, .012, -.235, IRON, "mod")
	round(.048, .048, .04, .012, -.37, NICKEL, "metal")
	put(.016, .03, .026, 0, .029, -.33, NICKEL, "metal")

	-- рамка крупными блоками
	put(.08, .156, .038, 0, .057, -.107, NICKEL, "metal")
	put(.066, .03, .22, 0, .12, -.004, NICKEL, "metal")
	put(.074, .05, .2, 0, -.044, -.026, NICKEL, "metal")
	put(.092, .11, .038, 0, .044, .058, NICKEL, "metal")
	put(.072, .14, .036, 0, .045, .068, NICKEL, "metal")
	put(.07, .108, .052, 0, -.02, .072, NICKEL, "metal")
	for _, side in { -1, 1 } do
		put(.004, .024, .11, side * .038, -.044, -.04, IRON, "accent")
	end
	tilted(.082, .016, .016, -.044, .044, .785, BRONZE, "accent")
	tilted(.078, .016, .016, .012, .062, .785, IRON, "accent")
	-- целик
	put(.052, .012, .052, 0, .139, .062, BLACK, "mod")
	for _, side in { -1, 1 } do
		put(.016, .016, .022, side * .022, .151, .074, BLACK, "mod")
	end
	-- курок на оси внизу: взведён назад (ниже линии прицела), после выстрела падает вперёд
	local spin_at = V(0, .068, .072)
	local hammer = group(n, fit(spin_at))
	local function part(w,h,d,at,angle,color)
		local block = box(hammer,V(w,h,d)*K,(at - spin_at)*K,color,"mod")
		block.cf *= Mathx.rotX(angle)
	end
	part(.03, .064, .036, V(0,.095,.094), .55, IRON)
	part(.036, .02, .056, V(0,.12,.126), -.22, IRON)
	-- спусковая скоба и крючок
	put(.032, .016, .086, 0, -.118, .052, NICKEL, "metal")
	put(.032, .056, .018, 0, -.09, .012, NICKEL, "metal")
	put(.032, .056, .018, 0, -.09, .092, NICKEL, "metal")
	tilted(.018, .05, .018, -.082, .056, .3, IRON, "accent")

	-- рукоять: из-за рамки уходит назад, дугой вниз и расширяется к плоской пятке.
	-- Точки { y, z }: спина и передняя кромка, между ними заполнение
	local spine = { { -.006, .084 }, { .002, .132 }, { -.028, .19 }, { -.108, .238 }, { -.227, .28 } }
	local face = { { -.074, .09 }, { -.078, .132 }, { -.12, .162 }, { -.186, .178 }, { -.254, .187 } }
	local wide, drawn = .074, 0
	-- накладка от точки a к точке b; inward: с какой стороны от кромки тело
	local function slab(a, b, depth, inward, width, color, role)
		local dy, dz = a[1] - b[1], a[2] - b[2]
		local angle = math.atan2(dz, dy)
		drawn += 1
		tilted(width - drawn * .00008, math.sqrt(dy * dy + dz * dz) + .003, depth,
			(a[1] + b[1]) / 2 - math.sin(angle) * inward * depth / 2,
			(a[2] + b[2]) / 2 + math.cos(angle) * inward * depth / 2, angle, color, role)
	end
	for i = 1, #spine - 1 do
		slab(spine[i], spine[i + 1], .034, -1, wide, BONE, "wood")
		slab(face[i], face[i + 1], .034, 1, wide, BONE, "wood")
		-- тёмная проставка по передней кромке
		slab(face[i], face[i + 1], .01, -1, .034, BLACK, "mod")
	end
	slab(face[#face], { -.236, .279 }, .034, 1, wide, BONE, "wood")
	local core = { { -.04, .088, .056 }, { -.038, .134, .064 }, { -.076, .175, .062 }, { -.148, .209, .06 }, { -.226, .232, .06 } }
	for i = 1, #core - 1 do
		slab(core[i], core[i + 1], core[i + 1][3], 0, wide, BONE, "wood")
	end
	tilted(wide + .008, .022, .022, -.108, .202, .785, BRONZE, "accent")

	-- тёмный зазор вокруг барабана, чтобы окно рамки читалось
	put(.036, .006, .14, 0, .103, -.025, HOLE, "accent")
	put(.036, .006, .14, 0, -.019, -.025, HOLE, "accent")

	-- гладкий барабан на пять камор: откидывается и крутится на перезарядке и взводе
	local center = fit(V(0,.041,-.027))
	local drum = group(n,center)
	local loader = group(n,center)
	loader.visible = false
	local function chamber(holder,w,h,d,at,color,role)
		return box(holder,V(w,h,d)*K,at*K,color,role)
	end
	for i = 0, 4 do
		local spin = Mathx.rotZ(i * math.pi * .4)
		chamber(drum,.122 - i * .0003, .0396, .122 - i * .0003, Vector3.zero, DRUM, "metal").cf *= spin
		local at = spin * V(0, .034, 0)
		chamber(drum,.028, .028, .006, V(at.X, at.Y, .064), BRASS, "shell")
		chamber(drum,.026, .026, .004, V(at.X, at.Y, -.063), HOLE, "accent")
		local notch = chamber(drum,.05, .005, .018, Vector3.zero, IRON, "accent")
		notch.cf = spin * CFrame.new(V(0, .061, .034) * K)
		chamber(loader,.022,.022,.067,spin*V(0,.033,0),finishArt.bronze,"shell")
	end
	chamber(loader,.096,.096,.024,V(0,0,.045),finishArt.rubber,"trim")
	chamber(loader,.04,.04,.035,V(0,0,.071),IRON,"trim")

	local volt = V(.044 * K, 0, 0)
	return {node=n, cylinder=drum, cylinderAt=center, loader=loader, muzzle=fit(V(0,y,tip-.003)),
		hammer=hammer, hammer_pos=fit(spin_at), spur=V(0,.06,.06)*K,
		volt={ {V(.003,.008,.2),fit(V(0,y-.022,-.32))+volt}, {V(.003,.008,.2),fit(V(0,y-.022,-.32))-volt} },
		left_rest=left, right_rest=right, left_hand=Guns.hand(n,left,skin,"cup"),
		right_hand=Guns.hand(n,right,skin,"trigger",.036,-.049)}
end

function Guns.fiveseven(parent, skin: Color3)
	local node = Node.new(parent)
	local frame, dark = finishArt.sand, finishArt.rubber
	local steel, bronze = finishArt.iron, finishArt.bronze
	-- Two-tone polymer frame, full-length slide and recessed controls.
	panel(node,.069,.046,.346,.001,-.043,frame,0,"wood")
	panel(node,.062,.032,.136,-.022,-.131,frame)
	for i=0,2 do panel(node,.068,.011,.014,-.037,-.167+i*.029,dark) end
	panel(node,.021,.014,.101,-.078,-.018,frame)
	panel(node,.021,.052,.016,-.053,-.067,frame,.16)
	panel(node,.014,.039,.014,-.041,-.015,dark,.31)
	panel(node,.064,.175,.094,-.095,.079,frame,-.26,"wood")
	local pad = panel(node,.069,.124,.076,-.101,.079,bronze,-.26,"mod")
	for i=-3,3 do panel(pad,.071,.005,.056,i*.014,0,frame,.18) end
	pin(node,.073,-.005,.046,dark)
	panel(node,.074,.016,.047,.004,-.027,dark,.24)
	panel(node,.046,.046,.25,.059,-.097,steel)
	panel(node,.031,.031,.004,.059,-.223,dark)
	local slide = group(node,V(0,.055,.045))
	panel(slide,.072,.062,.347,0,-.082,dark)
	panel(slide,.051,.016,.321,.036,-.074,steel)
	panel(slide,.075,.026,.076,.011,-.085,steel)
	for i=0,5 do panel(slide,.075,.038,.007,0,.005+i*.014,steel,.24) end
	for _,s in {-1,1} do
		box(slide,V(.015,.023,.018),V(.019*s,.053,.071),dark)
		box(slide,V(.007,.007,.004),V(.019*s,.057,.082),finishArt.nickel,"accent")
	end
	panel(slide,.012,.021,.021,.049,-.224,dark)
	panel(slide,.009,.009,.005,.056,-.212,bronze,0,"accent")
	local parts = { slide = slide, slide_pos = V(0, 0.055, 0.045), port = V(0.06, 0.095, 0.0) }
	parts.handle = box(node, V(0.001, 0.001, 0.001), V(0, 0.055, 0.045), dark)
	finish(parts, node, V(0, -0.104, 0.08), V(0.046, 0.158, 0.062), dark,
		V(0, 0.055, 0.045), V(-0.032, -0.15, 0.108), V(0.006, -0.112, 0.116), V(0, .059, -.226), skin,
		{ left = { "cup" }, right = { "trigger", 0.028, -0.082 } })
	-- пятка магазина ездит вместе с ним: видно, что выбросил и вставил
	parts.mag.cf *= Mathx.rotX(-.26)
	box(parts.mag,V(.067,.016,.089),V(0,-.081,0),dark)
	return parts
end

function Guns.lmg(parent, skin: Color3)
	local node = Node.new(parent)
	local dark = C(0.13, 0.14, 0.12)
	local olive = finishArt.sage
	local brass = C(0.83, 0.64, 0.24)
	receiver(node, 0.13, 0.14, 0.46, -0.015, 0.02, olive)
	for i=0,3 do panel(node,.078,.015,.023,.023,-.616+i*.043,finishArt.rubber) end
	box(node, V(0.072, 0.072, 0.45), V(0, 0.02, -0.43), dark)
	local barrel = box(node, V(0.042, 0.042, 0.2), V(0, 0.02, -0.73), dark)
	local nose = { box(node, V(0.085, 0.085, 0.07), V(0, 0.02, -0.83), dark, "accent") }
	box(node, V(0.11, 0.1, 0.24), V(0, -0.01, -0.33), olive, "accent")
	box(node, V(0.025, 0.2, 0.03), V(-0.06, -0.11, -0.66), dark)
	box(node, V(0.025, 0.2, 0.03), V(0.06, -0.11, -0.66), dark)
	local lmg_stock = {
		box(node, V(0.09, 0.13, 0.26), V(0, -0.035, 0.37), dark, "wood"),
		box(node, V(0.094, 0.15, 0.03), V(0, -0.035, 0.5), dark),
	}
	box(node, V(0.035, 0.035, 0.2), V(0, 0.16, -0.3), dark)
	box(node, V(.03,.113,.03), V(0,.097,-.39), dark)
	local grip = box(node, V(0.055, 0.12, 0.07), V(0, -0.13, 0.15), dark, "wood")
	grip.cf = grip.cf * Mathx.rotX(-0.25)
	panel(node,.078,.105,.065,-.009,.231,dark)
	panel(lmg_stock[1],.095,.055,.194,.005,.012,olive)
	panel(lmg_stock[1],.087,.026,.153,.071,.016,finishArt.carbon)
	panel(node,.148,.055,.032,.014,-.655,dark)
	for _,side in {-1,1} do
		box(node,V(.038,.019,.052),V(side*.06,-.206,-.66),finishArt.carbon)
	end
	panel(node,.112,.014,.185,.021,-.332,finishArt.iron)
	panel(node,.033,.108,.025,.096,-.217,dark,-.14)
	panel(grip,.061,.071,.044,-.003,0,finishArt.iron)
	panel(node,.021,.015,.118,-.104,.063,dark)
	panel(node,.014,.064,.014,-.079,.012,dark)
	pin(node,.138,-.04,.138,brass)
	pin(node,.138,-.04,-.164,brass)
	box(node,V(.129,.043,.144),V(-.011,-.091,-.071),dark)
	local cover = group(node, V(0, 0.065, 0.2))
	box(cover, V(0.136, 0.04, 0.27), V(0, 0, -0.135), olive)
	box(cover, V(0.06, 0.028, 0.2), V(0, 0.032, -0.14), dark, "accent")
	local belt = group(node, V(-0.07, 0.02, -0.07))
	for i = 0, 4 do
		box(belt, V(0.028, 0.022, 0.085), V(-0.006 - 0.01 * math.sin(i * 0.8), 0.02 - i * 0.036, 0), brass, "shell")
	end
	local parts = finish({ cover = cover, cover_pos = V(0, 0.065, 0.2), belt = belt, port = V(0.08, 0.0, 0.0), stock = lmg_stock,
		barrel = barrel, nose = nose }, node,
		V(-0.035, -0.19, -0.07), V(0.17, 0.19, 0.17), C(0.28, 0.32, 0.17),
		V(0.085, 0.01, 0.06), V(0, -0.11, -0.3), V(0, -0.135, 0.17), V(0, 0.02, -0.87), skin,
		{ left = { "under", 0.055, 0.05 }, right = { "trigger", 0.028, -0.055 } })
	panel(parts.mag,.18,.022,.18,-.087,0,dark)
	panel(parts.mag,.18,.021,.18,.073,0,dark)
	panel(parts.mag,.175,.094,.119,0,0,olive)
	panel(parts.mag,.179,.012,.077,.022,0,dark)
	return parts
end

-- Kar98k: длинное дерево, открытый прицел и поворотный затвор
function Guns.sniper(parent, skin: Color3)
	local node = Node.new(parent)
	local metal = C(0.13, 0.13, 0.14)
	local wood = C(.49,.314,.184)
	local dark_wood = finishArt.walnut
	local brass = C(0.85, 0.66, 0.26)
	box(node, V(0.074, 0.092, 0.26), V(0, -0.008, 0.04), dark_wood, "wood")
	box(node, V(0.066, 0.07, 0.52), V(0, -0.012, -0.34), wood, "wood")
	box(node, V(0.05, 0.028, 0.4), V(0, 0.034, -0.34), dark_wood, "wood")
	box(node, V(0.075, 0.033, 0.23), V(0, -0.037, -0.246), dark_wood, "wood")
	panel(node,.069,.011,.217,-.008,-.287,dark_wood)
	box(node, V(0.03, 0.03, 0.56), V(0, 0.038, -0.82), metal)
	box(node, V(0.076, 0.09, 0.028), V(0, 0.0, -0.44), metal, "accent")
	box(node, V(0.074, 0.084, 0.022), V(0, -0.004, -0.59), metal, "accent")
	box(node, V(0.05, 0.036, 0.22), V(0, 0.054, 0.04), metal)
	box(node, V(0.04, 0.026, 0.075), V(0, 0.072, -0.14), metal)
	box(node, V(0.012, 0.022, 0.012), V(-0.012, 0.094, -0.11), metal)
	box(node, V(0.012, 0.022, 0.012), V(0.012, 0.094, -0.11), metal)
	box(node, V(0.009, 0.042, 0.012), V(0, 0.076, -1.07), metal)
	box(node, V(0.012, 0.05, 0.022), V(-0.02, 0.078, -1.07), metal)
	box(node, V(0.012, 0.05, 0.022), V(0.02, 0.078, -1.07), metal)
	box(node, V(0.018, 0.012, 0.09), V(0, -0.082, 0.07), metal)
	box(node, V(0.014, 0.03, 0.012), V(0, -0.064, 0.075), metal)
	local neck = box(node, V(0.066, 0.085, 0.14), V(0, -0.045, 0.21), wood, "wood")
	neck.cf = neck.cf * Mathx.rotX(-0.32)
	local butt = box(node, V(0.072, 0.135, 0.26), V(0, -0.078, 0.39), wood, "wood")
	butt.cf = butt.cf * Mathx.rotX(-0.08)
	local plate = box(node, V(0.076, 0.145, 0.022), V(0, -0.089, 0.525), metal)
	panel(butt,.078,.075,.212,-.005,.014,dark_wood)
	panel(butt,.066,.023,.163,.068,.018,finishArt.carbon)
	panel(neck,.07,.04,.087,-.006,.008,dark_wood)
	panel(node,.066,.053,.296,.032,.006,metal)
	panel(node,.071,.016,.155,.037,-.021,finishArt.iron)
	panel(node,.052,.044,.107,.026,-.654,finishArt.carbon)
	panel(node,.04,.04,.032,.038,-1.082,finishArt.iron)
	panel(node,.08,.019,.131,-.057,-.041,metal)
	panel(node,.016,.043,.012,-.066,.032,metal,.29)
	pin(node,.08,-.027,.091,brass)
	pin(butt,.082,-.005,.087,brass)
	pin(node,.073,-.009,-.385,brass)
	local bolt = group(node, V(0, 0.05, 0.08))
	box(bolt, V(0.075, 0.018, 0.018), V(0.056, -0.004, 0), metal)
	box(bolt, V(0.034, 0.034, 0.034), V(0.098, -0.014, 0), metal, "accent")
	box(bolt, V(0.03, 0.03, 0.05), V(0, 0.006, 0.075), metal)
	local clip = group(node, V(0, 0.13, 0.02))
	box(clip, V(0.022, 0.015, 0.085), V(0, 0.05, 0), metal)
	for i = 0, 3 do
		box(clip, V(0.016, 0.022, 0.08), V(0, 0.03 - i * 0.024, 0), brass, "shell")
	end
	clip.visible = false
	local parts = { bolt = bolt, bolt_pos = V(0, 0.05, 0.08), clip = clip, clip_pos = V(0, 0.13, 0.02), port = V(0.05, 0.08, 0.04),
		stock = { butt, plate } }
	parts.handle = box(node, V(0.001, 0.001, 0.001), V(0, 0.038, 0.08), metal)
	return finish(parts, node, V(0, -0.02, 0.02), V(0.04, 0.03, 0.12), metal,
		V(0, 0.038, 0.08), V(0, -0.085, -0.28), V(0, -0.095, 0.2), V(0, 0.038, -1.11), skin,
		{ left = { "under", 0.033, 0.038 }, right = { "under", 0.033, 0.008 } })
end

-- Обвесы ---------------------------------------------------------------------

local RED = C(1.0, 0.08, 0.05)
local BLACKOUT = C(0.07, 0.07, 0.08)
local TAPE = C(0.82, 0.62, 0.16)
local RUBBER = C(0.1, 0.09, 0.09)
local SHADE_GRIP = C(0.16, 0.17, 0.19)
local BEAM_RANGE = 40.0

-- места крепления на каждом стволе, в его координатах (вперёд это -Z)
local ANCHORS = {
	rifle = { top = V(0, .0905, -.007), tip = V(0, 0.03, -0.662), grip = V(0,-.0375,-.34),
		stock = {.2085,.488,.020,-.060,.082,.154} },
	shotgun = { top = V(0, 0.070, 0.02), tip = V(0, 0.04, -0.745), laser = V(-.072,.048,-.5), tube = V(0, -0.035, -0.62), stock = {.15,.376,-.021,-.093,.081,.153} },
	smg = { top = V(0, 0.092, -.018), tip = V(0, 0.02, -0.506), grip = V(0,-.038,-.245),
		laser = V(-.054,.003,-.209), stock = {.16,.45,.005,-.133,.064,.142} },
	revolver = { top=V(0,.133,-.19), tip=V(0,.082,-.337), laser=V(0,.002,-.2) },
	-- модель меньше чертежа: точки сняты с уменьшенной
	hunter = { top=V(0,.0795,-.03), tip=V(0,.0333,-.44), laser=V(0,-.0402,-.1616) },
	fiveseven = { top=V(0,.099,.015), tip=V(0,.059,-.225), laser=V(0,-.051,-.138) },
	lmg = { tip = V(0, 0.02, -0.865), grip = V(0,-.060,-.39), laser = V(-.073,.013,-.33), stock = {.24,.515,.005,-.075,.094,.15} },
	sniper = { tip = V(0, 0.038, -1.1), laser = V(-0.055, 0.0, -0.44), stock = {.26,.536,-.057,-.122,.076,.145} },
}

-- Дульный срез ствола. seat: откуда начинается надульник, y: ось ствола, bore: толщина.
-- Всё родное у оси дальше cut это старый кончик: с надульником он прячется
local CROWN = {
	rifle = { seat=-.636, y=.03, bore=.036, cut=-.6 },
	ak = { seat=-.72, y=.021, bore=.034, cut=-.73 },
	burst = { seat=-.68, y=.02, bore=.03, cut=-.69 },
	smg = { seat=-.445, y=.02, bore=.032, cut=-.44 },
	vector = { seat=-.407, y=.042, bore=.043, cut=-.36 },
	mp7 = { seat=-.307, y=.033, bore=.046, cut=-.28 },
	mp5 = { seat=-.459, y=.033, bore=.046, cut=-.43 },
	fal = { seat=-.89, y=.033, bore=.046, cut=-.86 },
	awp = { seat=-1.04, y=.033, bore=.046, cut=-.96 },
	sniper = { seat=-1.098, y=.038, bore=.031, cut=-1.08 },
	lmg = { seat=-.83, y=.02, bore=.042, cut=-.8 },
	revolver = { seat=-.336, y=.082, bore=.046, cut=-.33 },
	fiveseven = { seat=-.222, y=.059, bore=.031, cut=-.221 },
	shotgun = { seat=-.74, y=.04, bore=.07, cut=-.7 },
	autoshotgun = { seat=-.537, y=.028, bore=.067, cut=-.51 },
	doublebarrel = { seat=-.54, y=.058, bore=.044, cut=-.52 },
	duals = { seat=-.336, y=.042, bore=.048, cut=-.337 },
}

-- Grip center Y/Z, wrap width/depth and pitch for non-standard handles.
local WRAPS = {
	revolver={-.092,.072,.075,.108,-.1}, fiveseven={-.106,.082,.075,.101,-.26},
	hunter={-.1144,.1254,.0546,.0644,-.42},
	shotgun={-.119,.133,.071,.084,-.31}, doublebarrel={-.038,.16,.074,.148,-.28},
	sniper={-.052,.17,.073,.15,-.28}, smg={-.098,.118,.05,.064,-.28},
	vector={-.086,.131,.066,.062,-.23},
	minigun={-.115,.14,.057,.063,-.2}, lmg={-.13,.15,.062,.078,-.25},
}
for _,id in {"awp","badger","mp5","mp7","fal","val"} do
	WRAPS[id] = {-.103,.133,.064,.076,if id=="mp7" then -.09 else -.28}
end

local SIGHT_SIZE = { fiveseven = .8, revolver = .82, hunter = .66, lmg = 1.08, autoshotgun = 1.08, minigun = 1.1, launcher = 1.08 }
-- где у магазина донышко, если модель сама этого не говорит
local HEEL = { fiveseven = CFrame.new(0,-.081,0), smg = CFrame.new(0,-.085,0) }

-- Куда встать руке с обвесом и где дуло. Снимает прошлые обвесы
local function strip(parts)
	for _, node in parts.added or {} do
		node:remove()
	end
	if parts.rig then
		parts.rig:remove()
		parts.rig = nil
	end
	for _, node in parts.hidden or {} do
		node.visible = true
	end
	parts.optic = parts.scopeAxis
	parts.added, parts.hidden, parts.beam, parts.emitter = {}, {}, nil, nil
	parts.base = parts.base or { muzzle = parts.muzzle, left = parts.left_rest, mag = parts.mag_size_block,
		guard = parts.guard, tip = parts.tip, pilot = parts.pilot }
	parts.muzzle, parts.left_rest, parts.mag_size_block = parts.base.muzzle, parts.base.left, parts.base.mag
	parts.guard, parts.tip, parts.pilot = parts.base.guard, parts.base.tip, parts.base.pilot
	parts.offhand = nil
	if parts.originalTips then parts.muzzles = parts.originalTips end
end

function Guns.attach(parts, gun: string, equipped)
	if parts.node.paintMarks then
		for _,mark in parts.node.paintMarks do mark:remove() end
	end
	parts.node.paintMarks,parts.node.lookKey=nil,nil
	parts.node.decorBodies=parts.guns
	strip(parts)
	parts.node.finish = equipped.finish
	parts.node.volt = parts.volt ~= nil and require(script.Parent.Config).values.volt
	parts.node.surfacesReady=nil
	parts.node.weaponKind=gun
	local at = ANCHORS[gun]
	local node = parts.node
	local function add(parent, size: Vector3, pos: Vector3, color: Color3, role: string?)
		local block = box(parent, size, pos, color, role or "metal")
		table.insert(parts.added, block)
		return block
	end
	local function neon(parent, size: Vector3, pos: Vector3, color: Color3, alpha: number?)
		-- роль glass: скин такие блоки не перекрашивает
		local block = add(parent, size, pos, color, "glass")
		block.material = Enum.Material.Neon
		block.alpha = alpha or 0
		return block
	end
	local function sleeve(parent, center, radius, depth, width, tint)
		-- Flat facets share edges, leaving the optical axis open.
		for i = 0, 11 do
			local angle = i * math.pi / 6
			local wall = add(parent, V(2*(radius+width/2)*math.tan(math.pi/12),width,depth), center, tint, "mod")
			wall.cf *= Mathx.rotZ(angle) * CFrame.new(0,radius,0)
		end
	end

	-- встроенное в конверсию поверх не вешается, даже если осталось в сохранённом наборе
	if equipped.kit then
		equipped = table.clone(equipped)
		for slot, mod in table.clone(equipped) do
			if slot ~= "finish" and Mods.blocked(equipped, slot, mod) then equipped[slot] = nil end
		end
	end
	-- конверсия идёт первой: остальные обвесы садятся уже на новый перед
	local kit = {}
	if equipped.kit then
		kit = Kits.build(equipped.kit, { parts = parts, gun = gun, add = add, hide = function(block)
			if block.visible then
				block.visible = false
				table.insert(parts.hidden, block)
			end
		end })
		if kit.muzzle then parts.muzzle = kit.muzzle end
		if kit.left then parts.left_rest = kit.left end
		-- щит, конец клинка и запальник конверсии
		parts.guard, parts.tip, parts.pilot = kit.guard or parts.guard, kit.tip or parts.tip, kit.pilot or parts.pilot
		parts.offhand = kit.offhand
		if kit.grip or kit.laser then
			at = table.clone(at)
			at.grip, at.laser = kit.grip or at.grip, kit.laser or at.laser
		end
	end

	-- Wrap around the handle itself. The right-hand pivot can sit behind the grip.
	if equipped.grip == "wrap" then
		-- резиновый чехол, канты и крест-накрест лента по бокам
		local function band(parent, center, size, angle)
			local hold = CFrame.new(center) * Mathx.rotX(angle)
			local function lay(w, h, d, offset, color, tilt)
				local block = add(parent, V(w,h,d), center, color, "mod")
				block.cf = hold * CFrame.new(offset) * Mathx.rotX(tilt or 0)
			end
			lay(size.X*1.02, .07, size.Z*1.02, Vector3.zero, RUBBER)
			for _, y in {-.034, .034} do lay(size.X*1.07, .007, size.Z*1.07, V(0,y,0), TAPE) end
			for _, side in {-1,1} do
				for _, tilt in {-.65, .65} do
					lay(.003, .006, size.Z*1.15, V(side*size.X*.52,0,0), TAPE, tilt)
				end
			end
		end
		if gun == "rpg" then
			for _,side in {-1,1} do
				add(parts.mag,V(.028,.102,.216),V(side*.106,-.003,0),TAPE,"mod")
			end
		elseif gun == "katana" then
			band(node, V(0,0,.063), V(.044,.014,.047), math.pi/2)
		elseif gun == "bow" then
			band(node, Vector3.zero, V(.05,.014,.056), 0)
		elseif parts.guns and parts.grip then
			for _, side in parts.barrels or parts.guns do
				if gun=="duals" then
					band(side,V(0,-.069,.082),V(.076,.014,.085),-.46)
				else
					band(side,V(0,-.06,.033),V(.067,.014,.077),-.1)
				end
			end
		else
			local fit = WRAPS[gun]
			if fit then
				band(node, V(0,fit[1],fit[2]), V(fit[3],.014,fit[4]), fit[5])
			else
				band(node, V(0,-.111,.15), V(.062,.014,.078), -.28)
			end
		end
	end
	if node.volt then
		for _, strip in parts.volt do neon(node, strip[1], strip[2], C(.23,.82,1)) end
	end
	local sight = equipped.sight
	if sight then
		local parent, top, offset = node, at.top, Vector3.zero
		if gun == "fiveseven" then
			parent, offset = parts.slide, parts.slide_pos
			top -= offset
		elseif gun == "lmg" then
			offset = parts.cover_pos
			parent, top = parts.cover, V(0,.095,-.13)
			add(parent,V(.038,.049,.097),V(0,.0705,-.13),BLACKOUT)
		elseif gun == "railgun" then
			for _, child in node.children do
				local p = child.cf.Position
				if p.Y > .09 and p.Z > .05 and p.Z < .07 then
					child.visible = false
					table.insert(parts.hidden,child)
				end
			end
		elseif gun == "smg" then
			-- целик и грибок взвода уступают место оптике
			for _, piece in { table.unpack(parts.rear) } do
				piece.visible = false
				table.insert(parts.hidden,piece)
			end
			parts.handle.visible = false
			table.insert(parts.hidden,parts.handle)
		elseif gun == "minigun" then
			-- оптика садится на ручку для переноски, складная мушка убирается целиком
			for _, child in node.children do
				local p = child.cf.Position
				if p.Y > .14 and math.abs(p.Z - .11) < .001 then
					child.visible = false
					table.insert(parts.hidden,child)
				end
			end
		end
		-- на пистолетах оптика меньше, на тяжёлых стволах чуть крупнее
		local s = SIGHT_SIZE[gun] or 1
		local function put(holder, size, center, x, y, z, color, role)
			return add(holder, size*s, center + V(x,y,z)*s, color, role or "mod")
		end
		local function tube(holder, center, x, y, z, radius, depth, width, tint)
			sleeve(holder, center + V(x,y,z)*s, radius*s, depth*s, width*s, tint)
		end
		local function axis(height, shift)
			return top + V(0, height, -.01 + (shift or 0))*s
		end
		local function foot(shift, length)
			add(parent,V(.068,.021,length or .096)*s,top+V(0,.008,shift)*s,BLACKOUT,"mod")
			for _, x in {-.036,.036} do
				put(parent,V(.006,.013,.046),top,x,.009,shift+.006,RUBBER,"accent")
			end
		end

		local GRAPHITE = C(.17,.18,.2)
		local function glass(size, center, x, y, z, color)
			put(parent,size,center,x,y,z,color,"glass").alpha = .93
		end
		-- барабанчик из двух квадратов под углом читается как круглый
		local function dial(size, center, x, y, z, color)
			put(parent,size,center,x,y,z,color)
			local turned = put(parent,size,center,x,y,z,color)
			turned.cf *= CFrame.Angles(0,math.pi/4,0)
		end

		-- Red Dot: маленький открытый коллиматор со скошенными боками и выгнутым козырьком
		local function mini()
			local mid = axis(.06)
			foot(0,.09)
			put(parent,V(.046,.016,.07),mid,0,-.038,.01,BLACKOUT)
			put(parent,V(.068,.016,.098),mid,0,-.027,.016,GRAPHITE)
			put(parent,V(.02,.005,.02),mid,0,-.0175,.046,RUBBER,"accent")
			put(parent,V(.004,.008,.008),mid,.035,-.027,.04,RUBBER,"accent")
			put(parent,V(.068,.008,.026),mid,0,-.017,-.018,GRAPHITE)
			for _, side in {-1,1} do
				put(parent,V(.008,.044,.026),mid,side*.032,.006,-.018,GRAPHITE)
				local slope = put(parent,V(.008,.046,.012),mid,side*.032,-.002,.004,GRAPHITE)
				slope.cf *= Mathx.rotX(-.55)
				local ear = put(parent,V(.022,.01,.028),mid,side*.025,.03,-.018,GRAPHITE)
				ear.cf *= Mathx.rotZ(side*.3)
			end
			put(parent,V(.034,.008,.028),mid,0,.028,-.018,GRAPHITE)
			put(parent,V(.005,.026,.026),mid,.038,-.003,-.018,RUBBER)
			put(parent,V(.002,.016,.004),mid,.0412,-.003,-.018,TAPE,"accent")
			put(parent,V(.002,.004,.016),mid,.0412,-.003,-.018,TAPE,"accent")
			glass(V(.058,.042,.003),mid,0,.004,-.022,C(.5,.95,.45))
			return mid
		end

		-- Holo: квадратный кожух со срезанными углами, кнопки сзади, солнечная панель сверху
		local function hooded()
			local mid = axis(.07)
			foot(0,.105)
			put(parent,V(.07,.022,.108),mid,0,-.043,.006,BLACKOUT)
			put(parent,V(.074,.012,.108),mid,0,-.028,.006,GRAPHITE)
			for _, x in {-.012,.012} do
				put(parent,V(.016,.01,.004),mid,x,-.036,.062,RUBBER,"accent")
			end
			put(parent,V(.008,.016,.022),mid,-.04,-.038,.02,RUBBER)
			for _, side in {-1,1} do
				put(parent,V(.01,.064,.07),mid,side*.037,.006,-.012,BLACKOUT)
				local corner = put(parent,V(.018,.008,.07),mid,side*.033,.038,-.012,BLACKOUT)
				corner.cf *= Mathx.rotZ(-side*.75)
				local brace = put(parent,V(.01,.04,.012),mid,side*.037,-.008,.028,BLACKOUT)
				brace.cf *= Mathx.rotX(-.6)
			end
			put(parent,V(.064,.01,.07),mid,0,.041,-.012,BLACKOUT)
			put(parent,V(.046,.006,.05),mid,0,.048,-.012,RUBBER,"accent")
			put(parent,V(.032,.003,.022),mid,0,.052,-.012,C(.12,.2,.34),"accent")
			glass(V(.066,.062,.003),mid,0,.006,-.03,C(.95,.6,.22))
			return mid
		end

		-- Reflex: высокое окно в рамке, круглый регулятор за ним и горб с насечками
		local function openReflex()
			local mid = axis(.08)
			foot(0,.12)
			put(parent,V(.062,.02,.14),mid,0,-.058,.02,BLACKOUT)
			for _, z in {-.02,.058} do
				put(parent,V(.008,.015,.015),mid,.034,-.058,z,GRAPHITE,"accent")
			end
			put(parent,V(.056,.022,.16),mid,0,-.039,.02,BLACKOUT)
			put(parent,V(.083,.012,.024),mid,0,-.028,-.045,BLACKOUT)
			for _, side in {-1,1} do
				put(parent,V(.009,.066,.02),mid,side*.037,.004,-.045,BLACKOUT)
				local corner = put(parent,V(.018,.008,.02),mid,side*.033,.036,-.045,BLACKOUT)
				corner.cf *= Mathx.rotZ(-side*.75)
			end
			put(parent,V(.064,.009,.02),mid,0,.039,-.045,BLACKOUT)
			dial(V(.034,.014,.034),mid,0,-.022,-.008,GRAPHITE)
			put(parent,V(.064,.018,.05),mid,0,-.028,.078,BLACKOUT)
			for i = 0,2 do
				put(parent,V(.05,.004,.006),mid,0,-.018,.064+i*.012,RUBBER,"accent")
			end
			put(parent,V(.005,.018,.018),mid,.03,-.039,.04,GRAPHITE,"accent")
			glass(V(.067,.062,.003),mid,0,.004,-.048,C(.72,.8,.98))
			return mid
		end

		-- Tube Dot: круглая труба на высокой стойке, батарейный отсек сбоку
		local function tubeDot()
			local mid = axis(.09)
			foot(0,.09)
			put(parent,V(.04,.034,.056),mid,0,-.056,.006,BLACKOUT)
			put(parent,V(.008,.012,.05),mid,-.023,-.062,.006,C(.6,.52,.34),"accent")
			put(parent,V(.034,.014,.07),mid,0,-.036,.004,BLACKOUT)
			tube(parent,mid,0,0,0,.031,.08,.008,BLACKOUT)
			tube(parent,mid,0,0,-.048,.035,.022,.011,RUBBER)
			tube(parent,mid,0,0,.048,.035,.022,.011,RUBBER)
			put(parent,V(.018,.018,.066),mid,.034,-.025,0,BLACKOUT)
			put(parent,V(.022,.022,.012),mid,.034,-.025,.038,RUBBER,"accent")
			put(parent,V(.022,.016,.022),mid,0,.04,.008,BLACKOUT,"accent")
			dial(V(.024,.008,.024),mid,0,.051,.008,RUBBER)
			glass(V(.056,.056,.003),mid,0,0,-.034,C(.95,.45,.25))
			return mid
		end

		-- 2x: закрытый прямоугольный корпус с кнопками сбоку
		local function prism2()
			local mid = axis(.074)
			foot(0,.09)
			put(parent,V(.04,.024,.06),mid,0,-.047,.004,BLACKOUT)
			for _, side in {-1,1} do
				put(parent,V(.014,.07,.1),mid,side*.035,0,0,GRAPHITE)
				local corner = put(parent,V(.018,.008,.1),mid,side*.033,.035,0,GRAPHITE)
				corner.cf *= Mathx.rotZ(-side*.75)
			end
			put(parent,V(.06,.012,.1),mid,0,.035,0,GRAPHITE)
			put(parent,V(.084,.012,.1),mid,0,-.034,0,GRAPHITE)
			-- рамки объектива и окуляра
			for _, z in {-.052,.052} do
				for _, side in {-1,1} do
					put(parent,V(.014,.07,.008),mid,side*.035,0,z,RUBBER)
				end
				put(parent,V(.056,.012,.008),mid,0,.033,z,RUBBER)
				put(parent,V(.056,.012,.008),mid,0,-.032,z,RUBBER)
			end
			put(parent,V(.004,.044,.05),mid,-.043,0,.004,BLACKOUT,"accent")
			for _, z in {-.009,.017} do
				put(parent,V(.004,.014,.018),mid,-.046,0,z,TAPE,"accent")
			end
			dial(V(.022,.008,.022),mid,0,.044,.012,RUBBER)
			glass(V(.056,.058,.003),mid,0,0,-.046,C(.35,.9,.55))
			return mid
		end

		-- 3x: боевой прицел с раструбом, красным световодом и узким окуляром
		local function combat()
			local mid = axis(.082)
			foot(0,.11)
			put(parent,V(.036,.04,.08),mid,0,-.052,.004,BLACKOUT)
			put(parent,V(.056,.018,.076),mid,0,-.064,.004,GRAPHITE)
			for _, z in {-.018,.028} do
				put(parent,V(.012,.014,.014),mid,.033,-.064,z,RUBBER,"accent")
			end
			tube(parent,mid,0,0,.004,.029,.07,.01,BLACKOUT)
			for _, side in {-1,1} do
				put(parent,V(.008,.032,.064),mid,side*.033,-.004,.004,BLACKOUT)
			end
			tube(parent,mid,0,0,-.046,.034,.03,.011,BLACKOUT)
			tube(parent,mid,0,0,-.078,.042,.036,.011,BLACKOUT)
			tube(parent,mid,0,0,-.099,.043,.008,.012,RUBBER)
			tube(parent,mid,0,0,.05,.028,.028,.009,BLACKOUT)
			tube(parent,mid,0,0,.081,.029,.036,.009,RUBBER)
			put(parent,V(.014,.02,.012),mid,0,.04,-.012,BLACKOUT)
			neon(parent,V(.008,.006,.086)*s,mid+V(0,.049,-.056)*s,RED)
			for _, side in {-1,1} do
				put(parent,V(.006,.016,.012),mid,side*.009,.05,-.097,BLACKOUT)
			end
			put(parent,V(.028,.02,.028),mid,0,.042,.018,BLACKOUT,"accent")
			dial(V(.034,.012,.034),mid,0,.056,.018,RUBBER)
			put(parent,V(.004,.004,.022),mid,.019,.053,.028,finishArt.bronze,"accent")
			put(parent,V(.014,.022,.022),mid,.041,0,.018,BLACKOUT,"accent")
			glass(V(.056,.056,.003),mid,0,0,-.066,C(.4,.7,.95))
			return mid
		end

		local main
		if sight == "reddot" then
			main = mini()
		elseif sight == "holo" then
			main = hooded()
		elseif sight == "reflex" then
			main = openReflex()
		elseif sight == "tube" then
			main = tubeDot()
		elseif sight == "scope" then
			main = prism2()
		elseif sight == "prism3" then
			main = combat()
		end
		parts.optic = main + offset
	end

	local muzzle = equipped.muzzle

	-- Надульники. place(w,h,d, x,y,f): f это расстояние вперёд от среза ствола
	local function device(holder, crown, x: number, twin: number?)
		local base = V(x, crown.y, crown.seat)
		local bore = crown.bore
		local function place(w, h, d, dx, dy, f, color, role)
			return add(holder, V(w,h,d), base + V(dx, dy, -f), color, role or "mod")
		end
		local function ring(radius, f, depth, width, color)
			sleeve(holder, base + V(0,0,-f), radius, depth, width, color)
		end
		local length = 0
		if muzzle == "comp" then
			-- компенсатор: высокий брусок с зубьями портов сверху
			local w = bore + .018
			length = .09
			place(w,w,.022, 0,0,.007, RUBBER)
			place(w*1.15,w,.062, 0,0,.048, BLACKOUT)
			for i=0,2 do place(w*.95,w*.36,.011, 0,w*.6,.028+i*.022, finishArt.iron) end
			for _, side in {-1,1} do
				local vent = place(.004,w*.62,.012, side*w*.58,w*.06,.05, finishArt.iron, "accent")
				vent.cf *= Mathx.rotX(-.5)
			end
			place(w*1.15,w*.8,.012, 0,-w*.1,.083, finishArt.iron)
			place(bore*.6,bore*.6,.003, 0,0,.0895, C(.01,.01,.01), "accent")
		elseif muzzle == "brake" then
			-- боковой тормоз: три широких крыла, стрелой назад, с просветами между ними
			length = .1
			place(bore+.016,bore+.016,.022, 0,0,.007, RUBBER)
			place(bore*.9,bore*.9,.082, 0,0,.056, BLACKOUT)
			for i=0,2 do
				local f = .034+i*.027
				for _, side in {-1,1} do
					local wing = place(bore*1.25,bore*1.35,.01, side*bore*.9,0,f, finishArt.iron)
					wing.cf *= Mathx.rotY(-side*.3)
				end
			end
			place(bore+.008,bore+.008,.012, 0,0,.094, RUBBER)
			place(bore*.6,bore*.6,.003, 0,0,.1005, C(.01,.01,.01), "accent")
		elseif muzzle == "silencer" then
			-- глушитель: переходник, длинный корпус с насечкой и торцевая крышка
			local slim = gun == "fiveseven" or gun == "revolver"
			local heavy = gun == "awp" or gun == "sniper" or gun == "fal"
			local radius = if slim then .025 elseif heavy then .036 elseif gun == "smg" or gun == "mp5" or gun == "mp7" or gun == "vector" then .03 else .032
			local body = if slim then .13 elseif heavy then .22 elseif gun == "smg" or gun == "mp5" or gun == "mp7" then .15 else .19
			if gun == "vector" then body = .16 end
			ring(bore*.5+.002, .009, .026, .012, RUBBER)
			ring(radius-.007, .02+body/2, body, .013, BLACKOUT)
			for i=0,2 do ring(radius-.005, .032+i*.014, .007, .012, RUBBER) end
			ring(radius-.006, .02+body-.028, .006, .012, TAPE)
			ring(radius-.009, .02+body+.007, .016, .013, RUBBER)
			length = body+.035
		elseif muzzle == "choke" then
			-- чок: короткий стакан с зубчатой коронкой
			local radius = bore*.5
			length = .074
			ring(radius, .014, .032, .01, BLACKOUT)
			ring(radius+.002, .043, .028, .01, finishArt.nickel)
			for i=0,5 do
				local turn = Mathx.rotZ(i*math.pi/3)
				local tooth = place(.014,.01,.022, 0,0,.063, RUBBER)
				tooth.cf = CFrame.new(base+V(0,0,-.063)) * turn * CFrame.new(0,radius+.002,0)
			end
		elseif muzzle == "ported" then
			-- разброс: плоский раструб "утиный нос", шире к концу
			local wide = (twin or 0) + bore + .018
			length = .095
			place(wide,bore+.016,.028, 0,0,.01, BLACKOUT)
			for _, side in {-1,1} do
				local near = place(wide*1.18,.011,.038, 0,side*(bore*.5+.002),.04, BLACKOUT)
				near.cf *= Mathx.rotX(-side*.12)
				local far = place(wide*1.48,.011,.04, 0,side*bore*.37,.074, BLACKOUT)
				far.cf *= Mathx.rotX(-side*.22)
				place(.01,bore*.9,.016, side*wide*.66,0,.072, TAPE, "accent")
			end
			place(wide*.9,bore*.5,.003, 0,0,.025, C(.01,.01,.01), "accent")
		elseif muzzle == "longbarrel" then
			-- щелевой пламегаситель на конце удлинённого ствола
			length = .046
			local w = bore + .012
			place(w,w,.012, 0,0,.006, RUBBER)
			for _, side in {-1,1} do
				place(w*.28,w*.28,.036, side*w*.36,w*.36,.028, BLACKOUT)
				place(w*.28,w*.28,.036, side*w*.36,-w*.36,.028, BLACKOUT)
			end
			place(bore*.6,bore*.6,.036, 0,0,.028, C(.03,.03,.035), "accent")
		end
		return length
	end

	-- старый кончик: всё родное на оси ствола дальше среза
	local function crowned(block, crown, x: number): boolean
		local p = block.cf.Position
		return p.Z <= crown.cut and math.abs(p.Y-crown.y) < .02 and math.abs(p.X-x) < .045
	end
	local function crop(holder, crown, x: number)
		for _, block in holder.children do
			if block.size and block.visible and not table.find(parts.added, block) and crowned(block, crown, x) then
				block.visible = false
				table.insert(parts.hidden, block)
			end
		end
	end

	local crown = kit.crown or CROWN[gun]
	if muzzle and crown and gun == "duals" then
		parts.originalTips = parts.originalTips or parts.muzzles
		parts.muzzles = {}
		for i, body in parts.barrels do
			crop(body, crown, .03)
			crop(body, crown, -.03)
			local length = 0
			if muzzle == "ported" then
				length = device(body, crown, 0, .06)
			else
				for _, x in {-.03,.03} do length = device(body, crown, x) end
			end
			local old = parts.originalTips[i]
			parts.muzzles[i] = V(old.X, old.Y, crown.seat-length-.003)
		end
		parts.muzzle = parts.muzzles[1]
	elseif muzzle and crown and gun == "doublebarrel" then
		crop(parts.barrels, crown, .025)
		crop(parts.barrels, crown, -.025)
		local length = 0
		if muzzle == "ported" then
			length = device(parts.barrels, crown, 0, .05)
		else
			for _, x in {-.025,.025} do length = device(parts.barrels, crown, x) end
		end
		parts.muzzle = at.tip + V(0, 0, -length - .003)
	elseif muzzle == "longbarrel" and crown then
		-- тот же ствол, только длиннее: мушка уезжает на новый конец, а там пламегаситель
		local length = .2
		local tip = at.tip
		local barrel = parts.barrel
		local thick = barrel.size.X
		local from = barrel.cf.Position.Z - barrel.size.Z / 2
		local to = tip.Z - length + .04
		add(node, V(thick, thick, from - to), V(0, crown.y, (from + to) / 2), barrel.color, barrel.role)
		crop(node, crown, 0)
		for _, piece in parts.nose do
			if not crowned(piece, crown, 0) then
				piece.visible = false
				table.insert(parts.hidden, piece)
				local moved = add(node,piece.size,Vector3.zero,piece.color,piece.role)
				moved.cf = piece.cf - V(0,0,length)
			end
		end
		add(node, V(thick * 1.36, thick * 1.36, 0.034), V(0, crown.y, from - 0.03), BLACKOUT, "accent")
		device(node, { seat = to + .004, y = crown.y, bore = thick }, 0)
		parts.muzzle = tip + V(0, 0, -length - .003)
	elseif muzzle and crown then
		crop(node, crown, 0)
		local length = device(node, crown, 0)
		parts.muzzle = V(0, crown.y, crown.seat - length - .003)
		-- мушка дробовика сидела на снятом кольце: опускаем её на сам надульник
		if gun == "shotgun" then
			local bead = parts.nose[2]
			bead.visible = false
			table.insert(parts.hidden, bead)
			local moved = add(node,bead.size,Vector3.zero,bead.color,bead.role)
			moved.cf = bead.cf - V(0,.01,0)
		end
	end

	local mag = equipped.mag
	local function floor()
		return parts.floorplate or HEEL[gun] or CFrame.new(0,-parts.base.mag.Y/2,0)
	end
	-- блок относительно донышка магазина: он повторяет наклон и изгиб каждого магазина
	local function under(holder, size, offset, color, role)
		local part = add(holder,size,Vector3.zero,color,role)
		part.cf = floor() * CFrame.new(offset)
		return part
	end
	local holders = parts.mags or {parts.magInsert or parts.mag}
	local BRASS = C(.85,.66,.26)
	local SHADE = C(.13,.135,.15)
	-- где магазин спрятан в рукояти: там второй рядом не примотать
	local pocket = gun == "fiveseven" or gun == "uzis" or gun == "mp7"

	-- удлинитель: продолжение магазина с окошком, где видны патроны
	local function extension(holder, size)
		local heel = floor().Position
		for _, child in holder.children do
			if child.size and child.visible and child.size.Y < .025 and (child.cf.Position - heel).Magnitude < .004 then
				child.visible = false
				table.insert(parts.hidden, child)
			end
		end
		under(holder, size + V(0,.008,0), V(0,-size.Y/2+.004,0), SHADE, "metal")
		for _, side in {-1,1} do
			under(holder, V(.003,size.Y*.72,size.Z*.36), V(side*(size.X/2+.001),-size.Y/2,0), BLACKOUT, "accent")
			for i=-1,1 do
				under(holder, V(.003,size.Y*.13,size.Z*.28), V(side*(size.X/2+.003),-size.Y/2+i*size.Y*.22,0), BRASS, "shell")
			end
		end
		under(holder, V(size.X*.55,size.Y*.84,.006), V(0,-size.Y/2,-size.Z/2-.002), RUBBER, "mod")
		under(holder, V(size.X+.015,.022,size.Z+.017), V(0,-size.Y-.007,0), RUBBER, "mod")
		under(holder, V(size.X+.017,.005,size.Z+.019), V(0,-size.Y+.005,0), TAPE, "accent")
	end

	-- второй такой же магазин, примотанный двумя витками ленты
	local function coupled(holder)
		local copies, width = {}, 0
		local function gather(node_, at_)
			for _, child in node_.children do
				if not child.visible or table.find(parts.added, child) then continue end
				local cf = at_ * child.cf
				if child.size then
					table.insert(copies, {child, cf})
					width = math.max(width, math.abs(cf.RightVector.X)*child.size.X)
				end
				gather(child, cf)
			end
		end
		gather(holder, CFrame.identity)
		local shift = V(-(width-.004), -.016, 0)
		for _, copy in copies do
			local block = add(holder, copy[1].size, Vector3.zero, copy[1].color, copy[1].role)
			block.cf = CFrame.new(shift) * copy[2]
		end
		local size = parts.base.mag
		for _, up in {.3, .66} do
			under(holder, V(width*2+.012,.024,size.Z+.016), V(shift.X/2,size.Y*up,0), TAPE, "accent")
			under(holder, V(width*2+.016,.006,size.Z+.02), V(shift.X/2,size.Y*up,0), RUBBER, "mod")
		end
	end

	if mag == "extmag" and parts.drum then
		-- барабан шире, по ободу видны патроны
		for _,side in {-1,1} do
			for i=0,3 do
				local rim = add(parts.drum,V(.032,.19,.079),V(side*.069,0,0),BLACKOUT,"mod")
				rim.cf *= Mathx.rotX(i*math.pi/4)
				local face = add(parts.drum,V(.008,.15,.062),V(side*.088,0,0),SHADE,"metal")
				face.cf *= Mathx.rotX(i*math.pi/4)
			end
			for i=0,7 do
				local shell = add(parts.drum,V(.008,.022,.022),V(side*.094,0,0),BRASS,"shell")
				shell.cf = Mathx.rotX(i*math.pi/4) * CFrame.new(side*.094,.056,0)
			end
			add(parts.drum,V(.02,.036,.036),V(side*.096,0,0),TAPE,"accent")
		end
		parts.mag_size_block = V(.19,.19,.215)
	elseif mag == "extmag" then
		if gun == "lmg" then
			add(parts.mag,V(.17,.09,.17),V(0,-.135,0),C(.22,.26,.13),"mod")
			add(parts.mag,V(.178,.02,.178),V(0,-.18,0),RUBBER,"mod")
			add(parts.mag,V(.006,.05,.13),V(-.087,-.135,0),BLACKOUT,"accent")
			for i=-2,2 do add(parts.mag,V(.006,.036,.014),V(-.09,-.135,i*.025),BRASS,"shell") end
			add(parts.mag,V(.176,.007,.176),V(0,-.095,0),TAPE,"accent")
			parts.mag_size_block = V(0.17, 0.28, 0.17)
		elseif gun == "shotgun" then
			-- вторая трубка с хомутом, стянутым со стволом
			sleeve(node,at.tube+V(0,0,-.07),.022,.14,.013,BLACKOUT)
			sleeve(node,at.tube+V(0,0,-.146),.026,.022,.014,finishArt.nickel)
			add(node,V(.04,.04,.008),at.tube+V(0,0,-.153),RUBBER,"mod")
			for _, side in {-1,1} do
				add(node,V(.008,.122,.024),V(side*.038,.005,at.tube.Z-.06),TAPE,"accent")
			end
			for _, y in {-.06,.07} do
				add(node,V(.084,.012,.024),V(0,y,at.tube.Z-.06),BLACKOUT,"mod")
			end
		elseif gun == "rifle" or gun == "smg" or gun == "fiveseven" or parts.ext then
			local size = if gun == "rifle" then V(.059,.11,.093) elseif gun == "smg" then V(.048,.11,.072)
				elseif gun == "fiveseven" then V(.042,.062,.058) else parts.ext.size
			for _, holder in holders do extension(holder, size) end
			local base = parts.base.mag
			parts.mag_size_block = V(base.X, base.Y + size.Y, base.Z)
		else
			-- Kar98k: коробчатый магазин под затвором
			add(node,V(.048,.1,.11),V(0,-.095,-.02),SHADE)
			add(node,V(.056,.022,.122),V(0,-.15,-.02),RUBBER,"mod")
			add(node,V(.005,.07,.04),V(-.025,-.095,-.02),BLACKOUT,"accent")
			for i=-1,1 do add(node,V(.005,.012,.032),V(-.028,-.095+i*.022,-.02),BRASS,"shell") end
			add(node,V(.058,.005,.124),V(0,-.14,-.02),TAPE,"accent")
		end
	elseif mag == "quickmag" then
		if gun == "lmg" then
			-- ремень-ручка на боку короба
			for _, y in {-.05,.05} do add(parts.mag,V(.024,.02,.03),V(-.094,y,0),RUBBER,"mod") end
			add(parts.mag,V(.01,.12,.028),V(-.108,0,0),TAPE,"accent")
		elseif gun == "smg" then
			-- вместо барабана короткий прямой магазин
			for _, child in parts.mag.children do
				if not table.find(parts.added,child) then
					child.visible = false
					table.insert(parts.hidden,child)
				end
			end
			add(parts.mag,V(.044,.23,.072),V(0,-.02,0),SHADE,"metal")
			for _, side in {-1,1} do
				add(parts.mag,V(.004,.17,.012),V(side*.023,-.04,0),BLACKOUT,"accent")
			end
			add(parts.mag,V(.054,.02,.084),V(0,-.14,0),RUBBER,"mod")
			add(parts.mag,V(.056,.007,.086),V(0,-.125,0),TAPE,"accent")
			parts.mag_size_block = V(.05,.25,.072)
		elseif gun == "sniper" then
			-- запасные обоймы в держателе на боку коробки
			add(node,V(.008,.026,.15),V(.04,-.034,.045),RUBBER,"mod")
			for i = 0, 2 do
				add(node,V(.012,.052,.022),V(.044,-.012,-.005+i*.05),BRASS,"shell")
				add(node,V(.01,.016,.018),V(.044,.022,-.005+i*.05),finishArt.bronze,"shell")
				add(node,V(.015,.008,.026),V(.044,-.03,-.005+i*.05),BLACKOUT,"mod")
			end
		elseif pocket then
			-- широкая воронка-пятка с язычком, чтобы дёргать магазин
			for _, holder in holders do
				local size = if gun == "fiveseven" then V(.046,0,.062) else parts.ext.size
				under(holder,V(size.X+.012,.02,size.Z+.014),V(0,-.008,0),RUBBER,"mod")
				under(holder,V(size.X+.028,.012,size.Z+.03),V(0,-.022,0),TAPE,"accent")
				under(holder,V(.018,.034,.012),V(0,-.044,-size.Z/2-.008),TAPE,"accent")
			end
		else
			for _, holder in holders do coupled(holder) end
		end
	elseif mag == "coupler" then
		-- матерчатая петля под донышком
		for _, holder in holders do
			local size = if gun == "sniper" then V(.044,0,.1) else parts.base.mag
			if gun == "sniper" then
				add(holder,V(.044,.016,.1),V(0,-.045,0),RUBBER,"mod")
				add(holder,V(.02,.03,.05),V(0,-.03,0),RUBBER,"mod")
			end
			-- петля идёт вдоль ствола: так её видно сбоку и из глаз
			local half = math.clamp(size.Z*.32,.018,.05)
			local function loop(w, h, d, y, z, color)
				local part = add(holder,V(w,h,d),Vector3.zero,color,if color == TAPE then "accent" else "mod")
				part.cf = (if gun == "sniper" then CFrame.new(0,-.048,0) else floor()) * CFrame.new(0,y,z)
			end
			loop(size.X+.012,.018,math.min(size.Z+.012,.19), -.006,0, RUBBER)
			for _, side in {-1,1} do loop(.019,.05,.009, -.037,side*half, TAPE) end
			loop(.019,.011,half*2+.009, -.066,0, TAPE)
			loop(.021,.012,half*.9, -.066,0, BLACKOUT)
		end
	end

	local grip = equipped.grip
	local replaceGrip = grip == "vgrip" or grip == "angled" or grip == "stop"
	if parts.fore then parts.fore.visible = not replaceGrip end
	if parts.left_style then
		if grip == "vgrip" or grip == "angled" then
			Guns.reshape(parts.left_hand, "grip", 0.021, -0.024)
		else
			Guns.reshape(parts.left_hand, table.unpack(kit.left_style or parts.left_style))
		end
	end
	-- at.grip это низ цевья этого ствола, а не ось кисти
	local under_rail = if replaceGrip then at.grip else nil
	local mount = if replaceGrip then at.grip - V(0,.057,0) else nil
	local function fit(w, h, d, y, z, color, role, tilt)
		local block = add(node,V(w,h,d),under_rail+V(0,y,z),color,role or "mod")
		if tilt then block.cf *= Mathx.rotX(tilt) end
		return block
	end
	if grip == "angled" then
		-- клиновидная упорная рукоятка: длинная планка и косой передний скат
		fit(.048,.016,.132, -.006,0, BLACKOUT)
		fit(.034,.018,.084, -.022,-.004, RUBBER)
		fit(.034,.018,.054, -.039,.002, RUBBER)
		fit(.034,.016,.03, -.055,.008, RUBBER)
		fit(.042,.011,.092, -.04,-.028, BLACKOUT, "accent", .68)
		fit(.042,.011,.066, -.04,.028, BLACKOUT, "accent", -1.04)
		fit(.046,.01,.03, -.068,.01, TAPE, "accent")
		parts.left_rest = mount + V(0,.006,-.02)
	elseif grip == "stop" then
		-- упор для кисти: короткая планка с загнутым назад клыком
		fit(.048,.016,.062, -.006,-.006, BLACKOUT)
		fit(.036,.044,.024, -.032,-.02, RUBBER, "mod", -.22)
		fit(.036,.014,.032, -.052,-.006, RUBBER)
		fit(.04,.006,.026, -.018,-.022, TAPE, "accent")
		parts.left_rest = mount + V(0,.006,.025)
	elseif grip == "vgrip" then
		-- вертикальная рукоятка: хомут, круглое тело с кольцами и крышка снизу
		fit(.052,.018,.082, -.006,0, BLACKOUT)
		for _, z in {-.025,.025} do fit(.058,.008,.01, -.006,z, finishArt.iron, "accent") end
		fit(.028,.018,.032, -.022,0, SHADE_GRIP)
		for _, turned in {0, math.pi/4} do
			local body = fit(.035,.09,.035, -.07,0, BLACKOUT, "accent")
			body.cf *= CFrame.Angles(0,turned,0)
		end
		for i=0,2 do fit(.046,.007,.046, -.046-i*.021,0, RUBBER) end
		fit(.05,.007,.05, -.113,0, TAPE, "accent")
		fit(.046,.016,.046, -.123,0, RUBBER)
		parts.left_rest = mount - V(0,.019,0)
	elseif grip == "laser" then
		-- блок целеуказателя: два окошка спереди, крышка и кнопка
		local node = if gun=="rpg" then parts.mag else parts.node
		local pos = at.laser
		local under = pos.X == 0
		local lid = if under then -1 else 1
		if under then
			add(node,V(.03,.014,.066),pos+V(0,.022,0),RUBBER,"mod")
		else
			add(node,V(.012,.022,.05),pos+V(.022,0,.004),RUBBER,"mod")
		end
		add(node,V(.04,.036,.086),pos,C(.24,.22,.17),"mod")
		add(node,V(.043,.039,.014),pos+V(0,0,-.038),BLACKOUT,"mod")
		add(node,V(.043,.039,.01),pos+V(0,0,.04),BLACKOUT,"mod")
		add(node,V(.026,.007,.056),pos+V(0,lid*.021,.004),SHADE_GRIP,"mod")
		add(node,V(.012,.006,.012),pos+V(0,lid*.025,.018),TAPE,"accent")
		add(node,V(.008,.018,.018),pos+V(-.023,0,.012),BLACKOUT,"mod")
		add(node,V(.012,.012,.004),pos+V(.009,0,-.046),C(.08,.16,.22),"accent")
		neon(node, V(.012,.012,.006), pos+V(-.009,0,-.047), RED)
		parts.emitter = pos + V(-.009, 0, -.052)
		parts.beam = neon(node, V(0.004, 0.004, 1), pos, RED, 0.55)
		parts.beam.visible = false
	end

	local stock = equipped.stock
	if stock then
		-- Mount face, rear face, rail heights and actual buttplate dimensions.
		local front, rear, high, low, width, height = table.unpack(at.stock)
		local y = (high+low)/2
		local pad
		if stock == "lightstock" then
			-- каркас подвешен под верхнюю линию родного приклада каждой пушки и не свисает ниже него
			local top = -math.huge
			local function reach(node_, at_)
				local cf = at_ * node_.cf
				if node_.size then
					local h = node_.size/2
					local up = math.abs(cf.RightVector.Y)*h.X + math.abs(cf.UpVector.Y)*h.Y + math.abs(cf.LookVector.Y)*h.Z
					top = math.max(top, cf.Position.Y + up)
				end
				for _, child in node_.children do reach(child, cf) end
			end
			for _, block in parts.stock do
				reach(block, CFrame.identity)
				block.visible = false
				table.insert(parts.hidden, block)
			end
			top -= .004
			local length = rear-front
			add(node,V(width*.5,.03,length-.01),V(0,top-.018,front+length/2),BLACKOUT,"mod")
			add(node,V(width*.74,.07,.046),V(0,top-.034,front+.014),BLACKOUT,"mod")
			add(node,V(width*.66,.012,length*.44),V(0,top-.002,rear-.028-length*.22),RUBBER,"mod")
			local from, to = V(0,top-.058,front+.026), V(0,top-.098,rear-.018)
			local run = to - from
			local strut = add(node,V(width*.42,.022,run.Magnitude),(from+to)/2,BLACKOUT,"accent")
			strut.cf *= Mathx.rotX(math.atan2(-run.Y,run.Z))
			local brace = front + length*.6
			local foot = from.Y + run.Y*(brace-from.Z)/run.Z
			add(node,V(width*.38,top-.018-foot,.018),V(0,(top-.018+foot)/2,brace),BLACKOUT,"accent")
			pad = add(node,V(width*.86,.112,.028),V(0,top-.056,rear-.012),RUBBER,"mod")
			add(node,V(width*.9,.012,.02),V(0,top-.028,rear-.018),TAPE,"accent")
		else
			local heavy = stock=="heavystock"
			local depth = if heavy then .045 else .017
			pad = add(node,V(width+.008,height+.008,depth),V(0,y,rear+depth/2-.002),RUBBER,"mod")
			if heavy then
				-- тяжёлый: усиленный гребень и груз под пяткой приклада
				add(node,V(width*.91,.035,math.min(.15,rear-front)),V(0,y+height/2-.009,rear-.068),BLACKOUT,"accent")
				add(node,V(width+.018,.036,.07),V(0,y-height/2+.01,rear-.033),BLACKOUT,"mod")
				add(node,V(width+.022,.008,.024),V(0,y-height/2+.01,rear-.04),TAPE,"accent")
			else
				-- полевой: мягкая подщёчина и ремешок
				add(pad,V(width+.015,.026,.031),V(0,-.016,-.009),TAPE,"accent")
				add(node,V(width*.74,.024,.11),V(0,y+height/2+.008,rear-.05),C(.25,.27,.22),"mod")
				for i=0,2 do
					add(node,V(width*.8,.006,.012),V(0,y+height/2+.021,rear-.088+i*.034),RUBBER,"mod")
				end
			end
		end
		for i=-2,2 do
			add(pad,V(pad.size.X*.92,.007,.006),V(0,i*pad.size.Y*.16,(pad.size.Z+.006)/2),BLACKOUT,"mod")
		end
	end
end

-- Луч лазера: от излучателя до первой стены по направлению ствола
function Guns.beam(parts, gun: CFrame, world, dot: boolean?, at: Vector3?)
	local from = gun:PointToWorldSpace(parts.emitter)
	local direction = gun.LookVector
	local hit = world:raycast(from, from + direction * BEAM_RANGE)
	local length = math.max(if hit then hit.distance else BEAM_RANGE, 0.05)
	parts.beam.visible = true
	if dot then
		-- у себя только точка там, куда смотрит ствол: луч через весь экран мешал
		parts.beam.alpha = 0.1
		parts.beam.size = V(0.035, 0.035, 0.035)
		parts.beam.cf = if at then CFrame.new(gun:PointToObjectSpace(at)) else CFrame.new(parts.emitter + V(0, 0, -length + 0.03))
		return
	end
	parts.beam.size = V(0.004, 0.004, length)
	parts.beam.cf = CFrame.new(parts.emitter + V(0, 0, -length / 2))
end

function Guns.potion(parent, skin: Color3)
	local node = Node.new(parent)
	local glass = C(0.55, 0.8, 1.0)
	local body = box(node, V(0.12, 0.15, 0.12), Vector3.zero, glass, "glass")
	local neck = box(node, V(0.056, 0.045, 0.056), V(0, 0.095, 0), glass, "glass")
	body.alpha = 0.67
	neck.alpha = 0.67
	body.material = Enum.Material.Glass
	neck.material = Enum.Material.Glass
	local liquid = box(node, V(0.096, 0.124, 0.096), V(0, -0.008, 0), C(0.1, 0.62, 1.0), "liquid")
	liquid.material = Enum.Material.Neon
	box(node, V(0.074, 0.032, 0.074), V(0, 0.132, 0), C(0.95, 0.68, 0.15), "cap")
	box(node, V(0.1, 0.1, 0.11), Guns.POTION_RIGHT, skin, "hand")
	return {
		node = node,
		liquid = liquid,
		left_hand = box(node, V(0.1, 0.1, 0.11), Guns.POTION_LEFT, skin, "hand"),
	}
end

require(script.Parent.Arms)(Guns, { ANCHORS = ANCHORS, FLOURISH = FLOURISH, receiver = receiver, vents = vents, finishArt = finishArt, panel = panel, pin = pin })

-- у Five-seveN рукоять посажена выше: поднимаем и отодвигаем, чтобы руки были так же вытянуты
Guns.REST.fiveseven, Guns.AIMED.fiveseven = Guns.REST.revolver + V(0, .028, -.03), Guns.AIMED.revolver + V(0, .018, -.03)
Guns.SIGHTS.fiveseven = {iron=V(0,.122,.115), optic=V(0,.165,.005), near=.4, far=.5}
Guns.BODY_KICK.fiveseven = .87
Guns.TOSS.fiveseven, Guns.DROP_AT.fiveseven = Guns.TOSS.revolver, Guns.DROP_AT.revolver

return Guns
