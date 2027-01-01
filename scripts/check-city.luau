-- Walk the CITY collision geometry from the Rojo build, in game metres.
local load = require("./test-runtime")
local r, fs = require("@lune/roblox"), require("@lune/fs")
local map = r.deserializePlace(fs.readFile("build/check.rbxl")):GetService("Workspace").Map
local world = load("World").new()
local V = r.Vector3.new
local halls, starts = {}, {}
for _,p in map:GetDescendants() do
	if not p:IsA("BasePart") then continue end
	local at = p.CFrame.Position/3.5
	if p.Name=="Ceiling" and p.Parent:FindFirstChild("Abutment") then
		halls[p.Parent]=at
	elseif p:GetAttribute("Spawn") or p:GetAttribute("Bot") then
		table.insert(starts,at)
	end
	if p.CanCollide then world:add(p.CFrame.Rotation+at,p.Size/3.5) end
end
local n=0
for g,c in halls do
	n+=1
	local block=g:FindFirstChild("Abutment")
	local half=block.Size/3.5+V(2.3,0,2.3)
	for _,axis in {V(1,0,0),V(0,0,1)} do
		local reach=half:Dot(axis)+.55
		local side=V(axis.Z,0,axis.X)
		local clear=false
		for _,offset in {-1.72,1.72,-1.34,1.34} do
			local ok=true
			for i=0,math.ceil(reach*12) do
				local p=V(c.X,1.14,c.Z)+side*offset+axis*(i/6-reach)
				if not world:fits(p,1.9,.4) then ok=false break end
			end
			if ok then clear=true break end
		end
		assert(clear,`Blocked {g.Parent.Name} {c} along {axis}`)
	end
end
assert(n==5)
for _,s in {-1,1} do
	local body={pos=V(0,.96,16*s),height=1.9,radius=.4,on_floor=true,floor_normal=V(0,1,0)}
	for _=1,110 do
		body.vel=V(0,-.55,-s*7)
		world:move(body,1/60)
	end
	assert(body.pos.Y>4.25 and math.abs(body.pos.Z)<5,`Blocked ramp {body.pos}`)
end
for _,p in starts do
	assert(world:fits(p+V(0,.2,0),1.9,.4),`Blocked start {p}`)
end
print("CITY",n,"passages, two ramps,",#starts,"starts")
