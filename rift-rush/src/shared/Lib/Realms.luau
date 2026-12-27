--!strict
-- What each rift world is made of. The jungle's things live in Scenery; the other worlds
-- have their own version of every prop a rift plan can ask for, under the same names, so
-- one planner (MapLayout) can lay out any of them.

local CollectionService = game:GetService("CollectionService")

local Scenery = require(script.Parent.Scenery)
local Worlds = require(script.Parent.Parent.Config.Worlds)

local Realms = {}

local M = Enum.Material
local part, disc, post, ball, blob, light, shade, flora = Scenery.part, Scenery.disc, Scenery.post, Scenery.ball, Scenery.blob, Scenery.light, Scenery.shade, Scenery.flora
local C = Scenery.colors

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

type Prop = (Instance, CFrame, number) -> ()
export type Realm = { props: { [string]: Prop }, gate: { Color3 } }

local function rngAt(cf: CFrame, salt: number): Random
	local p = cf.Position
	return Random.new(math.floor(math.abs(p.X * 13.7 + p.Z * 7.3 + p.Y * 3.1)) + salt)
end

-- Flat ground with a trick to it. Clients do the pushing (World/Movement).
local function tricky(p: BasePart, tag: string, radius: number)
	p:SetAttribute("Radius", radius)
	CollectionService:AddTag(p, tag)
end

-- Bounce Jungle -------------------------------------------------------------------------

local jungle: { [string]: Prop } = table.clone(Scenery.props)
jungle.special = function(parent, cf, s)
	Scenery.props.pond(parent, cf, s)
end

-- Frostfall -----------------------------------------------------------------------------

local SNOW, ICE, DEEP = rgb(240, 245, 252), rgb(158, 214, 240), rgb(92, 156, 208)
local AURORA = { rgb(96, 240, 206), rgb(150, 150, 255), rgb(120, 214, 255) }

local function cap(parent: Instance, cf: CFrame, size: Vector3)
	blob(parent, cf, size, SNOW, { mat = M.Snow })
end

local frost: { [string]: Prop } = {}

-- A pillow of packed snow on a pillar of ice. Extremely bouncy.
function frost.mushroom(parent, cf, s)
	post(parent, cf, 1.5 * s, 3.8 * s, ICE, { mat = M.Ice })
	blob(parent, cf * CFrame.new(0, 0.3 * s, 0), Vector3.new(5, 1.8, 5) * s, SNOW, { mat = M.Snow })
	local top = disc(parent, cf * CFrame.new(0, 5.4 * s, 0), 4.2 * s, 1.5 * s, SNOW, { name = "Boing", clear = 1, shadow = false })
	blob(parent, cf * CFrame.new(0, 4.5 * s, 0), Vector3.new(9.2, 3, 9.2) * s, SNOW, { mat = M.Snow })
	disc(parent, cf * CFrame.new(0, 4.4 * s, 0), 4.5 * s, 0.5 * s, rgb(86, 190, 240), { solid = false, glow = true })
	for i = 1, 6 do -- icicles round the edge
		local a = i / 6 * 2 * math.pi
		part(parent, Vector3.new(0.5, 1.2 + i % 3 * 0.5, 0.5) * s, cf * CFrame.new(math.cos(a) * 3.7 * s, 3.2 * s, math.sin(a) * 3.7 * s), ICE, { solid = false, mat = M.Glass, clear = 0.15 })
	end
	top:SetAttribute("Radius", 4.6 * s)
	top:SetAttribute("Power", 96)
	CollectionService:AddTag(top, "Bouncy")
end

function frost.tree(parent, cf, s)
	flora(parent, cf, "snowpine", s * rngAt(cf, 4):NextNumber(0.42, 0.62))
	cap(parent, cf, Vector3.new(6, 1.3, 6) * s)
end

