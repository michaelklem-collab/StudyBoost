--!strict
-- Being in there: the camera, walking, running, crouching, the torch, and how frightened
-- you are. Anything else that wants the camera borrows it through `Feel.take`.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Goals = require(Shared.Config.Goals)
local State = require(script.Parent.State)
local Audio = require(script.Parent.Audio)
local World = script.Parent.World
local Rooms = require(World.Rooms)
local Creatures = require(World.Creatures)

local Feel = {}

Feel.stamina = 1
Feel.crouched = false
Feel.running = false
Feel.fear = 0
Feel.wantRun = false -- the touch button

local WALK, RUN, CROUCH = 9, 15, 5
local player = Players.LocalPlayer
local noise = math.noise

local function parts(): (Humanoid?, BasePart?)
	local character = player.Character
	if not character then
		return nil, nil
	end
	return character:FindFirstChildOfClass("Humanoid"), character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Who has the camera ---------------------------------------------------------------------------

type Shot = (number, number) -> (CFrame, number?)
local ORDER = { "scare", "scene", "cams", "hide", "menu" }
local shots: { [string]: { fn: Shot, since: number } } = {}

function Feel.take(name: string, fn: Shot?)
	if fn then
		shots[name] = { fn = fn, since = os.clock() }
	else
		shots[name] = nil :: any
	end
end

function Feel.taken(): string?
	for _, name in ORDER do
		if shots[name] then
			return name
		end
	end
	return nil
end

-- Shaking ---------------------------------------------------------------------------------------

local shake = 0
function Feel.shake(power: number)
	if State.settings.shake then
		shake = math.min(1.6, math.max(shake, power * ({ 0.35, 0.7, 1 })[State.settings.intensity + 1]))
	end
end

-- The torch ---------------------------------------------------------------------------------------

local rig: Part
local beam: SpotLight
local spill: SpotLight
local glow: PointLight
local torchAt = CFrame.identity
local outUntil = 0

function Feel.torch(on: boolean)
	local run = State.run
	if on and run and run.challenges and run.challenges.blackout then
		State.changed:fire("notorch")
		return
	end
	if State.torch ~= on then
		State.set("torch", on)
		Net.event("Torch"):FireServer(on)
		Audio.play("click", nil, { volume = 0.8 })
	end
end

-- It stops working for a while. It always comes back.
function Feel.torchOut(seconds: number)
	outUntil = os.clock() + seconds
end

local function lightTorch(dt: number, eye: CFrame)
	-- Held in the right hand, and always a moment behind your eyes.
	torchAt = torchAt:Lerp(eye * CFrame.new(0.7, -0.75, 0.2), 1 - math.exp(-dt * 16))
	rig.CFrame = CFrame.new((eye * CFrame.new(0.7, -0.75, -0.3)).Position) * torchAt.Rotation
	local left = outUntil - os.clock()
	local power = if State.torch and not State.menu then 1 else 0
	if left > 0 then
		if State.settings.flashes then
			power *= if noise(os.clock() * 13, 8) > 0.12 then 0.55 else 0.02
		else
			power *= 0.12
		end
	end
	if Feel.fear > 0.55 and State.settings.flashes and left <= 0 then
		-- It doesn't like them any more than you do.
		power *= if noise(os.clock() * 7, 21) > 0.34 - Feel.fear * 0.2 then 0.35 else 1
	end
	local style = Goals.cosmeticById[(player:GetAttribute("Beam") :: string?) or "standard"] or Goals.cosmeticById.standard
	beam.Color, spill.Color = style.color, style.color
	beam.Brightness, spill.Brightness = 4.2 * power, 1.2 * power
	beam.Enabled, spill.Enabled = power > 0.01, power > 0.01
	beam.Shadows = State.quality() >= 2
	-- Just enough that you can always find the wall in front of you.
	glow.Brightness = if State.menu then 0 else 0.16 + State.settings.gamma * 0.6
end

-- Walking -----------------------------------------------------------------------------------------

local stride = 0
local sprintWait, spent = 0, false
local held: { [string]: boolean } = {}

local function step(root: BasePart)
	local quiet = if Feel.crouched then 0.25 elseif Feel.running then 1.15 else 0.7
	Audio.play(Rooms.step(root.Position), nil, { volume = quiet, pitch = if Feel.running then 1.12 else 1 })
end

