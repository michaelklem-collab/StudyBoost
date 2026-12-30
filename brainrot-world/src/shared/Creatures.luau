--!nonstrict
-- The shape of every creature, and how it moves. Names, rarity and income are in
-- Config/CreatureConfig; this file is only looks.
--   idle:    bob = {height, speed}; then per group {axis, degrees, speed, phase} or {spin = degrees a second}
-- Every group rides along with "body"; feet and paws (foot*, leg + capital) only when it jumps.
--   special: seconds, and per group move = {x, y, z}, turn = {x, y, z}, beats = how often it swings
local B = require(script.Parent.Builder)
local rgb = Color3.fromRGB
local WHITE, INK, TEETH = rgb(255, 255, 255), rgb(28, 26, 40), rgb(250, 250, 240)
local C = {}

-- wild creatures ---------------------------------------------------------------------------
C.Dino = {
	make = function(b)
		local g, light, spike = rgb(110, 212, 92), rgb(232, 246, 170), rgb(255, 142, 52)
		b:ball(3.4, 3.2, 3.3, 0, 2.2, 0.2, g):ball(2.5, 2.5, 1.6, 0, 2, -0.95, light)
		b:at("head", 0, 3.4, 0):ball(3.2, 2.7, 2.9, 0, 4.4, -0.5, g):ball(2.5, 1.5, 1.7, 0, 3.95, -1.6, rgb(136, 228, 112))
		b:eyes(0.78, 5.05, -1.55, 0.95, { iris = rgb(120, 70, 30) }):smile(3.65, -2.3, 1.15):cheeks(1.15, 3.95, -1.95, 0.6)
		b:ball(0.2, 0.2, 0.2, 0.32, 4.4, -2.42, INK, { two = true })
		for i, q in { { 5.75, 0.1, 1.1 }, { 5.35, 1.0, 1.2 } } do
			b:tri(0.5 + i * 0.2, q[3], 0.35, 0, q[1], q[2], spike, { r = { 30 * i, 90, 0 } })
		end
		b:at("body"):tri(1, 1.3, 0.4, 0, 3.7, 1.75, spike, { r = { 60, 90, 0 } })
		b:at("tail", 0, 1.6, 1.4):ball(1.7, 1.5, 2.6, 0, 1.5, 2.2, g):ball(1, 0.95, 1.9, 0, 1.65, 3.5, g):tri(0.7, 0.9, 0.35, 0, 2.5, 2.7, spike, { r = { 0, 90, 0 } })
		b:at("armR", 1.4, 2.8, -0.8):ball(0.6, 0.6, 1.2, 1.4, 2.6, -1.3, g):at("armL", -1.4, 2.8, -0.8):ball(0.6, 0.6, 1.2, -1.4, 2.6, -1.3, g)
		b:feet(1, 0, 1.3, 1.9, rgb(84, 184, 74))
	end,
	idle = { bob = { 0.12, 2.6 }, head = { "z", 5, 1.3 }, tail = { "y", 22, 2.6 }, armL = { "x", 18, 5 }, armR = { "x", 18, 5, 1.5 } },
	special = { time = 1.6, head = { turn = { -28, 0, 0 } }, body = { move = { 0, 1.4, 0 }, beats = 2 }, tail = { turn = { 0, 50, 0 }, beats = 4 } }, -- a tiny roar
}
C.Toaster = {
	make = function(b)
		local red, dark, chrome = rgb(255, 92, 84), rgb(210, 58, 62), rgb(214, 222, 232)
		b:box(4, 2.6, 2.4, 0, 2.2, 0, red):tube(2.4, 4, 0, 3.4, 0, red, { r = { 0, 0, 90 } }):box(4.2, 0.4, 2.6, 0, 1, 0, chrome)
		b:box(3.1, 0.25, 0.5, 0, 4.55, -0.5, INK):box(3.1, 0.25, 0.5, 0, 4.55, 0.5, INK)
		b:eyes(0.75, 3, -1.25, 0.95):smile(2, -1.25, 1.1):cheeks(1.45, 2.3, -1.2, 0.6, rgb(255, 170, 150))
		b:at("lever", 2.1, 2.6, 0):box(0.3, 0.45, 0.9, 2.2, 3, 0, chrome):ball(0.6, 0.6, 0.6, 2.4, 3, 0, dark)
		for i, z in { -0.5, 0.5 } do
			b:at("toast" .. i, 0, 4.4, z):box(2.4, 1.6, 0.4, 0, 4.9, z, rgb(246, 196, 120)):box(2.7, 0.55, 0.42, 0, 5.6, z, rgb(186, 112, 52)):box(1.9, 1.1, 0.46, 0, 4.9, z, rgb(255, 222, 158))
		end
		b:feet(1.1, 0, 1.2, 1.6, INK)
	end,
	idle = { bob = { 0.1, 3.4 }, toast1 = { "z", 4, 3 }, toast2 = { "z", 4, 3, 2 }, lever = { "z", 6, 2 } },
	special = { time = 1.4, toast1 = { move = { 0, 2.6, 0 }, turn = { 0, 360, 0 } }, toast2 = { move = { 0, 1.8, 0 }, turn = { 0, -360, 0 } }, lever = { move = { 0, -1, 0 } }, body = { turn = { 0, 0, 5 }, beats = 6 } }, -- ding!
}
C.Jelly = {
	make = function(b)
		local p, deep = rgb(255, 128, 206), rgb(238, 84, 176)
		b:ball(4.2, 3.6, 4.2, 0, 3.7, 0, p, { t = 0.25, m = "Glass" }):ball(2.6, 2, 2.6, 0, 3.7, 0, deep, { t = 0.1 })
		b:ball(4.4, 0.9, 4.4, 0, 2.5, 0, deep, { t = 0.15 }):ball(1.1, 0.6, 0.8, -1, 4.9, -0.9, WHITE, { t = 0.35, r = { 0, 0, 25 } })
		b:eyes(0.8, 3.7, -1.85, 1):smile(2.95, -2.05, 0.8):cheeks(1.35, 3.1, -1.75, 0.55, rgb(255, 90, 150))
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			local x, z = math.cos(a) * 1.35, math.sin(a) * 1.35
			b:at("leg" .. i, x, 2.4, z):ball(0.75, 1.6, 0.75, x, 1.7, z, p, { t = 0.1 }):ball(0.55, 1.3, 0.55, x * 1.12, 0.65, z * 1.12, deep)
		end
	end,
	idle = { bob = { 0.35, 1.8 }, leg0 = { "z", 14, 3 }, leg1 = { "z", 14, 3, 1 }, leg2 = { "z", 14, 3, 2 }, leg3 = { "z", 14, 3, 3 }, leg4 = { "z", 14, 3, 4 }, leg5 = { "z", 14, 3, 5 } },
	special = { time = 1.8, body = { move = { 0, 2.6, 0 }, turn = { 0, 360, 0 } } }, -- a slow pirouette
}
C.Robot = {
	make = function(b)
		local blue, light, dark = rgb(76, 178, 244), rgb(212, 236, 250), rgb(54, 84, 138)
		b:box(2.8, 2.2, 2, 0, 1.9, 0, blue):box(1.7, 1.1, 0.2, 0, 1.9, -1.02, light):ball(0.45, 0.45, 0.3, -0.45, 2, -1.15, rgb(255, 92, 84), { m = "Neon" }):ball(0.45, 0.45, 0.3, 0.45, 2, -1.15, rgb(122, 240, 112), { m = "Neon" })
		b:at("head", 0, 3.1, 0):tube(1, 0.5, 0, 3.1, 0, dark):box(3.6, 2.5, 2.6, 0, 4.5, 0, light):box(3, 1.8, 0.2, 0, 4.5, -1.3, rgb(30, 44, 82))
		b:ball(0.75, 0.9, 0.2, 0.75, 4.7, -1.42, rgb(110, 255, 226), { m = "Neon", two = true }):box(1, 0.2, 0.15, 0, 3.95, -1.42, rgb(110, 255, 226), { m = "Neon" })
		b:tube(0.9, 0.5, 2, 4.5, 0, blue, { r = { 0, 0, 90 }, two = true })
		b:at("antenna", 0, 5.7, 0):tube(0.2, 1.1, 0, 6.2, 0, dark):ball(0.7, 0.7, 0.7, 0, 6.9, 0, rgb(255, 214, 64), { m = "Neon" })
		for _, k in { { "armR", 1 }, { "armL", -1 } } do
			b:at(k[1], k[2] * 1.5, 2.6, 0):tube(0.45, 1.4, k[2] * 1.75, 2, 0, dark, { r = { 0, 0, k[2] * 12 } }):ball(0.9, 0.9, 0.9, k[2] * 1.95, 1.2, 0, blue)
		end
		b:feet(0.8, 0, 1.2, 1.7, dark)
	end,
	idle = { bob = { 0.08, 4 }, head = { "y", 14, 1.1 }, antenna = { "z", 14, 5 }, armL = { "x", 20, 2 }, armR = { "x", 20, 2, 3 } },
	special = { time = 1.5, head = { turn = { 0, 360, 0 } }, armL = { turn = { -170, 0, 0 } }, armR = { turn = { -170, 0, 0 } } }, -- head spin
}
C.Alien = {
	make = function(b)
		local g, deep = rgb(178, 108, 255), rgb(134, 66, 222)
		b:ball(2.1, 2.5, 1.8, 0, 1.8, 0, g):ball(1.3, 1.5, 0.8, 0, 1.75, -0.6, rgb(222, 190, 255))
		b:at("head", 0, 2.9, 0):ball(4.2, 3.2, 3, 0, 4.3, 0, g):ball(2.4, 1.5, 2, 0, 3.2, -0.2, g)
		b:ball(1.35, 1.75, 0.6, 1.02, 4.3, -1.25, INK, { two = true, r = { 0, -18, -20 } }):ball(0.42, 0.5, 0.3, 0.85, 4.75, -1.58, WHITE, { m = "Neon" }):ball(0.42, 0.5, 0.3, -1.2, 4.75, -1.58, WHITE, { m = "Neon" })
		b:smile(3, -1.2, 0.6)
		for _, k in { { "antR", 1 }, { "antL", -1 } } do
			b:at(k[1], k[2] * 0.8, 5.6, 0):tube(0.22, 1.5, k[2] * 1.05, 6.2, 0, deep, { r = { 0, 0, -k[2] * 20 } }):ball(0.75, 0.75, 0.75, k[2] * 1.35, 7, 0, rgb(170, 255, 90), { m = "Neon" })
		end
		b:at("armR", 1, 2.4, 0):ball(0.45, 1.6, 0.45, 1.35, 1.75, -0.1, g, { r = { 0, 0, 25 } }):at("armL", -1, 2.4, 0):ball(0.45, 1.6, 0.45, -1.35, 1.75, -0.1, g, { r = { 0, 0, -25 } })
		b:feet(0.6, 0, 0.9, 1.4, deep)
	end,
	idle = { bob = { 0.16, 2 }, head = { "z", 7, 1.4 }, antL = { "z", 12, 4 }, antR = { "z", 12, 4, 2 }, armL = { "x", 25, 2.2 }, armR = { "x", 25, 2.2, 3 } },
	special = { time = 1.8, body = { move = { 0, 3, 0 }, turn = { 0, 720, 0 } }, armL = { turn = { 0, 0, -110 } }, armR = { turn = { 0, 0, 110 } } }, -- lifts off
}
C.Banana = {
	make = function(b)
		local y, deep, tip = rgb(255, 220, 58), rgb(244, 186, 32), rgb(112, 78, 40)
		b:ball(1.9, 2.2, 1.9, 0, 1.6, 0.35, y, { r = { -24, 0, 0 } }):ball(2.2, 2.5, 2.1, 0, 2.9, -0.05, y, { r = { -8, 0, 0 } }):ball(2.1, 2.5, 2, 0, 4.3, 0, y, { r = { 10, 0, 0 } }):ball(1.6, 2.1, 1.6, 0, 5.6, 0.45, y, { r = { 28, 0, 0 } })
		b:tube(0.6, 0.9, 0, 6.8, 1.05, tip, { r = { 30, 0, 0 } }):box(0.25, 3.6, 0.3, 0, 3.6, 1, deep, { r = { 4, 0, 0 } })
		b:at("shades", 0, 4.6, -1):box(1.15, 0.75, 0.25, 0.65, 4.6, -1.08, INK, { two = true, r = { 0, -8, 0 } }):box(2.6, 0.2, 0.25, 0, 4.92, -1.05, INK):box(0.4, 0.14, 0.1, 0.5, 4.75, -1.23, WHITE, { two = true, r = { 0, 0, 30 } })
		b:at("body"):smile(3.75, -1.02, 0.95):cheeks(0.8, 3.95, -0.9, 0.4)
		b:at("armR", 1, 3.2, 0):ball(0.42, 1.7, 0.42, 1.45, 2.7, 0, deep, { r = { 0, 0, 35 } }):ball(0.7, 0.7, 0.7, 1.95, 2, 0, WHITE)
		b:at("armL", -1, 3.2, 0):ball(0.42, 1.7, 0.42, -1.45, 2.7, 0, deep, { r = { 0, 0, -35 } }):ball(0.7, 0.7, 0.7, -1.95, 2, 0, WHITE)
		b:feet(0.65, 0.2, 1.1, 1.8, rgb(255, 96, 88))
	end,
	idle = { bob = { 0.2, 4.2 }, body = { "z", 6, 2.1 }, armL = { "x", 40, 4.2 }, armR = { "x", 40, 4.2, 3.1 } },
	special = { time = 1.6, body = { turn = { 0, 360, 0 }, move = { 0, 1, 0 } }, shades = { move = { 0, 1, 0 } }, armL = { turn = { 0, 0, -120 } } }, -- disco
}
C.Shark = {
	make = function(b)
		local s, belly = rgb(84, 144, 206), rgb(236, 244, 250)
		b:ball(3.5, 4.4, 3.4, 0, 2.9, 0.1, s):ball(2.8, 3.5, 2, 0, 2.5, -0.85, belly):ball(2.9, 1.7, 2.4, 0, 4.3, -0.8, s)
		b:eyes(0.95, 4.35, -1.7, 0.8, { lid = rgb(66, 120, 180), tilt = -16 })
		b:ball(2.2, 1.2, 0.6, 0, 3, -1.78, rgb(120, 30, 48))
		for i = -2, 2 do
			b:tri(0.4, 0.4, 0.2, i * 0.38, 3.32 - math.abs(i) * 0.07, -2.02, TEETH, { r = { 0, 0, 180 } })
		end
		b:at("fin", 0, 4.6, 1.2):tri(2, 1.9, 0.4, 0, 5.4, 1.2, s, { r = { 18, 90, 0 } })
		b:at("tail", 0, 1.4, 1.6):ball(1.2, 1.1, 2, 0, 1.5, 2.3, s):tri(1.2, 1.9, 0.35, 0, 2.4, 3.4, s, { r = { 35, 90, 0 } }):tri(1, 1.2, 0.35, 0, 0.95, 3.2, s, { r = { 140, 90, 0 } })
		b:at("armR", 1.6, 2.9, 0):tri(1.1, 1.9, 0.35, 2.2, 2.2, 0, s, { r = { 0, 0, -120 } }):at("armL", -1.6, 2.9, 0):tri(1.1, 1.9, 0.35, -2.2, 2.2, 0, s, { r = { 0, 0, 120 } })
		b:feet(0.9, 0, 1.2, 1.7, rgb(66, 120, 180))
	end,
	idle = { bob = { 0.1, 2.2 }, tail = { "y", 26, 3 }, armL = { "z", 14, 2.4 }, armR = { "z", -14, 2.4 }, fin = { "z", 5, 2 } },
	special = { time = 1.3, body = { move = { 0, 0.4, -1.6 }, turn = { 16, 0, 0 }, beats = 2 }, tail = { turn = { 0, 40, 0 }, beats = 5 } }, -- chomp chomp
}
C.Television = {
	make = function(b)
		local wood, dark, scr = rgb(236, 136, 62), rgb(170, 84, 40), rgb(94, 232, 244)
		b:box(4.6, 3.4, 2.6, 0, 3, 0, wood):box(3.2, 2.6, 0.3, -0.5, 3, -1.3, dark):box(2.9, 2.3, 0.3, -0.5, 3, -1.36, scr, { m = "Neon" }):box(2.9, 0.12, 0.05, -0.5, 3.75, -1.53, WHITE, { t = 0.4, m = "Neon" })
		b:ball(0.6, 0.8, 0.15, 0.2, 3.35, -1.54, INK):ball(0.6, 0.8, 0.15, -1.2, 3.35, -1.54, INK):ball(1.2, 0.6, 0.15, -0.5, 2.5, -1.54, INK):ball(0.7, 0.25, 0.12, -0.5, 2.36, -1.6, rgb(255, 122, 140))
		b:tube(0.6, 0.3, 1.7, 3.9, -1.35, rgb(255, 230, 150), { r = { 90, 0, 0 } }):tube(0.6, 0.3, 1.7, 3.05, -1.35, rgb(255, 230, 150), { r = { 90, 0, 0 } }):box(0.8, 0.1, 0.1, 1.7, 2.2, -1.33, dark):box(0.8, 0.1, 0.1, 1.7, 1.95, -1.33, dark)
		b:at("ears", 0, 4.6, 0):tube(0.18, 2.3, 0.75, 5.7, 0, INK, { r = { 0, 0, -28 }, two = true }):ball(0.5, 0.5, 0.5, 1.3, 6.75, 0, rgb(255, 92, 84), { two = true }):ball(1, 0.6, 1, 0, 4.7, 0, dark)
		b:feet(1.3, 0, 0.9, 1.5, dark)
	end,
	idle = { bob = { 0.1, 2.8 }, ears = { "z", 9, 3.2 }, body = { "z", 2.5, 1.4 } },
	special = { time = 1.2, body = { turn = { 0, 0, 12 }, beats = 7 }, ears = { turn = { 0, 180, 0 } } }, -- bad reception
}
C.Cat = {
	make = function(b)
		local o, light, dark = rgb(255, 164, 70), rgb(255, 238, 210), rgb(228, 112, 36)
		b:ball(2.8, 2.7, 2.8, 0, 1.8, 0.3, o):ball(1.9, 2, 1.2, 0, 1.7, -0.75, light)
		b:at("head", 0, 3, 0):ball(3.8, 3, 3, 0, 4.1, -0.3, o):ball(1.7, 1.1, 0.8, 0, 3.6, -1.5, light)
		b:tri(1.3, 1.4, 0.5, 1.2, 5.6, -0.1, o, { two = true, r = { 0, 0, -16 } }):tri(0.75, 0.85, 0.3, 1.2, 5.5, -0.32, rgb(255, 160, 170), { two = true, r = { 0, 0, -16 } })
		b:eyes(0.85, 4.35, -1.55, 0.95, { iris = rgb(110, 214, 90) }):ball(0.38, 0.28, 0.25, 0, 3.98, -1.92, rgb(255, 110, 130)):ball(0.65, 0.4, 0.2, 0, 3.4, -1.86, rgb(96, 26, 44))
		b:box(1.2, 0.08, 0.08, 1.75, 3.75, -1.35, INK, { two = true, r = { 0, 20, 8 } }):box(1.2, 0.08, 0.08, 1.75, 3.45, -1.35, INK, { two = true, r = { 0, 20, -6 } })
		b:box(0.3, 0.2, 1, 0, 5.52, -0.6, dark):box(0.26, 0.2, 0.8, 0.5, 5.42, -0.6, dark, { two = true })
		b:at("tail", 0, 1.4, 1.5):ball(0.8, 0.8, 1.8, 0, 1.6, 2.2, o):ball(0.75, 1.9, 0.75, 0, 2.7, 2.9, o):ball(0.8, 0.9, 0.8, 0, 3.6, 2.95, light)
		b:feet(0.85, -0.6, 1, 1.4, light)
	end,
	idle = { bob = { 0.1, 2 }, head = { "z", 6, 1.1 }, tail = { "z", 24, 2.2 } },
	special = { time = 1.5, body = { move = { 0, 2.4, 0 }, turn = { -360, 0, 0 } }, tail = { turn = { 0, 0, 60 }, beats = 3 } }, -- backflip
}
C.Spaceship = {
	make = function(b)
		local hull, trim, glass = rgb(226, 232, 244), rgb(255, 82, 120), rgb(130, 236, 255)
		b:ball(6, 1.7, 6, 0, 2.6, 0, hull):ball(4.2, 1.2, 4.2, 0, 2, 0, rgb(160, 172, 200)):tube(6.2, 0.3, 0, 2.6, 0, trim)
		b:ball(3, 2.9, 3, 0, 3.7, 0, glass, { t = 0.35, m = "Glass" }):ball(1.9, 1.9, 1.9, 0, 3.6, 0.1, rgb(255, 214, 64)):eyes(0.45, 3.95, -0.8, 0.62):smile(3.3, -0.85, 0.5)
		b:at("lamps", 0, 2.6, 0)
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			b:ball(0.6, 0.6, 0.6, math.cos(a) * 2.75, 2.75, math.sin(a) * 2.75, if i % 2 == 0 then rgb(255, 230, 90) else rgb(120, 255, 190), { m = "Neon" })
		end
		b:at("beam", 0, 1.6, 0):tube(1.8, 0.35, 0, 1.35, 0, trim):ball(1.6, 1.8, 1.6, 0, 0.7, 0, glass, { m = "Neon", t = 0.4 })
	end,
	idle = { bob = { 0.4, 1.6 }, lamps = { spin = 90 }, body = { "z", 5, 1.2 } },
	special = { time = 1.6, body = { move = { 0, 2, 0 }, turn = { 0, 720, 0 } }, lamps = { turn = { 0, -1080, 0 } } }, -- barrel spin
}
C.Penguin = {
	make = function(b)
		local n, belly, beak = rgb(58, 76, 130), rgb(248, 250, 255), rgb(255, 168, 44)
		b:ball(3.4, 4.4, 3.2, 0, 2.6, 0.1, n):ball(2.6, 3.3, 1.6, 0, 2.2, -0.9, belly):ball(2.7, 1.9, 1.2, 0, 3.9, -1, belly)
		b:eyes(0.62, 4.1, -1.5, 0.75):ball(0.95, 0.5, 1, 0, 3.5, -1.8, beak):cheeks(1.05, 3.45, -1.45, 0.5)
		b:at("scarf", 0, 3, 0):tube(3.45, 0.6, 0, 3.02, -0.05, rgb(255, 82, 92)):box(0.65, 1.4, 0.25, 0.85, 2.3, -1.72, rgb(255, 82, 92), { r = { -8, 0, 10 } })
		b:at("armR", 1.6, 3, 0):ball(0.6, 2.3, 1.1, 1.85, 2.2, 0, n, { r = { 0, 0, 18 } }):at("armL", -1.6, 3, 0):ball(0.6, 2.3, 1.1, -1.85, 2.2, 0, n, { r = { 0, 0, -18 } })
		b:feet(0.75, -0.5, 1.2, 1.7, beak)
	end,
	idle = { bob = { 0.08, 3 }, body = { "z", 7, 3 }, armL = { "z", -16, 3 }, armR = { "z", 16, 3 }, scarf = { "z", 7, 3 } },
	special = { time = 1.4, armL = { turn = { 0, 0, -80 }, beats = 5 }, armR = { turn = { 0, 0, 80 }, beats = 5 }, body = { move = { 0, 1.2, 0 } } }, -- tries to fly
}
C.Volcano = {
	make = function(b)
		local rock, dark, lava = rgb(150, 92, 86), rgb(112, 64, 66), rgb(255, 122, 28)
		b:tube(5, 1.3, 0, 0.9, 0, dark):tube(4.3, 1.2, 0, 2, 0, rock):tube(3.6, 1.2, 0, 3.1, 0, rock):tube(2.9, 1.1, 0, 4.1, 0, dark):tube(2.3, 0.3, 0, 4.7, 0, lava, { m = "Neon" })
		b:box(0.7, 1.6, 0.3, 1.2, 3.8, -1.2, lava, { m = "Neon", r = { -16, -40, 0 } }):box(0.55, 1.2, 0.3, -1.35, 3.6, -1.1, lava, { m = "Neon", r = { -16, 45, 0 } }):ball(0.8, 0.5, 0.4, 1.4, 2.95, -1.45, lava, { m = "Neon" })
		b:eyes(0.8, 2.9, -1.75, 0.95, { iris = rgb(255, 160, 40) }):smile(1.85, -2.05, 1.2):cheeks(1.45, 2.1, -1.65, 0.55, rgb(255, 150, 90))
		b:at("puff", 0, 4.8, 0):ball(1.2, 1.1, 1.2, 0.2, 5.6, 0, rgb(255, 186, 60), { m = "Neon" }):ball(0.8, 0.8, 0.8, -0.6, 6.3, 0.2, lava, { m = "Neon" }):ball(0.55, 0.55, 0.55, 0.6, 6.7, -0.1, rgb(255, 224, 120), { m = "Neon" })
		b:feet(1.3, -0.6, 1.4, 1.8, dark)
	end,
	idle = { bob = { 0.06, 2 }, puff = { "z", 10, 3.5 }, body = { "z", 1.5, 6 } },
	special = { time = 1.5, body = { turn = { 0, 0, 5 }, beats = 10 }, puff = { move = { 0, 3, 0 }, turn = { 0, 360, 0 } } }, -- small eruption
}
C.Ghost = {
	make = function(b)
		local w, blue = rgb(240, 246, 255), rgb(170, 200, 255)
		b:ball(3.6, 3.8, 3.3, 0, 3.9, 0, w, { t = 0.12 }):tube(3.5, 1.8, 0, 2.9, 0, w, { t = 0.12 })
		b:eyes(0.72, 4.3, -1.45, 0.95, { iris = rgb(120, 150, 255) }):smile(3.3, -1.78, 0.9, { open = 0.9 }):cheeks(1.25, 3.55, -1.42, 0.55, rgb(180, 190, 255))
		for i = 0, 5 do
			local a = (i + 0.5) / 6 * math.pi * 2
			b:at("hem" .. (i % 2), 0, 2.4, 0):ball(1.25, 1.6, 1.25, math.cos(a) * 1.25, 1.8, math.sin(a) * 1.25, if i % 2 == 0 then w else blue, { t = 0.15 })
		end
		b:at("armR", 1.6, 3.6, -0.3):ball(0.75, 1.5, 0.75, 1.95, 3.4, -0.5, w, { t = 0.1, r = { 30, 0, 40 } }):at("armL", -1.6, 3.6, -0.3):ball(0.75, 1.5, 0.75, -1.95, 3.4, -0.5, w, { t = 0.1, r = { 30, 0, -40 } })
	end,
	idle = { bob = { 0.5, 1.5 }, hem0 = { "y", 16, 2 }, hem1 = { "y", -16, 2 }, armL = { "x", 22, 2 }, armR = { "x", 22, 2, 1 } },
	special = { time = 1.3, body = { move = { 0, 0.6, -2 } }, armL = { turn = { -90, 0, -20 } }, armR = { turn = { -90, 0, 20 } } }, -- boo!
}
C.Pizza = {
	make = function(b)
		local cheese, crust, pep = rgb(255, 208, 84), rgb(222, 148, 70), rgb(226, 62, 52)
		b:tri(4.4, 4.6, 0.8, 0, 2.7, 0, cheese, { r = { 0, 0, 180 } }):tube(1.3, 4.9, 0, 5.2, 0, crust, { r = { 0, 0, 90 } }):ball(1.35, 1.35, 1.35, 2.35, 5.2, 0, crust, { two = true })
		b:tube(1, 0.2, -1.2, 4.35, -0.45, pep, { r = { 90, 0, 0 } }):tube(0.9, 0.2, 0.4, 2, -0.45, pep, { r = { 90, 0, 0 } }):tube(0.8, 0.2, 1.4, 4.3, -0.45, pep, { r = { 90, 0, 0 } }):box(0.5, 0.18, 0.2, -0.45, 2.3, -0.45, rgb(86, 190, 80), { r = { 0, 0, 40 } })
		b:eyes(0.62, 3.95, -0.55, 0.85, { look = { 0, 0.05 } }):smile(3.1, -0.45, 0.9)
		b:at("drip", 0, 4.5, 0):ball(0.6, 1.5, 0.95, 1.75, 4.1, 0, rgb(255, 226, 128)):ball(0.5, 1.1, 0.95, -1.9, 4.3, 0, rgb(255, 226, 128))
		b:at("armR", 1.3, 3.4, 0):ball(0.4, 1.5, 0.4, 1.7, 2.8, 0, crust, { r = { 0, 0, 35 } }):at("armL", -1.3, 3.4, 0):ball(0.4, 1.5, 0.4, -1.7, 2.8, 0, crust, { r = { 0, 0, -35 } })
		b:feet(0.55, 0, 0.85, 1.4, crust)
	end,
	idle = { bob = { 0.15, 3.2 }, body = { "z", 5, 1.6 }, armL = { "x", 30, 3.2 }, armR = { "x", 30, 3.2, 3 }, drip = { "z", 5, 1.6 } },
	special = { time = 1.4, body = { move = { 0, 3, 0 }, turn = { 0, 0, 360 } } }, -- tossed in the air
}
C.Turtle = {
	make = function(b)
		local skin, shell, rim = rgb(150, 222, 120), rgb(52, 156, 122), rgb(255, 214, 120)
		b:ball(4.4, 3.4, 4.6, 0, 2.5, 0.4, shell):tube(4.6, 0.5, 0, 1.6, 0.4, rim):ball(3.8, 1.4, 4, 0, 1.2, 0.4, rgb(250, 238, 184))
		b:ball(1.5, 0.5, 1.5, 0, 4.1, 0.4, rgb(98, 204, 158)):ball(1.2, 0.5, 1.2, 1.35, 3.45, 0.4, rgb(98, 204, 158), { two = true, r = { 0, 0, -42 } }):ball(1.2, 0.5, 1.2, 0, 3.45, 1.8, rgb(98, 204, 158), { r = { 42, 0, 0 } })
		b:at("head", 0, 2, -1.6):ball(2.4, 2.2, 2.2, 0, 2.8, -2.6, skin):eyes(0.6, 3.25, -3.35, 0.75, { lid = rgb(122, 196, 96) }):smile(2.35, -3.5, 0.9):cheeks(0.9, 2.55, -3.25, 0.4)
		b:at("tail", 0, 1.2, 2.5):tri(0.7, 1.1, 0.4, 0, 1.2, 3, skin, { r = { 90, 0, 0 } })
		for _, k in { { "legA", 1.6, -0.9 }, { "legB", -1.6, -0.9 }, { "legC", 1.6, 1.7 }, { "legD", -1.6, 1.7 } } do
			b:at(k[1], k[2], 1.2, k[3]):ball(1.3, 1.5, 1.5, k[2], 0.7, k[3], skin)
		end
	end,
	idle = { bob = { 0.05, 1.4 }, head = { "x", 8, 1.2 }, tail = { "y", 20, 3 } },
	special = { time = 1.8, body = { turn = { 0, 360, 0 } }, head = { move = { 0, 0, 1.8 } }, legA = { move = { 0, 0.8, 0 } }, legB = { move = { 0, 0.8, 0 } }, legC = { move = { 0, 0.8, 0 } }, legD = { move = { 0, 0.8, 0 } } }, -- hides and spins
}
C.Lightning = {
	make = function(b)
		local y, core = rgb(255, 224, 40), rgb(255, 250, 190)
		b:box(2, 2.7, 1.1, 0.75, 5.1, 0, y, { m = "Neon", r = { 0, 0, -26 } }):box(3.1, 1.1, 1.1, 0.1, 3.75, 0, y, { m = "Neon", r = { 0, 0, 14 } }):tri(1.7, 2.6, 1.1, -0.3, 2.1, 0, y, { m = "Neon", r = { 0, 0, 164 } })
		b:box(1.2, 1.9, 1.15, 0.75, 5.1, -0.02, core, { r = { 0, 0, -26 } })
		b:eyes(0.6, 4.55, -0.7, 0.9, { iris = rgb(80, 150, 255) }):smile(3.65, -0.62, 0.95)
		b:at("armR", 1.5, 3.8, 0):box(1.4, 0.35, 0.35, 2.1, 3.9, 0, y, { m = "Neon", r = { 0, 0, 30 } }):ball(0.75, 0.75, 0.75, 2.75, 4.3, 0, WHITE)
		b:at("armL", -1.4, 3.6, 0):box(1.4, 0.35, 0.35, -1.95, 3.3, 0, y, { m = "Neon", r = { 0, 0, 30 } }):ball(0.75, 0.75, 0.75, -2.6, 2.95, 0, WHITE)
		b:at("sparks", 0, 3.6, 0):ball(0.4, 0.4, 0.4, 2.6, 6, 0, core, { m = "Neon" }):ball(0.35, 0.35, 0.35, -2.4, 5.2, 0.6, core, { m = "Neon" }):ball(0.3, 0.3, 0.3, 1.8, 1.7, -0.8, core, { m = "Neon" })
	end,
	idle = { bob = { 0.3, 5 }, sparks = { spin = 220 }, body = { "z", 5, 7 }, armL = { "z", 16, 9 }, armR = { "z", -16, 9 } },
	special = { time = 0.9, body = { move = { 1.6, 0.8, 0 }, beats = 6 }, sparks = { turn = { 0, 720, 0 } } }, -- zap
}

