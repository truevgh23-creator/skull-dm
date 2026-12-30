local mapPreview=require(script.Parent.MapPreview)
local Arena=require(script.Parent.Arena)
-- Хаб с кнопкой Play, меню матча на M, настройки и гардероб.
-- Мир общий, поэтому меню матча его не останавливает
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")

local Mathx = require(script.Parent.Mathx)
local Theme = require(script.Parent.Theme)
local Config = require(script.Parent.Config)
local Rules = require(script.Parent.Rules)
local Audio = require(script.Parent.Audio)
local Sounds = require(script.Parent.Sounds)
local Skins = require(script.Parent.Skins)
local Arsenal = require(script.Parent.Arsenal)
local Armory = require(script.Parent.Armory)
local Utility = require(script.Parent.Utility)
local Gadgets = require(script.Parent.GadgetRules)
local Canvas = require(script.Parent.Canvas)
local Previews = require(script.Parent.Previews)
local Input = require(script.Parent.Input)
local Mods = require(script.Parent.Mods)

local V = Vector3.new
local C = Color3.new
local rotY = Mathx.rotY
local exp, floor, min, max, sin = math.exp, math.floor, math.min, math.max, math.sin

local ACCENT = Theme.Highlight
local TEXT = Theme.Text
local MUTED = Theme.Muted
local PANEL = Theme.Panel
local WHITE = C(1, 1, 1)
local BLACK = C(0, 0, 0)

local INTRO_TIME = 0.6
-- где стоит камера меню и куда смотрит (от персонажа), угол обзора
local VIEWS = {
	main = { V(-0.3, 0.34, 4.45), V(({-0.57,0,-0.36})[Theme.Edition], -0.02, 0), 40 },
	character = { V(-0.4, 0.28, 4.1), V(-0.72, 0.13, 0), 40 },
	weapon = { V(-0.1, 0.55, 2.5), V(-0.34, 0.52, 0), 38 },
}
-- на этих страницах хаба камера уходит в оружейную комнату
local IN_ARMORY = { gunsmith = true }
local ARMORY_SCALE = .93
local SLOT_SHORT = { sight = "Optic", muzzle = "Muzzle", mag = "Mag", grip = "Grip", stock = "Stock" }
local GOOD = C(0.5, 0.92, 0.55)
local BAD = C(1.0, 0.45, 0.38)
local LIST_W = 340
local TAB_SHORT = { marksman = "Marks", rifles = "Rifles", small = "SMG", pistols = "Pistols", shotguns = "Shotguns", machine = "Machine", heavy = "Heavy", special = "Special" }
local TABS = { { "game", "Gameplay" }, { "aim", "Crosshair" }, { "keys", "Controls" }, { "camera", "Camera" }, { "video", "Video" }, { "sound", "Audio" } }
-- готовые положения камеры: название, расстояние, вбок, высота
local PRESETS = { { "Default", 2.1, 0.9, 0.05 }, { "Close", 1.6, 0.75, 0.05 }, { "Far", 4.6, 1.3, 0.2 }, { "Centered", 3.4, 0, 0.5 } }

local Menu = {}
Menu.__index = Menu

local function make(class: string, parent: Instance?, props)
	local object = Instance.new(class)
	for key, value in props do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function frame(parent, x, y, w, h, color: Color3?, transparency: number?)
	return make("Frame", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BorderSizePixel = 0,
		BackgroundColor3 = color or BLACK, BackgroundTransparency = transparency or (if color then 0 else 1),
	})
end

local function corner(object, radius: number)
	make("UICorner", object, { CornerRadius = UDim.new(0, math.min(radius,7)) })
end

local function label(parent, text: string, size: number, color: Color3, x, y, w, h, align: string?)
	return make("TextLabel", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1,
		FontFace = Theme.Body, Text = text, TextSize = floor(size + 0.5), TextColor3 = color,
		TextXAlignment = if align == "center" then Enum.TextXAlignment.Center
			elseif align == "right" then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left,
	})
end

-- Один знак валюты во всех окнах.
local function skull_icon(parent, x: number, y: number, k: number)
	for _, pixel in Theme.Skull do
		local dx, dy, w, h = pixel[1], pixel[2], pixel[3], pixel[4]
		local x0, y0 = math.round(dx * k), math.round(dy * k)
		frame(parent, x + x0, y + y0, max(1, math.round((dx + w) * k) - x0),
			max(1, math.round((dy + h) * k) - y0), pixel[5])
	end
end

local function title(parent, text: string, size: number, x, y, w, h)
	local node = label(parent, if size >= 26 then string.upper(text) else text, size, WHITE, x, y, w, h)
	node.FontFace = Theme.Display
	return node
end

