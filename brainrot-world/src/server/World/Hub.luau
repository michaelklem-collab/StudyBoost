--!nonstrict
-- The hub island: plaza, fusion laboratory, portal and the parks around them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local W = require(ReplicatedStorage.Config.WorldConfig)
local K = require(script.Parent.Kit)
local C, part = K.C, K.part
local V3, CF, A, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local H = {}

local function polar(r: number, deg: number, y: number?): Vector3
	return V3(math.sin(rad(deg)) * r, y or 0, math.cos(rad(deg)) * r)
end

local function island()
	local f = K.folder("MainHub")
	-- real water over a turquoise floor, getting deeper in steps
	part(f, "box", V3(2048, 2, 2048), CF(0, -15, 0), Color3.fromRGB(40, 140, 214), { Name = "Sea" })
	for x = -3, 3, 2 do -- in pieces, because one call may only fill so much
		for z = -3, 3, 2 do
			workspace.Terrain:FillBlock(CF(x * 256, -8, z * 256), V3(512, 12, 512), Enum.Material.Water)
		end
	end
	part(f, "tube", V3(W.ISLAND * 2 + 190, 6, W.ISLAND * 2 + 190), CF(0, -11.6, 0), Color3.fromRGB(110, 224, 226), { Name = "Shallows" })
	part(f, "tube", V3(W.ISLAND * 2 + 44, 12, W.ISLAND * 2 + 44), CF(0, -8, 0), Color3.fromRGB(255, 226, 160), { Name = "Beach" })
	part(f, "tube", V3(W.ISLAND * 2, 8, W.ISLAND * 2), CF(0, -4, 0), C.grass, { Name = "Grass" })
	part(f, "tube", V3(W.PLAZA * 2 + 12, 1.2, W.PLAZA * 2 + 12), CF(0, 0, 0), C.purple, { Name = "Kerb" })
	part(f, "tube", V3(W.PLAZA * 2, 2, W.PLAZA * 2), CF(0, 0, 0), C.cream, { Name = "Plaza" })
	part(f, "tube", V3(150, 0.1, 150), CF(0, 1.02, 0), C.path, { Name = "Inlay" })
	part(f, "tube", V3(142, 0.12, 142), CF(0, 1.04, 0), C.cream, { Name = "Inlay" })
	-- a star of colour under the spawn
	for i = 0, 11 do
		part(f, "box", V3(5, 0.12, 20), CF(0, 1.06, 48) * A(0, rad(i * 30), 0) * CF(0, 0, 12), ({ C.pink, C.yellow, C.cyan })[i % 3 + 1])
	end
	local s = Instance.new("SpawnLocation")
	s.Anchored, s.Neutral, s.Duration, s.CanCollide = true, true, 0, false
	s.Size, s.CFrame, s.Transparency = V3(14, 1, 14), CF(W.SPAWN.Position) * W.SPAWN.Rotation * CF(0, -2.6, 0), 1
	s.TopSurface = Enum.SurfaceType.Smooth
	s.Parent = f
	for i = 1, W.MAX_PLAYERS do
		local a = (i - 0.5) * 360 / W.MAX_PLAYERS
		local mid = (W.PLAZA + W.PLOT_RING - W.PLOT / 2) / 2
		part(f, "box", V3(16, 0.6, W.PLOT_RING - W.PLOT / 2 - W.PLAZA + 6), CF(polar(mid, a, 0.1)) * A(0, rad(a), 0), C.path, { Name = "Path" })
		for k = -1, 1, 2 do
			K.lamp(f, polar(W.PLAZA + 26, a + k * 5.5), ({ C.yellow, C.pink, C.cyan, C.lime })[i % 4 + 1])
			K.garland(f, polar(W.PLAZA + 26, a + k * 5.5, 13), polar(W.PLAZA + 26, a + k * 22.5, 17), 9, 4)
		end
		-- a little wood between two parks
		local b = i * 360 / W.MAX_PLAYERS
		for k, q in { { 212, -5, 1.2 }, { 238, 6, 1.7 }, { 262, -4, 1.4 }, { 292, 3, 1.9 }, { 176, 1.5, 1 }, { 318, -7, 1.5 }, { 316, 11, 1.2 } } do
			local tint = ({ C.grass2, Color3.fromRGB(255, 150, 200), Color3.fromRGB(80, 200, 160) })[(i + k) % 3 + 1]
			if k == 4 or k == 6 then
				K.pine(f, polar(q[1], b + q[2]), q[3], Color3.fromRGB(70, 190, 130))
			else
				K.tree(f, polar(q[1], b + q[2]), q[3], tint, k == 2, if (i + k) % 3 == 0 then "fruit" else nil)
			end
		end
		for k, q in { { 128, -8 }, { 128, 8 }, { 160, -4 }, { 196, 6 }, { 224, -8 }, { 254, 8 } } do
			K.bush(f, polar(q[1], b + q[2]), 1.1 + k % 3 * 0.25, C.grass2, ({ C.pink, C.white, C.yellow })[(i + k) % 3 + 1])
		end
		for k = -1, 1, 2 do
			K.palm(f, polar(332, b + k * 9, -2), 1.35 + (i % 3) * 0.12, i * 1.3 + k)
			K.bed(f, CF(polar(W.PLAZA + 3, b + k * 8, 0.4)) * A(0, rad(b + k * 8), 0), 14, { C.pink, C.white, C.purple, C.yellow })
		end
		K.flower(f, CF(polar(150, b)) * A(0, rad(b + 180), 0), 1.1, ({ C.pink, C.white, C.orange, C.cyan })[i % 4 + 1])
		K.flower(f, CF(polar(141, b + 4)) * A(0, rad(b + 170), 0), 0.75, ({ C.purple, C.red, C.white, C.pink })[i % 4 + 1])
	end
	-- the edge: rocks to look at, an invisible fence to stay dry
	for i = 1, 40 do
		local a = i * 9
		part(f, "box", V3(56, 60, 2), CF(polar(W.ISLAND - 2, a, 26)) * A(0, rad(a), 0), C.white, { Transparency = 1, CanQuery = false, CastShadow = false, Name = "Fence" })
		if i % 2 == 0 then
			local d = 12 + (i * 7) % 11
			part(f, "ball", V3(d, d * 0.7, d), CF(polar(W.ISLAND + 8, a + 3, -1)), Color3.fromRGB(190, 180, 200), { ghost = true })
		end
	end
	for k, q in { { 250, 200, 96, 2.2, C.pink, C.yellow }, { 330, 320, 120, 2.6, C.cyan, C.white }, { 400, 130, 130, 3, C.purple, C.orange } } do
		K.balloon(f, polar(q[1], q[2], q[3]), q[4], q[5], q[6])
		_ = k
	end
	-- the fountain behind the spawn, with a golden guest on top
	local mid = W.ARENA
	part(f, "tube", V3(30, 2.4, 30), CF(mid + V3(0, 1.2, 0)), C.white)
	part(f, "tube", V3(26, 0.4, 26), CF(mid + V3(0, 2.3, 0)), Color3.fromRGB(96, 214, 255), { mat = "Glass", Transparency = 0.15 })
	part(f, "tube", V3(31, 0.7, 31), CF(mid + V3(0, 0.5, 0)), C.purple)
	part(f, "tube", V3(7, 6, 7), CF(mid + V3(0, 4.5, 0)), C.white)
	part(f, "tube", V3(15, 1.2, 15), CF(mid + V3(0, 7.6, 0)), C.yellow)
	for i = 0, 11 do
		local cf = CF(mid + V3(0, 8, 0)) * A(0, rad(i * 30), 0)
		local jet = part(f, "ball", V3(0.9, 6.4, 0.9), cf * CF(0, -2.6, 8.4) * A(rad(-16), 0, 0), Color3.fromRGB(170, 236, 255), { mat = "Glass", Transparency = 0.35, ghost = true, CastShadow = false })
		if i % 3 == 0 then
			K.emitter(jet, { Rate = 9, Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(2, 4), Size = NumberSequence.new(0.7, 0), Color = ColorSequence.new(Color3.fromRGB(210, 246, 255)), Acceleration = V3(0, -14, 0), SpreadAngle = Vector2.new(50, 50) })
		end
	end
	local guest = part(f, "box", V3(1, 1, 1), CF(mid + V3(0, 8.2, 0)), C.white, { Transparency = 1, ghost = true, CastShadow = false, Name = "Statue" })
	guest:SetAttribute("Skin", "Gold")
	guest:SetAttribute("Creature", "Galaxicorn")
	guest:AddTag("Statue")
	for i, q in { { 420, 30, 120, 3.4 }, { 520, 95, 150, 4.2 }, { 460, 160, 110, 3 }, { 560, 215, 160, 4.4 }, { 480, 280, 130, 3.6 }, { 600, 335, 170, 4.6 } } do
		K.cloud(f, polar(q[1], q[2], q[3]), q[4])
		_ = i
	end
	-- pedestals: what fusion can do, for everybody who arrives. The creatures are drawn by the clients
	local show = { { "MechaDrake", -62, 62 }, { "SharkVision", 62, 62 }, { "AstroCat", -62, -34 }, { "Dragonana", 62, -34 } }
	for _, q in show do
		local at = V3(q[2], 1, q[3])
		part(f, "tube", V3(17, 1.4, 17), CF(at + V3(0, 0.7, 0)), C.purple)
		part(f, "tube", V3(14, 1.6, 14), CF(at + V3(0, 2.2, 0)), C.white)
		part(f, "tube", V3(14.4, 0.5, 14.4), CF(at + V3(0, 1.8, 0)), C.yellow, { mat = "Neon" })
		local p = part(f, "box", V3(1, 1, 1), CF(at + V3(0, 3, 0)), C.white, { Transparency = 1, ghost = true, CastShadow = false, Name = "Statue" })
		p:SetAttribute("Creature", q[1])
		p:AddTag("Statue")
	end
