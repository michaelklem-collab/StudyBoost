--!nonstrict
-- Light and air: day and night, every dimension in its own colours, the look of the events, lamps
-- that come on in the dark, fireflies and petals, and grass round your feet. All of it only on this
-- screen, and the costly parts only with "Pretty graphics" on.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local W = require(ReplicatedStorage.Config.WorldConfig)
local EventConfig = require(ReplicatedStorage.Config.EventConfig)
local State = require(script.Parent.State)
local S: any = { night = 0, nice = true }
local rgb, V3, CF = Color3.fromRGB, Vector3.new, CFrame.new

local DAY = 720 -- seconds for a whole day; three quarters of it are light
-- what the sun does, and how dark it is (0..1)
function S.clock(t: number): (number, number)
	local p = (t % DAY) / DAY
	local h = if p < 0.75 then 6.6 + p / 0.75 * 11 else 17.6 + (p - 0.75) / 0.25 * 13
	local dusk = math.clamp((h - 17.2) / 1.6, 0, 1)
	local dawn = math.clamp((h - 28.6) / 1.8, 0, 1)
	return h % 24, dusk * (1 - dawn)
end

-- numbers and colours of one mood; whatever a mood leaves out stays as it was
local LIGHT = { Ambient = rgb(120, 116, 150), OutdoorAmbient = rgb(150, 150, 176), Brightness = 2.7, Exposure = 0.12, Air = rgb(206, 232, 255), Decay = rgb(150, 190, 255), Density = 0.24, Haze = 1.2, Tint = rgb(255, 253, 248), Saturation = 0.16, Cover = 0.52, Clouds = rgb(255, 255, 255) }
local DARK = { Ambient = rgb(104, 96, 164), OutdoorAmbient = rgb(112, 108, 180), Brightness = 1.6, Exposure = 0.3, Air = rgb(120, 110, 220), Decay = rgb(80, 60, 170), Density = 0.2, Haze = 1, Tint = rgb(232, 230, 255), Saturation = 0.2, Cover = 0.4, Clouds = rgb(150, 140, 220) }
local PLACE = {
	Candy = { Air = rgb(255, 206, 232), Decay = rgb(255, 170, 214), Haze = 1.8, Tint = rgb(255, 247, 251), Clouds = rgb(255, 214, 236) },
	Meadow = { Air = rgb(214, 240, 255) },
}
local EVENT = {
	Giant = { Air = rgb(255, 170, 130), Decay = rgb(255, 110, 90), Haze = 2, Tint = rgb(255, 240, 228), Saturation = 0.22 },
	Rainbow = { Air = rgb(255, 200, 240), Decay = rgb(190, 170, 255), Saturation = 0.42, Tint = rgb(255, 246, 255), Clouds = rgb(255, 200, 236) },
	Glitch = { Hour = 18.3, Air = rgb(170, 90, 255), Decay = rgb(60, 240, 255), Haze = 2.4, Tint = rgb(240, 226, 255), Saturation = 0.3, Clouds = rgb(190, 110, 255) },
	Festival = { Hour = 17.4, Air = rgb(255, 206, 140), Decay = rgb(255, 150, 110), Tint = rgb(255, 246, 232), Clouds = rgb(255, 214, 170) },
	Parade = { Hour = 0, Ambient = rgb(120, 104, 190), OutdoorAmbient = rgb(130, 118, 210), Air = rgb(96, 90, 230), Decay = rgb(200, 90, 220), Exposure = 0.35, Cover = 0.2 },
}
local now = table.clone(LIGHT) :: any

local function lamps(on: boolean)
	for _, l in CollectionService:GetTagged("Lamp") do
		l.Enabled = on
	end
end
local function fancy()
	for _, e in CollectionService:GetTagged("Fancy") do
		e.Enabled = S.nice
	end
end

