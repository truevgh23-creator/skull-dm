-- Числа, по которым считаются бой и здоровье. Их читают и клиент, и сервер
local Rules = {
	BOTS = false, -- боты в красном на карте; true вернёт их

	MAX_HP = 100,
	MAX_SHIELD = 100,
	SAFE_TIME = 2.0, -- неуязвимость после появления
	RESPAWN_TIME = 3.0,
	BOT_RESPAWN = 6.0,

	RIFLE_DAMAGE = 24,
	RIFLE_DELAY = 0.105,

	SG_DELAY = 0.9,
	SG_PELLETS = 10,
	SG_PELLET_DAMAGE = 17,
	SG_FULL_RANGE = 2.5,
	SG_HALF_RANGE = 6.0,

	ZONE = { head = 1.5, body = 1.0, limb = 0.75 },

	-- взрывы: себя задевает слабее, и всех подбрасывает (ракетный прыжок)
	SELF_BLAST = 0.3,
	BLAST_PUSH = 12.0,

	-- столько убийств за матч, и матч заканчивается взрывом всей карты
	FINALE_KILLS = 30,
	FINALE_TIME = 15.8, -- сколько идёт катсцена, потом новый матч

	-- щит минигана в прицеле: прочность, конус спереди (косинус), откат после разбития и восстановление
	GUARD_HP = 50,
	GUARD_CONE = 0.35,
	GUARD_BROKEN = 6.0,
	GUARD_WAIT = 3.0,
	GUARD_REGEN = 20.0,

	CRATE_HP = 90,
	CRATE_RESPAWN = 75.0,
	MUD_SPEED = 0.55, -- во столько раз медленнее в трясине

	POTION_SHIELD = 25,
	POTION_MAX = 6,
	POTION_REGEN = 15.0,
	DRINK_TIME = 1.6,
}

-- Урон взрыва: в упор полный, на краю меньше половины
function Rules.blast(damage: number, distance: number, radius: number): number
	return damage * (1 - 0.6 * math.clamp((distance - 0.8) / (radius - 0.8), 0, 1))
end

-- Куда и как сильно отбрасывает взрывом
function Rules.push(point: Vector3, center: Vector3, radius: number): Vector3
	local way = center - point
	local distance = way.Magnitude
	local away = if distance > 0.05 then way.Unit else Vector3.new(0, 1, 0)
	local strength = Rules.BLAST_PUSH * (1 - 0.55 * math.clamp(distance / radius, 0, 1))
	return away * strength + Vector3.new(0, strength * 0.4, 0)
end

-- Стрела из недотянутого лука бьёт слабее
function Rules.arrow(speed: number, spec): number
	if not spec.min_speed then
		return spec.damage
	end
	local k = math.clamp((speed - spec.min_speed) / (spec.speed - spec.min_speed), 0, 1)
	return spec.min_damage + (spec.damage - spec.min_damage) * k
end

-- Насколько слабеет дробь с расстоянием (в метрах)
function Rules.falloff(distance: number): number
	local full, half = Rules.SG_FULL_RANGE, Rules.SG_HALF_RANGE
	if distance <= full then
		return 1
	end
	if distance <= half then
		return 1 - 0.5 * (distance - full) / (half - full)
	end
	return math.max(0.5 - 0.25 * (distance - half) / half, 0.25)
end

return Rules
