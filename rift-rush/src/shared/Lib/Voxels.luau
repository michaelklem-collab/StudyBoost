--!strict
--!native
-- Writes Roblox terrain: the whole of the Wilds, and the floating islands. Server only.
-- Voxels are 4 studs, so every flat top sits at a multiple of 4.

local Workspace = game:GetService("Workspace")

local Land = require(script.Parent.Land)
local Config = require(script.Parent.Parent.Config.Wilds)

local Voxels = {}

local M = Enum.Material
local SEA = Config.SEA
local floor, max, min, clamp, abs, sqrt = math.floor, math.max, math.min, math.clamp, math.abs, math.sqrt
local noise = math.noise

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Natural colours. Terrain mixes these with its own photographic textures.
Voxels.colors = {
	[M.Grass] = rgb(94, 118, 56),
	[M.LeafyGrass] = rgb(78, 98, 48),
	[M.Ground] = rgb(112, 90, 66),
	[M.Mud] = rgb(92, 74, 56),
	[M.Rock] = rgb(112, 108, 102),
	[M.Slate] = rgb(98, 96, 98),
	[M.Sand] = rgb(214, 190, 148),
	[M.Sandstone] = rgb(178, 112, 78),
	[M.Limestone] = rgb(206, 158, 116),
	[M.Snow] = rgb(236, 240, 247),
	[M.Glacier] = rgb(176, 210, 226),
	[M.Basalt] = rgb(54, 50, 52),
	[M.CrackedLava] = rgb(255, 106, 30),
	[M.Asphalt] = rgb(70, 71, 74),
	[M.Cobblestone] = rgb(134, 126, 116),
	[M.Pavement] = rgb(150, 144, 134),
} :: { [Enum.Material]: Color3 }

local STREAMS = 5 -- of lava, down the sides of Emberhorn

-- What the ground is made of, `deep` studs below a surface this steep.
local function stuff(g: Land.Ground, slope: number, y: number, deep: number, x: number, z: number): Enum.Material
	local above = g.h - SEA
	local speck = noise(x / 23, z / 23, 4.4)
	if g.track > 0 and not g.bridge and g.road < Land.tracks[g.track].wide / 2 + 0.5 and deep < 5 then
		return if Land.tracks[g.track].paved then M.Asphalt else M.Ground
	end
	if g.ember > 0.4 then
		local ex, ez = x - 640, z + 610
		local out = math.sqrt(ex * ex + ez * ez)
		if out < 40 then
			return M.CrackedLava
		elseif above > 34 then
			-- Streams from the rim, winding downhill and thinning as they go.
			local way = math.atan2(ez, ex) + noise(out / 46, 3.7, 71) * 0.5
			local turn = (way / (2 * math.pi) * STREAMS) % 1
			local off = math.min(turn, 1 - turn) / STREAMS * 2 * math.pi * out
			if off < 6.5 - out * 0.016 + noise(x / 17, z / 17, 9) * 3 then
				return M.CrackedLava
			end
		end
		return if slope < 0.25 and speck > 0.15 then M.Ground else M.Basalt
	elseif g.desert > 0.45 then
		if slope > 0.62 or deep > 9 then
			-- Old layers show wherever the rock is cut.
			local band = floor((y + noise(x / 60, z / 60, 2) * 7) / 9) % 3
			return if band == 0 then M.Limestone else M.Sandstone
		end
		return M.Sand
	elseif above < 7 + speck * 2 then
		return if above < -9 then M.Mud else M.Sand
	elseif g.mountain > 0.25 then
		if above > 150 + speck * 34 and slope < 1.25 then
			return if deep < 6 then M.Snow else M.Rock
		elseif slope > 0.72 then
			return if speck > 0.22 then M.Slate else M.Rock
		end
		return if deep > 6 then M.Rock elseif above > 118 + speck * 30 then M.Ground else M.Grass
	elseif slope > 0.9 then
		return M.Rock
	elseif deep > 5 then
		return if deep > 12 then M.Rock else M.Ground
	elseif g.forest > 0.45 then
		return if speck > 0.2 then M.Ground elseif speck < -0.18 then M.Grass else M.LeafyGrass
	end
	return M.Grass
end
Voxels.stuff = stuff

local CHUNK = 32 -- voxels along each side

