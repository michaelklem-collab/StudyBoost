--!nonstrict
-- Armour and vehicles of the United States, Germany, China and the Soviet Union.
-- Same conventions as Ground: metres, z=0 hull centre, y=0 the ground, -z is forward.
local Mesh = require(script.Parent.Parent.Geometry.Mesh)
local Parts = require(script.Parent.Parts)
local K = require(script.Parent.Ground).kit
local V = Mesh.V
local G = {}

-- ------------------------------------------------------------------ tanks
-- o = {len, inner, w, deck, bow = {nose y, lower y}, glacis (length), run = track layout,
--      skirt = {n, y, h, thick, era}, bins, exhaust = "rear"|"left", drums}
local function hull(M, o)
	local L, W = o.len / 2, o.inner
	local ny, ly, deck = o.bow[1], o.bow[2], o.deck
	local bottom = o.belly or 0.46
	M:mat("body"):prism({ { -L, ny }, { -L + (ny - bottom) * 0.9, bottom }, { L - 0.45, bottom }, { L, ly }, { L - 0.06, deck - 0.04 }, { -L + o.glacis, deck } }, "x", -W, W)
	M:mirror(function()
		local f = o.fender or 1.05
		M:mat("body"):prism({ { -L + 0.3, f }, { L - 0.12, f }, { L - 0.12, deck - 0.1 }, { -L + o.glacis - 0.1, deck - 0.05 } }, "x", W - 0.02, o.w)
		M:box(V((W + o.w) / 2, f - 0.02, -L + 0.12), V(o.w - W, 0.05, 0.5))
		if o.skirt then
			local s = o.skirt
			local z0, z1 = -L + 0.45, L - 0.35
			local step = (z1 - z0) / s.n
			for i = 1, s.n do
				M:box(V(o.w + 0.03, s.y, z0 + (i - 0.5) * step), V(if i <= (s.heavy or 0) then s.thick * 1.8 else s.thick, s.h, step - 0.03), { 0.8, 1 })
			end
		elseif o.bins and M.detail > 0.6 then
			for i = 0, 3 do
				M:box(V((W + o.w) / 2 + 0.05, f + 0.17, -L * 0.42 + i * o.len * 0.2), V(o.w - W - 0.12, 0.26, o.len * 0.17))
			end
		end
		K.headlight(M, V(W * 0.76, ny + (deck - ny) * 0.55 + 0.1, -L + o.glacis * 0.5), 0.1)
		M:mat("lampRed"):box(V(o.w - 0.2, f + 0.12, L - 0.1), V(0.12, 0.07, 0.03))
		M:mat("steel"):cyl(V(W * 0.65, ny - 0.18, -L + 0.2), V(W * 0.65, ny - 0.18, -L - 0.08), 0.06, 0.06, 8)
	end)
	M:mat("dark")
	for i = 0, 6 do
		M:box(V(0, deck - 0.03, L - 0.35 - i * 0.2), V(W * 1.7, 0.03, 0.1))
	end
	K.hatch(M, V(o.driver or 0, deck, -L + o.glacis + 0.35), 0.3, 2)
	if o.exhaust == "rear" then
		M:mat("dark"):box(V(0, deck - 0.3, L + 0.01), V(W * 1.7, 0.34, 0.06))
		M:mat("metal")
		for i = 0, 7 do
			M:box(V(W * (-0.77 + i * 0.22), deck - 0.3, L + 0.05), V(0.04, 0.32, 0.03))
		end
		M:mark("exhaust", V(W * 0.5, deck - 0.3, L + 0.15), V(0, 0.15, 1))
	else
		M:mat("dark"):box(V(-o.w - 0.02, deck - 0.22, L - 1.3), V(0.1, 0.16, 0.55))
		M:mark("exhaust", V(-o.w - 0.1, deck - 0.22, L - 1.3), V(-1, 0.2, 0.3))
	end
	if o.drums then
		M:mirror(function()
			M:mat("body"):cyl(V(0.12, deck - 0.05, L + 0.32), V(0.95, deck - 0.05, L + 0.32), 0.27, 0.27, 18)
		end)
		M:mat("wood"):cyl(V(-1.2, deck - 0.5, L + 0.14), V(1.2, deck - 0.5, L + 0.14), 0.12, 0.12, 10)
	end
	K.tracks(M, o.run)
end

local function sight(M, p, w)
	M:mat("body"):box(p, V(w + 0.12, 0.28, 0.42), { 0.95, 0.95 })
	M:mat("lens"):box(p + V(0, 0.01, -0.215), V(w, 0.17, 0.02))
end
local function aerial(M, x, y, z, h)
	M:mat("steel"):cyl(V(x, y, z), V(x * 1.04, y + (h or 1.6), z + 0.2), 0.014, 0.008, 5)
end
-- plan-view plates stacked into a turret: {y, scale, dz}
local function slabs(M, outline, levels, z)
	local rings = {}
	for i, l in levels do
		local r = {}
		for j, p in outline do
			r[j] = V(p[1] * l[2], l[1], z + p[2] * (l[3] or l[2]) + (l[4] or 0))
		end
		rings[i] = r
	end
	M:mat("body"):loft(rings)
end
local function mirrored(right) -- right half of an outline, front to back
	local out = {}
	for i = #right, 1, -1 do
		table.insert(out, { -right[i][1], right[i][2] })
	end
	for _, p in right do
		table.insert(out, p)
	end
	return out
end
local function dome(M, y, z, r, h, front)
	M:mat("body"):lathe(V(0, y, z), V(0, 1, 0), { { -0.06, r * 0.86 }, { 0.03, r }, { h * 0.35, r * 0.97 }, { h * 0.65, r * 0.82 }, { h * 0.88, r * 0.52 }, { h, r * 0.2 }, { h + 0.01, 0.01 } }, 28)
	if front then
		M:ball(V(0, y + h * 0.42, z - r * 0.62), r * 0.62, h * 0.4, r * 0.5, 16)
	end
end

