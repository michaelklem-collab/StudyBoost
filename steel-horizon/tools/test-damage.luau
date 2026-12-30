-- Battle damage through the real scripts: a hit breaks parts, the crew stays aboard until the
-- vehicle is really gone, and can fight the damage.  lune run tools/test-damage
local process = require("@lune/process")
local E = require("./engine")
E.first = { "Conquest", "Countryside" } -- the terrain below stands for that map
E.noMesh = process.env.NOMESH ~= nil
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
local Damage = server.require("src/server/Damage")
local Defs = server.require("src/shared/Defs/Vehicles")
local env = require("./env").env
local V3, CF = env.Vector3, env.CFrame
E.game._p.CreatorId = 101
E.join(me)
E.enlist(me, server)
Match.admin(me, "Match", "FreeRoam", "Airbase")
local client = E.side(false)
for _, q in client.require("src/client/Settings").PRESETS do
	q.tex = 32
end
client.run("src/client/Main.client")
local folder = E.game:GetService("ReplicatedStorage"):FindFirstChild("Match")
while not (folder:GetAttribute("Phase") == "Live" and folder:GetAttribute("Mode") == "FreeRoam") do
	E.step(1 / 30)
end
Match.admin(me, "Bots", 0)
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
run(1)
local C = client.require("src/client/Controls")
local Pilot = client.require("src/client/Pilot")
local base = V3.new(0, Builder.world:height(0, 0), 0)
local foe = { id = 9999, team = "Volk", name = "Foe" }
local kills = 0
local old = Vehicles.onKilled
Vehicles.onKilled = function(rec, killer, weapon)
	if rec.watch then
		kills += 1
		rec.watch = killer
	end
	return old(rec, killer, weapon)
end

-- what one and two typical hits do to each kind of vehicle -----------------------------------
local function series(id, amount, info, off)
	local n = 60
	local out = { dead = 0, down = 0, fire = 0, hits = 0, broke = 0 }
	for i = 1, n do
		local rec = Vehicles.spawn(id, "Sokol", CF.new(base + V3.new((i % 10) * 90 - 450, 900, math.floor(i / 10) * 90)), { bot = "Dummy" })
		rec.fired = true
		for h = 1, 12 do
			local p = rec.root.CFrame:PointToWorldSpace(off())
			Vehicles.damage(rec, amount, { pos = p, dir = info.dir, pen = info.pen, blast = info.blast, killer = foe, weapon = "test" })
			if h == 1 then
				out.dead += if rec.dead then 1 else 0
				out.down += if rec.down then 1 else 0
				out.fire += if rec.fire then 1 else 0
				for _, v in rec.mods do
					if v < 0.98 then
						out.broke += 1
						break
					end
				end
			end
			if rec.dead or rec.down then
				out.hits += h
				break
			elseif h == 12 then
				out.hits += 12
			end
		end
		Vehicles.destroy(rec)
	end
	return out, string.format("first hit: destroyed %d%%, lost but flying %d%%, burning %d%%, something broken %d%%; %.1f hits to finish", out.dead / n * 100, out.down / n * 100, out.fire / n * 100, out.broke / n * 100, out.hits / n), n
end
local rnd = math.random
local function around(x, y, z)
	return function()
		return V3.new((rnd() - 0.5) * x, (rnd() - 0.5) * y, (rnd() - 0.5) * z)
	end
end
for _, q in { { "F-16C", 260 }, { "Su-27", 300 }, { "MiG-21bis", 260 }, { "AH-64", 260 }, { "Mi-24", 260 } } do
	local out, text, n = series(q[1], q[2], { blast = true }, around(24, 4, 40))
	check(q[1] .. " takes a heat seeker", out.dead <= n * 0.1 and out.broke >= n * 0.9 and out.hits / n >= 1.05 and out.hits / n < 6, text)
end
for _, q in { { "M1A2", 440, 620 }, { "T-72B3", 440, 620 }, { "BMP-2", 400, 560 }, { "T-34-85", 400, 560 } } do
	for _, side in { { "front", V3.new(0, 0, 1) }, { "side", V3.new(1, 0, 0) } } do
		local out, text, n = series(q[1], q[2], { dir = side[2], pen = q[3] }, function()
			return V3.new((rnd() - 0.5) * 6, -1 + rnd() * 4, (rnd() - 0.5) * 12)
		end)
		check(q[1] .. " takes a shell from the " .. side[1], out.dead < n * 0.75 and (side[1] == "front" or out.hits / n < 8), text)
	end
