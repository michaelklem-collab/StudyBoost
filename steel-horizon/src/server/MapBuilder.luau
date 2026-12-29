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
local Builder = {}
local floor, max, min, clamp, abs, sqrt = math.floor, math.max, math.min, math.clamp, math.abs, math.sqrt

local HP = { wall = 110, glass = 4, slab = 240, roof = 90, deco = 70, fuel = 60, lamp = 8, solid = math.huge }
Builder.parts = {} -- [part] = {kind, hp, full, floor, building, form, sign, piece}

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

-- Builds everything. Returns {world, layout}. Yields.
function Builder.build(mapId: string, progress: ((number) -> ())?, budget: number?)
	budget = budget or 0.028
	progress = progress or function() end
	budgetStart = os.clock()
	Builder.clear()
	local w = World.new(mapId)
	local layout = Layout.build(w)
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
	workspace.Terrain:Clear()
end

return Builder
