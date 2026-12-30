-- Plays the first minutes the way a new player would, through the real buttons, with a second
-- player watching.   lune run tools/test-play [folder for pictures]     TOUCH=1 for a phone
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local B = require("./boot")
local Snap = require("./snapshot")
local E, W, ok = B.E, B.W, B.ok
local V3, CF = roblox.Vector3.new, roblox.CFrame
local touch = process.env.TOUCH ~= nil
local CC = B.server.require("src/config/CreatureConfig")
local Data, Creatures = B.svc("PlayerDataService"), B.svc("CreatureService")
local ann = B.join("Ann", 11)
local bob = B.join("Bob", 12)
B.client()
B.ready(ann)
B.ready(bob)
B.wait(0.6)
local PG = ann.PlayerGui
local cam = E.workspace.CurrentCamera
local function look(from, to)
	local f = (to - from).Unit
	local right = f:Cross(V3(0, 1, 0)).Unit
	cam.CFrame = CF.fromMatrix(from, right, right:Cross(f), -f)
	cam.FieldOfView = 70
end
local function behind(p, dir, back, up)
	local at = p.Character.PrimaryPart.CFrame.Position
	look(at - dir * back + V3(0, up, 0), at + dir * 30 + V3(0, 4, 0))
end
local folder = process.args[1]
local function shot(name)
	if folder then
		B.wait(0.7)
		local n = folder .. "/" .. (if touch then "t-" else "") .. name
		Snap.gui(E, n .. ".html")
		print(name, Snap.scene(E, n .. ".json"))
	end
end
-- presses a button only if a finger could really reach it
local function find(o, name)
	for _, c in o:GetDescendants() do
		if c.Name == name and c:IsA("GuiObject") then
			return c
		end
	end
	return nil
end
local function visible(o)
	while o and o.ClassName ~= "ScreenGui" do
		if o.Visible == false then
			return false
		end
		o = o.Parent
	end
	return o ~= nil and o.Enabled ~= false
end
local function press(gui, name)
	local b = find(PG:FindFirstChild(gui), name)
	assert(b, "no button " .. name .. " in " .. gui)
	ok(visible(b), "can see " .. name)
	b.Activated:Fire()
	B.wait(0.4)
end
local function text(gui, name)
	return find(PG:FindFirstChild(gui), name).Text
end
local function prompt(q)
	q.Triggered:Fire(ann)
	E.game:GetService("ProximityPromptService").PromptTriggered:Fire(q, ann)
	B.wait(0.4)
end
local UP = V3(0, 3, 0)

ok(PG:FindFirstChild("MainHUD") and PG:FindFirstChild("FusionUI") and PG:FindFirstChild("CollectionUI") and PG:FindFirstChild("EncyclopediaUI"), "all screens exist")
ok(string.find(text("MainHUD", "Text"), "portal"), "the first step points to the portal", text("MainHUD", "Text"))
look(V3(6, 30, 118), V3(0, 14, -40))
B.wait(1)
shot("hub")
look(V3(-40, 24, 40), V3(8, 13, -44))
shot("lab")

-- through the portal
ann.Character:PivotTo(CF.new(W.PORTALS.Meadow.Position + UP))
B.wait(2)
ok((ann.Character.PrimaryPart.CFrame.Position - W.WORLDS.Meadow.SPAWN.Position).Magnitude < 12, "the portal leads to the meadow", ann.Character.PrimaryPart.CFrame.Position)
behind(ann, V3(-0.1, 0, -1).Unit, 14, 9)
B.wait(1)
shot("meadow")
look(W.MEADOW + V3(120, 95, 190), W.MEADOW + V3(-10, 10, -10))
B.wait(1.5)
shot("meadow-air")

