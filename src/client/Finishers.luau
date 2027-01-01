local F={}
local rgb,V=Color3.fromRGB,Vector3.new
F.names={"EVENT HORIZON","ARC FLASH","BLOOM DRIFT","DAYBREAK","OFF","SERAPH","FROST LOTUS","TWIN COMETS"}
F.order={0,1,2,3,4,6,7,8,5}
F.colors={rgb(161,112,255),rgb(76,197,255),rgb(255,131,176),rgb(255,178,65),rgb(175,180,185),rgb(255,102,51),rgb(109,224,255),rgb(62,255,190)}
local skinColors={sunfall=rgb(255,136,34),glacier=rgb(93,220,255),volt=rgb(95,164,255)}
local running={}
local Stage=require(script.Parent.StageFX)
local S=require(script.Parent.Mathx).S
local zero,up=Vector3.zero,Vector3.yAxis
local gold,ice,pearl=rgb(255,193,85),rgb(124,218,255),rgb(255,249,230)
local rose,indigo=rgb(255,93,145),rgb(67,66,201)
local sin,cos,pi=math.sin,math.cos,math.pi
local function radial(a,r,y) return V(cos(a)*r,y,sin(a)*r) end
local function choreograph(fx,id,tint)
	-- Keep the source on the torso, even for crouches, slides and wall poses.
	fx.brightness=1.48
	local foot=V(0,-.72,0)
	local function flare(p,size)
		fx:burst("glint",p,1,size,.29,0,pearl,tint)
		fx:light(p,tint,2.65,1.82,.33)
	end
	local function spark(p,c,n,speed)
		fx:burst("cinder",p,n,.14,.53,speed,pearl,c,up,85,V(0,-5,0))
	end
	-- A short coloured core survives bright scenery. No fullscreen flash.
	fx:burst("glint",zero,1,1.38,.33,0,tint,tint)
	fx:burst("spark",zero,4,.42,.45,1.68,pearl,tint)
	if id==1 then
		local axis=CFrame.Angles(.33,0,-.39)
		fx:burst("mist",zero,6,1.25,.78,.28,rgb(38,13,63),rgb(12,9,24))
		fx:burst("whorl",zero,2,2.26,.91,0,tint,indigo)
		for j=1,5 do
			local a=j*2*pi/5
			fx:trail(function(k)
				return axis*radial(a+k*5,1.42*(1-k)^.78,.44*(1-k)*sin(a))
			end,.12,if j%2==0 then pearl else tint,indigo,.55,.24)
		end
		fx:animate(.57,function(q)
			if q==1 then
				flare(zero,1.9)
				fx:burst("halo",zero,2,2.53,.39,0,pearl,tint)
			end
		end)
	elseif id==2 or id=="volt" then
		local high=id==2
		local tip=zero
		local function strike(i)
			local d=radial(2.4*i,1.14,0)
			local branch=if high then V(0,1.6,0)+d*.64 else foot+d
			fx:bolt(tip,branch,.054,tint,i*2,.31)
			fx:bolt(tip,if high then foot-d*.52 else up*.85-d*.66,.03,tint,i*3,.22)
			fx:burst("glint",tip,1,1.12,.18,0,pearl,tint)
		end
		strike(1)
		for i=2,3 do fx:animate((i-1)*.112,function(q) if q==1 then strike(i) end end) end
		flare(tip,1.7)
		fx:burst("mist",zero,5,.95,.94,1.32,tint,indigo,up,64)
		if not high then
			fx:trail(function(q) return radial(q*8,sin(q*pi)*.88,1.38*q) end,.095,pearl,tint,.48,.16)
		end
	elseif id==3 then
		for i=1,3 do
			fx:trail(function(q) return radial(i*2.094+3.7*q,.98*sin(q*pi)^.6,q*1.52) end,.096,pearl,rose,.62,.23)
		end
		fx:burst("petal",zero,34,.31,1.12,3.8,rgb(255,219,207),rose,up,39,V(.55,-3,.14))
		fx:burst("star",zero,11,.19,.9,2.8,gold,pearl,up,42)
		fx:burst("mist",zero,4,.86,.57,1.1,tint,rose,up,92)
	elseif id==4 or id=="sunfall" then
		local rise=id==4
		local base=zero
		local tip=if rise then V(0,1.75,0) else foot
		if not rise then fx:beam(zero,zero,up,up*1.5,.26,tint,gold,.42,.06,true) end
		fx:trail(function(k) return base:Lerp(tip,k*k) end,.19,pearl,tint,.24,.14)
		fx:beam(base,base,tip,tip,.32,pearl,tint,.38,.28,true)
		fx:animate(if rise then .06 else .23,function(q)
			if q<1 then return end
			flare(zero,2.12)
			fx:burst("haze",zero,3,1.65,.53,.42,pearl,tint)
			fx:burst("fire",zero,8,.95,.64,2.11,gold,rgb(246,55,18),up,44)
			spark(zero,tint,24,4.5)
			if rise then
				for i=1,7 do
					local p=radial(i*.897,.76,-.21)
					fx:beam(p,p,p+up,p+up*(1.15+.55*sin(i*4)),.06,gold,pearl,.48,.015)
				end
			end
		end)
	elseif id==6 then
		flare(zero,1.2)
		for side=-1,1,2 do
			local base=zero
			fx:trail(function(q) return V(side*1.52*q,1.52*q*q,-.15*q) end,.085,pearl,gold,.34,.23)
			for i=0,6 do
				local u=i/6
				local tip=V(side*(1.56-.55*u),1.31-u*1.92,-.22)
				local hinge=V(.7*side,.25-u*.75,-.16)
				local bend=tip+V(-.14*side,-.67+.55*u,0)
				fx:beam(base,hinge,bend,tip,.125,gold,tint,.53+u*.17,.025)
				fx:beam(base,hinge,bend,tip,.45,pearl,tint,.62,.36,true)
			end
			fx:burst("star",base,9,.16,.88,2.7,gold,tint,V(side,.82,0),35,V(0,-2.5,0))
		end
	elseif id==7 or id=="glacier" then
		local blossom=id==7
		local base=zero
		flare(base,1.65)
		for i=1,10 do
			local a=i*pi/5
			local tip=base+radial(a,if i%2==0 then 1.07 else .62,if blossom then .69+.57*cos(i*pi) else sin(a*2)*.83)
			local h=if blossom then base+radial(a,1.17,.23) else base:Lerp(tip,.43)
			fx:beam(base,h,tip,tip,.21,ice,pearl,.51+.11*sin(a),.018)
			fx:beam(base,h,tip,tip,.45,tint,ice,.61,.41,true)
		end
		fx:burst("mist",base,6,.86,.87,1.63,ice,indigo,up,75)
		fx:burst("star",base,17,.24,1,3.8,pearl,ice,up,if blossom then 49 else 135,V(0,-3.6,0))
	elseif id==8 then
		for i=1,2 do
			local c=if i==1 then tint else ice
			local function path(q) return radial(i*pi+q*8.6,.93*sin(q*pi),q*1.38) end
			fx:trail(path,.147,pearl,c,.71,.24)
			fx:trail(function(q) return path(q)+radial(q*14,.083,.05) end,.043,c,indigo,.71,.16)
		end
		fx:animate(.71,function(q)
			if q==1 then
				local p=V(0,1.38,0)
				flare(p,1.55)
				fx:burst("halo",p,2,1.96,.29,0,tint,ice)
				fx:burst("star",p,12,.16,.37,2.7,pearl,ice)
			end
		end)
	end
