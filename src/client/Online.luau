local Impulse=require(script.Parent.Impulse)
local Arena=require(script.Parent.Arena)
local Dart = require(script.Parent.Dart)
local Fx=require(script.Parent.Fx)
-- Связь с сервером: что отправляем о себе и что делаем с тем, что пришло
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Config)
local Gadgets = require(script.Parent.GadgetRules)
local Skins = require(script.Parent.Skins)

local folder = ReplicatedStorage:WaitForChild("SkullDM")
local Rules = require(script.Parent.Rules)
local Arsenal = require(script.Parent.Arsenal)
local Net = require(folder:WaitForChild("Net"))
local event = folder:WaitForChild("Event")
local fast = folder:WaitForChild("Fast")

local SEND = 1 / 30

local Online = {}
Online.__index = Online

-- ctx: player, weapon, others, skulls, hud
local function fingerprint(data): string
	local names = {}
	for name in data do
		table.insert(names, name)
	end
	table.sort(names)
	local out = {}
	for _, name in names do
		local value = data[name]
		table.insert(out, name .. "=" .. (if type(value) == "table" then fingerprint(value) else tostring(value)))
	end
	return table.concat(out, ";")
end

function Online:on_admin(options)
	local player = self.ctx.player
	player.admin = options
	if not self.panel then
		self.panel = require(script.Parent.Admin).new(player, function(key, enabled)
			event:FireServer("admin", key, enabled)
		end, function(kind, finished)
			if not self.menu then return false end
			if kind=="stop" then
				if self.ctx.finale.demo then self.ctx.finale:stop() end
				return true
			end
			return self.menu:startDemo(kind,finished)
		end)
	end
	self.panel(options)
end

