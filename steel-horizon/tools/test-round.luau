-- A whole round: deploy, get destroyed, respawn, end the round, vote, load the next battle.
local process = require("@lune/process")
local E = require("./engine")
E.first = { "Conquest", "Countryside" } -- the terrain below stands for that map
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
E.game._p.CreatorId = 101
E.join(me)
E.enlist(me, server)
local client = E.side(false)
for _, q in client.require("src/client/Settings").PRESETS do
	q.tex = 32
end
client.run("src/client/Main.client")
local match = E.game:GetService("ReplicatedStorage"):FindFirstChild("Match")
local Action = E.game:GetService("ReplicatedStorage").Net.Action
local Pilot = client.require("src/client/Pilot")
local bad = 0
local function until_(what, limit, f)
	local t0 = E.now
	while not f() do
		if E.now - t0 > limit then
			print(string.format("FAIL  %s (waited %d s)", what, limit))
			bad += 1
			return
		end
		E.step(1 / 30)
	end
	print(string.format("ok    %s (%.1f s)", what, E.now - t0))
end
-- the vehicle stands on the base; press E as soon as it is there
local function climb(id)
	for _, x in Vehicles.list do
		if x.forPlayer == me and x.type == id and me.Character then
			Action:FireServer("Enter", x.id)
		end
	end
end
until_("battle loads", 60, function()
	return match:GetAttribute("Phase") == "Live" and match:GetAttribute("Map") == "Countryside"
end)
Match.admin(me, "Bots", 0)
Action:FireServer("Spawn", "T-90M")
until_("deploys in a tank", 5, function()
	climb("T-90M")
	return Pilot.view and Pilot.view.type == "T-90M"
end)
-- a tampered client: none of these may fire
local nan = 0 / 0
local Fire = E.game:GetService("ReplicatedStorage").Net.Fire
local hull = Pilot.view.model.PrimaryPart or Pilot.view.root
local before = Pilot.view.model:GetAttribute("Ammo1")
local V3 = require("@lune/roblox").Vector3
for _, shot in { { hull.Position, V3.new(nan, nan, nan) }, { V3.new(nan, 0, 0), V3.zAxis }, { hull.Position + V3.new(900, 0, 0), V3.zAxis }, { hull.Position, V3.zAxis * 50 }, { "x", 3 } } do
	Fire:FireServer(1, shot[1], shot[2])
	E.step(1 / 30)
end
Fire:FireServer(nan, hull.Position, V3.zAxis)
Fire:FireServer({}, nil, nil)
E.step(1 / 30)
if Pilot.view.model:GetAttribute("Ammo1") ~= before then
	print("FAIL  a forged shot was accepted")
	bad += 1
else
	print("ok    forged shots refused")
end
local v = Vehicles.of and Vehicles.of(me) or nil
if not v then
	for _, x in Vehicles.list do
		if x.model:GetAttribute("Pilot") == me.UserId then
			v = x
		end
	end
end
Vehicles.damage(v, 1e6, { pen = 2000, weapon = "test" })
until_("destroyed: crew lost", 8, function()
	return me:GetAttribute("Alive") == false and not Pilot.view
end)
print("      deaths", me:GetAttribute("Deaths"), "tickets", match:GetAttribute("ScoreVolk"), match:GetAttribute("ScoreSokol"))
local wait = me:GetAttribute("RespawnAt") - E.game:GetService("Workspace"):GetServerTimeNow()
print(string.format("      respawn delay %.1f s", wait))
local again = E.now
until_("can deploy again", 20, function()
	Action:FireServer("Spawn", "BTR-82A")
	climb("BTR-82A")
	return Pilot.view and Pilot.view.type == "BTR-82A"
end)
if E.now - again < wait - 0.5 then
	print("FAIL  redeployed before the respawn delay was over")
	bad += 1
end
Match.admin(me, "EndRound")
until_("round ends", 10, function()
	return match:GetAttribute("Phase") == "End"
end)
local lead = if match:GetAttribute("ScoreVolk") > match:GetAttribute("ScoreSokol") then "Volk" else "Sokol"
print("      winner", match:GetAttribute("Winner"), match:GetAttribute("ScoreVolk"), match:GetAttribute("ScoreSokol"))
if match:GetAttribute("Winner") ~= lead then
	print("FAIL  the side with more tickets did not win")
	bad += 1
end
until_("vote opens", 40, function()
	return match:GetAttribute("Phase") == "Vote"
end)
for i = 1, 4 do
	print("      options", match:GetAttribute("ModeOption" .. i), match:GetAttribute("MapOption" .. i))
end
Action:FireServer("Vote", "Mode", 9)
Action:FireServer("Vote", "Lunch", 1)
Action:FireServer("Vote", "Mode", 0 / 0)
Action:FireServer("Vote", "Mode", 2)
Action:FireServer("Vote", "Map", 3) -- not yet
until_("vote for the mode counted", 3, function()
	return match:GetAttribute("ModeVotes2") == 1
end)
until_("then the maps of that mode", 30, function()
	return match:GetAttribute("VotedMode") == match:GetAttribute("ModeOption2") and match:GetAttribute("MapOption3") ~= nil
end)
if match:GetAttribute("MapVotes3") ~= 0 then
	print("FAIL  a vote for a map came too early and counted")
	bad += 1
end
local want = match:GetAttribute("ModeOption2") .. "|" .. match:GetAttribute("MapOption3")
Action:FireServer("Vote", "Map", 3)
until_("vote for the map counted", 3, function()
	return match:GetAttribute("MapVotes3") == 1
end)
until_("next battle is live", 90, function()
	return match:GetAttribute("Phase") == "Live"
end)
local got = match:GetAttribute("Mode") .. "|" .. match:GetAttribute("Map")
print("      wanted", want, "got", got)
if want ~= got then
	print("FAIL  the vote was not followed")
	bad += 1
end
local rules = server.require("src/shared/Defs/Modes").on(match:GetAttribute("Mode"), match:GetAttribute("Map"))
local classes = rules.classes
local ride = if table.find(classes, "tank") then "T-14" elseif table.find(classes, "jet") then "MiG-29" else "BMP-2"
Action:FireServer("Spawn", ride)
until_("deploys in the new battle", 6, function()
	climb(ride)
	return if rules.arena then me:GetAttribute("Alive") else Pilot.view and Pilot.view.type == ride
end)
local n = 0
for m, c in E.errors do
	n += 1
	print("  x" .. c, string.match(m, "^[^\n]*"))
end
print(if n + bad == 0 then "ROUND OK" else "ROUND FAILED")
process.exit(if n + bad == 0 then 0 else 1)
