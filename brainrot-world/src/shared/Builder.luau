--!nonstrict
-- The kit every creature is made with. A creature is a list of simple parts in groups ("tail",
-- "armL", "toast" ...); each group turns around its own pivot, which is all the animation needs.
-- Front is -Z, the ground is y = 0, sizes are studs.
local B = {}
B.__index = B
local V3, CF, rad = Vector3.new, CFrame.new, math.rad

function B.new()
	return setmetatable({ parts = {}, pivots = { body = V3() }, group = "body" }, B)
end
-- what follows belongs to this group; the pivot is where it turns
function B:at(group: string, x: number?, y: number?, z: number?)
	self.group = group
	if x then
		self.pivots[group] = V3(x, y, z)
	end
	return self
end
-- o: r = {rx, ry, rz} in degrees, spin = degrees round the upright axis before that, m = material,
-- t = transparency, two = also mirrored to -x, keep = part of the face: shiny skins leave it alone
local function put(self, kind, size, x, y, z, color, o, group)
	o = o or {}
	local r = o.r or { 0, 0, 0 }
	table.insert(self.parts, {
		kind = kind,
		size = size,
		cf = CF(x, y, z) * CFrame.Angles(0, rad(o.spin or 0), 0) * CFrame.Angles(rad(r[1]), rad(r[2]), rad(r[3])) * (o.after or CFrame.identity),
		color = color,
		material = o.m or "SmoothPlastic",
		t = o.t or 0,
		group = group or self.group,
		keep = o.keep or self.face or nil,
		fine = self.fine or o.fine or nil,
	})
	if o.two then
		put(self, kind, size, -x, y, z, color, { r = { r[1], -r[2], -r[3] }, m = o.m, t = o.t, after = o.after, keep = o.keep, fine = o.fine }, group)
	end
	return self
end
function B:ball(sx, sy, sz, x, y, z, color, o)
	return put(self, "ball", V3(sx, sy, sz), x, y, z, color, o)
end
function B:box(sx, sy, sz, x, y, z, color, o)
	return put(self, "box", V3(sx, sy, sz), x, y, z, color, o)
end
local UP = CFrame.Angles(0, 0, math.pi / 2)
function B:tube(d, h, x, y, z, color, o) -- a standing cylinder
	o = table.clone(o or {})
	o.after = UP
	return put(self, "tube", V3(h, d, d), x, y, z, color, o)
end
function B:tri(w, h, d, x, y, z, color, o) -- an upright triangle, point up, made of two wedges
	o = table.clone(o or {})
	local two = o.two
	o.two = nil
	local r = o.r or { 0, 0, 0 }
	local function half(sx, rot)
		for s = 1, -1, -2 do
			o.r = { rot[1], rot[2], rot[3] }
			o.after = CF(s * w / 4, 0, 0) * CFrame.Angles(0, rad(-90 * s), 0)
			put(self, "wedge", V3(d, h, w / 2), sx, y, z, color, o)
		end
	end
	half(x, r)
	if two then
		half(-x, { r[1], -r[2], -r[3] })
	end
	return self
end

-- faces ------------------------------------------------------------------------------------
local WHITE, INK = Color3.fromRGB(255, 255, 255), Color3.fromRGB(28, 26, 40)
-- a pair of big eyes; o.iris colour, o.look = {x, y}, o.lid = colour of heavy eyelids
function B:eyes(gap, y, z, s, o)
	o = o or {}
	local lx, ly = 0, 0
	if o.look then
		lx, ly = o.look[1] * s, o.look[2] * s
	end
	self.face = true
	local iris = o.iris or Color3.fromRGB(104, 74, 150)
	for _, k in { 1, -1 } do
		local x = k * gap - k * s * 0.05 + lx
		self:ball(s * 1.13, s * 1.28, s * 0.5, k * gap, y + s * 0.02, z + s * 0.045, INK) -- the dark rim
		self:ball(s, s * 1.15, s * 0.55, k * gap, y, z, o.white or WHITE, { m = o.m })
		self:ball(s * 0.8, s * 0.92, s * 0.4, x, y + ly, z - s * 0.115, iris:Lerp(INK, 0.25))
		self:ball(s * 0.62, s * 0.46, s * 0.36, x, y - s * 0.17 + ly, z - s * 0.15, iris:Lerp(WHITE, 0.35)) -- light from below
		self:ball(s * 0.5, s * 0.6, s * 0.34, x, y + s * 0.05 + ly, z - s * 0.18, INK)
		self:ball(s * 0.27, s * 0.3, s * 0.14, x + s * 0.13, y + s * 0.24 + ly, z - s * 0.32, WHITE, { m = "Neon" })
		self:ball(s * 0.13, s * 0.14, s * 0.12, x - s * 0.13, y - s * 0.17 + ly, z - s * 0.33, WHITE, { m = "Neon" })
		if o.lid then
			self:ball(s * 1.12, s * 0.62, s * 0.66, k * gap, y + s * 0.36, z - s * 0.03, o.lid, { r = { 0, 0, k * (o.tilt or 0) } })
		end
	end
	self.face = nil
	return self
