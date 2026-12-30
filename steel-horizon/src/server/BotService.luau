--!nonstrict
--!native
-- AI crews. They fly and drive the same physics as players: the brain only moves the
-- controls. Ground crews route over a cost grid, pilots use the mouse-aim instructor.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Defs = require(Shared.Defs.Vehicles)
local WDefs = require(Shared.Defs.Weapons)
local Sim = require(Shared.Physics.VehicleSim)
local Ram = require(Shared.Physics.Ram)
local Flight = require(Shared.Physics.FlightModel)
local Vehicles = require(script.Parent.VehicleService)
local Weapons = require(script.Parent.WeaponService)
local Damage = require(script.Parent.Damage)
local Match = require(script.Parent.MatchService)
local Weather = require(script.Parent.WeatherService)
local Squad = require(script.Parent.Squad)
local Siege = require(script.Parent.Siege)
local B = {}
local clamp, abs, floor, min, max = math.clamp, math.abs, math.floor, math.min, math.max

local NAMES = { "Berkut", "Granit", "Sever", "Yastreb", "Vympel", "Topaz", "Ural", "Baikal", "Kedr", "Amur", "Zarya", "Grom", "Sapsan", "Iskra", "Onega", "Tundra", "Kobalt", "Rubin", "Vektor", "Orion", "Kamen", "Burya", "Altai", "Lazur" }
local MIX = { jet = 3, heli = 2, tank = 4, ifv = 3, apc = 2, boat = 2, car = 0, infantry = 0 } -- infantry comes from Squad
local ON_FOOT = 0.45 -- share of a side's bots who are soldiers
local bots = {} -- [rec] = brain
local waiting = { Volk = 0, Sokol = 0 }
local world, grid
local nameAt = 0

-- navigation grid -------------------------------------------------------------------
local CELL = 32
local N = Config.MAP_HALF * 2 / CELL
local HALF = CELL * N / 2
local function cellOf(x, z)
	return clamp(floor((x + HALF) / CELL), 0, N - 1), clamp(floor((z + HALF) / CELL), 0, N - 1)
end

function B.buildGrid(w, layout)
	local g = buffer.create(N * N) -- 0 = impassable, else cost
	local t0 = os.clock()
	local h = table.create((N + 1) * (N + 1))
	for i = 0, N do
		for j = 0, N do
			h[i * (N + 1) + j + 1] = w:height(i * CELL - HALF, j * CELL - HALF)
		end
		if os.clock() - t0 > 0.012 then
			task.wait()
			t0 = os.clock()
		end
	end
	for i = 0, N - 1 do
		for j = 0, N - 1 do
			local a, b = h[i * (N + 1) + j + 1], h[(i + 1) * (N + 1) + j + 1]
			local c, d = h[i * (N + 1) + j + 2], h[(i + 1) * (N + 1) + j + 2]
			local lo, hi = min(a, b, c, d), max(a, b, c, d)
			local slope = (hi - lo) / CELL
			local cost = 0
			if lo > w.sea + 1 and slope < 0.62 and i > 1 and j > 1 and i < N - 2 and j < N - 2 then
				cost = 4 + floor(slope * 30)
				local _, road = w:cut((i + 0.5) * CELL - HALF, (j + 0.5) * CELL - HALF, 0)
				if road > 0.6 then
					cost = 3
				end
			end
			buffer.writeu8(g, i * N + j, cost)
		end
	end
	for _, s in layout.structures do
		for _, p in s.shape.parts do
			if p.kind ~= "glass" and p.floor == 1 then
				local cf = s.cf * p.cf
				local r, u, l = cf.RightVector * p.size.X / 2, cf.UpVector * p.size.Y / 2, cf.LookVector * p.size.Z / 2
				local ey = abs(r.Y) + abs(u.Y) + abs(l.Y)
				local ground = w:height(cf.X, cf.Z)
				if s.shape.name == "Bridge" and p.kind == "solid" and ey < 4 then -- decks are drivable
					local ex, ez = abs(r.X) + abs(u.X) + abs(l.X), abs(r.Z) + abs(u.Z) + abs(l.Z)
					local i0, j0 = cellOf(cf.X - ex + 14, cf.Z - ez)
					local i1, j1 = cellOf(cf.X + ex - 14, cf.Z + ez)
					for i = i0, i1 do
						for j = j0, j1 do
							buffer.writeu8(g, i * N + j, 3)
						end
					end
				elseif cf.Y + ey > ground + 3 and cf.Y - ey < ground + 9 then
					local ex, ez = abs(r.X) + abs(u.X) + abs(l.X), abs(r.Z) + abs(u.Z) + abs(l.Z)
					local i0, j0 = cellOf(cf.X - ex - 4, cf.Z - ez - 4)
					local i1, j1 = cellOf(cf.X + ex + 4, cf.Z + ez + 4)
					for i = i0, i1 do
						for j = j0, j1 do
							local c = buffer.readu8(g, i * N + j)
							if c > 0 then
								buffer.writeu8(g, i * N + j, min(c + 14, 60))
							end
						end
					end
				end
			end
		end
	end
	return g
end

