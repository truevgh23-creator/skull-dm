-- Модели конверсий (по мотивам стволов из Bad Business): снимают родной перед и приклад и строят новые.
-- Числа конверсий лежат в Mods. Координаты ствола, дуло смотрит в -Z
local Mathx = require(script.Parent.Mathx)
local Node = require(script.Parent.Node)
local V, C = Vector3.new, Color3.new
local rotX, rotY, rotZ = Mathx.rotX, Mathx.rotY, Mathx.rotZ

local BLACK, RUBBER = C(.08, .085, .095), C(.1, .09, .09)
local IRON, CARBON = C(.255, .275, .29), C(.145, .16, .18)
local SAND, WALNUT, WALNUT_DARK = C(.68, .57, .405), C(.42, .255, .155), C(.33, .19, .12)
local BRONZE, BRASS = C(.47, .385, .27), C(.85, .66, .26)
local HOLE, RED = C(.01, .01, .01), C(.78, .12, .09)
local STEEL, GOLD = C(.42, .45, .5), C(.93, .68, .2)
local YELLOW, VIOLET = C(.94, .73, .12), C(.74, .38, 1)

-- светящийся блок: скин его не перекрашивает
local function neon(ctx, holder, w, h, d, x, y, z, color)
	local block = ctx.add(holder, V(w, h, d), V(x, y, z), color, "glass")
	block.material = Enum.Material.Neon
	return block
end

-- Assault Rifle: где начинается новый перед, ось ствола, родная мушка и концы приклада
local RIFLE = { front = -.2, y = .03, post = .105, back = .2, rear = .49 }

local Kits = {}
-- где на щите рукоять (в координатах самого щита)
Kits.OFFHAND = V(-.17, -.04, .2)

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
	-- ось барабана смотрит вдоль ствола, как у AA-12: x внутри барабана это «вперёд»
	local frame = CFrame.new(0, cy, cz) * rotY(math.pi / 2)
	local function face(w, h, d, x, color, role, inner)
		local part = block(w, h, d, 0, cy, cz, color, role)
		part.cf = frame * CFrame.new(x, 0, 0) * (inner or CFrame.identity)
		return part
	end
	-- круглый слой из нескольких повёрнутых брусков: 6 дают двенадцать граней, 4 дают восемь
	local function disc(x, thick, across, color, role, turns)
		local side = across * math.tan(math.pi / (turns * 2))
		for i = 0, turns - 1 do
			face(thick - i * .0003, across, side, x, color, role, rotX(i * math.pi / turns))
		end
	end
	disc(0, .08, .212, CARBON, "metal", 6)
	for _, side in { -1, 1 } do
		disc(side * .041, .012, .222, IRON, "accent", 6)
		disc(side * .045, .008, .172, BLACK, "mod", 6)
		-- штампованные рёбра от центра к краю
		for i = 0, 8 do
			face(.006, .036, .012, side * .05, IRON, "metal", rotX(i * math.pi * 2 / 9) * CFrame.new(0, .062, 0))
		end
		disc(side * .049, .008, .082, IRON, "metal", 4)
		disc(side * .054, .008, .038, BLACK, "mod", 4)
		-- ключ взвода пружины
		face(.008, .016, .064, side * .06, STEEL, "accent", rotX(-.6))
	end
	-- горловина уходит в приёмник
	block(.05, .08, .078, 0, -.004, -.002, IRON, "metal")
	block(.058, .012, .086, 0, -.028, -.006, BLACK, "mod")
	block(.054, .03, .094, 0, -.04, -.014, CARBON, "metal").cf *= rotX(.22)
	parts.mag_size_block = V(.23, .25, .12)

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

