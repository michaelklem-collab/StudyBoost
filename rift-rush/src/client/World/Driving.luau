--!strict
-- Draws every vehicle, and moves the one you are driving.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.Vehicles)
local Wilds = require(Shared.Config.Wilds)
local Sounds = require(Shared.Config.Sounds)
local Drive = require(Shared.Lib.Drive)
local State = require(script.Parent.Parent.State)
local Audio = require(script.Parent.Parent.Audio)
local Coachwork = require(script.Parent.Coachwork)
local Movement = require(script.Parent.Movement)

local Driving = {}

type Drawn = {
	model: Model,
	chassis: BasePart,
	info: Config.Vehicle,
	shell: Coachwork.Shell?,
	look: string, -- what the shell was made as
	turn: number,
	steer: number,
	lean: Vector3,
	last: Vector3,
	speed: number,
	honk: number,
	fx: Part,
	dust: ParticleEmitter,
	spray: ParticleEmitter,
	flame: ParticleEmitter,
	lamps: { SpotLight },
}

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"

local drawn: { [Instance]: Drawn } = {}
local stage: Folder
local engine: Sound
local boost, air = 1, 0
local fov = 70

-- Buttons on the screen write here; keys and gamepads are read directly.
Driving.touch = { lift = 0, boost = false }
-- What the dashboard shows. Nil when not at the wheel.
Driving.dash = nil :: { info: Config.Vehicle, speed: number, boost: number, boosting: boolean, sliding: number, held: boolean }?

-- The vehicle the local player is driving, if any.
function Driving.mine(): (Model?, BasePart?, VehicleSeat?)
	local humanoid = Movement.humanoid()
	local seat = humanoid and humanoid.SeatPart
	if seat and seat:IsA("VehicleSeat") and seat.Parent and seat.Parent:IsA("Model") then
		local model = seat.Parent :: Model
		if model:GetAttribute("Owner") == Players.LocalPlayer.UserId then
			return model, model.PrimaryPart, seat
		end
	end
	return nil, nil, nil
end

-- Driving ----------------------------------------------------------------------------------

local SMOOTH: { [Enum.Material]: boolean } = {
	[Enum.Material.Asphalt] = true,
	[Enum.Material.Ground] = true,
	[Enum.Material.Concrete] = true,
	[Enum.Material.Pavement] = true,
	[Enum.Material.Cobblestone] = true,
	[Enum.Material.WoodPlanks] = true,
	[Enum.Material.Wood] = true,
	[Enum.Material.Limestone] = true,
}

local looking = RaycastParams.new()
looking.IgnoreWater = true
looking.RespectCanCollide = true
looking.CollisionGroup = "Vehicles"

local CORNERS = { Vector3.new(-1, 0, -1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, 1), Vector3.new(1, 0, 1) }

-- Feels for the ground under each corner.
local function feel(info: Config.Vehicle, frame: CFrame): Drive.Ground?
	local points: { Vector3 }, normals = {}, Vector3.zero
	local wet, rough = 0, 0
	for i, corner in CORNERS do
		local from = frame * (corner * Vector3.new(info.size.X * 0.42, 0, info.size.Z * 0.42) + Vector3.new(0, 1.5, 0))
		local hit = Workspace:Raycast(from, Vector3.new(0, -70, 0), looking)
		if hit and hit.Position.Y > Wilds.SEA then
			points[i] = hit.Position
			normals += hit.Normal
			rough += if SMOOTH[hit.Material] then 0 else 1
		elseif from.Y > Wilds.SEA - 12 and from.Y < Wilds.SEA + 70 then
			points[i] = Vector3.new(from.X, Wilds.SEA, from.Z)
			normals += Vector3.yAxis
			wet += 1
		end
	end
	-- A corner hanging over an edge says nothing about the ground the rest stand on.
	local top: number = -math.huge
	for _, p in points do
		top = math.max(top, p.Y)
	end
	local sum, count = 0, 0
	for _, p in points do
		if p.Y > top - 7 then
			sum += p.Y
			count += 1
		end
	end
	if count == 0 then
		return nil
	end
	local up = normals.Unit
	if count == 4 then
		-- The plane through all four is steadier than any one normal.
		local plane = (points[4] - points[1]):Cross(points[2] - points[3])
		if plane.Magnitude > 0.01 then
			up = if plane.Y > 0 then plane.Unit else -plane.Unit
		end
	end
	return { height = sum / count, up = if up.Y > 0.35 then up else Vector3.yAxis, water = wet >= 2, rough = rough >= 2 }
end

local function pressed(key: Enum.KeyCode, pad: Enum.KeyCode?): boolean
	return UserInputService:IsKeyDown(key) or (pad ~= nil and UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, pad))
end