-- fusions ------------------------------------------------------------------------------------
C.Dinoster = {
	make = function(b)
		local g, chrome, hot, slot = rgb(84, 200, 124), rgb(208, 218, 230), rgb(255, 120, 40), rgb(40, 40, 54)
		b:box(3.6, 3, 4, 0, 2.6, 0.6, chrome):tube(3, 4, 0, 3.6, 0.6, g, { r = { 90, 0, 0 } }):box(3.8, 0.5, 4.2, 0, 1.2, 0.6, g):box(2.4, 0.2, 0.5, 0, 5.05, 0.2, slot):box(2.4, 0.2, 0.5, 0, 5.05, 1.5, slot)
		b:box(2.4, 0.18, 0.1, 0, 2.6, -1.42, hot, { m = "Neon" }):box(2.4, 0.18, 0.1, 0, 2.1, -1.42, hot, { m = "Neon" }):ball(0.7, 0.7, 0.3, 1.3, 1.75, -1.42, rgb(255, 82, 84))
		b:at("head", 0, 4, -1):ball(1.7, 2.2, 1.7, 0, 4.2, -1.2, g):ball(3, 2.5, 2.8, 0, 5.5, -1.9, g):ball(2.3, 1.4, 1.8, 0, 5, -3, chrome)
		b:eyes(0.75, 6.1, -2.95, 0.95, { iris = hot }):smile(4.75, -3.65, 1.1):tri(0.4, 0.45, 0.2, 0.45, 4.95, -3.82, TEETH, { two = true, r = { 0, 0, 180 } })
		for i, z in { 0.2, 1.5 } do
			b:at("toast" .. i, 0, 4.9, z):box(2, 1.9, 0.4, 0, 5.7, z, rgb(246, 196, 120)):box(2.3, 0.6, 0.42, 0, 6.55, z, rgb(180, 104, 48)):box(1.4, 1.2, 0.46, 0, 5.75, z, rgb(255, 226, 166))
		end
		b:at("tail", 0, 1.9, 2.6):ball(1.2, 1.2, 2, 0, 2, 3.3, g):tube(0.35, 1.8, 0, 2.3, 4.8, slot, { r = { 70, 0, 0 } }):box(1, 0.9, 0.7, 0, 2.7, 5.9, slot):box(0.2, 0.2, 0.7, 0.28, 2.75, 6.5, chrome, { two = true })
		b:at("armR", 1.7, 3, -0.9):ball(0.6, 0.6, 1.3, 1.8, 2.8, -1.6, g):at("armL", -1.7, 3, -0.9):ball(0.6, 0.6, 1.3, -1.8, 2.8, -1.6, g)
		b:feet(1.1, 0.3, 1.5, 2.2, g)
	end,
	idle = { bob = { 0.12, 2.6 }, head = { "z", 6, 1.3 }, tail = { "y", 24, 2.6 }, toast1 = { "x", 6, 3 }, toast2 = { "x", 6, 3, 2 }, armL = { "x", 20, 5 }, armR = { "x", 20, 5, 1.5 } },
	special = { time = 1.7, head = { turn = { -24, 0, 0 } }, toast1 = { move = { 0, 3.4, 0 }, turn = { 360, 0, 0 } }, toast2 = { move = { 0, 2.4, 0 }, turn = { -360, 0, 0 } }, body = { turn = { 0, 0, 3 }, beats = 8 } }, -- the breakfast roar
}
C.RoboJelly = {
	make = function(b)
		local glass, metal, dark, glow = rgb(150, 240, 255), rgb(190, 204, 226), rgb(70, 88, 130), rgb(255, 92, 214)
		b:ball(4.6, 4.2, 4.6, 0, 4.4, 0, glass, { t = 0.5, m = "Glass" }):tube(4.7, 0.8, 0, 3.2, 0, metal):tube(4.9, 0.25, 0, 3.2, 0, glow, { m = "Neon" })
		b:box(2.9, 1.2, 0.5, 0, 4.4, -1.95, dark):box(2.6, 0.9, 0.3, 0, 4.4, -2.12, rgb(20, 26, 50)):ball(0.6, 0.6, 0.2, 0.65, 4.4, -2.3, glow, { m = "Neon", two = true }):box(0.9, 0.16, 0.1, 0, 3.2, -2.5, WHITE, { m = "Neon" })
		b:at("gearA", 0, 4.6, 0.3)
		for i = 0, 2 do
			b:box(2.4, 0.5, 0.4, 0, 4.7, 0.3, rgb(255, 206, 70), { r = { 0, 0, i * 60 } })
		end
		b:tube(1.1, 0.6, 0, 4.7, 0.3, rgb(232, 158, 40), { r = { 90, 0, 0 } })
		b:at("antenna", 0, 6.3, 0):tube(0.2, 1, 0, 6.8, 0, metal):ball(0.65, 0.65, 0.65, 0, 7.4, 0, glow, { m = "Neon" })
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			local x, z = math.cos(a) * 1.6, math.sin(a) * 1.6
			b:at("leg" .. i, x, 2.8, z):tube(0.45, 1.1, x, 2.3, z, metal):ball(0.65, 0.65, 0.65, x * 1.05, 1.65, z * 1.05, dark):tube(0.35, 0.9, x * 1.1, 1.1, z * 1.1, metal):ball(0.6, 0.6, 0.6, x * 1.15, 0.5, z * 1.15, glow, { m = "Neon" })
		end
	end,
	idle = { bob = { 0.4, 1.8 }, gearA = { spin = 60, axis = "z" }, antenna = { "z", 14, 4 }, leg0 = { "z", 12, 3 }, leg1 = { "z", 12, 3, 1 }, leg2 = { "z", 12, 3, 2 }, leg3 = { "z", 12, 3, 3 }, leg4 = { "z", 12, 3, 4 }, leg5 = { "z", 12, 3, 5 } },
	special = { time = 1.8, body = { move = { 0, 2.5, 0 }, turn = { 0, -720, 0 } }, gearA = { turn = { 0, 0, 720 } } }, -- overclocked
}
C.CosmicBanana = {
	make = function(b)
		local v, peel, star = rgb(104, 62, 214), rgb(255, 214, 60), rgb(120, 255, 236)
		b:ball(2, 2.6, 2, 0, 4, 0, v, { r = { -8, 0, 0 } }):ball(1.9, 2.6, 1.9, 0, 5.6, 0.1, v, { r = { 8, 0, 0 } }):ball(1.4, 1.8, 1.4, 0, 6.9, 0.45, rgb(140, 92, 246), { r = { 20, 0, 0 } })
		for _, q in { { 0.8, 6.2, -0.55 }, { -0.75, 4, -0.7 }, { 0.6, 3.5, -0.8 }, { -0.5, 7, -0.25 } } do
			b:ball(0.3, 0.3, 0.2, q[1], q[2], q[3], star, { m = "Neon" })
		end
		b:ball(1, 1.35, 0.5, 0.62, 5.7, -0.85, INK, { two = true, r = { 0, -14, -18 } }):ball(0.32, 0.4, 0.25, 0.5, 6.05, -1.12, WHITE, { m = "Neon" }):ball(0.32, 0.4, 0.25, -0.75, 6.05, -1.12, WHITE, { m = "Neon" }):smile(4.75, -1, 0.8)
		b:ball(2.3, 2.2, 2.3, 0, 2.3, 0, peel)
		for i = 0, 3 do
			local a = i / 4 * 360 + 45
			local x, z = math.sin(math.rad(a)) * 1.55, math.cos(math.rad(a)) * 1.55
			b:at("peel" .. i, x * 0.6, 3.1, z * 0.6):ball(1.3, 2.4, 0.45, x, 2.6, z, peel, { r = { 0, a, 0 }, after = CFrame.Angles(-0.5, 0, 0) }):ball(0.9, 1.3, 0.4, x * 1.42, 1.65, z * 1.42, rgb(255, 240, 160), { r = { 0, a, 0 }, after = CFrame.Angles(-0.8, 0, 0) })
		end
		b:at("antR", 0.4, 7.5, 0.4):tube(0.18, 1, 0.65, 8, 0.4, peel, { r = { 0, 0, -20 } }):ball(0.6, 0.6, 0.6, 0.85, 8.6, 0.4, star, { m = "Neon" }):at("antL", -0.4, 7.5, 0.4):tube(0.18, 1, -0.65, 8, 0.4, peel, { r = { 0, 0, 20 } }):ball(0.6, 0.6, 0.6, -0.85, 8.6, 0.4, star, { m = "Neon" })
		b:at("orbit", 0, 4.6, 0)
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			b:box(1.45, 0.14, 0.5, math.cos(a) * 2.7, 4.6 + math.sin(a) * 0.5, math.sin(a) * 2.7, if i % 3 == 0 then star else rgb(255, 120, 224), { m = "Neon", r = { 0, 90 - math.deg(a), 0 }, t = 0.15 })
		end
		b:ball(0.9, 0.9, 0.9, 2.75, 4.7, 0, rgb(255, 150, 80))
		b:feet(0.6, 0, 1, 1.6, v)
	end,
	idle = { bob = { 0.35, 1.7 }, orbit = { spin = 70 }, antL = { "z", 12, 4 }, antR = { "z", 12, 4, 2 }, peel0 = { "x", 7, 2 }, peel1 = { "x", 7, 2, 1 }, peel2 = { "x", 7, 2, 2 }, peel3 = { "x", 7, 2, 3 } },
	special = { time = 2, body = { move = { 0, 2.4, 0 }, turn = { 0, 360, 0 } }, orbit = { turn = { 50, 720, 0 } } }, -- goes supernova
}
C.SharkVision = {
	make = function(b)
		local s, dark, scr, belly = rgb(70, 116, 196), rgb(40, 60, 112), rgb(80, 240, 236), rgb(232, 242, 252)
		b:ball(4, 4.6, 4, 0, 3.4, 0.5, s):box(4.2, 3, 1.6, 0, 3.2, -1.2, dark):box(3.6, 2.4, 0.3, 0, 3.2, -1.95, scr, { m = "Neon" })
		for i, c in { rgb(255, 92, 92), rgb(255, 220, 70), rgb(110, 240, 110), rgb(90, 130, 255), rgb(230, 100, 255) } do
			b:box(0.72, 0.5, 0.06, -2.16 + i * 0.72, 2.28, -2.12, c, { m = "Neon" })
		end
		b:ball(0.65, 0.85, 0.12, 0.85, 3.85, -2.13, INK, { two = true }):ball(2.2, 0.9, 0.12, 0, 3, -2.12, rgb(110, 26, 48))
		for i = -2, 2 do
			b:tri(0.4, 0.4, 0.12, i * 0.4, 3.24, -2.2, TEETH, { r = { 0, 0, 180 } })
		end
		b:ball(3, 1.4, 2.6, 0, 5.1, -0.6, s):ball(3.4, 1.2, 3, 0, 1.4, 0, belly)
		b:at("fin", 0, 5.4, 1):tri(2.2, 2.4, 0.45, 0, 6.6, 1, s, { r = { 18, 90, 0 } })
		b:at("ears", 0, 5.6, -0.5):tube(0.18, 2, 1, 6.6, -0.6, INK, { r = { 0, 0, -28 }, two = true }):ball(0.5, 0.5, 0.5, 1.5, 7.55, -0.6, scr, { m = "Neon", two = true })
		b:at("tail", 0, 1.8, 2.2):ball(1.4, 1.3, 2.2, 0, 2, 3, s):tri(1.4, 2.2, 0.4, 0, 3.1, 4.3, s, { r = { 35, 90, 0 } }):tri(1.1, 1.4, 0.4, 0, 1.4, 4.1, s, { r = { 140, 90, 0 } })
		b:at("armR", 2.1, 2.9, 0):tri(1.2, 2, 0.4, 2.7, 2.2, 0.1, s, { r = { 0, 0, -125 } }):at("armL", -2.1, 2.9, 0):tri(1.2, 2, 0.4, -2.7, 2.2, 0.1, s, { r = { 0, 0, 125 } })
		b:feet(1.1, 0, 1.3, 1.8, dark)
	end,
	idle = { bob = { 0.1, 2.4 }, tail = { "y", 26, 3 }, ears = { "z", 8, 3 }, fin = { "z", 5, 2 }, armL = { "z", 14, 2.4 }, armR = { "z", -14, 2.4 } },
	special = { time = 1.4, body = { move = { 0, 0.5, -1.8 }, turn = { 14, 0, 0 }, beats = 2 }, ears = { turn = { 0, 0, 20 }, beats = 6 }, tail = { turn = { 0, 40, 0 }, beats = 5 } }, -- live from the deep
}
C.AstroCat = {
	make = function(b)
		local suit, trim, o, glass = rgb(244, 246, 252), rgb(76, 124, 246), rgb(255, 164, 70), rgb(170, 232, 255)
		b:ball(3, 3, 2.8, 0, 2.3, 0, suit):tube(3.05, 0.35, 0, 1.8, 0, trim):box(1.4, 0.9, 0.3, 0, 2.6, -1.3, rgb(210, 218, 236)):ball(0.35, 0.35, 0.2, -0.35, 2.65, -1.48, rgb(255, 92, 84), { m = "Neon" }):ball(0.35, 0.35, 0.2, 0.3, 2.65, -1.48, rgb(120, 240, 120), { m = "Neon" })
		b:at("head", 0, 3.6, 0):ball(3, 2.4, 2.4, 0, 5.1, 0, o):ball(1.4, 0.9, 0.7, 0, 4.7, -1.05, rgb(255, 238, 210)):tri(1, 1.1, 0.4, 0.95, 6.25, 0, o, { two = true, r = { 0, 0, -16 } })
		b:eyes(0.66, 5.35, -1.05, 0.8, { iris = rgb(90, 200, 255) }):ball(0.32, 0.24, 0.2, 0, 4.98, -1.4, rgb(255, 110, 130)):ball(0.5, 0.32, 0.18, 0, 4.55, -1.36, rgb(96, 26, 44))
		b:ball(4.6, 4.4, 4.4, 0, 5.3, 0, glass, { t = 0.7, m = "Glass" }):tube(3.3, 0.5, 0, 3.6, 0, trim):ball(0.9, 0.5, 0.4, -1.2, 6.6, -1.5, WHITE, { t = 0.3, r = { 0, 0, 25 } })
		b:at("body"):box(2.4, 2.4, 1, 0, 2.7, 1.7, rgb(200, 208, 226)):tube(0.9, 1, 0.7, 1.4, 1.8, rgb(120, 130, 160), { two = true })
		b:at("flame", 0, 1, 1.8):ball(0.8, 1.4, 0.8, 0.7, 0.5, 1.8, rgb(255, 160, 40), { m = "Neon", two = true }):ball(0.45, 0.9, 0.45, 0.7, 0.5, 1.8, rgb(255, 240, 150), { m = "Neon", two = true })
		b:at("tail", 0, 1.6, 2.2):ball(0.7, 0.7, 1.6, 0, 1.9, 2.8, o):ball(0.7, 1.8, 0.7, 0, 2.9, 3.4, o)
		for _, k in { { "armR", 1 }, { "armL", -1 } } do
			b:at(k[1], k[2] * 1.4, 3, 0):ball(0.9, 1.9, 0.9, k[2] * 1.8, 2.3, -0.1, suit, { r = { 0, 0, k[2] * 28 } }):ball(0.85, 0.85, 0.85, k[2] * 2.25, 1.5, -0.1, trim)
		end
		b:feet(0.8, 0, 1.2, 1.7, trim)
	end,
	idle = { bob = { 0.45, 1.5 }, head = { "z", 7, 1.1 }, tail = { "z", 24, 2 }, armL = { "z", -14, 1.5 }, armR = { "z", 14, 1.5, 1 }, flame = { "z", 5, 14 } },
	special = { time = 2, body = { move = { 0, 4, 0 }, turn = { 0, 360, 0 } }, flame = { move = { 0, -0.5, 0 } }, armR = { turn = { 0, 0, 150 } } }, -- lift-off
}
C.LavaPenguin = {
	make = function(b)
		local rock, dark, lava, hot = rgb(74, 58, 76), rgb(48, 38, 54), rgb(255, 108, 26), rgb(255, 208, 70)
		b:ball(3.8, 4.6, 3.6, 0, 2.8, 0.1, rock):ball(2.9, 3.3, 1.7, 0, 2.3, -1, lava, { m = "Neon" }):ball(2.2, 2.4, 1.4, 0, 2.2, -1.35, hot, { m = "Neon" })
		b:tube(3, 0.9, 0, 4.9, 0.1, rock):tube(2.4, 0.8, 0, 5.6, 0.1, dark):tube(1.8, 0.2, 0, 6.05, 0.1, lava, { m = "Neon" })
		b:box(0.4, 1.4, 0.3, 1.2, 5.1, -0.95, lava, { m = "Neon", r = { -12, -40, 8 } }):box(0.35, 1.1, 0.3, -1.25, 5.2, -0.9, lava, { m = "Neon", r = { -12, 42, -6 } }):box(0.25, 1.5, 0.25, 1.85, 3, -0.6, lava, { m = "Neon", r = { 0, 0, 20 } }):box(0.25, 1.2, 0.25, -1.85, 3.4, -0.5, lava, { m = "Neon", r = { 0, 0, -30 } })
		b:eyes(0.72, 4.25, -1.6, 0.9, { iris = lava, lid = rock, tilt = -14 }):ball(1.05, 0.55, 1.1, 0, 3.6, -1.95, rgb(130, 226, 255), { m = "Glass" })
		b:at("puff", 0, 6.1, 0.1):ball(1, 1.3, 1, 0, 6.8, 0.1, hot, { m = "Neon" }):ball(0.7, 0.8, 0.7, 0.5, 7.7, 0.1, lava, { m = "Neon" }):ball(0.5, 0.5, 0.5, -0.4, 8.2, 0, hot, { m = "Neon" })
		b:at("armR", 1.8, 3.4, 0):ball(0.7, 2.5, 1.2, 2.1, 2.5, 0, dark, { r = { 0, 0, 20 } }):ball(0.4, 1, 0.8, 2.45, 1.6, -0.1, lava, { m = "Neon", r = { 0, 0, 20 } })
		b:at("armL", -1.8, 3.4, 0):ball(0.7, 2.5, 1.2, -2.1, 2.5, 0, dark, { r = { 0, 0, -20 } }):ball(0.4, 1, 0.8, -2.45, 1.6, -0.1, lava, { m = "Neon", r = { 0, 0, -20 } })
		b:feet(0.85, -0.5, 1.4, 1.9, rgb(130, 226, 255), { m = "Glass" })
	end,
	idle = { bob = { 0.08, 2.6 }, body = { "z", 6, 2.6 }, puff = { "z", 12, 3.4 }, armL = { "z", -16, 2.6 }, armR = { "z", 16, 2.6 } },
	special = { time = 1.7, puff = { move = { 0, 3.5, 0 }, turn = { 0, 540, 0 } }, body = { turn = { 0, 0, 5 }, beats = 10 }, armL = { turn = { 0, 0, -90 }, beats = 5 }, armR = { turn = { 0, 0, 90 }, beats = 5 } }, -- meltdown
}
C.PhantomPizza = {
	make = function(b)
		local ecto, deep, glow, crust = rgb(150, 255, 206), rgb(66, 206, 170), rgb(255, 96, 220), rgb(110, 92, 190)
		b:tri(5, 4.4, 1, 0, 4.4, 0, ecto, { r = { 0, 0, 180 }, t = 0.25 }):tube(1.5, 5.4, 0, 6.9, 0, crust, { r = { 0, 0, 90 } }):ball(1.6, 1.6, 1.6, 2.65, 6.9, 0, crust, { two = true })
		b:ball(1.15, 1.15, 0.4, 0.8, 5.5, -0.62, glow, { m = "Neon", two = true }):ball(0.55, 0.65, 0.3, 0.75, 5.5, -0.85, INK, { two = true }):ball(0.22, 0.24, 0.16, 0.95, 5.75, -1, WHITE, { m = "Neon" }):ball(0.22, 0.24, 0.16, -0.6, 5.75, -1, WHITE, { m = "Neon" })
		b:ball(1.4, 1.3, 0.4, 0, 4.2, -0.5, rgb(50, 26, 90)):ball(0.8, 0.45, 0.35, 0, 3.8, -0.6, glow):tube(0.7, 0.2, -1.7, 5.9, -0.55, glow, { m = "Neon", r = { 90, 0, 0 } }):tube(0.6, 0.2, 1.8, 6, -0.55, glow, { m = "Neon", r = { 90, 0, 0 } })
		b:at("drip", 0, 6.2, 0):ball(0.8, 2.4, 1.2, 2.2, 5.6, 0, deep, { t = 0.15 }):ball(0.7, 1.8, 1.2, -2.3, 5.9, 0, deep, { t = 0.15 }):ball(0.55, 1.3, 1.15, 1.3, 6, 0, deep, { t = 0.15 }):ball(0.5, 1.1, 1.15, -1.3, 6.1, 0, deep, { t = 0.15 })
		b:at("wisp", 0, 2.6, 0):ball(1.2, 1.6, 1, 0.15, 2.2, 0, deep, { t = 0.2 }):ball(0.8, 1.2, 0.8, -0.25, 1.3, 0.1, ecto, { t = 0.35 }):ball(0.45, 0.8, 0.45, 0.2, 0.6, 0.1, ecto, { t = 0.5 })
		b:at("armR", 1.8, 4.8, 0):ball(0.7, 2, 0.7, 2.5, 4.3, -0.4, ecto, { t = 0.2, r = { 30, 0, 45 } }):at("armL", -1.8, 4.8, 0):ball(0.7, 2, 0.7, -2.5, 4.3, -0.4, ecto, { t = 0.2, r = { 30, 0, -45 } })
	end,
	idle = { bob = { 0.55, 1.4 }, wisp = { "z", 18, 2.4 }, drip = { "z", 4, 1.6 }, body = { "z", 5, 1.4 }, armL = { "x", 24, 1.8 }, armR = { "x", 24, 1.8, 2 } },
	special = { time = 1.6, body = { move = { 0, 0.8, -2.4 }, turn = { 0, 360, 0 } }, armL = { turn = { -100, 0, 0 } }, armR = { turn = { -100, 0, 0 } } }, -- haunted delivery
}
C.ThunderTorto = {
	make = function(b)
		local skin, cloud, storm, bolt = rgb(104, 150, 226), rgb(226, 234, 250), rgb(112, 122, 170), rgb(255, 230, 50)
		b:ball(4.4, 2.6, 4.6, 0, 2.2, 0.5, storm):ball(3, 2.8, 3, 1, 3.6, 0.2, cloud):ball(3, 3, 3, -1, 3.7, 0.8, cloud):ball(2.6, 2.4, 2.6, 0.1, 4.7, 0.4, WHITE):ball(2.2, 2, 2.2, 0.8, 3.7, 2, cloud):tube(4.6, 0.45, 0, 1.5, 0.5, bolt, { m = "Neon" }):ball(3.8, 1.3, 4, 0, 1.2, 0.5, rgb(214, 226, 255))
		b:at("bolts", 0, 3.6, 0.5)
		for _, q in { { 1.9, 5.2, 0, -30 }, { -2, 5.3, 0.6, 30 }, { 0.2, 6.5, 0.5, 0 } } do
			b:box(0.5, 1.2, 0.35, q[1], q[2], q[3], bolt, { m = "Neon", r = { 0, 0, q[4] - 24 } }):box(0.5, 1.2, 0.35, q[1] + math.sin(math.rad(-q[4])) * 0.8, q[2] + 0.8, q[3], bolt, { m = "Neon", r = { 0, 0, q[4] + 24 } })
		end
		b:at("head", 0, 2.2, -1.6):ball(2.6, 2.4, 2.4, 0, 3, -2.7, skin):eyes(0.65, 3.5, -3.55, 0.85, { iris = bolt }):smile(2.45, -3.7, 1):box(1.1, 0.3, 0.3, 0.75, 4.25, -3.45, bolt, { m = "Neon", two = true, r = { 0, 0, -20 } })
		b:at("tail", 0, 1.4, 2.7):box(0.35, 0.35, 1.1, 0.2, 1.6, 3.3, bolt, { m = "Neon", r = { 0, 30, 0 } }):box(0.35, 0.35, 1.1, 0.2, 1.6, 4.1, bolt, { m = "Neon", r = { 0, -30, 0 } })
		for _, k in { { "legA", 1.6, -0.9 }, { "legB", -1.6, -0.9 }, { "legC", 1.6, 1.9 }, { "legD", -1.6, 1.9 } } do
			b:at(k[1], k[2], 1.2, k[3]):ball(1.4, 1.6, 1.6, k[2], 0.75, k[3], skin)
		end
	end,
	idle = { bob = { 0.08, 1.6 }, head = { "x", 8, 1.3 }, tail = { "y", 26, 5 }, bolts = { "y", 8, 9 } },
	special = { time = 1.6, bolts = { move = { 0, 1.8, 0 }, turn = { 0, 720, 0 } }, body = { turn = { 0, 0, 3 }, beats = 12 }, head = { turn = { -26, 0, 0 } } }, -- thunderclap
}
C.Catloaf = {
	make = function(b)
		local crust, bread, dark, butter = rgb(206, 124, 56), rgb(255, 224, 164), rgb(160, 88, 40), rgb(255, 232, 92)
		b:box(3.6, 2.4, 4.6, 0, 1.7, 0.3, crust):tube(3.6, 4.6, 0, 2.9, 0.3, crust, { r = { 90, 0, 0 } }):box(3.2, 2.2, 0.3, 0, 1.75, -2.05, bread):tube(3.2, 0.3, 0, 2.9, -2.05, bread, { r = { 90, 0, 0 } })
		for i = 0, 2 do
			b:box(2, 0.25, 0.35, 0, 4.68, -0.6 + i * 1.2, dark, { r = { 0, 35, 0 } })
		end
		b:eyes(0.8, 3.3, -2.2, 0.95, { iris = rgb(110, 214, 90) }):ball(0.4, 0.3, 0.25, 0, 2.75, -2.35, rgb(255, 110, 130)):ball(0.7, 0.45, 0.2, 0, 2.2, -2.28, rgb(96, 26, 44)):cheeks(1.25, 2.5, -2.2, 0.5)
		b:box(1.2, 0.08, 0.08, 1.9, 2.75, -2.2, INK, { two = true, r = { 0, 10, 8 } }):box(1.2, 0.08, 0.08, 1.9, 2.4, -2.2, INK, { two = true, r = { 0, 10, -6 } })
		b:at("ears", 0, 4.3, -1.6):tri(1.3, 1.4, 0.5, 1.05, 4.95, -1.6, crust, { two = true, r = { 0, 0, -14 } }):tri(0.75, 0.8, 0.3, 1.05, 4.85, -1.85, bread, { two = true, r = { 0, 0, -14 } })
		b:at("butter", 0, 4.8, 0.4):box(1.3, 0.55, 1.3, 0, 5.05, 0.5, butter, { r = { 0, 24, 0 } }):ball(0.7, 1.2, 0.5, 1.4, 4.3, 0.6, butter, { r = { 0, 0, 50 } })
		b:at("tail", 0, 2.2, 2.5):ball(0.8, 0.8, 1.7, 0, 2.4, 3.2, crust):ball(0.75, 1.8, 0.75, 0, 3.4, 3.9, crust):ball(0.8, 0.9, 0.8, 0, 4.3, 3.95, bread)
		for _, k in { { "footR", 1 }, { "footL", -1 } } do
			b:at(k[1], k[2] * 1, 0.6, -1.6):ball(1, 0.8, 1.4, k[2], 0.45, -1.9, bread)
		end
	end,
	idle = { bob = { 0.08, 1.8 }, ears = { "x", 6, 2.4 }, tail = { "z", 26, 2 }, butter = { "y", 10, 1.2 } },
	special = { time = 1.6, body = { move = { 0, 2.2, 0 }, turn = { 0, 0, 360 } }, butter = { move = { 0, 3, 0 }, turn = { 360, 0, 0 } } }, -- butter side up
}
C.StaticSpook = {
	make = function(b)
		local case_, dark, scr, ghost = rgb(92, 72, 156), rgb(56, 42, 104), rgb(150, 180, 255), rgb(236, 244, 255)
		b:box(5, 3.8, 2.8, 0, 2.7, 0.9, case_):box(4.3, 3.1, 0.3, 0, 2.7, -0.52, dark):box(3.9, 2.7, 0.3, 0, 2.7, -0.6, scr, { m = "Neon" })
		for i = 0, 3 do
			b:box(3.9, 0.12, 0.05, 0, 1.75 + i * 0.6, -0.78, WHITE, { t = 0.45, m = "Neon" })
		end
		b:at("spook", 0, 2.8, -0.6):ball(3, 2.9, 2.8, 0, 3.2, -1.7, ghost, { t = 0.08 }):ball(3, 1.2, 1.4, 0, 2, -1, ghost, { t = 0.25 })
		b:eyes(0.66, 3.65, -2.85, 0.95, { iris = rgb(150, 90, 255) }):smile(2.65, -3, 0.95, { open = 0.9 }):cheeks(1.1, 2.95, -2.75, 0.5, rgb(190, 180, 255))
		b:at("armR", 1.3, 3, -1.5):ball(0.8, 0.8, 1.9, 1.9, 3, -2.4, ghost, { t = 0.08, r = { 15, -20, 0 } }):at("armL", -1.3, 3, -1.5):ball(0.8, 0.8, 1.9, -1.9, 3, -2.4, ghost, { t = 0.08, r = { 15, 20, 0 } })
		b:at("ears", 0, 4.6, 0.9):tube(0.18, 2.2, 0.85, 5.6, 0.9, INK, { r = { 0, 0, -32 }, two = true }):ball(0.55, 0.55, 0.55, 1.45, 6.6, 0.9, scr, { m = "Neon", two = true }):ball(1.1, 0.6, 1.1, 0, 4.7, 0.9, dark)
		b:feet(1.5, 0.9, 1, 1.6, dark)
	end,
	idle = { bob = { 0.08, 2.6 }, spook = { "x", 7, 1.6 }, ears = { "z", 12, 5 }, armL = { "x", 20, 1.6 }, armR = { "x", 20, 1.6, 1 } },
	special = { time = 1.5, spook = { move = { 0, 1, -2.6 } }, armL = { move = { 0, 1, -2.6 }, turn = { -40, 0, 0 } }, armR = { move = { 0, 1, -2.6 }, turn = { -40, 0, 0 } }, body = { turn = { 0, 0, 5 }, beats = 9 } }, -- jumps out of the screen
}
C.Eruptosaur = {
	make = function(b)
		local s, dark, lava, hot, belly = rgb(196, 62, 84), rgb(110, 40, 64), rgb(255, 118, 26), rgb(255, 214, 80), rgb(255, 196, 140)
		b:ball(4.4, 3.4, 5.4, 0, 2.6, 0.9, s):ball(3.4, 2.4, 4.2, 0, 1.9, 0.6, belly)
		b:tube(3.4, 1, 0, 4.2, 1.1, dark):tube(2.7, 1, 0, 5, 1.1, dark):tube(2, 0.9, 0, 5.8, 1.1, dark):tube(1.5, 0.2, 0, 6.3, 1.1, lava, { m = "Neon" }):box(0.5, 1.7, 0.3, 1.25, 4.7, 0.05, lava, { m = "Neon", r = { -18, -40, 0 } }):box(0.45, 1.4, 0.3, -1.3, 4.6, 0.2, lava, { m = "Neon", r = { -18, 45, 0 } })
		b:at("neck", 0, 3, -1.4):ball(1.7, 3.6, 1.7, 0, 4.4, -2.3, s, { r = { 22, 0, 0 } }):ball(2.6, 2.1, 2.7, 0, 6.3, -3.2, s):ball(2, 1.3, 1.7, 0, 5.9, -4.2, rgb(222, 88, 100))
		b:eyes(0.68, 6.85, -4.1, 0.85, { iris = hot }):smile(5.6, -4.85, 0.95):tri(0.6, 0.9, 0.35, 0.6, 7.6, -2.9, hot, { two = true, r = { 0, 0, -14 }, m = "Neon" })
		b:at("puff", 0, 6.3, 1.1):ball(1.2, 1.2, 1.2, 0.1, 7, 1.1, hot, { m = "Neon" }):ball(0.9, 0.9, 0.9, 0.6, 7.9, 1.2, lava, { m = "Neon" }):ball(0.6, 0.6, 0.6, -0.5, 8.4, 1, hot, { m = "Neon" })
		b:at("tail", 0, 2.4, 3.2):ball(1.7, 1.5, 2.6, 0, 2.3, 4.2, s):ball(1, 0.9, 2, 0, 2.7, 5.7, s):ball(0.9, 0.9, 0.9, 0, 3, 6.7, lava, { m = "Neon" })
		for _, k in { { "legA", 1.5, -0.8 }, { "legB", -1.5, -0.8 }, { "legC", 1.5, 2.5 }, { "legD", -1.5, 2.5 } } do
			b:at(k[1], k[2], 1.5, k[3]):tube(1.4, 1.8, k[2], 0.9, k[3], s):ball(1.6, 0.7, 1.7, k[2], 0.35, k[3] - 0.1, dark)
		end
	end,
	idle = { bob = { 0.08, 1.6 }, neck = { "x", 7, 1.2 }, tail = { "y", 20, 1.8 }, puff = { "z", 12, 3 } },
	special = { time = 1.8, neck = { turn = { 26, 0, 0 } }, puff = { move = { 0, 4, 0 }, turn = { 0, 540, 0 } }, body = { turn = { 0, 0, 3 }, beats = 10 }, tail = { turn = { 0, 40, 0 }, beats = 3 } }, -- stomps and erupts
}
C.Pengutron = {
	make = function(b)
		local steel, navy, white, glow, beak = rgb(120, 140, 186), rgb(46, 62, 118), rgb(238, 244, 255), rgb(90, 246, 255), rgb(255, 168, 44)
		b:ball(3.6, 4.4, 3.4, 0, 3.4, 0, navy):box(2.3, 2.3, 0.6, 0, 2.8, -1.4, white):tube(1.3, 0.3, 0, 2.9, -1.75, glow, { m = "Neon", r = { 90, 0, 0 } }):tube(0.8, 0.4, 0, 2.9, -1.78, white, { r = { 90, 0, 0 } }):tube(3.7, 0.35, 0, 1.75, 0, steel)
		b:box(2.7, 1.1, 0.5, 0, 4.7, -1.35, rgb(22, 28, 56)):box(0.7, 0.55, 0.15, 0.6, 4.75, -1.65, glow, { m = "Neon", two = true }):box(0.9, 0.5, 1, 0, 3.95, -1.85, beak)
		b:ball(0.35, 0.35, 0.35, 1.6, 4.4, -0.7, steel, { two = true }):ball(0.35, 0.35, 0.35, 1.7, 2.3, -0.6, steel, { two = true })
		b:at("prop", 0, 5.6, 0):tube(0.3, 0.9, 0, 5.95, 0, steel):box(4.2, 0.14, 0.55, 0, 6.4, 0, glow, { t = 0.1 }):box(0.55, 0.14, 4.2, 0, 6.4, 0, glow, { t = 0.1 }):ball(0.6, 0.6, 0.6, 0, 6.5, 0, beak)
		for _, k in { { "armR", 1 }, { "armL", -1 } } do
			b:at(k[1], k[2] * 1.7, 4, 0):ball(0.9, 0.9, 0.9, k[2] * 1.85, 3.9, 0, steel):box(0.35, 2, 1.1, k[2] * 2.2, 2.9, 0, steel, { r = { 0, 0, k[2] * 16 } }):box(0.4, 0.3, 1.15, k[2] * 2.45, 2.05, 0, glow, { m = "Neon", r = { 0, 0, k[2] * 16 } })
		end
		b:at("wheel", 0, 0.9, 0):tube(1.8, 1.1, 0, 0.9, 0, rgb(34, 36, 52), { r = { 0, 0, 90 } }):tube(0.9, 1.2, 0, 0.9, 0, beak, { r = { 0, 0, 90 } }):box(1.3, 0.3, 1.5, 0, 0.9, 0, steel)
	end,
	idle = { bob = { 0.06, 4 }, prop = { spin = 420 }, body = { "x", 4, 1.6 }, armL = { "x", 26, 1.6 }, armR = { "x", 26, 1.6, 3 }, wheel = { "x", 40, 1.6 } },
	special = { time = 1.7, body = { move = { 0, 2.6, 0 } }, prop = { turn = { 0, 1440, 0 } }, armL = { turn = { 0, 0, -90 } }, armR = { turn = { 0, 0, 90 } }, wheel = { turn = { 720, 0, 0 } } }, -- takes off at last
}

