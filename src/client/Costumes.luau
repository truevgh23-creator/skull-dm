-- Наборы: из чего они сделаны. Один набор = свой ключ и свои части по слотам, чтобы силуэт
-- у каждого был свой. Функция части получает model, look (что надето целиком) и kit:
--   box(куда, size, at, цвет, {neon, metal, rx, ry, rz, alpha}) блок в осях родителя
--   ring(конечность, w, h, длина, z, цвет, opts) обхват руки или ноги на расстоянии z от середины
--   band(конечность, w, h, x, y, доля, цвет, neon, metal), stripes(конечность, цвет)
--   eyes(цвет, neon, ширина) и anim(function(t, движение)) то, что шевелится
-- Лицом персонаж смотрит в -Z, спина это +Z
local V = Vector3.new
local C = Color3.new

local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs

local BLACK = C(0.05, 0.05, 0.06)
local DARK = C(0.02, 0.02, 0.03)
local WHITE = C(0.95, 0.96, 0.98)
local GOLD = C(0.95, 0.73, 0.2)
local BONE = C(0.93, 0.9, 0.8)
local STEEL = C(0.5, 0.54, 0.6)

local NEON = { neon = true }
local METAL = { metal = true }

local Costumes = { head = {}, face = {}, top = {}, back = {}, hands = {}, legs = {}, shoes = {} }
local head_, face_, top_, back_ = Costumes.head, Costumes.face, Costumes.top, Costumes.back
local legs_, shoes_ = Costumes.legs, Costumes.shoes

local function sides(fn)
	fn(-1)
	fn(1)
end

-- брусок от точки a к точке b в осях родителя
local function bar(kit, parent, a: Vector3, b: Vector3, w: number, t: number, color: Color3, opts)
	local d = b - a
	local length = d.Magnitude
	local z = d / length
	local x = Vector3.yAxis:Cross(z)
	x = if x.Magnitude < 1e-4 then Vector3.xAxis else x.Unit
	local node = kit.box(parent, V(w, t, length), (a + b) / 2, color, opts)
	node.cf = CFrame.fromMatrix((a + b) / 2, x, z:Cross(x), z)
	return node
end

-- пучок меха: повёрнутые кубики по точкам
local function tufts(kit, parent, points, size: number, color: Color3)
	for i, at in points do
		local node = kit.box(parent, V(size, size, size), at, color:Lerp(DARK, (i % 3) * 0.03))
		node.cf = node.cf * CFrame.Angles(i * 0.7, i * 1.3, i * 0.4)
	end
end

-- полы одежды от пояса: сзади, по бокам и две спереди, чтобы ноги шагали свободно.
-- Крепятся к тазу, поэтому от первого лица прячутся вместе с ним
local function skirt(model, kit, color: Color3, trim: Color3?, length: number, jagged: boolean?)
	local hips = model.hips[1]
	local y = -length / 2
	kit.box(hips, V(0.43, length, 0.022), V(0, y, 0.145), color, { rx = -0.12 })
	sides(function(s)
		kit.box(hips, V(0.022, length, 0.24), V(0.215 * s, y, 0.01), color, { rz = 0.08 * s })
		kit.box(hips, V(0.13, length * 0.9, 0.02), V(0.148 * s, y * 0.9, -0.138), color, { rx = 0.1 })
		if trim then
			kit.box(hips, V(0.014, length * 0.9, 0.012), V(0.087 * s, y * 0.9, -0.151), trim, { rx = 0.1 })
		end
	end)
	if jagged then
		for i = -2, 2 do
			local drop = 0.05 + ((i * 7) % 3) * 0.028
			kit.box(hips, V(0.06, drop, 0.02), V(i * 0.085, -length - drop / 2 + 0.01, 0.17), color)
		end
		sides(function(s)
			kit.box(hips, V(0.02, 0.07, 0.07), V(0.232 * s, -length - 0.02, 0.06), color)
			kit.box(hips, V(0.05, 0.08, 0.02), V(0.165 * s, -length * 0.9 - 0.02, -0.15), color)
		end)
	end
end

-- дуга вокруг лица: по ней сидит мех йети
local ARCH = {
	{ 0.092, -0.012 }, { 0.142, 0.058 }, { 0.15, 0.185 }, { 0.112, 0.262 }, { 0.045, 0.29 },
	{ -0.045, 0.29 }, { -0.112, 0.262 }, { -0.15, 0.185 }, { -0.142, 0.058 }, { -0.092, -0.012 },
}

-- ставит блок вдоль отрезка, не меняя его размера
local function span(node, a: Vector3, b: Vector3)
	local z = (b - a).Unit
	local x = Vector3.yAxis:Cross(z)
	x = if x.Magnitude < 1e-4 then Vector3.xAxis else x.Unit
	node.cf = CFrame.fromMatrix((a + b) / 2, x, z:Cross(x), z)
end

-- полотнище вдоль отрезка: ширина всегда вправо, толщина наружу от спины
local function hang(node, a: Vector3, b: Vector3)
	local z = (b - a).Unit
	local x = (Vector3.xAxis - z * z.X).Unit
	node.cf = CFrame.fromMatrix((a + b) / 2, x, z:Cross(x), z)
end

-- плоская пластина лицом назад от a к b: для крыльев и перьев
local function plank(kit, parent, a: Vector3, b: Vector3, width: number, thick: number, color: Color3, opts)
	local z = (b - a).Unit
	local y = (Vector3.zAxis - z * z.Z).Unit
	local node = kit.box(parent, V(width, thick, (b - a).Magnitude), (a + b) / 2, color, opts)
	node.cf = CFrame.fromMatrix((a + b) / 2, y:Cross(z), y, z)
	return node
end

-- Стрижка сбоку: виски, затылок ступенькой и открытое ухо
local function haircut(model, kit, color: Color3)
	local head = model.head
	local fade = color:Lerp(DARK, 0.45)
	kit.box(head, V(0.252, 0.05, 0.19), V(0, 0.254, 0.034), color)
	kit.box(head, V(0.252, 0.13, 0.032), V(0, 0.178, 0.126), color)
	kit.box(head, V(0.2, 0.07, 0.024), V(0, 0.083, 0.122), fade)
	sides(function(s)
		kit.box(head, V(0.014, 0.062, 0.2), V(0.126 * s, 0.224, 0.028), color)
		kit.box(head, V(0.01, 0.1, 0.064), V(0.124 * s, 0.146, 0.092), fade)
		kit.box(head, V(0.01, 0.075, 0.028), V(0.124 * s, 0.158, -0.052), fade)
		kit.box(head, V(0.022, 0.058, 0.04), V(0.128 * s, 0.135, 0.016), model.head.children[2].color)
	end)
end

-- Капюшон: макушка со скатом к затылку, боковины с косым краем у лица и острый кончик сзади
local function hood(model, kit, cloth: Color3, trim: Color3?)
	local head = model.head
	local shade = cloth:Lerp(DARK, 0.5)
	local light = cloth:Lerp(C(1, 1, 1), 0.06)
	kit.box(head, V(0.252, 0.038, 0.222), V(0, 0.268, -0.022), light)
	kit.box(head, V(0.256, 0.03, 0.062), V(0, 0.262, -0.142), cloth, { rx = -0.3 })
	bar(kit, head, V(0, 0.27, 0.072), V(0, 0.19, 0.152), 0.252, 0.04, cloth)
	kit.box(head, V(0.252, 0.2, 0.038), V(0, 0.1, 0.14), cloth)
	kit.box(head, V(0.272, 0.075, 0.075), V(0, -0.008, 0.11), shade)
	kit.box(head, V(0.232, 0.046, 0.052), V(0, -0.024, -0.09), cloth)
	sides(function(s)
		kit.box(head, V(0.034, 0.092, 0.264), V(0.137 * s, 0.202, -0.004), cloth)
		kit.box(head, V(0.038, 0.092, 0.24), V(0.14 * s, 0.114, 0.016), light)
		kit.box(head, V(0.034, 0.108, 0.208), V(0.137 * s, 0.02, 0.032), cloth)
		kit.box(head, V(0.046, 0.046, 0.24), V(0.123 * s, 0.255, -0.014), cloth, { rz = 0.785 })
		-- край вокруг лица: косой и тёмный
		bar(kit, head, V(0.136 * s, 0.262, -0.146), V(0.144 * s, 0.14, -0.116), 0.044, 0.024, shade)
		bar(kit, head, V(0.144 * s, 0.14, -0.116), V(0.134 * s, -0.026, -0.084), 0.044, 0.024, shade)
		if trim then
			bar(kit, head, V(0.134 * s, 0.264, -0.162), V(0.142 * s, 0.14, -0.132), 0.014, 0.012, trim, NEON)
			bar(kit, head, V(0.142 * s, 0.14, -0.132), V(0.132 * s, -0.024, -0.1), 0.014, 0.012, trim, NEON)
		end
	end)
	kit.box(head, V(0.272, 0.024, 0.022), V(0, 0.258, -0.152), shade)
	if trim then
		kit.box(head, V(0.272, 0.012, 0.012), V(0, 0.262, -0.167), trim, NEON)
	end
	bar(kit, head, V(0, 0.258, 0.09), V(0, 0.15, 0.212), 0.13, 0.05, cloth)
	bar(kit, head, V(0, 0.156, 0.208), V(0, 0.048, 0.224), 0.064, 0.036, light)
end

local REST = { lift = 0, sway = 0, speed = 0, air = 0, slide = 0, extra = 0, spread = 1 }

-- пластина крыла: от a к b плоскостью назад
local function lay(node, a: Vector3, b: Vector3, width: number, thick: number)
	local z = (b - a).Unit
	local y = (Vector3.zAxis - z * z.Z).Unit
	node.cf = CFrame.fromMatrix((a + b) / 2, y:Cross(z), y, z)
	node.size = V(width, thick, (b - a).Magnitude)
end

-- Крылья складываются: shape(сторона, раскрытие 0..1) отдаёт список пластин и точки взмаха.
-- Взмах от плеча, дальний конец крыла чуть отстаёт; сложенные только подрагивают
local function wings(model, kit, shape)
	local chest = model.chest
	sides(function(s)
		local list = shape(s, 1)
		local nodes = {}
		for i, p in list do
			nodes[i] = kit.box(chest, V(p.w, p.t, 0.1), Vector3.zero, p.color, p.opts)
		end
		local rest, outer_part = {}, {}
		local last, pivot, middle
		local function move(t, m)
			local open = m.spread
			if not last or abs(open - last) > 0.003 then
				last = open
				local now, root, wrist = shape(s, open)
				pivot, middle = CFrame.new(root), CFrame.new(wrist)
				for i, p in now do
					lay(nodes[i], p.a, p.b, p.w, p.t)
					rest[i], outer_part[i] = nodes[i].cf, p.outer
				end
			end
			local phase = t * 2.2 + m.extra
			local power = (0.19 + m.air * 0.16) * (0.12 + 0.88 * open)
			local inner = pivot * CFrame.Angles(0, (-0.1 * open + sin(phase) * power) * s, sin(phase) * 0.07 * s * open)
				* pivot:Inverse()
			local outer = inner * middle * CFrame.Angles(0, sin(phase - 0.9) * power * 0.55 * s, sin(phase - 0.9) * 0.04 * s * open)
				* middle:Inverse()
			for i, node in nodes do
				node.cf = (if outer_part[i] then outer else inner) * rest[i]
			end
		end
		move(0, REST)
		kit.anim(move)
	end)
end

-- крылья летучей мыши: рука, пальцы и перепонка с вогнутым краем
local function bat_wings(model, kit, skin: Color3, fold: Color3, bone: Color3, claw: Color3)
	wings(model, kit, function(s: number, open: number)
		local list = {}
		local function put(a: Vector3, b: Vector3, width: number, thick: number, color: Color3, outer: boolean?)
			table.insert(list, { a = a, b = b, w = width, t = thick, color = color, outer = outer })
		end
		-- сложенное: кисть у лопатки, пальцы свисают вдоль спины
		local function at(x0: number, y0: number, z0: number, x1: number, y1: number, z1: number): Vector3
			return V(x0 * s, y0, z0):Lerp(V(x1 * s, y1, z1), open)
		end
		local root = at(0.07, 0.4, 0.14, 0.08, 0.42, 0.15)
		local wrist = at(0.25, 0.68, 0.21, 0.42, 0.86, 0.23)
		local tips = { at(0.4, 0.42, 0.25, 1.04, 0.94, 0.28), at(0.37, 0.1, 0.245, 0.95, 0.5, 0.29),
			at(0.27, -0.1, 0.23, 0.68, 0.2, 0.27), at(0.13, -0.04, 0.19, 0.34, 0.06, 0.2) }
		local low = at(0.06, 0.18, 0.14, 0.07, 0.18, 0.14)
		local layer = 0
		local function web(a: Vector3, b: Vector3, outer: boolean)
			local width = (b - a).Magnitude / 5 * 1.3
			for i = 1, 5 do
				local u = i / 5
				local edge = wrist:Lerp(a:Lerp(b, u), 1 - 0.22 * sin(u * pi))
				layer += 1
				put(wrist, edge + V(0, 0, layer * 0.0007), width, 0.009, skin:Lerp(fold, (i % 2) * 0.35), outer)
			end
		end
		for i = 1, 3 do
			web(tips[i], tips[i + 1], true)
		end
		web(tips[4], low, false)
		web(low, root:Lerp(wrist, 0.4), false)
		local thick = 0.7 + 0.3 * open
		for _, tip in tips do
			local middle = wrist:Lerp(tip, 0.55) + V(0, 0.025 * open, 0)
			put(wrist, middle, 0.034 * thick, 0.03, bone, true)
			put(middle, tip, 0.02 * thick, 0.022, bone, true)
		end
		put(root, wrist, 0.062 * thick, 0.048, bone)
		put(wrist, wrist + V(0.035 * s, 0.07 + 0.06 * open, 0), 0.034, 0.03, claw, true)
		return list, root, wrist
	end)
end

-- крылья ангела: три ряда перьев, маховые раскрыты веером
local function angel_wings(model, kit, white: Color3, cream: Color3, gold: Color3)
	local glow = { neon = true }
	local shiny = { metal = true }
	wings(model, kit, function(s: number, open: number)
		local list = {}
		local function put(a: Vector3, b: Vector3, width: number, thick: number, color: Color3, outer: boolean?, opts)
			table.insert(list, { a = a, b = b, w = width, t = thick, color = color, outer = outer, opts = opts })
		end
		local function at(x0: number, y0: number, z0: number, x1: number, y1: number, z1: number): Vector3
			return V(x0 * s, y0, z0):Lerp(V(x1 * s, y1, z1), open)
		end
		local function mix(folded: number, spread: number): number
			return folded + (spread - folded) * open
		end
		local root, elbow = at(0.07, 0.42, 0.14, 0.07, 0.44, 0.15), at(0.18, 0.66, 0.19, 0.3, 0.74, 0.21)
		local wrist, tip = at(0.3, 0.74, 0.22, 0.56, 0.85, 0.24), at(0.36, 0.52, 0.25, 0.86, 0.73, 0.27)
		local path = { root, elbow, wrist, tip }
		local function along(u: number): Vector3
			local k = math.clamp(u, 0, 0.999) * 3
			local i = math.floor(k) + 1
			return path[i]:Lerp(path[i + 1], k - i + 1)
		end
		-- перо под углом от отвесного в сторону: пластина и скруглённый кончик
		local function feather(from: Vector3, angle: number, long: number, width: number, color: Color3, edge: Color3,
			outer: boolean?, opts)
			local dir = V(sin(angle) * s, -cos(angle), 0)
			local slim = 0.8 + 0.2 * open
			put(from, from + dir * long * 0.84, width * slim, 0.012, color, outer)
			put(from + dir * long * 0.8, from + dir * long, width * 0.55 * slim, 0.01, edge, outer, opts)
		end
		for i = 0, 6 do
			local u = i / 6
			feather(wrist:Lerp(tip, u) + V(0, 0, i * 0.0016), mix(-0.02 + u * 0.22, 0.5 + u * 1.25),
				mix(0.6, 0.5) + sin(u * pi) * mix(0.08, 0.12), 0.088, white, gold, true, glow)
		end
		for i = 0, 5 do
			local u = i / 6
			feather(along(u * 0.66 + 0.05) + V(0, 0, 0.016 + i * 0.0016), mix(u * 0.06, 0.04 + u * 0.42),
				(0.27 + u * 0.19) * mix(1.15, 1), 0.09, cream, white, false)
		end
		for i = 0, 8 do
			local u = i / 8
			feather(along(u * 0.94) + V(0, 0.012, 0.032 + i * 0.0012), mix(0.04 + u * 0.14, 0.12 + u * 0.95),
				0.15 + (i % 2) * 0.03, 0.095, gold:Lerp(white, 0.55), gold:Lerp(white, 0.25), u > 0.66)
		end
		for i = 1, 3 do
			put(path[i] + V(0, 0.015, 0.04), path[i + 1] + V(0, 0.015, 0.04), 0.05 - i * 0.008, 0.03, gold, i == 3, shiny)
		end
		return list, root, wrist
	end)
