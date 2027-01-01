-- Offline smoke test of the actual Roblox model factories.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local V, CF = roblox.Vector3, roblox.CFrame
local random = { NextNumber = function() return math.random() end, NextInteger = function(_,a,b) return math.random(a,b) end }
local client = {WaitForChild=function(_,key) return key end}
local service = { IsStudio = function() return false end, IsServer = function() return true end, WaitForChild=function() return client end }
local services = { GetService=function(_,key)
	if key=="DataStoreService" then return {GetDataStore=function()return nil end} end
	if key=="StarterPlayer" then return {WaitForChild=function() return service end} end
	return service
end }
local modules = { RunService = service, Config = { values = {}, clean=function(v) return v end }, ServerBots={}, Perks={STEP={wall=0}},
	Input={held=function() return false end}, Audio={}, Sounds={}, Fx={} }
local paths = { Progress="server/", Match="server/", Rounds="server/", Profiles="server/", Net="shared/" }
local function load(name)
	if modules[name] then return modules[name] end
	local source = fs.readFile("src/" .. (paths[name] or "client/") .. name .. ".luau")
	local env = {
		NumberRange=roblox.NumberRange, Vector3 = V, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum,
		Random = { new = function() return random end }, Vector2 = roblox.Vector2,
		UDim2 = roblox.UDim2, UDim = roblox.UDim,
		ColorSequence = roblox.ColorSequence, NumberSequence = roblox.NumberSequence,
		ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
		Font=roblox.Font or {new=function() return {} end}, Instance=roblox.Instance, game=services, workspace={GetServerTimeNow=os.clock,GetAttribute=function() return true end},
		task={spawn=function(fn) fn() end},
		script = { Parent = setmetatable({}, { __index = function(_, k) return k end }) },
		require = load,
	}
	modules[name] = luau.load(source, { environment = env, debugName = name })()
	return modules[name]
end
return load
