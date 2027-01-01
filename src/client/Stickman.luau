-- Чувак в костюме из блоков: позы и анимации из stickman.gd
local Mathx = require(script.Parent.Mathx)
local Node = require(script.Parent.Node)
local HeadFx = require(script.Parent.HeadFx)

local V = Vector3.new
local sin, cos, max, min, floor, clamp, atan = math.sin, math.cos, math.max, math.min, math.floor, math.clamp, math.atan
local PI, TAU = math.pi, math.pi * 2
local lerp, smoothstep, move_toward = Mathx.lerp, Mathx.smoothstep, Mathx.move_toward
local rotX, rotY, rotZ, axis, normalized = Mathx.rotX, Mathx.rotY, Mathx.rotZ, Mathx.axis, Mathx.normalized

local Stickman = {}
Stickman.__index = Stickman

local C = Color3.new
Stickman.SKIN = C(0.89, 0.69, 0.53)
local JACKET = C(0.15, 0.17, 0.23)
local SLEEVE = C(0.19, 0.21, 0.28)
local PANTS = C(0.12, 0.13, 0.17)
local SHIRT = C(0.92, 0.93, 0.95)
local TIE = C(0.55, 0.07, 0.11)
local SHOE = C(0.29, 0.24, 0.21)
local BLACK = C(0.05, 0.05, 0.06)
local HAIR = C(0.2, 0.13, 0.09)

local GROUND = -0.95
local THIGH = 0.5
local SHIN = 0.54
local LEG = THIGH + SHIN
local UPPER_ARM = 0.28
local FOREARM = 0.3
local SHOULDER_X = 0.215
-- насколько все блоки туловища шире и толще: скины надеты на них и растут вместе
local WIDE = V(1.2, 1.0, 1.22)
local HEAD_WIDE = V(1.08, 1.02, 1.08)
local SHOULDER_Y = 0.43
local CHEST_TURN = -0.5
Stickman.CHEST_TURN = CHEST_TURN
local LEAN_PIVOT = 0.83
local SLIDE_HIP = 0.23
local SLIDE_TILT = 0.81
local CROUCH_HIP = 0.42
local CROUCH_LEAN = 0.39

Stickman.RUN_STRIDE = 0.46
local RUN_STRIDE = 0.46
local SPRINT_STRIDE = 0.49
local CLIMB_TIME = 0.30
local BOUNCE = 0.021
local HIP_SWAY = 0.019
local TWIST = 0.065
local RUN_LEAN = 0.14
local SPRINT_LEAN = 0.36
local READY_LEAN = 0.08
local RUN_READY_LEAN = 0.115
-- корпус идёт за взглядом вверх и вниз, голова доворачивает остальное
Stickman.TORSO_PITCH = 0.55
local HEAD_PITCH = 0.35

local FORWARD = V(0, 0, -1)
local UP = V(0, 1, 0)
local RIGHT = V(1, 0, 0)

-- colors: { suit, sleeve, pants } для ботов
function Stickman.new(colors)
	local self = setmetatable({
		phase = 0, stride = 0, run_k = 0, recoil = 0, recoil_speed = 0, torso_turn = 0, aim_turn = 0, aim_pitch = 0, breath = 0, exertion = 0,
		idle_time = 0, calm = 1, sprint_from = 8, idle_stance = true, look = 0, look_goal = 0, carry = 0,
		-- стойка под ствол: разворот плеч и куда смотрят локти (nil: как с автоматом)
		chest_goal = CHEST_TURN, chest_turn = CHEST_TURN, poles = nil,
		look_left = 1.5, tilt = CFrame.identity, last_dir = FORWARD, on_step = nil,
		arms = {}, legs = {}, shades = {}, shade_base = {}, hair_top = {}, hair_rest = {}, extras = {}, mats = {},
		tailored = {}, bands = {}, fx = nil, fx_time = 0, fx_lift = 0, anims = {}, suit = {},
		-- для ткани, хвоста и крыльев: отлёт назад и вбок, скорость, полёт и фаза взмаха
		motion = { lift = 0, sway = 0, speed = 0, air = 0, slide = 0, extra = 0, lift_v = 0, sway_v = 0, spread = 1 },
	}, Stickman)
	local skin = Stickman.SKIN
	local jacket = colors and colors.suit or JACKET
	local sleeve = colors and colors.sleeve or SLEEVE
	local pants = colors and colors.pants or PANTS
	local mouth = C(skin.R * 0.55, skin.G * 0.55, skin.B * 0.55)
	local box = Node.box

	local root = Node.new(nil)
	self.root = root
	local upper = Node.new(root)
	self.upper = upper
	-- сюда вешаются эффекты над головой: идут за ней, но не наклоняются
	self.halo = Node.new(root)
	self.hips = {
		box(upper, V(0.39, 0.12, 0.244), V(0, -0.01, 0), pants),
		box(upper, V(0.41, 0.07, 0.266), V(0, 0.055, 0), BLACK),
		box(upper, V(0.06, 0.045, 0.01), V(0, 0.055, -0.135), SHIRT),
	}
	-- мелочи костюма агента: у своих нарядов их прячут
	local function suit(node)
		table.insert(self.suit, node)
		return node
	end
	suit(self.hips[3])
	local waist = Node.new(upper)
	self.waist = waist
	waist.scale = WIDE
	local abdomen = box(waist, V(0.31, 0.19, 0.2), V(0, 0.175, 0), jacket)
	self.abdomen = abdomen
	for _, y in { 0.13, 0.21 } do
		suit(box(waist, V(0.022, 0.022, 0.012), V(0, y, -0.103), BLACK))
	end

	local chest = Node.new(upper)
	self.chest = chest
	local torso = box(chest, V(0.37, 0.25, 0.22), V(0, 0.375, 0), jacket)
	self.torso=torso
	suit(box(chest, V(0.11, 0.17, 0.012), V(0, 0.415, -0.112), SHIRT))
	suit(box(chest, V(0.042, 0.19, 0.012), V(0, 0.39, -0.12), TIE))
	suit(box(chest, V(0.058, 0.04, 0.016), V(0, 0.478, -0.122), TIE))
	for _, side in { -1, 1 } do
		local lapel = suit(box(chest, V(0.05, 0.21, 0.014), V(0.066 * side, 0.4, -0.121), sleeve))
		lapel.cf = lapel.cf * rotZ(-0.27 * side)
		box(chest, V(0.135, 0.115, 0.17), V(SHOULDER_X * side, SHOULDER_Y + 0.012, 0), sleeve)
	end
	suit(box(chest, V(0.07, 0.016, 0.012), V(-0.115, 0.4, -0.113), SHIRT))

	local head = Node.new(upper)
	self.head = head
	head.cf = CFrame.new(0, 0.525, 0)
	head.scale = HEAD_WIDE
	box(head, V(0.11, 0.07, 0.11), V(0, -0.005, 0), skin)
	local skull = box(head, V(0.24, 0.24, 0.235), V(0, 0.12, 0), skin)
	table.insert(self.hair_top, box(head, V(0.265, 0.07, 0.26), V(0, 0.265, 0.005), HAIR))
	local quiff = box(head, V(0.235, 0.055, 0.17), V(0, 0.315, -0.035), HAIR)
	quiff.cf = quiff.cf * rotX(0.2)
	table.insert(self.hair_top, quiff)
	table.insert(self.hair_rest, box(head, V(0.265, 0.2, 0.055), V(0, 0.17, 0.122), HAIR))
	for _, side in { -1, 1 } do
		table.insert(self.hair_rest, box(head, V(0.02, 0.14, 0.15), V(0.127 * side, 0.195, 0.045), HAIR))
		table.insert(self.shades, box(head, V(0.092, 0.052, 0.012), V(0.058 * side, 0.145, -0.123), BLACK))
		table.insert(self.shades, box(head, V(0.012, 0.016, 0.15), V(0.126 * side, 0.163, -0.052), BLACK))
	end
	table.insert(self.shades, box(head, V(0.255, 0.014, 0.012), V(0, 0.168, -0.123), BLACK))
	box(head, V(0.07, 0.012, 0.004), V(0.01, 0.055, -0.118), mouth)

	for i = 1, 2 do
		self.arms[i] = {
			box(upper, V(0.152, 0.152, 1), Vector3.zero, sleeve),
			box(upper, V(0.12, 0.12, 1), Vector3.zero, sleeve),
			box(upper, V(0.128, 0.128, 1), Vector3.zero, SHIRT),
		}
		self.legs[i] = {
			box(root, V(0.21, 0.23, 1), Vector3.zero, pants),
			box(root, V(0.182, 0.2, 1), Vector3.zero, pants),
			box(root, V(0.195, 0.115, 0.31), Vector3.zero, SHOE),
			box(root, V(0.202, 0.035, 0.32), Vector3.zero, BLACK),
		}
	end
	-- Силуэт шлейфа не зависит от числа деталей скина и оружия.
	self.trailNodes = { skull, torso, abdomen, self.hips[1] }
	for i = 1, 2 do
		for j = 1, 2 do
			table.insert(self.trailNodes, self.arms[i][j])
			table.insert(self.trailNodes, self.legs[i][j])
		end
	end
	-- по исходному цвету блока запоминаем, что это за часть одежды
	local parts = { skin = skin, jacket = jacket, sleeve = sleeve, pants = pants, shirt = SHIRT, tie = TIE, shoe = SHOE, hair = HAIR, mouth = mouth }
	local function sort(node)
		for name, color in parts do
			if node.color == color then
				self.mats[name] = self.mats[name] or {}
				table.insert(self.mats[name], node)
				break
			end
		end
		for _, child in node.children do
			sort(child)
		end
	end
	sort(root)
	self:animate(0, Vector3.zero, 0)
	return self
