local load=require("./test-runtime")
local r=require("@lune/roblox")
local V=r.Vector3
local P=load("Profiles")
local rules=load("GadgetRules")
local function verify(gadget,perk,expectedGadget,expectedPerk)
	local g,p=rules.normalize(gadget,perk)
	assert(g==expectedGadget and p==expectedPerk)
end
verify("chain","none","grapple","chain")
verify("perfect",nil,"grapple","perfect")
verify("chain","ninja","grapple","ninja")
verify("vamp","none","grapple","none")
verify({},false,"grapple","none")
for _,id in rules.perkOrder do
	assert(not table.find(rules.order,id))
	for _,gadget in rules.order do verify(gadget,id,gadget,id) end
end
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
m:message(user,"preset","save",1,"stim","ninja")
profiles:save(1,profile,true)
actor.profile=read()
assert(actor.profile.presets["1"].gadget=="stim" and actor.profile.xp==518 and actor.profile.skulls==173)
m.time=2
m:message(user,"preset","load",1)
assert(actor.profile.settings.utility=="stim" and actor.profile.settings.talent=="ninja")
profiles:save(1,actor.profile,true)
assert(read().xp==518 and read().skulls==173)
m.time+=.5
m:message(user,"preset","save",2,"impulse","chain")
assert(actor.profile.presets["2"].talent=="none")
actor.profile.xp=50000
for i,slot in {2,3} do
	m.time+=.5
	actor.profile.loadout[1],actor.profile.loadout[2]=actor.profile.loadout[2],actor.profile.loadout[1]
	m:message(user,"preset","save",slot,if slot==2 then "flash" else "blink",if slot==2 then "perfect" else "chain")
end
profiles:save(1,actor.profile,true)
actor.profile=read()
for i,utility in {"stim","flash","blink"} do
	m.time+=.5
	m:message(user,"preset","load",i)
	assert(actor.profile.settings.utility==utility)
	assert(actor.profile.settings.talent==({"ninja","perfect","chain"})[i])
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
actor.talent="chain"
actor.rounds.rifle=3
m:kill(enemy,actor,nil,{gun="rifle"})
assert(actor.debt==0 and actor.deferUntil==0 and actor.rounds.rifle==0)
verify("glitch","perfect","grapple","perfect")
assert(not rules.extra.glitch and not table.find(rules.order,"glitch"))
actor.rounds.rifle=6
use("reload","rifle")
m.time+=actor.reloading.duration*.62
use("perfect","rifle")
assert(actor.rounds.rifle==6 and not actor.cooldowns.perfect)
actor.talent="perfect"
use("reload","rifle")
m.time+=actor.reloading.duration*.62
use("perfect","rifle")
assert(actor.rounds.rifle==0 and actor.buffUntil==m.time+5 and actor.cooldowns.perfect==m.time+25)
assert(actor.cooldowns.adrenaline==135 and actor.gadget=="adrenaline")
actor.hp=50
m.time+=1
enemy.hp=100 enemy.alive=true
local function shoot()
	m:shot(actor,"rifle",{enemy.pos},{{2,0,1,0,enemy.pos}},{})
end
shoot()
assert(actor.hp==50)
actor.rounds.rifle=actor.specs.rifle.mag-1
shoot()
assert(actor.hp==50 and enemy.hp<100)
use("reload","rifle")
m.time+=actor.reloading.duration*.62
use("perfect","rifle")
assert(actor.rounds.rifle>0)
actor.talent="chain"
enemy.hp=1
shoot()
assert(actor.rounds.rifle==0 and not enemy.alive)
local box=m.world:add(r.CFrame.new(0,0,-1),V.one)
m.crates={{box=box,at=V.new(0,0,-1),hp=100}}
use("kick")
assert(not box.off and m.crates[1].hp==100)
m.time+=.21
m:step_players(.01)
assert(not box.off)
m.time+=.04
m:step_players(.01)
assert(box.off and m.crates[1].hp==0)
actor.talent="lining"
actor.shield,actor.hp=0,100
m:damage(actor,40,nil,nil,{gun="launcher"})
assert(actor.hp==70)
m:damage(actor,40,nil,nil,{gun="rifle"})
assert(actor.hp==30)
actor.talent="perfect"
actor.profile.loadout={"bow","crossbow","launcher"}
actor.shells={}
m:arm(actor)
for _,id in {"bow","crossbow"} do
	actor.tokens[id]=1
	m.time+=26
	m:launch(actor,id,1,V.zero,V.new(0,0,-25))
	assert(actor.rounds[id]==1)
	use("reload",id)
	m.time+=actor.reloading.duration*.62
	use("perfect",id)
	assert(actor.rounds[id]==0 and actor.buffUntil==m.time+5)
