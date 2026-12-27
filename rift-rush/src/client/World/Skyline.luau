--!strict
-- Everything far away: a sea of cloud below, drifting puffs, and tiny lost islands on
-- the horizon. It follows the camera, so it is always there and always out of reach.

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local State = require(script.Parent.Parent.State)

local Skyline = {}

type Puff = { parts: { BasePart }, offsets: { CFrame }, angle: number, distance: number, height: number, drift: number }
local puffs: { Puff } = {}
local far: { Puff } = {}
local folder: Folder
local sun: SunRaysEffect
local nextMove = 0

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
		table.insert(parts, lump(Vector3.new(wide, tall, wide * 0.9) * scale, Color3.new(1, 1, 1), 0))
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
	add(0, 0, 0, 1, 0.17, Color3.fromRGB(128, 210, 130))
	add(0, -0.1, 0, 0.92, 0.26, Color3.fromRGB(150, 132, 168))
	add(0.04, -0.2, 0, 0.6, 0.42, Color3.fromRGB(128, 112, 152))
	add(-0.03, -0.34, 0, 0.3, 0.44, Color3.fromRGB(112, 98, 138))
	for i = 1, 3 do
		local a = i * 2.1 + rng:NextNumber()
		local size = rng:NextNumber(0.13, 0.22)
		add(math.cos(a) * 0.24, 0.05 + size * 0.5, math.sin(a) * 0.24, size, size * 1.1, if rng:NextNumber() < 0.5 then Color3.fromRGB(255, 178, 210) else Color3.fromRGB(96, 190, 116))
	end
	return parts, offsets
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
	local ground = if State.rift then State.rift.origin.Y else 120
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	for _, list in { puffs, far } do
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
