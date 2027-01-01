-- Модели из блоков: дерево узлов, как Node3D в Godot. Размеры и позы в метрах
local Mathx = require(script.Parent.Mathx)
local S = Mathx.S

local Node = {}
Node.__index = Node

function Node.new(parent)
	local node = setmetatable({ cf = CFrame.identity, scale = nil, visible = true, children = {} }, Node)
	if parent then
		table.insert(parent.children, node)
		node.parent = parent
	end
	return node
end

-- Блок: size в метрах, at: позиция относительно родителя
function Node.box(parent, size: Vector3, at: Vector3, color: Color3, role: string?)
	local node = Node.new(parent)
	node.size = size
	node.cf = CFrame.new(at)
	node.color = color
	node.base = color
	node.role = role or "metal"
	node.alpha = 0
	node.material = Enum.Material.SmoothPlastic
	return node
end

function Node:add(child)
	table.insert(self.children, child)
	child.parent = self
end

function Node:remove()
	local list = self.parent.children
	local at = table.find(list, self)
	if at then
		table.remove(list, at)
	end
	self:destroy()
end

function Node:destroy()
	if self.part then
		self.part:Destroy()
		self.part = nil
		self.printLayer = nil
	end
	for _, child in self.children do
		child:destroy()
	end
end

-- Где узел в мире, если корень стоит в root
local function transform(node, root)
	if not node then return root, Vector3.one end
	local cf, scale = transform(node.parent, root)
	local localCF = node.cf
	local pose = if scale == Vector3.one then cf * localCF else cf * (localCF.Rotation + localCF.Position * scale)
	return pose, if node.scale then scale * node.scale else scale
end

function Node:world(root: CFrame): CFrame
	local cf = transform(self, root)
	return cf
end

-- Обходит все блоки: fn(node, мировой CFrame, масштаб, виден ли)
local function setAlpha(node, alpha)
	node.part.Transparency = alpha
	node.drawn.alpha = alpha
	local printLayer = node.printLayer
	if printLayer then
		if printLayer:IsA("Decal") then printLayer.Transparency = alpha
		else printLayer.Enabled = alpha < .5 end
	end
end

local function hideBranch(node)
	if not node.rendered then return end
	node.rendered = false
	if node.part then
		setAlpha(node, 1)
	end
	for _, child in node.children do hideBranch(child) end
end

function Node:walk(parent_cf: CFrame, scale: Vector3, shown: boolean, fn, rendering: boolean?, hitTest: boolean?, fade: number?)
	if hitTest and (self.nohit or self.cosmetic) then return end
	if rendering then
		if not self.visible or self.viewFade == 1 then hideBranch(self) return end
		fade = self.viewFade or fade
		self.rendered = true
	end
	local cf = if scale == Vector3.one then parent_cf * self.cf else parent_cf * (self.cf.Rotation + self.cf.Position * scale)
	local visible = shown and self.visible
	if self.size then
		if self.visualGrow and not hitTest and self.size.X>0 and self.size.Y>0 and self.size.Z>0 then
   fn(self,cf*CFrame.new(self.visualShift*scale),scale*(Vector3.one+self.visualGrow/self.size),visible,fade)
  else
   fn(self, cf, scale, visible, fade)
  end
	end
	if #self.children > 0 then
		local inner = if self.scale then scale * self.scale else scale
		for _, child in self.children do
			child:walk(cf, inner, visible, fn, rendering, hitTest, fade)
		end
	end
end

local function makePart(node, folder)
	local part = Instance.new("Part")
	part.Anchored = true
	if node.primitive then part.Shape=node.primitive end
	if node.oval then
		local mesh=Instance.new("SpecialMesh")
		mesh.MeshType=Enum.MeshType.Sphere
		part.Size=Vector3.one
		mesh.Parent=part
		node.mesh=mesh
	end
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = node.material
	part.Color = node.color
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CastShadow = node.size.X * node.size.Y > 0.004
	if node.decorate then node.printLayer = node.decorate(part) end
	part.Parent = folder
	return part
end

local parts, frames = table.create(128), table.create(128)

-- Ставит все части модели на место
function Node:queueRender(root: CFrame, folder: Instance, parts, frames)
	self:walk(root, Vector3.one, true, function(node, cf, scale, visible, fade)
		local part = node.part
		if not part then
			part = makePart(node, folder)
			node.part = part
			node.drawn = {}
		end
		local drawn = node.drawn
		local alpha = if visible then node.alpha else 1
		if fade then alpha += (1-alpha)*fade end
		if drawn.alpha ~= alpha then
			setAlpha(node, alpha)
		end
		if drawn.color ~= node.color then
			drawn.color = node.color
			part.Color = node.color
		end
		if drawn.material ~= node.material then
			drawn.material = node.material
			part.Material = node.material
		end
		if drawn.reflect ~= node.reflect then
			drawn.reflect = node.reflect
			part.Reflectance = node.reflect or 0
		end
		if not visible then
			return
		end
		local size = node.size * scale * S
		if drawn.size ~= size then
			drawn.size = size
			if node.oval then node.mesh.Scale=size else part.Size = size end
		end
		table.insert(parts, part)
		table.insert(frames, Mathx.studs(cf))
	end, true)
end

function Node:render(root: CFrame, folder: Instance)
	table.clear(parts)
	table.clear(frames)
	self:queueRender(root, folder, parts, frames)
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Node
