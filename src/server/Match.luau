-- Матч на сервере: кто жив, сколько здоровья, попадания, смерти, черепа и усиления.
-- Движение считает клиент (так сохраняется отклик), сервер его проверяет
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local client = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("SkullDM")
local Meta=require(client:WaitForChild("Meta"))
local Gadgets=require(client:WaitForChild("GadgetRules"))
local Impulse=require(client:WaitForChild("Impulse"))
local PackFlight=require(client:WaitForChild("PackFlight"))
local VictoryCatalog=require(client:WaitForChild("VictoryCatalog"))
local Arena=require(client:WaitForChild("Arena"))
local Mathx = require(client:WaitForChild("Mathx"))
local Rules = require(client:WaitForChild("Rules"))
local Perks = require(client:WaitForChild("Perks"))
local Arsenal = require(client:WaitForChild("Arsenal"))
local Dart = require(client:WaitForChild("Dart"))
local Mods = require(client:WaitForChild("Mods"))
local Config = require(client:WaitForChild("Config"))
local Skins = require(client:WaitForChild("Skins"))
local Wardrobe = require(client:WaitForChild("Wardrobe"))
local Cases = require(client:WaitForChild("Cases"))
local Net = require(ReplicatedStorage:WaitForChild("SkullDM"):WaitForChild("Net"))
local ServerBots = require(script.Parent.ServerBots)
local Profiles = require(script.Parent.Profiles)
local Progress = require(script.Parent.Progress)

-- владелец игры (The_KillerU): у него открыты все скины и аньюжки
local OWNER = 1225507393
local ADMINS = { [OWNER] = true, [923609791] = true }
local DEFAULT_TOOLS = { dummy=false, stamina = false, abilities = false, slide = false, speed = false }

local function freeUtility(actor)
	return actor.player and ADMINS[actor.player.UserId] and actor.tools and actor.tools.abilities
end

local V = Vector3.new
local rotY = Mathx.rotY
local min, max, ceil, floor = math.min, math.max, math.ceil, math.floor

local MAX_RANGE = 205.0
local MAX_PELLETS = 12
local HIT_SLACK = 1.9 -- насколько точка попадания может отстоять от центра цели
local HISTORY = 0.6 -- секунд храним, где цель была: пинг стрелка
local MAX_SPEED = 45.0
local SNAPSHOT = 1 / 20
local SCORES = 0.25 -- как часто сверяется таблица черепов

local SKULL_MAGNET = 3.0
local SKULL_DELAY = 0.5
local SKULL_LIFE = 60.0
local SKULL_HOVER = 0.65

local Rounds=require(script.Parent.Rounds)
local Match = {maps=Arena.names,duelArena=Arena.YARD}
Match.__index = Match

-- send: { to(player, ...), all(...), others(player, ...), fast(buffer) }
function Match.new(world, data, send)
	local self = setmetatable({
		mode=1, world = world, send = send, actors = {}, packs = {}, darts = {}, skulls = {}, skull_id = 0, time = 0, snapshot_left = 0,
		spawns = {}, crates = {}, scores = "", scores_left = 0,
		profiles = Profiles.new(),
	}, Match)
	self.progress = Progress.new(self)
	self.bots = ServerBots.new(self, data.bot_spawns, data.spawn)
	for _, spot in data.spawns or {} do
		table.insert(self.spawns, spot)
	end
	if #self.spawns == 0 then
		table.insert(self.spawns, data.spawn)
		self:find_spawns(data.bot_spawns)
	end
	for id, crate in data.crates or {} do
		self.crates[id] = { at = crate.at, box = crate.box, reach = crate.reach, hp = Rules.CRATE_HP, back = 0 }
	end
	self.citySpawns = self.spawns
	self.arena = Arena.BLOOM
	self.spawns = world.rooms[self.arena].spawns
 return self
end

-- Точки появления: главная и свободные места позади каждого бота
function Match:find_spawns(bot_spawns)
	for _, cf in bot_spawns do
		local at = cf.Position + Mathx.flat(cf.Rotation.ZVector) * -6
		local floor_hit = self.world:raycast(at + V(0, 1.5, 0), at - V(0, 6, 0))
		if floor_hit then
			local spot = floor_hit.position + V(0, 0.96, 0)
			if self.world:fits(spot, 1.9, 0.45) then
				table.insert(self.spawns, spot)
			end
		end
	end
end

