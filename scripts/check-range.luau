local load=require("./test-runtime")
local V=require("@lune/roblox").Vector3
local world=load("World").new()
local arena=load("Arena")
arena.build(world,{})
local origin=V.new(0,world.rooms[arena.RANGE].y+1,8)
for _,offset in {V.new(14,0,0),V.new(-14,0,0),V.new(0,0,-63),V.new(0,0,4),V.new(0,7,0),V.new(0,-1,0)} do
	local start=origin+V.new(0,.5,0)
	if offset.Y~=0 then start=origin end
	local hit=world:raycast(start,start+offset*1.1)
	assert(hit and (hit.position-start-offset).Magnitude<.02,tostring(offset))
end
local Weapon=load("Weapon")
local config=load("Config")
local function noop() end
local p={rangeHud={},utility={},perks={more=function() return 1 end}}
local arsenal=load("Arsenal")
for _,id in arsenal.ORDER do
	local spec=arsenal.GUNS[id]
	if spec.fire=="melee" then continue end
	local item={kind=id,ammo=0,reserve=0,mag_size=spec.mag}
	local w=setmetatable({item=item,specs=arsenal.GUNS,player=p,rest=1,equip_left=0,pump_time=1,reload_left=0,reload_step=noop,cam_kick=V.zero,reload_sounds={},reload_audio={play=noop}},Weapon)
	p.rangeHud={}
	for i=1,3 do
		item.ammo=0
		w:update_reload(.01,false)
		assert(w.reload_left>0,id)
		config.values.talent="handling"
		local initial=w.reload_left
		w:update_reload(.1,false)
		assert(math.abs(initial-w.reload_left-.106)<.00001)
		w:update_reload(initial,false)
		assert(item.ammo==spec.mag and item.reserve==0,id)
	end
	if spec.total then
		p.rangeHud=nil
		item.ammo=0
		w:update_reload(.01,false)
		assert(w.reload_left<=0,id)
	end
end
print("Range bounds, unlimited reserve, Fast Hands and live ammo limits passed")

local player=load("Player")
local perks=load("Perks")
perks.POTION_SLOW=.06
local runner=setmetatable({perks=p.perks,utility={speed_mult=function() return 1 end}},player)
local walk,sprint=runner:run_speed(),runner:sprint_speed()
config.rangeTalent="runner"
assert(runner:run_speed()==walk and math.abs(runner:sprint_speed()-sprint*1.06)<.00001)
local aim=setmetatable({item={kind="rifle"},specs=arsenal.GUNS,player=p,reload_left=0,ads=0},Weapon)
local dt=arsenal.GUNS.rifle.ads*.8
aim:update_aim(dt,true)
assert(math.abs(aim.ads-.8)<.0001)
config.rangeTalent="quickdraw"
aim.ads=0
aim:update_aim(dt,true)
assert(aim.ads==1)
local flash=load("Flash")
local test=setmetatable({bursts={},left=0,bang_audio={play=noop},crack_audio={play=noop},
	viewer=function() return V.zero,V.zAxis end,strength=function() return 1 end},flash)
test:pop(V.zero)
assert(test.left==flash.BLIND)
test.left=0
config.rangeTalent="visor"
test:pop(V.zero)
assert(test.left==flash.BLIND*.5)
config.rangeTalent=nil
for _,burst in test.bursts do burst.part:Destroy() end
local input=load("Input")
local original=input.held
local requested=0
local timed=setmetatable({item={kind="rifle",ammo=2,mag_size=arsenal.GUNS.rifle.mag},specs=arsenal.GUNS,
	player=p,rest=1,equip_left=0,reload_left=0,reload_step=noop},Weapon)
config.rangeTalent="perfect"
p.utility.cooldown=25
p.utility.request=function(kind) if kind=="perfect" then requested+=1 end end
input.held=function(id) return id=="reload" end
for i=1,2 do
	timed:start_reload()
	timed.reloadHeld=false
	timed.reload_left*=.38
	timed:update_reload(.001,false)
	assert(requested==1)
	p.utility.perfectReady=os.clock()+25
	p.utility.cooldown=0
end
input.held=original
config.rangeTalent=nil
print("Sprint, ADS, flash resistance and separate reload timing passed")
local Utility=load("Utility")
config.values.utility="grapple"
for _,id in Utility.ORDER do
	config.rangeGadget=id
	assert(Utility.equipped()==id and config.values.utility=="grapple")
end
config.rangeGadget=nil
assert(Utility.equipped()=="grapple")
print("Gadget selection isolated from lobby")

