-- Starts the whole game in the stand-in engine, and brings a robot that can play it.
local E = require("./engine")
local roblox = require("@lune/roblox")
local V, CF = roblox.Vector3, roblox.CFrame
local B = { E = E, told = {}, debug = true }
E.workspace._p.Gravity = 196.2
E.world = function()
	return { sea = -50, height = function()
		return 0
	end }
end
local rs = E.game:GetService("ReplicatedStorage")
local remotes = E.new("Folder", "Remotes")
E.parent(remotes, rs)
for _, q in { { "RemoteFunction", "Ask" }, { "RemoteEvent", "Tell" }, { "UnreliableRemoteEvent", "Look" }, { "UnreliableRemoteEvent", "Shape" } } do
	E.parent(E.new(q[1], q[2]), remotes)
end
B.remotes = remotes
E.parent(E.new("Configuration", "Session"), rs)
B.session = rs.Session
remotes.Tell.OnClientEvent:Connect(function(...)
	table.insert(B.told, { ... })
end)
B.server = E.side(true)
function B.svc(name)
	return B.server.require("src/server/" .. name)
end
function B.shared(name)
	return B.server.require("src/shared/" .. name)
end
B.server.run("src/server/init.server")
B.G = B.svc("Game")
B.DT = 1 / 20
function B.wait(seconds: number, dt)
	for _ = 1, math.ceil(seconds / (dt or B.DT)) do
		E.step(dt or B.DT)
	end
end
function B.join(name, id)
	local p = E.addPlayer(name, id)
	E.join(p)
	for _ = 1, 400 do
		if B.svc("SaveManager").data(p) then
			return p
		end
		E.step(B.DT)
	end
	error("never ready")
end
function B.ask(p, ...)
	local done, r = false, nil
	local a = table.pack(...)
	E.task.spawn(function()
		r = table.pack(pcall(E.invoke, remotes.Ask, p, table.unpack(a, 1, a.n)))
		done = true
	end)
	for _ = 1, 600 do
		if done then
			break
		end
		E.step(B.DT)
	end
	assert(done, "no answer to " .. tostring((...)))
	assert(r[1], "CRASH " .. tostring(r[2]))
	return table.unpack(r, 2, r.n)
end
function B.run(f, ...) -- for functions that wait
	local r, a = nil, { ... }
	E.task.spawn(function()
		r = table.pack(f(table.unpack(a)))
	end)
	for _ = 1, 1200 do
		if r then
			break
		end
		E.step(B.DT)
	end
	assert(r, "it never returned")
	return table.unpack(r, 1, r.n)
end
function B.count(kind, second)
	local n = 0
	for _, q in B.told do
		if q[1] == kind and (second == nil or q[2] == second) then
			n += 1
		end
	end
	return n
end
function B.press(p, id): boolean
	local t = B.G.W and B.G.W.things[id]
	if not t or not t.prompt or not t.prompt.Enabled then
		return false
	end
	E.game:GetService("ProximityPromptService").PromptTriggered:Fire(t.prompt, p)
	return true
end
function B.pos(p)
	local r = B.G.root(p)
	return r and r.Position
end

-- the robot --------------------------------------------------------------------------------------
local Nav, Layout, Puzzle = B.shared("World/Nav"), B.shared("World/Layout"), B.shared("Story/Puzzle")
local G = B.G
function B.look(p, dir, run)
	B.svc("MultiplayerManager").look(p, dir, true, run == true, false)
end
-- lets time pass while scenes run or it was caught
local function calm(p)
	local n = 0
	while G.who[p].phase == "play" and (G.phase == "cut" or G.who[p].taken or not B.pos(p)) do
		if G.phase == "cut" and n % 20 == 10 then
			B.ask(p, "skip")
		end
		B.wait(B.DT)
		n += 1
		assert(n < 4000, "stuck in a scene")
	end
end
B.calm = calm
function B.go(p, to: any, speed: number?, stop: number?): boolean
	local n, run, chapter = 0, speed or 15, G.run
	while true do
		calm(p)
		if G.run ~= chapter or not G.W or not B.pos(p) then
			return false
		end
		local me = B.pos(p)
		local x, z = Nav.free(G.W.plan, to)
		if not x then
			return false
		end
		local goal = Layout.center(x, z)
		local d = (V.new(goal.X, me.Y, goal.Z) - me)
		if d.Magnitude < (stop or 1) or (V.new(to.X, me.Y, to.Z) - me).Magnitude < (stop or 1) then
			return true
		end
		local way = Nav.path(G.W.plan, me, to)
		if not way then
			return false
		end
		local q = way[1]
		if (V.new(q.X, me.Y, q.Z) - me).Magnitude < 2.9 then
			q = way[2] or q
		end
		local dir = V.new(q.X - me.X, 0, q.Z - me.Z)
		for id, w in G.W.doors do -- opens the doors in its way
			if w.leaf and not w.door.open and not w.door.locked and (w.door.pos - V.new(me.X, 0, me.Z)).Magnitude < 5 then
				B.press(p, "door:" .. id)
			end
		end
		if dir.Magnitude > 0.01 then
			B.look(p, dir.Unit, run > 12)
			local step = math.min(dir.Magnitude, run * B.DT)
			p.Character:PivotTo(CF.new(me + dir.Unit * step))
		end
		E.step(B.DT)
		n += 1
		assert(n < 6000, "the way never ends")
	end
end
local function toDoor(p, d): boolean
	local n = if d.side == 0 then V.new(2, 0, 0) else V.new(0, 0, 2)
	return B.go(p, d.pos + n) or B.go(p, d.pos - n)