function Online.new(ctx)
	local self = setmetatable({
		ctx = ctx, me = 0, deployed = false, waiting = false, send_left = 0, names = {}, menu = nil, scores = {},
		meta = nil, meta_at = 0, levels = {}, top = {},
		profile = { skulls = 0, owned = { rifle = true, shotgun = true, launcher = true }, loadout = table.clone(Arsenal.DEFAULT_LOADOUT),
			persistent = false, loaded = false,
			mods_owned = {}, mods = {}, skins = {}, pity = 0 },
	}, Online)
	event.OnClientEvent:Connect(function(what, ...)
		local handler = self["on_" .. what]
		if handler then
			handler(self, ...)
		end
	end)
	fast.OnClientEvent:Connect(function(data)
		local list, time = Net.unpack(data)
		for _, entry in list do
			if entry.id == self.me then ctx.player.model:set_spree(entry.spree) end
		end
		ctx.others:snapshot(list, time)
	end)
	ctx.player.on_pick = function(i)
		event:FireServer("perk", i)
	end
	ctx.weapon.on_shot = function(kind, points, hits, crates, body, origin)
		if self.deployed then
			event:FireServer("shot", kind, points, hits, crates, body, origin)
		end
	end
	ctx.projectiles.isLive = function() return self.deployed end
	ctx.weapon.on_launch = function(kind, pid, origin, velocity)
		if self.deployed then
			event:FireServer("launch", kind, pid, origin, velocity)
		end
	end
	ctx.weapon.on_impact = function(pid, point, target, zone, crate)
		if self.deployed then
			event:FireServer("impact", pid, point, target, zone, crate)
		end
	end
	ctx.weapon.on_melee = function(kind, list, points, crates)
		if self.deployed then
			event:FireServer("melee", kind, list, points, crates)
		end
	end
	ctx.weapon.on_drink = function()
		event:FireServer("drink")
	end
	ctx.player.utility.on_rope = function(anchor)
		if self.deployed then
			event:FireServer("rope", anchor or false)
		end
	end
	ctx.player.utility.onDart = function(info)
		local vector = info.point-info.origin
		if vector.Magnitude < .01 then return end
		if self.deployed then
			event:FireServer("dart",vector.Unit)
		elseif ctx.player.rangeHud then
			local distance = math.min(140,vector.Magnitude)
			local point = info.origin+vector.Unit*distance
			self:on_dart(self.me,info.origin,vector.Unit)
			task.delay(distance/Dart.speed,function()
				if not ctx.player.rangeHud then return end
				self:on_dartEnd(self.me,point)
				if info.target and info.target.dummy and info.distance<=140 then
					ctx.weapon:hit(info.target,Dart.damage,false,point,false)
				end
			end)
		end
	end
	ctx.player.utility.onImpulse=function(look)
		if self.deployed then
			event:FireServer("impulse",look)
		elseif ctx.player.rangeHud then
			local g=Impulse.launch(ctx.player.world,ctx.player.body.pos,look)
			ctx.player.utility.flightOrb=ctx.flash:throwImpulse(g.pos,g.vel,ctx.player)
		end
	end
	ctx.player.utility.onBlink=function(look)
  if self.deployed then event:FireServer("blink",look)
  elseif ctx.player.rangeHud then ctx.player.utility.flightOrb=ctx.flash:throw(Arena.throwOrigin(ctx.player.world,ctx.player.body.pos,look),look*12+Vector3.new(0,2.4,0),true,ctx.player) end
 end
 ctx.player.utility.on_throw = function(origin, velocity)
		if self.deployed then
			event:FireServer("flash", origin, velocity)
		end
	end
	ctx.player.utility.on_stim = function()
		if self.deployed then
			event:FireServer("stim")
		end
	end
	ctx.player.utility.request=function(action,id)
		if self.deployed then
			event:FireServer("ability",action,id)
		elseif ctx.player.rangeHud then
			local gadget=Config.rangeGadget or Config.values.utility
			if action=="kick" then
				local p=ctx.player
				local start=p.model.kickStart
				task.delay(Gadgets.kick.contact,function()
					if not p.rangeHud or p.dead or p.model.kickStart~=start then return end
					local origin=p.body.pos
					local facing=CFrame.Angles(0,p.yaw,0).LookVector
					local nearest=Gadgets.meleeReach(Gadgets.perk(Config),Gadgets.kick.reach)
					local target
					for _,dummy in ctx.others.training or {} do
						local d=dummy.pos-origin
						if dummy.hp>0 and d.Magnitude<nearest and d.Unit:Dot(facing)>Gadgets.kick.enemyDot
							and not p.world:raycast(origin,dummy.pos) then
							target,nearest=dummy,d.Magnitude
						end
					end
					if target then
						local amount=math.min(target.hp,Gadgets.kick.damage)
						target:take_damage(amount)
						p.rangeHud:damageNumber(target.id,target.pos,0,amount,false)
						if target.hp==0 then p.rangeHud:kill_confirm("Training dummy",false) end
					end
				end)
			elseif action=="activate" and Gadgets.extra[gadget] then self:on_ability(gadget)
			elseif action=="perfect" and Gadgets.perk(Config)=="perfect" then self:on_ability("perfect",id)
			elseif action=="chain" and Gadgets.perk(Config)=="chain" then self:on_ability("chain",id) end
		end
	end
	event:FireServer("hello")
	return self
end

-- Сколько людей на сервере
function Online:count(): number
	local n = 1
	for _, actor in self.ctx.others.list do
		if actor.kind == "player" then
			n += 1
		end
	end
	return n
end

function Online:deploy()
	if self.waiting then
		return
	end
	Arena.show(self.ctx.player.world,self.arena or Arena.BLOOM)
 self.deployed, self.waiting = true, true
	event:FireServer("deploy", Config.values.skin, Skins.equipped(), Skins.wear(),Config.values.volt,Config.values.utility,Config.values.talent,Config.values.killFx,Config.values.cinematic,Config.values.victoryScene)
end

function Online:leave()
	Arena.show(self.ctx.player.world,Arena.BLOOM)
 self.deployed, self.waiting = false, false
	event:FireServer("leave")
end

function Online:look()
	event:FireServer("look", Config.values.skin, Skins.equipped(), Skins.wear())
end

function Online:open_case(amount: number, request: number, collection: string?)
	event:FireServer("open_case", amount, request, collection)
