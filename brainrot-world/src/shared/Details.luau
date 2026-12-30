--!nonstrict
-- The small things that give every creature its character: spots, stitches, plasters, badges,
-- buttons, hair. They are put onto the finished shape (see "skin" in Builder), so a detail stays
-- where it belongs even if the shape changes. Everything here is "fine": phones leave it away.
local rgb = Color3.fromRGB
local WHITE, INK, TEETH = rgb(255, 255, 255), rgb(28, 26, 40), rgb(250, 250, 240)
local RED, GOLD, PINK, CYAN, LEAF = rgb(255, 82, 92), rgb(255, 210, 70), rgb(255, 140, 190), rgb(110, 236, 255), rgb(96, 200, 96)
local STEEL = rgb(190, 200, 220)
local D = {}

-- shared ---------------------------------------------------------------------------------------
-- spots here and there on the back of a group
local function spots(b, group, color, list, m)
	for _, q in list do
		b:dot(group, q[1], q[2], q[3], q[4] or q[3], color, { two = q[1] ~= 180 and q[1] ~= 0, m = m })
	end
end
local function lines(b, group, w: number, color, from: number, step: number, n: number) -- across a tummy
	for i = 0, n - 1 do
		b:dot(group, 0, from - i * step, w * (1 - math.abs(i - (n - 1) / 2) * 0.12), 0.13, color, { h = 0.1 })
	end
end
local function bolts(b, group, list, color)
	for _, q in list do
		b:peg(group, q[1], q[2], 0.32, 0.16, color or STEEL, { two = q[1] ~= 0 and q[1] ~= 180 })
	end
end
local function heart(b, x: number, y: number, z: number, s: number, color)
	b:ball(s * 0.6, s * 0.6, 0.14, x + s * 0.22, y + s * 0.12, z, color):ball(s * 0.6, s * 0.6, 0.14, x - s * 0.22, y + s * 0.12, z, color):box(s * 0.52, s * 0.52, 0.12, x, y - s * 0.06, z, color, { r = { 0, 0, 45 } })
end
local function seeds(b, x: number, y: number, z: number, w: number, n: number, color) -- in a little row
	for i = 1, n do
		b:ball(0.16, 0.26, 0.1, x + (i - (n + 1) / 2) * w / n, y + (i % 2) * 0.16, z, color, { r = { 0, 0, i * 47 % 60 - 30 } })
	end
end

-- Meme Meadows ----------------------------------------------------------------------------------
function D.Dino(b)
	local dark = rgb(70, 168, 66)
	lines(b, "body", 1.7, rgb(206, 226, 130), 12, 17, 4)
	spots(b, "body", dark, { { 105, 28, 0.75 }, { 128, 4, 0.55 }, { 92, -8, 0.42 }, { 140, 36, 0.5 } })
	spots(b, "head", dark, { { 100, 30, 0.6 }, { 122, 8, 0.42 } })
	b:plaster("head", -38, 56, 0.7, { roll = 35 }):brows(0.78, 5.62, -1.66, 0.8, dark, 10):freckles(1.02, 4.32, -2.02, dark)
	b:at("head"):tri(0.34, 0.38, 0.18, 0.4, 3.82, -2.42, TEETH, { r = { 0, 0, 180 } })
	b:at("tail"):ball(0.55, 0.5, 0.55, 0, 1.75, 4.45, rgb(255, 142, 52))
	for _, k in { { "armR", 1 }, { "armL", -1 } } do
		b:at(k[1])
		for i = -1, 1 do
			b:ball(0.16, 0.16, 0.3, k[2] * 1.4 + i * 0.17, 2.52, -1.92, TEETH)
		end
	end
	b:toes(TEETH)
end
function D.Toaster(b)
	local chrome, cream = rgb(214, 222, 232), rgb(255, 240, 214)
	b:at("body"):box(4.06, 0.16, 2.46, 0, 1.55, 0, cream):box(4.06, 0.16, 2.46, 0, 3.72, 0, cream, { t = 0 })
	b:peg("body", 90, -18, 0.75, 0.3, chrome):peg("body", 90, -18, 0.3, 0.5, INK):peg("body", -90, 14, 1.3, 0.12, cream):peg("body", -90, 14, 0.7, 0.2, RED)
	bolts(b, "body", { { 58, -24 }, { 122, -24 }, { 122, 20 } }, chrome)
	b:at("body"):tube(0.24, 1.8, 1.4, 1.2, 1.7, INK, { r = { 80, 0, 0 } }):ball(0.5, 0.4, 0.6, 1.4, 1.05, 2.7, INK)
	b:brows(0.75, 3.78, -1.36, 0.9, rgb(170, 40, 50), 14):lashes(0.75, 3, -1.25, 0.95)
	b:at("toast1"):ball(0.9, 0.6, 0.56, 0.35, 5.1, -0.5, rgb(255, 236, 120)):ball(0.5, 0.36, 0.58, -0.6, 4.75, -0.5, rgb(255, 236, 120))
	b:at("toast2"):ball(1, 0.7, 0.56, -0.3, 5.15, 0.5, rgb(200, 60, 100)):ball(0.45, 0.4, 0.58, 0.6, 4.95, 0.5, rgb(200, 60, 100))
	seeds(b, 0, 0.98, -1.34, 2.6, 5, rgb(232, 170, 90))
end
function D.Jelly(b)
	b:bow(-1.35, 5.25, -0.95, 1.5, rgb(255, 236, 110), { r = { -18, 0, 28 } })
	b:lashes(0.8, 3.7, -1.85, 1)
	for i = 0, 7 do
		b:nub("body", i * 45 + 22, -35, 0.5, 0.36, if i % 2 == 0 then WHITE else rgb(255, 206, 236))
	end
	spots(b, "body", rgb(255, 190, 232), { { 60, 42, 0.55 }, { 110, 25, 0.7 }, { 150, 48, 0.5 }, { 180, 18, 0.6 } })
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		b:at("leg" .. i):ball(0.36, 0.3, 0.36, math.cos(a) * 1.35 * 1.16, 0.2, math.sin(a) * 1.35 * 1.16, rgb(255, 206, 236))
	end
end
function D.Robot(b)
	local dark, amber = rgb(54, 84, 138), rgb(255, 200, 60)
	bolts(b, "body", { { 40, 24 }, { 40, -24 }, { 180, 30 } })
	bolts(b, "head", { { 146, 22 }, { 146, -22 } })
	b:at("body"):box(1.9, 0.12, 0.24, 0, 2.62, -1.02, dark):box(1.9, 0.12, 0.24, 0, 1.2, -1.02, dark):box(1.2, 0.1, 0.24, 0, 1.55, -1.04, amber):box(0.5, 0.1, 0.26, -0.35, 1.55, -1.05, RED)
	b:box(1.8, 1.4, 0.4, 0, 2, 1.1, dark):tube(0.44, 1, 0.45, 2, 1.4, STEEL, { two = true }):ball(0.34, 0.34, 0.34, 0, 2.5, 1.4, CYAN, { m = "Neon" })
	b:at("head"):box(3.7, 0.18, 2.7, 0, 3.55, 0, rgb(76, 178, 244)):box(1.3, 0.26, 0.7, 0, 5.8, -0.6, dark):box(0.12, 0.6, 0.06, 1.15, 5.05, -1.42, WHITE, { t = 0.4, r = { 0, 0, -24 } })
	heart(b, -1.5, 5.45, -1.34, 0.42, PINK)
	b:at("antenna"):tube(0.44, 0.16, 0, 6.35, 0, amber):tube(0.44, 0.16, 0, 6, 0, amber)
	for _, k in { { "armR", 1 }, { "armL", -1 } } do
		b:at(k[1]):tube(0.62, 0.22, k[2] * 1.72, 2.1, 0, amber, { r = { 0, 0, k[2] * 12 } }):ball(0.34, 0.34, 0.6, k[2] * 1.75, 0.95, -0.45, dark):ball(0.34, 0.34, 0.6, k[2] * 2.2, 0.95, -0.45, dark)
	end
	b:toes(amber)
end
function D.Alien(b)
	local deep, lime = rgb(134, 66, 222), rgb(170, 255, 90)
	spots(b, "head", deep, { { 100, 24, 0.6 }, { 128, 44, 0.8 }, { 150, 10, 0.5 }, { 180, 34, 0.7 }, { 62, 52, 0.36 } })
	spots(b, "body", deep, { { 110, 10, 0.42 }, { 150, -14, 0.5 } })
	b:at("head"):ball(0.7, 0.86, 0.3, 0, 5.28, -1.4, WHITE, { keep = true }):ball(0.42, 0.52, 0.24, 0, 5.28, -1.52, lime, { keep = true }):ball(0.22, 0.32, 0.2, 0, 5.28, -1.62, INK, { keep = true }) -- the third one is always curious
	b:ball(0.62, 0.72, 0.3, 1.12, 3.9, -1.52, rgb(116, 72, 196), { two = true, keep = true, r = { 0, -18, -20 } })
	b:cheeks(1.7, 3.6, -1.16, 0.5):at("body"):tube(1.7, 0.3, 0, 1.15, 0, rgb(255, 210, 70)):ball(0.5, 0.5, 0.3, 0, 1.15, -0.85, lime, { m = "Neon" })
	lines(b, "body", 0.8, rgb(196, 150, 250), 24, 20, 2)
	for _, k in { { "antR", 1 }, { "antL", -1 } } do
		b:at(k[1]):tube(0.36, 0.14, k[2] * 0.96, 5.95, 0, lime, { r = { 0, 0, -k[2] * 20 } }):tube(0.34, 0.14, k[2] * 1.12, 6.4, 0, lime, { r = { 0, 0, -k[2] * 20 } })
	end
	for _, k in { { "armR", 1 }, { "armL", -1 } } do
		for i = -1, 1 do
			b:at(k[1]):ball(0.2, 0.34, 0.2, k[2] * 1.72 + i * 0.18, 0.96 + math.abs(i) * 0.08, -0.15, deep)
		end
	end
	b:toes(lime)
end
function D.Banana(b)
	local tip, deep = rgb(140, 96, 44), rgb(236, 176, 40)
	for _, q in { { 80, 6, 0.42, 0.7 }, { 110, -14, 0.3, 0.5 }, { 60, -26, 0.24, 0.42 }, { 140, 20, 0.34, 0.6 } } do
		b:dot("body", q[1], q[2], q[3], q[4], tip, { two = true })
	end
	b:at("body"):box(0.12, 3.2, 0.2, 1.02, 3.6, 0.1, deep, { two = true, r = { 2, 0, 0 } })
	b:box(0.5, 0.42, 0.12, -0.75, 6.36, -0.18, WHITE, { r = { 30, 0, 12 } }):ball(0.24, 0.24, 0.1, -0.75, 6.38, -0.28, RED, { r = { 30, 0, 12 } }) -- the sticker from the shop
	b:tube(1.6, 0.34, 0, 2.2, 0, RED, { r = { -8, 0, 0 } }):ball(0.6, 0.6, 0.24, 0, 2.05, -1, GOLD)
	heart(b, 0, 2.05, -1.14, 0.32, RED)
	b:brows(0.65, 5.22, -0.92, 0.95, tip, 16):at("shades"):box(0.2, 0.14, 1.2, 1.2, 4.72, -0.5, INK, { two = true }):ball(0.24, 0.24, 0.12, 1.12, 4.9, -1.14, GOLD, { two = true, m = "Neon" })
	for _, k in { { "armR", 1 }, { "armL", -1 } } do
		b:at(k[1]):tube(0.56, 0.2, k[2] * 1.74, 2.28, 0, WHITE, { r = { 0, 0, k[2] * 35 } }):ball(0.3, 0.44, 0.3, k[2] * 1.72, 1.78, -0.28, WHITE)
	end
	b:toes(WHITE)
