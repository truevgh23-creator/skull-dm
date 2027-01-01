-- Гардероб по слотам, как в Bad Business. Скин из магазина это набор вещей (Skins),
-- а здесь сами вещи: из чего они сделаны и что на ком будет
local Costumes = require(script.Parent.Costumes)

local C = Color3.new

local Wardrobe = {}

Wardrobe.SLOTS = {
	{ id = "head", title = "Head" },
	{ id = "face", title = "Face" },
	{ id = "top", title = "Top" },
	{ id = "back", title = "Backpiece" },
	{ id = "hands", title = "Gloves" },
	{ id = "legs", title = "Legs" },
	{ id = "shoes", title = "Shoes" },
	{ id = "effect", title = "Unusual" },
}

local ITEMS = {}
local BY_ID = {}

local function add(slot: string, id: string, name: string, data)
	data = data or {}
	data.slot, data.id, data.name = slot, id, name
	data.build = data.build or (Costumes[slot] and Costumes[slot][data.art or id])
	ITEMS[slot] = ITEMS[slot] or {}
	BY_ID[slot] = BY_ID[slot] or {}
	table.insert(ITEMS[slot], data)
	BY_ID[slot][id] = data
end

-- Наборы ------------------------------------------------------------------
-- У каждого набора свои части: ключ набора это id вещи в каждом слоте.
-- hat: головной убор, на нём бывают аньюжки; он прячет волосы, open оставляет
-- (рога, наушники, венец). Базовые вещи агента свободны, остальное только из своего набора

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

add("head", "hair", "Agent Hair", { free = true })
add("face", "shades", "Shades", { free = true, glasses = true, swatch = C(0.05, 0.05, 0.06) })
add("face", "bare", "Bare Face", { free = true, swatch = C(0.89, 0.69, 0.53) })
add("top", "suit", "Agent Suit", { free = true, suit = true, jacket = C(0.15, 0.17, 0.23), sleeve = C(0.19, 0.21, 0.28),
	shirt = C(0.92, 0.93, 0.95), tie = C(0.55, 0.07, 0.11) })
add("back", "none", "Nothing", { free = true })
local bareHands = C(0.89, 0.69, 0.53)
add("hands", "bare", "Bare Hands", { free = true, swatch = bareHands, hands = bareHands })
add("legs", "suit", "Agent Trousers", { free = true, pants = C(0.12, 0.13, 0.17) })
add("shoes", "brown", "Agent Shoes", { free = true, shoe = C(0.29, 0.24, 0.21) })

-- part: { head = { имя, поля }, ... }. top: куртка, рукава, пояс; штаны и обувь цветом
local function kit(id: string, parts)
	for _, slot in { "head", "face", "top", "back", "hands", "legs", "shoes" } do
		local part = parts[slot]
		local data = part[2] or {}
		if slot == "head" then
			data.hat = true
		elseif slot == "top" then
			-- манжеты в цвет рукава, галстука и лацканов нет
			data.shirt, data.tie = data.sleeve, data.jacket
			data.belt = data.belt or data.jacket
		end
		add(slot, id, part[1], data)
	end
end