end

function Online:on_case_result(ok, index, rarity, refund, effect, drops, request)
	if self.menu then
		self.menu:case_result(ok, index, rarity, refund, effect, drops, request)
	end
end

function Online:buy_skin(kind: string, index: number)
	event:FireServer("buy_skin", kind, index)
end

function Online:equip(slot: number, id: string)
	event:FireServer("equip", slot, id)
end

-- mod = nil снимает обвес с этого места
function Online:mod_equip(gun: string, slot: string, mod: string?)
	event:FireServer("mod_equip", gun, slot, mod)
end

function Online:bots_fire()
	event:FireServer("bots_fire", Config.values.bots_fire)
end

function Online:claim_daily()
	event:FireServer("claim_daily")
end

function Online:code(text: string)
	event:FireServer("code", text)
end

-- Прогрессия: опыт, задания, награды
function Online:on_meta(data)
	self.meta, self.meta_at = data, os.clock()
	if self.menu then
		self.menu:meta_changed()
	end
end

function Online:on_gain(amount: number, label: string)
	self.ctx.hud:gain(amount, label)
end

function Online:on_levelup(level: number, skulls: number, given)
	self.ctx.hud:levelup(level, skulls, given)
	if self.menu then
		self.menu:levelup(level, skulls, given)
	end
end

function Online:on_toast(text: string, kind: string)
	self.ctx.hud:toast(text, kind)
	if self.menu then
		self.menu:toast(text)
	end
end

function Online:on_top(list)
	self.top = list
	if self.menu then
		self.menu:top_changed()
	end
end

function Online:on_level(id: number, level: number)
	self.levels[id] = level
end

function Online:on_code(ok: boolean, message: string)
	if self.menu then
		self.menu:code_result(ok, message)
	end
end

-- Раз в кадр: рассказываем серверу, где мы и в какой позе
-- Настройки и скины уезжают на сервер, когда что-то поменялось
function Online:saveOptions()
	Config.settingsChanged=true
	self.sync_left=0
	self:sync_settings(0)
end

function Online:sync_settings(delta: number)
	if not Config.settingsChanged then return end
	self.sync_left = (self.sync_left or .25) - delta
	if not self.settings_ready or self.sync_left > 0 then
		return
	end
	Config.settingsChanged=false
	self.sync_left = nil
	local data = Config.export()
	local mark = fingerprint(data)
	if mark ~= self.settings_sent then
		self.settings_sent = mark
		event:FireServer("settings", data)
	end
end

local Objective=require(script.Parent.Objective)
function Online:step(delta: number)
	Objective.update(self)
	for id,dart in self.darts or {} do
		local from = dart.pos
		local _,done = Dart.advance(self.ctx.player.world,dart,{},delta,0)
		Fx.streak(from,dart.pos,Color3.new(.63,1,.03),.033,.065)
		if done then self.darts[id] = nil end
	end
	self:sync_settings(delta)
	local player, weapon = self.ctx.player, self.ctx.weapon
	self.send_left -= delta
	if not self.deployed or self.waiting or player.dead or self.send_left > 0 then
		return
	end
	self.send_left = math.max(self.send_left + SEND, 0)
	local flags = if player.mantle then Net.MANTLE else 0
	if player.model.trick == "flip" then flags += Net.FLIP end
	if player.model.trick == "roll" then flags += Net.ROLL end
	if player.sliding then
		flags += Net.SLIDE
	end
	if player.crouching then
		flags += Net.CROUCH
	end
	if not player.body.on_floor then
		flags += Net.AIR
	end
	if player.wall.blend > 0.3 then
		flags += Net.WALL
		if player.wall.side > 0 then
			flags += Net.WALL_RIGHT
		end
	end
	if player.sprinting then
		flags += Net.SPRINT
	end
	if weapon.engaged then
		flags += Net.ENGAGED
	end
	if weapon.reload_left > 0 then
		flags += Net.RELOAD
	end
	if weapon:guarding() then
		flags += Net.GUARD
	end
	fast:FireServer(player.body.pos, player.yaw, player.pitch, player.model_yaw, flags, weapon.slot, player.lean_x)
