--!nonstrict
-- Shared detail pieces: wheels, landing gear, cockpits, missiles, guns, crew.
local Mesh = require(script.Parent.Parent.Geometry.Mesh)
local V = Mesh.V
local P = {}

function P.tyre(M, c, r, w, hub, segs)
	local hw = w / 2
	M:mat("rubber"):lathe(c - V(hw, 0, 0), V(1, 0, 0), {
		{ 0, r * 0.62 }, { 0.02 * w, r * 0.86 }, { w * 0.16, r * 0.97 }, { w * 0.35, r }, { w * 0.65, r }, { w * 0.84, r * 0.97 }, { w * 0.98, r * 0.86 }, { w, r * 0.62 },
	}, segs or 18, "both")
	M:mat(hub or "metal"):cyl(c - V(hw * 1.04, 0, 0), c + V(hw * 1.04, 0, 0), r * 0.56, r * 0.56, 12)
	M:mat("dark"):cyl(c - V(hw * 1.12, 0, 0), c + V(hw * 1.12, 0, 0), r * 0.2, r * 0.2, 8)
end

-- One retracting leg. foldAxis/foldAngle describe the retraction rotation.
function P.gearLeg(M, name, top, wheel, r, w, o)
	o = o or {}
	M:node(name, top, o.axis or V(1, 0, 0))
	M.nodes[name].gear = o.angle or 95
	M:mat("steel")
	local d = wheel - top
	local mid = top + d * 0.55
	M:cyl(top, mid, 0.1, 0.1, 10):cyl(mid, wheel, 0.065, 0.065, 10)
	M:cyl(top + d * 0.25 + V(0, 0, 0.06), wheel + V(0, 0.28, 0.2), 0.025, 0.025, 6)
	M:cyl(top + V(0, 0, (o.brace or 0.7)), mid, 0.045, 0.045, 8)
	M:mat("lamp"):cyl(mid + V(0, 0.05, -0.11), mid + V(0, 0.05, -0.17), 0.08, 0.08, 10)
	local offs = { 0 }
	if o.twin then
		offs = { -o.twin, o.twin }
	end
	local zs = { 0 }
	if o.tandem then
		zs = { -o.tandem, o.tandem }
		M:mat("steel"):cyl(wheel - V(0, 0, o.tandem), wheel + V(0, 0, o.tandem), 0.07, 0.07, 8)
	end
	for _, dz in zs do
		for _, dx in offs do
			P.tyre(M, wheel + V((o.side or 0) + dx, 0, dz), r, w, "gearGreen", 16)
		end
	end
	if o.guard then
		M:mat("dark"):box(wheel + V(0, r * 0.7, r * 0.75), V(w * 3, 0.03, r * 0.9))
	end
	M.current = "hull"
end

function P.pilot(M, c, helmet)
	M:node("pilot", V(0, 0, 0))
	M:mat("fabric"):ball(c + V(0, -0.42, 0.06), 0.24, 0.3, 0.16, 10)
	M:mat("fabric"):cyl(c + V(-0.22, -0.32, 0.05), c + V(-0.16, -0.55, -0.3), 0.06, 0.05, 8)
	M:mat("fabric"):cyl(c + V(0.22, -0.32, 0.05), c + V(0.1, -0.55, -0.34), 0.06, 0.05, 8)
	M:mat(helmet or "white"):ball(c + V(0, 0, 0.02), 0.14, 0.16, 0.17, 12)
	M:mat("visor"):ball(c + V(0, 0.015, -0.04), 0.125, 0.1, 0.135, 10)
	M:mat("dark"):cyl(c + V(0, -0.09, -0.12), c + V(0, -0.2, -0.17), 0.05, 0.03, 8)
	M.current = "hull"
end

function P.seat(M, c)
	M:mat("dark"):box(c + V(0, -0.35, 0.28), V(0.5, 1.0, 0.14))
	M:mat("fabric"):box(c + V(0, -0.72, 0.02), V(0.46, 0.12, 0.5))
	M:mat("red"):box(c + V(0, 0.2, 0.28), V(0.34, 0.2, 0.16))
	M:mat("yellow"):box(c + V(0, -0.64, -0.22), V(0.14, 0.05, 0.04))
end

