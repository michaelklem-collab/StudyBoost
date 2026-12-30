--!nonstrict
-- The "brainrots": an animal and a thing in one, with a silly name that sounds Italian. All of
-- them are our own ideas and our own shapes. Same rules as in Creatures.
local rgb = Color3.fromRGB
local WHITE, INK, RED, GOLD = rgb(255, 255, 255), rgb(28, 26, 40), rgb(255, 82, 92), rgb(255, 210, 70)
local PINK, CYAN, LEAF, STEEL = rgb(255, 140, 190), rgb(110, 236, 255), rgb(96, 200, 96), rgb(190, 200, 220)
local MOUTH = rgb(96, 26, 44)
local C = {}
local cos, sin, pi, rad = math.cos, math.sin, math.pi, math.rad

local function round(n: number, f) -- f(cos, sin, i, degrees), evenly round a circle
	for i = 0, n - 1 do
		local a = i / n * 2 * pi
		f(cos(a), sin(a), i, i / n * 360)
	end
end
local function sides(right: string, left: string, f)
	f(right, 1)
	f(left, -1)
end
-- a wheel that rolls forward, its middle at x, y, z
local function wheel(b, group: string, x: number, y: number, z: number, r: number, w: number, tyre, rim, spoke)
	b:at(group, x, y, z):tube(r * 2, w, x, y, z, tyre, { r = { 0, 0, 90 } }):tube(r * 1.56, w * 1.06, x, y, z, rim, { r = { 0, 0, 90 } })
	for i = 0, 3 do
		b:box(w * 1.12, r * 1.6, 0.12, x, y, z, spoke, { r = { i * 45, 0, 0 } })
	end
	b:tube(r * 0.5, w * 1.5, x, y, z, spoke, { r = { 0, 0, 90 } })
end
local function flower(b, x: number, y: number, z: number, s: number, color, o)
	for i = 0, 4 do
		local a = i / 5 * 2 * pi
		b:ball(s * 0.5, s * 0.5, s * 0.24, x + cos(a) * s * 0.36, y + sin(a) * s * 0.36, z, color, { fine = true })
	end
	b:ball(s * 0.4, s * 0.4, s * 0.34, x, y, z - s * 0.04, o or GOLD, { fine = true })
end

-- fished out of the water -------------------------------------------------------------------------
C.Granchio = { -- a crab under a stack of pancakes
	make = function(b)
		local cake, edge, shell, dark, syrup = rgb(250, 206, 128), rgb(222, 146, 66), rgb(255, 104, 74), rgb(214, 66, 54), rgb(150, 74, 30)
		b:ball(4.4, 2, 3.7, 0, 1.6, 0.1, shell):ball(3.6, 1.2, 1.4, 0, 1.45, -1.15, rgb(255, 150, 110))
		b:at("stack", 0, 2.2, 0.2)
		for i = 0, 3 do
			local x, z = sin(i * 2.1) * 0.16, 0.25 + cos(i * 1.7) * 0.14
			b:tube(4.5 - i * 0.2, 0.44, x, 2.4 + i * 0.58, z, edge):tube(4.3 - i * 0.2, 0.52, x, 2.42 + i * 0.58, z, cake)
		end
		b:ball(3.6, 0.44, 3.4, 0, 4.46, 0.3, syrup, { m = "Glass", t = 0.05 })
		for i, q in { { -20, 1.6 }, { 28, 1.1 }, { 75, 1.4 }, { 130, 0.9 }, { 185, 1.5 }, { 240, 1.1 }, { 300, 0.8 } } do
			b:ball(0.6, q[2], 0.4, sin(rad(q[1])) * 2.05, 4.4 - q[2] * 0.42, 0.25 - cos(rad(q[1])) * 2.05, syrup, { spin = -q[1], m = "Glass", t = 0.05 })
			_ = i
		end
		b:box(1.2, 0.5, 1.2, 0.2, 4.86, 0.4, rgb(255, 238, 120), { r = { 0, 28, 4 } }):ball(0.6, 0.6, 0.6, -0.95, 4.86, -0.3, rgb(90, 90, 220)):ball(0.55, 0.55, 0.55, -0.6, 4.86, 0.9, rgb(90, 90, 220)):ball(0.7, 0.6, 0.6, 1.15, 4.86, -0.35, RED):tri(0.36, 0.3, 0.2, 1.15, 5.24, -0.35, LEAF, { fine = true })
		-- eyes on stalks
		b:at("eyes", 0, 2, -1.4):tube(0.44, 2.3, 0.95, 3.2, -2.1, dark, { two = true, r = { 8, 0, -6 } }):eyes(1.05, 4.7, -2.4, 1.15, { iris = rgb(60, 150, 190) }):lashes(1.05, 4.7, -2.4, 1.15):ball(1.3, 1.36, 1, 1.05, 4.72, -2.08, shell, { two = true })
		b:at("body"):smile(1.75, -1.86, 1.1):cheeks(1.2, 1.85, -1.75, 0.55):freckles(0.8, 1.35, -1.82, dark)
		sides("armR", "armL", function(g, d)
			b:at(g, d * 1.9, 1.8, -0.8):ball(0.75, 0.75, 1.7, d * 2.55, 1.9, -1.3, shell, { r = { 0, d * -36, 0 } })
			b:ball(1.7, 1.5, 1.7, d * 3.1, 2.5, -2.2, shell):ball(0.8, 1.7, 0.9, d * 2.7, 3.5, -2.35, shell, { r = { 0, 0, d * -10 } }):ball(0.7, 1.4, 0.8, d * 3.65, 3.35, -2.35, dark, { r = { 0, 0, d * 22 } })
			for i = 0, 2 do
				b:ball(0.2, 0.2, 0.2, d * (3.02 + i * 0.1), 3.3 + i * 0.34, -2.5, WHITE, { fine = true })
			end
		end)
		sides("legA", "legB", function(g, d)
			b:at(g, d * 1.6, 1.2, 0.3)
			for i = -1, 1 do
				b:tube(0.42, 1.3, d * 2.35, 1.1, 0.5 + i * 0.95, dark, { r = { 0, 0, d * 62 } }):tube(0.34, 1.1, d * 2.95, 0.5, 0.5 + i * 0.95, shell, { r = { 0, 0, d * 16 } })
			end
		end)
	end,
	idle = { bob = { 0.12, 3.4 }, stack = { "z", 3, 3.4 }, eyes = { "z", 6, 1.7 }, armR = { "x", 14, 2.6 }, armL = { "x", 14, 2.6, 3 } },
	special = { time = 1.6, stack = { move = { 0, 2.2, 0 }, turn = { 0, 360, 0 } }, armR = { turn = { 0, 0, 30 }, beats = 6 }, armL = { turn = { 0, 0, -30 }, beats = 6 }, body = { move = { 1.4, 0, 0 }, beats = 2 } }, -- flips its breakfast
}
C.Balena = { -- a whale that is a teapot
	make = function(b)
		local blue, deep, china, gold = rgb(86, 156, 236), rgb(48, 104, 196), rgb(244, 248, 255), GOLD
		b:ball(4.7, 4, 4.8, 0, 2.9, 0.2, blue):ball(3.8, 2.7, 3.6, 0, 2.05, -0.55, china)
		b:eyes(1.35, 3.2, -1.9, 0.9, { iris = rgb(40, 110, 190) }):lashes(1.35, 3.2, -1.9, 0.9):smile(2.25, -2.32, 1.2):cheeks(1.55, 2.4, -1.85, 0.6)
		for i = -2, 2 do
			b:dot("body", i * 13, -26 - math.abs(i) * 2, 0.12, 1.1, rgb(196, 214, 244))
		end
		-- the pattern on the china
		for _, q in { { 78, 6 }, { 118, -6 }, { 152, 12 } } do
			b:dot("body", q[1], q[2], 0.5, 0.5, china, { two = true }):dot("body", q[1], q[2] + 12, 0.34, 0.34, china, { two = true }):dot("body", q[1] + 9, q[2] + 3, 0.34, 0.34, gold, { two = true }):dot("body", q[1] - 9, q[2] + 3, 0.34, 0.34, china, { two = true })
		end
		b:tube(3.4, 0.3, 0, 4.46, 0.2, gold)
		b:at("lid", 0, 4.6, 0.2):ball(3.2, 1.5, 3.2, 0, 4.7, 0.2, china):tube(3.3, 0.22, 0, 4.72, 0.2, deep):ball(0.9, 0.9, 0.9, 0, 5.7, 0.2, gold)
		b:at("steam", 0, 5.9, 0.2):ball(0.9, 0.9, 0.9, 0.1, 6.6, 0.2, rgb(214, 244, 255), { t = 0.25 }):ball(1.1, 0.8, 0.8, 0.75, 7.3, 0.2, rgb(214, 244, 255), { t = 0.3 }):ball(1.1, 0.8, 0.8, -0.65, 7.35, 0.2, rgb(214, 244, 255), { t = 0.3 })
		b:at("armL", -2.1, 2.4, 0):ball(0.9, 2, 1, -2.7, 2.9, 0.1, china, { r = { 0, 0, 40 } }):ball(0.75, 1.6, 0.85, -3.4, 3.9, 0.1, china, { r = { 0, 0, 14 } }):tube(0.95, 0.3, -3.58, 4.65, 0.1, gold, { r = { 0, 0, 14 } })
		b:at("armR", 2.1, 2.9, 0)
		for i = 0, 6 do
			local a = rad(-80 + i * 27)
			b:ball(0.62, 0.62, 0.62, 2.35 + cos(a) * 1.15, 2.9 + sin(a) * 1.25, 0.1, if i % 2 == 0 then china else gold)
		end
		b:at("tail", 0, 2.6, 2.2):ball(1.9, 1.6, 2.4, 0, 2.7, 2.9, blue):ball(1.1, 1, 1.5, 0, 3.4, 4, blue, { r = { -40, 0, 0 } }):ball(2, 0.5, 1.2, 0.85, 4.3, 4.5, deep, { two = true, r = { -30, -26, 14 } })
		b:feet(1.1, -0.1, 1.2, 1.6, deep):toes(china)
	end,
	idle = { bob = { 0.14, 1.8 }, body = { "z", 3, 1.8 }, lid = { "z", 5, 3 }, steam = { "y", 26, 1.6 }, tail = { "x", 12, 2 } },
	special = { time = 1.8, body = { turn = { 0, 0, 34 } }, lid = { move = { 0, 1.4, 0 }, turn = { 0, 360, 0 } }, steam = { move = { 0, 2, 0 }, turn = { 0, 360, 0 } }, tail = { turn = { 40, 0, 0 }, beats = 3 } }, -- tea is served
}
C.Calamaro = { -- a squid that is the lamp over the dinner table
	make = function(b)
		local plum, light, shade_, warm, brass = rgb(170, 90, 210), rgb(214, 150, 240), rgb(255, 226, 170), rgb(255, 214, 110), rgb(222, 164, 60)
		b:ball(3.2, 2.8, 3, 0, 3.7, 0, plum):eyes(0.8, 3.75, -1.38, 1.1, { iris = rgb(255, 170, 60) }):lashes(0.8, 3.75, -1.38, 1.1):smile(2.85, -1.36, 0.7):cheeks(1.25, 3.05, -1.18, 0.5)
		b:at("shade", 0, 5, 0)
		for i = 0, 4 do
			b:tube(4.9 - i * 0.62, 0.46, 0, 4.85 + i * 0.44, 0, if i % 2 == 0 then shade_ else rgb(255, 208, 140))
		end
		b:tube(5.1, 0.2, 0, 4.62, 0, brass)
		round(12, function(c, s)
			b:ball(0.3, 0.5, 0.3, c * 2.4, 4.36, s * 2.4, rgb(255, 120, 150), { fine = true })
		end)
		b:ball(1.8, 2.5, 1.7, 0, 7.4, 0, plum):tri(1.4, 1.9, 0.3, 0.95, 7.9, 0, light, { two = true, r = { 0, 0, -30 } }):tube(0.9, 0.24, 0, 6.8, 0, brass):ball(0.5, 0.5, 0.5, 0, 8.7, 0, warm, { m = "Neon" })
		for _, y in { 40, 100, 150 } do
			b:dot("body", y, 26, 0.4, 0.4, light, { two = true })
		end
		-- six arms, a candle on every one
		round(6, function(c, s, i, deg)
			b:at("cup" .. i, c * 1, 2.8, s * 1)
			b:ball(0.8, 0.8, 1.7, c * 1.6, 2.35, s * 1.6, plum, { spin = 90 - deg }):ball(0.62, 0.62, 1.4, c * 2.7, 2.35, s * 2.7, light, { spin = 90 - deg, r = { -24, 0, 0 } }):ball(0.55, 0.9, 0.55, c * 3.25, 2.9, s * 3.25, light)
			b:tube(0.95, 0.2, c * 3.25, 3.3, s * 3.25, brass):tube(0.42, 0.7, c * 3.25, 3.7, s * 3.25, WHITE):ball(0.42, 0.7, 0.42, c * 3.25, 4.3, s * 3.25, warm, { m = "Neon" })
			b:ball(0.2, 0.2, 0.2, c * 2, 2, s * 2, WHITE, { fine = true }):ball(0.2, 0.2, 0.2, c * 2.5, 2.05, s * 2.5, WHITE, { fine = true })
		end)
		b:at("drop", 0, 2.4, 0):ball(0.8, 1, 0.8, 0, 1.9, 0, light):ball(0.55, 0.75, 0.55, 0, 1.1, 0, CYAN, { m = "Glass", t = 0.1 }):ball(0.3, 0.4, 0.3, 0, 0.55, 0, CYAN, { m = "Neon" })
	end,
	idle = { bob = { 0.35, 1.6 }, body = { "z", 5, 1.3 }, drop = { "z", 14, 1.8 }, shade = { "z", 3, 1.3, 1 }, cup0 = { "z", 7, 2.2 }, cup1 = { "z", 7, 2.2, 1 }, cup2 = { "z", 7, 2.2, 2 }, cup3 = { "z", -7, 2.2, 3 }, cup4 = { "z", -7, 2.2, 4 }, cup5 = { "z", 7, 2.2, 5 } },
	special = { time = 1.9, body = { move = { 0, 1.8, 0 }, turn = { 0, 720, 0 } }, shade = { move = { 0, 0.7, 0 } }, drop = { turn = { 0, 0, 40 }, beats = 4 } }, -- lights out, lights on
}
C.Cavalluccio = { -- a seahorse that plays itself
	make = function(b)
		local wood, pale, dark, sea, fin = rgb(214, 110, 50), rgb(246, 176, 96), rgb(110, 50, 34), rgb(64, 200, 190), rgb(255, 170, 90)
		-- the violin is the tummy
		b:tube(3.1, 1.3, 0, 2.5, 0, wood, { r = { 90, 0, 0 } }):tube(2.5, 1.3, 0, 4.2, 0, wood, { r = { 90, 0, 0 } }):box(1.7, 1.6, 1.3, 0, 3.4, 0, wood):tube(2.8, 1.4, 0, 2.5, 0, pale, { r = { 90, 0, 0 } }):tube(2.2, 1.4, 0, 4.2, 0, pale, { r = { 90, 0, 0 } }):box(1.4, 1.6, 1.4, 0, 3.4, 0, pale)
		b:box(0.56, 2.4, 0.3, 0, 4.6, -0.8, dark):box(1, 0.2, 0.34, 0, 2.75, -0.84, dark):box(0.5, 0.9, 0.24, 0, 2.1, -0.8, dark)
		for i = -1, 1 do
			b:box(0.05, 4, 0.06, i * 0.15, 3.9, -1, WHITE, { fine = true })
		end
		b:tube(0.2, 0.7, 0.75, 3.35, -0.72, dark, { two = true, fine = true, r = { 0, 0, 10 } }):ball(0.26, 0.26, 0.16, 0.7, 3.72, -0.74, dark, { two = true, fine = true }):ball(0.26, 0.26, 0.16, 0.82, 2.98, -0.74, dark, { two = true, fine = true })
		-- the head on its neck, with pegs for ears
		b:at("head", 0, 5.2, 0):ball(1.3, 2.2, 1.3, 0, 5.9, 0.05, sea):ball(2.7, 2.5, 2.5, 0, 7.4, -0.2, sea):ball(1.1, 1, 2, 0, 6.85, -1.8, rgb(120, 226, 214)):ball(0.95, 0.95, 0.5, 0, 6.85, -2.75, rgb(120, 226, 214)):ball(0.5, 0.42, 0.2, 0, 6.82, -3, MOUTH, { keep = true })
		b:eyes(0.82, 7.65, -1.08, 0.95, { iris = rgb(210, 90, 60) }):lashes(0.82, 7.65, -1.08, 0.95):brows(0.82, 8.36, -1, 0.75, rgb(30, 130, 130), 14):cheeks(1.08, 7, -0.98, 0.45)
		for i = 0, 1 do
			b:tube(0.24, 0.9, 1.55, 7.7 - i * 0.7, 0.3, dark, { two = true, r = { 0, 0, 90 } }):ball(0.3, 0.6, 0.6, 2.05, 7.7 - i * 0.7, 0.3, pale, { two = true })
		end
		for i = 0, 4 do
			b:tri(0.7, 1.1 - math.abs(i - 1) * 0.12, 0.24, 0, 8.75 - i * i * 0.13, -0.5 + i * 0.5, fin, { r = { i * 26 - 20, 90, 0 } })
		end
		b:at("fin", 0, 3.6, 0.7):ball(0.3, 2.2, 2, 0, 3.6, 1.5, fin, { t = 0.1 }):ball(0.34, 1.5, 1.3, 0, 3.6, 1.7, GOLD, { t = 0.1 })
		-- the tail rolls up
		b:at("tail", 0, 1.4, 0.2)
		for i = 0, 7 do
			local a, r = rad(200 - i * 44), 1.15 - i * 0.1
			b:ball(1.1 - i * 0.1, 1.05 - i * 0.09, 1.1 - i * 0.1, 0, 1.25 + sin(a) * r * 0.75, 0.7 - cos(a) * r * 0.9, if i % 2 == 0 then sea else rgb(120, 226, 214))
		end
		sides("armR", "armL", function(g, d)
			b:at(g, d * 1.2, 4.6, 0):ball(0.6, 1.8, 0.7, d * 1.75, 4.2, -0.5, sea, { r = { 40, 0, d * 30 } }):ball(0.7, 0.7, 0.7, d * 1.95, 3.7, -1.1, fin)
		end)
		b:at("armR"):tube(0.18, 4.4, 1.2, 3.6, -1.35, dark, { r = { 0, 0, 78 } }):box(4, 0.06, 0.16, 1.2, 3.42, -1.35, WHITE, { r = { 0, 0, -12 } }):ball(0.4, 0.4, 0.4, 3.3, 3.2, -1.35, GOLD)
	end,
	idle = { bob = { 0.35, 1.8 }, head = { "z", 7, 1.8 }, fin = { "y", 24, 8 }, tail = { "x", 12, 1.8 }, armR = { "z", 9, 3.6 }, armL = { "x", 10, 1.8 } },
	special = { time = 2, armR = { move = { 1.2, 0, 0 }, beats = 7 }, head = { turn = { 0, 0, 18 }, beats = 4 }, body = { move = { 0, 1.2, 0 }, turn = { 0, 0, 5 }, beats = 4 } }, -- a solo
}

