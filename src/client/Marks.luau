-- Метки противника: обводка по силуэту и полоски щита и здоровья над головой
local Mathx = require(script.Parent.Mathx)

local S = Mathx.S

local Marks = {}

-- Обводка всей модели. Включается только тогда, когда модель видно (см. Marks.seen)
function Marks.outline(model: Instance, color: Color3): Highlight
	local line = Instance.new("Highlight")
	line.FillTransparency = 1
	line.FillColor = color
	line.OutlineColor = color
	line.OutlineTransparency = 0
	line.DepthMode = Enum.HighlightDepthMode.Occluded
	line.Adornee = model
	line.Enabled = false
	line.Parent = model
	return line
end

-- Видно ли из камеры хоть одну из точек. Режиму Occluded одному доверять нельзя:
-- на части видеокарт и настроек Roblox он просвечивает сквозь стены
function Marks.seen(world, from: Vector3, points): boolean
	for _, point in points do
		if not world:raycast(from, point) then
			return true
		end
	end
	return false
end

local C = Color3.new
local SEGMENT = 25 -- одно деление полоски на столько единиц
local TRAIL_HOLD = 0.3 -- столько светлый кусок урона стоит на месте
local TRAIL_RATE = 1.3 -- и с такой скоростью тает (доля полоски в секунду)
local SHIELD = C(0.16, 0.62, 1.0)
local HP_HIGH, HP_MID, HP_LOW = C(0.24, 0.9, 0.34), C(1.0, 0.72, 0.12), C(1.0, 0.2, 0.16)

local function box(parent: Instance, color: Color3, z: number): Frame
	local node = Instance.new("Frame")
	node.BackgroundColor3 = color
	node.BorderSizePixel = 0
	node.ZIndex = z
	node.Parent = parent
	return node
end

local function round(node: Instance, pixels: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, pixels)
	corner.Parent = node
end

-- блик: верх полоски светлее низа
local function gloss(node: Instance)
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Color = ColorSequence.new(C(1, 1, 1), C(0.62, 0.62, 0.62))
	shade.Parent = node
end

-- Одна строка: фон, светлый след урона, заливка, деления и вспышка
local function row(parent: Instance, color: Color3)
	local back = box(parent, C(0.09, 0.09, 0.11), 2)
	local trail = box(back, C(1.0, 0.92, 0.75), 3)
	trail.Size = UDim2.fromScale(1, 1)
	local fill = box(back, color, 4)
	fill.Size = UDim2.fromScale(1, 1)
	gloss(fill)
	local ticks = {}
	for i = 1, 11 do
		local tick = box(back, C(0, 0, 0), 5)
		tick.BackgroundTransparency = 0.35
		tick.Visible = false
		ticks[i] = tick
	end
	local flash = box(back, C(1, 1, 1), 6)
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundTransparency = 1
	return { back = back, trail = trail, fill = fill, ticks = ticks, flash = flash,
		value = 1, ghost = 1, hold = 0, glow = 0, max = 0 }
end

local function segments(line, max: number)
	if line.max == max then
		return
	end
	line.max = max
	for i, tick in line.ticks do
		local at = i * SEGMENT / math.max(max, 1)
		tick.Visible = at < 0.98
		tick.Position = UDim2.new(math.min(at, 1), -1, 0, 0)
		tick.Size = UDim2.new(0, 2, 1, 0)
	end
end

local function advance(line, value: number, delta: number, snap: boolean)
	if snap or value > line.value then
		line.ghost = value
		line.glow = 0
	elseif value < line.value then
		line.hold, line.glow = TRAIL_HOLD, 1
	end
	line.value = value
	line.hold -= delta
	if line.hold <= 0 then
		line.ghost = math.max(line.ghost - TRAIL_RATE * delta, value)
	end
	line.glow = math.max(line.glow - delta * 9, 0)
	line.fill.Size = UDim2.fromScale(value, 1)
	line.trail.Size = UDim2.fromScale(line.ghost, 1)
	-- вспышка только там, где полоска была до попадания: пустое место не белеет
	line.flash.Size = UDim2.fromScale(line.ghost, 1)
	line.flash.BackgroundTransparency = 1 - line.glow * 0.55
end

