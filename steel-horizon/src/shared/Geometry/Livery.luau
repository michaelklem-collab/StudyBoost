--!nonstrict
--!native
--!optimize 2
-- Paints the PBR texture set for a vehicle into raw RGBA buffers: camouflage,
-- panel seams, rivets, wear, dust, insignia and tactical numbers.
local Mesh = require(script.Parent.Mesh)
local Livery = {}

local noise, floor, clamp, abs, max, min = math.noise, math.floor, math.clamp, math.abs, math.max, math.min
local w8, r8 = buffer.writeu8, buffer.readu8

-- Stencil digits as stroke polylines on a 1 x 1.6 cell
local FONT = {
	["0"] = { { 0.25, 0, 0.75, 0, 1, 0.3, 1, 1.3, 0.75, 1.6, 0.25, 1.6, 0, 1.3, 0, 0.3, 0.25, 0 } },
	["1"] = { { 0.2, 0.35, 0.6, 0, 0.6, 1.6 } },
	["2"] = { { 0, 0.35, 0.25, 0, 0.75, 0, 1, 0.3, 1, 0.6, 0, 1.6, 1, 1.6 } },
	["3"] = { { 0, 0, 1, 0, 0.45, 0.68, 0.75, 0.68, 1, 0.95, 1, 1.3, 0.75, 1.6, 0.25, 1.6, 0, 1.3 } },
	["4"] = { { 0.7, 0, 0, 1.1, 1, 1.1 }, { 0.75, 0.6, 0.75, 1.6 } },
	["5"] = { { 0.95, 0, 0.1, 0, 0.05, 0.7, 0.7, 0.62, 1, 0.9, 1, 1.3, 0.75, 1.6, 0.25, 1.6, 0, 1.35 } },
	["6"] = { { 0.95, 0.25, 0.7, 0, 0.25, 0, 0, 0.3, 0, 1.3, 0.25, 1.6, 0.75, 1.6, 1, 1.3, 1, 0.95, 0.75, 0.7, 0, 0.75 } },
	["7"] = { { 0, 0, 1, 0, 0.4, 1.6 } },
	["8"] = { { 0.25, 0, 0.75, 0, 0.95, 0.25, 0.95, 0.5, 0.75, 0.74, 0.25, 0.74, 0.05, 0.5, 0.05, 0.25, 0.25, 0 }, { 0.25, 0.74, 0, 1, 0, 1.35, 0.25, 1.6, 0.75, 1.6, 1, 1.35, 1, 1, 0.75, 0.74 } },
	["9"] = { { 0.05, 1.35, 0.3, 1.6, 0.75, 1.6, 1, 1.3, 1, 0.3, 0.75, 0, 0.25, 0, 0, 0.3, 0, 0.65, 0.25, 0.9, 1, 0.85 } },
}
local function strokeDist(glyph, x, y)
	local best = 9
	for _, l in glyph do
		for i = 1, #l - 3, 2 do
			local ax, ay = l[i], l[i + 1]
			local bx, by = l[i + 2] - ax, l[i + 3] - ay
			local t = clamp(((x - ax) * bx + (y - ay) * by) / (bx * bx + by * by), 0, 1)
			local dx, dy = x - ax - bx * t, y - ay - by * t
			best = min(best, dx * dx + dy * dy)
		end
	end
	return math.sqrt(best)
end

-- where a point of the hull lands in the atlas (the same layout Mesh:finish uses)
function Livery.at(b, p, n)
	local A = Mesh.ATLAS
	local ny = if n then n.y else 1
	local u = clamp((p.z - b.z0) / max(b.z1 - b.z0, 0.01), 0, 1)
	if abs(ny) > 0.5 then
		local r = if ny > 0 then A.top else A.bottom
		return u, r[1] + 0.01 + abs(p.x) / b.w * (r[2] - r[1] - 0.02)
	end
	local r = if p.x > 0 then A.right else A.left
	return u, r[1] + 0.01 + (b.y1 - p.y) / max(b.y1 - b.y0, 0.01) * (r[2] - r[1] - 0.02)
end

local function rng(seed)
	local s = seed
	return function(a, b)
		s = (s * 1103515245 + 12345) % 2147483648
		local f = s / 2147483648
		return if a then a + (b - a) * f else f
	end
end

