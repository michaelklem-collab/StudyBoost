-- A bot: a real client VM, plus just enough physics to walk, fall and fly.
-- The ground is flat islets, flat islands, and the real shape of the land below them;
-- walls, trees and buildings are not simulated.

local roblox = require("@lune/roblox")
local Mock = require("./mock")
local Vector3, CFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum

local Pilot = require("./pilot")

local Bot = {}
Bot.__index = Bot

function Bot.server(path: string): any
	return Mock.module(Mock.server, "ServerScriptService/Server/" .. path)
end

function Bot.join(id: number, name: string, withClient: boolean?, joinData: any?): any
	local self = setmetatable({}, Bot) :: any
	self.vm = Mock.join(id, name, withClient, joinData)
	self.player = self.vm.player
	self.goal = nil
	self.speed = 22
	self.landed = 0
	return self
end

function Bot:client(path: string): any
	return Mock.module(self.vm, "StarterPlayer/Client/" .. path)
end

function Bot:profile(): any
	return Bot.server("Services/Data").get(self.player)
end

function Bot:rift(): any
	return Bot.server("Services/Rifts").of(self.player)
end

function Bot:root(): any
	local character = self.player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

function Bot:pos(): any
	return self:root().Position
end

function Bot:put(at: any)
	self.player.Character:PivotTo(CFrame.new(at))
	self:root().AssemblyLinearVelocity = Vector3.zero
end

-- Sends a request as this client would, and waits for the answer.
function Bot:ask(name: string, ...): any
	local reply
	local args = table.pack(...)
	Mock.as(self.vm, function()
		reply = Mock.game.ReplicatedStorage.Net:FindFirstChild(name):InvokeServer(table.unpack(args, 1, args.n))
	end)
	for _ = 1, 60 do
		if reply then
			break
		end
		Bot.run(1 / 30)
	end
	return reply
end

function Bot:fire(name: string, ...)
	local args = table.pack(...)
	Mock.as(self.vm, function()
		Mock.game.ReplicatedStorage.Net:FindFirstChild(name):FireServer(table.unpack(args, 1, args.n))
	end)
end

function Bot:ground(at: any): number
	local rift = self:rift()
	if rift and math.abs(at.X - rift.origin.X) < 780 then
		local best = -math.huge
		for _, islet in rift.layout.islets do
			local offset = at - (rift.origin + islet.pos)
			if not rift.gone[islet.id] and offset.X ^ 2 + offset.Z ^ 2 < islet.radius ^ 2 and offset.Y > -0.5 then
				best = math.max(best, rift.origin.Y + islet.pos.Y)
			end
		end
		for _, bridge in rift.layout.bridges do
			local a, b = rift.origin + bridge.a, rift.origin + bridge.b
			local along = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
			local t = Vector3.new(at.X - a.X, 0, at.Z - a.Z):Dot(along) / along:Dot(along)
			if t >= 0 and t <= 1 and not rift.gone[bridge.to] then
				local on = a:Lerp(b, t)
				if (Vector3.new(at.X - on.X, 0, at.Z - on.Z)).Magnitude < 4 and at.Y > on.Y - 1.5 then
					best = math.max(best, on.Y)
				end
			end
		end
		return best
	end
	return self:world(at)
end

-- Outside the rifts: an island or the town at height 120 if one is overhead or underfoot,
-- else the land far below.
function Bot:world(at: any): number
	if at.Y > 110 or Mock.skyOnly then
		if Vector3.new(at.X, 0, at.Z).Magnitude < 150 then
			return 120
		end
		for _, info in Mock.game.ReplicatedStorage.Islands:GetChildren() do
			local center = info:GetAttribute("Center")
			if center and Vector3.new(at.X - center.X, 0, at.Z - center.Z).Magnitude < 46 then
				return 120
			end
		end
	end
	return (Pilot.surface(Bot.lands(), at.X, at.Z))
end

function Bot.lands(): any
	return { Land = Bot.shared("Lib/Land"), Wilds = Bot.shared("Config/Wilds"), Drive = Bot.shared("Lib/Drive"), Courses = Bot.shared("Lib/Courses") }
end

function Bot.shared(path: string): any
	return Mock.module(Mock.server, "ReplicatedStorage/Shared/" .. path)
end

-- What rays hit. Only what is straight below matters to the game's own checks.
function Bot.surface(origin: any, reach: any, water: boolean): (any, any, any)
	if math.abs(reach.X) + math.abs(reach.Z) > 0.01 or reach.Y >= 0 then
		return nil, nil, nil
	end
	local modules = Bot.lands()
	local height, wet, land = Pilot.surface(modules, origin.X, origin.Z)
	if wet and not water then
		height, wet = land.h, false
	end
	if height > origin.Y + 0.01 or height < origin.Y + reach.Y then
		return nil, nil, nil
	end
	local material = if wet then Enum.Material.Water elseif land.road < 11 then Enum.Material.Asphalt else Enum.Material.Grass
	return Vector3.new(origin.X, height, origin.Z), if land.bridge then Vector3.yAxis else modules.Land.up(origin.X, origin.Z), material
end

function Bot:humanoid(): any
	return self.player.Character:FindFirstChild("Humanoid")