end

-- Надевает то, что собрал Wardrobe.compose: цвета базовых блоков, вещи по слотам и эффект.
-- Ботов не трогают
function Stickman:set_spree(tier)
	if (self.spree or 0) == tier then return end
	self.spree = tier
	if self.ember then self.ember:remove() self.ember = nil end
	if tier == 0 then return end
	local glow = Node.new(self.head)
	self.ember = glow
	glow.nohit = true
	for _, side in { -1, 1 } do
		local core = Node.box(glow, V(.045 + .005*tier, .015 + .003*tier, .012), V(side*.056,.145,-.158), C(1,.018,.01))
		core.cf *= rotZ(.18 * side)
		core.material = Enum.Material.Neon
		local flare = Node.box(core, V(.06 + .021*tier,.006,.006), V(.01*side,0,-.01), C(1,.08,.04))
		flare.material = Enum.Material.Neon
		flare.alpha = .55 - .07 * min(tier, 6)
	end
end

function Stickman:wear(look)
	for _, node in self.tailored do
		node.visualGrow, node.visualShift = nil, nil
	end
	table.clear(self.tailored)
	for _, node in self.extras do
		node:remove()
	end
	table.clear(self.extras)
	table.clear(self.bands)
	table.clear(self.anims)
	for _, node in self.halo.children do
		node:destroy()
	end
	table.clear(self.halo.children)
	self.fx = nil
	local base = { skin = Stickman.SKIN, jacket = JACKET, sleeve = SLEEVE, pants = PANTS, shirt = SHIRT, tie = TIE, shoe = SHOE, hair = HAIR }
	for part, color in base do
		for _, node in self.mats[part] or {} do
			node.color = look[part] or color
		end
	end
	local skin = look.skin or Stickman.SKIN
	self.handColor = look.gloves or skin
	if self.lobbyHands then
		for _, hand in self.lobbyHands.children do
			hand.color = self.handColor
		end
	end
	for _, node in self.mats.mouth or {} do
		node.color = if look.face.solid then skin else C(skin.R * 0.55, skin.G * 0.55, skin.B * 0.55)
	end
	-- поверх балаклавы очки и маски сидят чуть дальше от лица
	local push = if look.masked then 0.012 else 0
	for i, node in self.shades do
		self.shade_base[i] = self.shade_base[i] or node.cf
		node.cf = self.shade_base[i] + V(0, 0, -push)
		node.visible = look.glasses == true
	end
	for _, node in self.suit do
		node.visible = look.suit == true
	end
	for _,leg in self.legs do leg[4].color = if look.shoes.solid then look.shoe else BLACK end
	self.hips[2].color = look.belt or BLACK
	for _, node in self.hair_top do
		node.visible = not look.hat and (not look.head or look.head.id~="demon")
	end
	for _, node in self.hair_rest do
		node.visible = not look.covers
	end

	local kit = { skin = skin, push = push }
	local from -- из какого слота вещь, блоки которой сейчас строятся
	local function finish(node, neon: boolean?, metal: boolean?)
		if neon then
			node.material = Enum.Material.Neon
		elseif metal then
			node.material = Enum.Material.Metal
			node.reflect = 0.18
		end
		node.cosmetic = true
		node.from = from
		table.insert(self.extras, node)
		return node
	end
	function kit.box(parent, size: Vector3, at: Vector3, color: Color3, opts)
		local node = finish(Node.box(parent, size, at, color, "cloth"), opts and opts.neon, opts and opts.metal)
		if opts then
			if opts.rx or opts.ry or opts.rz then
				node.cf = node.cf * CFrame.Angles(opts.rx or 0, opts.ry or 0, opts.rz or 0)
			end
			node.alpha = opts.alpha or 0
		end
		return node
	end
	-- Render dimensions only. Node:walk ignores these offsets for hit tests.
	function kit.cut(node, delta, shift)
		node.visualGrow, node.visualShift = delta, shift or Vector3.zero
		table.insert(self.tailored, node)
	end
	-- From/to are fractions of the limb measured from the hip or shoulder.
	function kit.panel(limb, w, h, x, y, fromJoint, toJoint, color, opts)
		local span, center = toJoint-fromJoint, .5-(fromJoint+toJoint)*.5
		local length = limb.size.Z
		local node = kit.box(limb, V(w,h,length*span), V(x,y,length*center), color, opts)
		node.panelSpan, node.panelCenter, node.fittedLength = span, center, length
		return node
	end
	function kit.guard(limb, size, offset, color)
		local node = kit.box(limb, size, offset + V(0,0,limb.size.Z/2-.02), color)
		node.jointOffset = offset
	end
	-- обхват руки или ноги на расстоянии z от середины: плюс к плечу и бедру
	function kit.ring(limb, w: number, h: number, length: number, z: number, color: Color3, opts)
		local node = kit.box(limb, V(w, h, length), V(0, 0, z), color, opts)
		return node
	end
	-- то, что шевелится: fn(время, движение)
	function kit.anim(fn)
		table.insert(self.anims, fn)
	end
	-- накладка на руку или ногу: тянется вместе с ней, k это доля длины
	function kit.band(limb, w: number, h: number, x: number, y: number, k: number, color: Color3, neon: boolean?, metal: boolean?)
		local node = finish(Node.box(limb, V(w, h, limb.size.Z * k), V(x, y, 0), color, "cloth"), neon, metal)
		node.bandRatio = k
		table.insert(self.bands, { node = node, limb = limb, k = k })
	end
	-- две полоски по обеим сторонам конечности
	function kit.stripes(limb, color: Color3)
		for _, side in { -1, 1 } do
			for _, y in { -0.028, 0.028 } do
				kit.band(limb, 0.008, 0.022, side * (limb.size.X / 2 + 0.002), y, 1.0, color)
			end
		end
	end
	function kit.eyes(color: Color3, neon: boolean?, w: number?)
		for _, side in { -1, 1 } do
			kit.box(self.head, V(w or 0.04, 0.022, 0.008), V(0.052 * side, 0.146, -0.121 - push), color, { neon = neon })
		end
	end
	self.pack = nil
	for _, item in look.pieces do
		from = item.slot
		if item.slot == "back" then
			-- всё, что на спине, висит в одном «рюкзаке»: в бою он поджат к лопаткам,
			-- в меню раскрыт в полный размер
			local chest = self.chest
			local pack = Node.new(chest)
			table.insert(self.extras, pack)
			self.pack, self.chest = pack, pack
			item.build(self, look, kit)
			self.chest = chest
		else
			item.build(self, look, kit)
		end
	end
	self:fold_pack()
	if look.fx then
		self.fx_lift = look.lift or 0 -- над высокой шапкой эффект выше
		self.fx = HeadFx[look.fx](self.halo)
	end
	self:animate_fx(0)
