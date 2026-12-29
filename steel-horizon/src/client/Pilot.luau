--!nonstrict
--!native
-- The vehicle you are controlling: input -> physics -> weapons -> camera.
-- Fills Pilot.hud every frame; Hud and Cockpit only read it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local WDefs = require(Shared.Defs.Weapons)
local Net = require(Shared.Net)
local Gear = require(Shared.Defs.Gear)
local Sim = require(Shared.Physics.VehicleSim)
local Flight = require(Shared.Physics.FlightModel)
local Rotor = require(Shared.Physics.RotorModel)
local Ram = require(Shared.Physics.Ram)
local Controls = require(script.Parent.Controls)
local Camera = require(script.Parent.CameraRig)
local View = require(script.Parent.View)
local Fx = require(script.Parent.Fx)
local Audio = require(script.Parent.Audio)
local Settings = require(script.Parent.Settings)
local Sky = require(script.Parent.Sky)
local ViewFx = require(script.Parent.ViewFx)
local Factory = require(script.Parent.Factory)
local P = {}
P.view = nil
P.hud = {}
P.world = nil
P.driver = false
local clamp, rad, max, min, abs = math.clamp, math.rad, math.max, math.min, math.abs
local S = Config.STUDS_PER_M

local view, sim, d
local aim = -Vector3.zAxis -- world aim direction (aircraft)
local yaw, pitch = 0, 0 -- orbit angles (ground)
local headYaw, headPitch = 0, 0
local fp = false
local zoomStep = 1
local slot, second = 1, nil
local cool, reloadAt = {} :: any, {} :: any
local lock = { id = nil, t = 0, locked = false } :: any
local designated: any = nil
local poseAt, guideAt = 0, 0
local autoGear = false
local shotIndex = 0
local wantTouch = false
local instructor = true
local passengerYaw, passengerPitch = 0, -0.15

local proj = RaycastParams.new()
proj.FilterType = Enum.RaycastFilterType.Exclude
proj.IgnoreWater = false
proj.CollisionGroup = "Projectile"

local function weapon(i)
	local e = d.weapons[i]
	return e and WDefs[e[1]]
end
local function ammo(i): number
	return (view.model:GetAttribute("Ammo" .. i) :: any) or 0
end

local since = 0 -- when I got in
local haste = 1 -- faster loading, from the armoury
function P.start(v, seat: number, world)
	view, d = v, v.d
	haste = Gear.vehicle(d, Gear.steps(v.model:GetAttribute("Upgrades"))).haste or 1
	P.view, P.world = v, world
	since = os.clock()
	P.driver = seat == 1
	Factory.sharpen(v.template)
	v.own = P.driver
	Camera.cut()
	headYaw, headPitch = 0, 0
	local look = v.root.CFrame.LookVector
	yaw, pitch = math.atan2(-look.X, -look.Z), -0.12
	passengerYaw = yaw
	aim = look
	table.clear(cool)
	table.clear(reloadAt)
	lock.id, lock.t, lock.locked = nil, 0, false
	designated = nil
	slot, second = 1, nil
	instructor = true -- a fresh aircraft always starts with the flight assistant on
	if P.driver then
		sim = Sim.new(v.model, world.sea)
		v.sim = sim
		autoGear = v.model:GetAttribute("Airborne") ~= true
		if d.class == "heli" then
			sim.u.gear = 1
		elseif d.class == "jet" and autoGear then
			sim.u.flaps = 1 -- set for take-off; they come in together with the wheels
		end
		if v.model:GetAttribute("Airborne") then
			sim.u.throttle = 0.95
		end
		for i in d.weapons do
			local w = weapon(i)
			if d.air and w.kind ~= "gun" and not second then
				second = i
			end
		end
	else
		sim = nil
	end
end

function P.aboard(): number
	return os.clock() - since
end
-- Standing about, or driving: the key that got you in lets you out again. In the air E is
-- the rudder, and leaving takes the key for bailing out.
function P.canStep(): boolean
	if not view or view.dead or os.clock() - since < 0.7 then
		return false
	end
	if not P.driver or not d.air then
		return true
	end
	return sim ~= nil and view.vel.Magnitude < 12 and view.pos.Y - P.world:height(view.pos.X, view.pos.Z) < 30 and (d.class == "heli" or sim.u.throttle < 0.2)
