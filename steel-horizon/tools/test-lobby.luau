-- Lobby, fair teams, unlocks, saving and Robux purchases, on the real server scripts.
local process = require("@lune/process")
local E = require("./engine")
E.first = { "Conquest", "Countryside" } -- the terrain below stands for that map
local server = E.side(true)
local Builder = server.require("src/server/MapBuilder")
function Builder.terrain() end
local Shop = server.require("src/shared/Defs/Shop")
local Progress = server.require("src/shared/Defs/Progress")
-- the owner has created products on the website, not very tidily; the two passes are real passes
E.game._p.GameId = 4242
E.products = {
	{ id = 1002, name = "Tier II vehicle" }, { id = 9001, name = "Something from another game" }, { id = 1003, name = "tier iii vehicle" }, { id = 1004, name = "TIER IV VEHICLE" },
	{ id = 1005, name = "Tier V Vehicle!" }, { id = 2001, name = "Crate of Credits" },
}
for _, item in Shop.ITEMS do
	item.pass = if item.key == "vip" then 3001 elseif item.key == "arsenal" then 3002 else 0
end
Shop.PASSES[1].pass, Shop.PASSES[2].pass = 3001, 3002
server.run("src/server/Main.server")
local Match = server.require("src/server/MatchService")
local Profile = server.require("src/server/Profile")
local Defs = server.require("src/shared/Defs/Vehicles")
local Vehicles = server.require("src/server/VehicleService")
local Action = E.game:GetService("ReplicatedStorage").Net.Action
local match = E.game:GetService("ReplicatedStorage"):FindFirstChild("Match")
local Market = E.game:GetService("MarketplaceService")
E.game._p.CreatorId = 1
local bad = 0
local function check(what, ok, extra)
	print((if ok then "ok    " else "FAIL  ") .. what .. (if ok or extra == nil then "" else "   got " .. tostring(extra)))
	if not ok then
		bad += 1
	end
end
local function run(s)
	for _ = 1, math.ceil(s * 30) do
		E.step(1 / 30)
	end
end
local function op(p, ...)
	Action.OnServerEvent:Fire(p, ...)
end
local function count(side)
	return Match.headcount(side)
end
local ps = {}
local function join(i)
	local p = E.addPlayer("P" .. i, 100 + i)
	E.join(p)
	ps[i] = p
	return p
end
while match:GetAttribute("Phase") ~= "Live" do
	E.step(1 / 30)
	assert(E.now < 400 and next(E.errors) == nil, "the map never loaded: " .. tostring(next(E.errors)))
end
Match.admin(ps[1] or { UserId = 1 }, "Bots", 0)
match:SetAttribute("Bots", 0)

-- lobby -------------------------------------------------------------------------------------
local a = join(1)
run(1)
check("new player starts in the lobby with no team", a:GetAttribute("Lobby") == true and a:GetAttribute("Side") == nil)
check("and stands in the hall", a.Character and (a.Character.PrimaryPart.Position - server.require("src/shared/Config").LOBBY).Magnitude < 150)
op(a, "Spawn", "T-55A")
run(0.3)
check("cannot deploy from the lobby", not a:GetAttribute("Alive") and a:GetAttribute("Vehicle") == nil)
op(a, "Redeploy")
op(a, "Team", "Purple")
op(a, "Team", nil)
run(0.1)
check("nonsense team names are ignored", a:GetAttribute("Side") == nil)

-- fair teams ----------------------------------------------------------------------------------
for i = 2, 11 do
	join(i)
end
run(1)
for i = 1, 11 do
	op(ps[i], "Team", "Sokol") -- everybody wants blue
end
run(0.2)
check("eleven people press BLUE: only one gets in", count("Sokol") == 1 and count("Volk") == 0, count("Sokol") .. " v " .. count("Volk"))
local worst = 0
for _ = 1, 400 do -- people clicking at random, over and over
	op(ps[math.random(11)], "Team", if math.random() < 0.85 then "Sokol" else "Volk")
	worst = math.max(worst, math.abs(count("Sokol") - count("Volk")))
	if math.random() < 0.2 then
		run(0.04)
	end
end
for i = 1, 11 do
	op(ps[i], "Team", "Any")
	worst = math.max(worst, math.abs(count("Sokol") - count("Volk")))
