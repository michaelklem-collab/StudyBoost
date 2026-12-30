--!native
--!nonstrict
-- The world as numbers: one byte per block. The server decides with it what a bullet hits, and
-- every client builds what it sees from the same bytes.
local Blocks = require(script.Parent.Blocks)
local Settings = require(script.Parent.Settings)
local CELL = Settings.CELL
local floor, abs, huge = math.floor, math.abs, math.huge
local read, write = buffer.readu8, buffer.writeu8
local SOLID, DIR, HP = {}, {}, {}
for _, b in Blocks.LIST do
	SOLID[b.Id], DIR[b.Id], HP[b.Id] = b.Solid, b.Dir, b.Hp
end
SOLID[0] = false
local G = {}
G.__index = G

function G.new(size: Vector3, origin: Vector3)
	local n = size.X * size.Y * size.Z
	return setmetatable({ sx = size.X, sy = size.Y, sz = size.Z, n = n, at = origin, t = buffer.create(n) }, G)
end
function G:index(x: number, y: number, z: number): number -- -1 outside
	if x < 0 or y < 0 or z < 0 or x >= self.sx or y >= self.sy or z >= self.sz then
		return -1
	end
	return x + self.sx * (z + self.sz * y)
end
function G:xyz(i: number): (number, number, number)
	local layer = self.sx * self.sz
	local y = i // layer
	local r = i - y * layer
	return r % self.sx, y, r // self.sx
end
function G:get(x: number, y: number, z: number): number
	if x < 0 or y < 0 or z < 0 or x >= self.sx or y >= self.sy or z >= self.sz then
		return 0
	end
	return read(self.t, x + self.sx * (z + self.sz * y))
end
function G:set(x: number, y: number, z: number, v: number)
	if x >= 0 and y >= 0 and z >= 0 and x < self.sx and y < self.sy and z < self.sz then
		write(self.t, x + self.sx * (z + self.sz * y), v)
	end
end
function G:solid(x, y, z): boolean
	return SOLID[self:get(x, y, z)]
end
function G:cell(p: Vector3): (number, number, number)
	local q = (p - self.at) / CELL
	return floor(q.X), floor(q.Y), floor(q.Z)
end
function G:mid(x, y, z): Vector3 -- the middle of a block
	return self.at + Vector3.new(x + 0.5, y + 0.5, z + 0.5) * CELL
end
function G:foot(x, y, z): Vector3 -- where feet stand that are in this block
	return self.at + Vector3.new(x + 0.5, if DIR[self:get(x, y, z)] then y + 0.5 else y, z + 0.5) * CELL
end
G.dir = DIR
G.hp = HP

-- height of the slope of a stair at a place inside the block, 0..1
local function slope(d: number, fx: number, fz: number): number
	return if d == 0 then fx elseif d == 1 then fz elseif d == 2 then 1 - fx else 1 - fz
end
G.slope = slope