G["T-34-85"] = function(detail)
	local M = K.new(detail)
	local L = 3.0
	-- one sloped box: the famous angled plate all round
	M:mat("body"):prism({ { -L, 0.95 }, { -L + 0.5, 0.42 }, { L - 0.4, 0.42 }, { L, 0.9 }, { L - 0.55, 1.62 }, { -L + 1.25, 1.62 } }, "x", -0.88, 0.88)
	M:mirror(function()
		local rings = {}
		for i, z in { -L + 0.62, -L + 1.25, L - 0.55, L - 0.15 } do
			local top = if i == 1 or i == 4 then 1.18 else 1.62
			rings[i] = { V(0.86, 1.02, z), V(1.5, 1.02, z), V(if top > 1.5 then 1.08 else 1.38, top, z), V(0.86, top, z) }
		end
		M:mat("body"):loft(rings)
		M:box(V(1.18, 0.98, 0), V(0.62, 0.04, 5.9)) -- mudguards
		M:cyl(V(1.38, 1.26, 0.9), V(1.38, 1.26, 1.9), 0.17, 0.17, 14)
		M:mat("dark"):cyl(V(0.42, 1.28, L - 0.22), V(0.42, 1.24, L + 0.12), 0.1, 0.1, 12)
	end)
	M:mark("exhaust", V(0.42, 1.26, L + 0.18), V(0, 0.1, 1))
	K.hatch(M, V(-0.42, 1.4, -L + 0.95), 0.27, 0)
	K.headlight(M, V(-0.95, 1.36, -L + 0.75), 0.1)
	M:mat("body"):ball(V(0.42, 1.36, -L + 0.86), 0.17, 0.17, 0.17, 12)
	M:mat("gunmetal"):cyl(V(0.42, 1.36, -L + 0.8), V(0.42, 1.38, -L + 0.35), 0.025, 0.02, 8)
	K.tracks(M, { x = 1.2, w = 0.5, r = 0.4, wheels = { -1.95, -1.05, -0.12, 0.8, 1.7 }, idler = { -2.62, 0.66, 0.28 }, sprocket = { 2.55, 0.68, 0.3 }, rollers = {}, rollerY = 0.8 })
	local tz = -0.55
	local trun = V(0, 2.02, tz - 0.95)
	K.turretNode(M, V(0, 1.62, tz), trun)
	slabs(M, mirrored({ { 0.5, -1.15 }, { 0.92, -0.45 }, { 0.98, 0.5 }, { 0.62, 1.25 } }), { { 1.62, 0.94 }, { 1.84, 1.02 }, { 2.3, 0.82 }, { 2.36, 0.72 } }, tz)
	M:mat("body"):cyl(V(-0.38, 2.34, tz + 0.2), V(-0.38, 2.56, tz + 0.2), 0.32, 0.3, 18)
	K.hatch(M, V(-0.38, 2.55, tz + 0.2), 0.28, 4)
	K.hatch(M, V(0.36, 2.35, tz + 0.1), 0.26, 0)
	M:mirror(function()
		M:mat("body"):cyl(V(0.24, 2.3, tz + 0.75), V(0.24, 2.46, tz + 0.75), 0.14, 0.12, 12)
	end)
	aerial(M, -0.8, 2.0, tz + 0.6)
	M.current = "gun"
	M:mat("body"):box(trun, V(0.6, 0.5, 0.5), { 0.8, 0.8 })
	Parts.gunBarrel(M, trun + V(0, 0, -0.2), trun + V(0, 0, -3.7), 0.075, { mat = "body" })
	M:mark("muzzle", trun + V(0, 0, -3.7))
	M:mark("coax", trun + V(0.2, 0.05, -0.4))
	M:mark("sight", trun + V(-0.45, 0.3, -0.2))
	M.current = "turret"
	M:mark("eye", V(-0.38, 2.75, tz + 0.3))
	return M
end

-- T-54/55 family: low hull, five wheels with a gap behind the first, dome turret
local function t55(detail, id)
	local M = K.new(detail)
	local t62 = id == "T-62"
	hull(M, {
		len = if t62 then 6.5 else 6.2, inner = 0.92, w = 1.62, deck = 1.42, bow = { 0.92, 0.85 }, glacis = 1.45, bins = true, drums = true, driver = -0.45, exhaust = "left",
		run = { x = 1.32, w = 0.56, r = 0.405, wheels = if t62 then { -2.05, -1.18, -0.3, 0.78, 1.92 } else { -2.05, -0.92, -0.05, 0.82, 1.7 }, idler = { -2.72, 0.74, 0.3 }, sprocket = { if t62 then 2.78 else 2.62, 0.72, 0.32 }, rollers = {}, rollerY = 0.82 },
	})
	local tz = if t62 then -0.35 else -0.45
	local trun = V(0, 1.84, tz - 0.98)
	K.turretNode(M, V(0, 1.42, tz), trun)
	dome(M, 1.42, tz, if t62 then 1.2 else 1.12, 0.78, true)
	K.hatch(M, V(-0.42, 2.12, tz + 0.18), 0.3, 4)
	K.hatch(M, V(0.42, 2.1, tz + 0.22), 0.27, 0)
	if id == "Type59" then
		M:mat("lens"):cyl(V(0.62, 2.0, tz - 0.9), V(0.62, 2.0, tz - 0.94), 0.17, 0.17, 16)
	end
	M:mat("dark"):cyl(V(0.62, 2.02, tz - 0.62), V(0.62, 2.0, tz - 0.9), 0.19, 0.2, 16) -- infrared searchlight
	K.mg(M, V(0.42, 2.44, tz + 0.1), 1.3)
	M:mirror(function()
		M:mat("steel"):cyl(V(0.98, 1.62, tz + 0.2), V(1.0, 1.95, tz + 0.75), 0.02, 0.02, 6) -- grab rails for riders
	end)
	aerial(M, -0.75, 1.9, tz + 0.7)
	K.mainGun(M, trun, if t62 then 5.3 else 4.7, { r = if t62 then 0.08 else 0.075, evac = if t62 then 0.62 else 0.93 })
	M:mark("eye", V(-0.42, 2.55, tz + 0.3))
	return M
end
for _, id in { "T-55A", "T-62", "Type59" } do
	G[id] = function(d)
		return t55(d, id)
	end
end

G["M60A3"] = function(detail)
	local M = K.new(detail)
	hull(M, {
		len = 6.95, inner = 0.98, w = 1.78, deck = 1.62, bow = { 1.0, 0.95 }, glacis = 1.9, bins = true, exhaust = "rear", fender = 1.2, belly = 0.5,
		run = { x = 1.42, w = 0.68, r = 0.34, wheels = { -2.25, -1.4, -0.55, 0.3, 1.15, 2.0 }, idler = { -2.95, 0.82, 0.32 }, sprocket = { 2.88, 0.84, 0.32 }, rollers = { -1.5, 0.1, 1.7 }, rollerY = 1.0 },
	})
	local tz = -0.3
	local trun = V(0, 2.12, tz - 1.35)
	K.turretNode(M, V(0, 1.62, tz), trun)
	-- long needle nose and wide bustle
	slabs(M, mirrored({ { 0.36, -1.85 }, { 1.05, -0.55 }, { 1.28, 0.35 }, { 1.12, 1.35 }, { 0.8, 1.75 } }), { { 1.64, 0.86, 0.9 }, { 1.86, 1 }, { 2.22, 0.92 }, { 2.52, 0.66, 0.72 }, { 2.56, 0.5, 0.55 } }, tz)
	M:mat("body"):cyl(V(0.45, 2.45, tz + 0.3), V(0.45, 2.92, tz + 0.3), 0.42, 0.32, 18) -- commander's cupola with its own gun
	K.hatch(M, V(0.45, 2.92, tz + 0.3), 0.28, 4)
	M:mat("gunmetal"):cyl(V(0.45, 2.74, tz), V(0.45, 2.74, tz - 0.85), 0.032, 0.028, 8)
	K.hatch(M, V(-0.45, 2.52, tz + 0.35), 0.27, 0)
	M:mat("metal")
	for i = 0, 5 do -- bustle rack
		M:box(V(0, 1.95 + (i % 3) * 0.16, tz + 1.95), V(1.7, 0.03, 0.03))
	end
	M:mirror(function()
		M:mat("steel"):cyl(V(0.85, 1.95, tz + 1.3), V(0.85, 1.95, tz + 1.96), 0.02, 0.02, 6)
		K.smoke(M, V(1.15, 2.1, tz - 0.4), 1, 4)
	end)
	M:mat("dark"):box(V(0, 2.62, tz - 1.0), V(0.5, 0.42, 0.34)) -- gun-top searchlight
	M:mat("lamp"):box(V(0, 2.62, tz - 1.18), V(0.42, 0.34, 0.02))
	aerial(M, -0.95, 2.3, tz + 1.1)
	K.mainGun(M, trun, 4.4, { r = 0.075, evac = 0.6 })
	M:mark("eye", V(0.45, 3.15, tz + 0.4))
	return M
end

