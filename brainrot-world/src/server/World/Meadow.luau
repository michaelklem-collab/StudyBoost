--!nonstrict
-- Meme Meadows, the first dimension: soft hills round a lake of milk and cereal, trees that
-- stare, bouncy mushrooms and three islands in the sky.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local W = require(ReplicatedStorage.Config.WorldConfig)
local K = require(script.Parent.Kit)
local T = require(script.Parent.Trail)
local C, part = K.C, K.part
local V3, CF, A, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local rgb = Color3.fromRGB
local M = {}

function M.build()
	local w = W.WORLDS.Meadow
	local f = K.folder("MemeMeadows")
	local O = w.O
	local function p(shape, size, cf, color, o)
		return part(f, shape, size, CF(O) * cf, color, o)
	end
	local function ground(x: number, z: number): Vector3
		return T.ground(w, x, z)
	end
	T.land(f, w, {
		ground = rgb(132, 224, 98),
		hills = { rgb(118, 214, 92), rgb(150, 232, 104) },
		ridges = { rgb(96, 196, 96), rgb(110, 206, 130), rgb(84, 184, 120) },
		edge = function(at, i)
			if i % 2 == 0 then
				K.tree(f, at, 2.6, ({ C.pink, C.grass2, rgb(80, 200, 160) })[i % 3 + 1], i % 4 == 0)
			else
				K.pine(f, at, 2.7, rgb(70, 184, 130))
			end
		end,
	})
	T.pads(f, w, C.red, C.purple)
	T.race(f, w)
	T.nests(f, w)
	T.pier(f, w, rgb(214, 156, 92), rgb(150, 96, 58))
	T.rainbow(f, CF(O + V3(-10, -14, -252)), 190)
	T.path(f, w, { { 0, 200 }, { 4, 150 }, { -12, 105 }, { 12, 72 } }, { C.cream, C.path, rgb(240, 214, 170) })
	T.path(f, w, { { 12, 72 }, { 80, 62 }, { 120, 40 } }, { C.cream, C.path, rgb(240, 214, 170) })
	-- the waterfall at the far end
	for i = -3, 3 do
		p("box", V3(5.4, 62, 2), CF(i * 5, 29, -249 + math.abs(i) * 0.7) * A(rad(-3), 0, 0), if i % 2 == 0 then rgb(120, 216, 255) else rgb(206, 244, 255), { mat = "Glass", Transparency = 0.12, ghost = true, CastShadow = false, Name = "Fall" })
	end
	p("tube", V3(56, 1.8, 40), CF(0, 0.4, -236), rgb(214, 206, 230))
	p("tube", V3(48, 2, 33), CF(0, 0.5, -236), rgb(96, 206, 255), { mat = "Glass", Transparency = 0.1 })
	for i = 0, 8 do
		local a = math.pi * i / 8
		p("ball", V3(9, 6 + i % 3 * 2, 8), CF(math.cos(a) * 28, 1, -236 + math.sin(a) * 20), rgb(190, 180, 210))
		p("ball", V3(7, 5, 6), CF(math.cos(a) * 17, 1.6, -245 + i % 2 * 2), C.white, { ghost = true, CastShadow = false, Transparency = 0.15 })
	end
	local mist = p("box", V3(34, 1, 4), CF(0, 4, -243), C.white, { Transparency = 1, ghost = true, CastShadow = false })
	K.emitter(mist, { Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 14, Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(3, 6), Size = NumberSequence.new(5, 11), Transparency = NumberSequence.new(0.65, 1), Color = ColorSequence.new(C.white), LightEmission = 0.4 })

	-- the cereal lake
	local px, pz, pr = w.POND[1], w.POND[2], w.POND[3]
	p("tube", V3(pr * 2 + 7, 1.6, pr * 2 + 7), CF(px, 0.4, pz), rgb(90, 170, 255), { Name = "Bowl" })
	p("tube", V3(pr * 2, 1.7, pr * 2), CF(px, 0.4, pz), rgb(255, 252, 244), { Name = "Milk" })
	for i = 1, 26 do
		local r, a = pr * 0.88 * math.sqrt((i * 0.754877) % 1), i * 2.4
		local at = CF(px + math.cos(a) * r, 1.6, pz + math.sin(a) * r) * A(rad((i * 37) % 24 - 12), 0, rad((i * 53) % 24 - 12))
		p("tube", V3(6.4, 1.8, 6.4), at, ({ C.pink, C.yellow, C.orange, C.lime, C.cyan, C.purple })[i % 6 + 1])
		p("tube", V3(2.6, 1.86, 2.6), at, rgb(255, 252, 244), { CanCollide = false })
	end
	p("ball", V3(18, 5, 13), CF(px - 30, 4, pz - 22) * A(0, rad(35), rad(-20)), C.steel, { mat = "Metal" })
	p("box", V3(60, 1.6, 3), CF(px - 62, 17, pz - 44.5) * A(0, rad(-35), 0) * A(0, 0, rad(-22)), C.steel, { mat = "Metal" })

	for i, q in w.ISLANDS do
		p("tube", V3(q[4] * 2, 3, q[4] * 2), CF(q[1], q[2] - 1.5, q[3]), ({ C.pink, C.cyan, C.yellow })[i], { Name = "Island" })
		p("tube", V3(q[4] * 2 - 3, 0.2, q[4] * 2 - 3), CF(q[1], q[2], q[3]), rgb(146, 230, 104))
		for k = 1, 5 do
			local d = q[4] * 2 * (1 - k * 0.17)
			p("tube", V3(d, 4.4, d), CF(q[1] + k % 2, q[2] - 2 - k * 4, q[3] + k % 3), if k % 2 == 0 then rgb(196, 140, 96) else rgb(174, 118, 80), { ghost = true })
		end
		K.flower(f, CF(O + V3(q[1] - q[4] * 0.55, q[2], q[3])) * A(0, rad(40), 0), 1, ({ C.white, C.pink, C.purple })[i])
		K.tree(f, O + V3(q[1] + q[4] * 0.3, q[2], q[3] - q[4] * 0.6), 1.1, ({ rgb(80, 200, 160), C.grass2, C.pink })[i])
		K.cloud(f, O + V3(q[1] + 4, q[2] - 24, q[3]), 2.4)
	end

	-- silly things, each in its own place
	-- a pencil somebody dropped
	local g = CF(ground(-60, 130)) * A(0, rad(30), rad(-68))
	part(f, "tube", V3(9, 44, 9), g * CF(0, 24, 0), C.yellow)
	part(f, "tube", V3(9.3, 4, 9.3), g * CF(0, 47, 0), C.steel)
	part(f, "tube", V3(9, 6, 9), g * CF(0, 52, 0), C.pink)
	for k = 0, 3 do
		part(f, "tube", V3(9 - k * 2.2, 3, 9 - k * 2.2), g * CF(0, 0.6 - k * 3, 0), if k == 3 then C.ink else rgb(255, 224, 170))
	end
	-- a sandwich as big as a house
	g = CF(ground(-175, 20)) * A(0, rad(70), 0)
	for k, q in { { 26, 5, rgb(236, 186, 110) }, { 28, 1.4, C.lime }, { 25, 2, C.red }, { 27, 1.6, C.yellow }, { 25, 2.6, C.pink }, { 26, 5, rgb(236, 186, 110) } } do
		part(f, "box", V3(q[1], q[2], q[1]), g * CF(0, ({ 2.5, 5.6, 7.2, 9, 11, 14.6 })[k], 0) * A(0, rad(k * 5), 0), q[3])
	end
	part(f, "tube", V3(1, 16, 1), g * CF(0, 24, 0), C.wood)
	part(f, "ball", V3(5, 5, 5), g * CF(0, 32, 0), C.grass2)
	-- a rubber duck on the big hill
	local hx, hz = w.PROPS.duck[1], w.PROPS.duck[2]
	g = CF(ground(hx, hz)) * A(0, rad(-60), 0)
	part(f, "ball", V3(26, 17, 30), g * CF(0, 7, 0), C.yellow)
	part(f, "ball", V3(16, 16, 16), g * CF(0, 21, -8), C.yellow)
	part(f, "ball", V3(9, 3, 8), g * CF(0, 20, -17), C.orange)
	part(f, "ball", V3(8, 10, 9), g * CF(0, 12, 14) * A(rad(40), 0, 0), C.yellow)
	for s = -1, 1, 2 do
		part(f, "ball", V3(3, 4, 2), g * CF(s * 4, 24, -14.6), C.ink)
		part(f, "ball", V3(1, 1.3, 0.8), g * CF(s * 4 + 0.6, 25, -15.6), C.white)
		part(f, "ball", V3(5, 9, 18), g * CF(s * 12.4, 9, 2), rgb(255, 196, 40))
	end
	-- rocks that think they are cool
	for i, q in { { 100, 175, 1 }, { -200, -60, 1.3 }, { 205, -30, 1.1 }, { 40, -175, 1.2 } } do
		g = CF(ground(q[1], q[2])) * CFrame.lookAt(Vector3.zero, V3(-q[1], 0, -q[2] + 60)).Rotation
		local s = q[3]
		part(f, "ball", V3(17, 13, 14) * s, g * CF(0, 4 * s, 0), rgb(176, 168, 196))
		for x = -1, 1, 2 do
			part(f, "box", V3(5, 3, 1) * s, g * CF(x * 3 * s, 6 * s, -6.6 * s), C.ink)
		end
		part(f, "box", V3(12, 0.9, 0.9) * s, g * CF(0, 7.3 * s, -6.6 * s), C.ink)
		part(f, "ball", V3(4, 1.4, 1) * s, g * CF(s, 2.4 * s, -6.8 * s), rgb(120, 50, 70))
		_ = i
	end

	-- trees, flowers and small mushrooms wherever there is room
	T.scatter(w, 170, 6, 0.9, function(at, n, i)
		local k = n % 10
		if k < 3 then
			K.tree(f, at, 1.1 + (i % 7) * 0.12, ({ rgb(86, 196, 92), rgb(255, 156, 206), rgb(76, 200, 164), rgb(255, 196, 80) })[i % 4 + 1], n % 10 == 0, if i % 4 == 0 then "fruit" else nil)
		elseif k == 3 then
			K.pine(f, at, 1.1 + i % 4 * 0.14, rgb(70, 190, 130))
		elseif k < 7 then
			K.flower(f, CFrame.lookAt(at, V3(O.X, at.Y, O.Z + 260)) * A(0, math.pi + rad((i * 47) % 100 - 50), 0), 0.6 + (i % 5) * 0.1, ({ C.pink, C.white, C.purple, C.orange, C.cyan })[i % 5 + 1])
		elseif k < 9 then
			K.mushroom(f, at, 4.5 + i % 4, ({ C.pink, C.blue, C.orange })[i % 3 + 1])
		else
			K.bush(f, at, 1.5, C.grass2, C.pink)
		end
	end)
	T.scatter(w, 90, 3, 2.6, function(at, _, i)
		K.bush(f, at, 0.7 + i % 3 * 0.2, ({ rgb(120, 214, 92), rgb(90, 196, 120) })[i % 2 + 1], ({ C.white, C.yellow, C.pink })[i % 3 + 1])
	end)
end

return M
