-- Управление пальцами. Левая половина экрана это стик, остальное крутит камеру,
-- кнопки справа. Дальше всё идёт в те же «клавиши», что и на компьютере: геймплей не меняется
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Input = require(script.Parent.Input)
local Canvas = require(script.Parent.Canvas)

local T = {}
T.__index = T
local max = math.max

local C = Color3.new
local WHITE = C(1, 1, 1)
local Theme = require(script.Parent.Theme)

local PC_UI, TOUCH_UI = Canvas.UI, 1.0
local STICK = 74 -- насколько уходит кружок стика
local DEAD = 0.28 -- мёртвая зона, доля от STICK
local RUN = 0.96 -- дотянул стик до края: бежим
local EDGE = 0.38 -- насколько в сторону надо наклонить, чтобы считалась диагональ

-- кнопки: от правого (или левого) края и низа экрана
local BUTTONS = {
	{ id = "fire", x = -132, y = -176, r = 62 },
	{ id = "fire2", left = true, x = 92, y = -318, r = 40 },
	{ id = "jump", x = -66, y = -304, r = 48 },
	{ id = "crouch", x = -242, y = -112, r = 46 },
	{ id = "aim", x = -262, y = -232, r = 48 },
	{ id = "kick", left = true, x = 186, y = -318, r = 36 },
	{ id = "reload", x = -122, y = -55, r = 42 },
	{ id = "aim_view", x = -184, y = -310, r = 40 },
	{ id = "sight_mode", x = -340, y = -326, r = 36 },
}
local HOLD = { fire = "fire", fire2 = "fire", jump = "jump", crouch = "crouch" }

function T.new(hud, weapon)
	local self = setmetatable({
		hud = hud, weapon = weapon, on = false, fingers = {}, look_x = 0, look_y = 0,
		aim_on = false, on_menu = nil,
	}, T)
	self:set(UIS.TouchEnabled == true and UIS.KeyboardEnabled ~= true)
	if UIS.LastInputTypeChanged then
		UIS.LastInputTypeChanged:Connect(function(kind)
			-- набор кода с экранной клавиатуры это всё ещё телефон
			if UIS:GetFocusedTextBox() then
				return
			end
			if kind == Enum.UserInputType.Touch then
				self:set(true)
			elseif kind == Enum.UserInputType.Keyboard or kind == Enum.UserInputType.MouseMovement
				or kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.MouseButton2 then
				self:set(false)
			end
		end)
	end
	UIS.InputBegan:Connect(function(input, processed)
		if input.UserInputType == Enum.UserInputType.Touch then
			self:set(true)
			if not processed then
				self:began(input)
			end
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			self:moved(input)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			self:ended(input)
		end
	end)
	return self
end

function T:set(on: boolean)
	if on == self.on then
		return
	end
	self.on = on
	Input.touch = on
	Canvas.UI = if on then TOUCH_UI else PC_UI
	if not on then
		self:release()
	end
end

function T:release()
	table.clear(self.fingers)
	table.clear(Input.virtual)
	self.look_x, self.look_y = 0, 0
end

-- точка касания в координатах интерфейса
function T:point(input): (number, number)
	local inset = GuiService:GetGuiInset()
	local k = self.hud.canvas.k
	return input.Position.X / k, (input.Position.Y + inset.Y) / k
end

function T:spot(button): (number, number)
	local g = self.hud.canvas
	return if button.left then button.x else g.w + button.x, g.h + button.y
end

local function shown(self, button): boolean
	if button.id == "aim_view" then
		return self.aim_on
	end
	if button.id == "sight_mode" then
		local spec = self.weapon and self.weapon.item and self.weapon:spec()
		return self.aim_on and spec ~= nil and spec.swap ~= nil
	end
	return true
end