end

function P.stop()
	if view then
		view.sim = nil
		view.bare = false
		view.own = false
		view:hide("pilot", false)
		view:hide("gun", false)
		view:hide("barrel", false)
	end
	view, sim, d = nil, nil, nil
	P.view = nil
	P.driver = false
	Audio.inside = 0
	Audio.tone("rwr_lock", false)
	Audio.tone("rwr_search", false)
	Audio.tone("stall", false)
	Sky.greyout, Sky.redout = 0, 0
end

-- discrete actions ----------------------------------------------------------------
local function press(name, fn)
	Controls.on(name, function(down)
		if down and view and P.driver and Controls.enabled and not view.dead then
			fn()
		end
	end)
end
local function choose(i)
	local w = weapon(i)
	if not w then
		return
	end
	if d.air then
		if w.kind ~= "gun" then
			second = i
		end
	else
		slot = i
		if w.rpm < 60 then
			reloadAt[i] = max(reloadAt[i] or 0, os.clock() + 0.6)
		end
	end
	lock.id, lock.t, lock.locked = nil, 0, false
	Audio.ui("click", 0.5, 1.2)
end
for i = 1, 5 do
	press("Weapon" .. i, function()
		choose(i)
	end)
end
press("NextWeapon", function()
	local n = #d.weapons
	local cur = if d.air then second or 0 else slot
	for k = 1, n do
		local i = (cur + k - 1) % n + 1
		if not d.air or weapon(i).kind ~= "gun" then
			choose(i)
			return
		end
	end
end)
press("Gear", function()
	if d.class == "jet" and not sim.onGround then
		sim.u.gear = if sim.u.gear > 0.5 then 0 else 1
		autoGear = false
		Audio.ui("launcher", 0.25, 0.6)
	end
end)
press("Flaps", function()
	sim.u.flaps = if sim.u.flaps > 0.5 then 0 else 1
	Audio.ui("click", 0.4, 0.8)
end)
press("Engine", function()
	if d.class == "heli" then
		sim.u.engineOn = not sim.u.engineOn
	end
end)
press("Flares", function()
	Net.Action:FireServer("Flares")
end)
press("Reload", function() -- fire extinguisher, or field repairs when there is no fire
	Net.Action:FireServer("Repair")
end)
press("Instructor", function()
	instructor = not instructor
	sim.u.limiter = instructor
	Controls.emit("Toast", if instructor then "Flight instructor and G/AoA limiter ON" else "Direct law: limiter OFF. Handle with care")
end)
press("Lock", function()
	if designated then
		designated = nil
	else
		wantTouch = true
	end
end)
Controls.on("Camera", function(down)
	if down and view and Controls.enabled then
		fp = not fp
		Camera.cut()
		headYaw, headPitch = 0, 0
	end
end)

