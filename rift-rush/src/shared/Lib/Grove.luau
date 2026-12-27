--!strict
-- What grows where in the Wilds. Give it a square of the map and it lists the plants
-- there: the same list every time, on every device, with nothing sent over the network.

local Land = require(script.Parent.Land)
local Config = require(script.Parent.Parent.Config.Wilds)

export type Plant = { kind: string, x: number, y: number, z: number, scale: number, yaw: number, tone: number }

local Grove = {}

Grove.CELL = 96

local SEA = Config.SEA

-- { kind, how often, smallest, largest }
type Pick = { any }
local TREES: { [number]: { Pick } } = {
	[1] = { { "oak", 5, 0.75, 1.25 }, { "elm", 2, 0.8, 1.1 }, { "birch", 3, 0.7, 1.1 }, { "blossom", 1, 0.8, 1.2 } },
	[2] = { { "oak", 3, 0.9, 1.45 }, { "elm", 4, 0.9, 1.35 }, { "pine", 3, 0.8, 1.3 }, { "fir", 2, 0.7, 1.2 }, { "autumn", 2, 0.8, 1.3 } },
	[3] = { { "cactus", 5, 0.7, 1.5 }, { "rock2", 1, 0.8, 1.9 }, { "rock1", 1, 0.8, 1.6 }, { "snag", 1, 0.5, 0.8 } },
	[4] = { { "pine", 6, 0.6, 1.2 }, { "fir", 4, 0.6, 1.2 }, { "rock3", 1, 0.8, 1.8 } },
	[5] = { { "palm", 6, 0.8, 1.35 }, { "rock1", 1, 0.5, 1.2 } },
	[6] = { { "snag", 4, 0.7, 1.2 }, { "rock3", 2, 0.7, 1.7 }, { "rock1", 2, 0.7, 1.5 } },
}
local SMALL: { [number]: { Pick } } = {
	[1] = { { "flowers", 5, 0.8, 1.3 }, { "tallgrass", 5, 0.8, 1.4 }, { "bush", 2, 0.6, 1.1 }, { "rock1", 1, 0.2, 0.45 } },
	[2] = { { "fern", 7, 0.8, 1.5 }, { "bush", 3, 0.7, 1.3 }, { "rock3", 1, 0.3, 0.7 }, { "flowers", 1, 0.7, 1 } },
	[3] = { { "scrub", 6, 0.6, 1.2 }, { "rock2", 2, 0.2, 0.5 } },
	[4] = { { "rock1", 3, 0.3, 0.9 }, { "tallgrass", 2, 0.7, 1.1 }, { "bush", 1, 0.5, 0.9 } },
	[5] = { { "rock2", 2, 0.2, 0.5 }, { "tallgrass", 3, 0.6, 1.1 } },
	[6] = { { "rock1", 3, 0.2, 0.6 }, { "rock2", 2, 0.2, 0.5 } },
}
-- Studs between trees, roughly.
local GAP = { 52, 25, 58, 40, 46, 56 }

local function pick(list: { Pick }, rng: Random): Pick
	local total = 0
	for _, item in list do
		total += item[2]
	end
	local roll = rng:NextNumber(0, total)
	for _, item in list do
		roll -= item[2]
		if roll <= 0 then
			return item
		end
	end
	return list[1]
end

-- Room for this here? Keeps roads, villages, landmarks and water clear.
local function free(x: number, z: number, room: number): boolean
	for _, place in Config.places do
		if (place.x - x) ^ 2 + (place.z - z) ^ 2 < (place.r + room) ^ 2 then
			return false
		end
	end
	return true
end

function Grove.cell(cx: number, cz: number): { Plant }
	local CELL = Grove.CELL
	local x0, z0 = cx * CELL, cz * CELL
	local plants: { Plant } = {}
	if not Land.inside(x0 + CELL / 2, z0 + CELL / 2) then
		return plants
	end
	local rng = Random.new((cx + 64) * 911 + (cz + 64) * 7 + 5)

	local function add(item: Pick, x: number, z: number, ground: Land.Ground)
		local kind = item[1]
		if kind == "pine" and ground.h - SEA > 135 then
			kind = "snowpine"
		end
		table.insert(plants, {
			kind = kind,
			x = x,
			y = ground.h - 0.3,
			z = z,
			scale = rng:NextNumber(item[3], item[4]),
			yaw = rng:NextNumber(0, 6.28),
			tone = rng:NextInteger(1, 64),
		})
	end

	local middle = Land.at(x0 + CELL / 2, z0 + CELL / 2)
	-- Trees on a loose grid: natural, but never two trunks in one spot.
	local gap = GAP[middle.biome]
	local steps = math.max(1, math.floor(CELL / gap + 0.5))
	for i = 0, steps - 1 do
		for k = 0, steps - 1 do
			local x = x0 + (i + rng:NextNumber(0.12, 0.88)) * CELL / steps
			local z = z0 + (k + rng:NextNumber(0.12, 0.88)) * CELL / steps
			local g = Land.at(x, z)
			local above = g.h - SEA
			-- Woods come in clumps with clearings between.
			local lush = math.noise(x / 120, z / 120, 55) + 0.28 + (if g.biome == 2 then 0.35 else 0)
			local edge = if g.track > 0 then Land.tracks[g.track].wide / 2 + 6 else 0
			if
				above > (if g.biome == 5 then 3.5 else 6)
				and g.road > edge
				and rng:NextNumber() < lush + 0.35
				and free(x, z, 4)
				and Land.slope(x, z) < (if g.biome == 4 then 0.95 else 0.6)
				and (g.biome ~= 4 or above < 190)
			then
				add(pick(TREES[g.biome], rng), x, z, g)
			end
		end
	end
	-- Undergrowth, and reeds along the water.
	for _ = 1, if middle.biome == 2 then 16 elseif middle.biome == 1 then 13 else 8 do
		local x, z = x0 + rng:NextNumber(0, CELL), z0 + rng:NextNumber(0, CELL)
		local g = Land.at(x, z)
		local above = g.h - SEA
		local edge = if g.track > 0 then Land.tracks[g.track].wide / 2 + 2 else 0
		if g.road > edge and free(x, z, -8) then
			if above > -2 and above < 1.4 and x * x + z * z < 900 * 900 then
				add({ "reeds", 1, 0.8, 1.4 }, x, z, g)
			elseif above > 3 and above < 170 and Land.slope(x, z) < 0.7 then
				add(pick(SMALL[g.biome], rng), x, z, g)
			end
		end
	end
	return plants
end

return Grove