-- The first block on the way. dir is a unit vector. Returns distance, block index, kind, normal.
function G:ray(from: Vector3, dir: Vector3, far: number, skip: number?)
	local ox, oy, oz = (from.X - self.at.X) / CELL, (from.Y - self.at.Y) / CELL, (from.Z - self.at.Z) / CELL
	local dx, dy, dz = dir.X, dir.Y, dir.Z
	local sx, sy, sz, t = self.sx, self.sy, self.sz, self.t
	local x, y, z = floor(ox), floor(oy), floor(oz)
	local ix, iy, iz = if dx > 0 then 1 else -1, if dy > 0 then 1 else -1, if dz > 0 then 1 else -1
	local ax, ay, az = if dx ~= 0 then abs(1 / dx) else huge, if dy ~= 0 then abs(1 / dy) else huge, if dz ~= 0 then abs(1 / dz) else huge
	local tx = if dx > 0 then (x + 1 - ox) * ax elseif dx < 0 then (ox - x) * ax else huge
	local ty = if dy > 0 then (y + 1 - oy) * ay elseif dy < 0 then (oy - y) * ay else huge
	local tz = if dz > 0 then (z + 1 - oz) * az elseif dz < 0 then (oz - z) * az else huge
	local max = far / CELL
	local now, side = 0, 0
	while now <= max do
		if x >= 0 and y >= 0 and z >= 0 and x < sx and y < sy and z < sz then
			local i = x + sx * (z + sz * y)
			local k = read(t, i)
			if k ~= 0 and k ~= skip and SOLID[k] then
				local d = DIR[k]
				if not d then
					local n = if side == 1 then Vector3.new(-ix, 0, 0) elseif side == 2 then Vector3.new(0, -iy, 0) elseif side == 3 then Vector3.new(0, 0, -iz) else -dir
					return now * CELL, i, k, n
				end
				-- a stair is solid below its slope: look at where the line goes in and out
				local out = math.min(tx, ty, tz)
				local a = oy + dy * now - y - slope(d, ox + dx * now - x, oz + dz * now - z)
				local b = oy + dy * out - y - slope(d, ox + dx * out - x, oz + dz * out - z)
				if a <= 0 then
					local n = if side == 1 then Vector3.new(-ix, 0, 0) elseif side == 3 then Vector3.new(0, 0, -iz) else Vector3.new(0, if side == 2 then -iy else 1, 0)
					return now * CELL, i, k, n
				elseif b <= 0 then
					local hit = now + (out - now) * a / (a - b)
					if hit <= max then
						return hit * CELL, i, k, Vector3.new(if d == 0 then -0.7 elseif d == 2 then 0.7 else 0, 0.7, if d == 1 then -0.7 elseif d == 3 then 0.7 else 0)
					end
				end
			end
		elseif (x < 0 and ix < 0) or (x >= sx and ix > 0) or (z < 0 and iz < 0) or (z >= sz and iz > 0) or (y < 0 and iy < 0) or (y >= sy and iy > 0) then
			return nil
		end
		if tx < ty and tx < tz then
			x += ix
			now, side = tx, 1
			tx += ax
		elseif ty < tz then
			y += iy
			now, side = ty, 2
			ty += ay
		else
			z += iz
			now, side = tz, 3
			tz += az
		end
	end
	return nil
end
function G:clear(a: Vector3, b: Vector3): boolean -- can somebody at a see b?
	local d = b - a
	local m = d.Magnitude
	return m < 0.1 or self:ray(a, d / m, m, Blocks.Glass) == nil
end
-- height of the ground under a place, looking down from it
function G:floorAt(p: Vector3): number?
	local d = self:ray(p, Vector3.new(0, -1, 0), 200)
	return if d then p.Y - d else nil
end
-- somebody can stand with the feet in this block
function G:stand(x, y, z): boolean
	if x < 0 or z < 0 or x >= self.sx or z >= self.sz or y < 1 or y + 1 >= self.sy then
		return false
	end
	local here = self:get(x, y, z)
	if DIR[here] then
		return not SOLID[self:get(x, y + 1, z)] and not SOLID[self:get(x, y + 2, z)]
	end
	if SOLID[here] or SOLID[self:get(x, y + 1, z)] then
		return false
	end
	return SOLID[self:get(x, y - 1, z)] and not DIR[self:get(x, y - 1, z)]
end

-- which shade of its colours a block has
local function hash(x, y, z): number
	return ((x * 73856093 + y * 19349663 + z * 83492791) % 2147483647 * 48271 % 2147483647) // 64
end
G.hash = hash
local LOOK, SHADES = {}, {}
for _, b in Blocks.LIST do
	LOOK[b.Id], SHADES[b.Id] = b.Look, #b.Colors
end
function G.shade(k: number, x: number, y: number, z: number): number
	local look, n = LOOK[k], SHADES[k]
	if n == 1 or look == "plain" then
		return 1
	elseif look == "patch" then
		return hash(x // 3, y, z // 3) % n + 1
	elseif look == "rows" then
		return if n == 3 and hash(x // 2, y, z // 2) % 9 == 0 then 3 else y % 2 + 1
	elseif look == "check" then
		return (x // 2 + z // 2 + y) % 2 + 1
	elseif look == "stripe" then
		return (x + z + y) % 2 + 1
	end
	return if hash(x, y, z) % 5 == 0 then 2 else 1
end
return G
