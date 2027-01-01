-- Скины персонажа и раскраски оружия. Чтобы добавить свой, допиши строчку в список
local Config = require(script.Parent.Config)
local Stickman = require(script.Parent.Stickman)
local Wardrobe = require(script.Parent.Wardrobe)

local C = Color3.new

local Skins = {}

-- Скин это набор вещей гардероба (Wardrobe). Новые только в конец: в сохранении набор
-- записан своим номером. Наборы с case падают только из кейса целиком и не продаются,
-- наградные открываются уровнем (level) или семью входами подряд (streak)
local function set(name: string, about: string, data, items)
	data.name, data.about = name, about
	data.items = items
	return data
end

-- все части набора под его ключом
local function full(id: string)
	return { head = id, face = id, top = id, back = id, hands = id, legs = id, shoes = id, effect = "none" }
end

Skins.CHARACTERS = {
	set("Agent", "The classic suit.", {},
		{ head = "hair", face = "shades", top = "suit", back = "none", hands = "bare", legs = "suit", shoes = "brown", effect = "none" }),
	set("Ninja", "A giant shuriken and a scarf in the wind.", { case = "rare" }, full("ninja")),
	set("Juggernaut", "A walking bomb suit.", { case = "rare" }, full("juggernaut")),
	set("Synthwave", "Boombox on your back, the beat never stops.", { case = "rare" }, full("synth")),
	set("Reaper", require(script.Parent.Operators).reaper.about, { case = "epic" }, full("reaper")),
	set("Dino", "Full dinosaur. Wagging tail included.", { case = "rare" }, full("dino")),
	set("Cowboy", "Poncho, spurs and a coffin full of dynamite.", { case = "rare" }, full("cowboy")),
	set("Samurai", "Red armor, golden crescent, war banner and a great sword.", { case = "epic" }, full("samurai")),
	set("Demon", "Flapping wings, horns and lava veins.", { case = "legendary" }, full("demon")),
	set("Yeti", "White fur and a back full of ice.", { case = "epic" }, full("yeti")),
	set("Cyborg", "Glowing core and live thrusters.", { case = "epic" }, full("cyborg")),
	set("Shark", "Fins, teeth and a swimming tail.", { case = "epic" }, full("shark")),
	set("Seraph", "Wings of light.", { case = "legendary" }, full("seraph")),
	set("Astronaut", "Jetpack and moon boots.", { case = "epic" }, full("astronaut")),
	set("Skull King", "Three skulls circle their king.", { case = "legendary" }, full("king")),
	set("Nightshift", "Reward: log in 7 days in a row.", { streak = true }, full("phantom")),
	set("Bone Hunter", "Reward: reach level 10.", { level = 10 }, full("hunter")),
	set("Gold Reaper", "Reward: reach level 25.", { level = 25 }, full("gold")),
}

for _, outfit in require(script.Parent.Sweat) do
	table.insert(Skins.CHARACTERS,set(outfit.name,outfit.about,
		{case=outfit.case,level=outfit.level,collection=outfit.collection},full(outfit.id)))
end

for _,outfit in require(script.Parent.Arcade) do
	table.insert(Skins.CHARACTERS,set(outfit.name,outfit.about,{case=outfit.case,collection=outfit.collection},full(outfit.id)))
end

local Signature=require(script.Parent.Signature)
local Mods=require(script.Parent.Mods)
Skins.signature=Signature
Skins.GUNS = {
	{ name = "Standard" },
	{ name = "Gold", price = 20, metal = C(0.9, 0.66, 0.16), accent = C(1.0, 0.88, 0.45), wood = C(0.11, 0.085, 0.07), shine = true },
	{ name = "Arctic", price = 5, metal = C(0.85, 0.89, 0.94), accent = C(0.15, 0.68, 1.0), wood = C(0.22, 0.29, 0.4) },
	{ name = "Blood", price = 8, metal = C(0.45, 0.03, 0.04), accent = C(0.9, 0.86, 0.74), wood = C(0.07, 0.05, 0.05) },
	{ name = "Neon", price = 12, metal = C(0.09, 0.08, 0.14), accent = C(0.1, 1.0, 0.85), wood = C(1.0, 0.14, 0.65), glow = true },
	{ name = "Bone", level = 5, metal = C(0.84, 0.81, 0.7), accent = C(0.75, 0.06, 0.05), wood = C(0.3, 0.23, 0.17) },
	{ name = "Toxic", level = 15, metal = C(0.07, 0.11, 0.06), accent = C(0.45, 1.0, 0.12), wood = C(0.22, 0.8, 0.08), glow = true },
	{ name = "Void", level = 30, metal = C(0.05, 0.025, 0.09), accent = C(0.75, 0.3, 1.0), wood = C(0.45, 0.08, 0.95), glow = true },
	{ name="Sunfall", price=38, effect="sunfall", metal=C(.32,.058,.045), wood=C(.095,.035,.052), accent=C(1,.57,.11), shine=true },
	{ name="Glacier Pulse", price=38, effect="glacier", metal=C(.13,.30,.48), wood=C(.04,.095,.17), accent=C(.45,.97,1), shine=true },
}