-- Exercise the client-only parts as well as the shared collision mesh.
local fs=require("@lune/fs")
local r=require("@lune/roblox")
local client=require("@lune/luau").load(fs.readFile("src/client/Arena.luau"),{environment={
	Vector3=V,Vector2=r.Vector2,Color3=r.Color3,CFrame=r.CFrame,Enum=r.Enum,UDim2=r.UDim2,Instance=r.Instance,
	script={Parent=setmetatable({},{__index=function(_,key) return key end})},
	require=function(name)
		if name=="Sirocco" or name=="Bloom" then return noop end
		return load(name)
	end,
	game={GetService=function() return {IsServer=function() return false end} end}
}})()
local scene=load("World").new()
client.build(scene,{})
local room=scene.rooms[client.RANGE]
local white=r.Color3.new(1,1,1)
local count=0
for _,part in room.model:GetChildren() do
	assert(part.Material~=r.Enum.Material.Neon)
	if part.Color==white then count+=1 end
end
for _,dummy in room.targets do assert(dummy.parts[1].Color==white) end
assert(count>=36)
print("Matte range and white markers passed",count)

-- Exercise the two menu builders offline with buttons captured instead of rendered.
local source=fs.readFile("src/client/Menu.luau")
local start=assert(source:find("local function perkTitle(",1,true))
local stop=assert(source:find("return Menu",start,true))
local callbacks={}
local function empty() return {} end
local menu={w=1152,h=648,gear_icon=noop,rebuild=noop,resume=noop}
local profile={loaded=true,mods={},owned={rifle=true,shotgun=true,launcher=true},loadout=arsenal.DEFAULT_LOADOUT,presets={}}
local sent
menu.ctx={online={profile=profile,me=1,levels={[1]=30},saveOptions=noop,preset=function(_,mode,i) sent=mode..i end},
	weapon={item={kind="rifle"}},player={utility={reset=noop}},hud={set_visible=noop}}
