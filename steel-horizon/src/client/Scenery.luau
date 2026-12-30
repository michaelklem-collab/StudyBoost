--!nonstrict
--!native
-- Client-only world dressing: forests around the camera, a horizon mesh beyond the edge of
-- the voxel terrain, turning radar dishes. Tree ids match the server so felled trees agree.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local World = require(Shared.World.World)
local Factory = require(script.Parent.Factory)
local Settings = require(script.Parent.Settings)
local Style = require(Shared.Style)
local ViewFx = require(script.Parent.ViewFx)
local N = {}
N.world = nil
local folder = Instance.new("Folder")
folder.Name = "Scenery"
folder.Parent = workspace
local rgb = Color3.fromRGB
local C = World.CHUNK

-- tree recipes (metres). Foliage is layered cones/clumps: reads as voxel-stylised up close,
-- natural from the air.
local RECIPE = {
	spruce = function(M, _, V)
		M:mat("bark"):cyl(V(0, 0, 0), V(0, 2.6, 0), 0.36, 0.28, 8)
		M:mat("needle")
		for i, r in { { 1.7, 2.6, 3.4 }, { 4.0, 2.05, 3.0 }, { 6.1, 1.5, 3.0 } } do
			M:at(V(0, r[1], 0), { 2 * (i % 2), i * 40, 3 * (i % 3 - 1) }, function()
				-- fat cones with a rolled lower edge
				M:lathe(V(0, 0, 0), V(0, 1, 0), { { 0.1, 0.2 }, { -0.3, r[2] * 0.72 }, { -0.12, r[2] * 0.97 }, { 0.2, r[2] }, { 0.55, r[2] * 0.86 }, { r[3], 0.05 } }, 10)
			end)
		end
	end,
	birch = function(M, _, V) -- a lollipop
		M:mat("birch"):cyl(V(0, 0, 0), V(0.15, 4.4, 0.05), 0.24, 0.17, 8)
		M:mat("dark")
		for i = 1, 4 do
			M:box(V(0.03 * i, 0.8 * i, -0.2), V(0.2, 0.1, 0.06))
		end
		M:mat("leaf"):ball(V(0.1, 5.2, 0), 1.75, 2.1, 1.75, 10):ball(V(0.9, 4.3, 0.5), 0.95, 0.9, 0.95, 8):ball(V(-0.8, 4.4, -0.5), 1.05, 1.0, 1.05, 8)
	end,
	oak = function(M, _, V)
		M:mat("bark"):cyl(V(0, 0, 0), V(0, 0.7, 0), 0.8, 0.5, 9):cyl(V(0, 0.7, 0), V(0, 3.4, 0), 0.5, 0.42, 9)
		M:mat("leaf")
		for _, q in { { 0, 5.5, 0, 2.4 }, { 1.9, 4.5, 0.5, 1.7 }, { -1.8, 4.6, -0.6, 1.8 }, { 0.2, 4.3, -1.7, 1.5 }, { -0.3, 4.4, 1.8, 1.5 } } do
			M:ball(V(q[1], q[2], q[3]), q[4], q[4] * 0.86, q[4], 9)
		end
	end,
	shrub = function(M, _, V)
		M:mat("leaf")
		for _, b in { { 0, 0.3, 0, 0.6 }, { 0.5, 0.25, 0.2, 0.4 }, { -0.4, 0.2, -0.3, 0.45 } } do
			M:ball(V(b[1], b[2], b[3]), b[4], b[4] * 0.7, b[4], 6)
		end
	end,
	rock = function(M, _, V)
		M:mat("rock"):ball(V(0, 0.4, 0), 1.3, 0.85, 1.0, 6):ball(V(0.9, 0.2, 0.5), 0.7, 0.5, 0.6, 5)
	end,
}
RECIPE.spruceSnow = function(M, P, V)
	RECIPE.spruce(M, P, V)
	M:mat("needleSnow")
	for i, r in { { 2.6, 2.05, 2.8 }, { 4.75, 1.62, 2.5 }, { 6.8, 1.2, 2.5 } } do
		M:at(V(0, r[1], 0), { 2 * (i % 2), i * 40, 3 * (i % 3 - 1) }, function()
			M:lathe(V(0, 0, 0), V(0, 1, 0), { { 0, r[2] }, { 0.2, r[2] * 0.82 }, { r[3], 0.04 } }, 8)
		end)
	end
