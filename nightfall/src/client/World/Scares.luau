--!strict
-- What happens when the server says something should frighten you, and how much of it you
-- get. Intensity 0 keeps the sounds soft and never shows a sudden face; 1 shows them for
-- less time and without shaking; 2 is everything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Net = require(ReplicatedStorage:WaitForChild("Shared").Net)
local State = require(Client.State)
local Audio = require(Client.Audio)
local Feel = require(Client.Feel)
local Bodies = require(script.Parent.Bodies)
local Scenery = require(script.Parent.Scenery)
local Hud = require(Client.Ui.Hud)

local Scares = {}

-- A black room a long way below everything, where faces are kept.
local VOID = CFrame.new(0, -3000, 0)
local stage: Part? = nil
local busy = false

local function lightStage(at: CFrame, color: Color3, power: number): (SpotLight, PointLight)
	local part = stage
	if not part then
		part = Instance.new("Part")
		part.Name = "Stage"
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.Transparency = 1
		part.Size = Vector3.one * 0.2
		local spot = Instance.new("SpotLight")
		spot.Name, spot.Face, spot.Angle, spot.Range, spot.Shadows = "Spot", Enum.NormalId.Front, 70, 30, true
		spot.Parent = part
		local fill = Instance.new("PointLight")
		fill.Name, fill.Range = "Fill", 12
		fill.Parent = part
		part.Parent = Workspace
		stage = part
	end
	local lamp = part :: any
	lamp.CFrame = at
	lamp.Spot.Color, lamp.Spot.Brightness, lamp.Spot.Enabled = color, power, true
	lamp.Fill.Color, lamp.Fill.Brightness, lamp.Fill.Enabled = color, power * 0.05, true
	return lamp.Spot, lamp.Fill
end

local function dark()
	if stage then
		(stage :: any).Spot.Enabled = false
		(stage :: any).Fill.Enabled = false
	end
end

local SCREAM = { watcher = "scream_watcher", crawler = "scream_crawler", mimic = "scream_mimic", silent = "scream_silent", friend = "scream_friend" } :: { [string]: string }

-- Where the eyes are, for each of them, when they come at you: how far back the camera
-- starts, how far it lets them get, and what the light is like.
local SCENES: { [string]: any } = {
	watcher = { from = 7, to = 2, color = Color3.fromRGB(186, 206, 198), low = 0.9 },
	crawler = { from = 6, to = 1.55, color = Color3.fromRGB(240, 200, 166), low = 0.5 },
	mimic = { from = 5.5, to = 1.8, color = Color3.fromRGB(226, 212, 180), low = 0.4 },
	silent = { from = 5, to = 1.5, color = Color3.fromRGB(196, 212, 226), low = 0.05 },
	friend = { from = 5, to = 1.8, color = Color3.fromRGB(206, 220, 208), low = 0.5 },
}

-- Cuts to the dark and brings the thing right up to you.
local function lunge(kind: string, face: number?, seconds: number, gentle: boolean)
	local scene = SCENES[kind] or SCENES.watcher
	local body = Bodies.any(kind, face)
	body:set(if gentle then "stand" else "lunge")
	body:step(0, VOID, true)
	local spot = lightStage(VOID, scene.color, 0.8)
	local step = RunService.PreRender:Connect(function(dt)
		body:step(dt, VOID)
	end)
	Feel.take("scare", function(t: number)
		local head = body:head()
		-- Not a run at you: three places, each nearer, with nothing in between.
		local k = if not State.settings.flashes then 1 - (1 - math.clamp(t / 0.28, 0, 1)) ^ 3 elseif t < 0.09 then 0.3 elseif t < 0.19 then 0.72 else 0.94 + math.min(0.06, (t - 0.19) * 0.1)
		if gentle then
			k = math.clamp(t / seconds, 0, 1) * 0.35
		end
		local gap = scene.from + (scene.to - scene.from) * k
		-- From just below, so it's leaning over you.
		local eye = Vector3.new(0, head.Position.Y + 0.1 - scene.low * (0.5 + k * 0.5), head.Position.Z - gap)
		local view = CFrame.lookAt(eye, head.Position)
		if stage then
			-- Lit from low on one side, so half of it stays in the dark.
			stage.CFrame = CFrame.lookAt((view * CFrame.new(1.5, -1.3, 0.2)).Position, head.Position)
		end
		if State.settings.flashes and not gentle then
			spot.Brightness = if math.noise(t * 26, 4) > -0.25 then 0.85 else 0.1
		end
		return view, 62 - k * 8
	end)
	if not gentle then
		Feel.shake(1.5)
	end
	task.wait(seconds)
	step:Disconnect()
	Feel.take("scare", nil)
	dark()
	body:destroy()
