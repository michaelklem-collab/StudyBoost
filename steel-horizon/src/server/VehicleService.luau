--!nonstrict
-- Spawning, crews, damage, repair and the anti-cheat envelope for every vehicle.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Defs = require(Shared.Defs.Vehicles)
local Net = require(Shared.Net)
local Rig = require(Shared.Physics.Rig)
local Destruction = require(script.Parent.Destruction)
local V = {}

V.list = {} -- [numeric id] = record
V.byModel = {}
V.byPlayer = {}
V.onKilled = nil :: any -- (record, killer, weapon)
V.onCrewLost = nil :: any -- (player, record)
V.blast = nil -- set by WeaponService
local nextId = 0
local folder = workspace:FindFirstChild("Vehicles") or Instance.new("Folder")
folder.Name = "Vehicles"
folder.Parent = workspace

local MODULES = { "wingL", "wingR", "tail", "engine", "trackL", "trackR", "rotor" }

-- kind of world contact points. cf is where the wheels touch the ground.
function V.spawn(id: string, team: string, cf: CFrame, opts)
	opts = opts or {}
	local d = Defs[id]
	assert(d, "unknown vehicle " .. tostring(id))
	nextId = nextId % 65000 + 1
	local rig = Rig.get(id, d)
	local model = Instance.new("Model")
	model.Name = id
	local rootCF = cf * CFrame.new(0, rig.rideHeight + 0.4, 0)
	if opts.velocity then
		rootCF = cf
	end
	local density = 0.7
	local root
	for i, h in rig.hull do
		local p = Instance.new("Part")
		p.Name = if i == 1 then "Root" else "Hull"
		p.Size = h[2]
		p.CFrame = rootCF * CFrame.new(h[1])
		p.Transparency = 1
		p.CanCollide, p.CanQuery, p.CanTouch = true, true, false
		p.CollisionGroup = "Vehicle"
		p.CustomPhysicalProperties = PhysicalProperties.new(density, 0.35, 0.05, 1, 1)
		p.Massless = i ~= 1
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = model
		if i == 1 then
			root = p
		end
	end
	-- the assembly origin must be the centre of mass used by the physics model
	local core = Instance.new("Part")
	core.Name = "Core"
	core.Size = Vector3.new(2, 2, 2)
	core.CFrame = rootCF
	core.Transparency = 1
	core.CanCollide, core.CanQuery, core.CanTouch = false, false, false
	core.CustomPhysicalProperties = PhysicalProperties.new(100, 0, 0)
	core.RootPriority = 100
	core.Parent = model
	for _, p in model:GetChildren() do
		if p ~= core then
			p.Massless = true
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = core, p
			w.Parent = p
		end
	end
	root = core
	model.PrimaryPart = core
	-- cancel engine gravity; VehicleSim integrates its own
	local at = Instance.new("Attachment")
	at.Parent = core
	local lift = Instance.new("VectorForce")
	lift.Name = "AntiGravity"
	lift.Attachment0 = at
	lift.RelativeTo = Enum.ActuatorRelativeTo.World
	lift.ApplyAtCenterOfMass = true
	lift.Parent = core

	model:SetAttribute("Id", nextId)
	model:SetAttribute("Type", id)
	model:SetAttribute("Team", team)
	model:SetAttribute("Health", d.hp)
	model:SetAttribute("MaxHealth", d.hp)
	model:SetAttribute("Airborne", opts.velocity ~= nil)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- aircraft must be visible at any range
	model:AddTag("Vehicle")
	local rec = {
		id = nextId, model = model, root = root, d = d, type = id, team = team, hp = d.hp, crew = {}, ammo = {}, cool = {}, flares = d.flares or 0, flareAt = 0,
		mods = {}, lastVel = Vector3.zero, lastPos = rootCF.Position, born = os.clock(), pose = { yaw = 0, elev = 0, throttle = 0, flags = 0, rpm = 0 }, aps = d.aps or 0, spotted = 0, bot = opts.bot,
	}
	for _, m in MODULES do
		rec.mods[m] = 1
	end
	for i, w in d.weapons do
		rec.ammo[i] = w[2]
		rec.cool[i] = 0
		model:SetAttribute("Ammo" .. i, w[2])
	end
	model.Parent = folder
	lift.Force = Vector3.new(0, core.AssemblyMass * workspace.Gravity, 0)
	if opts.velocity then
		core.AssemblyLinearVelocity = opts.velocity
		rec.lastVel = opts.velocity
	end
	V.list[nextId] = rec
	V.byModel[model] = rec
	return rec
