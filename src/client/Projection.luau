-- Native billboards use a rigid camera basis. During stretch, project using
-- the physical camera and the same two focal lengths as the world renderer.
local Projection={}
local V=Vector3.new
local layer,base,size,fx,fy
local stretched=false
local items={}
function Projection.init(parent)
	layer=Instance.new("ScreenGui")
	layer.Name="WorldLabels"
	layer.ResetOnSpawn=false
	layer.DisplayOrder=-1
	layer.Enabled=false
	layer.ScreenInsets=Enum.ScreenInsets.None
	layer.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
	layer.Parent=parent
end

function Projection.begin(rigid,fov,scale,viewport)
	size=viewport
	base=if scale~=1 and viewport.X>0 and viewport.Y>0 then rigid else nil
	if base then
		fx=size.Y*.5/math.tan(math.rad(fov)*.5)
		fy=fx*scale
	end
end

function Projection.point(world)
	local p=base:PointToObjectSpace(world)
	local depth=-p.Z
	if depth<.001 then return V(0,0,-1) end
	return V(size.X*.5+fx*p.X/depth,size.Y*.5-fy*p.Y/depth,depth)
end

function Projection.bind(gui,anchor)
	local box=Instance.new("Frame")
	box.Name="Content"
	box.BackgroundTransparency=1
	box.Size=UDim2.fromScale(1,1)
	for _,child in gui:GetChildren() do child.Parent=box end
	box.Parent=gui
	table.insert(items,{box=box,anchor=anchor,gui=gui})
end

function Projection.release(anchor)
	for i=#items,1,-1 do
		if items[i].anchor==anchor then
			items[i].box:Destroy()
			table.remove(items,i)
		end
	end
end

function Projection.draw()
	if not layer then return end
	if not base and not stretched then return end
	stretched=base~=nil
	layer.Enabled=stretched
	for _,item in items do
		local gui,box=item.gui,item.box
		if not base then
			if box.Parent~=gui then
				box.Position=UDim2.fromOffset(0,0)
				box.AnchorPoint=Vector2.zero
				box.Size=UDim2.fromScale(1,1)
				box.Visible=true
				box.Parent=gui
			end
			continue
		end
		if box.Parent~=layer then
			box.AnchorPoint=Vector2.new(.5,1)
			box.Size=gui.Size
			box.Parent=layer
		end
		local anchor=item.anchor
		local at=anchor.Position
		local p=Projection.point(at)
		local show=gui.Enabled and anchor:IsDescendantOf(workspace) and p.Z>.08
			and (at-base.Position).Magnitude<=gui.MaxDistance
			and p.X>=-130 and p.X<size.X+130 and p.Y>=-80 and p.Y<size.Y+100
		box.Visible=show
		if show then box.Position=UDim2.fromOffset(math.round(p.X),math.round(p.Y)) end
	end
end
return Projection
