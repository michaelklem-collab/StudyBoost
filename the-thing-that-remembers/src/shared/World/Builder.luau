--!nonstrict
-- Turns a chapter's plan into parts: floors, walls with holes for doors, lamps, furniture, and the
-- things the player can use. The server builds the real place with it, a client its film sets.
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Layout)
local Props = require(script.Parent.Props)
local Styles = require(script.Parent.Styles)
local CollectionService = game:GetService("CollectionService")
local B = {}
local M = Enum.Material
local key, edge = Layout.key, Layout.edge
local V = Vector3.new
local DOOR_H = 8.4
-- the four walls of a room: how to walk along it, and how a thing with its back to it is turned
local SIDES = { N = 180, S = 0, W = -90, E = 90 }

local function wallCells(room)
	local out = {}
	for x = room.x, room.x + room.w - 1 do
		table.insert(out, { x, room.z, "N", edge(x, room.z - 1, 1) })
		table.insert(out, { x, room.z + room.d - 1, "S", edge(x, room.z + room.d - 1, 1) })
	end
	for z = room.z, room.z + room.d - 1 do
		table.insert(out, { room.x, z, "W", edge(room.x - 1, z, 0) })
		table.insert(out, { room.x + room.w - 1, z, "E", edge(room.x + room.w - 1, z, 0) })
	end
	return out
end

local function wall(model, st, side, line, from, to, bottom, top) -- one piece of wall, in studs
	local len, mid = to - from, (from + to) / 2
	if len <= 0 or top <= bottom then
		return
	end
	local function piece(lo, hi, color, mat, thick, off)
		if hi - lo < 0.02 then
			return
		end
		local inward = (if side == "N" or side == "W" then 1 else -1) * (thick / 2 + (off or 0))
		local along = side == "N" or side == "S"
		local p = Kit.part(model, if along then V(len, hi - lo, thick) else V(thick, hi - lo, len), CFrame.new(if along then V(mid, (lo + hi) / 2, line + inward) else V(line + inward, (lo + hi) / 2, mid)), color, mat)
		p.Name = "Wall"
	end
	piece(bottom, math.min(top, 4), st.low, st.wm, 0.4)
	piece(math.max(bottom, 4), top, st.wall, st.wm, 0.4)
	if bottom == 0 then
		piece(0, 0.55, 0x26282a, M.SmoothPlastic, 0.1, 0.4)
	end
	if bottom <= 4 and top > 4.2 then
		piece(3.95, 4.15, 0x2f3330, M.SmoothPlastic, 0.05, 0.4)
	end
end