-- physics, before the engine steps ------------------------------------------------------
function P.pre(dt: number)
	if not (view and P.driver and sim and view.root.Parent) then
		return
	end
	local u = sim.u
	local root = view.root
	local cf = root.CFrame
	sim.wet = ViewFx.wet
	local mv = Controls.move
	if not Controls.enabled then
		mv = Vector2.zero
	end
	if d.class == "jet" then
		u.throttle = clamp(u.throttle + Controls.lift * dt * 0.62, 0, 1.1)
		if Controls.touchThrottle then
			u.throttle = Controls.touchThrottle * 1.1
		end
		u.brake = if Controls.airbrake then 1 else 0
		local om = cf:VectorToObjectSpace(root.AssemblyAngularVelocity)
		local speed = root.AssemblyLinearVelocity.Magnitude
		local p, r, y = 0, 0, 0
		if instructor and Controls.device ~= "gamepad" then
			p, r, y = Flight.steer(cf, aim, om, speed)
		end
		if sim.onGround then
			local l = cf:VectorToObjectSpace(aim)
			y = clamp(math.atan2(l.X, -l.Z) * 1.6, -1, 1)
			r = 0
			if speed < d.vc * 0.42 then
				p = 0
			end
		end
		if Settings.touch and Controls.device == "touch" then
			mv = Vector2.zero -- the stick already steers the aim point
		end
		if abs(mv.Y) > 0.08 then
			p = -mv.Y * (if Settings.get("invertY") then -1 else 1)
		end
		if abs(mv.X) > 0.08 then
			r = mv.X
			if sim.onGround then
				y = mv.X
			end
		end
		if abs(Controls.rudder) > 0.05 then
			y = Controls.rudder
		end
		local low = sim.onGround or (speed < d.vc * 0.7 and cf.Y - P.world:height(cf.X, cf.Z) < 16)
		if low and instructor and sim.lean then -- no tail strikes on take-off and landing
			local lean = sim.lean + max(0, cf.Y - P.world:height(cf.X, cf.Z) - sim.rig.rideHeight - 1.5) * 0.03
			if cf.LookVector.Y > lean * 0.5 then
				p = min(p, (lean - cf.LookVector.Y) * 9 - om.X * 1.5)
			end
		end
		u.pitch, u.roll, u.yaw = p, r, y
		-- a new pilot should not have to remember the wheels on the way up
		if autoGear and instructor and not sim.onGround then
			local h = P.world:height(cf.X, cf.Z)
			if cf.Y - h > 55 and root.AssemblyLinearVelocity.Y > 8 then
				autoGear = false
				u.gear, u.flaps = 0, 0
				Audio.ui("launcher", 0.25, 0.6)
			end
		end
	elseif d.class == "heli" then
		local e = math.asin(clamp(aim.Y, -1, 1))
		local tilt = rad(d.tilt)
		u.pitch = clamp(mv.Y - (if instructor then e / tilt else 0), -1, 1)
		u.roll = clamp(mv.X, -1, 1)
		u.yaw = if abs(Controls.rudder) > 0.05 then Controls.rudder else Rotor.steer(cf, aim)
		u.collective = clamp(Controls.lift + (if Controls.touchThrottle then (Controls.touchThrottle - 0.5) * 2 else 0), -1, 1)
		-- fixed gear on the Hips and Havoc; the Hind and Alligator tuck theirs away
		if sim.info.agl and sim.info.agl > 40 then
			u.gear = 0
		elseif sim.info.agl and sim.info.agl < 26 then
			u.gear = 1
		end
	else
		u.throttle, u.steer = mv.Y, mv.X
		u.brake = if Controls.jump then 1 else 0
	end
	if not d.air and not view.dead then
		local vel = root.AssemblyLinearVelocity
		local through, keep, stopper, crack = Ram.sweep(view.type, d, cf, vel, dt)
		if through then
			local now = os.clock()
			local slow = stopper ~= nil and crack > 0.12 and now - (cool.crack or 0) > 0.45
			if #through > 0 or slow then
				if slow then
					cool.crack = now
				end
				-- open the hole here at once; the server decides what really broke
				for _, p in through do
					p.CanCollide = false
					task.delay(1.5, function()
						if p.Parent then
							p.CanCollide = true
						end
					end)
				end
				if #through > 0 then
					root.AssemblyLinearVelocity = vel * keep
					sim.setVel = nil
				end
				Net.Action:FireServer("Ram", through, if slow then stopper else nil, crack)
			end
		end
	end
	sim:step(dt)
end

-- shock wave from an explosion close by
function P.shove(id: number, push: Vector3, spin: Vector3)
	if view and view.id == id and P.driver and view.root.Parent then
		view.root.AssemblyLinearVelocity += push
		view.root.AssemblyAngularVelocity += spin
		if sim then
			sim.setVel = nil
		end
		Fx.shake(nil, math.min(push.Magnitude / 26, 1))
	end
end

function P.recoil(id: number, power: number)
	if view and view.id == id then
		view.recoil = 1
		Fx.shake(nil, 0.42)
		if P.driver and view.root.Parent then
			local gun = view:point("muzzle")
			local dir = if gun then gun.LookVector else view.cf.LookVector
			view.root.AssemblyLinearVelocity -= dir * power * 0.32
			local ax = view.cf.UpVector:Cross(dir)
			view.root.AssemblyAngularVelocity += ax * -power * 0.045
		end
	else
		local v = View.byId(id)
		if v then
			v.recoil = 1
		end
	end
