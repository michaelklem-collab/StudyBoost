--!nonstrict
-- River and coastal fighting boats. Metres, z=0 amidships, y=0 is the waterline, -z is the bow.
local Mesh = require(script.Parent.Parent.Geometry.Mesh)
local Parts = require(script.Parent.Parts)
local K = require(script.Parent.Ground).kit
local V = Mesh.V
local G = {}
local clamp, max, min = math.clamp, math.max, math.min

local function new(detail)
	local M = K.new(detail)
	M.tracks = nil
	return M
end

-- ------------------------------------------------------------------ hull
-- o = {len, b (half beam), fb (freeboard aft), rise (extra at the bow), draft, rake, full, stern, x}
-- Returns a function giving the deck edge {x, y, z} at t = 0 (bow) .. 1 (transom).
local function hull(M, o)
	local L = o.len / 2
	local cx = o.x or 0
	local function sect(t)
		local f = 1 - min(t / (o.entry or 0.42), 1)
		local sheer = o.b * max(1 - f ^ 2.1, 0) ^ 0.72 * (1 - (1 - (o.stern or 0.92)) * max(t - 0.6, 0) / 0.4)
		local g = 1 - min(t / 0.5, 1)
		local chine = o.b * 0.88 * max(1 - g ^ 1.7, 0) * (1 - (1 - (o.stern or 0.92)) * max(t - 0.6, 0) / 0.4)
		local up = 1 - min(t / 0.26, 1)
		local sy = o.fb + o.rise * (1 - min(t / 0.75, 1)) ^ 1.8
		local ky = -o.draft + (o.draft + sy * 0.35) * up ^ 2.6
		local cy = max(ky + 0.02, -o.draft * 0.3 + (o.draft * 0.3 + sy * 0.45) * (1 - min(t / 0.5, 1)) ^ 2)
		local z = -L + o.len * t
		return { z = z, ky = ky, chine = max(chine, 0.03), cy = cy, sheer = max(sheer, 0.05), sy = sy, rake = o.rake * (1 - min(t / 0.34, 1)) ^ 1.4 }
	end
	local n = max(8, math.floor(18 * M.detail))
	local under, stripe, side, deck = {}, {}, {}, {}
	-- the hull side as a line from the chine to the deck edge
	local function at(s, y)
		local k = clamp((y - s.cy) / (s.sy - s.cy), 0, 1)
		local flare = k ^ 1.25
		return s.chine + (s.sheer - s.chine) * flare, -s.rake * k
	end
	for i = 0, n do
		local t = (i / n) ^ 1.25
		local s = sect(t)
		local function pt(sign, x, y, dz)
			return V(cx + sign * x, y, s.z + (dz or 0))
		end
		local w0, d0 = at(s, 0.02)
		local w1, d1 = at(s, 0.16)
		local kw = min(s.ky, 0)
		if s.cy > 0 then -- forefoot: the waterline cuts the V below the chine
			w0 = s.chine * clamp((0.02 - s.ky) / (s.cy - s.ky), 0.02, 1)
			w1 = max(w1 * clamp((0.16 - s.ky) / max(s.cy - s.ky, 0.05), 0.02, 1), 0.02)
			d0, d1 = 0, 0
		end
		table.insert(under, { pt(1, 0, kw), pt(1, min(s.chine, w0 * 0.96), min(s.cy, 0)), pt(1, w0, 0.02, d0), pt(-1, w0, 0.02, d0), pt(-1, min(s.chine, w0 * 0.96), min(s.cy, 0)) })
		local low = max(s.ky, 0.02)
		table.insert(stripe, { pt(1, w0, low, d0), pt(1, w1 + 0.008, max(low + 0.01, 0.17), d1), pt(-1, w1 + 0.008, max(low + 0.01, 0.17), d1), pt(-1, w0, low, d0) })
		local ring = {}
		local base = max(low + 0.01, 0.16)
		for q = 0, 3 do
			local y = base + (s.sy - base) * q / 3
			local x, dz = at(s, y)
			if q == 0 then
				x, dz = w1, d1
			end
			table.insert(ring, pt(1, x, y, dz))
		end
		for q = 3, 0, -1 do
			local y = base + (s.sy - base) * q / 3
			local x, dz = at(s, y)
			if q == 0 then
				x, dz = w1, d1
			end
			table.insert(ring, pt(-1, x, y, dz))
		end
		table.insert(side, ring)
		local wx = max(s.sheer - 0.07, 0.02)
		table.insert(deck, { pt(1, wx, s.sy - 0.03, -s.rake), pt(1, wx, s.sy + 0.012, -s.rake), pt(-1, wx, s.sy + 0.012, -s.rake), pt(-1, wx, s.sy - 0.03, -s.rake) })
	end
	M:mat("hullRed"):loft(under)
	M:mat("black"):loft(stripe)
	M:mat("body"):loft(side)
	M:mat("deck"):loft(deck)
	local function edge(t)
		local s = sect(t)
		return V(cx + s.sheer, s.sy, s.z - s.rake)
	end
	-- rubbing strake round the deck edge
	M:mat("rubber")
	for _, sign in { 1, -1 } do
		local last
		local steps = max(6, math.floor(14 * M.detail))
		for i = 0, steps do
			local p = edge((i / steps) ^ 1.3)
			p = V(cx + (p.x - cx) * sign, p.y - 0.04, p.z)
			if last then
				M:cyl(last, p, o.strake or 0.05, o.strake or 0.05, 6)
			end
			last = p
		end
	end
	return edge
end

-- guard rail between two points of the deck edge
local function rails(M, edge, t0: number, t1: number, n: number, h: number)
	if M.detail < 0.6 then
		return
	end
	M:mat("steel")
	for _, sign in { 1, -1 } do
		local last
		for i = 0, n do
			local e = edge(t0 + (t1 - t0) * i / n)
			local p = V((e.x - 0.09) * sign, e.y, e.z)
			local top = p + V(0, h, 0)
			M:cyl(p, top, 0.018, 0.018, 5)
			if last then
				M:cyl(last, top, 0.014, 0.014, 5):cyl(last - V(0, h * 0.48, 0), top - V(0, h * 0.48, 0), 0.01, 0.01, 4)
			end
			last = top
		end
	end
end

