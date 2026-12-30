-- Continue at every step of every chapter; saving, locks, purchases; nonsense from clients
local B = require("./boot")
local E, G = B.E, B.G
local Save = B.svc("SaveManager")
local Chapters = B.shared("Story/Chapters")
local args = require("@lune/process").args
local from, to = tonumber(args[1] or 1), tonumber(args[2] or 12)
local p = B.join("Tester", 1)
for n = from, to do
	for i in Chapters[n].steps do
		Save.change(p, function(d)
			d.chapter, d.step, d.best, d.seed = n, i, math.max(n, d.best), 40 + i
		end)
		B.ok(B.ask(p, "continue"), "continue")
		B.wait(0.5)
		B.ok(G.chapter == n and G.step == i, string.format("%d.%d", n, i), G.chapter .. "." .. G.step)
		if Chapters[n].steps[i].id ~= "choice" then
			local ok, why = B.step(p)
			B.ok(ok, string.format("continue at chapter %d step %d (%s)", n, i, Chapters[n].steps[i].id), why)
		end
		B.ask(p, "leave")
		B.ok(G.phase == "menu", "left")
	end
end
if from == 1 then
	-- the save itself
	local ok = B.run(Save.saveNow, p)
	B.ok(ok, "saved")
	local best = Save.data(p).best
	E.leave(p)
	B.wait(2)
	p = B.join("Tester", 1)
	B.ok(Save.data(p).best == best, "loaded again", Save.data(p).best)
	local bad = Save.clean({ chapter = 99, best = "x", docs = { R1 = true, HAX = true }, endings = { escape = 1 }, prefs = { sound = 0 / 0, voices = "no" }, wear = { torch = "jacket_lab" }, owned = { nothing = true } })
	B.ok(bad.chapter == 12 and bad.best == 0 and bad.docs.R1 and not bad.docs.HAX and not bad.endings.escape and bad.prefs.sound == 1 and bad.wear.torch == "torch_std" and next(bad.owned) == nil, "a broken document is repaired")
	-- shop
	E.game._p.GameId = 77
	for i, q in B.shared("ShopData").ITEMS do
		if q.robux then
			table.insert(E.products, { id = 500 + i, name = "TTR " .. q.name })
		end
	end
	local Shop = B.svc("Shop")
	B.run(Shop.find)
	B.ok(B.ask(p, "buy", "jacket_lab") == true and #E.prompts == 1, "purchase window", #E.prompts)
	local num = E.prompts[1].product
	local r = { PlayerId = 1, ProductId = num, PurchaseId = "a1" }
	local Granted = E.game:GetService("MarketplaceService")
	_ = Granted
	B.ok(tostring(B.run(Shop.receipt, r)):find("Granted") ~= nil, "granted")
	B.ok(Save.data(p).owned.jacket_lab and Save.data(p).wear.jacket == "jacket_lab", "owned and worn")
	B.ok(tostring(B.run(Shop.receipt, r)):find("Granted") ~= nil and #Save.data(p).receipts == 1, "only once")
	E.storeFails = true
	B.ok(tostring(B.run(Shop.receipt, { PlayerId = 1, ProductId = num, PurchaseId = "a2" })):find("NotProcessed") ~= nil, "not granted when it cannot be saved")
	E.storeFails = false
	B.ok(B.ask(p, "wear", "badge_000") == false, "not earned, not worn")
	-- nonsense
	for _, q in { { "play", 7.5 }, { "play", -1 }, { "play", "x" }, { "code", {}, 3 }, { "puzzle", 5 }, { "puzzle", "panel", 3 }, { "mark", "x" }, { "voice" }, { "prefs", 3 }, { "prefs", { sound = 1 / 0, x = 3 } }, { "buy", {} }, { "wear", 4 }, { "nothing" }, { {} } } do
		B.ask(p, table.unpack(q))
		B.wait(0.1)
	end
	B.ask(p, "leave")
	B.ask(p, "play", 2)
	B.wait(1)
	B.press(p, "terminal")
	B.wait(0.5)
	B.ok(not G.done.terminal, "too far away")
	B.ok(B.ask(p, "code", "guard", "1710") == false, "a code from far away")
	local at = B.pos(p)
	p.Character:PivotTo(E.spawnAt or require("@lune/roblox").CFrame.new(at + require("@lune/roblox").Vector3.new(0, 0, -90)))
	B.wait(2)
	B.ok((B.pos(p) - at).Magnitude < 20, "teleporting is undone", (B.pos(p) - at).Magnitude)
end
B.finish("SAVE " .. from .. "-" .. to, { "DataStore", "no saved", "effect" })
