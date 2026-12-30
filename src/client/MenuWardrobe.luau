-- Гардероб и кейс: наборы, их части по слотам, скины оружия и лента открытия кейса
local Mods = require(script.Parent.Mods)
local Arsenal=require(script.Parent.Arsenal)
local Theme = require(script.Parent.Theme)
local Config = require(script.Parent.Config)
local Input = require(script.Parent.Input)
local Skins = require(script.Parent.Skins)
local Wardrobe = require(script.Parent.Wardrobe)
local Cases = require(script.Parent.Cases)
local Audio = require(script.Parent.Audio)
local Sounds = require(script.Parent.Sounds)

local V = Vector3.new
local C = Color3.new
local floor, ceil, min, max, sin = math.floor, math.ceil, math.min, math.max, math.sin

local ACCENT = Theme.Highlight
local TEXT = Theme.Text
local MUTED = Theme.Muted
local PANEL = Theme.Panel
local WHITE = C(1, 1, 1)
local BLACK = C(0, 0, 0)
local GOOD = C(0.5, 0.92, 0.55)
local BAD = C(1.0, 0.45, 0.38)

local TABS = { { "weapon", "Weapons" }, { "character", "Outfits" }, { "outfit", "Mix & match" } }
-- куда смотрит камера, когда выбирают вещь в слоте: высота от центра тела и расстояние
local SLOT_VIEWS = {
	head = { 0.74, 1.9 }, face = { 0.7, 1.5 }, top = { 0.33, 2.5 }, back = { 0.35, 3.1 }, hands = { 0.22, 2.4 },
	legs = { -0.38, 2.8 }, shoes = { -0.66, 2.3 }, effect = { 0.86, 2.8 }, cases = { 0.25, 4.4 },
}

-- лента кейса: карточка, шаг, сколько карточек и на какой выпавшая
local CARD_W, CARD_H, STEP = 108, 146, 114
local REEL_COUNT, REEL_WIN = 52, 46
local REEL_W = 680
local SPIN = 3.8
local CASE_PANEL = 760 -- правый край окна кейса, персонаж стоит правее
-- что стоит на ленте, пока кейс не открывали
local SHOWCASE = { "Demon", "Ninja", "Yeti", "Skull King", "Dino", "Seraph" }

