local Impulse=require(script.Parent.Impulse)
local Arena=require(script.Parent.Arena)
-- Световые гранаты: полёт с отскоками, вспышка и ослепление. Траектория считается
-- одинаково у всех, а слепнет каждый сам: по тому, что видит его камера
local Config = require(script.Parent.Config)
local Gadgets = require(script.Parent.GadgetRules)
local Mathx = require(script.Parent.Mathx)
local TweenService = game:GetService("TweenService")
local Audio = require(script.Parent.Audio)
local Sounds = require(script.Parent.Sounds)

local V = Vector3.new
local C = Color3.new
local clamp, max, min = math.clamp, math.max, math.min

local Flash = {}
Flash.__index = Flash

Flash.BLIND = 3.0 -- дольше этого не слепит
local FUSE = 1.0
local NEAR = 14.0 -- до этого расстояния в полную силу
local FAR = 34.0 -- дальше не слепит
local FADE = 1.3 -- столько в конце белое тает
local GRAVITY = 20.0
local STEP = 1 / 60
local BURST = 0.35

local function part(parent: Instance, size: Vector3, color: Color3, material: Enum.Material)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = material
	p.Color = color
	p.Size = size * Mathx.S
	p.Parent = parent
	return p
end

function Flash.new(world, parent: Instance)
	local folder = Instance.new("Model")
	folder.Name = "Flashbangs"
	folder.Parent = parent
	return setmetatable({
		world = world, folder = folder, grenades = {}, bursts = {}, rest = 0,
		left = 0, total = 0, peak = 0, viewer = nil,
		pulseBeep = Audio.player(Sounds.clicks(.09,{{0,.8,1300,90}},0),-2,"Moves",5),
		pulseSnap = Audio.player(Sounds.shield_hit(),-6,"Weapon",3),
		pulseBass = Audio.player(Sounds.thud(.25,75,.9),1,"Weapon",3),
		pulseAir = Audio.player(Sounds.whoosh(),-4,"Moves",3),
		bounce_audio = Audio.player(Sounds.thud(0.25, 75, 0.9), -9, "Moves", 4),
		bang_audio = Audio.player(Sounds.shotgun(), 4, "Weapon", 3),
		crack_audio = Audio.player(Sounds.shield_hit(), 0, "Hits", 3),
	}, Flash)
end

