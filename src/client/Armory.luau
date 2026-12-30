-- Локальная мастерская над картой для осмотра выбранного оружия.
local Config = require(script.Parent.Config)
local Guns = require(script.Parent.Guns)
local Mathx = require(script.Parent.Mathx)
local Node = require(script.Parent.Node)
local Skins = require(script.Parent.Skins)
local Stickman = require(script.Parent.Stickman)

local S = Mathx.S
local V = Vector3.new
local C = Color3.new
local abs, min, sin, tan, rad = math.abs, math.min, math.sin, math.tan, math.rad

local ORIGIN = V(0, 420, 0) -- метры
local FOV = 38

local Armory = {}
Armory.__index = Armory

-- Габариты ствола без рук и луча
function Armory.bounds(node): (Vector3, Vector3)
	local low, high = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	node:walk(CFrame.identity, Vector3.one, true, function(block, cf, scale, visible)
		if not visible then
			return
		end
		local half = block.size * scale / 2
		local r, u, b = cf.XVector, cf.YVector, cf.ZVector
		local reach = V(
			abs(r.X) * half.X + abs(u.X) * half.Y + abs(b.X) * half.Z,
			abs(r.Y) * half.X + abs(u.Y) * half.Y + abs(b.Y) * half.Z,
			abs(r.Z) * half.X + abs(u.Z) * half.Y + abs(b.Z) * half.Z)
		low = low:Min(cf.Position - reach)
		high = high:Max(cf.Position + reach)
	end)
	return low, high
end

-- В витрине тёмный металл чуть светлее и по-разному для разных деталей: иначе всё сливается в пятно
local LIFT = { metal = 0.16, accent = 0.52, wood = 0.2, mod = 0.08 }
local STEEL = C(0.62, 0.66, 0.76)

local function polish(node)
	for _, child in node.children do
		if child.role == "hand" then
			child.visible = false
		end
		local lift = child.size and LIFT[child.role]
		if lift and child.material ~= Enum.Material.Neon then
			local c = child.color
			if c.R * 0.3 + c.G * 0.6 + c.B * 0.1 < 0.35 then
				child.color = c:Lerp(STEEL, lift)
			end
		end
		polish(child)
	end
end

-- Ствол без рук, с обвесами и раскраской: для верстака и для картинок в меню
function Armory.model(gun: string, equipped: { [string]: string }, skin: number?)
	local root = Node.new()
	local parts = Guns[gun](root, Stickman.SKIN)
	Guns.attach(parts, gun, equipped)
	-- парные на витрине: второй чуть ниже и позади, иначе он целиком за первым
	if parts.guns then
		parts.guns[2].cf = CFrame.new(0, -0.075, 0.14) * parts.guns[2].cf
	end
	Skins.paint(parts.node, skin or Skins.selected(gun))
	polish(parts.node)
	if parts.beam then
		parts.beam.visible = true
		parts.beam.size = V(0.004, 0.004, 0.25)
		parts.beam.cf = CFrame.new(parts.emitter + V(0, 0, -0.125))
	end
	return root, parts
end

local function key_of(gun: string, equipped: { [string]: string }, paint: number?): string
	local names = {}
	for slot, mod in equipped do
		table.insert(names, slot .. "=" .. mod)
	end
	table.sort(names)
	return `{gun} {table.concat(names, " ")} {paint or Skins.selected(gun)}`
end

function Armory.new(parent: Instance)
	return setmetatable({
		parent = parent, shown = false, clock = 0, spin = 0,
	}, Armory)
end

-- Комната -------------------------------------------------------------------

local function block(folder: Instance, size: Vector3, at: Vector3, color: Color3, material: Enum.Material?)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = material or Enum.Material.SmoothPlastic
	part.Color = color
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size * S
	part.CFrame = Mathx.studs(CFrame.new(ORIGIN + at))
	part.Parent = folder
	return part
end

local function lamp(folder: Instance, at: Vector3, range: number, brightness: number, color: Color3)
	local holder = block(folder, V(0.02, 0.02, 0.02), at, color)
	holder.Transparency = 1
	local light = Instance.new("PointLight")
	light.Range = range * S
	light.Brightness = brightness
	light.Color = color
	light.Shadows = false
	light.Parent = holder
end

