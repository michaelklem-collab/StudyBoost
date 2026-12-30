--!nonstrict
--!native
--!optimize 2
-- Turns a World description into voxel terrain and part structures, time-sliced so the
-- server keeps simulating while the next map is prepared.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local World = require(Shared.World.World)
local Layout = require(Shared.World.Layout)
local Style = require(Shared.Style)
local Blocks = require(Shared.Voxel.Blocks)
local Mesher = require(Shared.Voxel.Mesher)
local CELL = require(Shared.Voxel.Settings).CELL
local Builder = {}
local floor, max, min, clamp, abs, sqrt = math.floor, math.max, math.min, math.clamp, math.abs, math.sqrt

local HP = { wall = 110, glass = 4, slab = 240, roof = 90, deco = 70, fuel = 60, lamp = 8, solid = math.huge }
Builder.parts = {} -- [part] = {kind, hp, full, floor, building, form, sign, piece}; on block maps {kind = "block", box}
Builder.owner = {} -- block maps: [index of a block] = the part it is in

local budgetStart = 0
local function breathe(budget)
	if os.clock() - budgetStart > budget then
		task.wait()
		budgetStart = os.clock()
	end
end

function Builder.chunk(w, cx: number, cz: number)
	-- 64 x 64 columns starting at voxel (cx*64, cz*64)
	local N = 64
	local x0, z0 = cx * N, cz * N
	local grid, pads = {}, {}
	for i = 0, N / 2 + 1 do -- coarse samples every 8 studs
		local g, p = table.create(N / 2 + 2), table.create(N / 2 + 2)
		for j = 0, N / 2 + 1 do
			g[j + 1], p[j + 1] = w:ground((x0 + i * 2) * 4, (z0 + j * 2) * 4)
		end
		grid[i + 1], pads[i + 1] = g, p
	end
	local H, R = table.create(N + 1), table.create(N + 1)
	local lo, hi = 1e9, -1e9
	for i = 0, N do
		local col, rc = table.create(N + 1), table.create(N + 1)
		local fi = (i + 0.5) / 2
		local ii = floor(fi)
		local ti = fi - ii
		local a, b = grid[ii + 1], grid[ii + 2]
		for j = 0, N do
			local fj = (j + 0.5) / 2
			local jj = floor(fj)
			local tj = fj - jj
			local h = (a[jj + 1] * (1 - tj) + a[jj + 2] * tj) * (1 - ti) + (b[jj + 1] * (1 - tj) + b[jj + 2] * tj) * ti
			local y, road = w:cut((x0 + i + 0.5) * 4, (z0 + j + 0.5) * 4, h)
			col[j + 1], rc[j + 1] = y, road
			lo, hi = min(lo, y), max(hi, y)
		end
		H[i + 1], R[i + 1] = col, rc
	end
	local sea = w.sea
	local v0 = floor(lo / 4) - 5
	local v1 = floor(max(hi, sea) / 4) + 2
	local ny = v1 - v0
	local mats, occ, liq = table.create(N), table.create(N), table.create(N)
	local cache = {}
	for i = 1, N do
		local mx, ox, lx = table.create(ny), table.create(ny), table.create(ny)
		for k = 1, ny do
			mx[k], ox[k], lx[k] = table.create(N, Enum.Material.Air), table.create(N, 0), table.create(N, 0)
		end
		for j = 1, N do
			local h = H[i][j]
			local dx, dz = H[i + 1][j] - h, H[i][j + 1] - h
			local slope = sqrt(dx * dx + dz * dz) / 4
			local x, z = (x0 + i - 0.5) * 4, (z0 + j - 0.5) * 4
			local name = w:material(x, z, h, slope, pads[(i + 1) // 2][(j + 1) // 2], R[i][j])
			local mat = cache[name]
			if not mat then
				mat = Enum.Material[name]
				cache[name] = mat
			end
			local top = floor(h / 4)
			for k = max(top - 4 - floor(slope * 2), v0), min(top, v1 - 1) do
				local yb = k * 4
				ox[k - v0 + 1][j] = clamp((h - yb) / 4, 0, 1)
				mx[k - v0 + 1][j] = if k < top - 2 and name ~= "Snow" then Enum.Material.Rock else mat
			end
			if h < sea then
				for k = max(floor(h / 4), v0), floor((sea - 0.01) / 4) do
					lx[k - v0 + 1][j] = clamp((sea - k * 4) / 4, 0, 1)
				end
			end
		end
		mats[i], occ[i], liq[i] = mx, ox, lx
	end
	return Region3.new(Vector3.new(x0 * 4, v0 * 4, z0 * 4), Vector3.new((x0 + N) * 4, v1 * 4, (z0 + N) * 4)), { SolidMaterial = mats, SolidOccupancy = occ, LiquidOccupancy = liq }
end

function Builder.terrain(w, progress, budget)
	local terrain = workspace.Terrain
	terrain:Clear()
	for name, c in Style.ground(w.def.biome) do
		terrain:SetMaterialColor(Enum.Material[name], Color3.fromRGB(c[1], c[2], c[3]))
	end
	terrain.WaterColor = Color3.fromRGB(Style.WATER[1], Style.WATER[2], Style.WATER[3])
	local n = Config.MAP_HALF / 256
	local order = {}
	for cx = -n, n - 1 do
		for cz = -n, n - 1 do
			local d = 1e9 -- build outward from the bases and objectives
			for _, b in w.def.bases do
				d = min(d, abs(cx * 256 - b.x) + abs(cz * 256 - b.z))
			end
			table.insert(order, { cx, cz, d })
		end
	end
	table.sort(order, function(a, b)
		return a[3] < b[3]
	end)
	for i, o in order do
		local region, channels = Builder.chunk(w, o[1], o[2])
		terrain:WriteVoxelChannels(region, 4, channels)
		if i % 40 == 0 then
			progress(i / #order)
		end
		breathe(budget)
	end
end

function Builder.structure(s, parent)
	local model = Instance.new("Model")
	model.Name = s.shape.name
	local b = { name = s.shape.name, hp = s.shape.hp, floors = {}, count = s.shape.floors, model = model, position = s.cf.Position, cf = s.cf }
	for f = 1, s.shape.floors do
		b.floors[f] = { total = 0, alive = 0, parts = {} }
	end
	for _, p in s.shape.parts do
		local part = Instance.new(if p.shape == "Wedge" then "WedgePart" elseif p.shape == "Truss" then "TrussPart" else "Part") -- a truss is a ladder
		if p.shape == "Cylinder" then
			part.Shape = Enum.PartType.Cylinder
		elseif p.shape == "Ball" then
			part.Shape = Enum.PartType.Ball
		end
		part.Name = p.kind -- clients read it to know what gives way when it is rammed
		part.Anchored = true
		part.Size = p.size
		part.CFrame = s.cf * p.cf
		part.Material = Enum.Material[Style.surface(p.mat)]
		part.Color = if p.kind == "glass" then Color3.fromRGB(Style.GLASS[1], Style.GLASS[2], Style.GLASS[3]) else Style.color(clamp(p.color[1], 0, 255), clamp(p.color[2], 0, 255), clamp(p.color[3], 0, 255), if p.mat == "Neon" then 0 else 1)
		part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		part.CollisionGroup = "World"
		if p.kind == "glass" then
			part.Transparency, part.Reflectance = 0.12, 0.08
			part.CastShadow = false
		elseif p.kind == "lamp" or p.mat == "Neon" then
			part.CastShadow, part.CanCollide = false, false
			if p.kind == "lamp" then
				part:AddTag("Lamp")
			end
		elseif p.size.Magnitude < 5 or (p.kind == "deco" and (b.name == "Town house" or b.name == "Row house")) then
			part.CastShadow = false
		end
		if p.text then
			local g = Instance.new("SurfaceGui")
			g.Face = if p.back then Enum.NormalId.Front else Enum.NormalId.Back
			g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			g.PixelsPerStud = 24
			g.LightInfluence = 0.6
			g.MaxDistance = 900
			local l = Instance.new("TextLabel")
			l.Size, l.BackgroundTransparency = UDim2.fromScale(1, 1), 1
			l.Font, l.TextScaled = Enum.Font.Michroma, true
			l.Text, l.TextColor3 = p.text, Color3.fromRGB(p.ink[1], p.ink[2], p.ink[3])
			l.Parent = g
			g.Parent = part
		end
		if p.head then -- the part of a sentry gun that turns (on the clients)
			part:SetAttribute("Head", true)
		end
		if b.name == "Radar station" and p.size.X == 42 then
			part:AddTag("RadarDish")
		end
		local floorData = b.floors[p.floor]
		local hp = HP[p.kind] * (if p.kind == "glass" then 1 else b.hp)
		local info = { kind = p.kind, hp = hp, full = hp, floor = p.floor, building = b, form = p.shape, sign = p.text ~= nil }
		Builder.parts[part] = info
		floorData.parts[part] = true
		if p.kind == "wall" then
			local v = p.size.X * p.size.Y * p.size.Z
			floorData.total += v
			floorData.alive += v
		end
		part.Parent = model
	end
	model.Parent = parent
	return b
end

-- block maps -----------------------------------------------------------------------------
-- a box of equal blocks as one part: { x, y, z, w, h, d, kind, shade }
local YAW = { [0] = math.pi / 2, 0, -math.pi / 2, math.pi }
function Builder.fit(part, box, at: Vector3)
	local dir = Blocks.LIST[box[7]].Dir
	local size = Vector3.new(box[4], box[5], box[6]) * CELL
	local mid = at + Vector3.new(box[1], box[2], box[3]) * CELL + size / 2
	if dir then
		part.Size = Vector3.new(if dir % 2 == 0 then size.Z else size.X, CELL, CELL)
		part.CFrame = CFrame.new(mid) * CFrame.Angles(0, YAW[dir], 0)
	else
		part.Size, part.CFrame = size, CFrame.new(mid)
	end
end
function Builder.block(g, box, parent, old: any?): BasePart
	local b = Blocks.LIST[box[7]]
	local part = old or Instance.new(if b.Dir then "WedgePart" else "Part")
	Builder.fit(part, box, g.at)
	if not old then
		part.Name, part.Anchored, part.CollisionGroup = b.Name, true, "World"
		part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		part.Material, part.Color = b.Mat, b.Colors[box[8]] or b.Colors[1]
		part.Transparency = b.Clear
		part.CastShadow = b.Clear == 0 and b.Mat ~= Enum.Material.Neon
		part.Parent = parent
	end
	Builder.parts[part] = { kind = "block", box = box }
	for y = box[2], box[2] + box[5] - 1 do
		for z = box[3], box[3] + box[6] - 1 do
			local i = box[1] + g.sx * (z + g.sz * y)
			for q = i, i + box[4] - 1 do
				Builder.owner[q] = part
			end
		end
	end
	return part
end

function Builder.arena(w, folder, progress, budget)
	local g, info = w.grid, w.map.info
	local boxes = Mesher.boxes(g, 0, 0, 0, g.sx - 1, g.sy - 1, g.sz - 1)
	local model = Instance.new("Model")
	model.Name = "Blocks"
	Builder.blocks = model
	model.Parent = folder
	for i, box in boxes do
		if not (info.water and box[7] == Blocks.Water) then -- the sea is one sheet
			Builder.block(g, box, model)
		end
		if i % 100 == 0 then
			progress(i / #boxes)
			breathe(budget)
		end
	end
	local function plain(name, size, cf, color, props)
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CollisionGroup = name, true, "World"
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.CFrame, p.Color, p.Material = size, cf, color, Enum.Material.SmoothPlastic
		for k, v in props or {} do
			p[k] = v
		end
		p.Parent = folder
		return p
	end
	local hx, hz = g.sx * CELL / 2, g.sz * CELL / 2
	if info.water then
		plain("Sea", Vector3.new(2048, 0.4, 2048), CFrame.new(0, 2.7 * CELL, 0), Blocks.LIST[Blocks.Water].Colors[1], { Material = Enum.Material.Glass, Transparency = 0.4, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
	end
	for _, s in w:around() do
		local size = s.size
		local cast = size.Y > 12 and size.X < 200
		plain("Backdrop", size, s.cf, s.color, { CanTouch = false, CastShadow = cast })
	end
	for _, q in { -1, 1 } do -- nobody leaves; bullets do
		local none = { Transparency = 1, CanQuery = false, CanTouch = false, CastShadow = false }
		plain("Border", Vector3.new(4, 260, hz * 2 + 8), CFrame.new(q * (hx + 2), 130, 0), Color3.new(), none)
		plain("Border", Vector3.new(hx * 2 + 8, 260, 4), CFrame.new(0, 130, q * (hz + 2)), Color3.new(), none)
	end
end

-- Builds everything. Returns {world, layout}. Yields.
function Builder.build(mapId: string, progress: ((number) -> ())?, budget: number?)
	budget = budget or 0.028
	progress = progress or function() end
	budgetStart = os.clock()
	Builder.clear()
	local w = World.new(mapId)
	local layout = Layout.build(w)
	if w.voxel then
		local folder = Instance.new("Folder")
		folder.Name = "Map"
		folder.Parent = workspace
		Builder.arena(w, folder, progress, budget)
		Builder.world, Builder.layout = w, layout
		return w, layout
	end
	Builder.terrain(w, function(f)
		(progress :: any)(f * 0.75)
	end, budget)
	local folder = Instance.new("Folder")
	folder.Name = "Map"
	folder.Parent = workspace
	for i, s in layout.structures do
		Builder.structure(s, folder)
		if i % 10 == 0 then
			(progress :: any)(0.75 + 0.25 * i / #layout.structures)
		end
		breathe(budget)
	end
	Builder.world, Builder.layout = w, layout
	return w, layout
end

function Builder.clear()
	local old = workspace:FindFirstChild("Map")
	if old then
		old:Destroy()
	end
	table.clear(Builder.parts)
	table.clear(Builder.owner)
	Builder.blocks = nil
	workspace.Terrain:Clear()
end

return Builder
