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
return S