-- Магазин: цена в черепах (0: есть у всех) и как купленное пишется в сохранении.
-- Наградные за черепа не купить: у них цена бесконечная
function Skins.price(kind: string, index: number): number
	local list = if kind == "character" then Skins.CHARACTERS else Skins.GUNS
	local look = list[index] or (if kind=="weapon" then Signature.byId[index] else nil)
	if not look or look.rank or look.level or look.streak or look.case then
		return math.huge
	end
	return look.price or 0
end

function Skins.exists(kind: string, index: number): boolean
	local list = if kind == "character" then Skins.CHARACTERS else Skins.GUNS
	return list[index] ~= nil or (kind=="weapon" and Signature.byId[index]~=nil)
end

-- наградные скины, положенные на этом уровне (ключи как в сохранении)
function Skins.owns(profile,kind,index)
 local entry=kind=="weapon" and Signature.byId[index]
 if entry then
  if not profile.owned[entry.gun] then return false end
  if entry.rank then
   return Mods.rank(entry.gun,profile.weaponXP[entry.gun] or 0)>=entry.rank
  end
 end
 return Skins.price(kind,index)==0 or profile.skins[Skins.key(kind,index)]==true
end

function Skins.earned(level: number): { string }
	local out = {}
	for _, kind in { "character", "weapon" } do
		for i, look in (if kind == "character" then Skins.CHARACTERS else Skins.GUNS) do
			if look.level and level >= look.level then
				table.insert(out, Skins.key(kind, i))
			end
		end
	end
	return out
end

-- ключ скина за семь входов подряд
function Skins.streak_key(): string?
	for i, look in Skins.CHARACTERS do
		if look.streak then
			return Skins.key("character", i)
		end
	end
	return nil
end

function Skins.key(kind: string, index: number): string
	return `{if kind == "character" then "c" else "g"}{index}`
end

-- Вещи гардероба ----------------------------------------------------------
-- Части набора по отдельности не продаются: они свои, пока свой весь набор

local SOURCES = {}
for i, look in Skins.CHARACTERS do
	for slot, id in look.items do
		assert(Wardrobe.item(slot, id), `SKULL DM: в наборе {look.name} нет вещи {slot}/{id}`)
		local key = Wardrobe.key(slot, id)
		SOURCES[key] = SOURCES[key] or i
	end
end

-- номер набора, в котором лежит эта вещь
function Skins.source(slot: string, id: string): number?
	return SOURCES[Wardrobe.key(slot, id)]
end

function Skins.owns_set(owned, index: number): boolean
	return Skins.price("character", index) == 0 or owned[Skins.key("character", index)] == true
end

function Skins.owns_item(owned, slot: string, id: string): boolean
	local item = Wardrobe.item(slot, id)
	if not item then
		return false
	end
	if item.free then
		return true
	end
	local set = Skins.source(slot, id)
	return set ~= nil and Skins.owns_set(owned, set)
end

-- basic, rare, epic, legendary или reward: цвет карточки набора
function Skins.set_rarity(index: number): string
	local look = Skins.CHARACTERS[index]
	if look.level or look.streak then
		return "reward"
	end
	return look.case or "basic"
end

function Skins.rarity(slot: string, id: string): string
	local item = Wardrobe.item(slot, id)
	if slot == "effect" then
		return if id == "none" then "basic" else "unusual"
	end
	local set = Skins.source(slot, id)
	if not item or item.free or not set then
		return "basic"
	end
	return Skins.set_rarity(set)
end

