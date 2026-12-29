--!nonstrict
-- Weapon table. speed: studs/s; rpm; dmg vs aircraft/soft; pen: mm; blast radius studs.
-- kind: gun | rocket | bomb | missile. seeker: ir | radar | laser (guided to designated point) | wire (follows aim)
local W = {}
W.GSh301 = { name = "GSh-30-1 30 mm", kind = "gun", speed = 1500, rpm = 1300, dmg = 26, pen = 48, blast = 3, blastDmg = 5, spread = 0.0035, range = 2600, tracer = { 255, 190, 90 }, size = 0.45, sound = "cannon30", mount = "fixed" }
W.GSh23 = { name = "GSh-6-23 23 mm", kind = "gun", speed = 1400, rpm = 1600, dmg = 18, pen = 32, blast = 2, blastDmg = 4, spread = 0.0045, range = 2300, tracer = { 255, 200, 110 }, size = 0.4, sound = "cannon30", mount = "fixed" }
W.A242 = { name = "2A42 30 mm", kind = "gun", speed = 1300, rpm = 500, dmg = 30, pen = 56, blast = 4, blastDmg = 9, spread = 0.0032, range = 2400, tracer = { 255, 120, 70 }, size = 0.45, sound = "cannon30", mount = "turret" }
W.A272 = { name = "2A72 30 mm", kind = "gun", speed = 1300, rpm = 360, dmg = 30, pen = 56, blast = 4, blastDmg = 9, spread = 0.0036, range = 2400, tracer = { 255, 120, 70 }, size = 0.45, sound = "cannon30", mount = "turret" }
W.KPVT = { name = "KPVT 14.5 mm", kind = "gun", speed = 1400, rpm = 550, dmg = 16, pen = 34, blast = 0, spread = 0.004, range = 2000, tracer = { 120, 255, 120 }, size = 0.32, sound = "cannon30", mount = "turret" }
W.PKT = { name = "PKT 7.62 mm", kind = "gun", speed = 1300, rpm = 750, dmg = 7, pen = 9, blast = 0, spread = 0.005, range = 1500, tracer = { 120, 255, 120 }, size = 0.18, sound = "rifle", mount = "turret", muzzle = "coax" }
W.A46 = { name = "2A46M 125 mm APFSDS", kind = "gun", speed = 1900, rpm = 9, dmg = 520, pen = 700, blast = 7, blastDmg = 50, spread = 0.0009, range = 3200, tracer = { 255, 90, 50 }, size = 0.8, sound = "cannon125", mount = "turret", recoil = 9 }
W.A82 = { name = "2A82 125 mm APFSDS", kind = "gun", speed = 2050, rpm = 11, dmg = 580, pen = 860, blast = 7, blastDmg = 55, spread = 0.0007, range = 3400, tracer = { 255, 90, 50 }, size = 0.8, sound = "cannon125", mount = "turret", recoil = 9 }
W.A70 = { name = "2A70 100 mm HE", kind = "gun", speed = 800, rpm = 12, dmg = 220, pen = 45, blast = 24, blastDmg = 190, spread = 0.0022, range = 2600, gravity = 1, tracer = { 255, 140, 70 }, size = 0.8, sound = "cannon125", mount = "turret", muzzle = "muzzle2", recoil = 5 }
W.S8 = { name = "S-8KOM rockets", kind = "rocket", speed = 720, accel = 260, rpm = 420, dmg = 120, pen = 300, blast = 16, blastDmg = 110, spread = 0.011, range = 2300, size = 0.4, sound = "missile", mount = "fixed", smoke = true }
W.FAB500 = { name = "FAB-500 M62", kind = "bomb", rpm = 80, dmg = 900, pen = 250, blast = 62, blastDmg = 1000, sound = "missile", mount = "drop", size = 1.1 }
W.KAB500 = { name = "KAB-500L", kind = "missile", seeker = "laser", bomb = true, speed = 0, vmax = 420, accel = 0, turn = 0.9, life = 24, rpm = 50, dmg = 1100, pen = 500, blast = 58, blastDmg = 1000, sound = "missile", mount = "drop", size = 1.1 }
W.R73 = { name = "R-73 (IR)", kind = "missile", seeker = "ir", speed = 160, vmax = 900, accel = 520, burn = 2.6, turn = 2.5, life = 8, lock = 0.7, cone = 28, range = 2300, rpm = 60, dmg = 330, pen = 20, blast = 22, blastDmg = 180, fuse = 15, flare = 0.42, sound = "missile", mount = "rail", size = 0.6 }
W.R27 = { name = "R-27ER (SARH)", kind = "missile", seeker = "radar", speed = 150, vmax = 1150, accel = 460, burn = 4, turn = 1.4, life = 13, lock = 1.6, cone = 24, range = 5200, rpm = 40, dmg = 420, pen = 25, blast = 26, blastDmg = 240, fuse = 18, flare = 0.2, semi = true, sound = "missile", mount = "rail", size = 0.8 }
W.R77 = { name = "R-77-1 (ARH)", kind = "missile", seeker = "radar", speed = 150, vmax = 1200, accel = 480, burn = 4, turn = 1.7, life = 14, lock = 1.4, cone = 30, range = 5600, rpm = 45, dmg = 380, pen = 25, blast = 26, blastDmg = 220, fuse = 18, flare = 0.22, sound = "missile", mount = "rail", size = 0.8 }
W.R37 = { name = "R-37M (ARH)", kind = "missile", seeker = "radar", speed = 160, vmax = 1500, accel = 420, burn = 6, turn = 0.95, life = 18, lock = 2.2, cone = 22, range = 8000, rpm = 25, dmg = 640, pen = 30, blast = 34, blastDmg = 360, fuse = 22, flare = 0.16, sound = "missile", mount = "rail", size = 1 }
W.Igla = { name = "Igla-V (IR)", kind = "missile", seeker = "ir", speed = 120, vmax = 760, accel = 420, burn = 2.4, turn = 1.9, life = 8, lock = 0.9, cone = 18, range = 1900, rpm = 50, dmg = 240, pen = 15, blast = 16, blastDmg = 130, fuse = 12, flare = 0.5, sound = "missile", mount = "rail", size = 0.4 }
W.Kh29 = { name = "Kh-29T", kind = "missile", seeker = "laser", speed = 140, vmax = 620, accel = 300, burn = 5, turn = 1.0, life = 20, rpm = 40, dmg = 1000, pen = 900, blast = 50, blastDmg = 900, sound = "missile", mount = "rail", size = 1.1 }
W.Kh31 = { name = "Kh-31A", kind = "missile", seeker = "laser", speed = 150, vmax = 900, accel = 380, burn = 6, turn = 0.9, life = 18, rpm = 40, dmg = 850, pen = 800, blast = 42, blastDmg = 750, sound = "missile", mount = "rail", size = 1.1 }
W.Kh59 = { name = "Kh-59MK2", kind = "missile", seeker = "laser", speed = 140, vmax = 520, accel = 260, burn = 14, turn = 1.1, life = 30, rpm = 30, dmg = 1200, pen = 950, blast = 60, blastDmg = 1100, sound = "missile", mount = "rail", size = 1.1 }
W.Vikhr = { name = "Vikhr-1", kind = "missile", seeker = "wire", speed = 200, vmax = 760, accel = 520, burn = 2, turn = 1.8, life = 9, rpm = 40, dmg = 620, pen = 900, blast = 11, blastDmg = 90, fuse = 6, sound = "missile", mount = "rail", size = 0.5 }
W.Ataka = { name = "9M120 Ataka", kind = "missile", seeker = "wire", speed = 180, vmax = 680, accel = 480, burn = 2, turn = 1.7, life = 9, rpm = 36, dmg = 600, pen = 850, blast = 10, blastDmg = 90, sound = "missile", mount = "rail", size = 0.5 }
W.Konkurs = { name = "9M113 Konkurs", kind = "missile", seeker = "wire", speed = 120, vmax = 360, accel = 300, burn = 6, turn = 1.4, life = 11, rpm = 10, dmg = 560, pen = 650, blast = 10, blastDmg = 80, sound = "missile", mount = "turret", muzzle = "atgm", size = 0.5 }
W.Refleks = { name = "9M119M Refleks", kind = "missile", seeker = "wire", speed = 200, vmax = 520, accel = 400, burn = 6, turn = 1.4, life = 11, rpm = 8, dmg = 640, pen = 900, blast = 10, blastDmg = 90, sound = "cannon125", mount = "turret", size = 0.5 }
W.Arkan = { name = "9M117M1 Arkan", kind = "missile", seeker = "wire", speed = 190, vmax = 480, accel = 380, burn = 6, turn = 1.4, life = 11, rpm = 9, dmg = 580, pen = 750, blast = 10, blastDmg = 85, sound = "cannon125", mount = "turret", muzzle = "muzzle2", size = 0.5 }
-- infantry
W.AK74 = { name = "AK-74M", kind = "gun", speed = 1500, rpm = 640, dmg = 22, pen = 5, blast = 0, spread = 0.006, range = 1300, tracer = { 255, 220, 140 }, size = 0.12, sound = "rifle", mount = "hand", mag = 30, reload = 2.2, infantry = true }
W.RPG7 = { name = "RPG-7V2", kind = "rocket", speed = 260, accel = 200, rpm = 14, dmg = 480, pen = 600, blast = 14, blastDmg = 130, spread = 0.004, range = 1100, size = 0.4, sound = "missile", mount = "hand", mag = 1, reload = 3.4, smoke = true, infantry = true }

require(script.Parent.WeaponsWorld)(W)

W.INDEX = {}
W.BYINDEX = {}
do
	local names = {}
	for k, v in W do
		if type(v) == "table" and v.kind then
			table.insert(names, k)
		end
	end
	table.sort(names)
	for i, k in names do
		W[k].id = k
		W.INDEX[k] = i
		W.BYINDEX[i] = W[k]
	end
end
return W
