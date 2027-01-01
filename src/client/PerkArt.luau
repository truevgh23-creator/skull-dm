-- One texture shared by all cards, the large preview and the range bench.
-- Cell positions follow scripts/pack-perks.mjs, independent of unlock order.
local Art = {}
local cells = { ninja=0, runner=1, handling=2, quickdraw=3, lining=4, visor=5, perfect=6, chain=7, steady=8, commando=9, danger=10, stopping=11 }
local cell = 144
local content, perkBuffer

local function unpackAtlas(name,size)
	local encoder = game:GetService("EncodingService")
	local source=script.Parent:WaitForChild(name,10)
	assert(source,"Missing "..name)
	local packed=source.Value
	local compressed = encoder:Base64Decode(buffer.fromstring((packed:gsub("%s",""))))
	local pixels = encoder:DecompressBuffer(compressed, Enum.CompressionAlgorithm.Zstd)
	assert(buffer.len(pixels)==size.X*size.Y*4, "Invalid perk atlas dimensions")
	return pixels
end
local function upload(pixels,size)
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
		local ok,result = pcall(function()
			local size=Vector2.new(cell*4,cell*3)
			perkBuffer=unpackAtlas("PerkPixels",size)
			return upload(perkBuffer,size)
		end)
		if not ok then warn("Perk renders unavailable",result) end
		content = if ok then result elseif perkBuffer then false else nil
		if ok then perkBuffer=nil end
	end
	return content
end

-- Independent texture for the skull pickup cards and the collected list.
local pickups = {speed=0,jump=1,spring=2,slide=3,wall=4,accuracy=5,recoil=6,firerate=7,damage=8,reload=9,mag=10,shield=11,hp=12,regen=13,potion=14}
local pickupContent
function Art.pickupRegion(id)
	local index=assert(pickups[id],"Missing pickup render")
	return Vector2.new(index%5,math.floor(index/5))*96, Vector2.new(96,96)
end

-- On low-memory clients keep the source artwork. Reconstruct only visible
-- cells as 32 box-filtered scanlines split to fit Roblox's 20-key limit.
local backup
local rows={}
function Art.preparePickups()
	if pickupContent~=nil then return end
	local size=Vector2.new(480,288)
	local ok,result=pcall(function()
		backup=unpackAtlas("PickupPixels",size)
		return upload(backup,size)
	end)
	if ok then
		pickupContent=result
		backup=nil
	else
		pickupContent=false
		warn("Pickup sheet using CPU fallback",result)
	end
end

local function scanlines(id,offset,pixels,width,step)
	if rows[id] then return rows[id] end
	local strips={}
	for y=0,31 do
		for half=0,1 do
			local colors,alpha={},{}
			local visible=false
			for i=0,16 do
				local x=math.min(31,half*16+i)
				local r,g,b,a=0,0,0,0
				local start=((offset.Y+math.floor(y*step))*width+offset.X+math.floor(x*step))*4
				for dy=0,2 do
					for dx=0,2 do
						local p=start+(dy*width+dx)*4
						local w=buffer.readu8(pixels,p+3)
						r+=w*buffer.readu8(pixels,p)
						g+=w*buffer.readu8(pixels,p+1)
						b+=w*buffer.readu8(pixels,p+2)
						a+=w
					end
				end
				visible=visible or a>0
				local k=1/math.max(1,a)
				colors[i+1]=ColorSequenceKeypoint.new(i/16,Color3.fromRGB(r*k,g*k,b*k))
				alpha[i+1]=NumberSequenceKeypoint.new(i/16,1-a/2295)
			end
			if visible then
				table.insert(strips,{half,y,ColorSequence.new(colors),NumberSequence.new(alpha)})
			end
		end
	end
	rows[id]=strips
	return strips
end

-- Use the packed artwork even on devices without editable image support.
function Art.backupBadge(label,id)
	local key="perk_"..id
	if not rows[key] then
		if not perkBuffer then perkBuffer=unpackAtlas("PerkPixels",Vector2.new(cell*4,cell*3)) end
		local pixels=perkBuffer
		scanlines(key,Art.region(id),pixels,cell*4,cell/32)
	end
	for _,row in rows[key] do
		local strip=Instance.new("Frame")
		strip.BackgroundColor3=Color3.new(1,1,1)
		strip.BackgroundTransparency=label.ImageTransparency
		strip.BorderSizePixel=0
		strip.Position=UDim2.fromScale(row[1]/2,row[2]/32)
		strip.Size=UDim2.fromScale(.5,1/32)
		local gradient=Instance.new("UIGradient")
		gradient.Color,gradient.Transparency=row[3],row[4]
		gradient.Parent=strip
		strip.Parent=label
	end
end

function Art.pickup(g,id,x,y,size,alpha)
	if not pickups[id] then return false end
	Art.preparePickups()
	local offset,rect=Art.pickupRegion(id)
	if pickupContent then
		return g:sprite(pickupContent,offset,rect,x-size/2,y-size/2,size,alpha)
	elseif backup then
		g:pickupRows(scanlines(id,offset,backup,480,3),x-size/2,y-size/2,size,alpha)
	else
		return false
	end
	return true
end

return Art
