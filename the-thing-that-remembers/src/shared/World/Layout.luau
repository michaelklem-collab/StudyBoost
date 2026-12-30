--!strict
-- A chapter's floor plan as plain data: which cell belongs to which room, and what stands between two
-- cells. The builder makes walls from it, the Remnant finds its way with it, the tests check it.
local L = {}
export type Door = { id: string, a: string, b: string, kind: string, x: number, z: number, wide: number, side: number, pos: Vector3, yaw: number, open: boolean, locked: any, def: any }
export type Room = { name: string, x: number, z: number, w: number, d: number, style: string, def: any, doors: { Door } }
L.CELL = 4
local SPAN = 4096
function L.key(x: number, z: number): number
	return x * SPAN + z
end
-- side 0: the wall at the +X end of the cell, side 1: at its +Z end
function L.edge(x: number, z: number, side: number): number
	return (x * SPAN + z) * 2 + side
end
function L.center(x: number, z: number): Vector3
	return Vector3.new((x + 0.5) * 4, 0, (z + 0.5) * 4)
end
function L.cell(p: Vector3): (number, number)
	return math.floor(p.X / 4), math.floor(p.Z / 4)
end

function L.compile(def: any)
	local rooms: { [string]: Room }, cells: { [number]: string }, edges: { [number]: Door }, doors: { [string]: Door } = {}, {}, {}, {}
	for name, r in def.rooms do
		local room: Room = { name = name, x = r[1], z = r[2], w = r[3], d = r[4], style = r[5], def = r, doors = {} }
		rooms[name] = room
		for x = room.x, room.x + room.w - 1 do
			for z = room.z, room.z + room.d - 1 do
				local k = L.key(x, z)
				assert(not cells[k], string.format("chapter %d: %s lies on %s at %d,%d", def.n, name, cells[k] or "", x, z))
				cells[k] = name
			end
		end
	end
	for i, q in def.doors do
		local a, b = assert(rooms[q[1]], "no room " .. q[1]), assert(rooms[q[2]], "no room " .. q[2])
		local side, line, from, to
		if a.x + a.w == b.x or b.x + b.w == a.x then
			side, line = 0, if a.x + a.w == b.x then b.x - 1 else a.x - 1
			from, to = math.max(a.z, b.z), math.min(a.z + a.d, b.z + b.d) - 1
		elseif a.z + a.d == b.z or b.z + b.d == a.z then
			side, line = 1, if a.z + a.d == b.z then b.z - 1 else a.z - 1
			from, to = math.max(a.x, b.x), math.min(a.x + a.w, b.x + b.w) - 1
		end
		local where = string.format("chapter %d: %s-%s", def.n, q[1], q[2])
		assert(side and from <= to, where .. " do not touch")
		local wide = q.wide or 1
		if wide == 0 then -- the whole length they share
			wide = to - from + 1
		end
		local at = if q.at then from + q.at else (from + to - wide + 1) // 2
		assert(at >= from and at + wide - 1 <= to, where .. " does not fit")
		local kind = q.kind or "door"
		local mid = at + (wide - 1) / 2
		local door: Door = {
			id = q.id or ("d" .. i), a = q[1], b = q[2], kind = kind, wide = wide, side = side, def = q,
			x = if side == 0 then line else at, z = if side == 0 then at else line,
			pos = if side == 0 then Vector3.new((line + 1) * 4, 0, (mid + 0.5) * 4) else Vector3.new((mid + 0.5) * 4, 0, (line + 1) * 4),
			yaw = if side == 0 then 90 else 0,
			open = kind == "open", locked = q.lock or false,
		}
		assert(not doors[door.id], where .. " id twice")
		doors[door.id] = door
		table.insert(a.doors, door)
		table.insert(b.doors, door)
		for n = 0, wide - 1 do
			local e = if side == 0 then L.edge(line, at + n, 0) else L.edge(at + n, line, 1)
			assert(not edges[e], where .. " two doors in one place")
			edges[e] = door
		end
	end
	return { rooms = rooms, cells = cells, edges = edges, doors = doors, blocked = {} :: { [number]: boolean }, def = def }
end
export type Plan = typeof(L.compile({} :: any))
return L
