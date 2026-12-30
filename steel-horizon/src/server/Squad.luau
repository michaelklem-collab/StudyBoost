--!nonstrict
-- Foot soldiers without a player: they walk to the sectors, dodge while they fight, and shoot
-- at people and light vehicles with their rifle, at armour with their launcher and at aircraft
-- with their missiles. They exist only while a side is short of people (BotService.populate).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Kits = require(Shared.Defs.Kits)
local body = require(Shared.World.Body)
local WDefs = require(Shared.Defs.Weapons)
local Net = require(Shared.Net)
local Vehicles = require(script.Parent.VehicleService)
local Weapons = require(script.Parent.WeaponService)
local Infantry = require(script.Parent.Infantry)
local Match = require(script.Parent.MatchService)
local Siege = require(script.Parent.Siege)
local Walk = require(Shared.Voxel.Walk)
local Block = require(Shared.Voxel.Settings)
local Q = {}
Q.route = nil :: any -- (from, to) -> waypoints
Q.objective = nil :: any -- (bot) -> position
Q.walkable = nil :: any -- (x, z) -> boolean

local NAMES = { "Bolt", "Moose", "Pickle", "Rocket", "Biscuit", "Tank", "Waffle", "Fox", "Turbo", "Noodle", "Bear", "Ziggy", "Pepper", "Badger", "Otter", "Cactus", "Hammer", "Goose", "Mango", "Viper", "Potato", "Falcon", "Muffin", "Shark" }
local FOOT = { class = "infantry", hp = 100 }
Q.FOOT = FOOT
local list = Weapons.soldiers
local folder = workspace:FindFirstChild("Soldiers") or Instance.new("Folder")
folder.Name = "Soldiers"
folder.Parent = workspace
local world
local nameAt = 0

local function people(side: string, near: Vector3, range: number): boolean
	for _, p in Players:GetPlayers() do
		local pos = Match.whereIs(p)
		if pos and (pos - near).Magnitude < range and (side == "" or p:GetAttribute("Side") ~= side) then
			return true
		end
	end
	return false
end

