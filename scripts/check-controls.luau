local load=require("./test-runtime")
local r=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local function event()
	return {Connect=function(self,f) self.fire=f end}
end
local keys={}
local services={
	IsStudio=function()return false end,GetFocusedTextBox=function()end,
	IsKeyDown=function(_,key) return keys[key] or false end,
	InputBegan=event(),InputEnded=event(),InputChanged=event(),MenuOpened=event(),
	WindowFocused=event(),WindowFocusReleased=event(),
	LocalPlayer={GetMouse=function()return {Button2Down=event(),Button2Up=event()} end}
}
local env={
	game={GetService=function() return services end},Enum=r.Enum, Color3=r.Color3,
	script={Parent=setmetatable({},{__index=function(_,k)return k end})},require=load
}
local function module(name)
	return luau.load(fs.readFile("src/client/"..name..".luau"),{environment=env})()
end
local config=module("Config")
env.require=function(key) if key=="Config" then return config end return load(key) end
local input=module("Input")
input.start()
config.bind("kick",r.Enum.KeyCode.J)
config.bind("utility",r.Enum.KeyCode.L)
config.values.aspect=2
config.values.sprint_toggle=true
local saved=config.export()
config.reset_keys()
config.values.sprint_toggle=false
config.import(saved)
assert(config.values.sprint_toggle and config.values.aspect==2)
assert(config.keys.kick==r.Enum.KeyCode.J and config.keys.utility==r.Enum.KeyCode.L)
saved.keys.kick="F13"
saved.keys.utility="F14"
config.import(saved)
assert(config.keys.kick==r.Enum.KeyCode.H and config.keys.utility==r.Enum.KeyCode.G)
local function press(key)
	services.InputBegan.fire({KeyCode=key,UserInputType=r.Enum.UserInputType.Keyboard},false)
end
press(config.keys.kick)
assert(input.held("kick"))
input.after_step()
assert(not input.held("kick"))
press(config.keys.sprint)
input.after_step()
assert(input.held("sprint"))
press(config.keys.sprint)
assert(not input.held("sprint"))
press(config.keys.sprint)
config.locked=true
input.after_step()
config.locked=false
assert(not input.held("sprint"))
config.values.sprint_toggle=false
keys[config.keys.sprint]=true
assert(input.held("sprint"))
keys[config.keys.sprint]=false
assert(not input.held("sprint"))
print("Hold, toggle, menu reset and keyboard binding round trip passed")

local P=load("Profiles")
local profile=P.blank()
profile.persistent=true
local writes=0
local profiles=setmetatable({save=function(_,_,p) writes+=1 p.dirty=false end},P)
for t=1,20 do profiles:flushChanges(1,profile,t) end
assert(writes==0)
for t=21,31 do profile.dirty=true profiles:flushChanges(1,profile,t) end
assert(writes==1)
for t=32,60 do profiles:flushChanges(1,profile,t) end
assert(writes==2)
print("Idle, coalesced and trailing profile writes passed")

-- Exercise admin hotkeys and both local actions without a server remote.
assert(config.keys.finale_test==nil)
local nodes={}
env.Instance={new=function(class,parent)
	local widget={ClassName=class,Parent=parent,Activated=event(),AbsoluteSize={X=1366,Y=768},
		GetPropertyChangedSignal=function()return event() end}
	table.insert(nodes,widget)
	return widget
end}
env.UDim2,env.UDim,env.Vector2=r.UDim2,r.UDim,r.Vector2
services.Heartbeat=event()
services.LocalPlayer.WaitForChild=function()return {}end
env.require=function(key)
	if key=="Input" then return input end
	if key=="Theme" then return {} end
	return load(key)
end
local preview,done
local Admin=module("Admin")
local refresh=Admin.new({admin={}},function()error("unexpected remote")end,function(kind,close)
	if kind=="stop" then done() preview=nil else preview,done=kind,close end
	return true
end)
refresh({})
local function click(name)
	for _,n in nodes do
		if n.Text==name then n.Activated.fire() return end
	end
	error("missing button "..name)
end
press(r.Enum.KeyCode.K)
assert(not input.adminOpen and not preview)
for _,item in {{"Match finale","victory"},{"Death recap","death"}} do
	press(r.Enum.KeyCode.F4)
	assert(input.adminOpen)
	click(item[1])
	assert(preview==item[2] and not input.adminOpen)
	press(r.Enum.KeyCode.F4)
	assert(not input.adminOpen and preview==nil)
end
print("OK F4 local preview buttons, cancellation and removed K shortcut")
