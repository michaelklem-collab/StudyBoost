--!strict
-- The shapes of the vehicles. Each is described once and comes out twice: as smooth
-- meshes, and as plain parts for games or phones where meshes are switched off.
--
-- Front is -Z. Everything is measured from the middle of the vehicle.

local Forge = require(script.Parent.Forge)
local Vehicles = require(script.Parent.Parent.Config.Vehicles)

local Bodies = {}

export type Block = { size: Vector3, cf: CFrame, round: string?, color: Color3 }
-- `tint` says whose colour it takes: the first or second paint colour, or its own.
export type Layer = { mesh: Forge.Mesh, material: Enum.Material, tint: string, clear: number, shine: number, blocks: { Block } }
export type Body = { layers: { Layer }, wheel: { Layer }, lamps: { Vector3 }, tails: { Vector3 }, pipes: { Vector3 }, props: { { at: Vector3, radius: number } } }

type Section = Forge.Section

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local WHITE = Color3.new(1, 1, 1)
local BLACK, IRON, CHROME = rgb(26, 26, 28), rgb(72, 74, 78), rgb(196, 200, 206)
local LEATHER, TAN, WOOD, PALE = rgb(66, 44, 34), rgb(150, 108, 72), rgb(122, 82, 50), rgb(226, 214, 186)

local M = Enum.Material

-- A layer to add shapes to.
local function layer(material: Enum.Material, tint: string, clear: number?, shine: number?): Layer
	return { mesh = Forge.new(), material = material, tint = tint, clear = clear or 0, shine = shine or 0, blocks = {} }
end

local function moved(l: Layer, from: number, cf: CFrame)
	for i = from, #l.mesh.points do
		l.mesh.points[i] = cf * l.mesh.points[i]
		l.mesh.normals[i] = cf:VectorToWorldSpace(l.mesh.normals[i])
	end
end

local function s(z: number, w: number, low: number, high: number, round: number?, top: number?): Section
	return { z = z, w = w, low = low, high = high, round = round, top = top }
end

local function loft(l: Layer, sections: { Section }, color: Color3?, at: CFrame?)
	local cf, tone = at or CFrame.identity, color or WHITE
	local first = #l.mesh.points + 1
	local low: number = math.huge
	local tall: number = 0
	for _, x in sections do
		low = math.min(low, x.low)
	end
	for _, x in sections do
		tall = math.max(tall, x.high - low, 0.1)
	end
	Forge.loft(l.mesh, sections, function(p)
		-- Darker underneath, where little light reaches.
		return tone:Lerp(Color3.new(0, 0, 0), 0.34 * (1 - math.clamp((p.Y - low) / tall * 2.2, 0, 1)))
	end)
	-- The caps come out white; give them the colour too.
	for i = first, #l.mesh.colors do
		if l.mesh.colors[i] == WHITE then
			l.mesh.colors[i] = tone
		end
	end
	moved(l, first, cf)
	for i = 1, #sections - 1 do
		local a, b = sections[i], sections[i + 1]
		if b.z - a.z > 0.35 then
			local lo, hi = (a.low + b.low) / 2, (a.high + b.high) / 2
			table.insert(l.blocks, { size = Vector3.new((a.w + b.w) / 2, hi - lo, b.z - a.z), cf = cf * CFrame.new(0, (lo + hi) / 2, (a.z + b.z) / 2), color = tone })
		end
	end
end

local function box(l: Layer, size: Vector3, cf: CFrame, color: Color3?, round: number?)
	local h = size / 2
	loft(l, { s(-h.Z, size.X, -h.Y, h.Y, round or 9), s(h.Z, size.X, -h.Y, h.Y, round or 9) }, color, cf)
end

local function tube(l: Layer, path: { Vector3 }, radius: number, color: Color3?, sides: number?)
	local tone = color or WHITE
	local radii = {}
	for i in path do
		radii[i] = radius
	end
	Forge.tube(l.mesh, path, radii, sides or 7, function()
		return tone
	end)
	for i = 1, #path - 1 do
		local a, b = path[i], path[i + 1]
		table.insert(l.blocks, {
			size = Vector3.new((b - a).Magnitude, radius * 2, radius * 2),
			cf = CFrame.lookAt((a + b) / 2, b, if math.abs((b - a).Unit.Y) > 0.95 then Vector3.zAxis else Vector3.yAxis) * CFrame.Angles(0, math.pi / 2, 0),
			round = "cylinder",
			color = tone,
		})
	end
end

local function lump(l: Layer, at: Vector3, size: Vector3, color: Color3?, rows: number?)
	local tone = color or WHITE
	Forge.lump(l.mesh, at, size, rows or 7, 12, function()
		return 1
	end, function()
		return tone
	end)
	table.insert(l.blocks, { size = size, cf = CFrame.new(at), round = "ball", color = tone })
end

-- Something turned on a lathe: discs, drums, rims. The outline is (radius, sideways).
local function disc(l: Layer, outline: { { number } }, at: CFrame, color: Color3?, sides: number?)
	local tone = color or WHITE
	local first = #l.mesh.points + 1
	Forge.lathe(l.mesh, outline, sides or 18, tone)
	moved(l, first, at)
	local radius: number = 0
	local a: number = outline[1][2]
	local b: number = a
	for _, spot in outline do
		radius = math.max(radius, spot[1])
		a = math.min(a, spot[2])
		b = math.max(b, spot[2])
	end
	table.insert(l.blocks, { size = Vector3.new(math.max(0.1, b - a), radius * 2, radius * 2), cf = at * CFrame.new((a + b) / 2, 0, 0), round = "cylinder", color = tone })
