-- Сохранения игроков: черепа в банке, купленное оружие и лодаут. Лежат в DataStore Roblox
local StarterPlayer = game:GetService("StarterPlayer")
local client = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("SkullDM")
local Meta = require(client:WaitForChild("Meta"))
local Arsenal = require(client:WaitForChild("Arsenal"))
local Mods = require(client:WaitForChild("Mods"))
local Gadgets = require(client:WaitForChild("GadgetRules"))
local Config = require(client:WaitForChild("Config"))
local Skins = require(client:WaitForChild("Skins"))
local Wardrobe = require(client:WaitForChild("Wardrobe"))

local STORE = "ExtractionProfiles_v1"
local TRIES = 3

local Profiles = {}
Profiles.__index = Profiles

function Profiles.new()
	local store
	local ok, result = pcall(function()
		local studio = game:GetService("RunService"):IsStudio()
		return game:GetService("DataStoreService"):GetDataStore(STORE .. (if studio then "_Studio" else ""))
	end)
	if ok then store = result elseif warn then warn("Profiles unavailable",result) end

	return setmetatable({ store = store }, Profiles)
end

-- конверсии не покупаются и не открываются опытом
function Profiles.free_mods()
	local out = {}
	for _, key in Mods.free_keys() do
		out[key] = true
	end
	return out
end

function Profiles.blank()
	return {
		skulls = 2500, owned = { rifle = true, shotgun = true, launcher = true }, loadout = table.clone(Arsenal.DEFAULT_LOADOUT),
		-- купленные обвесы ("ствол:обвес") и что на каком стволе стоит
		mods_owned = Profiles.free_mods(), mods = {}, weaponXP = {},
		-- купленные скины ("c2", "g3") и отдельные вещи гардероба ("i:head:fedora")
		skins = {},
		-- сколько кейсов подряд открыто без аньюжки
		pity = 0,
		-- настройки, надетые скины и клавиши: сервер только хранит и отдаёт обратно
		settings = nil, presets = {},
		-- прогрессия: опыт, счёт за всё время, ежедневные награды, задания, подарки и коды
		xp = 475, stats = { kills = 0, deaths = 0, heads = 0, streak = 0, skulls = 0 },
		daily = { streak = 0, last = 0 }, quests = { day = 0, progress = {}, claimed = {} },
		play = { day = 0, seconds = 0, claimed = {} }, codes = {},
		loaded = false, persistent = false, dirty = false,
	}
end

function Profiles.owned_list(profile)
	local out = {}
	for _, id in Arsenal.ORDER do
		if profile.owned[id] then
			table.insert(out, id)
		end
	end
	return out
end

-- копия того, что стоит на стволах: пустые стволы не пишем
function Profiles.mods_copy(profile)
	local out = {}
	for _, gun in Arsenal.ORDER do
		local equipped = profile.mods[gun]
		if equipped and next(equipped) then
			out[gun] = table.clone(equipped)
		end
	end
	return out
end

function Profiles.skins_list(profile)
	local out = {}
	for key in profile.skins do
		table.insert(out, key)
	end
	table.sort(out)
	return out
end

-- есть ли у игрока такой скин (бесплатные есть у всех)
function Profiles.has_skin(profile, kind: string, index: number): boolean
	return Skins.owns(profile,kind,index)
end

-- всё, что есть из скинов: наборы, раскраски оружия и все аньюжные шапки
function Profiles.grant_all(profile)
	for i in Skins.CHARACTERS do
		profile.skins[Skins.key("character", i)] = true
	end
	for i in Skins.GUNS do
		profile.skins[Skins.key("weapon", i)] = true
	end
	for _, look in Skins.CHARACTERS do
		local hat = look.items.head
		if Wardrobe.can_unusual(hat) then
			for _, effect in Wardrobe.ITEMS.effect do
				if effect.id ~= "none" then
					profile.skins[Wardrobe.unusual_key(hat, effect.id)] = true
				end
			end
		end
	end
end

-- Account levels grant weapons. Mastery XP only grants attachments and finishes.
function Profiles.unlock_weapons(profile, level)
	local unlocked={}
	for _,id in Arsenal.ORDER do
		if not profile.owned[id] and level>=Arsenal.GUNS[id].unlockLevel then
			profile.owned[id]=true
			profile.dirty=true
			table.insert(unlocked,id)
		end
	end
	return unlocked
end

