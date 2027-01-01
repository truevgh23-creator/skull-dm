local load = require("./test-runtime")
local roblox = require("@lune/roblox")
local config = require("@lune/luau").load(require("@lune/fs").readFile("src/client/Config.luau"), {
	environment = { Enum=roblox.Enum, Color3=roblox.Color3, script={Parent={Arsenal="Arsenal",GadgetRules="GadgetRules"}}, require=load }
})()
local arsenal, skins = load("Arsenal"), load("Skins")
config.import({utility="perfect"})
assert(config.values.utility=="grapple" and config.values.talent=="perfect")
config.import({utility="vamp",talent="ninja"})
assert(config.values.utility=="grapple" and config.values.talent=="ninja")
config.import({gun_skin=3})
for _,id in arsenal.ORDER do assert(config.values["paint_"..id]==3, id) end
config.values.paint_rifle = 1
config.values.paint_vector = 9
local saved = config.export()
config.import({})
config.import(saved)
load("Config").values = config.values
local map = skins.equipped()
assert(map.rifle==nil and map.vector==9 and map.ak==3)
assert(skins.selected("rifle", map)==1 and skins.selected("vector", map)==9)
assert(skins.selected("rifle", 999)==1)
local previews = load("Previews").new()
local count=0
for _,id in arsenal.ORDER do
	for _,signature in skins.signature.byGun[id] do
  local view=previews:gun(nil,id,signature.code,0,0,173,57,roblox.Color3.new(0,0,0),{})
  assert(#view:FindFirstChildOfClass("WorldModel"):GetChildren()>0,id)
  count+=1
 end
 for i in skins.GUNS do
		local view = previews:gun(nil,id,i,0,0,173,57,roblox.Color3.new(0,0,0),{})
		assert(#view:FindFirstChildOfClass("WorldModel"):GetChildren()>0,id)
		count+=1
	end
	previews:release()
end
previews:release()
assert(next(previews.pool)==nil)
print("OK wardrobe",#arsenal.ORDER,count)

-- Exercise the real wardrobe builder with offline button callbacks.
local ui = {}
local function frame() return roblox.Instance.new("Frame") end
local function empty() return {} end
load("MenuWardrobe")(ui,{frame=frame,corner=empty,label=empty,title=empty,skull_icon=empty,make=empty})
local cards = {}
function ui:button(_,_,_,_,_,text,callback)
	if text=="" then table.insert(cards,callback) end
	return frame()
end
ui.card_list,ui.mountBack,ui.rebuild=frame,empty,empty
ui.w,ui.h,ui.mod_gun,ui.previews=1340,754,"vector",previews
ui.ctx={online={profile={loaded=true,skulls=50,mods={},owned={vector=true},weaponXP={vector=0},skins={g9=true}}}}
local actionName
load("MenuWeaponSkins")(ui,{slab=frame,words=empty,make=empty,skull=empty,action=function(_,_,_,_,_,_,text,callback)
	if text=="" then table.insert(cards,callback) else actionName=text end
	return frame()
end})
ui:buildWeaponSkins(frame())
assert(actionName=="EQUIPPED" and ui.paintPreview==9)
assert(#cards==#skins.GUNS+8)
for n,id in {1,3,4,5,2,9,10,15,17,18,6,7,8,11,12,13,14,16} do
	cards[n]()
	assert(ui.paintPick==id, "wrong finish at "..n)
end
cards[1]()
assert(ui.paintPick==1 and skins.selected("vector")==9)
previews:release()
ui:buildWeaponSkins(frame())
assert(actionName=="EQUIP SKIN" and ui.paintPreview==1 and skins.selected("vector")==9)
ui.ctx.online.profile.owned.vector=nil
previews:release()
ui:buildWeaponSkins(frame())
assert(actionName:find("WEAPON LOCKED"))
for _,tab in {"character","outfit","victory"} do
	previews:release()
	ui.closet,ui.skin_pick=tab,nil
	ui:build_shop(frame())
end
print("OK wardrobe navigation and try-on")

local profile = load("Profiles").blank()
profile.loaded, profile.skins.g9 = true, true
local actor = {profile=profile}
local match = {actors={[1]=actor}, time=1, look_of=empty}
load("Match").message(match, {UserId=1}, "look", 1, {vector=9, rifle=3, ak=101}, {})
assert(actor.gun_skin.vector==9 and actor.gun_skin.rifle==nil and actor.gun_skin.ak==nil)
local mastery=0
for _,id in arsenal.ORDER do
	for finish in load("Mods").FINISH do
		local view = previews:gun(nil,id,1,0,0,516,255,roblox.Color3.new(0,0,0),{finish=finish})
		assert(#view:FindFirstChildOfClass("WorldModel"):GetChildren()>0)
		mastery+=1
	end
	previews:release()
end
print("OK ownership checks and mastery previews", mastery)
