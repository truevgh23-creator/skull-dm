-- Общая математика. Вся игра считается в метрах и с теми же числами, что в Godot;
-- в стады Roblox переводим только при отрисовке
local M = {}

M.S = 3.5 -- стадов в одном метре
M.TAU = math.pi * 2
M.UP = Vector3.new(0, 1, 0)

local rng = Random.new()

function M.randf(): number
	return rng:NextNumber()
end

function M.randf_range(a: number, b: number): number
	return a + rng:NextNumber() * (b - a)
end

function M.randi_range(a: number, b: number): number
	return rng:NextInteger(a, b)
end

function M.pick(list)
	return list[rng:NextInteger(1, #list)]
end

function M.lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

function M.move_toward(a: number, b: number, d: number): number
	if math.abs(b - a) <= d then
		return b
	end
	return a + math.sign(b - a) * d
end

-- Критически затухающий переход. При смене цели сохраняем текущую скорость.
function M.damp(value: number, speed: number?, target: number, rate: number, dt: number): (number, number)
	local offset = value - target
	local v = speed or 0
	local step = (v + rate*offset)*dt
	local decay = math.exp(-rate*dt)
	local nextOffset, nextSpeed = (offset+step)*decay, (v-rate*step)*decay
	if math.abs(nextOffset)<.001 and math.abs(nextSpeed)<.035 then return target,0 end
	return target+nextOffset,nextSpeed
end

function M.angle_difference(from: number, to: number): number
	local d = (to - from) % M.TAU
	if d > math.pi then
		d -= M.TAU
	end
	return d
end

function M.rotate_toward(from: number, to: number, delta: number): number
	local diff = M.angle_difference(from, to)
	local size = math.abs(diff)
	return from + math.clamp(delta, size - math.pi, size) * (if diff >= 0 then 1 else -1)
end

function M.smoothstep(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

function M.db(v: number): number
	return 10 ^ (v / 20)
end

function M.normalized(v: Vector3): Vector3
	local m = v.Magnitude
	if m < 1e-6 then
		return Vector3.zero
	end
	return v / m
end

function M.flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function M.withY(v: Vector3, y: number): Vector3
	return Vector3.new(v.X, y, v.Z)
end

-- Поворот в том же порядке осей, что Node3D.rotation в Godot
function M.euler(x: number, y: number, z: number): CFrame
	return CFrame.fromEulerAnglesYXZ(x, y, z)
end

function M.axis(axis: Vector3, angle: number): CFrame
	return CFrame.fromAxisAngle(axis, angle)
end

function M.rotY(angle: number): CFrame
	return CFrame.fromAxisAngle(Vector3.new(0, 1, 0), angle)
end

function M.rotX(angle: number): CFrame
	return CFrame.fromAxisAngle(Vector3.new(1, 0, 0), angle)
end

function M.rotZ(angle: number): CFrame
	return CFrame.fromAxisAngle(Vector3.new(0, 0, 1), angle)
end

-- Из метров в стады
function M.studs(cf: CFrame): CFrame
	return cf.Rotation + cf.Position * M.S
end

return M
