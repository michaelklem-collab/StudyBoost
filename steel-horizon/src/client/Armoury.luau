--!nonstrict
-- Shapes of the hand-held weapons, in metres, muzzle toward -Z, bore on the axis y = 0.012.
-- Every gun is the same small set of parts with its own proportions, so they share one builder.
local A = { ROUND = {}, RECIPE = {}, SIGHT = {}, SIDE = {}, BARREL = { Minigun = -0.62 } } -- SIGHT, SIDE: where the eye goes when aiming; BARREL: z of the muzzle
local R = A.RECIPE
local Gear = require(game:GetService("ReplicatedStorage").Shared.Defs.Gear)

-- where the hands hold a weapon in first person (studs from the eye), pointing a little inward
A.HIP = {
	long = CFrame.new(0.74, -0.74, -2.05) * CFrame.Angles(math.rad(1.5), math.rad(4), math.rad(-3)),
	pistol = CFrame.new(0.52, -0.56, -2.0) * CFrame.Angles(math.rad(1), math.rad(3), 0),
	tube = CFrame.new(0.74, -0.62, -2.0) * CFrame.Angles(0, math.rad(2), 0),
	hammer = CFrame.new(0.78, -0.95, -1.9),
	melee = CFrame.new(0.8, -0.8, -1.7) * CFrame.Angles(math.rad(-38), math.rad(16), math.rad(-10)),
}

-- finishes: what the lists below call a surface, and the paint that goes on it
local PAINT = { gunmetal = "gunBody", dark = "gunDark", canvas = "gunTan", bomb = "gunOlive", wood = "gunWood" }

-- a bar along Z with its long edges cut off, so it catches the light like a moulded part
local function cham(M, x, y, z0, z1, w, h, c)
	local a, b = w / 2, h / 2
	c = math.min(c or 0.006, a * 0.9, b * 0.9)
	if M.simple then
		M:box(vector.create(x, y, (z0 + z1) / 2), vector.create(w, h, math.abs(z1 - z0)))
		return
	end
	M:prism({ { x - a + c, y - b }, { x + a - c, y - b }, { x + a, y - b + c }, { x + a, y + b - c }, { x + a - c, y + b }, { x - a + c, y + b }, { x - a, y + b - c }, { x - a, y - b + c } }, "z", math.min(z0, z1), math.max(z0, z1))
end

-- Parts that move by themselves in the first-person view: "mag", "bolt", "pump", "left" (the hand)
local function moving(M, name: string)
	if not M.bare then
		M:node(name)
	end
end

-- a gloved hand closed round something upright (grip) or lying along the barrel (fore)
local function arms(M, V, grip, fore)
	if M.bare then
		return -- the same weapon in somebody else's hands
	end
	-- right hand: palm behind the grip, three fingers round it, one on the trigger
	M:mat("sleeve"):cyl(grip + V(0.05, -0.085, 0.1), grip + V(0.2, -0.3, 0.44), 0.036, 0.05, 12)
	M:mat("gloveTrim"):cyl(grip + V(0.036, -0.066, 0.07), grip + V(0.056, -0.094, 0.115), 0.039, 0.041, 12)
	M:mat("glove"):ball(grip + V(0.012, -0.022, 0.036), 0.036, 0.046, 0.044, 12)
	for i = 0, 2 do
		cham(M, grip.x - 0.004, grip.y + 0.012 - i * 0.024, grip.z - 0.046, grip.z + 0.02, 0.05, 0.021, 0.007)
	end
	cham(M, grip.x + 0.02, grip.y + 0.034, grip.z - 0.075, grip.z + 0.016, 0.017, 0.019, 0.006)
	M:mat("gloveTrim")
	for i = 0, 2 do
		cham(M, grip.x + 0.022, grip.y + 0.012 - i * 0.024, grip.z - 0.036, grip.z - 0.014, 0.008, 0.015, 0.003)
	end
	if fore then -- left hand: under the handguard, fingers over the far side
		moving(M, "left")
		M:mat("sleeve"):cyl(fore + V(-0.05, -0.085, 0.06), fore + V(-0.28, -0.34, 0.3), 0.037, 0.052, 12)
		M:mat("gloveTrim"):cyl(fore + V(-0.036, -0.066, 0.042), fore + V(-0.06, -0.096, 0.074), 0.04, 0.042, 12)
		M:mat("glove"):ball(fore + V(-0.012, -0.034, 0.012), 0.042, 0.03, 0.05, 12)
		cham(M, fore.x - 0.036, fore.y - 0.002, fore.z - 0.026, fore.z + 0.012, 0.018, 0.056, 0.007) -- thumb
		for i = 0, 3 do
			local z = fore.z - 0.036 + i * 0.024
			cham(M, fore.x + 0.022, fore.y - 0.012, z, z + 0.021, 0.034, 0.034, 0.008)
			cham(M, fore.x + 0.035, fore.y + 0.012, z, z + 0.02, 0.014, 0.034, 0.005)
		end
		M:mat("gloveTrim")
		for i = 0, 3 do
			local z = fore.z - 0.033 + i * 0.024
			cham(M, fore.x + 0.042, fore.y - 0.004, z, z + 0.014, 0.006, 0.016, 0.002)
		end
		moving(M, "hull")
	end
end

-- mounting rail with its row of teeth
local function rail(M, V, y, z0, z1, w)
	w = w or 0.02
	M:mat("gunTop"):box(V(0, y, (z0 + z1) / 2), V(w * 0.8, 0.007, z1 - z0))
	if M.bare then
		M:box(V(0, y + 0.0055, (z0 + z1) / 2), V(w, 0.006, z1 - z0))
		return
	end
	local n = math.max(2, math.floor((z1 - z0) / 0.02))
	for i = 0, n - 1 do
		M:box(V(0, y + 0.0055, z0 + (i + 0.5) * (z1 - z0) / n), V(w, 0.006, (z1 - z0) / n * 0.55))
	end
end

