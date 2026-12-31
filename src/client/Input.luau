-- Клавиши и мышь. Короткий тычок между двумя шагами симуляции не теряется
local UIS = game:GetService("UserInputService")
local Players = game:GetService("Players")
local studio = game:GetService("RunService"):IsStudio()
local GuiService = game:GetService("GuiService")

local Config = require(script.Parent.Config)

-- virtual: «нажатые клавиши» от пальцев на телефоне, touch: играем пальцами
local I = { latched = {}, virtual = {}, touch = false, wheel = 0, focused = true }
local sprintOn = false
local RMB = Enum.UserInputType.MouseButton2
local aimHeld = false

-- События игровой мыши и сырой ввод пишут одно состояние. Отпускание
-- из любого источника снимает удержание, даже если за это время открылось меню.
local function setAim(down, source)
	aimHeld = down and I.captured()
	if studio then
		print("[SlideRMB]", source, down, "captured", I.captured(), "shift", UIS:IsKeyDown(Enum.KeyCode.LeftShift),
			"ctrl", UIS:IsKeyDown(Enum.KeyCode.LeftControl), "C", UIS:IsKeyDown(Enum.KeyCode.C))
	end
end

function I.start()
	local mouse = Players.LocalPlayer:GetMouse()
	mouse.Button2Down:Connect(function() setAim(true, "mouse") end)
	mouse.Button2Up:Connect(function() setAim(false, "mouse") end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == RMB then setAim(false, "input") end
	end)
	UIS.InputBegan:Connect(function(input, processed)
		I.focused = true
		if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Config.keys.sprint
			and Config.values.sprint_toggle and I.captured() and not Config.frozen then
			sprintOn = not sprintOn
		end
		if input.UserInputType == RMB then
			setAim(true, if processed then "processed" else "input")
			return
		end
		if input.UserInputType == Enum.UserInputType.Keyboard and I.captured() and not Config.frozen
			and (input.KeyCode == Config.keys.crouch or input.KeyCode == Config.keys.crouch2) then
			I.latched[input.KeyCode] = true
			return
		end
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.Keyboard then
			I.latched[input.KeyCode] = true
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			I.latched[input.UserInputType] = true
		end
	end)
	GuiService.MenuOpened:Connect(function()
		sprintOn = false
		aimHeld = false
	end)
	UIS.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			I.wheel += input.Position.Z
		end
	end)
	UIS.WindowFocused:Connect(function()
		I.focused = true
	end)
	UIS.WindowFocusReleased:Connect(function()
		sprintOn = false
		I.focused = false
		aimHeld = false
	end)
end

-- Игра сейчас принимает управление (не открыто меню Roblox и не набирают в чат)
function I.captured(): boolean
	return not I.adminOpen and not Config.locked and I.focused and not GuiService.MenuIsOpen and UIS:GetFocusedTextBox() == nil
end

local function down(code): boolean
	return I.latched[code] == true or UIS:IsKeyDown(code)
end

-- Сырая клавиша: работает и когда персонаж убит
function I.raw(action: string): boolean
	return I.captured() and down(Config.keys[action])
end

function I.held(action: string): boolean
	if Config.frozen or not I.captured() then
		return false
	end
	if action=="sprint" and Config.values.sprint_toggle then
		return sprintOn or I.virtual.sprint==true
	end
	if down(Config.keys[action]) or I.virtual[action] == true or I.latched[action] == true then
		return true
	end
	-- буква «б» в русской раскладке стоит на клавише запятой
	if action == "aim_view" and Config.keys.aim_view == Enum.KeyCode.B then
		return down(Enum.KeyCode.Comma)
	end
	return action == "crouch" and Config.keys.crouch2 ~= nil and down(Config.keys.crouch2)
end

function I.number(i: number): boolean
	if Config.frozen or not I.captured() then
		return false
	end
	local codes = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five }
	return down(codes[i]) or I.latched["slot" .. i] == true
end

local function button(kind): boolean
	if not I.captured() then
		return false
	end
	return I.latched[kind] == true or UIS:IsMouseButtonPressed(kind)
end

function I.fire(): boolean
	-- на телефоне касание не должно считаться мышью
	if I.touch then
		return I.captured() and (I.virtual.fire == true or I.latched.fire == true)
	end
	return button(Enum.UserInputType.MouseButton1)
end

function I.aim(): boolean
	if not I.captured() then
		aimHeld = false
		return false
	end
	return aimHeld or UIS:IsMouseButtonPressed(RMB) or (I.touch and I.virtual.aim == true)
end

function I.take_wheel(): number
	local w = I.wheel
	I.wheel = 0
	return w
end

-- таблица сервера, пока держишь Tab
function I.scores(): boolean
	return I.captured() and UIS:IsKeyDown(Enum.KeyCode.Tab)
end

function I.resetSprint()
	sprintOn=false
end

function I.after_step()
	if Config.locked or Config.frozen or not I.focused or GuiService.MenuIsOpen or not Config.values.sprint_toggle then
		sprintOn=false
	end
	table.clear(I.latched)
end

return I