end

local function lab()
	local m = Instance.new("Model")
	m.Name = "FusionLaboratory"
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local O = W.LAB
	local function p(shape, size, cf, color, o)
		return part(m, shape, size, O * cf, color, o)
	end
	p("tube", V3(78, 1, 78), CF(0, 0.5, 0), C.dark)
	p("tube", V3(74, 1.2, 74), CF(0, 0.6, 0), C.steel)
	p("tube", V3(62, 0.2, 62), CF(0, 1.22, 0), C.purple)
	p("tube", V3(58, 0.22, 58), CF(0, 1.24, 0), Color3.fromRGB(232, 236, 250))
	-- two pods
	for k, at in { W.POD_A, W.POD_B } do
		local c = if k == 1 then C.pink else C.cyan
		local b = CF(at.X, 0, at.Z)
		p("tube", V3(17, 1.4, 17), b * CF(0, 1.4, 0), C.dark)
		p("tube", V3(15, 0.4, 15), b * CF(0, 2.2, 0), c, { mat = "Neon" })
		p("tube", V3(14, 15, 14), b * CF(0, 9.9, 0), c:Lerp(C.white, 0.5), { mat = "Glass", Transparency = 0.72, CastShadow = false })
		p("tube", V3(17, 1.6, 17), b * CF(0, 18, 0), C.steel)
		p("tube", V3(12, 1.8, 12), b * CF(0, 19.6, 0), c)
		p("ball", V3(7, 7, 7), b * CF(0, 21.4, 0), C.yellow, { mat = "Neon", Name = if k == 1 then "LampA" else "LampB" })
		for i = 0, 3 do
			p("box", V3(0.8, 15.4, 1.2), b * A(0, rad(45 + i * 90), 0) * CF(0, 9.9, 7.4), C.steel)
		end
		-- the pipe into the reactor
		local s = if k == 1 then -1 else 1
		p("tube", V3(4, 14, 4), CF(s * 21, 24.5, 6) * CF(0, 1.2, 0), C.steel)
		p("ball", V3(5.4, 5.4, 5.4), CF(s * 21, 32.6, 6), C.steel)
		local from, to = V3(s * 21, 32.6, 6), V3(s * 13, 22, -8)
		local mid = (from + to) / 2
		p("box", V3(3.6, 3.6, (to - from).Magnitude), CFrame.lookAt(mid, to), c, { mat = "Neon", Name = "Pipe" .. k })
	end
	-- the reactor: a big ring with a ball of energy in it
	local core = CF(0, 18, -8)
	p("tube", V3(24, 2.6, 24), CF(0, 2, -8), C.dark)
	p("tube", V3(19, 0.6, 19), CF(0, 3.5, -8), C.yellow, { mat = "Neon", Name = "Pad" })
	for s = -1, 1, 2 do
		p("box", V3(5, 26, 6), CF(s * 17, 13, -9), C.purple)
		p("box", V3(6, 2, 7), CF(s * 17, 26.6, -9), C.yellow)
		p("box", V3(1, 20, 0.4), CF(s * 17, 13, -5.9), C.cyan, { mat = "Neon" })
	end
	local ring = Instance.new("Model")
	ring.Name = "Ring"
	ring.WorldPivot = O * core
	ring.Parent = m
	K.ring(ring, O * core, 14, 20, V3(0, 3.4, 4.2), { C.steel, C.steel, C.dark })
	K.ring(ring, O * core * CF(0, 0, 0), 12, 20, V3(0, 0.7, 2.4), { C.cyan, C.pink }, { mat = "Neon", CastShadow = false })
	for _, r in ring:GetChildren() do
		r.CanCollide = false
	end
	p("ball", V3(11, 11, 11), core, Color3.fromRGB(255, 120, 236), { mat = "Neon", ghost = true, CastShadow = false, Name = "Energy" })
	p("ball", V3(15, 15, 15), core, C.cyan, { mat = "Glass", Transparency = 0.7, ghost = true, CastShadow = false, Name = "Shell" })
	-- lightning towers and vats behind it
	for s = -1, 1, 2 do
		local b = CF(s * 29, 0, -17)
		p("tube", V3(7, 3, 7), b * CF(0, 2.4, 0), C.dark)
		for i = 0, 5 do
			p("tube", V3(5 - i * 0.45, 1.2, 5 - i * 0.45), b * CF(0, 5 + i * 3.2, 0), C.orange)
			p("tube", V3(2.6, 2.4, 2.6), b * CF(0, 6.6 + i * 3.2, 0), C.steel)
		end
		p("ball", V3(6.4, 6.4, 6.4), b * CF(0, 26, 0), C.cyan, { mat = "Neon", Name = "Coil" })
		local v = CF(s * 14, 0, -26)
		p("tube", V3(10, 12, 10), v * CF(0, 7, 0), if s < 0 then C.lime else C.orange, { mat = "Glass", Transparency = 0.25 })
		p("tube", V3(11, 1.4, 11), v * CF(0, 1.8, 0), C.steel)
		p("tube", V3(11, 1.4, 11), v * CF(0, 13.4, 0), C.steel)
	end
	-- the board above it all
	p("box", V3(58, 11, 2), CF(0, 41, -10), C.ink)
	p("box", V3(60.4, 13.4, 1.4), CF(0, 41, -10.4), C.yellow, { mat = "Neon" })
	K.big(m, O * CF(0, 40.6, -9), 58, 11, "FUSION LAB", 9, C.yellow)
	for s = -1, 1, 2 do
		p("box", V3(2.4, 14, 2.4), CF(s * 17, 33, -10), C.steel)
	end
	-- the desk with the big red button
	local desk = CF(0, 1.2, 20)
	p("box", V3(12, 3.6, 4), desk * CF(0, 1.8, 0), C.purple)
	p("box", V3(12.6, 0.6, 5), desk * CF(0, 3.8, 0) * A(rad(12), 0, 0), C.steel)
	p("tube", V3(3.4, 0.7, 3.4), desk * CF(0, 4.3, 0) * A(rad(12), 0, 0), C.ink)
	p("ball", V3(2.8, 2.2, 2.8), desk * CF(0, 4.6, 0), C.red, { mat = "Neon" })
	for s = -1, 1, 2 do
		p("box", V3(3, 0.2, 2.6), desk * CF(s * 4, 4.15, 0) * A(rad(12), 0, 0), C.cyan, { mat = "Neon" })
	end
	local hot = p("box", V3(1, 1, 1), desk * CF(0, 5, 0), C.white, { Transparency = 1, ghost = true, Name = "Desk" })
	K.prompt(hot, "Fuse", "Fusion machine", "Fuse creatures", 20)
	m.Parent = workspace
