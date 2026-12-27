--!strict
-- Finding the way. Rooms are boxes, so inside one a straight line is always clear, and
-- the only question is which doors to go through.

local Nav = {}

-- The points to walk through, ending at `goal`. Nil when there is no way.
-- `pass` decides whether a door can be used.
function Nav.route(level: any, from: Vector3, goal: Vector3, pass: (door: any) -> boolean): { Vector3 }?
	local start, finish = level:roomAt(from), level:roomAt(goal)
	if not start or not finish then
		return nil
	end
	if start == finish then
		return { goal }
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
			local points = { goal }
			local door = best
			while door do
				-- Step cleanly through the frame rather than cutting its corner.
				local into = if door.b == side[door] then door.face.LookVector else -door.face.LookVector
				table.insert(points, 1, door.at + into * 1.8)
				table.insert(points, 1, door.at - into * 1.8)
				door = back[door]
			end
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
