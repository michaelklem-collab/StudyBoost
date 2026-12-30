--!nonstrict
-- The Remnant. It exists only here, as a place and a mood; the clients draw it. Eight states:
-- Dormant, Observing, Mimicking, Investigating, Stalking, Hunting, Reconstructing, Retreating.
-- Three promises: it never moves while somebody looks at it (except when it hunts), it always warns
-- before it hunts, and its hunts always end.
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.MonsterConfig)
local Layout = require(Shared.World.Layout)
local Nav = require(Shared.World.Nav)
local G = require(script.Parent.Game)
local Save = require(script.Parent.SaveManager)
local R: any = { state = "Dormant", pos = nil, yaw = 0, t = 0, log = {} }
local UP = Vector3.new(0, 1, 0)
local flat = Vector3.new(1, 0, 1)

function R.mood()
	return Config.MOOD[G.W and G.W.def.fear or 0]
end
local function set(state)
	if R.state ~= state then
		R.state, R.t = state, 0
		table.insert(R.log, state)
		if #R.log > 200 then
			table.remove(R.log, 1)
		end
		G.session:SetAttribute("Hunt", state == "Hunting" or nil)
	end
end
R.set = set
local function send()
	local cf = if R.pos then CFrame.new(R.pos) * CFrame.Angles(0, R.yaw, 0) else nil
	for _, p in G.players() do
		if not R.only or R.only == p then
			G.remotes.Shape:FireClient(p, cf, R.state, R.mood().stage)
		end
	end
end
local function face(p: Vector3)
	local d = (p - R.pos) * flat
	if d.Magnitude > 0.1 then
		R.yaw = math.atan2(-d.X, -d.Z)
	end
end
-- does this player see that point? Angles as on a screen of 70 degrees
local function sees(p, at: Vector3, cone: number?): boolean
	local s, me = G.who[p], G.at(p)
	if not me or s.taken then
		return false
	end
	local d = (at - me) * flat
	if d.Magnitude > 110 then
		return false
	end
	return (d.Magnitude < 1 or d.Unit:Dot(s.look) > (cone or 0.6)) and Nav.sees(G.W.plan, me, at)
end
R.sees = sees
function R.watched(at): (boolean, number, any) -- by anybody? how far is the nearest player, and who is it
	local near, who, any = 1e9, nil, false
	for _, p in G.players() do
		local me = G.at(p)
		if me and not G.who[p].taken then
			local d = ((me - at) * flat).Magnitude
			if d < near then
				near, who = d, p
			end
			any = any or sees(p, at)
		end
	end
	return any, near, who
end
function G.watched(p): boolean -- does IT see the player?
	return R.pos ~= nil and G.at(p) ~= nil and (R.state == "Hunting" or R.state == "Investigating") and (G.at(p) - R.pos).Magnitude < 40 and Nav.sees(G.W.plan, R.pos, G.at(p))
end
function R.gone(sound)
	if R.pos and sound then
		G.all("sound", "gone", R.pos + UP * 5)
	end
	R.pos, R.only, R.hunt, R.path = nil, nil, nil, nil
	set("Dormant")
	send()
end
-- a cell for it to stand in: dist studs from the player, in front of or behind them
function R.spot(p, near: number, far: number, want: string): Vector3?
	local me, s = G.at(p), G.who[p]
	if not me then
		return nil
	end
	local plan = G.W.plan
	local x0, z0 = Nav.free(plan, me)
	if not x0 then
		return nil
	end
	local dist, _, list = Nav.flood(plan, x0, z0, 40)
	local good = {}
	for _, c in list do
		local at = Layout.center(c[1], c[2])
		local d = ((at - me) * flat).Magnitude
		if d >= near and d <= far then
			local line = Nav.sees(plan, me, at)
			local dot = ((at - me) * flat).Unit:Dot(s.look)
			local ok = if want == "front" then line and dot > 0.7 elseif want == "behind" then line and dot < -0.2 elseif want == "edge" then line and dot > 0.62 and dot < 0.8 else not line and dist[Layout.key(c[1], c[2])] * 4 < far * 2.5
			if ok then
				local seen = false
				if want ~= "front" and want ~= "edge" then
					seen = R.watched(at)
				end
				if not seen then
					table.insert(good, at)
				end
			end
		end
	end
	return if #good > 0 then good[math.random(1, #good)] else nil
end
-- stands somewhere and looks at the player. True if a place was found
function R.appear(p, want: string, near: number?, far: number?): boolean
	if R.state ~= "Dormant" or not G.at(p) then
		return false
	end
	local at = R.spot(p, near or 22, far or 60, want)
	if not at then
		return false
	end
	R.pos, R.seenFor, R.lonely = at, 0, 0
	face(G.at(p))
	set("Observing")
	send()
	G.all("near")
	return true
end
function R.stand(at: Vector3, p) -- at a fixed place, such as behind a window
	if R.state ~= "Dormant" then
		return
	end
	R.pos, R.seenFor, R.lonely = at, 0, 0
	if p and G.at(p) then
		face(G.at(p))
	end
	set("Observing")
	send()
