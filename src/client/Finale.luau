local Theme=require(script.Parent.Theme)
-- Финал матча: кто-то набрал тридцать убийств. Все в матче видят одно и то же: победитель
-- поднимает красный череп, сжимает его в кулаке, наливается силой и бьёт кулаком в землю,
-- от удара разлетается весь город. Карта двигается только у себя на экране и потом
-- встаёт на место, поэтому сервер и физика об этом не знают
local Mathx = require(script.Parent.Mathx)
local Config = require(script.Parent.Config)
local Node = require(script.Parent.Node)
local Guns = require(script.Parent.Guns)
local Stickman = require(script.Parent.Stickman)
local Skins = require(script.Parent.Skins)
local Skulls = require(script.Parent.Skulls)
local Rules = require(script.Parent.Rules)
local Audio = require(script.Parent.Audio)
local Sounds = require(script.Parent.Sounds)
local Fx = require(script.Parent.Fx)
local Stage=require(script.Parent.StageFX)
local Catalog=require(script.Parent.VictoryCatalog)
local Shots=require(script.Parent.VictoryShots)
local Ascension=require(script.Parent.PetalAscension)

local S = Mathx.S
local V = Vector3.new
local C = Color3.new
local sin, cos, min, max, floor, ceil, sqrt, clamp = math.sin, math.cos, math.min, math.max, math.floor,
	math.ceil, math.sqrt, math.clamp
local PI, TAU = math.pi, math.pi * 2
local lerp, smoothstep = Mathx.lerp, Mathx.smoothstep
local rand = Mathx.randf_range
local rotX, rotY = Mathx.rotX, Mathx.rotY

local RED = Skulls.RED
local DARK = C(0.28, 0.0, 0.01)
local HOT = C(1.0, 0.45, 0.2)

-- по секундам катсцены
local T = { hold = 1.5, squeeze = 2.3, crush = 3.05, charged = 3.45, windup = 5.45, top = 5.8, slam = 6.1,
	rise = 8.3, out = 9.8, stop = 10.6 }
local WAVE = 46.0 -- скорость взрывной волны, м/с
local GRAVITY = 17.0
local GROUND = -0.95 -- пол в координатах персонажа
local BODY = 0.95

-- сцена на открытом месте перед монументом, победитель лицом к камере (+Z)
local STAGE = V(0, 0, 14)
local FACE = PI

local DEFAULT_RIGHT, DEFAULT_LEFT = V(0.14, -0.96, 0.09), V(-0.28, -0.65, 0.12)

local Finale = {}
Finale.__index = Finale
Finale.TIMES = T
Finale.STAGE = STAGE

-- ctx: map, world, others, skulls (папка), hud
function Finale.new(ctx)
	local self = setmetatable({ ctx = ctx, active = false, t = 0, name = "", mine = false, white = 0, shake = 0 }, Finale)
	local function voice(part: number, volume: number)
		return Audio.player(Sounds.finale(part), volume, "Hits", 2)
	end
	self.sounds = { sting = voice(1, -3), crush = voice(2, 0), riser = voice(3, -4), slam = voice(4, 2), boom = voice(5, 0) }
	return self
end

local function part_in(folder: Instance, color: Color3, neon: boolean?, shape: string?): BasePart
	local part = Instance.new("Part")
	if shape then
		part.Shape = Enum.PartType[shape]
	end
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Color = color
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Transparency = 1
	part.Parent = folder
	return part
end

-- Победитель --------------------------------------------------------------

function Finale:build_actor(skin: number, wear)
	local model = Stickman.new()
	model.idle_stance = false
	model.carry = 1
	Skins.dress(model, {}, skin, 1, wear)
	local look = Skins.look(skin, wear)
	local hand = look.gloves or look.skin or Stickman.SKIN
	self.model = model
	self.hands = {}
	for i = 1, 2 do
		self.hands[i] = Node.box(model.upper, V(0.11, 0.11, 0.11), Vector3.zero, hand, "cloth")
	end
	-- глаза загораются, когда череп раздавлен
	self.eyes = {}
	for _, side in { -1, 1 } do
		local eye = Node.box(model.head, V(0.055, 0.026, 0.012), V(0.052 * side, 0.146, -0.138), RED, "fx")
		eye.material = Enum.Material.Neon
		eye.visible = false
		table.insert(self.eyes, eye)
	end
	local skull = Skulls.build()
	self.skull = skull
 local holder=Instance.new("Model")
 holder.Name="HeldSkull"
 holder.Parent=self.folder
 self.held={holder=holder,line=Skulls.outline(holder)}
 self.held.core,self.held.circles,self.held.lamp=Skulls.glow(holder,.56/1.15)
 Skulls.pulse(self.held,Vector3.zero,0,0)
	self.cracks = {}
	for i, line in { { -0.06, 0.16, 0.6 }, { 0.05, 0.1, -0.8 }, { 0.0, 0.2, 0.15 }, { -0.1, 0.02, -0.4 }, { 0.11, 0.0, 0.9 }, { 0.02, -0.1, -0.2 } } do
		local crack = Node.box(skull, V(0.016, 0.11, 0.016), V(line[1], line[2], -0.19), C(1.0, 0.5, 0.35))
		crack.material = Enum.Material.Neon
		crack.cf = crack.cf * CFrame.Angles(0, 0, line[3])
		crack.visible = false
		self.cracks[i] = crack
	end
end

local function stand()
	return { lift = 0, hip = 0.05, shift = 0, lean = 0, twist = 0, head = 0, look = 0, pump = 1,
		rh = V(0.33, -0.09, -0.03), lh = V(-0.33, -0.09, -0.03), rp = DEFAULT_RIGHT, lp = DEFAULT_LEFT,
		lf = V(-0.16, GROUND, -0.05), rf = V(0.16, GROUND, 0.05) }
end

local function with(base, change)
	local out = table.clone(base)
	for k, v in change do
		out[k] = v
	end
	return out
end

