--!nonstrict
-- Parametric buildings and props as plain part lists. Each part:
-- {cf = CFrame relative to the structure, size, mat, color, kind, floor, shape}
-- kind: wall, glass, slab, roof (destructible) | deco (falls with the building) | solid (permanent) | fuel (explodes)
local S = {}
local CF, V3 = CFrame.new, Vector3.new
local rad = math.rad

local function new(name, hp)
	local st = { name = name, hp = hp or 1, parts = {}, floors = 1 }
	-- lettering on the front (+Z local) or back face of the last part
	function st.text(words, color, back)
		local p = st.parts[#st.parts]
		p.text, p.ink, p.back = words, color, back
		return st
	end
	function st.box(kind, x, y, z, sx, sy, sz, mat, color, floor, rot, shape)
		local cf = CF(x, y, z)
		if rot then
			cf *= CFrame.Angles(rad(rot[1]), rad(rot[2]), rad(rot[3]))
		end
		table.insert(st.parts, { cf = cf, size = V3(sx, sy, sz), mat = mat, color = color, kind = kind, floor = floor or 1, shape = shape })
		if floor and floor > st.floors then
			st.floors = floor
		end
		return st
	end
	-- upright cylinder: Roblox cylinders run along X
	function st.cyl(kind, x, y, z, r, h, mat, color, floor)
		return st.box(kind, x, y, z, h, r * 2, r * 2, mat, color, floor, { 0, 0, 90 }, "Cylinder")
	end
	return st
end

S.new = new

local PANEL = { { 186, 178, 160 }, { 170, 172, 168 }, { 196, 184, 158 }, { 158, 164, 160 }, { 188, 170, 150 } }
local GLASS = { 96, 118, 128 }

-- Panel apartment block: bays along x, every window and panel is its own breakable part.
function S.apartment(bays, floors, tint, damaged)
	local st = new("Apartment block", 2)
	local c = PANEL[tint % #PANEL + 1]
	local c2 = { c[1] - 18, c[2] - 16, c[3] - 12 }
	local bw, fh, dep = 11, 9.5, 34
	local w = bays * bw
	local groups = math.ceil(bays / 3)
	local gw = w / groups
	for f = 1, floors do
		local y0 = (f - 1) * fh
		for side = -1, 1, 2 do
			local z = side * dep / 2
			for g = 1, groups do
				local x = -w / 2 + (g - 0.5) * gw
				local h = ((g * 31 + f * 17 + side * 7 + tint * 13) % 100) / 100
				if not (damaged and h < 0.2) then
					st.box("wall", x, y0 + 1.75, z, gw - 0.1, 3.5, 0.8, "Concrete", c, f)
					if not (damaged and h > 0.7) then
						st.box("glass", x, y0 + 6.4, z - side * 0.15, gw - 0.1, 5.8, 0.2, "Glass", GLASS, f)
					end
					if f > 1 and side == 1 and (g + f) % 2 == 0 then -- balcony
						st.box("deco", x + 1.35, y0 + 0.2, z + 2.4, 9, 0.4, 4, "Concrete", c2, f).box("deco", x + 1.35, y0 + 1.9, z + 4.3, 9, 3, 0.25, "CorrodedMetal", { 110, 128, 136 }, f)
					end
				end
			end
			st.box("wall", side * w / 2, y0 + fh / 2, 0, 0.8, fh, dep, "Concrete", c2, f)
		end
		st.box("slab", 0, y0 + fh - 0.3, 0, w, 0.6, dep, "Concrete", { 150, 148, 142 }, f)
	end
	local top = floors * fh
	for side = -1, 1, 2 do -- pilasters between the windows run the full height
		for b = 0, bays do
			st.box("deco", math.clamp(-w / 2 + b * bw, -w / 2 + 1.3, w / 2 - 1.3), top / 2, side * (dep / 2 + 0.05), 2.6, top, 0.9, "Concrete", c, 1)
		end
	end
	st.box("deco", -w / 2 + 2 * bw, 4.4, dep / 2 + 0.3, 7, 8.8, 0.6, "Wood", { 82, 62, 46 }, 1).box("deco", -w / 2 + 2 * bw, 9, dep / 2 + 2.2, 9, 0.4, 4.6, "Concrete", c2, 1)
	st.box("roof", 0, top + 0.3, 0, w + 1.6, 0.7, dep + 1.6, "Asphalt", { 74, 74, 76 }, floors)
	for i = -1, 1, 2 do
		st.box("deco", i * w * 0.3, top + 2, 4, 4, 3.6, 3, "Brick", { 140, 96, 78 }, floors)
	end
	return st
end

-- Cheaper block for the outskirts: three-bay panels, still destructible floor by floor
function S.block(bays, floors, tint)
	local st = new("Apartment block", 2)
	local c = PANEL[tint % #PANEL + 1]
	local fh, dep = 9.5, 32
	local w = bays * 30
	local top = floors * fh
	for f = 1, floors do
		local y = (f - 1) * fh
		for side = -1, 1, 2 do
			st.box("wall", 0, y + 1.9, side * dep / 2, w, 3.8, 0.8, "Concrete", c, f).box("glass", 0, y + 6.6, side * (dep / 2 - 0.1), w - 1, 5.6, 0.3, "Glass", GLASS, f)
			st.box("wall", side * w / 2, y + fh / 2, 0, 0.8, fh, dep, "Concrete", { c[1] - 16, c[2] - 14, c[3] - 12 }, f)
		end
		st.box("slab", 0, y + fh - 0.3, 0, w, 0.6, dep, "Concrete", { 150, 148, 142 }, f)
	end
	for side = -1, 1, 2 do
		for b = 0, bays * 2 do
			st.box("deco", math.clamp(-w / 2 + b * 15, -w / 2 + 1.5, w / 2 - 1.5), top / 2, side * dep / 2, 3, top, 1, "Concrete", c, 1)
		end
	end
	return st.box("roof", 0, top + 0.3, 0, w + 1.4, 0.7, dep + 1.4, "Asphalt", { 74, 74, 76 }, floors).box("deco", w * 0.25, top + 2, 0, 5, 3.6, 4, "Brick", { 140, 96, 78 }, floors)
end

-- Street-side town house. A dark core with floor bands and piers running right through it
-- gives windows on both faces for about a dozen parts, so a whole avenue stays cheap.
function S.townhouse(floors, tint)
	local st = new("Town house", 2)
	local c = ({ { 196, 172, 128 }, { 176, 118, 92 }, { 188, 184, 170 }, { 150, 162, 158 }, { 204, 188, 150 }, { 168, 138, 120 } })[tint % 6 + 1]
	local band = { c[1] - 22, c[2] - 20, c[3] - 16 }
	local w, dep, fh = 54, 26, 10
	local top = floors * fh + 2
	local half = top / 2
	st.box("slab", 0, -6, 0, w + 1, 18, dep + 1.6, "Concrete", band, 1) -- footing and plinth in one
	for f = 1, 2 do
		st.box("wall", 0, half * (f - 0.5), 0, w - 2, half, dep, "SmoothPlastic", { 78, 142, 172 }, f)
	end
	for f = 1, floors do
		st.box("deco", 0, f * fh + 0.6, 0, w, 4, dep + 0.8, "Concrete", c, if f * fh < half then 1 else 2)
	end
	for i = 0, 4 do
		local edge = i == 0 or i == 4
		st.box(if edge then "wall" else "deco", (i / 4 - 0.5) * (w - 2.4), half, 0, if edge then 2.6 else 5, top, dep + 1.2, "Concrete", if edge then band else c, 1)
	end
	if floors <= 3 then
		for s = -1, 1, 2 do
			st.box("roof", 0, top + 5, s * (dep / 4 + 0.4), w + 2, 10, dep / 2 + 1.6, "Slate", if tint % 2 == 0 then { 132, 62, 48 } else { 74, 78, 84 }, 2, { 0, if s == 1 then 180 else 0, 0 }, "Wedge")
		end
	else
		st.box("roof", 0, top + 0.8, 0, w + 1.6, 1.8, dep + 2.4, "Concrete", band, 2)
	end
	return st
end

function S.house(tint, snow)
	local st = new("House", 1)
	local walls = ({ { 126, 98, 70 }, { 92, 118, 132 }, { 148, 132, 92 }, { 104, 128, 96 }, { 150, 104, 78 } })[tint % 5 + 1]
	local trim = { 226, 224, 214 }
	local w, d, h = 26, 20, 9
	st.box("slab", 0, 0.5, 0, w + 1, 1.4, d + 1, "Cobblestone", { 128, 124, 116 })
	for side = -1, 1, 2 do
		local z = side * d / 2
		for q = -1, 1, 2 do -- wall panels leave window bays; the front has a door between them
			st.box("wall", q * w / 3, 2.6, z, w / 3, 3.2, 0.8, "WoodPlanks", walls).box("wall", q * (w / 3 + 3.4), 6.3, z, 1.9, 4.2, 0.8, "WoodPlanks", walls)
			st.box("glass", q * w / 3, 6.3, z, 5, 4.2, 0.2, "Glass", GLASS).box("deco", q * w / 3, 6.3, z + side * 0.3, 0.4, 4.2, 0.3, "Wood", trim)
		end
		st.box("wall", 0, 9.2, z, w, 1.6, 0.8, "WoodPlanks", walls).box("wall", 0, 5.2, z, w / 3 + 2, 6.6, 0.8, "WoodPlanks", walls)
		if side == 1 then
			st.box("deco", 0, 4.6, z + 0.3, 4.2, 7.2, 0.6, "Wood", { 82, 62, 46 })
		end
		st.box("wall", side * w / 2, 1 + h / 2, 0, 0.8, h, d, "WoodPlanks", walls)
		-- gable built from two wedges
		for q = -1, 1, 2 do
			st.box("deco", side * (w / 2 - 0.2), 10 + 3.6, q * d / 4, 0.7, 7.2, d / 2, "WoodPlanks", trim, 1, { 0, if q == 1 then 180 else 0, 0 }, "Wedge")
		end
		local ang = math.deg(math.atan2(7.2, d / 2))
		local slope = math.sqrt(7.2 ^ 2 + (d / 2) ^ 2) + 2.4
		st.box("roof", 0, 10 + 3.35, side * (d / 4 + 0.5), w + 3, 0.6, slope, if snow then "Snow" else "Slate", if snow then { 232, 238, 244 } else ({ { 104, 62, 50 }, { 88, 94, 98 }, { 70, 92, 74 } })[tint % 3 + 1], 1, { side * ang, 0, 0 })
	end
	st.box("deco", w * 0.22, 17, 2, 2.4, 6, 2.4, "Brick", { 146, 92, 74 })
	return st
end

function S.fence(len, snow)
	local st = new("Fence", 1)
	for i = 0, math.floor(len / 9) - 1 do
		st.box("deco", -len / 2 + i * 9 + 4.5, 2.2, 0, 8.8, 3.6, 0.3, "WoodPlanks", { 118, 104, 84 })
	end
	return st
end

-- PO-2 concrete military wall
function S.wall(len, stripe)
	local st = new("Perimeter wall", 2)
	local n = math.max(1, math.floor(len / 35 + 0.5))
	local w = len / n
	for i = 0, n - 1 do
		local x = -len / 2 + (i + 0.5) * w
		st.box("wall", x, 5, 0, w - 0.5, 10, 0.8, "Concrete", { 168, 166, 158 })
	end
	st.box("deco", 0, 0.8, 0, len, 1.6, 2.4, "Concrete", { 140, 138, 132 }).box("deco", 0, 10.6, 0, len, 0.3, 0.3, "Metal", { 92, 92, 94 })
	if stripe then
		st.box("deco", 0, 8.4, 0, len, 1.5, 0.95, "SmoothPlastic", stripe)
	end
	return st
end

function S.hangar(open, tint, stripe)
	local st = new("Hangar", 2)
	local R, L, n = 36, 96, 9
	local col = ({ { 120, 130, 124 }, { 134, 138, 142 }, { 112, 120, 104 } })[(tint or 0) % 3 + 1]
	for k = 0, 3 do
		for i = 0, n - 1 do
			local a = (i + 0.5) / n * math.pi
			local x, y = math.cos(a) * R, math.sin(a) * R * 0.78
			local a0, a1 = i / n * math.pi, (i + 1) / n * math.pi
			local dx, dy = (math.cos(a1) - math.cos(a0)) * R, (math.sin(a1) - math.sin(a0)) * R * 0.78
			local seg = math.sqrt(dx * dx + dy * dy)
			st.box("roof", x, y, -L / 2 + (k + 0.5) * L / 4, seg + 0.5, 0.8, L / 4, "CorrodedMetal", col, 1, { 0, 0, math.deg(math.atan2(dy, dx)) })
		end
		st.box("deco", 0, 24, -L / 2 + (k + 0.5) * L / 4, 14, 0.4, 1.6, "Neon", { 255, 240, 206 })
	end
	st.box("solid", 0, 0.15, 0, R * 2, 0.5, L, "Concrete", { 128, 128, 126 })
	if stripe then -- squadron colours over the door
		st.box("deco", 0, 31, L / 2 + 0.6, 46, 5, 0.8, "Metal", stripe)
	end
	for i = -2, 2 do
		local h = math.sqrt(math.max(1 - (i * 13 / R) ^ 2, 0)) * R * 0.78
		st.box("wall", i * 13, h / 2, -L / 2, 12.8, h, 0.8, "CorrodedMetal", { col[1] - 14, col[2] - 14, col[3] - 14 })
	end
	if not open then
		for _, s in { -1, 1 } do
			st.box("wall", s * 27, 10, L / 2, 16, 20, 0.8, "CorrodedMetal", { 96, 104, 110 })
		end
	end
	return st
end

function S.shelter() -- hardened aircraft shelter
	local st = new("Hardened shelter", 6)
	local R, L, n = 34, 84, 7
	for i = 0, n - 1 do
		local a0, a1 = i / n * math.pi, (i + 1) / n * math.pi
		local am = (a0 + a1) / 2
		local dx, dy = (math.cos(a1) - math.cos(a0)) * R, (math.sin(a1) - math.sin(a0)) * R * 0.72
		st.box("roof", math.cos(am) * R, math.sin(am) * R * 0.72, 0, math.sqrt(dx * dx + dy * dy) + 1.6, 3, L, "Concrete", { 142, 144, 132 }, 1, { 0, 0, math.deg(math.atan2(dy, dx)) })
	end
	st.box("solid", 0, 0.15, 0, R * 2, 0.5, L, "Concrete", { 128, 128, 126 }).box("wall", 0, 11, -L / 2, R * 1.7, 22, 2.4, "Concrete", { 134, 136, 126 })
	return st
end

function S.tower()
	local st = new("Control tower", 3)
	for f = 1, 6 do
		local y = (f - 1) * 11
		for i = 0, 3 do
			st.box("wall", math.sin(i * math.pi / 2) * 9, y + 5.5, math.cos(i * math.pi / 2) * 9, 18, 11, 1, "Concrete", if f % 2 == 0 then { 192, 190, 182 } else { 178, 88, 74 }, f, { 0, i * 90, 0 })
		end
		st.box("slab", 0, y + 10.7, 0, 18, 0.6, 18, "Concrete", { 150, 150, 146 }, f)
	end
	st.box("slab", 0, 66.8, 0, 32, 1.4, 32, "Concrete", { 160, 160, 156 }, 7)
	for i = 0, 7 do
		local a = i * math.pi / 4
		st.box("glass", math.sin(a) * 14, 72, math.cos(a) * 14, 11.2, 8, 0.4, "Glass", { 84, 120, 128 }, 7, { 0, math.deg(a), 0 })
	end
	st.box("roof", 0, 76.6, 0, 31, 1.2, 31, "Metal", { 96, 100, 104 }, 7).box("deco", 0, 84, 0, 0.6, 14, 0.6, "Metal", { 200, 70, 60 }, 7).box("deco", 0, 91, 0, 1.2, 1.2, 1.2, "Neon", { 255, 60, 40 }, 7)
	st.box("deco", 6, 80, 5, 9, 4, 1.2, "Metal", { 210, 212, 210 }, 7)
	return st
end

function S.barracks(snow, stripe)
	local st = new("Barracks", 2)
	local w, d = 90, 28
	local brick = { 164, 122, 96 }
	for f = 1, 2 do
		local y = (f - 1) * 10
		for side = -1, 1, 2 do
			for q = -1, 1, 2 do
				st.box("wall", q * w / 4, y + 1.8, side * d / 2, w / 2 - 0.1, 3.6, 0.9, "Brick", brick, f).box("glass", q * w / 4, y + 6, side * d / 2, w / 2 - 1, 4.8, 0.2, "Glass", GLASS, f)
			end
			st.box("wall", 0, y + 9.2, side * d / 2, w, 1.6, 0.9, "Brick", brick, f).box("wall", side * w / 2, y + 5, 0, 0.9, 10, d, "Brick", { 150, 110, 88 }, f)
		end
		st.box("slab", 0, y + 9.7, 0, w, 0.6, d, "Concrete", { 150, 146, 138 }, f)
	end
	for side = -1, 1, 2 do
		for b = 0, 9 do
			st.box("deco", math.clamp(-w / 2 + b * 10, -w / 2 + 1.4, w / 2 - 1.4), 10, side * d / 2, 2.8, 20, 1, "Brick", brick, 1)
		end
		st.box("roof", 0, 22.6, side * 8, w + 3, 0.6, 18.4, if snow then "Snow" else "CorrodedMetal", if snow then { 232, 238, 244 } else stripe or { 98, 116, 100 }, 2, { side * 19, 0, 0 })
	end
	return st.box("deco", 5, 4, d / 2 + 0.4, 7, 8, 0.6, "Wood", { 82, 62, 46 }).box("deco", 5, 9, d / 2 + 2.2, 11, 0.6, 5, "Concrete", { 150, 146, 138 })
end

function S.warehouse(tint)
	local st = new("Warehouse", 1)
	local w, d, h = 80, 46, 22
	local c = ({ { 124, 138, 148 }, { 150, 130, 102 }, { 118, 132, 112 } })[tint % 3 + 1]
	for b = 1, 8 do
		local x = -w / 2 + (b - 0.5) * 10
		if b ~= 4 and b ~= 5 then
			st.box("wall", x, h / 2, d / 2, 9.9, h, 0.7, "CorrodedMetal", c)
		end
		st.box("wall", x, h / 2 - 2.5, -d / 2, 9.9, h - 5, 0.7, "CorrodedMetal", c).box("glass", x, h - 2.5, -d / 2, 9.9, 4.6, 0.3, "Glass", GLASS)
		st.box("roof", x, h + 0.6, -d / 4, 9.9, 0.7, d / 2 + 1, "CorrodedMetal", { 92, 96, 100 }, 1, { -5, 0, 0 }).box("roof", x, h + 0.6, d / 4, 9.9, 0.7, d / 2 + 1, "CorrodedMetal", { 92, 96, 100 }, 1, { 5, 0, 0 })
	end
	for side = -1, 1, 2 do
		for q = -1, 1 do
			st.box("wall", side * w / 2, h / 2, q * d / 3, 0.7, h, d / 3, "CorrodedMetal", c)
		end
	end
	st.box("solid", 0, 0.1, 0, w, 0.4, d, "Concrete", { 126, 124, 118 })
	return st
end

function S.fuelTank(r, h)
	local st = new("Fuel tank", 0.6)
	st.cyl("fuel", 0, h / 2, 0, r, h, "Metal", { 206, 208, 204 }).cyl("deco", 0, h + 0.4, 0, r * 0.96, 0.8, "Metal", { 188, 190, 188 }).cyl("deco", 0, h * 0.72, 0, r * 1.01, 1.4, "Metal", { 190, 60, 48 })
	for i = 0, 7 do
		st.box("deco", r + 0.6, 1 + i * h / 8, 0, 0.2, 0.2, 2, "Metal", { 110, 110, 112 })
	end
	return st
end

function S.radar()
	local st = new("Radar station", 2)
	st.box("wall", 0, 7, 0, 30, 14, 24, "Concrete", { 164, 166, 158 }).box("glass", 0, 9, 12.1, 18, 4, 0.3, "Glass", GLASS).box("deco", 0, 17, 0, 6, 6, 6, "Metal", { 120, 122, 124 })
	st.box("deco", 0, 30, 3, 42, 20, 1.2, "DiamondPlate", { 190, 194, 192 }, 1, { -14, 0, 0 }) -- antenna face (clients spin tag "RadarDish")
	st.box("deco", 0, 23, 0, 3, 10, 3, "Metal", { 150, 60, 52 })
	st.box("deco", 22, 3, -8, 12, 6, 8, "CorrodedMetal", { 96, 112, 92 })
	return st
end

function S.dome(r)
	local st = new("Radome", 2)
	st.cyl("wall", 0, 5, 0, r * 0.8, 10, "Concrete", { 160, 162, 158 }).box("deco", 0, 10 + r * 0.72, 0, r * 2, r * 2, r * 2, "SmoothPlastic", { 226, 228, 228 }, 1, nil, "Ball")
	return st
end

function S.guardTower()
	local st = new("Guard tower", 1)
	for i = 0, 3 do
		local x, z = if i % 2 == 0 then -4 else 4, if i < 2 then -4 else 4
		st.box("wall", x, 12, z, 0.9, 24, 0.9, "Wood", { 96, 78, 58 })
	end
	st.box("slab", 0, 24, 0, 11, 0.7, 11, "WoodPlanks", { 118, 98, 72 })
	for i = 0, 3 do
		st.box("wall", math.sin(i * math.pi / 2) * 5.2, 26, math.cos(i * math.pi / 2) * 5.2, 11, 3.4, 0.5, "WoodPlanks", { 112, 94, 70 }, 1, { 0, i * 90, 0 })
	end
	return st.box("roof", 0, 33, 0, 13, 0.6, 13, "CorrodedMetal", { 104, 84, 70 }).box("deco", 4.6, 29.6, 4.6, 0.5, 7, 0.5, "Wood", { 96, 78, 58 }).box("deco", -4.6, 29.6, -4.6, 0.5, 7, 0.5, "Wood", { 96, 78, 58 })
end

function S.bunker()
	local st = new("Bunker", 6)
	return st.box("wall", 0, 4, 0, 30, 8, 22, "Concrete", { 132, 134, 122 }).box("deco", 0, 9.2, 0, 24, 2.6, 17, "Concrete", { 124, 128, 112 }).box("deco", 0, 4.6, 11.2, 18, 1.6, 0.6, "SmoothPlastic", { 18, 18, 18 })
end

function S.silo()
	local st = new("Missile silo", 4)
	st.cyl("solid", 0, 1, 0, 16, 2, "Concrete", { 146, 146, 140 }).cyl("deco", 0, 2.6, 0, 11, 1.4, "DiamondPlate", { 110, 116, 104 })
	st.box("deco", 15, 2.8, 0, 14, 3.4, 9, "Concrete", { 134, 136, 126 })
	for i = 0, 7 do
		local a = i * math.pi / 4
		st.box("deco", math.cos(a) * 13.4, 2.4, math.sin(a) * 13.4, 1, 0.9, 1, "Neon", { 255, 176, 60 })
	end
	return st
end

function S.factory()
	local st = new("Factory hall", 2)
	local w, d, h = 120, 60, 34
	for f = 1, 2 do
		for side = -1, 1, 2 do
			for b = 1, 10 do
				local x = -w / 2 + (b - 0.5) * 12
				if not (f == 1 and side == 1 and (b == 5 or b == 6)) then
					st.box("wall", x, (f - 1) * 17 + 4, side * d / 2, 11.9, 8, 1, "Brick", { 150, 88, 70 }, f).box("glass", x, (f - 1) * 17 + 12, side * d / 2, 10, 8, 0.3, "Glass", { 104, 118, 112 }, f).box("wall", x - 5.4, (f - 1) * 17 + 12, side * d / 2, 1.2, 8, 1, "Brick", { 142, 82, 66 }, f)
				end
				st.box("deco", x, f * 17 - 0.5, side * d / 2, 11.9, 1.2, 1.2, "Concrete", { 158, 154, 146 }, f)
			end
			for q = -1, 1, 2 do
				st.box("wall", side * w / 2, (f - 1) * 17 + 8.5, q * d / 4, 1, 17, d / 2, "Brick", { 144, 84, 68 }, f)
			end
		end
	end
	for b = 1, 5 do -- sawtooth roof
		local x = -w / 2 + (b - 0.5) * 24
		st.box("roof", x, h + 4, 0, 25, 0.8, d, "CorrodedMetal", { 98, 88, 82 }, 2, { 0, 0, 19 }).box("glass", x + 11.8, h + 4, 0, 0.4, 7.6, d, "Glass", { 110, 128, 130 }, 2)
	end
	for _, z in { -14, 14 } do
		st.cyl("deco", w / 2 + 16, 48, z, 5, 96, "Brick", { 156, 96, 76 }, 2).cyl("deco", w / 2 + 16, 84, z, 5.2, 6, "Brick", { 224, 220, 212 }, 2).cyl("deco", w / 2 + 16, 72, z, 5.3, 6, "Brick", { 178, 54, 46 }, 2)
	end
	return st
end

function S.coolingTower()
	local st = new("Cooling tower", 5)
	local prof = { { 0, 40 }, { 26, 34 }, { 52, 28 }, { 78, 26 }, { 104, 28 }, { 118, 30 } }
	local n = 14
	for i = 1, #prof - 1 do
		local y0, r0, y1, r1 = prof[i][1], prof[i][2], prof[i + 1][1], prof[i + 1][2]
		local rm, h = (r0 + r1) / 2, math.sqrt((y1 - y0) ^ 2 + (r1 - r0) ^ 2)
		for k = 0, n - 1 do
			local a = k / n * 360
			local cf = CFrame.Angles(0, rad(a), 0) * CF(0, (y0 + y1) / 2, rm) * CFrame.Angles(math.atan2(r1 - r0, y1 - y0), 0, 0)
			table.insert(st.parts, { cf = cf, size = V3(rm * 2 * math.tan(math.pi / n) + 0.8, h + 0.5, 1.4), mat = "Concrete", color = if i % 2 == 0 then { 186, 184, 178 } else { 176, 174, 168 }, kind = "wall", floor = i })
		end
	end
	st.floors = 5
	return st
end

function S.church()
	local st = new("Church", 2)
	local white, gold = { 232, 230, 222 }, { 214, 170, 72 }
	for i = 0, 3 do
		st.box("wall", math.sin(i * math.pi / 2) * 14, 13, math.cos(i * math.pi / 2) * 14, 28, 26, 1.4, "Plaster", white, 1, { 0, i * 90, 0 })
		st.box("glass", math.sin(i * math.pi / 2) * 14.8, 15, math.cos(i * math.pi / 2) * 14.8, 4, 12, 0.3, "Glass", GLASS, 1, { 0, i * 90, 0 })
	end
	st.box("roof", 0, 26.6, 0, 30, 1.4, 30, "Slate", { 84, 108, 96 }, 1)
	for _, p in { { 0, 0, 7, 44 }, { 9, 9, 3.4, 35 }, { -9, 9, 3.4, 35 }, { 9, -9, 3.4, 35 }, { -9, -9, 3.4, 35 } } do
		local r, top = p[3], p[4]
		st.cyl("wall", p[1], (27 + top) / 2, p[2], r, top - 27, "Plaster", white, 2)
		st.box("deco", p[1], top + r * 0.75, p[2], r * 2.5, r * 2.5, r * 2.5, "Foil", gold, 2, nil, "Ball").cyl("deco", p[1], top + r * 2.4, p[2], r * 0.18, r * 1.4, "Foil", gold, 2).box("deco", p[1], top + r * 2.8, p[2], r * 0.9, r * 0.16, r * 0.16, "Foil", gold, 2)
	end
	return st
end

function S.lighthouse()
	local st = new("Lighthouse", 4)
	for i = 0, 6 do
		st.cyl("wall", 0, i * 12 + 6, 0, 9 - i * 0.55, 12, "Concrete", if i % 2 == 0 then { 226, 226, 222 } else { 182, 52, 44 }, i + 1)
	end
	return st.cyl("slab", 0, 84.6, 0, 8, 1.2, "Metal", { 70, 72, 74 }, 7).cyl("glass", 0, 89.5, 0, 4.4, 8.6, "Glass", { 200, 210, 200 }, 7).box("deco", 0, 89.5, 0, 3, 3, 3, "Neon", { 255, 240, 200 }, 7, nil, "Ball").cyl("roof", 0, 94.6, 0, 5.4, 1.6, "Metal", { 160, 46, 40 }, 7)
end

function S.crane()
	local st = new("Harbour crane", 3)
	local c = { 206, 158, 52 }
	for i = 0, 3 do
		st.box("wall", if i % 2 == 0 then -14 else 14, 26, if i < 2 then -11 else 11, 2.4, 52, 2.4, "Metal", c)
	end
	return st.box("wall", 0, 53, 0, 32, 3, 26, "Metal", c).box("deco", 0, 60, 0, 14, 12, 16, "Metal", { 196, 148, 48 }).box("deco", 0, 66, 6, 10, 5, 0.4, "Glass", GLASS).box("deco", 0, 82, 48, 3, 3, 110, "Metal", c, 1, { -22, 0, 0 }).box("deco", 0, 78, 98, 0.4, 50, 0.4, "Metal", { 40, 40, 42 })
end

function S.ship(len) -- moored frigate, solid
	local st = new("Frigate", 8)
	local g, dk = { 134, 146, 156 }, { 92, 74, 66 }
	st.box("wall", 0, 5, 0, 36, 18, len * 0.74, "Metal", g).box("wall", 0, 5, -len * 0.435, 26, 18, len * 0.13, "Metal", g).box("wall", 0, 7, -len * 0.525, 13, 16, len * 0.06, "Metal", g)
	st.box("deco", 0, 14.3, -len * 0.05, 35, 0.6, len * 0.84, "Metal", dk).box("wall", 0, 22, -8, 26, 15, len * 0.32, "Metal", g).box("wall", 0, 34, -len * 0.09, 21, 10, len * 0.12, "Metal", g).box("glass", 0, 35.5, -len * 0.151, 19, 3.4, 0.4, "Glass", GLASS)
	st.box("deco", 0, 50, -4, 4, 24, 4, "Metal", { 116, 128, 138 }).box("deco", 0, 60, -4, 18, 7, 1.4, "Metal", { 190, 194, 194 }, 1, { 0, 25, 0 }).box("deco", 0, 33, len * 0.08, 12, 12, 16, "Metal", { 110, 118, 126 })
	st.box("deco", 0, 18, -len * 0.33, 9, 7, 11, "Metal", { 124, 136, 146 }).box("deco", 0, 19, -len * 0.33 - 13, 1.2, 1.2, 20, "Metal", { 70, 74, 78 })
	for s = -1, 1, 2 do
		for i = 0, 2 do
			st.box("deco", s * 13, 18, -len * 0.2 + i * 14, 5, 5, 13, "Metal", { 146, 156, 162 }, 1, { 14, s * 10, 0 })
		end
	end
	return st.box("deco", 0, 14.8, len * 0.3, 30, 0.4, 36, "Metal", { 70, 84, 76 }).box("deco", 0, 15.1, len * 0.3, 18, 0.2, 1, "SmoothPlastic", { 235, 235, 230 }).box("deco", 0, 15.1, len * 0.3, 1, 0.2, 18, "SmoothPlastic", { 235, 235, 230 })
end

function S.bridge(len, y)
	local st = new("Bridge", 10)
	local n = math.floor(len / 40)
	local step = len / n
	for i = 1, n do
		local z = -len / 2 + (i - 0.5) * step
		st.box("slab", 0, 0, z, 44, 3, step + 0.1, "Concrete", { 138, 136, 130 }, i).box("deco", 0, 1.6, z, 34, 0.3, step + 0.1, "Asphalt", { 62, 62, 64 }, i)
		st.box("deco", 0, 1.8, z, 0.6, 0.12, step * 0.5, "SmoothPlastic", { 220, 220, 214 }, i)
		for s = -1, 1, 2 do
			st.box("deco", s * 21, 3.4, z, 0.8, 4, step + 0.1, "Metal", { 98, 116, 112 }, i).box("deco", s * 19, -4, z, 2.4, 6, step + 0.1, "Metal", { 108, 96, 86 }, i)
		end
		if i < n and (i - n // 2) % 2 == 1 then -- the middle of the bridge is an open span for boats
			st.box("solid", 0, -y / 2 - 2, z + step / 2, 38, y, 9, "Concrete", { 126, 124, 118 }, i)
		end
	end
	return st
end

-- timber jetty: runs along z, the +z end stands on the bank
function S.jetty(len, color)
	local st = new("Jetty", 3)
	local wood, dark = { 122, 104, 82 }, { 74, 62, 50 }
	local n = math.floor(len / 14)
	for i = 0, n - 1 do
		local z = -len / 2 + (i + 0.5) * len / n
		st.box("solid", 0, 3.2, z, 13, 0.8, len / n - 0.12, "WoodPlanks", { wood[1] - i % 3 * 5, wood[2] - i % 3 * 5, wood[3] - i % 3 * 4 })
		if i % 2 == 0 then
			for s = -1, 1, 2 do
				st.cyl("solid", s * 5.6, -7, z, 0.75, 22, "Wood", dark)
			end
			st.box("deco", 0, 2.4, z, 13.4, 0.8, 0.9, "Wood", dark)
		end
	end
	for s = -1, 1, 2 do
		st.box("deco", s * 6.7, 3.4, 0, 0.5, 1.1, len, "Wood", dark)
		for i = 0, 2 do
			st.cyl("deco", s * 5.7, 4.6, -len / 2 + 6 + i * len * 0.3, 0.55, 2, "Metal", { 52, 54, 56 })
		end
		st.cyl("deco", s * 7.2, 1.4, -len / 2 + 14, 1.1, 3, "Fabric", { 30, 31, 32 })
	end
	st.cyl("deco", 5.2, 9.6, -len / 2 + 3, 0.28, 12, "Metal", { 60, 64, 66 }).box("lamp", 5.2, 15.8, -len / 2 + 3, 1.6, 0.8, 1.6, "Neon", { 255, 226, 176 })
	st.box("deco", 5.2, 13.4, -len / 2 + 3.4, 0.2, 2.6, 4.4, "Fabric", color)
	st.box("wall", -4, 5, len / 2 - 12, 4, 2.8, 5, "WoodPlanks", { 104, 110, 78 }).box("wall", -4.4, 4.6, len / 2 - 18, 3.2, 2, 3.4, "WoodPlanks", { 126, 104, 72 })
	st.cyl("fuel", 4.6, 5.2, len / 2 - 14, 1.2, 3.2, "Metal", { 176, 60, 48 }).cyl("fuel", 4.6, 5.2, len / 2 - 17, 1.2, 3.2, "Metal", { 60, 92, 128 })
	return st
end

function S.container(tint)
	local st = new("Container", 1)
	local c = ({ { 164, 62, 46 }, { 52, 92, 134 }, { 78, 104, 70 }, { 176, 140, 60 }, { 120, 122, 124 } })[tint % 5 + 1]
	return st.box("wall", 0, 4, 0, 8, 8, 20, "CorrodedMetal", c).box("deco", 0, 4, 10.1, 7.4, 7.4, 0.2, "Metal", { c[1] - 20, c[2] - 20, c[3] - 20 })
end

function S.sandbags(n)
	local st = new("Sandbags", 1.5)
	for i = 0, n - 1 do
		local a = (i / (n - 1) - 0.5) * math.pi * 0.9
		st.box("wall", math.sin(a) * 11, 1.8, -math.cos(a) * 11, 34 / n + 1.2, 3.6, 2.6, "Fabric", { 152, 136, 102 }, 1, { 0, -math.deg(a), 0 })
	end
	return st
end

function S.hedgehog()
	local st = new("Czech hedgehog", 5)
	for i = 0, 2 do
		st.box("solid", 0, 2.6, 0, 0.7, 8.4, 0.7, "CorrodedMetal", { 108, 78, 60 }, 1, { 45, i * 120, 35 })
	end
	return st
end

function S.lamp()
	local st = new("Lamp post", 0.5)
	return st.box("deco", 0, 11, 0, 0.6, 22, 0.6, "Metal", { 112, 116, 116 }).box("deco", 0, 22, 2.6, 0.5, 0.5, 5.6, "Metal", { 112, 116, 116 }).box("lamp", 0, 21.7, 5, 1.2, 0.4, 2.4, "Neon", { 255, 226, 176 })
end

function S.pylon()
	local st = new("Power pylon", 1)
	local c = { 134, 138, 138 }
	for i = 0, 3 do
		local sx, sz = if i % 2 == 0 then -1 else 1, if i < 2 then -1 else 1
		st.box("deco", sx * 3.6, 30, sz * 3.6, 0.8, 61, 0.8, "Metal", c, 1, { sz * 5.4, 0, -sx * -5.4 })
	end
	return st.box("deco", 0, 48, 0, 34, 0.8, 0.8, "Metal", c).box("deco", 0, 58, 0, 24, 0.8, 0.8, "Metal", c).box("deco", 0, 16, 0, 12, 0.5, 12, "Metal", c).box("deco", 0, 33, 0, 7, 0.5, 7, "Metal", c)
end

function S.crates(n)
	local st = new("Ammunition crates", 0.5)
	for i = 0, n - 1 do
		st.box("wall", (i % 3) * 4.6 - 4.6, 1.1 + math.floor(i / 6) * 2.3, math.floor(i % 6 / 3) * 3.4, 4.2, 2.2, 3, "WoodPlanks", { 96, 104, 72 })
	end
	return st
end

function S.helipad()
	local st = new("Helipad", 1)
	st.box("solid", 0, 0.2, 0, 70, 0.6, 70, "Concrete", { 112, 114, 114 })
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		st.box("solid", math.sin(a) * 27, 0.55, math.cos(a) * 27, 10.8, 0.1, 1.2, "SmoothPlastic", { 230, 226, 210 }, 1, { 0, math.deg(a), 0 })
	end
	return st.box("solid", -6, 0.55, 0, 2.2, 0.1, 22, "SmoothPlastic", { 236, 232, 220 }).box("solid", 6, 0.55, 0, 2.2, 0.1, 22, "SmoothPlastic", { 236, 232, 220 }).box("solid", 0, 0.55, 0, 10, 0.1, 2.2, "SmoothPlastic", { 236, 232, 220 })
end

-- Runway along X with markings, edge lights and blast stains
function S.runway(len, width)
	local st = new("Runway", 1)
	local n = math.ceil(len / 200)
	local white = { 226, 226, 220 }
	for i = 1, n do
		st.box("solid", -len / 2 + (i - 0.5) * len / n, 0.1, 0, len / n, 0.8, width, "Asphalt", if i % 2 == 0 then { 70, 71, 74 } else { 75, 76, 78 })
	end
	for x = -len / 2 + 170, len / 2 - 170, 46 do
		st.box("solid", x, 0.54, 0, 24, 0.1, 1.6, "SmoothPlastic", white)
	end
	for s = -1, 1, 2 do
		st.box("solid", 0, 0.54, s * (width / 2 - 3), len - 20, 0.1, 1, "SmoothPlastic", white)
		for k = 1, 5 do
			for q = -1, 1, 2 do
				st.box("solid", s * (len / 2 - 34), 0.54, q * (k * 7 - 1), 40, 0.1, 3, "SmoothPlastic", white)
			end
		end
		for q = -1, 1, 2 do
			st.box("solid", s * (len / 2 - 230), 0.54, q * 17, 48, 0.1, 6, "SmoothPlastic", white).box("solid", s * (len / 2 - 90), 0.535, q * 6, 100, 0.08, 7, "SmoothPlastic", { 46, 46, 48 })
		end
		for x = -len / 2, len / 2, 75 do
			st.box("deco", x, 0.9, s * (width / 2 + 3), 0.8, 0.8, 0.8, "Neon", if math.abs(x) > len / 2 - 160 then { 255, 170, 60 } else { 255, 246, 220 })
		end
		for q = -4, 4 do
			st.box("deco", s * (len / 2 + 4), 0.9, q * width / 9, 0.9, 0.8, 0.9, "Neon", if s == 1 then { 255, 60, 40 } else { 70, 255, 120 })
		end
	end
	return st
end

function S.slab(w, d, color, mat)
	local st = new("Apron", 1)
	local nx, nz = math.ceil(w / 180), math.ceil(d / 180)
	local c = color or { 122, 122, 120 }
	if math.min(w, d) <= 30 then -- a city street: nothing may be moved onto it
		st.street = { x0 = -w / 2, x1 = w / 2, z0 = -d / 2, z1 = d / 2 }
	end
	for i = 1, nx do
		for j = 1, nz do
			local k = ((i * 7 + j * 13) % 5 - 2) * 2
			st.box("solid", -w / 2 + (i - 0.5) * w / nx, 0.05, -d / 2 + (j - 0.5) * d / nz, w / nx, 0.8, d / nz, mat or "Concrete", { c[1] + k, c[2] + k, c[3] + k })
		end
	end
	return st
end

function S.flag(color)
	local st = new("Flagpole", 9)
	if color then
		st.box("deco", 7.4, 34, 0, 14, 8.6, 0.25, "Fabric", color)
	end
	return st.cyl("solid", 0, 20, 0, 0.4, 40, "Metal", { 206, 208, 208 }).cyl("solid", 0, 0.6, 0, 4, 1.2, "Concrete", { 150, 150, 146 })
end

-- team base pieces ---------------------------------------------------------------------
-- Main gate: two towers and a beam in team colours, lettered on both sides
function S.gate(color, title)
	local st = new("Main gate", 8)
	local grey = { 150, 150, 146 }
	for s = -1, 1, 2 do
		st.box("wall", s * 40, 13, 0, 16, 26, 16, "Concrete", grey).box("deco", s * 40, 20, 0, 16.6, 3, 16.6, "SmoothPlastic", color).box("deco", s * 40, 27, 0, 19, 2, 19, "Concrete", { 126, 126, 122 })
		st.box("glass", s * 40, 31, 0, 13, 6, 13, "Glass", GLASS).box("roof", s * 40, 34.8, 0, 18, 1.4, 18, "Metal", color)
		st.box("lamp", s * 30, 25.4, -8.6, 3, 1.4, 1, "Neon", { 255, 240, 206 }).box("deco", s * 26, 2.6, -20, 0.8, 5.2, 0.8, "Metal", { 210, 60, 50 }).box("deco", s * 17, 4.8, -20, 19, 0.7, 0.5, "SmoothPlastic", { 236, 232, 224 }, 1, { 0, 0, s * -38 })
	end
	st.box("deco", 0, 27, 0, 66, 9, 3, "Metal", color).text(title, { 255, 255, 255 })
	return st.box("deco", 0, 27, -1.8, 66, 9, 0.4, "Metal", color).text(title, { 255, 255, 255 }, true)
end

function S.headquarters(color, title)
	local st = new("Headquarters", 5)
	local wall, w, d = { 176, 174, 166 }, 84, 46
	for f = 1, 3 do
		local y = (f - 1) * 12
		for side = -1, 1, 2 do
			st.box("wall", 0, y + 2.4, side * d / 2, w, 4.8, 1.2, "Concrete", wall, f).box("glass", 0, y + 7.6, side * (d / 2 - 0.2), w - 2, 5.8, 0.4, "Glass", GLASS, f).box("wall", 0, y + 11.2, side * d / 2, w, 1.6, 1.2, "Concrete", wall, f)
			st.box("wall", side * w / 2, y + 6, 0, 1.2, 12, d, "Concrete", { 158, 156, 150 }, f)
		end
		st.box("slab", 0, y + 11.8, 0, w, 0.6, d, "Concrete", { 150, 148, 142 }, f)
	end
	for side = -1, 1, 2 do
		for b = -3, 3 do
			st.box("deco", b * 12, 18, side * d / 2, 2, 36, 1.6, "Concrete", wall)
		end
	end
	st.box("roof", 0, 36.8, 0, w + 3, 1, d + 3, "Concrete", { 122, 124, 122 }, 3).box("deco", 0, 35, d / 2 + 1.2, w + 1, 3, 0.8, "SmoothPlastic", color, 3).box("deco", 0, 42, d / 2, 60, 9, 1, "Metal", color, 3).text(title, { 255, 255, 255 })
	st.box("deco", 0, 5, d / 2 + 0.6, 12, 10, 0.8, "Metal", { 60, 66, 70 }).box("deco", 0, 10.6, d / 2 + 4, 18, 0.8, 8, "Metal", color)
	return st.box("deco", -28, 48, -8, 0.6, 22, 0.6, "Metal", { 200, 202, 202 }, 3).box("deco", 26, 41, -6, 9, 6, 1, "Metal", { 210, 212, 210 }, 3, { -24, 30, 0 })
end

function S.banner(color)
	local st = new("Banner", 1)
	return st.box("deco", 0, 9, 0, 0.5, 18, 0.5, "Metal", { 206, 208, 208 }).box("deco", 2.6, 12, 0, 4.6, 11, 0.2, "Fabric", color).box("deco", 2.6, 17.6, 0, 5.4, 0.3, 0.3, "Metal", { 206, 208, 208 })
end

function S.floodlight()
	local st = new("Floodlight mast", 1)
	return st.box("deco", 0, 20, 0, 1, 40, 1, "Metal", { 126, 130, 130 }).box("deco", 0, 39, 1, 12, 4, 0.8, "Metal", { 96, 100, 102 }, 1, { 24, 0, 0 }).box("lamp", 0, 38.7, 1.8, 11, 3, 0.4, "Neon", { 255, 244, 214 }, 1, { 24, 0, 0 })
end

-- open vehicle shed, one bay per spawn pad
function S.shed(bays, color)
	local st = new("Vehicle shed", 1.5)
	local w = bays * 40
	for b = 0, bays do
		st.box("wall", -w / 2 + b * 40, 7, -13, 1.2, 14, 1.2, "Metal", { 116, 120, 120 }).box("wall", -w / 2 + b * 40, 8.5, 15, 1.2, 17, 1.2, "Metal", { 116, 120, 120 })
	end
	return st.box("roof", 0, 16, 1, w + 4, 0.7, 34, "CorrodedMetal", { 104, 110, 108 }, 1, { -6, 0, 0 }).box("deco", 0, 17, 18, w + 4, 2.4, 0.6, "Metal", color)
end

-- countryside pieces -------------------------------------------------------------------
function S.sign(words)
	local st = new("Road sign", 0.3)
	return st.box("deco", -5, 4, 0, 0.4, 8, 0.4, "Metal", { 150, 152, 152 }).box("deco", 5, 4, 0, 0.4, 8, 0.4, "Metal", { 150, 152, 152 }).box("deco", 0, 7.6, 0.3, 15, 4, 0.3, "SmoothPlastic", { 236, 238, 236 }).text(words, { 24, 28, 34 })
end

function S.wreck(kind)
	local st = new("Wreck", 3)
	local burnt, rust = { 46, 42, 40 }, { 96, 62, 46 }
	if kind == 1 then -- knocked-out tank, turret askew
		return st.box("solid", 0, 3, 0, 9.6, 3.6, 20, "CorrodedMetal", burnt).box("solid", 4.6, 1.8, 0, 2, 3.4, 20.5, "CorrodedMetal", rust).box("solid", -4.6, 1.8, 0, 2, 3.4, 20.5, "CorrodedMetal", rust).box("deco", 1.4, 5.9, 1, 7, 2.6, 8, "CorrodedMetal", burnt, 1, { 5, 32, 8 }).box("deco", 6, 5.6, -7.4, 0.8, 0.8, 14, "Metal", { 40, 38, 38 }, 1, { -8, -32, 0 })
	elseif kind == 2 then -- truck
		return st.box("solid", 0, 2.8, 0, 6.6, 0.9, 20, "CorrodedMetal", rust).box("solid", 0, 5.6, -7, 7, 5, 6, "CorrodedMetal", burnt).box("deco", 0, 4.8, 4, 7, 3, 12, "CorrodedMetal", rust, 1, { 0, 0, 4 }).box("solid", 0, 1.5, 6, 7.4, 3, 3, "Rubber", burnt).box("solid", 0, 1.5, -6, 7.4, 3, 3, "Rubber", burnt)
	end
	return st.box("solid", 0, 1.9, 0, 5.6, 2, 12, "CorrodedMetal", burnt).box("deco", 0, 3.7, 0.6, 5, 1.7, 6, "CorrodedMetal", rust).box("solid", 0, 1, 3.8, 6, 2, 2, "Rubber", burnt).box("solid", 0, 1, -3.8, 6, 2, 2, "Rubber", burnt)
end

function S.checkpoint(snow)
	local st = new("Checkpoint", 1)
	st.box("wall", -26, 4.5, 0, 9, 9, 9, "Concrete", { 158, 160, 152 }).box("glass", -21.4, 5.6, 0, 0.3, 3, 6, "Glass", GLASS).box("roof", -26, 9.4, 0, 11, 0.8, 11, if snow then "Snow" else "Metal", if snow then { 232, 238, 244 } else { 108, 112, 100 })
	for i = 0, 2 do
		st.box("wall", 23, 1.6, -12 + i * 12, 3, 3.2, 9, "Concrete", { 170, 168, 160 }, 1, { 0, i * 14 - 14, 0 })
	end
	return st.box("deco", -19, 2, 6, 1, 4, 1, "Metal", { 190, 50, 44 }).box("deco", -11, 7, 6, 17, 0.7, 0.5, "SmoothPlastic", { 232, 90, 70 }, 1, { 0, 0, 34 })
end

function S.barn(tint, snow)
	local st = new("Barn", 1)
	local c = ({ { 132, 58, 46 }, { 128, 104, 76 }, { 104, 96, 84 } })[tint % 3 + 1]
	for side = -1, 1, 2 do
		st.box("wall", side * 17, 7, 0, 1, 14, 52, "WoodPlanks", c).box("wall", side * 11.5, 7, -26, 11, 14, 1, "WoodPlanks", c).box("wall", side * 11.5, 7, 26, 11, 14, 1, "WoodPlanks", c)
		st.box("roof", side * 9, 18.6, 0, 21, 0.7, 56, if snow then "Snow" else "CorrodedMetal", if snow then { 232, 238, 244 } else { 118, 104, 94 }, 1, { 0, 0, side * -26 })
		for q = -1, 1, 2 do
			st.box("deco", q * 8.5, 18.2, side * 26, 1, 8.4, 17, "WoodPlanks", c, 1, { 0, if q == 1 then -90 else 90, 0 }, "Wedge")
		end
	end
	return st.box("deco", -7, 6, 27, 11, 12, 0.6, "WoodPlanks", { 92, 74, 56 }, 1, { 0, 24, 0 })
end

function S.grainSilo()
	local st = new("Grain silo", 1.4)
	for i = 0, 1 do
		st.cyl("wall", i * 20 - 10, 17, 0, 8, 34, "CorrodedMetal", { 178, 182, 184 }).cyl("deco", i * 20 - 10, 35.5, 0, 6.4, 3, "Metal", { 150, 154, 156 })
	end
	return st.box("deco", 0, 38, 0, 28, 1.4, 3, "Metal", { 128, 132, 134 }).box("deco", -21, 19, 0, 2.4, 38, 2.4, "Metal", { 160, 128, 60 })
end

function S.hay(n)
	local st = new("Hay bales", 0.4)
	for i = 0, n - 1 do
		st.box("wall", (i % 3) * 8.4 - 8.4, 3, math.floor(i / 3) * 10, 6.4, 6, 6, "Fabric", { 198, 170, 96 }, 1, nil, "Cylinder")
	end
	return st
end

function S.gasStation(snow)
	local st = new("Fuel station", 1)
	st.box("roof", 0, 15, 0, 48, 2, 26, "Metal", { 226, 226, 222 }).box("deco", 0, 15, 13.2, 48.4, 2.2, 0.5, "SmoothPlastic", { 206, 62, 48 }).box("deco", 0, 15, -13.2, 48.4, 2.2, 0.5, "SmoothPlastic", { 206, 62, 48 })
	for s = -1, 1, 2 do
		st.box("wall", s * 16, 7, 0, 1.6, 14, 1.6, "Metal", { 200, 202, 202 }).box("solid", s * 16, 0.5, 0, 6, 1, 18, "Concrete", { 160, 160, 156 }).box("fuel", s * 16, 3.4, 6, 2.6, 4.8, 2, "Metal", { 196, 66, 52 }).box("fuel", s * 16, 3.4, -6, 2.6, 4.8, 2, "Metal", { 196, 66, 52 })
	end
	return st.box("wall", 0, 5.5, -34, 40, 11, 18, "Concrete", { 196, 192, 180 }).box("glass", 0, 5.4, -24.8, 30, 6, 0.4, "Glass", GLASS).box("roof", 0, 11.5, -34, 43, 1, 21, if snow then "Snow" else "Asphalt", if snow then { 232, 238, 244 } else { 80, 80, 82 }).box("solid", 0, 0.1, 0, 70, 0.5, 40, "Asphalt", { 74, 75, 78 })
end

function S.waterTower()
	local st = new("Water tower", 1.2)
	return st.cyl("wall", 0, 20, 0, 3.4, 40, "Brick", { 162, 104, 82 }).cyl("deco", 0, 46, 0, 9, 14, "Metal", { 120, 142, 152 }).cyl("deco", 0, 54.4, 0, 6, 3, "Metal", { 98, 116, 124 })
end

function S.mast()
	local st = new("Radio mast", 1)
	for i = 0, 5 do
		st.box("deco", 0, 10 + i * 20, 0, 2.6 - i * 0.3, 20, 2.6 - i * 0.3, "Metal", if i % 2 == 0 then { 208, 62, 52 } else { 232, 232, 230 })
	end
	return st.box("deco", 0, 121, 0, 1.4, 1.4, 1.4, "Neon", { 255, 60, 40 }).box("wall", 12, 4, 0, 12, 8, 9, "Concrete", { 164, 166, 158 })
end

-- camouflaged gun pit: net on poles over crates and sandbags
function S.camp(snow)
	local st = new("Field camp", 0.8)
	local net = if snow then { 210, 218, 224 } else { 92, 100, 66 }
	for i = 0, 3 do
		st.box("deco", if i % 2 == 0 then -14 else 14, 5, if i < 2 then -10 else 10, 0.5, 10, 0.5, "Wood", { 96, 78, 58 })
	end
	st.box("roof", 0, 10.4, 0, 32, 0.3, 24, "Fabric", net, 1, { 4, 0, 3 })
	for s = -1, 1, 2 do -- ridge tents
		st.box("deco", 34, 4, s * 12 - 3.2, 16, 0.3, 9, "Fabric", net, 1, { -48, 0, 0 }).box("deco", 34, 4, s * 12 + 3.2, 16, 0.3, 9, "Fabric", net, 1, { 48, 0, 0 })
	end
	for i = 0, 5 do
		st.box("wall", (i % 3) * 5 - 5, 1.2 + math.floor(i / 3) * 2.3, 2, 4.4, 2.2, 3, "WoodPlanks", { 96, 104, 72 })
	end
	return st
end

-- cheap everyday buildings: a dozen parts each, so that whole streets of them cost little --------
local PLASTER = { { 236, 206, 140 }, { 226, 150, 116 }, { 150, 190, 206 }, { 232, 226, 206 }, { 168, 194, 136 }, { 214, 170, 180 } }
local ROOF = { { 178, 74, 52 }, { 84, 104, 134 }, { 150, 92, 60 }, { 74, 122, 104 } }
local WHITE_ROOF = { 236, 242, 250 }

function S.cottage(tint, snow)
	local st = new("Cottage", 1)
	local c = PLASTER[tint % #PLASTER + 1]
	local w, d, h = 24, 18, 10
	st.box("slab", 0, -3.2, 0, w + 1.4, 8, d + 1.4, "Cobblestone", { 146, 140, 134 })
	for q = -1, 1, 2 do
		st.box("wall", 0, h / 2, q * d / 2, w, h, 0.8, "Concrete", c).box("wall", q * w / 2, h / 2, 0, 0.8, h, d, "Concrete", c)
		st.box("glass", q * 7, 5.8, 0, 4.4, 4, d + 1, "Glass", GLASS) -- one pane runs through to both fronts
		st.box("roof", 0, h + 4, q * (d / 4 + 0.6), w + 3, 8, d / 2 + 1.4, "Slate", if snow then WHITE_ROOF else ROOF[(tint // 2) % #ROOF + 1], 1, { 0, if q == 1 then 180 else 0, 0 }, "Wedge")
	end
	return st.box("deco", 0, 4, d / 2 + 0.2, 4.4, 7.4, 0.8, "Wood", { 104, 72, 48 }).box("deco", w * 0.28, h + 7, 2.6, 2.6, 6, 2.6, "Brick", { 168, 92, 72 })
end

-- One house of a terrace: narrow, two or three storeys, built to stand wall to wall. The window
-- strips run through to both fronts and the bands between the storeys are the floors inside.
function S.rowhouse(storeys, tint, arid, snow)
	local st = new("Row house", 1)
	local c = if arid then ({ { 226, 186, 130 }, { 236, 206, 158 }, { 214, 164, 112 }, { 240, 222, 190 } })[tint % 4 + 1] else ({ { 236, 206, 140 }, { 206, 104, 84 }, { 150, 190, 206 }, { 238, 234, 222 }, { 150, 186, 130 }, { 226, 160, 130 }, { 196, 176, 214 }, { 240, 188, 96 } })[tint % 8 + 1]
	local trim = if tint % 3 == 0 then { 250, 246, 236 } else { c[1] - 34, c[2] - 32, c[3] - 28 }
	local w, d, fh = 19.4, 17, 9.4
	local h = storeys * fh
	st.box("slab", 0, -4.4, 0, w, 10, d + 0.8, "Cobblestone", { 150, 146, 142 })
	for q = -1, 1, 2 do
		st.box("wall", 0, h / 2, q * (d / 2 - 0.4), w, h, 0.8, "Concrete", c).box("wall", q * (w / 2 - 0.4), h / 2, 0, 0.8, h, d - 1.6, "Concrete", c)
		st.box("glass", q * 5, h / 2 + 1.2, 0, 3.8, h - 5.4, d + 0.5, "Glass", GLASS)
	end
	for f = 1, storeys - 1 do
		st.box("deco", 0, f * fh, 0, w - 0.1, 2.6, d + 0.9, "Concrete", trim)
	end
	st.box("deco", 0, 3.9, d / 2 + 0.15, 4, 7.2, 0.7, "Wood", ({ { 104, 72, 48 }, { 60, 110, 150 }, { 150, 50, 44 }, { 60, 120, 80 } })[tint % 4 + 1])
	if arid or tint % 5 == 0 then
		return st.box("roof", 0, h + 0.8, 0, w, 1.6, d + 1.2, "Concrete", trim).box("deco", 4.6, h + 3, -3, 5, 3, 5, "Concrete", c)
	end
	for q = -1, 1, 2 do
		st.box("roof", 0, h + 3.4, q * (d / 4 + 0.3), w, 6.8, d / 2 + 0.8, "Slate", if snow then WHITE_ROOF else ROOF[(tint // 3) % #ROOF + 1], 1, { 0, if q == 1 then 180 else 0, 0 }, "Wedge")
	end
	return st.box("deco", -w / 2 + 2, h + 6.4, 2.4, 2.4, 5, 2.4, "Brick", { 168, 92, 72 })
end

-- desert house: flat roof with a parapet and a room on top
function S.adobe(tint)
	local st = new("Adobe house", 1.3)
	local c = ({ { 226, 186, 130 }, { 236, 206, 158 }, { 214, 164, 112 }, { 240, 222, 190 } })[tint % 4 + 1]
	local dark = { c[1] - 30, c[2] - 32, c[3] - 30 }
	local w, d, h = 28, 22, 11
	st.box("slab", 0, -3.2, 0, w + 1, 8, d + 1, "Concrete", dark)
	for q = -1, 1, 2 do
		st.box("wall", 0, h / 2, q * d / 2, w, h, 1.4, "Concrete", c).box("wall", q * w / 2, h / 2, 0, 1.4, h, d, "Concrete", c)
		st.box("glass", q * 8, 6.4, 0, 3, 3.6, d + 1.8, "Glass", GLASS)
	end
	st.box("roof", 0, h + 0.4, 0, w + 0.6, 1.6, d + 0.6, "Concrete", dark)
	if tint % 3 ~= 0 then
		st.box("deco", if tint % 2 == 0 then 6 else -6, h + 5, 0, 13, 8, 13, "Concrete", c).box("deco", if tint % 2 == 0 then 6 else -6, h + 9.4, 0, 14, 1, 14, "Concrete", dark)
	end
	return st.box("deco", 0, 4, d / 2 + 0.4, 4.4, 7.6, 1, "Wood", { 70, 120, 140 }).box("deco", 0, 9.4, d / 2 + 3.6, 14, 0.4, 6, "Fabric", ({ { 206, 70, 56 }, { 66, 128, 168 }, { 232, 176, 64 } })[tint % 3 + 1], 1, { 12, 0, 0 })
end

local SHOPS = { { "MARKET", { 66, 150, 92 } }, { "CAFE", { 200, 70, 60 } }, { "BAKERY", { 226, 160, 60 } }, { "GARAGE", { 60, 116, 190 } }, { "HOTEL", { 140, 76, 150 } }, { "PHARMACY", { 50, 160, 150 } } }
function S.shop(kind, snow)
	local st = new("Shop", 1)
	local q = SHOPS[kind % #SHOPS + 1]
	local w, d, h = 38, 24, 14
	local c = PLASTER[(kind + 3) % #PLASTER + 1]
	st.box("slab", 0, -3, 0, w + 2, 8, d + 2, "Concrete", { 160, 158, 154 })
	st.box("wall", 0, h / 2, -d / 2, w, h, 0.9, "Concrete", c).box("wall", -w / 2, h / 2, 0, 0.9, h, d, "Concrete", c).box("wall", w / 2, h / 2, 0, 0.9, h, d, "Concrete", c)
	st.box("wall", 0, h - 2.4, d / 2, w, 4.8, 0.9, "Concrete", c).box("glass", 0, 5.2, d / 2, w - 2, 8.6, 0.4, "Glass", GLASS)
	st.box("deco", 0, h - 1.6, d / 2 + 0.8, w - 8, 4, 0.6, "SmoothPlastic", q[2]).text(q[1], { 255, 255, 255 })
	st.box("deco", 0, h - 5, d / 2 + 3.2, w - 2, 0.4, 6, "Fabric", q[2], 1, { 16, 0, 0 })
	return st.box("roof", 0, h + 0.4, 0, w + 1.6, 1.4, d + 1.6, "Concrete", if snow then WHITE_ROOF else { 96, 100, 112 }).box("deco", 9, h + 2.6, -4, 6, 3.4, 5, "Metal", { 190, 196, 204 })
end

-- high-rise: every storey pair is one glazed core with a floor band; piers run the full height
function S.office(levels, tint)
	local st = new("Office tower", 3)
	local c = ({ { 226, 230, 236 }, { 88, 104, 134 }, { 224, 190, 140 }, { 178, 92, 76 } })[tint % 4 + 1]
	local pane = ({ { 86, 160, 206 }, { 120, 206, 232 }, { 76, 138, 178 }, { 104, 186, 204 } })[tint % 4 + 1]
	local w, d, fh = 58, 46, 19
	local top = levels * fh + 6
	st.box("slab", 0, -5, 0, w + 6, 14, d + 6, "Concrete", { 170, 170, 172 })
	for f = 1, levels do
		st.box("wall", 0, 6 + (f - 0.5) * fh, 0, w - 2, fh, d - 2, "SmoothPlastic", pane, f)
		st.box("deco", 0, 6 + f * fh - 1.2, 0, w, 2.4, d, "Concrete", c, f)
		st.box("deco", 0, 6 + (f - 0.5) * fh - 0.6, 0, w - 0.6, 1.2, d - 0.6, "Concrete", c, f)
	end
	for i = -1, 1, 2 do
		for k = -1, 1, 2 do
			st.box("wall", i * (w / 2 - 1.6), top / 2, k * (d / 2 - 1.6), 4.4, top, 4.4, "Concrete", c, 1)
		end
		st.box("deco", i * w * 0.17, top / 2, 0, 2.4, top, d + 0.8, "Concrete", c, 1)
	end
	return st.box("roof", 0, top + 1, 0, w + 1.6, 3, d + 1.6, "Concrete", c, levels).box("deco", -10, top + 6, 4, 20, 8, 16, "Metal", { 150, 158, 170 }, levels).box("deco", 16, top + 14, -8, 0.8, 24, 0.8, "Metal", { 214, 66, 56 }, levels)
end

-- garage, transformer house, store: the small box that stands beside everything else
function S.hut(tint, snow)
	local st = new("Hut", 1)
	local c = ({ { 188, 190, 188 }, { 206, 176, 128 }, { 130, 156, 172 }, { 176, 116, 92 } })[tint % 4 + 1]
	return st.box("wall", 0, 3, 0, 16, 13, 13, "Concrete", c).box("roof", 0, 10, 0, 18, 1.1, 15, "Metal", if snow then WHITE_ROOF else { 98, 108, 124 }).box("deco", 0, 4, 6.4, 9, 7.6, 0.8, "Metal", ({ { 70, 126, 178 }, { 196, 78, 60 }, { 84, 146, 96 }, { 226, 172, 66 } })[(tint + 1) % 4 + 1])
end

function S.windmill()
	local st = new("Windmill", 1.4)
	st.cyl("wall", 0, 8, 0, 9, 24, "Concrete", { 238, 232, 214 }, 1).cyl("wall", 0, 28, 0, 7, 16, "Concrete", { 238, 232, 214 }, 2).box("roof", 0, 38, 0, 13, 6, 13, "Wood", { 170, 78, 56 }, 2)
	for i = 0, 3 do
		st.box("deco", math.sin(i * math.pi / 2 + 0.5) * 12, 34 + math.cos(i * math.pi / 2 + 0.5) * 12, 9, 3.6, 24, 0.5, "Wood", { 210, 188, 150 }, 2, { 0, 0, -math.deg(i * math.pi / 2 + 0.5) })
	end
	return st.box("deco", 0, 34, 8, 2, 2, 4, "Metal", { 96, 92, 92 }, 2).box("deco", 0, 4, 8.8, 4, 8, 1, "Wood", { 104, 72, 48 }, 1)
end

function S.monument(color)
	local st = new("Monument", 4)
	return st.box("solid", 0, 0.6, 0, 34, 1.6, 34, "Concrete", { 196, 194, 190 }).box("solid", 0, 2.2, 0, 22, 1.8, 22, "Concrete", { 208, 206, 202 }).box("wall", 0, 7, 0, 10, 8, 10, "Concrete", { 176, 172, 170 }).box("wall", 0, 28, 0, 5, 34, 5, "Concrete", { 226, 222, 214 }).box("deco", 0, 47, 0, 4, 4, 4, "Metal", { 240, 196, 72 }, 1, { 45, 0, 45 })
end

-- landmarks ---------------------------------------------------------------------------
local BRICK, CREAM, SLATE, TIMBER = { 206, 92, 70 }, { 246, 226, 180 }, { 92, 108, 136 }, { 150, 98, 60 }
local function gable(st, x, y, z, w, d, rise, color, floor) -- two roof slopes with the ridge along x
	local run = d / 2 + 1.5
	local len, a = math.sqrt(run * run + rise * rise), math.deg(math.atan2(rise, run))
	for s = -1, 1, 2 do
		st.box("roof", x, y + rise / 2, z + s * run / 2, w + 2.4, 1, len + 0.6, "Slate", color, floor, { s * a, 0, 0 })
	end
end

function S.fireStation(snow)
	local st = new("Fire station", 2)
	local w, d, h = 54, 30, 20
	st.box("slab", 0, -3, 0, w + 4, 8, d + 4, "Concrete", { 160, 160, 162 })
	st.box("wall", 0, h / 2, -d / 2, w, h, 1, "Brick", BRICK).box("wall", -w / 2, h / 2, 0, 1, h, d, "Brick", BRICK).box("wall", w / 2, h / 2, 0, 1, h, d, "Brick", BRICK).box("wall", 0, h - 3, d / 2, w, 6, 1, "Brick", BRICK)
	for i = 0, 3 do
		st.box("wall", -w / 2 + 2 + i * (w - 4) / 3, 7, d / 2, 4, 14, 1, "Brick", BRICK)
	end
	for i = 0, 2 do -- one gate stands open
		local x = -w / 2 + 2 + (i + 0.5) * (w - 4) / 3
		if i ~= 1 then
			st.box("wall", x, 6.8, d / 2, 12.6, 12.8, 0.6, "Metal", { 248, 246, 240 }).box("deco", x, 8.6, d / 2 + 0.4, 12.6, 1.2, 0.3, "Metal", { 226, 60, 48 })
		end
	end
	st.box("deco", 0, h - 2.4, d / 2 + 0.8, 34, 4, 0.6, "SmoothPlastic", { 226, 60, 48 }).text("FIRE STATION", { 255, 255, 255 })
	st.box("roof", 0, h + 0.6, 0, w + 2, 1.4, d + 2, "Concrete", if snow then WHITE_ROOF else SLATE)
	-- hose tower
	st.box("wall", w / 2 - 6, h + 9, -d / 2 + 6, 10, 18, 10, "Brick", BRICK, 2).box("roof", w / 2 - 6, h + 19, -d / 2 + 6, 12, 2, 12, "Slate", { 226, 60, 48 }, 2).box("glass", w / 2 - 6, h + 13, -d / 2 + 11.2, 5, 5, 0.4, "Glass", GLASS, 2)
	-- the engine in the open gate
	st.box("wall", 0, 5, d / 2 + 2, 7.4, 6.4, 18, "Metal", { 232, 46, 40 }).box("glass", 0, 6.4, d / 2 + 11.2, 6.4, 3, 0.4, "Glass", GLASS).box("deco", 0, 9, d / 2 + 1, 1.8, 0.8, 19, "Metal", { 240, 240, 240 }).box("deco", 0, 8.7, d / 2 + 9.6, 5, 0.9, 1.2, "Neon", { 70, 150, 255 })
	for s = -1, 1, 2 do
		for k = 0, 1 do
			st.box("deco", s * 3.4, 2, d / 2 - 3 + k * 10, 1.2, 3, 3, "Rubber", { 44, 46, 54 }, 1, nil, "Cylinder")
		end
	end
	return st
end

function S.school(snow)
	local st = new("School", 2)
	local w, d, h = 92, 28, 13
	st.box("slab", 0, -3, 0, w + 4, 8, d + 4, "Concrete", { 164, 162, 158 })
	for f = 1, 2 do
		local y = (f - 1) * h
		for i = 1, 6 do
			local x = -w / 2 + (i - 0.5) * w / 6
			for s = -1, 1, 2 do
				if not (f == 1 and s == 1 and (i == 3 or i == 4)) then
					st.box("wall", x, y + 2.4, s * d / 2, w / 6 - 0.1, 4.8, 1, "Brick", { 238, 176, 84 }, f).box("glass", x, y + 7.6, s * d / 2, w / 6 - 2, 5.4, 0.4, "Glass", GLASS, f).box("wall", x, y + 11.6, s * d / 2, w / 6 - 0.1, 2.8, 1, "Brick", { 238, 176, 84 }, f)
				end
			end
		end
		st.box("wall", -w / 2, y + h / 2, 0, 1, h, d, "Brick", { 226, 160, 72 }, f).box("wall", w / 2, y + h / 2, 0, 1, h, d, "Brick", { 226, 160, 72 }, f)
		st.box("slab", 0, y + h - 0.3, 0, w, 0.8, d, "Concrete", { 214, 208, 196 }, f)
	end
	gable(st, 0, h * 2, 0, w, d, 9, if snow then WHITE_ROOF else { 196, 74, 58 }, 2)
	-- porch, name and clock
	for s = -1, 1, 2 do
		st.cyl("deco", s * 11, 6, d / 2 + 6, 1.2, 12, "Concrete", { 250, 248, 240 })
	end
	st.box("deco", 0, 12.8, d / 2 + 4, 28, 1.8, 9, "Concrete", { 250, 248, 240 }).box("deco", 0, 16.4, d / 2 + 0.9, 24, 4.4, 0.7, "SmoothPlastic", { 58, 110, 196 }).text("SCHOOL", { 255, 255, 255 })
	return st.box("deco", 0, 22.6, d / 2 + 0.9, 0.7, 6, 6, "SmoothPlastic", { 252, 252, 250 }, 2, { 0, 90, 0 }, "Cylinder").box("deco", 0, 23.6, d / 2 + 1.4, 0.4, 2.4, 0.2, "SmoothPlastic", { 40, 42, 50 }, 2).box("deco", 0.8, 22.6, d / 2 + 1.4, 1.8, 0.4, 0.2, "SmoothPlastic", { 40, 42, 50 }, 2)
end

-- striped awnings round a well
function S.market()
	local st = new("Market", 1)
	local tone = { { 232, 72, 62 }, { 62, 140, 220 }, { 250, 186, 50 }, { 86, 182, 92 } }
	for i = 0, 5 do
		local x, s = (i % 3 - 1) * 26, if i < 3 then -1 else 1
		local z = s * 17
		local c = tone[i % 4 + 1]
		st.box("wall", x, 2, z, 16, 4, 6, "WoodPlanks", TIMBER)
		for k = -1, 1, 2 do
			st.box("deco", x + k * 7.6, 5, z - s * 4, 0.7, 10, 0.7, "Wood", TIMBER).box("deco", x + k * 7.6, 6, z + s * 3, 0.7, 12, 0.7, "Wood", TIMBER)
		end
		for k = 0, 4 do
			st.box("roof", x - 7.2 + k * 3.6, 11, z - s * 0.6, 3.6, 0.5, 10, "Fabric", if k % 2 == 0 then c else { 252, 250, 244 }, 1, { s * -14, 0, 0 })
		end
		for k = -1, 1 do
			st.box("deco", x + k * 4.6, 4.7, z, 3.6, 1.6, 3.6, "Wood", ({ { 226, 70, 50 }, { 250, 160, 40 }, { 120, 190, 70 } })[(k + i) % 3 + 1])
		end
	end
	return st.cyl("wall", 0, 2, 0, 4.4, 4, "Cobblestone", { 176, 174, 178 }).cyl("deco", 0, 3.6, 0, 3.4, 1, "SmoothPlastic", { 80, 170, 220 }).box("deco", -4, 6.4, 0, 0.7, 9, 0.7, "Wood", TIMBER).box("deco", 4, 6.4, 0, 0.7, 9, 0.7, "Wood", TIMBER).box("roof", 0, 12, 2, 10, 0.6, 5.4, "Slate", { 196, 74, 58 }, 1, { 40, 0, 0 }).box("roof", 0, 12, -2, 10, 0.6, 5.4, "Slate", { 196, 74, 58 }, 1, { -40, 0, 0 })
end

-- old castle with a gate, four round towers and a keep; one wall has fallen in
function S.castle(sand)
	local st = new("Castle", 5)
	local c = if sand then { 226, 186, 124 } else { 178, 182, 196 }
	local c2, cap = { c[1] - 22, c[2] - 22, c[3] - 22 }, if sand then { 206, 98, 62 } else { 66, 104, 176 }
	local w, h = 104, 24
	for s = -1, 1, 2 do
		for i = -1, 1 do -- curtain walls in thirds
			if not (s == -1 and i == 1) then
				st.box("wall", s * w / 2, h / 2 - 2, i * w / 3, 6, h + 4, w / 3 - 0.1, "Cobblestone", if i == 0 then c2 else c)
			end
			if not (s == 1 and i == 0) then
				st.box("wall", i * w / 3, h / 2 - 2, s * w / 2, w / 3 - 0.1, h + 4, 6, "Cobblestone", if i == 0 then c2 else c)
			end
		end
		for i = -4, 4 do
			if math.abs(i) > 1 or s == -1 then
				st.box("deco", i * 10, h + 1.6, s * w / 2, 5, 3.4, 6, "Cobblestone", c)
			end
			if not (s == -1 and i > 1) then
				st.box("deco", s * w / 2, h + 1.6, i * 10, 6, 3.4, 5, "Cobblestone", c)
			end
		end
		for q = -1, 1, 2 do
			st.cyl("wall", s * w / 2, 16, q * w / 2, 9, 40, "Cobblestone", c, 1).cyl("deco", s * w / 2, 37, q * w / 2, 10, 4, "Cobblestone", c2, 1)
			for k = 0, 3 do -- pointed cap in four shrinking steps
				st.cyl("roof", s * w / 2, 41 + k * 4.4, q * w / 2, 10 - k * 2.6, 4.6, "Slate", cap, 1)
			end
		end
		-- gatehouse
		st.box("wall", s * 13, 14, w / 2, 9, 34, 12, "Cobblestone", c).box("deco", s * 13, 32.4, w / 2, 10.4, 3, 13.4, "Cobblestone", c2)
	end
	st.box("wall", 0, 25, w / 2, 17, 10, 8, "Cobblestone", c2).box("deco", 0, 26, w / 2 + 4.4, 8, 10, 0.4, "Fabric", cap)
	-- keep
	for f = 1, 2 do
		for i = 0, 3 do
			local a = i * math.pi / 2
			st.box("wall", math.sin(a) * 15, (f - 1) * 20 + 10, -14 + math.cos(a) * 15, 30, 20, 3, "Cobblestone", if f == 1 then c else c2, f + 1, { 0, i * 90, 0 })
			st.box("deco", math.sin(a) * 16.6, (f - 1) * 20 + 12, -14 + math.cos(a) * 16.6, 4, 8, 0.3, "SmoothPlastic", { 50, 54, 72 }, f + 1, { 0, i * 90, 0 })
		end
		st.box("slab", 0, f * 20, -14, 32, 1.6, 32, "Cobblestone", c2, f + 1)
	end
	for i = -1, 1 do
		for s = -1, 1, 2 do
			st.box("deco", i * 13, 43, -14 + s * 14.6, 5, 4, 3, "Cobblestone", c, 3)
		end
	end
	st.box("deco", 0, 52, -14, 0.8, 22, 0.8, "Metal", { 240, 240, 240 }, 3).box("deco", 5.4, 59.6, -14, 10, 6, 0.3, "Fabric", cap, 3)
	for i = 0, 4 do -- rubble in the breach
		st.box("deco", -w / 2 + (i % 2) * 7 - 2, 1.4, w / 3 - 14 + i * 7, 6, 4, 6, "Cobblestone", c2, 1, { i * 23, i * 40, 15 })
	end
	return st
end

function S.hospital(snow)
	local st = new("Hospital", 3)
	local w, d, fh = 76, 34, 12
	st.box("slab", 0, -4, 0, w + 4, 10, d + 4, "Concrete", { 168, 170, 174 })
	for f = 1, 4 do
		local y = (f - 1) * fh + 1
		for s = -1, 1, 2 do
			for g = -1, 1 do
				if not (f == 1 and s == 1 and g == 0) then
					st.box("wall", g * w / 3, y + 2, s * d / 2, w / 3 - 0.1, 4, 1, "Concrete", { 250, 250, 248 }, f)
				end
				st.box("glass", g * w / 3, y + 7, s * d / 2, w / 3 - 0.6, 6, 0.4, "Glass", GLASS, f)
			end
			st.box("wall", s * w / 2, y + fh / 2, 0, 1, fh, d, "Concrete", { 226, 236, 244 }, f)
		end
		st.box("slab", 0, y + fh - 0.8, 0, w + 1, 1.8, d + 1, "Concrete", { 120, 196, 214 }, f)
	end
	st.box("roof", 0, fh * 4 + 1.4, 0, w + 1, 1, d + 1, "Concrete", if snow then WHITE_ROOF else { 200, 204, 212 }, 4)
	st.box("deco", 0, fh * 4 - 6, d / 2 + 1, 16, 16, 0.8, "SmoothPlastic", { 252, 252, 252 }, 4).box("deco", 0, fh * 4 - 6, d / 2 + 1.5, 11, 3.6, 0.5, "Neon", { 236, 52, 48 }, 4).box("deco", 0, fh * 4 - 6, d / 2 + 1.5, 3.6, 11, 0.5, "Neon", { 236, 52, 48 }, 4)
	return st.box("deco", 0, 10.4, d / 2 + 6, 26, 1.4, 12, "Concrete", { 236, 52, 48 }).box("deco", -11, 5, d / 2 + 11, 1.2, 10, 1.2, "Concrete", { 250, 250, 248 }).box("deco", 11, 5, d / 2 + 11, 1.2, 10, 1.2, "Concrete", { 250, 250, 248 })
end

function S.greenhouse()
	local st = new("Greenhouse", 1)
	local w, d = 36, 20
	st.box("wall", 0, 1.2, -d / 2, w, 3.4, 0.8, "Brick", BRICK).box("wall", 0, 1.2, d / 2, w, 3.4, 0.8, "Brick", BRICK)
	for i = 0, 5 do
		local x = -w / 2 + i * w / 5
		st.box("deco", x, 6, -d / 2, 0.6, 12, 0.6, "Metal", { 250, 250, 248 }).box("deco", x, 6, d / 2, 0.6, 12, 0.6, "Metal", { 250, 250, 248 })
		if i < 5 then
			for s = -1, 1, 2 do
				st.box("glass", x + w / 10, 7.4, s * d / 2, w / 5 - 0.6, 9, 0.3, "Glass", GLASS).box("glass", x + w / 10, 14.6, s * d / 4, w / 5 - 0.6, 0.3, 11.4, "Glass", GLASS, 1, { s * 27, 0, 0 })
			end
			st.box("deco", x + w / 10, 2, -4, 5, 2.6, 4, "Grass", { 88, 190, 78 }).box("deco", x + w / 10, 2, 4, 5, 2.6, 4, "Grass", if i % 2 == 0 then { 236, 98, 120 } else { 250, 190, 60 })
		end
	end
	return st.box("deco", 0, 17.2, 0, w, 0.7, 0.7, "Metal", { 250, 250, 248 })
end

-- football ground with a stand and floodlights
function S.stadium()
	local st = new("Stadium", 2)
	st.box("solid", 0, 0.05, 6, 84, 0.5, 52, "Grass", { 104, 196, 82 })
	for i = -2, 2 do
		if i % 2 == 0 then
			st.box("deco", i * 16.8, 0.36, 6, 16.8, 0.1, 52, "Grass", { 86, 176, 70 })
		end
	end
	st.box("deco", 0, 0.44, 6, 0.8, 0.1, 50, "SmoothPlastic", { 250, 250, 250 }).box("deco", 0, 0.44, -19, 82, 0.1, 0.8, "SmoothPlastic", { 250, 250, 250 }).box("deco", 0, 0.44, 31, 82, 0.1, 0.8, "SmoothPlastic", { 250, 250, 250 })
	for s = -1, 1, 2 do
		st.box("deco", s * 40, 4, -1, 0.7, 8, 0.7, "Metal", { 250, 250, 250 }).box("deco", s * 40, 4, 13, 0.7, 8, 0.7, "Metal", { 250, 250, 250 }).box("deco", s * 40, 8, 6, 0.7, 0.7, 14.6, "Metal", { 250, 250, 250 })
		st.box("deco", s * 45, 20, -32, 1.4, 40, 1.4, "Metal", { 150, 158, 170 }).box("deco", s * 45, 41, -31.4, 12, 6, 1, "Metal", { 80, 88, 102 }).box("lamp", s * 45, 41, -30.7, 11, 5, 0.4, "Neon", { 255, 246, 214 })
	end
	for i = 0, 4 do -- terraces
		st.box("wall", 0, 1 + i * 1.6, -26 - i * 4, 76, 2.4 + i * 3.2, 4, "Concrete", { 196, 200, 208 })
		st.box("deco", 0, 3 + i * 3.2, -26 - i * 4, 74, 1.2, 1.6, "SmoothPlastic", if i % 2 == 0 then { 232, 66, 56 } else { 62, 132, 222 })
	end
	st.box("wall", 0, 14, -45, 78, 32, 1.2, "Concrete", { 214, 218, 226 }).box("roof", 0, 29, -35, 80, 1, 24, "Metal", { 62, 132, 222 }, 2, { -8, 0, 0 })
	return st
end

function S.playground()
	local st = new("Playground", 0.5)
	local red, blue, yellow = { 236, 66, 56 }, { 58, 134, 226 }, { 252, 196, 48 }
	st.box("solid", 0, 0.05, 0, 40, 0.4, 28, "Sand", { 246, 220, 160 })
	-- slide tower
	for i = 0, 3 do
		st.box("deco", -12 + (i % 2) * 6, 6, -3 + math.floor(i / 2) * 6, 0.8, 12, 0.8, "Metal", blue)
	end
	st.box("wall", -9, 7, 0, 7, 0.7, 7, "WoodPlanks", yellow).box("roof", -9, 13, 0, 8.4, 1, 8.4, "Metal", red).box("roof", -9, 14.4, 0, 5, 2, 5, "Metal", red).box("deco", 0, 3.7, 0, 13, 0.6, 3.6, "Metal", yellow, 1, { 0, 0, -30 })
	-- swings
	for s = -1, 1, 2 do
		st.box("deco", 14, 5.6, s * 7 - 1.6, 0.7, 12, 0.7, "Metal", red, 1, { 16, 0, 0 }).box("deco", 14, 5.6, s * 7 + 1.6, 0.7, 12, 0.7, "Metal", red, 1, { -16, 0, 0 }).box("deco", 14, 2.6, s * 3, 1.6, 0.4, 3, "Wood", TIMBER).box("deco", 14, 7, s * 3 - 1.3, 0.2, 8.6, 0.2, "Metal", { 200, 204, 210 }).box("deco", 14, 7, s * 3 + 1.3, 0.2, 8.6, 0.2, "Metal", { 200, 204, 210 })
	end
	return st.box("deco", 14, 11.2, 0, 0.9, 0.9, 16, "Metal", red).box("deco", 3, 1.6, 9, 13, 0.7, 1.8, "WoodPlanks", blue, 1, { 0, 0, 10 }).box("deco", 3, 0.9, 9, 1.4, 1.6, 1.6, "Metal", red)
end

function S.clockTower(sand)
	local st = new("Clock tower", 3)
	local c = if sand then CREAM else BRICK
	for f = 1, 4 do
		for i = 0, 3 do
			local a = i * math.pi / 2
			st.box("wall", math.sin(a) * 6.4, (f - 0.5) * 13, math.cos(a) * 6.4, 13.6, 13, 0.9, "Brick", if f % 2 == 0 then { c[1] - 14, c[2] - 12, c[3] - 10 } else c, f, { 0, i * 90, 0 })
			if f < 4 then
				st.box("glass", math.sin(a) * 6.8, (f - 0.5) * 13, math.cos(a) * 6.8, 3, 6, 0.5, "Glass", GLASS, f, { 0, i * 90, 0 })
			else
				st.box("deco", math.sin(a) * 7, 46, math.cos(a) * 7, 0.6, 9, 9, "SmoothPlastic", { 252, 250, 240 }, f, { 0, i * 90 + 90, 0 }, "Cylinder").box("deco", math.sin(a) * 7.4, 47.4, math.cos(a) * 7.4, 0.7, 3.4, 0.4, "SmoothPlastic", { 40, 42, 52 }, f, { 0, i * 90, 0 })
			end
		end
		st.box("slab", 0, f * 13, 0, 15.4, 1.4, 15.4, "Concrete", { 250, 244, 226 }, f)
	end
	for k = 0, 3 do
		st.box("roof", 0, 54.6 + k * 4, 0, 15 - k * 4, 4.2, 15 - k * 4, "Slate", { 66, 150, 140 }, 4)
	end
	return st
end

function S.diner(tint)
	local st = new("Diner", 1)
	local c = ({ { 236, 70, 84 }, { 48, 176, 190 }, { 250, 150, 50 } })[tint % 3 + 1]
	local w, d = 36, 20
	st.box("slab", 0, -3, 0, w + 2, 8, d + 2, "Concrete", { 166, 164, 160 })
	st.box("wall", 0, 6, -d / 2, w, 12, 0.9, "Metal", { 244, 246, 250 }).box("wall", -w / 2, 6, 0, 0.9, 12, d, "Metal", { 244, 246, 250 }).box("wall", w / 2, 6, 0, 0.9, 12, d, "Metal", { 244, 246, 250 })
	st.box("wall", 0, 2.4, d / 2, w, 3, 0.9, "Metal", c).box("glass", 0, 6.6, d / 2, w - 1, 5.6, 0.4, "Glass", GLASS).box("deco", 0, 10.4, d / 2 + 0.3, w + 0.6, 2, 1.2, "Neon", c)
	st.box("roof", 0, 12.4, 0, w + 2, 1.4, d + 2, "Metal", { 250, 250, 252 })
	-- the giant burger on the roof
	st.cyl("deco", 0, 14.4, 0, 5.6, 2.4, "SmoothPlastic", { 232, 160, 76 }).cyl("deco", 0, 16.2, 0, 6.2, 1.2, "SmoothPlastic", { 104, 190, 74 }).cyl("deco", 0, 17.4, 0, 5.8, 1.6, "SmoothPlastic", { 122, 72, 44 }).cyl("deco", 0, 18.6, 0, 6, 0.8, "SmoothPlastic", { 254, 200, 54 }).cyl("deco", 0, 20, 0, 5.8, 2.2, "SmoothPlastic", { 238, 168, 82 }).cyl("deco", 0, 21.6, 0, 4.4, 1.4, "SmoothPlastic", { 240, 174, 90 })
	return st
end

return S