end

-- the player's own ride -----------------------------------------------------------------------
local function ride(id, cf, vel)
	me:SetAttribute("Alive", false)
	local rec = Vehicles.spawn(id, me:GetAttribute("Side"), cf, { velocity = vel })
	Vehicles.enter(me, rec)
	me:SetAttribute("Alive", true)
	run(0.7)
	rec.fired, rec.watch = true, true
	kills = 0
	return rec
end
local enemy = { id = 9998, team = if me:GetAttribute("Side") == "Volk" then "Sokol" else "Volk", name = "Foe" }
local function hit(rec, amount, off, more)
	local info = { pos = rec.root.CFrame:PointToWorldSpace(off), killer = enemy, weapon = "R-73" }
	for k, v in more do
		info[k] = v
	end
	return Vehicles.damage(rec, amount, info)
end
local function clear(rec)
	run(0.2)
	if not rec.gone then
		Vehicles.destroy(rec)
	end
	run(0.3)
end

local rec = ride("Su-27", CF.new(base + V3.new(0, 1500, 0)), V3.new(0, 0, -260))
check("in the cockpit", Pilot.view ~= nil and Pilot.view.id == rec.id)
hit(rec, 200, V3.new(20, 0, 5), { blast = true })
run(3)
check("a missile hit leaves the pilot in the seat", me:GetAttribute("Vehicle") == rec.id and not rec.dead, "wingR " .. rec.mods.wingR)
Damage.set(rec, "wingR", 0.05)
hit(rec, 60, V3.new(20, 0, 5), { pen = 40 })
run(1.5)
check("losing a wing loses the aircraft, not the pilot", rec.down and not rec.dead and me:GetAttribute("Vehicle") == rec.id and Pilot.view ~= nil)
check("the wing is gone on screen", Pilot.view and Pilot.view.lost and Pilot.view.lost.wingR and Pilot.view.lost.flapR ~= nil)
check("the kill is credited once, at once", kills == 1 and rec.watch == enemy)
local up = rec.root.CFrame.UpVector
C.emit("Exit", true)
run(0.5)
check("he can bail out", me:GetAttribute("Vehicle") == nil and me:GetAttribute("Alive") == true, "up " .. string.format("%.2f", up.Y))
run(3)
clear(rec)
check("still one kill", kills == 1)

-- riding it into the ground
rec = ride("F-16C", CF.new(base + V3.new(0, 420, 900)), V3.new(0, -60, -220))
Damage.set(rec, "tail", 0)
hit(rec, 30, V3.new(0, 0, 18), { pen = 40 })
local t, aboard = 0, 0
while not rec.dead and t < 40 do
	run(0.5)
	t += 0.5
	if me:GetAttribute("Vehicle") == rec.id then
		aboard = t
	end
end
check("without a tail it comes down with its pilot", rec.dead and aboard >= t - 0.5, t .. " s")
run(4.5)
check("then the deploy screen", me:GetAttribute("Vehicle") == nil and me:GetAttribute("Alive") == false and kills == 1, kills)
clear(rec)

-- a pilot who is hit
rec = ride("MiG-21bis", CF.new(base + V3.new(0, 1500, 0)), V3.new(0, 0, -220))
Damage.set(rec, "pilot", 0.05)
hit(rec, 40, V3.new(0, 0, -20), { pen = 40 })
run(1)
check("a dead pilot flies nothing", rec.out and rec.down and not rec.dead)
C.emit("Exit", true)
run(0.4)
check("and can be skipped", me:GetAttribute("Alive") == false)
clear(rec)

