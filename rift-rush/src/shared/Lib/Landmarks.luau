--!strict
-- The places people built down in the Wilds: a village, a harbour, a racetrack, the
-- ruins. Server only; the ground they stand on comes from Lib/Voxels.

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Parent.Config.Wilds)
local Land = require(script.Parent.Land)
local Scenery = require(script.Parent.Scenery)

local Landmarks = {}

local M = Enum.Material
local C = Scenery.colors
local part, disc, post, ball, blob, light = Scenery.part, Scenery.disc, Scenery.post, Scenery.ball, Scenery.blob, Scenery.light
local flora, props = Scenery.flora, Scenery.props
local rad = math.rad
local SEA = Config.SEA

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local TIMBER, PLANK, IRON = rgb(92, 68, 50), rgb(136, 104, 74), rgb(58, 57, 60)

-- Standing on the ground, wherever the ground is.
local function onLand(x: number, z: number, yaw: number?): CFrame
	return CFrame.new(x, Land.height(x, z), z) * CFrame.Angles(0, rad(yaw or 0), 0)
end

-- A house you'd believe somebody lives in. Faces -Z.
type House = { w: number, d: number, h: number, wall: Color3, roof: Color3, mat: Enum.Material, floors: number }
local function house(parent: Instance, cf: CFrame, o: House)
	local w, d, h = o.w, o.d, o.h * o.floors
	part(parent, Vector3.new(w + 0.8, 5, d + 0.8), cf * CFrame.new(0, -1.3, 0), C.stoneDark, { mat = M.Cobblestone })
	part(parent, Vector3.new(w, h, d), cf * CFrame.new(0, 1.2 + h / 2, 0), o.wall, { mat = o.mat })
	-- Timber frame.
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			part(parent, Vector3.new(0.8, h, 0.8), cf * CFrame.new(x * w / 2, 1.2 + h / 2, z * d / 2), TIMBER, { mat = M.Wood, solid = false })
		end
	end
	for f = 0, o.floors do
		part(parent, Vector3.new(w + 0.5, 0.5, d + 0.5), cf * CFrame.new(0, 1.2 + f * o.h, 0), TIMBER, { mat = M.Wood, solid = false })
	end
	-- Roof with real eaves, a ridge, and filled gables.
	local rise, eave = w * 0.44, 1.4
	local top = cf * CFrame.new(0, 1.2 + h, 0)
	local slope = math.sqrt((w / 2 + eave) ^ 2 + (rise * (1 + eave / (w / 2))) ^ 2)
	local tilt = math.atan2(rise, w / 2)
	for _, s in { -1, 1 } do
		part(parent, Vector3.new(d, rise, w / 2), top * CFrame.Angles(0, s * math.pi / 2, 0) * CFrame.new(0, rise / 2, -w / 4), o.wall, { shape = Enum.PartType.Wedge, mat = o.mat })
		local plate = top * CFrame.new(0, rise, 0) * CFrame.Angles(0, 0, -s * tilt) * CFrame.new(s * slope / 2, 0.25, 0)
		part(parent, Vector3.new(slope, 0.5, d + 2.6), plate, o.roof, { mat = M.RoofShingles })
	end
	part(parent, Vector3.new(0.9, 0.6, d + 2.8), top * CFrame.new(0, rise + 0.45, 0), Scenery.shade(o.roof, -0.25), { mat = M.RoofShingles, solid = false })
	-- Door with a frame, step and lamp.
	local front = -d / 2
	part(parent, Vector3.new(4, 6.4, 0.4), cf * CFrame.new(0, 4.4, front - 0.05), TIMBER, { mat = M.Wood, solid = false })
	part(parent, Vector3.new(3.2, 5.8, 0.5), cf * CFrame.new(0, 4.1, front - 0.15), rgb(96, 58, 44), { mat = M.WoodPlanks, solid = false })
	ball(parent, cf * CFrame.new(1.1, 4, front - 0.5), 0.35, C.gold, { solid = false, mat = M.Metal })
	part(parent, Vector3.new(5, 1.3, 2.6), cf * CFrame.new(0, 0.55, front - 1.4), C.stone, { mat = M.Slate })
	local lamp = part(parent, Vector3.new(0.6, 0.9, 0.6), cf * CFrame.new(2.8, 6.2, front - 0.6), C.glow, { glow = true, solid = false })
	light(lamp, C.glow, 16, 0.9)
	-- Windows: glass, sill, shutters.
	local function window(at: CFrame, lit: boolean)
		part(parent, Vector3.new(2.6, 3, 0.3), at, TIMBER, { mat = M.Wood, solid = false })
		part(parent, Vector3.new(2.1, 2.5, 0.4), at, if lit then rgb(255, 214, 150) else rgb(120, 146, 156), { mat = if lit then nil else M.Glass, solid = false, glow = lit })
		part(parent, Vector3.new(0.16, 2.5, 0.5), at, TIMBER, { solid = false, mat = M.Wood })
		part(parent, Vector3.new(2.1, 0.16, 0.5), at, TIMBER, { solid = false, mat = M.Wood })
		part(parent, Vector3.new(3, 0.3, 0.8), at * CFrame.new(0, -1.6, -0.2), C.stone, { solid = false, mat = M.Slate })
		for _, s in { -1, 1 } do
			part(parent, Vector3.new(1.1, 2.9, 0.24), at * CFrame.new(s * 1.9, 0, -0.1), o.roof:Lerp(rgb(60, 80, 80), 0.6), { solid = false, mat = M.WoodPlanks })
		end
	end
	for f = 1, o.floors do
		local y = 1.2 + (f - 0.45) * o.h
		for _, x in if w > 17 then { -0.36, 0.36 } else { -0.33, 0.33 } do
			window(cf * CFrame.new(x * w, y, front - 0.05), (f + x) % 2 > 1)
		end
		if f > 1 then
			window(cf * CFrame.new(0, y, front - 0.05), true)
		end
		for _, s in { -1, 1 } do
			window(cf * CFrame.new(s * (w / 2 + 0.05), y, 0) * CFrame.Angles(0, -s * math.pi / 2, 0), s > 0)
		end
	end
	part(parent, Vector3.new(2, rise + 3.5, 2), top * CFrame.new(w * 0.24, rise * 0.55 + 1, d * 0.2), C.stoneDark, { mat = M.Brick })
	local smoke = part(parent, Vector3.new(2.5, 0.5, 2.5), top * CFrame.new(w * 0.24, rise * 1.05 + 2.8, d * 0.2), C.stone, { mat = M.Slate, solid = false, name = "Chimney" })
	CollectionService:AddTag(smoke, "Smoke")
