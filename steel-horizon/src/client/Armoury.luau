--!nonstrict
-- Shapes of the hand-held weapons, in metres, muzzle toward -Z, bore on the axis y = 0.012.
-- Every gun is the same small set of parts with its own proportions, so they share one builder.
local A = { RECIPE = {}, SIGHT = {}, SIDE = {} } -- SIGHT, SIDE: where the eye goes when aiming
local R = A.RECIPE

local function arms(M, V, grip, fore)
	if M.bare then
		return -- the same weapon in somebody else's hands
	end
	M:mat("fabric"):cyl(grip + V(0.02, -0.03, 0.02), grip + V(0.19, -0.25, 0.42), 0.043, 0.06, 10)
	M:mat("dark"):ball(grip + V(0.004, -0.01, 0), 0.036, 0.048, 0.042, 10)
	M:box(grip + V(-0.018, 0.02, -0.035), V(0.02, 0.022, 0.05))
	if fore then
		M:mat("fabric"):cyl(fore + V(-0.02, -0.03, 0.02), fore + V(-0.24, -0.27, 0.56), 0.043, 0.062, 10)
		M:mat("dark"):ball(fore + V(-0.004, -0.014, 0), 0.044, 0.04, 0.06, 10)
		for i = 0, 3 do
			M:box(fore + V(0.028, 0.004, -0.036 + i * 0.023), V(0.016, 0.044, 0.018))
		end
	end
end