-- what floats in the air round you
local air = Instance.new("Part")
air.Name, air.Anchored, air.CanCollide, air.CanQuery, air.CanTouch, air.Transparency, air.CastShadow = "Air", true, false, false, false, 1, false
air.Size = V3(120, 30, 120)
local function floating(props)
	local e = Instance.new("ParticleEmitter") :: any
	e.Texture, e.Rate, e.Enabled = "rbxasset://textures/particles/sparkles_main.dds", 14, false
	e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(4, 7), NumberRange.new(0.5, 2), Vector2.new(180, 180)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.1), NumberSequenceKeypoint.new(1, 1) })
	for k, v in props do
		e[k] = v
	end
	e.Parent = air
	return e
end
local fireflies = floating({ Color = ColorSequence.new(rgb(255, 240, 130)), Size = NumberSequence.new(0.7), LightEmission = 1, Rate = 18 })
local petals = floating({ Color = ColorSequence.new(rgb(255, 170, 214), rgb(255, 255, 255)), Size = NumberSequence.new(0.5), Acceleration = V3(1.5, -0.6, 0.6), RotSpeed = NumberRange.new(-90, 90), Rate = 9 })
local sugar = floating({ Color = ColorSequence.new(rgb(255, 255, 255), rgb(255, 200, 240)), Size = NumberSequence.new(0.6), LightEmission = 0.5, Acceleration = V3(0, -0.8, 0), Rate = 14 })
local glitches = floating({ Color = ColorSequence.new(rgb(255, 60, 190), rgb(60, 240, 255)), Size = NumberSequence.new(1.3), LightEmission = 1, Speed = NumberRange.new(4, 12), Lifetime = NumberRange.new(0.6, 1.4), Rate = 40 })

-- grass (sugar crystals in the candy world): the same tufts are moved along as you walk
local CELL, REACH = 8.5, 6
local free, placed = {}, {} -- placed["x,z"] = tuft
local where = ""
local turf = Instance.new("Folder")
turf.Name = "Grass"
local function tuft()
	local t = {}
	for i = 1, 3 do
		local p = Instance.new("WedgePart")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.SmoothPlastic
		p.Size = V3(0.16, 1 + i * 0.28, 0.55)
		p.Parent = turf
		t[i] = p
	end
	return t
end
local function clearGrass()
	for k, t in placed do
		for _, p in t do
			p.CFrame = CF(0, -500, 0)
		end
		table.insert(free, t)
		placed[k] = nil
	end
	where = ""