end

-- Being taken --------------------------------------------------------------------------------------

local LINES = {
	crawler = "She heard you.",
	mimic = "It has your voice now.",
	silent = "You looked away.",
	lights = "You followed the lights.",
} :: { [string]: string }

local function take(kind: string)
	busy = true
	State.set("held", true)
	local level = State.settings.intensity
	if kind == "lights" then
		Hud.black(1, 0)
		Audio.play("whisper_long", nil, { bus = "scare", volume = 1.4 })
		Audio.play("boom")
		task.wait(1.6)
	elseif level == 0 then
		Audio.play("sting_soft")
		Hud.black(1, 0.8)
		task.wait(1)
	else
		Audio.play(SCREAM[kind] or "scream_watcher", nil, { volume = if level == 1 then 0.6 else 1 })
		if level == 2 then
			Audio.play("boom")
		end
		Hud.black(0, 0)
		lunge(kind, Players.LocalPlayer.UserId, if level == 1 then 0.7 else 1.25, level == 1)
		Hud.black(1, 0)
	end
	Hud.whisper(LINES[kind] or "It remembers you.")
end

local function wake()
	busy = false
	Feel.take("scare", nil)
	dark()
	State.set("held", false)
	Hud.whisper(nil)
	Scenery.pulse(-0.8, 0.3, 5)
	Hud.black(0, 1.6)
	Audio.play("breath_scared", nil, { bus = "voice" })
end

-- The smaller ones ------------------------------------------------------------------------------------

local kinds: { [string]: (any) -> () } = {}

function kinds.shake(data)
	local power = data.power or 0.5
	if data.at then
		power *= math.clamp(1.3 - (data.at - Workspace.CurrentCamera.CFrame.Position).Magnitude / 60, 0, 1)
	end
	Feel.shake(power)
end

function kinds.face(data)
	if busy then
		return
	end
	local level = State.settings.intensity
	if level == 0 then
		Audio.play("sting_soft")
		Scenery.pulse(-0.9, 0.35, 2)
		return
	end
	busy = true
	Audio.play(if level == 2 then "sting" else "sting_soft")
	if level == 2 then
		Audio.play(SCREAM[data.kind] or "scream_watcher", nil, { volume = 0.7, length = 0.8 })
	end
	State.set("held", true)
	lunge(data.kind, data.face, if level == 2 then 0.62 else 0.4, level == 1)
	Hud.black(1, 0)
	task.wait(0.25)
	busy = false
	State.set("held", false)
	Hud.black(0, 0.9)
	Scenery.pulse(-0.7, 0.3, 4)
end

-- It's in front of you, and then it isn't.
function kinds.glimpse(data)
	local level = State.settings.intensity
	if level == 0 or busy then
		Audio.play("sting_soft", nil, { volume = 0.6 })
		return
	end
	local eye = Workspace.CurrentCamera.CFrame
	local way = Vector3.new(eye.LookVector.X, 0, eye.LookVector.Z)
	if way.Magnitude < 0.1 then
		return
	end
	way = way.Unit
	local character = Players.LocalPlayer.Character
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = if character then { character } else {}
	params.FilterType = Enum.RaycastFilterType.Exclude
	local hit = Workspace:Raycast(eye.Position, way * 11, params)
	local far = if hit then hit.Distance - 1.6 else 9
	if far < 4 then
		Audio.play("sting_soft")
		return
	end
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local floor = if root then root.Position.Y - 3 else eye.Position.Y - 4.5
	local spot = Vector3.new(eye.Position.X, floor, eye.Position.Z) + way * far
	local body = Bodies.any(data.kind)
	body:set("stand")
	body:step(0, CFrame.lookAt(spot, spot - way), true)
	Audio.play(if level == 2 then "sting" else "sting_soft")
	Feel.shake(0.6)
	task.wait(if level == 2 then 0.5 else 0.3)
	body:destroy()
end

