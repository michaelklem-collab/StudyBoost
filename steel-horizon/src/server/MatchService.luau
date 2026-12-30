--!nonstrict
-- The match state machine: voting, map load, spawning, objectives, scoring, results.
-- Everything a client needs to draw is an attribute under ReplicatedStorage.Match.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Teams = game:GetService("Teams")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Modes = require(Shared.Defs.Modes)
local Maps = require(Shared.Defs.Maps)
local WDefs = require(Shared.Defs.Weapons) :: any
local Defs = require(Shared.Defs.Vehicles)
local Builder = require(script.Parent.MapBuilder)
local Destruction = require(script.Parent.Destruction)
local Vehicles = require(script.Parent.VehicleService)
local Weapons = require(script.Parent.WeaponService)
local Weather = require(script.Parent.WeatherService)
local Infantry = require(script.Parent.Infantry)
local Profile = require(script.Parent.Profile)
local Lobby = require(script.Parent.Lobby)
local Matchmaker = require(script.Parent.Matchmaker)
local Store = require(script.Parent.Store)
local Shop = require(Shared.Defs.Shop)
local Progress = require(Shared.Defs.Progress)
local Streaks = require(script.Parent.Streaks)
local Siege = require(script.Parent.Siege)
local Walk = require(Shared.Voxel.Walk)
local Block = require(Shared.Voxel.Settings)
local M = {}
local SIDES = { "Volk", "Sokol" }
local OTHER = { Volk = "Sokol", Sokol = "Volk" }

local folder = Instance.new("Folder")
folder.Name = "Match"
folder:SetAttribute("Phase", "Boot")
folder.Parent = ReplicatedStorage
M.folder = folder
M.mode = Modes.Conquest
M.mapId = "Countryside"
M.zones = {}
M.flags = {}
M.score = { Volk = 0, Sokol = 0 }
M.live = false
M.solo = {} -- Free for All: [side] = { name, n = eliminations }
M.wins = { Volk = 0, Sokol = 0 } -- Rotation: rounds won
M.leg = nil :: number?
Streaks.folder = folder
function Streaks.live()
	return M.live
end
M.onLoad = nil
M.botKill = nil :: any -- (name, side): a bot has got somebody
M.whereIs = nil :: any
M.dropFlag = nil :: any
local forced = nil -- admin override {mode, map}
local respawnAt = {}
local skipVote = false
local startedAt = 0

local function now()
	return workspace:GetServerTimeNow()
end
local function phase(p, seconds)
	folder:SetAttribute("EndsAt", now() + (seconds or 0))
	folder:SetAttribute("Phase", p)
	M.live = p == "Live"
end

for _, side in SIDES do
	local t = Instance.new("Team")
	t.Name = Config.TEAMS[side].name
	t.TeamColor = BrickColor.new(if side == "Volk" then "Bright red" else "Bright blue")
	t.AutoAssignable = false
	t.Parent = Teams
end

-- With no character there is nothing for streaming to follow, so the deploy screen would
-- look at an empty field. Two anchors keep each side's base streamed in.
local homes = {}
for _, side in SIDES do
	local p = Instance.new("Part")
	p.Name = "Home" .. side
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = true, false, false, false, 1
	p.Size = Vector3.one
	p.Parent = workspace
	homes[side] = p
end
local function focusHome(player, delay: number?)
	task.delay(delay or 0, function()
		if player.Parent and player:GetAttribute("Side") and not player:GetAttribute("Alive") and not Vehicles.byPlayer[player] then
			player.ReplicationFocus = homes[player:GetAttribute("Corner")]
		end
	end)
end

-- players ------------------------------------------------------------------
-- Corner: the team somebody chose, RED or BLUE. Side: who he fights for. They are the same,
-- except in Free for All, where every fighter is a side of his own.
local function headcount(side)
	local n = 0
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Corner") == side then
			n += 1
		end
	end
	return n
end

M.headcount = headcount

-- Fair teams: you may only join a side that is not already bigger than the other, so the
-- two can never differ by more than one when people join.
function M.mayJoin(player, side): boolean
	local mine = player:GetAttribute("Corner")
	local n = headcount(side) - (if mine == side then 1 else 0)
	local other = headcount(OTHER[side]) - (if mine == OTHER[side] then 1 else 0)
	return n <= other and n < Config.TEAM_SIZE
end

local joinedAt = {}
function M.assign(player, side)
	joinedAt[player] = os.clock()
	player:SetAttribute("Corner", side)
	player:SetAttribute("Side", if M.mode.solo then "Solo_" .. player.UserId else side)
	if M.mode.solo then
		M.enlist("Solo_" .. player.UserId, player.DisplayName)
	end
	player.Team = Teams:FindFirstChild(Config.TEAMS[side].name)
	focusHome(player)
end

M.focusHome = focusHome

function M.award(player, points: number, why: string)
	if typeof(player) == "Instance" and player.Parent then
		player:SetAttribute("Score", ((player:GetAttribute("Score") :: any) or 0) + points)
		local ls = player:FindFirstChild("leaderstats")
		if ls then
			ls.Score.Value = player:GetAttribute("Score")
		end
		Net.Event:FireClient(player, "Points", points, why)
		if not M.mode.free then -- the sandbox is for practice, not for farming
			Profile.earn(player, points * Shop.CREDITS_PER_POINT)
			Profile.xp(player, points)
		end
	end
end

