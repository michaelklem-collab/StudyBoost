-- A robot plays the chapters a..b with the real server code: lune run tools/test-play 1 12 [seed]
local B = require("./boot")
local args = require("@lune/process").args
local a, b, seed = tonumber(args[1] or 1), tonumber(args[2] or 12), tonumber(args[3])
local G = B.G
if seed then
	math.randomseed(seed)
end
local p = B.join("Tester", 1)
B.svc("SaveManager").change(p, function(d)
	d.best = 12
end)
B.ok(B.ask(p, "play", a), "starts")
local t0 = B.E.now
local taken = 0
for n = a, b do
	local from = B.E.now
	B.ok(G.chapter == n, "chapter " .. n, G.chapter)
	if G.chapter ~= n then
		break
	end
	local stuck = false
	while G.chapter == n and not stuck do
		local id = G.W.def.steps[G.step].id
		if id == "choice" then
			break
		end
		local ok, why = B.step(p)
		B.ok(ok, string.format("chapter %d step %s", n, id), why)
		stuck = not ok
	end
	if stuck then
		break
	end
	local d = B.svc("SaveManager").data(p)
	taken = d.stats.taken
	print(string.format("%2d done in %4.0f s, taken %d times in all", n, B.E.now - from, taken))
end
if G.chapter == 12 and G.W.def.steps[G.step].id == "choice" then
	B.ok(B.use(p, "power"), "generator")
	local r = G.W.plan.rooms.surface
	B.go(p, B.shared("World/Layout").center(r.x + 4, r.z + 7), 17)
	for _ = 1, 100 do
		if G.phase == "menu" then
			break
		end
		if G.phase == "cut" then
			B.ask(p, "skip")
		end
		B.wait(0.5)
	end
	B.ok(B.svc("SaveManager").data(p).endings.escape, "ending 1")
	B.ok(G.phase == "menu", "back in the menu", G.phase)
end
print(string.format("%.0f s of play", B.E.now - t0))
B.finish("PLAY " .. a .. "-" .. b)