end

-- Плащи и ленты: цепочка полотнищ. Висят, на бегу и в прыжке отлетают назад, на стрейфе
-- их заносит в сторону. Возвращает функцию «пришить блок к полотнищу»: x вбок, y наружу, z вниз
local function cape(kit, parent, spec)
	local n, long = spec.count, spec.length / spec.count
	local segments, riders = {}, {}
	for i = 1, n do
		local k = (i - 1) / math.max(n - 1, 1)
		local width = spec.top + (spec.bottom - spec.top) * k
		segments[i] = kit.box(parent, V(width, spec.thick or 0.016, long + 0.024), spec.at, spec.color(i), spec.opts)
	end
	local rest, gain, seed = spec.rest or 0.1, spec.gain or 1, spec.seed or 0
	local function move(t, m)
		local p = spec.at
		for i, node in segments do
			local k = i / n
			local wave = sin(t * (2.8 + m.speed * 0.5) - i * 1.2 + seed)
			local lift = math.clamp(rest + m.lift * gain * (0.45 + 0.55 * k) + wave * (0.025 + m.speed * 0.012) * k, 0.03, 1.5)
			local side = (spec.splay or 0) + m.sway * gain * k + sin(t * 1.6 - i * 0.7 + seed) * 0.022 * k
			local q = p + V(sin(side), -cos(side) * cos(lift), cos(side) * sin(lift)) * long
			hang(node, p, q)
			p = q
		end
		for _, rider in riders do
			rider.node.cf = segments[rider.segment].cf * rider.offset
		end
	end
	move(0, REST)
	kit.anim(move)
	return function(segment: number, node, offset: CFrame)
		node.cf = segments[segment].cf * offset
		table.insert(riders, { node = node, segment = segment, offset = offset })
	end, long
end

-- хвост из звеньев от поясницы: виляет и остаётся цельным. Шипы и брюхо сидят на звеньях
local function tail(model, kit, spec)
	local waist = model.waist
	local points = spec.points
	local n = #points - 1
	local links, tips = {}, {}
	for i = 1, n do
		local w = spec.thick * (1 - (i - 1) / n * 0.68)
		local long = (points[i + 1] - points[i]).Magnitude + w * 0.55
		local link = { w = w, long = long, main = kit.box(waist, V(w, w * 0.9, long), points[i], spec.color) }
		if spec.under then
			link.under = kit.box(waist, V(w * 0.66, 0.024, long * 0.94), points[i], spec.under)
		end
		if spec.spike and i > 1 then
			link.spike = kit.box(waist, V(0.028, w * 0.48, w * 0.48), points[i], spec.spike)
		end
		links[i] = link
	end
	local function move(t, m)
		local moved = {}
		for i, point in points do
			local k = (i - 1) / n
			moved[i] = point + V((sin(t * 2.6 - k * 2.4) * (0.1 + m.speed * 0.004) + m.sway * 0.24) * k,
				(m.lift * 0.2 + sin(t * 1.7 - k) * 0.018) * k + m.slide * point.Z * 0.6, 0)
		end
		for i, link in links do
			span(link.main, moved[i], moved[i + 1])
			local cf = link.main.cf
			if link.under then
				link.under.cf = cf * CFrame.new(0, -link.w * 0.45, 0)
			end
			if link.spike then
				link.spike.cf = cf * CFrame.new(0, link.w * 0.5, 0) * CFrame.Angles(pi / 4, 0, 0)
			end
		end
		local last = links[n].main.cf * CFrame.new(0, 0, links[n].long / 2)
		for _, tip in tips do
			tip.node.cf = last * tip.offset
		end
	end
	move(0, REST)
	kit.anim(move)
	return function(node, offset: CFrame)
		node.cf = links[n].main.cf * CFrame.new(0, 0, links[n].long / 2) * offset
		table.insert(tips, { node = node, offset = offset })
	end
end

-- огонёк из сопла: тянется и дрожит
local function flame(kit, parent, at: Vector3, width: number, long: number, outer: Color3, inner: Color3)
	local a = kit.box(parent, V(width, long, width), at + V(0, -long / 2, 0), outer, { neon = true, alpha = 0.25 })
	local b = kit.box(parent, V(width * 0.55, long * 0.6, width * 0.55), at + V(0, -long * 0.3, 0), inner, NEON)
	kit.anim(function(t)
		local k = 1 + sin(t * 23 + at.X * 40) * 0.22 + sin(t * 37) * 0.1
		a.size, b.size = V(width, long * k, width), V(width * 0.55, long * 0.6 * k, width * 0.55)
		a.cf, b.cf = CFrame.new(at + V(0, -long * k / 2, 0)), CFrame.new(at + V(0, -long * 0.3 * k, 0))
	end)
end

-- маленький череп с горящими глазами, смотрит в -Z своих осей. Возвращает блоки
local function mini_skull(kit, parent, cf: CFrame, k: number, eye: Color3)
	local list = {}
	local function add(size, at, color, opts)
		local node = kit.box(parent, size * k, Vector3.zero, color, opts)
		node.cf = cf * CFrame.new(at * k)
		table.insert(list, { node = node, at = CFrame.new(at * k) })
	end
	add(V(0.1, 0.085, 0.09), V(0, 0, 0), BONE)
	add(V(0.066, 0.034, 0.068), V(0, -0.055, -0.008), BONE)
	for s = -1, 1, 2 do
		add(V(0.028, 0.028, 0.008), V(s * 0.025, 0, -0.047), eye, NEON)
	end
	return list
end

-- Ниндзя --------------------------------------------------------------------

local NAVY, SCARF = C(0.07, 0.085, 0.14), C(0.85, 0.06, 0.08)
local FLESH = C(0.89, 0.69, 0.53)

function head_.ninja(model, look, kit)
	local head = model.head
	hood(model, kit, NAVY, nil)
	kit.box(head, V(0.318, 0.04, 0.3), V(0, 0.214, -0.006), SCARF)
	kit.box(head, V(0.12, 0.038, 0.012), V(0, 0.214, -0.161), STEEL, METAL)
	kit.box(head, V(0.02, 0.02, 0.006), V(0, 0.214, -0.169), SCARF, { rz = 0.785 })
	kit.box(head, V(0.06, 0.05, 0.04), V(0, 0.21, 0.165), SCARF)
	-- длинные концы повязки: на бегу летят следом
	for i, s in { -1, 1 } do
		cape(kit, head, { at = V(0.022 * s, 0.21, 0.18), count = 3, length = 0.17 + i * 0.04, top = 0.042, bottom = 0.032,
			rest = 0.62, gain = 1.2, splay = 0.34 * s, seed = i * 2, color = function(n)
				return SCARF:Lerp(DARK, n * 0.05)
			end })
	end
end

function face_.ninja(model, look, kit)
	local head, push = model.head, kit.push
	local z = -0.1185 - push
	-- лицо под тканью, видна только прорезь с глазами
	kit.box(head, V(0.214, 0.058, 0.004), V(0, 0.146, z), FLESH)
	sides(function(s)
		kit.box(head, V(0.048, 0.024, 0.005), V(0.05 * s, 0.142, z - 0.003), WHITE)
		kit.box(head, V(0.02, 0.024, 0.005), V(0.042 * s, 0.142, z - 0.006), DARK)
		kit.box(head, V(0.1, 0.028, 0.008), V(0.05 * s, 0.171, z - 0.006), NAVY, { rz = 0.2 * s })
	end)
	kit.box(head, V(0.05, 0.085, 0.014), V(0, 0.072, z - 0.004), NAVY:Lerp(WHITE, 0.05))
	for i, y in { 0.066, 0.036 } do
		kit.box(head, V(0.2 - i * 0.03, 0.006, 0.006), V(0, y, z - 0.012), DARK)
	end
end

function top_.ninja(model, look, kit)
	local chest, waist = model.chest, model.waist
	local wrap, plate = C(0.15, 0.18, 0.28), C(0.09, 0.09, 0.12)
	sides(function(s)
		kit.box(chest, V(0.07, 0.33, 0.014), V(0.022 * s, 0.375, -0.116 - (s + 1) * 0.004), wrap, { rz = 0.56 * s })
	end)
	-- наплечник только на одном плече
	for i = 0, 2 do
		kit.box(chest, V(0.17 - i * 0.012, 0.042, 0.23 - i * 0.012), V(-0.26 - i * 0.022, 0.525 - i * 0.045, 0),
			if i == 1 then plate else plate:Lerp(SCARF, 0.12), { rz = 0.34 })
		kit.box(chest, V(0.172 - i * 0.012, 0.008, 0.232 - i * 0.012), V(-0.255 - i * 0.022, 0.505 - i * 0.045, 0), SCARF, { rz = 0.34 })
	end
	bar(kit, chest, V(0.14, 0.49, -0.135), V(-0.13, 0.27, -0.135), 0.038, 0.012, plate)
	for _, at in { V(0.075, 0.437, -0.147), V(-0.015, 0.364, -0.147) } do
		for i = 0, 1 do
			kit.box(chest, V(0.058, 0.016, 0.008), at, STEEL, { metal = true, rz = i * pi / 2 + 0.3 })
		end
		kit.box(chest, V(0.014, 0.014, 0.012), at, DARK)
	end
	kit.box(chest, V(0.25, 0.062, 0.25), V(0, 0.505, 0), SCARF)
	kit.box(waist, V(0.33, 0.06, 0.222), V(0, 0.1, 0), SCARF)
	kit.box(waist, V(0.06, 0.055, 0.03), V(-0.08, 0.1, -0.118), SCARF:Lerp(DARK, 0.2))
	for i, x in { -0.1, -0.062 } do
		kit.box(waist, V(0.032, 0.11 + i * 0.025, 0.012), V(x, 0.02 - i * 0.01, -0.124), SCARF, { rz = 0.3 - i * 0.2 })
	end
	for i = 1, 2 do
		for _, z in { -0.075, -0.035, 0.005 } do
			kit.ring(model.arms[i][2], 0.136, 0.136, 0.024, z, C(0.62, 0.62, 0.66))
		end
	end
end

function back_.ninja(model, look, kit)
	local chest = model.chest
	-- огромный сюрикен за спиной
	local middle = V(0, 0.31, 0.185)
	local edge = C(0.82, 0.85, 0.9)
	for i = 0, 3 do
		local a = pi / 4 + i * pi / 2
		local dir, turn = V(cos(a), sin(a), 0), V(-sin(a), cos(a), 0)
		local bend = middle + dir * 0.21
		local tip = middle + dir * 0.33 + turn * 0.06
		plank(kit, chest, middle, bend, 0.1, 0.022, STEEL, METAL)
		plank(kit, chest, bend - dir * 0.02, middle + dir * 0.285 + turn * 0.03, 0.062, 0.02, STEEL, METAL)
		plank(kit, chest, middle + dir * 0.27 + turn * 0.022, tip, 0.028, 0.018, edge, METAL)
		plank(kit, chest, middle + turn * 0.048, bend + turn * 0.038 + V(0, 0, 0.003), 0.014, 0.022, edge, METAL)
	end
	kit.box(chest, V(0.13, 0.13, 0.04), middle, C(0.1, 0.1, 0.13), { rz = pi / 4 })
	kit.box(chest, V(0.07, 0.07, 0.05), middle, SCARF)
	kit.box(chest, V(0.026, 0.026, 0.06), middle, DARK, { rz = pi / 4 })
	-- длинный конец шарфа уходит вбок и не закрывает сюрикен
	cape(kit, chest, { at = V(-0.12, 0.515, 0.16), count = 6, length = 0.7, top = 0.09, bottom = 0.052,
		rest = 0.55, gain = 1.1, splay = -0.62, seed = 1.7, color = function(n)
			return SCARF:Lerp(DARK, n * 0.06)
		end })
end

function legs_.ninja(model, look, kit)
	for i = 1, 2 do
		kit.ring(model.legs[i][1], 0.25, 0.268, 0.2, -0.02, NAVY)
		kit.ring(model.legs[i][1], 0.254, 0.272, 0.022, 0.07, SCARF)
		for _, z in { -0.1, -0.055, -0.01, 0.035 } do
			kit.ring(model.legs[i][2], 0.196, 0.214, 0.032, z, C(0.62, 0.62, 0.66))
		end
	end
	-- короткий клинок поперёк поясницы
	local hips = model.hips[1]
	bar(kit, hips, V(-0.16, 0.055, 0.155), V(0.24, -0.04, 0.17), 0.03, 0.04, BLACK)
	bar(kit, hips, V(-0.16, 0.055, 0.155), V(-0.28, 0.084, 0.15), 0.026, 0.03, SCARF)
	kit.box(hips, V(0.018, 0.064, 0.064), V(-0.16, 0.055, 0.155), GOLD, { metal = true, rz = -0.23 })
end

function shoes_.ninja(model, look, kit)
	for i = 1, 2 do
		kit.box(model.legs[i][3], V(0.014, 0.12, 0.09), V(0, 0.002, -0.122), DARK)
		kit.ring(model.legs[i][3], 0.205, 0.125, 0.04, 0.05, SCARF)
	end
end

-- Джаггернаут ----------------------------------------------------------------

local OLIVE, OLIVE_D, HAZARD = C(0.33, 0.37, 0.22), C(0.18, 0.2, 0.13), C(1.0, 0.76, 0.05)

function head_.juggernaut(model, look, kit)
	local head = model.head
	kit.box(head, V(0.34, 0.29, 0.32), V(0, 0.145, 0.01), OLIVE)
	kit.box(head, V(0.3, 0.05, 0.28), V(0, 0.305, 0.012), OLIVE_D)
	kit.box(head, V(0.06, 0.04, 0.34), V(0, 0.335, 0.012), HAZARD)
	kit.box(head, V(0.27, 0.075, 0.03), V(0, 0.16, -0.155), DARK)
	kit.box(head, V(0.235, 0.026, 0.012), V(0, 0.16, -0.172), C(1.0, 0.42, 0.05), NEON)
	kit.box(head, V(0.25, 0.085, 0.045), V(0, 0.045, -0.158), OLIVE_D)
	for _, x in { -0.06, 0, 0.06 } do
		kit.box(head, V(0.022, 0.055, 0.012), V(x, 0.045, -0.184), DARK)
	end
	sides(function(s)
		kit.box(head, V(0.04, 0.12, 0.13), V(0.185 * s, 0.13, 0.02), OLIVE_D)
		kit.box(head, V(0.012, 0.05, 0.05), V(0.211 * s, 0.13, 0.02), STEEL, METAL)
	end)
