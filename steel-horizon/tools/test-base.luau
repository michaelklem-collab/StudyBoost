-- Life on the base with the real server and client: a machine of every class stands ready, you walk
-- up, get in with E, drive with W, get out again and fight on with your gun, and climb back in.
-- lune run tools/test-base [map] [ground|air|menu]
local process = require("@lune/process")
local E = require("./engine")
E.first = { "Conquest", "Countryside" } -- the terrain below stands for that map
local map, part = process.args[1] or "Countryside", process.args[2] or "ground"
local me = E.addPlayer("Tester", 101)
local server = E.side(true)
local Builder = server.require("src/server/MapBuilder")
function Builder.terrain() end
server.run("src/server/Main.server")
E.world = function()
	return Builder.world
end
local Match = server.require("src/server/MatchService")
local Vehicles = server.require("src/server/VehicleService")
local Infantry = server.require("src/server/Infantry")
local Profile = server.require("src/server/Profile")
local Defs = server.require("src/shared/Defs/Vehicles")
local Shop = server.require("src/shared/Defs/Shop")
local Config = server.require("src/shared/Config")
local env = require("./env").env
local CF, V3 = env.CFrame, env.Vector3
E.game._p.CreatorId = 101
E.join(me)
E.enlist(me, server)
Match.admin(me, "Match", "Conquest", map)
Match.admin(me, "Bots", 0)
local client = E.side(false)
for _, q in client.require("src/client/Settings").PRESETS do
	q.tex = 32
end
client.run("src/client/Main.client")
local match = E.game:GetService("ReplicatedStorage"):FindFirstChild("Match")
local Action = E.game:GetService("ReplicatedStorage").Net.Action
local bad = 0
local function check(what, ok, extra)
	print((if ok then "ok    " else "FAIL  ") .. what .. (if ok or extra == nil then "" else "   got " .. tostring(extra)))
	bad += if ok then 0 else 1
end
local function run(s)
	for _ = 1, math.ceil(s * 30) do
		E.step(1 / 30)
	end
end
local function tap(k)
	E.key(k, true)
	run(0.1)
	E.key(k, false)
end
while not (match:GetAttribute("Phase") == "Live" and match:GetAttribute("Map") == map) do
	E.step(1 / 30)
	assert(E.now < 400, "the map never loaded")
end
Match.admin(me, "Bots", 0)
me:SetAttribute("Side", "Volk")
for _ = 1, 4 do -- nobody else about, or they shoot at what is being tested
	run(1)
	Match.folder:SetAttribute("Bots", 0)
	for _, rec in table.clone(Vehicles.list) do
		if rec.bot then
			Vehicles.destroy(rec)
		end
	end
end
local Pilot = client.require("src/client/Pilot")
local Soldier = client.require("src/client/Soldier")
local Hud = client.require("src/client/Hud")

-- what stands there --------------------------------------------------------------------------------
local wet = Builder.world.docks ~= nil
local CLASSES = { "tank", "ifv", "apc", "car", "heli", "jet", if wet then "boat" else nil }
local function parked(side, class)
	for _, rec in Vehicles.list do
		if rec.parked and rec.team == side and rec.d.class == class and not rec.dead then
			return rec
		end
	end
	return nil
end
for _, side in { "Volk", "Sokol" } do
	for _, class in CLASSES do
		local rec = parked(side, class)
		local still = rec and rec.root.AssemblyLinearVelocity.Magnitude < 2
		local up = rec and rec.root.CFrame.UpVector.Y > 0.96
		check(`{side} {class} stands ready, free for everybody`, rec ~= nil and Shop.STARTER[rec.type] and still and up, rec and `{rec.type} v {rec.root.AssemblyLinearVelocity.Magnitude} up {rec.root.CFrame.UpVector.Y}`)
	end