-- o: rec {w, h, front z, back z}, barrel (z of the muzzle), r, hand {w, h, from, to, mat}, mag, stock, sight...
local SPEC = {}
local function gun(o)
	return function(M, _, V)
		M.fine = not M.bare
		local fine = M.fine -- small parts nobody sees on a soldier across the street
		local w, h, f, b = o.rec[1], o.rec[2], o.rec[3], o.rec[4]
		local body, fur, trim = PAINT[o.body or "gunmetal"], PAINT[o.fur or "dark"], o.trim or "gunAccent"
		-- receiver: painted lower half, darker upper half
		M:mat(body)
		cham(M, 0, -h * 0.2, f, b, w * 1.04, h * 0.62, 0.007)
		M:prism({ { f + 0.02, -h * 0.48 }, { f + 0.05, -h * 0.72 }, { f + 0.1, -h * 0.72 }, { f + 0.115, -h * 0.48 } }, "x", -w * 0.42, w * 0.42) -- magazine well
		M:mat(if body == "gunDark" then "gunBody" else "gunTop")
		cham(M, 0, h * 0.27, f + 0.004, b - 0.004, w * 0.94, h * 0.54, 0.009)
		M:mat("steel"):box(V(w / 2 - 0.001, h * 0.2, (f + b) / 2 - 0.01), V(0.006, h * 0.24, 0.062)) -- ejection port and bolt
		M:mat("gunBlack"):box(V(w / 2 - 0.0005, h * 0.36, (f + b) / 2 - 0.01), V(0.007, 0.005, 0.07))
		moving(M, "bolt")
		if o.bolt then -- worked by hand after every shot
			M:mat("steel"):cyl(V(0, h * 0.24, b - 0.1), V(0, h * 0.24, b + 0.012), 0.0105, 0.0105, 12):bar(V(w / 2 - 0.006, h * 0.24, b - 0.035), V(w / 2 + 0.05, -h * 0.12, b - 0.02), 0.0056, 0.0056)
			M:mat("gunBlack"):ball(V(w / 2 + 0.052, -h * 0.14, b - 0.02), 0.0125, 0.0125, 0.0125, 12)
		else
			M:mat("steel"):cyl(V(w / 2 - 0.004, h * 0.3, b - 0.06), V(w / 2 + 0.028, h * 0.3, b - 0.06), 0.0062, 0.0075, 10) -- charging handle
		end
		moving(M, "hull")
		if fine then
			for _, q in { { f + 0.03, -0.2 }, { b - 0.03, -0.18 }, { b - 0.075, -0.3 } } do
				M:cyl(V(-w * 0.54, h * q[2], q[1]), V(w * 0.54, h * q[2], q[1]), 0.0042, 0.0042, 8)
			end
			M:mat(trim):cyl(V(-w * 0.56, -h * 0.28, b - 0.105), V(-w * 0.5, -h * 0.28, b - 0.105), 0.0085, 0.0085, 10):box(V(-w * 0.56, -h * 0.28, b - 0.117), V(0.006, 0.006, 0.024)) -- selector
			M:mat("gunBlack"):box(V(-w * 0.53, -h * 0.12, f + 0.06), V(0.002, 0.012, 0.05)) -- maker's plate
		end
		-- barrel, gas tube, muzzle
		local r = (o.r or 0.009) * 1.12
		local m = o.barrel
		M:mat("gunBlack"):cyl(V(0, 0.012, f + 0.02), V(0, 0.012, f - 0.05), r * 1.7, r * 1.5, 14)
		M:mat("gunTop"):cyl(V(0, 0.012, f - 0.04), V(0, 0.012, m), r * 1.15, r, 14)
		if o.gas then
			M:cyl(V(0, 0.042, f), V(0, 0.042, o.gas), 0.0105, 0.0105, 12):box(V(0, 0.028, o.gas), V(0.024, 0.048, 0.03))
			M:mat("steel"):cyl(V(0, 0.042, o.gas - 0.014), V(0, 0.042, o.gas - 0.022), 0.008, 0.008, 10)
		end
		M:mat("gunBlack")
		if o.muzzle == "brake" then
			M:cyl(V(0, 0.012, m + 0.012), V(0, 0.012, m - 0.08), r * 2, r * 2, 14)
			M:mat("steel")
			for i = 0, 2 do
				M:box(V(0, 0.012, m - 0.016 - i * 0.021), V(r * 4.3, r * 1.3, 0.009))
			end
		elseif o.muzzle == "big" then -- the arrowhead of a .50
			M:prism({ { 0, m - 0.13 }, { 0.055, m - 0.03 }, { 0.055, m }, { 0.02, m }, { -0.02, m }, { -0.055, m }, { -0.055, m - 0.03 } }, "y", -0.012, 0.036)
			M:mat("steel"):box(V(0, 0.012, m - 0.045), V(0.07, 0.03, 0.008))
		elseif o.muzzle == "silencer" then
			M:cyl(V(0, 0.012, m + 0.02), V(0, 0.012, m - 0.2), 0.0205, 0.0205, 16)
			M:mat("gunTop"):cyl(V(0, 0.012, m + 0.005), V(0, 0.012, m - 0.012), 0.0222, 0.0222, 16):cyl(V(0, 0.012, m - 0.17), V(0, 0.012, m - 0.186), 0.0222, 0.0222, 16)
			M:mat(trim):cyl(V(0, 0.012, m - 0.022), V(0, 0.012, m - 0.028), 0.0212, 0.0212, 16)
		elseif o.muzzle == "can" then
			M:cyl(V(0, 0.012, m + 0.02), V(0, 0.012, m - 0.035), r * 1.8, r * 1.8, 14)
			M:mat("steel"):cyl(V(0, 0.012, m - 0.004), V(0, 0.012, m - 0.012), r * 1.86, r * 1.86, 14)
		else
			M:cyl(V(0, 0.012, m + 0.006), V(0, 0.012, m - 0.055), r * 1.65, r * 1.45, 14)
			M:mat("steel"):box(V(0, 0.012, m - 0.03), V(r * 3.4, r * 0.8, 0.026))
		end
		-- handguard: an eight-sided shell with slots, a ring at each end
		if o.hand then
			if o.pump then
				moving(M, "pump")
			end
			local hd = o.hand
			local y, mid = hd[6] or 0.012, (hd[3] + hd[4]) / 2
			local mat = PAINT[hd[5] or "dark"] or fur
			M:mat(mat)
			cham(M, 0, y, hd[3], hd[4], hd[1] * 1.04, hd[2], hd[2] * 0.26)
			M:mat(if mat == "gunDark" then "gunBody" else "gunTop")
			cham(M, 0, y, hd[4] - 0.012, hd[4] + 0.004, hd[1] * 1.1, hd[2] * 1.06, hd[2] * 0.28)
			cham(M, 0, y, hd[3] - 0.004, hd[3] + 0.01, hd[1] * 1.1, hd[2] * 1.06, hd[2] * 0.28)
			M:mat("gunBlack")
			local n = math.max(3, math.floor((hd[4] - hd[3]) / 0.045))
			for i = 1, n do
				local z = hd[3] + (hd[4] - hd[3]) * (i - 0.5) / n
				M:box(V(0, y + hd[2] * 0.06, z), V(hd[1] * 1.05, hd[2] * 0.2, 0.024))
				if fine and i % 2 == 1 then
					M:box(V(0, y - hd[2] * 0.42, z), V(hd[1] * 0.5, hd[2] * 0.18, 0.02))
				end
			end
			_ = mid
			moving(M, "hull")
		end
		-- magazine
		local g = o.mag
		local gm = g and (if g.mat then PAINT[g.mat] else if body == "gunTan" then "gunTan" else "gunDark")
		if g and g.kind ~= "tube" and not g.holes then
			moving(M, "mag")
		end
		M:mat(gm or "gunDark")
		if g and g.kind == "curve" then
			local function sweep(k0, k1, hw, deep)
				local rings = {}
				for i = 0, 7 do -- one swept piece, leaning further forward toward the floor plate
					local k = k0 + (k1 - k0) * i / 7
					local len = g.len * 0.88
					local a = math.atan(0.1 + 2 * k * g.bend * 9 / len)
					local y, z = -h / 2 + 0.01 - k * len, g.z - 0.1 * k * len - k * k * g.bend * 9
					local c, s = math.cos(a) * deep, -math.sin(a) * deep
					rings[i + 1] = { V(-hw, y + s, z + c), V(hw, y + s, z + c), V(hw, y - s, z - c), V(-hw, y - s, z - c) }
				end
				M:loft(rings)
			end
			sweep(0, 1, 0.0135, 0.032)
			if fine then
				M:mat("gunTop")
				sweep(0.25, 0.9, 0.0152, 0.02) -- pressed ribs
				sweep(0.25, 0.9, 0.0158, 0.005)
			end
			M:mat(trim)
			sweep(0.95, 1.03, 0.016, 0.035) -- floor plate
		elseif g and g.kind == "box" then
			M:at(V(0, -h / 2 - g.len / 2, g.z), { g.tilt or 0, 0, 0 }, function()
				local gw, gd = (g.w or 0.026) * 1.08, g.d or 0.062
				M:box(V(0, 0, 0), V(gw, g.len, gd))
				if fine then
					M:mat("gunTop")
					for i = -1, 1 do
						M:box(V(0, -g.len * 0.06, i * gd * 0.27), V(gw * 1.12, g.len * 0.62, gd * 0.09))
					end
				end
				M:mat(trim):box(V(0, -g.len / 2 + 0.005, 0), V(gw * 1.2, 0.011, gd * 1.08))
			end)
		elseif g and g.kind == "belt" then
			M:mat("gunOlive"):box(V(-0.02, -h / 2 - 0.066, g.z), V(0.09, 0.13, 0.13))
			M:mat("gunDark"):box(V(-0.02, -h / 2 - 0.006, g.z), V(0.096, 0.012, 0.136)):box(V(-0.02, -h / 2 - 0.066, g.z), V(0.094, 0.02, 0.134))
			M:mat("yellow")
			for i = 0, 6 do -- belt climbing into the feed tray
				M:cyl(V(-0.075 + i * 0.006, -0.05 + i * 0.013, g.z - 0.025), V(-0.075 + i * 0.006, -0.05 + i * 0.013, g.z + 0.03), 0.0062, 0.0062, 8)
			end
		elseif g and g.kind == "drum" then -- round drum under the gun, or a revolver's cylinder
			local y = -h / 2 - g.len * (g.drop or 0.9)
			M:cyl(V(0, y, g.z - g.w / 2), V(0, y, g.z + g.w / 2), g.len, g.len, 18)
			M:mat("gunTop"):cyl(V(0, y, g.z - g.w / 2 - 0.006), V(0, y, g.z + g.w / 2 + 0.006), g.len * 0.62, g.len * 0.62, 16)
			M:mat(trim):cyl(V(0, y, g.z - g.w / 2 - 0.009), V(0, y, g.z + g.w / 2 + 0.009), g.len * 0.24, g.len * 0.24, 12)
			for i = 0, (g.holes or 0) - 1 do
				local a = i / g.holes * math.pi * 2
				M:mat("yellow"):cyl(V(math.cos(a) * g.len * 0.66, y + math.sin(a) * g.len * 0.66, g.z - g.w / 2 - 0.01), V(math.cos(a) * g.len * 0.66, y + math.sin(a) * g.len * 0.66, g.z - g.w / 2), g.len * 0.24, g.len * 0.24, 10)
			end
		elseif g and g.kind == "helix" then -- long magazine lying under the barrel
			M:cyl(V(0, -h / 2 - 0.026, g.z), V(0, -h / 2 - 0.026, g.z - g.len), 0.034, 0.034, 16)
			M:mat(trim):cyl(V(0, -h / 2 - 0.026, g.z - g.len), V(0, -h / 2 - 0.026, g.z - g.len - 0.012), 0.036, 0.03, 16)
		elseif g and g.kind == "tube" then
			M:mat("gunTop"):cyl(V(0, -0.018, f), V(0, -0.018, o.barrel + 0.08), 0.0145, 0.0145, 14)
			M:mat(trim):cyl(V(0, -0.018, o.barrel + 0.08), V(0, -0.018, o.barrel + 0.066), 0.0155, 0.0155, 14)
			for i = 0, 3 do -- spare shells on the receiver
				M:mat("red"):cyl(V(-w / 2 - 0.009, -0.018, f + 0.06 + i * 0.022), V(-w / 2 - 0.009, 0.03, f + 0.06 + i * 0.022), 0.0088, 0.0088, 10)
				M:mat("yellow"):cyl(V(-w / 2 - 0.009, -0.03, f + 0.06 + i * 0.022), V(-w / 2 - 0.009, -0.016, f + 0.06 + i * 0.022), 0.0092, 0.0092, 10)
			end
		end
		moving(M, "hull")
		-- pistol grip and trigger guard
		local gz = o.grip or 0.09
		local gy = -h / 2
		M:mat(PAINT[o.gripMat or "dark"])
		M:prism({ { gz - 0.03, gy + 0.012 }, { gz + 0.026, gy + 0.012 }, { gz + 0.034, gy - 0.02 }, { gz + 0.056, gy - 0.092 }, { gz + 0.008, gy - 0.098 }, { gz - 0.008, gy - 0.046 }, { gz - 0.022, gy - 0.022 } }, "x", -0.0155, 0.0155)
		M:mat("gunTop"):box(V(0, gy - 0.03, gz - 0.056), V(0.012, 0.005, 0.07)):box(V(0, gy - 0.014, gz - 0.09), V(0.012, 0.034, 0.005))
		M:mat("steel"):box(V(0, gy - 0.012, gz - 0.05), V(0.006, 0.026, 0.007))
		-- stock
		local s = o.stock
		local sm = PAINT[s and s.mat or ""] or fur
		M:mat(sm)
		if s and s.kind == "solid" then
			M:prism({ { b - 0.01, h * 0.34 }, { b + 0.05, h * 0.2 }, { s.to - 0.02, h * 0.34 }, { s.to, h * 0.3 }, { s.to, -0.105 }, { s.to - 0.03, -0.108 }, { b + 0.06, -h * 0.6 }, { b - 0.01, -h * 0.5 } }, "x", -w * 0.44, w * 0.44)
			M:mat(if sm == "gunDark" then "gunBody" else "gunTop")
			cham(M, 0, h * 0.36, b + 0.09, s.to - 0.03, w * 0.7, 0.016, 0.006) -- cheek rest
			M:mat("rubber"):box(V(0, -0.038, s.to + 0.008), V(w * 0.96, 0.142, 0.018))
			if fine then
				M:mat("gunBlack"):box(V(0, -0.062, s.to - 0.055), V(w * 0.9, 0.014, 0.036)) -- sling slot
			end
		elseif s and s.kind == "tube" then
			M:mat("gunTop"):cyl(V(0, 0.004, b - 0.01), V(0, 0.004, s.to - 0.03), 0.0145, 0.0145, 14)
			M:mat("gunBlack")
			for i = 0, 3 do
				M:cyl(V(0, 0.004, b + 0.018 + i * 0.02), V(0, 0.004, b + 0.026 + i * 0.02), 0.0155, 0.0155, 12)
			end
			M:mat(sm):prism({ { s.to - 0.15, 0.024 }, { s.to - 0.02, 0.032 }, { s.to, 0.028 }, { s.to, -0.1 }, { s.to - 0.04, -0.1 }, { s.to - 0.1, -0.045 }, { s.to - 0.15, -0.02 } }, "x", -0.0195, 0.0195)
			M:mat(if sm == "gunDark" then "gunBody" else "gunTop"):prism({ { s.to - 0.13, 0.01 }, { s.to - 0.03, 0.014 }, { s.to - 0.03, -0.05 }, { s.to - 0.075, -0.026 }, { s.to - 0.13, -0.008 } }, "x", -0.0215, 0.0215)
			M:mat("rubber"):box(V(0, -0.037, s.to + 0.007), V(0.041, 0.138, 0.016))
		elseif s and s.kind == "frame" then -- cut-out marksman or paratrooper stock
			cham(M, 0, 0.002, b - 0.01, s.to, w * 0.84, 0.032, 0.007)
			M:box(V(0, -0.045, s.to - 0.012), V(w * 0.88, 0.136, 0.028))
			M:bar(V(0, -0.1, s.to - 0.02), V(0, gy - 0.05, gz + 0.03), 0.0145, 0.0145)
			M:mat(if sm == "gunDark" then "gunBody" else "gunTop")
			cham(M, 0, 0.032, b + 0.05, s.to - 0.02, w * 0.74, 0.03, 0.008)
			M:mat("rubber"):box(V(0, -0.045, s.to + 0.007), V(w * 0.94, 0.142, 0.014))
		end
		-- sights
		local e = o.eye or 0.074
		local zc = (f + b) / 2
		if o.sight == "optic" or o.sight == "scope" then
			rail(M, V, h / 2 + 0.008, f + 0.01, b - 0.012, w * 0.6)
		end
		if o.sight == "carry" then
			M:mat("gunDark")
			cham(M, 0, e - 0.012, f + 0.02, b - 0.06, 0.016, 0.014, 0.004)
			M:box(V(0, e - 0.034, f + 0.03), V(0.016, 0.05, 0.022)):box(V(0, e - 0.034, b - 0.07), V(0.016, 0.05, 0.022))
		elseif o.sight == "optic" then -- a red dot in an open frame: nothing in it may hide the target
			M:mat("gunDark"):box(V(0, (h / 2 + e - 0.024) / 2 + 0.005, zc), V(0.034, math.max(e - 0.024 - h / 2, 0.004), 0.08))
			for q = -1, 1, 2 do
				M:box(V(q * 0.0265, e - 0.002, zc), V(0.006, 0.054, 0.046))
			end
			M:box(V(0, e - 0.0255, zc), V(0.056, 0.007, 0.05))
			M:mat("gunBody"):box(V(0, e + 0.0265, zc), V(0.059, 0.006, 0.054))
			M:mat(trim):cyl(V(0.029, e - 0.014, zc), V(0.037, e - 0.014, zc), 0.0085, 0.0085, 12) -- brightness knob
			if not M.simple then
				M:mat("lampRed"):ball(V(0, e, zc), 0.002, 0.002, 0.002, 8)
			end
		elseif o.sight == "scope" then
			local z = zc + 0.01
			M:mat("gunDark"):cyl(V(0, e, z - 0.13), V(0, e, z + 0.13), 0.0175, 0.0175, 16)
			M:cyl(V(0, e, z - 0.215), V(0, e, z - 0.13), 0.03, 0.0195, 16):cyl(V(0, e, z + 0.12), V(0, e, z + 0.185), 0.0195, 0.026, 16)
			M:mat("gunBody"):cyl(V(0, e, z - 0.016), V(0, e, z + 0.016), 0.0205, 0.0205, 16):cyl(V(0, e, z), V(0, e + 0.036, z), 0.0125, 0.0125, 12):cyl(V(0, e, z), V(0.036, e, z), 0.0125, 0.0125, 12)
			M:cyl(V(0, e, z - 0.215), V(0, e, z - 0.203), 0.0318, 0.0318, 16)
			M:box(V(0, (h / 2 + e) / 2, z - 0.07), V(0.022, e - h / 2, 0.024)):box(V(0, (h / 2 + e) / 2, z + 0.07), V(0.022, e - h / 2, 0.024))
			M:mat(trim):cyl(V(0, e + 0.036, z), V(0, e + 0.04, z), 0.0085, 0.0085, 10)
			M:mat("lens"):cyl(V(0, e, z - 0.219), V(0, e, z - 0.214), 0.026, 0.026, 16):cyl(V(0, e, z + 0.184), V(0, e, z + 0.188), 0.022, 0.022, 16)
		else
			M:mat("gunDark"):box(V(0, (h / 2 + e) / 2 - 0.004, f + 0.03), V(0.024, e - h / 2 - 0.006, 0.052)):box(V(0.0085, e - 0.002, f + 0.05), V(0.007, 0.012, 0.007)):box(V(-0.0085, e - 0.002, f + 0.05), V(0.007, 0.012, 0.007))
		end
		if not o.scopeOnly then
			local fz = o.post or (o.barrel + 0.05)
			M:mat("gunDark"):box(V(0, (e + 0.012) / 2, fz), V(0.009, e - 0.018, 0.018)):box(V(0, e - 0.006, fz), V(0.003, 0.014, 0.003))
			M:box(V(0.013, e - 0.01, fz), V(0.004, 0.026, 0.012)):box(V(-0.013, e - 0.01, fz), V(0.004, 0.026, 0.012))
			if fine and not M.simple then
				M:mat("lampGreen"):ball(V(0, e - 0.001, fz + 0.003), 0.0016, 0.0016, 0.0016, 6)
			end
		end
		-- attachments from the armoury
		if o.loop and g then -- a pull loop under the magazine
			local y = -h / 2 - (g.len or 0.1) * (if g.kind == "drum" then 1.9 else 0.95)
			M:mat(trim):box(V(0, y - 0.014, g.z - 0.02), V(0.008, 0.03, 0.05)):box(V(0, y - 0.03, g.z - 0.02), V(0.012, 0.008, 0.062))
		end
		if o.foregrip then
			local z = o.fore or (f - 0.12)
			local y = if o.hand then (o.hand[6] or 0.012) - o.hand[2] / 2 else -0.02
			M:mat("gunDark"):cyl(V(0, y + 0.004, z - 0.07), V(0, y - 0.082, z - 0.055), 0.0155, 0.018, 12):box(V(0, y, z - 0.07), V(0.03, 0.014, 0.05))
			M:mat(trim):cyl(V(0, y - 0.082, z - 0.055), V(0, y - 0.09, z - 0.054), 0.019, 0.017, 12)
		end
		if o.laser then
			local z = if o.hand then o.hand[3] + 0.04 else f - 0.05
			local x = (if o.hand then o.hand[1] else w) / 2 + 0.013
			M:mat("gunDark"):box(V(x, 0.014, z), V(0.024, 0.026, 0.07))
			M:mat("lampRed"):cyl(V(x, 0.014, z - 0.034), V(x, 0.014, z - 0.04), 0.0075, 0.0075, 10)
		end
		if o.bipod then
			local bz = o.bipod
			M:mat("gunTop"):box(V(0, -0.006, bz), V(0.034, 0.02, 0.03)):bar(V(0.012, -0.006, bz), V(0.028, -0.016, bz + 0.22), 0.0072, 0.0072):bar(V(-0.012, -0.006, bz), V(-0.028, -0.016, bz + 0.22), 0.0072, 0.0072)
			M:mat("rubber"):box(V(0.028, -0.016, bz + 0.225), V(0.018, 0.018, 0.022)):box(V(-0.028, -0.016, bz + 0.225), V(0.018, 0.018, 0.022))
		end
		if o.rail and o.hand then
			rail(M, V, (o.hand[6] or 0.012) + o.hand[2] / 2 + 0.002, o.hand[3] + 0.01, o.hand[4], 0.02)
		end
		arms(M, V, V(0, gy - 0.045, gz + 0.005), V(0, (if o.hand then (o.hand[6] or 0.012) - o.hand[2] / 2 + 0.01 else -0.02), o.fore or (f - 0.12)))
	end