end
function B:smile(y, z, w, o) -- an open mouth with a tongue
	o = o or {}
	self:ball(w, w * (o.open or 0.55), w * 0.3, 0, y, z, Color3.fromRGB(96, 26, 44), { keep = true })
	self:ball(w * 0.6, w * 0.26, w * 0.24, 0, y - w * 0.12, z - w * 0.06, Color3.fromRGB(255, 122, 140), { keep = true })
	return self
end
function B:cheeks(gap, y, z, s, color)
	return self:ball(s, s * 0.6, s * 0.3, gap, y, z, color or Color3.fromRGB(255, 140, 160), { two = true, keep = true })
end
function B:feet(gap, z, w, l, color, o) -- two stubby feet that stay on the ground
	self.paws = { gap, z, w, l }
	for _, k in { { "footR", 1 }, { "footL", -1 } } do
		self:at(k[1], k[2] * gap, 0.6, z)
		self:ball(w, 0.7, l, k[2] * gap, 0.35, z - l * 0.12, color, o)
	end
	return self:at("body")
end

-- Small things that make somebody out of a shape. They are "fine": phones leave them away in the
-- world, and they never change where a rider sits or how tall a creature is.
function B:toes(color) -- three on every foot made by feet()
	local gap, z, w, l = table.unpack(self.paws)
	local was, fine = self.group, self.fine
	self.fine = true
	for _, k in { { "footR", 1 }, { "footL", -1 } } do
		self:at(k[1])
		for i = -1, 1 do
			self:ball(w * 0.3, w * 0.26, w * 0.34, k[2] * gap + i * w * 0.29, 0.26, z - l * (0.58 - math.abs(i) * 0.07), color)
		end
	end
	self.fine = fine
	return self:at(was)
end
function B:brows(gap, y, z, s, color, tilt: number?) -- tilt > 0: friendly, < 0: grim
	return self:ball(s * 0.8, s * 0.2, s * 0.26, gap, y, z, color, { two = true, keep = true, fine = true, r = { 0, 0, -(tilt or 8) } })
end
function B:lashes(gap, y, z, s) -- for eyes with the same numbers
	for i = 0, 2 do
		local a = rad(28 + i * 24)
		self:box(s * 0.26, s * 0.065, s * 0.08, gap + math.cos(a) * s * 0.62, y + math.sin(a) * s * 0.7, z - s * 0.06, INK, { two = true, keep = true, fine = true, r = { 0, 0, 28 + i * 24 } })
	end
	return self
end
function B:freckles(gap, y, z, color)
	for _, q in { { 0, 0 }, { 0.2, 0.09 }, { 0.18, -0.12 } } do
		self:ball(0.11, 0.11, 0.08, gap + q[1], y + q[2], z + q[1] * 0.25, color, { two = true, keep = true, fine = true })
	end
	return self
end
function B:bow(x, y, z, s, color, o) -- a ribbon
	local r = o and o.r or { 0, 0, 0 }
	local c = CF(x, y, z) * CFrame.Angles(rad(r[1]), rad(r[2]), rad(r[3]))
	for _, k in { 1, -1 } do
		local p = c * V3(k * s * 0.42, 0, 0)
		self:ball(s * 0.72, s * 0.56, s * 0.26, p.X, p.Y, p.Z, color, { r = { r[1], r[2], r[3] + k * 14 } })
		p = c * V3(k * s * 0.46, 0, -s * 0.1)
		self:ball(s * 0.34, s * 0.24, s * 0.12, p.X, p.Y, p.Z, color:Lerp(INK, 0.22), { fine = true, r = { r[1], r[2], r[3] + k * 14 } })
	end
	local p = c * V3(0, 0, -s * 0.06)
	return self:ball(s * 0.28, s * 0.32, s * 0.3, p.X, p.Y, p.Z, color:Lerp(WHITE, 0.3), { r = r })
end

