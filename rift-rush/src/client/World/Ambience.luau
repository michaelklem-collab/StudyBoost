--!strict
-- Sky, light, fog and which song plays, for wherever the player is standing.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Islands = require(Shared.Config.Islands)
local Haven = require(Shared.Config.Haven)
local Wilds = require(Shared.Config.Wilds)
local Voxels = require(Shared.Lib.Voxels)
local State = require(script.Parent.Parent.State)
local Audio = require(script.Parent.Parent.Audio)
local Folk = require(script.Parent.Folk)
local Fx = require(script.Parent.Fx)
local Garnish = require(script.Parent.Garnish)
local Skyline = require(script.Parent.Skyline)
local Movement = require(script.Parent.Movement)

local Ambience = {}

local clouds: Clouds?
local atmosphere: Atmosphere
local correction: ColorCorrectionEffect
local current = ""

type Mood = { clock: number, ambient: Color3, sky: Color3, haze: number, density: number, tint: Color3, song: string }

-- The Wilds have a real day. Hour, light, haze colour, haze, thickness, tint.
local HOURS: { { any } } = {
	{ 0, Color3.fromRGB(52, 58, 86), Color3.fromRGB(40, 50, 84), 1, 0.3, Color3.fromRGB(214, 224, 255) },
	{ 5, Color3.fromRGB(64, 66, 92), Color3.fromRGB(86, 82, 116), 1.4, 0.34, Color3.fromRGB(226, 226, 250) },
	{ 6.6, Color3.fromRGB(122, 104, 104), Color3.fromRGB(240, 176, 136), 2, 0.36, Color3.fromRGB(255, 236, 218) },
	{ 9, Color3.fromRGB(128, 130, 132), Color3.fromRGB(196, 214, 230), 1.2, 0.3, Color3.fromRGB(255, 252, 244) },
	{ 13, Color3.fromRGB(134, 138, 142), Color3.fromRGB(190, 212, 232), 0.9, 0.27, Color3.fromRGB(255, 255, 252) },
	{ 16.6, Color3.fromRGB(132, 126, 120), Color3.fromRGB(222, 208, 190), 1.2, 0.29, Color3.fromRGB(255, 248, 234) },
	{ 18, Color3.fromRGB(116, 92, 92), Color3.fromRGB(244, 158, 108), 2.2, 0.36, Color3.fromRGB(255, 230, 208) },
	{ 19.2, Color3.fromRGB(72, 68, 96), Color3.fromRGB(112, 88, 124), 1.6, 0.34, Color3.fromRGB(230, 222, 246) },
	{ 24, Color3.fromRGB(52, 58, 86), Color3.fromRGB(40, 50, 84), 1, 0.3, Color3.fromRGB(214, 224, 255) },
}

-- What time it is down there, the same for everyone. Nights go by faster than days.
function Ambience.clock(serverTime: number): number
	local t = serverTime / (Wilds.DAY_MINUTES * 60) % 1
	return if t < 0.76 then 6 + t / 0.76 * 13 else (19 + (t - 0.76) / 0.24 * 11) % 24
end

local function outdoors(serverTime: number): Mood
	local clock = Ambience.clock(serverTime)
	for i = 1, #HOURS - 1 do
		local a, b = HOURS[i], HOURS[i + 1]
		if clock < b[1] then
			local t = (clock - a[1]) / (b[1] - a[1])
			return {
				clock = clock,
				ambient = a[2]:Lerp(b[2], t),
				sky = a[3]:Lerp(b[3], t),
				haze = a[4] + (b[4] - a[4]) * t,
				density = a[5] + (b[5] - a[5]) * t,
				tint = a[6]:Lerp(b[6], t),
				song = if clock < 6 or clock > 19 then "night" else "wilds",
			}
		end
	end
	error("no such hour")
end

local jungle: Mood = {
	clock = 15,
	ambient = Color3.fromRGB(122, 132, 130),
	sky = Color3.fromRGB(176, 212, 208),
	haze = 1.4,
	density = 0.3,
	tint = Color3.fromRGB(255, 252, 240),
	song = "jungle",
}

-- Blue hour, for ever, with the aurora out.
local frostfall: Mood = {
	clock = 5.35,
	ambient = Color3.fromRGB(126, 142, 176),
	sky = Color3.fromRGB(150, 186, 226),
	haze = 1.9,
	density = 0.33,
	tint = Color3.fromRGB(236, 244, 255),
	song = "frostfall",
}

-- It's always one in the morning, and nobody's gone home.
local glitchcity: Mood = {
	clock = 1,
	ambient = Color3.fromRGB(116, 98, 150),
	sky = Color3.fromRGB(124, 62, 158),
	haze = 2.4,
	density = 0.32,
	tint = Color3.fromRGB(250, 238, 255),
	song = "glitchcity",
}

local WORLDS: { [string]: Mood } = { jungle = jungle, frostfall = frostfall, glitchcity = glitchcity }

-- Skyhaven sits in a long golden afternoon.
local haven: Mood = {
	clock = 16.4,
	ambient = Color3.fromRGB(140, 130, 128),
	sky = Color3.fromRGB(240, 212, 186),
	haze = 1.3,
	density = 0.22,
	tint = Color3.fromRGB(255, 248, 238),
	song = "haven",
}