end
local function long(id, o)
	A.SIGHT[id], A.BARREL[id] = o.eye or 0.074, o.barrel
	SPEC[id] = { make = gun, o = o }
	R[id] = gun(o)
end

long("AK74", { rec = { 0.036, 0.062, -0.12, 0.13 }, barrel = -0.52, gas = -0.34, muzzle = "brake", hand = { 0.044, 0.056, -0.33, -0.13, "dark", 0.018 }, mag = { kind = "curve", z = -0.055, len = 0.2, bend = 0.006 }, stock = { kind = "solid", to = 0.37 }, eye = 0.076, post = -0.47 })
long("AKM", { rec = { 0.036, 0.062, -0.12, 0.13 }, barrel = -0.54, gas = -0.34, fur = "wood", gripMat = "wood", hand = { 0.046, 0.058, -0.33, -0.13, "wood", 0.018 }, mag = { kind = "curve", z = -0.055, len = 0.21, bend = 0.0095, mat = "gunmetal" }, stock = { kind = "solid", to = 0.37, mat = "wood" }, eye = 0.076, post = -0.49 })
long("M4A1", { trim = "gunSky", rec = { 0.034, 0.066, -0.1, 0.1 }, barrel = -0.5, hand = { 0.054, 0.054, -0.31, -0.1, "dark" }, mag = { kind = "curve", z = -0.05, len = 0.17, bend = 0.003, mat = "gunmetal" }, stock = { kind = "tube", to = 0.34 }, sight = "optic", eye = 0.082, post = -0.33, rail = 0.044 })
long("G36", { trim = "gunLime", rec = { 0.044, 0.07, -0.12, 0.13 }, body = "dark", barrel = -0.54, hand = { 0.052, 0.058, -0.36, -0.12, "dark" }, mag = { kind = "curve", z = -0.05, len = 0.18, bend = 0.005 }, stock = { kind = "frame", to = 0.36 }, sight = "optic", eye = 0.094, scopeOnly = true })
long("QBZ95", { trim = "gunRed", rec = { 0.044, 0.078, -0.1, 0.3 }, body = "dark", barrel = -0.42, hand = { 0.05, 0.06, -0.27, -0.1, "dark" }, mag = { kind = "curve", z = 0.17, len = 0.17, bend = 0.004 }, grip = 0.03, sight = "carry", eye = 0.098, post = -0.24, fore = -0.18 })
long("MP5", { trim = "gunLime", rec = { 0.034, 0.058, -0.12, 0.12 }, barrel = -0.3, r = 0.008, muzzle = "can", hand = { 0.046, 0.052, -0.27, -0.11, "dark" }, mag = { kind = "curve", z = -0.05, len = 0.2, bend = 0.004, mat = "gunmetal" }, stock = { kind = "solid", to = 0.32 }, eye = 0.068, post = -0.25, fore = -0.19 })
long("M1014", { rec = { 0.036, 0.062, -0.12, 0.13 }, barrel = -0.62, r = 0.0125, muzzle = "can", hand = { 0.05, 0.056, -0.36, -0.14, "dark", -0.004 }, mag = { kind = "tube" }, stock = { kind = "tube", to = 0.36 }, eye = 0.066, post = -0.56, fore = -0.25 })
long("M870", { pump = true, rec = { 0.036, 0.058, -0.1, 0.13 }, barrel = -0.58, r = 0.0125, fur = "wood", gripMat = "wood", hand = { 0.05, 0.05, -0.36, -0.19, "wood", -0.016 }, mag = { kind = "tube" }, stock = { kind = "solid", to = 0.4, mat = "wood" }, eye = 0.062, post = -0.53, fore = -0.27 })
long("M16A4", { trim = "gunSky", rec = { 0.034, 0.066, -0.1, 0.11 }, body = "dark", barrel = -0.6, muzzle = "brake", hand = { 0.054, 0.056, -0.38, -0.1, "dark" }, mag = { kind = "curve", z = -0.05, len = 0.18, bend = 0.003, mat = "gunmetal" }, stock = { kind = "solid", to = 0.38 }, sight = "carry", eye = 0.096, post = -0.4, rail = 0.044 })
long("PKM", { rec = { 0.05, 0.076, -0.16, 0.16 }, barrel = -0.68, r = 0.011, gas = -0.42, fur = "wood", gripMat = "wood", mag = { kind = "belt", z = -0.02 }, stock = { kind = "frame", to = 0.42, mat = "wood" }, eye = 0.086, post = -0.62, bipod = -0.46, fore = -0.26 })
long("M249", { rec = { 0.05, 0.078, -0.14, 0.15 }, barrel = -0.6, r = 0.011, gas = -0.36, hand = { 0.056, 0.05, -0.34, -0.14, "dark", 0.0 }, mag = { kind = "belt", z = -0.02 }, stock = { kind = "solid", to = 0.38 }, eye = 0.088, post = -0.54, bipod = -0.36, fore = -0.24 })
long("MG3Foot", { rec = { 0.052, 0.074, -0.15, 0.18 }, barrel = -0.68, r = 0.011, muzzle = "can", hand = { 0.05, 0.05, -0.58, -0.15, "gunmetal" }, mag = { kind = "belt", z = -0.03 }, stock = { kind = "solid", to = 0.42 }, eye = 0.084, post = -0.6, bipod = -0.5, fore = -0.26 })
long("SVD", { rec = { 0.036, 0.062, -0.14, 0.13 }, barrel = -0.72, gas = -0.44, hand = { 0.044, 0.056, -0.4, -0.14, "wood", 0.018 }, mag = { kind = "box", z = -0.06, len = 0.09, d = 0.075 }, stock = { kind = "frame", to = 0.42, mat = "wood" }, sight = "scope", eye = 0.098, post = -0.66 })
long("M82", { trim = "gunSky", rec = { 0.054, 0.082, -0.24, 0.2 }, barrel = -0.84, r = 0.015, muzzle = "big", mag = { kind = "box", z = -0.03, len = 0.12, w = 0.036, d = 0.13 }, stock = { kind = "frame", to = 0.36, mat = "gunmetal" }, sight = "scope", eye = 0.112, scopeOnly = true, hand = { 0.046, 0.06, -0.46, -0.22, "gunmetal" }, bipod = -0.34, rail = 0.052, fore = -0.28 })

