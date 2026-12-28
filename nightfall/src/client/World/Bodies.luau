--!strict
-- The bodies of the things down there, built from parts on a small skeleton and moved by
-- hand every frame. Each has its own way of standing, moving and getting too close.
--
-- A body stands on its root, facing -Z. Poses are functions of time that turn joints.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local V = Vector3.new
local C = CFrame.new
local A = CFrame.Angles
local rgb = Color3.fromRGB
local M = Enum.Material
local sin, cos, noise = math.sin, math.cos, math.noise

local Bodies = {}

type Bone = { parent: string?, at: CFrame }
type Pose = (t: number, j: { [string]: CFrame }, speed: number) -> ()
type Plan = { bones: { [string]: Bone }, order: { string }, build: (any) -> (), poses: { [string]: Pose }, height: number }

local plans: { [string]: Plan } = {}

-- Small helpers for dressing bones --------------------------------------------------------

local function builder(model: Model, list: { any })
	local function put(bone: string, shape: string, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?, extra: any?): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = not (extra and extra.thin)
		p.Size = size
		p.Color = color
		p.Material = material or M.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if shape == "egg" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		elseif shape == "tube" then
			p.Shape = Enum.PartType.Cylinder
		end
		if extra and extra.t then
			p.Transparency = extra.t
		end
		if extra and extra.name then
			p.Name = extra.name
		end
		p.Parent = model
		table.insert(list, { part = p, bone = bone, at = at })
		return p
	end
	return put
end

-- A limb hanging down from its joint: thick at the top, thin at the bottom, with a knob.
local function limb(put: any, bone: string, length: number, thick: number, color: Color3, material: Enum.Material?)
	put(bone, "egg", V(thick * 1.12, length * 0.62, thick * 1.12), C(0, -length * 0.26, 0), color, material)
	put(bone, "egg", V(thick * 0.86, length * 0.72, thick * 0.86), C(0, -length * 0.66, 0), color, material)
	put(bone, "egg", V(thick, thick, thick), C(0, -length, 0), color:Lerp(rgb(0, 0, 0), 0.15), material)
end

local function hand(put: any, bone: string, reach: number, thick: number, color: Color3)
	put(bone, "egg", V(thick * 1.9, reach * 0.55, thick), C(0, -reach * 0.2, 0), color)
	for i = 0, 3 do
		local x = (i - 1.5) * thick * 0.52
		local long = reach * (0.85 - math.abs(i - 1.4) * 0.09)
		put(bone, "egg", V(thick * 0.4, long * 0.6, thick * 0.42), C(x, -reach * 0.42 - long * 0.2, 0) * A(0.12, 0, x * 0.5), color, nil, { thin = true })
		put(bone, "egg", V(thick * 0.32, long * 0.6, thick * 0.34), C(x * 1.25, -reach * 0.42 - long * 0.62, -0.06) * A(0.3, 0, x * 0.4), color, nil, { thin = true })
	end
	put(bone, "egg", V(thick * 0.42, reach * 0.55, thick * 0.42), C(-thick * 0.95, -reach * 0.35, -0.05) * A(0.2, 0, -0.6), color, nil, { thin = true })
end

-- Faces. Sockets and mouths are holes: neon black, which no light can touch.
local HOLE = rgb(0, 0, 0)

-- Places on the front of an egg-shaped head: `spot(x, y)` lies on the skin, facing out.
local function skin(size: Vector3, middle: CFrame): (x: number, y: number, out: number?) -> CFrame
	local half = size / 2
	return function(x: number, y: number, out: number?): CFrame
		local z = -half.Z * math.sqrt(math.max(0.02, 1 - (x / half.X) ^ 2 - (y / half.Y) ^ 2))
		local at = V(x, y, z)
		local normal = V(x / half.X ^ 2, y / half.Y ^ 2, z / half.Z ^ 2).Unit
		return middle * CFrame.lookAt(at, at + normal) * C(0, 0, -(out or 0))
	end
end

-- The same places, but looking straight ahead, for eyes that look at you.
local function ahead(size: Vector3, middle: CFrame): (x: number, y: number, out: number?) -> CFrame
	local spot = skin(size, middle)
	return function(x: number, y: number, out: number?): CFrame
		return C(spot(x, y).Position) * C(0, 0, -(out or 0))
	end
end

local function hole(put: any, bone: string, at: CFrame, w: number, h: number, deep: number?)
	put(bone, "egg", V(w, h, deep or 0.14), at, HOLE, M.Neon, { thin = true })
end

-- A row of teeth nobody has looked after. `down` is 1 for the top row, -1 for the bottom.
local function teeth(put: any, bone: string, spot: (number, number, number?) -> CFrame, y: number, wide: number, many: number, long: number, down: number, sag: number)
	for i = 0, many - 1 do
		local k = (i + 0.5) / many * 2 - 1
		local size = long * (0.6 + 0.5 * math.abs(noise(i * 1.9, y * 7 + down, 2)) + 0.25 * ((i * 7) % 3) / 2)
		local thick = wide / many * (0.5 + 0.16 * ((i * 5) % 3))
		put(
			bone,
			"box",
			V(thick, size, 0.05),
			spot(k * wide / 2, y - sag * k * k, 0.05) * A(0, 0, noise(i * 2.3, 4) * 0.3) * C(0, -down * size / 2, 0),
			rgb(116, 102, 76):Lerp(rgb(44, 34, 26), ((i * 11) % 5) / 5),
			nil,
			{ thin = true }
		)
	end
end

-- THE WATCHER --------------------------------------------------------------------------------

local COAT = rgb(17, 17, 20)
local PALE = rgb(150, 143, 130)

