-- Черепа убитых: чёрные, с красной обводкой и свечением (skull.gd)
local Mathx = require(script.Parent.Mathx)
local Node = require(script.Parent.Node)
local Marks = require(script.Parent.Marks)
local Audio = require(script.Parent.Audio)
local Sounds = require(script.Parent.Sounds)
local Fx = require(script.Parent.Fx)

local V = Vector3.new
local C = Color3.new
local S = Mathx.S
local randf_range = Mathx.randf_range
local rotZ, rotY = Mathx.rotZ, Mathx.rotY
local sin, min = math.sin, math.min

local TAKE = 0.55
local LIFE = 60.0
local HOVER = 0.65
local RED = C(1.0, 0.07, 0.05)

local Skulls = {}
Skulls.__index = Skulls
Skulls.RED = RED

-- Сам череп из блоков
function Skulls.build()
	local root = Node.new(nil)
	local bone = C(.035,.035,.045)
	local shade = C(.075,.07,.085)
	local pit = C(0.16, 0.0, 0.0)
	local fire = RED
	local function box(size, at, color, glow)
		local node = Node.box(root, size, at, color)
		if glow then
			node.material = Enum.Material.Neon
		end
		return node
	end
	box(V(0.4, 0.25, 0.34), V(0, 0.07, 0), bone)
	box(V(0.32, 0.07, 0.3), V(0, 0.225, 0.005), bone)
	box(V(0.42, 0.055, 0.05), V(0, 0.105, -0.165), shade)
	box(V(0.29, 0.1, 0.29), V(0, -0.09, -0.015), shade)
	box(V(0.23, 0.065, 0.24), V(0, -0.222, -0.02), bone)
	box(V(0.06, 0.09, 0.14), V(-0.115, -0.175, 0.03), bone)
	box(V(0.06, 0.09, 0.14), V(0.115, -0.175, 0.03), bone)
	for _, side in { -1, 1 } do
		box(V(0.12, 0.095, 0.02), V(0.09 * side, 0.033, -0.172), pit, true)
		local eye = box(V(0.06, 0.045, 0.02), V(0.082 * side, 0.028, -0.184), fire, true)
		eye.cf = eye.cf * rotZ(0.35 * side)
	end
	box(V(0.045, 0.06, 0.02), V(0, -0.055, -0.162), pit, true)
	for i = 0, 4 do
		local x = -0.09 + i * 0.045
		box(V(0.03, 0.045, 0.02), V(x, -0.138, -0.163), shade)
		box(V(0.026, 0.03, 0.02), V(x, -0.193, -0.142), shade)
	end
	for _, part in { { 0.085, 0.215, 0.5 }, { 0.062, 0.178, -0.45 }, { 0.078, 0.145, 0.35 } } do
		local crack = box(V(0.012, 0.05, 0.012), V(part[1], part[2], -0.171), fire, true)
		crack.cf = crack.cf * rotZ(part[3])
	end
	return root
end

local function ghost(folder, name)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.one * 0.1
	part.Parent = folder
	return part
end

local function light(parent, range: number, brightness: number)
	local lamp = Instance.new("PointLight")
	lamp.Color = RED
	lamp.Range = range * S
	lamp.Brightness = brightness
	lamp.Parent = parent
	return lamp
end

-- Ореол: круги один в другом, чем ближе к центру, тем плотнее
local function halo(part: Part, scale: number)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(1.35 * S * scale, 1.35 * S * scale)
	gui.StudsOffset = V(0, 0, -1.5*scale)
	gui.LightInfluence = 0
	gui.MaxDistance = 400
	gui.Parent = part
	local circles = {}
	for i = 1, 9 do
		local circle = Instance.new("Frame")
		circle.AnchorPoint = Vector2.new(0.5, 0.5)
		circle.Position = UDim2.fromScale(0.5, 0.5)
		local k = 1 - (i - 1) / 9
		circle.Size = UDim2.fromScale(k, k)
		circle.BackgroundColor3 = RED
		circle.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = circle
		circle.Parent = gui
		circles[i] = circle
	end
	return circles
end

function Skulls.glow(parent,scale)
 local core=ghost(parent,"SkullGlow")
 local circles=halo(core,scale)
 local lamp=light(core,2.8*scale,0)
 return core,circles,lamp
end

function Skulls.pulse(skull,pos,age,strength)
 local beat=.5+.5*sin(age*5)
 skull.core.CFrame=CFrame.new(pos*S)
 skull.lamp.Brightness=(1.4+beat*1.2)*strength
 local alpha=(.6+beat*.4)*strength
 for i,circle in skull.circles do
  circle.BackgroundTransparency=1-(if i>6 then .11 else .065)*alpha
 end