long("AK12", { trim = "gunRed", rec = { 0.036, 0.062, -0.12, 0.13 }, barrel = -0.52, gas = -0.34, muzzle = "brake", hand = { 0.046, 0.058, -0.34, -0.13, "dark", 0.018 }, mag = { kind = "curve", z = -0.055, len = 0.2, bend = 0.006 }, stock = { kind = "tube", to = 0.36 }, sight = "optic", eye = 0.084, post = -0.47, rail = 0.05 })
long("HK416", { trim = "gunSky", rec = { 0.036, 0.066, -0.1, 0.1 }, body = "dark", barrel = -0.46, hand = { 0.052, 0.058, -0.34, -0.1, "dark" }, mag = { kind = "curve", z = -0.05, len = 0.17, bend = 0.003 }, stock = { kind = "tube", to = 0.34 }, sight = "optic", eye = 0.084, scopeOnly = true, rail = 0.044 })
long("SCARH", { rec = { 0.044, 0.074, -0.18, 0.12 }, body = "canvas", fur = "canvas", barrel = -0.5, r = 0.011, muzzle = "brake", hand = { 0.05, 0.06, -0.32, -0.17, "canvas" }, mag = { kind = "box", z = -0.05, len = 0.13, d = 0.075, tilt = -6 }, stock = { kind = "solid", to = 0.36, mat = "canvas" }, sight = "optic", eye = 0.09, scopeOnly = true, rail = 0.05 })
long("G3A3", { rec = { 0.04, 0.062, -0.14, 0.14 }, barrel = -0.58, fur = "canvas", gripMat = "canvas", hand = { 0.046, 0.052, -0.4, -0.15, "canvas" }, mag = { kind = "box", z = -0.06, len = 0.14, d = 0.07 }, stock = { kind = "solid", to = 0.4, mat = "canvas" }, eye = 0.074, post = -0.5 })
long("MP7", { trim = "gunLime", rec = { 0.04, 0.066, -0.13, 0.08 }, body = "dark", barrel = -0.24, r = 0.008, muzzle = "can", mag = { kind = "box", z = 0.045, len = 0.2, d = 0.04, w = 0.024 }, grip = 0.05, stock = { kind = "tube", to = 0.28 }, sight = "optic", eye = 0.08, scopeOnly = true, fore = -0.12 })
long("Bizon", { rec = { 0.036, 0.062, -0.12, 0.13 }, barrel = -0.36, r = 0.009, hand = { 0.044, 0.04, -0.26, -0.13, "dark", 0.024 }, mag = { kind = "helix", z = -0.08, len = 0.26, mat = "dark" }, stock = { kind = "frame", to = 0.34 }, eye = 0.074, post = -0.31 })
long("Saiga12", { rec = { 0.04, 0.066, -0.12, 0.13 }, barrel = -0.54, r = 0.0135, gas = -0.34, muzzle = "can", hand = { 0.048, 0.06, -0.33, -0.13, "dark", 0.018 }, mag = { kind = "drum", z = -0.055, len = 0.07, w = 0.05 }, stock = { kind = "solid", to = 0.37 }, eye = 0.08, post = -0.48 })
long("RPK", { rec = { 0.038, 0.064, -0.12, 0.14 }, barrel = -0.66, r = 0.011, gas = -0.38, fur = "wood", gripMat = "wood", hand = { 0.048, 0.06, -0.34, -0.13, "wood", 0.018 }, mag = { kind = "drum", z = -0.055, len = 0.066, w = 0.06, mat = "gunmetal" }, stock = { kind = "solid", to = 0.4, mat = "wood" }, eye = 0.08, post = -0.6, bipod = -0.5 })
long("M240Foot", { rec = { 0.054, 0.082, -0.18, 0.16 }, barrel = -0.7, r = 0.012, gas = -0.42, muzzle = "can", hand = { 0.056, 0.044, -0.34, -0.18, "dark", -0.01 }, mag = { kind = "belt", z = -0.03 }, stock = { kind = "solid", to = 0.42 }, eye = 0.09, post = -0.62, bipod = -0.44, fore = -0.26 })
long("M110", { rec = { 0.038, 0.07, -0.12, 0.12 }, body = "canvas", barrel = -0.66, r = 0.011, muzzle = "can", hand = { 0.054, 0.056, -0.42, -0.12, "canvas" }, mag = { kind = "box", z = -0.05, len = 0.12, d = 0.075 }, stock = { kind = "solid", to = 0.38, mat = "canvas" }, sight = "scope", eye = 0.1, scopeOnly = true, bipod = -0.4, rail = 0.046 })
long("QBU88", { trim = "gunRed", rec = { 0.044, 0.078, -0.12, 0.3 }, body = "dark", barrel = -0.54, hand = { 0.048, 0.056, -0.3, -0.12, "dark" }, mag = { kind = "box", z = 0.17, len = 0.1, d = 0.07 }, grip = 0.03, sight = "scope", eye = 0.112, scopeOnly = true, bipod = -0.34, fore = -0.2 })
long("G22", { bolt = true, rec = { 0.046, 0.07, -0.16, 0.18 }, body = "bomb", fur = "bomb", barrel = -0.86, r = 0.013, muzzle = "brake", hand = { 0.05, 0.05, -0.34, -0.16, "bomb", -0.01 }, mag = { kind = "box", z = -0.03, len = 0.07, w = 0.03, d = 0.09 }, stock = { kind = "solid", to = 0.42, mat = "bomb" }, sight = "scope", eye = 0.11, scopeOnly = true, bipod = -0.36 })
long("MGL", { rec = { 0.03, 0.05, -0.02, 0.13 }, body = "dark", barrel = -0.42, r = 0.026, muzzle = "can", mag = { kind = "drum", z = -0.09, len = 0.078, w = 0.13, drop = -0.1, holes = 6 }, stock = { kind = "tube", to = 0.36 }, sight = "optic", eye = 0.12, scopeOnly = true, fore = -0.26 })
-- six barrels round one axle, held low by a carrying handle
A.SIGHT.Minigun = 0.13
R.Minigun = function(M, _, V)
	M:mat("gunBody"):cyl(V(0, 0, 0.22), V(0, 0, 0.0), 0.062, 0.062, 16):cyl(V(0, 0, 0.3), V(0, 0, 0.22), 0.04, 0.055, 14)
	M:mat("gunDark"):box(V(0.0, -0.075, 0.12), V(0.07, 0.07, 0.17)):box(V(0, 0.09, 0.1), V(0.02, 0.02, 0.2)):box(V(0, 0.075, 0.19), V(0.02, 0.04, 0.02)):box(V(0, 0.075, 0.01), V(0.02, 0.04, 0.02))
	M:mat("steel")
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		local x, y = math.cos(a) * 0.036, math.sin(a) * 0.036
		M:cyl(V(x, y, 0), V(x, y, -0.62), 0.0115, 0.0115, 8)
	end
	M:mat("gunTop")
	for _, z in { -0.08, -0.34, -0.58 } do
		M:cyl(V(0, 0, z), V(0, 0, z - 0.024), 0.055, 0.055, 16)
	end
	M:mat("gunAccent"):cyl(V(0, 0, 0.03), V(0, 0, 0.05), 0.064, 0.064, 16)
	M:mat("gunOlive"):box(V(-0.1, -0.07, 0.13), V(0.1, 0.14, 0.16)) -- ammunition box
	M:mat("yellow")
	for i = 0, 5 do
		M:cyl(V(-0.055 + i * 0.008, 0.0 - i * 0.004, 0.09), V(-0.055 + i * 0.008, 0.0 - i * 0.004, 0.16), 0.007, 0.007, 6)
	end
	M:mat("gunDark"):box(V(0, -0.14, 0.2), V(0.03, 0.09, 0.04))
	arms(M, V, V(0, -0.14, 0.205), V(0, 0.1, 0.06))
