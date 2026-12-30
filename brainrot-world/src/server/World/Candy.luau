--!nonstrict
-- Candy Catastrophe, the second dimension: frosting hills round a chocolate lake, lollipop woods,
-- a gingerbread house, and a cake nobody could finish.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local W = require(ReplicatedStorage.Config.WorldConfig)
local K = require(script.Parent.Kit)
local T = require(script.Parent.Trail)
local C, part = K.C, K.part
local V3, CF, A, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local rgb = Color3.fromRGB
local CHOC, DARK, MINT, ROSE, CREAM, DOUGH = rgb(124, 72, 48), rgb(88, 50, 38), rgb(150, 240, 206), rgb(255, 156, 204), rgb(255, 244, 226), rgb(222, 156, 92)
local SWEET = { C.pink, C.yellow, C.cyan, C.lime, C.purple, C.orange }
local M = {}

local function lolly(f, at: Vector3, s: number, a: Color3, b: Color3, turn: number)
	local cf = CF(at) * A(0, turn, 0)
	part(f, "tube", V3(0.9, 13, 0.9) * s, cf * CF(0, 6 * s, 0), C.white)
	local top = cf * CF(0, 15 * s, 0) * A(math.pi / 2, 0, 0)
	for i = 0, 4 do
		part(f, "tube", V3(9 - i * 1.9, 1.6 + i * 0.14, 9 - i * 1.9) * s, top * CF((i % 2) * 0.3 * s, 0, (i % 3) * 0.2 * s), if i % 2 == 0 then a else b, { CanCollide = false, CastShadow = i == 0 })
	end
	part(f, "ball", V3(1.6, 0.5, 2.4) * s, top * CF(-2.4 * s, -0.95 * s, -2.2 * s), C.white, { Transparency = 0.35, ghost = true, CastShadow = false })
end
local function cane(f, at: Vector3, s: number, turn: number, c: Color3)
	local cf = CF(at) * A(0, turn, 0)
	for i = 0, 7 do
		part(f, "tube", V3(2, 1.9, 2) * s, cf * CF(0, (0.9 + i * 1.8) * s, 0), if i % 2 == 0 then c else C.white, { CanCollide = i < 5 })
	end
	for i = 0, 6 do
		local a = i / 6 * math.pi * 1.1
		part(f, "ball", V3(2.2, 2.2, 2.2) * s, cf * CF((3 - math.cos(a) * 3) * s, (14.6 + math.sin(a) * 3) * s, 0), if i % 2 == 0 then c else C.white, { ghost = true, CastShadow = i % 2 == 0 })
	end
end
local function gumdrop(f, at: Vector3, s: number, c: Color3)
	part(f, "tube", V3(5, 2.4, 5) * s, CF(at + V3(0, 1, 0) * s), c)
	part(f, "ball", V3(5, 5.4, 5) * s, CF(at + V3(0, 2.2, 0) * s), c)
	for i = 0, 5 do
		part(f, "ball", V3(0.5, 0.5, 0.5) * s, CF(at + V3(math.cos(i * 1.9) * 2, 2 + i * 0.45, math.sin(i * 1.9) * 2) * s), C.white, { ghost = true, CastShadow = false })
	end
	part(f, "ball", V3(1.4, 0.8, 1) * s, CF(at + V3(-1, 4.3, 0.8) * s), C.white, { Transparency = 0.4, ghost = true, CastShadow = false })
end