end

function Skulls.outline(holder)
 return Marks.outline(holder,RED)
end

function Skulls.new(world, folder: Instance)
	-- одна обводка на все черепа: видимые лежат в Seen, остальные в Hidden
	local seen = Instance.new("Model")
	seen.Name = "Seen"
	seen.Parent = folder
	local hidden = Instance.new("Model")
	hidden.Name = "Hidden"
	hidden.Parent = folder
	local line = Skulls.outline(seen)
	line.Enabled = true
	return setmetatable({
		world = world, folder = folder, list = {}, seen = seen, hidden = hidden, watched = 0, parts = {}, frames = {},
		sound = Audio.player(Sounds.skull_drop(), 0.0, "Hits", 4),
	}, Skulls)
end

-- Уронить череп в точке мира. id присылает сервер
function Skulls:drop(id: number, at: Vector3, value: number?)
	value = value or 1
	local holder = Instance.new("Model")
	holder.Name = "Skull"
	holder.Parent = self.hidden
	local model = Skulls.build()
	-- чем больше черепов в нём лежит, тем он крупнее
	model.scale = Vector3.one * (1.15 + min(value - 1, 8) * 0.09)
	model:render(CFrame.new(at), holder)

	local core,circles,lamp=Skulls.glow(self.folder,1)
 
if value > 1 then
		local tag = Instance.new("BillboardGui")
		tag.Size = UDim2.fromScale(1.4 * S, 0.45 * S)
		tag.StudsOffset = V(0, 0.55 * S, 0)
		tag.LightInfluence = 0
		tag.MaxDistance = 250
		tag.Parent = core
		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.Size = UDim2.fromScale(1, 1)
		text.Font = Enum.Font.GothamBlack
		text.TextScaled = true
		text.TextColor3 = C(1, 0.9, 0.88)
		text.TextStrokeColor3 = C(0.35, 0, 0)
		text.TextStrokeTransparency = 0
		text.Text = "x" .. value
		text.Parent = tag
	end

	local low = Instance.new("Attachment")
	local high = Instance.new("Attachment")
	low.Parent = core
	high.Parent = core
	low.Position = V(0, 0.25 * S, 0)
	high.Position = V(0, 2.85 * S, 0)
	local beam = Instance.new("Beam")
	beam.Attachment0 = low
	beam.Attachment1 = high
	beam.FaceCamera = true
	beam.Width0 = 0.2 * S
	beam.Width1 = 0.2 * S
	beam.Color = ColorSequence.new(RED)
	beam.Transparency = NumberSequence.new(0.2, 1)
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Segments = 1
	beam.Parent = core

	local hit = self.world:raycast(at, at - V(0, 30, 0))
	local floor_y = if hit then hit.position.Y else at.Y - 1.3
	local rings = {}
	for i, part in { { 1.3, 0.85 }, { 0.75, 0.75 } } do
		local ring = ghost(self.folder, "SkullRing")
		ring.Shape = Enum.PartType.Cylinder
		ring.Material = Enum.Material.Neon
		ring.Color = RED
		ring.Size = V(0.02, part[1] * S, part[1] * S)
		ring.Transparency = if i == 1 then 0.87 else 0.78
		ring.CFrame = CFrame.new(V(at.X, floor_y + 0.02 + i * 0.004, at.Z) * S) * CFrame.Angles(0, 0, math.pi / 2)
		rings[i] = ring
	end

	self.sound:play(at, 10, 0)
	table.insert(self.list, {
		id = id, pos = at, holder = holder, model = model, core = core, circles = circles, lamp = lamp, beam = beam,
		rings = rings, floor = floor_y, rise = 4.8, age = 0, pull = 0, flying = false, ember = 0,
	})
end

local function remove(skull)
	skull.holder:Destroy()
	skull.core:Destroy()
	for _, ring in skull.rings do
		ring:Destroy()
	end
end

function Skulls:clear()
	for _, skull in self.list do
		remove(skull)
	end
	table.clear(self.list)
end

function Skulls:find(id: number)
	for i, skull in self.list do
		if skull.id == id then
			return skull, i
		end
	end
	return nil
end

function Skulls:remove(id: number)
	local skull, i = self:find(id)
	if skull then
		remove(skull)
		table.remove(self.list, i)
	end
end

-- Череп кто-то взял: летит к нему. to() отдаёт, где он сейчас
function Skulls:take(id: number, to: () -> Vector3?, arrived: (() -> ())?)
	local skull = self:find(id)
	if skull then
		skull.taker, skull.arrived, skull.flying = to, arrived, true
		skull.beam.Enabled = false
		for _, ring in skull.rings do ring.Transparency = 1 end
	end
end

