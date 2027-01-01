-- Exercise local cosmetics with a synthetic frame clock and offline Roblox instances.
local load=require("./test-runtime")
local roblox=require("@lune/roblox")
local fs,luau=require("@lune/fs"),require("@lune/luau")
local V,CF=roblox.Vector3,roblox.CFrame
local bursts=0
roblox.implementMethod("ParticleEmitter","Emit",function(_,n) bursts+=n end)
local root=roblox.Instance.new("Folder")
local camera=roblox.Instance.new("Camera")
camera.Name="CurrentCamera"
camera.CFrame=CF.identity
camera.Parent=root
local callbacks={}
local function connect(_,fn)
 callbacks[fn]=true
 return {Disconnect=function() callbacks[fn]=nil end}
end
local function run(name)
 local env={game=root,workspace=root,heartbeat={Connect=connect},Vector3=V,Vector2=roblox.Vector2,UDim2=roblox.UDim2,
 CFrame=CF,Enum=roblox.Enum,Instance=roblox.Instance,Color3=roblox.Color3,
 script={Parent=setmetatable({},{__index=function(_,k)return k end})},require=load,
 Random={new=function()return {NextNumber=function(_,a,b)return (a+b)/2 end}end}}
 local s=fs.readFile("src/client/"..name..".luau")
 s=s:gsub('game:GetService%("RunService"%).Heartbeat','heartbeat')
 s=s:gsub("workspace.CurrentCamera.ViewportSize","Vector2.new(1920,1080)")
 s=s:gsub("workspace.CurrentCamera.CFrame.Position","Vector3.zero")
 return luau.load(s,{environment=env,debugName=name})()