function T:began(input)
	if not Input.captured() then
		return
	end
	local x, y = self:point(input)
	local g = self.hud.canvas
	local finger = { x = x, y = y, at_x = input.Position.X, at_y = input.Position.Y }
	self.fingers[input] = finger
	-- то, что нарисовано на экране и само нажимается: ячейки, карточки, меню
	for _, zone in self.hud.zones do
		if x >= zone.x and x <= zone.x + zone.w and y >= zone.y and y <= zone.y + zone.h then
			if zone.action=="bench" or zone.action=="returnRange" or zone.action == "menu" or zone.action == "board" then
				finger.tap = zone.action
			else
				Input.latched[zone.action] = true
				finger.zone = true
			end
			return
		end
	end
	if self.hud.board then
		self.hud.board = false
		return
	end
	for _, button in BUTTONS do
		local bx, by = self:spot(button)
		if shown(self, button) and (x - bx) ^ 2 + (y - by) ^ 2 <= (button.r + 8) ^ 2 then
			finger.button = button.id
			if button.id == "aim" then
				self.aim_on = not self.aim_on
			elseif button.id=="kick" or button.id == "reload" or button.id == "aim_view" or button.id == "sight_mode" then
				Input.latched[button.id] = true
			else
				-- короткий тычок не должен потеряться между шагами симуляции
				Input.latched[HOLD[button.id]] = true
			end
			return
		end
	end
	if x < g.w * 0.42 and y > g.h * 0.3 and not self:stick() then
		finger.stick = true
		finger.base_x, finger.base_y = x, y
	end
end

function T:stick()
	for _, finger in self.fingers do
		if finger.stick then
			return finger
		end
	end
	return nil
end

function T:moved(input)
	local finger = self.fingers[input]
	if not finger then
		return
	end
	local px, py = input.Position.X, input.Position.Y
	if finger.stick then
		finger.x, finger.y = self:point(input)
	elseif not finger.zone and not finger.tap then
		-- пальцем на кнопке огня тоже можно вести прицел
		self.look_x += px - finger.at_x
		self.look_y += py - finger.at_y
	end
	finger.at_x, finger.at_y = px, py
end

function T:ended(input)
	local finger = self.fingers[input]
	self.fingers[input] = nil
	if not finger or not finger.tap then
		return
	end
	if finger.tap=="bench" or finger.tap=="returnRange" then
		if self.onRange then self.onRange(finger.tap) end
	elseif finger.tap == "menu" then
		if self.on_menu then
			self.on_menu()
		end
	else
		self.hud.board = not self.hud.board
	end
end

-- на сколько пикселей провели по экрану с прошлого кадра
function T:take_look(): Vector2
	local delta = Vector2.new(self.look_x, self.look_y)
	self.look_x, self.look_y = 0, 0
	return delta
end

-- Раз в кадр переводит пальцы в «нажатые клавиши»
function T:update()
	if not self.on then
		return
	end
	local virtual = Input.virtual
	if not Input.captured() then
		self:release()
		return
	end
	if self.weapon.player.dead then
		self.aim_on = false
	end
	table.clear(virtual)
	for _, finger in self.fingers do
		if finger.button and HOLD[finger.button] then
			virtual[HOLD[finger.button]] = true
		end
	end
	virtual.aim = self.aim_on
	local stick = self:stick()
	if not stick then
		return
	end
	local dx, dy = stick.x - stick.base_x, stick.y - stick.base_y
	local length = math.sqrt(dx * dx + dy * dy)
	if length < STICK * DEAD then
		return
	end
	local ux, uy = dx / length, dy / length
	virtual.forward = uy < -EDGE
	virtual.back = uy > EDGE
	virtual.left = ux < -EDGE
	virtual.right = ux > EDGE
	-- Полный наклон стика позволяет начать подкат даже с зажатым огнём или прицелом.
	virtual.slide_run = length >= STICK * RUN and uy < 0.2
	virtual.sprint = virtual.slide_run and not virtual.fire and not self.aim_on
end

