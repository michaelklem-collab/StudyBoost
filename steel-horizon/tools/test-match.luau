-- Boots the real server and client scripts in the stand-in engine and plays a round.
-- lune run tools/test-match [mode] [map] [vehicle] [seconds]
local process = require("@lune/process")
local E = require("./engine")
E.first = { "Conquest", "Countryside" } -- the terrain below stands for that map
E.noMesh = process.env.NOMESH ~= nil -- NOMESH=1: a published game without the Mesh API
local Snap = require("./snapshot")
local shots, dir = {}, process.env.SNAP_DIR -- SNAP="3,20" SNAP_DIR=out dumps the view at those seconds (0 = deploy screen)
for t in string.gmatch(process.env.SNAP or "", "[%d.]+") do
	table.insert(shots, tonumber(t))
end
local mode, map, ride, secs = process.args[1] or "Conquest", process.args[2] or "Countryside", process.args[3] or "Su-35S", tonumber(process.args[4]) or 40
local me = E.addPlayer("Tester", 101)
local server = E.side(true)
-- a full theatre is 1600 voxel chunks, about a minute in this interpreter. The match only
-- needs the height function, so write a handful here (test-world covers the terrain itself)
local Builder = server.require("src/server/MapBuilder")
function Builder.terrain(w)
	for i = 0, 7 do
		local region, channels = Builder.chunk(w, i * 3 - 12, i * 2 - 8)
		E.workspace.Terrain:WriteVoxelChannels(region, 4, channels)
	end
end
server.run("src/server/Main.server")
E.world = function()
	return Builder.world
end
local Match = server.require("src/server/MatchService")
E.game._p.CreatorId = 101
E.join(me)
E.enlist(me, server)
Match.admin(me, "Match", mode, map)
local real = os.clock()
local client = E.side(false)
for _, q in client.require("src/client/Settings").PRESETS do
	q.tex = tonumber(process.env.TEX) or 64 -- liveries are checked by the model previewer; full size takes minutes here
end
client.run("src/client/Main.client")
local folder = E.game:GetService("ReplicatedStorage"):FindFirstChild("Match")
local dt = 1 / 30
local loadFrames = 0
while not (folder:GetAttribute("Phase") == "Live" and folder:GetAttribute("Mode") == mode and folder:GetAttribute("Map") == map) do
	E.step(dt)
	loadFrames += 1
	assert(loadFrames < 6000, "map never went live: " .. tostring(folder:GetAttribute("Phase")))
end
print(string.format("live after %d frames, %.1fs real; %d terrain chunks, %d instances", loadFrames, os.clock() - real, E.terrain, E.all))
for _ = 1, 45 do
	E.step(dt)
end
local function snap(name)
	Snap.gui(E, dir .. "/" .. name .. ".html")
	Snap.gui(E, dir .. "/" .. name .. ".panel.html", true)
	print("snapshot", name, Snap.scene(E, dir .. "/" .. name .. ".json"))
end
if shots[1] == 0 then
	table.remove(shots, 1)
	snap(map .. "-deploy")
end
E.game:GetService("ReplicatedStorage").Net.Action:FireServer("Spawn", ride)
local kills = {}
E.game:GetService("ReplicatedStorage").Net.Event.OnClientEvent:Connect(function(op, killer, _, victim, _, weapon, what)
	if op == "Kill" then
		table.insert(kills, string.format("%.0fs %s > %s (%s) with %s", E.now, tostring(killer), victim, what, weapon))
	end
end)
local t0 = E.now
local flipped = {}
real = os.clock()
local maxSpeed, maxAlt = 0, -1e9
local Pilot = client.require("src/client/Pilot")
local air = ride ~= "infantry" and server.require("src/shared/Defs/Vehicles")[ride].class == "jet"
while E.now - t0 < secs do
	local t = E.now - t0
	if t > 0.5 and t < 0.5 + dt * 1.5 then
		E.key(if ride == "infantry" or not air and not Pilot.view then "W" elseif Pilot.view and Pilot.view.d.air then "LeftShift" else "W", true)
	end
	if math.abs(t - 0.4) < dt / 2 and ride ~= "infantry" and not Pilot.view then -- it stands on the base
		E.key("E", true)
		E.key("E", false)
	end
	if air and t > 9 and t < 11 then
		E.mouse(0, -6)
	end
	if t > 14 and t % 4 < 2 then
		E.key(nil, true, "MouseButton1")
		E.key("Space", air or false)
	elseif t > 14 then
		E.key(nil, false, "MouseButton1")
		E.key("Space", false)
	end
	for i, k in { "V", "Two", "F", "M", "M", "T", "G", "Three", "V", "Tab" } do
		if math.abs(t - 16 - i * 1.3) < dt / 2 then
			E.key(k, true)
			E.key(k, false)
		end
	end
	if math.abs(t - (secs - 6)) < dt / 2 then
		E.key("X", true)
		E.key("X", false)
	end
	E.step(dt)
	for _, rec in server.require("src/server/VehicleService").list do
		if not rec.dead and not rec.d.air and rec.root.Parent and rec.root.CFrame.UpVector.Y < 0.2 and not rec.shoved then
			flipped[rec.type .. " on its roof near " .. tostring(rec.root.Position // 1)] = true
			rec.shoved = 0 -- once is enough
		end
	end
	if shots[1] and t >= shots[1] then
		snap(string.format("%s-%s-%g", map, ride, table.remove(shots, 1)))
	end
	if Pilot.view then
		maxSpeed = math.max(maxSpeed, Pilot.view.vel.Magnitude)
		maxAlt = math.max(maxAlt, Pilot.view.pos.Y)
	end
end
print(string.format("time per second of play: render %.2f, server+physics %.2f", E.tRender / secs, E.tSim / secs))
print(string.format("%s on %s in %s: %.0fs simulated in %.1fs; top speed %.0f, top altitude %.0f, alive=%s, casts=%d, meshes=%d, images=%d", mode, map, ride, secs, os.clock() - real, maxSpeed, maxAlt, tostring(me:GetAttribute("Alive")), E.casts, E.meshes, E.images))
print("kills: " .. (if #kills > 0 then table.concat(kills, "; ") else "none"))
print("score", folder:GetAttribute("ScoreVolk"), folder:GetAttribute("ScoreSokol"), "points", me:GetAttribute("Score"))
for k, s in E.sent do
	print(string.format("  %-9s %6d msgs  avg %4d B  max %5d B  %.1f KB/s", k, s.n, s.bytes // s.n, s.max, s.bytes / 1024 / E.now))
end
local n = 0
for what in flipped do
	n += 1
	print("  x " .. what)
end
for m, c in E.errors do
	n += 1
	print("  x" .. c, m)
end
for m, c in E.warnings do
	print("  warn x" .. c, m)
end
print(if n == 0 then "MATCH OK" else "MATCH FAILED: " .. n .. " distinct errors")
process.exit(if n == 0 then 0 else 1)