local function joined(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	for _, n in { "Score", "Kills", "Deaths" } do
		local v = Instance.new("IntValue")
		v.Name = n
		v.Parent = ls
	end
	ls.Parent = player
	for _, n in { "Score", "Kills", "Deaths", "Assists" } do
		player:SetAttribute(n, 0)
	end
	player:SetAttribute("Alive", false)
	player:SetAttribute("Admin", M.isAdmin(player))
	if Matchmaker.role == "battle" then -- chosen in the lobby already: straight into a team
		M.chooseTeam(player, "Any")
	else
		Lobby.enter(player)
	end
end

-- choosing the mode ----------------------------------------------------------------
-- Everybody picks a mode in the lobby. A pick is a vote that stands until a battle in another
-- mode begins. With nobody out on the field the favourite starts at once; otherwise more than half
-- of the players have to want it, and those who are fighting get a warning first.
local switchAt, switchTo = 0, nil
function M.chooseMode(player, id)
	if Matchmaker.role == "lobby" and id == "" then
		Matchmaker.leave(player)
		return
	end
	if player:GetAttribute("Side") or type(id) ~= "string" or not table.find(Modes.ORDER, id) then
		return
	end
	if Matchmaker.role == "lobby" then
		Matchmaker.join(player, id)
		return
	end
	player:SetAttribute("ModePick", id)
	M.tally()
end

-- counts the picks for the screens; returns the mode to change to, if there is one
function M.tally(): string?
	local n, voters, busy = {}, 0, false
	for _, p in Players:GetPlayers() do
		local pick = p:GetAttribute("ModePick")
		if pick then
			n[pick] = (n[pick] or 0) + 1
		end
		if pick or p:GetAttribute("Side") then
			voters += 1
		end
		busy = busy or p:GetAttribute("Alive") == true
	end
	local best
	for _, id in Modes.ORDER do
		folder:SetAttribute("Pick" .. id, n[id] or 0)
		if n[id] and n[id] * 2 > voters then
			best = id
		end
	end
	if not M.live or not best or best == M.mode.id then
		switchTo = nil
		folder:SetAttribute("NextMode", nil)
		return nil
	end
	if switchTo ~= best then
		switchTo, switchAt = best, now() + (if busy then Config.MODE_SWITCH else 0)
		folder:SetAttribute("NextMode", best)
		if busy then
			Net.Event:FireAllClients("Toast", string.format("Most players chose %s. It starts in %d seconds.", Modes[best].name, Config.MODE_SWITCH))
		end
	end
	return if now() >= switchAt then best else nil
end

-- lobby and teams ------------------------------------------------------------------
function M.chooseTeam(player, side)
	if player:GetAttribute("Side") or (side ~= "Volk" and side ~= "Sokol" and side ~= "Any") then
		return
	end
	if side == "Any" then
		local r, b = headcount("Volk"), headcount("Sokol")
		side = if r == b then SIDES[math.random(2)] elseif r < b then "Volk" else "Sokol"
	end
	if not M.mayJoin(player, side) then
		if headcount(side) >= Config.TEAM_SIZE then
			Net.Event:FireClient(player, "Toast", Config.TEAMS[side].name .. " is full.")
			return
		end
		Net.Event:FireClient(player, "Toast", Config.TEAMS[side].name .. " has more players. Join " .. Config.TEAMS[OTHER[side]].name .. " to keep it fair.")
		return
	end
	respawnAt[player] = 0
	player:SetAttribute("RespawnAt", nil)
	player:SetAttribute("Alive", false)
	M.assign(player, side)
	Lobby.leave(player)
end

function M.toLobby(player)
	if not player:GetAttribute("Side") or player:GetAttribute("Alive") then
		return
	end
	if Matchmaker.role == "battle" then
		Matchmaker.home(player)
		return
	end
	player:SetAttribute("Side", nil)
	player:SetAttribute("Corner", nil)
	player:SetAttribute("Stay", nil)
	player:SetAttribute("Out", nil)
	player:SetAttribute("ModePick", nil) -- choose again
	player.Team = nil
	joinedAt[player] = nil
	Lobby.enter(player)
end

-- When people leave, the split can become unfair. Bots fill the gap at once, and the
-- newest player on the bigger side is moved: while waiting to deploy if possible,
-- otherwise after a short grace period.
local unfair = 0
function M.rebalance(dt)
	local r, b = headcount("Volk"), headcount("Sokol")
	Lobby.text(folder, r, b, M.mode.name .. "   " .. Maps[M.mapId].name .. (if M.mode.free then "" else string.format("   RED %d : %d BLUE", M.score.Volk, M.score.Sokol)))
	if M.mode.solo or math.abs(r - b) < 2 then
		unfair = 0
		return
	end
	unfair += dt
	local big = if r > b then "Volk" else "Sokol"
	local waiting, any
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Corner") == big then
			local t = joinedAt[p] or 0
			if not any or t > (joinedAt[any] or 0) then
				any = p
			end
			if not p:GetAttribute("Alive") and (not waiting or t > (joinedAt[waiting] or 0)) then
				waiting = p
			end
		end
	end
	local who = waiting or (unfair > Config.REBALANCE and any)
	if not who then
		return
	end
	if who:GetAttribute("Alive") then
		Vehicles.leave(who)
		M.dropFlag(who)
		Infantry.remove(who)
		who:SetAttribute("Alive", false)
		respawnAt[who] = 0
	end
	M.assign(who, OTHER[big])
	unfair = 0
	Net.Event:FireClient(who, "Toast", "Teams were uneven, so you now fight for " .. Config.TEAMS[OTHER[big]].name .. ".")
end
function Lobby.onPortal(player, mode)
	if player:GetAttribute("ModePick") ~= mode then
		M.chooseMode(player, mode)
	end
end
function Lobby.onGate(player, side)
	if Matchmaker.role == "lobby" then -- a gate is the quick way in: the fullest queue, or a block map
		local best, most = "TeamDeathmatch", 0
		for _, id in Modes.ORDER do
			local n = folder:GetAttribute("Wait" .. id) or 0
			if n > most then
				best, most = id, n
			end
		end
		Lobby.onPortal(player, best)
	elseif player:GetAttribute("ModePick") then
		M.chooseTeam(player, side)
	else
		Net.Event:FireClient(player, "Toast", "Choose a game mode first.")
	end
end

function M.isAdmin(player): boolean
	return RunService:IsStudio() or (game.PrivateServerId ~= "" and game.PrivateServerOwnerId == player.UserId) or (game.CreatorType == Enum.CreatorType.User and game.CreatorId == player.UserId)
end

local function bump(player, stat)
	player:SetAttribute(stat, ((player:GetAttribute(stat) :: any) or 0) + 1)
	local ls = player:FindFirstChild("leaderstats")
	if ls and ls:FindFirstChild(stat) then
		ls[stat].Value = player:GetAttribute(stat)
	end
end

local function resetStats()
	for _, p in Players:GetPlayers() do
		Profile.begin(p)
		for _, n in { "Run", "BestRun", "Heads", "LastStreak" } do
			p:SetAttribute(n, 0)
		end
		for _, n in { "Score", "Kills", "Deaths", "Assists" } do
			p:SetAttribute(n, 0)
			local ls = p:FindFirstChild("leaderstats")
			if ls and ls:FindFirstChild(n) then
				ls[n].Value = 0
			end
		end
	end
end

-- scoring ---------------------------------------------------------------------
local function publish()
	for _, s in SIDES do
		folder:SetAttribute("Score" .. s, math.max(0, if M.mode.siege then math.ceil(M.score[s]) else math.floor(M.score[s] + 0.5)))
	end
end

-- Free for All: who leads
local function first(): (string?, any)
	local best, top = nil, nil
	for side, e in M.solo do
		if e.n > 0 and (not top or e.n > top.n or (e.n == top.n and e.at < top.at)) then
			best, top = side, e
		end
	end
	return best, top
end
function M.enlist(side: string, name: string)
	M.solo[side] = M.solo[side] or { name = name, n = 0, at = 0 }
	M.solo[side].name = name
end

-- by: the side that did it
function M.loss(side: string, weight: number, by: string?)
	if not M.live then
		return
	end
	if M.mode.solo then
		local e = by and by ~= side and M.solo[by]
		if e then
			e.n += 1
			e.at = now()
			local best, top = first()
			folder:SetAttribute("TopSide", best)
			folder:SetAttribute("TopName", top.name)
			folder:SetAttribute("TopScore", top.n)
		end
		return
	elseif M.mode.lives then
		M.score[side] = math.max(0, M.score[side] - 1)
	elseif M.mode.tickets then
		M.score[side] -= M.mode.killTicket * weight
	elseif M.mode.killAll then
		M.score[OTHER[side]] += 1
	elseif M.mode.killScore and weight > 0.5 then
		M.score[OTHER[side]] += M.mode.killScore
	end
	publish()
end

local WEIGHT = { jet = 1, heli = 1, tank = 1, ifv = 0.8, apc = 0.6, boat = 0.8, car = 0.35, infantry = 0.35 }
local POINTS = { jet = 150, heli = 140, tank = 130, ifv = 100, apc = 80, boat = 110, car = 40, infantry = 30 }

-- An elimination: points, the career figures, the streak, and something for everyone who helped.
-- info: {at (where a soldier fell), weapon, head, support (a called-in strike), vehicle, hurt = {[player] = when}, foot}
local function credit(kp, points: number, why: string, info)
	bump(kp, "Kills")
	kp:SetAttribute("Run", (kp:GetAttribute("Run") or 0) + 1)
	kp:SetAttribute("BestRun", math.max(kp:GetAttribute("BestRun") or 0, kp:GetAttribute("Run")))
	if info.head then
		kp:SetAttribute("Heads", (kp:GetAttribute("Heads") or 0) + 1)
	end
	local bonus = 0
	if not info.support then -- strikes do not feed the next strike
		local n = Streaks.count(kp)
		bonus = math.min(n - 1, 5) * Progress.STREAK_BONUS
	end
	if info.at then
		local effect = Profile.loadoutOf(kp).effect
		if effect ~= "none" then
			Net.Event:FireAllClients("Finish", effect, info.at, kp:GetAttribute("Side"))
		end
	end
	if info.head then
		bonus += 10
		why ..= "  headshot"
	end
	M.award(kp, points + bonus, why)
	if not M.mode.free then
		Profile.stat(kp, "kills")
		Profile.weaponKill(kp, info.weapon or "Crash")
		if info.head then
			Profile.stat(kp, "headshots")
		end
		if info.vehicle then
			Profile.stat(kp, "vehicles")
		end
		if info.blade then
			Profile.stat(kp, "melee")
		end
	end
end
-- those who hurt the same enemy shortly before
local function assists(hurt, kp, team: string, points: number)
	for p, at in hurt or {} do
		if p ~= kp and p.Parent and p:GetAttribute("Side") and p:GetAttribute("Side") ~= team and os.clock() - at < 20 then
			bump(p, "Assists")
			M.award(p, points, "Assist")
			if not M.mode.free then
				Profile.stat(p, "assists")
			end
		end
	end
end
local BLADES = {}
for _, w in WDefs do
	if type(w) == "table" and w.kind == "melee" then
		BLADES[w.name] = true
	end
end
local function lost(player)
	bump(player, "Deaths")
	player:SetAttribute("LastStreak", player:GetAttribute("Run") or 0)
	player:SetAttribute("Run", 0)
	Streaks.died(player)
	if not M.mode.free then
		Profile.stat(player, "deaths")
	end
end

Vehicles.onKilled = function(rec, killer, weapon)
	local victim = rec.crew[1]
	local vname = if victim then victim.DisplayName else rec.bot
	if not vname then
		return -- abandoned hulls are not kills
	end
	local kp = killer and killer.player
	Net.Event:FireAllClients("Kill", if kp then kp.DisplayName else killer and killer.bot, killer and killer.team, vname, rec.team, weapon or "Crash", rec.d.name)
	if victim then
		lost(victim)
	end
	if kp and killer.team ~= rec.team then
		credit(kp, POINTS[rec.d.class], rec.d.name .. " destroyed", { weapon = weapon, support = killer.support, vehicle = true })
	end
	assists(rec.hurt, kp, rec.team, Progress.ASSIST.vehicle)
	M.loss(rec.team, WEIGHT[rec.d.class])
end

Vehicles.onCrewLost = function(player, rec)
	-- the wait runs from the moment the vehicle was lost, not from when the wreck came down
	local waited = if rec and rec.killedAt then os.clock() - rec.killedAt else 0
	respawnAt[player] = now() + math.max(1, Config.RESPAWN - waited)
	M.dropFlag(player)
	player:SetAttribute("RespawnAt", respawnAt[player])
	focusHome(player, 4)
end

Infantry.onDied = function(player, hum)
	respawnAt[player] = now() + (M.mode.respawn or Config.RESPAWN)
	player:SetAttribute("RespawnAt", respawnAt[player])
	focusHome(player, 4)
	lost(player)
	local kname = hum:GetAttribute("Killer")
	local kp = kname and Players:FindFirstChild(kname)
	Net.Event:FireAllClients("Kill", if kp then kp.DisplayName else hum:GetAttribute("KillerBot"), if kp then kp:GetAttribute("Side") else hum:GetAttribute("KillerSide"), player.DisplayName, player:GetAttribute("Side"), hum:GetAttribute("Weapon") or "Lost", "Infantry", hum:GetAttribute("Head"))
	if kp and kp ~= player then
		local at = player.Character and player.Character.PrimaryPart
		credit(kp, POINTS.infantry, "Soldier down", { at = at and at.Position, weapon = hum:GetAttribute("Weapon"), head = hum:GetAttribute("Head"), support = hum:GetAttribute("Support"), blade = BLADES[hum:GetAttribute("Weapon")] })
	end
	assists(Weapons.hurt[hum], kp, player:GetAttribute("Side"), Progress.ASSIST.foot)
	M.loss(player:GetAttribute("Side"), WEIGHT.infantry, if kp then kp:GetAttribute("Side") else hum:GetAttribute("KillerSide"))
	M.dropFlag(player)
	if not kp and hum:GetAttribute("KillerBot") and M.botKill then
		M.botKill(hum:GetAttribute("KillerBot"), hum:GetAttribute("KillerSide"))
	end
	if M.mode.lives and M.score[player:GetAttribute("Side")] <= 0 then -- no way back: he watches the rest
		player:SetAttribute("RespawnAt", nil)
		player:SetAttribute("Out", true)
	end
	-- the death screen: who it was, with what, and how close it was
	local from = hum:GetAttribute("From")
	local root = player.Character and player.Character.PrimaryPart
	local his = kp and kp.Character and kp.Character:FindFirstChildOfClass("Humanoid")
	Net.Event:FireClient(player, "Death", {
		name = if kp then kp.DisplayName else hum:GetAttribute("KillerBot"), id = kp and kp.UserId, side = if kp then kp:GetAttribute("Side") else hum:GetAttribute("KillerSide"), self = kp == player,
		weapon = hum:GetAttribute("Weapon"), head = hum:GetAttribute("Head"), far = if from and root then (from - root.Position).Magnitude else nil, health = his and math.ceil(his.Health), level = kp and kp:GetAttribute("Level"),
	})
end

-- somewhere to go when there is nobody to look for
function M.zoneAt(): Vector3
	local z = Builder.layout.zones
	return z[math.random(#z)].cf.Position
end

-- a soldier without a player (Squad) has fallen
function M.footLost(bot, hum)
	local kname = hum:GetAttribute("Killer")
	local kp = kname and Players:FindFirstChild(kname)
	Net.Event:FireAllClients("Kill", if kp then kp.DisplayName else hum:GetAttribute("KillerBot"), if kp then kp:GetAttribute("Side") else hum:GetAttribute("KillerSide"), bot.Name, bot.team, hum:GetAttribute("Weapon") or "Lost", "Infantry", hum:GetAttribute("Head"))
	if kp and kp:GetAttribute("Side") ~= bot.team then
		credit(kp, POINTS.infantry, "Soldier down", { at = bot.root.Position, weapon = hum:GetAttribute("Weapon"), head = hum:GetAttribute("Head"), support = hum:GetAttribute("Support"), blade = BLADES[hum:GetAttribute("Weapon")] })
	end
	assists(Weapons.hurt[hum], kp, bot.team, Progress.ASSIST.foot)
	M.dropFlag(bot)
	if not kp and hum:GetAttribute("KillerBot") and M.botKill then
		M.botKill(hum:GetAttribute("KillerBot"), hum:GetAttribute("KillerSide"))
	end
	-- a bot costs its side half as much as a player
	M.loss(bot.team, WEIGHT.infantry * 0.5, if kp then kp:GetAttribute("Side") else hum:GetAttribute("KillerSide"))
end

-- spawning ---------------------------------------------------------------------
function M.spots(side: string, class: string): { CFrame }
	local sp = Builder.layout.spawns[side]
	return if class == "jet" then sp.jet elseif class == "heli" then sp.heli elseif class == "infantry" then sp.infantry elseif class == "boat" then sp.boat else sp.ground
end

-- A place to start on a block map: far from the enemy, not on top of a friend, and still standing.
function M.arenaSpot(side: string): CFrame
	local lay, g = Builder.layout, Builder.world.grid
	local foes, friends = {}, {}
	for _, p in Players:GetPlayers() do
		local pos = M.whereIs(p)
		if pos then
			table.insert(if p:GetAttribute("Side") == side then friends else foes, pos)
		end
	end
	for _, bot in Weapons.soldiers do
		table.insert(if bot.team == side then friends else foes, bot.root.Position)
	end
	local own = lay.spawns[side]
	local best, top = nil, -1e9
	local function try(cf: CFrame, bonus: number)
		local p = cf.Position
		local near, seen = 150, false
		for _, q in foes do
			local d = (q - p).Magnitude
			near = math.min(near, d)
			seen = seen or (d < 120 and g:clear(q + Vector3.new(0, 1.5, 0), p + Vector3.new(0, 4, 0)))
		end
		local s = near + bonus + math.random() * 24 - (if seen then 60 else 0)
		for _, q in friends do
			if (q - p).Magnitude < 5 then
				s -= 90
			end
		end
		if s > top then
			best, top = cf, s
		end
	end
	for _, cf in if own then own.infantry else {} do
		try(cf, 70) -- the own end, unless the enemy stands there
	end
	for _, cf in lay.free do
		try(cf, 0)
	end
	local x, y, z = Walk.near(g, best.Position + Vector3.new(0, 1, 0)) -- the block under it may be gone
	return if x then CFrame.new(g:foot(x, y, z)) * best.Rotation else best
end

function M.zoneSpot(z, side)
	-- the edge of the sector nearest home, facing the front
	local home = if side == "Volk" then 1 else -1
	local p = z.cf.Position + Vector3.new(math.random(-60, 60), 0, home * (z.radius + 45))
	local y = Builder.world:height(p.X, p.Z)
	return CFrame.new(p.X, y + 0.5, p.Z) * CFrame.Angles(0, if home == 1 then 0 else math.pi, 0)
end

-- free ground for a soldier or something bigger near (x, z)
local floorRays = RaycastParams.new()
floorRays.FilterType = Enum.RaycastFilterType.Exclude
floorRays.IgnoreWater = false
local room = OverlapParams.new()
room.RespectCanCollide = true
function M.clearing(x: number, z: number, reach: number, size: Vector3): Vector3?
	for i = 1, 40 do
		local k = i / 40
		local px, pz = x + (math.random() * 2 - 1) * reach * k, z + (math.random() * 2 - 1) * reach * k
		local y = Builder.world:height(px, pz)
		if y > Builder.world.sea + 2 and math.abs(Builder.world:height(px + size.X / 2, pz) - y) < size.X * 0.2 and math.abs(Builder.world:height(px, pz + size.Z / 2) - y) < size.Z * 0.2 and #workspace:GetPartBoundsInBox(CFrame.new(px, y + size.Y / 2 + 1, pz), size, room) == 0 then
			return Vector3.new(px, y, pz)
		end
	end
	return nil
end

-- Modes with a front line close by: soldiers start behind one of the two sectors on their own
-- half, the one with the fewest enemies about.
function M.front(side: string): CFrame?
	local home = if side == "Volk" then 1 else -1
	local best, score
	for _, z in Builder.layout.zones do
		local c = z.cf.Position
		if c.Z * home > 220 then
			local near = 1e9
			for _, p in Players:GetPlayers() do
				local pos = p:GetAttribute("Side") ~= side and M.whereIs(p)
				near = math.min(near, if pos then (pos - c).Magnitude else 1e9)
			end
			for _, bot in Weapons.soldiers do
				near = math.min(near, if bot.team ~= side then (bot.root.Position - c).Magnitude else 1e9)
			end
			local n = math.min(near, 700) + math.random() * 260
			if not score or n > score then
				best, score = z, n
			end
		end
	end
	if not best then
		return nil
	end
	local c = best.cf.Position
	local at = M.clearing(c.X + math.random(-70, 70), c.Z + home * (best.radius + 60), 60, Vector3.new(5, 7, 5))
	return at and CFrame.new(at + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, if home == 1 then 0 else math.pi, 0)
end

function M.airSpot(side: string, i: number)
	local home = if side == "Volk" then 1 else -1
	local p = Vector3.new((i % 5 - 2) * 380 + math.random(-60, 60), 1150 + math.random(0, 260), home * 2100)
	return CFrame.new(p) * CFrame.Angles(0, if home == 1 then 0 else math.pi, 0)
end

local airCount = 0
function M.spawnVehicle(id: string, side: string, opts)
	local d = Defs[id]
	opts = opts or {}
	if d.class == "jet" and (M.mode.airStart or opts.air) then
		airCount += 1
		local cf = M.airSpot(side, airCount)
		opts.velocity = cf.LookVector * d.vc * 1.15
		return Vehicles.spawn(id, side, cf, opts)
	end
	if opts.zone then
		local cf = M.zoneSpot(opts.zone, side)
		if not Vehicles.occupied(cf, 30) then
			return Vehicles.spawn(id, side, cf, opts)
		end
	end
	if opts.front then
		for _ = 1, 4 do
			local cf = M.front(side)
			local at = cf and M.clearing(cf.X, cf.Z, 40, Vector3.new(14, 9, 14))
			if at and not Vehicles.occupied(CFrame.new(at), 26) then
				return Vehicles.spawn(id, side, CFrame.new(at + Vector3.new(0, 0.5, 0)) * (cf :: CFrame).Rotation, opts)
			end
		end
	end
	local spots = M.spots(side, d.class)
	local clearance = if d.class == "jet" then 60 elseif d.class == "heli" then 45 elseif d.boat then 70 else 26
	for _, cf in spots do
		if not Vehicles.occupied(cf, clearance) then
			return Vehicles.spawn(id, side, cf, opts)
		end
	end
	return nil
end

-- One helicopter, one tank, one jet and one boat per side (Config.LIMIT). A machine keeps its
-- place until it is lost; one that nobody has sat in for a while does not count any more.
-- One that stands ready on the base does not count until somebody takes it.
local function promised(rec): Player? -- the player it was brought out for, while it still waits
	local p = rec.forPlayer
	return if p and p.Parent and p:GetAttribute("Alive") and not Vehicles.byPlayer[p] and os.clock() - rec.forAt < Config.RESERVED then p else nil
end
function M.holders(side: string, class: string, except: Player?, but: any): { any }
	local list = {}
	for _, rec in Vehicles.list do
		if rec ~= but and rec.team == side and rec.d.class == class and not rec.dead and not rec.down and not rec.gone then
			if rec.parked then
				local p = promised(rec)
				if p and p ~= except then
					table.insert(list, rec)
				end
				continue
			end
			local empty = not rec.bot and next(rec.crew) == nil
			local stale = empty and ((except ~= nil and rec.owner == except) or (rec.emptySince and os.clock() - rec.emptySince > Config.ABANDONED))
			if not stale then
				table.insert(list, rec)
			end
		end
	end
	return list
end

-- May one more of this class take the field? Bots make room for people.
function M.makeRoom(player, side: string, class: string, but: any): boolean
	local limit = Config.LIMIT[class]
	if not limit then
		return true
	end
	local list = M.holders(side, class, player, but)
	local over = #list - limit + 1
	local bots = {}
	for _, rec in list do
		if rec.bot and next(rec.crew) == nil then
			table.insert(bots, rec)
		end
	end
	if over > #bots then
		return false
	end
	for i = 1, over do
		Vehicles.destroy(bots[i])
	end
	return true
end

-- who has them, for the deploy screens: "" = free, "bot" = a person may take it over
function M.publishSlots()
	for _, side in SIDES do
		for class, limit in Config.LIMIT do
			local list = M.holders(side, class)
			local who = ""
			if #list >= limit then
				who = "bot"
				local names = {}
				for _, rec in list do
					local p = rec.crew[1] or select(2, next(rec.crew)) or rec.owner
					if not rec.bot or p then
						table.insert(names, if p and p.Parent then p.DisplayName else "somebody")
					end
				end
				if #names >= limit then
					who = names[1]
				end
			end
			folder:SetAttribute("Slot_" .. side .. "_" .. class, who)
		end
	end
end

local CALLED = { jet = "jet", heli = "helicopter", tank = "tank", boat = "boat" }
local function refuse(player, side, class, but)
	local rec = M.holders(side, class, player, but)[1]
	local who = rec and (rec.crew[1] or select(2, next(rec.crew)) or promised(rec))
	Net.Event:FireClient(player, "Toast", string.format("%s already has its %s%s. You can take the next one when it is destroyed.", Config.TEAMS[side].name, CALLED[class] or class, if who then " (" .. who.DisplayName .. ")" else ""))
end

-- the base ----------------------------------------------------------------------
-- One machine of every class stands ready on each base: walk up to it and get in. The free
-- ones are there on their own; another one takes the place when a player asks for it.
local READY = {} :: { [string]: string }
for id in Shop.STARTER do
	if Defs[id].class ~= "infantry" then
		READY[Defs[id].class] = id
	end
end
local bays = {} -- side .. class -> { rec, free = when the next one may come }

-- a player's own paint and upgrades for this machine
function M.dressed(player: Player?, id: string, opts)
	if player then
		opts.up, opts.paint = Profile.upgrades(player, id), Profile.paint(player, id)
	end
	return opts
end

function M.park(side: string, class: string, id: string, player: Player?): any
	local key = side .. class
	local bay = bays[key]
	local cf = Builder.layout.spawns[side].bay[class]
	if not cf then
		return nil
	end
	if bay and bay.rec and bay.rec.parked and not bay.rec.gone then
		Vehicles.destroy(bay.rec)
	end
	-- what somebody left standing there goes first
	for _, rec in table.clone(Vehicles.list) do
		if (rec.root.Position - cf.Position).Magnitude < 24 and next(rec.crew) == nil and (rec.dead or not rec.bot) then
			Vehicles.destroy(rec)
		end
	end
	local rec
	if not Vehicles.occupied(cf, 20) then
		rec = Vehicles.spawn(id, side, cf, M.dressed(player, id, {}))
	elseif player then
		rec = M.spawnVehicle(id, side, M.dressed(player, id, {}))
	end
	bays[key] = { rec = rec, free = 0 }
	if rec then
		rec.parked = true
		rec.model:SetAttribute("Parked", true)
		if player then
			rec.owner, rec.forPlayer, rec.forAt = player, player, os.clock()
			rec.model:SetAttribute("For", player.UserId)
		end
	end
	return rec
end

-- 1 Hz: bring out the next machine, and look after those that wait
function M.stock()
	if not M.live or not Builder.layout then
		return
	end
	for _, side in SIDES do
		for class, cf in Builder.layout.spawns[side].bay do
			if not table.find(M.mode.classes, class) or (class == "jet" and M.mode.airStart) then
				continue
			end
			local key = side .. class
			local bay = bays[key]
			local rec = bay and bay.rec
			if rec and rec.parked and not rec.dead and not rec.gone then
				if rec.forPlayer and not promised(rec) then
					rec.forPlayer = nil
					rec.model:SetAttribute("For", nil)
				end
				if not rec.forPlayer and next(rec.crew) == nil then
					local p = rec.owner
					local root = p and p.Character and p.Character.PrimaryPart
					local waited = rec.type ~= READY[class] and not (root and (root.Position - cf.Position).Magnitude < 80)
					if waited or (rec.root.Position - cf.Position).Magnitude > 30 then
						Vehicles.destroy(rec) -- not collected, or pushed away: back to the one everybody may use
					end
				end
				continue
			elseif rec then
				bay.rec, bay.free = nil, os.clock() + Config.RESTOCK
				continue
			elseif bay and os.clock() < bay.free then
				continue
			end
			local limit, people = Config.LIMIT[class], 0
			if limit then
				for _, o in M.holders(side, class) do
					people += if o.bot and next(o.crew) == nil then 0 else 1
				end
			end
			-- not under somebody's nose, and not on top of a machine that is in use
			if (limit == nil or people < limit) and not Vehicles.occupied(cf, 26) then
				M.park(side, class, READY[class])
			end
		end
	end
	-- a driver who fights on foot close to the machine keeps it
	for _, rec in Vehicles.list do
		local p = rec.owner
		if rec.parked and not rec.forPlayer and (bays[rec.team .. rec.d.class] or {}).rec ~= rec then
			rec.parked, rec.emptySince = nil, os.clock() -- brought to a sector and never collected
			rec.model:SetAttribute("Parked", nil)
		elseif rec.parked and rec.forPlayer and not promised(rec) then
			rec.forPlayer = nil
			rec.model:SetAttribute("For", nil)
		end
		if rec.emptySince and p and p.Parent and not Vehicles.byPlayer[p] and p:GetAttribute("Alive") and os.clock() - (rec.leftAt or 0) < Config.LEFT_FOR then
			local root = p.Character and p.Character.PrimaryPart
			if root and (root.Position - rec.root.Position).Magnitude < 220 then
				rec.emptySince = os.clock()
			end
		end
	end
end

-- a soldier climbs in
function M.board(player, rec): boolean
	local side, class = player:GetAttribute("Side"), rec.d.class
	if rec.team ~= side or rec.dead or Vehicles.byPlayer[player] then
		return false
	end
	local p = promised(rec)
	if p and p ~= player then
		Net.Event:FireClient(player, "Toast", "This one is waiting for " .. p.DisplayName .. ".")
		return false
	end
	local drives = not rec.crew[1] and not rec.bot
	if drives and not Profile.owns(player, rec.type) then
		if next(rec.crew) == nil or rec.d.seats < 2 then
			Net.Event:FireClient(player, "Toast", "Unlock the " .. rec.d.name .. " on the deploy screen first.")
			return false
		end
		drives = false
	end
	if drives and not M.makeRoom(player, side, class, rec) then
		refuse(player, side, class, rec)
		return false
	end
	if not Vehicles.enter(player, rec, if drives then 1 else 2) then
		Net.Event:FireClient(player, "Toast", "Every seat is taken.")
		return false
	end
	player:SetAttribute("Alive", true)
	if drives then
		if rec.owner ~= player then
			Vehicles.outfit(rec, Profile.upgrades(player, rec.type), Profile.paint(player, rec.type))
		end
		rec.owner, rec.parked, rec.forPlayer = player, nil, nil
		rec.model:SetAttribute("Parked", nil)
		rec.model:SetAttribute("For", nil)
		M.publishSlots()
	end
	return true
end

-- where the player who asked for it steps out: beside it, or on the jetty it is moored to
function M.beside(rec, side: string): CFrame
	local deck = Builder.layout.spawns[side].deck[1]
	local at = rec.root.Position
	if rec.d.boat and deck and (deck.Position - at).Magnitude < 60 then
		return deck
	end
	local p = Infantry.beside(rec)
	local away = Vector3.new(p.X - at.X, 0, p.Z - at.Z)
	if away.Magnitude > 1 then
		p += away.Unit * 6 -- a step back, to see what is standing there
	end
	return CFrame.lookAt(p, Vector3.new(at.X, p.Y, at.Z))
end

-- Elimination: a side without lives gets nobody back
function M.lives(side: string?): boolean
	return not M.mode.lives or (side ~= nil and M.score[side] > 0)
end
function M.canSpawn(player): boolean
	return M.live and not Vehicles.byPlayer[player] and not player:GetAttribute("Alive") and M.lives(player:GetAttribute("Side")) and now() >= (respawnAt[player] or 0) - 0.25
end

function M.requestSpawn(player, id, point, air)
	if not M.canSpawn(player) or type(id) ~= "string" then
		return
	end
	local side = player:GetAttribute("Side")
	if not side then
		return
	end
	if id == "infantry" then
		id = "Custom"
	end
	local class = type(Defs[id]) == "table" and Defs[id].class
	if not class or not table.find(M.mode.classes, class) then
		return
	end
	if not Profile.owns(player, id) then
		Net.Event:FireClient(player, "Toast", "Unlock the " .. Defs[id].name .. " first.")
		return
	end
	if class == "boat" and not Builder.world.docks then
		Net.Event:FireClient(player, "Toast", "There is no water for boats on this map.")
		return
	end
	if M.mode.arena then
		respawnAt[player] = now() + 3
		player:SetAttribute("Stay", nil)
		player:SetAttribute("Choice", id) -- the next time the same again
		Infantry.spawn(player, M.arenaSpot(side), { kit = id, arena = true })
		return
	end
	local zone
	if type(point) == "string" and (class == "infantry" or class == "car" or class == "apc") then
		for _, z in M.zones do
			if z.id == point and z.owner == side then
				zone = z
			end
		end
	end
	if not M.makeRoom(player, side, class) then
		refuse(player, side, class)
		return
	end
	local front = point == "FRONT" and M.mode.forward == true and (class == "infantry" or class == "car" or class == "apc")
	respawnAt[player] = now() + 3
	if class == "infantry" then
		local spots = M.spots(side, "infantry")
		local cf = if zone then M.zoneSpot(zone, side) else front and M.front(side) or spots[math.random(#spots)]
		Infantry.spawn(player, cf, { kit = id })
		return
	end
	-- clean up this player's previous, empty vehicle, and abandoned ones of a limited class
	for _, rec in table.clone(Vehicles.list) do
		if not rec.dead and not rec.bot and not (rec.parked and rec.owner ~= player) and next(rec.crew) == nil and (rec.owner == player or (Config.LIMIT[class] and rec.team == side and rec.d.class == class and rec.emptySince and os.clock() - rec.emptySince > Config.ABANDONED)) then
			Vehicles.destroy(rec)
		end
	end
	local fly = class == "jet" and (M.mode.airStart or (air == true and M.mode.free))
	local rec
	if fly or zone or front then
		rec = M.spawnVehicle(id, side, M.dressed(player, id, { zone = zone, air = fly, front = front }))
	else
		rec = M.park(side, class, id, player)
	end
	if not rec then
		respawnAt[player] = 0
		Net.Event:FireClient(player, "Toast", "Every spawn pad is occupied. Try again in a moment.")
		return
	end
	rec.owner = player
	player:SetAttribute("Alive", true)
	if fly then -- already in the air
		Vehicles.enter(player, rec)
	else -- it stands there; get in with E
		rec.parked, rec.forPlayer, rec.forAt = true, player, os.clock()
		rec.model:SetAttribute("Parked", true)
		rec.model:SetAttribute("For", player.UserId)
		Infantry.spawn(player, M.beside(rec, side), {})
	end
	M.publishSlots()
end

-- flags ---------------------------------------------------------------------------
function M.stands(): { Vector3 }
	local out = {}
	for _, f in M.flags do
		table.insert(out, f.home)
	end
	return out
end
local function flagState(side, state, pos, by)
	local f = M.flags[side]
	f.state, f.pos, f.by = state, pos, by
	folder:SetAttribute("Flag" .. side, state)
	folder:SetAttribute("Flag" .. side .. "Pos", pos)
	folder:SetAttribute("Flag" .. side .. "By", if by then by.UserId else nil)
end

function M.dropFlag(player)
	for side, f in M.flags do
		if f.by == player then
			local p = f.pos
			local floor_ = if Builder.world.voxel then Builder.world.grid:floorAt(p) else nil
			flagState(side, "dropped", Vector3.new(p.X, floor_ or Builder.world:height(p.X, p.Z), p.Z), nil)
			f.droppedAt = os.clock()
			Net.Event:FireAllClients("Radio", "flag_dropped", side)
		end
	end
end

local function whereIs(player)
	if typeof(player) ~= "Instance" then -- a soldier without a player
		return if player.root.Parent and not player.dead then player.root.Position else nil, 0, nil
	end
	if not player:GetAttribute("Side") then
		return nil -- in the lobby
	end
	local rec = Vehicles.byPlayer[player]
	if rec and not rec.dead then
		return rec.root.Position, rec.root.AssemblyLinearVelocity.Magnitude, rec
	end
	local char = (player :: any).Character
	local root = char and char.PrimaryPart
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if root and hum and hum.Health > 0 then
		return root.Position, 0, nil
	end
	return nil
end
M.whereIs = whereIs

local function tickFlags()
	for _, side in SIDES do
		local f = M.flags[side]
		if f.state == "carried" then
			local pos = f.by and (f.by.Character or {}).Parent and whereIs(f.by)
			if not pos then
				M.dropFlag(f.by)
			else
				f.pos = pos
				folder:SetAttribute("Flag" .. side .. "Pos", pos)
				local home = M.flags[OTHER[side]]
				if home.state == "home" and (pos - home.home).Magnitude < (if M.mode.arena then 9 else 42) then
					M.score[OTHER[side]] += 1
					M.award(f.by, 400, "Flag captured")
					Profile.stat(f.by, "objectives")
					Net.Event:FireAllClients("Radio", "flag_captured", OTHER[side])
					Net.Event:FireAllClients("Captured", home.home, OTHER[side])
					flagState(side, "home", f.home, nil)
					publish()
				end
			end
		else
			if f.state == "dropped" and os.clock() - f.droppedAt > 40 then
				flagState(side, "home", f.home, nil)
			end
			local all = Players:GetPlayers() :: { any }
			for _, bot in if M.mode.arena then Weapons.soldiers else {} do
				table.insert(all, bot)
			end
			for _, p: any in all do
				local pos, speed, rec = whereIs(p)
				if pos and speed < 34 and not (rec and rec.d.class == "jet") and (pos - f.pos).Magnitude < (if M.mode.arena then 7 else 32) then
					if (if typeof(p) == "Instance" then p:GetAttribute("Side") else p.team) ~= side then
						flagState(side, "carried", pos, p)
						Net.Event:FireAllClients("Radio", "flag_taken", side)
						break
					elseif f.state == "dropped" then
						flagState(side, "home", f.home, nil)
						M.award(p, 100, "Flag returned")
						Net.Event:FireAllClients("Radio", "flag_returned", side)
						break
					end
				end
			end
		end
	end
end

-- sectors --------------------------------------------------------------------------
local function setOwner(z, owner)
	z.owner = owner
	z.node:SetAttribute("Owner", owner)
end

-- in Combined Arms a side may only push the sector next to ground it already holds
local function locked(z, side): boolean
	if not M.mode.frontline then
		return false
	end
	local prev = M.zones[z.index + (if side == "Volk" then -1 else 1)]
	return prev ~= nil and prev.owner ~= side
end

-- King of the Hill: the hill moves on, never to where it just was
local hillAt = 0
local function zoneNode(z, i: number)
	local node = Instance.new("Configuration")
	node.Name = z.id
	local rec = { id = z.id, name = z.name, cf = z.cf, radius = z.radius, index = i, progress = 0, owner = nil, node = node }
	node:SetAttribute("Index", i)
	node:SetAttribute("Title", z.name)
	node:SetAttribute("Position", z.cf.Position)
	node:SetAttribute("Radius", z.radius)
	node:SetAttribute("Progress", 0)
	node:SetAttribute("Hill", M.mode.hill ~= nil or nil)
	node.Parent = folder
	return rec
end
local function moveHill(first: boolean?)
	local old = M.zones[1]
	local list = {}
	for _, z in Builder.layout.zones do
		if (first and z.id == "C") or (not first and (not old or z.id ~= old.id)) then
			table.insert(list, z)
		end
	end
	if old then
		old.node:Destroy()
	end
	local z = list[math.random(#list)] or Builder.layout.zones[1]
	M.zones = { zoneNode(z, 1) }
	hillAt = now() + M.mode.hill
	folder:SetAttribute("HillUntil", hillAt)
	if not first then
		Net.Event:FireAllClients("Radio", "hill_moved", nil, z.name)
	end
end

local function tickZones(dt)
	if M.mode.hill and now() > hillAt then
		moveHill()
	end
	local paid = false
	for _, z in M.zones do
		local power = { Volk = 0, Sokol = 0 }
		local here = {}
		local c = z.cf.Position
		local function count(pos, side, player, reach)
			reach = z.radius * (reach or 1)
			local dx, dz = pos.X - c.X, pos.Z - c.Z
			if dx * dx + dz * dz < reach * reach and math.abs(pos.Y - c.Y) < (if M.mode.arena then 16 else 75) and not locked(z, side) then
				power[side] += 1
				if player then
					table.insert(here, player)
				end
			end
		end
		for _, rec in Vehicles.list do
			if not rec.dead and rec.d.class ~= "jet" and (rec.crew[1] or rec.bot) then
				count(rec.root.Position, rec.team, rec.crew[1], if rec.d.boat then 1.6 else 1) -- guns cover the shore
			end
		end
		for _, p in Players:GetPlayers() do
			if not Vehicles.byPlayer[p] then
				local pos = whereIs(p)
				if pos then
					count(pos, p:GetAttribute("Side"), p)
				end
			end
		end
		for _, bot in Weapons.soldiers do
			count(bot.root.Position, bot.team)
		end
		local net = power.Volk - power.Sokol
		local contested = power.Volk > 0 and power.Sokol > 0
		if net ~= 0 then
			local before = z.progress
			z.progress = math.clamp(before + math.sign(net) * (0.075 + 0.035 * math.min(math.abs(net) - 1, 3)) * (M.mode.capture or 1) * dt, -1, 1)
			if z.owner and math.sign(z.progress) ~= (if z.owner == "Volk" then 1 else -1) then
				Net.Event:FireAllClients("Radio", "sector_lost", z.owner, z.name)
				setOwner(z, nil)
			end
			local taker = if z.progress >= 1 then "Volk" elseif z.progress <= -1 then "Sokol" else nil
			if taker and z.owner ~= taker then
				setOwner(z, taker)
				Net.Event:FireAllClients("Radio", "sector_taken", taker, z.name)
				Net.Event:FireAllClients("Captured", z.cf.Position, taker)
				for _, p in here do
					if p:GetAttribute("Side") == taker then
						M.award(p, 200, if M.mode.hill then "Hill taken" else "Sector " .. z.id .. " captured")
						Profile.stat(p, "objectives")
					end
				end
			end
		end
		z.node:SetAttribute("Progress", math.floor(z.progress * 100) / 100)
		z.node:SetAttribute("Contested", contested)
		if M.mode.hold and z.owner and not contested then -- held ground pays
			M.score[z.owner] += M.mode.hold * dt
			paid = true
			z.paid = (z.paid or 0) + dt
			if z.paid >= 10 then
				z.paid = 0
				for _, p in here do
					if p:GetAttribute("Side") == z.owner then
						M.award(p, 25, "Holding " .. z.name)
					end
				end
			end
		end
	end
	if paid then
		publish()
	end
	if M.mode.bleed and M.mode.bleed > 0 and M.mode.tickets then
		local held = { Volk = 0, Sokol = 0 }
		for _, z in M.zones do
			if z.owner then
				held[z.owner] += 1
			end
		end
		local diff = held.Volk - held.Sokol
		if diff ~= 0 then
			M.score[if diff > 0 then "Sokol" else "Volk"] -= M.mode.bleed * math.abs(diff) * dt * 0.22
			publish()
		end
	end
end

function Siege.onDestroyed(c, killer)
	local kp = killer and killer.player
	if kp and kp.Parent then
		M.award(kp, 350, "Generator destroyed")
		Profile.stat(kp, "objectives")
	end
	for _, p in Players:GetPlayers() do -- and whoever stands close by
		local pos = p ~= kp and p:GetAttribute("Side") ~= c.team and M.whereIs(p)
		if pos and (pos - c.at).Magnitude < 160 then
			M.award(p, 120, "Generator destroyed")
		end
	end
end
function Streaks.shotDown(player)
	M.award(player, 150, "Gunship shot down")
end

-- 10 Hz
function M.tick(dt)
	if not M.live then
		return
	end
	if #M.zones > 0 then
		tickZones(dt)
	end
	if M.mode.flags then
		tickFlags()
	end
	if M.mode.siege then
		for _, s in SIDES do
			M.score[s] = Siege.share(s)
		end
		publish()
	end
	if M.mode.arena then
		M.care(dt)
	end
	if M.mode.legs and now() > (folder:GetAttribute("LegEndsAt") or 1e18) then
		M.nextLeg()
	end
	Streaks.tick(dt)
	Weather.tick(M.mapId)
end

-- Block maps: wounds heal out of the fire, lava burns, whoever fell out of the world is lost, and
-- the dead come back by themselves (unless they are busy with their weapons: Stay).
local wounds = setmetatable({}, { __mode = "k" }) :: any
function M.care(dt: number)
	local g = Builder.world.grid
	local function heal(hum, root)
		local w = wounds[hum]
		if not w then
			w = { was = hum.Health, at = 0 }
			wounds[hum] = w
		end
		if hum.Health < w.was - 0.5 then
			w.at = os.clock()
		elseif hum.Health < hum.MaxHealth and os.clock() - w.at > Block.REGEN_WAIT then
			hum.Health = math.min(hum.MaxHealth, hum.Health + Block.REGEN * dt)
		end
		w.was = hum.Health
		if root.Position.Y < g.at.Y - 30 then
			hum.Health = 0
		end
	end
	for _, p in Players:GetPlayers() do
		if not p:GetAttribute("Side") then
			continue
		end
		local char = p.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if p:GetAttribute("Alive") then
			if hum and hum.Health > 0 and char.PrimaryPart then
				heal(hum, char.PrimaryPart)
			end
		elseif not p:GetAttribute("Stay") and M.canSpawn(p) then
			task.spawn(M.requestSpawn, p, p:GetAttribute("Choice") or "infantry")
		end
	end
	for _, bot in Weapons.soldiers do
		if bot.hum.Health > 0 and bot.root.Parent then
			heal(bot.hum, bot.root)
		end
	end
end
-- the player looks at his weapons, or closed them again
function M.stay(player, on)
	player:SetAttribute("Stay", if on == true then true else nil)
end

local function leader(): string
	if M.mode.solo then
		return first() or "Draw"
	elseif M.mode.legs then
		return if M.wins.Volk > M.wins.Sokol then "Volk" elseif M.wins.Sokol > M.wins.Volk then "Sokol" else "Draw"
	end
	return if M.score.Volk > M.score.Sokol then "Volk" elseif M.score.Sokol > M.score.Volk then "Sokol" else "Draw"
end

-- how many of a side are on their feet
function M.standing(side: string): number
	local n = 0
	for _, p in Players:GetPlayers() do
		n += if p:GetAttribute("Side") == side and p:GetAttribute("Alive") then 1 else 0
	end
	for _, bot in Weapons.soldiers do
		n += if bot.team == side then 1 else 0
	end
	return n
end

local function winner(): string?
	local mode = M.mode
	if mode.free then
		return nil
	end
	if mode.solo then
		local best, top = first()
		if best and top.n >= mode.target then
			return best
		end
	elseif mode.lives then
		for _, s in SIDES do
			if M.score[s] <= 0 and M.standing(s) == 0 then
				return OTHER[s]
			end
		end
	elseif mode.legs then
		for _, s in SIDES do
			if M.wins[s] >= mode.wins then
				return s
			end
		end
	end
	for _, s in SIDES do
		if mode.lives or mode.solo then
			break
		elseif mode.tickets and M.score[s] <= 0 then
			return OTHER[s]
		elseif mode.target and M.score[s] >= mode.target then
			return s
		end
	end
	if now() > folder:GetAttribute("EndsAt") then
		return leader()
	end
	return nil
end

-- flow -----------------------------------------------------------------------------
local function everyoneOut()
	for _, p in Players:GetPlayers() do
		if not p:GetAttribute("Side") then
			continue -- waiting in the lobby
		end
		Vehicles.leave(p)
		Infantry.remove(p)
		p:SetAttribute("Alive", false)
		p:SetAttribute("RespawnAt", nil)
		p:SetAttribute("Out", nil)
		respawnAt[p] = 0
		focusHome(p)
	end
	for _, rec in table.clone(Vehicles.list) do
		Vehicles.destroy(rec)
	end
	Weapons.clear()
end

-- sectors or the hill, as the rules want them
function M.objectives(layout)
	local mode = M.mode
	for _, z in M.zones do
		z.node:Destroy()
	end
	M.zones = {}
	folder:SetAttribute("HillUntil", nil)
	if mode.hill then
		moveHill(true)
	elseif mode.zones then
		local list = {}
		for _, z in layout.zones do
			if not mode.pick or table.find(mode.pick, z.id) then
				table.insert(list, z)
			end
		end
		if mode.frontline then
			table.sort(list, function(a, b)
				return a.cf.Z > b.cf.Z
			end)
		end
		for i, z in list do
			local rec = zoneNode(z, i)
			M.zones[i] = rec
			if mode.frontline and i ~= math.ceil(#list / 2) then
				local side = if i < #list / 2 then "Volk" else "Sokol"
				rec.progress = if side == "Volk" then 1 else -1
				setOwner(rec, side)
			end
			rec.node:SetAttribute("Progress", rec.progress)
		end
	end
end

-- Rotation: the round is over. Count it, and go on with other rules on the same ground.
function M.nextLeg()
	local a, b = M.score.Volk, M.score.Sokol
	local won = if a > b then "Volk" elseif b > a then "Sokol" else nil
	if won then
		M.wins[won] += 1
		folder:SetAttribute("Wins" .. won, M.wins[won])
		for _, p in Players:GetPlayers() do
			if p:GetAttribute("Side") == won and ((p:GetAttribute("Score") :: any) or 0) > 0 then
				M.award(p, 100, "Round won")
			end
		end
	end
	if won and M.wins[won] >= M.mode.wins then
		folder:SetAttribute("LegEndsAt", nil)
		return
	end
	M.leg += 1
	M.setLeg()
	Net.Event:FireAllClients("Leg", won, M.leg, M.mode.part, M.mode.goal)
end
function M.setLeg()
	M.mode = Modes.on(M.mode.id, M.mapId, M.leg)
	folder:SetAttribute("Leg", M.leg)
	folder:SetAttribute("LegEndsAt", now() + M.mode.leg)
	M.score.Volk, M.score.Sokol = 0, 0
	M.objectives(Builder.layout)
	publish()
end

-- same: the theatre is standing and undamaged, only the rules change
function M.load(modeId: string, mapId: string, same: boolean?)
	M.mode, M.mapId = Modes.on(modeId, mapId), mapId
	M.leg = if M.mode.legs then 1 else nil
	M.wins.Volk, M.wins.Sokol = 0, 0
	table.clear(M.solo)
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("ModePick") ~= modeId and p:GetAttribute("Side") then
			p:SetAttribute("ModePick", nil)
		end
	end
	folder:SetAttribute("NextMode", nil)
	switchTo = nil
	phase("Loading", 60)
	folder:SetAttribute("Progress", 0)
	folder:SetAttribute("Mode", modeId)
	folder:SetAttribute("Map", mapId)
	for _, k in { "Winner", "WinnerName", "TopSide", "TopName", "TopScore", "Leg", "LegEndsAt" } do
		folder:SetAttribute(k, nil)
	end
	folder:SetAttribute("WinsVolk", 0)
	folder:SetAttribute("WinsSokol", 0)
	everyoneOut()
	for _, p in Players:GetPlayers() do -- a team, or a side of his own
		local corner = p:GetAttribute("Corner")
		if corner then
			p:SetAttribute("Side", if M.mode.solo then "Solo_" .. p.UserId else corner)
			if M.mode.solo then
				M.enlist("Solo_" .. p.UserId, p.DisplayName)
			end
		end
	end
	table.clear(bays)
	for _, z in M.zones do
		z.node:Destroy()
	end
	M.zones, M.flags = {}, {}
	local w, layout = Builder.world, Builder.layout
	if not same then
		Destruction.reset()
		Weather.start(folder, mapId)
		w, layout = Builder.build(mapId, function(f)
			folder:SetAttribute("Progress", math.floor(f * 100) / 100)
		end)
	end
	for _, b in w.def.bases do
		homes[b.team].Position = Vector3.new(b.x, b.y + 12, b.z + (if w.voxel then 0 else b.dir * 200))
	end
	local mode = M.mode
	Streaks.reset()
	Siege.clear()
	M.objectives(layout)
	for _, s in SIDES do
		folder:SetAttribute("Flag" .. s, nil)
		M.score[s] = mode.tickets or 0
	end
	if mode.flags then
		for i, s in SIDES do
			local best
			for _, z in layout.zones do
				if not best or (if i == 1 then z.cf.Z > best.cf.Z else z.cf.Z < best.cf.Z) then
					best = z
				end
			end
			local p = best.cf.Position + Vector3.new(0, 0, if i == 1 then 24 else -24)
			p = if layout.flags then layout.flags[s] else Vector3.new(p.X, w:height(p.X, p.Z), p.Z)
			M.flags[s] = { home = p, pos = p }
			flagState(s, "home", p, nil)
		end
	end
	if mode.siege then
		local places = { Volk = {}, Sokol = {} }
		for i, s in SIDES do
			local home = if i == 1 then 1 else -1
			local own = {}
			for _, z in layout.zones do
				if z.cf.Z * home > 220 then
					table.insert(own, z.cf.Position)
				end
			end
			table.sort(own, function(a, b)
				return a.X < b.X
			end)
			local a, b = own[1] or Vector3.new(-400, 0, home * 700), own[2] or Vector3.new(400, 0, home * 700)
			for _, q in { a, b, (a + b) / 2 } do
				local z = q.Z + home * 60
				local at = M.clearing(q.X, z, 220, Vector3.new(22, 14, 22)) or M.clearing(q.X, z, 520, Vector3.new(18, 10, 18)) or Vector3.new(q.X, w:height(q.X, z), z)
				table.insert(places[s], at)
			end
		end
		Siege.start(folder, places)
	end
	resetStats()
	publish()
	workspace.Gravity = if w.voxel then Block.GRAVITY else Config.GRAVITY
	if M.onLoad then
		M.onLoad(w, layout, mode)
	end
	startedAt = now()
	if mode.legs then
		M.setLeg()
	end
	local wait = if w.voxel and not mode.free then Config.COUNTDOWN else 0
	Weapons.quiet = now() + wait -- nobody fires or walks until then
	folder:SetAttribute("StartsAt", now() + wait)
	phase("Live", if mode.free then 1e7 else (mode.time or Config.ROUND_TIME) + wait)
	Net.Event:FireAllClients("Radio", "start", mode.name, Maps[mapId].name)
end

-- a theatre for this mode, a new one if there is a choice
function M.otherMap(modeId: string): string
	local list = {}
	for _, id in Modes[modeId].maps do
		if id ~= M.mapId then
			table.insert(list, id)
		end
	end
	if Modes[modeId].block and math.random() < 0.6 then -- the block maps a little more often
		for i = #list, 1, -1 do
			if not Maps[list[i]].voxel then
				table.remove(list, i)
			end
		end
	end
	return if #list > 0 then list[math.random(#list)] else M.mapId
end

-- After a battle everybody votes twice: first for the next mode, then for one of its maps.
local CHOICES = 4
local function ballot(ids: { string }, first: string?, not_: string?): { string }
	local list = {}
	if first then
		table.insert(list, first)
	end
	local pool = table.clone(ids)
	while #list < CHOICES and #pool > 0 do
		local id = table.remove(pool, math.random(#pool)) :: string
		if id ~= not_ and not table.find(list, id) then
			table.insert(list, id)
		end
	end
	return list
end
local function vote(): (string, string)
	-- what the lobby is asking for is always on the list
	local most, asked = 0, nil
	for _, id in Modes.ORDER do
		local n = folder:GetAttribute("Pick" .. id) or 0
		if n > most then
			most, asked = n, id
		end
	end
	for _, what in { "Mode", "Map" } do
		for i = 1, CHOICES do
			folder:SetAttribute(what .. "Option" .. i, nil)
			folder:SetAttribute(what .. "Votes" .. i, 0)
		end
		folder:SetAttribute("Voted" .. what, nil)
	end
	for _, p in Players:GetPlayers() do
		p:SetAttribute("VoteMode", nil)
		p:SetAttribute("VoteMap", nil)
	end
	local function count(what: string): { number }
		local n = table.create(CHOICES, 0)
		for _, p in Players:GetPlayers() do
			local v = p:GetAttribute("Vote" .. what)
			if v and n[v] then
				n[v] += 1
			end
		end
		for i = 1, CHOICES do
			folder:SetAttribute(what .. "Votes" .. i, n[i])
		end
		return n
	end
	local function ask(what: string, list: { string }): string
		for i = 1, CHOICES do
			folder:SetAttribute(what .. "Option" .. i, list[i])
		end
		phase("Vote", Config.INTERMISSION / 2)
		while now() < folder:GetAttribute("EndsAt") and not forced do
			count(what)
			task.wait(0.4)
		end
		local n = count(what)
		local best, top = {}, -1
		for i, id in list do
			if n[i] > top then
				best, top = { id }, n[i]
			elseif n[i] == top then
				table.insert(best, id)
			end
		end
		local id = best[math.random(#best)]
		folder:SetAttribute("Voted" .. what, id)
		return id
	end
	local modeId = ask("Mode", ballot(Modes.ORDER, asked, if asked == M.mode.id then nil else M.mode.id))
	local mapId = ask("Map", ballot(Modes[modeId].maps, nil, M.mapId))
	return modeId, mapId
end
function M.castVote(player, what, i)
	if folder:GetAttribute("Phase") == "Vote" and (what == "Mode" or what == "Map") and type(i) == "number" and folder:GetAttribute(what .. "Option" .. tostring(i)) then
		player:SetAttribute("Vote" .. what, i)
	end
end

-- the table on the end screen, bots included: "name;side;score;kills;deaths|..."
function M.ranks()
	local list = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Side") then
			table.insert(list, { string.gsub(p.DisplayName, "[;|]", " "), p:GetAttribute("Side"), p:GetAttribute("Score") or 0, p:GetAttribute("Kills") or 0, p:GetAttribute("Deaths") or 0 })
		end
	end
	for _, e in M.roll and M.roll() or {} do
		table.insert(list, e)
	end
	table.sort(list, function(a, b)
		return if M.mode.solo and a[4] ~= b[4] then a[4] > b[4] else a[3] > b[3]
	end)
	local out = {}
	for i = 1, math.min(#list, 24) do
		local e = list[i]
		out[i] = string.format("%s;%s;%d;%d;%d", e[1], e[2], e[3], e[4], e[5])
	end
	folder:SetAttribute("Ranks", table.concat(out, "|"))
end
M.roll = nil :: any -- the bots of this battle, as rows (Squad)

-- everyone who took part is paid at the end of a battle
function M.payday(win)
	if M.mode.free or now() - startedAt < (if M.mode.arena then 60 else 120) then
		return
	end
	for _, p in Players:GetPlayers() do
		local side = p:GetAttribute("Side")
		if side and ((p:GetAttribute("Score") :: any) or 0) > 0 then
			local n = Profile.earn(p, if side == win then Shop.WIN else Shop.LOSS)
			Profile.xp(p, Progress.MATCH + (if side == win then Progress.WIN else 0))
			Profile.stat(p, "battles")
			if side == win then
				Profile.stat(p, "wins")
			end
			Net.Event:FireClient(p, "Toast", (if side == win then "Victory bonus: " else "Battle bonus: ") .. n .. " credits")
			Net.Event:FireClient(p, "Summary", Profile.summary(p, side == win))
		end
	end
end

function M.run(alone: string?)
	local modeId, mapId = Config.FIRST[1], Config.FIRST[2]
	if Matchmaker.role == "battle" then
		local mode, map = Matchmaker.order()
		if mode and map then
			modeId, mapId = mode, map
		end
	elseif alone then
		modeId = alone
		mapId = M.otherMap(modeId)
	elseif game.PrivateServerId ~= "" then
		modeId, mapId = "FreeRoam", "Airbase" -- private servers open in the sandbox
	end
	local same = false
	while true do
		if forced then
			modeId, mapId, same = forced[1], forced[2], false
			forced = nil
			for _, p in Players:GetPlayers() do -- the host has decided
				p:SetAttribute("ModePick", nil)
			end
		end
		M.load(modeId, mapId, same)
		same = false
		local win, change
		repeat
			task.wait(0.5)
			win, change = winner(), M.tally()
		until win or forced or skipVote or change
		if change and not (win or forced or skipVote) then
			M.payday(leader())
			-- a field nobody has touched yet can stay as it is
			same = table.find(Modes[change].maps, mapId) ~= nil and not Destruction.touched
			modeId, mapId = change, if same then mapId else M.otherMap(change)
		elseif not forced then
			win = win or leader()
			M.payday(win)
			win = win or if M.mode.free then "Draw" else leader()
			folder:SetAttribute("Winner", win)
			folder:SetAttribute("WinnerName", M.solo[win] and M.solo[win].name)
			M.ranks()
			phase("End", 14)
			task.wait(14)
			skipVote = false
			modeId, mapId = vote()
		end
	end
end

-- private-server controls ------------------------------------------------------------
function M.admin(player, key, a, b)
	if not M.isAdmin(player) then
		return
	end
	if key == "Shop" then -- look for new products now instead of at the next round of the clock
		task.spawn(function()
			local n = Store.search()
			Net.Event:FireClient(player, "Toast", string.format("Robux shop: %d of %d items are on sale.", n, #Shop.ITEMS))
		end)
		return
	end
	if key == "Match" and Modes[a] and Maps[b] and type(Modes[a]) == "table" and Modes[a].classes and table.find(Modes[a].maps, b) then
		forced = { a, b }
	elseif key == "Weather" and table.find(Weather.KINDS, a) then
		Weather.set(a, true)
	elseif key == "Clock" and type(a) == "number" and a == a then
		Weather.clock(math.clamp(a, 0, 24), if b == true then 0 else nil)
	elseif key == "Bots" and type(a) == "number" and a == a then
		folder:SetAttribute("Bots", math.clamp(math.floor(a), 0, 12))
	elseif key == "EndRound" then
		skipVote = true
	end
end

-- How strong the machines on the field should be: bots pick around the average tier the
-- humans are using, so beginners in free vehicles do not meet a sky full of Su-57s.
function M.battleTier(): number
	local sum, n = 0, 0
	for _, p in Players:GetPlayers() do
		local rec = Vehicles.byPlayer[p]
		if rec then
			sum += rec.d.tier
			n += 1
		end
	end
	return if n > 0 then sum / n else 2
end

-- Somebody who counts as in the battle but is neither in a vehicle nor on their feet (Roblox
-- could not load the character, say) goes back to the deploy screen instead of waiting for ever.
local nowhere = {}
function M.unstick()
	for _, p in Players:GetPlayers() do
		local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if M.live and p:GetAttribute("Side") and p:GetAttribute("Alive") and not Vehicles.byPlayer[p] and not (hum and hum.Health > 0) then
			nowhere[p] = (nowhere[p] or 0) + 1
			if nowhere[p] > 12 then
				nowhere[p] = nil
				p:SetAttribute("Alive", false)
				respawnAt[p] = 0
				focusHome(p)
			end
		else
			nowhere[p] = nil
		end
	end
end

-- 1 Hz housekeeping
local minute = 0
function M.second(dt)
	if Matchmaker.role == "lobby" then
		Lobby.text(folder)
		return
	end
	M.rebalance(dt)
	M.stock()
	M.publishSlots()
	M.unstick()
	if M.live then
		M.ranks() -- the scoreboard
	end
	minute += dt
	if minute >= 60 then
		minute = 0
		if M.live and not M.mode.free then
			for _, p in Players:GetPlayers() do
				if p:GetAttribute("Side") and p:GetAttribute("Alive") then
					Profile.earn(p, Shop.MINUTE)
					Profile.stat(p, "minutes")
				end
			end
		end
	end
end

function M.start()
	Lobby.build(Matchmaker.role == "lobby")
	Profile.start()
	Matchmaker.start(folder, function()
		return M.mode.id
	end)
	for _, p in Players:GetPlayers() do
		task.spawn(joined, p)
	end
	Players.PlayerAdded:Connect(joined)
	Players.PlayerRemoving:Connect(function(p)
		M.dropFlag(p)
		respawnAt[p] = nil
		joinedAt[p] = nil
		if Matchmaker.role == "lobby" then
			Matchmaker.gone(p)
		end
	end)
	if Matchmaker.role == "lobby" then
		folder:SetAttribute("Phase", "Lobby")
		Matchmaker.onAlone = function(mode)
			Net.Event:FireAllClients("Toast", "Battle servers cannot be reached, so the battle starts right here.")
			task.spawn(M.run, mode)
		end
	else
		task.spawn(M.run)
	end
end

return M
