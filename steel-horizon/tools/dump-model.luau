-- lune run tools/dump-model.luau <outDir> <detail> <id...>
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local L = require("./loader")
local Registry = L.require("src/shared/Models/Registry")
local Livery = L.require("src/shared/Geometry/Livery")
local Schemes = L.require("src/shared/Models/Schemes")
local Mats = L.require("src/shared/Geometry/Materials")
local out, detail = process.args[1], tonumber(process.args[2])
local skipTex = process.env.NOTEX
for i = 3, #process.args do
	local id = process.args[i]
	local t0 = os.clock()
	local m = Registry.get(id, detail)
	local t1 = os.clock()
	local tex = if skipTex then {} else Livery.paint(m.bounds, Schemes[id], 1024, if process.env.TEAM == "red" then { 196, 46, 40 } elseif process.env.TEAM == "blue" then { 40, 96, 196 } else nil)
	local t2 = os.clock()
	local j = { id = id, mats = Mats, nodes = {}, attach = {}, bounds = m.bounds }
	for name, n in m.nodes do
		local meshes = {}
		for mat, g in n.meshes do
			local p, q, uv = {}, {}, {}
			for _, v in g.pos do
				table.insert(p, v.x) table.insert(p, v.y) table.insert(p, v.z)
			end
			for _, v in g.nrm do
				table.insert(q, v.x) table.insert(q, v.y) table.insert(q, v.z)
			end
			for _, v in g.uv do
				table.insert(uv, v[1]) table.insert(uv, v[2])
			end
			meshes[mat] = { p = p, n = q, uv = uv, i = g.idx }
		end
		j.nodes[name] = { pivot = { n.pivot.x, n.pivot.y, n.pivot.z }, parent = n.parent, meshes = meshes }
	end
	for name, a in m.attach do
		j.attach[name] = { a.pos.x, a.pos.y, a.pos.z }
	end
	fs.writeFile(`{out}/{id}.json`, serde.encode("json", j))
	for _, k in { "color", "normal", "rough" } do
		if tex[k] then
			fs.writeFile(`{out}/{id}.{k}.raw`, tex[k])
		end
	end
	print(id, m.triangles, "tris", string.format("geo %.2fs tex %.2fs", t1 - t0, t2 - t1))
end