end
function D.Shark(b)
	local dark = rgb(58, 108, 166)
	for i = 0, 2 do
		b:pad("body", 74 + i * 11, 2, 0.12, 0.9 - i * 0.12, 0.14, dark, { two = true })
	end
	spots(b, "body", rgb(120, 176, 230), { { 130, 30, 0.5 }, { 150, 8, 0.7 }, { 112, 44, 0.36 } })
	b:plaster("body", 34, 46, 0.7, { roll = -30 }):stitch("body", -100, 30, 4, INK, { roll = 70 })
	b:brows(0.95, 4.98, -2.02, 0.9, dark, -20):freckles(0.5, 3.92, -2.0, dark)
	b:at("body"):ball(0.22, 0.14, 0.12, 0.28, 4.02, -2.08, INK, { two = true, keep = true }):ball(1.2, 0.34, 0.4, 0, 2.68, -1.96, rgb(255, 122, 140), { keep = true })
	b:at("fin"):tri(0.5, 0.4, 0.5, 0, 5.75, 1.95, rgb(236, 244, 250), { r = { 0, 90, 180 } })
	lines(b, "body", 1.5, rgb(206, 222, 236), -28, 12, 3)
	b:at("body"):tube(0.7, 0.2, 0, 1.0, -1.2, rgb(255, 82, 92), { t = 0 }):toes(WHITE)
end
function D.Television(b)
	local dark, cream = rgb(170, 84, 40), rgb(255, 240, 214)
	b:at("body"):box(4.7, 0.2, 2.7, 0, 1.45, 0, dark):box(4.7, 0.2, 2.7, 0, 4.58, 0, dark)
	for i = -1, 1 do
		b:box(0.05, 2.6, 2.1, 2.31, 3, i * 0.7, dark, { t = 0.35 }):box(0.05, 2.6, 2.1, -2.31, 3, i * 0.7, dark, { t = 0.35 })
	end
	b:box(3.6, 2.4, 0.3, 0, 3, 1.4, INK):tube(1.4, 0.8, 0, 3, 1.7, dark, { r = { 90, 0, 0 } })
	b:ball(0.16, 0.2, 0.1, 0.3, 3.55, -1.64, WHITE, { m = "Neon", keep = true }):ball(0.16, 0.2, 0.1, -1.1, 3.55, -1.64, WHITE, { m = "Neon", keep = true })
	b:ball(0.5, 0.3, 0.1, 0.65, 2.8, -1.54, PINK, { keep = true }):ball(0.5, 0.3, 0.1, -1.65, 2.8, -1.54, PINK, { keep = true })
	b:box(0.55, 0.12, 0.1, 0.24, 3.98, -1.56, INK, { r = { 0, 0, -12 }, keep = true }):box(0.55, 0.12, 0.1, -1.24, 3.98, -1.56, INK, { r = { 0, 0, 12 }, keep = true })
	b:box(0.1, 0.4, 0.12, 1.7, 3.95, -1.54, dark, { r = { 0, 0, 30 } }):box(0.1, 0.4, 0.12, 1.7, 3.1, -1.54, dark, { r = { 0, 0, -50 } })
	b:box(0.8, 0.1, 0.1, 1.7, 2.45, -1.33, dark):ball(0.2, 0.2, 0.14, 1.95, 1.72, -1.34, RED, { m = "Neon" })
	b:bow(0, 4.95, -0.75, 1.3, PINK, { r = { -10, 0, 0 } })
	b:toes(cream)
end
function D.Cat(b)
	local dark, light = rgb(228, 112, 36), rgb(255, 238, 210)
	-- a captain needs a hat
	b:at("head"):tube(1.9, 0.5, 0.1, 5.75, -0.1, rgb(44, 66, 130), { r = { 0, 0, -4 } }):ball(2.5, 0.8, 2.3, 0.12, 6.15, -0.05, WHITE, { r = { 0, 0, -4 } }):ball(1.5, 0.24, 0.9, 0.08, 5.55, -1, INK, { r = { 10, 0, -4 } })
	b:ball(0.5, 0.5, 0.2, 0.1, 5.8, -1.06, GOLD):box(0.12, 0.42, 0.12, 0.1, 5.8, -1.16, rgb(44, 66, 130)):box(0.36, 0.1, 0.12, 0.1, 5.72, -1.16, rgb(44, 66, 130))
	for i = -1, 1 do
		b:dot("head", 82 + i * 3, 4 + i * 16, 0.7, 0.2, dark, { two = true })
	end
	for i = 0, 2 do
		b:dot("body", 105 + i * 6, 20 - i * 18, 1, 0.24, dark, { two = true, roll = 12 })
	end
	b:at("tail"):tube(0.86, 0.26, 0, 2.3, 2.85, dark):tube(0.86, 0.26, 0, 3, 2.9, dark)
	b:brows(0.85, 5.1, -1.5, 0.9, dark, -10):cheeks(1.35, 3.72, -1.42, 0.5)
	b:at("body"):tube(2.5, 0.3, 0, 2.86, 0.05, RED):ball(0.62, 0.62, 0.62, 0, 2.62, -1.28, GOLD):box(0.4, 0.08, 0.1, 0, 2.56, -1.58, INK)
	b:toes(rgb(255, 170, 180))
	_ = light
end
function D.Spaceship(b)
	local trim, dark = rgb(255, 82, 120), rgb(120, 132, 164)
	for i = 0, 5 do
		b:pad("body", i * 60 + 30, 15, 0.1, 1.5, 0.08, dark)
	end
	for _, y in { 45, -45, 135, -135 } do
		b:peg("body", y, -14, 0.5, 0.14, CYAN, { m = "Neon" })
	end
	b:at("body"):ball(1.3, 0.3, 0.6, 0, 4.68, 0.1, rgb(232, 160, 40)):tube(0.14, 0.8, 0.3, 5.1, 0.1, INK, { r = { 0, 0, -14 } }):ball(0.4, 0.4, 0.4, 0.42, 5.5, 0.1, RED, { m = "Neon" }):cheeks(0.68, 3.42, -0.76, 0.36)
	b:box(0.7, 0.36, 0.14, 0, 2.95, -2.75, INK):box(0.5, 0.08, 0.16, 0, 3, -2.78, GOLD, { m = "Neon" })
	b:at("beam"):tube(2.2, 0.12, 0, 1.6, 0, dark)
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2 + 0.5
		b:at("body"):tube(0.3, 1.5, math.cos(a) * 1.9, 1, math.sin(a) * 1.9, dark, { r = { math.sin(a) * -22, 0, math.cos(a) * 22 } }):ball(0.7, 0.34, 0.7, math.cos(a) * 2.16, 0.22, math.sin(a) * 2.16, trim)
	end
end
function D.Penguin(b)
	local n = rgb(58, 76, 130)
	-- goggles for the first flight
	b:at("body"):tube(3.1, 0.3, 0, 4.55, -0.05, rgb(140, 84, 50), { r = { 8, 0, 0 } }):tube(0.9, 0.3, 0.55, 4.95, -1.24, GOLD, { two = true, r = { 72, 0, 0 } }):tube(0.66, 0.36, 0.55, 4.95, -1.26, CYAN, { two = true, m = "Glass", r = { 72, 0, 0 } })
	b:tuft("body", 0, 88, 0.6, n)
	b:ball(0.12, 0.1, 0.1, 0.2, 3.62, -2.24, INK, { two = true, keep = true })
	lines(b, "body", 1.2, rgb(214, 224, 246), -14, 14, 3)
	b:at("scarf"):box(0.67, 0.18, 0.27, 0.88, 2.5, -1.71, WHITE, { r = { -8, 0, 10 } }):box(0.67, 0.18, 0.27, 0.8, 2.05, -1.76, WHITE, { r = { -8, 0, 10 } })
	for i = 0, 3 do
		b:box(0.12, 0.34, 0.2, 0.52 + i * 0.16, 1.5, -1.84, RED)
	end
	b:at("armR"):ball(0.3, 0.8, 0.7, 2.2, 1.4, 0, rgb(90, 112, 178), { r = { 0, 0, 18 } }):at("armL"):ball(0.3, 0.8, 0.7, -2.2, 1.4, 0, rgb(90, 112, 178), { r = { 0, 0, -18 } })
	b:toes(rgb(255, 200, 110))
end
function D.Volcano(b)
	local moss, dark, hot = rgb(120, 190, 90), rgb(90, 50, 56), rgb(255, 206, 80)
	for i, y in { 70, 118, 160, -60, -100, -148 } do
		b:nub("body", y, 4 + i % 2 * 8, 0.8, 0.5, if i % 3 == 0 then moss else dark)
	end
	for i = 0, 6 do
		b:at("body"):ball(0.55, 0.4, 0.55, math.cos(i * 0.9) * 2.4, 1.55, math.sin(i * 0.9) * 2.4, if i % 2 == 0 then moss else dark)
	end
	b:brows(0.8, 3.72, -1.72, 0.95, dark, 12):at("body"):tri(0.34, 0.36, 0.2, 0.3, 2.06, -2.2, TEETH, { r = { 0, 0, 180 } })
	b:ball(0.36, 0.7, 0.3, 0.9, 4.55, -0.85, hot, { m = "Neon" }):ball(0.3, 0.5, 0.3, -0.5, 4.5, -1.1, hot, { m = "Neon" })
	b:tube(0.12, 0.6, 2.05, 2.15, -0.9, LEAF):ball(0.5, 0.5, 0.2, 2.05, 2.6, -0.95, PINK):ball(0.22, 0.22, 0.24, 2.05, 2.6, -1, hot)
	b:toes(rgb(255, 150, 70))
end
function D.Ghost(b)
	local blue = rgb(170, 200, 255)
	b:bow(0, 2.55, -1.72, 1.3, rgb(150, 120, 255)):lashes(0.72, 4.3, -1.45, 0.95):brows(0.72, 5.02, -1.44, 0.8, blue, 18)
	spots(b, "body", blue, { { 118, 20, 0.7 }, { 150, 44, 0.5 }, { 165, 4, 0.8 }, { 88, 48, 0.4 } })
	b:at("body"):ball(0.34, 0.5, 0.2, 1.24, 3.78, -1.56, CYAN, { m = "Glass", t = 0.1, keep = true }) -- one small tear: he scared himself
	b:tuft("body", 0, 88, 0.7, WHITE)
	b:at("armR"):ball(0.4, 0.4, 0.4, 2.36, 2.96, -0.85, blue):at("armL"):ball(0.4, 0.4, 0.4, -2.36, 2.96, -0.85, blue)
end
function D.Pizza(b)
	local crust, green, olive = rgb(196, 122, 54), rgb(86, 190, 80), rgb(70, 60, 96)
	-- a cook's hat, a bow tie, more to eat
	b:at("body"):tube(1.5, 0.8, -0.9, 6.15, 0, WHITE, { r = { 0, 0, 14 } }):ball(1.3, 1, 1.2, -1.45, 6.75, 0, WHITE):ball(1.3, 1.1, 1.2, -0.7, 6.95, 0, WHITE):ball(1.1, 0.9, 1.1, -1.1, 7.05, 0.2, WHITE)
	b:bow(0, 2.55, -0.52, 1, RED)
	for _, q in { { 1.15, 3.45, 0.42 }, { -0.95, 3.35, 0.36 }, { 0.1, 4.7, 0.38 } } do
		b:tube(q[3], 0.22, q[1], q[2], -0.44, olive, { r = { 90, 0, 0 } }):tube(q[3] * 0.45, 0.24, q[1], q[2], -0.45, RED, { r = { 90, 0, 0 } })
	end
	for _, q in { { -1.2, 4.35 }, { 1.4, 4.3 }, { 0.4, 2 } } do
		b:ball(0.18, 0.18, 0.1, q[1] + 0.18, q[2] + 0.12, -0.56, rgb(255, 130, 110)):ball(0.14, 0.14, 0.1, q[1] - 0.2, q[2] - 0.14, -0.56, rgb(180, 36, 36))
	end
	b:box(0.4, 0.14, 0.2, 0.75, 2.85, -0.44, green, { r = { 0, 0, -30 } }):box(0.36, 0.14, 0.2, -1.6, 4.75, -0.44, green, { r = { 0, 0, 60 } })
	for i = -2, 2 do
		b:box(0.7, 0.14, 0.3, i * 0.95, 5.5 + i % 2 * 0.12, -0.52, crust, { r = { 20, 0, 24 } })
	end
	b:brows(0.62, 4.62, -0.56, 0.75, crust, 14):cheeks(1.1, 3.4, -0.45, 0.36):toes(rgb(255, 220, 150))