local function walk(dt: number)
	local human, root = parts()
	if not human or not root then
		return
	end
	local moving = human.MoveDirection.Magnitude > 0.1
	local want = held.run or Feel.wantRun
	if want and moving and not Feel.crouched and not spent and State.free() then
		Feel.running = true
		Feel.stamina = math.max(0, Feel.stamina - dt / 7)
		sprintWait = 1
		if Feel.stamina <= 0 then
			spent = true
			Audio.play("breath_out", nil, { bus = "voice" })
		end
	else
		Feel.running = false
		sprintWait -= dt
		if sprintWait <= 0 then
			Feel.stamina = math.min(1, Feel.stamina + dt / 5)
		end
		if spent and Feel.stamina > 0.35 then
			spent = false
		end
	end
	local pace = if not State.free() then 0 elseif Feel.running then RUN elseif Feel.crouched then CROUCH else WALK
	human.WalkSpeed += (pace - human.WalkSpeed) * (1 - math.exp(-dt * 9))
	human.JumpHeight = if State.free() then 3 else 0
	local v = root.AssemblyLinearVelocity
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	if moving and speed > 1 and State.free() and human.FloorMaterial ~= Enum.Material.Air then
		stride += speed * dt
		if stride > (if Feel.running then 7.2 elseif Feel.crouched then 4.2 else 5.2) then
			stride = 0
			step(root)
		end
	else
		stride = math.min(stride, 3)
	end
end

function Feel.crouch(on: boolean)
	Feel.crouched = on
	State.changed:fire("crouch")
end

-- Everybody else ----------------------------------------------------------------------------------

type Other = { light: SpotLight?, neck: Motor6D?, rest: CFrame?, stride: number, character: Model? }
local others: { [Player]: Other } = {}

local function follow(dt: number)
	local q = State.quality()
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local head = character and character:FindFirstChild("Head")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if other == player or not head or not root or not head:IsA("BasePart") or not root:IsA("BasePart") then
			continue
		end
		local info = others[other]
		if not info or info.character ~= character then
			local fresh: Other = { light = nil, neck = nil, rest = nil, stride = 0, character = character }
			info = fresh
			others[other] = fresh
			local neck = (character :: Model):FindFirstChild("Neck", true)
			if neck and neck:IsA("Motor6D") then
				info.neck, info.rest = neck, neck.C0
			end
		end
		local pitch = math.clamp((other:GetAttribute("Pitch") :: number?) or 0, -1, 1)
		local neck, rest = info.neck, info.rest
		if neck and rest then
			-- R6 necks are turned on their side; R15 ones aren't.
			local r6 = math.abs(rest.UpVector.Y) < 0.5
			neck.C0 = rest * CFrame.Angles(if r6 then -pitch * 0.7 else pitch * 0.7, 0, 0)
		end
		local on = other:GetAttribute("Torch") == true
		if on and not info.light then
			local light = Instance.new("SpotLight")
			light.Name = "Torch"
			light.Face = Enum.NormalId.Front
			light.Angle = 54
			light.Range = 54
			light.Brightness = 2.6
			light.Parent = head
			info.light = light
		end
		if info.light then
			info.light.Enabled = on
			info.light.Shadows = q >= 3
			local style = Goals.cosmeticById[(other:GetAttribute("Beam") :: string?) or "standard"]
			info.light.Color = if style then style.color else Color3.new(1, 1, 1)
		end
		local v = root.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		if speed > 1.5 and speed < 40 then
			info.stride += speed * dt
			if info.stride > (if speed > 12 then 7.2 elseif speed < 6 then 4.2 else 5.2) then
				info.stride = 0
				Audio.play(Rooms.step(root.Position), root.Position - Vector3.new(0, 2.5, 0), { volume = if speed > 12 then 1.3 elseif speed < 6 then 0.3 else 0.8 })
			end
		end
	end
end

-- Every frame ---------------------------------------------------------------------------------------

local clean: CFrame? = nil -- the camera before we shook it
local low = 0
local walkPhase, walkAmount = 0, 0
local fov = 72

local function before()
	-- The default camera reads its own last CFrame. Give it back the one it made.
	if clean then
		Workspace.CurrentCamera.CFrame = clean
	end
end

local function after(dt: number)
	local camera = Workspace.CurrentCamera
	local name = Feel.taken()
	local target = 72
	local at: CFrame
	if name then
		clean = nil
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			camera.CameraType = Enum.CameraType.Scriptable
		end
		local shot = shots[name]
		local cf, view = shot.fn(os.clock() - shot.since, dt)
		at = cf
		target = view or 60
		fov = target
	else
		if camera.CameraType ~= Enum.CameraType.Custom then
			camera.CameraType = Enum.CameraType.Custom
			local human = parts()
			if human then
				camera.CameraSubject = human
			end
		end
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		at = camera.CFrame
		clean = at
		low += ((if Feel.crouched then 1.5 else 0) - low) * (1 - math.exp(-dt * 10))
		at = CFrame.new(0, -low, 0) * at
		local human, root = parts()
		local speed = 0
		if human and root then
			local v = root.AssemblyLinearVelocity
			speed = Vector3.new(v.X, 0, v.Z).Magnitude
		end
		local amount = if State.settings.bob and State.free() then math.clamp(speed / 15, 0, 1) else 0
		walkAmount += (amount - walkAmount) * (1 - math.exp(-dt * 6))
		walkPhase += dt * (4 + speed * 0.42)
		at *= CFrame.new(math.sin(walkPhase) * 0.07 * walkAmount, math.abs(math.cos(walkPhase)) * 0.11 * walkAmount, 0) * CFrame.Angles(0, 0, math.sin(walkPhase) * 0.006 * walkAmount)
		-- Standing still, you can feel yourself breathing.
		at *= CFrame.Angles(math.sin(os.clock() * 1.3) * 0.0025, 0, 0)
		target = 72 + (if Feel.running then 5 else 0) - Feel.fear * 5
		fov += (target - fov) * (1 - math.exp(-dt * 6))
	end
	if shake > 0.004 then
		local t = os.clock() * 24
		at *= CFrame.Angles(noise(t, 1) * 0.07 * shake, noise(t, 2) * 0.07 * shake, noise(t, 3) * 0.09 * shake)
		shake *= math.exp(-dt * 3.4)
	end
	camera.CFrame = at
	camera.FieldOfView = fov
	lightTorch(dt, at)