-- ctx: gui, player, weapon, others, hud, online, reset (убрать всё своё перед хабом)
function Menu.new(ctx)
	local self = setmetatable({
		ctx = ctx, state = "game", page = "", tab = "game", closet = "weapon", waiting = nil,
		yaw = math.pi, dragging = false, drag_x = 0, slider = nil, intro = 0, intro_fov = 40, clock = 0,
		cam = CFrame.identity, fov = 40, previewing = false, intro_from = CFrame.identity, k = 1,
		deny_time = 0,
		mod_gun = "rifle", mod_slot = "sight", mod_pick = nil, customizing = false,
		armory = Armory.new(ctx.folder),
		previews = Previews.new(),
		live = {}, rtab = "daily", popup = nil,
	}, Menu)

	self.sounds = {
		hover = Audio.player(Sounds.clicks(0.05, { { 0.0, 0.25, 1900, 220 } }, 0.0), -18, "UI", 3),
		click = Audio.player(Sounds.clicks(0.12, { { 0.0, 0.55, 700, 70 }, { 0.025, 0.4, 1500, 110 } }, 0.0), -12, "UI", 3),
		vol_weapon = Audio.player(Sounds.shot(0.22, 1.1, 120, 0.8, 24), -8, "Weapon"),
		vol_hits = Audio.player(Sounds.shield_hit(), -4, "Hits"),
		vol_moves = Audio.player(Sounds.kickoff(), -9, "Moves"),
		bought = Audio.player(Sounds.perk_take(), -6, "UI", 2),
		deny = Audio.player(Sounds.clicks(0.12, { { 0.0, 0.55, 700, 70 }, { 0.025, 0.4, 1500, 110 } }, 0.0), -8, "UI", 2),
	}
	self.sounds.deny.pitch_scale = 0.55
	self.sounds.vol_ui = self.sounds.click
	self.sounds.vol_master = self.sounds.click

	local screen = make("ScreenGui", nil, {
		Name = "Menu", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 10,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	pcall(function()
		screen.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end)
	screen.Parent = ctx.gui
	self.root = frame(screen, 0, 0, 1152, 648)
	self.scale = make("UIScale", self.root, {})
	self.screens = {}
	self:resize(Vector2.new(1152, 648))

	UIS.InputBegan:Connect(function(input, processed)
		self:on_input(input, processed)
	end)
	UIS.InputChanged:Connect(function(input)
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.MouseMovement and kind ~= Enum.UserInputType.Touch then
			return
		end
		if self.slider then
			self.slider(input.Position.X)
		elseif self.dragging then
			if self.armory.shown then
				self.armory:drag((input.Position.X - self.drag_x) * 0.012)
			else
				self:turn(self.yaw + (input.Position.X - self.drag_x) * 0.01)
			end
			self.drag_x = input.Position.X
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			self.dragging = false
			self.slider = nil
			local released = self.released
			self.released = nil
			if released then
				released()
			end
		end
	end)
	-- Esc открывает меню Roblox: под ним сразу встаёт наша пауза
	GuiService.MenuOpened:Connect(function()
		self.waiting = nil
		if self.state == "intro" then
			self:enter_game()
		end
		if self.state == "game" then
			self:pause()
		end
	end)

	-- В лобби дальний план мягче, а персонаж и оружие остаются резкими.
	local focus = Instance.new("DepthOfFieldEffect")
	focus.Name = "LobbyFocus"
	focus.Enabled = false
	focus.FocusDistance = (VIEWS.main[1] - VIEWS.main[2]).Magnitude * Mathx.S
	focus.InFocusRadius = 1.15 * Mathx.S
	focus.NearIntensity, focus.FarIntensity = 0, 0.60
	focus.Parent = workspace.CurrentCamera
	self.lobbyFocus = focus

	self:apply_video()
	Skins.apply(ctx.player.model, ctx.weapon)
	return self
end

-- Всё рисуется в «окне» 1152x648, как в Godot, и растягивается под экран
function Menu:resize(viewport: Vector2)
	local k = max(min(viewport.X / 1152, viewport.Y / 648), 0.2) * Canvas.UI
	local w, h = viewport.X / k, viewport.Y / k
	if k == self.k and w == self.w and h == self.h then
		return
	end
	self.k, self.w, self.h = k, w, h
	self.scale.Scale = k
	self.root.Size = UDim2.fromOffset(w, h)
	if next(self.screens) then
		self:rebuild()
	end
end

-- Центрированные окна используют свободное место над заголовком под системную панель.
local PAGE_HEIGHT = { pause = 478, settings = 560, quests = 450, rewards = 504, top = 564, cases = 592 }

-- Заново строит открытый экран (после смены размера окна или настройки)
function Menu:rebuild()
	local name = self.visible_screen
	-- картинки гардероба переживают перестройку: забираем их до того, как сломаем экран
	self.previews:release()
	if self.keep_scroll then
		self:keep_scroll()
	end
	for _, screen in self.screens do
		screen:Destroy()
	end
	table.clear(self.screens)
	table.clear(self.live)
	self.slider, self.cross_preview = nil, nil
	if name == "" or not name then
		self.transitionKey = nil
		return
	end
	local screen = frame(self.root, 0, 0, self.w, self.h)
	self.screens[name] = screen
	-- На телефоне и низком экране уводим верх страницы из-под кнопок Roblox.
	local top = 0
	if name ~= "main" then
		local inset = GuiService:GetGuiInset()
		local space = if name == "shop" then 24 else max(0, (self.h - (PAGE_HEIGHT[name] or 648)) / 2)
		local safe = math.ceil(inset.Y / self.k) + 6
		top = max(0, safe - space) / (1 - space / self.h)
		if top > 0 then
			make("UIScale", screen, { Scale = 1 - top / self.h })
		end
	end
	self.pageScale = 1 - top / self.h
	local offset = UDim2.fromOffset(self.w * top / self.h / 2, top)
	screen.Position = offset
	local tab = if name == "settings" then self.tab elseif name == "shop" then self.closet
		elseif name == "rewards" then self.rtab elseif name == "gunsmith" then self.armoryTab or Arsenal.category(self.mod_gun) else ""
	local key = name .. "/" .. tostring(tab)
	if self.transitionKey ~= key then
		self.transitionKey = key
		screen.Position = offset + UDim2.fromOffset(0, 9)
		TweenService:Create(screen, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = offset }):Play()
	end
	if name == "main" then
		self:build_main(screen)
	elseif name=="bench" then self:bench(screen)
	elseif name == "pause" then
		self:build_pause(screen)
	elseif name == "settings" then
		self:build_settings(screen)
	elseif name == "shop" then
		self:build_shop(screen)
	elseif name == "cases" then
		self:build_cases(screen)
	elseif name == "gunsmith" then
		self.armoryDirty = true
		self:build_gunsmith(screen)
	elseif name == "rewards" then
		self:build_rewards(screen)
	elseif name == "quests" then
		self:build_quests(screen)
	elseif name == "top" then
		self:build_top(screen)
	end
end

-- Сервер прислал банк, покупки и лодаут
function Menu:profile_changed()
	local profile = self.ctx.online.profile
	local wanted = self.wanted
	if wanted and profile.owned[wanted.id] then
		self.wanted = nil
		if wanted.slot then
			self:wear(wanted.slot, wanted.id)
		end
	end
	-- купленный в магазине скин сразу надевается
	local skin = self.wanted_skin
	if skin and profile.skins[Skins.key(skin.kind, skin.index)] then
		self.wanted_skin = nil
		self:wear_skin(skin.kind, skin.index,skin.gun)
	end
	if self.state == "main" then
		self.ctx.weapon:set_loadout(profile.loadout, profile.mods)
		if self.page=="gunsmith" and self.armoryTab=="LOADOUTS" then
			self.mod_gun,self.compareSlot,self.weaponPage=profile.loadout[1],1,nil
		end
		if self.page == "gunsmith" and not self.armoryTab then
			self:show_mods()
		elseif self.page == "shop" or self.page == "cases" then
			self:preview_skin()
		end
	end
	local name = self.visible_screen
	if name == "main" or name == "shop" or name == "cases" or name == "gunsmith" or name == "top" then
		self:rebuild()
	end
end

function Menu:bought(_id: string)
	self.sounds.bought:play()
end

-- что будет стоять на стволе, если взять то, на что смотрят
function Menu:picked_mods(): { [string]: string }
	local equipped = table.clone(self.ctx.online.profile.mods[self.mod_gun] or {})
	if self.mod_pick then
		equipped[self.mod_slot] = if self.mod_pick == "none" then nil else self.mod_pick
	end
	return equipped
end

-- Примерка в хабе с выбранным обвесом до покупки.
function Menu:show_mods()
	if self.state ~= "main" then
		return
	end
	local weapon = self.ctx.weapon
	weapon.lobby = "rest"
	weapon:set_mods(self.mod_gun, self:picked_mods())
	weapon:preview(self.mod_gun)
	Skins.apply(self.ctx.player.model, weapon)
end

-- В оружейной и при осмотре раскраски показываем отдельно только оружие.
function Menu:hides_player(): boolean
	return self.armory.shown or (self.state == "main" and self.page == "shop" and self.closet == "weapon")
end

-- Открыть ствол в мастерской: камера подлетает к нему
-- Browsing categories only previews. A deliberate card tap equips an owned gun.
function Menu:pickWeapon(id: string)
	local profile=self.ctx.online.profile
	local slot=self:slot_for(id,self.compareSlot)
	if profile.loaded and profile.owned[id] and profile.loadout[slot]~=id then
		self:wear(slot,id)
	end
	self:select_gun(id)
end

function Menu:focusSlot(slot: number)
	self.armoryTab,self.customizing,self.confirmSave,self.weaponPage=nil,false,nil,nil
	if slot<3 then self.compareSlot=slot end
	self:select_gun(self.ctx.online.profile.loadout[slot])
end

function Menu:select_gun(id: string)
	self:drop_preview()
	self.mod_gun = id
	if #Mods.options(id, self.mod_slot) == 0 then
		self.mod_slot = if #Mods.options(id,"muzzle") > 0 then "muzzle" else "grip"
	end
	self.denied = nil
	self:show_mods()
	self:rebuild()
end

-- В какую ячейку пойдёт ствол: тяжёлое всегда в третью, остальное в выбранную из первых двух
function Menu:slot_for(id: string, slot: number?): number
	if Arsenal.is_heavy(id) then
		return 3
	end
	return if slot == 2 then 2 else 1
end

-- Купить ствол прямо со страницы и сразу взять в ячейку
function Menu:buy_gun(id: string, slot: number?)
	local profile = self.ctx.online.profile
	if profile.loaded and profile.skulls >= Arsenal.GUNS[id].price then
		self.wanted = { id = id, slot = slot }
		self.ctx.online:buy(id)
	else
		self.sounds.deny:play()
		self.denied = id
	end
end

-- Поставить ствол в ячейку (из другой он меняется местами)
function Menu:wear(slot: number, id: string)
	local profile = self.ctx.online.profile
	slot = self:slot_for(id, slot)
	if slot < 3 and profile.loadout[3 - slot] == id then
		profile.loadout[3 - slot] = profile.loadout[slot]
	end
	profile.loadout[slot] = id
	self.ctx.online:equip(slot, id)
	if self.state == "main" then
		self.ctx.weapon:set_loadout(profile.loadout,profile.mods)
	end
end

-- убрать примерку: на стволах снова то, что действительно стоит
function Menu:drop_preview()
	self.mod_pick = nil
	if self.state ~= "main" then
		return
	end
	local weapon, profile = self.ctx.weapon, self.ctx.online.profile
	for _, id in Arsenal.ORDER do
		weapon:set_mods(id, profile.mods[id])
	end
	Skins.apply(self.ctx.player.model, weapon)
end

function Menu:show(name: string)
	self.lobbyFocus.Enabled = name == "main" or name=="cases" or name=="shop"
	self.lobbyFocus.InFocusRadius=if name=="cases" or name=="shop" then .45*Mathx.S else 1.15*Mathx.S
	self.visible_screen = name
	self:rebuild()
end

-- Состояния -------------------------------------------------------------

function Menu:turn(angle: number)
	local player = self.ctx.player
	self.yaw = angle
	player.model_yaw = angle
	player.target_yaw = angle
	player.model_cf = rotY(angle)
end

function Menu:view_target(name: string): (CFrame, number)
	local view = VIEWS[name]
	local at_player = self.ctx.player.body.pos
	local sway = V(sin(self.clock * 0.4) * 0.035, sin(self.clock * 0.27) * 0.018, 0)
	return CFrame.lookAt(at_player + view[1] + sway, at_player + view[2]), view[3]
end

-- Хаб: персонаж стоит лицом к камере, матч идёт без нас
function Menu:open_main()
	Arena.show(self.ctx.player.world,Arena.BLOOM)
	self.state = "main"
	self.page = ""
	self.previewing = false
	self.deploying = false
	Config.locked = true
	self.ctx.weapon:preview(nil)
	self:turn(math.pi)
	self.ctx.hud:set_visible(false)
	self.ctx.weapon.lobby = "rest"
	self.ctx.weapon.lobby_blend = 1
	self.ctx.player.model.lobbyRest = 1
	self.cam, self.fov = self:view_target("main")
	self:show("main")
end

function Menu:deploy()
	if not self.ctx.online.profile.loaded then return end
	if self.deploying then
		return
	end
	self.deploying = true
	self.ctx.online:deploy()
	self:rebuild()
end

-- Сервер дал место: переносимся туда и заезжаем камерой за спину
function Menu:spawned(pos: Vector3, yaw: number)
	local ctx = self.ctx
	self.deploying = false
	self.state = "intro"
	self.page = ""
	self.previewing = false
	self.intro = 0
	ctx.weapon.lobby = ""
	ctx.weapon.lobby_blend = 0
	ctx.weapon:preview(nil)
	ctx.player:reset()
	ctx.weapon:reset()
	ctx.player:respawn(pos, yaw)
	self:show("")
end

function Menu:enter_game()
	self.ctx.hud:start_round()
	self.state = "game"
	self.page = ""
	self.previewing = false
	Config.locked = false
	self.ctx.weapon.lobby = ""
	self.ctx.hud:set_visible(true)
	self:show("")
end

function Menu:pause()
	self.state = "pause"
	self.page = ""
	Config.locked = true
	self:show("pause")
end

function Menu:resume()
	if self.visible_screen=="bench" then self.ctx.hud:set_visible(true) end
	self:set_preview(false)
	self.page = ""
	self.state = "game"
	Config.locked = false
	self:show("")
end

-- катсцена финала важнее любых окон в матче
function Menu:interrupt()
	self.wardrobeGun = nil
	if self.state == "pause" then
		if self.page ~= "" then
			self:close_page()
		end
		self:resume()
	end
end

function Menu:to_main()
 if self.training then self:exitRange() return end
	self.ctx.online:leave()
	self.ctx.reset()
	self:open_main()
end

-- keep: в магазин пришли за конкретной пушкой, выбор не менять
function Menu:open_page(name: string, keep: boolean?)
	self.page = name
	self.waiting = nil
	if name == "settings" then
		if self.state == "pause" then
			self.ctx.hud:set_visible(false)
		end
		self:set_preview(self.tab == "camera")
	elseif name == "gunsmith" then
		if self.state == "pause" then
			self.ctx.hud:set_visible(false)
		end
		-- сразу видно своё оружие: то, что в первом слоте
		self.armoryTab,self.confirmSave,self.pickGadget,self.pickPerk=nil,nil,nil,nil
		self.compareSlot,self.ownedOnly,self.weaponPage=1,false,nil
		self.customizing = false
		self.mod_gun = self.ctx.online.profile.loadout[1]
		self.mod_slot, self.mod_pick, self.denied = "sight", nil, nil
		if #Mods.options(self.mod_gun, "sight") == 0 then
			self.mod_slot = if #Mods.options(self.mod_gun,"muzzle") > 0 then "muzzle" else "grip"
		end
		if self.state == "main" then
			self:drop_preview()
			self:show_mods()
		end
	elseif name == "shop" then
		if self.state == "pause" then
			self.ctx.hud:set_visible(false)
		end
		self:set_closet(self.closet)
	elseif name == "cases" then
		self.caseX = nil
		self.case = { state = "idle" }
		if self.state == "main" then
			self.ctx.weapon:equip(1)
			self.ctx.weapon.lobby = "rest"
		end
		self:face_closet()
		self:preview_skin()
	end
	self:show(name)
end

function Menu:close_page()
	if self.page=="shop" and self.closet=="weapon" and self.wardrobeGun then
		self.wardrobeGun=nil
		self.skin_pick=nil
		self:rebuild()
		return
	end
	if self.page == "gunsmith" then
		self:drop_preview()
	elseif self.page == "shop" or self.page == "cases" then
		-- примерка снята: на тебе то, что действительно надето
		self.item_pick, self.case = nil, nil
		Skins.apply(self.ctx.player.model, self.ctx.weapon)
		if self.state == "main" then
			self:turn(math.pi)
		end
	end
	self:set_preview(false)
	if self.state == "pause" then
		self.ctx.hud:set_visible(true)
	end
	self.wanted, self.wanted_skin = nil, nil
	self.page = ""
	self.waiting = nil
	self.ctx.weapon:preview(nil)
	if self.state == "main" then
		self.ctx.weapon:equip(1)
		self.ctx.weapon.lobby = "rest"
	end
	self:show(if self.state == "main" then "main" else "pause")
end

-- Вкладка «Camera»: за настройками видно, как будет в игре
function Menu:set_preview(on: boolean)
	if on == self.previewing then
		return
	end
	self.previewing = on
	local weapon = self.ctx.weapon
	if on then
		if self.state == "main" then
			self:turn(0)
			weapon.lobby = ""
		else
			self.cam, self.fov = weapon:camera_cframe(), weapon.cam_fov
		end
	elseif self.state == "main" then
		self:turn(math.pi)
		weapon.lobby = "rest"
	end
end

-- Где стоит камера в этом кадре (в метрах)
function Menu:camera(delta: number, game_view: CFrame, game_fov: number): (CFrame, number)
	self:tick_live(delta)
	self:case_step(delta)
	self.clock += delta
	local armory = self.state == "main" and IN_ARMORY[self.page] == true and not self.armoryTab
	if not armory then
		self.armory:hide()
	end
	if self.state == "game" then return game_view, game_fov end
	if self.previewing then
		local k = 1 - exp(-10 * delta)
		self.cam = self.cam:Lerp(self.ctx.weapon:rig_cframe(), k)
		self.fov = Mathx.lerp(self.fov, Config.values.fov, k)
	elseif armory then
		-- список слева, ствол крупно в свободной части экрана над кнопками
		local pageScale=self.pageScale or 1
		local scale=pageScale*ARMORY_SCALE
		local margin=(1-scale)/2
		local l,r,cy,ht=Menu.gunBounds(self.w)
		local from,to=margin+l/self.w*scale,margin+r/self.w*scale
		local middle=1-pageScale/2+(cy-324)/self.h*scale
		local tall=ht/self.h*scale
		local fresh = not self.armory.shown
		self.armory:show()
		if fresh or self.armoryDirty then
			self.armory:focus(self.mod_gun, self:picked_mods())
			self.armoryDirty = false
		end
		local target, fov = self.armory:view(self.w / self.h, from, to, middle, tall)
		if fresh then
			self.cam, self.fov = target, fov
		end
		self.armory:step(delta, self.cam)
		local k = 1 - exp(-6 * delta)
		self.cam = self.cam:Lerp(target, k)
		self.fov = Mathx.lerp(self.fov, fov, k)
	elseif self.state == "main" then
		if self.visible_screen == "main" and self.shown_count ~= self.ctx.online:count() then
			self:rebuild()
		end
		local target, fov = self:closet_view()
		if not target then
			target, fov = self:view_target(if self.page == "shop" then self.closet else "main")
		end
		-- из оружейной обратно к персонажу без пролёта сквозь всю карту
		local far = (self.cam.Position - target.Position).Magnitude > 30
		local k = if far then 1 else 1 - exp(-7 * delta)
		self.cam = self.cam:Lerp(target, k)
		self.fov = Mathx.lerp(self.fov, fov, k)
	elseif self.state == "intro" then
		self.intro = min(self.intro + delta / INTRO_TIME, 1)
		local back = 1 - Mathx.smoothstep(0, 1, self.intro)
		self.cam = game_view * CFrame.new(0, 0.7 * back, 2.6 * back)
		self.fov = game_fov + 14 * back
		if self.intro >= 1 then
			self:enter_game()
		end
	else
		return game_view, game_fov
	end
	return self.cam, self.fov
end

-- Ввод ------------------------------------------------------------------

-- На телефоне в левом верхнем углу сидит кнопка Roblox, поэтому заголовки там отъезжают вправо
function Menu:openBench()
	if not self.training or self.state~="game" then return end
	local p=self.ctx.player.body.pos
	if Vector2.new(p.X+2,p.Z-8).Magnitude>=3.25 then return end
	self.state="pause"
	Config.locked=true
	self.ctx.hud:set_visible(false)
	self:show("bench")
end
function Menu:on_input(input, processed: boolean)
 if self.vote then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		-- в главном меню персонажа можно покрутить мышью
		if not processed and self.state == "main" and (self.page == "" or self.page == "shop" or self.page == "cases" or IN_ARMORY[self.page]) then
			self.dragging = true
			self.drag_x = input.Position.X
		end
		return
	end
	if input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	local code = input.KeyCode
 if self.training and not processed and self.state=="game" and not UIS:GetFocusedTextBox() and code==Enum.KeyCode.E then self:openBench() end
 if self.training and code==Enum.KeyCode.T and not processed and not UIS:GetFocusedTextBox() and self.state=="game" then self:exitRange() return end
	if self.waiting then
		if code ~= Enum.KeyCode.Escape then
			Config.bind(self.waiting, code)
		end
		self.waiting = nil
		self:rebuild()
		return
	end
	if UIS:GetFocusedTextBox() then
		return
	end
	if code == Enum.KeyCode.E and not processed and self.state == "main" and self.visible_screen == "main"
		and self.page == "" and not self.popup and not self.deploying and not GuiService.MenuIsOpen then
		self:deploy()
		return
	end
	if code == Enum.KeyCode.M or code == Enum.KeyCode.P then
		if self.page ~= "" then
			self:close_page()
		elseif self.state == "game" then
			self:pause()
		elseif self.state == "pause" then
			self:resume()
		end
	end
end

-- Заготовки -------------------------------------------------------------

local FADE = TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

function Menu:button(parent, x, y, w, h, text: string, action, size: number?, align: string?, on: boolean?, style: string?)
	local tab=style=="tab"
	local deploy=style=="deploy" or (on and text~="" and style~="switch")
	local base=if deploy then Theme.Accent elseif on then Color3.fromRGB(84,62,29) elseif tab then Theme.Navy else Theme.Raised
	local alpha=if tab then .40 elseif style=="soft" then .20 else .02
	local button = make("TextButton", parent, {
		Name = if text ~= "" then text else "Card", Text = "",
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BorderSizePixel = 0,
		AutoButtonColor = false, Selectable = false, BackgroundColor3 = base, BackgroundTransparency = alpha,
	})
	corner(button,6)
	local pad = if align == "left" then 16 else 0
	local words = label(button, text, size or 16, if deploy then Theme.Navy elseif on then Theme.Highlight else Theme.Text,
		pad, 0, w - pad, h, align or "center")
	words.FontFace = if deploy or (size or 0)>=17 then Theme.Display else Theme.Bold
	local function hover(active)
		local hoverColor = if deploy then Theme.Highlight else base:Lerp(WHITE, 0.12)
		TweenService:Create(button, FADE, {
			BackgroundColor3 = if active then hoverColor else base,
			BackgroundTransparency = if active then (if tab then .1 else 0) else alpha,
		}):Play()
	end
	button.MouseButton1Down:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.065), {
			BackgroundColor3 = base:Lerp(Theme.Navy, 0.22),
			BackgroundTransparency = math.max(0, alpha - 0.22),
		}):Play()
	end)
	button.MouseButton1Up:Connect(function() hover(not Input.touch) end)
	button.MouseEnter:Connect(function()
		self.sounds.hover:play()
		hover(true)
	end)
	button.MouseLeave:Connect(function() hover(false) end)
	button.Activated:Connect(function()
		self.sounds.click:play()
		action()
	end)
	return button, words
