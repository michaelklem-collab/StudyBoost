-- Lobby servers and battle servers: queues, countdown, finding or opening a battle, the way back,
-- and what happens when teleporting does not work.
-- lune run tools/test-hub <lobby|battle|broken>      SNAP_DIR=out also writes pictures
local process = require("@lune/process")
local E = require("./engine")
local Snap = require("./snapshot")
local dir = process.env.SNAP_DIR
local part = process.args[1] or "lobby"
E.hub, E.countdown = true, 6
local bad = 0
local function check(what, ok, extra)
	print((if ok then "ok    " else "FAIL  ") .. what .. (if ok or extra == nil then "" else "   got " .. tostring(extra)))
	bad += if ok then 0 else 1
end
if part == "battle" then
	E.game._p.PrivateServerId = "room-7"
	E.memory["hash SH_info"] = { ["room-7"] = { { mode = "FreeForAll", map = "SnowBase" } } }
end
E.game._p.PlaceId = 55
E.noTeleport = part == "broken"
E.boards.SH_kills = { ["900"] = 4210, ["901"] = 3999, ["902"] = 12 }
E.boards.SH_xp = { ["900"] = 910000, ["901"] = 45000 }
local me = E.addPlayer("Tester", 101)
local server = E.side(true)
local Builder = server.require("src/server/MapBuilder")
server.run("src/server/Main.server")
E.world = function()
	return Builder.world
end
local Matchmaker = server.require("src/server/Matchmaker")
local Match = server.require("src/server/MatchService")
local Lobby = server.require("src/server/Lobby")
E.join(me)
local client = E.side(false)
for _, q in client.require("src/client/Settings").PRESETS do
	q.tex = 32
end
client.run("src/client/Main.client")
local Action = E.game:GetService("ReplicatedStorage").Net.Action
local match = E.game:GetService("ReplicatedStorage"):FindFirstChild("Match")
local gui = me:FindFirstChild("PlayerGui")
local function run(s)
	for _ = 1, math.ceil(s * 30) do
		E.step(1 / 30)
	end
end
local function snap(name)
	if dir then
		Snap.gui(E, dir .. "/" .. name .. ".html")
		Snap.scene(E, dir .. "/" .. name .. ".json")
	end
end
local function says(want)
	for _, o in gui:GetDescendants() do
		if (o:IsA("TextLabel") or o:IsA("TextButton")) and string.find(o.Text, want, 1, true) then
			local q = o
			while q and q ~= gui do
				if (q:IsA("GuiObject") and not q.Visible) or (q:IsA("ScreenGui") and not q.Enabled) then
					break
				end
				q = q.Parent
			end
			if q == gui then
				return o
			end
		end
	end
	return nil
end
local function others(n)
	local list = {}
	for i = 1, n do
		local p = E.addPlayer("P" .. i, 200 + i)
		E.join(p)
		list[i] = p
	end
	run(1)
	return list
end
run(3)

