--!nonstrict
-- Positional sound: layered engines with real Doppler, speed-of-sound delays, muffled
-- cockpits, distant thumps, sonic booms and radio.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Config = require(ReplicatedStorage.Shared.Config)
local Settings = require(script.Parent.Settings)
local A = {}
local C = 1100 -- studs per second for doppler and arrival delay (not the compressed Mach scale)
local R = "rbxasset://sounds/"

-- engine-bundled stand-ins until the files in /audio are uploaded: {file, pitch, volume}
local FALLBACK = {
	jet_core = { "action_falling.ogg", 0.62, 1 }, jet_whine = { "action_falling.ogg", 1.9, 0.22 }, afterburner = { "action_falling.ogg", 0.34, 1.6 }, flyby = { "Rocket whoosh 01.wav", 0.5, 1.4 },
	rotor = { "action_swim.ogg", 1.7, 0.8 }, turbine = { "action_falling.ogg", 1.35, 0.35 }, diesel = { "action_swim.ogg", 0.6, 0.9 }, tracks = { "action_footsteps_plastic.ogg", 1.4, 0.4 },
	cannon30 = { "Rocket shot.wav", 1.7, 0.8 }, cannon125 = { "impact_explosion_03.ogg", 1.25, 1.4 }, missile = { "Rocket whoosh 01.wav", 0.8, 1 }, explosion = { "impact_explosion_03.ogg", 0.85, 1.6 }, explosion_far = { "impact_explosion_03.ogg", 0.4, 1 },
	wind = { "action_falling.ogg", 0.5, 0.35 }, rain = { "action_falling.ogg", 1.5, 0.25 }, birds = { "", 1, 0 }, radio_static = { "volume_slider.ogg", 0.6, 0.5 }, rwr_search = { "electronicpingshort.wav", 1, 0.35 }, rwr_lock = { "electronicpingshort.wav", 1.8, 0.5 },
	stall = { "electronicpingshort.wav", 0.7, 0.5 }, rifle = { "Rocket shot.wav", 2.4, 0.6 }, glass = { "glassbreak.wav", 1, 1 }, sonic_boom = { "impact_explosion_03.ogg", 0.55, 2 }, thunder = { "impact_explosion_03.ogg", 0.28, 1.6 },
	-- the fourth number cuts a long file short
	step = { "action_footsteps_plastic.ogg", 1.15, 0.7, 0.16 }, land = { "action_jump_land.ogg", 1, 0.9 }, jump = { "action_jump.ogg", 1.1, 0.6 }, slide = { "action_falling.ogg", 1.7, 0.5, 0.55 },
	mag_out = { "switch.wav", 0.8, 0.7 }, mag_in = { "switch.wav", 1.15, 0.9 }, bolt = { "clickfast.wav", 0.55, 0.9 }, shell = { "clickfast.wav", 0.75, 0.8 }, pump = { "switch.wav", 0.6, 0.8 },
	spawn = { "electronicpingshort.wav", 1.5, 0.5 }, kill = { "bell.ogg", 1.25, 0.6 }, headshot = { "bell.ogg", 1.8, 0.7 }, count = { "electronicpingshort.wav", 1, 0.5 }, capture = { "victory.wav", 1.3, 0.5, 1.2 },
	block = { "impact_explosion_03.ogg", 2.3, 0.35, 0.4 }, reward = { "victory.wav", 1.5, 0.6, 1.4 },
	flare = { "Rocket whoosh 01.wav", 1.9, 0.5 }, launcher = { "Rocket shot.wav", 0.7, 0.9 }, click = { "clickfast.wav", 1, 0.4 }, tick = { "volume_slider.ogg", 1.6, 0.3 }, hit = { "volume_slider.ogg", 2.4, 0.5 },
}
local ALIAS = { flare = "missile", launcher = "cannon125" }

local groups = {}
for _, n in { "Engines", "World", "Interior", "Ui" } do
	local g = Instance.new("SoundGroup")
	g.Name = n
	g.Parent = SoundService
	groups[n] = g
end
local muffle = {}
for _, n in { "Engines", "World" } do
	local eq = Instance.new("EqualizerSoundEffect")
	eq.HighGain, eq.MidGain, eq.LowGain = 0, 0, 0
	eq.Parent = groups[n]
	muffle[n] = eq
end
local ring = 0

local host = Instance.new("Part")
host.Name = "SoundHost"
host.Anchored, host.CanCollide, host.CanQuery, host.CanTouch, host.Transparency = true, false, false, false, 1
host.Size = Vector3.one * 0.1
host.Parent = workspace