for _, more in { require(script.Parent.CandyCreatures), require(script.Parent.BrainrotCreatures), require(script.Parent.Eggs) } do
	for id, c in more do
		C[id] = c
	end
end
local Details = require(script.Parent.Details)

-- built once, then shared by everything that shows the creature
local cache = {}
function C.recipe(id: string, lite: boolean?)
	local r = cache[id]
	if not r then
		local b = B.new()
		C[id].make(b)
		if Details[id] then
			b.fine = true
			Details[id](b)
		end
		b:shade()
		local top, wide, tall = 0, 0, 0
		for _, q in b.parts do
			tall = math.max(tall, q.cf.Position.Y + math.min(q.size.X, q.size.Y, q.size.Z) / 2)
			if q.fine then
				continue
			end
			top = math.max(top, q.cf.Position.Y + q.size.Y / 2)
			wide = math.max(wide, math.abs(q.cf.Position.X) + math.min(q.size.X, q.size.Y) / 2)
		end
		r = { parts = b.parts, pivots = b.pivots, idle = C[id].idle, special = C[id].special, height = top, wide = wide, tall = math.max(top, tall) }
		cache[id] = r
	end
	if not lite then
		return r
	end
	-- the same without the small things, for phones
	if not r.lite then
		r.lite = table.clone(r)
		r.lite.parts = {}
		for _, q in r.parts do
			if not q.fine or math.max(q.size.X, q.size.Y, q.size.Z) >= 1.1 then
				table.insert(r.lite.parts, q)
			end
		end
	end
	return r.lite
