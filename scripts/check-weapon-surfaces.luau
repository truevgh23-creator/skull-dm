local load=require("./test-runtime")
local r=require("@lune/roblox")
local G,A,Node=load("Guns"),load("Arsenal"),load("Node")
local S=load("WeaponSurfaces")
local total,after,sets=0,0,0
local patterns={}
local mods=load('Mods')
for _,id in A.ORDER do
 local parts=G[id](Node.new(),r.Color3.new(1,1,1))
 G.attach(parts,id,{})
 local root=parts.node
 local before=S.count(root)
 S.fit(root)
 local remaining=S.count(root)
 total+=before after+=remaining
 local skins=load("Skins")
 local function check(skin,mastery)
  root.finish=mastery
  skins.paint(root,skin)
  assert(#root.paintMarks>0,id)
  local risks=S.count(root,true)
  assert(risks==0,id.." "..skin.." "..tostring(mastery).." risks "..risks)
  for _,n in root.paintMarks do
   assert(n.cosmetic and n.size.Y>0 and n.size.Z>0)
  end
 end
 check(1,"kintsugi")
 assert(#root.paintMarks>=22)
 for i=2,#skins.GUNS do check(i) end
 for _,look in skins.signature.byGun[id] do
  check(look.code)
  if look.cut then
   -- Compare relief geometry without relying on gun dimensions or paint.
   local parts={}
   for _,mark in root.paintMarks do
    local v=mark.cf.UpVector
    table.insert(parts,string.format("%.3f/%.3f/%.3f",mark.size.Y/mark.size.Z,v.Y,v.Z))
   end
   local key=table.concat(parts,",")
   assert(not patterns[key],look.name.." repeats "..tostring(patterns[key]))
   patterns[key]=look.name
  end
 end
 for _,k in {"kintsugi","prism","eclipse"} do check(1,k) end
 root.finish=nil
 skins.paint(root,1)
 assert(#root.paintMarks==0 and S.count(root)==0)
 for i=1,5 do
  local equipped={}
  for _,slot in mods.SLOTS do
   local choices=mods.options(id,slot.id)
   if #choices>0 then equipped[slot.id]=choices[(i-1)%#choices+1] end
  end
  G.attach(parts,id,equipped)
  check(1,"kintsugi")
  for j=3,5 do check(skins.signature.byGun[id][j].code) end
  assert(S.count(root)==0,id)
  sets+=1
 end
end
print("surface risks",total,"after",after,"attachment sets",sets)
assert(after==0)
local profiles,mods,skins=load("Profiles"),load("Mods"),load("Skins")
local p=profiles.blank()
p.loaded=true
local actor={profile=p,deployed=true}
local m=setmetatable({actors={[1]=actor},look_of=function() end,send_profile=function()end,profiles={save=function()end},time=1},load("Match"))
local function message(...) m:message({UserId=1},...) end
for _,id in A.ORDER do
 local pair=skins.signature.byGun[id]
 local rank,buy=pair[1],pair[2]
 local function use(look)
  message("look",1,{[id]=look.code},{})
  return actor.gun_skin[id]==look.code
 end
 p.skulls=buy.price
 p.owned[id]=false
 message("buy_skin","weapon",buy.code)
 assert(p.skulls==buy.price and not use(buy))
 p.owned[id]=true
 message("buy_skin","weapon",rank.code)
 assert(not use(rank) and not use(buy) and p.skulls==buy.price)
 p.weaponXP[id]=mods.threshold(rank.rank)-1
 assert(not use(rank))
 p.weaponXP[id]+=1
 assert(use(rank))
 p.skulls*=2
 message("buy_skin","weapon",buy.code)
 message("buy_skin","weapon",buy.code)
 assert(use(buy) and p.skulls==buy.price)
 for j=3,5 do
  local item=pair[j]
  p.skulls=item.price or 300
  p.weaponXP[id]=0
  assert(not use(item))
  message("buy_skin","weapon",item.code)
  if item.rank then
   assert(not use(item) and p.skulls==300)
   p.weaponXP[id]=mods.threshold(item.rank)
  else
   assert(p.skulls==0)
  end
  assert(use(item))
 end
end
for n=0,9 do
 message("deploy",1,{},{},false,nil,nil,n)
 assert(actor.fx==(if n==9 then 0 else n))
end
print("OK mastery and skull purchases, duplicate and invalid requests, FX selection")
