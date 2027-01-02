-- Модели конверсий (по мотивам стволов из Bad Business): снимают родной перед и приклад и строят новые.
-- Числа конверсий лежат в Mods. Координаты ствола, дуло смотрит в -Z
local Mathx = require(script.Parent.Mathx)
local Node = require(script.Parent.Node)
local V, C = Vector3.new, Color3.new
local rotX, rotZ = Mathx.rotX, Mathx.rotZ

local BLACK, RUBBER = C(.08, .085, .095), C(.1, .09, .09)
local IRON, CARBON = C(.255, .275, .29), C(.145, .16, .18)
local SAND, WALNUT, WALNUT_DARK = C(.68, .57, .405), C(.42, .255, .155), C(.33, .19, .12)
local BRONZE, BRASS = C(.47, .385, .27), C(.85, .66, .26)
local HOLE, RED = C(.01, .01, .01), C(.78, .12, .09)
local STEEL, GOLD = C(.42, .45, .5), C(.93, .68, .2)
local OLIVE, YELLOW, VIOLET = C(.27, .31, .2), C(.94, .73, .12), C(.74, .38, 1)

-- светящийся блок: скин его не перекрашивает
local function neon(ctx, holder, w, h, d, x, y, z, color)
	local block = ctx.add(holder, V(w, h, d), V(x, y, z), color, "glass")
	block.material = Enum.Material.Neon
	return block
end

-- Assault Rifle: где начинается новый перед, ось ствола, родная мушка и концы приклада
local RIFLE = { front = -.2, y = .03, post = .105, back = .2, rear = .49 }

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
	local t, at = tools(ctx), RIFLE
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
	local t, at = tools(ctx), RIFLE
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
	local function block(w, h, d, x, py, pz, color, role)
		return ctx.add(mag, V(w, h, d), V(x, py, pz), color, role)
	end
	local cy, cz = -.132, -.028
	-- круглый слой из нескольких повёрнутых брусков: 6 дают двенадцать граней, 4 дают восемь
	local function disc(x, thick, across, color, role, turns)
		local side = across * math.tan(math.pi / (turns * 2))
		for i = 0, turns - 1 do
			local slab = block(thick - i * .0003, across, side, x, cy, cz, color, role)
			slab.cf *= rotX(i * math.pi / turns)
		end
	end
	disc(0, .08, .212, CARBON, "metal", 6)
	for _, side in { -1, 1 } do
		disc(side * .041, .012, .222, IRON, "accent", 6)
		disc(side * .045, .008, .172, BLACK, "mod", 6)
		-- штампованные рёбра от центра к краю
		for i = 0, 8 do
			local rib = block(.006, .036, .012, side * .05, cy, cz, IRON, "metal")
			rib.cf = CFrame.new(side * .05, cy, cz) * rotX(i * math.pi * 2 / 9) * CFrame.new(0, .062, 0)
		end
		disc(side * .049, .008, .082, IRON, "metal", 4)
		disc(side * .054, .008, .038, BLACK, "mod", 4)
		-- ключ взвода пружины
		local key = block(.008, .016, .064, side * .06, cy, cz, STEEL, "accent")
		key.cf *= rotX(-.6)
	end
	-- горловина уходит в приёмник
	block(.05, .08, .078, 0, -.004, -.002, IRON, "metal")
	block(.058, .012, .086, 0, -.028, -.006, BLACK, "mod")
	block(.054, .03, .094, 0, -.04, -.014, CARBON, "metal").cf *= rotX(.22)
	parts.mag_size_block = V(.12, .25, .23)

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

