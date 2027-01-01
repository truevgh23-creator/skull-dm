-- Настройки и клавиши. Всё это меняется из меню прямо в игре
local C = {}

C.DEFAULTS = {
	sens = 1.0, -- чувствительность мыши ( [ и ] прямо в игре )
	aim_sens = 1.0, volt = true, talent = "none",
	invert_y = false,
	crosshair = 1, -- номер в C.CROSSHAIRS
	outline = 1, -- номер в C.OUTLINES
	fov = 80.0,
	aspect = 0, sprint_toggle = false,
	shake = 1.0, -- тряска экрана
	cam_distance = 2.1,
	cam_side = 0.9,
	cam_height = 0.05,
	cam_shoulder = 1, -- V меняет плечо
	bots_fire = true, -- B в игре
	shadows = true,
	bloom = true,
	show_fps = false,
	vol_master = 1.0,
	vol_weapon = 1.0,
	vol_hits = 1.0,
	vol_moves = 1.0,
	vol_ui = 1.0,
	skin = 1,
	gun_skin = 1,
	killFx = 0,
	cinematic = true,
	victoryScene = 2,
	-- вещи гардероба поверх набора skin, по слотам: "" значит как в наборе
	wear_head = "",
	wear_face = "",
	wear_top = "",
	wear_back = "",
	wear_hands = "",
	wear_legs = "",
	wear_shoes = "",
	wear_effect = "",
	aim_view = 2, -- прицеливание: 1 от первого лица, 2 от третьего
	utility = "grapple", -- приблуда на клавише G: "grapple", "flash" или "stim"
	keys_rev = 2, -- чтобы старые сохранения не вернули прежние клавиши по умолчанию
	-- прицел на экране: длина палок, отступ, толщина, точка и чёрная окантовка
	cross_dynamic = true,
	cross_unified = false,
	cross_size = 8.0,
	cross_gap = 4.0,
	cross_width = 2.0,
	cross_dot = false,
	cross_outline = true,
}

local Gadgets=require(script.Parent.GadgetRules)
local weapons=require(script.Parent.Arsenal).ORDER
for _,id in weapons do C.DEFAULTS["paint_"..id]=1 end
C.values = table.clone(C.DEFAULTS)

-- действие, как оно называется в меню и клавиша по умолчанию
C.ACTIONS = {
	{ "forward", "Forward", Enum.KeyCode.W },
	{ "back", "Back", Enum.KeyCode.S },
	{ "left", "Left", Enum.KeyCode.A },
	{ "right", "Right", Enum.KeyCode.D },
	{ "sprint", "Sprint", Enum.KeyCode.LeftShift },
	{ "jump", "Jump / double jump", Enum.KeyCode.Space },
	{ "crouch", "Crouch / slide", Enum.KeyCode.C },
	{ "lean_left", "Lean left", Enum.KeyCode.Q },
	{ "lean_right", "Lean right", Enum.KeyCode.E },
	{ "reload", "Reload", Enum.KeyCode.R },
	{ "shoulder", "Swap shoulder", Enum.KeyCode.V },
	{ "aim_view", "Aim view 1st/3rd", Enum.KeyCode.B },
	{ "sight_mode", "Switch combo sight", Enum.KeyCode.Y },
	{ "perk1", "Left perk", Enum.KeyCode.Z },
	{ "perk2", "Middle perk", Enum.KeyCode.X },
	{ "perk3", "Right perk", Enum.KeyCode.F },
	{ "kick", "Melee kick", Enum.KeyCode.H },
	{ "utility", "Utility gadget", Enum.KeyCode.G },
}

-- меню, пауза и ячейки: эти клавиши переназначить нельзя
C.RESERVED = {
	[Enum.KeyCode.Escape] = true,
	[Enum.KeyCode.M] = true,
	[Enum.KeyCode.P] = true,
	[Enum.KeyCode.One] = true,
	[Enum.KeyCode.Two] = true,
	[Enum.KeyCode.Three] = true,
	[Enum.KeyCode.Four] = true,
	[Enum.KeyCode.Five] = true,
}

C.keys = {
	sens_down = Enum.KeyCode.LeftBracket,
	sens_up = Enum.KeyCode.RightBracket,
	bots = Enum.KeyCode.N,

}

C.CROSSHAIRS = {
	{ "White", Color3.new(1, 1, 1) },
	{ "Green", Color3.new(0.3, 1.0, 0.35) },
	{ "Yellow", Color3.new(1.0, 0.9, 0.2) },
	{ "Cyan", Color3.new(0.3, 0.9, 1.0) },
	{ "Pink", Color3.new(1.0, 0.4, 0.85) },
}

C.OUTLINES = {
	{ "Red", Color3.new(1.0, 0.1, 0.06), true },
	{ "Yellow", Color3.new(1.0, 0.85, 0.05), true },
	{ "Purple", Color3.new(0.75, 0.2, 1.0), true },
	{ "On hit only", Color3.new(1.0, 0.1, 0.06), false },
}

C.crosshair = C.CROSSHAIRS[1][2]
C.outline = C.OUTLINES[1][2]
C.outline_on = true

