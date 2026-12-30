-- Part count of every map by structure: lune run tools/dump-parts [map...]
local process = require("@lune/process")
local L = require("./env")
local World = L.require("src/shared/World/World")
local Layout = L.require("src/shared/World/Layout")
local Maps = L.require("src/shared/Defs/Maps")
for _, id in if #process.args > 0 then process.args else Maps.FIELDS do
	local by, total = {}, 0
	for _, s in Layout.build(World.new(id)).structures do
		local e = by[s.shape.name] or { s.shape.name, 0, 0 }
		by[s.shape.name] = e
		e[2] += 1
		e[3] += #s.shape.parts
		total += #s.shape.parts
	end
	local list = {}
	for _, e in by do
		table.insert(list, e)
	end
	table.sort(list, function(a, b)
		return a[3] > b[3]
	end)
	local out = {}
	for i = 1, math.min(12, #list) do
		table.insert(out, `{list[i][1]} {list[i][2]}x={list[i][3]}`)
	end
	print(string.format("%-12s %6d parts  %s", id, total, table.concat(out, "  ")))
end