kit("ninja", {
	head = { "Ninja Hood", { covers = true, swatch = rgb(30, 36, 66) } },
	face = { "Ninja Mask", { skin = rgb(18, 22, 36), swatch = rgb(24, 29, 52) } },
	top = { "Ninja Gi", { jacket = rgb(22, 27, 48), sleeve = rgb(30, 36, 62), belt = rgb(217, 15, 20) } },
	back = { "Giant Shuriken", { swatch = rgb(128, 138, 153) } },
	hands = { "Ninja Gloves", { hands = rgb(16, 18, 30) } },
	legs = { "Ninja Wraps", { pants = rgb(24, 29, 52) } },
	shoes = { "Tabi Boots", { shoe = rgb(16, 18, 30) } },
})
kit("juggernaut", {
	head = { "Blast Helmet", { covers = true, swatch = rgb(84, 94, 56) } },
	face = { "Amber Visor", { swatch = rgb(255, 128, 26) } },
	top = { "Bomb Suit", { jacket = rgb(70, 78, 48), sleeve = rgb(84, 94, 56), belt = rgb(255, 194, 13) } },
	back = { "Ammo Backpack", { swatch = rgb(46, 51, 33) } },
	hands = { "Padded Gloves", { hands = rgb(40, 44, 30) } },
	legs = { "Blast Plates", { pants = rgb(62, 69, 42) } },
	shoes = { "Steel Boots", { shoe = rgb(40, 40, 36) } },
})
kit("synth", {
	head = { "DJ Headphones", { open = true, covers = true, hair = rgb(40, 214, 255), swatch = rgb(26, 242, 255) } },
	face = { "Neon Visor", { swatch = rgb(255, 31, 168) } },
	top = { "Sunset Jacket", { jacket = rgb(36, 15, 61), sleeve = rgb(54, 22, 90), belt = rgb(26, 242, 255) } },
	back = { "Boombox", { swatch = rgb(54, 22, 90) } },
	hands = { "Neon Gloves", { hands = rgb(224, 230, 245) } },
	legs = { "Laser Pants", { pants = rgb(22, 12, 40) } },
	shoes = { "Light-Up Kicks", { shoe = rgb(36, 15, 61) } },
})
kit("reaper", require(script.Parent.Operators).reaper.parts)
kit("dino", {
	head = { "Dino Head", { covers = true, swatch = rgb(69, 168, 59) } },
	face = { "Rosy Cheeks", { swatch = rgb(255, 122, 115) } },
	top = { "Dino Body", { jacket = rgb(69, 168, 59), sleeve = rgb(69, 168, 59) } },
	back = { "Dino Tail", { swatch = rgb(255, 140, 20) } },
	hands = { "Dino Paws", { hands = rgb(50, 134, 44) } },
	legs = { "Dino Legs", { pants = rgb(62, 152, 54) } },
	shoes = { "Claw Feet", { shoe = rgb(50, 134, 44) } },
})
kit("cowboy", {
	head = { "Cowboy Hat", { hair = rgb(71, 41, 20), swatch = rgb(107, 66, 33) } },
	face = { "Bandit Bandana", { swatch = rgb(168, 18, 18) } },
	top = { "Poncho", { jacket = rgb(168, 140, 104), sleeve = rgb(196, 168, 126), belt = rgb(92, 51, 23) } },
	back = { "Bounty Coffin", { swatch = rgb(77, 43, 20) } },
	hands = { "Leather Gloves", { hands = rgb(92, 51, 23) } },
	legs = { "Chaps", { pants = rgb(46, 66, 112) } },
	shoes = { "Spur Boots", { shoe = rgb(66, 36, 15) } },
})
kit("samurai", {
	head = { "Kabuto", { covers = true, swatch = rgb(168, 10, 13) } },
	face = { "Oni Mask", { skin = rgb(26, 17, 19), swatch = rgb(150, 10, 13) } },
	top = { "Do Armor", { jacket = rgb(36, 28, 34), sleeve = rgb(46, 36, 43), belt = rgb(242, 186, 51) } },
	back = { "War Banner", { swatch = rgb(242, 244, 250) } },
	hands = { "Lacquer Gauntlets", { hands = rgb(110, 8, 10) } },
	legs = { "Armor Skirt", { pants = rgb(36, 28, 34) } },
	shoes = { "War Sandals", { shoe = rgb(18, 14, 13) } },
})
kit("demon", {
	head = { "Demon Horns", { lift = .27, covers = true, hair = rgb(14, 8, 10), swatch = rgb(158, 19, 13) } },
	face = { "Demon Face", { skin = rgb(168, 22, 20), swatch = rgb(168, 22, 20) } },
	top = { "Lava Chest", { jacket = rgb(128, 14, 14), sleeve = rgb(150, 18, 16), belt = rgb(23, 15, 18) } },
	back = { "Demon Wings", { swatch = rgb(84, 8, 13) } },
	hands = { "Demon Claws", { hands = rgb(30, 18, 20) } },
	legs = { "Hellfire Legs", { pants = rgb(58, 10, 14) } },
	shoes = { "Hooves", { shoe = rgb(23, 15, 18) } },
})
kit("yeti", {
	head = { "Yeti Hood", { covers = true, swatch = rgb(237, 242, 255) } },
	face = { "Yeti Face", { skin = rgb(107, 153, 209), swatch = rgb(107, 153, 209) } },
	top = { "Yeti Fur", { jacket = rgb(226, 232, 250), sleeve = rgb(237, 242, 255) } },
	back = { "Ice Crystals", { swatch = rgb(115, 209, 255) } },
	hands = { "Yeti Fists", { hands = rgb(84, 124, 184) } },
	legs = { "Shaggy Legs", { pants = rgb(214, 222, 244) } },
	shoes = { "Big Feet", { shoe = rgb(226, 232, 250) } },
})
kit("cyborg", {
	head = { "Cyber Skull", { covers = true, swatch = rgb(163, 173, 189) } },
	face = { "Red Optic", { swatch = rgb(255, 26, 18) } },
	top = { "Core Chassis", { jacket = rgb(46, 51, 63), sleeve = rgb(58, 64, 78), belt = rgb(163, 173, 189) } },
	back = { "Thrusters", { swatch = rgb(38, 242, 255) } },
	hands = { "Steel Hands", { hands = rgb(163, 173, 189) } },
	legs = { "Piston Legs", { pants = rgb(40, 44, 55) } },
	shoes = { "Mag Boots", { shoe = rgb(52, 57, 70) } },
})
kit("shark", {
	head = { "Shark Head", { covers = true, swatch = rgb(76, 128, 178) } },
	face = { "Beady Eyes", { swatch = rgb(5, 5, 8) } },
	top = { "Shark Body", { jacket = rgb(76, 128, 178), sleeve = rgb(76, 128, 178) } },
	back = { "Shark Tail", { swatch = rgb(51, 87, 128) } },
	hands = { "Flipper Gloves", { hands = rgb(51, 87, 128) } },
	legs = { "Shark Legs", { pants = rgb(66, 112, 158) } },
	shoes = { "Flippers", { shoe = rgb(51, 87, 128) } },
})
kit("seraph", {
	head = { "Golden Laurel", { open = true, covers = true, lift = 0.06, hair = rgb(245, 209, 115), swatch = rgb(242, 186, 51) } },
	face = { "Holy Eyes", { swatch = rgb(115, 230, 255) } },
	top = { "Seraph Plate", { jacket = rgb(242, 240, 230), sleeve = rgb(250, 248, 240), belt = rgb(242, 186, 51) } },
	back = { "Seraph Wings", { swatch = rgb(255, 224, 128) } },
	hands = { "Golden Touch", { hands = rgb(242, 196, 70) } },
	legs = { "Holy Robe", { pants = rgb(214, 208, 190) } },
	shoes = { "Winged Sandals", { shoe = rgb(242, 196, 70) } },
})
kit("astronaut", {
	head = { "Space Helmet", { covers = true, lift = 0.12, swatch = rgb(230, 232, 240) } },
	face = { "Calm Eyes", { swatch = rgb(31, 76, 128) } },
	top = { "Space Suit", { jacket = rgb(226, 230, 238), sleeve = rgb(240, 242, 247), belt = rgb(140, 148, 163) } },
	back = { "Jetpack", { swatch = rgb(140, 148, 163) } },
	hands = { "Space Gloves", { hands = rgb(235, 115, 20) } },
	legs = { "Space Pants", { pants = rgb(212, 217, 227) } },
	shoes = { "Moon Boots", { shoe = rgb(143, 150, 166) } },
})
kit("king", {
	head = { "Skull Crown", { covers = true, lift = 0.14, swatch = rgb(242, 186, 51) } },
	face = { "King Skull", { skin = rgb(20, 15, 19), swatch = rgb(237, 230, 204) } },
	top = { "Royal Bones", { jacket = rgb(40, 20, 54), sleeve = rgb(51, 24, 66), belt = rgb(242, 186, 51) } },
	back = { "Skull Cape", { swatch = rgb(128, 5, 15) } },
	hands = { "King Gloves", { hands = rgb(28, 23, 28) } },
	legs = { "Royal Skirt", { pants = rgb(26, 13, 36) } },
	shoes = { "Gilded Boots", { shoe = rgb(26, 19, 10) } },
})