end

-- walking --------------------------------------------------------------------------------------------
local function walk(to: Vector3, speed: number, dt: number): boolean -- true when it is there
	R.replan = (R.replan or 0) - dt
	if not R.path or R.replan <= 0 then
		R.replan = 0.5
		R.path = Nav.path(G.W.plan, R.pos, to)
		R.leg = 1
		if R.path and #R.path > 1 and ((R.path[1] - R.pos) * flat).Magnitude < 3 then
			R.leg = 2
		end
	end
	if not R.path then
		return true
	end
	local left = speed * dt
	while left > 0 do
		local q = R.path[R.leg]
		if not q then
			return true
		end
		local d = (q - R.pos) * flat
		if d.Magnitude <= left then
			R.pos = Vector3.new(q.X, 0, q.Z)
			left -= d.Magnitude
			R.leg += 1
		else
			local n = R.pos + d.Unit * left
			face(q)
			R.pos = Vector3.new(n.X, 0, n.Z)
			left = 0
		end
		-- doors in its way open
		for id, w in G.W.doors do
			if w.leaf and not w.door.open and not w.door.locked and ((w.door.pos - R.pos) * flat).Magnitude < 4 then
				G.door(id, true)
				G.all("sound", "slam", w.door.pos + UP * 4)
			end
		end
	end
	return R.path[R.leg] == nil
end

function R.canHunt(): boolean
	local m = R.mood()
	return m.hunts > (R.hunted or 0) and os.clock() - (R.huntEnd or -1e9) > Config.REST and G.phase == "play"
end
-- a hunt the story asks for, or one of its own
function G.hunt(room, secs)
	local r = G.W.rooms[room]
	local at = r.cf.Position
	local x, z = Nav.free(G.W.plan, at)
	R.pos = if x then Layout.center(x, z) else at * flat
	R.only, R.path = nil, nil
	R.hunt = { secs = secs, story = { room = room, secs = secs }, warn = Config.WARN + 1 }
	set("Hunting")
	G.all("warn", R.pos)
	send()
end
function R.startHunt(p, secs)
	R.hunt = { secs = secs, warn = Config.WARN, who = p }
	R.hunted = (R.hunted or 0) + 1
	R.path = nil
	set("Hunting")
	G.all("warn", R.pos)
end
function G.calm()
	if R.state == "Hunting" then
		R.huntEnd = os.clock()
	end
	R.gone(true)
	G.all("calm")
end
function G.fresh()
	R.hunted, R.huntEnd, R.sights = 0, os.clock() - Config.REST + 60, 0
	R.gone(false)
	if G.director then
		G.director.reset()
	end
end

local function prey() -- the nearest player it can go for
	local best, who = 1e9, nil
	for _, p in G.players() do
		local s, at = G.who[p], G.at(p)
		if at and not s.taken and not s.hidden and os.clock() > (s.safe or 0) then
			local d = ((at - R.pos) * flat).Magnitude
			if d < best then
				best, who = d, p
			end
		end
	end
	return who, best
end
local DO = {}
function DO.Dormant() end
function DO.Observing(dt)
	local watched, near, who = R.watched(R.pos)
	local m = R.mood()
	if watched then
		R.seenFor += dt
		R.lonely = 0
	else
		R.lonely += dt
	end
	if R.seenFor > m.watch or near < m.near * 0.7 or near < 12 then
		R.sights = (R.sights or 0) + (if R.seenFor > 0.2 then 1 else 0)
		if R.seenFor > 0.2 and not R.counted then
			G.all("glimpse")
		end
		set("Retreating")
	elseif R.lonely > 14 then
		if who and math.random() < m.stalk and near < 70 then
			set("Stalking")
		else
			set("Retreating")
		end
	end
end
function DO.Stalking(dt) -- comes closer, but only behind their backs
	local watched, near, who = R.watched(R.pos)
	if watched then
		R.seenFor = (R.seenFor or 0) + dt
		if R.seenFor > R.mood().watch then
			G.all("glimpse")
			set("Retreating")
		end
		return
	end
	R.seenFor = 0
	if not who or R.t > 45 then
		set("Retreating")
	elseif near > 13 then
		walk(G.at(who), Config.STALK, dt)
		face(G.at(who))
	elseif R.t > 6 then -- close enough: a breath behind the player's back, then it is gone
		G.tell(who, "breath", R.pos)
		set("Retreating")
	end
end
function DO.Retreating()
	if R.t > 0.35 then
		R.gone(true)
	end
end
function DO.Mimicking()
	local _, near = R.watched(R.voiceAt or Vector3.zero)
	if R.t > 12 or near < 9 then
		G.all("hush", 4)
		set("Dormant")
	end
end
function DO.Reconstructing()
	if R.t > 3 then
		set("Dormant")
	end