-- Draco: пистолет на базе АКМ: обрубок ствола с раструбом, деревянное цевьё и никакого приклада
local function draco(ctx)
	local t = tools(ctx)
	local z0, y = -.19, .021
	t.strip(z0)
	t.strip_stock()
	t.round(.092, .082, .14, -.006, z0 - .07, WALNUT, "wood")
	t.round(.066, .046, .12, .058, z0 - .064, WALNUT_DARK, "wood")
	t.put(.096, .1, .018, 0, .018, z0 - .005, IRON, "accent")
	t.put(.096, .096, .016, 0, .016, z0 - .138, IRON, "accent")
	for _, side in { -1, 1 } do
		for i = 0, 2 do
			t.put(.004, .03, .016, side * .047, -.006, z0 - .038 - i * .034, HOLE, "accent")
		end
	end
	-- упор под пальцы
	t.put(.05, .034, .028, 0, -.06, z0 - .126, BLACK, "mod")
	t.put(.056, .082, .044, 0, .036, z0 - .165, BLACK, "mod")
	t.post(.108, .07, z0 - .165)
	t.put(.044, .044, .07, 0, y, z0 - .215, IRON, "metal")
	-- раструб из трёх ступеней
	for i, wide in { .05, .064, .078 } do
		t.round(wide, wide, .028, y, z0 - .255 - (i - 1) * .027, if i == 2 then BLACK else IRON, "accent")
	end
	local tip = z0 - .323
	t.round(.09, .09, .016, y, tip + .008, BLACK, "mod")
	t.put(.048, .048, .004, 0, y, tip + .001, HOLE, "accent")
	-- заглушка коробки и антабка вместо приклада
	t.put(.07, .088, .02, 0, .004, .236, BLACK, "mod")
	t.put(.012, .04, .022, -.042, .0, .236, IRON, "accent")
	t.put(.03, .008, .022, -.056, -.022, .236, IRON, "accent")

	return {
		muzzle = V(0, y, tip - .003),
		grip = V(0, -.048, z0 - .09),
		left = V(0, -.082, z0 - .08),
	}
end

-- Hyperburst (по мотивам АН-94): чёрное цевьё, длинный кожух, дульник восьмёркой и боковой приклад
local function hyper(ctx)
	local t = tools(ctx)
	local z0, y = -.15, .02
	t.strip(z0)
	t.strip_stock()
	t.round(.094, .104, .22, .004, z0 - .11, CARBON, "metal")
	for i = 0, 3 do
		for _, side in { -1, 1 } do
			t.put(.005, .052, .016, side * .047, .004, z0 - .042 - i * .047, HOLE, "accent")
		end
	end
	t.put(.056, .036, .37, 0, .066, z0 - .165, BLACK, "mod")
	t.put(.062, .01, .24, 0, .088, z0 - .1, IRON, "accent")
	local tip = -.76
	t.put(.04, .04, .32, 0, y, -.53, IRON, "metal")
	t.put(.022, .022, .24, 0, -.026, -.49, CARBON, "accent")
	t.put(.058, .096, .024, 0, -.004, -.6, BLACK, "mod")
	t.post(.12, .044, -.6)
	-- две камеры одна над другой
	for _, py in { y + .002, y - .054 } do
		t.round(.07, .062, .096, py, tip + .05, IRON, "metal")
		t.round(.076, .068, .016, py, tip + .01, BLACK, "accent")
		t.put(.076, .018, .022, 0, py, tip + .06, HOLE, "accent")
		t.put(.03, .03, .006, 0, py, tip + .001, HOLE, "accent")
	end
	t.put(.046, .024, .096, 0, y - .026, tip + .05, BLACK, "mod")
	-- треугольный складной приклад
	local back, rear = .2, .485
	t.put(.07, .08, .03, 0, .01, back + .015, BLACK, "mod")
	t.put(.04, .028, rear - back - .02, 0, .032, (back + rear) / 2, CARBON, "mod")
	t.strut(0, -.032, back + .03, -.098, rear - .02, .036, .03, CARBON, "mod")
	t.put(.056, .17, .03, 0, -.032, rear, BLACK, "mod")
	t.put(.064, .18, .016, 0, -.032, rear + .022, RUBBER, "mod")
	t.put(.058, .024, .12, 0, .056, rear - .1, BLACK, "mod")
	t.put(.06, .012, .04, 0, .045, back + .07, BRONZE, "accent")

	return {
		muzzle = V(0, y, tip - .003),
		grip = V(0, -.046, z0 - .13),
		left = V(0, -.09, z0 - .11),
	}
end