end

-- pistols ---------------------------------------------------------------------------------
local function hand(o)
	local len, grip, slide, body, trim = o.len, o.grip, o.slide, o.body, o.trim
	return function(M, _, V)
		local top, low = PAINT[slide or "gunmetal"] or slide, PAINT[body or "dark"] or body
		moving(M, "bolt")
		M:mat(top)
		cham(M, 0, 0.017, 0.05 - len, 0.05, 0.027, 0.031, 0.006)
		M:mat("steel"):cyl(V(0, 0.018, 0.052 - len), V(0, 0.018, 0.04 - len), 0.0078, 0.0078, 12):box(V(0.0125, 0.024, -0.02), V(0.004, 0.012, 0.036))
		M:mat("gunBlack")
		for i = 0, 5 do -- slide serrations
			M:box(V(0, 0.017, 0.04 - i * 0.0065), V(0.0285, 0.022, 0.0025))
		end
		moving(M, "hull")
		M:mat(low)
		cham(M, 0, -0.007, 0.056 - len, 0.052, 0.024, 0.02, 0.005)
		M:box(V(0, -0.018, 0.09 - len), V(0.016, 0.008, 0.05)) -- rail for a lamp
		M:prism({ { -0.012, -0.012 }, { 0.046, -0.012 }, { 0.05, -0.03 }, { 0.044 + grip * 0.24, -0.012 - grip }, { -0.006 + grip * 0.24, -0.016 - grip }, { -0.002, -0.05 } }, "x", -0.0145, 0.0145)
		M:mat(if low == "gunDark" then "gunBody" else "gunDark"):prism({ { 0.004, -0.032 }, { 0.038, -0.032 }, { 0.036 + grip * 0.2, -0.006 - grip }, { 0.004 + grip * 0.2, -0.008 - grip } }, "x", -0.0162, 0.0162) -- grip panels
		moving(M, "mag")
		M:mat(trim or "gunAccent"):box(V(0, -0.017 - grip, 0.02 + grip * 0.24), V(0.03, 0.007, 0.054))
		M:mat("gunBlack"):box(V(0, -0.03 - grip * 0.5, 0.02 + grip * 0.12), V(0.02, grip * 0.9, 0.03)) -- the magazine itself, inside the grip
		if o.ext then
			M:box(V(0, -0.034 - grip, 0.02 + grip * 0.28), V(0.024, 0.034, 0.046))
		end
		if o.loop then
			M:mat("gunAccent"):box(V(0, -0.03 - grip, 0.02 + grip * 0.28), V(0.014, 0.026, 0.05))
		end
		moving(M, "hull")
		M:mat("gunTop"):box(V(0, -0.045, -0.034), V(0.011, 0.005, 0.052)):box(V(0, -0.029, -0.059), V(0.011, 0.034, 0.005))
		M:mat("steel"):box(V(0, -0.026, -0.022), V(0.006, 0.022, 0.006))
		M:mat("gunBlack"):box(V(0, 0.036, 0.062 - len), V(0.004, 0.011, 0.011)):box(V(0.007, 0.036, 0.04), V(0.006, 0.011, 0.009)):box(V(-0.007, 0.036, 0.04), V(0.006, 0.011, 0.009))
		if not M.bare and not M.simple then
			M:mat("lampGreen"):ball(V(0, 0.0395, 0.0685 - len), 0.0014, 0.0014, 0.0014, 6)
		end
		if o.muzzle == "silencer" then
			M:mat("gunBlack"):cyl(V(0, 0.018, 0.05 - len), V(0, 0.018, -0.09 - len), 0.0165, 0.0165, 16)
			M:mat("gunTop"):cyl(V(0, 0.018, 0.045 - len), V(0, 0.018, 0.035 - len), 0.018, 0.018, 16)
		elseif o.muzzle == "brake" then
			M:mat("gunBlack"):box(V(0, 0.016, 0.03 - len), V(0.027, 0.03, 0.042))
			M:mat("steel"):box(V(0, 0.018, 0.028 - len), V(0.029, 0.012, 0.01))
		end
		arms(M, V, V(0, -0.052, 0.03), V(-0.012, -0.066, 0.004))
	end