local function configure(s, name: string, vol: number?, pitch: number?)
	local id = Config.SOUNDS[name] or (ALIAS[name] and Config.SOUNDS[ALIAS[name]]) or 0
	local fb = FALLBACK[name] or FALLBACK.click
	local p, v = pitch or 1, vol or 1
	if id ~= 0 then
		s.SoundId = "rbxassetid://" .. id
	else
		s.SoundId = if fb[1] == "" then "" else R .. fb[1]
		p *= fb[2]
		v *= fb[3]
	end
	s.PlaybackSpeed, s.Volume = p, v
	local cut = id == 0 and fb[4]
	if cut then
		local mine = os.clock()
		s:SetAttribute("Began", mine)
		task.delay(cut, function()
			if s:GetAttribute("Began") == mine then
				s:Stop()
			end
		end)
	end
	return p, v
end

-- one-shots --------------------------------------------------------------------------
local pool = {}
local function shot(name, pos, vol, pitch, near, far)
	local s
	for _, q in pool do
		if not q.sound.IsPlaying and q.free < os.clock() then
			s = q
			break
		end
	end
	if not s then
		if #pool >= 40 then
			return nil
		end
		local at = Instance.new("Attachment")
		at.Parent = host
		local snd = Instance.new("Sound")
		snd.RollOffMode = Enum.RollOffMode.InverseTapered
		snd.SoundGroup = groups.World
		snd.Parent = at
		s = { at = at, sound = snd }
		table.insert(pool, s)
	end
	s.free = os.clock() + 0.25
	s.at.WorldPosition = pos
	configure(s.sound, name, vol, pitch)
	s.sound.RollOffMinDistance, s.sound.RollOffMaxDistance = near or 40, far or 1600
	s.sound:Play()
	return s.sound
end

local function ear(): Vector3
	return workspace.CurrentCamera.CFrame.Position
end

function A.at(name: string, pos: Vector3, vol: number?, pitch: number?, far: number?)
	local d = (ear() - pos).Magnitude
	if d > (far or 1600) then
		return
	end
	local k = 0.94 + math.random() * 0.12
	if d > 160 then
		task.delay(d / C, shot, name, pos, vol, (pitch or 1) * k, nil, far)
	else
		shot(name, pos, vol, (pitch or 1) * k, nil, far)
	end
end

function A.explosion(pos: Vector3, radius: number)
	local d = (ear() - pos).Magnitude
	local vol = math.clamp(radius / 26, 0.35, 2.2)
	task.delay(d / C, function()
		if d < 750 then
			shot("explosion", pos, vol, math.clamp(1.25 - radius / 120, 0.7, 1.2) * (0.93 + math.random() * 0.14), 60 + radius * 2, 3400)
		end
		if d > 380 then
			shot("explosion_far", pos, vol * 1.1, 0.9 + math.random() * 0.2, 220 + radius * 6, 6500)
		end
	end)
	if d < radius * 2.2 and radius > 12 then
		ring = 1 -- ears ring after a near miss
	end
end

function A.impact(kind: string, pos: Vector3, size: number)
	if kind == "metal" or kind == "ricochet" then
		shot("tick", pos, 0.6 + size, 0.5 + math.random() * 0.4, 14, 420)
	elseif kind == "glass" then
		shot("glass", pos, 0.6, 1 + math.random() * 0.3, 14, 420)
	elseif size > 0.3 then
		shot("explosion", pos, 0.14, 1.8 + math.random() * 0.4, 20, 420)
	end
end

function A.gun(name: string, pos: Vector3, vol: number?, pitch: number?)
	local d = (ear() - pos).Magnitude
	if d > 260 and name ~= "cannon125" then -- far away only the thump is left of it
		pitch = (pitch or 1) * (1 - math.min((d - 260) / 2600, 0.3))
	end
	A.at(name, pos, vol, pitch, if name == "cannon125" then 3600 else 1900)
	if name == "cannon125" and (ear() - pos).Magnitude > 500 then
		task.delay((ear() - pos).Magnitude / C, shot, "explosion_far", pos, 0.8, 1.3, 200, 5200)
	end
end

local uiSounds = {}
function A.ui(name: string, vol: number?, pitch: number?)
	local s = uiSounds[name]
	if not s then
		s = Instance.new("Sound")
		s.SoundGroup = groups.Ui
		s.Parent = SoundService
		uiSounds[name] = s
	end
	configure(s, name, vol, pitch)
	s:Play()
end

