--!strict
-- Everything that throws the local player around: launch pads, bouncy things, waves,
-- knocks and slime floors. Clients own their character's physics, so this has to
-- happen here; the server only checks that where you end up is believable.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Formulas = require(Shared.Lib.Formulas)
local Signal = require(Shared.Lib.Signal)
local Audio = require(script.Parent.Parent.Audio)
local State = require(script.Parent.Parent.State)
local Fx = require(script.Parent.Fx)

local Movement = {}

type Flight = { from: Vector3, arc: Formulas.Arc, gravity: number, t: number }

local player = Players.LocalPlayer
local flight: Flight? = nil
local shove: { velocity: Vector3, left: number }? = nil
local quietUntil = 0 -- no second bounce until this time

-- Set while the slime floor event runs: every landing bounces this hard.
Movement.floorBounce = 0
-- Studs per second of sideways pull, for the gravity event.
Movement.drift = Vector3.zero
-- True while the local player's wing is out.
Movement.gliding = false
Movement.glideStarted = Signal.new() :: Signal.Signal<number>

function Movement.root(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

function Movement.humanoid(): Humanoid?
	local character = player.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

function Movement.cancel()
	flight = nil
	shove = nil
	Movement.gliding = false
end

local function up(root: BasePart, power: number)
	-- Same height whatever gravity is doing today.
	local speed = power * math.sqrt(Workspace.Gravity / 196.2)
	root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, speed, root.AssemblyLinearVelocity.Z)
	local humanoid = Movement.humanoid()
	if humanoid then
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
	quietUntil = os.clock() + 0.25
end
Movement.up = up

-- Throws the player so they land on `target`.
function Movement.launch(target: Vector3)
	local root = Movement.root()
	if not root then
		return
	end
	local gravity = 196.2
	flight = { from = root.Position, arc = Formulas.arc(root.Position, target + Vector3.new(0, 3.5, 0), gravity, 14), gravity = gravity, t = 0 }
	shove = nil
	local humanoid = Movement.humanoid()
	if humanoid then
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
	Audio.play("bounce", 0.8)
	Fx.ring(root.Position - Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 226, 110), 9, 0.4)
end

-- A push that the player's own steering can't immediately cancel.
function Movement.knock(velocity: Vector3, seconds: number)
	local root = Movement.root()
	if root and not root.Anchored then
		flight = nil
		shove = { velocity = Vector3.new(velocity.X, 0, velocity.Z), left = seconds }
		root.AssemblyLinearVelocity = velocity
		local humanoid = Movement.humanoid()
		if humanoid then
			humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		end
	end
end

-- Pure: the velocity that keeps a flight on its arc, correcting any drift. The last
-- step goes exactly to the landing spot, however long the frame was.
function Movement.flightVelocity(from: Vector3, arc: Formulas.Arc, gravity: number, t: number, position: Vector3, dt: number): Vector3
	if t >= arc.seconds then
		local landing = Formulas.arcAt(from, arc, gravity, arc.seconds)
		return (landing - position) / dt
	end
	local wanted, velocity = Formulas.arcAt(from, arc, gravity, t)
	return velocity + (wanted - position) * 8
end

local slide: Vector3? = nil -- how we're moving across ice

-- Which of these flat discs we're standing on, if any.
local function standingOn(tag: string, feet: Vector3): BasePart?
	for _, thing in CollectionService:GetTagged(tag) do
		if thing:IsA("BasePart") then
			local offset = feet - thing.Position
			if math.abs(offset.Y) < 1.6 and Vector3.new(offset.X, 0, offset.Z).Magnitude < ((thing:GetAttribute("Radius") :: number?) or 4) then
				return thing
			end
		end
	end
	return nil
end

-- Ice keeps you going the way you were going, only faster.
local function skate(root: BasePart, humanoid: Humanoid, dt: number)
	local flat = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	if State.rift == nil or humanoid.FloorMaterial == Enum.Material.Air or not standingOn("Ice", root.Position - Vector3.new(0, 2.8, 0)) then
		slide = nil
		return
	end
	local way = humanoid.MoveDirection * humanoid.WalkSpeed * 1.75
	local now = (slide or flat):Lerp(way, 1 - math.exp(-1.7 * dt))
	slide = now
	root.AssemblyLinearVelocity = Vector3.new(now.X, root.AssemblyLinearVelocity.Y, now.Z)