plans.watcher = {
	height = 10.4,
	order = { "hips", "spine", "neck", "head", "jaw", "armL", "foreL", "handL", "armR", "foreR", "handR", "legL", "shinL", "legR", "shinR" },
	bones = {
		hips = { at = C(0, 5.1, 0) },
		spine = { parent = "hips", at = C(0, 0.5, 0) },
		neck = { parent = "spine", at = C(0, 3.1, 0) },
		head = { parent = "neck", at = C(0, 0.75, -0.05) },
		jaw = { parent = "head", at = C(0, 0, -0.1) },
		armL = { parent = "spine", at = C(-1.05, 2.7, 0) },
		foreL = { parent = "armL", at = C(0, -3, 0) },
		handL = { parent = "foreL", at = C(0, -3.1, 0) },
		armR = { parent = "spine", at = C(1.05, 2.7, 0) },
		foreR = { parent = "armR", at = C(0, -3, 0) },
		handR = { parent = "foreR", at = C(0, -3.1, 0) },
		legL = { parent = "hips", at = C(-0.45, 0, 0) },
		shinL = { parent = "legL", at = C(0, -2.5, 0) },
		legR = { parent = "hips", at = C(0.45, 0, 0) },
		shinR = { parent = "legR", at = C(0, -2.5, 0) },
	},
	build = function(put: any)
		put("hips", "egg", V(1.6, 1.5, 1.05), C(0, 0.1, 0), COAT, M.Fabric)
		put("spine", "egg", V(1.55, 2.6, 1), C(0, 0.9, 0), COAT, M.Fabric)
		put("spine", "egg", V(2.35, 2.2, 1.15), C(0, 2.05, 0), COAT, M.Fabric)
		put("spine", "egg", V(1.5, 0.9, 1), C(0, 2.95, 0.05), COAT, M.Fabric)
		-- A shirt front and a tie, once.
		put("spine", "box", V(0.55, 1.5, 0.08), C(0, 2.2, -0.55) * A(-0.12, 0, 0), rgb(92, 90, 82), M.Fabric, { thin = true })
		put("spine", "box", V(0.16, 1.7, 0.06), C(0.02, 2.05, -0.62) * A(-0.1, 0, 0.03), rgb(28, 12, 12), M.Fabric, { thin = true })
		-- His staff pass. Still clipped on.
		put("spine", "box", V(0.42, 0.56, 0.05), C(-0.55, 1.9, -0.58) * A(-0.1, 0.1, 0.12), rgb(148, 146, 134), nil, { thin = true })
		put("spine", "box", V(0.18, 0.2, 0.06), C(-0.56, 1.97, -0.6) * A(-0.1, 0.1, 0.12), rgb(54, 50, 46), nil, { thin = true })
		-- The coat, in strips, all different lengths.
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			local long = 3.4 + noise(i * 1.7, 3.1) * 1.8
			put("hips", "box", V(0.62, long, 0.09), A(0, a, 0) * C(0, -long / 2 + 0.3, -0.62) * A(0.13, 0, 0), COAT:Lerp(rgb(34, 34, 38), (i % 3) * 0.3), M.Fabric, { thin = true })
		end
		for _, s in { "L", "R" } do
			limb(put, "arm" .. s, 3, 0.52, COAT, M.Fabric)
			limb(put, "fore" .. s, 3.1, 0.4, COAT, M.Fabric)
			hand(put, "hand" .. s, 1.55, 0.3, PALE:Lerp(rgb(0, 0, 0), 0.35))
			limb(put, "leg" .. s, 2.5, 0.62, COAT, M.Fabric)
			limb(put, "shin" .. s, 2.45, 0.46, COAT, M.Fabric)
			put("shin" .. s, "egg", V(0.5, 0.34, 1.2), C(0, -2.5, -0.3), rgb(12, 12, 12))
		end
		put("neck", "tube", V(1.2, 0.42, 0.42), C(0, 0.3, 0) * A(0, 0, math.pi / 2), PALE:Lerp(rgb(0, 0, 0), 0.4))
		local bone = PALE:Lerp(rgb(0, 0, 0), 0.18)
		local size, middle = V(1.02, 1.72, 1.08), C(0, 0.66, 0)
		local spot = skin(size, middle)
		put("head", "egg", size, middle, PALE, M.Concrete)
		-- Drawn out, like something left hanging: long cheeks, and a chin that comes away.
		put("head", "egg", V(0.72, 1.3, 0.8), C(0, 0.24, -0.08), bone, M.Concrete)
		put("jaw", "egg", V(0.6, 0.42, 0.62), C(0, -0.2, -0.02), bone, M.Concrete)
		for _, x in { -1, 1 } do
			put("head", "egg", V(0.26, 0.62, 0.3), spot(x * 0.33, -0.1, -0.08), bone, M.Concrete, { thin = true })
			-- Sockets that have run.
			hole(put, "head", spot(x * 0.21, 0.2 + x * 0.03, -0.01) * A(0, 0, x * 0.16), 0.3, 0.42)
			hole(put, "head", spot(x * 0.23, 0.02 + x * 0.05, -0.02) * A(0, 0, x * 0.1), 0.17, 0.52)
			put("head", "egg", V(0.045, 0.045, 0.04), spot(x * 0.2, 0.19, 0.08), rgb(176, 188, 168), M.Neon, { name = "Eye", thin = true })
		end
		hole(put, "head", C(0, 0.2, -0.45), 0.34, 0.86, 0.2)
		hole(put, "jaw", C(0, 0.12, -0.24), 0.36, 0.6, 0.3)
	end,
	poses = {
		stand = function(t: number, j: any)
			j.spine = A(0.06 + sin(t * 0.7) * 0.012, 0, sin(t * 0.43) * 0.015)
			j.neck = A(0.16, 0, 0.05)
			j.head = A(0.1 + noise(t * 0.4, 1) * 0.12, noise(t * 0.3, 7) * 0.16, 0.12 + noise(t * 0.2, 4) * 0.2)
			j.armL, j.armR = A(0.05, 0, -0.06), A(0.05, 0, 0.06)
			j.foreL, j.foreR = A(0.12, 0, 0), A(0.1, 0, 0)
			j.handL = A(0.1 + sin(t * 1.3) * 0.05, 0, 0)
			j.handR = A(0.1 + sin(t * 1.1 + 2) * 0.05, 0, 0)
		end,
		-- He knows you've seen him.
		tilt = function(t: number, j: any)
			j.spine = A(0.2, 0, -0.06)
			j.neck = A(0.2, 0, 0.35)
			j.head = A(0.1, 0, 0.85 + noise(t * 9, 1) * 0.09)
			j.armL, j.armR = A(0.14, 0, -0.2), A(0.14, 0, 0.2)
			j.foreL, j.foreR = A(0.5, 0, 0.1), A(0.5, 0, -0.1)
			j.handL, j.handR = A(0.3, 0, 0), A(0.3, 0, 0)
		end,
		walk = function(t: number, j: any)
			local s = t * 3.4
			j.hips = C(0, math.abs(sin(s)) * 0.16, 0) * A(0, sin(s) * 0.12, 0)
			j.spine = A(0.22, -sin(s) * 0.12, noise(t * 3, 2) * 0.14)
			j.head = A(-0.05, noise(t * 2, 4) * 0.6, noise(t * 6, 5) * 0.4)
			j.legL, j.legR = A(sin(s) * 0.62, 0, 0), A(-sin(s) * 0.62, 0, 0)
			j.shinL, j.shinR = A(-math.max(0, cos(s)) * 0.9, 0, 0), A(-math.max(0, -cos(s)) * 0.9, 0, 0)
			j.armL, j.armR = A(-sin(s) * 0.3, 0, -0.08), A(sin(s) * 0.3, 0, 0.08)
			j.foreL, j.foreR = A(0.35, 0, 0), A(0.35, 0, 0)
		end,
		lunge = function(t: number, j: any)
			local k = math.min(1, t * 5)
			j.spine = A(0.5 * k, noise(t * 14, 1) * 0.16, noise(t * 13, 2) * 0.16)
			j.neck = C(0, 0, -0.5 * k) * A(-0.3 * k, 0, 0)
			j.head = A(-0.1, noise(t * 22, 3) * 0.35, noise(t * 19, 4) * 0.7)
			-- And it keeps opening.
			j.jaw = C(0, -0.62 * k, 0)
			j.armL, j.armR = A(1.35 * k, 0, -0.5 + noise(t * 9, 5) * 0.3), A(1.35 * k, 0, 0.5 + noise(t * 9, 6) * 0.3)
			j.foreL, j.foreR = A(0.7 * k, 0, 0.5), A(0.7 * k, 0, -0.5)
			j.handL, j.handR = A(-0.4, 0, 0), A(-0.4, 0, 0)
		end,
	},
}