end

local function fenceLine(parent: Instance, points: { { number } })
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local long = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
		local count = math.max(1, math.floor(long / 7))
		local last: Vector3? = nil
		for k = 0, count do
			local x, z = a[1] + (b[1] - a[1]) * k / count, a[2] + (b[2] - a[2]) * k / count
			local at = onLand(x, z)
			part(parent, Vector3.new(0.6, 4.6, 0.6), at * CFrame.new(0, 1.2, 0), TIMBER, { mat = M.Wood })
			if last then
				for _, up in { 1.5, 2.9 } do
					local p, q = last + Vector3.new(0, up, 0), at.Position + Vector3.new(0, up, 0)
					part(parent, Vector3.new(0.25, 0.6, (q - p).Magnitude), CFrame.lookAt((p + q) / 2, q), PLANK, { mat = M.Wood, solid = up < 2 })
				end
			end
			last = at.Position
		end
	end
end

local function crate(parent: Instance, cf: CFrame, s: number)
	part(parent, Vector3.one * 2.6 * s, cf * CFrame.new(0, 1.3 * s, 0), PLANK, { mat = M.WoodPlanks })
	for _, y in { 0.2, 2.4 } do
		part(parent, Vector3.new(2.8, 0.36, 2.8) * s, cf * CFrame.new(0, y * s, 0), TIMBER, { mat = M.Wood, solid = false })
	end
end

local function barrel(parent: Instance, cf: CFrame)
	post(parent, cf, 1.15, 3, rgb(120, 88, 60), { mat = M.WoodPlanks })
	for _, y in { 0.7, 2.5 } do
		disc(parent, cf * CFrame.new(0, y, 0), 1.22, 0.25, IRON, { solid = false, mat = M.Metal })
	end
end

local function lampPost(parent: Instance, cf: CFrame)
	post(parent, cf, 0.24, 10, IRON, { mat = M.Metal })
	disc(parent, cf * CFrame.new(0, 0.7, 0), 0.6, 0.9, IRON, { mat = M.Metal })
	local lamp = part(parent, Vector3.new(1.1, 1.5, 1.1), cf * CFrame.new(0, 10.8, 0), C.glow, { glow = true, solid = false })
	disc(parent, cf * CFrame.new(0, 12, 0), 1, 0.4, IRON, { solid = false, mat = M.Metal })
	light(lamp, C.glow, 34, 1.1)
end

-- Planks on posts, from one point to another.
local function pier(parent: Instance, a: Vector3, b: Vector3, wide: number)
	local along = CFrame.lookAt(a, b)
	local long = (b - a).Magnitude
	part(parent, Vector3.new(wide, 0.5, long), along * CFrame.new(0, -0.35, -long / 2), TIMBER, { mat = M.Wood })
	for i = 0, math.floor(long / 2.2) do
		part(parent, Vector3.new(wide + 0.5 + i % 3 * 0.2, 0.3, 2), along * CFrame.new(0, 0, -1 - i * 2.2), Scenery.shade(PLANK, (i * 7 % 5) * -0.04), { mat = M.WoodPlanks, solid = false })
	end
	for i = 0, math.floor(long / 12) do
		for _, s in { -1, 1 } do
			local at = along * CFrame.new(s * wide / 2, 0, -2 - i * 12)
			part(parent, Vector3.new(14, 0.9, 0.9), at * CFrame.new(0, -5, 0) * CFrame.Angles(0, 0, math.pi / 2), TIMBER, { shape = Enum.PartType.Cylinder, mat = M.Wood })
		end
	end
end

-- The stone that marks a place on your map. Walk up to it once and you can always return.
local function waystone(parent: Instance, cf: CFrame, id: string)
	flora(parent, cf * CFrame.new(0, -0.6, 0), "monolith", 0.62)
	disc(parent, cf * CFrame.new(0, 0.35, 0), 4.6, 1.4, C.stoneDark, { mat = M.Cobblestone })
	local rune = part(parent, Vector3.new(0.9, 0.9, 0.3), cf * CFrame.new(0, 4.6, -1.75) * CFrame.Angles(0, 0, math.pi / 4), C.rift, { glow = true, solid = false, name = "Waystone" })
	light(rune, C.rift, 18, 1)
	rune:SetAttribute("Place", id)
	CollectionService:AddTag(rune, "Waystone")