end
function D.Turtle(b)
	local rim, light = rgb(230, 170, 70), rgb(120, 220, 176)
	for i = 0, 9 do
		b:at("body"):ball(0.7, 0.44, 0.7, math.cos(i * 0.628) * 2.2, 1.62, 0.4 + math.sin(i * 0.628) * 2.2, rim)
	end
	for _, q in { { 45, 50 }, { 135, 50 }, { 90, 22 }, { 40, 20 }, { 140, 20 } } do
		b:dot("body", q[1], q[2], 0.55, 0.55, light, { two = true })
	end
	-- the headband of a champion and his number
	b:at("head"):tube(2.05, 0.36, 0, 3.42, -2.42, RED, { r = { 16, 0, 0 } }):box(0.2, 0.36, 1, -0.95, 3.1, -1.3, RED, { r = { 20, 24, 0 } })
	b:at("body"):tube(1.3, 0.14, 0, 4.36, 0.4, WHITE):box(0.2, 0.12, 0.8, 0, 4.42, 0.4, RED)
	b:at("head"):ball(0.12, 0.12, 0.1, 0.18, 2.82, -3.72, INK, { two = true, keep = true })
	for _, k in { { "legA", 1.6, -0.9 }, { "legB", -1.6, -0.9 }, { "legC", 1.6, 1.7 }, { "legD", -1.6, 1.7 } } do
		for i = -1, 1 do
			b:at(k[1]):ball(0.26, 0.24, 0.24, k[2] + i * 0.32, 0.22, k[3] - 0.66, rgb(250, 238, 184))
		end
	end
end
function D.Lightning(b)
	local core, blue = rgb(255, 250, 190), rgb(120, 190, 255)
	b:cheeks(1, 3.98, -0.66, 0.42, rgb(255, 160, 60))
	-- a headband and running shoes: it has never sat down
	b:at("body"):box(1.8, 0.34, 1.2, 0.98, 5.72, 0, RED, { r = { 0, 0, -26 } }):box(1.8, 0.1, 1.24, 0.98, 5.72, 0, WHITE, { r = { 0, 0, -26 } })
	b:box(0.4, 1.4, 1.14, -0.5, 2.2, 0, core, { r = { 0, 0, 164 } }):box(0.3, 0.8, 0.12, 1.4, 5.9, -0.58, WHITE, { m = "Neon", r = { 0, 0, -26 } })
	b:at("sparks"):box(0.14, 0.7, 0.14, -2.7, 3.1, -0.7, blue, { m = "Neon", r = { 0, 0, 30 } }):box(0.14, 0.7, 0.14, -2.5, 2.6, -0.7, blue, { m = "Neon", r = { 0, 0, -30 } }):box(0.14, 0.7, 0.14, 2.6, 5, 0.8, blue, { m = "Neon", r = { 0, 0, -30 } }):box(0.14, 0.7, 0.14, 2.8, 4.5, 0.8, blue, { m = "Neon", r = { 0, 0, 30 } })
	b:at("armR"):tube(0.52, 0.3, 2.35, 4.08, 0, RED, { r = { 0, 0, -60 } }):ball(0.3, 0.4, 0.3, 2.7, 4.55, -0.3, WHITE)
	b:at("armL"):tube(0.52, 0.3, -2.22, 3.16, 0, RED, { r = { 0, 0, -60 } }):ball(0.3, 0.4, 0.3, -2.6, 3.2, -0.3, WHITE)
end

-- the first fusions --------------------------------------------------------------------------------
function D.Dinoster(b)
	local g, chrome, orange = rgb(60, 160, 100), rgb(232, 238, 246), rgb(255, 160, 60)
	bolts(b, "body", { { 60, 20 }, { 60, -20 }, { 120, 20 }, { 120, -20 } }, chrome)
	spots(b, "head", g, { { 105, 34, 0.55 }, { 130, 12, 0.42 }, { 150, 44, 0.5 } })
	b:peg("body", 90, 0, 0.9, 0.3, INK):peg("body", 90, 0, 0.4, 0.5, orange):pad("body", -90, 0, 1.5, 0.9, 0.14, INK):pad("body", -90, 4, 1.1, 0.12, 0.24, orange, { m = "Neon" })
	b:brows(0.75, 6.68, -3.06, 0.8, g, -8)
	b:at("head"):spike("head", 180, 70, 0.9, 0.9, orange, { roll = 90 }):spike("head", 180, 30, 0.8, 0.8, orange, { roll = 90 })
	b:at("head"):ball(0.18, 0.18, 0.14, 0.34, 5.4, -3.84, INK, { two = true, keep = true })
	b:at("body"):box(1.7, 0.1, 0.14, 0, 1.62, -1.44, chrome):box(0.5, 0.2, 0.16, -0.9, 1.62, -1.46, orange)
	for i = 0, 1 do
		b:at("toast" .. i + 1):ball(1, 0.7, 0.5, 0.2, 5.85, 0.2 + i * 1.3, if i == 0 then rgb(255, 236, 120) else rgb(200, 60, 100))
	end
	b:at("tail"):spike("tail", 180, 80, 0.7, 0.7, orange, { roll = 90 }):toes(TEETH)
end
function D.RoboJelly(b)
	local metal, glow, brass = rgb(120, 136, 170), rgb(255, 92, 214), rgb(255, 206, 70)
	for i = 0, 7 do
		b:at("body"):ball(0.3, 0.3, 0.3, math.cos(i * 0.785 + 0.4) * 2.36, 3.42, math.sin(i * 0.785 + 0.4) * 2.36, metal)
	end
	for i = 0, 5 do
		b:box(0.2, 0.42, 0.1, math.cos(i * 0.4 - 1 - 1.57) * 2.4, 2.75, math.sin(i * 0.4 - 1 - 1.57) * 2.4, if i % 2 == 0 then brass else INK)
	end
	b:tube(2, 0.2, 0, 6.42, 0, metal):tube(1.3, 0.24, 0, 6.56, 0, brass)
	b:tube(1, 0.5, 2.35, 4.3, 0.2, brass, { r = { 0, 0, 90 } }):box(0.14, 0.7, 0.14, 2.64, 4.3, 0.2, INK):box(0.14, 0.14, 0.5, 2.64, 4.3, 0.05, RED)
	b:ball(1.1, 0.7, 0.5, -1, 5.6, -1.3, WHITE, { t = 0.4, r = { -30, 0, 25 } })
	b:box(0.6, 0.12, 0.1, 0.66, 4.92, -2.26, glow, { m = "Neon", r = { 0, 0, -14 }, two = true })
	b:at("gearA"):tube(0.5, 0.8, 0, 4.7, 0.3, INK, { r = { 90, 0, 0 } }):at("antenna"):tube(0.5, 0.14, 0, 6.85, 0, glow, { m = "Neon" })
end
function D.CosmicBanana(b)
	local star, pink = rgb(120, 255, 236), rgb(255, 120, 224)
	for i = 0, 9 do
		b:dot("body", i * 77, (i % 5) * 14 - 20, 0.16 + i % 3 * 0.07, 0.16 + i % 3 * 0.07, if i % 3 == 0 then pink else WHITE, { m = "Neon", h = 0.12 })
	end
	b:at("body"):ball(0.7, 0.5, 0.3, 0.62, 6.72, -0.62, star, { m = "Neon", r = { 0, 0, 45 } }):ball(0.5, 0.7, 0.3, 0.62, 6.72, -0.62, star, { m = "Neon", r = { 0, 0, 45 } }) -- a star where wise people have one
	b:ball(0.55, 0.7, 0.3, 0.68, 5.42, -1.02, rgb(120, 80, 220), { two = true, keep = true, r = { 0, -14, -18 } }):cheeks(0.95, 4.95, -0.78, 0.42, pink)
	for i = 0, 3 do
		local a = math.rad(i * 90 + 45)
		b:at("peel" .. i):box(0.12, 1.5, 0.12, math.sin(a) * 1.82, 2.7, math.cos(a) * 1.82, rgb(236, 176, 40), { r = { 0, i * 90 + 45, 0 }, after = CFrame.Angles(-0.5, 0, 0) })
	end
	b:at("orbit"):ball(0.5, 0.5, 0.5, -2.6, 4.7, 0.9, rgb(130, 200, 255)):tube(0.9, 0.08, -2.6, 4.7, 0.9, WHITE, { r = { 0, 0, 24 } })
	b:at("body"):tube(0.8, 0.3, 0, 7.75, 0.75, rgb(112, 78, 40), { r = { 26, 0, 0 } }):toes(star)
end
function D.SharkVision(b)
	local dark, scr = rgb(40, 60, 112), rgb(80, 240, 236)
	b:at("body"):box(4.3, 0.16, 1.66, 0, 1.85, -1.2, scr, { m = "Neon", t = 0.1 }):ball(0.24, 0.24, 0.14, 1.75, 4.5, -2.04, RED, { m = "Neon" }):box(0.7, 0.2, 0.1, -1.4, 4.52, -2.03, WHITE)
	b:ball(0.22, 0.28, 0.1, 1.02, 4.1, -2.2, WHITE, { m = "Neon", keep = true }):ball(0.22, 0.28, 0.1, -0.68, 4.1, -2.2, WHITE, { m = "Neon", keep = true })
	b:box(0.9, 0.16, 0.12, 0.88, 4.42, -2.12, INK, { two = true, keep = true, r = { 0, 0, 18 } }):ball(0.9, 0.3, 0.1, 0, 2.76, -2.18, rgb(255, 122, 140), { keep = true })
	for i = 0, 2 do
		b:pad("body", 96 + i * 11, 6, 0.14, 1.1 - i * 0.16, 0.14, dark, { two = true })
	end
	spots(b, "body", rgb(110, 160, 230), { { 140, 34, 0.6 }, { 160, 10, 0.8 }, { 150, -20, 0.5 } })
	b:stitch("body", 180, 26, 5, INK, { roll = 40 })
	b:at("fin"):box(0.5, 0.12, 0.8, 0, 6, 1.2, scr, { m = "Neon" }):at("ears"):tube(0.34, 0.14, 1.2, 7, -0.6, scr, { r = { 0, 0, -28 }, two = true }):toes(scr)
end
function D.AstroCat(b)
	local trim, o = rgb(76, 124, 246), rgb(228, 112, 36)
	b:at("head"):box(0.24, 0.16, 0.7, 0, 6.24, -0.4, o):box(0.2, 0.16, 0.55, 0.4, 6.16, -0.4, o, { two = true })
	b:box(0.9, 0.06, 0.06, 1.25, 4.72, -1.1, INK, { two = true, r = { 0, 20, 8 } }):box(0.9, 0.06, 0.06, 1.25, 4.5, -1.1, INK, { two = true, r = { 0, 20, -6 } }):brows(0.66, 5.96, -1.04, 0.7, o, 10):cheeks(1.05, 4.85, -0.95, 0.36)
	b:tri(0.5, 0.6, 0.2, 0.95, 6.18, -0.2, rgb(255, 160, 170), { two = true, r = { 0, 0, -16 } }):tube(4.2, 0.2, 0, 3.92, 0, GOLD)
	b:at("body"):tube(0.8, 0.12, -1.3, 3.1, -0.95, RED, { r = { 78, 30, 0 } }):tube(0.44, 0.16, -1.3, 3.1, -0.97, WHITE, { r = { 78, 30, 0 } }):box(1, 0.1, 0.2, 0, 2.24, -1.4, trim):box(0.4, 0.1, 0.22, 0.2, 2.24, -1.41, GOLD, { m = "Neon" })
	b:tube(0.3, 1.8, 0.95, 2.9, 1.1, GOLD, { r = { 60, 0, 30 }, two = true }):box(1.6, 0.3, 0.2, 0, 3.4, 2.2, trim):ball(0.4, 0.4, 0.2, 0, 2.7, 2.24, RED, { m = "Neon" })
	b:at("tail"):tube(0.8, 0.24, 0, 2.7, 3.38, o):tube(0.8, 0.24, 0, 3.3, 3.42, o)
	for _, k in { { "armR", 1 }, { "armL", -1 } } do
		b:at(k[1]):tube(0.98, 0.2, k[2] * 2, 1.95, -0.1, GOLD, { r = { 0, 0, k[2] * 28 } })
	end
	b:toes(WHITE)
