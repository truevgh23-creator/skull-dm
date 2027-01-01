-- Client-only VFX. One invisible, non-queryable carrier per performance.
-- Positions, speeds, width and acceleration are authored in game metres.
local V,CF=Vector3.new,CFrame.new
local zero,up=Vector3.zero,Vector3.yAxis
local RGB=Color3.fromRGB
local pale=RGB(255,244,218)
local S=require(script.Parent.Mathx).S
local FX={}
FX.__index=FX
local function curve(a,b,c,d)
	local key=NumberSequenceKeypoint.new
	return NumberSequence.new({key(0,a),key(.14,b),key(.54,c),key(1,d)})
end
local profiles={
	-- Texture, size envelope, opacity envelope, additive blend, spin, stretch
	mist={"smoke_main",curve(.29,.57,.91,1.3),curve(1,.39,.61,1),.08,58,0},
	fire={"fire_main",curve(.43,.88,1,.29),curve(.4,.1,.38,1),.9,82,.35},
	haze={"explosion01_core_main",curve(.24,.8,1,1.35),curve(.52,.25,.68,1),.82,47,0},
	halo={"explosion01_shockwave_main",curve(.06,.48,.92,1),curve(.16,.05,.33,1),.95,25,0},
	whorl={"forcefield_vortex_main",curve(.46,.79,1,1.2),curve(.78,.3,.57,1),.87,190,0},
	spark={"sparkles_main",curve(.52,1,.6,0),curve(.18,0,.25,1),1,145,0},
	star={"rbxasset://textures/sparkle.png",curve(.14,1,.42,0),curve(.34,0,.23,1),1,94,0},
	glint={"rbxasset://textures/glow.png",curve(.21,1,.53,0),curve(.55,.18,.7,1),1,17,0},
	cinder={"explosion01_implosion_main",curve(.71,1,.64,0),curve(.13,0,.17,1),.98,0,1.72},
	petal={"explosion01_implosion_main",curve(.52,1,.83,.31),curve(.1,.04,.11,1),.24,244,.59},
}
local function axis(x)
	if x.Magnitude<.00001 then return Vector3.xAxis end
	return x.Unit
end
local function orient(pos,x)
	local right=axis(x)
	local back=right:Cross(if math.abs(right.Y)>.95 then Vector3.zAxis else up).Unit
	return CFrame.fromMatrix(pos,right,back:Cross(right),back)
end
function FX.new(parent,origin,scale)
	local base=Instance.new("Part")
	base.Name="Local VFX"
	base.Anchored=true
	base.CanCollide=false
	base.CanTouch=false
	base.CanQuery=false
	base.CastShadow=false
	base.Transparency=1
	base.Size=Vector3.one*.1
	base.CFrame=CF(origin*S)
	base.Parent=parent
	return setmetatable({root=base,s=(scale or 1)*S,clock=0,expiry={},moves={}},FX)
end
function FX:point(p)
	local a=Instance.new("Attachment")
	a.Position=p*self.s
	a.Parent=self.root
	return a
end
function FX:expire(obj,duration)
	table.insert(self.expiry,{obj,self.clock+duration})
end
function FX:step(t)
	self.clock=t
	for i=#self.moves,1,-1 do
		local item=self.moves[i]
		local q=math.clamp((t-item.at)/item.life,0,1)
		item.draw(q)
		if q>=1 then table.remove(self.moves,i) end
	end
	for i=#self.expiry,1,-1 do
		local item=self.expiry[i]
		if t>=item[2] then item[1]:Destroy() table.remove(self.expiry,i) end
	end
end
function FX:animate(duration,draw)
	draw(0)
	table.insert(self.moves,{at=self.clock,life=duration,draw=draw})
end
function FX:burst(key,p,count,size,life,speed,first,last,direction,spread,gravity)
	local profile=profiles[key]
	local a=self:point(p)
	if direction then
		local front=axis(direction)
		a.CFrame=CFrame.lookAt(p*self.s,p*self.s+front,if math.abs(front.Y)>.95 then Vector3.xAxis else up)
	end
	local emitter=Instance.new("ParticleEmitter")
	emitter.Name=key
	emitter.Texture=if profile[1]:find("://",1,true) then profile[1] else "rbxasset://textures/particles/"..profile[1]..".dds"
	emitter.Enabled=false
	emitter.Rate=0
	emitter.EmissionDirection=Enum.NormalId.Front
	local cone=spread or 180
	emitter.SpreadAngle=Vector2.new(cone,cone)
	emitter.LightInfluence=0
	if self.brightness then emitter.Brightness=self.brightness end
	emitter.LightEmission=profile[4]
	emitter.Color=ColorSequence.new(first,last or first)
	emitter.Lifetime=NumberRange.new(life*(if count==1 then 1 else .66),life)
	emitter.Speed=NumberRange.new(.47*speed*self.s,speed*self.s)
	emitter.Drag=if key=="cinder" then 2.4 else .9
	emitter.Acceleration=(gravity or zero)*self.s
	emitter.Rotation=if key=="cinder" then NumberRange.new(0) else NumberRange.new(-180,180)
	emitter.RotSpeed=NumberRange.new(-profile[5],profile[5])
	if key=="cinder" then emitter.Orientation=Enum.ParticleOrientation.VelocityParallel end
	emitter.Squash=NumberSequence.new(profile[6])
	local k=profile[2].Keypoints
	local w=size*self.s
	emitter.Size=curve(w*k[1].Value,w*k[2].Value,w*k[3].Value,w*k[4].Value)
	emitter.Transparency=profile[3]
	emitter.Parent=a
	emitter:Emit(count)
	self:expire(a,life+.1)