end

-- A thin flat panel with two sides: sails, fins, glass.
local function sheet(l: Layer, corners: { Vector3 }, color: Color3?)
	local tone = color or WHITE
	local a, b, c, d = corners[1], corners[2], corners[3], corners[4]
	local normal = (b - a):Cross(c - a).Unit
	for _, side in { 1, -1 } do
		local first = #l.mesh.points
		for _, p in corners do
			table.insert(l.mesh.points, p + normal * 0.04 * side)
			table.insert(l.mesh.normals, normal * side)
			table.insert(l.mesh.colors, tone)
		end
		table.insert(l.mesh.faces, if side == 1 then { first + 1, first + 2, first + 3 } else { first + 1, first + 3, first + 2 })
		table.insert(l.mesh.faces, if side == 1 then { first + 1, first + 3, first + 4 } else { first + 1, first + 4, first + 3 })
	end
	local across, down = (b + c - a - d) / 2, (c + d - a - b) / 2
	table.insert(l.blocks, { size = Vector3.new(across.Magnitude, 0.12, down.Magnitude), cf = CFrame.fromMatrix((a + b + c + d) / 4, across.Unit, normal), color = tone })
end

-- Wheels: a tyre with some belly, a dished rim and five spokes. The axle is X.
local function wheel(radius: number, wide: number, rim: Color3, knobbly: boolean): { Layer }
	local rubber = layer(M.Rubber, "own")
	local r, w = radius, wide / 2
	disc(
		rubber,
		{ { r * 0.62, -w * 0.9 }, { r * 0.86, -w }, { r * 0.97, -w * 0.8 }, { r, -w * 0.4 }, { r, w * 0.4 }, { r * 0.97, w * 0.8 }, { r * 0.86, w }, { r * 0.62, w * 0.9 } },
		CFrame.identity,
		BLACK,
		22
	)
	if knobbly then
		for i = 1, 16 do
			local a = i / 16 * 2 * math.pi
			box(rubber, Vector3.new(wide * 0.9, 0.24, 0.3), CFrame.Angles(a, 0, 0) * CFrame.new(0, r, 0), rgb(34, 34, 36), 12)
		end
	end
	local metal = layer(M.Metal, "own", 0, 0.15)
	disc(metal, { { r * 0.64, -w * 0.88 }, { r * 0.6, -w * 0.4 }, { r * 0.6, w * 0.4 }, { r * 0.64, w * 0.88 } }, CFrame.identity, rim, 20)
	for _, side in { -1, 1 } do
		disc(metal, { { 0.02, side * w * 0.86 }, { r * 0.17, side * w * 0.82 }, { r * 0.2, side * w * 0.5 } }, CFrame.identity, CHROME, 12)
	end
	for i = 1, 5 do
		local a = i / 5 * 2 * math.pi
		box(metal, Vector3.new(w * 1.3, r * 0.5, r * 0.2), CFrame.Angles(a, 0, 0) * CFrame.new(0, r * 0.38, 0), rim, 5)
	end
	return { rubber, metal }
end

local function chair(soft: Layer, x: number, y: number, z: number, wide: number, color: Color3)
	loft(soft, { s(-1.1, wide, -0.3, 0.28, 3), s(0.9, wide, -0.36, 0.14, 3) }, color, CFrame.new(x, y, z))
	loft(soft, { s(-0.24, wide * 0.94, -0.2, 2.2, 3, 0.8), s(0.24, wide, -0.2, 2.3, 3, 0.8) }, color, CFrame.new(x, y, z + 1.05) * CFrame.Angles(0.16, 0, 0))
end

local function steering(trim: Layer, x: number, y: number, z: number)
	local ring = {}
	local cf = CFrame.new(x, y, z) * CFrame.Angles(-1.05, 0, 0)
	for i = 0, 12 do
		local a = i / 12 * 2 * math.pi
		ring[i + 1] = cf * Vector3.new(math.cos(a) * 0.62, 0, math.sin(a) * 0.62)
	end
	tube(trim, ring, 0.08, BLACK, 5)
	tube(trim, { cf.Position, cf * Vector3.new(0, -1.3, 0) }, 0.08, IRON, 5)
	tube(trim, { ring[1], ring[7] }, 0.06, CHROME, 5)
end

type Kit = { paint: Layer, second: Layer, trim: Layer, soft: Layer, glass: Layer, glow: Layer }

local function start(paintMaterial: Enum.Material?, shine: number?): (Body, Kit)
	local kit = {
		paint = layer(paintMaterial or M.SmoothPlastic, "first", 0, shine or 0.16),
		second = layer(M.SmoothPlastic, "second", 0, 0.08),
		trim = layer(M.Metal, "own", 0, 0.12),
		soft = layer(M.Fabric, "own"),
		glass = layer(M.Glass, "own", 0.62, 0.2),
		glow = layer(M.Neon, "own"),
	}
	return { layers = { kit.paint, kit.second, kit.trim, kit.soft, kit.glass, kit.glow }, wheel = {}, lamps = {}, tails = {}, pipes = {}, props = {} }, kit
