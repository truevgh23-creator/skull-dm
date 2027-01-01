-- Fixed arc in game metres. The fuse begins at the first solid surface.
local Flight = {}

function Flight.position(origin, velocity, gravity, t)
	return origin + velocity*t - Vector3.yAxis*(.5*gravity*t*t)
end

function Flight.plan(world, origin, velocity, gun)
	local last = origin
	local steps = math.ceil(gun.life*40)
	for i=1,steps do
		local t = gun.life*i/steps
		local nextPos = Flight.position(origin,velocity,gun.gravity,t)
		local hit = world:raycast(last,nextPos)
		if hit then
			local fraction = math.clamp(hit.distance / math.max(.00001,(nextPos-last).Magnitude),0,1)
			return { time = gun.life*(i-1+fraction)/steps,
				point = hit.position + hit.normal*.059, normal = hit.normal }
		end
		last = nextPos
	end
	-- A throw over the map boundary expires harmlessly.
	return nil
end

return Flight