G["Leopard1"] = function(detail)
	local M = K.new(detail)
	hull(M, {
		len = 6.95, inner = 0.96, w = 1.62, deck = 1.56, bow = { 1.0, 0.95 }, glacis = 1.75, exhaust = "rear", driver = 0.42, fender = 1.12,
		skirt = { n = 8, y = 1.0, h = 0.34, thick = 0.03 },
		run = { x = 1.34, w = 0.55, r = 0.33, wheels = { -2.45, -1.72, -0.98, -0.25, 0.5, 1.25, 2.0 }, idler = { -3.05, 0.78, 0.28 }, sprocket = { 2.9, 0.78, 0.31 }, rollers = { -1.6, 0, 1.6 }, rollerY = 0.94 },
	})
	local tz = -0.15
	local trun = V(0, 2.02, tz - 1.15)
	K.turretNode(M, V(0, 1.56, tz), trun)
	slabs(M, mirrored({ { 0.5, -1.35 }, { 1.0, -0.75 }, { 1.24, 0.1 }, { 1.12, 1.0 }, { 0.7, 1.5 } }), { { 1.56, 0.84 }, { 1.72, 1 }, { 2.1, 0.96 }, { 2.34, 0.78 }, { 2.38, 0.68 } }, tz)
	M:mat("body"):box(V(0, 2.0, tz + 1.75), V(1.3, 0.45, 0.6), { 0.9, 0.9 })
	M:mirror(function()
		M:cyl(V(0.95, 2.14, tz - 0.72), V(1.2, 2.14, tz - 0.72), 0.13, 0.13, 12) -- rangefinder ears
		K.smoke(M, V(1.18, 1.95, tz + 0.1), 1, 4)
	end)
	sight(M, V(0.5, 2.5, tz - 0.15), 0.24)
	K.hatch(M, V(0.5, 2.36, tz + 0.42), 0.3, 4)
	K.hatch(M, V(-0.5, 2.36, tz + 0.35), 0.28, 0)
	K.mg(M, V(-0.5, 2.68, tz + 0.2), 1.0)
	M:mat("dark"):box(V(-0.3, 2.36, tz - 1.12), V(0.42, 0.38, 0.3))
	M:mat("lamp"):box(V(-0.3, 2.36, tz - 1.28), V(0.34, 0.3, 0.02))
	aerial(M, -0.85, 2.1, tz + 1.2)
	K.mainGun(M, trun, 4.9, { r = 0.074, evac = 0.55 })
	M:mark("eye", V(0.5, 2.75, tz + 0.5))
	return M
end

G["Leopard2"] = function(detail)
	local M = K.new(detail)
	hull(M, {
		len = 7.7, inner = 1.0, w = 1.78, deck = 1.68, bow = { 1.08, 1.0 }, glacis = 2.2, exhaust = "rear", driver = 0.5, fender = 1.15,
		skirt = { n = 7, y = 1.08, h = 0.62, thick = 0.06, heavy = 3 },
		run = { x = 1.44, w = 0.63, r = 0.35, wheels = { -2.75, -1.95, -1.15, -0.35, 0.45, 1.25, 2.1 }, idler = { -3.35, 0.82, 0.3 }, sprocket = { 3.25, 0.82, 0.33 }, rollers = { -1.9, -0.4, 1.4 }, rollerY = 1.02 },
	})
	local tz = -0.1
	local trun = V(0, 2.1, tz - 1.35)
	K.turretNode(M, V(0, 1.68, tz), trun)
	slabs(M, mirrored({ { 1.3, -1.35 }, { 1.38, 0.3 }, { 1.32, 2.3 } }), { { 1.7, 0.96 }, { 1.78, 1 }, { 2.38, 0.97 }, { 2.46, 0.92 } }, tz)
	M:mirror(function()
		-- hollow arrowhead armour beside the gun
		M:mat("body"):loft({ { V(0.34, 1.76, tz - 1.3), V(1.36, 1.76, tz - 1.3), V(1.36, 2.42, tz - 1.3), V(0.34, 2.42, tz - 1.3) }, { V(0.3, 2.02, tz - 2.35), V(1.2, 2.02, tz - 1.75), V(1.2, 2.08, tz - 1.75), V(0.3, 2.08, tz - 2.35) } })
		M:box(V(1.46, 2.08, tz - 0.55), V(0.16, 0.56, 1.7), { 0.6, 0.96 })
		M:box(V(1.42, 2.04, tz + 1.35), V(0.12, 0.46, 1.6), { 0.8, 0.96 })
		K.smoke(M, V(1.3, 2.3, tz + 0.55), 1, 4)
		M:mat("metal")
		for i = 0, 3 do
			M:box(V(0.62, 1.86 + i * 0.15, tz + 2.42), V(1.2, 0.03, 0.03))
		end
	end)
	sight(M, V(0.52, 2.62, tz - 0.55), 0.26)
	M:mat("body"):cyl(V(0.4, 2.44, tz + 0.75), V(0.4, 2.78, tz + 0.75), 0.18, 0.17, 14)
	M:box(V(0.4, 2.92, tz + 0.75), V(0.36, 0.32, 0.38))
	M:mat("lens"):box(V(0.4, 2.94, tz + 0.55), V(0.26, 0.2, 0.02))
	K.hatch(M, V(0.52, 2.46, tz + 0.2), 0.3, 5)
	K.hatch(M, V(-0.52, 2.46, tz + 0.25), 0.28, 0)
	K.mg(M, V(-0.52, 2.78, tz + 0.1), 1.05)
	aerial(M, -1.0, 2.4, tz + 1.9)
	aerial(M, 1.0, 2.4, tz + 1.9)
	K.mainGun(M, trun, 6.0, { r = 0.088, evac = 0.45 })
	M:mark("eye", V(0.52, 2.95, tz + 0.35))
	return M
end

G["M1A2"] = function(detail)
	local M = K.new(detail)
	hull(M, {
		len = 7.9, inner = 1.0, w = 1.78, deck = 1.56, bow = { 1.12, 1.0 }, glacis = 2.5, exhaust = "rear", fender = 1.12,
		skirt = { n = 7, y = 1.02, h = 0.7, thick = 0.05, heavy = 4 },
		run = { x = 1.44, w = 0.63, r = 0.32, wheels = { -2.75, -1.92, -1.12, -0.32, 0.48, 1.28, 2.1 }, idler = { -3.4, 0.78, 0.31 }, sprocket = { 3.3, 0.78, 0.33 }, rollers = { -1.6, 0.9 }, rollerY = 0.96 },
	})
	local tz = -0.05
	local trun = V(0, 1.98, tz - 1.55)
	K.turretNode(M, V(0, 1.56, tz), trun)
	-- wide, flat, sharply raked
	slabs(M, mirrored({ { 0.55, -1.75 }, { 1.62, -1.0 }, { 1.72, 0.7 }, { 1.45, 2.35 } }), { { 1.6, 0.93, 0.95 }, { 1.68, 1 }, { 2.28, 0.86, 0.94 }, { 2.38, 0.8, 0.88 } }, tz)
	M:mirror(function()
		M:mat("body"):box(V(1.52, 1.98, tz + 1.35), V(0.32, 0.42, 1.5), { 0.8, 0.95 })
		K.smoke(M, V(1.5, 2.1, tz - 0.55), 1, 5)
		M:mat("metal")
		for i = 0, 3 do
			M:box(V(0.7, 1.75 + i * 0.16, tz + 2.75), V(1.4, 0.03, 0.03))
		end
		M:cyl(V(1.35, 1.75, tz + 2.2), V(1.35, 1.75, tz + 2.76), 0.02, 0.02, 6)
	end)
	sight(M, V(0.62, 2.5, tz - 0.6), 0.3)
	M:mat("body"):cyl(V(-0.6, 2.36, tz - 0.4), V(-0.6, 2.66, tz - 0.4), 0.17, 0.16, 14):box(V(-0.6, 2.8, tz - 0.4), V(0.34, 0.3, 0.36))
	M:mat("lens"):box(V(-0.6, 2.82, tz - 0.59), V(0.24, 0.18, 0.02))
	K.hatch(M, V(0.55, 2.38, tz + 0.35), 0.32, 5)
	K.hatch(M, V(-0.55, 2.38, tz + 0.45), 0.3, 0)
	K.mg(M, V(0.55, 2.78, tz + 0.1), 1.35)
	K.mg(M, V(-0.55, 2.68, tz + 0.35), 0.95)
	M:mat("body"):cyl(V(0, 2.36, tz + 1.9), V(0, 2.62, tz + 1.9), 0.06, 0.06, 8)
	aerial(M, -1.1, 2.3, tz + 2.0)
	aerial(M, 1.1, 2.3, tz + 2.0)
	K.mainGun(M, trun, 5.1, { r = 0.088, evac = 0.5 })
	M:mark("eye", V(0.55, 2.95, tz + 0.5))
	return M
