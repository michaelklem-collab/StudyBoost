-- Bots on foot, and the hammer: who joins when few people play, how they behave, what a player
-- can build, mend and break.  lune run tools/test-squad [Map]
local process = require("@lune/process")
local E = require("./engine")
E.first = { "Conquest", "Countryside" } -- the terrain below stands for that map
E.noMesh = true
local me = E.addPlayer("Builder", 101)
local foe = E.addPlayer("Foe", 102)
local server = E.side(true)
local Builder = server.require("src/server/MapBuilder")
function Builder.terrain() end
server.run("src/server/Main.server")
E.world = function()
	return Builder.world
end
local env = require("./env").env
local V3, CF = env.Vector3, env.CFrame
local Match = server.require("src/server/MatchService")
local Vehicles = server.require("src/server/VehicleService")
local Weapons = server.require("src/server/WeaponService")
local Squad = server.require("src/server/Squad")
local Works = server.require("src/server/Works")
local Infantry = server.require("src/server/Infantry")
local Build = server.require("src/shared/Defs/Build")
local Config = server.require("src/shared/Config")
local match = E.game:GetService("ReplicatedStorage"):FindFirstChild("Match")
local Action = E.game:GetService("ReplicatedStorage").Net.Action
local map = process.args[1] or "Countryside"
E.game._p.CreatorId = 101
E.join(me)
E.enlist(me, server)
local bad = 0
local function check(what, ok, extra)
	print((if ok then "ok    " else "FAIL  ") .. what .. (if extra == nil then "" else "   (" .. tostring(extra) .. ")"))
	if not ok then
		bad += 1
	end
end
local kills = {}
E.game:GetService("ReplicatedStorage").Net.Event.OnClientEvent:Connect(function(op, ...)
	if op == "Kill" then
		table.insert(kills, { ... })
	end
end)
local function run(s, each)
	for _ = 1, math.ceil(s * 30) do
		E.step(1 / 30)
		if each then
			each()
		end
	end
end
Match.admin(me, "Match", "Conquest", map)
while not (match:GetAttribute("Phase") == "Live" and match:GetAttribute("Map") == map) do
	E.step(1 / 30)
	assert(E.now < 400 and next(E.errors) == nil, "the map never loaded: " .. tostring(next(E.errors)))
end

-- bots -----------------------------------------------------------------------------------------
local function crowd(side)
	local foot, ride, per = Squad.count(side), 0, {}
	for _, rec in Vehicles.list do
		if rec.bot and rec.team == side and not rec.dead and not rec.down then
			ride += 1
			per[rec.d.class] = (per[rec.d.class] or 0) + 1
		end
	end
	return foot, ride, per
end
local over, shots, rockets, walked, start = 0, 0, 0, 0, {}
local real = Weapons.shoot
Weapons.shoot = function(rec, player, ...)
	if rec == nil and player and player.bot then
		shots += 1
		if (...).kind == "rocket" then
			rockets += 1
		end
	end
	return real(rec, player, ...)
end
local t0 = os.clock()
run(38, function()
	for _, side in { "Volk", "Sokol" } do
		local _, _, per = crowd(side)
		for class, most in Config.LIMIT do
			if (per[class] or 0) > most then
				over += 1
			end
		end
	end
	for char, b in Weapons.soldiers do
		if not start[char] then
			start[char] = { b.root.Position, 0 }
		else
			start[char][2] += (b.root.Position - start[char][1]).Magnitude
			start[char][1] = b.root.Position
			walked = math.max(walked, start[char][2])
		end
	end
end)
local cost = (os.clock() - t0) / 38
local vf, vr = crowd("Volk")
local sf, sr = crowd("Sokol")
print(`      RED {vf} on foot + {vr} in vehicles, BLUE {sf} + {sr}; {string.format("%.3f", cost)} s of work per second`)
check("one person online: bots fill both teams", vf + vr >= 5 and sf + sr >= 6)
check("some walk, some drive", vf >= 2 and sf >= 2 and vr >= 1 and sr >= 1)
check("bots keep to one jet, helicopter, tank and boat per team", over == 0, over)
check("soldiers march", walked > 250, math.floor(walked))
-- put two groups face to face on open ground: the second stands 110 studs up the field
local function open()
	for _ = 1, 4000 do
		local x, z = math.random(-900, 900), math.random(-900, 900)
		local y = Builder.world:height(x, z)
		local flat = y > Builder.world.sea + 4
		for dx = -60, 60, 30 do
			for dz = -150, 60, 30 do
				flat = flat and math.abs(Builder.world:height(x + dx, z + dz) - y) < 3
			end
		end
		if flat then
			local p = { FilterDescendantsInstances = { E.workspace:FindFirstChild("Map") }, MaxParts = 5 }
			if #E.workspace:GetPartBoundsInBox(CF.new(x, y + 8, z - 45), V3.new(120, 30, 210), p) == 0 then
				return V3.new(x, y, z)
			end
		end
	end
	error("no open ground on " .. map)
