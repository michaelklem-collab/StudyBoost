--!nonstrict
-- Weapons of the other nations. Each row starts from a weapon in Weapons.luau with the same
-- behaviour and changes only what makes it different, so balance stays in one place.
return function(W)
	local function like(id, base, name, over)
		assert(W[id] == nil, id .. " is already the name of another weapon")
		local w = table.clone(W[base])
		w.name = name
		for k, v in over or {} do
			w[k] = v
		end
		W[id] = w
	end
	-- aircraft guns
	like("M61", "GSh301", "M61A1 20 mm", { rpm = 2400, dmg = 13, pen = 28, blast = 2, blastDmg = 3, spread = 0.005, range = 2300, size = 0.36, tracer = { 255, 210, 120 } })
	like("M39", "GSh301", "M39A2 20 mm", { rpm = 1300, dmg = 13, pen = 28, blast = 2, blastDmg = 3, range = 2100, size = 0.36 })
	like("GAU8", "GSh301", "GAU-8/A 30 mm", { rpm = 2100, dmg = 24, pen = 74, blast = 3, blastDmg = 5, spread = 0.0042, range = 2600, size = 0.5 })
	like("BK27", "GSh301", "BK-27 27 mm", { rpm = 1500, dmg = 23, pen = 42, spread = 0.003 })
	like("N37", "GSh301", "N-37D 37 mm", { speed = 1150, rpm = 420, dmg = 46, pen = 40, blast = 4, blastDmg = 12, spread = 0.006, range = 1700, size = 0.55 })
	like("GSh23L", "GSh23", "GSh-23L 23 mm", { rpm = 1300, dmg = 17 })
	like("GSh302", "GSh301", "GSh-30-2 30 mm", { rpm = 1500, spread = 0.0045 })
	like("Type23", "GSh23", "Type 23-III 23 mm", { rpm = 1300, dmg = 17 })
	-- short range missiles
	like("AIM9", "R73", "AIM-9M Sidewinder (IR)", { vmax = 880, turn = 2.1, cone = 22, flare = 0.45 })
	like("AIM9X", "R73", "AIM-9X Sidewinder (IR)", { turn = 2.6, cone = 32, flare = 0.36 })
	like("IRIST", "R73", "IRIS-T (IR)", { turn = 2.7, cone = 32, flare = 0.34 })
	like("PL5", "R73", "PL-5 (IR)", { vmax = 820, turn = 1.7, cone = 16, range = 1900, dmg = 270, flare = 0.55 })
	like("PL10", "R73", "PL-10 (IR)", { turn = 2.6, cone = 32, flare = 0.36 })
	like("R3S", "R73", "R-3S (IR)", { vmax = 780, turn = 1.4, cone = 14, range = 1800, dmg = 260, flare = 0.62, lock = 1 })
	like("R60", "R73", "R-60M (IR)", { vmax = 820, turn = 2.2, cone = 18, range = 1700, dmg = 240, flare = 0.5, size = 0.45 })
	like("Stinger", "Igla", "ATAS Stinger (IR)", {})
	like("TY90", "Igla", "TY-90 (IR)", { turn = 2.1 })
	-- medium and long range missiles
	like("AIM7", "R27", "AIM-7F Sparrow (SARH)", { vmax = 1080, dmg = 380, range = 4600, flare = 0.26 })
	like("AIM120", "R77", "AIM-120C AMRAAM (ARH)", {})
	like("Meteor", "R77", "Meteor (ARH)", { vmax = 1300, burn = 8, life = 17, range = 6800, lock = 1.6, flare = 0.2 })
	like("PL12", "R77", "PL-12 (ARH)", { range = 5400 })
	like("PL15", "R77", "PL-15 (ARH)", { vmax = 1320, burn = 6, life = 17, range = 6800, lock = 1.7, turn = 1.5 })
	like("R24", "R27", "R-24R (SARH)", { vmax = 1050, range = 4400, dmg = 380, flare = 0.26 })
	-- bombs and strike missiles
	like("Mk82", "FAB500", "Mk 82", { dmg = 620, blast = 48, blastDmg = 680, size = 0.9 })
	like("FAB250", "FAB500", "FAB-250", { dmg = 600, blast = 46, blastDmg = 660, size = 0.9 })
	like("GBU12", "KAB500", "GBU-12 Paveway II", { dmg = 800, blast = 48, blastDmg = 720, size = 0.9 })
	like("LS6", "KAB500", "LS-6 glide bomb", { vmax = 440, dmg = 900, blast = 50, blastDmg = 800 })
	like("Maverick", "Kh29", "AGM-65D Maverick", { vmax = 580, dmg = 820, blast = 34, blastDmg = 520, size = 0.8 })
	like("Kh25", "Kh29", "Kh-25ML", { vmax = 640, dmg = 820, blast = 36, blastDmg = 560, size = 0.8 })
	like("Taurus", "Kh59", "Taurus KEPD 350", {})
	like("Brimstone", "Vikhr", "Brimstone", { vmax = 800, turn = 1.9 })
	-- rockets
	like("Hydra", "S8", "Hydra 70 rockets", { rpm = 460, dmg = 105, blast = 14, blastDmg = 95 })
	like("S5", "S8", "S-5 rockets", { rpm = 480, dmg = 85, pen = 180, blast = 12, blastDmg = 75 })
	like("HF90", "S8", "Type 90-1 rockets", { dmg = 125 })
	-- helicopter guns and missiles
	like("M230", "A242", "M230 30 mm", { speed = 1150, rpm = 620, dmg = 27, pen = 48, blast = 4, blastDmg = 11, tracer = { 255, 180, 100 } })
	like("GIAT30", "A242", "30M781 30 mm", { speed = 1250, rpm = 720, dmg = 25, pen = 46 })
	like("ZPT30", "A242", "PX-10A 30 mm", { rpm = 520 })
	like("M134", "PKT", "M134 7.62 mm", { rpm = 1500, dmg = 6, tracer = { 255, 130, 90 } })
	like("Hellfire", "Vikhr", "AGM-114K Hellfire", { vmax = 700, dmg = 700, pen = 1000 })
	like("PARS", "Vikhr", "PARS 3 LR", { vmax = 680, dmg = 660, pen = 950, turn = 2 })
	like("HOT", "Ataka", "HOT-2", { vmax = 480, pen = 800 })
	like("HJ10", "Vikhr", "AKD-10", { vmax = 700 })
	-- tank guns
	like("M256", "A46", "M256 120 mm APFSDS", { speed = 1950, rpm = 10, dmg = 570, pen = 840 })
	like("Rh120", "A46", "Rh-120 L/55 APFSDS", { speed = 2050, rpm = 10, dmg = 570, pen = 860, spread = 0.0007 })
	like("ZPT98", "A46", "ZPT-98A 125 mm APFSDS", { speed = 1950, rpm = 10, dmg = 550, pen = 790 })
	like("M68", "A46", "M68 105 mm APFSDS", { speed = 1700, rpm = 10, dmg = 420, pen = 430, blastDmg = 40, recoil = 7 })
	like("L7A3", "A46", "L7A3 105 mm APFSDS", { speed = 1700, rpm = 11, dmg = 420, pen = 430, blastDmg = 40, recoil = 7 })
	like("U5TS", "A46", "U-5TS 115 mm APFSDS", { speed = 1750, rpm = 8, dmg = 440, pen = 440, blastDmg = 42, recoil = 8 })
	like("D10T", "A46", "D-10T 100 mm", { speed = 1500, rpm = 9, dmg = 390, pen = 340, blastDmg = 45, spread = 0.0013, recoil = 7 })
	like("Type59", "D10T", "Type 59 100 mm", {})
	like("ZiS53", "A46", "ZiS-S-53 85 mm", { speed = 1350, rpm = 11, dmg = 330, pen = 240, blastDmg = 40, spread = 0.0015, recoil = 6 })
	-- carrier guns
	like("M242", "A242", "M242 25 mm", { speed = 1400, rpm = 420, dmg = 24, pen = 66, blast = 2, blastDmg = 6, tracer = { 255, 150, 80 } })
	like("Rh202", "A242", "Rh 202 20 mm", { speed = 1350, rpm = 760, dmg = 16, pen = 38, blast = 2, blastDmg = 4, size = 0.36 })
	like("MK30", "A242", "MK30-2/ABM 30 mm", { speed = 1450, rpm = 430, dmg = 34, pen = 76, blast = 6, blastDmg = 14, spread = 0.0026 })
	like("ZPT99", "A272", "ZPT-99 30 mm", {})
	like("ZPL95", "A70", "ZPL-95 100 mm HE", {})
	like("A28", "A70", "2A28 73 mm", { speed = 760, rpm = 9, dmg = 240, pen = 300, blast = 12, blastDmg = 100, range = 1700, muzzle = "muzzle", spread = 0.0034, size = 0.7, recoil = 3 })
	-- naval mounts
	like("Utes", "KPVT", "2x NSV 12.7 mm", { rpm = 1100, dmg = 13, pen = 26 })
	like("Twin50", "KPVT", "2x M2HB 12.7 mm", { rpm = 1050, dmg = 12, pen = 24, size = 0.28, tracer = { 255, 130, 90 } })
	like("SK37", "A242", "SK C/30 3.7 cm", { speed = 1300, rpm = 260, dmg = 44, pen = 62, blast = 6, blastDmg = 18, size = 0.5 })
	like("Type65", "A242", "Type 65 2x 37 mm", { speed = 1300, rpm = 300, dmg = 38, pen = 58, blast = 6, blastDmg = 16, size = 0.5, tracer = { 120, 255, 120 } })
	like("AK630", "A242", "AK-630 30 mm", { speed = 1500, rpm = 2600, dmg = 14, pen = 50, blast = 3, blastDmg = 6, spread = 0.0055 })
	like("D56T", "A70", "D-56T 76 mm HE", { speed = 1000, rpm = 14, dmg = 230, pen = 200, blast = 16, blastDmg = 130, range = 2400, muzzle = "muzzle", spread = 0.002, size = 0.7, recoil = 3 })
	like("BM14", "S8", "BM-14 140 mm rockets", { rpm = 200, dmg = 210, pen = 140, blast = 24, blastDmg = 170, spread = 0.018, mount = "turret", muzzle = "rocket" })
	like("YJ83", "Konkurs", "YJ-83 anti-ship missile", { vmax = 440, turn = 1.1, life = 14, dmg = 1100, pen = 700, blast = 26, blastDmg = 220, rpm = 6, size = 0.9 })
	W.G7a = { name = "G7a torpedo", kind = "missile", seeker = "none", torpedo = true, speed = 46, vmax = 150, accel = 55, burn = 60, turn = 0.5, life = 17, rpm = 7, dmg = 1500, pen = 900, blast = 30, blastDmg = 320, range = 2300, sound = "missile", mount = "tube", muzzle = "torpedo", size = 1 }
	like("Griffin", "Konkurs", "BGM-176 Griffin", { vmax = 460, turn = 2, dmg = 420, pen = 560, blast = 12, blastDmg = 100 })
	like("Kornet", "Konkurs", "9M133 Kornet", { vmax = 480, turn = 1.8, dmg = 640, pen = 900 })
	like("M2HB", "KPVT", "M2HB 12.7 mm", { rpm = 560, dmg = 13, pen = 24, size = 0.28, tracer = { 255, 130, 90 } })
	like("M240", "PKT", "M240 7.62 mm", { tracer = { 255, 130, 90 } })
	like("MG3", "PKT", "MG3 7.62 mm", { rpm = 1150, dmg = 6, tracer = { 255, 130, 90 } })
	like("SGMT", "PKT", "SGMT 7.62 mm", { rpm = 650 })
	like("Type59T", "PKT", "Type 59T 7.62 mm", { rpm = 650 })
	like("Type86", "PKT", "Type 86 7.62 mm", {})
	like("TOW", "Konkurs", "BGM-71 TOW-2A", { vmax = 400, dmg = 620, pen = 800 })
	like("Milan", "Konkurs", "MILAN 2", { vmax = 340, pen = 640 })
	like("Spike", "Konkurs", "Spike LR", { vmax = 420, turn = 1.8, life = 14, pen = 820, dmg = 640 })
	like("HJ73", "Konkurs", "HJ-73C", { vmax = 320 })
	like("GP2", "Arkan", "GP2 100 mm missile", {})
	like("Malyutka", "Konkurs", "9M14M Malyutka", { vmax = 260, pen = 440, dmg = 460, turn = 1.2 })
end