-- A bare tree that grew lights instead of leaves.
function frost.palm(parent, cf, s)
	flora(parent, cf, "frostbloom", s * 0.85)
	local heart = part(parent, Vector3.one, cf * CFrame.new(0, 8.6 * s, 0), AURORA[1], { solid = false, clear = 1, name = "Petals" })
	heart:SetAttribute("Radius", 5 * s)
	heart:SetAttribute("Color", AURORA[rngAt(cf, 6):NextInteger(1, 3)])
	CollectionService:AddTag(heart, "Petals")
end

function frost.fern(parent, cf, s)
	local rng = rngAt(cf, 8)
	if rng:NextNumber() < 0.5 then
		flora(parent, cf, "snowpine", s * 0.13, true)
	else
		cap(parent, cf * CFrame.new(0, 0.1, 0), Vector3.new(4.4, 1.5, 3.6) * s)
		cap(parent, cf * CFrame.new(1.4 * s, 0, 0.9 * s), Vector3.new(2.6, 1, 2.4) * s)
	end
end

-- Frost flowers: every petal is a sliver of ice.
function frost.flowers(parent, cf, s)
	local rng = rngAt(cf, 9)
	for i = 1, 3 do
		local at = cf * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(0, 0, 1.1 * s)
		local tall = rng:NextNumber(0.9, 1.6) * s
		part(parent, Vector3.new(0.14, tall, 0.14), at * CFrame.new(0, tall / 2, 0), DEEP, { solid = false })
		for k = 0, 2 do
			part(
				parent,
				Vector3.new(1.3, 0.12, 0.42) * s,
				at * CFrame.new(0, tall, 0) * CFrame.Angles(0.35, k * math.pi / 3, 0.1),
				AURORA[(i + k) % 3 + 1],
				{ solid = false, mat = M.Glass, clear = 0.1 }
			)
		end
		ball(parent, at * CFrame.new(0, tall + 0.1, 0), 0.4 * s, C.white, { glow = true, solid = false })
	end
end

function frost.rock(parent, cf, s)
	flora(parent, cf * CFrame.new(0, -0.3, 0), `rock{rngAt(cf, 2):NextInteger(1, 3)}`, s * 0.8)
	cap(parent, cf * CFrame.new(0, 2.8 * s, 0), Vector3.new(4.4, 1.6, 3.8) * s)
	cap(parent, cf, Vector3.new(7, 1.2, 6.4) * s)
end

-- A pillar the Keepers carved, caught in a block of clear ice.
function frost.ruin(parent, cf, s)
	Scenery.props.ruin(parent, cf, s * 0.8)
	part(parent, Vector3.new(4.6, 7.4, 4.4) * s, cf * CFrame.new(0, 3.4 * s, 0) * CFrame.Angles(0.04, 0.5, 0.06), ICE, { mat = M.Glass, clear = 0.55 })
	cap(parent, cf * CFrame.new(0, 7.1 * s, 0), Vector3.new(5.6, 1.5, 5.4) * s)
	cap(parent, cf, Vector3.new(8, 1.4, 7.6) * s)
end

function frost.crystals(parent, cf, s)
	local rng = rngAt(cf, 3)
	Scenery.crystals(parent, cf, rng:NextNumber(7, 9.5) * s, AURORA[rng:NextInteger(1, 3)])
	cap(parent, cf * CFrame.new(0, 0.1, 0), Vector3.new(5.4, 1.4, 5) * s)
end

