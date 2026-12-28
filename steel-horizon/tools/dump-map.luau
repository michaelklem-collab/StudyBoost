-- lune run tools/dump-map.luau <outDir> <map...> : heights + structures for the previewer
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local L = require("./env")
local World = L.require("src/shared/World/World")
local Layout = L.require("src/shared/World/Layout")
local out = process.args[1]
local COL = { Asphalt = { 74, 75, 78 }, Grass = { 98, 118, 62 }, LeafyGrass = { 84, 108, 52 }, Ground = { 118, 102, 76 }, Sand = { 196, 176, 128 }, Snow = { 232, 238, 246 }, Rock = { 112, 108, 102 }, Slate = { 120, 118, 114 }, Sandstone = { 172, 138, 98 }, Mud = { 88, 74, 56 }, Ice = { 170, 200, 220 } }
for i = 2, #process.args do
	local id = process.args[i]
	local w = World.new(id)
	local n = 640
	local span = tonumber(process.env.SPAN or "10240")
	local ox, oz = tonumber(process.env.OX or "0"), tonumber(process.env.OZ or "0")
	local hb, cb = buffer.create(n * n * 4), buffer.create(n * n * 4)
	local st = span / n
	for a = 0, n - 1 do
		for b = 0, n - 1 do
			local x, z = ox - span / 2 + (a + 0.5) * st, oz - span / 2 + (b + 0.5) * st
			local h, pad, road = w:height(x, z)
			local hx, hz = w:height(x + 4, z), w:height(x, z + 4)
			local slope = math.sqrt((hx - h) ^ 2 + (hz - h) ^ 2) / 4
			local c = COL[w:material(x, z, h, slope, pad, road)]
			local k = (b * n + a) * 4
			buffer.writef32(hb, k, h)
			for q = 1, 3 do buffer.writeu8(cb, k + q - 1, c[q]) end
			buffer.writeu8(cb, k + 3, 255)
		end
	end
	fs.writeFile(`{out}/map-{id}.h`, hb)
	fs.writeFile(`{out}/map-{id}.c`, cb)
	local lay = Layout.build(w)
	local parts, count = {}, 0
	for _, s in lay.structures do
		for _, p in s.shape.parts do
			local cf = s.cf * p.cf
			count += 1
			table.insert(parts, { m = { cf:GetComponents() }, s = { p.size.X, p.size.Y, p.size.Z }, c = p.color, k = p.kind, h = p.shape })
		end
	end
	local trees = {}
	for cx = math.floor((ox - span / 2) / 256), math.floor((ox + span / 2) / 256) do
		for cz = math.floor((oz - span / 2) / 256), math.floor((oz + span / 2) / 256) do
			for _, t in w:scatter(cx, cz) do table.insert(trees, { math.floor(t.x), math.floor(t.y), math.floor(t.z), t.s, t.kind }) end
		end
	end
	fs.writeFile(`{out}/map-{id}.json`, serde.encode("json", { sea = w.sea, span = span, ox = ox, oz = oz, n = n, parts = parts, trees = trees }))
	print(id, #lay.structures, "structures", count, "parts", #trees, "trees")
end
