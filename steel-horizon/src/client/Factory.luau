--!nonstrict
--!native
-- Turns procedural geometry into MeshParts with painted PBR textures. Work is queued and
-- time-sliced, results are cached as templates and cloned per vehicle.
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Mesh = require(Shared.Geometry.Mesh)
local Mats = require(Shared.Geometry.Materials)
local Livery = require(Shared.Geometry.Livery)
local Registry = require(Shared.Models.Registry)
local Schemes = require(Shared.Models.Schemes)
local Parts = require(Shared.Models.Parts)
local Settings = require(script.Parent.Settings)
local S = Config.STUDS_PER_M
local F = {}
F.meshes = true -- false once the Mesh API turns out to be unavailable
local worked = false
F.boost = false -- loading screens may spend more time per frame

local slice = 0
local function breathe()
	if os.clock() - slice > (if F.boost then 0.02 else 0.0025) then
		task.wait()
		slice = os.clock()
	end
end

Mesh.pause = breathe

local function dress(part, matName: string)
	local m = Mats[matName] or Mats.metal
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Material = Enum.Material[m[4]]
	part.Color = Color3.fromRGB(m[1], m[2], m[3])
	part.Transparency, part.Reflectance = m[5], m[6]
	part.CastShadow = m[5] == 0 and m[4] ~= "Neon"
	part.Name = matName
end

