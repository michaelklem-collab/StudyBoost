-- One soldier on a block map with the real client: how he moves, every way of loading a weapon,
-- the death screen and coming back. lune run tools/test-foot-arena [mode] [map]
-- SNAP_DIR=out writes pictures of what he sees.
local process = require("@lune/process")
local E = require("./engine")
local Snap = require("./snapshot")
local mode, map = process.args[1] or "TeamDeathmatch", process.args[2] or "CityWarfare"
local dir = process.env.SNAP_DIR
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
local Weapons = server.require("src/server/WeaponService")
local Profile = server.require("src/server/Profile")
E.game._p.CreatorId = 101
E.join(me)
E.enlist(me, server)
Match.admin(me, "Match", mode, map)
local client = E.side(false)
for _, q in client.require("src/client/Settings").PRESETS do
	q.tex = 32
end
client.run("src/client/Main.client")
E.legs = me
local folder = E.game:GetService("ReplicatedStorage"):FindFirstChild("Match")
local dt = 1 / 30
local n = 0
while not (folder:GetAttribute("Phase") == "Live" and folder:GetAttribute("Mode") == mode and folder:GetAttribute("Map") == map) do
	E.step(dt)
	n += 1
	assert(n < 6000, "never went live")
end
local Squad = server.require("src/server/Squad") -- nobody else on the field
for _ = 1, 40 do
	E.step(dt)
end
folder:SetAttribute("Bots", 0)
Squad.reset(Builder.world)
local function run(s, f)
	for _ = 1, math.ceil(s / dt) do
		E.step(dt)
		if f then
			f()
		end
	end
end
local function snap(name)
	if dir then
		Snap.gui(E, dir .. "/" .. name .. ".html")
		Snap.gui(E, dir .. "/" .. name .. ".panel.html", true)
		Snap.scene(E, dir .. "/" .. name .. ".json")
	end
end
local Motion = client.require("src/client/Motion")
local Soldier = client.require("src/client/Soldier")
local Hud = client.require("src/client/Hud")
local Fallen = client.require("src/client/Fallen")
local Controls = client.require("src/client/Controls")
run(2)
check(me:GetAttribute("Alive") == true and Soldier.active(), "comes in by himself")
check(Controls.enabled, "has the controls")
local function root()
	return me.Character.PrimaryPart
end
local function speed()
	local v = root().AssemblyLinearVelocity
	return math.sqrt(v.X * v.X + v.Z * v.Z)
end
-- the middle of the longest open street, looking along it
local g = Builder.world.grid
local V3, CF = require("@lune/roblox").Vector3, require("@lune/roblox").CFrame
local best, at, yaw = 0, nil, 0
for i = 2, g.sx - 3, 2 do
	local len = 0
	for k = 2, g.sz - 3 do
		local x, z = g.at.X + (i + 0.5) * 3, g.at.Z + (k + 0.5) * 3
		local h, last = Builder.world:height(x, z), Builder.world:height(x, z - 3)
		if h == last and h < 12 then
			len += 1
			if len > best then
				best, at = len, V3.new(x, h + 3, z)
			end
		else
			len = 0
		end
	end
end
print("      a street of", best, "blocks")
me.Character:PivotTo(CF.lookAt(at, at - V3.new(0, 0, 1)))
run(0.3)
local cam = E.workspace.CurrentCamera
local now = cam.CFrame.LookVector
local turn = math.atan2(-0, 1) - math.atan2(-now.X, -now.Z)
E.mouse(-turn / 0.0032, now.Y / 0.0032)
run(0.3)
check(cam.CFrame.LookVector.Z < -0.98, "looks along the street", cam.CFrame.LookVector)
local seen = {}
E.key("W", true)
run(0.1)
seen.first = speed()
run(0.6)
seen.walk = speed()
E.key("LeftShift", true)
run(0.7)
seen.run = speed()
snap("1-sprint")
E.key("C", true)
local top, low = 0, 0
run(0.35, function()
	top, low = math.max(top, speed()), math.max(low, Motion.low)
end)
check(Motion.sliding and me.Character:GetAttribute("Low") == 2, "slides out of a sprint", top)
snap("2-slide")
E.key("LeftShift", false)
run(0.9)
seen.crouch = speed()
check(me.Character:GetAttribute("Low") == 1 and Motion.low > 0.9, "crouches after it")
E.key("C", false)
E.key("W", false)
run(0.5)
check(speed() < 0.5 and Motion.low < 0.1 and me.Character:GetAttribute("Low") == nil, "stands up and stands still", speed())
check(seen.first < seen.walk * 0.85 and math.abs(seen.walk - 20) < 1 and math.abs(seen.run - 29 * 1.05) < 1.2 and top > 34 and math.abs(seen.crouch - 10) < 1.5, "walks, runs, slides and crouches at the right pace", seen.first, seen.walk, seen.run, top, seen.crouch)
local y0, high, dip = root().Position.Y, 0, 0
E.key("Space", true)
run(0.05)
E.key("Space", false)
run(1.1, function()
	high, dip = math.max(high, root().Position.Y - y0), math.max(dip, Motion.dip)
end)
check(high > 6 and high < 9 and dip > 0.2, "jumps over two blocks and lands on his feet", high, dip)

