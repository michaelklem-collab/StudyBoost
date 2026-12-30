--!nonstrict
-- Builds a chapter, follows its steps, and decides what every touched thing does.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Builder = require(Shared.World.Builder)
local Chapters = require(Shared.Story.Chapters)
local Kit = require(Shared.World.Kit)
local Layout = require(Shared.World.Layout)
local Lore = require(Shared.Story.Lore)
local Rules = require(Shared.Rules)
local G = require(script.Parent.Game)
local Inventory = require(script.Parent.InventoryManager)
local Puzzles = require(script.Parent.PuzzleManager)
local Save = require(script.Parent.SaveManager)
local Story = require(script.Parent.StoryManager)
local C = {}
G.docs = {}

local function stepIndex(def, id)
	for i, s in def.steps do
		if s.id == id then
			return i
		end
	end
	error("chapter " .. def.n .. ": no step " .. tostring(id))
end
local function available(t): boolean
	local d = t.def
	if t.kind == "hide" then
		return true
	elseif t.kind == "door" then
		local l = t.door.locked
		return not (l and l.hidden)
	end
	if d.from and stepIndex(G.W.def, d.from) > G.step then
		return false
	end
	if t.kind == "suspect" then
		return not G.done[d.set]
	elseif t.kind == "lever" then
		return not G.done[d.group]
	elseif t.kind == "voice" and G.used[t.id] or t.kind == "zone" then
		return false
	elseif t.kind == "read" or t.kind == "cams" or t.kind == "photo13" or t.kind == "ending" or t.kind == "puzzle" and d.type == "catalog" then
		return true
	end
	return not G.used[t.id]
end
function G.refresh()
	for _, t in G.W.things do
		if t.prompt then
			t.prompt.Enabled = available(t)
			if t.kind == "door" then
				t.prompt.ActionText = if t.door.open then "Close" else "Open"
			end
		end
	end
end
function G.door(id, open)
	local w = G.W.doors[id]
	local d = w.door
	if d.open == open then
		return
	end
	d.open = open
	w.model:SetAttribute("Open", open)
	w.leaf.CanCollide = not open
	for _, q in w.model:GetChildren() do
		if q.Name == "Bit" then
			q.CanCollide = false
		end
	end
	G.refresh()
end

-- steps -----------------------------------------------------------------------------------------
local function goal()
	local s = G.W.def.steps[G.step]
	G.session:SetAttribute("Goal", s and s.text)
	G.session:SetAttribute("Hint", s and s.hint)
	G.session:SetAttribute("StepAt", workspace:GetServerTimeNow())
	G.refresh()
	G.show()
end
local function finished(s): boolean
	local d = s.done
	if type(d) == "string" then
		return G.done[d] == true
	elseif d.reach then
		for _, p in G.players() do
			if G.who[p].room == d.reach and not G.who[p].taken then
				return true
			end
		end
		return false
	end
	for _, id in d do
		if not G.done[id] then
			return false
		end
	end
	return true
end
local function remember() -- where to continue
	for _, p in G.players() do
		Save.change(p, function(d)
			if p == G.host or G.chapter > d.chapter or (G.chapter == d.chapter and G.step > d.step) then
				d.chapter, d.step, d.seed = G.chapter, G.step, G.seed
			end
			d.best = math.max(d.best, G.chapter)
		end)
	end
end
C.remember = remember

local queue, busy = {}, false
local function later(list) -- effects run one after the other, never two lists at once
	local run = G.run
	table.insert(queue, { run, list })
	if busy then
		return
	end
	busy = true
	while #queue > 0 do
		local q = table.remove(queue, 1)
		if q[1] == G.run then
			local ok, err = xpcall(Story.apply, debug.traceback, q[1], q[2], false)
			if not ok then
				warn("effect: " .. tostring(err))
				if G.phase == "cut" and G.run == run then
					G.phase = "play"
					G.hold(false)
				end
			end
		end
	end
	busy = false
end
function C.busy()
	return busy
end