-- Тест владельца в Studio: открыты все стволы и всё, что даёт прокачка. Ничего не сохраняется.
function Profiles.grant_studio_mastery(profile)
	profile.persistent = false
	for _, gun in Arsenal.ORDER do
		local track = Mods.track(gun)
		profile.owned[gun] = true
		profile.weaponXP[gun] = Mods.threshold(#track)
		for _, reward in track do
			if Mods.valid(reward) then
				profile.mods_owned[Mods.key(gun, reward)] = true
			end
		end
	end
end

function Profiles.mods_list(profile)
	local out = {}
	for key in profile.mods_owned do
		table.insert(out, key)
	end
	table.sort(out)
	return out
end

-- Добавляет сохранённое к тому, что уже набралось за эту сессию
local function number(value): number
	local n = tonumber(value) or 0
	return if n == n and n > 0 then math.floor(n) else 0
end

local function merge(profile, data)
	if type(data) ~= "table" then
		return
	end
	profile.skulls = math.max(math.floor(tonumber(data.skulls) or profile.skulls),0)
	profile.revision = data.revision or 0
	if type(data.presets)=="table" then
		for i=1,3 do
			local entry=data.presets[tostring(i)]
			if type(entry)=="table" and type(entry.gear)=="table" then
				local gadget,perk=Gadgets.normalize(entry.gadget,entry.talent)
				profile.presets[tostring(i)]={gear=Arsenal.loadout(entry.gear), gadget=gadget, mods=entry.mods,talent=perk}
			end
		end
	end
	-- Earlier AllGuns servers persisted a complete inventory, including unearned guns.
	-- Keep the original snapshot for recovery. Respect individual legacy purchases.
	local legacy={}
	for _,id in (if type(data.owned)=="table" then data.owned else {}) do
		if Arsenal.valid(id) then legacy[id]=true end
	end
	local allWeapons=not data.levelWeapons and workspace:GetAttribute("AllGuns")
	for _,id in Arsenal.ORDER do
		-- Long Hunter стал отдельным стволом позже: старые «полные» наборы его не знали
		if not legacy[id] and id~="hunter" then allWeapons=false break end
	end
	profile.previousWeapons=data.previousWeapons
	if allWeapons then
		profile.previousWeapons={owned=data.owned,loadout=data.loadout}
	else
		for id in legacy do profile.owned[id]=true end
	end
	profile.xp=number(data.xp or profile.xp)
	Profiles.unlock_weapons(profile,Meta.level(profile.xp))
	local saved = data.loadout
	if type(saved) == "table" then
		local picked = Arsenal.loadout(saved)
		for slot, id in picked do
			if not profile.owned[id] then
				picked[slot] = Arsenal.DEFAULT_LOADOUT[slot]
			end
		end
		profile.loadout = Arsenal.loadout(picked)
	end
	for _, gun in Arsenal.ORDER do
		local xp = if type(data.weaponXP) == "table" then tonumber(data.weaponXP[gun]) else nil
		profile.weaponXP[gun] = math.clamp(math.floor(xp or 0),0,Mods.threshold(#Mods.track(gun)))
	end
	for _, key in (if type(data.mods_owned) == "table" then data.mods_owned else {}) do
		local gun, mod = string.match(tostring(key), "^(%w+):(%w+)$")
		if gun and Arsenal.valid(gun) then
			local replacement = Mods.replacements[gun] and Mods.replacements[gun][mod]
			if Mods.fits(gun, replacement or mod) then profile.mods_owned[Mods.key(gun,replacement or mod)] = true end
		end
	end
	local fullGrant = data.weaponXP == nil and workspace:GetAttribute("AllGuns")
	for _, gun in Arsenal.ORDER do
		for _, id in Mods.track(gun) do
			if Mods.valid(id) and not profile.mods_owned[Mods.key(gun,id)] then fullGrant = false end
		end
	end
	if fullGrant then
		-- Keep the original entitlement list for migration recovery.
		profile.previousGrant = data.mods_owned
		table.clear(profile.mods_owned)
	else
		profile.previousGrant = data.previousGrant
	end
	for key in Profiles.free_mods() do
		profile.mods_owned[key] = true
	end
	for _, gun in Arsenal.ORDER do
		for _, id in Mods.track(gun) do
			if Mods.valid(id) and Mods.unlocked(gun,profile.weaponXP[gun],id) then
				profile.mods_owned[Mods.key(gun,id)] = true
			end
		end
	end
	for gun, equipped in (if type(data.mods) == "table" then data.mods else {}) do
		if Arsenal.valid(gun) then
			local clean = Mods.clean(gun, equipped)
			for slot, mod in clean do
				if slot == "finish" then
					if not Mods.unlocked(gun,profile.weaponXP[gun],mod) then clean[slot] = nil end
				elseif fullGrant then
					profile.mods_owned[Mods.key(gun,mod)] = true
				elseif not profile.mods_owned[Mods.key(gun, mod)] then
					clean[slot] = nil
				end
			end
			profile.mods[gun] = clean
		end
	end
	for _, key in (if type(data.skins) == "table" then data.skins else {}) do
		local letter, index = string.match(tostring(key), "^([cg])(%d+)$")
		local kind = if letter == "c" then "character" else "weapon"
		if (letter and Skins.exists(kind, tonumber(index) :: number)) or Wardrobe.parse(tostring(key))
			or Wardrobe.parse_unusual(tostring(key)) then
			profile.skins[key] = true
		end
	end
	if type(data.settings) == "table" then
		profile.settings = Config.clean(data.settings)
		if Gadgets.required(profile.settings.talent)>Meta.level(profile.xp) then profile.settings.talent="none" end
	end
	local function marks(list): { [string]: boolean }
		local out = {}
		for _, key in (if type(list) == "table" then list else {}) do
			out[tostring(key)] = true
		end
		return out
	end
	profile.pity += number(data.pity)
	if type(data.stats) == "table" then
		for name in profile.stats do
			if name == "streak" then
				profile.stats.streak = math.max(profile.stats.streak, number(data.stats.streak))
			else
				profile.stats[name] += number(data.stats[name])
			end
		end
	end
	if type(data.daily) == "table" then
		profile.daily = { streak = math.min(number(data.daily.streak), 7), last = number(data.daily.last) }
	end
	if type(data.quests) == "table" then
		local progress = {}
		for id, value in (if type(data.quests.progress) == "table" then data.quests.progress else {}) do
			progress[tostring(id)] = number(value)
		end
		profile.quests = { day = number(data.quests.day), progress = progress, claimed = marks(data.quests.claimed) }
	end
	if type(data.play) == "table" then
		profile.play = { day = number(data.play.day), seconds = number(data.play.seconds), claimed = marks(data.play.claimed) }
	end
	profile.codes = marks(data.codes)
end

-- Читает сохранение и вызывает done. Если прочитать не вышло, поверх старого ничего не пишем
function Profiles:load(user_id: number, profile, done)
	if not self.store or user_id<=0 then
		profile.loaded = true
		done()
		return
	end
	task.spawn(function()
		for attempt = 1, TRIES do
			local ok, data = pcall(function()
				return self.store:GetAsync("u" .. user_id)
			end)
			if ok then
				merge(profile, data)
				profile.persistent = true
				break
			end
			print("SKULL DM: сохранение не прочиталось:", data)
			if attempt < TRIES then
				task.wait(attempt)
			end
		end
		profile.loaded = true
		done()
	end)
end

-- отмеченное хранится списком: так в DataStore не бывает дырявых таблиц
local function keys(set): { string }
	local out = {}
	for key in set do
		table.insert(out, key)
	end
	table.sort(out)
	return out
end

function Profiles:flushChanges(user_id, profile, now)
	if not profile.dirty or not profile.persistent or profile.writing then
		profile.flushAt=nil
		return
	end
	-- Coalesce bursts without postponing saves indefinitely during combat.
	profile.flushAt=profile.flushAt or math.max(now+2,profile.nextFlush or 0)
	if now>=profile.flushAt then
		profile.flushAt=nil
		profile.nextFlush=now+10
		self:save(user_id,profile)
	end
end

-- wait: дождаться записи (при выключении сервера)
function Profiles:save(user_id: number, profile, wait: boolean?)
	if wait then
		while profile.writing do task.wait(.1) end
	end
	if profile.writing or not self.store or not profile.persistent or not profile.dirty then
		return
	end
	profile.flushAt=nil
	profile.writing = true
	profile.dirty = false
	self.active=(self.active or 0)+1
	local data = {
		presets=table.clone(profile.presets), revision=(profile.revision or 0)+1,
		skulls = profile.skulls, owned = Profiles.owned_list(profile),
		levelWeapons = true, previousWeapons = profile.previousWeapons,
		loadout = table.clone(profile.loadout),
		weaponXP = table.clone(profile.weaponXP), previousGrant = profile.previousGrant,
		mods_owned = Profiles.mods_list(profile), mods = Profiles.mods_copy(profile),
		settings = if profile.settings then table.clone(profile.settings) else nil, skins = Profiles.skins_list(profile), pity = profile.pity,
		xp = profile.xp, stats = table.clone(profile.stats),
		daily = { streak = profile.daily.streak, last = profile.daily.last },
		quests = { day = profile.quests.day, progress = table.clone(profile.quests.progress), claimed = keys(profile.quests.claimed) },
		play = { day = profile.play.day, seconds = math.floor(profile.play.seconds), claimed = keys(profile.play.claimed) },
		codes = keys(profile.codes),
	}
	local function write()
		for attempt=1,TRIES do
			local ok,result=pcall(function()
				return self.store:UpdateAsync("u"..user_id,function(old)
					if old and (old.revision or 0) ~= (profile.revision or 0) then return nil end
					return data
				end)
			end)
			if ok and result then
				profile.revision=data.revision
				self.active-=1
				profile.writing=false
				return
			end
			if ok then break end
			if attempt<TRIES then task.wait(attempt) end
		end
		self.active-=1
		profile.writing=false
		profile.dirty=true
		warn("Profile save failed or newer session detected",user_id)
	end
	if wait then
		write()
	else
		task.spawn(write)
	end
end

return Profiles
