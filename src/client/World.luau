-- Своя физика: мир состоит из блоков, персонаж это капсула. Физика Roblox не участвует,
-- поэтому движение ведёт себя так же, как в Godot-версии
local World = {}
World.__index = World

local CELL = 4.0
local UP = Vector3.new(0, 1, 0)
local FLOOR = 0.7 -- нормаль круче 45 градусов это уже стена

function World.new()
	return setmetatable({ boxes = {}, grid = {}, dynamic = {}, stamp = 0, mud = {}, bushes = {} }, World)
end

local function makeBox(cf: CFrame, size: Vector3)
	local c = cf.Position
	local r, u, b = cf.RightVector, cf.UpVector, -cf.LookVector
	local hx, hy, hz = size.X / 2, size.Y / 2, size.Z / 2
	local ex = math.abs(r.X) * hx + math.abs(u.X) * hy + math.abs(b.X) * hz
	local ey = math.abs(r.Y) * hx + math.abs(u.Y) * hy + math.abs(b.Y) * hz
	local ez = math.abs(r.Z) * hx + math.abs(u.Z) * hy + math.abs(b.Z) * hz
	return {
		c = c, r = r, u = u, b = b, hx = hx, hy = hy, hz = hz,
		minx = c.X - ex, maxx = c.X + ex,
		miny = c.Y - ey, maxy = c.Y + ey,
		minz = c.Z - ez, maxz = c.Z + ez,
		stamp = 0,
	}
end

World.makeBox = makeBox

-- The arenas share X/Z coordinates and are stacked 100 metres apart.
local HEIGHT = 50
local function layer(y)
	return math.floor((y+HEIGHT/2)/HEIGHT)
end

local function key(ix, iy, iz)
	return (iy*4096 + ix)*4096 + iz
end

function World:add(cf: CFrame, size: Vector3)
	local box = makeBox(cf, size)
	table.insert(self.boxes, box)
	box.order = #self.boxes
	for iy = layer(box.miny),layer(box.maxy) do
		for ix = math.floor(box.minx / CELL), math.floor(box.maxx / CELL) do
			for iz = math.floor(box.minz / CELL), math.floor(box.maxz / CELL) do
				local k = key(ix,iy,iz)
				local cell = self.grid[k]
				if not cell then
					cell = {}
					self.grid[k] = cell
				end
				table.insert(cell, box)
			end
		end
	end
	return box
end

function World:near(minx, maxx, minz, maxz, out, miny, maxy)
	self.stamp += 1
	local stamp = self.stamp
	table.clear(out)
	for iy = layer(miny),layer(maxy) do
		for ix = math.floor(minx / CELL), math.floor(maxx / CELL) do
			for iz = math.floor(minz / CELL), math.floor(maxz / CELL) do
				local cell = self.grid[key(ix,iy,iz)]
				if cell then
					for _, box in cell do
						if box.stamp ~= stamp then
							box.stamp = stamp
							table.insert(out, box)
						end
					end
				end
			end
		end
	end
	return out
end

-- Луч против одного блока. Возвращает долю пути и нормаль грани
local function rayBox(box, from: Vector3, dir: Vector3, halfSize: Vector3?): (number?, Vector3?, boolean)
	local o = from - box.c
	local tin, tout = -math.huge, math.huge
	local normal = nil
	for i = 1, 3 do
		local axis = if i==1 then box.r elseif i==2 then box.u else box.b
		local h = if halfSize then (if i==1 then halfSize.X elseif i==2 then halfSize.Y else halfSize.Z)
			else (if i==1 then box.hx elseif i==2 then box.hy else box.hz)
		local lo, ld = o:Dot(axis), dir:Dot(axis)
		if math.abs(ld) < 1e-9 then
			if math.abs(lo) > h then
				return nil, nil, false
			end
		else
			local t1 = (-h - lo) / ld
			local t2 = (h - lo) / ld
			local sign = -1
			if t1 > t2 then
				t1, t2 = t2, t1
				sign = 1
			end
			if t1 > tin then
				tin = t1
				normal = axis * sign
			end
			tout = math.min(tout, t2)
			if tin > tout then
				return nil, nil, false
			end
		end
	end
	-- Изнутри блока луч его не видит. Третий результат нужен для выстрелов в упор.
	if tin < 0 or tin > 1 then
		return nil, nil, tin < 0 and tout >= 0
	end
	return tin, normal, false