-- o: rec {w, h, front z, back z}, barrel (z of the muzzle), r, hand {w, h, from, to, mat}, mag, stock, sight...
local function long(id, o)
	A.SIGHT[id] = o.eye or 0.074
	R[id] = function(M, _, V)
		local w, h, f, b = o.rec[1], o.rec[2], o.rec[3], o.rec[4]
		local fur = o.fur or "dark"
		M:mat(o.body or "gunmetal"):box(V(0, 0, (f + b) / 2), V(w, h, b - f))
		M:box(V(0, h / 2 + 0.006, (f + b) / 2 + 0.01), V(w * 0.8, 0.02, (b - f) * 0.86)) -- top cover
		M:mat("steel"):box(V(w / 2 + 0.002, 0.012, (f + b) / 2), V(0.004, 0.018, 0.06)) -- ejection port
		M:mat("gunmetal")
		M:cyl(V(w / 2, 0.02, b - 0.07), V(w / 2 + 0.03, 0.02, b - 0.07), 0.006, 0.006, 8) -- charging handle
		local r = o.r or 0.009
		M:cyl(V(0, 0.012, f + 0.02), V(0, 0.012, o.barrel), r * 1.15, r, 12)
		if o.gas then
			M:cyl(V(0, 0.042, f), V(0, 0.042, o.gas), 0.009, 0.009, 10):box(V(0, 0.028, o.gas), V(0.02, 0.045, 0.026))
		end
		local m = o.barrel
		if o.muzzle == "brake" then
			M:cyl(V(0, 0.012, m + 0.01), V(0, 0.012, m - 0.075), r * 1.9, r * 1.9, 12)
			for i = 0, 2 do
				M:mat("black"):box(V(0, 0.012, m - 0.015 - i * 0.02), V(r * 4.2, r * 1.2, 0.008))
			end
		elseif o.muzzle == "big" then -- the arrowhead of a .50
			M:prism({ { 0, m - 0.13 }, { 0.055, m - 0.03 }, { 0.055, m }, { 0.02, m }, { -0.02, m }, { -0.055, m }, { -0.055, m - 0.03 } }, "y", -0.012, 0.036)
		elseif o.muzzle == "can" then
			M:cyl(V(0, 0.012, m + 0.02), V(0, 0.012, m - 0.03), r * 1.7, r * 1.7, 12)
		else
			M:cyl(V(0, 0.012, m + 0.004), V(0, 0.012, m - 0.05), r * 1.5, r * 1.35, 12)
		end
		if o.hand then
			local hd = o.hand
			M:mat(hd[5] or fur):box(V(0, hd[6] or 0.012, (hd[3] + hd[4]) / 2), V(hd[1], hd[2], hd[4] - hd[3]), { 0.82, 0.9 })
			M:mat("black")
			for i = 1, 5 do -- cooling slots
				local z = hd[3] + (hd[4] - hd[3]) * i / 6
				M:box(V(0, (hd[6] or 0.012) + hd[2] * 0.12, z), V(hd[1] * 1.01, hd[2] * 0.16, 0.012))
			end
		end
		-- magazine
		local g = o.mag
		M:mat(g and g.mat or "dark")
		if g and g.kind == "curve" then
			local rings = {}
			for i = 0, 7 do -- one swept piece, leaning further forward toward the floor plate
				local k = i / 7
				local len = g.len * 0.88
				local a = math.atan(0.1 + 2 * k * g.bend * 9 / len)
				local y, z = -h / 2 + 0.01 - k * len, g.z - 0.1 * k * len - k * k * g.bend * 9
				local c, s = math.cos(a) * 0.031, -math.sin(a) * 0.031
				local hw = 0.0125
				rings[i + 1] = { V(-hw, y + s, z + c), V(hw, y + s, z + c), V(hw, y - s, z - c), V(-hw, y - s, z - c) }
			end
			M:loft(rings)
		elseif g and g.kind == "box" then
			M:at(V(0, -h / 2 - g.len / 2, g.z), { g.tilt or 0, 0, 0 }, function()
				M:box(V(0, 0, 0), V(g.w or 0.026, g.len, g.d or 0.062))
			end)
		elseif g and g.kind == "belt" then
			M:mat("fabric"):box(V(-0.02, -h / 2 - 0.066, g.z), V(0.09, 0.13, 0.13))
			M:mat("yellow")
			for i = 0, 5 do -- belt climbing into the feed tray
				M:cyl(V(-0.075 + i * 0.006, -0.05 + i * 0.013, g.z - 0.025), V(-0.075 + i * 0.006, -0.05 + i * 0.013, g.z + 0.03), 0.0055, 0.0055, 6)
			end
		elseif g and g.kind == "drum" then -- round drum under the gun, or a revolver's cylinder
			M:cyl(V(0, -h / 2 - g.len * (g.drop or 0.9), g.z - g.w / 2), V(0, -h / 2 - g.len * (g.drop or 0.9), g.z + g.w / 2), g.len, g.len, 16)
			M:mat("gunmetal"):cyl(V(0, -h / 2 - g.len * (g.drop or 0.9), g.z - g.w / 2 - 0.006), V(0, -h / 2 - g.len * (g.drop or 0.9), g.z + g.w / 2 + 0.006), g.len * 0.4, g.len * 0.4, 12)
			for i = 0, (g.holes or 0) - 1 do
				local a = i / g.holes * math.pi * 2
				M:mat("yellow"):cyl(V(math.cos(a) * g.len * 0.66, -h / 2 - g.len * (g.drop or 0.9) + math.sin(a) * g.len * 0.66, g.z - g.w / 2 - 0.004), V(math.cos(a) * g.len * 0.66, -h / 2 - g.len * (g.drop or 0.9) + math.sin(a) * g.len * 0.66, g.z - g.w / 2), g.len * 0.24, g.len * 0.24, 10)
			end
		elseif g and g.kind == "helix" then -- long magazine lying under the barrel
			M:cyl(V(0, -h / 2 - 0.026, g.z), V(0, -h / 2 - 0.026, g.z - g.len), 0.033, 0.033, 14)
		elseif g and g.kind == "tube" then
			M:mat("gunmetal"):cyl(V(0, -0.018, f), V(0, -0.018, o.barrel + 0.08), 0.013, 0.013, 12)
		end
		-- pistol grip and trigger guard
		local gz = o.grip or 0.09
		M:mat(o.gripMat or "dark")
		M:at(V(0, -h / 2 - 0.045, gz), { -20, 0, 0 }, function()
			M:box(V(0, 0, 0), V(0.028, 0.1, 0.042), { 0.9, 0.95 })
		end)
		M:mat("gunmetal"):box(V(0, -h / 2 - 0.032, gz - 0.05), V(0.012, 0.004, 0.066)):box(V(0, -h / 2 - 0.016, gz - 0.083), V(0.012, 0.034, 0.004)):box(V(0, -h / 2 - 0.014, gz - 0.045), V(0.006, 0.026, 0.006))
		-- stock
		local s = o.stock
		M:mat(s and s.mat or fur)
		if s and s.kind == "solid" then
			M:prism({ { b - 0.01, h * 0.3 }, { s.to, h * 0.32 }, { s.to, -0.105 }, { b + 0.05, -h * 0.55 }, { b - 0.01, -h * 0.5 } }, "x", -w * 0.42, w * 0.42)
			M:mat("rubber"):box(V(0, -0.038, s.to + 0.007), V(w * 0.88, 0.13, 0.014))
		elseif s and s.kind == "tube" then
			M:mat("gunmetal"):cyl(V(0, 0.004, b), V(0, 0.004, s.to - 0.03), 0.013, 0.013, 12)
			M:mat(fur):prism({ { s.to - 0.15, 0.022 }, { s.to, 0.026 }, { s.to, -0.1 }, { s.to - 0.05, -0.1 }, { s.to - 0.14, -0.03 } }, "x", -0.017, 0.017)
			M:mat("rubber"):box(V(0, -0.037, s.to + 0.006), V(0.034, 0.126, 0.012))
		elseif s and s.kind == "frame" then -- cut-out marksman or paratrooper stock
			M:box(V(0, 0.0, (b + s.to) / 2), V(w * 0.8, 0.028, s.to - b)):box(V(0, -0.045, s.to - 0.012), V(w * 0.85, 0.13, 0.026))
			M:bar(V(0, -0.1, s.to - 0.02), V(0, -h / 2 - 0.05, gz + 0.03), 0.013, 0.013)
			M:box(V(0, 0.028, (b + s.to) / 2 + 0.03), V(w * 0.7, 0.026, (s.to - b) * 0.5))
		end
		-- sights
		M:mat("gunmetal")
		local e = o.eye or 0.074
		if o.sight == "carry" then
			M:box(V(0, e - 0.012, (f + b) / 2 - 0.02), V(0.014, 0.014, b - f - 0.08)):box(V(0, e - 0.034, f + 0.03), V(0.014, 0.05, 0.02)):box(V(0, e - 0.034, b - 0.07), V(0.014, 0.05, 0.02))
		elseif o.sight == "optic" then
			local z = (f + b) / 2
			M:mat("dark"):box(V(0, (h / 2 + e) / 2 - 0.004, z), V(0.022, e - h / 2 - 0.012, 0.08)):cyl(V(0, e, z - 0.05), V(0, e, z + 0.05), 0.021, 0.021, 14, "none"):cyl(V(0, e, z + 0.05), V(0, e, z - 0.05), 0.017, 0.017, 14, "none")
		elseif o.sight == "scope" then
			local z = (f + b) / 2 + 0.01
			M:mat("dark"):cyl(V(0, e, z - 0.13), V(0, e, z + 0.13), 0.0165, 0.0165, 14)
			M:cyl(V(0, e, z - 0.2), V(0, e, z - 0.12), 0.027, 0.018, 14):cyl(V(0, e, z + 0.12), V(0, e, z + 0.18), 0.018, 0.024, 14)
			M:cyl(V(0, e, z), V(0, e + 0.032, z), 0.011, 0.011, 10):box(V(0, (h / 2 + e) / 2, z - 0.07), V(0.016, e - h / 2, 0.022)):box(V(0, (h / 2 + e) / 2, z + 0.07), V(0.016, e - h / 2, 0.022))
			M:mat("lens"):cyl(V(0, e, z - 0.203), V(0, e, z - 0.199), 0.024, 0.024, 14)
		else
			M:box(V(0, (h / 2 + e) / 2 - 0.004, f + 0.03), V(0.022, e - h / 2 - 0.006, 0.05)):box(V(0.008, e - 0.002, f + 0.05), V(0.006, 0.01, 0.006)):box(V(-0.008, e - 0.002, f + 0.05), V(0.006, 0.01, 0.006))
		end
		if not o.scopeOnly then
			local fz = o.post or (o.barrel + 0.05)
			M:mat("gunmetal"):box(V(0, (e + 0.012) / 2, fz), V(0.007, e - 0.018, 0.014)):box(V(0, e - 0.006, fz), V(0.003, 0.014, 0.003))
			M:box(V(0.012, e - 0.01, fz), V(0.003, 0.024, 0.01)):box(V(-0.012, e - 0.01, fz), V(0.003, 0.024, 0.01))
		end
		if o.bipod then
			local bz = o.bipod
			M:bar(V(0.008, 0.0, bz), V(0.026, -0.012, bz + 0.22), 0.006, 0.006):bar(V(-0.008, 0.0, bz), V(-0.026, -0.012, bz + 0.22), 0.006, 0.006)
		end
		if o.rail then
			M:box(V(0, o.rail - 0.009, f - 0.11), V(0.016, 0.014, 0.21))
			for i = 0, 7 do
				M:box(V(0, o.rail, f - 0.02 - i * 0.026), V(0.02, 0.008, 0.012))
			end
		end
		arms(M, V, V(0, -h / 2 - 0.045, gz + 0.005), V(0, -0.02, o.fore or (f - 0.12)))
	end