end

local function play(parent,origin,id,scale,preview)
	local tint=F.colors[id] or skinColors[id]
	if not tint or id==5 then return end
	local model=Instance.new("Model")
	model.Name="Afterimage"
	model.Parent=parent
	local figure={}
	if not preview then
		table.insert(running,model)
		if #running>5 then table.remove(running,1):Destroy() end
	else
		local m=require(script.Parent.Stickman).new()
		m:animate(.1,zero,0)
		m:hands_on_hips()
		m.root:walk(CFrame.Angles(0,math.pi,0),Vector3.one,true,function(node,cf,s,visible)
			if not visible or (node.alpha or 0)>.5 then return end
			local part=Instance.new("Part")
			part.Anchored=true
			part.CanCollide=false
			part.CanQuery=false
			part.CanTouch=false
			part.CastShadow=false
			part.CFrame=cf.Rotation+(origin+cf.Position*scale)*S
			part.Size=node.size*s*(scale*S)
			part.Color=node.color:Lerp(rgb(138,156,184),.42)
			part.Parent=model
			table.insert(figure,part)
		end)
	end
	local clock=if preview then -.64 else 0
	local active,conn
	local function start()
		active=Stage.new(model,origin+(if preview then up*.375*scale else zero),scale*(if preview then 1.12 else 1.24))
		choreograph(active,id,tint)
	end
	if not preview then start() end
	conn=game:GetService("RunService").Heartbeat:Connect(function(dt)
		clock+=dt
		if not model:IsDescendantOf(game) or (preview and not preview:IsDescendantOf(game)) or (not preview and clock>=1.42) then
			conn:Disconnect()
			model:Destroy()
			local index=table.find(running,model)
			if index then table.remove(running,index) end
			return
		end
		if preview then
			if clock>=1.38 then
				if active then active.root:Destroy() active=nil end
				clock=-.74
			end
			for _,p in figure do p.Transparency=math.clamp(math.max((-clock-.45)*4,clock*5),0,1) end
			if clock>=0 and not active then start() end
		end
		if active then active:step(clock) end
	end)
end
function F.center(model,root,fallback)
	if not model or not model.torso or not root then return fallback end
	local p=model.torso:world(root).Position
	-- Ignore stale poses after a teleport, despawn or late join.
	return if (p-fallback).Magnitude<6 then p else fallback
end
function F.world(pos,id)
	play(workspace,pos,id,1)
end
-- Use the real Armory camera. No second approximation in a ViewportFrame.
function F.preview(host,id)
	play(workspace,require(script.Parent.Armory).effectOrigin,id,.32,host)
end
return F
