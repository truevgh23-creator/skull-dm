-- Картинки в карточках гардероба: маленькие 3D-модели в ViewportFrame.
-- Каждая строится один раз и потом переезжает из карточки в карточку
local Mathx = require(script.Parent.Mathx)
local Node = require(script.Parent.Node)
local Stickman = require(script.Parent.Stickman)
local Wardrobe = require(script.Parent.Wardrobe)
local Skins = require(script.Parent.Skins)
local Armory = require(script.Parent.Armory)
local Guns = require(script.Parent.Guns)

local V = Vector3.new
local C = Color3.new
local abs, max, rad, sin, cos, tan = math.abs, math.max, math.rad, math.sin, math.cos, math.tan

local FOV = 24
-- на чём показывают одну вещь: всё остальное самое простое
local BASE = { head = "hair", face = "bare", top = "suit", back = "none", hands = "bare", legs = "suit",
	shoes = "brown", effect = "none" }
-- откуда смотрим: угол вокруг персонажа (0 это прямо в лицо) и насколько сверху
local ANGLE = {
	set = { 22, 0.08 }, head = { 30, 0.12 }, face = { 16, 0.04 }, top = { 24, 0.1 }, back = { 205, 0.12 },
	hands = { 45, 0.2 }, legs = { 26, 0.12 }, shoes = { 40, 0.5 }, effect = { 18, 0.1 }, gun = { 90, 0.06 },
}

local function make(class: string, parent: Instance?, props)
	local object = Instance.new(class)
	for key, value in props do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function mark(set, node)
	set[node] = true
	for _, child in node.children do
		mark(set, child)
	end
end

-- Для карточек отдельных вещей руки опущены, чтобы не закрывать одежду.
local function mannequin(outfit, detail: boolean?)
	local model = Stickman.new()
	local look = Wardrobe.compose(outfit)
	model:wear(look)
	local skin = look.gloves or look.skin or Stickman.SKIN
	local hands = {}
	model.lobbyRest = 1
	model:animate(0, Vector3.zero, 0)
	if detail then
		for i, side in { -1, 1 } do
			local at = V(0.31 * side, -0.09, -0.02)
			model:reach_arm(i, at)
			hands[i] = Node.box(model.upper, V(0.095, 0.135, 0.09), at + V(0, 0.006, 0), skin, "cloth")
		end
	else
		model:hands_on_hips()
	end
	model:animate(0, Vector3.zero, 0) -- накладки на руках тянутся за руками
	model:animate_fx(1.3)
	return model, hands
end

-- какие части модели в кадре и по каким его строить
local function regions(model, hands)
	local head, halo, legs, boots, shins, arm = {}, {}, {}, {}, {}, {}
	mark(head, model.head)
	mark(halo, model.halo)
	for _, leg in model.legs do
		for i, node in leg do
			mark(legs, node)
			if i >= 3 then
				mark(boots, node)
			end
			if i >= 2 then
				mark(shins, node)
			end
		end
	end
	mark(arm, model.arms[2][2])
	mark(arm, model.arms[2][3])
	mark(arm, hands[2])
	local hips = {}
	for _, node in model.hips do
		mark(hips, node)
	end
	local function torso(node)
		return not (head[node] or halo[node] or legs[node])
	end
	return {
		set = function() return true, true end,
		head = function(node) return head[node] or node.from == "head", true end,
		face = function(node) return head[node] == true, true end,
		top = function(node) return torso(node), true end,
		back = function(node) return torso(node) or node.from == "back", true end,
		hands = function(node) return arm[node] == true, true end,
		legs = function(node) return legs[node] or hips[node], true end,
		shoes = function(node) return shins[node] == true, boots[node] == true end,
		effect = function(node) return head[node] or halo[node], true end,
	}
end

-- Блоки модели: где стоят в метрах, какие из них задают кадр
local function collect(root, keep)
	local list = {}
	root:walk(CFrame.identity, Vector3.one, true, function(node, cf, scale, visible)
		if not visible or (node.alpha or 0) >= 0.95 then
			return
		end
		local shown, framing = true, true
		if keep then
			shown, framing = keep(node)
		end
		if shown then
			table.insert(list, { cf = cf, size = node.size * scale, color = node.color,
				decorate=node.decorate, oval=node.oval, primitive=node.primitive, reflect=node.reflect, material = node.material, alpha = node.alpha or 0, framing = framing })
		end
	end)
	return list
