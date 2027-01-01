-- Прицел, инвентарь, щит и здоровье, патроны, карточки усилений (hud.gd)
local GuiService = game:GetService("GuiService")
local TextService=game:GetService("TextService")

local Mathx = require(script.Parent.Mathx)
local Theme = require(script.Parent.Theme)
local Config = require(script.Parent.Config)
local Gadgets = require(script.Parent.GadgetRules)
local Input = require(script.Parent.Input)
local Utility = require(script.Parent.Utility)
local Perks = require(script.Parent.Perks)
local Canvas = require(script.Parent.Canvas)
local Weapon = require(script.Parent.Weapon)
local Meta = require(script.Parent.Meta)
local Rules = require(script.Parent.Rules)
local Skins = require(script.Parent.Skins)
local Previews = require(script.Parent.Previews)
local Arsenal = require(script.Parent.Arsenal)

local C = Color3.new
local S = Mathx.S
local PI, TAU = math.pi, math.pi * 2
local floor, ceil, max, min, sin, tan, rad = math.floor, math.ceil, math.max, math.min, math.sin, math.tan, math.rad

local VITAL_W, VITAL_H = 236, 88
local LOW_HP = 35
local SLOT = ({70,76,72})[Theme.Edition]
local GAP = ({4,10,6})[Theme.Edition]
local CARD_W, CARD_H = 202, 108
local PERK_KEYS = { "perk1", "perk2", "perk3" }
local CARD_TIME = 7 -- потом карточки сворачиваются, чтобы не мешать драться
local FEED_ROWS = 5
local KILL_SHOWN = 6 -- секунд висит строчка киллфида
local CONFIRM_SHOWN = 1.6 -- секунд горит череп после килла
local STREAK = 4.0 -- за сколько секунд следующий килл считается серией
local WHITE = C(1, 1, 1)
local BLACK = C(0, 0, 0)

local Hud = {}
Hud.__index = Hud

function Hud.new(parent: Instance, weapon)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = parent
	-- слои снизу вверх: всё остальное, прицел
	local canvas = Canvas.new(gui)
	canvas.root.ZIndex = 2
	local cross = Canvas.new(gui, true)
	cross.root.ZIndex = 3
	return setmetatable({
		kills = {}, numbers = {}, confirm = nil,
		canvas = canvas, cross = cross, weapon = weapon, shown = "", shown_at = 0,
		started = os.clock(), note = "", note_left = 0, hidden = false, ring = 0, fps = 60, lines = {},
		gains = {}, toasts = {}, banner = nil, board = false, touch = nil, zones = {},
	}, Hud)
end

function Hud:set_visible(on: boolean)
	self.hidden = not on
	self.canvas.root.Visible = on
	self.cross.root.Visible = on
	if not on and self.lens then self.lens.root.Visible = false end
end

-- Короткая подсказка (например, чувствительность)
function Hud:start_round()
	table.clear(self.numbers)
	if not self.goalUntil then self.goalUntil = os.clock() + 3 end
	self.lastSlot, self.creditUntil = nil, nil
end

function Hud:credit(amount)
	local now = os.clock()
	self.creditValue = amount + (if now < (self.creditUntil or 0) then self.creditValue else 0)
	self.creditUntil = now + 1.65
end

function Hud:say(text: string)
	self.note = text
	self.note_left = 2
end

-- Строчка в ленте слева: кто кого убил, кто зашёл. mine: касается тебя
function Hud:feed(text: string, mine: boolean?)
	table.insert(self.lines, { text = text, mine = mine == true, left = 5 })
	while #self.lines > 5 do
		table.remove(self.lines, 1)
	end
end

local function centered(g, text: string, y: number, size: number, color: Color3, alpha: number?)
	g:text(0, y, text, size, color, alpha, "center", g.w, 2)
end

local function vignette(g, color: Color3, alpha: number, depth: number)
	g:edge("top", depth, color, alpha)
	g:edge("bottom", depth, color, alpha)
	g:edge("left", depth, color, alpha)
	g:edge("right", depth, color, alpha)
end

-- Значок черепа из квадратиков
local function skullIcon(g,x,y,k,opacity)
 for _,p in Theme.Skull do g:rect(x+p[1]*k,y+p[2]*k,p[3]*k,p[4]*k,p[5],opacity or 1) end
end
local function gear(g, pool, kind, mods, x, y, w, h, fade)
	local item = g:rect(x, y, w, h, WHITE, 0, pool)
	local silhouette = fade ~= nil
	local skin = if silhouette then 1 else require(script.Parent.Skins).selected(kind)
	if item.kind ~= kind or item.mods ~= mods or item.skin ~= skin then
		if item.view then
			item.view:Destroy()
		end
		local view = Previews.icon(kind, mods, w / h, silhouette)
		view.Size = UDim2.fromScale(1, 1)
		view.Parent = item.object
		item.view, item.kind, item.mods, item.skin = view, kind, mods, skin
	end
	if silhouette then
		item.view.ImageTransparency = 1 - fade
	end
end

local function project(g, camera: Camera, point: Vector3): (number, number, boolean)
	local at = camera:WorldToViewportPoint(point * S)
	return at.X / g.k, at.Y / g.k, at.Z > 0
end

-- Merge rapid hits on the same target. Keep shield overflow separate.
function Hud:damageNumber(id, pos, shield, health, head)
	local now = os.clock()
	local function add(amount, zone)
		if amount <= 0 then return end
		for _, n in self.numbers do
			if n.id == id and n.zone == zone and now-n.last < .14 and now-n.start < .36 then
				n.amount += amount
				n.last, n.pos = now, pos
				return
			end
		end
		if #self.numbers >= 24 then table.remove(self.numbers, 1) end
		table.insert(self.numbers, {id=id, pos=pos, amount=amount, zone=zone, start=now, last=now})
	end
	add(shield, "shield")
	add(health, if head then "head" else "body")
end

local damageColors = {shield=C(.23,.66,1), head=C(1,.19,.16), body=C(1,.98,.89)}
function Hud:drawDamage(g, camera)
	local now = os.clock()
	for i = #self.numbers, 1, -1 do
		local n = self.numbers[i]
		local age, fade = now-n.start, now-n.last
		if fade > .64 then
			table.remove(self.numbers,i)
			continue
		end
		local x,y,front = project(g,camera,n.pos + Vector3.new(0,1.05,0))
		if front then
			x += if n.zone == "shield" then -30 else 30
			y -= 14 + 72*age + (if n.zone == "head" then 17 else 0)
			local size = (if n.zone == "head" then 24 else 20) + 7*math.exp(-18*fade)
			g:text(x-42,y,tostring(math.round(n.amount)),size,damageColors[n.zone],
				math.clamp((.64-fade)*4,0,1),"center",84,2,Theme.Bold)
		end
	end
end

-- Палки прицела по настройкам игрока: длина, отступ, толщина, точка, окантовка
local function reticle(c, gap: number, color: Color3)
	local values = Config.values
	local length, width = values.cross_size, values.cross_width
	local half = width / 2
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
			c:rect(r[1] - 1, r[2] - 1, r[3] + 2, r[4] + 2, BLACK, 0.8)
		end
	end
	for _, r in bars do
		c:rect(r[1], r[2], r[3], r[4], color)
	end
end

-- Знак над прицелом означает укрытие, ромб на поверхности — точку удара.
-- Оставляем центр чистым, чтобы не путать предупреждение с подтверждением попадания.
local function obstruction(c, camera, point, staminaY)
	local red = Theme.Critical
	local p = camera:WorldToViewportPoint(point * S)
	local x = (p.X - camera.ViewportSize.X / 2) / c.k
	local y = (p.Y - camera.ViewportSize.Y / 2) / c.k
	local mark = -max(38, staminaY - 5)
	c:circle(0, mark, 11, Theme.Navy, 0.9)
	c:circle(0, mark, 9, red)
	c:circle(0, mark, 6, Theme.Navy)
	c:line(-5, mark + 5, 5, mark - 5, red, 1, 3)
	if p.Z <= 0 or math.abs(x) > c.w / 2 - 12 or math.abs(y) > c.h / 2 - 12 then return end
	if x * x + y * y < 24^2 or x * x + (y - mark)^2 < 22^2 then return end
	if math.abs(x) < 103 and math.abs(y - staminaY) < 24 then return end
	-- Сначала замыкаем весь контур, затем рисуем цвет поверх него.
	for pass = 1, 2 do
		local ink = if pass == 1 then Theme.Navy else red
		local width = if pass == 1 then 5 else 2.5
		local extra = width * 0.35
		for side = -1, 1, 2 do
			for edge = -1, 1, 2 do
				c:line(x + side * (8 + extra), y - edge * extra,
					x - side * extra, y + edge * (8 + extra), ink, 1, width)
			end
		end
	end
end

-- Прицел стоит намертво в центре экрана: не прыгает от стрельбы. От бедра расходится ровно
-- настолько, насколько могут разлететься пули
-- Opaque tangent strips meet outside the lens. No image download or per-frame UI allocation.
local function lensMask(g,amount,size)
	local x,y=g.w/2,g.h/2
	local r=math.min(x,y)*size
	local outer=math.sqrt(x*x+y*y)+10
	local inner=r+(outer-r)*(1-amount)^2
	local extent=math.min(outer,inner*1.52)
	local w=extent*math.tan(math.pi/64)*2+2
	local shade=C(.018,.021,.029)
	for i=0,63 do
		local t=i*PI/32
		local dx,dy=math.cos(t),math.sin(t)
		g:line(x+dx*inner,y+dy*inner,x+dx*extent,y+dy*extent,shade,1,w,math.abs(dy)>math.abs(dx))
	end
	local edge=extent*.69
	if x>edge then
		g:rect(-6,-6,x-edge+6,2*y+12,shade)
		g:rect(x+edge,-6,x-edge+6,2*y+12,shade)
	end
	if y>edge then
		g:rect(-6,-6,2*x+12,y-edge+6,shade)
		g:rect(-6,y+edge,2*x+12,y-edge+6,shade)
	end
