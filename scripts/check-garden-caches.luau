-- Check complete client props including the shake envelope (10 cm per axis).
local r=require("@lune/roblox")
local V,CF=r.Vector3.new,r.CFrame
local load=require("./test-runtime")
load("RunService").IsServer=function() return false end
local room={y=600,spawns={},model=r.Instance.new("Model")}
local world=load("World").new()
local crates={}
local scale=load("Mathx").S
local function localFrame(p)
 return p.CFrame.Rotation+(p.CFrame.Position/scale-V(0,room.y,0))
end
-- GardenArt emits native parts. All leaves and branches enter the same box checks.
load("BloomV2")(world,room,crates)
load("MapSurfaces")(room.model)
local solids={}
for _,p in room.model:GetDescendants() do
 if p:IsA("BasePart") and not p:IsDescendantOf(room.model.Caches) then
  local cf=localFrame(p)
  local b=load("World").makeBox(cf,p.Size/scale)
  b.label=p.Name
  table.insert(solids,b)
 end
end
local errors=0
local axes={r.Vector3.xAxis,r.Vector3.yAxis,r.Vector3.zAxis}
local function overlap(c,h,b)
 if b.minx>=c.X+h.X or b.maxx<=c.X-h.X or b.miny>=c.Y+h.Y or b.maxy<=c.Y-h.Y or b.minz>=c.Z+h.Z or b.maxz<=c.Z-h.Z then return false end
 local d=b.c-c
 local function apart(n)
  if n.Magnitude<.0001 then return false end
  local dist=math.abs(d:Dot(n))
  local a=h.X*math.abs(n.X)+h.Y*math.abs(n.Y)+h.Z*math.abs(n.Z)
  local t=b.hx*math.abs(n:Dot(b.r))+b.hy*math.abs(n:Dot(b.u))+b.hz*math.abs(n:Dot(b.b))
  return dist>=a+t-.0004*n.Magnitude
 end
 for _,axis in {b.r,b.u,b.b} do
  if apart(axis) then return false end
  for _,n in axes do if apart(axis:Cross(n)) then return false end end
 end
 return true
end
for i,c in crates do
 local center=localFrame(c.part).Position
 local bottom=center.Y-c.part.Size.Y/(scale*2)
 local high=center.Y+.77
 local checker=V(center.X,(bottom+high)/2+.001,center.Z)
 local half=V(.84,(high-bottom)*.5-.001,.84)
 local supported={}
 for _,b in solids do
  if math.abs(b.maxy-bottom)<.002 then
   for _,dx in {-.61,.61} do for _,dz in {-.61,.61} do
    local x,z=center.X+dx,center.Z+dz
    if b.minx<x and b.maxx>x and b.minz<z and b.maxz>z then supported[dx+dz*2]=true end
   end end
  end
  if overlap(checker,half,b) then
   errors+=1
   print(i,center,b.label,b.c,b.maxy)
  end
 end
 local count=0 for _ in supported do count+=1 end assert(count==4,"Unsupported crate "..i.." "..bottom)

end
print("Cache issues",errors)
assert(errors==0 and #crates==30)

-- Network updates carry raw damage. Verify colour, rigid motion, removal
-- and restoration using the actual client crate objects after surface repair.
load("Sounds").thud=function() return {} end
load("Audio").player=function() return {play=function() end} end
local effectCount=0
load("Fx").drop=function() effectCount+=1 end
local limit=load("Rules").CRATE_HP
local view=load("Crates").new(crates)
for id,c in view.list do
 for _,hp in {limit-1,math.floor(limit*.5),1} do
  view:set(id,hp)
  for _,look in c.looks do
   local color=look.piece.Color
   assert(color.R>=look.color.R*.76 and color.G>=look.color.G*.76 and color.B>=look.color.B*.76)
  end
 end
 view:step(1/60)
 local first=c.looks[1]
 local delta=first.piece.CFrame.Position-first.home.Position
 for _,look in c.looks do
  assert((look.piece.CFrame.Position-look.home.Position-delta).Magnitude<.0001)
 end
 view:set(id,0)
 assert(c.box.off)
 for _,look in c.looks do assert(look.piece.Transparency==1) end
 view:step(.25)
 view:set(id,limit)
 assert(not c.box.off)
 for _,look in c.looks do
  assert(look.piece.CFrame==look.home and look.piece.Transparency==look.transparency)
  assert(look.piece.Color==look.color)
 end
end
assert(effectCount==16*#crates)
print("Damage, shake, destruction and respawn OK",#crates)
