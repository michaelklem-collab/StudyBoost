--!strict
-- Finding the way: first which doors to go through, then, in each room, how to get round
-- the furniture.

local Nav = {}

local CELL = 1
local GIRTH = 0.7 -- how close to a table's edge one of them passes
local FRESH = 20 -- furniture moves, now and then

type Grid = { w: number, d: number, x: number, z: number, full: { boolean }, at: number }
local grids: { [any]: Grid } = setmetatable({}, { __mode = "k" }) :: any

local function gridOf(level: any, room: any): Grid
	local kept = grids[room]
	if kept and os.clock() - kept.at < FRESH then
		return kept
	end
	local grid: Grid = {
		w = math.max(1, math.floor(room.w / CELL)),
		d = math.max(1, math.floor(room.d / CELL)),
		x = level.origin.X + room.x,
		z = level.origin.Z + room.z,
		full = {},
		at = os.clock(),
	}
	local sx, sz = room.w / grid.w, room.d / grid.d
	for _, part in room.model:GetDescendants() do
		if not part:IsA("BasePart") or not part.CanCollide then
			continue
		end
		local up = part.Position.Y - level.origin.Y
		local half = part.Size / 2
		local right, top, look = part.CFrame.RightVector, part.CFrame.UpVector, part.CFrame.LookVector
		local tall = math.abs(right.Y) * half.X + math.abs(top.Y) * half.Y + math.abs(look.Y) * half.Z
		if up + tall < 0.8 or up - tall > 4.5 then
			continue
		end
		local wide = math.abs(right.X) * half.X + math.abs(top.X) * half.Y + math.abs(look.X) * half.Z + GIRTH
		local deep = math.abs(right.Z) * half.X + math.abs(top.Z) * half.Y + math.abs(look.Z) * half.Z + GIRTH
		local px, pz = part.Position.X - grid.x, part.Position.Z - grid.z
		for i = math.max(0, math.floor((px - wide) / sx)), math.min(grid.w - 1, math.floor((px + wide) / sx)) do
			for k = math.max(0, math.floor((pz - deep) / sz)), math.min(grid.d - 1, math.floor((pz + deep) / sz)) do
				local spot = Vector3.new(grid.x + (i + 0.5) * sx, part.Position.Y, grid.z + (k + 0.5) * sz)
				local own = part.CFrame:PointToObjectSpace(spot)
				if math.abs(own.X) < half.X + GIRTH and math.abs(own.Z) < half.Z + GIRTH and math.abs(own.Y) < half.Y + GIRTH then
					grid.full[k * grid.w + i + 1] = true
				end
			end
		end
	end
	grids[room] = grid
	return grid
end