end

-- точка на спине, к которой всё поджимается, и насколько в бою
local PACK_AT, PACK_SMALL = V(0, 0.36, 0.11), 0.8

function Stickman:fold_pack()
	local pack = self.pack
	if not pack then
		return
	end
	local k = PACK_SMALL + (1 - PACK_SMALL) * self.motion.spread
	pack.scale = V(k, k, k)
	pack.cf = CFrame.new(PACK_AT * (1 - k))
end

-- крылья, хвосты, огонь и эффект над головой
function Stickman:animate_fx(delta: number)
	if not self.fx and #self.anims == 0 then
		return
	end
	self.fx_time += delta
	self:fold_pack()
	for _, move in self.anims do
		move(self.fx_time, self.motion)
	end
	if self.fx then
		self.halo.cf = CFrame.new((self.upper.cf * self.head.cf * CFrame.new(0, 0.14 + self.fx_lift, 0)).Position)
		self.fx(self.fx_time)
	end
end

-- Прицел от первого лица: своё тело не должно лезть в камеру, остаются руки и оружие
function Stickman:first_person(on: boolean, no_right_arm: boolean?, fade: number?)
	-- Render-only; never change hitboxes, costume colors or the weapon.
	local amount = if fade and fade>0 then fade else nil
	self.head.viewFade,self.halo.viewFade = amount,amount
	self.chest.viewFade,self.waist.viewFade = amount,amount
	-- у лука тянущая рука проходит прямо перед глазом: в прицеле она не нужна
	local hide = on and no_right_arm == true
	for _, node in self.arms[2] do
		node.visible = not hide
	end
	if self.bodiless == on then
		return
	end
	self.bodiless = on
	self.halo.visible = not on
	self.head.visible = not on
	self.chest.visible = not on
	self.waist.visible = not on
	for _, node in self.hips do
		node.visible = not on
	end
	for _, leg in self.legs do
		for _, node in leg do
			node.visible = not on
		end
	end
end

function Stickman:step_progress(): number
	return ((self.phase - PI * 0.5) % PI) / PI
end

function Stickman:stance_side(): number
	return if floor((self.phase - PI * 0.5) / PI) % 2 == 0 then -1 else 1
end

function Stickman:wall_point(side: number, gap: number): Vector3
	return V(side * (gap - 0.06), self.upper.cf.Position.Y + SHOULDER_Y + 0.04, -0.08)
end

local function joint(a: Vector3, b: Vector3, first: number, second: number, pole: Vector3): Vector3
	local span = b - a
	local d = span.Magnitude
	if d >= first + second then
		return a + span * first / (first + second)
	end
	local dir = span / d
	local along = (first * first - second * second + d * d) / (2 * d)
	local out = math.sqrt(max(first * first - along * along, 0))
	return a + dir * along + normalized(pole - dir * pole:Dot(dir)) * out
end

-- Растягивает брусок между двумя точками
local function stick(node, a: Vector3, b: Vector3)
	local z = a - b
	local length = z.Magnitude
	if length < 0.001 then
		return
	end
	z /= length
	local x
	if z.Y > -0.999 then
		local cross = UP:Cross(z)
		if cross.Magnitude < 1e-6 then
			x = RIGHT
		else
			x = axis(cross.Unit, math.acos(clamp(UP:Dot(z), -1, 1))):VectorToWorldSpace(RIGHT)
		end
	else
		x = RIGHT
	end
	local y = z:Cross(x)
	node.cf = CFrame.fromMatrix((a + b) / 2, x, y, z)
	node.size = V(node.size.X, node.size.Y, length + 0.04)
	-- Pads follow the elbow or knee even when the IK solver stretches a limb.
	for _, child in node.children do
		if child.panelSpan then
			local size = child.size
			local span = node.size.Z * child.panelSpan
			if math.abs(node.size.Z-child.fittedLength) > .00035 then
				child.fittedLength = node.size.Z
				child.size = V(size.X,size.Y,span)
				child.cf += V(0,0,node.size.Z*child.panelCenter-child.cf.Z)
			end
		elseif child.jointOffset then
			child.cf = CFrame.new(child.jointOffset + V(0,0,length/2))
		end
	end
end

-- Выстрел толкает тело: чем мощнее ствол, тем сильнее
function Stickman:shot(power: number)
	self.recoil_speed += power * 14
end

