-- The catwalk, eggs, fishing and trophies: the rules on the server, people who try to cheat, and
-- what a player sees.   lune run tools/test-find [folder for pictures]     TOUCH=1 for a phone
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
local CC, EC, FI = cfg("CreatureConfig"), cfg("EconomyConfig"), cfg("FindConfig")
local Data, Find, Events = B.svc("PlayerDataService"), B.svc("FindService"), B.svc("EventService")
local box = E.game:GetService("ReplicatedStorage").Event
local ann, bob = B.join("Ann", 11), B.join("Bob", 12)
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
local function count(p)
	return Data.count(Data.data(p).creatures)
end
local function now()
	return E.workspace:GetServerTimeNow()
end
box:SetAttribute("Next", now() + 9000)
local good, why

-- the tables -----------------------------------------------------------------------------------------
local function whole(odds, text)
	local n = 0
	for _, q in odds do
		n += q[2]
		ok(CC[q[1]] or EC.CATCH_XP[q[1]], text .. " names something real", q[1])
	end
	ok(n == 100, text .. " adds up to 100", n)
end
for _, e in FI.EGGS do
	whole(e.Odds, e.Name)
	ok(B.server.require("src/shared/Creatures").recipe(e.Shape).height > 4, e.Name .. " has a shape")
end
whole(FI.PONDS.Meadow, "the meadow lake")
whole(FI.PONDS.Candy, "the candy lake")
whole(FI.RARITY, "the catwalk")
local n = 0
for _, q in FI.LOOT do
	n += q.Weight
end
ok(n == 100, "the loot adds up to 100", n)
-- what is written is what happens
local got = {}
for _ = 1, 20000 do
	local id = FI.pick(FI.EGG.Candy.Odds)
	got[id] = (got[id] or 0) + 1
end
for _, q in FI.EGG.Candy.Odds do
	ok(math.abs(got[q[1]] / 200 - q[2]) < 1.8, "the odds are true: " .. q[1], got[q[1]] / 200)
