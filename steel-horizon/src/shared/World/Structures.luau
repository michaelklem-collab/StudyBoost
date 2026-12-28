--!nonstrict
-- Parametric buildings and props as plain part lists. Each part:
-- {cf = CFrame relative to the structure, size, mat, color, kind, floor, shape}
-- kind: wall, glass, slab, roof (destructible) | deco (falls with the building) | solid (permanent) | fuel (explodes)
local S = {}
local CF, V3 = CFrame.new, Vector3.new
local rad = math.rad

local function new(name, hp)
	local st = { name = name, hp = hp or 1, parts = {}, floors = 1 }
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

local PANEL = { { 186, 178, 160 }, { 170, 172, 168 }, { 196, 184, 158 }, { 158, 164, 160 }, { 188, 170, 150 } }
local GLASS = { 96, 118, 128 }

-- Panel apartment block: bays along x, every window and panel is its own breakable part.
function S.apartment(bays, floors, tint, damaged)
	local st = new("Apartment block", 1)
	local c = PANEL[tint % #PANEL + 1]
	local c2 = { c[1] - 18, c[2] - 16, c[3] - 12 }
	local bw, fh, dep = 11, 9.5, 34
	local w = bays * bw
	for f = 1, floors do
		local y0 = (f - 1) * fh
		for side = -1, 1, 2 do
			local z = side * dep / 2
			for b = 1, bays do
				local x = -w / 2 + (b - 0.5) * bw
				local h = ((b * 31 + f * 17 + side * 7 + tint * 13) % 100) / 100
				local gone = damaged and h < 0.16
				if f == 1 and side == 1 and b % 3 == 2 then -- entrance
					st.box("wall", x - 4.4, y0 + fh / 2, z, 2.2, fh, 0.8, "Concrete", c, f).box("wall", x + 4.4, y0 + fh / 2, z, 2.2, fh, 0.8, "Concrete", c, f).box("deco", x, y0 + 8.3, z + 2.2, 8, 0.4, 4.6, "Concrete", c2, f)
				elseif not gone then
					st.box("wall", x, y0 + 1.75, z, bw - 0.12, 3.5, 0.8, "Concrete", c, f)
					st.box("wall", x - bw / 2 + 1.35, y0 + 6.5, z, 2.7, 6, 0.8, "Concrete", c, f)
					st.box("wall", x + 1.35, y0 + 8.9, z, bw - 2.7, 1.2, 0.8, "Concrete", c, f)
					st.box("glass", x + 1.35, y0 + 5.9, z - side * 0.1, bw - 2.8, 4.8, 0.2, "Glass", GLASS, f)
					if f > 1 and (b + f) % 4 == 0 and side == 1 then -- balcony
						st.box("deco", x + 1.35, y0 + 0.2, z + 2.4, 8, 0.4, 4, "Concrete", c2, f).box("deco", x + 1.35, y0 + 1.9, z + 4.3, 8, 3, 0.25, "CorrodedMetal", { 110, 128, 136 }, f)
					end
				end
			end
		end
		for side = -1, 1, 2 do
			for q = -1, 1, 2 do
				st.box("wall", side * w / 2, y0 + fh / 2, q * dep / 4, 0.8, fh, dep / 2, "Concrete", c2, f)
			end
		end
		st.box("wall", 0, y0 + fh / 2, 0, 0.6, fh, dep - 1, "Concrete", { 178, 176, 168 }, f)
		for q = -1, 1, 2 do
			st.box("slab", q * w / 4, y0 + fh - 0.3, 0, w / 2, 0.6, dep, "Concrete", { 150, 148, 142 }, f)
		end
	end
	local top = floors * fh
	st.box("roof", 0, top + 0.3, 0, w + 1.6, 0.7, dep + 1.6, "Asphalt", { 74, 74, 76 }, floors)
	for i = -1, 1 do
		st.box("deco", i * w * 0.3, top + 2, 4, 4, 3.6, 3, "Brick", { 140, 96, 78 }, floors)
	end
	st.box("deco", w * 0.2, top + 5, -6, 0.2, 9, 0.2, "Metal", { 90, 90, 92 }, floors)
	return st
end

-- Cheaper block for the outskirts: three-bay panels, still destructible floor by floor
function S.block(bays, floors, tint)
	local st = new("Apartment block", 1)
	local c = PANEL[tint % #PANEL + 1]
	local fh, dep, bw = 9.5, 32, 30
	local w = bays * bw
	for f = 1, floors do
		local y = (f - 1) * fh
		for side = -1, 1, 2 do
			for b = 1, bays do
				local x = -w / 2 + (b - 0.5) * bw
				st.box("wall", x, y + 1.9, side * dep / 2, bw, 3.8, 0.8, "Concrete", c, f).box("glass", x, y + 6.4, side * (dep / 2 - 0.1), bw - 1.2, 5.2, 0.3, "Glass", GLASS, f)
				st.box("wall", x - bw / 2 + 1, y + 6.6, side * dep / 2, 2, 5.8, 0.9, "Concrete", c, f)
			end
			st.box("wall", side * w / 2, y + fh / 2, 0, 0.8, fh, dep, "Concrete", { c[1] - 16, c[2] - 14, c[3] - 12 }, f)
		end
		st.box("slab", 0, y + fh - 0.3, 0, w, 0.6, dep, "Concrete", { 150, 148, 142 }, f)
	end
	return st.box("roof", 0, floors * fh + 0.3, 0, w + 1.4, 0.7, dep + 1.4, "Asphalt", { 74, 74, 76 }, floors).box("deco", w * 0.25, floors * fh + 2, 0, 5, 3.6, 4, "Brick", { 140, 96, 78 }, floors)
end

function S.house(tint, snow)
	local st = new("House", 1)
	local walls = ({ { 126, 98, 70 }, { 92, 118, 132 }, { 148, 132, 92 }, { 104, 128, 96 }, { 150, 104, 78 } })[tint % 5 + 1]
	local trim = { 226, 224, 214 }
	local w, d, h = 26, 20, 9
	st.box("slab", 0, 0.5, 0, w + 1, 1.4, d + 1, "Cobblestone", { 128, 124, 116 })
	for side = -1, 1, 2 do
		for b = -1, 1 do
			local x = b * w / 3
			if side == 1 and b == 0 then
				st.box("wall", x - 3.2, 1 + h / 2, d / 2, 2.2, h, 0.8, "WoodPlanks", walls).box("wall", x + 3.2, 1 + h / 2, d / 2, 2.2, h, 0.8, "WoodPlanks", walls).box("deco", x, 1 + 3.6, d / 2, 4.2, 7.2, 0.4, "Wood", { 82, 62, 46 })
			else
				st.box("wall", x, 2.6, side * d / 2, w / 3, 3.2, 0.8, "WoodPlanks", walls).box("wall", x, 9.2, side * d / 2, w / 3, 1.6, 0.8, "WoodPlanks", walls)
				st.box("wall", x - 3.3, 6.3, side * d / 2, 2, 4.2, 0.8, "WoodPlanks", walls).box("wall", x + 3.3, 6.3, side * d / 2, 2, 4.2, 0.8, "WoodPlanks", walls)
				st.box("glass", x, 6.3, side * d / 2, 4.6, 4.2, 0.2, "Glass", GLASS)
				st.box("deco", x, 6.3, side * (d / 2 + 0.3), 0.3, 4.2, 0.3, "Wood", trim).box("deco", x, 8.6, side * (d / 2 + 0.4), 5.6, 0.7, 0.4, "Wood", trim).box("deco", x - 2.6, 6.3, side * (d / 2 + 0.4), 0.6, 4.4, 0.3, "Wood", trim).box("deco", x + 2.6, 6.3, side * (d / 2 + 0.4), 0.6, 4.4, 0.3, "Wood", trim)
			end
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
function S.wall(len)
	local st = new("Perimeter wall", 2)
	local n = math.floor(len / 14)
	for i = 0, n - 1 do
		local x = -n * 7 + i * 14 + 7
		st.box("wall", x, 5, 0, 13.4, 10, 0.8, "Concrete", { 168, 166, 158 }).box("deco", x, 0.8, 0, 3, 1.6, 4, "Concrete", { 140, 138, 132 }).box("deco", x, 10.6, 0, 13.6, 0.3, 0.3, "Metal", { 92, 92, 94 }, 1)
	end
	return st
end

function S.hangar(open, tint)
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

function S.barracks(snow)
	local st = new("Barracks", 1)
	local w, d = 90, 28
	for f = 1, 2 do
		local y = (f - 1) * 10
		for side = -1, 1, 2 do
			for b = 1, 9 do
				local x = -w / 2 + (b - 0.5) * 10
				if f == 1 and side == 1 and b == 5 then
					st.box("deco", x, y + 9, side * 16, 11, 0.6, 5, "Concrete", { 150, 146, 138 }, f)
				else
					st.box("wall", x, y + 1.8, side * d / 2, 9.9, 3.6, 0.9, "Brick", { 164, 122, 96 }, f).box("wall", x - 3.6, y + 6.8, side * d / 2, 2.8, 6.4, 0.9, "Brick", { 164, 122, 96 }, f).box("wall", x + 1.4, y + 9.2, side * d / 2, 7.2, 1.6, 0.9, "Brick", { 164, 122, 96 }, f)
					st.box("glass", x + 1.4, y + 6, side * d / 2, 7, 4.8, 0.2, "Glass", GLASS, f)
				end
			end
			st.box("wall", side * w / 2, y + 5, 0, 0.9, 10, d, "Brick", { 150, 110, 88 }, f)
		end
		st.box("slab", 0, y + 9.7, 0, w, 0.6, d, "Concrete", { 150, 146, 138 }, f)
	end
	for side = -1, 1, 2 do
		st.box("roof", 0, 22.6, side * 8, w + 3, 0.6, 18.4, if snow then "Snow" else "CorrodedMetal", if snow then { 232, 238, 244 } else { 98, 116, 100 }, 2, { side * 19, 0, 0 })
	end
	return st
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
		if i < n and i % 2 == 0 then
			st.box("solid", 0, -y / 2 - 2, z + step / 2, 38, y, 9, "Concrete", { 126, 124, 118 }, i)
		end
	end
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
	for i = 1, nx do
		for j = 1, nz do
			local k = ((i * 7 + j * 13) % 5 - 2) * 2
			st.box("solid", -w / 2 + (i - 0.5) * w / nx, 0.05, -d / 2 + (j - 0.5) * d / nz, w / nx, 0.8, d / nz, mat or "Concrete", { c[1] + k, c[2] + k, c[3] + k })
		end
	end
	return st
end

function S.flag()
	local st = new("Flagpole", 9)
	return st.cyl("solid", 0, 20, 0, 0.4, 40, "Metal", { 206, 208, 208 }).cyl("solid", 0, 0.6, 0, 4, 1.2, "Concrete", { 150, 150, 146 })
end

return S