end

-- weapons --------------------------------------------------------------------------------
local function firing(i: number, origin: CFrame, dir: Vector3)
	local w = weapon(i)
	local vel = view.vel * (if d.air then 1 else 0.5)
	Net.Fire:FireServer(i, origin.Position, dir)
	local sp = w.spread or 0
	local j = (dir + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * sp * 2).Unit
	Fx.tracer(w, origin.Position, j * w.speed + vel, { view.model })
	Fx.fire(w, origin.Position, dir, if w.rpm > 900 then 0.4 else 0.7)
	if (w.size or 0) >= 0.8 then
		Audio.gun(w.sound, origin.Position, 1.6)
	elseif os.clock() - (cool.snd or 0) > 0.07 then
		cool.snd = os.clock()
		Audio.gun(w.sound, origin.Position, 0.8, if w.size < 0.25 then 1.1 else 1)
	end
	if w.rpm > 200 then
		Fx.shake(nil, 0.05)
	end
end

local function muzzleOf(w): CFrame?
	if w.torpedo then
		shotIndex += 1
		return view:point(if shotIndex % 2 == 0 then "torpedoR" else "torpedoL")
	elseif w.mount == "turret" then
		return view:point(w.muzzle or "muzzle") or view:point("muzzle")
	elseif w.kind == "gun" then
		return view:point("gun")
	end
	-- rails and pylons: walk through the stores
	local a = view.template.attach
	local names = {}
	for i = 1, 6 do
		for _, s in { "R", "L" } do
			if a["store" .. i .. s] then
				table.insert(names, "store" .. i .. s)
			end
		end
	end
	if #names == 0 then
		return view.cf * CFrame.new(0, -2 * S, 0)
	end
	shotIndex = shotIndex % #names + 1
	return view:point(names[shotIndex])
end

-- mirrors the server: somebody must be left to pull the trigger, and the gun must work
local function armed(w): boolean
	local m = view.model
	return not m:GetAttribute("PilotOut") and (d.air or (not m:GetAttribute("NoGunner") and not (w.mount == "turret" and (m:GetAttribute("gun") or 1) <= 0.02)))
end

local function tryGun(i: number, want: boolean, dt: number)
	local w = weapon(i)
	local now = os.clock()
	if not want or ammo(i) <= 0 or now < (reloadAt[i] or 0) or not armed(w) then
		return false
	end
	local gap = 60 / w.rpm * haste
	local n = 0
	while (cool[i] or 0) <= now and n < 4 do
		cool[i] = max(cool[i] or 0, now - dt) + gap
		n += 1
		local m = muzzleOf(w)
		if m then
			local bore = if w.kind == "rocket" then view:point("muzzle") else m
			firing(i, m, if w.mount == "turret" then (bore or m).LookVector else view.cf.LookVector)
		end
	end
	return true
end

local function launch(i: number, dirOverride: Vector3?)
	local w = weapon(i)
	local now = os.clock()
	if ammo(i) <= 0 or not armed(w) then
		Audio.ui("click", 0.4, 0.6)
		cool[i] = now + 0.4
		return
	end
	if (cool[i] or 0) > now then
		return
	end
	if (w.seeker == "ir" or w.seeker == "radar") and not lock.locked then
		Audio.ui("click", 0.4, 0.6)
		cool[i] = now + 0.35
		return
	end
	if w.seeker == "laser" and not P.hud.designate then
		Audio.ui("click", 0.4, 0.6)
		Controls.emit("Toast", "Laser has no return. Put the aim point on the ground.")
		cool[i] = now + 1.5
		return
	end
	cool[i] = now + 60 / w.rpm * haste
	local m = muzzleOf(w) or view.cf
	local bore = if d.boat then view:point("muzzle") else m -- launchers on boats follow the gun
	local dir = dirOverride or (if w.mount == "turret" or w.torpedo then (bore or m).LookVector else view.cf.LookVector)
	Net.Action:FireServer("Launch", i, m.Position, dir, lock.id, if w.seeker == "laser" then P.hud.designate else nil)
	lock.t = lock.t * 0.4
end