-- Somebody's been busy. It has your posture.
function frost.blossom(parent, cf, s)
	local rng = rngAt(cf, 12)
	ball(parent, cf * CFrame.new(0, 1.5 * s, 0), 3.8 * s, SNOW, { mat = M.Snow })
	ball(parent, cf * CFrame.new(0, 4 * s, 0), 2.8 * s, SNOW, { mat = M.Snow })
	ball(parent, cf * CFrame.new(0, 5.9 * s, 0), 2 * s, SNOW, { mat = M.Snow, solid = false })
	for _, x in { -0.36, 0.36 } do
		ball(parent, cf * CFrame.new(x * s, 6.2 * s, -0.9 * s), 0.28 * s, rgb(40, 38, 50), { solid = false })
		part(parent, Vector3.new(0.2, 2.8, 0.2) * s, cf * CFrame.new(x * 6 * s, 4.6 * s, 0) * CFrame.Angles(0, 0, -x * 2.8), C.barkDark, { solid = false, mat = M.Wood })
	end
	blob(parent, cf * CFrame.new(0, 5.9 * s, -1.2 * s), Vector3.new(0.3, 0.3, 1.1) * s, rgb(240, 134, 58))
	disc(parent, cf * CFrame.new(0, 5.2 * s, 0), 1.2 * s, 0.45 * s, if rng:NextNumber() < 0.5 then rgb(214, 70, 86) else rgb(70, 160, 220), { solid = false, mat = M.Fabric })
	disc(parent, cf * CFrame.new(0, 6.9 * s, 0), 1.3 * s, 0.2 * s, rgb(60, 56, 72), { solid = false, mat = M.Fabric })
	disc(parent, cf * CFrame.new(0, 7.9 * s, 0), 0.85 * s, 1.1 * s, rgb(60, 56, 72), { solid = false, mat = M.Fabric })
end

function frost.lantern(parent, cf, s)
	post(parent, cf, 0.3 * s, 4.6 * s, DEEP, { mat = M.Ice })
	local cube = part(parent, Vector3.one * 1.7 * s, cf * CFrame.new(0, 5.4 * s, 0) * CFrame.Angles(0.6, 0.4, 0.6), AURORA[1], { glow = true, solid = false, clear = 0.1 })
	cap(parent, cf, Vector3.new(3, 1, 3) * s)
	light(cube, AURORA[1], 18 * s, 1.3)
end

-- An igloo with its roof off. Something inside is humming.
function frost.log(parent, cf, s)
	for i = 0, 8 do
		if i ~= 7 then
			for row = 0, 1 do
				part(
					parent,
					Vector3.new(2.5 - row * 0.3, 2.4, 1) * s,
					cf * CFrame.Angles(0, (i + row * 0.5) / 9 * 2 * math.pi, 0) * CFrame.new(0, (1.2 + row * 2.3) * s, (-3.5 + row * 0.4) * s) * CFrame.Angles(-0.12 * row, 0, 0),
					if (i + row) % 2 == 0 then SNOW else rgb(212, 230, 246),
					{ mat = M.Snow }
				)
			end
		end
	end
	disc(parent, cf * CFrame.new(0, 0.15, 0), 2.6 * s, 0.3, rgb(30, 60, 96), { solid = false })
	for i = 1, 3 do
		ball(parent, cf * CFrame.new(math.cos(i * 2.1) * 2 * s, (5 + i) * s, math.sin(i * 2.1) * 2 * s), 0.35, AURORA[i], { glow = true, solid = false })
	end
end

-- A frozen pond. You go faster on it, and stopping is a suggestion.
function frost.special(parent, cf, s)
	local ice = disc(parent, cf * CFrame.new(0, 0.2, 0), 6.4 * s, 0.4, rgb(176, 224, 244), { mat = M.Ice, solid = false, name = "Ice" })
	ice.Reflectance = 0.25
	disc(parent, cf * CFrame.new(0, 0.24, 0), 4.6 * s, 0.4, rgb(140, 204, 236), { mat = M.Glacier, solid = false })
	for i = 1, 3 do -- skate marks
		part(parent, Vector3.new(0.12, 0.06, 7 - i), cf * CFrame.new(0, 0.27, 0) * CFrame.Angles(0, i * 1.1, 0) * CFrame.new(i - 2, 0, 0), C.white, { solid = false })
	end
	for i = 1, 9 do
		local a = i / 9 * 2 * math.pi
		cap(parent, cf * CFrame.new(math.cos(a) * 6.6 * s, 0, math.sin(a) * 6.6 * s), Vector3.new(4.4, 1 + i % 3 * 0.3, 2.6) * s)
	end
	tricky(ice, "Ice", 6.4 * s)
end

-- Glitch City ---------------------------------------------------------------------------