-- Значки кнопок прямоугольниками: без картинок
local function symbol(g, id: string, x: number, y: number, r: number, color: Color3, alpha: number)
	if id == "fire" or id == "fire2" then
		g:circle(x, y, r * 0.16, color, alpha)
		for _, way in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			g:line(x + way[1] * r * 0.3, y + way[2] * r * 0.3, x + way[1] * r * 0.56, y + way[2] * r * 0.56, color, alpha, max(r * 0.09, 3))
		end
	elseif id == "jump" then
		g:line(x - r * 0.34, y + r * 0.06, x, y - r * 0.3, color, alpha, 6)
		g:line(x + r * 0.34, y + r * 0.06, x, y - r * 0.3, color, alpha, 6)
		g:line(x - r * 0.34, y + r * 0.36, x, y, color, alpha, 6)
		g:line(x + r * 0.34, y + r * 0.36, x, y, color, alpha, 6)
	elseif id == "crouch" then
		g:text(x - r, y + 6, "SLIDE", 17, color, alpha, "center", r * 2, 3)
	elseif id == "aim" then
		for _, way in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			g:line(x + way[1] * r * 0.18, y + way[2] * r * 0.18, x + way[1] * r * 0.5, y + way[2] * r * 0.5, color, alpha, 4)
		end
		g:arc(x, y, r * 0.38, 0, math.pi * 2, 20, color, alpha, 3)
	elseif id=="kick" then
		g:text(x-r,y+5,"KICK",15,color,alpha,"center",r*2,2)
	elseif id == "reload" then
		g:arc(x, y, r * 0.46, -0.3, math.pi * 1.6, 18, color, alpha, 4)
		g:line(x + r * 0.44, y - r * 0.14, x + r * 0.62, y + r * 0.04, color, alpha, 4)
		g:line(x + r * 0.44, y - r * 0.14, x + r * 0.24, y + r * 0.02, color, alpha, 4)
	elseif id == "aim_view" then
		g:text(x - r, y + 6, "1P/3P", 15, color, alpha, "center", r * 2, 3)
	elseif id == "sight_mode" then
		g:text(x - r, y + 5, "SIGHT", 13, color, alpha, "center", r * 2, 3)
	end
end

function T:draw(g)
	local held = {}
	for _, finger in self.fingers do
		if finger.button then
			held[finger.button] = true
		end
	end
	for _, button in BUTTONS do
		if not shown(self, button) then
			continue
		end
		local x, y = self:spot(button)
		local on = held[button.id] or (button.id == "aim" and self.aim_on)
		local fire = button.id == "fire" or button.id == "fire2"
		local player = self.weapon.player
		local cooling = button.id == "crouch" and not player.sliding and player:slide_wait() > 0
		g:circle(x, y, button.r, if cooling then Theme.Navy elseif on then Theme.Accent elseif fire then Theme.Raised else Theme.Navy,
			if on then 0.95 elseif fire then 0.75 else 0.58)
		symbol(g, button.id, x, y, button.r, if cooling then Theme.Hot elseif on then Theme.Navy else WHITE, 1)
	end
	local stick = self:stick()
	local bx, by = 160, g.h - 176
	local kx, ky = bx, by
	if stick then
		bx, by = stick.base_x, stick.base_y
		local dx, dy = stick.x - bx, stick.y - by
		local length = math.sqrt(dx * dx + dy * dy)
		if length > STICK then
			dx, dy = dx / length * STICK, dy / length * STICK
		end
		kx, ky = bx + dx, by + dy
	end
	local alpha = if stick then 1 else 0.45
	local sprinting = Input.virtual.sprint == true
	g:circle(bx, by, STICK, Theme.Navy, 0.22 * alpha)
	g:arc(bx, by, STICK, 0, math.pi * 2, 44, if sprinting then Theme.Highlight else WHITE, 0.45 * alpha, 2.5)
	g:circle(kx, ky, 30, if sprinting then Theme.Highlight else WHITE, 0.6 * alpha)
end

return T
