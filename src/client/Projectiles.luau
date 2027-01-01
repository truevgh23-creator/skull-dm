-- Летящие снаряды: ракеты, гранаты, стрелы и болты. Свои считаются здесь и сообщают о попадании,
-- чужие только рисуются: куда они прилетели, говорит сервер
local Mathx = require(script.Parent.Mathx)
local Node = require(script.Parent.Node)
local Arsenal = require(script.Parent.Arsenal)
local Audio = require(script.Parent.Audio)
local Sounds = require(script.Parent.Sounds)
local Fx = require(script.Parent.Fx)

local V = Vector3.new
local C = Color3.new
local box = Node.box
local rotZ = Mathx.rotZ

local STUCK_LIFE = 4.0 -- сколько стрела торчит из стены
local ORPHAN = 0.6 -- чужой взрывной снаряд ждёт слова сервера, потом рвётся сам

local Projectiles = {}
Projectiles.__index = Projectiles

local MODELS = {}

local function neon(node, size, at, color)
	local block = box(node, size, at, color, "glass")
	block.material = Enum.Material.Neon
	return block
end

-- модель смотрит по -Z: туда и летит
function MODELS.rpg(node)
	box(node, V(0.055, 0.055, 0.2), V(0, 0, 0.06), C(0.15, 0.16, 0.17))
	box(node, V(0.11, 0.11, 0.15), V(0, 0, -0.1), C(0.38, 0.46, 0.22))
	box(node, V(0.1, 0.1, 0.148), V(0, 0, -0.1), C(0.38, 0.46, 0.22)).cf *= rotZ(0.785)
	box(node, V(0.122, 0.122, 0.022), V(0, 0, -0.13), C(0.85, 0.12, 0.1))
	box(node, V(0.07, 0.07, 0.08), V(0, 0, -0.21), C(0.38, 0.46, 0.22))
	for _, a in { 0, math.pi / 2 } do
		box(node, V(0.008, 0.13, 0.07), V(0, 0, 0.15), C(0.2, 0.22, 0.2)).cf *= rotZ(a)
	end
	neon(node, V(0.07, 0.07, 0.09), V(0, 0, 0.21), C(1.0, 0.75, 0.2))
	neon(node, V(0.035, 0.035, 0.22), V(0, 0, 0.33), C(1.0, 0.45, 0.05))
end

function MODELS.launcher(node)
	box(node, V(0.1, 0.1, 0.14), Vector3.zero, C(0.24, 0.3, 0.2))
	box(node, V(0.098, 0.098, 0.138), Vector3.zero, C(0.24, 0.3, 0.2)).cf *= rotZ(0.785)
	box(node, V(0.11, 0.11, 0.025), Vector3.zero, C(0.95, 0.68, 0.15))
	neon(node, V(0.035, 0.035, 0.03), V(0, 0, 0.085), C(1.0, 0.15, 0.1))
end

local function shaft(node,length,tint)
 -- Local origin is the point of the arrow.
 box(node,V(.029,.029,length),V(0,0,length/2+.065),C(.87,.86,.75))
 box(node,V(.036,.036,.13),V(0,0,.136),C(.13,.16,.21))
 for i=1,4 do
  local span=.018*i
  box(node,V(span,span,.024),V(0,0,.021*i),C(.34,.4,.46)).cf*=rotZ(.785)
 end
 neon(node,V(.04,.04,.027),V(0,0,.103),tint)
 for j=0,2 do
  local a=j*2.0944
  for i=1,3 do
   local r=.015+i*.007
   local f=box(node,V(.012,r*2,.043),V(-math.sin(a)*r,math.cos(a)*r,length-.114+i*.042),tint)
   f.cf*=rotZ(a)
  end
 end
 neon(node,V(.039,.039,.058),V(0,0,length+.055),tint)
end
function MODELS.bow(node)
 shaft(node,.665,C(1,.36,.065))
end
function MODELS.crossbow(node)
 shaft(node,.444,C(.13,.85,1))