local NIGHT, STEEL, GLASS = rgb(34, 30, 62), rgb(70, 68, 108), rgb(52, 50, 92)
local NEON = { rgb(255, 78, 196), rgb(64, 224, 255), rgb(168, 110, 255), rgb(140, 255, 120), rgb(255, 208, 72) }
local SIGNS = {
	"BLORP COLA",
	"ERROR 404\nROAD NOT FOUND",
	"HAVE YOU TRIED\nTURNING IT OFF?",
	"NOODLES\n(PROBABLY)",
	"NOW LOADING:\nTUESDAY",
	"FREE Wi-Fi\n(very far away)",
	"LOST: SMALL ROUND\nDARK FELLOW. SAY HI",
	"PLEASE DO NOT\nFEED THE TOASTERS",
}

local city: { [string]: Prop } = {}

-- A trampoline somebody left plugged in.
function city.mushroom(parent, cf, s)
	post(parent, cf, 2.4 * s, 1.6 * s, NIGHT, { mat = M.Metal })
	post(parent, cf * CFrame.new(0, 1.6 * s, 0), 1.6 * s, 2.4 * s, STEEL, { mat = M.Metal })
	local color = NEON[rngAt(cf, 4):NextInteger(1, 2)]
	local top = disc(parent, cf * CFrame.new(0, 5 * s, 0), 4.3 * s, 0.9 * s, NIGHT, { name = "Boing", mat = M.Metal })
	disc(parent, cf * CFrame.new(0, 4.8 * s, 0), 4.7 * s, 0.4 * s, color, { solid = false, glow = true })
	disc(parent, cf * CFrame.new(0, 5.06 * s, 0), 3.3 * s, 0.2 * s, color, { solid = false, glow = true, clear = 0.35 })
	disc(parent, cf * CFrame.new(0, 5.12 * s, 0), 2.6 * s, 0.2 * s, NIGHT, { solid = false })
	local core = disc(parent, cf * CFrame.new(0, 5.18 * s, 0), 1.2 * s, 0.2 * s, color, { solid = false, glow = true })
	light(core, color, 16 * s, 1)
	top:SetAttribute("Radius", 4.7 * s)
	top:SetAttribute("Power", 98)
	CollectionService:AddTag(top, "Bouncy")
end

