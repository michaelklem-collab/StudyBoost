--!nonstrict
-- Everything a soldier can carry. hold: how the weapon sits in the hands (long | tube | pistol);
-- ground: a missile that locks on to vehicles instead of aircraft
-- semi: one shot per trigger pull; zoom: field of view when aiming; scope: glass sight overlay.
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
	local AMBER, GREEN = { 255, 220, 140 }, { 120, 255, 120 }
	W.AK74 = { name = "AK-74M", kind = "gun", speed = 1500, rpm = 640, dmg = 22, pen = 5, blast = 0, spread = 0.006, range = 1300, tracer = GREEN, size = 0.12, sound = "rifle", mount = "hand", mag = 30, reserve = 210, reload = 2.2, kick = 1, pitch = 1, zoom = 40, hold = "long", infantry = true }
	-- rifles
	like("AKM", "AK74", "AKM", { rpm = 600, dmg = 28, pen = 7, spread = 0.0085, speed = 1250, reserve = 180, kick = 1.45, pitch = 0.88 })
	like("M4A1", "AK74", "M4A1", { rpm = 800, dmg = 19, spread = 0.005, tracer = AMBER, kick = 0.82, pitch = 1.12, reload = 2 })
	like("G36", "AK74", "G36", { rpm = 750, dmg = 20, spread = 0.0046, tracer = AMBER, kick = 0.8, pitch = 1.08, zoom = 30 })
	like("QBZ95", "AK74", "QBZ-95", { rpm = 650, dmg = 21, spread = 0.0052, kick = 0.85, pitch = 1.04, reload = 2.4 })
	like("AK12", "AK74", "AK-12", { rpm = 700, dmg = 22, spread = 0.0046, kick = 0.78, pitch = 1.03, zoom = 34 })
	like("HK416", "AK74", "HK416", { rpm = 850, dmg = 20, spread = 0.0044, tracer = AMBER, kick = 0.78, pitch = 1.16, reload = 2, zoom = 34 })
	like("SCARH", "AK74", "SCAR-H", { rpm = 600, dmg = 31, pen = 9, spread = 0.0052, speed = 1600, tracer = AMBER, mag = 20, reserve = 160, kick = 1.4, pitch = 0.9, zoom = 32 })
	like("G3A3", "AK74", "G3A3", { rpm = 550, dmg = 33, pen = 9, spread = 0.0062, speed = 1600, tracer = AMBER, mag = 20, reserve = 160, kick = 1.6, pitch = 0.86 })
	-- three rounds with every pull of the trigger
	like("M16A4", "AK74", "M16A4", { rpm = 900, dmg = 25, pen = 6, spread = 0.0034, speed = 1650, tracer = AMBER, kick = 0.95, pitch = 1.05, zoom = 34, reload = 2, burst = 3, pause = 0.2 })
	-- close quarters
	like("MP5", "AK74", "MP5A3", { rpm = 800, dmg = 17, pen = 2, spread = 0.0075, speed = 1100, range = 650, tracer = AMBER, kick = 0.5, pitch = 1.35, zoom = 48, reload = 1.9 })
	like("M1014", "AK74", "M1014 12-gauge", { rpm = 200, dmg = 13, pen = 1, pellets = 9, spread = 0.03, speed = 1050, range = 280, tracer = AMBER, mag = 7, reserve = 42, reload = 3.2, kick = 3.4, pitch = 0.62, semi = true, zoom = 52 })
	like("M870", "M1014", "M870 pump-action", { rpm = 72, dmg = 17, spread = 0.026, range = 300, mag = 6, reserve = 42, reload = 3.5, kick = 4.2, pitch = 0.54, action = "pump" })
	like("MP7", "MP5", "MP7A1", { rpm = 950, dmg = 15, pen = 4, mag = 40, reserve = 240, kick = 0.42, pitch = 1.5, reload = 1.7 })
	like("Bizon", "MP5", "PP-19 Bizon", { rpm = 700, dmg = 17, tracer = GREEN, mag = 64, reserve = 256, kick = 0.5, pitch = 1.28, reload = 2.8 })
	like("Saiga12", "M1014", "Saiga-12", { rpm = 300, dmg = 11, mag = 10, reserve = 60, reload = 2.6, kick = 2.8, pitch = 0.7 })
	-- machine guns: hold the trigger, but brace first
	like("PKM", "AK74", "PKM", { rpm = 650, dmg = 27, pen = 8, spread = 0.008, range = 1500, mag = 100, reserve = 300, reload = 5.2, kick = 1.1, pitch = 0.84, heavy = true })
	like("M249", "AK74", "M249 SAW", { rpm = 800, dmg = 21, spread = 0.0078, tracer = AMBER, mag = 150, reserve = 300, reload = 5, kick = 0.85, pitch = 0.98, heavy = true })
	like("MG3Foot", "AK74", "MG3", { rpm = 1100, dmg = 25, pen = 8, spread = 0.0095, range = 1500, tracer = AMBER, mag = 120, reserve = 360, reload = 5.4, kick = 1.15, pitch = 1.02, heavy = true })
	like("RPK", "AK74", "RPK", { rpm = 600, dmg = 27, pen = 7, spread = 0.007, range = 1500, mag = 75, reserve = 300, reload = 3.4, kick = 1.15, pitch = 0.9 })
	like("M240Foot", "PKM", "M240B", { rpm = 750, dmg = 28, tracer = AMBER, pitch = 0.88 })
	like("Minigun", "MG3Foot", "M134 Minigun", { rpm = 1800, dmg = 15, pen = 7, spread = 0.013, mag = 400, reserve = 800, reload = 6.5, kick = 0.5, pitch = 1.3, zoom = 55 })
	-- marksmen
	like("SVD", "AK74", "SVD Dragunov", { rpm = 200, dmg = 56, pen = 9, spread = 0.0016, speed = 1900, range = 2200, mag = 10, reserve = 60, reload = 2.6, kick = 3, pitch = 0.78, semi = true, zoom = 16, scope = true })
	like("M82", "AK74", "M82A1 .50", { rpm = 70, dmg = 110, pen = 30, spread = 0.0011, speed = 2100, range = 2600, tracer = AMBER, size = 0.2, mag = 10, reserve = 40, reload = 3.6, kick = 6, pitch = 0.55, semi = true, zoom = 11, scope = true, heavy = true })
	like("M110", "SVD", "M110 SASS", { rpm = 260, dmg = 48, spread = 0.0018, tracer = AMBER, mag = 20, reserve = 80, kick = 2.4, pitch = 0.86, zoom = 18 })
	like("QBU88", "SVD", "QBU-88", { rpm = 240, dmg = 46, spread = 0.0018, kick = 2.2, pitch = 0.94, zoom = 18 })
	like("G22", "M82", "G22 .300", { rpm = 45, dmg = 96, pen = 14, spread = 0.0008, size = 0.16, mag = 5, reserve = 40, reload = 3, kick = 4.4, pitch = 0.66, heavy = false, action = "bolt" })
	-- sidearms
	like("Makarov", "AK74", "PM Makarov", { rpm = 380, dmg = 19, pen = 1, spread = 0.009, speed = 900, range = 380, mag = 8, reserve = 40, reload = 1.4, kick = 1.3, pitch = 1.5, semi = true, zoom = 52, hold = "pistol" })
	like("M9", "Makarov", "M9 Beretta", { dmg = 18, mag = 15, reserve = 60, tracer = AMBER, pitch = 1.42 })
	like("P8", "Makarov", "P8", { dmg = 18, mag = 15, reserve = 60, tracer = AMBER, pitch = 1.46 })
	like("QSZ92", "Makarov", "QSZ-92", { dmg = 18, mag = 15, reserve = 60 })
	like("DEagle", "Makarov", "Desert Eagle", { rpm = 240, dmg = 42, pen = 4, speed = 1100, range = 500, mag = 7, reserve = 42, tracer = AMBER, kick = 3.2, pitch = 0.85, reload = 1.7 })
	like("G18", "Makarov", "Glock 18C", { rpm = 1100, dmg = 14, spread = 0.013, mag = 19, reserve = 95, tracer = AMBER, kick = 0.62, pitch = 1.62, semi = false, reload = 1.5 })
	-- grenade launcher: six 40 mm grenades in a high arc
	W.MGL = { name = "M32 grenade launcher", kind = "rocket", speed = 250, gravity = 1.5, rpm = 130, dmg = 130, pen = 60, blast = 16, blastDmg = 120, spread = 0.006, range = 1100, size = 0.35, sound = "missile", mount = "hand", mag = 6, reserve = 18, reload = 4.6, smoke = true, kick = 2.2, pitch = 1.6, zoom = 50, hold = "long", semi = true, infantry = true }
	-- rocket launchers
	W.RPG7 = { name = "RPG-7V2", kind = "rocket", speed = 260, accel = 200, rpm = 14, dmg = 480, pen = 600, blast = 14, blastDmg = 130, spread = 0.004, range = 1100, size = 0.4, sound = "missile", mount = "hand", mag = 1, reserve = 5, reload = 3.4, smoke = true, kick = 4.4, zoom = 50, hold = "tube", semi = true, infantry = true }
	like("M72", "RPG7", "M72 LAW", { speed = 330, dmg = 340, pen = 420, blast = 12, blastDmg = 110, reload = 2.4, reserve = 6, range = 900 })
	like("Pzf3", "RPG7", "Panzerfaust 3", { speed = 300, dmg = 560, pen = 800, blast = 14, blastDmg = 130, reload = 4, reserve = 4 })
	like("PF98", "RPG7", "PF-98 120 mm", { speed = 420, accel = 240, dmg = 540, pen = 740, blast = 18, blastDmg = 170, reload = 4.6, reserve = 4, spread = 0.0026, range = 1500, zoom = 34 })
	like("RPG29", "RPG7", "RPG-29 Vampir", { speed = 460, accel = 160, dmg = 640, pen = 900, blast = 15, blastDmg = 150, reload = 5, reserve = 4, spread = 0.0024, range = 1500, zoom = 34 })
	like("CarlGustaf", "RPG7", "M3 Carl Gustaf", { speed = 480, accel = 60, dmg = 420, pen = 500, blast = 24, blastDmg = 190, reload = 3.8, reserve = 6, spread = 0.0028, range = 1400, zoom = 40 })
	-- shoulder-fired anti-aircraft: hold the aim until the tone, then fire
	like("FIM92", "Igla", "FIM-92 Stinger", { mount = "hand", mag = 1, reserve = 3, reload = 4.5, lock = 1.3, cone = 7, kick = 3, zoom = 45, hold = "tube", semi = true, infantry = true })
	like("IglaS", "Igla", "9K338 Igla-S", { mount = "hand", mag = 1, reserve = 3, reload = 4.5, lock = 1.3, cone = 7, kick = 3, zoom = 45, hold = "tube", semi = true, infantry = true })
	-- fire and forget against tanks: climbs, then comes down on the roof
	like("Javelin", "Igla", "FGM-148 Javelin", { mount = "hand", seeker = "top", ground = true, flare = 0.0, vmax = 480, accel = 260, burn = 3, turn = 1.9, life = 12, range = 1800, dmg = 620, pen = 950, blast = 14, blastDmg = 120, fuse = 0, mag = 1, reserve = 2, reload = 6, lock = 1.8, cone = 6, kick = 3, zoom = 32, hold = "tube", semi = true, infantry = true })
	-- the hammer everybody carries: builds, mends vehicles, and hurts
	W.Hammer = { name = "Hammer", kind = "tool", speed = 200, rpm = 130, dmg = 50, pen = 5, blast = 0, spread = 0, range = 12, size = 0.1, sound = "click", mount = "hand", mag = 0, reserve = 0, reload = 1, kick = 0.6, zoom = 62, hold = "hammer", infantry = true }
	W.Mine = { name = "Anti-tank mine", kind = "grenade", speed = 1, rpm = 60, dmg = 420, pen = 220, blast = 14, blastDmg = 90, fuse = 0, sound = "click", mount = "hand", infantry = true }
	-- hand grenades (kind "grenade" is thrown, bounces and goes off when the fuse runs out)
	W.Frag = { name = "Fragmentation grenade", kind = "grenade", speed = 92, rpm = 60, dmg = 150, pen = 12, blast = 24, blastDmg = 150, fuse = 3.6, sound = "click", mount = "hand", infantry = true }
	-- thrown like a grenade, but it goes off on whatever it hits first
	W.Impact = { name = "Impact grenade", kind = "rocket", speed = 96, gravity = 1.6, rpm = 60, dmg = 90, pen = 40, blast = 18, blastDmg = 115, spread = 0, range = 420, size = 0.45, sound = "click", mount = "hand", infantry = true }
	-- set down, then set off by hand: opens bunkers, tanks and command posts
	W.Satchel = { name = "Satchel charge", kind = "grenade", speed = 30, rpm = 60, dmg = 520, pen = 260, blast = 30, blastDmg = 420, fuse = 0, sound = "click", mount = "hand", infantry = true }
	-- cold steel (kind "melee"): dmg from the front, double from behind; swing = seconds per blow
	local function blade(id, name, dmg, reach, swing, speed)
		W[id] = { name = name, kind = "melee", speed = 200, rpm = 60 / swing, swing = swing, dmg = dmg, pen = 3, blast = 0, spread = 0, range = reach, size = 0.1, sound = "click", mount = "hand", mag = 0, reserve = 0, reload = 1, kick = 0.6, zoom = 62, hold = "melee", infantry = true, dash = speed }
	end
	blade("Knife", "Combat knife", 55, 9, 0.55, 1.05)
	blade("Spade", "Trench spade", 65, 10, 0.75, 1)
	blade("Machete", "Machete", 75, 11, 0.8, 1)
	blade("Axe", "Fire axe", 105, 11.5, 1.15, 0.96)
	-- loaded round by round: every one of them counts at once, and a shot breaks it off
	for _, id in { "M1014", "M870", "MGL" } do
		W[id].load = "shell"
	end
	-- how fast one runs with it in the hands
	for id, k in { MP5 = 1.05, MP7 = 1.07, Bizon = 1.04, M4A1 = 1.02, QBZ95 = 1.02, SVD = 0.95, M110 = 0.95, QBU88 = 0.96, G22 = 0.92, RPK = 0.93, SCARH = 0.98, G3A3 = 0.98, Saiga12 = 0.98, MGL = 0.92, RPG29 = 0.88, PF98 = 0.9, CarlGustaf = 0.9, Javelin = 0.86, FIM92 = 0.92, IglaS = 0.92, RPG7 = 0.95, Pzf3 = 0.95 } do
		W[id].run = k
	end
	for _, w in W do
		if type(w) == "table" and w.infantry and not w.run then
			w.run = if w.heavy then 0.84 elseif w.hold == "pistol" then 1.08 else 1
		end
	end
	W.Smoke = { name = "Smoke grenade", kind = "grenade", speed = 86, rpm = 60, dmg = 0, blast = 0, fuse = 1.6, smoke = true, sound = "click", mount = "hand", infantry = true }
end
