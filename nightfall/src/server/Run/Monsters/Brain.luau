--!strict
-- What all of them share: a place, a pose, and walking. The body is drawn by each client
-- around an invisible part, so what the server says is just "this kind, here, doing this".

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Nav = require(script.Parent.Parent.Nav)
local _ = ReplicatedStorage

local Brain = {}
Brain.__index = Brain

function Brain.extend(): any
	local class = setmetatable({}, Brain) :: any
	class.__index = class
	return class
end

function Brain.make(class: any, run: any, kind: string, options: any): any
	return setmetatable({ run = run, kind = kind, options = options, state = "away", since = 0, path = nil, pathAt = 0, seed = Random.new() }, class)
end

function Brain.become(self: any, state: string)
	self.state = state
	self.since = 0
end

-- Appears, for everyone or for one player only.
function Brain.show(self: any, at: CFrame, pose: string, only: Player?)
	local part = self.part
	if not part then
		part = Instance.new("Part")
		part.Name = "Presence"
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Transparency = 1
		part.Size = Vector3.new(1, 1, 1)
		part:SetAttribute("Kind", self.kind)
		part.CFrame = at
		self.part = part
	end
	part:SetAttribute("For", if only then only.UserId else nil)
	part:SetAttribute("Pose", pose)
	self.at = at
	part.CFrame = at
	if part.Parent == nil then
		part.Parent = self.run.folder
		CollectionService:AddTag(part, "Monster")
	end
end

function Brain.pose(self: any, pose: string)
	if self.part and self.part:GetAttribute("Pose") ~= pose then
		self.part:SetAttribute("Pose", pose)
	end
end

function Brain.hideAway(self: any)
	if self.part then
		self.part:Destroy()
		self.part = nil
	end
	self.at = nil
	self.path = nil
end

function Brain.destroy(self: any)
	self:hideAway()
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function Brain.face(self: any, target: Vector3)
	local way = flat(target - self.at.Position)
	if way.Magnitude > 0.1 then
		self.at = CFrame.lookAt(self.at.Position, self.at.Position + way)
		self.part.CFrame = self.at
	end
end

-- Walks towards a point, through doors if it may. True once there.
function Brain.walk(self: any, goal: Vector3, speed: number, dt: number, pass: ((any) -> boolean)?): boolean
	local run = self.run
	local now = os.clock()
	local from = self.at.Position
	goal = Vector3.new(goal.X, run.origin.Y, goal.Z)
	if not self.path or now > self.pathAt or (self.pathGoal - goal).Magnitude > 3 then
		self.path = Nav.route(run.level, from, goal, pass or function(door): boolean
			return not door.locked and not door.sealed
		end)
		self.pathAt = now + 1
		self.pathGoal = goal
		if not self.path then
			return false
		end
	end
	local left = speed * dt
	local at = from
	while left > 0 and #self.path > 0 do
		local to = Vector3.new(self.path[1].X, at.Y, self.path[1].Z)
		local way = to - at
		if way.Magnitude <= left then
			left -= way.Magnitude
			at = to
			table.remove(self.path, 1)
		else
			at += way.Unit * left
			left = 0
		end
	end
	-- Open whatever is in front of it.
	for _, door in run.level.doors do
		if not door.open and not door.locked and not door.sealed and (door.at - at).Magnitude < 5 and #self.path > 0 then
			run:swing(door.id, true, self.quietDoors)
		end
	end
	local way = flat(at - from)
	local look = if way.Magnitude > 0.05 then way.Unit else flat(self.at.LookVector)
	self.at = CFrame.lookAt(at, at + look)
	self.part.CFrame = self.at
	return #self.path == 0
end

function Brain.pace(self: any, base: number): number
	local run = self.run
	return base * (if run.challenges.nightmare then 1.2 else 1) * (1 - run.mercy * 0.05)
end

return Brain
