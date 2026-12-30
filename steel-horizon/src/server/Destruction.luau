--!nonstrict
--!native
-- Environmental destruction. A wall is one part until something hits it; then it is cut into
-- small blocks, the blocks inside the hole fly off and the rest is joined up again into as few
-- parts as possible. What no longer rests on anything falls, and a storey that has lost most of
-- its walls brings down everything above it. Also windows, fuel tanks that cook off, felled
-- trees and shell craters. The flying pieces are simulated on clients; the server only decides
-- what broke.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Net = require(Shared.Net)
local World = require(Shared.World.World)
local Blocks = require(Shared.Voxel.Blocks)
local Mesher = require(Shared.Voxel.Mesher)
local Support = require(Shared.Voxel.Support)
local Block = require(Shared.Voxel.Settings)
local Builder = require(script.Parent.MapBuilder)
local floor, max, min, clamp, abs = math.floor, math.max, math.min, math.clamp, math.abs
local V3, CF = Vector3.new, CFrame.new
local D = {}

local CELL = 1.6 -- edge of a block, in studs
local MANY, LIMIT = 2500, 5000 -- extra parts on the map from which blocks get coarser, and from which nothing is cut any more
local WHOLE = { glass = true, lamp = true, fuel = true } -- breaks as one thing

D.felled = {} -- [tree id] = true
D.touched = false -- has anything been damaged since the theatre was built
D.pieces = 0 -- parts made by cutting, less those destroyed since
local broken = {}
local felledQueue = {}
local chunkCache = {}
local shaken = {} -- [building] = when to see what still stands
local craters = 0
D.onFuel = nil

function D.reset()
	table.clear(D.felled)
	table.clear(broken)
	table.clear(felledQueue)
	table.clear(chunkCache)
	table.clear(shaken)
	table.clear(D.worn)
	table.clear(D.undermined)
	D.broke = 0
	craters = 0
	D.pieces = 0
	D.touched = false
end

D.worn = {} -- block maps: [index of a block] = damage it has taken
D.undermined = {} -- blocks beside a hole, to see whether they still rest on something
D.broke = 0 -- blocks gone since the map was built

local function bulk(size: Vector3): number
	return size.X * size.Y * size.Z
end
local function debris(cf: CFrame, size: Vector3, part, force)
	if #broken < 90 then
		local c = part.Color
		table.insert(broken, { cf, size, Color3.new(c.R, c.G, c.B), part.Material.Name, force })
	end
end

-- what stands on what ---------------------------------------------------------------------------
-- every part of a building as a box in the building's own axes
local function boxes(b)
	local inv = b.cf:Inverse()
	local list = {}
	for _, fl in b.floors do
		for part in fl.parts do
			local cf = inv * part.CFrame
			local h, r, u, l, p = part.Size / 2, cf.RightVector, cf.UpVector, cf.LookVector, cf.Position
			table.insert(list, {
				part = part, x = p.X, y = p.Y, z = p.Z,
				hx = abs(r.X) * h.X + abs(u.X) * h.Y + abs(l.X) * h.Z,
				hy = abs(r.Y) * h.X + abs(u.Y) * h.Y + abs(l.Y) * h.Z,
				hz = abs(r.Z) * h.X + abs(u.Z) * h.Y + abs(l.Z) * h.Z,
			})
		end
	end
	return list
