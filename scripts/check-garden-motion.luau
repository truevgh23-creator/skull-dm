local r=require("@lune/roblox")
local load=require("./test-runtime")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local V,CF=r.Vector3.new,r.CFrame
local S=load("Mathx").S
local rooms={y=600,spawns={},model=r.Instance.new("Model")}
local world=load("World").new()
local images,batches={},{}
local service={IsServer=function() return false end}
function service:CreateEditableImage(t)
 local image={}
 function image:WritePixelsBuffer(_,size,pixels)
  assert(size==t.Size and buffer.len(pixels)==65536)
  images[#images+1]=pixels
 end
 return image
end
local function run(name)
 local env={
  Instance={new=function(name) if name=="Texture" then return {} end return r.Instance.new(name) end},
  game={GetService=function() return service end},
  Color3=r.Color3,CFrame=r.CFrame,Vector3=r.Vector3,Vector2=r.Vector2,
  Content={fromObject=function(i)return i end},Enum=r.Enum,
  script={Parent=setmetatable({},{__index=function(_,k)return k end})},require=load,
  workspace={BulkMoveTo=function(_,parts,frames)
   assert(#parts==30 and #frames==30)
   local pivot=V(26,602.04,-12.62)*S
   for i,p in parts do
    assert(p.Name=="Waterwheel" and not p.CanCollide)
    assert(math.abs((p.CFrame.Position-pivot).Magnitude-(frames[i].Position-pivot).Magnitude)<.002)
   end
   table.insert(batches,frames[1].Position)
  end},
 }
 return luau.load(fs.readFile("src/client/"..name..".luau"),{environment=env})()
end
run("BloomV2")(world,rooms,{})
local finishes=run("GardenFinishes")
finishes.prepare()
finishes.prepare()
assert(#images==4)
for i,pixels in images do
 for j=1,i-1 do assert(buffer.tostring(pixels)~=buffer.tostring(images[j])) end
end
for _,p in rooms.model:GetDescendants() do if p:IsA("BasePart") then p.Position=p.CFrame.Position end end
local textures=finishes.apply(rooms.model)
assert(textures>150 and textures<500)
service.CreateEditableImage=function()return nil end
local limited=run("GardenFinishes")
limited.prepare()
assert(limited.apply(rooms.model)==0)
rooms.mill(1,V(0,0,0))
assert(#batches==0)
for i=1,120 do rooms.mill(1/120,V(26,601,-9)*S) end
assert(#batches==30 and (batches[1]-batches[30]).Magnitude>.5)
print("Wheel: 30 updates at 120 fps, culled at distance, 4 finishes",textures,"surfaces, native fallback OK")
-- Run beneath the roof in both directions, including at slide speed.
for _,x in {-29.1,-25,-22} do
 for _,sign in {-1,1} do
  local body={pos=V(x,600.951,24.7-sign*5),radius=.4,height=1.9,on_floor=true,floor_normal=V(0,1,0)}
  for i=1,45 do
   body.vel=V(0,0,sign*14)
   world:move(body,1/60)
   assert(body.on_floor)
  end
  assert((body.pos.Z-24.7)*sign>5)
 end
end
for x=-30.7,-19.3,.14 do
 local p=V(x,609,24.7)
 local hit=world:raycast(p,p-V(0,6,0))
 assert(hit and hit.normal.Y>.7,"Roof not walkable")
end
print("6 arcade passes and vaulted roof OK")