-- Long Hunter: большая стальная пушка одинарного действия: длинный круглый ствол с шомполом,
-- гладкий барабан, открытый курок и белая рукоять «птичья голова». Родной револьвер убирается целиком.
-- Рисуется в крупном масштабе и в конце ужимается к ладони, чтобы не смотрелся бревном
local function hunter(ctx)
	local t, parts = tools(ctx), ctx.parts
	local y = .069
	local STAIN, SHADE, ROUND = C(.67, .69, .71), C(.43, .455, .48), C(.58, .6, .625)
	local IVORY = C(.91, .885, .8)
	local K = .78
	local pivot = V(0, parts.right_rest.Y, parts.right_rest.Z)
	local function fit(at) return pivot + (at - pivot) * K end
	for _, holder in { parts.node, parts.cylinder } do
		for _, child in holder.children do
			if child.size and child.role ~= "hand" and not table.find(parts.added, child) then ctx.hide(child) end
		end
	end
	local function tilted(w, h, d, py, z, angle, color, role)
		local block = t.put(w, h, d, 0, py, z, color, role)
		block.cf *= rotX(angle)
		return block
	end

	-- ствол: восьмигранник и брусок под углом читаются круглыми
	local tip, back = -.63, -.115
	local mid, length = (tip + back) / 2, back - tip
	t.round(.052, .052, length, y, mid, ROUND, "metal")
	t.put(.037, .037, length - .0006, 0, y, mid, ROUND, "metal").cf *= rotZ(math.pi / 4)
	t.put(.012, .002, length - .02, 0, y + .0265, mid, STAIN, "metal")
	t.round(.047, .047, .005, y, tip + .002, SHADE, "accent")
	t.put(.026, .026, .004, 0, y, tip + .001, HOLE, "accent")
	-- строчка гравировки короткими штрихами, без названий
	for _, side in { -1, 1 } do
		for i, dash in { .03, .012, .022, .016, .028 } do
			t.put(.002, .005, dash, side * .0262, y + .005, -.46 + i * .032, SHADE, "accent")
		end
	end
	-- мушка: ступенчатый скат, высокий край у дула
	t.put(.024, .01, .095, 0, .098, tip + .053, BLACK, "mod")
	t.put(.014, .014, .064, 0, .109, tip + .043, BLACK, "mod")
	t.put(.011, .012, .036, 0, .121, tip + .032, BLACK, "mod")
	t.put(.008, .014, .016, 0, .132, tip + .023, BLACK, "mod")
	tilted(.007, .006, .056, .121, tip + .057, .45, BLACK, "mod")
	-- шомпол под стволом с головкой на конце
	t.round(.019, .019, .27, .022, -.245, STAIN, "metal")
	t.round(.029, .029, .028, .022, -.376, STAIN, "metal")
	t.put(.011, .034, .016, 0, .037, -.345, ROUND, "mod")
	t.round(.03, .03, .024, .025, -.136, SHADE, "mod")
	t.put(.013, .006, .2, 0, .011, -.25, SHADE, "accent")

	-- рамка: передняя стенка, перемычки над и под барабаном, щиток за ним
	t.put(.062, .128, .03, 0, .056, -.108, STAIN, "metal")
	t.put(.05, .022, .205, 0, .112, -.0125, STAIN, "metal")
	t.put(.056, .042, .175, 0, -.04, -.032, STAIN, "metal")
	t.put(.074, .09, .034, 0, .042, .061, STAIN, "metal")
	t.put(.056, .116, .033, 0, .046, .062, STAIN, "metal")
	for _, side in { -1, 1 } do
		for i, dash in { .012, .02, .008, .024, .014 } do
			t.put(.002, .007, dash, side * .029, -.037, -.105 + i * .022, SHADE, "accent")
		end
		t.put(.006, .013, .013, side * .031, -.032, .03, SHADE, "accent")
		t.put(.004, .012, .012, side * .037, .012, .06, SHADE, "accent")
	end
	-- регулируемый целик
	t.put(.042, .01, .046, 0, .127, .064, BLACK, "mod")
	for _, side in { -1, 1 } do
		t.put(.01, .012, .016, side * .013, .137, .074, BLACK, "mod")
	end
	t.put(.018, .003, .012, 0, .1335, .074, BLACK, "mod")
	t.put(.004, .007, .007, .022, .128, .056, SHADE, "accent")
	-- курок: стойка и загнутая назад спица
	tilted(.019, .05, .032, .089, .087, .5, STAIN, "metal")
	tilted(.019, .03, .022, .109, .101, .85, STAIN, "metal")
	tilted(.022, .011, .042, .117, .124, -.2, STAIN, "metal")
	for i = 0, 2 do
		t.put(.024, .003, .005, 0, .123 + i * .0022, .124 + i * .01, SHADE, "accent")
	end
	-- округлая спусковая скоба и крючок
	t.put(.018, .01, .078, 0, -.108, .002, STAIN, "metal")
	t.put(.018, .036, .01, 0, -.076, -.059, STAIN, "metal")
	tilted(.0175, .027, .01, -.099, -.049, -.75, STAIN, "metal")
	tilted(.0175, .027, .01, -.099, .049, .75, STAIN, "metal")
	tilted(.018, .04, .01, -.074, .061, .25, STAIN, "metal")
	tilted(.01, .028, .012, -.069, .006, -.05, SHADE, "accent")
	tilted(.01, .026, .011, -.089, .003, .55, SHADE, "accent")

	-- белая рукоять «птичья голова»: контур задан точками { y, z }. Кромки идут ровно по нему,
	-- внутри заполнение, поэтому сбоку получается плавная дуга без ступенек
	local front = { { -.028, .05 }, { -.062, .067 }, { -.096, .079 }, { -.128, .089 }, { -.157, .099 }, { -.183, .11 } }
	local butt = { { -.183, .11 }, { -.192, .122 }, { -.194, .15 }, { -.186, .176 }, { -.172, .187 } }
	local back = { { -.028, .102 }, { -.058, .121 }, { -.091, .135 }, { -.123, .149 }, { -.151, .167 }, { -.172, .187 } }
	local wide, thick, drawn = .054, .015, 0
	-- плоская накладка от точки a к точке b; inward: с какой стороны от кромки тело рукояти
	local function slab(a, b, depth, inward, color, role)
		local dy, dz = a[1] - b[1], a[2] - b[2]
		local angle = math.atan2(dz, dy)
		drawn += 1
		local piece = t.put(wide - drawn * .00008, math.sqrt(dy * dy + dz * dz) + .003, depth,
			0, (a[1] + b[1]) / 2 - math.sin(angle) * inward * depth / 2,
			(a[2] + b[2]) / 2 + math.cos(angle) * inward * depth / 2, color or IVORY, role or "wood")
		piece.cf *= rotX(angle)
	end
	-- стальной хвост рамки: спускается от щитка ровно к началу белой кости
	local tang = { { .064, .076 }, { .036, .09 }, { .006, .097 }, { -.028, .102 } }
	for i = 1, #tang - 1 do slab(tang[i], tang[i + 1], thick, -1, STAIN, "metal") end
	slab({ .05, .064 }, { -.027, .076 }, .05, 0, STAIN, "metal")
	for i = 1, #front - 1 do slab(front[i], front[i + 1], thick, 1) end
	for i = 1, #back - 1 do slab(back[i], back[i + 1], thick, -1) end
	for i = 1, #butt - 1 do slab(butt[i], butt[i + 1], thick, 1) end
	local core = { { -.028, .076, .04 }, { -.06, .094, .044 }, { -.093, .107, .046 },
		{ -.125, .119, .048 }, { -.154, .133, .056 }, { -.174, .146, .056 }, { -.172, .17, .022 } }
	for i = 1, #core - 1 do
		slab(core[i], core[i + 1], core[i + 1][3], 0)
	end
	-- стальная кромка на стыке кости и рамки
	t.put(wide + .0015, .008, .056, 0, -.028, .076, STAIN, "metal")
	t.put(wide + .004, .015, .015, 0, -.096, .108, BRASS, "accent").primitive = Enum.PartType.Cylinder

	-- тёмный зазор вокруг барабана, чтобы окно рамки читалось
	t.put(.03, .003, .15, 0, .1005, -.028, HOLE, "accent")
	t.put(.03, .003, .15, 0, -.019, -.028, HOLE, "accent")
	t.put(.036, .118, .002, 0, .041, -.0925, HOLE, "accent")

	-- гладкий барабан живёт в родной группе: откидывается и крутится на перезарядке
	local drum = parts.cylinder
	local function chamber(w, h, d, x, py, z, color, role)
		return ctx.add(drum, V(w, h, d), V(x, py, z), color, role)
	end
	for i = 0, 4 do
		local spin = rotZ(i * math.pi * .4)
		chamber(.118 - i * .0003, .0383, .124 - i * .0003, 0, 0, 0, ROUND, "metal").cf *= spin
		local at = spin * V(0, .033, 0)
		chamber(.026, .026, .006, at.X, at.Y, .065, BRASS, "shell")
		chamber(.024, .024, .004, at.X, at.Y, -.065, HOLE, "accent")
		local notch = chamber(.01, .004, .02, 0, 0, 0, SHADE, "accent")
		notch.cf = spin * CFrame.new(0, .0592, .03)
		local band = chamber(.044, .002, .008, 0, 0, 0, STAIN, "metal")
		band.cf = spin * CFrame.new(0, .0596, -.046)
	end

	-- всё, что нарисовано выше, ужимается к ладони; блоки барабана заданы от его оси
	for _, block in parts.added do
		local at = block.cf.Position
		block.size *= K
		block.cf = block.cf.Rotation + (if block.parent == drum then at * K else fit(at))
	end
	local grip, side = fit(V(0, -.096, .105)), V(.03 * K, 0, 0)
	return {
		muzzle = fit(V(0, y, tip - .003)),
		cylinderAt = fit(parts.cylinderAt),
		loader = V(K, K, K),
		-- целик, оптика, чехол рукояти и лазер садятся на уменьшенную модель
		iron = fit(V(0, .139, .13)),
		top = fit(V(0, .123, -.012)),
		sight_size = .66,
		wrap = { grip.Y, grip.Z, .058 * K, .06 * K, -.34 },
		laser = V(0, -.03, -.17),
		volt = {
			{ V(.003, .008, .24), fit(V(0, y - .012, -.3)) + side },
			{ V(.003, .008, .24), fit(V(0, y - .012, -.3)) - side },
		},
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

	-- щит не часть ствола: его держит левая рука, место ему задаёт поза (Stance.offhand)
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
	-- рукоять позади полотна на двух прутках: за неё и берётся левая.
	-- Прутки отдельной группой: при длинном дуле щит уезжает вперёд, и они тянутся за ним
	local grip = Kits.OFFHAND
	local arm = Node.new(guard)
	local function rod(w, h, d, x, y, z, color)
		ctx.add(arm, V(w, h, d), V(x, y, z), color, "guard")
	end
	rod(.032, .15, .032, grip.X, grip.Y, grip.Z, RUBBER)
	for _, side in { -1, 1 } do
		rod(.018, .018, grip.Z, grip.X, grip.Y + side * .082, grip.Z / 2, IRON)
		plate(.05, .036, .012, grip.X, grip.Y + side * .082, .018, BLACK)
	end
	plate(.52, .024, .028, 0, .265, 0, BLACK)
	plate(.52, .024, .028, 0, -.265, 0, BLACK)
	plate(.5, .026, .028, 0, -.04, 0, SAND)
	for i = -1, 1 do
		plate(.026, .16, .006, i * .13, -.155, .011, SAND).cf *= rotZ(.6)
	end
	guard.visible = false
	-- щит не отодвигает ствол от тела и не входит в расчёт его габаритов
	guard.loose = true
	guard.pane, guard.arm = pane, arm
	-- сама группа не блок: снимается отдельно, после своих блоков
	parts.rig = guard

	return {
		muzzle = V(0, .033, tip - .003),
		crown = { seat = -.345, y = .033, bore = .046, cut = -.335 },
		offhand = guard,
		left_style = { "grip", .017, -.022 },
	}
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

local BUILD = { marksman = marksman, badger = badger, rpk = rpk, slug = slug, carbine = carbine, draco = draco,
	obrez = obrez, fifty = fifty, hunter = hunter, riot = riot, odachi = odachi, pulse = pulse }

-- Строит конверсию и говорит, где у ствола теперь дуло, цевьё и рука
function Kits.build(kit: string, ctx)
	local build = BUILD[kit]
	return if build then build(ctx) else {}
end

return Kits
