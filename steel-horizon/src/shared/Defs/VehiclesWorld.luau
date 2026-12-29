--!nonstrict
-- Handling and loadouts of the American, German, Chinese and Soviet vehicles, in the same
-- units as Vehicles.luau. `mk` holds that file's class constructors.
return function(D, mk)
	local jet, heli, tank, ifv, wheeled = mk.jet, mk.heli, mk.tank, mk.ifv, mk.wheeled
	-- ------------------------------------------------------------------ jets
	D["F-5E"] = jet({ name = "F-5E", nick = "Tiger II", mass = 260, hp = 420, vc = 280, vmax = 620, gmax = 7.3, dry = 11.5, wet = 20, roll = 3.4, pitch = 1.05, yaw = 0.34, alpha = 24, tvc = 0, flares = 24, role = "Light fighter",
		weapons = { { "M39", 280 }, { "AIM9", 2 }, { "Hydra", 14 } } })
	D["F-4E"] = jet({ name = "F-4E", nick = "Phantom II", mass = 440, hp = 620, vc = 300, vmax = 690, gmax = 7, dry = 13, wet = 23.5, roll = 2.5, pitch = 0.98, yaw = 0.3, alpha = 22, tvc = 0, seats = 2, flares = 32, role = "Multirole",
		weapons = { { "M61", 420 }, { "AIM9", 2 }, { "AIM7", 4 }, { "Mk82", 6 } } })
	D["F-16C"] = jet({ name = "F-16C", nick = "Fighting Falcon", mass = 300, hp = 520, vc = 282, vmax = 690, gmax = 9, dry = 14.5, wet = 27, roll = 3.9, pitch = 1.25, yaw = 0.36, alpha = 25, tvc = 0, role = "Multirole",
		weapons = { { "M61", 420 }, { "AIM9X", 2 }, { "AIM120", 2 }, { "GBU12", 4 } } })
	D["F-15C"] = jet({ name = "F-15C", nick = "Eagle", mass = 430, hp = 660, vc = 288, vmax = 750, gmax = 9, dry = 15.5, wet = 28, roll = 3.3, pitch = 1.22, yaw = 0.38, alpha = 28, tvc = 0, role = "Air superiority",
		weapons = { { "M61", 480 }, { "AIM9X", 4 }, { "AIM120", 4 } } })
	D["F-22A"] = jet({ name = "F-22A", nick = "Raptor", mass = 440, hp = 690, vc = 286, vmax = 770, gmax = 9, dry = 18, wet = 29.5, roll = 3.6, pitch = 1.42, yaw = 0.5, alpha = 34, tvc = 1, stealth = 0.45, role = "Stealth fighter",
		weapons = { { "M61", 420 }, { "AIM9X", 2 }, { "AIM120", 6 }, { "GBU12", 2 } } })
	D["A-10C"] = jet({ name = "A-10C", nick = "Thunderbolt II", mass = 420, hp = 980, vc = 235, vmax = 400, gmax = 6.5, dry = 9.5, wet = 14, roll = 2.4, pitch = 0.95, yaw = 0.34, alpha = 23, tvc = 0, flares = 96, role = "Ground attack",
		weapons = { { "GAU8", 700 }, { "Maverick", 4 }, { "Hydra", 28 }, { "AIM9", 2 }, { "Mk82", 6 } } })
	D["Tornado"] = jet({ name = "Tornado IDS", nick = "Tonka", mass = 430, hp = 680, vc = 298, vmax = 670, gmax = 7.5, dry = 12.5, wet = 23, roll = 2.7, pitch = 1.0, yaw = 0.32, alpha = 24, tvc = 0, seats = 2, role = "Strike",
		weapons = { { "BK27", 180 }, { "Taurus", 2 }, { "GBU12", 4 }, { "AIM9", 2 }, { "Mk82", 6 } } })
	D["Eurofighter"] = jet({ name = "Eurofighter", nick = "Typhoon", mass = 380, hp = 640, vc = 278, vmax = 745, gmax = 9, dry = 17, wet = 29, roll = 3.9, pitch = 1.42, yaw = 0.44, alpha = 32, tvc = 0.4, role = "Air superiority",
		weapons = { { "BK27", 150 }, { "IRIST", 4 }, { "Meteor", 4 }, { "GBU12", 2 } } })
	D["J-7E"] = jet({ name = "J-7E", nick = "Fishcan", mass = 240, hp = 400, vc = 278, vmax = 630, gmax = 7.5, dry = 11.5, wet = 20.5, roll = 3.3, pitch = 1.05, yaw = 0.32, alpha = 25, tvc = 0, flares = 24, role = "Light fighter",
		weapons = { { "Type23", 200 }, { "PL5", 2 }, { "HF90", 14 } } })
	D["J-10C"] = jet({ name = "J-10C", nick = "Vigorous Dragon", mass = 340, hp = 580, vc = 280, vmax = 720, gmax = 9, dry = 15.5, wet = 28, roll = 3.8, pitch = 1.34, yaw = 0.4, alpha = 30, tvc = 0, role = "Multirole",
		weapons = { { "Type23", 200 }, { "PL10", 2 }, { "PL15", 4 }, { "LS6", 2 } } })
	D["J-20"] = jet({ name = "J-20", nick = "Mighty Dragon", mass = 480, hp = 700, vc = 290, vmax = 775, gmax = 9, dry = 18, wet = 29.5, roll = 3.4, pitch = 1.34, yaw = 0.46, alpha = 33, tvc = 0.6, stealth = 0.5, role = "Stealth fighter",
		weapons = { { "Type23", 200 }, { "PL10", 2 }, { "PL15", 6 }, { "LS6", 2 } } })
	D["MiG-15"] = jet({ name = "MiG-15bis", nick = "Fagot", mass = 210, hp = 380, vc = 250, vmax = 480, gmax = 7.5, dry = 10.5, wet = 16, roll = 2.7, pitch = 1.05, yaw = 0.34, alpha = 23, tvc = 0, flares = 12, role = "Classic fighter",
		weapons = { { "N37", 120 }, { "FAB250", 2 } } })
	D["MiG-21bis"] = jet({ name = "MiG-21bis", nick = "Fishbed-N", mass = 250, hp = 430, vc = 290, vmax = 690, gmax = 8, dry = 12.5, wet = 23, roll = 3.3, pitch = 1.05, yaw = 0.32, alpha = 25, tvc = 0, flares = 24, role = "Interceptor",
		weapons = { { "GSh23L", 200 }, { "R60", 4 }, { "R3S", 2 } } })
	D["MiG-23"] = jet({ name = "MiG-23ML", nick = "Flogger-G", mass = 330, hp = 520, vc = 295, vmax = 720, gmax = 7.8, dry = 13.5, wet = 25, roll = 2.8, pitch = 1.02, yaw = 0.32, alpha = 24, tvc = 0, flares = 36, role = "Fighter",
		weapons = { { "GSh23L", 200 }, { "R60", 4 }, { "R24", 2 } } })
	D["Su-25"] = jet({ name = "Su-25", nick = "Frogfoot", mass = 400, hp = 900, vc = 245, vmax = 460, gmax = 6.5, dry = 10, wet = 15.5, roll = 2.5, pitch = 0.95, yaw = 0.33, alpha = 23, tvc = 0, flares = 96, role = "Ground attack",
		weapons = { { "GSh302", 250 }, { "Kh25", 4 }, { "S8", 40 }, { "R60", 2 }, { "FAB250", 6 } } })
	-- ------------------------------------------------------------------ helicopters
	D["UH-1"] = heli({ name = "UH-1H", nick = "Huey", mass = 190, hp = 440, lift = 1.75, tilt = 28, vmax = 92, climb = 25, yaw = 1.2, agility = 0.85, seats = 10, role = "Transport", flares = 32,
		weapons = { { "M134", 1600 }, { "Hydra", 28 } } })
	D["UH-60"] = heli({ name = "UH-60L", nick = "Black Hawk", mass = 260, hp = 640, lift = 1.95, tilt = 31, vmax = 110, climb = 30, yaw = 1.3, agility = 0.95, seats = 12, role = "Transport",
		weapons = { { "M134", 2000 }, { "Hydra", 38 }, { "Hellfire", 4 } } })
	D["AH-64"] = heli({ name = "AH-64D", nick = "Apache Longbow", mass = 270, hp = 720, lift = 2.1, tilt = 34, vmax = 116, climb = 34, yaw = 1.55, agility = 1.25,
		weapons = { { "M230", 600 }, { "Hellfire", 16 }, { "Hydra", 38 }, { "Stinger", 4 } } })
	D["Bo-105"] = heli({ name = "Bo 105 PAH-1", nick = "Light attack", mass = 110, hp = 320, lift = 1.85, tilt = 32, vmax = 100, climb = 28, yaw = 1.6, agility = 1.3, flares = 24, role = "Light attack",
		weapons = { { "MG3", 1200 }, { "HOT", 6 } } })
	D["Tiger"] = heli({ name = "Tiger UHT", nick = "Eurocopter", mass = 220, hp = 600, lift = 2.1, tilt = 35, vmax = 118, climb = 35, yaw = 1.7, agility = 1.35,
		weapons = { { "GIAT30", 450 }, { "PARS", 8 }, { "Hydra", 38 }, { "Stinger", 4 } } })
	D["Z-20"] = heli({ name = "Z-20", nick = "Utility", mass = 270, hp = 650, lift = 1.95, tilt = 31, vmax = 112, climb = 30, yaw = 1.3, agility = 0.95, seats = 12, role = "Transport",
		weapons = { { "M134", 2000 }, { "HF90", 38 }, { "HJ10", 4 } } })
	D["Z-10"] = heli({ name = "Z-10", nick = "Fierce Thunderbolt", mass = 230, hp = 600, lift = 2.05, tilt = 34, vmax = 114, climb = 33, yaw = 1.55, agility = 1.2,
		weapons = { { "ZPT30", 400 }, { "HJ10", 8 }, { "HF90", 38 }, { "TY90", 4 } } })
	-- ------------------------------------------------------------------ tanks
	D["T-34-85"] = tank({ name = "T-34-85", nick = "1944", mass = 320, hp = 700, vmax = 50, reverse = 9, power = 20, turn = 0.75, turret = 0.5, elev = { -5, 22 }, armour = { 140, 90, 45, 20 }, turretY = 1.62, role = "Medium tank",
		weapons = { { "ZiS53", 56 }, { "SGMT", 1900 } } })
	D["T-55A"] = tank({ name = "T-55A", nick = "1962", mass = 360, hp = 820, vmax = 48, reverse = 9, power = 19, turn = 0.72, turret = 0.55, elev = { -5, 18 }, armour = { 220, 110, 45, 30 }, turretY = 1.42,
		weapons = { { "D10T", 43 }, { "SGMT", 3500 } } })
	D["T-62"] = tank({ name = "T-62M", nick = "1983", mass = 390, hp = 880, vmax = 48, reverse = 9, power = 19, turn = 0.72, turret = 0.6, elev = { -6, 16 }, armour = { 360, 130, 45, 30 }, turretY = 1.42,
		weapons = { { "U5TS", 40 }, { "PKT", 2500 } } })
	D["Type59"] = tank({ name = "Type 59", nick = "WZ-120", mass = 360, hp = 800, vmax = 48, reverse = 9, power = 19, turn = 0.72, turret = 0.55, elev = { -5, 17 }, armour = { 210, 100, 45, 30 }, turretY = 1.42,
		weapons = { { "Type59", 34 }, { "Type59T", 3000 } } })
	D["M60A3"] = tank({ name = "M60A3", nick = "Patton", mass = 480, hp = 920, vmax = 46, reverse = 11, power = 18, turn = 0.7, turret = 0.7, elev = { -9, 19 }, armour = { 330, 130, 50, 35 }, turretY = 1.62,
		weapons = { { "M68", 63 }, { "M240", 3000 } } })
	D["Leopard1"] = tank({ name = "Leopard 1A5", nick = "Fast mover", mass = 420, hp = 820, vmax = 62, reverse = 20, power = 26, turn = 0.85, turret = 0.8, elev = { -9, 19 }, armour = { 230, 80, 40, 25 }, turretY = 1.56,
		weapons = { { "L7A3", 55 }, { "MG3", 3000 } } })
	D["M1A2"] = tank({ name = "M1A2 Abrams", nick = "SEP", mass = 620, hp = 1220, vmax = 62, reverse = 22, power = 27, turn = 0.82, turret = 0.9, elev = { -9, 19 }, armour = { 1060, 260, 60, 60 }, turretY = 1.56, turbine = true,
		weapons = { { "M256", 42 }, { "M240", 3500 }, { "M2HB", 900 } } })
	D["Leopard2"] = tank({ name = "Leopard 2A7", nick = "Leo", mass = 610, hp = 1220, vmax = 62, reverse = 24, power = 28, turn = 0.85, turret = 0.92, elev = { -9, 19 }, armour = { 1060, 280, 60, 60 }, turretY = 1.68,
		weapons = { { "Rh120", 42 }, { "MG3", 4000 } } })
	D["ZTZ-99A"] = tank({ name = "Type 99A", nick = "ZTZ-99A", mass = 540, hp = 1120, vmax = 62, reverse = 16, power = 27, turn = 0.82, turret = 0.85, elev = { -6, 14 }, armour = { 960, 250, 60, 55 }, turretY = 1.56,
		weapons = { { "ZPT98", 41 }, { "Type86", 2000 }, { "Refleks", 4 } } })
	-- ------------------------------------------------------------------ carriers
	D["BMP-1"] = ifv({ name = "BMP-1", nick = "1966", mass = 180, hp = 460, vmax = 58, reverse = 14, power = 25, turn = 1.0, turret = 1.0, elev = { -4, 30 }, armour = { 30, 18, 16, 6 }, turretY = 1.56, seats = 9,
		weapons = { { "A28", 40 }, { "Malyutka", 4 }, { "PKT", 2000 } } })
	D["ZBD-04A"] = ifv({ name = "ZBD-04A", nick = "IFV", mass = 250, hp = 600, vmax = 62, reverse = 16, power = 27, turn = 1.0, turret = 1.1, elev = { -6, 60 }, armour = { 62, 30, 20, 12 }, turretY = 1.74, seats = 9,
		weapons = { { "ZPT99", 500 }, { "ZPL95", 30 }, { "GP2", 6 }, { "Type86", 2000 } } })
	D["Marder"] = ifv({ name = "Marder 1A3", nick = "IFV", mass = 300, hp = 600, vmax = 58, reverse = 18, power = 24, turn = 0.95, turret = 1.1, elev = { -13, 55 }, armour = { 55, 30, 20, 12 }, turretY = 1.84, seats = 9, amphibious = false,
		weapons = { { "Rh202", 1200 }, { "Milan", 4 }, { "MG3", 3000 } } })
	D["Puma"] = ifv({ name = "SPz Puma", nick = "IFV", mass = 370, hp = 780, vmax = 62, reverse = 22, power = 28, turn = 1.05, turret = 1.3, elev = { -10, 45 }, armour = { 120, 60, 30, 25 }, turretY = 1.96, seats = 9, amphibious = false,
		weapons = { { "MK30", 400 }, { "Spike", 4 }, { "MG3", 2000 } } })
	D["M2A2"] = ifv({ name = "M2A2 Bradley", nick = "IFV", mass = 290, hp = 660, vmax = 58, reverse = 16, power = 25, turn = 1.0, turret = 1.15, elev = { -9, 57 }, armour = { 62, 36, 20, 14 }, turretY = 1.98, seats = 9, amphibious = false,
		weapons = { { "M242", 900 }, { "TOW", 6 }, { "M240", 2200 } } })
	D["BTR-60"] = wheeled({ name = "BTR-60PB", nick = "APC", mass = 150, hp = 400, vmax = 74, reverse = 18, power = 24, steer = 26, turret = 1.2, elev = { -5, 30 }, armour = { 10, 8, 6, 5 }, turretY = 1.96, seats = 10, amphibious = true, role = "Troop carrier",
		weapons = { { "KPVT", 500 }, { "PKT", 2000 } } })
	D["Stryker"] = wheeled({ name = "M1126 Stryker", nick = "APC", mass = 200, hp = 520, vmax = 84, reverse = 20, power = 27, steer = 26, turret = 1.6, elev = { -15, 60 }, armour = { 20, 16, 14, 8 }, turretY = 2.13, seats = 11, role = "Troop carrier",
		weapons = { { "M2HB", 1000 } } })
	D["Boxer"] = wheeled({ name = "GTK Boxer", nick = "APC", mass = 300, hp = 640, vmax = 84, reverse = 22, power = 27, steer = 25, turret = 1.6, elev = { -15, 60 }, armour = { 34, 24, 18, 12 }, turretY = 2.39, seats = 11, role = "Troop carrier",
		weapons = { { "M2HB", 1200 } } })
	D["ZBL-08"] = wheeled({ name = "ZBL-08", nick = "wheeled IFV", mass = 230, hp = 560, vmax = 82, reverse = 20, power = 27, steer = 25, turret = 1.3, elev = { -6, 55 }, armour = { 24, 14, 10, 8 }, turretY = 2.08, seats = 10, amphibious = true, role = "Troop carrier",
		weapons = { { "ZPT99", 400 }, { "HJ73", 4 }, { "Type86", 2000 } } })
	-- ------------------------------------------------------------------ light vehicles
	D["HMMWV"] = wheeled({ class = "car", name = "HMMWV", nick = "Humvee", mass = 80, hp = 220, vmax = 96, reverse = 22, power = 33, steer = 32, turret = 2.4, elev = { -15, 45 }, armour = { 3, 3, 2, 1 }, turretY = 1.86, seats = 4, role = "Scout car",
		weapons = { { "M2HB", 400 } } })
	D["Wolf"] = wheeled({ class = "car", name = "Wolf", nick = "Lkw leicht", mass = 65, hp = 180, vmax = 94, reverse = 22, power = 32, steer = 34, turret = 2.4, elev = { -15, 45 }, armour = { 2, 2, 2, 1 }, turretY = 1.94, seats = 4, role = "Scout car",
		weapons = { { "MG3", 1200 } } })
	D["Mengshi"] = wheeled({ class = "car", name = "Mengshi", nick = "EQ2050", mass = 85, hp = 230, vmax = 98, reverse = 22, power = 34, steer = 32, turret = 2.4, elev = { -15, 45 }, armour = { 3, 3, 2, 1 }, turretY = 2.02, seats = 4, role = "Scout car",
		weapons = { { "KPVT", 350 } } })
	D["GAZ-66"] = wheeled({ class = "car", name = "GAZ-66", nick = "4x4 truck", mass = 90, hp = 250, vmax = 78, reverse = 16, power = 25, steer = 32, armour = { 2, 2, 2, 1 }, seats = 12, role = "Supply truck", supply = true, weapons = {} })
	-- ------------------------------------------------------------------ boats
	-- draft in metres, turn = rad/s at full rudder, plane = how much the bow climbs at speed
	local function boat(t)
		t.class, t.boat = "boat", true
		t.seats = t.seats or 4
		t.reverse = t.reverse or 16
		t.elev = t.elev or { -10, 70 }
		t.steer = 0
		return t
	end
	D["PBR"] = boat({ name = "PBR Mk II", nick = "river patrol", mass = 90, hp = 360, vmax = 74, power = 26, turn = 0.95, draft = 0.55, plane = 1, turret = 2.0, armour = { 5, 5, 4, 2 }, turretY = 1.3, role = "Patrol boat",
		weapons = { { "Twin50", 1200 }, { "M240", 2000 } } })
	D["Grif"] = boat({ name = "Project 1400 Grif", nick = "Zhuk class", mass = 390, hp = 520, vmax = 68, power = 21, turn = 0.6, draft = 0.95, plane = 0.8, turret = 1.5, armour = { 8, 7, 6, 3 }, turretY = 2.2, seats = 6, role = "Patrol boat",
		weapons = { { "Utes", 1600 } } })
	D["Buster"] = boat({ name = "Buster RHIB", nick = "boarding craft", mass = 60, hp = 320, vmax = 92, power = 34, turn = 1.2, draft = 0.5, plane = 1.2, turret = 2.6, armour = { 3, 3, 3, 1 }, turretY = 1.4, seats = 8, role = "Fast raider",
		weapons = { { "M2HB", 900 }, { "Milan", 4 } } })
	D["Type062"] = boat({ name = "Type 062", nick = "Shanghai II", mass = 1300, hp = 880, vmax = 62, power = 16, turn = 0.42, draft = 1.4, plane = 0.4, turret = 1.0, armour = { 12, 10, 8, 5 }, turretY = 2.6, seats = 8, role = "Gunboat",
		weapons = { { "Type65", 700 }, { "Type86", 2500 } } })
	D["Shmel"] = boat({ name = "Project 1204 Shmel", nick = "river monitor", mass = 740, hp = 980, vmax = 56, power = 17, turn = 0.55, draft = 0.75, plane = 0.35, turret = 0.7, elev = { -5, 31 }, armour = { 24, 18, 14, 8 }, turretY = 1.9, seats = 6, role = "Armoured gunboat",
		weapons = { { "D56T", 40 }, { "PKT", 2500 }, { "BM14", 34 } } })
	D["MkVI"] = boat({ name = "Mark VI", nick = "patrol boat", mass = 720, hp = 860, vmax = 78, power = 23, turn = 0.62, draft = 1.1, plane = 0.7, turret = 1.6, armour = { 14, 12, 9, 6 }, turretY = 2.7, seats = 8, role = "Patrol boat",
		weapons = { { "M242", 520 }, { "Griffin", 4 }, { "M2HB", 1200 } } })
	D["S-100"] = boat({ name = "S-100", nick = "Schnellboot", mass = 1000, hp = 980, vmax = 84, power = 21, turn = 0.5, draft = 1.3, plane = 0.45, turret = 1.2, armour = { 14, 12, 8, 5 }, turretY = 2.6, seats = 8, role = "Fast attack craft",
		weapons = { { "SK37", 600 }, { "Rh202", 1500 }, { "G7a", 4 } } })
	D["Raptor"] = boat({ name = "Project 03160 Raptor", nick = "assault boat", mass = 230, hp = 760, vmax = 96, power = 32, turn = 0.95, draft = 0.8, plane = 0.9, turret = 2.0, armour = { 20, 18, 12, 6 }, turretY = 3.0, seats = 10, role = "Assault boat",
		weapons = { { "A272", 420 }, { "Kornet", 4 }, { "PKT", 2500 } } })
	D["Type22"] = boat({ name = "Type 22", nick = "Houbei", mass = 2200, hp = 1250, vmax = 86, power = 22, turn = 0.45, draft = 1.2, plane = 0.25, turret = 2.2, armour = { 16, 14, 10, 8 }, turretY = 3.4, seats = 8, stealth = 0.4, role = "Missile boat",
		weapons = { { "AK630", 2600 }, { "YJ83", 8 } } })
end