end

local function lamp(body: Body, k: Kit, x: number, y: number, z: number, size: number, back: boolean?)
	for _, side in { -1, 1 } do
		local at = Vector3.new(x * side, y, z)
		if back then
			lump(k.glow, at, Vector3.new(size * 1.5, size * 0.7, 0.3), rgb(255, 58, 44), 5)
			table.insert(body.tails, at)
		else
			disc(k.trim, { { size * 0.4, 0.5 }, { size * 0.62, 0.1 }, { size * 0.6, -0.14 }, { size * 0.5, -0.2 } }, CFrame.new(at) * CFrame.Angles(0, -math.pi / 2, 0), CHROME, 14)
			lump(k.glow, at + Vector3.new(0, 0, -0.06), Vector3.new(size, size, 0.4), rgb(255, 244, 214), 6)
			table.insert(body.lamps, at)
		end
	end
end

local builders: { [string]: () -> Body } = {}

function builders.buggy(): Body
	local body, k = start(nil, 0.1)
	-- A stubby tub with a scooped nose, slung inside a roll cage.
	loft(k.paint, { s(-5.7, 2.6, -0.5, 0.1, 3), s(-5.2, 3.6, -0.8, 0.5, 3.4), s(-3.6, 4.3, -1, 1, 3.6, 0.86), s(-1.9, 4.8, -1.1, 1.25, 4, 0.9), s(-1.2, 5, -1.1, 0.75, 4.4, 0.96) })
	loft(k.paint, { s(-1.4, 5, -1.1, 0.35, 5), s(2.1, 5, -1.1, 0.4, 5), s(2.6, 5, -1.1, 0.9, 5) })
	for _, x in { -1, 1 } do
		loft(k.paint, { s(-1.4, 0.44, -1, 0.85, 4), s(0.6, 0.44, -1, 0.62, 4), s(2.6, 0.44, -1, 1.1, 4) }, nil, CFrame.new(x * 2.36, 0, 0))
		-- Mudguards
		loft(
			k.second,
			{ s(-2.1, 1.5, -0.1, 0.08, 3), s(-1.1, 1.8, 0.55, 0.78, 3), s(0.3, 1.85, 0.72, 0.95, 3), s(1.5, 1.8, 0.4, 0.62, 3), s(2.2, 1.6, -0.2, 0, 3) },
			nil,
			CFrame.new(x * 3.35, 0.35, -4)
		)
		loft(k.second, { s(-2.2, 1.6, -0.2, 0, 3), s(-1.3, 1.9, 0.5, 0.72, 3), s(0, 1.9, 0.78, 1, 3), s(1.4, 1.9, 0.5, 0.72, 3), s(2.2, 1.6, -0.1, 0.1, 3) }, nil, CFrame.new(x * 3.45, 0.45, 4))
		-- Suspension arms and shocks
		tube(k.trim, { Vector3.new(x * 1.9, -0.6, -3.7), Vector3.new(x * 3, -1.2, -4) }, 0.16, IRON)
		tube(k.trim, { Vector3.new(x * 1.7, 0.7, -3.6), Vector3.new(x * 2.7, -0.9, -4) }, 0.24, rgb(214, 160, 40))
		tube(k.trim, { Vector3.new(x * 1.7, -0.7, 3.4), Vector3.new(x * 3, -1.2, 4) }, 0.16, IRON)
		tube(k.trim, { Vector3.new(x * 1.7, 1.4, 3.4), Vector3.new(x * 2.8, -0.9, 4) }, 0.24, rgb(214, 160, 40))
		-- The cage
		tube(k.trim, { Vector3.new(x * 2.3, 0.6, -1.9), Vector3.new(x * 2.05, 3.9, -0.5), Vector3.new(x * 2, 4.35, 0.6), Vector3.new(x * 2, 4.3, 2.2), Vector3.new(x * 2.2, 0.8, 2.6) }, 0.17, IRON)
		tube(k.trim, { Vector3.new(x * 2, 4.25, 2.2), Vector3.new(x * 1.9, 1.5, 5.2) }, 0.15, IRON)
	end
	for _, spot in { { 3.9, -0.5 }, { 4.35, 0.6 }, { 4.3, 2.2 } } do
		tube(k.trim, { Vector3.new(-2.03, spot[1], spot[2]), Vector3.new(2.03, spot[1], spot[2]) }, 0.15, IRON)
	end
	tube(k.trim, { Vector3.new(-2.2, 0.9, 2.6), Vector3.new(2, 4.2, 2.3) }, 0.12, IRON)
	-- Bull bar, engine, exhausts, a spare wheel and a jerry can
	tube(k.trim, { Vector3.new(-1.9, -0.6, -5.2), Vector3.new(-1.7, 0.5, -6.1), Vector3.new(1.7, 0.5, -6.1), Vector3.new(1.9, -0.6, -5.2) }, 0.17, IRON)
	tube(k.trim, { Vector3.new(-1.6, -0.3, -6), Vector3.new(1.6, -0.3, -6) }, 0.14, IRON)
	loft(k.trim, { s(2.8, 3, -0.9, 0.9, 5), s(5.4, 2.6, -0.8, 1.1, 5) }, rgb(58, 60, 64))
	for _, x in { -1, 1 } do
		for i = 0, 2 do
			disc(
				k.trim,
				{ { 0.02, -0.5 }, { 0.42, -0.45 }, { 0.42, 0.35 }, { 0.3, 0.5 }, { 0.02, 0.55 } },
				CFrame.new(x * 0.95, 1.15, 3.3 + i * 0.85) * CFrame.Angles(0, 0, math.pi / 2 - x * 0.35),
				CHROME,
				10
			)
		end
		tube(k.trim, { Vector3.new(x * 1.2, 0.1, 3.6), Vector3.new(x * 1.7, 0.3, 5), Vector3.new(x * 1.5, 1.2, 5.9), Vector3.new(x * 1.5, 1.5, 6.5) }, 0.22, CHROME, 9)
		table.insert(body.pipes, Vector3.new(x * 1.5, 1.5, 6.5))
		chair(k.soft, x * 1.35, -0.55, 0.9, 1.9, LEATHER)
	end
	box(k.second, Vector3.new(1.7, 1.3, 0.7), CFrame.new(-1.4, 3.4, 3.2) * CFrame.Angles(0.72, 0, 0), nil, 6)
	loft(k.trim, { s(-1.9, 4.2, 0.55, 1.2, 4), s(-1.35, 4.2, 0.4, 1.1, 4) }, rgb(40, 40, 44))
	steering(k.trim, -1.35, 1.3, -0.75)
	lamp(body, k, 1.25, 0.6, -5, 0.85)
	-- A row of lamps on the roof
	for i = -1, 1 do
		disc(k.trim, { { 0.3, 0.4 }, { 0.44, 0 }, { 0.4, -0.12 } }, CFrame.new(i * 1.15, 4.6, -0.55) * CFrame.Angles(0, -math.pi / 2, 0), BLACK, 12)
		lump(k.glow, Vector3.new(i * 1.15, 4.6, -0.62), Vector3.new(0.7, 0.7, 0.2), rgb(255, 236, 190), 5)
	end
	lamp(body, k, 1.9, 0.9, 5.5, 0.6, true)
	body.wheel = wheel(1.75, 1.7, rgb(206, 206, 202), true)
	return body
