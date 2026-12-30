--!nonstrict
--!native
--!optimize 2
-- Deterministic world description shared by server (terrain, colliders) and clients
-- (horizon mesh, forests, minimap). World.new(id):height(x, z) is the single truth.
local Config = require(script.Parent.Parent.Config)
local Maps = require(script.Parent.Parent.Defs.Maps)
local W = {}
W.__index = W
local noise, floor, abs, max, min, clamp, sqrt, sin = math.noise, math.floor, math.abs, math.max, math.min, math.clamp, math.sqrt, math.sin
local CELL = 4

local function smooth(t)
	t = clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

function W.hash(a: number, b: number, c: number): number
	local n = bit32.bxor((a * 374761393) % 4294967296, (b * 668265263) % 4294967296, (c * 2147483647) % 4294967296)
	n = (bit32.bxor(n, bit32.rshift(n, 13)) * 1274126177) % 4294967296
	return bit32.bxor(n, bit32.rshift(n, 16)) / 4294967296
end

-- pads sit on voxel boundaries so slabs lie flush with the terrain
local function level(y)
	return floor(y / 4 + 0.5) * 4
end

function W.new(id: string)
	local def = Maps[id]
	if def.voxel then
		return require(script.Parent.Parent.Voxel.Arena).new(id, def)
	end
	local self = setmetatable({ id = id, def = def, pads = {}, roads = {}, overlay = {}, sea = def.sea }, W)
	for _, b in def.bases do
		b.y = level(b.y)
		self:pad(b.x, b.z, 1020, 520, b.y, 520)
	end
	for _, p in def.extraPads or {} do
		self:pad(p[1], p[2], p[3], p[4], level(p[5]), p[6])
	end
	for _, z in def.zones do
		if z.kind == "bridge" then
			z.y0 = level(max(def.sea + 26, self:raw(z.x, z.z + 320) * 0.5 + self:raw(z.x, z.z - 320) * 0.5))
			local gap = (if def.river then def.river.width else 80) + 70
			self:pad(z.x, z.z + gap + 110, 190, 110, z.y0, 170)
			self:pad(z.x, z.z - gap - 110, 190, 110, z.y0, 170)
			z.gap = gap
		else
			z.y0 = level(z.y or max(self:raw(z.x, z.z), def.sea + 14))
			local f = if z.kind == "city" then 0.64 else 0.92
			self:pad(z.x, z.z, z.size * f, z.size * f, z.y0, z.size * (if z.kind == "city" then 0.5 else 0.9))
		end
	end
	-- road network: each base to its near zones, a ring through the zones, C to all
	local by = {}
	for _, z in def.zones do
		by[z.id] = z
	end
	local function p(z, dz)
		return { z.x, z.z + (dz or 0) }
	end
	local v, s = def.bases[1], def.bases[2]
	local c = by.C
	local cn, cs = if c.gap then c.gap + 40 else 0, if c.gap then -c.gap - 40 else 0
	self:road({ { v.x, v.z - 560 }, p(by.A, 60), { (by.A.x + c.x) / 2, (by.A.z + c.z) / 2 + 160 }, p(c, cn) })
	self:road({ { v.x, v.z - 560 }, p(by.B, 60), { (by.B.x + c.x) / 2, (by.B.z + c.z) / 2 + 160 }, p(c, cn) })
	self:road({ { s.x, s.z + 560 }, p(by.D, -60), { (by.D.x + c.x) / 2, (by.D.z + c.z) / 2 - 160 }, p(c, cs) })
	self:road({ { s.x, s.z + 560 }, p(by.E, -60), { (by.E.x + c.x) / 2, (by.E.z + c.z) / 2 - 160 }, p(c, cs) })
	-- flanking roads joining each forward sector to the one across the front
	local left = { by.D, by.E }
	table.sort(left, function(a, b)
		return a.x < b.x
	end)
	local near = { by.A, by.B }
	table.sort(near, function(a, b)
		return a.x < b.x
	end)
	for i = 1, 2 do
		local a, b = near[i], left[i]
		if abs(a.x - b.x) < 1100 and a.z - b.z > 700 then
			local bow = if i == 1 then -160 else 160
			self:road({ p(a, -60), { (a.x + b.x) / 2 + bow, (a.z + b.z) / 2 }, p(b, 60) })
		end
	end
	if def.urban then -- avenues joining the districts on each bank
		self:road({ p(by.A, 0), { (by.A.x + by.B.x) / 2, (by.A.z + by.B.z) / 2 - 120 }, p(by.B, -85) })
		self:road({ p(by.D, 85), { (by.D.x + by.E.x) / 2, (by.D.z + by.E.z) / 2 + 160 }, p(by.E, 60) })
	end
	self:harbours()
	self:wayside()
	self.lots, self.built = {}, {}
	self:settle()
	self:avenues()
	self:terraces()
	return self