return function(Menu, kit)
	local frame, corner, label, title, skull_icon, make = kit.frame, kit.corner, kit.label, kit.title, kit.skull_icon, kit.make

	local function bold(node)
		node.FontFace = Theme.Bold
		return node
	end

	-- что своё ----------------------------------------------------------

	function Menu:skin_owned(kind: string, index: number): boolean
		return Skins.price(kind, index) == 0 or self.ctx.online.profile.skins[Skins.key(kind, index)] == true
	end

	function Menu:item_owned(slot: string, id: string): boolean
		return Skins.owns_item(self.ctx.online.profile.skins, slot, id)
	end

	-- что сейчас в слоте: выбранное поверх набора или вещь самого набора
	-- в настройках не должно остаться вещей, которых у игрока нет
	function Menu:check_wear()
		local clean = Skins.valid_wear(self.ctx.online.profile.skins, Config.values.skin, Skins.wear())
		for _, slot in Wardrobe.SLOTS do
			Config.values["wear_" .. slot.id] = clean[slot.id] or ""
		end
	end

	-- название аньюжки: эффект и шапка
	local function unusual_name(hat: string, effect: string): string
		return `{Wardrobe.item("effect", effect).name} {Wardrobe.item("head", hat).name}`
	end

	local function set_items()
		return Skins.CHARACTERS[Config.values.skin].items
	end

	-- что будет, если к надетому добавить вещь. Эффект приходит только со своей шапкой
	local function try_on(wear, slot: string, id: string, effect: string?)
		wear[slot] = id
		if slot == "head" then
			local set = set_items()
			wear.effect = effect or (if id == set.head then set.effect else "none")
		end
		return wear
	end

	-- надета ли сейчас аньюжная шапка
	function Menu:wears_unusual(hat: string, effect: string): boolean
		local worn = Skins.outfit(Config.values.skin, Skins.wear())
		return worn.head == hat and worn.effect == effect
	end

	-- одеть своего персонажа так, как сейчас настроено, и сказать серверу
	local function dress_self(menu)
		Skins.apply(menu.ctx.player.model, menu.ctx.weapon)
		menu.ctx.online:look()
		menu.ctx.online:saveOptions()
	end

	-- Надеть купленное: набор целиком или раскраску оружия
	function Menu:wear_skin(kind: string, index: number, gun: string?)
		if kind=="weapon" then
			local id=gun or self.wardrobeGun
			if not id or not Arsenal.valid(id) or not self:skin_owned(kind,index) then return end
			local equipped = self.ctx.online.profile.mods[id]
			if equipped and equipped.finish then self.ctx.online:mod_equip(id,"finish",nil) end
			Config.values["paint_"..id]=index
		else
			Config.values.skin=index
			for _, slot in Wardrobe.SLOTS do
				Config.values["wear_" .. slot.id] = ""
			end
		end
		dress_self(self)
	end

	function Menu:wear_item(slot: string, id: string)
		local set = set_items()
		Config.values["wear_" .. slot] = if id == set[slot] then "" else id
		if slot == "head" then
			-- эффект набора только на его шапке, аньюжный уходит вместе со своей
			Config.values.wear_effect = if id == set.head then "" else "none"
		end
		dress_self(self)
	end

	function Menu:wear_unusual(hat: string, effect: string)
		local set = set_items()
		Config.values.wear_head = if hat == set.head then "" else hat
		Config.values.wear_effect = if hat == set.head and effect == set.effect then "" else effect
		dress_self(self)
	end

	-- Примерка ------------------------------------------------------------

	-- показать на персонаже то, на что смотрят в гардеробе или что выпало из кейса
	function Menu:preview_skin()
		local model, weapon = self.ctx.player.model, self.ctx.weapon
		local skin, wear = Config.values.skin, nil
		if self.page == "cases" then
			-- выпавший набор целиком, а пока не открывали, тот, на который нажали
			local case = self.case
			if case and case.state == "done" and case.index then
				skin, wear = case.index, if case.effect and Skins.CHARACTERS[case.index].items.head~="demon" then { effect = case.effect } else {}
			elseif case and case.peek then
				skin, wear = case.peek, {}
			end
		elseif self.closet == "outfit" then
			local pick = self.item_pick
			if pick then
				wear = try_on(Skins.wear(), pick.slot, pick.id, pick.effect)
			end
		else
			local pick = self.skin_pick
			if pick and pick.kind == "character" then
				skin, wear = pick.index, {}
			end
		end
		Skins.apply(model, weapon, skin, nil, wear)
	end

	-- спиной к камере, когда смотрят на то, что носят за спиной
	function Menu:face_closet()
		if self.state ~= "main" then
			return
		end
		local back = self.page == "shop" and self.closet == "outfit" and self.slot == "back"
		self:turn(if back then 0.35 else math.pi)
	end

	-- Камера гардероба: персонаж в середине части экрана, свободной от окна
	function Menu:closet_view(): (CFrame?, number?)
		local name, edge
		if self.page == "cases" then
			if not (self.case and (self.case.peek or self.case.state == "done")) then return nil, nil end
			name, edge = "cases", CASE_PANEL
		elseif self.page=="shop" and self.closet=="character" then
 name,edge="cases",514
 elseif self.page == "shop" and self.closet == "outfit" then
			name, edge = self.slot or "head", 540
			-- с эффектом камера отходит и смотрит выше, чтобы было видно и его
			if name == "head" then
				local pick = self.item_pick
				local wear = Skins.wear()
				if pick and pick.slot == "head" then
					wear = try_on(wear, "head", pick.id, pick.effect)
				end
				if Skins.outfit(Config.values.skin, wear).effect ~= "none" then
					name = "effect"
				end
			end
		else
			return nil, nil
		end
		local height, distance = SLOT_VIEWS[name][1], SLOT_VIEWS[name][2]
		local free = (edge + self.w) / 2
		-- рядом с окном кейса места меньше: чуть отходим, чтобы персонаж не заезжал за него
		if edge == CASE_PANEL then
			distance *= math.max(1, 440 / math.max(1, self.w - edge))
		end
		local scale = self.pageScale or 1
		free = self.w / 2 + (free - self.w / 2) * scale
		local side = -(free - self.w / 2) * 2 * distance * math.tan(math.rad(20)) / self.h
		local at = self.ctx.player.body.pos + V(side, height, 0)
		local sway = V(sin(self.clock * 0.4) * 0.02, sin(self.clock * 0.27) * 0.012, 0)
		return CFrame.lookAt(at + V(0.25, 0.1, distance) + sway, at), 40
	end

	-- Гардероб ------------------------------------------------------------

	function Menu:set_closet(name: string)
		local weapon = self.ctx.weapon
		self.closet = name
		self.wardrobeGun,self.skin_pick=nil,nil
		if name == "outfit" then
			self.slot = self.slot or "head"
			self.item_pick = nil
			weapon:equip(1)
		elseif name=="character" then
			self.skin_pick={kind=name,index=Config.values.skin}
			weapon:equip(1)
		end
		if self.state == "main" then
			weapon.lobby = "rest"
		end
		self:face_closet()
		self:preview_skin()
	end

	local function note_box(screen, y: number, text: string, color: Color3)
		local box = frame(screen, 56, y, 434, 40, WHITE, 0.92)
		corner(box, 12)
		bold(label(box, text, 17, color, 0, 0, 434, 40, "center"))
	end

	-- подложка под картинкой: цвет редкости, приглушённый, чтобы тёмные вещи читались
	local function backdrop(rarity: string): Color3
		return Cases.style(rarity).color:Lerp(Theme.Panel, 0.88)
	end

	-- список карточек с прокруткой; где остановились, там и откроется после перестройки
	function Menu:card_list(screen, key: string, x: number, y: number, w: number, h: number, full: number)
		local list = make("ScrollingFrame", screen, {
			Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w + 8, h), BorderSizePixel = 0,
			BackgroundTransparency = 1, ScrollingDirection = Enum.ScrollingDirection.Y,
			CanvasSize = UDim2.fromOffset(0, full), ScrollBarThickness = if full > h then 5 else 0,
			ScrollBarImageColor3 = ACCENT, Selectable = false,
		})
		self.scrolls = self.scrolls or {}
		local kept = self.scrolls[key]
		if kept then
			list.CanvasPosition = kept
		end
		self.scrolling = { key = key, list = list }
		return list
	end

	function Menu:keep_scroll()
		local open = self.scrolling
		if open then
			self.scrolls[open.key] = open.list.CanvasPosition
			self.scrolling = nil
		end
	end

	-- открыть кейс из гардероба, сразу с нужным набором на персонаже
	local function to_case(menu, index: number)
		menu:open_page("cases")
		menu.case.collection = Skins.CHARACTERS[index].collection
		menu.case.peek = index
		menu:preview_skin()
		menu:rebuild()
	end

	-- откуда берётся набор: вместо кнопки покупки
	local function set_source(menu, screen, y: number, index: number): number
		local look = Skins.CHARACTERS[index]
		if look.level or look.streak then
			note_box(screen, y, if look.level then `UNLOCKS AT LEVEL {look.level}` else "7 DAYS OF DAILY REWARDS", ACCENT)
			return y
		end
		local style = Cases.style(Skins.set_rarity(index))
		bold(label(screen, if look.collection then "Available in the Sweat Case" else "Available in the Skin Case", 14, style.color, 56, y, 434, 18))
		y += 22
		menu:button(screen, 56, y, 434, 40, `Preview {look.name} in cases`, function()
			to_case(menu, index)
		end, 18, "center", true)
		return y
	end

	-- есть ли аньюжная шапка этого набора
	local function set_unusual(skins, index: number): boolean
		local head = Skins.CHARACTERS[index].items.head
		for _, entry in Skins.unusuals(skins) do
			if entry.hat == head then
				return true
			end
		end
		return false
	end

	local RANK = { basic = 0, common = 0.5, rare = 1, epic = 2, legendary = 3, reward = 4 }

	-- наборы и раскраски оружия: картинка, название и откуда взять, по три в ряд
	local function build_sets(menu, screen)
		local skins = menu.ctx.online.profile.skins
		local kind, list, setting = "character", Skins.CHARACTERS, "skin"
		local picked = if menu.skin_pick and menu.skin_pick.kind == kind then menu.skin_pick.index else Config.values[setting]
		picked = math.clamp(picked, 1, #list)
		-- эффект на своей шапке набор не разбирает
		local mixed = false
		for slot in Skins.wear() do
			mixed = mixed or slot ~= "effect"
		end
		local order = {}
		local grades={"all","basic","common","rare","epic","legendary","reward"}
 local stock={"ALL ITEMS","OWNED","NOT OWNED"}
 local grade=grades[menu.grade or 1]
 local mode=menu.stock or 1
 menu:button(screen,56,146,212,34,"RARITY   /   "..string.upper(grade),function()
 menu.grade=(menu.grade or 1)%#grades+1 menu:rebuild() end,14)
 menu:button(screen,276,146,214,34,stock[mode],function() menu.stock=mode%3+1 menu:rebuild() end,14)
 for i=1,#list do
 local r=Skins.set_rarity(i)
 if (grade=="all" or grade==r) and (mode==1 or (mode==2)==menu:skin_owned(kind,i)) then table.insert(order,i) end
 end
		local function rank(i: number): number
			return RANK[Skins.set_rarity(i)] * 1000 + (list[i].level or 0)
		end
		table.sort(order, function(a, b)
			local first, second = rank(a), rank(b)
			return if first == second then a < b else first < second
		end)
		local picture = 116
		local row = picture + 48
		local full = max(1,ceil(#order / 3)) * row - 6
		local under = 140
		local height = min(full, floor(menu.h) - 190 - under - 20)
		local scroll = menu:card_list(screen, kind, 56, 190, 434, height, full)
 if #order==0 then label(scroll,"No matching skins",16,MUTED,12,16,385,36) end
		for slot, i in order do
			local look = list[i]
			local x, y = ((slot - 1) % 3) * 147, floor((slot - 1) / 3) * row
			local owned = menu:skin_owned(kind, i)
			local worn = Config.values[setting] == i
			local selected = i == picked
			local card = menu:button(scroll, x, y, 140, row - 6, "", function()
				menu.skin_pick = { kind = kind, index = i }
				menu:preview_skin()
				menu:rebuild()
			end, 16, "left", selected)
			local rarity = Skins.set_rarity(i)
			local style = Cases.style(rarity)
			local color = backdrop(rarity)
			menu.previews:set(card, i, 4, 4, 132, picture, color)
			local name = bold(label(card, look.name, 14, WHITE, 8, picture + 6, 126, 18))
			name.TextTruncate = Enum.TextTruncate.AtEnd
			local line = picture + 25
			if set_unusual(skins, i) then
				bold(label(card, "UNUSUAL", 10, if selected then WHITE else Cases.style("unusual").color,
					78, line, 56, 14, "right"))
			end
			if owned then
				bold(label(card, if not worn then "OWNED" elseif mixed then "BASE" else "ON", 11,
					if selected then WHITE else GOOD, 8, line, 70, 14))
			elseif look.level or look.streak then
				bold(label(card, if look.level then `LVL {look.level}` else "7 DAYS", 11,
					if selected then WHITE else style.color, 8, line, 70, 14))
			else
				bold(label(card, style.title.." CASE", 11, style.color, 8, line, 110, 14))
			end
		end
		local y = 190 + height + 8
		local look = list[picked]
		label(screen, look.about or look.name, 14, MUTED, 56, y, 434, 20).TextTruncate = Enum.TextTruncate.AtEnd
		y += 22
		if menu:skin_owned(kind, picked) then
			local worn = Config.values[setting] == picked and not mixed
			local word = if worn then "EQUIPPED" else "EQUIP SET"
			menu:button(screen, 56, y, 434, 40, word, function()
				if not worn then
					menu:wear_skin(kind, picked)
					menu:rebuild()
				end
			end, 20, "center", not worn)
		else
			y = set_source(menu, screen, y, picked)
		end
		return y + 46
	end

	-- свой слот, вещи в нём и кнопка под ними
	local function build_outfit(menu, screen)
		local slot = menu.slot or "head"
		if slot == "effect" then
			slot = "head"
		end
		local skins = menu.ctx.online.profile.skins
		local worn = Skins.outfit(Config.values.skin, Skins.wear())
		local row = 0
		for _, entry in Wardrobe.SLOTS do
			if entry.id == "effect" then
				continue -- эффект не отдельная вещь: он на аньюжной шапке
			end
			local y = 146 + row * 41
			row += 1
			local chosen = entry.id == slot
			local button = menu:button(screen, 56, y, 92, 37, "", function()
				menu.slot, menu.item_pick, menu.denied = entry.id, nil, nil
				menu:face_closet()
				menu:preview_skin()
				menu:rebuild()
			end, 14, "left", chosen)
			bold(label(button, string.upper(entry.title), 13, WHITE, 8, 3, 80, 17))
			local shown = Wardrobe.item(entry.id, worn[entry.id]).name
			if entry.id == "head" and Skins.owns_unusual(skins, worn.head, worn.effect) then
				shown = "UNUSUAL"
			end
			local name = label(button, shown, 9, if chosen then WHITE else MUTED, 8, 21, 80, 13)
			name.TextTruncate = Enum.TextTruncate.AtEnd
		end
		menu:button(screen, 56, 146 + row * 41, 92, 37, "RESET", function()
			menu.item_pick = nil
			menu:wear_skin("character", Config.values.skin)
			menu:preview_skin()
			menu:rebuild()
		end, 13)

		-- свои аньюжки по шапкам: такая шапка стоит первой, эффект выбирают сбоку
		local mine = {}
		if slot == "head" then
			for _, entry in Skins.unusuals(skins) do
				mine[entry.hat] = mine[entry.hat] or {}
				table.insert(mine[entry.hat], entry.effect)
			end
		end
		-- дальше базовое, своё и всё остальное по редкости
		local order = {}
		for n, item in Wardrobe.ITEMS[slot] do
			local rank = if mine[item.id] then -1 elseif item.free then 0 elseif menu:item_owned(slot, item.id) then 1
				else 2 + RANK[Skins.rarity(slot, item.id)]
			table.insert(order, { item = item, rank = rank, at = n })
		end
		table.sort(order, function(a, b)
			return if a.rank == b.rank then a.at < b.at else a.rank < b.rank
		end)

		-- что выбрано: то, на что нажали, иначе надетое
		local pick = if menu.item_pick and menu.item_pick.slot == slot then menu.item_pick else nil
		local picked, picked_effect = worn[slot], nil
		if pick then
			picked, picked_effect = pick.id, pick.effect
		elseif slot == "head" and Skins.owns_unusual(skins, worn.head, worn.effect) then
			picked_effect = worn.effect
		end

		local unusual_style = Cases.style("unusual")
		local row_h, picture = 134, 86
		local full = ceil(#order / 3) * row_h - 6
		local height = min(full, floor(menu.h) - 146 - 144 - 20)
		local scroll = menu:card_list(screen, slot, 154, 146, 336, height, full)
		-- с каким эффектом показать шапку: выбранный, надетый или первый из своих
		local function effect_of(hat: string): string
			local list = mine[hat]
			if picked == hat and picked_effect then
				return picked_effect
			end
			if worn.head == hat and table.find(list, worn.effect) then
				return worn.effect
			end
			return list[1]
		end

		for n, entry in order do
			local x, y = ((n - 1) % 3) * 114, floor((n - 1) / 3) * row_h
			local line = picture + 27
			local item = entry.item
			local effects = mine[item.id]
			local selected = item.id == picked
			local card = menu:button(scroll, x, y, 108, row_h - 6, "", function()
				menu.item_pick, menu.denied = { slot = slot, id = item.id, effect = effects and effect_of(item.id) }, nil
				menu:preview_skin()
				menu:rebuild()
			end, 14, "left", selected)
			local rarity = Skins.rarity(slot, item.id)
			local style = Cases.style(rarity)
			if effects then
				menu.previews:unusual(card, item.id, effect_of(item.id), 4, 4, 100, picture, backdrop("unusual"))
				style = unusual_style
			else
				menu.previews:item(card, slot, item.id, 4, 4, 100, picture, backdrop(rarity))
			end
			local name = bold(label(card, item.name, 12, WHITE, 6, picture + 10, 100, 17))
			name.TextTruncate = Enum.TextTruncate.AtEnd
			local set = Skins.source(slot, item.id)
			local on = worn[slot] == item.id
			if effects then
				bold(label(card, `UNUSUAL x{#effects}`, 10, if selected then WHITE else unusual_style.color, 6, line, 76, 14))
				if on then
					bold(label(card, "ON", 11, if selected then WHITE else GOOD, 82, line, 22, 14, "right"))
				end
			elseif on then
				bold(label(card, "ON", 11, if selected then WHITE else GOOD, 6, line, 80, 14))
			elseif menu:item_owned(slot, item.id) then
				label(card, "OWNED", 11, if selected then WHITE else GOOD, 6, line, 80, 14)
			else
				-- чужая часть: из какого она набора
				local from = bold(label(card, `{string.upper(Skins.CHARACTERS[set].name)} SET`, 10,
					if selected then WHITE else style.color, 6, line, 100, 14))
				from.TextTruncate = Enum.TextTruncate.AtEnd
			end
		end

		-- эффекты выбранной шапки: столбиком справа от карточек
		if mine[picked] then
			bold(label(screen, "EFFECT", 13, unusual_style.color, 506, 146, 150, 18))
			local choices = { "none" }
			for _, effect in mine[picked] do
				table.insert(choices, effect)
			end
			for i, effect in choices do
				local chosen = (picked_effect or "none") == effect
				local word = if effect == "none" then "No effect" else Wardrobe.item("effect", effect).name
				menu:button(screen, 506, 136 + i * 30, 150, 28, word, function()
					menu.item_pick, menu.denied = { slot = "head", id = picked, effect = if effect == "none" then nil else effect }, nil
					menu:preview_skin()
					menu:rebuild()
				end, 12, "center", chosen)
			end
		end

		local y = 146 + max(height, (row + 1) * 41) + 6
		if picked_effect then
			bold(label(screen, `UNUSUAL  •  {unusual_name(picked, picked_effect)}`, 13, unusual_style.color, 56, y, 434, 20))
			y += 22
			local on = menu:wears_unusual(picked, picked_effect)
			menu:button(screen, 56, y, 434, 40, if on then "EQUIPPED" else "EQUIP", function()
				if not on then
					menu:wear_unusual(picked, picked_effect)
					menu:rebuild()
				end
			end, 20, "center", not on)
			return y + 46
		end

		local style = Cases.style(Skins.rarity(slot, picked))
		local set = Skins.source(slot, picked)
		local from = if Wardrobe.item(slot, picked).free or not set then "always yours"
			else `part of the {Skins.CHARACTERS[set].name} set`
		bold(label(screen, `{style.title}  •  {from}`, 13, style.color, 56, y, 434, 20))
		y += 22
		if menu:item_owned(slot, picked) then
			local on = worn[slot] == picked and not (slot == "head" and Skins.owns_unusual(skins, worn.head, worn.effect))
			menu:button(screen, 56, y, 434, 40, if on then "EQUIPPED" else "EQUIP", function()
				if not on then
					menu:wear_item(slot, picked)
					menu:rebuild()
				end
			end, 20, "center", not on)
		else
			y = set_source(menu, screen, y, set)
		end
		return y + 46
	end

	function Menu:equip_mastery(gun, finish)
		Config.values["paint_"..gun] = 1
		self.ctx.online:mod_equip(gun, "finish", finish)
		dress_self(self)
	end

	local function options(gun)
		local looks = table.clone(Skins.GUNS)
		for rank, id in Mods.track(gun) do
			if Mods.FINISH[id] then
				table.insert(looks, {name=Mods.FINISH[id], finish=id, rank=rank})
			end
		end
		return looks
	end

	local function current(profile, gun, looks)
		local mods = profile.mods[gun]
		if mods and mods.finish then
			for i, look in looks do
				if look.finish == mods.finish then return i end
			end
		end
		return Skins.selected(gun)
	end

	local function picture(menu, card, gun, index, x, y, w, h, finish)
		local mods = table.clone(menu.ctx.online.profile.mods[gun] or {})
		mods.finish = finish
		if finish then index = 1 end
		local view = menu.previews:gun(card, gun, index, x, y, w, h, PANEL, mods)
		view.BackgroundTransparency = 1
		view.Ambient = C(.82,.83,.88)
		view.Active = false
	end

	local function catalog(menu, host)
		local filter = menu.weaponCategory or 0
		local function chip(i, text)
			menu:button(host, 24 + i * 113, 86, 105, 34, text, function()
				menu.weaponCategory = i
				menu:rebuild()
			end, 13, "center", filter == i, "soft")
		end
		chip(0, "ALL  "..#Arsenal.ORDER)
		for i, category in Arsenal.CATEGORIES do chip(i, category.title) end
		local ids = if filter == 0 then Arsenal.ORDER else Arsenal.CATEGORIES[filter].list
		local list = menu:card_list(host, "guns/"..filter, 24, 136, 1000, 452, ceil(#ids/4)*153-9)
		for n, gun in ids do
			local x, y = (n-1)%4*252, floor((n-1)/4)*153
			local looks = options(gun)
			local idx = current(menu.ctx.online.profile, gun, looks)
			local look = looks[idx]
			local card = menu:button(list, x, y, 244, 144, "", function()
				menu.wardrobeGun = gun
				menu.skin_pick = {kind="weapon", index=idx}
				menu:rebuild()
			end)
			picture(menu, card, gun, idx, 16, 8, 212, 84, look.finish)
			title(card, string.upper(Arsenal.GUNS[gun].title), 17, 14, 94, 218, 22)
			bold(label(card, look.name, 14, if idx==1 then MUTED else ACCENT, 14, 116, 165, 20))
			if look.effect then bold(label(card, "KILL FX", 11, TEXT, 161, 116, 68, 20, "right")) end
		end
	end

	local function finishes(menu, host, gun)
		local profile = menu.ctx.online.profile
		local looks = options(gun)
		local worn = current(profile, gun, looks)
		local picked = if menu.skin_pick then menu.skin_pick.index else worn
		local look = looks[picked]
		local function unlocked(i)
			if not looks[i].finish then return menu:skin_owned("weapon", i) end
			return profile.owned[gun] and Mods.unlocked(gun,(profile.weaponXP or {})[gun] or 0,looks[i].finish)
		end
		local function status(i)
			local skin = looks[i]
			if i == worn then return "EQUIPPED" end
			if unlocked(i) then return "OWNED" end
			if skin.rank then return "RANK "..skin.rank end
			if skin.level then return "LEVEL "..skin.level end
			if skin.streak then return "7 DAYS" end
			return Skins.price("weapon", i).." SKULLS"
		end
		bold(label(host, "FINISHES   /   "..#looks, 14, MUTED, 24, 85, 390, 26))
		local list = menu:card_list(host, "skins/"..gun, 24, 120, 402, 466, ceil(#looks/2)*118-8)
		-- Sort display positions only. Purchases and saved finishes use the original IDs.
		local order = {}
		for i in looks do table.insert(order, i) end
		table.sort(order, function(a,b)
			local pa = looks[a].price or (if a==1 then 0 else math.huge)
			local pb = looks[b].price or (if b==1 then 0 else math.huge)
			return if pa==pb then a<b else pa<pb
		end)
		for n, i in order do
			local skin = looks[i]
			local x, y = (n-1)%2*205, floor((n-1)/2)*118
			local card = menu:button(list, x, y, 197, 110, "", function()
				menu.skin_pick = {kind="weapon", index=i}
				menu:rebuild()
			end, 14, "left", i==picked)
			picture(menu, card, gun, i, 12, 6, 173, 57, skin.finish)
			bold(label(card, skin.name, 16, if i==picked then ACCENT else TEXT, 12, 64, 174, 21))
			bold(label(card, status(i), 12, if i==worn then GOOD else MUTED, 12, 85, 115, 18))
			if skin.effect then bold(label(card,"KILL FX",11,ACCENT,126,85,58,18,"right")) end
		end

		local hero = frame(host, 452, 86, 580, 500, Color3.fromRGB(57,55,59), .10)
		corner(hero, 15)
		bold(label(hero, string.upper(Arsenal.GUNS[gun].title), 16, MUTED, 24, 19, 380, 24))
		title(hero, string.upper(look.name), 36, 24, 44, 530, 46)
		if look.effect then bold(label(hero,"KILL FX",14,ACCENT,420,19,136,24,"right")) end
		picture(menu, hero, gun, picked, 32, 99, 516, 255, look.finish)
		if gun=="revolver" then
			menu:button(hero, 408, 48, 148, 32, if Config.values.volt then "VOLT   ON" else "VOLT   OFF", function()
				Config.values.volt = not Config.values.volt
				menu.ctx.weapon:set_mods(gun, profile.mods[gun] or {})
				dress_self(menu)
				menu:rebuild()
			end, 14, "center", Config.values.volt)
		end
		local owned = unlocked(picked)
		local locked = look.level or look.streak or look.rank
		local price = Skins.price("weapon", picked)
		local ready = profile.loaded and (owned or (not locked and profile.skulls >= price))
		local word = if worn==picked then "EQUIPPED" elseif owned then "EQUIP"
			elseif locked then "UNLOCK AT "..status(picked) elseif not profile.loaded then "LOADING"
			elseif not ready then "NEED "..(price-profile.skulls).." MORE SKULLS" else "BUY & EQUIP   /   "..status(picked)
		local hint = if look.rank then "Weapon mastery   /   Rank "..look.rank elseif not owned and not locked then "One purchase unlocks this finish for all weapons."
			elseif picked==1 then "Use the original finish for this weapon."
			else "Applies only to your "..Arsenal.GUNS[gun].title.."."
		label(hero, hint, 16, MUTED, 24, 375, 532, 35, "center")
		menu:button(hero, 24, 422, 532, 54, word, function()
			if worn==picked or not ready then return end
			if look.finish then
				menu:equip_mastery(gun, look.finish)
			elseif owned then
				menu:wear_skin("weapon", picked, gun)
				menu:rebuild()
			else
				menu.wanted_skin = {kind="weapon", index=picked, gun=gun}
				menu.ctx.online:buy_skin("weapon", picked)
			end
		end, 20, "center", ready and picked~=worn)
	end

	function Menu:build_shop(screen)
		local weapons = self.closet == "weapon"
		local width, height = if weapons then 1056 else 480, if weapons then 610 else self.h-34
		local k = if weapons then min(1,(self.w-30)/width,(self.h-48)/height) else 1
		local x = if weapons then floor((self.w-width*k)/2) else 34
		local y = if weapons then floor((self.h-height*k)/2) else 24
		frame(screen, 0, 0, self.w, self.h, PANEL, if weapons then .58 else .83)
		local shop = Theme.glass(frame(screen, x, y, width, height, PANEL, .09), 19)
		if k~=1 then make("UIScale",shop,{Scale=k}) end
		self:mountBack(shop)
		title(shop, "WARDROBE", 25, 22, 15, 166, 46)
		local profile = self.ctx.online.profile
		skull_icon(shop, width-260, 38, .85)
		bold(label(shop, if profile.loaded then tostring(profile.skulls) else "...", 18, TEXT, width-240, 18, 100, 40))
		for i, entry in TABS do
			self:button(shop, (if weapons then 206 else 22)+(i-1)*146, if weapons then 19 else 76, 142, 38,
				string.upper(entry[2]), function()
					self:set_closet(entry[1])
					self:rebuild()
				end, 16, "center", self.closet==entry[1], "soft")
		end
		if weapons then
			if self.wardrobeGun then finishes(self, shop, self.wardrobeGun) else catalog(self, shop) end
		elseif self.closet=="outfit" then
			build_outfit(self, screen)
		else
			build_sets(self, screen)
		end
	end

	-- Кейсы ----------------------------------------------------------------

	local function sound(menu, name: string)
		if not menu.sounds.tick then
			menu.sounds.tick = Audio.player(Sounds.clicks(0.04, { { 0.0, 0.5, 2300, 300 } }, 0.0), -12, "UI", 6)
			menu.sounds.jackpot = Audio.player(Sounds.perk_take(), -3, "UI", 2)
			menu.sounds.jackpot.pitch_scale = 0.72
		end
		menu.sounds[name]:play()
	end

	local function send_batch(menu, case)
		menu.caseRequest = (menu.caseRequest or 0) + 1
		case.request, case.wait = menu.caseRequest, 0
		case.batch = min(case.amount - #case.results, Cases.BATCH)
		menu.ctx.online:open_case(case.batch, case.request, case.collection)
	end

	function Menu:open_case()
		local profile, case = self.ctx.online.profile, self.case
		if not case or case.state == "waiting" or case.state == "spin" then return end
		local amount = case.amount or 1
		if not profile.loaded or amount < 1 or profile.skulls < amount * Cases.PRICE then
			self.sounds.deny:play()
			case.refused = true
			self:rebuild()
			return
		end
		local order = { state = "waiting", collection = case.collection, amount = amount, results = {}, refunds = 0,
			skulls = profile.skulls - Cases.PRICE * amount, before = table.clone(profile.skins), dry = profile.pity }
		self.case = order
		send_batch(self, order)
		self:preview_skin()
		self:face_closet()
		self:rebuild()
	end

	function Menu:case_result(ok, index, rarity, refund, effect, drops, request)
		local case = self.case
		if self.page ~= "cases" or not case or case.state ~= "waiting" or request ~= case.request or case.delay then return end
		if not ok or not drops or #drops ~= case.batch then
			case.state, case.error = "idle", "Opening stopped. Check your balance."
			if #case.results > 0 then case.state = "done" end
			self.sounds.deny:play()
			self:rebuild()
			return
		end
		for _, drop in drops do
			table.insert(case.results, drop)
			case.refunds += drop.refund
		end
		if #case.results < case.amount then
			case.delay = 1.1
			self:rebuild()
			return
		end
		case.page = 1
		local best = -1
		for i, d in case.results do
			local rank = if d.effect then 4 elseif d.rarity == "legendary" then 3 elseif d.rarity == "epic" then 2 elseif d.rarity == "rare" then 1 else 0
			if rank > best then
				best, case.chosen = rank, i
				index, rarity, effect, refund = d.index, d.rarity, d.effect, d.refund
			end
		end
		-- на ленте один и тот же набор не попадается ближе, чем через семь карточек:
		-- на каждый набор хватает одной картинки
		local rng = Random.new()
		local reel = {}
		for i = 1, REEL_COUNT do
			local taken = {}
			for n = max(i - 7, 1), i - 1 do
				taken[reel[n].index] = true
			end
			if i < REEL_WIN and REEL_WIN - i <= 7 then
				taken[index] = true
			end
			local a, kind
			for _ = 1, 40 do
				a, kind = Cases.pick(rng,case.collection)
				if not taken[a] then
					break
				end
			end
			reel[i] = if i == REEL_WIN then { index = index, rarity = rarity, effect = effect }
				else { index = a, rarity = kind }
		end
		-- останавливается не ровно по середине карточки
		local goal = (REEL_WIN - 1) * STEP + CARD_W / 2 - REEL_W / 2 + (rng:NextNumber() - 0.5) * (CARD_W - 20)
		case.state, case.reel, case.goal, case.t, case.at = "spin", reel, goal, 0, 0
		case.index, case.effect, case.rarity, case.refund, case.tick = index, effect, rarity, refund, 0
		case.peek = nil
		self:rebuild()
	end

	-- каждый кадр: крутим ленту, щёлкаем на каждой карточке и открываем ответ
	function Menu:case_step(delta: number)
		local case = self.case
		if self.page ~= "cases" or not case then
			return
		end
		if case.state == "waiting" then
			if case.delay then
				case.delay -= delta
				if case.delay <= 0 then
					case.delay = nil
					send_batch(self, case)
				end
				return
			end
			case.wait += delta
			if case.wait > 12 then
				case.state = if #case.results > 0 then "done" else "idle"
				case.error = "No response. Check your balance."
				self:rebuild()
			end
		elseif case.state == "spin" then
			case.t = min(case.t + delta / SPIN, 1)
			case.at = case.goal * (1 - (1 - case.t) ^ 3.2)
			if case.strip then
				case.strip.Position = UDim2.fromOffset(floor(-case.at), 0)
				self:reel_pictures()
			end
			local passed = floor((case.at + REEL_W / 2) / STEP)
			if passed ~= case.tick then
				case.tick = passed
				sound(self, "tick")
			end
			if case.t >= 1 then
 case.reveal=case.effect or case.rarity=="epic" or case.rarity=="legendary"
				case.state = "done"
				sound(self, "jackpot")
				if case.effect or case.rarity == "legendary" then
					self.sounds.bought:play()
				end
				self:preview_skin()
				self:face_closet()
				self:rebuild()
			end
		end
	end

	-- карточка ленты: набор целиком, редкость, а аньюжка светится фиолетовым.
	-- Возвращает окошко для картинки
	local function reel_card(strip, i: number, drop)
		local look = Skins.CHARACTERS[drop.index]
		local style = Cases.style(drop.rarity)
		local purple = Cases.style("unusual").color
		local card = frame(strip, (i - 1) * STEP, 7, CARD_W, CARD_H,
			PANEL:Lerp(if drop.effect then purple else style.color, if drop.effect then 0.42 else 0.14))
		corner(card, 12)
		local window = frame(card, 4, 4, CARD_W - 8, 104, backdrop(drop.rarity))
		corner(window, 10)
		if drop.effect then
			bold(label(window, "?", 64, Theme.Gold, 0, 0, CARD_W-8, 104, "center"))
			bold(label(card, "UNUSUAL", 14, Theme.Gold, 0, 111, CARD_W, 27, "center"))
			return window
		end
		local name = bold(label(card, look.name, 13, WHITE, 4, 110, CARD_W - 8, 17, "center"))
		name.TextTruncate = Enum.TextTruncate.AtEnd
		bold(label(card, style.title, 10, style.color, 4, 126, CARD_W - 8, 13, "center"))
		return window
	end

	-- картинки только тем карточкам, что сейчас видны
	function Menu:reel_pictures()
		local case = self.case
		if not case or not case.windows then
			return
		end
		local first = floor((case.at or 0) / STEP) + 1
		for i = first, min(first + 6, #case.windows) do
			local drop = case.drops[i]
			if drop.effect then continue end
			self.previews:reel(case.windows[i], drop.index, 0, 0, CARD_W - 8, 104, backdrop(drop.rarity))
		end
	end

	local function batch_results(menu, panel, case)
		local list = case.results
		local pages = ceil(#list / 10)
		local page = case.page or 1
		local total = #list
		title(panel, `{total} opened`, 26, 22, 86, 260, 34)
		label(panel, case.error or `+{case.refunds} skulls returned from duplicates`, 14, MUTED, 264, 88, 430, 28, "right")
		for n = 1, 10 do
			local i = (page - 1) * 10 + n
			local drop = list[i]
			if not drop then break end
			local x, y = 20 + (n - 1) % 2 * 344, 131 + floor((n - 1) / 2) * 61
			local node = menu:button(panel, x, y, 336, 55, "", function()
				case.index, case.effect, case.chosen = drop.index, drop.effect, i
				menu:preview_skin()
				menu:rebuild()
			end, 14, "left", case.chosen == i)
			local look = Skins.CHARACTERS[drop.index]
			menu.previews:set(node, drop.index, 6, 4, 48, 47, backdrop(drop.rarity))
			bold(label(node, look.name, 16, WHITE, 64, 5, 194, 22))
			local detail = if drop.effect then unusual_name(look.items.head, drop.effect) else Cases.style(drop.rarity).title
			label(node, detail, 12, MUTED, 64, 27, 204, 20).TextTruncate = Enum.TextTruncate.AtEnd
			label(node, if drop.refund > 0 then `+{drop.refund}` else "New", 13, ACCENT, 263, 8, 60, 35, "right")
		end
		if pages > 1 then
			for i, step in { -1, 1 } do
				menu:button(panel, if i == 1 then 20 else 160, 445, 44, 37, if i == 1 then "<" else ">", function()
					case.page = (page - 1 + step) % pages + 1
					menu:rebuild()
				end, 18)
			end
			label(panel, `{page}/{pages}`, 13, MUTED, 64, 445, 96, 37, "center")
		end
		if case.index then
			menu:button(panel, 322, 445, 378, 37, "Equip " .. Skins.CHARACTERS[case.index].name, function()
				menu:wear_skin("character", case.index)
				if case.effect then menu:wear_unusual(Skins.CHARACTERS[case.index].items.head, case.effect) end
				menu:rebuild()
			end, 16, "center", true)
		else
			label(panel, "Select a set to preview it", 14, MUTED, 286, 445, 410, 37, "right")
		end

	end

	function Menu:build_cases(screen)
		local profile = self.ctx.online.profile
		local case = self.case or { state = "idle" }
		self.case = case
		local busy = case.state == "waiting" or case.state == "spin"
 if case.reveal and case.state=="done" and case.index then
 local item=Skins.CHARACTERS[case.index]
 local style=Cases.style(if case.effect then "unusual" else case.rarity)
 local pane=frame(screen,40,floor(self.h/2)-174,578,348,PANEL,.07)
 Theme.glass(pane,10) self:mountBack(pane)
 title(pane,"CASE DROP",26,24,16,306,42)
 bold(label(pane,style.title,19,style.color,26,94,510,28))
 title(pane,if case.effect then unusual_name(item.items.head,case.effect) else item.name,32,24,131,522,62)
 label(pane,"Drag the character to rotate",16,MUTED,26,202,520,30)
 self:button(pane,24,267,530,56,"CONTINUE",function() case.reveal=nil self:rebuild() end,19)
 return
 end
		local inspecting = case.peek ~= nil or case.state == "done"
		local center = floor((self.w - 936) / 2)
		local x = if inspecting then 40 else center + 216
		local y0 = floor((self.h - 592) / 2)
		local panel = frame(screen, x, y0, 720, 592, PANEL, .04)
		if self.caseX and self.caseX ~= x then
			panel.Position = UDim2.fromOffset(self.caseX, y0)
			game:GetService("TweenService"):Create(panel, TweenInfo.new(.23, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
				{Position = UDim2.fromOffset(x, y0)}):Play()
		end
		self.caseX = x
		if not inspecting then
			local rail = frame(screen, center, y0, 208, 592, PANEL, .04)
			rail.Active = true
			Theme.glass(rail, 22)
			title(rail, "CASES", 28, 19, 16, 170, 44)
			for i,name in {Cases.NAME,"SWEAT CASE"} do
				local collection = if i==2 then "sweat" else nil
				self:button(rail,12,65+(i-1)*47,184,42,name,function()
					if busy then return end
					self.case = {state="idle",collection=collection,odds=case.odds,amount=1}
					self:preview_skin()
					self:rebuild()
				end,16,"center",case.collection==collection)
			end
			label(rail, "FILTER CONTENTS", 12, MUTED, 22, 166, 160, 24)
			local function filter(n, text, id)
				self:button(rail, 12, 200 + n*48, 184, 41, text, function()
					if not busy then case.filter = id self:rebuild() end
				end, 15, "left", case.filter == id)
			end
			filter(0, "All skins", nil)
			for n, tier in Cases.ODDS do filter(n, tier.title, tier.id) end
			filter(4, "Owned", "owned")
			filter(5, "Not owned", "missing")
			skull_icon(rail, 36, 540, 1.2)
			bold(label(rail, tostring(Cases.PRICE).." / case", 17, WHITE, 60, 522, 133, 36))
		end
		panel.Active = true
		Theme.glass(panel, 22)
		self:mountBack(panel)
		local unusual = Cases.style("unusual")
		local gap = if Input.touch then 24 else 0
		title(panel, if case.collection then "SWEAT CASE" else Cases.NAME, 25, 24 + gap, 15, 202, 46)
		
		-- банк
		local bank = frame(panel, 394, 10, 178, 56, Theme.Raised, 0.12)
		corner(bank, 14)
		skull_icon(bank, 34, 27, 1.5)
		local shown = if busy and case.amount == 1 then case.skulls else profile.skulls
		bold(label(bank, tostring(shown), 26, WHITE, 66, 12, 104, 32))
		

		if case.state == "done" and #case.results > 1 then
			batch_results(self, panel, case)
			return
		end
		self:button(panel, 252, 18, 126, 40, if case.odds then "Hide odds" else "View odds", function()
			case.odds = not case.odds
			self:rebuild()
		end, 15, "center", case.odds)
		-- лента
		local y = 80
		if busy or case.state == "done" then
			local reel = frame(panel, 20, 80, REEL_W, CARD_H + 14, Theme.Raised, 0.22)
			reel.ClipsDescendants = true
			corner(reel, 14)
			local strip = reel
			local drops = case.reel
			if drops then
				strip = frame(reel, floor(-case.at), 0, REEL_COUNT * STEP, CARD_H + 14)
				case.strip = strip
			else
				-- витрина: несколько наборов из кейса
				drops = {}
				local showcase = if case.collection then {"Hush","Breach","Lane Eight","Pacer","Zero Ping"} else SHOWCASE
				for _, wanted in showcase do
					for i, look in Skins.CHARACTERS do
						if look.name == wanted then
							table.insert(drops, { index = i, rarity = look.case })
						end
					end
				end
				case.strip = nil
			end
			case.drops, case.windows = drops, {}
			for i, drop in drops do
				case.windows[i] = reel_card(strip, i, drop)
			end
			if case.reel then
				self:reel_pictures()
				frame(reel, REEL_W/2-1, 0, 2, CARD_H+14, Theme.Gold).ZIndex = 4
				local marker = frame(reel, REEL_W / 2 - 6, -6, 12, 12, Theme.Gold)
				marker.Rotation = 45
				marker.ZIndex = 4
			else
				for i, drop in drops do
					self.previews:reel(case.windows[i], drop.index, 0, 0, CARD_W - 8, 104, backdrop(drop.rarity))
				end
			end

			-- что выпало
			y = 248
			local result = frame(panel, 20, y, REEL_W, 72, Theme.Raised, 0.12)
			corner(result, 14)
			if case.state == "done" then
				local index = case.index
				local look = Skins.CHARACTERS[index]
				local style = Cases.style(case.rarity)
				local duplicate = case.before[Skins.key("character", index)] == true
				self.previews:set(result, index, 6, 4, 56, 64, backdrop(case.rarity))
				local left = 72
				local hat = look.items.head
				if case.effect then
					self.previews:unusual(result, hat, case.effect, 66, 4, 64, 64, backdrop("unusual"))
					left = 140
				end
				bold(label(result, `{style.title}: {look.name} set`, 19, style.color, left, 6, 360, 24))
				local note
				if case.effect then
					bold(label(result, `UNUSUAL {unusual_name(hat, case.effect)}`, 13, unusual.color, left, 30, 372, 18))
					note = if duplicate then `You had the set: +{case.refund} skulls back` else "Set and unusual hat are yours"
				else
					note = if duplicate then `You already had it: +{case.refund} skulls back`
						else "All 7 parts are yours: wear the set or mix them"
				end
				label(result, note, 13, if duplicate then MUTED else GOOD, left, 49, 380, 18)
				local worn = Skins.outfit(Config.values.skin, Skins.wear())
				local on = Config.values.skin == index and worn.head == hat and worn.top == look.items.top
					and (case.effect == nil or worn.effect == case.effect)
				self:button(result, REEL_W - 148, 14, 134, 44, if on then "EQUIPPED" else "EQUIP", function()
					if not on then
						self:wear_skin("character", index)
						if case.effect then
							self:wear_unusual(hat, case.effect)
						end
						self:preview_skin()
						self:rebuild()
					end
				end, 20, "center", not on)
			else
				local text = if case.amount > 1 then "Opening   "..#case.results.." / "..case.amount else "Opening..."
				bold(label(result, text, 18, ACCENT, 16, 0, REEL_W - 32, 72, "center")).TextWrapped = true
			end

			y = 328
		elseif case.error or case.refused or case.peek then
			local message = case.error or (if case.refused then "Not enough skulls" else Skins.CHARACTERS[case.peek].name .. "   /   Drag to rotate")
			label(panel, message, 16, if case.refused or case.error then BAD else TEXT, 24, y, 664, 28)
			y += 34
		end

		local owned = if busy then case.before else profile.skins
		local inside, have, total = {}, 0, 0
		for _, tier in Cases.ODDS do
			local pool = Cases.pool(tier.id,case.collection)
			for _, i in pool do
				local mine = Skins.owns_set(owned, i)
				total += 1
				if mine then have += 1 end
				if not case.filter or case.filter == tier.id or (case.filter == "owned" and mine)
					or (case.filter == "missing" and not mine) then
					table.insert(inside, {index=i, tier=tier, mine=mine, chance=tier.chance/#pool})
				end
			end
		end
		bold(label(panel, "Collection    "..have.." / "..total, 14, ACCENT, 24, y, 238, 20))
		local compact = y > 200
		local step = if compact then 100 else 162
		local grid = self:card_list(panel, "case/"..(case.collection or "classic")..(case.filter or "all")..tostring(compact), 20, y+26, 675, 430-y, ceil(#inside/5)*step)
		if #inside == 0 then label(grid,"No matching sets",16,MUTED,0,20,670,30,"center") end
		for n, entry in inside do
			local i = entry.index
			local chosen = case.peek == i
			local tile = self:button(grid, (n-1)%5*135, (n-1)//5*step, 128, step-6, "", function()
				if busy then return end
				self.case = {state="idle", collection=case.collection, peek=if chosen then nil else i, amount=case.amount, odds=case.odds, filter=case.filter}
				self:preview_skin()
				self:rebuild()
			end, 14, "left", chosen)
			self.previews:set(tile, i, 4, 4, 120, step-51, backdrop(entry.tier.id))
			local name = bold(label(tile, Skins.CHARACTERS[i].name, 14, WHITE, 4, step-46, 120, 20, "center"))
			name.TextTruncate = Enum.TextTruncate.AtEnd
			bold(label(tile, if case.odds then string.format("%.2f%%",entry.chance) elseif entry.mine then "Owned" else entry.tier.title,
				11, if entry.mine then GOOD else entry.tier.color, 4, step-25, 120, 14, "center"))
		end
		if case.odds then
			for i, entry in Cases.ODDS do
				label(panel, `{entry.title} {entry.chance}%`, 13, TEXT, 278 + (i - 1) * 140, y, 140, 20)
			end
			local left = max(Cases.PITY - (if busy then case.dry else profile.pity), 1)
			label(panel, `Unusual hat  {Cases.UNUSUAL}%    ·    Guaranteed within {left}    ·    Duplicate refunds  {Cases.REFUND.set} set / {Cases.REFUND.unusual} hat`,
				13, MUTED, 24, 460, 668, 36)
		else
			local available = max(0, floor(profile.skulls / Cases.PRICE))
			local amount = case.amount or 1
			label(panel, "Quantity", 15, TEXT, 26, 461, 104, 36)
			for i, n in { 1, 2, 5, 10, available } do
				local enabled = not busy and n > 0 and n <= available
				local _, words = self:button(panel, 128 + (i - 1) * 96, 461, if i == 5 then 188 else 88, 36,
					if i == 5 then `Max  ({available})` else tostring(n), function()
						if not enabled then return end
						case.amount, case.refused, case.error = n, false, nil
						self:rebuild()
					end, 15, "center", amount == n and (if i == 5 then n > 10 or not table.find({1, 2, 5, 10}, n) else true))
				if not enabled then words.TextTransparency = 0.58 end
			end
		end
		local amount = case.amount or 1
		local price = Cases.PRICE * amount
		self:button(panel, 20, 512, if busy and amount > 1 then 470 else 680, 58, if busy then "Opening…" else `Open {amount}   ·   {price} skulls`, function()
			self:open_case()
		end, 21, "center", not busy and price <= profile.skulls)
		if busy and amount > 1 then
			self:button(panel,500,512,200,58,"Stop after batch",function() self:close_page() end,16)
		end
	end
end