-- Чем дальше от чужих, тем лучше. Из лучших берём случайную, чтобы не караулили
function Match:pick_spawn(me): (Vector3, number)
	if self.mode==4 and self.arena==Arena.YARD and self.openingSide then
		local side=self.openingSide
		self.openingSide=-side
		return self.world.rooms[Arena.YARD].opening[side],if side==1 then 0 else math.pi
	end
	local scored = {}
	for _, spot in self.spawns do
		local nearest = 1e9
		for _, other in self.actors do
			if other ~= me and other.alive and not Rounds.allies(other,me) then
				local d = (other.pos - spot).Magnitude
				-- настоящие игроки опаснее стоящих ботов
				if other.kind == "player" then
					d *= 0.5
					if self.mode==4 and d>4 and self.world:raycast(other.pos+V(0,.55,0),spot+V(0,.55,0)) then
						d+=30
					end
				end
				nearest = min(nearest, d)
			end
		end
		table.insert(scored, { spot = spot, score = if self.mode==4 then nearest else min(nearest, 25) })
	end
	table.sort(scored, function(a, b)
		return a.score > b.score
	end)
	local choice = if self.mode==4 then scored[1] else scored[Mathx.randi_range(1, min(4, #scored))]
	local to_center = -Mathx.flat(choice.spot)
	local yaw = if to_center.Magnitude > 1 then math.atan2(-to_center.X, -to_center.Z) else 0
	return choice.spot, yaw
end

function Match:add_actor(id: number, kind: string, name: string)
	local actor = {
		id = id, kind = kind, name = name, deployed = false, alive = false, dead_left = 0, safe = 0,
		pos = Vector3.zero, yaw = 0, pitch = 0, model_yaw = 0, flags = 0, slot = 1, lean = 0,
		hp = Rules.MAX_HP, shield = Rules.MAX_SHIELD, max_hp = Rules.MAX_HP, max_shield = Rules.MAX_SHIELD,
		skin = 1, gun_skin = 1, wear = {}, history = {}, perks = Perks.new(), run = 0, kills = 0, deaths = 0, level = 1,
		loadout = table.clone(Arsenal.DEFAULT_LOADOUT), tokens = {}, mods = {}, specs = {}, shells = {},
	}
	self.actors[id] = actor
	return actor
end

-- обвесы на трёх стволах из лодаута: чтобы другие их видели и слышали
local function worn(actor)
	return { actor.mods[actor.loadout[1]] or {}, actor.mods[actor.loadout[2]] or {}, actor.mods[actor.loadout[3]] or {} }
end

local function info(actor)
	return { id = actor.id, kind = actor.kind, name = actor.name, skin = actor.skin, gun_skin = actor.gun_skin, wear = actor.wear, talent=actor.talent,
		loadout = table.clone(actor.loadout), mods = worn(actor), level = actor.level }
end

-- Взять лодаут и обвесы из профиля: при входе, смене в хабе и при появлении
function Match:arm(actor)
	actor.loadout = Arsenal.loadout(actor.profile.loadout)
	actor.mods = Profiles.mods_copy(actor.profile)
	actor.specs = {}
	for _, id in actor.loadout do
		actor.specs[id] = Mods.spec(id, actor.mods[id])
	end
end

function Match:look_of(actor)
	self.send.others(actor.player, "look", actor.id, actor.skin, actor.gun_skin,
		table.clone(actor.loadout), worn(actor), actor.wear,actor.talent)
end

function Match:roster()
	local out = {}
	for _, actor in self.actors do
		table.insert(out, info(actor))
	end
	return out
end

function Match:join(player)
	if self.actors[player.UserId] then
		return
	end
	local actor = self:add_actor(player.UserId, "player", player.DisplayName)
	actor.player = player
	actor.profile = Profiles.blank()
	self.send.others(player, "join", info(actor))
	self.profiles:load(player.UserId, actor.profile, function()
		-- щедрый режим: при входе у каждого не меньше SkullFloor черепов (атрибут Workspace, 0 выключает)
		local floor = math.floor(tonumber(workspace:GetAttribute("SkullFloor")) or 0)
		actor.profile.skulls = math.max(actor.profile.skulls, floor)
		if player.UserId == OWNER then
			Profiles.grant_all(actor.profile)
			if game:GetService("RunService"):IsStudio() then
				Profiles.grant_studio_mastery(actor.profile)
			end
		end
		if self.actors[player.UserId] == actor then
			self:arm(actor)
			self.progress:ready(actor)
		end
	end)
end

function Match:dummy(actor,on)
	local id=-20000000000-actor.id
	local old=self.actors[id]
	if old then
		self.actors[id]=nil
		self.send.all("quit",id)
	end
	actor.tools.dummy=false
	if not on or self.finale or not actor.alive or not actor.deployed then return end
	local at=actor.pos
	local floorHit=self.world:raycast(at,at-V(0,3,0))
	if not floorHit then return end
	local bot=self:add_actor(id,"bot","Practice NPC")
	bot.anchor=V(at.X,floorHit.position.Y+1,at.Z)
	bot.pos,bot.alive,bot.deployed=bot.anchor,true,true
	bot.model_yaw,bot.yaw=actor.yaw,actor.yaw
	actor.tools.dummy=true
	self.send.all("join",info(bot))
end

function Match:quit(player)
	local actor = self.actors[player.UserId]
	if actor then
		if actor.tools and actor.tools.dummy then self:dummy(actor,false) end
		Rounds.leave(self,actor)
		self.progress:publish(actor, true)
		self.actors[player.UserId] = nil
		self.profiles:save(player.UserId, actor.profile,true)
		self.send.all("quit", player.UserId)
		self.progress:friends()
	end
end

-- открыть кейс: кубик только здесь, клиенту уходит уже готовый ответ
local function grant_case(profile, rng, collection)
	local index, rarity, effect, dry = Cases.roll(rng, profile.pity, collection)
	profile.skulls -= Cases.PRICE
	profile.pity = dry
	local refund = 0
	local set = Skins.key("character", index)
	if profile.skins[set] then
		refund += Cases.REFUND.set
	end
	profile.skins[set] = true
	-- аньюжка это шапка того же набора с эффектом
	if effect then
		local key = Wardrobe.unusual_key(Skins.CHARACTERS[index].items.head, effect)
		if profile.skins[key] then
			refund += Cases.REFUND.unusual
		end
		profile.skins[key] = true
	end
	profile.skulls += refund
	return { index = index, rarity = rarity, effect = effect, refund = refund }
end

function Match:open_case(actor, amount, request, collection)
	if collection~=nil and not Cases.titles[collection] then return end
	local profile = actor.profile
	if amount == nil then amount = 1 end
	if type(request) ~= "number" then request = nil end
	if type(amount) ~= "number" or amount % 1 ~= 0 or amount < 1 or amount > Cases.BATCH
		or not profile.loaded or self.time - (actor.case_at or -10) < 1 or profile.skulls < Cases.PRICE * amount then
		self.send.to(actor.player, "case_result", false, nil, nil, nil, nil, nil, request)
		return
	end
	actor.case_at = self.time
	self.rng = self.rng or Random.new()
	local drops = table.create(amount)
	for i = 1, amount do
		drops[i] = grant_case(profile, self.rng, collection)
	end
	profile.dirty = true
	self.profiles:save(actor.id, profile)
	local first = drops[1]
	self.send.to(actor.player, "case_result", true, first.index, first.rarity, first.refund, first.effect, drops, request)
end

function Match:send_profile(actor)
	local profile = actor.profile
	self.send.to(actor.player, "profile", profile.skulls, Profiles.owned_list(profile),
		table.clone(profile.loadout), profile.persistent, profile.loaded,
		Profiles.mods_list(profile), Profiles.mods_copy(profile), profile.settings,
		Profiles.skins_list(profile), profile.pity, profile.weaponXP,profile.presets)
end

function Match:save_all(wait: boolean?)
	for _, actor in self.actors do
		if actor.kind == "player" then
			self.progress:publish(actor)
			self.profiles:save(actor.id, actor.profile, wait)
		end
	end
end

function Match:perk_state(actor, taken: string?)
	local perks = actor.perks
	self.send.to(actor.player, "perks", perks.levels, perks.total, perks.pending, perks.offer, taken, perks.charge)
end

function Match:limits(actor)
	actor.max_hp, actor.max_shield = actor.perks:max_hp(), actor.perks:max_shield()
	actor.hp = min(actor.hp, actor.max_hp)
	actor.shield = min(actor.shield, actor.max_shield)
end

function Match:vitals(actor, reason: string?)
	self.send.to(actor.player, "vitals", actor.hp, actor.shield, reason)
end

function Match:spawn(actor)
	actor.damageLog={}
	actor.kickContact=nil
	local spot, yaw = self:pick_spawn(actor)
	actor.debt,actor.deferUntil,actor.buffUntil=0,0,0
	actor.debtSource=nil
	actor.reloading=nil
	actor.rounds={}
	actor.orb=nil actor.blinkAt=nil actor.impulse=nil
	actor.poisonUntil, actor.dartAt = nil, nil
 actor.deployed, actor.alive = true, true
	actor.pos, actor.yaw, actor.model_yaw, actor.pitch, actor.flags = spot, yaw, yaw, 0, 0
	if not Perks.KEEP_AFTER_DEATH then
		actor.perks:reset()
		self:perk_state(actor)
	end
	self:limits(actor)
	actor.hp, actor.shield = actor.max_hp, actor.max_shield
	actor.safe = Rules.SAFE_TIME
	actor.history = {}
	actor.state_at = self.time
	self:arm(actor)
	actor.tokens, actor.shells = {}, {}
	actor.used = {} -- потраченные за эту жизнь тяжёлые патроны
	for _, id in actor.loadout do
		actor.tokens[id] = actor.specs[id].burst
	end
	self:look_of(actor)
	actor.potions, actor.potion_timer = Rules.POTION_MAX, 0
	actor.calm, actor.regen = 0, 0
	actor.guard, actor.guard_wait = Rules.GUARD_HP, 0
	self.send.to(actor.player, "spawn", spot, yaw, table.clone(actor.loadout), table.clone(actor.mods),math.max(0,((actor.cooldowns or {})[actor.gadget] or 0)-self.time),actor.gadget,
		math.max(0,((actor.cooldowns or {}).perfect or 0)-self.time),actor.talent)
	self:vitals(actor)
end

function Match:drop_skull(at: Vector3, value: number?)
	self.skull_id += 1
	local hit = self.world:raycast(at, at - V(0, 30, 0))
	local floor_y = if hit then hit.position.Y else at.Y - 1.3
	self.skulls[self.skull_id] = { at = at, pos = V(at.X, floor_y + SKULL_HOVER, at.Z), age = 0, value = value or 1 }
	self.send.all("skull", self.skull_id, at, value or 1)
end

-- how: чем убили ({ gun, head }), для киллфида
function Match:kill(victim, attacker, from: Vector3?, how)
	local practice=victim.anchor~=nil
	local opponent=attacker and attacker~=victim and attacker
	local distance=if opponent then (victim.pos-opponent.pos).Magnitude else 0
	-- Snapshot HP before on-kill healing. Send K/D/A after the kill is scored.
	local recap
	if victim.player and opponent then
		local hit=opponent.damageLog and opponent.damageLog[victim.id]
		recap={math.round(distance),math.round(if hit then hit.amount else 0),math.ceil(opponent.hp)}
	end
	if not practice then
		for id,record in victim.damageLog or {} do
			local helper=self.actors[id]
			if helper and helper~=attacker and helper.player and self.time-record.at<=10 then
				helper.assists=(helper.assists or 0)+1
			end
		end
	end
	if opponent and opponent.player then
		local f=opponent.flags or 0
		local tags={}
		local function add(name) table.insert(tags,name) end
		if bit32.band(f,Net.WALL)>0 then add("WALLRIDER")
		elseif bit32.band(f,Net.SLIDE)>0 then add("SLIDE SHOT")
		elseif bit32.band(f,Net.AIR)>0 then add("AIRBORNE") end
		if how and how.head then add("HEADSHOT") end
		if how and how.gun=="kick" then add("KICK")
		elseif distance>=40 then add("LONGSHOT")
		elseif distance<2.5 then add("POINT BLANK") end
		if opponent.hp>0 and opponent.hp<=10 then add("LAST BREATH") end
		if opponent.lastKiller==victim.id then add("REVENGE") opponent.lastKiller=nil end
		if #tags>0 then self.send.to(opponent.player,"style",tags) end
		if not practice then victim.lastKiller=opponent.id end
	end
	victim.kickContact=nil
	Rounds.drop(self,victim)
	victim.alive = false
	victim.deaths = (victim.deaths or 0) + 1
	victim.dead_left = if victim.kind == "bot" then Rules.BOT_RESPAWN else Rules.RESPAWN_TIME
	if practice then
		self.send.all("death", victim.id, if attacker then attacker.id else 0, victim.pos, from or victim.pos,
		if how then how.gun else "", how ~= nil and how.head == true, how and how.gun=="revolver" and attacker and attacker.volt==true,if attacker and how and Arsenal.valid(how.gun) then Skins.selected(how.gun,attacker.gun_skin) else 1,attacker and attacker.fx or 0,practice)
		return
	end
	-- падает его череп: подобравший берёт усиление. Невыбранные усиления убитого сгорают
	-- за того, кто шёл серией, череп дороже: 3 убийства подряд дают +1, и так до +3
	self:drop_skull(victim.pos + V(0, 0.35, 0), 1 + min((victim.run or 0) // 3, 3))
	if victim.kind == "player" and victim.perks.pending > 0 then
		victim.perks.pending, victim.perks.offer = 0, {}
		self:perk_state(victim)
	end
	if attacker and attacker ~= victim and attacker.kind == "player" then
		-- каждый килл это череп на баланс, даже если стрелявший уже сам погиб
		if attacker.alive and attacker.talent=="chain" then
			local id=attacker.loadout[attacker.slot or 1]
			if id and not Arsenal.GUNS[id].total then attacker.rounds[id]=0 attacker.reloading=nil end
			self.send.to(attacker.player,"ability","chain",id)
		end
		if attacker.gadget=="adrenaline" and self.time<(attacker.deferUntil or 0) then
			attacker.debt=0
			attacker.deferUntil=0
			self.send.to(attacker.player,"ability","cleared")
		end
		attacker.kills += 1
		attacker.profile.skulls += 1
		if how and Arsenal.valid(how.gun) and attacker.profile.loaded then
			local id, p = how.gun, attacker.profile
			local xp = p.weaponXP[id] or 0
			local rank = Mods.rank(id,xp)
			local track = Mods.track(id)
			xp = min(Mods.threshold(#track),xp + (if how.head then 125 else 100))
			p.weaponXP[id] = xp
			for _,rewardSkin in Skins.signature.byGun[id] do
				if rewardSkin.rank and rank<rewardSkin.rank and Mods.rank(id,xp)>=rewardSkin.rank then
					self.send.to(attacker.player,"toast",Arsenal.GUNS[id].title.."  /  "..rewardSkin.name.." unlocked","weapon")
				end
			end
			for i = rank+1, Mods.rank(id,xp) do
				local reward = track[i]
				if Mods.valid(reward) then p.mods_owned[Mods.key(id,reward)] = true end
				local title = Mods.FINISH[reward] or Mods.LIST[reward].title
				self.send.to(attacker.player,"toast",`{Arsenal.GUNS[id].title} R{i}  •  {title} unlocked`, "weapon")
			end
		end
		attacker.profile.dirty = true
		if attacker.alive then
			-- килл лечит: первые два полностью, дальше по серии всё слабее, чтобы лидер не катился снежным комом
			local streak = (attacker.run or 0) + 1
			local part = if streak <= 2 then 1 elseif streak <= 4 then 0.6 else 0.4
			attacker.hp = min(attacker.hp + ceil(attacker.max_hp * part), attacker.max_hp)
			attacker.shield = min(attacker.shield + ceil(attacker.max_shield * part), attacker.max_shield)
			self:vitals(attacker, if part == 1 then "kill" else "kill_part")
		end
	end
	if recap then
		self.send.to(victim.player,"recap",recap[1],recap[2],recap[3],
			opponent.kills or 0,opponent.deaths or 0,opponent.assists or 0)
	end
	self.send.all("death", victim.id, if attacker then attacker.id else 0, victim.pos, from or victim.pos,
		if how then how.gun else "", how ~= nil and how.head == true, how and how.gun=="revolver" and attacker and attacker.volt==true,if attacker and how and Arsenal.valid(how.gun) then Skins.selected(how.gun,attacker.gun_skin) else 1,attacker and attacker.fx or 0,practice)
	-- Send the kill confirmation before serializing inventory and mastery updates.
	if attacker and attacker ~= victim and attacker.kind == "player" then self:send_profile(attacker) end
	self.progress:on_kill(attacker, victim, how)
	if not attacker or attacker==victim or attacker.kind~="player" then return end
	if self.mode==2 then
		local team=attacker.team
		if team and victim.team and victim.team~=team then
			self.teamScore[team]+=1
			Rounds.sync(self)
			if self.teamScore[team]>=20 then self:start_finale(attacker) end
		end
	elseif self.mode==4 then
		if attacker.kills>=Rules.DUEL_KILLS then self:start_finale(attacker) end
	elseif self.mode~=3 and attacker.kills>=Rules.FINALE_KILLS then
		self:start_finale(attacker)
	end
end

-- Кто-то набрал тридцать: матч кончается катсценой с его персонажем, потом всё заново
function Match:start_finale(winner)
	if self.finale then
		return
	end
	self.finale = { left = if winner.cinematic==false then 5.2 else Rules.FINALE_TIME }
	local podium={}
	self.finale.team=winner.team
	self.scores_left=0
	self:step_scores(0)
	for i,row in self:score_list() do
		if i>3 then break end
		local a=self.actors[row[1]]
		table.insert(podium,{name=a.name,skin=a.skin,wear=a.wear,k=a.kills,d=a.deaths,a=a.assists or 0,team=a.team,duel=self.mode==4,hold=if self.mode==3 then floor(a.hold) else nil})
	end
	self.send.all("finale", winner.id, winner.name, winner.skin, winner.wear,podium,winner.cinematic~=false,self.arena,VictoryCatalog.valid(winner.victoryScene))
	table.clear(self.darts)
end

function Match:new_match()
	Rounds.reset(self)
	table.clear(self.packs)
	self.finale = nil
 table.clear(self.bots.bullets)
 local seats={}
 if self.arena~=1 then
 for x=-24,24,6 do
 for z=-24,24,6 do
 local p=V(x,self.world.rooms[self.arena].y+1,z)
 if self.world:fits(p,1.96,.6) then table.insert(seats,p) end
 end end end
 for _,bot in self.bots.list do
 bot.home=bot.home or bot.pos
 if self.mode==4 then bot.alive=false bot.deployed=false continue end
 bot.deployed=true
 bot.pos=if #seats>0 then table.remove(seats,math.random(#seats)) else bot.home
 bot.history={}
 self.bots:revive(bot)
 end
 self.send.all("arena",self.arena)
	for id in self.skulls do
		self.send.all("skull_gone", id)
	end
	table.clear(self.skulls)
	for id, crate in self.crates do
		if crate.hp < Rules.CRATE_HP then
			crate.hp, crate.back, crate.box.off = Rules.CRATE_HP, 0, false
			self.send.all("crate", id, crate.hp)
		end
	end
	-- сначала клиенты убирают катсцену, потом получают появление
	self.send.all("new_match")
	if self.mode==4 then self.openingSide=1 end
	for _, actor in self.actors do
		actor.kills, actor.deaths, actor.run = 0, 0, 0
		actor.assists,actor.lastKiller,actor.damageLog=0,nil,{}
		if actor.tools and actor.tools.dummy then
			self:dummy(actor,false)
			self.send.to(actor.player,"admin",actor.tools)
		end
		if actor.kind == "player" then
			actor.perks:reset()
			self:perk_state(actor)
			if actor.deployed then
				self:spawn(actor)
			end
		end
	end
	self.openingSide=nil
	self.scores_left = 0
end

-- Щит (миниган и Riot): стоит, пока боец целится из него. Ловит урон спереди, остальное проходит дальше
function Match:guard(victim, amount: number, from: Vector3?): number
	if victim.kind ~= "player" or not from or (victim.guard or 0) <= 0 or bit32.band(victim.flags or 0, Net.GUARD) == 0
		then
		return amount
	end
	local kind = victim.loadout[victim.slot]
	local held = kind and (victim.specs[kind] or Arsenal.GUNS[kind])
	if not held or not held.shield then
		return amount
	end
	local way = Mathx.flat(from - victim.pos)
	if way.Magnitude < 0.05 or way.Unit:Dot(rotY(victim.yaw).LookVector) < Rules.GUARD_CONE then
		return amount
	end
	local stopped = min(victim.guard, ceil(amount))
	victim.guard -= stopped
	victim.guard_wait = if victim.guard <= 0 then Rules.GUARD_BROKEN else Rules.GUARD_WAIT
	self.send.to(victim.player, "guard", victim.guard)
	return amount - stopped
end

-- Урон: сначала по щиту, потом по здоровью
function Match:damage(victim, amount: number, attacker, from: Vector3?, how)
	if Rounds.allies(victim,attacker) or self.short then return end
	if self.finale then
		return
	end
	if not victim.alive or victim.safe > 0 or amount <= 0 then
		return
	end

	amount = math.round(amount)
	local spec=how and ((attacker and attacker.specs and attacker.specs[how.gun]) or Arsenal.GUNS[how.gun])
	if spec and spec.radius and victim.talent=="lining" then amount=math.round(amount*.75) end
	local incoming = amount
	amount = self:guard(victim, amount, from)
	if self.time<(victim.deferUntil or 0) and amount>0 and amount<victim.hp+victim.shield then
		local debt=floor(amount*.6)
		victim.debt+=debt
		amount-=debt
		incoming-=debt
		victim.debtSource=attacker
	end
	if attacker and attacker.kind == "player" and attacker ~= victim then
		local shield = incoming - amount + min(victim.shield, amount)
		local health = min(victim.hp, math.max(0, amount - victim.shield))
		if shield + health > 0 then
			self.send.to(attacker.player, "damageNumber", victim.id, victim.pos, shield, health, how and how.head)
		end
	end
	if amount <= 0 then
		return
	end
	local had_shield = victim.shield > 0
	local soaked = min(victim.shield, amount)
	local hp_damage = min(victim.hp, amount - soaked)
	victim.shield -= soaked
	if had_shield and victim.shield == 0 and attacker and attacker.kind == "player" and attacker ~= victim then
		self.send.to(attacker.player, "crack")
	end
	if attacker and attacker~=victim and soaked+hp_damage>0 then
		victim.damageLog=victim.damageLog or {}
		local record=victim.damageLog[attacker.id] or {amount=0}
		record.amount+=soaked+hp_damage
		record.at=self.time
		victim.damageLog[attacker.id]=record
	end
	victim.hp -= hp_damage
	victim.calm = 0
	if victim.kind == "player" then
		self.send.to(victim.player, "hurt", victim.hp, victim.shield, from, had_shield and victim.shield == 0, hp_damage > 0)
	end

	if victim.hp <= 0 then
		self:kill(victim, attacker, from, how)
	end
	return true
end

-- Выстрел игрока ------------------------------------------------------------

-- Виден ли из стрелка тот, в кого он, по его словам, попал
function Match:clear_line(shooter, point: Vector3): boolean
	local side = rotY(shooter.yaw).RightVector * 0.65
	local chest = shooter.pos + V(0, 0.45, 0)
	for _, from in { chest, shooter.pos + V(0, 0.8, 0), shooter.pos + V(0, -0.2, 0), chest + side, chest - side } do
		local hit = self.world:raycast(from, point)
		if not hit or (hit.position - point).Magnitude < 0.4 then
			return true
		end
	end
	return false
end

-- A rendered target can be between two network samples. Never bridge teleports,
-- expired samples or a missing stretch of history.
local function near_history(target, point: Vector3, now: number): boolean
	if (target.pos - point).Magnitude <= HIT_SLACK then return true end
	local previous
	for i = #target.history, 1, -1 do
		local past = target.history[i]
		if now - past.at > HISTORY then break end
		local delta = point - past.pos
		if delta.Magnitude <= HIT_SLACK then return true end
		if previous and previous.at - past.at <= .125 then
			local span = previous.pos - past.pos
			local d2 = span:Dot(span)
			if d2 > 1e-6 and d2 < 36 then
				local t = math.clamp(delta:Dot(span) / d2, 0, 1)
				if (delta - span*t).Magnitude <= HIT_SLACK then return true end
			end
		end
		previous = past
	end
	return false
end

local function whole(value): number
	if type(value) ~= "number" or value ~= value then
		return 0
	end
	return math.clamp(floor(value), 0, MAX_PELLETS)
end

local function vector(value): boolean
	return typeof(value) == "Vector3" and value == value and value.Magnitude < 4000
end

-- Оружие из своего лодаута с обвесами, и только тем способом, каким оно стреляет
function Match:weapon_of(actor, kind, ...)
	if self.finale or not actor.alive or not table.find(actor.loadout, kind) then
		return nil
	end
	local gun = actor.specs[kind] or Arsenal.GUNS[kind]
	if not table.find({ ... }, gun.fire or "bullet") then
		return nil
	end
	return gun
end

-- Скорострельность: копится запас выстрелов, чтобы рывки сети не съедали очередь
local function spend(actor, kind): boolean
	if (actor.tokens[kind] or 0) < 1 then
		return false
	end
	actor.tokens[kind] -= 1
	return true
end

-- у тяжёлого счёт идёт на всю жизнь: сверх запаса выстрелов сервер не принимает
local function within(actor, kind, gun): boolean
	if not gun.total then
		return true
	end
	local used = actor.used and actor.used[kind] or 0
	if used >= gun.total then
		return false
	end
	actor.used = actor.used or {}
	actor.used[kind] = used + 1
	return true
end

local function recordShot(actor,kind)
	actor.rounds=actor.rounds or {}
	actor.rounds[kind]=(actor.rounds[kind] or 0)+1
	actor.reloading=nil
end

-- The reliable shot may arrive before the 30 Hz movement packet. Validate
-- a short, unobstructed displacement without moving the authoritative actor.
local function firingOrigin(match, actor, body, muzzle)
	if not vector(body) or not vector(muzzle) then return nil end
	local offset = muzzle - body
	if offset.Y < -.26 or offset.Y > .46 or offset.X^2 + offset.Z^2 > .66^2 then return nil end
	local age = math.clamp(match.time - (actor.state_at or match.time), 1/30, .08)
	local gap = (body - actor.pos).Magnitude
	if gap > MAX_SPEED * age + .12 then return nil end
	local center = body + V(0, offset.Y, 0)
	if gap > .001 and match.world:raycast(actor.pos, body) then return nil end
	if match.world:raycast(body, center) or match.world:raycast(center, muzzle) then return nil end
	return muzzle
end

function Match:shot(actor, kind, points, hits, crates, body, muzzle)
	if type(points) ~= "table" or type(hits) ~= "table" or #points > MAX_PELLETS or #hits > MAX_PELLETS then
		return
	end
	local gun = self:weapon_of(actor, kind, "bullet", "pellets", "beam", "flame")
	if not gun then
		return
	end
	for _, point in points do
		if not vector(point) then
			return
		end
	end
	if not spend(actor, kind) or not within(actor, kind, gun) then
		return
	end
	recordShot(actor,kind)
	self.send.others(actor.player, "shot", actor.id, kind, points)

	local budget = if gun.fire == "pellets" then gun.pellets else 1
	local boost = actor.perks:more("damage", Perks.STEP.damage)
	local origin = if #hits > 0 then firingOrigin(self, actor, body, muzzle) else nil
	local from = origin or actor.pos + V(0, 0.45, 0)
	if type(crates) == "table" then
		for i = 1, math.min(#crates, 3) do
			if table.find(crates,crates[i])==i then self:hit_crate(actor,crates[i],points,kind) end
		end
	end
	for i = 1, #hits do
		local hit = hits[i]
		if type(hit) ~= "table" then
			return
		end
		local target = self.actors[hit[1]]
		local point = hit[5]
		local heads, bodies, limbs = whole(hit[2]), whole(hit[3]), whole(hit[4])
		local count = heads + bodies + limbs
		if not target or target == actor or Rounds.allies(actor,target) or not vector(point) or count < 1 or count > budget then
			continue
		end
		local distance = (point - from).Magnitude
		if distance > MAX_RANGE or not near_history(target, point, self.time) then continue end
		if origin then
			if self.world:raycast(origin, point) then continue end
		elseif not self:clear_line(actor, point) then
			continue
		end
		-- огонь дальше своих метров не достаёт (с запасом на пинг)
		if gun.fire == "flame" and distance > gun.range * (gun.reach or 1) + .42 then
			continue
		end
		budget -= count
		local weight = Rules.hitWeight(gun,heads,bodies,limbs)
		local amount = gun.damage * Gadgets.damage(actor.talent,gun) * weight * Arsenal.falloff(kind, distance, gun)
		self:damage(target, floor(amount * boost + 0.5), actor, actor.pos, { gun = kind, head = heads * 2 >= count })
	end
end

-- Ракета, граната, стрела или болт вылетели: запоминаем, чтобы потом поверить в попадание
function Match:launch(actor, kind, pid, origin, velocity)
	local gun = self:weapon_of(actor, kind, "projectile")
	if not gun or type(pid) ~= "number" or pid ~= pid or not vector(origin) or not vector(velocity) then
		return
	end
	local speed = velocity.Magnitude
	if gun.fuse then
		if speed < gun.speed*.95 or speed > gun.speed*1.05 or not actor.deployed then return end
		if (origin-actor.pos).Magnitude > 3 or self.world:raycast(actor.pos,origin) then return end
		velocity = velocity.Unit*gun.speed
	end
	-- на полном разгоне игрок успевает уехать от своей последней присланной точки
	if (origin - actor.pos).Magnitude > 6 or speed > gun.speed * 1.05 or not spend(actor, kind) or not within(actor, kind, gun) then
		return
	end
	-- давно улетевшие в небо забываем
	for id, shell in actor.shells do
		if self.time - shell.at > 6 then
			actor.shells[id] = nil
		end
	end
	recordShot(actor,kind)
	if gun.fuse then
		local plan = PackFlight.plan(self.world,origin,velocity,gun)
		if plan then
			table.insert(self.packs,{owner=actor,kind=kind,pid=pid,origin=origin,point=plan.point,
				due=self.time+plan.time+gun.fuse,gun=gun,
				boost=actor.perks:more("damage",Perks.STEP.damage)*Arsenal.falloff(kind,(plan.point-origin).Magnitude,gun)})
		end
		self.send.all("pack",actor.id,kind,pid,origin,velocity,plan,workspace:GetServerTimeNow())
		return
	end
	actor.shells[pid] = { kind = kind, origin = origin, velocity=velocity, speed = speed, at = self.time }
	self.send.others(actor.player, "launch", actor.id, kind, pid, origin, velocity)
end

-- насколько близко взрыв был к цели (сейчас или чуть раньше: пинг)
local function closest(target, point: Vector3, now: number): (number, Vector3)
	local center = target.pos + V(0, 0.1, 0)
	local best = (center - point).Magnitude
	for _, past in target.history do
		if now - past.at > HISTORY then continue end
		local at = past.pos + V(0, 0.1, 0)
		local distance = (at - point).Magnitude
		if distance < best then
			best, center = distance, at
		end
	end
	return best, center
end

function Match:blast(actor,kind,gun,point,origin,target,boost)
	for _, other in self.actors do
		if Rounds.allies(actor,other) or not other.alive or (other.kind == "player" and not other.deployed) then
			continue
		end
		local distance, center
		if gun.fuse then
			-- A player who dodged during the countdown must stay clear.
			center = other.pos + V(0,.1,0)
			distance = (center-point).Magnitude
		else
			distance, center = closest(other,point,self.time)
		end
		if other == target and near_history(other,point,self.time) then
			distance = 0
		end
		if distance > gun.radius or (distance > 0 and self.world:raycast(point, center)) then
			continue
		end
		-- прямое попадание ракетой сильнее взрыва рядом
		local amount = if other == target and distance == 0 and other ~= actor and gun.direct then gun.direct * boost
			else Rules.blast(gun.damage, distance, gun.radius) * boost
		if other == actor then
			-- себя задевает слабее и без чужой заслуги; свой толчок клиент даёт сам
			self:damage(actor, floor(amount * Rules.SELF_BLAST + 0.5), nil, point, { gun = kind })
			continue
		end
		local safe = other.safe > 0
		amount *= Gadgets.damage(actor.talent,gun)
		self:damage(other, floor(amount + 0.5), actor, origin, { gun = kind, head = false })
		if other.kind == "player" and other.alive and not safe then
			self.send.to(other.player, "push", Rules.push(point, center, gun.radius))
		end
	end
	for id, box in self.crates do
		if box.hp > 0 and (box.at - point).Magnitude <= gun.radius then
			if gun.fuse then
				local cover = self.world:raycast(point,box.at)
				if cover and cover.box ~= box.box then continue end
			end
			self:break_crate(actor, id, box)
		end
	end
end

function Match:stepPacks()
	for i=#self.packs,1,-1 do
		local pack = self.packs[i]
		if self.finale or self.actors[pack.owner.id] ~= pack.owner then
			table.remove(self.packs,i)
		elseif self.time >= pack.due then
			table.remove(self.packs,i)
			self.send.all("boom",pack.owner.id,pack.pid,pack.kind,pack.point,false)
			self:blast(pack.owner,pack.kind,pack.gun,pack.point,pack.origin,nil,pack.boost)
		end
	end
end

function Match:impact(actor, pid, point, target_id, zone, crate)
	local shell = if type(pid) == "number" then actor.shells[pid] else nil
	if not shell or not vector(point) then
		return
	end
	actor.shells[pid] = nil
	if self.finale then
		return
	end
	local kind = shell.kind
	local gun = actor.specs[kind] or Arsenal.GUNS[kind]
	-- дальше, чем мог долететь за это время, не засчитывается
	local elapsed = self.time - shell.at
	if (point - shell.origin).Magnitude > shell.speed * (elapsed + 0.3) * 1.25 + 4 or (point - shell.origin).Magnitude > MAX_RANGE then
		return
	end
	local boost = actor.perks:more("damage", Perks.STEP.damage)
	local target = self.actors[target_id]
	boost *= Arsenal.falloff(kind, (point - shell.origin).Magnitude, gun)
	if gun.radius then
		-- взрывная стрела бьёт слабее, если тетиву не дотянули
		if gun.min_damage then boost *= Rules.arrow(shell.speed, gun) / gun.damage end
		self.send.others(actor.player, "boom", actor.id, pid, kind, point, false)
		self:blast(actor,kind,gun,point,shell.origin,target,boost)
		return
	end
	if type(crate) == "number" and crate ~= 0 then
		self:hit_crate(actor, crate, { point },kind)
	end
	if not target or target == actor or not near_history(target, point, self.time) then
		return
	end
	-- Flight and collision checks use the same trajectory as Projectiles.
 if not gun.drag then return end
 local pos,vel=shell.origin,shell.velocity
 local valid=false
 for i=1,math.ceil(min(gun.life,elapsed+.35)*30) do
  local finish,nextVel=Arsenal.arrowStep(pos,vel,gun,1/30)
  local d=finish-pos
  local nearest=pos+d*math.clamp((point-pos):Dot(d)/max(d:Dot(d),.000001),0,1)
  local hit=self.world:raycast(pos,finish)
  if (nearest-point).Magnitude<.16 and (not hit or hit.distance+.04>=(nearest-pos).Magnitude) then valid=true break end
  if hit then break end
  pos,vel=finish,nextVel
 end
 if not valid then return end
local weight = if type(zone) == "string" and Rules.ZONE[zone] then Rules.ZONE[zone] else 1
	local amount = Rules.arrow(shell.speed, gun) * weight * boost
	self.send.others(actor.player, "boom", actor.id, pid, kind, point, true)
	self:damage(target, floor(amount + 0.5), actor, shell.origin, { gun = kind, head = zone == "head" })
end

function Match:melee(actor, kind, list, points, crates)
	local gun = self:weapon_of(actor, kind, "melee")
	if not gun or type(list) ~= "table" or #list > 8 or not spend(actor, kind) then
		return
	end
	self.send.others(actor.player, "melee", actor.id, kind)
	local reach=Gadgets.meleeReach(actor.talent,gun.range)
	if type(points) == "table" and type(crates) == "table" and vector(points[1]) then
		if (points[1]-actor.pos).Magnitude<=reach+.8 then self:hit_crate(actor,crates[1],{points[1]},kind) end
	end
	local boost = actor.perks:more("damage", Perks.STEP.damage)
	local origin = actor.pos + V(0, 0.35, 0)
	local done = {}
	for _, hit in list do
		if type(hit) ~= "table" then
			return
		end
		local target, point = self.actors[hit[1]], hit[2]
		if not target or target == actor or done[target] or not vector(point) then
			continue
		end
		done[target] = true
		local aim = (rotY(actor.yaw)*CFrame.Angles(actor.pitch,0,0)).LookVector
		-- Recheck reach, angle and cover at the closest recent server sample.
		-- No client-provided position is used as a target for the actual strike.
		local center, errorDistance = target.pos, (point-target.pos).Magnitude
		for i = #target.history, 1, -1 do
			local past = target.history[i]
			if self.time - past.at > .36 then break end
			local errorAt = (point-past.pos).Magnitude
			if errorAt < errorDistance then center,errorDistance = past.pos,errorAt end
		end
		if errorDistance < 1.6 and Arena.blade(origin,aim,center,reach,self.world) then
			local scale = Arsenal.falloff(kind, (center - origin).Magnitude, gun)
			self:damage(target, floor(gun.damage * boost * scale + 0.5), actor, actor.pos, { gun = kind })
		end
	end
end

function Match:break_crate(actor, id, crate)
	crate.hp = 0
	crate.box.off = true
	crate.back = Rules.CRATE_RESPAWN
	self:drop_skull(crate.at + V(0, 0.5, 0), 1)
	self.progress:on_crate(actor)
	self.send.all("crate", id, 0)
end

-- Суммарный урон попавших в ящик дробин.
function Match:hit_crate(actor,id,points,kind)
 local crate=self.crates[id]
 local gun=actor.specs[kind] or Arsenal.GUNS[kind]
 if not gun or not crate or crate.hp<=0 or (crate.at-actor.pos).Magnitude>MAX_RANGE then return end
 local count=0
 for _,point in points do
  if (point-crate.at).Magnitude<=crate.reach and self:clear_line(actor,point) then
   count+=1
   if count>=(gun.pellets or 1) then break end
  end
 end
 if count==0 then return end
 local amount=if kind=="railgun" and gun.trigger=="charge" then Rules.CRATE_HP else math.max(1,math.round(count*gun.damage))
 crate.hp-=amount
 if crate.hp<=0 then self:break_crate(actor,id,crate) else self.send.all("crate",id,crate.hp) end
end

local function index(value, limit: number): number
	if type(value) ~= "number" or value ~= value then
		return 1
	end
	return math.clamp(floor(value), 1, limit)
end

local REQUIRED_GADGET={impulse="impulse",rope="grapple",flash="flash",stim="stim",blink="blink",dart="dart"}
function Match:message(player, what, ...)
	local actor = self.actors[player.UserId]
	if not actor then
		return
	end
	local required=REQUIRED_GADGET[what]
	if required and actor.gadget and actor.gadget~=required then return end
	if actor.profile and not actor.profile.loaded and what~="hello" and what~="admin" then return end
	if (actor.poisonUntil or 0) > self.time and (what == "impulse" or what == "blink" or what == "dart" or what == "flash" or what == "stim" or what == "rope") then return end
	if what=="preset" then
		local mode,i,gadget,talent=...
		local p=actor.profile
		if not p.loaded or actor.deployed or not table.find({1,2,3},i) or self.time<(actor.presetAt or 0) then return end
		actor.presetAt=self.time+.2
		local key=tostring(i)
		if mode=="save" and type(gadget)=="string" and #gadget<24 then
			local mods={}
			for _,id in p.loadout do mods[id]=table.clone(p.mods[id] or {}) end
			gadget,talent=Gadgets.normalize(gadget,talent,Meta.level(p.xp))
			p.presets[key]={gear=table.clone(p.loadout),mods=mods,gadget=gadget,talent=talent}
		elseif mode=="load" and p.presets[key] then
			local entry=p.presets[key]
			if Gadgets.required(entry.talent)>Meta.level(p.xp) then return end
			for _,id in entry.gear do if not p.owned[id] then return end end
			p.loadout=table.clone(entry.gear)
			for _,id in p.loadout do
				local mods={}
				for slot,mod in (entry.mods or {})[id] or {} do
					if slot=="finish" and Mods.FINISH[mod] and Mods.unlocked(id,p.weaponXP[id] or 0,mod)
						or Mods.LIST[mod] and Mods.LIST[mod].slot==slot and Mods.fits(id,mod) and p.mods_owned[Mods.key(id,mod)] then mods[slot]=mod end
				end
				p.mods[id]=mods
			end
			p.settings=p.settings or {}
			p.settings.utility,p.settings.talent=Gadgets.normalize(entry.gadget,entry.talent)
			self.send.to(player,"ability","preset",p.settings.utility,p.settings.talent)
			self:arm(actor)
			self:look_of(actor)
		else return end
		p.dirty=true
		self:send_profile(actor)
		return
	end
	if what=="ability" then
		if self.finale or not actor.alive or not actor.deployed then return end
		local action,id=...
		local now=self.time
		local gadget=actor.gadget
		local poisoned=(actor.poisonUntil or 0)>now
		if action=="kick" and now>=(actor.kickAt or 0) then
			actor.kickAt=now+Gadgets.kick.cooldown
			actor.kickContact=now+Gadgets.kick.contact
			self.send.others(player,"kick",actor.id)
			return
		end
		if action=="reload" or action=="finish" or action=="perfect" then
			if type(id)~="string" then return end
			local spec=actor.specs[id]
			if not spec or spec.total or not actor.rounds[id] or actor.rounds[id]==0 then return end
			if action=="reload" then
				local cap=spec.mag+actor.perks:mag_extra(spec.mag_bonus)
				local duration=spec.reload
				if id=="shotgun" then
					local count=math.min(cap,actor.rounds[id])
					duration=.25+count*.5+(if count>=cap then .5 else .2)
				end
				actor.reloading={id=id,at=now,cap=cap,duration=duration/actor.perks:more("reload",Perks.STEP.reload)/(if actor.talent=="handling" then 1.06 else 1)}
				return
			end
			local reload=actor.reloading
			if not reload or reload.id~=id then return end
			local t=(now-reload.at)/reload.duration
			if action=="finish" then
				if t>=.8 or id=="shotgun" then actor.rounds[id]=0 actor.reloading=nil end
				return
			end
			if actor.talent~="perfect" or reload.tried then return end
			reload.tried=true
			if math.abs(t-.62)>Gadgets.window(reload.cap)+.06 then return end
		elseif action~="activate" or gadget~="adrenaline" or poisoned then return end
		local ability=if action=="perfect" then "perfect" else gadget
		local cd=if action=="perfect" then Gadgets.perks.perfect.cooldown else Gadgets.extra[gadget].cooldown
		actor.cooldowns=actor.cooldowns or {}
		if not freeUtility(actor) and now<(actor.cooldowns[ability] or 0) then return end
		actor.cooldowns[ability]=now+cd
		if action=="perfect" then
			actor.buffUntil=now+5
			actor.rounds[id]=0
			actor.reloading=nil
		elseif gadget=="adrenaline" then
			actor.deferUntil=now+3
			actor.debt=0
		end
		self.send.to(player,"ability",ability,id)
		return
	end
	if what == "dart" then
		local aim = ...
		if self.finale or not actor.alive or not actor.deployed or not vector(aim) or aim.Magnitude < .01
			or self.time < (actor.dartAt or 0) then return end
		actor.dartAt = self.time + (if freeUtility(actor) then .5 else Dart.cooldown)
		local origin = actor.pos + V(0,.35,0)
		if self.world:raycast(actor.pos,origin) then origin = actor.pos end
		table.insert(self.darts,{owner=actor,origin=origin,pos=origin,dir=aim.Unit,left=140})
		self.send.all("dart",actor.id,origin,aim.Unit)
		return
	end
	if what == "admin" then
		local key, enabled = ...
		if not ADMINS[player.UserId] or not actor.tools or type(key) ~= "string"
			or DEFAULT_TOOLS[key] == nil or type(enabled) ~= "boolean" then return end
		if key=="dummy" then
			if self.time<(actor.nextDummy or 0) then return end
			actor.nextDummy=self.time+.5
			self:dummy(actor,enabled)
		else actor.tools[key] = enabled end
		self.send.to(player, "admin", actor.tools)
		return
	end
	if what == "hello" then
		if ADMINS[player.UserId] then
			actor.tools = actor.tools or table.clone(DEFAULT_TOOLS)
			self.send.to(player, "admin", actor.tools)
		end
		local skulls, crates = {}, {}
		for id, skull in self.skulls do
			table.insert(skulls, { id, skull.at, skull.value })
		end
		for id, crate in self.crates do
			if crate.hp < Rules.CRATE_HP then
				table.insert(crates, { id, crate.hp })
			end
		end
		self.send.to(player,"arena",self.arena)
		Rounds.sync(self,player)
 self.send.to(player, "welcome", actor.id, self:roster(), skulls, self.bots.fire, crates, self:score_list())
		self:send_profile(actor)
		-- клиент мог начать слушать позже, чем прочиталось сохранение
		self.progress:ready(actor)
	elseif what=="vote" or what=="modeVote" then
		local index=...
		Rounds.vote(self,actor,what,index,player.UserId)
 elseif what=="impulse" then
		local aim=...
		if self.finale or not actor.deployed or not actor.alive or actor.gadget~="impulse"
			or actor.impulse or not vector(aim) or aim.Magnitude<.01 then return end
		actor.cooldowns=actor.cooldowns or {}
		if not freeUtility(actor) and self.time<(actor.cooldowns.impulse or 0) then return end
		actor.cooldowns.impulse=self.time+Impulse.cooldown
		actor.impulse=Impulse.launch(self.world,actor.pos,aim.Unit)
		self.send.all("impulse",actor.impulse.pos,actor.impulse.vel,actor.id)
 elseif what=="blink" then
  local aim=...
  if not self.finale and actor.deployed and actor.alive and vector(aim) and aim.Magnitude>.01 and not actor.orb and (freeUtility(actor) or self.time>=(actor.blinkAt or 0)) then
   local origin=Arena.throwOrigin(self.world,actor.pos,aim.Unit)
   local vel=aim.Unit*12+V(0,2.4,0)
   actor.orb={pos=origin,vel=vel,bounces=0,age=0,rest=0}
   actor.blinkAt=self.time+13.8
   self.send.all("orb",origin,vel,actor.id)
  end
 elseif what == "look" or what == "deploy" then
		local skin, gun_skin, wear,volt,gadget,talent,fx,cinematic,scene = ...
		if what=="deploy" and not actor.deployed then
			if not actor.profile.loaded then return end
			if self.finale or not Rounds.reserve(self,actor) then
				self.send.to(player,"unavailable",if self.finale then "Next match starting soon" elseif self.mode==4 then "1V1 is full. Try again next match." else "2V2 is full. A slot opens when a player leaves.")
				return
			end
			actor.gadget,actor.talent=Gadgets.normalize(gadget,talent,Meta.level(actor.profile.xp))
		end
		if what=="deploy" then
			actor.volt=volt==true
			actor.fx=if type(fx)=="number" and fx%1==0 and fx>=0 and fx<=8 then fx else 0
			actor.cinematic=cinematic~=false
			actor.victoryScene=VictoryCatalog.valid(scene)
		end
		skin = index(skin, #Skins.CHARACTERS)
		-- чужой скин без покупки не надеть
		actor.skin = if Profiles.has_skin(actor.profile, "character", skin) then skin else 1
		local paints={}
		for _,id in Arsenal.ORDER do
			local chosen=Skins.selected(id,gun_skin)
			if chosen~=1 and Profiles.has_skin(actor.profile,"weapon",chosen) then paints[id]=chosen end
		end
		actor.gun_skin=paints
		actor.wear = Skins.valid_wear(actor.profile.skins, actor.skin, wear)
		self:look_of(actor)
		if what == "deploy" and not actor.deployed then
			self:spawn(actor)
			if self.mode==2 or self.mode==4 then Rounds.sync(self) end
		end
	elseif what == "leave" then
		Rounds.leave(self,actor)
		actor.deployed, actor.alive, actor.run = false, false, 0

	elseif what == "buy_skin" then
		local kind, i = ...
		local profile = actor.profile
		if (kind == "character" or kind == "weapon") and type(i) == "number" and i == floor(i) and profile.loaded then
			local price = Skins.price(kind, i)
			local entry=kind=="weapon" and Skins.signature.byId[i]
   if price>0 and price<math.huge and price<=profile.skulls and (not entry or profile.owned[entry.gun]) and not profile.skins[Skins.key(kind,i)] then
				profile.skulls -= price
				profile.skins[Skins.key(kind, i)] = true
				profile.dirty = true
				self.profiles:save(player.UserId, profile)
			end
		end
		self:send_profile(actor)
	elseif what == "open_case" then
		self:open_case(actor, ...)
		self:send_profile(actor)
	elseif what == "equip" then
		local slot, id = ...
		local profile = actor.profile
		if Arsenal.fits(slot, id) and profile.owned[id] then
			-- то же оружие в другой ячейке: ячейки меняются местами
			if slot < 3 and profile.loadout[3 - slot] == id then
				profile.loadout[3 - slot] = profile.loadout[slot]
			end
			profile.loadout[slot] = id
			profile.dirty = true
			if not actor.deployed then
				self:arm(actor)
				self:look_of(actor)
			end
		end
		self:send_profile(actor)
	elseif what == "settings" then
		local data = ...
		local profile = actor.profile
		if profile.loaded then
			profile.settings = Config.clean(data)
			if Gadgets.required(profile.settings.talent)>Meta.level(profile.xp) then profile.settings.talent="none" end
			profile.dirty = true
		end
	elseif what == "mod_equip" then
		self:mods_message(actor, what, ...)
	elseif what == "shot" then
		self:shot(actor, ...)
	elseif what == "launch" then
		self:launch(actor, ...)
	elseif what == "impact" then
		self:impact(actor, ...)
	elseif what == "melee" then
		self:melee(actor, ...)
	elseif what == "perk" then
		local pick = ...
		if actor.alive and type(pick) == "number" then
			local id = actor.perks:pick(pick)
			if id then
				self:limits(actor)
				-- усиление подлечивает, но не восстанавливает всё разом
				if id == "hp" then
					actor.hp = min(actor.hp + Perks.PICK_HEAL, actor.max_hp)
				elseif id == "shield" then
					actor.shield = min(actor.shield + Perks.PICK_HEAL, actor.max_shield)
				elseif id == "potion" then
					actor.shield = min(actor.shield + Perks.POTION_SHIELD, actor.max_shield)
				end
				self:perk_state(actor, id)
				self:vitals(actor)
			end
		end
	elseif what == "drink" then
		if actor.alive and actor.potions > 0 and actor.shield < actor.max_shield then
			actor.potions -= 1
			actor.shield = min(actor.shield + Rules.POTION_SHIELD, actor.max_shield)
			self:vitals(actor)
		end
	elseif what == "rope" then
		local anchor = ...
		if not anchor then
			self.send.others(actor.player,"rope",actor.id,false)
			return
		end
		local grip=Gadgets.grapple
		if not actor.alive or not actor.deployed or not vector(anchor)
			or (anchor-actor.pos).Magnitude>grip.range+5 then return end
		actor.cooldowns=actor.cooldowns or {}
		if not freeUtility(actor) then
			if self.time < (actor.cooldowns.grapple or 0) then return end
			actor.cooldowns.grapple = self.time + grip.cooldown
		end
		self.send.others(actor.player,"rope",actor.id,anchor)
	elseif what == "flash" then
		-- гранату у себя считает каждый; сервер проверяет, откуда и как часто кидают
		local origin, velocity = ...
		if typeof(origin) == "Vector3" and typeof(velocity) == "Vector3" and actor.alive and actor.deployed
			and (origin - actor.pos).Magnitude <= 6 and velocity.Magnitude <= 30
			and (freeUtility(actor) or self.time - (actor.flash_at or -100) >= 15) then
			actor.flash_at = self.time
			self.send.others(actor.player, "flash", origin, velocity,actor.id)
		end
	elseif what == "stim" then
		-- чтобы остальные увидели фиолетовый шлейф
		if actor.alive and actor.deployed and (freeUtility(actor) or self.time - (actor.stim_at or -100) >= 15) then
			actor.stim_at = self.time
			self.send.others(actor.player, "stim", actor.id)
		end
	elseif what == "claim_daily" or what == "code" then
		self.progress:message(actor, what, ...)
	elseif what == "bots_fire" then
		local on = ...
		local players = 0
		for _, other in self.actors do
			if other.kind == "player" then
				players += 1
			end
		end
		-- при нескольких игроках ботов переключает только хозяин проекта
		if players == 1 or player.UserId == game.CreatorId then
			self.bots.fire = on == true
			self.send.all("bots", self.bots.fire)
		else
			self.send.to(player, "bots", self.bots.fire)
		end
	end
end

-- Мастерская: купить обвес на ствол или поставить/снять купленный (mod = nil снимает)
function Match:mods_message(actor, what: string, gun, a, b)
	local profile = actor.profile
	if not Arsenal.valid(gun) then
		return
	end
	if not profile.loaded or not profile.owned[gun] then return end
	if a == "finish" then
		if b ~= nil and (not Mods.FINISH[b] or not Mods.unlocked(gun,profile.weaponXP[gun] or 0,b)) then return end
		local equipped = table.clone(profile.mods[gun] or {})
		equipped.finish = b
		profile.mods[gun], profile.dirty = equipped, true
	else
		local slot, mod = a, b
		local known = false
		for _, entry in Mods.SLOTS do
			known = known or entry.id == slot
		end
		if not known or (mod ~= nil and not (type(mod) == "string" and Mods.fits(gun, mod) and Mods.LIST[mod].slot == slot
			and profile.mods_owned[Mods.key(gun, mod)])) then
			self:send_profile(actor)
			return
		end
		local equipped = table.clone(profile.mods[gun] or {})
		equipped[slot] = mod
		profile.mods[gun] = equipped
		profile.dirty = true
	end
	if not actor.deployed then
		self:arm(actor)
		self:look_of(actor)
	end
	self:send_profile(actor)
end

-- Положение игрока. Слишком быстрые прыжки по карте не принимаются
function Match:state(player, pos, yaw, pitch, model_yaw, flags, slot, lean)
	local actor = self.actors[player.UserId]
	if not actor or not actor.alive then
		return
	end
	if typeof(pos) ~= "Vector3" or pos ~= pos or pos.Magnitude > 2000 then
		return
	end
	for _, value in { yaw, pitch, model_yaw, flags, slot, lean } do
		if type(value) ~= "number" or value ~= value or math.abs(value) > 1e6 then
			return
		end
	end
	local elapsed = self.time - actor.state_at
	if (pos - actor.pos).Magnitude > MAX_SPEED * max(elapsed, 0.05) + 3 and elapsed < 1.5 then
		return
	end
	actor.state_at = self.time
	actor.pos, actor.yaw, actor.pitch, actor.model_yaw = pos, yaw, math.clamp(pitch, -1.5, 1.5), model_yaw
	actor.flags, actor.slot, actor.lean = bit32.band(floor(flags), Net.DEAD - 1 + Net.MANTLE + Net.FLIP + Net.ROLL), index(slot, 5), math.clamp(lean, -1, 1)
	table.insert(actor.history, { at = self.time, pos = pos })
	if (actor.poisonUntil or 0) > self.time then
		actor.flags = bit32.band(actor.flags,bit32.bnot(Net.SPRINT))
	end
	while #actor.history > 40 or (actor.history[1] and self.time - actor.history[1].at > HISTORY) do
		table.remove(actor.history, 1)
	end
end

-- Шаг сервера ---------------------------------------------------------------

function Match:kickImpact(actor)
	local dir=rotY(actor.yaw).LookVector
	local best,dist,which=nil,Gadgets.meleeReach(actor.talent,Gadgets.kick.reach),nil
	for i,crate in self.crates do
		local d=crate.at-actor.pos
		if crate.hp>0 and d.Magnitude<dist and d.Unit:Dot(dir)>Gadgets.kick.crateDot then
			local hit=self.world:raycast(actor.pos,crate.at)
			if not hit or hit.box==crate.box then best,dist,which=crate,d.Magnitude,i end
		end
	end
	if best then
		self:break_crate(actor,which,best)
	else
		local target
		for _,other in self.actors do
			local d=other.pos-actor.pos
			if actor~=other and not Rounds.allies(actor,other) and other.alive and d.Magnitude<dist and d.Unit:Dot(dir)>Gadgets.kick.enemyDot and self:clear_line(actor,other.pos) then
				target,dist=other,d.Magnitude
			end
		end
		if target then self:damage(target,Gadgets.kick.damage,actor,actor.pos,{gun="kick"}) end
	end
end

function Match:step_players(delta: number)
	for _, actor in self.actors do
		if actor.anchor and not actor.alive and not self.finale then
			actor.dead_left-=delta
			if actor.dead_left<=0 then
				actor.alive,actor.pos,actor.hp,actor.shield=true,actor.anchor,Rules.MAX_HP,Rules.MAX_SHIELD
				actor.history,actor.damageLog={},{}
			end
		end
		if actor.kind ~= "player" or not actor.deployed then
			continue
		end
		if not actor.alive then
			actor.dead_left -= delta
			if actor.dead_left <= 0 and not self.finale then
				self:spawn(actor)
			end
			continue
		end
		if actor.kickContact and self.time>=actor.kickContact then
			actor.kickContact=nil
			if not self.finale then self:kickImpact(actor) end
		end
		if (actor.debt or 0)>0 and self.time>=actor.deferUntil then
			local debt=actor.debt
			actor.debt=0
			local src=actor.debtSource
			actor.debtSource=nil
			self:damage(actor,debt,if src and self.actors[src.id]==src then src else nil,nil,{gun="adrenaline"})
			if not actor.alive then continue end
		end
		actor.safe = max(actor.safe - delta, 0)
		actor.calm += delta
		-- щит минигана восстанавливается, когда по нему перестали бить
		if (actor.guard or 0) < Rules.GUARD_HP then
			actor.guard_wait = (actor.guard_wait or 0) - delta
			if actor.guard_wait <= 0 then
				local before = actor.guard or 0
				actor.guard = min(before + Rules.GUARD_REGEN * delta, Rules.GUARD_HP)
				if floor(before / 10) ~= floor(actor.guard / 10) then
					self.send.to(actor.player, "guard", actor.guard)
				end
			end
		end
		local haste = actor.perks:more("firerate", Perks.STEP.firerate) * (if self.time<(actor.buffUntil or 0) then 1.15 else 1)
		for _, id in actor.loadout do
			local gun = actor.specs[id] or Arsenal.GUNS[id]
			actor.tokens[id] = min((actor.tokens[id] or 0) + delta * haste * 1.15 / gun.delay, gun.burst)
		end
		if actor.potions < Rules.POTION_MAX then
			actor.potion_timer += delta
			if actor.potion_timer >= Rules.POTION_REGEN then
				actor.potion_timer = 0
				actor.potions += 1
			end
		else
			actor.potion_timer = 0
		end
		local regen = actor.perks:stack("regen")
		if regen > 0 and actor.calm > 3 and actor.hp < actor.max_hp then
			actor.regen += Perks.REGEN * regen * delta
			local points = floor(actor.regen)
			if points > 0 then
				actor.regen -= points
				actor.hp = min(actor.hp + points, actor.max_hp)
				self:vitals(actor)
			end
		end
	end
end

function Match:step_skulls(delta: number)
	if self.finale then
		return
	end
	for id, skull in self.skulls do
		skull.age += delta
		if skull.age > SKULL_LIFE * (if skull.value > 1 then 2 else 1) then
			self.skulls[id] = nil
			self.send.all("skull_gone", id)
			continue
		end
		if skull.age <= SKULL_DELAY then
			continue
		end
		for _, actor in self.actors do
			if actor.kind ~= "player" or not actor.alive then
				continue
			end
			local target = actor.pos + V(0, 0.1, 0)
			if (target - skull.pos).Magnitude < SKULL_MAGNET and self.world:raycast(skull.pos, target) == nil then
				self.skulls[id] = nil
				actor.perks:add_skull(skull.value)
				self.send.all("skull_taken", id, actor.id, skull.value)
				self:perk_state(actor)
				self.progress:on_skull(actor)
				break
			end
		end
	end
end

function Match:step_crates(delta: number)
	for id, crate in self.crates do
		if crate.hp <= 0 then
			crate.back -= delta
			if crate.back <= 0 then
				crate.hp = Rules.CRATE_HP
				crate.box.off = false
				self.send.all("crate", id, crate.hp)
			end
		end
	end
end

-- Счёт: у кого сколько киллов
function Match:score_list()
	local out = {}
	for _, actor in self.actors do
		if actor.kind == "player" and actor.deployed then
			table.insert(out, { actor.id, actor.kills, actor.deaths, floor(actor.hold or 0), actor.team })
		end
	end
	table.sort(out, function(a, b)
		if self.mode==3 and a[4]~=b[4] then return a[4]>b[4] end
		if self.mode==2 and a[5]~=b[5] then
			local first=if self.teamScore[2]>self.teamScore[1] then 2 else 1
			return a[5]==first
		end
		return a[2] > b[2] or (a[2] == b[2] and a[1] < b[1])
	end)
	return out
end

function Match:step_scores(delta: number)
	self.scores_left -= delta
	if self.scores_left > 0 then
		return
	end
	self.scores_left = SCORES
	local list = self:score_list()
	local parts = {}
	for _, row in list do
		table.insert(parts, row[1] .. ":" .. row[2] .. ":" .. row[3] .. ":" .. row[4])
	end
	local signature = table.concat(parts, ",")
	if signature ~= self.scores then
		self.scores = signature
		self.send.all("scores", list)
	end
end

function Match:snapshot()
	local list = {}
	for _, actor in self.actors do
		if actor.deployed then
			table.insert(list, {
				id = actor.id, pos = actor.pos, yaw = actor.yaw, pitch = actor.pitch, model_yaw = actor.model_yaw,
				flags = actor.flags + (if actor.alive then 0 else Net.DEAD) + (if actor.safe > 0 then Net.SAFE else 0),
				run = if actor.alive then actor.run else 0,
				slot = actor.slot, lean = actor.lean, hp = actor.hp, shield = actor.shield,
				max_hp = actor.max_hp, max_shield = actor.max_shield, guard = actor.guard,
			})
		end
	end
	for first = 1, #list, Net.PER_PACKET do
		self.send.fast(Net.pack(list, first, min(first + Net.PER_PACKET - 1, #list), self.time))
	end
end

function Match:stepImpulse(owner,dt)
	local g=owner.impulse
	g.rest+=dt
	while g.rest>=Impulse.step do
		g.rest-=Impulse.step
		if not Impulse.advance(self.world,g) then continue end
		owner.impulse=nil
		if g.expired then return end
		for _,target in self.actors do
			if Rounds.allies(owner,target) or not target.deployed or not target.alive then continue end
			local force=Impulse.push(self.world,g.pos,target.pos)
			if not force then continue end
			if target.kind=="player" then
				self.send.to(target.player,"impulsePush",force)
			elseif target.kind=="bot" then
				target.launchBody={pos=target.pos,vel=force,on_floor=false,radius=.4,height=1.9,start=target.pos,time=0}
			end
		end
		break
	end
end

function Match:worldStep(dt)
 if self.finale then return end
 for _,a in self.actors do
  if a.impulse then self:stepImpulse(a,dt) end
  local g=a.orb
  if not g then continue end
  if not a.alive or not a.deployed then a.orb=nil continue end
  g.rest+=dt g.age+=dt
  while g.rest>=1/60 do
   g.rest-=1/60
   local normal=Arena.advance(self.world,g)
   if normal or g.age>8 then
    a.orb=nil
    local dst=Arena.resolve(self.world,g,normal,a.pos,function(point)
     for _,other in self.actors do
      if other~=a and other.deployed and other.alive and (other.pos-point).Magnitude<.88 then return false end
     end
     return true
    end)
    if dst then
     local from=a.pos
     a.pos=dst a.history={} a.state_at=self.time
     self.send.all("blink",a.id,from,dst)
    else
     -- No walkable geometry in reach. Never put the player into a solid.
     a.blinkAt=self.time
     self.send.to(a.player,"blinkRefund")
    end
    break
   end
  end
 end
	for i=#self.darts,1,-1 do
		local dart = self.darts[i]
		local owner = dart.owner
		local target,done = Dart.advance(self.world,dart,self.actors,dt,Net.SLIDE+Net.CROUCH)
		if done or self.actors[owner.id] ~= owner then
			table.remove(self.darts,i)
			local struck = nil
			if target and self.actors[owner.id] == owner and self:damage(target,Dart.damage,owner,dart.origin,{gun="dart"}) then
				struck = target.id
				if target.alive and target.player then
					target.poisonUntil = self.time+Dart.poison
					target.orb = nil
					self.send.others(target.player,"rope",target.id,false)
					self.send.to(target.player,"poison",Dart.poison)
				end
			end
			self.send.all("dartEnd",owner.id,dart.pos,struck)
		end
	end
end
function Match:step(delta: number)
 self:worldStep(delta)
	self.time += delta
	self:stepPacks()
	Rounds.step(self,delta)
	if self.finale then
		self.finale.left -= delta
		if self.finale.left <= 0 then
			local f=self.finale
			if not f.votes then
				Rounds.ballot(self)
			else
				Rounds.resolve(self)
				self:new_match()
			end
		end
	end
	self:step_players(delta)
	if self.mode~=4 then self.bots:step(delta) end
	self:step_skulls(delta)
	self:step_crates(delta)
	self:step_scores(delta)
	self.progress:step(delta)
	self.snapshot_left -= delta
	if self.snapshot_left <= 0 then
		self.snapshot_left = max(self.snapshot_left + SNAPSHOT, 0)
		self:snapshot()
	end
end

return Match