end

-- Where each waystone stands, relative to its place, and so where travellers arrive.
Landmarks.stones = {
	lowhum = { 22, 40 },
	lake = { 14, -14 },
	bell = { 20, 22 },
	ember = { -14, 14 },
	raceway = { -34, 26 },
	arch = { -20, 16 },
	choir = { 18, -22 },
	harbour = { -26, -26 },
	elder = { 26, 34 },
	stones = { 30, 14 },
} :: { [string]: { number } }

function Landmarks.stoneAt(id: string): CFrame
	local place, offset = Config.byId[id], Landmarks.stones[id]
	local x, z = place.x + offset[1], place.z + offset[2]
	local ground = Vector3.new(x, SEA + place.h, z)
	return CFrame.lookAt(ground, Vector3.new(place.x, SEA + place.h, place.z))
end

-- Where each echo waits. Never right beside the waystone, so there's a little looking to do.
Landmarks.echoes = {
	lowhum = { -8, -30, 4 },
	lake = { -26, 6, 4 },
	bell = { 0, 9, 4 },
	ember = { 4, -30, 5 },
	raceway = { 40, -34, 5 },
	arch = { 0, -4, 5 },
	choir = { 0, 7, 5 },
	harbour = { 13, 20, 4 },
	elder = { 2, -29, 5 },
	stones = { 0, 0, 5 },
	ninth = { 19.7, -7.2, 5 },
} :: { [string]: { number } }

function Landmarks.echoAt(id: string): Vector3
	local place, offset = Config.byId[if id == "ninth" then "stones" else id], Landmarks.echoes[id]
	local x, z = place.x + offset[1], place.z + offset[2]
	return Vector3.new(x, math.max(SEA + place.h, Land.height(x, z)) + offset[3], z)
end

-- The places --------------------------------------------------------------------------------

local builders: { [string]: (Instance, CFrame) -> () } = {}

local WALLS = { rgb(222, 208, 180), rgb(206, 188, 160), rgb(188, 196, 188), rgb(214, 190, 166) }
local ROOFS = { rgb(136, 72, 54), rgb(92, 84, 80), rgb(112, 74, 58), rgb(76, 88, 92) }