-- Ткань догоняет движение пружиной с лёгким захлёстом: без настоящей симуляции, но живо
function Stickman:sway(delta: number, velocity: Vector3, air: number, slide: number)
	local m = self.motion
	local ahead = clamp(-velocity.Z / 9, -0.15, 1.1)
	-- в подкате и при взгляде вверх спина уходит назад, и плащ надо отвести от тела
	-- на бегу корпус и так наклонён вперёд, поэтому сама ткань отлетает немного
	local lift = ahead * 0.34 + air * 0.3 + slide * 0.75 + max(self.aim_pitch, 0) * Stickman.TORSO_PITCH
	local side = clamp(-velocity.X / 9, -1, 1) * 0.4
	local step = min(delta, 1 / 30)
	m.lift_v += ((lift - m.lift) * 60 - m.lift_v * 9) * step
	m.lift += m.lift_v * step
	m.sway_v += ((side - m.sway) * 45 - m.sway_v * 7) * step
	m.sway += m.sway_v * step
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	m.speed += (min(speed, 14) - m.speed) * (1 - math.exp(-8 * delta))
	m.air = air
	m.slide = slide
	-- в бою крылья сложены (в прыжке чуть приоткрываются), в меню раскрыты
	local open = if self.compact then air * 0.14 else 1
	m.spread += (open - m.spread) * (1 - math.exp(-6 * delta))
	-- крылья машут чаще на бегу и в воздухе, без скачков фазы
	m.extra += delta * (m.speed * 0.22 + air * 3)
end

-- Отсчёт от касания пяткой. При переносе носок сначала смотрит вниз,
-- затем поднимается перед следующим шагом, сохраняя угол в момент касания.
local function foot_pitch(phase, support, swing, drive)
	local stance = min(phase / support, 1)
	local land = if swing > 0 then smoothstep(0.52, 0.88, swing) else 1 - smoothstep(0, 0.34, stance)
	local push = smoothstep(0.43, 1, stance)
	local fold = smoothstep(0, 0.23, swing)
	local release = 1 - smoothstep(0.25, 0.66, swing)
	local down = lerp(0.63, 0.86, drive) * push + lerp(0.28, 0.56, drive) * fold
	return lerp(0.36, 0.24, drive) * land - down * release
end

-- Ботинок и подошва вращаются вместе вокруг голеностопа.
local BOOT_OFFSET = CFrame.new(0, -0.015, -0.05)
local SOLE_OFFSET = CFrame.new(0, -0.082, -0.052)
local function pose_boot(leg, foot, pitch)
	local ankle = CFrame.new(foot + V(0, 0.1, 0)) * rotX(pitch)
	leg[3].cf = ankle * BOOT_OFFSET
	leg[4].cf = ankle * SOLE_OFFSET
end

-- Keep each link at its natural length as the shin unfolds from behind the knee.
local function kickLink(link, length, pitch, outward, weight)
	local lateral=lerp(link.X, outward, weight)
	local radius=math.sqrt(max(0, lerp(link.Magnitude,length,weight)^2-lateral^2))
	local angle=lerp(math.atan2(-link.Z,-link.Y),pitch,weight)
	return V(lateral,-radius*cos(angle),-radius*sin(angle))
end

local CONTACT = require(script.Parent.GadgetRules).kick.contact
local FLIP_TIME,ROLL_TIME = .50,.60

-- Cache only animated joints. Draw between the two physics poses without
-- feeding render-rate transforms back into movement, recoil or the hit tests.
function Stickman:savePose()
	if not self.joints then
		local joints = {self.root, self.upper, self.chest, self.waist, self.head}
		for side = 1, 2 do
			for _, node in self.legs[side] do table.insert(joints, node) end
			for _, node in self.arms[side] do table.insert(joints, node) end
		end
		self.joints = joints
	end
	for _, node in self.joints do
		node.prevPose = node.cf
		node.prevSize = node.size
	end
end

function Stickman:blendPose(t)
	if not self.joints or t >= 1 then return false end
	for _, node in self.joints do
		node.simPose = node.cf
		node.cf = node.prevPose:Lerp(node.simPose, t)
		if node.prevSize and node.size ~= node.prevSize then
			node.simSize = node.size
			node.size = node.prevSize:Lerp(node.simSize, t)
		end
	end
	return true
end

function Stickman:restorePose()
	for _, node in self.joints do
		node.cf = node.simPose
		if node.simSize then node.size, node.simSize = node.simSize, nil end
	end
end

function Stickman:releaseTrick()
	if not self.trick then return end
	self.trickExit, self.foldFrom = self.root.cf, self.flipFold
	self.trick, self.trickFrom, self.trickTime = nil, nil, 0
end

function Stickman:acrobat(kind)
	-- При раннем приземлении продолжаем уже начатый оборот через плечо.
	if kind == "roll" and self.trick == "flip" then
		if self.trickTime >= FLIP_TIME*.82 then return end
		self.trickTime *= ROLL_TIME/FLIP_TIME
		self.trick,self.touchdown = "roll",self.trickTime
		return
	end
	self.touchdown = nil
	self.trickFrom = if kind and (self.trick or self.trickExit) then self.root.cf else nil
	self.foldFrom = if self.trickFrom then self.flipFold else 0
	self.trick, self.trickTime, self.flipFold = kind, 0, self.foldFrom
	self.trickExit, self.rollHeight, self.rollV = nil,0,0
	self.riseTime, self.riseAmount = nil,0
	if not kind then self.root.cf = CFrame.identity end
end

-- Single continuous speed curve. Ease into the spin and brake before the feet extend.
local function turnProgress(t)
	local a=TAU*t
	return t-(.66*sin(a)+.145*sin(2*a)+(.05/3)*sin(3*a))/TAU
end