end
local function pistol(id, len, grip, slide, body, trim)
	A.SIGHT[id], A.BARREL[id] = 0.042, 0.05 - len
	local o = { len = len, grip = grip, slide = slide, body = body, trim = trim }
	SPEC[id] = { make = hand, o = o, pistol = true }
	R[id] = hand(o)
end
pistol("Makarov", 0.16, 0.086)
pistol("M9", 0.21, 0.1, "gunmetal", "gunmetal")
pistol("P8", 0.19, 0.098)
pistol("QSZ92", 0.19, 0.096)
pistol("G18", 0.21, 0.104, "dark", "dark", "gunLime")
pistol("DEagle", 0.26, 0.11, "steel", "gunPale")

-- the hammer: a big wooden mallet head with steel faces, swung about the grip
A.SIGHT.Hammer = 0.05
R.Hammer = function(M, _, V)
	M:mat("gunWood"):cyl(V(0, -0.12, 0.02), V(0, 0.34, -0.06), 0.017, 0.02, 12)
	M:mat("rubber"):cyl(V(0, -0.13, 0.022), V(0, 0.02, -0.004), 0.023, 0.023, 12)
	M:mat("gunAccent"):cyl(V(0, 0.36, 0.05), V(0, 0.36, -0.17), 0.058, 0.058, 16)
	M:mat("gunDark"):cyl(V(0, 0.36, -0.04), V(0, 0.36, -0.08), 0.0605, 0.0605, 16)
	M:mat("steel"):cyl(V(0, 0.36, 0.05), V(0, 0.36, 0.09), 0.066, 0.066, 16):cyl(V(0, 0.36, -0.17), V(0, 0.36, -0.21), 0.066, 0.066, 16)
	arms(M, V, V(0, -0.05, 0.01), nil)
end

-- blades, held upright; the edge looks forward
local function blade(id, build)
	A.SIGHT[id] = 0.05
	R[id] = function(M, _, V)
		build(M, V)
		arms(M, V, V(0, -0.05, 0.005), nil)
	end