end
local fx=run("Finishers")
for _,id in {1,2,3,4,6,7,8,"glacier","sunfall","volt"} do
 local gui=roblox.Instance.new("Frame")
 gui.Parent=root
 fx.preview(gui,id)
 fx.world(V.zero,id)
 for i=1,61 do
  for fn in callbacks do fn(.04) end
  if i==20 then assert(root:FindFirstChildWhichIsA("ParticleEmitter",true) or root:FindFirstChildWhichIsA("Trail",true)) end
 end
 gui.Parent=nil
 for fn in callbacks do fn(.04) end
 assert(next(callbacks)==nil and #root:GetChildren()==1)
end
-- FX follow the animated torso, even below the standing pivot.
local rig=load("Stickman").new()
local origin=CF.new(4,12,-2)*CF.Angles(0,1,0)
for _,slide in {0,1} do
 rig:animate(.16,V.zero,0,slide,0)
 local p=fx.center(rig,origin,origin.Position)
 assert(p==rig.torso:world(origin).Position and fx.center(rig,origin,V.zero)==V.zero)
 fx.world(p,2)
 local carrier=assert(root:FindFirstChild("Local VFX",true))
 assert((carrier.CFrame.Position-p*load("Mathx").S).Magnitude<.0001)
 assert(math.abs(carrier:FindFirstChildWhichIsA("ParticleEmitter",true).Brightness-1.48)<.001)
 for i=1,37 do for fn in callbacks do fn(.04) end end
 assert(not next(callbacks) and #root:GetChildren()==1)
end
fx.world(V.zero,5)
assert(not next(callbacks) and #root:GetChildren()==1)
local casings=run("Casings")
for _,id in load("Arsenal").ORDER do casings.emit(id,CF.identity) end
assert(#root:GetChildren()>15)
for _=1,50 do casings.step(.02) end
assert(#root:GetChildren()==1)
print("OK seven selectable + three built-in effect cycles, effect cleanup and casing lifetime")
local Finale=run("Finale")
load("Fx").clear=function()end
local set=setmetatable({folder=roblox.Instance.new("Folder"),podium={}},Finale)
for rank=1,3 do table.insert(set.podium,{skin=rank,name="TEST",k=30-rank,d=2,a=1}) end
load("Node").render=function(node)
 local count=0
 node:walk(CF.identity,V.one,true,function()count+=1 end)
 assert(count>20)
end
for i=1,8 do
 local view,fov=set:standings(.016)
 assert(fov==36 and view.Position.Y>800)
end
assert(#set.winners==3)
print("OK podium rigs and poses")

-- Synthetic playback uses the actual rig, animation keys and scene camera.
local no=function()end
local fxModule=load("Fx")
for _,id in {"bit","flash","lightning","clear","smoke"} do fxModule[id]=no end
load("Finishers").world=no
local nodes=load("Node")
nodes.render=function(node)
 node:walk(CF.identity,V.one,true,function(_,cf)
  assert(cf.Position.Magnitude<2000,"bad actor transform")
 end)
end
local sound={play=no,stop=no}
local scene=setmetatable({
 sounds={sting=sound,boom=sound,riser=sound,crush=sound,slam=sound},
 ctx={world={raycast=no},others={set_hidden=no},hud={set_visible=no}},
},Finale)
local world=load("World").new()
local arena=load("Arena")
arena.build(world,{})
local room=world.rooms[arena.BLOOM]
scene.ctx.world=world
local canvas={rect=no,edge=no,text=no,w=1280,h=720}
for i,id in {2,1,1,2,2,1} do
 local room=if i>4 then world.rooms[arena.BLOOM_V2] else room
 scene:start("Test",true,1,{},nil,true,room,id,true)
 assert(scene.active and scene.preview and (scene.garden~=nil)==(id==2))
 local blocked,peak,lit,crest=0,0,false,0
 for n=1,if id==2 then 310 else 306 do
  local cam,fov=scene:step(1/30)
  scene:draw(canvas)
  local carrier=scene.vfx.root
  peak=math.max(peak,#carrier:GetDescendants())
  if carrier:FindFirstChildWhichIsA("Beam",true) then lit=true end
  if id==1 and scene.echoAt and scene.echo.viewFade<.1 then
   crest+=1
   local delta=scene.echoAt-cam.Position
   -- Compare the aim point directly. The bundled offline CFrame.lookAt
   -- uses a different handedness from the Roblox camera.
   local eye,target=scene:view()
   assert(delta.Unit:Dot((target-eye).Unit)>math.cos(math.rad(fov*.5)))
   if world:raycast(cam.Position,scene.echoAt) then blocked+=1 end
  end
  if id==2 then
   local hit=world:raycast(cam.Position,scene.root_cf.Position+V.new(0,.5,0))
   if hit then blocked+=1 end
  end
  assert(cam.Position.Y>room.y-10 and cam.Position.Y<room.y+50 and fov>20 and fov<90)
 end
 if id==1 then assert(crest>=26 and scene.scattered and not scene.echoAt) end
 assert(blocked==0,'occluded frames '..blocked)
 assert(lit and peak<490,"effect count "..peak)
 print("peak FX descendants",id,peak)
 scene:stop()
 assert(not scene.vfx and not root:FindFirstChild("Finale"))
 assert(not scene.active and not scene.preview and not scene.garden and not scene.pieces)
end
print("OK repeated local previews, animation curves and return")

local show,anchor=load("Marks").bars(root,V.zero,"tester")
local billboard=anchor:FindFirstChildOfClass("BillboardGui")
assert(billboard.Adornee==anchor)
show(1,1,true,100,100,true)
local label=billboard:FindFirstChildWhichIsA("TextLabel",true)
assert(label.Text=="PROTECTED")
show(1,1,true,100,100,false)
assert(label.Text=="tester")
for i=0,20 do
 show(math.max(0,1-i/10),1-i/20,true,100,100)
 assert(billboard.Size==roblox.UDim2.fromOffset(86,40))
 local shield=billboard:FindFirstChild("Shield",true)
 local health=billboard:FindFirstChild("Health",true)
 assert(shield.Size.Y.Offset==5 and shield.Position.Y.Offset+5<health.Position.Y.Offset)
 assert(math.abs(shield.Fill.Size.X.Scale-math.max(0,1-i/10))<.001)
 assert(math.abs(health.Fill.Size.X.Scale-(1-i/20))<.001)
end
local net=load("Net")
local a={id=7,pos=V.zero,yaw=0,pitch=0,model_yaw=0,flags=0,slot=1,lean=0,hp=100,max_hp=100,max_shield=115}
for _,armor in {115,30,0,60,115} do
 a.shield=armor
 local entry=net.unpack(net.pack({a},1,1,1.25))[1]
 show(entry.shield/entry.max_shield,1,true,entry.max_shield,100)
 local bar=billboard:FindFirstChild("Shield",true)
 assert(math.abs(bar.Fill.Size.X.Scale-armor/115)<.001 and billboard.Enabled)
end
show(0,0,false)
assert(not billboard.Enabled)
local previews=load("Previews")
for _,id in load("Arsenal").ORDER do
 local view=previews.icon(id,{},2,true)
 local camera=view:FindFirstChildWhichIsA("Camera")
 assert(camera.CFrame.RightVector:Dot(-V.zAxis)>.999,id)
 view:Destroy()
end
local service=load("RunService")
function service:GetTextSize(text,size,font) return roblox.Vector2.new(#text*size*.57,size) end
local Hud=load("Hud")
for _,wide in {800,1280,1920} do
 local hud=setmetatable({fingers=function()return false end,kills={},lines={}},Hud)
 local card={w=wide,h=700,line=no}
 local textCount,badgeCount=0,0
 function card:circle() badgeCount+=1 end
 function card:line() badgeCount+=1 end
 function card:rect(x,y,w,h,_,_,kind)
  if kind=="feed" then
   assert(math.abs(x+w-self.w+16)<.01)
   self.left=x
  elseif not kind then badgeCount+=1 end
  return {object=roblox.Instance.new("Frame")}
 end
 function card:text(x,y,_,_,_,_,_,w)
  assert(x>=self.left and x+w<=self.w-25)
  textCount+=1
 end
 hud:kill_line("stokov","Practice NPC","rifle",false,true,false)
 hud:killfeed(card,.1,0,350)
 assert(textCount==2 and badgeCount==0)
 hud:kill_line("LONGPLAYERNAME123456","LONGPLAYERNAME987654","rifle",true,true,false)
 hud:killfeed(card,.2,0,350)
 assert(textCount==6 and badgeCount>=18)
end
print("OK fixed bars, feed and headshot mark")

-- Exercise full F4 scenes with the real HUD, including cancellation and replay.
local demoHud=setmetatable({weapon={player={}},set_visible=no},Hud)
scene.ctx.hud=demoHud
local text={}
local screen={w=1280,h=720,rect=no,edge=no,line=no,circle=no,
 text=function(_,x,y,line) text[line]=true end}
for _,id in {1,2,0,1,0} do
 table.clear(text)
 local restored=0
 local kind=if id==0 then "death" else "victory"
 scene:startDemo(kind,"Tester",1,{},room,id,function() restored+=1 end)
 assert(scene.active and scene.demo and scene.preview)
 for _=1,math.floor(scene.demo.duration*30)-1 do
  local cam,fov=scene:step(1/30)
  scene:draw(screen)
  assert(fov>20 and fov<90 and cam.Position.Magnitude<900)
 end
 if id==0 then
  assert(text["ELIMINATED BY"] and text.Rook and text["Assault Rifle"])
  assert(text["KILLER     24 K     8 D     5 A"] and not text["MATCH LEADERS"])
 else
  assert(text["30 KILLS"] and text["MATCH LEADERS"] and text["NEXT  /  MATCH LEADERS"])
  assert(#scene.winners==3 and text.Tester and text.Rook and text.Echo)
 end
 scene:stop()
 scene:stop()
 assert(restored==1 and not scene.demo and not scene.active and not scene.set)
 assert(not root:FindFirstChild("Finale"))
end
scene:startDemo("victory","Tester",1,{},room,1,no)
scene:step(.025)
scene:stop()
assert(not scene.demo and not scene.active and not root:FindFirstChild("Finale"))
print("OK F4 finale, podium, mock death, K/D/A and cancellation")