-- Обрез Kar98k: отпиленный ствол и ложа, кожаная обмотка, патроны на боку
local function obrez(ctx)
	local t, parts = tools(ctx), ctx.parts
	local y = .038
	for _, child in parts.node.children do
		if child.size and not table.find(parts.added, child) then
			local p = child.cf.Position
			-- всё длинное спереди и шейка приклада сзади
			if p.Z < -.33 or p.Z - child.size.Z / 2 < -.5 or p.Z > .18 then ctx.hide(child) end
		end
	end
	t.strip_stock()
	t.put(.072, .068, .3, 0, -.012, -.24, WALNUT, "wood")
	t.put(.056, .03, .25, 0, .028, -.25, WALNUT_DARK, "wood")
	for i = 0, 3 do
		t.put(.08, .086, .018, 0, .003, -.205 - i * .03, if i % 2 == 0 then RUBBER else WALNUT_DARK, "mod")
	end
	t.put(.084, .092, .022, 0, .006, -.386, IRON, "accent")
	-- свежий спил ствола
	local tip = -.475
	t.round(.036, .036, .09, y, -.43, IRON, "metal")
	t.round(.044, .044, .012, y, tip + .006, STEEL, "accent")
	t.put(.02, .02, .004, 0, y, tip + .001, HOLE, "accent")
	t.post(.099, .056, -.43)
	-- пистолетная рукоять из бывшей шейки
	t.put(.064, .072, .07, 0, -.01, .17, WALNUT, "wood")
	t.strut(0, -.02, .15, -.142, .24, .056, .072, WALNUT, "wood")
	t.strut(0, -.06, .181, -.115, .221, .062, .078, RUBBER, "mod")
	t.put(.066, .022, .086, 0, -.152, .246, IRON, "accent")
	t.put(.008, .028, .028, 0, -.176, .258, BRASS, "accent")
	-- четыре патрона в кожаной петле слева
	t.put(.01, .036, .13, -.042, -.004, -.12, RUBBER, "mod")
	for i = 0, 3 do
		local z = -.166 + i * .031
		t.put(.016, .058, .018, -.054, .002, z, BRASS, "shell")
		t.put(.012, .022, .014, -.054, .042, z, STEEL, "shell")
	end

	return { muzzle = V(0, y, tip - .003) }
end

-- .50 Cal: толстый ствол с долами, огромный тормоз-стрела, сошки, короб и тяжёлый приклад
local function fifty(ctx)
	local t, parts = tools(ctx), ctx.parts
	local y = .033
	t.strip(-.5)
	-- родные сложенные сошки
	for _, child in parts.node.children do
		if child.size and not table.find(parts.added, child) then
			local p = child.cf.Position
			if math.abs(p.X) > .04 and p.Y < -.04 and p.Z < -.3 then ctx.hide(child) end
		end
	end
	t.strip_stock()
	t.round(.06, .06, .6, y, -.84, IRON, "metal")
	for _, side in { -1, 1 } do
		t.put(.008, .012, .44, side * .029, y, -.86, HOLE, "accent")
		t.put(.012, .008, .44, 0, y + side * .029, -.86, HOLE, "accent")
	end
	t.round(.096, .096, .07, y, -.575, BLACK, "mod")
	local tip = -1.27
	t.put(.16, .102, .04, 0, y, -1.16, BLACK, "mod")
	t.put(.122, .086, .046, 0, y, -1.2, IRON, "accent")
	t.put(.084, .07, .05, 0, y, -1.244, BLACK, "mod")
	t.put(.166, .028, .016, 0, y, -1.163, HOLE, "accent")
	t.put(.128, .032, .016, 0, y, -1.202, HOLE, "accent")
	t.put(.036, .036, .004, 0, y, tip + .001, HOLE, "accent")
	-- раскрытые сошки
	t.put(.09, .038, .05, 0, -.03, -.6, BLACK, "mod")
	for _, side in { -1, 1 } do
		t.strut(side * .052, -.035, -.6, -.2, -.68, .02, .02, CARBON, "accent")
		t.put(.034, .016, .056, side * .052, -.206, -.684, RUBBER, "mod")
		t.put(.026, .026, .026, side * .052, -.11, -.636, BRONZE, "accent")
	end
	-- толстый короб с маркировкой
	local mag = parts.mag
	for _, child in mag.children do
		if not table.find(parts.added, child) then ctx.hide(child) end
	end
	local function box(w, h, d, x, py, z, color, role)
		return ctx.add(mag, V(w, h, d), V(x, py, z), color, role)
	end
	box(.074, .17, .16, 0, -.015, 0, BLACK, "metal")
	for _, side in { -1, 1 } do
		for _, z in { -.048, .048 } do
			box(.006, .15, .022, side * .039, -.015, z, IRON, "accent")
		end
		box(.004, .022, .06, side * .039, -.04, 0, YELLOW, "shell")
	end
	box(.084, .02, .17, 0, -.108, 0, IRON, "accent")
	parts.mag_size_block = V(.09, .2, .17)
	-- приклад с вырезами, щекой, тяжёлым затыльником и задней опорой
	t.put(.066, .092, .08, 0, 0, .22, BLACK, "mod")
	t.put(.092, .12, .21, 0, -.012, .355, CARBON, "metal")
	for i = 0, 2 do
		t.put(.096, .056, .028, 0, -.02, .3 + i * .054, HOLE, "accent")
	end
	t.put(.07, .036, .14, 0, .064, .345, RUBBER, "mod")
	t.put(.1, .17, .045, 0, -.026, .48, BLACK, "mod")
	t.put(.11, .184, .028, 0, -.026, .515, RUBBER, "mod")
	t.put(.022, .086, .022, 0, -.148, .45, IRON, "metal")
	t.put(.05, .014, .05, 0, -.196, .45, IRON, "accent")

	return { muzzle = V(0, y, tip - .003) }