end

long("AK74", { rec = { 0.036, 0.062, -0.12, 0.13 }, barrel = -0.52, gas = -0.34, muzzle = "brake", hand = { 0.044, 0.056, -0.33, -0.13, "dark", 0.018 }, mag = { kind = "curve", z = -0.055, len = 0.2, bend = 0.006 }, stock = { kind = "solid", to = 0.37 }, eye = 0.076, post = -0.47 })
long("AKM", { rec = { 0.036, 0.062, -0.12, 0.13 }, barrel = -0.54, gas = -0.34, fur = "wood", gripMat = "wood", hand = { 0.046, 0.058, -0.33, -0.13, "wood", 0.018 }, mag = { kind = "curve", z = -0.055, len = 0.21, bend = 0.0095, mat = "gunmetal" }, stock = { kind = "solid", to = 0.37, mat = "wood" }, eye = 0.076, post = -0.49 })
long("M4A1", { rec = { 0.034, 0.066, -0.1, 0.1 }, barrel = -0.5, hand = { 0.054, 0.054, -0.31, -0.1, "dark" }, mag = { kind = "curve", z = -0.05, len = 0.17, bend = 0.003, mat = "gunmetal" }, stock = { kind = "tube", to = 0.34 }, sight = "optic", eye = 0.082, post = -0.33, rail = 0.044 })
long("G36", { rec = { 0.044, 0.07, -0.12, 0.13 }, body = "dark", barrel = -0.54, hand = { 0.052, 0.058, -0.36, -0.12, "dark" }, mag = { kind = "curve", z = -0.05, len = 0.18, bend = 0.005 }, stock = { kind = "frame", to = 0.36 }, sight = "optic", eye = 0.094, scopeOnly = true })
long("QBZ95", { rec = { 0.044, 0.078, -0.1, 0.3 }, body = "dark", barrel = -0.42, hand = { 0.05, 0.06, -0.27, -0.1, "dark" }, mag = { kind = "curve", z = 0.17, len = 0.17, bend = 0.004 }, grip = 0.03, sight = "carry", eye = 0.098, post = -0.24, fore = -0.18 })
long("MP5", { rec = { 0.034, 0.058, -0.12, 0.12 }, barrel = -0.3, r = 0.008, muzzle = "can", hand = { 0.046, 0.052, -0.27, -0.11, "dark" }, mag = { kind = "curve", z = -0.05, len = 0.2, bend = 0.004, mat = "gunmetal" }, stock = { kind = "solid", to = 0.32 }, eye = 0.068, post = -0.25, fore = -0.19 })
long("M1014", { rec = { 0.036, 0.062, -0.12, 0.13 }, barrel = -0.62, r = 0.0125, muzzle = "can", hand = { 0.05, 0.056, -0.36, -0.14, "dark", -0.004 }, mag = { kind = "tube" }, stock = { kind = "tube", to = 0.36 }, eye = 0.066, post = -0.56, fore = -0.25 })
long("PKM", { rec = { 0.05, 0.076, -0.16, 0.16 }, barrel = -0.68, r = 0.011, gas = -0.42, fur = "wood", gripMat = "wood", mag = { kind = "belt", z = -0.02 }, stock = { kind = "frame", to = 0.42, mat = "wood" }, eye = 0.086, post = -0.62, bipod = -0.46, fore = -0.26 })
long("M249", { rec = { 0.05, 0.078, -0.14, 0.15 }, barrel = -0.6, r = 0.011, gas = -0.36, hand = { 0.056, 0.05, -0.34, -0.14, "dark", 0.0 }, mag = { kind = "belt", z = -0.02 }, stock = { kind = "solid", to = 0.38 }, eye = 0.088, post = -0.54, bipod = -0.36, fore = -0.24 })
long("MG3Foot", { rec = { 0.052, 0.074, -0.15, 0.18 }, barrel = -0.68, r = 0.011, muzzle = "can", hand = { 0.05, 0.05, -0.58, -0.15, "gunmetal" }, mag = { kind = "belt", z = -0.03 }, stock = { kind = "solid", to = 0.42 }, eye = 0.084, post = -0.6, bipod = -0.5, fore = -0.26 })
long("SVD", { rec = { 0.036, 0.062, -0.14, 0.13 }, barrel = -0.72, gas = -0.44, hand = { 0.044, 0.056, -0.4, -0.14, "wood", 0.018 }, mag = { kind = "box", z = -0.06, len = 0.09, d = 0.075 }, stock = { kind = "frame", to = 0.42, mat = "wood" }, sight = "scope", eye = 0.098, post = -0.66 })
long("M82", { rec = { 0.054, 0.082, -0.24, 0.2 }, barrel = -0.84, r = 0.015, muzzle = "big", mag = { kind = "box", z = -0.03, len = 0.12, w = 0.036, d = 0.13 }, stock = { kind = "frame", to = 0.36, mat = "gunmetal" }, sight = "scope", eye = 0.112, scopeOnly = true, hand = { 0.046, 0.06, -0.46, -0.22, "gunmetal" }, bipod = -0.34, rail = 0.052, fore = -0.28 })