end
Match.admin(me, "Bots", 0)
for _, b in table.clone(Weapons.soldiers) do
	Squad.remove(b)
end
for _, rec in table.clone(Vehicles.list) do
	Vehicles.destroy(rec)
end
Match.requestSpawn(me, "Sapper")
run(1)
local field = open()
me.Character:PivotTo(CF.new(field + V3.new(0, 3, 0)))
local Bots = server.require("src/server/BotService")
Bots.populate = function() end
for i = 1, 3 do
	Squad.add("Sokol").Character:PivotTo(CF.new(field + V3.new(i * 8 - 16, 3, -110)))
end
local hum = me.Character:FindFirstChildOfClass("Humanoid")
hum.MaxHealth, hum.Health = 10000, 10000
shots = 0
run(8)
check("enemy bots shoot at a player in the open", shots > 20, shots)
check("and hit now and then, not always", hum.Health < 10000 and hum.Health > 9000, 10000 - hum.Health)
hum.MaxHealth, hum.Health = 100, 1
run(12)
check("a player can be killed by a bot, and the feed names it", not me:GetAttribute("Alive") and #kills > 0 and type(kills[#kills][1]) == "string" and kills[#kills][2] == "Sokol", kills[#kills] and kills[#kills][1])
run(6)
-- and the other way round
Match.requestSpawn(me, "Sapper")
run(1)
me.Character:PivotTo(CF.new(field + V3.new(0, 3, 0)))
hum = me.Character:FindFirstChildOfClass("Humanoid")
hum.MaxHealth, hum.Health = 1e6, 1e6
local victim = next(Weapons.soldiers)
local n0, k0 = Squad.count("Sokol"), me:GetAttribute("Kills") or 0
Weapons.explode(victim.PrimaryPart.Position, server.require("src/shared/Defs/Weapons").Frag, { player = me, team = "Volk" }, V3.yAxis)
run(0.5)
check("a grenade kills bots and counts", Squad.count("Sokol") < n0 and (me:GetAttribute("Kills") or 0) > k0, me:GetAttribute("Kills"))
for _, b in table.clone(Weapons.soldiers) do
	Squad.remove(b)
end
for _ = 1, 2 do
	Squad.add("Volk")
end
local tank = Vehicles.spawn("BMP-1", "Sokol", CF.new(field + V3.new(0, 6, -60)), { bot = "Target" })
tank.root.Anchored = true
for _, b in Weapons.soldiers do
	b.Character:PivotTo(CF.new(field + V3.new(math.random(-20, 20), 3, 40)))
	b.tube, b.tubeAt = server.require("src/shared/Defs/Weapons").RPG7, 0
end
me.Character:PivotTo(CF.new(field + V3.new(55, 3, 55))) -- out of the line of fire
local hp = tank.hp
rockets = 0
-- about one rocket in three goes wide even from here, so everybody gets several tries
for _ = 1, 8 do
	run(3)
	if tank.dead or tank.hp < hp then
		break
	end
	for _, b in Weapons.soldiers do
		b.Character:PivotTo(CF.new(field + V3.new(math.random(-20, 20), 3, 40)))
		b.tubeAt, b.tubes = 0, 4
	end
end
check("bots fire rocket launchers at armour", tank.dead or tank.hp < hp, `{hp} -> {math.floor(tank.hp)}, {rockets} rockets`)
Vehicles.destroy(tank)
for _, b in table.clone(Weapons.soldiers) do
	Squad.remove(b)
end

-- the hammer --------------------------------------------------------------------------------------
Match.admin(me, "Bots", 0)
run(1)
local char = me.Character
local function stand(at)
	char:PivotTo(CF.new(at + V3.new(0, 3, 0)))
	for _, p in char:GetChildren() do
		if p.Name == "Head" then
			p.CFrame = char.PrimaryPart.CFrame * CF.new(0, 1.6, 0)
		end
	end
	run(0.1)
end
local function eye()
	return char.Head.CFrame.Position
end
local function build(id, toward, turns)
	local n = #Works.built
	local from = eye()
	Action:FireServer("Build", id, from, (toward - from).Unit, turns or 0)
	run(0.3)
	return if #Works.built > n then Works.built[#Works.built] else nil
end
local function full()
	me:SetAttribute("Supplies", 220)
end
for i, p in Build.LIST do
	stand(field + V3.new((i % 4) * 34 - 51, 0, math.floor(i / 4) * 34 - 51))
	full()
	local e = build(p.id, char.PrimaryPart.Position + V3.new(0, -5, -12))
	for _, d in { V3.new(9, 0, 0), V3.new(-9, 0, 0), V3.new(0, 0, 9) } do -- the rockets above have left holes in the field
		if not e then
			stand(field + V3.new((i % 4) * 34 - 51, 0, math.floor(i / 4) * 34 - 51) + d)
			e = build(p.id, char.PrimaryPart.Position + V3.new(0, -5, -12))
		end
	end
	check("build: " .. p.name, e ~= nil and me:GetAttribute("Supplies") <= 220 - p.cost + 8, (select(2, Build.aim(p, eye(), (char.PrimaryPart.Position + V3.new(0, -5, -12) - eye()).Unit, 0, { char }))))
end
local all = #Works.built
check("a wall can be shot to pieces", (function()
	field = open()
	stand(field)
	full()
	local e = build("Wall", char.PrimaryPart.Position + V3.new(0, -2, -14))
	if not e then
		return false
	end
	Weapons.blast(e.cf.Position + V3.new(0, 4, 1), 14, 420, nil, "Test")
	run(2.5)
	return table.find(Works.built, e) == nil and e.b.model.Parent == nil
end)())
stand(field + V3.new(0, 0, 40))
full()
local w1 = build("Wall", char.PrimaryPart.Position + V3.new(0, -2, -10))
local w2 = w1 and build("Wall", w1.cf.Position + V3.new(0, 7.5, 0))
check("walls stack in line", w2 ~= nil and math.abs(w2.cf.Position.Y - w1.cf.Position.Y - 10) < 0.01 and math.abs(w2.cf.Position.X - w1.cf.Position.X) < 0.01, w2 and w2.cf.Position - w1.cf.Position)
check("not twice in the same place", build("Wall", w1.cf.Position + V3.new(0, 1, 0)) == nil)
Weapons.blast(w1.cf.Position + V3.new(0, 1, 1), 8, 700, nil, "Test")
run(3)
check("what stood on it falls too", table.find(Works.built, w2) == nil)
full()
local e = build("Sandbags", char.PrimaryPart.Position + V3.new(0, -4, -9))
local s0 = me:GetAttribute("Supplies")
Action:FireServer("Unbuild", eye(), (e.cf.Position + V3.new(0, 1, 0) - eye()).Unit)
run(0.3)
check("take away your own piece, supplies come back", table.find(Works.built, e) == nil and me:GetAttribute("Supplies") > s0)
-- nonsense and cheating
local before = #Works.built
for _, junk in { "LIST", "aim", "REACH", "nope", 5, {} } do
	Action:FireServer("Build", junk, eye(), V3.new(0, -0.5, -1).Unit, 0)
	run(0.25)
end
Action:FireServer("Build", "Wall", eye() + V3.new(300, 0, 0), V3.new(0, -0.5, -1).Unit, 0)
run(0.25)
Action:FireServer("Build", "Wall", eye(), V3.new(0, -0.5, -1).Unit, 0 / 0)
run(0.25)
Action:FireServer("Build", "Wall", eye(), V3.new(0 / 0, 0, 0), 0)
run(0.25)
me:SetAttribute("Supplies", 0)
Action:FireServer("Build", "Steel", eye(), V3.new(0, -0.5, -1).Unit, 0)
run(0.25)
check("nothing from nonsense, from far away, or without supplies", #Works.built == before, #Works.built - before)
local pad = Builder.layout.spawns.Volk.ground[1].Position
stand(pad + V3.new(0, 0, 12))
full()
check("nothing on a vehicle spawn", build("Steel", pad + V3.new(0, 1, 0)) == nil)
stand(field)
me:SetAttribute("Supplies", 0)
run(5)
check("supplies grow back", me:GetAttribute("Supplies") >= 20, me:GetAttribute("Supplies"))
-- mending and hitting
field = open()
stand(field)
local jeep = Vehicles.spawn("UAZ-469", "Volk", CF.new(char.PrimaryPart.Position + V3.new(0, 0, -11)), { bot = "Friend" })
jeep.root.Anchored = true
Vehicles.damage(jeep, jeep.hp * 0.5, { pos = jeep.root.Position, dir = V3.new(0, 0, 1), blast = true })
run(0.2)
hp = jeep.hp
for _ = 1, 8 do
	Action:FireServer("Hammer", eye(), (jeep.root.Position - eye()).Unit)
	run(0.5)
end
check("the hammer mends a friendly vehicle", jeep.hp > hp, `{math.floor(hp)} -> {math.floor(jeep.hp)}`)
Vehicles.destroy(jeep)
E.join(foe)
foe:SetAttribute("Lobby", nil)
foe:SetAttribute("Side", "Sokol")
Infantry.spawn(foe, CF.new(char.PrimaryPart.Position + V3.new(0, -3, -7)), { kit = "GI" })
foe:SetAttribute("Shield", 0) -- fresh soldiers are protected for a few seconds
run(0.4)
local fh = foe.Character:FindFirstChildOfClass("Humanoid")
Action:FireServer("Hammer", eye(), (foe.Character.PrimaryPart.Position - eye()).Unit)
run(0.4)
check("and hurts an enemy", fh.Health == 50, fh.Health)
-- a mine
field = open()
stand(field)
full()
local mine = build("Mine", char.PrimaryPart.Position + V3.new(0, -4, -10))
run(2.5)
stand(field + V3.new(0, 0, 50))
local own = Vehicles.spawn("BMP-1", "Volk", CF.new(mine.cf.Position + V3.new(0, 5, 0)), { bot = "Own" })
own.root.Anchored = true
run(1)
check("a mine lets friends pass", table.find(Works.built, mine) ~= nil)
Vehicles.destroy(own)
local bmp = Vehicles.spawn("BMP-1", "Sokol", CF.new(mine.cf.Position + V3.new(0, 5, 0)), { bot = "Enemy" })
bmp.root.Anchored = true
hp = bmp.hp
run(1)
check("and blows up under the enemy", table.find(Works.built, mine) == nil and (bmp.dead or bmp.hp < hp * 0.7), `{hp} -> {math.floor(bmp.hp)}`)
check("the forts lasted meanwhile", all >= #Build.LIST and #Works.built > 5, #Works.built)
Match.admin(me, "Match", "Conquest", "Desert")
run(3)
while match:GetAttribute("Phase") ~= "Live" do
	E.step(1 / 30)
	assert(E.now < 900, "next map never loaded")
end
check("a new map starts clean", #Works.built == 0)
local n = 0
for m, k in E.errors do
	n += 1
	print("  x" .. k, m)
end
print(if n + bad == 0 then "SQUAD OK" else `SQUAD FAILED: {bad} checks, {n} errors`)
process.exit(if n + bad == 0 then 0 else 1)
