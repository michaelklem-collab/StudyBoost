--!nonstrict
-- Helicopters of the United States, Germany and China. Conventions as in Helicopters.
local Mesh = require(script.Parent.Parent.Geometry.Mesh)
local Parts = require(script.Parent.Parts)
local K = require(script.Parent.Helicopters).kit
local V = Mesh.V
local H = {}
local UP = V(1, 0, 0)

local function lights(M, x, y, z)
	M:mirror(function(_, side)
		M:mark("tip" .. side, V(x, y, z))
		M.attach["tip" .. side].nav = if side == "R" then "green" else "red"
	end)
end
local function pods(M, list)
	M:mirror(function(_, side)
		for i, s in list do
			M:mat("steel"):cyl(V(s.root, s.y + 0.45, s.z), V(s.x, s.y + 0.3, s.z), 0.05, 0.05, 8)
			M:node("store" .. i .. side, V(0, 0, 0))
			Parts.pod(M, V(s.x, s.y, s.z), s.len or 1.7, s.r or 0.2, 7)
			M:mark("store" .. i .. side, V(s.x, s.y, s.z - 0.8))
			M.current = "hull"
		end
	end)
end
local function doorGun(M, p)
	M:node("turret", p, V(0, 1, 0))
	M:node("gun", p, V(1, 0, 0), "turret")
	Parts.gunBarrel(M, p + V(0, 0, 0.5), p + V(0, 0, -0.7), 0.024, {})
	M:mark("muzzle", p + V(0, 0, -0.7))
	M.current = "hull"