local STAND = stand()
-- череп держит сбоку от лица, чтобы видно было и его, и глаза
local HOLD = with(STAND, { rh = V(0.4, 0.34, -0.32), rp = V(0.8, -0.65, 0.15), lh = V(-0.35, -0.05, -0.08), head = -0.1,
	look = -0.42 })
local CLENCH = with(HOLD, { rh = V(0.4, 0.44, -0.28), lh = V(-0.3, 0.06, -0.16), head = 0.02, lean = 0.05, look = -0.2 })
local CHARGE = with(STAND, { look = 0, hip = -0.08, lean = -0.13, head = 0.42, pump = 1.14, rh = V(0.45, 0.1, -0.16),
	lh = V(-0.45, 0.1, -0.16), rp = V(1, -0.15, 0.4), lp = V(-1, -0.15, 0.4), lf = V(-0.36, GROUND, -0.02),
	rf = V(0.36, GROUND, 0.08) })
local WINDUP = with(CHARGE, { lift = 0.66, hip = 0.02, lean = -0.2, head = -0.15, rh = V(0.3, 0.98, 0.12),
	rp = V(1, 0.1, 0.35), lh = V(-0.2, 0.36, -0.44), lp = V(-0.6, -0.8, 0), lf = V(-0.2, GROUND + 0.42, -0.2),
	rf = V(0.2, GROUND + 0.3, 0.3) })
local SLAM = with(CHARGE, { lift = 0, hip = -0.6, shift = 0.06, lean = 1.02, head = 0.66, twist = -0.1,
	rh = V(0.1, -0.2, -0.3), rp = V(1, -0.2, 0.3), lh = V(-0.5, 0.3, 0.24), lp = V(-0.4, 0, 1),
	lf = V(-0.27, GROUND, -0.38), rf = V(0.19, GROUND + 0.1, 0.62), rk = V(0.16, GROUND + 0.09, 0.14) })
local RISE = with(STAND, { head = 0.2, pump = 1.14, lean = -0.08, rh = V(0.52, 0.05, -0.07), lh = V(-0.52, 0.05, -0.07),
	rp = V(0.7, -0.6, 0.4), lp = V(-0.7, -0.6, 0.4), lf = V(-0.3, GROUND, -0.02), rf = V(0.3, GROUND, 0.06) })

-- куда бьёт кулак: точка на земле перед победителем
local FIST = V(0.1, GROUND + 0.07, -0.6)

local KEYS = {
	{ 0, STAND }, { 0.55, STAND }, { T.hold, HOLD }, { T.squeeze, HOLD }, { T.crush, CLENCH }, { T.crush + 0.04, CLENCH },
	{ T.charged, CHARGE }, { T.windup, CHARGE }, { T.top, WINDUP }, { T.slam - 0.14, WINDUP }, { T.slam, SLAM },
	{ T.rise, SLAM }, { T.rise + 0.8, RISE }, { T.stop + 1, RISE },
}

local function mix(a, b, k: number)
	local out = {}
	for key, value in a do
		local other = b[key]
		if other == nil then
			out[key] = value
		elseif type(value) == "number" then
			out[key] = value + (other - value) * k
		else
			out[key] = value:Lerp(other, k)
		end
	end
	-- колено на земле есть не во всех позах: появляется в конце перехода
	if b.rk and not a.rk and k > 0.6 then
		out.rk = b.rk
	end
	return out
end

