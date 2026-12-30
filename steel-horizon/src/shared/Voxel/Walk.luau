--!native
--!nonstrict
-- Ways through a block map for soldiers without a player: A* over the blocks one can stand in.
-- Works on the blocks as they are now, so holes in walls become new ways at once.
local Grid = require(script.Parent.Grid)
local Settings = require(script.Parent.Settings)
local DIR = Grid.dir
local abs, max = math.abs, math.max
local W = {}

-- the block to stand in at or below a place; looks a little to the sides when there is none
function W.near(g, p: Vector3): (number?, number?, number?)
	local x, y, z = g:cell(p + Vector3.new(0, 0.4, 0))
	for r = 0, 3 do
		for dx = -r, r do
			for dz = -r, r do
				if max(abs(dx), abs(dz)) == r then
					for yy = y + 1, max(1, y - 6), -1 do
						if g:stand(x + dx, yy, z + dz) then
							return x + dx, yy, z + dz
						end
					end
				end
			end
		end
	end
	return nil
end

local STEPS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
-- from, to: places in the world. Returns a list of { Vector3 at the feet, jump } or nil.
function W.path(g, from: Vector3, to: Vector3, most: number?)
	local ax, ay, az = W.near(g, from)
	local bx, by, bz = W.near(g, to)
	if not ax or not bx then
		return nil
	end
	local start, goal = g:index(ax, ay, az), g:index(bx, by, bz)
	local cost, came, hop, closed = { [start] = 0 }, {}, {}, {}
	local heap, keys, n = { start }, { 0 }, 1
	local seen, best, bestH = 0, start, 1e9
	most = most or 9000
	while n > 0 do
		local cur = heap[1]
		local last, lk = heap[n], keys[n]
		heap[n], keys[n] = nil, nil
		n -= 1
		if n > 0 then
			local i = 1
			while true do
				local c = i * 2
				if c > n then
					break
				end
				if c < n and keys[c + 1] < keys[c] then
					c += 1
				end
				if keys[c] >= lk then
					break
				end
				heap[i], keys[i] = heap[c], keys[c]
				i = c
			end
			heap[i], keys[i] = last, lk
		end
		if closed[cur] then
			continue
		end
		closed[cur] = true
		if cur == goal then
			best = goal
			break
		end
		seen += 1
		if seen > most then
			break
		end
		local x, y, z = g:xyz(cur)
		local base = cost[cur]
		for _, s in STEPS do
			local nx, nz = x + s[1], z + s[2]
			local ny, c, jump = nil, 1, false
			if g:stand(nx, y, nz) then
				ny = y
			elseif g:stand(nx, y + 1, nz) then
				-- up: over a stair, or a jump, with room for the head
				if not g:solid(x, y + 2, z) then
					ny = y + 1
					if not DIR[g:get(x, y, z)] then
						c, jump = 2.6, true
					end
				end
			elseif not g:solid(nx, y, nz) and not g:solid(nx, y + 1, nz) then
				for d = 1, 5 do
					if g:stand(nx, y - d, nz) then
						ny, c = y - d, 1 + d * 0.4
						break
					elseif g:solid(nx, y - d, nz) then
						break
					end
				end
			elseif g:stand(nx, y + 2, nz) and not g:solid(x, y + 2, z) and not g:solid(x, y + 3, z) then
				ny, c, jump = y + 2, 5, true
			end
			if ny then
				local to_ = g:index(nx, ny, nz)
				if not closed[to_] then
					local nc = base + c
					if not cost[to_] or nc < cost[to_] then
						cost[to_], came[to_], hop[to_] = nc, cur, jump
						local h = abs(nx - bx) + abs(nz - bz) + abs(ny - by) * 0.8
						if h < bestH then
							best, bestH = to_, h
						end
						n += 1
						local key = nc + h
						local i = n
						while i > 1 and keys[i // 2] > key do
							heap[i], keys[i] = heap[i // 2], keys[i // 2]
							i //= 2
						end
						heap[i], keys[i] = to_, key
					end
				end
			end
		end
	end
	local list, at = {}, best
	while at and at ~= start do
		table.insert(list, 1, { g:foot(g:xyz(at)), hop[at] })
		at = came[at]
	end
	return list, best == goal, seen
end
W.CELL = Settings.CELL
return W