end

function face_.juggernaut(model, look, kit)
	kit.eyes(C(1.0, 0.5, 0.1), true, 0.045)
end

function top_.juggernaut(model, look, kit)
	local chest, waist = model.chest, model.waist
	kit.box(chest, V(0.43, 0.25, 0.085), V(0, 0.37, -0.12), OLIVE)
	kit.box(chest, V(0.43, 0.27, 0.06), V(0, 0.37, 0.12), OLIVE)
	kit.box(chest, V(0.3, 0.085, 0.05), V(0, 0.515, -0.12), OLIVE_D)
	kit.box(chest, V(0.3, 0.11, 0.05), V(0, 0.53, 0.125), OLIVE_D)
	sides(function(s)
		kit.box(chest, V(0.05, 0.095, 0.24), V(0.15 * s, 0.52, 0), OLIVE_D)
		kit.box(chest, V(0.19, 0.08, 0.27), V(0.285 * s, 0.515, 0), OLIVE, { rz = -0.14 * s })
		kit.box(chest, V(0.15, 0.06, 0.25), V(0.31 * s, 0.448, 0), OLIVE_D, { rz = -0.14 * s })
		kit.box(chest, V(0.194, 0.02, 0.274), V(0.29 * s, 0.487, 0), HAZARD, { rz = -0.14 * s })
	end)
	-- патронная лента через грудь
	for i = 0, 7 do
		kit.box(chest, V(0.028, 0.075, 0.03), V(-0.17 + i * 0.048, 0.475 - i * 0.029, -0.178), GOLD, { metal = true, rz = 0.54 })
	end
	kit.box(waist, V(0.36, 0.13, 0.25), V(0, 0.17, 0), OLIVE_D)
	for _, x in { -0.11, 0, 0.11 } do
		kit.box(waist, V(0.085, 0.09, 0.05), V(x, 0.15, -0.14), OLIVE)
	end
	for i = 1, 2 do
		kit.ring(model.arms[i][2], 0.175, 0.175, 0.13, -0.025, OLIVE)
		kit.ring(model.arms[i][2], 0.18, 0.18, 0.024, -0.025, HAZARD)
	end
end

function back_.juggernaut(model, look, kit)
	local chest = model.chest
	kit.box(chest, V(0.3, 0.3, 0.13), V(0, 0.34, 0.21), OLIVE_D)
	sides(function(s)
		kit.box(chest, V(0.085, 0.34, 0.085), V(0.19 * s, 0.33, 0.2), STEEL, METAL)
		kit.box(chest, V(0.092, 0.035, 0.092), V(0.19 * s, 0.42, 0.2), HAZARD)
		kit.box(chest, V(0.04, 0.05, 0.04), V(0.19 * s, 0.525, 0.2), DARK)
	end)
	local lamp = kit.box(chest, V(0.06, 0.06, 0.02), V(0, 0.4, 0.282), C(1, 0.15, 0.1), NEON)
	kit.anim(function(t)
		lamp.color = if sin(t * 6) > 0 then C(1, 0.15, 0.1) else C(0.35, 0.05, 0.04)
	end)
end

function legs_.juggernaut(model, look, kit)
	kit.box(model.hips[1], V(0.2, 0.2, 0.035), V(0, -0.09, -0.15), OLIVE)
	for i = 1, 2 do
		kit.ring(model.legs[i][1], 0.25, 0.27, 0.18, -0.01, OLIVE)
		kit.ring(model.legs[i][2], 0.23, 0.25, 0.11, 0.13, OLIVE_D)
		kit.ring(model.legs[i][2], 0.215, 0.235, 0.16, -0.08, OLIVE)
	end
end

function shoes_.juggernaut(model, look, kit)
	for i = 1, 2 do
		kit.ring(model.legs[i][3], 0.235, 0.15, 0.2, 0.05, OLIVE_D)
		kit.ring(model.legs[i][3], 0.225, 0.14, 0.09, -0.12, STEEL, METAL)
	end
end

-- Диджей ----------------------------------------------------------------------

local PINK, CYAN, PLUM = C(1.0, 0.12, 0.66), C(0.1, 0.95, 1.0), C(0.14, 0.06, 0.24)

function head_.synth(model, look, kit)
	local head = model.head
	haircut(model, kit, look.hair)
	-- зачёс вверх
	kit.box(head, V(0.25, 0.06, 0.2), V(0, 0.296, -0.03), look.hair, { rx = 0.1 })
	kit.box(head, V(0.22, 0.05, 0.11), V(0, 0.33, -0.09), look.hair:Lerp(WHITE, 0.18), { rx = 0.28 })
	kit.box(head, V(0.31, 0.038, 0.066), V(0, 0.355, 0.005), PLUM)
	kit.box(head, V(0.19, 0.012, 0.07), V(0, 0.378, 0.005), PINK, NEON)
	sides(function(s)
		kit.box(head, V(0.035, 0.2, 0.05), V(0.163 * s, 0.255, 0.01), PLUM)
		kit.box(head, V(0.065, 0.15, 0.15), V(0.172 * s, 0.135, 0.01), PLUM)
		kit.box(head, V(0.012, 0.105, 0.105), V(0.208 * s, 0.135, 0.01), CYAN, NEON)
		kit.box(head, V(0.014, 0.055, 0.055), V(0.213 * s, 0.135, 0.01), PLUM)
	end)
end

function face_.synth(model, look, kit)
	local head, push = model.head, kit.push
	kit.box(head, V(0.27, 0.058, 0.018), V(0, 0.147, -0.128 - push), PINK, NEON)
	kit.box(head, V(0.27, 0.012, 0.02), V(0, 0.181, -0.128 - push), BLACK)
	kit.box(head, V(0.05, 0.012, 0.006), V(-0.07, 0.162, -0.139 - push), WHITE, NEON)
end

function top_.synth(model, look, kit)
	local chest = model.chest
	-- солнце из полосок на груди
	local colors = { C(1.0, 0.85, 0.2), C(1.0, 0.6, 0.15), C(1.0, 0.36, 0.3), PINK }
	for i, w in { 0.09, 0.14, 0.17, 0.18 } do
		kit.box(chest, V(w, 0.022, 0.01), V(0, 0.455 - (i - 1) * 0.033, -0.117), colors[i], NEON)
	end
	sides(function(s)
		kit.box(chest, V(0.1, 0.06, 0.2), V(0.1 * s, 0.52, 0.01), CYAN:Lerp(PLUM, 0.75), { rz = 0.35 * s })
		kit.box(chest, V(0.012, 0.25, 0.008), V(0.178 * s, 0.375, -0.115), CYAN, NEON)
		kit.box(chest, V(0.14, 0.012, 0.176), V(0.217 * s, 0.508, 0), PINK, NEON)
	end)
	for i = 1, 2 do
		kit.ring(model.arms[i][2], 0.138, 0.138, 0.022, -0.06, CYAN, NEON)
		kit.ring(model.arms[i][2], 0.138, 0.138, 0.022, -0.02, PINK, NEON)
	end
end

function back_.synth(model, look, kit)
	local chest = model.chest
	kit.box(chest, V(0.46, 0.22, 0.12), V(0, 0.34, 0.18), C(0.09, 0.07, 0.14))
	sides(function(s)
		kit.box(chest, V(0.13, 0.13, 0.014), V(0.13 * s, 0.33, 0.243), CYAN, NEON)
		kit.box(chest, V(0.09, 0.09, 0.016), V(0.13 * s, 0.33, 0.248), DARK, { rz = 0.785 })
		kit.box(chest, V(0.04, 0.04, 0.02), V(0.13 * s, 0.33, 0.252), PINK, NEON)
	end)
	-- эквалайзер прыгает над колонкой
	for i = 1, 9 do
		local x = -0.2 + (i - 1) * 0.05
		local node = kit.box(chest, V(0.034, 0.08, 0.034), V(x, 0.5, 0.18), PINK:Lerp(CYAN, (i - 1) / 8), NEON)
		local function set(t)
			local h = 0.05 + abs(sin(t * 5 + i * 1.7)) * 0.13 + abs(sin(t * 3.1 + i)) * 0.06
			node.size = V(0.034, h, 0.034)
			node.cf = CFrame.new(x, 0.462 + h / 2, 0.18)
		end
		set(1)
		kit.anim(set)
	end
end

function legs_.synth(model, look, kit)
	for i = 1, 2 do
		kit.stripes(model.legs[i][1], PINK)
		kit.stripes(model.legs[i][2], CYAN)
		kit.ring(model.legs[i][2], 0.21, 0.23, 0.07, -0.13, PLUM)
	end
end

function shoes_.synth(model, look, kit)
	for i = 1, 2 do
		kit.ring(model.legs[i][3], 0.215, 0.135, 0.16, 0.06, WHITE)
		kit.ring(model.legs[i][4], 0.222, 0.04, 0.325, 0, CYAN, NEON)
	end
end

-- Динозавр ----------------------------------------------------------------------

local DINO, DINO_D, BELLY, SPIKE = C(0.27, 0.66, 0.23), C(0.16, 0.45, 0.16), C(0.96, 0.88, 0.5), C(1.0, 0.55, 0.08)

function head_.dino(model, look, kit)
	local head = model.head
	-- голова как у костюма: лицо выглядывает из пасти, бока закрыты целиком
	kit.box(head, V(0.32, 0.1, 0.3), V(0, 0.285, 0.008), DINO)
	kit.box(head, V(0.32, 0.29, 0.07), V(0, 0.1, 0.128), DINO)
	kit.box(head, V(0.31, 0.055, 0.11), V(0, -0.028, -0.088), DINO)
	kit.box(head, V(0.27, 0.014, 0.012), V(0, -0.002, -0.142), BELLY)
	sides(function(s)
		kit.box(head, V(0.046, 0.29, 0.268), V(0.143 * s, 0.1, -0.006), DINO)
		kit.box(head, V(0.05, 0.05, 0.29), V(0.14 * s, 0.322, 0.008), DINO, { rz = 0.785 })
		-- сбоку линия пасти и ухо
		kit.box(head, V(0.006, 0.016, 0.17), V(0.167 * s, 0.205, -0.05), DINO_D)
		kit.box(head, V(0.006, 0.016, 0.09), V(0.167 * s, 0.016, -0.09), DINO_D, { rx = -0.3 })
		kit.box(head, V(0.01, 0.046, 0.046), V(0.168 * s, 0.11, 0.06), DINO_D, { rx = 0.785 })
		for i, z in { -0.12, -0.08, -0.04 } do
			kit.box(head, V(0.014, 0.03 - i * 0.004, 0.02), V(0.163 * s, 0.186, z), WHITE)
		end
		-- глаза торчат сверху
		kit.box(head, V(0.084, 0.09, 0.084), V(0.095 * s, 0.368, -0.05), DINO)
		kit.box(head, V(0.062, 0.066, 0.012), V(0.095 * s, 0.374, -0.096), WHITE)
		kit.box(head, V(0.03, 0.036, 0.008), V(0.092 * s, 0.37, -0.105), DARK)
		kit.box(head, V(0.09, 0.016, 0.09), V(0.095 * s, 0.418, -0.05), DINO_D, { rz = 0.12 * s })
		kit.box(head, V(0.022, 0.018, 0.012), V(0.055 * s, 0.314, -0.262), DINO_D)
		for _, z in { -0.19, -0.15 } do
			kit.box(head, V(0.018, 0.03, 0.022), V(0.116 * s, 0.218, z), WHITE)
		end
	end)
	-- морда козырьком и зубы
	kit.box(head, V(0.26, 0.085, 0.11), V(0, 0.27, -0.175), DINO)
	kit.box(head, V(0.21, 0.068, 0.05), V(0, 0.264, -0.245), DINO)
	for i = -3, 3 do
		kit.box(head, V(0.022, if i % 2 == 0 then 0.036 else 0.024, 0.018), V(i * 0.033, 0.218, -0.258 + abs(i) * 0.002), WHITE)
	end
	for _, x in { -0.09, -0.045, 0.045, 0.09 } do
		kit.box(head, V(0.022, 0.028, 0.016), V(x, 0.008, -0.14), WHITE)
	end
	for _, at in { V(0, 0.355, 0.035), V(0, 0.335, 0.125), V(0, 0.235, 0.17), V(0, 0.12, 0.172), V(0, 0.01, 0.17) } do
		kit.box(head, V(0.032, 0.064, 0.064), at, SPIKE, { rx = 0.785 })
	end
end

function face_.dino(model, look, kit)
	kit.eyes(DARK, false, 0.038)
	sides(function(s)
		kit.box(model.head, V(0.042, 0.022, 0.006), V(0.085 * s, 0.098, -0.12 - kit.push), C(1.0, 0.48, 0.45))
	end)
end

function top_.dino(model, look, kit)
	local chest, waist = model.chest, model.waist
	kit.box(chest, V(0.23, 0.25, 0.018), V(0, 0.365, -0.117), BELLY)
	kit.box(waist, V(0.21, 0.19, 0.018), V(0, 0.175, -0.106), BELLY)
	for _, y in { 0.29, 0.355, 0.42 } do
		kit.box(chest, V(0.23, 0.008, 0.006), V(0, y, -0.128), BELLY:Lerp(DINO_D, 0.45))
	end
	for _, y in { 0.13, 0.195 } do
		kit.box(waist, V(0.21, 0.008, 0.006), V(0, y, -0.117), BELLY:Lerp(DINO_D, 0.45))
	end
	for i = 1, 2 do
		kit.ring(model.arms[i][2], 0.142, 0.142, 0.028, -0.075, DINO_D)
	end
end

function back_.dino(model, look, kit)
	local chest = model.chest
	for _, spec in { { 0.49, 0.1 }, { 0.39, 0.12 }, { 0.28, 0.11 }, { 0.18, 0.085 } } do
		kit.box(chest, V(0.035, spec[2], spec[2]), V(0, spec[1], 0.135), SPIKE, { rx = 0.785 })
	end
	local attach = tail(model, kit, { thick = 0.17, color = DINO, under = BELLY, spike = SPIKE,
		points = { V(0, 0.11, 0.09), V(0, 0.02, 0.18), V(0, -0.07, 0.26), V(0, -0.14, 0.34), V(0, -0.16, 0.42),
			V(0, -0.13, 0.49) } })
	attach(kit.box(model.waist, V(0.03, 0.07, 0.07), Vector3.zero, SPIKE), CFrame.new(0, 0, 0.012) * CFrame.Angles(pi / 4, 0, 0))
end

function legs_.dino(model, look, kit)
	for i = 1, 2 do
		kit.ring(model.legs[i][1], 0.242, 0.262, 0.2, 0.02, DINO)
		kit.ring(model.legs[i][2], 0.2, 0.218, 0.04, -0.12, DINO_D)
	end
end

function shoes_.dino(model, look, kit)
	for i = 1, 2 do
		local foot = model.legs[i][3]
		kit.box(foot, V(0.235, 0.12, 0.3), V(0, 0.004, -0.04), DINO)
		for _, x in { -0.078, 0, 0.078 } do
			kit.box(foot, V(0.042, 0.042, 0.07), V(x, -0.028, -0.215), WHITE)
		end
	end
