--!nonstrict
--!native
--!optimize 2
-- Fixed-wing dynamics as a pure function: state in, accelerations out.
-- All vectors are in the aircraft frame (-Z forward, +Y up). The controller is a
-- rate-command fly-by-wire with alpha and G limiters, like the real Flankers.
local Config = require(script.Parent.Parent.Config)
local F = {}
local clamp, exp, abs, sin, cos, atan2, max, min = math.clamp, math.exp, math.abs, math.sin, math.cos, math.atan2, math.max, math.min
local G = Config.AIR_GRAVITY

function F.density(alt: number): number
	return exp(-max(alt, 0) / Config.RHO_SCALE)
end

-- lift curve normalised so CL(alphaMax) = 1, with a soft vortex-lift stall
function F.cl(a: number, amax: number): number
	local s = if a < 0 then -1 else 1
	local x = abs(a) / amax
	if x <= 1 then
		return s * x * (1.14 - 0.14 * x * x)
	end
	local fall = exp(-(x - 1) * 1.7)
	return s * (fall + (1 - fall) * 0.62 * sin(min(2 * abs(a), math.pi)) / max(sin(min(2 * amax, 1.57)), 0.3))
end

-- d: vehicle def, s: {alt, vel=local velocity, omega=local angular velocity, upY = body-up . world-up,
--     gravity = local-frame unit gravity}, u: {pitch, roll, yaw, throttle, gear, flaps, brake, limiter, damage}
-- returns linear accel (without gravity), angular accel, info
function F.step(d, s, u)
	local v = s.vel
	local fwd = -v.Z
	local speed = max(v.Magnitude, 0.01)
	local rho = F.density(s.alt)
	local mach = speed / Config.SOUND_SPEED
	local alpha = if speed > 6 then atan2(-v.Y, max(fwd, 0.1)) else 0
	if fwd < 0 and speed > 6 then
		alpha = atan2(-v.Y, fwd)
	end
	local beta = if speed > 6 then math.asin(clamp(v.X / speed, -1, 1)) else 0
	local dmg = u.damage or { wingL = 1, wingR = 1, tail = 1, engine = 1 }
	local amax = math.rad(d.alpha)
	local flaps = u.flaps or 0
	local q = rho * (speed / d.vc) ^ 2 -- 1.0 at corner speed, sea level

	-- lift: q=1 at CLmax gives gmax
	local wing = (dmg.wingL + dmg.wingR) * 0.5
	local cl = F.cl(alpha + flaps * 0.10, amax) * (1 + flaps * 0.35) * wing
	if mach > 0.95 then
		cl *= 1 - clamp((mach - 0.95) * 0.35, 0, 0.35)
	end
	local lift = q * cl * d.gmax * G

	-- drag: parasite calibrated from vmax, induced, wave, airbrake, gear
	local qv = (d.vmax / d.vc) ^ 2 * F.density(600)
	local kInd = d.wet * 1.75 -- sustained turn sits near 70% of the lift limit
	local cd0 = (d.wet * 0.98 - kInd * 0.004) / qv
	local wave = if mach > 0.92 then 1 + 0.25 * clamp((mach - 0.92) / 0.2, 0, 1) else 1
	local norm = 1 + 0.25 * clamp((d.vmax / Config.SOUND_SPEED - 0.92) / 0.2, 0, 1)
	local cd = cd0 * wave / norm + (u.gear or 0) * cd0 * 1.7 + (u.brake or 0) * cd0 * 5 + flaps * cd0 * 1.4
	cd += (1 - wing) * cd0 * 3
	local sep = clamp((abs(alpha) - amax) / 0.5, 0, 1)
	local drag = q * (cd + kInd * cl * cl) + q * sep * 62 * sin(min(abs(alpha), 1.57)) ^ 2
	local side = -q * beta * 95 -- fuselage and fin side force

	-- thrust
	local thr = clamp(u.throttle, 0, 1.1)
	local burner = clamp((thr - 1) / 0.1, 0, 1)
	local lapse = 0.55 + 0.45 * rho
	local ram = 1 + 0.12 * clamp(mach - 0.4, 0, 1)
	local thrust = (d.dry * min(thr, 1) ^ 1.25 + (d.wet - d.dry) * burner) * lapse * ram * dmg.engine

	-- wind axes back to body axes
	local ca, sa = cos(alpha), sin(alpha)
	local dir = v / speed
	local ax = side
	local ay = lift * ca
	local az = -lift * sa
	local acc = Vector3.new(ax, ay, az) - dir * drag

	-- thrust vectoring tilts the exhaust when commanded
	local tilt = (d.tvc or 0) * 0.26 * clamp(u.pitch, -1, 1)
	acc += Vector3.new(0, -sin(tilt) * thrust * 0.4, -cos(tilt) * thrust)

	-- control law ---------------------------------------------------------
	local auth = clamp(q * 1.6, 0, 1) * dmg.tail
	local tv = (d.tvc or 0) * min(thr, 1) * dmg.engine
	local pitchAuth = clamp(auth + tv * 0.45, 0, 1) * (0.35 + 0.65 * min(dmg.wingL, dmg.wingR))
	local gNow = lift / G
	local super = u.limiter == false
	local want = clamp(u.pitch, -1, 1)
	-- rate available: G-limited when fast, alpha-limited when slow
	local vrate = d.gmax * G / max(speed, 40)
	local pr = want * min(d.pitch, vrate * 1.05 + 0.12) * pitchAuth
	if not super then
		local hi = clamp((amax - alpha) / (amax * 0.2), -0.6, 1)
		local lo = clamp((alpha + amax * 0.5) / (amax * 0.3), -0.6, 1)
		if pr > 0 then
			pr = pr * max(hi, 0) + min(hi, 0) * 0.8
			local gm = clamp((d.gmax * 1.02 - gNow) / 1.4, 0, 1)
			pr *= if q > 1 then max(gm, 0.0) + (1 - gm) * min(vrate / d.pitch, 1) * 0.9 else 1
		else
			pr = pr * max(lo, 0) - min(lo, 0) * 0.8
			pr *= 0.6
		end
	else
		pr = want * (d.pitch * (1 + tv * 0.9)) * clamp(pitchAuth + 0.25, 0, 1)
	end
	-- gravity-compensated 1 g trim, fading out as the stick is deflected
	if not super and q > 0.12 then
		local need = clamp(s.upY, -1, 1) * G
		pr += clamp((need - lift) / max(speed, 60), -0.12, 0.12) * (1 - abs(want)) ^ 2
	end
	local stall = clamp((alpha / amax - 1.02) * 3, 0, 1)
	local rr = clamp(u.roll, -1, 1) * d.roll * clamp(q * 2.2, 0, 1) * (1 - 0.65 * stall) * min(dmg.wingL, dmg.wingR) ^ 0.5
	local yr = clamp(u.yaw, -1, 1) * d.yaw * clamp(auth + tv * 0.3, 0, 1)

	local w = s.omega
	-- weathercock and adverse-yaw coordination
	local weather = -beta * clamp(q * 5, 0, 5) * dmg.tail
	local kp, kr, ky = 7 * (0.25 + 0.75 * pitchAuth), 7.5 * (0.2 + 0.8 * clamp(q * 2, 0, 1)), 4
	local wx = (pr - w.X) * kp
	local wz = (-rr - w.Z) * kr
	local wy = (-yr - w.Y) * ky * (0.15 + 0.85 * auth) + weather
	-- stall: nose drops, wing rocks
	if stall > 0 and not super then
		wx -= stall * 1.4 * clamp(1 - tv, 0.2, 1)
		wz += stall * sin(os.clock() * 5.1) * 1.6
	end
	-- ballistic nose-down when there is no air over the tail
	if q < 0.06 and speed > 20 then
		wx -= (0.06 - q) * 6 * (1 - tv * 0.7)
	end
	-- asymmetric wing damage rolls towards the missing lift
	local asym = dmg.wingL - dmg.wingR
	wz += asym * (1 + 2.4 * asym * asym) * -clamp(q, 0, 1.4) * 5
	-- without a tail nothing holds the nose into the wind: it tucks, tumbles and spins
	local loose = clamp(1 - dmg.tail * 8, 0, 1) * clamp(q, 0.1, 1.4)
	if loose > 0 then
		wx += loose * (clamp(alpha * 5, -1.6, 1.6) - 1.1) * 2.4
		wy += loose * (clamp(beta * 5, -1.5, 1.5) + sin(os.clock() * 1.7) * 0.9) * 2
		wz += loose * sin(os.clock() * 1.1) * 2.2
	end
	return acc, Vector3.new(wx, wy, wz), {
		alpha = alpha, beta = beta, mach = mach, g = (lift * ca + thrust * -sin(tilt) * 0.4) / G, q = q, stall = alpha > amax * 1.04 and speed > 20, burner = burner, thrust = thrust, speed = speed, lift = lift,
	}