function Stickman:animate(delta: number, local_velocity: Vector3, lean_x: number, slide: number?, air: number?,
	tuck: number?, land: number?, crouch: number?, wall: number?, wall_side: number?, wall_gap: number?)
	local sl, ar, tk, ld, cr, wl = slide or 0, air or 0, tuck or 0, land or 0, crouch or 0, wall or 0
	-- When standing from a slide, get the feet under the hips first.
	local leaving = (self.lastSlide or 0)>sl
	self.lastSlide=sl
	self.standBlend,self.standV=Mathx.damp(self.standBlend or 0,self.standV,
		if leaving then 1 else 0,30,delta)
	local foldBody,plant = 0,0
	if self.riseTime then
		self.riseTime += delta
		plant=self.riseAmount*(1-smoothstep(0,.23,self.riseTime))
		if self.riseTime>=.23 then self.riseTime=nil end
	end
	if self.climbing and (self.trick or self.trickExit) then
		self:acrobat(nil)
	elseif self.trick and (wl > .4 or sl > .3) then
		self:releaseTrick()
	end
	if self.trickExit then
		self.trickTime += delta
		local release = smoothstep(0,.23,self.trickTime)
		self.root.cf = self.trickExit:Lerp(CFrame.identity,release)
		foldBody = self.foldFrom*(1-release)
		if release >= 1 then self:acrobat(nil) end
	elseif self.trick then
		local roll = self.trick == "roll"
		self.trickTime += delta
		local phase = min(self.trickTime / (if roll then ROLL_TIME else FLIP_TIME), 1)
		local turn = turnProgress(phase)
		local gather = smoothstep(0,.39,phase)
		foldBody = lerp(self.foldFrom,1,gather) * (1-smoothstep(.55,1,phase))
		local spin = rotX(-TAU*turn)
		local pivot = V(0,.165,-.14) * foldBody
		self.root.cf = CFrame.new(pivot) * spin * CFrame.new(-pivot)
		if roll then
			local landing=self.touchdown or 0
			self.shoulderWeight = if self.touchdown then smoothstep(0,.16,self.trickTime-landing) else 1
			-- Unfold onto bent legs before transferring the weight back to the stride.
			plant=.76*smoothstep(.48,.84,phase)*self.shoulderWeight
			local shoulder = CFrame.new(0,0,-.16*sin(TAU*turn)) * rotZ(.34*foldBody) * spin
			self.root.cf = self.root.cf:Lerp(shoulder,self.shoulderWeight)
		end
		if phase >= 1 then
			local excess=self.trickTime-ROLL_TIME
			self:acrobat(nil)
			if roll then
				self.riseTime,self.riseAmount=excess,plant
			end
			foldBody = 0
		end
	end
	self.flipFold = foldBody
	-- Visual only: recovering never slows the player or changes capsule clearance.
	plant = max(plant,.92*self.standBlend*sl)*(1-sl)*(1-wl)*(1-ar)
	cr += (1-cr)*plant
	local flip = foldBody
	local ws, gap = wall_side or -1, wall_gap or 0.45
	local flat = V(local_velocity.X, 0, local_velocity.Z)
	local speed = flat.Magnitude
	local sprint = speed > self.sprint_from and cr < 0.2
	local mounting = self.climbing == true
	self.climbTime = if mounting then (self.climbTime or 0) + delta else 0
	self.climbWeight = move_toward(self.climbWeight or 0, if mounting then 1 else 0, delta * (if mounting then 14 else 8))
	local climb = smoothstep(0, 1, self.climbWeight)
	if mounting then
		self.climbPhase = self.mantleProgress or smoothstep(0, CLIMB_TIME, self.climbTime)
	end
	local over = self.climbPhase or 0
	local pace = smoothstep(6.1, 9.4, speed)
	-- Доля полного цикла на опоре. На малой скорости фазы опоры перекрываются.
	local support = lerp(lerp(0.52, 0.235, smoothstep(0, 6.3, speed)), 0.21, pace)
	support = lerp(support, 0.36, cr)
	local moving = speed > 0.35 and ar < 0.35 and sl < 0.35 and wl < 0.35 and not mounting
	local want = 0
	if moving then
		-- One contact per half cycle. Derive stride from distance travelled.
		local rate = lerp(lerp(1.55, 3.2, smoothstep(0, 6.3, speed)), 4.05, pace)
		rate = lerp(rate, 2.25, cr)
		local reach = lerp(0.26, SPRINT_STRIDE, smoothstep(1.5, 6.3, speed))
		want = min(lerp(reach, 0.29, cr), speed * support / rate)
		-- На опоре стопа движется назад со скоростью персонажа.
		support = want * rate / speed
		if self.stride < 0.01 then self.phase = PI * 0.48 end
		local before = floor((self.phase - PI * 0.5) / PI)
		self.phase += delta * PI * rate
		if floor((self.phase - PI * 0.5) / PI) ~= before and self.on_step then self.on_step(sprint) end
	end
	if moving then
		self.support = lerp(self.support or support, support, 1 - math.exp(-20 * delta))
	end
	support = self.support or support
	self.stride = lerp(self.stride, want, 1 - math.exp(-20 * delta))
	self.run_k = move_toward(self.run_k, if moving then pace * (1 - cr) else 0, delta * 7)
	local run = smoothstep(0, 1, self.run_k)
	if moving then
		local heading = self.last_dir:Lerp(flat.Unit, 1 - math.exp(-23 * delta))
		self.last_dir = if heading.Magnitude > 0.1 then heading.Unit else flat.Unit
	end
	local dir = self.last_dir
	if sl > 0 and speed > .5 then
		local heading = dir:Lerp(flat.Unit,smoothstep(0,.6,sl))
		if heading.Magnitude > .01 then dir = heading.Unit end
	end

	-- отдача в теле пружинит: корпус откидывает назад и он возвращается
	local step_time = min(delta, 1 / 30)
	self.recoil_speed += (-220 * self.recoil - 22 * self.recoil_speed) * step_time
	self.recoil = clamp(self.recoil + self.recoil_speed * step_time, -0.5, 1.5)
	local jolt = self.recoil

	local amount = self.stride / RUN_STRIDE
	local u = self:step_progress()
	local stance = self:stance_side()
	local dip = sin(u * PI)
	local compression = (1 + cos((u - 0.14) * TAU)) * 0.5
	local sway = stance * HIP_SWAY * dip * amount * (1 - 0.5 * cr)
	local airborne = ar * (1 - wl) * (1 - sl) * (1 - climb)
	if ar < 0.1 then self.lead = stance end
	local rise = smoothstep(-1, 6, local_velocity.Y)
	self.rise = lerp(self.rise or 0, rise, 1 - math.exp(-19 * delta))
	local gather = self.rise * airborne
	local fall = smoothstep(0, 6, -local_velocity.Y)
	self.fall = lerp(self.fall or 0, fall, 1 - math.exp(-17 * delta))
	self.landing = lerp(self.landing or 0, ld, 1 - math.exp(-22 * delta))
	ld = min(self.landing, 0.15)

	self.exertion = clamp(self.exertion + delta * (if sprint then 0.35 else -0.12), 0, 1)
	self.breath = (self.breath + delta * TAU * lerp(0.36, 0.8, self.exertion)) % TAU
	self.idle_time += delta
	local calm = if self.idle_stance then (1 - clamp(self.stride / 0.2, 0, 1)) * (1 - ar) * (1 - sl) else 0
	self.calm = calm
	local inhale = sin(self.breath) * (1 + self.exertion * 0.8)
	local shift = (sin(self.idle_time * 0.85) * 0.65 + sin(self.idle_time * 0.31) * 0.35) * calm

	local lobby = self.lobbyRest or 0
	local hip_y = GROUND + LEG - 0.04 + min(amount, 1) * (0.015 - BOUNCE * compression)
	hip_y = lerp(hip_y, GROUND + LEG - 0.075, ar) - ld * (1 - ar) + inhale * 0.006
	local bend = cr
	hip_y = lerp(hip_y, GROUND + CROUCH_HIP + 0.028 - 0.026 * amount * compression - ld * 0.3, bend)
	hip_y = lerp(hip_y, GROUND + 0.84 + 0.06 * over, climb)
	hip_y = lerp(hip_y, GROUND + LEG - 0.14, wl)
	sway += ws * 0.05 * wl
	sway += shift * lerp(.055,.032,lobby)
	hip_y = lerp(hip_y, .173 + inhale*.002, lobby)

	-- Chamber, quick extension, short contact and a bent-knee return.
	local kick, strike, kickDrive = 0, 0, 0
	if self.kickStart then
		local t=os.clock()-self.kickStart
		kick=smoothstep(0,.145,t)*(1-smoothstep(.36,.57,t))
		kick*=(1-lobby)*(1-climb)*(1-foldBody)*(1-.55*sl)
		strike=smoothstep(.145,CONTACT,t)*(1-smoothstep(CONTACT+.045,.418,t))
		kickDrive=kick*strike
		sway-=.094*kick-.021*kickDrive
		hip_y+=.024*kick-.035*kickDrive
		if t>=.57 then self.kickStart=nil end
	end
	local tilt_axis = UP:Cross(-dir)
	tilt_axis = if tilt_axis.Magnitude > 1e-6 then tilt_axis.Unit else RIGHT
	local legDrive = lerp(0.38 * smoothstep(0.7, 1, amount), 1, run)
	local lean_angle = lerp(RUN_LEAN, SPRINT_LEAN, run) * min(amount, 1)
	lean_angle *= 1 - .7*smoothstep(.25,.75,dir.Z)
	lean_angle = lerp(lean_angle, 0, sl)
	local roll_step = stance * lerp(0.012, 0.032, run) * dip * amount
	-- Сначала садимся на опорную ногу, затем выводим вторую вперёд.
	local drop = sl + .36*sl*(1-sl)
	local extend = sl - .52*sl*(1-sl)
	local upper_pos = V(sway*(1-drop), lerp(hip_y, GROUND + SLIDE_HIP, drop), 0.1 * bend)
	-- корпус вперёд: немного стоя и заметно на бегу, в какую сторону ни идти
	local ready = lerp(READY_LEAN, RUN_READY_LEAN, min(amount, 1)) * (1 - sl) * (1 - bend) * (1 - wl)
	ready *= 1 - 0.7 * run
	ready *= 1-lobby
	self.tilt = rotX(-.68 * foldBody - CROUCH_LEAN * bend - ready - 0.16 * gather - ld * 0.55 - climb * (0.47 - 0.2 * over)) * axis(tilt_axis, SLIDE_TILT * extend - lean_angle)
	upper_pos += V(0, -0.022 * max(jolt, 0), 0.05 * jolt * (1 - sl))
	if kick>0 then
		upper_pos+=V(-.027*kick,.013*kickDrive,.04*kick-.145*kickDrive)
		self.tilt=rotY(-.115*kick+.23*kickDrive)*rotX(.12*kick+.18*kickDrive)*rotZ(.092*kick)*self.tilt
	end
	self.upper.cf = CFrame.new(upper_pos) * self.tilt * rotY((self.torso_turn + self.aim_turn) * (1 - run) + shift * 0.06)
		* rotX(self.aim_pitch * Stickman.TORSO_PITCH + 0.15 * jolt) * rotY(-0.11 * jolt)
		* rotZ(-.32 * sl + roll_step - shift * 0.045 - atan(lean_x / LEAN_PIVOT) + ws * 0.2 * wl) * rotX(inhale * 0.02 * calm)

	self.look_left -= delta
	if self.look_left <= 0 then
		self.look_left = Mathx.randf_range(1.5, 3.5)
		self.look_goal = Mathx.pick({ 0, 0, Mathx.randf_range(0.35, 0.65), -Mathx.randf_range(0.35, 0.65) })
	end
	self.look = lerp(self.look, self.look_goal * calm, 1 - math.exp(-5 * delta))
	self.head.cf = CFrame.new(0, 0.525, 0)
		* rotX(-.07*kick - .12*kickDrive - .55 * flip + climb * 0.32 + CROUCH_LEAN * 0.9 * bend + ready * 0.85 + self.aim_pitch * HEAD_PITCH) * rotY(self.look - self.torso_turn * 0.8)
		* axis(tilt_axis, lean_angle * 0.8 - SLIDE_TILT * extend * 0.7) * rotX(-inhale * 0.035 * calm + 0.09 * jolt)
	if lobby > 0 then
		local t = self.idle_time % 13
		local left = smoothstep(1.7,2.52,t) * (1-smoothstep(3.55,4.35,t))
		local right = smoothstep(6.6,7.36,t) * (1-smoothstep(8.65,9.52,t))
		local nod = smoothstep(10.3,10.96,t) * (1-smoothstep(11.22,12.05,t))
		local glance = .56*left - .64*right
		local head = CFrame.new(0,.525,-.018) * rotY(glance+.028*sin(self.idle_time*.84))
			* rotX(.035+.055*left-.072*right-.16*nod-.022*inhale) * rotZ(.045*right-.027*left)
		self.head.cf = self.head.cf:Lerp(head,lobby)
	end
	self.chest.scale = WIDE * V(1 + 0.028 * inhale, 1 + 0.016 * inhale, 1 + 0.07 * inhale)
	-- на бегу плечи смотрят прямо вперёд и лишь чуть играют в такт шагам
	local twist = sin(self.phase + .35) * lerp(TWIST, .15, run) * min(1, amount) - climb * 0.18
	-- бежишь с пистолетом в одной руке: плечи прямо, без винтовочного разворота
	self.chest_turn = lerp(self.chest_turn, self.chest_goal, 1 - math.exp(-12 * delta))
	local turn = self.chest_turn * (1 - run) * (1 - self.carry) * (1-lobby)
	self.chest.cf = CFrame.new(0, inhale * 0.011, 0) * rotY(turn + twist)
	self.waist.cf = rotY(turn * 0.5 - twist * 0.65 - .14*kick + .43*kickDrive)

	for i = 1, 2 do
		local side = if i == 1 then -1 else 1
		local step = self.phase + (if i == 1 then 0 else PI)
		local hip = V(0.112 * side + sway, hip_y, 0.1 * bend)
		local phase = ((step - PI * 0.5) % TAU) / TAU
		local swing = clamp((phase - support) / (1 - support), 0, 1)
		-- Carry the contact velocity through toe-off and just before heel strike.
		local forward = max(0, -dir.Z) * (1 - bend)
		local drive = legDrive * forward
		local travel = 1 - 2 * phase / support
		if phase >= support then
			local t = swing
			local follow = min(3.2, 2 * (1 - support) / support)
			travel = 2 * t*t*(3 - 2*t) - 1 - follow*t*(1-t)*(1-2*t)
		end
		local strength = min(1, amount * 1.2)
		-- Сначала пятка уходит за таз, затем колено проходит вперёд и нога раскрывается.
		local peak = lerp(0.41, 0.30, drive)
		local recovery = smoothstep(0, peak, swing) * (1 - smoothstep(peak, 1, swing))
		local lift = recovery * lerp(0.165 + 0.49 * drive, 0.085, bend) * strength
		local still = 1 - clamp(self.stride / 0.19, 0, 1)
		local spread = lerp(0.14 - .028 * drive + 0.03 * still, 0.21, bend)
		local offset = side * (lerp(0.10, 0.245, bend) * still + 0.045 * bend)
		local lateral = dir.X * travel * self.stride
		-- Stagger side steps so the boots never cross through each other.
		local x = side * max(0.108, spread + side * lateral)
		local z = offset + travel * self.stride * dir.Z + side * math.abs(lateral) * 0.31
		-- Push behind the hip, then fold the heel before the knee leads.
		local push = smoothstep(0, 0.18, swing) * (1 - smoothstep(0.18, 0.53, swing))
		z += 0.24 * push * drive * strength
		local toe = foot_pitch(phase, support, swing, drive) * forward * strength
		-- Перекат вокруг края подошвы, пока она на земле. В махе свободен голеностоп.
		local pivot = if toe > 0 then 0.108 else -0.212
		local s, c = sin(toe), cos(toe)
		local contact = 1 - recovery
		z += (pivot * (1 - c) - 0.1 * s) * contact
		local rise = pivot * s + 0.1 * (c - 1)
		lift = max(rise, lift + rise * contact) + 0.045 * recovery * (1 - drive) * forward * strength
		local foot = V(x, GROUND + lift, z)
		if lobby > 0 then foot = foot:Lerp(V(side*.184,GROUND,side*.048),lobby) end
		if ar > 0 then
			local leading = side == (self.lead or -1)
			local fold = (1 - self.fall) * (0.46 + 0.54 * self.rise)
			local depth = if leading then -0.15 - 0.20 * fold else 0.13 + 0.28 * fold
			local drop = if leading then 0.94 - 0.34 * fold else 0.88 - 0.16 * fold
			local target = hip + V(0.05 * side, -drop + 0.16 * tk, depth)
			foot = foot:Lerp(target, ar)
			toe = lerp(toe, if leading then -0.1 else -0.22 - 0.52 * fold, ar)
		end
		if climb > 0 then
			local plant = if i == 2 then V(0.18, -0.29 - 0.62 * over, -0.35 + 0.27 * over)
				else V(-0.15, -0.9 + 0.38 * over, 0.36 - 0.44 * over)
			if self.mantleEdge and i == 2 then
				local edge = self.mantleEdge
				local place = smoothstep(0.43, 0.74, over)
				plant = plant:Lerp(V(0.16, clamp(edge.Y + 0.05, GROUND, -0.26), clamp(edge.Z - 0.22, -0.48, 0.12)), place)
			end
			foot = foot:Lerp(plant, climb)
			toe = lerp(toe, if i == 2 then 0 else -0.45, climb)
		end
		if wl > 0 then
			local near = side == ws
			local on_wall = if near then V(ws * (gap - 0.12), GROUND + 0.46, -0.16) else V(ws * 0.16, GROUND + 0.16, 0.34)
			foot = foot:Lerp(on_wall, wl)
			toe = lerp(toe, if near then -0.25 else -0.8, wl)
		end
		local groundWeight = (1-ar)*(1-sl)*(1-wl)*(1-climb) * strength
		-- Не растягиваем голень в конце маха: при длинном шаге стопа раньше отрывается от земли.
		if groundWeight > 0 then
			local dz, dx = foot.Z - hip.Z, foot.X - hip.X
			local reach = math.sqrt(max(0, LEG * LEG - dz * dz - dx * dx))
			foot += UP * (max(0, hip.Y - reach - 0.1 - foot.Y) * groundWeight)
		end
		local folded = V(.08 * side, -.49, .14):Lerp(V(.015*side,-.26,-.093),flip)
		foot = foot:Lerp(hip + folded, foldBody)
		toe = lerp(toe, -.68, foldBody)
		if kick>0 then
			hip+=V(0,0,.025*kick-(if i==2 then .13 else .08)*kickDrive)
			if i==1 then
				local supportWeight=kick*(1-ar)*(1-sl)*(1-wl)
				foot=foot:Lerp(V(-.175,GROUND,.06),supportWeight)
				toe=lerp(toe,0,supportWeight)
			end
		end
		local ankle = foot + V(0, 0.1, 0)
		local knee = joint(hip, ankle, THIGH, SHIN, FORWARD + RIGHT * (side * (0.28 * bend + .055 * groundWeight + .36 * flip)))
		if sl > 0 then
			local across = dir:Cross(UP) * 0.11 * side
			local low = V(0, GROUND + SLIDE_HIP, 0) + across
			local slide_knee = low + dir * 0.5 + V(0, -0.04, 0)
			local slide_foot = low + dir * .92 + V(0, -.215, 0)
			if i == 1 then
				slide_knee = low + dir * .32 + across * 1.5 + V(0, .31, 0)
				slide_foot = low + dir * .27 + across * 2.35 + V(0, -.215, 0)
			end
			local legBlend = if i == 1 then drop else extend
			hip = hip:Lerp(low, drop)
			knee = knee:Lerp(slide_knee, sl)
			foot = foot:Lerp(slide_foot, legBlend)
			toe = lerp(toe, if i == 1 then -.15 else .64, legBlend)
		end
		-- В высоком махе стопа следует за голенью, иначе носок складывается к колену.
		if swing > 0 and forward > 0 and groundWeight > 0 and foot.Y > GROUND + 0.14 then
			local shin = ankle - knee
			local follow = smoothstep(0.14, 0.29, foot.Y - GROUND) * groundWeight * forward
			local pitch = math.atan2(-shin.Z, -shin.Y)
			toe = lerp(toe, min(toe, pitch + 0.22), 0.86 * follow)
		end
		if i==2 and kick>0 then
			local shin=foot+UP*.1-knee
			knee=hip+kickLink(knee-hip,THIGH,lerp(2.09,1.76,strike),.10-.075*strike,kick)
			foot=knee+kickLink(shin,SHIN,lerp(-.50,1.48,strike),-.055+.04*strike,kick)-UP*.1
			toe=lerp(toe,lerp(-.46,1.19,strike),kick)
		end
		local leg = self.legs[i]
		stick(leg[1], hip, knee)
		stick(leg[2], knee, foot + V(0, 0.1, 0))
		pose_boot(leg, foot, toe)
	end
	-- Keep the contact point on the ground as the roll passes from feet to shoulder.
	-- Only the rendered skeleton moves. The movement capsule stays upright.
	if self.trick == "roll" then
		local root = self.root.cf
		local low = 0
		local function contact(pose,size)
			local half = .5 * (math.abs(pose.RightVector.Y)*size.X + math.abs(pose.UpVector.Y)*size.Y + math.abs(pose.LookVector.Y)*size.Z)
			low = min(low,pose.Y-half)
		end
		local upper = root*self.upper.cf
		contact(upper*CFrame.new(0,.27,0),V(.51,.56,.31))
		contact(upper*self.head.cf*CFrame.new(0,.14,0),V(.27,.32,.27))
		for _,leg in self.legs do
			for _,piece in leg do contact(root*piece.cf,piece.size) end
		end
		local height = GROUND-low
		self.rollHeight,self.rollV = Mathx.damp(self.rollHeight,self.rollV,height,40,delta)
		-- The shoulder and boot exchange support near 2/3 of the roll. A round
		-- lower bound keeps the hip from dipping into that gap for one frame.
		local t=self.trickTime/ROLL_TIME
		local hips=(root*self.upper.cf).Y
		local envelope=-.57+.24*(1-smoothstep(.48,.65,t))+.18*smoothstep(.66,.91,t)
		local correction=max(height-.045,self.rollHeight)
		local support=envelope-hips
		local blend=max(.11-math.abs(correction-support),0)
		correction=max(correction,support)+blend*blend/.44
		self.root.cf += UP * (correction * smoothstep(0,.58,foldBody) * self.shoulderWeight)
	end
	if self.trickFrom then
		local k = smoothstep(0,.18,self.trickTime)
		self.root.cf = self.trickFrom:Lerp(CFrame.identity,k)*self.root.cf
		if k >= 1 then self.trickFrom = nil end
	end
	for _, band in self.bands do
		local size = band.node.size
		local length = band.limb.size.Z * band.k
		if math.abs(size.Z - length) > 0.002 then
			band.node.size = V(size.X, size.Y, length)
		end
	end
	self:sway(delta, local_velocity, ar, sl)
	self:animate_fx(delta)