function builders.lowhum(parent, o)
	-- Houses either side of the road that runs north to south through the middle.
	local spots = {
		{ -34, -52, 90, 1, 18 },
		{ 34, -56, -90, 2, 16 },
		{ -36, -20, 90, 2, 20 },
		{ 38, -24, -90, 1, 18 },
		{ -40, 46, 90, 1, 16 },
		{ -66, 14, 90, 1, 20 },
		{ 66, 14, -90, 2, 18 },
		{ 62, -60, -120, 1, 16 },
		{ -64, -52, 60, 2, 16 },
	}
	for i, spot in spots do
		house(parent, o * CFrame.new(spot[1], 0, spot[2]) * CFrame.Angles(0, rad(-spot[3]), 0), {
			w = spot[5],
			d = 13 + i % 3 * 1.5,
			h = 8.6,
			floors = spot[4],
			wall = WALLS[i % #WALLS + 1],
			roof = ROOFS[i % #ROOFS + 1],
			mat = if i % 3 == 0 then M.Brick else M.Plaster,
		})
	end
	-- The square: paving, a well, stalls, lamps.
	disc(parent, o * CFrame.new(24, 0.25, 8), 17, 1.6, rgb(150, 142, 130), { mat = M.Cobblestone })
	local well = o * CFrame.new(24, 0.2, 8)
	for i = 1, 12 do
		local a = i / 12 * 2 * math.pi
		part(parent, Vector3.new(1.7, 2.4, 1), well * CFrame.Angles(0, a, 0) * CFrame.new(0, 1.2, -2.8), if i % 2 == 0 then C.stone else C.stoneDark, { mat = M.Slate })
	end
	disc(parent, well * CFrame.new(0, 1.4, 0), 2.6, 0.3, rgb(28, 66, 78), { solid = false, mat = M.Glass })
	for _, x in { -2.8, 2.8 } do
		part(parent, Vector3.new(0.5, 7, 0.5), well * CFrame.new(x, 3.5, 0), TIMBER, { mat = M.Wood })
	end
	part(parent, Vector3.new(6.4, 0.5, 0.5), well * CFrame.new(0, 5.6, 0), TIMBER, { mat = M.Wood, solid = false })
	for _, s in { -1, 1 } do
		part(parent, Vector3.new(7.6, 0.3, 3.4), well * CFrame.new(0, 7.6, s * 1.35) * CFrame.Angles(s * 0.6, 0, 0), ROOFS[1], { mat = M.RoofShingles, solid = false })
	end
	Scenery.stall(parent, o * CFrame.new(35, 0.2, 14) * CFrame.Angles(0, rad(70), 0), 1)
	Scenery.stall(parent, o * CFrame.new(24, 0.2, 22), 3)
	for _, spot in { { 11, -40 }, { -11, -8 }, { 11, 18 }, { -11, 52 }, { 11, 72 } } do
		lampPost(parent, o * CFrame.new(spot[1], 0, spot[2]))
	end
	-- The garage where vehicles are looked after.
	local garage = o * CFrame.new(38, 0, 64) * CFrame.Angles(0, rad(90), 0)
	part(parent, Vector3.new(30, 1, 24), garage * CFrame.new(0, 0, 0), rgb(128, 126, 122), { mat = M.Concrete })
	part(parent, Vector3.new(30, 14, 1), garage * CFrame.new(0, 7, 11.5), rgb(150, 82, 62), { mat = M.Brick })
	for _, x in { -14.5, 14.5 } do
		part(parent, Vector3.new(1, 14, 24), garage * CFrame.new(x, 7, 0), rgb(150, 82, 62), { mat = M.Brick })
	end
	part(parent, Vector3.new(32, 1, 27), garage * CFrame.new(0, 14.6, 0) * CFrame.Angles(0.05, 0, 0), IRON, { mat = M.CorrodedMetal })
	part(parent, Vector3.new(1.2, 13, 1.2), garage * CFrame.new(0, 7, -11.4), IRON, { mat = M.Metal })
	Scenery.board(parent, garage * CFrame.new(0, 16.6, -12.4), Vector3.new(22, 3.4, 0.5), "Nyoom & Daughter Motors", rgb(48, 60, 66), rgb(240, 226, 190))
	for i = 0, 3 do
		disc(parent, garage * CFrame.new(-11 + i % 2 * 0.3, 1.4 + i * 0.9, 8), 1.6, 0.85, rgb(34, 34, 36), { mat = M.Rubber })
	end
	barrel(parent, garage * CFrame.new(11.5, 0.5, 8.5))
	barrel(parent, garage * CFrame.new(9, 0.5, 9.4))
	part(parent, Vector3.new(9, 0.4, 3), garage * CFrame.new(5, 4, 9.8), PLANK, { mat = M.WoodPlanks })
	local strip = part(parent, Vector3.new(18, 0.3, 0.6), garage * CFrame.new(0, 13.6, -2), C.white, { glow = true, solid = false })
	light(strip, rgb(255, 240, 214), 40, 1.2)
	-- A field, with a windmill watching over it.
	props.windmill(parent, o * CFrame.new(-66, 0, 62) * CFrame.Angles(0, rad(-60), 0), 2)
	local x0, z0 = o.X - 74, o.Z - 16
	fenceLine(parent, { { x0 - 2, z0 - 26 }, { x0 + 14, z0 - 26 } })
	for row = 0, 4 do
		for k = 0, 5 do
			flora(parent, onLand(o.X - 34 + k * 4.4, o.Z + 66 + row * 3.6), "tallgrass", 0.9)
		end
	end
	fenceLine(parent, { { o.X - 40, o.Z + 62 }, { o.X - 14, o.Z + 62 } })
	for i, spot in { { -22, -36 }, { 20, -8 }, { 52, 34 }, { -52, 30 }, { -20, 30 } } do
		flora(parent, o * CFrame.new(spot[1], -0.3, spot[2]), if i % 2 == 0 then "birch" else "oak", 0.8 + i * 0.05)
		flora(parent, o * CFrame.new(spot[1] + 4, 0, spot[2] + 2), "flowers", 1.2)
	end
	crate(parent, o * CFrame.new(44, 0, 24) * CFrame.Angles(0, 0.4, 0), 1)
	crate(parent, o * CFrame.new(46, 0, 21), 0.8)
end

function builders.lake(parent, o)
	local from = o * CFrame.new(-12, 0.2, -8)
	local out = Vector3.new(Config.lake.x + 30, from.Y, Config.lake.z + 4)
	out = Vector3.new(out.X, SEA + 3.2, out.Z)
	local start = Vector3.new(from.X, SEA + 3.2, from.Z)
	pier(parent, start, out, 7)
	local head = CFrame.lookAt(out, start)
	pier(parent, (head * CFrame.new(-12, 0, 0)).Position, (head * CFrame.new(12, 0, 0)).Position, 9)
	lampPost(parent, head * CFrame.new(-11, 0, 3))
	lampPost(parent, head * CFrame.new(11, 0, 3))
	flora(parent, CFrame.new(out.X - 2, SEA - 0.9, out.Z + 9) * CFrame.Angles(0, 1.2, 0), "rowboat", 1.2)
	flora(parent, CFrame.new(start.X - 16, SEA - 0.9, start.Z + 10) * CFrame.Angles(0, 2.4, 0), "rowboat", 1.2)
	house(parent, o * CFrame.new(12, 0, 14) * CFrame.Angles(0, rad(40), 0), { w = 16, d = 12, h = 8, floors = 1, wall = rgb(122, 92, 66), roof = ROOFS[4], mat = M.WoodPlanks })
	props.bench(parent, o * CFrame.new(-8, 0, 12) * CFrame.Angles(0, rad(60), 0), 1)
	flora(parent, o * CFrame.new(22, -0.3, -4), "birch", 1.1)
	flora(parent, o * CFrame.new(-4, -0.3, 24), "blossom", 1.2)
end

function builders.bell(parent, o)
	disc(parent, o * CFrame.new(0, 1.4, 0), 14, 5, C.stoneDark, { mat = M.Slate })
	disc(parent, o * CFrame.new(0, 2.4, 0), 11.5, 1, C.stone, { mat = M.Cobblestone })
	for i = 0, 3 do
		local at = o * CFrame.Angles(0, i * math.pi / 2 + math.pi / 4, 0) * CFrame.new(0, 2.4, -9)
		part(parent, Vector3.new(3.2, 1.4, 3.2), at * CFrame.new(0, 0.7, 0), C.stoneDark, { mat = M.Slate })
		part(parent, Vector3.new(2.2, 17, 2.2), at * CFrame.new(0, 9.4, 0), C.stone, { mat = M.Limestone })
		part(parent, Vector3.new(3, 1, 3), at * CFrame.new(0, 18.2, 0), C.stoneDark, { mat = M.Slate })
	end
	local top = o * CFrame.new(0, 21.4, 0)
	part(parent, Vector3.new(17, 1.6, 17), top, C.stone, { mat = M.Limestone })
	Scenery.cone(parent, top * CFrame.new(0, 0.8, 0), 12, 9, rgb(84, 92, 98), M.RoofShingles)
	for i = 0, 1 do
		part(parent, Vector3.new(17, 1.1, 1.1), top * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, -1.3, 0), TIMBER, { mat = M.Wood, solid = false })
	end
	local bell = flora(parent, o * CFrame.new(0, 9.2, 0), "bell", 2)
	bell:SetAttribute("Reach", 3)
	part(parent, Vector3.new(0.7, 4, 0.7), o * CFrame.new(0, 18.6, 0), IRON, { mat = M.Metal, solid = false })
	-- A fire somebody keeps lit, and a shelter for the climb.
	for i = 1, 8 do
		local a = i / 8 * 2 * math.pi
		flora(parent, o * CFrame.new(24 + math.cos(a) * 2.4, -0.4, -12 + math.sin(a) * 2.4), "rock1", 0.22)
	end
	local fire = ball(parent, o * CFrame.new(24, 0.7, -12), 1.6, rgb(255, 140, 50), { glow = true, solid = false, name = "Fire" })
	CollectionService:AddTag(fire, "Fire")
	light(fire, rgb(255, 160, 80), 30, 1.6)
	props.bench(parent, o * CFrame.new(24, 0, -5.5), 0.9)
	for i, spot in { { -26, -14 }, { -30, 6 }, { 30, 12 }, { 8, -32 } } do
		flora(parent, o * CFrame.new(spot[1], -0.4, spot[2]), "snowpine", 0.6 + i * 0.08)
	end
end

function builders.ember(parent, o)
	-- A little research camp.
	for i, spot in { { 8, -10, 200 }, { -14, -8, 150 } } do
		local tent = o * CFrame.new(spot[1], 0, spot[2]) * CFrame.Angles(0, rad(spot[3]), 0)
		for _, s in { -1, 1 } do
			part(parent, Vector3.new(0.3, 9.4, 13), tent * CFrame.new(s * 2.9, 3.6, 0) * CFrame.Angles(0, 0, s * 0.66), if i == 1 then rgb(176, 158, 116) else rgb(116, 122, 92), { mat = M.Fabric })
		end
		part(parent, Vector3.new(0.4, 0.4, 14.4), tent * CFrame.new(0, 7.4, 0), TIMBER, { mat = M.Wood, solid = false })
		local lamp = ball(parent, tent * CFrame.new(0, 5.4, 0), 0.9, C.glow, { glow = true, solid = false })
		light(lamp, C.glow, 18, 1)
	end
	crate(parent, o * CFrame.new(18, 0, 2), 1.1)
	crate(parent, o * CFrame.new(18.6, 0, 6) * CFrame.Angles(0, 0.5, 0), 0.8)
	barrel(parent, o * CFrame.new(15, 0, 8))
	-- Instruments pointed at the summit.
	for i = 1, 3 do
		local at = o * CFrame.new(-4 + i * 5, 0, -26)
		for k = 0, 2 do
			part(parent, Vector3.new(0.25, 5.4, 0.25), at * CFrame.Angles(0, k * 2.09, 0) * CFrame.new(0, 2.4, 0.9) * CFrame.Angles(0.34, 0, 0), IRON, { mat = M.Metal, solid = false })
		end
		part(parent, Vector3.new(1, 1, 2.6), at * CFrame.new(0, 5.2, 0) * CFrame.Angles(0.5, i * 0.2, 0), rgb(182, 178, 170), { mat = M.Metal, solid = false })
	end
	Scenery.board(parent, o * CFrame.new(0, 4, 24), Vector3.new(9, 3, 0.4), "Emberhorn. Do not lick.", rgb(70, 56, 48), rgb(240, 200, 130))
	for _, x in { -3.6, 3.6 } do
		part(parent, Vector3.new(0.5, 6, 0.5), o * CFrame.new(x, 2.4, 24.4), TIMBER, { mat = M.Wood })
	end
end

function builders.raceway(parent, o)
	local track = Land.trackById.circuit
	-- Kerbs, tyre stacks on the outside of bends, and a gantry over the line.
	local n = #track.spots
	for i = 1, n, 2 do
		local spot, ahead = track.spots[i], track.spots[(i + 5) % n + 1]
		local cross = spot.dx * ahead.dz - spot.dz * ahead.dx -- how hard it bends here
		local right = Vector3.new(-spot.dz, 0, spot.dx)
		local here = Vector3.new(spot.x, SEA + spot.y, spot.z)
		for _, s in { -1, 1 } do
			local edge = here + right * s * (track.wide / 2 + 0.4)
			part(
				parent,
				Vector3.new(1.6, 1.2, 12.4),
				CFrame.lookAt(edge, edge + Vector3.new(spot.dx, 0, spot.dz)) * CFrame.new(0, -0.35, 0),
				if i // 2 % 2 == 0 then rgb(176, 48, 42) else rgb(226, 222, 214),
				{ mat = M.Concrete, shadow = false }
			)
		end
		if math.abs(cross) > 0.34 and i % 4 == 1 then
			local out = here - right * math.sign(cross) * (track.wide / 2 + 7)
			for k = 0, 2 do
				disc(parent, CFrame.new(out + Vector3.new(0, 1.1 + k * 1.1, 0)), 2, 1.05, if k == 1 then rgb(214, 210, 202) else rgb(36, 36, 38), { mat = M.Rubber })
			end
		end
	end
	local line = track.spots[1]
	local gate = CFrame.lookAt(Vector3.new(line.x, SEA + line.y, line.z), Vector3.new(line.x + line.dx, SEA + line.y, line.z + line.dz))
	for _, x in { -14, 14 } do
		part(parent, Vector3.new(1.4, 18, 1.4), gate * CFrame.new(x, 8, 0), IRON, { mat = M.DiamondPlate })
	end
	part(parent, Vector3.new(30, 3.6, 1.6), gate * CFrame.new(0, 16, 0), rgb(40, 40, 44), { mat = M.Metal, solid = false })
	Scenery.board(parent, gate * CFrame.new(0, 16, 1) * CFrame.Angles(0, math.pi, 0), Vector3.new(26, 3, 0.3), "REDROCK RACEWAY", rgb(150, 44, 38), C.white)
	for row = 0, 1 do
		for i = 0, 10 do
			part(
				parent,
				Vector3.new(2, 0.12, 2),
				gate * CFrame.new(-10 + i * 2, 0.28, row * 2),
				if (i + row) % 2 == 0 then rgb(236, 234, 228) else rgb(28, 28, 30),
				{ solid = false, mat = M.Concrete, shadow = false }
			)
		end
	end
	-- Grandstand.
	local stand = gate * CFrame.new(32, 0, -6) * CFrame.Angles(0, math.pi / 2, 0)
	for i = 0, 5 do
		part(parent, Vector3.new(46, 1.6 + i * 1.6, 3), stand * CFrame.new(0, (1.6 + i * 1.6) / 2 - 0.6, i * 3), rgb(148, 144, 138), { mat = M.Concrete })
		part(parent, Vector3.new(45, 0.3, 1.4), stand * CFrame.new(0, 1.2 + i * 1.6, i * 3 + 0.4), if i % 2 == 0 then rgb(162, 54, 46) else rgb(56, 82, 108), { mat = M.WoodPlanks, solid = false })
	end
	part(parent, Vector3.new(48, 0.8, 20), stand * CFrame.new(0, 20, 8) * CFrame.Angles(-0.09, 0, 0), rgb(196, 190, 178), { mat = M.Metal })
	for _, x in { -22, 0, 22 } do
		part(parent, Vector3.new(0.9, 21, 0.9), stand * CFrame.new(x, 10, 17), IRON, { mat = M.Metal })
	end
	for i = 0, 7 do
		local flag = stand * CFrame.new(-24 + i * 6.8, 20.6, -1.6)
		part(parent, Vector3.new(0.2, 5, 0.2), flag * CFrame.new(0, 2.5, 0), IRON, { mat = M.Metal, solid = false })
		part(parent, Vector3.new(3, 1.8, 0.1), flag * CFrame.new(1.5, 4, 0), ({ rgb(176, 48, 42), rgb(214, 168, 62), rgb(58, 100, 128) })[i % 3 + 1], { mat = M.Fabric, solid = false })
	end
	-- Pits.
	house(parent, o * CFrame.new(-10, 0, 18) * CFrame.Angles(0, rad(180), 0), { w = 22, d = 12, h = 8, floors = 1, wall = rgb(206, 176, 144), roof = ROOFS[1], mat = M.Sandstone })
	barrel(parent, o * CFrame.new(4, 0, 12))
	crate(parent, o * CFrame.new(6, 0, 16), 1)
end

function builders.arch(parent, o)
	local terrain = Workspace.Terrain
	-- One rib of rock left standing where everything round it wore away.
	for i = 0, 34 do
		local a = i / 34 * math.pi
		local thick = 9 + 5 * math.abs(math.cos(a)) ^ 2 + math.noise(i * 0.4, 3) * 4
		local at = o * CFrame.new(math.cos(a) * 58, math.sin(a) * 60 - 5, math.sin(a * 2) * 5)
		terrain:FillBall(at.Position, thick, if i % 6 < 3 then M.Sandstone else M.Limestone)
	end
	for i, spot in { { 28, 20 }, { -34, -16 }, { 12, -28 } } do
		flora(parent, o * CFrame.new(spot[1], -0.4, spot[2]), "cactus", 0.9 + i * 0.15)
	end
	props.bench(parent, o * CFrame.new(-16, 0, 24), 0.9)
end

function builders.choir(parent, o)
	-- A drowned amphitheatre: rings of worn steps, columns in every state of repair.
	disc(parent, o * CFrame.new(0, 0.4, 0), 24, 3, rgb(176, 168, 152), { mat = M.Limestone })
	disc(parent, o * CFrame.new(0, 0.9, 0), 13, 3, rgb(190, 182, 166), { mat = M.Marble })
	disc(parent, o * CFrame.new(0, 1, 0), 9, 3, rgb(72, 112, 116), { mat = M.Marble })
	for i = 1, 12 do
		local a = i / 12 * 2 * math.pi
		local at = o * CFrame.new(math.cos(a) * 20, 0.4, math.sin(a) * 20)
		local tall = ({ 15, 15, 6, 11, 15, 3, 15, 8, 15, 15, 4, 12 })[i]
		part(parent, Vector3.new(4, 1.2, 4), at * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, -a, 0), rgb(196, 188, 172), { mat = M.Marble })
		post(parent, at * CFrame.new(0, 1.2, 0), 1.4, tall, rgb(204, 196, 180), { mat = M.Marble })
		if tall == 15 then
			part(parent, Vector3.new(3.8, 1, 3.8), at * CFrame.new(0, 16.6, 0) * CFrame.Angles(0, -a, 0), rgb(196, 188, 172), { mat = M.Marble })
			if i % 2 == 0 or i == 1 then
				local b = (i + 1) / 12 * 2 * math.pi
				local p, q = (at * CFrame.new(0, 17.8, 0)).Position, (o * CFrame.new(math.cos(b) * 20, 18.2, math.sin(b) * 20)).Position
				if i ~= 5 then
					part(
						parent,
						Vector3.new(2.6, 1.6, (q - p).Magnitude * (if i == 1 or i == 9 then 1 else 0.45)),
						CFrame.lookAt(p, q) * CFrame.new(0, 0, -(q - p).Magnitude * (if i == 1 or i == 9 then 0.5 else 0.2)),
						rgb(188, 180, 164),
						{ mat = M.Marble }
					)
				end
			end
		else
			post(parent, at * CFrame.new(3, 0.6, 3) * CFrame.Angles(0, a, 1.5), 1.35, 5, rgb(196, 188, 172), { mat = M.Marble })
		end
		flora(parent, at * CFrame.new(1.8, 0, -1), "fern", 0.9)
	end
	props.crystals(parent, o * CFrame.new(0, 1, 0), 0.9)
	flora(parent, o * CFrame.new(-34, -0.3, 8), "palm", 1.1)
	flora(parent, o * CFrame.new(-30, -0.3, 18), "palm", 0.9)
