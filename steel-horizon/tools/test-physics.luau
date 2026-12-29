-- lune run tools/test-physics.luau [id...] : flight-test and proving-ground numbers for every vehicle
local process = require("@lune/process")
local L = require("./env")
local V3, CF = L.env.Vector3, L.env.CFrame
local Config = L.require("src/shared/Config")
local Flight = L.require("src/shared/Physics/FlightModel")
local Rotor = L.require("src/shared/Physics/RotorModel")
local Ground = L.require("src/shared/Physics/GroundModel")
local Rig = L.require("src/shared/Physics/Rig")
local D = L.require("src/shared/Defs/Vehicles")
local G = Config.AIR_GRAVITY
local HZ = tonumber(process.env.HZ or "60") -- ground step rate; also run at 30 for slow devices
local fails = 0
local function check(id, what, v, lo, hi)
	local ok = v == v and v >= lo and v <= hi
	if not ok then
		fails += 1
		print(`  FAIL {id}: {what} = {string.format("%.2f", v)} expected {lo}..{hi}`)
	end
end
local function spin(cf, w, dt)
	local a = w.Magnitude * dt
	if a < 1e-9 then return cf end
	return (cf * CF.fromAxisAngle(w.Unit, a)):Orthonormalize()
end

local Jet = {}
Jet.__index = Jet
local function jet(d, speed, alt)
	return setmetatable({ d = d, cf = CF.new(0, alt, 0), vel = V3.new(0, 0, -speed), w = V3.zero, u = { pitch = 0, roll = 0, yaw = 0, throttle = 1.1 } }, Jet)
end
function Jet:step(dt, ground)
	local lv = self.cf:VectorToObjectSpace(self.vel)
	local acc, aa, info = Flight.step(self.d, { alt = self.cf.Y, vel = lv, omega = self.w, upY = self.cf.UpVector.Y }, self.u)
	self.w += aa * dt
	local wa = self.cf:VectorToWorldSpace(acc) - V3.new(0, G, 0)
	self.vel += wa * dt
	if ground and self.cf.Y + self.vel.Y * dt < 0 then -- wheels on tarmac
		self.vel = V3.new(self.vel.X * 0.9, 0, self.vel.Z)
		self.cf = CF.new(self.cf.X, 0, self.cf.Z) * (self.cf - self.cf.Position)
		if self.w.X < 0 then self.w = V3.new(0, self.w.Y, self.w.Z) end
	end
	self.cf = spin(self.cf, self.w, dt) + self.vel * dt
	self.info = info
	return info
end
local Boat = L.require("src/shared/Physics/BoatModel")
local function sail(d, r, b, u, seconds, swell, hz)
	local dt = 1 / (hz or HZ or 60)
	local info
	for _ = 1, seconds / dt do
		b.t += dt
		local lv, lw = b.cf:VectorToObjectSpace(b.vel), b.w
		local depth = {}
		for i, p in r.floats do
			local w = b.cf:PointToWorldSpace(p)
			depth[i] = Boat.wave(w.X, w.Z, b.t, swell or 0.7) - w.Y
		end
		local acc, aa, inf = Boat.step(d, r, { vel = lv, omega = lw, up = b.cf:VectorToObjectSpace(V3.yAxis), depth = depth, gravity = Config.GRAVITY }, u, dt)
		info = inf
		b.vel += (b.cf:VectorToWorldSpace(acc) - V3.new(0, Config.GRAVITY, 0)) * dt
		b.w += aa * dt
		b.cf = spin(b.cf, b.w, dt) + b.vel * dt
		b.lean = math.max(b.lean, math.abs(b.cf.RightVector.Y))
	end
	return info