-- Полоски щита и здоровья над головой. Возвращает функцию (щит 0..1, здоровье 0..1, видно ли,
-- максимум щита, максимум здоровья) и якорь, чтобы они шли за бойцом
function Marks.bars(folder: Instance, at: Vector3, name: string?)
	local anchor = Instance.new("Part")
	anchor.Name = "Bars"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.1
	anchor.CFrame = CFrame.new(at * S)
	anchor.Parent = folder
	-- Fixed pixel footprint. The bottom of the bar is above the projected root anchor.
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(86, 40)
	gui.SizeOffset = Vector2.new(0, .5)
	gui.Enabled = false
	gui.Adornee = anchor
	gui.LightInfluence = 0
	gui.MaxDistance = 600
	gui.ClipsDescendants = false
	gui.Parent = anchor
	local title
	if name then
		title = Instance.new("TextLabel")
		title.BackgroundTransparency = 1
		title.AnchorPoint = Vector2.new(0.5, 1)
		title.Position = UDim2.new(0.5, 0, 0, 18)
		title.Size = UDim2.new(1.8, 0, 0, 18)
		title.Font = Enum.Font.GothamBlack
		title.TextScaled = true
		title.TextColor3 = C(1, 1, 1)
		title.TextStrokeTransparency = 0.15
		title.Text = name
		title.Parent = gui
	end
	local panel = box(gui, C(0, 0, 0), 1)
	panel.AnchorPoint = Vector2.new(0.5, 1)
	panel.Position = UDim2.new(0.5,0,1,-2)
	panel.Size = UDim2.new(1,0,0,17)
	panel.BackgroundTransparency = 0.1
	round(panel, 4)
	local edge = Instance.new("UIStroke")
	edge.Color = C(0, 0, 0)
	edge.Thickness = 1.5
	edge.Parent = panel

	local shield = row(panel, SHIELD)
	shield.back.Position = UDim2.new(0, 2, 0, 2)
	shield.back.Size = UDim2.new(1,-4,0,5)
	shield.back.Name,shield.fill.Name="Shield","Fill"
	shield.back.BackgroundColor3=C(.055,.105,.17)
	local hp = row(panel, HP_HIGH)
	hp.back.Position = UDim2.fromOffset(2,8)
	hp.back.Size = UDim2.new(1,-4,0,7)
	hp.back.Name,hp.fill.Name="Health","Fill"

	-- осколки разбитого щита
	local shards = {}
	for i = 1, 8 do
		local shard = box(gui, if i % 2 == 0 then C(0.75, 0.93, 1.0) else SHIELD, 7)
		shard.AnchorPoint = Vector2.new(0.5, 0.5)
		shard.Visible = false
		shards[i] = shard
	end

	local last, broke, visible, protected = 0, 0, false, false
	local function show(shield_part: number, hp_part: number, shown: boolean, max_shield: number?, max_hp: number?, safe: boolean?)
		gui.Enabled = shown
		if not shown then
			visible = false
			return
		end
		local now = os.clock()
		-- только что стал виден: показываем как есть, без старого следа
		local snap = not visible or now - last > 0.4
		local delta = if snap then 0 else now - last
		last, visible = now, true
		shield_part, hp_part = math.clamp(shield_part, 0, 1), math.clamp(hp_part, 0, 1)
		if snap then
			broke = 0
		else
			if shield.value > 0 and shield_part <= 0 then
				broke = 1
			end
		end
		segments(shield, max_shield or 100)
		segments(hp, max_hp or 100)
		advance(shield, shield_part, delta, snap)
		advance(hp, hp_part, delta, snap)

		hp.fill.BackgroundColor3 = if hp_part > 0.6 then HP_HIGH elseif hp_part > 0.3 then HP_MID else HP_LOW
		-- почти труп: рамка и имя мигают красным, добивай
		local low = hp_part <= 0.3 and hp_part > 0
		local beat = if low then 0.5 + 0.5 * math.sin(now * 11) else 0
		edge.Color = C(0, 0, 0):Lerp(HP_LOW, beat)
		edge.Thickness = if low then 2.5 else 1.5
		if title then
			if protected ~= (safe == true) then
				protected = safe == true
				title.Text = if protected then "PROTECTED" else name
			end
			title.TextColor3 = if protected then C(.52,.9,1) else C(1, 1, 1):Lerp(C(1.0, 0.45, 0.4), if low then 0.4 + beat * 0.6 else 0)
		end

		broke = math.max(broke - delta * 2.6, 0)
		for i, shard in shards do
			shard.Visible = broke > 0
			if broke > 0 then
				local t = 1 - broke
				local angle = i / #shards * math.pi * 2 + 0.3
				shard.Position = UDim2.new(0.5 + math.cos(angle) * (0.3 + t * 0.55), 0, 0, 25 + math.sin(angle) * (3 + t * 19) + t * t * 14)
				local size = 3 + 6 * broke
				shard.Size = UDim2.fromOffset(size, size)
				shard.Rotation = i * 40 + t * 260
				shard.BackgroundTransparency = t * t
			end
		end
	end
	require(script.Parent.Projection).bind(gui,anchor)
	return show, anchor
end

return Marks