-- Deckhouse from a base rectangle to a smaller top one, with real window bands.
-- o = {z0, z1, w, y, h, front, back, lean, panes, sides, band = {from, to}, mat, cx}
local function house(M, o)
	local w, y0, y1 = o.w, o.y, o.y + o.h
	local tw = w - (o.lean or 0.1)
	local cx = o.cx or 0
	local a = { V(cx - w, y0, o.z0), V(cx + w, y0, o.z0), V(cx + w, y0, o.z1), V(cx - w, y0, o.z1) }
	local zf, zb = o.z0 + (o.front or 0.3), o.z1 - (o.back or 0.05)
	local b = { V(cx - tw, y1, zf), V(cx + tw, y1, zf), V(cx + tw, y1, zb), V(cx - tw, y1, zb) }
	M:mat(o.mat or "body"):loft({ a, b })
	local mid = V(cx, (y0 + y1) / 2, (o.z0 + o.z1) / 2)
	local function pane(p0, p1, q1, q0, u0, u1, v0, v1)
		local function g(u, v)
			local lo, hi = p0 + (p1 - p0) * u, q0 + (q1 - q0) * u
			return lo + (hi - lo) * v
		end
		local c = { g(u0, v0), g(u1, v0), g(u1, v1), g(u0, v1) }
		local nn = vector.normalize(vector.cross(p1 - p0, q0 - p0))
		if vector.dot(nn, (p0 + q1) / 2 - mid) < 0 then
			nn = -nn
		end
		local ri, ro = {}, {}
		for i, p in c do
			ri[i], ro[i] = p - nn * 0.01, p + nn * 0.018
		end
		M:mat("visor"):loft({ ri, ro })
	end
	local v0, v1 = 0.52, 0.86
	if o.band then
		v0, v1 = o.band[1], o.band[2]
	end
	local n = o.panes or 0
	for i = 1, n do
		pane(a[1], a[2], b[2], b[1], (i - 1) / n + 0.03 / n * 2 + 0.01, i / n - 0.06 / n - 0.01, v0, v1)
	end
	local s = o.sides or 0
	for i = 1, s do
		local u0, u1 = 0.05 + (i - 1) * (o.sideSpan or 0.9) / s + 0.02, 0.05 + i * (o.sideSpan or 0.9) / s - 0.02
		pane(a[2], a[3], b[3], b[2], u0, u1, v0, v1)
		pane(a[1], a[4], b[4], b[1], u0, u1, v0, v1)
	end
	-- roof overhang
	M:mat(o.mat or "body"):box(V(cx, y1 + 0.02, (zf + zb) / 2), V(tw * 2 + 0.12, 0.05, zb - zf + 0.12))
	return y1 + 0.045
end

local function door(M, x: number, y: number, z: number, side: number)
	M:mat("dark"):box(V(x, y + 0.85, z), V(0.04, 1.62, 0.7))
	M:mat("body"):box(V(x + side * 0.02, y + 0.85, z), V(0.05, 1.5, 0.6))
	M:mat("steel"):cyl(V(x + side * 0.05, y + 0.9, z + 0.2), V(x + side * 0.05, y + 0.75, z + 0.2), 0.02, 0.02, 5)
end

-- rotating navigation radar on a post
local function radar(M, p, w: number)
	M:mat("white"):cyl(p, p + V(0, 0.2, 0), 0.16, 0.14, 12)
	local home = M.current
	M:node("radar", p + V(0, 0.28, 0), V(0, 1, 0))
	M:mat("white"):box(p + V(0, 0.29, 0), V(w, 0.13, 0.12))
	M:mat("bandRed"):box(p + V(0, 0.29, -0.063), V(w * 0.5, 0.05, 0.01))
	M.current = home
end

local function mast(M, z: number, y: number, h: number, w: number)
	M:mat("body")
	M:mirror(function()
		M:cyl(V(w, y, z), V(w * 0.25, y + h, z + h * 0.08), 0.045, 0.035, 8)
	end)
	M:cyl(V(0, y, z + w * 1.4), V(0, y + h, z + h * 0.08), 0.045, 0.035, 8)
	for i = 1, 2 do
		M:box(V(0, y + h * i * 0.33, z + h * 0.03 * i), V(w * (2 - i * 0.55), 0.05, 0.06))
	end
	M:box(V(0, y + h, z + h * 0.08), V(w * 1.6, 0.06, 0.35))
	M:mat("steel")
	M:mirror(function()
		M:cyl(V(w * 0.7, y + h, z + h * 0.08), V(w * 0.75, y + h * 1.75, z + h * 0.16), 0.012, 0.007, 5)
	end)
	M:mat("lampWhite"):ball(V(0, y + h + 0.12, z + h * 0.08 + 0.12), 0.05, 0.06, 0.05, 8)
end

local function lifebuoy(M, p, side: number)
	M:mat("orange"):cyl(p, p + V(side * 0.07, 0, 0), 0.33, 0.33, 18)
	M:mat("body"):cyl(p + V(side * 0.01, 0, 0), p + V(side * 0.08, 0, 0), 0.19, 0.19, 14)
end

local function raft(M, p) -- canister life raft on a cradle
	M:mat("dark"):box(p + V(0, -0.26, 0), V(0.4, 0.12, 0.9))
	M:mat("white"):cyl(p - V(0, 0, 0.55), p + V(0, 0, 0.55), 0.24, 0.24, 14)
	M:mat("dark"):cyl(p - V(0, 0, 0.25), p - V(0, 0, 0.21), 0.25, 0.25, 14):cyl(p + V(0, 0, 0.21), p + V(0, 0, 0.25), 0.25, 0.25, 14)
end

-- bollards, anchor, hatches, fenders, vents, flagstaff, running lights
local function fittings(M, o, edge)
	local bow, L = edge(0.1), o.len / 2
	M:mirror(function()
		for _, t in { 0.16, 0.9 } do
			local e = edge(t)
			for _, dz in { -0.12, 0.12 } do
				M:mat("steel"):cyl(V(e.x - 0.25, e.y, e.z + dz), V(e.x - 0.25, e.y + 0.22, e.z + dz), 0.05, 0.05, 8)
			end
		end
		if o.fenders and M.detail > 0.6 then
			for i = 1, o.fenders do
				local e = edge(0.42 + 0.46 * (i - 1) / max(o.fenders - 1, 1))
				M:mat("rubber"):cyl(V(e.x + 0.12, e.y - 0.15, e.z), V(e.x + 0.12, e.y - 0.62, e.z), 0.11, 0.11, 10)
			end
		end
	end)
	M:mat("dark"):box(V(0, bow.y + 0.1, bow.z + 0.7), V(0.35, 0.22, 0.4)) -- windlass
	M:mat("steel"):cyl(V(-0.3, bow.y + 0.12, bow.z + 0.7), V(0.3, bow.y + 0.12, bow.z + 0.7), 0.09, 0.09, 10)
	-- ensign staff on the transom
	local s = edge(1)
	M:mat("steel"):cyl(V(0, s.y, L - 0.12), V(0, s.y + 1.5, L + 0.25), 0.02, 0.014, 6)
	M:mark("exhaust", V(edge(0.95).x * 0.55, 0.25, L + 0.05), V(0, 0.15, 1))
	M:mark("wakeR", V(edge(0.95).x * 0.8, 0.05, L), V(0, 0, 1))
	M:mark("wakeL", V(-edge(0.95).x * 0.8, 0.05, L), V(0, 0, 1))
	M:mark("bowR", V(edge(0.24).x * 0.8, 0.1, edge(0.24).z), V(0.8, 0.5, 0))
	M:mark("bowL", V(-edge(0.24).x * 0.8, 0.1, edge(0.24).z), V(-0.8, 0.5, 0))
	M:mat("dark"):box(V(0, 0.22, L + 0.02), V(s.x * 1.1, 0.3, 0.05))