end

-- The car this bot is driving.
function Bot:car(): any
	local seat = self:humanoid().SeatPart
	return seat and seat.ClassName == "VehicleSeat" and seat.Parent.PrimaryPart or nil
end

-- Hands on the wheel: aims at a point, as a player with a stick would.
function Bot:steer(target: any)
	local chassis = self:car()
	local info = Bot.shared("Config/Vehicles").byId[chassis.Parent:GetAttribute("Kind")]
	local input = Pilot.input(info, chassis.CFrame, chassis.AssemblyLinearVelocity, target)
	local seat = Mock.data(self:humanoid().SeatPart).props
	seat.ThrottleFloat, seat.SteerFloat = input.throttle, input.steer
	local touch = self:client("World/Driving").touch
	touch.lift, touch.boost = input.lift, input.boost
end

-- A frame of physics for a car: gravity, moving, turning, and not sinking into the land.
function Bot:roll(chassis: any, dt: number)
	if not chassis.Anchored then
		local velocity = chassis.AssemblyLinearVelocity - Vector3.new(0, Mock.game.Workspace.Gravity * dt, 0)
		local spin = chassis.AssemblyAngularVelocity
		local turned = chassis.CFrame.Rotation
		if spin.Magnitude > 1e-4 then
			turned = CFrame.fromAxisAngle(spin.Unit, spin.Magnitude * dt) * turned
		end
		local to = chassis.Position + velocity * dt
		local _, wet, land = Pilot.surface(Bot.lands(), to.X, to.Z)
		local floor = (if wet then land.h else (Pilot.surface(Bot.lands(), to.X, to.Z))) + chassis.Size.Y / 2
		if to.Y < floor then
			to = Vector3.new(to.X, floor, to.Z)
			velocity = Vector3.new(velocity.X, math.max(0, velocity.Y), velocity.Z)
		end
		chassis.AssemblyLinearVelocity = velocity
		chassis.Parent:PivotTo(CFrame.new(to) * turned)
	end
	for _, name in { "Wheel", "Guest" } do
		local seat = chassis.Parent:FindFirstChild(name)
		if seat.Occupant then
			seat.Occupant.Parent:PivotTo(seat.CFrame * CFrame.new(0, 1.6, 0))
		end
	end
end

local function flat(v: any): any
	return Vector3.new(v.X, 0, v.Z)
end

function Bot:step(dt: number)
	local root = self:root()
	if not root or root.Anchored then
		return
	end
	local humanoid = self.player.Character.Humanoid
	if humanoid.SeatPart then
		if self:car() then
			self:roll(self:car(), dt)
		end
		return
	end
	local way = if self.goal then flat(self.goal - root.Position) else Vector3.zero
	Mock.data(humanoid).props.MoveDirection = if way.Magnitude > 0.8 then way.Unit else Vector3.zero
	local gliding = self.gliding and self.gliding.gliding
	local velocity = root.AssemblyLinearVelocity
	local at = root.Position
	local flying = self.vm.player and velocity.Y > 1
	if self.goal and not flying and not gliding and not self.sliding then
		local offset = Vector3.new(self.goal.X - at.X, 0, self.goal.Z - at.Z)
		velocity = if offset.Magnitude > 0.8 then offset.Unit * self.speed + Vector3.new(0, velocity.Y, 0) else Vector3.new(0, velocity.Y, 0)
	end
	local gravity = Mock.game.Workspace.Gravity
	velocity -= Vector3.new(0, gravity * dt, 0)
	local to = at + velocity * dt
	local floor = self:ground(at - Vector3.new(0, 3, 0)) + 3
	if to.Y <= floor and at.Y >= floor - (if at.Y < 60 then 9 else 1.6) then -- hillsides are walked up
		to = Vector3.new(to.X, floor, to.Z)
		velocity = Vector3.new(velocity.X, 0, velocity.Z)
		Mock.data(humanoid).props.FloorMaterial = Enum.Material.Grass
		self.landed += 1
	else
		Mock.data(humanoid).props.FloorMaterial = Enum.Material.Air
	end
	root.AssemblyLinearVelocity = velocity
	self.player.Character:PivotTo(root.CFrame.Rotation + to)
end

local bots: { any } = {}
function Bot.reset(...)
	bots = { ... }
	Mock.surface = Bot.surface
end
function Bot.add(bot: any): any
	table.insert(bots, bot)
	bot.gliding = Mock.game.StarterPlayer:FindFirstChild("Client") and bot.vm.env and bot:client("World/Movement")
	return bot
end

-- Runs the world, with every bot moving. `think` runs once a frame.
function Bot.run(seconds: number, think: (() -> ())?)
	Mock.run(seconds, function(dt)
		if think then
			think()
		end
		for _, bot in bots do
			bot:step(dt)
		end
	end)
end

-- Runs until something is true, or fails.
function Bot.untilTrue(what: string, seconds: number, test: () -> any, think: (() -> ())?): number
	local waited = 0
	while not test() do
		Bot.run(1 / 30, think)
		waited += 1 / 30
		if waited > seconds then
			error(`gave up after {seconds}s waiting for: {what}`, 2)
		end
	end
	return waited
end

return Bot
