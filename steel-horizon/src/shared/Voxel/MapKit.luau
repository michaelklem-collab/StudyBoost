--!nonstrict
-- Tools to draw maps with. Only one half of a map is drawn (small z); the kit turns it round for
-- the other half, so both teams get exactly the same ground.
local Blocks = require(script.Parent.Blocks)
local Settings = require(script.Parent.Settings)
local Grid = require(script.Parent.Grid)
local K = {}
K.__index = K
local C = Blocks
local G0 = 3 -- the first free block above the ground: rock 0, earth 1 and 2
K.G = G0

function K.new(size: Vector3?, origin: Vector3?)
	local g = Grid.new(size or Settings.SIZE, origin or Settings.CORNER)
	return setmetatable({ g = g, sx = g.sx, sy = g.sy, sz = g.sz, red = {}, free = {}, names = {} }, K)
end
function K:fill(x0, y0, z0, x1, y1, z1, k)
	for y = math.min(y0, y1), math.max(y0, y1) do
		for z = math.min(z0, z1), math.max(z0, z1) do
			for x = math.min(x0, x1), math.max(x0, x1) do
				self.g:set(x, y, z, k)
			end
		end
	end
	return self
end
function K:cut(x0, y0, z0, x1, y1, z1)
	return self:fill(x0, y0, z0, x1, y1, z1, 0)
end
function K:put(x, y, z, k)
	self.g:set(x, y, z, k)
	return self
end
function K:frame(x0, y0, z0, x1, y1, z1, k) -- four walls
	self:fill(x0, y0, z0, x1, y1, z0, k):fill(x0, y0, z1, x1, y1, z1, k)
	return self:fill(x0, y0, z0, x0, y1, z1, k):fill(x1, y0, z0, x1, y1, z1, k)
end
function K:ground(top, under)
	self:fill(0, 0, 0, self.sx - 1, 0, self.sz - 1, C.Bedrock)
	self:fill(0, 1, 0, self.sx - 1, 1, self.sz - 1, under)
	return self:fill(0, 2, 0, self.sx - 1, 2, self.sz - 1, top)
end
-- stairs of n steps, w wide, climbing in direction d from the feet at x, y, z. Solid underneath.
function K:stairs(x, y, z, d, n, w, kind, under)
	local dx, dz = if d == 0 then 1 elseif d == 2 then -1 else 0, if d == 1 then 1 elseif d == 3 then -1 else 0
	for i = 0, n - 1 do
		for s = 0, w - 1 do
			local px, pz = x + dx * i + (if dx == 0 then s else 0), z + dz * i + (if dz == 0 then s else 0)
			for yy = y, y + i - 1 do
				if under and under ~= 0 then
					self.g:set(px, yy, pz, under)
				end
			end
			self.g:set(px, y + i, pz, C[kind .. "Stair" .. d])
			self:cut(px, y + i + 1, pz, px, y + i + 3, pz)
		end
	end
	return self
end
-- A house. o: x, z, w, d, floors, wall, trim, floor, roof, win, doors = { "n", "s", "e", "w" }, y, flat
-- n is towards small z. Inside a staircase climbs to every floor and out on the roof.
function K:house(o)
	local x0, z0, x1, z1 = o.x, o.z, o.x + o.w - 1, o.z + o.d - 1
	local y = o.y or G0
	local floors, FH = o.floors or 2, 4
	local wall, trim, floor_, win = o.wall, o.trim or o.wall, o.floor or C.Plank, o.win or C.Glass
	self:cut(x0, y, z0, x1, y + floors * FH + 2, z1)
	self:fill(x0, y - 1, z0, x1, y - 1, z1, floor_)
	for f = 0, floors - 1 do
		local b = y + f * FH
		self:frame(x0, b, z0, x1, b + FH - 1, z1, wall)
		self:fill(x0, b + FH - 1, z0, x1, b + FH - 1, z1, if f == floors - 1 then o.roof or trim else floor_)
		self:frame(x0, b + FH - 1, z0, x1, b + FH - 1, z1, trim)
		-- windows: two high on the street, waist high above, every third block
		for i = 2, o.w - 3, 3 do
			local e = math.min(i + 1, o.w - 3)
			self:fill(x0 + i, b + 1, z0, x0 + e, b + 1, z0, win):fill(x0 + i, b + 1, z1, x0 + e, b + 1, z1, win)
			if f == 0 then
				self:fill(x0 + i, b + 2, z0, x0 + e, b + 2, z0, win):fill(x0 + i, b + 2, z1, x0 + e, b + 2, z1, win)
			end
		end
		for i = 2, o.d - 3, 3 do
			local e = math.min(i + 1, o.d - 3)
			self:fill(x0, b + 1, z0 + i, x0, b + 1, z0 + e, win):fill(x1, b + 1, z0 + i, x1, b + 1, z0 + e, win)
		end
	end
	for _, c in { { x0, z0 }, { x1, z0 }, { x0, z1 }, { x1, z1 } } do
		self:fill(c[1], y, c[2], c[1], y + floors * FH - 1, c[2], trim)
	end
	for _, s in o.doors or { "n", "s" } do
		local mx, mz = x0 + o.w // 2 - 1, z0 + o.d // 2 - 1
		if s == "n" then
			self:cut(mx, y, z0, mx + 1, y + 2, z0)
		elseif s == "s" then
			self:cut(mx, y, z1, mx + 1, y + 2, z1)
		elseif s == "w" then
			self:cut(x0, y, mz, x0, y + 2, mz + 1)
		else
			self:cut(x1, y, mz, x1, y + 2, mz + 1)
		end
	end
	-- the staircase runs along the west or, one floor higher, the east wall
	for f = 0, floors - 1 do
		local b = y + f * FH
		if o.d >= 8 and not (f == floors - 1 and o.closed) then
			local sx_ = if f % 2 == 0 then x0 + 1 else x1 - 2
			local a = z0 + 2
			self:cut(sx_, b + FH - 1, a + 1, sx_ + 1, b + FH - 1, a + 3)
			self:stairs(sx_, b, a, 1, FH, 2, o.stair or "Wood", if f % 2 == 0 then wall else floor_)
		end
	end
	if not o.flat then -- a low wall round the roof with gaps to shoot through
		local r = y + floors * FH
		self:frame(x0, r, z0, x1, r, z1, trim)
		for i = 2, o.w - 3, 4 do
			self:cut(x0 + i, r, z0, x0 + i, r, z0):cut(x0 + i, r, z1, x0 + i, r, z1)
		end
	end
	return y + floors * FH -- where feet stand on the roof
