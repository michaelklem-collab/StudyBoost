-- What makes people come back: daily reward, missions, achievements, mastery, leaderboards, kill
-- effects and charms, on the real server with the real client watching.
-- lune run tools/test-career      SNAP_DIR=out also writes pictures of each page
local process = require("@lune/process")
local E = require("./engine")
local Snap = require("./snapshot")
local dir = process.env.SNAP_DIR
local bad = 0
local function check(what, ok, extra)
	print((if ok then "ok    " else "FAIL  ") .. what .. (if ok or extra == nil then "" else "   got " .. tostring(extra)))
	bad += if ok then 0 else 1
end
E.boards.SH_kills = { ["900"] = 4210, ["901"] = 3999, ["902"] = 12, ["903"] = 845, ["904"] = 2210 }
E.boards.SH_xp = { ["900"] = 910000, ["901"] = 45000 }
local me = E.addPlayer("Tester", 101)
local server = E.side(true)
local Builder = server.require("src/server/MapBuilder")
server.run("src/server/Main.server")
E.world = function()
	return Builder.world
end
local Match = server.require("src/server/MatchService")
local Profile = server.require("src/server/Profile")
local Career = server.require("src/server/Career")
local Boards = server.require("src/server/Boards")
Boards.EVERY = 10
local Destruction = server.require("src/server/Destruction")
local Weapons = server.require("src/server/WeaponService")
local Rules = server.require("src/shared/Defs/Career")
local Gear = server.require("src/shared/Defs/Gear")
E.game._p.CreatorId = 7 -- not the owner: nothing is free
E.join(me)
local client = E.side(false)
for _, q in client.require("src/client/Settings").PRESETS do
	q.tex = 32
end
client.run("src/client/Main.client")
local Wallet = client.require("src/client/Wallet")
local Page = client.require("src/client/Career")
local Armory = client.require("src/client/Armory")
local Armoury = client.require("src/client/Armoury")
local Finish = client.require("src/client/Finish")
local Menu = client.require("src/client/Menu")
local Action = E.game:GetService("ReplicatedStorage").Net.Action
local gui = me:FindFirstChild("PlayerGui")
local function run(s)
	for _ = 1, math.ceil(s * 30) do
		E.step(1 / 30)
	end
end
local function snap(name)
	if dir then
		run(0.4)
		Snap.gui(E, dir .. "/" .. name .. ".html")
		Snap.scene(E, dir .. "/" .. name .. ".json")
	end
end
local function find(name)
	for _, o in gui:GetDescendants() do
		if o.Name == name then
			return o
		end
	end
	return nil
end
local function press(name)
	local b = find(name)
	assert(b, "no button " .. name)
	b.Activated:Fire()
	run(0.3)
end
local function credits(): number
	run(0.6) -- the server sends the new figures a moment later
	return Wallet.credits
end
run(4)

-- rules ------------------------------------------------------------------------------------
local same, stats = true, {}
for _, k in { "kills", "deaths", "assists", "headshots", "melee", "vehicles", "objectives", "battles", "wins", "streaks", "best", "built", "minutes", "blocks", "missions", "mastery", "days" } do
	stats[k] = true
end
for i = 1, 400 do
	for _, kind in { "day", "week" } do
		local a, b, seen = Rules.pick(kind, 20000 + i, 101), Rules.pick(kind, 20000 + i, 101), {}
		for j = 1, 3 do
			same = same and a[j].id == b[j].id and not seen[a[j].id]
			seen[a[j].id] = true
			same = same and (stats[a[j].stat] or string.sub(a[j].stat, 1, 5) == "with:")
		end
	end
end
check("missions: three different ones, the same whoever asks", same)
local d1, w1 = Rules.now(1767571200) -- Monday 5 January 2026, 0:00 UTC
local _, w0 = Rules.now(1767571199)
check("the week turns on Monday", w1 == w0 + 1 and Rules.left(1767571199, "week") == 1 and Rules.left(1767571199, "day") == 1 and d1 * 86400 == 1767571200)

-- daily reward -------------------------------------------------------------------------------
local clock = os.time()
Career.clock = function()
	return clock