end

G["ZTZ-99A"] = function(detail)
	local M = K.new(detail)
	hull(M, {
		len = 7.4, inner = 0.98, w = 1.74, deck = 1.56, bow = { 1.02, 0.95 }, glacis = 2.1, exhaust = "left", fender = 1.1,
		skirt = { n = 7, y = 1.0, h = 0.6, thick = 0.05, heavy = 3 },
		run = { x = 1.42, w = 0.6, r = 0.35, wheels = { -2.5, -1.6, -0.7, 0.2, 1.1, 2.05 }, idler = { -3.2, 0.78, 0.3 }, sprocket = { 3.12, 0.78, 0.33 }, rollers = { -1.6, 0, 1.6 }, rollerY = 0.96 },
	})
	K.era(M, V(0, 1.38, -2.62), { 15, 0, 0 }, 6, 3, 0.3, 0.36, 0.08)
	local tz = -0.15
	local trun = V(0, 1.98, tz - 1.2)
	K.turretNode(M, V(0, 1.56, tz), trun)
	slabs(M, mirrored({ { 0.7, -1.3 }, { 1.32, -0.7 }, { 1.36, 0.9 }, { 1.1, 2.0 } }), { { 1.58, 0.95 }, { 1.66, 1 }, { 2.18, 0.96 }, { 2.28, 0.86 } }, tz)
	M:mirror(function()
		M:mat("body"):loft({ { V(0.3, 1.64, tz - 1.15), V(1.36, 1.64, tz - 0.62), V(1.36, 2.24, tz - 0.62), V(0.3, 2.24, tz - 1.15) }, { V(0.34, 1.9, tz - 2.15), V(1.42, 1.9, tz - 1.25), V(1.42, 1.98, tz - 1.25), V(0.34, 1.98, tz - 2.15) } })
		for i = 0, 3 do
			M:box(V(1.44, 1.92, tz - 0.2 + i * 0.5), V(0.16, 0.5, 0.46), { 0.8, 0.95 })
		end
		K.smoke(M, V(1.15, 2.2, tz + 0.7), 1, 5)
		M:mat("metal")
		for i = 0, 4 do
			M:box(V(0.6, 1.66 + i * 0.13, tz + 2.35), V(1.2, 0.03, 0.03))
		end
	end)
	sight(M, V(0.55, 2.42, tz - 0.5), 0.26)
	M:mat("body"):cyl(V(-0.55, 2.26, tz + 0.05), V(-0.55, 2.52, tz + 0.05), 0.2, 0.19, 14):box(V(-0.55, 2.68, tz + 0.05), V(0.38, 0.34, 0.4))
	M:mat("lens"):box(V(-0.55, 2.7, tz - 0.16), V(0.28, 0.2, 0.02))
	M:mat("dark"):box(V(0.1, 2.42, tz + 0.75), V(0.34, 0.26, 0.4)) -- laser warning and dazzler head
	M:mat("lens"):box(V(0.1, 2.43, tz + 0.54), V(0.24, 0.16, 0.02))
	K.hatch(M, V(0.55, 2.28, tz + 0.3), 0.3, 4)
	K.mg(M, V(0.55, 2.62, tz + 0.15), 1.3)
	aerial(M, -0.95, 2.2, tz + 1.5)
	K.mainGun(M, trun, 5.6, { r = 0.086, evac = 0.52 })
	M:mark("eye", V(0.55, 2.85, tz + 0.4))
	return M
end

-- ------------------------------------------------------------------ tracked carriers
G["BMP-1"] = function(detail)
	local M = K.new(detail)
	local L = 3.35
	K.ifvHull(M, {
		len = 6.7, inner = 1.0, w = 1.45, profile = { { -L, 1.12 }, { -L + 0.95, 0.42 }, { L - 0.3, 0.42 }, { L, 0.85 }, { L - 0.06, 1.58 }, { -L + 2.05, 1.54 } },
		sponson = { { -L + 0.12, 1.08 }, { L - 0.08, 1.04 }, { L - 0.12, 1.56 }, { -L + 2.0, 1.52 } }, skirtY = 0.94, skirtH = 0.22, skirtL = 6.0, lampY = 1.36, lampZ = -L + 0.72, ports = 4, portY = 1.3, portZ = 0.45,
	})
	M:mat("body"):at(V(0, 1.35, -L + 1.0), { 12.3, 0, 0 }, function()
		for i = 0, 6 do
			M:box(V(0, 0.03, -0.75 + i * 0.24), V(1.85, 0.05, 0.05))
		end
	end)
	M:mirror(function()
		M:mat("body"):box(V(0.5, 1.12, L + 0.05), V(0.84, 0.82, 0.2), { 0.94, 0.8 })
		K.hatch(M, V(0.5, 1.56, 1.55), 0.28, 0)
		K.hatch(M, V(0.5, 1.56, 2.3), 0.28, 0)
	end)
	K.hatch(M, V(-0.55, 1.54, -1.05), 0.27, 3)
	M:mark("exhaust", V(1.3, 1.6, -0.5), V(0.4, 1, 0))
	K.tracks(M, { x = 1.24, w = 0.32, r = 0.3, wheels = { -2.1, -1.32, -0.55, 0.25, 1.05, 1.95 }, idler = { 2.75, 0.66, 0.25 }, sprocket = { -2.78, 0.7, 0.27 }, sprocketFront = true, rollers = { -1.4, 0, 1.4 }, rollerY = 0.8 })
	local tz = 0.15
	local trun = V(0, 1.86, tz - 0.55)
	K.turretNode(M, V(0, 1.56, tz), trun)
	M:mat("body"):lathe(V(0, 1.54, tz), V(0, 1, 0), { { 0, 0.82 }, { 0.1, 0.84 }, { 0.46, 0.44 }, { 0.5, 0.34 }, { 0.505, 0.01 } }, 24)
	K.hatch(M, V(-0.1, 2.02, tz + 0.12), 0.26, 3)
	M:mat("dark"):cyl(V(0.42, 1.96, tz - 0.3), V(0.42, 1.95, tz - 0.5), 0.12, 0.13, 12)
	M.current = "gun"
	M:mat("body"):box(trun, V(0.36, 0.34, 0.5))
	Parts.gunBarrel(M, trun + V(0, 0, -0.2), trun + V(0, 0, -2.1), 0.07, { mat = "gunmetal" })
	M:mat("bomb"):cyl(trun + V(0, 0.24, -1.35), trun + V(0, 0.24, -0.45), 0.075, 0.075, 12) -- Malyutka on its rail
	M:mark("muzzle", trun + V(0, 0, -2.1))
	M:mark("atgm", trun + V(0, 0.26, -1.4))
	M:mark("coax", trun + V(0.18, 0, -0.5))
	M:mark("sight", trun + V(-0.3, 0.32, -0.1))
	M.current = "turret"
	M:mark("eye", V(-0.1, 2.35, tz + 0.2))
	return M
end

