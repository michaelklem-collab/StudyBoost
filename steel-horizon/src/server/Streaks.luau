--!nonstrict
-- Killstreaks: counts eliminations in a row, hands out the rewards and carries them out. The
-- bombs, shells and rounds are the same ones everything else uses, so they break buildings and
-- are seen by everybody.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Defs = require(Shared.Defs.Streaks)
local WDefs = require(Shared.Defs.Weapons) :: any
local Net = require(Shared.Net)
local Builder = require(script.Parent.MapBuilder)
local Vehicles = require(script.Parent.VehicleService)
local Weapons = require(script.Parent.WeaponService)
local Profile = require(script.Parent.Profile)
local K = {}
K.folder = nil :: any -- ReplicatedStorage.Match
K.live = nil :: any -- () -> is a battle running
local state = {} -- [player] = {n, has = {[id] = true}, cool = {[id] = server time}}
local round = 0 -- strikes of an earlier battle do not fall into the next one
local gunship = {} -- [side] = its thing

local BOMB = table.clone(WDefs.Mine)
BOMB.name, BOMB.blast, BOMB.blastDmg, BOMB.id = "Airstrike", 27, 240, "Mine"
local SHELL = table.clone(BOMB)
SHELL.name, SHELL.blast, SHELL.blastDmg = "Artillery barrage", 24, 210
local GUN = table.clone(WDefs.A272 or WDefs.AK74)
GUN.name, GUN.dmg, GUN.pen, GUN.blast, GUN.blastDmg, GUN.spread, GUN.rpm = "Gunship", 26, 40, 7, 22, 0.012, 300
local CANNON = table.clone(WDefs.MGL)
CANNON.name, CANNON.dmg, CANNON.pen, CANNON.blast, CANNON.blastDmg, CANNON.speed, CANNON.gravity, CANNON.spread = "Gunship", 260, 220, 18, 150, 620, 0.3, 0.004

local function now(): number
	return workspace:GetServerTimeNow()
end
local function of(player)
	local s = state[player]
	if not s then
		s = { n = 0, has = {}, cool = {} }
		state[player] = s
	end
	return s
end
local function show(player)
	local s = of(player)
	local list = {}
	for _, d in Defs.LIST do
		if s.has[d.id] then
			table.insert(list, d.id)
		end
	end
	player:SetAttribute("Streak", s.n)
	player:SetAttribute("Rewards", table.concat(list, ","))
	for _, d in Defs.LIST do
		player:SetAttribute("Cool" .. d.id, s.cool[d.id])
	end
end