end
local function skids(M, x, y, z0, z1, legs)
	M:mirror(function(_, side)
		M:mat("steel"):cyl(V(x, y, z0), V(x, y, z1), 0.05, 0.05, 8):cyl(V(x, y, z0), V(x, y + 0.22, z0 - 0.3), 0.05, 0.04, 8)
		for _, l in legs do
			M:cyl(V(l[1], l[2], l[3]), V(x, y, l[3]), 0.045, 0.045, 8)
		end
		-- skid shoes double as contact points for the landing physics
		M:node("wheel" .. side, V(x, y, legs[#legs][3]), UP)
		M:mat("rubber"):box(V(x, y - 0.05, legs[#legs][3]), V(0.12, 0.05, 0.6))
		M.current = "hull"
	end)
	M:node("wheelN", V(0, y, legs[1][3]), UP)
	M:mat("rubber"):box(V(x, y - 0.05, legs[1][3]), V(0.12, 0.05, 0.6)):box(V(-x, y - 0.05, legs[1][3]), V(0.12, 0.05, 0.6))
	M.current = "hull"
end

H["UH-1"] = function(detail)
	local M = K.new(detail, 4.6)
	M:mat("body"):body({
		{ 0, -0.45, 0.2, 0.12, 0.14 }, { 0.3, -0.4, 0.62, 0.3, 0.32, 2.4, 2.6 }, { 0.8, -0.3, 0.98, 0.4, 0.5, 2.6, 3, hard = true }, { 0.85, -0.3, 0.99, 0.38, 0.5, 3, 3, pit = 0.62 }, { 2.3, -0.2, 1.18, 0.4, 0.62, 3, 3.4, pit = 0.62, hard = true },
		{ 2.35, -0.2, 1.18, 1.12, 0.62, 3, 3.4 }, { 3.6, -0.15, 1.2, 1.16, 0.66, 3, 3.6 }, { 5.0, -0.1, 1.12, 1.12, 0.66, 3, 3.4 }, { 5.9, 0.12, 0.66, 0.78, 0.5, 2.4, 2.8 }, { 7.0, 0.32, 0.36, 0.4, 0.36 }, { 10.4, 0.62, 0.2, 0.24, 0.24 }, { 11.4, 0.75, 0.12, 0.16, 0.16 },
	}, 26)
	Parts.canopy(M, { { 0.35, -0.16, 0.5, 0.05 }, { 0.75, 0.0, 0.88, 0.5 }, { 1.35, 0.1, 1.06, 0.78 }, { 1.95, 0.14, 1.15, 0.82 }, { 2.4, 0.16, 1.17, 0.8 } }, { 0.78, 1.5, 2.35 }, 0.6, { 0.3, 0.5, 0.7 })
	K.crew(M, { V(-0.5, 0.55, 1.75), V(0.5, 0.55, 1.75) }, { width = 0.85, screens = 0, huds = 0 })
	M:mirror(function()
		M:mat("dark"):box(V(1.19, 0.3, 3.6), V(0.03, 0.95, 1.9)) -- open cargo door
		M:mat("fabric"):box(V(0.9, -0.25, 4.0), V(0.5, 0.1, 1.2))
	end)
	M:mat("body"):body({ { 3.2, 1.1, 0.3, 0.35, 0.3 }, { 3.9, 1.12, 0.46, 0.5, 0.3 }, { 5.4, 1.05, 0.42, 0.46, 0.3 }, { 6.3, 0.85, 0.24, 0.3, 0.2 } }, 16)
	M:mat("nozzle"):cyl(V(0, 1.18, 6.0), V(0, 1.25, 6.7), 0.24, 0.22, 14, "front")
	M:mark("exhaust", V(0, 1.26, 6.8), V(0, 0.2, 1))
	M:mat("gunmetal"):cyl(V(0, 1.4, 4.3), V(0, 2.2, 4.3), 0.1, 0.09, 12)
	K.rotor(M, "rotor", V(0, 2.25, 4.3), 7.3, 2, 0.55)
	M:mat("body"):foil({ root = V(0, 0.75, 10.6), tip = V(0, 2.4, 12.2), cr = 1.3, ct = 0.8, t = 0.1, n = UP }, 0, 1, 0, 1)
	M:mirror(function()
		M:mat("body"):foil({ root = V(0.15, 0.55, 8.9), tip = V(1.4, 0.55, 9.0), cr = 0.8, ct = 0.65, t = 0.08 }, 0, 1, 0, 1)
	end)
	K.rotor(M, "tailRotor", V(-0.3, 2.3, 12.5), 1.3, 2, 0.2, { tail = true })
	pods(M, { { root = 1.0, x = 1.55, y = -0.75, z = 3.6 } })
	doorGun(M, V(0.75, -0.62, 1.1))
	lights(M, 1.2, 0.5, 5.2)
	skids(M, 1.3, -1.35, 1.6, 5.3, { { 0.75, -0.75, 2.4 }, { 0.75, -0.7, 4.8 } })
	return M
end

local function hawk(detail, z20)
	local M = K.new(detail, 5.6)
	M:mat("body"):body({
		{ 0, -0.5, 0.16, 0.12, 0.14 }, { 0.35, -0.45, 0.6, 0.3, 0.34, 2.4, 2.8 }, { 1.0, -0.35, 0.98, 0.42, 0.56, 2.8, 3.2, hard = true }, { 1.05, -0.35, 0.99, 0.4, 0.56, 3.2, 3.2, pit = 0.62 }, { 2.6, -0.25, 1.16, 0.42, 0.7, 3.2, 3.8, pit = 0.62, hard = true },
		{ 2.65, -0.25, 1.16, 0.98, 0.7, 3.2, 3.8 }, { 4.2, -0.2, 1.18, 1.0, 0.75, 3.4, 4 }, { 7.0, -0.15, 1.12, 0.95, 0.72, 3.2, 3.8 }, { 8.4, 0.1, 0.72, 0.62, 0.62, 2.6, 3 }, { 10.2, 0.35, 0.4, 0.4, 0.42 }, { 13.2, 0.6, 0.24, 0.28, 0.28 }, { 14.2, 0.72, 0.16, 0.2, 0.2 },
	}, 26)
	Parts.canopy(M, { { 0.55, -0.16, 0.6, 0.05 }, { 0.95, -0.02, 0.9, 0.42 }, { 1.6, 0.04, 1.05, 0.7 }, { 2.2, 0.08, 1.12, 0.74 }, { 2.7, 0.1, 1.15, 0.72 } }, { 0.98, 1.75, 2.62 }, 0.55, { 0.3, 0.5, 0.7 })
	K.crew(M, { V(-0.5, 0.45, 2.0), V(0.5, 0.45, 2.0) }, { width = 0.85, screens = 3, huds = 0 })
	M:mirror(function()
		M:mat("dark"):box(V(1.185, 0.1, 3.4), V(0.025, 1.2, 0.03)):box(V(1.185, 0.1, 5.6), V(0.025, 1.2, 0.03))
		M:mat("glass"):box(V(1.18, 0.35, 4.0), V(0.03, 0.46, 0.6)):box(V(1.17, 0.35, 5.0), V(0.03, 0.46, 0.6)):box(V(1.14, 0.35, 3.0), V(0.03, 0.42, 0.4))
	end)
	K.engine(M, 0.62, 1.0, 3.7, 2.9, 0.36, {})
	K.engine(M, -0.62, 1.0, 3.7, 2.9, 0.36, {})
	M:mat("body"):body({ { 3.4, 0.95, 0.4, 0.3, 0.3 }, { 4.6, 1.0, 0.55, 0.5, 0.3 }, { 6.6, 0.95, 0.5, 0.42, 0.3 }, { 8.2, 0.6, 0.3, 0.26, 0.2 } }, 16)
	M:mat("gunmetal"):cyl(V(0, 1.4, 5.2), V(0, 1.95, 5.2), 0.14, 0.13, 12)
	K.rotor(M, "rotor", V(0, 2.0, 5.2), 8.1, if z20 then 5 else 4, 0.52, { swept = true })
	M:mat("body"):foil({ root = V(0, 0.65, 13.2), tip = V(0, 2.8, 15.0), cr = 1.7, ct = 0.95, t = 0.11, n = UP }, 0, 1, 0, 1)
	M:mirror(function()
		M:mat("body"):foil({ root = V(0.1, 0.62, 13.7), tip = V(2.15, 0.62, 13.9), cr = 1.1, ct = 0.75, t = 0.09 }, 0, 1, 0, 1)
	end)
	K.rotor(M, "tailRotor", V(0.42, 2.7, 15.3), 1.65, 4, 0.24, { tail = true })
	pods(M, { { root = 1.0, x = 1.75, y = 0.05, z = 4.3, r = 0.22 } })
	doorGun(M, V(0.95, -0.72, 1.6))
	lights(M, 1.15, 0.3, 7.2)
	M:mirror(function(_, side)
		K.fixedGear(M, "wheel" .. side, V(1.0, -0.4, 2.7), V(1.35, -1.55, 3.0), 0.34, 0.24, { V(1.05, -0.75, 3.7) })
	end)
	K.fixedGear(M, "wheelN", V(0, 0.25, 12.0), V(0, -0.6, 12.9), 0.2, 0.13, { V(0, 0.4, 13.0) })
	return M
end
H["UH-60"] = function(d)
	return hawk(d, false)
end
H["Z-20"] = function(d)
	return hawk(d, true)
end

-- tandem gunship: o tunes the shared layout
local function gunship(detail, o)
	local M = K.new(detail, o.cg)
	local a, b, w = o.a, o.b, o.w -- cockpit start, end and half width
	local mid = (a + b) / 2
	M:mat("body"):body({
		{ 0, o.ny, 0.12, 0.1, 0.12 }, { 0.35, o.ny, 0.34, 0.24, 0.3, 2.6, 2.6 }, { a - 0.05, o.ny + 0.08, w * 0.84, 0.36, 0.52, 3, 3, hard = true }, { a, o.ny + 0.08, w * 0.84, 0.36, 0.52, 3.6, 3, pit = 0.62 }, { mid, -0.08, w * 0.94, 0.42, 0.68, 3.6, 3, pit = 0.62, hard = true },
		{ mid + 0.05, -0.08, w * 0.94, 0.9, 0.68, 3.6, 3, pit = 0.62 }, { b, -0.02, w, 0.96, 0.74, 3.6, 3, pit = 0.62, hard = true }, { b + 0.05, -0.02, w, 1.3, 0.74, 2.8, 3 }, { b + 1.6, 0, w * 1.06, 1.3, 0.78, 2.8, 3 }, { b + 3.4, 0.08, w * 0.8, 0.86, 0.62, 2.6, 2.8 },
		{ b + 5.0, 0.3, 0.36, 0.44, 0.4, 2.3, 2.3 }, { o.tail - 1.0, 0.52, 0.22, 0.28, 0.28 }, { o.tail, 0.62, 0.14, 0.18, 0.18 },
	}, 24)
	Parts.canopy(M, { { a - 0.3, 0.12, w * 0.7, 0.03 }, { a + 0.05, 0.14, w * 0.88, 0.42 }, { a + 0.65, 0.18, w * 0.96, 0.72 }, { mid, 0.26, w * 0.97, 0.76 } }, { a + 0.08, a + 0.7, mid - 0.04 }, o.flat or 0.42)
	Parts.canopy(M, { { mid - 0.05, 0.74, w * 0.9, 0.2 }, { mid + 0.35, 0.76, w * 0.98, 0.6 }, { mid + 0.95, 0.8, w * 1.0, 0.72 }, { b + 0.1, 0.9, w * 0.96, 0.58 } }, { mid + 0.4, b }, o.flat or 0.42)
	K.crew(M, { V(0, 1.2, mid + 0.95), V(0, 0.6, a + 0.8) }, { width = w * 1.45, screens = 2, huds = 1 })
	M:mat("dark"):ball(V(0, o.ny + 0.02, 0.1), 0.24, 0.22, 0.24, 14)
	M:mat("lens"):ball(V(0, o.ny + 0.02, -0.02), 0.15, 0.14, 0.14, 10)
	K.chinGun(M, V(0, o.ny - 0.52, a + 0.25), o.gun or 1.5)
	K.engine(M, o.ex or 0.95, 0.85, b + 0.3, 2.6, 0.38, { filter = o.filter, up = 0.4 })
	K.engine(M, -(o.ex or 0.95), 0.85, b + 0.3, 2.6, 0.38, { filter = o.filter, up = 0.4 })
	local mz = b + 1.35
	M:mat("body"):cyl(V(0, 1.1, mz), V(0, 1.75, mz), 0.5, 0.28, 14)
	M:mat("gunmetal"):cyl(V(0, 1.7, mz), V(0, 2.15, mz), 0.13, 0.12, 12)
	K.rotor(M, "rotor", V(0, 2.2, mz), o.radius, o.blades, 0.5, { swept = o.swept })
	if o.radar then
		M:mat("dark"):cyl(V(0, 2.2, mz), V(0, 2.7, mz), 0.1, 0.1, 12)
		M:mat("radome"):lathe(V(0, 2.62, mz), V(0, 1, 0), { { 0, 0.1 }, { 0.06, 0.5 }, { 0.24, 0.56 }, { 0.38, 0.36 }, { 0.42, 0.02 } }, 20)
	elseif o.mast then
		M:mat("body"):cyl(V(0, 2.3, mz), V(0, 2.75, mz), 0.12, 0.12, 10):ball(V(0, 2.95, mz), 0.3, 0.26, 0.34, 14)
		M:mat("lens"):ball(V(0, 2.96, mz - 0.26), 0.14, 0.12, 0.12, 10)
	end
	K.stubWing(M, { root = V(w * 0.9, 0.05, mz - 0.1), tip = V(2.45, -0.05, mz + 0.15), cr = 1.25, ct = 0.85, t = 0.1 }, { { x = 1.45, y = -0.6, z = mz + 0.4, kind = "pod", r = 0.22 }, { x = 2.2, y = -0.5, z = mz + 0.4, kind = "atgm", rows = 2, cols = 2 } })
	M:mat("body"):foil({ root = V(0, 0.55, o.tail - 1.3), tip = V(0, o.finTop or 2.5, o.tail + 0.4), cr = 1.8, ct = 0.95, t = 0.1, n = UP }, 0, 1, 0, 1)
	M:mirror(function()
		M:mat("body"):foil({ root = V(0.1, o.planeY or 0.5, o.tail - 1.0), tip = V(1.6, o.planeY or 0.5, o.tail - 0.85), cr = 0.95, ct = 0.7, t = 0.08 }, 0, 1, 0, 1)
		if o.endplates then
			M:foil({ root = V(1.6, 0.1, o.tail - 0.9), tip = V(1.65, 1.2, o.tail - 0.6), cr = 0.8, ct = 0.55, t = 0.07, n = UP }, 0, 1, 0, 1)
		end
	end)
	K.rotor(M, "tailRotor", V(o.trx or -0.4, (o.finTop or 2.5) - 0.25, o.tail + 0.75), o.tr or 1.4, 4, 0.24, { tail = true, scissor = o.scissor })
	M:mirror(function(_, side)
		K.fixedGear(M, "wheel" .. side, V(w * 0.8, -0.45, b - 0.3), V(w + 0.42, -1.72, b), 0.38, 0.24, { V(w * 0.8, -0.1, b + 0.8) })
	end)
	K.fixedGear(M, "wheelN", V(0, 0.3, o.tail - 1.0), V(0, -0.5, o.tail - 0.3), 0.21, 0.13, { V(0, 0.45, o.tail - 0.2) })
	return M
end
H["AH-64"] = function(d)
	return gunship(d, { cg = 5.3, ny = -0.3, a = 1.25, b = 4.3, w = 0.56, radius = 7.3, blades = 4, tail = 13.4, gun = 1.45, radar = true, swept = true, scissor = true, ex = 1.02, finTop = 2.7 })
end
H["Tiger"] = function(d)
	return gunship(d, { cg = 4.9, ny = -0.2, a = 1.2, b = 4.1, w = 0.5, radius = 6.5, blades = 4, tail = 12.4, gun = 1.6, mast = true, endplates = true, swept = false, ex = 0.86, finTop = 2.3, trx = 0.4, tr = 1.35 })
end
H["Z-10"] = function(d)
	return gunship(d, { cg = 5.1, ny = -0.26, a = 1.35, b = 4.25, w = 0.48, radius = 6.7, blades = 5, tail = 12.9, gun = 1.6, filter = true, swept = true, ex = 0.92, finTop = 2.55, flat = 0.5, tr = 1.3 })
end

H["Bo-105"] = function(detail)
	local M = K.new(detail, 3.2)
	M:mat("body"):body({
		{ 0, -0.3, 0.14, 0.1, 0.12 }, { 0.3, -0.26, 0.46, 0.24, 0.34, 2.2, 2.4 }, { 0.75, -0.2, 0.68, 0.3, 0.5, 2.6, 2.8, hard = true }, { 0.8, -0.2, 0.69, 0.3, 0.5, 3, 2.8, pit = 0.55 }, { 1.9, -0.15, 0.8, 0.32, 0.58, 3, 3, pit = 0.55, hard = true },
		{ 1.95, -0.15, 0.8, 1.04, 0.58, 2.8, 3 }, { 3.2, -0.1, 0.8, 1.06, 0.6, 2.8, 3.2 }, { 4.1, 0.05, 0.72, 0.9, 0.5, 2.8, 3 }, { 4.6, 0.42, 0.42, 0.5, 0.3, 2.4, 2.4 }, { 5.4, 0.62, 0.2, 0.22, 0.22 }, { 8.2, 0.72, 0.14, 0.16, 0.16 },
	}, 24)
	Parts.canopy(M, { { 0.25, -0.1, 0.38, 0.05 }, { 0.6, 0.0, 0.62, 0.5 }, { 1.1, 0.05, 0.74, 0.8 }, { 1.6, 0.08, 0.78, 0.86 }, { 2.0, 0.1, 0.79, 0.82 } }, { 0.62, 1.2, 1.95 }, 0.7, { 0.3, 0.5, 0.7 })
	K.crew(M, { V(-0.38, 0.6, 1.4), V(0.38, 0.6, 1.4) }, { width = 0.62, screens = 0, huds = 0 })
	M:mirror(function()
		M:mat("glass"):box(V(0.795, 0.35, 2.45), V(0.03, 0.44, 0.65))
		M:mat("dark"):box(V(0.8, 0.1, 2.05), V(0.02, 1.0, 0.025))
		M:mat("body"):foil({ root = V(0.1, 0.72, 7.2), tip = V(1.15, 0.72, 7.25), cr = 0.55, ct = 0.5, t = 0.09 }, 0, 1, 0, 1)
		M:foil({ root = V(1.15, 0.35, 7.2), tip = V(1.15, 1.15, 7.45), cr = 0.6, ct = 0.42, t = 0.08, n = UP }, 0, 1, 0, 1)
	end)
	M:mat("body"):body({ { 1.9, 0.98, 0.3, 0.24, 0.2 }, { 2.7, 1.02, 0.5, 0.4, 0.2 }, { 4.2, 0.95, 0.44, 0.32, 0.2 }, { 4.9, 0.75, 0.2, 0.16, 0.12 } }, 16)
	M:mirror(function(_, side)
		M:mat("nozzle"):cyl(V(0.3, 1.0, 4.1), V(0.42, 1.12, 4.7), 0.12, 0.12, 12, "front")
		M:mark("exhaust" .. side, V(0.44, 1.14, 4.78), V(0.2, 0.2, 1))
	end)
	M:mat("gunmetal"):cyl(V(0, 1.3, 2.9), V(0, 1.75, 2.9), 0.1, 0.1, 12)
	K.rotor(M, "rotor", V(0, 1.8, 2.9), 4.92, 4, 0.3, { droop = 0.012 })
	M:mat("body"):foil({ root = V(0, 0.7, 7.6), tip = V(0, 1.75, 8.6), cr = 0.95, ct = 0.55, t = 0.1, n = UP }, 0, 1, 0, 1)
	K.rotor(M, "tailRotor", V(-0.24, 1.75, 8.85), 0.95, 2, 0.17, { tail = true })
	M:mirror(function(_, side) -- triple HOT tubes on outriggers
		M:mat("steel"):cyl(V(0.6, -0.3, 2.7), V(1.45, -0.25, 2.7), 0.05, 0.05, 8)
		M:node("store1" .. side, V(0, 0, 0))
		for i = 0, 2 do
			local p = V(1.2 + (i % 2) * 0.26, -0.18 - math.floor(i / 2) * 0.24, 2.7)
			M:mat("bomb"):cyl(p - V(0, 0, 0.75), p + V(0, 0, 0.75), 0.095, 0.095, 12)
			M:mat("dark"):cyl(p - V(0, 0, 0.77), p - V(0, 0, 0.72), 0.1, 0.1, 12)
		end
		M:mark("store1" .. side, V(1.3, -0.2, 1.9))
		M.current = "hull"
	end)
	doorGun(M, V(0.5, -0.62, 0.9))
	lights(M, 1.18, 0.8, 7.4)
	skids(M, 1.15, -1.3, 0.9, 4.3, { { 0.6, -0.65, 1.7 }, { 0.6, -0.65, 3.7 } })
	return M
end

return H
