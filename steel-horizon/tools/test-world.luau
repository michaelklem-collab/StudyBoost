-- Samples every map: pads flat, roads drivable, spawns above water, scatter sane.
local fs, process, serde = require("@lune/fs"), require("@lune/process"), require("@lune/serde")
local L = require("./env")
local World = L.require("src/shared/World/World")
local Maps = L.require("src/shared/Defs/Maps")
local fails = 0
local function bad(...) fails += 1 print("  FAIL", ...) end
local out = process.env.OUT
for _, id in (if #process.args > 0 then process.args else Maps.ORDER) do
	local t0 = os.clock()
	local w = World.new(id)
	local t1 = os.clock()
	for _, b in w.def.bases do
		for dx = -900, 900, 150 do
			for dz = -400, 400, 100 do
				local h = w:height(b.x + dx, b.z + dz)
				if math.abs(h - b.y) > 0.5 then bad(id, "base not flat", b.team, dx, dz, h) end
			end
		end
		if b.y < w.sea + 6 then bad(id, "base under water") end
	end
	local worst = 0
	for _, r in w.roads do
		for i = 2, #r do
			local len = math.sqrt((r[i][1] - r[i - 1][1]) ^ 2 + (r[i][2] - r[i - 1][2]) ^ 2)
			worst = math.max(worst, math.abs(r[i][3] - r[i - 1][3]) / math.max(len, 1))
		end
	end
	if worst > 0.5 then bad(id, "road grade", worst) end
	for _, z in w.def.zones do
		local h = w:height(z.x, z.z)
		if z.kind ~= "bridge" and h < w.sea + 3 then bad(id, "zone under water", z.id, h) end
	end
	local trees, lo, hi = 0, 1e9, -1e9
	for cx = -20, 19 do for cz = -20, 19, 4 do trees += #w:scatter(cx, cz) end end
	local n = 512
	local buf = buffer.create(n * n * 4)
	for i = 0, n - 1 do for j = 0, n - 1 do
		local h = w:height((i + 0.5) / n * 10240 - 5120, (j + 0.5) / n * 10240 - 5120)
		lo, hi = math.min(lo, h), math.max(hi, h)
		buffer.writef32(buf, (j * n + i) * 4, h)
	end end
	if out then fs.writeFile(`{out}/map-{id}.h`, buf) end
	print(string.format("%-12s init %.2fs  relief %4d..%4d  max grade %.2f  trees ~%d  (262k heights %.2fs)", id, t1 - t0, lo, hi, worst, trees * 4, os.clock() - t1))
end
print(if fails == 0 then "WORLD OK" else `{fails} world failures`)
process.exit(math.min(fails, 1))
