--!strict
-- Everything solid in the game, built from plain parts. The server builds islands and
-- rifts with it; clients use it only to preview a decoration before placing it.
-- Each prop takes the ground point it stands on (as a CFrame) and a scale.

local CollectionService = game:GetService("CollectionService")

local Voxels = require(script.Parent.Voxels)
local Solid = require(script.Parent.Plants).solid

local Scenery = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Colours you might find outdoors. The brightest things on screen should be creatures.
local C = {
	grass = rgb(94, 118, 56),
	grassDark = rgb(76, 98, 48),
	dirt = rgb(118, 92, 68),
	dirtDark = rgb(92, 70, 54),
	bark = rgb(122, 90, 62),
	barkDark = rgb(84, 62, 46),
	leaf = rgb(92, 122, 54),
	leafWarm = rgb(122, 140, 62),
	cap = rgb(178, 52, 46),
	stem = rgb(224, 210, 186),
	stone = rgb(150, 146, 140),
	stoneDark = rgb(108, 104, 101),
	gold = rgb(206, 162, 74),
	water = rgb(62, 126, 142),
	glow = rgb(255, 208, 134),
	rift = rgb(72, 232, 204),
	riftHot = rgb(236, 104, 190),
	white = rgb(238, 236, 230),
	cream = rgb(230, 219, 197),
	roof = rgb(150, 76, 58),
	lilac = rgb(158, 138, 216),
	blossom = rgb(230, 168, 190),
	rock = rgb(122, 116, 109),
	rockDark = rgb(92, 88, 85),
}
Scenery.colors = C

local M = Enum.Material

local PETALS = { rgb(206, 92, 120), rgb(226, 184, 72), rgb(128, 110, 196), rgb(238, 234, 236) }

export type PartOpts = { shape: Enum.PartType?, solid: boolean?, glow: boolean?, clear: number?, name: string?, shadow: boolean?, mat: Enum.Material? }

local function part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, opts: PartOpts?): Part
	local o: PartOpts = opts or {}
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = if o.glow then M.Neon else o.mat or M.SmoothPlastic
	if o.shape then
		p.Shape = o.shape
	end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Transparency = o.clear or 0
	local solid = o.solid ~= false
	p.CanCollide = solid
	p.CanTouch = false
	p.CanQuery = solid
	p.CastShadow = o.shadow ~= false and solid
	if o.name then
		p.Name = o.name
	end
	p.Parent = parent
	return p
end
Scenery.part = part

local SIDE = CFrame.Angles(0, 0, math.pi / 2)

-- An upright cylinder whose TOP is at `cf`.
local function disc(parent: Instance, cf: CFrame, radius: number, tall: number, color: Color3, opts: PartOpts?): Part
	local o: PartOpts = if opts then table.clone(opts) else {}
	o.shape = Enum.PartType.Cylinder
	return part(parent, Vector3.new(tall, radius * 2, radius * 2), cf * CFrame.new(0, -tall / 2, 0) * SIDE, color, o)
end

-- An upright cylinder standing ON `cf`.
local function post(parent: Instance, cf: CFrame, radius: number, tall: number, color: Color3, opts: PartOpts?): Part
	return disc(parent, cf * CFrame.new(0, tall, 0), radius, tall, color, opts)
end

local function ball(parent: Instance, cf: CFrame, size: number, color: Color3, opts: PartOpts?): Part
	local o: PartOpts = if opts then table.clone(opts) else {}
	o.shape = Enum.PartType.Ball
	return part(parent, Vector3.one * size, cf, color, o)
end

-- Ellipsoid. Never solid: the collision box would not match what you see.
local function blob(parent: Instance, cf: CFrame, size: Vector3, color: Color3, opts: PartOpts?): Part
	local o: PartOpts = if opts then table.clone(opts) else {}
	o.solid = false
	local p = part(parent, size, cf, color, o)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

