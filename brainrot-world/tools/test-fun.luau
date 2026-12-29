-- Shiny ones, buddies, events, races, quests and gifts: the rules on the server and what a player
-- sees.   lune run tools/test-fun [folder for pictures]     TOUCH=1 for a phone
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local B = require("./boot")
local Snap = require("./snapshot")
local E, W, ok, ask = B.E, B.W, B.ok, B.ask
local V3, CF = roblox.Vector3.new, roblox.CFrame
local touch = process.env.TOUCH ~= nil
local folder = process.args[1]
local function cfg(n)
	return B.server.require("src/config/" .. n)
end
local CC, EC, FC, MC, EV, RC = cfg("CreatureConfig"), cfg("EconomyConfig"), cfg("FusionConfig"), cfg("MutationConfig"), cfg("EventConfig"), cfg("RewardConfig")
local Data, Creatures, Events, Rewards = B.svc("PlayerDataService"), B.svc("CreatureService"), B.svc("EventService"), B.svc("RewardService")
local box = E.game:GetService("ReplicatedStorage").Event
local ann, bob = B.join("Ann", 11), B.join("Bob", 12)
B.client()
B.ready(ann)
B.ready(bob)
B.wait(0.6)
local PG = ann.PlayerGui
local cam = E.workspace.CurrentCamera
local Sky = B.cl.require("src/client/Sky")
local function look(from, to)
	local f = (to - from).Unit
	local right = f:Cross(V3(0, 1, 0)).Unit
	cam.CFrame = CF.fromMatrix(from, right, right:Cross(f), -f)
	cam.FieldOfView = 70
end
local function shot(name)
	if folder then
		B.wait(0.6)
		local n = folder .. "/" .. (if touch then "t-" else "") .. name
		Snap.gui(E, n .. ".html")
		print(name, Snap.scene(E, n .. ".json"))
	end
end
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
local function press(gui, name, inside)
	local top = PG:FindFirstChild(gui)
	local b = find(if inside then find(top, inside) else top, name)
	assert(b, "no button " .. name .. " in " .. gui)
	ok(visible(b), "can see " .. name)
	b.Activated:Fire()
	B.wait(0.4)
end
local function root(p)
	return p.Character.PrimaryPart
end
local function hum(p)
	return p.Character:FindFirstChildOfClass("Humanoid")
end

-- starts an event now and keeps the clock from starting the next one in the middle of a check
local function begin(id)
	box:SetAttribute("Next", E.workspace:GetServerTimeNow() + 600)
	Events.begin(id)
end