-- THE CRAWLER --------------------------------------------------------------------------------

local GREY = rgb(134, 128, 118)
local RAG = rgb(92, 62, 34)

plans.crawler = {
	height = 3.2,
	order = { "hips", "spine", "neck", "head", "jaw", "armL", "foreL", "handL", "armR", "foreR", "handR", "legL", "shinL", "footL", "legR", "shinR", "footR" },
	bones = {
		hips = { at = C(0, 2.2, 1.3) * A(math.rad(-78), 0, 0) },
		spine = { parent = "hips", at = C(0, 0.7, 0) },
		neck = { parent = "spine", at = C(0, 2.2, 0) },
		head = { parent = "neck", at = C(0, 0.6, 0) },
		jaw = { parent = "head", at = C(0, 0.12, -0.22) },
		armL = { parent = "spine", at = C(-0.78, 1.8, 0) },
		foreL = { parent = "armL", at = C(0, -1.9, 0) },
		handL = { parent = "foreL", at = C(0, -1.9, 0) },
		armR = { parent = "spine", at = C(0.78, 1.8, 0) },
		foreR = { parent = "armR", at = C(0, -1.9, 0) },
		handR = { parent = "foreR", at = C(0, -1.9, 0) },
		legL = { parent = "hips", at = C(-0.5, 0, 0) },
		shinL = { parent = "legL", at = C(0, -2, 0) },
		footL = { parent = "shinL", at = C(0, -1.9, 0) },
		legR = { parent = "hips", at = C(0.5, 0, 0) },
		shinR = { parent = "legR", at = C(0, -2, 0) },
		footR = { parent = "shinR", at = C(0, -1.9, 0) },
	},
	build = function(put: any)
		put("hips", "egg", V(1.25, 1.1, 0.9), C(0, 0.1, 0), RAG, M.Fabric)
		put("spine", "egg", V(1.05, 1.7, 0.75), C(0, 0.4, 0), GREY)
		put("spine", "egg", V(1.5, 1.7, 0.95), C(0, 1.35, 0), GREY)
		-- Ribs, and a spine you can count.
		for i = 0, 5 do
			put("spine", "egg", V(1.5 - i * 0.06, 0.13, 0.9), C(0, 0.75 + i * 0.22, -0.06), GREY:Lerp(rgb(60, 50, 44), 0.45), nil, { thin = true })
		end
		for i = 0, 8 do
			put("spine", "egg", V(0.22, 0.2, 0.26), C(0, -0.4 + i * 0.32, 0.46), GREY:Lerp(rgb(255, 255, 255), 0.12), nil, { thin = true })
		end
		-- What's left of a boiler suit.
		put("spine", "box", V(1.3, 1.5, 0.1), C(0.14, 0.7, 0.44) * A(0, 0, 0.12), RAG, M.Fabric, { thin = true })
		put("spine", "box", V(0.7, 0.24, 0.06), C(0.2, 1.15, 0.52) * A(0, 0, 0.12), rgb(160, 156, 140), nil, { thin = true })
		for i = 0, 4 do
			put("hips", "box", V(0.4, 1.2 + (i % 3) * 0.4, 0.06), C(-0.5 + i * 0.25, -0.5, 0.3) * A(0.3, 0, 0), RAG:Lerp(rgb(20, 16, 12), 0.3), M.Fabric, { thin = true })
		end
		for _, s in { "L", "R" } do
			limb(put, "arm" .. s, 1.9, 0.42, GREY)
			limb(put, "fore" .. s, 1.9, 0.34, GREY)
			hand(put, "hand" .. s, 1, 0.27, GREY:Lerp(rgb(40, 32, 28), 0.5))
			limb(put, "leg" .. s, 2, 0.52, RAG, M.Fabric)
			limb(put, "shin" .. s, 1.9, 0.36, GREY)
			hand(put, "foot" .. s, 0.95, 0.27, GREY:Lerp(rgb(40, 32, 28), 0.5))
		end
		put("neck", "egg", V(0.42, 0.9, 0.42), C(0, 0.28, 0), GREY)
		local raw = GREY:Lerp(rgb(84, 52, 46), 0.55)
		local size, middle = V(0.9, 1.18, 1), C(0, 0.55, 0)
		local spot = skin(size, middle)
		put("head", "egg", size, middle, GREY, M.Concrete)
		put("head", "egg", V(0.66, 0.7, 0.74), C(0, 0.18, -0.1), GREY:Lerp(rgb(40, 30, 28), 0.2), M.Concrete)
		-- Skin where the eyes would be, sunk in and healed over.
		for _, x in { -1, 1 } do
			put("head", "egg", V(0.34, 0.32, 0.1), spot(x * 0.19, 0.1, -0.03), raw, M.Concrete, { thin = true })
			hole(put, "head", spot(x * 0.19, 0.1, 0.02) * A(0, 0, x * 0.3), 0.23, 0.17, 0.08)
			put("head", "egg", V(0.22, 0.3, 0.2), spot(x * 0.31, -0.08, -0.06), GREY, M.Concrete, { thin = true })
			-- No nose to speak of.
			hole(put, "head", spot(x * 0.045, -0.06, 0.01), 0.05, 0.12, 0.05)
		end
		-- The mouth goes most of the way round.
		hole(put, "head", C(0, 0.24, -0.36), 0.74, 0.34, 0.34)
		hole(put, "jaw", C(0, 0.12, -0.1), 0.62, 0.5, 0.4)
		teeth(put, "head", skin(V(0.8, 0.9, 0.98), C(0, 0.4, 0)), -0.08, 0.62, 15, 0.13, 1, -0.05)
		put("jaw", "egg", V(0.62, 0.3, 0.62), C(0, -0.1, -0.02), GREY:Lerp(rgb(60, 50, 44), 0.3), M.Concrete)
		teeth(put, "jaw", skin(V(0.6, 0.6, 0.66), C(0, 0, -0.02)), 0.04, 0.46, 11, 0.12, -1, 0.03)
		-- Hair, wet, and in front of most of it.
		for i = 0, 12 do
			local a = (i / 12 - 0.5) * 3.6
			put("head", "box", V(0.16, 1.5 + (i % 3) * 0.4, 0.05), C(sin(a) * 0.46, 0.5, cos(a) * 0.46 + 0.02) * A(-0.1, a, 0), rgb(13, 11, 10), M.Fabric, { thin = true })
		end
		for i = 0, 15 do
			local x = (i / 15 - 0.5) * 0.94 + noise(i * 3.1, 5) * 0.06
			local long = 0.75 + (i * 5 % 7) * 0.13
			put(
				"head",
				"box",
				V(0.022 + (i % 4) * 0.012, long, 0.02),
				C(x, 1.12 - long / 2, -0.55 + x * x * 0.9) * A(0.04, 0, x * 0.22 + noise(i * 1.7, 2) * 0.16),
				rgb(9, 8, 7),
				M.Fabric,
				{ thin = true }
			)
		end
	end,
	poses = {
		crawl = function(t: number, j: any, speed: number)
			local s = t * (2.6 + speed * 0.75)
			j.hips = C(0, sin(s * 2) * 0.09, 0) * A(0, 0, sin(s) * 0.09)
			j.spine = A(-0.12, 0, -sin(s) * 0.2)
			j.neck = A(-0.7, 0, 0)
			j.head = A(-0.7, noise(t * 2.2, 3) * 1.1, noise(t * 5, 8) * 0.7)
			j.jaw = A(0.2 + noise(t * 4, 6) * 0.2, 0, 0)
			local a, b = sin(s), sin(s + math.pi)
			-- Elbows and knees out, like something bigger folded up.
			j.armL, j.armR = A(1.55 + a * 0.6, 0, -0.85), A(1.55 + b * 0.6, 0, 0.85)
			j.foreL, j.foreR = A(-0.15 - math.max(0, cos(s)) * 0.4, 0, 0.95), A(-0.15 - math.max(0, -cos(s)) * 0.4, 0, -0.95)
			j.handL, j.handR = A(1.2, 0, 0), A(1.2, 0, 0)
			j.legL, j.legR = A(1.75 + b * 0.5, 0, -0.75), A(1.75 + a * 0.5, 0, 0.75)
			j.shinL, j.shinR = A(-0.9, 0, 0.9), A(-0.9, 0, -0.9)
			j.footL, j.footR = A(1.1, 0, 0), A(1.1, 0, 0)
		end,
		-- Out of the duct, head first, all at once.
		drop = function(t: number, j: any)
			local k = math.clamp(t / 0.9, 0, 1)
			plans.crawler.poses.crawl(t * 0.4, j, 0)
			j.hips = C(0, (1 - k) * 2.2, (1 - k) * -1) * A((1 - k) * 1.1, 0, sin(t * 30) * 0.05 * (1 - k))
			j.jaw = A(0.9, 0, 0)
		end,
		sniff = function(t: number, j: any)
			plans.crawler.poses.crawl(0.3, j, 0)
			j.spine = A(0.35, 0, sin(t * 0.9) * 0.06)
			j.neck = A(-0.4 + sin(t * 1.1) * 0.12, 0, 0)
			j.head = A(-0.3, sin(t * 0.8) * 0.5, 0.5 + noise(t * 7, 1) * 0.12)
			j.jaw = A(0.12 + math.abs(sin(t * 6)) * 0.14, 0, 0)
		end,
		lunge = function(t: number, j: any)
			local k = math.min(1, t * 6)
			j.hips = A(1.0 * k, 0, 0)
			j.spine = A(0.2, noise(t * 14, 1) * 0.3, noise(t * 16, 2) * 0.3)
			j.neck = A(-0.3, 0, 0)
			j.head = A(-0.2, noise(t * 24, 3) * 0.3, noise(t * 20, 4) * 0.7)
			j.jaw = C(0, -0.34 * k, 0) * A(0.2 * k, 0, 0)
			j.armL, j.armR = A(2.1 * k, 0, -0.7), A(2.1 * k, 0, 0.7)
			j.foreL, j.foreR = A(0.6, 0, 0.6), A(0.6, 0, -0.6)
			j.legL, j.legR = A(1.2, 0, -0.6), A(1.2, 0, 0.6)
			j.shinL, j.shinR = A(-1.2, 0, 0), A(-1.2, 0, 0)
		end,
	},
}

