local r=require("@lune/roblox")
local fs,luau=require("@lune/fs"),require("@lune/luau")
local V,CF=r.Vector3,r.CFrame
local root=r.Instance.new("Folder")
local P=luau.load(fs.readFile("src/client/Projection.luau"),{environment={
 Vector3=V,Vector2=r.Vector2,UDim2=r.UDim2,Enum=r.Enum,Instance=r.Instance,workspace=root,
}})()
P.init(root)
local gui=r.Instance.new("BillboardGui")
gui.Enabled=true gui.Size=r.UDim2.fromOffset(86,40) gui.MaxDistance=600
local anchor=r.Instance.new("Part")
anchor.Parent=root
gui.Parent=anchor
P.bind(gui,anchor)
local box=gui.Content
local count=0
for _,size in {r.Vector2.new(1920,1080),r.Vector2.new(2560,1440),r.Vector2.new(2342,1080)} do
 for _,ratio in {4/3,5/4,16/10} do
  local s=ratio*size.Y/size.X
  for _,fov in {48,78,100} do
   local tangent=math.tan(math.rad(fov)*.5)
   local f=math.deg(2*math.atan(tangent*s))
   for pitch=-65,65,2 do
    local cf=CF.new(21,3,7)*CF.Angles(0,.39,0)*CF.Angles(math.rad(pitch),0,0)
    P.begin(cf,f,s,size)
    local target=cf*V.new(2,.7,-18)
    anchor.Position=target
    P.draw()
    local px=box.Position
    assert(box.Visible and box.Parent==root.WorldLabels)
    assert(math.abs(px.Y.Offset-(size.Y*.5-.7*size.Y/(36*tangent)))<.52)
    assert(math.abs(px.X.Offset-(size.X*.5+2*size.Y/(36*s*tangent)))<.52)
    local fixed=V.new(18,3,-27)
    local delta=fixed-cf.Position
    local y=size.Y*.5*(1-delta:Dot(cf.UpVector)/(delta:Dot(cf.LookVector)*tangent))
    assert(math.abs(P.point(fixed).Y-y)<.03)
    count+=1
   end
  end
 end
 gui.Enabled=false P.draw() assert(not box.Visible)
 gui.Enabled=true P.begin(CF.identity,75,1,size) P.draw()
 assert(box.Parent==gui and box.Visible and not root.WorldLabels.Enabled)
end
P.release(anchor)
print("OK pitch sweeps and native reset",count)
