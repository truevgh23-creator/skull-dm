-- Модели конверсий (по мотивам стволов из Bad Business): снимают родной перед и приклад и строят новые.
-- Числа конверсий лежат в Mods. Координаты ствола, дуло смотрит в -Z
local Mathx = require(script.Parent.Mathx)
local V, C = Vector3.new, Color3.new
local rotX, rotZ = Mathx.rotX, Mathx.rotZ

local BLACK, RUBBER = C(.08, .085, .095), C(.1, .09, .09)
local IRON, CARBON = C(.255, .275, .29), C(.145, .16, .18)
local SAND, WALNUT, WALNUT_DARK = C(.68, .57, .405), C(.42, .255, .155), C(.33, .19, .12)
local BRONZE, BRASS = C(.47, .385, .27), C(.85, .66, .26)
local HOLE, RED = C(.01, .01, .01), C(.78, .12, .09)

-- где у каждого ствола начинается новый перед, какая ось и высота родной мушки
local RIFLES = {
	rifle = { front = -.2, y = .03, post = .105, back = .2, rear = .49 },
	ak = { front = -.19, y = .021, post = .108, back = .225, rear = .505 },
	burst = { front = -.15, y = .02, post = .12, back = .2, rear = .485 },
}

local Kits = {}

-- ctx: parts, gun, add(holder,size,pos,color,role), hide(block)
local function tools(ctx)
	local node, add = ctx.parts.node, ctx.add
	local t = { node = node }

	function t.put(w, h, d, x, y, z, color, role)
		return add(node, V(w, h, d), V(x, y, z), color, role)
	end

	-- восьмигранник из двух скрещённых брусков
	function t.round(wide, tall, depth, y, z, color, role)
		t.put(wide, tall * .68, depth, 0, y, z, color, role)
		return t.put(wide * .68, tall, depth * .998, 0, y, z, color, role)
	end

	-- брус между двумя точками в боковой плоскости (y, z)
	function t.strut(x, y1, z1, y2, z2, w, h, color, role)
		local run = V(0, y2 - y1, z2 - z1)
		local block = t.put(w, h, run.Magnitude, x, (y1 + y2) / 2, (z1 + z2) / 2, color, role)
		block.cf *= rotX(math.atan2(-run.Y, run.Z))
		return block
	end

	-- родное всё дальше z: цевьё, планки, ствол, мушка. Руки, магазин и затвор не трогаем
	function t.strip(z, keep)
		for _, child in node.children do
			if child.size and not table.find(ctx.parts.added, child) and child ~= ctx.parts.handle then
				local p = child.cf.Position
				if (p.Z < z or p.Z - child.size.Z / 2 < z - .12) and not (keep and keep(child, p)) then
					ctx.hide(child)
				end
			end
		end
	end

	function t.strip_stock()
		for _, block in ctx.parts.stock do
			ctx.hide(block)
		end
	end

	-- стойка мушки той же высоты, что родная: целик без оптики смотрит как раньше
	function t.post(top, base, z)
		t.put(.014, top - base, .016, 0, (top + base) / 2, z, BLACK, "mod")
		t.put(.036, .012, .03, 0, base + .002, z, BLACK, "mod")
		for _, side in { -1, 1 } do
			t.put(.006, (top - base) * .7, .022, side * .016, base + (top - base) * .35, z, IRON, "accent")
		end
	end

	-- планка сверху с зубьями
	function t.rail(y, from, to, width)
		local length = from - to
		t.put(width * .8, .012, length, 0, y, (from + to) / 2, BLACK, "mod")
		for z = to + .02, from - .012, .042 do
			t.put(width, .008, .018, 0, y + .008, z, CARBON, "mod")
		end
	end
	return t
end