-- spec = {base, under, underY, patches = {{rgb, threshold, scale}}, pixel, dust, dustAmount, kind = "air"|"ground",
--         panel (m), wear, stars, numbers, seed, rough, metal}
function Livery.paint(b, spec, size: number, team, yield)
	local W, H = size, size
	local color, height = buffer.create(W * H * 4), buffer.create(W * H)
	local rough, normal = buffer.create(W * H * 4), buffer.create(W * H * 4)
	buffer.fill(height, 0, 128)
	local lenZ, lenY, halfW = b.z1 - b.z0, b.y1 - b.y0, b.w
	local rand = rng(spec.seed or 7)
	local air = spec.kind ~= "ground"
	local step = yield or function() end
	local seedf = (spec.seed or 7) * 1.37
	local regions = {
		{ Mesh.ATLAS.top, "top" },
		{ Mesh.ATLAS.bottom, "bottom" },
		{ Mesh.ATLAS.right, "right" },
		{ Mesh.ATLAS.left, "left" },
	}
	local pxZ = W / lenZ
	local rivet = if size >= 1024 then 152 elseif size >= 512 then 142 else 128 -- too big to see at small sizes
	local shade = buffer.create(W * H) -- per panel brightness
	buffer.fill(shade, 0, 128)

	for ri, reg in regions do
		local v0, v1 = floor(reg[1][1] * H), floor(reg[1][2] * H)
		local side = ri >= 3
		local ext = if side then lenY else halfW
		local rows = v1 - v0
		local pxV = rows / ext

		-- recursive panel layout -------------------------------------------
		local target = spec.panel or 1.1
		local function line(x0, y0, x1, y1, depth)
			for y = max(y0, 0), min(y1, rows - 1) do
				for x = max(x0, 0), min(x1, W - 1) do
					w8(height, (v0 + y) * W + x, depth)
				end
			end
		end
		local thick = max(1, floor(size / 1024 + 0.5))
		local function split(x0, y0, x1, y1, depth)
			local wm, hm = (x1 - x0) / pxZ, (y1 - y0) / pxV
			if depth > 9 or (wm < target * 1.5 and hm < target * 1.2) or (depth > 3 and rand() < 0.1) then
				local tone = floor(128 + rand(-9, 9) * (spec.patchy or 1))
				for y = y0, y1 - 1 do
					buffer.fill(shade, (v0 + y) * W + x0, tone, x1 - x0)
				end
				if rand() < 0.16 and wm > 0.5 and hm > 0.35 then -- access hatch
					local cx, cy = floor((x0 + x1) / 2), floor((y0 + y1) / 2)
					local rx, ry = floor(rand(0.12, 0.2) * pxZ), floor(rand(0.1, 0.16) * pxV)
					line(cx - rx, cy - ry, cx + rx, cy - ry, 70)
					line(cx - rx, cy + ry, cx + rx, cy + ry, 70)
					line(cx - rx, cy - ry, cx - rx, cy + ry, 70)
					line(cx + rx, cy - ry, cx + rx, cy + ry, 70)
				end
				return
			end
			if wm / 1.5 > hm then
				local c = floor(x0 + (x1 - x0) * rand(0.36, 0.64))
				split(x0, y0, c, y1, depth + 1)
				split(c, y0, x1, y1, depth + 1)
				line(c, y0, c + thick - 1, y1 - 1, 40)
				for y = y0 + 3, y1 - 3, max(5, floor(0.12 * pxV)) do
					if c - 3 >= 0 and c + 3 < W then
						w8(height, (v0 + y) * W + c - 3, rivet)
						w8(height, (v0 + y) * W + c + 3, rivet)
					end
				end
			else
				local c = floor(y0 + (y1 - y0) * rand(0.36, 0.64))
				split(x0, y0, x1, c, depth + 1)
				split(x0, c, x1, y1, depth + 1)
				line(x0, c, x1 - 1, c + thick - 1, 40)
				for x = x0 + 3, x1 - 3, max(5, floor(0.12 * pxZ)) do
					if c > 3 and c < rows - 4 then
						w8(height, (v0 + c - 3) * W + x, rivet)
						w8(height, (v0 + c + 3) * W + x, rivet)
					end
				end
			end
		end
		if spec.panel ~= 0 then
			split(0, 0, W, rows, 0)
		end
		step()

		-- base colour, camouflage, weathering --------------------------------
		local base, under = spec.base, spec.under or spec.base
		local underY = spec.underY or 0
		local patches = spec.patches or {}
		local dust, dustAmt = spec.dust or { 128, 112, 88 }, spec.dustAmount or 0
		local wear = spec.wear or 0.5
		local px = spec.pixel
		local R0, M0 = spec.rough or 0.5, spec.metal or 0
		for y = 0, rows - 1, 2 do
			local ov = (y + 0.5) / rows
			local py = if side then b.y1 - ov * lenY else (if ri == 1 then b.y1 else b.y0)
			local pxx = if side then 0 else ov * halfW
			for x = 0, W - 1, 2 do
				local z = b.z0 + (x + 0.5) / pxZ
				local a = if side then py else pxx
				local sz, sa = z, a
				if px then
					sz, sa = floor(z / px) * px, floor(a / px) * px
				end
				local r, g, bl
				local isUnder = ri == 2 or (side and air and py < underY + noise(z * 0.35, seedf, 3) * 0.25)
				if isUnder then
					r, g, bl = under[1], under[2], under[3]
				else
					r, g, bl = base[1], base[2], base[3]
					for k = 1, #patches do
						local p = patches[k]
						local s = p[3]
						local n = noise(sz * s + seedf * k, sa * s * 1.15 + k * 9.1, ri * 0.0 + k * 3.7) + 0.42 * noise(sz * s * 2.3, sa * s * 2.3 + k * 4.3, seedf)
						if n > p[2] then
							local c = p[1]
							r, g, bl = c[1], c[2], c[3]
						end
					end
				end
				-- streaks follow airflow on aircraft and gravity on armour
				local st = if air then noise(z * 0.5, a * 9, 5.5) else noise(z * 7, a * 0.8, 5.5)
				local fine = noise(z * 11, a * 11, 1.5)
				local m = 1 + st * 0.075 * wear + fine * 0.05 * wear
				if air and z > b.z1 - lenZ * 0.24 and not side then -- exhaust soot
					m *= 1 - 0.18 * (z - (b.z1 - lenZ * 0.24)) / (lenZ * 0.24)
				end
				r, g, bl = r * m, g * m, bl * m
				local rr = R0 + st * 0.08 + fine * 0.07
				if dustAmt > 0 then
					local low = if side then clamp(1 - (py - b.y0) / (lenY * 0.62), 0, 1) else (if ri == 2 then 1 else 0.24)
					local q = clamp(low * 1.15 + noise(z * 1.7, a * 1.9, 8.2) * 0.75, 0, 1) * dustAmt
					r, g, bl = r + (dust[1] - r) * q, g + (dust[2] - g) * q, bl + (dust[3] - bl) * q
					rr += (0.95 - rr) * q
				end
				for dy = 0, 1 do
					if y + dy < rows then
						local i0 = (v0 + y + dy) * W + x
						for dx = 0, 1 do
							local i = i0 + dx
							local s = (r8(shade, i) - 128) / 128
							local h = r8(height, i)
							local k = 1 + s
							local rough2, metal = rr, M0
							if h < 100 then
								k *= if h < 60 then 0.6 else 0.74
								rough2 += 0.15
							elseif h > 138 then
								k *= 0.93
							elseif size >= 1024 and fine > 0.56 and wear > 0.6 and not isUnder and noise(z * 3, a * 3, 2.2) > 0.28 then
								k *= 1.16
								metal = 0.7
								rough2 = 0.4
							end
							local o = i * 4
							w8(color, o, clamp(r * k, 0, 255))
							w8(color, o + 1, clamp(g * k, 0, 255))
							w8(color, o + 2, clamp(bl * k, 0, 255))
							w8(color, o + 3, 255)
							w8(rough, o, clamp(rough2 * 255, 12, 255))
							w8(rough, o + 1, clamp(metal * 255, 0, 255))
							w8(rough, o + 2, 0)
							w8(rough, o + 3, 255)
						end
					end
				end
			end
			if y % 32 == 0 then
				step()
			end
		end

		local function put(x, y, c, a)
			if x >= 0 and x < W and y >= 0 and y < rows then
				local o = ((v0 + y) * W + x) * 4
				for q = 0, 2 do
					w8(color, o + q, floor(r8(color, o + q) * (1 - a) + c[q + 1] * a))
				end
			end
		end

		-- team recognition band, so friend and foe read at a glance -------------
		if team then
			local z0, z1 = b.z1 - lenZ * 0.2, b.z1 - lenZ * 0.165
			for y = 0, rows - 1 do
				for x = floor((z0 - b.z0) * pxZ), floor((z1 - b.z0) * pxZ) do
					put(x, y, team, 0.82)
				end
			end
		end
		-- national insignia -----------------------------------------------------
		for _, s in spec.stars or {} do
			local hit = (ri == 1 and s[1] == "top") or (ri == 2 and s[1] == "bottom") or (side and s[1] == "side")
			if hit then
				local cz, ca, rad = s[2], s[3], s[4]
				local cx = (cz - b.z0) * pxZ
				local cy = if side then (b.y1 - ca) * pxV else ca * pxV
				local shape = Livery.MARKS[spec.mark or "star"]
				local wide, tall = shape[2], shape[3]
				if not side then
					wide, tall = tall, wide
				end
				local ex, ey = rad * pxZ * wide, rad * pxV * tall
				for y = floor(cy - ey), floor(cy + ey) do
					for x = floor(cx - ex), floor(cx + ex) do
						local dx, dy = (x + 0.5 - cx) / (rad * pxZ), (y + 0.5 - cy) / (rad * pxV)
						if not side then
							dx, dy = dy, dx -- point towards the nose
						end
						local c = shape[1](dx, dy)
						if c then
							put(x, y, c, 0.94)
						end
					end
				end
			end
		end
		if side then
			for _, n in spec.numbers or {} do
				local text, cz, cy, hgt, c = n[1], n[2], n[3], n[4], n[5] or { 232, 232, 228 }
				local cell = hgt / 1.9
				local width = #text * 1.45 * cell
				for y = floor((b.y1 - cy - hgt / 2) * pxV), floor((b.y1 - cy + hgt / 2) * pxV) do
					for x = floor((cz - width / 2 - b.z0) * pxZ), floor((cz + width / 2 - b.z0) * pxZ) do
						local lx = ((x + 0.5) / pxZ + b.z0 - cz + width / 2) / cell
						if ri == 3 then
							lx = width / cell - lx -- mirror so it reads correctly from the right
						end
						local ly = ((y + 0.5) / pxV - (b.y1 - cy - hgt / 2)) / cell - 0.15
						local ch = floor(lx / 1.45)
						local glyph = FONT[string.sub(text, ch + 1, ch + 1)]
						if glyph then
							local q = strokeDist(glyph, lx - ch * 1.45 - 0.22, ly)
							if q < 0.13 then
								put(x, y, c, 0.95)
							elseif q < 0.2 then
								put(x, y, n[6] or { 236, 236, 232 }, 0.9)
							end
						end
					end
				end
			end
		end
		step()
	end

	-- height -> tangent space normal map
	for y = 0, H - 1 do
		local up, dn = max(y - 1, 0) * W, min(y + 1, H - 1) * W
		local row = y * W
		for x = 0, W - 1 do
			local l, r = r8(height, row + max(x - 1, 0)), r8(height, row + min(x + 1, W - 1))
			local u, d = r8(height, up + x), r8(height, dn + x)
			local o = (row + x) * 4
			if l == r and u == d then
				w8(normal, o, 128)
				w8(normal, o + 1, 128)
				w8(normal, o + 2, 255)
			else
				local nx, ny = (l - r) / 90, (d - u) / 90
				local m = 127 / math.sqrt(nx * nx + ny * ny + 1)
				w8(normal, o, 128 + nx * m)
				w8(normal, o + 1, 128 + ny * m)
				w8(normal, o + 2, 128 + m)
			end
			w8(normal, o + 3, 255)
		end
		if y % 64 == 0 then
			step()
		end
	end
	return { color = color, normal = normal, rough = rough, size = size }