G["ZBD-04A"] = function(detail)
	local M = K.new(detail)
	local L = 3.6
	K.ifvHull(M, {
		len = 7.2, inner = 1.0, w = 1.6, profile = { { -L, 1.2 }, { -L + 0.85, 0.46 }, { L - 0.35, 0.46 }, { L, 0.9 }, { L - 0.02, 1.76 }, { -L + 2.1, 1.7 } },
		sponson = { { -L + 0.1, 1.18 }, { L - 0.02, 1.06 }, { L - 0.05, 1.74 }, { -L + 2.0, 1.68 } }, skirtY = 0.94, skirtH = 0.42, skirtL = 6.4, lampY = 1.48, lampZ = -L + 0.8, ports = 2, portY = 1.5, portZ = 1.1,
	})
	M:mirror(function()
		M:mat("body")
		for i = 0, 6 do -- add-on side armour
			M:box(V(1.68, 1.4, -2.0 + i * 0.86), V(0.1, 0.46, 0.8), { 0.8, 0.96 })
		end
		K.hatch(M, V(0.6, 1.72, 2.2), 0.3, 0)
	end)
	K.hatch(M, V(-0.62, 1.7, -1.4), 0.27, 3)
	M:mark("exhaust", V(1.6, 1.5, -1.2), V(1, 0.4, 0))
	K.tracks(M, { x = 1.34, w = 0.38, r = 0.31, wheels = { -2.2, -1.38, -0.55, 0.28, 1.1, 1.95 }, idler = { 2.88, 0.74, 0.26 }, sprocket = { -2.95, 0.76, 0.28 }, sprocketFront = true, rollers = { -1.4, 0, 1.4 }, rollerY = 0.86 })
	K.bakhcha(M, 1.74, 0.2)
	return M
end

G["Marder"] = function(detail)
	local M = K.new(detail)
	local L = 3.4
	K.ifvHull(M, {
		len = 6.8, inner = 1.0, w = 1.62, profile = { { -L, 1.18 }, { -L + 0.8, 0.46 }, { L - 0.3, 0.46 }, { L, 0.9 }, { L - 0.1, 1.86 }, { -L + 2.3, 1.82 } },
		sponson = { { -L + 0.2, 1.16 }, { L - 0.05, 1.08 }, { L - 0.12, 1.84 }, { -L + 2.2, 1.8 } }, skirtY = 1.0, skirtH = 0.4, skirtL = 6.2, lampY = 1.42, lampZ = -L + 0.8, ports = 2, portY = 1.5, portZ = 1.0,
	})
	M:mat("body"):box(V(0, 1.86, 2.0), V(1.9, 0.08, 2.2))
	M:mirror(function()
		K.hatch(M, V(0.6, 1.88, 2.3), 0.28, 0)
		M:mat("body")
		for i = 0, 4 do
			M:box(V(1.68, 1.45, -1.6 + i * 0.95), V(0.1, 0.5, 0.88), { 0.8, 0.96 })
		end
	end)
	K.hatch(M, V(-0.6, 1.82, -0.95), 0.28, 3)
	M:mark("exhaust", V(-1.62, 1.62, -0.6), V(-1, 0.3, 0.2))
	K.tracks(M, { x = 1.36, w = 0.45, r = 0.31, wheels = { -2.15, -1.35, -0.55, 0.25, 1.05, 1.9 }, idler = { 2.8, 0.74, 0.27 }, sprocket = { -2.85, 0.76, 0.28 }, sprocketFront = true, rollers = { -1.4, 0, 1.4 }, rollerY = 0.88 })
	local tz = -0.1
	local trun = V(0, 2.56, tz - 0.25)
	K.turretNode(M, V(0, 1.84, tz), trun)
	slabs(M, mirrored({ { 0.55, -0.95 }, { 0.95, -0.3 }, { 0.95, 0.65 }, { 0.6, 1.05 } }), { { 1.84, 0.95 }, { 1.92, 1 }, { 2.22, 0.88 }, { 2.28, 0.8 } }, tz)
	K.hatch(M, V(0.42, 2.28, tz + 0.3), 0.28, 4)
	K.hatch(M, V(-0.42, 2.28, tz + 0.3), 0.26, 2)
	sight(M, V(0.42, 2.42, tz - 0.35), 0.22)
	M:mat("body"):box(V(0, 2.36, tz + 0.1), V(0.3, 0.3, 0.9))
	M:mat("bomb"):cyl(V(0.78, 2.62, tz - 0.4), V(0.78, 2.62, tz + 0.75), 0.075, 0.075, 12) -- MILAN tube
	M:mat("steel"):cyl(V(0.78, 2.25, tz + 0.1), V(0.78, 2.58, tz + 0.1), 0.04, 0.04, 8)
	M:mark("atgm", V(0.78, 2.62, tz - 0.5))
	M:mirror(function()
		K.smoke(M, V(0.9, 2.1, tz - 0.1), 1, 3)
	end)
	K.autocannon(M, trun, 2.3, {})
	M:mark("eye", V(0.42, 2.72, tz + 0.4))
	return M
end

G["Puma"] = function(detail)
	local M = K.new(detail)
	local L = 3.75
	K.ifvHull(M, {
		len = 7.5, inner = 1.05, w = 1.72, profile = { { -L, 1.25 }, { -L + 0.85, 0.5 }, { L - 0.35, 0.5 }, { L, 0.95 }, { L - 0.05, 2.0 }, { -L + 2.4, 1.94 } },
		sponson = { { -L + 0.15, 1.24 }, { L - 0.05, 1.1 }, { L - 0.08, 1.98 }, { -L + 2.3, 1.92 } }, skirtY = 0.98, skirtH = 0.5, skirtL = 6.9, lampY = 1.56, lampZ = -L + 0.85,
	})
	M:mirror(function()
		M:mat("body")
		for i = 0, 6 do
			M:box(V(1.82, 1.48, -2.35 + i * 0.86), V(0.18, 0.74, 0.8), { 0.7, 0.96 })
		end
		K.hatch(M, V(0.75, 1.98, 2.5), 0.3, 0)
	end)
	K.hatch(M, V(-0.65, 1.94, -1.2), 0.28, 3)
	K.hatch(M, V(0.7, 1.96, 0.2), 0.3, 5)
	M:mark("exhaust", V(1.85, 1.75, -0.9), V(1, 0.3, 0.2))
	K.tracks(M, { x = 1.42, w = 0.46, r = 0.33, wheels = { -2.35, -1.5, -0.65, 0.45, 1.3, 2.15 }, idler = { 3.0, 0.8, 0.28 }, sprocket = { -3.05, 0.82, 0.3 }, sprocketFront = true, rollers = { -1.6, 0, 1.6 }, rollerY = 0.95 })
	-- uncrewed turret, set to the left
	local tz, tx = -0.1, -0.35
	local trun = V(tx, 2.36, tz - 0.5)
	K.turretNode(M, V(tx, 1.96, tz), trun)
	local plan = {}
	for i, p in mirrored({ { 0.42, -1.0 }, { 0.86, -0.35 }, { 0.9, 0.7 }, { 0.6, 1.15 } }) do
		plan[i] = p
	end
	local rings = {}
	for i, l in { { 1.98, 0.9 }, { 2.1, 1 }, { 2.5, 0.8 }, { 2.62, 0.62 } } do
		rings[i] = {}
		for j, p in plan do
			rings[i][j] = V(tx + p[1] * l[2], l[1], tz + p[2] * l[2])
		end
	end
	M:mat("body"):loft(rings)
	M:cyl(V(tx, 2.6, tz + 0.35), V(tx, 2.86, tz + 0.35), 0.17, 0.16, 14):box(V(tx, 3.0, tz + 0.35), V(0.36, 0.32, 0.38))
	M:mat("lens"):box(V(tx, 3.02, tz + 0.15), V(0.26, 0.2, 0.02))
	sight(M, V(tx + 0.42, 2.66, tz - 0.25), 0.22)
	M:mat("body"):box(V(tx - 0.95, 2.4, tz + 0.05), V(0.32, 0.36, 1.3)) -- twin Spike launcher
	M:mat("dark"):cyl(V(tx - 0.95, 2.48, tz - 0.62), V(tx - 0.95, 2.48, tz - 0.58), 0.08, 0.08, 10):cyl(V(tx - 0.95, 2.31, tz - 0.62), V(tx - 0.95, 2.31, tz - 0.58), 0.08, 0.08, 10)
	M:mark("atgm", V(tx - 0.95, 2.48, tz - 0.7))
	K.smoke(M, V(tx + 0.8, 2.3, tz + 0.2), 1, 4)
	K.autocannon(M, trun, 3.0, {})
	M:mark("eye", V(tx, 3.2, tz + 0.45))
	return M