end

function H.portal(parent: Instance, cf: CFrame, title: string, color: Color3, to: string)
	part(parent, "tube", V3(26, 1.2, 26), cf * CF(0, 0.2, 0), C.purple)
	part(parent, "tube", V3(22, 1.2, 22), cf * CF(0, 0.6, 0), C.white)
	local mid = cf * CF(0, 12.4, 0)
	K.ring(parent, mid, 11, 18, V3(0, 3, 4), { C.yellow, C.orange, C.pink })
	local d = part(parent, "tube", V3(20, 0.8, 20), mid * A(math.pi / 2, 0, 0), color, { mat = "Neon", Transparency = 0.15, ghost = true, CastShadow = false, Name = "Disc" })
	d:SetAttribute("To", to)
	d:AddTag("Portal")
	K.emitter(d, { Rate = 16, Lifetime = NumberRange.new(1, 1.8), Speed = NumberRange.new(2, 5), Size = NumberSequence.new(1.3, 0), Color = ColorSequence.new(color:Lerp(C.white, 0.4)), LightEmission = 0.8, SpreadAngle = Vector2.new(180, 180) })
	K.glow(d, color, 40, 2)
	part(parent, "tube", V3(12, 0.9, 12), mid * A(math.pi / 2, 0, 0), color:Lerp(C.white, 0.6), { mat = "Neon", Transparency = 0.2, ghost = true, CastShadow = false })
	part(parent, "box", V3(30, 6.4, 1.4), cf * CF(0, 28, -0.4), C.ink)
	K.big(parent, cf * CF(0, 27.8, 0.4), 30, 6.4, title, 3.3, C.white)
	for s = -1, 1, 2 do
		part(parent, "box", V3(1.6, 8, 1.4), cf * CF(s * 9, 23, -0.4), C.steel)
	end
