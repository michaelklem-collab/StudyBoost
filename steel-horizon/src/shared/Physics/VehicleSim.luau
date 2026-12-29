--!nonstrict
--!native
-- Binds the pure physics models to a Roblox assembly. Runs on whichever peer owns the
-- vehicle: the pilot's client, or the server for AI crews. The engine still resolves
-- collisions; we integrate forces into the assembly velocity ourselves.
local Shared = script.Parent.Parent
local Config = require(Shared.Config)
local Defs = require(Shared.Defs.Vehicles)
local Rig = require(script.Parent.Rig)
local Flight = require(script.Parent.FlightModel)
local Rotor = require(script.Parent.RotorModel)
local Ground = require(script.Parent.GroundModel)

local Sim = {}
Sim.__index = Sim
local AIR = Vector3.new(0, -Config.AIR_GRAVITY, 0)
local GND = Vector3.new(0, -Config.GRAVITY, 0)
local ZERO = Vector3.zero

-- lite: AI crews ride on four corner wheels, a third of the suspension rays of a full rig
function Sim.new(model, seaLevel: number, lite: boolean?)
	local id = model:GetAttribute("Type")
	local d = Defs[id]
	local rig = Rig.get(id, d)
	local wheels = {}
	local corner = {}
	if lite and not d.air and #rig.wheels > 4 then
		for i, w in rig.wheels do
			for _, k in { if w.side < 0 then "LF" else "RF", if w.side < 0 then "LB" else "RB" } do
				local c = corner[k]
				if not c or (if string.sub(k, 2) == "F" then w.pos.Z < rig.wheels[c].pos.Z else w.pos.Z > rig.wheels[c].pos.Z) then
					corner[k] = i
				end
			end
		end
	end
	for i, w in rig.wheels do
		if not next(corner) or table.find({ corner.LF, corner.RF, corner.LB, corner.RB }, i) then
			local c = table.clone(w)
			c.prev = nil
			table.insert(wheels, c)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { model }
	params.IgnoreWater = true
	params.CollisionGroup = "Vehicle"
	local self = setmetatable({
		model = model, root = model.PrimaryPart, d = d, rig = rig, wheels = wheels, params = params, sea = seaLevel,
		u = { pitch = 0, roll = 0, yaw = 0, throttle = 0, steer = 0, brake = 0, collective = 0, gear = 1, flaps = 0, limiter = true, engineOn = true },
		info = {}, rpm = model:GetAttribute("Airborne") and 1 or 0, gearPos = 1, onGround = false, spool = 0,
	}, Sim)
	if model:GetAttribute("Airborne") then
		self.u.gear, self.gearPos, self.spool = 0, 0, 0.9
	end
	if d.air then -- landing gear runs through the same suspension model
		local b = rig.model.bounds
		local L = (b.z1 - b.z0) * Config.STUDS_PER_M
		self.gearDef = { steer = if d.class == "jet" then 42 else 30, vmax = 400, reverse = 5, power = 0, tracked = false, inertia = Vector3.new(L * L / 10, L * L / 9, L * L / 16) }
		for _, w in wheels do
			w.steer = if w.nose then 1 else 0
			w.side = if w.x < 0 then -1 else 1
			w.halfTrack = math.abs(w.x)
		end
	end
	return self
end

function Sim:damage()
	local m = self.model
	return {
		wingL = m:GetAttribute("wingL") or 1, wingR = m:GetAttribute("wingR") or 1, tail = m:GetAttribute("tail") or 1, engine = m:GetAttribute("engine") or 1,
		trackL = m:GetAttribute("trackL") or 1, trackR = m:GetAttribute("trackR") or 1, rotor = m:GetAttribute("rotor") or 1,
	}
end

function Sim:cast(cf)
	local hits = {}
	local down = -cf.UpVector
	local any = false
	for i, w in self.wheels do
		local o = cf:PointToWorldSpace(w.pos)
		local h = workspace:Raycast(o, down * (w.r + w.travel), self.params)
		if h then
			any = true
			hits[i] = { dist = h.Distance, normal = cf:VectorToObjectSpace(h.Normal), material = h.Material.Name }
		end
	end
	return hits, any
end