-- tanks: crew, tracks, fire, ammunition
local spot = base + V3.new(0, 6, 0)
rec = ride("M1A2", CF.new(spot))
run(1)
rec.men.gunner, rec.alive = false, rec.alive - 1
rec.seatAt.gunner = E.now + Damage.SWAP
rec.model:SetAttribute("NoGunner", true)
check("nobody at the trigger", not Damage.canFire(rec, { mount = "turret" }))
run(6.5)
check("another man takes the seat", rec.men.gunner == true and Damage.canFire(rec, { mount = "turret" }) and not rec.model:GetAttribute("NoGunner"))
Damage.set(rec, "trackL", 0)
run(0.6)
check("a cut track falls off", Pilot.view and Pilot.view.lost and Pilot.view.lost.trackL == true)
C.emit("Reload", true)
run(0.4)
local at = rec.model:GetAttribute("RepairAt")
run((rec.model:GetAttribute("RepairFor") or 0) + 1)
check("R mends it where it stands", at ~= nil and rec.mods.trackL > 0.8 and not rec.model:GetAttribute("RepairAt"), rec.mods.trackL)
run(0.6)
check("and the track is back on", Pilot.view and not (Pilot.view.lost or {}).trackL)
local shells, ext = rec.ammo[1], 0
rec.ammo[1] = 0 -- nothing that could blow up meanwhile
for _ = 1, 6 do -- a fire may burn out by itself; this is about one that does not
	Damage.ignite(rec)
	run(1)
	ext = rec.ext
	if rec.fire then
		C.emit("Reload", true)
		run(2)
		if rec.ext < ext then
			break
		end
	end
end
rec.ammo[1] = shells
check("R puts a fire out", not rec.fire and rec.ext == ext - 1 and rec.hp < rec.d.hp)
local n = 0
while not rec.dead and n < 60 do -- side shots until the rack goes
	n += 1
	rec.hp, rec.alive = rec.d.hp, 4
	for r in rec.men do
		rec.men[r] = true
	end
	hit(rec, 440, V3.new(5, 0, 0), { pen = 700, dir = V3.new(-1, 0, 0) })
end
check("ammunition can explode", rec.dead, n .. " side hits")
run(1.5)
check("the crew sees the end from the tank", me:GetAttribute("Vehicle") == rec.id)
run(2.6)
check("then the deploy screen again", me:GetAttribute("Vehicle") == nil and me:GetAttribute("Alive") == false)
clear(rec)

-- every section of every model really exists, and every warning can be drawn
local Registry = client.require("src/shared/Models/Registry")
local Mesh = client.require("src/shared/Geometry/Mesh")
local pause = Mesh.pause
Mesh.pause = nil -- build at once: this script is not a thread that may be put to sleep
local bad = {}
local seen = 0
for id, d in Defs :: any do
	if type(d) == "table" and d.class and d.class ~= "infantry" then
		seen += 1
		local m = Registry.get(id, 0.5)
		local want = if d.class == "jet" then { "wingL", "wingR" } elseif d.class == "heli" then { "boom" } elseif d.tracked then { "trackL", "trackR" } else {}
		for _, name in want do
			local node = m.nodes[name]
			if not node or next(node.meshes or node.solids) == nil then
				table.insert(bad, id .. "." .. name)
			end
		end
		if d.class == "jet" and not (m.nodes.finR or m.nodes.rudderR) then
			table.insert(bad, id .. ".fin")
		end
	end
end
Mesh.pause = pause
check("every model comes apart", #bad == 0 and seen > 60, seen .. " " .. table.concat(bad, " "))
for _, id in { "Su-30SM", "AH-64", "BMP-2", "MkVI", "HMMWV" } do
	rec = ride(id, CF.new(base + V3.new(0, if Defs[id].air then 1200 else 6, 0)), if Defs[id].air then V3.new(0, 0, -200) else nil)
	for _, name in Damage.MODULES do
		if name ~= "pilot" then
			Damage.set(rec, name, 0.3)
		end
	end
	for _, flag in { "Fire", "NoDriver", "NoGunner", "Flooding" } do
		rec.model:SetAttribute(flag, true)
	end
	run(0.4)
	for _, flag in { "NoDriver", "NoGunner", "Flooding" } do
		rec.model:SetAttribute(flag, nil)
	end
	for _, name in Damage.MODULES do
		Damage.set(rec, name, 0)
	end
	run(0.4)
	Vehicles.kill(rec, enemy, "test", ({ "Breakup", "Fire", "Ammunition", "Sunk", "Crew" })[rnd(5)])
	run(0.5)
	clear(rec)
end
check("no script errors", next(E.errors) == nil)
print(fails .. " failures")
process.exit(if fails == 0 then 0 else 1)
