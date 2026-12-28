--!strict
-- Draws whatever is down there with you. The server moves an invisible part about and
-- says what it is; each client puts a body on it. Some are only there for one of you.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Bodies = require(script.Parent.Bodies)

local Creatures = {}

type Thing = { part: BasePart, body: any, at: CFrame, speed: number, kind: string }
local things: { [Instance]: Thing } = {}

local function mine(part: Instance): boolean
	local only = part:GetAttribute("For")
	return only == nil or only == Players.LocalPlayer.UserId
end

local function drop(part: Instance)
	local thing = things[part]
	if thing then
		things[part] = nil
		thing.body:destroy()
	end
end

local function add(part: Instance)
	local function look()
		if not mine(part) then
			drop(part)
		elseif not things[part] then
			local kind = part:GetAttribute("Kind") :: string
			local at = (part :: BasePart).CFrame
			local body = Bodies.any(kind, part:GetAttribute("Face") :: number?)
			body:set((part:GetAttribute("Pose") :: string?) or "stand")
			body:step(0, at, true)
			things[part] = { part = part :: BasePart, body = body, at = at, speed = 0, kind = kind }
		end
	end
	part:GetAttributeChangedSignal("For"):Connect(look)
	look()
end

local function step(dt: number)
	for part, thing in things do
		local goal = thing.part.CFrame
		local gap = goal.Position - thing.at.Position
		local before = thing.at.Position
		if gap.Magnitude > 9 then
			thing.at = goal -- it wasn't there, and now it is
		else
			-- The Silent Man never slides: he's in one place, then in another.
			local k = if thing.kind == "silent" then 1 else 1 - math.exp(-dt * 14)
			thing.at = thing.at:Lerp(goal, k)
		end
		local speed = if gap.Magnitude > 9 then 0 else (thing.at.Position - before).Magnitude / math.max(dt, 0.001)
		thing.speed += (speed - thing.speed) * (1 - math.exp(-dt * 8))
		local pose = (part:GetAttribute("Pose") :: string?) or "stand"
		if pose == "stand" and thing.kind == "watcher" and thing.speed > 1.2 then
			pose = "walk"
		end
		thing.body:set(pose)
		thing.body.speed = thing.speed
		thing.body:step(dt, thing.at)
	end
end

-- The nearest one you could actually be afraid of, and how far away it is.
function Creatures.nearest(p: Vector3): (string?, number)
	local best: string?, least = nil, math.huge
	for _, thing in things do
		local far = (thing.at.Position - p).Magnitude
		if far < least then
			best, least = thing.kind, far
		end
	end
	return best, least
end

function Creatures.start()
	for _, part in CollectionService:GetTagged("Monster") do
		add(part)
	end
	CollectionService:GetInstanceAddedSignal("Monster"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Monster"):Connect(drop)
	RunService.PreRender:Connect(step)
end

return Creatures