long("AK12", { rec = { 0.036, 0.062, -0.12, 0.13 }, barrel = -0.52, gas = -0.34, muzzle = "brake", hand = { 0.046, 0.058, -0.34, -0.13, "dark", 0.018 }, mag = { kind = "curve", z = -0.055, len = 0.2, bend = 0.006 }, stock = { kind = "tube", to = 0.36 }, sight = "optic", eye = 0.084, post = -0.47, rail = 0.05 })
long("HK416", { rec = { 0.036, 0.066, -0.1, 0.1 }, body = "dark", barrel = -0.46, hand = { 0.052, 0.058, -0.34, -0.1, "dark" }, mag = { kind = "curve", z = -0.05, len = 0.17, bend = 0.003 }, stock = { kind = "tube", to = 0.34 }, sight = "optic", eye = 0.084, scopeOnly = true, rail = 0.044 })
long("SCARH", { rec = { 0.044, 0.074, -0.18, 0.12 }, body = "canvas", fur = "canvas", barrel = -0.5, r = 0.011, muzzle = "brake", hand = { 0.05, 0.06, -0.32, -0.17, "canvas" }, mag = { kind = "box", z = -0.05, len = 0.13, d = 0.075, tilt = -6 }, stock = { kind = "solid", to = 0.36, mat = "canvas" }, sight = "optic", eye = 0.09, scopeOnly = true, rail = 0.05 })
long("G3A3", { rec = { 0.04, 0.062, -0.14, 0.14 }, barrel = -0.58, fur = "canvas", gripMat = "canvas", hand = { 0.046, 0.052, -0.4, -0.15, "canvas" }, mag = { kind = "box", z = -0.06, len = 0.14, d = 0.07 }, stock = { kind = "solid", to = 0.4, mat = "canvas" }, eye = 0.074, post = -0.5 })
long("MP7", { rec = { 0.04, 0.066, -0.13, 0.08 }, body = "dark", barrel = -0.24, r = 0.008, muzzle = "can", mag = { kind = "box", z = 0.045, len = 0.2, d = 0.04, w = 0.024 }, grip = 0.05, stock = { kind = "tube", to = 0.28 }, sight = "optic", eye = 0.08, scopeOnly = true, fore = -0.12 })
long("Bizon", { rec = { 0.036, 0.062, -0.12, 0.13 }, barrel = -0.36, r = 0.009, hand = { 0.044, 0.04, -0.26, -0.13, "dark", 0.024 }, mag = { kind = "helix", z = -0.08, len = 0.26, mat = "dark" }, stock = { kind = "frame", to = 0.34 }, eye = 0.074, post = -0.31 })
long("Saiga12", { rec = { 0.04, 0.066, -0.12, 0.13 }, barrel = -0.54, r = 0.0135, gas = -0.34, muzzle = "can", hand = { 0.048, 0.06, -0.33, -0.13, "dark", 0.018 }, mag = { kind = "drum", z = -0.055, len = 0.07, w = 0.05 }, stock = { kind = "solid", to = 0.37 }, eye = 0.08, post = -0.48 })
long("RPK", { rec = { 0.038, 0.064, -0.12, 0.14 }, barrel = -0.66, r = 0.011, gas = -0.38, fur = "wood", gripMat = "wood", hand = { 0.048, 0.06, -0.34, -0.13, "wood", 0.018 }, mag = { kind = "drum", z = -0.055, len = 0.066, w = 0.06, mat = "gunmetal" }, stock = { kind = "solid", to = 0.4, mat = "wood" }, eye = 0.08, post = -0.6, bipod = -0.5 })
long("M240Foot", { rec = { 0.054, 0.082, -0.18, 0.16 }, barrel = -0.7, r = 0.012, gas = -0.42, muzzle = "can", hand = { 0.056, 0.044, -0.34, -0.18, "dark", -0.01 }, mag = { kind = "belt", z = -0.03 }, stock = { kind = "solid", to = 0.42 }, eye = 0.09, post = -0.62, bipod = -0.44, fore = -0.26 })
long("M110", { rec = { 0.038, 0.07, -0.12, 0.12 }, body = "canvas", barrel = -0.66, r = 0.011, muzzle = "can", hand = { 0.054, 0.056, -0.42, -0.12, "canvas" }, mag = { kind = "box", z = -0.05, len = 0.12, d = 0.075 }, stock = { kind = "solid", to = 0.38, mat = "canvas" }, sight = "scope", eye = 0.1, scopeOnly = true, bipod = -0.4, rail = 0.046 })
long("QBU88", { rec = { 0.044, 0.078, -0.12, 0.3 }, body = "dark", barrel = -0.54, hand = { 0.048, 0.056, -0.3, -0.12, "dark" }, mag = { kind = "box", z = 0.17, len = 0.1, d = 0.07 }, grip = 0.03, sight = "scope", eye = 0.112, scopeOnly = true, bipod = -0.34, fore = -0.2 })
long("G22", { rec = { 0.046, 0.07, -0.16, 0.18 }, body = "bomb", fur = "bomb", barrel = -0.86, r = 0.013, muzzle = "brake", hand = { 0.05, 0.05, -0.34, -0.16, "bomb", -0.01 }, mag = { kind = "box", z = -0.03, len = 0.07, w = 0.03, d = 0.09 }, stock = { kind = "solid", to = 0.42, mat = "bomb" }, sight = "scope", eye = 0.11, scopeOnly = true, bipod = -0.36 })
long("MGL", { rec = { 0.03, 0.05, -0.02, 0.13 }, body = "dark", barrel = -0.42, r = 0.026, muzzle = "can", mag = { kind = "drum", z = -0.09, len = 0.078, w = 0.13, drop = -0.1, holes = 6 }, stock = { kind = "tube", to = 0.36 }, sight = "optic", eye = 0.12, scopeOnly = true, fore = -0.26 })
-- six barrels round one axle, held low by a carrying handle
A.SIGHT.Minigun = 0.13
R.Minigun = function(M, _, V)
	M:mat("gunmetal"):cyl(V(0, 0, 0.22), V(0, 0, 0.0), 0.062, 0.062, 16):cyl(V(0, 0, 0.3), V(0, 0, 0.22), 0.04, 0.055, 14)
	M:mat("dark"):box(V(0.0, -0.075, 0.12), V(0.07, 0.07, 0.17)):box(V(0, 0.09, 0.1), V(0.02, 0.02, 0.2)):box(V(0, 0.075, 0.19), V(0.02, 0.04, 0.02)):box(V(0, 0.075, 0.01), V(0.02, 0.04, 0.02))
	M:mat("steel")
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		local x, y = math.cos(a) * 0.036, math.sin(a) * 0.036
		M:cyl(V(x, y, 0), V(x, y, -0.62), 0.0115, 0.0115, 8)
	end
	M:mat("dark")
	for _, z in { -0.08, -0.34, -0.58 } do
		M:cyl(V(0, 0, z), V(0, 0, z - 0.024), 0.055, 0.055, 16)
	end
	M:mat("bomb"):box(V(-0.1, -0.07, 0.13), V(0.1, 0.14, 0.16)) -- ammunition box
	M:mat("yellow")
	for i = 0, 5 do
		M:cyl(V(-0.055 + i * 0.008, 0.0 - i * 0.004, 0.09), V(-0.055 + i * 0.008, 0.0 - i * 0.004, 0.16), 0.007, 0.007, 6)
	end
	M:mat("dark"):box(V(0, -0.14, 0.2), V(0.028, 0.09, 0.038))
	arms(M, V, V(0, -0.14, 0.205), V(0, 0.1, 0.06))
