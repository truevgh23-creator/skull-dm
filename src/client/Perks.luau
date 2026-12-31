-- Прокачка за черепа: что можно взять и что уже взято
local Mathx = require(script.Parent.Mathx)
local Rules = require(script.Parent.Rules)

local Perks = {}
Perks.__index = Perks

Perks.KEEP_AFTER_DEATH = false

-- Повторное усиление даёт меньше первого: второе 60%, третье 40% от шага
local STACK = { 1, 1.6, 2.0 }
-- сколько черепов стоит следующее усиление: чем больше уже набрано, тем дороже
local PER_PRICE = 3

-- шаги усилений: эти же числа читают сервер, оружие и движение
Perks.STEP = {
	speed = 0.08, spring = 0.10, slide = 0.12, wall = 0.35, accuracy = 0.25, recoil = 0.22,
	firerate = 0.12, damage = 0.12, reload = 0.15,
}
Perks.HP_STEP, Perks.SHIELD_STEP = 15, 15
Perks.POTION_SHIELD, Perks.POTION_SLOW = 25, 0.06
Perks.PICK_HEAL = 40
Perks.DAMAGE_HP = 0.08
Perks.REGEN = 3

-- id, название, что даёт, редкость, сколько раз можно взять
Perks.LIST = {
	{ "speed", "Quick Feet", { "Run and sprint", "8% faster" }, "common", 3 },
	{ "jump", "Extra Jump", { "One more air jump", "and stamina bar +1" }, "epic", 2 },
	{ "spring", "Springs", { "Jumps are", "higher" }, "legendary", 2 },
	{ "slide", "Rocket Slide", { "Slide is", "12% faster" }, "epic", 2 },
	{ "wall", "Sticky Hand", { "Wall ride is", "longer and faster" }, "uncommon", 2 },
	{ "accuracy", "Tight Spread", { "Spread and jitter", "25% lower" }, "legendary", 2 },
	{ "recoil", "Iron Arms", { "22% less", "recoil" }, "legendary", 2 },
	{ "firerate", "Rapid Fire", { "You shoot", "12% faster" }, "epic", 3 },
	{ "damage", "Mean Bullets", { "Damage +12%", "Downside: HP -8%" }, "killtacular", 3 },
	{ "reload", "Quick Fingers", { "Reload is", "15% faster" }, "epic", 2 },
	{ "mag", "Big Mag", { "Bigger magazines", "not for one-shot guns" }, "uncommon", 3 },
	{ "shield", "Body Armor", { "Max shield +15", "restores 40 now" }, "epic", 3 },
	{ "hp", "Bull Health", { "Max HP +15", "heals 40 now" }, "uncommon", 3 },
	{ "regen", "Regeneration", { "+3 HP per second", "while not hit" }, "common", 2 },
	{ "potion", "Chug", { "+25 shield, fast chug", "Downside: run -6%" }, "killtacular", 1 },
}

Perks.RARITY = {
	common = { name = "COMMON", weight = 40, color = Color3.new(0.72, 0.75, 0.8) },
	uncommon = { name = "UNCOMMON", weight = 30, color = Color3.new(0.3, 0.9, 0.35) },
	epic = { name = "EPIC", weight = 18, color = Color3.new(0.72, 0.38, 1.0) },
	legendary = { name = "LEGENDARY", weight = 9, color = Color3.new(1.0, 0.7, 0.1) },
	killtacular = { name = "KILLTACULAR", weight = 3, color = Color3.new(1.0, 0.07, 0.05) },
}
local ORDER = { "common", "uncommon", "epic", "legendary", "killtacular" }

function Perks.new()
	return setmetatable({ levels = {}, total = 0, pending = 0, offer = {}, charge = 0 }, Perks)
end

function Perks.info(id: string)
	for _, entry in Perks.LIST do
		if entry[1] == id then
			return entry
		end
	end
	return nil
end

function Perks.color(id: string): Color3
	return Perks.RARITY[Perks.info(id)[4]].color
end

function Perks:level(id: string): number
	return self.levels[id] or 0
end

