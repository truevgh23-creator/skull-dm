-- Per-weapon cosmetics in Armory. The 3D preview never changes saved paint.
local Arsenal = require(script.Parent.Arsenal)
local Mods = require(script.Parent.Mods)
local Skins = require(script.Parent.Skins)
local Theme = require(script.Parent.Theme)

local function options(gun)
	local looks = table.clone(Skins.GUNS)
	for rank,id in Mods.track(gun) do
		if Mods.FINISH[id] then
			table.insert(looks,{name=Mods.FINISH[id],finish=id,rank=rank})
		end
	end
	return looks
end

local function current(profile,gun,looks)
	local mods=profile.mods[gun]
	if mods and mods.finish then
		for i,look in looks do
			if look.finish==mods.finish then return i end
		end
	end
	return Skins.selected(gun)
end

return function(Menu,ui)
	local slab,words,action=ui.slab,ui.words,ui.action
	local paper,ink,fog,gold=Theme.Text,Theme.Navy,Theme.Muted,Theme.Highlight

	function Menu:buildWeaponSkins(host)
		local gun=self.mod_gun
		local profile=self.ctx.online.profile
		local looks=options(gun)
		local worn=current(profile,gun,looks)
		local picked=self.paintPick or worn
		local look=looks[picked]
		self.paintPreview=if look.finish then 1 else picked
		self.finishPreview=look.finish

		local function unlocked(i)
			local finish=looks[i].finish
			if not finish then return self:skin_owned("weapon",i) end
			return profile.owned[gun] and Mods.unlocked(gun,profile.weaponXP[gun] or 0,finish)
		end
		local function status(i)
			local skin=looks[i]
			if i==worn then return "EQUIPPED" end
			if unlocked(i) then return "OWNED" end
			if skin.rank then return "RANK "..skin.rank end
			if skin.level then return "LEVEL "..skin.level end
			if skin.streak then return "7 DAYS" end
			return Skins.price("weapon",i).." SKULLS"
		end

		local rail=slab(host,28,72,424,563,ink,.06)
		words(rail,"WEAPON SKINS",17,9,260,40,23,paper,Theme.Display)
		words(rail,#looks.." FINISHES",275,9,130,40,14,fog,ui.mono,"right")
		local list=self:card_list(rail,"skins/"..gun,14,57,390,490,math.ceil(#looks/2)*119-8)
		-- Sort cards only. Purchase and save IDs retain their original order.
		local order={}
		for i in looks do table.insert(order,i) end
		table.sort(order,function(a,b)
			local pa=looks[a].price or (if a==1 then 0 else math.huge)
			local pb=looks[b].price or (if b==1 then 0 else math.huge)
			return if pa==pb then a<b else pa<pb
		end)
		for n,i in order do
			local skin=looks[i]
			local card=action(self,list,(n-1)%2*199,math.floor((n-1)/2)*119,191,111,"",function()
				self.paintPick=i
				self:rebuild()
			end,if i==picked then "paper" else "tile")
			local mods=table.clone(profile.mods[gun] or {})
			mods.finish=skin.finish
			local view=self.previews:gun(card,gun,if skin.finish then 1 else i,10,5,171,56,ink,mods)
			view.BackgroundTransparency=1
			view.Ambient=Color3.new(.82,.83,.88)
			view.Active=false
			local color=if i==picked then ink else paper
			words(card,skin.name,11,62,171,22,16,color,Theme.Heavy)
			words(card,status(i),11,84,108,19,12,if i==picked then ink elseif i==worn then gold else fog,ui.mono)
			if skin.effect then words(card,"KILL FX",119,84,60,19,11,color,Theme.Bold,"right") end
		end

		local weapon=Arsenal.GUNS[gun]
		local width=self.w-506
		words(host,string.upper(weapon.title),478,77,width,54,38,paper,Theme.Display)
		local detail=slab(host,478,443,width,192,ink,.035)
		words(detail,string.upper(look.name),22,10,width-175,42,29,paper,Theme.Display)
		if look.effect then words(detail,"KILL FX",width-155,10,130,42,17,gold,Theme.Heavy,"right") end
		local owned=unlocked(picked)
		local locked=look.level or look.streak or look.rank
		local price=Skins.price("weapon",picked)
		local ready=profile.loaded and profile.owned[gun] and (owned or (not locked and profile.skulls>=price))
		local caption=if not profile.loaded then "LOADING"
			elseif not profile.owned[gun] then "WEAPON LOCKED   /   LEVEL "..weapon.unlockLevel
			elseif worn==picked then "EQUIPPED" elseif owned then "EQUIP SKIN"
			elseif locked then "UNLOCK AT "..status(picked)
			elseif not ready then "NEED "..(price-profile.skulls).." MORE SKULLS"
			else "BUY & EQUIP   /   "..status(picked)
		local hint=if look.rank then "Weapon mastery   /   Rank "..look.rank
			elseif not owned and not locked then "One purchase unlocks this finish for all weapons."
			elseif picked==1 then "Use the original finish for this weapon."
			else "Applies only to your "..weapon.title.."."
		words(detail,hint,22,56,width-44,34,16,fog,Theme.Body)
		action(self,detail,22,112,width-44,57,caption,function()
			if worn==picked or not ready then return end
			if look.finish then
				self:equip_mastery(gun,look.finish)
			elseif owned then
				self:wear_skin("weapon",picked,gun)
				self:rebuild()
			else
				self.wanted_skin={kind="weapon",index=picked,gun=gun}
				self.ctx.online:buy_skin("weapon",picked)
			end
		end,if ready and worn~=picked then "hot" else "tile",19)
	end
end
