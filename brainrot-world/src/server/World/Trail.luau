--!nonstrict
-- What every dimension has: ground, hills, valley walls, bouncy pads with their islands, the way
-- home, a path, and the race.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local W = require(ReplicatedStorage.Config.WorldConfig)
local K = require(script.Parent.Kit)
local Hub = require(script.Parent.Hub)
local C, part = K.C, K.part
local V3, CF, A, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local rgb = Color3.fromRGB
local T = {}

function T.ground(w, x: number, z: number): Vector3
	return V3(w.O.X + x, W.height(w.O.X + x, w.O.Z + z), w.O.Z + z)
end
-- look: ground, hills {a, b}, ridges {a, b, c}, edge(at, i)
function T.land(f: Instance, w, look)
	local O = w.O
	part(f, "tube", V3(1400, 8, 1400), CF(O + V3(0, -3.5, 0)), look.ground, { Name = "Ground" })
	for i, q in w.HILLS do
		part(f, "ball", V3(q[3], q[3], q[3]) * 2, CF(O + V3(q[1], q[4] - q[3], q[2])), look.hills[i % 2 + 1], { Name = "Hill" })
	end
	for i = 1, 16 do
		local a = i / 16 * 2 * math.pi
		local r, h = 120 + i % 3 * 14, 58 + (i * 5) % 4 * 10
		local d = 262 + math.sqrt(r * r - (r - h) ^ 2)
		part(f, "ball", V3(r, r, r) * 2, CF(O + V3(math.sin(a) * d, h - r, math.cos(a) * d)), look.ridges[i % 3 + 1], { Name = "Ridge" })
		look.edge(O + V3(math.sin(a) * d * 0.93, h - 4 - (1 - 0.93) * d * 0.25, math.cos(a) * d * 0.93), i)
	end
	for i = 1, 32 do
		local a = i / 32 * 2 * math.pi
		part(f, "box", V3(54, 220, 2), CF(O + V3(math.sin(a) * 254, 100, math.cos(a) * 254)) * A(0, a, 0), C.white, { Transparency = 1, CanQuery = false, CastShadow = false, Name = "Fence" })
	end
	for i, q in { { 120, 60, 130, 3 }, { 200, 130, 150, 3.4 }, { 150, 220, 140, 2.8 }, { 230, 310, 160, 3.6 }, { 420, 10, 190, 5 }, { 460, 250, 200, 5.4 } } do
		K.cloud(f, O + V3(math.sin(rad(q[2])) * q[1], q[3], math.cos(rad(q[2])) * q[1]), q[4])
		_ = i
	end
	Hub.portal(f, w.RETURN * A(0, math.pi, 0), "BACK HOME", Color3.fromRGB(120, 200, 255), "Hub")
