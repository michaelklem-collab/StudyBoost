--!nonstrict
-- The five helicopters. z runs aft from the nose, y=0 is the cabin mid-line.
local Mesh = require(script.Parent.Parent.Geometry.Mesh)
local Parts = require(script.Parent.Parts)
local V = Mesh.V

local H = {}

-- Main or tail rotor. axis "y" spins horizontally, "x" is a tail rotor.
local function rotor(M, name, c, radius, blades, chord, o)
	o = o or {}
	local tail = o.tail
	M:node(name, c, if tail then V(1, 0, 0) else V(0, 1, 0))
	M.nodes[name].spin = (o.dir or 1)
	M:mat("gunmetal")
	if tail then
		M:cyl(c - V(0.16, 0, 0), c + V(0.16, 0, 0), 0.13, 0.13, 10)
	else
		M:lathe(c - V(0, 0.28, 0), V(0, 1, 0), { { 0, 0.2 }, { 0.12, 0.3 }, { 0.3, 0.34 }, { 0.42, 0.24 }, { 0.52, 0.1 } }, 14)
	end
	for i = 0, blades - 1 do
		local a = i / blades * 360 + (o.phase or 0)
		if o.scissor then -- X tail rotor: 38 degree pairs
			a = ({ 0, 180, 38, 218 })[i + 1]
		end
		M:at(c, if tail then { a, 0, 0 } else { 0, a, 0 }, function()
			local root = 0.14 * radius
			local out = if tail then V(0, 1, 0) else V(1, 0, 0)
			local flat = if tail then V(1, 0, 0) else V(0, 1, 0)
			M:mat("gunmetal"):cyl(out * 0.1, out * root, 0.055, 0.075, 8)
			if not tail then
				M:cyl(out * (root * 0.55) + V(0, 0.03, -0.2), out * (root * 0.55) + V(0, 0.03, 0.2), 0.05, 0.05, 8)
			end
			local droop = if tail then 0 else (o.droop or 0.028) * radius
			local mid = 0.55
			local function sec(f, k)
				return out * (root + (radius - root) * f) - flat * (droop * f * f) + V(0, 0, -chord * 0.3 * k)
			end
			M:mat("rotor")
			M:foil({ root = sec(0, 0.8), tip = sec(mid, 1), cr = chord * 0.82, ct = chord, t = 0.12, tt = 1, n = flat }, 0, 1, 0, 1)
			M:foil({ root = sec(mid, 1), tip = sec(0.93, 1), cr = chord, ct = chord, t = 0.11, tt = 0.9, n = flat }, 0, 1, 0, 1)
			M:mat("bladeTip"):foil({ root = sec(0.93, 1), tip = sec(1, if o.swept then -0.4 else 1), cr = chord, ct = chord * (if o.swept then 0.5 else 1), t = 0.1, tt = 0.7, n = flat }, 0, 1, 0, 1)
		end)
	end
	-- translucent disc shown once the blades blur
	M:node(name .. "Disc", c, if tail then V(1, 0, 0) else V(0, 1, 0))
	local d = if tail then V(0.01, 0, 0) else V(0, 0.01, 0)
	local dz = if tail then V(0, 0, 0) else V(0, -(o.droop or 0.028) * radius * 0.4, 0)
	M:mat("rotorDisc"):cyl(c - d + dz, c + d + dz, radius, radius, 40)
	M:mark(name, c)
	M.current = "hull"
end

local function fixedGear(M, name, a, wheel, r, w, brace, twin)
	M:mat("steel"):cyl(a, wheel, 0.07, 0.06, 8)
	for _, b in brace or {} do
		M:cyl(b, wheel, 0.05, 0.045, 8)
	end
	M:node(name, wheel, V(1, 0, 0))
	if twin then
		Parts.tyre(M, wheel - V(twin, 0, 0), r, w, "gearGreen", 16)
		Parts.tyre(M, wheel + V(twin, 0, 0), r, w, "gearGreen", 16)
	else
		Parts.tyre(M, wheel, r, w, "gearGreen", 18)
	end
	M.current = "hull"
