--!nonstrict
--!native
-- Every transient visual: particles, explosions, tracers, missiles, debris, camera shake.
-- Emitter hosts are pooled; nothing here allocates during sustained fire.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Shared = ReplicatedStorage.Shared
local WDefs = require(Shared.Defs.Weapons)
local Factory = require(script.Parent.Factory)
local Settings = require(script.Parent.Settings)
local Quirks = require(script.Parent.Quirks)
local Audio = require(script.Parent.Audio)
local Fx = {}
local rand = Random.new()
local TEX = "rbxasset://textures/particles/"
local SMOKE, FIRE, SPARK = TEX .. "smoke_main.dds", TEX .. "fire_main.dds", TEX .. "sparkles_main.dds"
local CORE, PUFF, SHOCK = TEX .. "explosion01_core_main.dds", TEX .. "explosion01_smoke_main.dds", TEX .. "explosion01_shockwave_main.dds"

local folder = Instance.new("Folder")
folder.Name = "Effects"
folder.Parent = workspace
Fx.folder = folder
Fx.trauma = 0
Fx.wind = Vector3.zero

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local function seq(...)
	local a = { ... }
	if #a == 1 then
		return NumberSequence.new(a[1])
	end
	local k = {}
	for i, v in a do
		k[i] = NumberSequenceKeypoint.new((i - 1) / (#a - 1), v)
	end
	return NumberSequence.new(k)
end
local function hue(...)
	local a = { ... }
	if #a == 1 then
		return ColorSequence.new(a[1])
	end
	local k = {}
	for i, v in a do
		k[i] = ColorSequenceKeypoint.new((i - 1) / (#a - 1), v)
	end
	return ColorSequence.new(k)
end
Fx.seq, Fx.hue = seq, hue

-- emitter spec: tex, color, size, alpha, life {a,b}, speed {a,b}, spread, drag, acc, light, influence, rot, n, bright
local function emitter(host, e)
	local p = Instance.new("ParticleEmitter")
	p.Texture = e.tex or SMOKE
	p.Color = e.color or hue(rgb(255, 255, 255))
	p.Size = e.size
	p.Transparency = e.alpha
	p.Lifetime = NumberRange.new(e.life[1], e.life[2])
	p.Speed = NumberRange.new(e.speed[1], e.speed[2])
	p.SpreadAngle = Vector2.new(e.spread or 180, e.spread or 180)
	p.Drag = e.drag or 0
	p.Acceleration = e.acc or Vector3.zero
	p.LightEmission = e.light or 0
	p.LightInfluence = e.influence or (if (e.light or 0) > 0.4 then 0 else 1)
	p.Brightness = e.bright or 1
	p.Rotation = NumberRange.new(0, 360)
	p.RotSpeed = NumberRange.new(-(e.rot or 20), e.rot or 20)
	p.EmissionDirection = e.dir or Enum.NormalId.Top
	p.Rate = e.rate or 0
	p.ZOffset = e.z or 0
	p.VelocityInheritance = e.inherit or 0
	p.Enabled = (e.rate or 0) > 0 and e.on ~= false
	p.Parent = host
	return p
end
Fx.emitter = emitter
Fx.TEX = { smoke = SMOKE, fire = FIRE, spark = SPARK, core = CORE, puff = PUFF, shock = SHOCK }

local grey, dark, ash = rgb(164, 166, 176), rgb(54, 52, 62), rgb(104, 104, 116)
-- one-shot recipes. sizes are for radius 1 and scale with the blast (in steps of six studs);
-- abs = true: sizes are studs, whatever the scale
local BURST = {
	big = {
		{ tex = CORE, color = hue(rgb(255, 250, 206), rgb(255, 196, 60), rgb(255, 92, 28)), size = seq(0.3, 1.1, 1.3), alpha = seq(0, 0.1, 1), life = { 0.3, 0.6 }, speed = { 0.6, 1.8 }, drag = 4, light = 1, bright = 6, n = 14, z = 2 },
		{ tex = FIRE, color = hue(rgb(255, 224, 110), rgb(255, 132, 36), rgb(206, 48, 24)), size = seq(0.35, 1.0, 0.9), alpha = seq(0.05, 0.35, 1), life = { 0.55, 1.15 }, speed = { 0.8, 2.6 }, drag = 3.4, acc = 0.9, light = 0.9, bright = 4, n = 22, z = 1 },
		{ tex = PUFF, color = hue(rgb(214, 104, 48), dark, ash, grey), size = seq(0.5, 1.4, 2.0, 2.5), alpha = seq(0.12, 0.25, 0.62, 1), life = { 2.6, 5.5 }, speed = { 0.5, 1.7 }, drag = 1.9, acc = 0.34, light = 0, n = 12, rot = 14 },
		{ tex = SPARK, color = hue(rgb(255, 226, 150), rgb(255, 110, 30)), size = seq(0.05, 0.03, 0), alpha = seq(0, 0, 1), life = { 0.5, 1.4 }, speed = { 3, 7.5 }, drag = 1.1, acc = -2.6, light = 1, bright = 8, n = 34 },
		{ tex = SHOCK, color = hue(rgb(255, 250, 240)), size = seq(0.4, 3.4), alpha = seq(0.55, 1), life = { 0.22, 0.26 }, speed = { 0, 0 }, light = 0.6, n = 1, z = 1 },
	},
	dirt = {
		{ tex = PUFF, color = hue(rgb(150, 110, 70), rgb(178, 142, 100), rgb(204, 178, 140)), size = seq(0.3, 1.1, 1.8), alpha = seq(0.1, 0.45, 1), life = { 1.4, 3.6 }, speed = { 1.4, 4.4 }, spread = 34, drag = 2.2, acc = -0.8, n = 24 },
		{ tex = PUFF, color = hue(rgb(196, 166, 124)), size = seq(0.5, 1.9), alpha = seq(0.45, 1), life = { 1.2, 2.4 }, speed = { 2.4, 3.6 }, spread = 90, drag = 2.8, n = 14 },
	},
	air = {
		{ tex = CORE, color = hue(rgb(255, 246, 190), rgb(255, 158, 44)), size = seq(0.3, 1.1), alpha = seq(0, 1), life = { 0.2, 0.38 }, speed = { 0.5, 1.4 }, drag = 4, light = 1, bright = 6, n = 9, z = 2 },
		{ tex = PUFF, color = hue(rgb(74, 72, 84), rgb(140, 142, 154)), size = seq(0.4, 1.0, 1.4), alpha = seq(0.15, 0.5, 1), life = { 1.6, 3.4 }, speed = { 0.4, 1.7 }, drag = 2.4, n = 16 },
		{ tex = SPARK, color = hue(rgb(255, 220, 140), rgb(255, 110, 30)), size = seq(0.06, 0), alpha = seq(0, 1), life = { 0.3, 0.9 }, speed = { 3, 8 }, drag = 1.4, acc = -1.6, light = 1, bright = 8, n = 24 },
	},
	metal = {
		{ tex = SPARK, color = hue(rgb(255, 236, 180), rgb(255, 130, 40)), size = seq(0.55, 0.25, 0), alpha = seq(0, 0, 1), life = { 0.12, 0.42 }, speed = { 26, 78 }, spread = 58, drag = 3, acc = -50, light = 1, bright = 8, n = 12, abs = true },
		{ tex = SMOKE, color = hue(rgb(150, 146, 140)), size = seq(0.8, 3), alpha = seq(0.45, 1), life = { 0.3, 0.8 }, speed = { 3, 10 }, spread = 40, drag = 3, n = 3, abs = true },
	},
	ricochet = {
		{ tex = SPARK, color = hue(rgb(255, 250, 220), rgb(255, 170, 70)), size = seq(0.7, 0.3, 0), alpha = seq(0, 0, 1), life = { 0.2, 0.6 }, speed = { 50, 130 }, spread = 24, drag = 2, acc = -50, light = 1, bright = 10, n = 9, abs = true },
	},
	soil = {
		{ tex = PUFF, color = hue(rgb(160, 122, 80), rgb(196, 164, 122)), size = seq(0.8, 3.2, 4.4), alpha = seq(0.15, 0.5, 1), life = { 0.45, 1.3 }, speed = { 9, 30 }, spread = 16, drag = 3, acc = -34, n = 8, abs = true },
	},
	concrete = {
		{ tex = PUFF, color = hue(rgb(168, 164, 156), rgb(196, 192, 184)), size = seq(0.6, 2.8, 4), alpha = seq(0.2, 0.55, 1), life = { 0.4, 1.2 }, speed = { 6, 22 }, spread = 32, drag = 3.4, acc = -12, n = 7, abs = true },
		{ tex = SPARK, color = hue(rgb(255, 220, 160)), size = seq(0.35, 0), alpha = seq(0, 1), life = { 0.1, 0.25 }, speed = { 20, 50 }, spread = 60, light = 1, bright = 5, n = 4, abs = true },
	},
	glass = {
		{ tex = SPARK, color = hue(rgb(214, 236, 244)), size = seq(0.5, 0.4, 0.2), alpha = seq(0.1, 0.2, 1), life = { 0.4, 1.1 }, speed = { 8, 34 }, spread = 70, drag = 1, acc = -70, light = 0.2, influence = 1, n = 16, abs = true },
	},
	water = {
		{ tex = PUFF, color = hue(rgb(226, 236, 240)), size = seq(0.7, 2.2, 3), alpha = seq(0.2, 0.45, 1), life = { 0.4, 1.0 }, speed = { 16, 44 }, spread = 9, drag = 1.6, acc = -72, n = 9, abs = true },
	},
	flesh = {
		{ tex = SMOKE, color = hue(rgb(110, 96, 84)), size = seq(0.4, 1.5), alpha = seq(0.5, 1), life = { 0.2, 0.5 }, speed = { 2, 7 }, spread = 40, drag = 3, n = 4, abs = true },
	},
	muzzle = {
		{ tex = CORE, color = hue(rgb(255, 238, 190), rgb(255, 150, 60)), size = seq(0.5, 1.0, 0.3), alpha = seq(0.1, 0.2, 1), life = { 0.04, 0.08 }, speed = { 4, 14 }, spread = 10, light = 1, bright = 9, n = 3, z = 1, abs = true },
		{ tex = SMOKE, color = hue(rgb(190, 186, 178)), size = seq(0.5, 2.6), alpha = seq(0.62, 1), life = { 0.3, 0.9 }, speed = { 6, 22 }, spread = 12, drag = 5, n = 2, abs = true },
	},
	-- hand weapons: a spark and a wisp, true to size (abs), so that it never fills the view
	gunflash = {
		{ tex = CORE, color = hue(rgb(255, 214, 120), rgb(255, 150, 60)), size = seq(0.22, 0.42, 0.1), alpha = seq(0.35, 0.5, 1), life = { 0.03, 0.05 }, speed = { 2, 5 }, spread = 8, light = 0.5, bright = 1.5, n = 2, abs = true },
		{ tex = SMOKE, color = hue(rgb(200, 200, 196)), size = seq(0.12, 0.7), alpha = seq(0.8, 1), life = { 0.2, 0.45 }, speed = { 2, 6 }, spread = 14, drag = 4, n = 1, abs = true },
	},
	cannon = {
		{ tex = CORE, color = hue(rgb(255, 244, 206), rgb(255, 160, 70)), size = seq(1.4, 4.2, 1.5), alpha = seq(0, 0.2, 1), life = { 0.07, 0.15 }, speed = { 26, 90 }, spread = 13, light = 1, bright = 10, n = 9, z = 2, abs = true },
		{ tex = FIRE, color = hue(rgb(255, 206, 90), rgb(236, 82, 28)), size = seq(1.4, 4.4), alpha = seq(0.1, 1), life = { 0.12, 0.3 }, speed = { 24, 90 }, spread = 17, drag = 5, light = 0.9, bright = 5, n = 10, abs = true },
		{ tex = PUFF, color = hue(rgb(178, 172, 162), rgb(206, 202, 196)), size = seq(1.6, 7, 11), alpha = seq(0.35, 0.62, 1), life = { 0.8, 2.4 }, speed = { 12, 66 }, spread = 24, drag = 4.6, n = 18, abs = true },
	},
	launch = {
		{ tex = PUFF, color = hue(rgb(218, 216, 212)), size = seq(1.2, 5, 8), alpha = seq(0.35, 0.65, 1), life = { 0.7, 2 }, speed = { 6, 26 }, spread = 40, drag = 3.4, n = 10, abs = true },
	},
	-- fireworks: white here, tinted by Fx.firework
	firework = {
		{ tex = SPARK, color = hue(rgb(255, 255, 255)), size = seq(1.3, 1.1, 0.7, 0), alpha = seq(0, 0, 0.2, 1), life = { 0.9, 1.7 }, speed = { 30, 46 }, drag = 1.6, acc = -13, light = 1, bright = 6, n = 60, abs = true },
		{ tex = CORE, color = hue(rgb(255, 255, 255)), size = seq(2, 9), alpha = seq(0.1, 1), life = { 0.12, 0.2 }, speed = { 0, 1 }, light = 1, bright = 6, n = 2, abs = true },
	},
	splash = {
		{ tex = PUFF, color = hue(rgb(220, 232, 238)), size = seq(0.5, 1.2, 1.7), alpha = seq(0.15, 0.4, 1), life = { 1, 2.4 }, speed = { 2, 5.4 }, spread = 14, drag = 1.4, acc = -2.6, n = 30 },
	},
}

local pools, busy = {}, {}
local function host(kind: string, scale: number)
	local bucket = kind .. "@" .. math.max(1, math.floor(scale / 6 + 0.5))
	local pool = pools[bucket]
	if not pool then
		pool = {}
		pools[bucket] = pool
	end
	local h = table.remove(pool)
	if not h then
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.Transparency = 1
		part.Size = Vector3.one * 0.2
		part.Name = kind
		part.CastShadow = false
		local ems = {}
		local longest = 0
		local unit = math.max(1, math.floor(scale / 6 + 0.5)) * 6
		for i, e in BURST[kind] do
			local k = if e.abs then 1 else unit
			local spec = table.clone(e)
			local function mul(sq)
				local keys = {}
				for q, kp in sq.Keypoints do
					keys[q] = NumberSequenceKeypoint.new(kp.Time, kp.Value * k)
				end
				return NumberSequence.new(keys)
			end
			spec.size = mul(e.size)
			spec.speed = { e.speed[1] * k, e.speed[2] * k }
			spec.acc = Vector3.new(0, (e.acc or 0) * k, 0)
			ems[i] = emitter(part, spec)
			longest = math.max(longest, e.life[2])
		end
		h = { part = part, ems = ems, life = longest, pool = pool, spec = BURST[kind] }
		part.Parent = folder
	end
	return h
end

function Fx.burst(kind: string, cf: CFrame, scale: number?, amount: number?)
	local h = host(kind, scale or 1)
	h.part.CFrame = cf
	local k = (amount or 1) * Settings.q().fx
	for i, e in h.ems do
		e:Emit(math.max(1, math.floor(h.spec[i].n * k + 0.5)))
	end
	h.free = os.clock() + h.life + 0.2
	table.insert(busy, h)
end

function Fx.firework(pos: Vector3, color: Color3)
	Fx.burst("firework", CFrame.new(pos))
	for _, e in busy[#busy].ems do
		e.Color = hue(color)
	end
	Fx.flash(pos, 50, color, 0.5, 4)
end

local function facing(pos: Vector3, n: Vector3?): CFrame
	-- emitters shoot along +Y
	local up: Vector3 = if n and n.Magnitude > 0.1 then n.Unit else Vector3.yAxis
	local side = if math.abs(up.Y) > 0.95 then Vector3.xAxis else up:Cross(Vector3.yAxis).Unit
	return CFrame.fromMatrix(pos, side, up)
end
Fx.facing = facing

-- lights are few and shared
local lights = {}
function Fx.flash(pos: Vector3, range: number, color: Color3, life: number, bright: number?)
	local l
	for _, q in lights do
		if q.t <= 0 then
			l = q
		end
	end
	if not l then
		if #lights >= 10 then
			return
		end
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = true, false, false, false, 1, Vector3.one * 0.2
		local pl = Instance.new("PointLight")
		pl.Shadows = false
		pl.Parent = p
		p.Parent = folder
		l = { part = p, light = pl }
		table.insert(lights, l)
	end
	l.part.Position = pos
	l.light.Color = color
	l.light.Range = math.min(range, 60)
	l.b = bright or 8
	l.t, l.life = life, life
end

-- What a shot looks like at the muzzle. Close to the eye it is only a glint: whoever fires
-- must keep seeing the target.
function Fx.fire(w, pos: Vector3, dir: Vector3, amount: number?)
	local near = (workspace.CurrentCamera.CFrame.Position - pos).Magnitude
	local big = (w.size or 0) >= 0.8
	local cf = facing(pos, dir)
	if w.infantry or near < 9 then
		Fx.burst("gunflash", cf, 1, if near < 9 then 1 else 3)
	elseif near < 45 then
		Fx.burst("gunflash", cf, 1, if big then 4 else 2)
		if big then
			Fx.burst("launch", facing(pos + dir * 10, dir), 1, 0.3)
		end
	else
		Fx.burst(if big then "cannon" else "muzzle", cf, 1, amount or 0.6)
		if big then
			Fx.flash(pos, 40, rgb(255, 200, 120), 0.06, 4)
		end
	end
end

function Fx.shake(pos: Vector3?, power: number)
	local cam = workspace.CurrentCamera
	local d = if pos then (cam.CFrame.Position - pos).Magnitude else 0
	Fx.trauma = math.min(1, Fx.trauma + power / (1 + (d / 90) ^ 1.5))
end

-- comic blast: a heap of balls that pops up, swells and shrinks away again
local puffs, puffPool = {}, {}
local HOT = { rgb(255, 244, 150), rgb(255, 206, 50), rgb(255, 146, 30), rgb(250, 86, 34) }
local SOOT = { rgb(255, 255, 255), rgb(222, 226, 236), rgb(150, 156, 176), rgb(84, 86, 108) }
function Fx.puffs(pos: Vector3, size: number, n: number, up: number?)
	n = math.floor(n * Settings.q().fx + 0.5)
	for i = 1, n do
		if #puffs >= 90 then
			return
		end
		local p = table.remove(puffPool)
		if not p then
			p = Instance.new("Part")
			p.Shape = Enum.PartType.Ball
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		end
		local hot = i * 2 <= n
		p.Material = if hot then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Color = if hot then HOT[rand:NextInteger(1, 4)] else SOOT[rand:NextInteger(1, 4)]
		p.Size = Vector3.one * 0.1
		p.CFrame = CFrame.new(pos)
		p.Parent = folder
		local d = rand:NextUnitVector()
		d = Vector3.new(d.X, math.abs(d.Y) * 0.9 + (up or 0.15), d.Z)
		table.insert(puffs, {
			part = p, t = 0, pos = pos,
			life = if hot then rand:NextNumber(0.35, 0.6) else rand:NextNumber(0.9, 1.9),
			go = d * size * rand:NextNumber(0.35, if hot then 0.8 else 1.15),
			size = size * (if hot then rand:NextNumber(0.6, 1.05) else rand:NextNumber(0.45, 0.9)),
		})
	end
end

-- a word on a star over the blast, now and then
local WORDS = { { "POW!", "BAM!", "BANG!" }, { "BOOM!", "KAPOW!", "BLAM!" }, { "KABOOM!", "BADABOOM!" } }
local words, wordAt = {}, 0
local COMIC = Font.new("rbxasset://fonts/families/LuckiestGuy.json", Enum.FontWeight.Regular)
local function word()
	local host_ = Instance.new("Part")
	host_.Anchored, host_.CanCollide, host_.CanQuery, host_.CanTouch, host_.Transparency, host_.Size = true, false, false, false, 1, Vector3.one * 0.2
	local gui = Instance.new("BillboardGui")
	gui.LightInfluence, gui.MaxDistance, gui.Enabled = 0, 1400, false
	for i = 0, 5 do -- two stars of three turned squares each
		local f = Instance.new("Frame")
		local s = if i < 3 then 0.56 else 0.44
		f.AnchorPoint, f.Position, f.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(s, s)
		f.BorderSizePixel, f.Rotation, f.ZIndex = 0, i * 30, i + 1
		f.BackgroundColor3 = if i < 3 then rgb(250, 86, 34) else rgb(255, 216, 50)
		f.Parent = gui
	end
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency, label.Size, label.ZIndex = 1, UDim2.fromScale(1, 0.34), 9
	label.AnchorPoint, label.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	label.FontFace, label.TextScaled, label.TextColor3 = COMIC, true, rgb(255, 255, 255)
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness = rgb(24, 22, 40), 3
	stroke.Parent = label
	gui.Parent = host_
	host_.Parent = folder
	return { part = host_, gui = gui, label = label, t = 9 }
end
function Fx.word(pos: Vector3, size: number)
	local now = os.clock()
	if not Settings.get("comic") or now < wordAt then
		return
	end
	local w
	for i = 1, 3 do
		words[i] = words[i] or word()
		if words[i].t > 0.95 then
			w = words[i]
			break
		end
	end
	if not w then
		return
	end
	wordAt = now + 0.35
	local list = WORDS[if size < 10 then 1 elseif size < 22 then 2 else 3]
	w.label.Text, w.label.Rotation = list[rand:NextInteger(1, #list)], rand:NextNumber(-14, 14)
	w.part.CFrame = CFrame.new(pos)
	w.size, w.t = math.clamp(size * 1.7, 14, 52), 0
	w.gui.StudsOffset = Vector3.new(0, w.size * 0.55, w.size * 0.6) -- up, and in front of the smoke
	w.gui.Size = UDim2.fromScale(1, 1)
	w.gui.Enabled = true
end

function Fx.explosion(pos: Vector3, radius: number, kind: string?)
	local size = math.clamp(radius * 0.62, 5, 46)
	local cam = workspace.CurrentCamera.CFrame.Position
	local dist = (cam - pos).Magnitude
	if dist > 5200 then
		return
	end
	if kind == "air" and radius < 30 then
		Fx.burst("air", facing(pos), size * 0.8)
		if dist < 1600 then
			Fx.puffs(pos, size * 0.7, 9, -0.4)
		end
	else
		Fx.burst("big", facing(pos), size)
		if dist < 2600 then
			Fx.puffs(pos, size, 22)
		end
		if dist < 1000 then
			Fx.word(pos, size)
		end
		if kind == "ground" then
			Fx.burst("dirt", facing(pos), size)
			if dist < 1500 then
				Fx.scatter(pos, math.floor(radius / 3), size)
			end
		end
	end
	Fx.flash(pos + Vector3.new(0, 3, 0), radius * 2.4, rgb(255, 176, 96), 0.28, 6)
	Fx.shake(pos, radius / 26)
	Audio.explosion(pos, radius)
end

-- chunks: flying lumps with smoke trails, cheap client physics
local chunkPool, chunks = {}, {}
function Fx.chunk(cf: CFrame, size: Vector3, color: Color3, material, vel: Vector3, life: number, hot: boolean?)
	local cap = Settings.q().debris
	if #chunks >= cap then
		local old = table.remove(chunks, 1)
		old.part.Parent = nil
		table.insert(chunkPool, old.part)
	end
	local p = table.remove(chunkPool)
	if not p then
		p = Instance.new("Part")
		p.CanTouch, p.CanQuery = false, false
		p.CollisionGroup = "Debris"
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.Transparency = if material == Enum.Material.Glass then 0.4 else 0
	p.CastShadow = size.Magnitude > 4
	p.Parent = folder
	p.AssemblyLinearVelocity = vel
	p.AssemblyAngularVelocity = rand:NextUnitVector() * rand:NextNumber(2, 11)
	table.insert(chunks, { part = p, t = life, hot = hot })
end

function Fx.scatter(pos: Vector3, n: number, power: number)
	for _ = 1, math.min(n, 9) do
		local d = rand:NextUnitVector()
		d = Vector3.new(d.X, math.abs(d.Y) + 0.5, d.Z)
		local s = rand:NextNumber(0.5, 1.8)
		Fx.chunk(CFrame.new(pos + d * 2), Vector3.new(s, s * 0.7, s * 1.2), rgb(146, 108, 70), Enum.Material.SmoothPlastic, d * rand:NextNumber(24, 54) * (power / 14) ^ 0.4, rand:NextNumber(2, 4))
	end
end

-- metal on metal, or metal on ground: sparks, dust and torn plating
function Fx.crash(pos: Vector3, power: number, color: Color3, vel: Vector3)
	local k = math.clamp(power / 60, 0.15, 1.6)
	Fx.burst("metal", facing(pos), 1, 1 + k * 3)
	Fx.burst("soil", facing(pos), 1, 1 + k * 2)
	if k > 0.3 then
		for _ = 1, math.floor(2 + k * 7) do
			local d = rand:NextUnitVector()
			d = Vector3.new(d.X, math.abs(d.Y) + 0.3, d.Z)
			local s = rand:NextNumber(0.4, 1.5) * (0.7 + k * 0.6)
			Fx.chunk(CFrame.new(pos + d * 2) * CFrame.Angles(d.X * 3, d.Y * 3, 0), Vector3.new(s * 1.6, 0.14, s), if rand:NextNumber() < 0.6 then color else rgb(58, 60, 70), Enum.Material.SmoothPlastic, vel * 0.35 + d * rand:NextNumber(14, 34) * (0.6 + k), rand:NextNumber(3, 6))
		end
	end
	Fx.shake(pos, 0.25 + k * 0.6)
	Audio.at("cannon125", pos, 0.35 + k * 0.4, 0.42 + rand:NextNumber() * 0.12, 700)
	if k > 0.35 then
		Audio.at("glass", pos, 0.5 * k, 0.7, 400)
	end
end

-- a real piece of a vehicle (wheel, flap, radar) tumbling away; parts share one frame
function Fx.piece(parts, cf: CFrame, vel: Vector3, life: number)
	local root
	for _, p in parts do
		p.Anchored = false
		p.CanCollide = root == nil
		p.CanQuery, p.CanTouch = false, false
		p.CollisionGroup = "Debris"
		p.Massless = root ~= nil
		p.Parent = folder
		if root then
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = root, p
			w.Parent = p
		else
			root = p
		end
		Debris:AddItem(p, life)
	end
	if root then
		root.AssemblyLinearVelocity = vel
		root.AssemblyAngularVelocity = rand:NextUnitVector() * rand:NextNumber(4, 13)
		Fx.burst("metal", facing(cf.Position), 1, 2)
	end
end

-- parts knocked out of buildings by the server. Large panels fracture.
local broke = 0
function Fx.debris(list)
	for _, b in list do
		local cf, size, color, mat, force = b[1], b[2], b[3], Enum.Material[b[4]], b[5]
		local cam = workspace.CurrentCamera.CFrame.Position
		local dist = (cf.Position - cam).Magnitude
		if dist > 1800 then
			continue
		end
		local glass = mat == Enum.Material.Glass
		if glass then
			Fx.burst("glass", facing(cf.Position, force), 1, 1.4)
			if dist < 260 then
				Audio.at("glass", cf.Position, 0.7, 0.9 + rand:NextNumber() * 0.3)
			end
		else
			if dist < 340 and os.clock() - broke > 0.05 then -- a wall coming down is a rattle, not a hundred sounds
				broke = os.clock()
				Audio.at("block", cf.Position, math.clamp(size.Magnitude / 9, 0.4, 1.1), 1.15 - math.min(size.Magnitude, 20) * 0.02, 340)
			end
			Fx.burst("concrete", facing(cf.Position), 1, 1.8)
		end
		-- a heap of small blocks: as many as the distance and the settings allow
		local most = math.min(if dist < 220 then 30 elseif dist < 700 then 12 else 3, Settings.q().debris // 3)
		local edge = math.max((size.X * size.Y * size.Z / most) ^ (1 / 3), if glass then 1.1 else 1.3)
		local dims = { size.X, size.Y, size.Z }
		local cut = { 1, 1, 1 }
		repeat
			for a = 1, 3 do
				cut[a] = math.max(1, math.floor(dims[a] / edge + 0.5))
			end
			edge *= 1.15
		until cut[1] * cut[2] * cut[3] <= most
		local piece = Vector3.new(size.X / cut[1], size.Y / cut[2], size.Z / cut[3])
		for i = 1, cut[1] do
			for j = 1, cut[2] do
				for k = 1, cut[3] do
					local o = Vector3.new((i - 0.5) * piece.X - size.X / 2, (j - 0.5) * piece.Y - size.Y / 2, (k - 0.5) * piece.Z - size.Z / 2)
					Quirks.late(0.3, 0.07, Fx.chunk, cf * CFrame.new(o), piece * rand:NextNumber(0.72, 0.96), color, mat, force * rand:NextNumber(0.6, 1.3) + rand:NextUnitVector() * 11, rand:NextNumber(4, 8))
				end
			end
		end
	end
end

-- tracers -------------------------------------------------------------------------
local tracerPool, tracers = {}, {}
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
ray.IgnoreWater = false
ray.CollisionGroup = "Projectile"

function Fx.tracer(w, from: Vector3, vel: Vector3, ignore, visualFrom: Vector3?)
	local p = table.remove(tracerPool)
	if not p then
		p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Neon
		p.Parent = folder
	end
	local c = w.tracer or { 255, 200, 120 }
	p.Color = rgb(c[1], c[2], c[3])
	local size = w.size or 0.3
	local len = math.clamp(vel.Magnitude * 0.022, 6, 44)
	p.Size = Vector3.new(size, size, 0.2)
	p.Transparency = 1 -- shows once it has left the barrel
	table.insert(tracers, { part = p, size = size, len = len, gone = -3, pos = from, vel = vel, t = 0, life = (w.range or 2000) / math.max(vel.Magnitude, 100) * 1.15, g = (w.gravity or 0.55) * 32, ignore = ignore, off = (visualFrom or from) - from, accel = w.accel, smoke = w.smoke and Fx.trail(w.size or 0.5) })
end

-- a moving smoke trail host: returns {part, trail}
function Fx.trail(size: number, color: Color3?, life: number?)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = true, false, false, false, 1, Vector3.one * 0.2
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = Vector3.new(0, size * 1.1, 0), Vector3.new(0, -size * 1.1, 0)
	a.Parent, b.Parent = p, p
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = a, b
	t.FaceCamera = true
	t.Lifetime = life or 2.6
	t.LightInfluence = 1
	t.LightEmission = 0.08
	t.Color = hue(color or rgb(232, 232, 230))
	t.Transparency = seq(0.3, 0.55, 0.8, 1)
	t.WidthScale = seq(0.5, 1.5, 2.6, 3.4)
	t.MinLength = 1
	t.Parent = p
	p.Parent = folder
	return { part = p, trail = t }
end

function Fx.release(tr)
	if tr then
		tr.trail.Enabled = false
		Debris:AddItem(tr.part, tr.trail.Lifetime + 0.2)
	end
end

function Fx.impact(pos: Vector3, normal: Vector3, kind: string, size: number)
	local cam = workspace.CurrentCamera.CFrame.Position
	local dist = (cam - pos).Magnitude
	if dist > 2200 then
		return
	end
	local name = if kind == "dirt" then "soil" elseif BURST[kind] then kind else "concrete"
	Fx.burst(name, facing(pos, normal), 1, 0.7 + size)
	if dist < 420 then
		Audio.impact(kind, pos, size)
	end
end

-- missiles -------------------------------------------------------------------------
local missiles = {}
Fx.missiles = missiles
local function missileProp(w)
	local big = w.size or 0.6
	if w.kind == "bomb" or w.bomb then
		return Factory.prop("bomb", function(M, P, V)
			P.bomb(M, V(0, 0, 0), 2.6, 0.24)
		end)
	end
	local len = if big >= 1 then 4.4 elseif big >= 0.8 then 3.7 elseif big >= 0.6 then 2.9 else 1.7
	return Factory.prop("missile" .. len, function(M, P, V)
		P.missile(M, V(0, 0, 0), len, len * 0.029)
	end)
end

function Fx.missile(id: number, w, pos: Vector3, vel: Vector3, targetId: number)
	local m = { id = id, w = w, pos = pos, vel = vel, seen = pos, parts = Factory.clone(missileProp(w), folder), t = 0, target = targetId }
	if w.torpedo then -- a line of bubbles, no flame
		m.trail = Fx.trail(1.5, rgb(232, 240, 242), 5)
		Fx.burst("splash", facing(pos), 4)
		Audio.at("launcher", pos, 0.7, 0.6, 900)
	elseif w.kind ~= "bomb" and not w.bomb then
		m.trail = Fx.trail(0.55 + (w.size or 0.6) * 0.6, nil, 3.4)
		local host_ = m.trail.part
		m.flame = emitter(host_, { tex = FIRE, color = hue(rgb(255, 240, 200), rgb(255, 150, 50)), size = seq(1.6 * (w.size or 1) + 0.6, 0.3), alpha = seq(0.1, 1), life = { 0.05, 0.1 }, speed = { 0, 4 }, light = 1, bright = 9, rate = 70 })
		m.glow = Instance.new("PointLight")
		m.glow.Color, m.glow.Range, m.glow.Brightness, m.glow.Shadows = rgb(255, 170, 90), 26, 5, false
		m.glow.Parent = host_
		m.sound = Audio.loop("missile", host_, 0.9, 1)
		Fx.burst("launch", facing(pos), 1)
		Audio.at("missile", pos, 1.2, 1)
	end
	missiles[id] = m
end

function Fx.missileSnapshot(list)
	for _, s in list do
		local m = missiles[s[1]]
		if m then
			m.vel = s[3]
			m.err = s[2] - m.pos
			m.quiet = 0
		end
	end
end

function Fx.missileEnd(id: number)
	local m = missiles[id]
	if m then
		missiles[id] = nil
		for _, p in m.parts do
			p.part:Destroy()
		end
		if m.trail then
			if m.flame then
				m.flame.Enabled = false
				m.glow.Enabled = false
			end
			Fx.release(m.trail)
		end
	end
end

-- flares and smoke screens -----------------------------------------------------------
local flares = {}
function Fx.flares(cf: CFrame, vel: Vector3)
	for i = -2, 2 do
		if i ~= 0 then
			local tr = Fx.trail(0.7, rgb(240, 238, 232), 2)
			local e = emitter(tr.part, { tex = CORE, color = hue(rgb(255, 246, 214), rgb(255, 190, 110)), size = seq(4.6, 2), alpha = seq(0, 1), life = { 0.05, 0.12 }, speed = { 0, 3 }, light = 1, bright = 14, rate = 60, z = 2 })
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = rgb(255, 214, 150), 44, 7, false
			l.Parent = tr.part
			table.insert(flares, { tr = tr, e = e, l = l, pos = cf.Position - cf.UpVector * 3, vel = vel * 0.8 + cf:VectorToWorldSpace(Vector3.new(i * 24, -34 - math.abs(i) * 4, 10)), t = 2.6 + rand:NextNumber() * 0.5 })
		end
	end
	Audio.at("flare", cf.Position, 0.8, 1)
end

function Fx.smokeScreen(cf: CFrame)
	for i = -4, 4 do
		local dir = (cf * CFrame.Angles(0, -i * 0.24, 0)).LookVector
		local pos = cf.Position + dir * 46
		task.delay(math.abs(i) * 0.05 + 0.25, function()
			local p = Instance.new("Part")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size, p.Position = true, false, false, false, 1, Vector3.new(8, 3, 8), pos
			local e = emitter(p, { tex = PUFF, color = hue(rgb(214, 214, 212), rgb(232, 232, 230)), size = seq(5, 17, 22), alpha = seq(0.25, 0.3, 1), life = { 4, 6.5 }, speed = { 1, 6 }, drag = 1, rate = 7 * Settings.q().fx, acc = Vector3.new(0, 1, 0) + Fx.wind * 0.3 })
			p.Parent = folder
			Debris:AddItem(p, 16)
			task.wait(9)
			e.Enabled = false
		end)
	end
	Audio.at("launcher", cf.Position, 1, 1)
end

-- hand grenade: hisses, then builds a wall of smoke that hangs for a quarter of a minute
function Fx.smokeCloud(pos: Vector3)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size, p.Position = true, false, false, false, 1, Vector3.new(16, 6, 16), pos + Vector3.new(0, 4, 0)
	local e = emitter(p, { tex = PUFF, color = hue(rgb(208, 210, 208), rgb(228, 230, 228)), size = seq(3, 15, 20), alpha = seq(0.15, 0.22, 1), life = { 5, 8 }, speed = { 2, 8 }, drag = 1.2, rate = 16 * Settings.q().fx, acc = Vector3.new(0, 0.7, 0) + Fx.wind * 0.25 })
	p.Parent = folder
	Debris:AddItem(p, 22)
	task.delay(13, function()
		e.Enabled = false
	end)
	Audio.at("flare", pos, 0.9, 0.7, 500)
end

-- per-frame ------------------------------------------------------------------------
local bulkParts, bulkCF = {}, {}
function Fx.update(dt: number)
	local now = os.clock()
	for i = #busy, 1, -1 do
		local h = busy[i]
		if now > h.free then
			busy[i] = busy[#busy]
			busy[#busy] = nil
			table.insert(h.pool, h)
		end
	end
	for _, l in lights do
		if l.t > 0 then
			l.t -= dt
			l.light.Brightness = l.b * math.max(l.t / l.life, 0) ^ 1.5
		end
	end
	for i = #chunks, 1, -1 do
		local c = chunks[i]
		c.t -= dt
		if c.t <= 0 then
			table.remove(chunks, i)
			c.part.Parent = nil
			if #chunkPool < 80 then
				table.insert(chunkPool, c.part)
			else
				c.part:Destroy()
			end
		elseif c.t < 1 then
			c.part.Transparency = math.max(c.part.Transparency, 1 - c.t)
		end
	end
	local n = 0
	local i = 1
	while i <= #tracers do
		local t = tracers[i]
		t.t += dt
		if t.accel and t.t < 1 then
			t.vel += t.vel.Unit * t.accel * dt
		end
		t.vel += Vector3.new(0, -t.g * dt, 0)
		local step = t.vel * dt
		ray.FilterDescendantsInstances = t.ignore or {}
		local hit = workspace:Raycast(t.pos, step, ray)
		if hit or t.t > t.life then
			t.part.CFrame = CFrame.new(0, -5000, 0)
			table.insert(tracerPool, t.part)
			Fx.release(t.smoke)
			tracers[i] = tracers[#tracers]
			tracers[#tracers] = nil
		else
			t.pos += step
			if t.gone < t.len then -- the streak grows out of the muzzle, never back past it
				t.gone += step.Magnitude
				if t.gone > 0.5 then
					t.part.Size = Vector3.new(t.size, t.size, math.min(t.gone, t.len))
					t.part.Transparency = 0.05
				end
			end
			t.off *= math.max(0, 1 - dt * 6) -- converge from barrel to true path
			local at = t.pos + t.off
			n += 1
			bulkParts[n], bulkCF[n] = t.part, CFrame.lookAt(at, at + t.vel) * CFrame.new(0, 0, t.part.Size.Z / 2)
			if t.smoke then
				n += 1
				bulkParts[n], bulkCF[n] = t.smoke.part, CFrame.new(at)
			end
			i += 1
		end
	end
	for id, m in missiles do
		m.t += dt
		m.quiet = (m.quiet or 0) + dt
		if m.quiet > 1.6 then
			Fx.missileEnd(id) -- lost touch with it
			continue
		end
		m.pos += m.vel * dt
		if m.err then
			local k = math.min(1, dt * 8)
			m.pos += m.err * k
			m.err *= 1 - k
		end
		local dir = if m.vel.Magnitude > 1 then m.vel.Unit else -Vector3.zAxis
		if m.w.kind == "bomb" or m.w.bomb then
			dir = (dir * m.vel.Magnitude + Vector3.new(0, 0.01, 0)).Unit
		end
		local up = if math.abs(dir.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
		local cf = CFrame.lookAt(m.pos, m.pos + dir, up)
		m.cf = cf
		for _, p in m.parts do
			n += 1
			bulkParts[n], bulkCF[n] = p.part, cf * p.offset
		end
		if m.trail then
			n += 1
			bulkParts[n], bulkCF[n] = m.trail.part, cf * CFrame.new(0, 0, 4)
			if m.t > (m.w.burn or 2) + 0.3 and m.flame and m.flame.Enabled then
				m.flame.Enabled, m.glow.Enabled = false, false
				m.trail.trail.Transparency = seq(0.75, 0.9, 1)
			end
		end
	end
	for k = #flares, 1, -1 do
		local f = flares[k]
		f.t -= dt
		f.vel += Vector3.new(-f.vel.X * 1.1 * dt, -30 * dt, -f.vel.Z * 1.1 * dt)
		f.pos += f.vel * dt
		n += 1
		bulkParts[n], bulkCF[n] = f.tr.part, CFrame.new(f.pos)
		if f.t <= 0 then
			f.e.Enabled, f.l.Enabled = false, false
			Fx.release(f.tr)
			table.remove(flares, k)
		end
	end
	for k = #puffs, 1, -1 do
		local p = puffs[k]
		p.t += dt / p.life
		if p.t >= 1 then
			p.part.Parent = nil
			table.insert(puffPool, p.part)
			puffs[k] = puffs[#puffs]
			puffs[#puffs] = nil
		else
			local out = 1 - (1 - p.t) ^ 3
			-- swells past its size, then shrinks to nothing
			local s = if p.t < 0.22 then math.sin(p.t / 0.22 * 1.9) * 1.06 else 1 - ((p.t - 0.22) / 0.78) ^ 2
			p.part.Size = Vector3.one * math.max(p.size * s, 0.1)
			n += 1
			bulkParts[n], bulkCF[n] = p.part, CFrame.new(p.pos + p.go * out)
		end
	end
	for _, w in words do
		if w.gui.Enabled then
			w.t += dt
			local s = if w.t < 0.12 then w.t / 0.12 * 1.25 elseif w.t < 0.2 then 1.25 - (w.t - 0.12) / 0.08 * 0.25 elseif w.t < 0.75 then 1 else math.max(0, 1 - (w.t - 0.75) / 0.2)
			w.gui.Size = UDim2.fromScale(w.size * s, w.size * s)
			if w.t > 0.95 then
				w.gui.Enabled = false
			end
		end
	end
	for k = n + 1, #bulkParts do
		bulkParts[k], bulkCF[k] = nil, nil
	end
	if n > 0 then
		workspace:BulkMoveTo(bulkParts, bulkCF, Enum.BulkMoveMode.FireCFrameChanged)
	end
	Fx.trauma = math.max(0, Fx.trauma - dt * 1.35)
end

-- applied last by the camera
function Fx.cameraShake(): CFrame
	if not Settings.get("shake") or Fx.trauma <= 0.001 then
		return CFrame.identity
	end
	local s = Fx.trauma * Fx.trauma
	local t = os.clock() * 17
	return CFrame.new(math.noise(t, 1) * s * 0.9, math.noise(t, 2) * s * 0.9, 0) * CFrame.Angles(math.noise(t, 3) * s * 0.07, math.noise(t, 4) * s * 0.07, math.noise(t, 5) * s * 0.1)
end

function Fx.clear()
	for id in missiles do
		Fx.missileEnd(id)
	end
end

function Fx.weapon(i: number)
	return WDefs.BYINDEX[i]
end

return Fx