-- Something goes past at the end of the corridor.
function kinds.cross(data)
	local body = Bodies.any(data.kind, data.face)
	local at: CFrame = data.at
	local still = data.still or 0.5
	local side = if math.random() < 0.5 then -1 else 1
	local started = os.clock()
	body:set("stand")
	body:step(0, at, true)
	if State.settings.intensity > 0 then
		Audio.play("sting_soft", nil, { volume = 0.45 })
	end
	while true do
		local dt = RunService.Heartbeat:Wait()
		local t = os.clock() - started
		if t > still + 0.7 then
			break
		elseif t > still then
			body:set("walk")
			local k = (t - still) / 0.7
			body.speed = 14
			body:step(dt, at * CFrame.Angles(0, -side * math.pi / 2 * math.min(1, k * 3), 0) + at.RightVector * side * k * k * 11)
			body:fade(math.clamp(k * 1.6 - 0.6, 0, 1))
		else
			body:step(dt, at)
		end
	end
	body:destroy()
end

-- All of them. Every bed was made.
function kinds.gathering(data)
	local count = if State.quality() == 1 then 7 else 14
	local eye = Workspace.CurrentCamera.CFrame.Position
	local center: Vector3 = data.center
	local bodies = {}
	for i = 1, count do
		local a = i / count * math.pi * 2
		local p = center + Vector3.new(math.cos(a) * (data.w / 2 - 2), 0, math.sin(a) * (data.d / 2 - 2))
		if (Vector3.new(eye.X, p.Y, eye.Z) - p).Magnitude > 4 then
			local body = Bodies.make("staff", i)
			body:set("stand")
			body:step(0, CFrame.lookAt(p, Vector3.new(eye.X, p.Y, eye.Z)), true)
			table.insert(bodies, body)
		end
	end
	Audio.play("whisper_long", nil, { bus = "scare" })
	task.wait(if State.settings.intensity == 0 then 0.8 else 1.7)
	for _, body in bodies do
		body:destroy()
	end
end

-- On the other side of the locker door, listening.
function kinds.near(data)
	Feel.shake(0.18)
	Scenery.pulse(-0.5, 0.25, 2)
	Audio.play("crawler_breath", data.at + Vector3.new(0, 2, 0), { volume = 0.8 })
end

function kinds.torch(data)
	Feel.torchOut(data.seconds)
	Audio.play("light_buzz", nil, { length = data.seconds, volume = 0.6 })
end

function kinds.extra(data)
	Hud.extra(data.seconds)
end

function kinds.bed(data)
	Audio.bed(data.bed)
	Scenery.mood(data.bed)
end

function kinds.timer(data)
	Hud.timer(data)
end

function kinds.drain(data)
	local water = data.part
	if water then
		TweenService:Create(water, TweenInfo.new(data.seconds, Enum.EasingStyle.Sine), { CFrame = water.CFrame - Vector3.new(0, data.down, 0) }):Play()
		task.wait(data.seconds)
		if water.Parent then
			water.LocalTransparencyModifier = 1
		end
	end
end

function kinds.blink(data)
	Hud.black(1, 0)
	task.wait(data.seconds)
	if not busy then
		Hud.black(0, 0.5)
	end
end

function kinds.clock(data)
	Hud.clock(`03:{string.format("%02d", data.minute)}`, data.minute >= 14)
end

function kinds.hour(data)
	Hud.clock(`{data.hour} A.M.`, false)
end

function kinds.shift(data)
	Hud.shift(data)
end

function kinds.era(data)
	Hud.black(1, 0)
	Scenery.era(data.era)
	Scenery.mood(if data.era == "97" then "night" else "nightnow", 0)
	Audio.bed(if data.era == "97" then "night" else "nightnow")
	task.wait(0.28)
	Hud.black(0, 1.1)
end

function Scares.play(kind: string, data: any)
	local fn: any = kinds[kind]
	if fn == nil then
		warn(`[Scares] Nothing called {kind}`)
		return
	end
	local _ = (fn :: any)(data)
end

-- What the new chapter expects: nothing left over.
function Scares.reset()
	busy = false
	Feel.take("scare", nil)
	dark()
	State.set("held", false)
	Hud.whisper(nil)
	Hud.timer(nil)
	Hud.clock(nil, false)
	Hud.shift(nil)
end

function Scares.start()
	Net.event("Scare").OnClientEvent:Connect(Scares.play)
	Net.event("Taken").OnClientEvent:Connect(function(kind)
		if kind then
			take(kind)
		else
			wake()
		end
	end)
end

Scares.lunge = lunge

return Scares