end

function builders.roadster(): Body
	local body, k = start(nil, 0.24)
	loft(k.paint, {
		s(-7.5, 3.6, -1.15, -0.55, 3),
		s(-7.1, 5.2, -1.35, -0.15, 3.4),
		s(-6, 6.2, -1.45, 0.3, 4, 0.9),
		s(-4, 6.5, -1.5, 0.62, 4.4, 0.86),
		s(-1.6, 6.5, -1.5, 0.86, 4.6, 0.84),
		s(-0.9, 6.5, -1.5, 0.6, 5, 0.92),
		s(3, 6.7, -1.5, 0.62, 5, 0.92),
		s(3.6, 6.8, -1.5, 1.02, 4.6, 0.82),
		s(5.6, 6.7, -1.35, 0.98, 4.4, 0.82),
		s(7, 6, -1, 0.72, 4, 0.86),
		s(7.4, 5, -0.7, 0.42, 3.4, 0.9),
	})
	-- Hips over the wheels, and a long power bulge down the bonnet
	for _, x in { -1, 1 } do
		loft(
			k.paint,
			{ s(-2.4, 0.9, 0, 0.4, 2.4), s(-1.2, 1.5, -0.2, 0.86, 2.6), s(0.2, 1.7, -0.3, 1.02, 2.6), s(1.6, 1.5, -0.2, 0.84, 2.6), s(3, 0.8, 0, 0.5, 2.4) },
			nil,
			CFrame.new(x * 2.45, 0, -4.7)
		)
		loft(
			k.paint,
			{ s(-3.4, 0.6, 0, 0.5, 2.4), s(-1.4, 1.5, -0.2, 1.05, 2.6), s(0.2, 1.7, -0.3, 1.24, 2.6), s(1.8, 1.4, -0.2, 0.98, 2.6), s(2.8, 0.8, 0, 0.6, 2.4) },
			nil,
			CFrame.new(x * 2.55, 0, 4.5)
		)
		-- Wheel arches, side scoops, sills
		for _, z in { -4.7, 4.6 } do
			disc(k.trim, { { 0.02, x * 0.34 }, { 1.66, x * 0.34 }, { 1.72, 0 } }, CFrame.new(x * 3.02, -0.8, z), BLACK, 22)
		end
		loft(k.trim, { s(-1.1, 0.2, -0.3, 0.2, 3), s(1.1, 0.34, -0.55, 0.42, 3) }, BLACK, CFrame.new(x * 3.28, -0.3, 1.4))
		loft(k.second, { s(-3, 0.3, -0.25, 0.1, 4), s(3, 0.3, -0.25, 0.1, 4) }, nil, CFrame.new(x * 3.2, -1.25, 0))
		-- Humps behind the seats, mirrors, pipes
		loft(k.paint, { s(3, 1.5, 0.5, 2, 2.6, 0.9), s(4, 1.45, 0.6, 1.85, 2.6, 0.9), s(6.6, 0.7, 0.6, 0.95, 2.4) }, nil, CFrame.new(x * 1.4, 0, 0))
		tube(k.trim, { Vector3.new(x * 2.9, 0.7, -1), Vector3.new(x * 3.5, 1.25, -1) }, 0.07, IRON, 5)
		loft(k.paint, { s(-0.3, 0.7, -0.16, 0.2, 2.4), s(0.12, 0.9, -0.24, 0.26, 2.6) }, nil, CFrame.new(x * 3.7, 1.36, -0.95))
		disc(k.trim, { { 0.02, 0.1 }, { 0.3, 0.12 }, { 0.38, -0.2 }, { 0.36, 0.7 } }, CFrame.new(x * 1.5, -0.95, 7.1) * CFrame.Angles(0, math.pi / 2, 0), CHROME, 14)
		table.insert(body.pipes, Vector3.new(x * 1.5, -0.95, 7.6))
		chair(k.soft, x * 1.4, -0.4, 1.3, 1.9, TAN)
	end
	loft(k.second, { s(-6.9, 0.9, 0.05, 0.2, 5), s(-4, 1.3, 0.5, 0.92, 4), s(-1.5, 1.5, 0.7, 1.02, 4) })
	loft(k.trim, { s(-1.05, 4.9, 0.3, 0.72, 5), s(3.1, 5, 0.3, 0.72, 5) }, rgb(38, 30, 28))
	-- Grille, splitter, screen
	loft(k.trim, { s(-7.62, 2.8, -0.95, -0.55, 3), s(-7.2, 3.6, -1.05, -0.4, 3) }, BLACK)
	loft(k.trim, { s(-7.7, 5, -1.5, -1.36, 6), s(-6, 6.3, -1.5, -1.36, 6) }, BLACK)
	loft(k.trim, { s(6.4, 4.6, -1.4, -0.8, 5), s(7.5, 4.2, -1.2, -0.8, 5) }, BLACK)
	sheet(k.glass, { Vector3.new(-2.7, 0.8, -1.35), Vector3.new(2.7, 0.8, -1.35), Vector3.new(2.2, 2.3, -0.1), Vector3.new(-2.2, 2.3, -0.1) }, rgb(170, 206, 214))
	tube(k.trim, { Vector3.new(-2.75, 0.75, -1.4), Vector3.new(-2.24, 2.34, -0.08), Vector3.new(2.24, 2.34, -0.08), Vector3.new(2.75, 0.75, -1.4) }, 0.08, CHROME, 6)
	steering(k.trim, -1.4, 1.15, -0.35)
	lamp(body, k, 2.25, 0.05, -6.6, 0.8)
	lamp(body, k, 2, 0.35, 7.3, 0.62, true)
	body.wheel = wheel(1.4, 1.25, rgb(196, 200, 206), false)
	return body