-- One square of the map, written as a shell just thick enough that nobody sees through.
local function chunk(terrain: Terrain, cx: number, cz: number)
	local ground: { { Land.Ground } } = {}
	local low: number, high: number = math.huge, -math.huge
	for i = 0, CHUNK + 1 do
		local row: { Land.Ground } = table.create(CHUNK + 2) :: any
		for k = 0, CHUNK + 1 do
			local g = Land.at(cx + (i - 0.5) * 4, cz + (k - 0.5) * 4)
			row[k + 1] = g
			low, high = min(low, g.h) :: number, max(high, g.h) :: number
		end
		ground[i + 1] = row
	end
	local bottom = floor((low - 16) / 4) * 4
	local top = floor(max(high, SEA) / 4 + 2) * 4
	local tall = (top - bottom) / 4
	local materials: { { { Enum.Material } } } = table.create(CHUNK) :: any
	local fills: { { { number } } } = table.create(CHUNK) :: any
	for i = 1, CHUNK do
		local mx: { { Enum.Material } }, ox: { { number } } = table.create(tall) :: any, table.create(tall) :: any
		for j = 1, tall do
			mx[j] = table.create(CHUNK, M.Air)
			ox[j] = table.create(CHUNK, 0)
		end
		local x = cx + (i - 0.5) * 4
		for k = 1, CHUNK do
			local z = cz + (k - 0.5) * 4
			local g = ground[i + 1][k + 1]
			local dx = ground[i + 2][k + 1].h - ground[i][k + 1].h
			local dz = ground[i + 1][k + 2].h - ground[i + 1][k].h
			local slope = sqrt(dx * dx + dz * dz) / 8
			-- Steep ground needs a thicker shell.
			local thick = 14 + slope * 8
			for j = max(1, floor((g.h - thick - bottom) / 4)) :: number, tall do
				local y = bottom + (j - 1) * 4
				local fill = clamp((g.h - y) / 4, 0, 1)
				if fill > 0 then
					mx[j][k] = stuff(g, slope, y, g.h - y - 2, x, z)
					ox[j][k] = max(fill, 0.04)
				elseif y < SEA then
					mx[j][k] = M.Water
					ox[j][k] = 1
				else
					break
				end
			end
		end
		materials[i], fills[i] = mx, ox
	end
	terrain:WriteVoxels(Region3.new(Vector3.new(cx, bottom, cz), Vector3.new(cx + CHUNK * 4, top, cz + CHUNK * 4)), 4, materials, fills)
end

-- Colours, water and grass. Clients call this too, in case the server's doesn't carry over.
function Voxels.dress(terrain: Terrain)
	for material, color in Voxels.colors do
		terrain:SetMaterialColor(material, color)
	end
	terrain.WaterColor = rgb(24, 92, 108)
	terrain.WaterTransparency = 0.72
	terrain.WaterReflectance = 0.9
	terrain.WaterWaveSize = 0.16
	terrain.WaterWaveSpeed = 9
	pcall(function()
		(terrain :: any).Decoration = true
		(terrain :: any).GrassLength = 0.32
	end)
end