end
blade("Knife", function(M, V)
	M:mat("gunDark"):cyl(V(0, -0.11, 0.01), V(0, 0.015, 0), 0.0155, 0.014, 12)
	M:mat("gunAccent"):cyl(V(0, -0.115, 0.01), V(0, -0.1, 0.01), 0.018, 0.018, 12)
	M:mat("gunBlack"):box(V(0, 0.02, 0), V(0.02, 0.01, 0.062))
	M:mat("steel"):prism({ { 0.016, 0.025 }, { 0.016, 0.17 }, { -0.004, 0.215 }, { -0.018, 0.17 }, { -0.018, 0.025 } }, "x", -0.0025, 0.0025)
	M:mat("gunTop"):box(V(0, 0.09, 0.006), V(0.0062, 0.11, 0.007))
end)
blade("Machete", function(M, V)
	M:mat("gunWood"):cyl(V(0, -0.12, 0.012), V(0, 0.02, 0), 0.0165, 0.015, 12)
	M:mat("gunAccent"):cyl(V(0, -0.128, 0.013), V(0, -0.112, 0.012), 0.02, 0.02, 12)
	M:mat("steel"):prism({ { 0.014, 0.02 }, { 0.016, 0.4 }, { -0.018, 0.44 }, { -0.05, 0.36 }, { -0.024, 0.02 } }, "x", -0.0025, 0.0025)
	M:mat("gunBody"):prism({ { 0.018, 0.03 }, { 0.019, 0.39 }, { 0.008, 0.4 }, { 0.006, 0.03 } }, "x", -0.004, 0.004)
end)
blade("Spade", function(M, V)
	M:mat("gunWood"):cyl(V(0, -0.14, 0.012), V(0, 0.24, -0.004), 0.0165, 0.0165, 12)
	M:mat("gunDark"):cyl(V(0, 0.2, -0.002), V(0, 0.3, -0.006), 0.021, 0.019, 12)
	M:mat("gunOlive"):prism({ { -0.075, 0.28 }, { 0.075, 0.28 }, { 0.078, 0.42 }, { 0.045, 0.49 }, { 0, 0.52 }, { -0.045, 0.49 }, { -0.078, 0.42 } }, "x", -0.004, 0.004)
	M:mat("steel"):prism({ { 0.079, 0.42 }, { 0.046, 0.494 }, { 0, 0.526 }, { -0.046, 0.494 }, { -0.079, 0.42 }, { -0.04, 0.47 }, { 0, 0.495 }, { 0.04, 0.47 } }, "x", -0.0045, 0.0045)
end)
blade("Axe", function(M, V)
	M:mat("gunWood"):cyl(V(0, -0.15, 0.014), V(0, 0.44, -0.006), 0.0165, 0.0185, 12)
	M:mat("rubber"):cyl(V(0, -0.16, 0.015), V(0, 0.0, 0.004), 0.021, 0.021, 12)
	M:mat("gunRed"):prism({ { 0.05, 0.34 }, { 0.05, 0.42 }, { -0.03, 0.43 }, { -0.09, 0.46 }, { -0.09, 0.3 }, { -0.03, 0.33 } }, "x", -0.014, 0.014)
	M:mat("steel"):prism({ { -0.085, 0.462 }, { -0.115, 0.48 }, { -0.128, 0.38 }, { -0.115, 0.28 }, { -0.085, 0.298 } }, "x", -0.006, 0.006):prism({ { 0.045, 0.4 }, { 0.12, 0.375 }, { 0.045, 0.355 } }, "x", -0.008, 0.008)
end)

-- launchers -------------------------------------------------------------------------------
-- o: from, to (z of front and back), r, body, cone (venturi radius), warhead {len, r, mat}, grips, sight
local function tube(id, o)
	A.SIGHT[id] = (o.eye or 0.09) + (if o.optic then 0.028 else 0.012)
	A.BARREL[id] = o.from
	A.ROUND[id] = o.warhead ~= nil
	A.SIDE[id] = if o.optic then o.r + 0.03 else 0
	R[id] = function(M, _, V)
		local f, b, r = o.from, o.to, o.r
		M:mat(PAINT[o.body or "gunmetal"]):cyl(V(0, 0, b), V(0, 0, f), r, r, 18, "none"):cyl(V(0, 0, f), V(0, 0, b), r * 0.86, r * 0.86, 18, "none")
		M:lathe(V(0, 0, f), V(0, 0, 1), { { 0, r * 0.84 }, { 0, r * 1.14 }, { 0.03, r * 1.14 }, { 0.035, r } }, 18)
		if o.cone then
			M:lathe(V(0, 0, b - 0.02), V(0, 0, 1), { { 0, r }, { 0.06, o.cone }, { 0.14, o.cone * 1.1 }, { 0.14, o.cone * 0.98 }, { 0.04, r * 0.8 } }, 18)
		else
			M:lathe(V(0, 0, b - 0.035), V(0, 0, 1), { { 0, r }, { 0.005, r * 1.14 }, { 0.035, r * 1.14 }, { 0.035, r * 0.84 } }, 18)
		end
		M:mat("gunBody")
		for _, z in { f + 0.09, b - 0.09 } do -- clamps, and a warning band
			M:cyl(V(0, 0, z), V(0, 0, z + 0.018), r * 1.07, r * 1.07, 18)
		end
		M:mat("gunAccent"):cyl(V(0, 0, f + 0.12), V(0, 0, f + 0.135), r * 1.02, r * 1.02, 18)
		M:mat(PAINT[o.wrap or "wood"])
		if o.wrap ~= false then
			M:cyl(V(0, 0, 0.24), V(0, 0, -0.06), r * 1.32, r * 1.32, 16)
		end
		M:mat("gunDark")
		for _, z in { 0.03, -0.14 } do
			M:prism({ { z - 0.02, -r }, { z + 0.024, -r }, { z + 0.04, -r - 0.1 }, { z - 0.004, -r - 0.105 } }, "x", -0.0155, 0.0155)
		end
		M:mat("gunBody")
		M:box(V(0, -r - 0.008, -0.06), V(0.03, 0.022, 0.24))
		if o.optic then
			M:mat("gunDark"):box(V(-r - 0.03, 0.045, -0.05), V(0.045, 0.075, 0.08))
			M:mat("gunBody"):cyl(V(-r - 0.03, o.eye or 0.09, -0.16), V(-r - 0.03, o.eye or 0.09, 0.03), 0.02, 0.016, 12)
			M:mat("lens"):cyl(V(-r - 0.03, o.eye or 0.09, -0.163), V(-r - 0.03, o.eye or 0.09, -0.159), 0.017, 0.017, 12)
		end
		M:mat("gunTop"):box(V(0, r + 0.03, f + 0.07), V(0.005, 0.06, 0.012)):box(V(0, r + 0.03, 0.0), V(0.02, 0.05, 0.01))
		if o.box then -- battery and electronics of a missile launcher
			M:mat("gunDark"):box(V(0, -r - 0.035, -0.24), V(0.05, 0.07, 0.13)):box(V(-r - 0.02, 0.03, -0.12), V(0.03, 0.07, 0.16))
			M:mat("gunAccent"):cyl(V(0, -r - 0.08, -0.24), V(0, -r - 0.15, -0.24), 0.028, 0.028, 12)
		end
		arms(M, V, V(0, -r - 0.05, 0.035), V(0, -r - 0.05, -0.135))
		local h = o.warhead
		if h then
			M:node("round", V(0, 0, 0))
			local k = h[1]
			M:mat(PAINT[h[3] or "bomb"]):lathe(V(0, 0, f - k), V(0, 0, 1), { { 0, 0.005 }, { k * 0.07, 0.012 }, { k * 0.42, h[2] }, { k * 0.62, h[2] }, { k * 0.86, r * 0.95 }, { k + 0.06, r * 0.8 } }, 18)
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
R.Impact = function(M, _, V)
	M:mat("gunRed"):cyl(V(0, -0.03, 0), V(0, 0.03, 0), 0.031, 0.031, 16)
	M:mat("gunDark"):lathe(V(0, 0.03, 0), V(0, 1, 0), { { 0, 0.031 }, { 0.016, 0.024 }, { 0.03, 0.008 } }, 16):cyl(V(0, -0.045, 0), V(0, -0.03, 0), 0.024, 0.031, 16)
	M:mat("yellow"):cyl(V(0, -0.004, 0), V(0, 0.004, 0), 0.0318, 0.0318, 16, "none")
end
R.Satchel = function(M, _, V)
	M:mat("gunTan"):box(V(0, 0, 0), V(0.16, 0.12, 0.09)):box(V(0, 0.035, -0.048), V(0.14, 0.05, 0.012))
	M:mat("gunDark"):box(V(0, -0.01, -0.052), V(0.05, 0.03, 0.012)):bar(V(-0.07, 0.06, 0), V(0, 0.14, 0), 0.012, 0.004):bar(V(0.07, 0.06, 0), V(0, 0.14, 0), 0.012, 0.004)
	M:mat("lampRed"):ball(V(0.03, -0.01, -0.06), 0.006, 0.006, 0.006, 8)
end
R.Smoke = function(M, _, V)
	M:mat("podGrey"):cyl(V(0, -0.055, 0), V(0, 0.045, 0), 0.029, 0.029, 14)
	M:mat("white"):cyl(V(0, -0.01, 0), V(0, 0.008, 0), 0.0295, 0.0295, 14, "none")
	M:mat("steel"):cyl(V(0, 0.045, 0), V(0, 0.07, 0), 0.011, 0.009, 10):box(V(0.013, 0.03, 0), V(0.004, 0.07, 0.012))