-- From one side of a room to the other. Adds the corners to turn at, and `to`, to `out`.
local function cross(level: any, room: any, from: Vector3, to: Vector3, out: { Vector3 })
	local grid = gridOf(level, room)
	local sx, sz = room.w / grid.w, room.d / grid.d
	local function free(at: Vector3): boolean
		local i, k = math.floor((at.X - grid.x) / sx), math.floor((at.Z - grid.z) / sz)
		return i < 0 or k < 0 or i >= grid.w or k >= grid.d or not grid.full[k * grid.w + i + 1]
	end
	local function straight(a: Vector3, b: Vector3): boolean
		local steps = math.ceil((b - a).Magnitude / 0.7)
		for n = 1, steps - 1 do
			if not free(a:Lerp(b, n / steps)) then
				return false
			end
		end
		return true
	end
	if straight(from, to) then
		table.insert(out, to)
		return
	end
	-- The nearest clear cell to a point that may itself be up against something.
	local function near(at: Vector3): number?
		local ci = math.clamp(math.floor((at.X - grid.x) / sx), 0, grid.w - 1)
		local ck = math.clamp(math.floor((at.Z - grid.z) / sz), 0, grid.d - 1)
		for ring = 0, 4 do
			for i = math.max(0, ci - ring), math.min(grid.w - 1, ci + ring) do
				for k = math.max(0, ck - ring), math.min(grid.d - 1, ck + ring) do
					if math.max(math.abs(i - ci), math.abs(k - ck)) == ring and not grid.full[k * grid.w + i + 1] then
						return k * grid.w + i
					end
				end
			end
		end
		return nil
	end
	local start, finish = near(from), near(to)
	if not start or not finish then
		table.insert(out, to)
		return
	end
	-- Outwards from the far end, so that following `back` leads there.
	local back: { [number]: number } = { [finish] = finish }
	local queue, head = { finish }, 1
	while queue[head] and not back[start] do
		local cell = queue[head]
		head += 1
		local i, k = cell % grid.w, cell // grid.w
		for _, way in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local ni, nk = i + way[1], k + way[2]
			if ni >= 0 and nk >= 0 and ni < grid.w and nk < grid.d then
				local other = nk * grid.w + ni
				if not back[other] and not grid.full[other + 1] then
					back[other] = cell
					table.insert(queue, other)
				end
			end
		end
	end
	if not back[start] then
		table.insert(out, to)
		return
	end
	local cells: { Vector3 } = {}
	local at = start
	while true do
		table.insert(cells, Vector3.new(grid.x + (at % grid.w + 0.5) * sx, from.Y, grid.z + (at // grid.w + 0.5) * sz))
		if back[at] == at then
			break
		end
		at = back[at]
	end
	if free(to) then
		table.insert(cells, to)
	end
	-- Pull it tight.
	local here, n = from, 1
	while n <= #cells do
		local far = n
		while far < #cells and straight(here, cells[far + 1]) do
			far += 1
		end
		here = cells[far]
		table.insert(out, here)
		n = far + 1
	end
end

-- The points to walk through, ending at `goal`. Nil when there is no way.
-- `pass` decides whether a door can be used.
function Nav.route(level: any, from: Vector3, goal: Vector3, pass: (door: any) -> boolean): { Vector3 }?
	local start, finish = level:roomAt(from), level:roomAt(goal)
	if not start or not finish then
		return nil
	end
	if start == finish then
		local points = {}
		cross(level, start, from, goal, points)
		return points
	end
	-- Dijkstra over doors; there are never more than a few dozen.
	local cost: { [any]: number }, back: { [any]: any }, done: { [any]: boolean } = {}, {}, {}
	local side: { [any]: any } = {} -- the room beyond each door
	for _, door in start.doors do
		if pass(door) then
			cost[door] = (door.at - from).Magnitude
			side[door] = if door.a == start then door.b else door.a
		end
	end
	while true do
		local best: any, least = nil, math.huge
		for door, c in cost do
			if not done[door] and c < least then
				best, least = door, c
			end
		end
		if not best then
			return nil
		end
		done[best] = true
		local room = side[best]
		if room == finish then
			local through: { any } = {}
			local door = best
			while door do
				table.insert(through, 1, door)
				door = back[door]
			end
			local points = {}
			local at, inside = from, start
			for _, each: any in through do
				-- Step cleanly through the frame rather than cutting its corner.
				local into: Vector3 = if each.b == side[each] then each.face.LookVector else -each.face.LookVector
				cross(level, inside, at, each.at - into * 1.8, points)
				at = each.at + into * 1.8
				table.insert(points, at)
				inside = side[each]
			end
			cross(level, inside, at, goal, points)
			return points
		end
		for _, door in room.doors do
			if not done[door] and pass(door) then
				local c = least + (door.at - best.at).Magnitude
				if not cost[door] or c < cost[door] then
					cost[door] = c
					back[door] = best
					side[door] = if door.a == room then door.b else door.a
				end
			end
		end
	end
end

function Nav.length(from: Vector3, points: { Vector3 }): number
	local total, at = 0, from
	for _, p in points do
		total += (p - at).Magnitude
		at = p
	end
	return total
end

return Nav
