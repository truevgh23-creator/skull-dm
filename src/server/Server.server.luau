-- EXTRACTION: сервер матча. Связывает игроков Roblox с Match
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")

Players.CharacterAutoLoads = false

local client = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("SkullDM")
local load_map = require(client:WaitForChild("Map"))
local Match = require(script.Parent.Match)

local shared_folder = ReplicatedStorage:WaitForChild("SkullDM")
local event = shared_folder:WaitForChild("Event")
local fast = shared_folder:WaitForChild("Fast")

local ready = {} -- чей клиент уже загрузился и слушает
local send = {}
function send.to(player, ...)
	event:FireClient(player, ...)
end
function send.all(...)
	for player in ready do
		event:FireClient(player, ...)
	end
end
function send.others(skip, ...)
	for player in ready do
		if player ~= skip then
			event:FireClient(player, ...)
		end
	end
end
function send.fast(data)
	for player in ready do
		fast:FireClient(player, data)
	end
end

local world, data = load_map(workspace:WaitForChild("Map"))
local match = Match.new(world, data, send)
if RunService:IsStudio() and workspace:GetAttribute("TestCity") == true then
	match.arena, match.spawns = 1, match.citySpawns
end

event.OnServerEvent:Connect(function(player, what, ...)
	if what == "hello" then
		ready[player] = true
	end
	match:join(player)
	match:message(player, what, ...)
end)
fast.OnServerEvent:Connect(function(player, ...)
	match:state(player, ...)
end)
Players.PlayerAdded:Connect(function(player)
	match:join(player)
end)
Players.PlayerRemoving:Connect(function(player)
	ready[player] = nil
	match:quit(player)
end)
for _, player in Players:GetPlayers() do
	match:join(player)
end

pcall(function()
	game:BindToClose(function()
		match:save_all(true)
		while (match.profiles.active or 0)>0 do task.wait(.1) end
	end)
end)

-- Только в тесте в Studio (на живых серверах IsStudio ложно):
-- workspace:SetAttribute("GiveSkulls", 100) на сервере кладёт черепа в банк всем игрокам
if RunService:IsStudio() then
	workspace:GetAttributeChangedSignal("GiveSkulls"):Connect(function()
		local count = math.floor(tonumber(workspace:GetAttribute("GiveSkulls")) or 0)
		if count <= 0 then
			return
		end
		workspace:SetAttribute("GiveSkulls", nil)
		for _, actor in match.actors do
			if actor.kind == "player" then
				actor.profile.skulls += count
				match:send_profile(actor)
			end
		end
	end)
end

RunService.Heartbeat:Connect(function(delta)
	match:step(math.min(delta, 0.1))
end)
