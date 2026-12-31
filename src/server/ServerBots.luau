-- Боты в красном живут на сервере, чтобы все видели одних и тех же: стоят и стреляют перед собой
local StarterPlayer = game:GetService("StarterPlayer")
local client = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("SkullDM")
local Mathx = require(client:WaitForChild("Mathx"))
local Rules = require(client:WaitForChild("Rules"))

local V = Vector3.new
local randf_range, randi_range, rotY = Mathx.randf_range, Mathx.randi_range, Mathx.rotY

local BURST_MIN, BURST_MAX = 3, 5
local FIRE_DELAY = 0.14
local PAUSE_MIN, PAUSE_MAX = 1.1, 2.2
local DAMAGE = 8
local SPEED = 55.0
local RANGE = 70.0
local SPREAD = math.rad(1.2)
local GRACE = 2.0
local NOTICE = 45.0 -- боты молчат, пока рядом никого нет
local SAFE_LANE = 2.5
local MUZZLE = V(0.29, 0.46, -1.0)

local Bots = {}
Bots.__index = Bots

-- насколько отвернуть бота, чтобы он не расстреливал точку появления
local function turnAway(pos: Vector3, forward: Vector3, spawn: Vector3): number
	local away = Mathx.flat(spawn - pos)
	local along = away:Dot(forward)
	if along <= 0 or (away - forward * along).Magnitude > SAFE_LANE then
		return 0
	end
	return math.atan2(3.7, along) * (if forward:Cross(away).Y <= 0 then 1 else -1)
end

function Bots.new(match, spawns, spawn: Vector3)
	local self = setmetatable({ match = match, list = {}, bullets = {}, fire = true }, Bots)
	for i, cf in (if Rules.BOTS then spawns else {}) do
		local basis = cf.Rotation
		local yaw = math.atan2(basis.ZVector.X, basis.ZVector.Z) + math.pi + turnAway(cf.Position, basis.ZVector, spawn)
		local bot = match:add_actor(-1000 - i, "bot", "Bot " .. i)
		bot.pos = cf.Position + V(0, 0.05, 0)
		bot.yaw, bot.model_yaw = yaw, yaw
		bot.alive, bot.deployed = true, true
		bot.burst, bot.wait, bot.grace = 0, randf_range(0, PAUSE_MAX), GRACE
		table.insert(self.list, bot)
	end
	return self
end

function Bots:revive(bot)
	bot.launchBody=nil
	bot.alive = true
	bot.hp, bot.shield = Rules.MAX_HP, Rules.MAX_SHIELD
	bot.wait = randf_range(PAUSE_MIN, PAUSE_MAX)
	bot.burst = 0
end

-- Кратчайшее расстояние между двумя отрезками: доля пути по первому и само расстояние
local function segments(p1: Vector3, q1: Vector3, p2: Vector3, q2: Vector3): number
	local d1, d2, r = q1 - p1, q2 - p2, p1 - p2
	local a, e, f = d1:Dot(d1), d2:Dot(d2), d2:Dot(r)
	local s, t = 0, 0
	if a > 1e-9 then
		local c = d1:Dot(r)
		if e <= 1e-9 then
			s = math.clamp(-c / a, 0, 1)
		else
			local b = d1:Dot(d2)
			local denom = a * e - b * b
			if denom > 1e-9 then
				s = math.clamp((b * f - c * e) / denom, 0, 1)
			end
			t = (b * s + f) / e
			if t < 0 then
				t, s = 0, math.clamp(-c / a, 0, 1)
			elseif t > 1 then
				t, s = 1, math.clamp((b - c) / a, 0, 1)
			end
		end
	elseif e > 1e-9 then
		t = math.clamp(f / e, 0, 1)
	end
	return ((p1 + d1 * s) - (p2 + d2 * t)).Magnitude
end

-- хитбокс пули шире игрока: засчитываем только то, что прошло по телу
local function throughBody(pos: Vector3, from: Vector3, direction: Vector3): boolean
	local away = Vector2.new(pos.X - from.X, pos.Z - from.Z)
	local along = Vector2.new(direction.X, direction.Z).Unit
	return math.abs(away:Cross(along)) < 0.3
end

function Bots:shoot(bot)
	local root = CFrame.new(bot.pos) * rotY(bot.yaw)
	local from = root:PointToWorldSpace(MUZZLE)
	local direction = (root.LookVector + root.RightVector * randf_range(-SPREAD, SPREAD)
		+ root.UpVector * randf_range(-SPREAD, SPREAD) * 0.6).Unit
	table.insert(self.bullets, { at = from, origin = from, direction = direction, life = RANGE, bot = bot, passed = {} })
	self.match.send.all("shot", bot.id, "bot", { from, direction })
end

function Bots:move_bullets(delta: number)
	local match = self.match
	for i = #self.bullets, 1, -1 do
		local bullet = self.bullets[i]
		local from = bullet.at
		local step = math.min(SPEED * delta, bullet.life)
		local to = from + bullet.direction * step
		local wall = match.world:raycast(from, to)
		local stop = if wall then wall.position else to
		local gone = wall ~= nil
		for _, actor in match.actors do
			if not actor.alive or actor == bullet.bot or bullet.passed[actor] then
				continue
			end
			local center = actor.pos
			local half = V(0, 0.55, 0)
			if segments(from, stop, center - half, center + half) < 0.4 then
				if throughBody(actor.pos, from, bullet.direction) then
					-- боты друг друга не ранят, пуля просто застревает
					if actor.kind == "player" then
						match:damage(actor, DAMAGE, bullet.bot, bullet.origin)
					end
					gone = true
					break
				end
				bullet.passed[actor] = true
			end
		end
		bullet.at = to
		bullet.life -= step
		if gone or bullet.life <= 0 then
			table.remove(self.bullets, i)
		end
	end
end

function Bots:step(delta: number)
	self:move_bullets(delta)
	for _, bot in self.list do
		if not bot.alive then
			bot.dead_left -= delta
			if bot.dead_left <= 0 then
				self:revive(bot)
			end
			continue
		end
		local body=bot.launchBody
		if body then
			body.time+=delta
			body.vel-=V(0,25*delta,0)
			self.match.world:move(body,delta)
			bot.pos=body.pos
			if body.on_floor then
				bot.launchBody=nil
			elseif body.time>3 or body.pos.Y<body.start.Y-20 then
				bot.pos,bot.launchBody=body.start,nil
			end
		end
		local near = false
		for _, actor in self.match.actors do
			if actor.kind == "player" and actor.alive and (actor.pos - bot.pos).Magnitude < NOTICE then
				near = true
				break
			end
		end
		if not near or not self.fire then
			bot.grace = GRACE
			bot.burst = 0
			continue
		end
		if bot.grace > 0 then
			bot.grace -= delta
			continue
		end
		bot.wait -= delta
		if bot.wait > 0 then
			continue
		end
		if bot.burst <= 0 then
			bot.burst = randi_range(BURST_MIN, BURST_MAX)
		end
		self:shoot(bot)
		bot.burst -= 1
		bot.wait = if bot.burst > 0 then FIRE_DELAY else randf_range(PAUSE_MIN, PAUSE_MAX)
	end
end

return Bots
