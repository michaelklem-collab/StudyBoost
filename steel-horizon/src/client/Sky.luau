--!nonstrict
-- Sun, sky, clouds, haze and weather. Everything eases, so a storm rolls in rather than
-- switching on. Night brings lamps up; lightning lights the whole field.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local Maps = require(ReplicatedStorage.Shared.Defs.Maps)
local Settings = require(script.Parent.Settings)
local Audio = require(script.Parent.Audio)
local Fx = require(script.Parent.Fx)
local ViewFx = require(script.Parent.ViewFx)
local K = {}
K.snap = true -- jump straight to the target weather
K.greyout, K.redout, K.blur = 0, 0, false
K.inside = false -- in the briefing hall: its own light, no weather
local match = ReplicatedStorage:WaitForChild("Match")
local rgb = Color3.fromRGB

local function make(class: string, parent, props)
	local i = parent:FindFirstChildOfClass(class) or Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end

local sky = make("Sky", Lighting, { SunAngularSize = 26, MoonAngularSize = 9, StarCount = 4200, CelestialBodiesShown = true })
local atmo = make("Atmosphere", Lighting, { Density = 0.3, Offset = 0.2, Glare = 0.3, Haze = 1.5 })
local bloom = make("BloomEffect", Lighting, { Intensity = 0.55, Size = 30, Threshold = 1.35 })
local rays = make("SunRaysEffect", Lighting, { Intensity = 0.07, Spread = 0.75 })
local grade = make("ColorCorrectionEffect", Lighting, {})
local dof = make("DepthOfFieldEffect", Lighting, { Enabled = false, FarIntensity = 0.12, NearIntensity = 0, FocusDistance = 60, InFocusRadius = 90 })
local clouds = make("Clouds", workspace.Terrain, { Cover = 0.5, Density = 0.5 })
K.grade, K.dof, K.atmo = grade, dof, atmo

-- cover, density add, haze add, atmosphere density, wind, rain, snow, dust, dim, wet
local W = {
	clear = { 0, 0, 0, 0.27, 0.15, 0, 0, 0, 0, 0 },
	rain = { 0.3, 0.25, 1.6, 0.36, 0.4, 0.6, 0, 0, 0.35, 1 },
	storm = { 0.46, 0.4, 2.6, 0.42, 0.95, 1, 0, 0, 0.58, 1 },
	fog = { 0.2, 0.1, 4.6, 0.62, 0.05, 0, 0, 0, 0.18, 0.4 },
	snow = { 0.26, 0.14, 2.2, 0.42, 0.25, 0, 0.55, 0, 0.18, 0 },
	blizzard = { 0.36, 0.2, 5.4, 0.66, 1, 0, 1, 0, 0.32, 0 },
	dust = { 0, 0, 3.4, 0.5, 0.6, 0, 0, 0.5, 0.12, 0 },
	sandstorm = { 0.05, 0.1, 7, 0.72, 1, 0, 0, 1, 0.32, 0 },
}
local cur = table.clone(W.clear)
K.state = cur

-- precipitation is a box of particles that travels with the camera
local host = Instance.new("Part")
host.Anchored, host.CanCollide, host.CanQuery, host.CanTouch, host.Transparency = true, false, false, false, 1
host.Size = Vector3.new(90, 1, 90)
host.Parent = workspace
local seq, hue = Fx.seq, Fx.hue
local rain = Fx.emitter(host, { tex = Fx.TEX.smoke, color = hue(rgb(196, 210, 222)), size = seq(0.22), alpha = seq(0.45, 0.6), life = { 0.5, 0.62 }, speed = { 125, 150 }, spread = 2, dir = Enum.NormalId.Bottom, rate = 1, on = false, rot = 0 })
rain.Squash = seq(3)
rain.Rotation = NumberRange.new(0)
rain.Orientation = Enum.ParticleOrientation.VelocityParallel
local flakes = Fx.emitter(host, { tex = Fx.TEX.spark, color = hue(rgb(248, 251, 255)), size = seq(0.3, 0.26), alpha = seq(0.15, 0.2, 1), life = { 3, 4.6 }, speed = { 14, 24 }, spread = 24, dir = Enum.NormalId.Bottom, rate = 1, on = false, influence = 1 })
local grit = Fx.emitter(host, { tex = Fx.TEX.puff, color = hue(rgb(206, 180, 134)), size = seq(9, 22, 26), alpha = seq(1, 0.86, 1), life = { 1.6, 2.8 }, speed = { 6, 16 }, spread = 180, rate = 1, on = false })

