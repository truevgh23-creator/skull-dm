-- Скольжение по стене рукой и толчок от неё (wall.gd)
local Mathx = require(script.Parent.Mathx)
local Perks = require(script.Parent.Perks)
local Input = require(script.Parent.Input)
local Audio = require(script.Parent.Audio)
local Sounds = require(script.Parent.Sounds)
local Fx = require(script.Parent.Fx)

local V = Vector3.new
local UP = V(0, 1, 0)
local DOWN = V(0, -1, 0)

local REACH = 0.63
local ENTRY_SPEED = 5.0
local MIN_SPEED = 9.0
local MAX_SPEED = 17.0
local DECAY = 0.6 -- как быстро тает разгон на стене, м/с за секунду
local CARRY = 12.5 -- быстрее этого не разгоняемся
local TIME = 1.4
local GRAVITY = 5.0
local JUMP_OUT = 5.6
local JUMP_UP = 4.0
local CORNER_REACH = 1.05
local COYOTE = 0.15

local Wall = {}
Wall.__index = Wall

function Wall.new(player)
	return setmetatable({
		player = player, riding = false, flight = false, action = "", blend = 0, side = -1, gap = 0.45,
		normal = Vector3.zero, tangent = Vector3.zero, speed = 0, time = 0, coyote = 0,
		wall = nil, used_wall = nil, used_normal = Vector3.zero, emit = 0, sparking = false,
		scrape = Audio.player(Sounds.wall_scrape(), -19, "Moves"),
		kick = Audio.player(Sounds.kickoff(), -12, "Moves"),
		glow = Fx.lamp(1.6, Color3.new(1, 0.6, 0.2)),
	}, Wall)
end

function Wall:busy(): boolean
	return self.riding or self.flight or self.action ~= ""
end

function Wall:ray(from: Vector3, toward: Vector3, length: number)
	return self.player.world:raycast(from, from + toward * length)
end

function Wall:read(hit)
	self.normal = Mathx.normalized(V(hit.normal.X, 0, hit.normal.Z))
	self.gap = (self.player.body.pos - hit.position):Dot(self.normal)
end

function Wall:update(delta: number, direction: Vector3)
	self.coyote -= delta
	local player = self.player
	if not self.riding then
		self:try_grab(direction)
		return
	end
	self.time += delta
	local pos = player.body.pos
	local hit = self:ray(pos, -self.normal, math.min(self.gap + 0.35, CORNER_REACH))
	-- Probe around a convex corner and anticipate the next facet on a concave run.
	local ahead = self:ray(pos, self.tangent, 0.68)
	if ahead and ahead.normal:Dot(self.normal) > 0.35 and math.abs(ahead.normal.Y) < 0.15 then
		hit = ahead
	elseif not hit then
		hit = self:ray(pos, (-self.normal - self.tangent * 0.6).Unit, CORNER_REACH)
	end
	if hit and (math.abs(hit.normal.Y) > 0.15 or hit.normal:Dot(self.normal) < 0.35) then hit = nil end
	local real = player.body.real
	-- Оцениваем клавиши в системе отсчёта захвата. Поворот камеры и изгиб
	-- стены не должны превращать удержание W в команду оттолкнуться.
	local steer = Mathx.rotY(self.grabYaw-player.yaw):VectorToWorldSpace(direction)
	local outward = steer:Dot(self.grabNormal)
	local holding = steer:Dot(self.grabTangent) > .25 and outward < .24
	if outward >= .24 then
		local body = player.body
		body.vel += self.normal * math.max(0, 4 * outward - body.vel:Dot(self.normal))
		player.air_speed = self.speed
	end
	self.pressure = math.clamp(-outward, 0, 1)
	if not hit or player.body.on_floor or self.time > TIME * player.perks:more("wall", Perks.STEP.wall) or not holding or Input.held("back")
		or (self.time > 0.15 and Vector2.new(real.X, real.Z).Magnitude < 4) then
		self:release()
		return
	end
	self.wall = hit.box
	self:read(hit)
	local along = Mathx.normalized(self.tangent - self.normal * self.tangent:Dot(self.normal))
	self.tangent = self.tangent:Lerp(along, 1 - math.exp(-28 * delta)).Unit
end

function Wall:move(delta: number)
	local player = self.player
	self.speed = Mathx.move_toward(self.speed, MIN_SPEED * player.perks:more("wall", 0.1), DECAY * delta)
	local body = player.body
	local pull = math.clamp((self.gap - .42) * 5, -.8, .12 + (self.pressure or 0) * 1.15)
	local vertical = math.max(body.vel.Y - GRAVITY * delta, -4)
	body.vel = self.tangent * self.speed - self.normal * pull + UP * vertical
end

function Wall:can_jump(): boolean
	return self.riding or self.coyote > 0
end

-- Aim the kick with yaw, always leaving enough clearance from the wall.
function Wall:jump()
	if self.riding then
		self:release()
	end
	self.coyote = 0
	self.flight = true
	self.action = ""
	local view = Mathx.rotY(self.player.yaw).LookVector
	local away = math.max(0, view:Dot(self.normal))
	local along = self.speed * (0.41 + 0.51 * view:Dot(self.tangent))
	local out = self.normal * (JUMP_OUT + away * 2.4) + self.tangent * along
	-- Ограничение относится к добавке от толчка, а не к разгону на стене.
	local pace = math.max(self.speed,Mathx.flat(self.player.body.vel).Magnitude)
	out = out.Unit * math.clamp(out.Magnitude,pace,math.max(CARRY,pace))
	self.player.body.vel = out + UP * (JUMP_UP + math.max(0, math.sin(self.player.pitch)) * 1.6)
 self.wind=.28 self.windAt=self.player.body.pos
	self.player.air_speed = out.Magnitude
	self.player.jumpLimit = nil
	self.player.jumps_used = 1
	self.kick.pitch_scale = Mathx.randf_range(0.93, 1.07)
	self.kick:play()
