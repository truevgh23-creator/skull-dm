-- Прогрессия на сервере: опыт за дела в матче, задания, ежедневная награда,
-- подарки за время, коды и топ игроков. Всё выдаёт только сервер
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local client = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("SkullDM")
local Gadgets = require(client:WaitForChild("GadgetRules"))
local Profiles = require(script.Parent.Profiles)
local Arsenal = require(client:WaitForChild("Arsenal"))
local Meta = require(client:WaitForChild("Meta"))
local Skins = require(client:WaitForChild("Skins"))
local Net = require(ReplicatedStorage:WaitForChild("SkullDM"):WaitForChild("Net"))

local min, max, floor = math.min, math.max, math.floor

-- Коды лежат только на сервере: из клиента их не вытащить. Чтобы добавить новый, допиши строчку
local CODES = {
	SKULLDM = { xp = 300, skulls = 25 },
	RELEASE = { xp = 150, skulls = 15 },
}

local TOP_STORE = "SkullDM_TopKills_v1"
local TOP_EVERY = 90.0 -- как часто перечитывается общий топ
local META_EVERY = 3.0 -- не чаще шлём игроку изменения прогресса
local WRITE_EVERY = 60.0 -- не чаще пишем его киллы в общий топ

local Progress = {}
Progress.__index = Progress

function Progress.new(match)
	local ordered = nil

	return setmetatable({
		match = match, ordered = ordered, top = {}, top_left = 2.0, second = 0, names = {},
	}, Progress)
end

local function players_of(match)
	local out = {}
	for _, actor in match.actors do
		if actor.kind == "player" then
			table.insert(out, actor)
		end
	end
	return out
end

function Progress:send(actor, ...)
	self.match.send.to(actor.player, ...)
end

function Progress:toast(actor, text: string, kind: string?)
	self:send(actor, "toast", text, kind or "good")
end

-- новые сутки: задания и подарки заново
function Progress:roll(actor)
	local profile, day = actor.profile, Meta.day(os.time())
	if profile.quests.day ~= day then
		profile.quests = { day = day, progress = {}, claimed = {} }
		actor.meta_dirty = true
	end
	if profile.play.day ~= day then
		profile.play = { day = day, seconds = 0, claimed = {} }
		actor.meta_dirty = true
	end
end

-- Automatic weapon and skin rewards, including skipped levels.
function Progress:grant(actor): { string }
	local profile = actor.profile
	local given = {}
	local level = Meta.level(profile.xp)
	for _, id in Profiles.unlock_weapons(profile,level) do
		table.insert(given,"gun:"..id)
	end
	for _, key in Skins.earned(level) do
		if not profile.skins[key] then
			profile.skins[key] = true
			profile.dirty = true
			table.insert(given, key)
		end
	end
	return given
end

function Progress:meta(actor)
	local profile = actor.profile
	local day = Meta.day(os.time())
	local daily = profile.daily
	local ready = daily.last < day
	local following = if daily.last == day - 1 then daily.streak % #Meta.DAILY + 1 else 1
	local quests = {}
	for _, id in Meta.quests_for(day, actor.id) do
		table.insert(quests, { id = id, progress = profile.quests.progress[id] or 0, claimed = profile.quests.claimed[id] == true })
	end
	local gifts = {}
	for i = 1, #Meta.GIFTS do
		gifts[i] = profile.play.claimed[tostring(i)] == true
	end
	actor.meta_dirty = false
	self:send(actor, "meta", {
		xp = profile.xp,
		daily = { ready = ready, day = if ready then following else max(daily.streak, 1) },
		quests = quests,
		seconds = floor(profile.play.seconds),
		gifts = gifts,
		stats = table.clone(profile.stats),
		friends = actor.friends or 0,
		loaded = profile.loaded,
	})
end

function Progress:ready(actor)
	if not actor.profile.loaded then
		return
	end
	actor.ready = true
	self:roll(actor)
	self:grant(actor)
	actor.level = (Meta.level(actor.profile.xp))
	self.match.send.all("level", actor.id, actor.level)
	self.match:send_profile(actor)
	self:meta(actor)
	self:send(actor, "top", self.top)
	self:friends()
end

-- кто из друзей на сервере: им вместе опыта больше
function Progress:friends()
	local list = players_of(self.match)
	for _, actor in list do
		task.spawn(function()
			local count = 0
			for _, other in list do
				if other ~= actor then
					local ok, yes = pcall(function()
						return actor.player:IsFriendsWith(other.id)
					end)
					if ok and yes then
						count += 1
					end
				end
			end
			if self.match.actors[actor.id] == actor and count ~= (actor.friends or 0) then
				actor.friends = count
				actor.meta_dirty = true
				if count > 0 then
					self:toast(actor, `FRIEND BOOST: +{floor(Meta.FRIEND_BONUS * 100 * min(count, Meta.FRIEND_MAX))}% XP`)
				end
			end
		end)
	end
