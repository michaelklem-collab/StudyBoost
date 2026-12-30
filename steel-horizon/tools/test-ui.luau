-- Every menu with a real player pressing its buttons: main menu, armory, deploy screen, key
-- changes, killstreaks, emotes, building, victory screen and vote.
-- lune run tools/test-ui <menus|battle|end>      SNAP_DIR=out also writes pictures of each step
local process = require("@lune/process")
local E = require("./engine")
E.first = { "Conquest", "Countryside" } -- the terrain below stands for that map
local Snap = require("./snapshot")
local dir = process.env.SNAP_DIR
local part = process.args[1] or "menus"
local me = E.addPlayer("Tester", 101)
local server = E.side(true)
local Builder = server.require("src/server/MapBuilder")
function Builder.terrain(w)
	for i = 0, if dir then 7 else -1 do
		local region, channels = Builder.chunk(w, i * 3 - 12, i * 2 - 8)
		E.workspace.Terrain:WriteVoxelChannels(region, 4, channels)
	end
end
server.run("src/server/Main.server")
E.world = function()
	return Builder.world
end
local Match = server.require("src/server/MatchService")
local Profile = server.require("src/server/Profile")
local Streaks = server.require("src/server/Streaks")
local Weapons = server.require("src/server/WeaponService")
local Config = server.require("src/shared/Config")
local env = require("./env").env
local V3, CF = env.Vector3, env.CFrame
E.game._p.CreatorId = 101
E.join(me)
if part ~= "menus" then
	E.enlist(me, server)
	Match.admin(me, "Match", "TeamDeathmatch", process.args[2] or "Forest")
end
local client = E.side(false)
for _, q in client.require("src/client/Settings").PRESETS do
	q.tex = tonumber(process.env.TEX) or 32
end
client.run("src/client/Main.client")
local C = client.require("src/client/Controls")
local Settings = client.require("src/client/Settings")
local Menu = client.require("src/client/Menu")
local Armory = client.require("src/client/Armory")
local Victory = client.require("src/client/Victory")
local Soldier = client.require("src/client/Soldier")
local Wallet = client.require("src/client/Wallet")
local Hud = client.require("src/client/Hud")
local match = E.game:GetService("ReplicatedStorage"):FindFirstChild("Match")
local Action = E.game:GetService("ReplicatedStorage").Net.Action
local gui = me:FindFirstChild("PlayerGui")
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
local function snap(name)
	if dir then
		run(0.3)
		Snap.gui(E, dir .. "/" .. name .. ".html")
		Snap.scene(E, dir .. "/" .. name .. ".json")
	end
end
-- is it on the screen, with everything it stands in?
local function visible(o): boolean
	while o and o ~= gui do
		if (o:IsA("GuiObject") and not o.Visible) or (o:IsA("ScreenGui") and not o.Enabled) then
			return false
		end
		o = o.Parent
	end
	return o == gui
end
local function find(screen, want)
	for _, o in gui:FindFirstChild(screen):GetDescendants() do
		if o:IsA("TextButton") and visible(o) and (o.Text == want or o.Name == want) then
			return o
		end
	end
	return nil
end
local function press(screen, want): boolean
	local b = find(screen, want)
	if not b then
		check("there is a button " .. want, false)
		return false
	end
	b.Activated:Fire()
	run(0.15)
	return true
end
local function shows(screen, want): boolean
	for _, o in gui:FindFirstChild(screen):GetDescendants() do
		if (o:IsA("TextLabel") or o:IsA("TextButton")) and visible(o) and string.find(o.Text, want, 1, true) then
			return true
		end
	end
	return false
end
local limit = 0
while not (match:GetAttribute("Phase") == "Live" and (part == "menus" or match:GetAttribute("Mode") == "TeamDeathmatch")) do
	E.step(1 / 30)
	limit += 1
	assert(limit < 6000, "the map never loaded")
end
if part ~= "menus" then
	Match.admin(me, "Bots", 0)
end
run(1.5)