end

G["M2A2"] = function(detail)
	local M = K.new(detail)
	local L = 3.25
	K.ifvHull(M, {
		len = 6.5, inner = 1.05, w = 1.62, profile = { { -L, 1.3 }, { -L + 0.7, 0.5 }, { L - 0.3, 0.5 }, { L, 0.95 }, { L - 0.02, 2.0 }, { -L + 1.95, 1.96 } },
		sponson = { { -L + 0.15, 1.28 }, { L - 0.05, 1.1 }, { L - 0.05, 1.98 }, { -L + 1.9, 1.94 } }, skirtY = 1.0, skirtH = 0.52, skirtL = 6.0, lampY = 1.62, lampZ = -L + 0.75,
	})
	M:mirror(function()
		M:mat("body")
		for i = 0, 5 do -- bolted steel laminate
			M:box(V(1.7, 1.52, -1.75 + i * 0.82), V(0.12, 0.78, 0.78), { 0.85, 0.97 })
		end
	end)
	M:mat("body"):box(V(0, 1.5, L + 0.05), V(2.0, 1.25, 0.12)) -- ramp
	K.hatch(M, V(-0.65, 1.96, -1.05), 0.28, 3)
	M:mat("dark"):box(V(0.6, 1.98, -0.75), V(0.9, 0.04, 0.8))
	M:mark("exhaust", V(1.62, 1.8, -0.7), V(1, 0.4, 0))
	K.tracks(M, { x = 1.36, w = 0.53, r = 0.32, wheels = { -2.05, -1.3, -0.5, 0.35, 1.1, 1.85 }, idler = { 2.62, 0.78, 0.28 }, sprocket = { -2.72, 0.82, 0.29 }, sprocketFront = true, rollers = { -1.5, 0.1, 1.5 }, rollerY = 0.94 })
	local tz, tx = 0.15, 0.2
	local trun = V(tx, 2.34, tz - 0.7)
	K.turretNode(M, V(tx, 1.98, tz), trun)
	local rings = {}
	for i, l in { { 1.98, 0.95 }, { 2.08, 1 }, { 2.52, 0.86 }, { 2.6, 0.78 } } do
		rings[i] = {}
		for j, p in mirrored({ { 0.5, -1.0 }, { 0.98, -0.4 }, { 1.02, 0.7 }, { 0.7, 1.1 } }) do
			rings[i][j] = V(tx + p[1] * l[2], l[1], tz + p[2] * l[2])
		end
	end
	M:mat("body"):loft(rings)
	M:box(V(tx - 1.18, 2.42, tz + 0.05), V(0.36, 0.46, 1.4)) -- armoured TOW box
	M:mat("dark"):cyl(V(tx - 1.18, 2.53, tz - 0.67), V(tx - 1.18, 2.53, tz - 0.62), 0.09, 0.09, 12):cyl(V(tx - 1.18, 2.31, tz - 0.67), V(tx - 1.18, 2.31, tz - 0.62), 0.09, 0.09, 12)
	M:mark("atgm", V(tx - 1.18, 2.53, tz - 0.75))
	K.hatch(M, V(tx + 0.42, 2.6, tz + 0.2), 0.29, 4)
	K.hatch(M, V(tx - 0.4, 2.6, tz + 0.2), 0.27, 3)
	sight(M, V(tx - 0.4, 2.72, tz - 0.4), 0.26)
	K.smoke(M, V(tx + 0.85, 2.35, tz - 0.4), 1, 4)
	K.autocannon(M, trun, 2.6, {})
	M:mark("eye", V(tx + 0.42, 2.98, tz + 0.3))
	return M
end

-- ------------------------------------------------------------------ eight-wheelers
-- o = {len, w, sill, belt, roof, nose (length), axles, r, slab (vertical sides)}
local function boat(M, o)
	local L = o.len / 2
	local function sec(z, k, y0, y1, y2)
		return { V(-o.w * 0.56 * k, y0, z), V(o.w * 0.56 * k, y0, z), V(o.w * k, y1, z), V(o.w * (if o.slab then 0.94 else 0.76) * k, y2, z), V(-o.w * (if o.slab then 0.94 else 0.76) * k, y2, z), V(-o.w * k, y1, z) }
	end
	M:mat("body"):loft({ sec(-L, 0.72, o.belt - 0.34, o.belt - 0.12, o.belt), sec(-L + o.nose * 0.5, 0.96, o.sill, o.belt, o.belt + (o.roof - o.belt) * 0.5), sec(-L + o.nose, 1, o.sill, o.belt, o.roof), sec(L - 0.3, 1, o.sill, o.belt, o.roof), sec(L, 0.94, o.sill + 0.25, o.belt, o.roof - 0.12) })
	M:mirror(function(_, side)
		for i, z in o.axles do
			local c = V(o.w - 0.2, o.r, z)
			K.truckWheel(M, "wheel" .. side .. i, c, o.r, 0.36)
			M:mat("body"):box(V(o.w - 0.06, o.r * 2 + 0.12, z), V(0.3, 0.04, 1.1))
		end
		K.headlight(M, V(o.w * 0.6, o.belt + 0.05, -L + o.nose * 0.28), 0.09)
		M:mat("lampRed"):box(V(o.w * 0.7, o.belt + 0.1, L - 0.02), V(0.1, 0.08, 0.05))
	end)
	K.hatch(M, V(-0.5, o.roof, -L + o.nose + 0.3), 0.29, 3)
	M:mat("dark")
	for i = 0, 4 do
		M:box(V(0.5, o.roof + 0.01, -L + o.nose + 0.1 + i * 0.18), V(0.8, 0.03, 0.08))
	end
	M:mirror(function()
		K.hatch(M, V(0.55, o.roof, L - 1.0), 0.3, 0)
	end)
	M:mat("body"):box(V(0, (o.roof + o.sill) / 2 + 0.1, L + 0.02), V(o.w * 1.2, (o.roof - o.sill) * 0.72, 0.1))
	M:mark("exhaust", V(o.w * 0.96, o.roof - 0.25, -L + o.nose + 0.8), V(1, 0.4, 0.2))
end
-- remote weapon station with a heavy machine gun
local function station(M, x, y, z, len)
	local trun = V(x, y + 0.52, z - 0.12)
	K.turretNode(M, V(x, y, z), trun)
	M:mat("body"):cyl(V(x, y, z), V(x, y + 0.14, z), 0.36, 0.32, 18):box(V(x + 0.24, y + 0.38, z), V(0.1, 0.5, 0.4)):box(V(x - 0.24, y + 0.38, z), V(0.1, 0.5, 0.4))
	M:box(V(x - 0.42, y + 0.5, z - 0.05), V(0.24, 0.32, 0.4))
	M:mat("lens"):box(V(x - 0.42, y + 0.52, z - 0.26), V(0.16, 0.2, 0.02))
	M:mat("bomb"):box(V(x + 0.44, y + 0.42, z), V(0.26, 0.3, 0.4))
	M.current = "gun"
	M:mat("dark"):box(trun + V(0, 0, 0.05), V(0.18, 0.2, 0.7))
	Parts.gunBarrel(M, trun + V(0, 0.02, -0.3), trun + V(0, 0.02, -len), 0.026, { brake = 0.1 })
	M:mark("muzzle", trun + V(0, 0.02, -len))
	M:mark("coax", trun + V(0.1, 0, -0.4))
	M:mark("sight", trun + V(-0.42, 0.1, -0.2))
	M.current = "turret"
	M:mark("eye", V(x, y + 1.0, z + 0.3))
