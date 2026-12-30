--!nonstrict
-- Little shows made of coloured blocks: where an enemy goes down (the killer's kill effect), where
-- somebody comes back, and where a sector or a flag changes hands. Looks only: the parts have no
-- collisions, come from a pool, and there are fewer of them on low graphics.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Fx = require(script.Parent.Fx)
local Audio = require(script.Parent.Audio)
local Settings = require(script.Parent.Settings)
local F = {}
local V3, rgb = Vector3.new, Color3.fromRGB
local PARTY = { rgb(255, 82, 92), rgb(255, 202, 40), rgb(74, 196, 96), rgb(64, 156, 255), rgb(188, 92, 255), rgb(255, 255, 255) }
local GOLD = rgb(255, 202, 52)

local folder, pool, live = nil, {}, {}
local function rnd(a: number, b: number): number
	return a + (b - a) * math.random()
end
-- o: size, color, at, v (speed), g (gravity), life, spin, ball, neon, fade, sway, face (a CFrame to keep)
local function bit(o)
	if #live > 170 then
		return
	end
	local p = table.remove(pool)
	if not p then
		p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	end
	if not folder or not folder.Parent then
		folder = Instance.new("Folder")
		folder.Name = "Shows"
		folder.Parent = workspace
	end
	p.Shape = if o.ball then Enum.PartType.Ball else Enum.PartType.Block
	p.Material = if o.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Size, p.Color, p.Transparency = o.size, o.color, o.clear or 0
	local cf = CFrame.new(o.at) * (o.turn or CFrame.Angles(math.random() * 6, math.random() * 6, 0))
	p.CFrame = cf
	p.Parent = folder
	table.insert(live, { p = p, cf = cf, v = o.v or Vector3.zero, g = o.g or 0, t = 0, life = o.life, spin = if o.spin then V3(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)) * o.spin else nil, size = o.size, clear = o.clear or 0, sway = o.sway, drag = o.drag or 0, wait = o.wait or 0 })
end
local function many(n: number): number
	return math.max(3, math.floor(n * math.clamp(Settings.q().fx, 0.35, 1.2) + 0.5))
end

