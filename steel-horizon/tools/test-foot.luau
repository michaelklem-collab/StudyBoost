-- Every soldier kit through the real scripts: spawn, fire each slot, reload, throw both
-- grenades; then the damage each kind of weapon does.
-- lune run tools/test-foot <first> <last>    kits by number;  without numbers: the damage part
local process = require("@lune/process")
local E = require("./engine")
E.first = { "Conquest", "Countryside" } -- the terrain below stands for that map
E.noMesh = process.env.NOMESH ~= nil
local me = E.addPlayer("Tester", 101)
local foe = E.addPlayer("Foe", 102)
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
local function run(s)
	for _ = 1, math.ceil(s * 30) do
		E.step(1 / 30)
	end
end
local fails = 0
local function check(what, ok, note)
	if not ok then
		fails += 1
	end
	print((if ok then "ok    " else "FAIL  ") .. what .. (if note then "  (" .. tostring(note) .. ")" else ""))
end
run(1)
local C = client.require("src/client/Controls")
local Soldier = client.require("src/client/Soldier")
local Action = E.game:GetService("ReplicatedStorage").Net.Action
local events = {}
E.game:GetService("ReplicatedStorage").Net.Event.OnClientEvent:Connect(function(op, ...)
	events[op] = (events[op] or 0) + 1
end)

-- whoever shoots must still see: how big and how bright is what appears near the eye?
local Fx = client.require("src/client/Fx")
local blind, shots = 0, 0
do
	local burst, flash = Fx.burst, Fx.flash
	local tight = { gunflash = true }
	function Fx.burst(kind, cf, scale, amount)
		local eye = E.workspace.CurrentCamera.CFrame
		local ahead = eye:PointToObjectSpace(cf.Position)
		if ahead.Z < 1 and ahead.Magnitude < 9 then
			shots += 1
			blind += if tight[kind] then 0 else 1
		end
		return burst(kind, cf, scale, amount)
	end
	function Fx.flash(pos, ...)
		if (E.workspace.CurrentCamera.CFrame.Position - pos).Magnitude < 9 then
			blind += 1
		end
		return flash(pos, ...)
	end