-- наградные: уровнем и входами подряд
kit("phantom", {
	head = { "Phantom Hood", { covers = true, reward = true, swatch = rgb(184, 76, 255) } },
	face = { "Phantom Eyes", { skin = rgb(14, 6, 26), swatch = rgb(184, 76, 255) } },
	top = { "Phantom Hoodie", { jacket = rgb(38, 18, 69), sleeve = rgb(51, 23, 89) } },
	back = { "Wisp Cloak", { swatch = rgb(120, 50, 180) } },
	hands = { "Phantom Gloves", { hands = rgb(20, 13, 31) } },
	legs = { "Phantom Joggers", { pants = rgb(18, 13, 28) } },
	shoes = { "Violet Kicks", { shoe = rgb(38, 18, 69) } },
})
kit("hunter", {
	head = { "Beast Skull", { covers = true, reward = true, swatch = rgb(237, 230, 204) } },
	face = { "War Paint", { swatch = rgb(178, 18, 13) } },
	top = { "Bone Armor", { jacket = rgb(48, 38, 33), sleeve = rgb(61, 48, 41), belt = rgb(237, 230, 204) } },
	back = { "Hunter Pelt", { swatch = rgb(84, 56, 36) } },
	hands = { "Bone Hands", { hands = rgb(212, 201, 173) } },
	legs = { "Hide Leggings", { pants = rgb(33, 26, 23) } },
	shoes = { "Fang Boots", { shoe = rgb(61, 41, 28) } },
})
kit("gold", {
	head = { "Golden Hood", { covers = true, reward = true, lift = 0.05, swatch = rgb(255, 217, 89) } },
	face = { "Gold Skull", { skin = rgb(20, 15, 10), swatch = rgb(242, 186, 51) } },
	top = { "Gold Plate", { jacket = rgb(28, 22, 12), sleeve = rgb(40, 31, 16), belt = rgb(242, 186, 51) } },
	back = { "Blade Halo", { swatch = rgb(242, 186, 51) } },
	hands = { "Gold Gauntlets", { hands = rgb(230, 168, 41) } },
	legs = { "Gold Greaves", { pants = rgb(23, 18, 10) } },
	shoes = { "Royal Boots", { shoe = rgb(26, 19, 10) } },
})

