-- One texture shared by all cards, the large preview and the range bench.
-- Cell positions follow scripts/pack-perks.mjs, independent of unlock order.
local Art = {}
local cells = { ninja=0, runner=1, handling=2, quickdraw=3, lining=4, visor=5, perfect=6, chain=7, steady=8, commando=9, danger=10, stopping=11 }
local cell = 144
local content

local function loadAtlas()
	local encoder = game:GetService("EncodingService")
	local packed = script.Parent:WaitForChild("PerkPixels").Value
	local compressed = encoder:Base64Decode(buffer.fromstring(string.gsub(packed,"%s","")))
	local pixels = encoder:DecompressBuffer(compressed, Enum.CompressionAlgorithm.Zstd)
	local size = Vector2.new(cell*4,cell*3)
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
		local ok,result = pcall(loadAtlas)
		if not ok then warn("Perk renders unavailable",result) end
		content = if ok then result else false
	end
	return content
end

return Art
