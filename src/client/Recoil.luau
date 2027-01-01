-- All spring displacements are in degrees. Only player view angles are in radians.
local Mathx = require(script.Parent.Mathx)
local lerp, smoothstep = Mathx.lerp, Mathx.smoothstep
local clamp, sin = math.clamp, math.sin
local Recoil = {}
Recoil.__index = Recoil

function Recoil.new()
	return setmetatable({
		x=0, y=0, vx=0, vy=0, delay=0, back=0, speed=0,
		roll=0, lastRoll=0, wave=0, pulse=0, lastPulse=0, pulseWave=0,
		quake=0, lastQuake=0, clock=0, lastClock=0,
	},Recoil)
end

-- Ease from first-shot rise to sustained fire. Lateral motion follows shot
-- count, so fire rate and render FPS never change the shape of a burst.
local function pattern(id, n, side, spec)
	if spec.pellet_kick then
		local x = if id=="duals" then (if side==1 then .12 else -.12) else .09*sin(n*1.5)
		return x, spec.pellet_kick
	elseif id=="ak" or id=="badger" then
		local drift = smoothstep(1,7,n)
		return .23*drift*sin((n-1)*.49), .85-.32*smoothstep(1,4,n)-.33*smoothstep(6,11,n)
	elseif id=="burst" then
		return .03*sin(n*1.6), .36
	elseif id=="vector" then
		return .052*sin(n*.81), lerp(.17,.07,smoothstep(4,10,n))
	elseif id=="uzis" then
		return if side==1 then .11 else -.11, .13
	elseif id=="smg" or id=="mp7" or id=="mp5" or id=="val" then
		return .066*sin(n*.72), lerp(.24,.09,smoothstep(3,8,n))
	elseif id=="lmg" then
		return .15*smoothstep(1,6,n)*sin(n*.31), lerp(.5,.06,smoothstep(1,6,n))
	elseif id=="minigun" then
		return .055*sin(n*.56), lerp(.11,.025,smoothstep(7,16,n))
	elseif id=="fiveseven" or id=="fal" then
		return .07*sin(n*1.7), if id=="fal" then 1.65 else .84
	elseif id=="revolver" then
		return .16, 3.9
	elseif id=="sniper" or id=="awp" then
		return 0, 4.3
	elseif id=="railgun" or id=="rpg" then
		return .08, 3.3
	elseif id=="launcher" then
		return .06, 2.2
	elseif id=="crossbow" then
		return 0, 1.5
	elseif id=="bow" then
		return 0, .45
	end
	return .095*smoothstep(1,5,n)*sin(n*.48), lerp(.42,.09,smoothstep(2,7,n))
end

function Recoil:fire(id, spec, n, side, aim, movement, control)
	local x,y = pattern(id,n,side,spec)
	local pellets = spec.pellet_kick ~= nil
	local hold = if pellets then lerp(.58+.08*movement,.4,aim) else lerp(.54+.1*movement,.38,aim)
	local scale = hold * control * (spec.kick or 1)
	local rise = y * scale * spec.recoil_y
	local sideKick=math.min(.14,y*.32)*sin((n+1)*1.71)
	local drift = (x*1.28+sideKick) * scale * spec.recoil_x
	self.x += drift
	self.y += rise

	-- Limit how far the camera can pull back after a whole magazine.
	local sustained = not pellets and not spec.recover and (spec.auto or spec.trigger=="burst")
	local fraction = spec.recover or (if pellets then .75 else .55)
	self.back = math.min(self.back + rise*fraction, if sustained then 1.65 else 4)
	self.speed = 0
	self.delay = if sustained then math.max(.145,spec.delay+.02) else .09

	-- A short damped roll, independent of both the aim ray and the recoil spring.
	local strength = clamp(.34*spec.weight*(spec.shot_shake or 1),.23,.57)
	local direction = if spec.akimbo then (if side==1 then 1 else -1) elseif n%2==0 then 1 else -1
	local impact=strength*lerp(1,if spec.zoom then .25 else .62,aim)
	self.wave = clamp(self.wave + direction*impact,-.56,.56)
	self.pulseWave=math.min(.85,self.pulseWave+impact*1.45)
	-- Screen shake in the Call of Duty style: heavier guns jolt harder, aiming calms it.
	local jolt=clamp(.42+.18*spec.weight,.48,1)*lerp(1,if spec.zoom then .25 else .5,aim)
	self.quake=math.min(1,self.quake+jolt)
	-- Per-shot impulse in degrees, excluding residual motion and visual roll.
	return drift, rise