end

function V.setCrew(rec, player: Player?, seat: number)
	if rec.crew[seat] == player then
		return
	end
	rec.crew[seat] = player
	if player then
		V.byPlayer[player] = rec
		player.ReplicationFocus = rec.root
		player:SetAttribute("Vehicle", rec.id)
		player:SetAttribute("Seat", seat)
	end
	if seat == 1 then
		rec.model:SetAttribute("Pilot", if player then player.UserId else if rec.bot then -1 else 0)
		rec.model:SetAttribute("PilotName", if player then player.DisplayName else rec.bot)
		if rec.root:CanSetNetworkOwnership() then
			rec.root:SetNetworkOwner(player)
		end
	end
end

function V.enter(player: Player, rec): boolean
	if rec.dead or V.byPlayer[player] or rec.team ~= player:GetAttribute("Side") then
		return false
	end
	for seat = 1, rec.d.seats do
		if not rec.crew[seat] and not (seat == 1 and rec.bot) then
			local char = player.Character
			player.Character = nil
			if char then
				char:Destroy()
			end
			V.setCrew(rec, player, seat)
			rec.emptySince = nil
			return true
		end
	end
	return false
end

-- take a player out; returns the record and whether it was an ejection
function V.leave(player: Player)
	local rec = V.byPlayer[player]
	if not rec then
		return nil
	end
	V.byPlayer[player] = nil
	player.ReplicationFocus = nil
	player:SetAttribute("Vehicle", nil)
	player:SetAttribute("Seat", nil)
	for s, p in rec.crew do
		if p == player then
			rec.crew[s] = nil
			if s == 1 and not rec.dead and rec.model.Parent then
				V.setCrew(rec, nil, 1)
				rec.model:SetAttribute("Pilot", 0)
				rec.emptySince = os.clock()
			end
		end
	end
	return rec
end

function V.destroy(rec)
	for _, p in table.clone(rec.crew) do
		if p then
			V.leave(p)
		end
	end
	V.list[rec.id] = nil
	V.byModel[rec.model] = nil
	rec.gone = true
	rec.model:Destroy()
end

function V.fromPart(part)
	local m = part and part:FindFirstAncestorOfClass("Model")
	return m and V.byModel[m]
end

local function setModule(rec, name, v)
	v = math.clamp(v, 0, 1)
	if math.abs((rec.mods[name] or 1) - v) > 0.004 then
		rec.mods[name] = v
		rec.model:SetAttribute(name, math.floor(v * 100 + 0.5) / 100)
	end
end
V.setModule = setModule

function V.kill(rec, killer, weapon)
	if rec.dead then
		return
	end
	rec.dead = true
	rec.hp = 0
	rec.model:SetAttribute("Health", 0)
	rec.model:SetAttribute("Dead", true)
	Net.Event:FireAllClients("Destroyed", rec.id, rec.root.Position, rec.d.class)
	if V.blast and not rec.d.air then
		V.blast(rec.root.Position, 20, 90, killer, "Cook-off", rec)
	end
	if V.onKilled then
		V.onKilled(rec, killer, weapon)
	end
	local crew = table.clone(rec.crew)
	task.delay(if rec.d.air then 1.1 else 0.4, function()
		for _, p in crew do
			if p and V.byPlayer[p] == rec then
				V.leave(p)
				p:SetAttribute("Alive", false)
				if V.onCrewLost then
					V.onCrewLost(p, rec)
				end
			end
		end
	end)
	if rec.root.Parent and rec.root:CanSetNetworkOwnership() and rec.d.air then
		-- hand the wreck to the server so it falls consistently for everyone
		task.delay(1.1, function()
			if rec.root.Parent then
				rec.root:SetNetworkOwner(nil)
				rec.wreckSim = true
			end
		end)
	end
	task.delay(18, function()
		if not rec.gone then
			V.destroy(rec)
		end
	end)