end

-- окно по центру с затемнением вокруг
function Menu:window(screen, w: number, h: number, dim: number, center_x: number?)
	if dim > 0 then
		local back = frame(screen, 0, 0, self.w, self.h, C(0.01, 0.015, 0.03), 1 - dim)
		back.Active = true
	end
	local panel = frame(screen, floor((center_x or self.w / 2) - w / 2), floor((self.h - h) / 2), w, h, PANEL, 0.06)
	panel.Active = true
	Theme.glass(panel, 24)
	return panel
end

-- Экраны ----------------------------------------------------------------

-- Сколько черепов лежит в банке
function Menu:balance(parent, x: number, y: number, w: number)
	local profile = self.ctx.online.profile
	local box = frame(parent, x, y, w, 56, PANEL, 0.2)
	Theme.glass(box, 16)
	skull_icon(box, 34, 27, 1.5)
	-- в узкой плашке подпись уходит под число, иначе налезает на него
	local narrow = w < 280
	local amount = label(box, tostring(profile.skulls), if narrow then 24 else 28, WHITE, 66, if narrow then 2 else 6, w - 76, if narrow then 34 else 44)
	amount.FontFace = Theme.Display
	local note = if not profile.loaded then "loading..." elseif profile.persistent then "skulls" else "test balance"
	label(box, note, if narrow then 11 else 13, MUTED, if narrow then 66 else w - 122, if narrow then 35 else 18, 120, if narrow then 16 else 20,
		if narrow then "left" else "right")
end

local TOUCH_HELP = {
	{ "Move", "left thumb" },
	{ "Sprint", "push the stick to the edge" },
	{ "Look", "drag the right side" },
	{ "Fire", "round button, drag to aim" },
	{ "Aim", "tap once, tap to stop" },
	{ "Jump, again in the air", "arrows" },
	{ "Slide", "SLIDE while sprinting" },
	{ "Wall ride", "jump along a wall" },
	{ "Reload", "circle arrow" },
	{ "Weapons", "tap the slot" },
	{ "Restore shield", "slot 4, then tap fire" },
	{ "Gadget", "tap its slot" },
	{ "Skull perk", "tap the card" },
	{ "Scores", "SCORE button" },
}


function Menu:apply_video()
	Config.apply_colors()
	Lighting.GlobalShadows = Config.values.shadows
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if bloom then
		bloom.Enabled = Config.values.bloom
	end
	self.ctx.others:recolor()
end

-- настройку поменяли: картинка и обводка обновляются сразу
-- Картинка прицела в настройках: те же палки, что в бою
function Menu:draw_cross(box)
	if not box or not box.Parent then
		return
	end
	for _, old in self.cross_bars or {} do
		old:Destroy()
	end
	self.cross_bars = {}
	local values = Config.values
	local color = Config.CROSSHAIRS[values.crosshair][2]
	local length, width, gap = values.cross_size, values.cross_width, values.cross_gap
	local cx, cy, half = floor(box.Size.X.Offset / 2), floor(box.Size.Y.Offset / 2), floor(width / 2)
	local bars = {}
	if length > 0 then
		bars = { { gap, -half, length, width }, { -gap - length, -half, length, width },
			{ -half, gap, width, length }, { -half, -gap - length, width, length } }
	end
	if values.cross_dot then
		table.insert(bars, { -half, -half, width, width })
	end
	if values.cross_outline then
		for _, r in bars do
			table.insert(self.cross_bars, frame(box, cx + r[1] - 1, cy + r[2] - 1, r[3] + 2, r[4] + 2, C(0, 0, 0)))
		end
	end
	for _, r in bars do
		table.insert(self.cross_bars, frame(box, cx + r[1], cy + r[2], r[3], r[4], color))
	end
end

-- Сохранённые настройки пришли с сервера: переодеться и перерисовать меню
function Menu:settings_loaded()
	-- некупленный скин из старого сохранения не надеваем
	if not self:skin_owned("character", Config.values.skin) then
		Config.values.skin = 1
	end
	for _,id in Arsenal.ORDER do
		local i=Skins.selected(id)
		Config.values["paint_"..id]=if self:skin_owned("weapon",i) then i else 1
	end
	self:check_wear()
	self:apply_video()
	Skins.apply(self.ctx.player.model, self.ctx.weapon)
	self.ctx.online:look()
	self:rebuild()
end

function Menu:put(key: string, value)
	Config.values[key] = value
	self:draw_cross(self.cross_preview)
	self:apply_video()
	if key == "bots_fire" then
		self.ctx.online:bots_fire()
	end
end

function Menu:slider_row(panel, y: number, text: string, key: string, low: number, high: number, step: number, format: string, label_width: number)
	local width = panel.Size.X.Offset - 60
	label(panel, text, 17, TEXT, 30, y, label_width, 30)
	local x = 30 + label_width + 12
	local w = width - label_width - 12 - 82
	local hit = make("TextButton", panel, {
		Position = UDim2.fromOffset(x, y - 2), Size = UDim2.fromOffset(w, 34), Text = "",
		BackgroundTransparency = 1, AutoButtonColor = false, Selectable = false,
	})
	local track = frame(hit, 0, 14, w, 6, WHITE, 0.84)
	corner(track, 3)
	local fill = frame(track, 0, 0, 0, 6, Theme.Accent)
	corner(fill, 3)
	local knob = frame(hit, 0, 8, 10, 18, WHITE)
	corner(knob, 9)
	local amount = label(panel, "", 16, ACCENT, x + w + 12, y, 70, 30, "right")
	local function paint()
		local value = Config.values[key]
		local part = math.clamp((value - low) / (high - low), 0, 1)
		fill.Size = UDim2.fromOffset(floor(w * part + 0.5), 6)
		knob.Position = UDim2.fromOffset(floor(w * part - 5 + 0.5), 8)
		amount.Text = if format == "%" then ("%d%%"):format(floor(value * 100 + 0.5)) else format:format(value)
	end
	local function drag(mouse_x: number)
		local part = math.clamp((mouse_x - track.AbsolutePosition.X) / max(track.AbsoluteSize.X, 1), 0, 1)
		local value = low + floor(part * (high - low) / step + 0.5) * step
		self:put(key, math.clamp(value, low, high))
		paint()
	end
	hit.MouseButton1Down:Connect(function(mouse_x)
		self.slider = drag
		if string.sub(key, 1, 4) == "vol_" then
			self.released = function()
				self.sounds[key]:play()
			end
		end
		drag(mouse_x)
	end)
	paint()
end


function Menu:reset_tab()
	local groups = {
		game = { "aim_view", "sens", "aim_sens", "invert_y", "outline", "bots_fire" },
		aim = { "cross_unified", "cross_dynamic", "crosshair", "cross_size", "cross_gap", "cross_width", "cross_dot", "cross_outline" },
		camera = { "cam_distance", "cam_side", "cam_height", "cam_shoulder", "fov", "shake", "aspect" },
		video = { "shadows", "bloom", "show_fps" },
		sound = { "vol_master", "vol_weapon", "vol_hits", "vol_moves", "vol_ui" },
	}
	if self.tab == "keys" then
		Config.reset_keys()
	else
		Config.reset(groups[self.tab])
	end
	self:apply_video()
	if self.tab == "game" then
		self.ctx.online:bots_fire()
	end
	self:rebuild()
end

-- Та же модель, что в боевом интерфейсе.
function Menu:gear_icon(parent, id: string, mods, x: number, y: number, w: number, h: number)
	local view = Previews.icon(id, mods, w / h)
	view.Position = UDim2.fromOffset(x, y)
	view.Size = UDim2.fromOffset(w, h)
	view.Parent = parent
	return view
end

local function bold(node)
	node.FontFace = Theme.Bold
	return node
end

-- Слева текущий набор и каталог, справа модель, характеристики и выбор слота.
function Menu:build_gunsmith(screen)
	local profile = self.ctx.online.profile
	if not profile.owned[self.mod_gun] then
		self.customizing = false
	end
	if self.state ~= "main" then
		local back = frame(screen, 0, 0, self.w, self.h, C(0.03, 0.04, 0.07), 0.1)
		back.Active = true
	end
	local host = frame(screen, 0, floor((self.h - 648) / 2), self.w, 648)
	Theme.glass(frame(host, 16, 10, 372, 628, PANEL, 0.12), 22)
	title(host, "Armory", 31, 34, 20, 198, 40)
	label(host, "Loadout", 13, MUTED, 274, 25, 96, 28, "right")
	self:mountBack(host)
	self:balance(host, self.w - 370, 10, 220)
	for slot = 1, 3 do
		local id = profile.loadout[slot]
		local chosen = self.mod_gun == id
		local card = self:button(host, 32 + (slot - 1) * 115, 65, 110, 86, "", function()
			self:focusSlot(slot)
		end)
		if chosen then
			corner(frame(card, 0, 0, card.Size.X.Offset, card.Size.Y.Offset, Theme.Accent, 0.8), 12)
		end
		bold(label(card, if slot == 3 then "3 • HEAVY" else `SLOT {slot}`, 12, if chosen then ACCENT else MUTED, 8, 4, 98, 18))
		self:gear_icon(card, id, profile.mods[id], 5, 22, 100, 42)
		local name = bold(label(card, Arsenal.GUNS[id].title, 13, TEXT, 4, 65, 102, 20, "center"))
		name.TextScaled = true
		make("UITextSizeConstraint", name, { MaxTextSize = 14, MinTextSize = 8 })
	end

	if self.customizing then
		self:build_attachments(host)
	else
		self:build_gun_list(host)
	end
	self:build_showcase(host)
