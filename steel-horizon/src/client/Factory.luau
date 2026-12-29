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
local Style = require(Shared.Style)
local Livery = require(Shared.Geometry.Livery)
local Registry = require(Shared.Models.Registry)
local Schemes = require(Shared.Models.Schemes)
local Parts = require(Shared.Models.Parts)
local Gear = require(Shared.Defs.Gear)
local Settings = require(script.Parent.Settings)
local Solids = require(script.Parent.Solids)
local S = Config.STUDS_PER_M
local F = {}
F.meshes = true -- false once the Mesh API turns out to be unavailable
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
	local mid = (geo.min + geo.max) / 2 -- centred on its own bounding box, as parts are
	for i = 1, n do
		pos[i] = (geo.pos[i] - mid) * S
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

-- Tries the Mesh API once, on a throwaway triangle, before anything real is built. Published
-- games have it off until the owner allows it, and then everything is made of solid parts.
local probed = false
local function probe()
	if probed then
		return
	end
	probed = true
	local V = Mesh.V
	local n = V(0, 0, 1)
	local ok, part = pcall(meshPart, { pos = { V(0, 0, 0), V(1, 0, 0), V(0, 1, 0) }, nrm = { n, n, n }, uv = { { 0, 0 }, { 1, 0 }, { 0, 1 } }, idx = { 1, 2, 3 }, min = V(0, 0, 0), max = V(1, 1, 0) })
	if ok and part then
		part:Destroy()
	else
		F.reason = tostring(part)
		F.meshes = false
		Mesh.simple = true
		warn("[Steel Horizon] Mesh API unavailable, building vehicles from parts. Turn on Experience Settings > Security > Allow Mesh / Image APIs for the detailed models. (" .. F.reason .. ")")
	end
end
F.probe = probe

local function piece(geo, matName: string)
	local part
	for attempt = 1, 3 do -- creation can fail for a moment while memory is handed back
		local ok, result = pcall(meshPart, geo)
		if ok and result then
			part = result
			break
		end
		F.reason = tostring(result)
		task.wait(0.2 * attempt)
	end
	if not part then
		warn("[Steel Horizon] one mesh failed: " .. F.reason)
		return nil
	end
	dress(part, matName)
	local c = (geo.min + geo.max) / 2 * S
	return part, CFrame.new(c.x, c.y, c.z)
end

-- every node's geometry as {part, offset} pairs, whichever way it has to be built
local function nodeParts(n, tint)
	local out = {}
	if n.solids then
		local back = CFrame.new(-n.pivot.x * S, -n.pivot.y * S, -n.pivot.z * S)
		for mat, list in n.solids do
			local root, at = Solids.build(list, function(p)
				dress(p, mat)
			end, if mat == "body" or mat == "era" then tint else nil)
			if root then
				table.insert(out, { part = root, offset = back * (at :: CFrame), mat = mat, span = 99 })
			end
			breathe()
		end
	else
		for mat, geo in n.meshes do
			local part, at = piece(geo, mat)
			if part then
				local ext = (geo.max - geo.min) * S
				table.insert(out, { part = part, offset = at, mat = mat, span = math.max(ext.x, ext.y, ext.z) })
			end
			breathe()
		end
	end
	return out
end

-- colour and transparency reach the parts welded underneath as well
function F.each(part, fn)
	fn(part)
	if Mesh.simple then
		for _, c in part:GetChildren() do
			if c:IsA("BasePart") then
				fn(c)
			end
		end
	end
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

-- the vehicle's own scheme, or a paint from the armoury laid over it
local coats = {}
local function scheme(id: string, coat: string?)
	local it = coat and Gear.ITEMS["paint:" .. coat]
	if not it then
		return Schemes[id]
	end
	local key = id .. "|" .. (coat :: string)
	if not coats[key] then
		local s = table.clone(Schemes[id])
		s.base, s.pixel = it.base, nil
		s.patches = {}
		for i, c in it.patches do
			s.patches[i] = { c, 0.06 + (i - 1) * 0.24, 0.26 + (i - 1) * 0.06 }
		end
		coats[key] = s
	end
	return coats[key]
end
F.scheme = scheme