-- from the parade ----------------------------------------------------------------------------------
C.Lumaca = { -- a snail that moved into its suitcase
	make = function(b)
		local skin, light, bag, dark, brass = rgb(255, 214, 120), rgb(255, 240, 190), rgb(70, 178, 190), rgb(38, 116, 136), rgb(236, 186, 80)
		b:ball(2.5, 1.2, 6.2, 0, 0.75, 0.2, skin):ball(1.6, 0.8, 1.6, 0, 0.6, 3.1, skin)
		b:at("bag", 0, 1.3, 0.9):box(3.4, 3.9, 2.3, 0, 3.3, 1, bag):tube(2.3, 3.4, 0, 5.2, 1, bag, { r = { 0, 0, 90 } }):box(3.5, 0.24, 2.4, 0, 2.2, 1, dark):box(3.5, 0.24, 2.4, 0, 4.8, 1, dark)
		b:box(0.5, 4.4, 2.44, 0.95, 3.4, 1, brass, { two = true }):box(0.66, 0.5, 0.2, 0.95, 4.2, -0.24, WHITE, { two = true }):tube(0.24, 0.8, 0.7, 6.65, 1, dark, { two = true }):tube(0.36, 1.7, 0, 7, 1, dark, { r = { 0, 0, 90 } })
		for _, q in { { 1.6, 1.4 }, { -1.6, 1.4 } } do
			b:ball(0.6, 0.6, 0.6, q[1], q[2], 2, INK):ball(0.6, 0.6, 0.6, q[1], q[2], 0, INK)
		end
		-- stickers from everywhere
		b:pad("bag", 90, 12, 1.1, 0.8, 0.1, WHITE, { roll = 14 }):pad("bag", 90, 12, 0.9, 0.3, 0.14, RED, { roll = 14 }):dot("bag", 90, -22, 0.9, 0.9, GOLD):pad("bag", -90, 0, 1.2, 1.2, 0.1, PINK, { roll = 20 }):dot("bag", -90, 0, 0.7, 0.7, WHITE, { h = 0.24 }):dot("bag", -90, 32, 0.6, 0.6, LEAF)
		b:pad("bag", 180, 20, 1.2, 0.8, 0.1, GOLD, { roll = -12 }):pad("bag", 180, 20, 0.8, 0.14, 0.16, INK, { roll = -12 }):dot("bag", 180, -20, 0.9, 0.9, RED)
		flower(b, 0, 3.4, -0.24, 0.9, PINK)
		b:box(0.7, 0.4, 0.06, 2, 6.1, 0.7, WHITE, { fine = true, r = { 0, 0, -24 } }):box(0.05, 0.9, 0.05, 1.5, 6.6, 0.8, INK, { fine = true, r = { 0, 0, 40 } })
		b:at("head", 0, 1, -1.8):ball(2.6, 2.4, 2.2, 0, 1.9, -2.4, skin):ball(1.9, 1.3, 1.2, 0, 1.4, -2.95, light):smile(1.65, -3.5, 0.9):cheeks(1, 1.95, -3.2, 0.5):freckles(0.55, 2.35, -3.36, rgb(226, 160, 70))
		sides("stalkR", "stalkL", function(g, d)
			b:at(g, d * 0.6, 2.8, -2.4):tube(0.42, 1.6, d * 0.72, 3.5, -2.5, skin, { r = { 0, 0, d * -10 } })
		end)
		b:at("head"):eyes(0.88, 4.55, -2.7, 1.15, { iris = rgb(70, 160, 170) }):lashes(0.88, 4.55, -2.7, 1.15):ball(1.2, 1.2, 1.1, 0.88, 4.55, -2.4, skin, { two = true })
		-- a sun hat
		b:at("head"):ball(1.7, 0.2, 1.6, 0, 3.05, -2.3, rgb(250, 226, 160)):ball(1, 0.8, 1, 0, 3.2, -2.3, rgb(250, 226, 160)):tube(1.04, 0.2, 0, 3.16, -2.3, RED, { fine = true })
	end,
	idle = { bob = { 0.05, 1.6 }, head = { "x", 6, 1.3 }, bag = { "z", 3, 1.6 }, stalkR = { "z", 5, 2 }, stalkL = { "z", 5, 2, 2 } },
	special = { time = 1.8, bag = { turn = { 0, 360, 0 }, move = { 0, 1.4, 0 } }, head = { move = { 0, 0, -0.6 } }, body = { move = { 0, 0, -1.2 } } }, -- off we go
}
C.Struzzo = { -- an ostrich that opens when it rains
	make = function(b)
		local red, white, neck, pinky, beak = rgb(255, 92, 120), rgb(255, 250, 244), rgb(255, 214, 196), rgb(255, 170, 160), rgb(255, 180, 60)
		b:ball(2.6, 2, 3, 0, 3.9, 0.2, rgb(70, 60, 110))
		b:at("roof", 0, 4.4, 0.2)
		round(8, function(c, s, i, deg)
			b:ball(2.5, 1.1, 3.1, c * 1.75, 4.95, 0.2 + s * 1.75, if i % 2 == 0 then red else white, { spin = 90 - deg, r = { 28, 0, 0 } })
			b:ball(0.36, 0.36, 0.36, c * 3.15, 4.05, 0.2 + s * 3.15, GOLD, { fine = true }):tube(0.12, 2.2, c * 1.6, 4.3, 0.2 + s * 1.6, STEEL, { spin = 90 - deg, r = { 62, 0, 0 }, fine = true })
		end)
		b:ball(3, 1.5, 3, 0, 5.4, 0.2, red):tube(0.4, 1, 0, 6.4, 0.2, GOLD):ball(0.6, 0.6, 0.6, 0, 6.95, 0.2, GOLD)
		b:at("tail", 0, 4, 1.8)
		for i = -1, 1 do
			b:ball(0.8, 1.9, 0.6, i * 0.7, 4.3, 2.5, white, { r = { 50, 0, -i * 26 } })
		end
		b:at("head", 0, 4, -1.3)
		for i = 0, 5 do
			b:ball(0.95 - i * 0.03, 1, 0.95, 0, 4.2 + i * 0.68, -1.75 - sin(i * 0.75) * 0.45, if i % 2 == 0 then neck else pinky)
		end
		b:ball(2.4, 2.1, 2.2, 0, 8.4, -1.6, neck):eyes(0.72, 8.65, -2.42, 1.05, { iris = rgb(110, 90, 190) }):lashes(0.72, 8.65, -2.42, 1.05):brows(0.72, 9.4, -2.3, 0.8, rgb(170, 90, 110), 16):ball(1.2, 0.36, 1.3, 0, 8.1, -2.85, beak):ball(1, 0.3, 1, 0, 7.85, -2.7, rgb(230, 130, 40)):ball(0.12, 0.1, 0.1, 0.2, 8.28, -3.3, INK, { two = true, fine = true }):cheeks(1, 8.1, -2.3, 0.45)
		b:tuft("head", 0, 88, 0.9, rgb(70, 60, 110)):at("head"):bow(0, 5.2, -2.7, 1.3, red)
		sides("legA", "legB", function(g, d)
			b:at(g, d * 0.75, 3.2, 0.2):tube(0.44, 1.6, d * 0.8, 2.5, 0.25, pinky):ball(0.7, 0.7, 0.7, d * 0.8, 1.75, 0.2, neck):tube(0.4, 1.3, d * 0.8, 1.1, 0.25, pinky)
			b:tube(1, 1, d * 0.8, 0.75, 0.2, GOLD):ball(1.15, 0.7, 1.8, d * 0.8, 0.36, -0.1, GOLD):tube(1.1, 0.2, d * 0.8, 1.2, 0.2, WHITE, { fine = true })
		end)
	end,
	idle = { bob = { 0.12, 2.4 }, head = { "x", 6, 1.6 }, roof = { "y", 8, 1.2 }, tail = { "z", 12, 3 } },
	special = { time = 1.8, body = { move = { 0, 4, 0 } }, roof = { turn = { 0, 720, 0 }, move = { 0, 0.4, 0 } }, head = { turn = { -12, 0, 0 } }, legA = { turn = { 26, 0, 0 }, beats = 4 }, legB = { turn = { -26, 0, 0 }, beats = 4 } }, -- floats up like a nanny
}
C.Fenicotto = { -- a flamingo on wheels, or wheels with a flamingo
	make = function(b)
		local p, deep, pale, frame = rgb(255, 146, 178), rgb(244, 92, 142), rgb(255, 206, 220), rgb(110, 220, 210)
		wheel(b, "wheelF", 0, 1.35, -2.1, 1.35, 0.4, INK, WHITE, STEEL)
		wheel(b, "wheelB", 0, 1.35, 2.2, 1.35, 0.4, INK, WHITE, STEEL)
		b:at("body"):box(0.34, 0.34, 3.6, 0, 1.9, 0.5, frame, { r = { 8, 0, 0 } }):box(0.34, 0.34, 3, 0, 2.7, -0.7, frame, { r = { 22, 0, 0 } }):box(0.8, 2.2, 0.24, 0, 2.3, -2.05, frame, { r = { 14, 0, 0 } }):tube(0.9, 0.5, 0, 1.6, 0.1, GOLD, { r = { 0, 0, 90 } })
		b:box(0.3, 0.2, 0.9, 0.55, 1.15, 0.1, INK, { fine = true }):box(0.3, 0.2, 0.9, -0.55, 2.05, 0.1, INK, { fine = true }):ball(0.9, 0.2, 2.2, 0, 2.82, 2.2, frame):ball(0.4, 0.4, 0.3, 0, 2.6, 3.3, RED, { m = "Neon" })
		b:ball(2.7, 2.5, 3.6, 0, 3.7, 0.6, p):ball(1.9, 1.7, 2, 0, 3.5, -0.6, pale)
		b:at("tail", 0, 4, 2)
		for i = -2, 2 do
			b:ball(0.7, 1.8, 0.4, i * 0.48, 4.6 - math.abs(i) * 0.16, 2.5, if i % 2 == 0 then deep else pale, { r = { 34, 0, -i * 18 } })
		end
		b:at("head", 0, 4.2, -0.8)
		for i = 0, 6 do
			b:ball(0.95, 0.95, 0.95, 0, 4.1 + i * 0.55, -1.1 - sin(i * 0.85) * 0.75, if i % 2 == 0 then p else rgb(255, 162, 190))
		end
		b:ball(2.5, 2.2, 2.3, 0, 8, -1.2, p):eyes(0.75, 8.25, -2.06, 1.05, { iris = rgb(60, 170, 160) }):lashes(0.75, 8.25, -2.06, 1.05):brows(0.75, 9, -1.96, 0.75, deep, 16):cheeks(1.05, 7.65, -1.95, 0.48, deep)
		b:ball(1, 0.7, 1.3, 0, 7.65, -2.45, WHITE):ball(0.8, 0.9, 0.7, 0, 7.3, -3.05, INK, { r = { 20, 0, 0 } })
		-- a helmet, because safety is beautiful
		b:ball(2.5, 1.3, 2.4, 0, 8.95, -1, frame):box(0.3, 0.4, 2, 0, 9.52, -1, WHITE, { fine = true }):box(0.3, 0.36, 1.8, 0.62, 9.36, -1, WHITE, { two = true, fine = true, r = { 0, 0, -26 } })
		-- the basket
		b:at("body"):box(1.9, 1.1, 1.2, 0, 3.4, -3.1, rgb(222, 170, 100)):box(2, 0.2, 1.3, 0, 3.95, -3.1, rgb(180, 120, 60)):box(2, 0.14, 1.3, 0, 3.3, -3.1, rgb(180, 120, 60), { fine = true })
		flower(b, 0.5, 4.3, -3.3, 0.9, WHITE)
		flower(b, -0.45, 4.45, -3.2, 0.9, GOLD, RED)
		flower(b, 0.05, 4.2, -3.7, 0.7, rgb(170, 130, 255))
		b:tube(0.24, 3.2, 0, 4.1, -2.1, STEEL, { r = { 0, 0, 90 } }):ball(0.44, 0.44, 0.3, 0.9, 4.35, -2.3, GOLD)
		sides("armR", "armL", function(g, d)
			b:at(g, d * 1.2, 4.2, 0):ball(0.7, 1.4, 2.7, d * 1.55, 4, -0.7, deep, { r = { 8, d * 10, 0 } }):ball(0.5, 0.8, 1.6, d * 1.75, 3.7, 0.2, pale, { r = { 8, d * 10, 0 } }):tube(0.44, 0.7, d * 1.65, 4.1, -2.1, INK, { r = { 0, 0, 90 } })
		end)
	end,
	idle = { bob = { 0.05, 3 }, wheelF = { spin = -90, axis = "x" }, wheelB = { spin = -90, axis = "x" }, head = { "x", 6, 1.8 }, tail = { "z", 10, 2.4 } },
	special = { time = 1.7, body = { turn = { 34, 0, 0 }, move = { 0, 0.8, 0 } }, wheelF = { turn = { -720, 0, 0 } }, wheelB = { turn = { -720, 0, 0 } }, head = { turn = { -20, 0, 0 } } }, -- a wheelie
}
C.Leone = { -- the lion whose roar is an accordion
	make = function(b)
		local fur, light, red, cream, dark = rgb(255, 186, 76), rgb(255, 230, 170), rgb(222, 50, 70), rgb(255, 240, 214), rgb(150, 74, 34)
		b:at("bellows", 0, 2.4, 0)
		for i = 0, 6 do
			b:box(0.34, 2.9 + (i % 2) * 0.34, 2.3 + (i % 2) * 0.3, -1.02 + i * 0.34, 2.5, 0, if i % 2 == 0 then cream else red)
		end
		sides("armR", "armL", function(g, d)
			b:at(g, d * 1.2, 2.5, 0):box(0.9, 3.3, 2.7, d * 1.65, 2.5, 0, red):box(0.96, 0.24, 2.76, d * 1.65, 3.9, 0, GOLD):box(0.96, 0.24, 2.76, d * 1.65, 1.1, 0, GOLD)
			b:ball(0.9, 1.7, 1, d * 2.25, 2.9, -0.4, fur, { r = { 10, 0, d * 16 } }):ball(1, 0.9, 1.1, d * 2.3, 2.1, -0.85, light)
			if d > 0 then
				b:box(0.7, 2.6, 0.2, 1.65, 2.5, -1.4, WHITE)
				for i = 0, 6 do
					b:box(0.74, 0.05, 0.22, 1.65, 1.42 + i * 0.36, -1.41, INK, { fine = true }):box(0.4, 0.17, 0.3, 1.8, 1.42 + i * 0.36, -1.42, INK, { fine = i % 3 == 2 })
				end
			else
				for i = 0, 8 do
					b:ball(0.22, 0.22, 0.2, -1.42 - (i % 3) * 0.23, 3.2 - (i // 3) * 0.55, -1.38, if i % 2 == 0 then WHITE else GOLD, { fine = true })
				end
			end
		end)
		b:at("tail", 0, 1.6, 1.2):ball(0.5, 0.5, 2, 0, 1.6, 2.1, fur, { r = { -20, 0, 0 } }):ball(0.5, 1.7, 0.5, 0, 2.7, 3, fur):ball(1, 1.2, 1, 0, 3.8, 3.05, dark)
		b:at("mane", 0, 6, 0.2)
		round(16, function(c, s, i, deg)
			b:tri(1.35, 1.7, 0.7, c * 2.3, 6 + s * 2.15, 0.25, if i % 2 == 0 then red else GOLD, { r = { 0, 0, deg - 90 } })
			if i % 2 == 0 then
				b:ball(0.3, 0.3, 0.3, c * 2.9, 6 + s * 2.75, -0.1, WHITE, { fine = true })
			end
		end)
		b:tube(4.1, 1, 0, 6, 0.3, dark, { r = { 90, 0, 0 } })
		b:at("head", 0, 4.6, 0):ball(3.8, 3.3, 3, 0, 6, -0.4, fur):ball(1.9, 1.3, 1.2, 0, 5.3, -1.7, light):ball(0.75, 0.5, 0.4, 0, 5.72, -2.24, dark, { keep = true }):smile(4.95, -2.18, 0.95):tri(0.24, 0.32, 0.14, 0.28, 5.06, -2.36, WHITE, { two = true, fine = true, r = { 0, 0, 180 } })
		b:eyes(0.92, 6.3, -1.65, 1.05, { iris = rgb(190, 90, 30) }):brows(0.92, 7.08, -1.6, 0.95, dark, -8):cheeks(1.45, 5.55, -1.5, 0.5):freckles(0.55, 5.35, -2.24, dark):ball(1.1, 1.1, 0.7, 1.55, 7.5, -0.4, fur, { two = true }):ball(0.6, 0.6, 0.4, 1.55, 7.5, -0.72, PINK, { two = true })
		b:tuft("head", 0, 82, 0.9, dark):at("head"):bow(0, 4.3, -1.75, 1.5, INK)
		b:feet(0.9, -0.3, 1.4, 1.9, fur):toes(light)
	end,
	idle = { bob = { 0.08, 2.6 }, mane = { "z", 5, 2.6 }, head = { "z", 4, 1.3 }, bellows = { "z", 2, 2.6 }, armR = { "z", 4, 2.6 }, armL = { "z", -4, 2.6 }, tail = { "z", 24, 2 } },
	special = { time = 2, armR = { move = { 0.7, 0, 0 }, beats = 4 }, armL = { move = { -0.7, 0, 0 }, beats = 4 }, mane = { turn = { 0, 0, 360 } }, head = { turn = { -20, 0, 0 } }, body = { move = { 0, 0.7, 0 }, beats = 4 } }, -- roars a polka
}

-- out of an egg --------------------------------------------------------------------------------------
C.Pulcino = { -- a chick that lives in its clock
	make = function(b)
		local wood, dark, roof, y = rgb(196, 122, 66), rgb(130, 74, 42), rgb(214, 70, 74), rgb(255, 226, 92)
		b:box(3.6, 3.6, 2.4, 0, 2.6, 0.1, wood):tri(4.7, 1.9, 2.8, 0, 5.3, 0.1, wood):box(3.9, 0.5, 3.2, 1.25, 5.6, 0.1, roof, { r = { 0, 0, -39 } }):box(3.9, 0.5, 3.2, -1.25, 5.6, 0.1, roof, { r = { 0, 0, 39 } })
		for i = -1, 1 do
			b:ball(1, 0.5, 3.3, i * 1.2, 6.75 - math.abs(i) * 0.95, 0.1, WHITE, { r = { 0, 0, -i * 36 } })
		end
		b:box(3.9, 0.3, 2.7, 0, 0.95, 0.1, dark)
		-- the clock is its face
		b:tube(3, 0.3, 0, 2.6, -1.15, dark, { r = { 90, 0, 0 } }):tube(2.7, 0.36, 0, 2.6, -1.18, rgb(255, 248, 230), { r = { 90, 0, 0 } })
		round(12, function(c, s, i)
			b:ball(if i % 3 == 0 then 0.24 else 0.14, if i % 3 == 0 then 0.24 else 0.14, 0.12, c * 1.15, 2.6 + s * 1.15, -1.38, dark, { fine = true })
		end)
		b:eyes(0.52, 2.8, -1.36, 0.72, { iris = rgb(120, 80, 40) }):smile(2.12, -1.42, 0.5):cheeks(0.86, 2.3, -1.38, 0.34)
		b:at("hand", 0, 2.6, -1.6):box(0.14, 1, 0.1, 0, 3.1, -1.6, RED):ball(0.26, 0.26, 0.2, 0, 2.6, -1.6, RED)
		-- somebody at the door
		b:at("body"):box(1.7, 1.3, 0.2, 0, 4.9, -1.32, INK):at("doorR", 0.85, 4.9, -1.35):box(0.85, 1.3, 0.16, 1.24, 4.9, -1.6, roof, { r = { 0, 62, 0 } }):at("doorL", -0.85, 4.9, -1.35):box(0.85, 1.3, 0.16, -1.24, 4.9, -1.6, roof, { r = { 0, -62, 0 } })
		b:at("chick", 0, 4.8, -1):ball(1.6, 1.5, 1.5, 0, 4.95, -1.7, y):eyes(0.36, 5.15, -2.3, 0.44):tri(0.44, 0.4, 0.44, 0, 4.86, -2.5, rgb(255, 150, 50), { r = { -90, 0, 0 } }):cheeks(0.56, 4.8, -2.3, 0.26):ball(0.4, 0.8, 0.8, 0.8, 4.75, -1.6, rgb(255, 196, 50), { two = true })
		b:tuft({ "chick", 0, 4.95, -1.7 }, 0, 86, 0.5, rgb(255, 160, 50))
		-- pine cones
		sides("coneR", "coneL", function(g, d)
			b:at(g, d * 1.25, 0.9, 0.7):box(0.08, 0.6, 0.08, d * 1.95, 2, 0.4, GOLD):ball(0.7, 1.1, 0.7, d * 2.1, 1.2, 0.4, dark):ball(0.6, 0.3, 0.6, d * 2.1, 1.6, 0.4, rgb(160, 100, 60)):ball(0.72, 0.24, 0.72, d * 2.1, 1.1, 0.4, rgb(160, 100, 60), { fine = true })
		end)
		b:at("body"):ball(0.9, 0.5, 0.3, 1.45, 4.1, -1.2, LEAF, { two = true, r = { 0, 0, 30 } }):ball(0.34, 0.34, 0.3, 1.2, 4, -1.3, RED, { two = true })
		b:feet(0.9, -0.3, 1, 1.6, rgb(255, 160, 50)):toes(rgb(255, 200, 100))
	end,
	idle = { bob = { 0.08, 3.1 }, body = { "z", 4, 3.1 }, hand = { spin = -60, axis = "z" }, chick = { "z", 9, 3.1 }, coneR = { "z", 14, 3.1 }, coneL = { "z", 14, 3.1 } },
	special = { time = 1.8, chick = { move = { 0, 0, -1.7 }, beats = 3 }, hand = { turn = { 0, 0, -1080 } }, body = { turn = { 0, 0, 6 }, beats = 6 } }, -- cuckoo, cuckoo, cuckoo!
}
C.Gufetto = { -- an owl that is a book. Or the other way round
	make = function(b)
		local f, light, cover, page, gold = rgb(150, 104, 190), rgb(232, 210, 250), rgb(64, 96, 190), rgb(255, 246, 224), GOLD
		b:ball(3.3, 4, 3, 0, 2.5, 0.1, f):ball(2.4, 2.7, 1.4, 0, 2, -0.95, light)
		for i = 0, 2 do
			for k = -1, 1 do
				b:dot("body", k * (17 - i * 2), -2 - i * 17, 0.44, 0.34, rgb(196, 160, 226))
			end
		end
		b:at("head", 0, 4, 0):ball(3.9, 3.1, 3.1, 0, 4.9, 0, f):tri(1, 1.3, 0.6, 1.4, 6.3, -0.1, f, { two = true, r = { 0, 0, -26 } }):tri(0.5, 0.7, 0.3, 1.38, 6.22, -0.34, PINK, { two = true, fine = true, r = { 0, 0, -26 } })
		b:ball(1.9, 1.9, 0.6, 0.86, 5, -1.28, light, { two = true }):eyes(0.84, 5, -1.55, 1.25, { iris = rgb(255, 170, 40) }):tri(0.6, 0.7, 0.5, 0, 4.4, -1.85, rgb(255, 176, 60), { r = { 14, 0, 180 } }):cheeks(1.5, 4.25, -1.25, 0.5)
		-- glasses
		sides("head", "head", function(_, d)
			round(12, function(c, s)
				b:ball(0.2, 0.2, 0.2, d * 0.86 + c * 0.98, 5 + s * 0.98, -1.72, gold, { fine = true })
			end)
		end)
		b:box(0.3, 0.14, 0.14, 0, 5.1, -1.95, gold, { fine = true })
		-- a very clever hat
		b:tube(2.1, 0.7, 0, 6.5, 0, cover):box(3.2, 0.24, 3.2, 0, 6.95, 0, cover, { r = { 0, 45, 0 } }):ball(0.3, 0.3, 0.3, 0, 7.1, 0, gold)
		b:at("tassel", 1.7, 7, -0.6):box(1.8, 0.08, 0.08, 0.85, 7.1, -0.4, gold, { r = { 0, 24, 0 } }):tube(0.1, 1, 1.7, 6.6, -0.75, gold):ball(0.36, 0.6, 0.36, 1.7, 6, -0.75, gold)
		-- wings that can be read
		sides("wingR", "wingL", function(g, d)
			b:at(g, d * 1.4, 3, 0.6):box(3, 3.4, 0.24, d * 2.9, 2.9, 0.75, cover, { r = { 0, d * -24, 0 } }):box(2.8, 3.1, 0.36, d * 2.8, 2.9, 0.5, page, { r = { 0, d * -24, 0 } }):box(2.7, 3, 0.2, d * 2.7, 2.9, 0.24, page, { r = { 0, d * -32, 0 } })
			for i = 0, 4 do
				b:box(1.9 - (i % 2) * 0.5, 0.12, 0.08, d * 2.72, 3.9 - i * 0.48, 0.12, rgb(130, 120, 150), { fine = true, r = { 0, d * -32, 0 } })
			end
			b:box(0.6, 0.6, 0.1, d * 4, 4.2, 1.36, gold, { fine = true, r = { 0, d * -24, 0 } })
		end)
		b:at("tail", 0, 1.4, 1.4):box(0.7, 2.4, 0.12, 0, 0.9, 1.7, RED, { r = { 20, 0, 0 } })
		b:feet(0.75, -0.6, 1, 1.4, rgb(255, 176, 60)):toes(rgb(255, 220, 140))
	end,
	idle = { bob = { 0.12, 2 }, head = { "y", 18, 1 }, wingR = { "y", 14, 2 }, wingL = { "y", -14, 2 }, tassel = { "z", 14, 2.6 }, tail = { "z", 8, 2 } },
	special = { time = 1.9, body = { move = { 0, 2, 0 } }, wingR = { turn = { 0, 60, 0 }, beats = 6 }, wingL = { turn = { 0, -60, 0 }, beats = 6 }, head = { turn = { 0, 360, 0 } } }, -- reads itself aloud
}
C.Volpina = { -- a fox with a light inside
	make = function(b)
		local o, white, dark, glow, wood = rgb(255, 128, 56), rgb(255, 246, 232), rgb(92, 44, 60), rgb(255, 206, 96), rgb(150, 50, 60)
		b:tube(2.5, 0.4, 0, 1, 0, wood):tube(2.2, 0.3, 0, 1.3, 0, GOLD):ball(3.8, 3.4, 3.8, 0, 2.8, 0, glow, { m = "Neon" }):tube(2.5, 0.4, 0, 4.4, 0, wood)
		for i = 0, 5 do
			local y = 1.6 + i * 0.48
			b:tube(3.86 * math.sqrt(math.max(0.05, 1 - ((y - 2.8) / 1.74) ^ 2)), 0.12, 0, y, 0, rgb(236, 96, 60))
		end
		b:box(1.2, 1.2, 0.2, 0, 2.8, -1.86, rgb(255, 246, 214), { r = { 0, 0, 45 } }):ball(0.5, 0.7, 0.2, 0, 2.85, -1.98, rgb(236, 96, 60)):ball(0.26, 0.4, 0.2, 0, 2.76, -2.04, GOLD, { m = "Neon" })
		b:at("head", 0, 4.6, 0):ball(3.7, 2.8, 2.9, 0, 5.7, -0.1, o):ball(1.6, 1.1, 1.6, 0, 5.2, -1.5, white):ball(1.5, 1.3, 0.8, 1.2, 5.2, -0.9, white, { two = true }):ball(0.46, 0.36, 0.34, 0, 5.45, -2.28, INK, { keep = true }):ball(0.6, 0.3, 0.24, 0, 4.92, -2.12, MOUTH, { keep = true })
		b:eyes(0.88, 6, -1.32, 0.98, { iris = rgb(90, 190, 130) }):lashes(0.88, 6, -1.32, 0.98):brows(0.88, 6.72, -1.28, 0.75, dark, 14):cheeks(1.3, 5.45, -1.3, 0.45)
		b:tri(1.4, 1.9, 0.6, 1.25, 7.5, 0, o, { two = true, r = { 0, 0, -14 } }):tri(0.8, 1.1, 0.3, 1.22, 7.3, -0.26, white, { two = true, r = { 0, 0, -14 } }):tri(0.6, 0.7, 0.64, 1.42, 8.1, 0, dark, { two = true, r = { 0, 0, -14 } }):tuft("head", 0, 76, 0.7, white)
		-- the tail is the flame
		b:at("tail", 0, 1.8, 1.7):ball(1.1, 1.1, 2, 0, 1.7, 2.4, o, { r = { -20, 0, 0 } }):ball(1.7, 2.2, 1.7, 0, 3, 3.3, o):ball(1.6, 2.1, 1.6, 0, 4.4, 3.4, rgb(255, 170, 70), { m = "Neon" }):ball(1.1, 1.7, 1.1, 0, 5.5, 3.3, GOLD, { m = "Neon" }):ball(0.6, 1.1, 0.6, 0.1, 6.5, 3.2, rgb(255, 246, 200), { m = "Neon" })
		b:at("sparks", 0, 4, 0)
		round(5, function(c, s, i)
			b:ball(0.24, 0.24, 0.24, c * 3, 3 + i * 0.7, s * 3, GOLD, { m = "Neon" })
		end)
		sides("armR", "armL", function(g, d)
			b:at(g, d * 1.5, 3.8, -0.4):ball(0.75, 1.9, 0.8, d * 1.85, 3.1, -0.9, o, { r = { 24, 0, d * 14 } }):ball(0.8, 0.7, 0.85, d * 1.95, 2.3, -1.3, dark)
		end)
		b:feet(0.8, -0.3, 1.1, 1.7, dark):toes(rgb(150, 90, 100))
	end,
	idle = { bob = { 0.14, 2 }, head = { "z", 6, 1.3 }, tail = { "z", 14, 2 }, sparks = { spin = 50 }, armR = { "x", 9, 2 }, armL = { "x", 9, 2, 2 } },
	special = { time = 1.8, body = { move = { 0, 1.8, 0 }, turn = { 0, 360, 0 } }, tail = { turn = { 0, 0, 40 }, beats = 4 }, sparks = { turn = { 0, 1080, 0 }, move = { 0, 1.5, 0 } } }, -- a little firework
}
C.Pavone = { -- a peacock with a fan for every occasion
	make = function(b)
		local teal, deep, belly, gold = rgb(30, 178, 190), rgb(28, 96, 180), rgb(130, 236, 220), GOLD
		b:at("fan", 0, 2.4, 1.1)
		for i = -4, 4 do
			local a = rad(i * 21)
			local function out(r: number): (number, number)
				return sin(a) * r, 2.5 + cos(a) * r
			end
			local x, y = out(3)
			b:box(1.35, 4, 0.2, x, y, 1.2 + (i % 2) * 0.12, if i % 2 == 0 then rgb(64, 190, 120) else rgb(110, 120, 230), { r = { 0, 0, -i * 21 } })
			x, y = out(2.9)
			b:box(0.16, 4.4, 0.1, x, y, 1.02, gold, { r = { 0, 0, -i * 21 }, fine = true })
			x, y = out(5.1)
			b:ball(1.75, 1.9, 0.4, x, y, 1.15, if i % 2 == 0 then rgb(110, 120, 230) else rgb(64, 190, 120), { r = { 0, 0, -i * 21 } }):ball(1.2, 1.3, 0.4, x, y, 1.04, gold):ball(0.8, 0.85, 0.4, x, y, 0.94, CYAN, { m = "Neon" }):ball(0.44, 0.48, 0.4, x, y, 0.84, deep)
			x, y = out(3.7)
			b:ball(0.5, 0.5, 0.24, x, y, 0.98, PINK, { fine = true })
		end
		b:at("body"):ball(2.8, 3.3, 2.9, 0, 2.4, 0, teal):ball(2, 2.3, 1.2, 0, 2.1, -0.95, belly):tube(1.6, 0.5, 0, 2.4, 1.2, gold, { r = { 90, 0, 0 } })
		for i = 0, 2 do
			for k = -1, 1 do
				b:dot("body", k * (16 - i * 2), -6 - i * 17, 0.4, 0.3, rgb(60, 196, 196))
			end
		end
		b:at("head", 0, 3.4, -0.2):ball(1.5, 2.2, 1.5, 0, 4.2, -0.3, deep):ball(2.7, 2.4, 2.4, 0, 5.6, -0.45, deep):ball(1.5, 1.6, 0.6, 0.7, 5.7, -1.3, WHITE, { two = true }):eyes(0.7, 5.75, -1.55, 0.98, { iris = rgb(30, 160, 150) }):lashes(0.7, 5.75, -1.55, 0.98):tri(0.6, 0.9, 0.5, 0, 5.15, -2, rgb(255, 176, 60), { r = { -70, 0, 0 } }):cheeks(1.05, 5.1, -1.4, 0.42)
		for i = -1, 1 do
			b:tube(0.12, 1.1, i * 0.4, 7.2, -0.4, gold, { r = { 0, 0, -i * 24 } }):ball(0.44, 0.44, 0.44, i * 0.66, 7.8, -0.4, if i == 0 then CYAN else PINK, { m = "Neon" })
		end
		b:tube(1.9, 0.24, 0, 3.6, -0.25, gold):ball(0.5, 0.5, 0.3, 0, 3.4, -1.3, RED, { m = "Neon" })
		-- a hand fan, too
		sides("armR", "armL", function(g, d)
			b:at(g, d * 1.3, 3.1, 0):ball(0.6, 1.8, 1.3, d * 1.65, 2.6, 0, deep, { r = { 0, 0, d * 20 } })
		end)
		b:at("armR")
		for i = -2, 2 do
			b:tri(0.6, 1.5, 0.12, 2.3 + i * 0.34, 3 - math.abs(i) * 0.12, -1.1, if i % 2 == 0 then RED else WHITE, { r = { 0, 0, 180 - i * 18 } })
		end
		b:tube(0.2, 0.8, 2.3, 2, -1.1, gold)
		b:feet(0.7, -0.2, 1, 1.5, rgb(255, 176, 60)):toes(rgb(255, 220, 140))
	end,
	idle = { bob = { 0.1, 2.2 }, fan = { "z", 5, 1.5 }, head = { "y", 12, 1.2 }, armR = { "x", 16, 5 }, armL = { "z", 8, 2.2 } },
	special = { time = 2, fan = { turn = { 0, 0, 360 } }, body = { move = { 0, 1.2, 0 } }, head = { turn = { -16, 0, 0 } } }, -- ta-daaa
}

-- trophies ----------------------------------------------------------------------------------------------
C.Castoro = { -- a beaver that nails it
	make = function(b)
		local f, light, dark, helmet = rgb(166, 104, 62), rgb(230, 184, 132), rgb(104, 62, 42), rgb(255, 200, 40)
		b:ball(3.7, 3.7, 3.3, 0, 2.4, 0.1, f):ball(2.7, 2.7, 1.5, 0, 2.2, -0.95, light)
		b:at("head", 0, 3.8, 0):ball(3.6, 2.9, 3, 0, 4.9, -0.1, f):ball(1.1, 0.9, 1, 0.42, 4.45, -1.5, light, { two = true }):ball(0.66, 0.44, 0.4, 0, 4.85, -1.92, INK, { keep = true }):box(0.4, 0.7, 0.24, 0.21, 3.95, -1.72, WHITE, { two = true, keep = true }):eyes(0.9, 5.2, -1.42, 0.95, { iris = rgb(110, 64, 30) }):brows(0.9, 5.92, -1.4, 0.9, dark, -8):cheeks(1.4, 4.55, -1.3, 0.5):freckles(0.5, 4.4, -1.98, dark):ball(0.8, 0.8, 0.5, 1.7, 5.7, 0.1, dark, { two = true })
		b:ball(3.5, 1.9, 3.1, 0, 6, 0, helmet):ball(4, 0.3, 3.8, 0, 5.85, -0.25, helmet):box(0.5, 0.4, 3, 0, 6.8, 0, rgb(255, 232, 130), { fine = true }):tube(0.8, 0.3, 0, 6.35, -1.45, WHITE, { r = { 76, 0, 0 } }):tube(0.6, 0.34, 0, 6.35, -1.48, rgb(255, 246, 190), { m = "Neon", r = { 76, 0, 0 } })
		b:at("body"):tube(3.7, 0.5, 0, 1.5, 0.05, dark):box(0.8, 0.6, 0.3, 0, 1.5, -1.75, GOLD):box(0.9, 0.9, 0.5, 1.35, 1.25, -1.25, rgb(196, 130, 70), { r = { 0, -40, 0 } }):tube(0.2, 1, 1.3, 1.9, -1.35, RED, { fine = true }):tube(0.2, 1.1, 1.55, 1.9, -1.1, STEEL, { fine = true })
		b:plaster("body", -60, 30, 0.8, { roll = 30 })
		-- the tail: a hammer
		b:at("tail", 0, 1.4, 1.4):tube(0.7, 3.4, 0, 1.9, 2.9, rgb(222, 170, 100), { r = { 66, 0, 0 } }):tube(0.76, 0.3, 0, 1.4, 1.9, RED, { r = { 66, 0, 0 }, fine = true }):box(1.3, 1.5, 1.3, 0, 2.7, 4.6, STEEL, { r = { 66, 0, 0 } }):tube(1.8, 1, 0, 3.9, 4.1, STEEL, { r = { -24, 0, 0 } }):tube(1.9, 0.24, 0, 4.4, 3.88, rgb(230, 236, 246), { r = { -24, 0, 0 } }):tri(1.2, 1.4, 0.6, 0, 1.6, 5.1, STEEL, { r = { 156, 0, 0 } })
		sides("armR", "armL", function(g, d)
			b:at(g, d * 1.6, 3.3, 0):ball(0.95, 2, 0.95, d * 2, 2.6, -0.3, f, { r = { 14, 0, d * 24 } }):ball(0.95, 0.85, 0.95, d * 2.3, 1.75, -0.6, helmet)
		end)
		b:at("armR"):box(0.5, 0.5, 3.2, 2.4, 1.7, -0.9, rgb(222, 170, 100)):ball(0.4, 0.4, 0.1, 2.4, 1.7, -2.52, rgb(180, 120, 60), { fine = true })
		b:feet(1, -0.2, 1.4, 2, dark):toes(light)
	end,
	idle = { bob = { 0.1, 2.6 }, head = { "z", 5, 1.4 }, tail = { "x", 14, 2.6 }, armR = { "x", 12, 2.6 }, armL = { "x", 12, 2.6, 3 } },
	special = { time = 1.7, tail = { turn = { -60, 0, 0 }, beats = 5 }, body = { move = { 0, 0.5, 0 }, beats = 5 }, head = { turn = { 12, 0, 0 }, beats = 5 } }, -- bonk, bonk, bonk
}
C.Procione = { -- a raccoon detective and his very big lens
	make = function(b)
		local g, light, dark, coat, brass = rgb(140, 148, 168), rgb(226, 230, 240), rgb(60, 60, 84), rgb(196, 150, 96), rgb(226, 170, 70)
		b:ball(3.3, 3.5, 3, 0, 2.3, 0.1, coat):box(0.16, 2.5, 0.2, 0, 2.2, -1.42, rgb(150, 106, 60), { fine = true }):tri(1.1, 1.2, 0.3, 0.6, 3.3, -1.32, rgb(222, 180, 124), { two = true, r = { -14, 0, 160 } })
		for i = 0, 2 do
			b:tube(0.26, 0.14, 0.4, 2.7 - i * 0.62, -1.46, INK, { two = true, fine = true, r = { 90, 0, 0 } })
		end
		b:tube(3.36, 0.36, 0, 1.6, 0.1, rgb(130, 90, 52)):box(0.5, 0.5, 0.2, 0, 1.6, -1.58, brass)
		b:at("head", 0, 3.8, 0):ball(3.8, 2.9, 2.9, 0, 5, -0.1, g):ball(1.6, 1.1, 1.3, 0, 4.4, -1.45, light):ball(1.7, 1, 0.8, 0.95, 5, -1.25, dark, { two = true, r = { 0, -14, -16 } }):ball(1.3, 0.5, 0.6, 0.9, 5.75, -1.2, light, { two = true, r = { 0, 0, -14 } }):ball(0.5, 0.38, 0.34, 0, 4.68, -2.1, INK, { keep = true }):ball(0.6, 0.3, 0.24, 0, 4.12, -1.98, MOUTH, { keep = true })
		b:eyes(0.88, 5.1, -1.5, 0.92, { iris = rgb(80, 170, 210) }):tri(1, 1, 0.5, 1.4, 6.3, 0, g, { two = true, r = { 0, 0, -24 } }):tri(0.5, 0.56, 0.3, 1.36, 6.2, -0.2, light, { two = true, fine = true, r = { 0, 0, -24 } }):cheeks(1.45, 4.4, -1.2, 0.44)
		-- the hat with two peaks
		b:ball(2.9, 1.7, 2.7, 0, 6.35, 0, coat):ball(1.9, 0.24, 1.7, 0, 6, -1.3, coat, { r = { -12, 0, 0 } }):ball(1.9, 0.24, 1.7, 0, 6, 1.3, coat, { r = { 12, 0, 0 } }):tube(2.8, 0.34, 0, 6.1, 0, rgb(130, 90, 52)):bow(0, 7.2, 0, 1.1, rgb(130, 90, 52))
		for i = -1, 1 do
			b:box(0.08, 1.3, 2.4, i * 0.8, 6.5, 0, rgb(222, 180, 124), { fine = true })
		end
		b:at("tail", 0, 1.4, 1.4)
		for i = 0, 5 do
			b:ball(1.5 - math.abs(i - 2) * 0.12, 1.45, 1.3, 0, 1.3 + i * 0.62, 2 + sin(i * 0.55) * 1.1, if i % 2 == 0 then g else dark)
		end
		sides("armR", "armL", function(q, d)
			b:at(q, d * 1.4, 3.2, 0):ball(0.9, 1.9, 0.9, d * 1.85, 2.7, -0.5, coat, { r = { 34, 0, d * 24 } }):ball(0.8, 0.8, 0.8, d * 2.05, 2.1, -1.2, dark)
		end)
		-- the lens, with what he is looking for in it
		b:at("armR"):tube(0.4, 1.7, 2.3, 2.3, -1.4, rgb(130, 90, 52), { r = { 0, 0, -14 } }):tube(2.6, 0.3, 2.75, 4.2, -1.4, brass, { r = { 90, 0, 0 } }):tube(2.2, 0.36, 2.75, 4.2, -1.4, CYAN, { m = "Glass", t = 0.25, r = { 90, 0, 0 } }):ball(0.9, 0.4, 0.1, 2.3, 4.7, -1.62, WHITE, { t = 0.3, r = { 0, 0, 34 } })
		b:ball(0.4, 0.5, 0.1, 2.9, 4, -1.62, dark, { fine = true })
		for i = -1, 1 do
			b:ball(0.2, 0.24, 0.1, 2.9 + i * 0.22, 4.38 - math.abs(i) * 0.06, -1.62, dark, { fine = true })
		end
		b:feet(0.85, -0.2, 1.1, 1.7, dark):toes(light)
	end,
	idle = { bob = { 0.1, 2 }, head = { "z", 8, 1.1 }, tail = { "y", 20, 1.8 }, armR = { "z", 8, 1.4 }, armL = { "x", 12, 2 } },
	special = { time = 1.9, armR = { turn = { 0, 40, 0 }, beats = 2 }, head = { turn = { 14, 24, 0 }, beats = 2 }, body = { move = { 0, 0.6, -1 }, beats = 2 }, tail = { turn = { 0, 40, 0 }, beats = 4 } }, -- a clue!
}
C.Ghepardo = { -- a cheetah on a board
	make = function(b)
		local y, light, spot, deck, wheel_ = rgb(255, 200, 84), rgb(255, 240, 204), rgb(80, 50, 50), rgb(64, 204, 190), rgb(255, 104, 150)
		b:at("board", 0, 0.8, 0):box(2.3, 0.3, 5.4, 0, 0.95, 0.1, deck):box(2.3, 0.3, 1.2, 0, 1.18, -2.95, deck, { r = { 24, 0, 0 } }):box(2.3, 0.3, 1.2, 0, 1.18, 3.15, deck, { r = { -24, 0, 0 } }):box(0.5, 0.32, 5.4, 0, 0.96, 0.1, GOLD)
		for _, z in { -1.7, 1.9 } do
			b:tube(0.8, 0.5, 0.9, 0.42, z, wheel_, { two = true, r = { 0, 0, 90 } }):tube(0.34, 0.56, 0.9, 0.42, z, WHITE, { two = true, r = { 0, 0, 90 }, fine = true }):box(1.6, 0.2, 0.4, 0, 0.6, z, STEEL)
		end
		b:at("body"):ball(2.7, 2.9, 2.8, 0, 3, 0.4, y):ball(1.9, 2.1, 1.2, 0, 2.8, -0.55, light)
		for _, q in { { 80, 20 }, { 100, -4 }, { 118, 28 }, { 136, 4 }, { 158, 30 }, { 160, -14 }, { 92, 44 } } do
			b:dot("body", q[1], q[2], 0.42, 0.42, spot, { two = true })
		end
		b:at("head", 0, 4.2, 0):ball(3.4, 2.7, 2.7, 0, 5.4, -0.3, y):ball(1.5, 1, 1, 0, 4.9, -1.45, light):ball(0.48, 0.36, 0.3, 0, 5.2, -1.95, spot, { keep = true }):smile(4.6, -1.84, 0.66):eyes(0.84, 5.65, -1.45, 0.95, { iris = rgb(240, 130, 40) }):brows(0.84, 6.34, -1.4, 0.8, spot, -14):ball(1, 1, 0.6, 1.35, 6.6, 0, y, { two = true }):ball(0.56, 0.56, 0.3, 1.35, 6.6, -0.28, light, { two = true }):cheeks(1.32, 5, -1.3, 0.42)
		b:box(0.14, 1, 0.1, 0.52, 4.98, -1.72, spot, { two = true, keep = true, fine = true, r = { 0, 0, -10 } })
		for _, q in { { 70, 34 }, { 100, 20 }, { 126, 44 }, { 150, 16 }, { 110, -8 } } do
			b:dot("head", q[1], q[2], 0.34, 0.34, spot, { two = true })
		end
		-- a cap the wrong way round and headphones round the neck
		b:ball(3.1, 1.5, 2.7, 0, 6.35, 0, wheel_):ball(1.8, 0.24, 1.6, 0, 6.2, 1.5, wheel_, { r = { 10, 0, 0 } }):ball(0.4, 0.3, 0.4, 0, 7.1, 0, WHITE):tube(2.6, 0.3, 0, 4.1, 0.1, INK):tube(1, 0.5, 1.3, 4, -0.5, deck, { two = true, r = { 90, 30, 0 } })
		b:at("tail", 0, 2.2, 1.6):ball(0.65, 0.65, 1.9, 0, 2.3, 2.4, y):ball(0.65, 1.6, 0.65, 0, 3.2, 3.2, y):tube(0.7, 0.24, 0, 3.2, 3.2, spot, { fine = true }):ball(0.7, 0.9, 0.7, 0, 4.2, 3.2, spot)
		sides("armR", "armL", function(g, d)
			b:at(g, d * 1.2, 3.7, 0.2):ball(0.8, 2, 0.8, d * 2, 3.7, 0.2, y, { r = { 0, 0, d * 66 } }):ball(0.8, 0.8, 0.8, d * 2.9, 4.1, 0.2, light):tube(0.86, 0.3, d * 2.4, 3.9, 0.2, deck, { fine = true, r = { 0, 0, d * -24 } })
		end)
		sides("kneeR", "kneeL", function(g, d)
			b:at(g, d * 0.8, 2, 0.3):ball(1, 1.5, 1.1, d * 0.85, 1.8, 0.2 - d * 0.9, y):ball(1, 0.7, 1.7, d * 0.85, 1.4, -0.1 - d * 0.9, WHITE):ball(1.04, 0.3, 1.74, d * 0.85, 1.2, -0.1 - d * 0.9, wheel_)
		end)
	end,
	idle = { bob = { 0.06, 3 }, body = { "z", 5, 1.8 }, head = { "z", 5, 1.8, 1 }, tail = { "y", 26, 2.4 }, armR = { "z", 12, 1.8 }, armL = { "z", 12, 1.8 }, board = { "y", 5, 1.8 } },
	special = { time = 1.5, body = { move = { 0, 3.2, 0 } }, board = { turn = { 0, 0, 360 }, move = { 0, -0.4, 0 } }, armR = { turn = { 0, 0, 40 } }, armL = { turn = { 0, 0, -40 } } }, -- kickflip
}
C.Fenice = { -- a phoenix that rises from the oven, 45 minutes at 200 degrees
	make = function(b)
		local iron, dark, fire, hot, white = rgb(70, 66, 92), rgb(44, 40, 62), rgb(255, 96, 40), rgb(255, 200, 60), rgb(255, 244, 190)
		b:box(3.9, 3.3, 3, 0, 2.2, 0.2, iron):box(4.2, 0.4, 3.3, 0, 3.95, 0.2, dark):box(4.1, 0.34, 3.2, 0, 0.75, 0.2, dark):box(2.9, 1.7, 0.2, 0, 1.95, -1.36, GOLD):box(2.6, 1.4, 0.24, 0, 1.95, -1.4, rgb(120, 30, 30)):tube(0.24, 2.6, 0, 3, -1.62, STEEL, { r = { 0, 0, 90 } })
		for i = -2, 2 do
			b:tri(0.7, 0.9 + (i % 2) * 0.4, 0.2, i * 0.5, 1.75 + (i % 2) * 0.18, -1.5, if i % 2 == 0 then fire else hot, { m = "Neon" })
			b:tube(0.44, 0.24, i * 0.75, 3.5, -1.36, if i == 0 then RED else STEEL, { r = { 90, 0, 0 } }):box(0.08, 0.3, 0.28, i * 0.75, 3.55, -1.4, INK, { fine = true, r = { 0, 0, i * 30 } })
		end
		for _, x in { 1.2, -1.2 } do
			b:tube(1.3, 0.16, x, 4.2, 1.1, fire, { m = "Neon" })
		end
		b:at("bird", 0, 4.1, 0):ball(2.8, 2.8, 2.6, 0, 5, 0, fire):ball(1.9, 1.9, 1, 0, 4.9, -0.95, hot)
		for i = 0, 1 do
			for k = -1, 1 do
				b:dot({ "bird", 0, 5, 0 }, k * 18, 2 - i * 18, 0.44, 0.34, rgb(255, 160, 50))
			end
		end
		b:at("head", 0, 6, 0):ball(3, 2.7, 2.7, 0, 7.3, -0.2, fire):ball(1.7, 1.6, 0.6, 0.74, 7.35, -1.2, hot, { two = true }):eyes(0.76, 7.4, -1.45, 1.05, { iris = rgb(200, 50, 60) }):lashes(0.76, 7.4, -1.45, 1.05):brows(0.76, 8.16, -1.36, 0.95, rgb(180, 40, 50), -14):tri(0.7, 1, 0.6, 0, 6.8, -1.9, GOLD, { r = { -76, 0, 0 } }):cheeks(1.2, 6.75, -1.3, 0.42)
		b:at("crest", 0, 8.4, 0)
		for i = -2, 2 do
			b:ball(0.6, 1.9 - math.abs(i) * 0.36, 0.6, i * 0.42, 9.1 - math.abs(i) * 0.2, 0, if i % 2 == 0 then hot else fire, { m = "Neon", r = { 0, 0, -i * 17 } })
		end
		sides("wingR", "wingL", function(g, d)
			b:at(g, d * 1.2, 5.4, 0.2)
			for i = 0, 4 do
				local a = rad(58 - i * 27)
				local l = 3.3 - i * 0.32
				b:ball(l, 0.95, 0.4, d * (1.3 + cos(a) * l * 0.46), 5.5 + sin(a) * l * 0.46, 0.3 + i * 0.06, ({ fire, rgb(255, 140, 40), hot, rgb(255, 140, 40), fire })[i + 1], { r = { 0, 0, d * math.deg(a) } })
				b:ball(0.6, 0.5, 0.42, d * (1.3 + cos(a) * l * 0.88), 5.5 + sin(a) * l * 0.88, 0.28 + i * 0.06, white, { m = "Neon" })
			end
		end)
		b:at("tail", 0, 4.6, 1.2)
		for i = -1, 1 do
			b:ball(0.7, 0.6, 3, i * 0.7, 5, 2.4, if i == 0 then hot else fire, { r = { 24, i * 16, 0 } }):ball(0.8, 0.8, 0.8, i * 1.15, 5.7, 3.8, white, { m = "Neon" })
		end
		-- a mitten for the hot things
		b:at("body"):ball(0.7, 1.1, 0.4, 2.15, 2.6, -0.5, RED, { r = { 0, 0, 10 } }):tube(0.76, 0.24, 2.1, 3.15, -0.5, WHITE, { fine = true }):tube(0.7, 1.6, -1.4, 5, 1.3, iron):tube(0.9, 0.2, -1.4, 5.8, 1.3, dark)
		b:feet(1.2, 0, 1.2, 1.7, dark):toes(GOLD)
	end,
	idle = { bob = { 0.06, 2.4 }, bird = { "z", 4, 2.4 }, head = { "z", 6, 1.3 }, crest = { "z", 9, 5 }, wingR = { "z", 16, 3 }, wingL = { "z", -16, 3 }, tail = { "y", 14, 2.4 } },
	special = { time = 2, bird = { move = { 0, 2.6, 0 } }, head = { move = { 0, 2.6, 0 }, turn = { -16, 0, 0 } }, crest = { move = { 0, 3.2, 0 }, turn = { 0, 360, 0 } }, wingR = { move = { 0, 2.6, 0 }, turn = { 0, 0, 50 }, beats = 5 }, wingL = { move = { 0, 2.6, 0 }, turn = { 0, 0, -50 }, beats = 5 }, tail = { move = { 0, 2.6, 0 } }, body = { turn = { 0, 0, 4 }, beats = 8 } }, -- rises again, golden brown
}

-- fusions ------------------------------------------------------------------------------------------------
C.Camperella = { -- a turtle that brought its home, its garden and its lamp
	make = function(b)
		local skin, van, cream, dark = rgb(150, 222, 130), rgb(255, 150, 90), rgb(255, 246, 226), rgb(70, 90, 130)
		b:ball(4.2, 1.5, 5, 0, 1.4, 0.4, rgb(250, 238, 184))
		b:at("van", 0, 1.8, 0.5):box(4.2, 1.9, 5, 0, 2.7, 0.5, van):box(4.2, 1.5, 5, 0, 4.2, 0.5, cream):tube(4.2, 5, 0, 4.9, 0.5, cream, { r = { 90, 0, 0 } }):box(4.3, 0.24, 5.1, 0, 3.6, 0.5, WHITE)
		for _, d in { 1, -1 } do
			b:box(0.2, 1, 1.3, d * 2.1, 4.4, -0.7, dark):box(0.24, 0.8, 1.1, d * 2.1, 4.4, -0.7, CYAN, { m = "Glass" }):box(0.2, 1, 1.3, d * 2.1, 4.4, 1.6, dark):box(0.24, 0.8, 1.1, d * 2.1, 4.4, 1.6, rgb(255, 230, 140), { m = "Neon" })
			for i = 0, 3 do
				b:box(1.1, 0.14, 0.62, d * 2.55, 5.3, -0.7 + (i - 0.5) * 0.62, if i % 2 == 0 then RED else WHITE, { r = { 0, 0, d * -24 } })
			end
			b:tube(1.3, 0.4, d * 2.05, 1.7, 2, INK, { r = { 0, 0, 90 } }):tube(0.7, 0.46, d * 2.05, 1.7, 2, STEEL, { r = { 0, 0, 90 } })
			b:box(0.3, 0.4, 1.5, d * 2.25, 3.7, 1.6, rgb(150, 90, 50))
			for i = -1, 1 do
				b:ball(0.36, 0.44, 0.36, d * 2.3, 4.05, 1.6 + i * 0.44, ({ RED, GOLD, PINK })[i + 2], { fine = true })
			end
		end
		b:box(1.4, 2.3, 0.2, 0, 3.2, 3.02, rgb(214, 96, 60)):ball(0.24, 0.24, 0.24, 0.45, 3.1, 3.16, GOLD, { fine = true })
		-- on the roof: a rolled-up bed, a dish, and lights
		b:tube(0.9, 2.6, 0.2, 7.3, 1.7, rgb(110, 130, 220), { r = { 0, 0, 90 } }):tube(0.96, 0.2, 0.9, 7.3, 1.7, GOLD, { fine = true, r = { 0, 0, 90 } }):tube(0.96, 0.2, -0.5, 7.3, 1.7, GOLD, { fine = true, r = { 0, 0, 90 } }):tube(0.2, 0.8, -1.1, 7.2, -0.6, STEEL):ball(1.2, 0.4, 1.2, -1.1, 7.7, -0.6, WHITE, { r = { 0, 0, 34 } })
		round(10, function(c, s, i)
			b:ball(0.3, 0.3, 0.3, c * 2.2, 5.7, 0.5 + s * 2.6, ({ RED, GOLD, CYAN, PINK })[i % 4 + 1], { m = "Neon", fine = true })
		end)
		b:at("head", 0, 2, -2):ball(2.7, 2.4, 2.4, 0, 2.9, -3.1, skin):eyes(0.7, 3.35, -4, 0.95, { iris = rgb(200, 110, 50) }):lashes(0.7, 3.35, -4, 0.95):smile(2.4, -4.15, 0.95):cheeks(1.02, 2.7, -3.85, 0.45)
		b:ball(2.9, 0.24, 2.7, 0, 4.05, -2.9, rgb(250, 226, 160)):ball(1.7, 1.1, 1.6, 0, 4.3, -2.9, rgb(250, 226, 160)):tube(1.76, 0.3, 0, 4.2, -2.9, RED)
		for _, y in { 100, 135 } do
			b:dot("head", y, 14, 0.4, 0.4, rgb(110, 190, 96), { two = true })
		end
		b:at("tail", 0, 1.4, 3):tri(0.7, 1.1, 0.4, 0, 1.4, 3.4, skin, { r = { 90, 0, 0 } })
		for _, k in { { "legA", 1.7, -1.1 }, { "legB", -1.7, -1.1 }, { "legC", 1.7, 2.4 }, { "legD", -1.7, 2.4 } } do
			b:at(k[1], k[2], 1.2, k[3]):ball(1.4, 1.5, 1.6, k[2] * 1.08, 0.7, k[3], skin)
			for i = -1, 1 do
				b:ball(0.28, 0.26, 0.26, k[2] * 1.08 + i * 0.34, 0.22, k[3] - 0.72, cream, { fine = true })
			end
		end
	end,
	idle = { bob = { 0.05, 1.5 }, head = { "x", 8, 1.2 }, van = { "z", 2, 1.5 }, tail = { "y", 20, 3 } },
	special = { time = 1.8, van = { move = { 0, 0.8, 0 }, beats = 4 }, body = { turn = { 0, 0, 5 }, beats = 4 }, head = { turn = { -20, 0, 0 } } }, -- beep beep, holidays
}
C.Magufo = { -- an owl ghost out of a book of spells
	make = function(b)
		local ecto, deep, night, star, gold = rgb(216, 240, 255), rgb(130, 190, 255), rgb(84, 60, 170), rgb(255, 236, 120), GOLD
		b:ball(3.6, 3.6, 3.2, 0, 4, 0, ecto, { t = 0.1 }):ball(2.4, 2.2, 1.2, 0, 3.4, -1.05, deep, { t = 0.1 })
		round(6, function(c, s, i)
			b:at("hem" .. i % 2, 0, 2.6, 0):ball(1.2, 1.9, 1.2, c * 1.2, 2.1, s * 1.2, if i % 2 == 0 then ecto else deep, { t = 0.15 })
		end)
		b:at("head", 0, 5, 0):ball(4, 3.1, 3.2, 0, 6, 0, ecto, { t = 0.08 }):ball(2, 2, 0.6, 0.9, 6, -1.35, WHITE, { two = true }):eyes(0.88, 6, -1.62, 1.35, { iris = rgb(150, 90, 255) }):lashes(0.88, 6, -1.62, 1.35):tri(0.66, 0.76, 0.5, 0, 5.3, -1.95, gold, { r = { 14, 0, 180 } }):cheeks(1.55, 5.2, -1.35, 0.52, rgb(200, 170, 255)):tri(0.9, 1.2, 0.5, 1.7, 7.2, 0.1, deep, { two = true, r = { 0, 0, -34 } })
		-- the hat
		b:at("hat", 0, 7.2, 0):ball(4.3, 0.4, 4.1, 0, 7.4, 0, night):tube(2.5, 0.9, 0, 7.8, 0, night):tube(2, 0.9, 0, 8.55, 0.05, night, { r = { 6, 0, 0 } }):tube(1.4, 0.9, 0.1, 9.25, 0.15, night, { r = { 10, 0, -8 } }):tube(0.8, 0.8, 0.35, 9.9, 0.3, night, { r = { 14, 0, -26 } }):ball(0.6, 0.6, 0.6, 0.75, 10.2, 0.4, star, { m = "Neon" }):tube(2.56, 0.34, 0, 7.65, 0, gold):box(0.6, 0.6, 0.2, 0, 7.7, -1.26, star, { m = "Neon", r = { 0, 0, 45 } })
		for _, q in { { 0.5, 8.4, -0.95 }, { -0.45, 9, -0.6 }, { -0.75, 8.1, -0.95 } } do
			b:ball(0.24, 0.24, 0.16, q[1], q[2], q[3], star, { m = "Neon", fine = true })
		end
		-- pages fly round him
		b:at("pages", 0, 3.6, 0)
		round(5, function(c, s, i, deg)
			b:box(1.3, 1.6, 0.1, c * 3.7, 3.4 + (i % 2) * 1.2, s * 3.7, rgb(255, 246, 224), { spin = 90 - deg, r = { 14, 0, (i % 3 - 1) * 16 } }):box(0.9, 0.12, 0.14, c * 3.7, 3.7 + (i % 2) * 1.2, s * 3.7, night, { spin = 90 - deg, fine = true }):box(0.7, 0.12, 0.14, c * 3.7, 3.35 + (i % 2) * 1.2, s * 3.7, night, { spin = 90 - deg, fine = true })
		end)
		sides("armR", "armL", function(g, d)
			b:at(g, d * 1.6, 4.4, 0):ball(0.8, 2.2, 1.5, d * 2.1, 3.9, -0.2, deep, { t = 0.12, r = { 14, 0, d * 34 } })
		end)
		b:at("armR"):tube(0.24, 2.4, 2.7, 3.9, -1.1, rgb(130, 80, 50), { r = { 20, 0, -18 } }):ball(0.8, 0.8, 0.8, 3.1, 5.15, -1.5, star, { m = "Neon" }):ball(1.2, 1.2, 1.2, 3.1, 5.15, -1.5, rgb(200, 160, 255), { m = "Neon", t = 0.65 })
	end,
	idle = { bob = { 0.5, 1.5 }, head = { "y", 16, 1 }, hat = { "z", 4, 1.5 }, hem0 = { "y", 16, 2 }, hem1 = { "y", -16, 2 }, pages = { spin = 46 }, armR = { "x", 16, 1.8 }, armL = { "x", 16, 1.8, 2 } },
	special = { time = 2, pages = { turn = { 0, 1080, 0 }, move = { 0, 2, 0 } }, armR = { turn = { -70, 0, 0 }, beats = 3 }, hat = { move = { 0, 1.2, 0 }, turn = { 0, 360, 0 } }, body = { move = { 0, 1, 0 } } }, -- abracadagufo
}
C.Gelatotto = { -- a flamingo that is the whole dessert
	make = function(b)
		local p, deep, pale, glass, mint = rgb(255, 150, 184), rgb(244, 92, 142), rgb(255, 214, 226), rgb(190, 240, 255), rgb(170, 244, 214)
		b:tube(2.7, 0.4, 0, 0.3, 0, glass, { m = "Glass", t = 0.15 }):tube(0.7, 1.3, 0, 1, 0, glass, { m = "Glass", t = 0.15 }):ball(1, 0.6, 1, 0, 1.5, 0, glass, { m = "Glass", t = 0.1 })
		for i = 0, 3 do
			b:tube(2.6 + i * 0.62, 0.62, 0, 2 + i * 0.56, 0, ({ rgb(255, 120, 150), rgb(255, 236, 200), mint, rgb(255, 190, 120) })[i + 1], { m = "Glass", t = 0.05 })
		end
		b:tube(4.8, 0.3, 0, 4.15, 0, glass, { m = "Glass", t = 0.1 })
		b:at("scoops", 0, 4.2, 0):ball(2.7, 2.4, 2.6, 1.05, 4.7, 0.5, mint):ball(2.7, 2.4, 2.6, -1.05, 4.7, 0.5, rgb(255, 236, 200)):ball(2.9, 2.6, 2.8, 0, 4.8, -0.6, p)
		for i = 0, 8 do
			b:tube(0.18, 0.5, cos(i * 2.4) * 1.7, 5.5 + (i % 3) * 0.14, 0.3 + sin(i * 2.4) * 1.1, ({ RED, GOLD, CYAN, WHITE })[i % 4 + 1], { fine = true, r = { 60, i * 50, 40 } })
		end
		for i = -2, 2 do
			b:ball(0.5, 1 + i % 2 * 0.5, 0.4, i * 0.55, 4.2, -1.9 + math.abs(i) * 0.16, rgb(120, 60, 44))
		end
		b:tube(0.62, 3, 1.9, 6.4, 1, rgb(255, 226, 170), { r = { 0, 0, -22 } }):tube(0.68, 0.3, 2.35, 7.5, 1, rgb(196, 110, 60), { r = { 0, 0, -22 } }):tri(1.5, 1.5, 0.2, -1.9, 6.2, 0.9, rgb(244, 188, 112), { r = { 0, 0, 200 } })
		b:at("tail", 0, 5.2, 1.4)
		for i = -2, 2 do
			b:ball(0.7, 2, 0.4, i * 0.5, 6 - math.abs(i) * 0.18, 1.9, if i % 2 == 0 then deep else pale, { r = { 26, 0, -i * 20 } })
		end
		b:at("head", 0, 5.4, -0.8)
		for i = 0, 6 do
			b:ball(1, 0.95, 1, 0, 5.6 + i * 0.5, -1 - sin(i * 0.9) * 0.7, if i % 2 == 0 then p else pale)
		end
		b:ball(2.6, 2.3, 2.4, 0, 9.2, -1.1, p):eyes(0.78, 9.45, -2, 1.1, { iris = rgb(230, 80, 130) }):lashes(0.78, 9.45, -2, 1.1):brows(0.78, 10.2, -1.9, 0.8, deep, 16):cheeks(1.1, 8.85, -1.9, 0.5, deep):ball(1, 0.7, 1.3, 0, 8.85, -2.4, WHITE):ball(0.8, 0.9, 0.7, 0, 8.5, -3, rgb(110, 60, 44), { r = { 20, 0, 0 } })
		b:ball(1.9, 0.9, 1.8, 0, 10.3, -1, WHITE):ball(1.2, 0.8, 1.2, 0, 10.8, -1, WHITE):ball(0.85, 0.85, 0.85, 0, 11.4, -1, RED):tube(0.08, 0.7, 0.14, 12, -1, LEAF, { fine = true, r = { 0, 0, -20 } })
		sides("armR", "armL", function(g, d)
			b:at(g, d * 1.6, 5, -0.4):ball(0.6, 1.5, 2.2, d * 2.2, 4.9, -0.2, deep, { r = { 10, 0, d * 20 } }):ball(0.44, 0.9, 1.4, d * 2.4, 4.6, 0.2, pale, { r = { 10, 0, d * 20 } })
		end)
	end,
	idle = { bob = { 0.1, 2 }, head = { "z", 6, 1.6 }, tail = { "z", 9, 2 }, scoops = { "z", 3, 2 }, armR = { "z", 10, 2 }, armL = { "z", -10, 2 } },
	special = { time = 1.9, body = { turn = { 0, 720, 0 }, move = { 0, 1, 0 } }, head = { turn = { -16, 0, 0 } }, armR = { turn = { 0, 0, 80 } }, armL = { turn = { 0, 0, -80 } } }, -- stirred, not shaken
}
C.Cometella = { -- a fox that carries the night in five tails
	make = function(b)
		local night, violet, white, glow, pink = rgb(76, 70, 190), rgb(150, 120, 255), rgb(246, 244, 255), rgb(255, 230, 120), rgb(255, 150, 226)
		b:ball(2.9, 3, 3.6, 0, 2.7, 0.5, night):ball(2, 2.2, 1.5, 0, 2.8, -0.95, white)
		for i = 0, 11 do
			b:dot("body", 70 + i * 37 % 110, (i * 29) % 70 - 20, 0.16 + i % 3 * 0.06, 0.16 + i % 3 * 0.06, if i % 3 == 0 then pink else WHITE, { two = true, m = "Neon", h = 0.14 })
		end
		b:at("head", 0, 4.2, -0.6):ball(3.8, 2.9, 2.9, 0, 5.5, -0.9, night):ball(1.6, 1.1, 1.6, 0, 5, -2.3, white):ball(1.6, 1.4, 0.8, 1.25, 5, -1.7, white, { two = true }):ball(0.44, 0.34, 0.34, 0, 5.24, -3.08, INK, { keep = true }):ball(0.6, 0.3, 0.24, 0, 4.72, -2.92, MOUTH, { keep = true })
		b:eyes(0.92, 5.85, -2.12, 1.08, { iris = rgb(255, 170, 90) }):lashes(0.92, 5.85, -2.12, 1.08):brows(0.92, 6.64, -2.04, 0.8, violet, 16):cheeks(1.35, 5.2, -2.1, 0.46, pink)
		b:tri(1.5, 2.2, 0.6, 1.3, 7.5, -0.7, night, { two = true, r = { 0, 0, -14 } }):tri(0.85, 1.3, 0.3, 1.27, 7.25, -0.98, pink, { two = true, r = { 0, 0, -14 } })
		b:box(0.7, 0.7, 0.24, 0, 6.72, -1.95, glow, { m = "Neon", r = { -30, 0, 45 } }):ball(1.1, 0.8, 0.8, 0, 7.05, -1.1, violet)
		b:at("body"):tube(2.2, 0.36, 0, 4, -0.4, glow, { r = { 30, 0, 0 } }):ball(0.7, 0.7, 0.4, 0, 3.4, -1.55, glow, { m = "Neon" })
		-- five tails, each with its own star
		for i = -2, 2 do
			local d = i * 24
			local s, c = sin(rad(d)), cos(rad(d))
			b:at("tail" .. (i + 2), 0, 2.8, 2)
			for k = 0, 3 do
				local r = 1.2 + k * 1.05
				b:ball(1.15 + math.min(k, 2) * 0.24, 1.5, 1.05, s * r, 3 + c * r, 2.6 + k * 0.42, ({ night, rgb(110, 92, 224), violet, rgb(206, 170, 255) })[k + 1], { r = { 0, 0, -d } })
			end
			b:ball(0.9, 1.1, 0.8, s * 5.2, 3 + c * 5.2, 4.1, if i % 2 == 0 then glow else pink, { m = "Neon", r = { 0, 0, -d } })
			b:box(0.5, 0.5, 0.14, s * 5.2, 3 + c * 5.2, 3.6, WHITE, { m = "Neon", fine = true, r = { 0, 0, 45 - d } })
		end
		b:at("orbit", 0, 3, 0)
		round(6, function(c, s, i)
			b:ball(0.36, 0.36, 0.36, c * 3.6, 2.6 + (i % 3) * 0.6, s * 3.6, if i % 2 == 0 then glow else CYAN, { m = "Neon" })
		end)
		for _, k in { { "legA", 0.85, -0.7 }, { "legB", -0.85, -0.7 }, { "legC", 0.85, 1.5 }, { "legD", -0.85, 1.5 } } do
			b:at(k[1], k[2], 1.7, k[3]):ball(1, 2, 1.1, k[2], 1.1, k[3], night):ball(1.15, 0.8, 1.5, k[2], 0.4, k[3] - 0.15, white)
			for i = -1, 1 do
				b:ball(0.24, 0.22, 0.24, k[2] + i * 0.3, 0.3, k[3] - 0.85, pink, { fine = true })
			end
		end
	end,
	idle = { bob = { 0.24, 1.7 }, head = { "z", 6, 1.3 }, orbit = { spin = 60 }, tail0 = { "z", 6, 1.9 }, tail1 = { "z", 6, 1.9, 0.6 }, tail2 = { "x", 5, 1.9, 1.2 }, tail3 = { "z", 6, 1.9, 1.8 }, tail4 = { "z", 6, 1.9, 2.4 } },
	special = { time = 2.1, body = { move = { 0, 3, 0 }, turn = { 0, 720, 0 } }, orbit = { turn = { 0, 1080, 0 }, move = { 0, 1.6, 0 } }, head = { turn = { -16, 0, 0 } } }, -- make a wish
}

return C