end

-- Long Hunter: длинный ствол с полным подствольником, вентилируемой планкой и прорезями
local function hunter(ctx)
	local t = tools(ctx)
	local y = .069
	t.strip(-.1)
	local tip = -.622
	t.round(.058, .058, .52, y, -.36, STEEL, "metal")
	t.put(.046, .036, .47, 0, .028, -.34, IRON, "metal")
	t.put(.05, .012, .24, 0, .006, -.24, WALNUT, "wood")
	t.put(.054, .03, .18, 0, .014, -.24, WALNUT, "wood")
	t.put(.028, .012, .5, 0, .108, -.35, BLACK, "mod")
	for i = 0, 5 do
		t.put(.018, .012, .024, 0, .097, -.13 - i * .088, BLACK, "mod")
	end
	t.post(.139, .112, -.59)
	for i = 0, 2 do
		t.put(.064, .012, .012, 0, y + .016, -.51 - i * .026, HOLE, "accent")
	end
	for _, z in { -.13, -.44 } do
		t.round(.064, .064, .014, y, z, BRONZE, "accent")
		t.put(.05, .052, .016, 0, .036, z, BRONZE, "accent")
	end
	t.round(.07, .07, .026, y, tip + .014, BLACK, "mod")
	t.put(.034, .034, .004, 0, y, tip + .001, HOLE, "accent")

	return { muzzle = V(0, y, tip - .003) }
end

-- .45 Chicago: ствол в рёбрах, компенсатор, деревянные приклад и вертикальная рукоять
local function chicago(ctx)
	local t = tools(ctx)
	local y = .02
	t.strip(-.155)
	t.strip_stock()
	local tip = -.515
	t.put(.032, .032, .325, 0, y, -.3025, IRON, "metal")
	for i = 0, 7 do
		t.round(.068, .068, .009, y, -.182 - i * .022, CARBON, "accent")
	end
	t.put(.052, .064, .08, 0, y + .006, tip + .04, BLACK, "mod")
	for i = 0, 2 do
		t.put(.038, .008, .01, 0, y + .037, tip + .024 + i * .02, HOLE, "accent")
	end
	t.put(.028, .028, .004, 0, y, tip + .001, HOLE, "accent")
	t.post(.142, .056, -.45)
	t.put(.024, .022, .032, 0, .11, -.06, STEEL, "accent")
	-- вертикальная деревянная рукоять
	t.put(.044, .02, .072, 0, -.004, -.245, BLACK, "mod")
	t.put(.046, .11, .048, 0, -.068, -.245, WALNUT, "wood")
	for i = 0, 2 do
		t.put(.05, .008, .052, 0, -.042 - i * .028, -.245, WALNUT_DARK, "accent")
	end
	t.put(.05, .012, .052, 0, -.128, -.245, IRON, "accent")
	-- деревянный приклад
	t.put(.06, .066, .08, 0, -.002, .2, WALNUT, "wood")
	t.strut(0, -.008, .22, -.062, .4, .054, .072, WALNUT, "wood")
	t.put(.062, .15, .07, 0, -.064, .41, WALNUT, "wood")
	t.put(.068, .158, .016, 0, -.064, .452, IRON, "accent")
	t.put(.064, .014, .07, 0, .016, .41, WALNUT_DARK, "accent")

	return {
		muzzle = V(0, y, tip - .003),
		left = V(0, -.075, -.245),
		left_style = { "grip", .019, -.02 },
	}
end

