--!strict
--!native
--!optimize 2
-- The shape of the Wilds. `Land.at(x, z)` says how high the ground is and what sort of
-- place it is, for any spot, always the same answer. The server fills terrain with it,
-- clients plant trees with it, and vehicles and races ask it where the road is.

local Config = require(script.Parent.Parent.Config.Wilds)

local Land = {}

local SEA = Config.SEA
local noise = math.noise
local clamp, sqrt, abs, floor, max, min = math.clamp, math.sqrt, math.abs, math.floor, math.max, math.min

Land.BIOMES = { "meadow", "forest", "desert", "mountain", "beach", "ember" }
local MEADOW, FOREST, DESERT, MOUNTAIN, BEACH, EMBER = 1, 2, 3, 4, 5, 6

local function smooth(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function near(x: number, z: number, cx: number, cz: number, inner: number, outer: number): number
	local dx, dz = x - cx, z - cz
	return 1 - smooth(inner, outer, sqrt(dx * dx + dz * dz))
end

-- Curves -------------------------------------------------------------------------------

export type Spot = { x: number, z: number, y: number, dx: number, dz: number, along: number }
export type Track = { id: string, wide: number, paved: boolean, closed: boolean, spots: { Spot }, long: number }

-- A smooth line through the points, as evenly spaced spots.
local function curve(points: { { number } }, closed: boolean, gap: number): { Spot }
	local raw: { { number } } = {}
	local n = #points
	for i = 1, if closed then n else n - 1 do
		local function get(k: number): { number }
			return if closed then points[(k - 1) % n + 1] else points[clamp(k, 1, n)]
		end
		local p0, p1, p2, p3 = get(i - 1), get(i), get(i + 1), get(i + 2)
		for s = 0, 23 do
			local t = s / 24
			local t2, t3 = t * t, t * t * t
			local function mix(k: number): number
				return 0.5 * (2 * p1[k] + (p2[k] - p0[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2 + (3 * p1[k] - p0[k] - 3 * p2[k] + p3[k]) * t3)
			end
			table.insert(raw, { mix(1), mix(2) })
		end
	end
	table.insert(raw, if closed then raw[1] else points[n])
	local spots: { Spot } = {}
	local along, due = 0, 0
	for i = 1, #raw - 1 do
		local a, b = raw[i], raw[i + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local long = sqrt(dx * dx + dz * dz)
		while due <= along + long and long > 0 do
			local t = (due - along) / long
			table.insert(spots, { x = a[1] + dx * t, z = a[2] + dz * t, y = 0, dx = dx / long, dz = dz / long, along = due })
			due += gap
		end
		along += long
	end
	return spots
end

-- Which spots are near where, so looking one up doesn't mean checking them all.
local CELL = 48
type Hash = { [number]: { { spot: Spot, line: number } } }
local function key(x: number, z: number): number
	return (floor(x / CELL) + 512) * 1024 + floor(z / CELL) + 512
end
local function index(hash: Hash, spots: { Spot }, line: number, reach: number)
	for _, spot in spots do
		local seen: { [number]: boolean } = {}
		for _, ox in { -reach, 0, reach } do
			for _, oz in { -reach, 0, reach } do
				local k = key(spot.x + ox, spot.z + oz)
				if not seen[k] then
					seen[k] = true
					local list = hash[k]
					if not list then
						list = {}
						hash[k] = list
					end
					table.insert(list, { spot = spot, line = line })
				end
			end
		end
	end
end
local function closest(hash: Hash, x: number, z: number): (Spot?, number, number)
	local best: Spot? = nil
	local bestLine, bestSq = 0, math.huge
	local list = hash[key(x, z)]
	if list then
		for _, entry in list do
			local dx, dz = entry.spot.x - x, entry.spot.z - z
			local sq = dx * dx + dz * dz
			if sq < bestSq then
				best, bestLine, bestSq = entry.spot, entry.line, sq
			end
		end
	end
	return best, sqrt(bestSq), bestLine
end

local riverHash: Hash = {}
index(riverHash, curve(Config.river, false, 8), 1, 46)

-- Ground without roads ------------------------------------------------------------------

local function ridges(x: number, z: number): number
	local total, size, weight = 0, 1 / 330, 1
	for i = 1, 4 do
		local n = 1 - abs(noise(x * size + 11.7, z * size - 4.2, i * 3.1)) * 2
		total += n * n * weight
		size *= 2.05
		weight *= 0.46
	end
	return total / 1.85
end

-- Height above the sea, then how much of each biome is here.
local function wild(x: number, z: number): (number, number, number, number, number)
	local d = sqrt(x * x + z * z)
	local bend = noise(x / 420, z / 420, 9.3) * 130 + noise(x / 130, z / 130, 2.2) * 26
	local shore = 1065 + bend

	local roll = noise(x / 210, z / 210, 0.5) * 17 + noise(x / 74, z / 74, 5.5) * 6 + noise(x / 26, z / 26, 7.5) * 1.6
	local h = 24 + roll

	local wobble = noise(x / 160, z / 160, 31.7) * 110
	local mountain = smooth(430, 760, -z + wobble) * (1 - smooth(560, 900, abs(x + 120) + wobble * 0.5))
	if mountain > 0 then
		h += mountain * (40 + ridges(x, z) * 250)
	end
	local forest = near(x, z, -700, 120, 330, 560 + wobble * 0.6)
	h += forest * (8 + noise(x / 95, z / 95, 14.4) * 20)

	local desert = near(x, z, 850, 70, 290, 500 + wobble * 0.5)
	if desert > 0 then
		-- Mesas: flat tops with steep sides, in two steps.
		local n = noise(x / 150, z / 150, 21.4) + noise(x / 48, z / 48, 3.3) * 0.22
		local mesas = 1 - near(x, z, 812, 105, 190, 260)
		h += desert * mesas * (smooth(0.2, 0.27, n) * 46 + smooth(0.42, 0.47, n) * 40 - 6)
		h += desert * noise(x / 34, z / 34, 8.8) * 3
	end

	-- Emberhorn: a cone with a bowl in the top.
	local ex, ez = x - 640, z + 610
	local ed = sqrt(ex * ex + ez * ez) + noise(x / 60, z / 60, 17.1) * 22
	local ember = 1 - smooth(210, 330, ed)
	if ed < 330 then
		local cone = max(0, 1 - ed / 300) ^ 1.35 * 330
		local bowl = 1 - smooth(34, 62, ed)
		h += cone + noise(x / 28, z / 28, 40) * 9 * ember
		h += (max(150, 0) - h) * bowl
	end

	-- Down to the beach and under the waves.
	local land = 1 - smooth(shore - 190, shore + 20, d)
	h = h * land + 5 * (1 - land)
	h -= smooth(shore - 20, shore + 130, d) * 46

	-- The lake, and the river through everything.
	local lx, lz = x - Config.lake.x, z - Config.lake.z
	local ld = sqrt(lx * lx + lz * lz) + noise(x / 50, z / 50, 6.6) * 22
	local pool = 1 - smooth(Config.lake.r - 26, Config.lake.r + 74, ld)
	h += ((if ld < Config.lake.r then -20 * (1 - (ld / Config.lake.r) ^ 2) - 3 else 3) - h) * pool
	local _, rd = closest(riverHash, x, z)
	if rd < 70 then
		local wide = 15 + noise(x / 60, z / 60, 12) * 6
		local cut = 1 - smooth(wide, wide + 40, rd)
		h += (min(h, -8 + 5 * smooth(0, wide + 6, rd)) - h) * cut
	end
	return h, forest, desert, mountain, ember
end

local function settled(x: number, z: number): number
	local h = wild(x, z)
	for _, place in Config.places do
		local dx, dz = x - place.x, z - place.z
		local reach = place.r + 46
		if abs(dx) < reach and abs(dz) < reach then
			h += (place.h - h) * (1 - smooth(place.r * 0.82, reach, sqrt(dx * dx + dz * dz)))
		end
	end
	return h
end

-- Roads ----------------------------------------------------------------------------------

local GAP = 6
local STEEPEST = 0.2 * GAP
local tracks: { Track } = {}
Land.tracks = tracks
Land.trackById = {} :: { [string]: Track }
local roadHash: Hash = {}

-- The height an end of a side road has to meet: the road it joins, or the ground.
local function meet(spot: Spot): number
	local best, bestSq = max(settled(spot.x, spot.z), 7), (GAP * 1.5) ^ 2
	for _, other in tracks do
		for _, there in other.spots do
			local sq = (there.x - spot.x) ^ 2 + (there.z - spot.z) ^ 2
			if sq < bestSq then
				best, bestSq = there.y, sq
			end
		end
	end
	return best
end

for i, road in Config.roads do
	local spots = curve(road.points, road.closed, GAP)
	local n = #spots
	local heights = table.create(n, 0)
	for k, spot in spots do
		-- Never lower than a little above the water; those stretches become bridges.
		heights[k] = max(settled(spot.x, spot.z), 7)
	end
	local first: number = if road.closed then 0 else meet(spots[1])
	local last: number = if road.closed then 0 else meet(spots[n])
	-- Even out the bumps and ease the climbs, the way a road crew would.
	for pass = 1, 48 do
		local nextHeights = table.create(n, 0)
		for k = 1, n do
			local total, count = 0, 0
			for o = -3, 3 do
				local at = k + o
				if road.closed then
					at = (at - 1) % n + 1
				end
				if at >= 1 and at <= n then
					total += heights[at]
					count += 1
				end
			end
			nextHeights[k] = total / count
		end
		heights = nextHeights
		if pass % 4 == 0 then
			if road.closed then
				for k = 2, 2 * n do
					local here: number, before: number = (k - 1) % n + 1, (k - 2) % n + 1
					heights[here] = clamp(heights[here], heights[before] - STEEPEST, heights[before] + STEEPEST)
				end
			else
				for k = 1, n do
					local a, b = (k - 1) * STEEPEST, (n - k) * STEEPEST
					local least = if first - a > last - b then first - a else last - b
					local most = if first + a < last + b then first + a else last + b
					heights[k] = clamp(heights[k], least, if most > least then most else least)
				end
				for k = 2, n do
					heights[k] = clamp(heights[k], heights[k - 1] - STEEPEST, heights[k - 1] + STEEPEST)
				end
			end
		end
	end
	for k, spot in spots do
		spot.y = max(heights[k], 6.5)
	end
	local track: Track = { id = road.id, wide = road.wide, paved = road.paved, closed = road.closed, spots = spots, long = spots[n].along }
	table.insert(tracks, track)
	Land.trackById[road.id] = track
	assert(tracks[i] == track)
end
for i, track in tracks do
	index(roadHash, track.spots, i, track.wide / 2 + 26)
end

export type Ground = {
	h: number, -- height in the world
	biome: number,
	road: number, -- studs from the middle of the nearest road (or huge)
	track: number,
	forest: number,
	desert: number,
	mountain: number,
	ember: number,
	bridge: boolean, -- a road passes over water here
}

function Land.at(x: number, z: number): Ground
	local h, forest, desert, mountain, ember = wild(x, z)
	for _, place in Config.places do
		local dx, dz = x - place.x, z - place.z
		local reach = place.r + 46
		if abs(dx) < reach and abs(dz) < reach then
			h += (place.h - h) * (1 - smooth(place.r * 0.82, reach, sqrt(dx * dx + dz * dz)))
		end
	end
	local spot, rd, line = closest(roadHash, x, z)
	local bridge = false
	if spot then
		local half = tracks[line].wide / 2
		if h < 1.5 and spot.y > h + 5 then
			bridge = rd < half + 4
		else
			-- Flat under the road, then a shoulder back to the hillside. Near water the
			-- shoulder gives way quickly, so the road can't dam the river.
			local shoulder = if h < 5 then 8 else 24
			h += (spot.y - h) * (1 - smooth(half + 2, half + shoulder, rd))
		end
	end
	local biome = MEADOW
	if ember > 0.4 then
		biome = EMBER
	elseif mountain > 0.35 then
		biome = MOUNTAIN
	elseif desert > 0.45 then
		biome = DESERT
	elseif h < 7.5 and x * x + z * z > 640 * 640 then
		biome = BEACH
	elseif forest > 0.45 then
		biome = FOREST
	end
	return { h = SEA + h, biome = biome, road = rd, track = line, forest = forest, desert = desert, mountain = mountain, ember = ember, bridge = bridge }
end

function Land.height(x: number, z: number): number
	return Land.at(x, z).h
end

-- How steep it is: rise over run.
function Land.slope(x: number, z: number): number
	local a = Land.at(x + 3, z).h - Land.at(x - 3, z).h
	local b = Land.at(x, z + 3).h - Land.at(x, z - 3).h
	return sqrt(a * a + b * b) / 6
end

function Land.up(x: number, z: number): Vector3
	local a = Land.at(x + 3, z).h - Land.at(x - 3, z).h
	local b = Land.at(x, z + 3).h - Land.at(x, z - 3).h
	return Vector3.new(-a, 12, -b).Unit
end

function Land.inside(x: number, z: number): boolean
	return abs(x) < Config.HALF and abs(z) < Config.HALF
end

-- A place's own frame, standing on its ground.
function Land.place(id: string): CFrame
	local place = Config.byId[id]
	return CFrame.new(place.x, SEA + place.h, place.z)
end

return Land
