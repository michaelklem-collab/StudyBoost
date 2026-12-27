-- A bot: a real client VM, plus just enough physics to walk, fall and fly.
-- The ground is flat islets and flat islands; walls and slopes are not simulated.

local roblox = require("@lune/roblox")
local Mock = require("./mock")
local Vector3, CFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum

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
	return 120 -- home islands all sit at this height
end

function Bot:step(dt: number)
	local root = self:root()
	if not root or root.Anchored then
		return
	end
	local humanoid = self.player.Character.Humanoid
	local velocity = root.AssemblyLinearVelocity
	local at = root.Position
	local flying = self.vm.player and velocity.Y > 1
	if self.goal and not flying then
		local offset = Vector3.new(self.goal.X - at.X, 0, self.goal.Z - at.Z)
		velocity = if offset.Magnitude > 0.8 then offset.Unit * self.speed + Vector3.new(0, velocity.Y, 0) else Vector3.new(0, velocity.Y, 0)
	end
	local gravity = Mock.game.Workspace.Gravity
	velocity -= Vector3.new(0, gravity * dt, 0)
	local to = at + velocity * dt
	local floor = self:ground(at - Vector3.new(0, 3, 0)) + 3
	if to.Y <= floor and at.Y >= floor - 1.6 then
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
end
function Bot.add(bot: any): any
	table.insert(bots, bot)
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
