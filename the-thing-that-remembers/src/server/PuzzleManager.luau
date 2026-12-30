--!nonstrict
-- Every puzzle is solved here and nowhere else; a client only says what it would like to try.
local Shared = game:GetService("ReplicatedStorage").Shared
local Puzzle = require(Shared.Story.Puzzle)
local G = require(script.Parent.Game)
local P = { state = {} }

function P.reset()
	P.state = {}
end
function P.view(t: any) -- what a client may know about this puzzle
	local d: any = t.def
	local s = P.state[t.id]
	if not s then
		s = {}
		P.state[t.id] = s
		if d.type == "route" then
			s.board = Puzzle.route(d.size, d.seed + G.seed)
		elseif d.type == "order" then
			s.cards = Puzzle.shuffle(d.items, d.n or #d.id + G.seed)
		elseif d.type == "catalog" then
			s.found = {}
		end
	end
	local v = { id = t.id, type = d.type, title = d.title, ends = d.ends, board = s.board, cards = s.cards, done = G.used[t.id] == true }
	if d.type == "catalog" then
		v.names = table.clone(d.others)
		for _, n in d.names do
			table.insert(v.names, n)
		end
		table.sort(v.names)
		v.found = s.found
	end
	return v
end
-- returns ok, what to tell the player, view
function P.try(t: any, a: any, b: any): (boolean, string?, any)
	local d: any = t.def
	local kind: any = d.type
	local v = P.view(t)
	local s = P.state[t.id]
	if G.used[t.id] and kind ~= "catalog" then
		return false, nil, v
	end
	if kind == "route" then
		if type(a) ~= "number" or not s.board.tiles[a] then
			return false, nil, v
		end
		s.board.tiles[a] = Puzzle.turn(s.board.tiles[a])
		local _, ok = Puzzle.lit(s.board)
		if ok then
			G.solve(t)
		end
		return ok, nil, P.view(t)
	elseif kind == "order" then
		if type(a) ~= "table" or #a ~= #d.items then
			return false, nil, v
		end
		local right = 0
		for i, n in d.items do
			if a[i] == n then
				right += 1
			end
		end
		if right == #d.items then
			G.solve(t)
			return true, nil, P.view(t)
		end
		return false, if right == 0 then "Nothing is where it belongs." else string.format("%d of %d are right.", right, #d.items), v
	elseif kind == "tune" then
		if type(a) == "number" and a == a and math.abs(a - d.target) < 0.25 then
			G.solve(t)
			return true, nil, P.view(t)
		end
		return false, nil, v
	elseif kind == "catalog" then
		if type(a) ~= "string" or not table.find(v.names, a) then
			return false, nil, v
		end
		local i = table.find(d.names, a)
		if not i then
			return false, "Lent out. Never returned.", v
		end
		local reel = G.W.things[d.reels[i]]
		s.found[a] = reel.shelf
		local n = 0
		for _ in s.found do
			n += 1
		end
		if n == #d.names and not G.used[t.id] then
			G.solve(t)
		end
		return true, "Shelf " .. reel.shelf, P.view(t)
	end
	_ = b
	return false, nil, v
end
return P