-- Before physics, every frame.
function Driving.control(dt: number)
	local model, chassis, seat = Driving.mine()
	local info = if model then Config.byId[model:GetAttribute("Kind") :: string] else nil
	if not chassis or not seat or not info then
		Driving.dash = nil
		boost, air = 1, 0
		return
	end
	if chassis.Anchored then
		Driving.dash = { info = info, speed = 0, boost = boost, boosting = false, sliding = 0, held = true }
		return
	end
	local lift = Driving.touch.lift
	if pressed(Enum.KeyCode.E, Enum.KeyCode.ButtonR1) then
		lift = 1
	elseif pressed(Enum.KeyCode.Q, Enum.KeyCode.ButtonL1) then
		lift = -1
	end
	local input: Drive.Input = {
		throttle = seat.ThrottleFloat,
		steer = seat.SteerFloat,
		lift = lift,
		boost = Driving.touch.boost or pressed(Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonB),
	}
	local frame = chassis.CFrame
	local step = math.min(dt, 1 / 20)
	local result = Drive.step(info, { frame = frame, velocity = chassis.AssemblyLinearVelocity, boost = boost, air = air }, input, feel(info, frame), step)
	-- Gravity is about to pull for one more frame; a boat in the sky ignores it.
	chassis.AssemblyLinearVelocity = result.velocity + (if info.mode == "air" then Vector3.new(0, Workspace.Gravity * step, 0) else Vector3.zero)
	chassis.AssemblyAngularVelocity = result.spin
	if air > 0.45 and result.grounded then
		Audio.play("land", 1.1)
	end
	boost, air = result.boost, result.air
	Driving.dash = { info = info, speed = math.abs(result.speed), boost = boost, boosting = result.boosting, sliding = result.sliding, held = false }
end

-- Drawing ------------------------------------------------------------------------------------

local function emitter(parent: BasePart, texture: string, color: Color3, size: number, life: number, speed: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture
	e.Color = ColorSequence.new(color)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(1, size) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(life * 0.6, life)
	e.Speed = NumberRange.new(speed * 0.5, speed)
	e.SpreadAngle = Vector2.new(28, 28)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-60, 60)
	e.EmissionDirection = Enum.NormalId.Top
	e.Rate = 0
	e.LightInfluence = 1
	e.Parent = parent
	return e
end

local function invisible(size: Vector3): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Transparency = 1
	p.Size = size
	p.Parent = stage
	return p
end

local function draw(model: Model)
	local chassis = model.PrimaryPart
	local info = Config.byId[(model:GetAttribute("Kind") :: string?) or ""]
	if not chassis or not info then
		return
	end
	local fx = invisible(Vector3.new(info.size.X, 0.3, 1))
	local item: Drawn = {
		model = model,
		chassis = chassis,
		info = info,
		shell = nil,
		look = "",
		turn = 0,
		steer = 0,
		lean = Vector3.zero,
		last = chassis.Position,
		speed = 0,
		honk = (model:GetAttribute("Honk") :: number?) or 0,
		fx = fx,
		dust = emitter(fx, SMOKE, Color3.fromRGB(196, 172, 138), 5, 1.1, 7),
		spray = emitter(fx, SMOKE, Color3.fromRGB(230, 244, 250), 4.4, 0.7, 14),
		flame = emitter(fx, SPARK, Color3.fromRGB(255, 176, 90), 1.5, 0.3, 10),
		lamps = {},
	}
	item.flame.LightEmission = 1
	drawn[model] = item
end

local function lookOf(model: Model): string
	return `{model:GetAttribute("Skin")}/{model:GetAttribute("Paint")}`
end

-- Makes its body, or a new one after a respray. The old one stays until that's ready.
local function shape(item: Drawn)
	local model, chassis = item.model, item.chassis
	local look = lookOf(model)
	item.look = look
	task.spawn(function()
		local shell = Coachwork.build(item.info.id, (model:GetAttribute("Skin") :: string?) or "", (model:GetAttribute("Paint") :: string?) or "sunset")
		if drawn[model] ~= item or item.look ~= look then
			shell.folder:Destroy()
			return
		end
		if item.shell then
			item.shell.folder:Destroy()
		end
		item.shell = shell
		for i, at in shell.shape.lamps do
			if i <= 2 and #item.lamps < 2 then
				local anchor = Instance.new("Attachment")
				anchor.Position = at
				anchor.Parent = chassis
				local lamp = Instance.new("SpotLight")
				lamp.Face = Enum.NormalId.Front
				lamp.Angle = 62
				lamp.Range = 58
				lamp.Brightness = 3
				lamp.Color = Color3.fromRGB(255, 238, 206)
				lamp.Enabled = false
				lamp.Parent = anchor
				table.insert(item.lamps, lamp)
			end
		end
		shell.folder.Parent = stage
	end)
end

local function erase(item: Drawn)
	drawn[item.model] = nil
	if item.shell then
		item.shell.folder:Destroy()
	end
	item.fx:Destroy()
end

local nextLook = 0