local function pose_at(t: number)
	for i = 2, #KEYS do
		if t <= KEYS[i][1] then
			local from, to = KEYS[i - 1], KEYS[i]
			local k = smoothstep(from[1], to[1], t)
			-- удар не плавный: разгоняется до самой земли
			if to[2] == SLAM then
				k = clamp((t - from[1]) / (to[1] - from[1]), 0, 1) ^ 2.2
			end
			return mix(from[2], to[2], k)
		end
	end
	return KEYS[#KEYS][2]
end

function Finale:pose(delta: number, override)
	local model, t = self.model, if override then 0 else self.t
	local p = override or pose_at(t)
	local grow = if override then 1 else 1 + 0.1 * smoothstep(T.crush, T.charged + 0.4, t)
	model.carry = 1
	model:animate(delta, Vector3.zero, 0)
	-- дрожь от переполняющей силы
	local charged = if not override and t > T.crush and t < T.windup then 1 else 0
	local shiver = V(sin(t * 71) * 0.006, sin(t * 93) * 0.004, 0) * charged
	local squeeze = if override then 0 else smoothstep(T.squeeze, T.crush, t) * (if t < T.crush then 1 else 0)
	shiver += V(sin(t * 97) * 0.012, sin(t * 121) * 0.01, 0) * squeeze

	local upper = CFrame.new(V(0, p.hip, p.shift) + shiver) * rotY(p.twist) * rotX(-p.lean)
	model.upper.cf = upper
	model.head.cf = CFrame.new(0, 0.525, 0) * rotY(p.look) * rotX(p.head)
	model.chest.cf = CFrame.identity
	model.waist.cf = CFrame.identity
	model.chest.scale = model.chest.scale * V(p.pump, lerp(1, p.pump, 0.4), p.pump)

	local rh = p.rh
	if not override and t >= T.slam then
		-- кулак стоит на земле, пока он не начнёт вставать
		rh = upper:PointToObjectSpace(FIST):Lerp(p.rh, smoothstep(T.rise, T.rise + 0.5, t))
	elseif not override and t > T.slam - 0.14 and t < T.slam then
		rh = rh:Lerp(upper:PointToObjectSpace(FIST), ((t - T.slam + 0.14) / 0.14) ^ 2)
	end
	rh += V(sin(t * 83) * 0.012, sin(t * 101) * 0.012, 0) * squeeze
	model:reach_arm(1, p.lh, p.lp)
	model:reach_arm(2, rh, p.rp)
	-- раскрытая ладонь под черепом, потом кулак
	local open = override~=nil or t < T.crush - 0.25
	local palm = self.hands[2]
	palm.size = if open then V(0.12, 0.045, 0.13) else V(0.135, 0.135, 0.135)
	palm.cf = CFrame.new(rh)
	self.hands[1].size = V(0.115, 0.115, 0.115)
	self.hands[1].cf = CFrame.new(p.lh)
	model:pose_leg(1, V(-0.112, p.hip, p.shift), p.lf, p.lk)
	model:pose_leg(2, V(0.112, p.hip, p.shift), p.rf, p.rk)

	-- плащи и хвосты развеваются от ауры
	if t > T.crush then
		model.motion.lift = 0.42 + sin(t * 11) * 0.1
		model.motion.sway = sin(t * 7) * 0.14
		model:animate_fx(0)
	end
	for _, eye in self.eyes do
		eye.visible = not override and t >= T.crush
	end

	model.root.scale = V(grow, grow, grow)
	local root = CFrame.new(self.stage + (p.offset or Vector3.zero) + V(0, BODY * grow + p.lift, 0)) * rotY(FACE+(p.yaw or 0))
	self.root_cf = root
	model.root:render(root, self.actor_folder)
	self.hand_at = model.upper:world(root) * rh
	return root, rh
end

-- Череп в руке ------------------------------------------------------------

function Finale:pose_skull()
	local t = self.t
	local skull = self.skull
	if t >= T.crush then
		if skull.visible then
			skull.visible = false
			skull:render(CFrame.identity,self.held.holder)
   self.held.line.Enabled=false
   Skulls.pulse(self.held,self.hand_at,t,0)
		end
		return
	end
	local appear = smoothstep(0.55, 1.0, t)
	skull.visible = appear > 0.01
	local squeeze = smoothstep(T.squeeze, T.crush, t)
	local k = 0.56 * appear
	skull.scale = V(k * (1 - 0.3 * squeeze), k * (1 - 0.08 * squeeze), k * (1 - 0.22 * squeeze))
	for i, crack in self.cracks do
		crack.visible = squeeze > i * 0.13
	end
	local jitter = V(sin(t * 113), sin(t * 89), 0) * 0.012 * squeeze
	local at = self.hand_at + V(0, 0.15 - 0.07 * squeeze, 0) + jitter
	self.skull_at = at
 self.held.line.Enabled=skull.visible
 Skulls.pulse(self.held,at,t,appear)
	skull:render(CFrame.new(at) * rotY(FACE + sin(t * 1.7) * 0.1) * CFrame.Angles(0, 0, sin(t * 67) * 0.1 * squeeze),
		self.held.holder)
end

function Finale:crush()
	local at=(self.skull_at or self.hand_at)-self.stage
	local fx=self.vfx
	fx:burst("glint",at,1,.75,.22,0,HOT,RED)
	fx:burst("halo",at,2,1.05,.32,0,HOT,RED)
	fx:burst("mist",at,5,.45,.82,.62,DARK,C(.06,.018,.025))
	fx:burst("cinder",at,26,.1,.59,3.8,C(1,.84,.55),RED,nil,nil,V(0,-4,0))
	fx:light(at,RED,2.1,1.6,.47)
	-- The released energy travels down the champion's arm into the ground.
	for i=1,3 do
		local a=i*TAU/3
		fx:trail(function(k)
			local angle=a+4.6*k
			local r=.48*sin(PI*k)+.21*k
			return at:Lerp(V(0,.09,0),k)+V(r*cos(angle),0,r*sin(angle))
		end,.042,HOT,RED,.48,.13)
	end
	self.shake=.42
	self.white=.17
	self.sounds.crush:play()
	self.sounds.riser:play()
end

function Finale:build_aura()
	local line=Instance.new("Highlight")
	line.FillColor=RED
	line.OutlineColor=RED
	line.FillTransparency=1
	line.OutlineTransparency=1
	line.DepthMode=Enum.HighlightDepthMode.Occluded
	line.Adornee=self.actor_folder
	line.Parent=self.folder
	self.outline=line
end

function Finale:step_aura()
	local t,fx=self.t,self.vfx
	local power=smoothstep(T.crush,T.charged+.6,t)*(1-smoothstep(T.out-.4,T.stop,t))
	self.outline.OutlineTransparency=1-power*.65
	self.outline.FillTransparency=1-power*.12
	if t>=T.squeeze and t<T.crush and t>=self.spark_left then
		self.spark_left=t+.13
		local p=self.skull_at-self.stage
		fx:burst("spark",p,3,.055,.24,.28,HOT,RED)
		fx:burst("whorl",p,1,.39,.33,0,HOT,RED)
	elseif power>.1 and t>=self.spark_left then
		self.spark_left=t+(if t<T.slam then .15 else .31)
		local a=t*4.4
		local point=V(cos(a)*.56,.09,sin(a)*.56)
		fx:burst("cinder",point,5,.117,.76,3.2,HOT,RED,Vector3.yAxis,22)
		fx:burst("fire",point,2,.52,.59,1.45,RED,DARK,Vector3.yAxis,20)
		if t<T.windup then
			fx:trail(function(k)
				local r=.88-.42*k
				return V(cos(a+k*2.7)*r,k*1.52+.08,sin(a+k*2.7)*r)
			end,.044,HOT,RED,.52,.17)
		end
	end
	if not self.winding and t>=T.windup and t<T.slam then
		self.winding=true
		local palm=fx:point(self.hand_at-self.stage)
		local emitter=Instance.new("PointLight")
		emitter.Range=2.4*S
		emitter.Color=HOT
		emitter.Shadows=false
		emitter.Parent=palm
		fx:animate(T.slam-t,function(k)
			palm.Position=(self.hand_at-self.stage)*S
			emitter.Brightness=1.45*k
		end)
		fx:expire(palm,T.slam-t+.01)
	end
end

-- Город -------------------------------------------------------------------

-- Что полетит. Пол режется на плиты, высокие стены на ярусы; под ногами победителя
-- остаётся пятачок
function Finale:prepare_map()
	local pieces, chunks = {}, {}
	local holder = Instance.new("Folder")
	holder.Name = "Debris"
	holder.Parent = self.folder
	self.debris_folder = holder
	local stage = self.stage
	local function fly(part, home: CFrame, at: Vector3, size: Vector3, chunk: boolean?, slab: boolean?)
		local flat = V(at.X - stage.X, 0, at.Z - stage.Z)
		local far = flat.Magnitude
		local away = if far > 0.1 then flat / far else V(1, 0, 0)
		local heavy = clamp(3.0 / max(size.X, size.Y, size.Z), 0.4, 1)
		local velocity = away * rand(5, 17) * heavy + V(rand(-2, 2), rand(5, 21) * heavy + 2, rand(-2, 2))
		local turn = 6 * heavy
		local delay = far / WAVE
		-- земля не взлетает, а проваливается в пустоту, оставляя победителю островок
		if slab then
			velocity = away * rand(1, 6) + V(0, if far < 16 then rand(-3, 2) else rand(0, 9), 0)
			turn = 1.6
		end
		-- вплотную к нему всё стоит, пока камера не отъехала: удар видно целиком
		if far < 9 then
			delay += 0.42
		end
		table.insert(pieces, {
			part = part, home = home, at = at, velocity = velocity, delay = delay,
			spin = V(rand(-turn, turn), rand(-turn, turn), rand(-turn, turn)), chunk = chunk,
		})
	end
	local candidates={}
 for _,part in self.mapModel:GetDescendants() do
  if part:IsA("BasePart") and part.Transparency<.99 then
   local d=part.Position/S-stage
   local priority=d.X*d.X+d.Z*d.Z
   if (self.bloom or self.compact) and priority>54*54 then continue end
   table.insert(candidates,{part,priority})
  end
 end
 if self.bloom or self.compact then table.sort(candidates,function(a,b) return a[2]<b[2] end) end
 for _,candidate in candidates do
  local part=candidate[1]
		if (self.bloom or self.compact) and #pieces>=1350 then break end
		local size = part.Size / S
		local home = part.CFrame
		local at = home.Position / S
		local flat = V(at.X - stage.X, 0, at.Z - stage.Z).Magnitude
		if (self.bloom or self.compact) and (max(size.X,size.Z)>85
   or (flat>25 and size.Magnitude<1.6)) then continue end
  local slab = size.Y <= 2 and size.X * size.Z > 300
  if (self.bloom or self.compact) and flat<4.8 and math.abs(at.Y+size.Y*.5-stage.Y)<.85 then
   if size.X>7 or size.Z>7 then slab=true else continue end
  end
		local tower = size.Y > 11 and (size.X > 3 or size.Z > 3)
		if slab or tower then
			local nx = ceil(size.X / (if slab then 7 else 16))
			local ny = if slab then 1 else ceil(size.Y / 6)
			local nz = ceil(size.Z / (if slab then 7 else 16))
			local cell = V(size.X / nx, size.Y / ny, size.Z / nz)
			for ix = 1, nx do
				for iy = 1, ny do
					for iz = 1, nz do
						local offset = V((ix - 0.5) * cell.X - size.X / 2, (iy - 0.5) * cell.Y - size.Y / 2,
							(iz - 0.5) * cell.Z - size.Z / 2)
						local cf = home * CFrame.new(offset * S)
						local where = cf.Position / S
						local piece = part_in(holder, part.Color, false)
						piece.Material = part.Material or piece.Material
						piece.Size = cell * S
						piece.CFrame = cf
						local near = slab and V(where.X - stage.X, 0, where.Z - stage.Z).Magnitude < 4.5
						table.insert(chunks, piece)
						if not near then
							fly(piece, cf, where, cell, true, slab)
						end
					end
				end
			end
			table.insert(chunks, part)
		elseif not (flat < 2.6 and at.Y + size.Y / 2 < stage.Y + 0.12) then
			fly(part, home, at, size)
		end
	end
	self.pieces, self.chunks = pieces, chunks
end

-- В миг удара большие куски меняются на свои плиты
function Finale:break_slabs()
	for _, part in self.chunks do
		if part.Parent == self.debris_folder then
			part.Transparency = 0
		else
			part.LocalTransparencyModifier = 1
		end
	end
end

local moving, frames = {}, {}

function Finale:step_map()
	local since = self.t - T.slam
	if since < 0 then
		return
	end
	-- Hold the lifted slabs in the air as the skull forms, then catch up
	-- with the original simulation. This clock never runs backwards.
	if self.bloom then
		since -= .88 * clamp(since-.81,0,.91) * (1-smoothstep(1.72,2.67,since))
	end
	table.clear(moving)
	table.clear(frames)
	for _, p in self.pieces do
		local age = since - p.delay
		if age <= 0 or p.gone then
			continue
		end
		local at = p.at + p.velocity * age + V(0, -0.5 * GRAVITY * age * age, 0)
		if at.Y < self.stage.Y-22 then
			p.gone = true
			p.part.LocalTransparencyModifier = 1
			continue
		end
		local rot = CFrame.Angles(p.spin.X * age, p.spin.Y * age, p.spin.Z * age)
		table.insert(moving, p.part)
		table.insert(frames, rot * p.home.Rotation + at * S)
	end
	if #moving > 0 then
		workspace:BulkMoveTo(moving, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Finale:restore_map()
	if not self.pieces then
		return
	end
	table.clear(moving)
	table.clear(frames)
	for _, p in self.pieces do
		if not p.chunk then
			p.part.LocalTransparencyModifier = 0
			table.insert(moving, p.part)
			table.insert(frames, p.home)
		end
	end
	if #moving > 0 then
		workspace:BulkMoveTo(moving, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	for _, part in self.chunks do
		if part.Parent ~= self.debris_folder then
			part.LocalTransparencyModifier = 0
		end
	end
	self.pieces, self.chunks = nil, nil
end

-- Взрывы ------------------------------------------------------------------

function Finale:slam()
	local fx=self.vfx
	local hit=self.hand_at-self.stage
	local at=V(hit.X,.09,hit.Z)
	self.shake=.95
	self.white=.29
	self.sounds.slam:play()
	self.sounds.boom:play()
	self:break_slabs()
	fx:light(at,HOT,6,3,.48)
	fx:burst("halo",at,3,7.2,.53,0,HOT,RED)
	fx:burst("cinder",at,38,.22,.89,10,HOT,RED,Vector3.yAxis,87,V(0,-9,0))
	fx:burst("haze",at,4,1.44,.36,.83,HOT,DARK)
	for i=1,7 do
		local a=i*TAU/7
		local dir=V(cos(a),0,sin(a))
		local tip=at+dir*(2.5+.6*sin(i*4.5))
		fx:bolt(at,tip,.046,RED,i*1.2,.37)
		fx:burst("mist",tip,4,1.3,1.08,1.8,C(.59,.35,.29),DARK,dir,40,V(0,.65,0))
		if self.bloom then
			fx:burst("petal",tip,6,.22,1.73,5.6,C(1,.88,.72),C(.88,.16,.28),dir+V(0,.75,0),39,V(0,-4.7,0))
		end
	end
	-- Pick real impact sites in successive distance bands. The underlying map
	-- and its hitboxes are untouched. A missed probe cannot explode in midair.
	for i=1,15 do
		local a=2.39996*i
		local dir=V(cos(a),0,sin(a))
		local radius=7+2.25*i
		local p=self.stage+dir*radius
		local surface=self.ctx.world:raycast(p+V(0,12,0),p-V(0,9,0))
		if not surface then continue end
		local base=surface.position-self.stage+V(0,.15,0)
		fx:animate(radius/WAVE+(if radius<10 then .42 else 0)+.032*i,function(k)
			if k<1 then return end
			fx:burst("haze",base,3,4.2,.7,1.1,HOT,DARK)
			fx:burst("mist",base,6,3.8,1.85,3.9,C(.5,.36,.34),C(.11,.08,.105),Vector3.yAxis,38)
			fx:burst("cinder",base,12,.48,.95,10,HOT,RED,Vector3.yAxis,49,V(0,-7,0))
			if i%3==1 then
				fx:bolt(base+V(0,9+i%4,0)-dir*2,base,.17,RED,i,.51)
				fx:light(base,RED,7,1.8,.4)
			end
		end)
	end
end

-- Камера ------------------------------------------------------------------

-- The skull crushed in the winner's hand reforms from the five petal
-- streams over the plaza. Everything below lives only inside this scene.
local crown=V(0,6.45,-9)
local blossom=C(1,.49,.59)
local ivory=C(1,.92,.72)
function Finale:rupture(eye)
	local age,fx=self.t-T.slam,self.vfx
	if age<.51 then return end
	if not self.echo then
		self.echo=Skulls.build()
		for i=1,5 do
			local angle=i*TAU/5+.35
			local dir=V(cos(angle),0,sin(angle))
			local src=V(0,.1,-5)+dir*(9+i%3)
			local dest=crown+dir*1.6
			fx:trail(function(k)
				local a=angle+k*3.35
				return src:Lerp(dest,k)+V(cos(a)*4,3.8+.45*i,sin(a)*4)*sin(k*PI)
			end,.24,ivory,if i%2==0 then RED else blossom,.78+i*.037,.32)
			fx:burst("petal",src,9,.31,1.52,6,ivory,blossom,Vector3.yAxis,28)
		end
		fx:burst("whorl",crown-V(0,0,2.5),2,11,1.55,0,blossom,RED)
	end
	local open=smoothstep(.86,1.61,age)
	local release=smoothstep(2.23,2.62,age)
	local at=crown+V(0,-3*(1-open)+.35*sin(age*4),0)
	local pos=self.stage+at
	local face=CFrame.lookAt(pos,eye)*rotX(.35*(1-open))
	local scale=2+13*open+6*release
	if age>=.86 and age<2.62 then
		self.echoAt=pos
		self.echo.scale=Vector3.one*scale
		self.echo.viewFade=1-smoothstep(.86,1.24,age)*(1-release)
		self.echo:render(face,self.folder)
	elseif self.echoAt then
		self.echoAt=nil
		self.echo:destroy()
	end
	if age>=1.48 and not self.ignited then
		self.ignited=true
		for _,side in {-1,1} do
			local socket=at+face:VectorToWorldSpace(V(.082*side,.028,-.2)*scale)
			fx:burst("star",socket,2,2.35,.48,0,ivory,RED)
			fx:burst("glint",socket,1,3.8,.7,0,RED,RED)
			local endAt=V(10*side,.4,-4)
			fx:bolt(socket,endAt,.095,RED,3.7*side,.36)
			fx:burst("petal",endAt,17,.42,1.7,9,blossom,RED,Vector3.yAxis,34,V(0,-5,0))
		end
		fx:light(at+V(0,0,4),RED,10,2.1,.68)
	end
	if age>=2.23 and not self.scattered then
		self.scattered=true
		self.shake=.44
		fx:burst("halo",at,2,19,.61,0,ivory,blossom)
		fx:burst("haze",at,3,7,.45,.5,HOT,RED)
		fx:burst("petal",at,64,.55,1.88,14,ivory,blossom,Vector3.yAxis,147,V(0,-8,0))
		fx:burst("cinder",at,28,.54,.88,21,HOT,RED)
		for _,side in {-1,1} do
			fx:trail(function(k)
				return at:Lerp(V(0,1.8,0),k)+V(side*7*sin(k*PI),2*sin(k*TAU),2*sin(k*PI))
			end,.2,ivory,RED,.77,.24)
		end
	end
end

function Finale:view(): (Vector3, Vector3, number)
	local t, P = self.t, self.stage
	local head_up = self.hand_at or (P + V(0, 1.4, 0))
	if t < T.squeeze then
		local k = smoothstep(0, T.squeeze, t)
		return P + V(-1.5, 1.35, 3.3):Lerp(V(-0.75, 1.55, 2.15), k), P + V(0, 1.12, 0):Lerp(V(-0.16, 1.36, 0.15), k), 48
	elseif t < T.crush + 0.12 then
		-- крупно кулак с черепом
		local k = smoothstep(T.squeeze, T.crush, t)
		local at = (head_up + V(0, 0.08, 0)):Lerp(P + V(0, 1.55, 0), 0.34)
		return at + V(-0.3 + 0.06 * k, 0.05, 1.45 - 0.25 * k), at, 40
	elseif t < T.windup then
		-- снизу вокруг: он растёт над камерой
		local k = smoothstep(T.crush, T.windup, t)
		local a, r = lerp(-0.75, 0.5, k), lerp(2.55, 3.3, k)
		return P + V(sin(a) * r, lerp(0.3, 0.55, k), cos(a) * r), P + V(0, lerp(1.2, 1.28, k), 0), lerp(54, 63, k)
	elseif t < T.slam - 0.02 then
		local up = pose_at(t).lift
		return P + V(3.0, 0.7, 2.0), P + V(0, 1.3 + up * 0.75, 0), 57
	elseif t < T.slam + 0.42 then
		return P + V(-1.6, 0.4, 2.25), P + V(0, 0.55, 0.45), 62
	end
	-- отъезд: весь город разлетается вокруг него, а в конце наезд обратно на победителя
	local k = smoothstep(T.slam + 0.42, T.rise, t)
	local back = smoothstep(T.rise + 0.1, T.out - 0.1, t)
	if self.compact then
		local move=smoothstep(T.slam+.42,T.slam+1.87,t)
		local eye=P+V(-1.6,.4,2.25):Lerp(V(1.7,3.8,4.6),move)
		local target=P+V(0,.55,.45):Lerp(V(0,1.3,0),move)
		return eye:Lerp(P+V(-.9,.55,3.1),back),target,62+10*move-22*back
	end
	if self.bloom then
		local move=smoothstep(T.slam+.42,T.slam+1.87,t)
		local arc=sin(PI*move)
		local eye=P+V(-1.6,.4,2.25):Lerp(V(5.5,8,15.5),move)+V(-4,1.4,0)*arc
		local target=P+V(0,.55,.45):Lerp(V(0,3.55,-5.7),move)
		return eye:Lerp(P+V(-.9,.55,3.1),back),target:Lerp(P+V(0,1.3,0),back),lerp(62-9*move,49,back)
	end
	local eye=P+V(1.4,2.4,6):Lerp(V(8,21,33),k)
	local target=P+V(0,.9,0):Lerp(V(0,1.2,-4),k)
	return eye:Lerp(P + V(-0.9, 0.55, 3.1), back), target:Lerp(P + V(0, 1.3, 0), back), lerp(lerp(62, 72, k), 52, back)
end

-- Жизнь катсцены ----------------------------------------------------------

-- The podium is an isolated local set, in game metres like the combat rig.
local center=V(0,810,0)
local lanes={0,-1,1}
function Finale:standings(dt)
 local size=workspace.CurrentCamera.ViewportSize
 local aspect=size.X/max(1,size.Y)
 local height=max(3.55,3.8/max(.1,aspect))
 local spread=height*aspect*.28
 if not self.winners then
  self:restore_map()
  self.folder.Parent=nil
  Fx.clear()
  self.winners={}
  local set=Instance.new("Model")
  set.Name="Match Podium" set.Parent=workspace self.set=set
  local function panel(p,s,c,glow)
   local part=part_in(set,c,glow)
   part.CFrame=CFrame.new((center+p)*S) part.Size=s*S part.Transparency=0
   return part
  end
  panel(V(0,1,-2),V(80,30,.1),C(.047,.054,.084))
  panel(V(0,-.18,0),V(80,.3,12),C(.09,.095,.135))
  for rank,row in self.podium do
   local m=Stickman.new()
   m.idle_stance=false m.carry=1
   Skins.dress(m,{},row.skin,1,row.wear)
   local hands={}
   if rank>1 then
    for i,side in {-1,1} do
     local point=if rank==2 then V(-side*.10,.27+(i-1)*.09,-.25)
      elseif i==2 then V(.19,.62,-.13) else V(-.30,-.12,-.1)
     local hand=Node.box(m.upper,V(.11,.13,.11),point,m.handColor or Stickman.SKIN,"hand")
     hands[i]=point
    end
   end
   local col=if rank==1 then Theme.Accent elseif rank==2 then C(.66,.8,.93) else C(.9,.48,.29)
   local base=panel(Vector3.zero,V(if rank==1 then .32 else .18,1.1,1.1),C(.13,.15,.19))
   local rim=panel(Vector3.zero,V(.027,1.13,1.13),col,true)
   base.Shape=Enum.PartType.Cylinder rim.Shape=Enum.PartType.Cylinder
   self.winners[rank]={rig=m,hands=hands,base=base,rim=rim}
  end
 end
 for rank,w in self.winners do
  local m=w.rig
  local x=spread*lanes[rank]
  local foot=center+V(x,if rank==1 then .29 else .15,0)
  w.base.CFrame=CFrame.new((foot-V(0,if rank==1 then .16 else .09,0))*S)*CFrame.Angles(0,0,PI/2)
  w.rim.CFrame=CFrame.new((foot-V(0,.035,0))*S)*CFrame.Angles(0,0,PI/2)
  m:animate(dt,Vector3.zero,0)
  if rank==1 then m:hands_on_hips()
  else
   for i,hand in w.hands do m:reach_arm(i,hand,V(if i==1 then -1 else 1,-.38,.05),1) end
  end
  m.root:render(CFrame.new(foot+V(0,BODY,0))*rotY(PI-lanes[rank]*.32),self.set)
 end
 return CFrame.new(center+V(0,1.06,height/(2*math.tan(math.rad(18))))),36
end

-- F4 uses the same scene and HUD as a real match. These rows never enter
-- scores, player state or networking, even when testing alone in Studio.
function Finale:startDemo(kind,name,skin,wear,room,scene,restore)
	local rows={
		{name=name,skin=skin,wear=wear,k=Rules.FINALE_KILLS,d=6,a=9},
		{name="Rook",skin=2,wear={},k=24,d=8,a=5},
		{name="Echo",skin=3,wear={},k=19,d=11,a=7},
	}
	local demo={restore=restore}
	local actor=rows[1]
	if kind=="death" then
		actor=rows[2]
		demo.cam={name=actor.name,gun="rifle",recap={meters=18,dealt=163,hp=37,k=actor.k,d=actor.d,a=actor.a}}
	end
	self:start(actor.name,true,actor.skin,actor.wear,rows,kind=="victory",room,scene,true,demo)
end

local function location(world,room)
	if not room then return STAGE end
	if room.stage then return room.stage end
	if room.lobby then return V(0,room.y+4,room.lobby.Z) end
	-- Imported arenas have several floor levels. Find a flat set with camera clearance.
	for _,spot in room.spawns do
		local clear=true
		for _,x in {-1.9,0,1.9} do
			for _,z in {0,2,4.6} do
				local p=spot+V(x,0,z)
				local floorHit=world:raycast(p,p-V(0,1.4,0))
				if not floorHit or math.abs(floorHit.position.Y-spot.Y+1.05)>.18 or not world:fits(p+V(0,1,0),3.9,.85) then
					clear=false break
				end
			end
			if not clear then break end
		end
		if clear then return spot-V(0,1.05,0) end
	end
	return room.spawns[1]-V(0,1.05,0)
end

function Finale:start(name: string, mine: boolean, skin: number, wear,podium,cinematic,room,scene,preview,demo)
	if self.active then
		self:stop()
	end
	self.active = true
	self.demo=demo
	if demo then demo.duration=if demo.cam then Rules.RESPAWN_TIME else Rules.FINALE_TIME end
	self.preview=preview==true
	self.t, self.white, self.shake, self.name, self.mine = 0, 0, 0, name, mine
	self.spark_left,self.winding=0,false
	self.crushed, self.slammed = false, false
	self.bloom=room~=nil and room.lobby~=nil
 self.compact=room~=nil and not self.bloom
 self.scene=Catalog.valid(scene)
 self.mapModel=if room then room.model else self.ctx.map
 self.podium=podium or {}
 if #self.podium==0 then self.podium={{name=name,skin=skin,wear=wear,k=Rules.FINALE_KILLS,d=0,a=0}} end
 self.resultsAt=if cinematic==false then 0 else T.stop
 self.stage=location(self.ctx.world,room)
 local down=self.ctx.world:raycast(self.stage+V(0,if room then .9 else 12,0),self.stage-V(0,3,0))
 if down then self.stage=V(self.stage.X,down.position.Y,self.stage.Z) end
 local folder = Instance.new("Model")
	folder.Name = "Finale"
	folder.Parent = workspace
	self.folder = folder
	local actor_folder = Instance.new("Model")
	actor_folder.Name = "Winner"
	actor_folder.Parent = folder
	self.actor_folder = actor_folder
	Fx.clear()
	self.ctx.others:set_hidden(true)
	local skulls = self.ctx.skulls
	if skulls then
		self.skulls_parent = skulls.Parent
		skulls.Parent = nil
	end
	if demo and demo.cam then
		local model=Stickman.new()
		self.model=model
		model.idle_stance=false
		local hands=Skins.dress(model,{},skin,1,wear)
		demo.gun=Guns.rifle(model.upper,hands)
		Guns.attach(demo.gun,"rifle",{})
		Skins.paint(demo.gun.node,1)
	else
		self:build_actor(skin,wear)
	end
	if cinematic~=false then self.vfx=Stage.new(folder,self.stage) end
	if cinematic~=false and self.scene>=3 then
  self.shot=Shots.new(self,self.scene)
 elseif cinematic~=false and self.scene==2 then
  self.garden=Ascension.new()
 elseif cinematic~=false then
  self:build_aura()
  self:prepare_map()
 end
	Config.locked = true
	self.ctx.hud:set_visible(true)
	if cinematic~=false then self.sounds.sting:play() end
end

function Finale:stop()
	if not self.active then
		return
	end
	self.active = false
 self.garden,self.vfx,self.outline,self.shot=nil,nil,nil,nil
 self.preview=false
 for _,voice in self.sounds do voice:stop() end
 if self.winners then
  for _,w in self.winners do w.rig.root:destroy() end
  self.set:Destroy()
  self.winners,self.set=nil,nil
 end
 self:restore_map()
	self.model.root:destroy()
	if self.echo and self.echoAt then self.echo:destroy() end
	self.echo,self.echoAt,self.ignited,self.scattered=nil,nil,nil,nil
	if self.skull then self.skull:destroy() end
	self.folder:Destroy()
 self.held=nil
	self.folder, self.actor_folder, self.model, self.skull = nil, nil, nil, nil
	Fx.clear()
	self.ctx.others:set_hidden(false)
	if self.ctx.skulls then
		self.ctx.skulls.Parent = self.skulls_parent
	end
	Config.locked = false
	local demo=self.demo
	self.demo=nil
	if demo then demo.restore() end
end

function Finale:demoCamera(delta)
	local model,gun=self.model,self.demo.gun
	model:animate(delta,Vector3.zero,0)
	gun.node.cf=CFrame.new(Guns.REST.rifle)*rotX(-.09+sin(self.t*3)*.016)
	model:hold(gun.node,gun.left_rest or Guns.LEFT_HAND,gun.right_rest or Guns.RIGHT_HAND)
	local target=self.stage+V(0,BODY,0)
	model.root:render(CFrame.new(target)*rotY(PI-.32),self.actor_folder)
	local k=smoothstep(0,2,self.t)
	local eye=target+V(1.05-.68*k,.48,3.8-.56*k)
	return CFrame.lookAt(eye,target+V(0,.14,0)),44
end

-- Кадр катсцены: камера в метрах и угол обзора
function Finale:step(delta: number): (CFrame, number)
	self.t += delta
	local t = self.t
	Config.locked = true
	if self.demo and self.demo.cam then return self:demoCamera(delta) end
	if t>=self.resultsAt then
  local cf,fov=self:standings(delta)
  if t>self.resultsAt+7 then self:stop() end
  return cf,fov
 end
 self.shake *= math.exp(-4.5 * delta)
	self.white *= math.exp(-6 * delta)
	self.vfx:step(t)
	if self.shot then return Shots.frame(self,delta,stand()) end
	if self.garden then return Ascension.frame(self,delta) end
	self:pose(delta)
	self:pose_skull()
	if not self.crushed and t >= T.crush then
		self.crushed = true
		self:crush()
	end
 if not self.slammed and t >= T.slam then
		self.slammed = true
		self:slam()
	end
	local eye, target, fov = self:view()
	if self.bloom and self.slammed then self:rupture(eye) end
	-- пока бушует сила и рвётся город, камеру потряхивает
	local rumble = smoothstep(T.crush, T.windup, t) * 0.12 * (if t < T.slam then 1 else 0)
		+ (if t > T.slam then 0.3 * (1 - smoothstep(T.slam, T.out, t)) else 0)
	local amount = (self.shake + rumble) * 0.09 * min((eye - target).Magnitude / 3, 4)
	local offset = V(sin(t * 61) + sin(t * 37), sin(t * 53) + sin(t * 43), sin(t * 47)) * amount * 0.5
	local view = CFrame.lookAt(eye + offset, target + offset * 0.6)
	self:step_aura()
	self:step_map()
	return view, fov
end

-- Надписи поверх: чёрные поля, имя победителя и вспышки
function Finale:draw(g)
	local t = self.t
	if self.demo and self.demo.cam then
		self.ctx.hud:death(g,self.demo.cam,Rules.RESPAWN_TIME-t)
		return
	end
	local shortPreview=self.preview and not self.demo
	if t>=self.resultsAt then
  local fade=smoothstep(0,.28,t-self.resultsAt)
  local white=C(1,1,1)
  g:text(0,g.h*.115,"MATCH LEADERS",32,white,fade,"center",g.w,3,Theme.Display)
  for rank,row in self.podium do
   local w=g.w*.27
   local x=(.5+.28*lanes[rank])*g.w-w*.5
   local label=if row.team and row.team==self.podium[1].team then "TEAM WIN" elseif rank==1 then "01   /   WINNER" else "0"..rank
   g:text(x,g.h*.835,label,17,Theme.Accent,fade,"center",w,2,Theme.Display)
   g:text(x,g.h*.88,row.name,math.min(26,math.floor(w/math.max(1,#row.name)*1.32)),white,fade,"center",w,2,Theme.Display)
   g:text(x,g.h*.93,if row.hold then `{row.hold}s   /   {row.k} K` else string.format("%d K    %d D    %d A",row.k,row.d,row.a),18,white,fade,"center",w,2)
  end
  return
 end
 local bar = g.h * 0.09 * smoothstep(0, 0.4, t)
	local black = C(0, 0, 0)
	if not self.shot and not self.garden and t > T.crush and t < T.slam then
		local k = smoothstep(T.crush, T.charged + 0.4, t)
		for _, side in { "left", "right", "bottom", "top" } do
			g:edge(side, 120, C(0.75, 0.0, 0.02), 0.29 * k)
		end
	end
	if self.white > 0.01 then
		g:rect(0, 0, g.w, g.h, C(1.0, 0.9, 0.86), min(self.white, 1))
	end
	g:rect(0, 0, g.w, bar, black, 1)
	g:rect(0, g.h - bar, g.w, bar, black, 1)
	local head = smoothstep(0.2, 0.55, t) * (1 - smoothstep(T.slam - 0.25, T.slam, t))
	if head > 0.01 and not shortPreview then
		local pop = floor(26 * (1 - smoothstep(0.2, 0.5, t)))
		local win=self.podium[1]
		local result=if win.team then (if win.team==1 then "BLUE WINS" else "RED WINS") elseif win.duel then `1V1   /   {Rules.DUEL_KILLS} KILLS` elseif win.hold then "CROWN   /   60s" else `{Rules.FINALE_KILLS} KILLS`
		g:text(0, bar + 62, result, 54 + pop, RED, head, "center", g.w, 7)
		g:text(0, bar + 92, if win.team then (if self.mine then "YOUR TEAM WON" else "TEAM DEFEAT") elseif self.mine then "YOU ENDED THE MATCH" else `{self.name} IS UNSTOPPABLE`, 22, C(1, 1, 1),
			head, "center", g.w, 7)
	end
	local name = if shortPreview then Catalog.list[self.scene][1] elseif self.mine then "YOU" else self.name
	g:text(0, g.h - bar * 0.5 + 9, name, 26, C(1, 1, 1), smoothstep(0.3, 0.7, t), "center", g.w, 5)
	local out = smoothstep(T.out, T.stop - 0.25, t)
	if out > 0.001 then
		g:rect(0, 0, g.w, g.h, black, out)
		if shortPreview then return end
		for _,p in Theme.Skull do g:rect(g.w/2+3*p[1],g.h/2-88+3*p[2],3*p[3],3*p[4],p[5],out) end
 g:text(0,g.h/2+44,"NEXT  /  MATCH LEADERS",18,Theme.Accent,out,"center",g.w,0,Theme.Display)
 g:text(0, g.h / 2 + 4, if self.mine then "VICTORY" else self.name.." WINS", 46, C(1, 1, 1), smoothstep(T.out + 0.3, T.stop - 0.15, t), "center", g.w, 7)
		

	end
end

return Finale
