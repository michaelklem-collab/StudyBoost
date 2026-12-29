-- Collisions and destruction through the real server: damage curve, who smashes what, blast
-- shoves, boats sinking, torpedoes, and floors that fall when their walls are rammed out.
-- lune run tools/test-crash
local process = require("@lune/process")
local E = require("./engine")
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
local Weapons = server.require("src/server/WeaponService")
local WDefs = server.require("src/shared/Defs/Weapons")
local Defs = server.require("src/shared/Defs/Vehicles")
local Ram = server.require("src/shared/Physics/Ram")
local Rig = server.require("src/shared/Physics/Rig")
local env = server.env or require("./env").env
local V3, CF = env.Vector3, env.CFrame
local function facing(at, to) -- Lune's own lookAt mirrors Z
	local l = to - at
	return CF.new(at) * CF.Angles(0, math.atan2(-l.X, -l.Z), 0)
end
E.game._p.CreatorId = 101
E.join(me)
E.enlist(me, server)
Match.admin(me, "Match", "FreeRoam", "Countryside")
local folder = E.game:GetService("ReplicatedStorage"):FindFirstChild("Match")
while not (folder:GetAttribute("Phase") == "Live" and folder:GetAttribute("Map") == "Countryside") do
	E.step(1 / 30)
end
Match.admin(me, "Bots", 0)
for _, rec in Vehicles.list do
	Vehicles.destroy(rec)
end
local fails = 0
local function check(what, ok, note)
	if not ok then
		fails += 1
	end
	print((if ok then "ok    " else "FAIL  ") .. what .. (if note then "  (" .. tostring(note) .. ")" else ""))
end
local function run(s)
	for _ = 1, math.ceil(s * 30) do
		E.step(1 / 30)
	end
end
local function pct(v)
	return string.format("%d%%", v * 100)
end

-- the damage curve ------------------------------------------------------------------
local tank, car = Defs["M1A2"], Defs["UAZ-469"] or Defs["Tigr-M"]
for id, d in Defs :: any do
	if type(d) == "table" and d.class and d.class ~= "infantry" then
		local size, density = Rig.core(id, d)
		local mass = size.X * size.Y * size.Z * density
		if density <= 0.051 or density >= 89 then
			check("weight of " .. id, false, density)
		end
		if not (mass > 0) then
			check("mass of " .. id, false)
		end
	end
end
check("a kerb costs nothing", Ram.crash(tank, V3.new(10, 6, 0)) == 0 and Ram.crash(car, V3.new(0, -20, 0)) == 0)
local a, b = Ram.crash(car, V3.new(60, 0, 0)) / car.hp, Ram.crash(tank, V3.new(60, 0, 0)) / tank.hp
check("a head-on at 70 km/h cripples a car, dents a tank", a > 0.4 and a < 0.95 and b > 0.1 and b < 0.35, pct(a) .. " / " .. pct(b))
check("harder is worse", Ram.crash(tank, V3.new(90, 0, 0)) > Ram.crash(tank, V3.new(50, 0, 0)) * 2)

-- ramming ---------------------------------------------------------------------------
local house, walls
local bestAt = 1e9
for part, info in Builder.parts do
	local d = part.CFrame.Position.Magnitude + part.CFrame.Position.Y * 0.01
	if info.kind == "wall" and d < bestAt and Ram.cost(part) > 2300 and part.Size.Magnitude < 40 and info.building.count >= 2 and info.floor == 1 and math.abs(part.CFrame.UpVector.Y) > 0.9 and part.Size.Y > 5 then
		house, walls, bestAt = info.building, part, d
	end
end
check("found a building to ram", walls ~= nil, house and house.name)
local function at(id, speed)
	local l = walls.CFrame
	local thinX = walls.Size.X < walls.Size.Z
	local dir = if thinX then l.RightVector else l.LookVector
	dir = V3.new(dir.X, 0, dir.Z).Unit
	if (l.Position - house.position):Dot(dir) > 0 then
		dir = -dir -- come from outside
	end
	local d = Defs[id]
	local rig = Rig.get(id, d)
	local h = rig.hull[1] -- nose of the hull two studs short of the wall
	local p = l.Position - dir * (h[2].Z / 2 - h[1].Z + 2)
	return facing(V3.new(p.X, walls.CFrame.Y - walls.Size.Y / 2 + rig.rideHeight + 1, p.Z), V3.new(p.X, walls.CFrame.Y - walls.Size.Y / 2 + rig.rideHeight + 1, p.Z) + dir), dir * speed
