--!strict
-- Client half of the ten rift events: what you see and what it does to your character.
-- Every event returns a function that puts everything back.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Game = require(Shared.Config.Game)
local Signal = require(Shared.Lib.Signal)
local State = require(script.Parent.Parent.State)
local Audio = require(script.Parent.Parent.Audio)
local Ambience = require(script.Parent.Ambience)
local Critters = require(script.Parent.Critters)
local Fx = require(script.Parent.Fx)
local Movement = require(script.Parent.Movement)

local EventFx = {}

EventFx.warned = Signal.new() :: Signal.Signal<string>
EventFx.began = Signal.new() :: Signal.Signal<string, number>
EventFx.ended = Signal.new() :: Signal.Signal<string>

type Stop = () -> ()
local effects: { [string]: (any) -> Stop } = {}
local running: { id: string, stop: Stop }? = nil
local steps: { (number) -> () } = {}

local function eachFrame(fn: (number) -> ()): Stop
	table.insert(steps, fn)
	return function()
		local at = table.find(steps, fn)
		if at then
			table.remove(steps, at)
		end
	end
end

local function mood(key: string, values: { [string]: any }): Stop
	Ambience.override = { key = key, mood = values }
	return function()
		local override = Ambience.override
		if override and override.key == key then
			Ambience.override = nil
		end
	end
end

local function setGravity(factor: number)
	Workspace.Gravity = Game.Gravity * factor
end
EventFx.setGravity = setGravity

function effects.wave(payload)
	local direction: Vector3 = payload.direction
	local base = CFrame.lookAt(payload.origin, payload.origin + direction)
	local parts: { BasePart }, offsets: { CFrame } = {}, {}
	local function add(size: Vector3, offset: CFrame, color: Color3, clear: number, shape: Enum.PartType?)
		local p = Fx.part(size, base, color, false, shape)
		p.Transparency = clear
		table.insert(parts, p)
		table.insert(offsets, offset)
	end
	-- A long jelly wall with a rounded, foaming top.
	add(Vector3.new(560, 60, 12), CFrame.new(0, -14, 0), Color3.fromRGB(255, 96, 170), 0.3)
	add(Vector3.new(560, 16, 16), CFrame.new(0, 16, 0), Color3.fromRGB(255, 130, 190), 0.25, Enum.PartType.Cylinder)
	for i = -13, 13 do
		add(Vector3.one * (9 + (i % 3) * 2), CFrame.new(i * 21, 22, -3), Color3.fromRGB(255, 220, 240), 0.1, Enum.PartType.Ball)
	end
	local hit = false
	local stop = eachFrame(function()
		local travelled = (Workspace:GetServerTimeNow() - payload.startAt) * payload.speed - payload.reach
		local frames: { CFrame } = {}
		local wobble = math.sin(os.clock() * 5) * 1.5
		for i, offset in offsets do
			frames[i] = base * CFrame.new(0, wobble, -travelled) * offset
		end
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		local root = Movement.root()
		if root and not hit then
			local along = (root.Position - payload.origin):Dot(direction)
			if along - travelled < 9 and along - travelled > -6 and root.Position.Y - payload.origin.Y < 34 then
				hit = true
				local humanoid = Movement.humanoid()
				local surfing = humanoid ~= nil and humanoid.FloorMaterial == Enum.Material.Air
				if surfing then
					Movement.knock(direction * 30 + Vector3.new(0, 105, 0), 0.9)
					Fx.say(root.Position + Vector3.new(0, 4, 0), "SURF'S UP!", Color3.fromRGB(255, 200, 230), 34)
				else
					Movement.knock(direction * 26 + Vector3.new(0, 62, 0), 0.6)
					Fx.say(root.Position + Vector3.new(0, 4, 0), "sploosh", Color3.fromRGB(255, 170, 210), 26)
				end
				Fx.shake(3)
				Audio.play("splat", 0.6)
			end
		end
	end)
	return function()
		stop()
		for _, p in parts do
			p:Destroy()
		end
	end
end

function effects.tiny()
	Audio.play("swoosh", 1.8)
	return function()
		Audio.play("swoosh", 0.7)
	end
end