-- THE MIMIC -----------------------------------------------------------------------------------

local JUMPER = rgb(58, 48, 40)
local WAX = rgb(158, 140, 118)

plans.mimic = {
	height = 5.4,
	order = { "hips", "spine", "neck", "head", "jaw", "armL", "foreL", "handL", "armR", "foreR", "handR", "legL", "shinL", "legR", "shinR" },
	bones = {
		hips = { at = C(0, 1, 0.3) },
		spine = { parent = "hips", at = C(0, 0.4, 0) },
		neck = { parent = "spine", at = C(0, 2.3, -0.1) },
		head = { parent = "neck", at = C(0, 0.5, 0) },
		jaw = { parent = "head", at = C(0, 0.18, -0.2) },
		armL = { parent = "spine", at = C(-1.05, 2, 0) },
		foreL = { parent = "armL", at = C(0, -1.8, 0) },
		handL = { parent = "foreL", at = C(0, -1.8, 0) },
		armR = { parent = "spine", at = C(1.05, 2, 0) },
		foreR = { parent = "armR", at = C(0, -1.8, 0) },
		handR = { parent = "foreR", at = C(0, -1.8, 0) },
		legL = { parent = "hips", at = C(-0.55, 0, 0) },
		shinL = { parent = "legL", at = C(0, -2, 0) },
		legR = { parent = "hips", at = C(0.55, 0, 0) },
		shinR = { parent = "legR", at = C(0, -2, 0) },
	},
	build = function(put: any)
		put("hips", "egg", V(1.7, 1.2, 1.3), C(0, 0.2, 0), rgb(34, 34, 40), M.Fabric)
		put("spine", "egg", V(1.9, 2, 1.4), C(0, 0.8, 0), JUMPER, M.Fabric)
		put("spine", "egg", V(2.2, 1.6, 1.4), C(0, 1.6, 0), JUMPER, M.Fabric)
		-- A loudspeaker, where a chest was.
		put("spine", "tube", V(0.2, 1.3, 1.3), C(0, 1.3, -0.66) * A(0, math.pi / 2, 0), rgb(24, 24, 24), M.Metal, { thin = true })
		put("spine", "tube", V(0.22, 1, 1), C(0, 1.3, -0.7) * A(0, math.pi / 2, 0), rgb(56, 50, 42), M.Fabric, { thin = true })
		put("spine", "egg", V(0.36, 0.36, 0.2), C(0, 1.3, -0.8), rgb(20, 20, 20), nil, { thin = true })
		-- Tape, everywhere, coming out of him.
		for i = 0, 9 do
			local a = i * 2.4
			put("spine", "box", V(0.09, 1.6 + (i % 4) * 0.5, 0.02), C(cos(a) * 0.8, 0.7, -0.4 + sin(a) * 0.5) * A(0.2 * sin(a), a, 0.3 * cos(a)), rgb(44, 26, 18), nil, { thin = true })
		end
		for _, s in { "L", "R" } do
			limb(put, "arm" .. s, 1.8, 0.56, JUMPER, M.Fabric)
			limb(put, "fore" .. s, 1.8, 0.42, JUMPER, M.Fabric)
			hand(put, "hand" .. s, 1.05, 0.31, WAX)
			limb(put, "leg" .. s, 2, 0.66, rgb(34, 34, 40), M.Fabric)
			limb(put, "shin" .. s, 1.9, 0.5, rgb(34, 34, 40), M.Fabric)
			put("shin" .. s, "egg", V(0.6, 0.44, 1.2), C(0, -2, -0.3), rgb(20, 18, 16))
		end
		put("neck", "egg", V(0.6, 0.9, 0.6), C(0, 0.2, 0), WAX)
		local size, middle = V(1.06, 1.4, 1.14), C(0, 0.7, 0)
		local spot = skin(size, middle)
		local look = ahead(size, middle)
		put("head", "egg", size, middle, WAX, M.Concrete)
		-- Hair, what there is.
		for i = 0, 8 do
			local a = (i / 8 - 0.5) * 4.4
			put("head", "box", V(0.3, 0.9 + (i % 3) * 0.16, 0.05), C(sin(a) * 0.5, 0.94, cos(a) * 0.52) * A(-0.2, a, 0), rgb(26, 20, 16), M.Fabric, { thin = true })
		end
		-- Headphones. He never took them off.
		for _, x in { -0.55, 0.55 } do
			put("head", "tube", V(0.26, 0.56, 0.56), C(x, 0.75, 0.02), rgb(20, 20, 22), nil, { thin = true })
		end
		for i = 0, 8 do
			local a = -1.3 + i * 0.325
			put("head", "box", V(0.26, 0.08, 0.14), C(sin(a) * 0.62, 0.75 + cos(a) * 0.72, 0.02) * A(0, 0, -a), rgb(20, 20, 22), nil, { thin = true })
		end
		-- Reels for eyes, a long way in, still turning.
		for _, x in { -1, 1 } do
			local socket = look(x * 0.22, 0.15, 0)
			hole(put, "head", socket, 0.4, 0.44)
			put("head", "tube", V(0.05, 0.23, 0.23), socket * C(0, 0, -0.07) * A(0, math.pi / 2, 0), rgb(112, 108, 98), M.Metal, { name = "Reel", thin = true })
			for i = 0, 2 do
				put("head", "tube", V(0.07, 0.07, 0.07), socket * C(0, 0, -0.075) * A(0, 0, i * 2.09 + x) * C(0, 0.065, 0) * A(0, math.pi / 2, 0), HOLE, M.Neon, { thin = true })
			end
		end
		-- And too much mouth: one of his, and two of other people's.
		hole(put, "head", C(0, 0.4, -0.42), 0.82, 0.36, 0.3)
		hole(put, "jaw", C(0, 0.2, -0.14), 0.76, 0.8, 0.5)
		teeth(put, "head", skin(V(0.96, 1, 1.12), C(0, 0.56, 0)), -0.06, 0.72, 19, 0.16, 1, -0.05)
		for k, p in { { 0.3, 0.02, 0.26, 0.9 }, { -0.33, -0.12, 0.22, -0.8 } } do
			local at = spot(p[1], p[2], 0.01) * A(0, 0, p[4])
			hole(put, "head", at, p[3], 0.13, 0.08)
			for i = 0, 4 do
				put("head", "box", V(0.035, 0.05, 0.03), at * C((i - 2) * 0.04, 0.025, -0.045), rgb(140, 126, 98), nil, { thin = true })
			end
			local _ = k
		end
		put("jaw", "egg", V(0.78, 0.34, 0.76), C(0, -0.12, 0), WAX:Lerp(rgb(60, 40, 34), 0.25), M.Concrete)
		teeth(put, "jaw", skin(V(0.74, 0.6, 0.8), C(0, -0.02, 0)), 0.02, 0.58, 15, 0.14, -1, 0.03)
	end,
	poses = {
		sit = function(t: number, j: any)
			j.hips = C(0, 0, 0)
			j.spine = A(0.42 + sin(t * 1.6) * 0.03, 0, sin(t * 0.5) * 0.05)
			j.neck = A(0.2, 0, 0)
			j.head = A(-0.1, noise(t * 0.5, 2) * 0.5, noise(t * 0.4, 5) * 0.5)
			j.jaw = A(math.max(0, noise(t * 6, 9)) * 0.7, 0, 0)
			j.legL, j.legR = A(1.9, 0, -0.35), A(1.9, 0, 0.35)
			j.shinL, j.shinR = A(-2.1, 0, 0), A(-2.1, 0, 0)
			j.armL, j.armR = A(1.1, 0, -0.1), A(1.1, 0, 0.1)
			j.foreL, j.foreR = A(0.9, 0, 0.6), A(0.9, 0, -0.6)
		end,
		flee = function(t: number, j: any)
			local s = t * 13
			j.hips = C(0, 1.4, t * t * 9) * A(0.2, 0, sin(s) * 0.2)
			j.spine = A(0.7, noise(t * 12, 1) * 0.6, 0)
			j.head = A(-0.4, noise(t * 14, 3), noise(t * 12, 2))
			j.jaw = A(1, 0, 0)
			j.armL, j.armR = A(2.6, 0, -0.4 + sin(s) * 0.3), A(2.6, 0, 0.4 + sin(s) * 0.3)
			j.foreL, j.foreR = A(0.9, 0, 0.5), A(0.9, 0, -0.5)
			j.legL, j.legR = A(sin(s) * 0.9, 0, 0), A(-sin(s) * 0.9, 0, 0)
			j.shinL, j.shinR = A(-0.8, 0, 0), A(-0.8, 0, 0)
		end,
		lunge = function(t: number, j: any)
			local k = math.min(1, t * 6)
			j.hips = C(0, 2 * k, 0)
			j.spine = A(0.4 * k, noise(t * 13, 1) * 0.3, noise(t * 15, 2) * 0.3)
			j.head = A(-0.3 * k, noise(t * 21, 3) * 0.3, 0.16 + noise(t * 18, 4) * 0.6)
			j.jaw = C(0, -0.4 * k, 0) * A(0.12 * k, 0, 0)
			j.armL, j.armR = A(1.6 * k, 0, -0.6), A(1.6 * k, 0, 0.6)
			j.foreL, j.foreR = A(0.7, 0, 0.7), A(0.7, 0, -0.7)
			j.shinL, j.shinR = A(-0.4, 0, 0), A(-0.4, 0, 0)
		end,
	},
}

