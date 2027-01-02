-- Cosmetic only. Positions in metres, limited to nearby shots.
local Arsenal=require(script.Parent.Arsenal)
local S=require(script.Parent.Mathx).S
local V=Vector3.new
local live, pool = {}, {}
local rng=Random.new()
local sizes={rifles={.065,.017},small={.038,.016},pistols={.04,.019},shotguns={.076,.027},machine={.081,.021},marksman={.09,.022},heavy={.138,.052}}
-- у револьвера гильзы остаются в барабане до перезарядки
local skip={hunter=true,bow=true,crossbow=true,katana=true,rpg=true,flamethrower=true,railgun=true}
local function emit(kind,cf,side)
 if skip[kind] or #live>=48 or (workspace.CurrentCamera.CFrame.Position-cf.Position*S).Magnitude>30*S then return end
 local group=Arsenal.category(kind)
 local size=sizes[group]
 if not size then return end
 local shell=group=="shotguns"
 local sign=if (kind=="uzis" or kind=="duals") and side==2 then -1 else 1
 local origin=cf*V(.065*sign,.048,-.074)
 local e=table.remove(pool)
 if not e then
  local body=Instance.new("Part")
  body.Name="Casing"
  body.Shape=Enum.PartType.Cylinder
  body.Material=Enum.Material.Metal
  body.CanCollide=false body.CanQuery=false body.CanTouch=false body.Anchored=true body.CastShadow=false
  local cap=body:Clone()
  cap.Color=Color3.fromRGB(241,197,107)
  cap.Parent=body
  e={body=body,cap=cap}
 end
 local body,cap=e.body,e.cap
 body.Transparency=0 cap.Transparency=0
 body.Color=if shell then Color3.fromRGB(182,46,36) elseif kind=="launcher" then Color3.fromRGB(106,122,102) else Color3.fromRGB(225,172,80)
 body.Size=V(size[1],size[2],size[2])*S
 body.CFrame=CFrame.new(origin*S)
 cap.Size=V(size[1]*.19,size[2]*1.12,size[2]*1.12)*S
 e.offset=CFrame.new(-size[1]*S*.42,0,0)
 cap.CFrame=body.CFrame*e.offset
 body.Parent=workspace
 e.t,e.p,e.rot=0,origin,rng:NextNumber(13,25)
 e.v=cf.RightVector*sign*rng:NextNumber(1.35,2.6)+V(0,rng:NextNumber(1.1,2.35),0)-cf.LookVector*.65
 table.insert(live,e)
end
local function step(dt)
 for i=#live,1,-1 do
  local e=live[i]
  e.t+=dt
  local t=e.t
  if t>.68 then
   e.body.Parent=nil
   table.insert(pool,e)
   live[i]=live[#live]
   live[#live]=nil
   continue
  end
  local pos=e.p+e.v*t-V(0,6*t*t,0)
  e.body.CFrame=CFrame.new(pos*S)*CFrame.Angles(0,e.rot*t,t*12)
  e.cap.CFrame=e.body.CFrame*e.offset
  if t<=.48 then continue end
  local fade=math.clamp((t-.48)*5,0,1)
  e.body.Transparency=fade e.cap.Transparency=fade
 end
end
return {emit=emit,step=step}