end

-- Ставит камеру так, чтобы всё нужное поместилось в кадр
local function aim(list, aspect: number, yaw: number, lift: number): CFrame
	local back = V(sin(rad(yaw)), lift, -cos(rad(yaw))).Unit
	local right = V(0, 1, 0):Cross(back).Unit
	local up = back:Cross(right)
	local points = {}
	local low, high = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for _, part in list do
		if not part.framing then
			continue
		end
		local x, y, z = part.cf.XVector * part.size.X / 2, part.cf.YVector * part.size.Y / 2, part.cf.ZVector * part.size.Z / 2
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				for _, sz in { -1, 1 } do
					local corner = part.cf.Position + x * sx + y * sy + z * sz
					local seen = V(corner:Dot(right), corner:Dot(up), corner:Dot(back))
					low, high = low:Min(seen), high:Max(seen)
					table.insert(points, seen)
				end
			end
		end
	end
	local middle = (low + high) / 2
	local tall = tan(rad(FOV / 2))
	local distance = 0.3
	for _, seen in points do
		local off = seen - middle
		distance = max(distance, off.Z + abs(off.X) / (tall * aspect), off.Z + abs(off.Y) / tall)
	end
	distance *= 1.1
	local center = right * middle.X + up * middle.Y + back * middle.Z
	return CFrame.fromMatrix(center + back * distance, right, up, back)
end

local function viewport(list, aspect: number, angle)
	local view = make("ViewportFrame", nil, {
		BorderSizePixel = 0, BackgroundTransparency = 0,
		Ambient = C(0.62, 0.62, 0.68), LightColor = C(1.0, 0.96, 0.9), LightDirection = V(0.45, -0.8, 0.65),
	})
	make("UICorner", view, { CornerRadius = UDim.new(0, 4) })
	local world = make("WorldModel", view, {})
	for _, part in list do
		local obj=make("Part", world, {
			Anchored = true, Size = part.size * Mathx.S, Color = part.color, Material = part.material,
			Transparency = part.alpha, CFrame = Mathx.studs(part.cf), Reflectance=part.reflect or 0,
		})
		if part.primitive then obj.Shape=part.primitive end
		if part.decorate then part.decorate(obj) end
		if part.oval then
			obj.Size=Vector3.one
			make("SpecialMesh",obj,{MeshType=Enum.MeshType.Sphere, Scale=part.size*Mathx.S})
		end
	end
	local camera = make("Camera", view, { FieldOfView = FOV })
	camera.CFrame = Mathx.studs(aim(list, aspect, angle[1], angle[2]))
	view.CurrentCamera = camera
	return view
end

local Previews = {}
Previews.__index = Previews