end
function D.LavaPenguin(b)
	local lava, hot, dark = rgb(255, 108, 26), rgb(255, 208, 70), rgb(48, 38, 54)
	for i, q in { { 100, 10 }, { 130, -14 }, { 150, 28 }, { 180, 0 }, { 84, 38 } } do
		b:nub("body", q[1], q[2], 0.7 + i % 2 * 0.3, 0.44, dark, { two = q[1] ~= 180 })
	end
	b:brows(0.72, 5.02, -1.72, 0.95, dark, -16):freckles(1.05, 3.8, -1.78, hot)
	b:at("body"):box(0.14, 1.2, 0.2, 0.5, 2.6, -2.04, lava, { m = "Neon", r = { 0, 0, 24 } }):box(0.14, 0.9, 0.2, -0.45, 2, -2.04, lava, { m = "Neon", r = { 0, 0, -32 } }):ball(0.3, 0.3, 0.2, 0.05, 3, -2.02, WHITE, { m = "Neon" })
	b:tri(0.6, 0.9, 0.4, 0.95, 5.95, -0.2, dark, { two = true, r = { 0, 0, -24 } })
	b:ball(0.3, 0.7, 0.3, 0.8, 5.55, -0.85, hot, { m = "Neon" }):ball(0.24, 0.5, 0.24, -0.55, 5.6, -0.95, hot, { m = "Neon" })
	for _, k in { { "armR", 1 }, { "armL", -1 } } do
		b:at(k[1]):box(0.2, 1, 0.2, k[2] * 2.32, 2.8, -0.45, lava, { m = "Neon", r = { 0, 0, k[2] * 30 } })
	end
	b:toes(WHITE)
end
function D.PhantomPizza(b)
	local glow, crust, deep = rgb(255, 96, 220), rgb(78, 62, 150), rgb(66, 206, 170)
	for i = -2, 2 do
		b:at("body"):box(0.8, 0.16, 0.3, i * 1.05, 7.25 + i % 2 * 0.14, -0.6, crust, { r = { 20, 0, 24 } })
	end
	-- the box it was forgotten in, worn as a hat
	b:box(2.5, 0.4, 2.3, 0.5, 7.9, 0.1, rgb(226, 190, 140), { r = { 0, 14, -8 } }):box(2.5, 0.16, 2.3, 0.25, 8.6, 0.75, rgb(240, 208, 160), { r = { -48, 14, -8 } }):ball(0.8, 0.8, 0.1, 0.2, 7.95, -1.06, RED, { r = { 0, 14, -8 } })
	b:brows(0.8, 6.28, -0.72, 0.9, deep, 16):cheeks(1.55, 4.95, -0.5, 0.45, glow)
	for _, q in { { -0.95, 4.9, 0.3 }, { 1.25, 4.85, 0.26 }, { 0.1, 6.15, 0.3 } } do
		b:at("body"):ball(q[3], q[3], 0.16, q[1], q[2], -0.55, WHITE, { m = "Neon" })
	end
	b:tri(0.24, 0.3, 0.14, 0.3, 4.66, -0.72, WHITE, { two = true, r = { 0, 0, 180 } })
	for _, k in { { "armR", 1 }, { "armL", -1 } } do
		for i = -1, 1 do
			b:at(k[1]):ball(0.24, 0.42, 0.24, k[2] * 3.02 + i * 0.2, 3.5, -0.9, deep)
		end
	end
	b:at("wisp"):ball(0.3, 0.3, 0.3, 0.8, 1.2, -0.2, glow, { m = "Neon" }):ball(0.22, 0.22, 0.22, -0.8, 1.9, 0.1, WHITE, { m = "Neon" })
end
function D.ThunderTorto(b)
	local skin, bolt = rgb(70, 110, 186), rgb(255, 230, 50)
	spots(b, "head", skin, { { 100, 30, 0.5 }, { 130, 50, 0.6 }, { 84, 4, 0.36 } })
	b:at("head"):tri(0.7, 1.1, 0.4, 0.8, 4.35, -2.2, rgb(226, 234, 250), { two = true, r = { 24, 0, -26 } }):ball(0.13, 0.13, 0.1, 0.22, 3, -3.9, INK, { two = true, keep = true }):cheeks(1.02, 2.8, -3.6, 0.42, rgb(255, 170, 120))
	for i = 0, 7 do
		b:at("body"):ball(0.24, 0.5, 0.24, math.cos(i * 0.785) * 2.3, 0.95, 0.5 + math.sin(i * 0.785) * 2.3, CYAN, { m = "Glass" }) -- rain
	end
	for i = 0, 4 do
		b:ball(1.1, 0.9, 1.1, math.cos(i * 1.256) * 1.7, 3, 0.5 + math.sin(i * 1.256) * 1.9, if i % 2 == 0 then WHITE else rgb(190, 202, 236))
	end
	b:tube(0.9, 0.24, 0, 1.5, -1.85, bolt, { m = "Neon", r = { 90, 0, 0 } })
	for _, k in { { "legA", 1.6, -0.9 }, { "legB", -1.6, -0.9 }, { "legC", 1.6, 1.9 }, { "legD", -1.6, 1.9 } } do
		b:at(k[1]):tube(1.36, 0.2, k[2], 1, k[3], bolt, { m = "Neon" })
		for i = -1, 1 do
			b:ball(0.28, 0.26, 0.26, k[2] + i * 0.34, 0.24, k[3] - 0.7, WHITE)
		end
	end
end
function D.Catloaf(b)
	local dark = rgb(160, 88, 40)
	for i, q in { { 88, 16 }, { 100, -6 }, { 74, 0 }, { 120, 14 }, { 110, -22 } } do
		b:dot("body", q[1], q[2], 0.4 + i % 2 * 0.2, 0.3, if i % 2 == 0 then dark else rgb(236, 170, 96), { two = true })
	end
	for i = 0, 6 do
		b:at("body"):ball(0.2, 0.1, 0.32, math.sin(i * 2) * 1.1, 4.56 - math.abs(math.sin(i * 2)) * 0.32, -0.9 + i * 0.55, rgb(255, 244, 210), { r = { 0, i * 50, 0 } })
	end
	b:brows(0.8, 4.02, -2.24, 0.85, dark, 14):lashes(0.8, 3.3, -2.2, 0.95):bow(0, 1.25, -2.3, 1.1, rgb(120, 200, 255))
	b:at("butter"):ball(0.5, 0.7, 0.4, -1.2, 4.35, 0.2, rgb(255, 232, 92), { r = { 0, 0, -48 } }):box(0.5, 0.06, 0.5, 0.2, 5.34, 0.35, WHITE, { r = { 0, 24, 0 } })
	b:at("tail"):tube(0.86, 0.24, 0, 2.9, 3.86, dark):tube(0.86, 0.24, 0, 3.5, 3.9, dark)
	for _, k in { { "footR", 1 }, { "footL", -1 } } do
		for i = -1, 1 do
			b:at(k[1]):ball(0.24, 0.22, 0.24, k[2] + i * 0.28, 0.4, -2.54, rgb(255, 160, 170))
		end
	end
end
function D.StaticSpook(b)
	local dark, glow = rgb(56, 42, 104), rgb(150, 90, 255)
	b:at("body"):box(5.1, 0.18, 2.9, 0, 1.05, 0.9, dark):box(5.1, 0.18, 2.9, 0, 4.42, 0.9, dark):box(3.6, 2.4, 0.3, 0, 2.7, 2.35, dark)
	for i = 0, 3 do
		b:box(2.6, 0.12, 0.2, 0, 2 + i * 0.45, 2.45, glow, { m = "Neon", t = 0.2 })
	end
	b:peg("body", 90, 10, 0.7, 0.3, GOLD):peg("body", 90, -14, 0.5, 0.3, RED):pad("body", -90, 0, 1.2, 1.4, 0.12, dark)
	b:at("spook"):brows(0.66, 4.42, -2.8, 0.85, rgb(170, 160, 240), 18):lashes(0.66, 3.65, -2.85, 0.95):ball(0.7, 0.7, 0.3, -0.75, 4.55, -2.2, rgb(150, 120, 255), { r = { -40, 0, 0 } })
	b:tri(0.2, 0.26, 0.12, 0.26, 2.92, -3.18, TEETH, { two = true, r = { 0, 0, 180 } })
	b:at("ears"):tube(0.36, 0.14, 1.12, 6.05, 0.9, glow, { m = "Neon", r = { 0, 0, -32 }, two = true })
	for i = 0, 3 do
		b:at("body"):box(0.3, 0.3, 0.1, 2 - (i % 2) * 0.4, 3.8 - i * 0.24, -0.76, if i % 2 == 0 then glow else CYAN, { m = "Neon", two = true })
	end
	b:toes(glow)
end
function D.Eruptosaur(b)
	local dark, hot, lava = rgb(150, 40, 66), rgb(255, 214, 80), rgb(255, 118, 26)
	spots(b, "body", dark, { { 70, 14, 0.8 }, { 100, -4, 1 }, { 128, 14, 0.7 }, { 84, 30, 0.5 }, { 150, 20, 0.7 } })
	spots(b, "neck", dark, { { 110, 24, 0.5 }, { 140, 40, 0.4 } })
	lines(b, "body", 1.7, rgb(240, 160, 110), -8, 12, 3)
	b:brows(0.68, 7.6, -4.2, 0.85, dark, -12):cheeks(0.82, 5.85, -4.62, 0.36):at("neck"):ball(0.2, 0.2, 0.14, 0.34, 6.3, -4.98, INK, { two = true, keep = true })
	for i = -1, 1 do
		b:tri(0.24, 0.3, 0.14, i * 0.3, 5.74, -5.02, TEETH, { r = { 0, 0, 180 } })
	end
	for i = 0, 3 do
		b:at("neck"):spike({ "neck", 0, 3.6 + i * 0.75, -2 - i * 0.28 }, 180, 0, 0.7, 0.7, hot, { roll = 90, m = "Neon" })
	end
	b:at("tail"):spike("tail", 180, 80, 0.8, 0.8, hot, { roll = 90, m = "Neon" })
	b:at("body"):ball(0.34, 0.8, 0.34, 0.75, 5.75, 0.4, lava, { m = "Neon" }):ball(0.28, 0.6, 0.28, -0.6, 5.8, 0.45, lava, { m = "Neon" })
	for _, k in { { "legA", 1.5, -0.8 }, { "legB", -1.5, -0.8 }, { "legC", 1.5, 2.5 }, { "legD", -1.5, 2.5 } } do
		for i = -1, 1 do
			b:at(k[1]):ball(0.34, 0.34, 0.34, k[2] + i * 0.42, 0.28, k[3] - 0.88, hot)
		end
	end