function Sim:step(dt: number)
	local root = self.root
	if not root or not root.Parent or root.Anchored then
		return
	end
	dt = math.min(dt, 1 / 20)
	local d, u = self.d, self.u
	local cf = root.CFrame
	local vel, w = root.AssemblyLinearVelocity, root.AssemblyAngularVelocity
	local lv, lw = cf:VectorToObjectSpace(vel), cf:VectorToObjectSpace(w)
	local up = cf:VectorToObjectSpace(Vector3.yAxis)
	local dead = self.model:GetAttribute("Dead")
	u.damage = self:damage()
	if dead then
		u.throttle, u.engineOn = 0, false
		u.damage.engine, u.damage.tail = 0, 0.2
	end
	local acc, ang, grav
	local info
	if d.air then
		grav = AIR
		self.gearPos += math.clamp((u.gear or 0) - self.gearPos, -dt * 0.45, dt * 0.45)
		local hits, touching = {}, false
		if self.gearPos > 0.9 or d.class == "heli" then
			hits, touching = self:cast(cf)
		end
		self.onGround = touching
		if d.class == "jet" then
			-- engines take time to spool
			local want = u.throttle
			self.spool += math.clamp(want - self.spool, -dt * 0.7, dt * (if self.spool < 0.4 then 0.32 else 0.6))
			local inp = { pitch = u.pitch, roll = if touching then 0 else u.roll, yaw = u.yaw, throttle = self.spool, gear = self.gearPos, flaps = u.flaps, brake = if touching then 0 else u.brake, limiter = u.limiter, damage = u.damage }
			acc, ang, info = Flight.step(d, { alt = cf.Y - self.sea, vel = lv, omega = lw, upY = up.Y }, inp)
			if touching and lv.Magnitude < d.vc * 0.24 then
				ang = Vector3.new(math.max(ang.X, 0) * 0.2, 0, 0)
			end
			info.throttle = self.spool
		else
			local down = workspace:Raycast(cf.Position, Vector3.new(0, -60, 0), self.params)
			local agl = if down then down.Distance else 60
			local collective = u.collective
			if touching and collective <= 0 then
				collective = -1
			end
			acc, ang, self.rpm, info = Rotor.step(d, { vel = lv, omega = lw, up = up, alt = cf.Y - self.sea, agl = agl, rpm = self.rpm }, { collective = collective, pitch = u.pitch, roll = u.roll, yaw = u.yaw, damage = u.damage, engineOn = u.engineOn }, dt)
			if touching and collective < 0 then
				ang *= 0.1
			end
			info.agl = agl
		end
		if touching then
			local ga, gw, gi = Ground.step(self.gearDef, self.wheels, hits, { vel = lv, omega = lw, up = up, gravity = Config.AIR_GRAVITY, wet = self.wet }, { throttle = 0, steer = u.yaw, brake = u.brake * 0.55, damage = nil }, dt)
			acc += ga
			ang += gw
			info.compress = gi.compress
		end
	else
		grav = GND
		local hits, touching = self:cast(cf)
		self.onGround = touching
		acc, ang, info = Ground.step(self.rig.def, self.wheels, hits, { vel = lv, omega = lw, up = up, gravity = Config.GRAVITY, wet = self.wet }, u, dt)
		-- water: amphibians swim on their jets, everything else floods
		local depth = self.sea + 1.5 - cf.Y
		if depth > 0 and d.amphibious then
			local f = math.clamp(depth / 3, 0, 1.4)
			acc += cf:VectorToObjectSpace(Vector3.new(0, Config.GRAVITY * f - vel.Y * 3 * f, 0)) + Vector3.new(-lv.X * 1.2, 0, -u.throttle * 9 - lv.Z * 0.55) * f
			ang += Vector3.new(up.Z * -9 - lw.X * 3, (-u.steer * 0.5 - lw.Y) * 2, up.X * 9 - lw.Z * 3) * f
			info.swim = true
		end
		-- self-righting nudge so a rolled vehicle is an inconvenience, not a respawn
		if up.Y < 0.35 and vel.Magnitude < 6 and not dead then
			ang += Vector3.new(0, 0, (if up.X > 0 then 1 else -1) * 5)
		end
	end
	local nv = vel + (cf:VectorToWorldSpace(acc) + grav) * dt
	local nw = lw + ang * dt
	if nw.Magnitude > 9 then
		nw = nw.Unit * 9
	end
	if nv.X ~= nv.X or nw.X ~= nw.X then
		nv, nw = ZERO, ZERO
	end
	root.AssemblyLinearVelocity = nv
	root.AssemblyAngularVelocity = cf:VectorToWorldSpace(nw)
	info.speed = vel.Magnitude
	info.vel = lv
	info.omega = lw
	self.info = info
	return info
end

return Sim