-- Вид сбоку для меню и боевого интерфейса. У крюка и гранаты нет модели в оружейной.
local function gadget(kind: string)
	local root = Node.new()
	local steel, dark = C(0.82, 0.88, 0.95), C(0.22, 0.27, 0.36)
	local extra=require(script.Parent.GadgetRules).extra[kind]
	if extra then
		local function block(x,y,z,w,h,d,c)
			return Node.box(root,V(w,h,d),V(x,y,z),c)
		end
		-- Red medical injector for the equipment display only.
		local red=C(.85,.055,.085)
		local shell=C(.94,.94,.93)
		local rubber=C(.11,.12,.15)
		block(0,0,0,.32,.042,.042,steel)
		block(.008,0,0,.148,.073,.073,red)
		block(.008,.025,-.037,.139,.009,.003,C(1,.53,.44))
		for _,side in {-1,1} do
			block(.008,side*.046,0,.16,.014,.066,rubber)
			block(.008+side*.083,0,0,.022,.114,.11,dark)
		end
		block(-.14,0,0,.108,.13,.12,shell)
		block(-.211,0,0,.036,.142,.133,rubber)
		block(-.24,0,0,.023,.099,.098,dark)
		block(-.14,.074,0,.05,.024,.062,red)
		block(-.14,0,-.061,.026,.076,.005,red)
		block(-.14,0,-.061,.076,.026,.006,red)
		block(.128,0,0,.052,.11,.105,shell)
		block(.166,0,0,.03,.096,.094,rubber)
		block(.195,0,0,.04,.055,.053,red)
		block(.264,0,0,.104,.007,.007,steel)
		root.cf=CFrame.Angles(.08,-.24,rad(-17))
	elseif kind == "potion" then
		Guns.potion(root, Stickman.SKIN)
	elseif kind == "dart" then
		Guns.dart(root)
		root.cf = CFrame.Angles(0,rad(72),rad(-12))
	elseif kind == "stim" then
		Guns.syringe(root).node.visible = true
		root.cf = CFrame.Angles(0, 0, rad(18))
	elseif kind=="impulse" then
		local glow=C(.42,.69,1)
		for i=0,3 do
			local tilt=CFrame.Angles(0,0,math.pi*i/4)
			Node.box(root,V(.095,.215,.146),Vector3.zero,dark).cf=tilt
			Node.box(root,V(.04,.253,.055),Vector3.zero,steel).cf=tilt
			Node.box(root,V(.023,.265,.032),Vector3.zero,glow).cf=tilt
		end
		Node.box(root,V(.216,.04,.166),Vector3.zero,glow)
		Node.box(root,V(.09,.09,.19),Vector3.zero,steel)
		Node.box(root,V(.055,.055,.194),Vector3.zero,glow)
		root.cf=CFrame.Angles(rad(13),rad(24),rad(-20))
	elseif kind=="blink" then
 Node.box(root,V(.135,.19,.135),Vector3.zero,dark)
 for _,y in {-.08,0,.08} do Node.box(root,V(.15,.021,.15),V(0,y,0),C(.2,.94,1)) end
 Node.box(root,V(.07,.05,.07),V(0,.115,0),steel)
 elseif kind == "flash" then
		local gold = C(1, 0.79, 0.26)
		Node.box(root, V(0.13, 0.22, 0.13), Vector3.zero, dark)
		for _, y in { -0.085, 0.085 } do
			Node.box(root, V(0.14, 0.025, 0.14), V(0, y, 0), gold)
		end
		for i = -1, 1 do
			Node.box(root, V(0.018, 0.09, 0.14), V(i * 0.043, 0, 0), steel)
		end
		Node.box(root, V(0.08, 0.045, 0.08), V(0, 0.13, 0), steel)
		Node.box(root, V(0.15, 0.023, 0.055), V(-0.027, 0.16, 0), steel)
		Node.box(root, V(0.02, 0.17, 0.05), V(-0.098, 0.08, 0), steel)
		root.cf = CFrame.Angles(0, rad(20), rad(-22))
	else
		Guns.hookLauncher(root).visible=true
		root.cf=CFrame.Angles(0,rad(-70),rad(-12))
	end
	return root
end

function Previews.logo(parent,x,y,s)
 local skull=require(script.Parent.Skulls).build()
 local parts=collect(skull)
 
local v=viewport(parts,1,{-14,.12})
 v.BackgroundTransparency=1 v.Size=UDim2.fromOffset(s,s) v.Position=UDim2.fromOffset(x,y) v.Parent=parent
 return v
end
function Previews.icon(kind: string, mods, aspect: number, silhouette: boolean?)
	local gun = not require(script.Parent.GadgetRules).extra[kind] and kind ~= "dart" and kind ~= "impulse" and kind ~= "blink" and kind ~= "grapple" and kind ~= "flash" and kind ~= "stim" and kind ~= "potion"
	local root = if gun then Armory.model(kind, mods or {}, if silhouette then 1 else nil) else gadget(kind)
	local list = collect(root, function(node) return node.role ~= "hand", true end)
	local white = C(1, 1, 1)
	for _, part in list do
		if silhouette then
			part.color, part.alpha, part.material = white, 0, Enum.Material.SmoothPlastic
		elseif gun then
			-- Тёмные детали должны читаться и на маленькой плитке.
			part.color = part.color:Lerp(C(0.85, 0.9, 1), 0.26)
		end
	end
	local view = viewport(list, aspect, { if silhouette then 90 elseif gun then -90 else 0, if silhouette then 0 else 0.055 })
	view.BackgroundTransparency = 1
	view.Ambient = if silhouette then white else C(0.8, 0.82, 0.88)
	view.LightColor = if silhouette then C(0, 0, 0) else white
	view.LightDirection = V(1, -1.2, -0.4)
	return view
