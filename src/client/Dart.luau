local Arsenal = require(script.Parent.Arsenal)
local Dart = { speed = Arsenal.GUNS.bow.speed * 1.2, damage = 35, poison = 4, cooldown = 16 }
local V = Vector3.new

-- Sweep against the body and both caps, never sampling only the frame end.
function Dart.contact(origin, direction, center, half)
	local best = math.huge
	for _, y in {-half,half} do
		local rel = origin - center - V(0,y,0)
		local along = -rel:Dot(direction)
		local disc = along*along - rel:Dot(rel) + .36^2
		if disc >= 0 and along+math.sqrt(disc) >= 0 then
			best = math.min(best,math.max(0,along-math.sqrt(disc)))
		end
	end
	local rel = origin-center
	local a = direction.X^2+direction.Z^2
	local b = rel.X*direction.X+rel.Z*direction.Z
	local c = rel.X^2+rel.Z^2-.36^2
	if c <= 0 and math.abs(rel.Y)<=half then return 0 end
	local disc = b*b-a*c
	if a > 1e-8 and disc>=0 then
		local t = (-b-math.sqrt(disc))/a
		if t>=0 and math.abs(rel.Y+t*direction.Y)<=half then best=math.min(t,best) end
	end
	return best
end

function Dart.advance(world,dart,actors,delta,lowMask)
	local length = math.min(delta*Dart.speed,dart.left)
	local from,dir = dart.pos,dart.dir
	local hit = world:raycast(from,from+dir*length)
	if hit then length = hit.distance end
	local victim
	for _, target in actors do
		if target == dart.owner or (dart.owner and dart.owner.team and target.team==dart.owner.team) or not target.alive or not target.deployed then continue end
		local low = bit32.band(target.flags or 0,lowMask) ~= 0
		local at = target.pos - V(0,if low then .28 else 0,0)
		local t = Dart.contact(from,dir,at,if low then .26 else .56)
		if t < length then length,victim = t,target end
	end
	dart.pos = from + dir*length
	dart.left -= length
	return victim, victim ~= nil or hit ~= nil or dart.left <= .001
end

return Dart