end
check("a reward waits on the first day", Page.waiting() and find("Lobby") ~= nil)
snap("career-main")
Menu.career("rewards")
run(0.3)
check("the page opens with the button", find("Claim") ~= nil)
snap("career-daily")
local before = credits()
press("Claim")
run(0.5)
check("day 1 pays 300", credits() - before == 300, credits() - before)
check("and the button is gone", find("Claim") == nil and not Page.waiting())
Action:FireServer("Daily")
run(0.5)
check("nobody fetches twice", credits() - before == 300, credits() - before)
clock += 86400
before = credits()
Profile.claim(me)
check("day 2 pays more", credits() - before == 450, credits() - before)
for _ = 3, 7 do
	clock += 86400
	before = credits()
	Profile.claim(me)
end
check("day 7 pays 2500 and a week makes an achievement", credits() - before >= 2500 + Rules.FEAT_PAY[2], credits() - before)
clock += 86400 * 3
before = credits()
Profile.claim(me)
check("a missed day starts again at 1", credits() - before == 300, credits() - before)

-- missions: do whatever today and this week ask for --------------------------------------------
clock = os.time()
Profile.stat(me, "deaths") -- turns the day back
local day, week = Rules.now(clock)
local figure = Profile.figures(me)
check("figures for the boards", figure ~= nil and figure.kills == 0)
local function byName(category)
	for id, it in Gear.WEAPONS do
		if it.category == category then
			return server.require("src/shared/Defs/Weapons")[id].name
		end
	end
end
local function fulfil(m, n)
	for _ = 1, n do
		if string.sub(m.stat, 1, 5) == "with:" then
			Profile.weaponKill(me, byName(string.sub(m.stat, 6)))
		else
			Profile.stat(me, m.stat, if m.stat == "blocks" then 50 else 1)
		end
	end
end
local first = Rules.pick("day", day, 101)[1]
local n = if first.stat == "blocks" then first.n / 50 else first.n
fulfil(first, n - 1)
run(0.5)
check("nearly there: still open", Wallet.career.dp[1] < first.n and Wallet.career.dp[1] > 0 or n == 1, Wallet.career.dp[1])
before = credits()
fulfil(first, 1)
check("the last step pays by itself", credits() - before >= first.pay, credits() - before)
run(0.5)
check("and the client knows", Wallet.career.dp[1] == first.n and Wallet.stats.missions == 1, Wallet.stats.missions)
local d = Rules.pick("day", day, 101)
for i = 2, 3 do
	fulfil(d[i], math.ceil(d[i].n / 2 / (if d[i].stat == "blocks" then 50 else 1)))
end
fulfil(Rules.pick("week", week, 101)[1], 5)
run(0.6)
snap("career-missions")

-- achievements and mastery -----------------------------------------------------------------------
before = credits()
local had = Wallet.stats.kills or 0
for i = had + 1, 120 do
	Profile.stat(me, "kills")
	Profile.weaponKill(me, "AK-74M")
	if i % 2 == 0 then
		Profile.stat(me, "headshots")
	end
end
run(1)
check("achievements in steps", Wallet.career.feats.kills == 2 and Wallet.career.feats.heads == 1, Wallet.career.feats.kills)
local arm = Wallet.arms["AK-74M"] or 0
check("mastery of the weapon follows its eliminations", (Wallet.career.mast["AK-74M"] or 0) == Rules.mastery(arm) and Rules.mastery(arm) >= 5, arm)
check("both have paid", credits() > before + 2000)
check("a charm that must be earned is still locked", not Wallet.has("charm:target"))
for _ = 1, 30 do
	Profile.stat(me, "headshots")
end
run(0.5)
check("and comes with its achievement", Wallet.has("charm:target") and Profile.has(me, "charm:target"))
press("Pagefeats")
snap("career-feats")