end

-- insignia painters: {colour at (dx, dy) in radii, half width, half height}
local function star(dx, dy)
	-- 0 at the centre, 1 on the edge of a five-pointed star
	local seg = math.pi / 5
	local q = abs((math.atan2(dx, -dy) + seg) % (2 * seg) - seg)
	local bx, by = math.cos(seg) * 0.4, math.sin(seg) * 0.4
	local edge = by / (math.cos(q) * by - math.sin(q) * (bx - 1))
	return math.sqrt(dx * dx + dy * dy) / edge
end
local RED, WHITE, NAVY, GOLD, BLACK = { 176, 32, 30 }, { 236, 236, 232 }, { 34, 52, 96 }, { 232, 190, 70 }, { 28, 30, 32 }
Livery.MARKS = {
	star = { function(dx, dy)
		local d = star(dx, dy)
		return if d < 1 then RED elseif d < 1.16 then WHITE elseif d < 1.24 then RED else nil
	end, 1.35, 1.35 },
	usa = { function(dx, dy)
		if dx * dx + dy * dy < 1 then
			return if star(dx, dy) < 0.94 then WHITE else NAVY
		end
		local ax, ay = abs(dx), abs(dy)
		if ax < 2.05 and ay < 0.36 then
			return if ax > 1.95 or ay > 0.27 then NAVY elseif ay < 0.09 then RED else WHITE
		end
		return nil
	end, 2.1, 1.05 },
	prc = { function(dx, dy)
		local d = star(dx, dy)
		if d < 1.16 then
			return if d < 1 then RED else GOLD
		end
		local ax, ay = abs(dx), abs(dy)
		if ax < 1.95 and ay < 0.27 then
			return if ax > 1.86 or ay > 0.19 then GOLD else RED
		end
		return nil
	end, 2, 1.3 },
	cross = { function(dx, dy)
		-- the plain flared cross carried by today's Bundeswehr
		local ax, ay = abs(dx), abs(dy)
		local function arm(a, w, grow)
			return a < 1 + grow and w < 0.17 + 0.2 * a * a + grow
		end
		if arm(ax, ay, 0) or arm(ay, ax, 0) then
			return BLACK
		end
		return if arm(ax, ay, 0.12) or arm(ay, ax, 0.12) then WHITE else nil
	end, 1.15, 1.15 },
}

return Livery
