--!strict
-- Everything solid in the game, built from plain parts. The server builds islands and
-- rifts with it; clients use it only to preview a decoration before placing it.
-- Each prop takes the ground point it stands on (as a CFrame) and a scale.

local CollectionService = game:GetService("CollectionService")

local Scenery = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local C = {
	grass = rgb(118, 214, 104),
	grassDark = rgb(78, 176, 92),
	dirt = rgb(176, 118, 92),
	dirtDark = rgb(126, 82, 96),
	bark = rgb(150, 100, 70),
	barkDark = rgb(112, 72, 60),
	leaf = rgb(92, 196, 108),
	leafWarm = rgb(160, 222, 92),
	cap = rgb(255, 98, 124),
	stem = rgb(255, 240, 218),
	stone = rgb(158, 154, 178),
	stoneDark = rgb(112, 106, 140),
	gold = rgb(255, 204, 72),
	water = rgb(96, 206, 255),
	glow = rgb(255, 232, 140),
	rift = rgb(64, 255, 214),
	riftHot = rgb(255, 92, 206),
	white = rgb(255, 255, 255),
}
Scenery.colors = C

local PETALS = { rgb(255, 128, 170), rgb(255, 220, 96), rgb(150, 130, 255), rgb(255, 255, 255) }

export type PartOpts = { shape: Enum.PartType?, solid: boolean?, glow: boolean?, clear: number?, name: string?, shadow: boolean? }

local function part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, opts: PartOpts?): Part
	local o: PartOpts = opts or {}
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = if o.glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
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
local function blob(parent: Instance, cf: CFrame, size: Vector3, color: Color3): Part
	local p = part(parent, size, cf, color, { solid = false })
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

-- A floating islet. The top surface is at `cf`.
function Scenery.islet(parent: Instance, cf: CFrame, radius: number, kind: string?)
	local top, lip = C.grass, C.grassDark
	if kind == "temple" then
		top, lip = C.stone, C.stoneDark
	elseif kind == "stone" then
		top, lip = C.leafWarm, C.stoneDark
	elseif kind == "ridge" then
		top, lip = rgb(255, 214, 120), C.dirt
	elseif kind == "secret" then
		top, lip = rgb(166, 140, 246), rgb(110, 86, 200)
	end
	disc(parent, cf, radius, 2, top, { name = "Ground" })
	disc(parent, cf * CFrame.new(0, -1.4, 0), radius + 0.9, 1.8, lip)
	disc(parent, cf * CFrame.new(0, -3, 0), radius * 0.86, radius * 0.28, C.dirt, { shadow = false })
	disc(parent, cf * CFrame.new(0, -3 - radius * 0.24, 0), radius * 0.6, radius * 0.3, C.dirtDark, { shadow = false })
	disc(parent, cf * CFrame.new(0, -3 - radius * 0.5, 0), radius * 0.3, radius * 0.3, C.dirtDark, { shadow = false })
	Scenery.ground(parent, cf, radius, kind)
end

-- Thin painted shapes on the ground. Never solid, and too thin to trip on.
local function paint(parent: Instance, cf: CFrame, radius: number, height: number, color: Color3)
	disc(parent, cf * CFrame.new(0, height, 0), radius, height, color, { solid = false })
end

-- Breaks up a big flat top: patches of a second shade, or rings of tile at the temple.
function Scenery.ground(parent: Instance, cf: CFrame, radius: number, kind: string?)
	if kind == "temple" then
		paint(parent, cf, radius * 0.86, 0.1, C.stoneDark)
		paint(parent, cf, radius * 0.8, 0.14, C.stone)
		paint(parent, cf, radius * 0.4, 0.18, rgb(236, 190, 96))
		paint(parent, cf, radius * 0.36, 0.22, C.stoneDark)
	elseif kind == nil or kind == "hub" or kind == "grove" then
		local shades = { rgb(134, 226, 110), rgb(104, 202, 98) }
		for i = 1, 5 do
			-- The golden angle spreads them evenly without looking arranged.
			local a = i * 2.4 + radius
			local r = radius * (0.12 + (i % 3) * 0.07)
			local d = (radius - r - 1) * math.sqrt(i / 5)
			paint(parent, cf * CFrame.new(math.cos(a) * d, 0, math.sin(a) * d), r, 0.06 + i * 0.02, shades[i % 2 + 1])
		end
	end
end

-- Stepping stones between two points.
function Scenery.path(parent: Instance, from: CFrame, to: Vector3)
	local delta = to - from.Position
	local count = math.floor(delta.Magnitude / 4.2)
	for i = 1, count do
		local at = CFrame.new(from.Position + delta * (i / (count + 1))) * CFrame.new(if i % 2 == 0 then 0.7 else -0.7, 0, 0)
		paint(parent, at, 1.5 + i % 3 * 0.2, 0.24, C.stem)
	end
