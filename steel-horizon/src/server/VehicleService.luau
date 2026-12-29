--!nonstrict
-- Spawning, crews, damage, repair and the anti-cheat envelope for every vehicle.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Defs = require(Shared.Defs.Vehicles)
local Net = require(Shared.Net)
local Rig = require(Shared.Physics.Rig)
local Ram = require(Shared.Physics.Ram)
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
	local size, weight = Rig.core(id, d) -- real weight and length, so collisions push and spin like the real thing
	core.Size = size
	core.CFrame = rootCF
	core.Transparency = 1
	core.CanCollide, core.CanQuery, core.CanTouch = false, false, false
	core.CustomPhysicalProperties = PhysicalProperties.new(weight, 0, 0)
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
	if rec.root.Parent and rec.root:CanSetNetworkOwnership() and (rec.d.air or rec.d.boat) then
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
			dealt *= if info.crash then 1 else math.clamp(1.1 - plate / 420, 0.12, 1)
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
		if not d.boat and lp.Y < -0.1 * S and math.abs(lp.X) > 0.9 * S and dealt > 12 then
			local side = if lp.X > 0 then "trackR" else "trackL"
			setModule(rec, side, rec.mods[side] - dealt / 260)
		elseif lp.Z > (if d.boat then Rig.get(rec.type, d).length * 0.22 else 1.6 * S) and not turretHit then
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

-- A blow of dv studs/s: hull damage, broken running gear where it struck, and the enemy who
-- rammed us gets the credit.
function V.crash(rec, blow: Vector3, hurt: number)
	local d, root = rec.d, rec.root
	local pos = root.Position
	local by = if rec.lastHurt and os.clock() - rec.lastHurt < 8 then rec.lastKiller else nil
	local reach = Rig.core(rec.type, d).Z
	for _, o in V.list do
		if o ~= rec and o.team ~= rec.team and not o.dead and (o.crew[1] or o.bot) then
			local gap = (o.root.Position - pos).Magnitude - (reach + Rig.core(o.type, o.d).Z) * 0.55
			if gap < 6 then
				by = { player = o.crew[1], bot = o.bot, team = o.team, id = o.id }
			end
		end
	end
	local side = root.CFrame:VectorToObjectSpace(-blow.Unit) -- where the blow came from
	local at = root.CFrame:PointToWorldSpace(Vector3.new(side.X, 0, side.Z) * Vector3.new(4, 0, reach * 0.45))
	local part = hurt / d.hp
	if not d.air then
		if math.abs(side.X) > 0.6 and not d.boat then
			local m = if side.X > 0 then "trackR" else "trackL"
			setModule(rec, m, rec.mods[m] - part * 2)
		else
			setModule(rec, "engine", rec.mods.engine - part * 0.8)
		end
	end
	Net.Event:FireAllClients("Crash", rec.id, at, math.min(blow.Magnitude, 200))
	V.damage(rec, hurt, { pos = pos + Vector3.new(0, -2, 0), blast = true, crash = true, killer = by, weapon = "Crash" })
end

-- shock wave: light vehicles are thrown about, a tank only rocks on its suspension
function V.shove(rec, from: Vector3, power: number)
	local dv = math.min(power * 6 / rec.d.mass, 42)
	if rec.d.air or dv < 1.5 or not rec.root.Parent or rec.root.Anchored then
		return
	end
	local away = rec.root.Position + Vector3.new(0, 3, 0) - from
	away = Vector3.new(away.X, math.max(away.Y, away.Magnitude * 0.45), away.Z)
	local push = (if away.Magnitude > 0.1 then away.Unit else Vector3.yAxis) * dv
	local spin = Vector3.new(push.Z, 0, -push.X) * 0.05
	rec.shoved = os.clock()
	local pilot = rec.crew[1]
	if pilot then
		Net.Event:FireClient(pilot, "Shove", rec.id, push, spin)
	else
		rec.root.AssemblyLinearVelocity += push
		rec.root.AssemblyAngularVelocity += spin
	end
end

-- The owner's machine saw its vehicle go through these parts. Checked, then carried out.
function V.ram(rec, parts, crackPart, crack)
	local now = os.clock()
	if rec.dead or type(parts) ~= "table" or now - (rec.ramAt or 0) < 0.025 then
		return
	end
	rec.ramAt = now
	local d, root = rec.d, rec.root
	-- what it can break is bounded by the energy it had a moment ago
	local v = math.max(rec.lastVel.Magnitude, root.AssemblyLinearVelocity.Magnitude)
	local energy = 0.5 * d.mass / 10 * v * v * 1.5
	local reach = Rig.core(rec.type, d).Magnitude * 0.6 + v * 0.35 + 12
	local spent, n = 0, 0
	for i = 1, math.min(#parts, 24) do
		local p = parts[i]
		if typeof(p) == "Instance" and p:IsA("BasePart") and p:IsDescendantOf(workspace) then
			local c = Ram.cost(p)
			if c and spent + c <= energy and (p.Position - root.Position).Magnitude < reach + p.Size.Magnitude * 0.5 then
				if Destruction.hit(p, 1e6, root.AssemblyLinearVelocity * 0.55 + Vector3.new(0, 6, 0)) then
					spent += c
					n += 1
				end
			end
		end
	end
	if typeof(crackPart) == "Instance" and crackPart:IsA("BasePart") and type(crack) == "number" and crack > 0.1 and crack <= 1 then
		if Ram.cost(crackPart) and (crackPart.Position - root.Position).Magnitude < reach + crackPart.Size.Magnitude * 0.5 and now - (rec.crackAt or 0) > 0.4 then
			rec.crackAt = now
			Destruction.hit(crackPart, 100 * crack * math.min(1, energy / Ram.cost(crackPart)))
		end
	end
	if n > 0 then
		Net.Event:FireAllClients("Ram", rec.id, spent / Ram.COST.wall)
		V.damage(rec, Ram.toll(d, spent), { pos = root.Position, blast = true, crash = true, weapon = "Crash" })
	end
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
		local blow = vel - rec.lastVel
		local dv = blow.Magnitude
		if not rec.dead then
			-- crash: more change in velocity than any aerodynamics could produce
			local grace = now - rec.born < 2
			local limit = 34 + (d.gmax or 3) * 20 * dt * 1.6
			local hurt = if d.air then (if dv > limit then (dv - limit) * 9 + 60 else 0) else Ram.crash(d, blow)
			if hurt > 0 and not grace and now - (rec.shoved or -9) > 0.35 then
				V.crash(rec, blow, hurt)
				if rec.dead and d.air and V.blast then -- fuel and momentum go into whatever was hit
					V.blast(pos, if d.class == "jet" then 30 else 22, 260, nil, "Wreck", rec)
				end
			end
			if pos.Y < world.sea - (if d.air then 1 else 4) and not d.amphibious and not d.boat then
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
				local dock = d.boat and world.docks and world.docks[rec.team]
				if dock and (pos.X - dock.x) ^ 2 + (pos.Z - dock.z) ^ 2 < 330 ^ 2 then
					serviced = true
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