end

-- amount: raw damage. info: {pos, dir, pen, blast, killer, weapon}
function V.damage(rec, amount: number, info)
	if rec.dead or amount <= 0 then
		return 0
	end
	local d = rec.d
	if info.killer and info.killer.team == rec.team and info.killer.id ~= rec.id then
		return 0 -- no team kills
	end
	if info.killer and not rec.bot and os.clock() - rec.born < 5 and not rec.fired then
		return 0 -- five seconds to get off the pad; opening fire ends it
	end
	local lp = if info.pos then rec.root.CFrame:PointToObjectSpace(info.pos) else Vector3.zero
	local S = Config.STUDS_PER_M
	local dealt = amount
	if d.air then
		local b = Rig.get(rec.type, d).model.bounds
		local part = amount / d.hp
		if d.class == "jet" then
			if math.abs(lp.X) > 2.3 * S then
				local side = if lp.X > 0 then "wingR" else "wingL"
				setModule(rec, side, rec.mods[side] - part * 1.5)
				dealt *= 0.75
			elseif lp.Z > (b.z1 - 5) * S then
				setModule(rec, "tail", rec.mods.tail - part * 1.3)
				setModule(rec, "engine", rec.mods.engine - part * 0.9)
			elseif lp.Z < (b.z0 + 6) * S then
				dealt *= 1.35 -- cockpit
			else
				setModule(rec, "engine", rec.mods.engine - part * 0.6)
			end
		else
			if lp.Z > b.z1 * S * 0.45 then
				setModule(rec, "tail", rec.mods.tail - part * 1.9)
			elseif lp.Y > 1.2 * S then
				setModule(rec, "rotor", rec.mods.rotor - part * 0.7)
				setModule(rec, "engine", rec.mods.engine - part * 0.9)
			else
				setModule(rec, "engine", rec.mods.engine - part * 0.4)
			end
		end
	else
		-- armour: facing decides thickness, obliquity stretches it
		local pen = info.pen or 0
		local ld = if info.dir then rec.root.CFrame:VectorToObjectSpace(info.dir) else Vector3.new(0, -1, 0)
		local a = d.armour
		local turretHit = d.turretY and lp.Y + 0.85 * S > d.turretY * S
		if turretHit and d.class ~= "car" then
			ld = CFrame.Angles(0, -(rec.pose.yaw or 0), 0):VectorToObjectSpace(ld)
		end
		local ax, ay, az = math.abs(ld.X), math.abs(ld.Y), math.abs(ld.Z)
		local plate, cosv
		if ay > ax and ay > az then
			plate, cosv = a[4], ay
		elseif az > ax * 0.9 then
			plate, cosv = if ld.Z > 0 then a[1] else a[3], az
		else
			plate, cosv = a[2], ax
		end
		local eff = plate / math.max(cosv, 0.35)
		if info.blast then
			dealt *= math.clamp(1.1 - plate / 420, 0.12, 1)
		elseif pen < eff then
			local r = pen / eff
			dealt *= if r < 0.6 then 0 else (r - 0.6) * 0.9
			if dealt < 1 then
				return 0, "ricochet"
			end
		else
			dealt *= math.clamp(0.75 + (pen / eff - 1) * 0.25, 0.75, 1.5)
		end
		-- low side hits and mines break running gear
		if lp.Y < -0.1 * S and math.abs(lp.X) > 0.9 * S and dealt > 12 then
			local side = if lp.X > 0 then "trackR" else "trackL"
			setModule(rec, side, rec.mods[side] - dealt / 260)
		elseif lp.Z > 1.6 * S and not turretHit then
			setModule(rec, "engine", rec.mods.engine - dealt / d.hp * 0.9)
		end
	end
	rec.hp -= dealt
	rec.lastHurt = os.clock()
	rec.lastKiller = info.killer or rec.lastKiller
	rec.model:SetAttribute("Health", math.max(0, math.floor(rec.hp)))
	local pilot = rec.crew[1]
	if pilot then
		Net.Event:FireClient(pilot, "Hurt", dealt / d.hp, info.pos)
	end
	if rec.hp <= 0 then
		V.kill(rec, info.killer, info.weapon)
	end
	return dealt
