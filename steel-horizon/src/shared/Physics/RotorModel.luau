--!nonstrict
--!native
-- Helicopter dynamics: tilting thrust disc with inflow, translational lift, ground
-- effect, vortex ring state, retreating-blade limit and autorotation.
local Config = require(script.Parent.Parent.Config)
local R = {}
local clamp, max, min = math.clamp, math.max, math.min
local G = Config.AIR_GRAVITY

-- s: {vel (local), omega (local), up (world up in body frame), alt, agl, rpm 0..1}
-- u: {collective -1..1, pitch, roll, yaw (-1..1), damage}
-- Returns accel (no gravity), angular accel, new rotor rpm, info
function R.step(d, s, u, dt)
	local dmg = u.damage or { engine = 1, tail = 1, rotor = 1 }
	local v = s.vel
	local speed = v.Magnitude
	local up = s.up
	local horiz = Vector3.new(v.X, 0, v.Z).Magnitude

	-- rotor speed: engine drives it, descending flow keeps it alive in autorotation
	local power = if u.engineOn == false then 0 else dmg.engine
	local target = if power > 0.12 then 1 else clamp(0.35 + max(-v.Y, 0) / 60, 0, 0.82) - max(u.collective, 0) * 0.5
	local rate = if power > 0.12 then 0.3 else 0.35
	local rpm = clamp(s.rpm + clamp(target - s.rpm, -rate * dt * 2, rate * dt), 0, 1)
	local rr = rpm * rpm * dmg.rotor

	-- collective holds hover at 0 and commands climb rate through thrust
	local tiltComp = 1 / max(up.Y, 0.55)
	local climbWant = u.collective * d.climb
	local vUp = v:Dot(up)
	local base = G * min(tiltComp, 1.5) + clamp((climbWant - vUp) * 1.5, -G * 0.92, G * (d.lift - 1))
	local etl = 1 + 0.16 * clamp((horiz - 12) / 30, 0, 1) -- translational lift
	local ige = 1 + 0.22 * clamp(1 - s.agl / 26, 0, 1) -- ground effect
	local thrust = clamp(base, 0, d.lift * G * etl * ige * (0.5 + 0.5 * power)) * rr * (0.35 + 0.65 * math.exp(-max(s.alt, 0) / Config.RHO_SCALE))
	-- vortex ring: fast vertical descent under power with little forward speed
	local vrs = clamp((-vUp - 26) / 16, 0, 1) * clamp(1 - horiz / 24, 0, 1) * clamp(power * 2, 0, 1)
	thrust *= 1 - 0.55 * vrs
	-- blade flap tips the disc back with speed
	local flap = clamp(-v.Z / d.vmax, -1, 1.2)
	local acc = Vector3.new(0, thrust, thrust * 0.05 * flap)
	-- parasite drag tuned so full tilt levels off at vmax
	local maxTilt = math.rad(d.tilt)
	local cd = G * math.tan(maxTilt) / (d.vmax * d.vmax)
	acc -= Vector3.new(v.X * (cd * speed * 2.4 + 0.1), v.Y * cd * speed * 1.5, v.Z * cd * speed)
	-- retreating blade stall: roll-off beyond vmax
	local rbs = clamp((-v.Z / d.vmax - 1.08) * 4, 0, 1)

	-- attitude command, attitude hold --------------------------------------
	local wantPitch = -u.pitch * maxTilt -- stick forward (+pitch input) = nose down
	local wantRoll = u.roll * maxTilt * 1.25
	local curPitch = math.asin(clamp(-up.Z, -1, 1)) -- nose up positive
	local curRoll = math.atan2(-up.X, up.Y) -- right side down positive
	local w = s.omega
	local a = d.agility * (0.15 + 0.85 * rr)
	local wx = (clamp((wantPitch - curPitch) * 3.4, -1.7, 1.7) - w.X) * 5.2 * a
	local wz = (-clamp((wantRoll - curRoll) * 3.6, -2.2, 2.2) - w.Z) * 5.6 * a
	local tail = dmg.tail * (if d.coaxial then 1 else clamp(rr * 1.1, 0, 1))
	local yawRate = -u.yaw * d.yaw * clamp(1.15 - horiz / (d.vmax * 1.5), 0.35, 1)
	-- fuselage weathervanes and coordinates the turn at speed
	local coord = clamp(horiz / 45, 0, 1)
	yawRate += -curRoll * coord * 0.62
	local beta = if speed > 8 then clamp(v.X / speed, -1, 1) else 0
	local wy = (yawRate - w.Y) * 4 * tail - beta * coord * 2.2
	if not d.coaxial then
		wy += (1 - tail) * (3.4 * power * rr - w.Y * 0.8) -- torque reaction when the tail rotor is gone
	end
	if vrs > 0 then
		wx += math.noise(os.clock() * 3, 1.1) * 5 * vrs
		wz += math.noise(os.clock() * 3, 7.7) * 5 * vrs
	end
	wz += rbs * 2.2
	return acc, Vector3.new(wx, wy, wz), rpm, { thrust = thrust, vrs = vrs, speed = speed, g = thrust / G, etl = etl > 1.02, overspeed = rbs > 0 }
end

-- Point-to-fly: desired world direction -> cyclic/yaw
function R.steer(cf, aim)
	local l = cf:VectorToObjectSpace(aim)
	local yawErr = math.atan2(l.X, -l.Z)
	return clamp(yawErr * 2.2, -1, 1)
end

return R
