--!strict
-- The small stuff that makes places feel alive: grass tufts, spray, smoke, falling
-- petals, butterflies, turning sails, and motes drifting past the camera. All of it is
-- local and most of it is skipped with "Smoother play" on.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Scenery = require(Shared.Lib.Scenery)
local State = require(script.Parent.Parent.State)
local Fx = require(script.Parent.Fx)

local Garnish = {}

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local NEAR, GONE = 150, 210 -- studs from the edge of an islet

type Patch = { part: BasePart, tufts: Folder? }
type Spinner = { parts: { BasePart }, homes: { CFrame }, center: CFrame, speed: number, flat: boolean }
type Butterfly = { wings: { Part }, home: Vector3, phase: number, reach: number }
local patches: { [BasePart]: Patch } = {}
local spinners: { [Model]: Spinner } = {}
local emitters: { [ParticleEmitter]: number } = {}
local butterflies: { Butterfly } = {}
local folder: Folder
local motes: ParticleEmitter
local motePart: Part
local nextLook = 0

local function low(): boolean
	return State.profile ~= nil and (State.profile :: any).settings.lowfx
end

local GREENS = { Color3.fromRGB(84, 108, 52), Color3.fromRGB(104, 126, 62), Color3.fromRGB(70, 94, 48) }
local BLOOMS = { Color3.fromRGB(240, 236, 224), Color3.fromRGB(232, 196, 92), Color3.fromRGB(206, 120, 140), Color3.fromRGB(140, 122, 184) }
local ICY = { Color3.fromRGB(238, 244, 252), Color3.fromRGB(196, 224, 246), Color3.fromRGB(150, 206, 240) }
local BITS = { Color3.fromRGB(255, 78, 196), Color3.fromRGB(64, 224, 255), Color3.fromRGB(140, 255, 120) }
local GRASSY = { home = true, hub = true, grove = true, garden = true, stone = true, secret = true }

