-- Хаб и всё, ради чего возвращаются: профиль с уровнем, панель «сегодня»,
-- ежедневная награда, задания, подарки за время, коды и топ игроков
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")

local Input = require(script.Parent.Input)
local Rules = require(script.Parent.Rules)
local Theme = require(script.Parent.Theme)
local Meta = require(script.Parent.Meta)
local Skins = require(script.Parent.Skins)
local Gadgets = require(script.Parent.GadgetRules)
local Arsenal = require(script.Parent.Arsenal)

local C = Color3.new
local floor, ceil, max = math.floor, math.ceil, math.max

local ACCENT = Theme.Highlight
local TEXT = Theme.Text
local MUTED = Theme.Muted
local PANEL = Theme.Panel
local WHITE = C(1, 1, 1)
local BLACK = C(0, 0, 0)
local GOOD = Theme.Health
local RED = C(1.0, 0.2, 0.16)
local BLUE = Theme.Shield

local function clock(seconds: number): string
	seconds = max(ceil(seconds), 0)
	if seconds >= 3600 then
		return ("%dh %02dm"):format(seconds // 3600, seconds % 3600 // 60)
	end
	return ("%d:%02d"):format(seconds // 60, seconds % 60)
end

return function(Menu, kit)
	local frame, corner, label, title, skull_icon, make = kit.frame, kit.corner, kit.label, kit.title, kit.skull_icon, kit.make

	local function bold(node)
		node.FontFace = Theme.Bold
		return node
	end

	local function bar(parent, x, y, w, h, value: number, color: Color3)
		local back = frame(parent, x, y, w, h, BLACK, 0.45)
		corner(back, h // 2)
		local fill = frame(back, 0, 0, floor(w * math.clamp(value, 0, 1) + 0.5), h, color)
		fill.Visible = value > 0.005
		corner(fill, h // 2)
		return back, fill
	end

	local function card(parent, x, y, w, h, edge: Color3?, transparency: number?)
		local node = frame(parent, x, y, w, h, if edge then Theme.Raised:Lerp(edge, 0.16) else Theme.Raised, transparency or 0.22)
		corner(node, 14)
		return node
	end

	local function level_badge(parent, x, y, size: number, level: number)
		local _, color = Meta.rank(level)
		local node = frame(parent, x, y, size, size, color:Lerp(BLACK, 0.72))
		corner(node, 10)
		label(node, "LVL", 10, color, 0, 4, size, 14, "center")
		bold(label(node, tostring(level), size * 0.42, WHITE, 0, 14, size, size - 16, "center"))
		return node
	end

	-- что в этой надписи меняется само по себе (таймеры)
	function Menu:ticking(node, text: () -> string)
		node.Text = text()
		table.insert(self.live, { node = node, text = text })
	end

	function Menu:tick_live(delta: number)
		self.live_left = (self.live_left or 0) - delta
		if self.live_left <= 0 then
			self.live_left = 0.25
			for _, item in self.live do
				item.node.Text = item.text()
			end
		end
		if self.toast_left and self.toast_left > 0 then
			self.toast_left -= delta
			if self.toast_left <= 0 and self.toast_node then
				self.toast_node.Visible = false
			end
		end
	end

	-- всплывающая плашка поверх хаба
	function Menu:toast(text: string)
		if self.state ~= "main" then
			return
		end
		if not self.toast_node then
			local node = frame(self.root, 0, 0, 520, 40, PANEL, 0.04)
			node.ZIndex = 60
			corner(node, 12)
			self.toast_node = node
			self.toast_label = bold(label(node, "", 17, WHITE, 0, 0, 520, 40, "center"))
		end
		self.toast_node.Position = UDim2.fromOffset(floor(self.w / 2 - 260), 14)
		self.toast_node.Visible = true
		self.toast_label.Text = text
		self.toast_left = 3.2
	end

	function Menu:levelup(level: number, skulls: number, given)
		local names={}
		for _,key in given or {} do
			local gun=Arsenal.GUNS[string.match(key,"^gun:(%w+)$")]
			local perk=Gadgets.perks[string.match(key,"^perk:(%w+)$")]
			if gun or perk then table.insert(names,(gun or perk).title) end
		end
		local reward=if #names>0 then "   /   "..table.concat(names,", ") else ""
		self:toast(`LEVEL {level}!  +{skulls} skulls{reward}`)
		if self.state == "main" then
			self.sounds.bought:play()
		end
	end

	function Menu:meta_changed()
		local meta = self.ctx.online.meta
		if not meta or self.state ~= "main" then
			return
		end
		-- Забрать награду можно по кнопке, персонаж остаётся виден при входе.
		if not meta.daily.ready and self.popup == "daily" then
			self.popup = nil
		end
		local name = self.visible_screen
		-- пока набирают код, страницу не перестраиваем: набранное бы пропало
		if name == "main" or name == "quests" or name == "top" or (name == "rewards" and self.rtab ~= "codes") then
			self:rebuild()
		end
	end

	function Menu:top_changed()
		if self.state == "main" and self.visible_screen == "top" then
			self:rebuild()
		end
	end

	function Menu:code_result(ok: boolean, message: string)
		self.code_ok, self.code_message = ok, message
		if ok then
			self.sounds.bought:play()
		else
			self.sounds.deny:play()
		end
		if self.visible_screen == "rewards" and self.rtab == "codes" then
			self:rebuild()
		end
	end

	function Menu:invite()
		local ok = pcall(function()
			game:GetService("SocialService"):PromptGameInvite(Players.LocalPlayer)
		end)
		if not ok then
			self:toast("Invites work in the published game")
		end
	end

	local function quests_done(meta): (number, number)
		local done = 0
		for _, quest in meta.quests do
			if quest.claimed then
				done += 1
			end
		end
		return done, #meta.quests
	end

	-- следующий подарок за время и сколько до него осталось
	local function next_gift(meta)
		for i, gift in Meta.GIFTS do
			if not meta.gifts[i] then
				return i, gift, max(gift.minutes * 60 - meta.seconds, 0)
			end
		end
		return nil
	end

	local function progress(menu, screen, x, y)
		local meta, profile = menu.ctx.online.meta, menu.ctx.online.profile
		local pane = Theme.glass(frame(screen, x, y, 294, 190, PANEL, 0.1), 24)
		local level, into, need = Meta.level(meta and meta.xp or 0)
		local rank = Meta.rank(level)
		bold(label(pane, `Lv. {level}   {rank}`, 15, WHITE, 18, 12, 164, 24))
		bold(label(pane, if profile.loaded then tostring(profile.skulls) else "...", 15, WHITE, 184, 12, 66, 24, "right"))
		skull_icon(pane, 267, 24, 0.78)
		bar(pane, 18, 43, 258, 5, into / need, Theme.Gold)
		label(pane, `{into} / {need} XP`, 12, MUTED, 18, 52, 112, 18)
		local done, total = 0, 3
		if meta then
			done, total = quests_done(meta)
			local _, gift, left = next_gift(meta)
			if gift then
				label(pane, `+{gift.xp} XP in {clock(left)}`, 12, MUTED, 132, 52, 144, 18, "right")
			end
		end
		menu:button(pane, 14, 81, 130, 42, `Quests  {done}/{total}`, function()
			menu:open_page("quests")
		end, 15, "center", false, "soft")
		menu:button(pane, 150, 81, 130, 42, "Rewards", function()
			menu:open_page("rewards")
		end, 15, "center", false, "soft")
		local ready = meta and meta.daily.ready
		if ready then
			menu:button(pane, 14, 131, 266, 44, `Day {meta.daily.day}   ·   Claim daily reward`, function()
				menu.popup = "daily"
				menu:rebuild()
			end, 15, "center", true)
		else
			menu:ticking(label(pane, "", 13, MUTED, 14, 131, 266, 44, "center"), function()
				return if meta then "Daily reward in " .. clock(86400 - os.time() % 86400) else "Loading rewards…"
			end)
		end
	end

	function Menu:daily_popup(screen)
		local meta = self.ctx.online.meta
		if not meta or not meta.daily.ready then
			return
		end
		local back = frame(screen, 0, 0, self.w, self.h, C(0.01, 0.012, 0.025), 0.3)
		back.Active = true
		back.ZIndex = 5
		local w, h = 820, 330
		local node = card(back, floor((self.w - w) / 2), floor((self.h - h) / 2), w, h, ACCENT, 0.02)
		node.Active = true
		title(node, "DAILY REWARD", 36, 30, 18, 400, 46)
		label(node, "Come back every day: day 7 gives an exclusive skin. A missed day starts over", 14, MUTED, 30, 64, 700, 20)
		self:days(node, 30, 96, w - 60, meta)
		self:button(node, 30, 252, 560, 52, "CLAIM", function()
			self.popup = nil
			self.ctx.online:claim_daily()
			self.sounds.bought:play()
			self:rebuild()
		end, 26, "center", true)
		self:button(node, 602, 252, 188, 52, "LATER", function()
			self.popup = nil
			self:rebuild()
		end, 20)
	end

	-- семь дней карточками
	function Menu:days(parent, x, y, w, meta)
		local daily = meta.daily
		local each = floor((w - 6 * 8) / 7)
		for i, reward in Meta.DAILY do
			local taken = i < daily.day or (i == daily.day and not daily.ready)
			local now = i == daily.day and daily.ready
			local node = card(parent, x + (i - 1) * (each + 8), y, each, 138, if now then ACCENT else nil,
				if now then 0.02 else 0.3)
			if now then
				node.BackgroundColor3 = PANEL:Lerp(Theme.Accent, 0.34)
			end
			bold(label(node, `Day {i}`, 14, if now then Theme.Gold else MUTED, 0, 8, each, 20, "center"))
			if taken then
				bold(label(node, "✓", 23, GOOD, 0, 32, each, 28, "center"))
			else
				skull_icon(node, each / 2, 46, 1.15)
			end
			bold(label(node, `+{reward.skulls}`, 18, WHITE, 0, 64, each, 22, "center"))
			label(node, `+{reward.xp} XP`, 12, BLUE, 0, 87, each, 17, "center")
			label(node, if reward.skin then "+ Outfit" elseif taken then "Claimed" elseif now then "Today" else "",
				12, if reward.skin then Theme.Gold else ACCENT, 0, 109, each, 19, "center")
		end
	end

	-- Хаб -------------------------------------------------------------------

	-- Центр всей строки остаётся на оси персонажа и кнопки Play.
	local function navigation(menu, screen, y)
		local width = 742
		local scale = if Input.touch then math.min(1.45, (menu.w - 48) / width) else 1
		local bar = Theme.glass(frame(screen, (menu.w - width * scale) / 2, y, width, 54, PANEL, 0.08), 20)
		make("UIScale", bar, { Scale = scale })
		label(bar, Theme.GameTitle, 21, Theme.Highlight, 22, 0, 140, 54).FontFace = Theme.Display
		local function tab(at, w, name, page)
			menu:button(bar, at, 5, w, 44, name, function()
				menu:open_page(page)
			end, 16, "center", false, "tab")
		end
		tab(162, 102, "Armory", "gunsmith")
		tab(264, 106, "Wardrobe", "shop")
		tab(370, 124, "Skin Cases", "cases")
		tab(494, 139, "Leaderboard", "top")
		tab(633, 103, "Settings", "settings")
	end

	local function loadout(menu, screen, x, y)
		local profile = menu.ctx.online.profile
		local pane = Theme.glass(frame(screen, x, y, 374, 190, PANEL, 0.1), 24)
		local count = menu.ctx.online:count()
		menu.shown_count = count
		label(pane, "Deathmatch", 27, WHITE, 18, 11, 225, 34).FontFace = Theme.Display
		label(pane, `City, Bank, Club   ·   {count} online`, 14, MUTED, 19, 44, 226, 18)
		menu:button(pane, 228, 14, 132, 44, `Invite +{floor(Meta.FRIEND_BONUS * 100)}% XP`, function()
			menu:invite()
		end, 14, "center", false, "soft")
		bold(label(pane, "Your loadout", 15, TEXT, 19, 69, 200, 21))
		for i,id in profile.loadout do
			local name = Arsenal.GUNS[id].title
			local cell = frame(pane, 14 + (i - 1) * 117, 98, 111, 78, BLACK, 0.69)
			corner(cell, 13)
			menu:gear_icon(cell, id, profile.mods[id], 3, 5, 105, 43)
			local caption = label(cell, name, 12, TEXT, 4, 48, 103, 26, "center")
			caption.TextWrapped, caption.TextScaled = true, true
			make("UITextSizeConstraint", caption, { MinTextSize = 9, MaxTextSize = 12 })
		end
	end

	function Menu:build_main(screen)
		local inset = GuiService:GetGuiInset()
		navigation(self, screen, max(16, ceil(inset.Y / self.k) + 6))
		local bottom = self.h - 22
		-- Общий масштаб нижних панелей, чтобы кнопка игры оставалась по центру.
		local scale = if Input.touch then math.min(1.28, self.w / 1096) else 1
		local width = self.w / scale
		local dock = frame(screen, 0, bottom - 190 * scale, width, 190)
		make("UIScale", dock, { Scale = scale })
		loadout(self, dock, 20, 0)
		progress(self, dock, width - 314, 0)
		local x = (width - 268) / 2
		local hint = frame(dock, x, 48, 268, 60, Theme.Navy, 0.12)
		corner(hint, 12)
		bold(label(hint, `First to {Rules.FINALE_KILLS} kills wins`, 18, Theme.Highlight, 0, 5, 268, 26, "center"))
		label(hint, "Collect skulls to unlock perks", 16, TEXT, 0, 30, 268, 24, "center")
		self:button(dock, x, 118, 268, 72,
			if self.deploying then "Joining…" else "Play", function() self:deploy() end, 30, "center", true, "deploy")
		if self.popup == "daily" then
			self:daily_popup(screen)
		end
	end

	-- Окно страницы с заголовком и крестиком
	function Menu:page_window(screen, name: string, w: number, h: number)
		local panel = self:window(screen, w, h, 0.45)
		self:mountBack(panel)
		title(panel, name, 34, 30, 16, 420, 46)
		return panel
	end

	function Menu:build_rewards(screen)
		local panel = self:window(screen, 896, 504, 0.45)
		corner(frame(panel,204,12,680,480,Theme.Raised,0.48),7)
		self:mountBack(panel)
		title(panel, "Rewards", 32, 24, 17, 179, 42)
		for i, tab in { { "daily", "Daily" }, { "playtime", "Playtime" }, { "levels", "Unlocks" }, { "codes", "Codes" } } do
			local active = self.rtab == tab[1]
			self:button(panel, 20, 91 + (i - 1) * 55, 166, 48, string.upper(tab[2]), function()
				self.rtab, self.code_message = tab[1], nil
				self:rebuild()
			end, 17, "left", active, if not active then "soft" else nil)
		end
		local meta = self.ctx.online.meta
		local body = frame(panel, 218, 26, 650, 452)
		if not meta then
			label(body, "Loading progress…", 16, MUTED, 0, 0, 500, 50)
			return
		end
		local function head(name, note)
			title(body, name, 25, 0, -6, 510, 38)
			label(body, note, 14, MUTED, 0, 40, 650, 26)
		end
		if self.rtab == "daily" then
			head(`Day {meta.daily.day} of 7`, "Collect seven days in a row to unlock the Nightshift outfit.")
			self:days(body, 0, 96, 650, meta)
			local gift = Meta.DAILY[meta.daily.day]
			local summary = card(body, 0, 260, 650, 104)
			bold(label(summary, "Today's reward", 17, WHITE, 20, 17, 290, 28))
			label(summary, `+{gift.xp} XP    +{gift.skulls} skulls`, 16, Theme.Gold, 20, 50, 290, 26)
			if meta.daily.ready then
				self:button(summary, 373, 26, 255, 52, "Claim reward", function()
					self.ctx.online:claim_daily()
					self.sounds.bought:play()
				end, 18, "center", true)
			else
				self:ticking(label(summary, "", 16, ACCENT, 312, 22, 312, 60, "right"), function()
					return "Next reward in " .. clock(86400 - os.time() % 86400)
				end)
			end
			label(body, "Miss a day and your streak starts over.", 14, MUTED, 0, 390, 650, 27)
		elseif self.rtab == "playtime" then
			head("Playtime gifts", "Earned automatically during matches. Progress resets daily.")
			for i, gift in Meta.GIFTS do
				local claimed = meta.gifts[i]
				local node = card(body, 0, 78 + (i - 1) * 62, 650, 54, if claimed then ACCENT else nil)
				local left = max(gift.minutes * 60 - meta.seconds, 0)
				bold(label(node, `{gift.minutes} min`, 17, TEXT, 18, 0, 95, 54))
				label(node, `+{gift.xp} XP    +{gift.skulls} skulls`, 15, Theme.Gold, 130, 0, 270, 54)
				label(node, if claimed then "Received" else clock(left) .. " left", 15,
					if claimed then ACCENT else MUTED, 416, 0, 212, 54, "right")
			end
		elseif self.rtab == "codes" then
			head("Redeem a code", "Enter a code to add its rewards to your account.")
			local box = make("TextBox", body, {
				Position = UDim2.fromOffset(0, 100), Size = UDim2.fromOffset(418, 58), BorderSizePixel = 0,
				BackgroundColor3 = BLACK, BackgroundTransparency = 0.6, FontFace = Theme.Bold,
				Text = "", PlaceholderText = "Enter code", PlaceholderColor3 = MUTED, TextColor3 = WHITE,
				TextSize = 21, ClearTextOnFocus = false,
			})
			corner(box, 14)
			self.code_box = box
			self:button(body, 432, 100, 218, 58, "Redeem", function()
				if box.Text ~= "" then self.ctx.online:code(box.Text) end
			end, 18, "center", true)
			label(body, self.code_message or "", 16, if self.code_ok then GOOD else RED, 0, 170, 650, 40).TextWrapped = true
			local tip = card(body, 0, 252, 650, 128)
			label(tip, "Welcome code", 14, MUTED, 21, 14, 220, 20)
			title(tip, "SKULLDM", 25, 20, 39, 274, 34)
			label(tip, "300 XP and 25 skulls, once per player", 14, Theme.Gold, 21, 82, 360, 22)
			self:button(tip, 427, 40, 202, 48, "Use code", function() box.Text = "SKULLDM" end, 16, "center", false, "soft")
		else
			local level = Meta.level(meta.xp)
			head(`Level {level}`, `Each level grants {Meta.LEVEL_SKULLS} skulls. These skins unlock by playing.`)
			local rows = {}
			for _, kind in { "character", "weapon" } do
				for i, look in (if kind == "character" then Skins.CHARACTERS else Skins.GUNS) do
					if look.level or look.streak then
						table.insert(rows, { kind = kind, index = i, look = look, at = look.level or 0 })
					end
				end
			end
			table.sort(rows, function(a, b)
				return a.at < b.at
			end)
			for i, row in rows do
				local item = card(body, 0, 76 + (i - 1) * 62, 650, 56)
				local look = row.look
				if row.kind == "character" then
					self.previews:set(item, row.index, 6, 4, 76, 48, Theme.Raised)
				else
					self.previews:gun(item, "rifle", row.index, 6, 4, 76, 48, Theme.Raised)
				end
				bold(label(item, look.name, 16, TEXT, 96, 5, 245, 25))
				label(item, if row.kind == "character" then "Outfit" else "Weapon skin", 13, MUTED, 96, 29, 232, 18)
				local owned = self:skin_owned(row.kind, row.index)
				label(item, if owned then "Unlocked" elseif look.streak then "7 daily rewards" else `Level {look.level}`,
					15, if owned then GOOD else Theme.Gold, 385, 0, 239, 56, "right")
			end
		end
	end

	function Menu:build_quests(screen)
		local w, h = 760, 450
		local panel = self:page_window(screen, "QUESTS", w, h)
		self:ticking(label(panel, "", 14, MUTED, 30, 66, 600, 20), function()
			return "Three new quests every day. Next set in " .. clock(86400 - os.time() % 86400)
		end)
		local meta = self.ctx.online.meta
		if not meta then
			label(panel, "Loading your progress...", 16, MUTED, 30, 120, 400, 24)
			return
		end
		for i, entry in meta.quests do
			local quest = Meta.quest(entry.id)
			local node = card(panel, 30, 100 + (i - 1) * 112, w - 60, 102, if entry.claimed then GOOD else nil, 0.25)
			bold(label(node, quest.text, 22, WHITE, 20, 12, 460, 30))
			bold(label(node, `+{quest.xp} XP   +{quest.skulls} skulls`, 15, ACCENT, w - 320, 14, 240, 24, "right"))
			bar(node, 20, 56, w - 100, 14, if entry.claimed then 1 else entry.progress / quest.goal, if entry.claimed then GOOD else Theme.Accent)
			label(node, if entry.claimed then "✓ Done, reward received" else `{entry.progress} / {quest.goal}`, 14,
				if entry.claimed then GOOD else MUTED, 20, 74, 320, 20)
		end
	end

	function Menu:build_top(screen)
		local panel=self:page_window(screen,"RANKING",960,564)
 local online=self.ctx.online
 local meta=online.meta
 local all=self.rankAll==true
 for i,name in {"LIVE MATCH","ALL TIME"} do
 self:button(panel,24+(i-1)*164,78,156,40,name,function()self.rankAll=i==2 self:rebuild()end,16,"center",all==(i==2))
 end
 local rows=if all then online.top else online.scores
 local left=card(panel,24,132,588,409,Theme.Navy,.05)
 for i,col in {"#","PLAYER","KILLS",if all then "" else "DEATHS"} do
 bold(label(left,col,13,MUTED,({18,76,408,494})[i],10,80,22))
 end
 if #rows==0 then label(left,if all then "No rankings yet" else "Deploy to join the match",17,MUTED,22,60,512,32) end
 for i,row in rows do
 if i>10 then break end
 local y=38+(i-1)*36
 local mine=not all and row[1]==online.me
 if mine then local highlight=frame(left,8,y,572,34,Theme.Accent,.86) corner(highlight,6) end
 local name=if all then row.name elseif mine then "YOU" else online.names[row[1]] or "?"
 bold(label(left,string.format("%02d",i),16,if i==1 then ACCENT else MUTED,18,y,44,34))
 bold(label(left,name,17,if mine then ACCENT else WHITE,76,y,314,34))
 bold(label(left,tostring(if all then row.kills else row[2]),17,WHITE,408,y,80,34))
 if not all then label(left,tostring(row[3] or 0),16,MUTED,494,y,80,34) end
 end
 local own=card(panel,628,132,308,409,Theme.Navy,.04)
 bold(label(own,"YOUR CAREER",16,ACCENT,20,14,250,25))
 require(script.Parent.Previews).logo(own,110,46,88)
 
local stats = meta and meta.stats or { kills = 0, deaths = 0, heads = 0, streak = 0, skulls = 0 }
		local cells = {
			{ "Kills", tostring(stats.kills) }, { "Deaths", tostring(stats.deaths) },
			{ "K / D", ("%.2f"):format(stats.kills / max(stats.deaths, 1)) },
			{ "Headshots", `{floor(100 * stats.heads / max(stats.kills, 1) + 0.5)}%` },
			{ "Best streak", tostring(stats.streak) }, { "Skulls picked", tostring(stats.skulls) },
		}
		for i, cell in cells do
			local x, y = 20+((i-1)%2)*142, 150+((i-1)//2)*80
			bold(label(own, cell[2], 24, WHITE, x, y, 130, 28))
			label(own, cell[1], 12, MUTED, x, y + 30, 130, 18)
		end
	end
end