end
function D.Pengutron(b)
	local steel, glow, beak = rgb(120, 140, 186), rgb(90, 246, 255), rgb(255, 168, 44)
	for i = 0, 5 do
		b:pad("body", 120 + i * 24, 0, 0.1, 2.8, 0.08, steel)
	end
	b:at("body"):box(1.5, 1.9, 0.6, 0, 3.3, 1.6, steel):box(1.1, 0.2, 0.2, 0, 3.8, 1.92, glow, { m = "Neon" }):box(1.1, 0.2, 0.2, 0, 3.3, 1.92, glow, { m = "Neon" }):box(1.1, 0.2, 0.2, 0, 2.8, 1.92, RED, { m = "Neon" })
	b:box(0.8, 0.14, 0.14, 0.62, 5.16, -1.66, glow, { m = "Neon", two = true, r = { 0, 0, -10 } }):ball(0.12, 0.1, 0.1, 0.2, 4.06, -2.32, INK, { two = true }):tube(0.24, 0.16, 0.9, 3.7, -1.72, RED, { r = { 90, 0, 0 } }):tube(0.24, 0.16, -0.9, 3.7, -1.72, GOLD, { r = { 90, 0, 0 } })
	b:tube(0.8, 0.5, 1.85, 4.75, 0, steel, { two = true, r = { 0, 0, 90 } }):tube(0.4, 0.6, 1.9, 4.75, 0, glow, { two = true, m = "Neon", r = { 0, 0, 90 } })
	b:at("prop"):box(0.5, 0.18, 0.57, 1.9, 6.4, 0, RED, { two = true })
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		b:at("wheel"):box(1.16, 0.2, 0.3, 0, 0.9 + math.sin(a) * 0.88, math.cos(a) * 0.88, steel, { r = { 90 - math.deg(a), 0, 0 } })
	end
	_ = beak
end

-- Candy Catastrophe --------------------------------------------------------------------------------------
function D.Donut(b)
	-- a sleeping cap: it was just about to lie down
	b:at("body"):tube(1.9, 0.5, 0.35, 6.2, -0.05, WHITE, { r = { 0, 0, -10 } }):ball(1.7, 1.5, 1.6, 0.45, 6.6, 0, rgb(120, 170, 255)):ball(1.2, 1.2, 1.1, 1.1, 7.2, 0, rgb(120, 170, 255)):ball(0.9, 0.8, 0.8, 1.75, 7.2, 0, rgb(120, 170, 255)):ball(0.6, 0.6, 0.6, 2.2, 6.8, 0, WHITE)
	b:ball(1.1, 0.5, 0.6, 0.85, 5.36, -1.12, rgb(255, 134, 190), { two = true, keep = true, r = { 0, 0, -8 } }):lashes(0.85, 4.95, -1.1, 1):brows(0.85, 5.82, -1.12, 0.8, rgb(200, 70, 130), 10)
	for i, q in { { 1.2, 1.7 }, { -1.35, 1.95 }, { 2.35, 2.9 }, { -2.35, 2.8 }, { 1.7, 4.55 }, { -1.75, 4.6 }, { 0.1, 1.5 } } do
		b:ball(0.3, 0.3, 0.2, q[1], q[2], -1.2, ({ WHITE, CYAN, GOLD })[i % 3 + 1])
	end
	b:ball(0.36, 0.7, 0.3, 0.5, 2.05, -1.2, rgb(255, 190, 222)):ball(0.3, 0.5, 0.3, -1.1, 1.5, -0.95, rgb(255, 134, 190))
	b:toes(rgb(255, 214, 150))
end
function D.Frog(b)
	local dark, gold = rgb(60, 176, 88), rgb(255, 214, 62)
	-- royal: a cape with a white collar
	b:at("body"):ball(4.1, 3.3, 2.2, 0, 1.95, 1.05, rgb(206, 50, 90)):ball(3.2, 0.7, 0.8, 0, 3, -1.1, WHITE, { r = { 20, 0, 0 } }):ball(0.5, 0.5, 0.4, 0, 2.9, -1.6, gold)
	for i = -2, 2 do
		b:ball(0.2, 0.3, 0.14, i * 0.5, 2.98 + math.abs(i) * 0.04, -1.5 + math.abs(i) * 0.08, INK)
	end
	spots(b, "head", dark, { { 100, 22, 0.6 }, { 126, 40, 0.7 }, { 150, 16, 0.6 }, { 180, 34, 0.7 } })
	b:lashes(1.25, 5, -1.3, 1.1):at("head"):ball(0.14, 0.12, 0.1, 0.22, 3.86, -2, INK, { two = true, keep = true })
	b:at("crown"):tube(1.56, 0.16, 0, 5.32, 0.3, rgb(230, 160, 30)):ball(0.36, 0.36, 0.3, 0, 5.12, -0.46, RED, { m = "Neon" }):ball(0.26, 0.26, 0.26, 0.6, 5.12, -0.2, CYAN, { m = "Neon", two = true })
	for _, k in { { "legR", 1 }, { "legL", -1 } } do
		b:at(k[1]):ball(0.5, 0.5, 0.2, k[2] * 2.6, 1.5, 0.3, dark, { r = { 0, 90, 0 } })
		for i = -1, 1 do
			b:ball(0.4, 0.3, 0.4, k[2] * 2.1 + i * 0.42, 0.24, -1.42 + math.abs(i) * 0.12, rgb(255, 214, 130))
		end
	end
end
function D.Cupcake(b)
	b:lashes(0.8, 2.15, -1.8, 0.95):brows(0.8, 2.86, -1.94, 0.8, rgb(40, 120, 190), 14):bow(1.35, 2.95, -1.55, 1.1, RED, { r = { 0, -30, -10 } })
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2 + 0.2
		b:at("top"):ball(0.55, 0.9, 0.5, math.cos(a) * 1.95, 2.95, math.sin(a) * 1.95, rgb(255, 206, 230)):ball(0.3, 0.3, 0.3, math.cos(a + 0.4) * 1.62, 3.98, math.sin(a + 0.4) * 1.62, WHITE)
	end
	b:tri(1.1, 1.3, 0.24, -1.05, 5.6, 0.2, rgb(130, 80, 50), { r = { 0, 20, 24 } }):ball(0.26, 0.34, 0.2, -0.26, 6.36, -0.36, WHITE, { t = 0.2 }):ball(0.6, 0.2, 0.36, 0.7, 7.2, 0, LEAF, { r = { 0, 0, 24 } })
	b:at("body"):tube(3.86, 0.2, 0, 0.62, 0, WHITE)
	b:toes(rgb(255, 200, 224))
end
function D.Duck(b)
	local deep, boot = rgb(240, 170, 30), rgb(200, 50, 66)
	-- ready for war: a pot as a helmet and an eye patch of shade over his brows
	b:at("head"):ball(2.7, 1.6, 2.6, 0, 5.6, -0.6, rgb(150, 160, 180)):tube(2.95, 0.24, 0, 5.4, -0.62, rgb(110, 120, 144)):tube(0.3, 1.5, 1.95, 5.5, -0.3, INK, { r = { 0, 0, 84 } }):ball(0.4, 0.4, 0.3, 0, 6.42, -0.6, INK)
	b:brows(0.72, 5.3, -2.12, 1.1, deep, -24):at("head"):ball(0.13, 0.12, 0.1, 0.3, 4.2, -3, INK, { two = true, keep = true })
	b:nub("body", 110, 24, 0.9, 0.4, deep, { two = true }):nub("body", 130, 4, 0.8, 0.4, deep, { two = true }):nub("body", 92, 0, 0.7, 0.34, rgb(255, 238, 140), { two = true })
	for _, k in { { "armR", 1 }, { "armL", -1 } } do
		for i = 0, 2 do
			b:at(k[1]):ball(0.3, 0.6, 1, k[2] * 2.12, 1.5 + i * 0.42, 1.2 + i * 0.24, rgb(255, 224, 74), { r = { 20, 0, 0 } })
		end
	end
	b:at("body"):tube(1.05, 0.2, 0.8, 1.32, 0, WHITE, { two = true }):ball(0.6, 0.6, 0.2, 0.75, 2.7, -1.86, GOLD, { r = { -20, -20, 0 } }):box(0.5, 0.5, 0.12, 0.68, 3.1, -1.72, RED, { r = { -20, -20, 0 } })
	b:toes(boot)
end
function D.Capybara(b)
	local dark, light = rgb(150, 100, 66), rgb(236, 190, 144)
	for i, q in { { 80, 30 }, { 104, 12 }, { 128, 34 }, { 150, 10 }, { 92, -8 }, { 180, 26 }, { 60, 44 } } do
		b:dot("body", q[1], q[2], 0.18, 0.7, if i % 2 == 0 then light else dark, { two = q[1] ~= 180, roll = 20 })
	end
	b:tuft("head", 180, 60, 0.7, dark):at("head"):ball(0.4, 0.5, 0.24, 1.12, 5.38, -1.46, rgb(255, 170, 170), { two = true }):freckles(0.55, 3.72, -3.9, dark)
	-- a towel for the hot spring
	b:at("body"):box(3.9, 0.24, 1.6, 0, 4.3, 0.9, WHITE):box(0.24, 1.5, 1.6, 1.88, 3.6, 0.9, WHITE, { two = true }):box(3.95, 0.26, 0.24, 0, 4.31, 0.5, CYAN):box(0.26, 1.5, 0.24, 1.9, 3.6, 0.5, CYAN, { two = true }):box(3.95, 0.26, 0.24, 0, 4.31, 1.3, CYAN)
	b:at("orange"):ball(0.14, 0.14, 0.1, 0.3, 6.1, -2.42, rgb(230, 120, 20)):ball(0.12, 0.12, 0.1, -0.2, 5.75, -2.44, rgb(230, 120, 20))
	for _, k in { { "legA", 1.1, -0.7 }, { "legB", -1.1, -0.7 }, { "legC", 1.1, 2.1 }, { "legD", -1.1, 2.1 } } do
		for i = -1, 1 do
			b:at(k[1]):ball(0.26, 0.24, 0.3, k[2] + i * 0.3, 0.14, k[3] - 0.58, INK)
		end
	end
end
function D.IceCream(b)
	b:brows(0.82, 5.34, -1.62, 0.85, rgb(90, 180, 150), 14):lashes(0.82, 4.55, -1.6, 1)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		b:at("body"):box(0.1, 1.3, 0.12, math.cos(a) * 1.22, 2, math.sin(a) * 1.22, rgb(208, 142, 74), { spin = 90 - math.deg(a), r = { 24, 0, 20 } })
	end
	for i, q in { { 100, 30 }, { 140, 14 }, { 180, 40 }, { 120, 52 }, { 160, -4 } } do
		b:nub("scoop", q[1], q[2], 0.4, 0.24, rgb(96, 56, 44), { two = q[1] ~= 180 })
		_ = i
	end
	b:at("scoop"):ball(0.6, 1.2, 0.5, 1.5, 2.95, -0.8, rgb(168, 244, 214)):ball(0.5, 0.9, 0.5, -1.2, 3, -1.15, rgb(168, 244, 214))
	b:at("top"):ball(1.3, 0.5, 1.2, 0.25, 7.05, 0.1, rgb(110, 60, 44)):ball(0.36, 0.8, 0.3, 0.9, 6.7, -0.75, rgb(110, 60, 44)):ball(0.36, 0.6, 0.3, -0.4, 6.75, -0.8, rgb(110, 60, 44)):tube(0.1, 0.8, 0.34, 7.9, 0.1, LEAF, { r = { 0, 0, -12 } })
	b:tri(1, 0.9, 0.16, -0.95, 7.2, 0.3, rgb(244, 188, 112), { r = { 0, 16, 200 } }):box(0.7, 0.06, 0.2, -0.95, 7.3, 0.22, rgb(208, 142, 74), { r = { 0, 16, 20 } })
	b:toes(WHITE)