local SHOW = {}
function SHOW.confetti(at)
	for _ = 1, many(34) do
		bit({ size = V3(0.42, 0.42, 0.08), color = PARTY[math.random(#PARTY)], at = at, v = V3(rnd(-13, 13), rnd(14, 30), rnd(-13, 13)), g = 26, drag = 1.4, life = rnd(1.4, 2.4), spin = 9 })
	end
	Audio.at("bolt", at, 0.7, 1.8, 260)
end
function SHOW.cubes(at, color)
	for _ = 1, many(26) do
		local s = rnd(0.4, 1)
		bit({ size = V3(s, s, s), color = color:Lerp(Color3.new(1, 1, 1), rnd(0, 0.45)), at = at + V3(rnd(-1, 1), rnd(-2, 2), rnd(-1, 1)), v = V3(rnd(-15, 15), rnd(8, 26), rnd(-15, 15)), g = 60, life = rnd(0.8, 1.4), spin = 7 })
	end
	Audio.at("block", at, 0.8, 1.2, 260)
end
function SHOW.bubbles(at)
	for _ = 1, many(20) do
		local s = rnd(0.5, 1.5)
		bit({ size = V3(s, s, s), color = rgb(170, 224, 255), clear = 0.35, ball = true, at = at + V3(rnd(-1.8, 1.8), rnd(-2.5, 1), rnd(-1.8, 1.8)), v = V3(rnd(-1, 1), rnd(5, 10), rnd(-1, 1)), sway = rnd(1, 3), life = rnd(1.4, 2.6) })
	end
	Audio.at("shell", at, 0.5, 2.2, 200)
end
function SHOW.stars(at)
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		bit({ size = V3(0.7, 0.7, 0.16), color = GOLD, neon = true, at = at + V3(math.cos(a) * 2.2, 3, math.sin(a) * 2.2), v = V3(-math.sin(a) * 9, 2.2, math.cos(a) * 9), life = 1.5, spin = 5, drag = 0.4 })
	end
	SHOW.puff(at, GOLD)
end
function SHOW.puff(at, color)
	for _ = 1, many(10) do
		local s = rnd(0.3, 0.6)
		bit({ size = V3(s, s, s), color = color, at = at, v = V3(rnd(-9, 9), rnd(2, 12), rnd(-9, 9)), g = 18, drag = 2, life = rnd(0.5, 0.9), spin = 5 })
	end
end
function SHOW.coins(at)
	for _ = 1, many(24) do
		bit({ size = V3(0.7, 0.7, 0.16), color = GOLD, at = at, v = V3(rnd(-9, 9), rnd(20, 34), rnd(-9, 9)), g = 58, life = rnd(1, 1.6), spin = 12 })
	end
	Audio.at("shell", at, 0.9, 1.7, 260)
end
function SHOW.bolt(at)
	local p = at + V3(rnd(-4, 4), 46, rnd(-4, 4))
	for i = 1, 8 do
		local q = if i == 8 then at - V3(0, 2, 0) else p:Lerp(at, i / 8) + V3(rnd(-3, 3), 0, rnd(-3, 3))
		q = V3(q.X, at.Y + 46 * (1 - i / 8) - (if i == 8 then 2 else 0), q.Z)
		local mid = (p + q) / 2
		bit({ size = V3(0.55, 0.55, (q - p).Magnitude + 0.4), color = rgb(196, 226, 255), neon = true, at = mid, turn = CFrame.lookAt(mid, q).Rotation, life = 0.28 })
		p = q
	end
	Fx.flash(at, 40, rgb(190, 220, 255), 0.25, 6)
	SHOW.puff(at, rgb(190, 220, 255))
	Audio.at("explosion", at, 0.5, 2.4, 420)
end
function SHOW.rocket(at)
	for i = 0, 2 do
		task.delay(i * 0.16, Fx.firework, at + V3(rnd(-6, 6), 13 + i * 5, rnd(-6, 6)), PARTY[math.random(5)])
	end
	Audio.at("explosion_far", at, 0.5, 2.2, 420)
end
function SHOW.ghost(at)
	local v = V3(0, 6.5, 0)
	local white = rgb(238, 244, 255)
	for _, q in { { V3(0, 0.6, 0), V3(2, 2, 2), true }, { V3(0, -0.6, 0), V3(1.9, 2, 1.5) }, { V3(-0.6, -1.9, 0), V3(0.55, 0.8, 1.2) }, { V3(0.6, -1.9, 0), V3(0.55, 0.8, 1.2) }, { V3(-1.3, -0.3, 0), V3(0.8, 0.5, 0.5) }, { V3(1.3, -0.3, 0), V3(0.8, 0.5, 0.5) } } do
		bit({ size = q[2], color = white, clear = 0.25, ball = q[3], at = at + q[1], v = v, turn = CFrame.identity, sway = 1.6, life = 2.2 })
	end
	for _, x in { -0.4, 0.4 } do
		for _, z in { -0.95, 0.95 } do
			bit({ size = V3(0.35, 0.5, 0.2), color = rgb(30, 32, 44), at = at + V3(x, 0.8, z), v = v, turn = CFrame.identity, sway = 1.6, life = 2.2 })
		end
	end
	Audio.at("reward", at, 0.35, 0.6, 200)
end
function SHOW.crown(at)
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		bit({ size = V3(0.95, if i % 2 == 0 then 1.7 else 1, 0.28), color = GOLD, neon = true, at = at + V3(math.cos(a) * 1.3, 3.2 + (if i % 2 == 0 then 0.35 else 0), math.sin(a) * 1.3), turn = CFrame.Angles(0, math.pi / 2 - a, 0), v = V3(0, 3.4, 0), life = 1.8 })
	end
	SHOW.coins(at)
end

-- the kill effect somebody has chosen (Defs/Gear, kind "effect")
function F.play(id: string, at: Vector3, side: string?)
	local cam = workspace.CurrentCamera
	if SHOW[id] and cam and (cam.CFrame.Position - at).Magnitude < 600 then
		SHOW[id](at, Config.TEAMS[side or "Volk"].color)
	end
end
-- somebody comes back into the battle
function F.spawn(at: Vector3, side: string)
	local color = Config.TEAMS[side].color
	for _ = 1, many(14) do
		local a, s = rnd(0, 6.28), rnd(0.25, 0.6)
		bit({ size = V3(s, s, s), color = color:Lerp(Color3.new(1, 1, 1), rnd(0, 0.6)), neon = true, at = at + V3(math.cos(a) * 2, rnd(-3, 0), math.sin(a) * 2), v = V3(0, rnd(7, 15), 0), life = rnd(0.5, 0.9), spin = 3 })
	end
end
-- a sector or a flag changes hands: a ring of the winner's colour runs outwards
function F.capture(at: Vector3, side: string, r: number?)
	local color = Config.TEAMS[side].color
	local n = many(22)
	for i = 1, n do
		local a = i / n * math.pi * 2
		bit({ size = V3(1, 1, 1), color = color, neon = true, at = at + V3(math.cos(a) * 3, 1, math.sin(a) * 3), v = V3(math.cos(a), 0.15, math.sin(a)) * (r or 22) * 1.5, drag = 1.2, life = 0.9, spin = 4 })
	end
	SHOW.confetti(at + V3(0, 4, 0))
end

function F.update(dt: number)
	for i = #live, 1, -1 do
		local b = live[i]
		b.t += dt
		if b.t >= b.life then
			b.p.Parent = nil
			table.insert(pool, b.p)
			live[i] = live[#live]
			live[#live] = nil
			continue
		end
		b.v = b.v * math.max(0, 1 - b.drag * dt) - V3(0, b.g * dt, 0)
		local move = b.v * dt
		if b.sway then
			move += V3(math.sin(b.t * 5 + b.sway * 3), 0, math.cos(b.t * 4 + b.sway)) * b.sway * dt
		end
		local turn = if b.spin then CFrame.Angles(b.spin.X * dt, b.spin.Y * dt, b.spin.Z * dt) else CFrame.identity
		b.cf = (b.cf + move) * turn
		b.p.CFrame = b.cf
		local left = (b.life - b.t) / math.min(b.life, 0.4)
		if left < 1 then
			b.p.Size = b.size * math.max(left, 0.05)
			b.p.Transparency = b.clear + (1 - b.clear) * (1 - left) * 0.5
		end
	end
end
_ = Players
return F
