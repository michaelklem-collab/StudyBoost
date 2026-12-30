--!nonstrict
-- Runs the effects written in the chapter plans, one after the other: speak, unlock, cut, frighten.
local Shared = game:GetService("ReplicatedStorage").Shared
local Cuts = require(Shared.Story.Cuts)
local Lore = require(Shared.Story.Lore)
local Speech = require(Shared.Story.Speech)
local G = require(script.Parent.Game)
local Inventory = require(script.Parent.InventoryManager)
local Save = require(script.Parent.SaveManager)
local S = {}

function S.side(id)
	if not G.side[id] then
		G.side[id] = true
		G.show()
		for _, p in G.players() do
			Save.change(p, function(d)
				d.side[G.chapter .. "_" .. id] = true
			end)
		end
		G.all("toast", "Side task done")
	end
end
function S.doc(id) -- everybody in the group gets it
	for _, p in G.players() do
		local d = Save.data(p)
		if d and not d.docs[id] then
			Save.change(p, function(q)
				q.docs[id] = true
			end)
		end
	end
	G.docs[id] = true
	_ = Lore
end
function S.lit(room, v)
	for name, r in G.W.rooms do
		if (room == "*" or name == room) and not (room == "*" and G.W.plan.rooms[name].style == "home") then
			r.model:SetAttribute("Lit", v)
		end
	end
end
function S.pos(where) -- of a room, a thing or a door
	local W = G.W
	if W.rooms[where] then
		return W.rooms[where].cf.Position + Vector3.new(0, 5, 0)
	end
	local t = W.things[where] or W.things["door:" .. where]
	return t and t.prompt and t.prompt.Parent.Position
end

-- silent: the player continues here; only what lasts is done, nothing is shown again
local E = {}
E.talk = function(run, silent, lines, block)
	if not silent then
		G.all("say", lines)
		S.waitFor(run, if block then Speech.length(lines) else math.min(Speech.length(lines), 6))
	end
end
E.give = function(_, silent, id)
	Inventory.give(id)
	if not silent then
		G.all("toast", "You have: " .. Inventory.NAMES[id])
	end
end
E.doc = function(_, silent, id)
	S.doc(id)
	if not silent then
		G.all("doc", id)
	end
end
E.note = function(_, silent, title, text)
	if not silent then
		G.all("note", title, text)
	end
end
E.wait = function(run, silent, secs)
	if not silent then
		S.waitFor(run, secs)
	end
end
E.sound = function(_, silent, name, where)
	if not silent then
		G.all("sound", name, S.pos(where))
	end
end
E.hush = function(_, silent, secs)
	if not silent then
		G.all("hush", secs)
	end
end
E.side = function(_, silent, id)
	if not silent then
		S.side(id)
	end
end
E.unlock = function(_, _, id)
	G.W.doors[id].door.locked = false
	G.refresh()
end
E.lock = function(_, _, id)
	G.W.doors[id].door.locked = { text = "It is held shut from this side." }
end
E.open = function(_, _, id)
	G.door(id, true)
end
E.close = function(_, _, id)
	G.door(id, false)
end
E.lit = function(_, _, room, v)
	S.lit(room, v)
end
E.wave = function(run, silent) -- lights come on one after the other
	if not silent then
		G.all("sound", "lamps")
		S.waitFor(run, 0.5)
	end
end
E.ring = function(_, silent, id)
	if not silent then
		G.ringing = id
		G.session:SetAttribute("Ringing", S.pos(id))
	end
end
E.scare = function(_, silent, name)
	if not silent then
		G.scare(name)
	end
end
E.go = function(_, _, room)
	G.go(room)
end
E.gather = function(_, silent, room) -- nobody is left behind a door that closes for good
	if not silent then
		local Nav, Layout = require(Shared.World.Nav), require(Shared.World.Layout)
		local r = G.W.plan.rooms[room]
		local x, z = Nav.free(G.W.plan, G.W.rooms[room].cf.Position)
		for _, p in G.players() do
			if G.who[p].room ~= r.name and not G.who[p].taken then
				G.hide(p, nil)
				G.place(p, CFrame.new(Layout.center(x, z) + Vector3.new(0, 3.2, 0)))
				G.tell(p, "toast", "The others pulled you through.")
			end
		end
		G.spawn = CFrame.new(Layout.center(x, z) + Vector3.new(0, 3.2, 0))
	end
end
E.checkpoint = function(_, _)
	G.checkpoint()
end
E.goal = function(_, _, text, hint)
	G.session:SetAttribute("Goal", text)
	G.session:SetAttribute("Hint", hint)
end
E.hunt = function(_, silent, room, secs)
	if not silent then
		G.hunt(room, secs)
	end
end
E.calm = function(_, silent)
	if not silent then
		G.calm()
	end
end
E.cut = function(run, silent, id)
	if not silent then
		S.cut(run, id)
	end
end

function S.waitFor(run, secs)
	local t0 = os.clock()
	while G.run == run and os.clock() - t0 < secs do
		task.wait(0.1)
	end
end
-- a film scene for everybody at once. The world stands still meanwhile.
function S.cut(run, id)
	local secs = Cuts.length(id)
	G.phase, G.skips = "cut", {}
	G.session:SetAttribute("CutAt", workspace:GetServerTimeNow())
	G.session:SetAttribute("Cut", id)
	G.show()
	for _, p in G.players() do
		G.hide(p, nil)
	end
	G.hold(true)
	local t0 = os.clock()
	while G.run == run and os.clock() - t0 < secs + 0.6 do
		local all, n = true, 0
		for _, p in G.players() do
			n += 1
			all = all and G.skips[p] == true
		end
		if all and n > 0 then
			break
		end
		task.wait(0.1)
	end
	G.session:SetAttribute("Cut", nil)
	if G.run == run then
		G.phase = "play"
		G.show()
		G.hold(false)
	end
end
function S.apply(run, list, silent)
	for _, e in list or {} do
		if G.run ~= run then
			return
		end
		local f = assert(E[e[1]], "no effect " .. tostring(e[1]))
		f(run, silent, table.unpack(e, 2))
	end
end
return S
