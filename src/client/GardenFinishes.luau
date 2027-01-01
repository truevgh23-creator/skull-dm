-- Original tile designs in UV space. All distances on the map use metres.
-- Every copy shares the same image, including the two sides of a wall.
local F={}
local S=require(script.Parent.Mathx).S
local abs,min,max=math.abs,math.min,math.max
local ink={32,42,59}
local light={255,243,210}
local gold={248,183,77}
local seam={61,60,67}
local glaze={35,82,106}
local function ashlar(x,y)
	-- Half bond, shallow chamfer, corner key in every second course.
	local row=math.floor(y/64)
	local u,v=(x+row*64)%128,y%64
	local a,b=min(u,128-u),min(v,64-v)
	local d=min(a,b,(a+b-5)*.707)
	if d<.9 then return seam,112 end
	if d<2 then return if v<2 or u<2 then light else ink,52 end
	if row==0 and a+b<14 then
		local t=abs(a+b-10)
		if t<1 then return seam,61 end
		if t<2 then return light,76 end
	end
	return if row==1 then light else glaze,if row==1 then 19 else 9
end
local function fluting(x,y)
	-- Rolled seams with a folded return, a recessed channel and fasteners.
	local u=x%32
	if u<2 then return ink,149 end
	if u<4 then return light,100 end
	if u<7 then return light,36 end
	if u<9 then return ink,106 end
	if y<1.6 then return ink,124 end
	if y<3 then return light,81 end
	local r=(u-15)^2+(y-9)^2
	if r<3 then return light,142 end
	if r<8 then return ink,117 end
	return ink,math.floor(22*(32-u)/23)
end
local function wave(x,y)
	-- Overlapping rows of four concentric enamel arcs (seigaiha).
	for i=1,0,-1 do
		local row=math.floor(y/32)+i
		local dx=(x+64*row+64)%128-64
		local dy=32*(row+1)-y
		local d=math.sqrt(dx*dx+dy*dy)
		if d<=64 then
			if d<9 then return gold,138 end
			if d%14<2.1 then return light,118 end
			if d%14<3.6 then return ink,111 end
			if d>=61 then return gold,156 end
			return ink,if row%2==0 then 14 else 32
		end
	end
	return ink,0
end
local function scales(x,y)
	-- Glazed overlapping tile lips. A soft ridge light follows each tile's arc.
	local u=(x%32)-16
	local v=(y+u*u*.021)%32
	if v<2 then return ink,159 end
	if v<3.7 then return light,76 end
	if abs(u)>14 then return ink,130 end
	if u< -11 then return light,68 end
	return if u<0 then light else ink,math.floor(42*(abs(u)/16)^2+9)
end
local patterns={Pavers=ashlar,Rib=fluting,Enamel=wave,Roof=scales}
function F.pixels(name)
	local pattern=patterns[name]
	local out=buffer.create(128*128*4)
	for y=0,127 do
		for x=0,127 do
			local c,a=pattern(x+.5,y+.5)
			local pos=(y*128+x)*4
			buffer.writeu32(out,pos,c[1]+256*c[2]+65536*c[3]+16777216*a)
		end
	end
	return out
end
local top,front,back=Enum.NormalId.Top,Enum.NormalId.Front,Enum.NormalId.Back
local recipes={
	Paving={"Pavers",3,3,top}, Apron={"Pavers",3,3,top},
	Plaster={"Pavers",3.6,3.6,front,back}, Vault={"Rib",1.82,3,top},
	TileRoof={"Roof",2.24,1.8,top}, Frieze={"Enamel",1.78,1.78,back},
	GlazeBand={"Enamel",1.64,1.64,front}, Silk={"Enamel",1.06,1.06,front,back},
	Carving={"Enamel",1.42,1.42,front,back}, Slide={"Rib",2.28,3.5,top},
	VaultLining={"Rib",1.82,3,Enum.NormalId.Bottom},
}
local cache={}
function F.prepare()
	-- Allocate after perk sheets and before optional foliage on the old arena.
	-- No retries per part. Materials and modelled trim remain under low memory.
	for _,key in {"Pavers","Rib","Enamel","Roof"} do
		if cache[key]~=nil then continue end
		local ok,img=pcall(function()
			local size=Vector2.new(128,128)
			local image=game:GetService("AssetService"):CreateEditableImage({Size=size})
			if not image then return false end
			image:WritePixelsBuffer(Vector2.zero,size,F.pixels(key))
			return Content.fromObject(image)
		end)
		cache[key]=if ok then img else false
	end
end
function F.apply(model)
	local count=0
	for _,p in model:GetDescendants() do
		local recipe=recipes[p.Name]
		if not recipe or not p:IsA("BasePart") or p.Material==Enum.Material.Grass then continue end
		local content=cache[recipe[1]]
		if not content then continue end
		for i=4,#recipe do
			local t=Instance.new("Texture")
			t.Name="Finish_"..recipe[1]
			t.Face=recipe[i]
			t.StudsPerTileU=recipe[2]*S
			t.StudsPerTileV=recipe[3]*S
			if not pcall(function() t.ColorMapContent=content end) then
				cache[recipe[1]]=false
				t:Destroy()
				break
			end
			if p.Name=="Paving" then
				t.OffsetStudsU=(p.Position.X-p.Size.X*.5)%t.StudsPerTileU
				t.OffsetStudsV=(p.Position.Z-p.Size.Z*.5)%t.StudsPerTileV
			end
			t.Parent=p
			count+=1
		end
	end
	return count
end
return F
