--!nonstrict
-- STEEL HORIZON server entry point.
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Rig = require(Shared.Physics.Rig)

Players.CharacterAutoLoads = false
workspace.Gravity = Config.GRAVITY

for _, g in { "Vehicle", "World", "Projectile", "Character", "Debris", "Grenade" } do
	pcall(PhysicsService.RegisterCollisionGroup, PhysicsService, g)
end
PhysicsService:CollisionGroupSetCollidable("Debris", "Vehicle", false)
PhysicsService:CollisionGroupSetCollidable("Debris", "Character", false)
PhysicsService:CollisionGroupSetCollidable("Debris", "Projectile", false)
PhysicsService:CollisionGroupSetCollidable("Debris", "Grenade", false)
PhysicsService:CollisionGroupSetCollidable("Grenade", "Projectile", false)
PhysicsService:CollisionGroupSetCollidable("Grenade", "Character", false)

local Services = script.Parent
local Destruction = require(Services.Destruction)
local Damage = require(Services.Damage)
local Vehicles = require(Services.VehicleService)
local Weapons = require(Services.WeaponService)
local Infantry = require(Services.Infantry)
local Match = require(Services.MatchService)
local Profile = require(Services.Profile)
local Bots = require(Services.BotService)
local Builder = require(Services.MapBuilder)
local Works = require(Services.Works)
local Streaks = require(Services.Streaks)
local Turrets = require(Services.Turrets)
local Guard = require(Services.Guard)
local Squad = require(Services.Squad)
local Boards = require(Services.Boards)
local Lobby = require(Services.Lobby)
function Match.botKill(name, side)
	Squad.credit(name, side, true)
end
Streaks.nearestFoot, Turrets.nearestFoot = Squad.nearestFoot, Squad.nearestFoot

function Match.onLoad(...)
	Works.reset()
	Bots.reset(...)
end

-- requests -----------------------------------------------------------------------
local budget = {}
local handlers = {}
function handlers.Spawn(player, id, point, air)
	Match.requestSpawn(player, id, point, air)
end
function handlers.Exit(player)
	local rec = Vehicles.byPlayer[player]
	if not rec or not Builder.world then
		return
	end
	if rec.dead or rec.out then -- nobody walks away from this one: straight to the deploy screen
		if not rec.dead or os.clock() - (rec.killedAt or 0) > 0.8 then
			Vehicles.crewLost(player, rec)
		end
		return
	end
	local p = rec.root.Position
	if rec.d.air and rec.crew[1] == player and Vehicles.culprit(rec) and p.Y > Builder.world:height(p.X, p.Z) + 34 then
		Vehicles.down(rec, Vehicles.culprit(rec), "Bail-out") -- leaving a shot-up aircraft gives it to the enemy
	end
	Vehicles.leave(player)
	player.ReplicationFocus = rec.root -- until the soldier stands there
	Infantry.bail(player, rec, Builder.world)
end
-- one key: put out the fire, else start or stop field repairs
function handlers.Repair(player)
	local rec = Vehicles.byPlayer[player]
	if rec and rec.crew[1] == player and not rec.dead then
		if rec.fire then
			if not Damage.extinguish(rec) and rec.ext <= 0 then
				Net.Event:FireClient(player, "Toast", "No fire extinguisher left.")
			end
			return
		end
		local why = Damage.repair(rec)
		if why then
			Net.Event:FireClient(player, "Toast", why)
		end
	end
end
function handlers.Enter(player, id)
	local rec = type(id) == "number" and Vehicles.list[id]
	local char = player.Character
	local root = char and char.PrimaryPart
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if rec and root and hum and hum.Health > 0 and (root.Position - rec.root.Position).Magnitude < Rig.reach(rec.type, rec.d) + 4 and rec.root.AssemblyLinearVelocity.Magnitude < 25 then
		Match.board(player, rec)
	end
end
function handlers.Seat(player)
	-- slide into the driver's seat if it is free
	local rec = Vehicles.byPlayer[player]
	if rec and not rec.crew[1] and not rec.bot and not rec.dead then
		if not Profile.owns(player, rec.type) then
			Net.Event:FireClient(player, "Toast", "Unlock the " .. rec.d.name .. " to drive it yourself.")
			return
		end
		Vehicles.leave(player)
		Vehicles.enter(player, rec)
	end