function effects.slimefloor()
	-- A shivering skin of slime over every islet, sat just on top of the ground.
	local pools: { Part } = {}
	for _, ground in CollectionService:GetTagged("Ground") do
		if ground:IsA("BasePart") and ground.Position.X > Game.RiftOriginX - 1500 then
			local at = ground.CFrame * CFrame.new(ground.Size.X / 2 + 0.2, 0, 0)
			local pool = Fx.part(Vector3.new(0.5, 1, 1), at, Color3.fromRGB(104, 214, 74), false, Enum.PartType.Cylinder)
			pool.Material = Enum.Material.Glass
			pool.Transparency = 0.3
			pool.Reflectance = 0.12
			local wide = math.min(ground.Size.Y, ground.Size.Z) * 0.94
			Fx.tween(pool, 0.6, { Size = Vector3.new(0.5, wide, wide) })
			table.insert(pools, pool)
		end
	end
	Movement.floorBounce = 78
	return function()
		Movement.floorBounce = 0
		for _, pool in pools do
			Fx.tween(pool, 0.6, { Size = Vector3.new(0.2, 1, 1), Transparency = 1 })
			Debris:AddItem(pool, 0.7)
		end
	end
end

-- A red ring closing in on ground that is about to go, and stones shaken loose from it.
local function warnOf(ground: BasePart)
	local radius = (ground:GetAttribute("Radius") :: number?) or 20
	local top = ground.Position + Vector3.new(0, ground.Size.X / 2 + 0.5, 0)
	for i = 0, 4 do
		task.delay(i * 0.5, function()
			local ring = Fx.part(Vector3.new(0.4, radius * 2, radius * 2), CFrame.new(top) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(255, 74, 58), true, Enum.PartType.Cylinder)
			ring.Transparency = 0.55
			Fx.tween(ring, 0.48, { Transparency = 0.95 })
			Debris:AddItem(ring, 0.5)
		end)
	end
	for _ = 1, 16 do
		local a, d = math.random() * 2 * math.pi, radius * (0.8 + math.random() * 0.3)
		local size = 1 + math.random() * 2.4
		local from = CFrame.new(top + Vector3.new(math.cos(a) * d, -4 - math.random() * 8, math.sin(a) * d)) * CFrame.Angles(a, a, 0)
		local stone = Fx.part(Vector3.new(size, size * 0.8, size * 1.2), from, Color3.fromRGB(112, 100, 88))
		stone.Material = Enum.Material.Slate
		Fx.tween(stone, 2.4, { CFrame = from * CFrame.Angles(2, 1, 3) - Vector3.new(0, 90, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(stone, 2.5)
	end
end

function effects.bigboy(payload)
	Critters.grow(payload.critter, payload.scale)
	Fx.shake(4)
	Audio.play("rumble")
	local nextStomp = os.clock() + 1.5
	local stop = eachFrame(function()
		if os.clock() > nextStomp then
			nextStomp = os.clock() + 1.6
			Fx.shake(1.2)
		end
	end)
	return function()
		stop()
		Critters.grow(payload.critter, 1)
		Audio.play("splat", 1.6)
	end
end

function effects.gravity(payload)
	setGravity(0.22)
	local humanoid = Movement.humanoid()
	local height = if humanoid then humanoid.JumpHeight else Game.JumpHeight
	if humanoid then
		humanoid.JumpHeight = 30
	end
	local clear = mood("gravity", { sky = Color3.fromRGB(170, 140, 255), tint = Color3.fromRGB(236, 226, 255) })
	local began = os.clock()
	local stop = eachFrame(function()
		-- The pull swings from one side to the other.
		Movement.drift = payload.drift * math.sin((os.clock() - began) * 0.7) * 11
	end)
	return function()
		stop()
		clear()
		Movement.drift = Vector3.zero
		setGravity(if State.rift then State.rift.gravity else 1)
		if humanoid and humanoid.Parent then
			humanoid.JumpHeight = height
		end
	end
end

function effects.rain()
	return mood("rain", { sky = Color3.fromRGB(255, 220, 130), tint = Color3.fromRGB(255, 246, 214) })
end

function effects.fog()
	return mood("fog", {
		sky = Color3.fromRGB(120, 220, 210),
		haze = 6,
		density = 0.62,
		clock = 5.5,
		ambient = Color3.fromRGB(90, 130, 150),
		tint = Color3.fromRGB(220, 255, 250),
		song = "night",
	})
end

function effects.melon()
	Fx.shake(2)
	Audio.play("rumble")
	return mood("melon", { song = "panic" })
end

function effects.gateshift(payload)
	-- A column of light where the exit went.
	local beam = Fx.part(Vector3.new(400, 9, 9), CFrame.new(payload.gate + Vector3.new(0, 200, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(64, 255, 214), true, Enum.PartType.Cylinder)
	beam.Transparency = 0.6
	Fx.shake(2)
	Audio.play("rumble", 1.3)
	return function()
		beam:Destroy()
	end
end

function effects.copycat()
	return function() end
end

function effects.none()
	return function() end
end

local function stop()
	if running then
		local id = running.id
		local fn = running.stop
		running = nil
		fn()
		EventFx.ended:fire(id)
	end
end
EventFx.stop = stop

function EventFx.begin(id: string, endsAt: number, payload: any)
	stop()
	local effect = effects[id] or effects.none
	running = { id = id, stop = effect(payload) }
	EventFx.began:fire(id, endsAt)
end

function EventFx.step(dt: number)
	for _, fn in table.clone(steps) do
		fn(dt)
	end
end

local shaking: { { part: BasePart, home: CFrame, untilTime: number } } = {}

function EventFx.start()
	Net.event("EventWarn").OnClientEvent:Connect(function(id: string)
		Audio.play("warn")
		EventFx.warned:fire(id)
	end)
	Net.event("EventStart").OnClientEvent:Connect(function(id: string, endsAt: number, payload: any)
		if State.rift then
			EventFx.begin(id, endsAt, payload)
		end
	end)
	Net.event("EventStop").OnClientEvent:Connect(stop)

	-- An islet about to fall: it reddens and trembles first.
	Net.event("Islet").OnClientEvent:Connect(function(id: number)
		for _, model in Workspace:GetDescendants() do
			if model:IsA("Model") and model:GetAttribute("Islet") == id and model:GetAttribute("Crumbling") ~= false then
				local rift = model.Parent
				if rift and State.rift and rift.Name == `Rift{State.rift.id}` then
					local ground = model:FindFirstChild("Ground", true)
					if ground and ground:IsA("BasePart") then
						warnOf(ground)
					end
					for _, part in model:GetChildren() do
						if part:IsA("BasePart") and part.Size.Magnitude > 20 then
							Fx.tween(part, 2, { Color = Color3.fromRGB(255, 96, 86) })
							table.insert(shaking, { part = part, home = part.CFrame, untilTime = os.clock() + 2.6 })
						end
					end
				end
			end
		end
		Fx.shake(1.5)
		Audio.play("rumble", 1.2)
	end)
	eachFrame(function()
		for i = #shaking, 1, -1 do
			local entry = shaking[i]
			if os.clock() > entry.untilTime or not entry.part.Parent then
				table.remove(shaking, i)
			else
				entry.part.CFrame = entry.home + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 0.7
			end
		end
	end)

	-- The Drum Temple's lit drum.
	local column: Part? = nil
	Net.event("Challenge").OnClientEvent:Connect(function(state: any)
		if column then
			column:Destroy()
			column = nil
		end
		for _, drum in CollectionService:GetTagged("Drum") do
			if drum:IsA("BasePart") and State.rift and drum:IsDescendantOf(Workspace) and math.abs(drum.Position.X - State.rift.origin.X) < 700 then
				local lit = drum:GetAttribute("Index") == state.lit and state.phase == "drum"
				drum.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
				drum.Color = if lit then Color3.fromRGB(255, 226, 90) else Color3.fromRGB(255, 240, 218)
				if lit then
					local light =
						Fx.part(Vector3.new(40, 7, 7), CFrame.new(drum.Position + Vector3.new(0, 20, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(255, 226, 90), true, Enum.PartType.Cylinder)
					light.Transparency = 0.7
					column = light
				end
			end
		end
		if state.phase == "won" then
			Audio.play("win", 0.8)
			Fx.shake(3)
		elseif state.phase == "lost" then
			Audio.play("nope")
		else
			Audio.play("boop", 0.8 + state.hits * 0.12)
		end
	end)
	Net.event("RiftLeft").OnClientEvent:Connect(function()
		if column then
			column:Destroy()
			column = nil
		end
	end)
end

return EventFx
