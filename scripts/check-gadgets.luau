local load=require("./test-runtime")
local r=require("@lune/roblox")
local V=r.Vector3
local P=load("Profiles")
load("Perks").STEP.vampire=.15
local Match=load("Match")
local World=load("World")
local store={}
function store:GetAsync(key) return self[key] end
function store:UpdateAsync(key,transform)
	local value=transform(self[key])
	if value then self[key]=value end
	return value
end
local profiles=setmetatable({store=store},P)
local function read()
	local p=P.blank()
	profiles:load(1,p,function()end)
	assert(p.loaded and p.persistent)
	return p
end
local profile=read()
profile.xp=518 profile.skulls=173 profile.loaded=true
local user={UserId=1}
local actor={id=1,kind="player",player=user,pos=V.zero,yaw=0,alive=true,loadout=profile.loadout,
	specs={},tokens={rifle=12},kills=0,profile=profile,hp=100,max_hp=100,
	shield=100,max_shield=100,perks={stack=function() return 0 end,more=function() return 1 end,mag_extra=function()return 0 end},
	rounds={},safe=0,slot=1,calm=0,potions=5,potion_timer=0,guard=1000}
local enemy={id=2,kind="bot",pos=V.new(0,0,-10),alive=true,safe=0,hp=100,shield=0,history={}}
local function noop() end
local m=setmetatable({world=World.new(),actors={actor,enemy},time=1,
	send={others=noop,all=noop,to=noop},drop_skull=noop,progress={on_kill=noop,on_crate=noop}},Match)
m:arm(actor)
m:message(user,"preset","save",1,"chain","ninja")
profiles:save(1,profile,true)
actor.profile=read()
assert(actor.profile.presets["1"].gadget=="chain" and actor.profile.xp==518 and actor.profile.skulls==173)
m.time=2
m:message(user,"preset","load",1)
assert(actor.profile.settings.utility=="chain" and actor.profile.settings.talent=="ninja")
profiles:save(1,actor.profile,true)
assert(read().xp==518 and read().skulls==173)
for i,slot in {2,3} do
	m.time+=.5
	actor.profile.loadout[1],actor.profile.loadout[2]=actor.profile.loadout[2],actor.profile.loadout[1]
	m:message(user,"preset","save",slot,if slot==2 then "perfect" else "blink",if slot==2 then "handling" else "none")
end
profiles:save(1,actor.profile,true)
actor.profile=read()
for i,utility in {"chain","perfect","blink"} do
	m.time+=.5
	m:message(user,"preset","load",i)
	assert(actor.profile.settings.utility==utility)
	assert(actor.profile.settings.talent==({"ninja","handling","none"})[i])
	assert(actor.profile.loadout[1]==(if i==2 then "shotgun" else "rifle"))
end
m.time=2
print("Profile round-trip, currency, XP and three kits passed")
actor.deployed=true
local function use(...)m:message(user,"ability",...) end
actor.gadget="adrenaline"
use("activate")
assert(actor.deferUntil==5 and actor.cooldowns.adrenaline==67)
m:damage(actor,50,enemy,enemy.pos,{gun="rifle"})
assert(actor.debt==30 and actor.shield==80)
m.time=5.1
m:step_players(.01)
assert(actor.shield==50 and actor.debt==0)
use("activate")
assert(actor.deferUntil==5)
m.time=70
use("activate")
m:damage(actor,20,enemy,enemy.pos,{gun="rifle"})
m:kill(enemy,actor,nil,{gun="rifle"})
assert(actor.debt==0 and actor.deferUntil==0)
actor.gadget="glitch"
use("activate")
assert(actor.evadeUntil==72 and actor.cooldowns.glitch==110)
actor.gadget="perfect"
actor.rounds.rifle=6
use("reload","rifle")
m.time+=actor.reloading.duration*.62
use("perfect","rifle")
assert(actor.rounds.rifle==0 and actor.buffUntil==m.time+5 and actor.cooldowns.perfect==m.time+25)
actor.gadget="vamp"
actor.hp=50
m.time+=6
enemy.hp=100 enemy.alive=true
local function shoot()
	m:shot(actor,"rifle",{enemy.pos},{{2,0,1,0,enemy.pos}},{})
end
shoot()
assert(actor.hp==50)
actor.rounds.rifle=actor.specs.rifle.mag-1
shoot()
assert(actor.hp>50)
actor.gadget="chain"
enemy.hp=1
shoot()
assert(actor.rounds.rifle==0 and not enemy.alive)
local box=m.world:add(r.CFrame.new(0,0,-1),V.one)
m.crates={{box=box,at=V.new(0,0,-1),hp=100}}
use("kick")
assert(box.off and m.crates[1].hp==0)
print("Five gadgets, debt settlement and cancellation, kick passed")
local icons=load("PerkIcons")
local count=0
for _,paths in icons do assert(#paths>0) count+=1 end
assert(count==16)
print("16 SVG glyphs loaded")
local preview=load("Previews")
for id in load("GadgetRules").extra do
	local view=preview.icon(id,nil,1.7)
	assert(view:FindFirstChildOfClass("Camera") and #view:FindFirstChildOfClass("WorldModel"):GetChildren()>0,id)
	view:Destroy()
end
print("Gadget viewports passed")
local arena=load("Arena")
local world=World.new()
arena.build(world,{})
local range=world.rooms[arena.RANGE]
assert(#range.targets==12)
local spawn=V.new(0,range.y+1,8)
for _,target in range.targets do
	assert(not world:raycast(spawn,target.pos),"obstructed dummy")
end
print("12 unobstructed target lanes passed")
