--!nonstrict
-- Paint schemes per vehicle. Star/number positions are metres in vehicle space
-- (z is measured from the centre of gravity, negative towards the nose).
local S = {}
local blueA, blueB, blueC, belly = { 150, 178, 196 }, { 104, 138, 164 }, { 74, 104, 132 }, { 168, 190, 202 }

S["Su-27"] = { base = blueA, under = belly, underY = -0.35, patches = { { blueB, 0.05, 0.2 }, { blueC, 0.34, 0.24 } }, seed = 3, wear = 0.7,
	stars = { { "top", 3.2, 5.1, 0.62 }, { "bottom", 3.2, 5.1, 0.62 }, { "side", 6.1, 1.75, 0.5 } }, numbers = { { "27", -8.4, -0.12, 0.62, { 196, 40, 36 } } } }
S["Su-30SM"] = { base = { 92, 108, 122 }, under = { 150, 172, 186 }, underY = -0.35, patches = { { { 70, 84, 98 }, 0.16, 0.18 } }, seed = 11, wear = 0.6,
	stars = { { "top", 3.2, 5.1, 0.62 }, { "bottom", 3.2, 5.1, 0.62 }, { "side", 6.2, 1.85, 0.52 } }, numbers = { { "30", -8.4, -0.12, 0.62, { 196, 40, 36 } } } }
S["Su-33"] = { base = { 128, 160, 182 }, under = { 160, 186, 200 }, underY = -0.35, patches = { { { 84, 122, 150 }, 0.02, 0.22 }, { { 60, 88, 116 }, 0.36, 0.26 } }, seed = 21, wear = 0.8,
	stars = { { "top", 3.2, 5.1, 0.62 }, { "bottom", 3.2, 5.1, 0.62 }, { "side", 6.1, 1.75, 0.5 } }, numbers = { { "78", -8.4, -0.12, 0.62, { 196, 40, 36 } } } }
S["Su-34"] = { base = { 66, 92, 98 }, under = { 128, 160, 178 }, underY = -0.3, patches = { { { 54, 74, 84 }, 0.2, 0.16 } }, seed = 34, wear = 0.65,
	stars = { { "top", 3.2, 5.1, 0.62 }, { "bottom", 3.2, 5.1, 0.62 }, { "side", 6.1, 1.75, 0.5 } }, numbers = { { "34", -6.6, 0.12, 0.6, { 196, 40, 36 } } } }
S["Su-35S"] = { base = { 88, 99, 112 }, under = { 146, 170, 186 }, underY = -0.35, patches = { { { 72, 82, 95 }, 0.18, 0.2 } }, seed = 35, wear = 0.5,
	stars = { { "top", 3.2, 5.1, 0.62 }, { "bottom", 3.2, 5.1, 0.62 }, { "side", 6.1, 1.7, 0.5 } }, numbers = { { "35", -8.4, -0.12, 0.62, { 196, 40, 36 } } } }
S["Su-57"] = { base = { 98, 106, 114 }, under = { 150, 168, 180 }, underY = -0.2, pixel = 0.24, patches = { { { 70, 77, 85 }, -0.02, 0.26 }, { { 46, 52, 59 }, 0.26, 0.3 }, { { 150, 158, 164 }, 0.42, 0.36 } }, seed = 57, wear = 0.3, panel = 1.7,
	stars = { { "top", 4.4, 5.0, 0.55 }, { "bottom", 4.4, 5.0, 0.55 }, { "side", 4.9, 1.0, 0.38 } }, numbers = { { "57", -7.0, 0.05, 0.52, { 210, 214, 216 } } } }
S["MiG-29"] = { base = { 142, 152, 148 }, under = { 158, 172, 176 }, underY = -0.3, patches = { { { 96, 116, 104 }, 0.08, 0.24 } }, seed = 29, wear = 0.8, panel = 0.95,
	stars = { { "top", 2.4, 3.9, 0.5 }, { "bottom", 2.4, 3.9, 0.5 }, { "side", 5.0, 1.5, 0.42 } }, numbers = { { "29", -6.7, -0.1, 0.54, { 196, 40, 36 } } } }
S["MiG-35"] = { base = { 108, 122, 134 }, under = { 150, 168, 180 }, underY = -0.3, pixel = 0.2, patches = { { { 78, 92, 106 }, 0.04, 0.3 }, { { 56, 66, 78 }, 0.34, 0.34 } }, seed = 135, wear = 0.4, panel = 0.95,
	stars = { { "top", 2.4, 4.0, 0.5 }, { "bottom", 2.4, 4.0, 0.5 }, { "side", 5.0, 1.5, 0.42 } }, numbers = { { "35", -6.7, -0.1, 0.54, { 196, 40, 36 } } } }
