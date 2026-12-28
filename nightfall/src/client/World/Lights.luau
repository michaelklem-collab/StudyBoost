--!strict
-- Every lamp in the station. The server says what each one is doing (on, off, flicker,
-- dying, dead); this makes it look like it, and decides which can afford shadows.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local State = require(script.Parent.Parent.State)

local Lights = {}

type Lamp = { model: Instance, glow: BasePart, light: any, color: Color3, bright: number, seed: number, level: number, shown: number, far: number }

local lamps: { [Instance]: Lamp } = {}
local DARK = Color3.fromRGB(40, 42, 40)
local RED = Color3.fromRGB(255, 40, 28)
local noise = math.noise

local function add(model: Instance)
	task.spawn(function()
		local glow = model:WaitForChild("Glow", 20)
		local light = glow and glow:WaitForChild("Light", 20)
		if not glow or not light or not model.Parent then
			return
		end
		lamps[model] = {
			model = model,
			glow = glow :: BasePart,
			light = light,
			color = (light :: any).Color,
			bright = (model:GetAttribute("Bright") :: number?) or 1.5,
			seed = math.random() * 1000,
			level = 1,
			shown = -1,
			far = 0,
		}
	end)
end

-- How bright a lamp in this mode is right now, 0 to 1.
function Lights.level(mode: string, t: number, seed: number, flashes: boolean): number
	if mode == "on" then
		-- Old tubes are never quite steady.
		return 0.96 + noise(t * 1.5, seed) * 0.08
	elseif mode == "flicker" then
		if not flashes then
			return 0.62 + math.sin(t * 0.9 + seed) * 0.16 -- a slow swell instead
		end
		local n = noise(t * 0.55, seed)
		if n < 0.12 then
			return 0.94
		end
		return if noise(t * 11, seed) > -0.08 then 0.85 else 0.08
	elseif mode == "dying" then
		if not flashes then
			return 0.28 + math.sin(t * 0.7 + seed) * 0.12
		end
		return if noise(t * 14, seed) > 0.1 then 0.7 else 0.03
	end
	return 0
end

local function step(dt: number)
	local eye = Workspace.CurrentCamera.CFrame.Position
	local t = os.clock()
	local quality = State.quality()
	local reach = ({ 75, 110, 150 })[quality]
	local shadows = ({ 1, 3, 6 })[quality]
	local fork = Players.LocalPlayer:GetAttribute("Fork")
	local near: { Lamp } = {}
	for _, lamp in lamps do
		lamp.far = (lamp.glow.Position - eye).Magnitude
		local mode = lamp.model:GetAttribute("Mode") :: string
		if mode == "fork" then
			-- Each of you sees your own lit way.
			mode = if lamp.model:GetAttribute("Zone") == fork then "on" else "off"
		end
		local want = Lights.level(mode, t, lamp.seed, State.settings.flashes)
		-- Flicker is instant; fading up and down isn't.
		local ease = if mode == "flicker" or mode == "dying" then 1 else 1 - math.exp(-dt * (if want > lamp.level then 5 else 16))
		lamp.level += (want - lamp.level) * ease
		local on = lamp.level > 0.02 and lamp.far < reach + lamp.light.Range
		if on then
			table.insert(near, lamp)
		elseif lamp.light.Enabled then
			lamp.light.Enabled = false
		end
		if math.abs(lamp.level - lamp.shown) > 0.015 then
			lamp.shown = lamp.level
			local color = if lamp.model:GetAttribute("Red") then RED else lamp.color
			lamp.light.Color = color
			lamp.light.Brightness = lamp.bright * lamp.level
			lamp.glow.Color = DARK:Lerp(color, math.min(1, lamp.level * 1.1))
			lamp.glow.Material = if lamp.level > 0.06 then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
	table.sort(near, function(a: Lamp, b: Lamp)
		return a.far < b.far
	end)
	for i, lamp in near do
		-- Phones get the nearest dozen; nobody sees the rest through the walls.
		local on = i <= ({ 10, 18, 30 })[quality]
		if lamp.light.Enabled ~= on then
			lamp.light.Enabled = on
		end
		local shade = i <= shadows
		if lamp.light.Shadows ~= shade then
			lamp.light.Shadows = shade
		end
	end
end

-- How lit a point is, for things that only show in the dark.
function Lights.around(p: Vector3): number
	local total = 0
	for _, lamp in lamps do
		local far = (lamp.glow.Position - p).Magnitude
		if far < lamp.light.Range then
			total += lamp.level * (1 - far / lamp.light.Range)
		end
	end
	return total
end

function Lights.start()
	for _, model in CollectionService:GetTagged("Lamp") do
		add(model)
	end
	CollectionService:GetInstanceAddedSignal("Lamp"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Lamp"):Connect(function(model)
		lamps[model] = nil
	end)
	RunService.Heartbeat:Connect(step)
end

return Lights
