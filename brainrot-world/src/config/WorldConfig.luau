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

-- the portals; their fronts look at the plaza
W.PORTALS = { Meadow = CFrame.new(88, 1, 14) * CFrame.Angles(0, math.rad(-99), 0), Candy = CFrame.new(-88, 1, 14) * CFrame.Angles(0, math.rad(99), 0) }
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

-- the catwalk in front of the machine: a carpet from one curtain to the other
W.CATWALK, W.CATWALK_L, W.CATWALK_T = V3(0, 1.5, 14), 58, 40
local STOP = 5 -- seconds in the middle, looking at the audience
-- where somebody is t seconds after stepping out
function W.catwalk(t: number): (CFrame, number?)
	local half = (W.CATWALK_T - STOP) / 2
	local x = if t < half then -W.CATWALK_L * (1 - t / half) elseif t < half + STOP then 0 else W.CATWALK_L * (t - half - STOP) / half
	local p = W.CATWALK + V3(x, 0, 0)
	if x == 0 then
		return CFrame.lookAt(p, p + V3(0, 0, 1))
	end
	return CFrame.lookAt(p, p + V3(1, 0, 0)), t * 1.4
end

W.ARENA = V3(0, 1, 92) -- where giants land: right in the fountain
W.STAR_REACH = 16
-- the i-th falling star of a Rainbow World: where it lands on the plaza
function W.star(seed: number, i: number): Vector3
	local a = (i * 2.399963 + seed) % (2 * math.pi)
	local r = 44 + ((i * 0.618 + seed * 0.37) % 1) * 62
	if math.sin(a) * r > 66 and math.abs(math.cos(a) * r) < 24 then -- not into the fountain
		r = 52
	end
	return V3(math.cos(a) * r, 4, math.sin(a) * r)
end
-- the k-th walker of a Cosmic Parade after t seconds: a slow circle round the plaza
function W.parade(k: number, t: number): (CFrame, number)
	local a = t * 0.075 - k * 0.24
	local p = V3(math.sin(a) * 84, 1, math.cos(a) * 84)
	return CFrame.lookAt(p, p + V3(math.cos(a), 0, -math.sin(a))), t * 1.7 + k * 0.4
end

-- The dimensions. Numbers in a world are relative to its O.
--   HILLS     tops of buried balls: x, z, radius, height over the ground
--   POND      x, z, radius
--   BOUNCERS  x, z, size; the first ones throw you onto ISLANDS (x, height, z, radius)
--   PROPS     big things standing about: x, z, radius kept free round them
W.WORLDS = {
	Meadow = {
		Name = "Meme Meadows", Level = 1, O = V3(2400, 0, 0),
		HILLS = { { -120, -70, 150, 26 }, { 95, -125, 170, 34 }, { 140, 60, 130, 20 }, { -150, 95, 120, 18 }, { 5, -205, 110, 16 }, { -40, 60, 90, 9 } },
		POND = { 30, 20, 44 },
		BOUNCERS = { { -62, -8, 15 }, { 68, -52, 15 }, { 150, 128, 15 }, { -95, 160, 13 }, { -8, -120, 13 } },
		ISLANDS = { { -84, 58, -30, 21 }, { 92, 70, -66, 23 }, { 172, 60, 104, 19 } },
		PROPS = { pencil = { -60, 130, 36 }, sandwich = { -175, 20, 26 }, duck = { -94, -64, 28 }, spoon = { -32, -24, 34 }, rock1 = { 100, 175, 14 }, rock2 = { -200, -60, 16 }, rock3 = { 205, -30, 14 }, rock4 = { 40, -175, 14 }, fall = { 0, -236, 34 } },
	},
	Candy = {
		Name = "Candy Catastrophe", Level = 5, O = V3(-2400, 0, 0),
		HILLS = { { 120, -80, 150, 28 }, { -110, -110, 160, 32 }, { -150, 60, 130, 20 }, { 140, 100, 120, 16 }, { 0, -210, 110, 18 }, { 30, 90, 80, 7 } },
		POND = { -30, 0, 46 },
		BOUNCERS = { { 58, -20, 15 }, { -90, -52, 15 }, { -140, 120, 15 }, { 95, 165, 13 }, { 10, -125, 13 } },
		ISLANDS = { { 82, 60, -46, 21 }, { -116, 70, -70, 23 }, { -164, 62, 98, 19 } },
		PROPS = { house = { 130, 20, 34 }, cake = { -150, -165, 34 }, cone = { 60, 128, 22 }, donut = { -70, 90, 24 }, teapot = { 160, -130, 24 }, bridge = { -30, 0, 60 } },
	},
}
for id, w in W.WORLDS do
	w.Id = id
	w.SPAWN = CFrame.new(w.O + V3(0, 4, 214))
	w.RETURN = CFrame.new(w.O + V3(0, 0.5, 232))
end
W.WORLD_ORDER = { "Meadow", "Candy" }
W.WORLD_R = 250
W.MEADOW = W.WORLDS.Meadow.O

function W.worldAt(p: Vector3)
	for _, w in W.WORLDS do
		if math.abs(p.X - w.O.X) < 700 then
			return w
		end
	end
	return nil
end
-- height of the ground in a dimension at world x, z
function W.height(x: number, z: number): number
	local w = if x > 0 then W.WORLDS.Meadow else W.WORLDS.Candy
	local h = 0.5
	for _, q in w.HILLS do
		local dx, dz = x - w.O.X - q[1], z - w.O.Z - q[2]
		local d2 = dx * dx + dz * dz
		if d2 < q[3] * q[3] then
			h = math.max(h, math.sqrt(q[3] * q[3] - d2) - (q[3] - q[4]))
		end
	end
	return h