-- Марксман: длинное цевьё, тяжёлый долевой ствол с большим тормозом, сошки и точный приклад
local function marksman(ctx)
	local t, at = tools(ctx), RIFLES[ctx.gun]
	local z0, y = at.front, at.y
	t.strip(z0)
	t.strip_stock()
	local length, mid = .38, z0 - .19
	t.round(.094, .104, length, y, mid, SAND, "wood")
	t.round(.102, .112, .024, y, z0 - .012, CARBON, "mod")
	t.round(.102, .112, .022, y, z0 - length + .011, CARBON, "mod")
	for i = 0, 3 do
		local z = z0 - .065 - i * .078
		for _, side in { -1, 1 } do
			t.put(.005, .017, .048, side * .047, y, z, HOLE, "accent")
		end
		t.put(.03, .005, .048, 0, y - .052, z, HOLE, "accent")
	end
	t.rail(y + .05, .17, z0 - length, .058)
	-- у burst крышка коробки ниже: планка стоит на проставке
	if ctx.gun == "burst" then t.put(.036, .012, .3, 0, y + .042, .02, BLACK, "mod") end

	local tip = z0 - .74
	local from = z0 - length + .01
	t.put(.044, .044, from - (tip + .08), 0, y, (from + tip + .08) / 2, IRON, "metal")
	for _, side in { -1, 1 } do
		t.put(.006, .016, .22, side * .023, y, z0 - .52, BLACK, "accent")
		t.put(.016, .006, .22, 0, y + side * .023, z0 - .52, BLACK, "accent")
	end
	t.round(.066, .066, .034, y, from - .012, BLACK, "mod")
	-- большой дульный тормоз
	t.put(.072, .06, .096, 0, y, tip + .048, IRON, "accent")
	for _, z in { .03, .063 } do
		t.put(.076, .026, .016, 0, y, tip + z, HOLE, "accent")
	end
	t.put(.05, .05, .012, 0, y, tip + .096, BLACK, "mod")
	t.put(.032, .032, .006, 0, y, tip + .001, HOLE, "accent")
	t.post(at.post, y + .056, z0 - .34)

	-- сложенные сошки
	t.put(.072, .03, .046, 0, y - .064, z0 - .32, BLACK, "mod")
	for _, side in { -1, 1 } do
		t.put(.018, .018, .25, side * .036, y - .074, z0 - .44, CARBON, "accent")
		t.put(.024, .026, .034, side * .036, y - .074, z0 - .575, RUBBER, "mod")
		t.put(.022, .022, .018, side * .036, y - .074, z0 - .5, BRONZE, "accent")
	end

	-- приклад: труба, подщёчник с винтом, косой нижний брус, высокий затыльник и упор
	local back, rear = at.back, at.rear
	t.put(.048, .05, .11, 0, .028, back + .055, BLACK, "mod")
	t.put(.056, .036, rear - back - .08, 0, .026, (back + rear) / 2 + .03, CARBON, "mod")
	t.put(.066, .038, .15, 0, .06, rear - .11, SAND, "wood")
	t.put(.07, .01, .11, 0, .083, rear - .11, RUBBER, "mod")
	t.put(.018, .018, .018, -.04, .056, rear - .11, BRONZE, "accent")
	t.strut(0, .012, back + .09, -.082, rear - .025, .034, .028, CARBON, "mod")
	t.put(.072, .172, .036, 0, -.018, rear, RUBBER, "mod")
	t.put(.076, .022, .042, 0, .055, rear, SAND, "accent")
	t.put(.028, .04, .034, 0, -.116, rear - .022, IRON, "accent")

	return {
		muzzle = V(0, y, tip - .003),
		crown = { seat = tip + .092, y = y, bore = .044, cut = tip + .11 },
		grip = V(0, y - .052, z0 - .17),
		left = V(0, y - .095, z0 - .1),
	}
end