end

-- Нога по точкам в координатах корня: для катсцены, где поза не походка
function Stickman:pose_leg(i: number, hip: Vector3, foot: Vector3, knee: Vector3?, toe: number?)
	local leg = self.legs[i]
	local at = knee or joint(hip, foot, THIGH, SHIN, FORWARD)
	stick(leg[1], hip, at)
	stick(leg[2], at, foot + V(0, 0.1, 0))
	pose_boot(leg, foot, toe or 0)
end

-- 1 = левая рука, 2 = правая. hand в координатах upper. bend: куда смотрит локоть
function Stickman:reach_arm(i: number, hand: Vector3, bend: Vector3?, weight: number?, support: number?)
	local side = if i == 1 then -1 else 1
	local chest = self.chest
	local scale = chest.scale or Vector3.one
	local shoulder = chest.cf:PointToWorldSpace(V(SHOULDER_X * side, SHOULDER_Y, 0) * scale)
	local pole = if i == 1 then V(-0.28, -0.65, 0.12) else V(0.14, -0.96, 0.09)
	-- на бегу локти ближе к телу
	pole = pole:Lerp(V(0.32 * side, -0.72, 0.64), smoothstep(0, 1, self.run_k))
	-- свободный бег с пистолетом: локти назад, как у бегуна
	pole = pole:Lerp(V(0.2 * side, -0.25, 1), self.carry)
	if self.poles then
		pole = self.poles[i]
	end
	if self.flipFold and self.flipFold > 0 then
		pole = pole:Lerp(V(.48*side,-.82,.38), self.flipFold)
	end
	if bend then pole = pole:Lerp(bend, weight or 1) end
	local elbow = joint(shoulder, hand, UPPER_ARM, FOREARM, pole)
	-- A distant foregrip can straighten the IK chain. Keep the elbow below the
	-- shoulder-to-palm line without moving the hand, muzzle or trigger arm.
	if support and support > 0 then
		local span = hand - shoulder
		local dir = normalized(span)
		local down = normalized(pole - dir * pole:Dot(dir))
		local depth = (elbow - shoulder):Dot(down)
		local target = min(.145, span.Magnitude * .24)
		local extra = max(0, target-depth) * support * (1-(self.flipFold or 0))
		-- Share the reach between the upper arm and forearm, allowing for the palm.
		elbow += (down - dir * .17) * extra
	end
	local arm = self.arms[i]
	stick(arm[1], shoulder, elbow)
	local back = normalized(elbow - hand)
	stick(arm[2], elbow, hand + back * 0.072)
	stick(arm[3], hand + back * 0.072, hand + back * 0.085)
	for _,limb in arm do
		for _,band in limb.children do
			if band.bandRatio then band.size = V(band.size.X,band.size.Y,limb.size.Z*band.bandRatio) end
		end
	end