end

local function lights(M, x: number, y: number, z: number)
	M:mat("lampGreen"):box(V(x, y, z), V(0.05, 0.1, 0.14))
	M:mat("lampRed"):box(V(-x, y, z), V(0.05, 0.1, 0.14))
end

-- ------------------------------------------------------------------ guns
-- every main mount is the vehicle's "turret"/"gun" pair, so aiming works as on a tank
local function finishGun(M, trun, len: number, sight)
	M:mark("muzzle", trun + V(0, 0, -len))
	M:mark("sight", trun + (sight or V(-0.32, 0.34, -0.1)))
	M.current = "turret"
end

local function tub(M, y: number, z: number) -- PBR's open turret with twin .50s
	local trun = V(0, y + 0.92, z - 0.35)
	K.turretNode(M, V(0, y, z), trun)
	M:mat("body"):lathe(V(0, y, z), V(0, 1, 0), { { 0, 0.72 }, { 0.62, 0.76 }, { 0.62, 0.68 }, { 0.05, 0.66 } }, 22)
	M:box(V(0, y + 0.82, z - 0.66), V(1.0, 0.5, 0.05))
	M.current = "gun"
	M:mirror(function()
		M:mat("gunmetal"):box(trun + V(0.17, 0, 0.1), V(0.12, 0.16, 0.75))
		Parts.gunBarrel(M, trun + V(0.17, 0.02, -0.25), trun + V(0.17, 0.02, -1.35), 0.032, { brake = 0.12 })
		M:mat("bomb"):box(trun + V(0.34, -0.03, 0.05), V(0.2, 0.24, 0.36))
	end)
	M:mark("coax", trun + V(0.17, 0.02, -1.3))
	finishGun(M, trun, 1.4, V(0, 0.36, 0.1))
end

local function remote(M, y: number, z: number, len: number, r: number) -- stabilised remote mount
	local trun = V(0, y + 0.82, z - 0.1)
	K.turretNode(M, V(0, y, z), trun)
	M:mat("body"):cyl(V(0, y, z), V(0, y + 0.3, z), 0.62, 0.5, 20):box(V(0, y + 0.42, z), V(0.95, 0.26, 1.0), { 0.9, 0.88 })
	M:mirror(function()
		M:prism({ { z - 0.5, y + 0.5 }, { z + 0.45, y + 0.5 }, { z + 0.35, y + 1.1 }, { z - 0.2, y + 1.12 } }, "x", 0.34, 0.5)
	end)
	M:box(V(0.68, y + 0.72, z + 0.15), V(0.34, 0.42, 0.62))
	M.current = "gun"
	M:mat("body"):box(trun + V(0, 0, -0.05), V(0.5, 0.36, 0.95), { 0.92, 0.95 })
	Parts.gunBarrel(M, trun + V(0, 0, -0.5), trun + V(0, 0, -len), r, { brake = 0.2 })
	M:mat("dark"):box(trun + V(-0.42, 0.3, -0.05), V(0.28, 0.3, 0.4))
	M:mat("lens"):box(trun + V(-0.42, 0.31, -0.26), V(0.2, 0.2, 0.02))
	M:mark("coax", trun + V(0.3, 0, -0.6))
	finishGun(M, trun, len, V(-0.42, 0.34, -0.3))
end

local function flak(M, y: number, z: number, o) -- open twin or single flak behind a shield
	local trun = V(0, y + 1.05, z - 0.2)
	K.turretNode(M, V(0, y, z), trun)
	local w = o.w or 0.85
	M:mat("body"):cyl(V(0, y, z), V(0, y + 0.16, z), 0.95, 0.95, 22):cyl(V(0, y + 0.16, z), V(0, y + 0.7, z), 0.4, 0.3, 14)
	M:mirror(function()
		M:at(V(0, 0, 0), { 0, 0, 0 }, function() -- angled shield halves with a slot for the guns
			M:loft({ { V(0.3, y + 0.35, z - 0.86), V(w, y + 0.35, z - 0.62), V(w * 0.92, y + 1.75, z - 0.42), V(0.3, y + 1.75, z - 0.6) }, { V(0.3, y + 0.35, z - 0.82), V(w, y + 0.35, z - 0.58), V(w * 0.92, y + 1.75, z - 0.38), V(0.3, y + 1.75, z - 0.56) } })
			M:prism({ { z - 0.6, y + 0.35 }, { z + 0.1, y + 0.35 }, { z + 0.05, y + 1.2 }, { z - 0.42, y + 1.7 } }, "x", w - 0.04, w)
		end)
		M:mat("dark"):box(V(0.55, y + 0.62, z + 0.75), V(0.4, 0.06, 0.4)):box(V(0.55, y + 0.86, z + 0.96), V(0.4, 0.45, 0.05))
		M:mat("body")
	end)
	M.current = "gun"
	M:mat("gunmetal"):box(trun + V(0, 0, 0.15), V(0.42, 0.34, 1.1))
	if o.twin then
		M:mirror(function()
			Parts.gunBarrel(M, trun + V(0.14, 0.03, -0.35), trun + V(0.14, 0.03, -o.len), o.r, { brake = 0.26 })
		end)
	else
		Parts.gunBarrel(M, trun + V(0, 0.03, -0.35), trun + V(0, 0.03, -o.len), o.r, { brake = 0.3 })
	end
	M:mat("bomb"):box(trun + V(0, 0.28, 0.3), V(0.3, 0.26, 0.3))
	M:mark("coax", trun + V(0.3, 0.05, -0.8))
	finishGun(M, trun, o.len, V(-0.5, 0.5, 0.1))
end

local function pt76(M, y: number, z: number) -- the tank turret Soviet river monitors carried
	local trun = V(0, y + 0.42, z - 0.95)
	K.turretNode(M, V(0, y, z), trun)
	M:mat("body"):lathe(V(0, y, z), V(0, 1, 0), { { 0, 1.2 }, { 0.08, 1.22 }, { 0.72, 0.82 }, { 0.78, 0.7 }, { 0.785, 0.01 } }, 28)
	K.hatch(M, V(-0.1, y + 0.78, z + 0.2), 0.42, 3)
	M:mat("steel")
	M:mirror(function()
		M:cyl(V(1.0, y + 0.42, z - 0.35), V(1.0, y + 0.42, z + 0.4), 0.018, 0.018, 5)
	end)
	K.mainGun(M, trun, 3.5, { evac = 0.8, r = 0.055 })
