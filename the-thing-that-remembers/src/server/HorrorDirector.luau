--!nonstrict
-- Watches how the group plays and decides what happens next, and mostly that nothing happens.
-- Looks back a lot: things happen in front. Hides a lot: somebody stops outside the hiding place.
-- Stays long: the room changes a little. Runs a lot: steps follow.
local Shared = game:GetService("ReplicatedStorage").Shared
local Layout = require(Shared.World.Layout)
local Nav = require(Shared.World.Nav)
local Monster = require(script.Parent.MonsterAI)
local G = require(script.Parent.Game)
local Story = require(script.Parent.StoryManager)
local D: any = { habit = {}, log = {} }
G.director = D
local UP = Vector3.new(0, 5, 0)

function D.reset()
	D.t, D.next, D.lastSight, D.said = 0, 25, 0, 0
	D.announced = false
end
D.reset()
local function habit(p)
	local h = D.habit[p]
	if not h then
		h = { back = 0, hide = 0, stay = 0, run = 0, yaw = nil, away = 0 }
		D.habit[p] = h
	end
	return h
end
D.of = habit
function D.watch(dt) -- learns
	for p in D.habit do
		if not G.who[p] then
			D.habit[p] = nil
		end
	end
	for _, p in G.players() do
		local s, h, at = G.who[p], habit(p), G.at(p)
		if at and not s.hidden then
			-- a look over the shoulder: turned more than 120 degrees away from where one was going, for a moment
			local move = h.at and (at - h.at) * Vector3.new(1, 0, 1)
			if move and move.Magnitude > 0.4 then
				h.dir = move.Unit
			end
			h.at = at
			local behind = h.dir and s.look:Dot(h.dir) < -0.5
			if behind and not h.turned then
				h.back += 1
			end
			h.turned = behind
			h.run = h.run * (1 - dt / 90) + (if s.run then dt / 9 else 0)
			if h.room == s.room then
				h.stay += dt
			else
				h.room, h.stay = s.room, 0
			end
		end
		h.back *= 1 - dt / 240
		h.hide = s.hides or 0
	end
end

-- what can happen ---------------------------------------------------------------------------------
local E = {}
local function sound(p, name, at)
	G.tell(p, "sound", name, at)
end
E.steps = function(p) -- behind the one who runs, or far away
	local s = G.who[p]
	if habit(p).run > 0.5 then
		G.tell(p, "follow")
	else
		sound(p, "steps", G.at(p) - s.look * 30 + UP)
	end
	return true
end
E.vent = function(p)
	local r = G.W.rooms[G.who[p].room]
	for _, o in r and r.props or {} do
		if o.name == "vent" or o.name == "pipes" then
			G.tell(p, "pipevoice", o.cf.Position + Vector3.new(0, 3, 0))
			return true
		end
	end
	return false
end
E.lights = function(p) -- one lamp after the other goes out, and comes back
	local name = G.who[p].room
	local r = G.W.rooms[name]
	if not r or r.model:GetAttribute("Lit") ~= 1 then
		return false
	end
	local run = G.run
	r.model:SetAttribute("Lit", 2)
	task.delay(7, function()
		if G.run == run and r.model:GetAttribute("Lit") == 2 then
			r.model:SetAttribute("Lit", 1)
		end
	end)
	return true
end
E.door = function(p) -- a door opens when nobody looks at it
	for id, w in G.W.doors do
		local d = w.door
		if w.leaf and not d.open and not d.locked and d.kind == "door" then
			local far = (d.pos - G.at(p)).Magnitude
			if far > 10 and far < 60 and not Monster.watched(d.pos) then
				G.door(id, true)
				sound(p, "creak", d.pos + UP)
				return true
			end
		end
	end
	return false
end
E.moved = function(p) -- a chair stands somewhere else now
	local me = G.at(p) :: Vector3
	for name, r in G.W.rooms do
		if G.who[p].seen and G.who[p].seen[G.chapter .. name] and name ~= G.who[p].room then
			for _, o in r.props do
				if o.name == "chair" and not o.turned and not Monster.watched(o.cf.Position) and Monster.state == "Dormant" then
					o.turned = true
					Monster.set("Reconstructing")
					local at = CFrame.lookAt(o.cf.Position, Vector3.new(me.X, o.cf.Y, me.Z))
					for _, q in o.model:GetDescendants() do
						if q:IsA("BasePart") then
							q.CFrame = at * o.cf:ToObjectSpace(q.CFrame)
						end
					end
					sound(p, "chair", o.cf.Position)
					return true
				end
			end
		end
	end
	return false
end
E.screen = function(p)
	local r = G.W.rooms[G.who[p].room]
	for _, o in r and r.props or {} do
		if o.name == "monitors" or o.name == "tv" or o.name == "console" then
			G.tell(p, "screen", o.model, ({ "YOU HAVE BEEN HERE BEFORE.", "WHO ARE YOU?", "02:13", "IT IS WARM IN HERE.", "STAY." })[math.random(1, 5)])
			return true
		end
	end
	return false
end
E.shadow = function(p)
	G.tell(p, "shadow")
	return true
end
E.knock = function(p)
	local at = Monster.spot(p, 14, 50, "hidden")
	if at then
		sound(p, "knock", at + UP)
	end
	return at ~= nil
end
E.radio = function(p)
	local at = Monster.spot(p, 14, 60, "hidden")
	if at then
		sound(p, "static", at + UP)
	end
	return at ~= nil
end
E.silence = function(p)
	G.tell(p, "hush", 9)
	return true
