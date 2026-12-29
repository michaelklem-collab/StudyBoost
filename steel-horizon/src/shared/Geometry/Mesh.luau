--!nonstrict
--!native
--!optimize 2
-- Procedural mesh builder. Everything is authored in metres, in vehicle space
-- (+X right, +Y up, -Z forward). Primitives only emit triangles; winding, normals
-- and UVs are all solved once in Model:finish(), so model files stay declarative.

local Mesh = {}
Mesh.__index = Mesh

local V = vector.create
local floor, abs, cos, sin, pi, min, max = math.floor, math.abs, math.cos, math.sin, math.pi, math.min, math.max
Mesh.V = V
Mesh.simple = false -- true: record blocks, cylinders and plates instead of triangles (no Mesh API)
Mesh.pause = nil :: (() -> ())? -- the client sets this so that building a model never holds up a frame

function Mesh.new()
	local self = setmetatable({}, Mesh)
	self.nodes = {}
	self.order = {}
	self.attach = {}
	self.tris = {} -- [node][material] = flat list of vectors, 3 per triangle
	self.offset = V(0, 0, 0)
	self.right, self.up, self.back = V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)
	self.pos = V(0, 0, 0)
	self.detail = 1
	self.simple = Mesh.simple
	self.solids = {} -- [node][material] = list of solids, see "solids" below
	self.material = "body"
	self:node("hull")
	return self
end

-- Declare a rigid node (turret, rudder, wheel...) and make it current.
function Mesh:node(name: string, pivot: vector?, axis: vector?, parent: string?)
	local n = self.nodes[name]
	if not n then
		n = {
			name = name,
			pivot = self:point(pivot or V(0, 0, 0)),
			axis = vector.normalize(self:dir(axis or V(1, 0, 0))),
			parent = if name == "hull" then nil else (parent or "hull"),
		}
		self.nodes[name] = n
		self.tris[name] = {}
		self.solids[name] = {}
		table.insert(self.order, name)
	end
	self.current = name
	return self
end

function Mesh:mat(name: string)
	self.material = name
	return self
end

function Mesh:segs(n: number): number
	return max(4, floor(n * self.detail + 0.5))
end

function Mesh:dir(p)
	return self.right * p.x + self.up * p.y + self.back * p.z
end

function Mesh:point(p)
	return self.pos + self:dir(p) + self.offset
end

function Mesh:mark(name: string, p, d)
	self.attach[name] = { pos = self:point(p), dir = vector.normalize(self:dir(d or V(0, 0, -1))), node = self.current }
	return self
end

-- Run fn inside a local frame. rot is {x,y,z} degrees applied Y*X*Z.
function Mesh:at(p, rot, fn, scale: number?)
	local r0, u0, b0, p0 = self.right, self.up, self.back, self.pos
	local rx, ry, rz = 0, 0, 0
	if rot then
		rx, ry, rz = math.rad(rot[1] or 0), math.rad(rot[2] or 0), math.rad(rot[3] or 0)
	end
	local cx, sx, cy, sy, cz, sz = cos(rx), sin(rx), cos(ry), sin(ry), cos(rz), sin(rz)
	local s = scale or 1
	local r = V(cy * cz + sy * sx * sz, cx * sz, -sy * cz + cy * sx * sz) * s
	local u = V(-cy * sz + sy * sx * cz, cx * cz, sy * sz + cy * sx * cz) * s
	local b = V(sy * cx, -sx, cy * cx) * s
	self.pos = p0 + self:dir(p)
	self.right, self.up, self.back = r0 * r.x + u0 * r.y + b0 * r.z, r0 * u.x + u0 * u.y + b0 * u.z, r0 * b.x + u0 * b.y + b0 * b.z
	fn()
	self.right, self.up, self.back, self.pos = r0, u0, b0, p0
	return self
end

-- Run fn twice: side = 1 (right, +X) then side = -1 mirrored. "R"/"L" is passed for node names.
function Mesh:mirror(fn)
	local mat, cur = self.material, self.current
	fn(1, "R")
	self.material, self.current = mat, cur -- both halves start from the same state
	local r0, p0 = self.right, self.pos
	self.right = -r0
	fn(-1, "L")
	self.right, self.pos = r0, p0
	return self
end