function Driving.step(dt: number)
	local now = os.clock()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	if now > nextLook then
		nextLook = now + 0.2
		local folder = Workspace:FindFirstChild("Vehicles")
		if folder then
			for _, model in folder:GetChildren() do
				if model:IsA("Model") and not drawn[model] then
					draw(model)
				end
			end
		end
		for _, item in table.clone(drawn) do
			if not item.model.Parent or not item.chassis.Parent then
				erase(item)
			elseif item.look ~= lookOf(item.model) then
				shape(item)
			end
		end
	end

	local parts: { BasePart }, frames: { CFrame } = {}, {}
	local dark = Lighting.ClockTime < 6.6 or Lighting.ClockTime > 17.8
	local low = State.profile ~= nil and (State.profile :: any).settings.lowfx
	for _, item in drawn do
		local frame = item.chassis.CFrame
		local moved = item.chassis.Position - item.last
		item.last = item.chassis.Position
		if moved.Magnitude > 40 then
			moved = Vector3.zero
		end
		local velocity = moved / math.max(dt, 1 / 240)
		local speed = velocity:Dot(frame.LookVector)
		local push = (speed - item.speed) / math.max(dt, 1 / 240)
		item.speed += (speed - item.speed) * (1 - math.exp(-12 * dt))
		local info = item.info
		local away = (camera.CFrame.Position - frame.Position).Magnitude
		local spin = -item.chassis.AssemblyAngularVelocity.Y
		item.steer += (math.clamp(spin / info.turn * 1.4, -1, 1) - item.steer) * (1 - math.exp(-10 * dt))
		local wheel = item.model:FindFirstChild("Wheel")
		local occupied = wheel ~= nil and wheel:IsA("VehicleSeat") and wheel.Occupant ~= nil
		if info.wheel > 0 then
			item.turn += item.speed * dt / info.wheel
		elseif occupied then
			item.turn += (6 + math.abs(item.speed) * 0.22) * dt
		end
		-- The body rolls out of corners and dips when braking.
		local swing = Vector3.new(math.clamp(push * 0.0006, -0.05, 0.05), 0, if info.mode == "land" then item.steer * math.clamp(math.abs(item.speed) / 90, 0, 1) * 0.07 else 0)
		item.lean = item.lean:Lerp(swing, 1 - math.exp(-7 * dt))
		if item.shell and away < 700 then
			local bob = if info.mode == "land" then 0 else math.sin(now * 1.9) * 0.16
			local body = frame * CFrame.new(0, bob, 0) * CFrame.Angles(item.lean.X, 0, item.lean.Z)
			Coachwork.pose(item.shell, info.id, frame, body, item.turn, item.steer, nil, parts, frames)
		end

		local fast = math.clamp((math.abs(item.speed) - 14) / 70, 0, 1)
		local floor = frame.Position.Y - info.ride
		local afloat = floor < Wilds.SEA + 1.6 and floor > Wilds.SEA - 3
		local close = away < 260 and not low
		item.fx.CFrame = frame * CFrame.new(0, -info.ride + 0.4, info.size.Z * 0.42)
		local slip = math.abs(velocity:Dot(frame.RightVector))
		local touching = math.abs(velocity.Y) < 22 and info.mode ~= "air"
		item.dust.Rate = if close and touching and not afloat then fast * 14 + math.clamp(slip - 8, 0, 30) * 1.2 else 0
		item.spray.Rate = if close and afloat then fast * 46 else 0
		local mine = Driving.dash
		local boosting = mine ~= nil and mine.boosting and (item.model:GetAttribute("Owner") :: number?) == Players.LocalPlayer.UserId
		item.flame.Rate = if boosting then 60 else 0
		for _, lamp in item.lamps do
			lamp.Enabled = dark and occupied and away < 400
		end
		local honk = (item.model:GetAttribute("Honk") :: number?) or 0
		if honk ~= item.honk then
			item.honk = honk
			if away < 220 then
				Audio.play("honk", if info.mode == "land" then 1 else 0.7)
			end
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end

	-- Speed you can feel: a wider view and a rush of air.
	local dash = Driving.dash
	local rush = if dash then dash.speed / 120 elseif Movement.gliding then 0.35 else 0
	local goal = 70 + rush * 13 + (if dash and dash.boosting then 6 else 0)
	fov += (goal - fov) * (1 - math.exp(-4 * dt))
	if math.abs(camera.FieldOfView - fov) > 0.05 then
		camera.FieldOfView = fov
	end
	local loud = State.profile ~= nil and (State.profile :: any).settings.sfx
	engine.Volume = if loud then math.clamp(rush, 0, 1) * 0.42 else 0
	engine.PlaybackSpeed = 0.6 + rush * 0.8
end

function Driving.start()
	stage = Instance.new("Folder")
	stage.Name = "Coachwork"
	stage.Parent = Workspace
	engine = Instance.new("Sound")
	engine.Name = "Rush"
	engine.SoundId = Sounds.wind
	engine.Looped = true
	engine.Volume = 0
	engine.Parent = stage
	engine:Play()
end

return Driving