-- Unusual-эффекты над головой (HeadFx). Первые семь приходят с наборами, все падают из кейсов.
for _, set in require(script.Parent.Sweat) do kit(set.id,set.parts) end
for _, set in require(script.Parent.Arcade) do kit(set.id,set.parts) end

-- grade: как часто выпадает внутри unusual
local function effect(id, name, color, grade)
	add("effect", id, name, { fx = id, swatch = color, grade = grade })
end
add("effect", "none", "No Effect", { free = true })
effect("flames", "Burning Flames", C(1.0, 0.45, 0.05), "normal")
effect("blizzard", "Blizzard", C(0.82, 0.9, 1.0), "normal")
effect("storm", "Stormy Storm", C(0.3, 0.65, 1.0), "normal")
effect("money", "Make It Rain", C(0.3, 0.72, 0.36), "normal")
effect("halo", "Golden Halo", C(1.0, 0.82, 0.2), "normal")
effect("planets", "Orbiting Planets", C(0.95, 0.55, 0.2), "normal")
effect("skulls", "Circling Skulls", C(1.0, 0.09, 0.06), "normal")
effect("sakura", "Sakura Wind", C(1.0, 0.65, 0.8), "normal")
effect("hearts", "Lovesick", C(1.0, 0.25, 0.45), "normal")
effect("glitch", "Glitch", C(0.2, 1.0, 0.4), "normal")
effect("spirits", "Restless Spirits", C(0.75, 0.95, 1.0), "normal")
effect("fireworks", "Fireworks", C(1.0, 0.8, 0.3), "rare")
effect("emerald", "Emerald Inferno", C(0.2, 1.0, 0.3), "rare")
effect("vortex", "Void Vortex", C(0.6, 0.2, 1.0), "legendary")
effect("pulse","Pulse Trace",C(.16,1,.84),"rare")
effect("singularity","Singularity",C(1,.16,.28),"legendary")
effect("aurora", "Aurora Crown", C(0.2, 1.0, 0.85), "legendary")

Wardrobe.ITEMS = ITEMS

function Wardrobe.item(slot: string, id: string)
	local list = BY_ID[slot]
	return list and list[id]
end

function Wardrobe.key(slot: string, id: string): string
	return `i:{slot}:{id}`
end

-- Аньюжка: шапка и эффект одной вещью, как в TF2. Причёски и наградные капюшоны ими не бывают
function Wardrobe.can_unusual(id: string): boolean
	local item = Wardrobe.item("head", id)
	return item ~= nil and item.hat == true and not item.reward
end

function Wardrobe.unusual_key(hat: string, effect: string): string
	return `u:{hat}:{effect}`
end

function Wardrobe.parse_unusual(key: string): (string?, string?)
	local hat, effect = string.match(key, "^u:(%a+):(%a+)$")
	if hat and effect ~= "none" and Wardrobe.can_unusual(hat) and Wardrobe.item("effect", effect) then
		return hat, effect
	end
	return nil, nil
end

-- ключ из сохранения обратно в слот и вещь
function Wardrobe.parse(key: string): (string?, string?)
	local slot, id = string.match(key, "^i:(%a+):(%a+)$")
	if slot and Wardrobe.item(slot, id) then
		return slot, id
	end
	return nil, nil
end

-- Что выходит, если надеть перечисленное: цвета базовых блоков, что построить сверху и эффект.
-- outfit: { head = id, ... }, чего нет или не нашлось, берётся у Агента
function Wardrobe.compose(outfit)
	local look = { pieces = {} }
	for _, slot in Wardrobe.SLOTS do
		local item = Wardrobe.item(slot.id, outfit[slot.id] or "") or ITEMS[slot.id][1]
		look[slot.id] = item
		if item.build then
			table.insert(look.pieces, item)
		end
	end
	local body, head, face = look.top, look.head, look.face
	look.jacket, look.sleeve, look.shirt, look.tie = body.jacket, body.sleeve, body.shirt, body.tie
	look.suit, look.belt = body.suit == true, body.belt
	look.pants, look.shoe = look.legs.pants, look.shoes.shoe
	look.hair, look.skin = head.hair, face.skin
	look.gloves = look.hands.hands or bareHands
	look.glasses = face.glasses == true
	look.hat, look.covers, look.masked = head.hat == true and not head.open, head.covers == true, head.mask == true
	look.fx = look.effect.fx
	look.lift = head.lift
	return look
end

return Wardrobe