end

function builders.harbour(parent, o)
	house(parent, o * CFrame.new(-6, 0, -18) * CFrame.Angles(0, rad(180), 0), { w = 24, d = 14, h = 8.6, floors = 2, wall = rgb(150, 82, 62), roof = ROOFS[2], mat = M.Brick })
	house(parent, o * CFrame.new(26, 0, -12) * CFrame.Angles(0, rad(150), 0), { w = 16, d = 12, h = 8, floors = 1, wall = rgb(116, 138, 146), roof = ROOFS[4], mat = M.WoodPlanks })
	Scenery.lighthouse(parent, o * CFrame.new(38, 0, 24) * CFrame.Angles(0, rad(200), 0))
	-- Piers out over the shallows. The shore is wherever the ground meets the water.
	local shore = o.Z
	while Land.height(o.X, shore) > SEA + 1 and shore < o.Z + 400 do
		shore += 4
	end
	local deck = SEA + 4
	pier(parent, Vector3.new(o.X, deck, math.min(shore - 60, o.Z + 40)), Vector3.new(o.X, deck, shore + 66), 11)
	for i, z in { shore + 18, shore + 48 } do
		for _, s in { -1, 1 } do
			pier(parent, Vector3.new(o.X + s * 5, deck, z), Vector3.new(o.X + s * 36, deck, z), 6)
			flora(parent, CFrame.new(o.X + s * (18 + i * 5), SEA - 1, z - 7) * CFrame.Angles(0, s * 1.4, 0), "rowboat", 1.5)
		end
		lampPost(parent, CFrame.new(o.X + 5, deck, z + 4))
	end
	crate(parent, CFrame.new(o.X - 3.6, deck, shore + 30), 1)
	crate(parent, CFrame.new(o.X - 3.4, deck, shore + 33.4), 0.9)
	barrel(parent, CFrame.new(o.X + 4, deck, shore + 60))
	-- The very old anchor.
	local anchor = o * CFrame.new(8, 0, 16)
	part(parent, Vector3.new(1.2, 13, 1.2), anchor * CFrame.new(0, 6, 0) * CFrame.Angles(0, 0, 0.12), IRON, { mat = M.CorrodedMetal })
	part(parent, Vector3.new(7, 1.1, 1.1), anchor * CFrame.new(-0.6, 11, 0) * CFrame.Angles(0, 0, 0.12), IRON, { mat = M.CorrodedMetal })
	for _, s in { -1, 1 } do
		part(parent, Vector3.new(6, 1.4, 1.4), anchor * CFrame.new(s * 2.6 + 0.6, 1.4, 0) * CFrame.Angles(0, 0, s * 0.6), IRON, { mat = M.CorrodedMetal })
	end
	for i, spot in { { -36, 10 }, { -30, 26 }, { 14, 34 }, { 48, 4 }, { -14, 38 } } do
		flora(parent, onLand(o.X + spot[1], o.Z + spot[2]) * CFrame.new(0, -0.3, 0), "palm", 0.9 + i * 0.08)
	end