-- loops ---------------------------------------------------------------------------------
function A.loop(name: string, parent, vol: number?, pitch: number?, group: string?, near: number?, far: number?)
	local s = Instance.new("Sound")
	s.Name = name
	s.Looped = true
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance, s.RollOffMaxDistance = near or 45, far or 2400
	s.SoundGroup = groups[group or "Engines"]
	local p, v = configure(s, name, vol, pitch)
	s:SetAttribute("P", p)
	s:SetAttribute("V", v)
	s.Parent = parent
	if s.SoundId ~= "" then
		s.TimePosition = math.random() * 0.8
		s:Play()
	end
	return s
end

local warn_ = {}
-- cockpit tones that must loop until told otherwise
function A.tone(name: string, on: boolean, vol: number?, pitch: number?)
	local s = warn_[name]
	if on then
		if not s then
			s = A.loop(name, SoundService, vol, pitch, "Interior")
			warn_[name] = s
		elseif not s.IsPlaying then
			s:Play()
		end
	elseif s and s.IsPlaying then
		s:Stop()
	end
end

-- engines -------------------------------------------------------------------------------
local LAYERS = {
	jet = { { "jet_core", 90, 4600 }, { "jet_whine", 34, 1500 }, { "afterburner", 130, 6200 } },
	heli = { { "rotor", 80, 3000 }, { "turbine", 26, 1100 } },
	tank = { { "diesel", 30, 1500 }, { "tracks", 16, 700 } },
	turbine = { { "turbine", 32, 1500 }, { "tracks", 16, 700 }, { "diesel", 12, 500 } },
	wheels = { { "diesel", 22, 1000 } },
}
function A.engine(d, parent)
	local kind = if d.class == "jet" then "jet" elseif d.class == "heli" then "heli" elseif d.turbine then "turbine" elseif d.tracked then "tank" else "wheels"
	local e = { kind = kind, layers = {} }
	for i, l in LAYERS[kind] do
		local s = A.loop(l[1], parent, 0, 1, "Engines", l[2], l[3])
		e.layers[i] = { s = s, p = s.PlaybackSpeed, v = select(2, configure(s, l[1], 1, 1)) }
		s.Volume = 0
		local n = e.layers[i]
		n.vol, n.pitch, n.setVol, n.setPitch, n.far, n.quiet = 0, n.p, 0, n.p, l[3], false
	end
	return e
end

local lastEar, earVel = nil, Vector3.zero
-- v: {pos, vel, look, rpm, burner, speed, slip, own, dead}
function A.updateEngine(e, v, dt: number)
	local to = ear() - v.pos
	local dist = to.Magnitude
	local dir = if dist > 1 then to / dist else Vector3.yAxis
	-- both ends of the doppler equation
	local vs = math.clamp(v.vel:Dot(dir), -C * 0.75, C * 0.75)
	local vl = math.clamp(earVel:Dot(-dir), -C * 0.75, C * 0.75)
	local dop = if v.own then 1 else math.clamp((C + vl) / (C - vs), 0.45, 2.1)
	local rpm = v.rpm
	local mix = {}
	if e.kind == "jet" then
		local behind = 0.5 - 0.5 * v.look:Dot(dir) -- 1 = in the exhaust cone
		local core = (0.18 + 0.82 * rpm) * (0.55 + 0.75 * behind)
		mix[1] = { core * 0.9, 0.62 + rpm * 0.46 }
		mix[2] = { (0.25 + rpm * 0.4) * (1.1 - behind * 0.8), 0.6 + rpm * 0.62 }
		mix[3] = { v.burner * (0.55 + 0.9 * behind), 0.92 + v.burner * 0.1 }
	elseif e.kind == "heli" then
		mix[1] = { rpm * rpm * (0.75 + math.min(v.speed / 160, 0.5)), 0.35 + rpm * 0.68 }
		mix[2] = { 0.2 + rpm * 0.45, 0.5 + rpm * 0.55 }
	elseif e.kind == "turbine" then
		mix[1] = { 0.35 + rpm * 0.6, 0.62 + rpm * 0.5 }
		mix[2] = { math.clamp(v.speed / 26, 0, 1) * 0.7, 0.55 + v.speed / 60 }
		mix[3] = { 0.15, 1.4 }
	else
		mix[1] = { 0.4 + rpm * 0.7, 0.55 + rpm * 0.75 }
		mix[2] = { math.clamp(v.speed / 26, 0, 1) * 0.8, 0.55 + v.speed / 60 }
	end
	local k = math.min(1, dt * 6)
	for i, l in e.layers do
		local m = mix[i]
		local vol = if v.dead then 0 else m[1]
		if dist > l.far then
			vol = 0
		end
		-- the live values are kept here; the Sound is only touched when the ear could tell
		l.vol += (vol * l.v - l.vol) * k
		l.pitch += (m[2] * l.p * dop - l.pitch) * math.min(1, dt * 10)
		local quiet = l.vol < 0.004
		if quiet ~= l.quiet then
			l.quiet = quiet
			if quiet then
				l.s:Pause()
			elseif l.s.SoundId ~= "" then
				l.s:Resume()
			end
		end
		if not quiet then
			if math.abs(l.vol - l.setVol) > 0.012 then
				l.setVol = l.vol
				l.s.Volume = l.vol
			end
			if math.abs(l.pitch - l.setPitch) > 0.008 then
				l.setPitch = l.pitch
				l.s.PlaybackSpeed = l.pitch
			end
		end
	end
