--!strict
-- Life for things the server built: spinning portals, chest lids, bubbles, the boop glove.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Audio = require(script.Parent.Parent.Audio)
local Fx = require(script.Parent.Fx)

local Decor = {}

type Portal = { ring: { BasePart }, homes: { CFrame }, center: CFrame }
local portals: { [Model]: Portal } = {}
local bubbles: { [Player]: { ball: Part, untilTime: number } } = {}
type Glove = { parts: { Part }, offsets: { CFrame }, t: number, player: Player }
local gloves: { [Player]: Glove } = {}

local function addPortal(model: Instance)
	if not model:IsA("Model") then
		return
	end
	task.spawn(function()
		local core = model:WaitForChild("Core", 10)
		if not core or not core:IsA("BasePart") or not model.Parent then
			return
		end
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		emitter.Color = ColorSequence.new(core.Color)
		emitter.LightEmission = 0.8
		emitter.Rate = 14
		emitter.Lifetime = NumberRange.new(0.8, 1.6)
		emitter.Speed = NumberRange.new(2, 5)
		emitter.SpreadAngle = Vector2.new(60, 60)
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) })
		emitter.Parent = core
		local portal: Portal = { ring = {}, homes = {}, center = CFrame.new(core.Position) * (core.CFrame * CFrame.Angles(0, -math.pi / 2, 0)).Rotation }
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") and part.Name == "Ring" then
				table.insert(portal.ring, part)
				table.insert(portal.homes, (portal.center:ToObjectSpace(part.CFrame)))
			end
		end
		portals[model] = portal
	end)
end

local function addChest(model: Instance)
	if not model:IsA("Model") then
		return
	end
	model:GetAttributeChangedSignal("Open"):Connect(function()
		local lid = model:FindFirstChild("Lid")
		if lid and lid:IsA("BasePart") then
			local hinge = lid.CFrame * CFrame.new(0, 0, lid.Size.Z / 2)
			Fx.tween(lid, 0.5, { CFrame = hinge * CFrame.Angles(math.rad(-100), 0, 0) * CFrame.new(0, 0, -lid.Size.Z / 2) }, Enum.EasingStyle.Back)
			Fx.burst(lid.Position, Color3.fromRGB(255, 220, 110), 30, 24)
			Audio.play("win", 1.4)
		end
	end)
end

-- A big cartoon hand that reaches out and pokes.
function Decor.glove(player: Player)
	local old = gloves[player]
	if old then
		old.t = 0
		return
	end
	local glove: Glove = { parts = {}, offsets = {}, t = 0, player = player }
	local white = Color3.fromRGB(255, 250, 240)
	local function add(size: Vector3, offset: CFrame, color: Color3, shape: Enum.PartType?)
		table.insert(glove.parts, Fx.part(size, CFrame.new(0, -100, 0), color, false, shape))
		table.insert(glove.offsets, offset)
	end
	add(Vector3.one * 2.1, CFrame.identity, white, Enum.PartType.Ball)
	add(Vector3.new(2.2, 0.85, 0.85), CFrame.new(0, 0.3, -1.6) * CFrame.Angles(0, math.pi / 2, 0), white, Enum.PartType.Cylinder)
	add(Vector3.one * 0.85, CFrame.new(0, 0.3, -2.7), white, Enum.PartType.Ball)
	for i = -1, 1 do
		add(Vector3.one * 0.95, CFrame.new(i * 0.6, -0.55, -0.85), white, Enum.PartType.Ball)
	end
	add(Vector3.new(0.7, 1.9, 1.9), CFrame.new(0, 0, 1.1) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(255, 96, 124), Enum.PartType.Cylinder)
	gloves[player] = glove
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

function Decor.step(dt: number)
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	local clock = os.clock()
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	for model, portal in table.clone(portals) do
		if not model.Parent then
			portals[model] = nil
		elseif (portal.center.Position - eye).Magnitude < 160 then
			local spin = portal.center * CFrame.Angles(0, 0, clock * 0.9)
			for i, part in portal.ring do
				table.insert(parts, part)
				table.insert(frames, spin * portal.homes[i])
			end
		end
	end
	for player, glove in table.clone(gloves) do
		glove.t += dt / 0.28
		local root = rootOf(player)
		if glove.t >= 1 or not root then
			for _, part in glove.parts do
				part:Destroy()
			end
			gloves[player] = nil
		else
			local reach = math.sin(glove.t * math.pi)
			local base = root.CFrame * CFrame.new(1.2, 0.4, -1.5 - reach * 5)
			for i, part in glove.parts do
				table.insert(parts, part)
				table.insert(frames, base * glove.offsets[i])
			end
		end
	end
	for player, bubble in table.clone(bubbles) do
		local root = rootOf(player)
		if not root or not player.Parent or clock > bubble.untilTime + 2 then
			bubble.ball:Destroy()
			bubbles[player] = nil
		else
			table.insert(parts, bubble.ball)
			table.insert(frames, root.CFrame + Vector3.new(0, math.sin(clock * 3) * 0.4, 0))
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Decor.start()
	for _, model in CollectionService:GetTagged("Portal") do
		addPortal(model)
	end
	CollectionService:GetInstanceAddedSignal("Portal"):Connect(addPortal)
	for _, model in CollectionService:GetTagged("Chest") do
		addChest(model)
	end
	CollectionService:GetInstanceAddedSignal("Chest"):Connect(addChest)

	Net.event("Booped").OnClientEvent:Connect(function(player: Player)
		-- Your own glove already played when you pressed the button.
		if player and player ~= Players.LocalPlayer then
			Decor.glove(player)
		end
	end)
	Net.event("Bubble").OnClientEvent:Connect(function(player: Player, on: boolean, seconds: number?)
		if not player then
			return
		end
		local old = bubbles[player]
		if old then
			old.ball:Destroy()
			bubbles[player] = nil
			Fx.burst(old.ball.Position, Color3.fromRGB(170, 230, 255), 20, 20)
			Audio.play("splat", 2)
		end
		if on then
			local ball = Fx.part(Vector3.one * 8.5, CFrame.new(0, -100, 0), Color3.fromRGB(170, 230, 255), false, Enum.PartType.Ball)
			ball.Transparency = 0.6
			ball.Material = Enum.Material.Glass
			bubbles[player] = { ball = ball, untilTime = os.clock() + (seconds or 5) }
		end
	end)
end

return Decor