end
print("Gadgets, independent perks, damage, projectile reloads, timing and kick passed")
local icons=load("PerkIcons")
local count=0
for _,paths in icons do assert(#paths>0) count+=1 end
assert(count==15)
local regions={}
local pickupModule=require("@lune/luau").load(require("@lune/fs").readFile("src/client/Perks.luau"),{
	environment={Color3=r.Color3,script={Parent={Mathx="Mathx",Rules="Rules"}},require=load}
})()
assert(#pickupModule.LIST==count)
for _,entry in pickupModule.LIST do
	local pos,size=load("PerkArt").pickupRegion(entry[1])
	assert(size.X==96 and size.Y==96 and pos.X<480 and pos.Y<288 and not regions[tostring(pos)])
	regions[tostring(pos)]=true
end
print(count,"pickup regions and fallback glyphs loaded")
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

do
	for _,id in rules.perkOrder do
		local level=rules.required(id)
		assert(select(2,rules.normalize("impulse",id,level-1))=="none")
		assert(select(2,rules.normalize("impulse",id,level))==id)
	end
	local Impulse=load("Impulse")
	local world=World.new()
	world:add(r.CFrame.new(0,-.5,0),V.new(40,1,40))
	local center=V.new(0,1,0)
	local aim=V.new(0,-1,.46).Unit
	local arc=Impulse.launch(world,center,aim)
	local path=Impulse.path(world,arc)
	assert(arc.ticks==0 and path[#path].last)
	local cues={}
	for _=1,180 do
		local done,_,pitch=Impulse.advance(world,arc)
		if pitch then table.insert(cues,pitch) end
		if done then break end
		if arc.armedAt then
			assert(arc.vel==V.zero and (arc.pos-path[#path].pos).Magnitude<1e-5)
			assert(arc.ticks-arc.armedAt<48)
		end
	end
	assert(arc.ticks-arc.armedAt==48 and #cues==4 and cues[1]<cues[2] and cues[2]<cues[3] and cues[3]<cues[4])
	assert((path[#path].pos-arc.pos).Magnitude<1e-5)
	local force=Impulse.push(world,arc.pos,center)
	assert(force.Y>10 and force.Z<0)
	assert(not Impulse.push(world,arc.pos,V.new(8,1,0)))
	world:add(r.CFrame.new(2,1,0),V.new(.2,3,6))
	assert(not Impulse.push(world,arc.pos,V.new(3,1,0)))
	local owner={id=1,kind="player",player=user,alive=true,deployed=true,pos=center,gadget="impulse"}
	local bot={kind="bot",alive=true,deployed=true,pos=V.new(-2,1,0)}
	local other={kind="player",player={UserId=3},alive=true,deployed=true,pos=V.new(1,1,0)}
	local pushes={}
	local match=setmetatable({world=world,time=1,darts={},actors={owner,bot,other},send={
		all=noop,to=function(p,event,f)
			assert(event=="impulsePush" and f.Y>0)
			pushes[p.UserId]=f
		end}},Match)
	match:message(user,"impulse",aim)
	assert(owner.impulse)
	match:worldStep(.3)
	assert(owner.impulse and owner.impulse.armedAt and not next(pushes) and not bot.launchBody)
	match:worldStep(.8)
	assert(not owner.impulse and bot.launchBody and pushes[1] and pushes[3])
	match:message(user,"impulse",aim)
	assert(not owner.impulse)
	print("Perk gates, grenade arc, cover, self, enemy, bot and cooldown passed")
end

do
	local Utility=load("Utility")
	local body={pos=V.zero,vel=V.new(4,0,0),real=V.zero,on_floor=true}
	local p={body=body,world=World.new(),run_speed=function() return 7 end,jump_audio={play=noop}}
	local u=setmetatable({state="fly",flight=.04,time=0,player=p,anchor=V.new(0,4,-21),hit_audio={play=noop}},Utility)
	for _=1,22 do
		u:drive(1/60,V.new(1,0,0))
		body.real=body.vel
		body.pos+=body.vel/60
	end
	assert(u:pulling() and body.vel.X>0 and body.vel.Z< -15 and not body.on_floor)
	u:release(true)
	assert(body.vel.Y>=9 and p.air_speed>15 and p.jumps_used==1 and not u:holding())
	print("Grapple travel, steering and launch momentum passed")
end

do
	local Utility,config,input=load("Utility"),load("Config"),load("Input")
	config.values.utility="grapple"
	local grip=rules.grapple
	local body={pos=V.zero,vel=V.zero,real=V.zero,on_floor=true}
	local p={body=body,world=World.new(),model={},admin={},run_speed=function() return 7 end,
		weapon={camera_cframe=function() return r.CFrame.new(body.pos) end}}
	local u=setmetatable({player=p,launch_audio={play=noop},hit_audio={play=noop}},Utility)
	input.fire=function() return false end
	input.aim=function() return false end
	input.captured=function() return true end
	u:reset()
	u.state="target"
	u:use()
	assert(u:targeting() and u.cooldown==0 and u.deny>0)
	p.world:add(r.CFrame.new(0,0,-26),V.new(40,40,1))
	u:use()
	assert(u:targeting() and u.cooldown==0,"Out-of-range shot started cooldown")
	p.world:add(r.CFrame.new(0,0,-25),V.new(40,40,1))
	assert(u:find_anchor(),"Near-limit target rejected")
	p.world=World.new()
	p.world:add(r.CFrame.new(0,0,-20),V.new(40,40,1))
	u:use()
	assert(u:holding() and u.cooldown==30 and u.total==30)
	local function advance()
		u:update(1/60)
		u:drive(1/60,V.zero)
		body.real=body.vel
		body.pos+=body.vel/60
	end
	for _=1,90 do
		advance()
		assert(body.vel.Magnitude<=grip.pullSpeed+.01)
		if not u:holding() then break end
	end
	assert(not u:busy() and body.pos.Z> -18 and body.vel.Z< -18 and body.vel.Y>0)
	assert(not body.on_floor and u.cooldown>28 and -body.vel.Z<=grip.carrySpeed+.01)
	p.world=World.new()
	p.world:add(r.CFrame.new(0,0,-38),V.new(40,40,1))
	u:update(u.cooldown-.1)
	u:use()
	assert(not u:holding() and u.cooldown>0)
	u:update(.11)
	assert(u.cooldown==0)
	body.pos,body.vel,body.real=V.zero,V.zero,V.zero
	u.state="target"
	p.world=World.new()
	p.world:add(r.CFrame.new(0,0,-12),V.new(40,40,1))
	u:use()
	assert(u:holding() and u.cooldown==30)
	p.world:add(r.CFrame.new(0,0,-4),V.new(4,4,1))
	for _=1,20 do advance() end
	assert(not u:holding() and body.pos==V.zero)
	assert(u.cooldown>29)
	print("Grapple range, miss, release, cover and 30s cooldown passed")

	local shots=0
	local a={alive=true,deployed=true,gadget="grapple",id=1,player=user,pos=V.zero}
	local server=setmetatable({actors={a},time=0,send={others=function(_,_,_,point)
		if point then shots+=1 end
	end}},Match)
	local function shot() server:message(user,"rope",V.new(0,0,-15)) end
	shot()
	server:message(user,"rope",false)
	server.time=29.99
	shot()
	assert(shots==1 and a.cooldowns.grapple==30)
	server.time=30
	shot()
	assert(shots==2 and a.cooldowns.grapple==60)
	print("Server grapple cooldown passed")
end

do
	local Weapon,config,mods=load("Weapon"),load("Config"),load("Mods")
	local w=setmetatable({item={kind="rifle"},specs={rifle=mods.spec("rifle",{}),shotgun=mods.spec("shotgun",{})},
		shots=0,player={body={real=V.zero},perks={less=function() return 1 end}}},Weapon)
	for _,ads in {0,1} do
		w.ads_k=ads
		config.rangeTalent="none"
		local hip,pellets=w:hip_angle(),w:spread()
		config.rangeTalent="steady"
		local expected=if ads==0 then .75 else 1
		assert(math.abs(w:hip_angle()/hip-expected)<1e-5)
		assert(math.abs(w:spread()/pellets-expected)<1e-5)
	end
	config.rangeTalent=nil
	local guns=load("Arsenal").GUNS
	assert(rules.damage("danger",guns.rpg)==1.15 and rules.damage("danger",guns.launcher)==1.15)
	assert(rules.damage("stopping",guns.rifle)==1.08 and rules.damage("stopping",guns.shotgun)==1.08)
	assert(rules.damage("stopping",guns.rpg)==1 and rules.damage("stopping",guns.railgun)==1 and rules.damage("danger",guns.rifle)==1)
	local function blade(id)
		return load("Arena").blade(V.zero,V.new(0,0,-1),V.new(0,0,-3.3),rules.meleeReach(id,guns.katana.range),World.new())
	end
	assert(blade("commando") and not blade("none"))
	local unique={}
	for _,id in rules.perkOrder do
		local offset,size=load("PerkArt").region(id)
		assert(not unique[tostring(offset)] and offset.X+size.X<=576 and offset.Y+size.Y<=432)
		unique[tostring(offset)]=true
	end
	print("Steady Aim, Commando, Danger Close, Stopping Power and 12 perk regions passed")
end
