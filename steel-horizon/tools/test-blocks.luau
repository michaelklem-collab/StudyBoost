-- Battles on the block maps, server side: bots find their way, fight, break blocks and score, and the
-- parts always agree with the blocks. lune run tools/test-blocks [mode] [map] [seconds]
local process = require("@lune/process")
local E = require("./engine")
local mode, map, secs = process.args[1] or "TeamDeathmatch", process.args[2] or "CityWarfare", tonumber(process.args[3]) or 40
local V3 = require("@lune/roblox").Vector3
local bad = 0
local function check(ok, what, ...)
	print((if ok then "ok    " else "FAIL  ") .. what, ...)
	bad += if ok then 0 else 1
end
local me = E.addPlayer("Tester", 101)
local server = E.side(true)
local Builder = server.require("src/server/MapBuilder")
server.run("src/server/Main.server")
E.world = function()
	return Builder.world
end
local Match = server.require("src/server/MatchService")
local Destruction = server.require("src/server/Destruction")
local Weapons = server.require("src/server/WeaponService")
local Support = server.require("src/shared/Voxel/Support")
E.game._p.CreatorId = 101
E.join(me)
E.enlist(me, server)
local folder = E.game:GetService("ReplicatedStorage"):FindFirstChild("Match")
local n = 0
while folder:GetAttribute("Phase") ~= "Live" do
	E.step(1 / 30)
	n += 1
	assert(n < 3000, "never went live")
end
local first = Builder.world
Match.admin(me, "Match", mode, map)
while Builder.world == first and n < 3000 do
	E.step(1 / 30)
	n += 1
end
while not (folder:GetAttribute("Phase") == "Live" and folder:GetAttribute("Mode") == mode and folder:GetAttribute("Map") == map) do
	E.step(1 / 30)
	n += 1
	assert(n < 3000, "never went live")
end
local g = Builder.world.grid
local function agree(what)
	local wrong, first = 0, nil
	local parts = {}
	for i = 0, g.n - 1 do
		local k = buffer.readu8(g.t, i)
		local part = Builder.owner[i]
		local water = k == 33
		if (k ~= 0) ~= (part ~= nil) and not water then
			wrong += 1
			first = first or i
		elseif part then
			parts[part] = true
			if k ~= Builder.parts[part].box[7] or not part.Parent then
				wrong += 1
			end
		end
	end
	local count = 0
	for _ in parts do
		count += 1
	end
	check(wrong == 0, what .. ": blocks and parts agree", count .. " parts", wrong)
	return count
end
agree("at the start")
local moved, last, kills, deaths, slow = {}, {}, 0, 0, 0
E.game:GetService("ReplicatedStorage").Net.Event.OnClientEvent:Connect(function(op)
	if op == "Kill" then
		kills += 1
	elseif op == "Death" then
		deaths += 1
	end
end)
local t0, real = E.now, os.clock()
local legs, states = {}, {}
while E.now - t0 < secs and folder:GetAttribute("Phase") == "Live" do
	local c = os.clock()
	E.step(1 / 30)
	slow = math.max(slow, os.clock() - c)
	legs[folder:GetAttribute("Leg") or 0] = true
	for _, s in { "Volk", "Sokol" } do
		states[tostring(folder:GetAttribute("Flag" .. s))] = true
	end
	for m, b in Weapons.soldiers do
		if last[m] then
			local d = (b.root.Position - last[m]).Magnitude
			moved[b.Name] = (moved[b.Name] or 0) + d
			if d > 6 then
				print("      jump of", d, b.Name)
			end
		end
		last[m] = b.root.Position
	end
	local hum = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 and (E.now - t0) % 8 < 0.03 and E.now - t0 > 5 then
		hum.Health = 0 -- and back again by himself
	end
end
print(string.format("%s on %s: %.0f s in %.1f s, slowest step %.0f ms; %d kills, %d own deaths, %d blocks gone, score %s : %s, top %s %s", mode, map, E.now - t0, os.clock() - real, slow * 1000, kills, deaths, Destruction.broke, tostring(folder:GetAttribute("ScoreVolk")), tostring(folder:GetAttribute("ScoreSokol")), tostring(folder:GetAttribute("TopName")), tostring(folder:GetAttribute("TopScore"))))
local lazy, all = 0, 0
for name, d in moved do
	all += 1
	if d < 25 then
		lazy += 1
		print("      hardly moved", name, d)
	end
end
check(all >= 8 and lazy <= all / 4, "bots move", all, lazy)
check(kills > 0, "somebody is hit", kills)
check(Destruction.broke > 0, "blocks break", Destruction.broke)
agree("after the battle")
if mode ~= "Elimination" and secs > 20 then
	check(deaths >= 2, "the player falls and comes back by himself", deaths)
end
-- a big hole: what hangs in the air must fall
local at = Builder.layout.zones[2].cf.Position
for _, o in { V3.new(0, 4, 0), V3.new(5, 7, 0), V3.new(-5, 5, 3), V3.new(0, 10, 5) } do
	Destruction.blast(at + o, 30, 420)
end
for _ = 1, 90 do
	E.step(1 / 30)
end
agree("after a big blast")
if Builder.world.grid == g then
	local loose = Support.loose(g)
	check(#loose == 0, "nothing hangs in the air", #loose)
end
for m, c in E.errors do
	check(false, "error x" .. c, m)
end
print(if bad == 0 then "BLOCKS OK" else "BLOCKS FAILED")
process.exit(if bad == 0 then 0 else 1)