end

local function ciws(M, y: number, z: number) -- AK-630 pattern six-barrel mount
	local trun = V(0, y + 0.95, z - 0.55)
	K.turretNode(M, V(0, y, z), trun)
	M:mat("body"):lathe(V(0, y, z), V(0, 1, 0), { { 0, 0.98 }, { 0.3, 1.0 }, { 0.7, 0.96 }, { 1.2, 0.74 }, { 1.45, 0.42 }, { 1.52, 0.01 } }, 26)
	M:mat("dark"):box(V(0, y + 0.95, z - 0.8), V(0.42, 0.75, 0.4))
	M.current = "gun"
	M:mat("gunmetal"):cyl(trun, trun + V(0, 0, -0.75), 0.17, 0.17, 14)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		local q = V(math.cos(a) * 0.085, math.sin(a) * 0.085, 0)
		M:cyl(trun + q, trun + q + V(0, 0, -1.55), 0.026, 0.026, 6)
	end
	M:cyl(trun + V(0, 0, -1.35), trun + V(0, 0, -1.42), 0.13, 0.13, 14)
	M:mark("coax", trun + V(0.2, 0, -0.8))
	finishGun(M, trun, 1.6, V(-0.3, 0.6, 0))
end

local function pintle(M, p, back: boolean?, shield: boolean?) -- fixed scenery gun on a post
	M:mat("dark"):cyl(p, p + V(0, 0.85, 0), 0.09, 0.06, 10)
	M:at(p + V(0, 0.95, 0), { 6, if back then 180 else 0, 0 }, function()
		K.mg(M, V(0, 0, 0), 1.35)
		if shield then
			M:mat("body")
			M:mirror(function()
				M:box(V(0.34, 0.12, -0.2), V(0.5, 0.7, 0.03))
			end)
		end
	end)
end

-- ------------------------------------------------------------------ United States
G["PBR"] = function(detail)
	local M = new(detail)
	local o = { len = 9.8, b = 1.75, fb = 0.72, rise = 0.55, draft = 0.55, rake = 0.55, entry = 0.4, fenders = 0 }
	local e = hull(M, o)
	-- cockpit well with a coaming, engine covers behind it
	M:mat("body"):box(V(0, 0.95, 0.25), V(2.3, 0.4, 2.3), { 0.95, 0.94 })
	M:mat("dark"):box(V(0, 1.155, 0.3), V(1.95, 0.02, 1.95))
	house(M, { z0 = -1.3, z1 = -0.3, w = 1.05, y = 0.78, h = 0.95, front = 0.35, back = 0.2, lean = 0.08, panes = 3, band = { 0.5, 0.88 } })
	M:mat("dark"):box(V(0, 1.4, -0.12), V(1.6, 0.2, 0.25)) -- helm console
	M:mat("screen"):box(V(0.3, 1.52, -0.05), V(0.3, 0.14, 0.02))
	M:mat("steel"):cyl(V(0.45, 1.5, 0.05), V(0.45, 1.56, 0.0), 0.2, 0.2, 16)
	Parts.pilot(M, V(0.45, 1.62, 0.5), "canvas")
	-- canvas top on four poles, radar above
	M:mirror(function()
		M:mat("steel"):cyl(V(1.02, 1.1, -0.45), V(0.98, 2.4, -0.4), 0.022, 0.022, 6):cyl(V(1.02, 1.1, 1.3), V(0.98, 2.4, 1.25), 0.022, 0.022, 6)
		M:mat("body"):box(V(0.55, 1.0, 2.35), V(0.95, 0.42, 1.5), { 0.94, 0.95 })
		M:mat("dark")
		for i = 0, 4 do
			M:box(V(0.55, 1.22, 1.85 + i * 0.22), V(0.7, 0.02, 0.09))
		end
	end)
	M:mat("canvas"):box(V(0, 2.42, 0.42), V(2.15, 0.06, 1.9), { 0.94, 0.94 })
	M:mat("steel"):cyl(V(0, 2.42, 0.3), V(0, 2.95, 0.3), 0.05, 0.05, 8)
	radar(M, V(0, 2.95, 0.3), 0.9)
	M:mat("steel"):cyl(V(-0.9, 1.1, 1.3), V(-1.05, 4.5, 1.7), 0.014, 0.008, 5)
	pintle(M, V(0, 0.76, 3.75), true, true)
	lifebuoy(M, V(1.13, 1.05, -0.8), 1)
	tub(M, 0.95, -2.6)
	fittings(M, o, e)
	lights(M, 1.0, 1.85, -0.95)
	M:mark("eye", V(0.45, 1.86, 0.35))
	return M
end

G["MkVI"] = function(detail)
	local M = new(detail)
	local o = { len = 25.8, b = 3.1, fb = 1.75, rise = 0.75, draft = 1.1, rake = 1.6, entry = 0.36, fenders = 5, strake = 0.08 }
	local e = hull(M, o)
	rails(M, e, 0.06, 0.34, 7, 0.85)
	rails(M, e, 0.72, 0.97, 5, 0.85)
	-- long faceted deckhouse with the bridge stepped on top
	local top = house(M, { z0 = -4.8, z1 = 5.4, w = 2.35, y = 1.72, h = 1.75, front = 1.4, back = 0.5, lean = 0.4, panes = 0, sides = 6, band = { 0.55, 0.78 }, sideSpan = 0.75 })
	local roof = house(M, { z0 = -3.1, z1 = 1.4, w = 1.85, y = top - 0.03, h = 1.5, front = 1.0, back = 0.4, lean = 0.32, panes = 5, sides = 3, band = { 0.42, 0.84 } })
	M:mirror(function(s)
		door(M, 2.3, 1.72, 4.2, 1)
		raft(M, V(1.75, top + 0.35, 3.1))
		M:mat("body"):box(V(2.55, 2.0, 7.6), V(0.5, 0.55, 2.2))
	end)
	mast(M, -0.6, roof, 2.0, 0.65)
	radar(M, V(0, roof + 2.05, -0.45), 1.5)
	M:mat("radome"):ball(V(0.9, roof + 0.35, 0.3), 0.38, 0.42, 0.38, 14):ball(V(-0.9, roof + 0.35, 0.3), 0.38, 0.42, 0.38, 14)
	M:mat("dark"):box(V(0, 1.76, 10.6), V(3.4, 0.03, 3.2)) -- stern launch bay
	M:mat("body"):cyl(V(0, 1.75, 8.6), V(0, 2.55, 8.6), 0.5, 0.42, 16) -- aft remote gun
	M:box(V(0, 2.85, 8.6), V(0.9, 0.5, 1.0), { 0.9, 0.9 })
	Parts.gunBarrel(M, V(0, 2.95, 9.1), V(0, 3.15, 11.0), 0.04, { brake = 0.2 })
	pintle(M, V(1.5, top, 2.0))
	pintle(M, V(-1.5, top, 2.0))
	-- missile box on the deckhouse
	M:mat("body"):at(V(0, top + 0.45, 4.6), { 14, 0, 0 }, function()
		M:box(V(0, 0, 0), V(1.1, 0.55, 1.5))
		M:mat("dark")
		for i = -1, 1, 2 do
			M:cyl(V(i * 0.27, 0, -0.77), V(i * 0.27, 0, -0.74), 0.2, 0.2, 14)
		end
	end)
	remote(M, 1.98, -7.6, 2.9, 0.045)
	M:mark("atgm", V(0, top + 0.7, 3.7))
	M.current = "hull"
	M:mark("atgm", V(0, top + 0.7, 3.7))
	fittings(M, o, e)
	lights(M, 1.72, top + 0.9, -1.4)
	M:mark("eye", V(0, roof + 0.7, -2.2))
	return M