end

-- Where somebody can sit on it (in its own size): on the back if there is one, or else on the
-- head. Worked out from the parts, so every new creature can be ridden too.
local seats = {}
local function top(q, x: number, z: number): number?
	local r, h = q.cf.Rotation:Inverse(), q.size / 2
	local o, d = r * (Vector3.new(x, 0, z) - q.cf.Position), r * Vector3.yAxis
	if q.kind == "ball" then
		local a, b = o / h, d / h
		local aa, ab, bb = b:Dot(b), a:Dot(b), a:Dot(a) - 1
		local k = ab * ab - aa * bb
		return if k >= 0 then (math.sqrt(k) - ab) / aa else nil
	end
	local near, far = -math.huge, math.huge
	for _, n in { "X", "Y", "Z" } do
		if math.abs(d[n]) < 1e-5 then
			if math.abs(o[n]) > h[n] then
				return nil
			end
		else
			local a, b = (-h[n] - o[n]) / d[n], (h[n] - o[n]) / d[n]
			near, far = math.max(near, math.min(a, b)), math.min(far, math.max(a, b))
		end
	end
	return if far >= near then far else nil
end
function C.seat(id: string): Vector3
	if not seats[id] then
		local recipe = C.recipe(id)
		local best, cost
		for z = -0.5, 2.6, 0.25 do
			local y, held = 0, 0
			for _, e in { { 0, 0 }, { 0.45, 0 }, { -0.45, 0 }, { 0, 0.4 }, { 0, -0.4 } } do
				local high = 0
				for _, q in recipe.parts do
					if not q.fine and (q.t or 0) < 0.8 and q.size.X * q.size.Y * q.size.Z > 0.12 then
						high = math.max(high, top(q, e[1], z + e[2]) or 0)
					end
				end
				y = math.max(y, high)
				held += if high > recipe.height * 0.3 then 1 else 0
			end
			if held == 5 and (not best or y + math.abs(z) * 0.3 < cost) then
				best, cost = Vector3.new(0, y, z), y + math.abs(z) * 0.3
			end
		end
		seats[id] = best or Vector3.new(0, recipe.height, 0)
	end
	return seats[id]
end
return C