end

-- Сообщения сервера ----------------------------------------------------------

function Online:on_welcome(id: number, roster, skulls, bots_fire: boolean, crates, scores)
	self.me = id
	Config.values.bots_fire = bots_fire
	self.ctx.others:set_me(id)
	for _, info in roster do
		self:on_join(info, true)
	end
	for _, skull in skulls do
		self.ctx.skulls:drop(skull[1], skull[2], skull[3])
	end
	for _, crate in crates or {} do
		self.ctx.crates:set(crate[1], crate[2], true)
	end
	self.scores = scores or {}
end

-- Банк черепов, купленное и лодаут
function Online:on_profile(skulls: number, owned, loadout, persistent: boolean, loaded: boolean, mods_owned, mods, settings, skins, pity, weaponXP,presets)
	-- сохранённые настройки и скины берём один раз, при заходе; потом главный тот, кто играет
	local initializing=loaded and not self.settings_ready
	local profile = self.profile
	table.clear(profile.skins)
	for _, key in skins or {} do
		profile.skins[key] = true
	end
	profile.pity = pity or 0
	profile.weaponXP = weaponXP or {}
	profile.presets=presets or {}
	profile.mods = mods or {}
	table.clear(profile.mods_owned)
	for _, key in mods_owned or {} do
		profile.mods_owned[key] = true
	end
	if profile.loaded and loaded and self.deployed and skulls > profile.skulls then
		self.ctx.hud:credit(skulls - profile.skulls)
	end
	profile.skulls, profile.loadout, profile.persistent, profile.loaded = skulls, loadout, persistent, loaded
	table.clear(profile.owned)
	for _, id in owned do
		profile.owned[id] = true
	end
	if initializing then
		self.settings_ready=true
		if settings then
			Config.import(settings)
			if self.menu then self.menu:settings_loaded() end
		end
		self.settings_sent=fingerprint(Config.export())
		if not persistent then self:on_toast("Session only • saving unavailable","info") end
	end
	if self.menu then
		self.menu:profile_changed()
	end
end

-- чужая граната: дальше она летит у нас точно так же
function Online:on_dart(id,origin,dir)
	local other = self.ctx.others.actors[id]
	if other then other.dartTime = .09 end
	self.darts = self.darts or {}
	self.darts[id] = {pos=origin,dir=dir,left=140}
end

function Online:on_dartEnd(id,point,victim)
	if self.darts then self.darts[id] = nil end
	Fx.flash(point,.19,Color3.new(.54,1,.05),.16)
	if victim and id == self.me then
		local target = self.ctx.others.actors[victim]
		if target then target.blink = 0 end
		local w = self.ctx.weapon
		w.hit_time,w.hit_head,w.hit_shield = .23,false,false
	end
end

function Online:on_poison(duration)
	local p = self.ctx.player
	if p.dead then return end
	local flash = p.utility.flashed
	p.utility:cancel()
	p.utility.flashed = flash
	p.utility.poisonUntil = os.clock()+duration
	p.sprinting = false
end

function Online:on_orb(origin,velocity,id)
	local orb = self.ctx.flash:throw(origin,velocity,true)
	if id == self.me then self.ctx.player.utility.flightOrb = orb end
end
function Online:on_impulse(origin,velocity,id)
	local g=self.ctx.flash:throwImpulse(origin,velocity)
	if id==self.me then self.ctx.player.utility.flightOrb=g end
end

function Online:on_impulsePush(force)
	if self.deployed then Impulse.apply(self.ctx.player,force) end
end

function Online:on_blinkRefund()
	local utility = self.ctx.player.utility
	utility.flightOrb = nil
	utility.cooldown = 0
end
function Online:on_blink(id,from,dst)
 if id==self.me and self.deployed then
  local p=self.ctx.player
  p.utility:cancel()
  if p.sliding then p:end_slide() end
  if p.wall.riding then p.wall:release() end
  p.body.pos=dst p.body.vel=Vector3.zero p.body.on_floor=false
 end
 for _,at in {from,dst} do Fx.lightning(at,Color3.fromRGB(59,201,255),3) end
