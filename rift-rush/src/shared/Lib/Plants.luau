--!strict
-- What grows in Everhum, as meshes. Each kind has a woody part and a leafy part (either
-- can be missing), standing on the origin and about life size at scale 1.

local Forge = require(script.Parent.Forge)

export type Layer = { mesh: Forge.Mesh, material: Enum.Material, colors: { Color3 }, twoSided: boolean, sway: boolean }

local Plants = {}

local M = Enum.Material
local v3 = Vector3.new
local gray = Forge.gray

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local BARK = { rgb(104, 82, 62), rgb(92, 74, 58), rgb(116, 94, 74) }
local OAK = { rgb(96, 128, 52), rgb(82, 116, 48), rgb(112, 138, 58), rgb(74, 108, 50) }
local PINE = { rgb(82, 112, 70), rgb(74, 104, 66), rgb(92, 120, 72) }
local BLOSSOM = { rgb(238, 178, 198), rgb(230, 162, 186), rgb(244, 196, 210) }
local AUTUMN = { rgb(196, 122, 44), rgb(206, 146, 52), rgb(178, 88, 40) }

local function bark(tall: number): (number, number) -> Color3
	return function(i, k)
		return gray(0.62 + 0.3 * math.clamp(i / tall, 0, 1) + 0.12 * math.sin(k * 2.4 + i))
	end
end

-- `far` versions are for the distance and for small phones: the same outline with a
-- fraction of the leaves, each one bigger.
type Make = (boolean) -> (Forge.Mesh, Forge.Mesh)

