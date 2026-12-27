--!strict
-- Sky, light, fog and which song plays, for wherever the player is standing.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Islands = require(Shared.Config.Islands)
local State = require(script.Parent.Parent.State)
local Audio = require(script.Parent.Parent.Audio)
local Folk = require(script.Parent.Folk)
local Fx = require(script.Parent.Fx)
local Movement = require(script.Parent.Movement)

local Ambience = {}

local atmosphere: Atmosphere
local correction: ColorCorrectionEffect
local current = ""

type Mood = { clock: number, ambient: Color3, sky: Color3, haze: number, density: number, tint: Color3, song: string }

local jungle: Mood = {
	clock = 15,
	ambient = Color3.fromRGB(128, 150, 150),
	sky = Color3.fromRGB(150, 226, 214),
	haze = 1.4,
	density = 0.3,
	tint = Color3.fromRGB(255, 252, 240),
	song = "jungle",
}

-- Events and the collapse can take over the mood for a while.
Ambience.override = nil :: { key: string, mood: { [string]: any } }?

local function apply(key: string, mood: Mood)
	if key == current then
		return
	end
	current = key
	Fx.tween(Lighting, 1.2, { ClockTime = mood.clock, Ambient = mood.ambient, OutdoorAmbient = mood.ambient:Lerp(Color3.new(1, 1, 1), 0.15) })
	Fx.tween(atmosphere, 1.2, { Color = mood.sky, Decay = mood.sky:Lerp(Color3.new(1, 1, 1), 0.3), Haze = mood.haze, Density = mood.density })
	Fx.tween(correction, 1.2, { TintColor = mood.tint })
	Audio.song(mood.song)
end

function Ambience.step()
	local key: string
	local mood: Mood
	if State.rift then
		key, mood = "jungle", jungle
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
	apply(key, mood)
end

function Ambience.start()
	atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.24
	atmosphere.Offset = 0.2
	atmosphere.Glare = 0
	atmosphere.Parent = Lighting
	correction = Instance.new("ColorCorrectionEffect")
	correction.Saturation = 0.12
	correction.Contrast = 0.05
	correction.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.5
	bloom.Size = 20
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
	State.watch({ "settings" }, function(profile)
		bloom.Enabled = not profile.settings.lowfx
		Lighting.GlobalShadows = not profile.settings.lowfx
	end)
end

return Ambience