end
function Online:on_damageNumber(id, pos, shield, health, head)
	self.ctx.hud:damageNumber(id, pos, shield, health, head)
end

function Online:on_arena(id)
 if self.deployed and self.ctx.finale.demo then self.ctx.finale:stop() end
 local changed=self.arena~=id
 self.arena=id
 if changed and self.menu and self.menu.state=="main" and self.menu.page=="" then self.menu:rebuild() end
 if self.deployed then Arena.show(self.ctx.player.world,id) end
 if self.menu then self.menu:closeVote() end
end
function Online:on_unavailable(reason)
	self.deployed,self.waiting=false,false
	Arena.show(self.ctx.player.world,Arena.BLOOM)
	if self.menu then
		self.menu.deploying=false
		self.menu:rebuild()
		self.menu:toast(reason)
	end
end

function Online:on_mode(data)
	local old=self.mode
	self.mode,self.round=data.id,data
	local teams={}
	for _,row in data.teams do teams[row[1]]=row[2] end
	self.teams=teams
	self.ctx.others.teams=teams
	if old~=data.id and self.menu and self.menu.state=="main" and self.menu.page=="" then self.menu:rebuild() end
end

function Online:on_ballot(count,left,modes,playing,auto)
 if not self.deployed or not self.menu then return end
 if self.ctx.finale.active then self.ctx.finale:stop() end
 self.menu:voteMap(count,left,function(i,mode) event:FireServer(if mode then "modeVote" else "vote",i) end,modes,playing,auto)
end
function Online:on_flash(origin: Vector3, velocity: Vector3,owner)
	if self.teams and self.teams[owner] and self.teams[owner]==self.teams[self.me] then return end
	self.ctx.flash:throw(origin, velocity)
end

function Online:on_stim(id: number)
	self.ctx.others:stim(id)
end

function Online:on_rope(id: number, anchor)
	self.ctx.others:rope(id, anchor or nil)
end

function Online:on_crate(id: number, hp: number)
	self.ctx.crates:set(id, hp)
end

function Online:on_scores(list)
	self.scores = list
end

function Online:on_spree(message)
	self.ctx.hud:say(message)
	self.ctx.hud:feed(message, true)
end

function Online:on_feed(text: string)
	self.ctx.hud:feed(text)
end

function Online:on_join(info, quiet: boolean?)
	self.names[info.id] = info.name
	self.levels[info.id] = info.level or 1
	if info.id == self.me then
		return
	end
	self.ctx.others:add(info)
	if not quiet and info.kind == "player" then
		self.ctx.hud:feed(info.name .. " joined")
	end
end

function Online:on_quit(id: number)
	if self.names[id] then
		self.ctx.hud:feed(self.names[id] .. " left")
		self.names[id] = nil
	end
	self.ctx.others:remove(id)
end

function Online:on_look(id: number, skin: number, gun_skin, loadout, mods, wear,talent)
	self.ctx.others:look(id, skin, gun_skin, loadout, mods, wear,talent)
end

function Online:preset(mode,i)
	event:FireServer("preset",mode,i,Config.values.utility,Config.values.talent)
end
function Online:on_kick(id)
	local actor=self.ctx.others.actors[id]
	if actor then actor.model.kickStart=os.clock() end