end
local function growGrass(at: Vector3, w)
	local cx, cz = math.floor(at.X / CELL), math.floor(at.Z / CELL)
	local key = w.Id .. cx .. "," .. cz
	if key == where then
		return
	end
	where = key
	local want = {}
	for x = cx - REACH, cx + REACH do
		for z = cz - REACH, cz + REACH do
			if (x - cx) ^ 2 + (z - cz) ^ 2 <= REACH * REACH then
				want[x .. "," .. z] = { x, z }
			end
		end
	end
	for k, t in placed do
		if not want[k] then
			placed[k] = nil
			table.insert(free, t)
		end
	end
	local parts, cfs = {}, {}
	for k, c in want do
		if placed[k] then
			continue
		end
		local a = math.noise(c[1] * 0.71, c[2] * 0.53, 3.3) * 40
		local x, z = (c[1] + 0.5 + math.sin(a) * 0.45) * CELL, (c[2] + 0.5 + math.cos(a * 1.7) * 0.45) * CELL
		local ok = W.clear(w, x - w.O.X, z - w.O.Z, 1)
		local t = table.remove(free) or tuft()
		placed[k] = t
		for i, p in t do
			local px, pz = x + math.cos(a + i * 2.1) * 0.5, z + math.sin(a + i * 2.1) * 0.5
			p.Color = if w.Id == "Candy" then ({ rgb(255, 236, 246), rgb(255, 150, 206), rgb(190, 236, 255) })[(c[1] + i) % 3 + 1] else ({ rgb(94, 196, 84), rgb(126, 220, 96), rgb(160, 236, 110) })[(c[1] + c[2] + i) % 3 + 1]
			table.insert(parts, p)
			table.insert(cfs, if ok then CF(px, W.height(px, pz) + p.Size.Y * 0.42, pz) * CFrame.Angles(0, a + i * 2.1, 0) * CFrame.Angles(-0.22, 0, 0) else CF(0, -500, 0))
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function S.start()
	air.Parent = workspace
	turf.Parent = workspace
	local sun, bloom, tint, haze, blur = Lighting:FindFirstChildOfClass("SunRaysEffect"), Lighting:FindFirstChildOfClass("BloomEffect"), Lighting:FindFirstChildOfClass("ColorCorrectionEffect"), Lighting:FindFirstChildOfClass("Atmosphere"), Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
	local lit: boolean? = nil
	CollectionService:GetInstanceAddedSignal("Lamp"):Connect(function(l)
		l.Enabled = lit == true
	end)
	CollectionService:GetInstanceAddedSignal("Fancy"):Connect(function(e)
		e.Enabled = S.nice
	end)
	State.onChange(function(d)
		local nice = d.prefs.nice ~= false
		if nice ~= S.nice then
			S.nice = nice
			fancy()
			if not nice then
				clearGrass()
			end
		end
		for _, e in { sun, blur } do
			(e :: any).Enabled = nice and not State.touch
		end
		if bloom then
			bloom.Enabled = nice
		end
		Lighting.GlobalShadows = nice
	end)
	local hour: number? = nil
	local due = 0
	RunService.Heartbeat:Connect(function(dt)
		due += dt
		if due < 0.1 then
			return
		end
		local step = 1 - math.exp(-due * 1.6)
		due = 0
		local eye = workspace.CurrentCamera.CFrame.Position
		local w = W.worldAt(eye)
		local e = EventConfig.now()
		local mood = e and EVENT[e.Id] or {}
		local h, dark = S.clock(workspace:GetServerTimeNow())
		if mood.Hour then
			h, dark = mood.Hour, if mood.Hour == 0 then 1 else 0.6
		end
		S.night = dark
		local place = w and PLACE[w.Id] or {}
		for k, v in LIGHT do
			local goal: any = v
			local d = DARK[k]
			local p = mood[k] or place[k]
			if type(v) == "number" then
				goal = p or (v + (d - v) * dark)
				now[k] += (goal - now[k]) * step
			else
				goal = if p then (if dark > 0 and not mood[k] then p:Lerp(d, dark * 0.75) else p) else v:Lerp(d, dark)
				now[k] = now[k]:Lerp(goal, step)
			end
		end
		-- the sun takes the short way round to where it should be
		local at = hour or h
		local gap = (h - at + 12) % 24 - 12
		at = (at + (if math.abs(gap) < 0.3 then gap else gap * step)) % 24
		hour = at
		Lighting.ClockTime = at
		Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness, Lighting.ExposureCompensation = now.Ambient, now.OutdoorAmbient, now.Brightness, now.Exposure
		if haze then
			haze.Color, haze.Decay, haze.Density, haze.Haze = now.Air, now.Decay, now.Density, now.Haze
		end
		if tint then
			tint.TintColor, tint.Saturation = now.Tint, now.Saturation
		end
		if clouds then
			clouds.Cover, clouds.Color = now.Cover, now.Clouds
		end
		if (dark > 0.35) ~= lit then
			lit = dark > 0.35
			lamps(lit :: boolean)
		end
		air.CFrame = CF(eye - V3(0, 4, 0))
		local id = e and e.Id
		fireflies.Enabled = S.nice and dark > 0.5
		petals.Enabled = S.nice and dark <= 0.5 and not (w and w.Id == "Candy")
		sugar.Enabled = S.nice and w ~= nil and w.Id == "Candy"
		glitches.Enabled = S.nice and id == "Glitch"
		if S.nice and w and eye.Y < 90 then
			growGrass(eye, w)
		elseif where ~= "" then
			clearGrass()
		end
	end)
end

return S