end

function Recoil:compensate(down: number, yaw: number?)
	-- Counter-steering sheds the remaining side kick without scaling mouse input.
	if yaw and yaw*self.x>0 then
		local keep=1-math.min(.85,.45*math.deg(math.abs(yaw))/math.abs(self.x))
		self.x*=keep
		self.vx*=keep
	end
	if down <= 0 or self.back <= 0 then return end
	local remaining = math.max(0,self.back-math.deg(down))
	self.speed *= remaining/self.back
	self.back = remaining
end

function Recoil:step(player, dt: number)
	if self.x~=0 or self.y~=0 or self.vx~=0 or self.vy~=0 then
		local x,y = self.x,self.y
		self.x,self.vx = Mathx.damp(x,self.vx,0,48,dt)
		self.y,self.vy = Mathx.damp(y,self.vy,0,48,dt)
		player.yaw -= math.rad(x-self.x)
		local wanted = player.pitch+math.rad(y-self.y)
		player.pitch = clamp(wanted,-1.2,.9)
		-- A kick clipped at the pitch ceiling must not drag the view down later.
		self:compensate(wanted-player.pitch)
	end
	local settling = math.max(0,dt-self.delay)
	self.delay = math.max(0,self.delay-dt)
	if settling>0 and self.back>0 then
		local back = self.back
		self.back,self.speed = Mathx.damp(back,self.speed,0,19,settling)
		player.pitch = math.max(-1.2,player.pitch-math.rad(back-self.back))
	end

	self.lastQuake,self.lastClock=self.quake,self.clock
	if self.quake~=0 then
		self.clock+=dt
		self.quake*=math.exp(-15*dt)
		if self.quake<.01 then self.quake=0 end
	end
	self.lastPulse=self.pulse
	if self.pulse~=0 or self.pulseWave~=0 then
		local c,s=math.cos(51*dt),sin(51*dt)
		local fade=math.exp(-26*dt)
		self.pulse,self.pulseWave=(self.pulse*c+self.pulseWave*s)*fade,(self.pulseWave*c-self.pulse*s)*fade
		if math.abs(self.pulse)+math.abs(self.pulseWave)<.0001 then self.pulse,self.pulseWave=0,0 end
	end
	self.lastRoll = self.roll
	if self.roll~=0 or self.wave~=0 then
		local c,s = math.cos(53*dt),sin(53*dt)
		local fade = math.exp(-23*dt)
		self.roll,self.wave = (self.roll*c+self.wave*s)*fade,(self.wave*c-self.roll*s)*fade
		if math.abs(self.roll)+math.abs(self.wave)<.0001 then self.roll,self.wave=0,0 end
	end
end

function Recoil:visualRoll(alpha, strength)
	return math.rad(lerp(self.lastRoll,self.roll,alpha)*strength)
end

-- Camera offset in studs and extra roll in radians. The sight line never turns,
-- so shots still go exactly where the crosshair is.
function Recoil:visualShake(alpha, strength)
	local amount=lerp(self.lastQuake,self.quake,alpha)*strength
	if amount==0 then return 0,0,0 end
	local t=lerp(self.lastClock,self.clock,alpha)
	return sin(t*113)*.1*amount, sin(t*89+1.3)*.075*amount, math.rad(sin(t*71+.6)*.8*amount)
end

return Recoil
