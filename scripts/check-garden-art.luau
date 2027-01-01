-- Verify native foliage using the same placements as the actual V2 scene.
local r=require("@lune/roblox")
local load=require("./test-runtime")
load("RunService").IsServer=function() return false end
local room={y=600,spawns={},model=r.Instance.new("Model")}
local art=load("GardenArt")
local V,CF=r.Vector3.new,r.CFrame
local S=load("Mathx").S
local total={tree=0,bed=0,shore=0}
local shades={}
local count=0
for kind in total do
 local old=art[kind]
 art[kind]=function(part,...)
  total[kind]+=1
  local base=select(1,...)
  local placed={}
  local function add(...)
   local p=part(...)
   count+=1
   assert(not p.CanCollide and not p.CanQuery and not p.CanTouch and p.Anchored)
   table.insert(placed,p)
   return p
  end
  old(add,...)
  local bloom,head,leaves=0,0,0
  local banks={}
  for _,p in placed do
   local m=p:FindFirstChildOfClass("SpecialMesh")
   if m then
    assert(m.MeshType==r.Enum.MeshType.Sphere)
    assert(p.Shape~=r.Enum.PartType.Ball)
   end
   if p.Name=="BlossomBank" then table.insert(banks,p) shades[tostring(p.Color)]=true end
   if p.Name=="Pollen" then head+=1 end
   if p.Name=="Sakura" or p.Name=="Petal" then bloom+=1 end
   if p.Name=="Hosta" then leaves+=1 end
  end
  assert(bloom==head*5)
  if kind=="bed" then
   local kerb
   for _,p in placed do if p.Name=="Kerb" then kerb=p end end
   assert(kerb.Shape==r.Enum.PartType.Cylinder)
   assert(head>=2 and leaves>=12)
   for _,p in placed do
    local h=(base:PointToObjectSpace(p.CFrame.Position/S-V(0,room.y,0))).Y
    if p.Name=="Pollen" then assert(h-select(4,...)<.95) end
   end
  elseif kind=="tree" then
   assert(#banks>=35)
   if select(2,...)~="Maple" then assert(head>=2) end
   for _,p in placed do
    if p.Name=="Sakura" then
     local close=false
     for _,b in banks do
      local q=b.CFrame:PointToObjectSpace(p.CFrame.Position)/(b.Size*.5+V(1,1,1)*p.Size.X*.5)
      if q.Magnitude<1 then close=true break end
     end
     assert(close,"Blossom detached")
    end
   end
  end
 end
end
load("BloomV2")(load("World").new(),room,{})
print("BLOOM V2 plantings",total,"native parts",count)
assert(total.tree==5 and total.shore>=16 and total.bed==5)
local n=0 for _ in shades do n+=1 end assert(n>=10)