end

-- A look for any land car: round, finned, from a future somebody dreamed of long ago.
function builders.comet(): Body
	local body, k = start(M.Metal, 0.32)
	loft(k.paint, {
		s(-8, 0.9, -0.5, 0.2, 2),
		s(-7.4, 2.4, -0.95, 0.62, 2.1),
		s(-6, 4.2, -1.3, 1.02, 2.3),
		s(-3.4, 5.3, -1.45, 1.26, 2.5),
		s(-1.2, 5.6, -1.5, 1.2, 2.8, 0.95),
		s(-0.7, 5.6, -1.5, 0.6, 3.4),
		s(2.9, 5.6, -1.5, 0.62, 3.4),
		s(3.4, 5.6, -1.5, 1.5, 2.6, 0.9),
		s(5.4, 4.6, -1.2, 1.36, 2.2),
		s(7.4, 2.6, -0.75, 0.86, 2),
	})
	disc(k.trim, { { 0.02, 0 }, { 0.34, 0.5 }, { 0.42, 1 } }, CFrame.new(0, -0.15, -8.5) * CFrame.Angles(0, -math.pi / 2, 0), CHROME, 14)
	for _, x in { -1, 1 } do
		loft(k.paint, { s(-2.6, 0.7, -0.4, 0.2, 2), s(-1, 1.5, -0.9, 0.95, 2.2), s(0.6, 1.6, -1, 1, 2.2), s(2.4, 1.2, -0.8, 0.5, 2.2), s(3.6, 0.4, -0.5, 0, 2) }, nil, CFrame.new(x * 2.55, 0, -4.6))
		loft(k.paint, { s(-3.6, 0.4, -0.5, 0.1, 2), s(-1.2, 1.5, -0.9, 0.9, 2.2), s(0.6, 1.7, -1, 1, 2.2), s(3.2, 0.8, -0.5, 0.7, 2.2) }, nil, CFrame.new(x * 2.6, 0, 4.6))
		-- Tail fins, and a rocket under each
		loft(k.second, { s(-3.4, 0.2, 0, 0.3, 3), s(0, 0.34, 0, 1.7, 3), s(2.2, 0.2, 0.6, 2.9, 3), s(2.8, 0.1, 1.3, 2.9, 3) }, nil, CFrame.new(x * 2.9, 0.7, 5.2) * CFrame.Angles(0, 0, -x * 0.16))
		disc(k.trim, { { 0.02, -0.4 }, { 0.5, -0.3 }, { 0.66, 0.5 }, { 0.56, 0.9 }, { 0.44, 0.7 } }, CFrame.new(x * 1.5, -0.3, 6.6) * CFrame.Angles(0, -math.pi / 2, 0), CHROME, 16)
		lump(k.glow, Vector3.new(x * 1.5, -0.3, 7.3), Vector3.new(0.8, 0.8, 0.3), rgb(120, 224, 255), 5)
		table.insert(body.pipes, Vector3.new(x * 1.5, -0.3, 7.7))
		-- Side spears
		loft(k.trim, { s(-3, 0.08, -0.03, 0.03, 3), s(0, 0.16, -0.16, 0.16, 3), s(3, 0.08, -0.03, 0.03, 3) }, CHROME, CFrame.new(x * 2.86, -0.35, 0.4))
		chair(k.soft, x * 1.4, -0.4, 1.3, 1.9, PALE)
	end
	loft(k.trim, { s(-0.85, 4.4, 0.3, 0.72, 4), s(3, 4.4, 0.3, 0.72, 4) }, rgb(48, 52, 66))
	-- A bubble of a windscreen
	loft(k.glass, { s(-1.7, 1.6, 1, 1.5, 2), s(-1.2, 3.6, 0.9, 2.3, 2), s(-0.5, 4.3, 0.9, 2.9, 2), s(-0.2, 4.4, 0.9, 3, 2) }, rgb(176, 220, 235))
	steering(k.trim, -1.4, 1.2, -0.2)
	lamp(body, k, 2.8, 0.1, -6.6, 0.9)
	lamp(body, k, 3.25, 2.2, 8.1, 0.5, true)
	body.wheel = wheel(1.4, 1.1, CHROME, false)
	return body
