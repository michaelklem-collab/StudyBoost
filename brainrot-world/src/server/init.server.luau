--!nonstrict
-- Starts the server: first the world, then the services that live in it.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
require(script.World.Hub).build()
require(script.World.Meadow).build()
require(script.World.Candy).build()

local function effect(class: string, props)
	local e = Instance.new(class) :: any
	for k, v in props do
		e[k] = v
	end
	e.Parent = Lighting
end
-- how all this looks in the end is decided on the clients (Sky), hour by hour
effect("Atmosphere", { Density = 0.24, Offset = 0.15, Color = Color3.fromRGB(206, 232, 255), Decay = Color3.fromRGB(150, 190, 255), Glare = 0.2, Haze = 1.2 })
effect("BloomEffect", { Intensity = 0.5, Size = 22, Threshold = 1.5 })
effect("ColorCorrectionEffect", { Saturation = 0.16, Contrast = 0.07 })
effect("SunRaysEffect", { Intensity = 0.07, Spread = 0.7 })
effect("DepthOfFieldEffect", { FarIntensity = 0.12, FocusDistance = 60, InFocusRadius = 150, NearIntensity = 0 })
local t = workspace.Terrain
t.WaterColor, t.WaterTransparency, t.WaterReflectance = Color3.fromRGB(40, 176, 236), 0.55, 0.35
t.WaterWaveSize, t.WaterWaveSpeed = 0.22, 9
local sky = t:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
sky.Cover, sky.Density, sky.Color = 0.52, 0.5, Color3.fromRGB(255, 255, 255)
sky.Parent = t

local Security = require(script.SecurityService)
local Data = require(script.PlayerDataService)
local Creatures = require(script.CreatureService)
require(script.RewardService).start(Creatures.gained)
Creatures.start()
require(script.FusionService).start()
require(script.ParkService).start()
require(script.EconomyService).start()
require(script.BuddyService).start()
require(script.RaceService).start()
require(script.EventService).start()
require(script.FindService).start()

-- the list in the corner of the screen
local function board(player)
	local f = Instance.new("Folder")
	f.Name = "leaderstats"
	for _, n in { "Level", "Kinds" } do
		local v = Instance.new("IntValue")
		v.Name = n
		v.Parent = f
	end
	f.Parent = player
end
local function score(player, d)
	local f = player:FindFirstChild("leaderstats")
	if f then
		f.Level.Value = player:GetAttribute("Level") or 1
		f.Kinds.Value = Data.count(d.seen)
	end
end
Players.PlayerAdded:Connect(board)
for _, p in Players:GetPlayers() do
	board(p)
end
table.insert(Data.onReady, function(player, d)
	Data.push(player)
	score(player, d)
end)
table.insert(Data.onChange, score)
Data.start()
Security.start() -- last: from now on requests are answered