end

local function nose30(M, pivot, len) -- 2A42 in a chin turret
	M:node("turret", pivot, V(0, 1, 0))
	M:mat("body"):lathe(pivot + V(0, 0.18, 0), V(0, -1, 0), { { 0, 0.4 }, { 0.2, 0.42 }, { 0.36, 0.3 } }, 16)
	M:node("gun", pivot + V(0, -0.12, 0), V(1, 0, 0), "turret")
	M:mat("dark"):box(pivot + V(0, -0.14, 0.1), V(0.28, 0.26, 0.9))
	M:mat("body"):box(pivot + V(0.3, -0.1, 0), V(0.24, 0.3, 0.6)):box(pivot + V(-0.3, -0.1, 0), V(0.24, 0.3, 0.6))
	Parts.gunBarrel(M, pivot + V(0, -0.14, -0.3), pivot + V(0, -0.14, -len), 0.045, { brake = 0.22 })
	M:mark("muzzle", pivot + V(0, -0.14, -len))
	M.current = "hull"
end

local function engine(M, x, y, z0, len, r, o)
	o = o or {}
	M:mat("body"):lathe(V(x, y, z0), V(0, 0, 1), { { 0, r * 0.7 }, { 0.12, r * 0.92 }, { 0.5, r }, { len * 0.75, r }, { len, r * 0.75 } }, 18)
	if o.filter then
		M:mat("dark"):lathe(V(x, y, z0 - 0.42), V(0, 0, 1), { { 0, 0.05 }, { 0.08, r * 0.6 }, { 0.2, r * 0.85 }, { 0.4, r * 0.86 }, { 0.44, r * 0.7 } }, 16)
	else
		M:mat("black"):cyl(V(x, y, z0 - 0.012), V(x, y, z0 + 0.03), r * 0.62, r * 0.62, 16)
		M:mat("metal"):ball(V(x, y, z0), r * 0.32, r * 0.32, 0.22, 10)
	end
	local s = if x > 0 then 1 else -1
	local e = V(x + s * r * 0.75, y + (o.up or 0.05), z0 + len * 0.86)
	local d = vector.normalize(V(s * 1, o.up or 0.1, 0.55))
	M:mat("nozzle"):cyl(e - d * 0.2, e + d * 0.32, r * 0.55, r * 0.6, 14, "front")
	M:mat("black"):cyl(e + d * 0.3, e + d * 0.31, r * 0.52, r * 0.52, 14)
	M:mark("exhaust" .. (if s > 0 then "R" else "L"), e + d * 0.35, d)
end

local function stubWing(M, w, stores)
	M:mirror(function(_, side)
		M:mat("body"):foil(w, 0, 1, 0, 1)
		for i, s in stores do
			local p = V(s.x, s.y, s.z)
			Parts.pylon(M, V(s.x, s.y + (s.drop or 0.45), s.z - 0.45), 0.9, 0.3)
			M:node("store" .. i .. side, V(0, 0, 0))
			if s.kind == "pod" then
				Parts.pod(M, p, 2.1, s.r or 0.26, 12)
			elseif s.kind == "tank" then
				Parts.tank(M, p, 3.2, 0.32)
			elseif s.kind == "igla" then
				Parts.missile(M, p - V(0.12, 0, 0), 1.7, 0.05)
				Parts.missile(M, p + V(0.12, 0, 0), 1.7, 0.05)
			else -- atgm cluster
				for r = 0, (s.rows or 2) - 1 do
					for c = 0, (s.cols or 3) - 1 do
						local q = p + V((c - ((s.cols or 3) - 1) / 2) * 0.24, -r * 0.24, 0)
						M:mat("bomb"):cyl(q - V(0, 0, 0.95), q + V(0, 0, 0.95), 0.1, 0.1, 10)
						M:mat("dark"):cyl(q - V(0, 0, 0.97), q - V(0, 0, 0.9), 0.104, 0.104, 10)
					end
				end
			end
			M:mark("store" .. i .. side, p)
			M.current = "hull"
		end
		M:mark("tip" .. side, w.tip + V(0.05, 0, w.ct * 0.5))
		M.attach["tip" .. side].nav = if side == "R" then "green" else "red"
	end)
