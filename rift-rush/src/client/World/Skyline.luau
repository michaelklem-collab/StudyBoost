--!strict
-- The far distance. Inside a rift there is no land, only a sea of mist and tiny lost
-- islands that follow the camera and stay out of reach. Everywhere else you see the real
-- Wilds, with open sea beyond them for as far as the haze lets you look.

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Wilds = require(ReplicatedStorage:WaitForChild("Shared").Config.Wilds)
local State = require(script.Parent.Parent.State)

local Skyline = {}

type Puff = { parts: { BasePart }, offsets: { CFrame }, angle: number, distance: number, height: number, drift: number }
local puffs: { Puff } = {}
local far: { Puff } = {}
local folder: Folder
local towers: { Puff } = {}
type Ribbon = { parts: { BasePart }, row: number, distance: number, height: number }
local ribbons: { Ribbon } = {}
local dressed: string? = nil -- the world the distance is showing
local sun: SunRaysEffect
local nextMove = 0
local sea: { BasePart } = {}

local function lump(size: Vector3, color: Color3, clear: number, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = material or Enum.Material.SmoothPlastic
	p.Transparency = clear
	p.Color = color
	p.Size = size
	p.CFrame = CFrame.new(0, -500, 0)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	p.Parent = folder
	return p
end

-- A flat-bottomed heap of puffs, tallest in the middle.
local function cloud(rng: Random, scale: number): ({ BasePart }, { CFrame })
	local parts: { BasePart }, offsets: { CFrame } = {}, {}
	local function puff(x: number, y: number, z: number, wide: number, tall: number)
		table.insert(parts, lump(Vector3.new(wide, tall, wide * 0.9) * scale, Color3.new(1, 1, 1), 0.86, Enum.Material.Neon))
		table.insert(offsets, CFrame.new(x * scale, y * scale, z * scale))
	end
	puff(0, 0.03, 0, 0.8, 0.24)
	for i = 1, 6 do
		local x = (i - 3.5) * 0.15 + rng:NextNumber(-0.03, 0.03)
		local size = 0.4 - math.abs(x) * 0.45 + rng:NextNumber(-0.03, 0.05)
		puff(x, 0.02 + size * 0.22, rng:NextNumber(-0.14, 0.14), size, size * 0.8)
	end
	return parts, offsets
end

-- An island too far away to reach: grass, two layers of rock, and a couple of trees.
local function islet(rng: Random, scale: number): ({ BasePart }, { CFrame })
	local parts: { BasePart }, offsets: { CFrame } = {}, {}
	local function add(x: number, y: number, z: number, wide: number, tall: number, color: Color3)
		table.insert(parts, lump(Vector3.new(wide, tall, wide) * scale, color, 0))
		table.insert(offsets, CFrame.new(x * scale, y * scale, z * scale))
	end
	add(0, 0, 0, 1, 0.17, Color3.fromRGB(92, 116, 58))
	add(0, -0.1, 0, 0.92, 0.26, Color3.fromRGB(118, 112, 106))
	add(0.04, -0.2, 0, 0.6, 0.42, Color3.fromRGB(100, 96, 92))
	add(-0.03, -0.34, 0, 0.3, 0.44, Color3.fromRGB(86, 82, 80))
	for i = 1, 3 do
		local a = i * 2.1 + rng:NextNumber()
		local size = rng:NextNumber(0.13, 0.22)
		add(math.cos(a) * 0.24, 0.05 + size * 0.5, math.sin(a) * 0.24, size, size * 1.1, if rng:NextNumber() < 0.5 then Color3.fromRGB(196, 128, 60) else Color3.fromRGB(82, 108, 52))
	end
	return parts, offsets
end

local function slab(size: Vector3, color: Color3, clear: number, glow: boolean): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Transparency = clear
	p.Color = color
	p.Size = size
	p.CFrame = CFrame.new(0, -500, 0)
	p.Parent = folder
	return p
end

-- A tower of Glitch City too far off to visit, with its lights on.
local function tower(rng: Random, scale: number): ({ BasePart }, { CFrame })
	local parts: { BasePart }, offsets: { CFrame } = {}, {}
	local glows = { Color3.fromRGB(255, 78, 196), Color3.fromRGB(64, 224, 255), Color3.fromRGB(168, 110, 255), Color3.fromRGB(255, 214, 140) }
	local function add(size: Vector3, at: Vector3, color: Color3, glow: boolean)
		table.insert(parts, slab(size * scale, color, 0, glow))
		table.insert(offsets, CFrame.new(at * scale))
	end
	local wide, tall = rng:NextNumber(0.26, 0.42), rng:NextNumber(1.6, 3.4)
	add(Vector3.new(wide, tall, wide), Vector3.zero, Color3.fromRGB(46, 34, 84), false)
	add(Vector3.new(wide * 0.6, tall * 0.2, wide * 0.6), Vector3.new(0, tall * 0.58, 0), Color3.fromRGB(56, 42, 98), false)
	for _ = 1, 4 do
		add(Vector3.new(wide * 0.8, 0.035, wide + 0.01), Vector3.new(0, rng:NextNumber(-0.1, 0.46) * tall, 0), glows[rng:NextInteger(1, #glows)], true)
	end
	add(Vector3.new(0.03, tall * 0.8, wide + 0.02), Vector3.new(rng:NextNumber(-0.3, 0.3) * wide, tall * 0.08, 0), glows[rng:NextInteger(1, 3)], true)
	add(Vector3.one * 0.05, Vector3.new(0, tall * 0.7, 0), Color3.fromRGB(255, 70, 90), true)
	return parts, offsets
end

-- Shows the right far things for the world we're in: islets, towers, or an aurora.
local function dress(world: string?)
	dressed = world
	local function show(list: { any }, on: boolean)
		for _, item in list do
			for _, p in item.parts do
				p.LocalTransparencyModifier = if on then 0 else 1
			end
		end
	end
	show(puffs, world ~= nil)
	show(far, world == "jungle" or world == "frostfall")
	show(towers, world == "glitchcity")
	show(ribbons, world == "frostfall")
	-- The far islets catch the snow.
	for _, item in far do
		item.parts[1].Color = if world == "frostfall" then Color3.fromRGB(232, 240, 250) else Color3.fromRGB(92, 116, 58)
		for i = 5, #item.parts do
			item.parts[i].Color = if world == "frostfall" then Color3.fromRGB(178, 204, 226) else Color3.fromRGB(82, 108, 52)
		end
	end
end

function Skyline.step()
	local now = os.clock()
	if now < nextMove then
		return
	end
	nextMove = now + 0.08 -- far things can move in small steps
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local world: string? = if State.rift then State.rift.world else nil
	if world ~= dressed then
		dress(world)
	end
	if not State.rift then
		-- Four big tiles of deep water under the real sea, so the horizon is never empty.
		for i, tile in sea do
			local x, z = ((i - 1) % 2 - 0.5) * 2048, ((i - 1) // 2 - 0.5) * 2048
			tile.CFrame = CFrame.new(math.round(eye.X / 256) * 256 + x, Wilds.SEA - 9, math.round(eye.Z / 256) * 256 + z)
		end
		return
	end
	local ground = State.rift.origin.Y
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	for _, list in { puffs, if world == "glitchcity" then towers else far } do
		for _, puff in list do
			local a = puff.angle + now * puff.drift
			local at = Vector3.new(eye.X + math.cos(a) * puff.distance, ground + puff.height, eye.Z + math.sin(a) * puff.distance)
			local base = CFrame.new(at) * CFrame.Angles(0, -a + math.pi / 2, 0)
			for i, p in puff.parts do
				table.insert(parts, p)
				table.insert(frames, base * puff.offsets[i])
			end
		end
	end
	if world == "frostfall" then
		-- Curtains of light, always a little out of reach.
		for r, ribbon in ribbons do
			for i, p in ribbon.parts do
				local along = i - #ribbon.parts / 2
				local a = 0.9 + (r - 1) // 3 * 2.1 + along * 0.062 + math.sin(now * 0.11 + along * 0.33 + (r - 1) // 3) * 0.09
				local distance = ribbon.distance + math.sin(now * 0.2 + along * 0.5) * 40
				local sway = math.sin(now * 0.35 + along * 0.45 + (r - 1) // 3 * 2) * 16
				table.insert(parts, p)
				table.insert(
					frames,
					CFrame.new(eye.X + math.cos(a) * distance, ground + ribbon.height + ribbon.row * 62 + sway, eye.Z + math.sin(a) * distance)
						* CFrame.Angles(0, -a + math.pi / 2, 0)
						* CFrame.Angles(0.12, math.sin(along * 0.5) * 0.4, 0)
				)
			end
		end
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Recolours the clouds and the sun to suit the time of day.
function Skyline.tint(color: Color3, glow: number)
	for _, puff in puffs do
		for i, p in puff.parts do
			p.Color = color:Lerp(Color3.new(1, 1, 1), if i == 1 then 0.68 else 0.8)
		end
	end
	sun.Intensity = glow
end

function Skyline.start()
	folder = Instance.new("Folder")
	folder.Name = "Skyline"
	local rng = Random.new(12)
	for i = 1, 16 do -- the cloud sea
		local parts, offsets = cloud(rng, rng:NextNumber(170, 300))
		table.insert(puffs, { parts = parts, offsets = offsets, angle = i / 16 * 2 * math.pi, distance = 330 + i % 4 * 130, height = -150 - i % 3 * 24, drift = 0.0035 })
	end
	for i = 1, 9 do -- and a few up high
		local parts, offsets = cloud(rng, rng:NextNumber(90, 170))
		table.insert(puffs, { parts = parts, offsets = offsets, angle = i * 0.9, distance = 520 + i % 3 * 110, height = 90 + i % 4 * 40, drift = -0.005 })
	end
	for i = 1, 8 do
		local parts, offsets = islet(rng, rng:NextNumber(36, 80))
		table.insert(far, { parts = parts, offsets = offsets, angle = i * 0.8 + 0.3, distance = 640 + i % 3 * 90, height = -40 + i % 5 * 34, drift = 0 })
	end
	for i = 1, 14 do
		local parts, offsets = tower(rng, rng:NextNumber(110, 190))
		table.insert(towers, { parts = parts, offsets = offsets, angle = i / 14 * 2 * math.pi + rng:NextNumber(-0.1, 0.1), distance = 460 + i % 3 * 120, height = -110 + i % 4 * 26, drift = 0 })
	end
	local glow = { Color3.fromRGB(84, 255, 196), Color3.fromRGB(96, 214, 255), Color3.fromRGB(168, 132, 255) }
	for r = 1, 3 do -- each curtain is three rows, fading upwards
		for row = 0, 2 do
			local parts: { BasePart } = {}
			for i = 1, 16 do
				table.insert(parts, slab(Vector3.new(44, 66, 1), glow[(r + row - 1) % 3 + 1]:Lerp(glow[r % 3 + 1], i / 16), 0.8 + row * 0.065, true))
			end
			table.insert(ribbons, { parts = parts, row = row, distance = 660 + r * 26, height = 190 + r * 18 })
		end
	end
	dress(nil)
	for i = 1, 4 do
		local tile = Instance.new("Part")
		tile.Name = "DeepWater"
		tile.Anchored = true
		tile.CanCollide = false
		tile.CanTouch = false
		tile.CanQuery = false
		tile.CastShadow = false
		tile.Color = Color3.fromRGB(16, 62, 82)
		tile.Material = Enum.Material.Glass
		tile.Size = Vector3.new(2048, 2, 2048)
		tile.Parent = folder
		sea[i] = tile
	end
	folder.Parent = Workspace

	sun = Instance.new("SunRaysEffect")
	sun.Intensity = 0.08
	sun.Spread = 0.7
	sun.Parent = Lighting
	local sky = Instance.new("Sky")
	sky.StarCount = 4000
	sky.SunAngularSize = 16
	sky.MoonAngularSize = 18
	sky.CelestialBodiesShown = true
	sky.Parent = Lighting
	State.watch({ "settings" }, function(profile)
		sun.Enabled = not profile.settings.lowfx
	end)
end

return Skyline