end
function Online:on_ability(kind,id,talent)
	local p,w=self.ctx.player,self.ctx.weapon
	local u=p.utility
	if kind=="preset" then
		Config.values.utility,Config.values.talent=Gadgets.normalize(id,talent)
		Config.settingsChanged=true
		self.menu.pickGadget,self.menu.pickPerk=nil,nil
		return
	end
	if p.dead or (not self.deployed and not p.rangeHud) then return end
	local now=os.clock()
	local spec=Gadgets.extra[kind]
	if spec and spec.cooldown>0 then u.total=spec.cooldown u.cooldown=spec.cooldown end
	if kind=="perfect" or kind=="chain" then
		local item=id and w.items[id]
		if item and w.specs[id] then
			if w.item==item then w:stop_reload() end
			if w.specs[id].total and not p.rangeHud then
				local n=math.min(item.reserve,item.mag_size-item.ammo)
				item.ammo+=n item.reserve-=n
			else item.ammo=item.mag_size end
		end
		if kind=="chain" then
			u.chainUntil=now+3
		else
			u.buffUntil=now+5
			u.perfectReady=now+Gadgets.perks.perfect.cooldown
		end

	elseif kind=="adrenaline" then u.effectUntil=now+3
	elseif kind=="cleared" then u.effectUntil=nil end
end

function Online:on_spawn(pos: Vector3, yaw: number, loadout, mods,cd,gadget,perfectCD,perk)
	if not self.deployed then
		return
	end
	if self.ctx.finale then
		self.ctx.finale:stop()
	end
	if loadout then
		self.ctx.weapon:set_loadout(loadout, mods or {})
	end
	local first = self.waiting
	self.waiting = false
	if first then
		self.menu:spawned(pos, yaw)
	else
		self.ctx.player:respawn(pos, yaw)
	end
	local u=self.ctx.player.utility
	self.ctx.player.killCam=nil
	if gadget then Config.values.utility,Config.values.talent=Gadgets.normalize(gadget,perk or Config.values.talent) end
	u.perfectReady=os.clock()+(perfectCD or 0)
	if cd and cd>0 then
		u.cooldown=cd
		u.total=math.max(cd,require(script.Parent.Utility).info().cooldown)
	end
end

-- щит минигана: прочность считает сервер
function Online:on_guard(value: number)
	local player, weapon = self.ctx.player, self.ctx.weapon
	if value <= 0 and player.guard > 0 then
		weapon:guard_broke()
	end
	player.guard = value
end

function Online:on_vitals(hp: number, shield: number, reason: string?)
	local player = self.ctx.player
	if player.dead then
		return
	end
	player.hp, player.shield = hp, shield
	if reason == "kill" or reason == "kill_part" then
		player:on_kill(reason == "kill_part")
	end
end

function Online:on_crack()
	self.ctx.weapon.crack = .42
end

function Online:on_hurt(hp: number, shield: number, from: Vector3?, broke: boolean, hp_hit: boolean)
	if self.deployed then
		self.ctx.player:hurt_by(hp, shield, from, broke, hp_hit)
	end
end

function Online:on_perks(levels, total: number, pending: number, offer, taken: string?, charge: number?)
	self.ctx.player:set_perks(levels, total, pending, offer, taken, charge)
end

function Online:on_skull(id: number, at: Vector3, value: number?)
	self.ctx.skulls:drop(id, at, value)
end

function Online:on_skull_gone(id: number)
	self.ctx.skulls:remove(id)
end

function Online:on_skull_taken(id: number, by: number, value: number?)
	local player, others = self.ctx.player, self.ctx.others
	if by == self.me then
		self.ctx.skulls:take(id, function()
			return if player.dead then nil else player.body.pos
		end, function()
			player:loot_skull(value)
		end)
	else
		self.ctx.skulls:take(id, function()
			return others:position(by)
		end)
	end
end

function Online:on_style(tags)
	self.ctx.hud.style={at=os.clock(),tags=tags}
end
function Online:on_recap(meters,dealt,hp,k,d,a)
	self.recap={meters=meters,dealt=dealt,hp=hp,k=k,d=d,a=a}
