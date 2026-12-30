-- Visual pass only. Run after Map has captured the original collision boxes.
-- Compare outward faces, not opposite sides of walls or edges of adjacent tiles.
local V = Vector3.new
local abs, min, max, round = math.abs, math.min, math.max, math.round
local GAP = .012 -- studs
local EDGE = .026 -- ignore hairline contacts between neighbouring edges
local axes = {V(1,0,0), V(0,1,0), V(0,0,1)}

-- Project a rectangle or the triangular end of a wedge onto an in-plane axis.
-- At the wedge end the missing corner is +Y,-Z.
local function interval(face, axis)
	local x,y = face.u:Dot(axis), face.v:Dot(axis)
	if face.tri then
		return min(-x-y,-x+y,x+y), max(-x-y,-x+y,x+y)
	end
	local half = abs(x)+abs(y)
	return -half,half
end

local function apart(a,b,d,axis)
	local lo,hi = interval(a,axis)
	local l,h = interval(b,axis)
	local shift = d:Dot(axis)
	return hi <= l+shift+EDGE or h+shift <= lo+EDGE
end

local function overlaps(a,b)
	if a.right <= b.left or b.right <= a.left or a.top <= b.bottom or b.top <= a.bottom then return false end
	if a.flat and b.flat then return true end
	local d = b.center-a.center
	if apart(a,b,d,a.x) or apart(a,b,d,a.y) or apart(a,b,d,b.x) or apart(a,b,d,b.y) then return false end
	if a.tri and apart(a,b,d,a.diagonal) then return false end
	if b.tri and apart(a,b,d,b.diagonal) then return false end
	return true
end

local function byDepth(a,b)
	if a.layer ~= b.layer then return a.layer < b.layer end
	if a.area ~= b.area then return a.area > b.area end
	return a.id < b.id
end

local function separate(faces, changes)
	-- Larger panels stay in place. Small trim takes the nearest free layer.
	table.sort(faces,byDepth)
	-- Thousands of window sills can share an elevation. Search nearby columns
	-- only, comparing long panels once in their first shared column.
	local columns = {}
	for _,face in faces do
		local blocked
		local first = math.floor(face.left/12)
		face.first = first
		for column=first,math.floor(face.right/12) do
			local list = columns[column]
			if not list then list={} columns[column]=list end
			for j=#list,1,-1 do
				local other = list[j]
				local gap = face.depth-other.depth
				if gap > 5*GAP then break end
				if column ~= first and column ~= other.first then continue end
				if gap >= other.offset+GAP-.0005 or not overlaps(face,other) then continue end
				if not blocked then blocked = {} end
				table.insert(blocked, other.offset-gap)
			end
			table.insert(list,face)
		end
		face.offset = 0
		if not blocked then continue end
		table.sort(blocked)
		local offset = 0
		for _,height in blocked do
			if height >= offset+GAP-.0005 then break end
			offset = max(offset,height+GAP)
		end
		if offset < .0005 then continue end
		offset = min(offset,4*GAP)
		face.offset = offset
		local change = changes[face.part]
		if not change then
			change = {size=Vector3.zero, shift=Vector3.zero}
			changes[face.part] = change
		end
		change.size += axes[face.axis]*offset
		change.shift += face.normal*(offset*.5)
	end
end

local function add(groups,part,id)
	local cf,half = part.CFrame,part.Size*.5
	local dir = {cf.RightVector,cf.UpVector,-cf.LookVector}
	local radius = {half.X,half.Y,half.Z}
	local wedge = part:IsA("WedgePart")
	for i,axis in dir do
		local j,k = i%3+1,(i+1)%3+1
		local x,y = dir[j],dir[k]
		local u,v = x*radius[j],y*radius[k]
		local tri = wedge and i==1
		local flat = not tri and max(abs(x.X),abs(x.Y),abs(x.Z))>.999999 and max(abs(y.X),abs(y.Y),abs(y.Z))>.999999
		-- Drop the dominant coordinate for the 2D broad phase.
		local horizontal = abs(axis.X)>=max(abs(axis.Y),abs(axis.Z))
		local vertical = not horizontal and abs(axis.Y)>=abs(axis.Z)
		local width = if horizontal then abs(u.Z)+abs(v.Z) else abs(u.X)+abs(v.X)
		local height = if vertical then abs(u.Z)+abs(v.Z) else abs(u.Y)+abs(v.Y)
		for side=-1,1,2 do
			if wedge and ((i==2 and side==1) or (i==3 and side==-1)) then continue end
			local normal = axis*side
			local center = cf.Position+normal*radius[i]
			local depth = normal:Dot(center)
			local key = (round(normal.X*1000)*2048+round(normal.Y*1000))*2048+round(normal.Z*1000)
			local group = groups[key]
			if not group then group={} groups[key]=group end
			local a = if horizontal then center.Z else center.X
			local b = if vertical then center.Z else center.Y
			table.insert(group,{
				part=part,id=id,axis=i,normal=normal,depth=depth,center=center,layer=round(depth*1000),
				left=a-width,right=a+width-EDGE,bottom=b-height,top=b+height-EDGE,flat=flat,
				x=x,y=y,u=u,v=v,area=radius[j]*radius[k]*(if tri then .5 else 1),
				tri=tri,diagonal=if tri then normal:Cross(u+v).Unit else nil,
			})
		end
	end
end

local function pass(parts)
	local groups,changes = {},{}
	for id,part in parts do
		if not (part:IsA("Part") or part:IsA("WedgePart")) or part.Transparency>=1 then continue end
		if part:IsA("Part") and part.Shape~=Enum.PartType.Block then continue end
		if part:FindFirstChildOfClass("SpecialMesh") then continue end
		add(groups,part,id)
	end
	for _,faces in groups do
		if #faces>1 then separate(faces,changes) end
	end
	for part,change in changes do
		part.Size += change.size
		part.CFrame += change.shift
	end
	return changes
end

return function(model)
	local parts = model:GetDescendants()
	local changes = pass(parts)
	-- A raised panel can expose a previously flush edge along the next axis.
	if next(changes) then pass(parts) end
	return changes
end
