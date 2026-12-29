--!nonstrict
-- Handling, armour and loadouts for every vehicle.
-- Aircraft: vc = corner speed (full lift = gmax), vmax = level top speed on burner,
-- dry/wet = thrust accelerations. Armour values are mm of effective protection.
local Shop = require(script.Parent.Shop)
local Kits = require(script.Parent.Kits)
local D = {}

local function jet(t)
	t.class = "jet"
	t.role = t.role or "Fighter"
	t.seats = t.seats or 1
	t.flares = t.flares or 48
	return t
end

-- ------------------------------------------------------------------------- jets
D["Su-27"] = jet({ name = "Su-27", nick = "Flanker-B", mass = 420, hp = 620, vc = 290, vmax = 720, gmax = 9, dry = 14, wet = 26, roll = 3.4, pitch = 1.15, yaw = 0.35, alpha = 26, tvc = 0,
	weapons = { { "GSh301", 150 }, { "R73", 4 }, { "R27", 4 } } })
D["Su-30SM"] = jet({ name = "Su-30SM", nick = "Flanker-H", mass = 460, hp = 660, vc = 285, vmax = 690, gmax = 9, dry = 13.5, wet = 25, roll = 3.2, pitch = 1.3, yaw = 0.4, alpha = 30, tvc = 0.8, seats = 2,
	weapons = { { "GSh301", 150 }, { "R73", 2 }, { "R77", 4 }, { "Kh31", 2 } }, role = "Multirole" })
D["Su-33"] = jet({ name = "Su-33", nick = "Flanker-D", mass = 450, hp = 640, vc = 270, vmax = 680, gmax = 8.5, dry = 13.5, wet = 25, roll = 3.2, pitch = 1.2, yaw = 0.36, alpha = 28, tvc = 0, role = "Carrier fighter",
	weapons = { { "GSh301", 150 }, { "R73", 4 }, { "R27", 2 }, { "FAB500", 4 } } })
D["Su-34"] = jet({ name = "Su-34", nick = "Fullback", mass = 560, hp = 860, vc = 300, vmax = 620, gmax = 7, dry = 12, wet = 21, roll = 2.4, pitch = 0.95, yaw = 0.32, alpha = 24, tvc = 0, seats = 2, role = "Strike",
	weapons = { { "GSh301", 180 }, { "KAB500", 4 }, { "Kh29", 2 }, { "R73", 2 }, { "FAB500", 6 } } })
D["Su-35S"] = jet({ name = "Su-35S", nick = "Flanker-E", mass = 440, hp = 680, vc = 285, vmax = 745, gmax = 9, dry = 16, wet = 29, roll = 3.6, pitch = 1.4, yaw = 0.45, alpha = 34, tvc = 1, role = "Air superiority",
	weapons = { { "GSh301", 150 }, { "R73", 2 }, { "R77", 6 }, { "R37", 2 } } })
D["Su-57"] = jet({ name = "Su-57", nick = "Felon", mass = 430, hp = 680, vc = 288, vmax = 770, gmax = 9, dry = 18, wet = 29.5, roll = 3.6, pitch = 1.4, yaw = 0.5, alpha = 34, tvc = 1, stealth = 0.45, role = "Stealth fighter",
	weapons = { { "GSh301", 150 }, { "R73", 2 }, { "R77", 6 }, { "Kh59", 2 } } })
D["MiG-29"] = jet({ name = "MiG-29", nick = "Fulcrum", mass = 320, hp = 520, vc = 280, vmax = 700, gmax = 9, dry = 14.5, wet = 27, roll = 3.7, pitch = 1.2, yaw = 0.36, alpha = 27, tvc = 0,
	weapons = { { "GSh301", 150 }, { "R73", 4 }, { "R27", 2 } } })
D["MiG-35"] = jet({ name = "MiG-35", nick = "Fulcrum-F", mass = 340, hp = 560, vc = 278, vmax = 700, gmax = 9, dry = 15, wet = 27.5, roll = 3.7, pitch = 1.3, yaw = 0.4, alpha = 30, tvc = 0.6, seats = 2, role = "Multirole",
	weapons = { { "GSh301", 150 }, { "R73", 2 }, { "R77", 4 }, { "KAB500", 2 } } })