end
function DO.Investigating(dt)
	local m = R.mood()
	for _, p in G.players() do
		local s, at = G.who[p], G.at(p)
		if at and not s.taken and not s.hidden and Nav.sees(G.W.plan, R.pos, at) then
			local d = ((at - R.pos) * flat).Magnitude
			local range = if s.crouch then 11 elseif s.run then 48 elseif s.torch then 34 else 20
			if d < range and R.t > 2 then
				if R.canHunt() then
					R.startHunt(p, 22)
				else
					set("Observing")
					R.seenFor, R.lonely = 0, 0
				end
				return
			end
		end
	end
	local _, near = R.watched(R.pos)
	if walk(R.goal, Config.SEARCH, dt) then
		R.wait = (R.wait or 0) + dt
		if R.wait > 5 then
			set("Retreating")
		end
	end
	if R.t > 60 then
		set("Retreating")
	end
	_, _ = m, near
end
function DO.Hunting(dt)
	local h = R.hunt
	local who, near = prey()
	if h.warn > 0 then -- it stands, it stares. Time to run
		h.warn -= dt
		if who then
			face(G.at(who))
		end
		return
	end
	h.secs -= dt
	if h.pause and h.pause > 0 then -- after it has caught somebody
		h.pause -= dt
		R.hiddenAway = true
		if h.pause <= 0 then
			R.hiddenAway = nil
			h.warn = Config.WARN
			G.all("warn", R.pos)
		end
		return
	end
	if who and near < Config.CATCH and Nav.sees(G.W.plan, R.pos, G.at(who)) then
		G.take(who)
		if h.story then
			local r = G.W.rooms[h.story.room]
			local x, z = Nav.free(G.W.plan, r.cf.Position)
			R.pos, R.path = Layout.center(x, z), nil
			h.secs, h.pause = h.story.secs, 9
			send()
		else
			R.huntEnd = os.clock()
			R.gone(false)
			G.all("calm")
		end
		return
	end
	-- somebody who was seen getting into a locker is not safe in there
	for id, p in G.taken_ do
		local s, t = G.who[p], G.W.things[id]
		if s and t and not s.taken and s.sneaked == false and R.t > 0 then
			local at = t.prop.cf.Position
			if ((at - R.pos) * flat).Magnitude < 7 then
				h.knock = (h.knock or 0) + dt
				if h.knock < 0.1 then
					G.tell(p, "knock", at)
				end
				if h.knock > 4 then
					h.knock = nil
					G.hide(p, nil)
					G.take(p)
				end
				return
			elseif not who then
				walk(at, Config.HUNT, dt)
				return
			end
		end
	end
	h.knock = nil
	if h.secs <= 0 and not h.story then
		G.calm()
		return
	end
	if who then
		local sight = Nav.sees(G.W.plan, R.pos, G.at(who))
		h.lost = if sight then 0 else (h.lost or 0) + dt
		h.last = if h.lost < 4 then G.at(who) else h.last
		if h.last and walk(h.last, Config.HUNT + (if h.story then 0 else -0.5), dt) and h.lost > 4 and not h.story then
			G.calm()
		elseif h.story and h.lost > 4 then
			h.last = G.at(who)
		end
	else -- all are hidden: it walks past, waits, and goes
		h.empty = (h.empty or 0) + dt
		if h.last then
			walk(h.last, Config.SEARCH, dt)
		end
		if h.empty > 11 then
			if h.story then
				h.empty = 0
				local r = G.W.rooms[h.story.room]
				local x, z = Nav.free(G.W.plan, r.cf.Position)
				R.pos, R.path, h.pause = Layout.center(x, z), nil, 14 -- a long head start
				G.all("calm")
			else
				G.calm()
			end
		end
	end
end
-- goes and looks where the noise came from
function R.search(p): boolean
	if R.state ~= "Dormant" or R.mood().hunts < 1 or not G.at(p) then
		return false
	end
	local at = R.spot(p, 44, 120, "hidden")
	if not at then
		return false
	end
	R.pos, R.goal, R.path, R.wait = at, G.at(p), nil, 0
	set("Investigating")
	G.all("search", at)
	return true
end
-- a voice from a room where nobody is
function R.mimic(p): boolean
	if R.state ~= "Dormant" then
		return false
	end
	local at = R.spot(p, 18, 60, "hidden")
	if not at then
		return false
	end
	R.voiceAt = at
	set("Mimicking")
	G.tell(p, "mimic", at + UP * 5, R.mood().stage)
	return true
end
function R.tick(dt)
	if G.phase ~= "play" or not G.W then
		return
	end
	if G.paused then
		return
	end
	R.t += dt
	DO[R.state](dt)
	if R.pos then
		R.sent = (R.sent or 0) + dt
		if R.sent > 0.06 then
			R.sent = 0
			if R.hiddenAway then
				G.remotes.Shape:FireAllClients(nil, R.state, 1)
			else
				send()
			end
		end
	end
end
_ = Save
return R
