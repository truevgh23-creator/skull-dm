-- Conservative bounds catch loose pieces. Angled joints still need a visual check.
local load = require("./test-runtime")
local roblox = require("@lune/roblox")
local V, CF = roblox.Vector3, roblox.CFrame
local guns,mods,arsenal = load("Guns"),load("Mods"),load("Arsenal")
local count = 0
for _,id in arsenal.ORDER do
	local parts=guns[id](nil,roblox.Color3.new(.56,.41,.38))
	local function check(item,equipped)
		guns.attach(parts,id,equipped)
		count += 1
		-- у FRAG-12 вместо барабана короб
		if id=="autoshotgun" and not equipped.kit then
			assert(parts.drum.parent == parts.mag and math.abs(parts.drum.cf.RightVector.Z) > .999)
			assert(parts.mag_size_block.X > .17 and parts.mag_size_block.Z > (if equipped.mag then .20 else .12))
		end
		if id=="vector" then
			local grip = equipped.grip
			assert(parts.fore.visible == (grip~="angled" and grip~="stop" and grip~="vgrip"))
		end
		local list={}
		parts.node:walk(CF.identity,V.one,true,function(p,cf,scale,show)
			if not show or p.role=="hand" or p==parts.beam then return end
			local s=p.size*scale/2
			local x,y,z=cf.RightVector*s.X,cf.UpVector*s.Y,cf.LookVector*s.Z
			local function ext(i) return math.abs(x[i])+math.abs(y[i])+math.abs(z[i]) end
			table.insert(list,{pos=cf.Position,half=V.new(ext("X"),ext("Y"),ext("Z")),item=table.find(parts.added,p)})
		end)
		local function gap(a,b)
			local d=a.pos-b.pos
			local r=a.half+b.half
			return math.max(math.abs(d.X)-r.X,math.abs(d.Y)-r.Y,math.abs(d.Z)-r.Z)
		end
		-- конверсия может заменить всё оружие: тогда каждый кусок должен держаться за рукоять под рукой
		local stock = false
		for _,a in list do
			if not a.item then stock = true break end
		end
		if not stock and parts.right_rest then
			for _,a in list do
				local d = a.pos - parts.right_rest
				if math.abs(d.X)<=a.half.X and math.abs(d.Y)<=a.half.Y and math.abs(d.Z)<=a.half.Z then a.item=nil end
			end
		end
		local changes = true
		while changes do
			changes=false
			for _,a in list do
				if not a.item then continue end
				for _,b in list do
					if not b.item and gap(a,b)<.00015 then a.item=nil changes=true break end
				end
			end
		end
		for _,a in list do
			assert(not a.item, `Loose geometry on {id}/{item} near {a.pos}`)
		end
	end
	for _,item in mods.ORDER do
		if mods.fits(id,item) then check(item,{[mods.LIST[item].slot]=item}) end
	end
	-- Rotate through the full set of slots to catch conflicts between moving pieces.
	for i=1,5 do
		local equipped = {}
		for _,slot in mods.SLOTS do
			local choices = mods.options(id,slot.id)
			if #choices>0 then equipped[slot.id] = choices[(i-1)%#choices+1] end
		end
		check("combined "..i,equipped)
	end
end
print("Attachment bounds passed",#arsenal.ORDER,count)