-- Обводим только те черепа, что видно из камеры (eye в метрах)
function Skulls:watch(eye: Vector3, count: number)
	for _ = 1, min(count, #self.list) do
		self.watched = self.watched % #self.list + 1
		local skull = self.list[self.watched]
		local seen = Marks.seen(self.world, eye, { skull.pos, skull.pos + V(0, 0.3, 0), skull.pos - V(0, 0.25, 0) })
		local parent = if seen then self.seen else self.hidden
		if skull.holder.Parent ~= parent then
			skull.holder.Parent = parent
		end
	end
end

function Skulls:sees(from: Vector3, target: Vector3): boolean
	return self.world:raycast(from, target) == nil
end

function Skulls:step(delta: number)
	for i = #self.list, 1, -1 do
		local skull = self.list[i]
		skull.age += delta
		if skull.flying then
			local target = skull.taker()
			skull.pull += delta * 40
			local done = target == nil
			if target then
				target += V(0, 0.1, 0)
				local way = target - skull.pos
				local reach = (4 + skull.pull) * delta
				skull.pos = if way.Magnitude <= reach then target else skull.pos + way.Unit * reach
				done = (target - skull.pos).Magnitude < TAKE or skull.pull > 80
			end
			if done then
				if skull.arrived then
					skull.arrived()
				end
				remove(skull)
				table.remove(self.list, i)
			end
			continue
		end
		local rest = skull.floor + HOVER + sin(skull.age * 2.6) * 0.07
		skull.rise -= 14 * delta
		local y = skull.pos.Y + skull.rise * delta
		if skull.rise < 0 and y <= rest then
			y = Mathx.move_toward(skull.pos.Y, rest, 1.2 * delta)
			skull.rise = 0
		end
		skull.pos = Mathx.withY(skull.pos, y)
		if skull.age > LIFE + 5 then
			remove(skull)
			table.remove(self.list, i)
		end
	end
end

-- Pickups keep simulating every tick. Only floating decorations are rate limited.
local emberColor = C(1, .25, .12)
local emberColors = {emberColor, emberColor, emberColor}

function Skulls:render(delta, camera, view, fov, scale, viewport)
	local parts, frames = self.parts, self.frames
	table.clear(parts)
	table.clear(frames)
	if #self.list == 0 then return end
	local slope = math.tan(math.rad(fov)*.5)
	local sx, sy = slope * viewport.X / math.max(viewport.Y, 1), slope / scale
	for _, skull in self.list do
		local to = camera - skull.pos
		local distance = to.Magnitude
		local p = view:VectorToObjectSpace(-to)
		local depth = 2 - p.Z
		local visible = depth > 0 and math.abs(p.X) < depth*sx+2 and math.abs(p.Y) < depth*sy+3
		-- Always track a flying pickup and catch up immediately on a camera turn.
		local interval = if skull.flying or distance < 5 then 0
			elseif not visible then .25 elseif distance > 25 then 1/15 else 1/40
		local elapsed = (skull.elapsed or 0) + delta
		local entering = visible and not skull.inView
		skull.inView = visible
		if not entering and elapsed < interval then
			skull.elapsed = elapsed
			continue
		end
		-- Stagger groups dropped together instead of updating every model on one frame.
		skull.elapsed = if interval == 0 then 0 elseif entering or not skull.lastDraw
			then interval * ((skull.id * .618034) % 1) else elapsed % interval
		skull.model.visible = not (skull.age > LIFE - 6 and skull.age % 0.3 >= 0.2)
		skull.model.cf = rotY(math.atan2(-to.X, -to.Z) + sin(skull.age * 1.7) * 0.45) * rotZ(sin(skull.age * 2.1) * 0.08)
		skull.model:queueRender(CFrame.new(skull.pos), skull.holder, parts, frames)
		Skulls.pulse(skull,skull.pos,skull.age,1)
		if visible and distance < 45 then
			local rate = if distance < 8 then 13 elseif distance < 20 then 8 else 3
			skull.ember += math.min(skull.age - (skull.lastDraw or skull.age), .1) * rate
			if skull.ember >= 1 then
				skull.ember -= 1
				local out = V(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))
				Fx.bit({
					pos = skull.pos + Mathx.normalized(out) * randf_range(0, 0.3),
					vel = V(randf_range(-0.15, 0.15), 1, randf_range(-0.15, 0.15)) * randf_range(0.15, 0.5),
					gravity = V(0, 0.6, 0), size = V(0.028, 0.028, 0.028) * randf_range(0.4, 1), life = 1.1,
					colors = emberColors,
				})
			end
		end
		skull.lastDraw = skull.age
	end
	if #parts > 0 then workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged) end
end

return Skulls
