-- Кейс скинов: из него падает целый набор, иногда с аньюжной шапкой этого набора.
-- Кубик бросает сервер, клиент берёт отсюда шансы для экрана и соседей для ленты
local Skins = require(script.Parent.Skins)
local Wardrobe = require(script.Parent.Wardrobe)

local C = Color3.new

local Cases = {}

Cases.NAME = "SKIN CASE"
Cases.titles={sweat="SWEAT CASE",arcade="ARCADE CASE"}
Cases.PRICE = 25
Cases.BATCH = 50 -- предел одного сетевого сообщения, большие заказы идут частями
-- шанс в процентах, что набор придёт со своей шапкой с эффектом
Cases.UNUSUAL = 10
-- сколько кейсов подряд может быть без аньюжки, считая тот, что точно её даст
Cases.PITY = 20
-- что возвращается, если такое уже есть
Cases.REFUND = { set = 10, unusual = 25 }

-- редкость набора: название, цвет, шанс в процентах
Cases.ODDS = {
	{ id = "rare", title = "RARE", color = C(0.27, 0.55, 1.0), chance = 65 },
	{ id = "epic", title = "EPIC", color = C(0.97, 0.27, 0.47), chance = 28 },
	{ id = "legendary", title = "LEGENDARY", color = C(1.0, 0.7, 0.12), chance = 7 },
}

local EXTRA = {
	basic = { id = "basic", title = "BASIC", color = C(0.45, 0.48, 0.55) },
	reward = { id = "reward", title = "REWARD", color = C(0.3, 0.85, 0.55) },
	unusual = { id = "unusual", title = "UNUSUAL", color = C(0.69, 0.4, 0.98) },
}

-- насколько часто выпадает эффект внутри аньюжек
local GRADE = { normal = 3, rare = 2, legendary = 1 }

function Cases.style(rarity: string)
	for _, entry in Cases.ODDS do
		if entry.id == rarity then
			return entry
		end
	end
	return EXTRA[rarity] or EXTRA.basic
end

-- номера наборов этой редкости
function Cases.pool(rarity: string, collection: string?): { number }
	local out = {}
	for i, look in Skins.CHARACTERS do
		if look.case == rarity and look.collection == collection then
			table.insert(out, i)
		end
	end
	return out
end

local function effect_of(rng: Random): string
	local total = 0
	for _, fx in Wardrobe.ITEMS.effect do
		if fx.id ~= "none" then
			total += GRADE[fx.grade or "normal"]
		end
	end
	local roll = rng:NextNumber() * total
	local last
	for _, fx in Wardrobe.ITEMS.effect do
		if fx.id ~= "none" then
			last = fx.id
			roll -= GRADE[fx.grade or "normal"]
			if roll < 0 then
				break
			end
		end
	end
	return last
end

-- Один бросок без гарантии: номер набора, его редкость и эффект, если повезло
function Cases.pick(rng: Random, collection: string?): (number, string, string?)
	local roll = rng:NextNumber() * 100
	local rarity = Cases.ODDS[1].id
	for _, entry in Cases.ODDS do
		rarity = entry.id
		roll -= entry.chance
		if roll < 0 then
			break
		end
	end
	local pool = Cases.pool(rarity,collection)
	local index = pool[math.min(math.floor(rng:NextNumber() * #pool) + 1, #pool)]
	local effect = if rng:NextNumber() * 100 < Cases.UNUSUAL then effect_of(rng) else nil
	return index, rarity, effect
end

-- Открытие кейса. dry: сколько до этого открыли подряд без аньюжки.
-- Возвращает набор, редкость, эффект и новый счётчик
function Cases.roll(rng: Random, dry: number, collection: string?): (number, string, string?, number)
	local index, rarity, effect = Cases.pick(rng,collection)
	if not effect and dry >= Cases.PITY - 1 then
		effect = effect_of(rng)
	end
	return index, rarity, effect, if effect then 0 else dry + 1
end

return Cases