local function house(f, g: CFrame) -- gingerbread
	local function p(shape, size, cf, color, o)
		return part(f, shape, size, g * cf, color, o)
	end
	p("box", V3(34, 1.4, 30), CF(0, 0.3, 0), CREAM)
	p("box", V3(28, 17, 24), CF(0, 9, 0), DOUGH)
	for s = -1, 1, 2 do -- the roof, thick with icing
		p("box", V3(20, 2.4, 29), CF(s * 8.6, 22, 0) * A(0, 0, rad(-s * 40)), rgb(186, 110, 66))
		p("box", V3(20.6, 1.4, 30), CF(s * 8.9, 23.4, 0) * A(0, 0, rad(-s * 40)), C.white)
		for k = 0, 7 do
			p("ball", V3(3.8, 2.8, 3.8), CF(s * 16.6, 16.2, -13.4 + k * 3.85), C.white, { ghost = true })
		end
		for k = 0, 11 do -- sweets on the roof
			p("ball", V3(2, 2, 2), CF(s * (3 + k % 3 * 5), 28.4 - k % 3 * 4.2, -10.5 + k // 3 * 7), SWEET[k % 6 + 1], { ghost = true, CastShadow = false })
		end
		p("wedge", V3(23.9, 10, 14), CF(s * 7, 22, 0) * A(0, rad(s * 90), 0) * CF(0, 0, 0), DOUGH)
		p("tube", V3(5, 1, 5), CF(s * 8.4, 11, 12.2) * A(rad(90), 0, 0), C.white)
		p("tube", V3(4, 1.2, 4), CF(s * 8.4, 11, 12.2) * A(rad(90), 0, 0), rgb(255, 232, 130), { mat = "Neon" })
		p("box", V3(4.4, 0.5, 1.4), CF(s * 8.4, 11, 12.2), C.white)
		p("box", V3(0.5, 4.4, 1.4), CF(s * 8.4, 11, 12.2), C.white)
		cane(f, (g * CF(s * 13.5, 0.6, 14.5)).Position, 1, rad(if s > 0 then 180 else 0), C.red)
		for k = 0, 4 do
			p("tube", V3(1.4, 1.2, 1.4), CF(s * 14.2, 2.4 + k * 3, 12), C.white, { ghost = true, CastShadow = false })
		end
	end
	p("box", V3(7, 11, 1.2), CF(0, 6, 12.2), CHOC)
	p("tube", V3(7, 1.2, 7), CF(0, 11.5, 12.2) * A(rad(90), 0, 0), CHOC)
	p("ball", V3(1.2, 1.2, 1.2), CF(2.3, 6, 13), C.yellow, { ghost = true })
	p("ball", V3(3.6, 3.4, 1.6), CF(0, 24, 12.4), C.red, { ghost = true })
	p("tube", V3(5, 10, 5), CF(9, 30, -5), CHOC)
	p("tube", V3(6, 1.6, 6), CF(9, 35, -5), C.white)
	for i, q in { { 0, 39, 4 }, { 1.6, 43, 5 }, { 0.4, 48, 6.4 } } do
		p("ball", V3(q[3], q[3], q[3]), CF(9 + q[1], q[2], -5), rgb(255, 214, 236), { ghost = true, CastShadow = false })
		_ = i
	end
end

local function cake(f, at: Vector3)
	for i, q in { { 58, 17, ROSE }, { 42, 15, CREAM }, { 26, 13, MINT } } do
		local y = ({ 0, 17, 32 })[i]
		part(f, "tube", V3(q[1], q[2], q[1]), CF(at + V3(0, y + q[2] / 2, 0)), q[3])
		part(f, "tube", V3(q[1] + 1.4, 3, q[1] + 1.4), CF(at + V3(0, y + q[2] - 0.8, 0)), C.white)
		local n = 26 - i * 5
		for k = 1, n do
			local a = k / n * 2 * math.pi
			local r = q[1] / 2
			part(f, "ball", V3(4.6, 5 + (k * 5) % 4 * 2, 3), CF(at + V3(math.cos(a) * r, y + q[2] - 3, math.sin(a) * r)) * A(0, -a + math.pi / 2, 0), C.white, { ghost = true, CastShadow = false })
			if k % 2 == 0 then
				part(f, "ball", V3(2.6, 2.6, 2.6), CF(at + V3(math.cos(a) * (r + 0.4), y + 2.4, math.sin(a) * (r + 0.4))), SWEET[k % 6 + 1], { ghost = true, CastShadow = false })
			end
		end
	end
	for i = 0, 6 do
		local a = i / 7 * 2 * math.pi
		local p = at + V3(math.cos(a) * 9, 45, math.sin(a) * 9)
		part(f, "tube", V3(1.6, 9, 1.6), CF(p + V3(0, 4.5, 0)), SWEET[i % 6 + 1])
		local fl = part(f, "ball", V3(2, 3.4, 2), CF(p + V3(0, 10.8, 0)), rgb(255, 206, 90), { mat = "Neon", ghost = true, CastShadow = false })
		if i % 3 == 0 then
			K.glow(fl, rgb(255, 200, 110), 50, 2)
		end
	end
	part(f, "ball", V3(9, 9, 9), CF(at + V3(0, 49, 0)), C.red)
	part(f, "tube", V3(0.8, 7, 0.8), CF(at + V3(1, 56, 0)) * A(0, 0, -0.3), rgb(90, 170, 80))
end

function M.build()
	local w = W.WORLDS.Candy
	local f = K.folder("CandyCatastrophe")
	local O = w.O
	T.land(f, w, {
		ground = rgb(255, 190, 220),
		hills = { rgb(255, 172, 210), rgb(255, 214, 232) },
		ridges = { rgb(196, 236, 255), rgb(255, 226, 170), rgb(214, 190, 255) },
		edge = function(at, i)
			if i % 2 == 0 then
				lolly(f, at, 3, SWEET[i % 6 + 1], C.white, i)
			else
				K.pine(f, at, 2.6, SWEET[(i + 2) % 6 + 1])
			end
		end,
	})
	T.pads(f, w, C.red, C.blue)
	T.race(f, w)
	T.nests(f, w)
	T.pier(f, w, rgb(255, 214, 150), C.red)
	T.rainbow(f, CF(O + V3(10, -14, -250)), 190)
	T.path(f, w, { { 0, 200 }, { -6, 150 }, { 14, 100 }, { 24, 60 } }, { rgb(240, 196, 130), rgb(255, 232, 190), rgb(214, 156, 92) })
	T.path(f, w, { { 24, 60 }, { 70, 40 }, { 100, 26 } }, { rgb(240, 196, 130), rgb(255, 232, 190) })

	-- the chocolate lake with a wafer bridge and marshmallows
	local px, pz, pr = w.POND[1], w.POND[2], w.POND[3]
	part(f, "tube", V3(pr * 2 + 8, 1.7, pr * 2 + 8), CF(O + V3(px, 0.4, pz)), C.white, { Name = "Rim" })
	part(f, "tube", V3(pr * 2, 1.8, pr * 2), CF(O + V3(px, 0.4, pz)), CHOC, { Name = "Chocolate" })
	for i, q in { { 74, rgb(140, 84, 56) }, { 54, rgb(154, 94, 62) }, { 30, rgb(170, 106, 70) } } do
		part(f, "tube", V3(q[1], 1.8 + i * 0.05, q[1] * 0.96), CF(O + V3(px + i * 2, 0.4, pz - i)), q[2], { CanCollide = false, CastShadow = false })
	end
	for i = 1, 16 do
		local r, a = pr * (0.45 + 0.48 * ((i * 0.618) % 1)), i * 2.4
		local x, z = px + math.cos(a) * r, pz + math.sin(a) * r
		if math.abs(z - pz) > 9 then
			local at = CF(O + V3(x, 2, z)) * A(rad((i * 37) % 30 - 15), i, rad((i * 53) % 30 - 15))
			part(f, "tube", V3(6, 4.4, 6), at, if i % 3 == 0 then rgb(255, 206, 226) else C.white)
			if i % 2 == 0 then
				for s = -1, 1, 2 do
					part(f, "ball", V3(0.7, 1, 0.4), at * CF(s * 1.1, 0.5, 2.9), C.ink, { ghost = true, CastShadow = false })
				end
				part(f, "ball", V3(0.9, 0.5, 0.4), at * CF(0, -0.6, 2.95), rgb(120, 40, 60), { ghost = true, CastShadow = false })
			end
		end
	end
	local n = 15
	for i = 0, n do
		local k = i / n
		local x = px - pr - 6 + k * (pr * 2 + 12)
		local y = 1.4 + math.sin(k * math.pi) * 11
		local tilt = math.cos(k * math.pi) * math.pi * 11 / (pr * 2 + 12)
		part(f, "box", V3(7.6, 1.3, 12), CF(O + V3(x, y, pz)) * A(0, 0, tilt), if i % 2 == 0 then rgb(238, 190, 120) else DOUGH)
		if i % 3 == 0 then
			for s = -1, 1, 2 do
				part(f, "tube", V3(1.4, 5, 1.4), CF(O + V3(x, y + 2.8, pz + s * 5.6)), C.white, { CanCollide = false })
				part(f, "ball", V3(2.4, 2.4, 2.4), CF(O + V3(x, y + 5.8, pz + s * 5.6)), SWEET[i % 6 + 1], { ghost = true })
			end
		end
	end

	house(f, CF(T.ground(w, 130, 20)) * A(0, rad(-56), 0))
	cake(f, T.ground(w, -150, -165) - V3(0, 2, 0))
	-- an ice cream somebody dropped
	local g = CF(T.ground(w, 60, 128)) * A(rad(-24), rad(40), rad(18))
	for i = 0, 5 do
		part(f, "tube", V3(4 + i * 3.4, 5, 4 + i * 3.4), g * CF(0, 34 - i * 4.8, 0), if i % 2 == 0 then rgb(240, 190, 120) else rgb(222, 160, 92))
	end
	part(f, "ball", V3(27, 20, 27), g * CF(0, 6, 0), ROSE)
	for i = 0, 9 do
		local a = i / 10 * 2 * math.pi
		part(f, "ball", V3(8, 5, 8), CF(T.ground(w, 60, 128) + V3(math.cos(a) * 13, 1, math.sin(a) * 13)), rgb(255, 178, 216), { CastShadow = false })
	end
	-- a donut to run through
	g = CF(T.ground(w, -70, 90)) * A(0, rad(28), 0) * CF(0, 13, 0)
	for i = 0, 17 do
		local a = i / 18 * 2 * math.pi
		part(f, "ball", V3(12, 12, 12), g * CF(math.cos(a) * 14, math.sin(a) * 14, -0.8), DOUGH)
		part(f, "ball", V3(11, 11, 11), g * CF(math.cos(a) * 14, math.sin(a) * 14, 1.6), C.pink, { ghost = true })
		part(f, "tube", V3(0.9, 3, 0.9), g * CF(math.cos(a) * (12 + i % 3 * 2), math.sin(a) * (12 + i % 3 * 2), 6.9) * A(0, 0, i * 1.3), SWEET[i % 6 + 1], { ghost = true, CastShadow = false })
	end
	-- the teapot on the hill, pouring sprinkles
	g = CF(T.ground(w, 160, -130)) * A(0, rad(150), 0)
	part(f, "ball", V3(30, 25, 30), g * CF(0, 11, 0), rgb(150, 206, 255))
	part(f, "tube", V3(20, 3, 20), g * CF(0, 1, 0), C.white)
	part(f, "ball", V3(18, 8, 18), g * CF(0, 22, 0), C.white)
	part(f, "ball", V3(5, 5, 5), g * CF(0, 27.4, 0), C.pink)
	for i = 0, 4 do
		part(f, "ball", V3(7 - i * 0.6, 7 - i * 0.6, 7 - i * 0.6), g * CF(0, 10 + i * 2.8, 15 + i * 2.6), rgb(150, 206, 255))
	end
	for i = 0, 7 do
		local a = i / 7 * math.pi
		part(f, "ball", V3(3.6, 3.6, 3.6), g * CF(0, 12 + math.cos(a) * 7, -13 - math.sin(a) * 9), C.white)
	end
	for s = -1, 1, 2 do
		part(f, "ball", V3(3.4, 4.4, 1.6), g * CF(s * 5, 14, 13.4), C.ink)
		part(f, "ball", V3(1.2, 1.5, 0.8), g * CF(s * 5 + 0.7, 15, 14.1), C.white)
		part(f, "ball", V3(3.4, 2, 1), g * CF(s * 8.8, 10.6, 12.2), C.pink)
	end
	part(f, "ball", V3(4.6, 2, 1), g * CF(0, 9.4, 14.8), rgb(120, 40, 60))

	-- cookie islands in cotton candy clouds
	for i, q in w.ISLANDS do
		local at = O + V3(q[1], q[2], q[3])
		part(f, "tube", V3(q[4] * 2, 4, q[4] * 2), CF(at - V3(0, 2, 0)), DOUGH, { Name = "Island" })
		part(f, "tube", V3(q[4] * 2 - 3, 0.3, q[4] * 2 - 3), CF(at), rgb(240, 186, 116))
		for k = 1, 12 do
			local a, r = k * 2.4, q[4] * 0.85 * math.sqrt(k / 12)
			part(f, "ball", V3(3.2, 1.4, 3), CF(at + V3(math.cos(a) * r, 0.1, math.sin(a) * r)), DARK, { ghost = true, CastShadow = false })
		end
		for k = 0, 6 do
			local a = k * 0.9
			part(f, "ball", V3(20, 12, 20), CF(at + V3(math.cos(a) * 13, -9 - k % 3 * 2, math.sin(a) * 13)), ({ rgb(255, 196, 226), rgb(200, 226, 255), rgb(236, 206, 255) })[k % 3 + 1], { ghost = true, CastShadow = k % 3 == 0 })
		end
		lolly(f, at + V3(-q[4] * 0.55, 0, -4), 1, SWEET[i], C.white, 0.5)
		gumdrop(f, at + V3(q[4] * 0.35, 0, -q[4] * 0.55), 1.3, SWEET[i + 2])
	end

	-- woods of sweets, and sprinkles all over the hills
	T.scatter(w, 170, 6, 0.9, function(at, k, i)
		local kind = k % 6
		if kind == 0 then
			lolly(f, at, 1 + i % 5 * 0.14, SWEET[i % 6 + 1], C.white, i)
		elseif kind == 1 or kind == 4 then
			K.tree(f, at, 1.05 + i % 6 * 0.1, ({ rgb(255, 160, 214), rgb(160, 210, 255), rgb(214, 170, 255), rgb(170, 244, 214) })[i % 4 + 1], k % 12 == 4, "candy")
		elseif kind == 2 then
			gumdrop(f, at, 0.8 + i % 4 * 0.25, SWEET[(i + 1) % 6 + 1])
		elseif kind == 3 then
			cane(f, at, 0.75 + i % 3 * 0.15, i, if i % 2 == 0 then C.red else rgb(60, 200, 140))
		else
			K.flower(f, CFrame.lookAt(at, V3(O.X, at.Y, O.Z + 260)) * A(0, math.pi + rad((i * 47) % 100 - 50), 0), 0.7, SWEET[i % 6 + 1])
		end
	end)
	T.scatter(w, 260, 0, 2.2, function(at, k, i)
		part(f, "tube", V3(0.9, 3, 0.9), CF(at + V3(0, 0.25, 0)) * A(rad(90), 0, i * 1.7), SWEET[k % 6 + 1], { ghost = true, CastShadow = false, Name = "Sprinkle" })
	end)
end

return M