end
function D.Bear(b)
	local deep, light = rgb(200, 40, 80), rgb(255, 190, 204)
	b:brows(0.85, 6.02, -1.44, 0.85, deep, 12):lashes(0.85, 5.35, -1.45, 0.92):bow(0, 3.62, -1.62, 1.5, rgb(255, 236, 110))
	heart(b, 0, 2.3, -1.72, 0.8, deep)
	for i, q in { { 100, 30 }, { 130, 0 }, { 150, 40 }, { 180, 10 }, { 112, -24 } } do
		b:nub("body", q[1], q[2], 0.34, 0.2, WHITE, { two = q[1] ~= 180, t = 0.15 }) -- sugar
		b:nub("head", q[1] + 8, q[2], 0.26, 0.18, WHITE, { two = q[1] ~= 180, t = 0.15 })
		_ = i
	end
	b:at("body"):ball(0.5, 0.9, 0.24, 1.15, 3.35, -1.25, WHITE, { t = 0.35, r = { 0, 0, 28 }, keep = true })
	for _, k in { { "footR", 1 }, { "footL", -1 } } do
		b:at(k[1]):ball(0.8, 0.5, 0.2, k[2] * 0.95, 0.42, -1.6, light)
	end
	b:toes(light)
end
function D.Axolotl(b)
	local deep, gold = rgb(255, 118, 170), rgb(255, 214, 90)
	b:lashes(1.3, 4.35, -1.6, 0.85):brows(1.3, 5, -1.6, 0.7, deep, 16)
	-- a crown of flowers
	for i = 0, 4 do
		local a = math.rad(-60 + i * 30)
		local x, y, z = math.sin(a) * 1.7, 5.45 - math.abs(i - 2) * 0.18, -math.cos(a) * 0.9 - 0.3
		b:at("head")
		for k = 0, 4 do
			b:ball(0.3, 0.3, 0.2, x + math.cos(k * 1.256) * 0.24, y + math.sin(k * 1.256) * 0.24, z, if i % 2 == 0 then WHITE else CYAN)
		end
		b:ball(0.24, 0.24, 0.26, x, y, z - 0.04, gold)
	end
	spots(b, "body", deep, { { 100, 20, 0.4 }, { 130, 34, 0.5 }, { 150, 4, 0.4 } })
	lines(b, "body", 1.1, rgb(255, 200, 220), 8, 18, 2)
	b:at("tail"):ball(0.34, 0.34, 0.5, 0, 1.9, 4, gold):toes(WHITE)
end
function D.Unicorn(b)
	local gold = rgb(255, 214, 90)
	b:lashes(0.86, 5.65, -2.5, 1):brows(0.86, 6.42, -2.42, 0.8, rgb(210, 170, 230), 14)
	b:dot("body", 100, 8, 0.7, 0.7, PINK, { two = true }):dot("body", 116, -6, 0.4, 0.4, gold, { two = true }):dot("body", 88, -10, 0.34, 0.34, CYAN, { two = true })
	b:at("body"):tube(2.4, 0.34, 0, 3.7, -1.1, gold, { r = { 40, 0, 0 } }):ball(0.6, 0.6, 0.34, 0, 2.95, -2, PINK, { m = "Neon" })
	b:at("head"):tri(0.4, 0.7, 0.2, 0.95, 6.8, -1.08, PINK, { two = true, r = { 0, 0, -14 } }):ball(0.3, 0.3, 0.16, 1.3, 5, -2.7, WHITE, { two = true, m = "Neon" })
	b:at("tail"):tube(1.1, 0.3, 0, 3.4, 3.15, gold, { r = { 60, 0, 0 } })
	for _, k in { { "legA", 0.85, -0.6 }, { "legB", -0.85, -0.6 }, { "legC", 0.85, 1.9 }, { "legD", -0.85, 1.9 } } do
		b:at(k[1]):ball(0.9, 0.4, 0.9, k[2], 0.8, k[3], WHITE):ball(0.3, 0.3, 0.16, k[2], 0.4, k[3] - 0.58, PINK, { m = "Neon" })
	end
end
function D.Boombox(b)
	local dark, neon = rgb(92, 48, 150), rgb(96, 240, 255)
	for _, k in { 1, -1 } do
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			b:at("body"):ball(0.2, 0.2, 0.16, k * 1.65 + math.cos(a) * 1.18, 2.75 + math.sin(a) * 1.18, -1.02, GOLD)
		end
	end
	b:at("body"):box(0.9, 0.12, 0.14, 0, 3.2, -1.06, neon, { m = "Neon" }):tube(0.24, 0.16, 0.28, 2.95, -1.05, WHITE, { r = { 90, 0, 0 }, two = true })
	for i = 0, 3 do
		b:box(0.3, 0.2, 0.3, -0.6 + i * 0.4, 1.56, -0.96, if i == 0 then RED else WHITE)
	end
	b:tube(0.14, 2.4, 2.2, 6, 0.6, STEEL, { r = { 0, 0, -26 } }):ball(0.36, 0.36, 0.36, 2.74, 7.1, 0.6, RED)
	-- stickers
	b:dot("body", 90, 10, 0.9, 0.9, GOLD, { two = true }):dot("body", 96, -10, 0.6, 0.6, neon, { two = true })
	b:brows(1.65, 4.02, -1.24, 1.2, dark, 14):at("handle"):tube(0.72, 0.3, 1.1, 6.15, 0, rgb(255, 104, 196), { r = { 0, 0, 90 }, two = true }):tube(0.72, 0.3, 0, 6.15, 0, neon, { r = { 0, 0, 90 }, m = "Neon" })
	b:toes(rgb(255, 104, 196))
end
function D.Star(b)
	local deep = rgb(255, 176, 60)
	b:lashes(0.66, 3.8, -1.15, 0.9):brows(0.66, 4.5, -1.02, 0.7, deep, 16):freckles(1.02, 3.42, -1.12, deep)
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		b:at("body"):ball(0.5, 0.5, 0.3, math.sin(a) * 2.7, 3.5 + math.cos(a) * 2.7, -0.4, WHITE, { m = "Neon" }):ball(0.34, 0.34, 0.24, math.sin(a) * 1.95, 3.5 + math.cos(a) * 1.95, -0.85, deep)
	end
	b:ball(0.8, 0.5, 0.3, -1.2, 5.05, -0.7, WHITE, { t = 0.3, r = { 0, 0, 40 } })
	-- it came for dessert: a bib with a cherry
	b:ball(1.5, 1, 0.3, 0, 2.05, -0.9, WHITE):ball(0.36, 0.36, 0.2, 0, 1.95, -1.08, RED):tube(0.06, 0.36, 0.08, 2.24, -1.08, LEAF, { r = { 0, 0, -20 } })
	b:at("orbit"):ball(0.24, 0.24, 0.24, 3.2, 3.6, 1.6, WHITE, { m = "Neon" }):ball(0.24, 0.24, 0.24, -2.6, 4.2, 2.4, WHITE, { m = "Neon" })
end
local function drake(b, dark, light, claw)
	lines(b, "body", 1.7, dark, 14, 15, 4)
	spots(b, "body", light, { { 100, 24, 0.5 }, { 124, -2, 0.6 }, { 140, 34, 0.5 } })
	spots(b, "head", light, { { 100, 20, 0.4 }, { 130, 34, 0.5 } })
	for _, k in { { "armR", 1 }, { "armL", -1 } } do
		for i = -1, 1 do
			b:at(k[1]):ball(0.17, 0.3, 0.2, k[2] * 1.96 + i * 0.18, 1.72, -0.95, claw)
		end
	end
	for _, k in { { "wingR", 1 }, { "wingL", -1 } } do
		b:at(k[1]):ball(0.5, 0.5, 0.5, k[2] * 1.45, 3.5, 0.95, light):ball(0.3, 0.5, 0.3, k[2] * 3.8, 5.2, 0.9, claw)
	end
	b:toes(claw)
end
function D.Dragon(b)
	local dark = rgb(124, 70, 210)
	drake(b, rgb(240, 196, 140), rgb(206, 156, 255), WHITE)
	b:brows(0.92, 6.12, -1.66, 0.9, dark, -10):lashes(0.92, 5.4, -1.6, 0.98):freckles(1.05, 5, -2.02, dark)
	b:at("head"):tube(0.8, 0.16, 0.98, 6.2, -0.05, rgb(230, 160, 40), { two = true, r = { 26, 0, -18 } }):plaster("head", 60, 40, 0.6, { roll = 20 })
	b:ball(0.5, 0.36, 0.5, 0.75, 3.95, -3.1, rgb(255, 200, 90), { m = "Neon", keep = true }):ball(0.3, 0.3, 0.3, 1.1, 4.15, -3.5, rgb(255, 150, 60), { m = "Neon", keep = true }) -- "fire"
end
-- candy fusions ---------------------------------------------------------------------------------------------
function D.Capydonut(b)
	local dark, light = rgb(150, 100, 66), rgb(236, 190, 144)
	spots(b, "head", light, { { 110, 30, 0.3, 0.6 }, { 140, 10, 0.3, 0.6 }, { 160, 40, 0.3, 0.6 } })
	b:at("head"):ball(1.5, 0.3, 0.5, 0, 7.02, -0.55, WHITE):ball(0.4, 0.5, 0.24, 1.12, 6.6, -0.14, rgb(255, 170, 170), { two = true }):tube(0.08, 0.6, 0.12, 7.8, -0.2, LEAF, { r = { 0, 0, -16 } }):freckles(0.5, 4.95, -2.28, dark)
	-- sunglasses pushed up, a drink in the ring
	b:box(0.8, 0.44, 0.2, 0.5, 6.42, -1.34, INK, { two = true, r = { -26, 0, 0 } }):box(0.4, 0.14, 0.2, 0, 6.5, -1.34, INK, { r = { -26, 0, 0 } }):box(0.24, 0.08, 0.1, 0.6, 6.5, -1.46, WHITE, { two = true, r = { -26, 0, 30 } })
	b:at("ring"):tube(0.8, 1.1, -2.2, 3.4, -0.5, rgb(255, 170, 60), { m = "Glass", t = 0.1 }):tube(0.12, 1.4, -2.1, 4.2, -0.5, RED, { r = { 0, 0, -14 } }):ball(0.7, 0.16, 0.7, -2.2, 3.96, -0.5, WHITE)
	for i = 0, 6 do
		b:ball(0.4, 0.8, 0.4, math.cos(i * 0.9) * 2.95, 1.75, 0.1 + math.sin(i * 0.9) * 2.95, rgb(140, 220, 255))
	end
	for _, k in { { "armR", 1 }, { "armL", -1 } } do
		for i = -1, 1 do
			b:at(k[1]):ball(0.17, 0.26, 0.2, k[2] * 2.3 + i * 0.16, 2.62, -0.95, INK)
		end
	end
	b:toes(INK)
end
function D.Cupfroggo(b)
	local dark = rgb(70, 186, 96)
	b:at("top"):ball(0.14, 0.12, 0.1, 0.22, 4.08, -1.84, INK, { two = true, keep = true }):lashes(1.2, 5.2, -1.1, 1.1):freckles(1.2, 4.2, -1.68, dark)
	spots(b, { "top", 0, 3.7, -0.1 }, dark, { { 104, 16, 0.6 }, { 140, 30, 0.6 } })
	for i = 0, 8 do
		b:at("top"):ball(0.34, 0.34, 0.34, math.cos(i * 0.7) * 2.3, 2.95, math.sin(i * 0.7) * 2.3, ({ RED, WHITE, GOLD })[i % 3 + 1])
	end
	b:tube(0.08, 0.7, 0.12, 6.9, 0.4, LEAF, { r = { 0, 0, -16 } }):ball(0.24, 0.24, 0.2, -0.24, 6.5, 0.02, WHITE, { t = 0.2 }):bow(-0.95, 5.65, 0.1, 1.1, PINK, { r = { 0, 20, 20 } })
	b:at("body"):tube(4.1, 0.2, 0, 0.55, 0, WHITE)
	for _, k in { { "legR", 1 }, { "legL", -1 } } do
		for i = -1, 1 do
			b:at(k[1]):ball(0.4, 0.3, 0.4, k[2] * 1.5 + i * 0.42, 0.28, -2.05 + math.abs(i) * 0.12, rgb(150, 236, 160))
		end
	end