-- Emit triangles in local space. Closed solids are flipped to face outwards.
function Mesh:emit(list, orient: boolean?, hidden)
	if Mesh.pause then
		Mesh.pause()
	end
	if self.simple then
		for i = 1, #list, 3 do
			self:plate({ self:point(list[i]), self:point(list[i + 1]), self:point(list[i + 2]) }, nil, 0.02)
		end
		return self
	end
	local bucket = self.tris[self.current]
	local out = bucket[self.material]
	if not out then
		out = {}
		bucket[self.material] = out
	end
	local n = #list
	local w = table.create(n)
	for i = 1, n do
		w[i] = self:point(list[i])
	end
	local flip = false
	if orient ~= false then
		local ref = w[1]
		local vol = 0
		for i = 1, n, 3 do
			vol += vector.dot(w[i] - ref, vector.cross(w[i + 1] - ref, w[i + 2] - ref))
		end
		if hidden then
			for i = 1, #hidden, 3 do
				local a, b, c = self:point(hidden[i]), self:point(hidden[i + 1]), self:point(hidden[i + 2])
				vol += vector.dot(a - ref, vector.cross(b - ref, c - ref))
			end
		end
		flip = vol < 0
	end
	local k = #out
	for i = 1, n, 3 do
		local a, b, c = w[i], w[i + 1], w[i + 2]
		if vector.magnitude(vector.cross(b - a, c - a)) > 1e-7 then
			if flip then
				b, c = c, b
			end
			out[k + 1], out[k + 2], out[k + 3] = a, b, c
			k += 3
		end
	end
	return self
end

-- ---------------------------------------------------------------- solids
-- Without the Mesh API a vehicle is built from ordinary parts. In that mode primitives are
-- recorded as {k = "box"|"cyl"|"ball"|"plate", ...} in vehicle space; the client turns each
-- one into one to three parts, so nothing is ever left out.

function Mesh:record(s)
	local b = self.solids[self.current]
	local list = b[self.material]
	if not list then
		list = {}
		b[self.material] = list
	end
	table.insert(list, s)
end