end

-- Ковбой -----------------------------------------------------------------------

local LEATHER, TAN_HAT = C(0.36, 0.2, 0.09), C(0.42, 0.26, 0.13)

function head_.cowboy(model, look, kit)
	local head = model.head
	local under = TAN_HAT:Lerp(BLACK, 0.3)
	kit.box(head, V(0.44, 0.024, 0.45), V(0, 0.264, 0), TAN_HAT)
	kit.box(head, V(0.3, 0.022, 0.08), V(0, 0.254, -0.252), TAN_HAT, { rx = -0.22 })
	kit.box(head, V(0.3, 0.022, 0.07), V(0, 0.274, 0.248), TAN_HAT, { rx = -0.26 })
	sides(function(s)
		kit.box(head, V(0.09, 0.024, 0.43), V(0.245 * s, 0.29, 0), TAN_HAT, { rz = 0.55 * s })
		kit.box(head, V(0.03, 0.018, 0.34), V(0.292 * s, 0.33, 0), under, { rz = 0.9 * s })
		kit.box(head, V(0.085, 0.03, 0.22), V(0.074 * s, 0.444, 0.005), TAN_HAT, { rz = -0.2 * s })
	end)
	kit.box(head, V(0.268, 0.1, 0.258), V(0, 0.323, 0.005), TAN_HAT)
	kit.box(head, V(0.246, 0.07, 0.236), V(0, 0.402, 0.005), TAN_HAT)
	kit.box(head, V(0.07, 0.014, 0.23), V(0, 0.438, 0.005), under)
	kit.box(head, V(0.276, 0.038, 0.266), V(0, 0.296, 0.005), C(0.13, 0.07, 0.04))
	for i = 0, 1 do
		kit.box(head, V(0.038, 0.038, 0.012 + i * 0.002), V(0, 0.296, -0.133), GOLD, { metal = true, rz = i * pi / 4 })
	end
	for _, x in { -0.09, -0.05, 0.05, 0.09 } do
		kit.box(head, V(0.016, 0.016, 0.01), V(x, 0.296, -0.132), STEEL, { metal = true, rz = pi / 4 })
	end
end

function face_.cowboy(model, look, kit)
	local head, push = model.head, kit.push
	local red, dark = C(0.66, 0.07, 0.07), C(0.45, 0.04, 0.05)
	-- бандана обходит голову кругом и завязана на затылке
	kit.box(head, V(0.29, 0.092, 0.018), V(0, 0.05, -0.12 - push), red)
	sides(function(s)
		kit.box(head, V(0.016, 0.07, 0.27), V(0.14 * s, 0.062, 0.02), red)
	end)
	kit.box(head, V(0.296, 0.06, 0.016), V(0, 0.067, 0.157), red)
	kit.box(head, V(0.052, 0.046, 0.034), V(0, 0.066, 0.175), dark)
	for i, s in { -1, 1 } do
		cape(kit, head, { at = V(0.014 * s, 0.055, 0.19), count = 2, length = 0.14, top = 0.036, bottom = 0.028,
			rest = 0.45, gain = 1.1, splay = 0.35 * s, seed = i, color = function()
				return dark
			end })
	end
	kit.box(head, V(0.15, 0.052, 0.018), V(0, -0.012, -0.122 - push), red)
	kit.box(head, V(0.056, 0.05, 0.016), V(0, -0.048, -0.124 - push), red)
	for _, x in { -0.07, 0, 0.07 } do
		kit.box(head, V(0.014, 0.014, 0.004), V(x, 0.052, -0.131 - push), WHITE, { rz = pi / 4 })
	end
	-- тень от полей и прищур
	kit.box(head, V(0.242, 0.05, 0.004), V(0, 0.19, -0.119 - push), C(0.36, 0.23, 0.17))
	sides(function(s)
		kit.box(head, V(0.042, 0.016, 0.006), V(0.052 * s, 0.142, -0.121 - push), BLACK)
		kit.box(head, V(0.07, 0.014, 0.006), V(0.054 * s, 0.163, -0.122 - push), C(0.2, 0.11, 0.05), { rz = 0.12 * s })
	end)
end

-- пончо: сужается книзу спереди и сзади, полосатое
function top_.cowboy(model, look, kit)
	local chest = model.chest
	local red, cream, brown = C(0.68, 0.15, 0.09), C(0.92, 0.82, 0.6), C(0.33, 0.18, 0.1)
	local rows = { { 0.56, red }, { 0.54, cream }, { 0.47, red }, { 0.38, brown }, { 0.28, red }, { 0.17, cream }, { 0.075, red } }
	for i, row in rows do
		local y = 0.475 - (i - 1) * 0.046
		kit.box(chest, V(row[1], 0.048, 0.022), V(0, y, -0.13 - (i % 2) * 0.002), row[2])
		kit.box(chest, V(row[1], 0.048, 0.022), V(0, y, 0.128 + (i % 2) * 0.002), row[2])
	end
	kit.box(chest, V(0.57, 0.042, 0.28), V(0, 0.515, 0), red)
	kit.box(chest, V(0.574, 0.012, 0.284), V(0, 0.518, 0), cream)
	kit.box(chest, V(0.2, 0.05, 0.22), V(0, 0.535, 0), brown)
	kit.box(chest, V(0.04, 0.04, 0.012), V(-0.14, 0.43, -0.147), GOLD, { metal = true })
	kit.box(chest, V(0.04, 0.04, 0.01), V(-0.14, 0.43, -0.149), GOLD, { metal = true, rz = 0.785 })
	for i = 1, 2 do
		kit.ring(model.arms[i][2], 0.14, 0.14, 0.055, -0.05, LEATHER)
	end
end

function back_.cowboy(model, look, kit)
	local chest = model.chest
	local wood, edge = C(0.3, 0.17, 0.08), C(0.17, 0.09, 0.04)
	local iron = C(0.2, 0.2, 0.23)
	-- гроб охотника за головами, чуть набок
	local frame = CFrame.new(0, 0.28, 0.21) * CFrame.Angles(0, 0, -0.2)
	local function place(node, cf: CFrame)
		node.cf = frame * cf
		return node
	end
	local function plate(size, at, color, opts)
		return place(kit.box(chest, size, Vector3.zero, color, opts), CFrame.new(at))
	end
	for _, row in { { 0.385, 0.07, 0.18 }, { 0.315, 0.072, 0.24 }, { 0.215, 0.13, 0.295 }, { 0.08, 0.142, 0.268 },
		{ -0.06, 0.142, 0.24 }, { -0.2, 0.142, 0.21 }, { -0.32, 0.102, 0.18 } } do
		plate(V(row[3], row[2], 0.084), V(0, row[1], 0), wood)
	end
	-- борта по контуру и доски на крышке
	local outline = { V(0.085, 0.425, 0), V(0.157, 0.22, 0), V(0.086, -0.375, 0) }
	sides(function(s)
		for i = 1, 2 do
			local a, b = outline[i] * V(s, 1, 1), outline[i + 1] * V(s, 1, 1)
			local d = b - a
			local rail = kit.box(chest, V(0.03, d.Magnitude + 0.02, 0.098), Vector3.zero, edge)
			place(rail, CFrame.new((a + b) / 2) * CFrame.Angles(0, 0, math.atan2(-d.X, d.Y)))
		end
		plate(V(0.008, 0.7, 0.004), V(0.052 * s, 0.02, 0.043), edge)
	end)
	plate(V(0.2, 0.03, 0.098), V(0, 0.427, 0), edge)
	plate(V(0.2, 0.03, 0.098), V(0, -0.378, 0), edge)
	for _, spec in { { 0.12, 0.292 }, { -0.19, 0.228 } } do
		plate(V(spec[2], 0.034, 0.102), V(0, spec[1], 0), iron, METAL)
		for _, x in { -0.08, 0, 0.08 } do
			plate(V(0.014, 0.014, 0.008), V(x, spec[1], 0.055), STEEL, METAL)
		end
	end
	plate(V(0.038, 0.19, 0.012), V(0, 0.255, 0.048), GOLD, METAL)
	plate(V(0.12, 0.036, 0.012), V(0, 0.29, 0.049), GOLD, METAL)
	-- динамит с горящим фитилём
	for i = 0, 2 do
		plate(V(0.038, 0.15, 0.038), V(0.04 + i * 0.04, -0.07, 0.066 + (i % 2) * 0.012), C(0.75, 0.08, 0.05))
	end
	plate(V(0.13, 0.022, 0.064), V(0.08, -0.07, 0.07), edge)
	plate(V(0.008, 0.07, 0.008), V(0.08, 0.04, 0.08), BONE)
	local spark = plate(V(0.026, 0.026, 0.026), V(0.08, 0.082, 0.08), C(1.0, 0.75, 0.2), NEON)
	local rest = spark.cf
	kit.anim(function(t)
		local k = 0.6 + abs(sin(t * 17)) * 0.7
		spark.size = V(0.026, 0.026, 0.026) * k
		spark.cf = rest * CFrame.Angles(t * 9, t * 7, 0)
	end)
end

function legs_.cowboy(model, look, kit)
	local hips = model.hips[1]
	kit.box(hips, V(0.44, 0.048, 0.29), V(0, 0.022, 0), LEATHER)
	kit.box(hips, V(0.08, 0.058, 0.014), V(0, 0.022, -0.15), GOLD, { metal = true })
	sides(function(s)
		kit.box(hips, V(0.05, 0.14, 0.11), V(0.235 * s, -0.08, -0.01), LEATHER, { rz = 0.08 * s })
		kit.box(hips, V(0.035, 0.07, 0.04), V(0.24 * s, 0.01, -0.04), DARK, { rx = 0.35 })
	end)
	for i = 1, 2 do
		kit.ring(model.legs[i][1], 0.228, 0.248, 0.24, -0.04, LEATHER)
		kit.ring(model.legs[i][2], 0.2, 0.22, 0.12, 0.12, LEATHER)
	end
end

function shoes_.cowboy(model, look, kit)
	for i = 1, 2 do
		local foot = model.legs[i][3]
		kit.ring(foot, 0.21, 0.135, 0.11, 0.09, C(0.2, 0.1, 0.04))
		kit.box(foot, V(0.02, 0.02, 0.06), V(0, 0, 0.19), STEEL, METAL)
		kit.box(foot, V(0.012, 0.055, 0.055), V(0, 0, 0.225), GOLD, { metal = true, rx = 0.785 })
	end
end

-- Самурай ------------------------------------------------------------------------

local LACQUER, LACQUER_D = C(0.66, 0.04, 0.05), C(0.32, 0.02, 0.03)

function head_.samurai(model, look, kit)
	local head = model.head
	-- купол из ярусов и козырёк
	kit.box(head, V(0.3, 0.07, 0.29), V(0, 0.268, 0.004), LACQUER_D)
	kit.box(head, V(0.27, 0.05, 0.26), V(0, 0.325, 0.006), LACQUER_D)
	kit.box(head, V(0.2, 0.038, 0.19), V(0, 0.366, 0.008), LACQUER_D)
	kit.box(head, V(0.07, 0.03, 0.07), V(0, 0.394, 0.008), GOLD, METAL)
	kit.box(head, V(0.31, 0.02, 0.3), V(0, 0.234, 0.004), GOLD, METAL)
	for _, x in { -0.09, 0, 0.09 } do
		kit.box(head, V(0.012, 0.11, 0.008), V(x, 0.29, 0.152), GOLD, METAL)
		kit.box(head, V(0.012, 0.008, 0.26), V(x * 0.8, if x == 0 then 0.389 else 0.353, 0.008), GOLD, METAL)
	end
	kit.box(head, V(0.31, 0.022, 0.085), V(0, 0.232, -0.17), LACQUER, { rx = -0.26 })
	-- назатыльник из трёх расходящихся пластин закрывает бока и шею
	for i = 0, 2 do
		local y, half, rear = 0.198 - i * 0.056, 0.156 + i * 0.028, 0.138 + i * 0.03
		local front = -0.064 + i * 0.012
		local color = if i == 1 then LACQUER_D else LACQUER
		kit.box(head, V(half * 2 + 0.022, 0.064, 0.022), V(0, y, rear), color, { rx = -0.36 })
		kit.box(head, V(half * 2 + 0.024, 0.01, 0.024), V(0, y - 0.03, rear + 0.011), GOLD, { rx = -0.36 })
		sides(function(s)
			kit.box(head, V(0.022, 0.066, rear - front), V(half * s, y, (rear + front) / 2), color, { rz = 0.38 * s })
			kit.box(head, V(0.024, 0.01, rear - front), V((half + 0.012) * s, y - 0.03, (rear + front) / 2), GOLD, { rz = 0.38 * s })
		end)
	end
	sides(function(s)
		kit.box(head, V(0.085, 0.08, 0.02), V(0.19 * s, 0.206, -0.092), LACQUER, { ry = -0.6 * s, rz = 0.25 * s })
		kit.box(head, V(0.03, 0.03, 0.026), V(0.192 * s, 0.208, -0.096), GOLD, { metal = true, ry = -0.6 * s, rz = 0.785 })
	end)
	-- золотой полумесяц на лбу
	local radius, middle = 0.175, V(0, 0.5, -0.172)
	local function point(a: number): Vector3
		return middle + V(cos(a) * radius, sin(a) * radius, -abs(cos(a)) * 0.012)
	end
	for i = 0, 9 do
		local a, b = math.rad(-192 + i * 20.4), math.rad(-192 + (i + 1) * 20.4)
		local width = 0.014 + 0.05 * sin((i + 0.5) / 10 * pi) ^ 2
		plank(kit, head, point(a), point(b + 0.03), width, 0.016, GOLD, METAL)
	end
	kit.box(head, V(0.062, 0.062, 0.024), V(0, 0.318, -0.166), LACQUER, { rz = 0.785 })
	kit.box(head, V(0.03, 0.03, 0.01), V(0, 0.318, -0.182), GOLD, { metal = true, rz = 0.785 })
end

function face_.samurai(model, look, kit)
	local head, push = model.head, kit.push
	local iron = C(0.1, 0.07, 0.08)
	kit.box(head, V(0.262, 0.1, 0.034), V(0, 0.044, -0.118 - push), LACQUER)
	-- маска уходит на щёки и держится шнуром вокруг головы
	sides(function(s)
		kit.box(head, V(0.022, 0.09, 0.11), V(0.127 * s, 0.05, -0.066), LACQUER)
		kit.box(head, V(0.014, 0.022, 0.15), V(0.125 * s, 0.064, 0.05), BONE)
		kit.box(head, V(0.07, 0.02, 0.014), V(0.072 * s, 0.098, -0.138 - push), LACQUER_D, { rz = 0.3 * s })
		kit.box(head, V(0.022, 0.044, 0.012), V(0.07 * s, 0.07, -0.142 - push), BONE, { rz = -0.3 * s })
		kit.box(head, V(0.09, 0.024, 0.008), V(0.054 * s, 0.177, -0.121 - push), iron, { rz = 0.3 * s })
	end)
	kit.box(head, V(0.048, 0.05, 0.036), V(0, 0.092, -0.132 - push), LACQUER)
	kit.box(head, V(0.12, 0.03, 0.008), V(0, 0.043, -0.137 - push), DARK)
	for _, x in { -0.042, -0.014, 0.014, 0.042 } do
		kit.box(head, V(0.018, 0.02, 0.008), V(x, 0.05, -0.14 - push), BONE)
	end
	kit.box(head, V(0.17, 0.028, 0.03), V(0, -0.012, -0.116 - push), LACQUER_D)
	kit.eyes(C(1.0, 0.75, 0.1), true, 0.044)