require("@lune/luau").load(source:sub(start,stop-1),{environment={
	Menu=menu,Utility=Utility,Gadgets=load("GadgetRules"),PerkArt={region=load("PerkArt").region,content=function() return true end},frame=empty,ColorSequence=r.ColorSequence,paper=white,ink=white,Arsenal=arsenal,Mods=load("Mods"),Config=config,Theme={},Enum=r.Enum,UDim2=r.UDim2,
	slab=empty,words=empty,make=empty,action=function(_,_,_,_,_,_,name,fn)
		callbacks[name]=callbacks[name] or {}
		table.insert(callbacks[name],fn)
		return {}
	end
}})()
menu:bench({})
assert(#callbacks[""]==#arsenal.ORDER)
callbacks.GADGETS[1]()
table.clear(callbacks)
menu:bench({})
assert(#callbacks[""]==#Utility.ORDER)
callbacks[""][table.find(Utility.ORDER,"adrenaline")]()
assert(Utility.equipped()=="adrenaline")
config.values.talent="none"
callbacks.PERKS[1]()
table.clear(callbacks)
menu:bench({})
local rules=load("GadgetRules")
assert(#callbacks[""]==#rules.perkOrder)
callbacks[""][table.find(rules.perkOrder,"perfect")]()
assert(rules.perk(config)=="perfect" and config.values.talent=="none" and Utility.equipped()=="adrenaline")
config.rangeTalent,config.rangeGadget=nil,nil
menu.mountBack=noop
menu.ctx.online.levels[1]=1
menu.pickPerk="chain"
table.clear(callbacks)
menu:buildEquipment({},true)
assert(not callbacks["EQUIP PERK"])
callbacks["UNLOCK AT LEVEL 20"][1]()
assert(config.values.talent=="none")
menu.ctx.online.levels[1]=30
for _,id in rules.perkOrder do
	table.clear(callbacks)
	menu.pickPerk=id
	menu:buildEquipment({},true)
	callbacks["EQUIP PERK"][1]()
	assert(config.values.talent==id and Utility.equipped()=="grapple")
end
menu:buildEquipment({},true)
callbacks["REMOVE PERK"][1]()
assert(config.values.talent=="none")
menu:buildEquipment({},false)
menu.armoryTab="LOADOUTS"
menu:equipmentPage({},profile)
callbacks["SAVE CURRENT"][2]()
assert(sent=="save2")
profile.presets["2"]={gear=profile.loadout,mods={},gadget="stim",talent="ninja"}
menu:equipmentPage({},profile)
callbacks.OVERWRITE[1]()
assert(menu.confirmSave==2)
menu:equipmentPage({},profile)
callbacks.CANCEL[1]()
assert(menu.confirmSave==nil and sent=="save2")
menu.nextPreset=nil
callbacks.LOAD[1]()
assert(sent=="load2")
table.clear(callbacks)
profile.presets["2"].gear={"minigun","rifle","launcher"}
menu:equipmentPage({},profile)
assert(not callbacks.LOAD and callbacks.OVERWRITE)
print("Bench tabs, perk selection, save, overwrite confirmation and load passed")

-- Weapon cards use the chosen target slot. Browsing and locked cards only preview.
local first=assert(source:find("function Menu:pickWeapon",1,true))
local last=assert(source:find("function Menu:drop_preview",first,true))
local arsenalMenu={state="main",mod_slot="sight",drop_preview=noop,show_mods=noop,rebuild=noop}
local changes=0
local kit={loaded=true,owned={rifle=true,shotgun=true,ak=true,rpg=true},loadout=table.clone(arsenal.DEFAULT_LOADOUT),mods={}}
arsenalMenu.ctx={weapon={set_loadout=noop},online={profile=kit,equip=function(_,slot,id)
	assert(kit.loadout[slot]==id and arsenal.fits(slot,id))
	changes+=1
end}}
require("@lune/luau").load(source:sub(first,last-1),{environment={
	Menu=arsenalMenu,Arsenal=arsenal,Mods=load("Mods")
}})()
arsenalMenu:focusSlot(2)
arsenalMenu:select_gun("ak")
assert(changes==0)
arsenalMenu:pickWeapon("ak")
arsenalMenu:pickWeapon("ak")
assert(kit.loadout[2]=="ak" and changes==1)
arsenalMenu:pickWeapon("rifle")
assert(kit.loadout[1]=="ak" and kit.loadout[2]=="rifle" and changes==2)
arsenalMenu:pickWeapon("rpg")
arsenalMenu:pickWeapon("awp")
assert(kit.loadout[3]=="rpg" and arsenalMenu.mod_gun=="awp" and changes==3)
print("One-click weapon slots, swaps, heavy and locked previews passed")
-- Exercise the armory layout and click targets independently of Studio rendering.
local from=assert(source:find("local function gunBounds",1,true))
local untilRow=assert(source:find("function Menu:toggle_row",from,true))
local buttons={}
local function box(_,x,y,w,h)
	assert(w>=0 and h>=0)
	return {}
end
local function pressable(_,parent,x,y,w,h,name,fn)
	local b=box(parent,x,y,w,h)
	table.insert(buttons,{name=name,click=fn,w=w,h=h})
	return b,{}
end
local ui=arsenalMenu
ui.mountBack,ui.build_attachments,ui.gear_icon=noop,noop,noop
ui.picked_mods=empty
ui.ctx.online.levels={[1]=30}
ui.ctx.online.me=1
kit.skulls,kit.mods_owned=100,{}
require("@lune/luau").load(source:sub(from,untilRow-1),{environment={
	Menu=ui,Arsenal=arsenal,Previews={icon=empty},Mods=load("Mods"),Config={values={}},Theme={},
	ARMORY_SCALE=.93,make=empty,words=empty,slab=box,frame=box,action=pressable,
	shade=noop,skull_icon=noop,Enum=r.Enum,UDim2=r.UDim2,rgb=r.Color3.fromRGB
}})()
for _,aspect in {4/3,16/9,21/9} do
	ui.w,ui.h=math.max(1152,648*aspect)/.86,math.max(648,1152/aspect)/.86
	for _,id in arsenal.ORDER do
		ui.mod_gun=id
		for mode=1,4 do
			table.clear(buttons)
			ui.customizing,ui.mastery,ui.showComparison=mode==2,mode==3,mode==4
			ui:build_gunsmith({})
			local rows=0
			for _,button in buttons do
				if button.w==294 and button.name=="" then rows+=1 end
			end
			for _,cat in arsenal.CATEGORIES do
				if table.find(cat.list,id) then
					assert(rows==(if mode==2 then 0 else #cat.list))
				end
			end
		end
	end
end
assert(changes==3)
print("Armory layouts passed",#arsenal.ORDER,"weapons, 3 aspect ratios, 4 states")

-- Exercise actual rail callbacks: target slot, browse a category, equip once.
ui.customizing,ui.mastery,ui.showComparison=false,false,false
local function clickRail(width,n)
	table.clear(buttons)
	ui:build_gunsmith({})
	for _,button in buttons do
		if button.w==width and button.name=="" then
			n-=1
			if n==0 then button.click() return end
		end
	end
	error("Missing rail button")
end
clickRail(146,2)
assert(ui.compareSlot==2)
clickRail(148,4)
assert(changes==3 and arsenal.category(ui.mod_gun)=="shotguns")
clickRail(294,1)
assert(changes==4 and kit.loadout[2]=="shotgun")
clickRail(294,2)
assert(changes==4 and ui.mod_gun=="doublebarrel" and kit.loadout[2]=="shotgun")
local display=load("Armory").new(r.Instance.new("Folder"))
display.room=r.Instance.new("Model")
display.blur={}
display:focus("shotgun",{},1)
display:clearDisplay()
assert(display.gun==nil and #display.room:GetChildren()==0)
local camera=display:view(16/9,.35,.96,.5,.5)
display:step(.016,camera)
display:focus("rifle",{},1)
assert(display.gun.id=="rifle")
print("Current loadout, category selection, card equip and display transitions passed")