-- weighted A* with a binary heap; yields when it runs long
function B.route(from: Vector3, to: Vector3)
	local si, sj = cellOf(from.X, from.Z)
	local ti, tj = cellOf(to.X, to.Z)
	local start, goal = si * N + sj, ti * N + tj
	local cost, came, closed = { [start] = 0 }, {}, {}
	local heap, keys, n = { start }, { 0 }, 1
	local g = grid
	local t0 = os.clock()
	local best, bestH = start, 1e9
	local steps = 0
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
		steps += 1
		if steps % 400 == 0 and os.clock() - t0 > 0.003 then
			task.wait()
			t0 = os.clock()
			if grid ~= g then
				return {}
			end
		end
		local ci, cj = cur // N, cur % N
		for di = -1, 1 do
			for dj = -1, 1 do
				local ni, nj = ci + di, cj + dj
				if (di ~= 0 or dj ~= 0) and ni >= 0 and nj >= 0 and ni < N and nj < N then
					local nx = ni * N + nj
					local c = buffer.readu8(g, nx)
					if c > 0 and not closed[nx] and (di == 0 or dj == 0 or (buffer.readu8(g, ci * N + nj) > 0 and buffer.readu8(g, ni * N + cj) > 0)) then
						local nc = cost[cur] + c * (if di ~= 0 and dj ~= 0 then 1.414 else 1)
						if not cost[nx] or nc < cost[nx] then
							cost[nx], came[nx] = nc, cur
							local hx, hz = ni - ti, nj - tj
							local hh = math.sqrt(hx * hx + hz * hz)
							if hh < bestH then
								best, bestH = nx, hh
							end
							n += 1
							local key = nc + hh * 4.2
							local i = n
							while i > 1 and keys[i // 2] > key do
								heap[i], keys[i] = heap[i // 2], keys[i // 2]
								i //= 2
							end
							heap[i], keys[i] = nx, key
						end
					end
				end
			end
		end
	end
	local path = {}
	local at = best
	while at and at ~= start do
		table.insert(path, 1, Vector3.new((at // N + 0.5) * CELL - HALF, 0, (at % N + 0.5) * CELL - HALF))
		at = came[at]
	end
	return path
end

-- perception --------------------------------------------------------------------------
local function visible(from: Vector3, rec, own): boolean
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { own.model, rec.model }
	rp.CollisionGroup = "Projectile"
	return workspace:Raycast(from, rec.root.Position + Vector3.new(0, 2, 0) - from, rp) == nil
end

local function pickTarget(rec, range, filter)
	local best, score
	local p = rec.root.Position
	for _, o in Vehicles.list do
		if o.team ~= rec.team and not o.dead and not o.down and (o.crew[1] or o.bot) and filter(o) then
			local d = (o.root.Position - p).Magnitude
			local s = d * (if o.bot then 1.1 else 1)
			if d < range and (not score or s < score) then
				best, score = o, s
			end
		end
	end
	return best
end

-- soldiers are worth a burst when nothing bigger is about
local function pickFoot(rec, range)
	return (Squad.nearestFoot(rec.root.Position, rec.team, range))
end

-- solves the lead for a projectile, gravity included
local function lead(from, fromVel, target, speed, g)
	local rel = target.root.Position - from
	local tv = target.root.AssemblyLinearVelocity - fromVel
	local t = rel.Magnitude / speed
	for _ = 1, 3 do
		t = (rel + tv * t).Magnitude / speed
	end
	return rel + tv * t + Vector3.new(0, 0.5 * g * t * t, 0), t
end

local function slotOf(rec, test)
	for i, w in rec.d.weapons do
		if rec.ammo[i] > 0 and test(WDefs[w[1]]) then
			return i, WDefs[w[1]]
		end
	end
	return nil
end

local function isIR(w) return w.seeker == "ir" end
local function isRadar(w) return w.seeker == "radar" end
local function isWire(w) return w.seeker == "wire" end
local function isRocket(w) return w.kind == "rocket" end
local function isGun(w) return w.kind == "gun" end

-- fighters ------------------------------------------------------------------------------
local function flyJet(b, dt)
	local rec, sim = b.rec, b.sim
	local u = sim.u
	local cf, vel = rec.root.CFrame, rec.root.AssemblyLinearVelocity
	local pos, speed = cf.Position, vel.Magnitude
	local d = rec.d
	u.gear, u.brake, u.flaps = 0, 0, 0
	b.think -= dt
	if b.think <= 0 or not b.patrol then
		b.think = 0.5
		b.target = pickTarget(rec, 5200, function(o)
			return o.d.air and o.root.Position.Y > world.sea + 60 and o.root.AssemblyLinearVelocity.Magnitude > 30
		end)
		b.threat = Weapons.threatsTo(rec)
		if not b.patrol or (b.patrol - pos).Magnitude < 700 then
			b.patrol = Vector3.new(math.random(-1700, 1700), world.sea + math.random(700, 1600), math.random(-1700, 1700))
		end
	end
	local aim
	local t = b.target
	if t and (t.dead or t.down) then
		t = nil
	end
	local want = 0.92
	if b.threat and b.threat < 1500 then
		Weapons.flares(rec)
		-- beam the missile and dive for energy
		aim = (cf.RightVector * b.side + Vector3.new(0, -0.18, 0)).Unit
		want = 1.1
	elseif t then
		local rel = t.root.Position - pos
		local dist = rel.Magnitude
		local gun, gw = slotOf(rec, isGun)
		if gun and dist < 1300 then
			local l = lead(pos, vel, t, gw.speed, 18)
			aim = l.Unit
			local off = math.acos(clamp(cf.LookVector:Dot(aim), -1, 1))
			if off < 0.03 and dist < 1050 then
				b.firing = 0.35
			end
			want = if dist < 420 and speed > t.root.AssemblyLinearVelocity.Magnitude + 40 then 0.35 else 1.1
			if dist < 260 then -- break off before the merge
				aim = (cf.LookVector + cf.UpVector * 0.8 * b.side).Unit
			end
		else
			aim = (rel + t.root.AssemblyLinearVelocity * clamp(dist / 900, 0, 3)).Unit
			want = 1.1
		end
		-- missiles: hold the target in the seeker, then release with discipline
		local slot, w = slotOf(rec, if dist < 1700 then isIR else isRadar)
		if slot and Weapons.sees(rec, w, t) and cf.LookVector:Dot(rel.Unit) > math.cos(math.rad(w.cone * 0.7)) then
			b.lock = (b.lock or 0) + dt
			if b.lock > w.lock + b.nerve and os.clock() - (b.fox or 0) > 7 + b.nerve * 3 then
				b.fox, b.lock = os.clock(), 0
				Weapons.request(rec, nil, slot, pos - cf.UpVector * 6, cf.LookVector, t.id)
			end
		else
			b.lock = 0
		end
	else
		aim = (b.patrol - pos).Unit
	end
	-- stay in the arena, out of the ground, and above stall speed
	if abs(pos.X) > Config.MAP_HALF or abs(pos.Z) > Config.MAP_HALF then
		aim = (Vector3.new(-pos.X, 0, -pos.Z).Unit + Vector3.new(0, clamp((900 - pos.Y) / 900, -0.3, 0.4), 0)).Unit
	end
	if pos.Y > world.sea + 3300 then
		aim = (aim + Vector3.new(0, -0.7, 0)).Unit
	end
	if speed < d.vc * 0.62 then
		aim = (aim + Vector3.new(0, -0.35, 0)).Unit
		want = 1.1
	end
	local look = 2.6
	b.scan = (b.scan or 0) - dt
	if b.scan <= 0 or not b.floorY then -- terrain ahead, sampled five times a second
		b.scan = 0.2
		local f = -1e9
		for i = 0, 4 do
			local p = pos + vel * (look * i / 4)
			f = max(f, world:height(p.X, p.Z), world.sea)
		end
		b.floorY = f
	end
	local floorY = b.floorY
	local future = pos.Y + vel.Y * look
	if future < floorY + 170 or pos.Y < floorY + 90 then
		local flat = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		aim = ((if flat.Magnitude > 0.05 then flat.Unit else Vector3.zAxis) + Vector3.new(0, if pos.Y < floorY + 120 then 1.1 else 0.6, 0)).Unit
		want = 1.1
		b.firing = 0
	end
	local om = cf:VectorToObjectSpace(rec.root.AssemblyAngularVelocity)
	u.pitch, u.roll, u.yaw = Flight.steer(cf, aim, om, speed, b.skill)
	u.throttle = want
	if b.firing > 0 then
		b.firing -= dt
		local slot, w = slotOf(rec, isGun)
		if slot then
			local jitter = Vector3.new(math.noise(os.clock() * 2, b.seed), math.noise(os.clock() * 2, b.seed + 9), 0) * 0.02 * (1.2 - b.skill * 0.6)
			while rec.cool[slot] < os.clock() and rec.ammo[slot] > 0 do
				rec.cool[slot] = max(rec.cool[slot], os.clock() - dt)
				Weapons.request(rec, nil, slot, cf:PointToWorldSpace(Vector3.new(2, 1, -16)), (cf.LookVector + cf:VectorToWorldSpace(jitter)).Unit)
				if w.rpm <= 0 then
					break
				end
			end
		end
	end
	local p = rec.pose
	p.throttle, p.pitch, p.roll, p.rudder, p.flags, p.rpm = sim.spool, u.pitch, u.roll, u.yaw, if b.firing > 0 then 16 else 0, sim.spool / 1.1
end

-- helicopters -------------------------------------------------------------------------------
local function flyHeli(b, dt)
	local rec, sim = b.rec, b.sim
	local u = sim.u
	local cf, vel = rec.root.CFrame, rec.root.AssemblyLinearVelocity
	local pos = cf.Position
	local d = rec.d
	b.think -= dt
	if b.think <= 0 or not b.goal then
		b.think = 0.6
		b.target = pickTarget(rec, 1500, function(o)
			return o.d.class ~= "jet"
		end) or pickFoot(rec, 600)
		b.sees = b.target ~= nil and visible(pos, b.target, rec)
		b.threat = Weapons.threatsTo(rec)
		if not b.goal or (Vector3.new(b.goal.X, pos.Y, b.goal.Z) - pos).Magnitude < 220 or b.goalAge > 60 then
			b.goal, b.goalAge = B.objective(rec) + Vector3.new(math.random(-200, 200), 0, math.random(-200, 200)), 0
		end
	end
	b.goalAge += dt
	if b.threat and b.threat < 1100 then
		Weapons.flares(rec)
	end
	b.scan = (b.scan or 0) - dt
	if b.scan <= 0 or not b.floorY then
		b.scan = 0.2
		local ahead = pos + vel * 2.2
		b.floorY = max(world:height(pos.X, pos.Z), world:height(ahead.X, ahead.Z), world.sea)
	end
	local ground = b.floorY
	local wantY = ground + b.alt
	local t = if b.sees then b.target else nil
	local rel = (if t then t.root.Position else b.goal) - pos
	local flat = Vector3.new(rel.X, 0, rel.Z)
	local dist = flat.Magnitude
	local dir = if dist > 1 then flat.Unit else cf.LookVector
	local speed = d.vmax * 0.72
	if t then
		speed = if dist > 700 then d.vmax * 0.55 elseif dist < 420 then -18 else 0
	end
	local desired = dir * speed
	if t and dist <= 700 then -- drift sideways while engaging
		desired += Vector3.new(-dir.Z, 0, dir.X) * 22 * b.side
	end
	local err = desired - Vector3.new(vel.X, 0, vel.Z)
	local lerr = CFrame.lookAt(Vector3.zero, Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)):VectorToObjectSpace(err)
	u.pitch = clamp(-lerr.Z / 42, -0.9, 0.9)
	u.roll = clamp(lerr.X / 34, -0.8, 0.8)
	local face = if t then rel.Unit else dir
	local l = cf:VectorToObjectSpace(face)
	u.yaw = clamp(math.atan2(l.X, -l.Z) * 1.9, -1, 1)
	u.collective = clamp((wantY - pos.Y) / 45 - vel.Y / 45, -0.7, 1)
	u.gear = 0
	local yaw, elev = 0, 0
	if t then
		local gun, gw = slotOf(rec, isGun)
		local range = rel.Magnitude
		if gun and range < 1100 then
			local ld = lead(pos, vel, t, gw.speed, 18)
			local la = cf:VectorToObjectSpace(ld.Unit)
			yaw, elev = clamp(math.atan2(-la.X, -la.Z), -1.5, 1.5), clamp(math.asin(la.Y), -0.9, 0.3)
			b.burst = (b.burst or 0) - dt
			if b.burst < -1.6 then
				b.burst = 0.7
			end
			if b.burst > 0 and abs(math.atan2(-la.X, -la.Z)) < 1.4 and rec.cool[gun] < os.clock() then
				local j = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * (if t.d.class == "infantry" then 0.05 else 0.022)
				Weapons.request(rec, nil, gun, cf:PointToWorldSpace(Vector3.new(0, -5, -14)), (ld.Unit + j).Unit)
			end
		end
		local slot = slotOf(rec, isWire)
		if slot and not t.d.air and t.d.class ~= "infantry" and range > 300 and cf.LookVector:Dot(rel.Unit) > 0.93 and os.clock() - (b.fox or 0) > 14 then
			b.fox = os.clock()
			Weapons.request(rec, nil, slot, pos - cf.UpVector * 5, rel.Unit)
		elseif cf.LookVector:Dot(rel.Unit) > 0.985 and range < 900 and not t.d.air then
			local r = slotOf(rec, isRocket)
			if r and rec.cool[r] < os.clock() and b.seed % 2 < 1 then
				Weapons.request(rec, nil, r, cf:PointToWorldSpace(Vector3.new((if rec.ammo[r] % 2 == 0 then 6 else -6), -3, -6)), cf.LookVector)
			end
		end
		Weapons.aimMissiles(rec, pos, rel.Unit)
	end
	local p = rec.pose
	p.throttle, p.pitch, p.roll, p.rudder, p.yaw, p.elev, p.rpm, p.flags = 0.5 + u.collective * 0.5, u.pitch, u.roll, u.yaw, yaw, elev, sim.rpm, if (b.burst or 0) > 0 and t then 16 else 0
end

-- turret crews: shared by armour and boats
local function gunnery(b, dt, t, power, steer)
	local rec = b.rec
	local d = rec.d
	local cf, vel = rec.root.CFrame, rec.root.AssemblyLinearVelocity
	local pos = cf.Position
	local p = rec.pose
	local wantYaw, wantElev, firing = 0, 0, false
	if t and d.turret then
		local muzzle = pos + cf.UpVector * (if d.boat then d.turretY * Config.STUDS_PER_M + 3 else 5)
		local range = (t.root.Position - pos).Magnitude
		local soft = t.d.class == "car" or t.d.class == "apc" or t.d.class == "infantry"
		local slot, w
		if d.class ~= "tank" and not soft and not t.d.air and range > 200 then
			slot, w = slotOf(rec, isWire)
			if slot and os.clock() - (b.fox or 0) < 12 then
				slot = nil
			end
		end
		if not slot then
			slot, w = slotOf(rec, isGun)
		end
		if slot then
			local ld = if w.kind == "gun" then lead(muzzle, vel * 0.5, t, w.speed, (w.gravity or 0.55) * 32) else t.root.Position - muzzle
			local l = cf:VectorToObjectSpace(ld.Unit)
			wantYaw, wantElev = math.atan2(-l.X, -l.Z), clamp(math.asin(l.Y), math.rad(d.elev[1]), math.rad(d.elev[2]))
			local err = abs((wantYaw - (p.yaw or 0) + math.pi) % (2 * math.pi) - math.pi)
			if err < 0.03 then
				b.aimed = (b.aimed or 0) + dt
			else
				b.aimed = 0
			end
			if b.aimed > 0.5 + b.nerve * 0.5 and rec.cool[slot] < os.clock() and (w.rpm < 60 or os.clock() % 2.4 < 1) then
				local e = (if t.d.class == "infantry" then 0.034 else 0.011) * (1.3 - b.skill * 0.5) * clamp(range / 600, 0.4, 1.5)
				local j = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * e
				Weapons.request(rec, nil, slot, muzzle + ld.Unit * 12, (ld.Unit + j).Unit)
				firing = w.rpm > 60
				if w.kind == "missile" then
					b.fox = os.clock()
				end
			end
			Weapons.aimMissiles(rec, muzzle, (t.root.Position - muzzle).Unit)
		end
		if rec.hp < d.hp * 0.5 then
			Weapons.smokeScreen(rec)
		end
	end
	if d.turret then
		local cur = p.yaw or 0
		local delta = (wantYaw - cur + math.pi) % (2 * math.pi) - math.pi
		p.yaw = (cur + clamp(delta, -d.turret * dt, d.turret * dt) + math.pi) % (2 * math.pi) - math.pi
		p.elev = (p.elev or 0) + clamp(wantElev - (p.elev or 0), -0.5 * dt, 0.5 * dt)
	end
	p.throttle, p.roll, p.pitch, p.flags, p.rpm = power, steer, 0, if firing then 16 else 0, clamp(0.25 + vel.Magnitude / d.vmax * 0.7, 0, 1)
end

-- armour ------------------------------------------------------------------------------------
local function drive(b, dt)
	local rec, sim = b.rec, b.sim
	local u = sim.u
	local cf, vel = rec.root.CFrame, rec.root.AssemblyLinearVelocity
	local pos = cf.Position
	local d = rec.d
	b.think -= dt
	if b.think <= 0 then
		b.think = 0.7
		b.target = pickTarget(rec, 1050, function(o)
			return o.d.class ~= "jet" and (not o.d.air or d.class ~= "tank") and not (o.smokeUntil and o.smokeUntil > os.clock())
		end) or pickFoot(rec, 450)
		b.sees = b.target ~= nil and visible(pos + Vector3.new(0, 6, 0), b.target, rec)
		if not b.path and not b.routing then
			b.routing = true
			task.spawn(function()
				local goal = B.objective(rec)
				local path = B.route(pos, goal + Vector3.new(math.random(-70, 70), 0, math.random(-70, 70)))
				b.path, b.at, b.routing, b.hold = path, 1, false, nil
			end)
		end
	end
	local t = if b.sees then b.target else nil
	if t and (t.dead or t.down) then
		t = nil
	end
	local throttle, steer, brake = 0, 0, 0
	if b.path then
		local wp = b.path[b.at]
		while wp and (Vector3.new(wp.X, pos.Y, wp.Z) - pos).Magnitude < 30 do
			b.at += 1
			wp = b.path[b.at]
		end
		if wp then
			local ahead = b.path[b.at + 1] or wp
			local aimAt = (wp + ahead) / 2
			local l = cf:PointToObjectSpace(Vector3.new(aimAt.X, pos.Y, aimAt.Z))
			local ang = math.atan2(l.X, -l.Z)
			steer = clamp(ang * 2.2, -1, 1)
			throttle = if abs(ang) > 0.9 then (if d.tracked then 0.12 else 0.45) else clamp(1 - abs(ang), 0.35, 0.85)
			-- feelers steer around whatever the grid could not see
			b.feel = (b.feel or 0) - dt
			if b.feel <= 0 then
				b.feel = 0.2
				local eye = pos + Vector3.new(0, 2, 0)
				local fwd = cf.LookVector
				local len = 22 + vel.Magnitude * 0.8
				local function free(yaw)
					local dir = CFrame.Angles(0, yaw, 0):VectorToWorldSpace(fwd)
					local h = workspace:Raycast(eye, dir * len, sim.params)
					return if h and h.Normal.Y < 0.5 then h.Distance else len
				end
				local c, lft, rgt = free(0), free(0.45), free(-0.45)
				b.avoid = if min(c, lft, rgt) > len * 0.95 then 0 elseif lft > rgt then -(1 - min(c, rgt) / len) * 1.5 else (1 - min(c, lft) / len) * 1.5
				b.block = c / len
			end
			steer = clamp(steer + (b.avoid or 0), -1, 1)
			throttle *= clamp((b.block or 1) * 1.6, 0.25, 1)
			if t and d.class == "tank" and (t.root.Position - pos).Magnitude < 650 then
				throttle *= if os.clock() % 9 < 5 then 0 else 0.6 -- short halts to shoot
			end
		else
			b.hold = (b.hold or (18 + math.random() * 20)) - dt
			brake = 1
			if b.hold <= 0 then
				b.path = nil
			end
		end
		-- unstick
		if wp and throttle > 0.2 and vel.Magnitude < 2.5 then
			b.stuck = (b.stuck or 0) + dt
		else
			b.stuck = max(0, (b.stuck or 0) - dt)
		end
		if b.stuck > 3 then
			b.reverse, b.stuck = 1.8, 0
			b.fails = (b.fails or 0) + 1
			if b.fails % 3 == 0 then
				b.path = nil
			end
			if b.fails > 9 then
				Vehicles.destroy(rec)
				return
			end
		end
	end
	if b.reverse and b.reverse > 0 then
		b.reverse -= dt
		throttle, steer, brake = -0.8, 0.8 * b.side, 0
	end
	u.throttle, u.steer, u.brake = throttle, steer, brake
	gunnery(b, dt, t, abs(throttle), steer)
end

-- boats --------------------------------------------------------------------------------------
-- Crews patrol the lane from their harbour to the middle and beyond, swing out to pass others
-- and never leave deep water.
local function sail(b, dt)
	local rec, sim = b.rec, b.sim
	local u = sim.u
	local cf, vel = rec.root.CFrame, rec.root.AssemblyLinearVelocity
	local pos = cf.Position
	local river = world.def.river ~= nil
	local home = if rec.team == "Volk" then 1 else -1
	b.think -= dt
	if b.think <= 0 then
		b.think = 0.7
		b.target = pickTarget(rec, 1300, function(o)
			return o.d.class ~= "jet"
		end)
		b.sees = b.target ~= nil and visible(pos + Vector3.new(0, 10, 0), b.target, rec)
	end
	local t = if b.sees and b.target and not (b.target.dead or b.target.down) then b.target else nil
	local s = if river then pos.X else pos.Z
	if not b.leg or math.abs(s - b.leg) < 90 then
		-- mostly forward to the fight, sometimes back towards home water
		local far = world.reach[if rec.team == "Volk" then "Volk" else "Sokol"]
		b.leg = if math.random() < 0.65 then home * math.random(-420, 160) else far * (0.25 + math.random() * 0.4)
	end
	local way = if b.leg > s then 1 else -1
	local step = 60 + rec.root.Size.Z * 0.5 + vel.Magnitude * 0.6
	local ax, az = world:lane(s + way * math.min(step, math.abs(b.leg - s) + 20))
	-- keep right; under the bridge everybody takes the middle
	local side = if river and world.span and math.abs(pos.X - world.span.x) < 260 then 0 else 26 * way
	if river then
		az += side
	else
		ax -= side
	end
	local l = cf:PointToObjectSpace(Vector3.new(ax, pos.Y, az))
	local ang = math.atan2(l.X, -l.Z)
	local steer = clamp(ang * 1.8, -1, 1)
	local throttle = if abs(ang) > 1.2 then 0.35 else clamp(1.05 - abs(ang) * 0.6, 0.4, 0.8)
	for _, o in Vehicles.list do -- give way
		if o ~= rec and o.d.boat then
			local q = cf:PointToObjectSpace(o.root.Position)
			local gap = (rec.root.Size.Z + o.root.Size.Z) * 0.5 + 40
			if q.Z < 0 and -q.Z < gap and abs(q.X) < (rec.root.Size.X + o.root.Size.X) * 0.5 + 10 then
				steer = clamp(steer + (if q.X > 0 then -0.7 else 0.7), -1, 1)
				throttle = min(throttle, 0.35)
			end
		end
	end
	if t and (t.root.Position - pos).Magnitude < 520 then
		throttle *= 0.45
	end
	if vel.Magnitude < 2.5 and not (b.reverse and b.reverse > 0) then
		b.stuck = (b.stuck or 0) + dt
	else
		b.stuck = max(0, (b.stuck or 0) - dt)
	end
	if b.stuck > 4 then
		b.stuck, b.reverse, b.fails = 0, 4, (b.fails or 0) + 1
		if b.fails > 7 then
			Vehicles.destroy(rec)
			return
		end
	end
	if b.reverse and b.reverse > 0 then
		b.reverse -= dt
		throttle, steer = -1, steer * 0.6
	end
	u.throttle, u.steer, u.brake = throttle, steer, 0
	gunnery(b, dt, t, abs(throttle), steer)
end

local POSTS = { "run", "hunt", "run", "guard", "run", "hunt" } :: { string }
-- block maps: zones, flags, or where the enemy is
local function arenaGoal(bot): Vector3
	local mode, pos = Match.mode, bot.root.Position
	bot.busyGoal = nil
	if mode.flags then
		local other = if bot.team == "Volk" then "Sokol" else "Volk"
		local mine, theirs = Match.flags[bot.team], Match.flags[other]
		-- half of a team runs for the flag whatever happens, some hunt, one or two stay at home
		bot.post = bot.post or POSTS[math.random(#POSTS)]
		local runs, guards = bot.post == "run", bot.post == "guard"
		if theirs.by == bot then -- home with it. Theirs has to be back before it counts
			bot.busyGoal = true
			return if mine.state == "home" or (pos - mine.home).Magnitude > 40 then mine.home else mine.home + Vector3.new(math.random(-6, 6), 0, math.random(-6, 6))
		elseif mine.state == "dropped" or (mine.state == "carried" and not runs) then
			bot.busyGoal = mine.state == "dropped"
			return mine.pos
		elseif guards and theirs.state ~= "dropped" then
			return mine.home + Vector3.new(math.random(-20, 20), 0, math.random(-20, 20))
		end
		bot.busyGoal = theirs.state == "dropped" or (runs and theirs.state == "home")
		return theirs.pos -- to fetch it, or beside whoever carries it
	end
	local best, score
	for _, z in Match.zones do
		local s = (z.cf.Position - pos).Magnitude * (0.6 + math.random() * 0.8) + (if z.owner == bot.team and abs(z.progress) >= 1 and not mode.hill then 160 else 0)
		if not score or s < score then
			best, score = z, s
		end
	end
	if best then
		local a, q = math.random() * math.pi * 2, math.sqrt(math.random()) * best.radius * 0.75
		return best.cf.Position + Vector3.new(math.cos(a) * q, 0, math.sin(a) * q)
	end
	local list = {}
	for _, o in Weapons.soldiers do
		if o.team ~= bot.team then
			table.insert(list, o.root.Position)
		end
	end
	for _, p in Players:GetPlayers() do
		local at = p:GetAttribute("Side") ~= bot.team and Match.whereIs(p)
		if at then
			table.insert(list, at)
		end
	end
	table.sort(list, function(a, b)
		return (a - pos).Magnitude < (b - pos).Magnitude
	end)
	return list[math.random(math.max(1, math.min(#list, 3)))] or Match.zoneAt()
end

function B.objective(rec): Vector3
	if world.voxel then
		return arenaGoal(rec)
	end
	local best, score
	local p = rec.root.Position
	for _, z in Match.zones do
		local prev = Match.mode.frontline and Match.zones[z.index + (if rec.team == "Volk" then -1 else 1)]
		if not (prev and prev.owner ~= rec.team) then
			local s = (z.cf.Position - p).Magnitude * (0.7 + math.random() * 0.6) + (if z.owner == rec.team then (if abs(z.progress) < 1 then 400 else 2600) else 0)
			if not score or s < score then
				best, score = z.cf.Position, s
			end
		end
	end
	if Match.mode.siege then -- most go for the enemy's generators, some stay with their own
		local other = if rec.team == "Volk" then "Sokol" else "Volk"
		local c = Siege.target(if math.random() < 0.7 then rec.team else other, p)
		best = c and c.at
	elseif Match.mode.killAll then -- to where the enemy is
		local list = {}
		for _, bot in Weapons.soldiers do
			if bot.team ~= rec.team then
				table.insert(list, bot.root.Position)
			end
		end
		for _, q in Players:GetPlayers() do
			local at = q:GetAttribute("Side") ~= rec.team and Match.whereIs(q)
			if at then
				table.insert(list, at)
			end
		end
		if #list > 0 then
			best = list[math.random(#list)]:Lerp(Vector3.new(0, 0, 0), 0.25)
			best = Vector3.new(best.X, 0, best.Z)
		end
	end
	if not best then
		local other = if rec.team == "Volk" then "Sokol" else "Volk"
		local f = Match.flags[other]
		best = if f and math.random() < 0.6 then f.pos else Vector3.new(math.random(-1100, 1100), 0, math.random(-900, 900))
	end
	return best
end

-- population -----------------------------------------------------------------------------------
local function choose(side)
	local mode = Match.mode
	local have = {}
	for rec in bots do
		if rec.team == side then
			have[rec.d.class] = (have[rec.d.class] or 0) + 1
		end
	end
	local class, need = nil, -1e9
	for _, c in mode.classes do
		local limit = Config.LIMIT[c]
		local room = limit == nil or #Match.holders(side, c) < limit
		if room and MIX[c] > 0 and (c :: string ~= "boat" or world.docks) then
			local n = MIX[c] - (have[c] or 0) * 1.6 + math.random() * 0.8
			if n > need then
				class, need = c, n
			end
		end
	end
	local list = {}
	for _, id in Defs.ORDER do
		if Defs[id].class == class and #Defs[id].weapons > 0 then
			table.insert(list, id)
		end
	end
	if #list == 0 then -- the side has all the machines it may have
		return nil
	end
	-- keep to machines about as good as the ones people are using
	local tier = Match.battleTier()
	table.sort(list, function(a, b)
		return math.abs(Defs[a].tier - tier) < math.abs(Defs[b].tier - tier)
	end)
	local near = 0
	for _, id in list do
		if math.abs(Defs[id].tier - tier) <= 1.01 then
			near += 1
		end
	end
	return list[math.random(math.clamp(near, math.min(3, #list), #list))]
end

function B.add(side: string, want: number)
	local foot = table.find(Match.mode.classes, "infantry") ~= nil
	if foot and Squad.count(side) < floor(want * ON_FOOT + 0.5) then
		Squad.add(side)
		return
	end
	local id = choose(side)
	if not id then
		if foot then -- every machine there may be is taken
			Squad.add(side)
		end
		return
	end
	nameAt = nameAt % #NAMES + 1
	local name = NAMES[nameAt] .. "-" .. math.random(1, 9)
	local d = Defs[id]
	local rec = Match.spawnVehicle(id, side, { bot = name, air = d.class == "jet" })
	if not rec then
		return
	end
	rec.model:SetAttribute("Pilot", -1)
	rec.model:SetAttribute("PilotName", name)
	if rec.root:CanSetNetworkOwnership() then
		rec.root:SetNetworkOwner(nil)
	end
	local sim = Sim.new(rec.model, world.sea, true)
	bots[rec] = { acc = math.random() / 30, rec = rec, sim = sim, think = math.random(), side = if math.random() < 0.5 then -1 else 1, nerve = math.random(), skill = 0.75 + math.random() * 0.25, seed = math.random(1, 900), firing = 0, alt = math.random(85, 150), goalAge = 0 }
	if d.class == "heli" then
		sim.rpm = 0.6
	end
end

function B.reset(w, layout, mode)
	table.clear(bots)
	world = w
	grid = if w.voxel then nil else B.buildGrid(w, layout)
	Squad.reset(w)
	Squad.route, Squad.objective = B.route, B.objective
	Squad.walkable = function(x, z)
		if not grid then
			return false
		end
		local i, j = cellOf(x, z)
		local c = buffer.readu8(grid, i * N + j)
		return c > 0 and c < 12
	end
	Match.folder:SetAttribute("Bots", mode.bots)
	waiting.Volk, waiting.Sokol = 0, 0
end

-- Crews near a human think and roll 30 times a second, distant ones 20. The physics engine
-- glides hulls between steps, so nobody sees the difference and the server stays quick.
local watchers, watchAt = {}, 0
local function rate(pos: Vector3): number
	for _, p in watchers do
		if (p - pos).Magnitude < 1000 then
			return 1 / 30
		end
	end
	return 1 / 20
end

-- damage control: put fires out, stop to mend what a crew can mend
local function tend(b, dt)
	local rec = b.rec
	b.care = (b.care or 0) - dt
	if b.care <= 0 then
		b.care = 1.5
		if rec.fire and not rec.putting and os.clock() - rec.fire > 2 then
			Damage.extinguish(rec)
		elseif not rec.d.air and not rec.fire and not rec.repair and not rec.d.boat then
			local m = rec.mods
			b.halt = m.engine < 0.35 or m.trackL <= 0.05 or m.trackR <= 0.05 or m.gun <= Damage.GONE or m.turret <= Damage.GONE
			if b.halt and rec.root.AssemblyLinearVelocity.Magnitude < 7 then
				Damage.repair(rec)
			end
		end
	end
	if rec.repair or (b.halt and not rec.fire) then
		local u = b.sim.u
		u.throttle, u.steer, u.brake = 0, 0, 1
	end
	if rec.repair then
		b.halt, b.stuck = false, 0
	end
end

-- dt: heartbeat step
function B.step(frame)
	if not world then
		return
	end
	if os.clock() - watchAt > 0.5 then
		watchAt = os.clock()
		table.clear(watchers)
		for _, p in Players:GetPlayers() do
			local pos = Match.whereIs(p)
			if pos then
				table.insert(watchers, pos)
			end
		end
	end
	Squad.step(frame)
	for rec, b in bots do
		if rec.gone then
			bots[rec] = nil
			continue
		end
		b.acc += frame
		if b.acc < (b.period or 0) - 0.002 then
			continue
		end
		local dt = min(b.acc, 0.1)
		b.acc = 0
		b.period = rate(rec.root.Position)
		if rec.dead then
			b.sim:step(dt)
			continue
		end
		local class = rec.d.class
		b.sim.wet = Weather.wet
		if class == "jet" then
			flyJet(b, dt)
		elseif class == "heli" then
			flyHeli(b, dt)
		elseif class == "boat" then
			sail(b, dt)
		elseif grid then
			drive(b, dt)
		end
		if not rec.gone then
			tend(b, dt)
		end
		if not rec.gone then
			if not rec.d.air then
				local through, keep, stopper, crack = Ram.sweep(rec.type, rec.d, rec.root.CFrame, rec.root.AssemblyLinearVelocity, dt)
				if through and (#through > 0 or crack > 0.3) then
					Vehicles.ram(rec, through, stopper, crack)
					if #through > 0 then
						rec.root.AssemblyLinearVelocity *= keep
						b.sim.setVel = nil
					end
				end
			end
			b.sim:step(dt)
		end
	end
	-- unowned wrecks and abandoned aircraft still need physics
	for _, rec in Vehicles.list do
		if bots[rec] or rec.gone or not rec.root.Parent then
			continue
		end
		local root, empty = rec.root, not rec.crew[1]
		local moving = root.AssemblyLinearVelocity.Magnitude > 0.5 or root.AssemblyAngularVelocity.Magnitude > 0.08
		local settling = os.clock() - math.max(rec.born, rec.leftAt or 0) < 4 or not (rec.d.boat or (rec.drift and rec.drift.onGround))
		if empty and not rec.wreckSim and not moving and not settling then
			-- at rest. Nothing weighs on it, so the least push left over would turn it for ever
			if root.AssemblyLinearVelocity ~= Vector3.zero or root.AssemblyAngularVelocity ~= Vector3.zero then
				root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
			end
		elseif rec.wreckSim or empty then
			rec.drift = rec.drift or Sim.new(rec.model, world.sea)
			local u = rec.drift.u
			u.throttle, u.collective, u.engineOn, u.brake, u.gear = 0, -0.2, false, 1, if rec.model:GetAttribute("Airborne") then 0 else 1
			rec.drift:step(frame)
		elseif rec.drift and rec.crew[1] then
			rec.drift = nil
		end
	end
end

-- Takes one bot out of the game where nobody is looking.
local function withdraw(side: string): boolean
	local function unseen(pos, range)
		for _, p in watchers do
			if (p - pos).Magnitude < range then
				return false
			end
		end
		return true
	end
	for _, b in Weapons.soldiers do
		if b.team == side and unseen(b.root.Position, 420) then
			Squad.remove(b)
			return true
		end
	end
	for rec in bots do
		if rec.team == side and not rec.dead and not rec.down and next(rec.crew) == nil and unseen(rec.root.Position, 1300) then
			Vehicles.destroy(rec)
			bots[rec] = nil
			return true
		end
	end
	return false
end

-- 1 Hz: bots play while there are few people on the server; humans replace them one for one
function B.populate(dt)
	if not Match.live then
		return
	end
	local arena = Match.mode.arena
	local want = Match.folder:GetAttribute("Bots") or 0
	if want > 0 then -- the smaller team is always topped up to the size of the bigger one
		want = math.max(want, Match.headcount("Volk"), Match.headcount("Sokol"))
	end
	for _, side in { "Volk", "Sokol" } do
		local humans, n = 0, 0
		for _, p in Players:GetPlayers() do
			if p:GetAttribute("Corner") == side then
				humans += 1
			end
		end
		for rec in bots do
			if rec.team == side and not rec.dead and not rec.down then
				n += 1
			end
		end
		n += Squad.count(side)
		if arena then -- a few at once at the start, then one by one; nobody is taken out alive
			local gap = want - humans - n
			for _ = 1, if gap > 3 then 3 else math.min(gap, 1) do
				if Match.lives(side) then
					Squad.add(side)
				end
			end
		elseif n < want - humans then
			waiting[side] += dt
			if waiting[side] > 2.5 then
				waiting[side] = 0
				B.add(side, want - humans)
			end
		elseif n > want - humans then
			withdraw(side)
		end
	end
end

return B