local stepping = false
local function check()
	if stepping or not G.W or G.phase ~= "play" or busy then
		return
	end
	local s = G.W.def.steps[G.step]
	if not s or not finished(s) then
		return
	end
	stepping = true
	local run = G.run
	G.all("stepdone", s.id)
	later(s.fx or {})
	if G.run == run then
		G.step += 1
		local nxt = G.W.def.steps[G.step]
		if nxt then
			G.checkpoint()
			goal()
			remember()
			stepping = false
			if nxt.first then
				later(nxt.first)
			end
			return
		elseif G.chapter < #Chapters then
			stepping = false
			C.start(G.chapter + 1, 1)
			return
		end
	end
	stepping = false
end

-- players ---------------------------------------------------------------------------------------
function G.checkpoint()
	local best
	for _, p in G.players() do -- where the group is, but never in a doorway or a cupboard
		local at = G.at(p)
		if at and not G.who[p].taken then
			best = at
			break
		end
	end
	if best then
		local r = G.W.plan.cells[Layout.key(Layout.cell(best))]
		if r then
			local Nav = require(Shared.World.Nav)
			local x, z = Nav.free(G.W.plan, best)
			if x then
				G.spawn = CFrame.new(Layout.center(x, z) + Vector3.new(0, 3.2, 0))
			end
		end
	end
end
function G.go(room) -- takes everybody there
	local r = G.W.plan.rooms[room]
	local x, z = r.x + r.w // 2, r.z + r.d // 2
	local Nav = require(Shared.World.Nav)
	local fx, fz = Nav.free(G.W.plan, Layout.center(x, z))
	G.spawn = CFrame.new(Layout.center(fx or x, fz or z) + Vector3.new(0, 3.2, 0)) * CFrame.Angles(0, math.rad(180), 0)
	for i, p in G.players() do
		G.place(p, G.spawn * CFrame.new((i - 1) * 1.2 - 1, 0, 0))
	end
end

-- what is wrong in the residential block and in the corridor that repeats -------------------------
local function mutate(t, how, on)
	local m = t.model
	local function part(name)
		return m:FindFirstChild(name, true)
	end
	if how == "thirteenth" then
		part("Thirteenth").Transparency = if on then 0 else 1
	elseif how == "clock" then
		local cf = t.prop.cf
		for _, q in { { "Hour", 1.7, 0.2, if on then 170 else 67 }, { "Minute", 1.69, 0.28, if on then 240 else 78 } } do
			local h = part(q[1])
			if h then
				h.CFrame = cf * CFrame.new(0, 7, q[2]) * CFrame.Angles(0, 0, math.rad(q[4])) * CFrame.new(0, q[3], 0)
			end
		end
	elseif how == "dark" then
		for _, l in m:GetDescendants() do
			if l:IsA("Light") then
				l.Enabled = not on
			end
		end
	elseif how == "gone" then
		for _, q in m:GetDescendants() do
			if q:IsA("BasePart") and q.Name ~= "Handle" then
				q.LocalTransparencyModifier = 0
				q.Transparency = if on then 1 else 0
				for _, g in q:GetChildren() do
					if g:IsA("SurfaceGui") then
						g.Enabled = not on
					end
				end
			end
		end
	elseif how == "flip" or how == "high" then
		if (t.moved == true) ~= on then
			t.moved = on
			local pivot = t.prop.cf * CFrame.new(0, 0, if how == "flip" then 0.9 else 0)
			local turn = if how == "flip" then CFrame.Angles(0, math.rad(180), 0) elseif on then CFrame.new(0, 4.2, 0) else CFrame.new(0, -4.2, 0)
			for _, q in m:GetDescendants() do
				if q:IsA("BasePart") and q.Name ~= "Handle" then
					q.CFrame = pivot * turn * pivot:ToObjectSpace(q.CFrame)
				end
			end
		end
	elseif how == "sign" then
		for _, g in m:GetDescendants() do
			if g:IsA("TextLabel") then
				g.Text = if on then "SITE 09\nFLOOR 10" else "SITE 09\nFLOOR 9"
			end
		end
	end