end

World.rayBox = rayBox

-- Parametric distance to the next grid plane and between consecutive planes.
local function crossing(p, d, cell, width)
	if d == 0 then return math.huge, math.huge, 0 end
	local step = if d > 0 then 1 else -1
	local boundary = if step > 0 then cell + 1 else cell
	return (boundary * width - p)/d, width/math.abs(d), step
end

-- Луч по миру: from и to в метрах. Боты сюда не входят, они проверяются отдельно
function World:raycast(from: Vector3, to: Vector3)
	local dir = to - from
	local minx, maxx = math.min(from.X, to.X), math.max(from.X, to.X)
	local miny, maxy = math.min(from.Y, to.Y), math.max(from.Y, to.Y)
	local minz, maxz = math.min(from.Z, to.Z), math.max(from.Z, to.Z)
	local ix,iy,iz = math.floor(from.X/CELL),layer(from.Y),math.floor(from.Z/CELL)
	local tx,dx,sx = crossing(from.X,dir.X,ix,CELL)
	local ty,dy,sy = crossing(from.Y+HEIGHT/2,dir.Y,iy,HEIGHT)
	local tz,dz,sz = crossing(from.Z,dir.Z,iz,CELL)
	self.stamp += 1
	local stamp = self.stamp
	local best, normal, found = 2, nil, nil
	-- Walk only the crossed cells. A box may occupy several, but needs one exact test.
	local steps = math.abs(math.floor(to.X/CELL)-ix) + math.abs(layer(to.Y)-iy) + math.abs(math.floor(to.Z/CELL)-iz)
	for _ = 0,steps do
		local cell = self.grid[key(ix,iy,iz)]
		if cell then
			for _,box in cell do
				if box.stamp == stamp or box.off then continue end
				box.stamp = stamp
				if box.maxy < miny or box.miny > maxy or box.maxx < minx or box.minx > maxx or box.maxz < minz or box.minz > maxz then continue end
				local t,n = rayBox(box,from,dir)
				if t and (t < best or (t == best and box.order < found.order)) then
					best,normal,found = t,n,box
				end
			end
		end
		local nextPlane = math.min(tx,ty,tz)
		if best < nextPlane then break end
		-- At an edge, visit the cell containing the exact boundary point first.
		if tx == nextPlane and (sx > 0 or not ((ty == nextPlane and sy > 0) or (tz == nextPlane and sz > 0))) then
			ix += sx
			tx += dx
		elseif ty == nextPlane and (sy > 0 or not (tz == nextPlane and sz > 0)) then
			iy += sy
			ty += dy
		else
			iz += sz
			tz += dz
		end
	end
	if not found then
		return nil
	end
	local position = from + dir * best
	return { position = position, normal = normal, distance = (position - from).Magnitude, box = found }
end

local function inside(box, pos: Vector3): boolean
	return pos.X >= box.minx and pos.X <= box.maxx and pos.Y >= box.miny and pos.Y <= box.maxy and pos.Z >= box.minz and pos.Z <= box.maxz
end

-- Трясина: feet это точка у ног в метрах
function World:in_mud(feet: Vector3): boolean
	for _, box in self.mud do
		if inside(box, feet) then
			return true
		end
	end
	return false
end