end

-- charms: a short chain on the left side, and what hangs from it (h: the lower end of the chain)
local CHARM = {}
function CHARM.cube(M, V, h)
	M:mat("gunAccent"):box(h + V(0, -0.02, 0), V(0.034, 0.034, 0.034))
	M:mat("white"):box(h + V(-0.0175, -0.02, 0), V(0.002, 0.016, 0.016)):box(h + V(0, -0.02, 0.0175), V(0.016, 0.016, 0.002))
end
function CHARM.tag(M, V, h)
	M:mat("steel"):box(h + V(0, -0.026, 0), V(0.004, 0.05, 0.028)):box(h + V(-0.007, -0.03, 0.008), V(0.004, 0.05, 0.028))
end
function CHARM.star(M, V, h)
	local p = {}
	for i = 0, 9 do
		local a, r = i / 10 * math.pi * 2, if i % 2 == 0 then 0.034 else 0.015
		table.insert(p, { h.Z + math.sin(a) * r, h.Y - 0.032 + math.cos(a) * r })
	end
	M:mat("yellow"):prism(p, "x", h.X - 0.006, h.X + 0.006)
end
function CHARM.duck(M, V, h)
	M:mat("yellow"):ball(h + V(0, -0.044, 0.004), 0.021, 0.019, 0.029, 12):ball(h + V(0, -0.017, -0.014), 0.0165, 0.0165, 0.0165, 12)
	M:mat("gunRed"):box(h + V(0, -0.019, -0.034), V(0.017, 0.006, 0.014))
	M:mat("gunBlack"):ball(h + V(-0.014, -0.012, -0.021), 0.0036, 0.0036, 0.0036, 6):ball(h + V(0.014, -0.012, -0.021), 0.0036, 0.0036, 0.0036, 6)
end
function CHARM.die(M, V, h)
	M:mat("white"):box(h + V(0, -0.021, 0), V(0.036, 0.036, 0.036))
	M:mat("gunRed")
	for _, q in { { -0.01, -0.01 }, { 0.01, -0.01 }, { 0, 0 }, { -0.01, 0.01 }, { 0.01, 0.01 } } do
		M:box(h + V(-0.0185, -0.021 + q[1], q[2]), V(0.002, 0.0065, 0.0065))
	end
	M:box(h + V(0, -0.021, 0.0185), V(0.009, 0.009, 0.002))
end
function CHARM.bomb(M, V, h)
	M:mat("gunBlack"):ball(h + V(0, -0.032, 0), 0.023, 0.023, 0.023, 14):cyl(h + V(0, -0.012, 0), h + V(0, -0.002, 0), 0.008, 0.008, 10)
	M:mat("lampRed"):ball(h + V(0, 0.003, 0.004), 0.005, 0.005, 0.005, 8)
end
function CHARM.heart(M, V, h)
	M:mat("lampRed"):ball(h + V(0, -0.016, -0.011), 0.009, 0.0145, 0.0145, 12):ball(h + V(0, -0.016, 0.011), 0.009, 0.0145, 0.0145, 12)
	M:prism({ { h.Z - 0.0245, h.Y - 0.021 }, { h.Z + 0.0245, h.Y - 0.021 }, { h.Z, h.Y - 0.052 } }, "x", h.X - 0.008, h.X + 0.008)
end
function CHARM.target(M, V, h)
	for i, m in { "gunRed", "white", "gunRed" } do
		local r = 0.034 - (i - 1) * 0.012
		M:mat(m):cyl(h + V(-0.004 - i * 0.0012, -0.034, 0), h + V(0.004 + i * 0.0012, -0.034, 0), r, r, 16)
	end
end
function CHARM.wreck(M, V, h)
	M:mat("steel"):ball(h + V(0, -0.045, 0), 0.024, 0.024, 0.024, 14)
	M:mat("gunBlack"):cyl(h + V(0, 0, 0), h + V(0, -0.024, 0), 0.0035, 0.0035, 8):cyl(h + V(0, -0.028, 0), h + V(0, -0.022, 0), 0.011, 0.009, 10)
end
function CHARM.cup(M, V, h)
	M:mat("yellow"):lathe(h + V(0, -0.056, 0), V(0, 1, 0), { { 0, 0.019 }, { 0.006, 0.019 }, { 0.01, 0.006 }, { 0.022, 0.006 }, { 0.03, 0.02 }, { 0.052, 0.024 }, { 0.052, 0.019 }, { 0.034, 0.012 } }, 14)
	for _, s in { -1, 1 } do
		M:bar(h + V(0, -0.01, s * 0.022), h + V(0, -0.016, s * 0.035), 0.005, 0.005):bar(h + V(0, -0.016, s * 0.035), h + V(0, -0.028, s * 0.018), 0.005, 0.005)
	end
end

-- What somebody holds, as the server names it ("AK74/dot.can../ember"): how to build it, where
-- its sights and muzzle are, and the colours of its skin.
local known = {}
function A.of(packed: string)
	local k = known[packed]
	if k then
		return k
	end
	local id, mods, skin, charm = Gear.unpack(packed)
	if not R[id] then
		return nil
	end
	local it = skin and Gear.ITEMS["skin:" .. skin]
	k = { id = id, key = packed, recipe = R[id], sight = A.SIGHT[id] or 0.074, barrel = A.BARREL[id] or -0.6, side = A.SIDE[id] or 0, colors = it and it.colors, round = A.ROUND[id] }
	local spec = SPEC[id]
	-- the way of the left hand from the barrel to the magazine and back (studs)
	k.reach = Vector3.new(0, -0.3, 0.3)
	if spec and spec.pistol then
		k.reach = Vector3.new(0.03, -spec.o.grip * 3, 0.1)
	elseif spec and spec.o.mag then
		local o, g = spec.o, spec.o.mag
		local down = if g.kind == "belt" then 0.1 elseif g.kind == "tube" then 0.02 elseif g.kind == "helix" then 0.03 else (g.len or 0.1) * 0.7
		k.reach = Vector3.new(0, -(o.rec[2] / 2 + down) * 3, (if g.kind == "tube" then o.rec[3] + 0.06 else g.z) * 3) - Vector3.new(0, (if o.hand then (o.hand[6] or 0.012) - o.hand[2] / 2 + 0.01 else -0.02) * 3, (o.fore or (o.rec[3] - 0.12)) * 3)
	end
	if spec and next(mods) then
		local o = table.clone(spec.o)
		if spec.pistol then
			o.ext, o.loop = mods.mag == "ext", mods.mag == "quick"
		else
			local h = o.rec[2]
			if mods.sight == "dot" then
				o.sight, o.scopeOnly, o.eye = "optic", true, math.max(o.eye or 0, h / 2 + 0.052)
			elseif mods.sight == "scope" then
				o.sight, o.scopeOnly, o.eye = "scope", true, h / 2 + 0.068
			end
			o.loop = mods.mag == "quick"
			if mods.mag == "ext" and o.mag and o.mag.kind ~= "belt" and o.mag.kind ~= "tube" then
				o.mag = table.clone(o.mag)
				o.mag.len *= if o.mag.kind == "drum" then 1.2 else 1.32
			end
			o.foregrip, o.laser = mods.grip == "fore", mods.grip == "laser"
			k.sight = o.eye or 0.074
		end
		if mods.muzzle then
			o.muzzle = if mods.muzzle == "can" then "silencer" else "brake"
			k.barrel -= if mods.muzzle == "can" then 0.16 else 0
		end
		k.recipe = spec.make(o)
	end
	local hung = charm and CHARM[charm]
	if hung then
		local rec = spec and spec.o.rec
		local x, y, z = 0.05, -0.02, 0.06
		if rec then
			x, y, z = rec[1] / 2 + 0.008, -rec[2] * 0.12, rec[4] - 0.045
		end
		local bare = k.recipe
		k.hang = Vector3.new(-x, y, z) * 3 -- where it swings
		k.recipe = function(M, P, V)
			bare(M, P, V)
			moving(M, "charm")
			M:mat("steel"):ball(V(-x + 0.003, y, z), 0.006, 0.006, 0.006, 8):cyl(V(-x, y, z), V(-x - 0.004, y - 0.03, z), 0.0022, 0.0022, 6)
			hung(M, V, V(-x - 0.006, y - 0.03, z))
			moving(M, "hull")
		end
	end
	known[packed] = k
	return k
end

return A