-- Верстак. Светлая середина остаётся свободной при любом повороте модели.
local function workbench(room)
	local rgb = Color3.fromRGB
	local black, iron, steel = rgb(22, 27, 32), rgb(39, 49, 56), rgb(74, 86, 91)
	local canvas, brass = rgb(48,43,43), rgb(173, 137, 82)
	local metal = Enum.Material.Metal
	local function box(x, y, z, w, h, d, color, material)
		-- Камера смещена влево из-за списка оружия. Компенсируем параллакс
		-- отдельно для дальней стены и предметов на переднем плане.
		local shift = if z < -1 then 0.24 else 0.1
		return block(room, V(w, h, d), V(x + shift, y, z), color, material)
	end

	box(0, 0, -1.88, 24, 8, 0.18, iron)
	box(0, 0, -1.73, 3.42, 3, 0.12, rgb(115,99,82))
	box(0, 1.21, -1.46, 3.55, 0.28, 0.65, black, metal)
	box(0, 1.05, -1.35, 2.45, 0.075, 0.38, iron)
	box(0, 1.006, -1.35, 2.32, 0.018, 0.31, rgb(255,202,79), Enum.Material.Neon)
	box(0, -0.85, -0.69, 20, 0.14, 2.1, steel, metal)
	box(0, -0.77, -0.55, 2.87, 0.02, 1.49, iron)
	box(0, -1.89, -0.6, 20, 2, 1.8, black)

	for _, side in { -1, 1 } do
		-- Боковые ниши с полками и запасными магазинами.
		local function shelf(x, y, z, w, h, d, color)
			box(side*x, y, z, w, h, d, color, metal)
		end
		shelf(1.76, 0, -1.51, 0.1, 3.4, 0.52, black)
		shelf(2.94, 0, -1.51, 0.12, 3.4, 0.52, black)
		for _, y in { -0.13, 0.65, 1.18 } do
			shelf(2.35, y, -1.47, 1.12, 0.07, 0.61, black)
		end
		for i = 0, 3 do
			local x = 1.96 + 0.145*i
			shelf(x, 0.12, -1.44, 0.106, 0.43, 0.23, iron)
			shelf(x, -0.07, -1.44, 0.125, 0.05, 0.26, black)
			shelf(x, 0.33, -1.44, 0.09, 0.047, 0.21, steel)
			shelf(x, 0.371, -1.44, 0.047, 0.038, 0.17, brass)
		end
		for i = 0, 2 do
			shelf(2.34, 0.75 + i*0.14, -1.45, 0.82, 0.12, 0.4, canvas)
			shelf(2.12, 0.75 + i*0.14, -1.24, 0.17, 0.065, 0.02, steel)
		end

		-- Полевые кейсы с утопленной ручкой, замками и усиленными углами.
		local cx = side * 2.03
		box(cx, -0.56, -0.76, 1.06, 0.44, 0.66, canvas, metal)
		box(cx, -0.445, -0.76, 1.08, 0.026, 0.68, black)
		for _, sign in { -1, 1 } do
			box(cx+sign*0.45, -0.56, -0.76, 0.09, 0.47, 0.69, iron)
			box(cx+sign*0.29, -0.47, -0.417, 0.095, 0.15, 0.038, black)
			box(cx+sign*0.29, -0.47, -0.39, 0.064, 0.096, 0.03, brass, metal)
			box(cx+sign*0.12, -0.56, -0.405, 0.04, 0.046, 0.09, steel)
		end
		box(cx, -0.56, -0.36, 0.26, 0.048, 0.05, black)
	end
	lamp(room, V(0.24, 0.78, -1.02), 2.75, 1.55, rgb(255,202,138))
	lamp(room, V(-0.55, 0.49, 0.95), 3.2, 0.78, rgb(255, 242, 222))
end

function Armory:build()
	local room = Instance.new("Model")
	room.Name = "Armory"
	workbench(room)
	self.room = room
	local blur = Instance.new("DepthOfFieldEffect")
	blur.FarIntensity = 0.48
	blur.NearIntensity = 0
	blur.InFocusRadius = 1.7
	blur.Enabled = false
	blur.Parent = workspace.CurrentCamera
	self.blur = blur
end

function Armory:show()
	if self.shown then return end
	if not self.room then self:build() end
	self.room.Parent = self.parent
	self.shown = true
	self.blur.Enabled = true
end

function Armory:hide()
	if not self.shown then return end
	self.shown = false
	self.spin = 0
	self.blur.Enabled = false
	self.room.Parent = nil
end

-- В кадре всегда одно оружие. Обновляем его при смене обвеса или скина.
function Armory:focus(id: string, equipped: { [string]: string }, paint: number?)
	local key = key_of(id, equipped, paint)
	local previous = self.gun
	if previous and previous.key == key then return end
	if previous then
		previous.root:destroy()
		previous.holder:Destroy()
	end
	if not previous or previous.id ~= id then
		self.spin = 0
		self.clock = 0
	end
	local holder = Instance.new("Model")
	holder.Name = id
	local root = Armory.model(id, equipped, paint)
	local low, high = Armory.bounds(root)
	self.gun = {
		key = key, id = id, root = root, holder = holder, center = (low + high) / 2,
		length = high.Z - low.Z, height = high.Y - low.Y,
	}
	holder.Parent = self.room
end

function Armory:drag(amount: number)
	self.spin += amount
end

function Armory:step(delta: number, camera: CFrame)
	self.clock += delta
	local gun = self.gun
	local k = self.fit * (1 - 0.045 * math.exp(-17 * self.clock))
	local flat = gun.id == "vector"
	local yaw = math.pi / 2 + self.spin + (if flat then 0 else sin(self.clock * 0.6) * 0.3)
	local base = CFrame.new(ORIGIN) * CFrame.Angles(if flat then 0 else 0.12, 0, 0) * CFrame.Angles(0, yaw, 0)
	gun.root.scale = V(k, k, k)
	gun.root:render(base * CFrame.new(-gun.center * k), gun.holder)
	self.blur.FocusDistance = (camera.Position - ORIGIN).Magnitude * S
end

-- Масштабируем только оружие, чтобы верстак не прыгал при смене модели.
function Armory:view(aspect: number, from: number, to: number, middle: number, tall: number): (CFrame, number)
	local distance = 3.2
	local height = 2 * tan(rad(FOV / 2)) * distance
	local width = height * aspect
	local gun = self.gun
	self.fit = min(width * (to - from) * 0.84 / gun.length, height * tall * 0.8 / gun.height, 2 / gun.length)
	return CFrame.new(ORIGIN + V((0.5 - (from + to) / 2) * width, (middle - 0.5) * height, distance)), FOV
end

return Armory