end
local DT = 1 / 60
local rows = {}
local only = {}
for _, a in process.args do only[a] = true end
for _, id in D.ORDER do
	local d = D[id]
	if next(only) and not only[id] then continue end
	if d.class == "jet" then
		-- level top speed on burner via the instructor
		local j = jet(d, 300, 600)
		for i = 1, 60 * 70 do
			local aim = V3.new(0, math.clamp((600 - j.cf.Y) * 0.004, -0.3, 0.3), -1).Unit
			j.u.pitch, j.u.roll, j.u.yaw = Flight.steer(j.cf, aim, j.w, j.vel.Magnitude)
			j:step(DT)
		end
		local vmax = j.vel.Magnitude
		check(id, "vmax ratio", vmax / d.vmax, 0.9, 1.1)
		check(id, "altitude hold", j.cf.Y, 540, 660)
		-- hands-off stability
		j = jet(d, 300, 1500)
		j.u.throttle = 0.7
		for i = 1, 60 * 20 do j:step(DT) end
		check(id, "hands-off upright", j.cf.UpVector.Y, 0.85, 1)
		check(id, "hands-off drift", math.abs(j.cf.Y - 1500), 0, 700)
		-- takeoff
		j = jet(d, 0, 0)
		j.u.gear, j.u.flaps = 1, 0.6
		local run
		for i = 1, 60 * 25 do
			j.u.pitch = if j.vel.Magnitude > 75 then 0.6 else 0
			j:step(DT, true)
			if j.cf.Y > 12 then run = -j.cf.Z break end
		end
		check(id, "takeoff run", run or 9999, 150, 900)
		-- instantaneous + sustained turn at corner speed
		j = jet(d, d.vc, 400)
		j.cf = CF.Angles(0, 0, -math.rad(82)) + j.cf.Position
		j.u.pitch = 1
		local h0, best, gmax, amax = nil, 0, 0, 0
		for i = 1, 60 * 4 do
			local before = j.vel.Unit
			j:step(DT)
			best = math.max(best, math.acos(math.clamp(before:Dot(j.vel.Unit), -1, 1)) / DT)
			gmax = math.max(gmax, j.info.g)
			amax = math.max(amax, math.deg(j.info.alpha))
		end
		check(id, "peak turn deg/s", math.deg(best), 15, 60)
		check(id, "peak g", gmax, d.gmax * 0.75, d.gmax * 1.25)
		check(id, "alpha limited", amax, 5, d.alpha * 1.15)
		-- slow flight stalls below 1g speed, and recovers
		j = jet(d, 70, 1500)
		j.u.throttle, j.u.pitch, j.u.limiter = 0, 1, false
		local stalled = false
		for i = 1, 60 * 6 do j:step(DT) stalled = stalled or j.info.stall end
		check(id, "stalls", if stalled then 1 else 0, 1, 1)
		j.u.throttle, j.u.pitch, j.u.limiter = 1.1, 0, true
		for i = 1, 60 * 14 do
			j.u.pitch, j.u.roll, j.u.yaw = Flight.steer(j.cf, V3.new(0, 0, -1), j.w, j.vel.Magnitude)
			j:step(DT)
		end
		check(id, "recovers", j.cf.LookVector:Dot(V3.new(0, 0, -1)), 0.97, 1)
		-- mouse aim converges on random directions without oscillating
		local worst = 0
		for t = 1, 6 do
			j = jet(d, 330, 2500)
			local aim = V3.new(math.cos(t * 1.7), 0.35 * math.sin(t * 2.3), math.sin(t * 1.7)).Unit
			for i = 1, math.floor(60 * 16 * 9 / d.gmax) do -- slow turners need longer to come about
				j.u.pitch, j.u.roll, j.u.yaw = Flight.steer(j.cf, aim, j.w, j.vel.Magnitude)
				j:step(DT)
			end
			worst = math.max(worst, math.deg(math.acos(math.clamp(j.cf.LookVector:Dot(aim), -1, 1))))
		end
		check(id, "aim error deg", worst, 0, 4)
		-- fuzz: never NaN, never absurd
		j = jet(d, 200, 1000)
		local rnd = 1
		for i = 1, 60 * 30 do
			rnd = (rnd * 16807) % 2147483647
			if i % 20 == 0 then
				j.u = { pitch = (rnd % 200) / 100 - 1, roll = (rnd // 7 % 200) / 100 - 1, yaw = (rnd // 13 % 200) / 100 - 1, throttle = rnd % 110 / 100, limiter = rnd % 3 ~= 0, damage = { wingL = 0.4 + rnd % 6 / 10, wingR = 1, tail = 0.5, engine = 0.6 } }
			end
			j:step(DT)
		end
		check(id, "fuzz speed", j.vel.Magnitude, 0, 1400)
		check(id, "fuzz spin", j.w.Magnitude, 0, 12)
		table.insert(rows, string.format("%-9s vmax %4d km/h  t/o run %3d studs  turn %4.1f deg/s  %.1f g  a %.0f", id, vmax * 3, run or -1, math.deg(best), gmax, amax))
	elseif d.boat then
		local r = Rig.get(id, d)
		local b = { cf = CF.new(0, r.rideHeight + 3, 0), vel = V3.zero, w = V3.zero, t = 0, lean = 0 }
		sail(d, r, b, { throttle = 0, steer = 0, brake = 0 }, 6)
		check(id, "floats at its waterline", b.cf.Y - r.rideHeight, -1.4, 1.4)
		check(id, "floats upright", b.cf.UpVector.Y, 0.985, 1)
		local t10 = 0
		for i = 1, 60 do
			sail(d, r, b, { throttle = 1, steer = 0, brake = 0 }, 0.5)
			if t10 == 0 and b.vel.Magnitude > d.vmax * 0.8 then
				t10 = i / 2
			end
		end
		check(id, "top speed ratio", -b.vel.Z / d.vmax, 0.9, 1.05)
		check(id, "seconds to 80% speed", t10, 1, 9)
		check(id, "bow up, not over", b.cf.LookVector.Y, 0, 0.2)
		check(id, "stays on the water", b.cf.Y - r.rideHeight, -1.5, r.draft * 0.8)
		b.lean = 0
		sail(d, r, b, { throttle = 1, steer = 1, brake = 0 }, 5)
		local yaw = -b.w.Y
		check(id, "steers right", yaw, d.turn * 0.3, d.turn * 1.1)
		check(id, "banks without rolling over", b.lean, 0.01, 0.45)
		local rad = b.vel.Magnitude / yaw
		check(id, "turning circle radius", rad, 20, 330)
		sail(d, r, b, { throttle = 1, steer = 0, brake = 0 }, 10)
		local v0, p0 = b.vel.Magnitude, b.cf.Position
		sail(d, r, b, { throttle = 0, steer = 0, brake = 1 }, 8)
		check(id, "stops", b.vel.Magnitude, 0, 6)
		local stop = (b.cf.Position - p0).Magnitude
		check(id, "stopping distance", stop, 10, 330)
		sail(d, r, b, { throttle = -1, steer = 0, brake = 0 }, 8)
		check(id, "goes astern", -b.vel:Dot(b.cf.LookVector) / d.reverse, 0.7, 1.1)
		b.lean = 0
		sail(d, r, b, { throttle = 1, steer = 0.4, brake = 0 }, 20, 1.5)
		check(id, "survives a storm swell", b.cf.UpVector.Y, 0.9, 1)
		_ = v0
		table.insert(rows, string.format("%-10s vmax %3d  80%% in %.1fs  yaw %.2f rad/s  circle %d studs  stop %d studs", id, d.vmax, t10, yaw, rad, stop))
	elseif d.class == "heli" then
		local cf, vel, w, rpm = CF.new(0, 200, 0), V3.zero, V3.zero, 1
		local function run(u, sec, fn)
			local info
			for i = 1, 60 * sec do
				if fn then fn(u) end
				local acc, aa
				acc, aa, rpm, info = Rotor.step(d, { vel = cf:VectorToObjectSpace(vel), omega = w, up = cf:VectorToObjectSpace(V3.yAxis), alt = cf.Y, agl = 200, rpm = rpm }, u, DT)
				w += aa * DT
				vel += (cf:VectorToWorldSpace(acc) - V3.new(0, G, 0)) * DT
				cf = spin(cf, w, DT) + vel * DT
			end
			return info
		end
		run({ collective = 0, pitch = 0, roll = 0, yaw = 0 }, 10)
		check(id, "hover drift", vel.Magnitude, 0, 3)
		run({ collective = 0, pitch = 1, roll = 0, yaw = 0 }, 25)
		local vm = V3.new(vel.X, 0, vel.Z).Magnitude
		check(id, "vmax ratio", vm / d.vmax, 0.75, 1.15)
		run({ collective = 0, pitch = 0, roll = 0, yaw = 0 }, 14)
		run({ collective = 1, pitch = 0, roll = 0, yaw = 0 }, 5)
		check(id, "climb ratio", vel.Y / d.climb, 0.6, 1.1)
		run({ collective = 0, pitch = 0, roll = 0, yaw = 1 }, 4)
		check(id, "yaw rate", -w.Y / d.yaw, 0.7, 1.2)
		run({ collective = 0, pitch = 0, roll = 0, yaw = 0 }, 8)
		run({ collective = -0.2, pitch = 0.4, roll = 0, yaw = 0, engineOn = false }, 6)
		check(id, "autorotation sink", -vel.Y, 8, 75)
		check(id, "autorotation upright", cf.UpVector.Y, 0.8, 1)
		table.insert(rows, string.format("%-9s vmax %4d km/h  autorotation %.0f studs/s", id, vm * 3, -vel.Y))
	else
		local r = Rig.ground(id, d)
		local function sim()
			return { cf = CF.new(0, r.rideHeight + 1, 0), vel = V3.zero, w = V3.zero }
		end
		local function run(b, u, sec, slope, mat)
			local info
			local g = Config.GRAVITY
			local nrm = V3.new(0, math.cos(slope or 0), math.sin(slope or 0)) -- plane rising towards -Z
			for i = 1, HZ * sec do
				local dt = 1 / HZ
				local hits = {}
				local dn = -b.cf.UpVector
				for k, wh in r.wheels do
					local o = b.cf:PointToWorldSpace(wh.pos)
					local t = -o:Dot(nrm) / dn:Dot(nrm)
					if t > 0 and t < wh.r + wh.travel then
						hits[k] = { dist = t, normal = b.cf:VectorToObjectSpace(nrm), material = mat or "Grass" }
					end
				end
				local acc, aa
				acc, aa, info = Ground.step(r.def, r.wheels, hits, { vel = b.cf:VectorToObjectSpace(b.vel), omega = b.w, gravity = g, up = b.cf:VectorToObjectSpace(V3.yAxis) }, u, dt)
				b.w += aa * dt
				b.vel += (b.cf:VectorToWorldSpace(acc) - V3.new(0, g, 0)) * dt
				b.cf = spin(b.cf, b.w, dt) + b.vel * dt
			end
			return info
		end
		local b = sim()
		run(b, { throttle = 0, steer = 0, brake = 0 }, 4)
		check(id, "ride height", b.cf.Y / r.rideHeight, 0.93, 1.07)
		check(id, "settles", b.vel.Magnitude + b.w.Magnitude, 0, 0.6)
		run(b, { throttle = 1, steer = 0, brake = 0 }, 25)
		local vm = b.vel.Magnitude
		check(id, "vmax ratio", vm / d.vmax, 0.72, 1.08)
		check(id, "tracks straight", math.abs(b.cf.LookVector.X), 0, 0.03)
		local z0 = b.cf.Z
		local bb = { cf = b.cf, vel = b.vel, w = b.w }
		run(bb, { throttle = 0, steer = 0, brake = 1 }, 5)
		local stop = math.abs(bb.cf.Z - z0)
		check(id, "stopping distance", stop, 5, 160)
		check(id, "stopped", bb.vel.Magnitude, 0, 1.5)
		run(b, { throttle = 1, steer = 1, brake = 0 }, 4)
		check(id, "full-lock upright", b.cf.UpVector.Y, 0.85, 1)
		local yaw = -b.w.Y
		check(id, "steers right", yaw, 0.12, 2)
		if d.tracked then
			b = sim()
			run(b, { throttle = 0, steer = 0, brake = 0 }, 2)
			run(b, { throttle = 0, steer = 1, brake = 0 }, 3)
			check(id, "pivot rate", -b.w.Y / d.turn, 0.6, 1.2)
			check(id, "pivot drift", V3.new(b.cf.X, 0, b.cf.Z).Magnitude, 0, 8)
		end
		b = sim()
		b.cf = CF.Angles(math.rad(25), 0, 0) + V3.new(0, r.rideHeight + 2, 0)
		run(b, { throttle = 0, steer = 0, brake = 1 }, 2, math.rad(25))
		local p = b.cf.Position
		run(b, { throttle = 0, steer = 0, brake = 1 }, 4, math.rad(25))
		check(id, "holds 25 deg slope", (b.cf.Position - p).Magnitude, 0, 5)
		run(b, { throttle = 1, steer = 0, brake = 0 }, 5, math.rad(25))
		check(id, "climbs 25 deg slope", b.vel.Y, 2, 60)
		table.insert(rows, string.format("%-10s vmax %3d km/h  stop %3d studs  yaw %.2f rad/s", id, vm * 1.2, stop, yaw))
	end
end
for _, r in rows do print(r) end
print(if fails == 0 then `PHYSICS OK ({#rows} vehicles)` else `{fails} physics failures`)
process.exit(if fails == 0 then 0 else 1)