end

-- The lens is a separate layer so its geometry stays put while the HUD changes.
local function drawLens(hud,size,amount,wide)
	local lens = hud.lens
	if amount <= 0 then
		if lens and lens.root.Visible then lens.root.Visible = false end
		return
	end
	if not lens then
		lens = Canvas.new(hud.canvas.root.Parent)
		lens.root.ZIndex = 1
		hud.lens = lens
	end
	if not lens.root.Visible then lens.root.Visible = true end
	if lens.viewport == size and lens.amount == amount and lens.wide == wide then return end
	lens.viewport, lens.amount, lens.wide = size, amount, wide
	lens:begin(size)
	lensMask(lens,amount,wide)
	lens:finish()
end

local function precision(c,blend)
	local r=math.min(c.w,c.h)*.426
	local hair=C(.025,.027,.035)
	for _,s in {-1,1} do
		c:line(4*s,0,r*s,0,hair,blend,1.3)
		c:line(0,4*s,0,r*s,hair,blend,1.3)
		c:line(r*.6*s,0,r*s,0,hair,blend,4)
		for j=1,5 do
			local d=r*j*.096
			local h=if j%2==0 then 5 else 3
			c:line(s*d,-h,s*d,h,hair,blend,1.45)
			c:line(-h,d*s,h,d*s,hair,blend,1.45)
		end
	end
	c:line(0,r*.6,0,r,hair,blend,4)
	c:circle(0,0,2.7,hair,blend)
	c:circle(0,0,1.75,C(1,.30,.15),blend)
end

-- У кратной оптики меньше увеличение и шире окно, чем у AWP
local LENS_SIZE = { [2] = .926, [3] = .893, [5] = .852 }
local HAIR, AMBER = C(.025,.027,.035), C(1,.30,.15)

-- 2x: толстые стойки и красный шеврон
local function prismTwo(c,blend)
	local r=math.min(c.w,c.h)*.5*LENS_SIZE[2]
	for _,s in {-1,1} do
		c:line(r*.34*s,0,r*s,0,HAIR,blend,1.4)
		c:line(r*.66*s,0,r*s,0,HAIR,blend,5)
		c:line(0,0,9*s,10,AMBER,blend,2.4)
	end
	c:line(0,16,0,r,HAIR,blend,1.4)
	c:line(0,r*.62,0,r,HAIR,blend,5)
	for j=1,3 do
		local y=16+j*r*.085
		c:line(-6+j,y,6-j,y,HAIR,blend,1.5)
	end
end

-- 3x: красная точка в подкове и лесенка поправок вниз
local function prismThree(c,blend)
	local r=math.min(c.w,c.h)*.5*LENS_SIZE[3]
	for _,s in {-1,1} do
		c:line(24*s,0,r*s,0,HAIR,blend,1.3)
		c:line(r*.58*s,0,r*s,0,HAIR,blend,4)
		for j=1,4 do
			local x=(24+j*r*.075)*s
			c:line(x,-3,x,3,HAIR,blend,1.3)
		end
	end
	c:line(0,-r,0,-r*.58,HAIR,blend,4)
	c:line(0,20,0,r*.6,HAIR,blend,1.3)
	c:line(0,r*.6,0,r,HAIR,blend,4)
	for j=1,4 do
		local y=20+j*r*.095
		local w=13-j*1.6
		c:line(-w,y,w,y,HAIR,blend,1.5)
	end
	c:arc(0,0,15,math.pi*.72,math.pi*2.28,26,AMBER,blend,2)
	c:circle(0,0,2.2,AMBER,blend)
end