-- leaderboards ----------------------------------------------------------------------------------------
press("Pageboards")
press("Boardkills")
run(0.5)
check("the board shows the best", Page.lists and Page.lists.kills[1][1] == "Player900" and #Page.lists.kills == 5, Page.lists and #Page.lists.kills)
coroutine.wrap(Boards.write)(me, Profile.figures(me)) -- it waits for the store
run(0.5)
check("my figures reach the store", E.boards.SH_kills["101"] == Profile.figures(me).kills and E.boards["SH_week_" .. week]["101"] == Profile.figures(me).week, E.boards.SH_kills["101"])
run(12)
Action:FireServer("Boards")
run(0.5)
check("and the list, a little later", Page.lists and #Page.lists.kills == 6)
snap("career-boards")
Menu.modal()
run(0.3)

-- kill effects and charms -----------------------------------------------------------------------------------
Menu.armory("extras")
run(0.6)
check("the armory shows effects and charms", find("effect:confetti") ~= nil and find("charm:duck") ~= nil)
press("effect:confetti")
press("effect:confetti")
press("charm:duck")
snap("career-extras")
press("charm:duck")
press("charm:duck")
run(0.5)
check("bought and hung on", Wallet.has("charm:duck") and Profile.loadoutOf(me).charm == "duck", Profile.loadoutOf(me).charm)
press("effect:stars")
press("effect:stars")
press("effect:stars")
run(0.5)
check("effect chosen", Profile.loadoutOf(me).effect == "stars", Profile.loadoutOf(me).effect)
Menu.armory("inventory")
press("TabINVENTORY")
press("Shelfcharm")
check("the inventory lists what is mine", find("charm:duck") ~= nil and find("charm:bomb") == nil)
snap("career-inventory")
press("TabWEAPONS")
snap("career-weapons")
for id, it in Gear.ITEMS do
	if it.kind == "charm" and it.id ~= "none" then
		for _, w in { "AK74", "M870", "G18", "M249", "RPG7" } do
			if Gear.WEAPONS[w] then
				local k = Armoury.of(Gear.pack(w, nil, nil, it.id))
				local prop = client.require("src/client/Factory").prop("test_" .. id .. w, k.recipe, k.colors)
				if not prop then
					check("charm " .. id .. " on " .. w, false)
				end
			end
		end
	end
	if it.kind == "effect" and it.id ~= "none" then
		Finish.play(it.id, require("@lune/roblox").Vector3.new(0, 10, 0), "Volk")
		run(0.2)
	end
end
check("every charm fits, every effect plays", true)
Armory.close()
run(0.5)

-- blocks broken in battle count for whoever broke them ----------------------------------------------------------
E.game._p.CreatorId = 101
E.enlist(me, server)
Match.admin(me, "Match", "TeamDeathmatch", "CityWarfare")
local folder = E.game:GetService("ReplicatedStorage"):FindFirstChild("Match")
local tries = 0
while not (folder:GetAttribute("Phase") == "Live" and folder:GetAttribute("Map") == "CityWarfare") do
	E.step(1 / 30)
	tries += 1
	assert(tries < 6000, "never went live")
end
run(3)
local was = Profile.figures(me) and (Wallet.stats.blocks or 0)
local broke = Destruction.broke
local V3 = require("@lune/roblox").Vector3
for x = -2, 2 do
	Weapons.blast(V3.new(x * 30, 6, 10), 9, 400, { player = me, team = me:GetAttribute("Side") }, "Test", nil)
end
run(1)
check("blocks count for the one who broke them", Destruction.broke > broke and (Wallet.stats.blocks or 0) - was >= Destruction.broke - broke - 60, (Wallet.stats.blocks or 0) - was .. " of " .. Destruction.broke - broke)

-- saved and loaded again ---------------------------------------------------------------------------------------------
E.leave(me)
run(1.5)
local kept
for _, v in E.store do
	kept = if type(v) == "table" and v.career then v else kept
end
check("saved on leaving, with achievements, missions and the days in a row", kept and kept.career.feats.kills == 2 and kept.career.login[2] >= 1 and kept.stats.missions >= 1 and kept.wk[2] > 0)
check("rubbish in the store does no harm", #Career.clean({ dp = "x", login = { 1 / 0, -5 }, feats = { kills = 99, no = 3 } }).dp == 3 and Career.clean({ feats = { kills = 99 } }).feats.kills == 5)
print(if bad == 0 then "CAREER OK" else bad .. " FAILED")
process.exit(if bad == 0 then 0 else 1)
