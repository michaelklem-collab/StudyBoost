--!nonstrict
-- Places structures and spawn points on a World. Pure data: the server turns it into parts.
local Structures = require(script.Parent.Structures)
local L = {}
local rad, floor = math.rad, math.floor

local function rng(seed)
	local s = seed * 7919 + 13
	return function(a, b)
		s = (s * 48271) % 2147483647
		local f = s / 2147483647
		return if a then a + (b - a) * f else f
	end
end

function L.build(w)
	local out = { structures = {}, spawns = { Volk = { jet = {}, heli = {}, ground = {}, infantry = {} }, Sokol = { jet = {}, heli = {}, ground = {}, infantry = {} } }, zones = {} }
	local def = w.def
	local snow = def.biome == "snow"
	local R = rng(def.seed)
	local cache = {}
	local function shape(name, ...)
		local key = name
		for i = 1, select("#", ...) do
			local v = select(i, ...)
			key ..= "|" .. (if type(v) == "table" then table.concat(v, ",") else tostring(v))
		end
		cache[key] = cache[key] or Structures[name](...)
		return cache[key]
	end
	local function put(st, x, z, yaw, y, lift)
		local gy = y or (w:height(x, z))
		table.insert(out.structures, { shape = st, cf = CFrame.new(x, gy + (lift or 0), z) * CFrame.Angles(0, rad(yaw or 0), 0) })
	end

	-- home bases ------------------------------------------------------------
	for _, base in def.bases do
		local s = base.dir -- +1 faces -Z (Volk), -1 faces +Z
		local X, Z, Y = base.x, base.z, base.y
		local face = if s == 1 then 0 else 180
		local function at(dx, dz)
			return X + dx * s, Z + dz * s
		end
		local function place(st, dx, dz, yaw, lift)
			local x, z = at(dx, dz)
			put(st, x, z, (yaw or 0) + face, Y, lift)
		end
		local sp = out.spawns[base.team]
		local function spawnAt(kind, dx, dz, yaw)
			local x, z = at(dx, dz)
			table.insert(sp[kind], CFrame.new(x, Y + 0.5, z) * CFrame.Angles(0, rad(yaw + face), 0))
		end
		place(shape("runway", 1800, 110), 0, 0, 0)
		place(shape("slab", 1500, 60, nil, "Asphalt"), 0, 150, 0) -- taxiway
		for _, x in { -700, 0, 700 } do
			place(shape("slab", 60, 70, nil, "Asphalt"), x, 87, 0)
		end
		place(shape("slab", 760, 170), -330, 262, 0) -- fighter apron
		for i = 0, 5 do
			spawnAt("jet", -640 + i * 122, 262, 0)
		end
		-- runway-threshold spawns face along the strip
		table.insert(sp.jet, 1, CFrame.new(X - 830, Y + 0.5, Z - 18) * CFrame.Angles(0, rad(-90), 0))
		table.insert(sp.jet, 2, CFrame.new(X - 700, Y + 0.5, Z + 18) * CFrame.Angles(0, rad(-90), 0))
		for i = 0, 3 do
			place(shape("hangar", false, i), -590 + i * 170, 400, 180)
		end
		place(shape("shelter"), 130, 392, 180)
		place(shape("tower"), 150, 230, 0)
		for i = 0, 3 do
			place(shape("helipad"), 270 + i * 100, 240, 0)
			spawnAt("heli", 270 + i * 100, 240, 0)
		end
		place(shape("slab", 420, 150, { 116, 114, 108 }), 470, 400, 0) -- motor pool
		for i = 0, 7 do
			spawnAt("ground", 300 + (i % 4) * 110, 362 + floor(i / 4) * 66, 0)
		end
		place(shape("warehouse", 0), 760, 392, 90)
		place(shape("barracks", snow), 820, 250, 90)
		place(shape("barracks", snow), 900, 250, 90)
		for i = 0, 5 do
			spawnAt("infantry", 700 + i * 9, 300, 0)
		end
		for i = 0, 2 do
			place(shape("fuelTank", 15, 20), 860 + i * 42, -260, 0)
		end
		place(shape("radar"), -860, 330, 0)
		place(shape("flag"), 640, 300, 0)
		for _, p in { { -960, 480 }, { 960, 480 }, { -960, -480 }, { 960, -480 } } do
			place(shape("guardTower"), p[1], p[2], 0)
		end
		for i = -6, 6 do
			place(shape("wall", 140), i * 144, 505, 0)
			if math.abs(i) > 0 then
				place(shape("wall", 140), i * 144, -505, 0)
			end
		end
		for i = -3, 3 do
			place(shape("wall", 140), -1000, i * 144, 90)
			place(shape("wall", 140), 1000, i * 144, 90)
		end
		for i = 0, 5 do
			place(shape("lamp"), -660 + i * 240, 188, 180)
		end
		place(shape("crates", 11), 590, 330, 15)
		place(shape("crates", 8), -120, 330, 70)
	end

	-- objective areas -----------------------------------------------------------
	for _, z in def.zones do
		local X, Z, Y = z.x, z.z, z.y0
		local size = z.size
		local kind = z.kind
		local function place(st, dx, dz, yaw, lift)
			put(st, X + dx, Z + dz, yaw, Y, lift)
		end
		local flagY = Y
		if kind == "village" then
			-- houses along two lanes with gardens
			local n = floor(size / 58)
			for lane = -1, 1, 2 do
				for i = -n, n do
					if i ~= 0 and R() > 0.12 then
						local dx, dz = i * 52 + R(-6, 6), lane * R(52, 66)
						place(shape("house", floor(R(0, 14.99)), snow), dx, dz, if lane == 1 then 180 + R(-7, 7) else R(-7, 7))
						if R() > 0.35 then
							place(shape("fence", 45, snow), dx, dz - lane * 24, 0)
						end
						if R() > 0.55 and size > 280 then
							place(shape("house", floor(R(0, 14.99)), snow), dx + R(-9, 9), lane * R(150, 175), R(0, 360))
						end
					end
				end
			end
			if def.biome ~= "desert" then
				place(shape("church"), 0, -120, 0)
			else
				place(shape("warehouse", 1), 0, -120, 0)
			end
			place(shape("sandbags", 7), -40, 0, 90)
			place(shape("sandbags", 7), 40, 0, -90)
		elseif kind == "city" then
			-- blocks on a street grid; middle cross street kept clear for armour
			local step = 170
			for gx = -1, 1 do
				for gz = -1, 1 do
					if not (gx == 0 and gz == 0) then
						local fl = if R() > 0.72 then 9 else 5
						local cx, cz = gx * step, gz * step
						local dmg = R() > 0.68
						if R() > 0.45 then
							place(shape("apartment", 9, fl, floor(R(0, 4.99)), dmg), cx, cz - 38, 0)
							place(shape("apartment", 9, 5, floor(R(0, 4.99)), false), cx, cz + 38, 180)
						else
							place(shape("apartment", 9, fl, floor(R(0, 4.99)), dmg), cx - 38, cz, 90)
							place(shape("apartment", 9, 5, floor(R(0, 4.99)), false), cx + 38, cz, -90)
						end
					end
				end
			end
			for gx = -2, 2 do -- outskirts
				for gz = -2, 2 do
					if math.max(math.abs(gx), math.abs(gz)) == 2 and R() > 0.12 then
						local cx, cz = gx * step, gz * step
						place(shape("block", 3 + floor(R(0, 1.99)), if R() > 0.6 then 9 else 5, floor(R(0, 4.99))), cx, cz + R(-20, 20), if R() > 0.5 then 90 else 0)
						if R() > 0.6 then
							place(shape("lamp"), cx + 60, cz + 60, 45)
						end
					end
				end
			end
			for i = -2, 2 do
				place(shape("slab", 26, step, { 66, 67, 70 }, "Asphalt"), -step / 2, i * step * 0.8, 0, 0.1)
				place(shape("slab", 26, step, { 66, 67, 70 }, "Asphalt"), step / 2, i * step * 0.8, 0, 0.1)
				place(shape("slab", step, 26, { 66, 67, 70 }, "Asphalt"), i * step * 0.8, -step / 2, 0, 0.14)
				place(shape("slab", step, 26, { 66, 67, 70 }, "Asphalt"), i * step * 0.8, step / 2, 0, 0.14)
				place(shape("lamp"), -step / 2 - 15, i * step * 0.8 + 30, 90)
				place(shape("lamp"), step / 2 + 15, i * step * 0.8 - 30, -90)
			end
			place(shape("slab", 110, 110, { 140, 138, 132 }, "Cobblestone"), 0, 0, 0, 0.1)
			place(shape("sandbags", 9), 0, -34, 0)
			place(shape("sandbags", 9), 0, 34, 180)
			for i = 0, 5 do
				place(shape("hedgehog"), -60 + i * 24, 82, i * 37)
			end
		elseif kind == "factory" or kind == "powerplant" then
			place(shape("slab", 300, 260, { 118, 116, 110 }), 0, 0, 0)
			place(shape("factory"), -10, -80, 0)
			place(shape("warehouse", 1), -90, 78, 180)
			place(shape("warehouse", 2), 90, 78, 180)
			for i = 0, 5 do
				place(shape("container", i), 40 + (i % 3) * 11, 10 + floor(i / 3) * 24, R(-6, 6))
			end
			if kind == "powerplant" then
				place(shape("coolingTower"), -180, -110, 0)
				place(shape("coolingTower"), -180, 20, 0)
			end
		elseif kind == "garrison" or kind == "hangars" then
			place(shape("slab", size, size * 0.7, { 120, 118, 112 }), 0, 0, 0)
			for i = -1, 1 do
				if kind == "hangars" then
					place(shape("hangar", true, i + 1), i * 110, -90, 0)
				else
					place(shape("barracks", snow), i * 110, -90, 0)
					place(shape("barracks", snow), i * 110, 100, 180)
				end
			end
			place(shape("guardTower"), -size * 0.45, size * 0.3, 0)
			place(shape("guardTower"), size * 0.45, -size * 0.3, 0)
			place(shape("bunker"), 0, 40, 0)
			place(shape("crates", 11), 40, 0, 30)
		elseif kind == "radar" then
			place(shape("radar"), 0, -50, 0)
			place(shape("dome", 22), 62, 10, 0)
			place(shape("dome", 16), -62, 20, 0)
			place(shape("sandbags", 9), 0, 40, 180)
			place(shape("guardTower"), -90, -70, 0)
		elseif kind == "silo" then
			for i = 0, 3 do
				place(shape("silo"), -70 + (i % 2) * 140, -70 + floor(i / 2) * 140, i * 90)
			end
			place(shape("bunker"), 0, -30, 0)
			place(shape("bunker"), 0, 60, 180)
			for i = -1, 1 do
				place(shape("wall", 140), i * 144, size * 0.7, 0)
				place(shape("wall", 140), i * 144, -size * 0.7, 0)
			end
		elseif kind == "depot" then
			for i = 0, 5 do
				place(shape("fuelTank", 17, 24), -60 + (i % 3) * 60, -60 + floor(i / 3) * 52, 0)
			end
			place(shape("warehouse", 0), 0, 90, 180)
			place(shape("sandbags", 7), -50, 30, 120)
			place(shape("guardTower"), 110, 60, 0)
		elseif kind == "bridge" then
			local len = z.gap * 2 + 60
			put(shape("bridge", len, 60), X, Z, 0, Y, -1.4)
			for s = -1, 1, 2 do
				place(shape("bunker"), 60, s * (z.gap + 80), if s == 1 then 180 else 0)
				place(shape("sandbags", 9), -34, s * (z.gap + 60), if s == 1 then 0 else 180)
				place(shape("hedgehog"), -60, s * (z.gap + 90), 20)
			end
			flagY = Y
		elseif kind == "outpost" or kind == "testsite" then
			place(shape("bunker"), -50, -50, 30)
			place(shape("bunker"), 60, -30, -40)
			place(shape("bunker"), 0, 70, 180)
			place(shape("guardTower"), 90, 60, 0)
			for i = 0, 3 do
				place(shape("sandbags", 9), math.sin(i * 1.57) * 80, math.cos(i * 1.57) * 80, i * 90 + 180)
			end
			for i = 0, 7 do
				place(shape("hedgehog"), R(-120, 120), R(-120, 120), R(0, 360))
			end
			if kind == "testsite" then
				place(shape("guardTower"), -120, 110, 0)
				place(shape("warehouse", 1), 0, -140, 0)
			end
		elseif kind == "tower" then
			place(shape("tower"), 0, -40, 0)
			place(shape("barracks", snow), 80, -40, 0)
			place(shape("warehouse", 2), -90, -40, 0)
		elseif kind == "runway" then
			put(shape("runway", 3400, 140), X, Z, 0, Y)
			put(shape("slab", 3000, 60, nil, "Asphalt"), X, Z + 170, 0, Y)
			for _, x in { -1300, -500, 500, 1300 } do
				put(shape("slab", 60, 80, nil, "Asphalt"), X + x, Z + 104, 0, Y)
			end
		elseif kind == "apron" then
			place(shape("slab", 460, 260), 0, 0, 0)
			for i = -1, 1 do
				place(shape("shelter"), i * 100, 110, 180)
			end
			place(shape("fuelTank", 15, 20), 180, -60, 0)
		elseif kind == "harbour" then
			place(shape("slab", 340, 420, { 124, 122, 116 }), 0, 0, 0)
			place(shape("crane"), 130, -90, 90)
			place(shape("crane"), 130, 60, 90)
			place(shape("warehouse", 0), -110, -110, 90)
			place(shape("warehouse", 1), -110, 60, 90)
			for i = 0, 17 do
				place(shape("container", i % 5), -30 + (i % 6) * 11, 20 + floor(i / 6) * 25, 0)
			end
			put(shape("ship", 260), X + 330, Z - 20, 0, def.sea)
			put(shape("slab", 260, 40, { 116, 112, 104 }), X + 230, Z + 170, 0, Y)
		elseif kind == "lighthouse" then
			place(shape("lighthouse"), 40, -30, 0)
			place(shape("house", 1, snow), -50, 20, 20)
			place(shape("bunker"), 20, 70, 180)
			place(shape("sandbags", 9), -20, -70, 0)
		end
		table.insert(out.zones, { id = z.id, name = z.name, cf = CFrame.new(X, flagY, Z), radius = math.clamp(size * 0.42, 90, 170), size = size })
	end

	-- pylons and lamps follow the roads
	for ri, r in w.roads do
		for i = 14, #r - 12, 20 do
			local p, q = r[i], r[i + 1]
			local dx, dz = q[1] - p[1], q[2] - p[2]
			local m = math.sqrt(dx * dx + dz * dz)
			local nx, nz = -dz / m, dx / m
			if ri % 2 == 1 then
				local x, z = p[1] + nx * 56, p[2] + nz * 56
				local h, pad = w:height(x, z)
				if h > w.sea + 6 and pad < 0.5 then
					put(shape("pylon"), x, z, math.deg(math.atan2(dx, dz)))
				end
			end
		end
	end
	return out
end

return L