-- flat polygon of world-space points; n is its outward normal, t its thickness inwards (m)
function Mesh:plate(pts, n, t: number)
	local clean = {}
	for i, p in pts do
		if vector.magnitude(p - pts[i % #pts + 1]) > 0.004 then
			table.insert(clean, p)
		end
	end
	if #clean < 3 then
		return
	end
	local area = V(0, 0, 0)
	local longest = 0
	for i = 1, #clean do
		local a, b = clean[i], clean[i % #clean + 1]
		area += vector.cross(a - clean[1], b - clean[1])
		longest = max(longest, vector.magnitude(b - a))
	end
	local size = vector.magnitude(area) / 2
	if size < 0.0012 or size / longest < 0.012 then -- slivers nobody could see
		return
	end
	local unit = area / (size * 2)
	if n and vector.dot(unit, n) < 0 then
		unit = -unit
	end
	self:record({ k = "plate", pts = clean, n = unit, t = t, both = n == nil })
end

-- rings of a loft as plates, or as one block when that is what they are
function Mesh:shell(rings, caps, open)
	local w = {}
	for i, r in rings do
		w[i] = table.create(#r)
		for j, p in r do
			w[i][j] = self:point(p)
		end
	end
	local n = #w[1]
	caps = caps or "both"
	if n == 4 and not open then
		local solid = #w == 2 and caps == "both"
		if solid or self.material == "track" then
			for i = 1, #w - 1 do
				local A, B = w[i], w[i + 1]
				local x, y, z = A[2] - A[1], A[4] - A[1], B[1] - A[1]
				local lx, ly, lz = vector.magnitude(x), vector.magnitude(y), vector.magnitude(z)
				local square = lx > 1e-4 and ly > 1e-4 and lz > 1e-4 and abs(vector.dot(x, y)) < 0.02 * lx * ly and abs(vector.dot(x, z)) < 0.02 * lx * lz and abs(vector.dot(y, z)) < 0.02 * ly * lz and vector.magnitude(A[1] + x + y + z - B[3]) < 0.03 * (lx + ly + lz)
				if square or not solid then
					local c = V(0, 0, 0)
					for j = 1, 4 do
						c += (A[j] + B[j]) / 8
					end
					self:record({ k = "box", c = c, x = x, y = if square then y else vector.cross(z, x) / (lz * lx) * ly, z = z })
				else
					solid = false
				end
			end
			if solid or self.material == "track" then
				return self
			end
		end
	end
	-- outward side, from the signed volume of the closed shape
	local ref, vol = w[1][1], 0
	local function tri(a, b, c)
		vol += vector.dot(a - ref, vector.cross(b - ref, c - ref))
	end
	local last = if open then n - 1 else n
	for i = 1, #w - 1 do
		local A, B = w[i], w[i + 1]
		for j = 1, last do
			local q = j % n + 1
			tri(A[j], A[q], B[q])
			tri(A[j], B[q], B[j])
		end
	end
	for j = 2, n - 1 do
		tri(w[1][1], w[1][j + 1], w[1][j])
		tri(w[#w][1], w[#w][j], w[#w][j + 1])
	end
	local s = if vol < 0 then -1 else 1
	for i = 1, #w - 1 do
		local A, B = w[i], w[i + 1]
		for j = 1, last do
			local q = j % n + 1
			local a, b, c, d = A[j], A[q], B[q], B[j]
			local nn = vector.cross(c - a, d - b) * s
			local m = vector.magnitude(nn)
			if m > 1e-5 then
				nn /= m
				local mid = (a + b + c + d) / 4
				local bend = max(abs(vector.dot(a - mid, nn)), abs(vector.dot(b - mid, nn)))
				local span = max(vector.magnitude(c - a), vector.magnitude(d - b))
				if bend > 0.015 + span * 0.012 then
					self:plate({ a, b, c }, nn, 0.04)
					self:plate({ a, c, d }, nn, 0.04)
				else
					self:plate({ a, b, c, d }, nn, 0.04)
				end
			end
		end
	end
	local along = w[#w][1] - w[1][1]
	for e = 1, 2 do
		if caps == "both" or (caps == "front" and e == 1) or (caps == "back" and e == 2) then
			local ring = if e == 1 then w[1] else w[#w]
			local area = V(0, 0, 0)
			for j = 2, n - 1 do
				area += vector.cross(ring[j] - ring[1], ring[j + 1] - ring[1])
			end
			if vector.magnitude(area) > 1e-5 then
				local nn = vector.normalize(area) * (if e == 1 then -s else s)
				self:plate(ring, nn, 0.03)
			end
		end
	end
	_ = along
	return self
end

-- a round bar in local space; hollow or strongly tapered ones become plates instead
function Mesh:bar(a, b, r1: number, r2: number, caps: string?)
	local len, big = vector.magnitude(b - a), max(r1, r2)
	local k = vector.magnitude(self.right)
	if max(len, big * 2) * k < 0.05 or len < 1e-4 then
		return self
	end
	local hollow = caps == "none" and big * k > 0.12
	if not hollow and (min(r1, r2) > big * 0.72 or big * k < 0.12) then
		local parts = if min(r1, r2) > big * 0.72 then 1 else 3
		for i = 1, parts do
			local p, q = a + (b - a) * ((i - 1) / parts), a + (b - a) * (i / parts)
			self:record({ k = "cyl", a = self:point(p), b = self:point(q), r = (r1 + (r2 - r1) * (i - 0.5) / parts) * k })
		end
		return self
	end
	return nil
end

local function fan(list, ring, reverse)
	local c = V(0, 0, 0)
	for _, p in ring do
		c += p
	end
	c /= #ring
	local k, n = #list, #ring
	for i = 1, n do
		local a, b = ring[i], ring[i % n + 1]
		if reverse then
			a, b = b, a
		end
		list[k + 1], list[k + 2], list[k + 3] = c, a, b
		k += 3
	end
end

-- Skin a list of rings (equal point counts). caps: "both" (default), "front", "back", "none".
function Mesh:loft(rings, caps: string?, open: boolean?)
	if self.simple then
		if Mesh.pause then
			Mesh.pause()
		end
		return self:shell(rings, caps, open)
	end
	local list, hidden = {}, {}
	local n = #rings[1]
	local k = 0
	local lastj = if open then n - 1 else n
	for i = 1, #rings - 1 do
		local A, B = rings[i], rings[i + 1]
		for j = 1, lastj do
			local j2 = j % n + 1
			local a, b, c, d = A[j], A[j2], B[j2], B[j]
			list[k + 1], list[k + 2], list[k + 3], list[k + 4], list[k + 5], list[k + 6] = a, b, c, a, c, d
			k += 6
		end
	end
	caps = caps or "both"
	fan(if caps == "both" or caps == "front" then list else hidden, rings[1], true)
	fan(if caps == "both" or caps == "back" then list else hidden, rings[#rings], false)
	return self:emit(list, true, hidden)
end

-- Super-elliptic ring in the XY plane at depth z. n=2 round, 1.3 chined, 6 boxy.
function Mesh.ring(cx, cy, z, w, top, bot, n, nb, segs)
	local out = table.create(segs)
	n = n or 2
	nb = nb or n
	for i = 0, segs - 1 do
		local t = i / segs * 2 * pi
		local c, s = cos(t), sin(t)
		local e = 2 / (if s >= 0 then n else nb)
		local x = w * (if c >= 0 then 1 else -1) * abs(c) ^ e
		local y = (if s >= 0 then top else bot) * (if s >= 0 then 1 else -1) * abs(s) ^ e
		out[i + 1] = V(cx + x, cy + y, z)
	end
	return out
end

-- Stations {z, cy, halfWidth, top, bottom, nTop, nBottom, cx} splined into a smooth body.
function Mesh.stations(list, step: number?)
	local out = {}
	local function g(i, k, d)
		local v = list[i][k]
		return if v == nil then d else v
	end
	local function cr(a, b, c, d, t)
		local t2 = t * t
		return 0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (3 * b - a - 3 * c + d) * t2 * t)
	end
	local defaults = { 0, 0, 0, 0, 0, 2, 2, 0 }
	for i = 1, #list - 1 do
		local a, d = max(1, i - 1), min(#list, i + 2)
		local span = list[i + 1][1] - list[i][1]
		local steps = if list[i].hard then 1 else max(1, floor(span / (step or 0.7) + 0.5))
		for s = 0, steps - 1 do
			local t = s / steps
			local st = {}
			for k = 1, 8 do
				local df = defaults[k]
				local p1, p2 = g(i, k, df), g(i + 1, k, df)
				local v = cr(if list[i].hard or list[a].hard then p1 else g(a, k, df), p1, p2, g(d, k, df), t)
				-- keep monotone between stations so bodies never bulge
				st[k] = math.clamp(v, min(p1, p2), max(p1, p2))
			end
			if s == 0 then
				st.pit = list[i].pit
			else
				st.pit = if list[i].pit and list[i + 1].pit then list[i].pit else nil
			end
			table.insert(out, st)
		end
	end
	local last = list[#list]
	local st = {}
	for k = 1, 8 do
		st[k] = if last[k] == nil then defaults[k] else last[k]
	end
	st.pit = last.pit
	table.insert(out, st)
	return out
end

function Mesh:body(list, segs: number, caps: string?, step: number?)
	local rings = {}
	local n = self:segs(segs)
	n += n % 2
	if self.simple then
		n = max(n, 8)
	end
	for _, s in Mesh.stations(list, (step or 0.7) / self.detail) do
		local r = Mesh.ring(s[8], s[2], s[1], s[3], s[4], s[5], s[6], s[7], n)
		if s.pit then -- sink the top of the ring to make a cockpit tub
			for i, p in r do
				if p.y > s[2] and abs(p.x - s[8]) < s[3] * 0.86 then
					r[i] = V(p.x, s[2] + s[4] - s.pit, p.z)
				end
			end
		end
		table.insert(rings, r)
	end
	return self:loft(rings, caps)
end

function Mesh:box(c, size, taper)
	if self.simple and max(size.x, size.y, size.z) * vector.magnitude(self.right) < (if self.fine then 0.02 else 0.05) then
		return self
	end
	if self.simple and (not taper or min(taper[1], taper[2]) > 0.85) then
		self:record({ k = "box", c = self:point(c), x = self:dir(V(size.x, 0, 0)), y = self:dir(V(0, size.y, 0)), z = self:dir(V(0, 0, size.z)) })
		return self
	end
	local hx, hy, hz = size.x / 2, size.y / 2, size.z / 2
	local tx, tz = 1, 1
	if taper then
		tx, tz = taper[1], taper[2]
	end
	local r1 = { V(-hx, -hy, -hz), V(hx, -hy, -hz), V(hx, -hy, hz), V(-hx, -hy, hz) }
	local r2 = { V(-hx * tx, hy, -hz * tz), V(hx * tx, hy, -hz * tz), V(hx * tx, hy, hz * tz), V(-hx * tx, hy, hz * tz) }
	for i = 1, 4 do
		r1[i] += c
		r2[i] += c
	end
	return self:loft({ r1, r2 })
end

local function basis(d)
	local ref = if abs(d.y) > 0.9 then V(0, 0, 1) else V(0, 1, 0)
	local a = vector.normalize(vector.cross(ref, d))
	return a, vector.cross(d, a)
end

function Mesh:cyl(a, b, r1: number, r2: number?, segs: number?, caps: string?)
	r2 = r2 or r1
	if self.simple and self:bar(a, b, r1, r2 :: number, caps) then
		return self
	end
	local d = vector.normalize(b - a)
	local u, v = basis(d)
	local n = if self.simple then 8 else self:segs(segs or 12)
	local A, B = {}, {}
	for i = 0, n - 1 do
		local t = i / n * 2 * pi
		local o = u * cos(t) + v * sin(t)
		A[i + 1], B[i + 1] = a + o * r1, b + o * r2
	end
	return self:loft({ A, B }, caps)
end

-- Revolve profile {{along, radius}...} around the axis from a in direction d.
function Mesh:lathe(a, d, profile, segs: number?, caps: string?)
	d = vector.normalize(d)
	if self.simple then
		-- stacked discs where the outline is nearly straight, plates where it is a cone
		local i = 1
		while i < #profile do
			local z0, r0 = profile[i][1], profile[i][2]
			local z1, r1 = profile[i + 1][1], profile[i + 1][2]
			while i + 1 < #profile and abs(profile[i + 2][2] - r0) < 0.06 * max(r0, 0.02) and abs(r1 - r0) < 0.06 * max(r0, 0.02) and (profile[i + 2][1] - z1) * (z1 - z0) >= 0 do
				i += 1
				z1, r1 = profile[i + 1][1], profile[i + 1][2]
			end
			if abs(r1 - r0) < 1.2 * abs(z1 - z0) or (caps == "none" and max(r0, r1) > 0.12) then
				self:cyl(a + d * z0, a + d * z1, r0, r1, 8, if caps == "none" then "none" else "both")
			end
			i += 1
		end
		return self
	end
	local u, v = basis(d)
	local n = self:segs(segs or 16)
	local rings = {}
	for _, p in profile do
		local r = {}
		for i = 0, n - 1 do
			local t = i / n * 2 * pi
			r[i + 1] = a + d * p[1] + (u * cos(t) + v * sin(t)) * p[2]
		end
		table.insert(rings, r)
	end
	return self:loft(rings, caps)
end

function Mesh:ball(c, rx, ry, rz, segs: number?)
	if self.simple then
		self:record({ k = "ball", c = self:point(c), x = self:dir(V(rx * 2, 0, 0)), y = self:dir(V(0, ry * 2, 0)), z = self:dir(V(0, 0, rz * 2)) })
		return self
	end
	local n = self:segs(segs or 12)
	local rings = {}
	local m = max(3, n // 2)
	for i = 0, m do
		local t = -pi / 2 + pi * i / m
		local k = max(cos(t), 0.001)
		table.insert(rings, Mesh.ring(c.x, c.y, c.z + rz * sin(t), rx * k, ry * k, ry * k, 2, 2, n))
	end
	return self:loft(rings, "none")
end

-- Extrude a 2D outline. plane "x": outline is (z,y) extruded along x, etc.
function Mesh:prism(outline, plane: string, a: number, b: number)
	local A, B = {}, {}
	for i, p in outline do
		if plane == "x" then
			A[i], B[i] = V(a, p[2], p[1]), V(b, p[2], p[1])
		elseif plane == "y" then
			A[i], B[i] = V(p[1], a, p[2]), V(p[1], b, p[2])
		else
			A[i], B[i] = V(p[1], p[2], a), V(p[1], p[2], b)
		end
	end
	return self:loft({ A, B })
end

-- Hull between two outlines of (x,y) at z=a and z=b: handy for faceted armour.
function Mesh:frustum(A, za, B, zb)
	local r1, r2 = {}, {}
	for i, p in A do
		r1[i] = V(p[1], p[2], za)
		r2[i] = V(B[i][1], B[i][2], zb)
	end
	return self:loft({ r1, r2 })
end

-- ---------------------------------------------------------------- lifting surfaces

local profile = { 0, 0.03, 0.1, 0.25, 0.45, 0.65, 0.85, 1 }
local function thick(c)
	c = math.clamp(c, 0, 1)
	return 5 * (0.2969 * math.sqrt(c) - 0.126 * c - 0.3516 * c * c + 0.2843 * c ^ 3 - 0.1036 * c ^ 4)
end

-- w = {root=V, tip=V (leading edge points), cr, ct (chords), t (thickness ratio), n (surface normal)}
function Mesh:foil(w, e0: number, e1: number, c0: number, c1: number, shrink: number?)
	local cs = { c0 }
	for _, c in profile do
		if c > c0 + 0.015 and c < c1 - 0.015 then
			table.insert(cs, c)
		end
	end
	table.insert(cs, c1)
	local nrm = w.n or V(0, 1, 0)
	if self.simple then -- one flat panel as thick as the aerofoil
		local t = 0
		for _, c in cs do
			t = max(t, thick(c))
		end
		t = max(0.045, t * 1.5 * (w.t or 0.045) * (shrink or 1) * (w.cr + (w.ct - w.cr) * (e0 + e1) / 2))
		local up = nrm * (t / 2)
		local pts = {}
		for i, q in { { e0, c0 }, { e1, c0 }, { e1, c1 }, { e0, c1 } } do
			pts[i] = self:point(Mesh.foilPoint(w, q[1], q[2]) + up)
		end
		self:plate(pts, self:dir(nrm), t)
		return self
	end
	local rings = {}
	for _, e in { e0, e1 } do
		local le = w.root + (w.tip - w.root) * e
		local chord = w.cr + (w.ct - w.cr) * e
		local t = (w.t or 0.045) * (1 + ((w.tt or 0.8) - 1) * e) * (shrink or 1)
		local r = {}
		for _, c in cs do
			table.insert(r, le + V(0, 0, chord * c) + nrm * (thick(c) * t * chord + 0.004))
		end
		for i = #cs, 1, -1 do
			table.insert(r, le + V(0, 0, chord * cs[i]) - nrm * (thick(cs[i]) * t * chord + 0.004))
		end
		table.insert(rings, r)
	end
	return self:loft(rings)
end

function Mesh.foilPoint(w, e: number, c: number)
	return w.root + (w.tip - w.root) * e + V(0, 0, (w.cr + (w.ct - w.cr) * e) * c)
end

-- Fixed surface with moving trailing/leading pieces: parts = {{name, e0, e1, c0, c1}...}
function Mesh:wing(w, parts, side: string)
	local home = self.current
	local hinge = 1
	local lead = 0
	for _, p in parts do
		if p[4] > 0.4 then
			hinge = min(hinge, p[4])
		else
			lead = max(lead, p[5])
		end
	end
	local edges = { 0, 1 }
	for _, p in parts do
		table.insert(edges, p[2])
		table.insert(edges, p[3])
	end
	table.sort(edges)
	for i = 1, #edges - 1 do
		local e0, e1 = edges[i], edges[i + 1]
		if e1 - e0 > 0.002 then
			local m = (e0 + e1) / 2
			local c0, c1 = 0, 1
			for _, p in parts do
				if m > p[2] and m < p[3] then
					if p[4] > 0.4 then
						c1 = p[4] - 0.006
					else
						c0 = p[5] + 0.004
					end
				end
			end
			self:foil(w, e0, e1, c0, c1)
		end
	end
	for _, p in parts do
		local h = if p[4] > 0.4 then p[4] else p[5]
		local a, b = Mesh.foilPoint(w, p[2], h), Mesh.foilPoint(w, p[3], h)
		self:node(p[1] .. side, a, b - a, home)
		self:foil(w, p[2] + 0.004, p[3] - 0.004, p[4], p[5], 0.97)
	end
	self.current = home
	return self
end

-- Moves whatever lies in a region of the hull into a node of its own, so that it can break off.
-- test gets the centre of a triangle or solid, in final coordinates.
function Mesh:split(name: string, pivot, test)
	local offset, pos = self.offset, self.pos
	self.offset, self.pos = V(0, 0, 0), V(0, 0, 0)
	self:node(name, pivot)
	self.offset, self.pos = offset, pos
	self.current = "hull"
	for mat, list in self.tris.hull do
		local keep, move = {}, {}
		for i = 1, #list, 3 do
			local to = if test((list[i] + list[i + 1] + list[i + 2]) / 3) then move else keep
			table.insert(to, list[i])
			table.insert(to, list[i + 1])
			table.insert(to, list[i + 2])
		end
		self.tris.hull[mat] = keep
		if #move > 0 then
			self.tris[name][mat] = move
		end
	end
	for mat, list in self.solids.hull do
		local keep, move = {}, {}
		for _, s in list do
			local c
			if s.k == "plate" then
				c = V(0, 0, 0)
				for _, p in s.pts do
					c += p / #s.pts
				end
			elseif s.k == "cyl" then
				c = (s.a + s.b) / 2
			else
				c = s.c
			end
			table.insert(if test(c) then move else keep, s)
		end
		self.solids.hull[mat] = keep
		if #move > 0 then
			self.solids[name][mat] = move
		end
	end
	return self
end

-- fore and aft ends of the painted hull
function Mesh:extent(): (number, number)
	local lo, hi = 1e9, -1e9
	for _, p in self.tris.hull.body or {} do
		lo, hi = min(lo, p.z), max(hi, p.z)
	end
	for _, s in self.solids.hull.body or {} do
		local z = if s.k == "plate" then s.pts[1].z elseif s.k == "cyl" then s.a.z else s.c.z
		lo, hi = min(lo, z), max(hi, z)
	end
	return lo, hi
end

-- ---------------------------------------------------------------- finishing

-- Livery atlas: four planar views (top, bottom, right, left) stacked vertically.
Mesh.ATLAS = { top = { 0, 0.3 }, bottom = { 0.3, 0.52 }, right = { 0.52, 0.76 }, left = { 0.76, 1 } }

function Mesh:finish(uvBounds)
	if self.simple then
		return self:finishSolids()
	end
	local lo, hi = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for _, mats in self.tris do
		for m, list in mats do
			if m == "body" then
				for _, p in list do
					lo, hi = vector.min(lo, p), vector.max(hi, p)
				end
			end
		end
	end
	if uvBounds then
		lo, hi = uvBounds[1], uvBounds[2]
	end
	local halfW = max(abs(lo.x), abs(hi.x))
	local bounds = { z0 = lo.z, z1 = hi.z, y0 = lo.y, y1 = hi.y, w = halfW }
	local lenZ, lenY = max(hi.z - lo.z, 0.01), max(hi.y - lo.y, 0.01)
	local A = Mesh.ATLAS
	local CREASE = cos(math.rad(38))
	local out = { nodes = {}, order = self.order, attach = self.attach, tracks = self.tracks, bounds = bounds, triangles = 0 }
	for _, name in self.order do
		local n = self.nodes[name]
		local meshes = {}
		for m, list in self.tris[name] do
			local count = #list
			if count == 0 then
				continue
			end
			local fnrm = table.create(count // 3)
			local at = {}
			local keys = table.create(count)
			for i = 1, count, 3 do
				if i % 900 == 1 and Mesh.pause then
					Mesh.pause()
				end
				local a, b, c = list[i], list[i + 1], list[i + 2]
				local nn = vector.cross(b - a, c - a) -- area weighted
				local f = (i + 2) // 3
				fnrm[f] = nn
				for q = 0, 2 do
					local p = list[i + q]
					local key = floor(p.x * 800 + 0.5) * 73856093 + floor(p.y * 800 + 0.5) * 19349663 + floor(p.z * 800 + 0.5) * 83492791
					keys[i + q] = key
					local l = at[key]
					if l then
						table.insert(l, f)
					else
						at[key] = { f }
					end
				end
			end
			local pos, nrm, uv, idx = {}, {}, {}, {}
			local seen = {}
			local count2 = 0
			local cmin, cmax = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
			for i = 1, count do
				if i % 300 == 1 and Mesh.pause then
					Mesh.pause()
				end
				local f = (i + 2) // 3
				local fu = vector.normalize(fnrm[f])
				local sum = V(0, 0, 0)
				for _, g in at[keys[i]] do
					local gn = fnrm[g]
					if vector.dot(vector.normalize(gn), fu) > CREASE then
						sum += gn
					end
				end
				local nn = if vector.magnitude(sum) > 1e-9 then vector.normalize(sum) else fu
				local p = list[i]
				local u, v, view = 0, 0, 0
				if m == "body" then
					u = (p.z - lo.z) / lenZ
					if abs(fu.y) > 0.5 then
						local top = fu.y > 0
						local r = if top then A.top else A.bottom
						view = if top then 1 else 2
						v = r[1] + 0.004 + (abs(p.x) / halfW) * (r[2] - r[1] - 0.008)
					else
						if abs(fu.x) <= 0.3 and self.ground then
							-- bows and sterns continue the camouflage of the deck, which has no
							-- numbers on it that could be smeared across them
							view = if fu.z > 0 then 5 else 6
							u += (hi.y - p.y) / lenZ * (if fu.z > 0 then -1 else 1)
							v = A.top[1] + 0.004 + (abs(p.x) / halfW) * (A.top[2] - A.top[1] - 0.008)
						else
							local rightSide = if abs(fu.x) > 0.3 then fu.x > 0 else p.x > 0
							local r = if rightSide then A.right else A.left
							view = if rightSide then 3 else 4
							if abs(fu.x) <= 0.3 then
								u += (halfW - abs(p.x)) / lenZ * (if fu.z > 0 then -1 else 1)
								view += 2
							end
							v = r[1] + 0.004 + (hi.y - p.y) / lenY * (r[2] - r[1] - 0.008)
						end
					end
					u = math.clamp(u, 0, 1)
				end
				local key = `{keys[i]}|{floor(nn.x * 40 + 0.5)},{floor(nn.y * 40 + 0.5)},{floor(nn.z * 40 + 0.5)}|{view}`
				local id = seen[key]
				if not id then
					count2 += 1
					id = count2
					seen[key] = id
					local lp = p - n.pivot
					pos[id], nrm[id], uv[id] = lp, nn, { u, v }
					cmin, cmax = vector.min(cmin, lp), vector.max(cmax, lp)
				end
				idx[i] = id
			end
			-- drop triangles that collapsed when corners were merged
			local clean = {}
			for i = 1, count, 3 do
				local a, b, c = idx[i], idx[i + 1], idx[i + 2]
				if a ~= b and b ~= c and a ~= c then
					table.insert(clean, a)
					table.insert(clean, b)
					table.insert(clean, c)
				end
			end
			out.triangles += #clean // 3
			meshes[m] = { pos = pos, nrm = nrm, uv = uv, idx = clean, min = cmin, max = cmax }
		end
		out.nodes[name] = { name = name, pivot = n.pivot, axis = n.axis, parent = n.parent, gear = n.gear, spin = n.spin, meshes = meshes }
	end
	return out
end

-- same result as finish(), but each node carries solids instead of triangles
function Mesh:finishSolids()
	local lo, hi = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	local out = { nodes = {}, order = self.order, attach = self.attach, tracks = self.tracks, triangles = 0, simple = true }
	for _, name in self.order do
		local n = self.nodes[name]
		for m, list in self.solids[name] do
			for _, s in list do
				local a, b
				if s.k == "plate" then
					a, b = s.pts[1], s.pts[1]
					for _, p in s.pts do
						a, b = vector.min(a, p), vector.max(b, p)
					end
				elseif s.k == "cyl" then
					local r = V(s.r, s.r, s.r)
					a, b = vector.min(s.a, s.b) - r, vector.max(s.a, s.b) + r
				else
					local h = (vector.abs(s.x) + vector.abs(s.y) + vector.abs(s.z)) / 2
					a, b = s.c - h, s.c + h
				end
				if m == "body" then
					lo, hi = vector.min(lo, a), vector.max(hi, b)
				end
			end
		end
		out.nodes[name] = { name = name, pivot = n.pivot, axis = n.axis, parent = n.parent, gear = n.gear, spin = n.spin, solids = self.solids[name] }
	end
	out.bounds = { z0 = lo.z, z1 = hi.z, y0 = lo.y, y1 = hi.y, w = max(abs(lo.x), abs(hi.x)) }
	return out
end

return Mesh