end

-- Mouse-aim instructor: turns a desired world direction into stick inputs. AI uses it too.
-- cf: aircraft CFrame, aim: unit world vector
function F.steer(cf, aim, omega, speed, aggressive)
	local l = cf:VectorToObjectSpace(aim)
	local off = math.acos(clamp(-l.Z, -1, 1))
	local pitchErr = atan2(l.Y, -l.Z)
	local yawErr = atan2(l.X, -l.Z)
	local rightY = cf.RightVector.Y
	local upY = cf.UpVector.Y
	local bank = atan2(-rightY, upY) -- positive = right wing down
	-- far off axis: roll the lift vector onto the target; close in: level the wings
	local rollTo = atan2(l.X, l.Y)
	local blend = clamp((off - 0.045) / 0.16, 0, 1)
	local level = clamp(-bank * 0.9, -0.55, 0.55) * (if abs(cf.LookVector.Y) > 0.85 then 0 else 1)
	local turn = clamp(yawErr * 3.2, -1, 1)
	local rollCmd = blend * clamp(rollTo * 1.5, -1, 1) + (1 - blend) * clamp(turn * 0.8 + level, -1, 1)
	rollCmd -= clamp(-omega.Z * 0.13, -0.5, 0.5)
	local aligned = clamp(cos(rollTo) * 1.25 - 0.1, 0, 1)
	local pitchCmd
	if blend > 0.5 then
		pitchCmd = clamp(off * 3.4, 0, 1) * aligned
	else
		pitchCmd = clamp(pitchErr * 5.5, -1, 1)
	end
	pitchCmd -= clamp(omega.X * 0.14, -0.35, 0.35) * (1 - blend)
	return clamp(pitchCmd * (aggressive or 1), -1, 1), clamp(rollCmd, -1, 1), clamp(yawErr * 2.4, -1, 1)
end

return F