-- Кусты закрывают обзор. Куст, в котором сидит сам смотрящий, ему не мешает
function World:hidden(from: Vector3, to: Vector3): boolean
	local dir = to - from
	for _, box in self.bushes do
		if inside(box, from) then
			continue
		end
		if inside(box, to) or rayBox(box, from, dir) then
			return true
		end
	end
	return false
end

-- Расстояние от вертикального отрезка капсулы до блока: нормаль наружу и глубина
local function contact(box, center: Vector3, half: number, radius: number): (Vector3?, number?)
	local o = center - box.c
	local ax, ay, az = o:Dot(box.r), o:Dot(box.u), o:Dot(box.b)
	local hx, hy, hz = box.hx, box.hy, box.hz
	-- ось капсулы в координатах блока
	local dx, dy, dz = box.r.Y * half, box.u.Y * half, box.b.Y * half
	local t = 0 -- от -1 (низ) до 1 (верх)
	local len2 = dx * dx + dy * dy + dz * dz
	local px, py, pz, qx, qy, qz
	for _ = 1, 10 do
		px, py, pz = ax + dx * t, ay + dy * t, az + dz * t
		qx, qy, qz = math.clamp(px, -hx, hx), math.clamp(py, -hy, hy), math.clamp(pz, -hz, hz)
		if len2 < 1e-9 then
			break
		end
		local nt = math.clamp(((qx - ax) * dx + (qy - ay) * dy + (qz - az) * dz) / len2, -1, 1)
		if math.abs(nt - t) < 1e-4 then
			break
		end
		t = nt
	end
	px, py, pz = ax + dx * t, ay + dy * t, az + dz * t
	qx, qy, qz = math.clamp(px, -hx, hx), math.clamp(py, -hy, hy), math.clamp(pz, -hz, hz)
	local ex, ey, ez = px - qx, py - qy, pz - qz
	local d2 = ex * ex + ey * ey + ez * ez
	if d2 >= radius * radius then
		return nil
	end
	if d2 > 1e-10 then
		local d = math.sqrt(d2)
		return (box.r * ex + box.u * ey + box.b * ez) / d, radius - d
	end
	-- ось капсулы внутри блока: выталкиваем через ближайшую грань
	local best, normal = math.huge, UP
	local low = { math.min(ax - dx, ax + dx), math.min(ay - dy, ay + dy), math.min(az - dz, az + dz) }
	local high = { math.max(ax - dx, ax + dx), math.max(ay - dy, ay + dy), math.max(az - dz, az + dz) }
	local h = { hx, hy, hz }
	local axes = { box.r, box.u, box.b }
	for i = 1, 3 do
		local plus = h[i] + radius - low[i]
		local minus = high[i] + h[i] + radius
		if plus < best then
			best, normal = plus, axes[i]
		end
		if minus < best then
			best, normal = minus, -axes[i]
		end
	end
	return normal, best
end

local around = {}

function World:candidates(pos: Vector3, half: number, radius: number)
	local reach = radius + 0.05
	local miny, maxy = pos.Y - half - reach, pos.Y + half + reach
	local list = self:near(pos.X - reach, pos.X + reach, pos.Z - reach, pos.Z + reach, around, miny, maxy)
	local out = {}
	for _, box in list do
		if not box.off and box.maxy >= miny and box.miny <= maxy and box.maxx >= pos.X - reach and box.minx <= pos.X + reach and box.maxz >= pos.Z - reach and box.minz <= pos.Z + reach then
			table.insert(out, box)
		end
	end
	for _, box in self.dynamic do
		if not box.off and box.maxy >= miny and box.miny <= maxy and box.maxx >= pos.X - reach and box.minx <= pos.X + reach and box.maxz >= pos.Z - reach and box.minz <= pos.Z + reach then
			table.insert(out, box)
		end
	end
	return out
end

-- Помещается ли капсула (height полная высота)
function World:fits(center: Vector3, height: number, radius: number): boolean
	local half = math.max(height / 2 - radius, 0)
	for _, box in self:candidates(center, half, radius) do
		if contact(box, center, half, radius) then
			return false
		end
	end
	return true