end

-- pistols ---------------------------------------------------------------------------------
local function pistol(id, len, grip, slide, body)
	A.SIGHT[id] = 0.04
	R[id] = function(M, _, V)
		M:mat(slide or "gunmetal"):box(V(0, 0.016, -len / 2 + 0.05), V(0.024, 0.028, len))
		M:mat("steel"):cyl(V(0, 0.016, 0.05 - len), V(0, 0.016, 0.044 - len), 0.007, 0.007, 10)
		M:mat("black")
		for i = 0, 5 do -- slide serrations
			M:box(V(0, 0.016, 0.036 - i * 0.006), V(0.0252, 0.022, 0.002))
		end
		M:mat(body or "dark"):box(V(0, -0.006, -len / 2 + 0.05), V(0.022, 0.018, len * 0.9))
		M:at(V(0, -0.054, 0.02), { -14, 0, 0 }, function()
			M:box(V(0, 0, 0), V(0.027, grip, 0.044), { 0.92, 0.95 })
		end)
		M:mat("gunmetal"):box(V(0, -0.044, -0.03), V(0.01, 0.004, 0.05)):box(V(0, -0.028, -0.054), V(0.01, 0.032, 0.004)):box(V(0, -0.026, -0.02), V(0.005, 0.022, 0.005))
		M:box(V(0, 0.035, 0.05 - len + 0.012), V(0.004, 0.01, 0.01)):box(V(0.006, 0.035, 0.04), V(0.005, 0.01, 0.008)):box(V(-0.006, 0.035, 0.04), V(0.005, 0.01, 0.008))
		arms(M, V, V(0, -0.052, 0.024), V(-0.012, -0.066, 0.004))
	end