end

function top_.samurai(model, look, kit)
	local chest, waist = model.chest, model.waist
	sides(function(s)
		for i = 0, 2 do
			kit.box(chest, V(0.17, 0.05, 0.25 - i * 0.015), V((0.275 + i * 0.03) * s, 0.51 - i * 0.05, 0),
				if i % 2 == 0 then LACQUER else LACQUER_D, { rz = -0.34 * s })
			kit.box(chest, V(0.172, 0.01, 0.252 - i * 0.015), V((0.27 + i * 0.03) * s, 0.487 - i * 0.05, 0), GOLD, { rz = -0.34 * s })
		end
	end)
	kit.box(chest, V(0.34, 0.22, 0.042), V(0, 0.355, -0.128), LACQUER)
	kit.box(chest, V(0.34, 0.23, 0.035), V(0, 0.36, 0.126), LACQUER_D)
	for _, y in { 0.3, 0.355, 0.41 } do
		kit.box(chest, V(0.345, 0.012, 0.006), V(0, y, -0.151), GOLD)
	end
	kit.box(chest, V(0.07, 0.07, 0.01), V(0, 0.438, -0.153), GOLD, { metal = true, rz = 0.785 })
	kit.box(waist, V(0.335, 0.05, 0.225), V(0, 0.11, 0), GOLD)
	for i = 1, 2 do
		kit.ring(model.arms[i][2], 0.148, 0.148, 0.13, -0.035, LACQUER)
		kit.ring(model.arms[i][2], 0.152, 0.152, 0.016, -0.035, GOLD)
	end
end

function back_.samurai(model, look, kit)
	local chest = model.chest
	-- большой меч наискось
	local low, high = V(-0.29, -0.02, 0.168), V(0.24, 0.66, 0.168)
	local along = (high - low).Unit
	bar(kit, chest, low, high, 0.05, 0.03, BLACK)
	bar(kit, chest, low, low - along * 0.04, 0.06, 0.04, GOLD, METAL)
	bar(kit, chest, high, high + along * 0.2, 0.036, 0.034, LACQUER)
	for i = 1, 3 do
		bar(kit, chest, high + along * (i * 0.048), high + along * (i * 0.048 + 0.012), 0.042, 0.04, BONE)
	end
	bar(kit, chest, high - along * 0.012, high + along * 0.012, 0.096, 0.05, GOLD, METAL)
	-- знамя клана: три колонки ткани идут волной и отлетают на бегу
	local pole = kit.box(chest, V(0.022, 0.78, 0.022), V(-0.1, 0.74, 0.205), BLACK)
	local knob = kit.box(chest, V(0.036, 0.036, 0.036), V(-0.1, 1.14, 0.205), GOLD, { metal = true, rz = 0.785 })
	local columns = {}
	for i = 1, 3 do
		local parts = { { node = kit.box(chest, V(0.086, 0.46, 0.012), Vector3.zero, WHITE), at = CFrame.identity } }
		local function part(size, at: Vector3, color: Color3, roll: number?)
			table.insert(parts, { node = kit.box(chest, size, Vector3.zero, color),
				at = CFrame.new(at) * CFrame.Angles(0, 0, roll or 0) })
		end
		part(V(0.088, 0.04, 0.016), V(0, -0.19, 0), LACQUER)
		part(V(0.088, 0.02, 0.022), V(0, 0.232, 0), BLACK)
		if i == 2 then
			part(V(0.12, 0.12, 0.015), V(0, 0.03, 0), LACQUER)
			part(V(0.12, 0.12, 0.018), V(0, 0.03, 0), LACQUER, pi / 4)
		end
		columns[i] = parts
	end
	local function wave(t, m)
		local open = m.spread
		local top = 0.86 + 0.28 * open
		pole.size = V(0.022, top - 0.35, 0.022)
		pole.cf = CFrame.new(-0.1, (top + 0.35) / 2, 0.205)
		knob.cf = CFrame.new(-0.1, top, 0.205) * CFrame.Angles(0, 0, pi / 4)
		local edge = V(-0.11, top - 0.25, 0.205)
		for i, parts in columns do
			local a = m.lift * 0.9 + sin(t * (3 + m.speed * 0.25) - i * 1.1) * (0.1 + m.speed * 0.014) * i + m.sway * 0.4
			-- полотнище уходит влево: правее прицел
			local dir = V(-cos(a), 0, sin(a))
			local cf = CFrame.fromMatrix(edge + dir * 0.042, -dir, Vector3.yAxis)
			for _, part in parts do
				part.node.cf = cf * part.at
			end
			edge += dir * 0.082
		end
	end
	wave(0.6, REST)
	kit.anim(wave)
	-- катана на боку
	bar(kit, model.waist, V(-0.22, 0.14, -0.1), V(-0.24, -0.08, 0.34), 0.032, 0.042, BLACK)
	bar(kit, model.waist, V(-0.22, 0.14, -0.1), V(-0.21, 0.21, -0.23), 0.028, 0.03, LACQUER)
	kit.box(model.waist, V(0.065, 0.065, 0.018), V(-0.22, 0.14, -0.1), GOLD, { metal = true, rx = -0.45 })
end

function legs_.samurai(model, look, kit)
	local hips = model.hips[1]
	sides(function(s)
		for _, z in { -0.15, 0.15 } do
			kit.box(hips, V(0.16, 0.17, 0.028), V(0.1 * s, -0.08, z), LACQUER, { rx = if z < 0 then 0.12 else -0.12 })
			kit.box(hips, V(0.162, 0.014, 0.034), V(0.1 * s, -0.15, z * 1.07), GOLD)
		end
		kit.box(hips, V(0.028, 0.16, 0.2), V(0.232 * s, -0.075, 0), LACQUER_D, { rz = 0.18 * s })
	end)
	for i = 1, 2 do
		kit.ring(model.legs[i][2], 0.215, 0.235, 0.2, -0.04, LACQUER)
		for _, z in { -0.1, -0.02 } do
			kit.ring(model.legs[i][2], 0.219, 0.239, 0.012, z, GOLD)
		end
	end
end

function shoes_.samurai(model, look, kit)
	for i = 1, 2 do
		kit.ring(model.legs[i][3], 0.206, 0.124, 0.03, -0.05, LACQUER)
		kit.ring(model.legs[i][4], 0.226, 0.03, 0.34, 0, C(0.55, 0.4, 0.2))
	end
end

-- Демон ----------------------------------------------------------------------------

local HIDE, HIDE_D, LAVA, HORN = C(0.66, 0.08, 0.07), C(0.33, 0.03, 0.05), C(1.0, 0.45, 0.02), C(0.09, 0.06, 0.07)

function head_.demon(model, look, kit)
	local head = model.head
	haircut(model, kit, look.hair)
	-- зализанные назад пряди шипами
	for i, x in { -0.085, -0.03, 0.03, 0.085 } do
		local long = 0.1 + (i % 2) * 0.05
		bar(kit, head, V(x, 0.27, 0.06), V(x * 1.25, 0.23 - (i % 2) * 0.05, 0.12 + long), 0.05, 0.04, look.hair)
	end
	kit.box(head, V(0.25, 0.04, 0.09), V(0, 0.262, -0.082), look.hair, { rx = -0.2 })
	kit.box(head, V(0.05, 0.05, 0.02), V(0, 0.235, -0.124), look.hair, { rz = 0.785 })
	sides(function(s)
		local points = { V(0.085 * s, 0.24, -0.04), V(0.17 * s, 0.33, -0.05), V(0.215 * s, 0.43, -0.02), V(0.19 * s, 0.53, 0.02) }
		for i = 1, 3 do
			local w = 0.084 - i * 0.018
			bar(kit, head, points[i], points[i + 1], w, w, if i == 3 then C(.66,.035,.017) else HORN)
		end
		kit.box(head, V(0.07, 0.02, 0.07), V(0.105 * s, 0.262, -0.043), LAVA, { neon = true, rz = -0.7 * s })
		kit.box(head, V(0.075, 0.04, 0.026), V(0.152 * s, 0.14, 0.01), HIDE, { rz = 0.55 * s })
	end)
end

function face_.demon(model, look, kit)
	local head, push = model.head, kit.push
	kit.eyes(C(1.0, 0.85, 0.1), true, 0.05)
	sides(function(s)
		kit.box(head, V(0.085, 0.022, 0.012), V(0.055 * s, 0.176, -0.123 - push), HIDE_D, { rz = 0.34 * s })
		kit.box(head, V(0.016, 0.036, 0.008), V(0.036 * s, 0.045, -0.124 - push), WHITE)
	end)
	kit.box(head, V(0.11, 0.022, 0.008), V(0, 0.062, -0.12 - push), DARK)
	kit.box(head, V(0.05, 0.05, 0.022), V(0, 0.002, -0.115 - push), HORN)
end

function top_.demon(model, look, kit)
	local chest, waist = model.chest, model.waist
	sides(function(s)
		kit.box(chest, V(0.165, 0.11, 0.022), V(0.09 * s, 0.425, -0.116), HIDE, { rz = 0.08 * s })
		bar(kit, chest, V(0.24 * s, 0.49, 0), V(0.34 * s, 0.6, 0), 0.055, 0.055, HORN)
		bar(kit, chest, V(0.28 * s, 0.47, 0.05), V(0.37 * s, 0.53, 0.07), 0.035, 0.035, HORN)
	end)
	-- трещины с лавой
	local cracks = {}
	for _, spec in { { 0, 0.37, 0.022, 0.15, 0 }, { 0.045, 0.34, 0.014, 0.08, -0.9 }, { -0.05, 0.3, 0.014, 0.09, 0.95 },
		{ 0.085, 0.3, 0.012, 0.07, 0.3 }, { -0.1, 0.36, 0.012, 0.06, -0.4 } } do
		table.insert(cracks, kit.box(chest, V(spec[3], spec[4], 0.01), V(spec[1], spec[2], -0.13), LAVA, { neon = true, rz = spec[5] }))
	end
	table.insert(cracks, kit.box(chest, V(0.06, 0.06, 0.014), V(0, 0.45, -0.132), LAVA, { neon = true, rz = 0.785 }))
	sides(function(s)
		for _, y in { 0.13, 0.19 } do
			kit.box(waist, V(0.085, 0.04, 0.014), V(0.05 * s, y, -0.104), HIDE)
		end
	end)
	kit.anim(function(t)
		local color = LAVA:Lerp(C(1.0, 0.82, 0.2), 0.5 + sin(t * 3) * 0.5)
		for _, node in cracks do
			node.color = color
		end
	end)
	for i = 1, 2 do
		kit.ring(model.arms[i][2], 0.142, 0.142, 0.06, -0.06, HIDE_D)
	end
end

function back_.demon(model, look, kit)
	bat_wings(model, kit, C(0.44, 0.035, 0.06), C(0.2, 0.015, 0.04), HORN, C(0.92, 0.84, 0.7))
	local attach = tail(model, kit, { thick = 0.07, color = HIDE,
		points = { V(0, 0.1, 0.11), V(0, -0.02, 0.2), V(0, -0.12, 0.27), V(0.02, -0.18, 0.34), V(0.05, -0.17, 0.41),
			V(0.08, -0.09, 0.44) } })
	attach(kit.box(model.waist, V(0.024, 0.09, 0.09), Vector3.zero, HORN), CFrame.new(0, 0, 0.035) * CFrame.Angles(pi / 4, 0, 0))
end

function legs_.demon(model, look, kit)
	local hips = model.hips[1]
	kit.box(hips, V(0.43, 0.05, 0.28), V(0, 0.022, 0), HORN)
	kit.box(hips, V(0.12, 0.2, 0.022), V(0, -0.11, -0.143), HIDE_D, { rx = 0.1 })
	kit.box(hips, V(0.16, 0.26, 0.022), V(0, -0.13, 0.145), HIDE_D, { rx = -0.12 })
	mini_skull(kit, hips, CFrame.new(0, 0.02, -0.155), 0.85, LAVA)
	for i = 1, 2 do
		kit.ring(model.legs[i][1], 0.228, 0.248, 0.16, 0.02, HIDE_D)
		kit.ring(model.legs[i][2], 0.195, 0.212, 0.03, 0.02, LAVA, NEON)
	end
end

function shoes_.demon(model, look, kit)
	for i = 1, 2 do
		local foot = model.legs[i][3]
		kit.ring(foot, 0.225, 0.14, 0.13, -0.09, HORN)
		kit.box(foot, V(0.014, 0.09, 0.02), V(0, -0.02, -0.165), LAVA, NEON)
		kit.ring(foot, 0.23, 0.15, 0.08, 0.1, HIDE_D)
	end
end

-- Йети -------------------------------------------------------------------------------

local FUR, ICE, FROST_SKIN = C(0.93, 0.95, 1.0), C(0.45, 0.82, 1.0), C(0.42, 0.6, 0.82)

function head_.yeti(model, look, kit)
	local head = model.head
	kit.box(head, V(0.34, 0.11, 0.32), V(0, 0.285, 0.008), FUR)
	kit.box(head, V(0.34, 0.3, 0.08), V(0, 0.1, 0.128), FUR)
	sides(function(s)
		kit.box(head, V(0.055, 0.3, 0.24), V(0.152 * s, 0.1, 0.0), FUR)
		bar(kit, head, V(0.14 * s, 0.31, 0), V(0.23 * s, 0.36, 0), 0.062, 0.062, C(0.45, 0.45, 0.5))
		bar(kit, head, V(0.23 * s, 0.36, 0), V(0.245 * s, 0.46, -0.02), 0.042, 0.042, C(0.62, 0.62, 0.68))
	end)
	kit.box(head, V(0.34, 0.06, 0.09), V(0, -0.02, -0.105), FUR)
	local points = {}
	for _, p in ARCH do
		table.insert(points, V(p[1] * 1.12, 0.12 + (p[2] - 0.12) * 1.08, -0.145))
	end
	table.insert(points, V(-0.07, 0.345, 0.03))
	table.insert(points, V(0.06, 0.34, 0.08))
	tufts(kit, head, points, 0.052, FUR)
end

function face_.yeti(model, look, kit)
	local head, push = model.head, kit.push
	sides(function(s)
		kit.box(head, V(0.09, 0.028, 0.02), V(0.055 * s, 0.181, -0.125 - push), FUR, { rz = 0.18 * s })
		kit.box(head, V(0.018, 0.034, 0.012), V(0.04 * s, 0.038, -0.126 - push), WHITE)
	end)
	kit.eyes(DARK, false, 0.036)
	kit.box(head, V(0.085, 0.05, 0.026), V(0, 0.1, -0.127 - push), C(0.18, 0.28, 0.48))
	kit.box(head, V(0.12, 0.026, 0.01), V(0, 0.056, -0.121 - push), DARK)
end

