-- Two to four players: joining, shared tasks, hiding, being taken, leaving
local B = require("./boot")
local G = B.G
local a = B.join("Anna", 1)
local b = B.join("Berit", 2)
local Save = B.svc("SaveManager")
local Monster = B.svc("MonsterAI")
Save.change(a, function(d)
	d.best = 12
end)
B.ok(B.ask(b, "join") == false, "nobody to join yet")
B.ok(B.ask(a, "play", 6), "a starts")
B.ok(B.ask(b, "play", 1) == false, "b cannot start another story")
B.wait(1)
B.ok(B.ask(b, "join"), "b joins")
B.wait(1)
B.ok(#G.players() == 2 and (B.pos(a) - B.pos(b)).Magnitude < 20, "together")
B.use(a, "S3")
B.ok(Save.data(b).docs.S3, "documents are shared")
-- a scene waits for both
B.step(a)
B.step(a)
local n0 = G.step
B.ok(G.W.def.steps[n0].id == "last", "before the recording", G.W.def.steps[n0].id)
B.use(a, "last")
B.wait(1)
B.ok(G.phase == "cut", "scene", G.phase)
B.ask(a, "skip")
B.wait(1)
B.ok(G.phase == "cut", "one of two is not enough to skip")
B.ask(b, "skip")
B.wait(1)
B.ok(G.phase == "play", "both skip")
B.wait(1)
B.ok(Monster.state == "Hunting", "the hunt begins", Monster.state)
-- both stay where they are: taken, and back at the checkpoint, never lost
local t0 = B.E.now
while (G.who[a].taken ~= true and G.who[b].taken ~= true) and B.E.now - t0 < 60 do
	B.wait(0.2)
end
B.ok(G.who[a].taken or G.who[b].taken, "somebody is taken")
B.ok(B.E.now - t0 > 3.5, "but not at once", B.E.now - t0)
B.wait(8)
B.ok(not (G.who[a].taken and G.who[b].taken), "and comes back")
B.calm(a)
local ok, why = B.step(a)
B.ok(ok, "a escapes", why)
B.wait(1)
B.ok(Monster.state ~= "Hunting", "the hunt is over", Monster.state)
B.ok(G.W.doors.gate.door.locked, "the door is shut")
B.ask(a, "leave")
B.ok(G.phase == "play" and G.host == b, "b goes on alone")
B.calm(b)
B.step(b)
B.step(b)
for _ = 1, 200 do
	if G.chapter == 7 then
		break
	end
	B.calm(b)
	B.wait(0.2)
end
B.ok(G.chapter == 7, "b reaches chapter 7", G.chapter)
B.ok(Save.data(b).chapter == 7 and Save.data(a).chapter == 6, "each has their own bookmark", Save.data(a).chapter)
-- hiding
B.ok(B.ask(a, "join"), "a comes back")
local id
for q, t in G.W.things do
	if t.kind == "hide" and B.shared("World/Nav").path(G.W.plan, B.pos(b), t.prompt.Parent.Position) then
		id = q
	end
end
B.wait(1)
B.ok(B.use(b, id), "hides")
B.ok(G.who[b].hidden == id and b:GetAttribute("Hidden") ~= nil, "hidden")
B.use(a, id)
B.ok(G.who[a].hidden == nil, "one per hiding place")
B.ask(b, "unhide")
B.ok(G.who[b].hidden == nil, "out again")
B.E.leave(b)
B.wait(0.5)
B.ok(#G.players() == 1, "one left")
B.E.leave(a)
B.wait(1)
B.ok(G.phase == "menu", "empty server rests", G.phase)
B.finish("PARTY")