end
function K:tree(x, z, h, y)
	y = y or G0
	self:fill(x, y, z, x, y + h - 1, z, C.Log)
	self:fill(x - 1, y + h - 2, z - 1, x + 1, y + h - 1, z + 1, C.Leaf):fill(x - 1, y + h, z, x + 1, y + h, z, C.Leaf)
	return self:fill(x, y + h, z - 1, x, y + h, z + 1, C.Leaf):put(x, y + h + 1, z, C.Leaf):fill(x, y, z, x, y + h - 2, z, C.Log)
end
function K:pine(x, z, h, y)
	y = y or G0
	for i = 1, h do
		local r = if i == h then 0 elseif (h - i) % 2 == 1 then 1 else if i == 1 then 1 else 0
		self:fill(x - r, y + i, z - r, x + r, y + i, z + r, C.Pine)
	end
	return self:fill(x, y, z, x, y + 1, z, C.Log)
end
function K:palm(x, z, h, y)
	y = y or G0
	self:fill(x, y, z, x, y + h - 1, z, C.Log):fill(x - 3, y + h, z, x + 3, y + h, z, C.Palm):fill(x, y + h, z - 3, x, y + h, z + 3, C.Palm)
	return self:put(x - 3, y + h - 1, z, C.Palm):put(x + 3, y + h - 1, z, C.Palm):put(x, y + h - 1, z - 3, C.Palm):put(x, y + h - 1, z + 3, C.Palm):put(x, y + h + 1, z, C.Palm)
end
function K:crates(x, z, y)
	y = y or G0
	return self:fill(x, y, z, x + 1, y + 1, z + 1, C.Crate):put(x + 2, y, z, C.Crate):put(x, y, z + 2, C.Crate)
end
function K:lamp(x, z, y, h)
	y, h = y or G0, h or 5
	return self:fill(x, y, z, x, y + h - 1, z, C.Dark):put(x, y + h, z, C.Lamp)
end
-- a tower with a ladder of stairs round the inside
function K:tower(x, z, floors, wall, trim, y)
	y = y or G0
	self:cut(x, y, z, x + 6, y + floors * 4 + 4, z + 6)
	self:fill(x, y - 1, z, x + 6, y - 1, z + 6, trim)
	for f = 0, floors - 1 do
		local b = y + f * 4
		self:frame(x, b, z, x + 6, b + 3, z + 6, wall)
		self:fill(x, b + 3, z, x + 6, b + 3, z + 6, trim)
		self:cut(x + 3, b + 1, z, x + 3, b + 2, z):cut(x + 3, b + 1, z + 6, x + 3, b + 2, z + 6)
		if f > 0 then
			self:cut(x, b + 1, z + 3, x, b + 2, z + 3):cut(x + 6, b + 1, z + 3, x + 6, b + 2, z + 3)
		end
		local sx_ = if f % 2 == 0 then x + 1 else x + 4
		self:cut(sx_, b + 3, z + 2, sx_ + 1, b + 3, z + 4)
		self:stairs(sx_, b, z + 1, 1, 4, 2, "Stone", if f == 0 then wall else trim)
	end
	self:cut(x + 3, y, z, x + 3, y + 2, z):cut(x + 3, y, z + 6, x + 3, y + 2, z + 6)
	local r = y + floors * 4
	self:frame(x, r, z, x + 6, r, z + 6, trim)
	for _, i in { 1, 3, 5 } do
		self:cut(x + i, r, z, x + i, r, z):cut(x + i, r, z + 6, x + i, r, z + 6):cut(x, r, z + i, x, r, z + i):cut(x + 6, r, z + i, x + 6, r, z + i)
	end
	return self