end
function Online:on_death(victim: number, attacker: number, _at, _from, gun: string?, head: boolean?,volt,skin,effect,practice)
 local paint=Skins.GUNS[skin]
 local finishers=require(script.Parent.Finishers)
 local actor=self.ctx.others.actors[victim]
 local center=_at
 if victim==self.me then
  local player=self.ctx.player
  center=finishers.center(player.model,player:model_world(),_at)
 elseif actor and actor.present and not actor.dead then
  center=finishers.center(actor.model,actor.root,_at)
 end
 if effect and effect>0 then finishers.world(center,effect)
 elseif paint and paint.effect then
  require(script.Parent.EliminationFx)(paint.effect,center,attacker==self.me)
 elseif volt then finishers.world(center,"volt") end
 local names = self.names
	if names[attacker] and names[victim] then
		self.ctx.hud:kill_line(names[attacker], names[victim], gun, head == true, attacker == self.me, victim == self.me,
			self.levels[attacker], self.levels[victim])
	end
	if attacker == self.me and victim ~= self.me then
		self.ctx.weapon:confirmed_kill(_at, gun)
		self.ctx.hud:kill_confirm(names[victim] or "enemy", head == true)
		if not practice then self.ctx.player:collect_skull(1) end
	end
	if victim == self.me then
		if self.ctx.finale.demo then self.ctx.finale:stop() end
		local player = self.ctx.player
		player.killCam={recap=if attacker~=0 then self.recap else nil,id=attacker,name=names[attacker] or "Arena",gun=gun,untilAt=os.clock()+2}
		self.recap=nil
		if not player.dead and self.deployed then
			player.hp, player.shield = 0, 0
			player:die()
		end
	else
		self.ctx.others:die(victim)
	end
end

-- Кто-то набрал тридцать. Тем, кто в матче, крутится катсцена; в хабе только строчка
function Online:on_finale(id: number, name: string, skin: number, wear,podium,cinematic,arena,scene)
	local finale = self.ctx.finale
	if not finale then
		return
	end
	if not self.deployed or self.waiting then
		self.ctx.hud:feed(`{name} won the match`)
		return
	end
	if finale.demo then finale:stop() end
	if self.menu then
		self.menu:interrupt()
	end
	self.ctx.projectiles:clear()
	local world=self.ctx.player.world
 if cinematic~=false then Arena.show(world,arena) end
 local team=podium and podium[1] and podium[1].team
 local mine=if team then self.teams[self.me]==team else id==self.me
 finale:start(name,mine,skin,wear,podium,cinematic,world.rooms[arena],scene)
end

function Online:on_new_match()
	self.ctx.hud.goalUntil = nil
	if self.deployed and not self.waiting then self.ctx.hud:start_round() end
	if self.ctx.finale and not self.ctx.finale.preview then
		self.ctx.finale:stop()
	end
	self.scores = {}
	table.clear(self.ctx.hud.lines)
	table.clear(self.ctx.hud.kills)
end

function Online:on_bots(on: boolean)
	if Config.values.bots_fire ~= on then
		Config.values.bots_fire = on
	end
	self.ctx.hud:say(if on then "Bots shoot" else "Bots hold fire")
end

function Online:on_shot(id: number, kind: string, points)
	self.ctx.others:fire(id, kind, points)
end

-- чужой снаряд: летит у нас точно так же, но урон и взрыв решает сервер
function Online:on_launch(id: number, kind: string, pid: number, origin: Vector3, velocity: Vector3)
	self.ctx.projectiles:fire(kind, origin, velocity, id, pid)
	self.ctx.others:launch(id, kind)
end

function Online:on_pack(id,kind,pid,origin,velocity,plan,started)
	if not self.deployed then return end
	local age = workspace:GetServerTimeNow()-started
	self.ctx.projectiles:confirmPack(id,kind,pid,origin,velocity,plan,age,id==self.me)
	if id~=self.me then self.ctx.others:launch(id,kind) end
end

function Online:on_boom(id: number, pid: number, kind: string, point: Vector3, hit: boolean)
	if Arsenal.GUNS[kind].fuse and not self.deployed then return end
	self.ctx.projectiles:boom(id, pid, kind, point, hit, id==self.me and Arsenal.GUNS[kind].fuse~=nil)
end

function Online:on_melee(id: number, kind: string)
	self.ctx.others:swing(id, kind)
end

-- взрывная волна
function Online:on_push(velocity: Vector3)
	if self.deployed then
		self.ctx.player:push(velocity)
	end
end

return Online