-- THE SILENT MAN -------------------------------------------------------------------------------

local LINEN = rgb(150, 150, 142)
local CLAY = rgb(172, 164, 150)

plans.silent = {
	height = 7.2,
	order = { "hips", "spine", "neck", "head", "armL", "foreL", "handL", "armR", "foreR", "handR", "legL", "shinL", "legR", "shinR" },
	bones = {
		hips = { at = C(0, 3.5, 0) },
		spine = { parent = "hips", at = C(0, 0.4, 0) },
		neck = { parent = "spine", at = C(0, 2.1, 0) },
		head = { parent = "neck", at = C(0, 0.4, 0) },
		armL = { parent = "spine", at = C(-0.92, 1.8, 0) },
		foreL = { parent = "armL", at = C(0, -1.6, 0) },
		handL = { parent = "foreL", at = C(0, -1.55, 0) },
		armR = { parent = "spine", at = C(0.92, 1.8, 0) },
		foreR = { parent = "armR", at = C(0, -1.6, 0) },
		handR = { parent = "foreR", at = C(0, -1.55, 0) },
		legL = { parent = "hips", at = C(-0.4, 0, 0) },
		shinL = { parent = "legL", at = C(0, -1.75, 0) },
		legR = { parent = "hips", at = C(0.4, 0, 0) },
		shinR = { parent = "legR", at = C(0, -1.75, 0) },
	},
	build = function(put: any)
		put("hips", "egg", V(1.4, 1, 0.95), C(0, 0.1, 0), LINEN, M.Fabric)
		put("spine", "egg", V(1.5, 1.9, 0.95), C(0, 0.7, 0), LINEN, M.Fabric)
		put("spine", "egg", V(1.95, 1.5, 1), C(0, 1.4, 0), LINEN, M.Fabric)
		put("spine", "box", V(0.5, 1.4, 0.08), C(0, 1.25, -0.47) * A(-0.1, 0, 0), rgb(58, 64, 70), M.Fabric, { thin = true })
		-- Buttoned all the way down, very neatly.
		for i = 0, 4 do
			put("spine", "egg", V(0.1, 0.1, 0.06), C(0.3, 0.1 + i * 0.4, -0.5), rgb(40, 40, 40), nil, { thin = true })
		end
		for i = 0, 9 do
			local a = i / 10 * math.pi * 2
			put("hips", "box", V(0.62, 2.7, 0.08), A(0, a, 0) * C(0, -1.15, -0.56) * A(0.08, 0, 0), LINEN:Lerp(rgb(100, 98, 90), (i % 3) * 0.2), M.Fabric, { thin = true })
		end
		for _, s in { "L", "R" } do
			limb(put, "arm" .. s, 1.6, 0.48, LINEN, M.Fabric)
			limb(put, "fore" .. s, 1.55, 0.4, LINEN, M.Fabric)
			hand(put, "hand" .. s, 0.95, 0.27, CLAY)
			limb(put, "leg" .. s, 1.75, 0.5, rgb(40, 42, 46), M.Fabric)
			limb(put, "shin" .. s, 1.7, 0.42, rgb(40, 42, 46), M.Fabric)
			put("shin" .. s, "egg", V(0.44, 0.34, 1), C(0, -1.75, -0.24), rgb(22, 20, 18))
		end
		put("neck", "egg", V(0.48, 0.8, 0.48), C(0, 0.1, 0), CLAY)
		local size, middle = V(0.96, 1.42, 1.06), C(0, 0.58, 0)
		local spot = skin(size, middle)
		local look = ahead(size, middle)
		put("head", "egg", size, middle, CLAY, M.Plaster)
		-- No mouth. Skin, very smooth, where it was. Everything else is there.
		for _, x in { -0.045, 0.045 } do
			hole(put, "head", spot(x, -0.09, 0.005) * A(0, 0, x * 8), 0.045, 0.1, 0.04)
		end
		for _, x in { -1, 1 } do
			local socket = look(x * 0.2, 0.16, -0.02)
			hole(put, "head", socket * A(0, 0, x * 0.25), 0.32, 0.3)
			hole(put, "head", socket * C(0, -0.1, 0.02), 0.2, 0.24)
			-- Open as far as they'll go, and never shut since.
			put("head", "egg", V(0.16, 0.16, 0.08), socket * C(0, 0.01, -0.05), rgb(150, 143, 128), nil, { thin = true })
			put("head", "egg", V(0.035, 0.035, 0.03), socket * C(0, 0.01, -0.085), HOLE, M.Neon, { thin = true })
			put("head", "egg", V(0.2, 0.44, 0.22), spot(x * 0.33, -0.16, -0.1), CLAY, M.Plaster, { thin = true })
			-- Ears stopped with something.
			put("head", "egg", V(0.12, 0.34, 0.24), C(x * 0.48, 0.58, 0.06), CLAY:Lerp(rgb(90, 74, 66), 0.3), M.Plaster, { thin = true })
			put("head", "egg", V(0.1, 0.12, 0.12), C(x * 0.53, 0.58, 0.02), rgb(38, 26, 22), nil, { thin = true })
		end
		-- Two rows of very small stitches, under the skin.
		for i = 0, 6 do
			local x = (i - 3) * 0.055
			put("head", "box", V(0.009, 0.055, 0.012), spot(x, -0.33 - x * x, 0.002) * A(0, 0, noise(i * 2.3, 1) * 0.6), CLAY:Lerp(rgb(60, 44, 40), 0.55), nil, { thin = true })
		end
		for i = 0, 8 do
			local a = (i / 8 - 0.5) * 4.2
			put("head", "box", V(0.26, 0.5 + (i % 3) * 0.1, 0.04), C(sin(a) * 0.45, 0.86, cos(a) * 0.49) * A(-0.25, a, 0), rgb(66, 62, 58), M.Fabric, { thin = true })
		end
	end,
	poses = {
		stand = function(_t: number, j: any)
			-- Nothing moves. Not even a little. That's the point of him.
			j.spine = A(0.04, 0, 0)
			j.neck = A(0.1, 0, 0)
			j.head = A(0.16, 0, 0)
			j.armL, j.armR = A(0, 0, -0.05), A(0, 0, 0.05)
			j.foreL, j.foreR = A(0.08, 0, 0), A(0.08, 0, 0)
		end,
		reach = function(_t: number, j: any)
			j.spine = A(0.16, 0, 0)
			j.neck = A(0.05, 0, 0)
			j.head = A(0.02, 0, 0.16)
			j.armL, j.armR = A(1.3, 0, 0.12), A(1.42, 0, -0.12)
			j.foreL, j.foreR = A(0.25, 0, 0), A(0.2, 0, 0)
			j.handL, j.handR = A(-0.3, 0, 0), A(-0.3, 0, 0)
		end,
		lunge = function(t: number, j: any)
			local k = math.min(1, t * 3)
			-- He just takes your face in his hands.
			j.spine = A(0.3 * k, 0, 0)
			j.head = A(-0.3 * k, 0, 0.12)
			j.armL, j.armR = A(1.7 * k, 0, -0.18), A(1.7 * k, 0, 0.18)
			j.foreL, j.foreR = A(0.3, 0, 0.35), A(0.3, 0, -0.35)
		end,
		walk = function(t: number, j: any)
			local s = t * 4
			j.legL, j.legR = A(sin(s) * 0.5, 0, 0), A(-sin(s) * 0.5, 0, 0)
			j.shinL, j.shinR = A(-math.max(0, cos(s)) * 0.6, 0, 0), A(-math.max(0, -cos(s)) * 0.6, 0, 0)
			j.head = A(0.1, 0, 0)
		end,
	},
}