end

-- Another look for land cars: a grand old tourer with running boards and brass lamps.
function builders.heritage(): Body
	local body, k = start(nil, 0.2)
	loft(k.paint, { s(-5.4, 2.7, -1, 1.5, 6, 0.94), s(-1.4, 3.6, -1, 1.7, 6, 0.94), s(-0.9, 4.6, -1, 1.6, 6) })
	loft(k.paint, { s(-1, 4.9, -1, 0.45, 7), s(2.5, 5, -1, 0.45, 7), s(2.9, 5, -1, 1.6, 6), s(5.2, 4.7, -0.9, 1.6, 4, 0.94), s(6.3, 3.6, -0.6, 1, 3) })
	for _, x in { -1, 1 } do
		loft(k.paint, { s(-1, 0.4, -0.9, 1.5, 6), s(0, 0.4, -0.9, 1.05, 6), s(1.9, 0.4, -0.9, 1.05, 6), s(2.9, 0.4, -0.9, 1.6, 6) }, nil, CFrame.new(x * 2.35, 0, 0))
		-- Sweeping wings joined by the running board
		loft(k.second, {
			s(-6.5, 1.2, -1, -0.8, 3),
			s(-5.7, 1.4, 0.45, 0.7, 3),
			s(-4.6, 1.5, 0.85, 1.1, 3),
			s(-3.4, 1.5, 0.5, 0.75, 3),
			s(-2, 1.5, -0.95, -0.7, 3),
			s(1.8, 1.5, -1, -0.78, 3),
			s(3, 1.5, 0.3, 0.55, 3),
			s(4.5, 1.6, 0.95, 1.2, 3),
			s(5.8, 1.5, 0.4, 0.65, 3),
			s(6.6, 1.3, -0.7, -0.5, 3),
		}, nil, CFrame.new(x * 3.05, 0, 0))
		for i = 0, 5 do
			box(k.trim, Vector3.new(0.06, 1, 0.12), CFrame.new(x * (1.66 + i * 0.03), 0.4, -4 + i * 0.42) * CFrame.Angles(0.25, 0, 0), IRON)
		end
		tube(k.trim, { Vector3.new(x * 1.5, -0.8, 3), Vector3.new(x * 1.6, -1, 6.9) }, 0.17, CHROME, 8)
		table.insert(body.pipes, Vector3.new(x * 1.6, -1, 7))
		chair(k.soft, x * 1.3, -0.4, 1.3, 1.9, rgb(126, 42, 38))
	end
	-- Radiator, with a little winged cap
	loft(k.trim, { s(-5.75, 2.5, -1, 1.55, 5, 0.86), s(-5.35, 2.7, -1, 1.65, 5, 0.86) }, rgb(204, 168, 92))
	for i = -4, 4 do
		box(k.trim, Vector3.new(0.09, 2, 0.1), CFrame.new(i * 0.23, 0.2, -5.78), IRON)
	end
	lump(k.trim, Vector3.new(0, 1.9, -5.5), Vector3.new(0.4, 0.5, 0.4), rgb(214, 176, 96), 5)
	loft(k.trim, { s(-0.1, 1.5, -0.05, 0.05, 2), s(0.3, 0.6, -0.05, 0.05, 2) }, rgb(214, 176, 96), CFrame.new(0, 2.1, -5.5))
	tube(k.trim, { Vector3.new(-3, -0.8, -6.6), Vector3.new(0, -0.95, -6.9), Vector3.new(3, -0.8, -6.6) }, 0.2, CHROME, 8)
	loft(k.trim, { s(-0.8, 4.2, 0.3, 0.52, 5), s(2.8, 4.2, 0.3, 0.52, 5) }, rgb(52, 36, 30))
	sheet(k.glass, { Vector3.new(-2.1, 1.6, -0.95), Vector3.new(2.1, 1.6, -0.95), Vector3.new(2, 3.3, -0.6), Vector3.new(-2, 3.3, -0.6) }, rgb(190, 214, 214))
	tube(k.trim, { Vector3.new(-2.15, 1.5, -0.98), Vector3.new(-2.04, 3.35, -0.58), Vector3.new(2.04, 3.35, -0.58), Vector3.new(2.15, 1.5, -0.98) }, 0.09, rgb(204, 168, 92), 6)
	-- The folded hood, a trunk, and the spare
	loft(k.soft, { s(2.7, 4.6, 1.5, 2.3, 3), s(4, 4.5, 1.5, 2.2, 3), s(4.6, 4.2, 1.5, 1.8, 3) }, rgb(196, 180, 146))
	disc(k.trim, { { 0.7, -0.4 }, { 1.3, -0.5 }, { 1.4, 0 }, { 1.3, 0.4 }, { 0.7, 0.3 } }, CFrame.new(0, 0.4, 6.7) * CFrame.Angles(0.12, math.pi / 2, 0), BLACK, 18)
	steering(k.trim, -1.3, 1.5, -0.1)
	lamp(body, k, 1.75, 1, -5.7, 1.05)
	lamp(body, k, 2.7, 0.2, 6.6, 0.5, true)
	body.wheel = wheel(1.4, 0.85, rgb(214, 176, 96), false)
	return body
