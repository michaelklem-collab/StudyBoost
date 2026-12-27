--!strict
-- Builds real 3D meshes out of numbers: trunks, leafy crowns, boulders, car bodies.
-- Only lists of points and triangles come out; client/World/Meshes turns them into
-- MeshParts. Colours are brightness more than hue, so one mesh can be tinted many ways.

export type Mesh = { points: { Vector3 }, normals: { Vector3 }, colors: { Color3 }, faces: { { number } } }

local Forge = {}

local UP = Vector3.yAxis

function Forge.new(): Mesh
	return { points = {}, normals = {}, colors = {}, faces = {} }
end

local function gray(value: number): Color3
	return Color3.new(value, value, value)
end
Forge.gray = gray

local function point(mesh: Mesh, p: Vector3, n: Vector3, c: Color3): number
	table.insert(mesh.points, p)
	table.insert(mesh.normals, n)
	table.insert(mesh.colors, c)
	return #mesh.points
end

-- Two triangles, wound so that a-b-c-d runs counterclockwise seen from the front.
local function quad(mesh: Mesh, a: number, b: number, c: number, d: number)
	table.insert(mesh.faces, { a, b, c })
	table.insert(mesh.faces, { a, c, d })
end

-- Averages face normals into smooth ones, for shapes too bumpy to work them out by hand.
function Forge.smooth(mesh: Mesh, from: number?)
	local first = from or 1
	local sums: { Vector3 } = table.create(#mesh.points, Vector3.zero)
	for _, face in mesh.faces do
		if face[1] >= first then
			local a, b, c = mesh.points[face[1]], mesh.points[face[2]], mesh.points[face[3]]
			local n = (b - a):Cross(c - a)
			for i = 1, 3 do
				sums[face[i]] += n
			end
		end
	end
	for i = first, #mesh.points do
		mesh.normals[i] = if sums[i].Magnitude > 1e-6 then sums[i].Unit else UP
	end
end

-- A tube along a path: trunks, branches, tyres' cousins. Radius and shade per point.
function Forge.tube(mesh: Mesh, path: { Vector3 }, radii: { number }, sides: number, shade: (number, number) -> Color3, knobbly: number?)
	local rings: { { number } } = {}
	local side = Vector3.xAxis
	for i, at in path do
		local ahead = (path[math.min(i + 1, #path)] - path[math.max(i - 1, 1)])
		local along = if ahead.Magnitude > 1e-4 then ahead.Unit else UP
		-- Carry the last ring's direction on, so the tube never twists.
		side = side - along * side:Dot(along)
		side = if side.Magnitude > 1e-3 then side.Unit else along:Cross(Vector3.zAxis).Unit
		local other = along:Cross(side)
		local ring = {}
		for k = 0, sides - 1 do
			local a = k / sides * 2 * math.pi
			local out = side * math.cos(a) + other * math.sin(a)
			local bump = 1 + (knobbly or 0) * math.sin(k * 2.7 + i * 1.3) * math.cos(k * 1.9 - i)
			ring[k + 1] = point(mesh, at + out * radii[i] * bump, out, shade(i, k))
		end
		rings[i] = ring
	end
	for i = 1, #rings - 1 do
		for k = 1, sides do
			local n = k % sides + 1
			quad(mesh, rings[i][k], rings[i][n], rings[i + 1][n], rings[i + 1][k])
		end
	end
end

-- A lumpy ball. `shape` moves each point of a unit sphere wherever it likes.
function Forge.lump(mesh: Mesh, center: Vector3, size: Vector3, rows: number, sides: number, shape: (Vector3) -> number, shade: (Vector3) -> Color3)
	local first = #mesh.points + 1
	local grid: { { number } } = {}
	for r = 0, rows do
		local lat = r / rows * math.pi
		local ring = {}
		for k = 0, sides - 1 do
			local lon = k / sides * 2 * math.pi
			local d = Vector3.new(math.sin(lat) * math.cos(lon), math.cos(lat), math.sin(lat) * math.sin(lon))
			ring[k + 1] = if (r == 0 or r == rows) and k > 0 then ring[1] else point(mesh, center + d * size * 0.5 * shape(d), d, shade(d))
		end
		grid[r + 1] = ring
	end
	for r = 1, rows do
		for k = 1, sides do
			local n = k % sides + 1
			local a, b, c, d = grid[r][k], grid[r][n], grid[r + 1][n], grid[r + 1][k]
			if a ~= b then
				table.insert(mesh.faces, { a, b, c })
			end
			if c ~= d then
				table.insert(mesh.faces, { a, c, d })
			end
		end
	end
	Forge.smooth(mesh, first)
end

-- One leaf: a pointed oval, folded slightly along its spine.
function Forge.leaf(mesh: Mesh, root: Vector3, along: Vector3, flat: Vector3, long: number, wide: number, normal: Vector3, color: Color3)
	local dark = color:Lerp(Color3.new(0, 0, 0), 0.16)
	local a = point(mesh, root, normal, dark)
	local b = point(mesh, root + along * long * 0.45 + flat * wide * 0.5, normal, color)
	local c = point(mesh, root + along * long, normal, color)
	local d = point(mesh, root + along * long * 0.45 - flat * wide * 0.5, normal, color)
	quad(mesh, a, b, c, d)
end

local function onSphere(rng: Random): Vector3
	return rng:NextUnitVector()
end

-- A cloud of leaves. Every leaf is lit as if it were the surface of the whole crown,
-- which is what makes a tree look soft instead of like a pile of paper.
function Forge.foliage(mesh: Mesh, rng: Random, center: Vector3, size: Vector3, count: number, long: number, core: Vector3?)
	local heart = core or center
	for _ = 1, count do
		local d = onSphere(rng)
		local reach = 0.62 + 0.4 * rng:NextNumber() ^ 0.4
		local at = center + d * size * 0.5 * reach
		local lit = (at - heart)
		local normal = ((if lit.Magnitude > 0.1 then lit.Unit else d) + UP * 0.35).Unit
		-- Leaves lie along the surface like shingles, hanging a little, tips lifted off it.
		local side = d:Cross(onSphere(rng))
		side = if side.Magnitude > 0.05 then side.Unit else d:Cross(UP + Vector3.xAxis).Unit
		local along = (side + d * rng:NextNumber(0.1, 0.75) - UP * 0.3).Unit
		local flat = along:Cross(d + onSphere(rng) * 0.35)
		flat = if flat.Magnitude > 0.05 then flat.Unit else side
		-- Shade is deeper inside and underneath.
		local light = 0.5 + 0.3 * math.clamp(d.Y * 0.5 + 0.5, 0, 1) + 0.2 * (reach - 0.62) / 0.4 + rng:NextNumber(-0.07, 0.07)
		local l = long * rng:NextNumber(0.75, 1.25)
		Forge.leaf(mesh, at - along * l * 0.4, along, flat, l, l * 0.66, normal, gray(math.clamp(light, 0, 1)))
	end
end

export type Section = { z: number, w: number, low: number, high: number, round: number?, top: number? }

-- A skin stretched over cross-sections, front to back: car bodies, boat hulls, cabins.
-- Each section is a rounded box `w` wide; `top` narrows its upper edge.
function Forge.loft(mesh: Mesh, sections: { Section }, shade: ((Vector3) -> Color3)?)
	local first = #mesh.points + 1
	local around = 20
	local rings: { { number } } = {}
	for i, s in sections do
		local ring = {}
		local half, tall, mid = s.w / 2, (s.high - s.low) / 2, (s.high + s.low) / 2
		local power = 2 / (s.round or 4)
		for k = 0, around - 1 do
			local a = (k + 0.5) / around * 2 * math.pi
			local c, n = math.cos(a), math.sin(a)
			local x = math.sign(c) * math.abs(c) ^ power
			local y = math.sign(n) * math.abs(n) ^ power
			local pinch = 1 - (1 - (s.top or 1)) * math.clamp(y * 0.5 + 0.5, 0, 1)
			local p = Vector3.new(x * half * pinch, mid + y * tall, s.z)
			ring[k + 1] = point(mesh, p, UP, if shade then shade(p) else Color3.new(1, 1, 1))
		end
		rings[i] = ring
	end
	for i = 1, #rings - 1 do
		for k = 1, around do
			local n = k % around + 1
			quad(mesh, rings[i][k], rings[i + 1][k], rings[i + 1][n], rings[i][n])
		end
	end
	Forge.smooth(mesh, first)
	-- Flat caps with their own points, so the ends keep a crisp edge.
	for _, cap in { 1, #rings } do
		local s = sections[cap]
		local normal = if cap == 1 then -Vector3.zAxis else Vector3.zAxis
		local middle = point(mesh, Vector3.new(0, (s.low + s.high) / 2, s.z), normal, Color3.new(1, 1, 1))
		local edge = {}
		for k, id in rings[cap] do
			edge[k] = point(mesh, mesh.points[id], normal, mesh.colors[id])
		end
		for k = 1, around do
			local n = k % around + 1
			table.insert(mesh.faces, if cap == 1 then { middle, edge[k], edge[n] } else { middle, edge[n], edge[k] })
		end
	end
end

-- Spins an outline (radius, x) round the X axis: wheels, rims, headlights.
function Forge.lathe(mesh: Mesh, outline: { { number } }, sides: number, color: Color3)
	local first = #mesh.points + 1
	local rings: { { number } } = {}
	for i, spot in outline do
		local ring = {}
		for k = 0, sides - 1 do
			local a = k / sides * 2 * math.pi
			ring[k + 1] = point(mesh, Vector3.new(spot[2], math.cos(a) * spot[1], math.sin(a) * spot[1]), UP, color)
		end
		rings[i] = ring
	end
	for i = 1, #rings - 1 do
		for k = 1, sides do
			local n = k % sides + 1
			quad(mesh, rings[i][k], rings[i][n], rings[i + 1][n], rings[i + 1][k])
		end
	end
	Forge.smooth(mesh, first)
end

-- The box a mesh fits in, as (middle, size).
function Forge.bounds(mesh: Mesh): (Vector3, Vector3)
	local low, high = mesh.points[1], mesh.points[1]
	for _, p in mesh.points do
		low = low:Min(p)
		high = high:Max(p)
	end
	return (low + high) / 2, high - low
end

return Forge