function top_.yeti(model, look, kit)
	local chest, waist = model.chest, model.waist
	kit.box(chest, V(0.42, 0.14, 0.27), V(0, 0.46, 0), FUR)
	kit.box(chest, V(0.2, 0.17, 0.02), V(0, 0.33, -0.118), FROST_SKIN)
	kit.box(chest, V(0.19, 0.008, 0.008), V(0, 0.33, -0.129), C(0.3, 0.45, 0.68))
	kit.box(chest, V(0.008, 0.16, 0.008), V(0, 0.33, -0.129), C(0.3, 0.45, 0.68))
	local points = {}
	for i = 0, 4 do
		local x = -0.16 + i * 0.08
		table.insert(points, V(x, 0.405 + (i % 2) * 0.025, -0.135))
	end
	sides(function(s)
		for _, z in { -0.07, 0.07 } do
			table.insert(points, V(0.25 * s, 0.515, z))
		end
	end)
	tufts(kit, chest, points, 0.055, FUR)
	local low = {}
	for i = 0, 3 do
		table.insert(low, V(-0.12 + i * 0.08, 0.09, -0.11))
	end
	tufts(kit, waist, low, 0.05, FUR)
	for i = 1, 2 do
		kit.ring(model.arms[i][1], 0.19, 0.19, 0.16, -0.02, FUR)
		kit.ring(model.arms[i][2], 0.185, 0.185, 0.12, -0.05, FUR)
		kit.ring(model.arms[i][2], 0.2, 0.2, 0.04, -0.085, FUR:Lerp(ICE, 0.25))
	end
end

function back_.yeti(model, look, kit)
	local chest = model.chest
	local shards = {
		{ V(0, 0.42, 0.13), V(0, 0.82, 0.34), 0.11 }, { V(-0.08, 0.38, 0.13), V(-0.32, 0.72, 0.3), 0.086 },
		{ V(0.08, 0.38, 0.13), V(0.34, 0.68, 0.29), 0.086 }, { V(-0.05, 0.3, 0.13), V(-0.26, 0.38, 0.36), 0.064 },
		{ V(0.05, 0.3, 0.13), V(0.24, 0.34, 0.39), 0.064 },
	}
	local list = {}
	for _, shard in shards do
		local a, b, w = shard[1], shard[2], shard[3]
		table.insert(list, bar(kit, chest, a, b, w, w, ICE, { neon = true, alpha = 0.3 }))
		bar(kit, chest, a, a:Lerp(b, 0.65), w * 1.25, w * 1.25, C(0.8, 0.93, 1.0), { alpha = 0.45 })
	end
	kit.anim(function(t)
		for i, node in list do
			node.color = ICE:Lerp(C(0.85, 0.97, 1.0), 0.5 + sin(t * 2.5 + i * 1.4) * 0.5)
		end
	end)
end

function legs_.yeti(model, look, kit)
	for i = 1, 2 do
		kit.ring(model.legs[i][1], 0.252, 0.272, 0.22, 0.0, FUR)
		kit.ring(model.legs[i][2], 0.23, 0.25, 0.16, 0.08, FUR)
	end
end

function shoes_.yeti(model, look, kit)
	for i = 1, 2 do
		local foot = model.legs[i][3]
		kit.box(foot, V(0.27, 0.14, 0.34), V(0, 0.008, -0.02), FUR)
		for _, x in { -0.085, 0, 0.085 } do
			kit.box(foot, V(0.04, 0.038, 0.06), V(x, -0.038, -0.215), C(0.28, 0.4, 0.62))
		end
		kit.ring(foot, 0.235, 0.17, 0.09, 0.09, FROST_SKIN)
	end
end

-- Киборг -----------------------------------------------------------------------------

local PLATE, PLATE_D, CORE = C(0.64, 0.68, 0.74), C(0.2, 0.22, 0.27), C(0.15, 0.95, 1.0)

function head_.cyborg(model, look, kit)
	local head = model.head
	kit.box(head, V(0.27, 0.085, 0.265), V(0, 0.262, 0.004), PLATE)
	kit.box(head, V(0.05, 0.03, 0.27), V(0, 0.312, 0.004), PLATE_D)
	kit.box(head, V(0.27, 0.22, 0.05), V(0, 0.11, 0.115), PLATE)
	-- пластина на правой половине лица с красным окуляром
	kit.box(head, V(0.12, 0.19, 0.022), V(0.072, 0.14, -0.127), PLATE)
	kit.box(head, V(0.04, 0.2, 0.22), V(0.124, 0.135, -0.016), PLATE)
	kit.box(head, V(0.012, 0.012, 0.18), V(0.146, 0.135, -0.016), PLATE_D)
	kit.box(head, V(0.014, 0.084, 0.084), V(0.149, 0.135, 0.022), PLATE_D, { rx = 0.785 })
	kit.box(head, V(0.014, 0.084, 0.084), V(0.151, 0.135, 0.022), PLATE_D)
	kit.box(head, V(0.012, 0.03, 0.03), V(0.158, 0.135, 0.022), CORE, NEON)
	kit.box(head, V(0.062, 0.062, 0.02), V(0.06, 0.148, -0.14), PLATE_D)
	local eye = kit.box(head, V(0.032, 0.032, 0.012), V(0.06, 0.148, -0.153), C(1.0, 0.1, 0.07), NEON)
	kit.box(head, V(0.12, 0.014, 0.012), V(0.072, 0.085, -0.14), PLATE_D)
	kit.box(head, V(0.05, 0.09, 0.09), V(-0.142, 0.13, 0.02), PLATE_D)
	kit.box(head, V(0.016, 0.17, 0.016), V(-0.155, 0.26, 0.04), PLATE_D)
	local bulb = kit.box(head, V(0.036, 0.036, 0.036), V(-0.155, 0.36, 0.04), CORE, NEON)
	kit.anim(function(t)
		bulb.color = if sin(t * 5) > 0.3 then CORE else C(0.05, 0.3, 0.35)
		eye.size = V(0.032, 0.022 + abs(sin(t * 2)) * 0.012, 0.012)
	end)
end

function face_.cyborg(model, look, kit)
	local head, push = model.head, kit.push
	kit.box(head, V(0.042, 0.022, 0.008), V(-0.052, 0.146, -0.121 - push), CORE, NEON)
	kit.box(head, V(0.08, 0.016, 0.008), V(-0.052, 0.178, -0.121 - push), BLACK, { rz = -0.2 })
end

function top_.cyborg(model, look, kit)
	local chest, waist = model.chest, model.waist
	sides(function(s)
		kit.box(chest, V(0.15, 0.13, 0.035), V(0.095 * s, 0.43, -0.122), PLATE, { rz = 0.06 * s })
		kit.box(chest, V(0.17, 0.09, 0.24), V(0.245 * s, 0.498, 0), PLATE, { rz = -0.12 * s })
		kit.box(chest, V(0.1, 0.014, 0.008), V(0.26 * s, 0.497, -0.124), CORE, { neon = true, rz = -0.12 * s })
		kit.box(chest, V(0.012, 0.15, 0.008), V(0.13 * s, 0.31, -0.115), CORE, { neon = true, rz = -0.55 * s })
	end)
	-- светящееся ядро
	kit.box(chest, V(0.105, 0.105, 0.028), V(0, 0.37, -0.128), PLATE_D, { rz = 0.785 })
	local core = kit.box(chest, V(0.058, 0.058, 0.014), V(0, 0.37, -0.148), CORE, { neon = true, rz = 0.785 })
	kit.anim(function(t)
		local k = 0.9 + sin(t * 4) * 0.14
		core.size = V(0.058 * k, 0.058 * k, 0.014)
	end)
	for i = 0, 2 do
		kit.box(waist, V(0.19 - i * 0.015, 0.042, 0.022), V(0, 0.22 - i * 0.052, -0.103), if i % 2 == 0 then PLATE else PLATE_D)
	end
	kit.box(chest, V(0.09, 0.28, 0.03), V(0, 0.37, 0.12), PLATE_D)
	for i = 1, 2 do
		kit.ring(model.arms[i][2], 0.155, 0.155, 0.14, -0.035, PLATE)
		kit.ring(model.arms[i][2], 0.16, 0.16, 0.014, -0.035, CORE, NEON)
		kit.ring(model.arms[i][1], 0.17, 0.17, 0.08, 0.0, PLATE_D)
	end
end

function back_.cyborg(model, look, kit)
	local chest = model.chest
	kit.box(chest, V(0.22, 0.22, 0.08), V(0, 0.38, 0.17), PLATE_D)
	sides(function(s)
		kit.box(chest, V(0.115, 0.32, 0.11), V(0.155 * s, 0.42, 0.2), PLATE, { rz = -0.22 * s })
		kit.box(chest, V(0.12, 0.022, 0.116), V(0.17 * s, 0.49, 0.2), CORE, { neon = true, rz = -0.22 * s })
		kit.box(chest, V(0.085, 0.05, 0.085), V(0.118 * s, 0.245, 0.2), PLATE_D, { rz = -0.22 * s })
		bar(kit, chest, V(0.2 * s, 0.55, 0.2), V(0.46 * s, 0.8, 0.22), 0.02, 0.085, PLATE)
		bar(kit, chest, V(0.21 * s, 0.51, 0.21), V(0.46 * s, 0.76, 0.23), 0.014, 0.022, CORE, NEON)
		flame(kit, chest, V(0.11 * s, 0.215, 0.2), 0.07, 0.2, C(0.1, 0.6, 1.0), C(0.85, 1.0, 1.0))
	end)
end

function legs_.cyborg(model, look, kit)
	for i = 1, 2 do
		kit.ring(model.legs[i][1], 0.232, 0.25, 0.14, -0.02, PLATE)
		kit.ring(model.legs[i][2], 0.212, 0.232, 0.2, -0.05, PLATE)
		kit.ring(model.legs[i][2], 0.215, 0.235, 0.014, 0.06, CORE, NEON)
		kit.ring(model.legs[i][2], 0.206, 0.226, 0.07, 0.13, PLATE_D)
	end
end

function shoes_.cyborg(model, look, kit)
	for i = 1, 2 do
		local foot = model.legs[i][3]
		kit.ring(foot, 0.232, 0.145, 0.15, -0.085, PLATE)
		kit.ring(foot, 0.225, 0.15, 0.12, 0.09, PLATE_D)
		kit.ring(model.legs[i][4], 0.215, 0.022, 0.33, 0, CORE, NEON)
	end
end

-- Акула --------------------------------------------------------------------------------

local SHARK, SHARK_D, SHARK_W = C(0.3, 0.5, 0.7), C(0.2, 0.34, 0.5), C(0.93, 0.95, 0.98)

function head_.shark(model, look, kit)
	local head = model.head
	kit.box(head, V(0.33, 0.13, 0.34), V(0, 0.305, -0.015), SHARK)
	kit.box(head, V(0.27, 0.075, 0.1), V(0, 0.285, -0.22), SHARK)
	kit.box(head, V(0.19, 0.05, 0.07), V(0, 0.273, -0.29), SHARK)
	kit.box(head, V(0.33, 0.28, 0.09), V(0, 0.11, 0.125), SHARK)
	sides(function(s)
		kit.box(head, V(0.05, 0.28, 0.24), V(0.147 * s, 0.11, 0.0), SHARK)
		kit.box(head, V(0.052, 0.09, 0.242), V(0.149 * s, 0.015, 0.0), SHARK_W)
		kit.box(head, V(0.012, 0.055, 0.055), V(0.17 * s, 0.305, -0.1), SHARK_W)
		kit.box(head, V(0.014, 0.03, 0.03), V(0.175 * s, 0.302, -0.108), DARK)
		for i = 0, 3 do
			kit.box(head, V(0.022, 0.034, 0.034), V(0.116 * s, 0.195 - i * 0.052, -0.13), SHARK_W, { rz = 0.6 * s })
		end
	end)
	kit.box(head, V(0.33, 0.045, 0.1), V(0, -0.02, -0.095), SHARK_W)
	for i = -3, 3 do
		kit.box(head, V(0.028, 0.028, 0.016), V(i * 0.036, 0.232, -0.19), SHARK_W, { rz = 0.785 })
		kit.box(head, V(0.022, 0.022, 0.012), V(i * 0.034, 0.005, -0.143), SHARK_W, { rz = 0.785 })
	end
	-- плавник на макушке
	for i = 0, 3 do
		kit.box(head, V(0.034, 0.042, 0.16 - i * 0.038), V(0, 0.39 + i * 0.038, 0.02 + i * 0.022), SHARK_D)
	end
end

function face_.shark(model, look, kit)
	kit.eyes(DARK, false, 0.036)
end

function top_.shark(model, look, kit)
	local chest, waist = model.chest, model.waist
	kit.box(chest, V(0.24, 0.26, 0.018), V(0, 0.365, -0.117), SHARK_W)
	kit.box(waist, V(0.22, 0.19, 0.018), V(0, 0.175, -0.106), SHARK_W)
	sides(function(s)
		for i = 0, 2 do
			kit.box(chest, V(0.008, 0.07, 0.008), V((0.14 + i * 0.016) * s, 0.4 - i * 0.012, -0.114), SHARK_D, { rz = -0.25 * s })
		end
	end)
	for i = 1, 2 do
		local side = if i == 1 then -1 else 1
		kit.box(model.arms[i][2], V(0.18, 0.024, 0.11), V(0.11 * side, 0, 0.02), SHARK_D, { rz = -0.3 * side, ry = 0.35 * side })
		kit.ring(model.arms[i][2], 0.14, 0.14, 0.035, -0.075, SHARK_W)
	end
end

function back_.shark(model, look, kit)
	local chest = model.chest
	for i = 0, 5 do
		kit.box(chest, V(0.045, 0.052, 0.26 - i * 0.036), V(0, 0.3 + i * 0.05, 0.22 + i * 0.03), SHARK_D)
	end
	local attach = tail(model, kit, { thick = 0.165, color = SHARK, under = SHARK_W,
		points = { V(0, 0.1, 0.1), V(0, 0.01, 0.18), V(0, -0.05, 0.27), V(0, -0.06, 0.35), V(0, -0.03, 0.42) } })
	-- хвостовой плавник: верхняя лопасть длиннее
	attach(kit.box(model.waist, V(0.028, 0.15, 0.1), Vector3.zero, SHARK_D), CFrame.new(0, 0.062, 0.05) * CFrame.Angles(0.85, 0, 0))
	attach(kit.box(model.waist, V(0.026, 0.11, 0.055), Vector3.zero, SHARK_D), CFrame.new(0, 0.124, 0.12) * CFrame.Angles(1.0, 0, 0))
	attach(kit.box(model.waist, V(0.028, 0.1, 0.075), Vector3.zero, SHARK_D), CFrame.new(0, -0.045, 0.035) * CFrame.Angles(-0.95, 0, 0))
end

function legs_.shark(model, look, kit)
	for i = 1, 2 do
		kit.ring(model.legs[i][1], 0.238, 0.258, 0.2, 0.02, SHARK)
		kit.ring(model.legs[i][2], 0.2, 0.218, 0.05, -0.1, SHARK_W)
	end
end

function shoes_.shark(model, look, kit)
	for i = 1, 2 do
		local foot = model.legs[i][3]
		kit.box(foot, V(0.22, 0.11, 0.24), V(0, 0, 0.02), SHARK)
		for n = 0, 2 do
			kit.box(foot, V(0.23 + n * 0.05, 0.034, 0.075), V(0, -0.045, -0.13 - n * 0.072), SHARK_D)
		end
	end
end

-- Серафим ---------------------------------------------------------------------------------

local IVORY, IVORY_D, HOLY = C(0.95, 0.94, 0.9), C(0.82, 0.8, 0.74), C(1.0, 0.86, 0.35)