C.frozen = false -- персонаж убит: клавиши не читаются
C.locked = false -- открыто меню: игра не читает клавиши и мышь

local KEY_NAMES = {
	Space = "Space", LeftShift = "L Shift", RightShift = "R Shift", LeftControl = "L Ctrl",
	RightControl = "R Ctrl", LeftAlt = "L Alt", RightAlt = "R Alt", LeftBracket = "[", RightBracket = "]",
	Zero = "0", Six = "6", Seven = "7", Eight = "8", Nine = "9", Tab = "Tab", CapsLock = "Caps",
}

function C.key_name(action: string): string
	local name = C.keys[action].Name
	return KEY_NAMES[name] or name
end

-- Запасная клавиша вычисляется заново, чтобы после загрузки не было двух Ctrl.
local function syncSlideKey()
	local alt = if C.keys.crouch == Enum.KeyCode.LeftControl then Enum.KeyCode.C else Enum.KeyCode.LeftControl
	C.keys.crouch2 = nil
	for _, code in C.keys do
		if code == alt then return end
	end
	C.keys.crouch2 = alt
end

-- Что сохраняется между заходами: все настройки, скины и назначенные клавиши
function C.export()
	local out = {}
	for key in C.DEFAULTS do
		if key ~= "bots_fire" then
			out[key] = C.values[key]
		end
	end
	local keys = {}
	for _, action in C.ACTIONS do
		keys[action[1]] = C.keys[action[1]].Name
	end
	out.keys = keys
	return out
end

-- Только известные имена и того же типа: сервер не хранит что попало
function C.clean(data)
	local out = { keys = {} }
	if type(data) ~= "table" then
		return out
	end
	for key, default in C.DEFAULTS do
		local value = data[key]
		if key ~= "bots_fire" and type(value) == type(default) then
			local number = tonumber(value)
			-- числа только настоящие: без бесконечностей и NaN
			local short = type(default) ~= "string" or #value <= 32
			if short and (type(default) ~= "number" or (number and number == number and math.abs(number) <= 1000)) then
				out[key] = value
			end
		end
	end
	if data.utility~=nil or data.talent~=nil then
		out.utility,out.talent=Gadgets.normalize(out.utility,out.talent)
	end
	if type(data.keys) == "table" then
		for _, action in C.ACTIONS do
			local name = data.keys[action[1]]
			if type(name) == "string" and #name <= 32 then
				out.keys[action[1]] = name
			end
		end
	end
	return out
end

function C.import(data)
	local clean = C.clean(data)
	-- Older saves used one weapon finish across the inventory.
	for _,id in weapons do
		local key="paint_"..id
		clean[key]=clean[key] or clean.gun_skin or 1
	end
	clean.gun_skin=1
	-- раньше вид в прицеле менялся на T, теперь на B
	if type(data) == "table" and data.keys_rev == nil and clean.keys.aim_view == "T" then
		clean.keys.aim_view = nil
	end
	for key, value in clean do
		if key ~= "keys" then
			C.values[key] = value
		end
	end
	for id, name in clean.keys do
		local ok, code = pcall(function()
			return Enum.KeyCode[name]
		end)
		if ok and code and not C.RESERVED[code] then
			C.keys[id] = code
		end
	end
	-- Retire the two legacy side-button aliases without stealing other bindings.
	local used = {}
	for id, code in C.keys do
		if id ~= "crouch2" then used[code] = true end
	end
	for _, action in C.ACTIONS do
		local id, default = action[1], action[3]
		if C.keys[id] == Enum.KeyCode.F13 or C.keys[id] == Enum.KeyCode.F14 then
			if used[default] then
				for _, other in C.ACTIONS do
					if not used[other[3]] then default = other[3] break end
				end
			end
			C.keys[id] = default
			used[default] = true
		end
	end
	syncSlideKey()
	-- номера цветов могли остаться от старой версии списка
	C.values.crosshair = if C.CROSSHAIRS[C.values.crosshair] then C.values.crosshair else 1
	C.values.outline = if C.OUTLINES[C.values.outline] then C.values.outline else 1
	C.apply_colors()
end

-- Цвета прицела и обводки по выбранным номерам
function C.apply_colors()
	C.crosshair = C.CROSSHAIRS[C.values.crosshair][2]
	C.outline = C.OUTLINES[C.values.outline][2]
	C.outline_on = C.OUTLINES[C.values.outline][3]
end

function C.reset(names)
	for _, name in names do
		C.values[name] = C.DEFAULTS[name]
	end
	C.apply_colors()
end

function C.reset_keys()
	for _, action in C.ACTIONS do
		C.keys[action[1]] = action[3]
	end
	syncSlideKey()
end

-- Назначить клавишу. Если она занята, действия меняются клавишами
function C.bind(action: string, code)
	if C.RESERVED[code] or code == Enum.KeyCode.Unknown then
		return
	end
	for other, used in C.keys do
		if other ~= "crouch2" and other ~= action and used == code then
			C.keys[other] = C.keys[action]
		end
	end
	C.keys[action] = code
	syncSlideKey()
end

C.reset_keys()

return C