end
function FX:light(p,tint,reach,intensity,life)
	local a=self:point(p)
	local lamp=Instance.new("PointLight")
	lamp.Shadows=false
	lamp.Color=tint
	lamp.Range=math.min(55,reach*self.s)
	lamp.Parent=a
	self:animate(life,function(q) lamp.Brightness=intensity*(1-q)^2 end)
	self:expire(a,life+.02)
end
-- Curved, feathered ribbons. Place handles in local space, with a bright spine
-- that thins as the pulse reaches its tip.
function FX:beam(a,b,c,d,width,tint,tip,life,tail,texture)
	local x,y=self:point(a),self:point(d)
	x.CFrame=orient(a*self.s,b-a)
	y.CFrame=orient(d*self.s,d-c)
	local beam=Instance.new("Beam")
	beam.Attachment0=x
	beam.Attachment1=y
	beam.CurveSize0=(b-a).Magnitude*self.s
	beam.CurveSize1=(d-c).Magnitude*self.s
	beam.Segments=if beam.CurveSize0+beam.CurveSize1<.001 then 1 else 12
	beam.FaceCamera=true
	beam.LightEmission=.94
	beam.LightInfluence=0
	beam.Color=ColorSequence.new(tint,tip)
	beam.Transparency=if texture then curve(.83,.19,.07,.87) else NumberSequence.new(.055)
	if texture then
		beam.Texture="rbxasset://textures/particles/explosion01_implosion_main.dds"
		beam.TextureMode=Enum.TextureMode.Stretch
		beam.TextureSpeed=0
	end
	beam.Parent=x
	self:animate(life,function(q)
		local w=width*self.s*(1-q*q)
		beam.Width0=w
		beam.Width1=w*(tail or .12)
	end)
	self:expire(x,life+.01)
	self:expire(y,life+.01)
end
function FX:trail(path,width,tint,tip,life,linger)
	local a,b=self:point(zero),self:point(zero)
	local t=Instance.new("Trail")
	t.Enabled=false
	t.Attachment0=a
	t.Attachment1=b
	t.FaceCamera=true
	t.Lifetime=linger
	t.MinLength=.005
	t.LightInfluence=0
	t.LightEmission=.9
	t.WidthScale=NumberSequence.new(1,0)
	t.Transparency=curve(.03,.13,.43,1)
	t.Color=ColorSequence.new(tint,tip)
	t.Parent=a
	self:animate(life,function(q)
		local p=path(q)
		local tangent=axis(path(math.min(1,q+.003))-path(math.max(0,q-.003)))
		local half=axis(tangent:Cross(if math.abs(tangent.Z)>.9 then up else Vector3.zAxis))*(width*.5)
		a.Position=(p-half)*self.s
		b.Position=(p+half)*self.s
		t.Enabled=q<1
	end)
	self:expire(a,life+linger+.03)
	self:expire(b,life+linger+.03)
end
function FX:bolt(from,to,width,tint,seed,life)
	local axisX=axis(to-from)
	local side=axis(axisX:Cross(if math.abs(axisX.Y)>.95 then Vector3.zAxis else up))
	local normal=side:Cross(axisX)
	local r=(to-from).Magnitude*.13
	local prev=from
	for i=1,6 do
		local p=from:Lerp(to,i/6)
		if i<6 then p+=(side*math.sin(4.1*i+seed)+normal*math.cos(2.4*i-seed)*.52)*r end
		self:beam(prev,prev,p,p,width,tint,pale,life*(1-.042*i),.96)
		if i==2 or i==4 then
			local tip=p+(axisX+side*(if i==2 then 1 else -1))*r*1.72
			self:beam(p,p+side*r,tip-axisX*r,tip,width*.58,pale,tint,life*.61,.02)
		end
		prev=p
	end
	self:burst("cinder",to,5,width*3.6,.29,r*5,pale,tint,up,74,V(0,-6,0))
end
return FX
