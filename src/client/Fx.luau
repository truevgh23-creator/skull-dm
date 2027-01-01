-- Эффекты: вспышки, трассеры, гильзы, куски, дым и искры. Части берутся из запаса
local Mathx = require(script.Parent.Mathx)

local S = Mathx.S
local V = Vector3.new

local Fx = {}

local folder, world
local pool = { Block = {}, Ball = {} }
local beams = {} -- свой запас под трассеры, чтобы их цвет никто не перекрасил
local TRACER = Color3.new(1, 0.82, 0.35)
local temps = {} -- { part, left }
local drops = {}
local bits = {} -- частицы
local moving, transforms = {}, {}
local puffs = {}
local streaks = {} -- гаснущие лучи: рельса и след клинка
local blasts = {} -- растущие шары взрыва

-- Убрать всё летящее (новый матч)
function Fx.clear()
	for _, list in { temps, drops, puffs, bits, streaks, blasts } do
		for _, item in list do
			item.left, item.life, item.age = 0, 0, 1e9
		end
	end
	Fx.update(0)
end

function Fx.init(parent: Instance, map)
	folder = parent
	world = map
end

local function take(shape: string): BasePart
	local part = table.remove(pool[shape])
	if not part then
		part = Instance.new("Part")
		part.Shape = if shape == "Ball" then Enum.PartType.Ball else Enum.PartType.Block
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part:SetAttribute("shape", shape)
	end
	part.Transparency = 0
	part.Parent = folder
	return part
end

local function give(part: BasePart)
	part.Parent = nil
	table.insert(pool[part:GetAttribute("shape")], part)
end

local function paint(part: BasePart, color: Color3, neon: boolean)
	part.Color = color
	part.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
end

function Fx.flash(at: Vector3, radius: number, color: Color3, life: number)
	local part = take("Ball")
	paint(part, color, true)
	part.Size = Vector3.one * radius * 2 * S
	part.CFrame = CFrame.new(at * S)
	table.insert(temps, { part = part, left = life })
end