end

-- fair-weather clouds: heaps of balls, drifting round with whoever looks at them
local HEAP = {
	{ { 0, 0.5, 0, 3.2 }, { 3.4, 0, 0.4, 2.4 }, { -3.2, 0.1, -0.3, 2.6 }, { 1.4, 1.6, -0.6, 2.2 }, { -5.8, -0.3, 0.3, 1.6 }, { 5.9, -0.4, 0, 1.5 } },
	{ { 0, 0.3, 0, 2.6 }, { 2.7, 0, 0.8, 2.1 }, { -2.4, 0, 0.5, 1.9 }, { 0.6, 1.5, 0.2, 1.8 } },
	{ { 0, 0.6, 0, 2.9 }, { 3.6, 0.9, 0, 2.6 }, { 7, 0, 0.5, 2 }, { -3, 0, -0.4, 2.3 }, { -5.6, -0.2, 0.2, 1.6 }, { 1.8, 0, 1.8, 2.1 }, { 1.6, 2.4, -0.2, 1.9 } },
}
local sky, puffy = {}, nil
local SPAN = 7600
local function clouds(cam: Vector3)
	local n = if Settings.q().clouds then 26 else 12
	local color = rgb(255, 255, 255):Lerp(rgb(122, 128, 142), math.clamp(ViewFx.dim * 1.5, 0, 1))
	for i = #sky + 1, n do
		local prop = Factory.prop("cloud" .. i % 3, function(M, _, V)
			M:mat("rock")
			for _, q in HEAP[i % 3 + 1] do
				M:ball(V(q[1], q[2], q[3]), q[4], q[4] * 0.74, q[4], 10)
			end
		end)
		local s = 9 + World.hash(i, 3, 41) * 9
		local e = { x = World.hash(i, 1, 41) * SPAN, z = World.hash(i, 2, 41) * SPAN, y = 1050 + World.hash(i, 4, 41) * 520, r = CFrame.Angles(0, World.hash(i, 5, 41) * 6.28, 0), parts = {} }
		for k, q in prop do
			local part = q.part:Clone()
			part.Size *= s
			part.CastShadow, part.Material = false, Enum.Material.SmoothPlastic
			part.Parent = folder
			e.parts[k] = { part = part, offset = CFrame.new(q.offset.Position * s) * q.offset.Rotation }
		end
		sky[i] = e
	end
	local p, c = {}, {}
	local drift = workspace:GetServerTimeNow() % 86400 * 5
	for i, e in sky do
		local x = (e.x + drift - cam.X + SPAN / 2) % SPAN - SPAN / 2 + cam.X
		local z = (e.z + drift * 0.3 - cam.Z + SPAN / 2) % SPAN - SPAN / 2 + cam.Z
		local at = CFrame.new(x, if i <= n then e.y else -5000, z) * e.r
		for _, q in e.parts do
			if puffy ~= color then
				q.part.Color = color
			end
			table.insert(p, q.part)
			table.insert(c, at * q.offset)
		end
	end
	puffy = color
	workspace:BulkMoveTo(p, c, Enum.BulkMoveMode.FireCFrameChanged)
end

local function leafy(k: string): Color3
	local c = Style.LEAF[k]
	return rgb(c[1], c[2], c[3])
end
local chunks = {} -- [key] = {trees = {[id]=entry}, level}
local felled = {}
local falling = {}
local shown = 0

local function key(cx, cz)
	return cx * 65536 + cz
end