if part == "menus" then
	-- main menu ---------------------------------------------------------------------------
	check("the main menu is the first thing", find("Lobby", "PLAY") ~= nil and find("Lobby", "ARMORY") ~= nil and find("Lobby", "SHOP") ~= nil and find("Lobby", "SETTINGS") ~= nil)
	check("with level and credits", shows("Lobby", "LEVEL 1") and shows("Lobby", "CREDITS"))
	snap("ui-main")
	press("Lobby", "SHOP")
	check("the store opens", Menu.modal ~= nil and shows("Menu", "PASSES"))
	Menu.modal()
	press("Lobby", "HOW TO PLAY")
	check("the manual opens", shows("Menu", "KILLSTREAKS") or shows("Menu", "TOUCH"))
	Menu.modal()
	-- settings and buttons ------------------------------------------------------------------
	press("Lobby", "SETTINGS")
	check("the settings open", shows("Menu", "Music"))
	press("Menu", "CHANGE")
	snap("ui-buttons")
	press("Menu", "BindFlares1")
	E.key("Q", true)
	E.key("Q", false)
	run(0.2)
	check("a new key for the knife", C.LABEL.Flares == "Q", C.LABEL.Flares)
	press("Menu", "BindStreak2")
	E.key("ButtonB", true, "Gamepad1")
	E.key("ButtonB", false, "Gamepad1")
	run(0.2)
	check("a new controller button, and the old owner gets the other one", C.keyName(C.BINDS.Streak[2]) == "B" and C.keyName(C.BINDS.Flares[2]) == "L1", C.keyName(C.BINDS.Streak[2]) .. " " .. C.keyName(C.BINDS.Flares[2]))
	press("Menu", "BindReload1")
	E.key("W", true)
	E.key("W", false)
	run(0.2)
	check("walking keys cannot be taken", C.LABEL.Reload == "R", C.LABEL.Reload)
	Settings.set("volume", 0.3)
	Menu.modal()
	run(2)
	C.load(nil)
	Settings.set("volume", 0.8)
	Profile.push(me)
	run(0.5)
	check("both are stored with the profile", Wallet.prefs and Wallet.prefs["key.Flares"] == "Q" and Wallet.prefs["set.volume"] == 0.3, Wallet.prefs and tostring(Wallet.prefs["key.Flares"]))
	C.load(nil)
	-- armory ------------------------------------------------------------------------------------
	press("Lobby", "ARMORY")
	run(1)
	check("the armory opens, the menu makes room", Armory.isOpen() and find("Lobby", "PLAY") == nil and shows("Armory", "ASSAULT"))
	snap("ui-armory")
	press("Armory", "HK416")
	press("Armory", "Equip")
	press("Armory", "Equip")
	run(1)
	check("too dear: nothing happens", Wallet.loadout.primary == "AK74" and not Wallet.has("weapon:HK416"))
	press("Armory", "M4A1")
	Profile.earn(me, 20000)
	run(1)
	press("Armory", "Equip")
	check("asks again before it buys", not Wallet.has("weapon:M4A1") and shows("Armory", "CLICK AGAIN"))
	press("Armory", "Equip")
	run(1)
	check("bought and equipped", Wallet.has("weapon:M4A1") and Wallet.loadout.primary == "M4A1", Wallet.loadout.primary)
	press("Armory", "mod:sight.dot")
	press("Armory", "mod:sight.dot")
	run(1)
	check("a sight on it", Wallet.loadout.mods.M4A1 and Wallet.loadout.mods.M4A1.sight == "dot")
	press("Armory", "skin:tide")
	press("Armory", "skin:tide")
	run(1)
	check("a skin on it", Wallet.loadout.skins.M4A1 == "tide")
	snap("ui-skin")
	press("Armory", "mod:sight.dot")
	run(1)
	check("and the sight comes off again", (Wallet.loadout.mods.M4A1 or {}).sight == nil)
	for _, c in { "smg", "lmg", "sniper", "shotgun", "pistol", "launcher", "explosive", "melee" } do
		press("Armory", "Cat" .. c)
		run(0.2)
	end
	snap("ui-melee")
	press("Armory", "TabSOLDIER")
	press("Armory", "hat:beret")
	press("Armory", "hat:beret")
	press("Armory", "outfit:winter")
	press("Armory", "outfit:winter")
	run(1)
	check("beret and winter smock", Wallet.loadout.hat == "beret" and Wallet.loadout.outfit == "winter", Wallet.loadout.hat .. " " .. Wallet.loadout.outfit)
	snap("ui-soldier")
	press("Armory", "TabEMOTES")
	press("Armory", "emote:flex")
	press("Armory", "emote:flex")
	run(1)
	check("a third emote", Wallet.loadout.emotes[3] == "flex")
	press("Armory", "emote:wave")
	run(1)
	check("and one taken out", #Wallet.loadout.emotes == 2 and Wallet.loadout.emotes[1] == "salute")
	snap("ui-emotes")
	press("Armory", "TabVEHICLES")
	run(0.3)
	press("Armory", "armour")
	press("Armory", "armour")
	run(1)
	check("tank armour upgraded", Wallet.steps("T-55A").armour == 1)
	press("Armory", "paint:tiger")
	press("Armory", "paint:tiger")
	run(1)
	check("tank painted", Wallet.loadout.paints["T-55A"] == "tiger", Wallet.loadout.paints["T-55A"])
	snap("ui-vehicle")
	press("Armory", "TabSTATISTICS")
	check("the record", shows("Armory", "Eliminations per loss") and shows("Armory", "RECRUIT"))
	snap("ui-record")
	press("Armory", "Back")
	check("back in the main menu", not Armory.isOpen() and find("Lobby", "PLAY") ~= nil)
	-- play ------------------------------------------------------------------------------------------
	press("Lobby", "PLAY")
	check("eleven modes to choose from", shows("Lobby", "Team Deathmatch") and shows("Lobby", "King of the Hill") and shows("Lobby", "Spawn Siege") and shows("Lobby", "Free Roam"))
	snap("ui-modes")
	press("Lobby", "MAIN MENU")
	press("Lobby", "PLAY")
	local on = match:GetAttribute("Mode")
	for _, o in gui.Lobby:GetDescendants() do
		if o:IsA("TextLabel") and visible(o) and o.Text == server.require("src/shared/Defs/Modes")[on].name then
			o.Parent.Activated:Fire()
			break
		end
	end
	run(0.5)
	check("walking works again after the menu", me.Character:FindFirstChildOfClass("Humanoid").WalkSpeed > 5)
	check("mode chosen, now the team", me:GetAttribute("ModePick") == on and shows("Lobby", "JOIN RED") and shows("Lobby", "JOIN BLUE"))
	snap("ui-team")
	for _, o in gui.Lobby:GetDescendants() do
		if o:IsA("TextLabel") and o.Text == "JOIN BLUE" then
			o.Parent.Activated:Fire()
		end
	end
	run(3)
	check("on the blue team, deploy screen open", me:GetAttribute("Side") == "Sokol" and find("Menu", "DEPLOY") ~= nil)
	check("my loadout is offered first", shows("Menu", "My loadout") and shows("Menu", "M4A1"))
	snap("ui-deploy")
	press("Menu", "ARMORY")
	run(0.3)
	check("the armory opens from here as well", Armory.isOpen() and find("Menu", "DEPLOY") == nil)
	press("Armory", "Back")
	press("Menu", "DEPLOY")
	run(1.5)
	check("in the battle with my own rifle", Soldier.active() and string.find(me:GetAttribute("Arms") or "", "M4A1/...", 1, true) ~= nil and string.find(me:GetAttribute("Arms"), "tide", 1, true) ~= nil, me:GetAttribute("Arms"))
elseif part == "battle" then
	-- near the front
	local base = server.require("src/shared/World/Layout").build(Builder.world).spawns[me:GetAttribute("Side")].infantry[1].Position
	press("Menu", "DEPLOY")
	run(1.2)
	local root = me.Character.PrimaryPart
	check("a soldier starts at the front", (root.Position - base).Magnitude > 300, (root.Position - base).Magnitude)
	-- on open ground
	me.Character:PivotTo(CF.new(0, Builder.world:height(0, 1150) + 3.2, 1150))
	me:SetAttribute("Shield", 0)
	run(0.6)
	snap("ui-hud")
	-- knife, grenade, gesture
	local seen = {}
	E.game:GetService("ReplicatedStorage").Net.Event.OnClientEvent:Connect(function(op, ...)
		seen[op] = { ... }
	end)
	C.emit("Flares", true)
	run(0.5)
	check("F swings the knife", seen.Swing ~= nil)
	local frags = me:GetAttribute("Frags")
	E.key("E", true)
	E.key("E", false)
	run(0.6)
	check("E throws a grenade", me:GetAttribute("Frags") == frags - 1, me:GetAttribute("Frags"))
	me.Character:PivotTo(CF.new(60, Builder.world:height(60, 1150) + 3.2, 1150)) -- away from it
	run(0.2)
	E.key("T", true)
	E.key("T", false)
	run(0.2)
	check("T opens the row of emotes", Hud.soldier.emotes ~= nil)
	E.key("One", true)
	E.key("One", false)
	run(0.5)
	check("1 plays the first one", me.Character:GetAttribute("Emote") ~= nil)
	snap("ui-emote")
	run(3)
	check("and it ends", me.Character:GetAttribute("Emote") == nil)
	-- killstreaks
	for _ = 1, 8 do
		Streaks.count(me)
	end
	run(0.3)
	check("eight in a row: three rewards", me:GetAttribute("Rewards") == "Recon,Airstrike,Gunship" and seen.Reward ~= nil, me:GetAttribute("Rewards"))
	snap("ui-reward")
	local enemy = if me:GetAttribute("Side") == "Volk" then "Sokol" else "Volk"
	local foe = E.addPlayer("Foe", 102)
	E.join(foe)
	foe:SetAttribute("Lobby", nil)
	foe:SetAttribute("Side", enemy)
	server.require("src/server/Infantry").spawn(foe, CF.new(30, Builder.world:height(30, 1060) + 3, 1060), { kit = "GI" })
	run(0.4)
	local cam = E.workspace.CurrentCamera
	C.emit("Streak", true) -- gunship
	C.emit("Streak", true) -- airstrike
	run(0.1)
	check("K goes through them", Hud.soldier.strike and Hud.soldier.strike.id == "Airstrike", Hud.soldier.strike and Hud.soldier.strike.id)
	E.mouse(0, 90) -- look down a little
	run(0.3)
	snap("ui-aim")
	check("the place is marked", Hud.soldier.mark ~= nil)
	E.key(nil, true, "MouseButton1")
	run(0.2)
	E.key(nil, false, "MouseButton1")
	run(0.2)
	check("fire calls it", seen.Strike ~= nil and seen.Strike[1] == "Airstrike" and me:GetAttribute("Rewards") == "Recon,Gunship", me:GetAttribute("Rewards"))
	local function machines()
		local n = 0
		for _, o in E.workspace:GetChildren() do
			if o:IsA("Model") and o:GetAttribute("Airborne") and o:GetAttribute("Id") == nil then
				n += 1
			end
		end
		return n
	end
	check("two jets on their way", machines() == 2, machines())
	run(3.2)
	snap("ui-airstrike")
	run(8)
	check("and gone again", machines() == 0, machines())
	if not me:GetAttribute("Alive") then -- caught by his own bombs
		run(4)
		Match.requestSpawn(me, "Custom")
		run(1)
	end
	me.Character:PivotTo(CF.new(0, Builder.world:height(0, 1150) + 3.2, 1150))
	local Action_ = function(...)
		Action:FireServer(...)
		run(0.3)
	end
	Action_("Streak", "Recon")
	check("recon shows the enemy", (match:GetAttribute("Recon" .. me:GetAttribute("Side")) or 0) > E.workspace:GetServerTimeNow())
	run(0.4)
	snap("ui-recon")
	Action_("Streak", "Gunship", V3.new(0, Builder.world:height(0, 1050), 1050))
	run(3)
	check("a gunship circles", machines() == 1, machines())
	cam.CFrame = cam.CFrame
	run(1)
	snap("ui-gunship")
	Streaks.dismiss(me:GetAttribute("Side"))
	-- a turret turns its head on this screen as well
	local Build = server.require("src/shared/Defs/Build")
	local index
	for i, p in Build.LIST do
		if p.id == "Sentry" then
			index = i
		end
	end
	C.emit("Weapon4", true)
	run(1)
	for _ = 2, index do
		C.emit("Lock", true)
	end
	me:SetAttribute("Supplies", 300)
	run(0.5)
	snap("ui-build")
	E.key(nil, true, "MouseButton1")
	run(0.2)
	E.key(nil, false, "MouseButton1")
	local turret
	for _, o in E.workspace:GetDescendants() do
		if o:IsA("Model") and o:GetAttribute("Turret") then
			turret = o
		end
	end
	check("a sentry gun is built", turret ~= nil)
	if turret then
		local head
		for _, p in turret:GetDescendants() do
			if p:IsA("BasePart") and p:GetAttribute("Head") then
				head = p
			end
		end
		run(0.3)
		snap("ui-rising")
		run(2)
		local before = head.CFrame
		turret:SetAttribute("Yaw", turret:GetAttribute("Home") + 1.2)
		for _ = 1, 4 do
			E.step(1 / 30)
		end
		check("its head turns", (head.CFrame.LookVector - before.LookVector).Magnitude > 0.05)
	end
	-- a friend's jeep: first beside him, then at the wheel
	local Vehicles = server.require("src/server/VehicleService")
	local jeep = Vehicles.spawn("UAZ-469", me:GetAttribute("Side"), CF.new(me.Character.PrimaryPart.Position + V3.new(0, 3, 14)), {})
	run(0.5)
	Weapons.disarm(me)
	Vehicles.enter(me, jeep, 2)
	run(0.8)
	check("a passenger's seat", me:GetAttribute("Seat") == 2, me:GetAttribute("Seat"))
	if process.env.TOUCH ~= nil then
		local screen
		for _, g in gui:GetChildren() do
			if find(g.Name, "DRIVE") then
				screen = g.Name
			end
		end
		check("a DRIVE button for the thumb", screen ~= nil)
		snap("ui-passenger")
		if screen then
			press(screen, "DRIVE")
		end
	else
		E.key("J", true)
		E.key("J", false)
	end
	run(0.8)
	check("now at the wheel", jeep.crew[1] == me and me:GetAttribute("Seat") == 1, me:GetAttribute("Seat"))
	snap("ui-jeep")
	-- a new level
	Profile.xp(me, 700)
	run(0.4)
	check("level two is announced", seen.Level ~= nil and seen.Level[1] == 2, seen.Level and seen.Level[1])
	run(0.6)
	snap("ui-level")
	run(6)
elseif part == "end" then
	press("Menu", "DEPLOY")
	run(1)
	me:SetAttribute("Score", 420)
	me:SetAttribute("Kills", 9)
	Match.score.Volk, Match.score.Sokol = 58, 41
	match:SetAttribute("ScoreVolk", 58)
	match:SetAttribute("ScoreSokol", 41)
	run(0.3)
	Match.admin(me, "EndRound")
	run(2)
	check("the victory scene is on", match:GetAttribute("Phase") == "End" and Victory.on())
	run(3)
	local won = match:GetAttribute("Winner")
	local word = if won == "Draw" or won == nil then "DRAW" elseif won == me:GetAttribute("Side") then "VICTORY" else "DEFEAT"
	check("and says " .. word, shows("Menu", word))
	snap("ui-victory")
	press("Menu", "SCOREBOARD")
	run(0.4)
	check("the scoreboard opens over it", shows("Menu", "Help"))
	snap("ui-scores")
	press("Menu", "SCOREBOARD")
	local t = 0
	while match:GetAttribute("Phase") ~= "Vote" and t < 60 do
		run(0.5)
		t += 0.5
	end
	run(0.5)
	check("a vote for the mode first", find("Menu", "VoteMode4") ~= nil and find("Menu", "VoteMap4") == nil)
	press("Menu", "VoteMode2")
	run(0.8)
	check("it is counted", match:GetAttribute("ModeVotes2") == 1 and shows("Menu", "YOURS"))
	t = 0
	while not match:GetAttribute("MapOption1") and t < 30 do
		run(0.5)
		t += 0.5
	end
	check("then one for the map", find("Menu", "VoteMap4") ~= nil and shows("Menu", "CHOSEN"))
	press("Menu", "VoteMap3")
	run(0.8)
	check("both are counted and marked", match:GetAttribute("ModeVotes2") == 1 and match:GetAttribute("MapVotes3") == 1 and shows("Menu", "YOURS"))
	snap("ui-vote")
	local want = match:GetAttribute("ModeOption2") .. match:GetAttribute("MapOption3")
	t = 0
	while match:GetAttribute("Phase") ~= "Live" and t < 90 do
		run(0.5)
		t += 0.5
	end
	run(3)
	check("the next battle is what was voted for", match:GetAttribute("Mode") .. match:GetAttribute("Map") == want)
	check("and the stage is cleared", not Victory.on() and find("Menu", "VoteMode1") == nil and (find("Menu", "DEPLOY") ~= nil or me:GetAttribute("Alive") == true)) -- block maps: straight in
end
_ = Weapons
_ = Config
local n = 0
for m, c in E.errors do
	n += 1
	print("  x" .. c, m)
end
print(if n + bad == 0 then "UI OK" else `{bad} failures, {n} errors`)
process.exit(if n + bad == 0 then 0 else 1)
