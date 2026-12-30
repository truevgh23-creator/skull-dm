-- Fixed-step arc shared by the preview, local range and match server.
local Arena=require(script.Parent.Arena)
local V=Vector3.new
local Impulse={radius=6.5,cooldown=16,step=1/60,color=Color3.fromRGB(124,178,255)}

function Impulse.launch(world,center,look)
	return {pos=Arena.throwOrigin(world,center,look),vel=look*19+V(0,2.1,0),ticks=0,rest=0}
end

function Impulse.advance(world,g)
	g.ticks+=1
	g.vel-=V(0,24*Impulse.step,0)
	local to=g.pos+g.vel*Impulse.step
	local hit=world:raycast(g.pos,to)
	if hit then
		g.pos=hit.position+hit.normal*.09
		return true,hit.normal
	end
	g.pos=to
	return g.ticks>=66,nil
end

function Impulse.path(world,g)
	local copy=table.clone(g)
	local points={{pos=g.pos}}
	repeat
		local done,normal=Impulse.advance(world,copy)
		if done then
			table.insert(points,{pos=copy.pos,last=true,ground=copy.pos,up=normal or Vector3.yAxis,radius=Impulse.radius})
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