end
function D.Duckosaurus(b)
	local g, deep = rgb(70, 176, 90), rgb(255, 190, 40)
	spots(b, "body", deep, { { 96, 24, 0.6 }, { 120, 0, 0.7 }, { 140, 30, 0.6 }, { 104, -20, 0.5 } })
	spots(b, "head", g, { { 110, 24, 0.44 }, { 136, 40, 0.5 }, { 90, 46, 0.36 } })
	lines(b, "body", 1.8, rgb(246, 224, 140), 0, 14, 3)
	b:brows(0.85, 6.7, -2.3, 1.1, g, -20):plaster("head", -70, 20, 0.7, { roll = 60 }):at("head"):ball(0.18, 0.16, 0.12, 0.36, 5.22, -3.78, INK, { two = true, keep = true })
	-- the bread, at last
	b:at("armR"):box(0.9, 1.3, 1.3, 2.5, 2.5, -0.9, rgb(255, 224, 164), { r = { 10, 0, 8 } }):box(0.96, 0.5, 1.4, 2.42, 3.2, -0.86, rgb(186, 112, 52), { r = { 10, 0, 8 } })
	b:at("tail"):ball(0.5, 0.5, 0.5, 0, 2.4, 5.4, g):toes(rgb(255, 214, 130))
end
function D.Meowicorn(b)
	local lilac, gold = rgb(214, 170, 240), rgb(255, 206, 90)
	b:lashes(0.95, 4.6, -1.65, 1.1):brows(0.95, 5.42, -1.54, 0.8, lilac, 16):freckles(1.38, 4.3, -1.72, PINK)
	b:at("body"):tube(2.4, 0.3, 0, 2.98, 0.05, gold):ball(0.6, 0.6, 0.34, 0, 2.74, -1.3, CYAN, { m = "Neon" })
	b:dot("body", 104, 10, 0.6, 0.6, PINK, { two = true }):dot("body", 126, -8, 0.4, 0.4, CYAN, { two = true })
	b:at("head"):ball(0.34, 0.34, 0.16, 1.55, 4.75, -1.2, WHITE, { m = "Neon", two = true }):ball(0.9, 0.7, 0.8, 0.55, 5.85, -0.9, rgb(255, 150, 200)):ball(0.8, 0.66, 0.8, -0.55, 5.85, -0.9, rgb(190, 150, 255))
	b:toes(rgb(255, 120, 170))
end
function D.Axobot(b)
	local dark, glow = rgb(86, 92, 138), rgb(110, 255, 226)
	bolts(b, "head", { { 40, 24 }, { 140, 24 }, { 140, -20 } }, dark)
	bolts(b, "body", { { 56, 26 }, { 56, -26 }, { 124, 0 } }, WHITE)
	b:at("head"):box(0.9, 0.14, 0.12, 1.1, 5.4, -1.48, glow, { m = "Neon", two = true, keep = true, r = { 0, 0, -10 } }):cheeks(1.62, 4.25, -1.44, 0.4):box(1.6, 0.2, 1.8, 0, 5.66, 0, rgb(255, 126, 184)):ball(0.5, 0.4, 0.5, 0, 5.85, 0, GOLD, { m = "Neon" }):box(0.1, 0.8, 0.06, 1.6, 4.7, -1.56, WHITE, { t = 0.5, r = { 0, 0, -20 } })
	b:at("body"):box(1.5, 0.14, 0.12, 0, 2.72, -0.98, WHITE):box(0.5, 0.14, 0.16, 0.4, 2.72, -1, GOLD, { m = "Neon" }):box(1.6, 1.2, 0.5, 0, 2, 1.2, dark)
	for _, k in { { "armR", 1 }, { "armL", -1 } } do
		b:at(k[1]):tube(0.68, 0.2, k[2] * 1.78, 2.1, 0, glow, { m = "Neon", r = { 0, 0, k[2] * 16 } }):ball(0.3, 0.3, 0.5, k[2] * 2 + 0.22, 1, -0.42, dark):ball(0.3, 0.3, 0.5, k[2] * 2 - 0.22, 1, -0.42, dark)
	end
	b:toes(glow)
end
function D.Bassbear(b)
	local light, neon, gold = rgb(214, 180, 255), rgb(96, 240, 255), rgb(255, 206, 70)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		b:at("body"):ball(0.24, 0.24, 0.2, math.cos(a) * 1.4, 2.6 + math.sin(a) * 1.4, -1.72, gold)
	end
	-- a chain with a clef, a tuft, a tooth of gold
	b:tube(2.9, 0.24, 0, 4.2, -0.2, gold, { r = { 14, 0, 0 } }):ball(0.6, 0.6, 0.24, 0, 3.85, -1.72, gold):box(0.12, 0.36, 0.16, 0, 3.88, -1.84, INK)
	b:tuft("head", 0, 84, 0.8, light):brows(0.8, 6.5, -1.5, 0.95, rgb(100, 56, 170), -8):at("head"):box(0.2, 0.2, 0.12, 0.16, 4.92, -2, gold, { keep = true })
	spots(b, "body", light, { { 116, 20, 0.6 }, { 140, -8, 0.7 }, { 160, 30, 0.5 } })
	for _, k in { { "armR", 1 }, { "armL", -1 } } do
		b:at(k[1]):tube(1.26, 0.24, k[2] * 2.42, 2.5, -0.4, neon, { m = "Neon", r = { 0, 0, k[2] * 34 } })
	end
	b:toes(rgb(150, 96, 226))
end
function D.Pengelato(b)
	local line_, n = rgb(208, 142, 74), rgb(60, 92, 180)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		b:at("body"):box(0.1, 1.3, 0.12, math.cos(a) * 1.44, 1.9, math.sin(a) * 1.44, line_, { spin = 90 - math.deg(a), r = { 24, 0, 20 } })
	end
	b:lashes(0.72, 4.75, -1.65, 0.92):brows(0.72, 5.46, -1.56, 0.8, n, 14):bow(0, 3.15, -1.75, 1.3, RED):freckles(1, 4.35, -1.86, PINK)
	for i, q in { { 110, 20 }, { 140, 40 }, { 160, 6 }, { 180, 26 } } do
		b:nub("scoop", q[1], q[2], 0.34, 0.22, ({ CYAN, WHITE, PINK })[i % 3 + 1], { two = q[1] ~= 180 })
	end
	b:at("swirl"):tube(0.52, 0.24, 1.45, 7.55, 0.3, rgb(196, 110, 60), { r = { 0, 0, -30 } }):tube(0.08, 0.6, -0.84, 7.45, -0.6, LEAF, { r = { 0, 0, 14 } })
	for i = 0, 5 do
		b:ball(0.2, 0.2, 0.2, math.cos(i * 1.05) * 1.2, 6.35, math.sin(i * 1.05) * 1.2, ({ RED, CYAN, GOLD })[i % 3 + 1])
	end
	b:at("armR"):ball(0.3, 0.8, 0.7, 2.48, 3.1, 0, rgb(130, 160, 240), { r = { 0, 0, 24 } }):at("armL"):ball(0.3, 0.8, 0.7, -2.48, 3.1, 0, rgb(130, 160, 240), { r = { 0, 0, -24 } })
end
function D.Sharkbet(b)
	local low = rgb(255, 150, 200)
	b:brows(0.85, 6.1, -1.05, 0.95, rgb(60, 150, 210), -18):cheeks(1.5, 4.55, -0.98, 0.42):at("body"):ball(1.2, 0.36, 0.3, 0, 3.6, -1.08, rgb(255, 122, 140), { keep = true })
	for i = 0, 2 do
		b:box(0.14, 0.9 - i * 0.12, 0.12, 1.83, 4.4, 0.1 + i * 0.3, rgb(120, 90, 210), { two = true })
	end
	-- frost, a bite taken out, the joke on the stick
	for i, q in { { -1.2, 6.9 }, { 0.4, 7.35 }, { 1.2, 6.8 }, { -0.4, 7.2 } } do
		b:ball(0.7, 0.36, 1.6, q[1], q[2], 0, WHITE, { r = { 0, 0, -q[1] * 24 } })
		_ = i
	end
	b:ball(0.5, 0.5, 2, 1.8, 2.1, 0, WHITE):ball(0.4, 0.4, 2, 1.55, 1.85, 0, WHITE):box(0.6, 0.08, 0.1, 0, 1.2, -0.24, rgb(190, 140, 80)):box(0.4, 0.08, 0.1, 0, 0.95, -0.24, rgb(190, 140, 80))
	b:box(0.2, 1.6, 0.1, -1.35, 5.4, -0.98, WHITE, { t = 0.5, r = { 0, 0, 8 } })
	b:at("drip"):ball(0.3, 0.5, 0.3, 0.2, 1.7, -0.7, low)
end
function D.Pizzacorn(b)
	local crust = rgb(196, 122, 54)
	b:lashes(0.72, 4.1, -0.65, 1):brows(0.72, 4.86, -0.62, 0.8, crust, 16)
	for i, q in { { 1.2, 3.75 }, { -1, 3.1 }, { 0.7, 2.3 }, { -0.5, 2.05 }, { 0, 4.95 }, { 1.9, 4.9 }, { -1.95, 4.95 } } do
		b:at("body"):ball(0.24, 0.24, 0.16, q[1], q[2], -0.58, ({ CYAN, PINK, GOLD, WHITE })[i % 4 + 1], { m = "Neon" })
	end
	for i = -2, 2 do
		b:box(0.7, 0.14, 0.3, i * 0.95, 5.75 + i % 2 * 0.12, -0.6, crust, { r = { 20, 0, 24 } })
	end
	b:ball(0.6, 1.3, 1, 1.85, 4.6, 0, rgb(255, 232, 140)):ball(0.5, 1, 1, -1.95, 4.7, 0, rgb(255, 232, 140)):tri(0.44, 0.7, 0.3, 1.5, 6.6, -0.16, PINK, { two = true, r = { 0, 0, -12 } })
	for _, q in { { -1.35, 4.5 }, { 0.3, 1.9 }, { 1.5, 4.45 } } do
		b:ball(0.2, 0.2, 0.1, q[1] + 0.16, q[2] + 0.12, -0.68, rgb(255, 150, 130))
	end
	b:toes(WHITE)
end
function D.UFrog(b)
	local dark, trim = rgb(76, 184, 92), rgb(120, 132, 164)
	for i = 0, 5 do
		b:pad({ "body", 0, 2.7, 0 }, i * 60 + 30, 16, 0.1, 1.4, 0.08, trim)
	end
	b:lashes(1.1, 5.6, -0.85, 1.05):at("body"):ball(0.13, 0.12, 0.1, 0.2, 4.55, -1.56, INK, { two = true, keep = true }):tube(3.3, 0.5, 0, 3.4, 0, rgb(255, 150, 60)):box(0.7, 0.4, 0.2, 0, 3.4, -1.6, WHITE)
	b:ball(0.6, 0.5, 0.2, 0.7, 4.9, 1.46, dark, { two = true }):tube(0.14, 1.1, 0, 7, 0, trim):ball(0.5, 0.5, 0.5, 0, 7.6, 0, RED, { m = "Neon" })
	for _, k in { { "legR", 1 }, { "legL", -1 } } do
		for i = -1, 1 do
			b:at(k[1]):ball(0.42, 0.32, 0.42, k[2] * 2.2 + i * 0.46, 0.3, -1.25 + math.abs(i) * 0.12, rgb(255, 214, 130))
		end
	end
	b:at("body"):ball(0.24, 0.2, 0.3, 1.6, 6, -1.5, INK):ball(0.3, 0.06, 0.16, 1.75, 6.14, -1.5, WHITE, { t = 0.3 }):ball(0.3, 0.06, 0.16, 1.45, 6.14, -1.5, WHITE, { t = 0.3 }) -- the fly