end

local function deepest(list, pos, half, radius)
	local bn, bd = nil, 0
	for _, box in list do
		local n, d = contact(box, pos, half, radius)
		if n and d > bd then
			bn, bd = n, d
		end
	end
	return bn, bd
end

local function floorContact(list, pos, half, radius)
	local bn, bd = nil, 0
	for _, box in list do
		local n, d = contact(box, pos, half, radius)
		if n and n.Y >= FLOOR and d > bd then
			bn, bd = n, d
		end
	end
	return bn, bd
end

-- Аналог move_and_slide. body: pos, vel, height, radius, on_floor, floor_normal, real
function World:move(body, dt: number)
	local start = body.pos
	local vel = body.vel
	local was = body.on_floor
	local motion = vel * dt
	-- по пандусу идём с той же скоростью, что по ровному
	if was and vel.Y <= 0 and body.floor_normal.Y < 0.999 then
		local flat = Vector3.new(motion.X, 0, motion.Z)
		local length = flat.Magnitude
		if length > 1e-6 then
			local d = flat / length
			local n = body.floor_normal
			local rise = -(n.X * d.X + n.Z * d.Z) / n.Y
			local k = 1 / math.sqrt(1 + rise * rise)
			motion = Vector3.new(flat.X * k, rise * length * k, flat.Z * k)
		end
	end
	local radius = body.radius
	local half = body.height / 2 - radius
	local steps = math.max(1, math.ceil(motion.Magnitude / 0.12))
	local step = motion / steps
	local pos = body.pos
	local floor, normal = false, UP
	for _ = 1, steps do
		pos += step
		local list = self:candidates(pos, half, radius + 0.15)
		for _ = 1, 6 do
			local n, d = deepest(list, pos, half, radius)
			if not n then
				break
			end
			if n.Y >= FLOOR then
				pos += Vector3.new(0, d / n.Y + 0.0002, 0)
				floor, normal = true, n
				if vel.Y < 0 then
					vel = Vector3.new(vel.X, 0, vel.Z)
				end
			elseif n.Y <= -FLOOR then
				pos += n * (d + 0.0002)
				if vel.Y > 0 then
					vel = Vector3.new(vel.X, 0, vel.Z)
				end
			else
				pos += n * (d + 0.0002)
				local flat = Vector3.new(n.X, 0, n.Z)
				if flat.Magnitude > 1e-6 then
					flat = flat.Unit
					local into = vel:Dot(flat)
					if into < 0 then
						vel -= flat * into
					end
				end
			end
		end
	end
	-- край карты: стена по краю низкая, с крюка через неё перелетали в пустоту
	local limit = self.limit
	if limit then
		local x, z = math.clamp(pos.X, -limit, limit), math.clamp(pos.Z, -limit, limit)
		if x ~= pos.X then
			vel = Vector3.new(0, vel.Y, vel.Z)
		end
		if z ~= pos.Z then
			vel = Vector3.new(vel.X, vel.Y, 0)
		end
		pos = Vector3.new(x, pos.Y, z)
	end
	-- пол под ногами и прилипание к нему на спусках
	if not floor and vel.Y <= 0.0001 then
		local reach = if was then 0.4 else 0.01
		local probe = radius + 0.006
		local drop = 0
		while true do
			local at = pos - Vector3.new(0, drop, 0)
			local n, d = floorContact(self:candidates(at, half, probe), at, half, probe)
			if n then
				pos = at + Vector3.new(0, math.max(d - 0.004, 0) / n.Y, 0)
				floor, normal = true, n
				break
			end
			if drop >= reach then
				break
			end
			drop = math.min(drop + 0.04, reach)
		end
	end
	body.pos = pos
	body.vel = vel
	body.on_floor = floor
	body.floor_normal = normal
	body.real = (pos - start) / dt
end

return World
