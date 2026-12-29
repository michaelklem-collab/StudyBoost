--!nonstrict
--!native
-- Planing-hull model. Six float points carry the boat on a moving water surface, propellers
-- push at the stern, the rudder only works with water moving past it, and the hull climbs
-- on to the plane and banks into turns. Pure maths, like the other models.
local Bm = {}
local clamp, abs, max, min, sin = math.clamp, math.abs, math.max, math.min, math.sin

-- height of the water above the mean level at a place and time; the same for everybody
function Bm.wave(x: number, z: number, t: number, sea: number): number
	return sea * (sin(x * 0.05 + t * 1.05) * 0.5 + sin(z * 0.062 - t * 0.85) * 0.5 + sin((x + z) * 0.12 + t * 1.8) * 0.22)
end

-- rig: {floats = {Vector3 local at the waterline}, draft (studs), inertia, half = half length}
-- s: {vel, omega (local), up (world up in body frame), depth = {studs each point is under the surface}, gravity}
-- u: {throttle, steer, brake, damage = {engine}, flood 0..1}
function Bm.step(d, rig, s, u, dt: number)
	local g = s.gravity
	local draft = rig.draft
	local acc, ang = Vector3.zero, Vector3.zero
	local up = s.up
	local fwd = -s.vel.Z
	local n = #rig.floats
	local wetAll, wetStern = 0, 0
	local inertia = rig.inertia
	local buoy = 1 - (u.flood or 0)
	for i = 1, n do
		local p = rig.floats[i]
		local under = s.depth[i] + draft -- distance from the keel to the surface
		if under > 0 then
			local wet = clamp(under / draft, 0, 1)
			wetAll += wet / n
			if p.Z > 0 then
				wetStern += wet / 3
			end
			local pv = s.vel + s.omega:Cross(p)
			local rise = pv:Dot(up)
			local f = g / n * min(under / draft, 2.4) * buoy - clamp(rise * wet * 5.2 / n, -g, g)
			acc += up * f
			ang += p:Cross(up * f)
		end
	end
	ang = Vector3.new(ang.X / inertia.X, ang.Y / inertia.Y, ang.Z / inertia.Z)
	wetStern = min(wetStern, 1)
	local eng = u.damage and u.damage.engine or 1
	local thr = clamp(u.throttle, -1, 1)
	-- the water resists the way she moves, not the way the propellers turn: full astern at speed slows her, it is no wall
	local top = if thr < 0 and fwd < 0 then d.reverse else d.vmax
	local ratio = clamp(fwd / d.vmax, -1, 1.4)
	local push = d.power * thr * (0.25 + 0.75 * eng) * (if eng <= 0.02 then 0 else 1) * wetStern
	local drag = d.power * abs(fwd / top) * (fwd / top)
	local coast = fwd * (0.05 + 0.13 * (1 - abs(thr)))
	if abs(thr) > 0.05 then -- terminal speed is where push and drag meet
		coast = if fwd * thr < 0 then coast else 0
	end
	local brake = clamp(u.brake or 0, 0, 1) * clamp(fwd / 4, -1, 1) * d.power * 1.1 * wetStern
	acc += Vector3.new(-s.vel.X * 1.7 * wetAll, 0, -(push - (drag + coast) * wetStern - brake))
	-- rudder bites with flow: way on the boat, plus propeller wash
	local flow = clamp(fwd / (d.vmax * 0.3), -1, 1)
	local bite = (abs(flow) * 0.85 + abs(thr) * wetStern * 0.28) * (if fwd < -1.5 then -1 else 1)
	local tight = 1 - 0.38 * clamp(ratio, 0, 1)
	local want = -clamp(u.steer, -1, 1) * d.turn * bite * tight * wetAll
	ang += Vector3.new(0, (want - s.omega.Y) * 2.4 * max(wetAll, 0.05), 0)
	-- trim: the bow climbs over the hump, then settles as the hull planes; banks into turns
	local stiff = g / draft
	local r = clamp(ratio, 0, 1)
	local plane = d.plane or 0.5
	ang += Vector3.new(stiff * plane * (0.075 * sin(r * math.pi) + 0.035 * r + 0.03 * max(thr, 0)) * wetAll, 0, -clamp(u.steer, -1, 1) * r * r * stiff * 0.13 * plane * wetAll)
	acc += up * (g * 0.3 * plane * r * r * wetAll * buoy)
	ang -= Vector3.new(s.omega.X * 1.3, 0, s.omega.Z * 1.5) * (0.25 + wetAll)
	return acc, ang, { wet = wetAll, plane = r, slip = abs(s.vel.X), compress = nil }
end

return Bm