end

G["Stryker"] = function(detail)
	local M = K.new(detail)
	boat(M, { len = 7.0, w = 1.42, sill = 0.62, belt = 1.42, roof = 2.12, nose = 2.1, axles = { -2.45, -1.2, 0.5, 1.75 }, r = 0.54 })
	M:mirror(function()
		M:mat("metal") -- slat armour
		for i = 0, 5 do
			M:box(V(1.68, 1.0 + i * 0.17, 0.4), V(0.03, 0.03, 5.4))
		end
		for i = 0, 5 do
			M:box(V(1.68, 1.42, -2.2 + i * 1.05), V(0.04, 0.95, 0.04)):cyl(V(1.35, 1.6, -2.2 + i * 1.05), V(1.68, 1.6, -2.2 + i * 1.05), 0.018, 0.018, 5)
		end
		K.smoke(M, V(0.95, 2.15, -0.9), 1, 4)
	end)
	station(M, 0.2, 2.13, -0.35, 1.4)
	return M
end
G["Boxer"] = function(detail)
	local M = K.new(detail)
	boat(M, { len = 7.8, w = 1.52, sill = 0.68, belt = 1.5, roof = 2.38, nose = 2.0, axles = { -2.75, -1.35, 0.95, 2.35 }, r = 0.6, slab = true })
	M:mat("dark"):box(V(1.44, 1.9, -0.9), V(0.04, 0.9, 0.05)):box(V(-1.44, 1.9, -0.9), V(0.04, 0.9, 0.05)) -- mission module seam
	M:mirror(function()
		M:mat("body")
		for i = 0, 3 do
			M:box(V(1.52, 1.86, -0.35 + i * 1.02), V(0.1, 0.74, 0.95), { 0.9, 0.97 })
		end
		K.smoke(M, V(1.05, 2.4, -1.0), 1, 4)
	end)
	station(M, 0.25, 2.39, -0.5, 1.4)
	return M
end
G["ZBL-08"] = function(detail)
	local M = K.new(detail)
	boat(M, { len = 7.9, w = 1.5, sill = 0.62, belt = 1.46, roof = 2.08, nose = 2.3, axles = { -2.8, -1.45, 0.75, 2.1 }, r = 0.56 })
	local tz = -0.1
	local trun = V(0, 2.42, tz - 0.6)
	K.turretNode(M, V(0, 2.08, tz), trun)
	slabs(M, mirrored({ { 0.48, -0.95 }, { 0.92, -0.35 }, { 0.92, 0.65 }, { 0.6, 1.0 } }), { { 2.08, 0.95 }, { 2.16, 1 }, { 2.5, 0.82 }, { 2.56, 0.74 } }, tz)
	K.hatch(M, V(0.38, 2.56, tz + 0.2), 0.27, 4)
	K.hatch(M, V(-0.38, 2.56, tz + 0.2), 0.26, 2)
	sight(M, V(-0.38, 2.68, tz - 0.3), 0.24)
	M:mirror(function()
		M:mat("bomb"):cyl(V(1.02, 2.52, tz - 0.55), V(1.02, 2.52, tz + 0.65), 0.08, 0.08, 12)
		M:mat("steel"):cyl(V(0.75, 2.4, tz + 0.1), V(1.02, 2.46, tz + 0.1), 0.03, 0.03, 6)
		K.smoke(M, V(0.8, 2.3, tz + 0.35), 1, 3)
	end)
	M:mark("atgm", V(1.02, 2.52, tz - 0.65))
	K.autocannon(M, trun, 2.6, {})
	M:mark("eye", V(0.38, 2.92, tz + 0.3))
	return M
end
G["BTR-60"] = function(detail)
	local M = K.new(detail)
	boat(M, { len = 7.5, w = 1.4, sill = 0.56, belt = 1.28, roof = 1.96, nose = 2.0, axles = { -2.5, -1.15, 0.6, 1.95 }, r = 0.55 })
	M:mirror(function()
		M:mat("dark")
		for i = 0, 2 do
			M:box(V(1.22, 1.62, -0.6 + i * 0.8), V(0.03, 0.12, 0.14))
		end
		M:cyl(V(1.18, 1.55, 2.1), V(1.18, 1.55, 3.0), 0.12, 0.12, 12)
	end)
	local tz = -0.65
	local trun = V(0, 2.18, tz - 0.35)
	K.turretNode(M, V(0, 1.96, tz), trun)
	M:mat("body"):lathe(V(0, 1.95, tz), V(0, 1, 0), { { 0, 0.6 }, { 0.08, 0.62 }, { 0.4, 0.38 }, { 0.44, 0.26 }, { 0.445, 0.01 } }, 20)
	K.autocannon(M, trun, 1.7, {})
	M:mark("eye", V(0.3, 2.7, tz + 0.2))
	return M
end