-- что на ком будет: набор skin, поверх него выбранные вещи wear ({ слот = id })
function Skins.outfit(skin: number, wear): { [string]: string }
	local out = table.clone(Skins.CHARACTERS[math.clamp(skin, 1, #Skins.CHARACTERS)].items)
	for slot, id in wear or {} do
		if Wardrobe.item(slot, id) then
			out[slot] = id
		end
	end
	return out
end

function Skins.look(skin: number, wear)
	return Wardrobe.compose(Skins.outfit(skin, wear))
end

-- Аньюжки ------------------------------------------------------------------

function Skins.owns_unusual(owned, hat: string, effect: string): boolean
	return owned[Wardrobe.unusual_key(hat, effect)] == true
end

-- все свои аньюжные шапки, в порядке гардероба
function Skins.unusuals(owned): { { hat: string, effect: string } }
	local out = {}
	for _, hat in Wardrobe.ITEMS.head do
		for _, fx in Wardrobe.ITEMS.effect do
			if Skins.owns_unusual(owned, hat.id, fx.id) then
				table.insert(out, { hat = hat.id, effect = fx.id })
			end
		end
	end
	return out
end

-- из выбранных вещей остаётся только то, что у игрока есть. skin это уже проверенный набор.
-- Эффект сам по себе не носят: он приходит с аньюжной шапкой или с набором
function Skins.valid_wear(owned, skin: number, wear): { [string]: string }
	local out = {}
	if type(wear) ~= "table" then
		return out
	end
	local set = Skins.CHARACTERS[math.clamp(skin, 1, #Skins.CHARACTERS)].items
	local head = if type(wear.head) == "string" and wear.head ~= "" then wear.head else set.head
	local effect = wear.effect
	local unusual = type(effect) == "string" and effect ~= "none" and Skins.owns_unusual(owned, head, effect)
	for _, slot in Wardrobe.SLOTS do
		local id = wear[slot.id]
		if type(id) ~= "string" or id == "" then
			continue
		end
		if slot.id == "effect" then
			if unusual or id == "none" or id == set.effect then
				out.effect = id
			end
		elseif (slot.id == "head" and unusual) or Skins.owns_item(owned, slot.id, id) then
			out[slot.id] = id
		end
	end
	-- эффект набора держится только на его шапке
	if out.head and out.head ~= set.head and not unusual then
		out.effect = "none"
	end
	return out
end

-- выбранные вещи из настроек: пустая строка значит «как в наборе»
function Skins.wear(): { [string]: string }
	local out = {}
	for _, slot in Wardrobe.SLOTS do
		local id = Config.values["wear_" .. slot.id]
		if id ~= "" and Wardrobe.item(slot.id, id) then
			out[slot.id] = id
		end
	end
	return out
end

function Skins.character()
	return Skins.CHARACTERS[math.clamp(Config.values.skin, 1, #Skins.CHARACTERS)]
end

function Skins.selected(id,source)
	local index
	if source==nil then
		index=Config.values["paint_"..id] or Config.values.gun_skin
	elseif type(source)=="table" then
		index=source[id]
	else
		index=source
	end
	if Signature.byId[index] and Signature.byId[index].gun==id then return index end
	return if type(index)=="number" and Skins.GUNS[index] then index else 1
end

function Skins.equipped()
	local map={}
	for _,id in require(script.Parent.Arsenal).ORDER do
		local value=Skins.selected(id)
		if value~=1 then map[id]=value end
	end
	return map
end

function Skins.gun(id)
	local i=Skins.selected(id)
	return Signature.byId[i] or Skins.GUNS[i]
end

local Surfaces=require(script.Parent.WeaponSurfaces)
local mastery = {
	kintsugi = { name="Gold Fault", metal=C(.055,.058,.067), wood=C(.22,.045,.06), mod=C(.76,.49,.18), accent=C(1,.81,.39), shine=true },
	prism = { name="Prism", metal=C(.68,.84,.93), wood=C(.11,.17,.35), mod=C(.25,.37,.57), accent=C(.39,.95,1), shine=true },
	eclipse = { name="Eclipse", metal=C(.052,.026,.097), wood=C(.14,.02,.08), mod=C(.095,.03,.13), accent=C(1,.045,.15), glow=true },
}
local function paint(node,look,hands)
	for _,child in node.children do
		local role=child.role
		if child.size and role and role~="inlay" and role~="glass" and role~="liquid" and role~="cap" and role~="shell" then
			if role=="hand" then
				child.color=hands
			elseif look.metal then
				child.color,child.material,child.reflect=Signature.finish(look,child)
			else
				child.color,child.material,child.reflect=child.base,Enum.Material.SmoothPlastic,0
			end
		end
		if #child.children>0 then paint(child,look,hands) end
	end
end

local function coat(node,look,hands)
	if look==Skins.GUNS[1] then look=mastery[node.finish] or look end
	if node.weaponKind then Surfaces.fit(node) end
	paint(node,look,hands)
	if node.weaponKind then Signature.inlay(node,look) end
end

local function at(list, i: number)
	return list[math.clamp(i, 1, #list)]
end

-- Покрасить один ствол отдельно от персонажа
function Skins.paint(node, gun_skin: number)
	local look=Signature.byId[gun_skin] or at(Skins.GUNS, gun_skin)
	coat(node,look,Stickman.SKIN)
end

-- Одевает модель и красит список оружия. Возвращает цвет кистей
function Skins.dress(model, nodes, skin: number, gun_skin, wear): Color3
	local look = Skins.look(skin, wear)
	model:wear(look)
	local hands = look.gloves or look.skin or Stickman.SKIN
	for id, node in nodes do
		local i=Skins.selected(id,gun_skin)
		local finish=Signature.byId[i] or Skins.GUNS[i]
		coat(node,finish,hands)
	end
	return hands
end

-- Свой персонаж и всё оружие в инвентаре по настройкам
-- skin, gun_skin и wear: примерка в магазине, без них то, что надето
function Skins.apply(model, weapon, skin: number?, gun_skin, wear)
	local nodes = {}
	for _, item in weapon.items do
		nodes[item.kind]=item.parts.node
	end
	local hands = Skins.dress(model, nodes, skin or Config.values.skin, gun_skin,
		wear or Skins.wear())
	for _, child in weapon.wall_hand.children do
		child.color, child.base = hands, hands
	end
end

return Skins
