--!nonstrict
-- Derives physics rigs (wheel mounts, inertia, collision hull) from the visual models,
-- so what you see and what collides always agree.
local Config = require(script.Parent.Parent.Config)
local RigData = require(script.Parent.RigData) -- measured from the models by tools/bake-rigs
local S = Config.STUDS_PER_M
local Rig = {}
local cache = {}

local function v3(p)
	return Vector3.new(p.x, p.y, p.z)
end

-- hull boxes in metres: {centre, size}
local HULLS = {
	jet = function(b)
		local L = b.z1 - b.z0
		return { { Vector3.new(0, 0, b.z0 + L * 0.5), Vector3.new(1.5, 1.4, L * 0.96) }, { Vector3.new(0, -0.2, b.z0 + L * 0.62), Vector3.new(4.4, 1.1, L * 0.42) }, { Vector3.new(0, 0, b.z0 + L * 0.6), Vector3.new(b.w * 1.8, 0.25, 3.2) }, { Vector3.new(0, 1.5, b.z1 - 5), Vector3.new(4.4, 2.6, 2) } }
	end,
	heli = function(b)
		local L = b.z1 - b.z0
		return { { Vector3.new(0, 0.1, b.z0 + L * 0.27), Vector3.new(2, 2.2, L * 0.52) }, { Vector3.new(0, 0.6, b.z0 + L * 0.74), Vector3.new(0.7, 0.8, L * 0.5) }, { Vector3.new(0, -0.1, b.z0 + L * 0.36), Vector3.new(b.w * 1.7, 0.3, 1.4) } }
	end,
}

function Rig.ground(id, d)
	local r = cache[id]
	if r then
		return r
	end
	local m = RigData[id]
	local wheels, zs = {}, {}
	local sumY = 0
	local travel = (if d.tracked then 0.36 else 0.42) * S
	local comY = (if d.class == "car" then 0.75 elseif d.tracked then 0.85 else 0.95) * S
	for name, n in m.nodes do
		local side, idx = string.match(name, "^wheel([LR])(%d+)$")
		if side then
			local p = v3(n.pivot) * S
			local rad = p.Y -- wheel centre height above ground = rolling radius
			table.insert(wheels, { name = name, side = if side == "L" then -1 else 1, idx = tonumber(idx), r = rad, travel = travel, z = p.Z, x = p.X, load = 0 })
			table.insert(zs, p.Z)
			sumY += rad
		end
	end
	table.sort(wheels, function(a, b)
		return a.name < b.name
	end)
	local zmin, zmax = math.min(table.unpack(zs)), math.max(table.unpack(zs))
	local mid = 0
	for _, z in zs do
		mid += z / #zs
	end
	for _, w in wheels do
		-- at rest (40% compression) the contact sits exactly at model y=0
		w.pos = Vector3.new(w.x, w.r + travel * 0.6 - comY, w.z - mid)
		w.halfTrack = math.abs(w.x)
		-- front axles steer; on 8x8s the second axle steers less
		local rel = (w.z - zmin) / (zmax - zmin)
		w.steer = if rel < 0.1 then 1 elseif #zs >= 8 and rel < 0.45 then 0.62 else 0
	end
	local b = m.bounds
	local L, W, H = (b.z1 - b.z0) * S, b.w * 2 * S, 2 * S
	if d.tracked then
		L = (zmax - zmin) * 1.4
	end
	local def = table.clone(d)
	def.inertia = Vector3.new((L * L + H * H) / 12, (L * L + W * W) / 12, (W * W + H * H) / 12)
	local hull = {}
	local top = (d.turretY or 1.9) * S
	local width = b.w * 2 * S * 0.94
	local zlen = if d.tracked then (zmax - zmin) + 2.0 * S else (b.z1 - b.z0) * S * 0.96
	local low = 0.62 * S
	table.insert(hull, { Vector3.new(0, (low + top) / 2 - comY, 0), Vector3.new(width, top - low, zlen) })
	if d.turretY and d.class ~= "car" then
		local t = m.nodes.turret.pivot
		table.insert(hull, { Vector3.new(0, top + 0.33 * S - comY, t.z * S - mid), Vector3.new(2.3 * S, 0.66 * S, 2.6 * S) })
	elseif d.class == "car" and not d.turretY then
		table.insert(hull, { Vector3.new(0, 2.5 * S - comY, 0), Vector3.new(width, 1.2 * S, zlen * 0.92) })
	end
	r = { wheels = wheels, def = def, hull = hull, offset = Vector3.new(0, -comY, -mid), rideHeight = comY, model = m }
	cache[id] = r
	return r
end

function Rig.air(id, d)
	local r = cache[id]
	if r then
		return r
	end
	local m = RigData[id]
	local hull = {}
	for _, h in HULLS[d.class](m.bounds) do
		table.insert(hull, { h[1] * S, h[2] * S })
	end
	-- landing gear contact points
	local wheels = {}
	local minY = 0
	for name, n in m.nodes do
		if string.match(name, "^gear[NLR]$") or string.match(name, "^wheel[NLR]$") then
			for mat, g in n.meshes do
				if mat == "rubber" then
					local p = n.pivot
					local low = p.y + g.min.y
					local cx = p.x + (g.min.x + g.max.x) / 2
					local cz = p.z + (g.min.z + g.max.z) / 2
					minY = math.min(minY, low)
					table.insert(wheels, { name = name, x = cx * S, z = cz * S, low = low * S, nose = string.sub(name, -1) == "N" })
				end
			end
		end
	end
	table.sort(wheels, function(a, b)
		return a.name < b.name
	end)
	local travel = 0.45 * S
	for _, w in wheels do
		w.r, w.travel = 0.5 * S, travel
		w.pos = Vector3.new(w.x, w.low + w.r + travel * 0.6, w.z)
	end
	r = { wheels = wheels, def = d, hull = hull, offset = Vector3.zero, rideHeight = -minY * S, model = m }
	cache[id] = r
	return r
end

function Rig.get(id, d)
	return if d.air then Rig.air(id, d) else Rig.ground(id, d)
end

return Rig