function head_.seraph(model, look, kit)
	local head = model.head
	-- длинные золотые волосы до плеч
	local hair = look.hair
	kit.box(head, V(0.262, 0.05, 0.25), V(0, 0.256, 0.006), hair)
	kit.box(head, V(0.27, 0.24, 0.04), V(0, 0.14, 0.128), hair)
	kit.box(head, V(0.22, 0.06, 0.034), V(0, -0.006, 0.134), hair:Lerp(DARK, 0.12))
	sides(function(s)
		kit.box(head, V(0.024, 0.23, 0.11), V(0.13 * s, 0.135, 0.07), hair)
		kit.box(head, V(0.022, 0.19, 0.05), V(0.131 * s, 0.155, -0.012), hair:Lerp(DARK, 0.1))
		kit.box(head, V(0.02, 0.24, 0.036), V(0.128 * s, 0.11, -0.088), hair, { rz = 0.08 * s })
		kit.box(head, V(0.022, 0.07, 0.05), V(0.134 * s, 0.0, 0.095), hair, { rz = -0.25 * s })
		kit.box(head, V(0.11, 0.03, 0.016), V(0.064 * s, 0.238, -0.12), hair, { rz = -0.22 * s })
	end)
	-- золотой венец из листьев
	kit.box(head, V(0.3, 0.02, 0.29), V(0, 0.272, 0.005), GOLD, { metal = true })
	for i = 0, 6 do
		local x = -0.135 + i * 0.045
		local h = 0.06 + (3 - abs(i - 3)) * 0.022
		kit.box(head, V(0.022, h, 0.012), V(x, 0.28 + h / 2, -0.145), GOLD, { metal = true, rz = -x * 1.6 })
	end
	sides(function(s)
		for i = 0, 2 do
			kit.box(head, V(0.014, 0.085 - i * 0.012, 0.035), V(0.158 * s, 0.3 + i * 0.004, -0.08 + i * 0.075), HOLY, { neon = true, rx = -0.7 })
		end
	end)
	kit.box(head, V(0.038, 0.038, 0.014), V(0, 0.277, -0.153), C(0.3, 0.75, 1.0), { neon = true, rz = 0.785 })
end

function face_.seraph(model, look, kit)
	kit.eyes(C(0.45, 0.9, 1.0), true, 0.046)
end

function top_.seraph(model, look, kit)
	local chest, waist = model.chest, model.waist
	sides(function(s)
		for i = 0, 1 do
			kit.box(chest, V(0.16 - i * 0.02, 0.038, 0.24 - i * 0.02), V((0.245 + i * 0.035) * s, 0.515 - i * 0.042, 0),
				if i == 0 then GOLD else IVORY, { metal = i == 0, rz = -0.3 * s })
		end
		kit.box(chest, V(0.016, 0.3, 0.008), V(0.078 * s, 0.4, -0.114), GOLD, { metal = true, rz = -0.28 * s })
	end)
	kit.box(chest, V(0.26, 0.038, 0.23), V(0, 0.508, 0), GOLD, { metal = true })
	-- солнце на груди
	for i = 0, 3 do
		kit.box(chest, V(0.014, 0.15, 0.006), V(0, 0.38, -0.116 - i * 0.001), HOLY, { neon = true, rz = i * pi / 4 })
	end
	kit.box(chest, V(0.058, 0.058, 0.018), V(0, 0.38, -0.124), GOLD, { metal = true, rz = 0.785 })
	kit.box(chest, V(0.03, 0.03, 0.01), V(0, 0.38, -0.137), C(0.3, 0.75, 1.0), { neon = true, rz = 0.785 })
	kit.box(waist, V(0.335, 0.055, 0.225), V(0, 0.105, 0), GOLD, { metal = true })
	for i = 1, 2 do
		kit.ring(model.arms[i][2], 0.16, 0.16, 0.09, -0.04, IVORY)
		kit.ring(model.arms[i][2], 0.165, 0.165, 0.022, -0.075, GOLD, METAL)
	end
end

function back_.seraph(model, look, kit)
	angel_wings(model, kit, C(1, 1, 0.98), C(0.97, 0.93, 0.82), GOLD)
end

function legs_.seraph(model, look, kit)
	skirt(model, kit, IVORY, GOLD, 0.44)
	local hips = model.hips[1]
	kit.box(hips, V(0.13, 0.4, 0.022), V(0, -0.19, -0.163), IVORY_D, { rx = 0.1 })
	kit.box(hips, V(0.014, 0.4, 0.012), V(0, -0.19, -0.176), GOLD, { rx = 0.1 })
	kit.box(hips, V(0.05, 0.05, 0.012), V(0, -0.06, -0.18), HOLY, { neon = true, rz = 0.785 })
end

function shoes_.seraph(model, look, kit)
	for i = 1, 2 do
		local foot = model.legs[i][3]
		kit.ring(foot, 0.21, 0.13, 0.04, 0.02, IVORY)
		sides(function(s)
			kit.box(foot, V(0.012, 0.09, 0.14), V(0.108 * s, 0.05, 0.09), HOLY, { neon = true, rx = -0.6 })
		end)
	end
end

-- Астронавт --------------------------------------------------------------------------------

local SUIT, SUIT_D, ORANGE = C(0.9, 0.91, 0.94), C(0.55, 0.58, 0.64), C(0.97, 0.45, 0.06)

function head_.astronaut(model, look, kit)
	local head = model.head
	kit.box(head, V(0.38, 0.34, 0.35), V(0, 0.155, 0.01), SUIT)
	kit.box(head, V(0.3, 0.05, 0.28), V(0, 0.34, 0.012), SUIT)
	kit.box(head, V(0.31, 0.23, 0.022), V(0, 0.155, -0.172), SUIT_D)
	kit.box(head, V(0.28, 0.2, 0.022), V(0, 0.155, -0.181), C(1.0, 0.68, 0.14), METAL)
	kit.box(head, V(0.09, 0.028, 0.008), V(-0.065, 0.213, -0.194), C(1, 0.96, 0.8), NEON)
	kit.box(head, V(0.035, 0.022, 0.008), V(-0.09, 0.175, -0.194), C(1, 0.96, 0.8), NEON)
	sides(function(s)
		kit.box(head, V(0.045, 0.11, 0.11), V(0.205 * s, 0.13, 0.02), ORANGE)
		kit.box(head, V(0.012, 0.05, 0.05), V(0.232 * s, 0.13, 0.02), SUIT_D, METAL)
	end)
	kit.box(head, V(0.34, 0.05, 0.31), V(0, -0.025, 0.008), SUIT_D, METAL)
	kit.box(head, V(0.012, 0.12, 0.012), V(0.135, 0.39, 0.04), SUIT_D)
	local lamp = kit.box(head, V(0.036, 0.036, 0.036), V(0.135, 0.46, 0.04), C(1, 0.15, 0.1), NEON)
	kit.anim(function(t)
		lamp.color = if sin(t * 4) > 0 then C(1, 0.15, 0.1) else C(0.35, 0.05, 0.04)
	end)
end

function face_.astronaut(model, look, kit)
	kit.eyes(C(0.12, 0.3, 0.5), false, 0.038)
end

function top_.astronaut(model, look, kit)
	local chest, waist = model.chest, model.waist
	kit.box(chest, V(0.42, 0.13, 0.28), V(0, 0.45, 0), SUIT)
	kit.box(chest, V(0.19, 0.11, 0.035), V(0, 0.33, -0.127), SUIT_D)
	for i, color in { C(1, 0.2, 0.15), C(0.2, 0.9, 0.35), C(0.2, 0.65, 1) } do
		kit.box(chest, V(0.03, 0.03, 0.012), V((i - 2) * 0.05, 0.35, -0.147), color, NEON)
	end
	kit.box(chest, V(0.14, 0.018, 0.01), V(0, 0.3, -0.147), DARK)
	sides(function(s)
		kit.box(chest, V(0.19, 0.035, 0.26), V(0.25 * s, 0.525, 0), ORANGE, { rz = -0.12 * s })
		-- шланги к ранцу
		bar(kit, chest, V(0.09 * s, 0.31, -0.135), V(0.2 * s, 0.24, 0), 0.032, 0.032, ORANGE)
		bar(kit, chest, V(0.2 * s, 0.24, 0), V(0.11 * s, 0.28, 0.16), 0.032, 0.032, ORANGE)
	end)
	kit.box(chest, V(0.085, 0.05, 0.008), V(0.12, 0.45, -0.145), C(0.15, 0.3, 0.75))
	kit.box(waist, V(0.35, 0.05, 0.24), V(0, 0.11, 0), SUIT_D, METAL)
	for i = 1, 2 do
		kit.ring(model.arms[i][1], 0.182, 0.182, 0.06, -0.06, SUIT)
		kit.ring(model.arms[i][2], 0.162, 0.162, 0.07, 0.03, SUIT)
		kit.ring(model.arms[i][2], 0.172, 0.172, 0.045, -0.072, ORANGE)
	end
end

function back_.astronaut(model, look, kit)
	local chest = model.chest
	kit.box(chest, V(0.33, 0.37, 0.14), V(0, 0.37, 0.2), SUIT)
	kit.box(chest, V(0.2, 0.06, 0.02), V(0, 0.48, 0.275), ORANGE)
	kit.box(chest, V(0.12, 0.1, 0.02), V(0, 0.36, 0.275), SUIT_D)
	sides(function(s)
		kit.box(chest, V(0.095, 0.34, 0.11), V(0.21 * s, 0.34, 0.2), SUIT_D, METAL)
		kit.box(chest, V(0.1, 0.035, 0.115), V(0.21 * s, 0.45, 0.2), ORANGE)
		kit.box(chest, V(0.075, 0.05, 0.08), V(0.21 * s, 0.145, 0.2), DARK)
		flame(kit, chest, V(0.21 * s, 0.12, 0.2), 0.065, 0.2, C(1.0, 0.45, 0.05), C(1.0, 0.95, 0.5))
	end)
end

function legs_.astronaut(model, look, kit)
	for i = 1, 2 do
		kit.ring(model.legs[i][1], 0.245, 0.265, 0.09, 0.05, SUIT)
		kit.ring(model.legs[i][1], 0.235, 0.255, 0.035, -0.07, ORANGE)
		kit.ring(model.legs[i][2], 0.228, 0.248, 0.1, 0.07, SUIT)
		kit.ring(model.legs[i][2], 0.216, 0.236, 0.08, -0.07, SUIT)
	end
end

function shoes_.astronaut(model, look, kit)
	for i = 1, 2 do
		local foot = model.legs[i][3]
		kit.ring(foot, 0.255, 0.16, 0.34, -0.012, SUIT)
		kit.ring(foot, 0.262, 0.04, 0.344, -0.012, SUIT_D)
		kit.ring(foot, 0.265, 0.17, 0.05, 0.08, ORANGE)
	end
end

-- Король черепов ---------------------------------------------------------------------------

local ROBE, ROBE_D, BLOOD = C(0.2, 0.09, 0.26), C(0.1, 0.05, 0.15), C(1.0, 0.07, 0.05)

function head_.king(model, look, kit)
	local head = model.head
	kit.box(head, V(0.285, 0.07, 0.28), V(0, 0.278, 0.005), GOLD, { metal = true })
	for _, spec in { { -0.125, 0.12 }, { -0.065, 0.075 }, { 0.065, 0.075 }, { 0.125, 0.12 } } do
		local x, h = spec[1], spec[2]
		for _, z in { -0.12, 0.13 } do
			kit.box(head, V(0.036, h, 0.028), V(x, 0.313 + h / 2, z), GOLD, { metal = true })
			kit.box(head, V(0.028, 0.028, 0.028), V(x, 0.318 + h, z), BLOOD, { neon = true, rz = 0.785 })
		end
	end
	mini_skull(kit, head, CFrame.new(0, 0.345, -0.14), 0.95, BLOOD)
	sides(function(s)
		kit.box(head, V(0.028, 0.1, 0.028), V(0.135 * s, 0.355, 0.005), GOLD, { metal = true })
	end)
end

function face_.king(model, look, kit)
	local head, push = model.head, kit.push
	kit.box(head, V(0.246, 0.16, 0.024), V(0, 0.162, -0.122 - push), BONE)
	kit.box(head, V(0.166, 0.082, 0.024), V(0, 0.043, -0.122 - push), BONE)
	sides(function(s)
		kit.box(head, V(0.076, 0.058, 0.008), V(0.056 * s, 0.152, -0.135 - push), DARK)
		kit.box(head, V(0.026, 0.026, 0.008), V(0.056 * s, 0.152, -0.14 - push), BLOOD, NEON)
	end)
	kit.box(head, V(0.03, 0.038, 0.008), V(0, 0.098, -0.135 - push), DARK)
	kit.box(head, V(0.14, 0.008, 0.008), V(0, 0.048, -0.135 - push), DARK)
	for _, x in { -0.046, -0.015, 0.015, 0.046 } do
		kit.box(head, V(0.008, 0.038, 0.008), V(x, 0.048, -0.135 - push), DARK)
	end
end

function top_.king(model, look, kit)
	local chest, waist = model.chest, model.waist
	kit.box(chest, V(0.46, 0.085, 0.31), V(0, 0.505, 0.01), C(0.9, 0.88, 0.84))
	for _, x in { -0.16, -0.08, 0, 0.08, 0.16 } do
		kit.box(chest, V(0.022, 0.032, 0.01), V(x, 0.505, -0.147), BLACK)
	end
	sides(function(s)
		mini_skull(kit, chest, CFrame.new(0.3 * s, 0.57, -0.03) * CFrame.Angles(0, -0.35 * s, -0.15 * s), 1.45, BLOOD)
		bar(kit, chest, V(0.33 * s, 0.6, 0.02), V(0.44 * s, 0.72, 0.05), 0.035, 0.035, BONE)
		kit.box(chest, V(0.012, 0.22, 0.008), V(0.075 * s, 0.35, -0.116), BLOOD, { neon = true, rz = -0.2 * s })
		kit.box(chest, V(0.04, 0.04, 0.012), V(0.1 * s, 0.455, -0.122), GOLD, { metal = true, rz = 0.785 })
	end)
	bar(kit, chest, V(-0.1, 0.455, -0.13), V(0.1, 0.455, -0.13), 0.014, 0.014, GOLD, METAL)
	kit.box(waist, V(0.335, 0.055, 0.225), V(0, 0.105, 0), GOLD, { metal = true })
	kit.box(waist, V(0.06, 0.06, 0.016), V(0, 0.105, -0.122), BLOOD, { neon = true, rz = 0.785 })
	for i = 1, 2 do
		kit.ring(model.arms[i][2], 0.16, 0.16, 0.1, -0.045, ROBE_D)
		kit.ring(model.arms[i][2], 0.166, 0.166, 0.02, -0.085, GOLD, METAL)
	end
end

-- плащ в пол и черепа по кругу
function back_.king(model, look, kit)
	local chest = model.chest
	local red = C(0.5, 0.02, 0.06)
	local attach, long = cape(kit, chest, { at = V(0, 0.49, 0.152), count = 5, length = 0.86, top = 0.4, bottom = 0.57,
		rest = 0.17, color = function(n)
			return red:Lerp(DARK, (n - 1) * 0.05)
		end })
	attach(5, kit.box(chest, V(0.58, 0.028, 0.026), Vector3.zero, GOLD, METAL), CFrame.new(0, 0, long / 2))
	local skulls = {}
	for i = 1, 3 do
		skulls[i] = mini_skull(kit, chest, CFrame.identity, 1.2, BLOOD)
	end
	local function orbit(t)
		for i, list in skulls do
			local a = t * 1.3 + i * pi * 2 / 3
			local cf = CFrame.new(cos(a) * 0.52, 0.14 + sin(t * 2.4 + i * 2) * 0.05, sin(a) * 0.42)
				* CFrame.Angles(0, math.atan2(-cos(a), -sin(a)), 0)
			for _, part in list do
				part.node.cf = cf * part.at
			end
		end
	end
	orbit(0.9)
	kit.anim(orbit)