end

-- ------------------------------------------------------------------ Soviet Union and Russia
G["Grif"] = function(detail)
	local M = new(detail)
	local o = { len = 23.8, b = 2.5, fb = 1.35, rise = 0.95, draft = 0.95, rake = 1.5, entry = 0.42, fenders = 4, strake = 0.07 }
	local e = hull(M, o)
	rails(M, e, 0.05, 0.36, 7, 0.8)
	rails(M, e, 0.62, 0.97, 7, 0.8)
	local top = house(M, { z0 = -3.4, z1 = 3.6, w = 1.75, y = 1.42, h = 1.35, front = 0.6, back = 0.15, lean = 0.16, sides = 4, band = { 0.5, 0.76 }, sideSpan = 0.7 })
	local roof = house(M, { z0 = -2.6, z1 = 0.4, w = 1.5, y = top - 0.03, h = 1.35, front = 0.35, back = 0.1, lean = 0.14, panes = 4, sides = 2, band = { 0.48, 0.86 } })
	mast(M, -0.6, roof, 2.1, 0.55)
	radar(M, V(0, roof + 2.15, -0.45), 1.3)
	M:mirror(function()
		door(M, 1.7, 1.4, 2.7, 1)
		raft(M, V(1.25, top + 0.34, 2.3))
		lifebuoy(M, V(1.42, top + 0.7, -0.5), 1)
	end)
	M:mat("body"):box(V(0, 1.75, 6.2), V(2.2, 0.75, 2.6), { 0.92, 0.95 })
	M:mat("dark")
	for i = 0, 6 do
		M:box(V(0, 2.13, 5.3 + i * 0.3), V(1.6, 0.03, 0.14))
	end
	-- the "Utyos-M" twin mount in a glazed shell
	local z, y = -6.4, 1.78
	local trun = V(0, y + 0.78, z - 0.4)
	K.turretNode(M, V(0, y, z), trun)
	M:mat("body"):lathe(V(0, y, z), V(0, 1, 0), { { 0, 0.95 }, { 0.4, 0.98 }, { 0.85, 0.86 }, { 0.9, 0.7 } }, 24)
	M:mat("visor"):lathe(V(0, y + 0.88, z), V(0, 1, 0), { { 0, 0.74 }, { 0.4, 0.62 }, { 0.62, 0.34 }, { 0.68, 0.01 } }, 20)
	M.current = "gun"
	M:mirror(function()
		M:mat("body"):box(trun + V(0.2, 0, -0.35), V(0.24, 0.3, 0.6))
		Parts.gunBarrel(M, trun + V(0.2, 0, -0.6), trun + V(0.2, 0, -1.75), 0.034, { brake = 0.15 })
	end)
	M:mark("coax", trun + V(0.2, 0, -1.7))
	finishGun(M, trun, 1.8, V(0, 0.7, -0.4))
	M.current = "hull"
	fittings(M, o, e)
	lights(M, 1.5, top + 0.75, -1.8)
	M:mark("eye", V(0, roof + 0.6, -1.9))
	return M
end

G["Shmel"] = function(detail)
	local M = new(detail)
	local o = { len = 27.7, b = 2.2, fb = 0.95, rise = 0.5, draft = 0.75, rake = 0.7, entry = 0.34, fenders = 4, strake = 0.07 }
	local e = hull(M, o)
	rails(M, e, 0.05, 0.3, 6, 0.7)
	rails(M, e, 0.8, 0.98, 4, 0.7)
	-- armoured citadel, conning tower, rocket launcher, twin machine guns aft
	M:mat("body"):box(V(0, 1.12, -8.0), V(2.7, 0.35, 3.0), { 0.9, 0.92 })
	local top = house(M, { z0 = -5.4, z1 = 7.2, w = 1.65, y = 0.95, h = 1.0, front = 0.5, back = 0.3, lean = 0.15, sides = 8, band = { 0.5, 0.74 }, sideSpan = 0.8 })
	local roof = house(M, { z0 = -4.7, z1 = -2.0, w = 1.15, y = top - 0.03, h = 1.15, front = 0.35, back = 0.2, lean = 0.18, panes = 3, sides = 2, band = { 0.55, 0.8 } })
	mast(M, -2.9, roof, 1.9, 0.45)
	radar(M, V(0, roof + 1.95, -2.75), 1.1)
	M:mat("body"):cyl(V(0, top, 1.2), V(0, top + 0.35, 1.2), 0.75, 0.62, 18) -- BM-14-17
	M:at(V(0, top + 0.85, 1.2), { 16, 0, 0 }, function()
		M:mat("body"):box(V(0, -0.34, 0.1), V(1.5, 0.08, 1.1))
		M:mat("metal")
		for r = 0, 1 do
			for i = 0, 7 do
				M:cyl(V(-0.63 + i * 0.18, -0.18 + r * 0.19, -0.75), V(-0.63 + i * 0.18, -0.18 + r * 0.19, 0.75), 0.082, 0.082, 10)
			end
		end
		M:mat("black")
		for r = 0, 1 do
			for i = 0, 7 do
				M:cyl(V(-0.63 + i * 0.18, -0.18 + r * 0.19, -0.76), V(-0.63 + i * 0.18, -0.18 + r * 0.19, -0.74), 0.066, 0.066, 10)
			end
		end
		M:mark("rocket", V(0, 0.05, -1.0), V(0, 0, -1))
	end)
	M:mat("body"):lathe(V(0, top, 5.4), V(0, 1, 0), { { 0, 0.85 }, { 0.45, 0.8 }, { 0.8, 0.5 }, { 0.84, 0.01 } }, 22)
	M:mirror(function()
		Parts.gunBarrel(M, V(0.16, top + 0.45, 6.0), V(0.16, top + 0.75, 7.7), 0.04, { brake = 0.16 })
		raft(M, V(1.05, top + 0.32, 3.4))
		door(M, 1.62, 0.5, 6.4, 1)
		K.smoke(M, V(0.75, top + 0.1, -5.0), 1, 4)
	end)
	pt76(M, 1.28, -8.1)
	M.current = "hull"
	fittings(M, o, e)
	lights(M, 1.18, top + 0.5, -3.8)
	M:mark("eye", V(0, roof + 0.6, -3.9))
	return M
