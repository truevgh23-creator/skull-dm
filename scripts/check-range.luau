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
local start=assert(source:find("local talents={",1,true))
local stop=assert(source:find("function Menu:build_utility",start,true))
local callbacks={}
local function empty() return {} end
local menu={w=1152,h=648,gear_icon=noop,rebuild=noop,resume=noop}
local profile={loaded=true,mods={},loadout=arsenal.DEFAULT_LOADOUT,presets={}}
local sent
menu.ctx={online={profile=profile,saveOptions=noop,preset=function(_,mode,i) sent=mode..i end},
	weapon={item={kind="rifle"}},player={utility={reset=noop}},hud={set_visible=noop}}
require("@lune/luau").load(source:sub(start,stop-1),{environment={
	Menu=menu,Utility=Utility,Arsenal=arsenal,Mods=load("Mods"),Config=config,Theme={},Enum=r.Enum,UDim2=r.UDim2,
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
callbacks[""][table.find(Utility.ORDER,"perfect")]()
assert(Utility.equipped()=="perfect")
config.rangeGadget=nil
config.values.talent="none"
menu.mountBack=noop
menu:build_talents({})
callbacks.EQUIP[2]()
assert(config.values.talent=="handling")
menu.armoryTab="LOADOUTS"
menu:equipmentPage({},profile)
callbacks["SAVE CURRENT"][2]()
assert(sent=="save2")
profile.presets["2"]={gear=profile.loadout,mods={},gadget="chain",talent="ninja"}
menu:equipmentPage({},profile)
callbacks.OVERWRITE[1]()
assert(menu.confirmSave==2)
menu:equipmentPage({},profile)
callbacks.CANCEL[1]()
assert(menu.confirmSave==nil and sent=="save2")
menu.nextPreset=nil
callbacks.LOAD[1]()
assert(sent=="load2")
print("Bench tabs, talent selection, save, overwrite confirmation and load passed")