end

-- Boats sail a lane: along the river, or parallel to the shore. Volk's end is the positive one.
function W:shore(z: number): number
	local c = self.def.coast
	return c.x + noise(z * 0.0009, self.def.seed * 13.7, 1.7) * c.wobble
end

function W:lane(s: number): (number, number)
	if self.def.river then
		-- the bridge is passed under its middle span, whatever the river does
		local b = self.span
		local z = self:river(s)
		return s, z + (b.z - z) * (1 - smooth((abs(s - b.x) - 60) / 190))
	end
	return self:shore(s) + 330, s
end

-- where each side's boats lie: {x, z, yaw} berths plus {x, z, yaw} jetties, or nil on dry maps
function W:harbours()
	local d = self.def
	if not (d.river or d.coast) then
		return
	end
	for _, z in d.zones do
		if z.kind == "bridge" then
			self.span = { x = z.x, z = z.z }
		end
	end
	self.docks, self.reach = {}, {}
	for _, team in { "Volk", "Sokol" } do
		local s = if team == "Volk" then 1 else -1
		local dock = { team = team, berths = {}, jetties = {} } :: any
		if d.river then
			-- open water ends where a road embankment crosses, or near the edge of the map
			local last = 500
			while last < Config.MAP_HALF - 420 do
				local x = last * s
				local z = self:river(x)
				if self:height(x, z) > self.sea - 7 or self:height(x, z + 45) > self.sea - 7 or self:height(x, z - 45) > self.sea - 7 then
					break
				end
				last += 20
			end
			self.reach[team] = (last - 90) * s
			for i = 0, 3 do
				local x = (last - 170 - i * 150) * s
				local z = self:river(x)
				local x2 = x - s * 40
				local tx, tz = x2 - x, self:river(x2) - z
				local m = sqrt(tx * tx + tz * tz)
				tx, tz = tx / m, tz / m
				local side = if self:river(x) < (if s == 1 then d.bases[1].z else d.bases[2].z) then 1 else -1
				-- normal pointing at the home bank
				local nx, nz = -tz, tx
				if nz * side < 0 then
					nx, nz = -nx, -nz
				end
				table.insert(dock.berths, { x + nx * 42, z + nz * 42, math.deg(math.atan2(-tx, -tz)) })
				table.insert(dock.jetties, { x + nx * 118 - tx * 75, z + nz * 118 - tz * 75, math.deg(math.atan2(nx, nz)) })
				local function off(n) -- on the line of this jetty, n studs from the middle of the river
					return x + nx * n - tx * 75, z + nz * n - tz * 75
				end
				local mx, mz = off(60)
				local dx, dz = off(80)
				dock.moor, dock.deck = { mx, mz, dock.berths[#dock.berths][3] }, { dx, dz }
			end
		else
			self.reach[team] = 1900 * s
			for i = 0, 3 do
				local z = (1300 - i * 150) * s
				table.insert(dock.berths, { self:shore(z) + 235, z, if s == 1 then 0 else 180 })
				table.insert(dock.jetties, { self:shore(z - 75 * s) + 135, z - 75 * s, -90 })
				-- the boat that lies ready: at the jetty with the deepest water ahead, bow a little out to sea
				local jz = z - 75 * s
				local tip = self:shore(jz) + 181
				local lean = math.rad(15)
				local deep = 1e9
				for ahead = 0, 480, 30 do
					deep = min(deep, self.sea - self:height(tip + 23 + math.sin(lean) * ahead, jz - s * math.cos(lean) * ahead))
				end
				if not dock.moor or deep > dock.deep then
					dock.deep = deep
					dock.moor, dock.deck = { tip + 23, jz, if s == 1 then -15 else 195 }, { tip - 5, jz }
				end
			end
		end
		dock.x, dock.z = (dock.berths[2][1] + dock.berths[3][1]) / 2, (dock.berths[2][2] + dock.berths[3][2]) / 2
		self.docks[team] = dock
	end
end

-- farms, fuel stations and camps strung along the roads, on small levelled plots
function W:wayside()
	self.sites = {}
	local d = self.def
	local kinds = if d.biome == "snow" then { "camp", "farm", "mast", "fuel" } elseif d.biome == "desert" then { "camp", "fuel", "mast", "camp" } elseif d.biome == "alpine" then { "camp", "farm", "mast" } else { "farm", "fuel", "camp", "farm", "mast" }
	for ri, r in self.roads do
		for k = 1, 3 do
			local i = clamp(floor(#r * (0.12 + 0.25 * k)), 2, #r - 1)
			local a, b = r[i], r[i + 1]
			local dx, dz = b[1] - a[1], b[2] - a[2]
			local m = max(sqrt(dx * dx + dz * dz), 0.01)
			local s = if W.hash(ri, k, d.seed) < 0.5 then -1 else 1
			local x, z = a[1] - dz / m * 125 * s, a[2] + dx / m * 125 * s
			local clear = true
			for _, zn in d.zones do
				local reach = (if zn.kind == "runway" then 1420 else zn.size) + 170
				if abs(zn.x - x) < reach and abs(zn.z - z) < (if zn.kind == "runway" then 420 else reach) then
					clear = false
				end
			end
			for _, bs in d.bases do
				if abs(bs.x - x) < 1240 and abs(bs.z - z) < 740 then
					clear = false
				end
			end
			for _, o in self.sites do
				if abs(o.x - x) + abs(o.z - z) < 460 then
					clear = false
				end
			end
			local h, pad, road = self:height(x, z)
			if clear and pad < 0.2 and road < 0.05 and h > self.sea + 14 and abs(h - a[3]) < 26 then
				-- plots stop short of the carriageway so no road crosses one
				self:pad(x, z, 62, 62, level(a[3]), 44)
				table.insert(self.sites, { x = x, z = z, y = level(a[3]), kind = kinds[(#self.sites + d.seed) % #kinds + 1], yaw = math.deg(math.atan2(a[1] - x, a[2] - z)) })
			end
		end
	end
end

-- small settlements out in the open, away from the roads: something to fight over and fly past
function W:settle()
	local d = self.def
	self.hamlets = {}
	local spots = {}
	for pass = 0, 3 do -- later passes only fill what the earlier ones left empty
		for ix = -7, 7 do
			for iz = -6, 6 do
				local a, b = W.hash(ix, iz, d.seed + 5 + pass * 10), W.hash(iz, ix, d.seed + 6 + pass * 10)
				table.insert(spots, { x = ix * 290 + (a - 0.5) * 260, z = iz * 270 + (b - 0.5) * 260, k = pass + W.hash(ix, iz, d.seed + 7) })
			end
		end
	end
	table.sort(spots, function(p, q)
		return p.k < q.k
	end)
	for _, s in spots do
		if #self.hamlets >= (if d.urban then 8 else 14) then
			break
		end
		local x, z = s.x, s.z
		local ok = true
		for _, q in d.zones do
			local rx = (if q.kind == "runway" then 1420 else q.size * 0.92) + 150
			local rz = if q.kind == "runway" then 420 else rx
			ok = ok and not (abs(q.x - x) < rx and abs(q.z - z) < rz)
		end
		for _, q in d.bases do
			ok = ok and not (abs(q.x - x) < 1260 and abs(q.z - z) < 760)
		end
		for _, q in self.sites do
			ok = ok and max(abs(q.x - x), abs(q.z - z)) > 200
		end
		for _, q in self.hamlets do
			ok = ok and (q.x - x) ^ 2 + (q.z - z) ^ 2 > 380 ^ 2
		end
		local lo, hi, mid = 1e9, -1e9, 0
		for i = -3, 3 do
			for j = -3, 3 do
				if ok then
					local h, pad, road = self:height(x + i * 45, z + j * 40)
					ok = pad < 0.35 and road < 0.02 and h > self.sea + 11
					lo, hi, mid = min(lo, h), max(hi, h), mid + h / 49
				end
			end
		end
		if ok and hi - lo < (if d.ridge then 70 else 42) then
			local y = level(mid)
			self:pad(x, z, 112, 88, y, 70)
			table.insert(self.hamlets, { x = x, z = z, y = y, k = s.k * 977 % 1, yaw = 0 })
		end
	end
end

-- Houses along every street outside the bases and districts: shoulder to shoulder in the city,
-- in loose hamlets with gaps between them everywhere else.
local LOT = 32
function W:avenues()
	local d = self.def
	local city = d.urban == true
	local hw, hd = if city then 28 else 20, 14
	for ri, r in self.roads do
		for i = 3, #r - 3 do
			for side = -1, 1, 2 do
				for row = 1, 2 do
					local a, b = r[i], r[i + 1]
					local dx, dz = b[1] - a[1], b[2] - a[2]
					local m = max(sqrt(dx * dx + dz * dz), 0.01)
					dx, dz = dx / m, dz / m
					local off = (if row == 1 then 44 elseif city then 128 else 92) * side
					local x, z = a[1] - dz * off, a[2] + dx * off
					local ok = W.hash(floor(x / 60), floor(z / 60), 7 + row) < (if row == 1 then 0.86 elseif city then 0.46 else 0.62)
					if not city then
						ok = ok and W.hash(floor(x / 340), floor(z / 340), d.seed + 11) < 0.7
					end
					for _, q in d.zones do
						local reach = if q.kind == "city" then q.size * 0.62 elseif q.kind == "runway" then 1400 else q.size + 40
						ok = ok and not (abs(q.x - x) < reach and abs(q.z - z) < (if q.kind == "runway" then 330 else reach))
					end
					for _, q in d.bases do
						ok = ok and not (abs(q.x - x) < 1120 and abs(q.z - z) < 640)
					end
					for _, q in self.sites do
						ok = ok and abs(q.x - x) + abs(q.z - z) > 150
					end
					for _, q in self.hamlets do
						ok = ok and not (abs(q.x - x) < 150 and abs(q.z - z) < 130)
					end
					local gap = if city then 64 else 50
					for _, q in self.lots do
						ok = ok and (q.x - x) ^ 2 + (q.z - z) ^ 2 > gap ^ 2
					end
					local lo, hi = 1e9, -1e9
					for sx = -1, 1 do
						for sz = -1, 1 do
							if ok then
								local px, pz = x + dx * hw * sx - dz * hd * sz, z + dz * hw * sx + dx * hd * sz
								local h = self:height(px, pz)
								lo, hi = min(lo, h), max(hi, h)
								local o = self.overlay[floor(px / CELL + 0.5) * 65536 + floor(pz / CELL + 0.5)]
								ok = not (o and o[3] < 24) -- keep off every carriageway
							end
						end
					end
					if ok and hi - lo < (if city then 11 else 7.5) and lo > self.sea + 9 then
						-- fronts face the street
						table.insert(self.lots, { x = x, z = z, y = hi + 0.4, yaw = math.deg(math.atan2(dx, dz)) + (if side == 1 then 90 else -90), row = row, k = W.hash(i, ri * 4 + side + row, d.seed) })
						for gx = floor((x - 40) / LOT), floor((x + 40) / LOT) do
							for gz = floor((z - 40) / LOT), floor((z + 40) / LOT) do
								self.built[gx * 65536 + gz] = true
							end
						end
					end
				end
			end
		end
	end
end

-- Rows of narrow houses, wall to wall, that close the gaps along the streets and add lanes
-- behind them: 1 faces the street, 2 stands back to back with it, 3 and 4 the same again
-- across a lane. Whole blocks nearest the sectors come first, the open country stays open.
local ROWS = { { 44, 1 }, { 63, -1 }, { 104, 1 }, { 123, -1 } }
function W:terraces()
	local d = self.def
	self.rows = {}
	local want = if d.urban then 300 else 330
	local all = {}
	for ri, r in self.roads do
		for side = -1, 1, 2 do
			for row, q in ROWS do
				local left = 0
				for i = 3, #r - 3 do
					local a, b = r[i], r[i + 1]
					local dx, dz = b[1] - a[1], b[2] - a[2]
					local m = max(sqrt(dx * dx + dz * dz), 0.01)
					dx, dz = dx / m, dz / m
					while left < m do
						local x, z = a[1] + dx * left - dz * q[1] * side, a[2] + dz * left + dx * q[1] * side
						local near = 1e9
						for _, zn in d.zones do
							near = min(near, max(sqrt((zn.x - x) ^ 2 + (zn.z - z) ^ 2) - zn.size, 0))
						end
						-- one block of houses shares a throw of the dice, so blocks are full or absent
						local k = W.hash(floor(x / 230), floor(z / 230), d.seed + 23)
						table.insert(all, { x = x, z = z, dx = dx, dz = dz, face = side * q[2], row = row, order = near / 420 + (row - 1) // 2 * 0.7 + k * 1.3, k = W.hash(floor(x), floor(z), ri) })
						left += 20.4
					end
					left -= m
				end
			end
		end
	end
	table.sort(all, function(p, q)
		return p.order < q.order
	end)
	local grid = {}
	local function key(x, z)
		return floor(x / 48) * 65536 + floor(z / 48)
	end
	local function mark(o)
		local k = key(o.x, o.z)
		grid[k] = grid[k] or {}
		table.insert(grid[k], o)
	end
	for _, q in self.lots do
		local a = math.rad(q.yaw)
		mark({ x = q.x, z = q.z, ux = math.cos(a), uz = -sin(a), hx = if d.urban then 29 else 20, hz = if d.urban then 15 else 13 })
	end
	local HX, HZ = 9.9, 9
	local function free(c)
		for gx = -1, 1 do
			for gz = -1, 1 do
				for _, o in grid[key(c.x + gx * 48, c.z + gz * 48)] or {} do
					local dx, dz = o.x - c.x, o.z - c.z
					local cos, sn = abs(c.dx * o.ux + c.dz * o.uz), abs(c.dx * o.uz - c.dz * o.ux)
					if abs(dx * c.dx + dz * c.dz) < HX + o.hx * cos + o.hz * sn
						and abs(dz * c.dx - dx * c.dz) < HZ + o.hx * sn + o.hz * cos
						and abs(dx * o.ux + dz * o.uz) < o.hx + HX * cos + HZ * sn
						and abs(dz * o.ux - dx * o.uz) < o.hz + HX * sn + HZ * cos then
						return false
					end
				end
			end
		end
		return true
	end
	for _, c in all do
		if #self.rows >= want then
			break
		end
		local x, z = c.x, c.z
		local ok = abs(x) < Config.MAP_HALF - 330 and abs(z) < Config.MAP_HALF - 330 and c.k > 0.05
		for _, q in d.zones do
			local reach = if q.kind == "city" then q.size * 0.66 elseif q.kind == "runway" then 1400 else q.size + 14
			ok = ok and not (abs(q.x - x) < reach and abs(q.z - z) < (if q.kind == "runway" then 330 else reach))
		end
		for _, q in d.bases do
			ok = ok and not (abs(q.x - x) < 1110 and abs(q.z - z) < 640)
		end
		for _, q in self.sites do
			ok = ok and max(abs(q.x - x), abs(q.z - z)) > 80
		end
		for _, q in self.hamlets do
			ok = ok and not (abs(q.x - x) < 126 and abs(q.z - z) < 104)
		end
		ok = ok and free(c)
		local lo, hi = 1e9, -1e9
		for sx = -1, 1 do
			for sz = -1, 1, 2 do
				if ok then
					local px, pz = x + c.dx * 10 * sx - c.dz * 9 * sz, z + c.dz * 10 * sx + c.dx * 9 * sz
					local o = self.overlay[floor(px / CELL + 0.5) * 65536 + floor(pz / CELL + 0.5)]
					ok = not (o and o[3] < 22)
					if ok then
						local h = self:height(px, pz)
						lo, hi = min(lo, h), max(hi, h)
						ok = hi - lo < 8 and lo > self.sea + 9
					end
				end
			end
		end
		if ok then
			mark({ x = x, z = z, ux = c.dx, uz = c.dz, hx = HX, hz = HZ })
			table.insert(self.rows, { x = x, z = z, y = hi + 0.3, yaw = math.deg(math.atan2(c.dx, c.dz)) + (if c.face == 1 then 90 else -90), k = c.k, row = c.row })
			for gx = floor((x - 14) / LOT), floor((x + 14) / LOT) do
				for gz = floor((z - 14) / LOT), floor((z + 14) / LOT) do
					self.built[gx * 65536 + gz] = true
				end
			end
		end
	end
end

function W:pad(x, z, hx, hz, y, blend)
	table.insert(self.pads, { x, z, hx, hz, y, blend })
end

-- centre line of the river at x
function W:river(x: number): number
	local r, s = self.def.river, self.def.seed * 13.7
	return r.z + (sin(x * r.freq + s) - sin(s)) * r.amp * smooth(abs(x) / 900) + noise(x * 0.0012, s, 0.5) * 60 * smooth(abs(x) / 900)
end

-- terrain before pads and roads
function W:raw(x: number, z: number): number
	local d = self.def
	local s = d.seed * 13.7
	local f = d.freq
	local n
	if d.ridge then
		local a = 1 - abs(noise(x * f + s, z * f, 1.3)) * 2
		local b = 1 - abs(noise(x * f * 2.1, z * f * 2.1 + s, 4.1)) * 2
		n = max(a, -0.2) ^ 1 * 0.62 + b * 0.24 * clamp(a + 0.3, 0, 1)
		-- open central valley so armour can move
		local vx = abs(x + noise(z * 0.0008, s, 2) * 700) / 2000
		local mask = smooth((vx - 0.16) / d.valley) * 0.9 + 0.1
		n = (n - 0.12) * mask
		n += noise(x * f * 5, z * f * 5, s) * 0.05 * mask
	else
		n = noise(x * f + s, z * f, 1.3) + 0.42 * noise(x * f * 2.3, z * f * 2.3 + s, 4.1) + 0.16 * noise(x * f * 5.1 + s, z * f * 5.1, 8.8)
	end
	local h = n * d.amp + noise(x * 0.011, z * 0.011, s) * d.detail + (d.lift or 0)
	if d.dunes then
		local wav = 1 - abs(noise(x * 0.0021 + z * 0.0009, z * 0.0011, s + 3))
		h += wav * wav * 34 * smooth((noise(x * 0.0004, z * 0.0004, s) + 0.25) * 2)
	end
	if d.river then
		local r = d.river
		local dist = abs(z - self:river(x))
		local bank = smooth((dist - r.width) / 260)
		local bed = d.sea - r.depth * (1 - smooth(dist / r.width)) * 0.6 - 4
		h = bed + (max(h, d.sea + 10) - bed) * bank
	end
	if d.lake then
		local dist = sqrt((x - d.lake.x) ^ 2 + (z - d.lake.z) ^ 2) + noise(x * 0.002, z * 0.002, s) * 180
		h -= (1 - smooth((dist - d.lake.r) / 320)) * (h - d.sea + 26)
	end
	if d.coast then
		local c = d.coast
		local shore = c.x + noise(z * 0.0009, s, 1.7) * c.wobble
		local off = x - shore
		if off > -700 then
			local t = smooth((off + 700) / 700)
			h = h * (1 - t) + 6 * t
			if off > 0 then
				h = 6 - off * c.slope - smooth(off / 600) * 20
				h = max(h, -90 + noise(x * 0.004, z * 0.004, s) * 12)
			end
		end
	end
	-- rim: hills climb towards the edge to frame the horizon
	local e = max(abs(x), abs(z)) - (Config.MAP_HALF - 480)
	if e > 0 and not (d.coast and x > 0) then
		h += smooth(e / 4200) * (if d.ridge then 520 elseif d.biome == "desert" then 260 else 180) * (0.6 + noise(x * 0.0007, z * 0.0007, s + 9))
	end
	return h
end

-- natural terrain plus levelled pads; smooth enough to sample every 8 studs
function W:ground(x: number, z: number)
	local h = self:raw(x, z)
	local pads = self.pads
	local onPad = 0
	for i = 1, #pads do
		local p = pads[i]
		local dx, dz = abs(x - p[1]) - p[3], abs(z - p[2]) - p[4]
		local b = p[6]
		if dx < b and dz < b then
			dx, dz = max(dx, 0), max(dz, 0)
			local dist = sqrt(dx * dx + dz * dz)
			if dist < b then
				local t = 1 - smooth(dist / b)
				h += (p[5] - h) * t
				onPad = max(onPad, t)
			end
		end
	end
	local r = self.def.river
	if r then -- no plateau may dam the channel: boats need it from end to end
		local over = abs(z - self:river(x)) - r.width
		if over < 40 then
			h = min(h, self.sea - 12 + max(over + 20, 0) * 1.1 - 14 * smooth(-over / r.width * 1.6))
		end
	end
	return h, onPad
end

function W:cut(x: number, z: number, h: number)
	local o = self.overlay[floor(x / CELL + 0.5) * 65536 + floor(z / CELL + 0.5)]
	if o then
		return h + (o[1] - h) * o[2], o[2]
	end
	return h, 0
end

function W:height(x: number, z: number)
	local h, onPad = self:ground(x, z)
	local y, road = self:cut(x, z, h)
	return y, onPad, road
end

function W:road(points)
	-- Catmull-Rom centreline sampled every 16 studs, graded, then rasterised
	local pts = {}
	for i = 1, #points - 1 do
		local a, b, c, d = points[max(1, i - 1)], points[i], points[i + 1], points[min(#points, i + 2)]
		local n = max(2, floor(sqrt((c[1] - b[1]) ^ 2 + (c[2] - b[2]) ^ 2) / 16))
		for k = 0, n - 1 do
			local t = k / n
			local t2, t3 = t * t, t * t * t
			local function cr(q)
				return 0.5 * (2 * b[q] + (c[q] - a[q]) * t + (2 * a[q] - 5 * b[q] + 4 * c[q] - d[q]) * t2 + (3 * b[q] - a[q] - 3 * c[q] + d[q]) * t3)
			end
			table.insert(pts, { cr(1), cr(2) })
		end
	end
	table.insert(pts, points[#points])
	for _, p in pts do
		p[3] = max((self:height(p[1], p[2])), self.sea + 8)
	end
	for pass = 1, 900 do -- relax until the grade is drivable
		local worst = 0
		for i = 2, #pts - 1 do
			pts[i][3] = (pts[i - 1][3] + pts[i][3] * 2 + pts[i + 1][3]) / 4
			worst = max(worst, abs(pts[i][3] - pts[i - 1][3]))
		end
		if pass >= 26 and worst < 16 * 0.3 then
			break
		end
	end
	table.insert(self.roads, pts)
	local half, blend = 17, 46
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local l2 = dx * dx + dz * dz
		local x0, x1 = floor((min(a[1], b[1]) - half - blend) / CELL), floor((max(a[1], b[1]) + half + blend) / CELL) + 1
		local z0, z1 = floor((min(a[2], b[2]) - half - blend) / CELL), floor((max(a[2], b[2]) + half + blend) / CELL) + 1
		for ix = x0, x1 do
			for iz = z0, z1 do
				local px, pz = ix * CELL, iz * CELL
				local t = clamp(((px - a[1]) * dx + (pz - a[2]) * dz) / l2, 0, 1)
				local ox, oz = px - a[1] - dx * t, pz - a[2] - dz * t
				local dist = sqrt(ox * ox + oz * oz)
				if dist < half + blend then
					local w = 1 - smooth((dist - half) / blend)
					local key = ix * 65536 + iz
					local cur = self.overlay[key]
					if not cur or w > cur[2] then
						self.overlay[key] = { a[3] + (b[3] - a[3]) * t, w, dist }
					end
				end
			end
		end
	end
end

-- Patchwork farmland: returns the crop hash of the field at x,z, or nil on a boundary strip
function W:field(x, z)
	if not self.def.fields then
		return nil
	end
	local u, v = x * 0.94 + z * 0.34, z * 0.94 - x * 0.34
	local fu, fv = floor(u / 420), floor(v / 270)
	if u - fu * 420 < 16 or v - fv * 270 < 16 then
		return nil
	end
	local k = W.hash(fu, fv, 19)
	return if k < 0.5 then k else nil
end

-- Surface material name for a column
function W:material(x, z, h, slope, onPad, road)
	local b = self.def.biome
	local n = noise(x * 0.018, z * 0.018, 3.3) + 0.4 * noise(x * 0.07, z * 0.07, 6.1)
	if road > 0.97 then
		return if b == "snow" then "Ground" elseif b == "desert" then "Ground" else "Asphalt"
	elseif road > 0.6 then
		return if b == "snow" then "Snow" elseif b == "desert" then "Sand" else "Ground"
	end
	if h < self.sea + 5 and b ~= "snow" and b ~= "desert" then
		return if h < self.sea - 6 then "Mud" else "Sand"
	end
	if b == "snow" then
		if h < self.sea + 2 then
			return "Ice"
		end
		return if slope > 1.1 then "Rock" elseif slope > 0.8 and n > 0 then "Slate" else "Snow"
	elseif b == "desert" then
		return if slope > 1.0 then "Sandstone" elseif slope > 0.62 and n > -0.1 then "Sandstone" elseif n > 0.42 then "Ground" else "Sand"
	elseif b == "alpine" then
		if slope > 0.95 then
			return if h > 430 and n > 0.2 then "Snow" else "Rock"
		elseif h > 400 + n * 90 then
			return "Snow"
		elseif slope > 0.7 then
			return "Slate"
		end
		return if h > 260 + n * 60 then "Ground" else "Grass"
	elseif b == "steppe" then
		return if slope > 0.8 then "Slate" elseif n > 0.5 then "Ground" elseif n < -0.35 then "LeafyGrass" else "Grass"
	end
	if slope > 0.95 then
		return "Rock"
	end
	local crop = if slope < 0.3 and onPad < 0.1 then self:field(x, z) else nil
	if crop then
		return if crop < 0.2 then "Mud" elseif crop < 0.34 then "LeafyGrass" else "Ground"
	end
	return if n > 0.55 then "Ground" elseif n < -0.3 then "LeafyGrass" else "Grass"
end

-- Trees and rocks for one 256-stud chunk; ids are stable so destruction replicates by id.
W.CHUNK = 256
function W:scatter(cx: number, cz: number, density: number?)
	local out = {}
	local d = self.def
	local step = 22
	local n = floor(W.CHUNK / step)
	local kinds = d.trees
	local x0, z0 = cx * W.CHUNK, cz * W.CHUNK
	for i = 0, n - 1 do
		for j = 0, n - 1 do
			local gx, gz = cx * n + i, cz * n + j
			local r = W.hash(gx, gz, Config.TREE_SEED)
			local r2 = W.hash(gx, gz, 77)
			local x, z = x0 + (i + 0.15 + r * 0.7) * step, z0 + (j + 0.15 + r2 * 0.7) * step
			local f = noise(x * 0.0016 + d.seed, z * 0.0016, 2.2) + 0.45 * noise(x * 0.006, z * 0.006, d.seed)
			local cover = clamp((f + d.forest * 0.75 - 0.32) * 2.6, 0, 1)
			local roll = W.hash(gx, gz, 991)
			local isRock = roll > 0.988
			if (roll < cover * 0.8 + 0.006 or isRock) and (not density or W.hash(gx, gz, 5) < density) then
				local h, pad, road = self:height(x, z)
				if pad < 0.35 and road < 0.02 and h > self.sea + 7 and not self:field(x, z) and not self.built[floor(x / LOT) * 65536 + floor(z / LOT)] then
					local hx = self:height(x + 6, z)
					local hz = self:height(x, z + 6)
					local slope = sqrt((hx - h) ^ 2 + (hz - h) ^ 2) / 6
					local treeline = if d.biome == "alpine" then 400 else 1e9
					if isRock or (slope < 0.75 and h < treeline) then
						local kind = if isRock then "rock" else kinds[1 + floor(W.hash(gx, gz, 31) * #kinds)]
						table.insert(out, { id = gx * 65536 + gz, x = x, y = h - 0.6, z = z, s = 0.72 + W.hash(gx, gz, 13) * 0.65, yaw = r * 6.283, kind = kind })
					end
				end
			end
		end
	end
	return out
end

return W
