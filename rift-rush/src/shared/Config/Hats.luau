--!strict
-- Hats for companions, in the same part language as the creatures. Each stands on y = 0
-- and is about 2 studs wide; Rig sizes it to whoever puts it on.

local Shapes = require(script.Parent.Shapes)

type Specs = { Shapes.PartSpec }

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local GOLD, WHITE = rgb(255, 204, 64), rgb(255, 255, 255)

local hats: { [string]: Specs } = {}

local function hat(id: string, build: ((string, number, number, number, number, number, number, Color3, Vector3?, boolean?) -> ()) -> ())
	local list: Specs = {}
	build(function(shape, x, y, z, sx, sy, sz, color, rot, glow)
		table.insert(list, {
			shape = shape,
			pos = Vector3.new(x, y, z),
			size = Vector3.new(sx, sy, sz),
			rot = rot or Vector3.zero,
			color = color,
			tag = nil,
			pivot = nil,
			stage = 1,
			glow = glow == true,
			keep = true, -- mutations never recolour a hat
			clear = 0,
		})
	end)
	hats[id] = list
end

hat("party", function(add)
	local stripes = { rgb(255, 96, 150), rgb(255, 220, 90), rgb(92, 210, 255), rgb(255, 96, 150) }
	for i = 0, 3 do
		add("cyl", 0, 0.25 + i * 0.44, 0, 1.6 - i * 0.4, 0.46, 1.6 - i * 0.4, stripes[i + 1])
	end
	add("ball", 0, 2.1, 0, 0.6, 0.6, 0.6, WHITE)
end)
hat("flowercrown", function(add)
	local petals = { rgb(255, 150, 190), rgb(255, 226, 120), rgb(180, 150, 255), WHITE }
	for i = 1, 8 do
		local a = i / 8 * 2 * math.pi
		add("ball", math.cos(a) * 0.95, 0.22, math.sin(a) * 0.95, 0.62, 0.3, 0.5, rgb(96, 190, 104), Vector3.new(0, -math.deg(a), 0))
		if i % 2 == 0 then
			add("ball", math.cos(a) * 1, 0.42, math.sin(a) * 1, 0.66, 0.5, 0.66, petals[i // 2])
			add("ball", math.cos(a) * 1.1, 0.62, math.sin(a) * 1.1, 0.26, 0.26, 0.26, GOLD)
		end
	end
end)
hat("tophat", function(add)
	local dark = rgb(66, 48, 104)
	add("cyl", 0, 0.14, 0, 2.5, 0.2, 2.5, dark)
	add("cyl", 0, 0.95, 0, 1.5, 1.6, 1.5, dark)
	add("cyl", 0, 0.42, 0, 1.58, 0.4, 1.58, rgb(255, 96, 124))
	add("cyl", 0, 1.76, 0, 1.62, 0.14, 1.62, rgb(92, 70, 140))
end)
hat("nightcap", function(add)
	local blue = rgb(110, 130, 240)
	add("cyl", 0, 0.24, 0, 2, 0.46, 2, WHITE)
	add("ball", 0, 0.7, 0, 1.75, 1.3, 1.75, blue)
	add("ball", 0.55, 1.15, 0.1, 1.2, 0.8, 0.9, blue, Vector3.new(0, 0, -30))
	add("ball", 1.15, 0.95, 0.2, 0.8, 0.6, 0.6, rgb(140, 158, 255), Vector3.new(0, 0, -60))
	add("ball", 1.45, 0.5, 0.25, 0.55, 0.55, 0.55, WHITE)
end)
hat("captain", function(add)
	add("cyl", 0, 0.3, 0, 1.8, 0.55, 1.8, rgb(60, 90, 190))
	add("cyl", 0, 0.78, 0, 2.3, 0.5, 2.3, WHITE)
	add("ball", 0, 0.12, -0.95, 1.7, 0.2, 1.1, rgb(40, 40, 78), Vector3.new(-12, 0, 0))
	add("ball", 0, 0.52, -0.92, 0.5, 0.5, 0.3, GOLD)
end)
hat("keeper", function(add)
	local cloth = rgb(120, 90, 210)
	add("cyl", 0, 0.2, 0, 2.1, 0.4, 2.1, rgb(92, 66, 172))
	add("ball", 0, 0.75, 0.1, 1.9, 1.5, 1.9, cloth)
	add("ball", 0, 1.3, 0.75, 1, 0.9, 1.3, cloth, Vector3.new(38, 0, 0))
	add("box", 0, 0.7, -0.92, 0.42, 0.42, 0.2, rgb(64, 255, 214), Vector3.new(0, 0, 45), true)
end)
hat("crown", function(add)
	add("cyl", 0, 0.32, 0, 1.9, 0.62, 1.9, GOLD)
	for i = 1, 6 do
		local a = i / 6 * 2 * math.pi
		local x, z = math.cos(a) * 0.86, math.sin(a) * 0.86
		add("box", x, 0.86, z, 0.44, 0.7, 0.2, GOLD, Vector3.new(0, 90 - math.deg(a), 45))
		add("ball", x, 1.4, z, 0.34, 0.34, 0.34, if i % 2 == 0 then rgb(255, 92, 120) else rgb(92, 200, 255), nil, true)
	end
	add("ball", 0, 0.62, 0, 1.6, 0.9, 1.6, rgb(190, 60, 110))
end)
hat("wizard", function(add)
	local night = rgb(84, 70, 200)
	add("cyl", 0, 0.14, 0, 2.9, 0.2, 2.9, night)
	for i = 0, 3 do
		add("cyl", i * i * 0.05, 0.5 + i * 0.55, i * 0.04, 1.7 - i * 0.42, 0.62, 1.7 - i * 0.42, night:Lerp(rgb(140, 120, 255), i * 0.2), Vector3.new(0, 0, -i * 5))
	end
	add("cyl", 0, 0.42, 0, 1.78, 0.28, 1.78, GOLD)
	add("box", 0.1, 1, -0.76, 0.4, 0.4, 0.14, rgb(255, 236, 140), Vector3.new(0, 0, 45), true)
	add("ball", 0.62, 2.5, 0.12, 0.42, 0.42, 0.42, rgb(255, 236, 140), nil, true)
end)

return hats