local function shell(W, room, name)
	local st = Styles[room.style]
	local model = Kit.model(W.model, "Room_" .. name)
	local x0, z0, x1, z1 = room.x * 4, room.z * 4, (room.x + room.w) * 4, (room.z + room.d) * 4
	local high = room.def.high or st.high or 12
	local mid = V((x0 + x1) / 2, 0, (z0 + z1) / 2)
	local floor = Kit.part(model, V(x1 - x0, 1, z1 - z0), CFrame.new(mid - V(0, 0.5, 0)), st.floor, st.fm)
	floor.Name = "Floor"
	floor:SetAttribute("Style", room.style)
	if room.style == "black" then
		floor.Reflectance = 0.18
	end
	local info = { model = model, cf = CFrame.new(mid), high = high, lamps = {}, props = {}, slots = {}, spots = {} }
	W.rooms[name] = info
	model:SetAttribute("Lit", room.def.lit or 1)
	model:SetAttribute("Room", name)
	CollectionService:AddTag(model, "Room")
	if st.sky then
		for _, q in { { "N", z0, x0, x1 }, { "S", z1, x0, x1 }, { "W", x0, z0, z1 }, { "E", x1, z0, z1 } } do
			local lo, hi = q[3], q[4]
			local along = q[1] == "N" or q[1] == "S"
			-- a barrier nobody sees, with gaps where a way goes on
			local i = lo
			while i < hi do
				local c = i // 4
				local e = if q[1] == "N" then edge(c, room.z - 1, 1) elseif q[1] == "S" then edge(c, room.z + room.d - 1, 1) elseif q[1] == "W" then edge(room.x - 1, c, 0) else edge(room.x + room.w - 1, c, 0)
				if not W.plan.edges[e] then
					local p = Kit.part(model, if along then V(4, 20, 0.4) else V(0.4, 20, 4), CFrame.new(if along then V(i + 2, 10, q[2]) else V(q[2], 10, i + 2)), 0)
					p.Transparency, p.Name = 1, "Barrier"
				end
				i += 4
			end
		end
		return info
	end
	local top = Kit.part(model, V(x1 - x0, 0.6, z1 - z0), CFrame.new(mid + V(0, high + 0.3, 0)), st.ceil, st.cm)
	top.Name = "Ceiling"
	for side in SIDES do
		local along = side == "N" or side == "S"
		local line = if side == "N" then z0 elseif side == "S" then z1 elseif side == "W" then x0 else x1
		local a, n = if along then room.x else room.z, if along then room.w else room.d
		local start = a
		local function flush(to)
			wall(model, st, side, line, start * 4, to * 4, 0, high)
		end
		local i = a
		while i < a + n do
			local e = if side == "N" then edge(i, room.z - 1, 1) elseif side == "S" then edge(i, room.z + room.d - 1, 1) elseif side == "W" then edge(room.x - 1, i, 0) else edge(room.x + room.w - 1, i, 0)
			local d = W.plan.edges[e]
			if d then
				flush(i)
				local lo, hi = i * 4, (i + d.wide) * 4
				if d.kind == "window" then
					wall(model, st, side, line, lo, hi, 0, 3.4)
					wall(model, st, side, line, lo, hi, 8.6, high)
				elseif d.kind == "open" then
					wall(model, st, side, line, lo, hi, math.min(10, high - 0.6), high)
				else
					wall(model, st, side, line, lo, hi, DOOR_H, high)
				end
				i += d.wide
				start = i
			else
				i += 1
			end
		end
		flush(a + n)
	end
	-- lamps
	local lamp = st.lamp
	local nx, nz = math.max(1, math.floor(room.w / 5 + 0.5)), math.max(1, math.floor(room.d / 5 + 0.5))
	if room.style == "black" then
		nx, nz = 1, 1
	end
	for i = 1, nx do
		for j = 1, nz do
			local at = V(x0 + (x1 - x0) * (i - 0.5) / nx, high - 0.25, z0 + (z1 - z0) * (j - 0.5) / nz)
			local long = room.w > room.d
			local box = Kit.part(model, if long then V(4.4, 0.3, 1.2) else V(1.2, 0.3, 4.4), CFrame.new(at), 0x8d918c, M.Metal)
			local tube = Kit.part(model, if long then V(4, 0.14, 0.8) else V(0.8, 0.14, 4), CFrame.new(at - V(0, 0.2, 0)), lamp[1], M.Neon)
			box.CastShadow, tube.CastShadow, box.CanCollide, tube.CanCollide = false, false, false, false
			tube.Name = "Tube"
			local l = Kit.lamp(tube, lamp[1], lamp[2], lamp[3], false)
			l:SetAttribute("Room", name)
			table.insert(info.lamps, l)
		end
	end
	return info
end

