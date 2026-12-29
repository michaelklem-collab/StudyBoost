--!nonstrict
-- Starts the server: first the world, then the services that live in it.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
require(script.World.Hub).build()
require(script.World.Meadow).build()

local function effect(class: string, props)
	local e = Instance.new(class) :: any
	for k, v in props do
		e[k] = v
	end
	e.Parent = Lighting
end
effect("Atmosphere", { Density = 0.22, Offset = 0.1, Color = Color3.fromRGB(206, 232, 255), Decay = Color3.fromRGB(150, 190, 255), Glare = 0, Haze = 1.1 })
effect("BloomEffect", { Intensity = 0.35, Size = 18, Threshold = 1.6 })
effect("ColorCorrectionEffect", { Saturation = 0.12, Contrast = 0.04 })

local Security = require(script.SecurityService)
local Data = require(script.PlayerDataService)
require(script.CreatureService).start()
require(script.FusionService).start()
require(script.ParkService).start()
require(script.EconomyService).start()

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