end
local cf, vel = at("M1A2", 50)
local through, keep = Ram.sweep("M1A2", tank, cf, vel, 1 / 60)
check("a tank at speed goes through a wall", through ~= nil and #through > 0 and keep > 0.75 and keep < 1, through and #through .. " parts, keeps " .. pct(keep))
cf, vel = at("M1A2", 5)
check("crawling, it does not", Ram.sweep("M1A2", tank, cf, vel, 1 / 60) == nil)
local carId = car.id
cf, vel = at(carId, 26)
local t2, _, stop, crack = Ram.sweep(carId, car, cf, vel, 1 / 60)
check("a slow car is stopped and cracks the wall", t2 ~= nil and stop ~= nil and crack > 0, t2 and crack)
cf, vel = at("M1A2", 50)
local rec = Vehicles.spawn("M1A2", "Volk", cf, {})
rec.root.AssemblyLinearVelocity = vel
rec.lastVel = vel
local n0, hp0 = 0, rec.hp
for part in house.floors[1].parts do
	n0 += 1
	_ = part
end
through = Ram.sweep("M1A2", tank, cf, vel, 1 / 60)
Vehicles.ram(rec, through, nil, 0)
local n1 = 0
for _ in house.floors[1].parts do
	n1 += 1
end
check("the server knocks the parts out", n1 < n0, n0 .. " -> " .. n1)
check("the tank pays a little for it", rec.hp < hp0 and rec.hp > hp0 * 0.8, pct(rec.hp / hp0))
-- a cheat asking for parts far away or without the energy gets nothing
local far
for part, info in Builder.parts do
	if info.kind == "wall" and (part.CFrame.Position - cf.Position).Magnitude > 400 then
		far = part
		break
	end
end
run(0.1)
rec.lastVel = vel
Vehicles.ram(rec, { far }, nil, 0)
check("a wall across the map stays up", Builder.parts[far] ~= nil)
rec.root.AssemblyLinearVelocity, rec.lastVel = V3.zero, V3.zero
rec.ramAt = 0
local near
for part, info in Builder.parts do
	if info.kind == "wall" and (part.CFrame.Position - rec.root.Position).Magnitude < 40 then
		near = part
	end
end
if near then
	Vehicles.ram(rec, { near }, nil, 0)
	check("a parked tank breaks nothing", Builder.parts[near] ~= nil)
end
Vehicles.destroy(rec)
-- take every ground-floor wall: the storeys above must come down
local above0 = 0
for f = 2, house.count do
	for _ in house.floors[f].parts do
		above0 += 1
	end
end
local Destruction = server.require("src/server/Destruction")
for part in table.clone(house.floors[1].parts) do
	if Builder.parts[part] and Builder.parts[part].kind == "wall" then
		Destruction.hit(part, 1e6, V3.zero)
	end
end
run(2)
local above1 = 0
for f = 2, house.count do
	for part in house.floors[f].parts do
		if Builder.parts[part] and Builder.parts[part].kind ~= "solid" then
			above1 += 1
		end
	end
end
check("floors fall when the walls below are gone", above0 > 0 and above1 == 0, above0 .. " -> " .. above1)

-- collisions between vehicles and shock waves --------------------------------------------
local A, B = Vehicles.spawn("M1A2", "Volk", CF.new(0, 200, 1800), { bot = "A" }), Vehicles.spawn(carId, "Sokol", CF.new(0, 200, 1788), { bot = "B" })
Vehicles.crash(B, V3.new(0, 0, -70), Ram.crash(car, V3.new(0, 0, -70)))
check("the rammer gets the credit", B.lastKiller ~= nil and B.lastKiller.id == A.id)
check("ramming hurts the engine", B.mods.engine < 1 or B.dead)
Vehicles.destroy(B)
B = Vehicles.spawn(carId, "Sokol", CF.new(0, 200, 1700), {})
B.root.AssemblyLinearVelocity, A.root.AssemblyLinearVelocity = V3.zero, V3.zero
Vehicles.shove(B, B.root.Position + V3.new(8, 0, 0), 300)
Vehicles.shove(A, A.root.Position + V3.new(8, 0, 0), 300)
local sb, sa = B.root.AssemblyLinearVelocity, A.root.AssemblyLinearVelocity
check("a blast throws a car, a tank hardly moves", sb.Magnitude > 15 and sa.Magnitude < 5 and sb.X < 0 and sb.Y > 0, string.format("%.0f / %.1f studs/s", sb.Magnitude, sa.Magnitude))
Vehicles.destroy(A)
Vehicles.destroy(B)

-- boats ---------------------------------------------------------------------------------
local w = Builder.world
for _, side in { "Volk", "Sokol" } do
	for i, spot in Builder.layout.spawns[side].boat do
		local deep = true
		for dx = -50, 50, 25 do
			local p = spot * V3.new(0, 0, dx)
			deep = deep and w:height(p.X, p.Z) < w.sea - 5
		end
		check(side .. " berth " .. i .. " has deep water", deep)
	end
end
-- the lane between the harbours is open from end to end
local worst = -1e9
for x = math.floor(w.reach.Sokol), math.floor(w.reach.Volk), 10 do
	local lx, lz = w:lane(x)
	for _, o in { -16, 0, 16 } do
		worst = math.max(worst, w:height(lx, lz + o) - w.sea)
	end
end
check("the river is navigable between them", worst < -5, string.format("shallowest %.1f", worst))
local blocked = 0
for x = math.floor(w.reach.Sokol), math.floor(w.reach.Volk), 10 do
	local lx, lz = w:lane(x)
	local op = { FilterDescendantsInstances = { E.workspace.Map }, MaxParts = 5 }
	if #E.workspace:GetPartBoundsInBox(CF.new(lx, w.sea + 7, lz), V3.new(8, 16, 34), op) > 0 then
		blocked += 1
	end
end
check("no pier or jetty stands in it", blocked == 0, blocked)
-- whatever ends up on its side or its roof gets back on its wheels
local Sim = server.require("src/shared/Physics/VehicleSim")
local cx, cz = w:lane(500)
for _, c in { { "M1A2", 75 }, { "M1A2", -120 }, { "UAZ-469", 178 }, { "BMP-2", 35, true }, { "BMP-2", -170, true }, { "BTR-80", 90, true }, { "PBR", 90, true }, { "Type22", -175, true } } do
	local id, roll, sea = c[1], c[2], c[3]
	local at = if sea then V3.new(cx, w.sea + 1, cz) else V3.new(0, w:height(0, 0) + 3, 0)
	local rec = Vehicles.spawn(id, "Volk", CF.new(at), { bot = "Dummy" })
	rec.root.CFrame = CF.new(at) * CF.Angles(0, 0, math.rad(roll))
	local sim = Sim.new(rec.model, w.sea, true)
	for _ = 1, 240 do
		sim:step(1 / 30)
		E.step(1 / 30)
	end
	local up = rec.root.CFrame.UpVector.Y
	check(`{id} rolled {roll} degrees {if sea then "in the water" else "on land"} rights itself`, up > 0.85, string.format("%.2f", up))
	Vehicles.destroy(rec)
end

local s = Match.spawnVehicle("S-100", "Volk", { bot = "Skipper" })
local t = Match.spawnVehicle("Type062", "Sokol", { bot = "Target" })
check("boats spawn at their harbours", s ~= nil and t ~= nil)
run(3)
check("they float", math.abs(s.root.Position.Y - w.sea - Rig.get("S-100", s.d).rideHeight) < 2.5, string.format("%.1f", s.root.Position.Y - w.sea))
local tw = WDefs.G7a
local tp = t.root.Position
local fly = V3.new(0, 0, 1) -- from the open side
local from = tp + V3.new(0, 1.5 - (tp.Y - w.sea), 0)
if w:height(tp.X, tp.Z - 90) < w.sea - 5 then
	fly = V3.new(0, 0, 1)
	from -= fly * 88
else
	fly = V3.new(0, 0, -1)
	from -= fly * 88
end
local hp = t.hp
s.root.CFrame = facing(s.root.Position, s.root.Position + fly)
Weapons.launch(s, nil, tw, from, fly, V3.zero, nil, nil)
run(2.5)
check("a torpedo runs and hits", t.hp < hp * 0.6, pct(math.max(t.hp, 0) / hp))
if not t.dead then
	Vehicles.kill(t, nil, "Test")
end
local y0 = t.root.Position.Y
run(12)
check("a dead boat sinks", t.gone or t.root.Position.Y < y0 - 5, if t.gone then "gone" else string.format("%.1f", t.root.Position.Y - y0))
for m, c in E.errors do
	fails += 1
	print("  x" .. c, m)
end
print(if fails == 0 then "CRASH OK" else fails .. " crash failures")
process.exit(if fails == 0 then 0 else 1)