end

function builders.elder(parent, o)
	local tree = flora(parent, o * CFrame.new(0, -3, 0), "elder", 1)
	tree:SetAttribute("Reach", 3.2)
	-- Roots like walls, mushrooms, lanterns, and things left at the foot of it.
	for i = 1, 9 do
		local a = i / 9 * 2 * math.pi
		local arm = o * CFrame.Angles(0, a, 0)
		blob(parent, arm * CFrame.new(0, 0.6, -13) * CFrame.Angles(-0.2, 0.2, 0), Vector3.new(4.6, 7, 17), rgb(92, 74, 56), { mat = M.Wood })
		blob(parent, arm * CFrame.new(1, -0.4, -23) * CFrame.Angles(-0.12, 0.35, 0), Vector3.new(2.8, 4, 12), rgb(86, 70, 54), { mat = M.Wood })
		if i % 3 == 0 then
			props.lantern(parent, arm * CFrame.new(6, 0, -30), 1.2)
		else
			flora(parent, arm * CFrame.new(5, 0, -20), "fern", 1.6)
		end
		flora(parent, arm * CFrame.new(-4, 0, -34), if i % 2 == 0 then "bush" else "flowers", 1.2)
	end
	props.mushroom(parent, o * CFrame.new(20, 0, -14), 0.9)
	props.mushroom(parent, o * CFrame.new(-24, 0, 6), 1.2)
	props.nest(parent, o * CFrame.new(14, 0, 22), 1.2)