-- where a new man joins: a sector his side holds, otherwise on the way to the front, out of sight
local function place(side: string): CFrame
	if world.voxel then
		return Match.arenaSpot(side)
	end
	local home = if side == "Volk" then 1 else -1
	if math.random() < 0.6 then
		local own = {}
		for _, z in Match.zones do
			if z.owner == side and not people("", z.cf.Position, 260) then
				table.insert(own, z)
			end
		end
		if #own > 0 then
			return Match.zoneSpot(own[math.random(#own)], side)
		end
	end
	for _ = 1, 14 do
		local x, z = math.random(-1100, 1100), home * math.random(720, 1180)
		if Q.walkable(x, z) then
			local at = Vector3.new(x, (world:height(x, z)), z)
			if not people("", at, 380) then
				return CFrame.new(at) * CFrame.Angles(0, if home == 1 then 0 else math.pi, 0)
			end
		end
	end
	local spots = Match.spots(side, "infantry")
	return spots[math.random(#spots)]
end

local function pickKit(): any
	local tier = Match.battleTier() + 1
	local sky = Match.mode.airStart
	local pool = {}
	for _, id in Kits.ORDER do
		local k = Kits[id]
		local aa = k.arms[2] == "FIM92" or k.arms[2] == "IglaS"
		if (sky and aa) or (not sky and k.tier <= tier and not WDefs[k.arms[1]].scope) then
			table.insert(pool, k)
		end
	end
	return pool[math.random(#pool)]
end

function Q.count(side: string): number
	local n = 0
	for _, b in list do
		n += if b.corner == side then 1 else 0
	end
	return n
end

-- figures of this battle, kept by name so that a bot who comes back goes on counting
local career = {} -- [name] = { name, side, score, kills, deaths }
local out = { Volk = {}, Sokol = {} } -- names that wait to come back
function Q.credit(name: string, side: string, kill: boolean)
	local c = career[name]
	if c then
		c[2] = side
		c[3] += if kill then 100 else 0
		c[4] += if kill then 1 else 0
		c[5] += if kill then 0 else 1
	end
end
function Match.roll()
	local rows = {}
	for _, c in career do
		table.insert(rows, c)
	end
	return rows
end

function Q.remove(bot)
	list[bot.Character] = nil
	bot.Character:Destroy()
end

function Q.add(corner: string)
	if not world then
		return nil
	end
	local name = if world.voxel then table.remove(out[corner], 1) else nil
	if not name then
		nameAt = nameAt % #NAMES + 1
		name = NAMES[nameAt] .. "-" .. math.random(1, 9)
	end
	local side = if Match.mode.solo then "Solo_" .. name else corner
	if Match.mode.solo then
		Match.enlist(side, name)
	end
	career[name] = career[name] or { name, side, 0, 0, 0 }
	local kit = pickKit()
	local cf = place(side)
	local m, hum, root, head = body(name)
	Infantry.dress(m, side)
	if world.voxel then
		hum.UseJumpPower, hum.JumpPower, hum.WalkSpeed = true, Block.JUMP, Block.WALK - 1.5
	end
	m:SetAttribute("Held", kit.arms[1])
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	m:PivotTo(cf + Vector3.new(0, 3.4, 0))
	m:AddTag("SoldierBot")
	m.Parent = folder
	pcall(root.SetNetworkOwner, root, nil)
	local rifle = table.clone(WDefs[kit.arms[1]]) -- the same gun, a little kinder to people
	rifle.dmg *= 0.55
	local second = WDefs[kit.arms[2] or ""]
	local bot = {
		Name = name, DisplayName = name, UserId = 0, Character = m, team = side, corner = corner, bot = name, hum = hum, root = root, head = head, kit = kit, d = FOOT, model = m, dead = false,
		rifle = rifle, mag = rifle.mag, tube = if second and second.hold == "tube" then second else nil, tubes = 4, tubeAt = os.clock() + math.random(4, 10),
		think = math.random() * 0.4, acc = 0, born = os.clock(), side = if math.random() < 0.5 then -1 else 1, skill = 0.7 + math.random() * 0.5, stuck = 0, fails = 0, feel = 0,
	}
	list[m] = bot
	if world and world.voxel then
		Net.Event:FireAllClients("Back", root.Position, side, 0)
	end
	hum.Died:Once(function()
		if list[m] ~= bot then
			return
		end
		bot.dead = true
		list[m] = nil
		if world and world.voxel then
			table.insert(out[corner], name)
		end
		Q.credit(name, side, false)
		Infantry.ragdoll(m)
		Match.footLost(bot, hum)
		task.delay(8, m.Destroy, m)
	end)
	return bot
end

function Q.reset(w)
	for _, b in table.clone(list) do
		Q.remove(b)
	end
	folder:ClearAllChildren()
	table.clear(career)
	table.clear(out.Volk)
	table.clear(out.Sokol)
	world = w
end

-- perception ----------------------------------------------------------------------------------
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
rp.CollisionGroup = "Projectile"
rp.IgnoreWater = true
local function clear(bot, target): boolean
	rp.FilterDescendantsInstances = { bot.Character, target.model }
	local from = bot.head.Position
	return workspace:Raycast(from, target.root.Position + Vector3.new(0, 0.6, 0) - from, rp) == nil
end

-- the nearest enemy on foot, as something crews and soldiers can aim at
function Q.nearestFoot(pos: Vector3, side: string, range: number)
	local best, dist = nil, range
	for _, b in list do
		if b.team ~= side then
			local d = (b.root.Position - pos).Magnitude
			if d < dist then
				best, dist = b, d
			end
		end
	end
	for _, p in Players:GetPlayers() do
		local char = p.Character
		local s = p:GetAttribute("Side")
		if s and s ~= side and char and char.PrimaryPart and p:GetAttribute("Alive") and not Vehicles.byPlayer[p] then
			local d = (char.PrimaryPart.Position - pos).Magnitude
			if d < dist then
				best, dist = { root = char.PrimaryPart, model = char, d = FOOT, team = s, hum = char:FindFirstChildOfClass("Humanoid") }, d
			end
		end
	end
	return best, dist
end

-- block maps: the nearest enemy he can really see; those behind his back only when they are close
function Q.nearestSeen(bot)
	local pos, look_ = bot.root.Position, bot.root.CFrame.LookVector
	local eye = pos + Vector3.new(0, 1.6, 0)
	local found = {}
	local function add(e)
		local to = e.root.Position - pos
		local d = to.Magnitude
		if d < 22 or (d < 230 and look_:Dot(to.Unit) > -0.1) or (bot.target and bot.target.model == e.model) then
			table.insert(found, { e, d })
		end
	end
	for _, b in list do
		if b.team ~= bot.team then
			add(b)
		end
	end
	for _, p in Players:GetPlayers() do
		local s, char = p:GetAttribute("Side"), p.Character
		if s and s ~= bot.team and p:GetAttribute("Alive") and char and char.PrimaryPart and not Weapons.shielded(p) then
			add({ root = char.PrimaryPart, model = char, d = FOOT, team = s, hum = char:FindFirstChildOfClass("Humanoid") })
		end
	end
	table.sort(found, function(a, b)
		return a[2] < b[2]
	end)
	for i = 1, math.min(#found, 4) do
		local e = found[i]
		if world.grid:clear(eye, e[1].root.Position + Vector3.new(0, 1, 0)) then
			return e[1], e[2]
		end
	end
	return nil, 1e9
end

local SOFT = { car = true, apc = true, heli = true, boat = true }
local function look(bot)
	local pos = bot.root.Position
	local foot, near = Q.nearestFoot(pos, bot.team, 360)
	if world.voxel then
		foot, near = Q.nearestSeen(bot)
	elseif foot and not clear(bot, foot) then
		foot = nil
	end
	local hard, sky, soft
	local hd, sd, fd = 520, 2300, 300
	for _, rec in Vehicles.list do
		if rec.team ~= bot.team and not rec.dead and not rec.down and (rec.crew[1] or rec.bot) then
			local d = (rec.root.Position - pos).Magnitude
			if rec.d.air then
				if d < sd then
					sky, sd = rec, d
				end
			elseif d < hd then
				hard, hd = rec, d
			end
			if SOFT[rec.d.class] and d < fd then
				soft, fd = rec, d
			end
		end
	end
	local now = os.clock()
	local tube = bot.tube
	bot.shot = nil
	if tube and bot.tubes > 0 and now > bot.tubeAt then
		local t = if tube.kind == "missile" then (if tube.ground then hard else sky) else hard
		if t and (tube.kind ~= "missile" or Weapons.seesFrom(CFrame.lookAt(pos, t.root.Position), tube, t)) and clear(bot, t) then
			bot.shot = t
		end
	end
	local t = foot or (if soft and clear(bot, soft) then soft else nil)
	if t and (not bot.target or bot.target.model ~= t.model) then
		bot.aimAt = now + 0.5 + math.random() * 0.7 -- nobody shoots the instant he sees you
	end
	bot.target, bot.near = t, if t == foot then near else fd
	if world.voxel and tube and tube.kind ~= "missile" and foot and near > 34 and bot.tubes > 1 and now > bot.tubeAt and math.random() < 0.1 then
		bot.shot = foot -- a rocket for a man, and for the wall behind him
	end
	if not t and Match.mode.siege then -- nobody about: work on the generators
		local c, d = Siege.target(bot.team, pos)
		if c and d < 210 then
			local as = { root = c.part, model = c.model, d = FOOT, dead = false }
			if clear(bot, as) then
				bot.target, bot.near = as, d
				if tube and tube.kind ~= "missile" and bot.tubes > 0 and now > bot.tubeAt then
					bot.shot = as
				end
			end
		end
	end
end

local function jitter(e: number): Vector3
	return Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * e
end

local function fire(bot, now)
	local s = bot.shot
	local from = bot.head.Position
	if s and s.root.Parent and not s.dead then -- launcher
		local w = bot.tube
		bot.shot, bot.tubeAt, bot.tubes, bot.busy = nil, now + (if world.voxel then 26 + math.random() * 20 else 11 + math.random() * 8), bot.tubes - 1, now + 1.6
		bot.Character:SetAttribute("Held", bot.kit.arms[2])
		local rel = s.root.Position - from
		if w.kind == "missile" then
			local dir = rel.Unit
			if s.crew and s.crew[1] then
				Net.Event:FireClient(s.crew[1], "Launch", 0, w.seeker)
			end
			s.threat = now
			Weapons.launch(nil, bot, w, from + dir * 3, dir, Vector3.zero, s, nil)
		else
			local t = rel.Magnitude / (w.speed + (w.accel or 0) * 0.6)
			local aim = rel + s.root.AssemblyLinearVelocity * t + Vector3.new(0, 0.5 * (w.gravity or 0.55) * 32 * t * t, 0)
			local dir = (aim.Unit + jitter(0.022 / bot.skill)).Unit
			Weapons.shoot(nil, bot, w, from + dir * 2, dir, Vector3.zero)
		end
		return
	end
	if bot.busy then
		if now < bot.busy then
			return
		end
		bot.busy = nil
		bot.Character:SetAttribute("Held", bot.kit.arms[1])
	end
	local t = bot.target
	local w = bot.rifle
	if not t or not t.root.Parent or now < (bot.aimAt or 0) or now < (bot.next or 0) then
		return
	end
	if bot.mag <= 0 then
		bot.mag, bot.next = w.mag, now + w.reload
		local char = bot.Character
		char:SetAttribute("Loading", true) -- everybody sees him change the magazine
		task.delay(w.reload, function()
			char:SetAttribute("Loading", nil)
		end)
		return
	end
	bot.burst = (bot.burst or math.random(3, 6)) - 1
	bot.mag -= 1
	bot.next = now + math.max(60 / w.rpm, 0.1)
	if bot.burst <= 0 then
		bot.burst, bot.next = nil, now + 0.7 + math.random() * 0.9
	end
	local rel = t.root.Position + Vector3.new(0, 0.5, 0) - from
	local v = t.root.AssemblyLinearVelocity
	local dir = ((rel + v * (rel.Magnitude / w.speed)).Unit + jitter((0.036 + math.min(v.Magnitude, 40) * 0.0005) / bot.skill)).Unit
	for _ = 1, math.min(w.pellets or 1, 5) do
		Weapons.shoot(nil, bot, w, from + dir * 2, dir, Vector3.zero)
	end
end

-- walking --------------------------------------------------------------------------------------
local walk = RaycastParams.new()
walk.FilterType = Enum.RaycastFilterType.Exclude
walk.IgnoreWater = true
local function step(bot, dt)
	local root, hum = bot.root, bot.hum
	local pos = root.Position
	local now = os.clock()
	if pos.Y < world.sea - 5 or pos.Y ~= pos.Y or bot.fails > 8 then
		Q.remove(bot)
		return
	end
	bot.think -= dt
	if bot.think <= 0 then
		bot.think = 0.4
		look(bot)
		if not bot.path and not bot.routing then
			bot.routing = true
			task.spawn(function()
				local goal = Q.objective(bot) + Vector3.new(math.random(-60, 60), 0, math.random(-60, 60))
				local path = Q.route(root.Position, goal)
				bot.path, bot.at, bot.routing, bot.hold = path, 1, false, nil
			end)
		end
	end
	local want = Vector3.zero
	local t = bot.target
	local wp = bot.path and bot.path[bot.at]
	while wp and (Vector3.new(wp.X - pos.X, 0, wp.Z - pos.Z)).Magnitude < 12 do
		bot.at += 1
		wp = bot.path[bot.at]
	end
	if wp then
		want = Vector3.new(wp.X - pos.X, 0, wp.Z - pos.Z).Unit
	elseif bot.path then
		bot.hold = (bot.hold or (8 + math.random() * 14)) - dt
		if bot.hold <= 0 then
			bot.path = nil
		end
	end
	if t and t.root.Parent then
		local rel = Vector3.new(t.root.Position.X - pos.X, 0, t.root.Position.Z - pos.Z)
		local dir = if rel.Magnitude > 1 then rel.Unit else root.CFrame.LookVector
		bot.dodge = (bot.dodge or 0) - dt
		if bot.dodge <= 0 then
			bot.dodge, bot.side = 0.8 + math.random() * 1.4, math.random(-1, 1)
		end
		local aside = Vector3.new(-dir.Z, 0, dir.X) * bot.side
		want = if bot.near < 170 then aside else (want + aside * 0.6)
		hum.AutoRotate = false
		root.CFrame = CFrame.lookAt(pos, pos + dir)
	else
		hum.AutoRotate = true
	end
	if want.Magnitude > 0.05 then
		want = want.Unit
		bot.feel -= dt
		if bot.feel <= 0 then
			bot.feel = 0.3
			walk.FilterDescendantsInstances = { bot.Character }
			local function free(yaw: number, y: number): boolean
				local h = workspace:Raycast(pos + Vector3.new(0, y, 0), CFrame.Angles(0, yaw, 0):VectorToWorldSpace(want) * 7, walk)
				return h == nil or h.Normal.Y > 0.55
			end
			bot.turn = 0
			if not free(0, -1.4) or not free(0, 0.5) then
				if free(0, 3.4) and free(0, 1.8) then
					hum.Jump = true -- a wall this low is climbed, not walked round
				else
					bot.lean = bot.lean or (if math.random() < 0.5 then -1 else 1)
					bot.turn = if free(0.8 * bot.lean, 0.5) then 0.8 * bot.lean elseif free(-0.8 * bot.lean, 0.5) then -0.8 * bot.lean else 1.7 * bot.lean
				end
			else
				bot.lean = nil
			end
		end
		if bot.turn and bot.turn ~= 0 then
			want = CFrame.Angles(0, bot.turn, 0):VectorToWorldSpace(want)
		end
		local v = root.AssemblyLinearVelocity
		bot.stuck = if Vector3.new(v.X, 0, v.Z).Magnitude < 3 then bot.stuck + dt else math.max(0, bot.stuck - dt * 2)
		if bot.stuck > 1.4 then
			bot.stuck = 0
			bot.fails += 1
			hum.Jump = true
			bot.lean = -(bot.lean or 1)
			if bot.fails % 3 == 0 then
				bot.path = nil
			end
		elseif bot.stuck == 0 then
			bot.fails = math.max(0, bot.fails - dt * 0.2)
		end
	end
	hum:Move(want)
	fire(bot, now)
end

-- block maps: from block to block, over stairs, up jumps and through holes in walls
local searches = 0
local function goal(bot): Vector3
	local t = bot.target
	if t and t.root.Parent and (Match.mode.killAll or Match.mode.lives) then
		return t.root.Position
	end
	return Q.objective(bot)
end
local function stepArena(bot, dt)
	local root, hum, g = bot.root, bot.hum, world.grid
	local pos, now = root.Position, os.clock()
	if pos.Y < -20 or pos.Y ~= pos.Y then
		hum.Health = 0
		return
	end
	if workspace:GetServerTimeNow() < Weapons.quiet then
		hum:Move(Vector3.zero)
		return
	end
	local feet = pos - Vector3.new(0, 3, 0)
	bot.think -= dt
	if bot.think <= 0 then
		bot.think = 0.25
		look(bot)
	end
	bot.pathAge = (bot.pathAge or 9) + dt
	local wp = bot.path and bot.path[bot.at]
	if (not wp and (bot.hold or 0) <= 0 or bot.pathAge > 7 or bot.lost) and searches < 1 then
		searches += 1
		bot.lost, bot.pathAge = nil, 0
		local to = goal(bot)
		local path = Walk.path(g, feet, to, 5000)
		if path and #path > 0 then
			bot.path, bot.at, bot.hold = path, 1, 0.3 + math.random() * (if Match.mode.zones then 2.5 else 0.6)
			wp = path[1]
		else
			bot.path, wp, bot.hold = nil, nil, 0.8
		end
	elseif not wp then
		bot.hold = (bot.hold or 0) - dt
	end
	while wp do
		local flat = Vector3.new(wp[1].X - pos.X, 0, wp[1].Z - pos.Z).Magnitude
		if flat < 1.7 and math.abs(wp[1].Y - feet.Y) < 2.4 then
			bot.at += 1
			wp = bot.path[bot.at]
		else
			break
		end
	end
	local want, rush = Vector3.zero, true
	local t = bot.target
	local fight = t and t.root.Parent ~= nil
	if fight then
		bot.dodge = (bot.dodge or 0) - dt
		if bot.dodge <= 0 then
			bot.dodge, bot.side = 0.45 + math.random() * 0.9, math.random(-1, 1)
		end
		local rel = Vector3.new(t.root.Position.X - pos.X, 0, t.root.Position.Z - pos.Z)
		local dir = if rel.Magnitude > 1 then rel.Unit else root.CFrame.LookVector
		local aside = Vector3.new(-dir.Z, 0, dir.X) * bot.side
		-- on the hill or with the flag he goes on; otherwise he stops and dances round his man
		if bot.near < 95 and not bot.busyGoal then
			rush = false
			want = aside + dir * (if bot.near > 45 then 0.5 elseif bot.near < 12 then -0.6 else 0)
			if want.Magnitude > 0.05 then
				local x, y, z = g:cell(feet + want.Unit * 3.2 + Vector3.new(0, 0.4, 0))
				if not (g:stand(x, y, z) or g:stand(x, y - 1, z)) then
					want, bot.side = Vector3.zero, -bot.side
				end
			end
			if bot.side ~= 0 and math.random() < 0.012 then
				hum.Jump = true
			end
		end
		hum.AutoRotate = false
		root.CFrame = CFrame.lookAt(pos, pos + dir)
	else
		hum.AutoRotate = true
	end
	if rush and wp then
		local to = Vector3.new(wp[1].X - pos.X, 0, wp[1].Z - pos.Z)
		want = if to.Magnitude > 0.2 then to.Unit else Vector3.zero
		if (wp[2] or wp[1].Y - feet.Y > 2) and to.Magnitude < 4.6 then
			hum.Jump = true
		end
		local v = root.AssemblyLinearVelocity
		bot.stuck = if Vector3.new(v.X, 0, v.Z).Magnitude < 3 then bot.stuck + dt else math.max(0, bot.stuck - dt * 2)
		if bot.stuck > 0.9 then
			bot.stuck, bot.lost = 0, true
			bot.fails += 1
			hum.Jump = true
			if bot.fails > 9 then
				hum.Health = 0
				return
			end
		elseif bot.stuck == 0 then
			bot.fails = math.max(0, bot.fails - dt * 0.4)
		end
	end
	hum:Move(want)
	fire(bot, now)
end

-- called every heartbeat; each man acts ten times a second
function Q.step(dt: number)
	if not world then
		return
	end
	searches = 0
	for _, bot in table.clone(list) do
		bot.acc += dt
		if bot.acc >= 0.1 then
			local d = math.min(bot.acc, 0.2)
			bot.acc = 0
			if world.voxel then
				stepArena(bot, d)
			else
				step(bot, d)
			end
		end
	end
end

return Q