end

-- label пишется на экране рядом с цифрой
function Progress:xp(actor, amount: number, label: string)
	local profile = actor.profile
	if not profile.loaded then
		return
	end
	local bonus = 1 + Meta.FRIEND_BONUS * min(actor.friends or 0, Meta.FRIEND_MAX)
	amount = floor(amount * bonus + 0.5)
	local before = Meta.level(profile.xp)
	profile.xp += amount
	profile.dirty = true
	actor.meta_dirty = true
	self:send(actor, "gain", amount, label)
	local after = Meta.level(profile.xp)
	if after > before then
		local skulls = (after - before) * Meta.LEVEL_SKULLS
		profile.skulls += skulls
		local given = self:grant(actor)
		for _,id in Gadgets.perkOrder do
			local required=Gadgets.required(id)
			if before<required and after>=required then table.insert(given,"perk:"..id) end
		end
		actor.level = after
		self:send(actor, "levelup", after, skulls, given)
		self.match.send.all("level", actor.id, after)
		self.match:send_profile(actor)
	end
end

-- продвинуть задания дня, которым нужно это действие
function Progress:count(actor, stat: string, amount: number)
	local profile = actor.profile
	if not profile.loaded then
		return
	end
	self:roll(actor)
	for _, id in Meta.quests_for(profile.quests.day, actor.id) do
		local quest = Meta.quest(id)
		if quest.stat ~= stat or profile.quests.claimed[id] then
			continue
		end
		local had = profile.quests.progress[id] or 0
		local now = min(had + amount, quest.goal)
		if now ~= had then
			profile.quests.progress[id] = now
			profile.dirty = true
			actor.meta_dirty = true
			if now >= quest.goal then
				-- награда приходит сразу, прямо в бою: ходить за ней в меню не нужно
				profile.quests.claimed[id] = true
				self:toast(actor, `QUEST COMPLETE: {quest.text}`)
				self:pay(actor, quest, "QUEST")
			end
		end
	end
end

local function has(flags: number, bit: number): boolean
	return bit32.band(flags, bit) ~= 0
end