end

-- the catwalk: a red carpet between two booths with curtains
local function catwalk()
	local f = K.folder("Catwalk")
	local mid, L = W.CATWALK, W.CATWALK_L
	local deep = Color3.fromRGB(206, 30, 66)
	part(f, "box", V3(L * 2 + 14, 0.5, 15), CF(mid + V3(0, -0.28, 0)), C.yellow, { Name = "Edge" })
	part(f, "box", V3(L * 2 + 14, 0.6, 13), CF(mid + V3(0, -0.28, 0)), C.red, { Name = "Carpet" })
	part(f, "tube", V3(12.4, 0.64, 12.4), CF(mid + V3(0, -0.28, 0)), C.yellow, { CanCollide = false })
	part(f, "tube", V3(11, 0.68, 11), CF(mid + V3(0, -0.28, 0)), deep, { CanCollide = false })
	for i = 0, 4 do -- a star for the ones who stop there
		part(f, "box", V3(1.5, 0.1, 4.6), CF(mid + V3(0, 0.1, 0)) * A(0, rad(i * 72), 0) * CF(0, 0, 2), C.yellow, { ghost = true, CastShadow = false })
	end
	for x = -L + 8, L - 8, 7.5 do
		for s = -1, 1, 2 do
			local c = ({ C.white, C.yellow, C.cyan })[math.floor((x + L) / 7.5) % 3 + 1]
			part(f, "ball", V3(1.1, 1.1, 1.1), CF(mid + V3(x, 0.1, s * 7.4)), c, { mat = "Neon", ghost = true, CastShadow = false, Name = "Bulb" })
		end
	end
	for s = -1, 1, 2 do
		local b = CF(mid + V3(s * (L + 3), 0, 0))
		for z = -1, 1, 2 do
			for x = -1, 1, 2 do
				part(f, "tube", V3(1.3, 14, 1.3), b * CF(x * 6, 7, z * 7.6), C.yellow)
			end
			for i = 0, 3 do -- curtains, held back
				part(f, "tube", V3(1.7, 11 - i * 0.9, 1.7), b * CF(s * -5.6, 7.6 + i * 0.4, z * (6.6 - i * 1.1)), if i % 2 == 0 then deep else C.red, { ghost = true })
			end
		end
		for i = -3, 3 do -- the back wall
			part(f, "tube", V3(2.2, 13, 2.2), b * CF(s * 5.6, 6.5, i * 2), if i % 2 == 0 then deep else C.red, { ghost = true })
		end
		for i = 0, 6 do -- a striped roof
			part(f, "box", V3(2.1, 1.4, 17), b * CF(-6 + i * 2, 14.6, 0), if i % 2 == 0 then C.red else C.white)
		end
		for i = 0, 4 do
			part(f, "ball", V3(3.4, 2.6, 1.2), b * CF(-5.6 + i * 2.8, 13.6, 8.6), if i % 2 == 0 then C.white else C.red, { ghost = true, CastShadow = false })
		end
		part(f, "box", V3(20, 5.4, 1.2), b * CF(0, 18, 7.6), C.ink)
		part(f, "box", V3(21.4, 6.8, 0.8), b * CF(0, 18, 7.2), C.yellow, { mat = "Neon" })
		K.big(f, b * CF(0, 18, 8.3), 20, 5.4, "CATWALK", 3.7, C.yellow)
		local top = part(f, "ball", V3(3, 3, 3), b * CF(0, 23, 7.4), C.yellow, { mat = "Neon", ghost = true, CastShadow = false })
		K.glow(top, C.yellow, 30, 1.4)
		local puff = part(f, "box", V3(1, 6, 10), b * CF(s * -5, 5, 0), C.white, { Transparency = 1, ghost = true, CastShadow = false })
		K.emitter(puff, { Rate = 5, Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(1, 3), Size = NumberSequence.new(0.9, 0), Color = ColorSequence.new(Color3.fromRGB(255, 236, 140)), LightEmission = 0.8, SpreadAngle = Vector2.new(180, 180) })
	end