-- the tables ------------------------------------------------------------------------------------------
local kinds = {}
for _, q in RC.QUESTS do
	ok(q.Need > 0 and q.Coins > 0 and #q.Text > 8, "quest " .. q.Id)
	kinds[q.Kind] = true
end
for _, m in MC.LIST do
	local paint = MC.paint(m.Id)
	local Shapes = B.server.require("src/shared/Creatures")
	local fine, face = true, true
	for _, c in CC.LIST do
		local r = Shapes.recipe(c.Id)
		for _, q in r.parts do
			local color, material, t = paint(q, r)
			fine = fine and color.R == color.R and t >= 0 and t <= 1 and material ~= nil
			face = face and (not q.keep or color == q.color)
		end
	end
	ok(fine and face, m.Id .. " can be painted on all " .. #CC.LIST .. " and leaves the faces alone")
end
ok(MC.keep(nil, nil) == nil and MC.keep("Gold", nil) == "Gold" and MC.keep("Gold", "Galaxy") == "Galaxy" and MC.keep("Galaxy", "Gold") == "Galaxy", "the rarer finish stays, whichever way round")
local n = 0
for _ = 1, 24000 do
	n += if MC.pick(MC.CHANCE) then 1 else 0
end
ok(n > 800 and n < 1220, "about one in twenty-four is shiny", n)

-- who lives where
for _ = 1, 6 do
	for i in Creatures.wild do
		Creatures.renew(i)
		if CC[Creatures.wild[i].id].World ~= W.WILD_WORLD[i] then
			ok(false, "lives in the right world", i)
		end
	end
end
ok(#Creatures.wild == 46, "46 wild places in two worlds", #Creatures.wild)

-- Candy opens at level 5 ----------------------------------------------------------------------------------
local good, why = ask(ann, "Travel", "Candy")
ok(not good and string.find(why, "level 5"), "too low for the candy world", why)
B.edit(ann, function(d)
	d.xp = 1500
	d.stats.caught, d.stats.fused, d.stats.earned = 1, 1, 1
end)
B.wait(2)
press("MainHUD", "Travel")
press("MainHUD", "Candy")
B.wait(1)
ok((root(ann).CFrame.Position - W.WORLDS.Candy.SPAWN.Position).Magnitude < 12, "and in it goes at level " .. ann:GetAttribute("Level"), root(ann).CFrame.Position)
local O = W.WORLDS.Candy.O
look(O + V3(0, 14, 232), O + V3(-4, 10, 100))
B.wait(2)
shot("candy")
look(O + V3(-120, 95, 190), O + V3(10, 5, -10))
B.wait(1.5)
shot("candy-air")

-- a shiny one ------------------------------------------------------------------------------------------------
local View = B.cl.require("src/client/CreatureView")
Creatures.renew(26, "Axolotl", "Galaxy")
local wild = Creatures.wild[26]
local function stand(p, w)
	local at = W.wander(w.part.CFrame.Position, w.seed, E.workspace:GetServerTimeNow()).Position
	B.at(p, at + V3(5, 3, 5))
	return at
end
local at = stand(ann, wild)
look(at + V3(8, 6, 12), at + V3(0, 3, 0))
B.wait(1.4)
local u = View.units[wild.part]
ok(u and u.rig and u.skin == "Galaxy", "it shines", u and u.skin)
shot("shiny")
local coins = Data.data(ann).coins
u.prompt.Triggered:Fire(ann)
B.wait(0.5)
local d = Data.data(ann)
local axo
for uid, c in d.creatures do
	if c.id == "Axolotl" then
		axo = uid
	end
end
ok(axo and d.creatures[axo].skin == "Galaxy" and d.shiny.Axolotl_Galaxy == 1, "the finish comes along")
ok(d.coins >= coins + MC.Galaxy.Bonus, "with a bonus for the first", d.coins - coins)
shot("shiny-caught")
local q0 = {}
for i, q in d.quests do
	q0[i] = q.id .. " " .. q.n
end
ok(d.quests[1].id == "friends" and d.quests[1].n == 1, "and the quest moves", table.concat(q0, ", "))

-- fusing hands the finish on
local robot, plain
B.edit(ann, function(x, D)
	x.xp, x.coins, x.mats, x.miles = 1e5, 5000, { Goo = 60, Spark = 60, Stardust = 60 }, #EC.MILESTONES
	robot = D.give(x, "Robot", "Gold")
	plain = D.give(x, "Axolotl")
end)
B.at(ann, W.LAB.Position + V3(0, 4, 26))
B.wait(2)
d = Data.data(ann)
ok(d.coins == 5000, "ready")
good, why = ask(ann, "Fuse", axo, robot, "axobot", "fun-fun-0001")
ok(good and why.skin == "Galaxy" and Data.data(ann).creatures[why.uid].skin == "Galaxy", "Galaxy and Gold make a Galaxy Axobot", why)
local bot = why.uid
local income = B.svc("ParkService").income
B.edit(ann, function(x)
	x.spots["1"] = bot
end)
ok(income(Data.data(ann)) == CC.Axobot.Coins, "a finish earns nothing extra")

-- buddy and riding ----------------------------------------------------------------------------------------------
good = ask(ann, "Ride", true)
ok(not good, "nobody to ride yet")
good = ask(ann, "Buddy", "c999")
ok(not good, "not with somebody else's creature")
good = ask(bob, "Buddy", bot)
ok(not good, "nor Bob with Ann's")
local dragon
B.edit(ann, function(x, D)
	dragon = D.give(x, "Dragon")
end)
B.wait(1.5)
press("MainHUD", "Collection")
shot("bag2")
press("CollectionUI", "Close")
good, why = ask(ann, "Buddy", dragon)
ok(good and ann:GetAttribute("Buddy") == "Dragon", "a dragon for a buddy", why)
B.at(ann, W.SPAWN.Position)
look(V3(-11, 9, 36), V3(3, 3, 53))
B.wait(2.5)
local bu = View.units[ann]
ok(bu and bu.rig and (bu.pos - root(ann).CFrame.Position).Magnitude < 12, "it stands behind her", bu and bu.pos)
shot("buddy")
ok(visible(find(PG.MainHUD, "Ride")), "the button is there")
press("MainHUD", "Ride")
ok(ann:GetAttribute("Riding") == true and hum(ann).WalkSpeed == EC.RIDE.Legendary and hum(ann).HipHeight > 5, "up you go", hum(ann).HipHeight)
B.wait(1.5)
E.sit(ann, true)
B.at(bob, V3(20, 4, 20))
ok(math.abs(root(ann).CFrame.Position.Y - hum(ann).HipHeight - 1 - 1) < 0.6, "sits on its back", root(ann).CFrame.Position.Y)
local at2 = root(ann).CFrame.Position
look(at2 + V3(-13, 2, -12), at2 + V3(0, -2.5, 0))
shot("ride")
ok(ask(ann, "Release", dragon) and not ann:GetAttribute("Buddy") and not ann:GetAttribute("Riding") and hum(ann).WalkSpeed == EC.WALK and math.abs(hum(ann).HipHeight - 2) < 0.01, "letting the buddy go ends the ride")
B.edit(ann, function(x, D)
	x.buddy = D.give(x, "MechaDrake")
end)
B.wait(1)
ask(ann, "Ride", true)

-- the race: the server believes nobody -----------------------------------------------------------------------------
local g = W.WORLDS.Meadow.RACE.gates
good = ask(ann, "RaceStart", "Meadow")
ok(not good, "only at the start")
B.at(ann, g[1] + V3(0, 5, 0))
B.wait(2.2)
good, why = ask(ann, "RaceStart", "Moon")
ok(not good, "no race on the moon")
E.game:GetService("ProximityPromptService").PromptTriggered:Fire(E.workspace.MemeMeadows.RaceStart.Race, ann)
B.wait(0.4)
ok(visible(find(PG.RaceUI, "Clock")), "the clock runs")
good = ask(ann, "Gate", 5)
ok(not good, "no jumping ahead")
good = ask(ann, "Gate", 2)
ok(not good, "not from far away")
B.at(ann, g[2] + V3(0, 6, 0))
good = ask(ann, "Gate", 2)
ok(not good, "nobody is that fast")
local w2 = (g[2] - g[1]).Unit
look(g[1] + w2 * 6 + V3(0, 15, 0), g[2] + V3(0, 6, 0))
B.at(ann, g[1] + w2 * 24 + V3(0, 9, 0))
shot("race")
local before = Data.data(ann).coins
for i = 2, #g do -- at the speed of a fast buddy; the client reports the gates
	local a, b = g[i - 1], g[i]
	local far = (b - a).Magnitude
	for k = 1, math.ceil(far / 42 * 20) do
		local p = a:Lerp(b, math.min(1, k * 42 / 20 / far))
		B.at(ann, V3(p.X, W.height(p.X, p.Z) + 9, p.Z))
		E.step(1 / 20)
	end
end
B.wait(0.5)
d = Data.data(ann)
ok(d.race.Meadow and d.race.Meadow > 20000 and d.stats.races == 1, "the race counts", d.race.Meadow)
ok(d.coins > before, "and pays", d.coins - before)
local fin = find(PG.RaceUI, "Finish")
ok(fin ~= nil and not visible(find(PG.RaceUI, "Clock")), "the medal is shown")
look(g[1] + V3(-20, 14, 26), g[1] + V3(6, 10, 0))
shot("finish")
ok(string.find(E.workspace.MemeMeadows.BestMeadow.SurfaceGui.TextLabel.Text, "Ann"), "she is on the board", E.workspace.MemeMeadows.BestMeadow.SurfaceGui.TextLabel.Text)
print("  track " .. math.floor(RC.track(g)) .. " studs in the meadow, " .. math.floor(RC.track(W.WORLDS.Candy.RACE.gates)) .. " in candy; " .. d.race.Meadow / 1000 .. " s at 42 studs/s")
B.wait(4)

-- events ----------------------------------------------------------------------------------------------------------------
good = ask(ann, "Bonk")
ok(not good, "no giant, no bonk")
B.at(ann, V3(-6, 8, 42))
begin("Giant")
box:SetAttribute("Giant", "Capydonut")
B.wait(0.1)
box:SetAttribute("Id", "")
box:SetAttribute("Id", "Giant") -- draw this one, for the picture
B.wait(3)
look(V3(-22, 16, 8), V3(4, 20, 92))
B.wait(8.2)
B.at(ann, V3(-6, 8, 42))
B.wait(0.3)
ok(visible(find(PG.EventUI, "Bonk")) and visible(find(PG.EventUI, "Boss")), "the BONK button and its life")
local hp = box:GetAttribute("Hp")
ok(hp == EV.HP * 2, "as strong as two players", hp)
for _ = 1, 9 do -- until she is no longer dizzy
	B.at(ann, V3(-6, 8, 42))
	B.wait(0.2)
end
hp = box:GetAttribute("Hp")
press("EventUI", "Bonk")
ok(box:GetAttribute("Hp") == hp - 1 - 5 * 0.25, "a mythic buddy hits harder", hp - box:GetAttribute("Hp"))
B.at(ann, V3(-6, 8, 42))
look(V3(-22, 16, 8), V3(4, 20, 92))
shot("giant")
B.at(bob, V3(0, 4, 300))
good, why = ask(bob, "Bonk")
ok(not good, "not from far away", why)
B.at(bob, V3(10, 4, 50))
B.wait(1)
ask(bob, "Bonk")
-- waves: standing still, somebody is thrown
local thrown = false
for _ = 1, 260 do
	E.step(1 / 30)
	thrown = thrown or root(ann).AssemblyLinearVelocity.Y > 30
end
ok(thrown, "a ring on the ground knocks you over")
local B0 = Data.data(ann).coins
local kb = Data.data(bob).coins
local hits = 0
for _ = 1, 700 do
	B.at(ann, V3(-6, 8, 42))
	if not EV.now() then
		break
	end
	hits += if ask(ann, "Bonk") then 1 else 0
	B.wait(0.12)
end
ok(EV.now() == nil and box:GetAttribute("Won") == true, "beaten after " .. hits .. " more")
B.wait(0.5)
ok(Data.data(ann).coins >= B0 + 180, "it pays those who helped", Data.data(ann).coins - B0)
ok(Data.data(bob).coins == kb, "one bonk is not helping")
ok(E.workspace:FindFirstChild("EventShow") == nil, "and the plaza is clean")

begin("Rainbow")
B.wait(4)
B.at(ann, V3(0, 5, 40))
good = ask(ann, "Star", 30)
ok(not good, "stars that have not fallen cannot be taken")
B.wait(30)
look(V3(-30, 22, 70), V3(20, 6, -10))
shot("stars")
local seed = box:GetAttribute("Seed")
local s0 = Data.data(ann).stats.stars
for i = 1, 6 do
	B.at(ann, W.star(seed, i) + V3(0, 4, 0))
	B.wait(0.5)
end
ok(Data.data(ann).stats.stars >= s0 + 6, "walking into stars catches them", Data.data(ann).stats.stars)
good = ask(ann, "Star", 1)
ok(not good, "each of them once")
begin("Glitch")
B.wait(1)
local shiny = 0
for _, w in Creatures.wild do
	shiny += if w.skin then 1 else 0
end
ok(shiny >= 3, "a storm brings shiny ones", shiny)
look(W.MEADOW + V3(20, 20, 200), W.MEADOW + V3(-10, 8, 60))
B.wait(4)
shot("glitch")

begin("Festival")
local r = FC.find("Cat", "Toaster")
ok(EV.cost(r) == math.ceil(r.CoinCost / 2), "half price")
local c1, t1
B.edit(ann, function(x, D)
	x.creatures, x.spots, x.buddy = {}, {}, ""
	c1, t1 = D.give(x, "Cat"), D.give(x, "Toaster", "Rainbow")
	x.mats.Goo, x.coins = 9, 100
end)
B.at(ann, W.LAB.Position + V3(0, 4, 26))
B.wait(1)
press("MainHUD", "Fusion")
local strip = find(PG.FusionUI, "Strip")
for _ = 1, 2 do
	for _, c in strip:GetChildren() do
		if c.Name == "Card" and c.UIStroke.Thickness < 5 then
			c.Activated:Fire()
			break
		end
	end
	B.wait(0.3)
end
shot("festival")
press("FusionUI", "Close")
good, why = ask(ann, "Fuse", c1, t1, "catloaf", "fun-fun-0002")
ok(good and Data.data(ann).coins >= 70, "the machine takes half", Data.data(ann).coins)

B.edit(ann, function(x, D)
	x.buddy = D.give(x, "Meowicorn", "Diamond")
end)
B.at(ann, V3(30, 4, 50))
begin("Parade")
B.wait(9)
ok(string.find(box:GetAttribute("W1") .. box:GetAttribute("W2"), "Meowicorn|Diamond|Ann", 1, true), "Ann's best walks in the parade", box:GetAttribute("W1"))
do
	local cf = W.parade(3, E.workspace:GetServerTimeNow() - box:GetAttribute("Start"))
	local p = cf.Position
	look(p * V3(0.55, 1, 0.55) + V3(0, 13, 0) + cf.LookVector * 34, p + V3(0, 5, 0))
end
B.wait(2)
shot("parade")
B.edit(ann, function(x, D)
	x.spots["1"] = D.give(x, "Jelly")
end)
B.wait(1.5)
ok(ann:GetAttribute("Income") == 2, "parks earn double", ann:GetAttribute("Income"))
B.wait(100)
ok(EV.now() == nil or EV.now().Id ~= "Parade", "over when its time is up")

-- night over the plaza
E.now += 720 * 0.86 - (E.workspace:GetServerTimeNow() % 720) + 720
begin("Festival")
B.wait(0.2)
box:SetAttribute("Id", "")
B.at(ann, V3(0, 4, 20))
look(V3(60, 26, 96), V3(-10, 12, -30))
B.wait(6)
ok(Sky.night > 0.9, "it gets dark", Sky.night)
local lit = 0
for _, l in E.game:GetService("CollectionService"):GetTagged("Lamp") do
	lit += if l.Enabled then 1 else 0
end
ok(lit > 20, "and the lamps come on", lit)
shot("night")

-- quests and gifts ----------------------------------------------------------------------------------------------------------
good = ask(ann, "Quest", 9)
ok(not good, "no such quest")
B.edit(ann, function(x)
	x.quests = { { id = "friends", n = 4 }, { id = "fuse", n = 1 }, { id = "race", n = 0 } }
	x.gifts = { day = Rewards.today(), secs = 200, got = 0 }
end)
B.wait(1.5)
good = ask(ann, "Quest", 1)
ok(not good, "not finished, no reward")
press("MainHUD", "Rewards")
shot("rewards")
local c2 = Data.data(ann).coins
press("RewardsUI", "Take", "Quest2")
d = Data.data(ann)
ok(d.coins >= c2 + 150 and d.stats.quests == 1 and d.quests[2].id ~= "fuse" and d.quests[2].n == 0, "paid, and a new one comes", d.quests[2].id)
press("RewardsUI", "Take", "Quest3")
ok(Data.data(ann).quests[3].id ~= "race", "swapped for another")
press("RewardsUI", "Take", "Playing")
ok(Data.data(ann).gifts.got == 1, "the first gift for playing")
press("RewardsUI", "Take", "Playing")
ok(Data.data(ann).gifts.got == 1, "the second takes longer")
press("RewardsUI", "Take", "Daily")
ok(Data.data(ann).daily.streak == 1, "the gift of the day")
B.wait(1.2)
ok(not ask(ann, "Daily"), "one a day")
B.edit(ann, function(x)
	x.daily = { day = Rewards.today() - 1, streak = 6 }
end)
B.wait(1.2)
good, why = ask(ann, "Daily")
ok(good and why.friend.id == "Star" and Data.data(ann).creatures[why.friend.uid].skin == "Rainbow", "day seven brings a Rainbow Twinkle", why)
B.edit(ann, function(x)
	x.daily = { day = Rewards.today() - 3, streak = 6 }
end)
B.wait(1.2)
good, why = ask(ann, "Daily")
ok(good and why.streak == 1, "a missed day starts again")
press("RewardsUI", "Close")
press("MainHUD", "Encyclopedia")
B.wait(0.5)
shot("index2")
press("EncyclopediaUI", "Close")
press("MainHUD", "Settings")
press("SettingsUI", "nice")
ok(Data.data(ann).prefs.nice == false and Sky.nice == false, "fast graphics can be chosen")
shot("more2")
press("SettingsUI", "Close")

-- all of it is still there tomorrow
B.edit(ann, function(x, D)
	x.buddy = D.give(x, "Frog", "Neon")
end)
local kept = Data.data(ann)
E.leave(ann)
B.wait(2)
local back = B.ready(B.join("Ann", 11))
ok(back.race.Meadow == kept.race.Meadow and back.buddy == kept.buddy and back.creatures[back.buddy].skin == "Neon" and back.shiny.Axolotl_Galaxy == 1 and back.quests[1].id == kept.quests[1].id and back.daily.streak == 1 and back.gifts.got == 1 and back.prefs.nice == false, "saved and loaded")
local odd = Data.clean({ coins = 5, creatures = { c1 = { id = "Cat", skin = "LIST" } }, buddy = "c7", shiny = { Cat_Gold = 2, Cat_paint = 1, x = 1 }, race = { Meadow = -4, Moon = 5000 }, quests = { { id = "START" }, 4, { id = "orbs", n = 1e9 } }, daily = 7, gifts = { got = 99 } })
ok(Data.wrong(odd) == nil and odd.creatures.c1.skin == nil and odd.buddy == "" and Data.count(odd.shiny) == 1 and next(odd.race) == nil and #odd.quests == 3 and odd.gifts.got <= #RC.GIFTS, "damaged fields become sane")
_ = plain
B.finish("fun" .. (if touch then " (phone)" else ""))