-- Instrument panel in front of an eye point; screens is the MFD count.
function P.panel(M, eye, width, screens, hud)
	local z = eye.z - 0.72
	M:mat("cockpit")
	M:box(V(eye.x, eye.y - 0.44, z), V(width, 0.42, 0.06))
	M:box(V(eye.x, eye.y - 0.21, z - 0.12), V(width, 0.05, 0.34)) -- coaming
	M:mat("dark")
	local sw = width / screens
	for i = 1, screens do
		local x = eye.x - width / 2 + sw * (i - 0.5)
		M:box(V(x, eye.y - 0.42, z + 0.035), V(sw * 0.88, 0.32, 0.03))
	end
	M:mat("screen")
	for i = 1, screens do
		local x = eye.x - width / 2 + sw * (i - 0.5)
		M:box(V(x, eye.y - 0.42, z + 0.052), V(sw * 0.74, 0.26, 0.012))
	end
	M:mark("panel", V(eye.x, eye.y - 0.42, z + 0.062), V(0, 0, 1))
	M.attach.panel.size = { width, 0.36 }
	M:mat("cockpit")
	for _, s in { -1, 1 } do -- side consoles with switch rows
		M:mat("cockpit"):box(V(eye.x + s * width * 0.46, eye.y - 0.58, eye.z - 0.2), V(0.16, 0.2, 0.9))
		M:mat("lampAmber")
		for k = 0, 4 do
			M:box(V(eye.x + s * width * 0.46, eye.y - 0.475, eye.z - 0.5 + k * 0.13), V(0.03, 0.014, 0.03))
		end
	end
	M:mat("dark"):cyl(V(eye.x, eye.y - 0.85, eye.z - 0.34), V(eye.x, eye.y - 0.52, eye.z - 0.38), 0.018, 0.018, 8)
	M:box(V(eye.x, eye.y - 0.49, eye.z - 0.38), V(0.05, 0.12, 0.06))
	if hud then
		M:mat("dark"):box(V(eye.x, eye.y - 0.17, z - 0.06), V(0.22, 0.08, 0.24))
		M:mat("hudGlass"):at(V(eye.x, eye.y - 0.01, z - 0.08), { -28, 0, 0 }, function()
			M:box(V(0, 0, 0), V(0.24, 0.26, 0.008))
		end)
	end
end

-- Air-to-air / air-to-ground stores, nose at -Z.
function P.missile(M, c, len, r, o)
	o = o or {}
	local z0, z1 = c.z - len / 2, c.z + len / 2
	M:mat(o.mat or "missile"):lathe(V(c.x, c.y, z0), V(0, 0, 1), {
		{ 0, 0.004 }, { len * 0.03, r * 0.5 }, { len * 0.08, r * 0.86 }, { len * 0.13, r }, { len * 0.985, r }, { len, r * 0.75 },
	}, 10)
	M:mat(o.nose or "dark"):lathe(V(c.x, c.y, z0 - 0.004), V(0, 0, 1), { { 0, 0.006 }, { len * 0.03, r * 0.54 }, { len * 0.075, r * 0.87 } }, 10)
	M:mat("bandRed"):cyl(V(c.x, c.y, z0 + len * 0.36), V(c.x, c.y, z0 + len * 0.375), r * 1.03, r * 1.03, 10)
	M:mat(o.mat or "missile")
	for i = 0, 3 do
		M:at(V(c.x, c.y, 0), { 0, 0, 45 + i * 90 }, function()
			local s = o.fin or 2.6
			M:foil({ root = V(r * 0.8, 0, z1 - len * 0.16), tip = V(r * s, 0, z1 - len * 0.07), cr = len * 0.15, ct = len * 0.06, t = 0.05 }, 0, 1, 0, 1)
			if o.canard ~= false then
				M:foil({ root = V(r * 0.8, 0, z0 + len * 0.15), tip = V(r * s * 0.8, 0, z0 + len * 0.2), cr = len * 0.07, ct = len * 0.03, t = 0.06 }, 0, 1, 0, 1)
			end
		end)
	end
end

function P.bomb(M, c, len, r, mat)
	local z0 = c.z - len / 2
	M:mat(mat or "bomb"):lathe(V(c.x, c.y, z0), V(0, 0, 1), { { 0, 0.02 }, { len * 0.06, r * 0.6 }, { len * 0.18, r }, { len * 0.62, r }, { len * 0.88, r * 0.55 }, { len, r * 0.45 } }, 12)
	for i = 0, 3 do
		M:at(V(c.x, c.y, 0), { 0, 0, 45 + i * 90 }, function()
			M:foil({ root = V(r * 0.4, 0, z0 + len * 0.76), tip = V(r * 1.25, 0, z0 + len * 0.84), cr = len * 0.24, ct = len * 0.16, t = 0.03 }, 0, 1, 0, 1)
		end)
	end