-- lead point for a gun against a moving target
local function lead(from: Vector3, t, w)
	local rel = t.pos - from
	local tv = t.vel - view.vel * (if d.air then 1 else 0.5)
	local time = rel.Magnitude / w.speed
	for _ = 1, 3 do
		time = (rel + tv * time).Magnitude / w.speed
	end
	return t.pos + tv * time + Vector3.new(0, 0.5 * (w.gravity or 0.55) * 32 * time * time, 0), rel.Magnitude
end

local function enemies(range: number, test)
	local out = {}
	for v in View.list do
		if v.team ~= view.team and not v.down and v.ready and (v.model:GetAttribute("Pilot") or 0) ~= 0 then
			local rel = v.pos - view.pos
			local dist = rel.Magnitude
			if dist < range and test(v, dist, rel) then
				table.insert(out, { v = v, dist = dist, rel = rel })
			end
		end
	end
	return out
end

local function seek(w, dt)
	local best, score
	local look = view.cf.LookVector
	for _, e in enemies(w.range or 3000, function(v)
		return v.d.air
	end) do
		local off = math.deg(math.acos(clamp(look:Dot(e.rel.Unit), -1, 1)))
		local range = w.range * (if w.seeker == "radar" then 1 - (e.v.d.stealth or 0) else 0.72 + 0.28 * max(e.v.cf.LookVector:Dot(e.rel.Unit), 0) + 0.35 * clamp((e.v.throttle - 1) * 10, 0, 1))
		if off < w.cone and e.dist < range then
			local s = off + (if e.v.id == lock.id then -6 else 0)
			if not score or s < score then
				best, score = e.v, s
			end
		end
	end
	if best then
		if lock.id ~= best.id then
			lock.id, lock.t, lock.locked = best.id, 0, false
		end
		lock.t += dt
		if lock.t >= w.lock and not lock.locked then
			lock.locked = true
		end
	else
		lock.t = max(0, lock.t - dt * 3)
		if lock.t == 0 then
			lock.id = nil
		end
		lock.locked = false
	end
	return best
end

-- where an unguided bomb released now would land
local function impact(): Vector3?
	local p, v = view.pos - view.cf.UpVector * 4, view.vel + Vector3.new(0, -8, 0)
	proj.FilterDescendantsInstances = { view.model }
	for _ = 1, 90 do
		v += Vector3.new(0, -42 * 0.12, 0)
		local h = workspace:Raycast(p, v * 0.12, proj)
		if h then
			return h.Position
		end
		p += v * 0.12
		if p.Y < P.world.sea - 40 then
			return nil
		end
	end
	return nil
end

local function turnAim(dx: number, dy: number, freeze: boolean)
	if freeze then
		headYaw = clamp(headYaw - dx, -2.6, 2.6)
		headPitch = clamp(headPitch - dy, -1.1, 1.3)
		return
	end
	headYaw *= 0.86
	headPitch *= 0.86
	-- rotate in the camera's own frame so the aim never fights gimbal lock
	local cam = workspace.CurrentCamera.CFrame
	local rot = CFrame.fromAxisAngle(cam.UpVector, -dx) * CFrame.fromAxisAngle(cam.RightVector, -dy)
	aim = (rot:VectorToWorldSpace(aim)).Unit
end