end

-- Props -----------------------------------------------------------------------

type Prop = (Instance, CFrame, number) -> ()
local props: { [string]: Prop } = {}
Scenery.props = props

function props.tree(parent, cf, s)
	post(parent, cf, 0.9 * s, 8 * s, C.bark)
	ball(parent, cf * CFrame.new(0, 10 * s, 0), 9 * s, C.leaf, { solid = false })
	ball(parent, cf * CFrame.new(3 * s, 8.4 * s, 1 * s), 6 * s, C.leafWarm, { solid = false })
	ball(parent, cf * CFrame.new(-2.6 * s, 8.8 * s, -1.6 * s), 6.4 * s, C.grassDark, { solid = false })
end

function props.palm(parent, cf, s)
	local at = cf
	for i = 1, 4 do
		post(parent, at, (1.15 - i * 0.12) * s, 3 * s, if i % 2 == 0 then C.bark else C.barkDark)
		at = at * CFrame.new(0, 2.8 * s, 0) * CFrame.Angles(0.1, 0, 0.05)
	end
	for i = 1, 6 do
		blob(
			parent,
			at * CFrame.Angles(0, i / 6 * 2 * math.pi, 0) * CFrame.Angles(-0.35, 0, 0) * CFrame.new(0, 0, -3.6 * s),
			Vector3.new(2 * s, 0.5 * s, 8 * s),
			if i % 2 == 0 then C.leaf else C.leafWarm
		)
	end
	ball(parent, at * CFrame.new(0.9 * s, -0.7 * s, 0), 1.4 * s, C.barkDark, { solid = false })
	ball(parent, at * CFrame.new(-0.6 * s, -0.7 * s, 0.7 * s), 1.4 * s, C.barkDark, { solid = false })
end

function props.mushroom(parent, cf, s)
	post(parent, cf, 1.3 * s, 4 * s, C.stem)
	local top = disc(parent, cf * CFrame.new(0, 5.4 * s, 0), 4.2 * s, 1.6 * s, C.cap, { name = "Boing" })
	disc(parent, cf * CFrame.new(0, 6 * s, 0), 3 * s, 0.7 * s, C.cap)
	for i = 1, 5 do
		local a = i / 5 * 2 * math.pi
		disc(parent, cf * CFrame.new(math.cos(a) * 3.5 * s, 5.5 * s, math.sin(a) * 3.5 * s), 0.55 * s, 0.2, C.white, { solid = false })
	end
	bouncy(top, 4.6 * s, 92)
end

function props.fern(parent, cf, s)
	for i = 1, 5 do
		blob(
			parent,
			cf * CFrame.Angles(0, i / 5 * 2 * math.pi, 0) * CFrame.Angles(0.7, 0, 0) * CFrame.new(0, 0.6 * s, -1.6 * s),
			Vector3.new(0.9 * s, 0.35 * s, 3.6 * s),
			if i % 2 == 0 then C.leaf else C.leafWarm
		)
	end
end

