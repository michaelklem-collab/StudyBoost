--!strict
-- Rift creatures: spawns, moves, boop hearts, and the runaway melon.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Creatures = require(Shared.Config.Creatures)
local Mutations = require(Shared.Config.Mutations)
local Rarities = require(Shared.Config.Rarities)
local MovePacket = require(Shared.Lib.MovePacket)
local State = require(script.Parent.Parent.State)
local Audio = require(script.Parent.Parent.Audio)
local Actors = require(script.Parent.Actors)
local Fx = require(script.Parent.Fx)

local Critters = {}

type Shown = { view: any, actor: Actors.Actor, tag: BillboardGui?, hearts: TextLabel?, ring: Part?, lastSaid: number, size: number }
local shown: { [number]: Shown } = {}
local melons: { [number]: { parts: { BasePart }, offsets: { CFrame }, pos: Vector3, goal: Vector3, yaw: number, roll: number } } = {}

local INK = Color3.fromRGB(42, 26, 74)

local function label(parent: Instance, text: string, color: Color3, y: number, height: number, size: number): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.new(0, 0, 0, y)
	l.Size = UDim2.new(1, 0, 0, height)
	l.Font = Enum.Font.FredokaOne
	l.TextSize = size
	l.TextColor3 = color
	l.Text = text
	l.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Color = INK
	stroke.Parent = l
	return l
end

local function heartText(hearts: number, max: number): string
	return string.rep("♥", max - hearts) .. string.rep("♡", math.max(0, hearts))
end

local function addMelon(view: any)
	local melon = { parts = {} :: { BasePart }, offsets = {} :: { CFrame }, pos = view.pos, goal = view.pos, yaw = view.yaw, roll = 0 }
	local function add(size: Vector3, offset: CFrame, color: Color3, shape: Enum.PartType?)
		table.insert(melon.parts, Fx.part(size, CFrame.new(view.pos), color, false, shape))
		table.insert(melon.offsets, offset)
	end
	add(Vector3.one * 13, CFrame.identity, Color3.fromRGB(86, 186, 84), Enum.PartType.Ball)
	-- Dark stripes are thin discs a hair wider than the melon.
	for i = -2, 2 do
		local r = math.sqrt(6.6 ^ 2 - (i * 2.2) ^ 2)
		add(Vector3.new(0.8, r * 2, r * 2), CFrame.new(i * 2.2, 0, 0), Color3.fromRGB(34, 116, 66), Enum.PartType.Cylinder)
	end
	add(Vector3.new(0.8, 2.4, 0.8), CFrame.new(0, 7, 0), Color3.fromRGB(150, 100, 70))
	-- An angry face, so nobody mistakes it for scenery.
	for _, x in { -2.2, 2.2 } do
		add(Vector3.one * 2.8, CFrame.new(x, 1.4, -5.4), Color3.new(1, 1, 1), Enum.PartType.Ball)
		add(Vector3.one * 1.4, CFrame.new(x * 0.9, 1.2, -6.5), INK, Enum.PartType.Ball)
		add(Vector3.new(3.2, 0.8, 0.8), CFrame.new(x, 3.3, -6.2) * CFrame.Angles(0, 0, if x < 0 then -0.5 else 0.5), INK)
	end
	melons[view.id] = melon
end