end
function D.Magmadrake(b)
	local hot, lava = rgb(255, 206, 70), rgb(255, 110, 30)
	drake(b, rgb(255, 210, 90), rgb(110, 80, 104), hot)
	b:brows(0.92, 6.12, -1.66, 1, rgb(50, 34, 54), -22):spike("head", 84, 10, 0.7, 0.9, lava, { two = true, m = "Neon" }):spike("head", 100, -14, 0.6, 0.7, lava, { two = true, m = "Neon" })
	b:at("head"):box(0.16, 1, 0.16, 1.5, 5.3, -1, lava, { m = "Neon", two = true, r = { 0, 0, 24 } }):ball(0.4, 0.4, 0.4, 0, 4.1, -3, hot, { m = "Neon", keep = true })
	b:at("tail"):ball(0.3, 0.3, 0.3, 0.4, 2, 3.2, lava, { m = "Neon", two = true })
end
function D.Dragonana(b)
	local spot, deep = rgb(150, 104, 50), rgb(240, 180, 40)
	b:lashes(0.8, 5.6, -1.1, 0.98):brows(0.8, 6.34, -1.02, 0.8, deep, 12):freckles(1.05, 5.2, -1.3, spot)
	spots(b, "body", spot, { { 100, -30, 0.3, 0.5 }, { 130, -24, 0.24, 0.4 }, { 150, -36, 0.3, 0.5 } })
	for _, k in { { "wingR", 1 }, { "wingL", -1 } } do
		b:at(k[1]):ball(0.3, 0.46, 0.4, k[2] * 2.2, 3.7, 0.6, spot):ball(0.24, 0.34, 0.4, k[2] * 3, 4.6, 0.55, spot):ball(0.44, 0.44, 0.44, k[2] * 1.3, 3.15, 0.75, deep)
	end
	b:spike("head", 180, 50, 0.7, 0.8, deep, { roll = 90 }):spike("head", 180, 14, 0.7, 0.8, deep, { roll = 90 })
	b:at("body"):ball(0.6, 0.44, 0.2, 0.35, 3.3, -1.2, WHITE, { r = { 0, 0, 14 } }):ball(0.22, 0.22, 0.14, 0.35, 3.3, -1.3, RED):toes(rgb(255, 248, 212))
end
function D.Starjelly(b)
	local pink = rgb(255, 130, 200)
	b:lashes(0.85, 4.1, -2, 1.05):brows(0.85, 4.9, -1.98, 0.85, rgb(190, 170, 255), 16)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2 + 0.3
		b:at("body"):ball(0.5, 0.62, 0.5, math.cos(a) * 2.2, 2.5, math.sin(a) * 2.2, if i % 2 == 0 then pink else rgb(130, 200, 255))
	end
	b:ball(1.2, 0.7, 0.6, -1.05, 5.5, -1.2, WHITE, { t = 0.4, r = { -30, 0, 25 } })
	b:tube(1.5, 0.12, 1.6, 5.7, 0.6, WHITE, { m = "Neon", t = 0.3, r = { 24, 0, -40 } }):ball(0.7, 0.7, 0.7, 1.6, 5.7, 0.6, rgb(255, 160, 90)) -- a planet that lives there too
end
function D.BooBox(b)
	local neon, grill, lilac = rgb(150, 255, 200), rgb(38, 28, 74), rgb(180, 190, 255)
	for _, k in { 1, -1 } do
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			b:at("body"):ball(0.18, 0.18, 0.16, k * 1.6 + math.cos(a) * 1.08, 2.35 + math.sin(a) * 1.08, -0.8, WHITE)
		end
	end
	b:at("body"):box(0.9, 0.6, 0.2, 0, 2.6, -0.8, grill):box(0.6, 0.12, 0.24, 0, 2.7, -0.82, neon, { m = "Neon" })
	for i = -1, 1 do
		b:box(0.24, 0.24, 0.2, i * 0.34, 1.9, -0.8, if i == 0 then RED else WHITE)
	end
	b:dot("body", 90, 0, 0.9, 0.9, neon, { two = true })
	b:lashes(0.72, 5.3, -1.25, 1):brows(0.72, 6.08, -1.18, 0.85, lilac, 18):tuft("spook", 0, 86, 0.5, WHITE)
	spots(b, "spook", lilac, { { 120, 0, 0.6 }, { 150, 26, 0.7 } })
	b:at("spook"):tube(1, 0.86, 1.8, 5.2, 0, neon, { m = "Neon", r = { 0, 0, 90 }, two = true }):bow(0, 3.75, -1.6, 1.1, rgb(120, 86, 220)):toes(neon)
end
function D.Turtlecake(b)
	local g, choc = rgb(110, 190, 96), rgb(120, 70, 50)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2 + 0.2
		b:at("body"):ball(0.44, 0.9, 0.4, math.cos(a) * 1.86, 3.75, 0.4 + math.sin(a) * 1.86, rgb(255, 250, 240)):ball(0.26, 0.26, 0.26, math.cos(a + 0.4) * 1.86, 3.4, 0.4 + math.sin(a + 0.4) * 1.86, ({ CYAN, GOLD, LEAF })[i % 3 + 1])
	end
	b:tube(4.86, 0.2, 0, 1.7, 0.4, choc)
	b:lashes(0.65, 3.35, -3.6, 0.85):brows(0.65, 3.98, -3.5, 0.7, g, 16):at("head"):tube(1, 0.16, 0, 4.3, -2.7, WHITE):ball(0.2, 0.2, 0.16, 0.25, 4.7, -3.02, RED):ball(0.18, 0.18, 0.16, -0.14, 4.9, -2.98, GOLD)
	spots(b, "head", g, { { 100, 20, 0.4 }, { 130, 40, 0.5 } })
	for i = 0, 2 do
		b:at("candles"):tube(0.36, 0.12, ({ -0.7, 0.7, 0 })[i + 1], 4.9, ({ 0.1, 0.1, 0.9 })[i + 1], WHITE)
	end
	for _, k in { { "legA", 1.7, -0.9 }, { "legB", -1.7, -0.9 }, { "legC", 1.7, 1.7 }, { "legD", -1.7, 1.7 } } do
		for i = -1, 1 do
			b:at(k[1]):ball(0.26, 0.24, 0.24, k[2] + i * 0.32, 0.22, k[3] - 0.66, rgb(255, 250, 240))
		end
	end
end
function D.DJQuack(b)
	local neon, cyan, gold = rgb(255, 90, 200), rgb(96, 240, 255), rgb(255, 206, 70)
	for i = 0, 6 do
		b:at("desk"):box(0.44, 0.24 + (i * 3 % 4) * 0.14, 0.12, -1.8 + i * 0.6, 0.75 + (i * 3 % 4) * 0.07, -2.8, ({ neon, cyan, gold })[i % 3 + 1], { m = "Neon" })
	end
	for i = -1, 1 do
		b:box(0.14, 0.12, 0.7, i * 0.3, 2.16, -1.9, WHITE):box(0.24, 0.16, 0.2, i * 0.3, 2.2, -1.9 + i * 0.16, RED)
	end
	b:tube(0.26, 0.2, 0.5, 2.2, -2.55, gold, { two = true }):tube(0.26, 0.2, 0, 2.2, -2.55, cyan, { m = "Neon" })
	b:at("head"):tube(1, 0.8, 1.6, 5.1, 0.3, cyan, { m = "Neon", r = { 0, 0, 90 }, two = true }):ball(0.13, 0.12, 0.1, 0.3, 4.84, -2, INK, { two = true, keep = true }):brows(0.72, 6, -1.04, 0.9, rgb(240, 170, 30), -10)
	b:at("body"):tube(2.6, 0.24, 0, 3.8, 0.4, gold, { r = { 16, 0, 0 } }):ball(0.7, 0.7, 0.24, 0, 3.35, -0.95, gold):box(0.12, 0.4, 0.14, 0, 3.38, -1.08, INK)
	for _, k in { { "armR", 1 }, { "armL", -1 } } do
		b:at(k[1]):ball(0.3, 0.5, 0.9, k[2] * 2.05, 2.7, -0.2, rgb(255, 226, 92), { r = { -24, 0, 0 } })
	end
	b:toes(rgb(255, 190, 110))
end
function D.MechaDrake(b)
	local dark, blue, gold = rgb(70, 76, 118), rgb(80, 210, 255), rgb(255, 206, 80)
	bolts(b, "body", { { 40, 26 }, { 40, -20 }, { 120, 20 }, { 120, -20 } }, gold)
	bolts(b, "head", { { 90, 10 }, { 130, 14 } }, dark)
	b:at("body"):box(1.6, 0.14, 0.16, 0, 3.6, -1.38, gold):box(1.6, 0.14, 0.16, 0, 1.9, -1.38, gold):box(2, 2, 0.5, 0, 2.8, 1.7, dark):tube(0.9, 0.5, 0.55, 2.9, 1.9, blue, { m = "Neon", r = { 90, 0, 0 }, two = true })
	b:at("head"):box(0.9, 0.2, 0.3, 0.7, 6.22, -1.76, gold, { two = true, keep = true, r = { 0, 0, 16 } }):box(1.3, 0.3, 1, 0, 6.42, -0.6, gold):box(0.4, 0.5, 1.4, 0, 6.7, -0.4, blue, { m = "Neon" }):tube(0.7, 0.2, 1.02, 6.6, 0.05, dark, { two = true, r = { 34, 0, -14 } })
	for i = 0, 3 do
		b:at("tail"):box(0.3, 0.7, 0.3, 0, 2.5 + i * 0.06, 2 + i * 0.95, blue, { m = "Neon" })
	end
	for _, k in { { "armR", 1 }, { "armL", -1 } } do
		for i = -1, 1 do
			b:at(k[1]):box(0.18, 0.5, 0.2, k[2] * 2.1 + i * 0.26, 1.5, -0.95, STEEL)
		end
		b:tube(0.8, 0.2, k[2] * 1.86, 2.9, -0.6, blue, { m = "Neon", r = { 0, 0, k[2] * 14 } })
	end
	b:toes(gold)
end
function D.Galaxicorn(b)
	local pink, cyan, gold = rgb(255, 130, 220), rgb(120, 240, 255), rgb(255, 236, 140)
	b:lashes(0.86, 5.65, -2.5, 1):brows(0.86, 6.42, -2.42, 0.8, pink, 14):freckles(1.1, 5.12, -2.84, cyan)
	b:at("body"):tube(2.4, 0.34, 0, 3.7, -1.1, gold, { r = { 40, 0, 0 }, m = "Neon" }):ball(0.7, 0.7, 0.34, 0, 2.95, -2, cyan, { m = "Neon" })
	b:at("head"):tri(0.4, 0.7, 0.2, 0.95, 6.8, -1.08, cyan, { two = true, r = { 0, 0, -14 } }):ball(0.6, 0.24, 0.2, 0, 6.2, -2.72, gold, { m = "Neon", r = { 0, 0, 45 } }):ball(0.24, 0.6, 0.2, 0, 6.2, -2.72, gold, { m = "Neon", r = { 0, 0, 45 } })
	for _, k in { { "legA", 0.85, -0.6 }, { "legB", -0.85, -0.6 }, { "legC", 0.85, 1.9 }, { "legD", -0.85, 1.9 } } do
		b:at(k[1]):ball(0.5, 0.9, 0.5, k[2] * 1.5, 1, k[3] + 0.3, pink, { t = 0.2 }):ball(0.16, 0.16, 0.16, k[2] * 1.2, 1.7, k[3] - 0.46, WHITE, { m = "Neon" })
	end
	for _, k in { { "wingR", 1 }, { "wingL", -1 } } do
		b:at(k[1])
		for i = 0, 2 do
			b:ball(0.2, 0.2, 0.2, k[2] * (2 + i * 0.7), 4.6 + i * 0.6, 0.6, WHITE, { m = "Neon" })
		end
	end
end

return D