end

local lastPitch, pitchAt = 0, 0
local function report()
	local now = os.clock()
	if now - pitchAt > 0.13 and not Feel.taken() then
		local pitch = math.asin(math.clamp(Workspace.CurrentCamera.CFrame.LookVector.Y, -1, 1))
		if math.abs(pitch - lastPitch) > 0.05 then
			pitchAt, lastPitch = now, pitch
			Net.unreliable("Look"):FireServer(pitch)
		end
	end
end

local breathAt = 0
local function dread(dt: number)
	local kind, far = Creatures.nearest(Workspace.CurrentCamera.CFrame.Position)
	local want = 0
	-- Nothing gives the Silent Man away except the quiet.
	if kind and kind ~= "silent" and kind ~= "friend" and State.run then
		want = math.clamp(1 - (far - 6) / (if kind == "crawler" then 40 else 22), 0, 1)
	end
	if State.held then
		want = 0
	end
	Feel.fear += (want - Feel.fear) * (1 - math.exp(-dt * (if want > Feel.fear then 2 else 0.5)))
	Audio.heart(math.max(Feel.fear, if Feel.stamina < 0.3 and State.run then 0.3 else 0))
	if (Feel.fear > 0.5 or Feel.stamina < 0.25) and os.clock() > breathAt and State.run then
		breathAt = os.clock() + 4.5
		Audio.play("breath_scared", nil, { bus = "voice", volume = 0.6 })
	end
end

local KEYS: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.LeftShift] = "run",
	[Enum.KeyCode.RightShift] = "run",
	[Enum.KeyCode.ButtonL3] = "run",
	[Enum.KeyCode.ButtonL2] = "run",
}

function Feel.start()
	rig = Instance.new("Part")
	rig.Name = "Torch"
	rig.Anchored = true
	rig.CanCollide, rig.CanQuery, rig.CanTouch, rig.CastShadow = false, false, false, false
	rig.Transparency = 1
	rig.Size = Vector3.new(0.2, 0.2, 0.2)
	beam = Instance.new("SpotLight")
	beam.Face, beam.Angle, beam.Range = Enum.NormalId.Front, 54, 60
	spill = Instance.new("SpotLight")
	spill.Face, spill.Angle, spill.Range, spill.Shadows = Enum.NormalId.Front, 120, 30, false
	glow = Instance.new("PointLight")
	glow.Range, glow.Shadows, glow.Color = 15, false, Color3.fromRGB(190, 206, 220)
	for _, light: any in { beam, spill, glow } do
		light.Parent = rig
	end
	rig.Parent = Workspace

	UserInputService.InputBegan:Connect(function(input, used)
		if used then
			return
		end
		local name = KEYS[input.KeyCode]
		if name then
			held[name] = true
		elseif input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonY then
			if not State.menu and State.panel == nil and not State.held then
				Feel.torch(not State.torch)
			end
		elseif input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.ButtonB then
			if State.free() then
				Feel.crouch(not Feel.crouched)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local name = KEYS[input.KeyCode]
		if name then
			held[name] = false
		end
	end)
	local function sensitivity()
		UserInputService.MouseDeltaSensitivity = State.settings.look * 2
	end
	sensitivity()
	State.changed:connect(function(what: string)
		if what == "settings" then
			sensitivity()
		end
	end)
	player:GetAttributeChangedSignal("Torch"):Connect(function()
		-- The server has the last word (it won't light one during No Torch).
		State.set("torch", player:GetAttribute("Torch") == true)
	end)
	Players.PlayerRemoving:Connect(function(other)
		others[other] = nil
	end)
	local first = Enum.RenderPriority.Camera.Value
	RunService:BindToRenderStep("FeelBefore", first - 1, before)
	RunService:BindToRenderStep("FeelAfter", first + 1, after)
	RunService.Heartbeat:Connect(function(dt)
		walk(dt)
		follow(dt)
		dread(dt)
		report()
	end)
end

return Feel
