-- A player who can see where they're going. Walks at walking speed over the real parts,
-- opens doors by using their prompts, and presses the same things a person would.

local roblox = require("@lune/roblox")
local V3, CF = roblox.Vector3, roblox.CFrame
local Mock = require("./mock")
local Space = require("./space")

local Bot = {}
Bot.__index = Bot

local spaces = {} :: { [any]: any }
function Bot.space(model: any, fresh: boolean?): any
	local kept = spaces[model]
	if not kept or fresh or Mock.now() - kept.at > 6 then
		kept = Space.new(model)
		table.clear(spaces)
		spaces[model] = kept
	end
	return kept
end

function Bot.install()
	table.clear(spaces)
	Mock.surface = function(origin, reach)
		-- Whichever level this is happening in.
		for _, folder in Mock.game.Workspace:GetChildren() do
			for _, model in if folder.ClassName == "Folder" then folder:GetChildren() else { folder } do
				if model.ClassName == "Model" and Mock.levels[model] then
					local from = Mock.levels[model]
					if math.abs(origin.X - from.X) < 500 then
						return Bot.space(model):ray(origin, reach)
					end
				end
			end
		end
		return nil
	end
end
Mock.levels = setmetatable({}, { __mode = "k" })

function Bot.new(vm: any): any
	return setmetatable({ vm = vm, player = vm.player, speed = 9, path = nil, facing = V3.new(0, 0, -1), stuck = 0, log = {} }, Bot)
end

function Bot.run(self: any): any
	return Mock.module(Mock.server, "ServerScriptService/Server/Services/Crews").runOf(self.player)
end

function Bot.root(self: any): any
	return self.player.Character and self.player.Character.HumanoidRootPart
end

function Bot.level(self: any): any
	local run = self:run()
	local level = run and run.level
	if level then
		Mock.levels[level.model] = level.origin
	end
	return level
end

-- Puts them somewhere, the way the game itself would.
function Bot.move(self: any, to: any)
	Mock.as(Mock.server, function()
		Mock.module(Mock.server, "ServerScriptService/Server/Services/Bodies").place(self.player, to)
	end)
end

function Bot.press(self: any, id: string): boolean
	local level = self:level()
	local use = level.uses[id]
	if not use or not use.prompt.Enabled then
		return false
	end
	if (use.anchor.Position - self:root().Position).Magnitude > use.prompt.MaxActivationDistance + 0.5 then
		return false
	end
	Mock.as(Mock.server, function()
		use.prompt.Triggered:fire(self.player)
	end)
	return true
end