end

function Previews.new()
	return setmetatable({ pool = {}, used = {} }, Previews)
end

-- Перед тем как экран уничтожат: забрать картинки, они пригодятся в новом
function Previews:release()
	for key, list in self.pool do
		if key:sub(1,4) == "gun/" and not self.used[key] then
			for _, view in list do view:Destroy() end
			self.pool[key] = nil
			continue
		end
		for _, view in list do
			view.Parent = nil
		end
	end
	table.clear(self.used)
end

function Previews:place(parent, key: string, x: number, y: number, w: number, h: number, color: Color3, build)
	key = `{key}:{w}x{h}`
	local list = self.pool[key]
	if not list then
		list = {}
		self.pool[key] = list
	end
	local n = (self.used[key] or 0) + 1
	self.used[key] = n
	local view = list[n]
	if not view then
		view = build(w / h)
		list[n] = view
	end
	view.Position = UDim2.fromOffset(x, y)
	view.Size = UDim2.fromOffset(w, h)
	view.BackgroundColor3 = color
	view.Parent = parent
	return view
end

-- любой наряд с любой стороны (yaw: 0 в лицо, 180 в спину)
function Previews:outfit(parent, key: string, outfit, yaw: number, x, y, w, h, color: Color3)
	return self:place(parent, `outfit/{key}/{yaw}`, x, y, w, h, color, function(aspect)
		local model = mannequin(outfit)
		return viewport(collect(model.root), aspect, { yaw, ANGLE.set[2] })
	end)
end

-- весь набор в полный рост
function Previews:set(parent, index: number, x, y, w, h, color: Color3)
	return self:place(parent, `set{index}`, x, y, w, h, color, function(aspect)
		local model = mannequin(Skins.outfit(index, {}))
		return viewport(collect(model.root), aspect, ANGLE.set)
	end)
end

-- картинка набора для ленты кейса: одна на набор, переезжает в видимую карточку
function Previews:reel(parent, index: number, x, y, w, h, color: Color3)
	local key = `reel{index}:{w}x{h}`
	local list = self.pool[key]
	if not list then
		list = {}
		self.pool[key] = list
	end
	local view = list[1]
	if not view then
		local model = mannequin(Skins.outfit(index, {}))
		view = viewport(collect(model.root), w / h, ANGLE.set)
		list[1] = view
	end
	view.Position = UDim2.fromOffset(x, y)
	view.Size = UDim2.fromOffset(w, h)
	view.BackgroundColor3 = color
	view.Parent = parent
	return view
end

-- одна вещь крупно
function Previews:item(parent, slot: string, id: string, x, y, w, h, color: Color3)
	return self:place(parent, `{slot}/{id}`, x, y, w, h, color, function(aspect)
		local outfit = table.clone(BASE)
		outfit[slot] = id
		local model, hands = mannequin(outfit,true)
		return viewport(collect(model.root, regions(model, hands)[slot]), aspect, ANGLE[slot])
	end)
end

-- аньюжка: шапка вместе с эффектом
function Previews:unusual(parent, hat: string, effect: string, x, y, w, h, color: Color3)
	return self:place(parent, `unusual/{hat}/{effect}`, x, y, w, h, color, function(aspect)
		local outfit = table.clone(BASE)
		outfit.head, outfit.effect = hat, effect
		local model, hands = mannequin(outfit,true)
		return viewport(collect(model.root, regions(model, hands).effect), aspect, ANGLE.effect)
	end)
end

-- ствол в раскраске, боком
function Previews:gun(parent, kind: string, skin: number, x, y, w, h, color: Color3, mods)
	local parts = {}
	for slot, id in mods or {} do
		table.insert(parts, tostring(slot).."="..tostring(id))
	end
	table.sort(parts)
	if kind=="revolver" or kind=="hunter" then table.insert(parts,tostring(require(script.Parent.Config).values.volt)) end
	local signature = table.concat(parts, ",")
	return self:place(parent, `gun/{kind}/{skin}/{signature}`, x, y, w, h, color, function(aspect)
		local root = Armory.model(kind, mods or {}, skin)
		return viewport(collect(root), aspect, ANGLE.gun)
	end)
end

return Previews