end
C.mutate = mutate
local LOOP = { { "photo", "thirteenth" }, { "clock", "clock" }, { "chair", "gone" }, { "sign", "sign" }, { "plant", "gone" }, { "phone", "flip" }, { "vent", "high" }, { "board", "gone" } }
local function loopThing(name)
	for _, o in G.W.rooms.loop.props do
		if o.name == name then
			o.prop2 = o.prop2 or { model = o.model, prop = o }
			return o.prop2
		end
	end
	error("no " .. name)
end
local function loopNext(first)
	local L = G.loop
	for _, q in LOOP do
		mutate(loopThing(q[1]), q[2], false)
	end
	L.wrong = nil
	if not first and (L.same >= 2 or math.random() < 0.62) then
		local open = {}
		for i in LOOP do
			if not L.seen[i] then
				table.insert(open, i)
			end
		end
		if #open == 0 then
			L.seen = {}
			open = { 1, 2, 3, 4, 5, 6, 7, 8 }
		end
		local i = open[math.random(1, #open)]
		L.seen[i], L.wrong, L.same = true, i, 0
		mutate(loopThing(LOOP[i][1]), LOOP[i][2], true)
	elseif not first then
		L.same += 1
	end
	G.session:SetAttribute("Loop", L.right)
end
local function loopDoor(way, player)
	local L = G.loop
	if L.busy then
		return
	end
	L.busy = true
	local run = G.run
	local right = (L.wrong ~= nil) == (way == "back")
	L.right = if right then L.right + 1 else 0
	G.all("loop", right, L.right)
	task.wait(1.1)
	if G.run ~= run then
		return
	end
	if L.right >= Rules.LOOP then
		G.done.loop = true
		G.W.doors.on.door.locked = false
		G.W.doors.back.door.locked = { text = "There is no way back. There never was." }
		loopNext(true)
		G.session:SetAttribute("Loop", nil)
		G.door("on", true)
	else
		loopNext(L.right == 0)
	end
	for i, p in G.players() do
		G.place(p, G.W.spawn * CFrame.new((i - 1) * 1.2, 0, 0))
	end
	_ = player
	task.wait(0.4)
	L.busy = false
	G.refresh()
end

-- touching things ---------------------------------------------------------------------------------
local function use(t, player)
	local d = t.def
	G.used[t.id], G.done[t.id] = true, true
	if G.ringing == t.id then
		G.ringing = nil
		G.session:SetAttribute("Ringing", nil)
	end
	G.refresh()
	if d and d.fx then
		task.spawn(later, d.fx)
	end
	_ = player
end
function G.solve(t)
	G.all("solved", t.id)
	use(t)
end
local function vanish(t)
	t.model:Destroy()
	t.prompt = nil
end
local function sum(kind): number -- documents of a kind the group has together
	local have = {}
	for _, p in G.players() do
		for id in (Save.data(p) or {}).docs or {} do
			have[id] = true
		end
	end
	return Lore.count(have, kind)
end
C.sum = sum
local function finale(id)
	if G.finale then
		return
	end
	G.finale = id
	local run = G.run
	G.calm()
	for _, p in G.players() do
		Save.change(p, function(d)
			d.endings[id] = true
			d.chapter, d.step, d.best = 12, 1, 12
		end)
	end
	Story.cut(run, id)
	if G.run == run then
		G.all("credits", id)
		G.toMenu()
	end
end
C.finale = finale

local KIND = {}
KIND.door = function(t, player)
	local d = t.door
	local l = d.locked
	if l then
		if l.loop then
			loopDoor(l.loop, player)
		elseif l.answer ~= nil then
			if l.answer then
				d.locked = false
				G.all("answer", true)
				G.door(d.id, true)
			else
				G.all("answer", false)
				Story.lit("q" .. l.stage, 0)
				G.scare("wrong")
				local run = G.run
				task.delay(6, function()
					if G.run == run then
						Story.lit("q" .. l.stage, 2)
					end
				end)
			end
		elseif l.code then
			G.tell(player, "keypad", d.id, l.text)
		elseif l.needs and Inventory.has(l.needs) or l.docs and sum(l.docs) >= l.need then
			d.locked = false
			G.all("sound", "lock", d.pos)
			G.door(d.id, true)
		else
			G.tell(player, "toast", l.text .. (if l.docs then string.format(" (%d of %d)", sum(l.docs), l.need) else ""))
			G.tell(player, "sound", "locked", d.pos + Vector3.new(0, 4, 0))
		end
		return
	end
	G.door(d.id, not d.open)
end
KIND.hide = function(t, player)
	local s = G.who[player]
	G.hide(player, if s.hidden then nil else t.id)
end
KIND.doc = function(t, player)
	Story.doc(t.id)
	G.used[t.id], G.done[t.id] = true, true
	G.tell(player, "doc", t.id)
	for _, p in G.players() do
		if p ~= player then
			G.tell(p, "toast", "Found: " .. Lore.DOC[t.id].title)
		end
	end
	vanish(t)
end
KIND.item = function(t, player)
	Inventory.give(t.def.item)
	G.all("toast", "You have: " .. (if t.def.item == "reel" then t.def.what else Inventory.NAMES[t.def.item]))
	G.tell(player, "sound", "pick")
	vanish(t)
	use(t, player)
end
KIND.battery = function(t, player)
	if Inventory.battery(player) then
		G.used[t.id] = true
		G.tell(player, "sound", "pick")
		G.tell(player, "toast", "Battery")
		vanish(t)
	end
end
KIND.read = function(t, player)
	G.done[t.id] = true
	G.tell(player, "note", t.def.title, t.def.text)
	if t.def.side then
		Story.side(t.def.side)
	end
end
KIND.use = function(t, player)
	local d = t.def
	if d.needs then
		if not Inventory.has(d.needs) then
			G.tell(player, "toast", "You need: " .. Inventory.NAMES[d.needs])
			return
		end
		if d.eat then
			Inventory.take(d.needs)
		end
	end
	use(t, player)
end
KIND.puzzle = function(t, player)
	local n = t.def.needs
	if n and not Inventory.has(n) then
		G.tell(player, "toast", "You need: " .. Inventory.NAMES[n])
		return
	end
	G.who[player].panel = t.id
	G.tell(player, "puzzle", Puzzles.view(t))
end
KIND.lever = function(t)
	local d = t.def
	local now = os.clock()
	G.levers[t.id] = now
	G.all("lever", t.model, d.secs)
	local on = 0
	for id, q in G.W.things do
		if q.kind == "lever" and q.def.group == d.group and G.levers[id] and now - G.levers[id] <= d.secs then
			on += 1
		end
	end
	G.all("sound", "lever", t.prompt.Parent.Position)
	if on >= d.need then
		G.done[d.group] = true
		G.refresh()
		G.all("toast", "It holds.")
		G.all("sound", "power", t.prompt.Parent.Position)
		for _, q in G.W.things do
			if q.kind == "lever" and q.def.group == d.group and q.def.ending then
				task.spawn(finale, q.def.ending)
			end
		end
	else
		G.all("toast", string.format("%d of %d. It will slip back in %d seconds.", on, d.need, d.secs))
	end
end
KIND.suspect = function(t, player)
	local wrong = G.wrong[t.def.set] == t.id
	G.tell(player, "suspect", t.id, t.def.what, if wrong then t.def.wrong else t.def.right)
	G.who[player].panel = t.id
end
KIND.photo13 = function(t, player)
	G.count13 = (G.count13 or 0) + 1
	if G.count13 == 1 then
		G.tell(player, "note", "The staff of floor 2, October 1994", "Twelve people in two rows. You count them once more to be sure.\n\nTwelve.\n\nOn the back: \"Employee count confirmed: 12.\"")
		local run = G.run
		task.delay(5, function()
			if G.run == run then
				mutate(t, "thirteenth", true)
			end
		end)
	else
		G.tell(player, "note", "The staff of floor 2, October 1994", "Thirteen.\n\nThe one on the right is taller than the frame allows. You know the way it stands.\n\nOn the back: \"Employee count confirmed: 12.\"")
		Story.side("photo13")
	end
end
KIND.cams = function(t, player)
	local feeds = {}
	for _, f in t.def.feeds do
		local r = G.W.rooms[f[2]]
		table.insert(feeds, { f[1], f[2], r.cf.Position, r.high, Vector3.new(G.W.plan.rooms[f[2]].w * 4, 0, G.W.plan.rooms[f[2]].d * 4) })
	end
	G.tell(player, "cams", feeds)
end
KIND.voice = function(t, player)
	G.who[player].panel = t.id
	G.tell(player, "voice", t.id, G.W.doors.closet.door.pos)
end
KIND.ending = function(t, player)
	local d = t.def
	for kind, n in d.lore or {} do
		if sum(kind) < n then
			G.tell(player, "note", "It looks at you", string.format("%s\n\nAudio tapes %d/6   Security recordings %d/8   Photographs %d/3", d.refuse, sum("T"), sum("S"), sum("P")))
			return
		end
	end
	G.used[t.id] = true
	finale(d.ending)
end

local function near(player, t, extra): boolean
	local at = G.at(player)
	return at ~= nil and t.prompt ~= nil and (t.prompt.Parent.Position - at).Magnitude <= Rules.REACH + (extra or 0)
end
function C.touch(player, id)
	local s, t = G.who[player], G.W and G.W.things[id]
	if G.phase ~= "play" or not s or s.phase ~= "play" or s.taken or not t or not KIND[t.kind] or not available(t) then
		return
	end
	if s.hidden and s.hidden ~= id or not near(player, t) then
		return
	end
	if os.clock() - (s.touched or 0) < 0.25 then
		return
	end
	s.touched = os.clock()
	KIND[t.kind](t, player)
end
-- answers from panels
function C.code(player, id, digits): boolean
	local w = G.W and G.W.doors[id]
	local l = w and w.door.locked
	local s = G.who[player]
	if not l or not l.code or not near(player, G.W.things["door:" .. id], 4) or os.clock() - (s.coded or 0) < 0.7 then
		return false
	end
	s.coded = os.clock()
	if digits ~= l.code then
		return false
	end
	w.door.locked = false
	G.all("sound", "lock", w.door.pos)
	G.door(id, true)
	return true
end
function C.puzzle(player, id, a, b)
	local t = G.W and G.W.things[id]
	if not t or t.kind ~= "puzzle" or not available(t) or not near(player, t, 6) or G.phase ~= "play" then
		return false
	end
	if t.def.needs and not Inventory.has(t.def.needs) then
		return false
	end
	return Puzzles.try(t, a, b)
end
function C.mark(player, id): boolean
	local t = G.W and G.W.things[id]
	local s = G.who[player]
	if not t or t.kind ~= "suspect" or not available(t) or not near(player, t, 6) or os.clock() - (s.marked or 0) < 4 then
		return false
	end
	s.marked = os.clock()
	if G.wrong[t.def.set] == id then
		mutate(t, t.def.mut, false)
		G.done[t.def.set] = true
		G.refresh()
		G.all("toast", "Corrected. It thanks you.")
		G.all("sound", "whisper", t.prompt.Parent.Position)
		return true
	end
	G.all("sound", "tapestop")
	Story.lit(t.def.room, 2)
	G.scare("wrong")
	return false
end
function C.voice(player, id, open)
	local t = G.W and G.W.things[id]
	if not t or t.kind ~= "voice" or not available(t) or not near(player, t, 6) then
		return
	end
	G.used[id] = true
	G.refresh()
	Story.side("voice")
	local run = G.run
	task.delay(if open then 1 else 9, function()
		if G.run == run then
			G.W.doors.closet.door.locked = false
			G.door("closet", true)
			G.scare(if open then "bang" else "whisper")
		end
	end)
end

-- a chapter begins ----------------------------------------------------------------------------------
function C.clear()
	G.run += 1
	stepping, queue = false, {}
	if G.W then
		G.W.model:Destroy()
		G.W = nil
	end
	G.done, G.used, G.items, G.side, G.levers, G.wrong, G.finale, G.count13, G.loop, G.ringing = {}, {}, {}, {}, {}, {}, nil, nil, nil, nil
	for _, a in { "Ringing", "Cut", "Loop", "Goal", "Hint" } do
		G.session:SetAttribute(a, nil)
	end
	Puzzles.reset()
end
function C.start(n: number, step: number?, seed: number?)
	C.clear()
	local run = G.run
	local def = Chapters[n]
	G.chapter, G.step, G.phase = n, 1, "play"
	G.seed = seed or G.seed or math.random(1, 900)
	local W = Builder.build(def, workspace, G.seed * 13 + n)
	G.W = W
	G.spawn = W.spawn
	-- things from earlier chapters that are still in the pocket
	for i = 1, n - 1 do
		for _, id in ({ [1] = { "card", "cassette", "torch", "carkeys" }, [9] = { "tape000" } })[i] or {} do
			Inventory.give(id)
		end
	end
	-- one mistake in every home
	local sets = {}
	for id, t in W.things do
		if t.kind == "suspect" then
			sets[t.def.set] = sets[t.def.set] or {}
			table.insert(sets[t.def.set], id)
		end
	end
	for set, ids in sets do
		table.sort(ids)
		local dice = Kit.dice(G.seed + #set * 7 + string.byte(set, -1))
		G.wrong[set] = ids[dice(1, #ids)]
		mutate(W.things[G.wrong[set]], W.things[G.wrong[set]].def.mut, true)
	end
	if W.rooms.loop then
		G.loop = { right = 0, same = 0, seen = {} }
	end
	-- continue: whatever the finished steps have changed is changed again, without the scenes
	local to = math.clamp(step or 1, 1, #def.steps)
	local place = nil
	for i = 1, to - 1 do
		local s = def.steps[i]
		local list = if type(s.done) == "string" then { s.done } elseif s.done.reach then {} else s.done
		place = if s.done.reach then s.done.reach else place
		for _, id in list do
			G.done[id] = true
			local t = W.things[id]
			for _, q in (if t then { t } else {}) :: { any } do
				G.used[q.id] = true
				if q.def.item then
					Inventory.give(q.def.item)
				end
				Story.apply(run, q.def.fx, true)
				if q.def.eat then
					Inventory.take(q.def.needs)
				end
				place = q.def.room or place
				for _, e in q.def.fx or {} do
					if e[1] == "go" then
						place = e[2]
					end
				end
				if q.item then
					vanish(q)
				end
			end
			for _, q in W.things do -- levers of this group, clues of this home
				if q.kind == "lever" and q.def.group == id then
					place = q.def.room
				elseif q.kind == "suspect" and q.def.set == id then
					mutate(q, q.def.mut, false)
				elseif t and q.kind == "item" and t.def.needs == q.def.item and not G.used[q.id] and q.def.item ~= "reel" then
					G.used[q.id] = true
					vanish(q)
				end
			end
		end
		if s.done == "loop" then
			W.doors.on.door.locked, W.doors.back.door.locked = false, { text = "There is no way back. There never was." }
		end
		for _, d in W.doors do -- a code that was already entered
			if s.done.reach and d.door.locked and d.door.locked.code and (d.door.a == s.done.reach or d.door.b == s.done.reach) then
				d.door.locked = false
			end
		end
		Story.apply(run, s.fx, true)
	end
	if place and to > 1 then
		G.go(place)
	end
	G.step = to
	for p, s in G.who do
		if s.phase == "play" then
			G.enter(p)
		end
	end
	G.all("title", n, def.title, def.place, to > 1)
	goal()
	remember()
	G.fresh()
	if def.steps[to].first then
		task.delay(if to > 1 then 2 else 5, function()
			if G.run == run then
				later(def.steps[to].first)
			end
		end)
	end
end

function C.tick() -- a few times a second
	if G.phase ~= "play" or not G.W then
		return
	end
	for _, p in G.players() do
		local at = G.at(p)
		if at then
			local s = G.who[p]
			local r = G.W.plan.cells[Layout.key(Layout.cell(at))]
			if r then
				s.room, s.last = r, at
				s.seen = s.seen or {}
				s.seen[G.chapter .. r] = os.clock()
			end
		end
	end
	for _, t in G.W.things do
		if t.kind == "zone" and stepIndex(G.W.def, t.def.from) <= G.step and not G.finale then
			for _, p in G.players() do
				if G.who[p].room == t.def.room then
					task.spawn(finale, t.def.ending)
					break
				end
			end
		end
	end
	if not stepping then
		task.spawn(check)
	end
end
_ = Players
return C
