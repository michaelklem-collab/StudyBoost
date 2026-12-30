--!native
--!nonstrict
-- Turns blocks into as few boxes as possible: neighbours of the same kind and shade become one.
local Grid = require(script.Parent.Grid)
local M = {}
local shade, DIR = Grid.shade, Grid.dir
local read = buffer.readu8

-- boxes for the blocks inside a range. want(i, kind) may leave some out. cracked[i] marks damaged
-- blocks. plain = one shade only (fewer parts, for weak devices).
-- Each box: {x, y, z, w, h, d, kind, shade, cracked}
function M.boxes(g, x0, y0, z0, x1, y1, z1, cracked, plain: boolean?, list: any?)
	local out = {}
	local sx, sz, t = g.sx, g.sz, g.t
	local W, D = x1 - x0 + 1, z1 - z0 + 1
	local keys = table.create(W * D * (y1 - y0 + 1), 0)
	local n = 0
	for y = y0, y1 do
		for z = z0, z1 do
			local i = x0 + sx * (z + sz * y)
			for x = x0, x1 do
				n += 1
				local k = read(t, i)
				if k ~= 0 and (not list or list[i]) then
					keys[n] = k * 16 + (if plain and DIR[k] == nil then 1 else shade(k, x, y, z)) + (if cracked and cracked[i] then 8 else 0)
				end
				i += 1
			end
		end
	end
	local layer = W * D
	local H = y1 - y0 + 1
	for y = 0, H - 1 do
		for z = 0, D - 1 do
			local x = 0
			while x < W do
				local at = x + W * z + layer * y + 1
				local key = keys[at]
				if key == 0 then
					x += 1
					continue
				end
				local dir = DIR[key // 16]
				local w, d, h = 1, 1, 1
				if dir ~= 0 and dir ~= 2 then
					while x + w < W and keys[at + w] == key do
						w += 1
					end
				end
				if dir ~= 1 and dir ~= 3 then
					while z + d < D do
						local row = at + W * d
						local same = true
						for i = row, row + w - 1 do
							if keys[i] ~= key then
								same = false
								break
							end
						end
						if not same then
							break
						end
						d += 1
					end
				end
				if dir == nil then
					while y + h < H do
						local same = true
						for zz = 0, d - 1 do
							local row = at + W * zz + layer * h
							for i = row, row + w - 1 do
								if keys[i] ~= key then
									same = false
									break
								end
							end
							if not same then
								break
							end
						end
						if not same then
							break
						end
						h += 1
					end
				end
				for yy = 0, h - 1 do
					for zz = 0, d - 1 do
						local row = at + W * zz + layer * yy
						for i = row, row + w - 1 do
							keys[i] = 0
						end
					end
				end
				table.insert(out, { x0 + x, y0 + y, z0 + z, w, h, d, key // 16, key % 8, key % 16 >= 8 })
				x += w
			end
		end
	end
	return out
end
return M
