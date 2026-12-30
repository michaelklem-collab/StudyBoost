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

-- ground plan of a structure: what a vehicle would bump into, as a rectangle in its own axes
local STREET = { ["Road sign"] = true, Checkpoint = true, Wreck = true, Bridge = true, ["Lamp post"] = true, Pylon = true }
local function plan(shape)
	if shape.plan == nil then
		local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
		for _, p in shape.parts do
			if (p.kind == "wall" or p.kind == "fuel" or p.kind == "solid" or shape.name == "Fence" or shape.name == "Czech hedgehog") and p.size.Y > 1.2 and p.cf.Y - p.size.Y / 2 < 9 then
				for a = -1, 1, 2 do
					for b = -1, 1, 2 do
						local q = p.cf * Vector3.new(p.size.X / 2 * a, 0, p.size.Z / 2 * b)
						x0, x1, z0, z1 = math.min(x0, q.X), math.max(x1, q.X), math.min(z0, q.Z), math.max(z1, q.Z)
					end
				end
			end
		end
		shape.plan = if x1 > x0 and not STREET[shape.name] then { x0 = x0, x1 = x1, z0 = z0, z1 = z1 } else false
	end
	return shape.plan
end

-- Roads were there first. Whatever a district put on a carriageway moves to the nearest free
-- plot beside it, and so does what stands inside a neighbour. What finds none is left out.
local function clearRoads(w, list, first)
	local boxes = {}
	for i = first, #list do
		local s = list[i]
		local p = plan(s.shape)
		local street = s.shape.street
		if p or street then
			local r = p or street
			local c = s.cf * Vector3.new((r.x0 + r.x1) / 2, 0, (r.z0 + r.z1) / 2)
			local ax = s.cf:VectorToWorldSpace(Vector3.new(1, 0, 0))
			table.insert(boxes, { s = s, fixed = not p or s.shape.name == "Jetty", x = c.X, z = c.Z, ux = ax.X, uz = ax.Z, hx = (r.x1 - r.x0) / 2, hz = (r.z1 - r.z0) / 2 })
		end
	end
	local function onRoad(b, x, z)
		for i = -3, 3 do
			for j = -2, 2 do
				local a, c = b.hx * i / 3, b.hz * j / 2
				local px, pz = x + b.ux * a - b.uz * c, z + b.uz * a + b.ux * c
				local o = w.overlay[floor(px / 4 + 0.5) * 65536 + floor(pz / 4 + 0.5)]
				if o and o[3] < 19 then
					return true
				end
			end
		end
		return false
	end
	-- separating axes, with a little room to walk between
	local function touching(b, x, z, o, room)
		local dx, dz = o.x - x, o.z - z
		local cos, sin = math.abs(b.ux * o.ux + b.uz * o.uz), math.abs(b.ux * o.uz - b.uz * o.ux)
		return math.abs(dx * b.ux + dz * b.uz) < b.hx + o.hx * cos + o.hz * sin + room
			and math.abs(dz * b.ux - dx * b.uz) < b.hz + o.hx * sin + o.hz * cos + room
			and math.abs(dx * o.ux + dz * o.uz) < o.hx + b.hx * cos + b.hz * sin + room
			and math.abs(dz * o.ux - dx * o.uz) < o.hz + b.hx * sin + b.hz * cos + room
	end
	local gone = {}
	for i, b in boxes do
		local bad = not b.fixed and onRoad(b, b.x, b.z)
		if not b.fixed and not bad then -- or into its neighbour
			for j = 1, i - 1 do
				local o = boxes[j]
				bad = bad or (not o.fixed and not gone[o.s] and math.abs(o.x - b.x) < 260 and math.abs(o.z - b.z) < 260 and touching(b, b.x, b.z, o, -1))
			end
		end
		if bad then
			local near = {}
			for _, o in boxes do
				if o ~= b and not gone[o.s] and math.abs(o.x - b.x) < 420 and math.abs(o.z - b.z) < 420 then
					table.insert(near, o)
				end
			end
			local size = math.max(b.hx, b.hz)
			local home = false
			for step = 1, 22 do
				for dir = 0, 15 do
					local x, z = b.x + math.sin(dir * math.pi / 8) * step * 8, b.z + math.cos(dir * math.pi / 8) * step * 8
					local ok = not onRoad(b, x, z)
					for k = -1, 1 do -- level ground only
						ok = ok and math.abs((w:height(x + b.ux * b.hx * k, z + b.uz * b.hx * k)) - b.s.cf.Y) < 2.5
					end
					for _, q in w.def.zones do -- the flag stands free
						ok = ok and (q.x - x) ^ 2 + (q.z - z) ^ 2 > (size + 22) ^ 2
					end
					if ok then
						for _, o in near do
							if touching(b, x, z, o, 3) then
								ok = false
								break
							end
						end
					end
					if ok then
						b.s.cf = CFrame.new(x - b.x, 0, z - b.z) * b.s.cf
						b.x, b.z, home = x, z, true
						break
					end
				end
				if home then
					break
				end
			end
			if not home then
				gone[b.s] = true
			end
		end
	end
	for i = #list, first, -1 do
		if gone[list[i]] then
			table.remove(list, i)
		end
	end
