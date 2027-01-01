-- Надульник заменяет родной кончик, а после снятия всё возвращается как было
local load = require("./test-runtime")
local roblox = require("@lune/roblox")
local V, CF = roblox.Vector3, roblox.CFrame
local guns,mods,arsenal = load("Guns"),load("Mods"),load("Arsenal")

local function visible(parts)
	local list = {}
	parts.node:walk(CF.identity,V.one,true,function(p,cf,_,show)
		if show and p.role~="hand" then list[p] = cf end
	end)
	return list
end

local checked = 0
for _,gun in arsenal.ORDER do
	local options = mods.options(gun,"muzzle")
	if #options == 0 then continue end
	local parts = guns[gun](nil,roblox.Color3.new(.56,.41,.38))
	guns.attach(parts,gun,{})
	local stock, muzzle = visible(parts), parts.muzzle
	for _,id in options do
		guns.attach(parts,gun,{muzzle=id})
		local now = visible(parts)
		local removed = 0
		for block in stock do
			if not now[block] then removed += 1 end
		end
		assert(removed > 0, `{gun}/{id}: the old tip is still there`)
		-- дуло теперь на конце надульника
		local tip = 0
		for block,cf in now do
			if stock[block] then continue end
			local s = block.size
			local depth = math.abs(cf.RightVector.Z)*s.X + math.abs(cf.UpVector.Z)*s.Y + math.abs(cf.LookVector.Z)*s.Z
			tip = math.min(tip, cf.Position.Z - depth/2)
		end
		assert(math.abs(tip - parts.muzzle.Z) < .012, `{gun}/{id}: flash at {parts.muzzle.Z}, tip at {tip}`)
		guns.attach(parts,gun,{})
		local back = visible(parts)
		for block in stock do assert(back[block], `{gun}/{id}: a block did not come back`) end
		for block in back do assert(stock[block], `{gun}/{id}: a block was left behind`) end
		assert(parts.muzzle == muzzle, `{gun}/{id}: muzzle not restored`)
		checked += 1
	end
end
print("Muzzle devices passed", checked)
