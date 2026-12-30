-- Run after scripts/build.luau --check.
local fs = require("@lune/fs")
local r = require("@lune/roblox")
local load = require("./test-runtime")
load("RunService").IsServer = function() return false end
local fix = load("MapSurfaces")
local V,CF = r.Vector3.new,r.CFrame.new

local function block(parent,cf,size)
	local p = r.Instance.new("Part")
	p.Size,p.CFrame,p.Parent = size,cf,parent
	return p
end
local test = r.Instance.new("Model")
local base = block(test,CF(),V(7,1,7))
local tile = block(test,CF(7,0,0),base.Size)
local stripe = block(test,CF(0,.45,0)*r.CFrame.Angles(0,.47,0),V(3,.1,.25))
local changes = fix(test)
assert(not changes[base] and not changes[tile],"flush adjoining tiles were displaced")
assert(stripe.CFrame.Y+stripe.Size.Y/2 > .51,"marking not lifted")
assert(math.abs(stripe.CFrame.Y-stripe.Size.Y/2-.4)<.0001,"opposite face moved")

local place = r.deserializePlace(fs.readFile("build/check.rbxl"))
local world = load("World").new()
load("Arena").build(world,{})
world.rooms[1] = {model=place:GetService("Workspace").Map}
for id=1,6 do
	local model = world.rooms[id].model
	local count = 0
	for _,change in fix(model) do
		assert(change.shift.Magnitude < .05)
		count += 1
	end
	local remaining = 0
	for _ in fix(model) do remaining += 1 end
	print(model.Name, count, "adjusted,", remaining, "remaining")
	assert(remaining==0,model.Name)
end