end

local function plots()
	local f = K.folder("PlayerPlots")
	for i, at in W.PLOTS do
		local m = Instance.new("Model")
		m.Name = "Plot" .. i
		m:SetAttribute("Index", i)
		local function p(shape, size, cf, color, o)
			return part(m, shape, size, at * cf, color, o)
		end
		local tint = ({ C.pink, C.blue, C.orange, C.purple, C.red, C.cyan, C.yellow, C.lime })[i]
		local h = W.PLOT / 2
		p("box", V3(W.PLOT + 2, 1.2, W.PLOT + 2), CF(0, -0.6, 0), tint)
		p("box", V3(W.PLOT, 1.2, W.PLOT), CF(0, -0.4, 0), Color3.fromRGB(150, 230, 120), { Name = "Base" })
		p("box", V3(12, 0.3, 58), CF(0, 0.15, -12.5), C.path)
		p("box", V3(74, 0.3, 6), CF(0, 0.14, -2), C.path)
		-- fence and gate
		for _, q in { { 0, h, W.PLOT, 0 }, { h, 0, W.PLOT, 90 }, { -h, 0, W.PLOT, 90 }, { 26, -h, 32, 0 }, { -26, -h, 32, 0 } } do
			local cf = CF(q[1], 0, q[2]) * A(0, rad(q[4]), 0)
			p("box", V3(q[3], 0.7, 0.7), cf * CF(0, 3.2, 0), C.white)
			p("box", V3(q[3], 0.7, 0.7), cf * CF(0, 1.4, 0), C.white)
			local n = math.floor(q[3] / 10)
			for k = 0, n do
				local x = -q[3] / 2 + k * q[3] / n
				p("tube", V3(1.4, 4.4, 1.4), cf * CF(x, 2.2, 0), tint)
			end
		end
		for s = -1, 1, 2 do
			p("tube", V3(4, 17, 4), CF(s * 10, 8.5, -h), C.white)
			for k = 0, 2 do
				p("tube", V3(4.2, 2, 4.2), CF(s * 10, 3 + k * 5, -h), tint)
			end
			p("ball", V3(5, 5, 5), CF(s * 10, 18.5, -h), C.yellow, { mat = "Neon" })
			K.tree(m, (at * CF(s * 36, 0.2, 35)).Position, 0.95, C.grass2, false, "fruit")
			K.bed(m, at * CF(s * 25, 0.2, -h + 4), 22, { tint, C.white })
			K.bush(m, (at * CF(s * 38, 0.2, 14)).Position, 1, C.grass2, tint)
			for k, c in { tint, C.white, C.yellow } do
				p("ball", V3(3, 3.6, 3), CF(s * (15 + k * 1.6), 22 + (k % 2) * 3, -h), c, { ghost = true, CastShadow = false })
				p("tube", V3(0.15, 5 + (k % 2) * 3, 0.15), CF(s * (15 + k * 1.6), 18.4 + (k % 2) * 1.5, -h), C.white, { ghost = true, CastShadow = false })
			end
			K.lamp(m, (at * CF(s * 37, 0.2, -36)).Position, C.yellow)
		end
		p("box", V3(28, 7, 1.6), CF(0, 21, -h), tint)
		K.big(m, at * CF(0, 21, -h - 0.5) * A(0, math.pi, 0), 27, 6.4, "FREE PARK", 3.6, C.white, nil, "NameSign")
		-- creature places
		for k, s in W.SPOTS do
			local b = CF(s.X, 0, s.Z)
			p("tube", V3(14, 1, 14), b * CF(0, 0.6, 0), C.white, { Name = "Rim" .. k })
			p("tube", V3(12.4, 1.2, 12.4), b * CF(0, 0.9, 0), tint, { Name = "Pad" .. k })
			local spot = p("box", V3(1, 1, 1), s, C.white, { Transparency = 1, ghost = true, Name = "Spot" .. k })
			spot:SetAttribute("Plot", i)
			spot:SetAttribute("Spot", k)
			spot:AddTag("Spot")
		end
		-- the piggy bank
		local b = W.BANK
		local pig, deep = Color3.fromRGB(255, 160, 196), Color3.fromRGB(240, 116, 164)
		p("tube", V3(11, 0.8, 11), b * CF(0, 0.5, 0), C.yellow)
		p("ball", V3(6.6, 5.8, 7.6), b * CF(0, 4.2, 0), pig)
		p("tube", V3(2.8, 1.4, 2.4), b * CF(0, 4.2, -4) * A(math.pi / 2, 0, 0), deep)
		p("box", V3(2.8, 0.3, 0.6), b * CF(0, 7.1, 0), C.ink)
		for s = -1, 1, 2 do
			p("ball", V3(0.8, 1, 0.5), b * CF(s * 1.5, 5.3, -3.2), C.ink)
			p("ball", V3(1.7, 2, 0.8), b * CF(s * 2, 7, -1.4) * A(0, 0, rad(s * -24)), deep)
			for z = -1, 1, 2 do
				p("tube", V3(1.6, 1.8, 1.6), b * CF(s * 1.7, 1.6, z * 1.9), deep)
			end
		end
		local hot = p("box", V3(1, 1, 1), b * CF(0, 6, 0), C.white, { Transparency = 1, ghost = true, Name = "Bank" })
		hot:SetAttribute("Plot", i)
		hot:AddTag("Bank")
		K.prompt(hot, "Collect", "Piggy bank", "Collect coins", 13).Enabled = false
		m.Parent = f
	end
end

function H.build()
	island()
	lab()
	catwalk()
	plots()
	local f = K.folder("DimensionPortals")
	H.portal(f, W.PORTALS.Meadow, "MEME MEADOWS", Color3.fromRGB(110, 255, 140), "Meadow")
	H.portal(f, W.PORTALS.Candy, "CANDY  -  LEVEL " .. W.WORLDS.Candy.Level, Color3.fromRGB(255, 130, 210), "Candy")
end

return H