-- Badger .300: короткое цевьё, толстый встроенный глушитель и выдвижной приклад на двух прутках
local function badger(ctx)
	local t, at = tools(ctx), RIFLES[ctx.gun]
	local z0, y = at.front, at.y
	t.strip(z0)
	t.strip_stock()
	t.round(.096, .104, .18, y, z0 - .09, CARBON, "metal")
	for i = 0, 2 do
		local z = z0 - .04 - i * .045
		for _, side in { -1, 1 } do
			t.put(.005, .03, .018, side * .048, y, z, HOLE, "accent")
		end
	end
	t.put(.074, .02, .16, 0, y - .048, z0 - .09, SAND, "wood")
	t.rail(y + .05, .17, z0 - .17, .054)
	if ctx.gun == "burst" then t.put(.034, .012, .3, 0, y + .042, .02, BLACK, "mod") end

	local tip = z0 - .46
	local from = z0 - .17
	local body = from - tip
	t.round(.108, .108, body - .02, y, (from + tip) / 2, BLACK, "mod")
	t.round(.116, .116, .03, y, from - .006, SAND, "accent")
	for i = 0, 2 do
		t.round(.114, .114, .012, y, from - .07 - i * .034, CARBON, "mod")
	end
	t.round(.114, .114, .014, y, tip + .05, BRONZE, "accent")
	t.round(.094, .094, .016, y, tip + .008, RUBBER, "mod")
	t.put(.03, .03, .006, 0, y, tip + .001, HOLE, "accent")
	t.post(at.post, y + .056, z0 - .13)

	local back, rear = at.back, at.back + .22
	t.put(.062, .064, .03, 0, .012, back + .015, BLACK, "mod")
	for _, side in { -1, 1 } do
		t.put(.014, .016, rear - back, side * .03, .026, (back + rear) / 2, IRON, "metal")
		t.put(.014, .016, rear - back, side * .03, -.012, (back + rear) / 2, IRON, "metal")
	end
	t.put(.078, .112, .028, 0, -.002, rear, RUBBER, "mod")
	t.put(.068, .03, .034, 0, -.07, rear - .008, RUBBER, "mod")
	t.put(.082, .012, .032, 0, .05, rear, SAND, "accent")

	return {
		muzzle = V(0, y, tip - .003),
		grip = V(0, y - .056, z0 - .11),
		left = V(0, y - .099, z0 - .07),
	}
end