end
ok(#W.NESTS == 6, "six nests", #W.NESTS)

-- the catwalk --------------------------------------------------------------------------------------------
ok(E.workspace.Walkers.Walker1:GetAttribute("Creature") ~= nil, "somebody is walking from the start")
local s = Find.send("Leone")
local function to(p, w)
	B.at(p, W.catwalk(now() - w.born).Position + V3(0, 3, 6))
end
B.at(ann, V3(0, 4, 90))
B.wait(1)
good, why = ask(ann, "Buy", s.uid)
ok(not good and string.find(why, "closer"), "not from far away", why)
to(ann, s)
good, why = ask(ann, "Buy", s.uid)
ok(not good and string.find(why, "more Meme Coins") and count(ann) == 0, "not without the coins", why)
local price = FI.price("Leone")
ok(price > 10000, "a legendary is expensive", price)
B.edit(ann, function(d)
	d.coins, d.miles = price + 5, #EC.MILESTONES
end)
B.wait(1)
to(ann, s)
local answers = {}
for i = 1, 3 do -- three clicks at once
	E.task.spawn(function()
		answers[i] = table.pack(E.invoke(B.remotes.Request, ann, "Buy", s.uid))
	end)
end
B.wait(0.5)
local d = Data.data(ann)
ok(count(ann) == 1 and d.seen.Leone == 1 and d.stats.bought == 1, "one Leone, however often you click", count(ann))
ok(d.coins < 5 + EC.levelPay(2) + EC.levelPay(3) + EC.levelPay(4) + EC.levelPay(5), "and paid for", d.coins)
B.edit(bob, function(x)
	x.coins = price
end)
to(bob, s)
good, why = ask(bob, "Buy", s.uid)
ok(good and why.id == "Leone", "Bob can buy the same one: nobody takes it from him", why)
good = ask(bob, "Buy", 999999)
ok(not good, "an invented number is refused")
-- what the players see of it
s = Find.send("Fenicotto")
local pink = s.uid
B.wait(W.CATWALK_T / 2 - 1.2)
B.edit(ann, function(x)
	x.coins = 12000
end)
B.at(ann, V3(-7, 4, 26))
look(V3(-24, 11, 47), V3(2, 8, 12))
B.wait(1.4)
local View = B.cl.require("src/client/CreatureView")
local u = View.units[s.part]
ok(u and u.rig and u.price and string.find(u.price.Text, "4,320"), "it carries its price", u and u.price and u.price.Text)
shot("catwalk")
u.prompt.Triggered:Fire(ann)
B.wait(0.6)
ok(Data.data(ann).seen.Fenicotto == 1 and find(PG.MainHUD, "Friend") ~= nil, "holding the button buys it")
look(V3(70, 34, 70), V3(-6, 4, 0))
shot("catwalk-wide")
B.wait(W.CATWALK_T)
ok(s.uid ~= pink, "at the end it is gone")
good, why = ask(ann, "Buy", pink)
ok(not good, "and cannot be bought any more", why)

-- eggs --------------------------------------------------------------------------------------------------------
local nest = W.NESTS[1]
good, why = ask(ann, "Nest", 1)
ok(not good, "no egg from far away", why)
B.at(ann, nest.at + V3(0, 4, 9))
look(nest.at + V3(9, 9, 19), nest.at + V3(0, 3, 0))
B.wait(1.2)
local prompt
for _, p in E.game:GetService("CollectionService"):GetTagged("Nest") do
	if p:GetAttribute("Nest") == 1 then
		prompt = p.Nest
	end
end
ok(prompt.Enabled, "the egg can be taken")
shot("nest")
E.game:GetService("ProximityPromptService").PromptTriggered:Fire(prompt, ann)
B.wait(1.2)
d = Data.data(ann)
ok(#d.eggs == 1 and d.eggs[1].k == "Meadow", "an egg to carry", #d.eggs)
ok(not prompt.Enabled, "and the nest is empty")
good, why = ask(ann, "Nest", 1)
ok(not good and string.find(why, "empty"), "for a while", why)
good, why = ask(ann, "Hatch", 1)
ok(not good and string.find(why, "walking"), "it does not hatch by itself", why)
-- jumping about the map is not walking
B.at(ann, nest.at + V3(0, 4, 90))
B.wait(1.1)
B.at(ann, V3(0, 4, 40))
B.wait(1.1)
B.at(ann, nest.at + V3(0, 4, 9))
B.wait(2.1)
ok(Data.data(ann).eggs[1].m < 25, "teleporting does not count", Data.data(ann).eggs[1].m)
local before = Data.data(ann).eggs[1].m
for i = 1, 100 do -- ten seconds at walking speed
	B.at(ann, V3(-60 + i * 2.8, 4, 34))
	B.wait(0.1)
end
local far = Data.data(ann).eggs[1].m - before
ok(far > 70 and far < 100, "ten seconds of walking are about 90 metres", far)
ok(math.abs((ann:GetAttribute("Egg1") or 0) - Data.data(ann).eggs[1].m) <= 1, "and she can see them", ann:GetAttribute("Egg1"))
B.edit(ann, function(x)
	x.eggs = { { k = "Meadow", m = 598 }, { k = "Candy", m = 700 }, { k = "Star", m = 90 } }
	x.stats.caught = 1
end)
B.at(ann, W.NESTS[2].at + V3(0, 4, 6))
B.wait(1.2)
good, why = ask(ann, "Nest", 2)
ok(not good and string.find(why, "3 eggs") and Data.data(ann).nests["2"] == nil, "three are enough, and the nest keeps its egg", why)
for i = 1, 20 do
	B.at(ann, V3(-20 + i * 2.8, 4, 34))
	B.wait(0.1)
end
B.wait(1.2)
ok(Data.data(ann).eggs[1].m == 600, "ready", Data.data(ann).eggs[1].m)
ok(string.find(find(PG.MainHUD, "NextStep").Text.Text, "PETS"), "the next step says so", find(PG.MainHUD, "NextStep").Text.Text)
look(V3(-24, 11, 47), V3(2, 8, 12))
press("MainHUD", "Find")
ok(visible(find(PG.FindUI, "Window")), "the PETS window opens")
shot("pets")
good = ask(ann, "Hatch", 2)
ok(not good, "the second one is not ready")
before = count(ann)
find(find(PG.FindUI, "Egg1"), "Hatch").Activated:Fire()
B.wait(0.9)
shot("hatching")
B.wait(1.3)
shot("hatched")
B.wait(3)
d = Data.data(ann)
ok(count(ann) == before + 1 and #d.eggs == 2 and d.eggs[1].k == "Candy" and d.stats.hatched == 1, "out it comes, and the others stay", count(ann))
ok(not visible(find(PG.HatchUI, "Dark")), "the show is over")
B.edit(ann, function(x, D)
	x.eggs = { { k = "Star", m = 2000 } }
	while D.count(x.creatures) < EC.BAG do
		D.give(x, "Cat")
	end
end)
B.wait(1)
good, why = ask(ann, "Hatch", 1)
ok(not good and string.find(why, "full") and #Data.data(ann).eggs == 1, "a full bag keeps the egg", why)
B.edit(ann, function(x)
	x.creatures = {}
end)
B.wait(1)
good, why = ask(ann, "Hatch", 1)
ok(good and FI.chances(FI.EGG.Star.Odds, why.id) ~= nil, "a Star Egg gives what it says", why)

-- fishing -------------------------------------------------------------------------------------------------------
local pier = W.WORLDS.Meadow.PIER_AT
B.at(ann, V3(0, 4, 40))
good, why = ask(ann, "Cast", "Meadow")
ok(not good, "no fishing on the plaza", why)
good = ask(ann, "Reel")
ok(not good, "nothing to pull")
good = ask(ann, "Cast", "Moon")
ok(not good, "no lake on the moon")
B.at(ann, pier + V3(0, 3, 0))
B.wait(5)
good = ask(ann, "Cast", "Meadow")
ok(good, "the line is in the water")
good, why = ask(ann, "Cast", "Meadow")
ok(not good, "one line at a time", why)
local fished = Data.data(ann).stats.fished
good, why = ask(ann, "Reel")
ok(not good and string.find(why, "early") and Data.data(ann).stats.fished == fished, "pulling at once gives nothing", why)
B.wait(3)
ask(ann, "Cast", "Meadow")
B.wait(FI.BITE_MAX + FI.WINDOW + 1.2)
good, why = ask(ann, "Reel")
ok(not good and string.find(why, "late"), "nor does pulling too late", why)
-- and the way it is meant, with the buttons
local FishView = B.cl.require("src/client/FindView")
local fishing
for _, p in E.game:GetService("CollectionService"):GetTagged("Pier") do
	if p:GetAttribute("World") == "Meadow" then
		fishing = p.Fish
	end
end
local function round(picture)
	B.at(ann, pier + V3(0, 3, 0))
	look(pier + V3(13, 10, 15), pier + V3(-2, 2, -8))
	E.game:GetService("ProximityPromptService").PromptTriggered:Fire(fishing, ann)
	B.wait(1)
	if picture then
		shot("fishing")
	end
	for _ = 1, 260 do
		B.at(ann, pier + V3(0, 3, 0))
		if FishView.line() and FishView.line().bite then
			break
		end
		E.step(1 / 30)
	end
	ok(FishView.line() and FishView.line().bite, "it bites")
	if picture and folder then
		B.wait(0.1)
		Snap.gui(E, folder .. "/" .. (if touch then "t-" else "") .. "bite.html")
		Snap.scene(E, folder .. "/" .. (if touch then "t-" else "") .. "bite.json")
	end
	press("FishUI", "Pull")
	B.wait(0.8)
	ok(FishView.line() == nil and not visible(find(PG.FishUI, "Pull")), "the line is out again")
end
B.wait(4)
B.edit(ann, function(x)
	x.dry = FI.SURE - 1
end)
before = count(ann)
round(true)
d = Data.data(ann)
ok(d.stats.fished == fished + 1 and d.dry == 0 and count(ann) == before + 1, "the eighth one is a creature for sure", d.dry)
shot("fished")
B.wait(3)
local coins, goo = d.coins, d.mats.Goo + d.mats.Spark + d.mats.Stardust
round(false)
d = Data.data(ann)
ok(d.stats.fished == fished + 2 and (count(ann) == before + 2 or d.coins > coins or d.mats.Goo + d.mats.Spark + d.mats.Stardust > goo), "there is always something on the hook")
-- walking off
B.wait(3)
E.game:GetService("ProximityPromptService").PromptTriggered:Fire(fishing, ann)
B.wait(0.4)
B.at(ann, pier + V3(0, 3, 50))
B.wait(0.4)
ok(FishView.line() == nil, "walking away ends it")

-- trophies ------------------------------------------------------------------------------------------------------------
good, why = ask(ann, "Trophy", "Ghepardo")
ok(not good and string.find(why, "8 races"), "first the races", why)
good = ask(ann, "Trophy", "Leone")
ok(not good, "Leone is no trophy")
good = ask(ann, "Trophy", "find")
ok(not good, "nor is rubbish")
B.edit(ann, function(x)
	x.stats.races, x.stats.bonks = 8, 40
end)
B.wait(2)
press("MainHUD", "Find")
shot("pets2")
press("FindUI", "Claim", "Ghepardo")
d = Data.data(ann)
ok(d.trophies.Ghepardo and d.seen.Ghepardo == 1, "the cheetah is hers")
good, why = ask(ann, "Trophy", "Ghepardo")
ok(not good, "only once", why)
local cheetah
for uid, c in d.creatures do
	if c.id == "Ghepardo" then
		cheetah = uid
	end
end
good, why = ask(ann, "Release", cheetah)
ok(not good and Data.data(ann).creatures[cheetah], "and cannot be lost by accident", why)

-- a giant pays with an egg
B.edit(ann, function(x)
	x.eggs = {}
end)
B.at(ann, V3(-6, 8, 42))
Events.begin("Giant")
B.wait(1)
box:SetAttribute("Hp", 14)
for _ = 1, 40 do
	B.at(ann, V3(-6, 8, 42))
	ask(ann, "Bonk")
	B.wait(0.2)
end
d = Data.data(ann)
ok(#d.eggs == 1 and d.eggs[1].k == "Star", "the winner gets a Star Egg", #d.eggs)

-- the index knows how
press("MainHUD", "Encyclopedia")
press("EncyclopediaUI", "FilterBrainrot")
B.wait(1)
local cards = 0
for _, c in find(PG.EncyclopediaUI, "Grid"):GetChildren() do
	cards += if c.Name == "Card" then 1 else 0
end
ok(cards == 20, "twenty brainrots in the index", cards)
shot("index3")
press("EncyclopediaUI", "Close")

-- rubbish
for _, q in { { "Buy" }, { "Buy", "1" }, { "Buy", 0 / 0 }, { "Nest", -1 }, { "Nest", 1.5 }, { "Nest", 7 }, { "Hatch", 0 }, { "Hatch", 9 }, { "Cast", {} }, { "Reel", 1 }, { "Trophy", "START" } } do
	local was = Data.data(ann)
	good = ask(ann, table.unpack(q))
	ok(not good and Data.data(ann) == was, "refused: " .. tostring(q[1]) .. " " .. tostring(q[2]))
end

-- still there tomorrow
B.edit(ann, function(x)
	x.eggs = { { k = "Candy", m = 321 } }
	x.dry = 3
end)
E.leave(ann)
B.wait(2)
local back = B.ready(B.join("Ann", 11))
ok(#back.eggs == 1 and back.eggs[1].k == "Candy" and back.eggs[1].m >= 321 and back.dry == 3 and back.trophies.Ghepardo and back.nests["1"] ~= nil and back.stats.bought == 2, "eggs, nests and trophies are saved")
local odd = Data.clean({ eggs = { { k = "Meadow", m = 1e9 }, { k = "Gold" }, 7, { k = "Star", m = 0 / 0 }, { k = "Candy" }, { k = "Candy" }, { k = "Candy" } }, nests = { ["1"] = "x", ["99"] = 5 }, trophies = { Cat = true, Castoro = 1, Fenice = true }, dry = 1e9 })
ok(Data.wrong(odd) == nil and #odd.eggs == 3 and odd.eggs[1].m == 600 and odd.eggs[2].m == 0 and odd.nests["99"] == nil and odd.trophies.Fenice and not odd.trophies.Castoro and not odd.trophies.Cat and odd.dry <= FI.SURE, "damaged fields become sane")
B.finish("find" .. (if touch then " (phone)" else ""))