local function add(view: any)
	if view.kind == "melon" then
		addMelon(view)
		return
	end
	if shown[view.id] then
		return
	end
	local creature = Creatures.byId[view.creature]
	local rarity = Rarities.byId[creature.rarity]
	local actor = Actors.add(view.creature, view.pos, { mut = view.mut, yaw = view.yaw, scale = if view.kind == "copycat" then 1.2 else 1 })
	local entry: Shown = { view = view, actor = actor, tag = nil, hearts = nil, ring = nil, lastSaid = 0, size = actor.goalScale }
	shown[view.id] = entry

	local tag = Instance.new("BillboardGui")
	tag.Size = UDim2.fromOffset(190, 58)
	tag.StudsOffsetWorldSpace = Vector3.new(0, 6.5, 0)
	tag.MaxDistance = if rarity.order >= 4 then 160 else 60
	tag.Adornee = actor.rig.model.PrimaryPart
	tag.Parent = actor.rig.model
	entry.tag = tag
	if view.kind == "copycat" then
		label(tag, "Copycat", Color3.fromRGB(255, 160, 240), 0, 26, 22)
	else
		local mutation = Mutations.byId[view.mut]
		label(tag, if mutation then `{mutation.name} {creature.name}` else creature.name, if mutation then mutation.color else rarity.color, 0, 26, 22)
		entry.hearts = label(tag, heartText(view.hearts, view.max), Color3.fromRGB(255, 120, 150), 26, 24, 20)
	end

	-- Epic and up (and anything mutated) stands in a pool of light you can spot from afar.
	if view.kind == "wild" and (rarity.order >= 4 or view.mut ~= "none") then
		local color = if view.mut ~= "none" then Mutations.byId[view.mut].color else rarity.color
		local ring = Fx.part(Vector3.new(26, 5, 5), CFrame.new(view.pos), color, true, Enum.PartType.Cylinder)
		ring.Transparency = 0.82
		entry.ring = ring
	end
	-- The glow follows the actor by its own hook.
	actor.extra = function(a: Actors.Actor)
		if entry.ring then
			entry.ring.CFrame = CFrame.new(a.pos + Vector3.new(0, 13, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		end
	end
end

local function remove(id: number, reason: string)
	local melon = melons[id]
	if melon then
		melons[id] = nil
		for _, part in melon.parts do
			part:Destroy()
		end
		Fx.burst(melon.pos, Color3.fromRGB(255, 80, 100), 40, 40)
		Fx.say(melon.pos + Vector3.new(0, 5, 0), "SPLAT!", Color3.fromRGB(255, 110, 120), 40)
		Audio.play("splat", 0.7)
		return
	end
	local entry = shown[id]
	if not entry then
		return
	end
	shown[id] = nil
	if entry.ring then
		entry.ring:Destroy()
	end
	if entry.tag then
		entry.tag:Destroy()
	end
	if reason == "caught" then
		local rarity = Rarities.byId[Creatures.byId[entry.view.creature].rarity]
		Fx.burst(entry.actor.pos + Vector3.new(0, 2, 0), rarity.color, 26, 22)
		Fx.say(entry.actor.pos + Vector3.new(0, 4, 0), "FRIEND!", rarity.color, 32)
		Audio.play("win", 1.2)
		entry.actor.goal += Vector3.new(0, 7, 0)
	end
	Actors.vanish(entry.actor)
end

function Critters.clear()
	for id in table.clone(shown) do
		local entry = shown[id]
		if entry.ring then
			entry.ring:Destroy()
		end
		Actors.remove(entry.actor)
	end
	shown = {}
	for _, melon in melons do
		for _, part in melon.parts do
			part:Destroy()
		end
	end
	melons = {}
end

-- Makes one creature huge (6) or normal again (1).
function Critters.grow(id: number, scale: number)
	local entry = shown[id]
	if entry then
		entry.actor.goalScale = entry.size * scale
		if entry.tag then
			entry.tag.StudsOffsetWorldSpace = Vector3.new(0, 6.5 * scale, 0)
			entry.tag.MaxDistance = 160
		end
	end
end

local function booped(who: Player, id: number?, hearts: number, max: number)
	local entry = if id then shown[id] else nil
	if not entry then
		return
	end
	local creature = Creatures.byId[entry.view.creature]
	entry.view.hearts = hearts
	entry.actor.pop = 1
	if entry.hearts then
		entry.hearts.Text = if max > 10 then `{hearts} coin bursts left` else heartText(hearts, max)
	end
	local at = entry.actor.pos + Vector3.new(0, 3, 0)
	Fx.burst(at, Color3.fromRGB(255, 130, 170), 8, 12)
	local mutation = Mutations.byId[entry.view.mut]
	Audio.play("boop", creature.pitch * (if mutation then mutation.pitch else 1))
	if os.clock() - entry.lastSaid > 0.6 then
		entry.lastSaid = os.clock()
		Fx.say(at + Vector3.new(0, 1, 0), creature.says[math.random(1, #creature.says)], Color3.new(1, 1, 1), if who == Players.LocalPlayer then 26 else 20)
	end
end

function Critters.step(dt: number)
	for _, melon in melons do
		local before = melon.pos
		melon.pos = melon.pos:Lerp(melon.goal, 1 - math.exp(-9 * dt))
		melon.roll -= (melon.pos - before).Magnitude / 6.5
		local base = CFrame.new(melon.pos + Vector3.new(0, 6.5, 0)) * CFrame.Angles(0, melon.yaw, 0) * CFrame.Angles(melon.roll, 0, 0)
		for i, part in melon.parts do
			part.CFrame = base * melon.offsets[i]
		end
	end
end

function Critters.joined(data: any)
	Critters.clear()
	for _, view in data.critters do
		add(view)
	end
end

function Critters.start()
	Net.event("Critters").OnClientEvent:Connect(function(views: { any })
		if State.rift then
			for _, view in views do
				add(view)
			end
		end
	end)
	Net.event("CritterGone").OnClientEvent:Connect(remove)
	Net.event("Booped").OnClientEvent:Connect(booped)
	Net.unreliable("Move").OnClientEvent:Connect(function(packet: buffer)
		if not State.rift then
			return
		end
		for _, move in MovePacket.read(State.rift.origin, packet) do
			local entry = shown[move.id]
			if entry then
				entry.actor.goal = move.pos
				entry.actor.goalYaw = move.yaw
				entry.actor.moving = move.moving
			elseif melons[move.id] then
				melons[move.id].goal = move.pos
				melons[move.id].yaw = move.yaw
			end
		end
	end)
end

return Critters
