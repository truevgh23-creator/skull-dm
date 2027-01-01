-- Weapon-local measurements in metres. Only the renderer gets these offsets.
-- Compare rectangles with parallel outward normals, including rotated bevels.
local V=Vector3.new
local axes={V(1,0,0),V(0,1,0),V(0,0,1)}
local abs,max,round=math.abs,math.max,math.round
local gap,edge=.00075,.00032
local function apart(a,b,d,axis)
 return abs(d:Dot(axis))+edge >= abs(a.u:Dot(axis))+abs(a.v:Dot(axis))+abs(b.u:Dot(axis))+abs(b.v:Dot(axis))
end
local function overlaps(a,b)
 local d=a.c-b.c
 return not (apart(a,b,d,a.x) or apart(a,b,d,a.y) or apart(a,b,d,b.x) or apart(a,b,d,b.y))
end
local function pass(root,apply,checkInlays)
 local groups={}
 local order=0
 local function collect(parent,base)
  for _,p in parent.children do
   local inlay=checkInlays and p.role=="inlay" and not p.oval
   if (p.cosmetic and not inlay) or p.role=="hand" then continue end
   local cf=base*p.cf
   if #p.children>0 then collect(p,cf) end
   if not p.size or p.alpha>=.99 or (p.primitive and not inlay) then continue end
   order+=1
   local span=(p.size+(p.visualGrow or Vector3.zero))*.5
   local center=cf*(p.visualShift or Vector3.zero)
   local r={span.X,span.Y,span.Z}
   local dirs={cf.RightVector,cf.UpVector,-cf.LookVector}
   for i,axis in dirs do
    if inlay and i~=1 then continue end
    local j,k=i%3+1,(i+1)%3+1
    local x,y=dirs[j],dirs[k]
    for side=-1,1,2 do
     local n=axis*side
     local key=(round(n.X*10000)*21000+round(n.Y*10000))*21000+round(n.Z*10000)
     local group=groups[key]
     if not group then group={} groups[key]=group end
     local c=center+n*r[i]
     local depth=n:Dot(c)
     table.insert(group,{part=p,c=c,x=x,y=y,u=x*r[j],v=y*r[k],d=depth,level=round(depth*100000),
       area=r[j]*r[k],axis=axes[i],side=side,order=order})
    end
   end
  end
 end
 collect(root,CFrame.identity)
 local count,changes=0,{}
 for _,faces in groups do
  if #faces<2 then continue end
  table.sort(faces,function(a,b)
   if a.level~=b.level then return a.level<b.level end
   if a.area~=b.area then return a.area>b.area end
   return a.order<b.order
  end)
  local reach=-math.huge
  for i,f in faces do
   local destination=f.d
   -- Keep existing spacing where possible. Skip unoccupied depth intervals.
   for j=i-1,1,-1 do
    local other=faces[j]
    if other.limit<=f.d then break end
    if f.d-other.d<gap-.00001 and overlaps(other,f) then
     count+=1
    end
   end
   if apply and reach>f.d then
    repeat
     local previous=destination
     for j=i-1,1,-1 do
      local other=faces[j]
      if other.limit<=destination then break end
      if abs(other.out-destination)<gap-.000005 and overlaps(other,f) then
       destination=other.out+gap
      end
     end
    until previous==destination
   end
   f.out=destination
   reach=max(reach,destination+gap)
   f.limit=reach
   if apply and destination>f.d+.000005 then
    local p=f.part
    local delta=f.axis*(destination-f.d)
    p.visualGrow=(p.visualGrow or Vector3.zero)+delta
    p.visualShift=(p.visualShift or Vector3.zero)+delta*(.5*f.side)
    changes[p]=true
   end
  end
 end
 return count,changes
end
local module={}
function module.count(root,checkInlays)
 return (pass(root,false,checkInlays))
end
-- Armory creates a copy for every finish. Reuse an exact geometry match
-- (never the objects themselves). One entry per weapon bounds memory use.
local recent={}
function module.fit(root)
 if root.surfacesReady then return end
 local key=root.weaponKind
 local cached=recent[key]
 local records={}
 local match=cached~=nil
 local function reset(p)
  for _,child in p.children do
   if child.cosmetic or child.role=="hand" then continue end
   child.visualGrow,child.visualShift=nil,nil
   local r=cached and cached[#records+1]
   if match and (not r or r.cf~=child.cf or r.size~=child.size or r.alpha~=child.alpha or r.children~=#child.children) then
    match=false
   end
   table.insert(records,child)
   if #child.children>0 then reset(child) end
  end
 end
 reset(root)
 if match and #records==#cached then
  for i,node in records do
   node.visualGrow,node.visualShift=cached[i].grow,cached[i].shift
  end
 else
  for _=1,6 do
   local _,changes=pass(root,true)
   if not next(changes) then break end
  end
  if key then
   for i,node in records do
    records[i]={cf=node.cf,size=node.size,alpha=node.alpha,children=#node.children,grow=node.visualGrow,shift=node.visualShift}
   end
   recent[key]=records
  end
 end
 root.surfacesReady=true
end
return module
