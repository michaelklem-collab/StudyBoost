--!strict
-- Draws every creature on screen: wild ones, companions and the ones living on
-- islands. Each is an "actor" with a target position it glides to. All parts from all
-- actors move in one BulkMoveTo per frame.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rig = require(Shared.Lib.Rig)
local State = require(script.Parent.Parent.State)

local Actors = {}

export type Actor = {
	rig: Rig.Rig,
	pos: Vector3,
	yaw: number,
	goal: Vector3,
	goalYaw: number,
	moving: boolean,
	easeMoving: number,
	clock: number,
	speed: number, -- how eagerly it follows its goal
	scale: number,
	goalScale: number,
	pop: number, -- squash wobble after a boop, 1 to 0
	shown: boolean,
	extra: ((Actor, number) -> ())?,
}

local actors: { [Actor]: boolean } = {}
local folder: Folder
local frame = 0

local FAR = 300
local MID = 95

export type Options = { mut: string?, stage: number?, scale: number?, yaw: number?, speed: number?, from: number?, hat: string? }

function Actors.add(id: string, pos: Vector3, options: Options): Actor
	local rig = Rig.build(id, { mut = options.mut, stage = options.stage, hat = options.hat })
	local size = rig.scale * (options.scale or 1)
	local actor: Actor = {
		rig = rig,
		pos = pos,
		yaw = options.yaw or 0,
		goal = pos,
		goalYaw = options.yaw or 0,
		moving = false,
		easeMoving = 0,
		clock = math.random() * 20,
		speed = options.speed or 10,
		scale = size * (options.from or 0.1),
		goalScale = size,
		pop = 0,
		shown = false,
		extra = nil,
	}
	actors[actor] = true
	return actor
end

function Actors.remove(actor: Actor)
	if actors[actor] then
		actors[actor] = nil
		actor.rig.model:Destroy()
	end
end

-- Shrinks away, then goes.
function Actors.vanish(actor: Actor)
	actor.goalScale = 0.02
	task.delay(0.35, Actors.remove, actor)
end

local function turn(from: number, to: number, amount: number): number
	local delta = (to - from + math.pi) % (2 * math.pi) - math.pi
	return from + delta * amount
end

function Actors.step(dt: number)
	frame += 1
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local low = State.profile ~= nil and (State.profile :: any).settings.lowfx
	local far = if low then FAR * 0.55 else FAR
	local mid = if low then MID * 0.5 else MID
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	local index = 0
	for actor in actors do
		index += 1
		actor.clock += dt
		if actor.extra then
			actor.extra(actor, dt)
		end
		local ease = 1 - math.exp(-actor.speed * dt)
		actor.pos = actor.pos:Lerp(actor.goal, ease)
		actor.yaw = turn(actor.yaw, actor.goalYaw, 1 - math.exp(-9 * dt))
		actor.easeMoving += ((if actor.moving then 1 else 0) - actor.easeMoving) * (1 - math.exp(-7 * dt))
		actor.scale += (actor.goalScale - actor.scale) * (1 - math.exp(-9 * dt))
		actor.pop = math.max(0, actor.pop - dt * 2.6)

		local distance = (actor.pos - eye).Magnitude
		local shown = distance < far
		if shown ~= actor.shown then
			actor.shown = shown
			actor.rig.model.Parent = if shown then folder else nil
		end
		-- Distant creatures update every third frame, taking turns.
		if shown and (distance < mid or (frame + index) % 3 == 0) then
			local wobble = 1 + math.sin(actor.pop * 18) * 0.22 * actor.pop
			local scale = math.max(0.02, actor.scale * wobble)
			if math.abs(scale - actor.rig.scale) > 0.004 * scale then
				Rig.setScale(actor.rig, scale)
			end
			Rig.pose(actor.rig, CFrame.new(actor.pos) * CFrame.Angles(0, actor.yaw, 0), actor.clock, actor.easeMoving, parts, frames)
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Actors.start()
	folder = Instance.new("Folder")
	folder.Name = "Creatures"
	folder.Parent = Workspace
end

return Actors
