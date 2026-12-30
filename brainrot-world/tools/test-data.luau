-- Rules, fusion, saving and safety on the server.   lune run tools/test-data
local B = require("./boot")
local E, W, ok, ask = B.E, B.W, B.ok, B.ask
local Data, Creatures, Security = B.svc("PlayerDataService"), B.svc("CreatureService"), B.svc("SecurityService")
local CC = B.server.require("src/config/CreatureConfig")
local FC = B.server.require("src/config/FusionConfig")
local EC = B.server.require("src/config/EconomyConfig")
local FI = B.server.require("src/config/FindConfig")
local KEY = "BrainrotWorld_v1/p_"

-- the tables themselves -----------------------------------------------------------------------
ok(#CC.LIST == 78 and #FC.LIST == 34, "78 creatures and 34 recipes")
for _, r in FC.LIST do
	local a, b, o = CC[r.InputCreatureA], CC[r.InputCreatureB], CC[r.OutputCreature]
	ok(a and b and o and a ~= b, r.RecipeId .. " names real creatures")
	ok(o.Coins > a.Coins + b.Coins, r.RecipeId .. " earns more than what went in")
	ok(o.Kind == "Fusion" and type(r.ResultDescription) == "string" and r.CoinCost > 0 and next(r.RequiredMaterials), r.RecipeId .. " is complete")
	ok(FC.find(r.InputCreatureA, r.InputCreatureB) == r and FC.find(r.InputCreatureB, r.InputCreatureA) == r, r.RecipeId .. " works both ways round")
end
local names = {}
for _, c in CC.LIST do
	ok(not names[c.Name] and #c.Description > 10 and c.Personality, c.Id .. " has its own name and story")
	names[c.Name] = true
	ok((c.Kind == "Wild") == (c.Weight ~= nil) and (c.Kind == "Fusion") == (FC.of(c.Id) ~= nil), c.Id .. " can be got one way")
	local got = { Wild = c.Weight, Fusion = FC.of(c.Id), Catwalk = c.Kind == "Catwalk" and FI.price(c.Id) > 0, Trophy = FI.TROPHY[c.Id], Egg = FI.chances(FI.EGG.Meadow.Odds, c.Id), Fish = FI.chances(FI.PONDS.Meadow, c.Id) }
	for kind, yes in got do
		ok(not yes or kind == c.Kind, c.Id .. " only comes from " .. c.Kind, kind)
	end
	local title, how = FI.how(c.Id)
	ok(got[c.Kind] and #title > 3 and #how > 8, c.Id .. " really can be got")
end

local ann = B.join("Ann", 11)
local d = B.ready(ann)
ok(d.coins == EC.START_COINS and next(d.creatures) == nil, "a new player starts empty with a few coins")
ok(ann:GetAttribute("Plot") == 1, "gets a park")
ok(E.workspace.PlayerPlots.Plot1.NameSign.SurfaceGui.TextLabel.Text == "ANN'S PARK", "with the name on it")

-- catching ---------------------------------------------------------------------------------------
local w = Creatures.wild[1]
Creatures.renew(1, "Cat")
local function walk(i)
	B.at(ann, W.wander(Creatures.wild[i].part.CFrame.Position, Creatures.wild[i].seed, E.workspace:GetServerTimeNow()).Position + W.SPAWN.UpVector * 3)
end
local good, why = ask(ann, "Catch", w.uid)
ok(not good, "too far away to catch", why)
walk(1)
good, why = ask(ann, "Catch", w.uid)
ok(good and why.id == "Cat" and why.new and why.xp == 20, "caught a cat", why)
good, why = ask(ann, "Catch", w.uid)
ok(not good, "the same one cannot be caught twice", why)
ok(Data.count(Data.data(ann).creatures) == 1 and Data.data(ann).stats.caught == 1, "exactly one creature in the bag")
good = ask(ann, "Catch", 999999)
ok(not good, "an invented number is refused")
B.wait(3)
Creatures.renew(2, "Toaster")
walk(2)
good, why = ask(ann, "Catch", Creatures.wild[2].uid)
ok(good, "caught a toaster", why)

-- orbs
local orb
for i, o in W.ORBS do
	if o.kind == "Goo" then
		orb = i
		break
	end
end
good = ask(ann, "Orb", orb)
ok(not good or (W.ORBS[orb].at - ann.Character.PrimaryPart.CFrame.Position).Magnitude < 16, "no orb from far away")
B.at(ann, W.ORBS[orb].at)
good = ask(ann, "Orb", orb)
ok(good and Data.data(ann).mats.Goo == 1, "an orb gives one goo")
good = ask(ann, "Orb", orb)
ok(not good and Data.data(ann).mats.Goo == 1, "and only one")

-- the fusion machine ----------------------------------------------------------------------------------
local cat, toaster
for uid, c in Data.data(ann).creatures do
	if c.id == "Cat" then
		cat = uid
	else
		toaster = uid
	end
end
local function nonce()
	return E.game:GetService("HttpService"):GenerateGUID()
end
local function same(before, text)
	ok(Data.data(ann) == before, text .. " changes nothing at all")
end
local lab = W.LAB.Position + W.SPAWN.UpVector * 4
local d0 = Data.data(ann)
good, why = ask(ann, "Fuse", cat, toaster, "catloaf", nonce())
ok(not good and string.find(why, "closer"), "must stand at the machine", why)
B.at(ann, lab)
good, why = ask(ann, "Fuse", cat, toaster, "catloaf", nonce())
ok(not good and string.find(why, "Goo"), "needs the materials", why)
same(d0, "a refused fusion")
B.edit(ann, function(x)
	x.mats.Goo, x.coins = 3, 59
end)
d0 = Data.data(ann)
B.wait(3)
good, why = ask(ann, "Fuse", cat, toaster, "catloaf", nonce())
ok(not good and string.find(why, "1 more Meme Coins"), "needs the coins", why)
B.edit(ann, function(x)
	x.coins = 100
	Data.give(x, "Jelly")
	Data.give(x, "Cat")
	Data.give(x, "Dino")
	Data.give(x, "Volcano")
end)
local by = {}
for uid, c in Data.data(ann).creatures do
	by[c.id] = by[c.id] or {}
	table.insert(by[c.id], uid)
end
d0 = Data.data(ann)
local function refuse(a, b, r, text)
	B.wait(2)
	local g, y = ask(ann, "Fuse", a, b, r, nonce())
	ok(not g, text, y)
	same(d0, text)
end
refuse(cat, by.Jelly[1], "catloaf", "cat and jelly do not mix")
refuse(cat, cat, "catloaf", "one creature with itself")
refuse(by.Cat[1], by.Cat[2], "catloaf", "two cats")
refuse(cat, "c999", "catloaf", "a creature that does not exist")
refuse(cat, toaster, "eruptosaur", "asking for a better result than the recipe gives")
refuse(by.Dino[1], by.Volcano[1], "eruptosaur", "a recipe above the level")
refuse("cat", toaster, "catloaf", "rubbish instead of a number")
refuse(cat, toaster, "RARITY", "a field of the table instead of a recipe")
refuse(cat, toaster, "find", "a function of the table instead of a recipe")
ask(ann, "Lock", cat, true)
d0 = Data.data(ann)
refuse(cat, toaster, "catloaf", "a locked creature")
ask(ann, "Lock", cat, false)
ok(ask(ann, "Place", cat), "the cat moves into the park")
ok(E.workspace.PlayerPlots.Plot1.Spot1:GetAttribute("Creature") == "Cat", "and everybody can see it")

-- the real thing, asked for five times at once with two different numbers
B.wait(4)
d0 = Data.data(ann)
local n1, n2 = nonce(), nonce()
local answers = {}
E.storeDelay = 0.4
for i = 1, 5 do
	E.task.spawn(function()
		answers[i] = table.pack(E.invoke(B.remotes.Request, ann, "Fuse", if i == 2 then toaster else cat, if i == 2 then cat else toaster, "catloaf", if i < 3 then n1 else n2))
	end)
end
B.wait(1)
local d1 = Data.data(ann)
-- whoever came first won; everybody with the same number must have got the very same answer
local won, res1
for i = 1, 5 do
	if answers[i][1] then
		won, res1 = if i < 3 then n1 else n2, answers[i][2]
	end
end
ok(res1 ~= nil, "one of the five went through")
for i = 1, 5 do
	local mine = if i < 3 then n1 else n2
	ok(if answers[i][1] then mine == won and answers[i][2].uid == res1.uid else mine ~= won or answers[i][2] == "Slow down a little.", "request " .. i .. " got the right answer", answers[i][2])
end
ok(not d1.creatures[cat] and not d1.creatures[toaster], "both inputs are gone")
ok(Data.count(d1.creatures) == Data.count(d0.creatures) - 1, "two out, one in", Data.count(d1.creatures))
ok(d1.creatures[res1.uid].id == "Catloaf", "it is a Catloaf")
ok(d1.coins == d0.coins - 60 + (if res1.level then EC.levelPay(res1.level) else 0) + (if res1.miles then res1.miles.Coins else 0) and d1.mats.Goo == 0, "the exact price was paid", d1.coins)
ok(d1.seen.Catloaf == 1 and d1.recipes.catloaf == 1 and d1.stats.fused == 1, "the encyclopedia knows it")
ok(d1.spots["1"] == nil and E.workspace.PlayerPlots.Plot1.Spot1:GetAttribute("Creature") == nil, "its old place in the park is free")
B.wait(4)
ok(E.store[KEY .. 11].data.creatures[res1.uid] ~= nil and not E.store[KEY .. 11].data.creatures[cat], "saved soon afterwards")
E.storeDelay = nil

-- every recipe once, in both orders -----------------------------------------------------------------------
for i, r in FC.LIST do
	local a, b
	B.edit(ann, function(x)
		x.xp, x.coins = 1e6, 1e5
		x.mats = { Goo = 50, Spark = 50, Stardust = 50 }
		a, b = Data.give(x, r.InputCreatureA), Data.give(x, r.InputCreatureB)
		x.miles = #EC.MILESTONES
	end)
	B.wait(1.2)
	local before = Data.data(ann)
	local g, res = ask(ann, "Fuse", if i % 2 == 0 then b else a, if i % 2 == 0 then a else b, r.RecipeId, nonce())
	local after = Data.data(ann)
	ok(g and res.id == r.OutputCreature and after.creatures[res.uid].id == r.OutputCreature, r.RecipeId .. " gives exactly what it says", res)
	local paid = after.coins == before.coins - r.CoinCost
	for _, m in EC.MATERIALS do
		paid = paid and after.mats[m] == before.mats[m] - (r.RequiredMaterials[m] or 0)
	end
	ok(paid and Data.count(after.creatures) == Data.count(before.creatures) - 1 and not after.creatures[a] and not after.creatures[b], r.RecipeId .. " costs exactly what it says")
	B.edit(ann, function(x)
		Data.take(x, res.uid)
	end)
end

-- the park and the piggy bank --------------------------------------------------------------------------------
B.edit(ann, function(x)
	x.creatures, x.spots, x.coins, x.bank = {}, {}, 0, 0
	for _ = 1, 8 do
		Data.give(x, "Jelly")
	end
end)
local uids = {}
for uid in Data.data(ann).creatures do
	table.insert(uids, uid)
end
for i = 1, 6 do
	B.wait(0.4)
	ok(ask(ann, "Place", uids[i]), "place " .. i)
end
B.wait(1)
ok(not ask(ann, "Place", uids[7]), "the seventh does not fit")
ok(not ask(ann, "Place", uids[1]), "nobody lives in two places")
B.edit(ann, function(x)
	x.bank = 0
end)
B.wait(10)
local bank = Data.data(ann).bank
ok(bank > 57 and bank < 64, "six jellies earn six coins a second", bank)
good, why = ask(ann, "Collect")
ok(not good, "the piggy bank is only emptied at the piggy bank", why)
B.at(ann, (W.PLOTS[1] * W.BANK).Position + W.SPAWN.UpVector * 3)
good, why = ask(ann, "Collect")
ok(good and Data.data(ann).coins == why and why >= 57, "collected", why)
B.wait(0.3)
good = ask(ann, "Collect")
ok(not good or Data.data(ann).coins < 75, "and not a second time")
good = ask(ann, "Expand")
ok(not good and Data.data(ann).slots == 6, "a bigger park costs money")
B.edit(ann, function(x)
	x.coins = 400
end)
B.wait(1)
good = ask(ann, "Expand")
ok(good and Data.data(ann).slots == 8 and Data.data(ann).coins == 0, "a bigger park")
ok(ask(ann, "Release", uids[8]) and Data.data(ann).coins == 5 and not ask(ann, "Release", uids[8]), "letting go pays once")

-- the bag has a limit
B.edit(ann, function(x)
	while Data.count(x.creatures) < EC.BAG do
		Data.give(x, "Dino")
	end
end)
B.wait(2)
walk(3)
good, why = ask(ann, "Catch", Creatures.wild[3].uid)
ok(not good and string.find(why, "full"), "a full bag says so", why)

-- rude clients ------------------------------------------------------------------------------------------------------
B.wait(3)
for _, q in { { "Fuse" }, { "Fuse", 1, 2, 3, 4 }, { "Fuse", "c1", "c2", "catloaf" }, { "Place", { "c1" } }, { "Place", "c1", "extra" }, { "Catch", 0 / 0 }, { "Catch", 1e300 }, { "Catch", 1.5 }, { "Orb", -1 }, { "Orb", "1" }, { "Travel", "Moon" }, { "Pref", "coins", true }, { "Pref", "music", 1 }, { "GiveCoins", 1e9 }, { 5 }, {}, { "Lock", string.rep("c", 5000), true } } do
	local before = Data.data(ann)
	local g = ask(ann, table.unpack(q, 1, #q))
	ok(not g and Data.data(ann) == before, "refused: " .. tostring(q[1]) .. " " .. tostring(q[2]))
end
local passed = 0
for _ = 1, 60 do
	passed += if Security.handle(ann, "Lock", uids[1], true) then 1 else 0
end
ok(passed <= 7, "a flood of requests is cut off", passed)

-- saving, leaving, coming back ---------------------------------------------------------------------------------------
local snapshot = Data.data(ann)
E.leave(ann)
B.wait(1)
ok(E.store[KEY .. 11].lock == nil, "leaving gives the document free")
ok(E.workspace.PlayerPlots.Plot1:GetAttribute("Owner") == nil, "and the park")
local ann2 = B.join("Ann", 11)
local back = B.ready(ann2)
local function equal(a, b): boolean
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b or (type(a) == "number" and type(b) == "number" and math.abs(a - b) < 40) -- the bank goes on
	end
	for k, v in a do
		if not equal(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end
ok(equal(snapshot, back), "everything is still there after rejoining")

-- leaving in the middle of a fusion: either before or after, never in between
local a, b
B.edit(ann2, function(x)
	x.creatures, x.spots = {}, {}
	x.coins, x.xp = 1000, 0
	x.mats = { Goo = 9, Spark = 9, Stardust = 9 }
	a, b = Data.give(x, "Cat"), Data.give(x, "Toaster")
end)
B.at(ann2, lab)
E.storeDelay = 0.7
E.task.spawn(function()
	pcall(E.invoke, B.remotes.Request, ann2, "Fuse", a, b, "catloaf", nonce())
end)
B.wait(0.07)
E.leave(ann2)
B.wait(3)
E.storeDelay = nil
local s = E.store[KEY .. 11].data
local loaf = 0
for _, c in s.creatures do
	loaf += if c.id == "Catloaf" then 1 else 0
end
ok((s.creatures[a] ~= nil and s.creatures[b] ~= nil and loaf == 0 and s.coins == 1000) or (s.creatures[a] == nil and s.creatures[b] == nil and loaf == 1 and s.coins <= 1000), "a disconnect in the middle leaves a whole state", Data.count(s.creatures))
ok(Data.wrong(s) == nil, "and a valid one", Data.wrong(s))

-- the store is down: play on, warn, never overwrite
local kept = E.store[KEY .. 11]
E.storeFails = true
local ann3 = B.join("Ann", 11)
for _ = 1, 2400 do
	E.step(1 / 30)
	if Data.data(ann3) then
		break
	end
end
ok(Data.data(ann3) and Data.live[ann3].temp, "without the store the visit is temporary")
E.storeFails = false
B.edit(ann3, function(x)
	x.coins = 5
end)
B.wait(70)
E.leave(ann3)
B.wait(2)
ok(E.store[KEY .. 11] == kept, "and the saved game is untouched")

-- a short outage while playing: tried again until it works
local bob = B.join("Bob", 12)
B.ready(bob)
B.edit(bob, function(x)
	x.coins = 777
end)
E.storeFails = true
E.leave(bob)
B.wait(1)
E.storeFails = false
B.wait(12)
ok(E.store[KEY .. 12].data.coins == 777, "a save is repeated after an outage", E.store[KEY .. 12].data and E.store[KEY .. 12].data.coins)

-- another server still has the document
E.store[KEY .. 13] = { data = Data.fresh(), lock = { id = "server-B", at = os.time() } }
E.store[KEY .. 13].data.coins = 4242
local cat13 = B.join("Cleo", 13)
B.wait(5)
ok(Data.data(cat13) == nil, "waits while another server is still saving")
E.store[KEY .. 13].lock = nil
ok(B.ready(cat13).coins == 4242, "and takes over when it has finished")
-- and if a server loses its claim it stops saving
E.store[KEY .. 13].lock = { id = "server-C", at = os.time() }
E.store[KEY .. 13].data.coins = 9999
B.edit(cat13, function(x)
	x.coins = 1
end)
E.leave(cat13)
B.wait(3)
ok(E.store[KEY .. 13].data.coins == 9999, "a server that lost the claim does not overwrite", E.store[KEY .. 13].data.coins)

-- leaving while the game is still loading gives the document free at once
E.storeDelay = 1
local eve = B.join("Eve", 15)
B.wait(0.4)
E.leave(eve)
B.wait(4)
ok(E.store[KEY .. 15] and E.store[KEY .. 15].lock == nil, "leaving while loading leaves no claim behind")
-- a server that crashed is forgotten after a while, without losing anything
E.storeDelay = nil
E.store[KEY .. 16] = { data = Data.fresh(), lock = { id = "crashed", at = os.time() - 101 } }
E.store[KEY .. 16].data.coins = 616
ok(B.ready(B.join("Fay", 16)).coins == 616, "a crashed server's claim runs out")

-- a damaged document is repaired
local odd = Data.clean({ v = 1, coins = -5, xp = 0 / 0, serial = 2, creatures = { c7 = { id = "Cat" }, c8 = { id = "Nope" }, x = 3, c9 = "?" }, seen = { Cat = 1, LIST = 4 }, recipes = { find = 2, catloaf = 1 }, spots = { ["1"] = "c7", ["2"] = "c7", ["3"] = "c8" }, slots = 99, prefs = 4 })
ok(Data.wrong(odd) == nil and odd.coins == 0 and odd.serial == 7 and Data.count(odd.creatures) == 1 and Data.count(odd.spots) == 1 and odd.slots == 12 and odd.recipes.find == nil and odd.seen.LIST == nil, "damaged data becomes sane data", Data.wrong(odd))

-- closing the server saves everybody
local dan = B.join("Dan", 14)
B.ready(dan)
B.edit(dan, function(x)
	x.coins = 31
end)
E.storeDelay = 0.5
E.leave(dan) -- on Roblox the players are removed first and the server may only stop afterwards
local closed = false
E.task.spawn(function()
	for _, f in E.closing do
		f()
	end
	closed = true
end)
B.wait(0.2)
ok(not closed, "the server waits for saves that are on their way")
B.wait(3)
ok(closed, "and then stops")
ok(E.store[KEY .. 14].data.coins == 31 and E.store[KEY .. 14].lock == nil, "closing the server saves everybody")
B.finish("data", { "no saved data for Ann", "another server has taken over Cleo" })
