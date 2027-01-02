-- EXTRACTION: перенос игры из Godot. Здесь всё связывается и крутится главный цикл
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local Mathx = require(script.Parent.Mathx)
local Theme = require(script.Parent.Theme)
local Config = require(script.Parent.Config)
local Rules = require(script.Parent.Rules)
local Input = require(script.Parent.Input)
local Touch = require(script.Parent.Touch)
local Audio = require(script.Parent.Audio)
local Map = require(script.Parent.Map)
local Fx = require(script.Parent.Fx)
local Flash = require(script.Parent.Flash)
local Ghosts = require(script.Parent.Ghosts)
local Player = require(script.Parent.Player)
local Weapon = require(script.Parent.Weapon)
local Others = require(script.Parent.Others)
local Online = require(script.Parent.Online)
local Projectiles = require(script.Parent.Projectiles)
local Skulls = require(script.Parent.Skulls)
local Stickman = require(script.Parent.Stickman)
local Hud = require(script.Parent.Hud)
local Menu = require(script.Parent.Menu)
local Crates = require(script.Parent.Crates)
local Finale = require(script.Parent.Finale)

local STEP = 1 / 60 -- физика ровно 60 раз в секунду, как в Godot
local MOUSE_SENS = .0028 -- radians per mouse delta unit at 1x
local TOUCH_LOOK = .0045 -- radians per virtual touch pixel at 1x

local me = Players.LocalPlayer
local gui = me:WaitForChild("PlayerGui")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local loading = Instance.new("ScreenGui")
loading.IgnoreGuiInset = true
loading.ResetOnSpawn = false
local cover = Instance.new("TextLabel")
cover.Size = UDim2.fromScale(1, 1)
cover.BackgroundColor3 = Theme.Navy
cover.TextColor3 = Color3.new(1, 1, 1)
cover.FontFace = Theme.Display
cover.TextSize = 56
cover.Text = Theme.GameTitle
cover.Parent = loading
local word = Instance.new("TextLabel")
word.Size = UDim2.new(1, 0, 0, 30)
word.Position = UDim2.new(0, 0, 0.5, 40)
word.BackgroundTransparency = 1
word.TextColor3 = Theme.Highlight
word.FontFace = Theme.Bold
word.TextSize = 18
word.Text = "LOADING..."
word.Parent = cover
loading.Parent = gui

-- Give HUD sheets first priority, then the four shared material tiles.
local art = require(script.Parent.PerkArt)
art.preparePickups()
task.wait() -- Stage the two editable image uploads on separate frames.
art.content()
local gardenFinishes = require(script.Parent.GardenFinishes)
gardenFinishes.prepare()
local badge=require(script.Parent.Previews).logo(cover,0,0,84)
badge.Position=UDim2.new(.5,-42,.5,-130)
game:GetService("TweenService"):Create(badge,TweenInfo.new(.7,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Rotation=8}):Play()
task.wait()

pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, false)
-- чат Roblox тоже прячем: в нём подсказки, которые мешают игре
pcall(function()
	local chat = game:GetService("TextChatService")
	chat.ChatWindowConfiguration.Enabled = false
	chat.ChatInputBarConfiguration.Enabled = false
end)
-- если в месте стоит старый чат, это обычное окно в PlayerGui: гасим и его
task.spawn(function()
	local old = gui:WaitForChild("Chat", 10)
	if old then
		old.Enabled = false
	end
end)
task.spawn(function()
	for _ = 1, 20 do
		if pcall(StarterGui.SetCore, StarterGui, "ResetButtonCallback", false) then
			break
		end
		task.wait(0.5)
	end
end)

-- Город: всё, что лежит в Workspace.Map. Можно двигать и добавлять блоки прямо в Studio:
-- блоки с включённым CanCollide станут стенами и полом
local map_model = workspace:WaitForChild("Map")
local world, map = Map(map_model)
world.city = map_model
-- Only the rendered copies change. Map has already built the shared hitboxes.
local separateSurfaces = require(script.Parent.MapSurfaces)
separateSurfaces(map_model)
for _, room in world.rooms do
	separateSurfaces(room.model)