end

function Wall:crouch_press(): boolean
	if not self:busy() then
		return false
	end
	if self.riding then
		self:release()
	end
	if self.action == "" then
		self.action = "slide"
		self.coyote = 0
		self.player.jumps_used = self.player:max_jumps()
	end
	return true
end

function Wall:air_jumped()
	if self.flight then
		self.flight = false
		self.action = "jump"
	end
end

-- Коснулись пола. true: пора начинать отложенный подкат
function Wall:landed(): boolean
	local slide = self.action == "slide"
	if self.riding then
		self:release()
	end
	self.flight = false
	self.action = ""
	self.coyote = 0
	self.used_wall = nil
	return slide
end

function Wall:release()
	self.riding = false
	self.flight = true
	self.coyote = COYOTE
	self.used_wall = self.wall
	self.used_normal = self.normal
	self.sparking = false
	self.scrape:stop()
end

function Wall:try_grab(direction: Vector3)
	local player = self.player
	local body = player.body
	if self.action == "slide" or body.on_floor or player.sliding or player.crouching or body.vel.Y > 4.5 then
		return
	end
	local flat = V(body.vel.X, 0, body.vel.Z)
	if flat.Magnitude < ENTRY_SPEED or direction == Vector3.zero or direction:Dot(flat.Unit) < 0.3 then
		return
	end
	if self:ray(body.pos, DOWN, 1.35) then
		return
	end
	local forward = flat.Unit
	local right = forward:Cross(UP)
	for _, s in { -1, 1 } do
		local toward = right * s
		local low = self:ray(body.pos, toward, REACH)
		if not low or not self:ray(body.pos + V(0, 0.5, 0), toward, REACH) then
			continue
		end
		local face = low.normal
		if direction:Dot(face) > .08 or math.abs(face.Y) > 0.15 or math.abs(face:Dot(forward)) > 0.82 then
			continue
		end
		if self.used_wall and face:Dot(self.used_normal) > 0.9 and (low.box == self.used_wall or self.coyote > 0) then
			continue
		end
		self.pressure = math.max(0, -direction:Dot(face))
		self.riding = true
		self.flight = false
		self.action = ""
		self.side = s
		self.wall = low.box
		self:read(low)
		self.tangent = Mathx.normalized(forward - self.normal * forward:Dot(self.normal))
		self.grabYaw,self.grabNormal,self.grabTangent = player.yaw,self.normal,self.tangent
		player.jumpLimit = nil
		local boost = player.perks:more("wall", 0.1)
		self.speed = math.clamp(flat.Magnitude, MIN_SPEED * boost, MAX_SPEED * boost)
		self.time = 0
		body.vel = V(body.vel.X, math.clamp(body.vel.Y, -1, 2), body.vel.Z)
		player.jumps_used = 1
		self.sparking = true
		self.scrape:play()
		return
	end
end

-- Искры и свет у руки, плавный переход в позу
function Wall:effects(delta: number)
 if (self.wind or 0)>0 then
  self.wind-=delta
  local p=self.player.body.pos
  if (p-self.windAt).Magnitude>.14 then
   local dir=self.player.body.vel:Cross(Vector3.yAxis)
   if dir.Magnitude>.01 then
    for _,k in {-1,1} do
     local side=dir.Unit*.27*k+Vector3.new(0,-.45,0)
     Fx.streak(self.windAt+side,p+side,Color3.fromRGB(190,230,252),.021,.17)
    end
   end
   self.windAt=p
  end
 end
	self.blend = Mathx.move_toward(self.blend, if self.riding then 1 else 0, delta * 9)
	if not self.riding then
		self.glow(nil, 0)
		return
	end
	local model = self.player.model
	local at = self.player:model_world():PointToWorldSpace(model:wall_point(self.side, self.gap)) + self.normal * 0.03
	self.glow(at + self.normal * 0.12, Mathx.randf_range(0.5, 1.3))
	if not self.sparking then
		return
	end
	local aim = Mathx.normalized(-self.tangent + self.normal * 0.35 + UP * 0.2)
	self.emit += delta * 34 / 0.3
	while self.emit >= 1 do
		self.emit -= 1
		local scatter = V(Mathx.randf_range(-1, 1), Mathx.randf_range(-1, 1), Mathx.randf_range(-1, 1)) * 0.45
		Fx.bit({
			pos = at, vel = Mathx.normalized(aim + scatter) * Mathx.randf_range(2, 6), gravity = V(0, -14, 0),
			size = V(0.014, 0.11, 0.014), life = 0.3 * Mathx.randf_range(0.3, 1), shrink = true, align = true,
			colors = { Color3.new(1, 0.97, 0.75), Color3.new(1, 0.65, 0.15), Color3.new(0.9, 0.2, 0.05) },
		})
	end
end

return Wall