end

local function crew(M, eyes, o)
	for i, e in eyes do
		if M.detail > 0.6 or M.simple then
			Parts.seat(M, e)
			Parts.panel(M, e, o.width or 0.7, o.screens or 2, i <= (o.huds or 1))
			Parts.pilot(M, e, o.helmet or "fabric")
		end
	end
	M:mark("eye", eyes[1])
	M.current = "hull"
end

local function new(detail, cg)
	local M = Mesh.new()
	M.detail = detail or 1
	M.offset = V(0, 0, -cg)
	return M
end

H["Ka-52"] = function(detail)
	local M = new(detail, 5.6)
	M:mat("body"):body({
		{ 0, -0.35, 0.12, 0.1, 0.12, 2.6, 2.6 }, { 0.3, -0.35, 0.5, 0.3, 0.36, 2.8, 2.8 }, { 0.9, -0.3, 0.72, 0.48, 0.52, 3, 3 }, { 1.45, -0.25, 0.84, 0.62, 0.62, 3, 3, hard = true },
		{ 1.5, -0.25, 0.84, 0.6, 0.62, 3.4, 3, pit = 0.62 }, { 3.3, -0.2, 0.92, 0.72, 0.72, 3.4, 3.2, pit = 0.62, hard = true }, { 3.35, -0.2, 0.92, 1.45, 0.72, 3, 3.2 },
		{ 4.6, -0.15, 0.9, 1.6, 0.74, 3, 3.2 }, { 6.6, -0.1, 0.85, 1.5, 0.7, 2.8, 3 }, { 8.4, 0.05, 0.6, 1.0, 0.55, 2.6, 2.8 }, { 10.4, 0.3, 0.38, 0.5, 0.42, 2.4, 2.4 }, { 12.8, 0.5, 0.24, 0.3, 0.3, 2.2, 2.2 }, { 13.5, 0.55, 0.12, 0.16, 0.16 },
	}, 26)
	Parts.canopy(M, { { 1.2, 0.3, 0.62, 0.04 }, { 1.6, 0.34, 0.78, 0.4 }, { 2.2, 0.36, 0.84, 0.86 }, { 2.9, 0.38, 0.86, 0.98 }, { 3.5, 0.42, 0.84, 0.86 } }, { 1.62, 2.35, 3.3 }, 0.45, { 0.5 })
	crew(M, { V(-0.42, 0.72, 2.75), V(0.42, 0.72, 2.75) }, { width = 0.72, screens = 2 })
	-- nose sensor balls and mast radar
	M:mat("dark"):ball(V(0, -0.72, 0.75), 0.24, 0.24, 0.24, 14)
	M:mat("lens"):ball(V(0, -0.74, 0.62), 0.16, 0.14, 0.14, 10)
	M:mat("body"):ball(V(0.0, 0.2, 0.62), 0.24, 0.2, 0.3, 12)
	engine(M, 0.98, 0.95, 3.6, 2.9, 0.42, { filter = true })
	engine(M, -0.98, 0.95, 3.6, 2.9, 0.42, { filter = true })
	M:mat("body"):cyl(V(0, 1.2, 5.3), V(0, 1.75, 5.3), 0.5, 0.3, 14)
	M:mat("gunmetal"):cyl(V(0, 1.6, 5.3), V(0, 3.7, 5.3), 0.13, 0.11, 12)
	rotor(M, "rotor", V(0, 2.15, 5.3), 7.25, 3, 0.5, { dir = 1, swept = true })
	rotor(M, "rotor2", V(0, 3.35, 5.3), 7.25, 3, 0.5, { dir = -1, swept = true, phase = 60 })
	stubWing(M, { root = V(0.7, 0.02, 5.0), tip = V(3.6, -0.08, 5.35), cr = 1.35, ct = 0.95, t = 0.1 }, {
		{ x = 1.65, y = -0.62, z = 5.6, kind = "atgm", rows = 2, cols = 3 }, { x = 2.6, y = -0.6, z = 5.6, kind = "pod" }, { x = 3.35, y = -0.45, z = 5.6, kind = "igla", drop = 0.3 },
	})
	M:mat("body"):cyl(V(3.66, -0.08, 5.0), V(3.66, -0.08, 6.8), 0.13, 0.1, 10):cyl(V(-3.66, -0.08, 5.0), V(-3.66, -0.08, 6.8), 0.13, 0.1, 10)
	-- tail
	M:mirror(function(_, side)
		M:mat("body"):foil({ root = V(0.2, 0.55, 11.7), tip = V(2.1, 0.55, 12.0), cr = 1.15, ct = 0.85, t = 0.08 }, 0, 1, 0, 1)
		M:foil({ root = V(2.12, -0.05, 11.8), tip = V(2.2, 1.45, 12.35), cr = 1.25, ct = 0.75, t = 0.07, n = V(1, 0, 0) }, 0, 1, 0, 1)
	end)
	M:foil({ root = V(0, 0.6, 11.4), tip = V(0, 2.35, 12.85), cr = 2.0, ct = 1.0, t = 0.08, n = V(1, 0, 0) }, 0, 1, 0, 1)
	-- side mounted 30 mm
	M:node("turret", V(0.95, -0.55, 4.6), V(0, 1, 0))
	M:mat("body"):box(V(1.0, -0.55, 4.6), V(0.42, 0.5, 1.5))
	M:node("gun", V(1.05, -0.6, 4.6), V(1, 0, 0), "turret")
	Parts.gunBarrel(M, V(1.05, -0.62, 4.2), V(1.05, -0.62, 1.9), 0.05, { brake = 0.25 })
	M:mark("muzzle", V(1.05, -0.62, 1.9))
	M.current = "hull"
	Parts.gearLeg(M, "gearN", V(0, -0.75, 2.6), V(0, -1.75, 2.75), 0.24, 0.16, { twin = 0.14, angle = 95 })
	M:mirror(function(_, side)
		Parts.gearLeg(M, "gear" .. side, V(0.75, -0.6, 6.9), V(1.3, -1.6, 7.1), 0.38, 0.24, { side = 0.14, angle = -95 })
	end)
	return M