end

local function triggers(root: BasePart)
	local feet = root.Position - Vector3.new(0, 2.8, 0)
	if State.rift and standingOn("Boost", feet) then
		local way = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
		way = if way.Magnitude > 4 then way.Unit else root.CFrame.LookVector * Vector3.new(1, 0, 1)
		if way.Magnitude > 0.1 then
			Movement.knock(way.Unit * 78 + Vector3.new(0, 48, 0), 0.5)
			quietUntil = os.clock() + 0.7
			Audio.play("swoosh", 1.5)
			Fx.ring(feet, Color3.fromRGB(64, 224, 255), 9, 0.4)
			return
		end
	end
	for _, pad in CollectionService:GetTagged("Launch") do
		if pad:IsA("BasePart") then
			local offset = feet - pad.Position
			local radius = (pad:GetAttribute("Radius") :: number?) or 3
			if math.abs(offset.Y) < 3 and Vector3.new(offset.X, 0, offset.Z).Magnitude < radius then
				Movement.launch(pad:GetAttribute("Target") :: Vector3)
				quietUntil = os.clock() + 0.6
				return
			end
		end
	end
	for _, thing in CollectionService:GetTagged("Bouncy") do
		if thing:IsA("BasePart") and root.AssemblyLinearVelocity.Y < 6 then
			local offset = feet - thing.Position
			local radius = (thing:GetAttribute("Radius") :: number?) or 4
			if offset.Y > -1 and offset.Y < 3 and Vector3.new(offset.X, 0, offset.Z).Magnitude < radius then
				local extra = if State.rift then State.rift.bounce else 1
				up(root, ((thing:GetAttribute("Power") :: number?) or 90) * extra)
				Audio.play("bounce", 1 + math.random() * 0.2)
				return
			end
		end
	end
end

-- Gliding --------------------------------------------------------------------------------

local GLIDE_SPEED, GLIDE_SINK = 56, 17
local folded = false -- tucked in on purpose, for a dive
local nextJump, lastJump = 0, 0
local falling = 0
-- How the wing is carrying us. Kept here instead of read back, as gravity and the walk pull at it.
local wind, sinking = Vector3.zero, 0
local below = RaycastParams.new()
below.IgnoreWater = false
below.RespectCanCollide = true
below.CollisionGroup = "People"

-- How far down the ground (or the water) is.
local function drop(root: BasePart): number
	local hit = Workspace:Raycast(root.Position, Vector3.new(0, -800, 0), below)
	return if hit then root.Position.Y - hit.Position.Y else 800
end

local function canGlide(): boolean
	return State.rift == nil and State.profile ~= nil and State.profile.tutorial > 0
end

local function open(root: BasePart)
	folded = false
	wind = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	sinking = root.AssemblyLinearVelocity.Y
	Movement.gliding = true
	Movement.glideStarted:fire(os.clock())
	Audio.play("swoosh", 0.8)
end

-- In a vehicle, driving or not.
function Movement.riding(): boolean
	local humanoid = Movement.humanoid()
	return humanoid ~= nil and humanoid.Sit and humanoid.SeatPart ~= nil
end

-- Jumping in mid-air opens the wing, or folds it to dive. Roblox repeats the request for
-- as long as the button is held, and only the first of those is a press.
function Movement.jumped()
	local root, humanoid = Movement.root(), Movement.humanoid()
	local now = os.clock()
	local held = now - lastJump < 0.2
	lastJump = now
	if held then
		return
	end
	if not root or not humanoid or humanoid.Sit or not canGlide() or now < nextJump or humanoid.FloorMaterial ~= Enum.Material.Air then
		return
	end
	if Movement.gliding then
		Movement.gliding = false
		folded = true
		nextJump = now + 0.4
	elseif root.AssemblyLinearVelocity.Y < 0 and drop(root) > 12 then
		nextJump = now + 0.4
		open(root)
	end