end

function builders.skimmer(): Body
	local body, k = start(nil, 0.18)
	-- The rubber skirt it floats on
	loft(k.trim, { s(-6.2, 2.4, -1.5, -0.7, 2.2), s(-5, 4.8, -1.8, -0.4, 2.4), s(-2, 6.5, -1.9, -0.3, 2.6), s(4, 6.6, -1.9, -0.3, 2.6), s(6, 5.6, -1.7, -0.4, 2.4) }, rgb(40, 42, 46))
	loft(k.paint, {
		s(-7, 0.8, -0.3, 0.25, 2),
		s(-6, 3, -0.6, 0.55, 2.6),
		s(-4, 5.2, -0.65, 0.75, 3.4, 0.86),
		s(-1.8, 5.9, -0.65, 0.95, 4, 0.8),
		s(3.4, 5.9, -0.65, 0.9, 4, 0.8),
		s(5.8, 5.2, -0.6, 0.6, 3.6, 0.86),
	})
	loft(k.second, { s(-5.2, 1, 0.45, 0.72, 3), s(-3.2, 2.2, 0.7, 1.5, 3, 0.7), s(-2, 2.4, 0.7, 1.7, 3, 0.7), s(-1.7, 2.2, 0.7, 1.3, 3, 0.7) })
	sheet(k.glass, { Vector3.new(-1.3, 1.5, -2.4), Vector3.new(1.3, 1.5, -2.4), Vector3.new(1, 2.9, -1.6), Vector3.new(-1, 2.9, -1.6) }, rgb(150, 206, 220))
	-- One long saddle, like a jet ski
	loft(k.soft, { s(-1.7, 1.3, 0.6, 1.1, 3), s(0, 1.7, 0.6, 1.25, 3), s(3.4, 1.8, 0.6, 1.35, 3), s(3.9, 1.6, 0.6, 1.9, 3) }, rgb(44, 42, 46))
	tube(k.trim, { Vector3.new(-1.5, 2.1, -1.3), Vector3.new(0, 1.8, -1.6), Vector3.new(1.5, 2.1, -1.3) }, 0.11, BLACK, 6)
	-- The great fan and its rudders
	local ring = {}
	for i = 0, 20 do
		local a = i / 20 * 2 * math.pi
		ring[i + 1] = Vector3.new(math.cos(a) * 2.3, 2.9 + math.sin(a) * 2.3, 5)
	end
	tube(k.second, ring, 0.26, nil, 8)
	for i = 1, 3 do
		local a = i / 3 * 2 * math.pi + 0.5
		tube(k.trim, { Vector3.new(0, 2.9, 5.2), Vector3.new(math.cos(a) * 2.3, 2.9 + math.sin(a) * 2.3, 5.1) }, 0.08, IRON, 5)
	end
	for _, x in { -0.9, 0.9 } do
		loft(k.paint, { s(-0.6, 0.1, -1.9, 1.9, 3), s(0.7, 0.1, -1.6, 1.6, 3) }, nil, CFrame.new(x, 2.9, 6.1))
	end
	tube(k.trim, { Vector3.new(-1.6, 0.6, 4.4), Vector3.new(0, 2.9, 5), Vector3.new(1.6, 0.6, 4.4) }, 0.16, IRON, 6)
	table.insert(body.props, { at = Vector3.new(0, 2.9, 4.9), radius = 2.1 })
	for _, x in { -1, 1 } do
		loft(k.second, { s(-4.6, 0.1, -0.12, 0.12, 3), s(3.8, 0.1, -0.16, 0.16, 3) }, nil, CFrame.new(x * 2.96, 0.05, 0.6))
		table.insert(body.pipes, Vector3.new(x * 2, -1.2, 6))
	end
	lamp(body, k, 1, 0.35, -5.6, 0.6)
	lamp(body, k, 1.9, 0.3, 5.8, 0.5, true)
	return body
end