end

H["Mi-28"] = function(detail)
	local M = new(detail, 6.2)
	M:mat("body"):body({
		{ 0, -0.2, 0.12, 0.12, 0.12 }, { 0.4, -0.2, 0.34, 0.26, 0.3, 2.6, 2.6 }, { 1.2, -0.15, 0.5, 0.4, 0.55, 3, 3 }, { 1.7, -0.1, 0.56, 0.45, 0.68, 3.4, 3, hard = true },
		{ 1.75, -0.1, 0.56, 0.45, 0.7, 4, 3, pit = 0.6 }, { 3.0, -0.05, 0.62, 0.5, 0.8, 4, 3, pit = 0.6, hard = true }, { 3.05, -0.05, 0.62, 0.98, 0.8, 4, 3, pit = 0.62 }, { 4.5, 0, 0.68, 1.05, 0.86, 4, 3, pit = 0.62, hard = true },
		{ 4.55, 0, 0.68, 1.5, 0.86, 3, 3 }, { 6.5, 0, 0.72, 1.5, 0.85, 2.8, 3 }, { 8.4, 0.05, 0.6, 1.0, 0.7, 2.6, 2.8 }, { 10.4, 0.3, 0.36, 0.5, 0.42, 2.4, 2.4 }, { 14, 0.6, 0.24, 0.32, 0.3, 2.2, 2.2 }, { 16.4, 0.8, 0.16, 0.25, 0.25 },
	}, 24)
	Parts.canopy(M, { { 1.5, 0.3, 0.42, 0.03 }, { 1.8, 0.3, 0.5, 0.4 }, { 2.4, 0.32, 0.54, 0.78 }, { 3.0, 0.4, 0.55, 0.8 } }, { 1.82, 2.4, 2.95 }, 0.4)
	Parts.canopy(M, { { 2.95, 0.88, 0.5, 0.2 }, { 3.35, 0.9, 0.57, 0.68 }, { 4.0, 0.92, 0.59, 0.8 }, { 4.6, 1.0, 0.56, 0.66 } }, { 3.4, 4.5 }, 0.4)
	crew(M, { V(0, 1.38, 3.95), V(0, 0.76, 2.5) }, { width = 0.78, screens = 2, huds = 1 })
	M:mat("dark"):ball(V(0, 0.18, 0.55), 0.26, 0.22, 0.28, 14)
	M:mat("lens"):ball(V(0, -0.62, 0.95), 0.2, 0.18, 0.2, 12)
	nose30(M, V(0, -0.86, 1.75), 1.9)
	engine(M, 1.0, 1.0, 4.9, 2.7, 0.42, { up = 0.5, filter = true })
	engine(M, -1.0, 1.0, 4.9, 2.7, 0.42, { up = 0.5, filter = true })
	M:mat("body"):cyl(V(0, 1.3, 6.1), V(0, 1.95, 6.1), 0.55, 0.3, 14)
	M:mat("gunmetal"):cyl(V(0, 1.9, 6.1), V(0, 2.4, 6.1), 0.14, 0.14, 12)
	rotor(M, "rotor", V(0, 2.45, 6.1), 8.6, 5, 0.55, { swept = true })
	M:mat("radome"):ball(V(0, 3.05, 6.1), 0.34, 0.3, 0.34, 14)
	stubWing(M, { root = V(0.6, 0.0, 6.0), tip = V(2.5, -0.05, 6.35), cr = 1.5, ct = 0.95, t = 0.1 }, { { x = 1.45, y = -0.62, z = 6.6, kind = "pod" }, { x = 2.25, y = -0.6, z = 6.6, kind = "atgm", rows = 2, cols = 4 } })
	M:foil({ root = V(0, 0.9, 14.7), tip = V(0, 2.95, 16.7), cr = 2.1, ct = 1.1, t = 0.09, n = V(1, 0, 0) }, 0, 1, 0, 1)
	M:foil({ root = V(-0.1, 2.75, 16.6), tip = V(-1.7, 2.75, 16.9), cr = 1.0, ct = 0.75, t = 0.08 }, 0, 1, 0, 1)
	rotor(M, "tailRotor", V(0.42, 2.45, 17.0), 1.92, 4, 0.24, { tail = true, scissor = true })
	M:mirror(function(_, side)
		fixedGear(M, "wheel" .. side, V(0.55, -0.5, 4.6), V(1.15, -1.75, 5.0), 0.42, 0.26, { V(0.55, 0.0, 5.6) })
	end)
	fixedGear(M, "wheelN", V(0, 0.45, 15.2), V(0, -0.35, 16.0), 0.24, 0.14, { V(0, 0.6, 16.0) })
	return M