-- Builds the Wilds, from the middle outwards, a few milliseconds at a time.
function Voxels.wilds(progress: ((number) -> ())?)
	local terrain = Workspace.Terrain
	Voxels.dress(terrain)
	local side = CHUNK * 4
	local squares: { { x: number, z: number, d: number } } = {}
	for x = -Config.HALF, Config.HALF - side, side do
		for z = -Config.HALF, Config.HALF - side, side do
			table.insert(squares, { x = x, z = z, d = (x + side / 2) ^ 2 + (z + side / 2) ^ 2 })
		end
	end
	table.sort(squares, function(a: any, b: any)
		return a.d < b.d
	end)
	local began = os.clock()
	for i, square in squares do
		chunk(terrain, square.x, square.z)
		if os.clock() - began > 0.012 then
			task.wait()
			began = os.clock()
		end
		if progress then
			progress(i / #squares)
		end
	end
	-- Open sea beyond the coast: a thin sheet, since nobody sees under it.
	local OCEAN, HALF = Config.OCEAN, Config.HALF
	local tile = 256
	for x = -OCEAN, OCEAN - tile, tile do
		for z = -OCEAN, OCEAN - tile, tile do
			local midX, midZ = x + tile / 2, z + tile / 2
			if abs(midX) > HALF or abs(midZ) > HALF then
				-- Tiles that straddle the edge stop where the land's own water starts.
				local x0, x1, z0, z1 = x, x + tile, z, z + tile
				if abs(midZ) < HALF then
					x0, x1 = if midX > 0 then max(x0, HALF) else x0, if midX < 0 then min(x1, -HALF) else x1
				end
				if abs(midX) < HALF then
					z0, z1 = if midZ > 0 then max(z0, HALF) else z0, if midZ < 0 then min(z1, -HALF) else z1
				end
				terrain:FillBlock(CFrame.new((x0 + x1) / 2, SEA - 4, (z0 + z1) / 2), Vector3.new(x1 - x0, 8, z1 - z0), M.Water)
			end
		end
	end
end

-- Floating islands ----------------------------------------------------------------------

local function reach(radius: number): number
	return floor(radius / 4 + 3) * 4
end

-- Writes voxels without wiping out a neighbour that happens to share the box.
local function blend(region: Region3, materials: { { { Enum.Material } } }, fills: { { { number } } })
	local terrain = Workspace.Terrain
	local wasMaterial, wasFill = terrain:ReadVoxels(region, 4)
	for i, plane in fills do
		for j, row in plane do
			local before = wasFill[i][j]
			for k, fill in row do
				if before[k] > fill then
					row[k] = before[k]
					materials[i][j][k] = wasMaterial[i][j][k]
				end
			end
		end
	end
	terrain:WriteVoxels(region, 4, materials, fills)
end

-- What the floating islands of the other rift worlds are made of: top, under it, and the rock.
local LAYERS: { [string]: { Enum.Material } } = {
	frostfall = { M.Snow, M.Snow, M.Glacier, M.Slate },
	glitchcity = { M.Basalt, M.Basalt, M.Basalt, M.Slate },
}

-- `at` is the middle of the flat top. Kinds with paving get bare rock under the tiles.
function Voxels.islet(at: Vector3, radius: number, kind: string, look: string?)
	local layers = if look then LAYERS[look] else nil
	local paved = kind == "plaza" or kind == "temple" or look == "glitchcity"
	local topY = floor(at.Y / 4 + 0.5) * 4 - (if paved then 4 else 0)
	local deep = radius * 0.55 + 10
	local out = reach(radius)
	local x0, z0 = floor((at.X - out) / 4) * 4, floor((at.Z - out) / 4) * 4
	local wide = out / 2 + 1
	local tall = math.ceil((deep * 1.7 + 8) / 4)
	local bottom = topY - tall * 4
	local skin = if kind == "ridge" then M.Sand elseif kind == "stone" or paved then M.Rock elseif kind == "secret" then M.LeafyGrass else M.Grass
	local under1, rock, vein = M.Ground, M.Rock, M.Slate
	if layers then
		skin, under1, rock, vein = layers[1], layers[2], layers[3], layers[4]
	end
	local seed = at.X * 0.013 + at.Z * 0.017
	local materials: { { { Enum.Material } } }, fills: { { { number } } } = table.create(wide) :: any, table.create(wide) :: any
	for i = 1, wide do
		local mx: { { Enum.Material } }, ox: { { number } } = table.create(tall) :: any, table.create(tall) :: any
		for j = 1, tall do
			mx[j] = table.create(wide, M.Air)
			ox[j] = table.create(wide, 0)
		end
		for k = 1, wide do
			local x, z = x0 + (i - 0.5) * 4, z0 + (k - 0.5) * 4
			local dx, dz = x - at.X, z - at.Z
			local r = sqrt(dx * dx + dz * dz)
			-- The rim never comes inside the walkable circle, only bulges out of it.
			local rim = radius + 1.5 + abs(noise(x / 17, z / 17, seed)) * 7
			local edge = clamp((rim - r) / 4 + 0.5, 0, 1)
			if edge > 0 then
				local t = min(1, r / rim)
				local craggy = noise(x / 13, z / 13, seed + 5) * 0.5 + noise(x / 31, z / 31, seed + 9) * 0.7
				local depth = 5 + deep * (1 - t ^ 1.7) * (1 + craggy) * 0.95 + max(0, noise(x / 9, z / 9, seed + 3)) * deep * 0.5 * (1 - t)
				for j = 1, tall do
					local y = bottom + (j - 1) * 4
					local under = topY - y - 4 -- studs from the top down to this voxel's roof
					local fill = clamp((depth - under) / 4, 0, 1) * edge
					if fill > 0.02 then
						mx[j][k] = if under < 1 then skin elseif under < 5 and not paved then under1 elseif noise(x / 11, y / 7, z / 11) > 0.2 then vein else rock
						ox[j][k] = fill
					end
				end
			end
		end
		materials[i], fills[i] = mx, ox
	end
	blend(Region3.new(Vector3.new(x0, bottom, z0), Vector3.new(x0 + wide * 4, topY, z0 + wide * 4)), materials, fills)
end

function Voxels.clearIslet(at: Vector3, radius: number)
	local out = reach(radius) + 4
	local deep = math.ceil(((radius * 0.55 + 10) * 1.7 + 12) / 4) * 4
	local topY = floor(at.Y / 4 + 0.5) * 4 + 4
	local low = Vector3.new(floor((at.X - out) / 4) * 4, topY - deep, floor((at.Z - out) / 4) * 4)
	local wide = out / 2 + 1
	local region = Region3.new(low, low + Vector3.new(wide * 4, deep, wide * 4))
	local terrain = Workspace.Terrain
	local materials, fills = terrain:ReadVoxels(region, 4)
	for i = 1, wide do
		for k = 1, wide do
			local dx, dz = low.X + (i - 0.5) * 4 - at.X, low.Z + (k - 0.5) * 4 - at.Z
			if dx * dx + dz * dz < (radius + 11) ^ 2 then
				for j = 1, deep / 4 do
					materials[i][j][k] = M.Air
					fills[i][j][k] = 0
				end
			end
		end
	end
	terrain:WriteVoxels(region, 4, materials, fills)
end

return Voxels