end
-- the ones with nothing under them: not joined to the foundations through other parts
local function hanging(b)
	local open, rest = {}, {}
	local list = boxes(b)
	if not b.low then
		b.low = 1e9
		for _, e in list do
			b.low = min(b.low, e.y - e.hy)
		end
	end
	for _, e in list do
		local kind = Builder.parts[e.part].kind
		e.bears = kind ~= "glass" and kind ~= "lamp"
		table.insert(if e.y - e.hy < b.low + 1.5 or kind == "solid" then open else rest, e)
	end
	while #open > 0 and #rest > 0 do
		local e = table.remove(open)
		if e.bears then
			for i = #rest, 1, -1 do
				local o = rest[i]
				if abs(o.x - e.x) < o.hx + e.hx + 0.35 and abs(o.y - e.y) < o.hy + e.hy + 0.35 and abs(o.z - e.z) < o.hz + e.hz + 0.35 then
					table.insert(open, o)
					rest[i] = rest[#rest]
					rest[#rest] = nil
				end
			end
		end
	end
	return rest
end
-- before the first scratch: remember what never rested on anything (awnings, lettering)
local function touch(b)
	if b.built then
		return
	end
	if not b.loose then
		b.loose = {}
		for _, e in hanging(b) do
			b.loose[e.part] = true
		end
	end
	shaken[b] = shaken[b] or os.clock() + 0.12
	D.touched = true
end

local function remove(part, info, force, quiet: boolean?)
	local b = info.building
	touch(b)
	Builder.parts[part] = nil
	local fl = b.floors[info.floor]
	fl.parts[part] = nil
	if not quiet then
		debris(part.CFrame, part.Size, part, force)
	end
	if info.piece then
		D.pieces -= 1
	end
	if info.kind == "wall" then
		fl.alive -= bulk(part.Size)
	end
	if info.kind == "fuel" and D.onFuel then
		task.delay(0.12, D.onFuel, part.Position)
	end
	part:Destroy()
end

-- cutting -----------------------------------------------------------------------------------------
-- a part takes the place of (some of) another one
local function piece(from, info, class: string, size: Vector3, cf: CFrame)
	local p = Instance.new(class)
	p.Name, p.Anchored, p.Size, p.CFrame = from.Name, true, size, cf
	p.Material, p.Color, p.CollisionGroup = from.Material, from.Color, from.CollisionGroup
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CastShadow = from.CastShadow and size.Magnitude > 5
	local b = info.building
	local fl = b.floors[info.floor]
	local new = { kind = info.kind, hp = info.full * 0.7, full = info.full, floor = info.floor, building = b, form = if class == "WedgePart" then "Wedge" else nil, piece = true }
	Builder.parts[p] = new
	fl.parts[p] = true
	if info.kind == "wall" then
		fl.alive += bulk(size)
	end
	if b.loose and b.loose[from] then
		b.loose[p] = true
	end
	D.pieces += 1
	p.Parent = b.model
	return p, new
end

-- can this part be cut up at all?
local function soft(part, info): boolean
	return not WHOLE[info.kind] and not info.sign and not info.building.built and (info.form == nil or info.form == "Wedge")
end

-- town houses and towers are drawn as solid blocks; behind the front there are rooms
local function hollow(part, info)
	local s = part.Size
	if info.form or info.piece or info.kind == "slab" or info.kind == "roof" or min(s.X, s.Y, s.Z) < 5.5 or part.CFrame.UpVector.Y < 0.95 then
		return nil
	end
	local out = {}
	local t = 1.2
	local cf = part.CFrame
	for q = -1, 1, 2 do
		local a, ai = piece(part, info, "Part", V3(s.X, s.Y, t), cf * CF(0, 0, q * (s.Z - t) / 2))
		local c, ci = piece(part, info, "Part", V3(t, s.Y, s.Z - t * 2), cf * CF(q * (s.X - t) / 2, 0, 0))
		ai.hp, ai.full, ci.hp, ci.full = ai.hp * 0.5, ai.full * 0.5, ci.hp * 0.5, ci.full * 0.5 -- mostly windows
		table.insert(out, { a, ai })
		table.insert(out, { c, ci })
	end
	local fl = info.building.floors[info.floor]
	if info.kind == "wall" then -- the storey is judged by these walls from now on
		local shell = 0
		for _, e in out do
			shell += bulk(e[1].Size)
		end
		fl.total += shell - bulk(s)
	end
	remove(part, info, nil, true)
	return out
end

-- Takes the blocks for which gone(world position) is true out of a part. Returns how many went.
-- at: this point is hit in any case, however small the hole.
local function cut(part, info, gone, force: Vector3, at: Vector3?): number
	if not soft(part, info) then
		remove(part, info, force)
		return 1
	end
	touch(info.building)
	local shell = hollow(part, info)
	if shell then
		local n = 0
		local best, near = nil, 1e9
		for _, e in shell do
			if at then
				local q, h = e[1].CFrame:PointToObjectSpace(at), e[1].Size / 2
				local d = V3(max(abs(q.X) - h.X, 0), max(abs(q.Y) - h.Y, 0), max(abs(q.Z) - h.Z, 0)).Magnitude
				if d < near then
					best, near = e, d
				end
			end
		end
		for _, e in shell do
			n += cut(e[1], e[2], gone, force, if e == best then at else nil)
		end
		return n
	end
	local size, cf = part.Size, part.CFrame
	local wedge = info.form == "Wedge"
	local cell = if D.pieces > MANY then CELL * 1.6 else CELL
	while bulk(V3(max(size.X, cell), max(size.Y, cell), max(size.Z, cell))) / cell ^ 3 > 3000 do
		cell *= 1.3
	end
	local nx, ny, nz = max(1, floor(size.X / cell + 0.5)), max(1, floor(size.Y / cell + 0.5)), max(1, floor(size.Z / cell + 0.5))
	local sx, sy, sz = size.X / nx, size.Y / ny, size.Z / nz
	local n = nx * ny * nz
	if n == 1 or D.pieces > LIMIT then
		if n == 1 or gone(cf.Position) or at then
			remove(part, info, force)
			return n
		end
		return 0
	end
	-- under a sloping roof there is a loft: only the tiles count
	local function there(j, k): boolean
		return not wedge or (j + 0.5) / ny <= (k + 0.75) / nz
	end
	local keep = table.create(n, true)
	local struck = {}
	local count, solid = 0, 0
	local lo, hi = V3(1e9, 1e9, 1e9), V3(-1e9, -1e9, -1e9)
	local ai = -1
	if at then
		local q = cf:PointToObjectSpace(at)
		local i, j, k = clamp(floor((q.X / size.X + 0.5) * nx), 0, nx - 1), clamp(floor((q.Y / size.Y + 0.5) * ny), 0, ny - 1), clamp(floor((q.Z / size.Z + 0.5) * nz), 0, nz - 1)
		while not there(j, k) and j > 0 do
			j -= 1
		end
		ai = i + nx * (j + ny * k)
	end
	for k = 0, nz - 1 do
		for j = 0, ny - 1 do
			for i = 0, nx - 1 do
				local c = i + nx * (j + ny * k)
				if not there(j, k) then
					keep[c + 1] = false
				else
					solid += 1
					local l = V3((i + 0.5) * sx - size.X / 2, (j + 0.5) * sy - size.Y / 2, (k + 0.5) * sz - size.Z / 2)
					if c == ai or gone(cf * l) then
						keep[c + 1] = false
						struck[i] = true
						count += 1
						lo, hi = lo:Min(l), hi:Max(l)
					end
				end
			end
		end
	end
	if count == 0 then
		return 0
	end
	local cube = V3(sx, sy, sz)
	debris(cf * CF((lo + hi) / 2), hi - lo + cube, part, force)
	if count < solid then
		if wedge then
			local i = 0
			while i < nx do -- slices that were not hit stay the wedges they are
				local e = i
				while e < nx and not struck[e] do
					e += 1
				end
				if e > i then
					piece(part, info, "WedgePart", V3((e - i) * sx, size.Y, size.Z), cf * CF((i + e) / 2 * sx - size.X / 2, 0, 0))
					for c = i, e - 1 do
						for r = 0, ny * nz - 1 do
							keep[c + nx * r + 1] = false
						end
					end
				end
				i = max(e, i + 1)
			end
			for k = 0, nz - 1 do
				for j = 0, ny - 1 do
					if there(j + 1, k) and j + 1 < ny then
						for q = 0, nx - 1 do
							keep[q + nx * (j + ny * k) + 1] = false
						end
					end
				end
			end
		end
		-- what is left, in boxes as large as they will go
		for k = 0, nz - 1 do
			for j = 0, ny - 1 do
				for i = 0, nx - 1 do
					if keep[i + nx * (j + ny * k) + 1] then
						local i1, j1, k1 = i, j, k
						while i1 + 1 < nx and keep[i1 + 1 + nx * (j + ny * k) + 1] do
							i1 += 1
						end
						local function row(jj, kk)
							for q = i, i1 do
								if not keep[q + nx * (jj + ny * kk) + 1] then
									return false
								end
							end
							return true
						end
						while j1 + 1 < ny and row(j1 + 1, k) do
							j1 += 1
						end
						local function layer(kk)
							for q = j, j1 do
								if not row(q, kk) then
									return false
								end
							end
							return true
						end
						while k1 + 1 < nz and layer(k1 + 1) do
							k1 += 1
						end
						for c = k, k1 do
							for r = j, j1 do
								for q = i, i1 do
									keep[q + nx * (r + ny * c) + 1] = false
								end
							end
						end
						piece(part, info, "Part", V3((i1 - i + 1) * sx, (j1 - j + 1) * sy, (k1 - k + 1) * sz), cf * CF((i + i1 + 1) / 2 * sx - size.X / 2, (j + j1 + 1) / 2 * sy - size.Y / 2, (k + k1 + 1) / 2 * sz - size.Z / 2))
					end
				end
			end
		end
	end
	remove(part, info, nil, true)
	return count
end

-- a round hole with a ragged edge
local function ball(pos: Vector3, r: number)
	return function(p: Vector3): boolean
		return (p - pos).Magnitude < r * (0.84 + math.random() * 0.32)
	end
end

function D.collapse(b, from: number)
	if b.fallen and b.fallen <= from then
		return
	end
	b.fallen = from
	Net.Event:FireAllClients("Collapse", b.position, b.count, b.name)
	task.spawn(function()
		for f = from, b.count do
			local fl = b.floors[f]
			local n = 0
			for part in table.clone(fl.parts) do
				local info = Builder.parts[part]
				if info and info.kind ~= "solid" then
					local force = V3(math.random(-6, 6), -8, math.random(-6, 6))
					local y = part.Position.Y - part.Size.Y / 2 - b.position.Y
					if b.built or f > 1 or y > 3 or not soft(part, info) then
						n += 1
						remove(part, info, force)
					elseif info.kind ~= "slab" then -- jagged stumps stay where the walls were
						n += 1
						cut(part, info, function(p)
							return p.Y > b.position.Y + 1 + math.random() * 4.5
						end, force)
					end
				end
			end
			if n > 0 then
				task.wait(0.09)
			end
		end
	end)
end

local function judge(b, f: number)
	local fl = b.floors[f]
	if fl.total > 0 and fl.alive / fl.total < 0.46 then
		D.collapse(b, f)
	end
end

-- block maps ---------------------------------------------------------------------------------------
-- Takes blocks out of the grid, and mends the parts they were in: what is left of each part becomes
-- as few parts as possible again. force(centre) -> velocity of the pieces.
local function dig(cells: { number }, force: (Vector3) -> Vector3, falls: boolean?)
	local g = Builder.world.grid
	local layer = g.sx * g.sz
	local parts, order = {}, {}
	for _, i in cells do
		local part = Builder.owner[i]
		if part then
			local list = parts[part]
			if not list then
				list = {}
				parts[part] = list
				table.insert(order, part)
			end
			table.insert(list, i)
			buffer.writeu8(g.t, i, 0)
			Builder.owner[i] = nil
			D.worn[i] = nil
			D.broke += 1
		end
	end
	D.touched = true
	local gone = {}
	for _, i in cells do
		gone[i] = true
	end
	for _, part in order do
		local list = parts[part]
		local box = Builder.parts[part].box
		-- the pieces: one message for each part, or for each slice of a long one
		local lo, hi = V3(1e9, 1e9, 1e9), V3(-1e9, -1e9, -1e9)
		for _, i in list do
			local x, y, z = g:xyz(i)
			local v = V3(x, y, z)
			lo, hi = lo:Min(v), hi:Max(v)
		end
		local a, b = g:mid(lo.X, lo.Y, lo.Z), g:mid(hi.X, hi.Y, hi.Z)
		local mid = (a + b) / 2
		debris(CF(mid), b - a + V3(Block.CELL, Block.CELL, Block.CELL), part, force(mid))
		Builder.parts[part] = nil
		local rest = Mesher.boxes(g, box[1], box[2], box[3], box[1] + box[4] - 1, box[2] + box[5] - 1, box[3] + box[6] - 1)
		if #rest == 0 then
			part:Destroy()
		else
			for n, r in rest do
				r[8] = box[8]
				Builder.block(g, r, Builder.blocks, if n == 1 then part else nil)
			end
			D.pieces += #rest - 1
		end
	end
	if not falls then
		for _, i in cells do
			local x, z = i % g.sx, i % layer // g.sx
			for _, j in { i + layer, i - layer, if x > 0 then i - 1 else -1, if x < g.sx - 1 then i + 1 else -1, if z > 0 then i - g.sx else -1, if z < g.sz - 1 then i + g.sx else -1 } do
				if j >= layer * 3 and j < g.n and not gone[j] and Builder.owner[j] then
					D.undermined[j] = os.clock() + 0.15
				end
			end
		end
	end
	return #order
end

-- the block a blow at this point lands on
local function struck(part, info, at: Vector3?, dir: Vector3?): number
	local g, b = Builder.world.grid, info.box
	local p = at or part.Position
	if dir and dir.Magnitude > 0.1 then
		p += dir.Unit * 0.2
	end
	local x, y, z = g:cell(p)
	return g:index(clamp(x, b[1], b[1] + b[4] - 1), clamp(y, b[2], b[2] + b[5] - 1), clamp(z, b[3], b[3] + b[6] - 1))
end
local function wear(i: number, kind: number, damage: number): boolean
	local hp = Blocks.LIST[kind].Hp
	if hp == 0 then
		return false
	end
	local w = (D.worn[i] or 0) + damage
	D.worn[i] = w
	return w >= hp
end

local function crater(pos: Vector3, radius: number, power: number)
	local g = Builder.world.grid
	local r = min(radius, 11 + radius * 0.15)
	local x0, y0, z0 = g:cell(pos - V3(r, r, r))
	local x1, y1, z1 = g:cell(pos + V3(r, r, r))
	local cells = {}
	for y = max(y0, 0), min(y1, g.sy - 1) do
		for z = max(z0, 0), min(z1, g.sz - 1) do
			for x = max(x0, 0), min(x1, g.sx - 1) do
				local k = g:get(x, y, z)
				if k ~= 0 then
					local f = 1 - (g:mid(x, y, z) - pos).Magnitude / r
					local i = g:index(x, y, z)
					if f > 0 and Builder.owner[i] and wear(i, k, power * 3 * f * (0.85 + math.random() * 0.3)) then
						table.insert(cells, i)
					end
				end
			end
		end
	end
	if #cells > 0 then
		dig(cells, function(mid)
			local d = mid - pos
			return (if d.Magnitude > 0.1 then d.Unit else Vector3.yAxis) * (20 + power * 0.08) + V3(0, 14, 0)
		end)
	end
end

-- what the hole has left hanging comes down
local function drop()
	if next(D.undermined) == nil then
		return
	end
	local g, now = Builder.world.grid, os.clock()
	local known, falls, n = {}, {}, 0
	for i, at in D.undermined do
		if now >= at then
			D.undermined[i] = nil
			if Builder.owner[i] and not falls[i] and not known[i] then
				n += 1
				local list = Support.hanging(g, i, 1500, known)
				if list then
					local solid = {}
					for _, c in list do
						falls[c] = true
						if Builder.owner[c] then
							table.insert(solid, c)
						end
					end
					dig(solid, function()
						return V3(math.random(-4, 4), -14, math.random(-4, 4))
					end, true)
				end
				if n >= 40 then
					break
				end
			end
		end
	end
end

-- One blow at a point. Small arms wear a part down and then knock a small hole into it.
-- Without a point the whole part goes. Returns whether anything broke.
function D.hit(part, damage: number, force: Vector3?, at: Vector3?): boolean
	local info = Builder.parts[part]
	if not info or info.kind == "solid" then
		return false
	elseif info.kind == "block" then
		local i = struck(part, info, at, force)
		if not wear(i, info.box[7], damage) then
			return false
		end
		dig({ i }, function()
			return force or Vector3.zero
		end)
		return true
	end
	info.hp -= damage
	if info.hp > 0 then
		return false
	end
	if at and soft(part, info) then
		cut(part, info, ball(at, clamp(1 + damage / 80, 1.3, 5)), force or Vector3.zero, at)
	else
		remove(part, info, force or Vector3.zero)
	end
	judge(info.building, info.floor)
	return true
end

-- A vehicle drives through: a hole in the shape of its hull. cf, size: the hull.
function D.ram(part, cf: CFrame, size: Vector3, force: Vector3): boolean
	local info = Builder.parts[part]
	if not info or info.kind == "solid" or info.kind == "block" then
		return false
	end
	local hx, hy = size.X / 2 + 1.6, size.Y / 2
	local n = cut(part, info, function(p)
		local q = cf:PointToObjectSpace(p)
		return abs(q.X) < hx + math.random() and q.Y < hy + 1.5 + math.random() * 1.5 and q.Y > -hy - 1
	end, force)
	judge(info.building, info.floor)
	return n > 0
end

local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Include
overlap.MaxParts = 320

function D.blast(pos: Vector3, radius: number, power: number)
	local arena = Builder.world and Builder.world.voxel
	if arena then
		crater(pos, radius, power)
	end
	local map = workspace:FindFirstChild("Map")
	if map then
		overlap.FilterDescendantsInstances = { map }
		local top = power * 1.6
		local cuts = 0
		local hit = {}
		for _, part in workspace:GetPartBoundsInRadius(pos, radius, overlap) do
			local info = Builder.parts[part]
			if not info or info.kind == "solid" or info.kind == "block" then
				continue
			end
			local l, h = part.CFrame:PointToObjectSpace(pos), part.Size / 2
			local dist = (l - V3(clamp(l.X, -h.X, h.X), clamp(l.Y, -h.Y, h.Y), clamp(l.Z, -h.Z, h.Z))).Magnitude
			local f = 1 - clamp(dist / radius, 0, 1)
			if f <= 0 then
				continue
			end
			local dir = part.Position - pos
			local force = if dir.Magnitude > 0.1 then dir.Unit * (18 + power * f * 0.06) else V3(0, 20, 0)
			if not soft(part, info) then
				D.hit(part, top * f, force)
				continue
			end
			-- as far as the pressure is more than the wall can take; never less than a dent
			local reach = max(radius * (1 - info.hp / max(top, 1)), radius * 0.3 * min(1, top / info.hp))
			if reach < 1 or dist > reach then
				info.hp = max(info.hp - top * f * 0.5, info.full * 0.15) -- cracked: the next one goes deeper
				continue
			end
			local far = V3(abs(l.X) + h.X, abs(l.Y) + h.Y, abs(l.Z) + h.Z).Magnitude
			hit[info.building] = hit[info.building] or {}
			hit[info.building][info.floor] = true
			if far > reach and cuts < 44 then
				cuts += 1
				cut(part, info, ball(pos, reach), force)
			elseif far < reach or (part.Position - pos).Magnitude < reach then
				remove(part, info, force)
			end
		end
		for b, floors in hit do
			for f in floors do
				judge(b, f)
			end
		end
	end
	if arena then
		return
	end
	D.fell(pos, radius * 0.8)
	-- craters: only real terrain, bounded so long matches stay cheap
	if radius >= 14 and craters < 260 and Builder.world then
		local ground = Builder.world:height(pos.X, pos.Z)
		if pos.Y - ground < radius * 0.4 and ground > Builder.world.sea + 2 then
			local _, pad = Builder.world:height(pos.X, pos.Z)
			if pad < 0.98 then -- runways and bases keep their foundations
				craters += 1
				D.touched = true
				local r = math.min(radius * 0.32, 17)
				workspace.Terrain:FillBall(Vector3.new(pos.X, ground + r * 0.45, pos.Z), r, Enum.Material.Air)
			end
		end
	end
end

-- whatever has lost its footing comes down; a few buildings at a time
local function settle()
	local now, due = os.clock(), {}
	for b, at in shaken do
		if now >= at and #due < 3 then
			table.insert(due, b)
		end
	end
	for _, b in due do
		if b.model.Parent then
			for _, e in hanging(b) do
				local info = Builder.parts[e.part]
				if info and info.kind ~= "solid" and not b.loose[e.part] then
					remove(e.part, info, V3(math.random(-3, 3), -10, math.random(-3, 3)))
				end
			end
		end
		shaken[b] = nil
	end
end

local function trees(cx, cz)
	local key = cx * 4096 + cz
	local t = chunkCache[key]
	if not t then
		t = Builder.world:scatter(cx, cz)
		chunkCache[key] = t
	end
	return t
end

-- knocks down trees near a point; returns how many fell (vehicles lose speed)
function D.fell(pos: Vector3, radius: number, dir: Vector3?): number
	if not Builder.world then
		return 0
	end
	local count = 0
	local C = World.CHUNK
	for cx = math.floor((pos.X - radius) / C), math.floor((pos.X + radius) / C) do
		for cz = math.floor((pos.Z - radius) / C), math.floor((pos.Z + radius) / C) do
			for _, t in trees(cx, cz) do
				if t.kind ~= "rock" and not D.felled[t.id] and pos.Y - t.y < 30 * t.s and pos.Y > t.y - 12 then
					local dx, dz = t.x - pos.X, t.z - pos.Z
					if dx * dx + dz * dz < radius * radius then
						D.felled[t.id] = true
						D.touched = true
						count += 1
						local d = dir or Vector3.new(dx, 0, dz)
						table.insert(felledQueue, { t.id, math.floor(math.deg(math.atan2(d.X, d.Z))) })
					end
				end
			end
		end
	end
	return count
end

-- once per heartbeat batch
function D.flush()
	settle()
	drop()
	if #broken > 0 then
		Net.Shots:FireAllClients("Debris", table.move(broken, 1, math.min(#broken, 9), 1, {}))
		if #broken > 9 then
			broken = table.move(broken, 10, #broken, 1, {})
		else
			broken = {}
		end
	end
	if #felledQueue > 0 then
		Net.Event:FireAllClients("Fell", felledQueue)
		felledQueue = {}
	end
end

function D.snapshot()
	local out = {}
	for id in D.felled do
		table.insert(out, id)
	end
	return out
end

return D