end

H["Mi-24"] = function(detail)
	local M = new(detail, 6.6)
	M:mat("body"):body({
		{ 0, -0.25, 0.12, 0.12, 0.12 }, { 0.4, -0.25, 0.36, 0.3, 0.32, 2.4, 2.6 }, { 1.0, -0.2, 0.5, 0.42, 0.55, 2.6, 2.8, hard = true }, { 1.05, -0.2, 0.5, 0.42, 0.56, 3.4, 2.8, pit = 0.6 },
		{ 2.3, -0.12, 0.58, 0.48, 0.74, 3.4, 2.8, pit = 0.6, hard = true }, { 2.35, -0.12, 0.58, 0.92, 0.76, 3.4, 2.8, pit = 0.62 }, { 3.7, -0.05, 0.66, 1.0, 0.86, 3.4, 3, pit = 0.62, hard = true },
		{ 3.75, -0.05, 0.68, 1.25, 0.88, 2.8, 3 }, { 5, 0, 0.84, 1.3, 0.95, 3, 3.4 }, { 7.6, 0, 0.84, 1.28, 0.95, 3, 3.4 }, { 9.2, 0.12, 0.6, 0.85, 0.72, 2.6, 2.8 }, { 11, 0.38, 0.38, 0.48, 0.42, 2.3, 2.3 }, { 14.4, 0.6, 0.27, 0.32, 0.3 }, { 16.6, 0.8, 0.18, 0.26, 0.24 },
	}, 24)
	Parts.canopy(M, { { 0.75, 0.14, 0.3, 0.03 }, { 1.1, 0.16, 0.44, 0.42 }, { 1.6, 0.2, 0.5, 0.7 }, { 2.1, 0.26, 0.48, 0.66 }, { 2.5, 0.4, 0.34, 0.4 } }, { 1.12, 2.1 }, 0.8)
	Parts.canopy(M, { { 2.1, 0.7, 0.32, 0.04 }, { 2.45, 0.74, 0.5, 0.48 }, { 2.95, 0.78, 0.56, 0.74 }, { 3.45, 0.84, 0.54, 0.68 }, { 3.95, 1.0, 0.4, 0.32 } }, { 2.48, 3.42 }, 0.8)
	crew(M, { V(0, 1.18, 3.2), V(0, 0.58, 1.75) }, { width = 0.72, screens = 1, huds = 1 })
	nose30(M, V(0, -0.62, 1.3), 1.5)
	M:mat("dark"):ball(V(-0.45, -0.55, 1.6), 0.18, 0.2, 0.3, 12):cyl(V(0.42, -0.62, 1.4), V(0.42, -0.62, 2.0), 0.16, 0.16, 12)
	M:mat("glass"):mirror(function() -- cabin windows
		for i = 0, 3 do
			M:box(V(0.835, 0.32, 4.9 + i * 0.62), V(0.03, 0.4, 0.4))
		end
	end)
	engine(M, 0.42, 1.55, 3.6, 3.4, 0.36, { filter = true })
	engine(M, -0.42, 1.55, 3.6, 3.4, 0.36, { filter = true })
	M:mat("body"):body({ { 5.2, 1.5, 0.4, 0.5, 0.4 }, { 6.2, 1.5, 0.56, 0.62, 0.4 }, { 7.6, 1.4, 0.5, 0.55, 0.4 }, { 9.0, 1.0, 0.3, 0.3, 0.3 } }, 16)
	M:mat("gunmetal"):cyl(V(0, 1.9, 6.4), V(0, 2.55, 6.4), 0.15, 0.15, 12)
	rotor(M, "rotor", V(0, 2.6, 6.4), 8.65, 5, 0.58)
	stubWing(M, { root = V(0.72, 0.18, 6.0), tip = V(3.2, -0.5, 6.35), cr = 1.6, ct = 1.05, t = 0.12, n = V(0.26, 0.96, 0) }, { { x = 1.55, y = -0.72, z = 6.6, kind = "pod" }, { x = 2.3, y = -0.95, z = 6.6, kind = "pod" }, { x = 3.15, y = -0.95, z = 6.6, kind = "atgm", rows = 1, cols = 2 } })
	M:mat("body"):foil({ root = V(3.2, -1.1, 6.3), tip = V(3.2, -0.45, 6.4), cr = 1.1, ct = 1.0, t = 0.05, n = V(1, 0, 0) }, 0, 1, 0, 1):foil({ root = V(-3.2, -1.1, 6.3), tip = V(-3.2, -0.45, 6.4), cr = 1.1, ct = 1.0, t = 0.05, n = V(1, 0, 0) }, 0, 1, 0, 1)
	M:foil({ root = V(0, 0.9, 14.8), tip = V(0.05, 3.0, 16.9), cr = 2.0, ct = 1.0, t = 0.1, n = V(1, 0, 0) }, 0, 1, 0, 1)
	M:mirror(function()
		M:mat("body"):foil({ root = V(0.15, 0.85, 14.1), tip = V(1.65, 0.85, 14.5), cr = 1.0, ct = 0.65, t = 0.08 }, 0, 1, 0, 1)
	end)
	rotor(M, "tailRotor", V(-0.4, 2.75, 17.3), 1.95, 3, 0.27, { tail = true })
	Parts.gearLeg(M, "gearN", V(0, -0.75, 2.6), V(0, -1.75, 2.7), 0.24, 0.15, { twin = 0.14, angle = 95 })
	M:mirror(function(_, side)
		Parts.gearLeg(M, "gear" .. side, V(0.7, -0.6, 7.6), V(1.2, -1.62, 7.8), 0.37, 0.24, { side = 0.13, angle = -95 })
	end)
	M:mat("steel"):cyl(V(0, 0.5, 14.6), V(0, -0.35, 15.4), 0.05, 0.05, 8)
	return M