end
B.toDoor = toDoor
local function reach(p, at): boolean -- walks there, and opens what is locked on the way if it can
	for _ = 1, 12 do
		calm(p)
		if Nav.path(G.W.plan, B.pos(p), at) then
			return B.go(p, at)
		end
		local opened = false
		for id, w in G.W.doors do
			local l = w.door.locked
			if l and not l.hidden and (l.code or l.answer or l.needs or l.docs) and toDoor(p, w.door) and (B.pos(p) - w.door.pos).Magnitude < 9 then
				if l.needs and not G.items[l.needs] then
					for tid, t in G.W.things do
						if t.kind == "item" and t.def.item == l.needs and t.prompt then
							B.use(p, tid)
						end
					end
					toDoor(p, w.door)
				end
				if l.code then
					B.wait(0.8)
					opened = B.ask(p, "code", id, l.code) == true
				else
					B.press(p, "door:" .. id)
					B.wait(0.5)
					opened = not w.door.locked
				end
				if opened then
					break
				end
			end
		end
		if not opened then
			return false
		end
	end
	return false
end
B.reach = reach
function B.use(p, id): boolean
	local t = G.W.things[id]
	if not t or not t.prompt then
		return false
	end
	local d = t.def
	if d and d.needs and not G.items[d.needs] then
		for tid, q in G.W.things do
			if q.kind == "item" and q.def.item == d.needs then
				B.use(p, tid)
				break
			end
		end
	end
	for _ = 1, 100 do -- another step may have to finish first
		if t.prompt.Enabled then
			break
		end
		calm(p)
		B.wait(0.2)
	end
	if not reach(p, t.prompt.Parent.Position) then
		if B.debug then
			print("no way to", id, B.pos(p), t.prompt.Parent.Position, G.who[p].room, G.phase, B.E.now)
		end
		return false
	end
	calm(p)
	B.wait(0.3)
	if not B.press(p, id) then
		if B.debug then
			print("no prompt", id, t.prompt and t.prompt.Enabled)
		end
		return false
	end
	B.wait(0.3)
	if t.kind == "puzzle" then
		if d.type == "route" then
			local _, need = Puzzle.route(d.size, d.seed + G.seed)
			for i, k in need do
				for _ = 1, k do
					B.ask(p, "puzzle", id, i)
				end
			end
		elseif d.type == "order" then
			B.ask(p, "puzzle", id, d.items)
		elseif d.type == "tune" then
			B.ask(p, "puzzle", id, d.target)
		else
			for _, n in d.names do
				B.ask(p, "puzzle", id, n)
			end
		end
	elseif t.kind == "voice" then
		B.ask(p, "voice", id, false)
	end
	return true
end
-- plays the current step. False if it does not get on
function B.step(p, choice): (boolean, string?)
	local run, n = G.run, G.step
	local s = G.W.def.steps[n]
	local list = if type(s.done) == "string" then { s.done } elseif s.done.reach then {} else s.done
	if s.done.reach then
		if s.done.reach ~= G.who[p].room then
			local r = G.W.plan.rooms[s.done.reach]
			if not reach(p, Layout.center(r.x + r.w // 2, r.z + r.d // 2)) and G.run == run and G.step == n then
				return false, "cannot reach " .. s.done.reach
			end
		end
	end
	for _, id in list do
		if G.run ~= run or G.step ~= n then
			break
		end
		if G.done[id] then
			continue
		elseif G.W.things[id] then
			if not B.use(p, id) and G.run == run and G.step == n then
				return false, "cannot use " .. id
			end
		elseif id == "loop" then
			for _ = 1, 40 do
				if G.done.loop then
					break
				end
				local L = G.loop
				local way = if L.wrong then "back" else "on"
				toDoor(p, G.W.doors[way].door)
				B.press(p, "door:" .. way)
				B.wait(2)
			end
		elseif id == "ending" then
			return true
		else
			local any = false
			for tid, t in G.W.things do
				if t.kind == "suspect" and t.def.set == id and G.wrong[id] == tid then
					any = true
					B.use(p, tid)
					B.wait(4.2)
					B.ask(p, "mark", tid)
				end
			end
			if not any then -- levers, all within their time
				for _ = 1, 3 do
					for tid, t in G.W.things do
						if t.kind == "lever" and t.def.group == id and not G.done[id] then
							B.use(p, tid)
							any = true
						end
					end
				end
			end
			if not any then
				return false, "do not know " .. id
			end
		end
	end
	for _ = 1, 900 do -- scenes, talk
		if G.run ~= run or G.step ~= n then
			return true
		end
		calm(p)
		if G.run == run then
			B.wait(0.1)
		end
	end
	_ = choice
	return false, "step did not end"
end
local fails, oks = 0, 0
function B.ok(cond, text, got)
	if cond then
		oks += 1
	else
		fails += 1
		print("FAIL  " .. text .. (if got ~= nil then "   got: " .. tostring(got) else ""))
	end
end
function B.finish(name, quiet: { string }?)
	for e in E.errors do
		fails += 1
		print("ERROR " .. string.sub(tostring(e), 1, 500))
	end
	for w in E.warnings do
		local fine = false
		for _, q in quiet or {} do
			fine = fine or string.find(w, q, 1, true) ~= nil
		end
		if not fine then
			fails += 1
			print("FAIL  unexpected warning: " .. w)
		end
	end
	print(string.format("%s: %d ok, %d failed", name, oks, fails))
	require("@lune/process").exit(if fails > 0 then 1 else 0)
end
return B