local function blade(parent: Instance, cf: CFrame, size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Shape = Enum.PartType.Wedge
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Parent = parent
	return p
end

local function plant(ground: BasePart): Folder
	local tufts = Instance.new("Folder")
	tufts.Name = "Tufts"
	local radius = (ground:GetAttribute("Radius") :: number?) or 20
	local kind = (ground:GetAttribute("Kind") :: string?) or "home"
	-- Ground is a cylinder on its side; its top is half its height above the middle.
	local top = ground.Position + Vector3.new(0, ground.Size.X / 2, 0)
	local rng = Random.new(math.floor(math.abs(top.X * 3 + top.Z * 7)) + 1)
	local purple = kind == "secret"
	local world = ground:GetAttribute("Look")
	for _ = 1, math.floor(math.clamp(radius * 0.8, 5, 46)) do
		local a, d = rng:NextNumber(0, 2 * math.pi), math.sqrt(rng:NextNumber()) * (radius - 1)
		local at = CFrame.new(top + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
		if world == "frostfall" then
			if rng:NextNumber() < 0.45 then
				local mound = blade(tufts, at * CFrame.new(0, 0.05, 0), Vector3.one * rng:NextNumber(0.8, 1.9), ICY[1])
				mound.Shape = Enum.PartType.Ball
				mound.Material = Enum.Material.Snow
			else
				for i = -1, 1 do
					local tall = rng:NextNumber(0.5, 1.5)
					blade(tufts, at * CFrame.new(i * 0.3, tall / 2 - 0.05, i * 0.1) * CFrame.Angles(0, i * 0.8, -i * 0.3), Vector3.new(0.2, tall, 0.3), ICY[rng:NextInteger(2, 3)]).Material =
						Enum.Material.Ice
				end
			end
			continue
		elseif world == "glitchcity" then
			-- Loose bits.
			if rng:NextNumber() < 0.5 then
				local size = rng:NextNumber(0.2, 0.55)
				local bit = blade(tufts, at * CFrame.new(0, size / 2 + (if rng:NextNumber() < 0.3 then rng:NextNumber(1, 5) else 0), 0), Vector3.one * size, BITS[rng:NextInteger(1, 3)])
				bit.Shape = Enum.PartType.Block
				bit.Material = Enum.Material.Neon
			end
			continue
		end
		if rng:NextNumber() < 0.8 then
			local color = GREENS[rng:NextInteger(1, #GREENS)]
			if purple then
				color = color:Lerp(Color3.fromRGB(150, 110, 240), 0.7)
			end
			for i = -1, 1 do
				local tall = rng:NextNumber(0.8, 1.7)
				blade(tufts, at * CFrame.new(i * 0.28, tall / 2 - 0.05, i * 0.1) * CFrame.Angles(0, i * 0.8, -i * 0.28), Vector3.new(0.14, tall, 0.42), color)
			end
		else
			local bloom = blade(tufts, at * CFrame.new(0, 0.42, 0), Vector3.new(0.5, 0.5, 0.5), BLOOMS[rng:NextInteger(1, #BLOOMS)])
			bloom.Shape = Enum.PartType.Ball
		end
	end
	tufts.Parent = folder
	return tufts
end

local function flutter(ground: BasePart)
	local radius = (ground:GetAttribute("Radius") :: number?) or 20
	if radius < 20 or #butterflies >= 12 or ground:GetAttribute("Look") == "frostfall" then
		return
	end
	for i = 1, 2 do
		local color = BLOOMS[math.random(2, #BLOOMS)]
		local wings: { Part } = {}
		for _ = 1, 2 do
			local wing = blade(folder, CFrame.new(0, -200, 0), Vector3.new(0.7, 0.08, 0.55), color)
			wing.Shape = Enum.PartType.Block
			table.insert(wings, wing)
		end
		table.insert(butterflies, { wings = wings, home = ground.Position + Vector3.new(0, 4.5 + i, 0), phase = math.random() * 50, reach = radius * 0.6 })
	end
end

local function emitter(parent: Instance, props: { [string]: any }, rate: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	for key, value in props do
		(e :: any)[key] = value
	end
	e.Rate = if low() then rate * 0.3 else rate
	e.Parent = parent
	emitters[e] = rate
	return e
end

local function grow(from: number, to: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, from), NumberSequenceKeypoint.new(1, to) })
end

local dress: { [string]: (BasePart) -> () } = {
	Falls = function(p)
		-- Mist where the water thins out, and a few drops on the way.
		emitter(p, {
			Texture = SMOKE,
			Color = ColorSequence.new(Color3.fromRGB(224, 244, 255)),
			EmissionDirection = Enum.NormalId.Bottom,
			Lifetime = NumberRange.new(1.2, 2),
			Speed = NumberRange.new(8, 14),
			SpreadAngle = Vector2.new(14, 14),
			Size = grow(1.4, 4.5),
			Transparency = grow(0.65, 1),
			LightEmission = 0.3,
		}, 9)
	end,
	Fountain = function(p)
		emitter(p, {
			Texture = SPARK,
			Color = ColorSequence.new(Color3.fromRGB(200, 250, 255)),
			EmissionDirection = Enum.NormalId.Top,
			Lifetime = NumberRange.new(0.9, 1.3),
			Speed = NumberRange.new(9, 13),
			SpreadAngle = Vector2.new(24, 24),
			Acceleration = Vector3.new(0, -26, 0),
			Size = grow(0.9, 0.3),
			LightEmission = 0.6,
		}, 34)
	end,
	Smoke = function(p)
		emitter(p, {
			Texture = SMOKE,
			Color = ColorSequence.new(Color3.fromRGB(240, 236, 250)),
			EmissionDirection = Enum.NormalId.Top,
			Lifetime = NumberRange.new(2.5, 4),
			Speed = NumberRange.new(2, 3),
			SpreadAngle = Vector2.new(10, 10),
			Acceleration = Vector3.new(0.8, 0.4, 0),
			Size = grow(0.8, 3.4),
			Transparency = grow(0.45, 1),
		}, 3)
	end,
	Fire = function(p)
		emitter(p, {
			Texture = SPARK,
			Color = ColorSequence.new(Color3.fromRGB(255, 214, 120), Color3.fromRGB(226, 74, 28)),
			EmissionDirection = Enum.NormalId.Top,
			Lifetime = NumberRange.new(0.5, 0.9),
			Speed = NumberRange.new(3, 6),
			SpreadAngle = Vector2.new(16, 16),
			Size = grow(1.7, 0.2),
			Transparency = grow(0.15, 1),
			LightEmission = 1,
		}, 26)
		emitter(p, {
			Texture = SMOKE,
			Color = ColorSequence.new(Color3.fromRGB(120, 114, 112)),
			EmissionDirection = Enum.NormalId.Top,
			Lifetime = NumberRange.new(2, 3.4),
			Speed = NumberRange.new(4, 7),
			SpreadAngle = Vector2.new(9, 9),
			Size = grow(1, 4.4),
			Transparency = grow(0.65, 1),
		}, 5)
	end,
	Petals = function(p)
		emitter(p, {
			Texture = SPARK,
			Color = ColorSequence.new((p:GetAttribute("Color") :: Color3?) or Color3.fromRGB(255, 190, 216)),
			Lifetime = NumberRange.new(3, 4.5),
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0.7, -1.7, 0.3),
			RotSpeed = NumberRange.new(-120, 120),
			Size = grow(0.55, 0.3),
			Shape = Enum.ParticleEmitterShape.Sphere,
		}, 4)
	end,
}

local function addSpinner(model: Instance)
	if not model:IsA("Model") then
		return
	end
	task.spawn(function()
		local hub = model.PrimaryPart
		if not hub then
			task.wait(1)
			hub = model.PrimaryPart
		end
		if not hub then
			return
		end
		local entry: Spinner = {
			parts = {},
			homes = {},
			center = hub.CFrame,
			speed = (model:GetAttribute("Speed") :: number?) or 0.5,
			flat = model:GetAttribute("Flat") == true,
		}
		for _, p in model:GetChildren() do
			if p:IsA("BasePart") then
				table.insert(entry.parts, p)
				table.insert(entry.homes, (entry.center:ToObjectSpace(p.CFrame)))
			end
		end
		spinners[model] = entry
	end)
end

-- Every half second: plant what came close, clear what went away.
local function look(eye: Vector3)
	local sparse = low()
	for ground, patch in table.clone(patches) do
		if not ground.Parent or not ground:IsDescendantOf(Workspace) then
			if patch.tufts then
				patch.tufts:Destroy()
			end
			patches[ground] = nil
		else
			local radius = (ground:GetAttribute("Radius") :: number?) or 20
			local distance = (ground.Position - eye).Magnitude - radius
			if patch.tufts and (distance > GONE or sparse) then
				patch.tufts:Destroy()
				patch.tufts = nil
			elseif not patch.tufts and distance < NEAR and not sparse and GRASSY[(ground:GetAttribute("Kind") :: string?) or "home"] then
				patch.tufts = plant(ground)
				flutter(ground)
				return -- one islet at a time keeps the frame smooth
			end
		end
	end
	for i = #butterflies, 1, -1 do
		if sparse or (butterflies[i].home - eye).Magnitude > GONE + 40 then
			for _, wing in butterflies[i].wings do
				wing:Destroy()
			end
			table.remove(butterflies, i)
		end
	end
end

-- What drifts past the camera: pollen by day, fireflies at night.
function Garnish.air(color: Color3, glow: boolean)
	motes.Color = ColorSequence.new(color)
	motes.LightEmission = if glow then 1 else 0.4
	motes.Size = if glow
		then NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.42), NumberSequenceKeypoint.new(1, 0) })
		else NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.26), NumberSequenceKeypoint.new(1, 0) })
end

-- Snow in Frostfall, sparks going up in Glitch City, pollen everywhere else.
local MOTES, SNOW, SPARKS = 9, 70, 26
function Garnish.weather(world: string?)
	local rate = if world == "frostfall" then SNOW elseif world == "glitchcity" then SPARKS else MOTES
	motes.Lifetime = if world == "frostfall" then NumberRange.new(4, 6) else NumberRange.new(4, 7)
	motes.Acceleration = if world == "frostfall" then Vector3.new(1.4, -1.6, 0.5) elseif world == "glitchcity" then Vector3.new(0, 1.1, 0) else Vector3.new(0.15, 0.08, 0)
	emitters[motes] = rate
	motes.Rate = if low() then rate * 0.3 else rate
end

function Garnish.step()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local now = os.clock()
	if now > nextLook then
		nextLook = now + 0.5
		look(eye)
	end
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	table.insert(parts, motePart)
	table.insert(frames, CFrame.new((camera.CFrame * CFrame.new(0, 0, -26)).Position))
	for model, spin in table.clone(spinners) do
		if not model.Parent then
			spinners[model] = nil
		elseif (spin.center.Position - eye).Magnitude < 420 then
			local turn = now * spin.speed
			local at = spin.center * (if spin.flat then CFrame.Angles(0, turn, 0) else CFrame.Angles(0, 0, turn))
			for i, p in spin.parts do
				table.insert(parts, p)
				table.insert(frames, at * spin.homes[i])
			end
		end
	end
	for _, fly in butterflies do
		local t = now * 0.32 + fly.phase
		local at = fly.home + Vector3.new(math.sin(t * 1.3) * fly.reach, math.sin(t * 4.1) * 1.4, math.cos(t * 0.9) * fly.reach)
		local ahead = fly.home + Vector3.new(math.sin((t + 0.05) * 1.3) * fly.reach, at.Y - fly.home.Y, math.cos((t + 0.05) * 0.9) * fly.reach)
		local base = CFrame.lookAt(at, ahead)
		local flap = math.sin(now * 17 + fly.phase) * 1.05
		for i, wing in fly.wings do
			local side = if i == 1 then -1 else 1
			table.insert(parts, wing)
			table.insert(frames, base * CFrame.Angles(0, 0, side * flap) * CFrame.new(side * 0.38, 0, 0))
		end
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function Garnish.start()
	folder = Instance.new("Folder")
	folder.Name = "Garnish"
	folder.Parent = Workspace
	motePart = Fx.part(Vector3.new(60, 26, 60), CFrame.new(0, -200, 0), Scenery.colors.white)
	motePart.Transparency = 1
	motes = emitter(motePart, {
		Texture = SPARK,
		Shape = Enum.ParticleEmitterShape.Box,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Lifetime = NumberRange.new(4, 7),
		Speed = NumberRange.new(0.3, 1.2),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0.15, 0.08, 0),
	}, 9)
	Garnish.air(Color3.fromRGB(255, 250, 214), false)

	local function watch(tag: string, fn: (Instance) -> ())
		for _, item in CollectionService:GetTagged(tag) do
			fn(item)
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(fn)
	end
	watch("Ground", function(ground)
		if ground:IsA("BasePart") then
			patches[ground] = { part = ground, tufts = nil }
		end
	end)
	watch("Spin", addSpinner)
	for tag, fn in dress do
		watch(tag, function(item)
			if item:IsA("BasePart") then
				fn(item)
			end
		end)
	end
	State.watch({ "settings" }, function(profile)
		for e, rate in table.clone(emitters) do
			if e.Parent then
				e.Rate = if profile.settings.lowfx then rate * 0.3 else rate
			else
				emitters[e] = nil
			end
		end
	end)
end

return Garnish