-- сколько шагов на деле дают взятые усиления (с убыванием)
function Perks:stack(id: string): number
	return STACK[math.min(self:level(id), #STACK)] or 0
end

function Perks:more(id: string, step: number): number
	return 1 + step * self:stack(id)
end

function Perks:less(id: string, part: number): number
	return (1 - part) ^ self:stack(id)
end

-- большие магазины: прибавка тоже убывает
function Perks:mag_extra(bonus: number): number
	return math.floor(bonus * self:stack("mag") + 0.5)
end

-- что даст карточка сейчас: у повторной прибавка меньше
function Perks:lines(id: string)
	local entry = Perks.info(id)
	local level = self:level(id)
	if level == 0 then
		return entry[3]
	end
	local gain = (STACK[level + 1] or STACK[#STACK]) - (STACK[level] or 0)
	local function pct(step: number): number
		return math.floor(step * gain * 100 + 0.5)
	end
	if id == "speed" then
		return { "Run and sprint", `+{pct(Perks.STEP.speed)}% more` }
	elseif id == "spring" then
		return { "Jumps are", "a bit higher still" }
	elseif id == "slide" then
		return { "Slide is", `+{pct(Perks.STEP.slide)}% more` }
	elseif id == "accuracy" then
		return { "Spread and jitter", "lower again" }
	elseif id == "recoil" then
		return { "Recoil", "lower again" }
	elseif id == "firerate" then
		return { "You shoot", `+{pct(Perks.STEP.firerate)}% faster` }
	elseif id == "damage" then
		return { `Damage +{pct(Perks.STEP.damage)}%`, `Downside: HP -{pct(Perks.DAMAGE_HP)}%` }
	elseif id == "reload" then
		return { "Reload is", `+{pct(Perks.STEP.reload)}% faster` }
	elseif id == "shield" then
		return { `Max shield +{math.floor(Perks.SHIELD_STEP * gain + 0.5)}`, `restores {Perks.PICK_HEAL} now` }
	elseif id == "hp" then
		return { `Max HP +{math.floor(Perks.HP_STEP * gain + 0.5)}`, `heals {Perks.PICK_HEAL} now` }
	elseif id == "regen" then
		return { `+{math.floor(Perks.REGEN * gain * 10 + 0.5) / 10} HP per second`, "while not hit" }
	end
	return entry[3]
end

-- сколько черепов нужно на следующее усиление
function Perks:cost(): number
	local taken = self.pending
	for _, level in self.levels do
		taken += level
	end
	return 1 + taken // PER_PRICE
end

function Perks:add_skull(count: number?)
	self.total += count or 1
	self.charge += count or 1
	while self.charge >= self:cost() do
		self.charge -= self:cost()
		self.pending += 1
	end
	if self.pending > 0 and #self.offer == 0 then
		self:roll()
	end
end

function Perks:pick(index: number): string?
	if self.pending <= 0 or index > #self.offer then
		return nil
	end
	local id = self.offer[index]
	self.levels[id] = self:level(id) + 1
	self.pending -= 1
	self.offer = {}
	if self.pending > 0 then
		self:roll()
	end
	return id
end

function Perks:reset()
	self.levels = {}
	self.total = 0
	self.pending = 0
	self.offer = {}
	self.charge = 0
end

function Perks:max_hp(): number
	local base = Rules.MAX_HP + Perks.HP_STEP * self:stack("hp")
	return math.floor(base * self:more("damage", -Perks.DAMAGE_HP) + 0.5)
end

function Perks:max_shield(): number
	return math.floor(Rules.MAX_SHIELD + Perks.SHIELD_STEP * self:stack("shield") + Perks.POTION_SHIELD * self:level("potion") + 0.5)
end

-- Три разные карточки: сначала по весам тянется редкость, потом усиление из неё
function Perks:roll()
	local free = {}
	for _, entry in Perks.LIST do
		if self:level(entry[1]) < entry[5] then
			free[entry[4]] = free[entry[4]] or {}
			table.insert(free[entry[4]], entry[1])
		end
	end
	local offer = {}
	while #offer < 3 and next(free) do
		local total = 0
		for _, rarity in ORDER do
			if free[rarity] then
				total += Perks.RARITY[rarity].weight
			end
		end
		local ticket = Mathx.randi_range(0, total - 1)
		for _, rarity in ORDER do
			if free[rarity] then
				ticket -= Perks.RARITY[rarity].weight
				if ticket < 0 then
					local at = Mathx.randi_range(1, #free[rarity])
					table.insert(offer, free[rarity][at])
					table.remove(free[rarity], at)
					if #free[rarity] == 0 then
						free[rarity] = nil
					end
					break
				end
			end
		end
	end
	self.offer = offer
end

return Perks
