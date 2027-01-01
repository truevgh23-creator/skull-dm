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
	for _,look in Skins.signature.byGun[gun] or {} do table.insert(looks,look) end
	return looks
end

local function current(profile,gun,looks)
	local mods=profile.mods[gun]
	if mods and mods.finish then
		for i,look in looks do
			if look.finish==mods.finish then return i end
		end
	end
	local selected=Skins.selected(gun)
	for i,look in looks do if look.code==selected then return i end end
	return selected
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
		self.paintPreview=if look.finish then 1 else look.code or picked
		self.finishPreview=look.finish

		local function unlocked(i)
			if looks[i].code then return self:skin_owned("weapon",looks[i].code) end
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
			return Skins.price("weapon",skin.code or i).." SKULLS"
		end

		local rail=slab(host,28,72,424,563,ink,.06)
		words(rail,string.upper(Arsenal.GUNS[gun].title),17,9,260,40,26,paper,Theme.Display)
		words(rail,#looks.." FINISHES",275,9,130,40,14,fog,ui.mono,"right")
		-- Keep the entire selection stroke within the scrolling clip on every edge.
		local pad=4
		local list=self:card_list(rail,"skins/"..gun,14-pad,57-pad,390+2*pad,490+2*pad,math.ceil(#looks/2)*162-8+2*pad)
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
			local card=action(self,list,pad+(n-1)%2*199,pad+math.floor((n-1)/2)*162,191,154,"",function()
				self.paintPick=i
				self:rebuild()
			end,if i==picked then "tile" else "dark")
			if i==picked then
				ui.make("UIStroke",card,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=gold,Thickness=1.5})
			end
			local mods=table.clone(profile.mods[gun] or {})
			mods.finish=skin.finish
			local view=self.previews:gun(card,gun,if skin.finish then 1 else skin.code or i,9,8,173,85,ink,mods)
			view.BackgroundTransparency=1
			view.Ambient=Color3.new(.82,.83,.88)
			view.Active=false
			words(card,string.upper(skin.name),6,94,179,26,17,paper,Theme.Display,"center")
			local cost=Skins.price("weapon",skin.code or i)
			if not unlocked(i) and cost<math.huge and not skin.rank then
				ui.skull(card,77,135,.62)
				words(card,tostring(cost),92,122,60,26,15,paper,Theme.Display)
			else
				words(card,status(i),7,122,177,25,14,if i==worn then gold else fog,Theme.Display,"center")
			end
			if skin.effect then words(card,"KILL FX",112,1,69,19,11,gold,Theme.Bold,"right") end
		end

		local weapon=Arsenal.GUNS[gun]
		local width=self.w-506
		words(host,string.upper(look.name),478,86,width-135,57,46,paper,Theme.Display)
		words(host,string.upper(weapon.title),478,143,width,31,21,gold,Theme.Display)
		if look.effect then words(host,"KILL FX",self.w-158,96,130,42,17,gold,Theme.Heavy,"right") end
		local owned=unlocked(picked)
		local locked=look.level or look.streak or look.rank
		local price=Skins.price("weapon",look.code or picked)
		local ready=profile.loaded and profile.owned[gun] and (owned or (not locked and profile.skulls>=price))
		local caption=if not profile.loaded then "LOADING"
			elseif not profile.owned[gun] then "WEAPON LOCKED   /   LEVEL "..weapon.unlockLevel
			elseif worn==picked then "EQUIPPED" elseif owned then "EQUIP SKIN"
			elseif locked then "UNLOCK AT "..status(picked)
			elseif not ready then "NEED "..(price-profile.skulls).." MORE SKULLS"
			else "BUY & EQUIP    "..price
		local hint=if look.rank then "Weapon mastery   /   Rank "..look.rank
			elseif look.code then "Exclusive finish for "..weapon.title.."."
			elseif not owned and not locked then "One purchase unlocks this finish for all weapons."
			elseif picked==1 then "Use the original finish for this weapon."
			else "Applies only to your "..weapon.title.."."
		words(host,"DRAG TO ROTATE",478,559,width-334,24,16,paper,Theme.Display)
		local desc=words(host,hint,478,584,width-339,46,15,fog,Theme.Body)
		desc.TextWrapped=true
		local buy=ready and not owned and not locked
		local button=action(self,host,self.w-348,569,320,58,caption,function()
			if worn==picked or not ready then return end
			if look.finish then
				self:equip_mastery(gun,look.finish)
			elseif owned then
				self:wear_skin("weapon",look.code or picked,gun)
				self:rebuild()
			else
				local code=look.code or picked
				self.wanted_skin={kind="weapon",index=code,gun=gun}
				self.ctx.online:buy_skin("weapon",code)
			end
		end,if ready and worn~=picked then "hot" else "tile",17)
		if buy then ui.skull(button,286,29,.77) end
	end
end