function P.render(dt: number)
	if not view or not view.root.Parent then
		return
	end
	local h = P.hud
	local delta = Controls.take()
	if Settings.get("invertY") then
		delta = Vector2.new(delta.X, -delta.Y)
	end
	local zoom = Controls.zoom
	if zoom then
		delta *= 0.4
	end
	view.bare = fp or h.sight == true -- no outline when looking out of the vehicle
	h.weapon, h.lead, h.ccip, h.target, h.lockT, h.locked, h.designate, h.range = nil, nil, nil, nil, 0, false, h.designate, nil
	h.fp, h.zoom, h.view, h.sim, h.instructor, h.aim, h.driver, h.sight = fp, zoom, view, sim, instructor, nil, P.driver, false
	if not P.driver or view.dead then
		passengerYaw -= delta.X
		passengerPitch = clamp(passengerPitch - delta.Y, -1.2, 0.5)
		local L = if view.template.bounds then (view.template.bounds.z1 - view.template.bounds.z0) * S else 30
		if fp and P.driver and d.air then -- ride it down in the seat
			headYaw = clamp(headYaw - delta.X, -2.4, 2.4)
			headPitch = clamp(headPitch - delta.Y, -1.1, 1.2)
			Camera.cockpit(view, headYaw, headPitch, dt, false)
			Audio.tone("rwr_lock", false)
			return
		end
		view:hide("pilot", false)
		Audio.inside = 0
		Camera.behind(view.pos + Vector3.new(0, 5, 0), passengerYaw, passengerPitch, L * 1.15, dt, { view.model })
		Audio.tone("rwr_lock", false)
		return
	end
	local cam = workspace.CurrentCamera
	view:hide("pilot", fp)
	Audio.inside = if fp and (d.air or d.class ~= "car") then 1 else 0
	local u = sim.u
	local info = sim.info
	local fired = false
	if d.air then
		-- aim steering ------------------------------------------------------------
		local pad = Controls.device == "gamepad"
		if Controls.device == "touch" then
			local k = if d.class == "jet" then 1.15 else 1.3
			local s = Controls.stick
			turnAim(s.X * dt * k + delta.X, -s.Y * dt * k * (if Settings.get("invertY") then -1 else 1) + delta.Y, false)
		elseif pad and d.class == "jet" then
			aim = view.cf.LookVector
			turnAim(delta.X * 1.6, delta.Y * 1.6, true)
			headYaw *= if delta.Magnitude < 1e-4 then 0.94 else 1
			headPitch *= if delta.Magnitude < 1e-4 then 0.94 else 1
		else
			turnAim(delta.X, delta.Y, Controls.free)
		end
		if not instructor then
			aim = aim:Lerp(view.cf.LookVector, min(1, dt * 5)).Unit
		end
		if abs(Controls.move.Y) > 0.1 and d.class == "jet" and Controls.device == "keyboard" then
			aim = aim:Lerp(view.cf.LookVector, min(1, dt * 8)).Unit -- stick input drags the aim along
		end
		-- helicopters cannot pitch past their tilt limit, so neither can the aim point
		if d.class == "heli" then
			local y = clamp(aim.Y, -0.62, 0.42)
			local f = Vector3.new(aim.X, 0, aim.Z)
			aim = (f.Unit * math.sqrt(1 - y * y) + Vector3.new(0, y, 0)).Unit
		end
		h.aim = aim
		if fp then
			local l = view.cf:VectorToObjectSpace(aim)
			local follow = if Controls.free or pad then 0 else 0.35
			Camera.cockpit(view, headYaw - clamp(math.atan2(l.X, -l.Z), -1, 1) * follow, headPitch + clamp(math.asin(clamp(l.Y, -1, 1)), -0.8, 0.9) * follow - 0.02, dt, zoom)
		else
			local look = if abs(headYaw) + abs(headPitch) > 0.01 then (CFrame.lookAt(Vector3.zero, aim) * CFrame.Angles(0, headYaw, 0) * CFrame.Angles(headPitch, 0, 0)).LookVector else aim
			Camera.chaseAir(view, look, dt, zoom)
		end
		-- helicopter chin gun follows the aim point within its limits
		if d.class == "heli" then
			local l = view.cf:VectorToObjectSpace(aim)
			local fixed = d.id == "Ka-52"
			local ly = if fixed then clamp(math.atan2(-l.X, -l.Z), -0.16, 0.05) else clamp(math.atan2(-l.X, -l.Z), -1.9, 1.9)
			local le = clamp(math.asin(clamp(l.Y, -1, 1)), -0.95, 0.22)
			view.pose.yaw += clamp((ly - view.pose.yaw), -dt * 2.4, dt * 2.4)
			view.pose.elev += clamp((le - view.pose.elev), -dt * 1.8, dt * 1.8)
		end
		-- guns
		local gi = nil
		for i in d.weapons do
			if weapon(i).kind == "gun" then
				gi = i
				break
			end
		end
		if gi then
			fired = tryGun(gi, Controls.fire, dt)
			h.gun = gi
		end
		-- stores
		if second then
			local w = weapon(second)
			h.weapon = second
			h.designate = nil
			if w.seeker == "ir" or w.seeker == "radar" then
				h.target = seek(w, dt)
				h.lockT, h.locked = clamp(lock.t / w.lock, 0, 1), lock.locked
			elseif w.kind == "bomb" then
				h.ccip = impact()
			elseif w.seeker == "laser" then
				if designated then
					if typeof(designated) == "table" then
						h.designate = if designated.down then nil else designated.pos
						if designated.down then
							designated = nil
						end
					else
						h.designate = designated
					end
				else
					proj.FilterDescendantsInstances = { view.model }
					local hit = workspace:Raycast(cam.CFrame.Position, aim * 6500, proj)
					h.designate = hit and hit.Position
					if wantTouch and hit then
						local v = nil
						for _, e in enemies(7000, function(q)
							return (q.pos - hit.Position).Magnitude < 60
						end) do
							v = e.v
						end
						designated = v or hit.Position
						Audio.ui("rwr_search", 0.5, 1.6)
					end
				end
				h.held = designated ~= nil
			end
			wantTouch = false
			if Controls.launch then
				if w.kind == "rocket" then
					tryGun(second, true, dt)
				else
					launch(second)
				end
			end
			if w.seeker == "wire" then
				local now = os.clock()
				if now - guideAt > 0.06 then
					guideAt = now
					Net.Action:FireServer("Guide", view.pos, aim)
				end
			end
		end
		-- gun lead against the closest thing in front
		if gi then
			local gw = weapon(gi)
			local best, score
			for _, e in enemies(1500, function()
				return true
			end) do
				local s = 1 - cam.CFrame.LookVector:Dot(e.rel.Unit)
				if s < 0.2 and (not score or s < score) then
					best, score = e.v, s
				end
			end
			if best then
				h.lead, h.range = lead(view.pos, best, gw)
				h.leadView = best
			end
		end
		Audio.tone("rwr_search", h.target ~= nil and not h.locked, 0.25, 0.9 + h.lockT * 0.4)
		Audio.tone("rwr_lock", h.locked, 0.32, 1.1)
		Audio.tone("stall", info.stall == true and not sim.onGround, 0.5, 1)
		-- blood goes where the G sends it
		local g = info.g or 1
		h.strain = clamp((h.strain or 0) + (if g > 7 then (g - 6.6) * 0.16 elseif g < -2.2 then -(-g - 2) * 0.3 else 0) * dt, -1, 1)
		h.strain *= 1 - dt * (if abs(g) < 5 then 0.8 else 0.1)
		Sky.greyout = clamp(h.strain * 1.1 - 0.12, 0, 0.92)
		Sky.redout = clamp(-h.strain * 1.2, 0, 0.8)
		if info.stall or (g > 6 and fp) then
			Fx.shake(nil, dt * 1.5)
		end
	else
		-- ground ----------------------------------------------------------------------
		local w = weapon(slot)
		yaw -= delta.X
		pitch = clamp(pitch - delta.Y, -0.9, 0.62)
		local L = if view.template.bounds then (view.template.bounds.z1 - view.template.bounds.z0) * S else 22
		local dir = (CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)).LookVector
		if d.turret then
			-- aim at whatever the camera centre rests on
			local from = cam.CFrame.Position
			proj.FilterDescendantsInstances = { view.model }
			local hit = workspace:Raycast(from, dir * 3500, proj)
			local goal = if hit and (hit.Position - view.pos).Magnitude > 14 then hit.Position else from + dir * 2500
			h.range = if hit then (hit.Position - view.pos).Magnitude else nil
			local mz = view:nodeCF("gun")
			local mp = if mz then mz.Position else view.pos + Vector3.new(0, 6, 0)
			local flight = goal - mp
			-- ballistic computer: superelevate for the selected round
			if w and (w.kind == "gun" or w.kind == "rocket") then
				local t = flight.Magnitude / w.speed
				flight += Vector3.new(0, 0.5 * (w.gravity or 0.55) * 32 * t * t, 0)
			end
			local l = view.cf:VectorToObjectSpace(flight.Unit)
			local wy, we = math.atan2(-l.X, -l.Z), clamp(math.asin(clamp(l.Y, -1, 1)), rad(d.elev[1]), rad(d.elev[2]))
			local dy = (wy - view.pose.yaw + math.pi) % (2 * math.pi) - math.pi
			-- a damaged drive traverses slowly; with nobody at the controls nothing moves
			local drive = if view.model:GetAttribute("NoGunner") then 0 else max(view.model:GetAttribute("turret") or 1, 0.08)
			local slew = d.turret * dt * drive
			view.pose.yaw = (view.pose.yaw + clamp(dy, -slew, slew) + math.pi) % (2 * math.pi) - math.pi
			view.pose.elev += clamp(we - view.pose.elev, -0.6 * dt * drive, 0.6 * dt * drive)
			h.slewing = abs(dy) > 0.02
			-- where the barrel really points
			local bore = view:point("muzzle")
			if bore then
				h.bore = bore.Position + bore.LookVector * (h.range or 900)
			end
			h.goal = goal
		end
		local sight = d.turret and d.class ~= "car" and (zoom or fp)
		h.sight = sight == true
		view:hide("gun", h.sight)
		view:hide("barrel", h.sight)
		if sight then
			if Controls.wheel ~= 0 then
				zoomStep = clamp(zoomStep + (if Controls.wheel > 0 then 1 else -1), 1, 3)
			end
			local s = view:point("sight")
			if s then
				local fov = ({ 26, 13, 7 })[zoomStep]
				h.mag = ({ 3, 6, 12 })[zoomStep]
				Camera.sight(s.Position + s.LookVector * 1.2, dir, Vector3.yAxis, fov, dt)
			end
		elseif fp then
			Camera.cockpit(view, headYaw, headPitch, dt, zoom)
			local l = view.cf:VectorToObjectSpace(dir)
			headYaw, headPitch = math.atan2(-l.X, -l.Z), clamp(math.asin(clamp(l.Y, -1, 1)), -0.8, 0.8)
		else
			Camera.chaseGround(view, yaw, pitch, if d.boat then L * 0.8 + 22 else L * 1.35 + 9, dt, zoom)
		end
		if w then
			h.weapon = slot
			if w.kind == "gun" or w.kind == "rocket" then
				fired = tryGun(slot, Controls.fire, dt)
				h.reload = if w.rpm < 60 then clamp(max((cool[slot] or 0) - os.clock(), (reloadAt[slot] or 0) - os.clock()) / (60 / w.rpm * haste), 0, 1) else 0
			else
				h.reload = clamp(((cool[slot] or 0) - os.clock()) / (60 / w.rpm * haste), 0, 1)
				if Controls.fire then
					launch(slot)
				end
				local now = os.clock()
				if now - guideAt > 0.06 then
					guideAt = now
					Net.Action:FireServer("Guide", cam.CFrame.Position, dir)
				end
			end
		end
	end
	-- publish pose ---------------------------------------------------------------------
	local pose = view.pose
	pose.pitch, pose.rudder = u.pitch, u.yaw
	pose.roll = if d.air then u.roll else u.steer
	if d.class == "jet" then
		pose.throttle, pose.rpm = sim.spool, clamp(sim.spool, 0, 1)
	elseif d.class == "heli" then
		pose.throttle, pose.rpm = 0.5 + u.collective * 0.5, sim.rpm
	else
		pose.throttle = abs(u.throttle)
		pose.rpm = clamp(0.2 + view.vel.Magnitude / d.vmax * 0.65 + abs(u.throttle) * 0.22, 0, 1)
	end
	local f = 0
	if u.gear > 0.5 then
		f += Net.FLAG.gear
	end
	if u.brake > 0.4 then
		f += Net.FLAG.brake
	end
	if u.flaps > 0.5 then
		f += Net.FLAG.flaps
	end
	if fired then
		f += Net.FLAG.firing
	end
	pose.flags = f
	local now = os.clock()
	if now - poseAt > 1 / Config.NET_HZ then
		poseAt = now
		local b = buffer.create(Net.POSE)
		Net.writePose(b, 0, view.id, pose)
		Net.Input:FireServer(b)
	end
	h.cool, h.slot = cool, slot
	h.ammo = ammo
	h.info = info
end

return P