end

function builders.stones(parent, o)
	disc(parent, o * CFrame.new(0, 0.2, 0), 7, 2, C.stoneDark, { mat = M.Slate })
	for i = 1, 9 do
		local a = (i - 0.5) / 9 * 2 * math.pi
		local at = o * CFrame.new(math.cos(a) * 21, -1, math.sin(a) * 21)
		local facing = CFrame.lookAt(at.Position, o.Position - Vector3.yAxis)
		if i ~= 9 then
			flora(parent, facing, "monolith", 1.15 + i % 3 * 0.12)
			local rune = part(parent, Vector3.new(1, 1, 0.3), facing * CFrame.new(0, 8, -2.5) * CFrame.Angles(0, 0, math.pi / 4), C.rift, { glow = true, solid = false, name = "Rune" })
			rune:SetAttribute("Stone", i)
			light(rune, C.rift, 14, 0.8)
		else
			-- The gap where a ninth stone should be.
			disc(parent, facing * CFrame.new(0, 1.3, 0), 3.4, 0.6, rgb(74, 62, 52), { mat = M.Ground, solid = false })
		end
		flora(parent, o * CFrame.new(math.cos(a + 0.3) * 27, 0, math.sin(a + 0.3) * 27), "tallgrass", 1.2)
	end
end