local function beam(part: BasePart, from: Vector3, to: Vector3, thick: number)
	local length = (to - from).Magnitude
	local up = if math.abs((to - from).Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	part.Size = V(thick, thick, length) * S
	part.CFrame = CFrame.lookAt((from + to) / 2 * S, to * S, up)
end

function Fx.tracer(from: Vector3, to: Vector3)
	if (to - from).Magnitude < 0.1 then
		return
	end
	local part = table.remove(beams)
	if not part then
		part = Instance.new("Part")
		part.Name = "Tracer"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = TRACER
	end
	part.Parent = folder
	beam(part, from, to, 0.02)
	table.insert(temps, { part = part, left = 0.035, beam = true })
end

-- Летящий кусок: падает, крутится, ложится на пол
function Fx.drop(size: Vector3, at: CFrame, velocity: Vector3, color: Color3, neon: boolean, life: number, clink, spin: Vector3?)
	local part = take("Block")
	paint(part, color, neon)
	part.Size = size * S
	part.CFrame = Mathx.studs(at)
	local hit = world:raycast(at.Position, at.Position - V(0, 30, 0))
	table.insert(drops, {
		part = part, cf = at, velocity = velocity,
		spin = spin or V(Mathx.randf_range(-9, 9), Mathx.randf_range(-9, 9), Mathx.randf_range(-9, 9)),
		floor = if hit then hit.position.Y + size.X * 0.5 else 0, life = life, clink = clink,
	})
end

function Fx.smoke(at: Vector3, forward: Vector3)
	for _ = 1, 6 do
		local part = take("Ball")
		paint(part, Color3.new(0.75, 0.73, 0.7), false)
		local from = at + forward * Mathx.randf_range(0.1, 0.5)
		local drift = forward * Mathx.randf_range(0.3, 0.9)
			+ V(Mathx.randf_range(-0.2, 0.2), Mathx.randf_range(0.1, 0.45), Mathx.randf_range(-0.2, 0.2))
		part.Transparency = 0.6
		part.Size = Vector3.one * 0.1 * S
		part.CFrame = CFrame.new(from * S)
		table.insert(puffs, { part = part, from = from, drift = drift, grow = Mathx.randf_range(2.5, 4.5), age = 0 })
	end
end

-- Частица: pos, vel, gravity, size, life, colors (3 цвета по ходу жизни), shrink, align
function Fx.bit(p)
	local part = take("Block")
	paint(part, p.colors[1], true)
	part.Size = p.size * S
	part.CFrame = CFrame.new(p.pos * S)
	p.part = part
	p.solidColor = p.colors[1] == p.colors[2] and p.colors[2] == p.colors[3]
	p.age = 0
	table.insert(bits, p)
end

-- Луч, который тает: рельсотрон и след катаны
function Fx.streak(from: Vector3, to: Vector3, color: Color3, thick: number, life: number)
	if (to - from).Magnitude < 0.02 then
		return
	end
	local part = take("Block")
	paint(part, color, true)
	beam(part, from, to, thick)
	table.insert(streaks, { part = part, left = life, life = life, thick = thick * S, length = (to - from).Magnitude * S })
end

-- Взрыв: вспышка, растущий шар огня, искры, дым и куски
function Fx.explosion(at: Vector3, radius: number)
	local r = Mathx.randf_range
	for i, layer in { { Color3.new(1, 0.96, 0.75), 0.45, 0.14 }, { Color3.new(1, 0.6, 0.12), 0.75, 0.28 },
		{ Color3.new(0.9, 0.22, 0.05), 0.95, 0.4 } } do
		local part = take("Ball")
		paint(part, layer[1], true)
		part.Size = Vector3.one * 0.2 * S
		part.CFrame = CFrame.new(at * S)
		table.insert(blasts, { part = part, age = 0, life = layer[3], size = radius * layer[2], start = 0.12 + i * 0.05 })
	end
	for _ = 1, 36 do
		local way = V(r(-1, 1), r(-0.3, 1), r(-1, 1)).Unit
		Fx.bit({
			pos = at + way * 0.3, vel = way * r(5, 13), gravity = V(0, -11, 0), size = Vector3.one * r(0.06, 0.16),
			life = r(0.3, 0.7), shrink = true,
			colors = { Color3.new(1, 0.9, 0.5), Color3.new(1, 0.45, 0.08), Color3.new(0.35, 0.08, 0.04) },
		})
	end
	for _ = 1, 14 do
		local part = take("Ball")
		paint(part, Color3.new(0.22, 0.2, 0.19), false)
		local from = at + V(r(-0.4, 0.4), r(-0.2, 0.5), r(-0.4, 0.4)) * radius * 0.35
		part.Transparency = 0.6
		part.Size = Vector3.one * 0.1 * S
		part.CFrame = CFrame.new(from * S)
		table.insert(puffs, { part = part, from = from, drift = V(r(-0.9, 0.9), r(0.3, 1.5), r(-0.9, 0.9)), grow = r(8, 15), age = 0 })
	end
	for _ = 1, 10 do
		local size = r(0.05, 0.14)
		Fx.drop(Vector3.one * size, CFrame.new(at + V(0, 0.2, 0)), V(r(-6, 6), r(3, 9), r(-6, 6)), Color3.new(0.16, 0.14, 0.13),
			false, r(1.0, 2.2))
	end
end

-- Струя огнемёта. reach: до стены или на всю длину
function Fx.flames(from: Vector3, forward: Vector3, reach: number, carry: Vector3)
	local r = Mathx.randf_range
	for _ = 1, 7 do
		local way = (forward + V(r(-1, 1), r(-1, 1), r(-1, 1)) * 0.13).Unit
		local speed = r(13, 19)
		local size = r(0.09, 0.3)
		Fx.bit({
			pos = from + way * r(0, 0.6), vel = way * speed + carry, gravity = V(0, 3, 0), size = V(size, size, size),
			life = math.min(reach / speed, 0.6) * r(0.7, 1), fade = true,
			colors = { Color3.new(1, 0.95, 0.55), Color3.new(1, 0.45, 0.06), Color3.new(0.45, 0.09, 0.03) },
		})
	end
end

-- Lists are visited backwards; the swapped-in tail was already updated.
local function recycle(list, index)
	local n = #list
	list[index] = list[n]
	list[n] = nil
end

function Fx.update(delta: number)
	for i = #streaks, 1, -1 do
		local s = streaks[i]
		s.left -= delta
		if s.left <= 0 then
			give(s.part)
			recycle(streaks, i)
			continue
		end
		local k = s.left / s.life
		s.part.Transparency = 1 - k
		local w = s.thick * (0.35 + 0.65 * k)
		s.part.Size = V(w, w, s.length)
	end
	for i = #blasts, 1, -1 do
		local b = blasts[i]
		b.age += delta
		local k = b.age / b.life
		if k >= 1 then
			give(b.part)
			recycle(blasts, i)
			continue
		end
		local eased = 1 - (1 - k) ^ 3
		b.part.Size = Vector3.one * Mathx.lerp(b.start, b.size, eased) * 2 * S
		b.part.Transparency = k ^ 1.5
	end
	for i = #temps, 1, -1 do
		local t = temps[i]
		t.left -= delta
		if t.left <= 0 then
			if t.beam then
				t.part.Parent = nil
				table.insert(beams, t.part)
			else
				give(t.part)
			end
			recycle(temps, i)
		end
	end
	for i = #drops, 1, -1 do
		local d = drops[i]
		d.life -= delta
		if d.life <= 0 then
			give(d.part)
			recycle(drops, i)
			continue
		end
		if d.velocity == Vector3.zero then
			continue
		end
		d.velocity -= V(0, 18 * delta, 0)
		local pos = d.cf.Position + d.velocity * delta
		local rot = d.cf.Rotation * CFrame.Angles(d.spin.X * delta, d.spin.Y * delta, d.spin.Z * delta)
		if pos.Y <= d.floor then
			pos = V(pos.X, d.floor, pos.Z)
			local _, yaw = rot:ToEulerAnglesYXZ()
			rot = Mathx.rotY(yaw) * Mathx.rotZ(math.pi / 2)
			d.velocity = Vector3.zero
			if d.clink then
				d.clink.pitch_scale = Mathx.randf_range(0.9, 1.1)
				d.clink:play()
			end
		end
		d.cf = CFrame.new(pos) * rot
		d.part.CFrame = Mathx.studs(d.cf)
	end
	for i = #puffs, 1, -1 do
		local p = puffs[i]
		p.age += delta
		local k = p.age / 0.7
		if k >= 1 then
			give(p.part)
			recycle(puffs, i)
			continue
		end
		local eased = 1 - (1 - k) ^ 2
		p.part.CFrame = CFrame.new((p.from + p.drift * eased) * S)
		p.part.Size = Vector3.one * 0.1 * Mathx.lerp(1, p.grow, k) * S
		p.part.Transparency = Mathx.lerp(0.6, 1, k)
	end
	table.clear(moving)
	table.clear(transforms)
	for i = #bits, 1, -1 do
		local p = bits[i]
		p.age += delta
		local k = p.age / p.life
		if k >= 1 then
			give(p.part)
			recycle(bits, i)
			continue
		end
		p.vel += p.gravity * delta
		p.pos += p.vel * delta
		if not p.solidColor then
			local a, b, c = p.colors[1], p.colors[2], p.colors[3]
			p.part.Color = if k < 0.5 then a:Lerp(b, k * 2) else b:Lerp(c, (k - 0.5) * 2)
		end
		if p.fade then
			p.part.Transparency = math.max(0, (k - 0.6) / 0.4)
		end
		if p.shrink then
			p.part.Size = p.size * (1 - 0.9 * k) * S
		end
		local slot = #moving + 1
		moving[slot] = p.part
		transforms[slot] = if p.align and p.vel.Magnitude > 0.01
			then CFrame.lookAt(p.pos * S, (p.pos + p.vel) * S) * CFrame.Angles(math.pi / 2, 0, 0)
			else CFrame.new(p.pos * S)
	end
	if #moving > 0 then
		workspace:BulkMoveTo(moving, transforms, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Фонарик под вспышки
function Fx.lamp(range: number, color: Color3)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Transparency = 1
	part.Size = Vector3.one * 0.2
	part.Parent = folder
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = math.min(range * S, 60)
	light.Brightness = 0
	light.Enabled = false
	light.Parent = part
	return function(at: Vector3?, energy: number)
		light.Enabled = energy > 0.01
		if light.Enabled and at then
			part.CFrame = CFrame.new(at * S)
			light.Brightness = energy * 0.7
		end
	end
end

function Fx.lightning(at,col,count)
 for i=1,count do
  local theta=math.pi*2*i/count
  local dir=V(math.cos(theta),0,math.sin(theta))
  local src=at+dir*.15
  for j=1,7 do
   local dst=at+dir*(j*.38)+V(math.random()*.55-.275,j*.38+math.random()*.55,math.random()*.55-.275)
   Fx.streak(src,dst,col,.048,.26+j*.025)
   if j%3==0 then Fx.streak(dst,dst+dir*.7+V(0,.35,0),col,.024,.22) end
   src=dst
  end
 end
 Fx.flash(at,.8,col,.23)
end
return Fx