-- РПК: деревянная фурнитура, длинный тяжёлый ствол с сошками, клубообразный приклад и барабан
local function rpk(ctx)
	local t, parts = tools(ctx), ctx.parts
	local z0, y = -.19, .021
	t.strip(z0)
	t.strip_stock()
	-- цевьё и газовая трубка
	t.round(.092, .078, .23, -.004, z0 - .115, WALNUT, "wood")
	for i = 0, 2 do
		for _, side in { -1, 1 } do
			t.put(.004, .014, .036, side * .046, -.004, z0 - .055 - i * .06, WALNUT_DARK, "accent")
		end
	end
	t.round(.064, .044, .19, .058, z0 - .11, WALNUT, "wood")
	t.put(.032, .032, .15, 0, .058, z0 - .27, IRON, "metal")
	for _, z in { z0 - .01, z0 - .22 } do
		t.put(.098, .106, .022, 0, .02, z, IRON, "accent")
	end

	local tip = -1.08
	local from = z0 - .21
	t.put(.048, .048, from - (tip + .05), 0, y, (from + tip + .05) / 2, BLACK, "metal")
	for i = 0, 4 do
		t.round(.07, .07, .012, y, from - .05 - i * .03, IRON, "accent")
	end
	t.put(.056, .07, .045, 0, y + .015, z0 - .34, BLACK, "mod")
	-- мушка и раструб пламегасителя
	t.put(.056, .056, .036, 0, y, tip + .13, BLACK, "mod")
	t.post(.108, y + .024, tip + .13)
	t.round(.056, .056, .036, y, tip + .055, IRON, "mod")
	t.round(.078, .078, .04, y, tip + .02, BLACK, "accent")
	t.put(.032, .032, .006, 0, y, tip - .001, HOLE, "accent")
	-- сошки сложены назад под стволом
	t.put(.07, .052, .034, 0, y - .012, tip + .19, IRON, "mod")
	for _, side in { -1, 1 } do
		t.put(.018, .018, .3, side * .03, y - .045, tip + .34, CARBON, "accent")
		t.put(.03, .014, .04, side * .03, y - .058, tip + .48, IRON, "mod")
	end

	-- приклад: узкая шейка, тяжёлая пятка и откидной наплечник
	t.put(.058, .074, .13, 0, -.012, .285, WALNUT, "wood")
	t.put(.068, .086, .2, 0, -.018, .42, WALNUT, "wood")
	t.strut(0, -.04, .31, -.108, .5, .062, .06, WALNUT, "wood")
	t.put(.066, .11, .06, 0, -.075, .495, WALNUT, "wood")
	t.put(.076, .186, .02, 0, -.052, .532, IRON, "accent")
	t.put(.062, .012, .066, 0, .044, .545, IRON, "mod")
	t.put(.012, .03, .04, -.038, -.07, .4, IRON, "accent")

	-- барабан висит в группе магазина: при перезарядке уезжает вместе с ней
	local mag = parts.mag
	for _, child in mag.children do
		if not table.find(parts.added, child) then ctx.hide(child) end
	end
	local function drum(w, h, d, x, py, pz, color, role, turn)
		local block = ctx.add(mag, V(w, h, d), V(x, py, pz), color, role)
		if turn then block.cf *= rotX(turn) end
		return block
	end
	local cy, cz = -.13, -.025
	drum(.052, .11, .085, 0, -.005, 0, IRON, "metal")
	for i = 0, 3 do
		drum(.088 - i * .001, .212, .09, 0, cy, cz, CARBON, "metal", i * math.pi / 4)
	end
	for _, side in { -1, 1 } do
		for i = 0, 3 do
			drum(.008, .15, .064, side * .046, cy, cz, IRON, "accent", i * math.pi / 4)
		end
		drum(.01, .046, .046, side * .052, cy, cz, BRONZE, "accent", math.pi / 4)
		drum(.006, .02, .02, side * .058, cy, cz, BLACK, "mod")
		for i = 0, 5 do
			local shell = drum(.006, .02, .02, side * .051, cy, cz, BRASS, "shell")
			shell.cf = CFrame.new(side * .051, cy, cz) * rotX(i * math.pi / 3) * CFrame.new(0, .053, 0)
		end
	end
	parts.mag_size_block = V(.11, .25, .22)

	return {
		muzzle = V(0, y, tip - .003),
		crown = { seat = tip + .04, y = y, bore = .048, cut = tip + .05 },
		grip = V(0, -.043, z0 - .13),
		left = V(0, -.086, z0 - .1),
	}
end

-- Слаг: длинный нарезной ствол без кожуха, прицельная планка и патроны на боку
local function slug(ctx)
	local t, parts = tools(ctx), ctx.parts
	local y = .04
	-- трубка магазина, цевьё-помпа и низ коробки остаются
	t.strip(-.15, function(child, p)
		return child == parts.pump or p.Y < -.02
	end)
	local tip = -1.02
	t.put(.058, .058, -.15 - (tip + .05), 0, y, (-.15 + tip + .05) / 2, IRON, "metal")
	t.round(.086, .086, .08, y, -.185, BLACK, "mod")
	t.put(.028, .014, .56, 0, .074, -.45, BLACK, "mod")
	for i = 0, 9 do
		t.put(.034, .007, .018, 0, .083, -.2 - i * .052, CARBON, "mod")
	end
	-- хомуты связывают ствол с трубкой
	t.put(.078, .14, .024, 0, .002, -.605, BLACK, "mod")
	t.put(.066, .126, .02, 0, .006, -.775, BRONZE, "accent")
	t.put(.068, .068, .022, 0, y, -.9, BLACK, "mod")
	t.post(.112, y + .03, -.9)
	t.put(.009, .009, .02, 0, .112, -.89, C(1, .45, .08), "accent")
	-- дульный насадок
	t.round(.082, .082, .07, y, tip + .045, BLACK, "accent")
	for _, z in { .025, .055 } do
		t.put(.086, .018, .012, 0, y, tip + z, HOLE, "accent")
	end
	t.round(.09, .09, .014, y, tip + .008, IRON, "mod")
	t.put(.044, .044, .006, 0, y, tip - .001, HOLE, "accent")

	-- четыре пули на боку коробки
	t.put(.01, .074, .168, -.063, .008, .005, RUBBER, "mod")
	for i = 0, 3 do
		local z = -.058 + i * .042
		t.put(.026, .07, .028, -.08, .016, z, RED, "shell")
		t.put(.028, .024, .03, -.08, -.03, z, BRASS, "shell")
		t.put(.022, .016, .022, -.08, .058, z, IRON, "shell")
	end

	-- лазер переезжает с кожуха прямо на ствол
	return { muzzle = V(0, y, tip - .003), laser = V(-.054, y, -.5) }
