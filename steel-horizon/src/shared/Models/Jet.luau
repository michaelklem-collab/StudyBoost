--!nonstrict
-- Parametric fighter airframe. A definition lists fuselage stations, nacelles and
-- planforms in metres measured back from the nose; see JetDefs and JetDefsWorld.
-- One engine or two (nozzle.x = 0 is a centre-line engine), side, chin or nose intakes,
-- single or twin fins, tailed or canard-delta.
local Mesh = require(script.Parent.Parent.Geometry.Mesh)
local Parts = require(script.Parent.Parts)
local V = Mesh.V

return function(d, detail: number?)
	local M = Mesh.new()
	M.detail = detail or 1
	M.offset = V(0, 0, -d.cg)
	local hi = M.detail > 0.6

	-- fuselage ------------------------------------------------------------
	M:mat("body"):body(d.fuselage, d.segs or 26, "both", 0.6)
	if d.radome then
		M:mat(d.radomeMat or "radome"):body(d.radome, d.segs or 26, "both", 0.35)
	end
	if d.pitot then
		local y = if d.radome then d.radome[1][2] else d.mouth.cy - d.mouth.r * 0.98
		M:mat("metal"):cyl(V(0, y, -d.pitot), V(0, y, 0.15), 0.018, 0.04, 8)
	end
	if d.centre then
		M:mat("body"):body(d.centre, 30, "both", 0.9)
	end

	-- canopy --------------------------------------------------------------
	local c = d.canopy
	Parts.canopy(M, c.st, c.frames)
	for i, eye in c.eyes do
		if hi or M.simple then
			Parts.seat(M, eye)
			Parts.panel(M, eye, c.panel or 0.86, c.screens or 3, i <= (c.huds or 1))
			Parts.pilot(M, eye, "white")
		end
	end
	M:mark("eye", c.eyes[1])
	M.current = "hull"
	if d.irst then
		M:mat("lens"):ball(d.irst, 0.15, 0.15, 0.17, 12)
		M:mat("dark"):cyl(d.irst + V(0, -0.12, 0), d.irst + V(0, -0.02, 0), 0.17, 0.165, 12)
	end

	-- nacelles, intakes and nozzles ---------------------------------------
	local function nacelle(e, side)
		M:mat("body")
		local rings = {}
		local n = M:segs(24)
		for _, s in Mesh.stations(e.st, 0.8 / M.detail) do
			table.insert(rings, Mesh.ring(s[8], s[2], s[1], s[3], s[4], s[5], s[6], s[7], n))
		end
		-- raked lip: shear the first ring so the upper edge leads
		local lip = rings[1]
		local cy = e.st[1][2]
		local rake = e.rake or 0.7
		for i, p in lip do
			lip[i] = p + V(0, 0, -(p.y - cy) * rake)
		end
		M:loft(rings, "back")
		local inner, deep = {}, {}
		for i, p in lip do
			local cc = V(e.st[1][8] or 0, cy, p.z)
			inner[i] = cc + (p - cc) * 0.9
			deep[i] = V(e.st[1][8], cy, 0) + V((p.x - cc.x) * 0.7, (p.y - cy) * 0.7, e.st[1][1] + 1.6)
		end
		M:mat("body"):loft({ lip, inner }, "none")
		-- duct: wound inwards so the inside is visible
		M:mat("duct")
		local list = {}
		for j = 1, n do
			local k = j % n + 1
			for _, p in { inner[j], inner[k], deep[k], inner[j], deep[k], deep[j] } do
				table.insert(list, p)
			end
		end
		-- orient by checking the first normal against the duct axis
		local a, b, cc = list[1], list[2], list[3]
		local nn = vector.cross(b - a, cc - a)
		local towards = V(e.st[1][8], cy, a.z) - a
		if (vector.dot(nn, towards) < 0) ~= (side == "L") then
			for i = 1, #list, 3 do
				list[i + 1], list[i + 2] = list[i + 2], list[i + 1]
			end
		end
		M:emit(list, false)
		M:mat("black"):loft({ deep, (function()
			local r = {}
			for i, p in deep do
				r[i] = p + V(0, 0, 0.05)
			end
			return r
		end)() })
	end
	local function exhaust(z, side)
		local x, y, r = z.x, z.y, z.r
		M:node("nozzle" .. side, V(x, y, z.s), V(1, 0, 0))
		M:mat("nozzle"):lathe(V(x, y, z.s - 0.25), V(0, 0, 1), {
			{ 0, r * 0.98 }, { 0.25, r * 1.02 }, { 0.3, r * 0.97 }, { 0.62, r * 0.98 }, { 0.66, r * 0.93 }, { 0.68 + z.len * 0.5, r * 0.84 }, { 0.68 + z.len, r * 0.7 },
			{ 0.66 + z.len, r * 0.64 }, { 0.6, r * 0.6 }, { 0.3, r * 0.58 },
		}, 24, "front")
		if hi then
			M:mat("metal")
			for i = 0, 15 do -- petal seams and actuators
				local t = i / 16 * math.pi * 2
				local cs, sn = math.cos(t), math.sin(t)
				M:cyl(V(x + cs * r * 0.945, y + sn * r * 0.945, z.s + 0.42), V(x + cs * r * 0.715, y + sn * r * 0.715, z.s + 0.42 + z.len), 0.018, 0.014, 5)
			end
		end
		M:mat("black"):cyl(V(x, y, z.s + 0.05), V(x, y, z.s + 0.1), r * 0.6, r * 0.6, 18)
		M:mat("burner"):cyl(V(x, y, z.s + 0.1), V(x, y, z.s + 0.12), r * 0.5, r * 0.5, 18)
		M:mark("nozzle" .. side, V(x, y, z.s + 0.45 + z.len), V(0, 0, 1))
		M.attach["nozzle" .. side].radius = r * 0.66
		M.current = "hull"
	end
	if d.chin then
		nacelle(d.chin, "R")
	end
	if d.mouth then -- nose intake with a shock cone or a splitter
		local m = d.mouth
		M:mat("steel"):lathe(V(0, m.cy, -0.06), V(0, 0, 1), { { 0.05, m.r * 0.9 }, { 0, m.r * 0.95 }, { 0.03, m.r }, { 0.14, m.r * 1.01 } }, 26)
		M:mat("black"):cyl(V(0, m.cy, if M.simple then -0.09 else -0.03), V(0, m.cy, 0.02), m.r * 0.9, m.r * 0.9, 26)
		if m.cone then
			M:mat(d.radomeMat or "radome"):lathe(V(0, m.cy, -m.cone), V(0, 0, 1), { { 0, 0.01 }, { m.cone * 0.55, m.r * 0.36 }, { m.cone, m.r * 0.6 } }, 18)
		else
			M:mat("body"):box(V(0, m.cy, -0.02), V(0.05, m.r * 1.7, 0.06))
		end
	end
	local z0 = d.engine.nozzle
	if z0.x == 0 then
		exhaust(z0, "R")
	end
	M:mirror(function(_, side)
		if d.engine.st then
			nacelle(d.engine, side)
		end
		if z0.x ~= 0 then
			exhaust(z0, side)
		end

		-- lifting surfaces ---------------------------------------------------
		M:mat("body")
		for _, l in d.lerx or {} do -- root extensions as polygons (x, s)
			local top, bot = {}, {}
			local cx, cs = 0, 0
			for _, p in l.pts do
				cx += p[1] / #l.pts
				cs += p[2] / #l.pts
			end
			for i, p in l.pts do
				top[i] = V(p[1], l.y, p[2])
				bot[i] = top[i]
			end
			local th = l.t or 0.12
			local crown, keel = {}, {}
			for i, p in l.pts do
				local k = l.inset or 0.72
				crown[i] = V(cx + (p[1] - cx) * k - (l.lean or 0.15), l.y + th, cs + (p[2] - cs) * k)
				keel[i] = V(cx + (p[1] - cx) * k - (l.lean or 0.15), l.y - th, cs + (p[2] - cs) * k)
			end
			M:loft({ keel, top, crown })
		end
		M:node("wing" .. side, d.wings[1].root) -- its own node, so that it can come off
		M:mat("body")
		for _, w in d.wings do
			M:wing(w, w.parts or {}, side)
			if w.rail then
				M:mat("body"):cyl(w.tip + V(0.05, 0, -0.5), w.tip + V(0.05, 0, w.ct + 0.25), 0.055, 0.045, 8)
				if hi then
					Parts.missile(M, w.tip + V(0.2, 0, w.ct * 0.4), 2.9, 0.085)
				end
				M:mark("tip" .. side, w.tip + V(0.1, 0, w.ct))
				M:mat("body")
			end
		end
		if not M.attach["tip" .. side] then
			local w = d.wings[#d.wings]
			M:mark("tip" .. side, w.tip + V(0, 0, w.ct))
		end
		local navs = M.attach["tip" .. side]
		navs.nav = if side == "R" then "green" else "red"
		M.current = "hull"
		if d.canard then
			M:node("canard" .. side, Mesh.foilPoint(d.canard, 0, 0.5), V(1, 0, 0))
			M:foil(d.canard, 0, 1, 0, 1)
			M.current = "hull"
		end
		if d.stab then
			M:node("stab" .. side, Mesh.foilPoint(d.stab, 0, 0.5), V(1, 0, 0))
			M:mat("body"):foil(d.stab, 0, 1, 0, 1)
			M.current = "hull"
		end
		if d.boom then
			M:mat("body"):body(d.boom, 12, "both", 1.2)
		end
		M:mat("body")
		if d.fin.single then
			-- built once, below
		elseif d.fin.allMoving then
			M:node("rudder" .. side, Mesh.foilPoint(d.fin, 0, 0.5), d.fin.tip - d.fin.root)
			M:foil(d.fin, 0, 1, 0, 1)
			M.current = "hull"
		else
			M:node("fin" .. side, d.fin.root)
			M:wing(d.fin, { { "rudder", 0.1, 0.72, 0.72, 1 } }, side)
		end
		if d.fin.cap and not d.fin.single then -- dielectric fin tip
			M:mat(d.radomeMat or "radome"):foil(d.fin, 0.93, 1.02, -0.01, 1.01, 1.15)
		end
		M.current = "hull"
		if d.ventral then
			M:mat("body"):foil(d.ventral, 0, 1, 0, 1)
		end

		-- stores -------------------------------------------------------------
		if hi then
			for i, s in d.stores or {} do
				if s.pylon then
					Parts.pylon(M, V(s.x, s.y + s.pylon + 0.12, s.s - 1.1), 2.2, s.pylon)
				end
				M:node("store" .. i .. side, V(0, 0, 0))
				local p = V(s.x, s.y, s.s)
				if s.kind == "bomb" then
					Parts.bomb(M, p, s.len or 2.3, s.r or 0.2)
				elseif s.kind == "pod" then
					Parts.pod(M, p, s.len or 1.6, s.r or 0.2, 12)
				elseif s.kind == "tank" then
					Parts.tank(M, p, s.len or 5, s.r or 0.35)
				else
					Parts.missile(M, p, s.len or 3.6, s.r or 0.1, s.o)
				end
				M:mark("store" .. i .. side, p)
				M.current = "hull"
			end
		end

		-- main gear ----------------------------------------------------------
		local g = d.gear.main
		Parts.gearLeg(M, "gear" .. side, V(g.x, g.top, g.s), V(g.x + (g.out or 0.1), g.y + g.r, g.s + (g.trail or 0)), g.r, g.w, { side = g.side or 0.22, tandem = g.tandem, twin = g.twin, axis = V(1, 0, 0), angle = -100, brace = -0.8 })
		M:node("gearDoor" .. side, V(g.x + 0.45, g.top - 0.18, g.s), V(0, 0, 1))
		M.nodes["gearDoor" .. side].gear = -88
		M:mat("body"):box(V(g.x + 0.47, g.top - 0.6, g.s - 0.5), V(0.035, 0.85, 1.7))
		M.current = "hull"
	end)

	if d.fin.single then
		M:node("finR", d.fin.root)
		M:mat("body"):wing(d.fin, { { "rudder", 0.08, d.fin.rud or 0.78, 0.74, 1 } }, "R")
		if d.fin.cap then
			M:mat(d.radomeMat or "radome"):foil(d.fin, 0.94, 1.02, -0.01, 1.01, 1.15)
		end
		M.current = "hull"
	end
	if d.extra then
		d.extra(M, V, Parts, hi)
		M.current = "hull"
	end

	local g = d.gear.nose
	Parts.gearLeg(M, "gearN", V(0, g.top, g.s), V(0, g.y + g.r, g.s + 0.12), g.r, g.w, { twin = g.twin, guard = true, angle = g.angle or 98, brace = 0.8 })
	M:node("gearDoorN", V(0.24, g.top - 0.05, g.s), V(0, 0, 1))
	M.nodes.gearDoorN.gear = 88
	M:mat("body"):box(V(0.26, g.top - 0.32, g.s + 0.2), V(0.03, 0.55, 1.2))
	M.current = "hull"

	-- spine, brake, chute housing, aerials ---------------------------------
	if d.airbrake then
		local a = d.airbrake
		M:node("airbrake", V(0, a.y, a.s), V(1, 0, 0))
		M:mat("body"):at(V(0, a.y, a.s), { -(a.pitch or 0), 0, 0 }, function()
			M:box(V(0, 0.02, a.len / 2), V(a.w, 0.05, a.len), { 0.94, 0.97 })
		end)
		M.current = "hull"
	end
	if hi then
		M:mat("dark")
		for _, a in d.aerials or {} do
			M:foil({ root = V(0, a[1], a[2]), tip = V(0, a[1] + a[3], a[2] + math.abs(a[3]) * 0.6), cr = 0.42, ct = 0.24, t = 0.06, n = V(1, 0, 0) }, 0, 1, 0, 1)
		end
		M:mat("gunmetal"):cyl(d.gun - V(0, 0, 0.55), d.gun + V(0, 0, 0.6), 0.045, 0.06, 10)
		M:mat("black"):cyl(d.gun - V(0, 0, 0.56), d.gun - V(0, 0, 0.5), 0.03, 0.03, 8)
		for _, l in d.lights or {} do
			M:mat(l[2]):ball(l[1], 0.05, 0.05, 0.09, 8)
		end
	end
	M:mark("gun", d.gun - V(0, 0, 0.6))
	return M
end