end

function legs_.king(model, look, kit)
	skirt(model, kit, ROBE, GOLD, 0.3)
	for i = 1, 2 do
		kit.ring(model.legs[i][2], 0.212, 0.232, 0.14, 0.02, ROBE_D)
		kit.ring(model.legs[i][2], 0.216, 0.236, 0.016, 0.09, GOLD, METAL)
		kit.ring(model.legs[i][2], 0.194, 0.21, 0.02, -0.08, BLOOD, NEON)
	end
end

function shoes_.king(model, look, kit)
	for i = 1, 2 do
		local foot = model.legs[i][3]
		kit.ring(foot, 0.215, 0.135, 0.09, -0.12, GOLD, METAL)
		kit.ring(foot, 0.22, 0.14, 0.06, 0.1, ROBE_D)
	end
end

-- Наградные -----------------------------------------------------------------------------------

local NIGHT = C(0.72, 0.3, 1.0)

function head_.phantom(model, look, kit)
	hood(model, kit, C(0.15, 0.07, 0.27), NIGHT)
	sides(function(s)
		bar(kit, model.head, V(0.09 * s, 0.29, -0.02), V(0.17 * s, 0.42, 0.0), 0.05, 0.05, C(0.15, 0.07, 0.27))
		bar(kit, model.head, V(0.17 * s, 0.42, 0.0), V(0.19 * s, 0.47, 0.01), 0.022, 0.022, NIGHT, NEON)
	end)
end

function face_.phantom(model, look, kit)
	kit.box(model.head, V(0.25, 0.23, 0.01), V(0, 0.12, -0.12 - kit.push), C(0.03, 0.01, 0.06))
	sides(function(s)
		kit.box(model.head, V(0.062, 0.026, 0.008), V(0.052 * s, 0.146, -0.128 - kit.push), NIGHT, { neon = true, rz = 0.25 * s })
	end)
end

function top_.phantom(model, look, kit)
	local chest = model.chest
	sides(function(s)
		kit.box(chest, V(0.016, 0.16, 0.008), V(0.05 * s, 0.39, -0.116), NIGHT, { neon = true })
		kit.box(chest, V(0.17, 0.045, 0.23), V(0.23 * s, 0.508, 0), C(0.12, 0.05, 0.22), { rz = -0.2 * s })
	end)
	kit.box(chest, V(0.2, 0.085, 0.014), V(0, 0.265, -0.116), look.sleeve)
	for i = 1, 2 do
		kit.ring(model.arms[i][2], 0.14, 0.14, 0.022, -0.075, NIGHT, NEON)
	end
end

function back_.phantom(model, look, kit)
	local chest = model.chest
	local cloth = C(0.1, 0.04, 0.19)
	local attach, long = cape(kit, chest, { at = V(0, 0.495, 0.14), count = 4, length = 0.5, top = 0.34, bottom = 0.4,
		rest = 0.14, color = function()
			return cloth
		end })
	for i, x in { -0.14, -0.05, 0.05, 0.14 } do
		local drop = 0.07 + (i % 2) * 0.08
		attach(4, kit.box(chest, V(0.07, drop, 0.014), Vector3.zero, cloth), CFrame.new(x, 0, long / 2 + drop / 2) * CFrame.Angles(pi / 2, 0, 0))
		attach(4, kit.box(chest, V(0.07, 0.016, 0.02), Vector3.zero, NIGHT, { neon = true, alpha = 0.2 }), CFrame.new(x, 0, long / 2 + drop))
	end
	local wisps = {}
	for i = 1, 4 do
		wisps[i] = {
			kit.box(chest, V(0.075, 0.075, 0.075), Vector3.zero, NIGHT, { neon = true, alpha = 0.15 }),
			kit.box(chest, V(0.048, 0.048, 0.048), Vector3.zero, NIGHT, { neon = true, alpha = 0.45 }),
			kit.box(chest, V(0.03, 0.03, 0.03), Vector3.zero, NIGHT, { neon = true, alpha = 0.65 }),
		}
	end
	local function orbit(t)
		for i, list in wisps do
			for n, node in list do
				local a = t * 2 + i * pi / 2 - (n - 1) * 0.28
				node.cf = CFrame.new(cos(a) * 0.48, 0.3 + sin(a * 2 + i) * 0.13, sin(a) * 0.4) * CFrame.Angles(a, a, 0)
			end
		end
	end
	orbit(0.7)
	kit.anim(orbit)
end

function legs_.phantom(model, look, kit)
	for i = 1, 2 do
		kit.ring(model.legs[i][2], 0.198, 0.216, 0.03, -0.12, NIGHT, NEON)
		kit.stripes(model.legs[i][1], NIGHT)
	end
end

function shoes_.phantom(model, look, kit)
	for i = 1, 2 do
		kit.ring(model.legs[i][4], 0.222, 0.035, 0.33, 0, NIGHT, NEON)
	end
end

function head_.hunter(model, look, kit)
	local head = model.head
	local hide = C(0.3, 0.2, 0.13)
	-- шкурный капюшон целиком, сверху череп зверя и рога дугой
	hood(model, kit, hide, nil)
	kit.box(head, V(0.318, 0.085, 0.27), V(0, 0.302, -0.004), BONE)
	kit.box(head, V(0.2, 0.04, 0.18), V(0, 0.36, 0.004), BONE)
	kit.box(head, V(0.19, 0.068, 0.11), V(0, 0.272, -0.186), BONE)
	kit.box(head, V(0.022, 0.012, 0.09), V(0, 0.308, -0.19), DARK)
	sides(function(s)
		kit.box(head, V(0.058, 0.046, 0.012), V(0.11 * s, 0.314, -0.142), DARK)
		kit.box(head, V(0.024, 0.024, 0.012), V(0.108 * s, 0.314, -0.149), C(1.0, 0.15, 0.08), NEON)
		kit.box(head, V(0.024, 0.062, 0.024), V(0.068 * s, 0.215, -0.232), BONE, { rz = -0.12 * s })
		kit.box(head, V(0.018, 0.038, 0.018), V(0.03 * s, 0.224, -0.236), BONE)
		local points = { V(0.12 * s, 0.32, 0.02), V(0.22 * s, 0.34, 0.02), V(0.27 * s, 0.43, -0.01), V(0.23 * s, 0.53, -0.05) }
		for i = 1, 3 do
			local w = 0.078 - i * 0.016
			bar(kit, head, points[i], points[i + 1], w, w, C(0.55, 0.47, 0.35))
		end
		bar(kit, head, V(0.25 * s, 0.39, 0.005), V(0.33 * s, 0.44, 0.0), 0.03, 0.03, C(0.55, 0.47, 0.35))
	end)
	local points = {}
	for i = -3, 3 do
		table.insert(points, V(i * 0.045, -0.02 - (i % 2) * 0.012, 0.15))
	end
	sides(function(s)
		for _, z in { -0.06, 0.0, 0.06, 0.115 } do
			table.insert(points, V(0.145 * s, -0.026, z))
		end
	end)
	tufts(kit, head, points, 0.05, C(0.55, 0.42, 0.28))
end

function face_.hunter(model, look, kit)
	kit.eyes(C(1.0, 0.3, 0.1), true, 0.045)
	sides(function(s)
		for _, y in { 0.1, 0.07 } do
			kit.box(model.head, V(0.06, 0.012, 0.006), V(0.075 * s, y, -0.12 - kit.push), C(0.7, 0.07, 0.05), { rz = 0.2 * s })
		end
	end)
end

function top_.hunter(model, look, kit)
	local chest = model.chest
	for n, w in { 0.25, 0.22, 0.18 } do
		kit.box(chest, V(w, 0.028, 0.012), V(0, 0.455 - (n - 1) * 0.062, -0.116), BONE)
	end
	kit.box(chest, V(0.028, 0.2, 0.016), V(0, 0.39, -0.12), BONE)
	sides(function(s)
		kit.box(chest, V(0.12, 0.075, 0.2), V(0.23 * s, 0.505, 0), BONE, { rz = -0.3 * s })
		bar(kit, chest, V(0.25 * s, 0.53, 0), V(0.34 * s, 0.66, 0), 0.04, 0.04, BONE)
	end)
	for i = 0, 6 do
		local a = (i - 3) * 0.32
		kit.box(chest, V(0.018, 0.045, 0.018), V(sin(a) * 0.13, 0.49 - cos(a) * 0.035, -0.135), BONE, { rz = -a })
	end
	for i = 1, 2 do
		kit.ring(model.arms[i][2], 0.142, 0.142, 0.11, -0.04, BONE)
	end
end

function back_.hunter(model, look, kit)
	local chest = model.chest
	local pelt = C(0.33, 0.22, 0.14)
	local attach, long = cape(kit, chest, { at = V(0, 0.5, 0.15), count = 3, length = 0.5, top = 0.4, bottom = 0.45,
		thick = 0.028, rest = 0.13, gain = 0.85, color = function(n)
			return pelt:Lerp(DARK, (n - 1) * 0.05)
		end })
	-- мех по краям шкуры
	local function fur(segment: number, x: number, z: number, i: number)
		attach(segment, kit.box(chest, V(0.062, 0.062, 0.062), Vector3.zero, pelt:Lerp(DARK, (i % 3) * 0.05)),
			CFrame.new(x, 0.004, z) * CFrame.Angles(i * 0.7, i * 1.3, i * 0.4))
	end
	for i = 0, 5 do
		fur(3, -0.19 + i * 0.076, long / 2 + (i % 2) * 0.025, i)
		fur(1, -0.18 + i * 0.072, -long / 2, i + 3)
	end
	for n = 1, 3 do
		fur(n, -0.21, 0, n)
		fur(n, 0.21, 0, n + 1)
	end
	for i = 0, 3 do
		local x, z = -0.12 + i * 0.08, -0.03 + (i % 2) * 0.05
		local eye = C(1.0, 0.15, 0.08)
		for _, part in mini_skull(kit, chest, CFrame.identity, 0.75, eye) do
			attach(2, part.node, CFrame.new(x, 0.052, z) * CFrame.Angles(-pi / 2, 0, 0) * CFrame.Angles(0, pi, 0) * part.at)
		end
	end
	sides(function(s)
		bar(kit, chest, V(0.12 * s, 0.42, 0.17), V(0.27 * s, 0.76, 0.22), 0.04, 0.04, BONE)
	end)
end

function legs_.hunter(model, look, kit)
	skirt(model, kit, C(0.33, 0.22, 0.14), nil, 0.24, true)
	for i = 1, 2 do
		kit.ring(model.legs[i][2], 0.212, 0.232, 0.12, 0.05, BONE)
	end
end

function shoes_.hunter(model, look, kit)
	for i = 1, 2 do
		local foot = model.legs[i][3]
		kit.ring(foot, 0.235, 0.15, 0.1, 0.09, C(0.33, 0.22, 0.14))
		for _, x in { -0.06, 0.06 } do
			kit.box(foot, V(0.032, 0.032, 0.07), V(x, -0.03, -0.185), BONE)
		end
	end
end

function head_.gold(model, look, kit)
	hood(model, kit, C(0.05, 0.035, 0.02), GOLD)
	for _, x in { -0.1, 0, 0.1 } do
		kit.box(model.head, V(0.034, if x == 0 then 0.11 else 0.075, 0.03), V(x, if x == 0 then 0.33 else 0.312, -0.092), GOLD, METAL)
	end
end

function face_.gold(model, look, kit)
	local head, push = model.head, kit.push
	kit.box(head, V(0.246, 0.23, 0.024), V(0, 0.115, -0.122 - push), GOLD, METAL)
	sides(function(s)
		kit.box(head, V(0.07, 0.045, 0.008), V(0.054 * s, 0.152, -0.136 - push), DARK)
		kit.box(head, V(0.032, 0.022, 0.008), V(0.054 * s, 0.152, -0.141 - push), BLOOD, NEON)
	end)
	for _, x in { -0.046, -0.015, 0.015, 0.046 } do
		kit.box(head, V(0.01, 0.042, 0.008), V(x, 0.05, -0.136 - push), DARK)
	end
end

function top_.gold(model, look, kit)
	local chest = model.chest
	sides(function(s)
		kit.box(chest, V(0.17, 0.08, 0.25), V(0.24 * s, 0.515, 0), GOLD, { metal = true, rz = -0.28 * s })
		kit.box(chest, V(0.14, 0.13, 0.035), V(0.09 * s, 0.42, -0.122), GOLD, { metal = true, rz = 0.08 * s })
		kit.box(chest, V(0.012, 0.16, 0.008), V(0.09 * s, 0.3, -0.115), GOLD, { neon = true, rz = -0.3 * s })
	end)
	kit.box(chest, V(0.05, 0.06, 0.016), V(0, 0.4, -0.145), BLOOD, NEON)
	kit.box(model.waist, V(0.335, 0.05, 0.225), V(0, 0.105, 0), GOLD, METAL)
	for i = 1, 2 do
		kit.ring(model.arms[i][2], 0.152, 0.152, 0.11, -0.045, GOLD, METAL)
	end
end

-- золотой веер клинков за спиной
function back_.gold(model, look, kit)
	local chest = model.chest
	local attach, long = cape(kit, chest, { at = V(0, 0.5, 0.146), count = 4, length = 0.6, top = 0.34, bottom = 0.44,
		rest = 0.14, color = function()
			return C(0.05, 0.035, 0.02)
		end })
	attach(4, kit.box(chest, V(0.448, 0.022, 0.024), Vector3.zero, GOLD, METAL), CFrame.new(0, 0, long / 2))
	sides(function(side)
		for i = 1, 4 do
			local width = 0.34 + (i - 1) / 3 * 0.1
			attach(i, kit.box(chest, V(0.012, long + 0.02, 0.022), Vector3.zero, GOLD, METAL),
				CFrame.new(side * (width / 2 - 0.006), 0, 0) * CFrame.Angles(pi / 2, 0, 0))
		end
	end)
	local blades = {}
	local middle = CFrame.new(0, 0.46, 0.21)
	for i = -4, 4 do
		local size = 0.34 - abs(i) * 0.022
		local node = kit.box(chest, V(0.034, size, 0.012), Vector3.zero, GOLD, METAL)
		local tip = kit.box(chest, V(0.034, 0.034, 0.012), Vector3.zero, BLOOD, NEON)
		table.insert(blades, { node = node, tip = tip, angle = i * 0.36, long = size })
	end
	local function turn(t, m)
		local open = m.spread
		for _, blade in blades do
			local cf = middle * CFrame.Angles(0, 0, blade.angle)
			local out = 0.15 + 0.09 * open + sin(t * 2 + blade.angle * 2) * 0.012
			local long = blade.long * (0.7 + 0.3 * open)
			blade.node.size = V(0.034, long, 0.012)
			blade.node.cf = cf * CFrame.new(0, out + long / 2, 0)
			blade.tip.cf = cf * CFrame.new(0, out + long + 0.02, 0) * CFrame.Angles(0, 0, pi / 4)
		end
	end
	turn(0, REST)
	kit.anim(turn)
end

function legs_.gold(model, look, kit)
	for i = 1, 2 do
		kit.ring(model.legs[i][1], 0.232, 0.25, 0.1, -0.05, GOLD, METAL)
		kit.ring(model.legs[i][2], 0.212, 0.232, 0.18, -0.04, GOLD, METAL)
	end
end

function shoes_.gold(model, look, kit)
	for i = 1, 2 do
		kit.ring(model.legs[i][3], 0.22, 0.14, 0.14, -0.08, GOLD, METAL)
	end
end

return Costumes