S["MiG-31"] = { base = { 124, 132, 138 }, under = { 142, 152, 158 }, underY = -0.4, patches = { { { 112, 120, 126 }, 0.22, 0.14 } }, seed = 31, wear = 1.0, panel = 1.2,
	stars = { { "top", 3.2, 4.9, 0.62 }, { "bottom", 3.2, 4.9, 0.62 }, { "side", 5.6, 2.1, 0.52 } }, numbers = { { "31", -6.6, 0.0, 0.66, { 40, 62, 128 } } } }

local green, sand, black = { 78, 88, 58 }, { 142, 126, 90 }, { 42, 44, 38 }
S["Ka-52"] = { base = { 62, 72, 62 }, under = { 120, 146, 160 }, underY = -1.0, patches = { { { 44, 50, 46 }, 0.12, 0.3 } }, seed = 52, wear = 0.6, panel = 0.8, stars = { { "side", 5.4, 0.1, 0.36 } }, numbers = { { "52", 2.6, 0.1, 0.5, { 220, 200, 60 } } } }
S["Mi-28"] = { base = { 74, 84, 64 }, under = { 118, 142, 154 }, underY = -1.1, patches = { { { 50, 58, 46 }, 0.1, 0.3 } }, seed = 28, wear = 0.6, panel = 0.8, stars = { { "side", 5.6, 0.35, 0.34 } }, numbers = { { "28", 3.0, 0.2, 0.46, { 220, 200, 60 } } } }
S["Mi-24"] = { base = { 96, 108, 72 }, under = { 132, 158, 168 }, underY = -1.0, patches = { { { 128, 114, 78 }, 0.04, 0.26 }, { { 58, 70, 50 }, 0.34, 0.3 } }, seed = 24, wear = 0.9, panel = 0.8, stars = { { "side", 4.6, 0.4, 0.4 } }, numbers = { { "24", 2.4, 0.2, 0.55, { 214, 60, 46 } } } }
S["Mi-8"] = { base = { 88, 100, 70 }, under = { 128, 154, 164 }, underY = -0.75, patches = { { { 66, 78, 54 }, 0.12, 0.2 } }, seed = 8, wear = 0.9, panel = 0.9, stars = { { "side", 4.4, 0.35, 0.45 } }, numbers = { { "08", 2.6, 0.3, 0.6, { 224, 206, 70 } } } }
S["Mi-17"] = { base = { 122, 116, 86 }, under = { 132, 156, 166 }, underY = -0.75, patches = { { { 78, 88, 60 }, 0.02, 0.22 }, { { 70, 58, 42 }, 0.36, 0.26 } }, seed = 17, wear = 0.8, panel = 0.9, stars = { { "side", 4.4, 0.35, 0.45 } }, numbers = { { "17", 2.6, 0.3, 0.6, { 224, 206, 70 } } } }

local function armour(num, seed, over)
	local t = { kind = "ground", base = green, seed = seed, wear = 0.9, rough = 0.78, panel = 1.5, dust = { 126, 112, 86 }, dustAmount = 0.55, numbers = num }
	for k, v in over or {} do
		t[k] = v
	end
	return t
end
local three = { { sand, 0.1, 0.32 }, { black, 0.36, 0.4 } }
S["T-72B3"] = armour({ { "172", 0.83, 1.77, 0.3 } }, 72)
S["T-80BVM"] = armour({ { "308", 0.83, 1.77, 0.3 } }, 80, { patches = three })
S["T-90M"] = armour({ { "490", 1.47, 1.74, 0.36 } }, 90, { base = { 84, 90, 64 }, patches = { { { 58, 64, 46 }, 0.14, 0.3 } } })
S["T-14"] = armour({ { "014", 1.2, 2.3, 0.36 } }, 14, { base = { 92, 98, 72 }, dustAmount = 0.4, wear = 0.5 })
S["BMP-2"] = armour({ { "225", 1.6, 1.45, 0.32 } }, 2)
S["BMP-3"] = armour({ { "331", 1.6, 1.5, 0.32 } }, 33, { patches = three })
S["BMD-4"] = armour({ { "417", 1.2, 1.4, 0.3 } }, 4)
S["BTR-80"] = armour({ { "806", 1.4, 1.55, 0.32 } }, 88)
S["BTR-82A"] = armour({ { "821", 1.4, 1.55, 0.32 } }, 82, { patches = three })
S["UAZ-469"] = armour({}, 69, { base = { 92, 98, 66 }, rough = 0.55, panel = 1.3 })
S["Ural-4320"] = armour({}, 43, { base = { 78, 90, 58 }, rough = 0.6, panel = 1.4 })
S["KamAZ-6350"] = armour({}, 63, { base = { 84, 94, 64 }, rough = 0.6, panel = 1.4 })