end
-- free of water, mushrooms, big things and the arrival place
local function clear(w, x: number, z: number, room: number): boolean
	local function near(q, r: number): boolean
		return (x - q[1]) ^ 2 + (z - q[2]) ^ 2 < r * r
	end
	if near(w.POND, w.POND[3] + room) then
		return false
	end
	for _, q in w.BOUNCERS do
		if near(q, q[3] + room) then
			return false
		end
	end
	for _, q in w.PROPS do
		if near(q, q[3] + room / 2) then
			return false
		end
	end
	return math.abs(x) + math.abs(z - 225) > 45
end
W.clear = clear

-- the race in every dimension: a start and gates all the way round. RACE.gates are points on the
-- ground; the last one is the start again
W.GATE_R = 11
for _, w in W.WORLDS do
	local side = if w.Id == "Meadow" then 1 else -1
	local list = {}
	local function add(x: number, z: number)
		table.insert(list, V3(w.O.X + x, W.height(w.O.X + x, w.O.Z + z), w.O.Z + z))
	end
	add(side * 52, 186)
	for i = 1, 9 do
		local a = math.rad(i * 36) * side + math.rad(16) * side
		for k = 0, 40 do -- the first free spot, starting in the middle of the band
			local r = 160 + (i % 3 - 1) * 28 + (if k % 2 == 0 then k else -k) * 2
			local x, z = math.sin(a) * r, math.cos(a) * r
			if r < 225 and clear(w, x, z, 9) then
				add(x, z)
				break
			end
		end
	end
	table.insert(list, list[1])
	w.RACE = { gates = list }
	for i = 1, #list - 1 do
		w.PROPS["gate" .. i] = { list[i].X - w.O.X, list[i].Z - w.O.Z, if i == 1 then 16 else 10 }
	end
end

-- a pier at every lake: x and z of its end, over the water. And three nests in every world
W.NESTS = {}
for _, id in W.WORLD_ORDER do
	local w = W.WORLDS[id]
	local p = w.POND
	w.PIER = { x = p[1], z = p[2] + p[3] - 14, long = 24 }
	w.PIER_AT = w.O + V3(w.PIER.x, 3, w.PIER.z + 3) -- where somebody stands to fish
	w.FLOAT = w.O + V3(w.PIER.x, 1.6, w.PIER.z - 13)
	w.PROPS.pier = { w.PIER.x, w.PIER.z + w.PIER.long, 15 }
	for i = 1, 3 do
		local a = math.rad(i * 120 + (if id == "Meadow" then 40 else 75))
		for k = 0, 60 do -- the first free spot
			local r, b = 118 + i * 14 + (if k % 2 == 0 then k else -k) * 1.6, a + k * 0.05
			local x, z = math.sin(b) * r, math.cos(b) * r
			if r < 215 and clear(w, x, z, 14) then
				w.PROPS["nest" .. i] = { x, z, 12 }
				table.insert(W.NESTS, { at = V3(w.O.X + x, W.height(w.O.X + x, w.O.Z + z), w.O.Z + z), world = id })
				break
			end
		end
	end
end

-- places spread evenly over a disc; the same on every machine
local function spread(w, n: number, r: number, turn: number, room: number)
	local out = {}
	local i = 0
	while #out < n do
		i += 1
		local d, a = r * math.sqrt((i * 0.754877) % 1), i * 2.399963 + turn
		local x, z = math.cos(a) * d, math.sin(a) * d
		if clear(w, x, z, room) then
			table.insert(out, V3(w.O.X + x, W.height(w.O.X + x, w.O.Z + z), w.O.Z + z))
		end
	end
	return out
end
W.WILD, W.WILD_WORLD, W.ORBS, W.PADS = {}, {}, {}, {}
for _, id in W.WORLD_ORDER do
	local w = W.WORLDS[id]
	local O = w.O
	for _, p in spread(w, 20, 215, 0.4, 14) do
		table.insert(W.WILD, p)
		table.insert(W.WILD_WORLD, id)
	end
	for _, q in w.ISLANDS do -- one lives on every floating island
		table.insert(W.WILD, O + V3(q[1], q[2], q[3]))
		table.insert(W.WILD_WORLD, id)
	end
	for i, p in spread(w, 42, 228, 2.1, 3) do
		table.insert(W.ORBS, { at = p + V3(0, 3, 0), kind = if i % 3 == 0 then "Spark" else "Goo" })
	end
	for _, q in w.ISLANDS do
		for k = 0, 2 do
			local a = k * 2.094
			table.insert(W.ORBS, { at = O + V3(q[1] + math.cos(a) * q[4] * 0.7, q[2] + 3, q[3] + math.sin(a) * q[4] * 0.7), kind = if k == 0 then "Stardust" else "Spark" })
		end
	end
	for k = 1, 3 do -- and one on the top of each big hill
		local h = w.HILLS[k]
		table.insert(W.ORBS, { at = O + V3(h[1], h[4] + 3, h[2]), kind = "Stardust" })
	end
	for i, q in w.BOUNCERS do
		local to = w.ISLANDS[i]
		table.insert(W.PADS, { x = O.X + q[1], z = O.Z + q[2], size = q[3], to = to and O + V3(to[1], to[2], to[3]) })
	end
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