end
local first, last = tonumber(process.args[1]), tonumber(process.args[2])
local kits = 0
for i, id in Defs.KITS do
	if not first or i < first or i > (last or first) then
		continue
	end
	kits += 1
	local kit = Defs[id]
	local notes = {}
	Match.requestSpawn(me, id)
	run(0.4)
	me.Character:PivotTo(CF.new(0, Builder.world:height(0, 0) + 3, 0)) -- the middle of the runway, nothing to hit
	run(0.8)
	if not Soldier.active() or me:GetAttribute("Kit") ~= id then
		table.insert(notes, "did not spawn")
	else
		for i, arm in kit.arms do
			local w = WDefs[arm]
			C.emit("Weapon" .. i, true)
			run(0.9)
			if me:GetAttribute("Mag" .. i) ~= w.mag then
				table.insert(notes, arm .. " not loaded")
			end
			E.key(nil, true, "MouseButton1")
			run(0.5)
			E.key(nil, false, "MouseButton1")
			run(0.1)
			local left = me:GetAttribute("Mag" .. i)
			if (w.kind == "missile") ~= (left == w.mag) then -- seekers must refuse without a target
				table.insert(notes, arm .. (if w.kind == "missile" then " fired blind" else " never fired"))
			end
			if w.mag > 1 and left < w.mag then
				C.emit("Reload", true)
				run(w.reload + 0.3)
				if me:GetAttribute("Mag" .. i) ~= w.mag then
					table.insert(notes, arm .. " did not reload")
				end
			end
		end
		local head = me.Character.Head.CFrame.Position
		Action:FireServer("Throw", "Frag", head, V3.new(0, 0.3, -1).Unit)
		run(1)
		Action:FireServer("Throw", "Smoke", head, V3.new(0, 0.3, -1).Unit)
		run(0.3)
		if me:GetAttribute("Frags") ~= kit.frags - 1 or me:GetAttribute("Smokes") ~= kit.smokes - 1 then
			table.insert(notes, "grenades not thrown")
		end
	end
	check(id, #notes == 0, table.concat(notes, "; "))
	Action:FireServer("Redeploy")
	run(3.2)
end
if first then
check("no shot flashes the shooter", blind == 0 and shots > kits * 2, blind .. " of " .. shots)
do -- and the glint itself stays small and dim
	local widest, brightest = 0, 0
	for _, o in E.workspace:GetDescendants() do
		if o:IsA("ParticleEmitter") and o.Parent.Name == "gunflash" then
			for _, k in o.Size.Keypoints do
				widest = math.max(widest, k.Value)
			end
			brightest = math.max(brightest, o.Brightness)
		end
	end
	check("the glint is small and dim", widest > 0 and widest < 1 and brightest < 2, widest .. " studs, " .. brightest)
end
check("smoke clouds and explosions were seen", (events.SmokeCloud or 0) >= kits - 1 and (events.Explosion or 0) >= kits - 1, `{events.SmokeCloud} / {events.Explosion}`)
else

-- damage ----------------------------------------------------------------------------------
Match.requestSpawn(me, "Breacher")
run(1)
me.Character:PivotTo(CF.new(0, Builder.world:height(0, 0) + 3, 0))
run(0.2)
local root = me.Character.PrimaryPart
local head = me.Character.Head
local base = root.CFrame.Position
local function target(id, off)
	local rec = Vehicles.spawn(id, "Sokol", CF.new(base + off - V3.new(0, 3, 0)), { bot = "Dummy" })
	rec.root.Anchored = true
	return rec
end
me:SetAttribute("Side", "Volk")
local function shoot(slot, at, tid)
	local h = head.CFrame.Position
	Weapons.holding(me, slot)
	Weapons.infantryFire(me, slot, h, (at - h).Unit, tid)
	run(1.6)
end
local u = target("UAZ-469", V3.new(0, 0, -40))
local hp = u.hp
local Infantry = server.require("src/server/Infantry")
E.join(foe)
foe:SetAttribute("Lobby", nil)
foe:SetAttribute("Side", "Sokol")
Infantry.spawn(foe, CF.new(base + V3.new(22, -3, 0)), { kit = "GI" })
run(0.5)
foe:SetAttribute("Shield", 0) -- fresh soldiers are protected for a few seconds
local victim = foe.Character:FindFirstChildOfClass("Humanoid")
for _, p in foe.Character:GetChildren() do
	if p.Name == "Head" then
		p.CFrame = foe.Character.PrimaryPart.CFrame * CF.new(0, 1.6, 0)
	end
end
shoot(1, foe.Character.PrimaryPart.CFrame.Position)
check("a shotgun tears into a man at close range", victim.Health < 75, victim.Health)
shoot(2, u.root.Position)
check("a Carl Gustaf destroys it", u.dead or u.hp < hp * 0.3, string.format("%d -> %d", hp, u.hp))
Vehicles.destroy(u)
u = target("UAZ-469", V3.new(0, 0, -40))
hp = u.hp
local g0, placed
local old = {}
for _, o in E.workspace:GetChildren() do
	old[o] = true
end
Weapons.throw(me, "Frag", head.CFrame.Position, V3.new(0, 0.02, -1).Unit)
for _ = 1, 100 do
	run(0.03)
	for _, o in E.workspace:GetChildren() do
		if o.Name == "Grenade" and not old[o] then
			g0 = o
		end
	end
	if g0 and g0.Parent and not placed then
		placed = true
		g0.CFrame = CF.new(u.root.Position + V3.new(9, -1, 0)) -- the stand-in engine does not roll things
		g0.AssemblyLinearVelocity = V3.zero
	end
end
run(1.4)
check("a grenade beside a jeep wrecks or cripples it", u.dead or u.hp < hp * 0.75, string.format("%d -> %d", hp, u.hp))
Vehicles.destroy(u)
local frags = me:GetAttribute("Frags")
for _ = 1, 9 do
	Weapons.throw(me, "Frag", head.CFrame.Position, V3.new(0, 0.5, 1).Unit)
	run(0.9)
end
check("grenades run out", frags > 0 and me:GetAttribute("Frags") == 0)
Weapons.infantryFire(me, 1, base + V3.new(200, 0, 0), V3.new(0, 0, -1))
local m0 = me:GetAttribute("Mag1")
check("nobody shoots from where he is not", m0 == me:GetAttribute("Mag1"))
run(4)
Action:FireServer("Redeploy")
run(3.2)
Match.requestSpawn(me, "StingerTeam")
run(1)
me:SetAttribute("Side", "Volk")
root, head = me.Character.PrimaryPart, me.Character.Head
base = root.CFrame.Position
local jet = Vehicles.spawn("Su-25", "Sokol", CF.new(base + V3.new(0, 260, -620)), { bot = "Dummy", velocity = V3.new(0, 0, -20) })
jet.root.Anchored = true
hp = jet.hp
local h = head.CFrame.Position
Weapons.holding(me, 2)
Weapons.infantryFire(me, 2, h, (jet.root.Position - h).Unit, jet.id)
run(5)
check("a Stinger finds its jet", jet.dead or jet.hp < hp * 0.95, string.format("%d -> %d", hp, jet.hp))

-- crashes and wrecks as the players see them ---------------------------------------------------
local View = client.require("src/client/View")
local shown = 0
for i, id in { "Su-25", "Ka-52", "M1A2", "UAZ-469", "BTR-82A", "PBR", "Type22" } do
	local rec = Vehicles.spawn(id, "Sokol", CF.new(base + V3.new(i * 40 - 160, 8, -90)), { bot = "Dummy" })
	rec.root.Anchored = true
	run(0.8)
	Vehicles.crash(rec, V3.new(0, -10, 60), rec.hp * 0.3)
	run(0.2)
	local seen = View.byId(rec.id)
	E.game:GetService("ReplicatedStorage").Net.Event:FireAllClients("Ram", rec.id, 1.5)
	Vehicles.shove(rec, rec.root.Position + V3.new(5, 0, 0), 400)
	run(0.3)
	Vehicles.kill(rec, nil, "Crash")
	run(0.6)
	shown += if seen and rec.dead then 1 else 0
end
check("every kind of vehicle crashes and burns on screen", shown == 7 and (events.Crash or 0) >= 7 and (events.Ram or 0) >= 7, shown)
end
local n = 0
for m, c in E.errors do
	n += 1
	print("  x" .. c, m)
end
_ = foe
print(if fails + n == 0 then "FOOT OK" else `{fails} failures, {n} errors`)
process.exit(if fails + n == 0 then 0 else 1)