-- the years: beams, pipes, stains, paper, rugs. Only to look at; nothing here can be touched
local RUGS = { 0x5b2a25, 0x2f4a4a, 0x4a4526, 0x3c3550 }
local function wear(W, room, info)
	local st, k = Styles[room.style], Kit.dice(room.x * 71 + room.z * 13 + room.w)
	local w, d, high = room.w * 4, room.d * 4, info.high
	local b0 = Kit.pen(info.model, info.cf, false)
	local function b(...)
		local p = b0(...)
		p.CanQuery, p.CastShadow, p.Name = false, false, "Wear"
		return p
	end
	local s: any = room.style
	if s == "black" and w > 30 and d > 30 then -- on every side a pale opening that is only paint: somebody in front of it is an outline
		for _, q in { { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } } do
			for i, c in { 0x17191c, 0x22262a, 0x30363b } do
				local ww, hh, t = 22 - i * 4, 21 - i * 2, 0.43 + i * 0.02
				b(if q[2] ~= 0 then ww else 0.04, hh, if q[2] ~= 0 then 0.04 else ww, q[1] * (w / 2 - t), hh / 2, q[2] * (d / 2 - t), c, M.Neon)
			end
		end
		return
	end
	if W.def.dawn then -- mist between the trees
		for i = 0, 3 do
			local p = b(w, 9 + i * 3, 0.05, 0, 4 + i * 1.5, 6.5 - i * 8, 0x8f9cac, M.Neon)
			p.Transparency = 0.8 - i * 0.04
		end
	end
	if s == "dream" or s == "black" then
		return
	elseif st.sky then
		for _ = 1, math.min(14, room.w * room.d // 22) do -- puddles and leaves
			local r = k(20, 60) / 10
			local p = b(0.04, r, r * k(6, 10) / 10, k(-w // 2 + 4, w // 2 - 4), 0.03, k(-d // 2 + 4, d // 2 - 4), if s == "yard" then 0x1b2226 else 0x2a2a1c, if s == "yard" then M.Glass else M.Grass, "c", CFrame.Angles(0, 0, math.rad(90)))
			p.Reflectance = if s == "yard" then 0.12 else 0
		end
		return
	end
	local long, len, across = w >= d, math.max(w, d), math.min(w, d)
	local function along(size, h, wide, u, y, v, color, mat) -- u runs along the longer side
		return if long then b(size, h, wide, u, y, v, color, mat) else b(wide, h, size, v, y, u, color, mat)
	end
	local soft = s == "home" or s == "quarters" or s == "office"
	local n = math.floor(len / (if soft then 14 else 11))
	for i = 1, n do -- beams, in the tunnel whole ribs
		local u = -len / 2 + len * i / (n + 1)
		if not soft then
			along(0.7, 0.6, across, u, high - 0.3, 0, st.ceil, st.cm)
			if s == "tunnel" or s == "archive" or s == "concrete" then
				for _, q in { -1, 1 } do
					along(0.8, high, 0.35, u, high / 2, q * (across / 2 - 0.5), st.low, st.wm)
				end
			end
		else
			along(0.12, 0.08, across, u, high - 0.03, 0, 0x5d5a50)
		end
	end
	if not soft and len > 20 then -- pipes and a cable tray under the ceiling
		local v = across / 2 - 1.2
		for i, q in { { 0.45, 0x5d615c }, { 0.3, 0x6b3a26 }, { 0.22, 0x3b4a44 } } do
			local p = along(len - 0.8, q[1], q[1], 0, high - 0.75, v - (i - 1) * 0.55, q[2], M.Metal)
			p.Shape = if long then Enum.PartType.Cylinder else Enum.PartType.Block
		end
	end
	if soft and s ~= "office" then
		local c = RUGS[k(1, #RUGS)]
		local rw, rd = math.min(w * 0.55, 13), math.min(d * 0.55, 10)
		if math.min(w, d) > 11 then
			b(rw, 0.05, rd, 0, 0.03, 0, c, M.Fabric)
			b(rw - 1, 0.05, rd - 1, 0, 0.04, 0, 0x8c7b5a, M.Fabric)
			b(rw - 1.5, 0.05, rd - 1.5, 0, 0.05, 0, c, M.Fabric)
		end
	elseif len > across * 1.8 and (s == "hall" or s == "medical" or s == "security" or s == "lab") then -- the line one follows
		for i, c in { if s == "medical" then 0x3f7a68 else 0x8a6a24, 0x6f2f27 } do
			along(len - 1.4, 0.03, 0.22, 0, 0.02, -across / 2 + 1.5 + i * 0.4, c)
		end
	end
	for _ = 1, 2 + room.w * room.d // 14 do -- stains
		local r = k(16, 46) / 10
		local p = b(0.02, r, r * k(6, 11) / 10, k(-w // 2 + 3, w // 2 - 3), 0.02 + k(1, 9) / 1000, k(-d // 2 + 3, d // 2 - 3), 0x191713, nil, "c", CFrame.Angles(0, math.rad(k(0, 90)), math.rad(90)))
		p.Transparency = k(78, 90) / 100
	end
	if s ~= "home" and s ~= "lift" then
		for _ = 1, 1 + room.w * room.d // 9 do -- paper nobody picked up
			b(0.7, 0.02, 0.95, k(-w // 2 + 2, w // 2 - 2), 0.05, k(-d // 2 + 2, d // 2 - 2), if k(1, 4) == 1 then 0x8f8769 else 0xb5af9c, nil, nil, CFrame.Angles(0, math.rad(k(0, 179)), 0))
		end
		for _ = 1, 1 + len // 16 do -- water has run down the walls
			local h = k(20, 55) / 10
			local q = if k(0, 1) == 0 then -1 else 1
			local p = along(k(5, 14) / 10, h, 0.03, k(-len // 2 + 3, len // 2 - 3), high - h / 2, q * (across / 2 - 0.42), 0x201d17)
			p.Transparency = 0.7
		end
	end
end

local function doorway(W, d)
	if d.kind == "open" then
		return
	end
	local m = Kit.model(W.model, "Door_" .. d.id)
	local cf = CFrame.new(d.pos) * CFrame.Angles(0, math.rad(d.yaw), 0)
	local width = d.wide * 4
	local b = Kit.pen(m, cf)
	if d.kind == "window" then
		local g = b(width, 5.2, 0.12, 0, 6, 0, 0xa8c4c2, M.Glass)
		g.Transparency, g.CanCollide, g.CastShadow = 0.72, true, false
		for i = 0, d.wide do
			b(0.2, 5.2, 0.9, -width / 2 + i * 4, 6, 0, 0x3a4140, M.Metal)
		end
		b(width, 0.2, 1, 0, 3.45, 0, 0x3a4140, M.Metal)
		W.doors[d.id] = { model = m, door = d }
		return
	end
	local secret = d.kind == "secret"
	if not secret then
		b(0.35, DOOR_H, 1, -width / 2 + 0.17, DOOR_H / 2, 0, 0x34393a, M.Metal)
		b(0.35, DOOR_H, 1, width / 2 - 0.17, DOOR_H / 2, 0, 0x34393a, M.Metal)
		b(width, 0.3, 1, 0, DOOR_H, 0, 0x34393a, M.Metal)
	end
	local st = Styles[W.plan.rooms[d.a].style]
	if st.sky then
		st = Styles[W.plan.rooms[d.b].style]
	end
	local kind = d.kind
	local color = if secret then st.wall or 0x666666 elseif kind == "slide" then 0x5f6a69 elseif kind == "gate" then 0x59605c elseif st == Styles.home or st == Styles.quarters then 0x5a3d29 elseif st == Styles.dream then 0xe6e6df else 0x66736b
	local leaf = Kit.part(m, V(width - (if secret then 0.05 else 0.7), DOOR_H - 0.2, if secret then 0.7 else 0.3), cf * CFrame.new(0, DOOR_H / 2 - 0.05, 0), color, if secret then st.wm elseif color == 0x5a3d29 then M.Wood elseif color == 0xe6e6df then M.SmoothPlastic else M.Metal)
	leaf.Name = "Leaf"
	local on = Kit.pen(m, cf, false)
	local bits = {}
	if secret then
		local low = on(width, 4, 0.74, 0, 2, 0, st.low or 0x444444, st.wm)
		table.insert(bits, low)
	elseif color ~= 0xe6e6df then -- the door of the dream has no handle
		for _, z in { -0.28, 0.28 } do
			table.insert(bits, on(0.5, 0.16, 0.16, width / 2 - 0.75, 3.9, z, 0xa8aca6, M.Metal))
		end
		if kind == "door" and color ~= 0x5a3d29 then
			local g = on(0.8, 1.5, 0.34, 0, 6.2, 0, 0x202a2b, M.Glass)
			table.insert(bits, g)
		elseif kind == "slide" then
			table.insert(bits, on(width - 1, 0.35, 0.34, 0, 2.2, 0, 0xb08a2c, M.Metal))
			table.insert(bits, on(width - 1, 0.35, 0.34, 0, 6.6, 0, 0xb08a2c, M.Metal))
		end
	end
	if d.def.label then
		local s = on(2.4, 0.7, 0.36, 0, 7.4, 0, 0x2b3a34, M.Metal)
		Kit.text(s, d.def.label, 0xc9c3a8, 0.34)
		Kit.text(s, d.def.label, 0xc9c3a8, 0.34, nil, Enum.NormalId.Back)
		table.insert(bits, s)
	end
	for _, p in bits do
		p.Name = "Bit"
	end
	m.PrimaryPart = leaf
	m:SetAttribute("Id", d.id)
	m:SetAttribute("Kind", kind)
	m:SetAttribute("Open", false)
	m:SetAttribute("Home", leaf.CFrame)
	CollectionService:AddTag(m, "Door")
	W.doors[d.id] = { model = m, door = d, leaf = leaf }
end

-- furniture --------------------------------------------------------------------------------------
local function connected(W, room): boolean -- can one still get everywhere in this room?
	local first, total = nil, 0
	for x = room.x, room.x + room.w - 1 do
		for z = room.z, room.z + room.d - 1 do
			if not W.plan.blocked[key(x, z)] then
				total += 1
				first = first or { x, z }
			end
		end
	end
	if not first then
		return false
	end
	local seen, queue, head = { [key(first[1], first[2])] = true }, { first }, 1
	while queue[head] do
		local q = queue[head]
		head += 1
		for _, s in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local k = key(q[1] + s[1], q[2] + s[2])
			if not seen[k] and W.plan.cells[k] == room.name and not W.plan.blocked[k] then
				seen[k] = true
				table.insert(queue, { q[1] + s[1], q[2] + s[2] })
			end
		end
	end
	return #queue == total
end

local function foot(p, cx, cz, yaw) -- the cells under a prop whose first cell (at its back left) is cx, cz
	local out = {}
	local c, s = math.round(math.cos(math.rad(yaw))), math.round(math.sin(math.rad(yaw)))
	for i = 0, p.w - 1 do
		for j = 0, p.d - 1 do
			-- along the wall is local X, away from it local -Z
			table.insert(out, { cx + i * c - j * s, cz - i * s - j * c })
		end
	end
	return out
end

function B.put(W, room, name, cx, cz, yaw, arg, force)
	local p = assert(Props[name], "no prop " .. tostring(name))
	local info = W.rooms[room.name]
	local cells = foot(p, cx, cz, yaw)
	local mid = Vector3.zero
	for _, c in cells do
		mid += Layout.center(c[1], c[2]) / #cells
	end
	local blocks = not (p.slim or p.soft or p.flat)
	if not force then
		for _, c in cells do
			local k = key(c[1], c[2])
			if W.plan.cells[k] ~= room.name or W.used[k] or (blocks and W.keep[k]) then
				return nil
			end
		end
	end
	if blocks then
		for _, c in cells do
			W.plan.blocked[key(c[1], c[2])] = true
		end
		if not force and not connected(W, room) then
			for _, c in cells do
				W.plan.blocked[key(c[1], c[2])] = nil
			end
			return nil
		end
	end
	for _, c in cells do
		W.used[key(c[1], c[2])] = true
	end
	local at = CFrame.new(mid) * CFrame.Angles(0, math.rad(yaw), 0)
	if p.wall or p.slim then
		at *= CFrame.new(0, 0, -0.42)
	end
	local m = Kit.model(info.model, name)
	p.build(Kit.pen(m, at), W.dice, arg)
	if p.soft or p.slim and name ~= "fence" then
		for _, q in m:GetDescendants() do
			if q:IsA("BasePart") then
				q.CanCollide = false
			end
		end
	end
	local o = { name = name, model = m, cf = at, prop = p, cells = cells, room = room.name }
	table.insert(info.props, o)
	if p.spot then
		table.insert(info.spots, { cf = at * p.spot, from = o })
	end
	if p.hide then
		m:SetAttribute("Hide", true)
		table.insert(W.hides, o)
	end
	return o
end

-- finds a place for a prop by itself
function B.place(W, room, name, arg, must)
	local p = assert(Props[name], "no prop " .. tostring(name))
	local tries = {}
	if p.wall then
		for _, c in wallCells(room) do
			if not W.plan.edges[c[4]] then
				table.insert(tries, { c[1], c[2], SIDES[c[3]] })
			end
		end
	else
		for x = room.x, room.x + room.w - 1 do
			for z = room.z, room.z + room.d - 1 do
				table.insert(tries, { x, z, W.dice(0, 3) * 90 })
			end
		end
	end
	for i = #tries, 2, -1 do
		local j = W.dice(1, i)
		tries[i], tries[j] = tries[j], tries[i]
	end
	for _, t in tries do
		-- a wide thing must not stand in front of a door further along the wall
		local ok = true
		if p.wall and p.w > 1 then
			for _, c in foot(p, t[1], t[2], t[3]) do
				local first = false
				for _, q in wallCells(room) do
					if q[1] == c[1] and q[2] == c[2] and SIDES[q[3]] == t[3] and not W.plan.edges[q[4]] then
						first = true
					end
				end
				ok = ok and (first or p.d > 1)
			end
		end
		local o = ok and B.put(W, room, name, t[1], t[2], t[3], arg)
		if o then
			if must then -- keep the floor in front of it free
				for _, c in o.cells do
					W.keep[key(c[1], c[2])] = true
				end
				local front = o.cf * CFrame.new(0, 0, -(p.d * 2 + 2))
				if not p.slim then
					W.keep[key(Layout.cell(front.Position))] = true
				end
			end
			return o
		end
	end
	return nil
end

-- small things that can be picked up --------------------------------------------------------------
local ITEM = {
	doc = function(b)
		b(1, 0.08, 1.3, 0, 0.04, 0, 0xa88f5a, M.Cardboard)
		b(0.85, 0.04, 1.1, 0.03, 0.1, 0, 0xd8d0b8)
		b(0.5, 0.02, 0.12, 0.03, 0.13, -0.35, 0x7a2a22)
	end,
	tape = function(b)
		b(0.95, 0.18, 0.62, 0, 0.09, 0, 0x1a1b1d)
		b(0.75, 0.02, 0.35, 0, 0.19, 0.05, 0xc9b98e)
		b(0.03, 0.16, 0.16, -0.2, 0.19, 0.05, 0xe0e0d8, nil, "c", CFrame.Angles(0, 0, math.rad(90)))
		b(0.03, 0.16, 0.16, 0.2, 0.19, 0.05, 0xe0e0d8, nil, "c", CFrame.Angles(0, 0, math.rad(90)))
	end,
	picture = function(b)
		b(0.9, 0.04, 1.1, 0, 0.03, 0, 0xddd8ca)
		b(0.7, 0.02, 0.7, 0, 0.06, -0.1, 0x3b3631)
	end,
	battery = function(b)
		b(0.7, 0.28, 0.28, 0, 0.14, 0, 0x1c1d1f, nil, "c")
		b(0.22, 0.29, 0.29, 0.2, 0.14, 0, 0xb87a2c, M.Metal, "c")
		b(0.7, 0.28, 0.28, 0, 0.14, 0.32, 0x1c1d1f, nil, "c")
	end,
	key = function(b)
		b(0.7, 0.08, 0.1, 0.2, 0.05, 0, 0xb59a50, M.Metal)
		b(0.08, 0.4, 0.4, -0.25, 0.05, 0, 0xb59a50, M.Metal, "c", CFrame.Angles(0, 0, math.rad(90)))
		b(0.1, 0.07, 0.25, 0.45, 0.05, 0.1, 0xb59a50, M.Metal)
	end,
	card = function(b)
		b(0.9, 0.05, 0.6, 0, 0.03, 0, 0xd9d6c8)
		b(0.25, 0.02, 0.35, -0.25, 0.06, 0, 0x4a4540)
		b(0.9, 0.02, 0.1, 0, 0.06, 0.24, 0x7a2a22)
	end,
	fuse = function(b)
		b(0.8, 0.3, 0.3, 0, 0.16, 0, 0xb7a77c, M.Glass, "c")
		b(0.16, 0.36, 0.36, -0.36, 0.18, 0, 0x9aa09c, M.Metal, "c")
		b(0.16, 0.36, 0.36, 0.36, 0.18, 0, 0x9aa09c, M.Metal, "c")
	end,
	box = function(b)
		b(1.3, 0.8, 1, 0, 0.4, 0, 0x8a6f4b, M.Cardboard)
		b(1.32, 0.05, 0.25, 0, 0.8, 0, 0xc2b28a)
	end,
	torch = function(b)
		b(1, 0.3, 0.3, 0, 0.16, 0, 0x2a2c2e, M.Metal, "c")
		b(0.25, 0.46, 0.46, 0.55, 0.2, 0, 0x8a8f8c, M.Metal, "c")
	end,
}
B.ITEM = ITEM
function B.item(parent, look, cf)
	local m = Kit.model(parent, look)
	ITEM[look](Kit.pen(m, cf, false))
	return m
end
local function prompt(part, id, label, what, hold)
	local p = Instance.new("ProximityPrompt")
	p.ActionText, p.ObjectText = label, what or ""
	p.HoldDuration = hold or 0
	p.MaxActivationDistance = 7.5
	p.RequiresLineOfSight = false
	p.KeyboardKeyCode, p.GamepadKeyCode = Enum.KeyCode.E, Enum.KeyCode.ButtonX
	p.Style = Enum.ProximityPromptStyle.Custom
	p.Name = "Prompt"
	p:SetAttribute("Thing", id)
	p.Parent = part
	return p
end
local function handle(model, cf) -- an invisible part that carries the prompt
	local h = Kit.part(model, V(0.6, 0.6, 0.6), cf, 0)
	h.Transparency, h.CanCollide, h.CastShadow, h.Name = 1, false, false, "Handle"
	return h
end

-- the whole chapter. Returns everything that was built, by name
function B.build(def, parent, seed: number?)
	local plan = Layout.compile(def)
	local W = { plan = plan, def = def, model = Kit.model(parent, "Facility"), rooms = {}, doors = {}, things = {}, hides = {}, used = {}, keep = {}, dice = Kit.dice(seed or def.n * 977) }
	local order = {}
	for name in plan.rooms do
		table.insert(order, name)
	end
	table.sort(order)
	for _, name in order do
		wear(W, plan.rooms[name], shell(W, plan.rooms[name], name))
	end
	local ids = {}
	for id in plan.doors do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ids do
		local d = plan.doors[id]
		doorway(W, d)
		for n = 0, d.wide - 1 do -- nothing may stand in a doorway
			local x, z = if d.side == 0 then d.x else d.x + n, if d.side == 0 then d.z + n else d.z
			if d.kind ~= "window" then
				W.keep[key(x, z)], W.keep[key(x + (1 - d.side), z + d.side)] = true, true
			end
		end
		local w = W.doors[id]
		if w and w.leaf then
			W.things["door:" .. id] = { id = "door:" .. id, kind = "door", door = d, model = w.model, prompt = prompt(handle(w.model, CFrame.new(d.pos + V(0, 4, 0))), "door:" .. id, "Open", d.def.label or "Door") }
		end
	end
	if def.spawn then
		local r = plan.rooms[def.spawn]
		local x, z = r.x + (def.spawnAt and def.spawnAt[1] or r.w // 2), r.z + (def.spawnAt and def.spawnAt[2] or r.d // 2)
		W.spawn = CFrame.new(Layout.center(x, z) + V(0, 3.2, 0)) * CFrame.Angles(0, math.rad(def.spawnYaw or 0), 0)
		for i = -1, 1 do
			W.keep[key(x + i, z)] = true
		end
	end
	-- first what has a fixed place, then what the story needs, then the rest
	for _, name in order do
		local r = plan.rooms[name]
		for _, q in r.def.put or {} do
			assert(B.put(W, r, q[1], r.x + q[2], r.z + q[3], q[4] or 0, q[5], true), "put")
		end
	end
	local loose = {}
	for _, t in def.things or {} do
		if t.kind == "zone" then
			W.things[t.id] = { id = t.id, kind = "zone", def = t }
			continue
		end
		local r = assert(plan.rooms[t.room], string.format("chapter %d: thing %s in no room %s", def.n, t.id, tostring(t.room)))
		if t.prop then
			local o
			if t.at then
				o = B.put(W, r, t.prop, r.x + t.at[1], r.z + t.at[2], t.at[3] or 0, t.arg, true)
			else
				o = B.place(W, r, t.prop, t.arg, true)
			end
			assert(o, string.format("chapter %d: no place for %s in %s", def.n, t.id, t.room))
			local p = o.prop
			local h = handle(o.model, o.cf * CFrame.new(0, 4, if p.slim then 0.6 else -p.d * 1.4 + 1))
			W.things[t.id] = { id = t.id, kind = t.kind, def = t, model = o.model, prop = o, prompt = prompt(h, t.id, t.label or "Use", t.what, t.hold) }
		else
			table.insert(loose, t)
		end
	end
	for _, name in order do
		local r = plan.rooms[name]
		local st = Styles[r.style]
		local list = r.def.decor or st.decor or {}
		local names = {}
		for q in list do
			table.insert(names, q)
		end
		table.sort(names, function(a, b)
			local x, y = Props[a].w * Props[a].d, Props[b].w * Props[b].d
			return if x == y then a < b else x > y
		end)
		for _, q in names do
			local n = list[q]
			if n > 0 and n < 1 then
				n = math.floor(r.w * r.d * n)
			end
			for _ = 1, n do
				B.place(W, r, q)
			end
		end
	end
	for _, t in loose do
		local r = plan.rooms[t.room]
		local info = W.rooms[t.room]
		local cf, shelf
		if t.shelf then -- anywhere on the tape shelves; the catalogue knows where
			local at = {}
			for i, s in info.spots do
				if s.from.name == "tapes" then
					table.insert(at, i)
				end
			end
			local s = table.remove(info.spots, at[W.dice(1, #at)])
			cf = s.cf
			shelf = t.room .. ((s.from.cells[1][2] - r.z + 1) // 3)
		end
		for i, s in if cf then {} else info.spots do
			if not t.on or s.from.name == t.on then
				cf = s.cf
				table.remove(info.spots, i)
				break
			end
		end
		if not cf then -- on the floor by a wall, where one can get to it
			for _, c in wallCells(r) do
				local k = key(c[1], c[2])
				if not plan.blocked[k] and not W.used[k] and not plan.edges[c[4]] then
					W.used[k] = true
					cf = CFrame.new(Layout.center(c[1], c[2])) * CFrame.Angles(0, math.rad(SIDES[c[3]]), 0) * CFrame.new(0, 0.02, 0.8)
					break
				end
			end
		end
		assert(cf, string.format("chapter %d: %s finds no place in %s", def.n, t.id, t.room))
		local look = t.look or (if t.kind == "battery" then "battery" elseif t.kind == "doc" then "doc" else "box")
		local m = B.item(info.model, look, cf * CFrame.Angles(0, math.rad(W.dice(-25, 25)), 0))
		local h = handle(m, cf * CFrame.new(0, 0.4, 0))
		local glint = Instance.new("PointLight")
		glint.Range, glint.Brightness, glint.Color = 4, 0.5, Kit.rgb(0xfff2d0)
		glint.Parent = h
		W.things[t.id] = { id = t.id, kind = t.kind, def = t, model = m, item = true, shelf = shelf, prompt = prompt(h, t.id, t.label or "Take", t.what, t.hold) }
	end
	for i, o in W.hides do
		local id = "hide:" .. i
		local h = handle(o.model, o.cf * CFrame.new(0, 3, -o.prop.d * 1.2))
		W.things[id] = { id = id, kind = "hide", model = o.model, prop = o, prompt = prompt(h, id, if o.name == "locker" then "Hide inside" else "Hide underneath", "") }
	end
	return W
end
return B