-- ------------------------------------------------------------------ light vehicles
-- o = {len, w, axles, r, bonnet y, roof y, cab0, cab1 (cabin ends), flat (military), grille}
local function jeep(detail, o)
	local M = K.new(detail)
	local L, w = o.len / 2, o.w
	M:mat("body"):prism({ { -L, o.r + 0.2 }, { -L, o.bonnet - 0.12 }, { -L + 0.1, o.bonnet }, { o.cab0, o.bonnet + 0.08 }, { o.cab0, o.r + 0.05 } }, "x", -w * 0.78, w * 0.78)
	M:prism({ { o.cab0, o.r + 0.02 }, { L, o.r + 0.15 }, { L, o.belt }, { o.cab0, o.belt } }, "x", -w * 0.86, w * 0.86)
	M:mirror(function(_, side)
		for i, z in o.axles do
			K.truckWheel(M, "wheel" .. side .. i, V(w - 0.16, o.r, z), o.r, 0.3)
			M:mat("body"):prism({ { z - o.r * 1.5, o.r * 1.45 }, { z - o.r * 1.1, o.r * 2.15 }, { z + o.r * 1.1, o.r * 2.15 }, { z + o.r * 1.5, o.r * 1.45 }, { z + o.r * 1.15, o.r * 1.5 }, { z + o.r * 0.9, o.r * 2.02 }, { z - o.r * 0.9, o.r * 2.02 }, { z - o.r * 1.15, o.r * 1.5 } }, "x", w * 0.74, w)
		end
		-- doors, pillars and glass
		M:mat("body"):prism({ { o.cab0 + 0.05, o.r + 0.12 }, { o.cab1, o.r + 0.12 }, { o.cab1, o.belt }, { o.cab0 + 0.05, o.belt } }, "x", w * 0.86, w * 0.92)
		local n = o.doors or 2
		for i = 0, n do
			local z = o.cab0 + 0.3 + (o.cab1 - o.cab0 - 0.36) * i / n
			M:mat("body"):prism({ { z - 0.04, o.belt }, { z + 0.06, o.belt }, { z + (if i == 0 then 0.24 else 0.06), o.roof }, { z + (if i == 0 then 0.14 else -0.04), o.roof } }, "x", w * 0.78, w * 0.86)
			if i < n then
				local z1 = o.cab0 + 0.3 + (o.cab1 - o.cab0 - 0.36) * (i + 1) / n
				M:mat("glass"):prism({ { z + 0.05, o.belt + 0.02 }, { z1 - 0.04, o.belt + 0.02 }, { z1 - 0.04, o.roof - 0.04 }, { z + (if i == 0 then 0.22 else 0.05), o.roof - 0.04 } }, "x", w * 0.8, w * 0.815)
				M:mat("dark"):box(V(w * 0.93, o.belt - 0.12, z1 - 0.2), V(0.03, 0.04, 0.14))
			end
		end
		K.headlight(M, V(w * 0.6, o.bonnet - 0.28, -L - 0.01), 0.1)
		M:mat("lampAmber"):box(V(w * 0.8, o.bonnet - 0.26, -L + 0.02), V(0.08, 0.08, 0.03))
		M:mat("lampRed"):box(V(w * 0.72, o.r + 0.42, L + 0.01), V(0.1, 0.12, 0.03))
		M:mat("dark"):cyl(V(w * 0.86, o.belt + 0.08, o.cab0 + 0.32), V(w * 1.08, o.belt + 0.16, o.cab0 + 0.26), 0.014, 0.014, 5):box(V(w * 1.12, o.belt + 0.28, o.cab0 + 0.25), V(0.14, 0.26, 0.04))
	end)
	local zf = o.cab0 + 0.12
	M:mat("glass"):prism({ { zf, o.belt }, { zf + 0.02, o.belt }, { zf + 0.34, o.roof - 0.03 }, { zf + 0.32, o.roof - 0.03 } }, "x", -w * 0.76, w * 0.76)
	M:mat("body"):cyl(V(0, o.belt, zf), V(0, o.roof, zf + 0.34), 0.025, 0.025, 6)
	M:box(V(0, o.roof + 0.03, (o.cab0 + 0.4 + o.cab1) / 2), V(w * 1.72, 0.07, o.cab1 - o.cab0 - 0.4))
	M:box(V(0, o.r + 0.12, (o.cab0 + L) / 2), V(w * 1.6, 0.1, L - o.cab0))
	M:prism({ { o.cab1 - 0.06, o.belt }, { o.cab1, o.belt }, { o.cab1, o.roof }, { o.cab1 - 0.06, o.roof } }, "x", -w * 0.84, w * 0.84)
	if o.back == "slope" then
		M:prism({ { o.cab1, o.belt }, { L, o.belt }, { L, o.belt + 0.06 }, { o.cab1, o.roof } }, "x", -w * 0.84, w * 0.84)
	elseif o.back == "box" then
		M:prism({ { o.cab1, o.belt }, { L, o.belt }, { L - 0.04, o.roof }, { o.cab1, o.roof } }, "x", -w * 0.84, w * 0.84)
	end
	M:mat("dark"):box(V(0, o.r + 0.12, -L - 0.08), V(w * 1.7, 0.2, 0.12)):box(V(0, o.r + 0.1, L + 0.05), V(w * 1.6, 0.18, 0.1)):box(V(0, o.bonnet - 0.3, -L - 0.005), V(w * 0.9, 0.3, 0.02))
	M:mat("body")
	for i = 0, 6 do
		M:box(V(w * (-0.39 + i * 0.13), o.bonnet - 0.3, -L - 0.015), V(0.045, 0.3, 0.02))
	end
	for _, z in o.axles do
		M:mat("dark"):cyl(V(-w + 0.2, o.r, z), V(w - 0.2, o.r, z), 0.06, 0.06, 8)
	end
	K.cabin(M, V(-w * 0.45, o.roof - 0.36, o.cab0 + 1.02), o.cab0 + 0.56, w * 1.5)
	-- ring mount on the roof
	local tz = o.gunZ or (o.cab0 + o.cab1) / 2 + 0.3
	local y = o.roof + 0.08
	M:node("turret", V(0, y, tz), V(0, 1, 0))
	M:mat("dark"):cyl(V(0, y - 0.02, tz), V(0, y + 0.05, tz), 0.42, 0.42, 22)
	M:mat("body"):box(V(0, y + 0.3, tz - 0.42), V(0.8, 0.5, 0.05), { 0.85, 1 })
	M:node("gun", V(0, y + 0.42, tz - 0.2), V(1, 0, 0), "turret")
	K.mg(M, V(0, y + 0.42, tz - 0.25), 1.15)
	M:mark("muzzle", V(0, y + 0.43, tz - 1.4))
	M.current = "hull"
	M:mark("exhaust", V(w * 0.7, o.r, L + 0.1), V(0, 0, 1))
	return M
end
G["HMMWV"] = function(d)
	return jeep(d, { len = 4.7, w = 1.08, axles = { -1.62, 1.68 }, r = 0.46, bonnet = 1.24, belt = 1.18, roof = 1.78, cab0 = -0.92, cab1 = 1.3, back = "slope" })
end
G["Mengshi"] = function(d)
	return jeep(d, { len = 4.9, w = 1.08, axles = { -1.62, 1.72 }, r = 0.49, bonnet = 1.3, belt = 1.26, roof = 1.94, cab0 = -0.85, cab1 = 1.65, back = "box" })
end
G["Wolf"] = function(d)
	return jeep(d, { len = 4.5, w = 0.86, axles = { -1.38, 1.4 }, r = 0.39, bonnet = 1.12, belt = 1.12, roof = 1.86, cab0 = -0.92, cab1 = 1.2, back = "box" })
end

G["GAZ-66"] = function(detail)
	local M = K.new(detail)
	local r = 0.57
	local axles = { -1.75, 1.55 }
	K.chassis(M, -2.6, 2.8, 0.88, axles, r)
	-- cab-over with rounded corners
	M:mat("body"):prism({ { -2.8, 0.95 }, { -2.85, 1.55 }, { -2.7, 1.72 }, { -1.0, 1.72 }, { -1.0, 0.95 } }, "x", -1.05, 1.05)
	M:mirror(function(_, side)
		M:mat("body"):prism({ { -2.72, 1.7 }, { -2.62, 1.7 }, { -2.44, 2.42 }, { -2.54, 2.42 } }, "x", 0.96, 1.05):prism({ { -1.1, 1.7 }, { -1.0, 1.7 }, { -1.0, 2.42 }, { -1.1, 2.42 } }, "x", 0.96, 1.05)
		M:mat("glass"):prism({ { -2.64, 1.72 }, { -1.1, 1.72 }, { -1.1, 2.4 }, { -2.48, 2.4 } }, "x", 1.0, 1.015)
		K.headlight(M, V(0.76, 1.34, -2.88), 0.11)
		M:mat("lampAmber"):box(V(0.98, 1.5, -2.84), V(0.1, 0.08, 0.03))
		M:mat("lampRed"):box(V(0.9, 1.3, 2.79), V(0.14, 0.1, 0.03))
		M:mat("dark"):cyl(V(1.04, 2.1, -2.62), V(1.28, 2.1, -2.7), 0.014, 0.014, 5):box(V(1.3, 1.95, -2.71), V(0.18, 0.34, 0.04))
		for i, z in axles do
			K.truckWheel(M, "wheel" .. side .. i, V(0.95, r, z), r, 0.36)
		end
	end)
	M:mat("body"):box(V(0, 2.46, -1.76), V(2.06, 0.08, 1.56), { 0.92, 0.92 }):prism({ { -1.06, 1.7 }, { -1.0, 1.7 }, { -1.0, 2.42 }, { -1.06, 2.42 } }, "x", -1.0, 1.0):cyl(V(0, 1.72, -2.68), V(0, 2.42, -2.5), 0.025, 0.025, 6)
	M:mat("glass"):prism({ { -2.7, 1.74 }, { -2.68, 1.74 }, { -2.5, 2.41 }, { -2.52, 2.41 } }, "x", -0.95, 0.95)
	M:mat("dark"):box(V(0, 1.3, -2.87), V(1.1, 0.4, 0.02)):box(V(0, 0.92, -2.95), V(2.1, 0.2, 0.12))
	M:mat("body")
	for i = 0, 8 do
		M:box(V(-0.48 + i * 0.12, 1.3, -2.885), V(0.04, 0.38, 0.02))
	end
	K.cargoBed(M, -0.85, 2.75, 1.2, 2.2, 1.95)
	K.cabin(M, V(-0.5, 2.12, -1.7), -2.35, 1.9)
	M:mark("exhaust", V(-0.8, 0.6, 0.6), V(-1, -0.1, 0.4))
	return M
end

return G