-- One leafy clump, with a dark middle so you can't see daylight straight through.
local function clump(mesh: Forge.Mesh, rng: Random, at: Vector3, size: Vector3, leaves: number, long: number, heart: Vector3, far: boolean)
	Forge.foliage(mesh, rng, at, size, if far then leaves // 4 else leaves, if far then long * 1.9 else long, heart:Lerp(at, 0.55))
	Forge.lump(mesh, at, size * (if far then 0.7 else 0.54), if far then 4 else 5, if far then 6 else 8, function(d)
		return 0.9 + 0.1 * math.sin(d.X * 5) * math.cos(d.Z * 4)
	end, function(d)
		return gray((if far then 0.62 else 0.46) + 0.26 * d.Y)
	end)
end

-- Trunk, flared roots, a handful of limbs, and a clump of leaves at the end of each.
local function broadleaf(far: boolean, seed: number, tall: number, spread: number, leaves: number, long: number, flatness: number): (Forge.Mesh, Forge.Mesh)
	local rng = Random.new(seed)
	local wood, crown = Forge.new(), Forge.new()
	local lean = v3(rng:NextNumber(-0.06, 0.06), 0, rng:NextNumber(-0.06, 0.06))
	local function trunkAt(t: number): Vector3
		return v3(0, tall * 0.6 * t, 0) + lean * tall * t * t * 2
	end
	local path, radii = { v3(0, -1.4, 0) }, { tall * 0.075 }
	for i = 0, 5 do
		table.insert(path, trunkAt(i / 5))
		table.insert(radii, tall * (0.046 - 0.022 * i / 5) * (if i == 0 then 1.4 else 1))
	end
	Forge.tube(wood, path, radii, if far then 5 else 9, bark(6), 0.12)
	if not far then
		for i = 1, 5 do
			local a = i / 5 * 2 * math.pi + rng:NextNumber(-0.3, 0.3)
			local out = v3(math.cos(a), 0, math.sin(a))
			Forge.tube(wood, { v3(0, tall * 0.06, 0), out * tall * 0.06 + v3(0, tall * 0.024, 0), out * tall * 0.13 - v3(0, 0.5, 0) }, { tall * 0.026, tall * 0.02, tall * 0.007 }, 5, bark(3))
		end
	end
	local heart = trunkAt(1) + v3(0, tall * 0.06, 0)
	local limbs = 7
	local each = leaves // (limbs + 3)
	for i = 1, limbs do
		local a = i / limbs * 2 * math.pi + rng:NextNumber(-0.35, 0.35)
		local from = trunkAt(rng:NextNumber(0.6, 0.95))
		local reach = spread * rng:NextNumber(0.5, 0.74)
		local tip = from + v3(math.cos(a) * reach, tall * rng:NextNumber(0.08, 0.24), math.sin(a) * reach)
		local bend = from:Lerp(tip, 0.5) + v3(0, tall * 0.04, 0)
		Forge.tube(wood, { from, bend, tip }, { tall * 0.02, tall * 0.013, tall * 0.004 }, if far then 3 else 6, bark(3))
		local size = spread * rng:NextNumber(0.78, 1)
		clump(crown, rng, tip, v3(size, size * flatness, size), each, long, heart, far)
	end
	clump(crown, rng, heart + v3(spread * 0.14, tall * 0.2, 0), v3(spread * 1.1, spread * flatness, spread * 1.1), each * 2, long, heart, far)
	clump(crown, rng, heart + v3(-spread * 0.22, tall * 0.15, spread * 0.16), v3(spread, spread * flatness, spread), each, long, heart, far)
	return wood, crown
end

local function pine(far: boolean, seed: number, tall: number, wide: number): (Forge.Mesh, Forge.Mesh)
	local rng = Random.new(seed)
	local wood, needles = Forge.new(), Forge.new()
	Forge.tube(wood, { v3(0, -1.4, 0), v3(0, tall * 0.3, 0), v3(0, tall * 0.95, 0) }, { tall * 0.026, tall * 0.02, tall * 0.003 }, if far then 5 else 8, bark(3), 0.08)
	local tiers = if far then 11 else 15
	for t = 1, tiers do
		local up = 0.13 + 0.85 * (t - 1) / (tiers - 1)
		local y = tall * up
		local reach = wide * (0.04 + 0.5 * (1 - up) ^ 0.8)
		local boughs = if far then 8 else math.max(5, math.floor(13 - t * 0.5))
		local wideness = if far then 0.85 else 0.42
		for i = 1, boughs do
			local a = (i + t * 0.5 + rng:NextNumber(-0.3, 0.3)) / boughs * 2 * math.pi
			local out = v3(math.cos(a), 0, math.sin(a))
			local flat = v3(-out.Z, 0, out.X)
			local r = reach * rng:NextNumber(0.78, 1.16)
			local along = (out - Vector3.yAxis * rng:NextNumber(0.3, 0.55)).Unit
			local light = 0.6 + 0.3 * up + rng:NextNumber(-0.09, 0.09)
			local root = v3(0, y + tall * 0.028, 0)
			local normal = (out + Vector3.yAxis * 0.7).Unit
			-- Each bough is one long frond with shorter ones either side.
			Forge.leaf(needles, root, along, flat, r, r * wideness, normal, gray(light))
			if not far then
				for _, s in { -1, 1 } do
					Forge.leaf(needles, root + along * r * 0.28, (along + flat * s * 0.7).Unit, (flat - along * s * 0.4).Unit, r * 0.56, r * 0.22, normal, gray(light * 0.94))
					Forge.leaf(needles, root + along * r * 0.56, (along + flat * s * 0.6).Unit, (flat - along * s * 0.4).Unit, r * 0.42, r * 0.17, normal, gray(math.min(1, light * 1.1)))
				end
			end
		end
	end
	-- The dark middle is a cone that stays well inside the boughs.
	Forge.tube(needles, { v3(0, tall * 0.13, 0), v3(0, tall * 0.4, 0), v3(0, tall * 0.7, 0), v3(0, tall * 0.96, 0) }, { wide * 0.15, wide * 0.13, wide * 0.07, 0.05 }, 7, function()
		return gray(0.5)
	end)
	return wood, needles
end

local function palm(far: boolean, seed: number, tall: number): (Forge.Mesh, Forge.Mesh)
	local rng = Random.new(seed)
	local wood, fronds = Forge.new(), Forge.new()
	local path, radii = {}, {}
	for i = 0, 9 do
		local t = i / 9
		table.insert(path, v3(tall * 0.22 * t * t, tall * t - (if i == 0 then 1.2 else 0), 0))
		table.insert(radii, tall * (0.036 - 0.014 * t) * (if i % 2 == 0 then 1.12 else 0.94))
	end
	Forge.tube(wood, path, radii, if far then 5 else 9, function(i, _)
		return gray(if i % 2 == 0 then 0.95 else 0.7)
	end)
	local top = path[#path]
	for i = 1, 17 do
		local a = i / 17 * 2 * math.pi * 2.02 + rng:NextNumber(-0.1, 0.1)
		local out = v3(math.cos(a), 0, math.sin(a))
		local flat = v3(-out.Z, 0, out.X)
		local lift = if i % 2 == 0 then 0.75 else 0.3
		local long = tall * rng:NextNumber(0.46, 0.6)
		local at = top
		local steps = if far then 4 else 9
		for s = 1, steps do -- leaflets either side of an arching rib
			local t = s / steps
			local along = (out + Vector3.yAxis * (lift - t * 1.35)).Unit
			local nextAt = at + along * long / steps
			for _, side in { -1, 1 } do
				Forge.leaf(
					fronds,
					at,
					(along * 0.75 + flat * side - Vector3.yAxis * 0.35).Unit,
					along,
					long * 0.3 * math.sin(math.pi * (0.15 + t * 0.8)),
					long * (if far then 0.26 else 0.11),
					(Vector3.yAxis + out * 0.3).Unit,
					gray(0.66 + 0.3 * t)
				)
			end
			at = nextAt
		end
	end
	return wood, fronds
end

local function bush(seed: number, wide: number, tall: number, long: number, count: number): Forge.Mesh
	local rng = Random.new(seed)
	local mesh = Forge.new()
	for i = 1, 4 do
		local a = i * 1.7
		Forge.foliage(mesh, rng, v3(math.cos(a) * wide * 0.2, tall * 0.42, math.sin(a) * wide * 0.2), v3(wide * 0.66, tall * 0.9, wide * 0.66), count // 4, long, v3(0, 0, 0))
	end
	Forge.lump(mesh, v3(0, tall * 0.34, 0), v3(wide * 0.72, tall * 0.8, wide * 0.72), 5, 8, function()
		return 1
	end, function()
		return gray(0.4)
	end)
	return mesh
end

-- Weathered stone: a ball pushed about by three sizes of noise, then cut flat in places.
local function boulder(seed: number, size: Vector3, cuts: number): Forge.Mesh
	local rng = Random.new(seed)
	local mesh = Forge.new()
	local planes: { { n: Vector3, d: number } } = {}
	for i = 1, cuts do
		planes[i] = { n = rng:NextUnitVector(), d = rng:NextNumber(0.62, 0.86) }
	end
	local o = seed * 7.13
	Forge.lump(mesh, v3(0, size.Y * 0.3, 0), size, 12, 18, function(d)
		local r = 1 + 0.26 * math.noise(d.X * 1.6 + o, d.Y * 1.6, d.Z * 1.6) + 0.1 * math.noise(d.X * 5, d.Y * 5 + o, d.Z * 5)
		for _, plane in planes do
			local dot = d:Dot(plane.n)
			if dot * r > plane.d then
				r = plane.d / dot
			end
		end
		return r
	end, function(d)
		return gray(math.clamp(0.72 + 0.24 * d.Y + 0.24 * math.noise(d.X * 4 + o, d.Y * 7, d.Z * 4), 0.35, 1))
	end)
	return mesh
end

local function fern(seed: number): Forge.Mesh
	local rng = Random.new(seed)
	local mesh = Forge.new()
	for i = 1, 11 do
		local a = i / 11 * 2 * math.pi + rng:NextNumber(-0.2, 0.2)
		local out = v3(math.cos(a), 0, math.sin(a))
		local flat = v3(-out.Z, 0, out.X)
		local at, long = v3(0, 0, 0), rng:NextNumber(3.6, 5)
		for s = 1, 6 do
			local t = s / 6
			local along = (out + Vector3.yAxis * (2.1 - t * 2.9)).Unit
			for _, side in { -1, 1 } do
				Forge.leaf(mesh, at, (flat * side + along * 0.5).Unit, along, long * 0.3 * (1.1 - t), long * 0.13, (Vector3.yAxis + out * 0.4).Unit, gray(0.55 + 0.4 * t))
			end
			at += along * long / 6
		end
	end
	return mesh
end

local function reeds(seed: number, count: number, tall: number, spread: number): Forge.Mesh
	local rng = Random.new(seed)
	local mesh = Forge.new()
	for _ = 1, count do
		local a, d = rng:NextNumber(0, 6.28), math.sqrt(rng:NextNumber()) * spread
		local tip = v3(rng:NextNumber(-0.3, 0.3), 1, rng:NextNumber(-0.3, 0.3)).Unit
		local long = tall * rng:NextNumber(0.6, 1.1)
		Forge.leaf(mesh, v3(math.cos(a) * d, -0.2, math.sin(a) * d), tip, v3(math.cos(a * 3), 0, math.sin(a * 3)), long, long * 0.09, (Vector3.yAxis + tip * 0.4).Unit, gray(rng:NextNumber(0.65, 1)))
	end
	return mesh
end

-- Flowers keep their own colours; only the stems are green.
local function blooms(seed: number, count: number, spread: number): Forge.Mesh
	local rng = Random.new(seed)
	local mesh = Forge.new()
	local palette = { rgb(236, 226, 236), rgb(224, 178, 60), rgb(196, 84, 112), rgb(122, 104, 196) }
	for i = 1, count do
		local a, d = rng:NextNumber(0, 6.28), math.sqrt(rng:NextNumber()) * spread
		local root, tall = v3(math.cos(a) * d, -0.1, math.sin(a) * d), rng:NextNumber(0.9, 1.9)
		local head = root + v3(rng:NextNumber(-0.2, 0.2), tall, rng:NextNumber(-0.2, 0.2))
		Forge.leaf(mesh, root, (head - root).Unit, v3(1, 0, 0), tall, 0.12, Vector3.yAxis, rgb(92, 122, 58))
		Forge.leaf(mesh, root, v3(0.6, 0.7, 0.3).Unit, v3(0, 0, 1), 0.7, 0.24, Vector3.yAxis, rgb(98, 130, 60))
		local color = palette[(i + seed) % #palette + 1]
		for k = 0, 4 do
			local b = k / 5 * 2 * math.pi
			local out = v3(math.cos(b), 0.35, math.sin(b)).Unit
			Forge.leaf(mesh, head, out, v3(-math.sin(b), 0, math.cos(b)), 0.42, 0.34, (Vector3.yAxis + out * 0.3).Unit, color)
		end
	end
	return mesh
end

local function cactus(seed: number): Forge.Mesh
	local rng = Random.new(seed)
	local mesh = Forge.new()
	local function ribs(i: number, k: number): Color3
		return gray(if k % 2 == 0 then 0.95 else 0.6 + i * 0.02)
	end
	Forge.tube(mesh, { v3(0, -0.6, 0), v3(0, 3, 0), v3(0, 7, 0), v3(0, 9.4, 0), v3(0, 10, 0) }, { 0.9, 1, 1, 0.8, 0.1 }, 14, ribs, 0.03)
	for i, s in { -1, 1 } do
		local y = 3.4 + rng:NextNumber(0, 1.8)
		Forge.tube(
			mesh,
			{ v3(0, y, 0), v3(s * 1.7, y + 0.1, 0), v3(s * 2.3, y + 0.9, 0), v3(s * 2.35, y + 2.6 + i * 0.6, 0), v3(s * 2.35, y + 3.1 + i * 0.6, 0) },
			{ 0.55, 0.6, 0.62, 0.54, 0.08 },
			10,
			ribs
		)
	end
	return mesh
end

local function snag(seed: number, tall: number): Forge.Mesh
	local rng = Random.new(seed)
	local mesh = Forge.new()
	Forge.tube(mesh, { v3(0, -1, 0), v3(0.3, tall * 0.4, 0.1), v3(-0.3, tall * 0.8, 0.3), v3(0.2, tall, 0) }, { 1, 0.62, 0.36, 0.05 }, 8, bark(4), 0.14)
	for i = 1, 7 do
		local a = rng:NextNumber(0, 6.28)
		local from = v3(0, tall * (0.35 + i * 0.07), 0)
		local out = v3(math.cos(a), 0.55, math.sin(a)) * tall * rng:NextNumber(0.16, 0.34)
		Forge.tube(mesh, { from, from + out * 0.6, from + out + v3(0, tall * 0.08, 0) }, { 0.3, 0.17, 0.03 }, 5, bark(3))
	end
	return mesh
end

local builders: { [string]: (boolean) -> { Layer } } = {}

local function layer(mesh: Forge.Mesh, material: Enum.Material, colors: { Color3 }, leafy: boolean): Layer
	return { mesh = mesh, material = material, colors = colors, twoSided = leafy, sway = leafy }
end

local function treeOf(make: Make, colors: { Color3 }, trunk: { Color3 }?): (boolean) -> { Layer }
	return function(far)
		local wood, crown = make(far)
		return { layer(wood, M.Wood, trunk or BARK, false), layer(crown, M.LeafyGrass, colors, true) }
	end
end

builders.oak = treeOf(function(far)
	return broadleaf(far, 11, 27, 13, 2100, 1.55, 0.78)
end, OAK)
builders.elm = treeOf(function(far)
	return broadleaf(far, 29, 35, 13, 2200, 1.65, 0.98)
end, OAK)
builders.birch = treeOf(function(far)
	return broadleaf(far, 5, 26, 8, 1500, 1.1, 1.15)
end, { rgb(148, 160, 74), rgb(164, 168, 80) }, { rgb(214, 208, 198), rgb(200, 196, 188) })
builders.blossom = treeOf(function(far)
	return broadleaf(far, 47, 17, 11, 2100, 1.2, 0.72)
end, BLOSSOM, { rgb(84, 64, 60) })
builders.frostbloom = treeOf(function(far)
	return broadleaf(far, 47, 17, 10, 1700, 1.05, 0.72)
end, { rgb(150, 226, 236), rgb(176, 190, 255), rgb(140, 240, 220) }, { rgb(196, 206, 222) })
builders.autumn = treeOf(function(far)
	return broadleaf(far, 61, 24, 12, 1900, 1.5, 0.8)
end, AUTUMN)
builders.pine = treeOf(function(far)
	return pine(far, 3, 38, 20)
end, PINE)
builders.fir = treeOf(function(far)
	return pine(far, 8, 27, 15)
end, PINE)
builders.snowpine = treeOf(function(far)
	return pine(far, 3, 32, 17)
end, { rgb(196, 210, 212), rgb(170, 190, 192) })
builders.palm = treeOf(function(far)
	return palm(far, 4, 21)
end, { rgb(104, 136, 58), rgb(120, 146, 62) }, { rgb(152, 126, 96), rgb(140, 114, 86) })
builders.bush = function()
	return { layer(bush(2, 6, 4, 0.8, 620), M.LeafyGrass, OAK, true) }
end
builders.scrub = function()
	return { layer(bush(6, 4.4, 2.4, 0.55, 420), M.LeafyGrass, { rgb(142, 134, 84), rgb(124, 122, 78) }, true) }
end
builders.fern = function()
	return { layer(fern(7), M.LeafyGrass, { rgb(88, 122, 52), rgb(74, 110, 50) }, true) }
end
builders.reeds = function()
	return { layer(reeds(5, 60, 5, 2.6), M.LeafyGrass, { rgb(128, 138, 72), rgb(146, 146, 84) }, true) }
end
builders.tallgrass = function()
	return { layer(reeds(9, 90, 2.4, 3), M.LeafyGrass, { rgb(116, 134, 62), rgb(134, 142, 70) }, true) }
end
builders.flowers = function()
	return { layer(blooms(3, 13, 2.2), M.SmoothPlastic, { rgb(255, 255, 255) }, true) }
end
builders.cactus = function()
	return { layer(cactus(4), M.LeafyGrass, { rgb(92, 122, 72), rgb(104, 128, 80) }, false) }
end
builders.snag = function()
	return { layer(snag(9, 15), M.Wood, { rgb(126, 112, 98), rgb(74, 66, 62) }, false) }
end
for i, size in { v3(7, 5.4, 6), v3(9, 5, 7), v3(5.4, 7, 5) } do
	builders["rock" .. i] = function()
		return { layer(boulder(i * 3, size, 7), M.Slate, { rgb(136, 132, 126), rgb(122, 118, 114), rgb(146, 140, 130) }, false) }
	end
end

-- Things that don't grow, but are easiest to make the same way.
builders.elder = treeOf(function(far)
	return broadleaf(far, 77, 124, 58, 5400, 4.2, 0.62)
end, OAK, { rgb(96, 78, 60) })
builders.monolith = function()
	local mesh = boulder(21, v3(6, 17, 4), 9)
	return { layer(mesh, M.Slate, { rgb(128, 126, 122), rgb(114, 112, 110) }, false) }
end
builders.bell = function()
	local mesh = Forge.new()
	Forge.lathe(mesh, { { 0.1, 4.4 }, { 0.9, 4.3 }, { 1.5, 3.8 }, { 1.7, 2.6 }, { 2, 1.4 }, { 2.7, 0.4 }, { 2.9, 0 }, { 2.6, 0 }, { 1.8, 1.3 }, { 1.4, 3.6 }, { 0.1, 4 } }, 24, Color3.new(1, 1, 1))
	-- The lathe spins round X; stand the bell up.
	for i, p in mesh.points do
		mesh.points[i] = v3(-p.Y, p.X, p.Z)
		local n = mesh.normals[i]
		mesh.normals[i] = v3(-n.Y, n.X, n.Z)
	end
	return { layer(mesh, M.Metal, { rgb(150, 112, 58) }, true) }
end
builders.rowboat = function()
	local hull = Forge.new()
	local white = Color3.new(1, 1, 1)
	Forge.loft(hull, {
		{ z = -6.4, w = 0.3, low = 1.3, high = 2.6, round = 2 },
		{ z = -4.6, w = 2.6, low = 0.4, high = 2.2, round = 2.4 },
		{ z = -1.5, w = 4.3, low = 0, high = 1.8, round = 2.6 },
		{ z = 2.4, w = 4.2, low = 0.1, high = 1.8, round = 2.6 },
		{ z = 5, w = 3, low = 0.4, high = 2, round = 2.8 },
	}, function(p)
		return gray(if p.Y > 1.55 then 1 else 0.6 + p.Y * 0.16)
	end)
	local seats = Forge.new()
	for _, z in { -2.6, 0.6, 3.4 } do
		Forge.loft(seats, { { z = z - 0.5, w = 3.9, low = 1.85, high = 2.05 }, { z = z + 0.5, w = 3.9, low = 1.85, high = 2.05 } })
	end
	Forge.lump(seats, v3(0, 1.7, -0.4), v3(3.6, 0.5, 8.6), 5, 12, function()
		return 1
	end, function()
		return Color3.new(0.3, 0.27, 0.25):Lerp(white, 0.02)
	end)
	return { layer(hull, M.Wood, { rgb(146, 72, 54), rgb(62, 96, 112), rgb(196, 184, 160) }, false), layer(seats, M.WoodPlanks, { rgb(150, 116, 78) }, false) }
end

-- How solid each kind is: the radius and height of the trunk you bump into.
Plants.solid = {
	oak = { 1.7, 14 },
	elm = { 2, 18 },
	birch = { 1.3, 13 },
	blossom = { 1.1, 9 },
	frostbloom = { 1.1, 9 },
	autumn = { 1.5, 13 },
	pine = { 1.3, 22 },
	fir = { 1, 16 },
	snowpine = { 1.2, 18 },
	palm = { 0.9, 14 },
	cactus = { 1.2, 9 },
	snag = { 0.9, 9 },
	rock1 = { 2.9, 3.4 },
	rock2 = { 3.6, 3.2 },
	rock3 = { 2.3, 4.6 },
	elder = { 7.4, 60 },
	monolith = { 2.4, 11 },
} :: { [string]: { number } }

function Plants.kinds(): { string }
	local list = {}
	for kind in builders do
		table.insert(list, kind)
	end
	table.sort(list)
	return list
end

-- Kinds worth having a lighter version of.
Plants.hasFar = { oak = true, elm = true, birch = true, blossom = true, frostbloom = true, autumn = true, elder = true, pine = true, fir = true, snowpine = true, palm = true } :: { [string]: boolean }

function Plants.build(kind: string, far: boolean?): { Layer }
	return builders[kind](far == true)
end

return Plants