end

function Menu:build_gun_list(host)
	local profile = self.ctx.online.profile
	-- вкладки по видам оружия
	local open = Arsenal.category(self.mod_gun)
	local list = {}
	for i, group in Arsenal.CATEGORIES do
		local wide = 82
		local on = group.id == open
		if on then
			list = group.list
		end
		self:button(host, 32+(if i<=4 then i-1 else i-5)*(wide+5), if i<=4 then 162 else 198, wide, 32, TAB_SHORT[group.id], function()
			-- на вкладке сразу смотрим на своё, если что-то из неё взято
			local pick = group.list[1]
			for _, id in profile.loadout do
				if table.find(group.list, id) then
					pick = id
					break
				end
			end
			self:select_gun(pick)
		end, 14, "center", on, if on then nil else "soft")
	end
	for i, id in list do
		local gun = Arsenal.GUNS[id]
		local row = self:button(host, 32, 245 + (i - 1) * 65, LIST_W, 58, "", function()
			self:pickWeapon(id)
		end)
		if id == self.mod_gun then
			corner(frame(row, 0, 0, LIST_W, 58, Theme.Accent, 0.74), 12)
		end
		self:gear_icon(row, id, profile.mods[id], 6, 5, 112, 48)
		bold(label(row, gun.title, 18, WHITE, 126, 6, 208, 24))
		local at = table.find(profile.loadout, id)
		if at then
			bold(label(row, `EQUIPPED  •  SLOT {at}`, 13, ACCENT, 126, 31, 208, 20))
		elseif profile.owned[id] then
			label(row, "OWNED", 13, GOOD, 126, 31, 208, 20)
		else
			bold(label(row, tostring(gun.price), 17, WHITE, 126, 31, 26, 20, "right"))
			skull_icon(row, 168, 41, 0.62)
		end
	end
end