-- Riot: бронекожух, фонарь и баллистический щит, который раскрывается в прицеливании
local function riot(ctx)
	local t, parts = tools(ctx), ctx.parts
	for _, side in { -1, 1 } do
		t.put(.014, .096, .17, side * .056, .014, -.17, CARBON, "metal")
		t.put(.008, .018, .13, side * .064, .03, -.17, SAND, "accent")
		for i = 0, 2 do
			t.put(.01, .014, .014, side * .064, -.018, -.115 - i * .055, BRONZE, "accent")
		end
	end
	local tip = -.35
	t.round(.076, .076, .062, .033, tip + .032, BLACK, "accent")
	t.put(.082, .02, .016, 0, .033, tip + .032, HOLE, "accent")
	t.put(.032, .032, .004, 0, .033, tip + .001, HOLE, "accent")
	-- фонарь справа
	t.put(.04, .04, .08, .086, .016, -.23, BLACK, "mod")
	t.put(.048, .048, .018, .086, .016, -.272, IRON, "accent")
	neon(ctx, parts.node, .03, .03, .006, .086, .016, -.283, C(1, .96, .8))
	t.put(.02, .02, .04, .066, .016, -.22, IRON, "metal")
	-- кронштейн щита
	t.put(.018, .05, .07, -.068, -.022, -.215, IRON, "metal")
	t.put(.05, .018, .018, -.096, -.034, -.23, STEEL, "accent")

	local guard = Node.new(parts.node)
	guard.cf = CFrame.new(-.04, -.06, -.46)
	local function plate(w, h, d, x, y, z, color)
		return ctx.add(guard, V(w, h, d), V(x, y, z), color, "guard")
	end
	local pane = plate(.48, .3, .008, 0, .11, 0, C(.55, .75, .9))
	pane.material, pane.alpha = Enum.Material.Neon, .86
	plate(.48, .22, .016, 0, -.15, 0, CARBON)
	for _, side in { -1, 1 } do
		plate(.024, .55, .028, side * .25, 0, 0, BLACK)
		for _, py in { -.23, -.07, .23 } do
			plate(.012, .012, .008, side * .25, py, .018, STEEL)
		end
		local lamp = plate(.05, .016, .012, side * .2, .282, 0, if side < 0 then C(1, .2, .15) else C(.2, .45, 1))
		lamp.material = Enum.Material.Neon
	end
	-- рука щита идёт назад к кронштейну
	plate(.022, .022, .24, -.07, .025, .115, IRON)
	plate(.04, .04, .018, -.07, .025, .012, BLACK)
	plate(.52, .024, .028, 0, .265, 0, BLACK)
	plate(.52, .024, .028, 0, -.265, 0, BLACK)
	plate(.5, .026, .028, 0, -.04, 0, SAND)
	for i = -1, 1 do
		plate(.026, .16, .006, i * .13, -.155, .011, SAND).cf *= rotZ(.6)
	end
	guard.visible = false
	-- сама группа не блок: снимается отдельно, после своих блоков
	parts.rig = guard

	return {
		muzzle = V(0, .033, tip - .003),
		crown = { seat = -.345, y = .033, bore = .046, cut = -.335 },
		guard = guard,
	}
end

-- Quad: четыре ствола одним залпом
local function quad(ctx)
	local parts = ctx.parts
	local barrels, shells = parts.barrels, parts.shells
	-- родное цевьё и пояс уступают место нижней паре
	for _, child in barrels.children do
		if child.size and not table.find(parts.added, child) then
			local p = child.cf.Position
			if (p.Y < .03 and p.Z > -.27) or (p.Z < -.47 and p.Z > -.5 and child.size.X > .09) then ctx.hide(child) end
		end
	end
	local function put(w, h, d, x, y, z, color, role)
		return ctx.add(barrels, V(w, h, d), V(x, y, z), color, role)
	end
	for _, x in { -.025, .025 } do
		for _, z in { -.485, -.455, -.321 } do
			put(.049, .049, .015, x, .012, z, BLACK, "mod")
		end
		put(.044, .044, .54, x, .012, -.27, STEEL, "metal")
		put(.052, .052, .022, x, .012, -.53, GOLD, "accent")
		put(.028, .028, .004, x, .012, -.543, HOLE, "accent")
		put(.03, .03, .008, x, .012, .002, BRASS, "shell")
	end
	put(.11, .112, .024, 0, .035, -.486, BLACK, "mod")
	put(.116, .014, .03, 0, .035, -.486, GOLD, "accent")
	put(.1, .046, .22, 0, -.032, -.17, WALNUT, "wood")
	for i = 0, 4 do
		put(.104, .022, .009, 0, -.032, -.236 + i * .033, WALNUT_DARK, "accent")
	end
	put(.102, .012, .19, 0, -.059, -.17, BLACK, "mod")
	for _, side in { -1, 1 } do
		put(.006, .09, .024, side * .052, .03, -.06, IRON, "accent")
		ctx.add(shells, V(.038, .038, .085), V(side * .025, -.046, 0), RED, "shell")
		ctx.add(shells, V(.042, .042, .022), V(side * .025, -.046, .05), BRASS, "shell")
	end

	return {
		muzzle = V(0, 0, -.583),
		left = V(0, -.116, -.19),
	}
