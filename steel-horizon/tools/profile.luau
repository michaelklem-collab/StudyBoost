-- Where the time goes: world contents, and per second of play the property writes, moved
-- parts, raycasts, new instances and script time by module.
-- lune run tools/profile [mode] [map] [vehicle] [quality 1-5] [seconds]
local process = require("@lune/process")
local E = require("./engine")
local mode, map, ride, quality, secs = process.args[1] or "Conquest", process.args[2] or "Countryside", process.args[3] or "T-90M", tonumber(process.args[4]) or 4, tonumber(process.args[5]) or 6
local me = E.addPlayer("Tester", 101)
local server = E.side(true)
local Builder = server.require("src/server/MapBuilder")
function Builder.terrain() end
E.world = function()
	return Builder.world
end
local spent = {}
local function watch(side, path, names)
	local m = side.require(path)
	for _, n in names do
		local f = m[n]
		if f then
			local key = string.match(path, "([^/]+)$") .. "." .. n
			m[n] = function(...)
				local t = os.clock()
				local a, b, c = f(...)
				spent[key] = (spent[key] or 0) + os.clock() - t
				return a, b, c
			end
		end
	end
end
server.run("src/server/Main.server")
local Match = server.require("src/server/MatchService")
E.game._p.CreatorId = 101
E.join(me)
E.enlist(me, server)
Match.admin(me, "Match", mode, map)
local client = E.side(false)
local Settings = client.require("src/client/Settings")
for _, q in Settings.PRESETS do
	q.tex = 32
end
Settings.values.quality = quality
client.run("src/client/Main.client")
local folder = E.game:GetService("ReplicatedStorage"):FindFirstChild("Match")
local dt = 1 / 60
while not (folder:GetAttribute("Phase") == "Live" and folder:GetAttribute("Mode") == mode and folder:GetAttribute("Map") == map) do
	E.step(dt)
end
me:SetAttribute("Side", me:GetAttribute("Side") or "Volk")
E.game:GetService("ReplicatedStorage").Net.Action:FireServer("Team", "Volk")
for _ = 1, 30 do
	E.step(dt)
end
E.game:GetService("ReplicatedStorage").Net.Action:FireServer("Spawn", ride)
for _ = 1, 30 do
	E.step(dt)
end
for _, rec in server.require("src/server/VehicleService").list do
	if rec.forPlayer == me then
		server.require("src/server/MatchService").board(me, rec)
	end
end
for _ = 1, 60 * 12 do -- let bots, trees and models settle
	E.step(dt)
end
local function census()
	local by, total = {}, 0
	local function walk(o, tag)
		for _, c in o._ch do
			total += 1
			local k = tag .. " " .. c._c
			by[k] = (by[k] or 0) + 1
			walk(c, tag)
		end
	end
	for _, c in E.workspace._ch do
		walk(c, c._p.Name)
	end
	return by, total
end
local function top(t, n, f)
	local l = {}
	for k, v in t do
		table.insert(l, { k, v })
	end
	table.sort(l, function(a, b)
		return a[2] > b[2]
	end)
	for i = 1, math.min(n, #l) do
		print(string.format(f, l[i][1], l[i][2]))
	end
end
print("== instances in workspace")
local by, total = census()
top(by, 14, "  %-34s %7d")
print("  total", total)
watch(client, "src/client/View", { "updateAll", "readPoses" })
watch(client, "src/client/ViewFx", { "update" })
for _, n in { "Fx", "Scenery", "Sky", "Audio", "Cockpit", "Hud", "Menu", "Touch", "Soldier" } do
	watch(client, "src/client/" .. n, { "update" })
end
watch(client, "src/client/Pilot", { "render", "pre" })
watch(server, "src/server/BotService", { "step", "populate" })
watch(server, "src/server/WeaponService", { "step", "broadcast" })
watch(server, "src/server/VehicleService", { "tick", "broadcast" })
watch(server, "src/server/MatchService", { "tick" })
E.writes, E.moved = {}, 0
local casts, all, render, sim = E.casts, E.all, E.tRender, E.tSim
for _ = 1, secs / dt do
	E.step(dt)
end
print(string.format("== per second: %d parts moved, %d raycasts, %d new instances; script ms/frame at 60 fps: render %.1f, simulation %.1f", E.moved / secs, (E.casts - casts) / secs, (E.all - all) / secs, (E.tRender - render) / secs * 1000 / 60, (E.tSim - sim) / secs * 1000 / 60))
print("== property writes per second")
local n = 0
for k, v in E.writes do
	E.writes[k] = v / secs
	n += v / secs
end
print("  total", math.floor(n))
top(E.writes, 16, "  %-36s %7.0f")
print("== script time, ms per frame")
for k, v in spent do
	spent[k] = v / secs * 1000 / 60
end
top(spent, 16, "  %-28s %6.2f")
process.exit(0)
