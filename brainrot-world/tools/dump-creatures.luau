-- Writes every creature as plain parts, for the preview page.  lune run tools/dump-creatures <file> [special 0..1 or -] [finish]
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local L = require("./env")
local roblox = require("@lune/roblox")
L.env.Instance = roblox.Instance
local Creatures = L.require("src/shared/Creatures")
local Config = L.require("src/config/CreatureConfig")
local Rig = L.require("src/shared/Rig")
local Mutation = L.require("src/config/MutationConfig")
local paint = Mutation.paint(process.args[3])
local at = tonumber(process.args[2])
local out = {}
for _, c in Config.LIST do
	local m = roblox.Instance.new("Model")
	local r = Rig.new(c.Id, m)
	r.special = at
	local list = {}
	for i, cf in r:pose(roblox.CFrame.new(), 0.6, 0) do
		local q = table.clone(r.recipe.parts[i])
		if paint then
			q.color, q.material, q.t = paint(q, r.recipe)
		end
		table.insert(list, { m = { cf:GetComponents() }, s = { q.size.X, q.size.Y, q.size.Z }, c = { math.floor(q.color.R * 255), math.floor(q.color.G * 255), math.floor(q.color.B * 255) }, t = q.t, k = q.material, h = ({ ball = "s", box = "b", tube = "c", wedge = "w" })[q.kind] })
	end
	table.insert(out, { id = c.Id, name = c.Name, rarity = c.Rarity, top = r.height, parts = list })
	print(c.Id, #list, string.format("%.1f", r.height))
end
fs.writeFile(process.args[1], serde.encode("json", out))
_ = Creatures