end

-- В меню ладони лежат по бокам ремня. Локти направлены наружу и чуть назад.
-- Кисти оружия принадлежат самому стволу, поэтому здесь нужна отдельная пара.
function Stickman:hands_on_hips()
	if not self.lobbyHands then
		self.lobbyHands = Node.new(self.upper)
		for _, side in { -1, 1 } do
			local hand = Node.box(self.lobbyHands, V(.105,.142,.105), Vector3.zero,
				self.handColor or Stickman.SKIN, "hand")
			hand.cf = CFrame.new(.228*side,.066,-.104) * rotZ(-side*.65) * rotX(.62)
		end
	end
	self.lobbyHands.visible = true
	for i, hand in self.lobbyHands.children do
		local side = if i == 1 then -1 else 1
		self:reach_arm(i, hand.cf.Position, V(side,-.18,.32), 1)
	end
end

-- Отдельная ладонь следует за запястьем, пока правая рука держит оружие.
function Stickman:brace(parts, palm, left: Vector3, right: Vector3): boolean
	if (self.climbWeight or 0) <= 0 or parts.guns or self.bodiless then return false end
	local phase = self.climbPhase or 0
	local k = smoothstep(0, 1, self.climbWeight) * (1 - smoothstep(0.68, 0.96, phase))
	if k < 0.001 then return false end
	local shoulder = self.chest.cf:PointToWorldSpace(V(-SHOULDER_X, SHOULDER_Y, 0) * self.chest.scale)
	local target = shoulder + V(-0.055, -0.15 - 0.33 * phase, -0.53 + 0.27 * phase)
	if self.mantleEdge then
		local at = self.upper.cf:PointToObjectSpace(self.mantleEdge + V(-0.22, 0.06, 0))
		local reach = at - shoulder
		target = shoulder + normalized(reach) * min(reach.Magnitude, UPPER_ARM + FOREARM - 0.015)
	end
	local hand = parts.node.cf:PointToWorldSpace(left):Lerp(target, k)
	parts.left_hand.visible = false
	palm.visible = true
	palm.cf = CFrame.new(hand)
	self:reach_arm(1, hand, V(-0.65, 0.1, 0.55), k)
	self:reach_arm(2, parts.node.cf:PointToWorldSpace(right))
	return true
