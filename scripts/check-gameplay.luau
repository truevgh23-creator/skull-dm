local load = require("./test-runtime")
local roblox = require("@lune/roblox")
local V, CF = roblox.Vector3, roblox.CFrame
math.randomseed(911)
local skins, cases = load("Skins"),load("Cases")
local model = load("Stickman").new()
local rng = { NextNumber = function() return math.random() end }
for _, group in {"classic","sweat","arcade"} do
	local collection = if group=="classic" then nil else group
	for _,tier in cases.ODDS do assert(#cases.pool(tier.id,collection)>0) end
	for i=1,300 do
		local id,_,effect = cases.roll(rng,19,collection)
		assert(skins.CHARACTERS[id].collection == collection and effect)
	end
end
for i=19,#skins.CHARACTERS do
	for _,effect in {"pulse","singularity"} do
		model:wear(skins.look(i,{effect=effect}))
		for _,kind in {"flip","roll"} do
			model:acrobat(kind)
			for j=1,60 do model:animate(1/60,V.new(0,0,-10),0,0,1) end
			assert(not model.trick)
		end
		model:set_spree(3)
		model:set_spree(0)
	end
end
assert(#skins.earned(50) == #skins.earned(29)+3)
print("Cases, outfits, effects and acrobatics passed")
-- A single unlocked piece must work on the default agent, including bare-face previews.
local wardrobe = load("Wardrobe")
for _,glove in wardrobe.ITEMS.hands do
	local expected = glove.hands or load("Stickman").SKIN
	for _,face in wardrobe.ITEMS.face do
		local look = wardrobe.compose({hands=glove.id,face=face.id})
		assert(look.gloves==expected, glove.id.."/"..face.id)
	end
end
local outfits = table.clone(load("Sweat"))
table.insert(outfits,load("Operators").reaper)
for _,set in outfits do
	local index = assert(skins.source("head",set.id))
	local owned = {[skins.key("character",index)]=true}
	for slot in set.parts do
		local wear = skins.valid_wear(owned,1,{[slot]=set.id})
		assert(wear[slot]==set.id, set.id.."/"..slot)
		model:wear(skins.look(1,wear))
	end
	if set.level then
		model:wear(skins.look(index))
		assert(#model.extras==0 and not model.pack, set.id)
		continue
	end
	model:wear(skins.look(index))
	for frame=1,36 do
		model:animate(1/60,V.new(0,0,-9),0,0,1)
		model:reach_arm(2,V.new(.28,.2,-.25-.18*math.sin(frame/6)))
		local guards=0
		for _,node in model.extras do
			if node.jointOffset then
				local joint=V.new(0,0,node.parent.size.Z/2-.02)
				assert((node.cf.Position-joint-node.jointOffset).Magnitude<.001,set.id)
				guards+=1
			end
		end
		assert(guards>=5,set.id)
	end
	for _,face in wardrobe.ITEMS.face do
		model:wear(wardrobe.compose({head=set.id,face=face.id}))
		local shell,pack = false,false
		for _,node in model.extras do
			if node.from=="head" and node.cf.Y<.18 and node.size.Y>.05 and node.cf.Z>-.1 then shell=true end
			if node.from=="back" then pack=true end
		end
		assert(shell and not pack, set.id.."/"..face.id)
	end
	model:wear(wardrobe.compose({back=set.id}))
	assert(model.pack and #model.pack.children>0,set.id)
end
print("Independent Sweat pieces and mixed headgear passed")
local dart = load("Dart")
assert(math.abs(dart.speed-129.6)<.001)
local world = load("World").new()
local target = {pos=V.new(0,0,-4),alive=true,deployed=true}
for _,blocked in {false,true} do
	if blocked then world:add(CF.new(0,0,-2),V.new(3,3,.1)) end
	local hit,done = dart.advance(world,{pos=V.zero,dir=V.new(0,0,-1),left=140},{target},.1,3)
	assert(done and (hit==target)~=blocked)
end
local net=load("Net")
local row={pos=V.zero,id=33,yaw=0,pitch=0,model_yaw=0,flags=net.ROLL+net.MANTLE,slot=3,lean=0,hp=100,shield=100,max_hp=100,max_shield=100,run=25}
local decoded=net.unpack(net.pack({row},1,1,1))[1]
assert(decoded.slot==3 and decoded.spree==5 and decoded.flags==row.flags)
print("Dart sweep, obstruction and net roundtrip passed")
local Match=load("Match")
local Profiles = load("Profiles")
local mods = load("Mods")
local trial = Profiles.blank()
trial.persistent = true
Profiles.grant_studio_mastery(trial)
assert(not trial.persistent)
for _,id in load("Arsenal").ORDER do
	local track = mods.track(id)
	assert(mods.rank(id,trial.weaponXP[id]) == #track,id)
	for _,reward in track do
		assert(mods.unlocked(id,trial.weaponXP[id],reward))
		assert(not mods.valid(reward) or trial.mods_owned[mods.key(id,reward)])
	end
end
local ordinary = Profiles.blank()
local arsenal,meta=load("Arsenal"),load("Meta")
-- в тесте владельца в Studio открыты все стволы (у обычного профиля по уровню, ниже)
for _,id in arsenal.ORDER do assert(trial.owned[id],id) end
for level=1,30 do
	Profiles.unlock_weapons(ordinary,level)
	for _,id in arsenal.ORDER do
		assert((ordinary.owned[id]==true)==(level>=arsenal.GUNS[id].unlockLevel),id)
	end
	assert(#Profiles.unlock_weapons(ordinary,level)==0)
end
assert(#Profiles.owned_list(ordinary)==#arsenal.ORDER)
assert(arsenal.GUNS.minigun.unlockLevel>arsenal.GUNS.lmg.unlockLevel)
local xpProfile=Profiles.blank()
xpProfile.xp,xpProfile.loaded=0,true
local gained,updates={},0
local progress=setmetatable({match={
	send={to=function(_,event,_,_,rewards) if event=="levelup" then gained=rewards end end,all=function()end},
	send_profile=function() updates+=1 end
}},load("Progress"))
progress:xp({profile=xpProfile,id=1,player={}},meta.need(1)+meta.need(2)+meta.need(3),"TEST")
assert(updates==1 and xpProfile.owned.ak and xpProfile.owned.smg and not xpProfile.owned.awp)
assert(table.find(gained,"gun:ak") and table.find(gained,"gun:smg") and table.find(gained,"perk:runner"))
assert(xpProfile.skulls==2500+3*meta.LEVEL_SKULLS)
print("All level gates and automatic multi-level grants passed")
assert(not next(ordinary.weaponXP))
-- из обвесов у нового игрока только бесплатные конверсии
for key in ordinary.mods_owned do assert(table.find(load("Mods").free_keys(),key),key) end
print("Studio mastery, normal unlocks and glove colors passed")
local saved
local profiles = Profiles.new()
profiles.store = {
	UpdateAsync=function(_,_,write) saved=write(saved) return saved end,
	GetAsync=function() return saved end,
}
saved={owned=table.clone(arsenal.ORDER),xp=0,loadout={"awp","ak","rpg"}}
local legacy=Profiles.blank()
profiles:load(7,legacy,function() end)
assert(legacy.previousWeapons and not legacy.owned.awp and legacy.loadout[1]=="rifle")
saved={owned={"rifle","shotgun","launcher","awp"},xp=0,loadout={"awp","shotgun","launcher"}}
legacy=Profiles.blank()
profiles:load(7,legacy,function() end)
assert(legacy.owned.awp and legacy.loadout[1]=="awp" and not legacy.owned.minigun)
saved=nil
local profile = Profiles.blank()
profile.loaded, profile.dirty, profile.persistent = true,true,true
profile.weaponXP.rifle = mods.threshold(#mods.track("rifle"))
profile.mods_owned["duals:quickmag"] = true
profile.mods_owned["revolver:extmag"] = true
profile.mods_owned["mp7:laser"] = true
profile.mods_owned["fal:prism3"] = true
profile.mods.rifle = {finish="eclipse",sight="scope"}
profile.mods.shotgun = {finish="eclipse",sight="reddot"}
profiles:save(7,profile,true)
assert(not profile.dirty and not profile.writing and profile.revision==1)
local restored = Profiles.blank()
profiles:load(7,restored,function() end)
assert(restored.mods_owned["mp7:laser"] and restored.mods_owned["fal:prism3"])
assert(restored.mods_owned["duals:ported"] and restored.mods_owned["revolver:holo"])
assert(table.find(mods.track("duals"),"eclipse")==6 and table.find(mods.track("revolver"),"eclipse")==10)
assert(restored.mods.rifle.finish=="eclipse" and restored.mods.rifle.sight=="scope")
assert(next(restored.mods.shotgun)==nil)
assert(restored.weaponXP.rifle==profile.weaponXP.rifle)
local sent = {}
local numbers
local function record(_,event,...)
	if event == "damageNumber" then numbers = {...} end
	sent[event] = (sent[event] or 0)+1
end
local match=setmetatable({
	time=10, world=load("World").new(), darts={}, actors={},
	send={to=record, all=function() end, others=function() end},
	progress={on_kill=function() end},drop_skull=function() end,
},Match)
local function actor(id,z)
	local a={kind="player",id=id,player={UserId=id},pos=V.new(0,0,z),flags=0,alive=true,deployed=true,
		safe=0,hp=100,shield=100,max_hp=100,max_shield=100,kills=0,perks={stack=function() return 0 end},
		profile=Profiles.blank()}
	a.profile.loaded=true
	match.actors[id]=a
	return a
end
local me,other=actor(1,0),actor(2,-7)
local balance=me.profile.skulls
match:message(me.player,"buy","minigun")
match:message(me.player,"equip",1,"minigun")
assert(not me.profile.owned.minigun and me.profile.skulls==balance and me.profile.loadout[1]=="rifle")
me.profile.presets["1"]={gear={"minigun","shotgun","launcher"}}
me.deployed=false
match:message(me.player,"preset","load",1)
assert(me.profile.loadout[1]=="rifle")
me.deployed=true
match:message(me.player,"dart",V.new(0,0,-1))
match:message(me.player,"dart",V.new(0,0,-1))
assert(#match.darts==1)
match:worldStep(.1)
assert(other.shield==65 and other.poisonUntil==14 and sent.poison==1)
match:message(other.player,"stim")
assert(not other.stim_at)
match.time=14
match:message(other.player,"stim")
assert(other.stim_at==14)
match:damage(other,80,me,me.pos,{gun="rifle", head=true})
assert(numbers[1]==other.id and numbers[3]==65 and numbers[4]==15 and numbers[5])
local hud = setmetatable({numbers={}},load("Hud"))
hud:damageNumber(table.unpack(numbers))
hud:damageNumber(other.id,other.pos,0,9,true)
hud:damageNumber(other.id,other.pos,0,7,false)
assert(#hud.numbers==3)
local colors = {}
local g = {k=1,text=function(_,x,y,amount,size,color) colors[amount]=color end}
local camera = {WorldToViewportPoint=function() return V.new(300,300,1) end}
hud:drawDamage(g,camera)
assert(colors["65"].B>colors["65"].R and colors["24"].R>colors["24"].B)
assert(colors["7"].G>.9)
for _,n in hud.numbers do n.last-=1 end
hud:drawDamage(g,camera)
assert(#hud.numbers==0)
print("Damage aggregation, shield overflow, headshot colors and expiry passed")
assert(other.hp==85 and other.shield==0 and sent.crack==1)
match:damage(me,20,other,other.pos,{gun="rifle"})
assert(me.shield==80)
match.time=29
match:damage(other,10,me,me.pos,{gun="rifle"})
assert(other.hp==75)
match:kill({pos=V.zero,kind="bot"},me,me.pos,{gun="rifle"})
assert(me.profile.weaponXP.rifle==100 and me.profile.mods_owned["rifle:wrap"] and sent.toast==1)
match:mods_message(me,"mod_equip","rifle","sight","scope")
assert(not me.profile.mods.rifle)
match:mods_message(me,"mod_equip","rifle","grip","wrap")
assert(me.profile.mods.rifle.grip=="wrap")
print("Server damage, poison, kill XP, unlock gating and profile roundtrip passed")

local progress = load("Progress").new(match)
progress.xp = function() end
progress.count = function() end
local messages = {}
match.send.all = function(event, text)
	if event == "spree" then table.insert(messages, text) end
end
me.name, me.run = "Tracer7", 0
for n = 1, 12 do
	progress:on_kill(me, {kind="bot"}, {gun="rifle"})
	assert(#messages == n // 5)
end
assert(messages[1]:find("Tracer7 is on a Killing Spree") and messages[2]:find("Dominating"))
progress:on_kill(nil, me, nil)
assert(me.run == 0 and me.profile.stats.streak == 12)
me.alive = false
progress:on_kill(me, {kind="bot"}, {gun="rifle"})
assert(me.run == 0 and #messages == 2)
print("Spree announcements, death reset and delayed kills passed")
