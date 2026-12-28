--!strict
-- The air and the small moving things: fog and colour for each place, the two versions
-- of one night, letters that glow in the dark, the fire, and clocks that run backwards.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local State = require(script.Parent.Parent.State)
local Lights = require(script.Parent.Lights)
local Rooms = require(script.Parent.Rooms)
local Audio = require(script.Parent.Parent.Audio)

local Scenery = {}

local rgb = Color3.fromRGB

type Mood = { ambient: Color3, fog: Color3, near: number, far: number, tint: Color3, contrast: number, saturation: number, clock: number? }
local moods: { [string]: Mood } = {
	layby = { ambient = rgb(62, 74, 100), fog = rgb(26, 34, 50), near = 16, far = 170, tint = rgb(236, 240, 255), contrast = 0.024, saturation = -0.08 },
	yard = { ambient = rgb(36, 44, 60), fog = rgb(17, 22, 32), near = 14, far = 150, tint = rgb(226, 236, 255), contrast = 0.03, saturation = -0.16 },
	entrance = { ambient = rgb(32, 37, 35), fog = rgb(15, 18, 17), near = 16, far = 120, tint = rgb(238, 246, 232), contrast = 0.036, saturation = -0.12 },
	labs = { ambient = rgb(24, 32, 30), fog = rgb(13, 20, 19), near = 14, far = 105, tint = rgb(222, 246, 236), contrast = 0.036, saturation = -0.16 },
	tunnels = { ambient = rgb(38, 34, 27), fog = rgb(30, 25, 18), near = 8, far = 96, tint = rgb(255, 238, 212), contrast = 0.042, saturation = -0.1 },
	radio = { ambient = rgb(33, 37, 33), fog = rgb(16, 20, 17), near = 12, far = 105, tint = rgb(234, 250, 226), contrast = 0.036, saturation = -0.12 },
	source = { ambient = rgb(42, 54, 78), fog = rgb(25, 37, 60), near = 10, far = 130, tint = rgb(218, 230, 255), contrast = 0.048, saturation = -0.1 },
	night = { ambient = rgb(40, 34, 26), fog = rgb(24, 18, 11), near = 30, far = 170, tint = rgb(255, 238, 210), contrast = 0.012, saturation = 0.06 },
	nightnow = { ambient = rgb(24, 29, 34), fog = rgb(12, 16, 20), near = 12, far = 105, tint = rgb(224, 236, 246), contrast = 0.042, saturation = -0.24 },
	chase = { ambient = rgb(34, 20, 18), fog = rgb(24, 10, 9), near = 10, far = 90, tint = rgb(255, 222, 214), contrast = 0.054, saturation = -0.06 },
	dawn = { ambient = rgb(118, 106, 112), fog = rgb(196, 160, 146), near = 40, far = 420, tint = rgb(255, 240, 228), contrast = 0.006, saturation = -0.04, clock = 6.4 },
	safe = { ambient = rgb(38, 32, 25), fog = rgb(16, 13, 9), near = 20, far = 130, tint = rgb(255, 240, 216), contrast = 0.018, saturation = 0 },
}

local grade: ColorCorrectionEffect
local bloom: BloomEffect
local blur: BlurEffect
local depth: DepthOfFieldEffect
local mood = "layby"
local era = "now"

-- 0 in the dark to 1 as bright as it will go. Everybody's screen is different.
local function apply(seconds: number)
	local m = moods[mood]
	local lift = 0.55 + State.settings.gamma * 0.9
	local ambient = Color3.new(math.min(1, m.ambient.R * lift), math.min(1, m.ambient.G * lift), math.min(1, m.ambient.B * lift))
	local info = TweenInfo.new(seconds)
	TweenService:Create(Lighting, info, {
		Ambient = ambient,
		OutdoorAmbient = ambient,
		FogColor = m.fog,
		FogStart = m.near,
		FogEnd = m.far,
		ExposureCompensation = 0.05 + State.settings.gamma * 0.3,
	}):Play()
	TweenService:Create(grade, info, { TintColor = m.tint, Contrast = m.contrast, Saturation = m.saturation }):Play()
	Lighting.ClockTime = m.clock or 3.283
	Lighting.Brightness = if m.clock then 1.6 else 0.35
end

function Scenery.mood(name: string, seconds: number?)
	if moods[name] then
		mood = name
		apply(seconds or 2.5)
	end
end

function Scenery.quality()
	local q = State.quality()
	bloom.Enabled = q >= 2
	depth.Enabled = q >= 3
	Lighting.GlobalShadows = q >= 2
end

-- A short push of the picture: fear, a hit, a memory.
function Scenery.pulse(saturation: number, contrast: number, seconds: number)
	local m = moods[mood]
	grade.Saturation = saturation
	grade.Contrast = contrast
	TweenService:Create(grade, TweenInfo.new(seconds), { Saturation = m.saturation, Contrast = m.contrast }):Play()
end

function Scenery.blur(size: number, seconds: number)
	TweenService:Create(blur, TweenInfo.new(seconds), { Size = size }):Play()
end

-- Two versions of one night ----------------------------------------------------------------