end

-- Автокарабин: пистолет в обвесе с кожухом, передней рукояткой, длинным магазином и сложенным упором
local function carbine(ctx)
	local t, parts = tools(ctx), ctx.parts
	-- кожух продолжает затвор вперёд
	t.put(.07, .074, .18, 0, .057, -.312, CARBON, "metal")
	t.put(.044, .012, .18, 0, .099, -.312, BLACK, "mod")
	for i = 0, 2 do
		t.put(.075, .016, .026, 0, .062, -.265 - i * .05, HOLE, "accent")
	end
	t.put(.05, .03, .18, 0, .014, -.31, SAND, "wood")
	t.put(.06, .03, .33, 0, -.012, -.24, SAND, "wood")
	t.put(.064, .008, .3, 0, -.012, -.24, BRONZE, "accent")
	t.post(.118, .096, -.375)
	-- компенсатор
	t.put(.064, .066, .046, 0, .058, -.423, BLACK, "accent")
	t.put(.068, .02, .012, 0, .064, -.423, HOLE, "accent")
	t.put(.03, .03, .006, 0, .059, -.448, HOLE, "accent")
	-- передняя рукоятка
	t.put(.042, .016, .05, 0, -.034, -.17, BLACK, "mod")
	t.put(.034, .08, .036, 0, -.078, -.17, RUBBER, "mod")
	t.put(.042, .012, .044, 0, -.122, -.17, BRONZE, "accent")
	-- сложенный вдоль левого бока упор
	t.put(.02, .06, .034, -.042, .012, .1, BLACK, "mod")
	for _, py in { .032, -.008 } do
		t.put(.012, .012, .23, -.052, py, -.015, IRON, "metal")
	end
	t.put(.018, .082, .026, -.052, .012, -.128, RUBBER, "mod")
	-- длинный магазин торчит из рукояти, в окошках видно патроны
	local function mag(w, h, d, x, y, z, color, role)
		return ctx.add(parts.mag, V(w, h, d), V(x, y, z), color, role)
	end
	mag(.044, .15, .06, 0, -.148, 0, BLACK, "metal")
	for _, side in { -1, 1 } do
		for i = 0, 3 do
			mag(.003, .016, .024, side * .023, -.112 - i * .028, 0, BRASS, "shell")
		end
	end
	mag(.058, .022, .078, 0, -.232, 0, RUBBER, "mod")
	mag(.06, .006, .08, 0, -.221, 0, BRONZE, "accent")

	return {
		muzzle = V(0, .059, -.451),
		crown = { seat = -.4, y = .059, bore = .044, cut = -.39 },
		laser = V(0, -.055, -.31),
		left = V(0, -.082, -.17),
		left_style = { "grip", .019, -.02 },
	}
end

local BUILD = { marksman = marksman, badger = badger, rpk = rpk, slug = slug, carbine = carbine }

-- Строит конверсию и говорит, где у ствола теперь дуло, цевьё и рука
function Kits.build(kit: string, ctx)
	local build = BUILD[kit]
	return if build then build(ctx) else {}
end

return Kits