end

-- places that matter. Feet in this block; only for the red half, the other half follows.
function K:spawn(x, z, y)
	table.insert(self.red, { x, y or G0, z })
end
function K:any(x, z, y) -- for everybody against everybody
	table.insert(self.free, { x, y or G0, z })
end

-- more things to put about
function K:car(x, z, along, body) -- along: "x" or "z"
	local y = G0
	local function box(a0, b0, c0, a1, b1, c1, k)
		if along == "x" then
			self:fill(x + a0, y + b0, z + c0, x + a1, y + b1, z + c1, k)
		else
			self:fill(x + c0, y + b0, z + a0, x + c1, y + b1, z + a1, k)
		end
	end
	box(0, 0, 0, 4, 0, 1, body)
	box(1, 1, 0, 3, 1, 1, C.Glass)
	box(2, 1, 0, 2, 1, 1, body)
	box(0, 0, 0, 0, 0, 0, C.Lamp)
	box(0, 0, 1, 0, 0, 1, C.Lamp)
	return self
end
function K:container(x, z, along, k, y)
	y = y or G0
	local w, d = if along == "x" then 6 else 3, if along == "x" then 3 else 6
	self:fill(x, y, z, x + w - 1, y + 2, z + d - 1, k)
	if along == "x" then -- open at both ends: a short tunnel
		self:cut(x, y, z + 1, x + w - 1, y + 1, z + 1)
	else
		self:cut(x + 1, y, z, x + 1, y + 1, z + d - 1)
	end
	return self
end
function K:mound(x0, z0, x1, z1, h, top, under, y) -- a hill in steps of one block
	y = y or G0
	for i = 0, h - 1 do
		self:fill(x0 + i, y + i, z0 + i, x1 - i, y + i, z1 - i, under)
		self:fill(x0 + i, y + i, z0 + i, x1 - i, y + i, z1 - i, top)
	end
	return self
end
function K:bridge(x0, z0, x1, z1, y, deck, rail) -- a deck with railings along its long sides
	self:fill(x0, y, z0, x1, y, z1, deck):cut(x0, y + 1, z0, x1, y + 3, z1)
	if math.abs(x1 - x0) > math.abs(z1 - z0) then
		return self:fill(x0, y + 1, z0, x1, y + 1, z0, rail):fill(x0, y + 1, z1, x1, y + 1, z1, rail)
	end
	return self:fill(x0, y + 1, z0, x0, y + 1, z1, rail):fill(x1, y + 1, z0, x1, y + 1, z1, rail)
end
function K:wall(x0, z0, x1, z1, h, k, gaps) -- low cover, with a gap to shoot through every few blocks
	self:fill(x0, G0, z0, x1, G0 + h - 1, z1, k)
	if gaps then
		for x = x0 + 1, x1 - 1, gaps do
			self:cut(x, G0 + h - 1, z0, x, G0 + h - 1, z1)
		end
	end
	return self
end
function K:tank(x, z, r, h, k, cap, y) -- a round store of blocks; x, z: its middle
	y = y or G0
	for dx = -r, r do
		for dz = -r, r do
			if dx * dx + dz * dz <= (r + 0.4) ^ 2 then
				self:fill(x + dx, y, z + dz, x + dx, y + h - 1, z + dz, if (dx * dx + dz * dz) <= (r - 0.8) ^ 2 then cap else k)
				self:put(x + dx, y + h - 1, z + dz, cap)
			end
		end
	end
	return self
end

-- Both halves, and the finished map. Half of the ground is drawn, as RED sees it; in the world the
-- drawn half lies at -z and belongs to BLUE (Sokol), the turned one at +z to RED (Volk).
function K:finish(info)
	local g = self.g
	local sx, sz = self.sx, self.sz
	for y = 0, self.sy - 1 do
		for z = 0, sz // 2 - 1 do
			for x = 0, sx - 1 do
				local k = g:get(x, y, z)
				g:set(sx - 1 - x, y, sz - 1 - z, C.TURN[k] or k)
				g:set(x, y, z, C.TEAM[k] or k)
			end
		end
	end
	local function turn(p)
		return { sx - 1 - p[1], p[2], sz - 1 - p[3] }
	end
	local map = { grid = g, spawns = { Volk = {}, Sokol = self.red }, free = {}, flags = { Volk = turn(self.flag), Sokol = self.flag }, info = info }
	for _, p in self.red do
		table.insert(map.spawns.Volk, turn(p))
	end
	for _, p in self.free do
		table.insert(map.free, p)
		table.insert(map.free, turn(p))
	end
	-- A at RED, C in the middle, E at BLUE, B and D on the flanks
	map.zones = { A = turn(self.point), B = turn(self.flank), C = self.middle, D = self.flank, E = self.point }
	map.names = self.names or {}
	return map
end
return K