end

G["Raptor"] = function(detail)
	local M = new(detail)
	local o = { len = 16.9, b = 2.05, fb = 1.35, rise = 0.6, draft = 0.8, rake = 1.1, entry = 0.36, fenders = 3, strake = 0.09, stern = 0.97 }
	local e = hull(M, o)
	rails(M, e, 0.08, 0.3, 4, 0.6)
	-- armoured cabin with large bulletproof panes
	local top = house(M, { z0 = -3.6, z1 = 2.6, w = 1.62, y = 1.36, h = 1.62, front = 1.55, back = 0.35, lean = 0.3, panes = 3, sides = 4, band = { 0.46, 0.86 }, sideSpan = 0.86 })
	M:mirror(function()
		M:mat("body"):prism({ { -3.4, 1.36 }, { 2.4, 1.36 }, { 2.2, 2.0 }, { -2.8, 2.0 } }, "x", 1.58, 1.72)
		pintle(M, V(1.25, 1.36, 3.6))
		raft(M, V(0.95, top + 0.33, 1.4))
		M:mat("dark"):box(V(0.7, 1.5, 5.4), V(0.9, 0.3, 2.2))
	end)
	M:mat("body") -- radar arch
	M:mirror(function()
		M:prism({ { 0.9, top - 0.05 }, { 1.5, top - 0.05 }, { 2.0, top + 1.1 }, { 1.6, top + 1.1 } }, "x", 1.05, 1.17)
	end)
	M:box(V(0, top + 1.12, 1.8), V(2.4, 0.12, 0.6))
	radar(M, V(0, top + 1.18, 1.8), 1.2)
	M:mat("radome"):ball(V(0.75, top + 1.38, 1.8), 0.24, 0.26, 0.24, 12)
	M:mat("steel")
	M:mirror(function()
		M:cyl(V(1.0, top + 1.15, 1.95), V(1.1, top + 3.6, 2.6), 0.014, 0.007, 5)
	end)
	remote(M, top - 0.02, -1.0, 2.2, 0.042)
	M.current = "hull"
	M:mark("atgm", V(0.7, top + 0.5, -1.4))
	fittings(M, o, e)
	lights(M, 1.42, top - 0.3, -1.6)
	M:mark("eye", V(0, top - 0.35, -2.75))
	return M
end

-- ------------------------------------------------------------------ Germany
G["Buster"] = function(detail)
	local M = new(detail)
	local o = { len = 10.1, b = 1.3, fb = 0.62, rise = 0.5, draft = 0.5, rake = 0.5, entry = 0.42, stern = 0.95 }
	local e = hull(M, o)
	-- inflatable collar
	M:mat("rubber")
	M:mirror(function()
		local last
		local n = max(7, math.floor(13 * M.detail))
		for i = 0, n do
			local p = e((i / n) ^ 1.3)
			local q = V(p.x + 0.1, p.y + 0.02, p.z)
			if last then
				M:cyl(last, q, 0.27, 0.27, 14):ball(q, 0.27, 0.27, 0.27, 12)
			end
			last = q
		end
		M:mat("podGrey")
		for i = 0, 5 do
			local p = e(0.4 + i * 0.1)
			M:cyl(V(p.x + 0.1, p.y + 0.02, p.z - 0.05), V(p.x + 0.1, p.y + 0.02, p.z + 0.05), 0.278, 0.278, 14)
		end
	end)
	-- open cockpit: console, windscreen, shock seats
	M:mat("body"):box(V(0, 1.05, -1.0), V(1.5, 0.85, 1.3), { 0.9, 0.7 })
	house(M, { z0 = -1.2, z1 = -0.7, w = 0.75, y = 1.42, h = 0.55, front = 0.3, back = 0.02, lean = 0.05, panes = 2, band = { 0.12, 0.9 } })
	M:mat("dark"):box(V(0, 1.38, -0.45), V(1.3, 0.3, 0.2))
	M:mat("screen"):box(V(0.32, 1.45, -0.34), V(0.32, 0.2, 0.02))
	M:mat("steel"):cyl(V(0.32, 1.3, -0.3), V(0.32, 1.36, -0.24), 0.17, 0.17, 14)
	for r = 0, 2 do
		M:mirror(function()
			M:mat("dark"):box(V(0.38, 0.98, 0.45 + r * 1.05), V(0.42, 0.45, 0.42)):box(V(0.38, 1.35, 0.66 + r * 1.05), V(0.42, 0.6, 0.09))
		end)
		if r < 2 then
			Parts.pilot(M, V(if r == 0 then 0.38 else -0.38, 1.5, 0.45 + r * 1.05), "canvas")
		end
	end
	M:mat("body"):box(V(0, 1.0, 3.9), V(1.5, 0.6, 1.2), { 0.94, 0.94 })
	-- roll cage with radar
	M:mat("steel")
	M:mirror(function()
		M:cyl(V(0.95, 0.7, 3.2), V(0.8, 2.45, 3.5), 0.04, 0.04, 8):cyl(V(0.95, 0.7, 4.3), V(0.8, 2.45, 3.7), 0.04, 0.04, 8)
		M:cyl(V(0.7, 2.5, 3.6), V(0.8, 4.3, 3.9), 0.012, 0.007, 5)
		M:mat("dark"):box(V(0.42, 0.5, 5.2), V(0.45, 0.9, 0.5), { 0.8, 0.8 }) -- outdrives
		M:mat("steel")
	end)
	M:box(V(0, 2.47, 3.6), V(1.75, 0.07, 0.4))
	radar(M, V(0, 2.5, 3.6), 0.8)
	-- pedestal gun on the foredeck
	local y, z = 0.82, -2.6
	local trun = V(0, y + 0.95, z - 0.1)
	K.turretNode(M, V(0, y, z), trun)
	M:mat("dark"):cyl(V(0, y, z), V(0, y + 0.12, z), 0.34, 0.3, 16):cyl(V(0, y + 0.1, z), V(0, y + 0.85, z), 0.09, 0.07, 12)
	M.current = "gun"
	M:mat("body")
	M:mirror(function()
		M:box(trun + V(0.36, 0.08, -0.28), V(0.42, 0.72, 0.03))
	end)
	M:mat("gunmetal"):box(trun + V(0, 0, 0.15), V(0.13, 0.17, 0.8))
	Parts.gunBarrel(M, trun + V(0, 0.02, -0.25), trun + V(0, 0.02, -1.35), 0.033, { brake = 0.12 })
	M:mat("bomb"):box(trun + V(-0.2, -0.04, 0.05), V(0.22, 0.26, 0.36))
	M:mark("coax", trun + V(0, 0.02, -1.3))
	finishGun(M, trun, 1.4, V(0, 0.3, 0.2))
	M.current = "hull"
	fittings(M, o, e)
	M:mark("eye", V(0.38, 1.78, 0.35))
	return M
