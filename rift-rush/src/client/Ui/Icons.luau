--!strict
-- The game's icons are tiny 3D models in the same style as the creatures, so the
-- interface needs no uploaded images. Each fits in a box about 4 studs wide, facing -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shapes = require(ReplicatedStorage:WaitForChild("Shared").Config.Shapes)

type Specs = { Shapes.PartSpec }

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local GOLD, WHITE, INK = rgb(255, 204, 64), rgb(255, 255, 255), rgb(70, 48, 116)
local TEAL, PINK, GREEN = rgb(64, 240, 206), rgb(255, 96, 160), rgb(118, 214, 104)

local function add(list: Specs, shape: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, color: Color3, rx: number?, ry: number?, rz: number?, glow: boolean?)
	table.insert(list, {
		shape = shape,
		pos = Vector3.new(x, y, z),
		size = Vector3.new(sx, sy, sz),
		rot = Vector3.new(rx or 0, ry or 0, rz or 0),
		color = color,
		tag = nil,
		pivot = nil,
		stage = 1,
		glow = glow == true,
		keep = true,
		clear = 0,
	})
end

local icons: { [string]: Specs } = {}

local function icon(name: string, build: (Specs) -> ())
	local list: Specs = {}
	build(list)
	icons[name] = list
end

icon("rift", function(l)
	for i = 1, 10 do
		local a = i / 10 * 2 * math.pi
		add(l, "box", math.cos(a) * 1.7, math.sin(a) * 1.7, 0, 1.15, 0.62, 0.8, if i % 2 == 0 then TEAL else PINK, 0, 0, math.deg(a) + 90, i % 2 == 0)
	end
	add(l, "ball", 0, 0, 0.1, 2.9, 2.9, 0.4, rgb(70, 34, 130))
	add(l, "ball", 0.4, 0.5, -0.2, 0.5, 0.5, 0.3, WHITE)
	add(l, "ball", -0.5, -0.4, -0.2, 0.3, 0.3, 0.3, TEAL, 0, 0, 0, true)
end)
icon("creatures", function(l)
	add(l, "ball", 0, -0.6, 0, 2.6, 2, 1, PINK)
	for i, x in { -1.45, -0.5, 0.5, 1.45 } do
		add(l, "ball", x, if i == 1 or i == 4 then 0.65 else 1.35, 0, 0.95, 1.2, 0.9, rgb(255, 150, 190), 0, 0, -x * 12)
	end
end)
icon("island", function(l)
	add(l, "cyl", 0, -0.2, 0, 3.8, 0.8, 3.8, GREEN)
	add(l, "ball", 0, -0.9, 0, 3.2, 1.8, 3.2, rgb(176, 118, 92))
	add(l, "cyl", -0.3, 0.9, 0, 0.5, 1.6, 0.5, rgb(150, 100, 70))
	add(l, "ball", -0.3, 1.9, 0, 2, 1.7, 2, rgb(72, 180, 92))
	add(l, "ball", 1.1, 0.4, -0.7, 0.7, 0.6, 0.7, PINK)
end)
icon("missions", function(l)
	add(l, "box", 0, 0, 0, 2.8, 3.5, 0.35, rgb(255, 244, 220), 0, 0, 4)
	add(l, "cyl", 0.1, 1.8, 0, 0.7, 3.2, 0.7, GOLD, 0, 0, 94)
	for i = 0, 2 do
		add(l, "box", 0.35, 0.85 - i * 0.95, -0.25, 1.3, 0.28, 0.1, INK, 0, 0, 4)
		add(l, "ball", -0.85, 0.8 - i * 0.95, -0.25, 0.5, 0.5, 0.3, if i < 2 then GREEN else rgb(214, 200, 180))
	end
end)
icon("bag", function(l)
	add(l, "ball", 0, -0.4, 0, 3.4, 3, 2.4, rgb(255, 150, 70))
	add(l, "ball", 0, 0.7, -0.2, 2.9, 1.6, 2.2, rgb(255, 184, 96))
	add(l, "ball", 0, 0.1, -1.15, 0.7, 0.7, 0.4, GOLD)
	add(l, "cyl", 0, 1.7, 0, 1.4, 0.5, 0.8, rgb(196, 98, 44))
end)
icon("friends", function(l)
	for _, x in { -0.95, 0.95 } do
		local c = if x < 0 then rgb(96, 180, 255) else rgb(255, 196, 80)
		add(l, "ball", x, 0.8, x * 0.2, 1.6, 1.6, 1.5, c)
		add(l, "ball", x, -0.9, x * 0.2, 2, 1.8, 1.5, c)
		add(l, "ball", x - 0.28, 0.9, -0.8, 0.26, 0.34, 0.2, INK)
		add(l, "ball", x + 0.28, 0.9, -0.8, 0.26, 0.34, 0.2, INK)
	end
end)
icon("shop", function(l)
	add(l, "box", 0, -0.6, 0.2, 3.2, 2, 1.8, rgb(255, 244, 220))
	add(l, "box", 0, -0.9, -0.75, 0.9, 1.4, 0.2, rgb(150, 100, 70))
	for i = -2, 2 do
		add(l, "ball", i * 0.72, 0.75, -0.4, 0.85, 1.3, 1.6, if i % 2 == 0 then PINK else WHITE)
	end
end)
icon("settings", function(l)
	for i = 1, 8 do
		add(l, "box", math.cos(i / 8 * 2 * math.pi) * 1.45, math.sin(i / 8 * 2 * math.pi) * 1.45, 0, 0.8, 0.7, 0.7, rgb(168, 160, 200), 0, 0, i / 8 * 360)
	end
	add(l, "cyl", 0, 0, 0, 2.7, 0.7, 2.7, rgb(190, 182, 220), 90)
	add(l, "cyl", 0, 0, -0.2, 1.1, 0.7, 1.1, INK, 90)
end)
icon("more", function(l)
	for i, c in { TEAL, GOLD, PINK } do
		add(l, "ball", (i - 2) * 1.4, 0, 0, 1.15, 1.15, 1.15, c)
	end
end)
icon("map", function(l)
	for i = -1, 1 do
		add(l, "box", i * 1.15, 0, i % 2 * 0.1, 1.25, 2.9, 0.2, if i == 0 then rgb(196, 214, 150) else rgb(236, 224, 190), 0, i * 16)
	end
	add(l, "box", -0.7, -0.5, -0.3, 1.5, 0.22, 0.1, rgb(196, 120, 70), 0, 0, 34)
	add(l, "box", 0.35, 0.05, -0.3, 1.1, 0.22, 0.1, rgb(196, 120, 70), 0, 0, -22)
	add(l, "ball", 1, 0.7, -0.5, 0.9, 0.9, 0.5, rgb(226, 72, 72))
	add(l, "ball", 1, 0.72, -0.8, 0.36, 0.36, 0.2, WHITE)
end)
icon("car", function(l)
	add(l, "box", 0, -0.2, 0, 3.7, 0.95, 1.7, rgb(206, 78, 44))
	add(l, "box", 0.15, 0.6, 0, 2, 0.9, 1.5, rgb(206, 78, 44))
	add(l, "box", 0.15, 0.62, -0.1, 1.7, 0.62, 1.55, rgb(170, 214, 226))
	for _, x in { -1.1, 1.15 } do
		add(l, "cyl", x, -0.75, -0.7, 1.15, 0.5, 1.15, rgb(38, 38, 42), 90)
		add(l, "cyl", x, -0.75, -0.95, 0.5, 0.3, 0.5, rgb(214, 214, 214), 90)
	end
	add(l, "ball", -1.85, -0.05, -0.45, 0.36, 0.4, 0.4, rgb(255, 240, 190), 0, 0, 0, true)
end)
icon("coin", function(l)
	add(l, "cyl", 0, 0, 0, 3.4, 0.6, 3.4, GOLD, 90)
	add(l, "cyl", 0, 0, -0.15, 2.6, 0.6, 2.6, rgb(255, 226, 120), 90)
	add(l, "box", 0, 0, -0.45, 0.5, 1.4, 0.2, rgb(232, 160, 40))
end)
icon("dust", function(l)
	add(l, "box", 0, 0, 0, 1.6, 1.6, 1.6, TEAL, 45, 0, 35, true)
	add(l, "box", 1.2, 1, 0, 0.7, 0.7, 0.7, TEAL, 45, 0, 35, true)
	add(l, "box", -1.2, -1, 0, 0.6, 0.6, 0.6, WHITE, 45, 0, 35, true)
end)
icon("boop", function(l)
	add(l, "ball", 0.3, -0.7, 0, 2.6, 2.3, 1.8, WHITE)
	add(l, "ball", -0.55, 1, 0, 0.95, 2.6, 1, WHITE, 0, 0, 8)
	for i = 0, 2 do
		add(l, "ball", 0.35 + i * 0.62, 0.2 - i * 0.18, -0.3, 0.85, 1.1, 1, rgb(240, 232, 226))
	end
	add(l, "cyl", 0.35, -1.9, 0, 2, 0.7, 1.6, PINK)
end)
icon("home", function(l)
	add(l, "box", 0, -0.7, 0, 2.6, 1.9, 1.6, rgb(255, 244, 220))
	add(l, "box", 0, 0.6, 0, 2.3, 2.3, 1.8, PINK, 0, 0, 45)
	add(l, "box", 0, -0.9, -0.85, 0.8, 1.3, 0.1, rgb(150, 100, 70))
end)
icon("gift", function(l)
	add(l, "box", 0, -0.4, 0, 2.8, 2.2, 2.4, rgb(150, 110, 255))
	add(l, "box", 0, 0.9, 0, 3.1, 0.7, 2.7, rgb(176, 142, 255))
	add(l, "box", 0, 0, -0.1, 0.6, 3, 2.7, GOLD)
	add(l, "ball", -0.6, 1.6, 0, 1.1, 0.7, 0.6, GOLD, 0, 0, -24)
	add(l, "ball", 0.6, 1.6, 0, 1.1, 0.7, 0.6, GOLD, 0, 0, 24)
end)
icon("popper", function(l)
	for i = 0, 4 do
		add(l, "cyl", -1.1 + i * 0.42, -1.1 + i * 0.42, 0, 0.5 + i * 0.36, 0.6, 0.5 + i * 0.36, if i % 2 == 0 then PINK else GOLD, 0, 0, -45)
	end
	for i, c in { TEAL, GOLD, WHITE, PINK, GREEN } do
		add(l, "ball", 1.1 + math.cos(i * 1.9) * 0.8, 1.3 + math.sin(i * 1.9) * 0.6, -0.3, 0.4, 0.4, 0.4, c)
	end
end)
icon("juice", function(l)
	add(l, "cyl", 0, -0.4, 0, 2, 2.8, 2, rgb(255, 184, 60))
	add(l, "cyl", 0, 1.1, 0, 2.2, 0.35, 2.2, WHITE)
	add(l, "cyl", 0.4, 1.9, 0, 0.3, 1.7, 0.3, PINK, 0, 0, -16)
	add(l, "box", 0, -0.3, -1, 0.5, 1.5, 0.2, WHITE, 0, 0, -28)
end)
icon("clover", function(l)
	for i = 0, 3 do
		local a = math.rad(45 + i * 90)
		add(l, "ball", math.cos(a) * 0.95, 0.4 + math.sin(a) * 0.95, 0, 1.6, 1.6, 0.6, rgb(92, 206, 104))
	end
	add(l, "cyl", 0.3, -1.4, 0, 0.3, 1.8, 0.3, rgb(64, 160, 84), 0, 0, 16)
end)
icon("journal", function(l)
	add(l, "box", 0, 0, 0.2, 2.9, 3.4, 0.7, rgb(150, 84, 60), 0, 0, -6)
	add(l, "box", 0.18, 0, 0.1, 2.5, 3.1, 0.75, rgb(255, 244, 220), 0, 0, -6)
	add(l, "box", -0.1, 0.02, -0.25, 2.8, 3.3, 0.18, rgb(196, 118, 72), 0, 0, -6)
	add(l, "ball", 0, 0.3, -0.35, 1.3, 1.3, 0.3, TEAL, 0, 0, 0, true)
	add(l, "ball", 0, 0.3, -0.45, 0.7, 0.7, 0.3, rgb(196, 118, 72))
	add(l, "box", 0.9, -1.7, -0.3, 0.45, 1.3, 0.12, PINK, 0, 0, -6)
end)
icon("haven", function(l)
	add(l, "cyl", 0, -1, 0, 3.8, 0.6, 3.8, rgb(255, 238, 210))
	add(l, "ball", 0, -1.5, 0, 3, 1.5, 3, rgb(150, 124, 160))
	add(l, "cyl", 0, 0, 0, 1, 2, 1, WHITE)
	add(l, "cyl", 0, 1.1, 0, 1.3, 0.5, 1.3, GOLD)
	add(l, "ball", 0, 1.6, 0, 1, 0.9, 1, PINK)
	add(l, "ball", -1.25, -0.3, -0.3, 1, 1, 1, rgb(255, 170, 206))
	add(l, "ball", 1.25, -0.3, -0.3, 1, 1, 1, GREEN)
end)
icon("trade", function(l)
	for _, s in { -1, 1 } do
		local c = if s < 0 then TEAL else GOLD
		add(l, "box", -s * 0.4, s * 0.8, 0, 2.2, 0.7, 0.6, c)
		add(l, "box", s * 1.05, s * 0.8, 0, 1.1, 1.1, 0.6, c, 0, 0, 45)
	end
end)
icon("lock", function(l)
	add(l, "box", 0, -0.6, 0, 2.6, 2.1, 1.1, GOLD)
	for _, x in { -0.8, 0.8 } do
		add(l, "cyl", x, 0.9, 0, 0.45, 1.3, 0.45, rgb(190, 182, 220))
	end
	add(l, "cyl", 0, 1.6, 0, 0.45, 2, 0.45, rgb(190, 182, 220), 0, 0, 90)
	add(l, "ball", 0, -0.5, -0.6, 0.6, 0.8, 0.3, INK)
end)

return icons
