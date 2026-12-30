-- The block arenas: both sides get the same, everybody can stand where they start, every place that
-- matters can be walked to, nothing hangs in the air, and the number of parts stays small.
-- lune run tools/test-arena [map...]      DUMP=dir also writes the boxes for a picture
local process, fs, serde, Vector3 = require("@lune/process"), require("@lune/fs"), require("@lune/serde"), require("@lune/roblox").Vector3
local L = require("./env")
local World, Layout, Maps = L.require("src/shared/World/World"), L.require("src/shared/World/Layout"), L.require("src/shared/Defs/Maps")
local Walk, Mesher, Blocks, Grid = L.require("src/shared/Voxel/Walk"), L.require("src/shared/Voxel/Mesher"), L.require("src/shared/Voxel/Blocks"), L.require("src/shared/Voxel/Grid")
local Settings, Support = L.require("src/shared/Voxel/Settings"), L.require("src/shared/Voxel/Support")
local fails = 0
local function check(ok, ...)
	if not ok then
		fails += 1
		print("  FAIL", ...)
	end
end
for _, id in (if #process.args > 0 then process.args else Maps.ARENAS) do
	local t0 = os.clock()
	local w = World.new(id)
	local made = os.clock() - t0
	local lay = Layout.build(w)
	local g, map = w.grid, w.map
	-- the same for both
	for i = 0, g.n // 2 - 1 do
		local x, y, z = g:xyz(i)
		if z < g.sz // 2 then
			local a, b = g:get(x, y, z), g:get(g.sx - 1 - x, y, g.sz - 1 - z)
			a = Blocks.TEAM[a] or a
			a = Blocks.TURN[a] or a
			if a ~= b then
				check(false, id, "halves differ at", x, y, z)
				break
			end
		end
	end
	-- places
	local places = {}
	local function place(name, p)
		check(g:stand(p[1], p[2], p[3]), id, "nobody can stand at", name, table.concat(p, " "), Blocks.LIST[g:get(p[1], p[2], p[3])] and Blocks.LIST[g:get(p[1], p[2], p[3])].Name, "on", (Blocks.LIST[g:get(p[1], p[2] - 1, p[3])] or {}).Name)
		table.insert(places, { name, g:foot(p[1], p[2], p[3]) })
	end
	for k, p in map.zones do
		place("zone " .. k, p)
	end
	for k, p in map.flags do
		place("flag " .. k, p)
	end
	for i, p in map.free do
		place("free " .. i, p)
	end
	local starts = {}
	for side, list in map.spawns do
		check(#list >= 8, id, "only", #list, "starts for", side)
		for i, p in list do
			place("start " .. side .. i, p)
			table.insert(starts, g:foot(p[1], p[2], p[3]))
		end
	end
	local worst, slow = 0, 0
	for s, from in { starts[1], starts[#starts // 2], starts[#starts // 2 + 1], starts[#starts] } do
		for _, q in places do
			local t = os.clock()
			local path, whole, seen = Walk.path(g, from, q[2], 60000)
			slow = math.max(slow, os.clock() - t)
			check(path and whole, id, "no way from start", s, "to", q[1])
			worst = math.max(worst, seen or 0)
		end
	end
	local loose = Support.loose(g)
	check(#loose == 0, id, #loose, "blocks rest on nothing, first", #loose > 0 and (function()
		local t = {}
		for _, i in loose do
			local x, y, z = g:xyz(i)
			if z < g.sz // 2 and #t < 12 then
				table.insert(t, x .. "," .. y .. "," .. z .. " " .. Blocks.LIST[g:get(x, y, z)].Name)
			end
		end
		return table.concat(t, "; ")
	end)() or "")
	local boxes = Mesher.boxes(g, 0, 0, 0, g.sx - 1, g.sy - 1, g.sz - 1)
	check(#boxes < 9000, id, "too many parts", #boxes)
	print(string.format("%-18s %5d parts, %d zones, drawn in %.2f s, longest search %d blocks %.0f ms", id, #boxes, #lay.zones, made, worst, slow * 1000))
	if process.env.DUMP then
		local out = {}
		for _, b in boxes do
			local B = Blocks.LIST[b[7]]
			local c = B.Colors[b[8]]
			local a = g.at + Vector3.new(b[1] + b[4] / 2, b[2] + b[5] / 2, b[3] + b[6] / 2) * 3
			table.insert(out, { a.X, a.Y, a.Z, b[4] * 3, b[5] * 3, b[6] * 3, math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255), B.Clear, B.Dir or -1, if B.Mat.Name == "Neon" then 1 else 0 })
		end
		for _, b in w:around() do
			table.insert(out, { b.cf.X, b.cf.Y, b.cf.Z, b.size.X, b.size.Y, b.size.Z, math.floor(b.color.R * 255), math.floor(b.color.G * 255), math.floor(b.color.B * 255), 0, -1, 0 })
		end
		fs.writeFile(process.env.DUMP .. "/arena-" .. id .. ".json", serde.encode("json", out))
	end
end
print(if fails == 0 then "arena ok" else fails .. " failed")
process.exit(if fails == 0 then 0 else 1)