end

local function hip(detail, mi17)
	local M = new(detail, 7.0)
	M:mat("body"):body({
		{ 0.28, -0.36, 0.12, 0.1, 0.12, 2, 2 }, { 0.42, -0.32, 0.45, 0.22, 0.34, 2.1, 2.2 }, { 0.9, -0.22, 0.86, 0.42, 0.74, 2.2, 2.4 }, { 1.4, -0.1, 1.05, 0.42, 0.98, 2.4, 2.3, hard = true }, { 1.45, -0.1, 1.06, 0.4, 1.0, 3, 2.3, pit = 0.75 }, { 2.7, 0, 1.22, 0.42, 1.14, 3, 2.3, pit = 0.75, hard = true },
		{ 2.75, 0, 1.22, 1.16, 1.16, 2.2, 2.2 }, { 4, 0, 1.25, 1.22, 1.2, 2.2, 2.2 }, { 8.6, 0, 1.25, 1.22, 1.2, 2.2, 2.2 }, { 10.2, 0.2, 1.0, 1.02, 0.95 }, { 11.4, 0.55, 0.6, 0.66, 0.62 }, { 12.4, 0.75, 0.42, 0.45, 0.45 }, { 16.6, 1.0, 0.27, 0.3, 0.3 }, { 17.6, 1.1, 0.2, 0.24, 0.24 },
	}, 28)
	Parts.canopy(M, { { 0.62, 0.0, 0.5, 0.05 }, { 0.95, 0.12, 0.84, 0.5 }, { 1.5, 0.24, 1.02, 0.84 }, { 2.1, 0.3, 1.13, 0.88 }, { 2.8, 0.34, 1.18, 0.86 } }, { 0.98, 1.75, 2.72 }, 0.75, { 0.3, 0.5, 0.7 })
	M:mat("glass"):mirror(function() -- lower nose glazing
		M:at(V(0.45, -0.52, 0.62), { -28, 24, 0 }, function()
			M:box(V(0, 0, 0), V(0.5, 0.36, 0.03))
		end)
	end)
	crew(M, { V(-0.5, 0.72, 1.95), V(0.5, 0.72, 1.95) }, { width = 0.85, screens = 2, huds = 0 })
	M:mirror(function() -- round cabin windows with frames
		for i = 0, 4 do
			local z = 3.7 + i * 1.05
			M:mat("metal"):cyl(V(1.17, 0.3, z), V(1.262, 0.3, z), 0.27, 0.27, 18)
			M:mat("glass"):cyl(V(1.2, 0.3, z), V(1.272, 0.3, z), 0.22, 0.22, 18)
		end
	end)
	M:mat("dark"):box(V(-1.235, -0.1, 3.0), V(0.03, 1.5, 0.03)):box(V(-1.265, 0.72, 3.6), V(0.03, 0.04, 2.2))
	engine(M, 0.44, 1.62, 3.0, 3.0, 0.4, { filter = mi17 })
	engine(M, -0.44, 1.62, 3.0, 3.0, 0.4, { filter = mi17 })
	M:mat("body"):body({ { 4.4, 1.55, 0.5, 0.45, 0.4 }, { 5.6, 1.55, 0.66, 0.7, 0.4 }, { 7.6, 1.45, 0.62, 0.62, 0.4 }, { 9.4, 1.0, 0.4, 0.35, 0.3 } }, 18)
	M:mat("gunmetal"):cyl(V(0, 2.1, 6.4), V(0, 2.75, 6.4), 0.17, 0.17, 12)
	rotor(M, "rotor", V(0, 2.8, 6.4), 10.6, 5, 0.52)
	M:mat("body"):foil({ root = V(0, 1.2, 15.8), tip = V(0, 3.1, 17.7), cr = 1.9, ct = 0.95, t = 0.11, n = V(1, 0, 0) }, 0, 1, 0, 1)
	M:mirror(function()
		M:mat("body"):foil({ root = V(0.15, 0.95, 15.2), tip = V(1.5, 0.95, 15.35), cr = 0.8, ct = 0.65, t = 0.08 }, 0, 1, 0, 1)
	end)
	rotor(M, "tailRotor", V(if mi17 then -0.42 else 0.42, 2.85, 18.1), 1.95, 3, 0.27, { tail = true })
	M:mirror(function(_, side) -- outrigger truss with pods and side tank
		M:mat("steel"):cyl(V(1.1, 0.0, 4.6), V(2.6, -0.1, 4.6), 0.05, 0.05, 8):cyl(V(1.1, 0.0, 5.8), V(2.6, -0.1, 5.8), 0.05, 0.05, 8):cyl(V(1.1, -0.8, 5.2), V(2.4, -0.1, 5.2), 0.05, 0.05, 8):box(V(2.1, -0.06, 5.2), V(1.3, 0.06, 1.4))
		local pods: { number } = if mi17 then { 1.75, 2.4 } else { 2.2 }
		for i, x in pods do
			M:node("store" .. i .. side, V(0, 0, 0))
			Parts.pod(M, V(x, -0.42, 5.2), 2.1, 0.27, 12)
			M:mark("store" .. i .. side, V(x, -0.42, 4.2))
			M.current = "hull"
		end
		M:mark("tip" .. side, V(1.3, 0.6, 9.0))
		M.attach["tip" .. side].nav = if side == "R" then "green" else "red"
		M:mat("body"):cyl(V(1.38, -0.72, 6.2), V(1.38, -0.72, 9.0), 0.36, 0.36, 16)
		fixedGear(M, "wheel" .. side, V(1.0, -0.6, 8.2), V(2.2, -1.9, 8.2), 0.44, 0.28, { V(1.0, -0.95, 7.4) })
	end)
	fixedGear(M, "wheelN", V(0, -0.8, 2.7), V(0, -2.02, 2.9), 0.3, 0.16, { V(0, -1.0, 3.6) }, 0.15)
	M:mat("steel"):cyl(V(0, 0.8, 14.8), V(0, -0.2, 15.6), 0.05, 0.05, 8)
	M:node("turret", V(0.0, -0.75, 0.75), V(0, 1, 0))
	M:node("gun", V(0.0, -0.75, 0.75), V(1, 0, 0), "turret")
	Parts.gunBarrel(M, V(0.0, -0.75, 0.9), V(0, -0.75, 0.05), 0.02, {})
	M:mark("muzzle", V(0, -0.75, 0.05))
	M.current = "hull"
	return M
end
H["Mi-8"] = function(d)
	return hip(d, false)
end
H["Mi-17"] = function(d)
	return hip(d, true)
end

H.kit = { new = new, rotor = rotor, fixedGear = fixedGear, chinGun = nose30, engine = engine, stubWing = stubWing, crew = crew }
return H