function Flash:throw(origin: Vector3, velocity: Vector3,blink,localPlayer)
	local body = part(self.folder, V(0.11, 0.17, 0.11), C(0.75, 0.77, 0.8), Enum.Material.Metal)
	local band = part(self.folder, V(0.12, 0.035, 0.12), C(1, 0.95, 0.4), Enum.Material.Neon)
	if blink then
  body.Color=C(.04,.12,.19) band.Color=C(.14,.92,1)
  body.Size*=1.35 band.Size*=1.4
 end
 table.insert(self.grenades,{blink=blink,localPlayer=localPlayer,bounces=0,pos=origin, vel = velocity, time = 0, body = body, band = band })
	return self.grenades[#self.grenades]
end

function Flash:throwImpulse(origin,velocity,player)
	local g=self:throw(origin,velocity,false,player)
	g.impulse,g.ticks=true,0
	g.body.Shape=Enum.PartType.Ball
	g.body.Size=V(.2,.2,.2)*Mathx.S
	g.body.Color=C(.04,.12,.19)
	g.band.Size=V(.195,.035,.195)*Mathx.S
	g.band.Color=Impulse.color
	return g
end

-- Bend only the voice that fired, preserving attenuation and overlapping throws.
local function sweep(player,at,level,reach,from,to,seconds)
	player.pitch_scale=from
	local sound=player:play(at,11,level,reach)
	if sound then
		local curve=TweenInfo.new(seconds,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
		TweenService:Create(sound,curve,{PlaybackSpeed=to}):Play()
	end
end

function Flash:pulse(at)
	local ball=part(self.folder,V(.5,.5,.5),Impulse.color,Enum.Material.Neon)
	ball.Shape=Enum.PartType.Ball
	ball.CFrame=Mathx.studs(CFrame.new(at))
	local light=Instance.new("PointLight")
	light.Color=Impulse.color
	light.Parent=ball
	table.insert(self.bursts,{part=ball,light=light,time=0,impulse=true})
	sweep(self.pulseBass,at,1,58,2.25,.78,.105)
	sweep(self.pulseSnap,at,-5,48,1.18,.34,.19)
	sweep(self.pulseAir,at,-3,44,1.05,.42,.24)
end

-- Насколько ослепнет тот, кто смотрит из eye в сторону look: 0..1
function Flash:strength(at: Vector3, eye: Vector3, look: Vector3): number
	local to = at - eye
	local distance = to.Magnitude
	if distance >= FAR or self.world:raycast(eye, at) then
		return 0
	end
	local reach = clamp((FAR - distance) / (FAR - NEAR), 0, 1)
	local facing = if distance < 0.5 then 1 else look:Dot(to / distance)
	-- смотришь на неё — полностью, боком — наполовину, спиной — чуть-чуть
	return reach * (0.15 + 0.85 * clamp((facing + 0.1) / 0.75, 0, 1))
end

function Flash:pop(at: Vector3)
	local ball = part(self.folder, V(0.3, 0.3, 0.3), C(1, 1, 0.92), Enum.Material.Neon)
	ball.Shape = Enum.PartType.Ball
	ball.CFrame = Mathx.studs(CFrame.new(at))
	local light = Instance.new("PointLight")
	light.Color = C(1, 0.97, 0.85)
	light.Range = 30 * Mathx.S
	light.Brightness = 8
	light.Parent = ball
	table.insert(self.bursts, { part = ball, light = light, time = 0 })
	self.bang_audio.pitch_scale = 1.7
	self.bang_audio:play(at, 14, 6, 90)
	self.crack_audio.pitch_scale = 1.6
	self.crack_audio:play(at, 10, 4, 60)
	local eye, look = nil, nil
	if self.viewer then
		eye, look = self.viewer()
	end
	if eye then
		local k = self:strength(at, eye, look)
		local time = Flash.BLIND * k * (if Gadgets.perk(Config)=="visor" then .5 else 1)
		if time > 0.2 and time > self.left then
			self.left, self.total = time, time
			self.peak = clamp(k * 1.4, 0, 1)
		end
	end
end

-- Белизна экрана сейчас: 0..1
function Flash:white(): number
	if self.left <= 0 then
		return 0
	end
	return self.peak * clamp(self.left / min(FADE, self.total * 0.6), 0, 1)
end

function Flash:recover()
	self.left, self.total, self.peak = 0, 0, 0
end

local function advance(self, grenade)
	grenade.time += STEP
	grenade.vel -= V(0, GRAVITY * STEP, 0)
	local next_pos = grenade.pos + grenade.vel * STEP
	local hit = self.world:raycast(grenade.pos, next_pos)
	if hit then
		local normal = hit.normal
		local into = grenade.vel:Dot(normal)
		local along = grenade.vel - normal * into
		grenade.vel = along * 0.65 - normal * into * 0.35
		next_pos = hit.position + normal * 0.07
		if -into > 3 then
			self.bounce_audio.pitch_scale = 1.9
			self.bounce_audio:play(next_pos, 4, -4, 35)
		end
	end
	grenade.pos = next_pos
end

function Flash:update(delta: number)
	self.left = max(self.left - delta, 0)
	self.rest = min(self.rest + delta, 0.25)
	while self.rest >= STEP do
		self.rest -= STEP
		for i = #self.grenades, 1, -1 do
			local grenade = self.grenades[i]
			if grenade.impulse then
				grenade.time+=STEP
				local done,_,pitch=Impulse.advance(self.world,grenade)
				if pitch then
					grenade.flashTick=grenade.ticks
					self.pulseBeep.pitch_scale=pitch
					self.pulseBeep:play(grenade.pos,8,0,34)
				end
				if done then
					grenade.done=true
					table.remove(self.grenades,i)
					grenade.body:Destroy()
					grenade.band:Destroy()
					if grenade.expired then continue end
					self:pulse(grenade.pos)
					local p=grenade.localPlayer
					if p and p.rangeHud then
						local push=Impulse.push(self.world,grenade.pos,p.body.pos)
						if push then Impulse.apply(p,push) end
					end
				end
				continue
			end
			if grenade.blink then
    grenade.time+=STEP
    local before=grenade.bounces
    local n=Arena.advance(self.world,grenade)
    if before~=grenade.bounces then self.bounce_audio:play(grenade.pos,4,-4,35) end
    if n or grenade.time>8 then
     grenade.done=true
     if grenade.localPlayer and grenade.localPlayer.rangeHud then
      local dest=Arena.resolve(self.world,grenade,n,grenade.localPlayer.body.pos)
      if dest then grenade.localPlayer.body.pos=dest grenade.localPlayer.body.vel=V(0,0,0) else grenade.localPlayer.utility.cooldown=0 end
     end
     table.remove(self.grenades,i) grenade.body:Destroy() grenade.band:Destroy()
    end
    continue
   end
   advance(self, grenade)
   if grenade.time >= FUSE then
				table.remove(self.grenades, i)
				grenade.body:Destroy()
				grenade.band:Destroy()
				self:pop(grenade.pos)
			end
		end
	end
	for _, grenade in self.grenades do
		local t = if grenade.armedAt then grenade.armedAt*STEP else grenade.time
		local turn = CFrame.new(grenade.pos) * CFrame.Angles(t*9,t*5,0)
		if grenade.flashTick then
			local glow=max(0,1-(grenade.ticks-grenade.flashTick)/6)
			grenade.band.Color=Impulse.color:Lerp(C(1,1,1),glow)
			grenade.band.Size=V(.195,.035+glow*.052,.195)*Mathx.S
		end
		grenade.body.CFrame = Mathx.studs(turn)
		grenade.band.CFrame = Mathx.studs(turn * CFrame.new(0, if grenade.impulse then 0 else .045, 0))
	end
	for i = #self.bursts, 1, -1 do
		local burst = self.bursts[i]
		burst.time += delta
		local t = burst.time / BURST
		if t >= 1 then
			burst.part:Destroy()
			table.remove(self.bursts, i)
			continue
		end
		local size = if burst.impulse then .5+(Impulse.radius*2-.5)*(1-(1-t)^3) else 0.6 + 3.2 * math.sqrt(t)
		burst.part.Size = V(size, size, size) * Mathx.S
		burst.part.Transparency = if burst.impulse then .72+.28*t else t
		burst.light.Brightness = 8 * (1 - t)
	end
end

return Flash
