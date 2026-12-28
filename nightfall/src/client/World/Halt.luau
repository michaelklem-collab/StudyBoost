--!strict
-- The parts of the lobby that are different for each player: the endings you've reached,
-- the evidence you've pinned up, and whoever it is behind the Lost Property counter.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Goals = require(ReplicatedStorage:WaitForChild("Shared").Config.Goals)
local State = require(Client.State)
local Bodies = require(script.Parent.Bodies)
local Guns = require(script.Parent.Guns)

local Halt = {}

local rgb = Color3.fromRGB

local function pin(card: Instance)
	local found = State.profile and State.profile.evidence or {}
	local id = card:GetAttribute("Id")
	if card:IsA("BasePart") then
		card.Transparency = if id and found[id] then 0 else 0.86
	end
end

local function frame(sheet: Instance)
	local item = Goals.endingById[sheet:GetAttribute("Ending") :: string]
	local label = sheet:FindFirstChildWhichIsA("TextLabel", true)
	if not item or not label or not sheet:IsA("BasePart") then
		return
	end
	local has = State.profile and State.profile.endings and State.profile.endings[item.id]
	sheet.Color = if has then rgb(206, 196, 168) else rgb(20, 22, 22)
	label.Text = if has then item.name else "?"
	label.TextSize = if has then 24 else 60
	label.TextColor3 = if has then rgb(46, 36, 28) else rgb(84, 88, 84)
end

local function hang(peg: Instance)
	local id = peg:GetAttribute("Gun") :: string
	if not peg:IsA("BasePart") or peg:FindFirstChild("Prop") then
		return
	end
	-- Side on, flat against the board.
	local model, parts, at = Guns.make(id)
	local base = peg.CFrame * CFrame.new(if id == "gun_shotgun" then 0.8 else 0.4, -0.1, 0) * CFrame.Angles(0, math.pi / 2, 0)
	for i, part in parts do
		part.CFrame = base * at[i]
	end
	model.Parent = peg
end

local function each(tag: string, fn: (Instance) -> ())
	for _, item in CollectionService:GetTagged(tag) do
		fn(item)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(item)
		task.defer(fn, item)
	end)
end

-- The clerk -----------------------------------------------------------------------------------------

local clerk: any = nil
local facing = 0
local function serve(dt: number)
	local spot = CollectionService:GetTagged("Clerk")[1]
	local camera = Workspace.CurrentCamera.CFrame
	local near = spot and spot:IsA("BasePart") and State.run == nil and (spot.Position - camera.Position).Magnitude < 70
	if not near then
		if clerk then
			clerk:destroy()
			clerk = nil
		end
		return
	end
	local at = (spot :: BasePart).Position - Vector3.new(0, 0.1, 0)
	local fresh = clerk == nil
	if fresh then
		clerk = Bodies.make("staff", 3)
		clerk:set("stand")
		facing = select(2, (spot :: BasePart).CFrame:ToOrientation())
	end
	-- Turns to look at you, but only while you're looking somewhere else.
	local to = camera.Position - at
	local seen = (at + Vector3.new(0, 5, 0) - camera.Position).Unit:Dot(camera.LookVector) > 0.62
	if not seen and Players.LocalPlayer.Character then
		facing = math.atan2(-to.X, -to.Z)
	end
	clerk:step(if seen then 0 else dt, CFrame.new(at) * CFrame.Angles(0, facing, 0), fresh)
end

function Halt.start()
	each("Pin", pin)
	each("Frame", frame)
	each("GunStand", hang)
	State.changed:connect(function(what: string)
		if what == "profile" then
			for _, card in CollectionService:GetTagged("Pin") do
				pin(card)
			end
			for _, sheet in CollectionService:GetTagged("Frame") do
				frame(sheet)
			end
		end
	end)
	RunService.Heartbeat:Connect(serve)
end

return Halt