-- Roads over water stand on stone piers.
local function bridges(parent: Instance)
	for _, track in Land.tracks do
		local run = 0
		for i, spot in track.spots do
			local over = Land.at(spot.x, spot.z).bridge
			if not over then
				run = 0
				continue
			end
			run += 1
			local at = Vector3.new(spot.x, SEA + spot.y, spot.z)
			local after = track.spots[i % #track.spots + 1]
			local cf = CFrame.lookAt(at, Vector3.new(after.x, SEA + after.y, after.z))
			part(parent, Vector3.new(track.wide + 3, 2, 7.6), cf * CFrame.new(0, -1, 0), rgb(150, 144, 134), { mat = M.Concrete, name = "Deck" })
			part(parent, Vector3.new(track.wide, 0.3, 7.6), cf * CFrame.new(0, 0.02, 0), rgb(76, 76, 80), { mat = M.Asphalt, solid = false, shadow = false })
			for _, s in { -1, 1 } do
				part(parent, Vector3.new(1.1, 3, 7.6), cf * CFrame.new(s * (track.wide / 2 + 1), 1.4, 0), rgb(164, 156, 144), { mat = M.Limestone })
				part(parent, Vector3.new(1.6, 0.6, 7.6), cf * CFrame.new(s * (track.wide / 2 + 1), 3.1, 0), rgb(142, 136, 126), { mat = M.Slate, solid = false })
			end
			if run % 4 == 2 then
				part(parent, Vector3.new(track.wide + 2, 34, 4), CFrame.new(at) * cf.Rotation * CFrame.new(0, -18.6, 0), rgb(136, 130, 122), { mat = M.Cobblestone })
			end
		end
	end
end

-- Marker posts along the roads, so you can follow them in the dark.
local function markers(parent: Instance)
	for _, track in Land.tracks do
		if track.id ~= "circuit" then
			for i = 6, #track.spots - 4, 11 do
				local spot = track.spots[i]
				local s = if i % 2 == 0 then 1 else -1
				local x, z = spot.x - spot.dz * s * (track.wide / 2 + 3), spot.z + spot.dx * s * (track.wide / 2 + 3)
				if not Land.at(spot.x, spot.z).bridge and Land.height(x, z) > SEA + 3 then
					local at = onLand(x, z)
					part(parent, Vector3.new(0.7, 4.4, 0.7), at * CFrame.new(0, 1.6, 0), rgb(214, 208, 196), { mat = M.Wood })
					part(parent, Vector3.new(0.8, 0.7, 0.8), at * CFrame.new(0, 3.2, 0), rgb(214, 92, 46), { glow = true, solid = false, shadow = false })
				end
			end
		end
	end
end

function Landmarks.build(): Folder
	local folder = Instance.new("Folder")
	folder.Name = "Wilds"
	for _, place in Config.places do
		local model = Instance.new("Model")
		model.Name = place.name
		builders[place.id](model, Land.place(place.id))
		waystone(model, Landmarks.stoneAt(place.id), place.id)
		model.Parent = folder
	end
	local roads = Instance.new("Model")
	roads.Name = "Roads"
	bridges(roads)
	markers(roads)
	roads.Parent = folder
	folder.Parent = Workspace
	return folder
end

return Landmarks