-- where a line from the middle of a group comes out of it: yaw 0 is the front, 90 its left side
-- (+x), 180 the back; pitch 90 is straight up. Returns a frame that stands on the skin: Y points
-- out, X goes round, Z goes up. group may be {name, x, y, z} to start from another point
function B:skin(group, yaw: number, pitch: number): CFrame
	local name = if type(group) == "table" then group[1] else group
	local host, big = nil, 0
	local list = {}
	for _, q in self.parts do
		if q.group == name and not q.fine and q.t < 0.6 and q.kind ~= "wedge" then
			local v = q.size.X * q.size.Y * q.size.Z
			table.insert(list, { q, v })
			if v > big then
				host, big = q, v
			end
		end
	end
	assert(host, "nothing to stand on in " .. tostring(name))
	local from = if type(group) == "table" then V3(group[2], group[3], group[4]) else host.cf.Position
	local a, p = rad(yaw), rad(pitch)
	local dir = V3(math.sin(a) * math.cos(p), math.sin(p), -math.cos(a) * math.cos(p))
	local best, normal = 0, dir
	for _, e in list do
		local q = e[1]
		if e[2] < big * 0.1 then
			continue
		end
		local back, h = q.cf.Rotation:Inverse(), q.size / 2
		local o, d = back * (from - q.cf.Position), back * dir
		local far, n
		if q.kind == "ball" then
			local u, v = o / h, d / h
			local vv, uv = v:Dot(v), u:Dot(v)
			local k = uv * uv - vv * (u:Dot(u) - 1)
			if k >= 0 then
				far = (math.sqrt(k) - uv) / vv
				n = (o + d * far) / h / h
			end
		else
			local near, out = -math.huge, math.huge
			local function slab(t0: number, t1: number, face)
				near = math.max(near, t0)
				if t1 < out then
					out, n = t1, face
				end
			end
			if q.kind == "tube" then -- lies along X
				local dd = d.Y * d.Y + d.Z * d.Z
				local od, oo = o.Y * d.Y + o.Z * d.Z, o.Y * o.Y + o.Z * o.Z - h.Y * h.Y
				local k = od * od - dd * oo
				if k < 0 or (dd < 1e-9 and oo > 0) then
					continue
				elseif dd >= 1e-9 then
					local t1 = (math.sqrt(k) - od) / dd
					slab((-math.sqrt(k) - od) / dd, t1, V3(0, o.Y + d.Y * t1, o.Z + d.Z * t1))
				end
			end
			for i, ax in { "X", "Y", "Z" } do
				if q.kind == "tube" and i > 1 then
					break
				end
				if math.abs(d[ax]) > 1e-6 then
					local s = if d[ax] > 0 then 1 else -1
					slab((-s * h[ax] - o[ax]) / d[ax], (s * h[ax] - o[ax]) / d[ax], V3(if i == 1 then s else 0, if i == 2 then s else 0, if i == 3 then s else 0))
				elseif math.abs(o[ax]) > h[ax] then
					near = math.huge
				end
			end
			far = if near <= out then out else nil
		end
		if far and far > best then
			best, normal = far, (q.cf.Rotation * n).Unit
		end
	end
	local x = V3(math.cos(a), 0, math.sin(a))
	x -= normal * normal:Dot(x)
	x = if x.Magnitude > 0.05 then x.Unit else normal:Cross(V3(0, 1, 0.01)).Unit
	return CFrame.fromMatrix(from + dir * best, x, normal, x:Cross(normal))
end
-- things that stand on the skin; o.roll turns them there, o.two mirrors them to the other side
local function stand(self, group, yaw, pitch, opts, make)
	local o: any = opts or {}
	local was, fine = self.group, self.fine
	local sides: { number } = if o.two then { 1, -1 } else { 1 }
	for _, k in sides do
		local cf = self:skin(group, k * yaw, pitch) * CFrame.Angles(0, rad(k * (o.roll or 0)), 0) * CFrame.Angles(rad(o.lean or 0), 0, 0)
		self.group, self.fine = if type(group) == "table" then group[1] else group, true
		make(function(kind, size, off, color)
			local p = cf * off
			put(self, kind, size, p.Position.X, p.Position.Y, p.Position.Z, color, { after = p.Rotation, m = o.m, t = o.t, keep = o.keep })
		end)
	end
	self.group, self.fine = was, fine
	return self
end
function B:dot(group, yaw, pitch, w, l, color, o) -- a flat spot
	return stand(self, group, yaw, pitch, o, function(p)
		p("ball", V3(w, o and o.h or 0.16, l), CFrame.identity, color)
	end)