-- one more without dying; returns the count
function K.count(player): number
	local s = of(player)
	s.n += 1
	Profile.stat(player, "best", s.n)
	for _, d in Defs.LIST do
		-- after the last one the ladder starts again
		if (s.n - 1) % Defs.LIST[#Defs.LIST].at + 1 == d.at then
			s.has[d.id] = true
			Net.Event:FireClient(player, "Reward", d.id)
		end
	end
	show(player)
	return s.n
end
function K.died(player)
	of(player).n = 0
	show(player)
end
function K.reset()
	round += 1
	for side, g in gunship do
		Weapons.forget(g)
		g.part:Destroy()
		gunship[side] = nil
	end
	table.clear(state)
	for _, p in Players:GetPlayers() do
		show(p)
	end
	if K.folder then
		K.folder:SetAttribute("ReconVolk", nil)
		K.folder:SetAttribute("ReconSokol", nil)
	end
end

local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
rays.CollisionGroup = "Projectile"
rays.IgnoreWater = false
-- the first thing a shell falling at (x, z) meets
local function surface(x: number, z: number, from: number): Vector3
	rays.FilterDescendantsInstances = {}
	local hit = workspace:Raycast(Vector3.new(x, from, z), Vector3.new(0, -900, 0), rays)
	return if hit then hit.Position else Vector3.new(x, math.max(Builder.world:height(x, z), Builder.world.sea), z)
end

local DO = {}
function DO.Recon(side, _, d)
	K.folder:SetAttribute("Recon" .. side, now() + d.time)
end

function DO.Airstrike(side, at: Vector3, _, killer, dir: Vector3)
	local mine = round
	for i = -4, 4 do
		task.delay(3.4 + (i + 4) * 0.13, function()
			if mine == round and K.live() then
				local p = at + dir * i * 21 + Vector3.new(math.random(-5, 5), 0, math.random(-5, 5))
				Weapons.explode(surface(p.X, p.Z, at.Y + 260), BOMB, killer, Vector3.yAxis)
			end
		end)
	end
	_ = side
end

function DO.Barrage(_, at: Vector3, _, killer)
	local mine = round
	for i = 1, 30 do
		task.delay(3 + i * 0.4 + math.random() * 0.2, function()
			if mine == round and K.live() then
				local a, r = math.random() * math.pi * 2, math.sqrt(math.random()) * 80
				Weapons.explode(surface(at.X + math.cos(a) * r, at.Z + math.sin(a) * r, at.Y + 260), SHELL, killer, Vector3.yAxis)
			end
		end)
	end
end

function DO.Gunship(side, at: Vector3, d, killer, _, player)
	local part = Instance.new("Part")
	part.Name = "Gunship"
	part.Anchored, part.CanCollide, part.CanTouch, part.Transparency = true, false, false, 1
	part.CollisionGroup = "Vehicle"
	part.Size = Vector3.new(14, 13, 42)
	part.CFrame = Defs.orbit(at, 0)
	part.Parent = workspace
	local g = { team = side, part = part, reach = 14, hp = 1500, dead = false, at = at, t = 0, gun = 0, cannon = 4, killer = killer, owner = player, time = d.time }
	function g:hit(damage: number, by)
		if self.dead then
			return 0
		end
		self.hp -= damage
		if self.hp <= 0 then
			self.dead = true
			Net.Event:FireAllClients("GunshipDown", side, self.part.Position, self.part.CFrame.LookVector * 55)
			if K.shotDown and by and by.player then
				K.shotDown(by.player)
			end
			task.defer(K.dismiss, side)
		end
		return damage
	end
	gunship[side] = g
	Weapons.thing(g, { part })
end
K.shotDown = nil :: any -- (player)
function K.dismiss(side)
	local g = gunship[side]
	if g then
		gunship[side] = nil
		Weapons.forget(g)
		g.part:Destroy()
	end
end

local function sees(from: Vector3, target, own): boolean
	rays.FilterDescendantsInstances = { own, target.model }
	local to = target.root.Position + Vector3.new(0, 1, 0)
	return workspace:Raycast(from, to - from, rays) == nil
end
local function jitter(e: number): Vector3
	return Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * e
end
K.nearestFoot = nil :: any -- Squad.nearestFoot

-- 10 Hz: the gunships fly and shoot
function K.tick(dt: number)
	for side, g in gunship do
		g.t += dt
		if g.t > g.time then
			K.dismiss(side)
			continue
		end
		local cf = Defs.orbit(g.at, g.t)
		g.part.CFrame = cf
		if g.t < 3 or g.t > g.time - 3 then
			continue
		end
		g.gun -= dt
		g.cannon -= dt
		local from = cf.Position - Vector3.new(0, 9, 0)
		local proxy = { Name = "Gunship", team = side, UserId = 0 }
		if g.cannon <= 0 then
			g.cannon = 2.6
			local best, dist = nil, 330
			for _, rec in Vehicles.list do
				if rec.team ~= side and not rec.dead and not rec.down and not rec.d.air and (rec.crew[1] or rec.bot) then
					local d = (rec.root.Position - g.at).Magnitude
					if d < dist and sees(from, rec, g.part) then
						best, dist = rec, d
					end
				end
			end
			if best then
				local to = best.root.Position
				local t = (to - from).Magnitude / CANNON.speed
				Weapons.shoot(nil, proxy, CANNON, from, (to + best.root.AssemblyLinearVelocity * t + Vector3.new(0, 0.5 * CANNON.gravity * 32 * t * t, 0) - from).Unit, Vector3.zero, g.killer)
			end
		end
		if g.gun <= 0 then
			g.gun = 0.2
			if not g.foot or not g.foot.root.Parent or g.look <= 0 then
				g.look = 1
				local foot = K.nearestFoot and K.nearestFoot(g.at, side, 260)
				g.foot = if foot and sees(from, foot, g.part) then foot else nil
			end
			g.look -= 0.2
			local f = g.foot
			if f and f.hum and f.hum.Health > 0 then
				local to = f.root.Position
				local t = (to - from).Magnitude / GUN.speed
				Weapons.shoot(nil, proxy, GUN, from, ((to + f.root.AssemblyLinearVelocity * t - from).Unit + jitter(0.012)).Unit, Vector3.zero, g.killer)
			end
		end
	end
end

-- a player calls one
function K.call(player, id, at)
	local d = type(id) == "string" and Defs.BY[id]
	local side = player:GetAttribute("Side")
	if not d or not side or not player:GetAttribute("Alive") or not K.live() then
		return
	end
	local s = of(player)
	if not s.has[id] then
		return
	end
	local function no(why: string)
		Net.Event:FireClient(player, "Toast", why)
	end
	local wait = (s.cool[id] or 0) - now()
	if wait > 0 then
		no(string.format("%s is getting ready: %d seconds.", d.name, math.ceil(wait)))
		return
	end
	local rec = Vehicles.byPlayer[player]
	local root = if rec then rec.root else player.Character and player.Character.PrimaryPart
	if not root then
		return
	end
	local dir = root.CFrame.LookVector
	if d.aimed then
		if typeof(at) ~= "Vector3" or not ((at - root.Position).Magnitude <= Defs.REACH) then
			no("Aim at a place closer to you.")
			return
		end
		local ground = Builder.world:height(at.X, at.Z)
		at = Vector3.new(at.X, math.clamp(at.Y, ground - 20, ground + 160), at.Z)
		dir = at - root.Position
	end
	if id == "Gunship" and gunship[side] then
		no("Your team already has a gunship overhead.")
		return
	end
	dir = Vector3.new(dir.X, 0, dir.Z)
	dir = if dir.Magnitude > 1 then dir.Unit else Vector3.zAxis
	s.has[id] = nil
	s.cool[id] = now() + d.cool
	show(player)
	Profile.stat(player, "streaks")
	Net.Event:FireAllClients("Strike", id, player.DisplayName, side, at, dir, now())
	DO[id](side, at, d, { player = player, team = side, support = true }, dir, player)
end

Players.PlayerRemoving:Connect(function(p)
	state[p] = nil
end)
return K
