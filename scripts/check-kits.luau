-- Конверсии: меняют вид и числа ствола, встроенное не вешается поверх, после снятия всё как было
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
local function count(list) local n = 0 for _ in list do n += 1 end return n end

local checked = 0
for _,gun in arsenal.ORDER do
	for _,id in mods.options(gun,"kit") do
		local kit = mods.LIST[id]
		local parts = guns[gun](nil,roblox.Color3.new(.56,.41,.38))
		guns.attach(parts,gun,{})
		local stock, muzzle, left = visible(parts), parts.muzzle, parts.left_rest
		guns.attach(parts,gun,{kit=id})
		local built = visible(parts)
		local removed, added = 0, 0
		for block in stock do if not built[block] then removed += 1 end end
		for block in built do if not stock[block] then added += 1 end end
		assert(added >= 20, `{gun}/{id}: too little changed`)
		-- вспышка на конце нового ствола
		local tip = 0
		for block,cf in built do
			local s = block.size
			local depth = math.abs(cf.RightVector.Z)*s.X + math.abs(cf.UpVector.Z)*s.Y + math.abs(cf.LookVector.Z)*s.Z
			tip = math.min(tip, cf.Position.Z - depth/2)
		end
		assert(math.abs(tip - parts.muzzle.Z) < .012, `{gun}/{id}: flash at {parts.muzzle.Z}, tip at {tip}`)

		-- сохранённый в занятом месте обвес не виден и не считается
		local full = { kit = id }
		for _,slot in mods.SLOTS do
			local choices = mods.options(gun,slot.id)
			if slot.id ~= "kit" and #choices > 0 then full[slot.id] = choices[1] end
		end
		local clean = mods.clean(gun,full)
		for slot in full do
			assert((clean[slot]==nil) == (mods.blocked(full,slot,full[slot])~=nil), `{gun}/{id}: {slot}`)
		end
		guns.attach(parts,gun,full)
		local raw = count(visible(parts))
		guns.attach(parts,gun,clean)
		assert(raw == count(visible(parts)), `{gun}/{id}: a built-in slot was still drawn`)
		-- надульники встают на новый конец
		for _,device in mods.options(gun,"muzzle") do
			if mods.blocked(full,"muzzle",device) then continue end
			guns.attach(parts,gun,{kit=id,muzzle=device})
			assert(parts.muzzle.Z < -.2, `{gun}/{id}/{device}`)
		end

		local plain, spec = mods.spec(gun,nil), mods.spec(gun,{kit=id})
		assert(spec.title == kit.title and arsenal.GUNS[gun].title ~= kit.title)
		assert(spec.damage ~= plain.damage or spec.mag ~= plain.mag)
		assert(spec.mag == kit.set.mag or kit.set.mag == nil)
		if id == "slug" then assert(spec.pellets == nil and spec.fire == nil and spec.shells) end
		if id == "marksman" then assert(not spec.auto and spec.trigger == nil) end
		if id == "badger" then assert(spec.silenced and spec.auto and spec.trigger == nil) end
		assert(arsenal.VOICES[spec.voice_of] or spec.voice_of == "boom", `{id}: no voice`)
		assert(table.find(mods.free_keys(), mods.key(gun,id)))
		assert(not table.find(mods.track(gun), id), `{gun}/{id}: kits must not move XP ranks`)

		guns.attach(parts,gun,{})
		local back = visible(parts)
		for block in stock do assert(back[block], `{gun}/{id}: a block did not come back`) end
		for block in back do assert(stock[block], `{gun}/{id}: a block was left behind`) end
		assert(parts.muzzle == muzzle and parts.left_rest == left, `{gun}/{id}: anchors not restored`)
		checked += 1
	end
end
print("Conversion kits passed", checked)