function builders.skyskiff(): Body
	local body, k = start(M.Wood, 0)
	-- A clinker-built rowing boat with other ideas
	loft(k.paint, {
		s(-7.6, 0.3, 0.7, 1.9, 2.4),
		s(-6.6, 1.5, -0.4, 1.6, 2.4, 1.25),
		s(-4.4, 3.3, -1.3, 1.15, 2.8, 1.2),
		s(-1, 4.3, -1.7, 0.9, 3, 1.15),
		s(3, 4.1, -1.6, 0.95, 3, 1.15),
		s(6, 3, -1.1, 1.3, 3, 1.15),
		s(6.8, 2.6, -0.7, 1.5, 3, 1.15),
	})
	loft(k.trim, { s(-5.4, 1.8, 0.7, 1.18, 3), s(-3, 3, 0.4, 1.04, 4), s(3, 3.7, 0.4, 0.98, 4), s(6, 2.8, 0.7, 1.32, 4) }, rgb(70, 48, 32))
	for _, x in { -1, 1 } do
		tube(k.trim, {
			Vector3.new(x * 0.2, 2, -7.6),
			Vector3.new(x * 1.05, 1.62, -6.4),
			Vector3.new(x * 1.95, 1.2, -4.4),
			Vector3.new(x * 2.44, 0.98, -1),
			Vector3.new(x * 2.34, 1.02, 3),
			Vector3.new(x * 1.74, 1.4, 6),
			Vector3.new(x * 1.5, 1.6, 6.8),
		}, 0.15, WOOD, 6)
		-- Wings of canvas on bent poles
		local a, b = Vector3.new(x * 2.3, 1.2, -3.2), Vector3.new(x * 9.4, 3, -1.8)
		local c, d = Vector3.new(x * 8.2, 2.7, 1.2), Vector3.new(x * 2.2, 1.1, 2.4)
		local mid, tail = Vector3.new(x * 5.8, 2.5, -3), Vector3.new(x * 5.4, 2.05, 2.3)
		sheet(k.second, if x > 0 then { a, mid, tail, d } else { mid, a, d, tail })
		sheet(k.second, if x > 0 then { mid, b, c, tail } else { b, mid, tail, c })
		tube(k.trim, { a, mid, b, c, tail, d }, 0.13, WOOD, 6)
		tube(k.trim, { mid, tail }, 0.09, WOOD, 5)
		tube(k.trim, { Vector3.new(x * 0.3, 7.2, -0.4), mid }, 0.04, PALE, 4)
		tube(k.trim, { Vector3.new(x * 0.3, 7.2, -0.4), b }, 0.04, PALE, 4)
		-- A propeller on each side at the back
		tube(k.trim, { Vector3.new(x * 1.6, 0.7, 5), Vector3.new(x * 3.5, 1.3, 5.6) }, 0.16, IRON, 6)
		loft(k.trim, { s(-0.8, 0.4, -0.2, 0.2, 2), s(0, 0.8, -0.4, 0.4, 2), s(0.8, 0.6, -0.3, 0.3, 2) }, rgb(176, 122, 62), CFrame.new(x * 3.5, 1.3, 5.7))
		table.insert(body.props, { at = Vector3.new(x * 3.5, 1.3, 6.6), radius = 1.7 })
		table.insert(body.pipes, Vector3.new(x * 3.5, 1.3, 7))
		-- Lanterns fore and aft
		lump(k.glow, Vector3.new(x * 1.9, 1.7, 6.6), Vector3.new(0.6, 0.8, 0.6), rgb(255, 208, 120), 6)
		table.insert(body.lamps, Vector3.new(x * 0.6, 1.5, -7))
	end
	-- Mast, a small sail, benches and a tiller
	tube(k.trim, { Vector3.new(0, 0.4, -0.4), Vector3.new(0, 7.6, -0.4) }, 0.17, WOOD, 7)
	tube(k.trim, { Vector3.new(0, 3, -0.4), Vector3.new(0, 3.3, 5.4) }, 0.1, WOOD, 6)
	sheet(k.second, { Vector3.new(0, 7.2, -0.3), Vector3.new(0, 5.4, 2.7), Vector3.new(0, 3.5, 5.1), Vector3.new(0, 3.2, -0.3) })
	for _, z in { -2.4, 1.6 } do
		box(k.soft, Vector3.new(3.5, 0.3, 1.5), CFrame.new(0, -0.05, z), TAN)
	end
	tube(k.trim, { Vector3.new(0, 1.7, 3), Vector3.new(0, 1.5, 6.6) }, 0.1, WOOD, 6)
	loft(k.second, { s(6.8, 0.12, -1.4, 1.6, 3), s(8.6, 0.1, -0.9, 1.1, 3) })
	lump(k.glow, Vector3.new(0, 1.2, -8), Vector3.new(0.7, 0.9, 0.7), rgb(255, 208, 120), 6)
	return body
end

local built: { [string]: Body } = {}

-- `skin` changes the look of a land car. Unknown skins, or ones that don't fit, do nothing.
function Bodies.look(id: string, skin: string?): string
	local car = Vehicles.byId[id]
	return if car and car.mode == "land" and skin and skin ~= "" and builders[skin] and not Vehicles.byId[skin] then skin else id
end

function Bodies.build(look: string): Body
	if not built[look] then
		built[look] = builders[look]()
		for _, list in { built[look].layers, built[look].wheel } do
			for i = #list, 1, -1 do
				if #list[i].mesh.faces == 0 then
					table.remove(list, i)
				end
			end
		end
	end
	return built[look]
end

-- One propeller blade pair, drawn as a part by whoever spins it.
Bodies.looks = { "buggy", "roadster", "skimmer", "skyskiff", "comet", "heritage" }

return Bodies