-- weapons: every way of loading. The one person with free access has them all.
local function arm(primary, side)
	local lo = Profile.loadoutOf(me)
	lo.primary, lo.sidearm = primary, side or "Makarov"
	Profile.live[me].data.loadout = lo
	Profile.live[me].data.gear["weapon:" .. primary] = true
	Profile.live[me].data.gear["weapon:" .. (side or "Makarov")] = true
	Weapons.arm(me, "Custom")
	Weapons.holding(me, 1)
	run(0.7)
end
local function mag(i)
	return me:GetAttribute("Mag" .. i)
end
local function click(s)
	E.key(nil, true, "MouseButton1")
	run(s or 0.04)
	E.key(nil, false, "MouseButton1")
end
arm("M16A4", "G18")
snap("3-m16")
click()
run(0.4)
check(mag(1) == 27, "a burst is three rounds", mag(1))
click(0.6)
run(0.3)
check(mag(1) == 24, "holding the trigger gives one burst", mag(1))
E.key("R", true)
E.key("R", false)
run(0.7)
check(Hud.soldier.reloading and me.Character:GetAttribute("Loading") == true, "changes the magazine", Hud.soldier.progress)
snap("4-reload")
E.key("Three", true)
E.key("Three", false)
run(2)
check(mag(1) == 24, "changing the weapon breaks it off", mag(1))
check(string.find(me.Character:GetAttribute("Held"), "^G18") ~= nil, "pistol in the hand", me.Character:GetAttribute("Held"))
click(0.5)
run(0.2)
check(mag(3) <= 12, "the automatic pistol empties itself", mag(3))
snap("5-pistol")
E.key("One", true)
E.key("One", false)
run(0.6)
E.key("R", true)
E.key("R", false)
run(2.2)
check(mag(1) == 30, "loaded", mag(1))
arm("M870")
for _ = 1, 3 do
	click()
	run(0.3)
	if _ == 1 then
		snap("6-pump")
	end
	run(0.6)
end
check(mag(1) == 3, "one shell per pull", mag(1))
E.key("R", true)
E.key("R", false)
run(1.4)
local part = mag(1)
snap("7-shells")
check(part == 5, "shell after shell", part)
click()
run(0.35)
check(mag(1) == part - 1 and not Hud.soldier.reloading, "a shot breaks it off", mag(1))
run(0.5)
E.key("R", true)
E.key("R", false)
run(3.4)
check(mag(1) == 6 and not Hud.soldier.reloading, "until it is full", mag(1))
arm("G22")
click()
run(0.6)
snap("8-bolt")
E.key("Two", true)
E.key("Two", false)
run(0.6)
click()
run(1.8)
snap("9-rocket")
run(3)
check(mag(2) == 1, "a new rocket on the tube", mag(2))

-- down and back
local hum = me.Character:FindFirstChildOfClass("Humanoid")
hum:SetAttribute("KillerBot", "Turbo-7")
hum:SetAttribute("KillerSide", "Sokol")
hum:SetAttribute("Weapon", "SVD Dragunov")
hum:SetAttribute("Head", true)
hum:TakeDamage(500)
run(0.8)
check(not me:GetAttribute("Alive") and Fallen.duels["Turbo-7"] ~= nil, "death screen", (me:GetAttribute("RespawnAt") or 0) - E.now)
snap("10-death")
run(3.4)
check(me:GetAttribute("Alive") == true, "back after three seconds")
hum = me.Character:FindFirstChildOfClass("Humanoid")
hum:TakeDamage(500)
run(0.5)
Fallen.choosing = true
run(5)
check(not me:GetAttribute("Alive"), "waits while he looks at his weapons")
snap("11-deploy")
E.game:GetService("ReplicatedStorage").Net.Action:FireServer("Spawn", "Breacher")
run(1)
check(me:GetAttribute("Alive") == true and me:GetAttribute("Kit") == "Breacher" and not Fallen.choosing, "goes in with another kit", me:GetAttribute("Kit"))
hum = me.Character:FindFirstChildOfClass("Humanoid")
hum:TakeDamage(500)
run(4.5)
check(me:GetAttribute("Kit") == "Breacher" and me:GetAttribute("Alive"), "and comes back with it")
E.key("Tab", true)
run(1.4)
snap("12-scores")
E.key("Tab", false)
me:SetAttribute("Score", 900)
Match.admin(me, "EndRound")
run(5)
snap("13-end")
check(folder:GetAttribute("Phase") == "End", "the last screen")
run(10.5)
snap("14-vote")
check(folder:GetAttribute("Phase") == "Vote" and folder:GetAttribute("ModeOption1") ~= nil and folder:GetAttribute("MapOption1") == nil, "first the mode")
run(12.5)
snap("15-vote")
check(folder:GetAttribute("MapOption1") ~= nil, "then the map")
for m, c in E.errors do
	bad += 1
	print("  x" .. c, m)
end
print(if bad == 0 then "FOOT OK" else "FOOT FAILED: " .. bad)
process.exit(if bad == 0 then 0 else 1)