local function light(parent: Instance, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
end

-- Marks a part as something that throws you upwards. Clients do the throwing.
local function bouncy(p: BasePart, radius: number, power: number)
	p:SetAttribute("Radius", radius)
	p:SetAttribute("Power", power)
	CollectionService:AddTag(p, "Bouncy")
end

-- The same spot always gets the same details, without passing a seed around.
local function rngAt(cf: CFrame, salt: number): Random
	local p = cf.Position
	return Random.new(math.floor(math.abs(p.X * 13.7 + p.Z * 7.3 + p.Y * 3.1)) + salt)
end

local function shade(color: Color3, amount: number): Color3
	return if amount >= 0 then color:Lerp(Color3.new(1, 1, 1), amount) else color:Lerp(rgb(34, 28, 26), -amount)
end

local function leaves(parent: Instance, cf: CFrame, size: Vector3, color: Color3, shadow: boolean?)
	local p = blob(parent, cf, size, color, { mat = M.LeafyGrass })
	p.CastShadow = shadow == true
end

-- A crystal of old song. Glows, and hums if you believe the stories.
function Scenery.crystal(parent: Instance, cf: CFrame, tall: number, color: Color3, lit: boolean?)
	local wide = tall * 0.3
	local shaft = part(parent, Vector3.new(wide, tall * 0.74, wide), cf * CFrame.new(0, tall * 0.37, 0) * CFrame.Angles(0, 0.5, 0), color, { mat = M.Glass, solid = false, clear = 0.15 })
	part(parent, Vector3.one * wide * 0.72, cf * CFrame.new(0, tall * 0.74, 0) * CFrame.Angles(math.rad(45), 0, math.rad(35)), shade(color, 0.35), { glow = true, solid = false })
	if lit then
		light(shaft, color, tall * 3.5, 1.2)
	end
end

local function crystals(parent: Instance, cf: CFrame, tall: number, color: Color3)
	Scenery.crystal(parent, cf, tall, color, true)
	Scenery.crystal(parent, cf * CFrame.new(tall * 0.24, 0, 0.1) * CFrame.Angles(0.2, 0, -0.45), tall * 0.62, shade(color, 0.2))
	Scenery.crystal(parent, cf * CFrame.new(-tall * 0.2, 0, -0.2) * CFrame.Angles(-0.25, 0.4, 0.4), tall * 0.5, shade(color, -0.12))
end

Scenery.crystals = crystals

-- Something that grows. The server leaves an invisible marker (with a trunk to bump into)
-- and every client plants the real thing on it, as detailed as that device can manage.
local function flora(parent: Instance, cf: CFrame, kind: string, scale: number, clear: boolean?): Part
	local solid = Solid[kind]
	local wide, tall = if solid then solid[1] * 2 * scale else 1, if solid then solid[2] * scale else 1
	local p = disc(parent, cf * CFrame.new(0, tall, 0), wide / 2, tall, C.leaf, { solid = solid ~= nil and not clear, clear = 1, shadow = false, name = "Flora" })
	p:SetAttribute("Kind", kind)
	p:SetAttribute("Scale", scale)
	CollectionService:AddTag(p, "Flora")
	return p
end
Scenery.flora = flora
Scenery.disc, Scenery.post, Scenery.ball, Scenery.blob, Scenery.light, Scenery.shade = disc, post, ball, blob, light, shade

-- A pointed roof, built up from thin rings.
local function cone(parent: Instance, cf: CFrame, radius: number, tall: number, color: Color3, mat: Enum.Material)
	local rings = 10
	for i = 0, rings - 1 do
		disc(
			parent,
			cf * CFrame.new(0, tall * (i + 1) / rings, 0),
			radius * (1 - i / rings) ^ 1.1,
			tall / rings + 0.05,
			shade(color, if i % 2 == 0 then 0 else -0.07),
			{ solid = false, mat = mat, shadow = i < 3 }
		)
	end
end

Scenery.cone = cone

-- How the rift worlds differ where one builder serves them all.
type Look = {
	ground: Color3,
	groundMat: Enum.Material,
	tile: { Color3 },
	tileMat: Enum.Material,
	glints: { Color3 },
	planks: { Color3 },
	plankMat: Enum.Material,
	beam: Color3,
	lamp: Color3,
	rope: Color3,
	water: Color3,
}
local LOOKS: { [string]: Look } = {
	jungle = {
		ground = C.stone,
		groundMat = M.Slate,
		tile = { C.stoneDark, C.stone, rgb(190, 158, 96) },
		tileMat = M.Marble,
		glints = { C.rift, C.lilac },
		planks = { rgb(148, 112, 78), rgb(126, 94, 66), rgb(138, 104, 72) },
		plankMat = M.WoodPlanks,
		beam = C.bark,
		lamp = C.glow,
		rope = C.stem,
		water = C.water,
	},
	frostfall = {
		ground = rgb(150, 190, 216),
		groundMat = M.Ice,
		tile = { rgb(112, 152, 190), rgb(196, 222, 240), rgb(120, 230, 220) },
		tileMat = M.Ice,
		glints = { rgb(120, 214, 255), rgb(150, 150, 255) },
		planks = { rgb(196, 214, 230), rgb(170, 194, 216), rgb(222, 234, 244) },
		plankMat = M.WoodPlanks,
		beam = rgb(108, 116, 136),
		lamp = rgb(140, 236, 255),
		rope = rgb(226, 232, 244),
		water = rgb(168, 224, 246),
	},
	glitchcity = {
		ground = rgb(56, 54, 84),
		groundMat = M.Pavement,
		tile = { rgb(38, 34, 66), rgb(66, 62, 104), rgb(64, 224, 255) },
		tileMat = M.Metal,
		glints = { rgb(255, 78, 196), rgb(64, 224, 255) },
		planks = {},
		plankMat = M.Metal,
		beam = rgb(38, 34, 66),
		lamp = rgb(255, 78, 196),
		rope = rgb(64, 224, 255),
		water = rgb(150, 90, 255),
	},
}

-- A floating islet. The top surface is at `cf`. The land itself is Roblox terrain; the
-- smooth disc on top is what you walk on, so feet and creatures never catch on a bump.
function Scenery.islet(parent: Instance, cf: CFrame, radius: number, kind: string?, world: string?)
	local sort = kind or "home"
	local city = world == "glitchcity"
	local look = LOOKS[world or "jungle"]
	local paved = sort == "temple" or sort == "plaza" or city
	local rng = rngAt(cf, 1)
	Voxels.islet(cf.Position, radius, sort, world)
	local ground = disc(
		parent,
		cf,
		radius,
		2,
		if sort == "temple" or city then look.ground else rgb(196, 184, 164),
		{ name = "Ground", mat = if sort == "temple" or city then look.groundMat else M.Limestone, clear = if paved then 0 else 1 }
	)
	ground:SetAttribute("Look", world)
	ground:SetAttribute("Kind", sort)
	ground:SetAttribute("Radius", radius)
	CollectionService:AddTag(ground, "Ground") -- clients grow grass tufts on it
	if city then
		disc(parent, cf * CFrame.new(0, -0.6, 0), radius + 1.2, 4, look.tile[1], { mat = M.Concrete })
		disc(parent, cf * CFrame.new(0, -0.35, 0), radius + 0.7, 0.4, look.glints[rng:NextInteger(1, 2)], { glow = true, solid = false })
	elseif paved then
		disc(parent, cf * CFrame.new(0, -0.6, 0), radius + 1.2, 4, if sort == "temple" then look.tile[1] else C.stoneDark, { mat = M.Cobblestone })
	end
	if radius > 10 then
		-- Old song crystals grow where the land tore.
		local deep = radius * 0.34 + 3
		local color = if kind == "secret" then C.riftHot elseif rng:NextNumber() < 0.5 then look.glints[1] else look.glints[2]
		for i = 1, 2 do
			local a = rng:NextNumber(0, 2 * math.pi)
			crystals(
				parent,
				cf * CFrame.new(math.cos(a) * radius * 0.62, -8 - deep * 0.7, math.sin(a) * radius * 0.62) * CFrame.Angles(math.pi + math.sin(a) * 0.5, 0, math.cos(a) * 0.5),
				4 + radius * 0.09,
				if i == 1 then color else shade(color, 0.2)
			)
		end
	end
	if sort ~= "stone" and not paved then
		-- Boulders half sunk in the rim.
		for i = 1, math.clamp(math.floor(radius / 9), 1, 6) do
			local a = (i + rng:NextNumber(-0.4, 0.4)) / 6 * 2 * math.pi
			flora(parent, cf * CFrame.new(math.cos(a) * (radius + 2), -1.6, math.sin(a) * (radius + 2)) * CFrame.Angles(0, a, 0), `rock{i % 3 + 1}`, rng:NextNumber(0.5, 0.9), true)
		end
	end
	Scenery.ground(parent, cf, radius, kind, world)
end

-- Takes an islet's land away again. The parts are the caller's to destroy.
function Scenery.sink(at: Vector3, radius: number)
	Voxels.clearIslet(at, radius)
end

-- Thin painted shapes on the ground. Never solid, and too thin to trip on.
local function paint(parent: Instance, cf: CFrame, radius: number, height: number, color: Color3, mat: Enum.Material?)
	disc(parent, cf * CFrame.new(0, height, 0), radius, height, color, { solid = false, mat = mat })
end

-- Breaks up a big flat top: patches of a second shade, or rings of tile at the temple.
function Scenery.ground(parent: Instance, cf: CFrame, radius: number, kind: string?, world: string?)
	local look = LOOKS[world or "jungle"]
	local marble = look.tileMat
	if world == "glitchcity" and kind ~= "temple" then
		-- Streets of light, and a few paving slabs that came loose from the grid.
		local rng = rngAt(cf, 21)
		for i = -2, 2 do
			local off = i * radius * 0.36
			local long = 2 * math.sqrt(math.max(0, (radius * 0.94) ^ 2 - off * off))
			local color = look.glints[(i % 2) + 1]
			part(parent, Vector3.new(0.22, 0.1, long), cf * CFrame.new(off, 0.05, 0), color, { solid = false, glow = true, clear = 0.25 })
			part(parent, Vector3.new(long, 0.1, 0.22), cf * CFrame.new(0, 0.05, off), color, { solid = false, glow = true, clear = 0.25 })
		end
		for _ = 1, math.floor(radius / 4) do
			local a, d = rng:NextNumber(0, 2 * math.pi), math.sqrt(rng:NextNumber()) * radius * 0.8
			local size = rng:NextInteger(2, 4)
			part(
				parent,
				Vector3.new(size, 0.12, size),
				cf * CFrame.new(math.round(math.cos(a) * d / 2) * 2, 0.05, math.round(math.sin(a) * d / 2) * 2),
				if rng:NextNumber() < 0.8 then look.tile[2] else look.glints[rng:NextInteger(1, 2)],
				{ solid = false, mat = M.Metal }
			)
		end
	elseif kind == "temple" or kind == "plaza" then
		local dark, pale, gold = look.tile[1], look.tile[2], look.tile[3]
		if kind == "plaza" then
			dark, pale = rgb(168, 150, 130), rgb(208, 196, 176)
		end
		paint(parent, cf, radius * 0.86, 0.1, dark, marble)
		paint(parent, cf, radius * 0.8, 0.14, pale, marble)
		-- Spokes like a sundial.
		for i = 1, 12 do
			local a = i / 12 * 2 * math.pi
			part(parent, Vector3.new(radius * 0.36, 0.17, 1.1), cf * CFrame.Angles(0, a, 0) * CFrame.new(radius * 0.61, 0.085, 0), if i % 3 == 0 then gold else dark, { solid = false, mat = marble })
		end
		paint(parent, cf, radius * 0.42, 0.18, gold, marble)
		paint(parent, cf, radius * 0.38, 0.22, dark, marble)
		paint(parent, cf, radius * 0.3, 0.25, pale, marble)
	end
end

-- Stepping stones between two points.
function Scenery.path(parent: Instance, from: CFrame, to: Vector3)
	local delta = to - from.Position
	local count = math.floor(delta.Magnitude / 3.4)
	for i = 1, count do
		local at = CFrame.new(from.Position + delta * (i / (count + 1))) * CFrame.Angles(0, i * 1.7, 0) * CFrame.new(if i % 2 == 0 then 0.8 else -0.6, 0, 0)
		paint(parent, at, 1.5 + i % 3 * 0.25, 0.26, if i % 3 == 0 then rgb(170, 162, 152) else C.stone, M.Slate)
		if i % 2 == 0 then
			paint(parent, at * CFrame.new(2.1, 0, 0.8), 0.6, 0.2, rgb(170, 162, 152), M.Slate)
		end
	end
end

-- Water that runs to the edge at `cf` (facing outward, -Z) and pours off it.
function Scenery.falls(parent: Instance, cf: CFrame, wide: number, tall: number, world: string?)
	local water = LOOKS[world or "jungle"].water
	local city = world == "glitchcity" -- there, it isn't water
	part(parent, Vector3.new(wide, 0.3, 9), cf * CFrame.new(0, 0.12, 4), water, { solid = false, clear = 0.35, mat = M.Glass, glow = city })
	for i, bit in { { 0, 1, 0.3 }, { 0.12, 0.66, 0.12 }, { -0.1, 0.34, 0.05 } } do
		local sheet = part(
			parent,
			Vector3.new(wide * bit[2], tall * (1 - i * 0.08), 0.35),
			cf * CFrame.new(bit[1] * wide, -tall * (1 - i * 0.08) / 2 + 0.2, -0.7 - i * 0.3),
			if i == 1 then water else shade(water, i * 0.28),
			{ solid = false, clear = 0.25 + bit[3] + (if city then 0.15 else 0), mat = M.Glass, glow = city, name = if i == 1 then "Falls" else nil }
		)
		if i == 1 then
			CollectionService:AddTag(sheet, "Falls") -- clients add spray
		end
	end
	if world == "frostfall" then -- the edges froze on the way down
		for i = 1, 6 do
			local long = tall * (0.12 + i % 3 * 0.09)
			part(parent, Vector3.new(0.7, long, 0.6), cf * CFrame.new((i - 3.5) * wide * 0.2, -long / 2, -0.5 - i % 2 * 0.4), rgb(210, 238, 250), { solid = false, clear = 0.1, mat = M.Ice })
		end
	end
	for _, side in { -1, 1 } do
		if city then
			part(parent, Vector3.new(0.7, 1.2, 9), cf * CFrame.new(side * (wide / 2 + 0.4), 0.5, 3.6), LOOKS.glitchcity.tile[1], { mat = M.Metal })
			continue
		end
		blob(parent, cf * CFrame.new(side * (wide / 2 + 0.7), 0.3, 1), Vector3.new(2.6, 2, 3), C.stone, { mat = M.Slate })
		blob(parent, cf * CFrame.new(side * (wide / 2 + 0.5), 0.2, 5), Vector3.new(2, 1.4, 2.4), C.stoneDark, { mat = M.Slate })
	end
end

-- A sign you can read from the front (the -Z side).
function Scenery.board(parent: Instance, cf: CFrame, size: Vector3, text: string, color: Color3?, ink: Color3?): Part
	local face = part(parent, size, cf, color or C.cream, { mat = M.Wood, solid = false, name = "Board" })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.4
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(0.05, 0.08)
	label.Size = UDim2.fromScale(0.9, 0.84)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextWrapped = true
	label.TextColor3 = ink or rgb(74, 44, 104)
	label.Text = text
	label.Parent = gui
	gui.Parent = face
	return face
end

-- Props -----------------------------------------------------------------------

type Prop = (Instance, CFrame, number) -> ()
local props: { [string]: Prop } = {}
Scenery.props = props

-- The same plants out of plain parts. Used when a device can't build meshes, and for
-- the see-through preview while you're decorating.
local sketch: { [string]: Prop } = {}
Scenery.sketch = sketch

local CANOPIES = {
	{ rgb(92, 122, 54), rgb(116, 138, 62), rgb(74, 104, 48) },
	{ rgb(104, 132, 60), rgb(130, 148, 66), rgb(82, 112, 52) },
	{ rgb(230, 168, 190), rgb(240, 194, 210), rgb(214, 146, 172) }, -- blossom
	{ rgb(196, 128, 50), rgb(208, 152, 62), rgb(176, 98, 44) }, -- gold
	{ rgb(150, 226, 236), rgb(176, 190, 255), rgb(140, 240, 220) }, -- frost
}

local function tree(parent: Instance, cf: CFrame, s: number, look: { Color3 }, rng: Random)
	post(parent, cf, 0.95 * s, 4.6 * s, C.bark, { mat = M.Wood })
	post(parent, cf * CFrame.new(0.15 * s, 4.2 * s, 0) * CFrame.Angles(0, 0, -0.09), 0.72 * s, 4.4 * s, C.bark, { mat = M.Wood, solid = false })
	for i = 1, 4 do -- roots
		blob(parent, cf * CFrame.Angles(0, i * 1.57 + 0.4, 0) * CFrame.new(0, 0.35 * s, -1.1 * s) * CFrame.Angles(0.45, 0, 0), Vector3.new(0.9, 0.9, 2.6) * s, C.barkDark, { mat = M.Wood })
	end
	part(parent, Vector3.new(0.5, 3.4, 0.5) * s, cf * CFrame.new(-1.3 * s, 6.3 * s, 0.3 * s) * CFrame.Angles(0, 0, 0.8), C.bark, { mat = M.Wood, solid = false })
	leaves(parent, cf * CFrame.new(0.3 * s, 9.6 * s, 0), Vector3.new(9.6, 6.6, 9) * s, look[1], true)
	leaves(parent, cf * CFrame.new(0.4 * s, 12.6 * s, 0.3 * s), Vector3.new(6.4, 4.6, 6.2) * s, look[2])
	for i = 1, 5 do
		local a = i / 5 * 2 * math.pi + rng:NextNumber(0, 0.6)
		local size = rng:NextNumber(3.6, 5) * s
		leaves(parent, cf * CFrame.new(math.cos(a) * 3.7 * s, rng:NextNumber(7.4, 9.8) * s, math.sin(a) * 3.7 * s), Vector3.new(size, size * 0.78, size), if i % 2 == 0 then look[3] else look[1])
	end
	leaves(parent, cf * CFrame.new(-2.4 * s, 11 * s, -1.6 * s), Vector3.new(4, 3, 4) * s, look[2])
end

local SORTS: { [string]: { number } } = { frostbloom = { 5, 1.1 }, oak = { 1, 1.75 }, elm = { 2, 2.2 }, birch = { 2, 1.7 }, blossom = { 3, 1.15 }, autumn = { 4, 1.55 } }
for kind: string, look: { number } in SORTS do
	sketch[kind] = function(parent: Instance, cf: CFrame, s: number)
		tree(parent, cf, s * look[2], CANOPIES[look[1]], rngAt(cf, 5))
	end
end

function props.tree(parent, cf, s)
	local pick = rngAt(cf, 5):NextNumber()
	local kind = if pick < 0.4 then "oak" elseif pick < 0.6 then "birch" elseif pick < 0.82 then "autumn" else "elm"
	flora(parent, cf, kind, s * (if kind == "elm" then 0.5 else 0.62))
end

-- Always pink, with petals drifting off it (clients add those).
function props.blossom(parent, cf, s)
	flora(parent, cf, "blossom", s * 0.92)
	local heart = part(parent, Vector3.one, cf * CFrame.new(0, 9 * s, 0), C.blossom, { solid = false, clear = 1, name = "Petals" })
	heart:SetAttribute("Radius", 5 * s)
	CollectionService:AddTag(heart, "Petals")
end

function sketch.palm(parent: Instance, cf: CFrame, scale: number)
	local s = scale * 1.4
	local at = cf
	for i = 1, 6 do
		post(parent, at, (1.15 - i * 0.08) * s, 2 * s, if i % 2 == 0 then C.bark else shade(C.bark, -0.14), { mat = M.Wood, solid = i < 4 })
		disc(parent, at * CFrame.new(0, 2 * s, 0), (1.26 - i * 0.08) * s, 0.35 * s, C.barkDark, { solid = false, mat = M.Wood })
		at = at * CFrame.new(0, 1.86 * s, 0) * CFrame.Angles(0.07, 0, 0.045)
	end
	for i = 1, 8 do
		local frond = at * CFrame.Angles(0, i / 8 * 2 * math.pi, 0)
		local color = if i % 2 == 0 then C.leaf else C.leafWarm
		-- Two pieces, so each frond arches over.
		blob(parent, frond * CFrame.Angles(0.2, 0, 0) * CFrame.new(0, 0.2 * s, -2.2 * s), Vector3.new(1.7, 0.45, 4.8) * s, color, { mat = M.LeafyGrass })
		blob(parent, frond * CFrame.new(0, -0.35 * s, -5.3 * s) * CFrame.Angles(-0.55, 0, 0), Vector3.new(2, 0.4, 4.6) * s, shade(color, 0.08), { mat = M.LeafyGrass })
	end
	leaves(parent, at * CFrame.new(0, 0.3 * s, 0), Vector3.new(2, 1.3, 2) * s, C.grassDark)
	for i = 1, 3 do
		ball(parent, at * CFrame.new(math.cos(i * 2.1) * 0.95 * s, -0.75 * s, math.sin(i * 2.1) * 0.95 * s), 1.35 * s, C.barkDark, { solid = false, mat = M.Wood })
	end
end

function props.palm(parent, cf, s)
	flora(parent, cf, "palm", s * 0.72)
end

function props.mushroom(parent, cf, s)
	post(parent, cf, 1.35 * s, 4 * s, C.stem)
	blob(parent, cf * CFrame.new(0, 0.5 * s, 0), Vector3.new(3.6, 1.8, 3.6) * s, C.stem)
	disc(parent, cf * CFrame.new(0, 3.3 * s, 0), 2.1 * s, 0.4 * s, shade(C.stem, -0.1), { solid = false }) -- the frill
	-- What you land on. The dome you see is just above it.
	local top = disc(parent, cf * CFrame.new(0, 5.4 * s, 0), 4.2 * s, 1.5 * s, C.cap, { name = "Boing", clear = 1, shadow = false })
	blob(parent, cf * CFrame.new(0, 4.3 * s, 0), Vector3.new(9, 3.2, 9) * s, C.cap)
	blob(parent, cf * CFrame.new(0, 4.05 * s, 0), Vector3.new(8.4, 1.7, 8.4) * s, shade(C.stem, -0.06))
	disc(parent, cf * CFrame.new(0, 4.62 * s, 0), 4.4 * s, 0.7 * s, C.cap, { solid = false })
	for i = 1, 7 do
		local a = i / 6 * 2 * math.pi
		local out = if i == 7 then 0 elseif i % 2 == 0 then 2.9 else 2
		local lift = 4.3 + 1.6 * math.sqrt(1 - (out / 4.5) ^ 2)
		blob(parent, cf * CFrame.new(math.cos(a) * out * s, lift * s, math.sin(a) * out * s), Vector3.new(1.3, 0.4, 1.3) * (if i % 2 == 0 then s * 0.8 else s), C.white)
	end
	for i = 1, 2 do -- little ones at its feet
		local at = cf * CFrame.new(math.cos(i * 2.6) * 2.4 * s, 0, math.sin(i * 2.6) * 2.4 * s)
		part(parent, Vector3.new(0.5, 1.2, 0.5) * s, at * CFrame.new(0, 0.6 * s, 0), C.stem, { solid = false })
		blob(parent, at * CFrame.new(0, 1.3 * s, 0), Vector3.new(1.7, 1, 1.7) * s, if i == 1 then rgb(255, 170, 90) else C.cap)
	end
	bouncy(top, 4.6 * s, 92)
end

function sketch.fern(parent: Instance, cf: CFrame, s: number)
	for i = 1, 6 do
		local arm = cf * CFrame.Angles(0, i / 6 * 2 * math.pi, 0)
		local color = if i % 2 == 0 then C.leaf else C.leafWarm
		blob(parent, arm * CFrame.Angles(0.8, 0, 0) * CFrame.new(0, 0.5 * s, -1.1 * s), Vector3.new(0.8, 0.3, 2.6) * s, color, { mat = M.LeafyGrass })
		blob(parent, arm * CFrame.new(0, 1.75 * s, -2.3 * s) * CFrame.Angles(-0.15, 0, 0), Vector3.new(0.9, 0.28, 2.2) * s, shade(color, 0.12), { mat = M.LeafyGrass })
	end
end

function props.fern(parent, cf, s)
	flora(parent, cf, "fern", s)
end

function props.flowers(parent, cf, s)
	flora(parent, cf, "flowers", s)
end

function sketch.flowers(parent: Instance, cf: CFrame, s: number)
	local rng = rngAt(cf, 9)
	local first = rng:NextInteger(1, #PETALS)
	for i = 1, 5 do
		local tall = rng:NextNumber(1, 1.8) * s
		local at = cf * CFrame.Angles(0, i * 1.9, 0) * CFrame.new(0, 0, 0.4 + i * 0.34)
		part(parent, Vector3.new(0.16, tall, 0.16), at * CFrame.new(0, tall / 2, 0), C.grassDark, { solid = false })
		local head = at * CFrame.new(0, tall, 0) * CFrame.Angles(0.3, i, 0)
		local color = PETALS[(first + i) % #PETALS + 1]
		-- Two crossed ovals and one more at an angle read as six petals.
		for k = 0, 2 do
			blob(parent, head * CFrame.Angles(0, k * math.pi / 3, 0), Vector3.new(1.5, 0.26, 0.6) * s, if k == 1 then shade(color, 0.16) else color)
		end
		ball(parent, head * CFrame.new(0, 0.12 * s, 0), 0.5 * s, C.gold, { solid = false })
	end
	blob(parent, cf * CFrame.new(0.4, 0.15, 0.9), Vector3.new(3.4, 0.7, 3.4) * s, C.grassDark, { mat = M.LeafyGrass })
end

function sketch.rock1(parent: Instance, cf: CFrame, scale: number)
	local s = scale * 1.5
	blob(parent, cf * CFrame.new(0, 0.9 * s, 0) * CFrame.Angles(0, 0.4, 0.1), Vector3.new(4.6, 3.6, 4) * s, C.stone, { mat = M.Slate })
	blob(parent, cf * CFrame.new(1.9 * s, 0.5 * s, 0.9 * s), Vector3.new(2.7, 2.2, 2.6) * s, C.stoneDark, { mat = M.Slate })
	blob(parent, cf * CFrame.new(-1.6 * s, 0.3 * s, 1.3 * s), Vector3.new(1.7, 1.3, 1.6) * s, shade(C.stone, 0.14), { mat = M.Slate })
end
sketch.rock2, sketch.rock3 = sketch.rock1, sketch.rock1

function props.rock(parent, cf, s)
	flora(parent, cf * CFrame.new(0, -0.3, 0), `rock{rngAt(cf, 2):NextInteger(1, 3)}`, s * 0.8)
	flora(parent, cf * CFrame.new(3 * s, -0.4, 1.2 * s), "rock1", s * 0.3, true)
end

local NEEDLES: { [string]: Color3 } = { pine = rgb(66, 92, 56), fir = rgb(72, 98, 60), snowpine = rgb(190, 204, 206) }
for kind, color in NEEDLES do
	sketch[kind] = function(parent: Instance, cf: CFrame, s: number)
		local tall = if kind == "pine" then 36 else 27
		post(parent, cf, 0.7 * s, tall * 0.3 * s, C.barkDark, { mat = M.Wood, solid = false })
		for i = 0, 5 do
			disc(
				parent,
				cf * CFrame.new(0, (0.3 + i * 0.14) * tall * s, 0),
				tall * 0.23 * (1 - i / 6.6) * s,
				tall * 0.12 * s,
				shade(color, (i % 2) * -0.12),
				{ mat = M.LeafyGrass, solid = false, shadow = i == 0 }
			)
		end
	end
end
function sketch.elder(parent: Instance, cf: CFrame, s: number)
	tree(parent, cf, s * 7.6, CANOPIES[1], rngAt(cf, 5))
end
function sketch.monolith(parent: Instance, cf: CFrame, s: number)
	part(parent, Vector3.new(4.6, 13, 3) * s, cf * CFrame.new(0, 5 * s, 0) * CFrame.Angles(0.05, 0, 0.05), C.stoneDark, { mat = M.Slate, solid = false })
end
function sketch.bell(parent: Instance, cf: CFrame, s: number)
	disc(parent, cf * CFrame.new(0, 0.6 * s, 0), 2.8 * s, 0.6 * s, C.gold, { solid = false, mat = M.Metal })
	blob(parent, cf * CFrame.new(0, 1.8 * s, 0), Vector3.new(4.2, 4.8, 4.2) * s, C.gold, { mat = M.Metal })
end
function sketch.rowboat(parent: Instance, cf: CFrame, s: number)
	part(parent, Vector3.new(4, 1.6, 9) * s, cf * CFrame.new(0, 1 * s, 0), rgb(146, 72, 54), { solid = false, mat = M.WoodPlanks })
	part(parent, Vector3.new(4.4, 0.3, 9.4) * s, cf * CFrame.new(0, 1.9 * s, 0), C.cream, { solid = false, mat = M.Wood })
end
function sketch.bush(parent: Instance, cf: CFrame, s: number)
	leaves(parent, cf * CFrame.new(0, 1.4 * s, 0), Vector3.new(5.4, 3.6, 5) * s, C.leaf)
	leaves(parent, cf * CFrame.new(1.4 * s, 1 * s, 1 * s), Vector3.new(3.4, 2.4, 3) * s, C.leafWarm)
end
function sketch.scrub(parent: Instance, cf: CFrame, s: number)
	leaves(parent, cf * CFrame.new(0, 0.8 * s, 0), Vector3.new(4, 2.2, 3.6) * s, rgb(140, 132, 84))
end
function sketch.reeds(parent: Instance, cf: CFrame, s: number)
	for i = 1, 4 do
		part(parent, Vector3.new(0.2, 4 + i * 0.3, 0.3) * s, cf * CFrame.Angles(0, i * 1.6, 0.1) * CFrame.new(0.7 * s, 2 * s, 0), rgb(134, 142, 76), { solid = false })
	end
end
function sketch.tallgrass(parent: Instance, cf: CFrame, s: number)
	for i = 1, 4 do
		part(parent, Vector3.new(0.14, 2, 0.5) * s, cf * CFrame.Angles(0, i * 1.6, 0.25) * CFrame.new(0.7 * s, 0.9 * s, 0), rgb(120, 134, 64), { shape = Enum.PartType.Wedge, solid = false })
	end
end
function sketch.cactus(parent: Instance, cf: CFrame, s: number)
	post(parent, cf, 0.95 * s, 9.5 * s, rgb(92, 122, 72), { mat = M.LeafyGrass, solid = false })
	for _, x in { -2.3, 2.3 } do
		post(parent, cf * CFrame.new(x * s, 4 * s, 0), 0.6 * s, 3.4 * s, rgb(92, 122, 72), { mat = M.LeafyGrass, solid = false })
		part(parent, Vector3.new(2.3, 1, 1) * s, cf * CFrame.new(x / 2 * s, 4.4 * s, 0), rgb(92, 122, 72), { mat = M.LeafyGrass, solid = false })
	end
end
function sketch.snag(parent: Instance, cf: CFrame, s: number)
	post(parent, cf, 0.6 * s, 11 * s, rgb(96, 84, 76), { mat = M.Wood, solid = false })
	for i = 1, 3 do
		part(
			parent,
			Vector3.new(0.4, 5, 0.4) * s,
			cf * CFrame.new(0, (6 + i * 1.6) * s, 0) * CFrame.Angles(0, i * 2.1, 0.9) * CFrame.new(0, 2 * s, 0),
			rgb(96, 84, 76),
			{ mat = M.Wood, solid = false }
		)
	end
end

function props.lantern(parent, cf, s)
	disc(parent, cf * CFrame.new(0, 0.5 * s, 0), 0.8 * s, 0.6 * s, C.stoneDark, { mat = M.Slate })
	post(parent, cf, 0.26 * s, 6 * s, C.barkDark, { mat = M.Wood })
	part(parent, Vector3.new(0.3, 0.3, 2.2) * s, cf * CFrame.new(0, 5.8 * s, -0.8 * s), C.barkDark, { mat = M.Wood, solid = false })
	local hang = cf * CFrame.new(0, 4.6 * s, -1.6 * s)
	part(parent, Vector3.new(0.1, 0.8, 0.1) * s, hang * CFrame.new(0, 0.9 * s, 0), C.gold, { solid = false })
	disc(parent, hang * CFrame.new(0, 0.75 * s, 0), 0.75 * s, 0.25 * s, C.gold, { solid = false })
	local bulb = blob(parent, hang, Vector3.new(1.3, 1.5, 1.3) * s, C.glow, { glow = true })
	disc(parent, hang * CFrame.new(0, -0.6 * s, 0), 0.6 * s, 0.2 * s, C.gold, { solid = false })
	light(bulb, C.glow, 18 * s, 1.2)
end

-- The hollow log that hides the way up. Fireflies are the only hint.
function props.log(parent, cf, s)
	for i = 0, 7 do
		local a = i / 8 * 2 * math.pi
		if i ~= 6 then
			part(parent, Vector3.new(2.7, 5.4 + i % 3 * 0.8, 0.9) * s, cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 2.9 * s, -3.4 * s), if i % 2 == 0 then C.bark else C.barkDark, { mat = M.Wood })
		end
	end
	for i = 1, 4 do
		blob(parent, cf * CFrame.Angles(0, i * 1.6, 0) * CFrame.new(0, 0.3 * s, -4 * s) * CFrame.Angles(0.4, 0, 0), Vector3.new(1.3, 1.1, 3) * s, C.barkDark, { mat = M.Wood })
	end
	leaves(parent, cf * CFrame.new(2.6 * s, 5.6 * s, 2 * s), Vector3.new(3, 1.2, 2.6) * s, C.leaf)
	disc(parent, cf * CFrame.new(0, 0.15, 0), 2.6 * s, 0.3, rgb(44, 34, 40), { solid = false })
	for i = 1, 3 do
		ball(parent, cf * CFrame.new(math.cos(i * 2.1) * 2 * s, (5.5 + i) * s, math.sin(i * 2.1) * 2 * s), 0.35, C.glow, { glow = true, solid = false })
	end
end

function props.bench(parent, cf, s)
	part(parent, Vector3.new(6, 2, 2) * s, cf * CFrame.new(0, 1.4 * s, 0), C.bark, { shape = Enum.PartType.Cylinder, mat = M.Wood })
	for _, x in { -3, 3 } do
		part(parent, Vector3.new(0.1, 1.5, 1.5) * s, cf * CFrame.new(x * s, 1.4 * s, 0), shade(C.stem, -0.08), { shape = Enum.PartType.Cylinder, solid = false, mat = M.Wood })
	end
	for _, x in { -2, 2 } do
		part(parent, Vector3.new(0.8, 1, 1.8) * s, cf * CFrame.new(x * s, 0.4 * s, 0), C.barkDark, { mat = M.Wood })
	end
	leaves(parent, cf * CFrame.new(2.2 * s, 2.3 * s, 0.4 * s), Vector3.new(1.3, 0.4, 1) * s, C.leaf)
	local seat = Instance.new("Seat")
	seat.Name = "Sit"
	seat.Anchored = true
	seat.Transparency = 1
	seat.CanCollide = false
	seat.Size = Vector3.new(2, 0.4, 2) * s
	seat.CFrame = cf * CFrame.new(0, 2.5 * s, 0)
	seat.Parent = parent
end

function props.step(parent, cf, s)
	disc(parent, cf * CFrame.new(0, 4 * s, 0), 2.6 * s, 0.9 * s, C.gold)
	disc(parent, cf * CFrame.new(0, 3.3 * s, 0), 2.2 * s, 0.4 * s, C.white, { solid = false })
	post(parent, cf, 0.8 * s, 3.2 * s, C.stoneDark, { mat = M.Slate })
end

function props.beam(parent, cf, s)
	part(parent, Vector3.new(1.6, 1, 9.5) * s, cf * CFrame.new(0, 3.5 * s, 0), C.water)
	for i = -2, 2 do
		part(parent, Vector3.new(1.66, 1.06, 0.8) * s, cf * CFrame.new(0, 3.5 * s, i * 2 * s), C.white, { solid = false })
	end
	for _, z in { -4, 4 } do
		part(parent, Vector3.new(1.4, 3, 1) * s, cf * CFrame.new(0, 1.5 * s, z * s), C.stoneDark, { mat = M.Slate })
	end
end

function props.arch(parent, cf, s)
	for _, x in { -4, 4 } do
		post(parent, cf * CFrame.new(x * s, 0, 0), 0.7 * s, 8 * s, C.cap)
		for i = 1, 3 do
			disc(parent, cf * CFrame.new(x * s, i * 2.4 * s, 0), 0.76 * s, 0.7 * s, C.white, { solid = false })
		end
		ball(parent, cf * CFrame.new(x * s, 9.9 * s, 0), 1.5 * s, C.gold, { solid = false })
	end
	part(parent, Vector3.new(10, 2, 1.4) * s, cf * CFrame.new(0, 8.6 * s, 0), C.gold)
	for i = -2, 2 do
		part(parent, Vector3.new(0.9, 0.9, 1.6) * s, cf * CFrame.new(i * 2 * s, (8.6 + (i % 2) * 0.5) * s, 0), C.white, { solid = false })
	end
end

function props.pond(parent, cf, s)
	disc(parent, cf * CFrame.new(0, 0.5 * s, 0), 4.6 * s, 0.9 * s, rgb(46, 84, 92), { mat = M.Slate })
	disc(parent, cf * CFrame.new(0, 0.62 * s, 0), 4.3 * s, 0.3, C.water, { solid = false, clear = 0.25, mat = M.Glass })
	for i = 1, 11 do
		local a = i / 11 * 2 * math.pi
		blob(parent, cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.4 * s, -4.7 * s), Vector3.new(2.7, 1.3 + i % 3 * 0.3, 1.8) * s, if i % 2 == 0 then C.stone else C.stoneDark, { mat = M.Slate })
	end
	blob(parent, cf * CFrame.new(1.6 * s, 0.75 * s, 0.8 * s), Vector3.new(2, 0.2, 1.7) * s, C.leaf)
	blob(parent, cf * CFrame.new(-1.4 * s, 0.75 * s, -1.2 * s), Vector3.new(1.6, 0.2, 1.5) * s, C.leafWarm)
	blob(parent, cf * CFrame.new(1.6 * s, 1.05 * s, 0.8 * s), Vector3.new(1, 0.6, 1) * s, C.blossom)
	for i = 1, 3 do -- reeds
		part(parent, Vector3.new(0.16, 3 + i * 0.5, 0.16) * s, cf * CFrame.new((-3.3 + i * 0.4) * s, 1.8 * s, (2 + i * 0.3) * s) * CFrame.Angles(0.05 * i, 0, 0.08), C.grassDark, { solid = false })
		blob(parent, cf * CFrame.new((-3.4 + i * 0.4) * s, (3.4 + i * 0.25) * s, (2.1 + i * 0.35) * s), Vector3.new(0.4, 1.2, 0.4) * s, C.barkDark)
	end
end

function props.nest(parent, cf, s)
	for i = 1, 14 do
		local a = i / 14 * 2 * math.pi
		part(
			parent,
			Vector3.new(3.2, 0.7, 0.8) * s,
			cf * CFrame.Angles(0, a, 0) * CFrame.new(0, (0.45 + i % 3 * 0.3) * s, -3.3 * s) * CFrame.Angles(0.2, 0.3, i % 2 * 0.24 - 0.12),
			if i % 3 == 0 then C.barkDark elseif i % 2 == 0 then C.bark else rgb(170, 132, 84),
			{ mat = M.Wood }
		)
	end
	disc(parent, cf * CFrame.new(0, 0.3 * s, 0), 3.2 * s, 0.4, rgb(206, 184, 140), { solid = false, mat = M.Fabric })
	blob(parent, cf * CFrame.new(-0.9 * s, 0.6 * s, 0.4 * s), Vector3.new(2.6, 0.9, 2) * s, C.blossom, { mat = M.Fabric })
	blob(parent, cf * CFrame.new(1.1 * s, 0.6 * s, -0.5 * s), Vector3.new(2.2, 0.8, 1.9) * s, C.lilac, { mat = M.Fabric })
end

function props.trophy(parent, cf, s)
	part(parent, Vector3.new(4.6, 0.7, 4.6) * s, cf * CFrame.new(0, 0.35 * s, 0), C.stoneDark, { mat = M.Marble })
	part(parent, Vector3.new(3.8, 1.1, 3.8) * s, cf * CFrame.new(0, 1.1 * s, 0), C.stone, { mat = M.Marble })
	post(parent, cf * CFrame.new(0, 1.6 * s, 0), 0.6 * s, 2 * s, C.gold, { mat = M.Foil })
	ball(parent, cf * CFrame.new(0, 5 * s, 0), 3.4 * s, C.gold, { mat = M.Foil })
	for i = 1, 8 do
		local a = i / 8 * 2 * math.pi
		part(
			parent,
			Vector3.new(0.7, 1.4, 0.7) * s,
			cf * CFrame.new(math.cos(a) * 2.3 * s, 5 * s, math.sin(a) * 2.3 * s) * CFrame.Angles(0, -a, math.pi / 2),
			if i % 2 == 0 then C.rift else C.riftHot,
			{ glow = true, solid = false }
		)
	end
end

function props.crystals(parent, cf, s)
	local rng = rngAt(cf, 3)
	crystals(parent, cf, 6 * s, if rng:NextNumber() < 0.5 then C.rift else C.lilac)
	blob(parent, cf * CFrame.new(0, 0.1, 0), Vector3.new(4.4, 1.4, 4) * s, C.stoneDark, { mat = M.Slate })
end

function props.windmill(parent, cf, s)
	for i = 0, 3 do
		disc(parent, cf * CFrame.new(0, (i + 1) * 2.6 * s, 0), (2.5 - i * 0.3) * s, 2.6 * s, if i % 2 == 0 then C.cream else shade(C.cream, -0.06), { mat = M.Plaster })
	end
	cone(parent, cf * CFrame.new(0, 10.3 * s, 0), 2.3 * s, 2.8 * s, C.roof, M.RoofShingles)
	part(parent, Vector3.new(1.5, 2.6, 0.3) * s, cf * CFrame.new(0, 1.4 * s, -2.42 * s), C.bark, { mat = M.WoodPlanks, solid = false })
	local hub = Instance.new("Model")
	hub.Name = "Sails"
	local center = cf * CFrame.new(0, 9 * s, -2.6 * s)
	hub.PrimaryPart = ball(hub, center, 1 * s, C.gold, { solid = false })
	for i = 0, 3 do
		local arm = center * CFrame.Angles(0, 0, i * math.pi / 2)
		part(hub, Vector3.new(0.25, 5, 0.25) * s, arm * CFrame.new(0, 2.5 * s, 0), C.bark, { solid = false, mat = M.Wood })
		part(hub, Vector3.new(1.4, 3.6, 0.12) * s, arm * CFrame.new(0.75 * s, 3 * s, 0), if i % 2 == 0 then C.blossom else C.white, { solid = false, mat = M.Fabric })
	end
	hub.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	hub:SetAttribute("Speed", 0.7)
	CollectionService:AddTag(hub, "Spin")
	hub.Parent = parent
end

-- A stone someone carved a long time ago, still faintly lit.
function props.ruin(parent, cf, s)
	local rng = rngAt(cf, 11)
	local tall = rng:NextNumber(5, 8) * s
	disc(parent, cf * CFrame.new(0, 0.8 * s, 0), 1.9 * s, 0.8 * s, C.stoneDark, { mat = M.Marble })
	post(parent, cf * CFrame.new(0, 0.8 * s, 0), 1.3 * s, tall, C.stone, { mat = M.Marble })
	for i = 1, 3 do
		disc(parent, cf * CFrame.new(0, (0.8 * s) + tall * i / 3.4, 0), 1.42 * s, 0.35 * s, C.stoneDark, { solid = false, mat = M.Marble })
		part(parent, Vector3.new(0.5, 0.9, 0.2) * s, cf * CFrame.new(0, tall * (i - 0.4) / 3.2 + 0.8 * s, -1.28 * s), C.rift, { glow = true, solid = false })
	end
	part(parent, Vector3.new(2.6, 0.8, 2.4) * s, cf * CFrame.new(0.2 * s, tall + 1 * s, 0) * CFrame.Angles(0.1, 0.3, 0.16), C.stoneDark, { mat = M.Marble, solid = false })
	leaves(parent, cf * CFrame.new(-0.7 * s, tall * 0.8, -0.8 * s), Vector3.new(1.6, 3, 1.2) * s, C.leaf)
	part(parent, Vector3.new(2.4, 1.4, 1.6) * s, cf * CFrame.new(2.6 * s, 0.5 * s, 1 * s) * CFrame.Angles(0.2, 0.7, 0.3), C.stone, { mat = M.Marble })
	leaves(parent, cf * CFrame.new(-1.6 * s, 0.4 * s, 1.1 * s), Vector3.new(2.4, 1, 2) * s, C.leafWarm)
end

-- Buildings ----------------------------------------------------------------------

-- The little house on your island. It grows with the island. Faces -Z.
function Scenery.cottage(parent: Instance, cf: CFrame, tier: number)
	local wide, deep, tall = 9 + tier, 8, 6
	part(parent, Vector3.new(wide + 1, 0.8, deep + 1), cf * CFrame.new(0, 0.4, 0), C.stone, { mat = M.Cobblestone })
	part(parent, Vector3.new(wide, tall, deep), cf * CFrame.new(0, 0.8 + tall / 2, 0), C.cream, { mat = M.Plaster })
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			part(parent, Vector3.new(0.7, tall, 0.7), cf * CFrame.new(x * wide / 2, 0.8 + tall / 2, z * deep / 2), C.bark, { mat = M.Wood, solid = false })
		end
	end
	local function roof(base: CFrame, w: number, d: number, color: Color3)
		local rise = w * 0.42
		for _, side in { -1, 1 } do
			-- A wedge slopes along its Z, so turn it to face each eave.
			part(
				parent,
				Vector3.new(d + 1.6, rise, w / 2 + 1),
				base * CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.new(0, rise / 2, -(w / 4 + 0.5)),
				color,
				{ shape = Enum.PartType.Wedge, mat = M.RoofShingles }
			)
		end
		part(parent, Vector3.new(0.7, 0.5, d + 2), base * CFrame.new(0, rise, 0), shade(color, -0.2), { mat = M.Wood, solid = false })
	end
	roof(cf * CFrame.new(0, 0.8 + tall, 0), wide, deep, C.roof)
	local front = -deep / 2
	-- Door, step, windows with boxes of flowers.
	part(parent, Vector3.new(2.6, 4, 0.3), cf * CFrame.new(0, 2.8, front - 0.1), C.bark, { mat = M.WoodPlanks, solid = false })
	part(parent, Vector3.new(0.3, 2.6, 2.6), cf * CFrame.new(0, 4.8, front - 0.06) * CFrame.Angles(0, math.pi / 2, 0), C.bark, { shape = Enum.PartType.Cylinder, mat = M.WoodPlanks, solid = false })
	ball(parent, cf * CFrame.new(0.9, 2.8, front - 0.35), 0.4, C.gold, { solid = false })
	disc(parent, cf * CFrame.new(0, 0.5, front - 1.2), 2, 0.5, C.stoneDark, { mat = M.Slate })
	for _, x in { -1, 1 } do
		local at = cf * CFrame.new(x * wide * 0.32, 4, front - 0.1)
		local pane = part(parent, Vector3.new(1.9, 2, 0.2), at, C.glow, { glow = true, solid = false, clear = 0.1 })
		light(pane, C.glow, 9, 0.8)
		part(parent, Vector3.new(0.2, 2, 0.3), at, C.white, { solid = false })
		part(parent, Vector3.new(1.9, 0.2, 0.3), at, C.white, { solid = false })
		part(parent, Vector3.new(2.4, 0.6, 0.8), at * CFrame.new(0, -1.4, -0.4), C.bark, { mat = M.Wood, solid = false })
		for i = -1, 1 do
			ball(parent, at * CFrame.new(i * 0.7, -0.9, -0.4), 0.7, PETALS[i + 2], { solid = false })
		end
	end
	-- Chimney; clients add the smoke.
	part(parent, Vector3.new(1.5, 4, 1.5), cf * CFrame.new(wide * 0.3, tall + 3.4, deep * 0.2), C.stoneDark, { mat = M.Cobblestone, solid = false })
	local smoke = part(parent, Vector3.new(1.9, 0.5, 1.9), cf * CFrame.new(wide * 0.3, tall + 5.5, deep * 0.2), C.stone, { mat = M.Cobblestone, solid = false, name = "Chimney" })
	CollectionService:AddTag(smoke, "Smoke")
	-- Ivy up one corner.
	leaves(parent, cf * CFrame.new(-wide / 2, 2.4, front), Vector3.new(1.4, 4.4, 1.4), C.leaf)
	leaves(parent, cf * CFrame.new(-wide / 2 + 0.4, 5.4, front), Vector3.new(2.2, 2.4, 1.2), C.leafWarm)
	if tier >= 2 then
		-- A round tower with a pointed hat.
		local at = cf * CFrame.new(wide / 2 + 1.6, 0, 1)
		post(parent, at, 2.7, 10.5, C.cream, { mat = M.Plaster })
		disc(parent, at * CFrame.new(0, 10.9, 0), 3.2, 0.7, C.bark, { mat = M.Wood })
		cone(parent, at * CFrame.new(0, 10.8, 0), 3.5, 5.6, rgb(92, 98, 112), M.RoofShingles)
		ball(parent, at * CFrame.new(0, 16.6, 0), 0.9, C.gold, { solid = false })
		local pane = part(parent, Vector3.new(1.5, 2.2, 0.3), at * CFrame.new(0, 7.4, -2.65), C.glow, { glow = true, solid = false })
		light(pane, C.glow, 10, 0.8)
	end
	if tier >= 3 then
		local flag = cf * CFrame.new(wide / 2 + 1.6, 17, 1)
		part(parent, Vector3.new(0.2, 4, 0.2), flag * CFrame.new(0, 2, 0), C.barkDark, { solid = false })
		part(parent, Vector3.new(0.12, 1.5, 2.6), flag * CFrame.new(0, 3.1, -1.4), C.riftHot, { solid = false, mat = M.Fabric })
		-- A balcony strung with lights.
		part(parent, Vector3.new(wide * 0.8, 0.4, 2.2), cf * CFrame.new(0, 7, front - 1), C.bark, { mat = M.WoodPlanks, solid = false })
		for i = -3, 3 do
			ball(parent, cf * CFrame.new(i * wide * 0.12, 7.6 + math.abs(i) * 0.16, front - 2), 0.45, if i % 2 == 0 then C.glow else C.riftHot, { glow = true, solid = false })
		end
	end
end

-- Little posts and rope round part of a rim.
function Scenery.fence(parent: Instance, center: CFrame, radius: number, from: number, to: number)
	local count = math.max(2, math.floor(radius * math.abs(to - from) / 6))
	local previous: Vector3? = nil
	for i = 0, count do
		local a = from + (to - from) * i / count
		local at = center * CFrame.new(math.cos(a) * radius, 0, math.sin(a) * radius)
		post(parent, at, 0.35, 2.6, C.bark, { mat = M.Wood })
		ball(parent, at * CFrame.new(0, 2.8, 0), 0.8, C.white, { solid = false })
		local tip = (at * CFrame.new(0, 2, 0)).Position
		if previous then
			for _, drop in { 0, -1 } do
				local a1, b1 = previous + Vector3.new(0, drop, 0), tip + Vector3.new(0, drop, 0)
				part(parent, Vector3.new(0.18, 0.18, (b1 - a1).Magnitude), CFrame.lookAt((a1 + b1) / 2, b1), C.stem, { solid = false, mat = M.Fabric })
			end
		end
		previous = tip
	end
end

-- A row of coloured flags between two points.
function Scenery.bunting(parent: Instance, a: Vector3, b: Vector3)
	local count = math.max(4, math.floor((b - a).Magnitude / 2.6))
	local colors = { rgb(168, 58, 50), C.gold, rgb(62, 118, 122), rgb(112, 92, 148), C.white }
	local along = CFrame.lookAt(a, b).Rotation
	local last = a
	for i = 1, count do
		local t = i / count
		local at = a:Lerp(b, t) - Vector3.new(0, math.sin(t * math.pi) * (b - a).Magnitude * 0.09, 0)
		part(parent, Vector3.new(0.12, 0.12, (at - last).Magnitude), CFrame.lookAt((at + last) / 2, at), C.white, { solid = false, shadow = false })
		if i < count then
			part(parent, Vector3.new(0.1, 1.3, 1.1), CFrame.new(at - Vector3.new(0, 0.7, 0)) * along, colors[i % #colors + 1], { solid = false, shadow = false, mat = M.Fabric })
		end
		last = at
	end
end

-- A market stall facing -Z. `index` is painted on the front.
function Scenery.stall(parent: Instance, cf: CFrame, index: number): Part
	local stripe = ({ rgb(168, 58, 50), rgb(62, 98, 138), rgb(196, 138, 60), rgb(74, 116, 82), rgb(112, 92, 148) })[index % 5 + 1]
	for _, x in { -4.4, 4.4 } do
		for _, z in { -1.6, 2.4 } do
			post(parent, cf * CFrame.new(x, 0, z), 0.3, if z < 0 then 7 else 8.4, C.bark, { mat = M.Wood })
		end
	end
	part(parent, Vector3.new(9.4, 2.6, 2), cf * CFrame.new(0, 1.3, -1.4), C.bark, { mat = M.WoodPlanks })
	local counter = part(parent, Vector3.new(10, 0.4, 2.8), cf * CFrame.new(0, 2.8, -1.5), C.stem, { mat = M.Wood, name = "Counter" })
	for i = 0, 6 do -- striped awning with a scalloped edge
		local x = -4.65 + i * 1.55
		local color = if i % 2 == 0 then stripe else C.white
		part(parent, Vector3.new(1.56, 0.3, 6.6), cf * CFrame.new(x, 7.8, 0) * CFrame.Angles(0.24, 0, 0), color, { mat = M.Fabric, solid = false })
		part(parent, Vector3.new(0.3, 1.5, 1.5), cf * CFrame.new(x, 6.9, -3.2) * CFrame.Angles(0, math.pi / 2, 0), color, { shape = Enum.PartType.Cylinder, mat = M.Fabric, solid = false })
	end
	for _, x in { -3.4, 3.4 } do
		local bulb = ball(parent, cf * CFrame.new(x, 6, -2.6), 0.8, C.glow, { glow = true, solid = false })
		light(bulb, C.glow, 10, 0.7)
	end
	-- Crates and a sack behind.
	part(parent, Vector3.new(2, 2, 2), cf * CFrame.new(-3.2, 1, 2) * CFrame.Angles(0, 0.3, 0), rgb(160, 122, 80), { mat = M.WoodPlanks })
	blob(parent, cf * CFrame.new(3.2, 1, 2.2), Vector3.new(2.4, 2.6, 2.2), rgb(196, 176, 140), { mat = M.Fabric })
	return counter
end

function Scenery.lamp(parent: Instance, cf: CFrame)
	disc(parent, cf * CFrame.new(0, 0.8, 0), 1.1, 0.8, C.stoneDark, { mat = M.Marble })
	post(parent, cf, 0.3, 9, rgb(48, 47, 50), { mat = M.Metal })
	for _, x in { -1.5, 1.5 } do
		part(parent, Vector3.new(1.6, 0.25, 0.25), cf * CFrame.new(x / 2, 8.7, 0), rgb(48, 47, 50), { solid = false, mat = M.Metal })
		local bulb = ball(parent, cf * CFrame.new(x, 8, 0), 1.4, C.glow, { glow = true, solid = false })
		light(bulb, C.glow, 20, 0.9)
	end
	blob(parent, cf * CFrame.new(0, 9.4, 0), Vector3.new(1, 1.4, 1), C.gold)
end

-- Three basins with water running over (clients add the spray).
function Scenery.fountain(parent: Instance, cf: CFrame)
	disc(parent, cf * CFrame.new(0, 1.8, 0), 8, 1.8, C.cream, { mat = M.Marble })
	disc(parent, cf * CFrame.new(0, 1.95, 0), 7.2, 0.4, C.water, { solid = false, clear = 0.2, mat = M.Glass })
	post(parent, cf * CFrame.new(0, 1.8, 0), 1.4, 3, C.cream, { mat = M.Marble })
	disc(parent, cf * CFrame.new(0, 5.2, 0), 3.9, 0.7, C.cream, { mat = M.Marble })
	disc(parent, cf * CFrame.new(0, 5.35, 0), 3.4, 0.3, C.water, { solid = false, clear = 0.2, mat = M.Glass })
	post(parent, cf * CFrame.new(0, 5.2, 0), 0.8, 2.6, C.cream, { mat = M.Marble })
	disc(parent, cf * CFrame.new(0, 8.1, 0), 2, 0.5, C.cream, { mat = M.Marble })
	local tip = ball(parent, cf * CFrame.new(0, 9.4, 0), 2.2, C.rift, { glow = true, solid = false, name = "Fountain" })
	light(tip, C.rift, 26, 1)
	CollectionService:AddTag(tip, "Fountain")
	for i = 1, 8 do
		local a = i / 8 * 2 * math.pi
		blob(parent, cf * CFrame.new(math.cos(a) * 3.8, 3.6, math.sin(a) * 3.8), Vector3.new(0.7, 3.4, 0.7), shade(C.water, 0.4), { clear = 0.35 })
	end
end

function Scenery.lighthouse(parent: Instance, cf: CFrame)
	disc(parent, cf * CFrame.new(0, 1.4, 0), 8.4, 1.4, C.stone, { mat = M.Cobblestone })
	for i = 0, 5 do
		disc(parent, cf * CFrame.new(0, 1.4 + (i + 1) * 5, 0), 6 - i * 0.44, 5, if i % 2 == 0 then C.cream else rgb(160, 62, 52), { mat = M.Plaster })
	end
	disc(parent, cf * CFrame.new(0, 32.4, 0), 5, 1, C.gold, { mat = M.Foil })
	for i = 1, 10 do
		local a = i / 10 * 2 * math.pi
		part(parent, Vector3.new(0.25, 1.8, 0.25), cf * CFrame.new(math.cos(a) * 4.6, 33.3, math.sin(a) * 4.6), C.white, { solid = false })
	end
	local lamp = part(parent, Vector3.new(5, 4.4, 4.4), cf * CFrame.new(0, 34.8, 0) * SIDE, C.glow, { shape = Enum.PartType.Cylinder, glow = true, solid = false, clear = 0.15, name = "Beacon" })
	light(lamp, C.glow, 60, 2)
	cone(parent, cf * CFrame.new(0, 37, 0), 4.4, 5.6, C.roof, M.RoofShingles)
	-- Two beams that turn.
	local beam = Instance.new("Model")
	beam.Name = "Beam"
	beam.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	beam.PrimaryPart = part(beam, Vector3.one, cf * CFrame.new(0, 34.8, 0), C.glow, { solid = false, clear = 1 })
	for _, side in { -1, 1 } do
		part(beam, Vector3.new(2.6, 2.6, 46), cf * CFrame.new(0, 34.8, side * 25), C.glow, { glow = true, solid = false, clear = 0.88 })
	end
	beam:SetAttribute("Speed", 0.35)
	beam:SetAttribute("Flat", true)
	CollectionService:AddTag(beam, "Spin")
	beam.Parent = parent
	-- Door and a round window per floor.
	part(parent, Vector3.new(3, 5, 0.6), cf * CFrame.new(0, 3.9, -5.9), C.bark, { mat = M.WoodPlanks, solid = false })
	for i = 1, 4 do
		part(
			parent,
			Vector3.new(0.5, 1.8, 1.8),
			cf * CFrame.new(0, 6 + i * 5.4, -5.8 + i * 0.44) * CFrame.Angles(0, math.pi / 2, 0),
			C.glow,
			{ shape = Enum.PartType.Cylinder, glow = true, solid = false }
		)
	end
end

function Scenery.boutique(parent: Instance, cf: CFrame)
	disc(parent, cf * CFrame.new(0, 0.8, 0), 10, 0.8, C.stem, { mat = M.WoodPlanks })
	disc(parent, cf * CFrame.new(0, 9.4, 1), 7.4, 8.6, rgb(214, 188, 176), { mat = M.Plaster })
	-- A big striped tent roof.
	for i = 0, 4 do
		disc(parent, cf * CFrame.new(0, 10.8 + i * 1.5, 1), 8.8 - i * 1.7, 1.6, if i % 2 == 0 then rgb(158, 70, 92) else C.white, { mat = M.Fabric, solid = false })
	end
	for i = 1, 18 do
		local a = i / 18 * 2 * math.pi
		ball(parent, cf * CFrame.new(math.cos(a) * 8.6, 9.2, 1 + math.sin(a) * 8.6), 1.8, if i % 2 == 0 then rgb(158, 70, 92) else C.white, { solid = false, mat = M.Fabric })
	end
	ball(parent, cf * CFrame.new(0, 18.6, 1), 1.6, C.gold, { solid = false, mat = M.Foil })
	part(parent, Vector3.new(3.4, 5.4, 0.5), cf * CFrame.new(0, 3.5, -6.4), rgb(104, 62, 74), { mat = M.WoodPlanks, solid = false })
	for _, x in { -4.4, 4.4 } do -- shop windows
		local pane = part(parent, Vector3.new(3, 3.6, 0.4), cf * CFrame.new(x, 4.2, -4.9) * CFrame.Angles(0, x * 0.13, 0), C.glow, { glow = true, solid = false, clear = 0.15 })
		light(pane, C.glow, 12, 0.8)
	end
	Scenery.board(parent, cf * CFrame.new(0, 8, -7.4), Vector3.new(8, 2, 0.4), "Velvet's Boutique", rgb(110, 60, 160), C.white)
end

function Scenery.gazebo(parent: Instance, cf: CFrame)
	disc(parent, cf * CFrame.new(0, 0.9, 0), 7, 0.9, C.stem, { mat = M.WoodPlanks })
	for i = 1, 6 do
		local a = i / 6 * 2 * math.pi
		post(parent, cf * CFrame.new(math.cos(a) * 6, 0.9, math.sin(a) * 6), 0.4, 7, C.white, { mat = M.Wood })
		leaves(parent, cf * CFrame.new(math.cos(a) * 6, 7.4, math.sin(a) * 6), Vector3.new(2.4, 1.6, 2.4), if i % 2 == 0 then C.blossom else C.leaf)
	end
	cone(parent, cf * CFrame.new(0, 7.7, 0), 7.6, 4.8, rgb(104, 112, 122), M.RoofShingles)
end

-- Rift furniture ----------------------------------------------------------------

-- A swirling ring. Clients add the spin and the particles; `colors` picks the look.
function Scenery.portal(parent: Instance, cf: CFrame, radius: number, colors: { Color3 }): Model
	local model = Instance.new("Model")
	model.Name = "Portal"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- the client spins it as one
	for i = 1, 20 do
		local a = i / 20 * 2 * math.pi
		local rune = i % 2 == 0
		part(
			model,
			Vector3.new(radius * 0.33, radius * (if rune then 0.17 else 0.26), radius * (if rune then 0.24 else 0.32)),
			cf * CFrame.new(math.cos(a) * radius, radius + math.sin(a) * radius, 0) * CFrame.Angles(0, 0, a + math.pi / 2),
			if rune then colors[(i // 2) % #colors + 1] else shade(colors[(i // 2) % #colors + 1], -0.5),
			{ glow = rune, name = "Ring", mat = M.Slate }
		)
	end
	local core = part(
		model,
		Vector3.new(0.5, radius * 1.86, radius * 1.86),
		cf * CFrame.new(0, radius, 0) * CFrame.Angles(0, math.pi / 2, 0),
		colors[1],
		{ shape = Enum.PartType.Cylinder, glow = true, solid = false, clear = 0.35, name = "Core" }
	)
	-- Rings of light inside, each a little nearer, so it looks deep from either side.
	for i = 1, 3 do
		part(
			model,
			Vector3.new(0.5 + i * 0.12, radius * (1.56 - i * 0.42), radius * (1.56 - i * 0.42)),
			cf * CFrame.new(math.cos(i * 2) * radius * 0.06, radius + math.sin(i * 2) * radius * 0.06, 0) * CFrame.Angles(0, math.pi / 2, 0),
			shade(colors[i % #colors + 1], i * 0.16),
			{ shape = Enum.PartType.Cylinder, glow = true, solid = false, clear = 0.4, name = "Ring" }
		)
	end
	light(core, colors[1], radius * 4, 1.6)
	model.PrimaryPart = core
	CollectionService:AddTag(model, "Portal")

	-- The plinth it stands in, and two crystals it leans on.
	disc(model, cf * CFrame.new(0, 0.3, 0), radius * 1.15, 0.5, C.stoneDark, { mat = M.Slate })
	disc(model, cf * CFrame.new(0, 0.42, 0), radius * 0.95, 0.5, C.stone, { mat = M.Slate, solid = false })
	for _, side in { -1, 1 } do
		local foot = cf * CFrame.new(side * radius * 1.12, 0, 0.3)
		blob(model, foot * CFrame.new(0, 0.6, 0), Vector3.new(radius * 0.5, radius * 0.5, radius * 0.6), C.stoneDark, { mat = M.Slate })
		Scenery.crystal(model, foot * CFrame.new(side * 0.6, 0.4, 0.2) * CFrame.Angles(0, 0, -side * 0.28), radius * 0.8, colors[#colors])
		Scenery.crystal(model, foot * CFrame.new(side * 0.2, 0.3, -0.8) * CFrame.Angles(-0.2, 0, -side * 0.55), radius * 0.46, colors[1])
	end
	model.Parent = parent
	return model
end

function Scenery.launchPad(parent: Instance, cf: CFrame, target: Vector3, hidden: boolean)
	if not hidden then
		disc(parent, cf * CFrame.new(0, 0.5, 0), 3.6, 0.6, C.cap)
		for i = 1, 8 do
			local a = i / 8 * 2 * math.pi
			ball(parent, cf * CFrame.new(math.cos(a) * 3.3, 0.55, math.sin(a) * 3.3), 0.6, if i % 2 == 0 then C.white else C.glow, { glow = i % 2 == 1, solid = false })
		end
	end
	local top = disc(parent, cf * CFrame.new(0, if hidden then 0.2 else 0.9, 0), 2.7, 0.5, C.gold, { glow = not hidden, solid = not hidden, clear = if hidden then 1 else 0, name = "LaunchPad" })
	top:SetAttribute("Target", target)
	top:SetAttribute("Radius", if hidden then 2.4 else 3.4)
	CollectionService:AddTag(top, "Launch")
	if not hidden then
		light(top, C.gold, 14, 1)
		-- Three chevrons pointing where you'll go.
		local flat = Vector3.new(target.X - cf.X, 0, target.Z - cf.Z)
		local aim = CFrame.lookAt(cf.Position, cf.Position + flat)
		for i = 0, 2 do
			part(parent, Vector3.new(2.2 - i * 0.5, 0.2, 0.5), aim * CFrame.new(0, 1.05, 0.9 - i * 0.9), C.white, { solid = false, glow = true })
		end
	end
end

-- Hard light, with a kerb of steel. Glitch City doesn't do rope.
local function lightBridge(parent: Instance, along: CFrame, width: number, length: number)
	local look = LOOKS.glitchcity
	part(parent, Vector3.new(width, 0.8, length + 2), along * CFrame.new(0, -0.6, -length / 2), look.tile[2], { name = "Bridge", mat = M.Metal })
	for _, side in { -1, 1 } do
		part(parent, Vector3.new(0.5, 0.9, length + 2), along * CFrame.new(side * (width / 2 + 0.3), 0, -length / 2), look.tile[1], { mat = M.Metal, solid = false })
		part(parent, Vector3.new(0.22, 0.2, length + 2), along * CFrame.new(side * (width / 2 + 0.3), 0.5, -length / 2), look.glints[if side < 0 then 1 else 2], { glow = true, solid = false })
	end
	for i = 1, math.floor(length / 5) do -- arrows along the middle
		local at = along * CFrame.new(0, -0.17, -i * 5 + 1)
		for _, side in { -1, 1 } do
			part(parent, Vector3.new(1.6, 0.06, 0.35), at * CFrame.Angles(0, side * -0.7, 0) * CFrame.new(side * 0.6, 0, 0), look.glints[2], { glow = true, solid = false, clear = 0.2 })
		end
	end
	for _, z in { 0, length } do
		for _, side in { -1, 1 } do
			local lamp = part(parent, Vector3.new(0.5, 4.6, 0.5), along * CFrame.new(side * (width / 2 + 0.3), 2, -z), look.tile[1], { mat = M.Metal, solid = false })
			part(parent, Vector3.new(0.62, 1.6, 0.62), lamp.CFrame * CFrame.new(0, 1.3, 0), look.glints[if side < 0 then 1 else 2], { glow = true, solid = false })
		end
	end
end

function Scenery.bridge(parent: Instance, a: Vector3, b: Vector3, wide: number?, world: string?)
	local width = wide or 8
	local length = (b - a).Magnitude
	local along = CFrame.lookAt(a, b)
	if world == "glitchcity" then
		lightBridge(parent, along, width, length)
		return
	end
	local look = LOOKS[world or "jungle"]
	-- The walkway is one part so nobody trips on a seam; the planks are for looks.
	part(parent, Vector3.new(width, 0.8, length + 2), along * CFrame.new(0, -0.6, -length / 2), look.beam, { name = "Bridge", mat = M.Wood })
	local planks = math.floor(length / 2.4)
	for i = 0, planks do
		part(
			parent,
			Vector3.new(width + 0.8 + i % 3 * 0.3, 0.4, 1.7),
			along * CFrame.new(i % 2 * 0.2, -0.25, -i * length / math.max(planks, 1)),
			look.planks[i % 3 + 1],
			{ solid = false, mat = M.WoodPlanks }
		)
	end
	local spans = math.max(1, math.floor(length / 9))
	for _, side in { -(width / 2 + 0.3), width / 2 + 0.3 } do
		for i = 0, spans do
			local z = -length * i / spans
			part(parent, Vector3.new(0.6, 3.6, 0.6), along * CFrame.new(side, 1, z), shade(look.beam, -0.2), { solid = false, mat = M.Wood })
			if i % 2 == 0 then
				ball(parent, along * CFrame.new(side, 3.1, z), 0.85, look.lamp, { glow = true, solid = false })
			end
			if i < spans then
				-- Rope that sags between posts.
				local next = -length * (i + 1) / spans
				local p0, p1 = along * CFrame.new(side, 2.6, z), along * CFrame.new(side, 2.6, next)
				local middle = (along * CFrame.new(side, 1.9, (z + next) / 2)).Position
				for _, pair in { { p0.Position, middle }, { middle, p1.Position } } do
					part(parent, Vector3.new(0.22, 0.22, (pair[2] - pair[1]).Magnitude), CFrame.lookAt((pair[1] + pair[2]) / 2, pair[2]), look.rope, { solid = false, mat = M.Fabric })
				end
			end
		end
	end
end

function Scenery.chest(parent: Instance, cf: CFrame, big: boolean): Model
	local s = if big then 1.5 else 1
	local body = if big then rgb(150, 84, 220) else rgb(196, 118, 72)
	local model = Instance.new("Model")
	model.Name = "Chest"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	part(model, Vector3.new(4.4, 2.2, 3) * s, cf * CFrame.new(0, 1.1 * s, 0), body, { mat = M.WoodPlanks })
	part(model, Vector3.new(4.7, 0.4, 3.3) * s, cf * CFrame.new(0, 0.2 * s, 0), C.gold, { solid = false, mat = M.Foil })
	part(model, Vector3.new(4.6, 0.35, 3.2) * s, cf * CFrame.new(0, 2.1 * s, 0), C.gold, { solid = false, mat = M.Foil })
	part(model, Vector3.new(4.4, 3, 3) * s, cf * CFrame.new(0, 2.2 * s, 0), body, { shape = Enum.PartType.Cylinder, name = "Lid", mat = M.WoodPlanks })
	for _, x in { -1.5, 1.5 } do
		part(model, Vector3.new(0.5, 3.2, 3.2) * s, cf * CFrame.new(x * s, 2.1 * s, 0), C.gold, { shape = Enum.PartType.Cylinder, solid = false, mat = M.Foil })
	end
	local lock = part(model, Vector3.new(1, 1.1, 0.5) * s, cf * CFrame.new(0, 1.9 * s, -1.7 * s), C.gold, { glow = true, solid = false })
	light(lock, C.gold, 10 * s, 1)
	model.PrimaryPart = lock
	CollectionService:AddTag(model, "Chest")
	model.Parent = parent
	return model
end

function Scenery.drum(parent: Instance, cf: CFrame, index: number): Part
	post(parent, cf, 4.4, 1.6, rgb(214, 74, 92), { mat = M.Wood })
	disc(parent, cf * CFrame.new(0, 1.9, 0), 4.6, 0.5, C.gold, { mat = M.Foil })
	disc(parent, cf * CFrame.new(0, 0.4, 0), 4.6, 0.4, C.gold, { mat = M.Foil })
	for i = 1, 8 do
		part(
			parent,
			Vector3.new(0.4, 1.1, 0.3),
			cf * CFrame.Angles(0, i / 8 * 2 * math.pi, 0) * CFrame.new(0, 0.9, -4.42) * CFrame.Angles(0, 0, if i % 2 == 0 then 0.5 else -0.5),
			C.white,
			{ solid = false }
		)
	end
	local skin = disc(parent, cf * CFrame.new(0, 2.05, 0), 4, 0.4, C.stem, { name = "Drum", mat = M.Fabric })
	skin:SetAttribute("Index", index)
	CollectionService:AddTag(skin, "Drum")
	return skin
end

return Scenery
