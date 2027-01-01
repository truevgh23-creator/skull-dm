-- Рисование на экране «как draw_* в Godot»: каждый кадр заново, из запаса рамок
local Canvas = {}
Canvas.__index = Canvas

local Theme = require(script.Parent.Theme)

-- размер интерфейса: меню и всё, что поверх игры (прицел не трогаем, его настраивают сами)
Canvas.UI = 0.86

-- centered: начало координат в центре экрана (для прицела, чтобы он не плавал на пиксель)
function Canvas.new(gui: ScreenGui, centered: boolean?)
	local root = Instance.new("Frame")
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(1152, 648)
	if centered then
		root.Position = UDim2.fromScale(0.5, 0.5)
		root.Size = UDim2.fromOffset(0, 0)
		root.ZIndex = 2
	end
	root.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = root
	return setmetatable({ root = root, centered = centered, scale = scale, k = 1, w = 1152, h = 648, z = 0, pools = {}, used = {} }, Canvas)
end

function Canvas:begin(viewport: Vector2)
	local k = math.max(math.min(viewport.X / 1152, viewport.Y / 648), 0.2)
	if not self.centered then
		k *= Canvas.UI
	end
	self.k = k
	self.w, self.h = viewport.X / k, viewport.Y / k
	self.scale.Scale = k
	if not self.centered then
		self.root.Size = UDim2.fromOffset(self.w, self.h)
	end
	self.z = 0
	table.clear(self.used)
end

local function set(item, property: string, value)
	if item.cache[property] ~= value then
		item.cache[property] = value
		item.object[property] = value
	end
end

function Canvas:take(kind: string)
	local pool = self.pools[kind]
	if not pool then
		pool = {}
		self.pools[kind] = pool
	end
	local index = (self.used[kind] or 0) + 1
	self.used[kind] = index
	local item = pool[index]
	if not item then
		local object
		if kind == "sprite" then
			object = Instance.new("ImageLabel")
			object.BackgroundTransparency = 1
			item = { object = object, cache = {} }
		elseif kind == "text" then
			object = Instance.new("TextLabel")
			object.BackgroundTransparency = 1
			object.FontFace = Theme.Bold
			local stroke = Instance.new("UIStroke")
			stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
			stroke.Color = Color3.new(0, 0, 0)
			stroke.Parent = object
			item = { object = object, cache = {}, stroke = { object = stroke, cache = {} } }
		else
			object = Instance.new("Frame")
			object.BorderSizePixel = 0
			item = { object = object, cache = {} }
			if kind == "round" then
				local corner = Instance.new("UICorner")
				corner.CornerRadius = UDim.new(1, 0)
				corner.Parent = object
			elseif kind == "tile" or kind == "feed" or kind == "ammo" then
				local corner = Instance.new("UICorner")
				corner.CornerRadius = UDim.new(0, if kind == "feed" then 5 else 7)
				corner.Parent = object
				if kind == "ammo" then
					local gradient = Instance.new("UIGradient")
					gradient.Rotation = -90
					gradient.Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0),
						NumberSequenceKeypoint.new(0.72, 0.12),
						NumberSequenceKeypoint.new(1, 0.5),
					})
					gradient.Parent = object
				end
			elseif kind == "fade" then
				local gradient = Instance.new("UIGradient")
				gradient.Transparency = NumberSequence.new(0, 1)
				gradient.Parent = object
				item.gradient = { object = gradient, cache = {} }
			end
		end
		object.Parent = self.root
		pool[index] = item
	end
	self.z += 1
	set(item, "ZIndex", self.z)
	set(item, "Visible", true)
	return item
end

function Canvas:sprite(content, offset, rect, x, y, size, alpha)
	local item = self:take("sprite")
	set(item, "ImageContent", content)
	set(item, "ImageRectOffset", offset)
	set(item, "ImageRectSize", rect)
	set(item, "Position", UDim2.fromOffset(x, y))
	set(item, "Size", UDim2.fromOffset(size, size))
	set(item, "ImageTransparency", 1-alpha)
	return item.object.IsLoaded
end