-- Обвесы выбранного ствола: щелчок по строке примеряет, кнопка справа ставит или покупает
function Menu:build_attachments(host)
	local online = self.ctx.online
	local profile = online.profile
	local gun = self.mod_gun
	local equipped = profile.mods[gun] or {}
	title(host, "ATTACHMENTS", 22, 32, 0, 330, 30)
	for i, slot in Mods.SLOTS do
		local usable = #Mods.options(gun, slot.id) > 0
		local tab, word = self:button(host, 32 + (i - 1) * 69, 46, 64, 36, SLOT_SHORT[slot.id], function()
			if usable then
				self:drop_preview()
				self.mod_slot = slot.id
				self:show_mods()
				self:rebuild()
			end
		end, 14, "center", self.mod_slot == slot.id)
		if not usable then
			tab.BackgroundTransparency = 0.97
			word.TextTransparency = 0.7
		end
	end

	local rows = { "none" }
	for _, id in Mods.options(gun, self.mod_slot) do
		table.insert(rows, id)
	end
	local current = equipped[self.mod_slot] or "none"
	local pick = self.mod_pick or current
	local function put(id: string)
		local want = if id == "none" then nil else id
		local list = table.clone(profile.mods[gun] or {})
		list[self.mod_slot] = want
		profile.mods[gun] = list
		online:mod_equip(gun, self.mod_slot, want)
		self.mod_pick = nil
		self:show_mods()
		self:rebuild()
	end
	for i, id in rows do
		local mod = Mods.LIST[id]
		local y = 92 + (i - 1) * (if #rows > 5 then 57 else 64)
		local owned = mod == nil or profile.mods_owned[Mods.key(gun, id)] == true
		local row = self:button(host, 32, y, 236, 54, "", function()
			self.mod_pick = id
			self:show_mods()
			self:rebuild()
		end)
		if pick == id then
			corner(frame(row, 0, 0, 236, 54, Theme.Accent, 0.74), 12)
		end
		if mod then
			bold(label(row, mod.title, 17, WHITE, 10, 3, 220, 20))
			label(row, "+ " .. mod.pro, 12, GOOD, 10, 22, 220, 16)
			if mod.con ~= "" then
				label(row, "− " .. mod.con, 12, BAD, 10, 36, 220, 16)
			end
		else
			label(row, "Stock", 17, TEXT, 10, 0, 200, 54)
		end
		if current == id then
			local box = frame(host, 274, y, 98, 54, WHITE, 0.88)
			corner(box, 4)
			bold(label(box, "EQUIPPED", 13, GOOD, 0, 0, 98, 54, "center"))
		elseif owned then
			self:button(host, 274, y, 98, 54, "EQUIP", function()
				put(id)
			end, 18, "center", true)
		else
			local rank = table.find(Mods.track(gun),id)
			bold(label(host, `RANK {rank}`, 15, Theme.Highlight, 274, y, 98, 54, "center"))
		end
	end
end

-- Правая часть: сам ствол, его цифры и главная кнопка
function Menu:build_showcase(host)
	local profile = self.ctx.online.profile
	local gun = self.mod_gun
	local info = Arsenal.GUNS[gun]
	local left, right = 396, self.w - 32
	local mid = floor((left + right) / 2)
	if self.state ~= "main" then
		-- в матче комнаты оружейной нет: крупная картинка ствола
		local box = frame(host, mid - 270, 86, 540, 296, WHITE, 0.95)
		corner(box, 6)
		self:gear_icon(box, gun, self:picked_mods(), 10, 8, 520, 280)
		local xp = (profile.weaponXP or {})[gun] or 0
		local rank = Mods.rank(gun,xp)
		local maxRank = #Mods.track(gun)
		local goal = Mods.threshold(math.min(rank+1,maxRank))
		local caption = if rank==maxRank then "MASTERED" else `RANK {rank}    {xp} / {goal} XP`
		label(host,caption.."    •    Changes apply on respawn",14,ACCENT,mid-270,377,540,20,"center")
		frame(host,mid-270,399,540,4,Theme.Raised)
		frame(host,mid-270,399,540*xp/goal,4,Theme.Accent)
	else
		label(host, "drag to rotate", 13, MUTED, mid - 100, 90, 200, 18, "center")
	end
	local w = math.min(right - left, 790)
	local pane = Theme.glass(frame(host, mid - w / 2, 410, w, 220, PANEL, 0.13), 22)
	title(pane, info.title, 28, 22, 12, w - 252, 40)
	local about = label(pane, info.about, 14, Theme.Muted, 22, 55, w - 260, 55)
	about.TextWrapped = true
	local spec = Mods.spec(gun, self:picked_mods())
	local current = Mods.stats(gun, Mods.spec(gun, profile.mods[gun] or {}))
	local stats = Mods.stats(gun, spec)
	local summary = if info.fire == "melee" then "Melee" elseif Arsenal.is_heavy(gun) then "Heavy weapon" else "Primary weapon"
	label(pane, summary, 14, ACCENT, 22, 112, 190, 24)
	for i, stat in stats do
		local y = 11 + (i - 1) * 19
		local value = floor(stat[2] * 100 + 0.5)
		local diff = value - floor(current[i][2] * 100 + 0.5)
		local actual = if i == 1 then ("%.1f"):format(spec.damage * (spec.pellets or 1))
			elseif i == 2 then (if info.fire == "melee" then "—" else tostring(spec.mag)) else tostring(value) .. "/100"
		local color = if diff > 0 then GOOD elseif diff < 0 then BAD else TEXT
		label(pane, stat[1], 13, MUTED, w - 221, y, 100, 19)
		bold(label(pane, actual, 14, color, w - 113, y, 91, 19, "right"))
	end
	local heavy = Arsenal.is_heavy(gun)
	local owned = profile.owned[gun]
	local can = profile.loaded and profile.skulls >= info.price
	if not owned then
		label(pane, if can then `Price   {info.price} skulls` else `Need {info.price} skulls`,
			15, if can then Theme.Gold else Theme.Hot, 180, 112, 204, 24, "right")
	end
	-- Слот выбирается после просмотра модели. Тяжёлое остаётся в третьем.
	for _, slot in (if heavy then { 3 } else { 1, 2 }) do
		local active = profile.loadout[slot] == gun
		local caption = if heavy then "Heavy  ·  Slot 3" else `Slot {slot}`
		local word = if active then caption .. "   ✓" elseif owned then caption else "Buy  ·  " .. caption
		self:button(pane, 18 + (if slot == 2 then 195 else 0), 157, if heavy then 380 else 185, 46, word, function()
			if active then return end
			if owned then
				self:wear(slot, gun)
				self:show_mods()
			else
				self:buy_gun(gun, slot)
			end
			self:rebuild()
		end, 17, "center", active or (not owned and can))
	end
	if not owned then return end
	-- Доступные слоты зависят от оружия.
	for _, part in Mods.SLOTS do
		if #Mods.options(gun, part.id) > 0 then
			self:button(pane, w - 202, 157, 184, 46, if self.customizing then "Done" else "Attachments", function()
				self:customize(not self.customizing)
			end, 20)
			break
		end
	end
end

-- Открыть или закрыть обвесы выбранного ствола
function Menu:customize(on: boolean)
	self:drop_preview()
	self.customizing = on
	self:show_mods()
	self:rebuild()
end

-- Вкладка UTILITY: одна приблуда на клавише, выбирается как оружие
function Menu:equip_utility(id: string)
	self.ctx.player.utility:cancel()
	Config.values.utility = id
	self.ctx.online:saveOptions()
	self.sounds.bought:play()
	self:rebuild()
end


local kit = {
	frame = frame, corner = corner, label = label, title = title, skull_icon = skull_icon, make = make,
}
require(script.Parent.MenuMeta)(Menu, kit)
require(script.Parent.MenuWardrobe)(Menu, kit)

local MetaRef = require(script.Parent.Meta)
local D = Theme.Edition
local rgb = Color3.fromRGB
local fog, paper, ink = rgb(184,197,208), rgb(242,246,246), Theme.Navy
local accent = Theme.Accent
local display = Theme.Display
local mono = Font.fromEnum(Enum.Font.Code)
local round = ({3,19,7})[D]
local function slab(p,x,y,w,h,col,trans,r)
	local node = frame(p,x,y,w,h,col,trans)
	if (r or round)>0 then corner(node,r or round) end
	return node
end
local function words(p,s,x,y,w,h,size,col,face,align)
	local node=label(p,s,size,col or paper,x,y,w,h,align)
	node.FontFace=face or Theme.Bold
	node.TextTruncate=Enum.TextTruncate.AtEnd
	return node
end
local function shade(p,x,y,w,h,rotation,strength)
	local pane=frame(p,x,y,w,h,ink)
	make("UIGradient",pane,{Rotation=rotation,Transparency=NumberSequence.new({
		NumberSequenceKeypoint.new(0,1-strength),NumberSequenceKeypoint.new(0.52,1-strength*0.68),NumberSequenceKeypoint.new(1,1)})})
end
local function mark(p,x,y,s,col)
	local root=frame(p,x,y,s,s)
	for _,v in {{0.30,0.27,-37},{0.70,0.73,-37},{0.70,0.27,37},{0.30,0.73,37}} do
		local ray=frame(root,(v[1]-.083)*s,(v[2]-.26)*s,.166*s,.52*s,col)
		ray.Rotation=v[3]
	end
	return root
end
local function action(m,p,x,y,w,h,s,fn,style,size)
	local hot=style=="hot"
	local light=style=="paper"
	local clear=style=="clear"
	local bg=if hot then accent elseif light then paper elseif style=="tile" then Theme.Raised else ink
	local fg=if light or (hot and D~=1) then ink else paper
	local alpha=if clear then 1 elseif hot or light then 0 else .13
	local b=make("TextButton",p,{Text="",AutoButtonColor=false,BorderSizePixel=0,Size=UDim2.fromOffset(w,h),
		Position=UDim2.fromOffset(x,y),BackgroundColor3=bg,BackgroundTransparency=alpha})
	corner(b,math.min(round,h/2))
	local txt=words(b,s,5,0,w-10,h,size or 15,fg,if hot or (size or 0)>21 then display else Theme.Bold,"center")
	local function over(on)
		TweenService:Create(b,TweenInfo.new(.11),{BackgroundColor3=if on then bg:Lerp(if light then accent else WHITE,.14) else bg,
			BackgroundTransparency=if on then (if clear then .65 else 0) else alpha}):Play()
	end
	b.MouseEnter:Connect(function() m.sounds.hover:play() over(true) end)
	b.MouseLeave:Connect(function() over(false) end)
	b.MouseButton1Down:Connect(function() b.BackgroundColor3=bg:Lerp(ink,.3) end)
	b.MouseButton1Up:Connect(function() over(false) end)
	b.Activated:Connect(function() m.sounds.click:play() fn() end)
	return b,txt
end
function Menu:mountBack(panel)
	local back = action(self,panel,panel.Size.X.Offset-132,18,112,40,"BACK",function()
		if self.page=="gunsmith" and self.armoryTab then
			self.armoryTab,self.confirmSave=nil,nil
			self:show_mods()
			self:rebuild()
		elseif self.page=="gunsmith" and self.customizing then
			self:customize(false)
		elseif self.page=="settings" and self.tab=="camera" then
			self.tab=self.previousTab or "game"
			self:set_preview(false)
			self:rebuild()
		elseif self.page=="cases" and self.case and (self.case.peek or self.case.state=="done") then
			self.case={state="idle", collection=self.case.collection, filter=self.case.filter, odds=self.case.odds, amount=self.case.amount}
			self:preview_skin()
			self:rebuild()
		else
			self:close_page()
		end
	end,"paper",18)
	back.Name="Back"
	back.ZIndex=10
	return back
end
local pages={{"ARMORY","gunsmith"},{"WARDROBE","shop"},{"CASES","cases"},{"RANKING","top"},{"SETTINGS","settings"}}
local function open(m,id)
	return function() m:open_page(id) end
end
local function identity(m,p,x,y,light)
	local online=m.ctx.online
	local lv,into,need=MetaRef.level(if online.meta then online.meta.xp else 0)
	local panel=slab(p,x,y,246,64,if light then paper else ink,.045)
	local col=if light then ink else paper
	local tag=slab(panel,11,11,42,42,if light then ink else accent,0,if light then 21 else round)
	words(tag,tostring(lv),0,0,42,42,22,if D==3 then ink else paper,display,"center")
	words(panel,string.upper(MetaRef.rank(lv)),66,9,102,25,15,col)
	words(panel,tostring(online.profile.skulls),159,9,49,25,15,col,mono,"right")
	skull_icon(panel,222,21,.66)
	local track=slab(panel,66,42,162,4,if light then rgb(195,205,209) else rgb(61,70,78),0,2)
	if into>0 then slab(track,0,0,162*math.clamp(into/need,0,1),4,if light then rgb(0,130,148) else accent,0,2) end
end
local function kitrow(m,p,x,y,width,light)
	local prof=m.ctx.online.profile
	local cell=(width-12)/3
	for i,id in prof.loadout do
		local b=action(m,p,x+(i-1)*(cell+6),y,cell,72,"",function()
			m:open_page("gunsmith")
			if i~=1 then m:focusSlot(i) end
		end,if light then "paper" else "dark")
		m:gear_icon(b,id,prof.mods[id],6,13,cell-12,52)
		words(b,"0"..i,9,3,33,16,12,if light then ink else accent,mono)
	end
end
function Menu:testGun()
 local ctx=self.ctx
 local gun=ctx.online.profile.loadout[1]
 if self.state~="main" then return end
 local mods=table.clone(ctx.online.profile.mods)
 ctx.hud.practice=nil
 local gear=table.clone(ctx.online.profile.loadout)
 self.training=gun
 ctx.player.rangeHud=ctx.hud
 ctx.others.training=ctx.player.world.rooms[Arena.RANGE].targets
 Arena.show(ctx.player.world,Arena.RANGE)
 ctx.weapon:set_loadout(gear,mods)
 self:spawned(V(0,ctx.player.world.rooms[Arena.RANGE].y+1,8),0)
end
function Menu:exitRange()
 local c=self.ctx
 self:drop_preview()
 Config.rangeGadget,Config.rangeTalent,self.benchTab=nil,nil,nil
 self.training=nil c.others.training=nil c.player.rangeHud=nil
 c.hud.confirm=nil c.hud.goalUntil=nil
 c.weapon:set_loadout(c.online.profile.loadout,c.online.profile.mods)
 c.reset()
 self:open_main()
 c.hud.practice=nil c.hud.lastKick=nil
end
function Menu:closeVote()
 if not self.vote then return end
 self.vote:Destroy() self.vote=nil self.choice=nil self.voteLabels=nil
 Config.locked=false
 self.ctx.hud:set_visible(true)
end
function Menu:voteMap(count,left,send)
 if self.vote then
  for i,label in self.voteLabels do label.Text=tostring(count[i]).." VOTES" end
  return
 end
 self.voteLabels={}
 Config.locked=true
 self.ctx.hud:set_visible(false)
 local gui=make("ScreenGui",self.ctx.gui,{DisplayOrder=40,IgnoreGuiInset=true,ResetOnSpawn=false})
 self.vote=gui
 local cover=make("Frame",gui,{Size=UDim2.fromScale(1,1),BorderSizePixel=0,BackgroundColor3=ink,BackgroundTransparency=.07,Active=true})
 local host=frame(cover,0,0,1020,380)
 host.AnchorPoint=Vector2.new(.5,.5) host.Position=UDim2.fromScale(.5,.5)
 local scale=make("UIScale",host,{Scale=self.k})
 skull_icon(host,26,32,1.9)
 words(host,"NEXT MAP",69,0,600,62,47,paper,display)
 local clock=words(host,"",760,0,254,62,26,accent,mono,"right")
 for i,name in Arena.names do
  local index=i
  local btn=action(self,host,4+(i-1)*204,93,196,236,"",function()
   if not self.choice then
    self.choice=index
    local mark=Instance.new("UIStroke")
    mark.Color=accent mark.Thickness=3 mark.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    mark.Parent=self.voteLabels[index].Parent
    send(index)
   end
  end,if self.choice==i then "hot" else "tile")
  local tint=if self.choice==i then ink else paper
  local pane=slab(btn,7,7,182,145,ink,0)
  mapPreview(pane,self.ctx.player.world,i,name)
  words(btn,name,13,158,172,39,24,tint,display)
  self.voteLabels[i]=words(btn,tostring(count[i]).." VOTES",14,198,168,25,15,tint,mono)
 end
 local deadline=os.clock()+left
 task.spawn(function()
  while self.vote==gui do
   scale.Scale=self.k
   clock.Text=math.ceil(math.max(0,deadline-os.clock())).." s"
   task.wait(.2)
  end
 end)
end
local function pictogram(b,i,color)
 local function line(x,y,a,d)
  local length=math.sqrt((x-a)^2+(y-d)^2)
  local s=frame(b,18+(x+a-length)/2,12+(y+d)/2-1.3,length,2.6,color)
  s.Rotation=math.deg(math.atan2(d-y,a-x))
 end
 if i==1 then
  -- Large, medium and small cartridges share a baseline.
  for _,round in {{17,12,8,7},{27,17,7,5},{36,22,6,4}} do
   local x,y,w,tip=table.unpack(round)
   local nose=frame(b,x+1,y,w-2,tip+2,color)
   corner(nose,(w-2)/2)
   frame(b,x,y+tip,w,33-y-tip,color)
   frame(b,x,34,w,2,color)
  end
  return
 end
 local paths={
  {},
  {{3,8,21,8},{4,7,3,22},{3,22,22,22},{21,7,22,22},{8,9,8,3},{8,3,16,3},{16,3,16,9}},

  {{1,7,12,2},{12,2,23,7},{23,7,12,13},{1,7,12,13},{2,7,2,18},{22,7,22,18},{2,18,12,23},{22,18,12,23},{12,13,12,23}},
  {{4,21,4,12},{12,21,12,4},{20,21,20,9}},
  {{1,6,23,6},{1,13,23,13},{1,20,23,20},{7,2,7,10},{17,9,17,17},{10,16,10,24}}
 }
 for _,v in paths[i] do line(table.unpack(v)) end
end


local function play(m,p,x,y,w,h)
	local space=math.floor(w*.5)
	action(m,p,x+w-space,y,space,h,"SHOOTING RANGE",function()
		if not m.deploying and m.ctx.online.profile.loaded then m:testGun() end
	end,"paper",math.min(16,math.floor(space/10)))
	w-=space+8
	local b=action(m,p,x,y,w,h,if not m.ctx.online.profile.loaded then "..." elseif m.deploying then "JOINING" else "PLAY",function() m:deploy() end,"hot",if m.deploying then 16 elseif D==2 then 26 else 34)
	if w>186 and not Input.touch and not m.deploying then
		local key=slab(b,w-57,(h-32)/2,32,32,ink,.04,5)
		words(key,"E",0,0,32,32,18,accent,Theme.Heavy,"center")
	end
end
function Menu:build_main(screen)
	local w,h=self.w,self.h
	local top=math.max(24,math.ceil(GuiService:GetGuiInset().Y/self.k)+8)
	self.shown_count=self.ctx.online:count()
	local details="CITY   /   BANK   /   CLUB      ·      "..self.shown_count.." ONLINE"
	local function invite() self:invite() end
	local function nav(i,x,y,width,height,style)
		local t=pages[i]
		return action(self,screen,x,y,width,height,t[1],open(self,t[2]),style,15)
	end
	if D==1 then
		shade(screen,0,0,w*.63,h,0,.98)
		shade(screen,0,h*.59,w,h*.41,-90,.94)
		local bar=slab(screen,36,top,w-72,62,ink,.05)
		mark(bar,18,14,34,accent)
		words(bar,"SKULL-DM",65,0,178,62,23,paper,display)
		for i=1,#pages do nav(i,275+(i-1)*114,top+7,111,48,"clear") end
		action(self,screen,w-232,top+9,184,44,"INVITE    +25% XP",invite,"dark")
		local y=h*.40-35
		words(screen,"FREE FOR ALL",54,y-33,290,26,17,accent,mono)
		words(screen,"DEATHMATCH",50,y,538,79,66,paper,display)
		words(screen,details,55,y+83,430,23,15,fog,mono)
		words(screen,"First to "..Rules.FINALE_KILLS.." kills wins",54,y+118,400,29,19,paper)
		identity(self,screen,w-282,top+80,false)
		words(screen,"LOADOUT",54,h-249,250,24,14,fog,mono)
		kitrow(self,screen,54,h-217,394,false)
		play(self,screen,54,h-126,394,80)
		action(self,screen,w-344,h-96,142,50,"QUESTS",open(self,"quests"))
		action(self,screen,w-194,h-96,158,50,"REWARDS",open(self,"rewards"))
	elseif D==2 then
		shade(screen,0,h*.67,w,h*.33,-90,.73)
		local barWidth=206+#pages*106
		local x=(w-barWidth)/2
		local bar=slab(screen,x,top,barWidth,62,paper,.025,31)
		mark(bar,19,16,30,ink)
		words(bar,"SKULL-DM",59,0,144,62,23,ink,display)
		for i=1,#pages do
			local b,txt=nav(i,x+191+(i-1)*106,top+9,103,44,"paper")
			txt.TextColor3=ink
		end
		identity(self,screen,40,top+88,true)
		action(self,screen,w-211,top+88,171,45,"INVITE   +25% XP",invite,"dark")
		local dock=slab(screen,(w-1196)/2,h-173,1196,142,ink,.08,31)
		words(dock,"DEATHMATCH",30,19,324,44,32,paper,display)
		words(dock,details,31,64,330,21,14,fog,mono)
		words(dock,"First to "..Rules.FINALE_KILLS.." kills",31,91,310,25,17,accent)
		words(dock,"YOUR LOADOUT",367,16,300,23,14,accent)
		kitrow(self,dock,367,48,388,true)
		action(self,dock,778,23,137,45,"QUESTS",open(self,"quests"),"clear")
		action(self,dock,778,73,137,45,"REWARDS",open(self,"rewards"),"clear")
		play(self,dock,932,24,240,94)
	else
		shade(screen,0,0,w*.58,h,0,.97)
		shade(screen,0,h*.65,w,h*.35,-90,.85)
		Previews.logo(screen,38,top-5,66)
		words(screen,"SKULL-DM",109,top,420,59,39,paper,display)
		identity(self,screen,w-290,top,false)
		local first, bottom = top+76, h-200
		local step = math.min(54, math.floor((bottom-first+5)/#pages))
		local y = math.floor((first+bottom-step*#pages+5)/2)
		for i=1,#pages do
			local b,t=nav(i,42,y+(i-1)*step,296,step-5,"dark")
			t.TextXAlignment=Enum.TextXAlignment.Left
			pictogram(b,i,paper)
 t.Position=UDim2.fromOffset(57,0)
			t.Size=UDim2.fromOffset(225,step-5)
			t.FontFace=display
			t.TextSize=23

		end
		action(self,screen,w-290,top+78,118,42,"QUESTS",open(self,"quests"))
		action(self,screen,w-165,top+78,121,42,"REWARDS",open(self,"rewards"))
		words(screen,"DEATHMATCH",43,h-183,346,45,33,paper,display)
		words(screen,details,44,h-136,368,21,14,fog,mono)
		play(self,screen,42,h-104,296,71)
		words(screen,"LOADOUT",w-465,h-163,184,39,19,paper,display)
		action(self,screen,w-257,h-168,213,45,"INVITE    +25% XP",invite)
		kitrow(self,screen,w-466,h-105,422,false)
	end
end
local oldArmory=Menu.build_gunsmith
local function gunBounds(w)
	if D==1 then return 366,w-310,293,310 end
	if D==2 then return 46,w-368,237,226 end
	return 478,w-28,250,260
end
Menu.gunBounds=gunBounds
local cats={"RIFLES","SMG","PISTOLS","SHOTGUNS","MG","HEAVY","SPECIAL","MARKSMAN"}
function Menu:build_gunsmith(screen)
	if self.state~="main" then return oldArmory(self,screen) end
	local w=self.w

	local prof=self.ctx.online.profile
	local id=self.mod_gun
	local info=Arsenal.GUNS[id]
	local spec=Mods.spec(id,self:picked_mods())
	local owned=prof.owned[id]
	local group=Arsenal.category(id)
	local left,right,mid,tall=gunBounds(w)
	local center=(left+right)/2
	local pale=D==2
	local base=if pale then paper else ink
	local fg=if pale then ink else paper
	local dim=if pale then rgb(70,87,98) else fog
	local signal=if pale then rgb(0,116,132) else accent
	shade(screen,0,0,w,self.h*.34,90,.93)
	shade(screen,0,self.h*.55,w,self.h*.45,-90,.94)
	local host=frame(screen,w*(1-ARMORY_SCALE)/2,(self.h-648*ARMORY_SCALE)/2,w,648)
	make("UIScale",host,{Scale=ARMORY_SCALE})

	self:mountBack(host)
	slab(host,28,18,5,40,accent,0,2)
	words(host,"ARMORY",45,14,140,48,29,paper,display)
	for i,tab in {"WEAPONS","GADGETS","PERKS","LOADOUTS"} do
		action(self,host,185+(i-1)*127,16,120,44,tab,function()
			self:drop_preview()
			self.customizing,self.confirmSave=false,nil
			self.armoryTab=if i==1 then nil else tab
			if self.armoryTab then
				self.ctx.weapon:preview(nil)
				self.ctx.weapon.lobby="rest"
			else
				self:show_mods()
			end
			self:rebuild()
		end,if (self.armoryTab or "WEAPONS")==tab then "hot" else "tile",15)
	end
	local slotWidth=math.min(182,(w-1000)/3)
	for slot,weapon in prof.loadout do
		local focused=not self.armoryTab and slot==self:slot_for(id,self.compareSlot)
		local b=action(self,host,706+(slot-1)*slotWidth,16,slotWidth-8,44,"",function() self:focusSlot(slot) end,if focused then "paper" else "dark")
		words(b,"0"..slot,12,0,38,44,16,if focused then ink else accent,mono)
		self:gear_icon(b,weapon,prof.mods[weapon],38,3,slotWidth-54,38)
	end
	words(host,tostring(prof.skulls),w-290,19,106,38,19,paper,mono,"right")
	skull_icon(host,w-164,38,.84)
	if self.armoryTab=="GADGETS" or self.armoryTab=="PERKS" then
		self:buildEquipment(host,self.armoryTab=="PERKS")
		return
	elseif self.armoryTab=="LOADOUTS" then
		self:equipmentPage(host,prof)
		return
	end
	local list={}
	local rail=28
	local railW=if D==1 then 310 elseif D==3 then 424 else w-56
	slab(host,rail,72,railW,563,base,.09)
	if self.customizing then
		local rack=frame(host,rail+10,90,404,527)

		local cells=frame(rack,0,8,404,440)
		self:build_attachments(cells)
	else
	local tabWidth=if pale then 155 else (railW-34)/2
	local tabY=if pale then 419 else 85
	local tabX=rail+14
	for n,title in {"CATALOG","MY WEAPONS"} do
		local ownedOnly=n==2
		action(self,host,tabX+(n-1)*(tabWidth+6),tabY,tabWidth,35,title,function()
			if self.ownedOnly==ownedOnly then return end
			self.ownedOnly=ownedOnly
			self.weaponPage=nil
			if ownedOnly and not owned then self:focusSlot(self:slot_for(id,self.compareSlot)) else self:rebuild() end
		end,if self.ownedOnly==ownedOnly then "paper" else "tile",14)
	end
	if self.ownedOnly then
		local mine={}
		for _,gun in Arsenal.ORDER do
			if prof.owned[gun] then table.insert(mine,gun) end
		end
		local perPage=if D==3 then 6 else 5
		local pages=math.max(1,math.ceil(#mine/perPage))
		local page=math.clamp(self.weaponPage or math.ceil((table.find(mine,id) or 1)/perPage),1,pages)
		local x,y=if pale then 378 else tabX,if pale then tabY else 134
		local span=if pale then 368 else railW-28
		words(host,("OWNED  %02d    /    %d OF %d"):format(#mine,page,pages),x+48,y,span-96,35,14,fg,mono,"center")
		for n,step in {-1,1} do
			action(self,host,if n==1 then x else x+span-43,y,43,35,if n==1 then "<" else ">",function()
				self.weaponPage=(page-1+step)%pages+1
				self:rebuild()
			end,"tile",20)
		end
		for i=(page-1)*perPage+1,math.min(page*perPage,#mine) do table.insert(list,mine[i]) end
	else
		for i,cat in Arsenal.CATEGORIES do
			local active=group==cat.id
			if active then list=cat.list end
			local cw=if pale then (w-385)/#cats else (railW-26)/4
			local x=if pale then 367+(i-1)*cw else tabX+((i-1)%4)*cw
			local y=if pale then tabY else 129+floor((i-1)/4)*37
			action(self,host,x,y,cw-4,33,cats[i],function()
				local pick=cat.list[1]
				for _,loaded in prof.loadout do
					if table.find(cat.list,loaded) then pick=loaded break end
				end
				self:select_gun(pick)
			end,if active then "hot" else "dark",13)
		end
	end
	for i,gun in list do
		local selected=gun==id
		local data=Arsenal.GUNS[gun]
		local equipped=table.find(prof.loadout,gun)
		local state=if equipped then "SLOT "..equipped elseif prof.owned[gun] then "OWNED" else data.price.." SKULLS"
		local x,y,cw,ch
		if D==1 then
			x,y,cw,ch=rail+14,209+(i-1)*83,railW-28,77
		elseif pale then
			cw=(w-96)/5
			x,y,ch=28+(i-1)*(cw+10),469,164
		else
			x,y,cw,ch=rail+14+(i-1)%2*202,(if self.ownedOnly then 180 else 210)+floor((i-1)/2)*138,194,130
		end
		local b=action(self,host,x,y,cw,ch,"",function() self:pickWeapon(gun) end,if selected then "hot" elseif pale then "paper" else "tile")
		if not pale and not selected then b.BackgroundColor3=Theme.Raised end
		local color=if selected and D~=1 then ink else fg
		if D==1 then
			self:gear_icon(b,gun,prof.mods[gun],7,8,104,64)
			words(b,data.title,120,11,158,30,16,color)
			words(b,state,120,43,157,24,13,if selected then paper else fog,mono)
		else
			words(b,state,15,7,cw-29,21,12,color,mono)
			self:gear_icon(b,gun,prof.mods[gun],12,29,cw-24,ch-67)
			words(b,data.title,9,ch-36,cw-18,29,16,color,Theme.Heavy,"center")
		end
	end
	end
	local titleX=left
	local titleY=if pale then 64 else 75
	words(host,string.upper(info.title),titleX,titleY,right-titleX-194,60,if pale then 41 else 46,paper,display)
	local heavy=Arsenal.is_heavy(id)
 local slot=if heavy then 3 else self.compareSlot or 1
 local other=prof.loadout[slot]
 local baseline=Mods.spec(other,prof.mods[other] or {})
 local function metrics(s)
  local melee=s.fire=="melee"
  local interval=s.delay+(s.draw or s.charge or 0)
 if s.trigger=="burst" then interval=((s.shots_per_burst-1)*s.burst_gap+s.burst_pause)/s.shots_per_burst end
 local rpm=60/math.max(.01,interval)
  local reload=if melee then 0 elseif s.shells then .75+s.mag*.5 else s.reload
  return {s.damage*(s.pellets or 1),math.round(rpm),reload,s.mag,s.ads,s.move}
 end
 local a,b=metrics(spec),metrics(baseline)
 local plate=slab(host,left,451,right-left,114,ink,.035)
 words(plate,if other==id then "WEAPON STATS" else "VS  "..string.upper(Arsenal.GUNS[other].title),17,4,410,27,15,accent,display)
 if not heavy then
  for i=1,2 do
   action(self,plate,right-left-231+(i-1)*111,5,104,26,"SLOT "..i,function() self.compareSlot=i self:rebuild() end,if slot==i then "hot" else "tile",13)
  end
 end
 local cell=(right-left-22)/6
 for i,name in {"DAMAGE","RPM","RELOAD","MAG","ADS","MOVE"} do
  local x=14+(i-1)*cell
  local v=a[i]
  local fmt=({"%.1f","%.0f","%.2fs","%.0f","%.2fs","%.2fx"})[i]
  local shown=fmt:format(v)
  if i==1 and spec.pellets then shown=spec.pellets.." × "..spec.damage end
  if spec.fire=="melee" and (i==3 or i==4 or i==5) then shown="—" end
  words(plate,name,x,34,cell-4,17,12,fog,mono)
  words(plate,shown,x,52,cell-4,29,21,paper,display)
  local diff=v-b[i]
  local good=if i==3 or i==5 then diff<0 else diff>0
  local change=if shown=="—" or math.abs(diff)<.001 then "—" else (if diff>0 then "+" else "")..fmt:format(diff)
  words(plate,change,x,81,cell-5,22,14,if change=="—" then fog elseif good then Theme.Health else Theme.Hot,mono)
 end
	local track = Mods.track(id)
	local xp = (prof.weaponXP or {})[id] or 0
	local rank = Mods.rank(id,xp)
	local nextRank = math.min(rank+1,#track)
	local need = Mods.threshold(nextRank)
	local reward = track[nextRank]
	local name = Mods.FINISH[reward] or Mods.LIST[reward].title
	local width = right-left
	local bar = slab(host,left,if pale then 292 else 381,width,61,ink,.05)
	local progress = if rank==#track then "MASTERED" else `{xp} / {need} XP   + {name}`
	words(bar,`R{rank}   {progress}`,12,1,width-164,28,14,paper,mono)
	local stride = (width-155)/#track
	for i, prize in track do
		local baseXP = Mods.threshold(i-1)
		local f = math.clamp((xp-baseXP)/(Mods.threshold(i)-baseXP),0,1)
		local x = 12+(i-1)*stride
		slab(bar,x,32,stride-3,5,Theme.Raised,0,2)
		if f>0 then slab(bar,x,32,(stride-3)*f,5,accent,0,2) end
		words(bar,if Mods.FINISH[prize] then "◆" else tostring(i),x,37,stride-3,20,12,if i<=rank then accent else fog,mono,"center")
	end
	action(self,bar,width-137,10,125,40,if self.mastery then "STATS" else "REWARDS",function()
		self.mastery = not self.mastery
		self:rebuild()
	end,"tile",14)
	if self.mastery then
		plate.Visible = false
		local panel = slab(host,left,if pale then 168 else 451,width,114,ink,.02)
		local cols = math.ceil((#track+1)/3)
		local cellW = (width-12)/cols
		local current = prof.mods[id] and prof.mods[id].finish
		for n=0,#track do
			local prize = track[n]
			local finish = n==0 or Mods.FINISH[prize]
			local labelText = if n==0 then "BASE" else Mods.FINISH[prize] or Mods.LIST[prize].title
			local earned = n<=rank or (prize and prof.mods_owned[Mods.key(id,prize)])
			action(self,panel,6+n%cols*cellW,6+math.floor(n/cols)*35,cellW-4,31,`{n}  {labelText}`,function()
				if not earned or not owned then self.sounds.deny:play() return end
				local slotName = if finish then "finish" else Mods.LIST[prize].slot
				if finish then
					self:equip_mastery(id, prize)
				else
					self.ctx.online:mod_equip(id,slotName,prize)
				end
				self.mod_pick = nil
			end,if finish and current==prize then "hot" elseif earned then "paper" else "tile",12)
		end
	end

 if id=="revolver" then
  action(self,host,right-180,137,180,35,if Config.values.volt then "VOLT   ON" else "VOLT   OFF",function()
   Config.values.volt=not Config.values.volt
   self.ctx.weapon:set_mods(id,self:picked_mods())
   if self.armory.gun then self.armory.gun.key="" end
   self.armory:focus(id,self:picked_mods())
   self:rebuild()
  end,if Config.values.volt then "hot" else "tile",15)
 end

	local equipX=left
	local equipY=if pale then 355 else 581
	local equipW=right-left
	local modAvailable=false
	for _,part in Mods.SLOTS do
		if #Mods.options(id,part.id)>0 then modAvailable=true break end
	end
	if D==1 then
		local desc=words(host,info.about,left,504,equipW-280,60,16,paper,Theme.Body)
		desc.TextWrapped=true
	end
	local available=equipW-(if owned and modAvailable then 196 else 0)
	if owned then
		local at=table.find(prof.loadout,id)
		local line=slab(host,equipX,equipY,available,50,ink,.08)
		local status=if at==slot then "EQUIPPED" elseif at then "IN SLOT "..at else "PREVIEW"
		words(line,status,16,0,122,50,15,if at==slot then accent else paper,display)
		words(line,if heavy then "Heavy weapons use slot 3" else "Click a weapon to set slot "..slot,140,0,available-152,50,15,fog,Theme.Body,"right")
	else
		local canBuy=prof.loaded and prof.skulls>=info.price
		local text=if canBuy then "BUY FOR "..info.price.." SKULLS   /   SLOT "..slot else "NEED "..info.price.." SKULLS"
		action(self,host,equipX,equipY,available,50,text,function()
			if self.wanted then return end
			self:buy_gun(id,slot)
			self:rebuild()
		end,if canBuy then "hot" else "tile",16)
	end
	if owned and modAvailable then
		action(self,host,right-184,equipY,184,50,if self.customizing then "DONE" else "ATTACHMENTS",function() self:customize(not self.customizing) end,if self.customizing then "paper" else "tile")
	end
end


function Menu:toggle_row(panel,y,text,key,_)
	local on=Config.values[key]
	local w=panel.Size.X.Offset
	words(panel,text,30,y,w-166,30,17,paper)
	action(self,panel,w-126,y-1,96,32,if on then "ON" else "OFF",function()
		self:put(key,not on)
		self:rebuild()
	end,if on then "hot" else "dark",15)
end
function Menu:choice_row(panel,y,text,key,options,names,lw)
	local x=30+lw
	words(panel,text,30,y,lw-10,32,17,paper)
	local step=(panel.Size.X.Offset-30-x+5)/#options
	for i,value in options do
		action(self,panel,x+(i-1)*step,y,step-5,34,names[i],function()
			self:put(key,value)
			self:rebuild()
		end,if Config.values[key]==value then "hot" else "dark",15)
	end
end
function Menu:build_settings(screen)
	local values=Config.values
	local side=self.tab=="camera"
	local w=if side then 520 else 1032
	local h=560
	local x=if side then (if values.cam_shoulder>0 then self.w-w-30 else 30) else (self.w-w)/2
	if not side then
		local curtain=frame(screen,0,0,self.w,self.h,ink,.40)
		curtain.Active=true
	else
		local cx,cy=self.w/2,self.h/2
		for _,k in {-1,1} do
			frame(screen,cx+8*k-3,cy-1,6,2,Config.crosshair)
			frame(screen,cx-1,cy+8*k-3,2,6,Config.crosshair)
		end
	end
	local host=slab(screen,x,(self.h-h)/2,w,h,ink,.025,9)
	self:mountBack(host)
	host.Active=true
	local function switch(tab)
		if tab=="camera" then self.previousTab=self.tab end
		self.tab=tab
		self.waiting=nil
		self:set_preview(tab=="camera")
		self:rebuild()
	end
	local function close() self:close_page() end
	local function reset() self:reset_tab() end
	if side then
		words(host,"CAMERA",27,16,260,44,32,paper,display)

		local p=slab(host,10,78,500,396,Theme.Raised,.32)
		for i,preset in PRESETS do
			local chosen=math.abs(values.cam_distance-preset[2])<.01 and math.abs(values.cam_side-preset[3])<.01 and math.abs(values.cam_height-preset[4])<.01
			action(self,p,24+(i-1)*115,21,108,38,preset[1],function()
				values.cam_distance,values.cam_side,values.cam_height=preset[2],preset[3],preset[4]
				self:rebuild()
			end,if chosen then "hot" else "dark",15)
		end
		self:choice_row(p,87,"Shoulder","cam_shoulder",{-1,1},{"Left","Right"},150)
		self:slider_row(p,144,"Distance","cam_distance",1.5,6,.1,"%.1f m",145)
		self:slider_row(p,187,"Side offset","cam_side",0,2,.05,"%.2f m",145)
		self:slider_row(p,230,"Height","cam_height",-.3,1,.05,"%.2f m",145)
		self:slider_row(p,273,"Field of view","fov",65,100,1,"%d",145)
		self:slider_row(p,316,"Shake","shake",0,1.5,.05,"%",145)
		self:choice_row(p,354,"Stretch","aspect",{0,1,2,3},{"Native","16:10","4:3","5:4"},119)
		action(self,host,24,493,164,43,"RESET CAMERA",reset,"dark",15)
		action(self,host,322,493,174,43,"DONE",close,"hot",18)
		return
	end
	words(host,"SETTINGS",29,14,222,48,32,paper,display)
	local panel=slab(host,247,16,769,528,Theme.Raised,.36)
	for i,t in TABS do
		local selected=self.tab==t[1]
		local _,txt=action(self,host,21,96+(i-1)*55,204,47,string.upper(t[2]),function()switch(t[1])end,if selected then "hot" else "clear",18)
		txt.Position=UDim2.fromOffset(17,0)
		txt.TextXAlignment=Enum.TextXAlignment.Left
		txt.Size=UDim2.fromOffset(180,47)
		txt.FontFace=display
		if selected then words(panel,string.upper(t[2]),27,2,445,40,30,paper,display) end
	end

	if not (self.tab=="keys" and Input.touch) then
		action(self,panel,499,2,134,40,"RESET TAB",reset,"dark",14)
	end
	local function block(y,height)
		return slab(panel,18,y,733,height,ink,.38,6)
	end
	local function section(s,y)
		words(panel,s,26,y,600,26,15,accent,Theme.Heavy)
	end
	if self.tab=="game" then
		section("INPUT",78)
		local a=block(110,166)
		self:slider_row(a,18,if Input.touch then "Look sensitivity" else "Mouse sensitivity","sens",.2,3,.05,"%.2fx",224)
		self:slider_row(a,67,"Aim sensitivity","aim_sens",.2,1.5,.05,"%.2fx",224)
		self:toggle_row(a,116,"Invert vertical look","invert_y",224)
		section("COMBAT",301)
		local b=block(337,165)
		self:choice_row(b,20,"Aim view","aim_view",{1,2},{"First person","Third person"},224)
		local names,numbers={},{}
		for i,entry in Config.OUTLINES do names[i],numbers[i]=entry[1],i end
		self:choice_row(b,93,"Enemy outline","outline",numbers,names,190)
	elseif self.tab=="aim" then
		local box=slab(panel,26,91,224,225,Color3.fromRGB(57,62,64),0)
		self.cross_preview=box
		self:draw_cross(box)
		words(panel,"PRESETS",26,335,200,25,14,accent)
		for i,set in {{"Dot",0,0,4,true},{"Cross",7,4,2,false},{"Fine",5,3,1,true}} do
			action(self,panel,26+(i-1)*76,369,71,38,set[1],function()
				values.cross_size,values.cross_gap,values.cross_width,values.cross_dot=set[2],set[3],set[4],set[5]
				self:rebuild()
			end,"dark",15)
		end
		local unified=values.cross_unified
  local row=action(self,panel,26,427,224,56,"",function()
   self:put("cross_unified",not unified)
   self:rebuild()
  end,"tile")
  words(row,"All weapons",14,0,142,56,17,paper,Theme.Bold)
  local track=frame(row,158,15,52,26,if unified then accent else rgb(94,90,94))
  corner(track,13)
  local knob=frame(track,if unified then 29 else 3,3,20,20,if unified then ink else paper)
  corner(knob,10)
  local p=slab(panel,268,91,477,410,ink,.35)
		self:choice_row(p,22,"Mode","cross_dynamic",{true,false},{"Dynamic","Static"},125)
		words(p,"Colour",30,81,120,31,17,paper)
		for i,item in Config.CROSSHAIRS do
			local b=action(self,p,155+(i-1)*59,78,54,38,"",function()self:put("crosshair",i) self:rebuild()end,if values.crosshair==i then "hot" else "dark")
			slab(b,16,8,22,22,item[2],0,11)
			if values.crosshair==i then slab(b,23,15,8,8,ink,0,4) end
		end
		self:slider_row(p,147,"Length","cross_size",0,20,1,"%d",124)
		self:slider_row(p,199,"Gap","cross_gap",0,14,1,"%d",124)
		self:slider_row(p,251,"Thickness","cross_width",1,5,1,"%d",124)
		self:toggle_row(p,303,"Centre dot","cross_dot",124)
		self:toggle_row(p,355,"Outline","cross_outline",124)
	elseif self.tab=="keys" then
		local rows=if Input.touch then TOUCH_HELP else Config.ACTIONS
		local n=math.ceil(#rows/2)
		for i,row in rows do
			local px=20+math.floor((i-1)/n)*370
			local py=80+(i-1)%n*(if Input.touch then 61 else 49)
			local tile=slab(panel,px,py,357,if Input.touch then 56 else 43,ink,.34)
			if Input.touch then
				words(tile,row[1],14,3,329,24,15,accent)
				words(tile,row[2],14,27,329,22,14,paper)
			else
				local id=row[1]
				words(tile,row[2],13,0,193,43,15,paper)
				local key=Config.key_name(id)
				if id=="crouch" and Config.keys.crouch2 then key=key.." / "..Config.key_name("crouch2") end
				action(self,tile,207,5,144,33,if self.waiting==id then "Press a key" else key,function()self.waiting=id self:rebuild()end,if self.waiting==id then "hot" else "paper",14)
			end
		end
		if not Input.touch then words(panel,"LMB  Fire        RMB  Aim        1–5  Gear        M  Menu",26,478,717,30,14,fog,mono) end
	elseif self.tab=="video" then
		section("LIGHTING",83)
		local p=block(117,143)
		self:toggle_row(p,24,"Shadows","shadows",230)
		self:toggle_row(p,87,"Bloom","bloom",230)
		section("HUD",289)
		self:toggle_row(block(325,82),26,"Show FPS","show_fps",230)
	elseif self.tab=="sound" then
		self:slider_row(block(88,86),28,"Master volume","vol_master",0,1,.05,"%",206)
		section("MIX",205)
		local p=block(241,257)
		for i,s in {{"Weapons","vol_weapon"},{"Hits and shield","vol_hits"},{"Movement","vol_moves"},{"Interface","vol_ui"}} do
			self:slider_row(p,22+(i-1)*60,s[1],s[2],0,1,.05,"%",206)
		end
	end
end

function Menu:build_pause(screen)
	shade(screen,0,0,self.w*.66,self.h,0,.98)
	local p=frame(screen,54,(self.h-352)/2,364,352)
	skull_icon(p,21,24,1.65)
	words(p,"MATCH MENU",58,0,308,48,36,paper,display)
	words(p,"Match in progress",1,54,352,25,16,fog)
	local list={{"RESUME",function()self:resume()end},{"SETTINGS",open(self,"settings")},{"BACK TO HUB",function()self:to_main()end}}
	for i,item in list do
		local b,txt=action(self,p,0,104+(i-1)*73,332,61,item[1],item[2],if i==1 then "hot" else "dark",23)
		txt.Position=UDim2.fromOffset(23,0)
		txt.Size=UDim2.fromOffset(256,61)
		txt.TextXAlignment=Enum.TextXAlignment.Left

	end
end

local function perkTitle(id)
	return if Gadgets.perks[id] then Gadgets.perks[id].title else "No perk"
end

local function isCurrent(entry,profile)
	if not entry or entry.gadget~=Utility.equipped() or (entry.talent or "none")~=Config.values.talent then return false end
	for slot,id in profile.loadout do
		if entry.gear[slot]~=id or not Mods.same((entry.mods or {})[id] or {},profile.mods[id] or {}) then return false end
	end
	return true
end


-- Small line badges use the same 24-unit grid at card and inspection size.
local glyphs={
	ninja={{2,8,7,5,17,5,22,8,19,17,12,21,5,17,2,8},{5,10,10,12,6,13},{19,10,14,12,18,13},{9,17,12,15,15,17}},
	runner={{2,7,9,7},{4,12,7,12},{2,17,5,17},{11,4,18,12,9,20},{17,5,23,12,15,19},{8,10,10,12,8,14}},
	quickdraw={{3,9,3,4,9,4},{15,4,21,4,21,9},{21,15,21,20,15,20},{9,20,3,20,3,15},{8,12,16,12},{12,8,12,16}},
	handling={{5,12,8,4,16,7,12,18,8,17},{10,8,13,9},{3,8,3,5,6,2},{16,13,21,13,21,8},{21,13,19,18,14,21,7,21,3,17}},
	lining={{3,6,12,2,21,6,20,15,12,22,4,15,3,6},{7,9,12,7,17,9},{7,13,12,16,17,13}},
	visor={{2,10,8,8,16,8,22,10,20,17,16,18,12,15,8,18,4,17,2,10},{12,2,12,5},{4,3,6,5},{20,3,18,5},{6,14,9,11},{15,14,18,11}},
	chain={{11,7,14,3,18,3,21,6,21,10,16,15,13,15},{13,17,10,21,6,21,3,18,3,14,8,9,11,9},{8,16,16,8}},
	perfect={{8,2,16,2},{12,2,12,5},{19,8,21,6},{12,5,18,7,21,13,19,19,12,22,6,20,3,14,5,8,12,5},{8,13,11,16,16,10}},
}
local function badge(parent,id,x,y,size,color)
	local back=slab(parent,x,y,size,size,ink,0,size/2)
	local ring=slab(back,size*.05,size*.05,size*.9,size*.9,color,0,size/2)
	local face=slab(ring,size*.04,size*.04,size*.82,size*.82,ink,0,size/2)
	local k=size*.65/24
	for _,path in glyphs[id] do
		for i=1,#path-2,2 do
			local a,b,c,d=path[i],path[i+1],path[i+2],path[i+3]
			local length=math.sqrt((c-a)^2+(d-b)^2)
			local beam=frame(face,size*.41+((a+c-length)/2-12.8)*k,size*.41+((b+d)/2-12.9)*k,(length+1.6)*k,1.8*k,color)
			beam.Rotation=math.deg(math.atan2(d-b,c-a))
		end
	end
end

local function description(panel,text,y,height,size,color)
	local line=words(panel,text,26,y,382,height,size,color,Theme.Body)
	line.TextWrapped=true
	line.TextTruncate=Enum.TextTruncate.None
	line.TextYAlignment=Enum.TextYAlignment.Top
end

function Menu:buildEquipment(host,perks)
	local order=if perks then Gadgets.perkOrder else Utility.ORDER
	local options=if perks then Gadgets.perks else Utility.LIST
	local equipped=if perks then Gadgets.perk(Config) else Utility.equipped()
	local key=if perks then "pickPerk" else "pickGadget"
	local pick=if options[self[key]] then self[key] elseif options[equipped] then equipped else order[1]
	local info=options[pick]
	local active=pick==equipped
	local width=math.min(1192,self.w-56)
	local x=(self.w-width)/2
	local left=width-448
	local grid=slab(host,x,76,left,556,ink,.035,10)
	words(grid,if perks then "PERKS" else "GADGETS",24,15,232,42,30,paper,display)
	words(grid,if perks then "01   /   PASSIVE SLOT" else "01   /   ACTIVE SLOT",left-292,18,268,34,15,accent,mono,"right")
	local pair=Utility.info().title.."    +    "..perkTitle(Config.values.talent)
	words(grid,"EQUIPPED    /    "..string.upper(pair),25,58,left-50,26,15,fog,mono)
	local cell=(left-58)/2
	for i,id in order do
		local item=options[id]
		local selected=pick==id
		local using=equipped==id
		local w=if i==#order and i%2==1 then left-48 else cell
		local gap=if perks then 10 else 22
		local height=if perks then 100 else 122
		local pad=(height-100)/2
		local tile=action(self,grid,24+(i-1)%2*(cell+10),100+math.floor((i-1)/2)*(height+gap),w,height,"",function()
			self[key]=id
			self:rebuild()
		end,if selected then "paper" else "tile")
		local color=if selected then ink else paper
		local tint=if selected then ink else item.color
		if perks then badge(tile,id,14,17,66,item.color)
		else self:gear_icon(tile,id,nil,8,16+pad,79,68) end
		words(tile,if perks then item.tag else item.cooldown.."s  /  ACTIVE",94,12+pad,w-102,19,13,tint,mono)
		words(tile,string.upper(item.title),94,32+pad,w-103,34,21,color,display)
		local stat=if perks then item.stat.."  "..item.detail else item.tag
		words(tile,if using then "EQUIPPED" else stat,94,66+pad,w-102,23,14,if using then tint elseif selected then ink else fog,Theme.Bold)
		if using then slab(tile,0,12,5,height-24,item.color,0,2) end
	end

	local panel=slab(host,x+left+14,76,434,556,ink,.015,10)
	local hero=slab(panel,14,14,406,183,Theme.Raised,0,7)
	make("UIGradient",hero,{Rotation=55,Color=ColorSequence.new(paper,info.color)})
	words(hero,if perks then info.tag else "ACTIVE",15,9,160,20,14,info.color,mono)
	words(hero,string.format("%02d / %02d",table.find(order,pick),#order),271,9,120,20,14,fog,mono,"right")
	if perks then badge(hero,pick,134,25,138,info.color)
	else self:gear_icon(hero,pick,nil,53,18,300,155) end
	words(panel,string.upper(info.title),25,209,384,43,32,paper,display)
	words(panel,if perks then info.stat.."   "..string.upper(info.detail) else info.cooldown.."s   COOLDOWN",26,256,382,32,19,info.color,Theme.Bold)
	description(panel,info.about,304,83,18,paper)
	description(panel,info.how,393,78,16,fog)
	local caption=if active then (if perks then "REMOVE PERK" else "EQUIPPED") elseif perks then "EQUIP PERK" else "EQUIP GADGET"
	action(self,panel,22,479,390,55,caption,function()
		if perks then
			Config.values.talent=if active then "none" else pick
			self.ctx.online:saveOptions()
			self:rebuild()
		elseif not active then
			self:equip_utility(pick)
		end
	end,if active then "tile" else "hot",19)
end

function Menu:equipmentPage(host,profile)
	local width=math.min(1096,self.w-48)
	local pane=slab(host,(self.w-width)/2,78,width,548,ink,.04,12)
	words(pane,"LOADOUTS",24,16,width-48,42,30,paper,display)
	local gadget=Utility.LIST[Utility.equipped()]
	words(pane,"CURRENT    /    "..gadget.title.."    +    "..perkTitle(Config.values.talent),24,58,width-48,32,16,fog,Theme.Bold)
	local w=(width-76)/3
	for i=1,3 do
		local entry=(profile.presets or {})[tostring(i)]
		local active=isCurrent(entry,profile)
		local tile=slab(pane,24+(i-1)*(w+14),105,w,419,Theme.Raised,.12)
		words(tile,"LOADOUT  0"..i,16,12,w-126,34,19,paper,display)
		words(tile,if active then "ACTIVE" elseif entry then "SAVED" else "EMPTY",w-110,12,94,34,14,if active then accent else fog,mono,"right")
		if entry then
			for slot,id in entry.gear do
				local mods=(entry.mods or {})[id] or {}
				local y=52+(slot-1)*71
				self:gear_icon(tile,id,mods,12,y+5,101,55)
				words(tile,Arsenal.GUNS[id].title,124,y+6,w-132,28,16,paper,Theme.Bold)
				local count=0
				for key in mods do if key~="finish" then count+=1 end end
				words(tile,if count==0 then "Stock" else count.." mods",124,y+33,w-132,22,14,fog,Theme.Body)
			end
			local spec=Utility.LIST[entry.gadget]
			if spec then self:gear_icon(tile,entry.gadget,nil,20,274,76,51) end
			words(tile,if spec then spec.title else "Gadget",124,274,w-132,24,16,paper,Theme.Bold)
			words(tile,perkTitle(entry.talent),124,299,w-132,24,15,accent,Theme.Body)
		else
			words(tile,"EMPTY SLOT",12,126,w-24,38,22,fog,display,"center")
			local text=words(tile,"Save your current weapons, attachments, gadget and perk here.",28,170,w-56,92,16,fog,Theme.Body,"center")
			text.TextWrapped=true
			text.TextTruncate=Enum.TextTruncate.None
		end
		local function send(mode)
			if not profile.loaded or os.clock()<(self.nextPreset or 0) then return end
			self.nextPreset=os.clock()+.3
			self.confirmSave=nil
			self.ctx.online:preset(mode,i)
		end
		local half=(w-40)/2
		if active then
			words(tile,"CURRENT BUILD",16,356,w-32,46,16,accent,display,"center")
		elseif not entry then
			action(self,tile,16,356,w-32,46,"SAVE CURRENT",function() send("save") end,"paper",16)
		elseif self.confirmSave==i then
			action(self,tile,16,356,half,46,"CANCEL",function() self.confirmSave=nil self:rebuild() end,"dark",15)
			action(self,tile,24+half,356,half,46,"CONFIRM SAVE",function() send("save") end,"hot",14)
		else
			action(self,tile,16,356,half,46,"OVERWRITE",function() self.confirmSave=i self:rebuild() end,"dark",14)
			action(self,tile,24+half,356,half,46,"LOAD",function() send("load") end,"paper",16)
		end
	end
end

function Menu:bench(screen)
	local k=math.min(1,(self.w-30)/1000,(self.h-30)/628)
	local panel=slab(screen,(self.w-1000*k)/2,(self.h-628*k)/2,1000,628,ink,.025,12)
	make("UIScale",panel,{Scale=k})
	words(panel,"WORKBENCH",24,13,242,45,27,paper,display)
	for i,tab in {"WEAPONS","GADGETS","PERKS"} do
		action(self,panel,286+(i-1)*176,14,168,41,tab,function()
			self.benchTab=tab
			self:rebuild()
		end,if (self.benchTab or "WEAPONS")==tab then "paper" else "tile",16)
	end
	local function close() self.ctx.hud:set_visible(true) self:resume() end
	action(self,panel,861,14,117,41,"BACK",close,"tile")
	if self.benchTab=="GADGETS" or self.benchTab=="PERKS" then
		local perks=self.benchTab=="PERKS"
		local order=if perks then Gadgets.perkOrder else Utility.ORDER
		for i,id in order do
			local spec=if perks then Gadgets.perks[id] else Utility.LIST[id]
			local active=id==(if perks then Gadgets.perk(Config) else Utility.equipped())
			local card=action(self,panel,20+(i-1)%2*485,74+math.floor((i-1)/2)*124,475,115,"",function()
				local u=self.ctx.player.utility
				if perks then
					Config.rangeTalent=if active then "none" else id
					u.chainUntil,u.buffUntil,u.perfectReady=nil,nil,nil
				elseif not active then
					u:reset()
					Config.rangeGadget=id
				end
				close()
			end,if active then "paper" else "tile")
			if perks then badge(card,id,16,25,64,spec.color)
			else self:gear_icon(card,id,nil,8,19,77,76) end
			words(card,spec.title,96,10,226,26,18,if active then ink else paper,display)
			words(card,if active then (if perks then "REMOVE" else "EQUIPPED") elseif perks then spec.tag else spec.cooldown.."s",317,11,143,24,14,if active then ink else accent,mono,"right")
			local text=words(card,spec.about,96,39,362,65,15,if active then ink else fog,Theme.Body)
			text.TextWrapped=true
			text.TextTruncate=Enum.TextTruncate.None
		end
		words(panel,"Changes apply only in the shooting range.",24,592,952,26,14,fog,Theme.Body,"center")
		return
	end
	local grid=make("ScrollingFrame",panel,{BackgroundTransparency=1,BorderSizePixel=0,Position=UDim2.fromOffset(18,70),Size=UDim2.fromOffset(968,537),CanvasSize=UDim2.fromOffset(0,math.ceil(#Arsenal.ORDER/5)*133),ScrollBarThickness=4})
	for i,id in Arsenal.ORDER do
		local b=action(self,grid,((i-1)%5)*191,math.floor((i-1)/5)*133,183,125,"",function()
			local w=self.ctx.weapon
			local gear=table.clone(self.ctx.online.profile.loadout)
			local slot=if Arsenal.is_heavy(id) then 3 elseif gear[2]==id then 2 else 1
			gear[slot]=id
			w:set_loadout(gear,self.ctx.online.profile.mods)
			w:reset()
			w:equip(slot)
			self.ctx.hud.practice=nil self.ctx.hud.lastKick=nil
			self.training=id
			close()
		end,if self.ctx.weapon.item.kind==id then "hot" else "tile")
		self:gear_icon(b,id,self.ctx.online.profile.mods[id],8,5,167,84)
		words(b,Arsenal.GUNS[id].title,4,90,175,27,15,paper,Theme.Bold,"center")
	end
end


return Menu