end
check("nobody's place is taken by them", #Match.holders("Volk", "tank") == 0 and match:GetAttribute("Slot_Volk_tank") == "")

-- walk up, get in, drive, get out, shoot, get back in ---------------------------------------------------
local function out(): boolean
	return Pilot.view == nil and Soldier.active() and me.Character ~= nil
end
local function stand(rec)
	me.Character:PivotTo(CF.new(Infantry.beside(rec) + V3.new(0, 3, 0)))
	run(0.3)
end
local function rifle(what)
	tap("One")
	run(1)
	local m = me:GetAttribute("Mag1")
	E.key(nil, true, "MouseButton1")
	run(0.5)
	E.key(nil, false, "MouseButton1")
	run(0.1)
	check(what .. ": the rifle fires afterwards", me:GetAttribute("Mag1") < m, `{m} -> {me:GetAttribute("Mag1")}`)
end
Action:FireServer("Spawn", "infantry")
run(1)
check("deployed as a soldier", out())
local near = 0
for _, class in { "tank", "ifv", "apc", "car" } do
	near += if (parked("Volk", class).root.Position - me.Character.PrimaryPart.Position).Magnitude < 150 then 1 else 0
end
check("the vehicle park is right there", near == 4, near)
local tried = {}
for _, class in CLASSES do
	local flies = class == "heli" or class == "jet"
	if part == "menu" or flies ~= (part == "air") or (process.env.ONLY and process.env.ONLY ~= class) then
		continue
	end
	table.insert(tried, class)
	local rec = parked("Volk", class)
	if not rec then
		check(class .. ": one is ready", false)
		continue
	end
	local d = rec.d
	stand(rec)
	check(class .. ": the prompt offers it", string.find(Hud.soldier and Hud.soldier.prompt or "", d.name, 1, true) ~= nil, Hud.soldier and Hud.soldier.prompt)
	tap("E")
	run(0.4)
	check(class .. ": E gets in", Pilot.view ~= nil and Pilot.view.id == rec.id and rec.crew[1] == me)
	if rec.crew[1] ~= me then
		continue
	end
	local from, whole = rec.root.Position, rec.hp
	local key = if d.air then "LeftShift" else "W"
	E.key(key, true)
	run(if class == "heli" then 7 elseif class == "jet" then 5 elseif class == "car" then 2 else 3.5) -- the base wall is 130 studs ahead, a car is there in three seconds
	if class == "jet" then -- up and away from where it stands
		E.mouse(0, -90)
		local high = 0
		for _ = 1, 14 do
			run(1)
			high = math.max(high, rec.root.Position.Y - from.Y)
			if process.env.TRACE then
				local p = rec.root.Position - from
				print(string.format("      %.0f studs down the runway, %.0f up, speed %.0f, throttle %.2f, gear %s", math.sqrt(p.X ^ 2 + p.Z ^ 2), p.Y, rec.root.AssemblyLinearVelocity.Magnitude, Pilot.view and Pilot.view.sim.u.throttle or -1, tostring(Pilot.view and Pilot.view.sim.onGround)))
			end
			if high > 120 or rec.dead then
				break
			end
		end
		check("jet: takes off from its place", high > 120 and not rec.dead, high)
	end
	E.key(key, false)
	local moved = (rec.root.Position - from).Magnitude
	check(class .. ": it drives", moved > 15, moved)
	if class ~= "jet" and class ~= "heli" then
		E.key("S", true)
		run(1.2)
		E.key("S", false)
		check(class .. ": driving off and braking hard does no damage", rec.hp >= whole - 0.01, whole - rec.hp)
		E.key("Space", true)
		run(1.5)
		E.key("Space", false)
		tap("E")
	else -- in the air, or at full tilt down the runway
		tap("X")
	end
	run(0.5)
	check(class .. ": out on foot again", out() and me:GetAttribute("Alive") == true, `still inside {rec.crew[1] == me}, wreck {rec.dead}, hp {rec.hp}, speed {rec.root.AssemblyLinearVelocity.Magnitude}, up {rec.root.CFrame.UpVector.Y}`)
	if not out() then
		continue
	end
	local gap = (me.Character.PrimaryPart.Position - rec.root.Position).Magnitude
	check(class .. ": standing beside it, not in it", d.air or gap > 6 and gap < 60, gap)
	run(1)
	for _ = 1, 30 do -- under the parachute
		if not (me.Character and me.Character:GetAttribute("Chute")) then
			break
		end
		run(1)
	end
	if out() then
		rifle(class)
		if not d.air then
			run(if class == "tank" then 26 else 3)
			check(class .. ": it waits for its driver", not rec.gone and not rec.dead and (class == "car" or class == "apc" or class == "ifv" or #Match.holders("Volk", class) == 1), `gone {rec.gone} dead {rec.dead}`)
			stand(rec)
			tap("E")
			run(0.4)
			check(class .. ": and he gets back in", rec.crew[1] == me)
		end
	end
	Action:FireServer("Redeploy")
	run(3)
	Action:FireServer("Spawn", "infantry")
	run(1)
end
Action:FireServer("Redeploy")
run(Config.ABANDONED + Config.RESTOCK + 5)
for _, class in tried do
	check(class .. ": the next one has been brought out", parked("Volk", class) ~= nil)
end

-- chosen on the deploy screen: it stands beside you ---------------------------------------------------------
local other = E.addPlayer("Mate", 102)
E.join(other)
run(1)
other:SetAttribute("Lobby", nil)
other:SetAttribute("Side", "Volk")
local foe = E.addPlayer("Foe", 103) -- or the teams would be evened out
E.join(foe)
run(0.2)
foe:SetAttribute("Lobby", nil)
foe:SetAttribute("Side", "Sokol")
Profile.live[me].passes.arsenal = true
for _, id in if part == "menu" then { "T-90M", "F-16C", "BMP-2", if wet then "MkVI" else "Ka-52" } else {} do
	Action:FireServer("Spawn", id)
	run(1)
	local rec = parked("Volk", Defs[id].class)
	check(id .. ": brought to the base, and I stand beside it", rec ~= nil and rec.type == id and out() and (rec.root.Position - me.Character.PrimaryPart.Position).Magnitude < 60, rec and rec.type)
	if rec then
		Infantry.spawn(other, CF.new(Infantry.beside(rec)), {})
		other:SetAttribute("Alive", true)
		check(id .. ": nobody else may take it", not Match.board(other, rec) and next(rec.crew) == nil)
		tap("E")
		run(0.4)
		check(id .. ": E gets in", rec.crew[1] == me)
		if Config.LIMIT[Defs[id].class] then
			run(Config.RESTOCK + 3)
			check(id .. ": no second one while I have it", parked("Volk", Defs[id].class) == nil)
		end
		if rec.d.seats > 1 then
			check(id .. ": a friend rides along", Match.board(other, rec) and rec.crew[2] == other)
			Action.OnServerEvent:Fire(me, "Exit")
			run(1)
			Action.OnServerEvent:Fire(other, "Seat")
			check(id .. ": but may not drive what he has not unlocked", rec.crew[1] == nil and rec.crew[2] == other)
			Action.OnServerEvent:Fire(other, "Exit")
			run(0.6)
			check(id .. ": and gets out too", other.Character ~= nil and Vehicles.byPlayer[other] == nil)
		end
	end
	Action:FireServer("Redeploy")
	Action.OnServerEvent:Fire(other, "Redeploy")
	run(4)
	if rec and not rec.gone then
		Vehicles.destroy(rec)
	end
	run(Config.RESTOCK + 4)
end
-- nobody hangs between the worlds
me:SetAttribute("Alive", true)
run(15)
check("lost without a body: back to the deploy screen", me:GetAttribute("Alive") == false)

local n = 0
for m, k in E.errors do
	n += 1
	print("  x" .. k, string.match(m, "^[^\n]*"))
end
print(if n + bad == 0 then "BASE OK" else "BASE FAILED: " .. bad .. " checks, " .. n .. " errors")
process.exit(if n + bad == 0 then 0 else 1)