end
E.announce = function()
	if D.announced or G.chapter < 3 or G.chapter == 7 or G.chapter == 8 or G.chapter > 10 then
		return false
	end
	D.announced = true
	G.all("say", if G.chapter % 2 == 1 then { { "PA", "Attention all employees. Please return to your assigned workstations." } } else { { "PA", "Employees who are currently deceased are requested to remain in their assigned rooms." } })
	return true
end
E.mimic = function(p)
	return math.random() < Monster.mood().mimic * 2 and Monster.mimic(p)
end
D.EVENTS = E
local WEIGHT = { steps = 3, vent = 2, lights = 2, door = 2, moved = 2, screen = 2, shadow = 1.5, knock = 2, radio = 1, silence = 2, announce = 1, mimic = 2 }

function D.sight(p): boolean
	local m = Monster.mood()
	if (Monster.sights or 0) >= m.sights or D.t - D.lastSight < m.gap or D.t < 40 then
		return false
	end
	local h = habit(p)
	-- whoever keeps looking back is met in front; everybody else sometimes when they turn round
	local want = if h.back > 3 or math.random() < 0.6 then "front" else "behind"
	if Monster.appear(p, want, 24, 80) then
		D.lastSight = D.t
		return true
	end
	return false
end
function D.tick(dt)
	if G.phase ~= "play" or not G.W or G.paused then
		return
	end
	D.watch(dt)
	D.t += dt
	local list = G.players()
	if #list == 0 or Monster.state ~= "Dormant" or G.W.def.fear == 0 and D.t < 70 then
		return
	end
	local p = list[math.random(1, #list)]
	local s = G.who[p]
	if not G.at(p) or s.taken then
		return
	end
	-- somebody who hides often and for no reason gets a visitor outside
	if s.hidden then
		if (s.hides or 0) >= 4 and os.clock() - s.hidAt > 6 and s.visited ~= s.hidAt then
			s.visited = s.hidAt
			G.tell(p, "visitor")
			table.insert(D.log, "visitor")
		end
		return
	end
	-- noise between the shelves brings it here
	if G.W.def.stalk and s.run and habit(p).run > 0.45 and G.chapter == 9 and (s.room == "A" or s.room == "B") and Monster.canHunt() then
		if Monster.search(p) then
			table.insert(D.log, "search")
			return
		end
	end
	if D.t < D.next then
		return
	end
	local fear = G.W.def.fear
	D.next = D.t + math.random(26, 60) * (1.5 - fear * 0.14)
	if fear > 0 and D.sight(p) then
		table.insert(D.log, "sight")
		return
	end
	if fear >= 3 and G.chapter ~= 8 and G.chapter ~= 11 and Monster.canHunt() and D.t > 100 and math.random() < 0.4 and Monster.search(p) then
		table.insert(D.log, "search")
		return
	end
	-- people who stay long find changed rooms
	local names, sum = {}, 0
	for name, w in WEIGHT do
		if name ~= D.last and (fear > 0 or name == "shadow" or name == "knock" or name == "silence" or name == "lights") then
			if (name == "moved" or name == "door") and habit(p).stay > 60 then
				w *= 2.5
			elseif name == "steps" and habit(p).run > 0.5 then
				w *= 3
			end
			table.insert(names, { name, w })
			sum += w
		end
	end
	table.sort(names, function(a, b)
		return a[1] < b[1]
	end)
	for _ = 1, 4 do
		local r = math.random() * sum
		for _, q in names do
			r -= q[2]
			if r <= 0 then
				if E[q[1]](p) then
					D.last = q[1]
					table.insert(D.log, q[1])
					return
				end
				break
			end
		end
	end
end

-- the moments the chapter plans ask for
function G.scare(name)
	local p = G.host or G.players()[1]
	if not p or not G.at(p) then
		return
	end
	local s = G.who[p]
	if name == "glassman" then
		for _, w in G.W.doors do
			if w.door.kind == "window" then
				local d = w.door
				local n = if d.side == 0 then Vector3.new(1, 0, 0) else Vector3.new(0, 0, 1)
				local side = if (G.at(p) - d.pos):Dot(n) > 0 then -1 else 1
				local x, z = Nav.free(G.W.plan, d.pos + n * side * 9)
				if x then
					Monster.stand(Layout.center(x, z), p)
				end
				return
			end
		end
	elseif name == "treeman" then
		Monster.appear(p, if math.random() < 0.5 then "front" else "edge", 34, 70)
	elseif name == "windowman" then
		G.all("sound", "knock", Story.pos("front") or G.at(p))
		G.all("say", { { "SELF", "Open the door. It's cold out here." } })
	elseif name == "knock" then
		G.all("sound", "knock", G.at(p) + s.look * 16 + UP)
	elseif name == "knockbehind" then
		G.all("sound", "knock", G.at(p) - s.look * 7 + Vector3.new(0, 2, 0))
	elseif name == "plates" then
		G.all("sound", "plates", Story.pos("apt4"))
	elseif name == "radio" then
		G.all("sound", "static", Story.pos("tuner"))
	elseif name == "chair" then
		G.all("sound", "chair", Story.pos("table"))
	elseif name == "scrawl" then
		G.all("say", { { "CHILD", "You always leave." } })
	elseif name == "whisper" then
		G.all("sound", "whisper", G.at(p) - s.look * 5)
	elseif name == "wrong" then
		G.all("wrong")
	else
		G.all("sound", "bang", G.at(p) - s.look * 40 + UP)
		G.all("shake", 0.25)
	end
end
return D