-- ------------------------------------------------------------------ other nations
-- Insignia on aircraft are placed from the airframe itself: mid wing, fin or fuselage side.
local World = require(script.Parent.JetDefsWorld)
local function air(id, mark, base, under, patches, o)
	local d = World[id]
	local t = { base = base, under = under, underY = -0.3, patches = patches, mark = mark, seed = #id * 17 + string.byte(id, #id), wear = 0.7, panel = 1.05 }
	local w = d.wings[#d.wings]
	local span = w.tip.x
	local e = math.clamp((span * 0.62 - w.root.x) / (w.tip.x - w.root.x), 0.1, 0.8)
	local c = w.cr + (w.ct - w.cr) * e
	local x, z = span * 0.62, w.root.z + (w.tip.z - w.root.z) * e + c * 0.45 - d.cg
	local r = math.clamp(c * 0.2, 0.3, 0.6)
	local f = d.fin
	local fz, fy = (f.root.z + f.tip.z) / 2 + (f.cr + f.ct) * 0.24 - d.cg, (f.root.y + f.tip.y) / 2
	t.stars = { { "top", z, x, r }, { "bottom", z, x, r } }
	if mark == "usa" or mark == "prc" then
		table.insert(t.stars, { "side", d.cg * -0.12, 0.1, 0.32 })
		t.numbers = { { o and o.num or "71", fz, fy, 0.5, { 40, 44, 50 } } }
	else
		table.insert(t.stars, { "side", fz, fy, math.clamp(f.ct * 0.32, 0.24, 0.46) })
		t.numbers = { { o and o.num or "15", d.eye or (3.0 - d.cg), -0.12, 0.44, if mark == "cross" then { 60, 64, 70 } else { 196, 40, 36 } } }
	end
	for k, v in o or {} do
		t[k] = v
	end
	S[id] = t
end
local light = { 158, 168, 176 }
air("F-5E", "usa", { 134, 150, 162 }, { 172, 186, 194 }, { { { 92, 112, 130 }, 0.05, 0.24 }, { { 66, 86, 106 }, 0.34, 0.28 } }, { num = "07" })
air("F-4E", "usa", { 98, 104, 70 }, { 176, 180, 176 }, { { { 128, 108, 78 }, 0.04, 0.22 }, { { 56, 72, 50 }, 0.3, 0.24 } }, { num = "68", wear = 0.9 })
air("F-16C", "usa", { 116, 124, 134 }, light, { { { 94, 102, 112 }, 0.12, 0.18 } }, { num = "88" })
air("F-15C", "usa", { 136, 146, 154 }, light, { { { 112, 122, 132 }, 0.1, 0.16 } }, { num = "85" })
air("F-22A", "usa", { 112, 118, 126 }, { 142, 150, 158 }, { { { 88, 94, 102 }, 0.06, 0.14 } }, { num = "05", wear = 0.3, panel = 1.7 })
air("A-10C", "usa", { 114, 122, 130 }, { 150, 158, 164 }, { { { 96, 104, 112 }, 0.16, 0.16 } }, { num = "79", wear = 0.9 })
air("Tornado", "cross", { 92, 100, 104 }, { 140, 150, 154 }, { { { 72, 84, 78 }, 0.08, 0.2 }, { { 58, 64, 68 }, 0.34, 0.24 } }, { num = "44" })
air("Eurofighter", "cross", { 138, 148, 158 }, { 158, 168, 176 }, { { { 124, 134, 144 }, 0.2, 0.14 } }, { num = "31", wear = 0.4 })
air("MiG-15", "star", { 172, 178, 182 }, { 178, 184, 188 }, {}, { num = "27", rough = 0.3, wear = 0.9 })
air("MiG-21bis", "star", { 112, 124, 92 }, { 150, 172, 184 }, { { { 142, 124, 90 }, 0.04, 0.24 }, { { 70, 86, 62 }, 0.32, 0.26 } }, { num = "21" })
air("MiG-23", "star", { 134, 122, 90 }, { 152, 172, 182 }, { { { 92, 104, 72 }, 0.02, 0.22 }, { { 96, 76, 56 }, 0.34, 0.26 } }, { num = "23" })
air("Su-25", "star", { 104, 116, 80 }, { 148, 170, 182 }, { { { 140, 124, 88 }, 0.06, 0.22 }, { { 66, 78, 56 }, 0.34, 0.26 } }, { num = "08", wear = 0.95 })
air("J-7E", "prc", { 168, 176, 182 }, { 176, 184, 190 }, {}, { num = "72" })
air("J-10C", "prc", { 116, 128, 138 }, { 152, 164, 172 }, { { { 98, 110, 120 }, 0.18, 0.18 } }, { num = "10", wear = 0.4 })
air("J-20", "prc", { 88, 94, 102 }, { 124, 132, 140 }, { { { 72, 78, 86 }, 0.05, 0.15 } }, { num = "20", wear = 0.3, panel = 1.7 })

local function chopper(id, mark, base, under, patches, num, star, numAt)
	S[id] = { base = base, under = under, underY = -1.0, patches = patches, seed = #id * 13 + string.byte(id, 1), wear = 0.8, panel = 0.85, mark = mark, stars = { { "side", star[1], star[2], star[3] } }, numbers = { { num, numAt[1], numAt[2], 0.42, { 208, 212, 206 } } } }
end
local olive = { 74, 80, 58 }
chopper("UH-1", "usa", olive, { 70, 76, 56 }, { { { 60, 66, 48 }, 0.2, 0.2 } }, "12", { 3.6, 0.35, 0.28 }, { 1.6, 0.05 })
chopper("UH-60", "usa", { 66, 72, 54 }, { 64, 70, 54 }, { { { 54, 60, 46 }, 0.2, 0.2 } }, "60", { 4.6, 0.3, 0.3 }, { 2.4, -0.3 })
chopper("AH-64", "usa", { 72, 78, 58 }, { 70, 76, 58 }, { { { 58, 64, 48 }, 0.18, 0.2 } }, "64", { 4.6, 0.35, 0.26 }, { 2.2, -0.2 })
chopper("Bo-105", "cross", { 82, 92, 62 }, { 80, 90, 62 }, { { { 62, 60, 46 }, 0.12, 0.3 }, { { 46, 48, 42 }, 0.36, 0.34 } }, "87", { 2.5, 0.62, 0.19 }, { 0.3, -0.3 })
chopper("Tiger", "cross", { 78, 86, 60 }, { 78, 86, 62 }, { { { 60, 52, 40 }, 0.12, 0.28 }, { { 44, 46, 40 }, 0.34, 0.32 } }, "74", { 3.9, 0.4, 0.26 }, { 1.8, -0.2 })
chopper("Z-20", "prc", { 86, 92, 72 }, { 84, 90, 72 }, { { { 68, 74, 58 }, 0.16, 0.2 } }, "20", { 4.6, 0.3, 0.28 }, { 2.4, -0.3 })
chopper("Z-10", "prc", { 62, 68, 62 }, { 62, 68, 62 }, { { { 48, 54, 50 }, 0.14, 0.22 } }, "10", { 4.4, 0.35, 0.26 }, { 2.0, -0.2 })

local tan, nato, woodland = { 172, 150, 112 }, { 72, 86, 56 }, { { { 92, 72, 52 }, 0.08, 0.28 }, { { 42, 44, 38 }, 0.32, 0.34 } }
local pla = { { { 142, 124, 82 }, 0.06, 0.3 }, { { 54, 62, 46 }, 0.32, 0.36 } }
local digital = { { { 118, 116, 84 }, 0.02, 0.5 }, { { 56, 66, 50 }, 0.22, 0.5 }, { { 34, 40, 34 }, 0.42, 0.6 } }
S["M60A3"] = armour({ { "61", 0.35, 1.98, 0.34 } }, 60, { base = { 88, 94, 64 }, patches = woodland })
S["M1A2"] = armour({ { "12", 1.5, 1.9, 0.36 } }, 1, { base = tan, dust = { 176, 156, 120 }, patches = { { { 158, 136, 100 }, 0.2, 0.2 } } })
S["M2A2"] = armour({ { "24", 1.0, 1.7, 0.32 } }, 22, { base = tan, dust = { 176, 156, 120 } })
S["Stryker"] = armour({ { "36", 1.9, 1.75, 0.3 } }, 36, { base = { 84, 92, 64 } })
S["HMMWV"] = armour({}, 98, { base = tan, rough = 0.6, panel = 1.3 })
S["Leopard1"] = armour({ { "141", 0.2, 1.9, 0.28 } }, 41, { base = nato, patches = woodland })
S["Leopard2"] = armour({ { "312", 1.4, 1.92, 0.34 } }, 27, { base = nato, patches = woodland, wear = 0.6 })
S["Marder"] = armour({ { "225", 1.2, 1.5, 0.3 } }, 19, { base = nato, patches = woodland })
S["Puma"] = armour({ { "118", 1.4, 1.6, 0.32 } }, 20, { base = nato, patches = woodland, wear = 0.5 })
S["Boxer"] = armour({ { "533", 1.6, 1.7, 0.32 } }, 53, { base = nato, patches = woodland, wear = 0.5 })
S["Wolf"] = armour({}, 46, { base = nato, patches = woodland, rough = 0.6, panel = 1.3 })
S["Type59"] = armour({ { "102", -0.4, 1.68, 0.28, { 214, 200, 190 } } }, 59, { base = { 84, 94, 62 } })
S["ZTZ-99A"] = armour({ { "201", 0.95, 1.9, 0.32 } }, 99, { base = { 86, 96, 64 }, pixel = 0.16, patches = digital, wear = 0.5 })
S["ZBD-04A"] = armour({ { "318", 1.4, 1.5, 0.32 } }, 104, { base = { 86, 96, 64 }, pixel = 0.16, patches = digital })
S["ZBL-08"] = armour({ { "806", 1.5, 1.6, 0.32 } }, 108, { base = { 86, 96, 64 }, patches = pla })
S["Mengshi"] = armour({}, 14, { base = { 86, 96, 64 }, pixel = 0.16, patches = digital, rough = 0.6, panel = 1.3 })
S["T-34-85"] = armour({ { "134", -0.45, 1.98, 0.36 } }, 34, { base = { 70, 84, 50 }, wear = 1 })
S["T-55A"] = armour({ { "513", -0.4, 1.68, 0.28 } }, 55)
S["T-62"] = armour({ { "620", -0.3, 1.68, 0.28 } }, 62, { patches = { { sand, 0.24, 0.28 } } })
S["BMP-1"] = armour({ { "107", 1.6, 1.4, 0.32 } }, 101)
S["BTR-60"] = armour({ { "614", 1.4, 1.5, 0.32 } }, 160)
S["GAZ-66"] = armour({}, 66, { base = { 80, 92, 60 }, rough = 0.6, panel = 1.4 })

-- ------------------------------------------------------------------ boats: haze greys, one pennant number near the bow
local function navy(id, base, number, z, y, size, patches, o)
	local t = armour({ { number, z, y, size, { 232, 234, 232 } } }, #id * 31 + string.byte(id, #id), { base = base, patches = patches, rough = 0.5, panel = 1.9, wear = 0.45, dustAmount = 0, dust = base })
	for k, v in o or {} do
		t[k] = v
	end
	S[id] = t
end
navy("PBR", { 66, 78, 54 }, "105", -2.4, 0.5, 0.34, nil, { panel = 1.3 })
navy("Grif", { 118, 130, 138 }, "044", -6.6, 0.95, 0.62)
navy("Buster", { 92, 98, 100 }, "21", -1.0, 1.05, 0.3, nil, { panel = 1.2 })
navy("Type062", { 134, 144, 150 }, "3125", -11, 1.05, 0.8)
navy("Shmel", { 98, 112, 104 }, "129", -7.2, 0.62, 0.5, { { { 74, 88, 80 }, 0.14, 0.12 } })
navy("MkVI", { 124, 132, 138 }, "1201", -7.4, 1.25, 0.62)
navy("S-100", { 150, 158, 160 }, "204", -9.4, 1.0, 0.75, { { { 120, 130, 134 }, 0.2, 0.1 } })
navy("Raptor", { 84, 94, 100 }, "006", -4.2, 0.95, 0.52, { { { 62, 72, 78 }, 0.12, 0.16 } })
navy("Type22", { 126, 146, 158 }, "2208", -9.5, 1.6, 0.8, { { { 92, 118, 138 }, 0.02, 0.09 }, { { 168, 182, 188 }, 0.24, 0.1 }, { { 62, 84, 104 }, 0.4, 0.12 } })
return S