end

-- FRAG-12: толстый дульный стакан под гранаты и короб с жёлтыми снарядами
local function frag(ctx)
	local t, parts = tools(ctx), ctx.parts
	local y = .028
	local tip = -.721
	t.round(.102, .102, .2, y, -.6, OLIVE, "metal")
	t.round(.112, .112, .024, y, -.515, BLACK, "mod")
	for _, z in { -.575, -.625 } do
		t.round(.108, .108, .02, y, z, YELLOW, "accent")
	end
	t.round(.122, .122, .042, y, tip + .022, BLACK, "mod")
	t.put(.07, .07, .006, 0, y, tip + .003, HOLE, "accent")
	-- предупреждающие полосы на коробке
	for _, side in { -1, 1 } do
		t.put(.004, .038, .15, side * .064, .012, .02, YELLOW, "shell")
		for i = 0, 3 do
			t.put(.006, .044, .012, side * .065, .012, -.034 + i * .036, BLACK, "mod").cf *= rotX(.6)
		end
	end
	local mag = parts.mag
	for _, child in mag.children do
		if not table.find(parts.added, child) then ctx.hide(child) end
	end
	local function box(w, h, d, x, py, z, color, role)
		return ctx.add(mag, V(w, h, d), V(x, py, z), color, role)
	end
	box(.066, .21, .11, 0, 0, -.005, BLACK, "metal")
	box(.072, .022, .12, 0, .098, -.005, IRON, "accent")
	box(.078, .02, .122, 0, -.112, -.005, OLIVE, "accent")
	for _, side in { -1, 1 } do
		box(.004, .17, .052, side * .034, -.008, -.005, HOLE, "accent")
		for i = 0, 3 do
			box(.005, .026, .04, side * .036, .05 - i * .042, -.005, YELLOW, "shell")
			box(.006, .026, .012, side * .036, .05 - i * .042, -.03, BRASS, "shell")
		end
	end
	parts.mag_size_block = V(.09, .22, .13)

	return { muzzle = V(0, y, tip - .003) }
end

-- Boom: заряд на стреле, запас таких же стрел на луке и стабилизатор
local function boom(ctx)
	local t, parts = tools(ctx), ctx.parts
	local arrow = parts.arrow
	local function tipped(w, h, d, z, color)
		return ctx.add(arrow, V(w, h, d), V(0, 0, z), color, "shell")
	end
	-- заряд за наконечником едет вместе со стрелой
	tipped(.058, .058, .072, -.462, RED)
	tipped(.058, .058, .07, -.462, RED).cf *= rotZ(.785)
	tipped(.066, .066, .014, -.444, YELLOW)
	tipped(.066, .066, .012, -.492, BLACK)
	tipped(.036, .036, .03, -.55, IRON).cf *= rotZ(.785)
	neon(ctx, arrow, .016, .016, .016, 0, .038, -.462, C(1, .2, .1))
	-- три запасные стрелы сбоку
	for i = 0, 2 do
		local py = .105 + i * .036
		t.put(.012, .012, .34, -.05, py, -.07, SAND, "shell")
		t.put(.03, .03, .056, -.05, py, -.252, RED, "shell")
		t.put(.034, .034, .012, -.05, py, -.23, YELLOW, "shell")
		t.put(.004, .03, .046, -.05, py, .09, RED, "shell")
	end
	t.put(.026, .13, .022, -.036, .14, .02, BLACK, "mod")
	t.put(.026, .13, .022, -.036, .14, -.12, BLACK, "mod")
	-- стабилизатор с грузом
	t.put(.018, .018, .26, 0, -.095, -.15, CARBON, "metal")
	t.put(.046, .046, .052, 0, -.095, -.295, BLACK, "mod")
	t.put(.052, .052, .014, 0, -.095, -.285, BRONZE, "accent")
	for _, side in { -1, 1 } do
		t.put(.052, .03, .05, 0, .2 * side, .034, RED, "accent")
		t.put(.056, .01, .054, 0, .226 * side, .04, YELLOW, "accent")
	end

	return { muzzle = V(.026, 0, -.493) }
end