-- One step of walking. True once within `near` of `goal`.
function Bot.step(self: any, goal: any, near: number, dt: number): boolean
	local root = self:root()
	local level = self:level()
	if not root or not level then
		return false
	end
	if root.Anchored then
		self.path = nil
		return false
	end
	local at = root.Position
	local flat = V3.new(goal.X - at.X, 0, goal.Z - at.Z)
	if flat.Magnitude < near then
		self.path = nil
		self.facing = if flat.Magnitude > 0.2 then flat.Unit else self.facing
		root.CFrame = CF.lookAt(at, at + self.facing)
		return true
	end
	if Mock.now() < (self.idle or 0) then
		return false
	end
	if not self.path or self.goal ~= goal or #self.path == 0 or Mock.now() > self.replan then
		local b = { x0 = math.huge, x1 = -math.huge, z0 = math.huge, z1 = -math.huge, y = level.origin.Y }
		for _, room in level.order do
			b.x0, b.x1 = math.min(b.x0, level.origin.X + room.x), math.max(b.x1, level.origin.X + room.x + room.w)
			b.z0, b.z1 = math.min(b.z0, level.origin.Z + room.z), math.max(b.z1, level.origin.Z + room.z + room.d)
		end
		local space = Bot.space(level.model, true)
		self.path = space:path(at, goal, math.max(near - 0.6, 0.8), function(box)
			-- A closed door is only in the way if it's locked.
			local leaf = box.item.Parent
			if leaf and leaf.Name == "Leaf" then
				for _, door in level.doors do
					if door.model == leaf.Parent then
						return not door.locked or (door.key ~= nil and self:run():has(door.key))
					end
				end
			end
			return false
		end, b)
		self.goal = goal
		self.replan = Mock.now() + 4
		if not self.path then
			self.lost = (self.lost or 0) + 1
			self.idle = Mock.now() + 2
			return false
		end
		self.lost = 0
	end
	-- Doors ahead.
	for id, door in level.doors do
		if not door.open and door.kind ~= "shutter" and (door.at - at).Magnitude < 7.5 then
			for i = 1, math.min(5, #self.path) do
				if (V3.new(door.at.X, 0, door.at.Z) - V3.new(self.path[i].X, 0, self.path[i].Z)).Magnitude < 2.6 then
					if Mock.now() > (self.doorAt or 0) then
						self.doorAt = Mock.now() + 0.8
						self:press("door:" .. id)
					end
					break
				end
			end
		end
	end
	local left = self.speed * dt
	local space = Bot.space(level.model)
	while left > 0 and self.path[1] do
		local to = V3.new(self.path[1].X, at.Y, self.path[1].Z)
		local way = to - at
		local go = math.min(left, way.Magnitude)
		local next = if way.Magnitude > 0.01 then at + way.Unit * go else to
		if not space:free(next.X, next.Z, level.origin.Y, 0.8) and space:free(at.X, at.Z, level.origin.Y, 0.8) then
			break -- waiting for a door
		end
		if way.Magnitude > 0.05 then
			self.facing = way.Unit
		end
		at = next
		left -= go
		if way.Magnitude <= go + 0.01 then
			table.remove(self.path, 1)
		end
	end
	local floor = space:floor(at.X, at.Z, at.Y - 3)
	if floor then
		at = V3.new(at.X, floor + 3, at.Z)
	end
	root.CFrame = CF.lookAt(at, at + self.facing)
	return false
end

-- Plays until `done()` or time runs out. `think(dt)` is the bot's hands.
function Bot.play(self: any, seconds: number, done: () -> boolean, think: ((number) -> ())?): boolean
	local stop = Mock.now() + seconds
	while Mock.now() < stop do
		if done() then
			return true
		end
		Mock.run(0.1, function(dt)
			if think then
				think(dt)
			end
		end, 20)
	end
	return done()
end

function Bot.go(self: any, goal: any, near: number, seconds: number?): boolean
	local there = false
	return self:play(seconds or 90, function()
		return there
	end, function(dt)
		if not there and self:step(goal, near, dt) then
			there = true
		end
	end)
end

-- Walks up to something and uses it.
function Bot.use(self: any, id: string, seconds: number?): boolean
	local done = false
	local ok = self:play(seconds or 120, function()
		return done
	end, function(dt)
		local level = self:level()
		local use = level and level.uses[id]
		if done or not use or not use.prompt.Enabled then
			return
		end
		local reach = math.min(use.prompt.MaxActivationDistance - 1, 5)
		local up = math.abs(use.anchor.Position.Y - level.origin.Y - 3)
		if self:step(use.anchor.Position, math.sqrt(math.max(1, reach * reach - up * up)), dt) then
			done = self:press(id)
		end
	end)
	if not ok then
		local at = self:root() and self:root().Position
		local level = self:level()
		local use = level and level.uses[id]
		table.insert(
			self.log,
			`couldn't use {id}: at {at and level and at - level.origin}, it is {if use then `at {use.anchor.Position - level.origin} enabled {use.prompt.Enabled}` else "missing"}, lost {self.lost}`
		)
	end
	return ok
end

function Bot.answer(self: any, id: string, value: any): any
	local result: any = nil
	Mock.as(self.vm, function()
		result = { Mock.game.ReplicatedStorage.Net.Answer:InvokeServer(id, value) }
	end)
	self:play(2, function()
		return result ~= nil
	end)
	return result and result[1]
end

function Bot.ask(self: any, name: string, ...: any): any
	local args = table.pack(...)
	local result: any = nil
	Mock.as(self.vm, function()
		result = { Mock.game.ReplicatedStorage.Net[name]:InvokeServer(table.unpack(args, 1, args.n)) }
	end)
	self:play(3, function()
		return result ~= nil
	end)
	return result and result[1]
end

function Bot.torch(self: any, on: boolean)
	Mock.as(self.vm, function()
		Mock.game.ReplicatedStorage.Net.Torch:FireServer(on)
	end)
	Mock.run(0.1)
end

return Bot
