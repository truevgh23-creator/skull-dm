-- Static, local camera views of the same geometry used during play.
local S = require(script.Parent.Mathx).S
local V = Vector3.new
local rgb = Color3.fromRGB
local shots = {
	["YARD 02"] = {V(17,12,21),V(-3,1,-4),rgb(137,201,231)},
	CITY = {V(29,31,43),V(0,4,0),rgb(155,201,229)},
	FREIGHT = {V(24,9,24),V(0,1.3,1),rgb(68,77,94)},
	REACTOR = {V(-18,8,21),V(0,4,0),rgb(40,66,79)},
	BLOOM = {V(10,10,14),V(0,5,0),rgb(166,215,242)},
	["BLOOM V2"] = {V(12,10,19),V(30,5,-36),rgb(167,209,231)},
	SIROCCO = {V(-32,9,-21),V(-44,2,-39),rgb(130,197,225)},
}

return function(parent,world,index,name)
	local shot = shots[name]
	local garden = name=="BLOOM" or name=="BLOOM V2"
	local room = world.rooms[index]
	local root = if index==1 then world.city else room.model
	if not root then return end
	local offset = V(0,if room then room.y else 0,0)
	local view = Instance.new("ViewportFrame")
	view.Size = UDim2.fromScale(1,1)
	view.BackgroundColor3 = shot[3]
	view.BorderSizePixel = 0
	view.Ambient = rgb(165,162,165)
	view.LightColor = rgb(255,235,202)
	view.LightDirection = V(-.65,-1,-.38)
	view.Active = false
	local cam = Instance.new("Camera")
	cam.FieldOfView = 49
	cam.CFrame = CFrame.lookAt((offset+shot[1])*S,(offset+shot[2])*S)
	cam.Parent = view
	view.CurrentCamera = cam
	-- Retain large silhouettes and near detail, excluding scripts and gameplay objects.
	local candidates = {}
	for _,p in root:GetDescendants() do
		if not p:IsA("BasePart") or p.Transparency>=.96 then continue end
		local at = cam.CFrame:PointToObjectSpace(p.Position)
		local radius = p.Size.Magnitude*.5
		if at.Z>radius or math.abs(at.X)>-at.Z*.85+radius*1.4 or math.abs(at.Y)>-at.Z*.5+radius*1.2 then continue end
		local s = p.Size
		local score = (s.X*s.Y+s.Y*s.Z+s.Z*s.X)/(1+at:Dot(at))
		if score>.00015 then table.insert(candidates,{p,score}) end
	end
	table.sort(candidates,function(a,b) return a[2]>b[2] end)
	for i=1,math.min(if name=="SIROCCO" or name=="BLOOM V2" then 850 else 520,#candidates) do
		local p = candidates[i][1]
		local part = if garden and p:IsA("MeshPart") then p:Clone()
			else Instance.new(if p:IsA("WedgePart") then "WedgePart" else "Part")
		if p:IsA("Part") then part.Shape=p.Shape end
		if garden then
			local mesh=p:FindFirstChildOfClass("SpecialMesh")
			if mesh then mesh:Clone().Parent=part end
		end
		part.Size,part.CFrame,part.Color=p.Size,p.CFrame,p.Color
		part.Anchored,part.Transparency,part.Material=true,p.Transparency,p.Material
		part.Parent=view
	end
	view.Parent=parent
end