-- Repeater: боковой короб с болтами, взводящая рукоять и второе плечо снизу
local function repeater(ctx)
	local t = tools(ctx)
	t.put(.056, .1, .2, -.082, .032, -.08, CARBON, "metal")
	t.put(.062, .016, .21, -.082, .09, -.08, IRON, "accent")
	t.put(.062, .016, .21, -.082, -.026, -.08, IRON, "accent")
	t.put(.004, .062, .16, -.112, .032, -.08, HOLE, "accent")
	for i = 0, 2 do
		local py = .012 + i * .022
		t.put(.008, .01, .15, -.115, py, -.08, SAND, "shell")
		t.put(.012, .014, .024, -.115, py, -.15, STEEL, "shell")
		t.put(.01, .018, .02, -.115, py, -.012, RED, "shell")
	end
	t.put(.03, .03, .05, -.048, .03, -.08, BLACK, "mod")
	-- рычаг и колесо взвода справа
	t.put(.03, .064, .064, .046, .004, .07, IRON, "accent")
	t.put(.032, .046, .046, .048, .004, .07, BLACK, "mod").cf *= rotX(.785)
	t.strut(.068, .004, .07, -.07, .115, .012, .018, STEEL, "metal")
	t.put(.046, .022, .022, .082, -.074, .117, RUBBER, "mod")
	-- нижние плечи с тетивой
	t.put(.07, .03, .05, 0, -.052, -.27, BLACK, "mod")
	for _, side in { -1, 1 } do
		local limb = t.put(.16, .022, .034, side * .105, -.054, -.25, IRON, "metal")
		limb.cf *= CFrame.Angles(0, -side * .35, 0)
		t.put(.022, .032, .042, side * .182, -.054, -.221, BRONZE, "accent")
		local cord = t.put(.19, .006, .006, side * .091, -.054, -.2, SAND, "shell")
		cord.cf *= CFrame.Angles(0, side * .2, 0)
	end

	return {}
end

-- Odachi: тот же изгиб клинка, но в полтора раза длиннее, долгая рукоять с кистью
local function odachi(ctx)
	local t, parts = tools(ctx), ctx.parts
	local function curve(k)
		return V(0, .072 * k * k, -.129 - .727 * k)
	end
	-- родное остриё уступает место продолжению
	for _, child in parts.node.children do
		if child.size and not table.find(parts.added, child) and child.cf.Position.Z < curve(10 / 12).Z then
			ctx.hide(child)
		end
	end
	for i = 11, 18 do
		local a, b = curve((i - 1) / 12), curve(i / 12)
		local width = if i == 18 then .014 elseif i == 17 then .028 else .04 - .0004 * i
		local length = (b - a).Magnitude
		local pose = CFrame.lookAt((a + b) * .5, b)
		local function layer(w, h, d, drop, color, role)
			local block = t.put(w, h, d, 0, 0, 0, color, role)
			block.cf = pose * CFrame.new(0, -width * drop, 0)
			return block
		end
		layer(.012, width, length, 0, C(.08, .035, .055), "mod")
		layer(.014, width * .25, length, .12, C(.48, .012, .037), "accent")
		layer(.01, .004, length + .0002, .5, C(1, .018, .036), "glass").material = Enum.Material.Neon
	end
	-- длинная рукоять
	t.put(.032, .042, .16, 0, 0, .27, BLACK, "mod")
	for i = 0, 5 do
		local wrap = t.put(.038, .048, .012, 0, 0, .21 + i * .026, RED, "accent")
		wrap.cf *= rotX(if i % 2 == 0 then .45 else -.45)
	end
	t.put(.048, .056, .028, 0, 0, .362, GOLD, "accent")
	t.put(.01, .07, .01, 0, -.052, .372, RED, "accent")
	t.put(.026, .06, .026, 0, -.112, .372, RED, "accent")

	local tip = curve(1.5)
	return { tip = tip, muzzle = tip }
end

