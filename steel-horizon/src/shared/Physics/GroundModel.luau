--!nonstrict
--!native
-- Raycast-suspension ground vehicle: spring/damper per wheel, a tyre/track slip model
-- with a friction circle, skid steering for tracks and Ackermann for wheels.
local Gm = {}
local clamp, abs, max, min = math.clamp, math.abs, math.max, math.min

local GRIP = {
	Asphalt = { 1.0, 0.012 }, Concrete = { 1.0, 0.012 }, Grass = { 0.78, 0.045 }, LeafyGrass = { 0.76, 0.05 }, Ground = { 0.76, 0.05 }, Mud = { 0.55, 0.13 }, Sand = { 0.62, 0.1 },
	Snow = { 0.45, 0.085 }, Ice = { 0.18, 0.01 }, Glacier = { 0.22, 0.02 }, Rock = { 0.88, 0.03 }, Slate = { 0.88, 0.03 }, Sandstone = { 0.85, 0.04 }, Water = { 0.1, 0.2 },
}
Gm.GRIP = GRIP

-- wheels: {{pos=local mount, r=radius, travel, side=-1|1, steer=0..1, prev=compression}...}
-- hits: per wheel nil or {dist, normal (local), material name}
-- s: {vel, omega (local), up (world up in body frame), gravity, wet}
-- u: {throttle -1..1, steer -1..1, brake 0..1, damage={engine, trackL, trackR}}
function Gm.step(d, wheels, hits, s, u, dt)
	local acc, ang = Vector3.zero, Vector3.zero
	local n = #wheels
	local g = s.gravity
	local fwd = -s.vel.Z
	local dmg = u.damage or { engine = 1, trackL = 1, trackR = 1 }
	local contacts = 0
	local inertia = d.inertia -- squared radii of gyration per axis (studs^2)
	local throttle = clamp(u.throttle, -1, 1)
	local braking = u.brake or 0
	if throttle * fwd < 0 and abs(fwd) > 3 then
		braking = max(braking, abs(throttle))
		throttle = 0
	end
	local vmax = if fwd >= -0.5 and throttle >= 0 then d.vmax else d.reverse
	local slipSum, slipLat = 0, 0
	local info = { compress = {}, contact = {}, speedL = 0, speedR = 0 }
	local rough = 0
	for i = 1, n do
		local w, h = wheels[i], hits[i]
		local comp = 0
		if h then
			local sunk = (w.r + w.travel - h.dist) / w.travel
			comp = clamp(sunk, 0, 1.6)
			contacts += 1
			local grip = GRIP[h.material] or GRIP.Ground
			local mu = grip[1] * (if s.wet then 0.82 else 1) * (if d.tracked then 1.12 else 1)
			rough += grip[2]
			-- spring: static ride height at 40% travel
			local k = g / n / 0.4
			local rate = (comp - (w.prev or comp)) / dt
			local at = w.pos - Vector3.new(0, w.travel + w.r - min(comp, 1) * w.travel, 0)
			local nl = h.normal
			local load = max(0, k * min(comp, 1.15) + clamp(rate * g / n * 0.16, -k * 0.5, k * 1.6))
			local vn = (s.vel + s.omega:Cross(at)):Dot(nl)
			if sunk > 1 then -- bump stop: swallows the blow and eases the hull back out
				load += clamp((clamp((sunk - 1) * w.travel * 9, 0, 9) - vn) / dt / n * 0.8, 0, k * 12)
			end
			load = min(load, max(0, g + (9 - vn) / dt) / n) -- however hard it hits, it is never thrown
			w.load = load
			-- wheel heading in the ground plane
			local st = 0
			if not d.tracked and w.steer ~= 0 then
				st = -u.steer * math.rad(d.steer) * w.steer * (1 - 0.72 * clamp(abs(fwd) / d.vmax, 0, 1))
			end
			local f = Vector3.new(-math.sin(st), 0, -math.cos(st))
			f = (f - nl * f:Dot(nl)).Unit
			local r = f:Cross(nl)
			local pv = s.vel + s.omega:Cross(at)
			local vf, vr = pv:Dot(f), pv:Dot(r)
			local health = if w.side < 0 then dmg.trackL else dmg.trackR
			-- drive
			local want = throttle
			if d.tracked then -- differential track speeds
				local turn = u.steer * (if fwd < -2 and throttle < 0 then -1 else 1)
				local target = throttle * vmax - w.side * turn * d.turn * w.halfTrack
				local drive = clamp((target - vf) * 1.1, -d.power * 1.5, d.power * 1.5)
				if throttle == 0 and abs(turn) < 0.05 then
					drive = clamp(-vf * 1.6, -d.power * 0.5, d.power * 0.5)
				elseif abs(target) > abs(vf) and target * vf >= 0 then
					local pw = d.power * (0.35 + 0.65 * (1 - clamp(abs(vf) / vmax, 0, 1))) + abs(turn) * d.power * 0.7
					drive = clamp(drive, -pw, pw)
				end
				want = drive * dmg.engine * (if health > 0.05 then 1 else 0)
			else
				local pw = d.power * (1 - clamp(abs(fwd) / vmax, 0, 1) ^ 2) * throttle
				want = pw * dmg.engine
				if throttle == 0 then
					want -= clamp(vf * 0.12, -2.5, 2.5)
				end
			end
			-- low range: the gearbox carries most of the grade when climbing under power
			if throttle ~= 0 and s.up then
				local grade = g * s.up:Dot(f)
				if grade * throttle > 0 then
					want += grade * 0.86 * dmg.engine * (1 - 0.6 * clamp(abs(vf) / vmax, 0, 1))
				end
			end
			if braking > 0 or health <= 0.05 then
				local b = max(braking, if health <= 0.05 then 0.7 else 0)
				-- cancel the slope first (static hold), then bleed off speed
				want = want * (1 - b) + g * (if s.up then s.up:Dot(f) else 0) * b - clamp(vf / dt / 4 / g, -1, 1) * b * g * mu * 0.9
			end
			local fx = want / n - clamp(vf, -1, 1) * grip[2] * load * (if d.tracked then 0.7 else 1)
			-- lateral grip, looser on tracks while pivoting
			local lat = if d.tracked then 0.55 else 1
			local fy = clamp(-vr / dt / n * 0.34, -load * mu * lat * 1.25, load * mu * lat * 1.25)
			-- friction circle
			local lim = load * mu * 1.25
			local m = math.sqrt(fx * fx + fy * fy)
			if m > lim then
				fx, fy = fx * lim / m, fy * lim / m
			end
			slipSum += min(m / max(lim, 0.01), 3)
			slipLat += abs(vr)
			local force = nl * load + f * fx + r * fy
			acc += force
			-- anti-roll: act nearer the centre of mass so hulls lean but stay planted
			local arm = Vector3.new(at.X, at.Y * 0.42, at.Z)
			ang += (nl * load):Cross(arm) * -1 + (f * fx + r * fy):Cross(arm) * -1
			if w.side < 0 then
				info.speedL = vf
			else
				info.speedR = vf
			end
		else
			w.load = 0
		end
		w.prev = comp
		info.compress[i] = min(comp, 1.2)
		info.contact[i] = h ~= nil
	end
	-- commanded yaw for tracks: track differential through ground shear
	if d.tracked and contacts > 0 then
		local both = min(dmg.trackL, dmg.trackR) > 0.05
		local turn = u.steer * (if throttle < 0 and fwd < 1 then -1 else 1)
		local k = contacts / n
		local want = -turn * d.turn * (1 - 0.45 * clamp(abs(fwd) / d.vmax, 0, 1)) * dmg.engine
		if not both then
			want = (if dmg.trackL <= 0.05 then 1 else -1) * clamp(fwd / d.vmax, -1, 1) * 0.6
		end
		ang = Vector3.new(ang.X / inertia.X, (want - s.omega.Y) * 5.5 * k, ang.Z / inertia.Z)
	else
		ang = Vector3.new(ang.X / inertia.X, ang.Y / inertia.Y, ang.Z / inertia.Z)
	end
	ang -= Vector3.new(s.omega.X * 1.6, s.omega.Y * 0.25, s.omega.Z * 1.6)
	-- aerodynamic / drivetrain drag
	acc -= s.vel * (0.0035 * s.vel.Magnitude / max(d.vmax, 1) * d.power * 0.12)
	info.contacts = contacts
	info.slip = if contacts > 0 then slipSum / contacts else 0
	info.skid = if contacts > 0 then slipLat / contacts else 0
	return acc, ang, info
end

return Gm