end

function P.pod(M, c, len, r, tubes) -- rocket pod
	M:mat("podGrey"):lathe(V(c.x, c.y, c.z - len / 2), V(0, 0, 1), { { 0, r * 0.93 }, { 0.05, r }, { len * 0.75, r }, { len, r * 0.6 } }, 16)
	M:mat("black")
	for i = 1, tubes do
		local a = i / tubes * math.pi * 2
		M:cyl(V(c.x + math.cos(a) * r * 0.66, c.y + math.sin(a) * r * 0.66, c.z - len / 2 - 0.012), V(c.x + math.cos(a) * r * 0.66, c.y + math.sin(a) * r * 0.66, c.z - len / 2 + 0.05), r * 0.15, r * 0.15, 8)
	end
	M:cyl(V(c.x, c.y, c.z - len / 2 - 0.012), V(c.x, c.y, c.z - len / 2 + 0.05), r * 0.3, r * 0.3, 8)
end

function P.pylon(M, top, len, h)
	M:mat("body"):foil({ root = top, tip = top + V(0, -h, len * 0.12), cr = len, ct = len * 0.8, t = 0.07, n = V(1, 0, 0) }, 0, 1, 0, 1)
end

function P.tank(M, c, len, r)
	M:mat("body"):lathe(V(c.x, c.y, c.z - len / 2), V(0, 0, 1), { { 0, 0.01 }, { len * 0.06, r * 0.45 }, { len * 0.18, r * 0.85 }, { len * 0.32, r }, { len * 0.65, r }, { len * 0.85, r * 0.7 }, { len, 0.03 } }, 14)
end

function P.gunBarrel(M, a, b, r, o)
	o = o or {}
	local d = b - a
	M:mat(o.mat or "gunmetal"):cyl(a, b, r, r * 0.92, o.segs or 14, "both")
	if o.evac then
		M:cyl(a + d * (o.evac - 0.055), a + d * (o.evac + 0.055), r * 1.55, r * 1.55, 14)
	end
	if o.sleeve then
		for i = 0, 3 do
			local s = 0.06 + i * 0.13
			M:cyl(a + d * s, a + d * (s + 0.115), r * 1.22, r * 1.22, 14)
		end
	end
	if o.brake then
		M:cyl(b - vector.normalize(d) * o.brake, b, r * 1.7, r * 1.7, 10)
	end
	M:mat("black"):cyl(b - vector.normalize(d) * 0.01, b + vector.normalize(d) * 0.004, r * 0.66, r * 0.66, 10)
end

-- Glazed canopy over stations {z, baseY, halfWidth, height}; frames are bow positions.
-- expo < 1 gives flat-panel glazing, 0.9 a blown bubble.
function P.canopy(M, stations, frames, expo, rails)
	expo = expo or 0.9
	local n = M:segs(16)
	local glass = {}
	for _, s in Mesh.stations(stations, 0.35 / M.detail) do
		local r = {}
		for i = 0, n do
			local t = i / n * math.pi
			local c = math.cos(t)
			r[i + 1] = V(s[8] + (if c >= 0 then 1 else -1) * math.abs(c) ^ (expo + 0.1) * s[3], s[2] + math.sin(t) ^ expo * s[4], s[1])
		end
		table.insert(glass, r)
	end
	M:mat("glass"):loft(glass, "none", true)
	M:mat("body")
	for _, z in frames do
		for i = 1, #glass - 1 do
			local a, b = glass[i][1].z, glass[i + 1][1].z
			if z >= a and z < b then
				local t = (z - a) / (b - a)
				local function bow(off, g)
					local r = {}
					for j = 1, n + 1 do
						local p = glass[i][j] + (glass[i + 1][j] - glass[i][j]) * t
						local base = V((glass[i][1].x + glass[i][n + 1].x) / 2, glass[i][1].y, p.z)
						r[j] = base + (p - base) * g + V(0, 0, off)
					end
					return r
				end
				M:loft({ bow(-0.045, 0.97), bow(-0.045, 1.025), bow(0.045, 1.025), bow(0.045, 0.97), bow(-0.045, 0.97) }, "none", true)
			end
		end
	end
	for _, j in rails or {} do -- longitudinal mullions at arc index fraction j
		local k = 1 + math.floor(j * n + 0.5)
		for i = 1, #glass - 1 do
			M:cyl(glass[i][k], glass[i + 1][k], 0.028, 0.028, 5)
		end
	end
	M.current = "hull"
end

return P