D["MiG-31"] = jet({ name = "MiG-31", nick = "Foxhound", mass = 600, hp = 760, vc = 335, vmax = 860, gmax = 6, dry = 14, wet = 28, roll = 2.0, pitch = 0.85, yaw = 0.28, alpha = 20, tvc = 0, seats = 2, role = "Interceptor",
	weapons = { { "GSh23", 260 }, { "R37", 4 }, { "R73", 2 } } })

-- ------------------------------------------------------------------------- helicopters
local function heli(t)
	t.class = "heli"
	t.role = t.role or "Attack"
	t.seats = t.seats or 2
	t.flares = t.flares or 64
	return t
end
D["Ka-52"] = heli({ name = "Ka-52", nick = "Alligator", mass = 260, hp = 620, coaxial = true, lift = 2.1, tilt = 34, vmax = 118, climb = 34, yaw = 1.7, agility = 1.25,
	weapons = { { "A242", 460 }, { "Vikhr", 12 }, { "S8", 40 }, { "Igla", 4 } } })
D["Mi-28"] = heli({ name = "Mi-28N", nick = "Havoc", mass = 270, hp = 700, lift = 2.0, tilt = 33, vmax = 114, climb = 32, yaw = 1.4, agility = 1.1,
	weapons = { { "A242", 300 }, { "Ataka", 16 }, { "S8", 40 } } })
D["Mi-24"] = heli({ name = "Mi-24V", nick = "Hind", mass = 290, hp = 720, lift = 1.85, tilt = 32, vmax = 122, climb = 28, yaw = 1.2, agility = 0.85, seats = 6, role = "Assault",
	weapons = { { "A242", 250 }, { "S8", 80 }, { "Ataka", 4 } } })
D["Mi-8"] = heli({ name = "Mi-8MT", nick = "Hip", mass = 300, hp = 640, lift = 1.8, tilt = 28, vmax = 98, climb = 26, yaw = 1.1, agility = 0.75, seats = 10, role = "Transport",
	weapons = { { "PKT", 1000 }, { "S8", 40 } } })
D["Mi-17"] = heli({ name = "Mi-17V-5", nick = "Hip-H", mass = 310, hp = 700, lift = 1.9, tilt = 29, vmax = 102, climb = 28, yaw = 1.15, agility = 0.8, seats = 10, role = "Transport",
	weapons = { { "PKT", 1000 }, { "S8", 80 } } })

-- ------------------------------------------------------------------------- armour
-- armour = {front, side, rear, top}; turret = traverse rad/s; power = accel at low speed
local function tank(t)
	t.class = "tank"
	t.tracked = true
	t.role = t.role or "Main battle tank"
	t.seats = t.seats or 2
	return t
end
D["T-72B3"] = tank({ name = "T-72B3", nick = "obr. 2016", mass = 460, hp = 1000, vmax = 52, reverse = 12, power = 22, turn = 0.75, turret = 0.75, elev = { -6, 14 }, armour = { 780, 220, 60, 50 }, turretY = 1.45,
	weapons = { { "A46", 39 }, { "PKT", 2000 }, { "Refleks", 4 } } })
D["T-80BVM"] = tank({ name = "T-80BVM", nick = "gas turbine", mass = 455, hp = 980, vmax = 62, reverse = 14, power = 30, turn = 0.85, turret = 0.8, elev = { -5, 14 }, armour = { 820, 220, 50, 50 }, turretY = 1.45, turbine = true,
	weapons = { { "A46", 38 }, { "PKT", 1250 }, { "Refleks", 4 } } })
D["T-90M"] = tank({ name = "T-90M", nick = "Proryv", mass = 480, hp = 1100, vmax = 56, reverse = 12, power = 24, turn = 0.8, turret = 0.85, elev = { -6, 14 }, armour = { 950, 280, 70, 60 }, turretY = 1.45,
	weapons = { { "A46", 40 }, { "PKT", 2000 }, { "Refleks", 5 } } })
D["T-14"] = tank({ name = "T-14 Armata", nick = "Object 148", mass = 550, hp = 1250, vmax = 64, reverse = 26, power = 27, turn = 0.8, turret = 0.9, elev = { -6, 15 }, armour = { 1100, 320, 80, 90 }, turretY = 1.62, aps = 6,
	weapons = { { "A82", 45 }, { "PKT", 2000 }, { "Refleks", 6 } } })