local function skin(id: string, team: string, bounds, size: number, coat: string?)
	local t = Livery.paint(bounds, scheme(id, coat), size, Config.TEAMS[team].paint, breathe)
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
	probe()
	slice = os.clock()
	local model = Registry.get(t.id, if Mesh.simple then 0.45 else Settings.q().detail)
	breathe()
	t.model = model
	local own = scheme(t.id, t.coat)
	local base = own.base
	local tint
	if Mesh.simple then
		-- each panel takes its colour from a small copy of the real camouflage
		local clean = table.clone(own)
		clean.stars, clean.numbers, clean.panel = nil, nil, 0
		local size = 128
		local buf = Livery.paint(model.bounds, clean, size, Config.TEAMS[t.team].paint, breathe).color
		tint = function(p, n)
			local u, v = Livery.at(model.bounds, p, n)
			local o = (math.clamp(math.floor(v * size), 0, size - 1) * size + math.clamp(math.floor(u * size), 0, size - 1)) * 4
			return Color3.fromRGB(buffer.readu8(buf, o), buffer.readu8(buf, o + 1), buffer.readu8(buf, o + 2))
		end
	end
	local nodes = {}
	local index = {}
	for i, name in model.order do
		index[name] = i
	end
	for i, name in model.order do
		local n = model.nodes[name]
		local node = { name = name, pivot = Vector3.new(n.pivot.x, n.pivot.y, n.pivot.z) * S, axis = Vector3.new(n.axis.x, n.axis.y, n.axis.z), parent = n.parent and index[n.parent] or 0, gear = n.gear, spin = n.spin, parts = {} }
		for _, q in nodeParts(n, tint) do
			if not tint and (q.mat == "body" or q.mat == "era") then
				q.part.Color = Style.color(base[1], base[2], base[3])
			end
			if q.span < 1.6 then
				q.part.CastShadow = false
			end
			q.small = q.span < 5 or q.mat == "cockpit" or q.mat == "screen" or name == "pilot" or (tint ~= nil and q.mat ~= "body" and name == "hull")
			table.insert(node.parts, q)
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
	local ok, sa = pcall(skin, t.id, t.team, t.bounds, size, t.coat)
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
function F.vehicle(id: string, team: string, priority: number?, onReady, coat: string?)
	coat = if coat and Gear.ITEMS["paint:" .. coat] then coat else nil
	local key = id .. "|" .. team .. "|" .. (coat or "")
	local t = cache[key]
	if not t then
		t = { id = id, team = team, coat = coat, priority = priority or 0, waiting = {}, skinned = {}, users = 0, used = 0 }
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
local guns = {} -- weapon templates, oldest first: there are thousands of combinations
local GUNS = if Settings.touch then 24 else 60
function F.has(key: string): boolean
	return props[key] ~= nil
end
local making = {}
function F.prop(key: string, recipe, colors)
	while making[key] do
		task.wait()
	end
	local p = props[key]
	if not p then
		making[key] = true
		probe()
		slice = os.clock()
		local M = Mesh.new()
		recipe(M, Parts, Mesh.V)
		local g = M:finish()
		p = {}
		for _, name in g.order do
			for _, q in nodeParts(g.nodes[name]) do
				local tone = colors and colors[q.mat]
				if tone then
					F.each(q.part, function(c)
						if type(tone) == "table" then -- a weapon skin: {colour, material}
							c.Color = tone[1]
							if tone[2] then
								c.Material = tone[2]
							end
						else
							c.Color = tone
						end
					end)
				end
				q.node = name
				table.insert(p, q)
			end
		end
		props[key] = p
		making[key] = nil
		if string.match(key, "^[ft]p_") then
			table.insert(guns, key)
			if #guns > GUNS then
				local old = table.remove(guns, 1) :: string
				for _, q in props[old] do
					q.part:Destroy()
				end
				props[old] = nil
			end
		end
	end
	return p
end

function F.clone(prop, parent)
	local out = {}
	for i, q in prop do
		local part = q.part:Clone()
		part.Parent = parent
		out[i] = { part = part, offset = q.offset, node = q.node }
	end
	return out
end

return F