end
function handlers.Redeploy(player)
	if not player:GetAttribute("Side") then
		return
	end
	local rec = Vehicles.byPlayer[player]
	if rec then
		Vehicles.leave(player)
		if next(rec.crew) == nil and not rec.bot then -- nobody else is still aboard
			Vehicles.destroy(rec)
		end
	end
	Match.dropFlag(player)
	Infantry.remove(player)
	player:SetAttribute("Alive", false)
	player:SetAttribute("RespawnAt", workspace:GetServerTimeNow() + 2)
	Match.focusHome(player, 0)
end
-- out of the battle altogether, wherever he is
function handlers.Quit(player)
	handlers.Redeploy(player)
	Match.toLobby(player)
end
function handlers.Stay(player, on)
	Match.stay(player, on)
end
function handlers.Vote(player, what, i)
	Match.castVote(player, what, i)
end
handlers.Daily, handlers.Boards = Profile.claim, Boards.ask
function handlers.Streak(player, id, at)
	Streaks.call(player, id, at)
end
function handlers.Gear(player, key)
	Profile.gear(player, key)
end
function handlers.Loadout(player, raw)
	Profile.setLoadout(player, raw)
end
function handlers.Upgrade(player, id, what)
	Profile.upgrade(player, id, what)
end
function handlers.Prefs(player, raw)
	Profile.setPrefs(player, raw)
end
function handlers.Mode(player, id)
	Match.chooseMode(player, id)
end
function handlers.Team(player, side)
	Match.chooseTeam(player, side)
end
function handlers.Lobby(player)
	Match.toLobby(player)
end
function handlers.Buy(player, id)
	Profile.buy(player, id)
end
function handlers.Order(player, kind, id)
	Profile.order(player, kind, id)
end
function handlers.Admin(player, key, a, b)
	Match.admin(player, key, a, b)
end
function handlers.Sync(player)
	Net.Event:FireClient(player, "Felled", Destruction.snapshot())
	Profile.push(player)
end
handlers.Ram = function(player, parts, crackPart, crack)
	local rec = Vehicles.byPlayer[player]
	if rec and rec.crew[1] == player then
		Vehicles.ram(rec, parts, crackPart, crack)
	end
end
handlers.Build, handlers.Unbuild, handlers.Hammer = Works.build, Works.unbuild, Works.hammer
for _, op in { "Launch", "Flares", "Guide", "Reload", "Halt", "Throw", "Hold", "Low", "Melee", "Emote" } do
	handlers[op] = function(player, ...)
		Weapons.action(player, op, ...)
	end
end

Net.Action.OnServerEvent:Connect(function(player, op, ...)
	local b = budget[player]
	if not b then
		b = { 60, os.clock() }
		budget[player] = b
	end
	local t = os.clock()
	b[1] = math.min(60, b[1] + (t - b[2]) * 40)
	b[2] = t
	if b[1] < 1 then
		return
	end
	b[1] -= 1
	local h = type(op) == "string" and handlers[op]
	if h then
		h(player, ...)
	end
end)
Players.PlayerRemoving:Connect(function(p)
	budget[p] = nil
end)

-- loops -----------------------------------------------------------------------------
local t10, t20, t1, tSlow = 0, 0, 0, 0
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	tSlow += dt
	if tSlow >= 1 then
		Match.second(tSlow)
		tSlow = 0
	end
	if not Match.live then
		return
	end
	Bots.step(dt)
	Weapons.step(dt)
	Destruction.flush()
	Guard.step(dt)
	t10 += dt
	t20 += dt
	t1 += dt
	if t10 >= 0.1 then
		Vehicles.tick(t10, Builder.world, Builder.world.def.bases)
		Match.tick(t10)
		Works.tick(t10)
		t10 = 0
	end
	if t20 >= 1 / Config.NET_HZ then
		t20 = 0
		Vehicles.broadcast()
		Weapons.broadcast()
	end
	if t1 >= 1 then
		Bots.populate(t1)
		Works.second(t1)
		t1 = 0
	end
end)

Match.start()
Boards.onRead = Lobby.best
Boards.start()