local function grow(chunk)
	chunk.items = {}
	local biome = N.world.def.biome
	local shade = Settings.q().treeShadow
	local p, c = {}, {}
	for _, t in chunk.list do
		if not felled[t.id] then
			local prop = Factory.prop("tree_" .. t.kind, RECIPE[t.kind])
			local cf = CFrame.new(t.x, t.y, t.z) * CFrame.Angles(0, t.yaw, 0)
			local e = { parts = {}, cf = cf, t = t }
			for i, q in prop do
				local part = q.part:Clone()
				part.Size *= t.s
				part.CastShadow = shade and q.mat ~= "dark"
				if q.mat == "leaf" or q.mat == "needle" then
					local base = leafy(if q.mat == "needle" and biome ~= "alpine" and biome ~= "snow" then "needle" else biome)
					part.Color = base:Lerp(rgb(214, 206, 84), (t.s * 7.3 % 1) * 0.26):Lerp(rgb(24, 70, 60), (t.yaw * 3.1 % 1) * 0.18)
				end
				local o = CFrame.new(q.offset.Position * t.s) * q.offset.Rotation
				e.parts[i] = { part = part, offset = o }
				table.insert(p, part)
				table.insert(c, cf * o)
				part.Parent = chunk.folder
			end
			shown += #e.parts
			chunk.items[t.id] = e
		end
	end
	if #p > 0 then
		workspace:BulkMoveTo(p, c, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function drop(k)
	local ch = chunks[k]
	if ch then
		for _, e in ch.items or {} do
			shown -= #e.parts
		end
		ch.folder:Destroy()
		chunks[k] = nil
	end
end

local cursor = 0
local offsets = {}
for dx = -8, 8 do
	for dz = -8, 8 do
		table.insert(offsets, { dx, dz, dx * dx + dz * dz })
	end
end
table.sort(offsets, function(a, b)
	return a[3] < b[3]
end)

function N.load(id: string)
	for k in chunks do
		drop(k)
	end
	table.clear(felled)
	table.clear(falling)
	N.world = World.new(id)
	cursor = 0
	N.horizon()
end

function N.fell(list)
	for _, f in list do
		local id, deg = f[1], f[2]
		felled[id] = true
		for _, ch in chunks do
			local e = ch.items and ch.items[id]
			if e then
				ch.items[id] = nil
				shown -= #e.parts
				table.insert(falling, { e = e, t = 0, axis = Vector3.new(math.cos(math.rad(deg)), 0, -math.sin(math.rad(deg))) })
			end
		end
	end
end
function N.felled(ids)
	for _, id in ids do
		felled[id] = true
	end
end

-- called every frame with the camera position
function N.update(dt: number, cam: Vector3)
	local w = N.world
	if not w then
		return
	end
	local budget = Settings.q().trees
	local range = math.clamp(math.sqrt(budget) * 36, 480, 1800)
	local cx, cz = math.floor(cam.X / C), math.floor(cam.Z / C)
	-- one chunk of work per frame keeps this invisible in the profiler
	for _ = 1, if w.voxel then 0 else 14 do
		cursor = cursor % #offsets + 1
		local o = offsets[cursor]
		if o[3] * C * C < range * range then
			local x, z = cx + o[1], cz + o[2]
			local k = key(x, z)
			if not chunks[k] and shown < budget * 3 and math.abs(x * C) < Config.MAP_HALF and math.abs(z * C) < Config.MAP_HALF then
				local f = Instance.new("Folder")
				local ch = { folder = f, list = w:scatter(x, z), x = x, z = z }
				chunks[k] = ch
				grow(ch)
				f.Parent = folder
				break
			end
		end
	end
	N.sweep = (N.sweep or 0) + dt
	if N.sweep > 0.5 then
		N.sweep = 0
		clouds(cam)
		for k, ch in chunks do
			local dx, dz = (ch.x + 0.5) * C - cam.X, (ch.z + 0.5) * C - cam.Z
			if dx * dx + dz * dz > (range + 330) ^ 2 then
				drop(k)
			end
		end
	end
	-- toppling trees accelerate like a pendulum, then sink away
	for i = #falling, 1, -1 do
		local f = falling[i]
		f.t += dt
		local a = math.min(math.rad(88), 0.42 * (math.exp(f.t * 2.1) - 1) * 0.35)
		local sink = math.max(0, f.t - 6) * 1.2
		local cf = CFrame.new(0, -sink, 0) * CFrame.new(f.e.cf.Position) * CFrame.fromAxisAngle(f.axis, a) * f.e.cf.Rotation
		local gone = f.t > 10
		for _, p in f.e.parts do
			if gone then
				p.part:Destroy()
			else
				p.part.CFrame = cf * p.offset
			end
		end
		if gone then
			table.remove(falling, i)
		end
	end
	N.spin = ((N.spin or 0) + dt * 0.7) % (math.pi * 2)
	for _, p in CollectionService:GetTagged("RadarDish") do
		local base = p:GetAttribute("Base")
		if not base then
			base = p.CFrame
			p:SetAttribute("Base", base)
		end
		p.CFrame = CFrame.new(base.Position) * CFrame.Angles(0, N.spin, 0) * base.Rotation
	end
end

local ringParts = {}
local function tone(c): Color3
	return rgb(c[1], c[2], c[3])
end
-- A quarter of the battlefield as one coarse coloured mesh lying just under the real ground.
-- Terrain only has to stream in around the player; pilots still see land to the horizon.
local STEP = 112
local function inner(quarter: number)
	local w = N.world
	local em = AssetService:CreateEditableMesh()
	if not em then
		return
	end
	local H = Config.MAP_HALF
	local n = H // STEP
	local ox, oz = if quarter % 2 == 0 then -H else 0, if quarter < 2 then -H else 0
	local hs, row = {}, n + 3
	for i = -1, n + 1 do
		for j = -1, n + 1 do
			hs[(i + 1) * row + j + 1] = (w:height(ox + i * STEP, oz + j * STEP))
		end
		if i % 6 == 0 then
			task.wait()
		end
	end
	local pos, nrm, col, faces = {}, {}, {}, {}
	local lo, hi = Vector3.one * 1e9, Vector3.one * -1e9
	local water = tone(Style.WATER)
	local palette = Style.ground(w.def.biome)
	for i = 0, n do
		for j = 0, n do
			local k = (i + 1) * row + j + 1
			local h = hs[k]
			local x, z = ox + i * STEP, oz + j * STEP
			local low = math.min(h, hs[k - 1], hs[k + 1], hs[k - row], hs[k + row], (h + hs[k - row - 1]) / 2, (h + hs[k + row + 1]) / 2, (h + hs[k - row + 1]) / 2, (h + hs[k + row - 1]) / 2)
			local wet = h < w.sea
			local p = Vector3.new(x, if wet then w.sea - 3 else math.max(low - 7, w.sea - 3), z)
			lo, hi = lo:Min(p), hi:Max(p)
			local gx, gz = (hs[k + row] - hs[k - row]) / (2 * STEP), (hs[k + 1] - hs[k - 1]) / (2 * STEP)
			table.insert(pos, p)
			table.insert(nrm, if wet then Vector3.yAxis else Vector3.new(-gx, 1, -gz).Unit)
			table.insert(col, if wet then water else tone(palette[w:material(x, z, h, math.sqrt(gx * gx + gz * gz), 0, 0)] or palette.Grass))
			if i < n and j < n then
				local a = i * (n + 1) + j + 1
				local b = a + n + 1
				table.insert(faces, { a, a + 1, b })
				table.insert(faces, { b, a + 1, b + 1 })
			end
		end
		if i % 6 == 0 then
			task.wait()
		end
	end
	local function map(t)
		local out = table.create(#faces)
		for i, f in faces do
			out[i] = { t[f[1]], t[f[2]], t[f[3]] }
		end
		return out
	end
	local f = em:BatchAdd(Enum.MeshAttribute.Face, map(em:BatchAdd(Enum.MeshAttribute.Vertex, pos)))
	em:BatchSetFaceAttributes(f, map(em:BatchAdd(Enum.MeshAttribute.Normal, nrm)))
	em:BatchSetFaceAttributes(f, map(em:BatchAdd(Enum.MeshAttribute.Color, col)))
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(em), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
	part.Name = "FarGround"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Material, part.Color = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1)
	part.CFrame = CFrame.new((lo + hi) / 2)
	if N.world ~= w then
		part:Destroy()
		return
	end
	part.Parent = folder
	table.insert(ringParts, part)
end

-- distant land: one coarse ring mesh out to 30k studs so the world never ends at a cliff
function N.horizon()
	for _, p in ringParts do
		p:Destroy()
	end
	table.clear(ringParts)
	if N.world.voxel then
		return -- the server has built what lies round a block map
	end
	Factory.probe()
	if not Factory.meshes then
		return
	end
	local w = N.world
	local seg = Settings.q().horizon * 4
	local H = Config.MAP_HALF
	local radii = { 0.985, 1.06, 1.18, 1.36, 1.62, 2.0, 2.6, 3.5, 4.8 }
	local function build(sector: number)
		local em = AssetService:CreateEditableMesh()
		if not em then
			return
		end
		local pos, nrm, uv, ids = {}, {}, {}, {}
		local a0, a1 = sector / 4 * seg, (sector + 1) / 4 * seg
		local lo, hi = Vector3.one * 1e9, Vector3.one * -1e9
		local cols = a1 - a0 + 1
		for ri, r in radii do
			for a = a0, a1 do
				-- walk a square so the inner edge meets the terrain border exactly
				local t = a / seg * 4
				local side = math.floor(t) % 4
				local f = (t % 1) * 2 - 1
				local x, z
				if side == 0 then
					x, z = f, -1
				elseif side == 1 then
					x, z = 1, f
				elseif side == 2 then
					x, z = -f, 1
				else
					x, z = -1, -f
				end
				x, z = x * H * r, z * H * r
				local y = w:ground(x, z) - (if ri == 1 then 9 else 0)
				local sea = w.sea - 1.5
				y = math.max(y, sea)
				local p = Vector3.new(x, y, z)
				lo, hi = lo:Min(p), hi:Max(p)
				table.insert(pos, p)
				local hx = math.max((w:ground(x + 60, z)), sea) - math.max((w:ground(x - 60, z)), sea)
				local hz = math.max((w:ground(x, z + 60)), sea) - math.max((w:ground(x, z - 60)), sea)
				table.insert(nrm, Vector3.new(-hx, 120, -hz).Unit)
				table.insert(uv, Vector2.new(x / 400, z / 400))
			end
			task.wait()
		end
		for ri = 0, #radii - 2 do
			for a = 0, cols - 2 do
				local p, q = ri * cols + a + 1, (ri + 1) * cols + a + 1
				-- keep counter-clockwise from above
				table.insert(ids, { p, q + 1, q })
				table.insert(ids, { p, p + 1, q + 1 })
			end
		end
		local v = em:BatchAdd(Enum.MeshAttribute.Vertex, pos)
		local nn = em:BatchAdd(Enum.MeshAttribute.Normal, nrm)
		local function map(t)
			local out = {}
			for i, f in ids do
				out[i] = { t[f[1]], t[f[2]], t[f[3]] }
			end
			return out
		end
		local a, b, c = pos[ids[1][1]], pos[ids[1][2]], pos[ids[1][3]]
		if (b - a):Cross(c - a).Y < 0 then
			for _, f in ids do
				f[2], f[3] = f[3], f[2]
			end
		end
		local faces = em:BatchAdd(Enum.MeshAttribute.Face, map(v))
		em:BatchSetFaceAttributes(faces, map(nn))
		local part = AssetService:CreateMeshPartAsync(Content.fromObject(em), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		local biome = w.def.biome
		local g = Style.ground(biome)
		part.Material = Enum.Material.SmoothPlastic
		part.Color = tone(if biome == "snow" then g.Snow elseif biome == "desert" then g.Sand elseif biome == "alpine" then g.Rock else g.LeafyGrass)
		part.CFrame = CFrame.new((lo + hi) / 2)
		part.Parent = folder
		table.insert(ringParts, part)
		if N.world ~= w then
			part:Destroy()
		end
	end
	task.spawn(function()
		for s = 0, 7 do
			local ok, err = pcall(if s < 4 then build else inner, s % 4)
			if not ok then
				warn("[Steel Horizon] horizon: " .. tostring(err))
				return
			end
		end
		-- open sea past the shoreline
		if w.sea > -60 then
			for sx = -1, 1 do
				for sz = -1, 1 do
					if sx ~= 0 or sz ~= 0 then
						for i = 0, 3 do
							local p = Instance.new("Part")
							p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
							p.Material = Enum.Material.SmoothPlastic
							p.Color, p.Reflectance = tone(Style.WATER), 0.12
							p.Size = Vector3.new(2048, 1, 2048)
							p.Position = Vector3.new(sx * (H + 1024) + (if sx == 0 then (i % 2 - 0.5) * 4096 else 0), w.sea - 0.9, sz * (H + 1024) + (if sz == 0 then (i % 2 - 0.5) * 4096 else 0))
							p.Parent = folder
							table.insert(ringParts, p)
						end
					end
				end
			end
		end
	end)
end

return N