end

G["S-100"] = function(detail)
	local M = new(detail)
	local o = { len = 34.9, b = 2.55, fb = 1.45, rise = 1.15, draft = 1.3, rake = 1.9, entry = 0.45, stern = 0.82, strake = 0.07 }
	local e = hull(M, o)
	rails(M, e, 0.04, 0.3, 8, 0.8)
	rails(M, e, 0.72, 0.98, 7, 0.8)
	-- torpedo tubes faired into the forecastle, reloads on deck
	M:mirror(function()
		M:mat("body"):cyl(V(1.35, 1.72, -13.2), V(1.55, 1.62, -6.2), 0.36, 0.36, 18)
		M:mat("dark"):cyl(V(1.349, 1.72, -13.24), V(1.351, 1.72, -13.18), 0.3, 0.3, 16)
		M:mat("steel"):cyl(V(1.75, 1.75, -4.4), V(1.75, 1.75, 1.6), 0.265, 0.265, 16)
		M:mat("bandRed"):lathe(V(1.75, 1.75, -4.4), V(0, 0, -1), { { 0, 0.265 }, { 0.25, 0.23 }, { 0.42, 0.12 }, { 0.46, 0.01 } }, 14)
		M:mat("dark")
		for i = 0, 2 do
			M:box(V(1.75, 1.5, -3.6 + i * 2.2), V(0.6, 0.14, 0.18))
		end
		raft(M, V(1.15, 2.05, 6.8))
	end)
	-- the famous armoured "Kalotte" bridge
	M:mat("body"):loft({
		{ V(-1.3, 1.5, -5.6), V(1.3, 1.5, -5.6), V(0.95, 2.15, -5.2), V(-0.95, 2.15, -5.2) },
		{ V(-1.55, 1.5, -4.4), V(1.55, 1.5, -4.4), V(1.2, 2.95, -4.0), V(-1.2, 2.95, -4.0) },
		{ V(-1.6, 1.5, -2.6), V(1.6, 1.5, -2.6), V(1.25, 3.15, -2.6), V(-1.25, 3.15, -2.6) },
		{ V(-1.45, 1.5, 0.2), V(1.45, 1.5, 0.2), V(1.1, 2.6, 0.0), V(-1.1, 2.6, 0.0) },
	})
	M:mat("visor")
	for i = -1, 1 do
		M:box(V(i * 0.62, 2.72, -4.36), V(0.46, 0.13, 0.12))
	end
	M:mirror(function()
		M:box(V(1.36, 2.72, -3.2), V(0.06, 0.13, 0.5))
	end)
	M:mat("body"):box(V(0, 1.85, 3.6), V(2.3, 0.75, 5.2), { 0.9, 0.96 })
	M:mat("dark")
	M:mirror(function()
		for i = 0, 2 do
			M:cyl(V(0.6, 2.2, 1.9 + i * 1.5), V(0.6, 2.6, 1.9 + i * 1.5), 0.2, 0.2, 12)
		end
	end)
	mast(M, -1.2, 2.9, 2.6, 0.5)
	radar(M, V(0, 5.55, -0.95), 1.0)
	-- 20 mm twin amidships and aft
	for _, z in { 8.4 } do
		M:mat("body"):cyl(V(0, 1.45, z), V(0, 1.75, z), 0.95, 0.95, 20)
		pintle(M, V(0.18, 1.7, z), true, true)
		pintle(M, V(-0.18, 1.7, z), true, false)
	end
	for i = 0, 5 do -- smoke canisters and depth charges on the stern
		M:mat("bomb"):cyl(V(-1.2 + i * 0.48, 1.5, 15.6), V(-1.2 + i * 0.48, 2.05, 15.6), 0.19, 0.19, 12)
	end
	flak(M, 1.95, -9.2, { len = 2.7, r = 0.042, w = 0.78, twin = true })
	M.current = "hull"
	M:mark("torpedoR", V(1.35, 1.72, -13.6), V(0, 0, -1))
	M:mark("torpedoL", V(-1.35, 1.72, -13.6), V(0, 0, -1))
	fittings(M, o, e)
	lights(M, 1.5, 2.2, -4.2)
	M:mark("eye", V(0, 3.75, -3.4))
	return M
end

-- ------------------------------------------------------------------ China
G["Type062"] = function(detail)
	local M = new(detail)
	local o = { len = 38.8, b = 2.7, fb = 1.5, rise = 1.25, draft = 1.4, rake = 1.9, entry = 0.4, stern = 0.88, fenders = 5, strake = 0.07 }
	local e = hull(M, o)
	rails(M, e, 0.04, 0.32, 9, 0.85)
	rails(M, e, 0.6, 0.98, 10, 0.85)
	local top = house(M, { z0 = -5.6, z1 = 2.0, w = 1.75, y = 1.5, h = 1.5, front = 0.35, back = 0.15, lean = 0.1, sides = 5, band = { 0.5, 0.74 }, sideSpan = 0.75 })
	local roof = house(M, { z0 = -4.9, z1 = -2.2, w = 1.5, y = top - 0.03, h = 1.3, front = 0.3, back = 0.1, lean = 0.1, panes = 5, sides = 2, band = { 0.46, 0.82 } })
	mast(M, -2.0, top, 4.2, 0.7)
	radar(M, V(0, top + 4.3, -1.6), 1.5)
	M:mirror(function()
		door(M, 1.72, 1.45, 1.2, 1)
		lifebuoy(M, V(1.45, top + 0.6, -3.0), 1)
		raft(M, V(1.3, top + 0.34, 0.6))
		-- twin 25 mm mounts either side amidships
		M:mat("body"):lathe(V(1.2, 1.5, 6.6), V(0, 1, 0), { { 0, 0.72 }, { 0.6, 0.7 }, { 0.95, 0.5 }, { 1.0, 0.01 } }, 18)
		Parts.gunBarrel(M, V(1.2, 2.2, 7.0), V(1.2, 2.55, 8.6), 0.036, { brake = 0.15 })
	end)
	M:mat("body"):box(V(0, 1.8, 4.0), V(1.9, 0.65, 2.6), { 0.94, 0.95 }):cyl(V(0, 2.1, 4.4), V(0, 3.0, 4.7), 0.36, 0.32, 16)
	M:mat("black"):cyl(V(0, 2.99, 4.698), V(0, 3.02, 4.705), 0.27, 0.27, 16)
	-- aft twin 37 mm behind its own shield
	M:mat("body"):cyl(V(0, 1.5, 12.2), V(0, 1.68, 12.2), 1.05, 1.05, 22):cyl(V(0, 1.68, 12.2), V(0, 2.2, 12.2), 0.42, 0.34, 14)
	M:prism({ { 12.85, 1.9 }, { 12.95, 1.9 }, { 12.7, 3.3 }, { 12.6, 3.3 } }, "x", -0.95, 0.95)
	M:mirror(function()
		M:prism({ { 12.0, 1.9 }, { 12.9, 1.9 }, { 12.66, 3.25 }, { 12.3, 2.9 } }, "x", 0.91, 0.95)
		Parts.gunBarrel(M, V(0.16, 2.65, 12.6), V(0.16, 2.85, 15.2), 0.045, { brake = 0.28 })
	end)
	flak(M, 1.95, -10.4, { len = 2.9, r = 0.046, w = 0.95, twin = true })
	M.current = "hull"
	fittings(M, o, e)
	lights(M, 1.5, top + 0.5, -4.3)
	M:mark("eye", V(0, roof + 0.6, -4.2))
	return M