-- a cat and a toaster, through the prompt on the creature
local View = B.cl.require("src/client/CreatureView")
for i, id in { "Cat", "Toaster" } do
	Creatures.renew(i, id)
	local part = Creatures.wild[i].part
	local at = W.wander(part.CFrame.Position, Creatures.wild[i].seed, E.workspace:GetServerTimeNow()).Position
	B.at(ann, at + V3(5, 3, 5))
	look(at + V3(9, 7, 13), at + V3(0, 3, 0))
	B.wait(1.2)
	local u = View.units[part]
	ok(u and u.rig and u.prompt and u.prompt.HoldDuration == 0.5, id .. " stands there with a prompt")
	if i == 1 then
		shot("friend")
	end
	prompt(u.prompt)
	ok(#Data.data(ann).creatures == 0 and Data.count(Data.data(ann).creatures) == i, "it came along", Data.count(Data.data(ann).creatures))
	ok(find(PG.MainHUD, "Friend") ~= nil, "its card is shown")
	if i == 1 then
		shot("caught")
	end
	B.wait(2)
	ok(u.gone and not u.rig, "and it is gone from the meadow")
end
ok(string.find(text("MainHUD", "Text"), "glowing"), "next: collect goo", text("MainHUD", "Text"))

-- walk over three orbs
local got = 0
for i, o in W.ORBS do
	if o.kind == "Goo" and got < 3 then
		got += 1
		B.at(ann, o.at)
		behind(ann, V3(0, 0, -1), 12, 6)
		B.wait(0.6)
		_ = i
	end
end
ok(Data.data(ann).mats.Goo >= 3, "three goo collected by walking", Data.data(ann).mats.Goo)

-- a red mushroom throws you up to an island
local q, isl = W.WORLDS.Meadow.BOUNCERS[1], W.WORLDS.Meadow.ISLANDS[1]
local foot = W.MEADOW + V3(q[1], 0, q[2])
B.at(ann, V3(foot.X, W.height(foot.X, foot.Z) + q[3] * 0.8 + 3, foot.Z))
local top = 0
for _ = 1, 130 do
	E.step(1 / 60)
	top = math.max(top, ann.Character.PrimaryPart.CFrame.Position.Y)
end
local p = ann.Character.PrimaryPart.CFrame.Position
ok(top > isl[2] + 12 and math.abs(p.Y - isl[2] - 3) < 1.5 and ((p.X - W.MEADOW.X - isl[1]) ^ 2 + (p.Z - isl[3]) ^ 2) ^ 0.5 < 5, "landed in the middle of the island", tostring(p) .. " top " .. top)

-- to the machine with the big button
press("MainHUD", "Fusion")
B.wait(1.4)
ok((ann.Character.PrimaryPart.CFrame.Position - W.LAB.Position).Magnitude < W.LAB_RANGE, "the button brings you to the lab")
ok(PG.FusionUI.Enabled, "and opens the machine")
look(V3(0, 13, 26), V3(0, 14, -48))
local strip = find(PG.FusionUI, "Strip")
local function cards()
	local out = {}
	for _, c in strip:GetChildren() do
		if c.Name == "Card" then
			table.insert(out, c)
		end
	end
	return out
end
ok(#cards() == 2, "both creatures are offered", #cards())
shot("fusion-empty")
cards()[1].Activated:Fire()
B.wait(0.3)
local match = 0
for _, c in cards() do
	for _, t in c:GetDescendants() do
		if t.ClassName == "TextLabel" and t.Text == "MATCH" then
			match += 1
		end
	end
end
ok(match == 1, "the partner is marked", match)
cards()[2].Activated:Fire()
B.wait(0.3)
ok(find(find(PG.FusionUI, "Result"), "Name").Text == "Catloaf", "the result is shown before anything happens", find(find(PG.FusionUI, "Result"), "Name").Text)
ok(Data.data(ann).stats.fused == 0, "nothing has happened yet")
shot("fusion-ready")
press("FusionUI", "Go")
ok(find(PG.FusionUI, "Confirm").Visible and Data.data(ann).stats.fused == 0, "asks first")
shot("fusion-confirm")
press("FusionUI", "No")
ok(not find(PG.FusionUI, "Confirm").Visible and Data.data(ann).stats.fused == 0, "no means no")
press("FusionUI", "Go")
local before = Data.count(Data.data(ann).creatures)
find(PG.FusionUI, "Yes").Activated:Fire()
find(PG.FusionUI, "Yes").Activated:Fire() -- somebody always presses twice
B.wait(0.1)
if folder then
	shot("fusion-run")
end
B.wait(2.2)
ok(Data.data(ann).stats.fused == 1 and Data.count(Data.data(ann).creatures) == before - 1, "one fusion, two in, one out", Data.data(ann).stats.fused)
ok(find(PG.FusionUI, "Won") ~= nil, "the celebration is on")
shot("fusion-won")
press("FusionUI", "ToPark")
ok(Data.count(Data.data(ann).spots) == 1 and find(PG.FusionUI, "Won") == nil, "put into the park from there")
press("FusionUI", "Close")
ok(not PG.FusionUI.Enabled, "closed")

-- the show at the machine, seen by somebody standing there
B.edit(bob, function(d, D)
	d.xp, d.coins, d.mats = 1e6, 1e6, { Goo = 99, Spark = 99, Stardust = 99 }
	D.give(d, "Penguin")
	D.give(d, "Volcano")
end)
B.at(bob, W.LAB.Position + V3(5, 4, 30))
B.at(ann, W.LAB.Position + V3(-4, 4, 40))
look(V3(-14, 17, 22), V3(2, 15, -48))
B.wait(9) -- until the show for her own one is over
local bi = {}
for uid, c in Data.data(bob).creatures do
	bi[c.id] = uid
end
ok(B.ask(bob, "Fuse", bi.Penguin, bi.Volcano, "lavapenguin", "bob-bob-1234"), "Bob fuses too")
B.wait(0.9)
ok(E.workspace:FindFirstChild("FusionShow") ~= nil, "Ann sees the show")
shot("show-pods")
B.wait(2.6)
shot("show-result")
B.wait(6)
ok(E.workspace:FindFirstChild("FusionShow") == nil, "and the stage is clean afterwards")

-- the bag
B.edit(ann, function(d, D)
	d.coins = 500
	for _, id in { "Dino", "Dino", "Jelly", "Robot", "Shark", "Television", "Alien", "Banana", "Ghost", "Volcano", "Eruptosaur", "CosmicBanana" } do
		D.give(d, id)
	end
end)
B.wait(0.2)
press("MainHUD", "Collection")
shot("bag")
local n0 = Data.count(Data.data(ann).spots)
press("CollectionUI", "Place")
ok(Data.count(Data.data(ann).spots) == n0 + 1, "put in the park from the bag")
press("CollectionUI", "Lock")
B.wait(0.5)
local held = Data.count(Data.data(ann).creatures)
press("CollectionUI", "Release")
press("CollectionUI", "Release")
ok(Data.count(Data.data(ann).creatures) == held, "a locked one is not let go")
press("CollectionUI", "Lock")
press("CollectionUI", "Expand")
ok(Data.data(ann).slots == 8 and Data.data(ann).coins == 100, "a bigger park", Data.data(ann).slots)
press("CollectionUI", "Release")
ok(Data.count(Data.data(ann).creatures) == held, "asks before letting go")
press("CollectionUI", "Release")
ok(Data.count(Data.data(ann).creatures) == held - 1, "and then lets go")

-- the index
press("CollectionUI", "Close")
press("MainHUD", "Encyclopedia")
ok(not find(PG.MainHUD, "Dock").Visible and PG.EncyclopediaUI.Stage.Window.Visible, "the big buttons make room for the window")
shot("index")
press("EncyclopediaUI", "FilterMissing")
local miss = 0
for _, c in find(PG.EncyclopediaUI, "Grid"):GetChildren() do
	miss += if c.Name == "Card" then 1 else 0
end
ok(miss == #CC.LIST - Data.count(Data.data(ann).seen), "the filter shows what is missing", miss)
press("EncyclopediaUI", "FilterAll")
find(PG.EncyclopediaUI, "Search").Text = "dino"
B.wait(0.2)
local hits = 0
for _, c in find(PG.EncyclopediaUI, "Grid"):GetChildren() do
	hits += if c.Name == "Card" then 1 else 0
end
ok(hits == 1, "search finds the dino and gives away nothing else", hits)
find(PG.EncyclopediaUI, "Search").Text = ""
press("EncyclopediaUI", "Close")
press("MainHUD", "Settings")
shot("more")
press("SettingsUI", "music")
ok(Data.data(ann).prefs.music == false, "music off is remembered")
press("SettingsUI", "Close")

-- the park
press("MainHUD", "Travel")
shot("travel")
press("MainHUD", "Park")
B.wait(1)
ok((ann.Character.PrimaryPart.CFrame.Position - (W.PLOTS[1] * W.GATE).Position).Magnitude < 8, "home in the park")
B.edit(ann, function(d)
	local i = 0
	d.slots = 12
	for uid in d.creatures do
		i += 1
		if i <= 10 then
			d.spots[tostring(i)] = uid
		end
	end
	for k = 1, 10 do -- nobody twice
		for j = k + 1, 10 do
			if d.spots[tostring(j)] == d.spots[tostring(k)] then
				d.spots[tostring(j)] = nil
			end
		end
	end
end)
look((W.PLOTS[1] * CF.new(-20, 30, -78)).Position, (W.PLOTS[1] * CF.new(0, 4, 4)).Position)
B.wait(3)
shot("park")
B.at(ann, (W.PLOTS[1] * W.BANK).Position + V3(0, 3, 0))
local c0 = Data.data(ann).coins
prompt(E.workspace.PlayerPlots.Plot1.Bank.Collect)
ok(Data.data(ann).coins > c0, "the piggy bank pays", Data.data(ann).coins - c0)
B.wait(3)
local c1 = Data.data(ann).coins
prompt(E.workspace.PlayerPlots.Plot2.Bank.Collect)
ok(Data.data(ann).coins == c1, "somebody else's does not")

-- keys
if not touch then
	E.key("B", true)
	B.wait(0.3)
	ok(PG.CollectionUI.Stage.Window.Visible, "B opens the bag")
	E.key("X", true)
	B.wait(0.3)
	ok(not PG.CollectionUI.Stage.Window.Visible, "X closes it")
end
-- how much this costs
local s = E.sent
for k, v in s do
	print(string.format("  %s: %d calls, %d bytes, biggest %d", k, v.n, v.bytes, v.max))
end
local parts = 0
for _, o in E.workspace:GetDescendants() do
	parts += if o:IsA("BasePart") then 1 else 0
end
print("  parts in the world: " .. parts)
for _, f in E.workspace:GetChildren() do
	local n = 0
	for _, o in f:GetDescendants() do
		n += if o:IsA("BasePart") then 1 else 0
	end
	if n > 150 then
		print("    " .. f.Name .. " " .. n)
	end
end
ok(parts < 13500, "not too many parts", parts)
-- the three places are so far apart that only one of them is ever on a screen
local function inside_(...)
	local n = 0
	for _, name in { ... } do
		for _, o in E.workspace[name]:GetDescendants() do
			n += if o:IsA("BasePart") then 1 else 0
		end
	end
	return n
end
ok(inside_("MainHub", "PlayerPlots", "Catwalk", "FusionLaboratory", "Creatures") < (if touch then 6000 else 6500), "not too many parts at home", inside_("MainHub", "PlayerPlots", "Catwalk", "FusionLaboratory", "Creatures"))
ok(inside_("MemeMeadows", "Grass", "Creatures") < 5000 and inside_("CandyCatastrophe", "Grass", "Creatures") < 5000, "nor in a dimension", inside_("CandyCatastrophe", "Grass", "Creatures"))
B.finish("play" .. (if touch then " (phone)" else ""))
