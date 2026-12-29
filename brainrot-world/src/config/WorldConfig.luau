--!nonstrict
-- Where things are. Server and clients read the same numbers, so neither has to tell the other.
local W = {}
local V3 = Vector3.new

W.MAX_PLAYERS = 8 -- one park each; set the server size on Roblox to the same number
W.PLAZA = 112
W.ISLAND = 345
W.SPAWN = CFrame.new(0, 4, 48) -- looking at the machine

-- the fusion laboratory: its floor centre, looking at the spawn
W.LAB = CFrame.new(0, 1, -40)
W.POD_A, W.POD_B, W.CORE = V3(-21, 2.4, 6), V3(21, 2.4, 6), V3(0, 4, -8)
W.LAB_RANGE = 62 -- how close somebody has to be to use it
W.LAB_STAND = CFrame.new(0, 4, 0) -- where the LAB button puts you

W.PORTAL = CFrame.new(88, 1, 14) * CFrame.Angles(0, math.rad(-99), 0) -- its front looks at the plaza
W.PLOT, W.PLOT_RING = 84, 246
W.PLOTS = {}
for i = 1, W.MAX_PLAYERS do
	local a = math.rad((i - 0.5) * 360 / W.MAX_PLAYERS)
	local p = V3(math.sin(a), 0, math.cos(a)) * W.PLOT_RING
	W.PLOTS[i] = CFrame.lookAt(p + V3(0, 0.6, 0), V3(0, 0.6, 0)) -- front (-Z) looks at the hub
end
W.SPOTS = {} -- places for creatures, in the frame of a plot
for i = 1, 12 do
	local row, col = (i - 1) // 4, (i - 1) % 4
	W.SPOTS[i] = CFrame.new(-28.5 + col * 19, 1.6, -12 + row * 20)
end
W.BANK = CFrame.new(0, 0, -33)
W.GATE = CFrame.new(0, 3.5, -50) * CFrame.Angles(0, math.pi, 0) -- in front of the gate, looking in

-- Meme Meadows
W.MEADOW = V3(2400, 0, 0)
W.MEADOW_R = 250
W.MEADOW_SPAWN = CFrame.new(2400, 4, 214)
W.MEADOW_PORTAL = CFrame.new(2400, 0.5, 232)
-- hills are the tops of buried balls: x, z, radius, height over the ground
W.HILLS = { { -120, -70, 150, 26 }, { 95, -125, 170, 34 }, { 140, 60, 130, 20 }, { -150, 95, 120, 18 }, { 5, -205, 110, 16 }, { -40, 60, 90, 9 } }
W.POND = { 30, 20, 44 } -- x, z, radius
-- bouncy mushrooms (x, z, size) and the islands they reach (x, height, z, radius)
W.BOUNCERS = { { -62, -8, 15 }, { 68, -52, 15 }, { 150, 128, 15 }, { -95, 160, 13 }, { -8, -120, 13 } }
W.ISLANDS = { { -84, 58, -30, 21 }, { 92, 70, -66, 23 }, { 172, 60, 104, 19 } }

-- height of the ground in the meadow at world x, z
function W.height(x: number, z: number): number
	local h = 0.5
	for _, q in W.HILLS do
		local dx, dz = x - W.MEADOW.X - q[1], z - W.MEADOW.Z - q[2]
		local d2 = dx * dx + dz * dz
		if d2 < q[3] * q[3] then
			h = math.max(h, math.sqrt(q[3] * q[3] - d2) - (q[3] - q[4]))
		end
	end
	return h
end
-- big things standing about: x, z, radius kept free round them
W.PROPS = { pencil = { -60, 130, 36 }, sandwich = { -175, 20, 26 }, duck = { -94, -64, 28 }, spoon = { -32, -24, 34 }, rock1 = { 100, 175, 14 }, rock2 = { -200, -60, 16 }, rock3 = { 205, -30, 14 }, rock4 = { 40, -175, 14 } }
local function clear(x: number, z: number, room: number): boolean -- free of water, mushrooms and the arrival place
	if math.sqrt((x - W.POND[1]) ^ 2 + (z - W.POND[2]) ^ 2) < W.POND[3] + room then
		return false
	end
	for _, q in W.BOUNCERS do
		if math.sqrt((x - q[1]) ^ 2 + (z - q[2]) ^ 2) < q[3] + room then
			return false
		end
	end
	for _, q in W.PROPS do
		if math.sqrt((x - q[1]) ^ 2 + (z - q[2]) ^ 2) < q[3] + room / 2 then
			return false
		end
	end
	return math.abs(x) + math.abs(z - 225) > 45
end
W.clear = clear

-- places spread evenly over a disc; the same on every machine
local function spread(n: number, r: number, turn: number, room: number)
	local out = {}
	local i = 0
	while #out < n do
		i += 1
		local d, a = r * math.sqrt((i * 0.754877) % 1), i * 2.399963 + turn
		local x, z = math.cos(a) * d, math.sin(a) * d
		if clear(x, z, room) then
			table.insert(out, V3(W.MEADOW.X + x, W.height(W.MEADOW.X + x, W.MEADOW.Z + z), W.MEADOW.Z + z))
		end
	end
	return out
end
W.WILD = spread(20, 215, 0.4, 14)
for _, q in W.ISLANDS do -- one lives on every floating island
	table.insert(W.WILD, W.MEADOW + V3(q[1], q[2], q[3]))
end
W.ORBS = {}
for i, p in spread(42, 228, 2.1, 3) do
	table.insert(W.ORBS, { at = p + V3(0, 3, 0), kind = if i % 3 == 0 then "Spark" else "Goo" })
end
for _, q in W.ISLANDS do
	for k = 0, 2 do
		local a = k * 2.094
		table.insert(W.ORBS, { at = W.MEADOW + V3(q[1] + math.cos(a) * q[4] * 0.7, q[2] + 3, q[3] + math.sin(a) * q[4] * 0.7), kind = if k == 0 then "Stardust" else "Spark" })
	end
end
for _, q in { 1, 2, 3 } do -- and one on the top of each big hill
	local h = W.HILLS[q]
	table.insert(W.ORBS, { at = W.MEADOW + V3(h[1], h[4] + 3, h[2]), kind = "Stardust" })
end

-- Where a wild creature is right now: it wanders round its home in little hops. Everybody
-- works this out from the shared clock, so nothing has to be sent.
function W.wander(home: Vector3, seed: number, t: number): (CFrame, number?)
	local span = 9 + seed % 5
	local k = (t + seed * 7.3) / span
	local n, f = math.floor(k), k % 1
	local function stop(i)
		local a = (i * 2.4 + seed) % (2 * math.pi)
		local r = 3 + (i * 1.7 + seed) % 4
		return V3(home.X + math.cos(a) * r, 0, home.Z + math.sin(a) * r)
	end
	local a, b = stop(n), stop(n + 1)
	local going = math.clamp((f - 0.45) / 0.45, 0, 1)
	local p = a:Lerp(b, going)
	local y = if home.Y > 45 then home.Y else W.height(p.X, p.Z)
	local look = b - a
	local cf = CFrame.lookAt(V3(p.X, y, p.Z), V3(p.X + look.X, y, p.Z + look.Z))
	return cf, if going > 0 and going < 1 then going * look.Magnitude / 2.2 else nil
end

return W
