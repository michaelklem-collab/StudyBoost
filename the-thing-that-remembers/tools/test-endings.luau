-- The other three endings, what they ask for, and what stays afterwards
local B = require("./boot")
local G = B.G
local Save = B.svc("SaveManager")
local Lore, Shop = B.shared("Story/Lore"), B.shared("ShopData")
local p = B.join("Tester", 1)
Save.change(p, function(d)
	d.best = 12
end)
local function docs(kinds)
	Save.change(p, function(d)
		d.docs = {}
		for id in Lore.DOC do
			if string.find(kinds, string.sub(id, 1, 1), 1, true) then
				d.docs[id] = true
			end
		end
	end)
end
local function begin()
	B.ok(B.ask(p, "play", 12), "starts")
	B.step(p)
	B.ok(G.W.def.steps[G.step].id == "choice", "the choice", G.step)
end
local function home(id)
	for _ = 1, 200 do
		if G.phase == "menu" then
			break
		end
		B.calm(p)
		B.wait(0.3)
	end
	B.ok(G.phase == "menu" and G.who[p].phase == "menu", id .. ": menu", G.phase)
	B.ok(Save.data(p).endings[id] == true, id .. " is remembered")
end
docs("RD")
begin()
B.use(p, "chair")
B.ok(G.phase == "play" and not G.finale, "the chair refuses")
B.use(p, "talk")
B.toDoor(p, G.W.doors.truth.door)
B.press(p, "door:truth")
B.ok(G.W.doors.truth.door.locked, "the archive needs five documents")
B.ok(B.use(p, "copy"), "reconstruction")
home("replacement")
docs("C")
begin()
for _, id in { "cable1", "cable2", "cable3" } do
	B.ok(B.use(p, id), id)
end
home("truth")
docs("TSP")
begin()
B.ok(B.use(p, "chair"), "chair")
home("forgotten")
local d = Save.data(p)
B.ok(Shop.owns(Shop.ITEM.badge_000, d, "x"), "subject 000 tag earned")
B.ok(Shop.owns(Shop.ITEM.torch_red, d, "x") and not Shop.owns(Shop.ITEM.jacket_lab, d, "x"), "looks")
B.ok(Shop.owns(Shop.ITEM.jacket_lab, d, "michaplay15"), "michaplay15 has everything")
B.finish("ENDINGS")