end
check("teams never differ by more than one while joining", worst <= 1, worst)
check("everyone ends up on a team", count("Sokol") + count("Volk") == 11, count("Sokol") + count("Volk"))
-- the gates in the hall
local walker = join(12)
run(1)
local gates, portals = {}, 0
for _, o in E.workspace:FindFirstChild("Lobby"):GetDescendants() do
	if o:IsA("BasePart") and o.CanTouch and o.Size.X == 44 then
		table.insert(gates, o)
	elseif o:IsA("BasePart") and o.CanTouch and o.Size.X == 13 then
		portals += 1
	end
end
check("two gates, and a portal for every mode", #gates == 2 and portals == #server.require("src/shared/Defs/Modes").ORDER, #gates .. " and " .. portals)
local walkerBody = walker.Character.PrimaryPart
for _, g in gates do
	g.Touched:Fire(walkerBody)
end
run(2)
check("the gates stay shut until a mode is chosen", walker:GetAttribute("Side") == nil)
local modeNow = Match.mode.id
op(walker, "Mode", "ORDER")
op(walker, "Mode", {})
op(walker, "Mode", 0 / 0)
check("nonsense is not a mode", walker:GetAttribute("ModePick") == nil)
op(walker, "Mode", if modeNow == "TankBattle" then "Conquest" else "TankBattle")
run(2)
check("one player does not end a battle that others are in", Match.mode.id == modeNow and walker:GetAttribute("ModePick") ~= nil, Match.mode.id)
for _, g in gates do
	g.Touched:Fire(walkerBody)
end
run(0.2)
check("walking through a gate joins a team", walker:GetAttribute("Side") ~= nil and not walker:GetAttribute("Lobby"))
op(walker, "Lobby")
run(1)
check("and has to choose a mode again there", walker:GetAttribute("ModePick") == nil)
check("and you can go back to the lobby", walker:GetAttribute("Side") == nil and walker:GetAttribute("Lobby") == true and walker.Character ~= nil)
E.leave(walker)
-- a whole side walks out
local quit = 0
for i = 1, 11 do
	if ps[i]:GetAttribute("Side") == "Volk" and quit < 4 then
		quit += 1
		E.leave(ps[i])
		ps[i] = false
	end
end
local gap = math.abs(count("Sokol") - count("Volk"))
run(8)
check("people leave (gap was " .. gap .. "): teams are evened out", math.abs(count("Sokol") - count("Volk")) <= 1, count("Sokol") .. " v " .. count("Volk"))
-- gap while everybody is fighting
local soldiers = {}
for i = 1, 11 do
	if ps[i] then
		op(ps[i], "Spawn", "infantry")
		table.insert(soldiers, ps[i])
	end
end
run(1)
local small = if count("Volk") <= count("Sokol") then "Volk" else "Sokol"
for _, p in soldiers do
	if p:GetAttribute("Side") == small and count(small) > 1 then
		E.leave(p)
	end
end
local before = math.abs(count("Sokol") - count("Volk"))
run(5)
local early = math.abs(count("Sokol") - count("Volk"))
run(32 * math.max(1, before))
check("nobody is pulled out of a fight straight away", early == before, early)
check("but an unfair split does not last", math.abs(count("Sokol") - count("Volk")) <= 1, count("Sokol") .. " v " .. count("Volk"))

-- bots top up the smaller side
for _, p in soldiers do
	if p.Parent then
		E.leave(p)
	end
end
run(0.5)
check("everyone gone", count("Sokol") + count("Volk") == 0)

-- choosing the mode ---------------------------------------------------------------------------
do
	local match = Match.folder
	local function until_(limit, f)
		local t0 = E.now
		while not f() and E.now - t0 < limit do
			E.step(1 / 30)
		end
		return f()
	end
	local a = join(30)
	run(1)
	op(a, "Mode", "TankBattle")
	check("alone in the lobby: the chosen mode starts at once", until_(60, function()
		return Match.mode.id == "TankBattle" and Match.live
	end), Match.mode.id)
	local map = Match.mapId
	op(a, "Mode", "CTF")
	run(2)
	check("a change of mind on an untouched field keeps the theatre", Match.mode.id == "CTF" and Match.mapId == (if table.find(Match.mode.maps, map) then map else Match.mapId) and Match.live, Match.mapId)
	op(a, "Team", "Volk")
	run(0.5)
	op(a, "Spawn", "infantry")
	run(1)
	check("and one can play it", a:GetAttribute("Alive") == true and a:GetAttribute("Side") == "Volk")
	op(a, "Mode", "Conquest")
	check("no choosing from the battlefield", a:GetAttribute("ModePick") == "CTF")
	local c, d2 = join(31), join(32)
	run(1)
	op(c, "Mode", "Conquest")
	run(3)
	check("one of two is not a majority", Match.mode.id == "CTF" and match:GetAttribute("PickConquest") == 1)
	op(d2, "Mode", "Conquest")
	run(4)
	check("two of three are, but the fighters get a warning", Match.mode.id == "CTF" and match:GetAttribute("NextMode") == "Conquest")
	check("then the battle changes", until_(60, function()
		return Match.mode.id == "Conquest" and Match.live
	end), Match.mode.id)
	run(3)
	check("and stays", Match.mode.id == "Conquest" and match:GetAttribute("NextMode") == nil)
	for _, p in { a, c, d2 } do
		E.leave(p)
	end
	run(1)
end

-- unlocks -------------------------------------------------------------------------------------
local b = join(20)
run(1)
local data = Profile.live[b].data
check("starting credits", data.credits == Shop.START, data.credits)
op(b, "Team", "Volk")
run(0.2)
op(b, "Spawn", "Su-57")
run(0.5)
check("a locked jet cannot be deployed", b:GetAttribute("Vehicle") == nil)
op(b, "Buy", "Su-57")
check("nor bought without the credits", not data.owned["Su-57"] and data.credits == Shop.START)
for _, junk in { "nope", "ORDER", 5, {}, "id" } do
	op(b, "Buy", junk)
	op(b, "Order", "vehicle", junk)
	op(b, "Order", junk, 1)
end
check("junk purchases do nothing", data.credits == Shop.START and next(data.owned) == nil)
Match.award(b, 1500, "test")
local paid = 0 -- fifteen hundred points are experience as well: two levels, each with its own pay
for l = 2, (Progress.at(data.xp)) do
	paid += Progress.reward(l)
end
check("score turns into credits", data.credits == Shop.START + 1500 + paid and data.xp == 1500, data.credits)
check("and into levels", b:GetAttribute("Level") == nil or Progress.at(data.xp) == 3, data.xp)
local rich = data.credits
op(b, "Buy", "MiG-21bis")
check("buying with credits", data.owned["MiG-21bis"] == true and data.credits == rich - Shop.price(Defs["MiG-21bis"]))
op(b, "Buy", "MiG-21bis")
check("never charged twice", data.credits == rich - Shop.price(Defs["MiG-21bis"]))
op(b, "Spawn", "MiG-21bis")
run(0.5)
for _, r in Vehicles.list do
	if r.forPlayer == b then
		op(b, "Enter", r.id)
	end
end
run(0.2)
local rec = Vehicles.byPlayer[b]
check("unlocked jet deploys", rec and rec.type == "MiG-21bis")
for id in Shop.STARTER do
	check("free: " .. id, Profile.owns(b, id))
end
for _, id in { "F-5E", "Mi-8", "T-34-85", "HMMWV", "Grif", "GI", "Sapper" } do
	check("has to be unlocked: " .. id, not Profile.owns(b, id) and Shop.price(Defs[id]) > 0)
end
local classes = {}
for _, id in Defs.ORDER do
	local d = Defs[id]
	assert(d.nation and d.tier and Shop.NATION_NAME[d.nation], id)
	if Profile.owns(b, id) and id ~= "MiG-21bis" then
		classes[d.class] = (classes[d.class] or 0) + 1
	end
end
local one = true
for _, class in { "jet", "heli", "tank", "ifv", "apc", "car", "boat" } do
	one = one and classes[class] == 1
end
check("exactly one of every class is free", one)

-- Robux -----------------------------------------------------------------------------------------
local Decision = server.require("src/server/Profile").receipt
local function receipt(id, product, user)
	local out
	E.task.spawn(function()
		out = Decision({ PlayerId = user or b.UserId, ProductId = product, PurchaseId = id }).Name
	end)
	for _ = 1, 30 * 40 do
		if out then
			break
		end
		E.step(1 / 30)
	end
	return out
end
op(b, "Order", "vehicle", "F-22A")
run(0.1)
check("prompt for the right product", E.prompts[1] and E.prompts[1].product == 1005 and E.prompts[1].player == b)
check("receipt granted", receipt("r1", 1005) == "PurchaseGranted")
check("and the jet is theirs", data.owned["F-22A"] == true)
check("and it is already in the store", E.store["SteelHorizon_v1/p_120"].owned["F-22A"] == true)
local c0 = data.credits
check("credit pack", receipt("r2", 2001) == "PurchaseGranted" and data.credits == c0 + Shop.PACKS[1].credits)
check("same receipt again adds nothing", receipt("r2", 2001) == "PurchaseGranted" and data.credits == c0 + Shop.PACKS[1].credits)
E.storeFails = true
check("store down: Roblox is told to retry", receipt("r3", 2001) == "NotProcessedYet")
E.storeFails = false
check("retry succeeds, paid out once", receipt("r3", 2001) == "PurchaseGranted" and data.credits == c0 + Shop.PACKS[1].credits * 2, data.credits - c0)
check("unknown product is not accepted", receipt("r4", 777) == "NotProcessedYet")
check("absent player is not lost", receipt("r5", 2001, 99999) == "NotProcessedYet")
check("no order on record becomes a voucher", receipt("r6", 1004) == "PurchaseGranted" and data.tokens["4"] == 1)
local c1 = data.credits
op(b, "Buy", "F-15C")
check("voucher unlocks for free", data.owned["F-15C"] == true and data.credits == c1 and data.tokens["4"] == 0)
Market.PromptGamePassPurchaseFinished:Fire(b, 3001, true)
Match.award(b, 100, "test")
run(0.1)
check("VIP pays double, levels a little more", data.credits == c1 + math.floor(200 * Progress.multiplier((Progress.at(data.xp))) + 1e-6), data.credits - c1)
Market.PromptGamePassPurchaseFinished:Fire(b, 3002, false)
run(0.1)
check("cancelled pass gives nothing", not Profile.owns(b, "Su-57"))
local final
local ids = E.game:GetService("ReplicatedStorage"):FindFirstChild("ShopIds")
check("products are found by their names", ids:GetAttribute("tier2") == 1002 and ids:GetAttribute("tier3") == 1003 and ids:GetAttribute("tier5") == 1005 and ids:GetAttribute("pack1") == 2001 and ids:GetAttribute("pack2") == nil and ids:GetAttribute("Ready") == 7, ids:GetAttribute("Ready"))
E.prompts = {}
op(b, "Order", "pack", 2)
run(0.1)
check("a product that does not exist yet opens no window", #E.prompts == 0)
table.insert(E.products, { id = 2002, name = "Truck of credits" })
op(b, "Admin", "Shop")
run(1)
check("only the game owner may look for products", ids:GetAttribute("pack2") == nil)
run(190)
check("a new product appears without a restart", ids:GetAttribute("pack2") == 2002)
op(b, "Order", "pack", 2)
run(0.1)
check("and can be bought", E.prompts[1] and E.prompts[1].product == 2002)

final = data.credits

-- saving --------------------------------------------------------------------------------------------
E.leave(b)
run(1)
local saved = E.store["SteelHorizon_v1/p_120"]
check("saved on leaving, lock released", saved.credits == final and saved.lock == nil, saved.credits)
local c = E.addPlayer("P20", 120)
E.join(c)
run(1)
check("everything is back next time", Profile.live[c].data.credits == final and Profile.live[c].data.owned["F-22A"] and Profile.live[c].data.owned["MiG-21bis"])
-- another server takes the profile over: this one must not overwrite it
E.store["SteelHorizon_v1/p_120"].lock = { job = "server-B", t = os.time() }
E.store["SteelHorizon_v1/p_120"].credits = 77777
Match.award(c, 500, "test")
E.leave(c)
run(12)
check("a server that lost the lock cannot overwrite", E.store["SteelHorizon_v1/p_120"].credits == 77777)
-- outage while joining: play with free vehicles, nothing is wiped
E.store["SteelHorizon_v1/p_121"] = { v = 1, credits = 9000, owned = { ["T-14"] = true } }
E.storeFails = true
local d = E.addPlayer("P21", 121)
E.join(d)
run(6)
check("outage: not ready, free vehicles only", not Profile.live[d].ready and Profile.owns(d, "T-55A") and not Profile.owns(d, "T-14"))
Match.award(d, 300, "test")
E.storeFails = false
run(12)
check("loads when the store is back, and keeps what was earned meanwhile", Profile.live[d].ready and Profile.live[d].data.credits == 9300 and Profile.owns(d, "T-14"), Profile.live[d].data.credits)
for _, f in E.closing do
	E.task.spawn(f)
end
run(2)
check("server shutdown saves everybody", E.store["SteelHorizon_v1/p_121"].credits == 9300 and E.store["SteelHorizon_v1/p_121"].lock == nil)
local n = 0
for m, k in E.errors do
	n += 1
	print("  x" .. k, string.match(m, "^[^\n]*"))
end
print(if n + bad == 0 then "LOBBY OK" else "LOBBY FAILED: " .. bad .. " checks, " .. n .. " errors")
process.exit(if n + bad == 0 then 0 else 1)
