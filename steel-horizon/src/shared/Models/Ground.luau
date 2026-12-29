--!nonstrict
-- Tanks, IFVs, APCs and soft-skins. z=0 is hull centre, y=0 is the ground.
local Mesh = require(script.Parent.Parent.Geometry.Mesh)
local Parts = require(script.Parent.Parts)
local V = Mesh.V
local G = {}

local function new(detail)
	local M = Mesh.new()
	M.detail = detail or 1
	M.tracks = {}
	return M
end

-- ------------------------------------------------------------------ running gear
-- o = {x, w, r, y, wheels={z...}, idler={z,y,r}, sprocket={z,y,r}, rollers={z...}, rollerY, sprocketFront}
local function tracks(M, o)
	local th = 0.045
	M:mirror(function(s, side)
		local x = o.x
		for i, z in o.wheels do
			local c = V(x, o.y or (o.r + th * 2), z)
			M:node("wheel" .. side .. i, c, V(1, 0, 0))
			for _, dx in { -o.w * 0.2, o.w * 0.2 } do
				local cc = c + V(dx, 0, 0)
				M:mat("rubber"):lathe(cc - V(o.w * 0.15, 0, 0), V(1, 0, 0), { { 0, o.r * 0.7 }, { 0, o.r * 0.96 }, { 0.03, o.r }, { o.w * 0.3 - 0.03, o.r }, { o.w * 0.3, o.r * 0.96 }, { o.w * 0.3, o.r * 0.7 } }, 20)
				M:mat("body"):lathe(cc - V(o.w * 0.12, 0, 0), V(1, 0, 0), { { 0, o.r * 0.25 }, { 0, o.r * 0.8 }, { o.w * 0.26, o.r * 0.8 }, { o.w * 0.18, o.r * 0.55 }, { o.w * 0.24, o.r * 0.3 }, { o.w * 0.3, o.r * 0.2 } }, 16)
			end
			if M.detail > 0.6 then
				M:mat("dark")
				for k = 0, 5 do
					local a = k / 6 * math.pi * 2
					M:cyl(c + V(o.w * 0.33, math.sin(a) * o.r * 0.52, math.cos(a) * o.r * 0.52), c + V(o.w * 0.35, math.sin(a) * o.r * 0.52, math.cos(a) * o.r * 0.52), o.r * 0.11, o.r * 0.11, 6)
				end
			end
		end
		M.current = "hull"
		for name, w in { idler = o.idler, sprocket = o.sprocket } do
			local c = V(x, w[2], w[1])
			M:node(name .. side, c, V(1, 0, 0))
			M:mat("body"):cyl(c - V(o.w * 0.3, 0, 0), c + V(o.w * 0.3, 0, 0), w[3] * 0.8, w[3] * 0.8, 16)
			M:mat("metal")
			for _, dx in { -o.w * 0.32, o.w * 0.32 } do
				M:cyl(c + V(dx - 0.02, 0, 0), c + V(dx + 0.02, 0, 0), w[3], w[3], if name == "sprocket" then 13 else 20)
			end
			M:mat("dark"):cyl(c - V(o.w * 0.4, 0, 0), c + V(o.w * 0.4, 0, 0), w[3] * 0.3, w[3] * 0.3, 10)
			M.current = "hull"
		end
		M:mat("dark")
		for _, z in o.rollers or {} do
			M:cyl(V(x - o.w * 0.25, o.rollerY, z), V(x + o.w * 0.25, o.rollerY, z), 0.11, 0.11, 12)
		end
		-- closed track path (z, y), clockwise from the front-bottom
		local front, rear = o.sprocketFront and o.sprocket or o.idler, o.sprocketFront and o.idler or o.sprocket
		local path = {}
		local function arc(cz, cy, r, a0, a1)
			for k = 0, 8 do
				local a = math.rad(a0 + (a1 - a0) * k / 8)
				table.insert(path, { cz + math.cos(a) * r, cy + math.sin(a) * r })
			end
		end
		local ground = th
		local fz, lz = o.wheels[1], o.wheels[#o.wheels]
		table.insert(path, { lz, ground })
		for i = #o.wheels - 1, 2, -1 do
			table.insert(path, { o.wheels[i], ground })
		end
		table.insert(path, { fz, ground })
		arc(front[1], front[2], front[3] + th, 250, 95)
		local top = (o.rollerY or 0) + 0.11 + th
		for i = #(o.rollers or {}), 1, -1 do
			table.insert(path, { o.rollers[#o.rollers + 1 - i], top })
		end
		arc(rear[1], rear[2], rear[3] + th, 85, -70)
		local rings = {}
		for i, p in path do
			local a, b = path[(i - 2) % #path + 1], path[i % #path + 1]
			local dz, dy = b[1] - a[1], b[2] - a[2]
			local l = math.max(math.sqrt(dz * dz + dy * dy), 1e-4)
			local nz, ny = dy / l, -dz / l
			rings[i] = { V(x - o.w / 2, p[2] - ny * th * 0.4, p[1] - nz * th * 0.4), V(x + o.w / 2, p[2] - ny * th * 0.4, p[1] - nz * th * 0.4), V(x + o.w / 2, p[2] + ny * th * 0.4, p[1] + nz * th * 0.4), V(x - o.w / 2, p[2] + ny * th * 0.4, p[1] + nz * th * 0.4) }
		end
		table.insert(rings, rings[1])
		M:mat("track"):loft(rings, "none")
		-- static cleats keep distant tracks reading correctly
		M:node("cleats" .. side, V(0, 0, 0))
		M:mat("track")
		local pitch = 0.16
		local acc = 0
		for i = 1, #path do
			local p, q = path[i], path[i % #path + 1]
			local dz, dy = q[1] - p[1], q[2] - p[2]
			local l = math.sqrt(dz * dz + dy * dy)
			local d = -acc
			while d + pitch < l do
				d += pitch
				local t = d / l
				M:at(V(x, p[2] + dy * t, p[1] + dz * t), { -math.deg(math.atan2(dy, dz)), 0, 0 }, function()
					M:box(V(0, 0, 0), V(o.w, th * 2, pitch * 0.62))
				end)
			end
			acc = l - d
		end
		M.current = "hull"
		M.tracks[side] = { x = if s > 0 then x else -x, w = o.w, th = th, path = path, pitch = pitch, r = o.r }
	end)
end

local function headlight(M, p, r)
	M:mat("dark"):cyl(p + V(0, 0, 0.1), p, r, r * 1.1, 14)
	M:mat("lamp"):cyl(p - V(0, 0, 0.012), p + V(0, 0, 0.01), r * 0.92, r * 0.92, 14)
	M:mat("steel")
	for _, dx in { -r * 0.6, 0, r * 0.6 } do
		M:cyl(p + V(dx, -r * 1.2, -0.09), p + V(dx, r * 1.25, -0.09), 0.012, 0.012, 5)
	end
end

local function hatch(M, c, r, scopes)
	M:mat("body"):cyl(c, c + V(0, 0.07, 0), r, r * 0.94, 18):cyl(c + V(0, 0.07, 0), c + V(0, 0.1, 0), r * 0.75, r * 0.7, 18)
	for i = 1, scopes or 0 do
		local a = math.rad(-150 + 120 / math.max(1, scopes - 1) * (i - 1))
		local p = c + V(math.cos(a) * r * 0.85, 0.1, math.sin(a) * r * 0.85)
		M:mat("dark"):box(p, V(0.13, 0.1, 0.1))
		M:mat("lens"):box(p + V(0, 0.012, -0.052), V(0.1, 0.05, 0.01))
	end
end

local function smoke(M, c, side, n)
	M:mat("dark")
	for i = 0, n - 1 do
		local p = c + V(0, 0.0, i * 0.13)
		local d = vector.normalize(V(side * 0.55, 0.45, -0.8))
		M:cyl(p, p + d * 0.24, 0.045, 0.045, 8)
	end
end

local function mg(M, p, len)
	M:mat("gunmetal"):box(p + V(0, 0, 0.1), V(0.1, 0.14, 0.55)):cyl(p + V(0, 0.01, -0.15), p + V(0, 0.01, -len), 0.025, 0.02, 8)
	M:mat("bomb"):box(p + V(-0.16, 0, 0.02), V(0.2, 0.2, 0.3))
	M:cyl(p + V(0, -0.3, 0.12), p, 0.04, 0.04, 8)
end

-- grid of reactive tiles on a slope
local function era(M, c, rot, nx, nz, sx, sz, h, gap)
	M:mat("body"):at(c, rot, function()
		for i = 1, nx do
			for j = 1, nz do
				M:box(V((i - (nx + 1) / 2) * sx, h / 2, (j - (nz + 1) / 2) * sz), V(sx - (gap or 0.03), h, sz - (gap or 0.03)), { 0.94, 0.94 })
			end
		end
	end)
end

-- shared T-72/80/90 lower hull
local function mbtHull(M, o)
	local L, W = o.len / 2, 0.95
	M:mat("body"):prism({ { -L, 0.95 }, { -L + 0.55, 0.45 }, { L - 0.5, 0.45 }, { L, 0.8 }, { L - 0.08, 1.38 }, { -L + 1.75, 1.46 } }, "x", -W, W)
	-- sponsons and fenders over the tracks
	M:mirror(function()
		M:prism({ { -L + 0.35, 1.04 }, { L - 0.3, 1.02 }, { L - 0.15, 1.3 }, { -L + 1.6, 1.42 } }, "x", W - 0.02, 1.72)
		M:box(V(1.4, 1.0, -L + 0.12), V(0.62, 0.05, 0.55))
		M:at(V(1.4, 0.86, -L - 0.12), { -50, 0, 0 }, function()
			M:box(V(0, 0, 0), V(0.6, 0.035, 0.4))
		end)
		-- side skirts: rubberised front panels, ERA packs
		local n = o.skirts or 6
		for i = 1, n do
			local z = -L + 0.75 + (i - 0.5) * (o.len - 1.3) / n
			local w = (o.len - 1.3) / n - 0.03
			M:box(V(1.745, 0.86, z), V(0.05, 0.56, w))
			if i <= (o.eraSkirts or 0) then
				M:box(V(1.82, 0.92, z), V(0.12, 0.42, w * 0.94), { 0.8, 0.94 })
			end
		end
		-- stowage bins and tool rail
		if M.detail > 0.6 then
			for i = 0, 3 do
				M:box(V(1.45, 1.46, 0.35 + i * 0.78), V(0.48, 0.17, 0.7))
			end
		end
		headlight(M, V(0.72, 1.34, -L + 0.68), 0.1)
		M:mat("lampRed"):box(V(1.45, 1.12, L - 0.16), V(0.12, 0.06, 0.03))
		M:mat("body")
	end)
	-- engine deck louvres
	M:mat("dark")
	for i = 0, 5 do
		M:box(V(0, 1.4, L - 1.5 + i * 0.2), V(1.5, 0.03, 0.09))
	end
	hatch(M, V(0, 1.44, -L + 1.75), 0.3, 0)
	M:mat("lens"):box(V(0, 1.4, -L + 1.38), V(0.36, 0.1, 0.05))
	-- tow hooks
	M:mirror(function()
		M:mat("steel"):cyl(V(0.62, 0.78, -L + 0.12), V(0.62, 0.78, -L - 0.08), 0.06, 0.06, 8):cyl(V(0.62, 0.72, L - 0.06), V(0.62, 0.72, L + 0.1), 0.06, 0.06, 8)
	end)
	if o.drums then -- fuel drums and unditching log
		M:mirror(function()
			M:mat("body"):cyl(V(0.12, 1.32, L + 0.34), V(1.0, 1.32, L + 0.34), 0.29, 0.29, 18)
			M:mat("dark"):cyl(V(0.4, 1.32, L + 0.34), V(0.44, 1.32, L + 0.34), 0.305, 0.305, 18):cyl(V(0.72, 1.32, L + 0.34), V(0.76, 1.32, L + 0.34), 0.305, 0.305, 18)
		end)
		M:mat("wood"):cyl(V(-1.25, 0.88, L + 0.16), V(1.25, 0.88, L + 0.16), 0.13, 0.13, 10)
	end
	-- glacis reactive armour
	era(M, V(0, 1.22, -L + 0.88), { 16.3, 0, 0 }, 6, 3, 0.29, 0.34, 0.09)
end

local function mbtTracks(M, o)
	tracks(M, { x = 1.42, w = 0.58, r = 0.375, wheels = o.wheels, idler = { o.front, 0.72, 0.3 }, sprocket = { o.rear, 0.72, 0.33 }, rollers = { -1.4, 0.2, 1.6 }, rollerY = 0.9 })
end

local function turretNode(M, c, trunnion)
	M:node("turret", c, V(0, 1, 0))
	M:node("gun", trunnion, V(1, 0, 0), "turret")
	M.current = "turret"
end

local function mainGun(M, trunnion, len, o)
	M.current = "gun"
	M:mat("body"):box(trunnion + V(0, 0, -0.1), V(0.52, 0.42, 0.5), { 0.9, 0.8 })
	Parts.gunBarrel(M, trunnion + V(0, 0, -0.25), trunnion + V(0, 0, -len), o.r or 0.085, { mat = "body", sleeve = true, evac = o.evac or 0.52 })
	M:mat("black"):cyl(trunnion + V(0.2, 0.06, -0.3), trunnion + V(0.2, 0.06, -0.42), 0.025, 0.025, 6)
	M:mark("muzzle", trunnion + V(0, 0, -len))
	M:mark("coax", trunnion + V(0.2, 0.06, -0.45))
	M:mark("sight", trunnion + V(-0.55, 0.35, -0.3))
	M.current = "turret"
end

-- wedge ERA cheeks: triangular prisms fanned around the turret front
local function cheeks(M, y, r, n, h, depth, spread, start)
	M:mat("body")
	M:mirror(function()
		for i = 0, n - 1 do
			local a = (start or 14) + i * spread
			M:at(V(0, y, 0), { 0, -a, 0 }, function()
				local w = r * math.tan(math.rad(spread / 2)) * 2 * 0.96
				M:frustum({ { -w / 2, 0.02 }, { w / 2, 0.02 }, { w / 2, 0.08 }, { -w / 2, 0.08 } }, -(r + depth), { { -w / 2, -h * 0.42 }, { w / 2, -h * 0.42 }, { w / 2, h * 0.58 }, { -w / 2, h * 0.58 } }, -(r - 0.12))
			end)
		end
	end)
end

local function castTurret(M, o)
	local y = o.y
	M:mat("body"):lathe(V(0, y, o.z), V(0, 1, 0), { { -0.08, 0.98 }, { 0.02, 1.16 }, { 0.2, 1.22 }, { 0.4, 1.08 }, { 0.55, 0.78 }, { 0.62, 0.4 }, { 0.635, 0.01 } }, 28)
end

local function mbt(detail, id)
	local M = new(detail)
	local t80, t90 = id == "T-80BVM", id == "T-90M"
	mbtHull(M, { len = 6.9, drums = not t80, eraSkirts = if t90 then 6 else 3 })
	local L = 3.45
	if t80 then
		M:mat("dark"):box(V(0, 1.1, L + 0.03), V(1.15, 0.42, 0.12)) -- turbine exhaust
		for i = 0, 5 do
			M:mat("metal"):box(V(-0.46 + i * 0.185, 1.1, L + 0.1), V(0.03, 0.4, 0.06))
		end
		M:mark("exhaust", V(0, 1.1, L + 0.2), V(0, 0.1, 1))
		mbtTracks(M, { wheels = { -2.35, -1.45, -0.62, 0.28, 1.18, 2.02 }, front = -3.05, rear = 3.0 })
	else
		M:mat("dark"):box(V(-1.74, 1.22, 2.2), V(0.1, 0.16, 0.55))
		M:mark("exhaust", V(-1.85, 1.22, 2.2), V(-1, 0.2, 0.3))
		mbtTracks(M, { wheels = { -2.3, -1.42, -0.54, 0.34, 1.22, 2.1 }, front = -3.02, rear = 2.98 })
	end
	local tz = -0.25
	local trun = V(0, 1.78, tz - 1.0)
	turretNode(M, V(0, 1.45, tz), trun)
	if t90 then
		-- welded turret with bustle and Relikt wedges
		M:mat("body"):prism({ { -0.55, -1.28 + tz }, { 0.55, -1.28 + tz }, { 1.38, -0.45 + tz }, { 1.32, 0.75 + tz }, { 0.95, 1.2 + tz }, { -0.95, 1.2 + tz }, { -1.32, 0.75 + tz }, { -1.38, -0.45 + tz } }, "y", 1.44, 2.02)
		M:prism({ { -0.45, -1.1 + tz }, { 0.45, -1.1 + tz }, { 1.12, -0.35 + tz }, { 1.08, 0.7 + tz }, { -1.08, 0.7 + tz }, { -1.12, -0.35 + tz } }, "y", 2.02, 2.12)
		M:mirror(function()
			for i = 0, 2 do
				local p0, p1 = V(0.42 + i * 0.36, 0, -1.55 + i * 0.36 + tz), V(0.76 + i * 0.36, 0, -1.22 + i * 0.36 + tz)
				local n = V(0.5, 0, -0.5)
				M:loft({ { V(p0.x, 1.5, p0.z), V(p1.x, 1.5, p1.z), V(p1.x, 2.08, p1.z), V(p0.x, 2.08, p0.z) }, { p0 + n * 0.62 + V(0, 1.72, 0), p1 + n * 0.62 + V(0, 1.72, 0), p1 + n * 0.62 + V(0, 1.78, 0), p0 + n * 0.62 + V(0, 1.78, 0) } })
			end
			for i = 0, 2 do
				M:box(V(1.42, 1.76, 0.02 + i * 0.42 + tz), V(0.14, 0.44, 0.38))
			end
			smoke(M, V(1.15, 2.02, 0.5 + tz), 1, 4)
		end)
		M:mat("body"):box(V(0, 1.74, 1.72 + tz), V(2.1, 0.5, 1.05), { 0.96, 0.96 })
		M:mat("metal")
		for i = 0, 8 do -- slat cage round the bustle
			M:box(V(0, 1.5 + i * 0.065, 2.32 + tz), V(2.2, 0.02, 0.03))
		end
		M:mat("lens"):box(V(-0.55, 2.24, -0.62 + tz), V(0.24, 0.16, 0.03))
		M:mat("body"):box(V(-0.55, 2.22, -0.38 + tz), V(0.38, 0.26, 0.44))
		hatch(M, V(0.52, 2.12, 0.12 + tz), 0.33, 5)
		hatch(M, V(-0.52, 2.12, 0.25 + tz), 0.3, 0)
		M:mat("body"):box(V(0.52, 2.38, 0.42 + tz), V(0.3, 0.36, 0.3))
		mg(M, V(0.52, 2.62, 0.3 + tz), 1.25)
		M:mat("lens"):cyl(V(0.72, 2.6, 0.08 + tz), V(0.72, 2.6, 0.14 + tz), 0.08, 0.08, 12)
	else
		castTurret(M, { y = 1.45, z = tz })
		if t80 then
			cheeks(M, 1.72, 1.12, 5, 0.5, 0.42, 19, 17)
			era(M, V(0, 2.02, -0.5 + tz), { 12, 0, 0 }, 6, 2, 0.28, 0.3, 0.07)
		else
			cheeks(M, 1.72, 1.12, 4, 0.48, 0.34, 21, 19)
			era(M, V(0, 2.03, -0.46 + tz), { 14, 0, 0 }, 5, 2, 0.3, 0.32, 0.07)
		end
		M:mirror(function()
			smoke(M, V(1.02, 1.95, -0.1 + tz), 1, if t80 then 4 else 5)
			M:mat("body"):box(V(0.8, 1.76, 1.08 + tz), V(0.7, 0.42, 0.42), { 0.95, 0.95 })
		end)
		M:mat("body"):box(V(0, 1.78, 1.28 + tz), V(1.0, 0.4, 0.42))
		M:mat("body"):box(V(-0.55, 2.12, -0.52 + tz), V(0.36, 0.3, 0.46))
		M:mat("lens"):box(V(-0.55, 2.13, -0.76 + tz), V(0.24, 0.17, 0.03))
		hatch(M, V(0.5, 2.0, 0.15 + tz), 0.34, 5)
		hatch(M, V(-0.5, 1.98, 0.3 + tz), 0.3, 0)
		mg(M, V(0.5, 2.42, 0.1 + tz), 1.3)
		if t80 then -- snorkel tube
			M:mat("body"):cyl(V(-0.95, 1.82, 1.62 + tz), V(0.95, 1.82, 1.62 + tz), 0.14, 0.14, 14)
		end
	end
	M:mat("steel"):cyl(V(-0.85, 2.0, 0.85 + tz), V(-0.9, 3.7, 1.05 + tz), 0.014, 0.008, 5)
	mainGun(M, trun, 5.2, {})
	M:mark("eye", V(0.5, 2.62, 0.35 + tz))
	return M
end
G["T-72B3"] = function(d)
	return mbt(d, "T-72B3")
end
G["T-80BVM"] = function(d)
	return mbt(d, "T-80BVM")
end
G["T-90M"] = function(d)
	return mbt(d, "T-90M")
end

G["T-14"] = function(detail)
	local M = new(detail)
	local L = 4.3
	M:mat("body"):prism({ { -L, 1.0 }, { -L + 0.6, 0.5 }, { L - 0.5, 0.5 }, { L, 0.9 }, { L - 0.05, 1.55 }, { -L + 1.9, 1.62 } }, "x", -1.05, 1.05)
	M:mirror(function()
		M:prism({ { -L + 0.25, 1.12 }, { L - 0.1, 1.1 }, { L - 0.05, 1.52 }, { -L + 1.75, 1.6 } }, "x", 1.03, 1.78)
		for i = 0, 6 do
			M:box(V(1.84, 1.06, -L + 1.0 + i * 0.86), V(0.13, 0.86, 0.82), { 0.7, 0.98 })
		end
		M:mat("metal")
		for i = 0, 7 do
			M:box(V(1.84, 0.72 + i * 0.1, L - 0.75), V(0.05, 0.025, 1.3))
		end
		headlight(M, V(0.85, 1.42, -L + 0.95), 0.09)
		M:mat("body"):box(V(1.4, 0.98, -L + 0.1), V(0.7, 0.05, 0.6))
	end)
	era(M, V(0, 1.33, -L + 0.98), { 18, 0, 0 }, 6, 4, 0.33, 0.36, 0.08)
	hatch(M, V(-0.5, 1.6, -L + 2.15), 0.3, 3)
	hatch(M, V(0.5, 1.6, -L + 2.15), 0.3, 3)
	M:mat("dark")
	for i = 0, 6 do
		M:box(V(0, 1.6, L - 1.9 + i * 0.22), V(1.6, 0.03, 0.1))
	end
	M:mark("exhaust", V(-1.8, 1.3, 3.0), V(-1, 0.2, 0.3))
	tracks(M, { x = 1.46, w = 0.6, r = 0.36, wheels = { -3.05, -2.1, -1.22, -0.34, 0.54, 1.42, 2.4 }, idler = { -3.78, 0.76, 0.3 }, sprocket = { 3.55, 0.76, 0.33 }, rollers = { -2, -0.3, 1.4 }, rollerY = 0.94 })
	local tz = 0.75
	local trun = V(0, 2.12, tz - 1.0)
	turretNode(M, V(0, 1.62, tz), trun)
	-- faceted uncrewed turret shell
	local function sec(z, wb, wm, wt, y0, y1, y2)
		return { V(-wb, y0, z), V(wb, y0, z), V(wm, y1, z), V(wt, y2, z), V(-wt, y2, z), V(-wm, y1, z) }
	end
	M:mat("body"):loft({ sec(tz - 1.75, 0.5, 0.62, 0.42, 1.72, 2.0, 2.3), sec(tz - 0.95, 1.1, 1.32, 0.86, 1.66, 2.0, 2.52), sec(tz + 0.9, 1.25, 1.45, 0.95, 1.66, 2.0, 2.56), sec(tz + 2.1, 1.05, 1.22, 0.9, 1.72, 2.05, 2.5) })
	M:mirror(function() -- Afghanit launch tubes under the lower facets
		M:mat("dark")
		for i = 0, 4 do
			local z = tz - 0.75 + i * 0.32
			M:cyl(V(1.16, 1.76, z + 0.1), V(1.42, 1.78, z - 0.22), 0.085, 0.085, 10)
		end
		M:mat("lens"):box(V(1.24, 2.22, tz - 0.55), V(0.03, 0.22, 0.32))
		for i = 0, 2 do
			M:mat("dark"):cyl(V(0.62 + i * 0.13, 2.5, tz + 1.55), V(0.66 + i * 0.13, 2.72, tz + 1.5), 0.05, 0.05, 8)
		end
	end)
	M:mat("body"):cyl(V(0.42, 2.52, tz - 0.1), V(0.42, 2.72, tz - 0.1), 0.26, 0.24, 16):box(V(0.42, 2.88, tz - 0.1), V(0.4, 0.32, 0.42))
	M:mat("lens"):box(V(0.42, 2.9, tz - 0.32), V(0.28, 0.2, 0.02))
	M:mat("body"):box(V(-0.5, 2.62, tz - 0.55), V(0.42, 0.3, 0.5))
	M:mat("lens"):box(V(-0.5, 2.63, tz - 0.81), V(0.28, 0.18, 0.02))
	mg(M, V(0.42, 3.14, tz - 0.05), 1.1)
	M:mat("steel"):cyl(V(-0.8, 2.5, tz + 1.8), V(-0.85, 4.3, tz + 2.0), 0.014, 0.008, 5)
	mainGun(M, trun, 6.2, { evac = 0.3, r = 0.09 })
	M:mark("eye", V(0.42, 3.05, tz + 0.3))
	return M
end

-- ------------------------------------------------------------------ IFVs
local function ifvHull(M, o)
	local L = o.len / 2
	M:mat("body"):prism(o.profile, "x", -o.inner, o.inner)
	M:mirror(function()
		M:prism(o.sponson, "x", o.inner - 0.02, o.w)
		M:box(V(o.w + 0.03, o.skirtY, o.skirtZ or 0), V(0.04, o.skirtH, o.skirtL))
		headlight(M, V(o.inner - 0.18, o.lampY, o.lampZ), 0.085)
		M:mat("lampRed"):box(V(o.w - 0.2, o.lampY, L - 0.04), V(0.1, 0.06, 0.03))
		for i = 1, o.ports or 0 do -- firing ports and periscopes
			local z = o.portZ + (i - 1) * 0.72
			M:mat("dark"):cyl(V(o.w - 0.02, o.portY, z), V(o.w + 0.04, o.portY, z), 0.075, 0.06, 10)
			M:mat("lens"):box(V(o.w - 0.06, o.portY + 0.24, z), V(0.08, 0.07, 0.16))
		end
		M:mat("body")
	end)
end

local function autocannon(M, trun, len, o)
	M.current = "gun"
	M:mat("body"):box(trun, V(0.3, 0.3, 0.5))
	Parts.gunBarrel(M, trun + V(o.dx or 0, 0, -0.2), trun + V(o.dx or 0, 0, -len), 0.042, { brake = 0.2 })
	M:mark("muzzle", trun + V(o.dx or 0, 0, -len))
	M:mark("coax", trun + V(0.18, 0, -0.5))
	M:mark("sight", trun + V(-0.35, 0.35, -0.1))
	M.current = "turret"
end

G["BMP-2"] = function(detail)
	local M = new(detail)
	local L = 3.35
	ifvHull(M, {
		len = 6.7, inner = 1.02, w = 1.55, profile = { { -L, 1.18 }, { -L + 0.95, 0.42 }, { L - 0.3, 0.42 }, { L, 0.85 }, { L - 0.06, 1.66 }, { -L + 2.05, 1.62 } },
		sponson = { { -L + 0.12, 1.14 }, { L - 0.08, 1.06 }, { L - 0.12, 1.64 }, { -L + 2.0, 1.6 } }, skirtY = 0.98, skirtH = 0.24, skirtL = 6.0, lampY = 1.42, lampZ = -L + 0.72, ports = 3, portY = 1.36, portZ = 0.75,
	})
	M:mat("body"):at(V(0, 1.42, -L + 1.0), { 12.3, 0, 0 }, function() -- ribbed bow plate
		for i = 0, 6 do
			M:box(V(0, 0.03, -0.75 + i * 0.24), V(1.9, 0.05, 0.05))
		end
	end)
	M:mirror(function() -- bulged rear fuel doors
		M:mat("body"):box(V(0.5, 1.15, L + 0.05), V(0.84, 0.85, 0.2), { 0.94, 0.8 })
		M:mat("steel"):cyl(V(0.12, 1.2, L + 0.16), V(0.12, 1.32, L + 0.16), 0.02, 0.02, 6)
		hatch(M, V(0.55, 1.64, 1.9), 0.3, 0)
	end)
	hatch(M, V(-0.6, 1.62, -1.0), 0.27, 3)
	M:mark("exhaust", V(1.4, 1.68, -0.5), V(0.4, 1, 0))
	tracks(M, { x = 1.28, w = 0.34, r = 0.3, wheels = { -2.1, -1.32, -0.55, 0.25, 1.05, 1.95 }, idler = { 2.75, 0.66, 0.25 }, sprocket = { -2.78, 0.7, 0.27 }, sprocketFront = true, rollers = { -1.4, 0, 1.4 }, rollerY = 0.8 })
	local tz = 0.25
	local trun = V(0, 1.98, tz - 0.62)
	turretNode(M, V(0, 1.64, tz), trun)
	M:mat("body"):lathe(V(0, 1.62, tz), V(0, 1, 0), { { 0, 1.0 }, { 0.12, 1.02 }, { 0.42, 0.72 }, { 0.47, 0.62 }, { 0.475, 0.01 } }, 26)
	hatch(M, V(0.36, 2.08, tz + 0.1), 0.26, 4)
	hatch(M, V(-0.36, 2.08, tz + 0.1), 0.24, 2)
	M:mirror(function()
		smoke(M, V(0.82, 1.82, tz - 0.2), 1, 3)
	end)
	M:mat("steel"):cyl(V(0, 2.08, tz + 0.12), V(0, 2.3, tz + 0.12), 0.05, 0.05, 8)
	M:mat("bomb"):cyl(V(0, 2.38, tz - 0.5), V(0, 2.38, tz + 0.7), 0.085, 0.085, 12) -- Konkurs tube
	M:mark("atgm", V(0, 2.38, tz - 0.6))
	autocannon(M, trun, 2.9, {})
	M:mark("eye", V(0.36, 2.55, tz + 0.2))
	return M
end

-- Bakhcha-U: 100 mm launcher with coaxial 30 mm (BMP-3, BMD-4)
local function bakhcha(M, y, tz)
	local trun = V(0, y + 0.34, tz - 0.72)
	turretNode(M, V(0, y, tz), trun)
	M:mat("body"):lathe(V(0, y - 0.02, tz), V(0, 1, 0), { { 0, 1.06 }, { 0.1, 1.12 }, { 0.42, 0.86 }, { 0.52, 0.7 }, { 0.53, 0.01 } }, 26)
	M:prism({ { -0.55, -1.3 + tz }, { 0.55, -1.3 + tz }, { 0.98, -0.45 + tz }, { -0.98, -0.45 + tz } }, "y", y + 0.04, y + 0.42)
	M:box(V(0, y + 0.26, tz + 1.05), V(1.3, 0.34, 0.5))
	hatch(M, V(0.42, y + 0.5, tz + 0.15), 0.27, 4)
	hatch(M, V(-0.42, y + 0.5, tz + 0.15), 0.27, 3)
	M:mat("body"):box(V(-0.42, y + 0.62, tz - 0.4), V(0.32, 0.26, 0.4))
	M:mat("lens"):box(V(-0.42, y + 0.63, tz - 0.61), V(0.22, 0.15, 0.02))
	M:mirror(function()
		smoke(M, V(0.95, y + 0.25, tz - 0.25), 1, 3)
	end)
	M.current = "gun"
	M:mat("body"):box(trun + V(0, 0, -0.1), V(0.62, 0.36, 0.5))
	Parts.gunBarrel(M, trun + V(0, 0, -0.3), trun + V(0, 0, -2.7), 0.075, { mat = "gunmetal" })
	Parts.gunBarrel(M, trun + V(0.17, 0.02, -0.3), trun + V(0.17, 0.02, -2.5), 0.04, { brake = 0.18 })
	M:mat("gunmetal"):box(trun + V(0.08, 0, -1.8), V(0.36, 0.14, 0.06))
	M:mark("muzzle", trun + V(0.17, 0.02, -2.5))
	M:mark("muzzle2", trun + V(0, 0, -2.7))
	M:mark("coax", trun + V(-0.18, 0, -0.5))
	M:mark("sight", trun + V(-0.42, 0.35, 0.1))
	M.current = "turret"
	M:mark("atgm", trun + V(0, 0, -2.7))
	M:mark("eye", V(0.42, y + 0.98, tz + 0.25))
end

G["BMP-3"] = function(detail)
	local M = new(detail)
	local L = 3.6
	ifvHull(M, {
		len = 7.2, inner = 1.0, w = 1.6, profile = { { -L, 1.32 }, { -L + 0.75, 0.46 }, { L - 0.35, 0.46 }, { L, 0.9 }, { L - 0.02, 1.62 }, { -L + 1.5, 1.72 } },
		sponson = { { -L + 0.05, 1.28 }, { L - 0.02, 1.06 }, { L - 0.05, 1.6 }, { -L + 1.45, 1.7 } }, skirtY = 0.98, skirtH = 0.3, skirtL = 6.3, lampY = 1.5, lampZ = -L + 0.55, ports = 2, portY = 1.42, portZ = 0.95,
	})
	M:mat("body"):box(V(0, 1.5, -L + 0.5), V(2.0, 0.05, 0.72)) -- folded trim vane
	M:mirror(function()
		mg(M, V(1.1, 1.58, -L + 0.7), 0.7)
		hatch(M, V(0.62, 1.72, -1.75), 0.26, 2)
	end)
	hatch(M, V(0, 1.72, -1.95), 0.28, 3)
	M:mat("dark")
	for i = 0, 4 do
		M:box(V(0, 1.66, 2.1 + i * 0.24), V(2.2, 0.03, 0.1))
	end
	M:mark("exhaust", V(1.62, 1.3, 2.6), V(1, 0.3, 0.2))
	tracks(M, { x = 1.36, w = 0.38, r = 0.31, wheels = { -2.2, -1.38, -0.55, 0.28, 1.1, 1.95 }, idler = { -2.95, 0.74, 0.26 }, sprocket = { 2.85, 0.72, 0.28 }, rollers = { -1.4, 0, 1.4 }, rollerY = 0.86 })
	bakhcha(M, 1.72, 0.1)
	return M
end

G["BMD-4"] = function(detail)
	local M = new(detail)
	local L = 3.0
	ifvHull(M, {
		len = 6.0, inner = 0.98, w = 1.5, profile = { { -L, 1.1 }, { -L + 0.7, 0.42 }, { L - 0.3, 0.42 }, { L, 0.85 }, { L - 0.03, 1.5 }, { -L + 1.65, 1.56 } },
		sponson = { { -L + 0.08, 1.08 }, { L - 0.05, 0.98 }, { L - 0.07, 1.48 }, { -L + 1.6, 1.54 } }, skirtY = 0.92, skirtH = 0.24, skirtL = 5.2, lampY = 1.34, lampZ = -L + 0.6, ports = 1, portY = 1.3, portZ = 1.5,
	})
	M:mirror(function()
		hatch(M, V(0.6, 1.56, -1.35), 0.25, 2)
		M:mat("dark"):cyl(V(0.6, 0.72, L - 0.06), V(0.6, 0.72, L + 0.05), 0.22, 0.24, 16) -- water jets
	end)
	hatch(M, V(0, 1.56, -1.5), 0.26, 3)
	M:mark("exhaust", V(1.5, 1.2, 2.2), V(1, 0.3, 0.2))
	tracks(M, { x = 1.26, w = 0.38, r = 0.3, wheels = { -1.75, -0.92, -0.1, 0.72, 1.55 }, idler = { -2.4, 0.66, 0.24 }, sprocket = { 2.35, 0.68, 0.26 }, rollers = { -1.1, 0, 1.1 }, rollerY = 0.8 })
	bakhcha(M, 1.56, 0.05)
	return M
end

-- ------------------------------------------------------------------ wheeled APCs
local function btr(detail, a82)
	local M = new(detail)
	local L = 3.8
	local function sec(z, wb, wm, wt, y0, y1, y2)
		return { V(-wb, y0, z), V(wb, y0, z), V(wm, y1, z), V(wt, y2, z), V(-wt, y2, z), V(-wm, y1, z) }
	end
	M:mat("body"):loft({ sec(-L, 0.42, 0.62, 0.55, 1.0, 1.12, 1.2), sec(-L + 0.85, 0.72, 1.34, 1.0, 0.62, 1.28, 1.72), sec(-L + 1.6, 0.78, 1.42, 1.02, 0.55, 1.32, 2.02), sec(1.4, 0.78, 1.42, 1.02, 0.55, 1.32, 2.06), sec(L - 0.65, 0.78, 1.4, 1.05, 0.55, 1.32, 1.94), sec(L, 0.6, 1.2, 0.9, 0.85, 1.32, 1.72) })
	M:mirror(function(_, side)
		for i, z in { -2.55, -1.2, 0.35, 1.75 } do
			local c = V(1.22, 0.56, z)
			M:node("wheel" .. side .. i, c, V(1, 0, 0))
			Parts.tyre(M, c, 0.56, 0.34, "body", 22)
			M:mat("rubber")
			if M.detail > 0.6 then
				for k = 0, 17 do -- chunky tread blocks
					local a = k / 18 * 360
					M:at(c, { a, 0, 0 }, function()
						M:box(V(if k % 2 == 0 then 0.07 else -0.07, 0.565, 0), V(0.18, 0.03, 0.09))
					end)
				end
			end
			M.current = "hull"
			M:mat("body"):box(V(1.3, 1.24, z), V(0.36, 0.04, 1.2))
		end
		-- windscreen shutters, side door, ports, exhaust
		M:mat("glass"):at(V(0.42, 1.82, -L + 1.2), { -58, 0, 0 }, function()
			M:box(V(0, 0, 0), V(0.52, 0.26, 0.03))
		end)
		M:mat("body"):at(V(0.42, 2.02, -L + 1.32), { 14, 0, 0 }, function()
			M:box(V(0, 0, 0), V(0.58, 0.03, 0.34))
		end)
		M:mat("dark"):at(V(1.25, 1.66, 0.0), { 0, 0, 30 }, function()
			M:box(V(0, 0, 0), V(0.03, 0.66, 0.9))
			M:box(V(0.02, -0.05, 0.9), V(0.03, 0.12, 0.12))
			M:box(V(0.02, -0.05, 1.5), V(0.03, 0.12, 0.12))
		end)
		M:mat("dark"):cyl(V(1.24, 1.62, 1.85), V(1.24, 1.62, 3.0), 0.14, 0.14, 12)
		headlight(M, V(0.72, 1.52, -L + 0.62), 0.09)
		M:mat("lampRed"):box(V(0.95, 1.5, L - 0.16), V(0.1, 0.06, 0.05))
	end)
	M:mark("exhaust", V(1.24, 1.62, 3.1), V(0.2, 0.1, 1))
	M:mat("body"):box(V(0, 1.36, -L + 0.2), V(1.3, 0.05, 0.6))
	M:mat("dark")
	for i = 0, 5 do
		M:box(V(0, 2.02, 1.9 + i * 0.22), V(1.5, 0.03, 0.09))
	end
	hatch(M, V(-0.45, 2.03, -1.75), 0.27, 2)
	hatch(M, V(0.45, 2.03, -1.75), 0.27, 2)
	local tz = -0.7
	local trun = V(0, 2.32, tz - 0.4)
	turretNode(M, V(0, 2.04, tz), trun)
	if a82 then
		M:mat("body"):lathe(V(0, 2.03, tz), V(0, 1, 0), { { 0, 0.72 }, { 0.1, 0.74 }, { 0.3, 0.6 }, { 0.34, 0.3 }, { 0.345, 0.01 } }, 20)
		M:box(V(-0.38, 2.52, tz + 0.05), V(0.34, 0.34, 0.9), { 0.9, 0.9 }):box(V(0.38, 2.52, tz + 0.05), V(0.34, 0.34, 0.9), { 0.9, 0.9 })
		M:mat("lens"):box(V(-0.38, 2.54, tz - 0.42), V(0.22, 0.18, 0.02))
		autocannon(M, trun + V(0, 0.18, 0), 2.7, {})
	else
		M:mat("body"):lathe(V(0, 2.03, tz), V(0, 1, 0), { { 0, 0.66 }, { 0.08, 0.68 }, { 0.42, 0.42 }, { 0.46, 0.3 }, { 0.465, 0.01 } }, 20)
		M:mat("body"):box(V(-0.36, 2.5, tz - 0.05), V(0.2, 0.2, 0.26))
		M:mat("lens"):box(V(-0.36, 2.5, tz - 0.19), V(0.14, 0.12, 0.02))
		autocannon(M, trun, 1.75, {})
	end
	M:mirror(function()
		smoke(M, V(0.5, 2.3, tz + 0.45), 1, 3)
	end)
	M:mark("eye", V(0.4, 2.85, tz + 0.2))
	return M
end
G["BTR-80"] = function(d)
	return btr(d, false)
end
G["BTR-82A"] = function(d)
	return btr(d, true)
end

-- ------------------------------------------------------------------ soft-skins
local function truckWheel(M, name, c, r, w)
	M:node(name, c, V(1, 0, 0))
	Parts.tyre(M, c, r, w, "body", 20)
	if M.detail > 0.6 then
		M:mat("rubber")
		for k = 0, 15 do
			M:at(c, { k / 16 * 360, 0, 0 }, function()
				M:box(V(if k % 2 == 0 then w * 0.2 else -w * 0.2, r * 1.005, 0), V(w * 0.5, 0.03, r * 0.16))
			end)
		end
	end
	M.current = "hull"
end

local function cabin(M, eye, wheelZ, width) -- dash, steering wheel, seats
	M:mat("dark"):box(V(0, eye.y - 0.42, wheelZ - 0.22), V(width, 0.3, 0.26))
	M:mat("interior"):box(V(eye.x, eye.y - 0.36, wheelZ - 0.085), V(0.42, 0.16, 0.02))
	M:mat("lampAmber"):box(V(eye.x + 0.1, eye.y - 0.33, wheelZ - 0.07), V(0.03, 0.02, 0.01))
	M:node("steer", V(eye.x, eye.y - 0.42, wheelZ + 0.12), V(0, 0.45, 1))
	M:mat("dark"):at(V(eye.x, eye.y - 0.42, wheelZ + 0.12), { -62, 0, 0 }, function()
		for k = 0, 15 do
			local a, b = k / 16 * math.pi * 2, (k + 1) / 16 * math.pi * 2
			M:cyl(V(math.cos(a) * 0.21, 0, math.sin(a) * 0.21), V(math.cos(b) * 0.21, 0, math.sin(b) * 0.21), 0.016, 0.016, 5)
		end
		M:cyl(V(-0.2, 0, 0), V(0.2, 0, 0), 0.014, 0.014, 5):cyl(V(0, 0, 0), V(0, 0, 0.2), 0.014, 0.014, 5):cyl(V(0, -0.35, 0), V(0, 0.03, 0), 0.025, 0.04, 8)
	end)
	M.current = "hull"
	for _, x in { eye.x, -eye.x } do
		M:mat("dark"):box(V(x, eye.y - 0.72, eye.z + 0.05), V(0.52, 0.14, 0.5)):box(V(x, eye.y - 0.42, eye.z + 0.32), V(0.52, 0.62, 0.12))
	end
	Parts.pilot(M, eye, "fabric")
	M:mark("eye", eye)
	M:mark("panel", V(eye.x, eye.y - 0.36, wheelZ - 0.07), V(0, 0, 1))
	M.attach.panel.size = { 0.4, 0.15 }
end

G["UAZ-469"] = function(detail)
	local M = new(detail)
	M:mat("body"):prism({ { -1.98, 0.62 }, { -1.98, 1.02 }, { -1.9, 1.12 }, { -0.72, 1.2 }, { -0.62, 0.62 } }, "x", -0.66, 0.66) -- bonnet
	M:mirror(function()
		M:prism({ { -2.0, 0.92 }, { -1.9, 1.02 }, { -0.75, 1.04 }, { -0.62, 0.5 }, { -0.82, 0.5 }, { -0.95, 0.82 }, { -1.2, 0.93 }, { -1.5, 0.93 }, { -1.8, 0.8 } }, "x", 0.62, 0.9)
		M:prism({ { -0.64, 0.42 }, { 0.72, 0.42 }, { 0.8, 0.8 }, { 1.0, 0.93 }, { 1.35, 0.93 }, { 1.6, 0.78 }, { 1.95, 0.6 }, { 1.95, 1.16 }, { -0.64, 1.16 } }, "x", 0.8, 0.88)
		M:mat("dark"):box(V(0.885, 0.78, 0.05), V(0.012, 0.7, 0.02)):box(V(0.885, 0.78, 0.74), V(0.012, 0.7, 0.02)):cyl(V(0.89, 1.0, 0.2), V(0.92, 1.0, 0.2), 0.03, 0.03, 8)
		M:mat("steel"):cyl(V(0.95, 1.2, -0.62), V(1.05, 1.45, -0.66), 0.012, 0.012, 5)
		M:mat("dark"):box(V(1.06, 1.5, -0.66), V(0.14, 0.2, 0.04))
		headlight(M, V(0.47, 0.84, -2.0), 0.1)
		M:mat("lampAmber"):cyl(V(0.7, 0.98, -2.0), V(0.7, 0.98, -1.95), 0.045, 0.045, 10)
		M:mat("lampRed"):box(V(0.76, 0.86, 1.965), V(0.1, 0.08, 0.02))
	end)
	M:mirror(function(_, side)
		truckWheel(M, "wheel" .. side .. "1", V(0.74, 0.39, -1.36), 0.39, 0.22)
		truckWheel(M, "wheel" .. side .. "2", V(0.74, 0.39, 1.16), 0.39, 0.22)
	end)
	M:mat("body"):box(V(0, 0.5, 0.65), V(1.64, 0.08, 2.6)):box(V(0, 0.8, 1.93), V(1.64, 0.7, 0.05))
	M:mat("dark"):box(V(0, 0.8, -1.985), V(0.66, 0.24, 0.02)):box(V(0, 0.56, -2.08), V(1.6, 0.13, 0.08)):box(V(0, 0.52, 2.04), V(1.5, 0.12, 0.07)):cyl(V(0, 0.4, -1.36), V(0, 0.4, -1.36) + V(0.7, 0, 0), 0.05, 0.05, 8):cyl(V(0, 0.4, -1.36), V(-0.7, 0.4, -1.36), 0.05, 0.05, 8):cyl(V(-0.7, 0.4, 1.16), V(0.7, 0.4, 1.16), 0.05, 0.05, 8)
	M:mat("metal")
	for i = 0, 7 do
		M:box(V(-0.29 + i * 0.083, 0.8, -1.998), V(0.02, 0.22, 0.012))
	end
	-- windscreen frame and hood bows
	local function hoop(z, h, lean)
		M:mat("body"):cyl(V(-0.8, 1.14, z), V(-0.76, h, z + lean), 0.028, 0.028, 6):cyl(V(0.8, 1.14, z), V(0.76, h, z + lean), 0.028, 0.028, 6):cyl(V(-0.76, h, z + lean), V(0.76, h, z + lean), 0.028, 0.028, 6)
	end
	hoop(-0.66, 1.76, 0.12)
	hoop(0.55, 1.86, 0)
	hoop(1.75, 1.8, 0)
	M:mat("glass"):prism({ { -0.655, 1.18 }, { -0.635, 1.18 }, { -0.525, 1.74 }, { -0.545, 1.74 } }, "x", -0.74, 0.74)
	M:mat("canvas"):prism({ { 0.5, 1.88 }, { 1.78, 1.83 }, { 1.98, 1.14 }, { 1.95, 1.14 }, { 1.74, 1.79 }, { 0.5, 1.845 } }, "x", -0.8, 0.8)
	M:mat("dark"):box(V(0, 0.82, 1.3), V(1.2, 0.14, 0.5)):box(V(0, 1.1, 1.55), V(1.2, 0.55, 0.12))
	M:at(V(0, 0.95, 2.1), { 0, 90, 0 }, function()
		Parts.tyre(M, V(0, 0, 0), 0.38, 0.2, "body")
	end)
	cabin(M, V(-0.36, 1.42, 0.05), -0.42, 1.5)
	M:node("turret", V(0.0, 1.95, 0.55), V(0, 1, 0))
	M:node("gun", V(0.0, 2.15, 0.55), V(1, 0, 0), "turret")
	mg(M, V(0, 2.15, 0.5), 0.95)
	M:mark("muzzle", V(0, 2.16, -0.45))
	M.current = "hull"
	M:mark("exhaust", V(0.6, 0.35, 2.0), V(0, 0, 1))
	return M
end

local function cargoBed(M, z0, z1, y, w, h)
	M:mat("body"):box(V(0, y, (z0 + z1) / 2), V(w, 0.12, z1 - z0))
	M:mat("wood")
	for i = 0, 2 do
		local yy = y + 0.17 + i * 0.2
		M:box(V(w / 2 - 0.02, yy, (z0 + z1) / 2), V(0.04, 0.18, z1 - z0)):box(V(-w / 2 + 0.02, yy, (z0 + z1) / 2), V(0.04, 0.18, z1 - z0)):box(V(0, yy, z1 - 0.02), V(w, 0.18, 0.04)):box(V(0, yy, z0 + 0.02), V(w, 0.18, 0.04))
	end
	-- canvas tilt with visible bows
	local rings = {}
	local n = 5
	for i = 0, n * 2 do
		local z = z0 + 0.05 + (z1 - z0 - 0.1) * i / (n * 2)
		local sag = if i % 2 == 0 then 0 else 0.035
		table.insert(rings, { V(-w / 2 - 0.01, y + 0.62, z), V(w / 2 + 0.01, y + 0.62, z), V(w / 2 - sag, y + h * 0.82, z), V(w / 2 * 0.72, y + h - sag, z), V(-w / 2 * 0.72, y + h - sag, z), V(-w / 2 + sag, y + h * 0.82, z) })
	end
	M:mat("canvas"):loft(rings)
end

local function chassis(M, z0, z1, y, axles, r)
	M:mat("dark"):box(V(0.42, y, (z0 + z1) / 2), V(0.12, 0.26, z1 - z0)):box(V(-0.42, y, (z0 + z1) / 2), V(0.12, 0.26, z1 - z0))
	for _, z in axles do
		M:cyl(V(-0.85, r, z), V(0.85, r, z), 0.08, 0.08, 8):ball(V(0, r, z), 0.2, 0.2, 0.22, 10)
		M:mirror(function()
			M:mat("dark"):box(V(0.6, r + 0.16, z), V(0.09, 0.06, 1.0))
		end)
	end
end

G["Ural-4320"] = function(detail)
	local M = new(detail)
	local r = 0.6
	local axles = { -2.35, 1.1, 2.5 }
	chassis(M, -3.4, 3.7, 0.92, axles, r)
	-- long bonnet with stepped wings
	M:mat("body"):prism({ { -3.55, 1.1 }, { -3.55, 1.72 }, { -3.45, 1.84 }, { -1.55, 2.0 }, { -1.55, 1.1 } }, "x", -0.62, 0.62)
	M:mirror(function(_, side)
		M:mat("body"):prism({ { -3.6, 1.25 }, { -3.5, 1.42 }, { -1.6, 1.42 }, { -1.45, 0.95 }, { -1.62, 0.95 }, { -1.75, 1.2 }, { -2.0, 1.34 }, { -2.8, 1.34 }, { -3.1, 1.2 } }, "x", 0.6, 1.24)
		headlight(M, V(0.9, 1.33, -3.66), 0.12)
		M:mat("lampAmber"):box(V(1.1, 1.5, -3.45), V(0.12, 0.08, 0.06))
		M:mat("lampRed"):box(V(1.0, 0.95, 3.72), V(0.14, 0.1, 0.03))
		-- doors, glass, mirrors, steps
		M:mat("body"):prism({ { -1.5, 1.1 }, { -0.1, 1.1 }, { -0.1, 1.88 }, { -1.5, 1.88 } }, "x", 1.0, 1.06)
		M:prism({ { -1.5, 1.88 }, { -1.38, 1.88 }, { -1.2, 2.55 }, { -1.3, 2.55 } }, "x", 0.96, 1.03):prism({ { -0.2, 1.88 }, { -0.1, 1.88 }, { -0.1, 2.55 }, { -0.2, 2.55 } }, "x", 0.96, 1.03)
		M:mat("glass"):prism({ { -1.4, 1.88 }, { -0.2, 1.88 }, { -0.2, 2.52 }, { -1.22, 2.52 } }, "x", 0.985, 1.0)
		M:mat("dark"):box(V(1.1, 0.72, -0.9), V(0.3, 0.05, 0.5)):cyl(V(1.06, 2.3, -1.45), V(1.3, 2.3, -1.52), 0.014, 0.014, 5):box(V(1.32, 2.15, -1.53), V(0.18, 0.36, 0.04)):cyl(V(1.07, 1.62, -0.35), V(1.1, 1.62, -0.25), 0.02, 0.02, 6)
		for i, z in axles do
			truckWheel(M, "wheel" .. side .. i, V(1.0, r, z), r, 0.38)
		end
		M:mat("body"):cyl(V(0.98, 0.95, -0.65), V(0.98, 0.95, 0.25), 0.24, 0.24, 14)
	end)
	M:mat("dark"):box(V(0, 1.42, -3.56), V(1.05, 0.52, 0.03)):box(V(0, 0.95, -3.72), V(2.3, 0.24, 0.12))
	M:mat("metal")
	for i = 0, 9 do
		M:box(V(-0.45 + i * 0.1, 1.42, -3.58), V(0.025, 0.5, 0.02))
	end
	M:mat("body"):box(V(0, 1.06, -0.8), V(2.1, 0.08, 1.45)):box(V(0, 2.58, -0.72), V(2.06, 0.08, 1.3), { 0.92, 0.92 }):box(V(0, 1.82, -0.06), V(2.06, 1.5, 0.06)):box(V(0, 1.55, -1.5), V(2.04, 0.75, 0.05))
	M:mat("glass"):prism({ { -1.48, 1.95 }, { -1.46, 1.95 }, { -1.27, 2.54 }, { -1.29, 2.54 } }, "x", -0.95, 0.95)
	M:mat("body"):cyl(V(0, 1.9, -1.49), V(0, 2.55, -1.28), 0.025, 0.025, 6)
	M:at(V(0, 1.7, 0.12), { 0, 90, 0 }, function()
		Parts.tyre(M, V(0, 0, -0.55), 0.55, 0.34, "body")
	end)
	cargoBed(M, 0.45, 4.1, 1.22, 2.4, 2.1)
	cabin(M, V(-0.52, 2.2, -0.55), -1.2, 1.9)
	M:mark("exhaust", V(-0.9, 0.7, 0.4), V(-1, -0.1, 0.4))
	return M
end

G["KamAZ-6350"] = function(detail)
	local M = new(detail)
	local r = 0.61
	local axles = { -3.1, -1.35, 1.75, 3.15 }
	chassis(M, -4.0, 4.5, 0.95, axles, r)
	M:mat("body"):box(V(0, 1.35, -3.15), V(2.4, 0.1, 1.7)) -- cab floor
	M:box(V(0, 1.72, -4.0), V(2.4, 0.72, 0.08)):box(V(0, 2.2, -2.3), V(2.4, 1.75, 0.07)):box(V(0, 3.06, -3.12), V(2.36, 0.1, 1.62), { 0.95, 0.93 })
	M:mirror(function(_, side)
		M:mat("body"):prism({ { -4.0, 1.38 }, { -2.3, 1.38 }, { -2.3, 2.12 }, { -4.0, 2.12 } }, "x", 1.14, 1.2)
		M:prism({ { -4.02, 2.08 }, { -3.88, 2.08 }, { -3.74, 3.02 }, { -3.84, 3.02 } }, "x", 1.1, 1.18):prism({ { -2.62, 2.1 }, { -2.27, 2.1 }, { -2.27, 3.02 }, { -2.62, 3.02 } }, "x", 1.1, 1.18)
		M:mat("glass"):prism({ { -3.9, 2.12 }, { -2.62, 2.12 }, { -2.62, 3.0 }, { -3.76, 3.0 } }, "x", 1.13, 1.145)
		M:mat("dark"):prism({ { -4.05, 0.95 }, { -4.05, 1.36 }, { -2.35, 1.36 }, { -2.35, 1.1 }, { -2.5, 1.3 }, { -3.7, 1.3 }, { -3.85, 0.95 } }, "x", 0.85, 1.24)
		M:cyl(V(1.2, 2.9, -3.95), V(1.42, 2.85, -4.05), 0.016, 0.016, 5):box(V(1.44, 2.55, -4.06), V(0.2, 0.55, 0.05))
		headlight(M, V(0.92, 1.12, -4.16), 0.1)
		M:mat("lampAmber"):box(V(1.12, 1.12, -4.15), V(0.1, 0.12, 0.03))
		M:mat("lampRed"):box(V(1.0, 1.0, 4.52), V(0.16, 0.1, 0.03))
		for i, z in axles do
			truckWheel(M, "wheel" .. side .. i, V(1.02, r, z), r, 0.4)
		end
		M:mat("body"):box(V(1.0, 0.95, 0.2), V(0.5, 0.55, 1.3))
	end)
	M:mat("dark"):box(V(0, 1.02, -4.1), V(2.46, 0.36, 0.12)):box(V(0, 1.72, -4.05), V(1.5, 0.16, 0.02)):box(V(0, 1.5, -4.05), V(1.5, 0.1, 0.02))
	M:mat("glass"):prism({ { -4.0, 2.1 }, { -3.98, 2.1 }, { -3.82, 3.02 }, { -3.84, 3.02 } }, "x", -1.1, 1.1)
	M:at(V(0, 2.0, -1.95), { 0, 90, 0 }, function()
		Parts.tyre(M, V(0, 0, 0.6), 0.58, 0.36, "body")
	end)
	M:mat("dark"):cyl(V(0.7, 1.2, -2.0), V(0.7, 2.9, -2.0), 0.1, 0.1, 10)
	M:mark("exhaust", V(0.7, 2.95, -2.0), V(0, 1, 0.3))
	cargoBed(M, -1.45, 4.6, 1.38, 2.5, 2.1)
	cabin(M, V(-0.6, 2.55, -2.95), -3.62, 2.2)
	return M
end

-- the building blocks, shared with the other nations' vehicles
G.kit = { new = new, tracks = tracks, headlight = headlight, hatch = hatch, smoke = smoke, mg = mg, era = era, turretNode = turretNode, mainGun = mainGun, cheeks = cheeks, ifvHull = ifvHull, autocannon = autocannon, bakhcha = bakhcha, truckWheel = truckWheel, cabin = cabin, cargoBed = cargoBed, chassis = chassis }
return G
