local load=require("./test-runtime")
local roblox=require("@lune/roblox")
local V,CF=roblox.Vector3,roblox.CFrame
local a,skins,guns=load("Arsenal"),load("Skins"),load("Guns")
local unique,patterns,count={},{},0
for _,id in a.ORDER do
 local pair=skins.signature.byGun[id]
 assert(#pair==5,id)
 for _,skin in pair do
  assert(not unique[skin.name])
  unique[skin.name]=true
  if skin.cut then
   local pattern=skin.cut.."/"..skin.motif
   assert(not patterns[pattern],skin.name)
   patterns[pattern]=true
   count+=1
  end
  assert(skins.selected(id,skin.code)==skin.code)
  assert(skins.selected(if id=="ak" then "rifle" else "ak",skin.code)==1)
 end
 local move,shift=guns.flourish(id,.325)
 assert(move.Magnitude+shift.Magnitude>.01,id)
end
assert(count==84)
local world=load("World").new()
local arena=load("Arena")
arena.build(world,{})
local room=world.rooms[arena.RANGE]
local player={body={pos=V.new(-6,501,8)},rangeHud={}}
local s=load("Mathx").S
local target=room.targets[7]
local cam={}
for i=1,920 do
 cam.CFrame={Position=player.body.pos*s,LookVector=(target.pos-player.body.pos).Unit}
 arena.practice(room,1/60,player,cam)
 for _,t in room.targets do
  for _,hit in t.boxes do
   assert(math.abs(hit.c.X-t.pos.X)<.001 and math.abs(hit.maxx-hit.hx-t.pos.X)<.001)
  end
 end
end
assert(room.lock>14.9 and not room.tracking,tostring(room.lock)..'  '..tostring(room.tracking)..'  '..tostring(cam.CFrame.LookVector)..' '..tostring(target.pos))
player.body.pos=V.new(12.75,501.6,6)
arena.practice(room,.1,player,cam)
assert(room.lap)
player.body.pos=V.new(12.75,502.25,-49)
arena.practice(room,.1,player,cam)
assert(player.rangeHud.drill:find("FINISH"))
print("OK finishes, reloads, practice, tracking and moving hit volumes")
local Match=load("Match")
local events={}
local function record(key,...) events[key]={...} end
local actors={}
local match=setmetatable({time=5,world=world,arena=4,actors=actors,darts={},skulls={},skull_id=0,
 send={all=record,to=function(_,...) record(...) end,fast=function(packet) events.packet=packet end},
 progress={on_kill=function() end},send_profile=function()end},Match)
load("Perks").new=function()return {pending=0} end
local function user(id)
 local p=match:add_actor(id,"player","Tester"..id)
 p.player={UserId=id}
 p.deployed=true p.alive=true p.pos=V.new(0,501,8) p.tools={} p.profile={skulls=0,loaded=true,mods_owned={},weaponXP={}}
 return p
end
local p=user(923609791)
local q=user(9)
local r=user(11)
match:message(q.player,"admin","dummy",true)
assert(not events.join)
match:message(p.player,"admin","dummy",true)
local bot=actors[events.join[1].id]
assert(bot.anchor==p.pos)
match:snapshot()
local list=load("Net").unpack(events.packet)
local found=false
for _,entry in list do if entry.id==bot.id then found=true end end
assert(found)
p.flags=load("Net").WALL
p.fx=3
p.pos+=V.new(0,0,2)
match:damage(bot,200,p,p.pos,{head=true,gun="rifle"})
assert(not bot.alive and events.style[1][1]=="WALLRIDER" and events.style[1][2]=="HEADSHOT")
assert(p.kills==0 and p.profile.skulls==0 and events.death[9]==3 and events.death[10])
p.deployed=false q.deployed=false r.deployed=false
match:step_players(12)
assert(bot.alive and bot.pos==bot.anchor and bot.shield==100 and bot.hp==100)
p.deployed=true q.deployed=true r.deployed=true
match.time+=2
match:message(p.player,"admin","dummy",false)
assert(not actors[bot.id])
match:damage(q,40,r,r.pos,{gun="rifle"})
match:damage(p,125,q,q.pos,{gun="rifle"})
p.kills=29
p.assists=4 p.deaths=7
match:damage(q,165,p,p.pos,{gun="rifle"})
assert(events.recap[1]==2 and events.recap[2]==125 and events.recap[3]==75)
assert(events.recap[4]==30 and events.recap[5]==7 and events.recap[6]==4)
assert(r.assists==1 and p.kills==30 and #events.finale[5]==3)
assert(events.finale[5][1].k==30 and events.finale[6] and events.finale[7]==4)
match.finale=nil p.cinematic=false
match:start_finale(p)
assert(not events.finale[6] and match.finale.left<6)
print("OK F4 access, respawn, style, damage recap, assists, podium and victory toggle")

match.finale=nil
p.cinematic,p.victoryScene=true,2
match:start_finale(p)
assert(events.finale[8]==2)
match.finale=nil match.arena=1
match:start_finale(p)
assert(events.finale[8]==2)
for _,id in {1,3,4,5,6,7} do
	match.finale=nil
	p.victoryScene=id
	match:start_finale(p)
	assert(events.finale[8]==(if id==3 then 3 else 2))
end
print("OK Petal Ascension, Aura Farm and legacy scene fallback")
