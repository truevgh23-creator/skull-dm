-- Fixed-step arc shared by the preview, local range and match server.
local Arena=require(script.Parent.Arena)
local V=Vector3.new
local Impulse={radius=6.5,cooldown=16,step=1/60,fuseTicks=48,color=Color3.fromRGB(124,178,255)}
-- The pitch and spacing rise together. Predictions never play audio.
local cues={[0]=.91,[18]=1.05,[31]=1.25,[41]=1.5}

function Impulse.launch(world,center,look)
	return {pos=Arena.throwOrigin(world,center,look),vel=look*19+V(0,2.1,0),ticks=0,rest=0}
end

function Impulse.advance(world,g)
	g.ticks+=1
	if g.armedAt then
		local age=g.ticks-g.armedAt
		return age>=Impulse.fuseTicks,g.normal,cues[age]
	end
	g.vel-=V(0,24*Impulse.step,0)
	local to=g.pos+g.vel*Impulse.step
	local hit=world:raycast(g.pos,to)
	if hit then
		g.pos=hit.position+hit.normal*.105
		g.vel=Vector3.zero
		g.armedAt,g.normal=g.ticks,hit.normal
		return false,g.normal,cues[0]
	end
	g.pos=to
	-- Discard throws into the void without creating a midair blast.
	if g.ticks>=180 then g.expired=true end
	return g.expired==true,nil
end

function Impulse.path(world,g)
	local copy=table.clone(g)
	local points={{pos=g.pos}}
	repeat
		local done,normal=Impulse.advance(world,copy)
		if done or copy.armedAt then
			if copy.expired then
				table.insert(points,{pos=copy.pos,last=true})
			else
				table.insert(points,{pos=copy.pos,last=true,ground=copy.pos,up=normal,radius=Impulse.radius})
			end
			return points
		end
		if copy.ticks%3==0 then table.insert(points,{pos=copy.pos}) end
	until false
end

function Impulse.push(world,point,center)
	local offset=center-point
	local distance=offset.Magnitude
	if distance>=Impulse.radius or (distance>.01 and world:raycast(point,center)) then return nil end
	local flat=V(offset.X,0,offset.Z)
	local power=(1-(distance/Impulse.radius)^2)^1.2
	local horizontal=flat/math.max(flat.Magnitude,1.35)
	local vertical=16-6*math.min(1,flat.Magnitude/3)
	return (horizontal*19+V(0,vertical,0))*power
end

function Impulse.apply(player,velocity)
	if player.dead then return end
	if player.utility:holding() then player.utility:release(false) end
	player:push(velocity)
	player.body.on_floor=false
end
return Impulse