end
local function ribbon(projectile)
 local shaftPart=projectile.node.children[1].part
 local bow=projectile.kind=="bow"
 local z=shaftPart.Size.Z*.48
 local a,b=Instance.new("Attachment"),Instance.new("Attachment")
 a.Position=V(0,.115,z) b.Position=V(0,-.115,z)
 a.Parent=shaftPart b.Parent=shaftPart
 local trail=Instance.new("Trail")
 trail.Attachment0=a trail.Attachment1=b
 trail.FaceCamera=true trail.LightEmission=.7 trail.MinLength=.025
 trail.Lifetime=if bow then .16 else .12
 trail.MaxLength=if bow then 23 else 17
 trail.Color=ColorSequence.new(C(1,.98,.85),if bow then C(1,.33,.06) else C(.1,.77,1))
 trail.WidthScale=NumberSequence.new(1,0)
 trail.Transparency=NumberSequence.new(.13,1)
 if projectile.kind=="rpg" then
  trail.Lifetime=.32 trail.MaxLength=40
  trail.Color=ColorSequence.new(C(1,.62,.18),C(.65,.68,.73))
  trail.WidthScale=NumberSequence.new(1.2,3.8)
  trail.Transparency=NumberSequence.new(.08,1)
  trail.LightEmission=.25
 end
 trail.Parent=shaftPart
 projectile.ribbon=trail
end
-- others: чужие бойцы (для попаданий своих снарядов), player: свой персонаж (для тряски)
function Projectiles.new(world, folder: Instance, others)
	local self = setmetatable({
		world = world, folder = folder, others = others, list = {}, next_id = 0, done = {},
		on_impact = nil, on_blast = nil,
	}, Projectiles)
	self.boom_sounds = { Sounds.explosion(), Sounds.explosion() }
	self.boom_audio = Audio.player(self.boom_sounds[1], 2, "Weapon", 4)
	self.bounce_audio = Audio.player(Sounds.bounce(), -10, "Weapon", 4)
	self.stick_audio = Audio.player(Sounds.arrow_hit(), -8, "Weapon", 4)
	return self
end

local function remove(projectile)
	projectile.node:destroy()
	projectile.holder:Destroy()
end

function Projectiles:clear()
	for _, projectile in self.list do
		remove(projectile)
	end
	table.clear(self.list)
	table.clear(self.done)
end

-- Выпустить снаряд. own: свой. Отдаёт его номер
function Projectiles:fire(kind: string, origin: Vector3, velocity: Vector3, owner: number?, pid: number?)
	local spec = Arsenal.GUNS[kind]
	if not spec or spec.fire ~= "projectile" or not MODELS[kind] then
		return nil
	end
	local own = owner == nil
	if own then
		self.next_id += 1
		pid = self.next_id
	end
	local node = Node.new()
	MODELS[kind](node)
	local holder = Instance.new("Model")
	holder.Name = "Projectile"
	holder.Parent = self.folder
	local projectile = {
		kind = kind, spec = spec, origin = origin, pos = origin, vel = velocity, age = 0, own = own, owner = owner, pid = pid,
		node = node, holder = holder, speed = velocity.Magnitude, spin = 0, smoke = 0,
	}
	table.insert(self.list, projectile)
	self:draw(projectile)
 if spec.drag or projectile.kind=="rpg" then ribbon(projectile) end
 return pid
end