function Hud:crosshair(g, camera: Camera, delta: number)
	local weapon = self.weapon
	local player = weapon.player
	local c = self.cross
	if player.utility:holding() then return end
	if player.utility:throwReady() or (player.utility:trackingOrb() and Input.aim()) then
		local cyan = Utility.info().color
		if Input.aim() then
			local path = player.utility:previewPath()
			local px, py
			local function line(point,alpha,width)
				local x,y,front = project(g,camera,point)
				if not front or x < -g.w or x > 2*g.w or y < -g.h or y > 2*g.h then
					px=nil
					return
				end
				if px and (x-px)^2+(y-py)^2>.04 then
					g:line(px,py,x,y,cyan,alpha,width)
				end
				px,py=x,y
			end
			local hand = if player.utility:throwReady() then player.utility.previewHand else nil
			for i,p in path do
				local pt=p.pos
				if hand and not p.bounce and not p.last then
					pt += (hand-path[1].pos)*math.max(0,1-(i-1)/3)^2
				else
					hand=nil
				end
				line(pt,.85,2)
			end
			local endPoint=path[#path]
			if endPoint.ground then
				-- Project a world-space ring on the floor plane into the HUD, including behind cover.
				local up=endPoint.up
				local side=up:Cross(if math.abs(up.Z)>.98 then Vector3.xAxis else Vector3.zAxis).Unit
				local forward=up:Cross(side)
				local center=endPoint.ground+up*.012
				px=nil
				for i=0,36 do
					local angle=TAU*i/36
					line(center+(side*math.cos(angle)+forward*math.sin(angle))*(endPoint.radius or .59),.98,2.5)
				end
			end
		else
			g:circle(g.w*.5,g.h*.5,2.4,cyan)
		end
		return
	end
	if player.utility.state == "target" then
  local anchor = player.utility:find_anchor()
		if anchor then
			local x, y, front = project(g, camera, anchor)
			if front then
				g:circle(x, y, 5, Theme.Navy, 0.75)
				g:circle(x, y, 3.5, Utility.LIST.grapple.color)
			end
		else
			local x,y=g.w*.5,g.h*.5
			g:line(x-3,y-3,x+3,y+3,Theme.Critical,.85,2)
			g:line(x+3,y-3,x-3,y+3,Theme.Critical,.85,2)
		end
		return
	end
	local info = weapon.aim_info
	local blocked = info ~= nil and info.blocked and weapon.item.kind ~= "katana"
	local red = if blocked then Theme.Critical else Theme.Hot
	local color = if blocked then red else Config.crosshair
	if weapon.item.kind == "potion" then
		c:circle(0, 0, if weapon:drinking() then 1.65 else 3, Config.crosshair)
		return
	end
	local spec = weapon:spec()
	local shotgun = spec ~= nil and spec.fire == "pellets"
	local first = weapon.fp > 0.6
	-- метка прицела появляется, когда ствол уже вскинут
	local optic = if first and spec then (if spec.zoom then "scope" else spec.sight) else nil
	if first and spec and spec.swap and weapon.reload_left <= 0 and not player.sprinting and not self:fingers() then
		local key = Config.keys.sight_mode
		c:text(-90, c.h*.34, `{if key then key.Name else "Y"}  SWITCH SIGHT`, 13, WHITE, .8, "center", 180, 3)
	end
	if weapon.reload_left > 0 then
		c:actionRing(weapon.reload_t, Color3.fromRGB(255, 242, 207))
		c:circle(0, 0, 1.65, color)
	elseif spec and spec.zoom and (weapon.scopeBlend or 0)>0 then
		local reticleOf = if spec.zoom>=5 then precision elseif spec.zoom>=3 then prismThree else prismTwo
		reticleOf(c,weapon.scopeBlend)
	elseif not player.sprinting then
		if optic then
			-- кратная оптика рисует сетку в своей линзе, здесь только коллиматоры
			if optic ~= "scope" then
				if optic == "holo" then
					-- голографическая марка: кольцо, четыре риски и точка
					c:arc(0,0,16,0,math.pi*2,40,red,.9,1.6)
					for _,s in {-1,1} do
						c:line(13*s,0,21*s,0,red,.93,2)
						c:line(0,13*s,0,21*s,red,.93,2)
					end
				end
				c:circle(0,0,3.8,red,.2)
				c:circle(0,0,1.7,red)
			end
		elseif Config.values.cross_unified then
   local gap=Config.values.cross_gap
   if Config.values.cross_dynamic then
    local kick=math.min(weapon.shots or 0,4)*1.5
    local want=gap*(1-.4*weapon.ads_k)+kick
    self.commonGap=want+((self.commonGap or want)-want)*math.exp(-20*delta)
    gap=floor(self.commonGap+.5)
   else self.commonGap=gap end
   self.staminaY=max(48,gap+Config.values.cross_size+18)
   reticle(c,gap,color)
		elseif first and not shotgun then
			c:circle(0, 0, 2.6, BLACK, 0.8)
			c:circle(0, 0, 1.6, color)
		elseif Config.values.cross_dynamic == false then
			self.staminaY = max(48, Config.values.cross_gap + Config.values.cross_size + 18)
			reticle(c, Config.values.cross_gap, color)
		elseif shotgun then
			-- круг показывает, куда разлетится дробь; меняется плавно
			local radius = tan(weapon:pellet_angle()) / tan(rad(camera.FieldOfView * 0.5)) * c.h * 0.5
			radius = max(radius, 10)
			self.ring = if self.ring == 0 then radius else self.ring + (radius - self.ring) * (1 - math.exp(-24 * delta))
			self.staminaY = max(48, min(self.ring + 16, 86))
			for i = 0, 3 do
				local from = i * PI / 2 + 0.35
				c:arc(0, 0, self.ring, from, from + PI / 2 - 0.7, 16, color, 1, 2)
			end
			c:circle(0, 0, 2, color)
		else
			local spread = tan(rad(weapon:hip_angle())) / tan(rad(camera.FieldOfView * 0.5)) * g.h * 0.5
			local want = Config.values.cross_gap * Mathx.lerp(1, 0.6, weapon.ads_k) + spread
			self.gap = if self.gap then self.gap + (want - self.gap) * (1 - math.exp(-20 * delta)) else want
			self.staminaY = math.clamp(self.gap + Config.values.cross_size + 18, 48, 86)
			reticle(c, floor(self.gap + 0.5), color)
		end
		if blocked then obstruction(c, camera, info.point, self.staminaY) end
	end
	-- дуга под прицелом: натяжение лука, заряд рельсы, раскрутка стволов
	local amount, full = 0, C(1.0, 0.85, 0.3)
	if spec and spec.trigger == "draw" then
		amount = weapon.draw
	elseif spec and spec.trigger == "charge" then
		amount, full = weapon.charge, C(0.35, 0.92, 1.0)
	elseif spec and spec.trigger == "spin" then
		amount, full = weapon.spin, C(1.0, 0.45, 0.2)
	end
	if amount > 0 and spec and spec.trigger == "charge" then
		local y = 31
		local tint = C(.09,.64,1):Lerp(C(.86,1,1),amount^3)
		c:rect(-58,y-3,116,13,BLACK,.78,"round")
		for i = 0,9 do
			local x = -54+i*11
			local fill = math.clamp(amount*10-i,0,1)
			c:rect(x,y,9,7,C(.16,.3,.39),.72)
			if fill > 0 then
				c:rect(x,y,9*fill,7,tint)
				c:rect(x,y,9*fill,2,WHITE,.6)
			end
		end
		for _, side in {-1,1} do
			c:line(60*side,y-2,64*side,y+3,tint,1,2)
			c:line(64*side,y+3,60*side,y+9,tint,1,2)
		end
	elseif amount > 0.02 and weapon.reload_left <= 0 then
		local from, sweep = PI * 0.22, PI * 0.56
		c:arc(0, 0, 30, from, from + sweep, 24, BLACK, 0.55, 5)
		c:arc(0, 0, 30, from + sweep * (1 - amount), from + sweep, 24, if amount >= 0.99 then full else WHITE, 1, 3)
	end
	if (weapon.crack or 0) > 0 then
		local t = 1 - weapon.crack / .42
		local a = min(1, weapon.crack * 6)
		for _, side in { -1, 1 } do
			local x = side * (2 + 7 * t)
			local y = -31 - 8 * t
			local ice = C(.4, .9, 1)
			c:line(x, y-7, x+side*8, y-4, ice, a, 2)
			c:line(x+side*8, y-4, x+side*7, y+3, ice, a, 2)
			c:line(x+side*7, y+3, x, y+9, ice, a, 2)
			c:line(x, y-7, x-2, y, WHITE, a, 2)
			c:line(x-2, y, x+2, y, WHITE, a, 2)
			c:line(x+2, y, x, y+9, WHITE, a, 2)
		end
	end
	if weapon.hit_time > 0 then
		local mark = WHITE
		if weapon.hit_head then mark=C(1,.08,.08)
 elseif weapon.hit_kill then mark=Theme.Accent
elseif weapon.hit_shield then
			mark = C(0.3, 0.75, 1.0)
		end
		for _, d in { { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } } do
			c:line(d[1] * 7, d[2] * 7, d[1] * 15, d[2] * 15, mark, 1, 3)
		end
	end
end

function Hud:potion_status(g)
	local weapon = self.weapon
	local player = weapon.player
	if weapon:drinking() then
		local done = 1 - weapon.drink_left / Weapon.DRINK_TIME
		self.cross:actionRing(done, C(.38,.82,1))
		centered(g, "Drinking shield", self.feedbackY, 16, C(0.75, 0.92, 1.0))
	elseif weapon.full_hint > 0 and weapon.item.kind == "potion" and player.shield >= player:max_shield() then
		centered(g, "Shield is already full", self.feedbackY, 17, WHITE, min(weapon.full_hint * 2, 1))
	end
end

function Hud:rewards(g)
	local player = self.weapon.player
		-- щит минигана: сколько выдержит
	local held = self.weapon.item
	if held and held.kind == "minigun" then
		local k = math.clamp(player.guard / Rules.GUARD_HP, 0, 1)
		local gy, w = self.feedbackY + (if player.utility.deny > 0 or player.utility:busy() then 9 else -13), 120
		g:rect((g.w - w) / 2, gy, w, 6, C(0.05, 0.06, 0.08), 0.7)
		g:rect((g.w - w) / 2, gy, w * k, 6, C(0.3, 0.85, 1.0), if self.weapon:guarding() then 1 else 0.55)
		centered(g, if player.guard <= 0 then "SHIELD BROKEN" else `SHIELD {math.ceil(player.guard)}`, gy + 20, 12,
			if player.guard <= 0 then C(1.0, 0.45, 0.4) else C(0.7, 0.92, 1.0), 0.95)
	end
	-- События наград появляются у здоровья, вне зоны прицела.
	local note, alpha
	if player.perk_flash > 0 then
		note, alpha = Perks.info(player.perk_taken)[2], player.perk_flash
	elseif player.kill_flash > 0 then
		note, alpha = if player.kill_partly then "Partly restored" else "Health restored", player.kill_flash
	end
	if note then
		local x, a = self.vitalX + (VITAL_W - 128) / 2, min(alpha * 3, 1)
		local y = self.vitalY + (if self:fingers() then VITAL_H + 7 else -26)
		g:rect(x, y, 128, 19, Theme.Navy, 0.64 * a, "round")
		g:text(x, y + 14, note, 13, Theme.Highlight, a, "center", 128, 0, Theme.Bold, true)
	end
end

-- Подробности прогресса видны вместе с таблицей матча.
local PickupArt=require(script.Parent.PerkArt)
function Hud:collected(g, top: number)
	local player = self.weapon.player
	local perks = player.perks
	local online = self.ctx.online
	local profile = online.profile
	local x, y = 24, top + 50
	local count = 0
	for _, entry in Perks.LIST do
		if perks:level(entry[1]) > 0 then
			count += 1
		end
	end
	local step = min(19, (g.h - y - 215) / max(count, 1))
	g:rect(x, y, 224, 107 + step * count, Theme.Navy, 0.83, "tile")
	g:text(x + 15, y + 28, `{if profile then profile.skulls else 0} skulls`, 19, Theme.Gold)
	g:text(x + 15, y + 50, `{self:my_kills()} kills   ·   {player.looted} looted`, 14, WHITE)
	g:text(x + 15, y + 80, `Next perk   {perks.charge} / {perks:cost()}`, 14, Theme.Muted)
	y += 102
	for _, entry in Perks.LIST do
		local level = perks:level(entry[1])
		if level > 0 then
			if not PickupArt.pickup(g,entry[1],x+19,y-5,min(20,step),1) then
				g:circle(x + 19, y - 5, 3, Perks.color(entry[1]))
			end
			g:text(x + 31, y, entry[2], 14, WHITE)
			g:text(x + 206, y, `×{level}`, 13, Theme.Muted, 1, "right", 35)
			y += step
		end
	end
end

-- Обе формы выбора начинаются под последней строкой счёта.
-- Each stroke uses a 24-unit viewbox.
local glyphs=require(script.Parent.PerkIcons)
local function perkMark(g,id,x,y,col,alpha)
 for _,path in glyphs[id] or glyphs.hp do
  for i=3,#path,2 do
   g:line(x+path[i-2],y+path[i-1],x+path[i],y+path[i+1],col,alpha,2.1)
  end
 end
end
function Hud:offer(g,scoreBottom)
 local perks=self.weapon.player.perks
 local n=#perks.offer
 if n==0 then self.shown="" return scoreBottom,g.w/2-130 end
 local key=table.concat(perks.offer,",")..perks.total
 if self.shown~=key then self.shown=key self.shown_at=os.clock() end
 local age=os.clock()-self.shown_at
 local a=min(1,age/.15)
 local s=if scoreBottom+138>g.h/2 then 1 else math.clamp((age-3.5)/.28,0,1)
 s=s*s*(3-2*s)
 local touch=self:fingers()
 local w=min(251-53*s,(g.w-48)/n)
 local h=116-(if touch then 62 else 76)*s
 local left=(g.w-n*(w+8)+8)*.5
 local y=scoreBottom+10+(1-a)*7
 for i,id in perks.offer do
  local x=left+(i-1)*(w+8)
  local info=Perks.info(id)
  local rarity=Perks.RARITY[info[4]]
  local tint=rarity.color:Lerp(WHITE,.28)
  self:zone(PERK_KEYS[i],x,y,w,h)
  g:rect(x,y,w,h,Theme.Navy,.94*a,"tile")
  local mid=y+21+(if touch then s*6 else 0)
  g:rect(x+9,mid-13,32,26,WHITE,a,"tile")
  g:text(x+9,mid+14*.34,if touch then "TAP" else Config.key_name(PERK_KEYS[i]),14,Theme.Navy,a,"center",32,0,Theme.Bold,false)
  g:text(x+48,mid+6,info[2],21-5*s,WHITE,a,"left",w-96,0,Theme.Display,true)
  if not PickupArt.pickup(g,id,x+w-24,mid,46-6*s,a) then
   perkMark(g,id,x+w-36,mid-12,tint,a)
  end
local opacity=a*math.max(0,1-4*s)
  if opacity>0 then
   for j,line in perks:lines(id) do g:text(x+12,y+39+j*17,line,15,Theme.Muted,opacity,"left",w-24,0,Theme.Body,true) end
   g:text(x+12,y+100,rarity.name,12,tint,opacity,"left",w-100,0,Theme.Bold,true)
   g:text(x+w-12,y+100,"LV  "..(perks:level(id)+1).." / "..info[5],13,WHITE,opacity,"right",76,0,Theme.Heavy)
  end
 end
 return y+h,left
end

-- Keep the marker off the reticle, even when the charge is at our feet.
function Hud:packWarnings(g,camera)
	local weapon = self.weapon
	if not weapon.projectiles or weapon.player.dead then return end
	local center = weapon.player.body.pos + Vector3.new(0,.1,0)
	local cx,cy = g.w*.5,g.h*.5
	local danger
	for _,p in weapon.projectiles.list do
		if not p.spec.fuse or not p.plan then continue end
		local at = p.plan.point
		local distance = (at-center).Magnitude
		if distance > (if p.own then 28 else 12) then continue end
		local left = math.max(0,p.plan.time+p.spec.fuse-p.age)
		local impact = distance <= p.spec.radius and not weapon.player.world:raycast(at,center)
		local tint = if impact then C(1,.27,.15) elseif p.own then C(.31,.86,1) else C(1,.73,.24)
		local x,y,front = project(g,camera,at)
		y -= 36
		local dx,dy = x-cx,y-cy
		local outside = not front or x < 56 or x > g.w-56 or y < 62 or y > g.h-96
		if outside then
			local way = camera.CFrame:VectorToObjectSpace(at-center)
			local angle = math.atan2(way.X,-way.Z)-PI*.5
			dx,dy = math.cos(angle),sin(angle)
			local radius = math.min(cx*.69,cy*.58)
			x,y = cx+dx*radius,cy+dy*radius
			for _,side in {-1,1} do
				g:line(x+dx*59,y+dy*35,x+dx*50+dy*side*6,y+dy*26-dx*side*6,tint,1,3)
			end
		elseif dx*dx+dy*dy<78*78 then
			y=cy-82
		end
		local ratio=math.min(1,left/p.spec.fuse)
		g:rect(x-43,y-17,86,35,BLACK,.89,"round")
		g:rect(x-37,y+12,74*math.max(.01,ratio),2,tint,1)
		g:text(x-43,y-1,("C4  %dm"):format(math.floor(distance+.5)),12,tint,1,"center",86)
		g:text(x-43,y+10,if p.landed then ("%.1fs"):format(left) else "INCOMING",10,WHITE,1,"center",86)
		if impact and (not danger or left < danger) then danger=left end
	end
	if danger then
		local y = cy*.48
		g:rect(cx-86,y-16,172,32,C(.67,.095,.04),.91,"round")
		centered(g,("C4   /   MOVE   %.1fs"):format(danger),y+5,15,WHITE)
	end
end

function Hud:hurt(g, camera: Camera)
	local player = self.weapon.player
	if player.hurt > 0 then
		local color = if player.hurt_hp then C(0.9, 0.04, 0.04) else C(0.15, 0.55, 1.0)
		vignette(g, color, 0.6 * player.hurt, min(g.w, g.h) * 0.24)
	end
	if not player.dead and player.hp <= LOW_HP then
		vignette(g, C(0.7, 0, 0), 0.3 + 0.1 * sin(os.clock() * 6), min(g.w, g.h) * 0.18)
	end
	if player.hit_from_time > 0 and not player.dead then
		local way = camera.CFrame:VectorToObjectSpace(player.hit_from - player.body.pos)
		local angle = math.atan2(way.X, -way.Z) - PI / 2
		local alpha = min(player.hit_from_time * 1.6, 1)
 for _,d in {-1,1} do
  g:line(g.w/2+math.cos(angle)*153,g.h/2+sin(angle)*153,g.w/2+math.cos(angle+d*.07)*138,g.h/2+sin(angle+d*.07)*138,Theme.Hot,alpha,4)
 end
		g:arc(g.w * 0.5, g.h * 0.5, 130, angle - 0.34, angle + 0.34, 40, BLACK, 0.5 * alpha, 11)
		g:arc(g.w * 0.5, g.h * 0.5, 130, angle - 0.32, angle + 0.32, 40, C(1.0, 0.22, 0.12), alpha, 7)
	end
end

-- Подписи и числа всегда на тёмном фоне, даже при пустой шкале.
local function meter(g, x, y, shield, value, limit, color)
	local cx, cy = x + 20, y + 18
	local amount = max(0, ceil(value))
	local low = not shield and value > 0 and value <= LOW_HP
	local icon = if amount == 0 and shield then Theme.Muted else color
	if shield then
		g:rect(cx - 5, cy - 10, 10, 2, icon)
		g:rect(cx - 9, cy - 8, 18, 10, icon)
		g:rect(cx - 7, cy + 2, 14, 3, icon)
		g:rect(cx - 5, cy + 5, 10, 2, icon)
		g:rect(cx - 2, cy + 7, 4, 2, icon)
		g:rect(cx, cy - 6, 7, 7, Theme.Navy, 0.3)
		g:rect(cx, cy + 1, 5, 3, Theme.Navy, 0.3)
	else
		g:rect(cx - 9, cy - 3, 18, 6, icon)
		g:rect(cx - 3, cy - 9, 6, 18, icon)
	end
	local label = if shield then "SHIELD" elseif low then "LOW HP" else "HP"
	g:text(x + 38, y + 18, label, 15, if low then Theme.Hot else Theme.Text, 1, "left", 82, 0, Theme.Bold)
	g:text(x + 176, y + 19, tostring(amount), 23, WHITE, 1, "right", 56, 0, Theme.Heavy)
	g:text(x + 181, y + 18, `/ {limit}`, 15, Theme.Muted, 1, "left", 52)
	local w, h = VITAL_W - 50, if shield then 8 else 11
	local fill = w * math.clamp(value / max(limit, 1), 0, 1)
	g:rect(x + 38, y + 24, w, h, Theme.Track, 1, "round")
	if fill > 0 then
		g:rect(x + 38, y + 24, max(2, fill), h, color, 1, "round")
	end
end

local ed=Theme.Edition
local ice=Color3.fromRGB(238,246,247)
local function segments(g,x,y,w,h,t,n,col)
	local step=(w+3)/n
	for i=1,n do
		local at=x+(i-1)*step
		local v=math.clamp(t*n-i+1,0,1)
		g:rect(at,y,step-3,h,Theme.Muted,.31)
		if v>0 then g:rect(at,y,(step-3)*v,h,col,1) end
	end
end
function Hud:health(g)
	local p=self.weapon.player
	local x,y=self.vitalX,self.vitalY
	local hp,sh=math.ceil(p.hp),math.ceil(p.shield)
	local life,armor=math.clamp(p.hp/math.max(p:max_hp(),1),0,1),math.clamp(p.shield/math.max(p:max_shield(),1),0,1)
	local low=hp<=LOW_HP
	if ed==1 then
		g:rect(x,y+9,236,77,Theme.Navy,.87)
		g:rect(x+13,y+38,15,5,Theme.Accent,1)
		g:rect(x+18,y+33,5,15,Theme.Accent,1)
		g:text(x+38,y+53,tostring(hp),36,if low then Theme.Critical else WHITE,1,"left",83,0,Theme.Display)
		g:text(x+219,y+47,"SHIELD   "..sh,15,Theme.Shield,1,"right",111,0,Theme.Bold)
		segments(g,x+14,y+60,208,4,armor,1,Theme.Shield)
		segments(g,x+14,y+69,208,7,life,4,if low then Theme.Critical else WHITE)
	elseif ed==2 then
		g:rect(x,y+17,236,66,ice,.96,"round")
		g:text(x+19,y+57,tostring(hp),31,if low then Theme.Critical else Theme.Navy,1,"left",74,0,Theme.Display)
		g:text(x+91,y+41,"SHIELD  "..sh,13,Theme.Navy,1,"left",120)
		local sx=x+92
		for i=1,2 do
			local v=if i==1 then armor else life
			local ky=y+39+i*10
			g:rect(sx,ky,118,6,Theme.Navy,.16,"round")
			if v>0 then g:rect(sx,ky,118*v,6,if i==1 then Theme.Shield elseif low then Theme.Critical else Theme.Navy,1,"round") end
		end
	else
		g:text(x+4,y+55,tostring(hp),49,if low then Theme.Critical else WHITE,1,"left",118,5,Theme.Display)
		g:text(x+221,y+49,"+"..sh,26,Theme.Shield,1,"right",110,4,Theme.Display)
		g:rect(x+4,y+61,221,24,Theme.Navy,.78)
		segments(g,x+8,y+65,213,4,armor,1,Theme.Shield)
		local now=os.clock()
 local dt=math.min(.1,now-(self.lifeAt or now))
 if life<(self.prevLife or life) then self.holdTo=now+.28 end
 self.prevLife,self.lifeAt=life,now
 self.smoothLife=life+((self.smoothLife or life)-life)*math.exp(-23*dt)
 self.trailLife=math.max(self.smoothLife,self.trailLife or life)
 if now>(self.holdTo or 0) then self.trailLife=life+(self.trailLife-life)*math.exp(-6*dt) end
 g:rect(x+8,y+73,213,8,Theme.Track,.75,"tile")
 if self.trailLife>0 then g:rect(x+8,y+73,213*self.trailLife,8,Theme.Hot,.87,"tile") end
 if self.smoothLife>.001 then g:rect(x+8,y+73,213*self.smoothLife,8,if low then Theme.Critical else Theme.Accent,1,"tile") end
	end
end


-- Один сегмент на заряд. Весь блок остаётся по центру при любом числе зарядов.
function Hud:stamina(c)
	local player = self.weapon.player
	local count = player:max_stamina()
	local denied = math.clamp(player.stamina_denied * 4, 0, 1)
	local wait = player:slide_wait()
	local k = if self:fingers() then 1.22 else 1
	-- Keep the optic clear. Show spent charges below it while aiming.
	local aimed = Mathx.smoothstep(.35,.95,self.weapon.fp)
	local y = self.staminaY + 92*aimed
	local idle = player.stamina >= count and wait == 0 and not player.sliding and denied == 0
	local opacity = if idle then 1-aimed else 1
	if opacity<=0 then return end
	local alpha = if idle then .82*opacity else 1
	local energy = Theme.Highlight:Lerp(Theme.Critical, denied)
	local step = 66 / count
	local width = (step - 2) * k
	for i = 1, count do
		local x = (-32 + (i - 1) * step) * k
		local fill = math.clamp(player.stamina - (i - 1), 0, 1)
		c:rect(x, y - 2 * k, width, 4 * k, Theme.Text, .17*opacity, "round")
		if fill > 0 then
			local tint = if fill >= 0.999 then Theme.Text:Lerp(Theme.Critical, denied) else energy
			c:rect(x, y - 2 * k, width * fill, 4 * k, tint, alpha, "round")
		end
	end

	-- Полная синяя шкала означает, что подкат доступен.
	local ready = 1 - wait
	c:rect(-32 * k, y + 4 * k, 64 * k, 2 * k, Theme.Shield, .22*opacity, "round")
	if ready > 0 then
		c:rect(-32 * k, y + 4 * k, 64 * k * ready, 2 * k, Theme.Shield, if idle then .86*opacity else 1, "round")
	end
end

-- то, что на телефоне нажимается пальцем прямо на экране
function Hud:zone(action: string, x: number, y: number, w: number, h: number)
	table.insert(self.zones, { action = action, x = x, y = y, w = w, h = h })
end

function Hud:fingers(): boolean
	return self.touch ~= nil and self.touch.on
end

function Hud:inventory(g)
	local weapon = self.weapon
	local touch = self:fingers()
	-- На телефоне это сами кнопки выбора, на ПК достаточно короткой подсказки.
	if not touch then
		if weapon.player.utility:holding() or weapon.player.utility:targeting() then return end
		if self.lastSlot~=weapon.slot or self.lastItem~=weapon.item then
 if self.lastSlot then self.slotUntil=os.clock()+1.25 end
 self.lastSlot,self.lastItem=weapon.slot,weapon.item
 end
if os.clock() >= (self.slotUntil or 0) then
			return
		end
	end
	local count = if weapon.slots[5] then 5 else 4
	-- На сенсорном экране гаджет входит в общую ширину ряда.
	local slots = if touch then count + 1 else count
	local left = (g.w - SLOT * slots - GAP * (slots - 1)) / 2
	for i = 1, 5 do
		local item = weapon.slots[i]
		if not item or not item.kind then
			continue
		end
		local selected = i == weapon.slot and weapon.player.utility.state ~= "target" and not weapon.player.utility:holding()
		local x = left + (i - 1) * (SLOT + GAP)
		local y = g.h - SLOT - 18
		self:zone("slot" .. i, x, y, SLOT, SLOT)
		g:slot(x, y, SLOT, selected, item.rarity or Theme.Accent)
		gear(g, "gear" .. i, item.kind, weapon.mods[item.kind], x + 3, y + 17, SLOT - 6, 38)
		g:text(x + 8, y + 16, tostring(i), 13, if selected then WHITE else Theme.Muted, 1, "left", 22)
		if item.kind ~= "katana" then
			local spec = weapon.specs[item.kind]
			local total = spec and spec.total
			local rounds = item.ammo + (if total and not weapon.player.rangeHud then item.reserve else 0)
			local count = if total and spec.fire == "flame" then ("%.1fs"):format(rounds * spec.delay) else tostring(rounds)
			g:text(x + SLOT - 9, y + SLOT - 8, count, 15, if rounds == 0 then Theme.Hot else WHITE, 1, "right", 60)
		end
	end
end

function Hud:utility(g)
	local utility = self.weapon.player.utility
	local info = Utility.info()
	local touch = self:fingers()
	local w, h = if touch then SLOT else 98, if touch then SLOT else 42
	local count = if self.weapon.slots[5] then 5 else 4
	local x = if touch then (g.w + (SLOT + GAP) * count - SLOT) / 2 else g.w - w - 22
	local y = if touch then g.h - SLOT - 18 else g.h - 142
	local now=os.clock()
	local perk=Gadgets.perk(Config)
	local effect=(utility.effectUntil or 0)-now
	if effect>0 then
		g:text(x,y-10,info.tag.."  "..string.format("%.1fs",effect),14,info.color,1,"center",w)
	end
	local remaining=math.max(utility.chainUntil or 0,utility.buffUntil or 0)-now
	local cooldown=(utility.perfectReady or 0)-now
	if remaining>0 or (perk=="perfect" and cooldown>0) then
		local tag=if perk=="chain" then "CHAIN" elseif remaining>0 then "RATE" else "SYNC"
		local timer=if remaining>0 then string.format("%.1fs",remaining) else math.ceil(cooldown).."s"
		g:text(x,y-(if effect>0 then 29 else 10),tag.."  "..timer,14,if remaining>0 then Theme.Highlight else WHITE,1,"center",w)
	end
	local weapon=self.weapon
	if perk=="perfect" and weapon.reload_left>0 and cooldown<=0 and not weapon:spec().total then
		local span=Gadgets.window(weapon.item.mag_size)
		local duration=if weapon.item.kind=="shotgun" then weapon.sg_total else weapon:spec().reload
		local t=math.clamp(1-weapon.reload_left/duration,0,1)
		local l,top=g.w/2-85,g.h/2+96
		g:rect(l,top,170,6,Theme.Navy,.9,"tile")
		g:rect(l+170*(.62-span),top,340*span,6,if weapon.timingTried then Theme.Muted else Theme.Highlight,1,"tile")
		g:rect(l+170*t-1,top-3,3,12,WHITE)
		g:text(l,top+23,Config.key_name("reload").."   PERFECT",12,WHITE,1,"center",170)
	end
	local wait = if utility.cooldown > 0 then math.clamp(utility.cooldown / utility.total, 0, 1) else 0
	g:rect(x, y, w, h, if utility.state == "target" then Theme.Panel:Lerp(Theme.Accent, 0.35) else Theme.Navy, 0.74, "tile")
	self:zone("utility", x, y - 6, w, h + 12)
	if touch then
		gear(g, "utilityTouch", Utility.equipped(), nil, x + 6, y + 8, w - 12, 42)
		g:text(x, y + h - 12, if wait > 0 then ("%.1f"):format(utility.cooldown) else info.tag,
			13, if wait > 0 then WHITE else Theme.Text, 1, "center", w)
	else
		gear(g, "utility", Utility.equipped(), nil, x + 6, y + 5, 48, 32)
		g:text(x + 53, y + 26, if wait > 0 then ("%.1f"):format(utility.cooldown) else Config.key_name("utility"),
			14, if wait > 0 then Theme.Gold else Theme.Text, 1, "center", 38, 0, Theme.Bold, true)
	end
	if utility.boost > 0 or wait > 0 then
		local fraction = if utility.boost > 0 then utility.boost / Utility.STIM_TIME else 1 - wait
		g:rect(x + 10, y + h - 5, (w - 20) * fraction, 3, Theme.Highlight, 1, "round")
	end
	if utility.deny > 0 then
		local word = if utility.cooldown > 0 then "NOT READY" else "NOTHING TO HOOK"
		centered(g, word, self.feedbackY, 14, C(1.0, 0.45, 0.38), min(utility.deny * 3, 1))
	elseif utility.state == "target" and not touch then
		g:text(x - 10, y + 26, if utility:throwReady() then "RMB  Aim    LMB  Throw" else "LMB  Launch", 14, WHITE, 1, "right", 186, 2)
	end
end

function Hud:ammo(g)
	local utility = self.weapon.player.utility
	if utility:targeting() or utility:holding() then return end
	local weapon = self.weapon
	local item = weapon.item
	local text = ("%d / %d"):format(item.ammo, item.mag_size)
	local spec = weapon.specs[item.kind]
	if spec and spec.total then
		-- в стволе / в запасе: запас кончился, значит до смерти всё
		local left = item.ammo + item.reserve
		text = if left == 0 then "EMPTY"
			elseif spec.fire == "flame" then ("%.1f s of fire"):format(left * spec.delay)
			else ("%d / %d"):format(item.ammo, item.reserve)
	end
	if weapon.player.rangeHud and spec then text=tostring(item.ammo).." / ∞" end
	if weapon.reload_left > 0 then
		text = if item.kind == "shotgun" then ("Loading %d / %d"):format(item.ammo, item.mag_size) else "Reloading..."
	end
	if item.kind == "katana" then
		text = if weapon.dash_left > 0 then ("Dash in %.1f"):format(weapon.dash_left)
			elseif self:fingers() then "AIM: dash" else "RMB: dash"
	end
	if self:fingers() then
		if item.kind == "potion" then
			text = if item.ammo > 0 then `Fire to drink   +{Weapon.POTION_SHIELD} shield` else "No potions"
		end
		g:rect(g.w / 2 - 132, g.h - 140, 264, 34, Theme.Navy, 0.65, "round")
		g:text(g.w / 2 - 132, g.h - 116, text, if item.kind == "potion" then 17 else 21, WHITE, 1, "center", 264, 0, Theme.Display)
		return
	end
	local x,y=g.w-260,g.h-108
	local name=if Arsenal.GUNS[item.kind] then Arsenal.GUNS[item.kind].title else "Shield"
	local loaded=weapon.reload_left<=0 and item.kind~="katana" and item.kind~="potion" and text~="EMPTY" and not (spec and spec.fire=="flame")
	local amount=if loaded then tostring(item.ammo) else text
	local capacity=if loaded and weapon.player.rangeHud then "/ ∞" elseif loaded then "/ "..tostring(if spec and spec.total then item.reserve else item.mag_size) else ""
	local tint=if item.ammo==0 then Theme.Critical else WHITE
	if item.kind=="potion" then amount=if item.ammo>0 then "Drink  x"..item.ammo else "Empty" end
	if weapon.reload_left>0 then amount="Reloading" end
	if ed==1 then
		g:rect(x,y+9,238,77,Theme.Navy,.87)
		gear(g,"equipped",item.kind,weapon.mods[item.kind],x+11,y+17,104,43)
		g:text(x+14,y+77,string.upper(name),12,Theme.Text,1,"left",205,0,Theme.Bold,true)
		g:text(x+221,y+51,amount,if loaded then 37 else 15,tint,1,"right",110,0,Theme.Display,true)
		g:text(x+221,y+74,capacity,16,Theme.Highlight,1,"right",85)
	elseif ed==2 then
		g:rect(x,y+17,238,66,ice,.96,"round")
		gear(g,"equipped",item.kind,weapon.mods[item.kind],x+15,y+25,99,48)
		g:text(x+221,y+54,amount,if loaded then 30 else 15,if item.ammo==0 then Theme.Critical else Theme.Navy,1,"right",105,0,Theme.Display,true)
		g:text(x+219,y+70,capacity,14,Theme.Navy,.8,"right",90)
	else
		g:text(x+228,y+27,string.upper(name),16,Theme.Accent,1,"right",233,4,Theme.Display,true)
		gear(g,"equipped",item.kind,weapon.mods[item.kind],x+2,y+36,104,48)
		g:text(x+228,y+67,amount,if loaded then 46 else 16,tint,1,"right",119,5,Theme.Display,true)
		g:text(x+226,y+87,capacity,16,WHITE,1,"right",90,4)
	end
end


function Hud:death(g,preview,remaining)
	local player=self.weapon.player
	local cam=preview or player.killCam
	local x,y=g.w/2,min(g.h*.74,g.h-144)
	local gun=cam and Arsenal.GUNS[cam.gun]
	local recap=cam and cam.recap
	local hasStats=recap and recap.k~=nil
	g:rect(x-191,y,382,if hasStats then 136 elseif recap then 113 else 82,Theme.Navy,.92,"tile")
	if hasStats then
		local stats=string.format("KILLER     %d K     %d D     %d A",recap.k,recap.d,recap.a)
		g:text(x-190,y+122,stats,14,Theme.Accent,1,"center",380,0,Theme.Bold)
	end
 if recap then
  g:text(x-190,y+100,string.format("%d m     ·     %d DAMAGE DEALT     ·     %d HP LEFT",recap.meters,recap.dealt,recap.hp),14,WHITE,1,"center",380,0,Theme.Bold)
 end
 skullIcon(g,x-154,y+39,1)
	g:text(x-117,y+24,"ELIMINATED BY",13,Theme.Accent,1,"left",205,0,Theme.Heavy)
	g:text(x-117,y+48,cam and cam.name or "Arena",22,WHITE,1,"left",217,0,Theme.Display,true)
	g:text(x-117,y+68,gun and gun.title or (if cam and cam.gun=="kick" then "Melee kick" elseif cam and cam.gun=="adrenaline" then "Deferred damage" else "Environmental"),14,Theme.Muted)
	g:text(x+110,y+38,tostring(max(1,ceil(remaining or player.dead_left))),26,WHITE,1,"center",70,0,Theme.Display)
	g:text(x+110,y+59,"RESPAWN",11,Theme.Muted,1,"center",70)
end
-- Вывеска «M MENU», как в других режимах Roblox
function Hud:menu_tag(g, top: number)
	local touch = self:fingers()
	local w = if touch then 108 else 86
	local h = if touch then 56 else 34
	local x = if touch then g.w - w - 18 else self.vitalX + VITAL_W + 12
	local y = if touch then top + 12 else g.h - 54
	self:zone("menu", x, y, w, h)
	g:rect(x, y, w, h, Theme.Navy, 0.75, "tile")
	g:text(x, y + h / 2 + 5, if touch then "Menu" else "M   MENU", if touch then 19 else 14, WHITE, 1, "center", w)
	if touch then
		self:zone("board", x - 116, y, w, h)
		g:rect(x - 116, y, w, h, Theme.Navy, 0.75, "tile")
		g:text(x - 116, y + h / 2 + 5, "Score", 19, WHITE, 1, "center", w)
	end
end

-- Строчка киллфида: кто, чем, в голову ли, и кого. mine: ты убил, died: убили тебя
local function feedNameWidth(name)
 return ceil(TextService:GetTextSize(name,15,Enum.Font.Roboto,Vector2.new(2048,50)).X)+5
end
local function headshotMark(g,x,y,age,alpha)
	-- Right-facing ivory profile. Keep the impact readable after the hit frame.
	local t=math.clamp(age/.14,0,1)
	local kick=math.max(0,1-math.abs(age-.14)*8)
	local bone=Color3.fromRGB(255,253,245)
	local ink=Theme.Navy
	local cx=x+15+kick
	g:circle(cx,y-3,7.3,bone,alpha)
	g:rect(cx-5,y-3,11,7,bone,alpha)
	g:rect(cx+2,y,6,3,bone,alpha)
	g:line(cx-3,y+3,cx,y+8,bone,alpha,3.8)
	g:rect(cx-1,y+6,7,3,bone,alpha)
	g:rect(cx+1,y+3,1.5,3,bone,alpha)
	g:rect(cx+4,y+3,1,2,bone,alpha)
	g:circle(cx+2,y-2,2.4,ink,alpha)
	g:line(cx+1,y-2,cx+4.4,y-3.3,ink,alpha,2)
	g:rect(cx+5,y,1.5,1.5,ink,alpha)
	g:line(cx-6,y-5,cx-3,y-4,ink,alpha,1.2)
	local nose=x+6+6*t
	g:rect(nose-8,y-5,6,1.6,bone,alpha)
	g:circle(nose-1,y-4.2,1.4,bone,alpha)
	g:line(cx+6,y-4,cx+13+kick*2,y-4.8,bone,alpha,1.65)
	g:line(cx+7,y-6,cx+10+kick*2,y-8,bone,alpha,1.35)
	g:rect(cx+11,y-2.7,2,1.4,bone,alpha)
	g:rect(cx+15+kick,y-6,1.7,1.6,bone,alpha)
	if kick>0 then g:circle(cx+7,y-4,2.6*kick,Theme.Accent,kick*alpha) end
end

function Hud:kill_line(killer: string, victim: string, gun: string?, head: boolean, mine: boolean, died: boolean,
	killer_level: number?, victim_level: number?)
	self.feedSlot = (self.feedSlot or 0) % FEED_ROWS + 1
	table.insert(self.kills, { pool = "kill" .. self.feedSlot, leftWidth=feedNameWidth(killer), rightWidth=feedNameWidth(victim), killer = killer, victim = victim, gun = gun, head = head, mine = mine, died = died, left = KILL_SHOWN,
		killer_level = killer_level or 1, victim_level = victim_level or 1 })
	while #self.kills > FEED_ROWS do
		table.remove(self.kills, 1)
	end
end

-- Серия убийств, включая выстрелы в голову.
function Hud:kill_confirm(victim: string, head: boolean)
	local now = os.clock()
	local count = if self.confirm and now - self.confirm.at < STREAK then self.confirm.count + 1 else 1
	self.confirm = { at = now, victim = victim, head = head, count = count }
end

local function text_width(text: string, size: number): number
	return (utf8.len(text) or #text) * size * 0.56
end

-- Уровень игрока цветом его звания
local function level_chip(g, x: number, y: number, level: number, alpha: number)
	local _, color = Meta.rank(level)
	g:rect(x, y, 22, 16, color, 0.9 * alpha, "round")
	g:text(x, y + 13, tostring(level), 11, C(0.05, 0.05, 0.07), alpha, "center", 22, 0)
end

-- Right-aligned feed. Reserve headshot space before allocating the two names.
function Hud:killfeed(g, delta: number, top: number, sideWidth: number, hidden: boolean?)
	for i = #self.kills, 1, -1 do
		local line = self.kills[i]
		line.left -= delta
		if line.left <= 0 then
			table.remove(self.kills, i)
		end
	end
	for i = #self.lines, 1, -1 do
		local line = self.lines[i]
		line.left -= delta
		if line.left <= 0 then
			table.remove(self.lines, i)
		end
	end
	if hidden then return end
	local touch = self:fingers()
	local y = if touch then top + 84 else top + 14
	local bottom = if touch then g.h - 366 else g.h
	local rows = max(0, floor((bottom - y) / 36))
	for i, line in self.kills do
		if i <= #self.kills - rows then continue end
		local alpha = math.min(line.left * 2, 1)
		local age=KILL_SHOWN-line.left
		local badge=if line.head then 37 else 0
		local fixed=12+58+badge+10
		local available=max(80,min(g.w*.46,math.max(sideWidth,250))-fixed-20)
		local left_w=min(line.leftWidth,max(available*.5,available-line.rightWidth))
		local right_w=min(line.rightWidth,available-left_w)
		local width=fixed+left_w+right_w
		local x=g.w-width-16
		g:rect(x,y,width,28,Theme.Navy,.79*alpha,"feed")
		g:text(x+12,y+19,line.killer,15,if line.mine then Theme.Highlight else WHITE,alpha,
			"left",left_w,0,Theme.Bold,true)
		local at = x + 12 + left_w + 29
		if line.gun and (Arsenal.GUNS[line.gun] or line.gun == "dart") then
			gear(g, line.pool, line.gun, nil, at - 24, y + 2, 48, 24, alpha)
		else
			skullIcon(g, at, y + 14, 0.75,alpha)
		end
		at += 29
		if line.head then
			headshotMark(g,at,y+14,age,alpha)
			at += badge
		end
		g:text(at, y + 19, line.victim, 15, if line.died then Theme.Hot else WHITE, alpha, "left", right_w, 0, Theme.Bold, true)
		y += 32
	end
	for i, line in self.lines do
		if (#self.lines - i + 1) * 19 > bottom - y then continue end
		g:text(28, y + 14, line.text, 13, if line.mine then Theme.Highlight else WHITE, math.min(line.left, 1), "left", min(sideWidth - 38, 420), 2, Theme.Body, true)
		y += 19
	end
end

function Hud:elimination(g)
	local confirm = self.confirm
	if not confirm then return end
	local left = CONFIRM_SHOWN - (os.clock() - confirm.at)
	if left <= 0 then return end
	local alpha = min(left / 0.35, 1)
	local label = if confirm.count > 1 then `Streak ×{confirm.count}` elseif confirm.head then "Headshot" else "Eliminated"
	local x, y = g.w / 2 - 132, g.h - (if self:fingers() then 175 else 138)
	local k=math.clamp((os.clock()-confirm.at)/.14,0,1)
	y+=8*(1-k)^2
	if ed==3 then
		local n=min(6,confirm.count)
 for i=1,n do
  local bump=if i==n then 1+.47*sin(k*math.pi) else .74
  skullIcon(g,x+132+(i-(n+1)*.5)*30,y-20-6*sin(k*math.pi),bump,alpha)
 end
 g:text(x,y+17,string.upper(label),21,Theme.Accent,alpha,"center",264,4,Theme.Display)
		g:text(x,y+38,confirm.victim,15,WHITE,alpha,"center",264,3,Theme.Heavy,true)
	else
		g:rect(x,y,264,31,if ed==1 then Theme.Navy else ice,.93*alpha,if ed==1 then "rect" else "round")
		g:rect(x,y,106,31,Theme.Accent,alpha,if ed==1 then "rect" else "round")
		local tint=if ed==1 then WHITE else Theme.Navy
		g:text(x+2,y+21,string.upper(label),13,tint,alpha,"center",102,0,Theme.Heavy,true)
		g:text(x+115,y+21,confirm.victim,15,tint,alpha,"left",141,0,Theme.Bold,true)
	end
end

-- Сколько киллов у тебя в этом матче
function Hud:my_kills(): number
	local online = self.ctx and self.ctx.online
	for _, row in online and online.scores or {} do
		if row[1] == online.me then
			return row[2]
		end
	end
	return 0
end

-- Кто лидирует по киллам (хотя бы один)
function Hud:leader(): (number?, number)
	local list = self.ctx and self.ctx.online.scores
	local first = list and list[1]
	if first and first[2] > 0 then
		return first[1], first[2]
	end
	return nil, 0
end

-- Счёт вверху по центру: лидер и твои киллы из тех, после которых матч кончается
local Objective=require(script.Parent.Objective)
function Hud:score(g, top: number): number
	if self.weapon.player.rangeHud then
		local r=self.practice
		local pos=self.weapon.player.body.pos
		local near=Vector2.new(pos.X+2,pos.Z-8).Magnitude<3.25
		if self:fingers() then
			if near then self:zone("bench",g.w/2-222,top+6,280,55) end
			self:zone("returnRange",g.w/2+58,top+6,164,55)
		end
		local text=string.format("%dm   /   DPS %.0f   /   TTK %s   /   KICK %.2f°",math.round(r and r.distance or 0),r and r.dps or 0,if r and r.ttk then string.format("%.2fs",r.ttk) else "--",self.lastKick or 0)
		g:rect(g.w/2-222,top+6,444,55,Theme.Navy,.92,"tile")
		g:text(g.w/2-222,top+26,if self:fingers() then (if near then "TAP WORKBENCH                 /       EXIT" else "BENCH AT SPAWN              /       EXIT") elseif near then "E   WORKBENCH      /      T   EXIT" else "WORKBENCH AT SPAWN      /      T   EXIT",15,Theme.Accent,1,"center",444,0,Theme.Display)
		g:text(g.w/2-222,top+50,text,16,WHITE,1,"center",444)
		g:text(g.w/2-222,top+81,self.drill or "BLUE PAD   /   TRACKING      •      GOLD   /   PARKOUR",15,WHITE,.94,"center",444,2,Theme.Display)
  return top+90
	end
	if self.ctx and self.ctx.online and (self.ctx.online.mode or 1)~=1 then return Objective.score(self,self.ctx.online,g,top) end
	local leader, kills = self:leader()
	local goal = Rules.FINALE_KILLS
	local online = self.ctx and self.ctx.online
	local remaining = (self.goalUntil or 0) - os.clock()
	if remaining > 0 then
		local alpha = min(remaining * 4, 1)
		g:rect(g.w / 2 - 88, top + 10, 176, 28, Theme.Navy, 0.83 * alpha, "tile")
		g:text(g.w / 2 - 88, top + 29, `First to {goal} kills`, 14, Theme.Text, alpha, "center", 176, 0, Theme.Heavy)
		return top + 38
	end
	if not leader then return top end
	local mine = leader == online.me
	local name = if mine then "You lead" else `{kills}  ·  ` .. (online.names[leader] or "?")
	local cx = g.w / 2
	self:zone("board", cx - 130, top + 10, 260, 30)
	g:rect(cx - 130, top + 10, 260, 30, Theme.Navy, 0.82, if ed==1 then "rect" elseif ed==2 then "round" else "tile")
	g:text(cx - 118, top + 31, name, 16, if mine then Theme.Highlight else Theme.Text, 1, "left", 154, 0, Theme.Bold, true)
	g:text(cx + 118, top + 31, if mine then `{kills} / {goal}` else `You  {self:my_kills()}`, 17, WHITE, 1,
		"right", 90, 0)
	-- последние убийства перед концом видят все: лидера пора останавливать
	local left = goal - kills
	if left > 0 and left <= 5 then
		local pulse = 0.65 + 0.35 * sin(os.clock() * 7)
		centered(g, if mine then `{left} MORE AND THE MATCH IS YOURS`
			else `STOP {string.upper(online.names[leader] or "THE LEADER")}: {left} KILLS LEFT`, top + 62, 17,
			C(1.0, 0.28, 0.2), pulse)
		return top + 70
	end
	return top + 40
end

-- Прогрессия ---------------------------------------------------------------

-- Опыт за последние действия
function Hud:gain(amount: number, label: string)
	local first = self.gains[#self.gains]
	if first and first.label == label and first.left > 1.3 then
		first.amount += amount
		first.left = 1.9
		return
	end
	table.insert(self.gains, { amount = amount, label = label, left = 1.9 })
	while #self.gains > 5 do
		table.remove(self.gains, 1)
	end
end

function Hud:toast(text: string, kind: string?)
	table.insert(self.toasts, { text = text, kind = kind, left = 3.2 })
	while #self.toasts > 3 do
		table.remove(self.toasts, 1)
	end
end

function Hud:levelup(level: number, skulls: number, given)
	local names = {}
	for _, key in given or {} do
		local gun = Arsenal.GUNS[string.match(key, "^gun:(%w+)$")]
		local perk=Gadgets.perks[string.match(key,"^perk:(%w+)$")]
		if gun or perk then
			table.insert(names, (gun or perk).title)
			continue
		end
		local letter, index = string.match(key, "^([cg])(%d+)$")
		local list = if letter == "c" then Skins.CHARACTERS else Skins.GUNS
		local look = list[tonumber(index) or 0]
		if look then
			table.insert(names, look.name)
		end
	end
	self.banner = { level = level, skulls = skulls, skins = table.concat(names, ", "), left = 3.5 }
end

function Hud:credit_popup(g)
	local left = (self.creditUntil or 0) - os.clock()
	if left <= 0 then return end
	local a = min(1, left * 3)
	local x, y = self.vitalX, self.vitalY - 66
	if self:fingers() then x, y = g.w - 135, self.vitalY + 68 end
	y += 6 * max(0, left - 1.5) / 0.15
	g:rect(x, y, 117, 24, Theme.Navy, 0.75 * a, "round")
	for _, pixel in Theme.Skull do
		g:rect(x + 14 + pixel[1] * 0.75, y + 12 + pixel[2] * 0.75,
			pixel[3] * 0.75, pixel[4] * 0.75, pixel[5], a)
	end
	g:text(x + 29, y + 18, "+" .. self.creditValue, 16, Theme.Hot, a, "left", 82)
end

function Hud:gain_popups(g, delta: number, hidden: boolean?)
	local x, y = self.vitalX, self.vitalY - (if (self.creditUntil or 0) > os.clock() then 93 else 65)
	if self:fingers() then x, y = g.w - 230, self.vitalY + 104 end
	for i = #self.gains, 1, -1 do
		local line = self.gains[i]
		line.left -= delta
		if line.left <= 0 then
			table.remove(self.gains, i)
		end
	end
	if hidden then
		return
	end
	local line = self.gains[#self.gains]
	if line then
		local alpha = min(line.left * 2.5, 1)
		g:rect(x, y, 212, 22, Theme.Navy, 0.64 * alpha, "round")
		g:text(x + 10, y + 16, `+{line.amount} XP`, 13, Theme.Gold, alpha, "left", 78)
		g:text(x + 88, y + 16, line.label, 12, WHITE, alpha, "left", 114, 0, Theme.Body, true)
	end
end

function Hud:announcements(g, delta: number, top: number)
	local y = top
	local waiting = self.banner ~= nil
	for i = #self.toasts, 1, -1 do
		if waiting then
			break
		end
		local line = self.toasts[i]
		line.left -= delta
		if line.left <= 0 then
			table.remove(self.toasts, i)
		end
	end
	for _, line in self.toasts do
		if waiting then
			break
		end
		local alpha = math.min(line.left * 3, 1)
		local w = text_width(line.text, 16) + 34
		g:rect(g.w / 2 - w / 2, y, w, 28, Theme.Navy, 0.93 * alpha, "tile")
		g:text(0, y + 20, line.text, 16, Theme.Accent, alpha, "center", g.w,0,Theme.Bold)
		y += 32
	end
	local banner = self.banner
	if not banner then
		return
	end
	banner.left -= delta
	if banner.left <= 0 then
		self.banner = nil
		return
	end
	local alpha = math.min(banner.left * 2, 1)
	local pop = max(banner.left - 3.3, 0) / 0.2
	local mid = top + 44
	local rank, color = Meta.rank(banner.level)
	g:rect(g.w / 2 - 190, mid - 44, 380, 92, Theme.Navy, 0.82 * alpha, "tile")
	centered(g, `LEVEL {banner.level}`, mid + 2, 38 + floor(14 * pop), color, alpha)
	centered(g, `{rank}   +{banner.skulls} skulls`, mid + 24, 15, WHITE, alpha)
	if banner.skins ~= "" then
		centered(g, "UNLOCKED: " .. banner.skins, mid + 42, 14, Theme.Highlight, alpha)
	end
end

-- Тонкая полоса опыта под ячейками оружия
function Hud:experience(g)
	local online = self.ctx and self.ctx.online
	local meta = online and online.meta
	if not meta then
		return
	end
	local level, into, need = Meta.level(meta.xp)
	local _, color = Meta.rank(level)
	local w = SLOT * 5 + GAP * 4
	local x, y = (g.w - w) / 2, g.h - 12
	g:rect(x, y, w, 5, BLACK, 0.6)
	g:rect(x, y, w * math.clamp(into / need, 0, 1), 5, color)
	g:text(x - 8, y + 6, `LVL {level}`, 14, color, 1, "right", 90, 4)
	g:text(x + w + 8, y + 6, `{into} / {need}`, 11, C(0.8, 0.82, 0.9), 0.9, "left", 100, 3)
	if (meta.friends or 0) > 0 then
		local bonus = floor(Meta.FRIEND_BONUS * 100 * min(meta.friends, Meta.FRIEND_MAX))
		g:text(x - 8, y - 10, `FRIENDS +{bonus}% XP`, 11, C(0.45, 0.9, 1.0), 1, "right", 140, 3)
	end
end

-- Таблица сервера на Tab
function Hud:scoreboard(g)
	local online = self.ctx and self.ctx.online
	if not online then
		return
	end
	local rows = online.scores or {}
	local w = 520
	local h = 74 + max(#rows, 1) * 30
	local x, y = (g.w - w) / 2, max((g.h - h) / 2 - 40, 70)
	g:rect(x, y, w, h, Theme.Navy, 0.84, "tile")
	-- Match the balance badge. Snap shared edges before Canvas applies UIScale.
 local cx,cy,k=math.round(x+29),math.round(y+24),.66
 for _,pixel in Theme.Skull do
  local dx,dy,pw,ph=pixel[1],pixel[2],pixel[3],pixel[4]
  local x0,y0=math.round(dx*k),math.round(dy*k)
  g:rect(cx+x0,cy+y0,max(1,math.round((dx+pw)*k)-x0),max(1,math.round((dy+ph)*k)-y0),pixel[5])
 end
 
g:text(x + 51, y + 32, "MATCH STATS", 22, WHITE, 1, "left", 200, 0, Theme.Display)
	g:text(x + w - 18, y + 32, `{#rows} playing`, 13, Theme.Muted, 1, "right", 140)
	g:text(x + 70, y + 56, "PLAYER", 12, Theme.Muted, 1, "left", 100)
	g:text(x + 390, y + 56, if online.mode==3 then "HELD" else "KILLS", 12, Theme.Muted, 1, "center", 60)
	g:text(x + 450, y + 56, "DEATHS", 12, Theme.Muted, 1, "center", 60)
	local at = y + 66
	for place, row in rows do
		local mine = row[1] == online.me
		if mine then
			g:rect(x + 8, at, w - 16, 28, Theme.Accent, 0.2, "round")
		end
		g:text(x + 18, at + 20, tostring(place), 14, Theme.Muted, 1, "left", 30)
		level_chip(g, x + 40, at + 6, online.levels[row[1]] or 1, 1)
		local name = if mine then "You" else (online.names[row[1]] or "?")
		if row[5] then name=(if row[5]==1 then "BLUE   /   " else "RED   /   ")..name end
		g:text(x + 70, at + 20, name, 16, if mine then Theme.Highlight else WHITE, 1, "left", 300, 3)
		g:text(x + 390, at + 20, if online.mode==3 then tostring(row[4] or 0).."s" else tostring(row[2]), 16, WHITE, 1, "center", 60)
		g:text(x + 450, at + 20, tostring(row[3] or 0), 16, C(0.75, 0.78, 0.85), 1, "center", 60)
		at += 30
	end
end

function Hud:draw(delta: number, camera: Camera)
	local g = self.canvas
	if self.hidden then
		return
	end
	g:begin(camera.ViewportSize)
	self.cross:begin(camera.ViewportSize)
	table.clear(self.zones)
	local player = self.weapon.player
	local scoped = not player.dead and not (self.finale and self.finale.active)
	local lensSpec = self.weapon.item and self.weapon:spec()
	drawLens(self,camera.ViewportSize,if scoped then self.weapon.scopeBlend or 0 else 0,LENS_SIZE[lensSpec and lensSpec.zoom or 5] or .887)
	-- идёт финал: на экране только кино
	if self.finale and self.finale.active then
		self.finale:draw(g)
		g:finish()
		self.cross:finish()
		return
	end
	local top = GuiService:GetGuiInset().Y / g.k
	local board = self.board or Input.scores()
	local touch = self:fingers()
	self.vitalX = if touch then 16 else 22
	self.vitalY = if touch then top + 12 else g.h - VITAL_H - 20
	-- ослепление: белое поверх мира, а сам интерфейс поверх белого
	if self.flash then
		if player.dead then
			self.flash:recover()
		end
		local white = self.flash:white()
		if white > 0 then
			g:rect(0, 0, g.w, g.h, C(1, 1, 0.98), white)
 for i=1,6 do
 local theta=os.clock()*2+i*math.pi/3
 local cx,cy=g.w*.5+math.cos(theta)*154,g.h*.5-82+sin(theta)*40
 for j=0,4 do
 local a=theta+j*math.pi*.4
 local b=a+math.pi*.8
 g:line(cx+math.cos(a)*13,cy+sin(a)*13,cx+math.cos(b)*13,cy+sin(b)*13,C(1,.59,.05),white,3)
 end end
		end
	end
	local boost = player.utility.boost
	if boost > 0 and not player.dead then
		vignette(g, C(0.65, 0.2, 1.0), 0.45 * min(boost * 3, 1), 130)
	end
	-- миг укола
	if player.utility:poisoned() and not player.dead then
		local left = player.utility.poisonUntil - os.clock()
		local acid = C(.63,1,.025)
		local intensity = min(1,left*3) * (.8+.2*math.sin(9*left))
		g:rect(0,0,g.w,g.h,acid,.085*intensity)
		for i=1,7 do
			local size = i*g.h*.022
			g:rect(0,0,size,g.h,acid,.058*intensity)
			g:rect(g.w-size,0,size,g.h,acid,.058*intensity)
			g:rect(0,0,g.w,size,acid,.042*intensity)
			g:rect(0,g.h-size,g.w,size,acid,.042*intensity)
		end
		g:rect(g.w/2-164,g.h*.69,328,30,BLACK,.78,"round")
		centered(g,`POISONED  {math.ceil(left)}s   /   SPRINT • STAMINA • GADGETS LOCKED`,g.h*.69+20,12,acid)
	end
	local flashed = player.utility.flashed
	if flashed > 0 and not player.dead then
		g:rect(0, 0, g.w, g.h, C(0.72, 0.25, 1.0), 0.32 * flashed * flashed)
	end

	self:hurt(g, camera)
	if not board and not self.covered then
		self:packWarnings(g,camera)
		if self.ctx and self.ctx.online.deployed then Objective.marker(self.ctx.online,g,camera) end
	end
	self:drawDamage(g, camera)
	if player.dead then
		self:death(g)
		if not player.killCam and player.perks.total > 0 and not Perks.KEEP_AFTER_DEATH then
			centered(g, "Your upgrades are lost. Your skulls are safe", g.h * 0.4 + 72, 18, C(1.0, 0.6, 0.55))
		end
	else
		self.staminaY = 48
		self:crosshair(g, camera, delta)
		self.feedbackY = g.h / 2 + self.staminaY * self.cross.k / g.k + 36
		if not board and not self.covered then self:stamina(self.cross) end
		if player.utility.state ~= "target" and not player.utility:holding() and (player.utility.inject or player.utility.boost>0) and Input.fire() then
			centered(g, "NO SHOOTING WHILE STIMMED",
				self.feedbackY, 14, C(1.0, 0.45, 0.38))
		end
		self:potion_status(g)
		if not board then
			self:rewards(g)
			self:credit_popup(g)
		end
		if not (touch and board) then self:health(g) end
		self:inventory(g)
		self:utility(g)
		self:ammo(g)
	end
	if self.weapon.view_hint > 0 then
		centered(g, if Config.values.aim_view == 1 then "AIM: FIRST PERSON" else "AIM: THIRD PERSON", g.h - 160, 18,
			Theme.Highlight, min(self.weapon.view_hint * 2, 1))
	end
	self:menu_tag(g, top)
	if self:fingers() and not player.dead and not self.covered then
		self.touch:draw(g)
	end
	local scoreBottom = self:score(g, top)
	local bottom, sideWidth = scoreBottom, g.w / 2 - 130
	if not player.dead and not self.covered and not board then
		bottom, sideWidth = self:offer(g, scoreBottom)
	end
	self:killfeed(g, delta, top, sideWidth, board)
	if self.style and not board then
		local t=os.clock()-self.style.at
		local tags=self.style.tags
		local tint=({WALLRIDER=Color3.fromRGB(105,222,215),AIRBORNE=Color3.fromRGB(166,207,255),
			["SLIDE SHOT"]=Theme.Accent,HEADSHOT=Theme.Hot,REVENGE=Theme.Hot,["LAST BREATH"]=Theme.Health})[tags[1]] or WHITE
		if t>1.55 then self.style=nil
		else g:text(g.w*.5-255,g.h*.69-5*min(1,t*5),table.concat(tags,"   ·   ",1,min(3,#tags)),14,tint,
			.94*min(1,t*12,(1.55-t)*3),"center",510,0,Theme.Display,true) end
	end
	self:gain_popups(g, delta, board)
	if board then
		self:scoreboard(g)
		self:experience(g)
		if self.ctx and self.ctx.online then
			self:collected(g, top)
		end
	else
		if not player.dead and self.weapon.view_hint <= 0 and self.note_left <= 0 then
			self:elimination(g)
		end
		-- Уведомления ждут, если из-за перков им пришлось бы закрыть прицел.
		if bottom + 110 < g.h / 2 - 32 then
			self:announcements(g, delta, bottom + 10)
		end
	end
	if Config.values.show_fps then
		self.fps += (1 / max(delta, 1e-4) - self.fps) * min(delta * 4, 1)
		g:text(g.w - (if self:fingers() then 318 else 190), top + 32, ("%d FPS"):format(floor(self.fps + 0.5)), 14, WHITE, 0.9, "left", 120, 4)
	end
	if self.note_left > 0 then
		self.note_left -= delta
		centered(g, self.note, g.h - (if self:fingers() then 164 else 130), 18, WHITE, min(self.note_left * 2, 1))
	end
	g:finish()
	self.cross:finish()
end

return Hud
