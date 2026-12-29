--!nonstrict
-- Turrets built with the hammer: a sentry gun against soldiers and light vehicles, a missile
-- turret against aircraft. They turn, need a clear view, run out of ammunition (the hammer
-- fills them up) and can be shot to pieces like everything else that was built.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local WDefs = require(Shared.Defs.Weapons) :: any
local Net = require(Shared.Net)
local Vehicles = require(script.Parent.VehicleService)
local Weapons = require(script.Parent.WeaponService)
local T = {}
T.list = {} -- {e = built piece, kind, yaw, pitch, ammo, ...}
T.nearestFoot = nil :: any -- Squad.nearestFoot

local GUN = table.clone(WDefs.PKT or WDefs.AK74)
GUN.name, GUN.dmg, GUN.pen, GUN.spread, GUN.rpm, GUN.range = "Sentry gun", 9, 5, 0.012, 400, 700
local MISSILE = table.clone(WDefs.IglaS)
MISSILE.name, MISSILE.range, MISSILE.cone = "Missile turret", 1500, 30
MISSILE.dmg = (WDefs.IglaS.dmg or 200) * 0.7
T.AMMO = { gun = 320, missile = 6 }
local RANGE = { gun = 240, missile = 1500 }
local TURN = 3.4 -- radians per second
local SOFT = { car = true, apc = true, heli = true }

function T.add(e)
	local head, total = nil, 0
	for part in e.b.floors[1].parts do
		if part:GetAttribute("Head") then
			total += 1
			head = head or part
		end
	end
	local look = e.cf.LookVector
	local t = { e = e, kind = e.piece.turret, yaw = math.atan2(-look.X, -look.Z), pitch = 0, ammo = T.AMMO[e.piece.turret], heads = total, at = e.cf.Position + Vector3.new(0, 4.6, 0), think = 0, cool = 1.2, born = os.clock() }
	table.insert(T.list, t)
	e.turret = t
	e.b.model:SetAttribute("Turret", t.kind)
	e.b.model:SetAttribute("Home", t.yaw) -- how the head stood when it was built
	e.b.model:AddTag("Turret")
	e.b.model:SetAttribute("Pivot", t.at)
	e.b.model:SetAttribute("Yaw", t.yaw)
	e.b.model:SetAttribute("Pitch", 0)
	return t
end
function T.count(player, side: string): (number, number)
	local own, all = 0, 0
	for _, t in T.list do
		if t.e.side == side then
			all += 1
			own += if t.e.owner == player then 1 else 0
		end
	end
	return own, all
end
function T.reset()
	table.clear(T.list)
end
function T.refill(e)
	e.turret.ammo = T.AMMO[e.turret.kind]
	e.b.model:SetAttribute("Empty", nil)
end

local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
rays.CollisionGroup = "Projectile"
rays.IgnoreWater = true
local function sees(t, target): boolean
	rays.FilterDescendantsInstances = { t.e.b.model, target.model }
	return workspace:Raycast(t.at, target.root.Position + Vector3.new(0, 0.6, 0) - t.at, rays) == nil
end
local function look(t)
	local side = t.e.side
	if t.kind == "gun" then
		local foot = T.nearestFoot and T.nearestFoot(t.at, side, RANGE.gun)
		if foot and foot.hum and foot.hum.Health > 0 and sees(t, foot) then
			return foot
		end
	end
	local best, dist = nil, RANGE[t.kind]
	for _, rec in Vehicles.list do
		if rec.team ~= side and not rec.dead and not rec.down and (rec.crew[1] or rec.bot) and (if t.kind == "gun" then SOFT[rec.d.class] else rec.d.air) then
			local d = (rec.root.Position - t.at).Magnitude
			if d < dist and sees(t, rec) then
				best, dist = rec, d
			end
		end
	end
	return best
end

local function alive(t): boolean
	local n = 0
	for part in t.e.b.floors[1].parts do
		if part:GetAttribute("Head") and part.Parent then
			n += 1
		end
	end
	return n >= t.heads * 0.6
end

-- 10 Hz
function T.tick(dt: number)
	for i = #T.list, 1, -1 do
		local t = T.list[i]
		local model = t.e.b.model
		if not model.Parent or not alive(t) then
			table.remove(T.list, i)
			if model.Parent then
				t.e.broken = true -- Works clears it away
				Net.Event:FireAllClients("Explosion", t.at, 9, "air")
			end
			continue
		end
		if os.clock() - t.born < 1.6 then
			continue -- still being put together
		end
		t.think -= dt
		t.cool -= dt
		if t.think <= 0 then
			t.think = 0.4 + math.random() * 0.2
			t.target = if t.ammo > 0 then look(t) else nil
		end
		local g = t.target
		if not g or not g.root.Parent or g.dead or (g.hum and g.hum.Health <= 0) then
			t.target = nil
			continue
		end
		local speed = if t.kind == "gun" then GUN.speed else 900
		local to = g.root.Position + g.root.AssemblyLinearVelocity * ((g.root.Position - t.at).Magnitude / speed) + Vector3.new(0, 0.4, 0) - t.at
		if to.Magnitude < 1 then
			continue
		end
		local yaw, pitch = math.atan2(-to.X, -to.Z), math.asin(math.clamp(to.Unit.Y, -1, 1))
		local dy = (yaw - t.yaw + math.pi) % (math.pi * 2) - math.pi
		t.yaw += math.clamp(dy, -TURN * dt, TURN * dt)
		t.pitch += math.clamp(math.clamp(pitch, -0.6, 1.3) - t.pitch, -TURN * dt, TURN * dt)
		model:SetAttribute("Yaw", math.floor(t.yaw * 200) / 200)
		model:SetAttribute("Pitch", math.floor(t.pitch * 200) / 200)
		if math.abs(dy) > 0.12 or t.cool > 0 or t.ammo <= 0 then
			continue
		end
		local side = t.e.side
		local owner = if t.e.owner.Parent and t.e.owner:GetAttribute("Side") == side then t.e.owner else nil
		local proxy = { Name = if t.kind == "gun" then "Sentry gun" else "Missile turret", team = side, UserId = 0 }
		local killer = { player = owner, team = side, bot = if owner then nil else proxy.Name, support = true }
		local dir = to.Unit
		if t.kind == "gun" then
			t.cool = 0.15
			t.ammo -= 1
			Weapons.shoot(nil, proxy, GUN, t.at + dir * 4.2, dir, Vector3.zero, killer)
		else
			if not Weapons.seesFrom(CFrame.lookAt(t.at, t.at + dir), MISSILE, g) then
				continue
			end
			t.cool = 7
			t.ammo -= 1
			if g.crew and g.crew[1] then
				Net.Event:FireClient(g.crew[1], "Launch", 0, "ir")
			end
			g.threat = os.clock()
			Weapons.launch(nil, proxy, MISSILE, t.at + dir * 5, dir, Vector3.zero, g, nil, killer)
		end
		if t.ammo <= 0 then
			model:SetAttribute("Empty", true)
			if owner then
				Net.Event:FireClient(owner, "Toast", "Your " .. t.e.piece.name:lower() .. " is empty. Hit it with the hammer to fill it up.")
			end
		end
	end
end

return T
