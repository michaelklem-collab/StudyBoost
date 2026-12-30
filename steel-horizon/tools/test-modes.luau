-- The objectives of every new mode, killstreaks, turrets, assists, spawn protection, the team
-- cap and the movement guard, on the real server scripts.  lune run tools/test-modes [part]
local process = require("@lune/process")
local E = require("./engine")
E.first = { "Conquest", "Countryside" } -- the terrain below stands for that map
local only = process.args[1]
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
local Siege = server.require("src/server/Siege")
local Streaks = server.require("src/server/Streaks")
local Turrets = server.require("src/server/Turrets")
local Guard = server.require("src/server/Guard")
local Profile = server.require("src/server/Profile")
local Config = server.require("src/shared/Config")
local WDefs = server.require("src/shared/Defs/Weapons")
local env = require("./env").env
local V3, CF = env.Vector3, env.CFrame
local RS = E.game:GetService("ReplicatedStorage")
local match = RS:FindFirstChild("Match")
local Action = RS.Net.Action
E.game._p.CreatorId = 101
local bad = 0
local function check(what, ok, extra)
	print((if ok then "ok    " else "FAIL  ") .. what .. (if extra == nil then "" else "   (" .. tostring(extra) .. ")"))
	bad += if ok then 0 else 1
end
local function run(s)
	for _ = 1, math.ceil(s * 30) do
		E.step(1 / 30)
	end
end
local function op(p, ...)
	Action.OnServerEvent:Fire(p, ...)
end
local boss = E.addPlayer("Boss", 101)
E.join(boss)
local foe = E.addPlayer("Foe", 102)
E.join(foe)
local mate = E.addPlayer("Mate", 103)
E.join(mate)
run(1)
for p, side in { [boss] = "Volk", [foe] = "Sokol", [mate] = "Volk" } do
	p:SetAttribute("Lobby", nil)
	p:SetAttribute("Side", side)
	p:SetAttribute("ModePick", nil)
end
local function start(mode, map)
	Match.admin(boss, "Match", mode, map)
	local t0 = E.now
	while not (Match.live and Match.mode.id == mode and Match.mapId == map) do
		E.step(1 / 30)
		assert(E.now - t0 < 90, "never started: " .. mode)
	end
	match:SetAttribute("Bots", 0)
	run(0.3)
end
local function ground(x, z)
	return V3.new(x, Builder.world:height(x, z), z)
end
local function spawn(p, id, point)
	if p:GetAttribute("Alive") then
		op(p, "Redeploy")
	end
	while (p:GetAttribute("RespawnAt") or 0) + 0.2 > E.game:GetService("Workspace"):GetServerTimeNow() do
		E.step(1 / 30)
	end
	run(0.3)
	op(p, "Spawn", id or "infantry", point)
	run(0.6)
	assert(p:GetAttribute("Alive") and p.Character, p.Name .. " did not spawn")
	return p.Character
end
local function put(p, at)
	p.Character:PivotTo(CF.new(at + V3.new(0, 3.4, 0)))
	Guard.forgive(p)
end
local function workspace_parts()
	return E.workspace:FindFirstChild("Map"):GetDescendants()
end
local function hurt(p, by, dmg, weapon)
	local hum = p.Character:FindFirstChildOfClass("Humanoid")
	Weapons.blame(hum, weapon or "AK-74M", { player = by, team = by:GetAttribute("Side") })
	hum:TakeDamage(dmg)
end