end

-- Fills what is still empty in the towns: pairs of terraces, back to back, with lanes between
-- them. The square round the flag, the roads and the places where people appear stay open.
local function crowd(w, out, house)
	local def = w.def
	local boxes = {}
	for _, s in out.structures do
		local f = s.shape.foot
		if f == nil then
			local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
			for _, p in s.shape.parts do
				if p.mat == "Asphalt" and s.shape.name == "Apron" or p.cf.Y - p.size.Y / 2 < 12 and p.cf.Y + p.size.Y / 2 > 0.8 then
					local h = p.size / 2
					local r, u, l = p.cf.RightVector, p.cf.UpVector, p.cf.LookVector
					local hx = math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(l.X) * h.Z
					local hz = math.abs(r.Z) * h.X + math.abs(u.Z) * h.Y + math.abs(l.Z) * h.Z
					x0, x1, z0, z1 = math.min(x0, p.cf.X - hx), math.max(x1, p.cf.X + hx), math.min(z0, p.cf.Z - hz), math.max(z1, p.cf.Z + hz)
				end
			end
			f = if x1 > x0 then { (x0 + x1) / 2, (z0 + z1) / 2, (x1 - x0) / 2, (z1 - z0) / 2 } else false
			s.shape.foot = f
		end
		if f then
			local c, r = s.cf * Vector3.new(f[1], 0, f[2]), s.cf.RightVector
			table.insert(boxes, { x = c.X, z = c.Z, ux = r.X, uz = r.Z, hx = f[3], hz = f[4] })
		end
	end
	local people = {}
	for _, side in out.spawns do
		for _, list in side do
			for _, cf in list do
				table.insert(people, cf.Position)
			end
		end
	end
	local HX, HZ = 9.7, 9
	local function town(X, Z, Y, ex, ez, open, most, seed)
		local near = {}
		for _, o in boxes do
			if math.abs(o.x - X) < ex + 140 and math.abs(o.z - Z) < ez + 140 then
				table.insert(near, o)
			end
		end
		local function free(x, z): boolean
			if (x - X) ^ 2 + (z - Z) ^ 2 < open ^ 2 then
				return false
			end
			for _, p in people do
				if math.abs(p.X - x) < 30 and math.abs(p.Z - z) < 30 then
					return false
				end
			end
			for _, o in near do -- separating axes, room to walk between
				local dx, dz = o.x - x, o.z - z
				local cos, sin = math.abs(o.ux), math.abs(o.uz)
				if math.abs(dx) < HX + o.hx * cos + o.hz * sin + 3 and math.abs(dz) < HZ + o.hx * sin + o.hz * cos + 3
					and math.abs(dx * o.ux + dz * o.uz) < o.hx + HX * cos + HZ * sin + 3 and math.abs(dz * o.ux - dx * o.uz) < o.hz + HX * sin + HZ * cos + 3 then
					return false
				end
			end
			for i = -1, 1 do
				for j = -1, 1 do
					local px, pz = x + i * HX, z + j * HZ
					local o = w.overlay[floor(px / 4 + 0.5) * 65536 + floor(pz / 4 + 0.5)]
					if o and o[3] < 24 or math.abs((w:height(px, pz)) - Y) > 1.6 then
						return false
					end
				end
			end
			return true
		end
		local plots = {}
		local lanes, n = floor(ez / 62), floor(ex / 20.2)
		for lane = -lanes, lanes do
			for back = -1, 1, 2 do
				for i = -n, n do
					if (i + n + lane) % 7 ~= 0 then -- every seventh plot is a way through
						table.insert(plots, { x = X + i * 20.2, z = Z + lane * 62 + back * 9.3, back = back, d = math.max(math.abs(i * 20.2), math.abs(lane * 62)) + i / 1000 + back / 10 })
					end
				end
			end
		end
		table.sort(plots, function(p, q) -- the middle of town first
			return p.d < q.d
		end)
		local new = {}
		for _, p in plots do
			if #new >= most then
				break
			end
			if free(p.x, p.z) then
				local k = floor(w.hash(floor(p.x), floor(p.z), seed) * 9973)
				table.insert(out.structures, { shape = house(k), cf = CFrame.new(p.x, Y, p.z) * CFrame.Angles(0, if p.back == 1 then 0 else math.pi, 0) })
				table.insert(new, { x = p.x, z = p.z, ux = 1, uz = 0, hx = HX, hz = HZ })
			end
		end
		table.move(new, 1, #new, #boxes + 1, boxes)
	end
	for i, z in def.zones do
		if z.kind ~= "runway" and z.kind ~= "bridge" then
			local e = z.size * (if z.kind == "city" then 0.62 else 0.88)
			town(z.x, z.z, z.y0, e, e, 74, if def.urban then 34 else 60, i)
		end
	end
	for i, h in w.hamlets do
		town(h.x, h.z, h.y, 104, 80, 34, 9, i + 50)
	end
end

function L.build(w)
	if w.voxel then
		return w:layout()
	end
	local out = { structures = {}, spawns = { Volk = { jet = {}, heli = {}, ground = {}, infantry = {}, boat = {}, deck = {}, bay = {} }, Sokol = { jet = {}, heli = {}, ground = {}, infantry = {}, boat = {}, deck = {}, bay = {} } }, zones = {} }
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

	-- a dwelling in the manner of the country
	local arid = def.biome == "desert"
	local function home(k)
		return if arid then shape("adobe", k % 12) else shape("cottage", k % 24, snow)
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
		local red = base.team == "Volk"
		local tint = if red then { 196, 46, 40 } else { 40, 96, 196 }
		local sp = out.spawns[base.team]
		local function spawnAt(kind, dx, dz, yaw)
			local x, z = at(dx, dz)
			table.insert(sp[kind], CFrame.new(x, Y + 0.5, z) * CFrame.Angles(0, rad(yaw + face), 0))
		end
		-- where one machine of each class stands ready for whoever walks up to it
		local function bay(class, dx, dz, yaw)
			local x, z = at(dx, dz)
			sp.bay[class] = CFrame.new(x, Y + 0.5, z) * CFrame.Angles(0, rad(yaw + face), 0)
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
		table.insert(sp.jet, 1, CFrame.new(X - 830, Y + 0.5, Z + 18) * CFrame.Angles(0, rad(-90), 0))
		table.insert(sp.jet, 2, CFrame.new(X - 700, Y + 0.5, Z + 18) * CFrame.Angles(0, rad(-90), 0))
		bay("jet", -400, -32, -90) -- on the edge of the runway, ready to roll
		place(shape("helipad"), -200, -165, 0)
		bay("heli", -200, -165, 0)
		for i = 0, 3 do
			place(shape("hangar", false, i, tint), -590 + i * 170, 400, 180)
		end
		place(shape("shelter"), 130, 392, 180)
		place(shape("tower"), 150, 230, 0)
		for i = 0, 3 do
			place(shape("helipad"), 270 + i * 100, 240, 0)
			spawnAt("heli", 270 + i * 100, 240, 0)
		end
		-- vehicle park right behind the main gate: ground crews are in the fight in seconds
		for s2 = -1, 1, 2 do
			place(shape("slab", 250, 150, { 116, 114, 108 }), s2 * 185, -345, 0)
			place(shape("shed", 5, tint), s2 * 190, -300, 0)
			if s2 == 1 then
				for i = 0, 4 do
					spawnAt("ground", 110 + i * 40, -372, 0)
				end
				for i = 0, 4 do
					spawnAt("ground", 110 + i * 40, -302, 0)
				end
			else
				for i, class in { "tank", "ifv", "apc", "car" } do
					bay(class, -70 - i * 40, -372, 0)
				end
			end
			for i = 0, 2 do
				place(shape("banner", tint), s2 * 34, -330 - i * 60, 0)
			end
			place(shape("floodlight"), s2 * 330, -280, 180)
			place(shape("sandbags", 9), s2 * 90, -545, 0)
			place(shape("hedgehog"), s2 * 140, -560, 20)
			place(shape("hedgehog"), s2 * 160, -548, 60)
		end
		place(shape("slab", 60, 420, nil, "Asphalt"), 0, -290, 0, 0.06) -- gate road
		place(shape("gate", tint, if red then "RED BASE" else "BLUE BASE"), 0, -505, 0)
		place(shape("headquarters", tint, if red then "RED TEAM HQ" else "BLUE TEAM HQ"), -480, -330, 180)
		place(shape("flag", tint), -420, -390, 0)
		place(shape("flag", tint), -540, -390, 0)
		place(shape("warehouse", 0), 760, 392, 90)
		place(shape("barracks", snow, tint), 480, -330, 180)
		place(shape("barracks", snow, tint), 480, -400, 180)
		place(shape("barracks", snow, tint), 640, 392, 90)
		for i = 0, 5 do -- soldiers step out in front of the parked vehicles, looking at them
			spawnAt("infantry", -125 - i * 22, -418, 180)
		end
		for i = 0, 2 do
			place(shape("fuelTank", 15, 20), 860 + i * 42, -260, 0)
		end
		place(shape("radar"), -860, 330, 0)
		place(shape("flag", tint), 210, 200, 0)
		for _, p in { { -960, 480 }, { 960, 480 }, { -960, -480 }, { 960, -480 } } do
			place(shape("guardTower"), p[1], p[2], 0)
		end
		for i = -6, 6 do
			place(shape("wall", 140, tint), i * 144, 505, 0)
			if math.abs(i) > 0 then
				place(shape("wall", 140, tint), i * 144 - math.sign(i) * 22, -505, 0)
			end
		end
		for i = -3, 3 do
			place(shape("wall", 140, tint), -1000, i * 144, 90)
			place(shape("wall", 140, tint), 1000, i * 144, 90)
		end
		for i = 0, 5 do
			place(shape("lamp"), -660 + i * 240, 188, 180)
		end
		place(shape("crates", 11), 590, 330, 15)
		place(shape("crates", 8), -120, 330, 70)
	end

	-- one of the smaller town buildings
	local function little(k)
		k = floor(k) % 6
		return if k == 0 then shape("diner", floor(R(0, 2.99))) elseif k == 1 then shape("shop", floor(R(0, 5.99)), snow) elseif k == 2 then shape("greenhouse") elseif k == 3 then shape("hut", floor(R(0, 3.99)), snow) else home(floor(R(0, 23.99)))
	end

	-- objective areas -----------------------------------------------------------
	local settled = #out.structures + 1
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
				place(shape("church"), 78, -112, 0)
			else
				place(shape("warehouse", 1), 90, -125, 0)
			end
			place(shape("sandbags", 7), -40, 0, 90)
			place(shape("sandbags", 7), 40, 0, -90)
			place(shape("clockTower", arid), -78, -112, 0)
			place(shape("diner", floor(R(0, 2.99))), 168, 110, -90)
			place(shape("greenhouse"), -168, 110, 90)
			place(shape("fireStation", snow), 0, -128, 0)
			-- shops at the crossing, a second row of homes with sheds behind
			for i = -1, 1, 2 do
				place(shape("shop", floor(R(0, 5.99)), snow), i * 112, -118 - i * 14, 0)
			end
			for i = -3, 3 do
				local dx = i * 46
				if math.abs(dx) < size * 0.6 then
					if i ~= 0 then
						place(home(floor(R(0, 23.99))), dx + R(-3, 3), 116 + R(-3, 3), 180)
					end
					if R() > 0.4 then
						place(shape("hut", floor(R(0, 3.99)), snow), dx + 23, 206, 180)
					end
					if R() > 0.3 then
						place(home(floor(R(0, 23.99))), dx, -206 + R(-4, 4), 0)
					end
				end
			end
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
						if gx == 0 and gz == 2 then
							place(shape("hospital", snow), cx, cz, 180)
						elseif gx == 2 and gz == 0 then
							place(shape("fireStation", snow), cx, cz, -90)
						elseif gx == -2 and gz == 0 then
							place(shape("school", snow), cx, cz, 90)
						elseif R() > 0.5 then
							place(shape("office", 3 + floor(R(0, 4.99)), floor(R(0, 3.99))), cx, cz, if R() > 0.5 then 90 else 0)
						else
							place(shape("block", 3 + floor(R(0, 1.99)), if R() > 0.6 then 9 else 5, floor(R(0, 4.99))), cx, cz + R(-20, 20), if R() > 0.5 then 90 else 0)
						end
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
			place(shape("monument"), -36, 0, 0)
		elseif kind == "factory" or kind == "powerplant" then
			place(shape("slab", 300, 260, { 118, 116, 110 }), 0, 0, 0)
			place(shape("factory"), -10, -80, 0)
			place(shape("warehouse", 1), -90, 78, 180)
			place(shape("warehouse", 2), 90, 78, 180)
			for i = 0, 5 do
				place(shape("container", i), 40 + (i % 3) * 11, 10 + floor(i / 3) * 24, R(-6, 6))
			end
			for i = 0, 3 do -- offices and stores along the yard
				place(shape("hut", i, snow), -128 + i * 24, 26, 180)
			end
			place(shape("block", 3, 5, 2), 190, 0, 90)
			place(shape("waterTower"), 128, 40, 0)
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
			for i = 0, 3 do
				place(shape("hut", i, snow), -size * 0.42, -30 + i * 20, 90)
			end
		elseif kind == "radar" then
			place(shape("radar"), 0, -50, 0)
			place(shape("dome", 22), 62, 10, 0)
			place(shape("dome", 16), -62, 20, 0)
			place(shape("sandbags", 9), 0, 40, 180)
			place(shape("guardTower"), -90, -70, 0)
			place(shape("barracks", snow), 0, 96, 180)
			place(shape("hut", 0, snow), 74, 62, -90)
			place(shape("hut", 2, snow), -74, 62, 90)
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
			place(shape("barracks", snow), -10, 172, 180)
			place(shape("hut", 1, snow), 96, 100, -90)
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
			place(shape("hut", 0, snow), -104, 10, 90)
			place(shape("hut", 2, snow), 112, -70, -90)
			if kind == "testsite" then
				place(shape("guardTower"), -120, 110, 0)
				place(shape("warehouse", 1), 0, -140, 0)
			end
		elseif kind == "tower" then
			place(shape("tower"), 0, -40, 0)
			place(shape("barracks", snow), 80, -40, 0)
			place(shape("warehouse", 2), -90, -40, 0)
			place(shape("hut", 1, snow), 0, -84, 0)
			place(shape("hut", 3, snow), 24, -84, 0)
		elseif kind == "runway" then
			put(shape("runway", 2600, 140), X, Z, 0, Y)
			put(shape("slab", 2400, 60, nil, "Asphalt"), X, Z + 170, 0, Y)
			for _, x in { -1100, -400, 400, 1100 } do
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
			place(shape("block", 3, 5, 1), -110, 170, 90)
			place(shape("shop", 1, snow), -40, 176, 180)
			for i = 0, 2 do
				place(shape("hut", i, snow), -60 + i * 24, -176, 0)
			end
			put(shape("ship", 260), X + 330, Z - 20, 0, def.sea)
			put(shape("slab", 260, 40, { 116, 112, 104 }), X + 230, Z + 170, 0, Y)
		elseif kind == "lighthouse" then
			place(shape("lighthouse"), 40, -30, 0)
			place(shape("house", 1, snow), -50, 20, 20)
			place(shape("bunker"), 20, 70, 180)
			place(shape("sandbags", 9), -20, -70, 0)
		end
		if kind ~= "village" and kind ~= "city" and kind ~= "bridge" and kind ~= "runway" and kind ~= "harbour" then
			-- people live round it: a loose ring of houses, shops and gardens on the edge
			local r = size * 0.92 - 24
			for k = 0, 11 do
				local a = rad(k * 30 + 15)
				if R() > 0.15 then
					place(little(R(0, 6)), math.sin(a) * r, math.cos(a) * r * 0.96, k * 30 + 195)
				end
			end
		end
		table.insert(out.zones, { id = z.id, name = z.name, cf = CFrame.new(X, flagY, Z), radius = math.clamp(size * 0.42, 90, 170), size = size })
	end

	-- wayside plots
	for _, st in w.sites do
		local function place(sh, dx, dz, yaw)
			local a = rad(st.yaw)
			put(sh, st.x + dx * math.cos(a) + dz * math.sin(a), st.z - dx * math.sin(a) + dz * math.cos(a), st.yaw + (yaw or 0), st.y)
		end
		if st.kind == "farm" then
			place(shape("house", floor(R(0, 4.99)), snow), -26, 22, 0)
			place(shape("barn", floor(R(0, 2.99)), snow), 26, -6, 0)
			place(shape("grainSilo"), -24, -36, 90)
			place(shape("hay", 5), -34, -14, 20)
			place(shape("fence", 45, snow), -26, 48, 0)
		elseif st.kind == "fuel" then
			place(shape("gasStation", snow), 0, 22, 0)
			place(shape("wreck", 3), 40, 30, 70)
		elseif st.kind == "camp" then
			place(shape("camp", snow), 0, 0, R(-20, 20))
			place(shape("sandbags", 9), 0, 34, 180)
			place(shape("crates", 8), -30, -14, 40)
		else
			place(shape("mast"), 0, -10, 0)
			place(shape("waterTower"), -36, -20, 0)
			place(shape("sandbags", 7), 16, 34, 180)
		end
	end
	-- streets
	for i, q in w.lots do
		local k = floor(q.k * 9973)
		if def.urban then
			local wide = q.row == 2 and k % 5 < 2
			for j, o in w.lots do -- a tower needs more elbow room than a town house
				wide = wide and (i == j or (o.x - q.x) ^ 2 + (o.z - q.z) ^ 2 > 82 ^ 2)
			end
			if wide then
				put(shape("office", 3 + k % 4, k // 5 % 4), q.x, q.z, q.yaw, q.y)
			elseif q.row == 1 and k % 6 == 0 then
				put(if k % 12 == 0 then shape("diner", k // 12) else shape("shop", k // 6 % 6, snow), q.x, q.z, q.yaw, q.y)
			else
				put(shape("townhouse", 3 + floor(q.k * 2.99), k % 6), q.x, q.z, q.yaw, q.y)
			end
		elseif k % 11 == 0 then
			put(if k % 22 == 0 then shape("greenhouse") else shape("diner", k // 11), q.x, q.z, q.yaw, q.y)
		elseif q.row == 2 and k % 3 == 0 then
			put(shape("hut", k // 3 % 4, snow), q.x, q.z, q.yaw, q.y)
		elseif q.row == 1 and k % 7 == 0 then
			put(shape("shop", k // 7 % 6, snow), q.x, q.z, q.yaw, q.y)
		else
			put(home(k), q.x, q.z, q.yaw, q.y)
		end
	end
	for _, q in w.rows do
		local k = floor(q.k * 9973)
		put(shape("rowhouse", if def.urban then 3 + k % 2 else 2 + k % 5 // 3, k % 40, arid, snow), q.x, q.z, q.yaw, q.y)
	end
	-- settlements off the beaten track: a small industrial park or a hamlet round a green
	for i, q in w.hamlets do
		local function place(sh, dx, dz, yaw)
			put(sh, q.x + dx, q.z + dz, yaw, q.y)
		end
		if i % 2 == 1 then -- every second one has a landmark
			local mark = (i // 2 + def.seed) % 5
			if mark == 0 then
				place(shape("castle", arid), 0, 0, 0)
				for k = -1, 1, 2 do
					place(home(floor(R(0, 23.99))), k * 92, 56, k * -90)
					place(home(floor(R(0, 23.99))), k * 92, -50, k * -90)
				end
			elseif mark == 1 then
				place(shape("school", snow), -30, -62, 0)
				place(shape("stadium"), 46, 38, 0)
				place(shape("playground"), -50, 8, 0)
				place(shape("greenhouse"), -58, 62, 180)
				place(little(R(0, 6)), 72, -66, 0)
			elseif mark == 2 then
				place(shape("market"), 0, 4, 0)
				place(shape("clockTower", arid), 0, -60, 0)
				place(shape("fireStation", snow), -68, -58, 0)
				place(shape("diner", i), 58, -62, 0)
				for k = -2, 2 do
					place(home(floor(R(0, 23.99))), k * 42, 66, 180)
				end
			elseif mark == 3 then
				place(shape("hospital", snow), 0, -54, 0)
				place(shape("diner", i), -72, -58, 0)
				place(shape("greenhouse"), 74, -58, 0)
				place(shape("playground"), 0, 8, 0)
				for k = -2, 2 do
					place(little(k + 7), k * 42, 64, 180)
				end
			else
				place(shape("stadium"), 0, 20, 0)
				place(shape("shop", i, snow), -78, -60, 0)
				place(shape("diner", i), 78, -60, 0)
				place(shape("clockTower", arid), 86, 40, 0)
				place(home(floor(R(0, 23.99))), -86, 50, 90)
			end
		elseif def.urban or i % 4 == 0 then
			if def.urban then
				place(shape("office", 4 + i % 4, i % 4), -62, -40, 0)
				place(shape("office", 3 + i % 3, (i + 1) % 4), 62, -40, 0)
				place(shape("shop", i, snow), 0, -52, 0)
			else
				place(shape("warehouse", i % 3), -56, -46, 0)
				place(shape("warehouse", (i + 1) % 3), 56, -46, 0)
				place(shape("waterTower"), 0, -60, 0)
			end
			for j = -2, 2 do
				place(if j % 2 == 0 then home(i * 5 + j + 2) else shape("hut", j + 2, snow), j * 42, 56, 180)
			end
			place(shape("crates", 8), 20, 12, 30)
		else
			for j = -2, 2 do
				if j ~= 0 then
					place(home(floor(R(0, 23.99))), j * 42 + R(-3, 3), -54 + R(-4, 4), 0)
				end
				if R() > 0.2 then
					place(home(floor(R(0, 23.99))), j * 42 + R(-3, 3), 54 + R(-4, 4), 180)
				end
			end
			if i % 4 == 1 then
				place(if snow or arid then shape("waterTower") else shape("windmill"), 0, -58, 0)
			elseif i % 4 == 2 then
				place(shape("shop", i, snow), 0, -56, 0)
			else
				place(shape("barn", i % 3, snow), 0, -50, 0)
			end
			place(if arid then shape("sandbags", 9) else shape("hay", 4), -30, 4, 0)
			place(shape("wreck", 1 + i % 3), 34, 2, 40)
		end
	end
	if def.urban then
		for ri, r in w.roads do
			for i = 6, #r - 6, 14 do
				local p, q = r[i], r[i + 1]
				local dx, dz = q[1] - p[1], q[2] - p[2]
				local m = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
				local s = if (i // 14) % 2 == 0 then 1 else -1
				local x, z = p[1] - dz / m * 23 * s, p[2] + dx / m * 23 * s
				local free = true
				for _, b in def.bases do
					free = free and not (math.abs(b.x - x) < 1040 and math.abs(b.z - z) < 540)
				end
				for _, zn in def.zones do
					free = free and not (math.abs(zn.x - x) < zn.size * 0.6 and math.abs(zn.z - z) < zn.size * 0.6)
				end
				if free then
					put(shape("lamp"), x, z, math.deg(math.atan2(p[1] - x, p[2] - z)))
				end
			end
		end
	end
	-- harbours
	for team, dock in w.docks or {} do
		for _, b in dock.berths do
			table.insert(out.spawns[team].boat, CFrame.new(b[1], w.sea, b[2]) * CFrame.Angles(0, rad(b[3]), 0))
		end
		local m, k = dock.moor, dock.deck -- one lies at the end of a jetty, where you can step aboard
		out.spawns[team].bay.boat = CFrame.new(m[1], w.sea, m[2]) * CFrame.Angles(0, rad(m[3]), 0)
		table.insert(out.spawns[team].deck, CFrame.lookAt(Vector3.new(k[1], w.sea + 3.6, k[2]), Vector3.new(m[1], w.sea + 3.6, m[2])))
		for _, j in dock.jetties do
			put(shape("jetty", 92, if team == "Volk" then { 196, 46, 40 } else { 40, 96, 196 }), j[1], j[2], j[3], w.sea)
		end
	end
	-- the road network: town signs, checkpoints, wrecks of earlier fighting, pylons
	local named = {}
	local function clearOf(x, z, m)
		for _, b in def.bases do
			if math.abs(b.x - x) < 1040 and math.abs(b.z - z) < 640 then
				return false
			end
		end
		for _, q in def.zones do
			if math.abs(q.x - x) < q.size * 0.92 + m and math.abs(q.z - z) < q.size * 0.92 + m then
				return false
			end
		end
		return true
	end
	for ri, r in w.roads do
		for i = 8, #r - 8 do
			local p, q = r[i], r[i + 1]
			local dx, dz = q[1] - p[1], q[2] - p[2]
			local m = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
			local nx, nz = -dz / m, dx / m
			local heading = math.deg(math.atan2(dx, dz))
			local out2 = clearOf(p[1], p[2], 0)
			if out2 then
				for _, zn in def.zones do -- a sign where the road reaches each sector
					local reach = zn.size * 0.92 + 40
					if not named[zn.id .. ri] and math.abs(zn.x - p[1]) < reach and math.abs(zn.z - p[2]) < reach then
						named[zn.id .. ri] = true
						local toward = (zn.x - p[1]) * dx + (zn.z - p[2]) * dz > 0
						local side = if toward then 24 else -24
						put(shape("sign", string.upper(zn.name)), p[1] + nx * side, p[2] + nz * side, heading + (if toward then 180 else 0), p[3])
					end
				end
				if i % 23 == 11 and R() < 0.75 then
					local side = if R() < 0.5 then -1 else 1
					local off = R(19, 30) * side
					put(shape("wreck", 1 + floor(R(0, 2.99))), p[1] + nx * off, p[2] + nz * off, heading + R(-60, 60), nil, -0.4)
				end
				if i % 61 == 34 then
					put(shape("checkpoint", snow), p[1], p[2], heading, p[3])
				end
			end
		end
	end
	-- pylons follow the roads
	for ri, r in w.roads do
		for i = 14, #r - 12, 20 do
			local p, q = r[i], r[i + 1]
			local dx, dz = q[1] - p[1], q[2] - p[2]
			local m = math.sqrt(dx * dx + dz * dz)
			local nx, nz = -dz / m, dx / m
			if ri % 2 == 1 and not def.urban then
				local x, z = p[1] + nx * 56, p[2] + nz * 56
				local h, pad = w:height(x, z)
				local free = h > w.sea + 6 and pad < 0.5
				for _, o in w.lots do
					free = free and (o.x - x) ^ 2 + (o.z - z) ^ 2 > 34 ^ 2
				end
				if free then
					put(shape("pylon"), x, z, math.deg(math.atan2(dx, dz)))
				end
			end
		end
	end
	clearRoads(w, out.structures, settled)
	crowd(w, out, function(k)
		return shape("rowhouse", if def.urban then 3 + k % 2 else 2 + k % 5 // 3, k % 40, arid, snow)
	end)
	return out
end

return L