function Projectiles:draw(projectile)
	local way = projectile.vel
	local at = CFrame.new(projectile.pos)
	if projectile.kind == "launcher" then
		at *= CFrame.Angles(projectile.spin, projectile.spin * 0.6, 0)
	elseif way.Magnitude > 0.01 then
		local up = if math.abs(way.Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
		at = CFrame.lookAt(projectile.pos, projectile.pos + way.Unit, up)
	end
	projectile.node:render(at, projectile.holder)
end

function Projectiles:explode(at: Vector3, radius: number, own: boolean?)
	Fx.explosion(at, radius)
	self.boom_audio.stream = Mathx.pick(self.boom_sounds)
	self.boom_audio.pitch_scale = Mathx.randf_range(0.85, 1.1)
	self.boom_audio:play(at, 16, 4, 180)
	if self.on_blast then
		self.on_blast(at, radius, own == true)
	end
end

local function stick(self, projectile, point: Vector3)
	projectile.stuck = STUCK_LIFE
	-- наконечник уходит в стену, хвост торчит
	if projectile.ribbon then projectile.ribbon.Enabled=false end
 projectile.pos=point+projectile.vel.Unit*.054
	self:draw(projectile)
	self.stick_audio.pitch_scale = Mathx.randf_range(0.9, 1.15)
	self.stick_audio:play(point, 6, -4, 45)
end

-- Попадание своего снаряда: в бойца, в стену или по времени
local function impact(self, projectile, point: Vector3, hit, normal: Vector3?)
	local spec = projectile.spec
	local explosive = spec.radius ~= nil
	if explosive then
		self:explode(point, spec.radius, true)
	end
	if self.on_impact then
		local crate = hit and hit.box and hit.box.crate
		local actor = hit and hit.bot
		self.on_impact(projectile, point, actor, if actor then hit.zone else nil, crate, normal)
	end
end

-- Один кусок пути. Отдаёт true, если снаряд кончился
local function advance(self, projectile, delta: number): boolean
	local spec = projectile.spec
	local from = projectile.pos
	local to
 if spec.drag then
  -- Integrate linear drag and gravity over the same swept segment used for hits.
  to,projectile.vel=Arsenal.arrowStep(from,projectile.vel,spec,delta)
 else
  projectile.vel-=V(0,(spec.gravity or 0)*delta,0)
  to=from+projectile.vel*delta
 end
	local wall = self.world:raycast(from, to)
	local actor = if projectile.own then self.others:ray(from, to, if wall then wall.distance else nil) else nil
	if actor and (not wall or actor.distance < wall.distance) then
		projectile.pos = actor.position
		impact(self, projectile, actor.position, actor, actor.normal)
		return true
	end
	if not wall then
		projectile.pos = to
		return false
	end
	if spec.bounce then
		-- граната отскакивает, теряя скорость
		local normal = wall.normal
		local along = projectile.vel - normal * projectile.vel:Dot(normal)
		local back = -projectile.vel:Dot(normal)
		projectile.vel = along * 0.72 + normal * back * 0.45
		projectile.pos = wall.position + normal * 0.07
		if back > 2.5 then
			self.bounce_audio.pitch_scale = Mathx.randf_range(0.85, 1.2)
			self.bounce_audio:play(wall.position, 6, -4, 50)
		end
		return false
	end
	projectile.pos = wall.position
	if spec.radius then
		if projectile.own then
			impact(self, projectile, wall.position - projectile.vel.Unit * 0.12, wall, wall.normal)
		else
			projectile.orphan = ORPHAN
			projectile.node.visible = false
			self:draw(projectile)
			return false
		end
		return true
	end
	if projectile.own then
		impact(self, projectile, wall.position, wall, wall.normal)
	end
	stick(self, projectile, wall.position)
	return false
end

function Projectiles:step(delta: number)
	for i = #self.list, 1, -1 do
		local projectile = self.list[i]
		local gone = false
		if projectile.stuck then
			projectile.stuck -= delta
			gone = projectile.stuck <= 0
		elseif projectile.orphan then
			projectile.orphan -= delta
			if projectile.orphan <= 0 then
				self:explode(projectile.pos, projectile.spec.radius)
				gone = true
			end
		else
			local steps = math.clamp(math.ceil(projectile.vel.Magnitude * delta / 0.6), 1, 8)
			for _ = 1, steps do
				if advance(self, projectile, delta / steps) then
					gone = true
					break
				end
				if projectile.stuck or projectile.orphan then
					break
				end
			end
			projectile.age += delta
			if not gone and not projectile.stuck and not projectile.orphan then
				if projectile.age >= (projectile.spec.life or 4) then
					if projectile.own then
						impact(self, projectile, projectile.pos, nil, nil)
					elseif projectile.spec.radius then
						projectile.orphan = ORPHAN
					end
					gone = projectile.orphan == nil
				else
					projectile.spin += delta * 9
					if projectile.kind == "rpg" then
						projectile.smoke -= delta
						if projectile.smoke <= 0 then
							projectile.smoke = 0.03
							Fx.smoke(projectile.pos - projectile.vel.Unit * 0.5, -projectile.vel.Unit * 0.3)
						end
					end
					self:draw(projectile)
				end
			end
		end
		if gone then
			remove(projectile)
			table.remove(self.list, i)
		end
	end
end

-- Сервер: чужой снаряд долетел. Взрыв ровно там, где он его посчитал
function Projectiles:boom(owner: number, pid: number, kind: string, point: Vector3, hit_actor: boolean)
	local spec = Arsenal.GUNS[kind]
	if not spec or spec.fire ~= "projectile" then
		return
	end
	for i = #self.list, 1, -1 do
		local projectile = self.list[i]
		if not projectile.own and projectile.owner == owner and projectile.pid == pid then
			if spec.radius or hit_actor then
				remove(projectile)
				table.remove(self.list, i)
			end
			break
		end
	end
	if spec.radius then
		self:explode(point, spec.radius)
	end
end

return Projectiles