-- One of the staff, as remembered: the same bones, dressed differently.
local STAFF = { rgb(96, 84, 66), rgb(62, 70, 78), rgb(150, 146, 134), rgb(72, 84, 74), rgb(110, 74, 58) }

-- Bodies in use --------------------------------------------------------------------------------

local Body = {}
Body.__index = Body

function Bodies.make(kind: string, seed: number?): any
	local staff = kind == "staff"
	local plan = plans[if staff then "silent" else kind]
	local model = Instance.new("Model")
	model.Name = "Figure"
	local list: { any } = {}
	plan.build(builder(model, list))
	if staff then
		local color = STAFF[(seed or 1) % #STAFF + 1]
		for _, item in list do
			if item.part.Color == LINEN then
				item.part.Color = color
			end
		end
	end
	local parts = {}
	for i, item in list do
		parts[i] = item.part
	end
	local self = setmetatable({
		kind = kind,
		plan = plan,
		model = model,
		list = list,
		parts = parts,
		frames = table.create(#parts, CFrame.identity),
		joints = {} :: { [string]: CFrame },
		pose = "stand",
		t = math.random() * 10,
		at = CFrame.identity,
		speed = 0,
		scale = 1,
	}, Body)
	model.Parent = Workspace
	return self
end

function Body.set(self: any, pose: string)
	if self.pose ~= pose then
		self.pose = pose
		self.t = 0
	end
end

-- Moves every part. `at` is the ground under it.
function Body.step(self: any, dt: number, at: CFrame, snap: boolean?)
	self.t += dt
	self.at = at
	local plan = self.plan
	local want: { [string]: CFrame } = {}
	local pose: any = plan.poses[self.pose] or plan.poses.stand or plan.poses.crawl or plan.poses.sit
	local _ = (pose :: any)(self.t, want, self.speed)
	local blend = if snap then 1 else 1 - math.exp(-dt * 12)
	local world: { [string]: CFrame } = {}
	for _, name in plan.order do
		local bone = plan.bones[name]
		local joint = (self.joints[name] or CFrame.identity):Lerp(want[name] or CFrame.identity, blend)
		self.joints[name] = joint
		world[name] = (if bone.parent then world[bone.parent] else at) * bone.at * joint
	end
	self.world = world
	for i, item in self.list do
		self.frames[i] = world[item.bone] * item.at
	end
	Workspace:BulkMoveTo(self.parts, self.frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function Body.head(self: any): CFrame
	return (self.world and self.world.head or self.at) * C(0, 0.6, 0)
end

function Body.fade(self: any, amount: number)
	for _, item in self.list do
		item.part.LocalTransparencyModifier = amount
	end
end

function Body.destroy(self: any)
	self.model:Destroy()
end

-- THE FALSE FRIEND --------------------------------------------------------------------------------
-- A copy of somebody's own avatar, with the neck and the eyes wrong.

local Copy = {}
Copy.__index = Copy

function Bodies.friend(userId: number?): any
	local owner = if userId then Players:GetPlayerByUserId(userId) else nil
	local source = owner and owner.Character
	local copy: Model? = nil
	if source then
		source.Archivable = true
		copy = source:Clone()
	end
	if not copy or not copy:FindFirstChild("HumanoidRootPart") or not copy:FindFirstChild("Head") then
		-- Nobody to copy: it makes do.
		local spare = Bodies.make("staff", 3)
		spare.friendly = true
		return spare
	end
	copy.Name = "Figure"
	for _, item in copy:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = false
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			item.Massless = true
			item.LocalTransparencyModifier = 0
			-- As if printed twice.
			item.Color = item.Color:Lerp(rgb(96, 98, 96), 0.3)
		elseif item:IsA("LuaSourceContainer") or item:IsA("Humanoid") or item:IsA("BillboardGui") or item:IsA("Sound") or item:IsA("ForceField") then
			item:Destroy()
		end
	end
	local root = copy:FindFirstChild("HumanoidRootPart") :: BasePart
	local head = copy:FindFirstChild("Head") :: BasePart
	root.Anchored = true
	local joints: { [string]: { motor: Motor6D, rest: CFrame } } = {}
	for _, item in copy:GetDescendants() do
		if item:IsA("Motor6D") then
			joints[item.Name] = { motor = item, rest = item.C0 }
		end
	end
	for _, x in { -0.18, 0.18 } do
		-- "I'm sorry about the eyes. I can't feel them."
		local eye = Instance.new("Part")
		eye.Name = "Eye"
		eye.Size = V(0.26, 0.42, 0.14)
		eye.Color = HOLE
		eye.Material = M.Neon
		eye.CanCollide, eye.CanQuery, eye.CanTouch, eye.Massless = false, false, false, true
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = eye
		eye.CFrame = head.CFrame * C(x * head.Size.X, 0.12, -head.Size.Z * 0.5)
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = head, eye
		weld.Parent = eye
		eye.Parent = copy
	end
	copy.Parent = Workspace
	local feet = 3
	for _, name in { "LeftFoot", "RightFoot", "Left Leg", "LeftLeg" } do
		local foot = copy:FindFirstChild(name)
		if foot and foot:IsA("BasePart") then
			feet = math.max(1, root.Position.Y - foot.Position.Y + foot.Size.Y / 2)
			break
		end
	end
	return setmetatable({ kind = "friend", model = copy, root = root, headPart = head, joints = joints, pose = "stand", t = 0, neck = 0, feet = feet, at = CFrame.identity, speed = 0 }, Copy)
end

function Copy.set(self: any, pose: string)
	if self.pose ~= pose then
		self.pose = pose
		self.t = 0
	end
end

local function bend(self: any, name: string, by: CFrame)
	local joint = self.joints[name]
	if joint then
		joint.motor.C0 = joint.rest * by
	end
end

function Copy.step(self: any, dt: number, at: CFrame, _snap: boolean?)
	self.t += dt
	self.at = at
	self.root.CFrame = at * C(0, self.feet, 0)
	local long = if self.pose == "turn" or self.pose == "lunge" then 1 else 0
	self.neck += (long - self.neck) * (1 - math.exp(-dt * 3.4))
	local k = self.neck
	local t = self.t
	-- C0 of an R6 neck is turned on its side, so lift in the world's sense, not the joint's.
	local neck = self.joints.Neck
	if neck then
		neck.motor.C0 = C(0, k * 1.9, 0) * neck.rest * A(0, 0, k * 0.5 + noise(t * 9, 2) * k * 0.3)
	end
	local wave = if self.pose == "beckon" then 1 else 0
	bend(self, "RightShoulder", A(wave * (1.9 + sin(t * 3) * 0.12), 0, 0))
	bend(self, "RightElbow", A(wave * (0.7 + sin(t * 3) * 0.6), 0, 0))
	bend(self, "Right Shoulder", A(0, 0, wave * (1.7 + sin(t * 3) * 0.35)))
	bend(self, "RightWrist", A(wave * sin(t * 3 + 1) * 0.5, 0, 0))
end

function Copy.head(self: any): CFrame
	return self.headPart.CFrame
end

function Copy.fade(self: any, amount: number)
	for _, item in self.model:GetDescendants() do
		if item:IsA("BasePart") then
			item.LocalTransparencyModifier = amount
		end
	end
end

function Copy.destroy(self: any)
	self.model:Destroy()
end

function Bodies.any(kind: string, face: number?): any
	if kind == "friend" then
		return Bodies.friend(face)
	end
	return Bodies.make(kind, face)
end

return Bodies
