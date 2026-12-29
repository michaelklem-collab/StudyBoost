--!nonstrict
-- Everything a soldier can carry. hold: how the weapon sits in the hands (long | tube | pistol);
-- semi: one shot per trigger pull; zoom: field of view when aiming; scope: glass sight overlay.
return function(W)
	local function like(id, base, name, over)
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
	-- close quarters
	like("MP5", "AK74", "MP5A3", { rpm = 800, dmg = 17, pen = 2, spread = 0.0075, speed = 1100, range = 650, tracer = AMBER, kick = 0.5, pitch = 1.35, zoom = 48, reload = 1.9 })
	like("M1014", "AK74", "M1014 12-gauge", { rpm = 200, dmg = 13, pen = 1, pellets = 9, spread = 0.03, speed = 1050, range = 280, tracer = AMBER, mag = 7, reserve = 42, reload = 3.2, kick = 3.4, pitch = 0.62, semi = true, zoom = 52 })
	-- machine guns: hold the trigger, but brace first
	like("PKM", "AK74", "PKM", { rpm = 650, dmg = 27, pen = 8, spread = 0.008, range = 1500, mag = 100, reserve = 300, reload = 5.2, kick = 1.1, pitch = 0.84, heavy = true })
	like("M249", "AK74", "M249 SAW", { rpm = 800, dmg = 21, spread = 0.0078, tracer = AMBER, mag = 150, reserve = 300, reload = 5, kick = 0.85, pitch = 0.98, heavy = true })
	like("MG3Foot", "AK74", "MG3", { rpm = 1100, dmg = 25, pen = 8, spread = 0.0095, range = 1500, tracer = AMBER, mag = 120, reserve = 360, reload = 5.4, kick = 1.15, pitch = 1.02, heavy = true })
	-- marksmen
	like("SVD", "AK74", "SVD Dragunov", { rpm = 200, dmg = 56, pen = 9, spread = 0.0016, speed = 1900, range = 2200, mag = 10, reserve = 60, reload = 2.6, kick = 3, pitch = 0.78, semi = true, zoom = 16, scope = true })
	like("M82", "AK74", "M82A1 .50", { rpm = 70, dmg = 110, pen = 30, spread = 0.0011, speed = 2100, range = 2600, tracer = AMBER, size = 0.2, mag = 10, reserve = 40, reload = 3.6, kick = 6, pitch = 0.55, semi = true, zoom = 11, scope = true, heavy = true })
	-- sidearms
	like("Makarov", "AK74", "PM Makarov", { rpm = 380, dmg = 19, pen = 1, spread = 0.009, speed = 900, range = 380, mag = 8, reserve = 40, reload = 1.4, kick = 1.3, pitch = 1.5, semi = true, zoom = 52, hold = "pistol" })
	like("M9", "Makarov", "M9 Beretta", { dmg = 18, mag = 15, reserve = 60, tracer = AMBER, pitch = 1.42 })
	like("P8", "Makarov", "P8", { dmg = 18, mag = 15, reserve = 60, tracer = AMBER, pitch = 1.46 })
	like("QSZ92", "Makarov", "QSZ-92", { dmg = 18, mag = 15, reserve = 60 })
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
	-- hand grenades (kind "grenade" is thrown, bounces and goes off when the fuse runs out)
	W.Frag = { name = "Fragmentation grenade", kind = "grenade", speed = 92, rpm = 60, dmg = 150, pen = 12, blast = 24, blastDmg = 150, fuse = 3.6, sound = "click", mount = "hand", infantry = true }
	W.Smoke = { name = "Smoke grenade", kind = "grenade", speed = 86, rpm = 60, dmg = 0, blast = 0, fuse = 1.6, smoke = true, sound = "click", mount = "hand", infantry = true }
end