end

function Stickman:hold(gun, left_hand: Vector3, right_hand: Vector3, support: number?)
	self:reach_arm(1, gun.cf:PointToWorldSpace(left_hand), nil, nil, support)
	self:reach_arm(2, gun.cf:PointToWorldSpace(right_hand))
end

-- Запас на каждую грань в метрах. Применяется только при проверке выстрела.
local HIT_MARGIN = { head = 0.008, body = 0.012, limb = 0.012 }

-- Все блоки с зоной попадания: по ним строятся хитбоксы
-- The body nodes persist across outfits. Reuse classification and scratch
-- records for the crosshair trace and the entire pellet fan.
local function classify(self)
	local head = {}
	local function mark(node)
		head[node] = true
		for _, child in node.children do
			mark(child)
		end
	end
	mark(self.head)
	local limbs = {}
	for _, leg in self.legs do
		for _, node in leg do
			limbs[node] = true
		end
	end
	-- волосы считаются всегда: под шляпой голова простреливается так же, как без неё
	local hair = {}
	for _, group in { self.hair_top, self.hair_rest } do
		for _, node in group do
			hair[node] = true
		end
	end
	self.hitGroups = {head=head, limbs=limbs, hair=hair}
end

function Stickman:hit_parts(root: CFrame, reuse)
	if not self.hitGroups then classify(self) end
	local groups = self.hitGroups
	local list, n = reuse or {}, 0
	self.root:walk(root, Vector3.one, true, function(node, cf, scale, visible)
		local size = node.size * scale
		-- наряд и эффекты не в счёт: что ни надень, попасть одинаково легко
		if node.cosmetic or node.role == "fx" or not (visible or groups.hair[node]) then
			return
		end
		if min(size.X, size.Y, size.Z) >= 0.02 then
			local zone = if groups.head[node] then "head" elseif groups.limbs[node] then "limb" else "body"
			local padded = size + Vector3.one * (2 * HIT_MARGIN[zone])
			n += 1
			local item = list[n] or {}
			item.cf, item.size, item.coreHalf, item.zone = cf, padded, size * .5, zone
			list[n] = item
		end
	end, false, true)
	for i = #list, n+1, -1 do list[i] = nil end
	return list
end

return Stickman