if only == nil or only == "score" then
	start("TeamDeathmatch", "Airbase")
	check("deathmatch starts at nil all, first to sixty", match:GetAttribute("ScoreVolk") == 0 and Match.mode.target == 60)
	local char = spawn(boss, "Custom", "FRONT")
	local z = char.PrimaryPart.Position.Z
	check("soldiers start near the front", z > 250 and z < 1400, z)
	spawn(foe, "Custom", "FRONT")
	check("on their own side", foe.Character.PrimaryPart.Position.Z < -250, foe.Character.PrimaryPart.Position.Z)
	spawn(mate)
	check("or on the base", mate.Character.PrimaryPart.Position.Z > 1400, mate.Character.PrimaryPart.Position.Z)
	-- protection
	spawn(foe)
	put(boss, ground(0, 300))
	put(foe, ground(0, 285))
	local hum = foe.Character:FindFirstChildOfClass("Humanoid")
	Weapons.blast(foe.Character.PrimaryPart.Position, 20, 500, { player = boss, team = "Volk" }, "test")
	check("a fresh soldier cannot be hurt", hum.Health == 100, hum.Health)
	run(Config.SHIELD)
	hurt(foe, mate, 20)
	hurt(foe, boss, 200)
	run(0.3)
	check("an elimination is a point", match:GetAttribute("ScoreVolk") == 1 and boss:GetAttribute("Kills") == 1, match:GetAttribute("ScoreVolk"))
	check("and the helper gets an assist", mate:GetAttribute("Assists") == 1 and mate:GetAttribute("Score") == 15, mate:GetAttribute("Score"))
	check("the streak counts", boss:GetAttribute("Streak") == 1)
	check("career figures are kept", Profile.live[boss].data.stats.kills == 1 and Profile.live[mate].data.stats.assists == 1 and Profile.live[foe].data.stats.deaths == 1)
	-- the end
	Match.score.Volk = 59
	spawn(foe)
	run(Config.SHIELD)
	hurt(foe, boss, 200)
	run(1)
	check("sixty wins the battle", match:GetAttribute("Phase") == "End" and match:GetAttribute("Winner") == "Volk", match:GetAttribute("Phase"))

	start("Domination", "Desert")
	check("domination has three sectors", #Match.zones == 3)
	spawn(boss)
	local c
	for _, q in Match.zones do
		c = if q.id == "C" then q else c
	end
	local p0 = c.cf.Position
	for _ = 1, 20 do
		put(boss, V3.new(p0.X, Builder.world:height(p0.X, p0.Z), p0.Z))
		run(1)
	end
	check("standing on it takes it", c.owner == "Volk", c.owner)
	local s0 = Match.score.Volk
	run(10)
	check("and it pays by the second", Match.score.Volk - s0 > 3 and Match.score.Volk - s0 < 5.5, Match.score.Volk - s0)

	start("KingOfTheHill", "Forest")
	check("one hill", #Match.zones == 1 and match:GetAttribute("HillUntil") ~= nil)
	local first = Match.zones[1].id
	spawn(boss)
	local h = Match.zones[1].cf.Position
	put(boss, V3.new(h.X, Builder.world:height(h.X, h.Z), h.Z))
	run(14)
	check("holding it pays", Match.score.Volk > 5, Match.score.Volk)
	run(Match.mode.hill)
	check("then it moves somewhere else", Match.zones[1].id ~= first and #Match.zones == 1, Match.zones[1].id)
	Match.score.Volk = 200
	run(1)
	check("two hundred wins", match:GetAttribute("Winner") == "Volk")
end

if only == nil or only == "siege" then
	start("SpawnSiege", "Industrial")
	local n = { Volk = 0, Sokol = 0 }
	local ok = true
	for _, c in Siege.cores do
		n[c.team] += 1
		ok = ok and (c.at.Z > 200) == (c.team == "Volk")
	end
	check("three generators a side, behind the front", n.Volk == 3 and n.Sokol == 3 and ok)
	check("both sides at full strength", match:GetAttribute("ScoreVolk") == 100 and match:GetAttribute("ScoreSokol") == 100)
	spawn(boss)
	local target
	for _, c in Siege.cores do
		target = if c.team == "Sokol" and not target then c else target
	end
	put(boss, target.at + V3.new(0, 0, 20))
	run(0.3)
	local head = boss.Character.Head.CFrame.Position
	local hp = target.hp
	Weapons.infantryFire(boss, 1, head, (target.part.Position - head).Unit)
	run(0.5)
	check("a rifle scratches it", target.hp < hp and target.hp > hp - 40, hp - target.hp)
	hp = target.hp
	run(1)
	Weapons.holding(boss, 2)
	Weapons.infantryFire(boss, 2, head, (target.part.Position - head).Unit)
	run(1)
	check("a rocket hurts it", target.hp < hp - 300, hp - target.hp)
	hp = target.hp
	target:hit(1e5, { player = boss, team = "Volk" }, target.at, nil)
	run(0.3)
	check("a destroyed generator costs a third", match:GetAttribute("ScoreSokol") == 67, match:GetAttribute("ScoreSokol"))
	check("and is paid for", boss:GetAttribute("Score") >= 350, boss:GetAttribute("Score"))
	for _, c in Siege.cores do
		if c.team == "Sokol" and not c.dead then
			c:hit(1e5, { player = boss, team = "Volk" }, c.at, nil)
		end
	end
	run(1)
	check("all three down: the siege is won", match:GetAttribute("Winner") == "Volk", match:GetAttribute("Winner"))
end

if only == nil or only == "streaks" then
	start("TeamDeathmatch", "Desert")
	spawn(boss)
	for i = 1, 12 do
		spawn(foe)
		run(Config.SHIELD)
		hurt(foe, boss, 200)
		run(0.1)
		if i == 2 then
			check("nothing for two", (boss:GetAttribute("Rewards") or "") == "")
		elseif i == 3 then
			check("three in a row: recon", boss:GetAttribute("Rewards") == "Recon")
		end
	end
	check("twelve in a row: everything", boss:GetAttribute("Rewards") == "Recon,Airstrike,Gunship,Barrage", boss:GetAttribute("Rewards"))
	op(foe, "Streak", "Airstrike", V3.zero)
	run(0.1)
	check("nobody calls what he has not earned", foe:GetAttribute("CoolAirstrike") == nil)
	op(boss, "Streak", "Recon")
	run(0.1)
	check("recon marks the enemy", (match:GetAttribute("ReconVolk") or 0) > 0 and match:GetAttribute("ReconSokol") == nil)
	-- an airstrike on a town
	local town = Match.folder and ground(0, 0)
	put(boss, ground(0, 300))
	spawn(foe)
	run(Config.SHIELD)
	put(foe, ground(0, 0))
	local streak = boss:GetAttribute("Streak")
	local before = #workspace_parts()
	op(boss, "Streak", "Airstrike", V3.new(0 / 0, 0, 0))
	op(boss, "Streak", "Airstrike", ground(0, 2400))
	check("not at a place far away", string.find(boss:GetAttribute("Rewards"), "Airstrike") ~= nil)
	op(boss, "Streak", "Airstrike", town)
	run(7)
	check("the airstrike kills", foe:GetAttribute("Alive") == false)
	check("and breaks houses", #workspace_parts() ~= before, #workspace_parts() - before)
	check("but does not feed the streak", boss:GetAttribute("Streak") == streak, boss:GetAttribute("Streak"))
	check("then it has to cool down", (boss:GetAttribute("CoolAirstrike") or 0) > E.game:GetService("Workspace"):GetServerTimeNow())
	-- the gunship
	spawn(foe)
	run(Config.SHIELD)
	put(foe, ground(700, 1300))
	put(boss, ground(700, 1500))
	op(boss, "Streak", "Gunship", ground(700, 1300))
	run(1)
	local ship = E.workspace:FindFirstChild("Gunship")
	check("the gunship arrives", ship ~= nil)
	run(12)
	check("and shoots what it sees", foe:GetAttribute("Alive") == false)
	run(18)
	check("and leaves again", E.workspace:FindFirstChild("Gunship") == nil)
	op(boss, "Streak", "Barrage", ground(300, 800))
	run(0.1)
	check("all rewards used", boss:GetAttribute("Rewards") == "", boss:GetAttribute("Rewards"))
	hurt(boss, foe, 500)
	run(0.2)
	check("dying ends the streak", boss:GetAttribute("Streak") == 0)
end

if only == nil or only == "turrets" then
	start("TeamDeathmatch", "Airbase")
	spawn(boss)
	local at = ground(-900, 1100)
	put(boss, at)
	run(0.3)
	local function aim()
		local head = boss.Character.Head.CFrame.Position
		return head, V3.new(0, -0.45, -1).Unit
	end
	local function build(id)
		boss:SetAttribute("Supplies", 220)
		local o, d = aim()
		op(boss, "Build", id, o, d, 0)
		run(0.4)
	end
	build("Sentry")
	check("a sentry gun stands", #Turrets.list == 1, #Turrets.list)
	spawn(foe)
	put(foe, at + V3.new(60, 0, -120))
	run(Config.SHIELD + 6)
	check("it shoots the enemy", foe:GetAttribute("Alive") == false, foe.Character and foe.Character:FindFirstChildOfClass("Humanoid") and foe.Character:FindFirstChildOfClass("Humanoid").Health)
	check("its owner is paid", boss:GetAttribute("Kills") == 1)
	check("without feeding the streak", boss:GetAttribute("Streak") == 0 or boss:GetAttribute("Streak") == nil)
	put(boss, at + V3.new(80, 0, 0))
	build("AATurret")
	check("a missile turret as well", #Turrets.list == 2, #Turrets.list)
	put(boss, at + V3.new(-80, 0, 0))
	build("Sentry")
	check("two are the limit", #Turrets.list == 2, #Turrets.list)
	local jet = Vehicles.spawn("Su-25", "Sokol", CF.new(at + V3.new(80, 260, -700)), { bot = "Dummy", velocity = V3.new(0, 0, 20) })
	jet.root.Anchored = true
	local hp = jet.hp
	run(9)
	check("the missiles find a jet", jet.dead or jet.hp < hp * 0.95, `{hp} -> {jet.hp}`)
	for _, t in table.clone(Turrets.list) do
		Weapons.blast(t.at, 14, 900, { player = foe, team = "Sokol" }, "test")
	end
	run(1.5)
	check("turrets can be destroyed", #Turrets.list == 0, #Turrets.list)

	-- melee, satchel, impact grenade
	spawn(boss)
	spawn(foe)
	run(Config.SHIELD)
	put(foe, at)
	put(boss, at + V3.new(0, 0, 6)) -- both look the same way: behind him
	run(0.2)
	local head = boss.Character.Head.CFrame.Position
	op(boss, "Melee", head, V3.new(0, 0, 1))
	run(0.7)
	local hum = foe.Character:FindFirstChildOfClass("Humanoid")
	check("a blow the other way hits nobody", hum.Health == 100)
	op(boss, "Melee", head, V3.new(0, 0, -1))
	run(0.2)
	check("a knife in the back is deadly", hum.Health <= 0, hum.Health)
	Profile.live[boss].data.gear["weapon:Satchel"] = true
	Profile.live[boss].data.gear["weapon:Impact"] = true
	local l = Profile.loadoutOf(boss)
	l.explosive = "Satchel"
	op(boss, "Loadout", l)
	spawn(boss)
	put(boss, at)
	run(1)
	head = boss.Character.Head.CFrame.Position
	op(boss, "Throw", "Frag", head, V3.new(0, -0.4, -1).Unit)
	run(1)
	check("a satchel charge is set down", boss:GetAttribute("Charges") == 1 and E.workspace:FindFirstChild("Satchel") ~= nil and boss:GetAttribute("Frags") == 1)
	local tank = Vehicles.spawn("T-55A", "Sokol", CF.new(at + V3.new(0, 0, -14)), { bot = "Dummy" })
	tank.root.Anchored = true
	put(boss, at + V3.new(0, 0, 90))
	op(boss, "Throw", "Frag", boss.Character.Head.CFrame.Position, V3.new(0, 0, -1))
	run(1)
	check("and set off by hand", boss:GetAttribute("Charges") == 0 and tank.hp < tank.d.hp * 0.8, tank.hp)
	l.explosive = "Impact"
	op(boss, "Loadout", l)
	spawn(boss)
	put(boss, at + V3.new(0, 0, 60))
	run(0.3)
	hp = tank.hp
	op(boss, "Throw", "Frag", boss.Character.Head.CFrame.Position, V3.new(0, 0.1, -1).Unit)
	run(1.5)
	check("an impact grenade goes off where it lands", tank.dead or tank.hp < hp, `{hp} -> {tank.hp}`)

	-- the guard
	local g0 = Guard.caught
	put(boss, at)
	for _ = 1, 90 do
		boss.Character:PivotTo(boss.Character.PrimaryPart.CFrame + V3.new(0, 0, -20 / 30))
		E.step(1 / 30)
	end
	check("running is allowed", Guard.caught == g0, Guard.caught)
	run(2)
	for _ = 1, 90 do
		boss.Character:PivotTo(boss.Character.PrimaryPart.CFrame + V3.new(0, 0, -150 / 30))
		E.step(1 / 30)
	end
	check("a speed hack is pulled back", Guard.caught > g0, Guard.caught)
	-- the cap
	for i = 1, 40 do
		local p = E.addPlayer("Crowd" .. i, 300 + i)
		E.join(p)
		op(p, "Team", "Any")
	end
	run(1)
	check("never more than fifteen a side", Match.headcount("Volk") == 15 and Match.headcount("Sokol") == 15, Match.headcount("Volk") .. " v " .. Match.headcount("Sokol"))
end

local n = 0
for m, c in E.errors do
	n += 1
	print("  x" .. c, string.match(m, "^[^\n]*\n?[^\n]*"))
end
print(if bad + n == 0 then "MODES OK" else `MODES FAILED: {bad} checks, {n} errors`)
process.exit(if bad + n == 0 then 0 else 1)
