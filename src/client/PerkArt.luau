-- One texture shared by all cards, the large preview and the range bench.
-- Cell positions follow scripts/pack-perks.mjs, independent of unlock order.
local Art = {}
local cells = { ninja=0, runner=1, handling=2, quickdraw=3, lining=4, visor=5, perfect=6, chain=7, steady=8, commando=9, danger=10, stopping=11 }
local cell = 144
local content

local function loadAtlas(name,size)
	local encoder = game:GetService("EncodingService")
	local packed = script.Parent:WaitForChild(name,5).Value
	local compressed = encoder:Base64Decode(buffer.fromstring(string.gsub(packed,"%s","")))
	local pixels = encoder:DecompressBuffer(compressed, Enum.CompressionAlgorithm.Zstd)
	assert(buffer.len(pixels)==size.X*size.Y*4, "Invalid perk atlas dimensions")
	local image = game:GetService("AssetService"):CreateEditableImage({Size=size})
	assert(image, "Insufficient image memory")
	image:WritePixelsBuffer(Vector2.zero,size,pixels)
	return Content.fromObject(image)
end

function Art.region(id)
	local index = assert(cells[id], "Missing perk render")
	return Vector2.new(index%4, math.floor(index/4))*cell, Vector2.new(cell,cell)
end

function Art.content()
	if content==nil then
		local ok,result = pcall(loadAtlas,"PerkPixels",Vector2.new(cell*4,cell*3))
		if not ok then warn("Perk renders unavailable",result) end
		content = if ok then result else false
	end
	return content
end

-- Separate lazy texture for skull pickups. Never load the equipment sheet in combat.
local pickups = {speed=0,jump=1,spring=2,slide=3,wall=4,accuracy=5,recoil=6,firerate=7,damage=8,reload=9,mag=10,shield=11,hp=12,regen=13,potion=14}
local pickupContent
function Art.pickupRegion(id)
	local index=assert(pickups[id],"Missing pickup render")
	return Vector2.new(index%5,math.floor(index/5))*96, Vector2.new(96,96)
end

function Art.pickup(g,id,x,y,size,alpha)
	if pickupContent==nil then
		local ok,result=pcall(loadAtlas,"PickupPixels",Vector2.new(480,288))
		if not ok then warn("Pickup renders unavailable",result) end
		pickupContent=if ok then result else false
	end
	if not pickupContent or not pickups[id] then return false end
	local offset,rect=Art.pickupRegion(id)
	g:sprite(pickupContent,offset,rect,x-size/2,y-size/2,size,alpha)
	return true
end

return Art
