-- Hours of quiet play: how often the Remnant shows itself, and whether it keeps its promises
local B = require("./boot")
local V = require("@lune/roblox").Vector3
local G = B.G
local Monster, Director, Save = B.svc("MonsterAI"), B.svc("HorrorDirector"), B.svc("SaveManager")
local Nav, Layout = B.shared("World/Nav"), B.shared("World/Layout")
local args = require("@lune/process").args
math.randomseed(tonumber(args[1] or 1))
local p = B.join("Tester", 1)
Save.change(p, function(d)
	d.best = 12
end)
for _, n in { 1, 3, 5, 7, 9, 10 } do
	B.ask(p, "play", n)
	B.wait(6)
	B.calm(p)
	local cells = {}
	local x, z = Nav.free(G.W.plan, B.pos(p))
	local _, _, list = Nav.flood(G.W.plan, x, z)
	for _, c in list do
		table.insert(cells, Layout.center(c[1], c[2]))
	end
	local t0, counts, last, moved, hunts, closest = B.E.now, {}, Monster.state, 0, {}, 1e9
	local pos = nil
	Director.log = {}
	local t1, target = 0, nil
	B.told = {}
	while B.E.now - t0 < 900 do
		-- strolls about, looks around, sometimes stands
		if not target or t1 <= 0 then
			target, t1 = cells[math.random(1, #cells)], 1
		end
		local me = B.pos(p)
		if not G.who[p].taken and G.phase == "play" then
			local way = Nav.path(G.W.plan, me, target)
			local q = way and (way[2] or way[1])
			local dir = q and V.new(q.X - me.X, 0, q.Z - me.Z)
			if dir and dir.Magnitude > 1 then
				local fast = Monster.state == "Hunting"
				B.look(p, dir.Unit, fast)
				p.Character:PivotTo(require("@lune/roblox").CFrame.new(me + dir.Unit * math.min(dir.Magnitude, (if fast then 14 else 7) * B.DT)))
			else
				t1 -= 0.02
				B.look(p, V.new(math.sin(B.E.now), 0, math.cos(B.E.now)), false)
			end
		end
		B.E.step(B.DT)
		local s = Monster.state
		if s ~= last then
			counts[s] = (counts[s] or 0) + 1
			if s == "Hunting" then
				table.insert(hunts, { B.E.now })
			elseif last == "Hunting" then
				hunts[#hunts][2] = B.E.now
			end
			last = s
		elseif pos and Monster.pos and s ~= "Hunting" and s ~= "Investigating" and (Monster.pos - pos).Magnitude > 0.01 and Monster.watched(pos) and Monster.watched(Monster.pos) then
			moved += 1
		end
		pos = Monster.pos
		if pos and s ~= "Hunting" then
			closest = math.min(closest, (pos - B.pos(p)).Magnitude)
		end
	end
	local long = 0
	for i, h in hunts do
		long = math.max(long, (h[2] or B.E.now) - h[1])
		B.ok(i == 1 or h[1] - (hunts[i - 1][2] or 0) > 190, "peace between hunts")
	end
	local what = {}
	for s, c in counts do
		table.insert(what, s .. " " .. c)
	end
	table.sort(what)
	local ev = {}
	for _, q in Director.log do
		ev[q] = (ev[q] or 0) + 1
	end
	local e2 = {}
	for k, c in ev do
		table.insert(e2, k .. " " .. c)
	end
	table.sort(e2)
	print(string.format("chapter %2d, 15 min: %s | %d events: %s | hunts %d, longest %.0f s, nearest %.0f", n, table.concat(what, ", "), #Director.log, table.concat(e2, ", "), #hunts, long, closest))
	local mood = Monster.mood()
	B.ok(moved == 0, "never moves while watched", moved)
	B.ok((counts.Observing or 0) <= mood.sights + 4, "rare", counts.Observing)
	B.ok(#hunts <= mood.hunts, "at most the hunts allowed", #hunts)
	B.ok(long < 45, "hunts end", long)
	B.ok(#Director.log >= 6 and #Director.log <= 45, "neither empty nor crowded", #Director.log)
	if n == 1 then
		B.ok((counts.Observing or 0) == 0, "not in the apartment")
	end
	B.ask(p, "leave")
end
-- a hunt of its own: hiding unseen saves you, hiding under its eyes does not
B.ask(p, "play", 6)
B.wait(1)
B.wait(6)
local id
for q, t in G.W.things do
	if t.kind == "hide" and Nav.path(G.W.plan, B.pos(p), t.prompt.Parent.Position) then
		id = q
	end
end
B.go(p, G.W.things[id].prompt.Parent.Position)
B.press(p, id)
B.wait(0.3)
B.ok(G.who[p].hidden == id, "in the locker")
Monster.gone()
Monster.pos = Monster.spot(p, 20, 90, "hidden") or V.new(46, 0, 12)
Monster.startHunt(p, 20)
B.wait(30)
B.ok(G.who[p].hidden == id and Monster.state ~= "Hunting", "unseen in a locker: safe", Monster.state)
B.ask(p, "unhide")
B.finish("MONSTER")