local function dress(model: Instance)
	local mine = model:GetAttribute("Era") == era
	for _, item: any in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.LocalTransparencyModifier = if mine then 0 else 1
			if not item:GetAttribute("Shade") then
				item:SetAttribute("Shade", if item.CastShadow then 1 else 0)
			end
			item.CastShadow = mine and item:GetAttribute("Shade") == 1
		elseif item:IsA("SurfaceGui") or item:IsA("Light") then
			item.Enabled = mine
		end
	end
end

function Scenery.era(name: string)
	era = name
	for _, model in CollectionService:GetTagged("Era") do
		dress(model)
	end
end

function Scenery.eraNow(): string
	return era
end

-- Letters painted where the lights aren't ---------------------------------------------------

local marks: { [Instance]: number } = {}

local function showMarks()
	local torch = State.torch
	local eye = Workspace.CurrentCamera.CFrame
	for model in marks do
		local sheet = model:FindFirstChild("Words", true)
		if sheet and sheet:IsA("BasePart") then
			local far = (sheet.Position - eye.Position).Magnitude
			local dark = Lights.around(sheet.Position) < 0.22
			local want = if dark and not torch and far < 60 then 1 else 0
			local now = marks[model] + math.clamp(want - marks[model], -0.12, 0.03)
			marks[model] = now
			for _, label in model:GetDescendants() do
				if label:IsA("TextLabel") then
					label.TextTransparency = 1 - now * 0.92
				end
			end
		end
	end
end

-- The fire, and clocks ------------------------------------------------------------------------

local fires: { [Instance]: boolean } = {}
local clocks: { [Instance]: { part: BasePart, at: CFrame, rate: number }? } = {}

local function dressFire(glow: Instance)
	fires[glow] = true
	local fire = Instance.new("Fire")
	fire.Heat = 7
	fire.Size = 4
	fire.Color = rgb(255, 150, 70)
	fire.SecondaryColor = rgb(160, 60, 30)
	fire.Parent = glow
	local smoke = Instance.new("Smoke")
	smoke.Color = rgb(50, 50, 54)
	smoke.Opacity = 0.05
	smoke.RiseVelocity = 7
	smoke.Size = 1.5
	smoke.Parent = glow
end

local function tag(name: string, add: (Instance) -> (), remove: ((Instance) -> ())?)
	for _, item in CollectionService:GetTagged(name) do
		task.spawn(add, item)
	end
	CollectionService:GetInstanceAddedSignal(name):Connect(add)
	if remove then
		CollectionService:GetInstanceRemovedSignal(name):Connect(remove)
	end
end

function Scenery.start()
	grade = Instance.new("ColorCorrectionEffect")
	bloom = Instance.new("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.5, 26, 1.1
	blur = Instance.new("BlurEffect")
	blur.Size = 0
	depth = Instance.new("DepthOfFieldEffect")
	depth.FarIntensity, depth.NearIntensity, depth.FocusDistance, depth.InFocusRadius = 0.16, 0, 14, 34
	for _, effect: any in { grade, bloom, blur, depth } do
		effect.Parent = Lighting
	end
	for _, item in Lighting:GetChildren() do
		if item:IsA("Atmosphere") then
			item:Destroy() -- plain distance fog is what we want indoors
		end
	end
	apply(0)
	Scenery.quality()
	State.changed:connect(function(what: string)
		if what == "settings" then
			apply(0.4)
			Scenery.quality()
		end
	end)
	tag("Era", function(model)
		task.wait()
		dress(model)
	end)
	tag("Mark", function(model)
		marks[model] = 0
	end, function(model)
		marks[model] = nil
	end)
	tag("Fire", dressFire, function(glow)
		fires[glow] = nil
	end)
	tag("Backwards", function(model)
		task.wait()
		for _, item in model:GetDescendants() do
			if item:IsA("BasePart") and (item.Name == "Minute" or item.Name == "Hour") then
				clocks[item] = { part = item, at = item.CFrame, rate = if item.Name == "Minute" then 2.4 else 0.2 }
			end
		end
	end, function(model)
		for item in clocks do
			if item:IsDescendantOf(model) or not item.Parent then
				clocks[item] = nil
			end
		end
	end)

	local slow = 0
	RunService.Heartbeat:Connect(function(dt)
		local t = os.clock()
		for glow in fires do
			local light: any = glow:FindFirstChild("PointLight", true)
			if light then
				light.Brightness = 3.4 + math.noise(t * 5, 3) * (if State.settings.flashes then 1.1 else 0.3)
			end
		end
		for _, clock in clocks do
			if clock and clock.part.Parent then
				-- Round the middle of the face, which is where the pin is.
				local pin = clock.at * CFrame.new(0, -clock.part.Size.Y / 2, 0)
				clock.part.CFrame = pin * CFrame.Angles(0, 0, t * clock.rate) * CFrame.new(0, clock.part.Size.Y / 2, 0)
			end
		end
		slow += dt
		if slow > 0.1 then
			slow = 0
			showMarks()
			local room = Rooms.at(Workspace.CurrentCamera.CFrame.Position)
			Audio.room((room and room.model:GetAttribute("Reverb") :: string?) or "NoReverb")
		end
	end)
end

return Scenery
