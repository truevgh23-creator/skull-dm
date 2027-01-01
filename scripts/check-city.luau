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

-- Side lanes have to work without jumping or entering the central intersection.
local function lane(name,points)
	for i=2,#points do
		local a,b=points[i-1],points[i]
		local from,to=V(a[1],1.02,a[2]),V(b[1],1.02,b[2])
		local count=math.ceil((to-from).Magnitude/.14)
		local body={pos=from, height=1.9, radius=.4, on_floor=true, floor_normal=V(0,1,0)}
		for j=0,count do
			local p=from:Lerp(to,j/count)
			assert(math.max(math.abs(p.X),math.abs(p.Z))>24, name)
			assert(world:fits(p,1.9,.45),`Blocked {name} at {p}`)
			if j>0 then
				body.vel=(to-from)*(60/count)-V(0,.55,0)
				world:move(body,1/60)
				assert((body.pos-p).Magnitude<.25,`Cannot walk {name} at {p}`)
			end
		end
	end
end
lane("Depot to bank",{{-56,-47},{-39,-47},{-25,-46.35},{-17,-47.6},{-9,-48.35},{0,-47},{8,-46.45},{16,-47},{28,-47}})
lane("Western alley",{{-46,-47},{-45.4,-43},{-45.35,-31},{-45,-16},{-45,-7},{-47.6,-4},{-47,5},{-46,14},{-46,31}})
lane("Western arcade",{{-38,-47},{-38,-29},{-36,-26},{-36,-10},{-38.4,-3},{-38.4,2},{-37,10}})
lane("Chess to club",{{-30,46},{-25,46},{-18,48},{-10,47.1},{0,48.5},{8,49.5},{16.5,49},{30,49.5}})
lane("Bank to yard",{{46,-30},{46,-16},{45,-10},{46.5,-4},{47,5},{47.8,9},{47,12.5}})
lane("Yard west",{{47,12.5},{38.5,13.2},{38.5,29},{37.4,32},{40.6,36.8},{47,37},{47,43}})
lane("Yard east",{{47,12.5},{54.5,12.5},{54.5,36},{47,37},{47,43}})
lane("Bank lobby",{{28,-47},{31,-46},{40,-46},{41,-39},{46,-39},{46,-35},{46,-30}})
lane("Club floor",{{47,43},{41,43},{41,48.5},{36,48.5},{33.2,46.24},{30,46.2},{30,49.5}})
lane("Chess park",{{-46,31},{-46,36},{-48,39},{-48,42},{-44,46},{-38,46},{-36,41},{-32,41},{-30,46}})

-- At least two of the three bridge positions must have their view blocked at each crossing.
for _,p in {{0,-47},{0,48},{-46,0},{46,0}} do
	local visible=0
	for _,z in {-6,0,6} do
		if not world:raycast(V(0,5.1,z),V(p[1],1.5,p[2])) then visible+=1 end
	end
	assert(visible<=1,`Exposed crossing {p[1]}, {p[2]}`)
end
print("CITY outer circuit, alternative lanes and cover passed")
