--!strict
-- Friendly creatures outside of catching: companions that follow players, and the ones
-- living on islands. Entirely drawn by each client from published attributes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Creatures = require(Shared.Config.Creatures)
local Audio = require(script.Parent.Parent.Audio)
local Actors = require(script.Parent.Actors)
local Fx = require(script.Parent.Fx)
local Movement = require(script.Parent.Movement)

local Folk = {}

type Companion = { actor: Actors.Actor, look: string, id: string }
local companions: { [Player]: Companion } = {}
local residents: { [Configuration]: { look: string, list: { { actor: Actors.Actor, id: string, waitUntil: number } } } } = {}

local function parse(text: string): (string?, string, number)
	local bits = string.split(text, ":")
	if #bits >= 3 and Creatures.byId[bits[1]] then
		return bits[1], bits[2], tonumber(bits[3]) or 1
	end
	return nil, "none", 1
end

Folk.parse = parse

local function talk(actor: Actors.Actor, id: string)
	local creature = Creatures.byId[id]
	actor.pop = 1
	Fx.say(actor.pos + Vector3.new(0, 4, 0), creature.says[math.random(1, #creature.says)], Color3.new(1, 1, 1), 26)
	Fx.burst(actor.pos + Vector3.new(0, 2, 0), Color3.fromRGB(255, 130, 170), 8, 10)
	Audio.play("boop", creature.pitch)
end

-- Boops whichever friendly creature is close. Returns whether there was one.
function Folk.boop(at: Vector3, reach: number): boolean
	local best: Actors.Actor? = nil
	local bestId, bestDistance = "", reach
	local function consider(actor: Actors.Actor, id: string)
		local distance = (actor.pos - at).Magnitude
		if distance < bestDistance then
			best, bestId, bestDistance = actor, id, distance
		end
	end
	for _, companion in companions do
		consider(companion.actor, companion.id)
	end
	for _, island in residents do
		for _, resident in island.list do
			consider(resident.actor, resident.id)
		end
	end
	if best then
		talk(best, bestId)
		return true
	end
	return false
end

function Folk.mine(): Actors.Actor?
	local companion = companions[Players.LocalPlayer]
	return if companion then companion.actor else nil
end

local function stepCompanion(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local look = player:GetAttribute("Companion") :: string?
	local current = companions[player]
	if not root or not root:IsA("BasePart") or not look then
		if current then
			Actors.remove(current.actor)
			companions[player] = nil
		end
		return
	end
	local feet = root.Position - Vector3.new(0, 3, 0)
	if not current or current.look ~= look then
		if current then
			Actors.vanish(current.actor)
			companions[player] = nil
		end
		local id, mut, stage = parse(look)
		if not id then
			return
		end
		local actor = Actors.add(id, feet, { mut = mut, stage = stage, scale = 0.62, speed = 6, hat = string.split(look, ":")[4] })
		current = { actor = actor, look = look, id = id }
		companions[player] = current
	end
	if current then
		local actor = current.actor
		local humanoid = (character :: Model):FindFirstChildOfClass("Humanoid")
		local riding = humanoid ~= nil and humanoid.Sit
		local side = (root.CFrame * CFrame.new(3.6, 0, 3.2)).Position
		if riding and humanoid and humanoid.SeatPart then
			-- Along for the ride: in the other seat, or up behind when a friend has that.
			local guest = (humanoid.SeatPart.Parent :: Instance):FindFirstChild("Guest")
			local free = guest ~= nil and guest:IsA("Seat") and guest.Occupant == nil
			side = if free then (guest :: Seat).Position else (root.CFrame * CFrame.new(0.4, 0.2, 3.1)).Position
		end
		local goal = if riding then side else Vector3.new(side.X, feet.Y, side.Z)
		actor.speed = if riding then 60 else 6
		if (goal - actor.pos).Magnitude > 60 then
			actor.pos = goal -- the player teleported
		end
		local offset = goal - actor.goal
		actor.moving = (goal - actor.pos).Magnitude > 1.2
		actor.goal = goal
		local toward = if actor.moving then goal - actor.pos else root.Position - actor.pos
		if riding then
			actor.moving = false
			actor.goalYaw = math.atan2(-root.CFrame.LookVector.X, -root.CFrame.LookVector.Z)
		elseif Vector3.new(toward.X, 0, toward.Z).Magnitude > 0.4 and (actor.moving or offset.Magnitude < 0.05) then
			actor.goalYaw = math.atan2(-toward.X, -toward.Z)
		end
	end
end

local function stepIsland(info: Configuration)
	local look = (info:GetAttribute("Display") :: string?) or ""
	local center = info:GetAttribute("Center") :: CFrame?
	local radius = (info:GetAttribute("Radius") :: number?) or 30
	local island = residents[info]
	if not center then
		return
	end
	if not island or island.look ~= look then
		if island then
			for _, resident in island.list do
				Actors.vanish(resident.actor)
			end
		end
		island = { look = look, list = {} }
		residents[info] = island
		for i, text in string.split(look, ",") do
			local id, mut, stage = parse(text)
			if id then
				local a = i * 2.4
				local at = center.Position + Vector3.new(math.cos(a), 0, math.sin(a)) * radius * 0.45
				table.insert(island.list, { actor = Actors.add(id, at, { mut = mut, stage = stage, speed = 1.6 }), id = id, waitUntil = 0 })
			end
		end
	end
	local now = os.clock()
	for _, resident in island.list do
		local actor = resident.actor
		actor.moving = (actor.goal - actor.pos).Magnitude > 0.8
		if now > resident.waitUntil then
			resident.waitUntil = now + 2.5 + math.random() * 5
			local a = math.random() * 2 * math.pi
			local d = math.sqrt(math.random()) * (radius - 8)
			local goal = center.Position + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
			local step = goal - actor.pos
			-- Short strolls, not sprints across the island.
			actor.goal = if step.Magnitude > 12 then actor.pos + step.Unit * 12 else goal
			actor.goalYaw = math.atan2(-step.X, -step.Z)
		end
	end
end

local nextIslands = 0

function Folk.step(_dt: number)
	for _, player in Players:GetPlayers() do
		stepCompanion(player)
	end
	local now = os.clock()
	if now > nextIslands then
		nextIslands = now + 0.25
		local folder = ReplicatedStorage:FindFirstChild("Islands")
		if folder then
			for _, info in folder:GetChildren() do
				if info:IsA("Configuration") then
					stepIsland(info)
				end
			end
		end
		for info, island in table.clone(residents) do
			if not info.Parent then
				for _, resident in island.list do
					Actors.remove(resident.actor)
				end
				residents[info] = nil
			end
		end
	end
end

-- Whose island this position is on.
function Folk.islandAt(at: Vector3): Configuration?
	local folder = ReplicatedStorage:FindFirstChild("Islands")
	if folder then
		for _, info in folder:GetChildren() do
			local center = info:GetAttribute("Center") :: CFrame?
			local radius = (info:GetAttribute("Radius") :: number?) or 30
			if center and info:IsA("Configuration") then
				local offset = at - center.Position
				if Vector3.new(offset.X, 0, offset.Z).Magnitude < radius + 25 and math.abs(offset.Y) < 80 then
					return info
				end
			end
		end
	end
	return nil
end

function Folk.myIsland(): Configuration?
	local folder = ReplicatedStorage:FindFirstChild("Islands")
	if folder then
		for _, info in folder:GetChildren() do
			if info:IsA("Configuration") and info:GetAttribute("Owner") == Players.LocalPlayer.UserId then
				return info
			end
		end
	end
	return nil
end

function Folk.atHome(): boolean
	local root = Movement.root()
	local mine = Folk.myIsland()
	return root ~= nil and mine ~= nil and Folk.islandAt(root.Position) == mine
end

function Folk.start()
	Players.PlayerRemoving:Connect(function(player)
		local companion = companions[player]
		if companion then
			Actors.remove(companion.actor)
			companions[player] = nil
		end
	end)
end

return Folk