end

local function glide(root: BasePart, humanoid: Humanoid, dt: number)
	local onFoot = humanoid.FloorMaterial ~= Enum.Material.Air or humanoid:GetState() == Enum.HumanoidStateType.Swimming
	if onFoot or not canGlide() then
		if Movement.gliding then
			Movement.gliding = false
			Fx.ring(root.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(226, 214, 188), 7, 0.4)
		end
		folded = false
		falling = 0
		return
	end
	local velocity = root.AssemblyLinearVelocity
	falling = if velocity.Y < -48 then falling + dt else 0
	if not Movement.gliding then
		-- A long fall opens it by itself, and so does the ground coming up after a dive.
		if (falling > 0.2 and not folded and drop(root) > 24) or (folded and velocity.Y < -60 and drop(root) < 55) then
			open(root)
		else
			return
		end
	end
	local move = humanoid.MoveDirection * Vector3.new(1, 0, 1)
	local facing = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	facing = if facing.Magnitude > 0.05 then facing.Unit else -Vector3.zAxis
	local way = if move.Magnitude > 0.1 then move.Unit else facing
	-- Pulling back slows it down, for landing on something small.
	local pace = if move.Magnitude > 0.1 and move.Unit:Dot(facing) < -0.4 then GLIDE_SPEED * 0.4 else GLIDE_SPEED
	if (velocity * Vector3.new(1, 0, 1)).Magnitude < wind.Magnitude * 0.4 then
		wind *= 0.6 -- flew into something
	end
	wind = wind:Lerp(way * pace, 1 - math.exp(-2.6 * dt))
	sinking += (-GLIDE_SINK - sinking) * (1 - math.exp(-5 * dt))
	root.AssemblyLinearVelocity = Vector3.new(wind.X, sinking + Workspace.Gravity * dt * 0.5, wind.Z)
end

-- Runs before physics each frame.
function Movement.step(dt: number)
	local root = Movement.root()
	local humanoid = Movement.humanoid()
	if not root or not humanoid or root.Anchored or humanoid.Health <= 0 then
		flight = nil
		shove = nil
		Movement.gliding = false
		return
	end
	local now = os.clock()
	if humanoid.Sit then
		flight = nil
		shove = nil
		Movement.gliding = false
		return
	end
	if flight then
		flight.t += dt
		if flight.t - dt >= flight.arc.seconds then
			flight = nil
			root.AssemblyLinearVelocity = Vector3.new(0, -20, 0)
			quietUntil = now + 0.5
		else
			root.AssemblyLinearVelocity = Movement.flightVelocity(flight.from, flight.arc, flight.gravity, flight.t, root.Position, dt)
		end
		return
	end
	if shove then
		shove.left -= dt
		root.AssemblyLinearVelocity = shove.velocity + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
		if shove.left <= 0 then
			shove = nil
		end
	end
	if Movement.drift.Magnitude > 0 and humanoid.FloorMaterial == Enum.Material.Air then
		root.CFrame += Movement.drift * dt
	end
	if now > quietUntil then
		if Movement.floorBounce > 0 and humanoid.FloorMaterial ~= Enum.Material.Air then
			up(root, Movement.floorBounce * (0.85 + math.random() * 0.4))
			Audio.play("bounce", 0.9 + math.random() * 0.5)
			Fx.ring(root.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(150, 255, 120), 6, 0.35)
			return
		end
		triggers(root)
	end
	if not shove then
		skate(root, humanoid, dt)
		glide(root, humanoid, dt)
	end
end

function Movement.start()
	Net.event("Knock").OnClientEvent:Connect(function(velocity: Vector3, why: string)
		if why == "boop" or why == "dance" then
			local root = Movement.root()
			if root and not root.Anchored then
				up(root, velocity.Y)
			end
			Audio.play("boop", 1.2)
		else
			Movement.knock(velocity, 0.5)
			Audio.play("splat")
			Fx.shake(2)
		end
	end)
	Net.event("Teleporting").OnClientEvent:Connect(Movement.cancel)
	UserInputService.JumpRequest:Connect(Movement.jumped)
end

return Movement
