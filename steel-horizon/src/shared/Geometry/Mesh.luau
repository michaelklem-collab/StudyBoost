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
	local d = vector.normalize(b - a)
	local u, v = basis(d)
	local n = self:segs(segs or 12)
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

-- ---------------------------------------------------------------- finishing

-- Livery atlas: four planar views (top, bottom, right, left) stacked vertically.
Mesh.ATLAS = { top = { 0, 0.3 }, bottom = { 0.3, 0.52 }, right = { 0.52, 0.76 }, left = { 0.76, 1 } }

function Mesh:finish(uvBounds)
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
						local rightSide = if abs(fu.x) > 0.3 then fu.x > 0 else p.x > 0
						local r = if rightSide then A.right else A.left
						view = if rightSide then 3 else 4
						if abs(fu.x) <= 0.3 then
							u += (halfW - abs(p.x)) / lenZ * (if fu.z > 0 then -1 else 1)
							view += 2
						end
						v = r[1] + 0.004 + (hi.y - p.y) / lenY * (r[2] - r[1] - 0.008)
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

return Mesh
