--!strict
-- The current puzzle: tiles are turned until the current flows from the left edge to the right one.
-- Made from a seed, so server and client see the same board; only the server says when it is solved.
local Kit = require(script.Parent.Parent.World.Kit)
local P = {}
-- openings as bits: 1 up, 2 right, 4 down, 8 left
local DIR = { { 0, -1, 1, 4 }, { 1, 0, 2, 8 }, { 0, 1, 4, 1 }, { -1, 0, 8, 2 } }
export type Board = { n: number, tiles: { number }, from: number, to: number }
function P.turn(t: number): number
	return bit32.band(t * 2, 15) + (if t >= 8 then 1 else 0)
end
function P.lit(b: Board): ({ [number]: boolean }, boolean)
	local lit = {}
	local n = b.n
	local queue = {}
	local start = (b.from - 1) * n + 1
	if bit32.btest(b.tiles[start], 8) then
		lit[start] = true
		table.insert(queue, start)
	end
	while #queue > 0 do
		local i = table.remove(queue) :: number
		local x, y = (i - 1) % n, (i - 1) // n
		for _, d in DIR do
			local x2, y2 = x + d[1], y + d[2]
			local j = y2 * n + x2 + 1
			if x2 >= 0 and x2 < n and y2 >= 0 and y2 < n and not lit[j] and bit32.btest(b.tiles[i], d[3]) and bit32.btest(b.tiles[j], d[4]) then
				lit[j] = true
				table.insert(queue, j)
			end
		end
	end
	local last = b.to * n
	return lit, lit[last] == true and bit32.btest(b.tiles[last], 2)
end
function P.route(n: number, seed: number): (Board, { number }) -- the board, and how often each tile must be turned
	local dice = Kit.dice(seed)
	local from, to = dice(1, n), dice(1, n)
	local seen, way = {}, {}
	local function walk(x: number, y: number): boolean
		local i = y * n + x + 1
		seen[i] = true
		table.insert(way, i)
		if x == n - 1 and y == to - 1 and #way >= n + 1 then
			return true
		end
		local o = { 1, 2, 3, 4 }
		for k = 4, 2, -1 do
			local j = dice(1, k)
			o[k], o[j] = o[j], o[k]
		end
		for _, k in o do
			local x2, y2 = x + DIR[k][1], y + DIR[k][2]
			if x2 >= 0 and x2 < n and y2 >= 0 and y2 < n and not seen[y2 * n + x2 + 1] and walk(x2, y2) then
				return true
			end
		end
		table.remove(way)
		return false
	end
	if not walk(0, from - 1) then
		seen, way, to = {}, {}, if from == 1 then n else 1
		walk(0, from - 1)
	end
	local right: { number } = {}
	for i = 1, n * n do
		right[i] = ({ 5, 3, 3, 5, 7 })[dice(1, 5)]
	end
	for k, i in way do
		local function side(j: number?, edge: number): number
			if not j then
				return edge
			end
			local d = j - i
			return if d == 1 then 2 elseif d == -1 then 8 elseif d == n then 4 else 1
		end
		right[i] = bit32.bor(side(way[k - 1], 8), side(way[k + 1], 2))
	end
	local tiles, need = table.clone(right), {}
	for i = 1, n * n do
		need[i] = dice(0, 3)
	end
	need[way[1]] = math.max(1, need[way[1]])
	for i, k in need do
		for _ = 1, 4 - k do
			tiles[i] = P.turn(tiles[i])
		end
	end
	local b = { n = n, tiles = tiles, from = from, to = to }
	local _, ok = P.lit(b)
	if ok then
		return P.route(n, seed + 1000)
	end
	return b, need
end
-- the order in which the cards of an order puzzle lie on the table
function P.shuffle(items: { string }, seed: number): { string }
	local dice, out = Kit.dice(seed), table.clone(items)
	repeat
		for i = #out, 2, -1 do
			local j = dice(1, i)
			out[i], out[j] = out[j], out[i]
		end
	until out[1] ~= items[1] or #out < 2
	return out
end
return P