end

function A.stopEngine(e)
	for _, l in e.layers do
		l.s:Destroy()
	end
end

-- a fast aircraft crossing close to the listener, and the boom that trails a supersonic one
function A.flyby(view, dt)
	local to = ear() - view.pos
	local d = to.Magnitude
	local closing = view.vel:Dot(to.Unit)
	local speed = view.vel.Magnitude
	if view.lastClose and view.lastClose > 0 and closing <= 0 and d < 420 and speed > 190 then
		shot("flyby", view.pos, math.clamp(1.5 - d / 420, 0.2, 1.4) * math.clamp(speed / 380, 0.5, 1.3), 0.85 + speed / 1800, 90, 1800)
	end
	view.lastClose = closing
	local mach = speed / Config.SOUND_SPEED
	if mach > 1.02 and d < 2600 then
		-- the cone reaches the listener when the angle off the tail equals the Mach angle
		local cosA = -view.vel.Unit:Dot(-to.Unit)
		local inside = cosA < -math.sqrt(1 - 1 / (mach * mach))
		if inside and not view.boomed then
			view.boomed = true
			shot("sonic_boom", view.pos, math.clamp(2.2 - d / 1500, 0.4, 2), 1, 300, 4000)
			return true
		elseif not inside and closing > 0 then
			view.boomed = false
		end
	else
		view.boomed = false
	end
	return false
end

-- ambience and mix ---------------------------------------------------------------------------
local amb = {} :: { [string]: Sound }
A.weather = { rain = 0, wind = 0.2, snow = 0 }
A.inside = 0 -- 1 when sitting in a closed cockpit
A.mix = nil :: number?
function A.update(dt: number)
	local p = ear()
	if lastEar and dt > 0 then
		local v = (p - lastEar) / dt
		if v.Magnitude < 2500 then
			earVel = earVel:Lerp(v, math.min(1, dt * 8))
		end
	end
	lastEar = p
	if not amb.wind then
		amb.wind = A.loop("wind", SoundService, 0, 1, "World")
		amb.rain = A.loop("rain", SoundService, 0, 1, "World")
		amb.birds = A.loop("birds", SoundService, 0, 1, "World")
	end
	local h = math.clamp(p.Y / 1500, 0, 1)
	local air = math.clamp(earVel.Magnitude / 500, 0, 1)
	local function to(s, v)
		local new = s.Volume + (v * (FALLBACK[s.Name][3]) - s.Volume) * math.min(1, dt * 2)
		if math.abs(new - s.Volume) > 0.0008 then
			s.Volume = new
		end
	end
	to(amb.wind, 0.12 + A.weather.wind * 0.5 + h * 0.3 + air * 0.9)
	amb.wind.PlaybackSpeed = (0.8 + air * 0.7) * (if Config.SOUNDS.wind == 0 then FALLBACK.wind[2] else 1)
	to(amb.rain, A.weather.rain * (1 - h) * 0.8)
	to(amb.birds, math.max(0, 0.35 - A.weather.rain - A.weather.wind * 0.3 - h * 3 - air))
	ring = math.max(0, ring - dt / 4)
	local deaf = ring * ring
	for n, eq in muffle do
		local hi, mid = -26 * A.inside - 40 * deaf, -7 * A.inside - 16 * deaf
		if math.abs(hi - eq.HighGain) > 0.1 then
			eq.HighGain += (hi - eq.HighGain) * math.min(1, dt * 9)
			eq.MidGain += (mid - eq.MidGain) * math.min(1, dt * 9)
		end
	end
	local mix = Settings.get("volume") * 100 + A.inside
	if mix ~= A.mix then
		A.mix = mix
		for n, g in groups do
			g.Volume = Settings.get("volume") * (if n == "World" then 1 - 0.35 * A.inside else 1)
		end
	end
end

return A