-- A tower block. Someone's always up.
function city.tree(parent, cf, s)
	local rng = rngAt(cf, 5)
	local wide, tall = rng:NextNumber(4.6, 6.4) * s, rng:NextNumber(13, 25) * s
	local color = NEON[rng:NextInteger(1, #NEON)]
	part(parent, Vector3.new(wide, tall, wide), cf * CFrame.new(0, tall / 2, 0), NIGHT, { mat = M.Concrete })
	part(parent, Vector3.new(wide + 0.7, 0.8, wide + 0.7), cf * CFrame.new(0, 0.4, 0), STEEL, { mat = M.Metal, solid = false })
	local floors = math.floor(tall / 3.4)
	for i = 1, floors - 1 do -- a band of windows on most floors
		if rng:NextNumber() < 0.75 then
			local lit = if rng:NextNumber() < 0.6 then rgb(255, 224, 158) else NEON[rng:NextInteger(1, 3)]
			part(parent, Vector3.new(wide * 0.8, 0.9 * s, wide + 0.12), cf * CFrame.new(0, i * 3.4, 0), lit, { solid = false, glow = true, clear = 0.15 })
			part(parent, Vector3.new(wide + 0.12, 0.9 * s, wide * 0.8), cf * CFrame.new(0, i * 3.4, 0), lit, { solid = false, glow = true, clear = 0.15 })
		end
	end
	part(parent, Vector3.new(wide + 0.5, 0.35, wide + 0.5), cf * CFrame.new(0, tall, 0), color, { solid = false, glow = true })
	part(parent, Vector3.new(wide * 0.5, 1.6, wide * 0.5), cf * CFrame.new(wide * 0.1, tall + 0.9, 0), STEEL, { mat = M.Metal, solid = false })
	part(parent, Vector3.new(0.2, 4.5, 0.2) * s, cf * CFrame.new(-wide * 0.3, tall + 2.2 * s, 0), STEEL, { solid = false })
	ball(parent, cf * CFrame.new(-wide * 0.3, tall + 4.6 * s, 0), 0.6, rgb(255, 70, 90), { solid = false, glow = true })
end

function city.palm(parent, cf, s)
	local at = cf
	for i = 1, 4 do
		part(parent, Vector3.new(1.2 - i * 0.12, 2.8, 1.2 - i * 0.12) * s, at * CFrame.new(0, 1.4 * s, 0), NIGHT, { mat = M.Metal, solid = i < 3 })
		part(parent, Vector3.new(1.4 - i * 0.12, 0.25, 1.4 - i * 0.12) * s, at * CFrame.new(0, 2.7 * s, 0), NEON[2], { solid = false, glow = true })
		at = at * CFrame.new(0, 2.7 * s, 0) * CFrame.Angles(0.06, 0, 0.05)
	end
	for i = 1, 6 do -- fronds of light, bent once each
		local frond = at * CFrame.Angles(0, i / 6 * 2 * math.pi, 0)
		part(parent, Vector3.new(1.1, 0.16, 3.2) * s, frond * CFrame.new(0, 0.4 * s, -1.6 * s) * CFrame.Angles(0.22, 0, 0), NEON[1], { solid = false, glow = true, clear = 0.15 })
		part(parent, Vector3.new(0.8, 0.16, 2.8) * s, frond * CFrame.new(0, 0.15 * s, -4.2 * s) * CFrame.Angles(-0.5, 0, 0), NEON[3], { solid = false, glow = true, clear = 0.3 })
	end
	light(ball(parent, at, 1 * s, NEON[5], { solid = false, glow = true }), NEON[1], 16 * s, 0.9)
end

-- Shrubbery at the lowest setting.
function city.fern(parent, cf, s)
	local rng = rngAt(cf, 8)
	for i = 1, 4 do
		local size = rng:NextNumber(0.8, 1.7) * s
		part(
			parent,
			Vector3.one * size,
			cf * CFrame.new(rng:NextNumber(-1.1, 1.1) * s, size / 2 + (i // 3) * 0.9 * s, rng:NextNumber(-1.1, 1.1) * s) * CFrame.Angles(0, rng:NextInteger(0, 3) * 0.4, 0),
			if i % 2 == 0 then rgb(60, 190, 130) else rgb(44, 140, 118),
			{ solid = false, glow = i == 4 }
		)
	end
end

function city.flowers(parent, cf, s)
	local rng = rngAt(cf, 9)
	for i = 1, 3 do
		local tall = rng:NextNumber(1, 1.9) * s
		local at = cf * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(0, 0, 1 * s)
		local color = NEON[rng:NextInteger(1, #NEON)]
		part(parent, Vector3.new(0.22, tall, 0.22), at * CFrame.new(0, tall / 2, 0), rgb(60, 190, 130), { solid = false })
		part(parent, Vector3.new(1.3, 0.4, 0.4) * s, at * CFrame.new(0, tall, 0), color, { solid = false, glow = true })
		part(parent, Vector3.new(0.4, 0.4, 1.3) * s, at * CFrame.new(0, tall, 0), color, { solid = false, glow = true })
		part(parent, Vector3.one * 0.46 * s, at * CFrame.new(0, tall + 0.06, 0), C.white, { solid = false, glow = true })
	end
end

-- Whatever these compute, they've been at it for years.
function city.rock(parent, cf, s)
	local rng = rngAt(cf, 2)
	for i = 0, rng:NextInteger(1, 2) do
		local at = cf * CFrame.new(i * 2.1 * s - 1.4 * s, 0, i % 2 * 0.5) * CFrame.Angles(0, rng:NextNumber(-0.2, 0.2), 0)
		local tall = rng:NextNumber(3, 5.6) * s
		part(parent, Vector3.new(2, tall, 2.2) * s * Vector3.new(1, 1 / s, 1), at * CFrame.new(0, tall / 2, 0), GLASS, { mat = M.Metal })
		for k = 1, 3 do
			part(parent, Vector3.new(1.5 * s, 0.18, 2.3 * s), at * CFrame.new(0, tall * k / 4, 0), NEON[rng:NextInteger(1, #NEON)], { solid = false, glow = true })
		end
	end
end

function city.ruin(parent, cf, s)
	local rng = rngAt(cf, 11)
	local color = NEON[rng:NextInteger(1, 3)]
	for _, x in { -2.6, 2.6 } do
		post(parent, cf * CFrame.new(x * s, 0, 0), 0.3 * s, 5 * s, STEEL, { mat = M.Metal })
	end
	local at = cf * CFrame.new(0, 7 * s, 0)
	part(parent, Vector3.new(9.4, 5, 0.6) * s, at, color, { solid = false, glow = true })
	local text = SIGNS[rng:NextInteger(1, #SIGNS)]
	Scenery.board(parent, at * CFrame.new(0, 0, -0.34 * s), Vector3.new(8.8 * s, 4.4 * s, 0.3), text, NIGHT, color)
	Scenery.board(parent, at * CFrame.new(0, 0, 0.34 * s) * CFrame.Angles(0, math.pi, 0), Vector3.new(8.8 * s, 4.4 * s, 0.3), text, NIGHT, color)
end

-- A cube of pure save data, turning over slowly.
function city.crystals(parent, cf, s)
	local color = NEON[rngAt(cf, 3):NextInteger(1, 4)]
	disc(parent, cf * CFrame.new(0, 0.7 * s, 0), 2 * s, 0.7 * s, NIGHT, { mat = M.Metal })
	disc(parent, cf * CFrame.new(0, 0.78 * s, 0), 1.6 * s, 0.2 * s, color, { solid = false, glow = true })
	local cube = Instance.new("Model")
	cube.Name = "Data"
	cube.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local at = cf * CFrame.new(0, 4.6 * s, 0)
	cube.PrimaryPart = part(cube, Vector3.one * 0.4, at, color, { solid = false, clear = 1 })
	part(cube, Vector3.one * 2.4 * s, at * CFrame.Angles(0.6, 0, 0.6), color, { solid = false, glow = true, clear = 0.1 })
	part(cube, Vector3.one * 3.4 * s, at * CFrame.Angles(0.6, 0, 0.6), shade(color, 0.4), { solid = false, clear = 0.65, mat = M.Glass })
	for i = 1, 4 do
		part(cube, Vector3.one * 0.5 * s, at * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(3 * s, math.sin(i * 2) * s, 0), color, { solid = false, glow = true })
	end
	cube:SetAttribute("Speed", 0.6)
	cube:SetAttribute("Flat", true)
	CollectionService:AddTag(cube, "Spin")
	cube.Parent = parent
	light(cube.PrimaryPart :: BasePart, color, 20 * s, 1.2)
end

-- Cherry blossom, eight bits deep.
function city.blossom(parent, cf, s)
	local rng = rngAt(cf, 12)
	part(parent, Vector3.new(1.2, 4.4, 1.2) * s, cf * CFrame.new(0, 2.2 * s, 0), rgb(92, 66, 96))
	part(parent, Vector3.new(1.1, 2.6, 1.1) * s, cf * CFrame.new(0.8 * s, 5.2 * s, 0), rgb(92, 66, 96), { solid = false })
	for i = 1, 11 do
		local size = rng:NextInteger(3, 6) * 0.6 * s
		part(
			parent,
			Vector3.one * size,
			cf * CFrame.new(math.round(rng:NextNumber(-2.6, 3.4)) * 1.1 * s, (6.4 + rng:NextInteger(0, 3) * 1.1) * s, math.round(rng:NextNumber(-2.6, 2.6)) * 1.1 * s),
			({ rgb(255, 150, 214), rgb(255, 184, 228), rgb(232, 116, 196) })[i % 3 + 1],
			{ solid = false, shadow = i < 5, mat = M.SmoothPlastic }
		)
	end
	local heart = part(parent, Vector3.one, cf * CFrame.new(0, 7.5 * s, 0), NEON[1], { solid = false, clear = 1, name = "Petals" })
	heart:SetAttribute("Radius", 5 * s)
	heart:SetAttribute("Color", NEON[1])
	CollectionService:AddTag(heart, "Petals")
end

function city.lantern(parent, cf, s)
	local color = NEON[rngAt(cf, 7):NextInteger(1, 3)]
	post(parent, cf, 0.28 * s, 6 * s, STEEL, { mat = M.Metal })
	part(parent, Vector3.new(0.3, 0.3, 2.6) * s, cf * CFrame.new(0, 6 * s, -1.1 * s), STEEL, { mat = M.Metal, solid = false })
	local tube = part(parent, Vector3.new(0.5, 0.35, 1.9) * s, cf * CFrame.new(0, 5.7 * s, -1.5 * s), color, { glow = true, solid = false })
	light(tube, color, 20 * s, 1.4)
end

-- The last phone box in the city. Somebody has to answer it.
function city.log(parent, cf, s)
	for i = 0, 3 do
		local corner = cf * CFrame.Angles(0, i * math.pi / 2, 0)
		part(parent, Vector3.new(0.7, 9, 0.7) * s, corner * CFrame.new(3 * s, 4.5 * s, 3 * s), rgb(214, 48, 92), { mat = M.Metal })
		if i ~= 0 then
			part(parent, Vector3.new(5.4, 7.6, 0.2) * s, corner * CFrame.new(0, 4.4 * s, 3 * s), rgb(150, 220, 255), { mat = M.Glass, clear = 0.6 })
		end
		part(parent, Vector3.new(6.7, 1, 0.8) * s, corner * CFrame.new(0, 9.2 * s, 3 * s), rgb(214, 48, 92), { mat = M.Metal, solid = false })
		part(parent, Vector3.new(4.4, 0.6, 0.12) * s, corner * CFrame.new(0, 9.2 * s, 3.46 * s), C.glow, { glow = true, solid = false })
	end
	disc(parent, cf * CFrame.new(0, 0.15, 0), 2.6 * s, 0.3, NEON[2], { solid = false, glow = true, clear = 0.4 })
end

-- An arrow you can stand on, briefly. It throws you the way you were already going.
function city.special(parent, cf, s)
	disc(parent, cf * CFrame.new(0, 0.22, 0), 4.6 * s, 0.4, NIGHT, { mat = M.Metal, solid = false })
	local plate = disc(parent, cf * CFrame.new(0, 0.28, 0), 4.1 * s, 0.4, NEON[2], { solid = false, glow = true, clear = 0.35, name = "Boost" })
	disc(parent, cf * CFrame.new(0, 0.32, 0), 3.5 * s, 0.4, NIGHT, { solid = false, mat = M.Metal })
	for ring = 1, 2 do
		for i = 0, 3 do -- chevrons, pointing every way at once
			local arm = cf * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 0.36, -ring * 1.25 * s)
			for _, side in { -1, 1 } do
				part(parent, Vector3.new(1.3, 0.12, 0.3) * s, arm * CFrame.Angles(0, side * -0.7, 0) * CFrame.new(side * 0.45 * s, 0, 0), NEON[ring], { solid = false, glow = true })
			end
		end
	end
	light(plate, NEON[2], 14 * s, 0.9)
	tricky(plate, "Boost", 4.4 * s)
end

local realms: { [string]: Realm } = {
	jungle = { props = jungle, gate = { C.rift, C.riftHot } },
	frostfall = { props = frost, gate = { rgb(120, 220, 255), rgb(190, 160, 255), rgb(120, 255, 220) } },
	glitchcity = { props = city, gate = { rgb(255, 78, 196), rgb(64, 224, 255), rgb(168, 110, 255) } },
}
for _, world in Worlds.list do
	assert(realms[world.id], `{world.id} has nothing to build it from`)
end

function Realms.of(world: string): Realm
	return realms[world]
end

return Realms