if part == "lobby" then
	check("an ordinary server is a lobby, with no battle", Matchmaker.role == "lobby" and not Match.live and match:GetAttribute("Phase") == "Lobby" and me:GetAttribute("Lobby") == true)
	says("PLAY").Activated:Fire()
	run(1)
	check("the modes are there", says("CHOOSE A GAME MODE") ~= nil)
	snap("hub-modes")
	Action:FireServer("Mode", "Domination")
	run(1)
	check("in the queue, with a countdown", me:GetAttribute("ModePick") == "Domination" and match:GetAttribute("WaitDomination") == 1 and says("STARTS IN 19") ~= nil, says("STARTS IN") and says("STARTS IN").Text)
	snap("hub-queue")
	says("LEAVE QUEUE").Activated:Fire()
	run(0.5)
	check("and out again", me:GetAttribute("ModePick") == nil and match:GetAttribute("WaitDomination") == 0 and match:GetAttribute("GoDomination") == nil)
	Lobby.onPortal(me, "TeamDeathmatch")
	run(0.3)
	check("a portal leads into the queue", me:GetAttribute("ModePick") == "TeamDeathmatch")
	local ps = others(8)
	for i = 1, 7 do
		Action.OnServerEvent:Fire(ps[i], "Mode", "TeamDeathmatch")
	end
	Lobby.onGate(ps[8], "Volk")
	run(0.5)
	check("a gate leads into the fullest queue", ps[8]:GetAttribute("ModePick") == "TeamDeathmatch" and match:GetAttribute("WaitTeamDeathmatch") == 9)
	check("a full queue does not wait long", match:GetAttribute("GoTeamDeathmatch") - E.workspace:GetServerTimeNow() <= 5)
	run(7)
	local trip = E.trips[1]
	check("nine leave together, to a server of their own", #E.trips == 1 and #trip.players == 9 and trip.id ~= nil and trip.place == 55 and trip.data.room == trip.id, #E.trips)
	check("the screen says so", says("OFF TO BATTLE") ~= nil)
	local room = E.memory["hash SH_info"][trip.id][1]
	check("the new server will know what to play", room.mode == "TeamDeathmatch" and room.map ~= nil)
	-- the others are gone; one more comes and joins the same battle
	for _, p in ps do
		E.leave(p)
	end
	local late = E.addPlayer("Late", 400)
	E.join(late)
	run(1)
	Action.OnServerEvent:Fire(late, "Mode", "TeamDeathmatch")
	run(22)
	check("a latecomer goes to the battle that is running", E.trips[2] and E.trips[2].id == trip.id, E.trips[2] and E.trips[2].id)
	local v = E.memory["sorted SH_rooms_TeamDeathmatch"][trip.id][1]
	check("his place is claimed", v.claim == 10 or v.claim == 1, v.claim)
	E.memory["sorted SH_rooms_TeamDeathmatch"][trip.id][1].n = v.max
	E.leave(late)
	local more = E.addPlayer("More", 401)
	E.join(more)
	run(1)
	Action.OnServerEvent:Fire(more, "Mode", "TeamDeathmatch")
	run(22)
	check("a full battle is left alone", E.trips[3] and E.trips[3].id ~= trip.id)
	run(12)
	check("whoever never arrives may choose again", me:GetAttribute("ModePick") == nil and me:GetAttribute("Travel") == nil or Matchmaker.role == "both", Matchmaker.role)
	if dir then -- a walk around the hall
		local CF, V3 = require("./env").env.CFrame, require("./env").env.Vector3
		local at = CF.new(server.require("src/shared/Config").LOBBY)
		for i, q in { { V3.new(0, 14, 96), V3.new(-30, 12, -60) }, { V3.new(60, 22, -70), V3.new(0, 8, 100) }, { V3.new(-20, 12, 20), V3.new(-146, 9, 20) }, { V3.new(-30, 20, 70), V3.new(-88, 14, 20) } } do
			E.workspace.CurrentCamera.CFrame = E.lookAt((at * CF.new(q[1])).Position, (at * CF.new(q[2])).Position)
			Snap.scene(E, dir .. "/hub-hall" .. i .. ".json")
		end
	end
elseif part == "battle" then
	check("a reserved server is for battle", Matchmaker.role == "battle")
	check("whoever arrives has a side, and no hall", me:GetAttribute("Corner") ~= nil and not me:GetAttribute("Lobby"))
	local n = 0
	while match:GetAttribute("Phase") ~= "Live" do
		E.step(1 / 30)
		n += 1
		assert(n < 6000, "never went live")
	end
	check("it plays what the lobby asked for", match:GetAttribute("Mode") == "FreeForAll" and match:GetAttribute("Map") == "SnowBase")
	while match:GetAttribute("StartsAt") - E.workspace:GetServerTimeNow() > 1.6 do
		E.step(1 / 30)
	end
	local root = me.Character and me.Character.PrimaryPart
	check("he is in while the countdown runs", me:GetAttribute("Alive") == true and root ~= nil)
	local at = root.Position
	E.legs = me
	E.key("W", true)
	run(1)
	snap("hub-countdown")
	check("nobody walks before GO", (root.Position - at).Magnitude < 2, (root.Position - at).Magnitude)
	local Weapons = server.require("src/server/WeaponService")
	local head = me.Character:FindFirstChild("Head").Position
	check("nobody fires before GO", Weapons.soldier(me, head, require("@lune/roblox").Vector3.new(0, 0, -1)) == nil)
	run(2.4)
	check("then he does", (root.Position - at).Magnitude > 6 and Weapons.soldier(me, me.Character:FindFirstChild("Head").Position, require("@lune/roblox").Vector3.new(0, 0, -1)) ~= nil, (root.Position - at).Magnitude)
	E.key("W", false)
	run(8)
	local v = E.memory["sorted SH_rooms_FreeForAll"]["room-7"]
	check("the server says that it is there", v and v[1].n == 1 and v[1].max >= 2, v and v[1].n)
	Action:FireServer("Quit")
	run(1)
	check("the way back is a public server", #E.trips == 1 and E.trips[1].public == true and E.trips[1].players[1] == me, #E.trips)
else
	Action:FireServer("Mode", "Elimination")
	run(30)
	check("without teleports it becomes a complete server", Matchmaker.role == "both" and match:GetAttribute("Role") == "both", Matchmaker.role)
	local n = 0
	while match:GetAttribute("Phase") ~= "Live" do
		E.step(1 / 30)
		n += 1
		assert(n < 6000, "never went live")
	end
	check("and plays what was asked for", match:GetAttribute("Mode") == "Elimination", match:GetAttribute("Mode"))
	Action:FireServer("Mode", "Elimination")
	run(0.5)
	Action:FireServer("Team", "Volk")
	run(4)
	check("with a team and a soldier", me:GetAttribute("Side") == "Volk" and me:GetAttribute("Alive") == true)
end
for e in E.errors do
	check("no errors", false, e)
end
print(if bad == 0 then "HUB OK" else bad .. " FAILED")
process.exit(if bad == 0 then 0 else 1)