function Canvas:pickupRows(rows,x,y,size,alpha)
	local item=self:take("pickup")
	local root=item.object
	root.BackgroundTransparency=1
	set(item,"Position",UDim2.fromOffset(x,y))
	set(item,"Size",UDim2.fromOffset(size,size))
	if item.rows~=rows then
		root:ClearAllChildren()
		item.rows=rows
		item.alpha=nil
		item.strips={}
		for i,row in rows do
			local strip=Instance.new("Frame")
			strip.BackgroundColor3=Color3.new(1,1,1)
			strip.BorderSizePixel=0
			strip.Position=UDim2.fromScale(row[1]/2,row[2]/32)
			strip.Size=UDim2.fromScale(.5,1/32)
			local gradient=Instance.new("UIGradient")
			gradient.Color=row[3]
			gradient.Transparency=row[4]
			gradient.Parent=strip
			strip.Parent=root
			item.strips[i]=strip
		end
	end
	if item.alpha~=alpha or item.depth~=self.z then
		for _,strip in item.strips do
			strip.BackgroundTransparency=1-alpha
			strip.ZIndex=self.z
		end
		item.alpha,item.depth=alpha,self.z
	end
end

function Canvas:finish()
	for kind, pool in self.pools do
		for i = (self.used[kind] or 0) + 1, #pool do
			set(pool[i], "Visible", false)
		end
	end
end

function Canvas:rect(x: number, y: number, w: number, h: number, color: Color3, alpha: number?, kind: string?)
	local item = self:take(kind or "rect")
	set(item, "Position", UDim2.fromOffset(x, y))
	set(item, "Size", UDim2.fromOffset(w, h))
	set(item, "Rotation", 0)
	set(item, "AnchorPoint", Vector2.zero)
	set(item, "BackgroundColor3", color)
	set(item, "BackgroundTransparency", 1 - (alpha or 1))
	return item
end

-- Контур лежит на плитке нужного слота и не меняет ни её размер, ни хитбокс.
function Canvas:slot(x, y, size, selected, color)
	local tile = self:rect(x, y, size, size, Theme.Navy, 0.65, "gearTile")
	if not tile.edge then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, ({3,19,7})[Theme.Edition])
		corner.Parent = tile.object
		local edge = Instance.new("UIStroke")
		edge.Thickness = 2
		edge.Parent = tile.object
		tile.edge = { object = edge, cache = {} }
	end
	set(tile.edge, "Enabled", selected)
	if selected then set(tile.edge, "Color", color or Theme.Text) end
end

function Canvas:frame(x: number, y: number, w: number, h: number, color: Color3, alpha: number?, width: number)
	local half = width / 2
	self:rect(x - half, y - half, w + width, width, color, alpha)
	self:rect(x - half, y + h - half, w + width, width, color, alpha)
	self:rect(x - half, y + half, width, h - width, color, alpha)
	self:rect(x + w - half, y + half, width, h - width, color, alpha)
end

function Canvas:line(x1: number, y1: number, x2: number, y2: number, color: Color3, alpha: number?, width: number, upright: boolean?)
	local dx, dy = x2 - x1, y2 - y1
	local length = math.sqrt(dx * dx + dy * dy)
	local item = self:take("rect")
	set(item, "AnchorPoint", Vector2.new(0.5, 0.5))
	set(item, "Position", UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2))
	-- Keep edge strips inside the viewport even before Roblox applies Rotation.
	set(item, "Size", if upright then UDim2.fromOffset(width,length) else UDim2.fromOffset(length,width))
	set(item, "Rotation", math.deg(math.atan2(dy, dx)) - (if upright then 90 else 0))
	set(item, "BackgroundColor3", color)
	set(item, "BackgroundTransparency", 1 - (alpha or 1))
end

function Canvas:circle(x: number, y: number, r: number, color: Color3, alpha: number?)
	local item = self:take("round")
	set(item, "Position", UDim2.fromOffset(x - r, y - r))
	set(item, "Size", UDim2.fromOffset(r * 2, r * 2))
	set(item, "BackgroundColor3", color)
	set(item, "BackgroundTransparency", 1 - (alpha or 1))
end

-- Two clipped circular strokes. Only the gradient turns, so the track
-- never accumulates opacity at the joints between line segments.
local function ringStroke(parent, offset, width, tint, transparency)
	local disc = Instance.new("Frame")
	disc.BackgroundTransparency = 1
	disc.BorderSizePixel = 0
	disc.Size = UDim2.fromOffset(36, 36)
	disc.Position = UDim2.fromOffset(offset, 4)
	disc.Parent = parent
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = disc
	local edge = Instance.new("UIStroke")
	edge.Thickness = width
	edge.Color = tint
	edge.Transparency = transparency
	edge.Parent = disc
	return edge
end

