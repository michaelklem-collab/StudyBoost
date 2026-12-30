--!strict
-- Ways and lines of sight on the floor plan.
local Layout = require(script.Parent.Layout)
local N = {}
type Plan = Layout.Plan
local key, edge = Layout.key, Layout.edge
local STEPS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

local function between(plan: Plan, x: number, z: number, dx: number, dz: number): Layout.Door?
	return plan.edges[if dx == 1 then edge(x, z, 0) elseif dx == -1 then edge(x - 1, z, 0) elseif dz == 1 then edge(x, z, 1) else edge(x, z - 1, 1)]
end
-- may one walk from this cell to the next? It can open doors that are not locked.
function N.step(plan: Plan, x: number, z: number, dx: number, dz: number): boolean
	local a, b = plan.cells[key(x, z)], plan.cells[key(x + dx, z + dz)]
	if not a or not b or plan.blocked[key(x + dx, z + dz)] then
		return false
	end
	if a == b then
		return true
	end
	local d = between(plan, x, z, dx, dz)
	return d ~= nil and d.kind ~= "window" and (d.open or not d.locked)
end
-- distances from one cell to everywhere
function N.flood(plan: Plan, x: number, z: number, most: number?)
	local dist, from = { [key(x, z)] = 0 }, {}
	local queue, head = { { x, z } }, 1
	while queue[head] do
		local q = queue[head]
		head += 1
		local k = key(q[1], q[2])
		local n = dist[k]
		if n < (most or 1e9) then
			for _, s in STEPS do
				local k2 = key(q[1] + s[1], q[2] + s[2])
				if not dist[k2] and N.step(plan, q[1], q[2], s[1], s[2]) then
					dist[k2], from[k2] = n + 1, k
					table.insert(queue, { q[1] + s[1], q[2] + s[2] })
				end
			end
		end
	end
	return dist, from, queue
end
function N.free(plan: Plan, p: Vector3): (number?, number?) -- the nearest cell somebody can stand in
	local x, z = Layout.cell(p)
	local best, bx, bz = 1e9, nil, nil
	for i = -2, 2 do
		for j = -2, 2 do
			local k = key(x + i, z + j)
			if plan.cells[k] and not plan.blocked[k] then
				local d = (Layout.center(x + i, z + j) - Vector3.new(p.X, 0, p.Z)).Magnitude
				if d < best then
					best, bx, bz = d, x + i, z + j
				end
			end
		end
	end
	return bx, bz
end
-- does the line from a to b pass every wall? Closed doors stop it, windows do not.
function N.sees(plan: Plan, a: Vector3, b: Vector3): boolean
	local dx, dz = b.X - a.X, b.Z - a.Z
	local n = math.max(1, math.ceil(math.sqrt(dx * dx + dz * dz) / 0.8))
	local x, z = Layout.cell(a)
	if not plan.cells[key(x, z)] then
		return false
	end
	for i = 1, n do
		local x2, z2 = math.floor((a.X + dx * i / n) / 4), math.floor((a.Z + dz * i / n) / 4)
		while x ~= x2 or z ~= z2 do
			local sx = if x2 > x then 1 elseif x2 < x then -1 else 0
			local sz = if sx == 0 then (if z2 > z then 1 else -1) else 0
			local r, q = plan.cells[key(x, z)], plan.cells[key(x + sx, z + sz)]
			if not q then
				return false
			end
			if r ~= q then
				local d = between(plan, x, z, sx, sz)
				if not d or not (d.open or d.kind == "window") then
					return false
				end
			end
			x, z = x + sx, z + sz
		end
	end
	return true
end
-- a way from a to b as points, corners only
function N.path(plan: Plan, a: Vector3, b: Vector3): { Vector3 }?
	local ax, az = N.free(plan, a)
	local bx, bz = N.free(plan, b)
	if not ax or not bx then
		return nil
	end
	local _, from = N.flood(plan, bx :: number, bz :: number)
	local at = key(ax :: number, az :: number)
	local out = {}
	if at ~= key(bx :: number, bz :: number) and not from[at] then
		return nil
	end
	local last = nil
	while from[at] do
		local nxt = from[at]
		local dir = nxt - at
		if dir ~= last then
			table.insert(out, Layout.center(at // 4096, at % 4096))
			last = dir
		end
		at = nxt
	end
	table.insert(out, Layout.center(bx :: number, bz :: number))
	return out
end
return N
