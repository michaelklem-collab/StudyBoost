-- Every vehicle: deploy, drive, switch views and weapons, fire everything, step out, redeploy.
-- lune run tools/test-fleet [first] [last] [map]
local process = require("@lune/process")
local E = require("./engine")
E.first = { "Conquest", "Countryside" } -- the terrain below stands for that map
local first, last, map = tonumber(process.args[1]) or 1, tonumber(process.args[2]) or 99, process.args[3] or "Airbase"
local me = E.addPlayer("Tester", 101)
local server = E.side(true)
local Builder = server.require("src/server/MapBuilder")
function Builder.terrain() end
server.run("src/server/Main.server")
E.world = function()
	return Builder.world
end
local Match = server.require("src/server/MatchService")
local Defs = server.require("src/shared/Defs/Vehicles")
local WDefs = server.require("src/shared/Defs/Weapons")
E.game._p.CreatorId = 101
E.join(me)
E.enlist(me, server)
Match.admin(me, "Match", "FreeRoam", map)
Match.admin(me, "Bots", 0)
local client = E.side(false)
for _, q in client.require("src/client/Settings").PRESETS do
	q.tex = 32
end
client.run("src/client/Main.client")
local folder = E.game:GetService("ReplicatedStorage"):FindFirstChild("Match")
local dt = 1 / 30
while not (folder:GetAttribute("Phase") == "Live" and folder:GetAttribute("Mode") == "FreeRoam") do
	E.step(dt)
end
local function run(s)
	for _ = 1, math.ceil(s / dt) do
		E.step(dt)
	end
end
local function tap(k)
	E.key(k, true)
	run(0.1)
	E.key(k, false)
end
run(1)
Match.admin(me, "Bots", 0)
local Pilot = client.require("src/client/Pilot")
local Soldier = client.require("src/client/Soldier")
local Action = E.game:GetService("ReplicatedStorage").Net.Action
local ids = {}
for id, d in Defs :: any do
	if type(d) == "table" and d.class and d.class ~= "infantry" and (d.boat == true) == (process.env.BOATS ~= nil) then
		table.insert(ids, id)
	end
end
table.sort(ids)
local bad = 0
for i = first, math.min(last, #ids) do
	local id = ids[i]
	local d = Defs[id]
	Action:FireServer("Spawn", id, nil, d.class == "jet")
	run(0.6)
	if d.class ~= "jet" then -- it stands beside me: climb in
		tap("E")
		run(0.3)
	end
	local notes = {}
	if not Pilot.view or Pilot.view.type ~= id then
		table.insert(notes, "never took control")
	else
		local v = Pilot.view
		E.key(if d.air then "LeftShift" else "W", true)
		run(if d.class == "heli" then 5.5 else 2.5) -- rotors start from a standstill
		local moved = v.vel.Magnitude
		E.key(nil, true, "MouseButton1")
		if d.class == "jet" then
			E.mouse(0, 95) -- laser weapons need ground under the aim point
		end
		tap("V")
		for k = 1, #d.weapons do
			tap(({ "One", "Two", "Three", "Four", "Five" })[k])
			tap("T")
			if WDefs[d.weapons[k][1]].seeker == "laser" then
				for _ = 1, 40 do -- bring the ground under the aim point first
					if Pilot.hud.designate then
						break
					end
					E.mouse(0, if E.workspace.CurrentCamera.CFrame.LookVector.Y > -0.35 then 14 else 0)
					run(0.1)
				end
			end
			E.key("Space", d.air)
			run(0.7)
			E.key("Space", false)
			tap("T")
		end
		E.key(nil, true, "MouseButton2")
		tap("F")
		tap("G")
		tap("H")
		tap("N")
		run(0.4)
		E.key(nil, false, "MouseButton2")
		E.key(nil, false, "MouseButton1")
		tap("V")
		E.key(if d.air then "LeftShift" else "W", false)
		for k, w in d.weapons do
			if (v.model:GetAttribute("Ammo" .. k) or 0) >= w[2] and not table.find({ "ir", "radar" }, WDefs[w[1]].seeker or "") then
				table.insert(notes, w[1] .. " never fired")
			end
		end
		if moved < 3 then
			table.insert(notes, string.format("barely moved (%.1f)", moved))
		end
		if v.dead then
			table.insert(notes, "destroyed")
		end
		tap("X")
		run(0.6)
		if Pilot.view or not Soldier.active() then
			table.insert(notes, "did not get out")
		end
	end
	Action:FireServer("Redeploy")
	run(2.6)
	if #notes > 0 then
		bad += 1
	end
	print(string.format("%-12s %s", id, if #notes == 0 then "ok" else table.concat(notes, "; ")))
end
local n = 0
for m, c in E.errors do
	n += 1
	print("  x" .. c, string.match(m, "^[^\n]*"))
end
for m, c in E.warnings do
	print("  warn x" .. c, m)
end
print(if n + bad == 0 then "FLEET OK" else string.format("FLEET FAILED: %d vehicles, %d errors", bad, n))
process.exit(if n + bad == 0 then 0 else 1)