end
function T.pads(f: Instance, w, first: Color3, other: Color3)
	for i, q in w.BOUNCERS do
		local cap = K.mushroom(f, T.ground(w, q[1], q[2]), q[3], if i <= #w.ISLANDS then first else other, "Bouncer")
		cap:AddTag("Bouncer")
	end
end
-- a rainbow over the whole valley
function T.rainbow(f: Instance, at: CFrame, r: number)
	local colors = { C.red, C.orange, C.yellow, C.lime, C.cyan, C.purple }
	for k, c in colors do
		local rr = r - k * 7
		local n = 22
		for i = 0, n do
			local a = math.pi * i / n - math.pi / 2
			part(f, "box", V3(math.pi * rr / n * 1.08, 7, 2), at * A(0, 0, a) * CF(0, rr, 0), c, { mat = "Neon", Transparency = 0.62, ghost = true, CastShadow = false, Name = "Rainbow" })
		end
	end
end
-- stepping stones from one point to the next, following the ground
function T.path(f: Instance, w, points, colors)
	local n = 0
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local long = math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)
		for s = 0, long, 9 do
			n += 1
			local k = s / long
			local x = a[1] + (b[1] - a[1]) * k + math.sin(n * 1.7) * 1.8
			local z = a[2] + (b[2] - a[2]) * k + math.cos(n * 2.3) * 1.8
			local p, e = T.ground(w, x, z), 2
			local px, pz = T.ground(w, x + e, z), T.ground(w, x, z + e)
			local up = (pz - p):Cross(px - p).Unit
			local side = up:Cross(V3(0, 0, 1)).Unit
			part(f, "tube", V3(6.4 + n % 3, 0.7, 6.4 + n % 3), CFrame.fromMatrix(p + up * 0.1, side, up), colors[n % #colors + 1], { CanCollide = false, CastShadow = false, Name = "Stone" })
		end
	end
end
-- the start of the race: an arch with a chequered board, the prompt and the list of best times
function T.race(f: Instance, w)
	local g = w.RACE.gates
	local at, to = g[1], g[2]
	local cf = CFrame.lookAt(at, V3(to.X, at.Y, to.Z)) * A(0, math.pi, 0)
	part(f, "tube", V3(26, 0.6, 26), cf * CF(0, 0.2, 0), C.white, { CanCollide = false })
	part(f, "tube", V3(22, 0.7, 22), cf * CF(0, 0.2, 0), C.purple, { CanCollide = false })
	for s = -1, 1, 2 do
		for k = 0, 4 do
			part(f, "tube", V3(3, 3.4, 3), cf * CF(s * 12, 1.7 + k * 3.4, 0), if k % 2 == 0 then C.white else C.red)
		end
		part(f, "ball", V3(4.6, 4.6, 4.6), cf * CF(s * 12, 19, 0), C.yellow, { mat = "Neon" })
	end
	part(f, "box", V3(24, 6, 1.4), cf * CF(0, 16, 0), C.ink)
	for i = 0, 23 do
		part(f, "box", V3(2, 1.2, 1.6), cf * CF(-11 + i % 12 * 2, 19.4 + i // 12 * 1.2, 0), if (i + i // 12) % 2 == 0 then C.white else C.ink, { CastShadow = false })
	end
	K.big(f, cf * CF(0, 16, 0.4), 24, 6, "RACE", 4.4, C.yellow)
	local hot = part(f, "box", V3(1, 1, 1), cf * CF(0, 4, 0), C.white, { Transparency = 1, ghost = true, Name = "RaceStart" })
	hot:SetAttribute("World", w.Id)
	K.prompt(hot, "Race", "Race", "Start racing", 13)
	local spot = (cf * CF(if w.Id == "Candy" then -22 else 22, 0, 5)).Position
	local home = w.SPAWN.Position
	local b = CFrame.lookAt(spot, V3(home.X, spot.Y, home.Z)) * A(0, math.pi, 0)
	part(f, "box", V3(14, 11, 1), b * CF(0, 7.5, 0), C.dark)
	part(f, "box", V3(15, 12, 0.8), b * CF(0, 7.5, -0.3), C.yellow)
	K.big(f, b * CF(0, 11.4, 0.2), 14, 3, "BEST TIMES", 1.7, C.yellow)
	local list = K.big(f, b * CF(0, 6.4, 0.2), 13, 7, "Nobody yet.\nBe the first!", 1.15, C.white, nil, "Best" .. w.Id)
	list.SurfaceGui.TextLabel.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
end
-- nests: a bowl of twigs on a stump. The egg in it is drawn by each player's own screen
function T.nests(f: Instance, w)
	for i, n in W.NESTS do
		if n.world ~= w.Id then
			continue
		end
		local candy = w.Id == "Candy"
		local a, b = if candy then rgb(120, 70, 50) else rgb(176, 116, 66), if candy then rgb(255, 150, 196) else rgb(222, 170, 100)
		local at = CF(n.at)
		part(f, "tube", V3(11, 1.4, 11), at * CF(0, 0.3, 0), if candy then C.white else rgb(108, 200, 92), { CanCollide = false })
		part(f, "tube", V3(7, 1.6, 7), at * CF(0, 1, 0), a, { Name = "Nest" })
		for k = 0, 17 do
			local r = k * 20
			part(f, "tube", V3(0.8, 4.6, 0.8), at * A(0, rad(r), 0) * CF(0, 2.1 + k % 3 * 0.5, 3.4 - k % 2 * 0.4) * A(0, 0, rad(82 + k % 3 * 9)), if k % 2 == 0 then a else b, { ghost = true })
		end
		for k = 0, 2 do
			K.flower(f, at * A(0, rad(k * 120 + 40), 0) * CF(0, 0, 5.6) * A(0, rad(180), 0), 0.45, ({ C.pink, C.white, C.yellow })[k + 1])
		end
		local hot = part(f, "box", V3(1, 1, 1), at * CF(0, 3, 0), C.white, { Transparency = 1, ghost = true, CastShadow = false, Name = "NestEgg" })
		hot:SetAttribute("Nest", i)
		hot:AddTag("Nest")
		K.prompt(hot, "Nest", if candy then "Candy Egg" else "Meadow Egg", "Take the egg", 11, 0.4).Enabled = false
	end
end
-- a pier to fish from
function T.pier(f: Instance, w, plank: Color3, post: Color3)
	local q = w.PIER
	local at = CF(w.O + V3(q.x, 0, q.z))
	for i = 0, 11 do
		part(f, "box", V3(8 + i % 2 * 0.6, 0.7, 1.9), at * CF(0, 2.4, 1 + i * 2) * A(0, rad((i * 37) % 7 - 3), 0), if i % 2 == 0 then plank else plank:Lerp(C.white, 0.18), { Name = "Plank" })
	end
	part(f, "box", V3(8, 0.7, 6), at * CF(0, 1.4, 26.6) * A(rad(22), 0, 0), plank, { Name = "Plank" })
	for s = -1, 1, 2 do
		for z = 1, 23, 11 do
			part(f, "tube", V3(1.3, 6, 1.3), at * CF(s * 4.6, 2.4, z), post)
			part(f, "ball", V3(1.9, 1.9, 1.9), at * CF(s * 4.6, 5.8, z), C.white, { ghost = true })
		end
		part(f, "box", V3(0.5, 0.5, 22), at * CF(s * 4.6, 4.4, 12), post, { ghost = true })
	end
	-- a bucket and a sign with a fish
	part(f, "tube", V3(2, 2, 2), at * CF(2.9, 3.8, 5), C.steel)
	part(f, "ball", V3(0.8, 1.7, 1.3), at * CF(2.9, 5.2, 5) * A(0, 0, 0.3), C.cyan, { ghost = true })
	local b = at * CF(7.6, 0, 24)
	part(f, "tube", V3(1, 9, 1), b * CF(0, 4.5, 0), post)
	part(f, "box", V3(11, 4.4, 0.9), b * CF(0, 9, 0), C.ink)
	part(f, "box", V3(12, 5.4, 0.6), b * CF(0, 9, -0.3), C.cyan)
	K.big(f, b * CF(0, 9, 0.55), 11, 4.4, "FISHING", 2.3, C.white)
	local hot = part(f, "box", V3(1, 1, 1), at * CF(0, 5, 2.5), C.white, { Transparency = 1, ghost = true, CastShadow = false, Name = "PierEnd" })
	hot:SetAttribute("World", w.Id)
	hot:AddTag("Pier")
	K.prompt(hot, "Fish", "Lake", "Go fishing", 11)
end
-- calls put(position, n) on every free spot of an even spread
function T.scatter(w, count: number, room: number, seed: number, put)
	local n = 0
	for i = 1, count do
		local r, a = 240 * math.sqrt((i * 0.569840 + seed * 0.13) % 1), i * 2.399963 + seed
		local x, z = math.cos(a) * r, math.sin(a) * r
		local free = W.clear(w, x, z, room)
		for _, h in W.WILD do
			if (V3(w.O.X + x, 0, w.O.Z + z) - V3(h.X, 0, h.Z)).Magnitude < 13 then
				free = false
			end
		end
		for _, o in W.ORBS do
			if o.at.Y < 40 and (V3(w.O.X + x, 0, w.O.Z + z) - V3(o.at.X, 0, o.at.Z)).Magnitude < room + 2 then
				free = false
			end
		end
		if free then
			n += 1
			put(T.ground(w, x, z), n, i)
		end
	end
end

return T