-- Pulse: вместо рельс короткий излучатель с рёбрами и светящимися кольцами, батарея снизу
local function pulse(ctx)
	local t, parts = tools(ctx), ctx.parts
	local y = .017
	t.strip(-.165)
	local tip = -.635
	t.round(.108, .108, .22, y, -.27, CARBON, "metal")
	for i = 0, 5 do
		t.round(.132, .132, .012, y, -.19 - i * .034, IRON, "accent")
	end
	t.put(.03, .03, .24, 0, y, -.49, STEEL, "metal")
	for i, wide in { .11, .094, .078 } do
		local z = -.41 - (i - 1) * .07
		t.round(wide, wide, .022, y, z, BLACK, "mod")
		neon(ctx, parts.node, wide * .62, wide * .62, .016, 0, y, z - .028, VIOLET)
	end
	t.round(.066, .066, .03, y, tip + .022, BLACK, "mod")
	neon(ctx, parts.node, .03, .03, .008, 0, y, tip + .004, VIOLET)
	for _, side in { -1, 1 } do
		neon(ctx, parts.node, .006, .012, .17, side * .056, y, -.27, VIOLET)
		t.put(.016, .016, .34, side * .048, y - .06, -.32, BLACK, "mod")
	end
	t.put(.02, .06, .03, 0, .075, -.3, BLACK, "mod")
	t.post(.115, .09, -.3)
	local mag = parts.mag
	for _, child in mag.children do
		if not table.find(parts.added, child) then ctx.hide(child) end
	end
	local function cell(w, h, d, x, py, z, color, role)
		return ctx.add(mag, V(w, h, d), V(x, py, z), color, role)
	end
	cell(.082, .11, .12, 0, -.01, 0, BLACK, "metal")
	cell(.09, .018, .13, 0, -.07, 0, IRON, "accent")
	for _, side in { -1, 1 } do
		for i = -1, 1 do
			neon(ctx, mag, .004, .07, .022, side * .043, -.01, i * .034, VIOLET)
		end
	end
	parts.mag_size_block = V(.1, .14, .14)

	return { muzzle = V(0, y, tip - .003) }
end

-- Lance: длинная тонкая труба с соплом, подпоркой и вторым баллоном
local function lance(ctx)
	local t, parts = tools(ctx), ctx.parts
	local y = .022
	t.strip(-.36)
	local tip = -.965
	t.put(.032, .032, .55, 0, y, -.66, STEEL, "metal")
	for _, z in { -.47, -.58, -.69, -.8 } do
		t.round(.058, .058, .022, y, z, IRON, "accent")
	end
	t.round(.07, .07, .16, y, -.47, CARBON, "mod")
	for i = 0, 2 do
		t.put(.074, .03, .016, 0, y, -.43 - i * .04, HOLE, "accent")
	end
	t.put(.014, .014, .34, 0, -.028, -.58, BLACK, "mod")
	for _, z in { -.47, -.69 } do
		t.put(.018, .04, .018, 0, -.014, z, IRON, "metal")
	end
	-- сопло с воронкой
	t.round(.05, .05, .05, y, -.88, BLACK, "mod")
	t.round(.072, .072, .042, y, -.92, BRONZE, "accent")
	t.round(.094, .094, .026, y, tip + .013, BLACK, "mod")
	t.put(.05, .05, .004, 0, y, tip + .001, HOLE, "accent")
	-- запальник
	t.put(.012, .012, .12, 0, -.03, -.9, IRON, "metal")
	t.put(.012, .042, .012, 0, -.01, -.86, IRON, "metal")
	local pilot = neon(ctx, parts.node, .02, .026, .02, 0, -.018, -.952, C(.3, .7, 1))
	-- второй баллон и манометр висят слева: сверху они закрыли бы прицел
	t.put(.062, .044, .24, -.09, .03, .07, RED, "accent")
	t.put(.044, .062, .239, -.09, .03, .07, RED, "accent")
	for _, z in { -.065, .205 } do
		t.put(.04, .04, .03, -.09, .03, z, IRON, "metal")
	end
	for _, z in { 0, .14 } do
		t.put(.07, .07, .018, -.088, .03, z, BLACK, "mod")
	end
	t.put(.016, .05, .05, -.09, .084, .02, STEEL, "accent")
	t.put(.006, .036, .036, -.1, .084, .02, C(.93, .94, .9), "shell")

	return { muzzle = V(0, y, tip - .003), pilot = pilot }
end

local BUILD = { marksman = marksman, badger = badger, rpk = rpk, slug = slug, carbine = carbine, draco = draco,
	hyper = hyper, obrez = obrez, fifty = fifty, hunter = hunter, chicago = chicago, riot = riot, quad = quad,
	frag = frag, boom = boom, repeater = repeater, odachi = odachi, pulse = pulse, lance = lance }

-- Строит конверсию и говорит, где у ствола теперь дуло, цевьё и рука
function Kits.build(kit: string, ctx)
	local build = BUILD[kit]
	return if build then build(ctx) else {}
end

return Kits