function Canvas:actionRing(fraction, tint)
	local item = self:rect(-22, -22, 44, 44, tint, 0, "actionRing")
	if not item.halves then
		item.halves = {}
		ringStroke(item.object, 4, 2, Color3.fromRGB(113, 127, 141), .46)
		local mask = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(.495, 0),
			NumberSequenceKeypoint.new(.505, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		for i = 1, 2 do
			local x = if i == 1 then 22 else 0
			local clip = Instance.new("Frame")
			clip.BackgroundTransparency = 1
			clip.Size = UDim2.fromOffset(22, 44)
			clip.Position = UDim2.fromOffset(x, 0)
			clip.ClipsDescendants = true
			clip.ZIndex = 2
			clip.Parent = item.object
			local edge = ringStroke(clip, 4 - x, 2.5, tint, 0)
			local gradient = Instance.new("UIGradient")
			gradient.Transparency = mask
			gradient.Parent = edge
			item.halves[i] = {clip = clip, edge = edge, gradient = gradient}
		end
	end
	local degrees = math.clamp(fraction, 0, 1) * 360
	for i, half in item.halves do
		local start = (i - 1) * 180
		half.clip.Visible = degrees > start
		half.edge.Color = tint
		half.gradient.Enabled = degrees < start + 180
		half.gradient.Rotation = math.clamp(degrees, start, start + 180)
	end
end

function Canvas:arc(x: number, y: number, r: number, from: number, to: number, steps: number, color: Color3, alpha: number?, width: number)
	local count = math.max(2, math.ceil(steps * math.min(math.abs(to - from) / (math.pi * 2) * 1.5, 1)))
	local px, py = x + math.cos(from) * r, y + math.sin(from) * r
	for i = 1, count do
		local a = from + (to - from) * i / count
		local nx, ny = x + math.cos(a) * r, y + math.sin(a) * r
		local ox, oy = (nx - px) * 0.08, (ny - py) * 0.08
		self:line(px - ox, py - oy, nx + ox, ny + oy, color, alpha, width)
		px, py = nx, ny
	end
end

-- y это базовая линия строки, как в Godot
function Canvas:text(x: number, y: number, text: string, size: number, color: Color3, alpha: number?, align: string?, width: number?, outline: number?, face: Font?, truncate: boolean?)
	local item = self:take("text")
	local box = width or 600
	local side = Enum.TextXAlignment.Left
	if align == "center" then
		side = Enum.TextXAlignment.Center
		if not width then
			x -= box / 2
		end
	elseif align == "right" then
		-- x это правый край строки
		side = Enum.TextXAlignment.Right
		x -= box
	end
	set(item, "Position", UDim2.fromOffset(x, y - size * 1.02))
	set(item, "Size", UDim2.fromOffset(box, size * 1.36))
	set(item, "Text", text)
	set(item, "FontFace", face or Theme.Bold)
	set(item, "TextSize", size)
	set(item, "TextColor3", color)
	set(item, "TextTransparency", 1 - (alpha or 1))
	set(item, "TextXAlignment", side)
	set(item, "TextTruncate", if truncate then Enum.TextTruncate.AtEnd else Enum.TextTruncate.None)
	set(item.stroke, "Thickness", (outline or 0) * 0.35 * self.k)
	set(item.stroke, "Transparency", 1 - (alpha or 1) * 0.75)
	set(item.stroke, "Enabled", (outline or 0) > 0)
end

-- Полоса от края, тающая внутрь. side: "top", "bottom", "left", "right"
function Canvas:edge(side: string, depth: number, color: Color3, alpha: number)
	local w, h = self.w, self.h
	local item
	if side == "top" then
		item = self:rect(0, 0, w, depth, color, 1, "fade")
		set(item.gradient, "Rotation", 90)
	elseif side == "bottom" then
		item = self:rect(0, h - depth, w, depth, color, 1, "fade")
		set(item.gradient, "Rotation", 270)
	elseif side == "left" then
		item = self:rect(0, 0, depth, h, color, 1, "fade")
		set(item.gradient, "Rotation", 0)
	else
		item = self:rect(w - depth, 0, depth, h, color, 1, "fade")
		set(item.gradient, "Rotation", 180)
	end
	local key = math.floor(alpha * 50 + 0.5) / 50
	if item.alpha ~= key then
		item.alpha = key
		item.gradient.object.Transparency = NumberSequence.new(1 - key, 1)
	end
end

return Canvas