local function ifv(t)
	t = tank(t)
	t.class = "ifv"
	t.role = t.role ~= "Main battle tank" and t.role or "Infantry fighting vehicle"
	t.amphibious = t.amphibious ~= false
	return t
end
D["BMP-2"] = ifv({ name = "BMP-2", nick = "IFV", mass = 200, hp = 520, vmax = 58, reverse = 14, power = 26, turn = 1.0, turret = 1.1, elev = { -5, 60 }, armour = { 33, 19, 16, 8 }, turretY = 1.64, seats = 9,
	weapons = { { "A242", 500 }, { "Konkurs", 4 }, { "PKT", 2000 } } })
D["BMP-3"] = ifv({ name = "BMP-3", nick = "IFV", mass = 235, hp = 600, vmax = 62, reverse = 16, power = 28, turn = 1.05, turret = 1.15, elev = { -6, 60 }, armour = { 60, 30, 20, 12 }, turretY = 1.72, seats = 9,
	weapons = { { "A272", 500 }, { "A70", 40 }, { "Arkan", 8 }, { "PKT", 2000 } } })
D["BMD-4"] = ifv({ name = "BMD-4", nick = "airborne IFV", mass = 170, hp = 480, vmax = 66, reverse = 18, power = 32, turn = 1.15, turret = 1.2, elev = { -6, 60 }, armour = { 40, 20, 16, 10 }, turretY = 1.56, seats = 7, role = "Airborne IFV",
	weapons = { { "A272", 500 }, { "A70", 34 }, { "Arkan", 4 }, { "PKT", 2000 } } })

local function wheeled(t)
	t.class = t.class or "apc"
	t.tracked = false
	return t
end
D["BTR-80"] = wheeled({ name = "BTR-80", nick = "APC", mass = 170, hp = 440, vmax = 78, reverse = 20, power = 26, steer = 26, turret = 1.3, elev = { -4, 60 }, armour = { 12, 9, 7, 6 }, turretY = 2.04, seats = 10, amphibious = true, role = "Troop carrier",
	weapons = { { "KPVT", 500 }, { "PKT", 2000 } } })
D["BTR-82A"] = wheeled({ name = "BTR-82A", nick = "APC", mass = 178, hp = 480, vmax = 80, reverse = 20, power = 28, steer = 26, turret = 1.4, elev = { -5, 70 }, armour = { 14, 10, 8, 7 }, turretY = 2.04, seats = 10, amphibious = true, role = "Troop carrier",
	weapons = { { "A272", 300 }, { "PKT", 2000 } } })
D["UAZ-469"] = wheeled({ class = "car", name = "UAZ-469", nick = "Kozlik", mass = 60, hp = 180, vmax = 96, reverse = 22, power = 34, steer = 34, turret = 2.4, elev = { -15, 45 }, armour = { 2, 2, 2, 1 }, turretY = 1.95, seats = 4, role = "Scout car",
	weapons = { { "PKT", 750 } } })
D["Ural-4320"] = wheeled({ class = "car", name = "Ural-4320", nick = "6x6 truck", mass = 120, hp = 300, vmax = 74, reverse = 16, power = 24, steer = 32, armour = { 2, 2, 2, 1 }, seats = 12, role = "Supply truck", supply = true, weapons = {} })
D["KamAZ-6350"] = wheeled({ class = "car", name = "KamAZ-6350", nick = "8x8 truck", mass = 140, hp = 340, vmax = 78, reverse = 16, power = 24, steer = 28, armour = { 3, 2, 2, 1 }, seats = 14, role = "Supply truck", supply = true, weapons = {} })

require(script.Parent.VehiclesWorld)(D, { jet = jet, heli = heli, tank = tank, ifv = ifv, wheeled = wheeled })

D.ORDER = {}
for _, row in Shop.LIST do
	local d = D[row[1]]
	d.id, d.nation, d.tier = row[1], row[2], row[3]
	d.air = d.class == "jet" or d.class == "heli"
	table.insert(D.ORDER, d.id)
end
-- soldier kits live in the same table, so unlocking and prices work the same way
for _, id in Kits.ORDER do
	D[id] = Kits[id]
end
D.Custom = Kits.Custom
D.KITS = Kits.ORDER
return D
