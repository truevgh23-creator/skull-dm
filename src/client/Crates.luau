-- Ящики с черепами на карте: что с ними происходит, решает сервер, здесь только вид и звук
local Mathx = require(script.Parent.Mathx)
local Audio = require(script.Parent.Audio)
local Sounds = require(script.Parent.Sounds)
local Fx = require(script.Parent.Fx)
local Rules = require(script.Parent.Rules)

local V = Vector3.new
local C = Color3.new
local S = Mathx.S
local randf_range = Mathx.randf_range

local Crates = {}
Crates.__index = Crates

local WOOD = { C(0.55, 0.36, 0.17), C(0.4, 0.25, 0.11), C(0.68, 0.48, 0.24) }

-- crates: то, что нашёл Map: { [номер] = { at, box, part } }
function Crates.new(crates)
	local list = {}
	for id, crate in crates or {} do
		local pieces = { crate.part }
		for _, item in crate.part:GetDescendants() do
			if item:IsA("BasePart") then
				table.insert(pieces, item)
			end
		end
		local looks = {}
		for i, piece in pieces do
			looks[i] = { piece = piece, transparency = piece.Transparency, color = piece.Color }
		end
		list[id] = { at = crate.at, box = crate.box, looks = looks, hp = Rules.CRATE_HP, shake = 0 }
	end
	return setmetatable({ list = list, sound = Audio.player(Sounds.thud(0.25, 75, 0.9), -2.0, "Hits", 4) }, Crates)
end

local function paint(crate, hidden: boolean, shade: number)
	for _, look in crate.looks do
		look.piece.Transparency = if hidden then 1 else look.transparency
		look.piece.Color = look.color:Lerp(Color3.new(0, 0, 0), shade)
	end
end

-- Обломки разлетаются, когда ящик выбили
local function burst(at: Vector3)
	for _ = 1, 16 do
		local size = randf_range(0.08, 0.26)
		local velocity = V(randf_range(-4, 4), randf_range(1.5, 6), randf_range(-4, 4))
		local start = at + V(randf_range(-0.35, 0.35), randf_range(-0.3, 0.3), randf_range(-0.35, 0.35))
		Fx.drop(V(size, size * 0.3, size * 2), CFrame.new(start), velocity, WOOD[Mathx.randi_range(1, #WOOD)], false, randf_range(1.0, 1.8))
	end
end

-- hp 0: выбит. quiet: пришло вместе с приветствием сервера, без звука и обломков
function Crates:set(id: number, hp: number, quiet: boolean?)
	local crate = self.list[id]
	if not crate then
		return
	end
	local was = crate.hp
	crate.hp = hp
	crate.box.off = hp <= 0
	if hp <= 0 then
		paint(crate, true, 0)
		if not quiet and was > 0 then
			burst(crate.at)
			self.sound.pitch_scale = 0.45
			self.sound.volume_db = 2
			self.sound:play(crate.at, 10, 0, 90)
		end
	else
		-- Damage is expressed in HP, not number of hits. Even an almost
		-- broken chest should remain easy to see in shadow.
		local damage = math.clamp(1 - hp / Rules.CRATE_HP, 0, 1)
		paint(crate, false, damage * 0.23)
		if not quiet and hp < was then
			crate.shake = 0.2
			self.sound.pitch_scale = randf_range(0.6, 0.7)
			self.sound.volume_db = -2
			self.sound:play(crate.at, 9, -2, 70)
		end
	end
end

-- Подбитый ящик коротко вздрагивает
function Crates:step(delta: number)
	for _, crate in self.list do
		if crate.shake > 0 then
			crate.shake = math.max(crate.shake - delta, 0)
			local k = crate.shake * 0.5
			local offset = V(randf_range(-k, k), 0, randf_range(-k, k)) * S
			for _, look in crate.looks do
				if not look.home then
					look.home = look.piece.CFrame
				end
				look.piece.CFrame = look.home + offset
				if crate.shake == 0 then
					look.piece.CFrame = look.home
				end
			end
		end
	end
end

return Crates
