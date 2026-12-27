--!strict
-- Everything that throws the local player around: launch pads, bouncy things, waves,
-- knocks and slime floors. Clients own their character's physics, so this has to
-- happen here; the server only checks that where you end up is believable.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Formulas = require(Shared.Lib.Formulas)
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

local function triggers(root: BasePart)
	local feet = root.Position - Vector3.new(0, 2.8, 0)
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

-- Runs before physics each frame.
function Movement.step(dt: number)
	local root = Movement.root()
	local humanoid = Movement.humanoid()
	if not root or not humanoid or root.Anchored or humanoid.Health <= 0 then
		flight = nil
		shove = nil
		return
	end
	local now = os.clock()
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
end

function Movement.start()
	Net.event("Knock").OnClientEvent:Connect(function(velocity: Vector3, why: string)
		if why == "boop" then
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
end

return Movement