function props.flowers(parent, cf, s)
	for i = 1, 4 do
		local at = cf * CFrame.Angles(0, i * 1.9, 0) * CFrame.new(0, 0, 0.5 + i * 0.35)
		part(parent, Vector3.new(0.2, 1.4 * s, 0.2), at * CFrame.new(0, 0.7 * s, 0), C.grassDark, { solid = false })
		blob(parent, at * CFrame.new(0, 1.5 * s, 0), Vector3.new(1.3 * s, 0.6 * s, 1.3 * s), PETALS[(i - 1) % #PETALS + 1])
		ball(parent, at * CFrame.new(0, 1.75 * s, 0), 0.5 * s, C.gold, { solid = false })
	end
end

function props.rock(parent, cf, s)
	part(parent, Vector3.new(3.6, 2.6, 3) * s, cf * CFrame.new(0, 1 * s, 0) * CFrame.Angles(0.1, 0.4, 0.12), C.stone)
	part(parent, Vector3.new(2, 1.8, 2.2) * s, cf * CFrame.new(1.7 * s, 0.6 * s, 0.9 * s) * CFrame.Angles(0.2, 1.1, -0.1), C.stoneDark)
end

function props.lantern(parent, cf, s)
	post(parent, cf, 0.3 * s, 4 * s, C.barkDark)
	local bulb = ball(parent, cf * CFrame.new(0, 4.8 * s, 0), 1.8 * s, C.glow, { glow = true, solid = false })
	light(bulb, C.glow, 16 * s, 1.2)
end

-- The hollow log that hides the way up. Fireflies are the only hint.
function props.log(parent, cf, s)
	for i = 0, 7 do
		local a = i / 8 * 2 * math.pi
		if i ~= 6 then
			part(parent, Vector3.new(2.7, 6.5, 0.9) * s, cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 3.2 * s, -3.4 * s), if i % 2 == 0 then C.bark else C.barkDark)
		end
	end
	disc(parent, cf * CFrame.new(0, 0.15, 0), 2.6 * s, 0.3, rgb(86, 60, 130), { solid = false })
	for i = 1, 3 do
		ball(parent, cf * CFrame.new(math.cos(i * 2.1) * 2 * s, (5.5 + i) * s, math.sin(i * 2.1) * 2 * s), 0.35, C.glow, { glow = true, solid = false })
	end
end

function props.bench(parent, cf, s)
	part(parent, Vector3.new(6, 2, 2) * s, cf * CFrame.new(0, 1.4 * s, 0), C.bark, { shape = Enum.PartType.Cylinder })
	for _, x in { -2, 2 } do
		part(parent, Vector3.new(0.8, 1, 1.8) * s, cf * CFrame.new(x * s, 0.4 * s, 0), C.barkDark)
	end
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
	post(parent, cf, 0.8 * s, 3.2 * s, C.stoneDark)
end

function props.beam(parent, cf, s)
	part(parent, Vector3.new(1.6, 1, 9.5) * s, cf * CFrame.new(0, 3.5 * s, 0), C.water)
	for _, z in { -4, 4 } do
		part(parent, Vector3.new(1.4, 3, 1) * s, cf * CFrame.new(0, 1.5 * s, z * s), C.stoneDark)
	end
end

function props.arch(parent, cf, s)
	for _, x in { -4, 4 } do
		post(parent, cf * CFrame.new(x * s, 0, 0), 0.7 * s, 8 * s, C.cap)
	end
	part(parent, Vector3.new(10, 2, 1.4) * s, cf * CFrame.new(0, 8.6 * s, 0), C.gold)
	for i = -2, 2 do
		part(parent, Vector3.new(0.9, 0.9, 1.6) * s, cf * CFrame.new(i * 2 * s, (8.6 + (i % 2) * 0.5) * s, 0), C.white, { solid = false })
	end
end

function props.pond(parent, cf, s)
	disc(parent, cf * CFrame.new(0, 0.5 * s, 0), 5 * s, 0.9 * s, C.stone)
	disc(parent, cf * CFrame.new(0, 0.62 * s, 0), 4.2 * s, 0.3, C.water, { solid = false, clear = 0.2 })
	blob(parent, cf * CFrame.new(1.6 * s, 0.75 * s, 0.8 * s), Vector3.new(2, 0.2, 1.7) * s, C.leaf)
	blob(parent, cf * CFrame.new(-1.4 * s, 0.75 * s, -1.2 * s), Vector3.new(1.6, 0.2, 1.5) * s, C.leafWarm)
end

function props.nest(parent, cf, s)
	for i = 1, 9 do
		local a = i / 9 * 2 * math.pi
		part(parent, Vector3.new(3, 0.9, 1.1) * s, cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.5 * s, -3.4 * s) * CFrame.Angles(0.2, 0.2, 0), if i % 2 == 0 then C.bark else C.gold)
	end
	disc(parent, cf * CFrame.new(0, 0.3 * s, 0), 3.2 * s, 0.4, rgb(255, 226, 170), { solid = false })
end

function props.trophy(parent, cf, s)
	part(parent, Vector3.new(4, 1.6, 4) * s, cf * CFrame.new(0, 0.8 * s, 0), C.stoneDark)
	post(parent, cf * CFrame.new(0, 1.6 * s, 0), 0.6 * s, 2 * s, C.gold)
	ball(parent, cf * CFrame.new(0, 5 * s, 0), 3.4 * s, C.gold)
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

-- Rift furniture ----------------------------------------------------------------

