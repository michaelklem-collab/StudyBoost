--!native
--!nonstrict
-- What holds a block up: a chain of blocks, side by side or on top of each other, down to the ground.
local Grid = require(script.Parent.Grid)
local read = buffer.readu8
local S = {}
local GROUND = 2 -- blocks up to this layer are the ground
local HELD = {}
for k in Grid.hp do
	HELD[k] = true
end
local Blocks = require(script.Parent.Blocks)
HELD[Blocks.Water] = nil

-- Starts at block i and looks for the ground. Returns nil when it is held (or when there is so much
-- of it that it counts as held), else the list of blocks that hang in the air together.
function S.hanging(g, i: number, most: number, known: any?): { number }?
	local sx, layer, t = g.sx, g.sx * g.sz, g.t
	local n = g.n
	local seen, list, open, top = { [i] = true }, {}, { i }, 1
	while top > 0 do
		local c = open[top]
		open[top] = nil
		top -= 1
		if c // layer <= GROUND or (known and known[c]) then
			if known then
				for k in seen do
					known[k] = true
				end
			end
			return nil
		end
		table.insert(list, c)
		if #list > most then
			return nil
		end
		local x, z = c % sx, c % layer // sx
		-- the one below is looked at first
		if c + layer < n and HELD[read(t, c + layer)] and not seen[c + layer] then
			seen[c + layer] = true
			top += 1
			open[top] = c + layer
		end
		if x > 0 and HELD[read(t, c - 1)] and not seen[c - 1] then
			seen[c - 1] = true
			top += 1
			open[top] = c - 1
		end
		if x < sx - 1 and HELD[read(t, c + 1)] and not seen[c + 1] then
			seen[c + 1] = true
			top += 1
			open[top] = c + 1
		end
		if z > 0 and HELD[read(t, c - sx)] and not seen[c - sx] then
			seen[c - sx] = true
			top += 1
			open[top] = c - sx
		end
		if z < g.sz - 1 and HELD[read(t, c + sx)] and not seen[c + sx] then
			seen[c + sx] = true
			top += 1
			open[top] = c + sx
		end
		if HELD[read(t, c - layer)] and not seen[c - layer] then
			seen[c - layer] = true
			top += 1
			open[top] = c - layer
		end
	end
	return list
end

-- everything in the whole map that hangs in the air
function S.loose(g): { number }
	local known, out, done = {}, {}, {}
	for i = g.sx * g.sz * (GROUND + 1), g.n - 1 do
		if HELD[read(g.t, i)] and not known[i] and not done[i] then
			local list = S.hanging(g, i, 1e6, known)
			for _, c in list or {} do
				done[c] = true
				table.insert(out, c)
			end
		end
	end
	return out
end
return S
