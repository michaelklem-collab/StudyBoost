--!nonstrict
-- The second set of shapes: everybody who lives in Candy Catastrophe, and the fusions that came
-- with them. Same rules as in Creatures.
local rgb = Color3.fromRGB
local WHITE, INK, TEETH = rgb(255, 255, 255), rgb(28, 26, 40), rgb(250, 250, 240)
local C = {}
local cos, sin, pi, V3 = math.cos, math.sin, math.pi, Vector3.new
_ = V3
local SPRINKLE = { rgb(255, 240, 90), rgb(110, 230, 255), rgb(150, 255, 140), rgb(255, 255, 255), rgb(190, 130, 255) }
local RAINBOW = { rgb(255, 110, 130), rgb(255, 176, 80), rgb(255, 232, 100), rgb(130, 232, 130), rgb(110, 200, 255), rgb(190, 140, 255) }

-- shared pieces ------------------------------------------------------------------------------
-- a ring of balls standing upright (facing you) or lying flat
local function ring(b, n: number, r: number, size: number, y: number, z: number, color, o, flat: boolean?)
	for i = 0, n - 1 do
		local a = i / n * 2 * pi
		local c = if type(color) == "table" then color[i % #color + 1] else color
		if flat then
			b:ball(size, size * 0.8, size, cos(a) * r, y, z + sin(a) * r, c, o)
		else
			b:ball(size, size, size * 0.95, cos(a) * r, y + sin(a) * r, z, c, o)
		end
	end
end
-- short arms with a pivot at the shoulder
local function arms(b, x: number, y: number, z: number, w: number, l: number, color, lean: number?)
	for _, k in { { "armR", 1 }, { "armL", -1 } } do
		b:at(k[1], k[2] * x, y, z):ball(w, l, w, k[2] * (x + 0.35), y - l * 0.36, z - 0.1, color, { r = { 0, 0, k[2] * (lean or 24) } })
	end
	return b:at("body")
end
-- a spiral horn out of shrinking rings
local function horn(b, y: number, z: number, colors, s: number)
	for i = 0, 4 do
		b:tube((0.95 - i * 0.17) * s, 0.42 * s, 0, y + i * 0.38 * s, z - i * 0.12 * s, colors[i % #colors + 1], { r = { -17, 0, 0 } })
	end
end
local function wings(b, x: number, y: number, z: number, color, inner, s: number)
	for _, k in { { "wingR", 1 }, { "wingL", -1 } } do
		local d = k[2]
		b:at(k[1], d * x, y, z)
		b:tri(2.6 * s, 2.9 * s, 0.22, d * (x + 1.5 * s), y + 0.9 * s, z + 0.1, color, { r = { 0, d * -18, d * -58 } })
		b:tri(1.7 * s, 2 * s, 0.28, d * (x + 1.4 * s), y + 0.75 * s, z + 0.08, inner, { r = { 0, d * -18, d * -58 } })
		b:tri(1.5 * s, 1.9 * s, 0.22, d * (x + 1.1 * s), y - 0.35 * s, z + 0.1, color, { r = { 0, d * -18, d * -104 } })
	end
	return b:at("body")
end
local function sprinkle(b, i: number, x: number, y: number, z: number, o)
	o = o or {}
	b:tube(0.2, 0.55, x, y, z, SPRINKLE[i % #SPRINKLE + 1], { r = o.r or { 90, 0, (i * 67) % 180 } })
end
local FLAP = { "z", 22, 7 }
local FLAP2 = { "z", -22, 7 }

-- wild ones ----------------------------------------------------------------------------------
C.Donut = {
	make = function(b)
		local dough, icing = rgb(240, 182, 108), rgb(255, 134, 190)
		ring(b, 12, 1.6, 2.1, 3.3, 0.25, dough)
		ring(b, 12, 1.6, 1.95, 3.3, -0.28, icing)
		b:ball(1.9, 1.9, 0.7, 0, 3.3, 0, rgb(96, 26, 44), { keep = true }):ball(1.2, 0.8, 0.5, 0, 2.8, -0.3, rgb(255, 122, 140), { keep = true })
		b:eyes(0.85, 4.95, -1.1, 1)
		b:cheeks(1.75, 3.9, -1.15, 0.55, rgb(255, 90, 140))
		for i, q in { { 1.9, 2.4 }, { -1.95, 2.6 }, { 0.7, 1.75 }, { -0.75, 1.65 }, { 2.05, 3.2 }, { -2.1, 3.3 }, { 0, 5.65 } } do
			sprinkle(b, i, q[1], q[2], -1.24, { r = { 0, 0, i * 50 } })
		end
		b:feet(0.9, 0, 1.1, 1.6, rgb(206, 140, 74))
	end,
	idle = { bob = { 0.12, 2 }, body = { "z", 7, 1.7 } },
	special = { time = 1.6, body = { turn = { 0, 0, 360 }, move = { 0, 0.8, 0 } } }, -- rolls over
}
C.Frog = {
	make = function(b)
		local g, light = rgb(96, 218, 116), rgb(226, 255, 186)
		b:ball(4, 3, 3.6, 0, 2, 0.1, g):ball(3, 2.1, 1.8, 0, 1.75, -1, light)
		b:at("head", 0, 2.8, 0):ball(4.4, 2.6, 3.4, 0, 3.6, -0.3, g)
		b:ball(1.6, 1.6, 1.5, 1.25, 4.9, -0.7, g, { two = true }):eyes(1.25, 5, -1.3, 1.1, { iris = rgb(255, 170, 40) })
		b:ball(3.1, 0.75, 0.5, 0, 3.15, -1.85, rgb(96, 26, 44), { keep = true }):ball(1.4, 0.4, 0.5, 0.3, 3, -1.95, rgb(255, 110, 140), { keep = true }):cheeks(1.65, 3.55, -1.6, 0.6)
		b:at("crown", 0, 5, 0.3):tube(1.5, 0.6, 0, 5.15, 0.3, rgb(255, 214, 62))
		for i = 0, 4 do
			local a = i / 5 * 2 * pi
			b:tri(0.5, 0.7, 0.2, cos(a) * 0.6, 5.75, 0.3 + sin(a) * 0.6, rgb(255, 214, 62), { r = { 0, -a * 57.3 + 90, 0 } })
		end
		for _, k in { { "legR", 1 }, { "legL", -1 } } do
			b:at(k[1], k[2] * 1.8, 1, 0.6):ball(1.5, 2, 2.4, k[2] * 1.95, 1.1, 0.8, rgb(70, 186, 96)):ball(1.3, 0.4, 1.8, k[2] * 2.1, 0.22, -0.6, rgb(255, 176, 80))
		end
		arms(b, 1.4, 2.1, -1.2, 0.6, 1.6, g, 12)
	end,
	idle = { bob = { 0.14, 3 }, head = { "x", 4, 3 }, crown = { "z", 7, 1.6 } },
	special = { time = 1.4, body = { move = { 0, 4, 0 }, turn = { -14, 0, 0 } }, armL = { turn = { 0, 0, -120 } }, armR = { turn = { 0, 0, 120 } } }, -- a very high hop
}
C.Cupcake = {
	make = function(b)
		local cup, dark, cream = rgb(110, 206, 255), rgb(74, 170, 236), rgb(255, 188, 220)
		for i = 0, 15 do
			local a = i / 16 * 2 * pi
			b:box(0.78, 2.5, 0.4, cos(a) * 1.75, 1.75, sin(a) * 1.75, if i % 2 == 0 then cup else dark, { r = { -9, 0, 0 }, after = nil, spin = -a * 57.3 - 90 })
		end
		b:tube(3.5, 2.4, 0, 1.75, 0, dark)
		b:eyes(0.8, 2.15, -1.8, 0.95):smile(1.2, -1.85, 0.8):cheeks(1.4, 1.5, -1.55, 0.5)
		b:at("top", 0, 3, 0)
		ring(b, 8, 1.35, 1.8, 3.35, 0, cream, nil, true)
		ring(b, 6, 0.8, 1.6, 4.3, 0, rgb(255, 206, 230), nil, true)
		b:ball(1.8, 1.6, 1.8, 0, 5.1, 0, rgb(255, 224, 240)):ball(1, 1, 1, 0, 6.1, 0, rgb(255, 60, 90)):tube(0.14, 0.9, 0.2, 6.8, 0, rgb(90, 160, 70), { r = { 0, 0, -20 } })
		for i = 0, 8 do
			local a = i * 2.4
			sprinkle(b, i, cos(a) * (2 - i * 0.13), 3.65 + i * 0.2, sin(a) * (2 - i * 0.13), { r = { i * 40, i * 70, 40 } })
		end
		b:feet(0.8, -0.3, 1, 1.5, rgb(255, 120, 170))
	end,
	idle = { bob = { 0.12, 2.6 }, top = { "z", 5, 2.6 } },
	special = { time = 1.5, top = { move = { 0, 1.8, 0 }, turn = { 0, 360, 0 } }, body = { move = { 0, 0.5, 0 } } }, -- lifts its icing like a hat
}
C.Duck = {
	make = function(b)
		local y, deep, beak = rgb(255, 224, 74), rgb(255, 196, 44), rgb(255, 142, 50)
		b:ball(3.6, 2.8, 4, 0, 2.1, 0.4, y):ball(2.5, 1.9, 1.6, 0, 2, -1.1, rgb(255, 242, 170))
		b:at("tail", 0, 2.6, 2.1):tri(1.7, 1.6, 0.7, 0, 3.1, 2.4, y, { r = { 32, 90, 0 } })
		b:at("head", 0, 3.2, -0.5):ball(2.9, 2.8, 2.8, 0, 4.4, -0.7, y):eyes(0.72, 4.75, -1.85, 0.85, { iris = rgb(70, 130, 255) }):ball(1.7, 0.5, 1.4, 0, 4, -2.4, beak):ball(1.4, 0.36, 1, 0, 3.72, -2.2, rgb(230, 104, 40)):cheeks(1.15, 4.05, -1.75, 0.5)
		b:tri(0.5, 0.9, 0.25, 0, 6, -0.6, deep, { r = { 24, 90, 0 } }):tri(0.4, 0.7, 0.25, 0, 5.9, -0.1, deep, { r = { 50, 90, 0 } })
		b:at("armR", 1.6, 2.7, 0.2):ball(0.7, 1.6, 2.5, 1.85, 2.2, 0.5, deep, { r = { 12, 0, 12 } }):at("armL", -1.6, 2.7, 0.2):ball(0.7, 1.6, 2.5, -1.85, 2.2, 0.5, deep, { r = { 12, 0, -12 } })
		b:feet(0.8, -0.2, 1.4, 2, rgb(255, 82, 92)):tube(0.95, 0.9, 0.8, 0.9, 0, rgb(255, 82, 92), { two = true })
	end,
	idle = { bob = { 0.1, 3.4 }, body = { "z", 5, 3.4 }, head = { "y", 14, 1.2 }, tail = { "y", 26, 7 }, armL = { "z", -8, 3.4 }, armR = { "z", 8, 3.4 } },
	special = { time = 1.5, armL = { turn = { 0, 0, -95 }, beats = 6 }, armR = { turn = { 0, 0, 95 }, beats = 6 }, body = { move = { 0, 1.8, 0 } }, head = { turn = { -20, 0, 0 } } }, -- angry flapping
}
C.Capybara = {
	make = function(b)
		local f, light, dark = rgb(196, 138, 88), rgb(226, 176, 126), rgb(140, 92, 60)
		b:ball(3.7, 3.4, 4.8, 0, 2.6, 0.7, f):ball(2.6, 1.7, 3.4, 0, 1.7, 0.5, light)
		b:at("head", 0, 3.4, -1.2):ball(2.8, 2.6, 2.8, 0, 4.1, -1.7, f):ball(2.2, 1.9, 2.6, 0, 3.75, -2.75, light)
		b:ball(0.34, 0.28, 0.2, 0.42, 4.15, -3.92, dark, { two = true, keep = true }):ball(0.9, 0.24, 0.2, 0, 3.4, -3.92, rgb(96, 26, 44), { keep = true })
		b:eyes(1.02, 4.75, -2.6, 0.78, { lid = f, tilt = -6 }):cheeks(1.15, 3.9, -3.1, 0.55):ball(0.8, 0.9, 0.5, 1.1, 5.4, -1.2, dark, { two = true })
		b:at("orange", 0, 5.4, -1.8):ball(1.35, 1.25, 1.35, 0, 5.95, -1.8, rgb(255, 156, 46)):tube(0.16, 0.4, 0, 6.65, -1.8, dark):ball(0.75, 0.16, 0.4, 0.4, 6.72, -1.8, rgb(96, 206, 96), { r = { 0, 0, 16 } })
		for _, k in { { "legA", 1.1, -0.7 }, { "legB", -1.1, -0.7 }, { "legC", 1.1, 2.1 }, { "legD", -1.1, 2.1 } } do
			b:at(k[1], k[2], 1.4, k[3]):ball(1.2, 1.9, 1.3, k[2], 0.85, k[3], dark)
		end
	end,
	idle = { bob = { 0.05, 1 }, head = { "x", 3, 1 }, orange = { "z", 8, 1.6 } },
	special = { time = 2, orange = { move = { 0, 2.6, 0 }, turn = { 360, 0, 0 } }, head = { turn = { -10, 0, 0 } } }, -- juggles without moving
}
C.IceCream = {
	make = function(b)
		local cone, line_ = rgb(244, 188, 112), rgb(208, 142, 74)
		b:tube(1.4, 0.8, 0, 0.9, 0, cone):tube(2, 0.8, 0, 1.6, 0, cone):tube(2.6, 0.8, 0, 2.3, 0, cone):tube(3.1, 0.7, 0, 3, 0, line_)
		for i, q in { { 0.55, 0.9 }, { 0.9, 1.6 }, { 1.2, 2.3 } } do
			b:tube(q[1] * 2 + 0.4, 0.12, 0, q[2] + 0.35, 0, line_)
			_ = i
		end
		b:at("scoop", 0, 3.3, 0):ball(3.9, 3.3, 3.7, 0, 4.4, 0, rgb(168, 244, 214))
		ring(b, 9, 1.55, 1.05, 3.4, 0, rgb(140, 230, 196), nil, true)
		b:eyes(0.82, 4.55, -1.6, 1, { iris = rgb(80, 160, 220) }):smile(3.75, -1.72, 0.85, { open = 0.8 }):cheeks(1.45, 3.95, -1.4, 0.55)
		for i, q in { { 0.5, 5.6, -1 }, { -0.9, 5.4, -1 }, { 1.4, 5.1, -0.6 }, { -1.5, 4.9, -0.6 }, { 0, 5.9, 0.3 } } do
			b:ball(0.34, 0.3, 0.3, q[1], q[2], q[3], rgb(96, 56, 44))
			_ = i
		end
		b:at("top", 0, 5.8, 0):ball(2.4, 1.9, 2.3, 0.2, 6.2, 0.1, rgb(255, 150, 190)):ball(0.85, 0.85, 0.85, 0.3, 7.3, 0.1, rgb(255, 60, 90)):tube(0.55, 2.4, 1.2, 7, 0.4, rgb(255, 222, 170), { r = { 0, 0, -28 } }):tube(0.6, 0.35, 1.45, 7.5, 0.4, rgb(196, 110, 60), { r = { 0, 0, -28 } })
		b:feet(0.7, -0.2, 1, 1.5, rgb(140, 230, 196))
	end,
	idle = { bob = { 0.12, 2 }, scoop = { "z", 4, 2 }, top = { "z", 7, 2, 0.6 } },
	special = { time = 1.6, top = { move = { 0, 2, 0 }, turn = { 0, 360, 0 } }, scoop = { move = { 0, 0.6, 0 } }, body = { turn = { 0, 0, 4 }, beats = 8 } }, -- brain freeze shiver
}
C.Bear = {
	make = function(b)
		local g, deep = rgb(255, 92, 120), rgb(226, 54, 92)
		local o = { t = 0.12 }
		b:ball(3.6, 3.7, 3.1, 0, 2.5, 0.1, g, o):ball(2.4, 2.4, 1.2, 0, 2.3, -1.05, rgb(255, 160, 176), { t = 0.1 })
		b:at("head", 0, 3.9, 0):ball(3.7, 3.1, 3, 0, 5, -0.1, g, o):ball(1.3, 1.3, 0.9, 1.45, 6.3, 0, g, { two = true, t = 0.12 }):ball(0.75, 0.75, 0.5, 1.45, 6.3, -0.35, rgb(255, 176, 190), { two = true })
		b:ball(1.6, 1.2, 0.9, 0, 4.55, -1.5, rgb(255, 176, 190)):ball(0.6, 0.42, 0.35, 0, 4.9, -1.95, deep, { keep = true }):eyes(0.85, 5.35, -1.45, 0.92, { iris = rgb(150, 40, 70) }):ball(0.6, 0.4, 0.3, 0, 4.4, -1.92, rgb(96, 26, 44), { keep = true }):cheeks(1.4, 4.7, -1.35, 0.5)
		b:ball(0.8, 1.3, 0.3, -1.05, 5.9, -1.05, WHITE, { t = 0.35, r = { 0, 0, -28 }, keep = true })
		arms(b, 1.5, 3.4, -0.3, 1.15, 2.1, g, 34)
		b:feet(0.95, -0.4, 1.5, 1.9, deep)
	end,
	idle = { bob = { 0.18, 2.8 }, head = { "z", 6, 1.4 }, body = { "z", 3, 2.8 }, armL = { "x", 22, 2.8 }, armR = { "x", 22, 2.8, 3 } },
	special = { time = 1.5, body = { move = { 0, 1.8, 0 }, beats = 3 }, armL = { turn = { 0, 0, -100 } }, armR = { turn = { 0, 0, 100 } } }, -- bouncy, bouncy
}
C.Axolotl = {
	make = function(b)
		local p, deep, frill = rgb(255, 178, 206), rgb(255, 138, 182), rgb(255, 84, 150)
		b:ball(2.7, 2.7, 2.9, 0, 1.9, 0.3, p):ball(1.9, 1.9, 1.1, 0, 1.75, -0.85, rgb(255, 226, 236))
		b:at("head", 0, 3, 0):ball(4.4, 3, 3.2, 0, 4.1, -0.4, p):eyes(1.3, 4.35, -1.6, 0.85, { iris = rgb(110, 70, 160) }):ball(1.7, 0.5, 0.4, 0, 3.55, -1.92, rgb(120, 40, 70), { keep = true }):ball(0.9, 0.22, 0.3, 0, 3.46, -2.02, rgb(255, 122, 150), { keep = true }):cheeks(1.55, 3.7, -1.65, 0.7)
		for i = 0, 2 do
			for _, k in { { "gillR", 1 }, { "gillL", -1 } } do
				b:at(k[1], k[2] * 1.9, 4.2, 0.2)
				local a = 38 - i * 38
				b:ball(2.3, 0.62, 0.5, k[2] * (2.9 - math.abs(i - 1) * 0.12), 4.3 + (1 - i) * 0.95, 0.3, deep, { r = { 0, 0, k[2] * a } })
				b:ball(0.85, 1, 0.6, k[2] * (3.8 - math.abs(i - 1) * 0.35), 4.3 + (1 - i) * 1.55, 0.3, frill, { r = { 0, 0, k[2] * a } })
			end
		end
		b:at("tail", 0, 1.5, 1.5):ball(1, 1.3, 2.8, 0, 1.6, 2.7, p):ball(0.3, 2.1, 2.7, 0, 2.1, 2.9, frill, { t = 0.15 })
		arms(b, 1.1, 2.4, -0.5, 0.55, 1.3, deep, 36)
		b:feet(0.8, -0.2, 1, 1.5, deep)
	end,
	idle = { bob = { 0.16, 1.9 }, head = { "z", 5, 1.3 }, gillL = { "y", 16, 2.4 }, gillR = { "y", -16, 2.4 }, tail = { "y", 26, 2.4 }, armL = { "x", 18, 1.9 }, armR = { "x", 18, 1.9, 2 } },
	special = { time = 1.7, body = { move = { 0, 1.8, 0 }, turn = { 0, 360, 0 } }, gillL = { turn = { 0, 50, 0 }, beats = 4 }, gillR = { turn = { 0, -50, 0 }, beats = 4 } }, -- swims through the air
}
local function pony(b, coat, light, hoof, mane, hornColors, wing)
	b:ball(3.1, 2.9, 4.2, 0, 2.9, 0.7, coat):ball(2.2, 2.3, 2.2, 0, 3.8, -0.9, coat)
	b:at("head", 0, 4.2, -1):ball(3, 2.8, 2.9, 0, 5.4, -1.4, coat):ball(1.9, 1.5, 1.6, 0, 4.7, -2.6, light):eyes(0.86, 5.65, -2.5, 1, { iris = rgb(170, 90, 230) }):ball(0.22, 0.26, 0.2, 0.35, 4.9, -3.36, rgb(150, 90, 120), { two = true, keep = true }):ball(0.7, 0.34, 0.3, 0, 4.4, -3.25, rgb(96, 26, 44), { keep = true }):cheeks(1.15, 4.85, -2.55, 0.5)
	b:tri(0.8, 1.2, 0.4, 0.95, 6.9, -0.9, coat, { two = true, r = { 0, 0, -14 } })
	horn(b, 6.85, -1.95, hornColors, 1)
	b:at("mane", 0, 5.4, -0.4)
	for i = 0, 5 do
		b:ball(1.1, 1.2, 1.3, (i % 2 - 0.5) * 0.5, 6.9 - i * 0.62, -0.6 + (if i < 2 then -0.3 + i * 0.5 else 0.35 + i * 0.07), mane[i % #mane + 1])
	end
	b:ball(1.1, 0.8, 0.9, 0.55, 6.75, -1.6, mane[2]):ball(0.9, 0.7, 0.8, -0.5, 6.8, -1.55, mane[1])
	b:at("tail", 0, 3.4, 2.7)
	for i = 0, 4 do
		b:ball(1.1 - i * 0.05, 1.1, 1.1, sin(i) * 0.22, 3.5 - i * 0.55, 3.1 + sin(i * 0.8) * 0.7, mane[i % #mane + 1])
	end
	for _, k in { { "legA", 0.85, -0.6 }, { "legB", -0.85, -0.6 }, { "legC", 0.85, 1.9 }, { "legD", -0.85, 1.9 } } do
		b:at(k[1], k[2], 1.8, k[3]):tube(0.95, 1.7, k[2], 1.35, k[3], coat):tube(1.15, 0.7, k[2], 0.35, k[3], hoof, { m = wing and "Neon" or nil })
	end
	b:at("body")
end
local PONY = { bob = { 0.1, 2.2 }, head = { "x", 5, 1.5 }, mane = { "z", 4, 2.2 }, tail = { "y", 24, 2.6 } }
C.Unicorn = {
	make = function(b)
		pony(b, rgb(255, 250, 255), rgb(255, 222, 238), rgb(255, 214, 90), RAINBOW, { rgb(255, 214, 90), rgb(255, 240, 170) })
	end,
	idle = PONY,
	special = { time = 1.6, body = { move = { 0, 2, 0 }, turn = { -24, 0, 0 } }, legA = { turn = { 50, 0, 0 }, beats = 3 }, legB = { turn = { -50, 0, 0 }, beats = 3 }, tail = { turn = { 50, 0, 0 } } }, -- rears up
}
C.Boombox = {
	make = function(b)
		local body, dark, neon, grill = rgb(255, 104, 196), rgb(92, 48, 150), rgb(96, 240, 255), rgb(44, 32, 76)
		b:box(5.4, 3.1, 1.9, 0, 2.7, 0, body):tube(1.9, 5.4, 0, 4.2, 0, body, { r = { 0, 0, 90 } }):box(5.55, 0.35, 2, 0, 1.3, 0, dark)
		for _, k in { { "coneR", 1 }, { "coneL", -1 } } do
			b:at(k[1], k[2] * 1.65, 2.75, -1)
			b:tube(2.2, 0.35, k[2] * 1.65, 2.75, -1, neon, { m = "Neon", r = { 90, 0, 0 } }):tube(1.9, 0.45, k[2] * 1.65, 2.75, -1.02, grill, { r = { 90, 0, 0 } }):ball(1.15, 1.25, 0.6, k[2] * 1.65, 2.8, -1.25, WHITE, { keep = true }):ball(0.66, 0.76, 0.4, k[2] * 1.6, 2.8, -1.48, INK, { keep = true }):ball(0.26, 0.28, 0.2, k[2] * 1.6 + 0.14, 3.02, -1.66, WHITE, { m = "Neon", keep = true })
		end
		b:at("body"):smile(2.1, -1.02, 0.9)
		b:box(1.1, 0.7, 0.2, 0, 3.05, -0.95, grill)
		for i = 0, 3 do
			b:at("bar" .. i, 0, 3.8, 0):box(0.7, 0.55, 0.3, -1.35 + i * 0.9, 4.25, -0.9, RAINBOW[i + 1], { m = "Neon" })
		end
		b:at("handle", 0, 5, 0):tube(0.4, 1.3, 1.9, 5.5, 0, dark, { two = true }):tube(0.6, 4.4, 0, 6.15, 0, dark, { r = { 0, 0, 90 } })
		b:feet(1.5, 0, 1.2, 1.7, dark)
	end,
	idle = { bob = { 0.24, 6 }, body = { "z", 3, 3 }, bar0 = { "x", 10, 8 }, bar1 = { "x", 10, 9, 1 }, bar2 = { "x", 10, 7, 2 }, bar3 = { "x", 10, 10, 3 } },
	special = { time = 1.8, body = { move = { 0, 0.9, 0 }, turn = { 0, 0, 10 }, beats = 6 }, coneL = { move = { 0, 0, -0.4 }, beats = 9 }, coneR = { move = { 0, 0, -0.4 }, beats = 9 } }, -- the drop
}
local function star(b, s: number, y: number, z: number, color, d: number, o)
	o = o or {}
	for i = 0, 4 do
		local a = i / 5 * 2 * pi
		b:tri(1.75 * s, 2 * s, d, sin(a) * 1.6 * s, y + cos(a) * 1.6 * s, z, color, { r = { 0, 0, -a * 57.3 }, m = o.m, t = o.t })
	end
	b:ball(2.8 * s, 2.8 * s, d * 1.5, 0, y, z, color, { m = o.m, t = o.t })
end
C.Star = {
	make = function(b)
		local y = rgb(255, 222, 84)
		star(b, 1.12, 3.5, 0, y, 1.3)
		star(b, 0.72, 3.5, -0.35, rgb(255, 242, 160), 1.1)
		b:eyes(0.66, 3.8, -1.15, 0.9, { iris = rgb(255, 140, 60) }):smile(2.95, -1.2, 0.85):cheeks(1.15, 3.2, -1.05, 0.5)
		b:at("orbit", 0, 3.5, 0)
		for i = 0, 2 do
			local a = i / 3 * 2 * pi
			b:ball(0.6, 0.6, 0.6, cos(a) * 3.6, 3.2 + i * 0.6, sin(a) * 3.6, RAINBOW[i * 2 + 1], { m = "Neon" })
		end
	end,
	idle = { bob = { 0.5, 1.8 }, body = { "z", 9, 1.4 }, orbit = { spin = 110 } },
	special = { time = 1.5, body = { move = { 0, 2.4, 0 }, turn = { 0, 0, 720 } } }, -- shooting star
}
local function dragon(b, c, belly, wing, inner, spike, eye)
	b:ball(3.4, 3.5, 3.3, 0, 2.4, 0.2, c):ball(2.4, 2.7, 1.4, 0, 2.2, -0.95, belly)
	b:at("head", 0, 3.8, 0):ball(3.4, 2.8, 3, 0, 4.9, -0.5, c):ball(2, 1.4, 1.7, 0, 4.4, -1.9, belly):eyes(0.92, 5.4, -1.6, 0.98, { iris = eye })
	b:ball(0.24, 0.24, 0.2, 0.42, 4.75, -2.68, INK, { two = true, keep = true }):ball(1, 0.4, 0.3, 0, 4.1, -2.6, rgb(96, 26, 44), { keep = true }):cheeks(1.3, 4.6, -1.75, 0.5):tri(0.3, 0.4, 0.2, 0.42, 4.02, -2.74, TEETH, { two = true, r = { 0, 0, 180 } })
	b:tri(0.7, 1.7, 0.6, 1.05, 6.6, 0.1, spike, { two = true, r = { 26, 0, -18 } })
	for i, q in { { 6.35, 0.2, 0.9 }, { 5.8, 1, 0.9 } } do
		b:tri(0.8, q[3], 0.3, 0, q[1], q[2], spike, { r = { 20 + i * 24, 90, 0 } })
	end
	b:at("tail", 0, 1.5, 1.5):ball(1.6, 1.5, 2.6, 0, 1.4, 2.3, c):ball(1, 0.95, 2, 0, 1.6, 3.7, c):tri(1.6, 1.5, 0.4, 0, 2.3, 4.7, spike, { r = { 55, 0, 0 } }):tri(0.7, 0.8, 0.3, 0, 2.35, 2.5, spike, { r = { 10, 90, 0 } })
	wings(b, 1.2, 3.4, 0.9, wing, inner, 1)
	arms(b, 1.3, 3, -0.7, 0.65, 1.5, c, 22)
	b:feet(1, -0.2, 1.4, 2, c)
end
local DRAGON = { bob = { 0.14, 2.2 }, head = { "z", 5, 1.3 }, tail = { "y", 24, 2.2 }, wingR = FLAP, wingL = FLAP2, armL = { "x", 14, 2.2 }, armR = { "x", 14, 2.2, 2 } }
local ROAR = { time = 1.8, body = { move = { 0, 2.6, 0 } }, wingR = { turn = { 0, 0, 45 }, beats = 6 }, wingL = { turn = { 0, 0, -45 }, beats = 6 }, head = { turn = { -24, 0, 0 } } }
C.Dragon = {
	make = function(b)
		dragon(b, rgb(170, 110, 255), rgb(255, 226, 180), rgb(255, 128, 200), rgb(255, 190, 226), rgb(255, 206, 80), rgb(255, 120, 60))
	end,
	idle = DRAGON,
	special = ROAR, -- takes to the air
}

-- fusions ------------------------------------------------------------------------------------
C.Capydonut = { -- sits in a donut like in a swimming ring
	make = function(b)
		local f, light, dark = rgb(196, 138, 88), rgb(226, 176, 126), rgb(140, 92, 60)
		b:ball(3.1, 4, 3.1, 0, 3.1, 0.2, f):ball(2.1, 2.6, 1.2, 0, 2.9, -0.95, light)
		b:at("ring", 0, 2, 0)
		ring(b, 14, 2.25, 1.8, 1.75, 0.1, rgb(240, 182, 108), nil, true)
		ring(b, 14, 2.25, 1.62, 2.2, 0.1, rgb(140, 220, 255), nil, true)
		for i = 0, 9 do
			local a = i / 10 * 2 * pi
			sprinkle(b, i, cos(a) * 2.3, 2.88, 0.1 + sin(a) * 2.3, { r = { 0, i * 50, 90 } })
		end
		b:at("head", 0, 4.3, 0):ball(2.9, 2.7, 2.7, 0, 5.4, -0.2, f):ball(2.1, 1.7, 1.7, 0, 5, -1.5, light):ball(0.34, 0.28, 0.2, 0.4, 5.4, -2.3, dark, { two = true, keep = true }):ball(0.9, 0.3, 0.2, 0, 4.65, -2.2, rgb(96, 26, 44), { keep = true })
		b:eyes(0.95, 5.95, -1.2, 0.8, { lid = f, tilt = -6 }):cheeks(1.2, 5.05, -1.5, 0.5):ball(0.8, 0.9, 0.5, 1.1, 6.6, 0.1, dark, { two = true })
		b:ball(1.1, 0.5, 1.1, 0, 6.8, -0.2, rgb(255, 255, 255)):ball(0.9, 0.9, 0.9, 0, 7.2, -0.2, rgb(255, 60, 90))
		arms(b, 1.35, 3.9, -0.6, 0.7, 1.7, f, 46)
		b:feet(0.8, -0.9, 1.1, 1.7, dark)
	end,
	idle = { bob = { 0.16, 1.4 }, ring = { "z", 5, 1.4, 1 }, head = { "x", 3, 1 }, armL = { "x", 8, 1.4 }, armR = { "x", 8, 1.4, 2 } },
	special = { time = 2, ring = { turn = { 0, 360, 0 }, move = { 0, 1.6, 0 } }, armL = { turn = { 0, 0, -90 } }, armR = { turn = { 0, 0, 90 } } }, -- hula hoop
}
C.Cupfroggo = { -- a frog that came out of the oven
	make = function(b)
		local g, icing, cup = rgb(120, 226, 130), rgb(168, 240, 150), rgb(255, 150, 90)
		for i = 0, 15 do
			local a = i / 16 * 2 * pi
			b:box(0.85, 1.9, 0.4, cos(a) * 1.95, 1.4, sin(a) * 1.95, if i % 2 == 0 then cup else rgb(255, 236, 200), { spin = -a * 57.3 - 90, r = { -9, 0, 0 } })
		end
		b:tube(3.8, 1.8, 0, 1.4, 0, cup)
		b:at("top", 0, 2.4, 0)
		ring(b, 9, 1.6, 1.8, 2.7, 0, icing, nil, true)
		b:ball(4, 3, 3.6, 0, 3.7, -0.1, g):ball(1.6, 1.6, 1.5, 1.2, 5.1, -0.5, g, { two = true }):eyes(1.2, 5.2, -1.1, 1.1, { iris = rgb(255, 120, 170) })
		b:ball(2.8, 0.9, 0.5, 0, 3.4, -1.75, rgb(96, 26, 44), { keep = true }):ball(1.5, 0.45, 0.5, 0, 3.2, -1.86, rgb(255, 110, 140), { keep = true }):cheeks(1.6, 3.9, -1.5, 0.6)
		b:ball(1.5, 1, 1.5, 0, 5.5, 0.4, WHITE):ball(0.95, 0.95, 0.95, 0, 6.3, 0.4, rgb(255, 60, 90))
		for i = 0, 6 do
			sprinkle(b, i, cos(i * 2.4) * 1.5, 4.5 + (i % 3) * 0.2, 0.7 + sin(i * 2.4) * 0.8, { r = { i * 30, i * 60, 50 } })
		end
		for _, k in { { "legR", 1 }, { "legL", -1 } } do
			b:at(k[1], k[2] * 1.5, 0.6, -0.8):ball(1.4, 0.5, 2, k[2] * 1.5, 0.27, -1.2, rgb(70, 186, 96))
		end
		b:at("body")
	end,
	idle = { bob = { 0.1, 3 }, top = { "z", 5, 2 } },
	special = { time = 1.4, top = { move = { 0, 3, 0 }, turn = { 0, 360, 0 } } }, -- hops out of the cup
}
C.Duckosaurus = { -- extinct, but still wants bread
	make = function(b)
		local y, g, beak = rgb(255, 220, 84), rgb(104, 206, 116), rgb(255, 142, 50)
		b:ball(3.8, 3.7, 4.2, 0, 2.8, 0.5, y):ball(2.7, 2.7, 1.8, 0, 2.5, -1.1, rgb(255, 244, 186))
		b:at("head", 0, 4.2, -0.6):ball(3.2, 2.9, 3, 0, 5.4, -1, y):eyes(0.85, 5.95, -2.1, 0.95, { iris = rgb(70, 170, 90) }):ball(2.3, 0.7, 2, 0, 4.95, -2.9, beak):ball(2, 0.5, 1.6, 0, 4.5, -2.6, rgb(230, 104, 40)):cheeks(1.35, 5.15, -2.05, 0.55)
		for i = -1, 1 do
			b:tri(0.4, 0.45, 0.2, i * 0.65, 4.72, -3.55, TEETH, { r = { 0, 0, 180 } })
		end
		for i, q in { { 7, -0.6, 1.3 }, { 6.4, 0.5, 1.4 } } do
			b:tri(1, q[3], 0.45, 0, q[1], q[2], g, { r = { i * 26 - 14, 90, 0 } })
		end
		b:at("body"):tri(1.4, 1.6, 0.45, 0, 4.7, 1.5, g, { r = { 40, 90, 0 } })
		b:at("tail", 0, 2.2, 2.3):ball(1.9, 1.7, 2.8, 0, 2, 3, y):ball(1.1, 1, 1.9, 0, 2.3, 4.5, y):tri(1.1, 1.3, 0.4, 0, 3.2, 3.2, g, { r = { 20, 90, 0 } }):tri(0.9, 1, 0.35, 0, 3, 4.4, g, { r = { 30, 90, 0 } })
		b:at("armR", 1.7, 3.6, 0):ball(0.7, 1.7, 2.5, 2, 3.1, 0.4, rgb(255, 196, 44), { r = { 12, 0, 16 } }):at("armL", -1.7, 3.6, 0):ball(0.7, 1.7, 2.5, -2, 3.1, 0.4, rgb(255, 196, 44), { r = { 12, 0, -16 } })
		b:feet(1.1, -0.1, 1.7, 2.4, beak):ball(1.3, 1.7, 1.5, 1.1, 1.1, 0.2, y, { two = true })
	end,
	idle = { bob = { 0.1, 2.6 }, body = { "z", 4, 2.6 }, head = { "x", 6, 1.3 }, tail = { "y", 20, 2.6 }, armL = { "z", -10, 2.6 }, armR = { "z", 10, 2.6 } },
	special = { time = 1.7, head = { turn = { -26, 0, 0 } }, armL = { turn = { 0, 0, -95 }, beats = 6 }, armR = { turn = { 0, 0, 95 }, beats = 6 }, body = { move = { 0, 1, 0 }, beats = 2 } }, -- QUOAR
}
C.Meowicorn = {
	make = function(b)
		local w, blush, dark = rgb(255, 244, 250), rgb(255, 190, 220), rgb(214, 170, 240)
		b:ball(2.9, 2.8, 2.9, 0, 1.9, 0.3, w):ball(1.9, 2, 1.2, 0, 1.8, -0.8, blush)
		b:at("head", 0, 3.1, 0):ball(4.1, 3.2, 3.2, 0, 4.4, -0.3, w):tri(1.4, 1.5, 0.5, 1.3, 6, 0, w, { two = true, r = { 0, 0, -16 } }):tri(0.8, 0.9, 0.3, 1.3, 5.9, -0.24, blush, { two = true, r = { 0, 0, -16 } })
		b:eyes(0.95, 4.6, -1.65, 1.1, { iris = rgb(110, 190, 255) }):ball(0.36, 0.26, 0.25, 0, 4.12, -1.98, rgb(255, 110, 150), { keep = true }):ball(0.7, 0.4, 0.2, 0, 3.65, -1.9, rgb(96, 26, 44), { keep = true }):cheeks(1.5, 3.95, -1.5, 0.6)
		b:box(1.2, 0.08, 0.08, 1.95, 4.1, -1.3, dark, { two = true, r = { 0, 20, 8 } }):box(1.2, 0.08, 0.08, 1.95, 3.8, -1.3, dark, { two = true, r = { 0, 20, -6 } })
		horn(b, 5.95, -1.05, { rgb(255, 206, 90), rgb(255, 150, 210) }, 1.05)
		b:at("mane", 0, 5.4, 0.5)
		for i = 0, 5 do
			b:ball(1.15, 1.1, 1.1, sin(i * 1.4) * 0.35, 6.1 - i * 0.68, 0.7 + sin(i * 0.55) * 0.75, RAINBOW[i + 1])
		end
		b:at("tail", 0, 1.6, 1.6)
		for i = 0, 5 do
			b:ball(1, 1.05, 1, sin(i * 0.9) * 0.4, 1.7 + i * 0.68, 2.3 + sin(i * 0.6) * 0.8, RAINBOW[i + 1])
		end
		b:feet(0.9, -0.6, 1.1, 1.5, blush)
	end,
	idle = { bob = { 0.12, 2 }, head = { "z", 6, 1.2 }, mane = { "z", 5, 2 }, tail = { "z", 18, 2 } },
	special = { time = 1.7, body = { move = { 0, 3, 0 }, turn = { -360, 0, 0 } }, tail = { turn = { 0, 0, 50 }, beats = 3 } }, -- backflip over the rainbow
}
C.Axobot = {
	make = function(b)
		local steel, dark, glow, pink = rgb(232, 236, 250), rgb(86, 92, 138), rgb(110, 255, 226), rgb(255, 126, 184)
		b:box(2.7, 2.2, 2, 0, 1.9, 0.1, pink):tube(1.1, 0.25, 0, 2, -1, glow, { m = "Neon", r = { 90, 0, 0 } }):box(2.9, 0.35, 2.2, 0, 0.95, 0.1, dark)
		b:at("head", 0, 3.1, 0):tube(1.1, 0.5, 0, 3.15, 0, dark):box(4, 2.2, 2.7, 0, 4.5, -0.1, steel):tube(2.2, 2.7, 2, 4.5, -0.1, steel, { r = { 90, 0, 0 }, two = true }):box(3.8, 1.35, 0.3, 0, 4.65, -1.4, rgb(36, 34, 74))
		b:ball(0.85, 0.95, 0.25, 1.1, 4.75, -1.55, glow, { m = "Neon", two = true, keep = true }):ball(0.3, 0.3, 0.2, 1.25, 5, -1.7, WHITE, { m = "Neon", keep = true }):ball(0.3, 0.3, 0.2, -0.95, 5, -1.7, WHITE, { m = "Neon", keep = true }):box(1, 0.16, 0.16, 0, 4.25, -1.6, glow, { m = "Neon", keep = true })
		for i = 0, 2 do
			for _, k in { { "gillR", 1 }, { "gillL", -1 } } do
				b:at(k[1], k[2] * 2.8, 4.5, 0.2)
				local a = 40 - i * 40
				b:box(1.7, 0.5, 0.45, k[2] * 3.6, 4.5 + (1 - i) * 1, 0.3, dark, { r = { 0, 0, k[2] * a } }):ball(0.9, 0.9, 0.9, k[2] * (4.5 - math.abs(i - 1) * 0.3), 4.5 + (1 - i) * 1.7, 0.3, pink, { m = "Neon" })
			end
		end
		b:at("tail", 0, 1.6, 1.2)
		for i = 0, 3 do
			b:tube(1.2 - i * 0.18, 0.75, 0, 1.6 + i * 0.12, 1.6 + i * 0.85, if i % 2 == 0 then dark else steel, { r = { 90, 0, 0 } })
		end
		b:box(0.25, 1.9, 1.7, 0, 2.2, 4.7, pink, { t = 0.1 })
		for _, k in { { "armR", 1 }, { "armL", -1 } } do
			b:at(k[1], k[2] * 1.5, 2.6, 0):tube(0.5, 1.3, k[2] * 1.8, 2, 0, dark, { r = { 0, 0, k[2] * 16 } }):ball(0.9, 0.9, 0.9, k[2] * 2, 1.25, 0, pink)
		end
		b:feet(0.8, 0, 1.2, 1.7, dark)
	end,
	idle = { bob = { 0.1, 3.4 }, head = { "y", 12, 1.1 }, gillL = { "y", 14, 3 }, gillR = { "y", -14, 3 }, tail = { "y", 24, 2.4 }, armL = { "x", 20, 2 }, armR = { "x", 20, 2, 3 } },
	special = { time = 1.6, head = { turn = { 0, 360, 0 } }, gillL = { turn = { 60, 0, 0 }, beats = 4 }, gillR = { turn = { 60, 0, 0 }, beats = 4 }, body = { move = { 0, 1.2, 0 } } }, -- scanning for snacks
}
C.Bassbear = {
	make = function(b)
		local f, light, neon, grill = rgb(150, 96, 226), rgb(214, 180, 255), rgb(96, 240, 255), rgb(40, 30, 72)
		b:ball(4.2, 4, 3.3, 0, 2.7, 0.2, f):tube(3, 0.4, 0, 2.6, -1.5, neon, { m = "Neon", r = { 90, 0, 0 } }):tube(2.6, 0.5, 0, 2.6, -1.52, grill, { r = { 90, 0, 0 } })
		b:at("cone", 0, 2.6, -1.6):tube(1.7, 0.4, 0, 2.6, -1.75, rgb(74, 58, 120), { r = { 90, 0, 0 } }):ball(1, 1, 0.6, 0, 2.6, -1.95, rgb(255, 104, 196), { m = "Neon" })
		b:at("head", 0, 4.3, 0):ball(3.7, 3, 3, 0, 5.5, -0.1, f):ball(1.3, 1.3, 0.9, 1.45, 6.8, 0.1, f, { two = true }):ball(0.75, 0.75, 0.5, 1.45, 6.8, -0.25, light, { two = true }):ball(1.7, 1.2, 0.9, 0, 5.05, -1.5, light):ball(0.6, 0.42, 0.35, 0, 5.4, -1.95, INK, { keep = true }):smile(4.8, -1.85, 0.7)
		b:box(1.35, 0.8, 0.3, 0.8, 5.95, -1.5, INK, { two = true, keep = true }):box(0.6, 0.2, 0.3, 0, 6.15, -1.5, INK, { keep = true }):box(1.1, 0.16, 0.1, 0.8, 6.15, -1.68, neon, { two = true, m = "Neon", keep = true })
		b:at("phones", 0, 5.6, 0):tube(1.7, 0.8, 2, 5.5, 0, rgb(255, 104, 196), { r = { 0, 0, 90 }, two = true }):tube(1.1, 0.9, 2.05, 5.5, 0, neon, { m = "Neon", r = { 0, 0, 90 }, two = true }):box(3.4, 0.4, 0.7, 0, 7.15, 0, grill):box(0.4, 1.4, 0.7, 1.9, 6.5, 0, grill, { two = true, r = { 0, 0, 14 } })
		arms(b, 1.8, 3.8, -0.3, 1.2, 2.2, f, 34)
		b:feet(1.1, -0.3, 1.6, 2.1, light)
	end,
	idle = { bob = { 0.22, 6 }, head = { "x", 7, 6 }, cone = { "x", 2, 12 }, armL = { "x", 26, 3 }, armR = { "x", 26, 3, 3 } },
	special = { time = 1.8, cone = { move = { 0, 0, -0.5 }, beats = 10 }, body = { move = { 0, 0.9, 0 }, beats = 5 }, armR = { turn = { 0, 0, 130 }, beats = 5 } }, -- drops the bass
}
C.Pengelato = { -- a scoop with flippers
	make = function(b)
		local cone, line_, n, w = rgb(244, 188, 112), rgb(208, 142, 74), rgb(92, 128, 220), rgb(248, 250, 255)
		b:tube(1.6, 0.9, 0, 0.6, 0, cone):tube(2.4, 0.9, 0, 1.4, 0, cone):tube(3.2, 0.9, 0, 2.2, 0, cone):tube(3.6, 0.5, 0, 2.8, 0, line_):tube(2.55, 0.14, 0, 1.75, 0, line_):tube(1.75, 0.14, 0, 0.95, 0, line_)
		b:at("scoop", 0, 3, 0):ball(3.8, 3.6, 3.6, 0, 4.3, 0, n):ball(3, 2.8, 1.8, 0, 4, -0.95, w)
		ring(b, 10, 1.55, 0.95, 3.1, 0, rgb(120, 156, 240), nil, true)
		b:eyes(0.72, 4.75, -1.65, 0.92, { iris = rgb(80, 120, 230) }):ball(0.95, 0.5, 1, 0, 4.1, -1.95, rgb(255, 168, 44)):cheeks(1.2, 4.1, -1.6, 0.55)
		b:at("swirl", 0, 5.8, 0)
		ring(b, 6, 0.75, 1.3, 6, 0, w, nil, true)
		b:ball(1.6, 1.2, 1.6, 0, 6.7, 0, w):ball(0.9, 1, 0.9, 0.12, 7.4, 0, w):tube(0.5, 2.2, 1.15, 7, 0.3, rgb(255, 222, 170), { r = { 0, 0, -30 } }):ball(0.7, 0.7, 0.7, -0.8, 6.9, -0.6, rgb(255, 60, 90))
		b:at("armR", 1.8, 4.6, 0):ball(0.6, 2.3, 1.1, 2.1, 3.9, 0, n, { r = { 0, 0, 24 } }):at("armL", -1.8, 4.6, 0):ball(0.6, 2.3, 1.1, -2.1, 3.9, 0, n, { r = { 0, 0, -24 } })
	end,
	idle = { bob = { 0.16, 2.6 }, body = { "z", 5, 2.6 }, scoop = { "z", 4, 2.6, 1 }, swirl = { "z", 5, 2.6, 2 }, armL = { "z", -18, 2.6 }, armR = { "z", 18, 2.6 } },
	special = { time = 1.7, body = { turn = { 0, 720, 0 }, move = { 0, 1.2, 0 } }, armL = { turn = { 0, 0, -70 } }, armR = { turn = { 0, 0, 70 } } }, -- pirouette on the tip
}
C.Sharkbet = { -- a shark on a stick
	make = function(b)
		local top, mid, low = rgb(104, 208, 255), rgb(190, 150, 255), rgb(255, 150, 200)
		b:box(0.9, 2, 0.45, 0, 0.9, 0, rgb(240, 208, 150)):ball(0.9, 0.9, 0.45, 0, 0.1, 0, rgb(240, 208, 150))
		b:box(3.6, 1.4, 1.9, 0, 2.5, 0, low):box(3.6, 1.4, 1.9, 0, 3.85, 0, mid):box(3.6, 1.2, 1.9, 0, 5.1, 0, top):tube(3.6, 1.9, 0, 5.7, 0, top, { r = { 90, 0, 0 } })
		b:eyes(0.85, 5.45, -1, 0.95, { lid = rgb(76, 176, 230), tilt = -14 }):ball(2.6, 1.3, 0.5, 0, 3.9, -0.95, rgb(120, 30, 48), { keep = true })
		for i = -2, 2 do
			b:tri(0.46, 0.5, 0.2, i * 0.45, 4.3 - math.abs(i) * 0.09, -1.16, TEETH, { r = { 0, 0, 180 } }):tri(0.4, 0.4, 0.2, i * 0.42, 3.5 + math.abs(i) * 0.09, -1.16, TEETH)
		end
		b:at("fin", 0, 6.4, 0.9):tri(2, 1.9, 0.45, 0, 7.6, 0.5, top, { r = { 14, 90, 0 } })
		b:at("armR", 1.8, 4, 0):tri(1.2, 2, 0.4, 2.5, 3.6, 0, mid, { r = { 0, 0, -116 } }):at("armL", -1.8, 4, 0):tri(1.2, 2, 0.4, -2.5, 3.6, 0, mid, { r = { 0, 0, 116 } })
		b:at("drip", 0, 2, 0):ball(0.7, 1.3, 0.7, 1.3, 1.7, -0.5, low):ball(0.6, 0.9, 0.6, -1.1, 1.8, -0.5, low):ball(0.5, 0.7, 0.5, 0.75, 0.5, -0.6, low)
	end,
	idle = { bob = { 0.35, 2.4 }, body = { "z", 6, 1.8 }, fin = { "z", 6, 2 }, armL = { "z", 14, 2.4 }, armR = { "z", -14, 2.4 }, drip = { "z", 3, 1.8 } },
	special = { time = 1.4, body = { move = { 0, 0.8, -1.8 }, turn = { 18, 0, 0 }, beats = 2 } }, -- bites back
}
C.Pizzacorn = {
	make = function(b)
		local cheese, crust, pep = rgb(255, 214, 96), rgb(232, 156, 78), rgb(236, 76, 70)
		b:tri(4.6, 4.8, 1, 0, 2.9, 0, cheese, { r = { 0, 0, 180 } }):tube(1.5, 5, 0, 5.4, 0, crust, { r = { 0, 0, 90 } }):ball(1.55, 1.55, 1.55, 2.4, 5.4, 0, crust, { two = true })
		b:tube(1, 0.2, -1.35, 4.5, -0.55, pep, { r = { 90, 0, 0 } }):tube(0.8, 0.2, 0.3, 1.9, -0.55, pep, { r = { 90, 0, 0 } }):tube(0.9, 0.2, 1.5, 4.45, -0.55, pep, { r = { 90, 0, 0 } })
		b:eyes(0.72, 4.1, -0.65, 1, { iris = rgb(170, 90, 230) }):smile(3, -0.55, 0.9):cheeks(1.2, 3.35, -0.55, 0.45)
		b:tri(0.9, 1.3, 0.5, 1.5, 6.7, 0, crust, { two = true, r = { 0, 0, -12 } })
		horn(b, 6.3, -0.2, { rgb(255, 120, 200), rgb(255, 236, 130), rgb(120, 220, 255) }, 1.15)
		b:at("mane", 0, 5.8, 0.8)
		for i = 0, 6 do
			b:ball(1.2, 1.1, 1.1, -1.9 + i * 0.63, 6 + sin(i / 6 * pi) * 0.5, 0.75, RAINBOW[i % 6 + 1])
		end
		b:at("tail", 0, 2.6, 0.5)
		for i = 0, 4 do
			b:ball(0.95, 0.95, 0.95, sin(i) * 0.3, 2.6 - i * 0.35, 1 + i * 0.45, RAINBOW[i + 1])
		end
		arms(b, 1.4, 3.5, 0, 0.45, 1.6, crust, 38)
		b:feet(0.55, 0, 0.95, 1.5, rgb(255, 206, 90))
	end,
	idle = { bob = { 0.2, 2.8 }, body = { "z", 6, 1.8 }, mane = { "x", 6, 2.8 }, tail = { "y", 26, 2.8 }, armL = { "x", 30, 2.8 }, armR = { "x", 30, 2.8, 3 } },
	special = { time = 1.6, body = { move = { 0, 3, 0 }, turn = { 0, 360, 360 } } }, -- extra tossed
}
C.UFrog = { -- the pilot is also the ship
	make = function(b)
		local g, hull, trim, glass = rgb(110, 224, 116), rgb(222, 230, 246), rgb(255, 214, 62), rgb(150, 244, 255)
		b:ball(6.4, 1.8, 6.4, 0, 2.7, 0, hull):ball(4.4, 1.3, 4.4, 0, 2, 0, rgb(150, 164, 200)):tube(6.6, 0.32, 0, 2.7, 0, trim)
		b:ball(3.8, 2.8, 3.2, 0, 4.1, 0, g):ball(1.5, 1.5, 1.4, 1.1, 5.5, -0.3, g, { two = true }):eyes(1.1, 5.6, -0.85, 1.05, { iris = rgb(255, 170, 40) }):ball(2.6, 0.7, 0.5, 0, 3.95, -1.5, rgb(96, 26, 44), { keep = true }):ball(1.2, 0.36, 0.5, 0.2, 3.82, -1.6, rgb(255, 110, 140), { keep = true }):cheeks(1.5, 4.35, -1.25, 0.55)
		b:ball(5, 4.6, 4.8, 0, 4.4, 0, glass, { t = 0.72, m = "Glass", keep = true })
		b:at("lamps", 0, 2.7, 0)
		for i = 0, 7 do
			local a = i / 8 * 2 * pi
			b:ball(0.62, 0.62, 0.62, cos(a) * 2.95, 2.85, sin(a) * 2.95, RAINBOW[i % 6 + 1], { m = "Neon" })
		end
		for _, k in { { "legR", 1 }, { "legL", -1 } } do
			b:at(k[1], k[2] * 1.7, 1.8, 0):ball(0.8, 1.6, 0.8, k[2] * 1.9, 1.2, 0, g, { r = { 0, 0, k[2] * 18 } }):ball(1.5, 0.45, 2, k[2] * 2.2, 0.3, -0.4, rgb(255, 176, 80))
		end
		b:at("body")
	end,
	idle = { bob = { 0.3, 1.8 }, lamps = { spin = 120 }, body = { "z", 5, 1.4 } },
	special = { time = 1.7, body = { move = { 0, 3.4, 0 }, turn = { 0, 720, 0 } }, legL = { turn = { 40, 0, 0 }, beats = 3 }, legR = { turn = { -40, 0, 0 }, beats = 3 } }, -- lift-off
}
C.Magmadrake = {
	make = function(b)
		local rock, lava, hot = rgb(74, 52, 74), rgb(255, 110, 30), rgb(255, 206, 70)
		dragon(b, rock, rgb(255, 150, 50), rgb(255, 96, 40), hot, lava, rgb(255, 200, 40))
		for i, q in { { 1.5, 2.9, -0.6, 30 }, { -1.55, 2.4, -0.4, -40 }, { 1.45, 1.7, 0.6, -20 }, { -1.4, 3.3, 0.6, 30 } } do
			b:box(0.3, 1.3, 0.3, q[1], q[2], q[3], lava, { m = "Neon", r = { 0, 0, q[4] } })
			_ = i
		end
		b:at("crater", 0, 6, 0.4):tube(1.9, 0.7, 0, 6.2, 0.3, rock):tube(1.4, 0.8, 0, 6.25, 0.3, hot, { m = "Neon" }):ball(1, 1, 1, 0.1, 7, 0.3, lava, { m = "Neon" }):ball(0.6, 0.6, 0.6, -0.5, 7.6, 0.4, hot, { m = "Neon" }):ball(0.4, 0.4, 0.4, 0.4, 7.9, 0.2, lava, { m = "Neon" })
	end,
	idle = { bob = { 0.14, 2 }, head = { "z", 5, 1.3 }, tail = { "y", 24, 2 }, wingR = FLAP, wingL = FLAP2, crater = { "z", 8, 3 }, armL = { "x", 14, 2 }, armR = { "x", 14, 2, 2 } },
	special = { time = 1.9, body = { move = { 0, 3, 0 } }, wingR = { turn = { 0, 0, 45 }, beats = 6 }, wingL = { turn = { 0, 0, -45 }, beats = 6 }, crater = { move = { 0, 2.4, 0 }, turn = { 0, 360, 0 } }, head = { turn = { -20, 0, 0 } } }, -- erupts in the air
}
C.Dragonana = { -- its wings are the peel
	make = function(b)
		local y, deep, inside = rgb(255, 224, 76), rgb(240, 180, 40), rgb(255, 248, 212)
		b:ball(2.6, 2.6, 2.6, 0, 1.8, 0.3, y):ball(2.5, 3, 2.4, 0, 3.2, 0, inside)
		b:at("head", 0, 4.2, 0):ball(2.7, 2.9, 2.6, 0, 5.2, -0.1, inside):ball(1.7, 1.1, 1.3, 0, 4.75, -1.35, rgb(255, 238, 180)):eyes(0.8, 5.6, -1.1, 0.98, { iris = rgb(70, 190, 100) }):ball(0.22, 0.22, 0.2, 0.36, 5.05, -1.92, INK, { two = true, keep = true }):ball(0.8, 0.36, 0.3, 0, 4.5, -1.92, rgb(96, 26, 44), { keep = true }):cheeks(1.1, 4.85, -1.1, 0.45)
		b:tri(0.6, 1.5, 0.5, 0.85, 7, 0.2, deep, { two = true, r = { 20, 0, -18 } }):tube(0.6, 0.7, 0, 6.8, 0, rgb(112, 78, 40))
		wings(b, 1, 3.1, 0.7, y, inside, 1.15)
		b:at("peel", 0, 2.6, 0)
		for i = 0, 3 do
			local a = i / 4 * 2 * pi + pi / 4
			b:ball(1.5, 2.5, 0.55, cos(a) * 1.65, 2, sin(a) * 1.65, y, { spin = -a * 57.3 - 90, r = { 38, 0, 0 } })
		end
		b:at("tail", 0, 1.3, 1.3):ball(1.3, 1.2, 2.4, 0, 1.2, 2.2, y):ball(0.8, 0.75, 1.8, 0, 1.6, 3.6, y):ball(0.6, 0.6, 0.6, 0, 1.95, 4.5, rgb(112, 78, 40))
		b:feet(0.85, -0.2, 1.2, 1.8, deep)
	end,
	idle = { bob = { 0.24, 2.4 }, head = { "z", 6, 1.3 }, tail = { "y", 26, 2.4 }, wingR = FLAP, wingL = FLAP2, peel = { "y", 5, 2.4 } },
	special = ROAR,
}
C.Starjelly = {
	make = function(b)
		local night, deep, glow = rgb(110, 90, 240), rgb(70, 50, 180), rgb(255, 226, 110)
		b:ball(4.6, 3.8, 4.6, 0, 4.2, 0, night, { t = 0.3, m = "Glass", keep = true })
		star(b, 0.62, 4.3, 0, glow, 0.9, { m = "Neon" })
		b:ball(4.8, 1, 4.8, 0, 2.9, 0, deep, { t = 0.1 })
		b:eyes(0.85, 4.1, -2, 1.05, { iris = rgb(255, 190, 80) }):smile(3.35, -2.25, 0.75):cheeks(1.45, 3.5, -1.95, 0.55, rgb(255, 130, 200))
		for i = 0, 9 do
			local a, h = i * 2.4, 4.4 + (i % 4) * 0.38
			local r = 2.25 - (i % 4) * 0.3
			b:ball(0.22, 0.22, 0.22, cos(a) * r, h, sin(a) * r, WHITE, { m = "Neon" })
		end
		for i = 0, 5 do
			local a = i / 6 * 2 * pi
			local x, z = cos(a) * 1.5, sin(a) * 1.5
			b:at("leg" .. i, x, 2.7, z):ball(0.7, 1.7, 0.7, x, 2, z, night):ball(0.5, 1.4, 0.5, x * 1.1, 0.95, z * 1.1, rgb(190, 130, 255)):ball(0.55, 0.55, 0.55, x * 1.15, 0.3, z * 1.15, RAINBOW[i + 1], { m = "Neon" })
		end
		b:at("halo", 0, 6.4, 0)
		ring(b, 10, 1.3, 0.36, 6.9, 0, { glow, WHITE }, { m = "Neon" }, true)
	end,
	idle = { bob = { 0.45, 1.5 }, halo = { spin = 70 }, leg0 = { "z", 14, 2.4 }, leg1 = { "z", 14, 2.4, 1 }, leg2 = { "z", 14, 2.4, 2 }, leg3 = { "z", 14, 2.4, 3 }, leg4 = { "z", 14, 2.4, 4 }, leg5 = { "z", 14, 2.4, 5 } },
	special = { time = 2, body = { move = { 0, 3, 0 }, turn = { 0, 720, 0 } }, halo = { move = { 0, 1, 0 } } }, -- a tiny galaxy turns
}
C.BooBox = {
	make = function(b)
		local w, body, neon, grill = rgb(238, 240, 255), rgb(120, 86, 220), rgb(150, 255, 200), rgb(38, 28, 74)
		b:box(5.2, 2.7, 1.9, 0, 2.4, 0.2, body):box(5.4, 0.3, 2.1, 0, 1.1, 0.2, grill)
		for _, k in { { "coneR", 1 }, { "coneL", -1 } } do
			b:at(k[1], k[2] * 1.6, 2.35, -0.8):tube(2, 0.35, k[2] * 1.6, 2.35, -0.8, neon, { m = "Neon", r = { 90, 0, 0 } }):tube(1.7, 0.45, k[2] * 1.6, 2.35, -0.84, grill, { r = { 90, 0, 0 } }):ball(0.8, 0.8, 0.5, k[2] * 1.6, 2.35, -1.05, neon, { m = "Neon" })
		end
		b:at("spook", 0, 3.6, 0):ball(3.4, 3.4, 2.9, 0, 5, 0, w, { t = 0.1 }):tube(3.1, 1.4, 0, 4, 0, w, { t = 0.1 }):eyes(0.72, 5.3, -1.25, 1, { iris = rgb(90, 210, 160) }):smile(4.3, -1.5, 0.95, { open = 1 }):cheeks(1.2, 4.6, -1.25, 0.5, rgb(180, 190, 255))
		b:tube(1.5, 0.7, 1.75, 5.2, 0, body, { r = { 0, 0, 90 }, two = true }):box(3, 0.4, 0.6, 0, 6.85, 0, grill):box(0.4, 1.2, 0.6, 1.65, 6.3, 0, grill, { two = true, r = { 0, 0, 14 } })
		b:at("armR", 1.5, 4.4, -0.3):ball(0.75, 1.7, 0.75, 2, 4.5, -0.5, w, { t = 0.1, r = { 20, 0, 60 } }):at("armL", -1.5, 4.4, -0.3):ball(0.75, 1.7, 0.75, -2, 4.5, -0.5, w, { t = 0.1, r = { 20, 0, -60 } })
		b:at("notes", 0, 6, 0):ball(0.6, 0.45, 0.4, 2.7, 6.3, 0, neon, { m = "Neon" }):box(0.14, 1.1, 0.14, 2.95, 6.8, 0, neon, { m = "Neon" }):ball(0.6, 0.45, 0.4, -2.9, 6.9, 0.3, rgb(255, 150, 220), { m = "Neon" }):box(0.14, 1.1, 0.14, -2.65, 7.4, 0.3, rgb(255, 150, 220), { m = "Neon" })
		b:feet(1.5, 0.2, 1.1, 1.6, grill)
	end,
	idle = { bob = { 0.12, 5 }, spook = { "z", 7, 2.5 }, notes = { "z", 9, 3 }, armL = { "x", 24, 2.5 }, armR = { "x", 24, 2.5, 1 } },
	special = { time = 1.7, spook = { move = { 0, 1.8, 0 }, turn = { 0, 360, 0 } }, coneL = { move = { 0, 0, -0.4 }, beats = 8 }, coneR = { move = { 0, 0, -0.4 }, beats = 8 }, armL = { turn = { -80, 0, 0 } }, armR = { turn = { -80, 0, 0 } } }, -- boo in stereo
}
C.Turtlecake = {
	make = function(b)
		local skin, pink, cream = rgb(150, 226, 130), rgb(255, 158, 200), rgb(255, 250, 240)
		b:ball(3.8, 1.4, 4, 0, 1.2, 0.4, rgb(250, 238, 184)):tube(4.8, 1.3, 0, 2, 0.4, rgb(244, 196, 130)):tube(4.9, 0.5, 0, 2.75, 0.4, cream):tube(3.7, 1.1, 0, 3.5, 0.4, pink):tube(3.8, 0.4, 0, 4.15, 0.4, cream)
		for i = 0, 11 do
			local a = i / 12 * 2 * pi
			b:ball(0.7, 1.1, 0.5, cos(a) * 2.35, 2.45, 0.4 + sin(a) * 2.35, cream)
			if i % 2 == 0 then
				b:ball(0.6, 0.6, 0.6, cos(a) * 1.5, 4.5, 0.4 + sin(a) * 1.5, rgb(255, 60, 90))
			end
		end
		b:at("candles", 0, 4.3, 0.4)
		for i, q in { { -0.7, 0.1 }, { 0.7, 0.1 }, { 0, 0.9 } } do
			b:tube(0.34, 1.3, q[1], 4.9, q[2], RAINBOW[i * 2]):ball(0.42, 0.66, 0.42, q[1], 5.85, q[2], rgb(255, 206, 70), { m = "Neon" })
		end
		b:at("head", 0, 2, -1.6):ball(2.5, 2.3, 2.3, 0, 2.9, -2.8, skin):eyes(0.65, 3.35, -3.6, 0.85, { iris = rgb(60, 150, 90) }):smile(2.4, -3.75, 0.9):cheeks(0.95, 2.65, -3.45, 0.45):tri(1, 1.4, 1, 0, 4.7, -2.7, rgb(110, 200, 255)):ball(0.45, 0.45, 0.45, 0, 5.45, -2.7, rgb(255, 230, 90))
		b:at("tail", 0, 1.2, 2.5):tri(0.7, 1.1, 0.4, 0, 1.2, 3.1, skin, { r = { 90, 0, 0 } })
		for _, k in { { "legA", 1.7, -0.9 }, { "legB", -1.7, -0.9 }, { "legC", 1.7, 1.7 }, { "legD", -1.7, 1.7 } } do
			b:at(k[1], k[2], 1.2, k[3]):ball(1.3, 1.5, 1.5, k[2], 0.7, k[3], skin)
		end
	end,
	idle = { bob = { 0.05, 1.4 }, head = { "x", 8, 1.2 }, tail = { "y", 20, 3 }, candles = { "z", 3, 5 } },
	special = { time = 1.8, body = { move = { 0, 1.2, 0 }, beats = 3 }, candles = { move = { 0, 1.4, 0 } }, head = { turn = { -24, 0, 0 } } }, -- happy birthday, again
}
C.DJQuack = {
	make = function(b)
		local y, deep, beak, neon, dark = rgb(255, 226, 92), rgb(255, 196, 44), rgb(255, 142, 50), rgb(255, 90, 200), rgb(46, 36, 84)
		b:ball(3.4, 3.4, 3.2, 0, 2.5, 0.7, y)
		b:at("head", 0, 3.8, 0.3):ball(3, 2.9, 2.8, 0, 5, 0.3, y):ball(1.7, 0.5, 1.4, 0, 4.65, -1.4, beak):ball(1.4, 0.36, 1, 0, 4.36, -1.2, rgb(230, 104, 40)):cheeks(1.2, 4.75, -0.8, 0.5)
		b:box(1.25, 0.8, 0.3, 0.72, 5.45, -1, INK, { two = true, keep = true }):box(0.5, 0.2, 0.3, 0, 5.65, -1, INK, { keep = true }):box(1, 0.16, 0.1, 0.72, 5.65, -1.18, neon, { two = true, m = "Neon", keep = true })
		b:tube(1.6, 0.7, 1.55, 5.1, 0.3, neon, { r = { 0, 0, 90 }, two = true }):box(2.8, 0.4, 0.6, 0, 6.6, 0.3, dark):box(0.4, 1.3, 0.6, 1.5, 6.05, 0.3, dark, { two = true, r = { 0, 0, 14 } }):tri(0.5, 0.8, 0.25, 0, 7.1, 0.3, deep, { r = { 24, 90, 0 } })
		b:at("desk", 0, 1.6, -1.6):box(5.4, 1.9, 1.7, 0, 1, -1.9, dark):box(5.5, 0.25, 1.9, 0, 2, -1.9, rgb(120, 86, 220)):box(4.8, 0.2, 0.1, 0, 0.5, -2.8, neon, { m = "Neon" }):box(4.8, 0.2, 0.1, 0, 1.4, -2.8, rgb(96, 240, 255), { m = "Neon" })
		for _, k in { { "discR", 1 }, { "discL", -1 } } do
			b:at(k[1], k[2] * 1.5, 2.2, -1.9):tube(1.6, 0.16, k[2] * 1.5, 2.2, -1.9, INK):tube(0.6, 0.2, k[2] * 1.5, 2.22, -1.9, if k[2] > 0 then neon else rgb(96, 240, 255), { m = "Neon" }):box(0.6, 0.18, 0.12, k[2] * 1.5 + 0.4, 2.22, -1.9, rgb(120, 110, 160))
		end
		b:at("armR", 1.5, 3.3, 0.4):ball(0.7, 1.4, 2.3, 1.75, 2.9, -0.5, deep, { r = { -24, 0, 0 } }):at("armL", -1.5, 3.3, 0.4):ball(0.7, 1.4, 2.3, -1.75, 2.9, -0.5, deep, { r = { -24, 0, 0 } })
		b:feet(0.9, 0.9, 1.3, 1.7, beak)
	end,
	idle = { bob = { 0.2, 6 }, head = { "x", 8, 6 }, discR = { spin = 200 }, discL = { spin = -200 }, armL = { "x", 10, 6 }, armR = { "x", 10, 6, 3 } },
	special = { time = 1.8, armR = { turn = { 0, 0, 150 }, beats = 4 }, head = { turn = { 0, 0, 16 }, beats = 6 }, discR = { turn = { 0, -720, 0 } }, discL = { turn = { 0, 720, 0 } }, body = { move = { 0, 0.6, 0 }, beats = 6 } }, -- hands in the air
}
C.MechaDrake = {
	make = function(b)
		local steel, dark, blue, gold = rgb(214, 222, 240), rgb(70, 76, 118), rgb(80, 210, 255), rgb(255, 206, 80)
		b:box(3, 3, 2.7, 0, 2.6, 0.2, steel):box(2, 2.2, 0.3, 0, 2.6, -1.2, dark):tube(1.3, 0.3, 0, 2.8, -1.35, blue, { m = "Neon", r = { 90, 0, 0 } }):box(3.2, 0.4, 2.9, 0, 1.2, 0.2, gold)
		b:at("head", 0, 4.2, 0):tube(1.1, 0.6, 0, 4.2, 0, dark):box(3, 2, 2.7, 0, 5.3, -0.4, steel):box(2, 1, 1.9, 0, 4.85, -2.2, steel):box(2.05, 0.25, 1.95, 0, 4.7, -2.2, dark):box(2.7, 0.8, 0.3, 0, 5.75, -1.7, dark)
		b:box(0.85, 0.42, 0.2, 0.68, 5.75, -1.86, blue, { m = "Neon", two = true, keep = true, r = { 0, 0, 10 } }):ball(0.25, 0.25, 0.2, 0.5, 5.15, -3.16, blue, { m = "Neon", two = true, keep = true })
		for i = -1, 1, 2 do
			b:tri(0.35, 0.45, 0.2, i * 0.7, 4.5, -3, TEETH, { r = { 0, 0, 180 } })
		end
		b:tri(0.6, 1.9, 0.6, 1.1, 7.1, 0.3, gold, { two = true, r = { 34, 0, -14 } })
		for _, k in { { "wingR", 1 }, { "wingL", -1 } } do
			local d = k[2]
			b:at(k[1], d * 1.4, 3.8, 1):ball(0.9, 0.9, 0.9, d * 1.6, 3.8, 1.1, dark)
			for i = 0, 2 do
				b:box(3.4 - i * 0.6, 0.75, 0.2, d * (3.1 - i * 0.3), 4.9 - i * 0.95, 1.2, if i == 1 then gold else steel, { r = { 0, d * -14, d * (38 - i * 26) } }):box(3 - i * 0.6, 0.18, 0.26, d * (3.1 - i * 0.3), 4.55 - i * 0.95, 1.2, blue, { m = "Neon", r = { 0, d * -14, d * (38 - i * 26) } })
			end
		end
		b:at("tail", 0, 1.8, 1.6)
		for i = 0, 3 do
			b:box(1.5 - i * 0.25, 1.2 - i * 0.18, 0.9, 0, 1.8 + i * 0.1, 2 + i * 0.95, if i % 2 == 0 then dark else steel)
		end
		b:tri(1.6, 1.6, 0.4, 0, 2.6, 5.7, blue, { m = "Neon", r = { 60, 0, 0 } })
		for _, k in { { "armR", 1 }, { "armL", -1 } } do
			b:at(k[1], k[2] * 1.6, 3.4, -0.4):tube(0.6, 1.4, k[2] * 1.9, 2.8, -0.6, dark, { r = { 0, 0, k[2] * 14 } }):box(0.8, 0.8, 0.9, k[2] * 2.1, 2, -0.7, gold)
		end
		b:feet(1, -0.1, 1.5, 2.1, dark):box(0.9, 1, 1, 1, 0.9, 0.2, steel, { two = true })
	end,
	idle = { bob = { 0.12, 2.6 }, head = { "y", 10, 1.1 }, tail = { "y", 20, 2.4 }, wingR = { "z", 14, 4 }, wingL = { "z", -14, 4 }, armL = { "x", 14, 2 }, armR = { "x", 14, 2, 2 } },
	special = { time = 1.9, body = { move = { 0, 3.4, 0 } }, wingR = { turn = { 0, 0, 40 }, beats = 7 }, wingL = { turn = { 0, 0, -40 }, beats = 7 }, tail = { turn = { 0, 360, 0 } } }, -- afterburner
}
C.Galaxicorn = {
	make = function(b)
		local night, pink, cyan = rgb(84, 62, 190), rgb(255, 130, 220), rgb(120, 240, 255)
		pony(b, night, rgb(150, 116, 240), cyan, { pink, rgb(190, 140, 255), cyan, WHITE }, { rgb(255, 236, 140), WHITE }, true)
		for i = 0, 13 do
			local a = i * 2.4
			local z = -0.9 + (i % 7) * 0.52
			local r = 1.52 - math.abs(z - 0.7) * 0.22
			b:ball(0.2 + (i % 3) * 0.08, 0.2 + (i % 3) * 0.08, 0.2, cos(a) * r, 3 + math.abs(sin(a)) * 1.3 * (if sin(a) < 0 then -0.6 else 1), z, if i % 4 == 0 then pink else WHITE, { m = "Neon" })
		end
		wings(b, 1.2, 4, 0.8, rgb(190, 140, 255), pink, 1.05)
		b:at("planet", 0, 5, 0):ball(0.8, 0.8, 0.8, 3.7, 6.2, 0, rgb(255, 176, 90)):tube(1.4, 0.1, 3.7, 6.2, 0, rgb(255, 226, 170), { r = { 0, 0, 20 } }):ball(0.5, 0.5, 0.5, -3.8, 5, 0.4, cyan, { m = "Neon" })
	end,
	idle = { bob = { 0.3, 1.8 }, head = { "x", 5, 1.5 }, mane = { "z", 5, 2.2 }, tail = { "y", 26, 2.6 }, wingR = { "z", 18, 3.4 }, wingL = { "z", -18, 3.4 }, planet = { spin = 50 } },
	special = { time = 2, body = { move = { 0, 3.2, 0 }, turn = { -20, 0, 0 } }, wingR = { turn = { 0, 0, 45 }, beats = 5 }, wingL = { turn = { 0, 0, -45 }, beats = 5 }, planet = { turn = { 0, 360, 0 } } }, -- gallops among the stars
}

return C
