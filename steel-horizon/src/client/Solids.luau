--!nonstrict
--!native
-- Vehicles and props out of ordinary parts, for games where the Mesh API is switched off.
-- Takes the solids recorded by Geometry/Mesh and returns one root part with everything else
-- welded underneath it, so a turret still moves, clones and disappears as a single thing.
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local S = Config.STUDS_PER_M
local B = {}

local function v3(p): Vector3
	return Vector3.new(p.x, p.y, p.z)
end

local MIN = 0.05
local function part(out, class: string, size: Vector3, cf: CFrame, solid)
	local p = Instance.new(class)
	p.Size = Vector3.new(math.max(size.X, MIN), math.max(size.Y, MIN), math.max(size.Z, MIN))
	table.insert(out, { p, cf, solid })
	return p
end

local function frame(c: Vector3, x: Vector3, y: Vector3, z: Vector3): CFrame
	-- mirrored halves arrive left-handed; a block looks the same either way round
	if x:Cross(y):Dot(z) < 0 then
		x = -x
	end
	return CFrame.fromMatrix(c, x, y, z)
end

-- one trapezoid of a plate: a block in the middle and a wedge for each slanted end
local function trapezoid(out, o, y0, y1, l0, r0, l1, r1, depth)
	local L, R = math.max(l0, l1), math.min(r0, r1)
	local h = y1 - y0
	if R < L - 0.02 and depth < 3 then -- too slanted for a middle block: halve it
		local ym, lm, rm = (y0 + y1) / 2, (l0 + l1) / 2, (r0 + r1) / 2
		trapezoid(out, o, y0, ym, l0, r0, lm, rm, depth + 1)
		trapezoid(out, o, ym, y1, lm, rm, l1, r1, depth + 1)
		return
	end
	if R < L then
		L = (L + R) / 2
		R = L
	end
	local back = o.n * (-o.t / 2)
	if R - L > 0.01 then
		part(out, "Part", Vector3.new(o.t, h, R - L), frame(o.at + o.u * ((L + R) / 2) + o.v * ((y0 + y1) / 2) + back, o.n, o.v, o.u), o.s)
	end
	local function wedge(x, tip0, tip1, dir)
		local len = math.abs(tip0 - tip1)
		if len < 0.03 then
			return
		end
		local low = if dir < 0 then tip0 < tip1 else tip0 > tip1 -- which edge is the long one
		local y, up = if low then y0 else y1, if low then o.v else -o.v
		local z = o.u * -dir
		local corner = o.at + o.u * x + o.v * y
		part(out, "WedgePart", Vector3.new(o.t, h, len), CFrame.fromMatrix(corner + up * (h / 2) - z * (len / 2) + back, up:Cross(z), up, z), o.s)
	end
	wedge(L, l0, l1, -1)
	wedge(R, r0, r1, 1)
end

-- any flat outline, sliced into trapezoids parallel to its longest edge
local function plate(out, s)
	local n = v3(s.n).Unit
	local pts, best, u = {}, 0, nil
	for i, p in s.pts do
		pts[i] = v3(p) * S
	end
	for i, p in pts do
		local e = pts[i % #pts + 1] - p
		if e.Magnitude > best then
			best, u = e.Magnitude, e
		end
	end
	u = (u - n * u:Dot(n)).Unit
	local v = n:Cross(u)
	local o = { at = pts[1], u = u, v = v, n = n, t = math.max(s.t * S, MIN), s = s }
	local flat, levels = {}, {}
	for i, p in pts do
		local d = p - o.at
		flat[i] = { d:Dot(u), d:Dot(v) }
		table.insert(levels, flat[i][2])
	end
	table.sort(levels)
	local y0 = levels[1]
	for _, y1 in levels do
		if y1 - y0 < 0.03 then
			continue
		end
		local cuts = {}
		for i, a in flat do
			local b = flat[i % #flat + 1]
			if a[2] > b[2] then
				a, b = b, a
			end
			if b[2] - a[2] > 1e-4 and a[2] <= y0 + 0.031 and b[2] >= y1 - 0.031 then
				local k = (b[1] - a[1]) / (b[2] - a[2])
				table.insert(cuts, { a[1] + k * (y0 - a[2]), a[1] + k * (y1 - a[2]) })
			end
		end
		table.sort(cuts, function(p, q)
			return p[1] + p[2] < q[1] + q[2]
		end)
		for i = 1, #cuts - 1, 2 do
			local a, b = cuts[i], cuts[i + 1]
			trapezoid(out, o, y0, y1, a[1], b[1], a[2], b[2], 0)
		end
		y0 = y1
	end
end

-- dress(part) sets the material; tint(point, normal) may return a colour for painted bodies
function B.build(list, dress, tint): (any, CFrame?)
	local out = {}
	for _, s in list do
		if s.k == "plate" then
			plate(out, s)
		elseif s.k == "cyl" then
			local a, b = v3(s.a) * S, v3(s.b) * S
			local x = (b - a).Unit
			local up = if math.abs(x.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
			local z = x:Cross(up).Unit
			local d = s.r * 2 * S
			part(out, "Part", Vector3.new((b - a).Magnitude, d, d), CFrame.fromMatrix((a + b) / 2, x, z:Cross(x), z), s).Shape = Enum.PartType.Cylinder
		else
			local x, y, z = v3(s.x) * S, v3(s.y) * S, v3(s.z) * S
			local size = Vector3.new(x.Magnitude, y.Magnitude, z.Magnitude)
			if math.min(size.X, size.Y, size.Z) < 1e-4 then
				continue
			end
			local p = part(out, "Part", size, frame(v3(s.c) * S, x.Unit, y.Unit, z.Unit), s)
			if s.k == "ball" then
				local m = Instance.new("SpecialMesh")
				m.MeshType = Enum.MeshType.Sphere
				m.Parent = p
			end
		end
	end
	if #out == 0 then
		return nil, nil
	end
	local root, at
	for _, q in out do
		local p, cf, s = q[1], q[2], q[3]
		dress(p)
		if tint then
			local c = tint(if s.k == "cyl" then (s.a + s.b) / 2 elseif s.k == "plate" then (s.pts[1] + s.pts[#s.pts // 2 + 1]) / 2 else s.c, s.n)
			if c then
				p.Color = c
			end
		end
		if math.max(p.Size.X, p.Size.Y, p.Size.Z) < 2.4 then
			p.CastShadow = false
		end
		if not root then
			root, at = p, cf
		else
			local w = Instance.new("Weld")
			w.Part0, w.Part1 = root, p
			w.C0 = at:ToObjectSpace(cf)
			w.Parent = p
			p.Anchored = false
			p.Massless = true
			p.Parent = root
		end
	end
	return root, at
end

return B
