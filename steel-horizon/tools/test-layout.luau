-- Towns: no building stands on a road or inside another one, and maps stay within the part budget.
local process, Vector3 = require("@lune/process"), require("@lune/roblox").Vector3
local L = require("./env")
local World, Layout, Maps = L.require("src/shared/World/World"), L.require("src/shared/World/Layout"), L.require("src/shared/Defs/Maps")
local SKIP = { ["Road sign"] = true, Checkpoint = true, Wreck = true, Bridge = true, ["Lamp post"] = true, Pylon = true }
local BUDGET = 20000
local fails = 0
local function bad(...)
	fails += 1
	print("  FAIL", ...)
end
for _, id in (if #process.args > 0 then process.args else Maps.FIELDS) do
	local w = World.new(id)
	local out = Layout.build(w)
	local boxes, parts, buildings = {}, 0, 0
	for _, s in out.structures do
		parts += #s.shape.parts
		if SKIP[s.shape.name] then
			continue
		end
		local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
		for _, p in s.shape.parts do
			if (p.kind == "wall" or p.kind == "fuel" or p.kind == "solid") and p.size.Y > 1.2 and p.cf.Y - p.size.Y / 2 < 9 then
				for a = -1, 1, 2 do
					for b = -1, 1, 2 do
						local q = p.cf * Vector3.new(p.size.X / 2 * a, 0, p.size.Z / 2 * b)
						x0, x1, z0, z1 = math.min(x0, q.X), math.max(x1, q.X), math.min(z0, q.Z), math.max(z1, q.Z)
					end
				end
			end
		end
		if x1 > x0 and x1 - x0 < 200 then
			table.insert(boxes, { s = s, x0 = x0, x1 = x1, z0 = z0, z1 = z1, c = s.cf * Vector3.new((x0 + x1) / 2, 0, (z0 + z1) / 2) })
			if x1 - x0 > 12 and z1 - z0 > 10 then
				buildings += 1
			end
		end
	end
	local function where(b)
		return string.format("%s at %d, %d", b.s.shape.name, b.c.X, b.c.Z)
	end
	-- a grid of points over each ground plan
	local function covers(b, hit)
		for i = 0, 4 do
			for j = 0, 4 do
				if hit(b.s.cf * Vector3.new(b.x0 + (b.x1 - b.x0) * i / 4, 0, b.z0 + (b.z1 - b.z0) * j / 4)) then
					return true
				end
			end
		end
		return false
	end
	for i, b in boxes do
		if covers(b, function(q)
			local o = w.overlay[math.floor(q.X / 4 + 0.5) * 65536 + math.floor(q.Z / 4 + 0.5)]
			return o and o[3] < 15
		end) then
			bad(id, "on the road:", where(b))
		end
		for j = 1, i - 1 do
			local o = boxes[j]
			local function deep(a, c)
				return covers(a, function(q)
					local p = c.s.cf:PointToObjectSpace(q)
					return p.X > c.x0 + 2 and p.X < c.x1 - 2 and p.Z > c.z0 + 2 and p.Z < c.z1 - 2
				end)
			end
			if math.abs(b.c.X - o.c.X) < 180 and math.abs(b.c.Z - o.c.Z) < 180 and (deep(b, o) or deep(o, b)) then
				bad(id, "inside each other:", where(b), "and", where(o))
			end
		end
	end
	if parts > BUDGET then
		bad(id, "too many parts", parts)
	end
	print(string.format("%-12s %4d structures, %3d of them buildings, %5d parts", id, #out.structures, buildings, parts))
end
print(if fails == 0 then "LAYOUT OK" else `{fails} layout failures`)
process.exit(math.min(fails, 1))