function Progress:on_kill(attacker, victim, how)
	if victim.kind == "player" and victim.profile.loaded then
		victim.profile.stats.deaths += 1
		victim.profile.dirty = true
	end
	victim.run = 0
	if not attacker or attacker == victim or attacker.kind ~= "player" or not attacker.profile.loaded then
		return
	end
	local stats = attacker.profile.stats
	if attacker.alive then attacker.run = (attacker.run or 0) + 1 end
	stats.kills += 1
	stats.streak = max(stats.streak, attacker.run)
	self:xp(attacker, Meta.XP.kill, "ELIMINATION")
	if how and how.head then
		stats.heads += 1
		self:xp(attacker, Meta.XP.head, "HEADSHOT")
		self:count(attacker, "heads", 1)
	end
	self:count(attacker, "kills", 1)
	-- задания на дробовик и автомат принимают любой ствол из этой семьи
	if how and Arsenal.valid(how.gun) then
		local family = Arsenal.category(how.gun)
		if family == "shotguns" then
			self:count(attacker, "shotgun", 1)
		elseif family == "rifles" or how.gun == "fal" then
			self:count(attacker, "rifle", 1)
		end
	end
	local flags = attacker.flags or 0
	if has(flags, Net.AIR) then
		self:count(attacker, "air", 1)
	end
	if has(flags, Net.SLIDE) then
		self:count(attacker, "slide", 1)
	end
	if has(flags, Net.WALL) then
		self:count(attacker, "wall", 1)
	end
	if attacker.alive and attacker.run % 3 == 0 then
		self:xp(attacker, Meta.XP.streak * min(attacker.run // 3, 4), `{attacker.run} KILL STREAK`)
		self:count(attacker, "streaks", 1)
	end
	if attacker.alive and attacker.run % 5 == 0 then
		local titles = { "is on a Killing Spree", "is Dominating", "is Unstoppable", "is Wicked Sick", "is Godlike", "is Beyond Godlike" }
		local title = titles[min(attacker.run // 5, #titles)]
		self.match.send.all("spree", `{attacker.name} {title}!  ×{attacker.run}`)
	end
end

function Progress:on_skull(actor)
	if not actor.profile or not actor.profile.loaded then
		return
	end
	actor.profile.stats.skulls += 1
	self:xp(actor, Meta.XP.skull, "SKULL")
	self:count(actor, "skulls", 1)
end

function Progress:on_crate(actor)
	if actor.kind == "player" then
		self:count(actor, "crates", 1)
	end
end

-- подарки за сыгранное время приходят сами
function Progress:watch_gifts(actor)
	local play = actor.profile.play
	for i, gift in Meta.GIFTS do
		if play.seconds >= gift.minutes * 60 and not play.claimed[tostring(i)] then
			play.claimed[tostring(i)] = true
			self:toast(actor, `{gift.minutes} MINUTE GIFT: +{gift.xp} XP, +{gift.skulls} skulls`)
			self:pay(actor, gift, "PLAYTIME GIFT")
		end
	end
end

function Progress:step(delta: number)
	self.second += delta
	if self.second >= 1 then
		local passed = floor(self.second)
		self.second -= passed
		for _, actor in players_of(self.match) do
			if not actor.profile.loaded or not actor.ready then
				continue
			end
			self:roll(actor)
			-- Only queue changed profiles. Leaderboard publishing has its own cooldown.
			self:publish(actor)
			if actor.profile.dirty then
				self.match.profiles:flushChanges(actor.id,actor.profile,self.match.time)
			end
			if actor.deployed then
				actor.profile.play.seconds += passed
				actor.minute = (actor.minute or 0) + passed
				if actor.minute >= 60 then
					actor.minute -= 60
					self:xp(actor, Meta.XP.minute, "SURVIVAL")
					self:count(actor, "minutes", 1)
				end
				self:watch_gifts(actor)
			end
			actor.meta_left = (actor.meta_left or 0) - passed
			if actor.meta_dirty and actor.meta_left <= 0 then
				actor.meta_left = META_EVERY
				self:meta(actor)
			end
		end
	end
	self.top_left -= delta
	if self.top_left <= 0 then
		self.top_left = TOP_EVERY
		self:refresh_top()
	end
end

-- Общий топ по киллам за всё время --------------------------------------------

function Progress:publish(actor, now: boolean?)
	local profile = actor.profile
	if not self.ordered or not profile or not profile.persistent then
		return
	end
	local kills = profile.stats.kills
	if kills <= (actor.published or 0) or (not now and self.match.time - (actor.published_at or -WRITE_EVERY) < WRITE_EVERY) then
		return
	end
	actor.published, actor.published_at = kills, self.match.time
	task.spawn(function()
		pcall(function()
			self.ordered:SetAsync(tostring(actor.id), kills)
		end)
	end)
end

function Progress:name_of(user_id: number): string
	local known = self.names[user_id]
	if known then
		return known
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(user_id)
	end)
	if ok and type(name) == "string" then
		self.names[user_id] = name
		return name
	end
	return "Player"
end

function Progress:refresh_top()
	if not self.ordered then
		return
	end
	task.spawn(function()
		local ok, rows = pcall(function()
			return self.ordered:GetSortedAsync(false, 10):GetCurrentPage()
		end)
		if not ok then
			return
		end
		local top = {}
		for _, row in rows do
			table.insert(top, { name = self:name_of(tonumber(row.key) or 0), kills = row.value })
		end
		self.top = top
		for _, actor in players_of(self.match) do
			self:send(actor, "top", top)
		end
	end)
end

-- Что игрок забирает сам ------------------------------------------------------

function Progress:pay(actor, reward, label: string)
	actor.profile.skulls += reward.skulls
	actor.profile.dirty = true
	self:xp(actor, reward.xp, label)
	self.match:send_profile(actor)
	self:meta(actor)
	self.match.profiles:save(actor.id, actor.profile)
end

function Progress:message(actor, what: string, a)
	local profile = actor.profile
	if not profile or not profile.loaded or not actor.ready then
		return
	end
	self:roll(actor)
	local day = Meta.day(os.time())
	if what == "claim_daily" then
		local daily = profile.daily
		if daily.last >= day then
			return
		end
		daily.streak = if daily.last == day - 1 then daily.streak % #Meta.DAILY + 1 else 1
		daily.last = day
		local reward = Meta.DAILY[daily.streak]
		if reward.skin then
			local key = Skins.streak_key()
			if key then
				profile.skins[key] = true
			end
		end
		self:pay(actor, reward, "DAILY REWARD")
		self:toast(actor, `DAY {daily.streak} REWARD: +{reward.skulls} skulls, +{reward.xp} XP`)
	elseif what == "code" then
		if type(a) ~= "string" or #a > 40 or self.match.time - (actor.code_at or -10) < 1 then
			return
		end
		actor.code_at = self.match.time
		local word = string.upper((string.gsub(a, "%s", "")))
		local reward = CODES[word]
		if not reward then
			self:send(actor, "code", false, "There is no such code")
		elseif profile.codes[word] then
			self:send(actor, "code", false, "You have already used this code")
		else
			profile.codes[word] = true
			self:pay(actor, reward, "CODE")
			self:send(actor, "code", true, `+{reward.skulls} skulls, +{reward.xp} XP`)
		end
	end
end

return Progress