end
pistol("Makarov", 0.16, 0.086)
pistol("M9", 0.21, 0.1, "gunmetal", "gunmetal")
pistol("P8", 0.19, 0.098)
pistol("QSZ92", 0.19, 0.096)
pistol("DEagle", 0.26, 0.11, "steel", "steel")

-- the hammer: a big wooden mallet head with steel faces, swung about the grip
A.SIGHT.Hammer = 0.05
R.Hammer = function(M, _, V)
	M:mat("wood"):cyl(V(0, -0.12, 0.02), V(0, 0.34, -0.06), 0.017, 0.02, 12)
	M:mat("rubber"):cyl(V(0, -0.13, 0.022), V(0, 0.02, -0.004), 0.023, 0.023, 12)
	M:mat("yellow"):cyl(V(0, 0.36, 0.05), V(0, 0.36, -0.17), 0.058, 0.058, 16)
	M:mat("steel"):cyl(V(0, 0.36, 0.05), V(0, 0.36, 0.09), 0.066, 0.066, 16):cyl(V(0, 0.36, -0.17), V(0, 0.36, -0.21), 0.066, 0.066, 16)
	arms(M, V, V(0, -0.05, 0.01), nil)
end

-- launchers -------------------------------------------------------------------------------
-- o: from, to (z of front and back), r, body, cone (venturi radius), warhead {len, r, mat}, grips, sight
local function tube(id, o)
	A.SIGHT[id] = (o.eye or 0.09) + (if o.optic then 0.028 else 0.012)
	A.SIDE[id] = if o.optic then o.r + 0.03 else 0
	R[id] = function(M, _, V)
		local f, b, r = o.from, o.to, o.r
		M:mat(o.body or "gunmetal"):cyl(V(0, 0, b), V(0, 0, f), r, r, 18, "none"):cyl(V(0, 0, f), V(0, 0, b), r * 0.86, r * 0.86, 18, "none")
		M:lathe(V(0, 0, f), V(0, 0, 1), { { 0, r * 0.84 }, { 0, r * 1.14 }, { 0.03, r * 1.14 }, { 0.035, r } }, 18)
		if o.cone then
			M:lathe(V(0, 0, b - 0.02), V(0, 0, 1), { { 0, r }, { 0.06, o.cone }, { 0.14, o.cone * 1.1 }, { 0.14, o.cone * 0.98 }, { 0.04, r * 0.8 } }, 18)
		else
			M:lathe(V(0, 0, b - 0.035), V(0, 0, 1), { { 0, r }, { 0.005, r * 1.14 }, { 0.035, r * 1.14 }, { 0.035, r * 0.84 } }, 18)
		end
		M:mat(o.wrap or "wood")
		if o.wrap ~= false then
			M:cyl(V(0, 0, 0.24), V(0, 0, -0.06), r * 1.32, r * 1.32, 16)
		end
		M:mat("dark")
		for _, z in { 0.03, -0.14 } do
			M:at(V(0, -r - 0.05, z), { -10, 0, 0 }, function()
				M:box(V(0, 0, 0), V(0.027, 0.1, 0.038), { 0.9, 0.95 })
			end)
		end
		M:box(V(0, -r - 0.008, -0.06), V(0.03, 0.022, 0.24))
		if o.optic then
			M:box(V(-r - 0.03, 0.045, -0.05), V(0.045, 0.075, 0.08)):cyl(V(-r - 0.03, o.eye or 0.09, -0.16), V(-r - 0.03, o.eye or 0.09, 0.03), 0.02, 0.016, 12)
			M:mat("lens"):cyl(V(-r - 0.03, o.eye or 0.09, -0.163), V(-r - 0.03, o.eye or 0.09, -0.159), 0.017, 0.017, 12)
		end
		M:mat("gunmetal"):box(V(0, r + 0.03, f + 0.07), V(0.005, 0.06, 0.012)):box(V(0, r + 0.03, 0.0), V(0.02, 0.05, 0.01))
		if o.box then -- battery and electronics of a missile launcher
			M:mat("dark"):box(V(0, -r - 0.035, -0.24), V(0.05, 0.07, 0.13)):box(V(-r - 0.02, 0.03, -0.12), V(0.03, 0.07, 0.16))
			M:mat("canvas"):cyl(V(0, -r - 0.08, -0.24), V(0, -r - 0.15, -0.24), 0.028, 0.028, 12)
		end
		arms(M, V, V(0, -r - 0.05, 0.035), V(0, -r - 0.05, -0.135))
		local h = o.warhead
		if h then
			M:node("round", V(0, 0, 0))
			local k = h[1]
			M:mat(h[3] or "bomb"):lathe(V(0, 0, f - k), V(0, 0, 1), { { 0, 0.005 }, { k * 0.07, 0.012 }, { k * 0.42, h[2] }, { k * 0.62, h[2] }, { k * 0.86, r * 0.95 }, { k + 0.06, r * 0.8 } }, 18)
			M:mat("yellow"):cyl(V(0, 0, f - k * 0.57), V(0, 0, f - k * 0.52), h[2] * 1.01, h[2] * 1.01, 18, "none")
		end
	end