function K.hour(): number
	local t0, at, rate = match:GetAttribute("Clock0") or 16, match:GetAttribute("ClockAt") or 0, match:GetAttribute("ClockRate") or 0
	return (t0 + (workspace:GetServerTimeNow() - at) * rate) % 24
end

local flashT, nextBolt = 0, 0
local lastPos = Vector3.zero
local held = 1
local function follow(dt: number, cam: Vector3)
	-- precipitation is shifted ahead of a fast camera
	local vel = if dt > 0 then (cam - lastPos) / dt else Vector3.zero
	lastPos = cam
	if vel.Magnitude > 2000 then
		vel = Vector3.zero
	end
	host.CFrame = CFrame.new(cam + Vector3.new(0, 26, 0) + vel * 0.32)
	return vel
end
function K.update(frame: number)
	-- light changes slowly: ten updates a second look the same as sixty
	held += frame
	if K.inside then
		if held >= 0.1 then
			held = 0
			Lighting.ClockTime, Lighting.Brightness, Lighting.ExposureCompensation = 12, 2.1, 0.15
			Lighting.Ambient, Lighting.OutdoorAmbient = rgb(182, 186, 204), rgb(182, 186, 204)
			Lighting.GlobalShadows = Settings.q().shadows
			atmo.Density, atmo.Haze, atmo.Glare = 0, 0, 0
			rays.Intensity, bloom.Intensity = 0, 0.5
			grade.Contrast, grade.Saturation, grade.Brightness, grade.TintColor = 0.08, 0.02, 0, Color3.new(1, 1, 1)
			rain.Enabled, flakes.Enabled, grit.Enabled, dof.Enabled = false, false, false, false
			Audio.weather.wind, Audio.weather.rain, Audio.weather.snow = 0, 0, 0
		end
		K.snap = true
		return
	end
	if held < 0.1 and flashT <= 0 and not K.snap and K.greyout + K.redout < 0.01 and dof.Enabled == K.blur then
		if rain.Enabled or flakes.Enabled or grit.Enabled then
			follow(frame, workspace.CurrentCamera.CFrame.Position)
		end
		return
	end
	local dt = held
	held = 0
	local def = Maps[match:GetAttribute("Map") or "Countryside"] or Maps.Countryside
	local target = W[match:GetAttribute("Weather") or "clear"] or W.clear
	local k = math.min(1, dt * 0.16)
	if K.snap then
		k, K.snap = 1, false
	end
	for i = 1, 10 do
		cur[i] += (target[i] - cur[i]) * k
	end
	local q = Settings.q()
	local hour = K.hour()
	Lighting.ClockTime = hour
	Lighting.GeographicLatitude = if def.biome == "desert" then 26 else 50
	-- height of the sun: 0 horizon, 1 zenith
	local sun = math.sin((hour - 6) / 12 * math.pi)
	local day = math.clamp(sun * 5 + 0.3, 0, 1)
	local golden = math.clamp(1 - math.abs(sun - 0.06) / 0.34, 0, 1)
	local night = 1 - day
	ViewFx.night, ViewFx.wet, ViewFx.humidity = night, cur[10] > 0.5, math.clamp(def.sky.clouds + cur[1], 0, 1)
	local tint = Color3.fromRGB(def.sky.tint[1], def.sky.tint[2], def.sky.tint[3])
	local dim = cur[9]
	Lighting.Brightness = (0.3 + 2.9 * day) * (1 - dim * 0.72)
	-- shadows are blue and never black: that is most of what makes a scene look drawn
	Lighting.Ambient = rgb(34, 38, 62):Lerp(rgb(112, 118, 142), day)
	Lighting.OutdoorAmbient = rgb(46, 56, 96):Lerp(rgb(156, 172, 206), day):Lerp(rgb(190, 146, 140), golden * 0.35)
	Lighting.ColorShift_Top = Color3.new():Lerp(rgb(255, 176, 104), golden * 0.55 * (1 - dim))
	Lighting.ColorShift_Bottom = rgb(20, 24, 30)
	Lighting.ExposureCompensation = 0.06 + golden * 0.12 + night * 0.35 - dim * 0.05
	Lighting.ShadowSoftness = 0.1 + dim * 0.6 -- crisp edges, as if cut from paper
	Lighting.GlobalShadows = q.shadows
	local cam = workspace.CurrentCamera.CFrame.Position
	local thin = 1 - math.clamp((cam.Y - 300) / 3200, 0, 0.72) -- clear air up high
	atmo.Density = cur[4] * 0.85 * (0.35 + 0.65 * thin)
	atmo.Haze = (def.sky.haze * 0.3 + cur[3]) * thin
	atmo.Offset = 0.1 + 0.3 * (1 - dim) * (1 - cur[4])
	atmo.Glare = golden * 0.9 * (1 - dim)
	atmo.Color = rgb(150, 206, 250):Lerp(tint, 0.2):Lerp(rgb(255, 188, 140), golden * 0.55 * (1 - dim)):Lerp(rgb(206, 176, 128), math.min(cur[8] * 1.1, 0.9)):Lerp(rgb(26, 32, 48), night * 0.92)
	atmo.Decay = rgb(92, 160, 232):Lerp(rgb(255, 128, 84), golden * 0.8 * (1 - dim)):Lerp(rgb(168, 128, 80), cur[8] * 0.8):Lerp(rgb(12, 16, 28), night * 0.9)
	clouds.Enabled = q.clouds
	-- in fair weather the round clouds in Scenery do most of the work
	clouds.Cover = math.clamp(def.sky.clouds * 0.6 + cur[1], 0, 1)
	ViewFx.dim = dim
	clouds.Density = math.clamp(def.sky.density + cur[2], 0, 1)
	clouds.Color = rgb(255, 255, 255):Lerp(rgb(255, 206, 172), golden * 0.7):Lerp(rgb(112, 118, 128), dim):Lerp(rgb(36, 42, 58), night * 0.85)
	rays.Intensity = (0.05 + golden * 0.14) * (1 - dim) * day
	bloom.Intensity = 0.4 + golden * 0.3 + night * 0.4
	grade.Contrast = 0.15 + golden * 0.03 - cur[4] * 0.06
	grade.Saturation = (if def.biome == "snow" then 0.12 else 0.2) - dim * 0.2 + K.greyout * -1
	grade.TintColor = Color3.new(1, 1, 1):Lerp(rgb(255, 238, 220), golden * 0.6):Lerp(rgb(214, 226, 255), night * 0.5):Lerp(rgb(255, 168, 150), K.redout)
	grade.Brightness = -K.greyout * 0.42
	-- wind
	Fx.wind = workspace.GlobalWind
	Audio.weather.wind, Audio.weather.rain, Audio.weather.snow = cur[5], cur[6], cur[7]
	local vel = follow(dt, cam)
	local low = math.clamp(1 - (cam.Y - 1100) / 400, 0, 1)
	rain.Enabled = cur[6] > 0.05 and low > 0
	rain.Rate = 520 * cur[6] * low * q.fx
	rain.Acceleration = Fx.wind * 2 - vel * 0.2
	flakes.Enabled = cur[7] > 0.05 and low > 0
	flakes.Rate = 420 * cur[7] * low * q.fx
	flakes.Acceleration = Fx.wind * (0.5 + cur[5] * 2)
	grit.Enabled = cur[8] > 0.05 and low > 0
	grit.Rate = 34 * cur[8] * low * q.fx
	grit.Acceleration = Fx.wind * 1.6
	-- lightning
	if cur[6] > 0.8 and os.clock() > nextBolt then
		nextBolt = os.clock() + math.random(5, 17)
		local a = math.random() * math.pi * 2
		K.bolt(cam + Vector3.new(math.cos(a), 0, math.sin(a)) * math.random(900, 2600))
	end
	if flashT > 0 then
		flashT -= dt
		local f = math.max(flashT, 0) / 0.35 * (0.6 + 0.4 * math.sin(flashT * 90))
		Lighting.Brightness += f * 5
		Lighting.ExposureCompensation += f * 0.9
	end
	dof.Enabled = q.blur and K.blur