end

function V.occupied(cf: CFrame, radius: number): boolean
	for _, rec in V.list do
		if (rec.root.Position - cf.Position).Magnitude < radius then
			return true
		end
	end
	return false
end

-- 10 Hz housekeeping: crashes, water, speed envelope, trees, repair, abandonment
function V.tick(dt: number, world, bases)
	local now = os.clock()
	for _, rec in V.list do
		local root = rec.root
		if rec.gone or not root.Parent then
			continue
		end
		local pos, vel = root.Position, root.AssemblyLinearVelocity
		local d = rec.d
		local speed = vel.Magnitude
		local dv = (vel - rec.lastVel).Magnitude
		if not rec.dead then
			-- crash: more change in velocity than any aerodynamics could produce
			local grace = now - rec.born < 2
			local limit = if d.air then 34 + (d.gmax or 3) * 20 * dt * 1.6 else 30
			if dv > limit and not grace then
				local e = dv - limit
				V.damage(rec, if d.air then e * 9 + 60 else e * 5, { pos = pos + Vector3.new(0, -2, 0), blast = true, killer = if rec.lastHurt and now - rec.lastHurt < 8 then rec.lastKiller else nil, weapon = "Crash" })
			end
			if pos.Y < world.sea - (if d.air then 1 else 4) and not d.amphibious then
				rec.wet = (rec.wet or 0) + dt
				if d.air or rec.wet > 5 then
					V.kill(rec, rec.lastKiller, "Drowned")
				end
			else
				rec.wet = nil
			end
			if pos.Y < workspace.FallenPartsDestroyHeight + 60 or pos.Y ~= pos.Y then
				V.kill(rec, nil, "Lost")
			end
			-- envelope check: the owner simulates, the server refuses impossible motion
			local cap = d.vmax * (if d.air then 1.7 else 1.9) + 60
			local moved = (pos - rec.lastPos).Magnitude
			if not grace and not rec.bot and moved > cap * dt * 2.2 + 60 then
				rec.strikes = (rec.strikes or 0) + 1
				if rec.strikes > 3 then
					root:SetNetworkOwner(nil)
					root.CFrame = CFrame.new(rec.lastPos) * root.CFrame.Rotation
					root.AssemblyLinearVelocity = Vector3.zero
					rec.strikes = 0
					local p = rec.crew[1]
					task.delay(1, function()
						if p and rec.crew[1] == p and root.Parent then
							root:SetNetworkOwner(p)
						end
					end)
				end
			elseif rec.strikes and rec.strikes > 0 then
				rec.strikes -= 0.02
			end
			-- trees: armour ploughs through, soft-skins and aircraft suffer
			if speed > 6 and pos.Y < world:height(pos.X, pos.Z) + 40 then
				local n = Destruction.fell(pos + vel * dt * 0.5, if d.class == "jet" then 14 else 7.5, vel)
				if n > 0 then
					if d.air then
						V.damage(rec, n * speed * 0.9, { pos = pos + root.CFrame.RightVector * (math.random() - 0.5) * 30, blast = true, weapon = "Crash" })
					elseif d.class == "car" then
						V.damage(rec, n * speed * 0.35, { pos = pos, blast = true, weapon = "Crash" })
					end
				end
			end
			-- rearm and repair: parked on a friendly base or beside a supply truck
			local moving = speed > 7
			local serviced = false
			if not moving and now - (rec.lastHurt or 0) > 5 then
				for _, b in bases do
					if b.team == rec.team and math.abs(pos.X - b.x) < 1000 and math.abs(pos.Z - b.z) < 500 and pos.Y < b.y + 20 then
						serviced = true
					end
				end
				if not serviced then
					for _, o in V.list do
						if o ~= rec and o.d.supply and o.team == rec.team and not o.dead and (o.root.Position - pos).Magnitude < 60 then
							serviced = true
							break
						end
					end
				end
			end
			if serviced and now - rec.born > 6 then
				rec.service = (rec.service or 0) + dt
				if rec.service >= 1 then
					rec.service = 0
					local busy = false
					if rec.hp < d.hp then
						rec.hp = math.min(d.hp, rec.hp + d.hp * 0.05)
						rec.model:SetAttribute("Health", math.floor(rec.hp))
						busy = true
					end
					for name, v in rec.mods do
						if v < 1 then
							setModule(rec, name, v + 0.1)
							busy = true
						end
					end
					for i, w in d.weapons do
						if rec.ammo[i] < w[2] then
							rec.ammo[i] = math.min(w[2], rec.ammo[i] + math.max(1, math.floor(w[2] / 12)))
							rec.model:SetAttribute("Ammo" .. i, rec.ammo[i])
							busy = true
						end
					end
					if d.flares and rec.flares < d.flares then
						rec.flares = math.min(d.flares, rec.flares + 8)
						rec.model:SetAttribute("Flares", rec.flares)
						busy = true
					end
					rec.model:SetAttribute("Servicing", busy)
				end
			elseif rec.model:GetAttribute("Servicing") then
				rec.model:SetAttribute("Servicing", false)
			end
			-- battle damage gets worse: burning vehicles bleed out
			if rec.hp < d.hp * 0.16 then
				rec.burn = (rec.burn or 0) + dt
				if rec.burn > 1 then
					rec.burn = 0
					rec.lastKiller = rec.lastKiller
					V.damage(rec, d.hp * 0.012, { blast = true, killer = rec.lastKiller, weapon = "Fire" })
				end
			end
			if rec.emptySince and now - rec.emptySince > (if d.air then 25 else 120) then
				V.destroy(rec)
				continue
			end
		elseif rec.wreckSim and dv > 30 then
			rec.wreckSim = false
			Net.Event:FireAllClients("Explosion", pos, 34, "crash")
			if V.blast then
				V.blast(pos, 34, 220, nil, "Wreck", rec)
			end
			root.Anchored = false
		end
		rec.lastVel, rec.lastPos = vel, pos
	end
end

-- poses relayed from owners, fanned out in one packet
function V.broadcast()
	local buf = buffer.create(72 * Net.POSE)
	local n = 0
	for id, rec in V.list do
		Net.writePose(buf, n * Net.POSE, id, rec.pose)
		n += 1
		if n == 72 then
			Net.Pose:FireAllClients(buf)
			buf, n = buffer.create(72 * Net.POSE), 0
		end
	end
	if n > 0 then
		local out = buffer.create(n * Net.POSE)
		buffer.copy(out, 0, buf, 0, n * Net.POSE)
		Net.Pose:FireAllClients(out)
	end
end

Net.Input.OnServerEvent:Connect(function(player, b)
	local rec = V.byPlayer[player]
	if rec and rec.crew[1] == player and not rec.dead and typeof(b) == "buffer" and buffer.len(b) == Net.POSE then
		local _, p = Net.readPose(b, 0)
		rec.pose = p
	end
end)

Players.PlayerRemoving:Connect(function(p)
	V.leave(p)
end)

return V
