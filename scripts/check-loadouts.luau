-- Offline smoke test of the actual Roblox model factories.
local load = require("./test-runtime")
local roblox = require("@lune/roblox")
local V, CF = roblox.Vector3, roblox.CFrame
local guns, mods, arsenal = load("Guns"), load("Mods"), load("Arsenal")
local count = 0
local blocked = {}
local function through(node,cf,origin)
	local start = cf:PointToObjectSpace(origin)
	local dir = cf:VectorToObjectSpace(V.new(0,0,-1))
	local low, high = 0, 1.8
	for _, axis in {"X","Y","Z"} do
		local half = node.size[axis]/2
		local p,d = start[axis],dir[axis]
		if math.abs(d)<1e-6 then
			if math.abs(p) >= half then return false end
		else
			local a,b = (-half-p)/d,(half-p)/d
			low,high = math.max(low,math.min(a,b)),math.min(high,math.max(a,b))
		end
	end
	return low < high
end
for _, gun in arsenal.ORDER do
	local parts = guns[gun](nil,roblox.Color3.new(1,1,1))
	local function check(slot, equipped)
		if slot <= #mods.SLOTS then
			local key = mods.SLOTS[slot].id
			check(slot+1,equipped)
			for _, id in mods.options(gun,key) do
				equipped[key] = id
				check(slot+1,equipped)
			end
			equipped[key] = nil
			return
		end
		local spec = mods.spec(gun,equipped)
		guns.attach(parts,gun,equipped)
		assert((parts.optic ~= nil) == (spec.sight ~= nil or spec.zoom ~= nil),gun)
		for _, part in parts.added do
			local s = part.size
			assert(s.X > 0 and s.Y > 0 and s.Z > 0,gun)
		end
		if parts.optic then
			local eye = parts.optic + V.new(0,0,if spec.sight == "scope" or spec.zoom then .225 else .19)
			parts.node:walk(CF.identity,V.new(1,1,1),true,function(part,cf,_,visible)
				if visible and part.alpha < .8 and through(part,cf,eye) then
					local key = gun .. " " .. tostring(spec.sight) .. " " .. tostring(cf.Position) .. " " .. tostring(part.size)
					blocked[key] = true
				end
			end)
		end
		count += 1
	end
	for i,id in (if mods.track then mods.track(gun) else {}) do
		assert(mods.rank(gun,mods.threshold(i)-1) == i-1)
		assert(mods.unlocked(gun,mods.threshold(i),id))
	end
	check(1,{})
	for finish in (mods.FINISH or {}) do
		check(1,{finish=finish})
	end
	guns.attach(parts,gun,{})
	assert(#parts.added == 0 and parts.muzzle == parts.base.muzzle)
end
for key in blocked do warn(key) end
assert(next(blocked)==nil,"Sightline blocked")
print("Loadouts checked",count)