-- Events and the collapse can take over the mood for a while.
Ambience.override = nil :: { key: string, mood: { [string]: any } }?

local lastDay = 0

local function apply(key: string, mood: Mood, changing: boolean)
	if key == current then
		-- The day moves on by itself; nudge things along twice a second.
		if changing and os.clock() - lastDay > 0.5 then
			lastDay = os.clock()
			Lighting.ClockTime = mood.clock
			Lighting.Ambient = mood.ambient:Lerp(Color3.new(), 0.45)
			Lighting.OutdoorAmbient = mood.ambient
			atmosphere.Color = mood.sky
			atmosphere.Decay = mood.sky:Lerp(Color3.new(0.4, 0.45, 0.55), 0.5)
			atmosphere.Haze = mood.haze
			atmosphere.Density = mood.density
			correction.TintColor = mood.tint
			Garnish.air(if mood.song == "night" then Color3.fromRGB(214, 255, 150) else mood.sky:Lerp(Color3.fromRGB(255, 250, 214), 0.7), mood.song == "night")
			Audio.song(mood.song)
		end
		return
	end
	current = key
	if clouds then
		clouds.Enabled = State.rift == nil
	end
	Fx.tween(Lighting, 1.2, { ClockTime = mood.clock, Ambient = mood.ambient:Lerp(Color3.new(), 0.3), OutdoorAmbient = mood.ambient })
	Fx.tween(atmosphere, 1.2, { Color = mood.sky, Decay = mood.sky:Lerp(Color3.new(0.4, 0.45, 0.55), 0.4), Haze = mood.haze, Density = mood.density })
	Fx.tween(correction, 1.2, { TintColor = mood.tint })
	local world = if State.rift then State.rift.world else nil
	Garnish.weather(world)
	local night = mood.clock < 5 or mood.clock > 19.5
	Garnish.air(if night then Color3.fromRGB(214, 255, 150) else mood.sky:Lerp(Color3.fromRGB(255, 250, 214), 0.7), night)
	Skyline.tint(if world == "glitchcity" then Color3.fromRGB(150, 60, 190) elseif night then Color3.fromRGB(104, 96, 190) else mood.sky, if night then 0.02 else 0.09)
	Audio.song(mood.song)
end

function Ambience.inHaven(): boolean
	local root = Movement.root()
	return State.rift == nil and root ~= nil and Haven.near(root.Position)
end

-- Down on the land, or gliding over it.
function Ambience.inWilds(): boolean
	local root = Movement.root()
	return State.rift == nil and root ~= nil and (root.Position.Y < 60 or Movement.riding())
end

function Ambience.step()
	local key: string
	local mood: Mood
	local changing = false
	if State.rift then
		key, mood = State.rift.world, WORLDS[State.rift.world]
	elseif Ambience.inWilds() then
		key, mood, changing = "wilds", outdoors(Workspace:GetServerTimeNow()), true
	elseif Ambience.inHaven() then
		key, mood = "haven", haven
	else
		local root = Movement.root()
		local island = (if root then Folk.islandAt(root.Position) else nil) or Folk.myIsland()
		local id = if island then island:GetAttribute("Theme") :: string? else nil
		local theme = Islands.themeById[id or "sunny"] or Islands.themes[1]
		key = "island_" .. theme.id
		mood = {
			clock = theme.clock,
			ambient = theme.ambient,
			sky = theme.sky,
			haze = theme.haze,
			density = 0.24,
			tint = Color3.new(1, 1, 1),
			song = theme.song,
		}
	end
	local override = Ambience.override
	if override then
		key ..= override.key
		mood = table.clone(mood)
		for field, value in override.mood do
			(mood :: any)[field] = value
		end
	end
	apply(key, mood, changing)
end

function Ambience.start()
	atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.24
	atmosphere.Offset = 0.2
	atmosphere.Glare = 0
	atmosphere.Parent = Lighting
	correction = Instance.new("ColorCorrectionEffect")
	correction.Saturation = 0.06
	correction.Contrast = 0.08
	correction.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.45
	bloom.Size = 30
	bloom.Threshold = 1.5
	bloom.Parent = Lighting
	clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds")
	if not clouds then
		local fresh = Instance.new("Clouds")
		fresh.Cover = 0.58
		fresh.Density = 0.42
		fresh.Parent = Workspace.Terrain
		clouds = fresh
	end
	Voxels.dress(Workspace.Terrain)
	-- Far hills soften a little, the way a camera sees them.
	local blur = Instance.new("DepthOfFieldEffect")
	blur.FarIntensity = 0.12
	blur.NearIntensity = 0
	blur.FocusDistance = 120
	blur.InFocusRadius = 260
	blur.Parent = Lighting
	State.watch({ "settings" }, function(profile)
		bloom.Enabled = not profile.settings.lowfx
		blur.Enabled = not profile.settings.lowfx
		Lighting.GlobalShadows = not profile.settings.lowfx
	end)
end

return Ambience