end

function K.bolt(at: Vector3)
	flashT = 0.35
	local top = Vector3.new(at.X, 1150, at.Z)
	local p = top
	for _ = 1, 15 do
		local n = p + Vector3.new(math.random(-46, 46), -76, math.random(-46, 46))
		local seg = Instance.new("Part")
		seg.Anchored, seg.CanCollide, seg.CanQuery, seg.CanTouch, seg.CastShadow = true, false, false, false, false
		seg.Material, seg.Color = Enum.Material.Neon, rgb(214, 226, 255)
		seg.Size = Vector3.new(2.2, 2.2, (n - p).Magnitude)
		seg.CFrame = CFrame.lookAt((p + n) / 2, n)
		seg.Parent = Fx.folder
		task.delay(0.22, function()
			seg:Destroy()
		end)
		p = n
	end
	local d = (workspace.CurrentCamera.CFrame.Position - at).Magnitude
	task.delay(d / 1100, function()
		Audio.ui("thunder", math.clamp(1.7 - d / 2200, 0.3, 1.4), 0.85 + math.random() * 0.3)
	end)
end

-- street and base lighting
local lamps = {}
local lampOn = nil
local function lampAdded(p)
	local l = Instance.new("SpotLight")
	l.Face, l.Range, l.Angle, l.Brightness, l.Shadows, l.Enabled = Enum.NormalId.Bottom, 46, 110, 3.4, false, false
	l.Color = rgb(255, 214, 158)
	l.Parent = p
	lamps[p] = l
	p.Material = if lampOn then Enum.Material.Neon else Enum.Material.Glass
end
for _, p in CollectionService:GetTagged("Lamp") do
	lampAdded(p)
end
CollectionService:GetInstanceAddedSignal("Lamp"):Connect(lampAdded)
CollectionService:GetInstanceRemovedSignal("Lamp"):Connect(function(p)
	lamps[p] = nil
end)
function K.slow()
	local on = ViewFx.night > 0.35 or cur[9] > 0.5
	if on ~= lampOn then
		lampOn = on
		for p in lamps do
			p.Material = if on then Enum.Material.Neon else Enum.Material.Glass
		end
	end
	-- every lamp glows, but only the nearest few actually cast light
	local cam = workspace.CurrentCamera.CFrame.Position
	local near = {}
	for p, l in lamps do
		local d = (p.Position - cam).Magnitude
		if on and d < 460 then
			table.insert(near, { l = l, d = d })
		elseif l.Enabled then
			l.Enabled = false
		end
	end
	table.sort(near, function(a, b)
		return a.d < b.d
	end)
	for i, n in near do
		n.l.Enabled = i <= Settings.q().lamps
	end
	sky.StarCount = if ViewFx.night > 0.5 then 4200 else 0
end

return K
