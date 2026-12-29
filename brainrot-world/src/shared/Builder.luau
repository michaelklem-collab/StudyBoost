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
-- o: r = {rx, ry, rz} in degrees, m = material, t = transparency, two = also mirrored to -x
local function put(self, kind, size, x, y, z, color, o, group)
	o = o or {}
	local r = o.r or { 0, 0, 0 }
	table.insert(self.parts, {
		kind = kind,
		size = size,
		cf = CF(x, y, z) * CFrame.Angles(rad(r[1]), rad(r[2]), rad(r[3])) * (o.after or CFrame.identity),
		color = color,
		material = o.m or "SmoothPlastic",
		t = o.t or 0,
		group = group or self.group,
	})
	if o.two then
		put(self, kind, size, -x, y, z, color, { r = { r[1], -r[2], -r[3] }, m = o.m, t = o.t, after = o.after }, group)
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
	for _, k in { 1, -1 } do
		self:ball(s, s * 1.15, s * 0.55, k * gap, y, z, o.white or WHITE, { m = o.m })
		if o.iris then
			self:ball(s * 0.74, s * 0.8, s * 0.4, k * gap - k * s * 0.06 + lx, y + ly, z - s * 0.12, o.iris)
		end
		self:ball(s * 0.52, s * 0.6, s * 0.36, k * gap - k * s * 0.06 + lx, y + ly, z - s * 0.17, INK)
		self:ball(s * 0.2, s * 0.22, s * 0.14, k * gap + s * 0.08 + lx, y + s * 0.18 + ly, z - s * 0.32, WHITE, { m = "Neon" })
		if o.lid then
			self:ball(s * 1.12, s * 0.62, s * 0.66, k * gap, y + s * 0.36, z - s * 0.03, o.lid, { r = { 0, 0, k * (o.tilt or 0) } })
		end
	end
	return self
end
function B:smile(y, z, w, o) -- an open mouth with a tongue
	o = o or {}
	self:ball(w, w * (o.open or 0.55), w * 0.3, 0, y, z, Color3.fromRGB(96, 26, 44))
	self:ball(w * 0.6, w * 0.26, w * 0.24, 0, y - w * 0.12, z - w * 0.06, Color3.fromRGB(255, 122, 140))
	return self
end
function B:cheeks(gap, y, z, s, color)
	return self:ball(s, s * 0.6, s * 0.3, gap, y, z, color or Color3.fromRGB(255, 140, 160), { two = true })
end
function B:feet(gap, z, w, l, color, o) -- two stubby feet that stay on the ground
	for _, k in { { "footR", 1 }, { "footL", -1 } } do
		self:at(k[1], k[2] * gap, 0.6, z)
		self:ball(w, 0.7, l, k[2] * gap, 0.35, z - l * 0.12, color, o)
	end
	return self:at("body")
end

-- into the world --------------------------------------------------------------------------------
local SHAPE = { box = Enum.PartType.Block, ball = Enum.PartType.Block, tube = Enum.PartType.Cylinder }
-- one Roblox part per piece. skin(piece) -> color, material, transparency lets a caller repaint
function B.parts(recipe, parent, scale: number, skin)
	local out = table.create(#recipe.parts)
	for i, q in recipe.parts do
		local p = Instance.new(if q.kind == "wedge" then "WedgePart" else "Part")
		if q.kind ~= "wedge" then
			p.Shape = SHAPE[q.kind]
		end
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.CastShadow = q.t < 0.3 and q.size.Magnitude > 1.2
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		local color, material, t = q.color, q.material, q.t
		if skin then
			color, material, t = skin(q)
		end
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