end
local Arena = require(script.Parent.Arena)
gardenFinishes.apply(world.rooms[Arena.BLOOM_V2].model)
map.spawn = world.rooms[Arena.BLOOM].lobby
local pads, spawn = map.pads, map.spawn
local pad_queued: number? = nil

local function folder(name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = workspace
	return f
end

local fx_folder = folder("Fx")
local me_folder = folder("Me")
local others_folder = folder("Fighters")
local skull_folder = folder("Skulls")

-- В тесте в Studio Ctrl это и скольжение, и горячие клавиши самой Studio: Ctrl+A выделяет всё,
-- Ctrl+D дублирует, и появлялись копии своего персонажа и всей карты. Копировать не даём, лишнее убираем
local ours = { map_model, fx_folder, me_folder, others_folder, skull_folder }
for _, item in ours do
	item.Archivable = false
end
if workspace.ChildAdded then
	workspace.ChildAdded:Connect(function(child)
		for _, item in ours do
			if child ~= item and child.Name == item.Name then
				task.defer(function()
					child:Destroy()
				end)
				return
			end
		end
	end)
end

Fx.init(fx_folder, world)
Input.start()
Audio.start()

local player = Player.new(world, spawn)
player.pitch = -0.3
local skulls = Skulls.new(world, skull_folder)
local weapon -- нужен бойцам только после создания
weapon = Weapon.new(player, nil, Stickman.SKIN)
player.weapon = weapon
local others = Others.new(world, others_folder, player)
local Casings=require(script.Parent.Casings)
weapon.emitCase,others.emitCase=Casings.emit,Casings.emit
weapon.bots = others
-- ракеты, гранаты, стрелы и болты
local projectiles = Projectiles.new(world, fx_folder, others)
weapon.projectiles = projectiles
-- у снаряда конверсии свои числа: у своего из мастерской, у чужого по его набору
projectiles.spec_of = function(owner, kind)
	if owner then return others:spec_of(owner, kind) end
	return weapon.specs[kind]
end
projectiles.on_impact = function(projectile, point, actor, zone, crate)
	weapon:projectile_hit(projectile, point, actor, zone, crate)
end
projectiles.on_blast = function(at, radius, own)
	weapon:blast_felt(at, radius, own)
end
local crates = Crates.new(map.crates)
local Projection=require(script.Parent.Projection)
Projection.init(gui)
local hud = Hud.new(gui, weapon)
local flash = Flash.new(world, fx_folder)
local ghosts = Ghosts.new(fx_folder)
player.utility.flash, hud.flash = flash, flash

-- Подсветка своей модели не нужна, но тени от неё нужны
player.model.root:render(player:model_world(), me_folder)

-- катсцена после тридцати киллов
local finale = Finale.new({ map = map_model, world = world, others = others, skulls = skull_folder, hud = hud })
hud.finale = finale

local online = Online.new({ player = player, weapon = weapon, others = others, skulls = skulls, hud = hud, crates = crates,
	flash = flash, finale = finale, projectiles = projectiles })
hud.ctx = { online = online, others = others }

local camera = workspace.CurrentCamera
camera.CameraType = Enum.CameraType.Scriptable

-- слепнет тот, кто в бою: по тому, что видит камера
flash.viewer = function()
	if player.dead or weapon.lobby ~= "" then
		return nil
	end
	local cf = camera.CFrame
	return cf.Position / Mathx.S, cf.LookVector
end

local touch = Touch.new(hud, weapon)
hud.touch = touch

-- Mouse delta already covers one rendered frame. Never mix it with event
-- deltas, time scaling or UI scaling. Touch keeps its screen-space units.
local function look(captured: boolean)
	local finger = touch:take_look()
	if not captured then return end
	local delta = if touch.on then finger else UIS:GetMouseDelta()
	if delta == Vector2.zero then return end
	local base = if touch.on then TOUCH_LOOK / hud.canvas.k else MOUSE_SENS
	local sens = base * Config.values.sens * weapon:look_scale()
	local up = if Config.values.invert_y then -1 else 1
	player.yaw -= delta.X * sens
	local pitch = math.clamp(player.pitch - delta.Y * sens * up, -1.2, 0.9)
	weapon.recoilState:compensate(player.pitch-pitch,-delta.X*sens)
	player.pitch = pitch
end

local menu = Menu.new({
	folder = me_folder, gui = gui, player = player, weapon = weapon, others = others, hud = hud, online = online,
	reset = function()
		player.spawn = map.spawn
		player:reset()
		weapon:reset()
		others:clear_bullets()
		projectiles:clear()
		hud.lines = {}
		Fx.clear()
	end,
})
online.menu = menu
touch.onRange=function(action)
	if menu.training and menu.state=="game" then
		if action=="bench" then menu:openBench() else menu:exitRange() end
	end
end
touch.on_menu = function()
	if menu.state == "game" then
		menu:pause()
	end
end

local was = {}
local function tapped(action: string): boolean
	local down = Input.raw(action)
	local hit = down and not was[action]
	was[action] = down
	return hit
end

local accum = 0
local prev_pos, prev_model, prev_pivot = player.body.pos, player.model_cf, player.pivot_y

-- Only the angular displacement from simulation ticks needs interpolation.
-- Mouse and touch are already sampled for the current render frame.
local recoilPitch,recoilYaw = 0,0
local function fixed()
	prev_pos, prev_model, prev_pivot = player.body.pos, player.model_cf, player.pivot_y
	local wheel = Input.take_wheel()
	if wheel ~= 0 and Input.captured() then
		weapon:scroll(if wheel < 0 then 1 else -1)
	end
	if tapped("sens_down") then
		Config.values.sens = math.max(Config.values.sens - 0.1, 0.1)
		Config.settingsChanged=true
		hud:say(("Sensitivity %.1f"):format(Config.values.sens))
	end
	if tapped("sens_up") then
		Config.values.sens = math.min(Config.values.sens + 0.1, 5)
		Config.settingsChanged=true
		hud:say(("Sensitivity %.1f"):format(Config.values.sens))
	end
	if Rules.BOTS and tapped("bots") then
		Config.values.bots_fire = not Config.values.bots_fire
		online:bots_fire()
	end

	player.model:savePose()
	player:step(STEP)
	local pitch,yaw = player.pitch,player.yaw
	weapon:step(STEP)
	recoilPitch,recoilYaw = player.pitch-pitch,player.yaw-yaw
	skulls:step(STEP)

	-- в Godot трамплин срабатывает на кадр позже касания, здесь так же
	if pad_queued then
		player:launch(pad_queued)
		pad_queued = nil
	end
	local at = player.body.pos
	for _, pad in pads do
		local inside = math.abs(at.X - pad.pos.X) < pad.half.X + 0.35 and math.abs(at.Z - pad.pos.Z) < pad.half.Z + 0.35
			and at.Y - 0.95 < pad.pos.Y + pad.half.Y and at.Y + 0.95 > pad.pos.Y - pad.half.Y
		if inside and not pad.inside then
			pad_queued = pad.power
		end
		pad.inside = inside
	end
	Input.after_step()
end

-- Кусты вокруг камеры и своего персонажа просвечивают, чтобы из них было видно
local bushes = {}
for _, zone in map.bushes do
	local leaves = {}
	for _, leaf in zone:GetDescendants() do
		if leaf:IsA("BasePart") then
			table.insert(leaves, leaf)
		end
	end
	table.insert(bushes, { at = zone.Position / Mathx.S, reach = zone.Size.X / Mathx.S / 2, leaves = leaves, faded = false })
end

local function fade_bushes(eye: Vector3, me: Vector3)
	if not map_model.Parent then return end
	for _, bush in bushes do
		local near = false
		for i = 1, 2 do
			local off = (if i == 1 then eye else me) - bush.at
			if math.abs(off.Y) < 1.8 and off.X * off.X + off.Z * off.Z < (bush.reach + 0.5) ^ 2 then
				near = true
				break
			end
		end
		if near ~= bush.faded then
			bush.faded = near
			for _, leaf in bush.leaves do
				leaf.LocalTransparencyModifier = if near then 0.75 else 0
			end
		end
	end
end

local actorChecks, skullChecks = 0, 0

-- The 3D world fills the viewport, while the HUD stays at native resolution.
local ratios = {16/10, 4/3, 5/4}
local function framing(size, aspect)
	local target = ratios[aspect]
	if not target or size.X <= 0 or size.Y <= 0 then return 1 end
	return math.clamp(target * size.Y / size.X, .5, 1)
end

local function framedFov(fov, scale)
	if scale == 1 then return fov end
	return math.deg(2 * math.atan(math.tan(math.rad(fov) * .5) * scale))
end

-- Keep the physical camera and aim basis rigid. A narrower vertical FOV
-- magnifies both axes. Cancel only the vertical magnification at render time.
local function stretchedView(base, scale)
	if scale == 1 then return base end
	return base * CFrame.new(0,0,0, 1,0,0, 0,scale,0, 0,0,1)
end

local function presentCamera(base, fov, scale)
	local watch=not finale.active and player.dead and player.killCam
	if watch and watch.untilAt>os.clock() then
		local a=others.actors[watch.id]
		if a and a.present and not a.dead then
			local center=a.pos+Vector3.new(0,.52,0)
			local goal=center-CFrame.Angles(0,a.model_yaw or 0,0).LookVector*3.4+Vector3.new(0,.8,0)
			local hit=world:raycast(center,goal)
			if hit then goal=hit.position+(center-goal).Unit*.18 end
			if (goal-center).Magnitude>.2 then
				base=Mathx.studs(CFrame.lookAt(goal,center))
				fov=74
			end
		end
	end
	camera.Focus = base
	camera.FieldOfView = math.clamp(framedFov(fov, scale), 1, 120)
	camera.CFrame = stretchedView(base, scale)
	if scale ~= 1 then
		-- Reject a misaligned projection on the same frame, including after a resize.
		local p = camera:WorldToViewportPoint(base.Position + base.LookVector * 12)
		local size = camera.ViewportSize
		if not (p.Z > 0 and math.abs(p.X-size.X*.5) <= 2 and math.abs(p.Y-size.Y*.5) <= 2) then
			camera.CFrame = base
			scale=1
			camera.FieldOfView = math.clamp(fov, 1, 120)
		end
	end
	Projection.begin(base,camera.FieldOfView,scale,camera.ViewportSize)
	others:drawModels(base,camera.FieldOfView,scale,camera.ViewportSize)
	return base.Position / Mathx.S, base, scale
end

local function frame(delta: number)
	delta = math.min(delta, 0.1)
	menu:resize(camera.ViewportSize)
	weapon.frameScale = framing(camera.ViewportSize, Config.values.aspect)
	local captured = Input.captured()
	local cinema = finale.active and not finale.preview
	local behavior = if (captured or cinema) and not touch.on then Enum.MouseBehavior.LockCenter
		else Enum.MouseBehavior.Default
	if UIS.MouseBehavior ~= behavior then UIS.MouseBehavior = behavior end
	local showCursor = not (captured or cinema)
	if UIS.MouseIconEnabled ~= showCursor then UIS.MouseIconEnabled = showCursor end
	if camera.CameraType ~= Enum.CameraType.Scriptable then camera.CameraType = Enum.CameraType.Scriptable end
	look(captured)
	touch:update()

	-- матч общий: меню на M ничего не останавливает
	local gardenRoom=world.rooms[Arena.BLOOM_V2]
	if gardenRoom and gardenRoom.mill and gardenRoom.model.Parent and not finale.active then
		gardenRoom.mill(delta,camera.CFrame.Position)
	end
	if player.rangeHud and captured then Arena.practice(world.rooms[Arena.RANGE],delta,player,camera) end
	accum += delta
	local steps = 0
	while accum >= STEP and steps < 6 do
		fixed()
		accum -= STEP
		steps += 1
	end
	-- Keep the fractional remainder even on a frame that took six ticks.
	online:step(delta)
	others:update(delta)
	projectiles:step(delta)
	flash:update(delta)

	-- между шагами физики картинка плавно доезжает
	local alpha = math.clamp(accum / STEP, 0, 1)
	local jumped = (player.body.pos - prev_pos).Magnitude > 3
	local pos = if jumped then player.body.pos else prev_pos:Lerp(player.body.pos, alpha)
	if jumped then alpha = 1 end
	local turn = prev_model:Lerp(player.model_cf, alpha)
	local pitch = player.pitch-recoilPitch*(1-alpha)
	local yaw = player.yaw-recoilYaw*(1-alpha)
	local pivot = CFrame.new(pos) * CFrame.new(0, Mathx.lerp(prev_pivot, player.pivot_y, alpha), 0) * Mathx.euler(pitch,yaw,0)
	local gameView, gameFov = weapon:render_camera(pivot,alpha)
	if finale.demo and finale.t+delta>=finale.demo.duration then finale:stop() end
	if menu.victoryPreview and (not finale.active or finale.t+delta>=finale.resultsAt) then
  menu:endVictoryPreview()
 end
 local view, fov = menu:camera(delta, gameView, gameFov)
	if finale.active then
		view, fov = finale:step(delta)
	end
	if captured and not player.dead and not finale.active and menu.state == "game" then
		weapon:rememberView(gameView, pivot)
	else
		weapon.presentedView = nil
	end
	player.model.root.visible = not menu:hides_player() and not finale.active
	weapon:view_model(view, CFrame.new(pos) * turn, alpha)
	local body = CFrame.new(pos) * turn
	local poseAlpha = alpha + (1-alpha) * math.clamp((weapon.fp or 0) * 2, 0, 1)
	local blended = player.model.root.visible and weapon.lobby == "" and not player.dead and player.model:blendPose(poseAlpha)
	player.model.root:render(body, me_folder)
	if blended then player.model:restorePose() end
	ghosts:update(delta, if player.dead then nil else player.utility:trail(), player.model, pos, view.Position)
	player.utility:draw(CFrame.new(pos) * turn, me_folder)
	local stretch = not finale.active and (menu.state == "game" or menu.previewing or menu.state == "pause")
	local eye, rigidView, viewScale = presentCamera(Mathx.studs(view), fov, if stretch then weapon.frameScale else 1)
	Audio.listener = view

	-- обводка только тех, кого видно из камеры
	-- Spread visibility rays across frames at high refresh rates.
	actorChecks += math.min(4, delta * 240)
	skullChecks += math.min(3, delta * 180)
	local n, m = math.floor(actorChecks), math.floor(skullChecks)
	actorChecks -= n
	skullChecks -= m
	others:watch(eye, n)
	skulls:watch(eye, m)

	weapon:render_lamp()
	skulls:render(delta, eye, rigidView, camera.FieldOfView, viewScale, camera.ViewportSize)
	Projection.draw()
	crates:step(delta)
	fade_bushes(view.Position, pos)
	Casings.step(delta)
	Fx.update(delta)
	hud.covered = menu.state == "pause"
	hud:draw(delta, camera)
end

menu:open_main()
RunService:BindToRenderStep("SkullDM", Enum.RenderPriority.Camera.Value + 1, frame)
loading:Destroy()