end

G["Type22"] = function(detail)
	local M = new(detail)
	local L = 21.3
	-- wave-piercing catamaran: two knife hulls under a flat bridging deck
	M:mirror(function()
		local under, side = {}, {}
		local n = max(7, math.floor(12 * M.detail))
		for i = 0, n do
			local t = i / n
			local z = -L + 42.6 * t
			local f = 1 - min(t / 0.45, 1)
			local w = max(1.15 * (1 - f ^ 1.6), 0.04)
			local ky = -1.2 + 1.3 * (1 - min(t / 0.12, 1)) ^ 2
			local ty = 0.95 + 1.35 * min(t / 0.36, 1) ^ 0.8
			table.insert(under, { V(4.85, ky, z), V(4.85 + w * 0.9, min(ky + 0.8, 0), z), V(4.85 + w, 0.1, z), V(4.85 - w, 0.1, z), V(4.85 - w * 0.9, min(ky + 0.8, 0), z) })
			table.insert(side, { V(4.85 + w, 0.1, z), V(4.85 + w * 1.08, ty, z), V(4.85 - w * 1.08, ty, z), V(4.85 - w, 0.1, z) })
		end
		M:mat("hullRed"):loft(under)
		M:mat("body"):loft(side)
	end)
	M:mat("body"):loft({ -- centre body with its third bow
		{ V(-0.05, 2.0, -L + 2.2), V(0.05, 2.0, -L + 2.2), V(0.6, 2.5, -L + 1.2), V(-0.6, 2.5, -L + 1.2) },
		{ V(-1.2, 1.2, -L + 9), V(1.2, 1.2, -L + 9), V(4.6, 2.9, -L + 8), V(-4.6, 2.9, -L + 8) },
		{ V(-3.9, 1.1, -L + 17), V(3.9, 1.1, -L + 17), V(6.05, 2.7, -L + 17), V(-6.05, 2.7, -L + 17) },
		{ V(-3.9, 1.1, L - 0.3), V(3.9, 1.1, L - 0.3), V(6.0, 2.5, L - 0.3), V(-6.0, 2.5, L - 0.3) },
	})
	M:mat("deck"):box(V(0, 2.72, 11.5), V(10.6, 0.05, 18)):box(V(0, 2.8, -8.6), V(6.6, 0.05, 6.5))
	-- faceted superstructure
	local top = house(M, { z0 = -6.6, z1 = 7.6, w = 4.2, y = 2.68, h = 2.3, front = 3.4, back = 1.2, lean = 1.15, panes = 0 })
	local roof = house(M, { z0 = -3.6, z1 = 2.6, w = 2.6, y = top - 0.04, h = 1.7, front = 1.7, back = 0.8, lean = 0.6, panes = 5, sides = 3, band = { 0.42, 0.8 }, sideSpan = 0.6 })
	M:mat("body"):loft({ { V(-0.7, roof, -0.9), V(0.7, roof, -0.9), V(0.7, roof, 1.0), V(-0.7, roof, 1.0) }, { V(-0.28, roof + 3.2, 0.1), V(0.28, roof + 3.2, 0.1), V(0.28, roof + 3.2, 0.75), V(-0.28, roof + 3.2, 0.75) } })
	M:mat("radome"):ball(V(0, roof + 3.75, 0.42), 0.6, 0.62, 0.6, 16)
	M:mat("radomeGrey")
	M:mirror(function()
		M:ball(V(1.35, roof + 0.4, 0.5), 0.42, 0.46, 0.42, 14)
	end)
	M.current = "hull"
	radar(M, V(0, roof + 1.9, -0.85), 1.4)
	M:mirror(function() -- quad missile bays either side of the stern
		M:mat("body"):loft({ { V(1.0, 2.7, 9.0), V(5.2, 2.7, 9.0), V(4.8, 5.1, 9.6), V(1.0, 5.1, 9.6) }, { V(1.0, 2.7, 19.4), V(5.2, 2.7, 19.4), V(4.8, 4.5, 19.2), V(1.0, 4.5, 19.2) } })
		M:mat("dark")
		for i = 0, 1 do
			for j = 0, 1 do
				M:box(V(2.0 + i * 1.75, 3.35 + j * 1.05, 9.24 + j * 0.27), V(1.35, 0.85, 0.1))
			end
		end
		for i = 0, 3 do
			M:box(V(5.02, 3.3, 10.5 + i * 2.3), V(0.06, 0.9, 1.5))
		end
	end)
	ciws(M, 2.82, -9.6)
	M.current = "hull"
	M:mark("atgm", V(2.0, 4.6, 8.0), V(0, 0.08, -1))
	M:mark("exhaust", V(3, 0.5, L + 0.05), V(0, 0.15, 1))
	M:mark("wakeR", V(4.85, 0.05, L), V(0, 0, 1))
	M:mark("wakeL", V(-4.85, 0.05, L), V(0, 0, 1))
	M:mark("bowR", V(5.4, 0.1, -9), V(0.8, 0.5, 0))
	M:mark("bowL", V(-5.4, 0.1, -9), V(-0.8, 0.5, 0))
	lights(M, 3.4, top - 0.5, -2.2)
	M:mark("eye", V(0, roof + 0.6, -2.0))
	return M
end

return G
