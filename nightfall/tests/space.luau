-- What's solid and where, worked out from the parts themselves: what a ray would hit,
-- where somebody could stand, and the way from one place to another.

local roblox = require("@lune/roblox")
local V3 = roblox.Vector3
local Mock = require("./mock")

local Space = {}
Space.__index = Space

local CELL = 4

function Space.new(model: any): any
	local self = setmetatable({ model = model, cells = {}, ground = {}, count = 0, at = Mock.now() }, Space)
	for _, item in model:GetDescendants() do
		local d = Mock.data(item)
		if d.class == "Part" and (d.props.CanCollide or d.props.CanQuery or d.attributes.Solid) then
			local cf, size = d.props.CFrame, d.props.Size / 2
			local r, u, l = cf.RightVector * size.X, cf.UpVector * size.Y, cf.LookVector * size.Z
			local ex = math.abs(r.X) + math.abs(u.X) + math.abs(l.X)
			local ey = math.abs(r.Y) + math.abs(u.Y) + math.abs(l.Y)
			local ez = math.abs(r.Z) + math.abs(u.Z) + math.abs(l.Z)
			local p = cf.Position
			local box = {
				d = d,
				cf = cf,
				inverse = cf:Inverse(),
				size = size,
				low = p.Y - ey,
				high = p.Y + ey,
				name = item.Name,
				item = item,
				ball = d.props.Shape ~= nil and tostring(d.props.Shape) ~= "Block",
			}
			for x = math.floor((p.X - ex) / CELL), math.floor((p.X + ex) / CELL) do
				for z = math.floor((p.Z - ez) / CELL), math.floor((p.Z + ez) / CELL) do
					local key = x * 100000 + z
					local list = self.cells[key]
					if not list then
						list = {}
						self.cells[key] = list
					end
					table.insert(list, box)
				end
			end
			self.count += 1
		end
	end
	return self
end

local function hit(box: any, from: any, way: any): number?
	local o = box.inverse:PointToWorldSpace(from)
	local v = box.inverse:VectorToWorldSpace(way)
	local near, far = 0, 1
	for _, axis in { "X", "Y", "Z" } do
		local p, q, s = o[axis], v[axis], box.size[axis]
		if math.abs(q) < 1e-9 then
			if math.abs(p) > s then
				return nil
			end
		else
			local a, b = (-s - p) / q, (s - p) / q
			if a > b then
				a, b = b, a
			end
			near, far = math.max(near, a), math.min(far, b)
			if near > far then
				return nil
			end
		end
	end
	return if near > 0 then near else nil -- rays that start inside don't count, as in Roblox
end

function Space.ray(self: any, from: any, way: any): any
	local best, which = 1.1, nil
	local seen = {}
	local steps = math.max(1, math.ceil(V3.new(way.X, 0, way.Z).Magnitude / (CELL * 0.45)))
	for i = 0, steps do
		local p = from + way * (i / steps)
		local key = math.floor(p.X / CELL) * 100000 + math.floor(p.Z / CELL)
		if not seen[key] then
			seen[key] = true
			for _, box in self.cells[key] or {} do
				if box.d.props.CanQuery ~= false and not box.d.destroyed then
					local t = hit(box, from, way)
					if t and t < best then
						best, which = t, box
					end
				end
			end
		end
	end
	if which then
		return from + way * best, which
	end
	return nil, nil
end

-- Room for a body whose feet are at y.
function Space.free(self: any, x: number, z: number, y: number, radius: number?, pass: ((any) -> boolean)?): (boolean, any)
	local r = radius or 0.9
	local door = nil
	local seen = {}
	for _, cx in { math.floor((x - r) / CELL), math.floor((x + r) / CELL) } do
		for _, cz in { math.floor((z - r) / CELL), math.floor((z + r) / CELL) } do
			for _, box in self.cells[cx * 100000 + cz] or {} do
				if not seen[box] and box.d.props.CanCollide and not box.d.destroyed and box.high > y + 1.1 and box.low < y + 5 then
					seen[box] = true
					local mid = math.clamp(y + 2.6, box.low, box.high)
					local o = box.inverse:PointToWorldSpace(V3.new(x, mid, z))
					local dx, dz, dy = math.max(0, math.abs(o.X) - box.size.X), math.max(0, math.abs(o.Z) - box.size.Z), math.max(0, math.abs(o.Y) - box.size.Y)
					if dx * dx + dz * dz + dy * dy < r * r then
						if not pass or not pass(box) then
							return false, box
						end
						door = box
					end
				end
			end
		end
	end
	return true, door
end

function Space.floor(self: any, x: number, z: number, y: number): number?
	local at = self:ray(V3.new(x, y + 3, z), V3.new(0, -9, 0))
	return if at then at.Y else nil
end

-- A* over one-stud squares. `through(box)` says whether something solid could be opened.
function Space.path(self: any, from: any, to: any, near: number, through: ((any) -> boolean)?, bounds: any): { any }?
	local y = bounds.y
	local sx, sz = math.floor(from.X), math.floor(from.Z)
	local cost = {}
	local back = {}
	local heap = {}
	local function push(key, f)
		table.insert(heap, { key, f })
		local i = #heap
		while i > 1 do
			local p = i // 2
			if heap[p][2] <= heap[i][2] then
				break
			end
			heap[p], heap[i] = heap[i], heap[p]
			i = p
		end
	end
	local function pop()
		local top = heap[1]
		heap[1] = heap[#heap]
		heap[#heap] = nil
		local i = 1
		while true do
			local a, b, s = i * 2, i * 2 + 1, i
			if heap[a] and heap[a][2] < heap[s][2] then
				s = a
			end
			if heap[b] and heap[b][2] < heap[s][2] then
				s = b
			end
			if s == i then
				break
			end
			heap[s], heap[i] = heap[i], heap[s]
			i = s
		end
		return top[1]
	end
	local W = 4096
	local function id(x, z)
		return (x + 40000) * W * 32 + (z + 40000)
	end
	local pos = {}
	local start = id(sx, sz)
	cost[start] = 0
	pos[start] = { sx, sz }
	push(start, 0)
	local closed = {}
	local count = 0
	while #heap > 0 do
		local key = pop()
		if closed[key] then
			continue
		end
		closed[key] = true
		count += 1
		if count > 60000 then
			return nil
		end
		local x, z = pos[key][1], pos[key][2]
		local dx, dz = x + 0.5 - to.X, z + 0.5 - to.Z
		if dx * dx + dz * dz < near * near then
			local path = {}
			local at: any = key
			while at do
				table.insert(path, 1, V3.new(pos[at][1] + 0.5, y, pos[at][2] + 0.5))
				at = back[at]
			end
			return path
		end
		for ox = -1, 1 do
			for oz = -1, 1 do
				if ox ~= 0 or oz ~= 0 then
					local nx, nz = x + ox, z + oz
					local nk = id(nx, nz)
					if not closed[nk] and nx >= bounds.x0 and nx <= bounds.x1 and nz >= bounds.z0 and nz <= bounds.z1 then
						local free, door = self:free(nx + 0.5, nz + 0.5, y, nil, through)
						local extra = if door then 3 else 0
						if free then
							local c = cost[key] + math.sqrt(ox * ox + oz * oz) + extra
							if not cost[nk] or c < cost[nk] then
								cost[nk] = c
								back[nk] = key
								pos[nk] = { nx, nz }
								push(nk, c + math.sqrt((nx - to.X) ^ 2 + (nz - to.Z) ^ 2))
							end
						end
					end
				end
			end
		end
	end
	return nil
end

return Space
