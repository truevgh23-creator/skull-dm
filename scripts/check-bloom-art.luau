local load=require("./test-runtime")
local r=require("@lune/roblox")
load("RunService").IsServer=function()return false end
local world=load("World").new()
local room={y=300,spawns={},model=r.Instance.new("Model")}
local crates={}
load("Bloom")(world,room,crates)
local parts,lights=0,0
local names={}
for _,p in room.model:GetDescendants() do
 if p:IsA("BasePart") then
  parts+=1
  names[p.Name]=(names[p.Name] or 0)+1
  assert(p.Anchored and not p.CanCollide,p.Name)
 elseif p:IsA("PointLight") then lights+=1 end
end
assert(parts<7500 and lights<=6)
assert(names.Scarf==32 and names.WallRun and names.Basalt==44)
print("BLOOM",parts,"parts",lights,"point lights")
local fix=load("MapSurfaces")
local n=0
for p,change in fix(room.model) do
 n+=1
 if n<9 then print(p.Name,p.CFrame,p.Size,change.size) end
end
print("adjustments",n)
assert(n==0, 'Coincident faces in BLOOM before surface cleanup')
