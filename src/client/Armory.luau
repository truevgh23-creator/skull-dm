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

local Armory = {effectOrigin=ORIGIN}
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
	local metal=Enum.Material.Metal
	local amber=rgb(255,182,79)
	-- Recessed range bay, kept clear around the turntable.
	local function box(x,y,z,w,h,d,color,material)
		return block(room,V(w,h,d),V(x+.24,y,z),color,material)
	end
	box(0,0,-2.36,26,10,.16,black)
	for i=-5,5 do
		box(i*.97,0,-2.22,.96,4,.10,if i==0 then rgb(75,81,91) else rgb(61,67,77))
	end
	box(0,-.96,-1,22,.12,4,iron)
	box(0,-.85,-2.08,22,.10,.08,black)
	for _,side in {-1,1} do
		local x=side*1.93
		box(x,0,-1.99,.16,3,.32,black,metal)
		box(x,.58,-1.77,.49,.10,.15,iron)
		box(x,.565,-1.687,.36,.031,.023,amber,Enum.Material.Neon)
		box(side*1.57,-.895,-1.10,.046,.008,1.96,rgb(176,126,56))
		-- Matte silhouettes at the edges, away from the gun.
		for i=0,1 do
			local px=x+side*(i*.52-.17)
			local z=-1.52-i*.16
			if side>0 then
				box(px,-.58,z,.038,.64,.04,black)
				box(px,-.16,z,.31,.46,.045,steel)
				box(px,.13,z,.16,.13,.045,steel)
				box(px,-.14,z+.027,.19,.28,.012,iron)
				box(px,-.12,z+.036,.055,.07,.009,rgb(146,123,93))
			else
				for j=0,i do
					local y=-.72+j*.36
					box(px,y,z,.50,.35,.42,iron)
					box(px,y+.11,z,.51,.024,.43,black)
					box(px,y+.03,z+.22,.15,.035,.025,steel)
				end
			end
		end
	end
	lamp(room,V(.24,.22,-1.42),2.55,1.24,rgb(209,222,255))
	lamp(room,V(-.55,.55,1.02),3.25,.84,rgb(235,240,255))
	lamp(room,V(.35,.68,-.46),1.46,1.38,rgb(255,185,108))
end

function Armory:build()
	local room = Instance.new("Model")
	room.Name = "Armory"
	workbench(room)
	self.room = room
	local blur = Instance.new("DepthOfFieldEffect")
	blur.FarIntensity = 0.63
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

function Armory:clearDisplay()
	if not self.gun then return end
	self.gun.root:destroy()
	self.gun.holder:Destroy()
	self.gun=nil
	self.spin=0
end

function Armory:drag(amount: number)
	self.spin += amount
end

function Armory:step(delta: number, camera: CFrame)
	self.clock += delta
	self.blur.FocusDistance = (camera.Position - ORIGIN).Magnitude * S
	local gun = self.gun
	if not gun then return end
	local k = self.fit * (1 - 0.045 * math.exp(-17 * self.clock))
	local flat = gun.id == "vector"
	local yaw = math.pi / 2 + self.spin + (if flat then 0 else sin(self.clock * 0.6) * 0.3)
	local base = CFrame.new(ORIGIN) * CFrame.Angles(if flat then 0 else 0.12, 0, 0) * CFrame.Angles(0, yaw, 0)
	gun.root.scale = V(k, k, k)
	gun.root:render(base * CFrame.new(-gun.center * k), gun.holder)
end

-- Масштабируем только оружие, чтобы верстак не прыгал при смене модели.
function Armory:view(aspect: number, from: number, to: number, middle: number, tall: number): (CFrame, number)
	local distance = 3.2
	local height = 2 * tan(rad(FOV / 2)) * distance
	local width = height * aspect
	local gun = self.gun
	if gun then self.fit = min(width * (to - from) * 0.84 / gun.length, height * tall * 0.8 / gun.height, 2.65 / gun.length) end
	return CFrame.new(ORIGIN + V((0.5 - (from + to) / 2) * width, (middle - 0.5) * height, distance)), FOV
end

return Armory
