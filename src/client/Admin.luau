local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Input = require(script.Parent.Input)
local Theme = require(script.Parent.Theme)

local Admin = {}
local rows = {
	{"stamina", "Infinite stamina"},
	{"abilities", "Instant gadgets & dash"},
	{"slide", "Instant slide"},
	{"speed", "Speed meter"},
	{"dummy", "Respawn NPC here"},
}

function Admin.new(player, request, demo)
	local screen = Instance.new("ScreenGui")
	screen.Name = "MovementTools"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 150
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local function label(parent, text, x, y, w, h, button)
		local node = Instance.new(if button then "TextButton" else "TextLabel")
		node.BackgroundColor3 = Theme.Raised
		node.BackgroundTransparency = if button then 0 else 1
		node.Size = UDim2.fromOffset(w, h)
		node.Position = UDim2.fromOffset(x, y)
		node.BorderSizePixel = 0
		node.FontFace = Theme.Bold
		node.TextSize = 15
		node.Text = text
		node.TextColor3 = Theme.Text
		node.Parent = parent
		if button then Instance.new("UICorner", node).CornerRadius = UDim.new(0, 8) end
		return node
	end

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(310, 405)
	panel.BackgroundColor3 = Theme.Panel
	panel.BackgroundTransparency = 0.04
	panel.Visible = false
	panel.Parent = screen
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)
	local scale = Instance.new("UIScale", panel)
	local function resize()
		scale.Scale = math.clamp(math.min(screen.AbsoluteSize.X / 334, screen.AbsoluteSize.Y / 429), 0.4, 1)
	end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()
	local title = label(panel, "ADMIN LAB", 20, 10, 200, 36)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.FontFace = Theme.Display
	title.TextSize = 22
	local close = label(panel, "F4   ×", 235, 12, 59, 31, true)
	local meter = label(screen, "", 0, 0, 120, 26)
	meter.AnchorPoint = Vector2.new(0.5, 1)
	meter.Position = UDim2.new(0.5, 0, 0.8, 0)
	meter.TextStrokeTransparency = 0.4
	local leave=label(screen,"PREVIEW    /    EXIT   F4",0,10,188,33,true)
	leave.Position=UDim2.new(1,-202,0,10)
	leave.TextSize=13
	leave.Visible=false
	local function stop()
		demo("stop")
		leave.Visible=false
	end
	leave.Activated:Connect(stop)
	local function toggle()
		if leave.Visible then stop() return end
		panel.Visible = not panel.Visible
		Input.adminOpen = panel.Visible
	end
	close.Activated:Connect(toggle)
	UIS.InputBegan:Connect(function(input, processed)
		if not processed and not UIS:GetFocusedTextBox() and input.KeyCode == Enum.KeyCode.F4 then toggle() end
	end)
	local buttons = {}
	for i, row in rows do
		local key = row[1]
		local button = label(panel, "", 14, 54 + (i - 1) * 47, 282, 41, true)
		local name = label(button, row[2], 12, 0, 204, 41)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local state = label(button, "", 214, 0, 62, 41)
		buttons[key] = state
		button.Activated:Connect(function() request(key, not player.admin[key]) end)
	end
	local caption=label(panel,"LOCAL PREVIEWS",17,286,276,24)
	caption.TextXAlignment=Enum.TextXAlignment.Left
	caption.TextSize=12
	caption.TextColor3=Theme.Muted
	local footer=label(panel,"SAMPLE STATS   /   ONLY YOU CAN SEE",0,365,310,26)
	footer.TextSize=11
	footer.TextColor3=Theme.Muted
	for i,entry in {{"victory","Match finale"},{"death","Death recap"}} do
		local launch=label(panel,entry[2],14+(i-1)*145,315,137,42,true)
		launch.TextColor3=Theme.Highlight
		launch.Activated:Connect(function()
			if not panel.Visible then return end
			local ok=demo(entry[1],function() leave.Visible=false end)
			if ok then
				toggle()
				leave.Visible=true
				footer.Text="SAMPLE STATS   /   ONLY YOU CAN SEE"
			else
				footer.Text="TRY FROM THE MAIN MENU OR DURING PLAY"
			end
		end)
	end
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.1 then return end
		elapsed = 0
		meter.Visible = player.admin.speed and not player.dead and Input.captured()
		if meter.Visible then
			local v = player.body.real
			meter.Text = string.format("%.1f m/s", Vector2.new(v.X, v.Z).Magnitude)
		end
	end)
	return function(options)
		for key, button in buttons do
			button.Text = if options[key] then "ON" else "OFF"
			button.TextColor3 = if options[key] then Theme.Highlight else Theme.Muted
		end
	end
end

return Admin