end
tube("RPG7", { from = -0.36, to = 0.45, r = 0.024, cone = 0.05, warhead = { 0.38, 0.046 }, optic = true, eye = 0.1 })
tube("M72", { from = -0.32, to = 0.36, r = 0.04, body = "canvas", wrap = false, eye = 0.1 })
tube("Pzf3", { from = -0.4, to = 0.44, r = 0.034, body = "canvas", wrap = false, warhead = { 0.42, 0.058, "canvas" }, optic = true, eye = 0.11 })
tube("PF98", { from = -0.56, to = 0.5, r = 0.062, body = "canvas", wrap = false, optic = true, eye = 0.13 })
tube("RPG29", { from = -0.6, to = 0.56, r = 0.054, body = "canvas", wrap = "dark", optic = true, eye = 0.12 })
tube("CarlGustaf", { from = -0.46, to = 0.42, r = 0.052, body = "canvas", wrap = "dark", cone = 0.085, optic = true, eye = 0.12 })
tube("FIM92", { from = -0.72, to = 0.62, r = 0.043, body = "canvas", wrap = false, box = true, eye = 0.1 })
tube("Javelin", { from = -0.6, to = 0.58, r = 0.066, body = "canvas", wrap = false, box = true, optic = true, eye = 0.13 })
tube("IglaS", { from = -0.74, to = 0.62, r = 0.041, body = "bomb", wrap = false, box = true, eye = 0.1 })

-- grenades ------------------------------------------------------------------------------------
R.Frag = function(M, _, V)
	M:mat("bomb"):ball(V(0, 0, 0), 0.032, 0.036, 0.032, 14)
	M:mat("steel"):cyl(V(0, 0.03, 0), V(0, 0.056, 0), 0.011, 0.009, 10):box(V(0.012, 0.03, 0), V(0.004, 0.06, 0.012))
	M:mat("yellow"):cyl(V(0, 0.018, 0), V(0, 0.022, 0), 0.029, 0.027, 14, "none")
end
R.Smoke = function(M, _, V)
	M:mat("podGrey"):cyl(V(0, -0.055, 0), V(0, 0.045, 0), 0.029, 0.029, 14)
	M:mat("white"):cyl(V(0, -0.01, 0), V(0, 0.008, 0), 0.0295, 0.0295, 14, "none")
	M:mat("steel"):cyl(V(0, 0.045, 0), V(0, 0.07, 0), 0.011, 0.009, 10):box(V(0.013, 0.03, 0), V(0.004, 0.07, 0.012))
end

return A