-- A swirling ring. Clients add the spin and the particles; `colors` picks the look.
function Scenery.portal(parent: Instance, cf: CFrame, radius: number, colors: { Color3 }): Model
	local model = Instance.new("Model")
	model.Name = "Portal"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- the client spins it as one
	for i = 1, 16 do
		local a = i / 16 * 2 * math.pi
		part(
			model,
			Vector3.new(radius * 0.46, radius * 0.22, radius * 0.3),
			cf * CFrame.new(math.cos(a) * radius, radius + math.sin(a) * radius, 0) * CFrame.Angles(0, 0, a + math.pi / 2),
			colors[i % #colors + 1],
			{ glow = i % 2 == 0, name = "Ring" }
		)
	end
	local core = part(
		model,
		Vector3.new(0.5, radius * 1.86, radius * 1.86),
		cf * CFrame.new(0, radius, 0) * CFrame.Angles(0, math.pi / 2, 0),
		colors[1],
		{ shape = Enum.PartType.Cylinder, glow = true, solid = false, clear = 0.35, name = "Core" }
	)
	light(core, colors[1], radius * 4, 1.5)
	model.PrimaryPart = core
	CollectionService:AddTag(model, "Portal")
	model.Parent = parent
	return model
end

function Scenery.launchPad(parent: Instance, cf: CFrame, target: Vector3, hidden: boolean)
	if not hidden then
		disc(parent, cf * CFrame.new(0, 0.5, 0), 3.6, 0.6, C.cap)
	end
	local top = disc(parent, cf * CFrame.new(0, if hidden then 0.2 else 0.9, 0), 2.7, 0.5, C.gold, { glow = not hidden, solid = not hidden, clear = if hidden then 1 else 0, name = "LaunchPad" })
	top:SetAttribute("Target", target)
	top:SetAttribute("Radius", if hidden then 2.4 else 3.4)
	CollectionService:AddTag(top, "Launch")
	if not hidden then
		-- Three chevrons pointing where you'll go.
		local flat = Vector3.new(target.X - cf.X, 0, target.Z - cf.Z)
		local aim = CFrame.lookAt(cf.Position, cf.Position + flat)
		for i = 0, 2 do
			part(parent, Vector3.new(2.2 - i * 0.5, 0.2, 0.5), aim * CFrame.new(0, 1.05, 0.9 - i * 0.9), C.white, { solid = false, glow = true })
		end
	end
end

function Scenery.bridge(parent: Instance, a: Vector3, b: Vector3)
	local length = (b - a).Magnitude
	local along = CFrame.lookAt(a, b)
	-- The walkway is one part so nobody trips on a seam; the planks are for looks.
	part(parent, Vector3.new(8, 0.8, length + 2), along * CFrame.new(0, -0.6, -length / 2), C.bark, { name = "Bridge" })
	local planks = math.floor(length / 3)
	for i = 0, planks do
		part(parent, Vector3.new(8.8, 0.4, 1.3), along * CFrame.new(0, -0.25, -i * length / math.max(planks, 1)), if i % 2 == 0 then rgb(214, 160, 104) else rgb(190, 134, 88), { solid = false })
	end
	for _, side in { -4.3, 4.3 } do
		part(parent, Vector3.new(0.35, 0.35, length), along * CFrame.new(side, 2.4, -length / 2), C.leaf, { solid = false })
		for _, z in { 0, length } do
			part(parent, Vector3.new(0.7, 3.4, 0.7), along * CFrame.new(side, 0.9, -z), C.barkDark, { solid = false })
		end
	end
end

function Scenery.chest(parent: Instance, cf: CFrame, big: boolean): Model
	local s = if big then 1.5 else 1
	local body = if big then rgb(150, 84, 220) else rgb(196, 118, 72)
	local model = Instance.new("Model")
	model.Name = "Chest"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	part(model, Vector3.new(4.4, 2.2, 3) * s, cf * CFrame.new(0, 1.1 * s, 0), body)
	part(model, Vector3.new(4.4, 3, 3) * s, cf * CFrame.new(0, 2.2 * s, 0), body, { shape = Enum.PartType.Cylinder, name = "Lid" })
	for _, x in { -1.5, 1.5 } do
		part(model, Vector3.new(0.5, 3.2, 3.2) * s, cf * CFrame.new(x * s, 2.1 * s, 0), C.gold, { shape = Enum.PartType.Cylinder, solid = false })
	end
	local lock = part(model, Vector3.new(1, 1.1, 0.5) * s, cf * CFrame.new(0, 1.9 * s, -1.7 * s), C.gold, { glow = true, solid = false })
	model.PrimaryPart = lock
	CollectionService:AddTag(model, "Chest")
	model.Parent = parent
	return model
end

function Scenery.drum(parent: Instance, cf: CFrame, index: number): Part
	post(parent, cf, 4.4, 1.6, rgb(214, 74, 92))
	disc(parent, cf * CFrame.new(0, 1.9, 0), 4.6, 0.5, C.gold)
	local skin = disc(parent, cf * CFrame.new(0, 2.05, 0), 4, 0.4, C.stem, { name = "Drum" })
	skin:SetAttribute("Index", index)
	CollectionService:AddTag(skin, "Drum")
	return skin
end

return Scenery