end
function B:nub(group, yaw, pitch, w, h, color, o) -- a bump
	return stand(self, group, yaw, pitch, o, function(p)
		p("ball", V3(w, h, o and o.l or w), CF(0, h * 0.28, 0), color)
	end)
end
function B:peg(group, yaw, pitch, d, h, color, o) -- a button, a bolt
	return stand(self, group, yaw, pitch, o, function(p)
		p("tube", V3(h, d, d), CF(0, h * 0.4, 0) * UP, color)
	end)
end
function B:pad(group, yaw, pitch, w, l, h, color, o) -- a flat box
	return stand(self, group, yaw, pitch, o, function(p)
		p("box", V3(w, h, l), CF(0, h * 0.3, 0), color)
	end)
end
function B:spike(group, yaw, pitch, w, h, color, o)
	return stand(self, group, yaw, pitch, o, function(p)
		for s = 1, -1, -2 do
			p("wedge", V3(o and o.d or w * 0.5, h, w / 2), CF(s * w / 4, h * 0.42, 0) * CFrame.Angles(0, rad(-90 * s), 0), color)
		end
	end)
end
function B:tuft(group, yaw, pitch, s, color, o) -- three hairs
	return stand(self, group, yaw, pitch, o, function(p)
		for i = -1, 1 do
			p("ball", V3(s * 0.34, s * (1.15 - math.abs(i) * 0.25), s * 0.34), CFrame.Angles(0, 0, rad(-i * 34)) * CF(0, s * 0.42, 0), color)
		end
	end)
end
function B:plaster(group, yaw, pitch, s, o) -- where it hurt
	return stand(self, group, yaw, pitch, o, function(p)
		p("ball", V3(s * 1.5, 0.14, s * 0.5), CF(0, 0.04, 0), Color3.fromRGB(255, 206, 160))
		p("box", V3(s * 0.5, 0.12, s * 0.42), CF(0, 0.08, 0), Color3.fromRGB(255, 236, 214))
	end)
end
function B:stitch(group, yaw, pitch, n, color, o) -- a seam
	return stand(self, group, yaw, pitch, o, function(p)
		p("box", V3(n * 0.26, 0.1, 0.07), CFrame.identity, color)
		for i = 1, n do
			p("box", V3(0.07, 0.12, 0.3), CF((i - (n + 1) / 2) * 0.26, 0.01, 0), color)
		end
	end)
end

-- Soft shading that is part of the shape: every big round piece gets a lighter cap and a darker
-- underside. It looks the same in the world, in the shade and in the preview windows.
function B:shade()
	for _, q in table.clone(self.parts) do
		local s = q.size
		if q.kind == "ball" and not q.keep and not q.fine and q.t < 0.2 and q.material == "SmoothPlastic" and math.min(s.X, s.Y, s.Z) >= 1.5 then
			for _, k in { { 0.075, 0.9, WHITE, 0.2 }, { -0.07, 0.915, Color3.fromRGB(70, 40, 130), 0.2 } } do
				table.insert(self.parts, { kind = "ball", size = Vector3.new(s.X * k[2], s.Y * k[2], s.Z * k[2]), cf = CF(0, s.Y * k[1], 0) * q.cf, color = q.color:Lerp(k[3], k[4]), material = q.material, t = q.t, group = q.group, soft = true })
			end
		end
	end
	return self
end

-- into the world --------------------------------------------------------------------------------
local SHAPE = { box = Enum.PartType.Block, ball = Enum.PartType.Block, tube = Enum.PartType.Cylinder }
-- one Roblox part per piece. skin(piece, recipe) -> color, material, transparency, shine repaints it
function B.parts(recipe, parent, scale: number, skin)
	local out = table.create(#recipe.parts)
	for i, q in recipe.parts do
		local p = Instance.new(if q.kind == "wedge" then "WedgePart" else "Part")
		if q.kind ~= "wedge" then
			p.Shape = SHAPE[q.kind]
		end
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.CastShadow = q.t < 0.3 and not q.soft and not q.fine and q.size.Magnitude > 1.2
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		local color, material, t, shine = q.color, q.material, q.t, nil
		if skin then
			color, material, t, shine = skin(q, recipe)
		end
		p.Reflectance = shine or 0
		p.Size, p.Color, p.Material, p.Transparency = q.size * scale, color, Enum.Material[material], t
		if q.kind == "ball" then
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		end
		p.Parent = parent
		out[i] = p
	end
	return out
end

return B