local function triples(ids, idx)
	local out = table.create(#idx // 3)
	for i = 1, #idx, 3 do
		out[#out + 1] = { ids[idx[i]], ids[idx[i + 1]], ids[idx[i + 2]] }
	end
	return out
end

local function meshPart(geo)
	local em = AssetService:CreateEditableMesh()
	if not em then
		error("editable memory exhausted")
	end
	local n = #geo.pos
	local pos, nrm, uv = table.create(n), table.create(n), table.create(n)
	for i = 1, n do
		pos[i] = geo.pos[i] * S
		nrm[i] = geo.nrm[i]
		uv[i] = Vector2.new(geo.uv[i][1], geo.uv[i][2])
	end
	local v = em:BatchAdd(Enum.MeshAttribute.Vertex, pos)
	local faces = em:BatchAdd(Enum.MeshAttribute.Face, triples(v, geo.idx))
	em:BatchSetFaceAttributes(faces, triples(em:BatchAdd(Enum.MeshAttribute.Normal, nrm), geo.idx))
	em:BatchSetFaceAttributes(faces, triples(em:BatchAdd(Enum.MeshAttribute.UV, uv), geo.idx))
	local content = Content.fromObject(em)
	local ok, result, baked = pcall(function()
		return AssetService:CreateDataModelContentAsync(content)
	end)
	local opaque = ok and result == Enum.CreateContentResult.Success
	local part = AssetService:CreateMeshPartAsync(if opaque then baked else content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
	if opaque then
		em:Destroy() -- hands the editable budget back
	end
	return part
end

-- last-resort rendering when Mesh APIs are switched off: the largest triangles as wedges
local function wedges(geo, matName, limit)
	local out = {}
	local tris = {}
	for i = 1, #geo.idx, 3 do
		local a, b, c = geo.pos[geo.idx[i]] * S, geo.pos[geo.idx[i + 1]] * S, geo.pos[geo.idx[i + 2]] * S
		table.insert(tris, { a, b, c, (b - a):Cross(c - a).Magnitude })
	end
	table.sort(tris, function(p, q)
		return p[4] > q[4]
	end)
	for i = 1, math.min(#tris, limit) do
		local a, b, c = tris[i][1], tris[i][2], tris[i][3]
		local ab, ac, bc = b - a, c - a, c - b
		local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
		if abd > acd and abd > bcd then
			c, a = a, c
		elseif acd > bcd and acd > abd then
			a, b = b, a
		end
		ab, ac, bc = b - a, c - a, c - b
		local right = ac:Cross(ab)
		if right.Magnitude > 1e-4 then
			right = right.Unit
			local up = bc:Cross(right).Unit
			local back = bc.Unit
			local h = math.abs(ab:Dot(up))
			for k = 1, 2 do
				local w = Instance.new("WedgePart")
				local len = math.abs((if k == 1 then ab else ac):Dot(back))
				w.Size = Vector3.new(0.05, math.max(h, 0.05), math.max(len, 0.05))
				dress(w, matName)
				local cf = if k == 1 then CFrame.fromMatrix((a + b) / 2, right, up, back) else CFrame.fromMatrix((a + c) / 2, -right, up, -back)
				table.insert(out, { w, cf })
			end
		end
	end
	return out
end

-- {{part, offset CFrame}...} for one geometry block
function F.pieces(geo, matName: string, limit: number?)
	if F.meshes then
		local ok, part = pcall(meshPart, geo)
		if ok and part then
			dress(part, matName)
			local c = (geo.min + geo.max) / 2 * S
			worked = true
			return { { part, CFrame.new(c.X, c.Y, c.Z) } }
		end
		F.reason = tostring(part)
		if not worked then -- a failure after earlier successes is this one mesh, not the whole API
			F.meshes = false
			warn("[Steel Horizon] Mesh API unavailable, using simplified models: " .. F.reason)
		end
	end
	return wedges(geo, matName, limit or 40)
end

-- textures ------------------------------------------------------------------------
local function image(buf, size: number)
	local img = AssetService:CreateEditableImage({ Size = Vector2.new(size, size) })
	if not img then
		error("editable image memory exhausted")
	end
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(size, size), buf)
	local content = Content.fromObject(img)
	local ok, result, baked = pcall(function()
		return AssetService:CreateDataModelContentAsync(content)
	end)
	if ok and result == Enum.CreateContentResult.Success then
		img:Destroy()
		return baked
	end
	return content
end

local function channel(src, size: number, ch: number)
	-- half-resolution greyscale copy of one channel
	local h = size // 2
	local out = buffer.create(h * h * 4)
	for y = 0, h - 1 do
		for x = 0, h - 1 do
			local v = buffer.readu8(src, ((y * 2) * size + x * 2) * 4 + ch)
			buffer.writeu32(out, (y * h + x) * 4, 0xFF000000 + v * 0x010101)
		end
		if y % 32 == 0 then
			breathe()
		end
	end
	return out, h
end

local function skin(id: string, team: string, bounds, size: number)
	local t = Livery.paint(bounds, Schemes[id], size, Config.TEAMS[team].paint, breathe)
	local r, rs = channel(t.rough, size, 0)
	local m, ms = channel(t.rough, size, 1)
	local maps = { ColorMap = image(t.color, size), RoughnessMap = image(r, rs), MetalnessMap = image(m, ms) }
	if size > 256 then -- panel lines are invisible at the smallest size, so save the memory
		maps.NormalMap = image(t.normal, size)
	end
	return AssetService:CreateSurfaceAppearanceAsync(maps)
end

-- vehicle templates ------------------------------------------------------------------
local cache, queue = {}, {}
local running = false

local function build(t)
	slice = os.clock()
	local model = Registry.get(t.id, Settings.q().detail)
	breathe()
	t.model = model
	local base = Schemes[t.id].base
	local nodes = {}
	local index = {}
	for i, name in model.order do
		index[name] = i
	end
	for i, name in model.order do
		local n = model.nodes[name]
		local node = { name = name, pivot = Vector3.new(n.pivot.x, n.pivot.y, n.pivot.z) * S, axis = Vector3.new(n.axis.x, n.axis.y, n.axis.z), parent = n.parent and index[n.parent] or 0, gear = n.gear, spin = n.spin, parts = {} }
		for mat, geo in n.meshes do
			local ext = (geo.max - geo.min) * S
			local span = math.max(ext.x, ext.y, ext.z)
			for _, piece in F.pieces(geo, mat, if mat == "body" and name == "hull" then 260 else 14) do
				if mat == "body" or mat == "era" then
					piece[1].Color = Color3.fromRGB(base[1], base[2], base[3])
				end
				if span < 1.6 then
					piece[1].CastShadow = false
				end
				table.insert(node.parts, { part = piece[1], offset = piece[2], mat = mat, small = span < 5 or mat == "cockpit" or mat == "screen" or name == "pilot" })
			end
			breathe()
		end
		nodes[i] = node
	end
	t.nodes, t.index, t.attach, t.tracks, t.bounds = nodes, index, model.attach, model.tracks, model.bounds
	t.ready = true
	for _, f in t.waiting do
		task.spawn(f, t)
	end
	table.clear(t.waiting)
end

local function paint(t)
	if not F.meshes then
		return
	end
	local tex = Settings.q().tex
	local size = if t.big then tex else math.max(256, tex // 2)
	if t.size and t.size >= size then
		return
	end
	t.size = size
	local ok, sa = pcall(skin, t.id, t.team, t.bounds, size)
	if ok and sa then
		if t.skin then
			t.skin:Destroy()
		end
		t.skin = sa
		for _, f in t.skinned do
			f(sa)
		end
	else
		warn("[Steel Horizon] livery fell back to flat paint: " .. tostring(sa))
	end
end

local function work()
	running = true
	while #queue > 0 do
		local best, at = -1e9, 1
		for i, t in queue do
			local p = t.priority + (if t.ready and not t.big then -50 else 0)
			if p > best then
				best, at = p, i
			end
		end
		local t = queue[at]
		if not t.ready then
			local ok, err = pcall(build, t)
			if not ok then
				warn("[Steel Horizon] " .. t.id .. ": " .. tostring(err))
				table.remove(queue, at)
			end
		else
			table.remove(queue, at)
			paint(t)
		end
		task.wait()
	end
	running = false
end

-- templates nobody is using are dropped, oldest first, so a long session cannot fill memory
local KEEP = if Settings.touch then 8 else 16
local function evict()
	local idle = {}
	for key, t in cache do
		if t.ready and t.users == 0 and not table.find(queue, t) then
			table.insert(idle, { key = key, t = t })
		end
	end
	table.sort(idle, function(a, b)
		return a.t.used > b.t.used
	end)
	for i = KEEP + 1, #idle do
		local t = idle[i].t
		cache[idle[i].key] = nil
		for _, n in t.nodes do
			for _, q in n.parts do
				q.part:Destroy()
			end
		end
		if t.skin then
			t.skin:Destroy()
		end
	end
end
function F.release(t)
	t.users -= 1
	t.used = os.clock()
	if t.users == 0 then
		evict()
	end
end
-- full-resolution paint for the machine you are looking at; everyone else's uses half
function F.sharpen(t)
	if not t.big then
		t.big = true
		t.priority = math.max(t.priority, 20)
		if t.ready and not table.find(queue, t) then
			table.insert(queue, t)
			if not running then
				task.spawn(work)
			end
		end
	end
end

-- Requests a template and counts as a user until F.release. onReady fires when geometry
-- exists; t.skin arrives later.
function F.vehicle(id: string, team: string, priority: number?, onReady)
	local key = id .. "|" .. team
	local t = cache[key]
	if not t then
		t = { id = id, team = team, priority = priority or 0, waiting = {}, skinned = {}, users = 0, used = 0 }
		cache[key] = t
		table.insert(queue, t)
	else
		t.priority = math.max(t.priority, priority or 0)
	end
	t.users += 1
	t.used = os.clock()
	if onReady then
		if t.ready then
			onReady(t)
		else
			table.insert(t.waiting, onReady)
		end
	end
	if not running then
		task.spawn(work)
	end
	return t
end

function F.pending(): number
	return #queue
end

-- small shared props (missiles, bombs, flames, trees...) built once from a recipe
local props = {}
function F.prop(key: string, recipe, colors)
	local p = props[key]
	if not p then
		slice = os.clock()
		local M = Mesh.new()
		recipe(M, Parts, Mesh.V)
		local g = M:finish()
		p = {}
		for _, name in g.order do
			for mat, geo in g.nodes[name].meshes do
				for _, piece in F.pieces(geo, mat, 24) do
					if colors and colors[mat] then
						piece[1].Color = colors[mat]
					end
					table.insert(p, { part = piece[1], offset = piece[2], mat = mat })
				end
			end
		end
		props[key] = p
	end
	return p
end

function F.clone(prop, parent)
	local out = {}
	for i, q in prop do
		local part = q.part:Clone()
		part.Parent = parent
		out[i] = { part = part, offset = q.offset }
	end
	return out
end

return F
