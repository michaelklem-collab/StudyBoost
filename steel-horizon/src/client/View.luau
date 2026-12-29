--!nonstrict
--!native
-- What you see of a vehicle. The server only has invisible hull boxes; every client drives
-- a full articulated model over them: surfaces, gear, rotors, turret, suspension, tracks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Defs = require(Shared.Defs.Vehicles)
local Net = require(Shared.Net)
local Rig = require(Shared.Physics.Rig)
local Factory = require(script.Parent.Factory)
local Settings = require(script.Parent.Settings)
local Fx = require(script.Parent.Fx)
local S = Config.STUDS_PER_M
local V = {}
V.list = {}
V.sea = 0
local rad, clamp, max, min, abs = math.rad, math.clamp, math.max, math.min, math.abs
local ID = CFrame.identity

local folder = Instance.new("Folder")
folder.Name = "Views"
folder.Parent = workspace

local function angles(x, y, z)
	return CFrame.Angles(x, y, z)
end

-- how each node family moves. s = side sign for hinge-axis nodes (left hinges are mirrored)
local ANIM = {
	flap = function(v, n, s) return CFrame.fromAxisAngle(n.axis, s * rad(34) * v.flaps) end,
	slat = function(v, n, s) return CFrame.fromAxisAngle(n.axis, -s * rad(20) * v.slats) end,
	aileron = function(v, n, s) return CFrame.fromAxisAngle(n.axis, s * (-s * rad(22) * v.roll + rad(14) * v.flaps)) end,
	elevon = function(v, n, s) return CFrame.fromAxisAngle(n.axis, s * (rad(16) * v.pitch - s * rad(16) * v.roll + rad(8) * v.flaps)) end,
	stab = function(v, n, s) return CFrame.fromAxisAngle(n.axis, s * (-rad(20) * v.pitch - s * rad(7) * v.roll)) end,
	canard = function(v, n, s) return CFrame.fromAxisAngle(n.axis, s * (rad(14) * v.pitch - v.alpha * 0.4)) end,
	rudder = function(v, n) return CFrame.fromAxisAngle(n.axis, rad(24) * v.rudder) end,
	airbrake = function(v, n) return CFrame.fromAxisAngle(n.axis, -rad(52) * v.brake) end,
	nozzle = function(v, n, s) return CFrame.fromAxisAngle(n.axis, s * (-rad(13) * v.pitch - s * rad(6) * v.roll) * (v.d.tvc or 0)) end,
	gear = function(v, n, s) return CFrame.fromAxisAngle(n.axis, s * rad(n.gear or 0) * (1 - v.gear)) end,
	gearDoor = function(v, n, s) return CFrame.fromAxisAngle(n.axis, s * rad(n.gear or 0) * (1 - v.gear)) end,
	rotor = function(v, n) return angles(0, v.spin * (n.spin or 1), 0) end,
	tailRotor = function(v, n) return angles(v.spin * 4.6 * (n.spin or 1), 0, 0) end,
	turret = function(v)
		local c = angles(0, v.yaw, 0)
		if v.popped then -- ammunition cook-off throws the turret clear
			local t = os.clock() - v.popped
			local y = 40 * t - 24 * t * t
			local rest = -1.1 * S
			local land = (40 + math.sqrt(1600 + 96 * 1.1 * S)) / 48
			local k = min(t, land)
			return CFrame.new(5.5 * k, max(y, rest), 3.5 * k) * angles(k * 1.4, v.yaw + k, k * 1.9)
		end
		return c
	end,
	gun = function(v) return angles(v.elev, 0, 0) * CFrame.new(0, 0, v.recoil * 0.42 * S) end,
	steer = function(v, n) return CFrame.fromAxisAngle(n.axis, -v.steer * 2.2) end,
	radar = function(v) return angles(0, if v.dead then 0.6 else os.clock() * 2.1 % (2 * math.pi), 0) end,
	idler = function(v, _, s) return angles(-(if s > 0 then v.runR else v.runL) / S / 0.3, 0, 0) end,
	sprocket = function(v, _, s) return angles(-(if s > 0 then v.runR else v.runL) / S / 0.32, 0, 0) end,
}
ANIM.rotor2 = ANIM.rotor

local function program(t, rig, d)
	-- compile per-template node programs once
	if t.program then
		return t.program
	end
	local out = {}
	for i, n in t.nodes do
		local name = n.name
		local side = if string.match(name, "R%d*$") then 1 elseif string.match(name, "L%d*$") then -1 else 1
		local base = string.match(name, "^(%a-)[RLN]?%d*$")
		local fn = ANIM[name] or ANIM[base]
		local wheel
		if string.match(name, "^wheel") then
			base = "wheel"
			fn = nil
			for wi, w in rig.wheels do
				if w.name == name then
					wheel = wi
				end
			end
		end
		if d.class == "heli" and base == "gear" and not n.gear then
			fn = nil
		end
		local parent = if n.parent > 0 then t.nodes[n.parent] else nil
		out[i] = { n = n, name = name, base = base, side = side, fn = fn, wheel = wheel, parent = n.parent, rel = CFrame.new(n.pivot - (if parent then parent.pivot else Vector3.zero)) }
	end
	t.program = out
	return out
end

function V.new(model)
	local id = model:GetAttribute("Type")
	local d = Defs[id]
	if not d then
		return nil
	end
	local v = setmetatable({
		model = model, root = model.PrimaryPart, id = model:GetAttribute("Id") or 0, type = id, team = model:GetAttribute("Team"), d = d, rig = Rig.get(id, d),
		pose = { yaw = 0, elev = 0, throttle = 0, pitch = 0, roll = 0, rudder = 0, flags = 0, rpm = 0 },
		yaw = 0, elev = 0, pitch = 0, roll = 0, rudder = 0, steer = 0, flaps = 0, slats = 0, brake = 0, alpha = 0, throttle = 0, rpm = 0, recoil = 0, spin = math.random() * 6,
		gear = if model:GetAttribute("Airborne") then 0 else 1, runL = 0, runR = 0, comp = {}, cf = ID, pos = Vector3.zero, vel = Vector3.zero, g = 1, parts = {}, cfs = {}, near = true, links = {}, hidden = {},
	}, { __index = V })
	for i in v.rig.wheels do
		v.comp[i] = 0.4
	end
	v.key = v.id
	-- the paint can change: whoever takes a machine from the base brings his own
	local worn -- the template on show; v.template is the one wanted
	function v.letGo()
		if worn then
			worn.skinned[v] = nil
			Factory.release(worn)
			worn = nil
		end
	end
	local function coat()
		v.coat = model:GetAttribute("Paint")
		if v.template and v.template ~= worn then
			Factory.release(v.template) -- never got as far as being shown
		end
		local wanted
		wanted = Factory.vehicle(id, v.team, 10, function(t)
			task.defer(function()
				if v.dead_ or v.dead or v.template ~= t or worn == t then
					return
				end
				if v.holder then
					v:strip()
				end
				v.letGo()
				worn = t
				v:assemble(t)
			end)
		end, v.coat)
		v.template = wanted
		if v.own then
			Factory.sharpen(wanted)
		end
	end
	function v.done()
		if v.template ~= worn then
			Factory.release(v.template)
		end
		v.letGo()
	end
	coat()
	model:GetAttributeChangedSignal("Paint"):Connect(function()
		if not v.dead_ and not v.dead and v.ready and model:GetAttribute("Paint") ~= v.coat then
			coat()
		end
	end)
	V.list[v] = true
	v.sea = V.sea
	return v
end

local CLEAR = { glass = true, hudGlass = true, burner = true, rotorDisc = true, rotor = true, bladeTip = true }
function V:assemble(t)
	self.program = program(t, self.rig, self.d)
	self.world = table.create(#t.nodes, ID)
	self.holder = Instance.new("Folder")
	self.holder.Name = self.type
	-- everything opaque sits in one model, so that a single outline runs around the vehicle
	self.shell = Instance.new("Model")
	self.shell.Name = "Shell"
	self.shell.Parent = self.holder
	self.items = {}
	for i, n in t.nodes do
		for _, q in n.parts do
			local p = q.part:Clone()
			if q.mat == "body" and t.skin then
				t.skin:Clone().Parent = p
				p.Color = Color3.new(1, 1, 1)
			end
			p.CFrame = self.root.CFrame
			local home = if p.Transparency > 0.05 or CLEAR[q.mat] then self.holder else self.shell
			p.Parent = home
			table.insert(self.items, { home = home, part = p, node = i, offset = q.offset, mat = q.mat, small = q.small, base = p.Transparency, name = n.name })
		end
	end
	-- paint arrives after the geometry, and again if a sharper version is made
	t.skinned[self] = function(sa)
		for _, it in self.items or {} do
			if it.mat == "body" then
				local old = it.part:FindFirstChildOfClass("SurfaceAppearance")
				if old then
					old:Destroy()
				end
				local new = sa:Clone()
				if self.burnt then
					new.Color = Color3.fromRGB(52, 46, 42)
				else
					it.part.Color = Color3.new(1, 1, 1)
				end
				new.Parent = it.part
			end
		end
	end
	self.holder.Parent = folder
	self.ready = true
	self.lastNear = nil
end

-- take the drawn parts away, before others take their place
V.onStrip = nil :: any -- ViewFx.stop
function V:strip()
	if V.onStrip then
		V.onStrip(self)
	end
	self.holder:Destroy()
	self.holder, self.items, self.ready = nil, nil, false
	self.hidden = {}
end

function V:destroy()
	if self.dead_ then
		return
	end
	self.dead_ = true
	V.list[self] = nil
	self.done()
	if self.holder then
		self.holder:Destroy()
	end
	for _, l in self.links do
		l:Destroy()
	end
	self.items = nil
end

-- hide or show every part of a node family (first-person hides the pilot's own body)
function V:hide(name: string, on: boolean)
	if not on and self.lost and self.lost[name] then
		return -- it has come off
	end
	if self.hidden[name] == on then
		return
	end
	self.hidden[name] = on
	if self.items then
		for _, it in self.items do
			if it.name == name then
				Factory.each(it.part, function(p)
					p.LocalTransparencyModifier = if on then 1 else 0
				end)
				if it.home == self.shell and it.part.Parent then -- no outline around what is not there
					it.part.Parent = if on then self.holder else self.shell
				end
			end
		end
	end
end

function V:point(name: string): (CFrame?, any)
	local a = self.template.attach and self.template.attach[name]
	if not a or not self.ready then
		return nil
	end
	local i = self.template.index[a.node] or 1
	local n = self.template.nodes[i]
	local cf = self.world[i]
	local p = Vector3.new(a.pos.x, a.pos.y, a.pos.z) * S - n.pivot
	local dir = Vector3.new(a.dir.x, a.dir.y, a.dir.z)
	local at = cf:PointToWorldSpace(p)
	local wd = cf:VectorToWorldSpace(dir)
	local up = if abs(dir.Y) > 0.9 then cf.LookVector else cf.UpVector
	return CFrame.lookAt(at, at + wd, up), a
end

function V:nodeCF(name: string): CFrame?
	local i = self.ready and self.template.index[name]
	return i and self.world[i]
end

-- animated track links ------------------------------------------------------------------
local linkBase
local function trackTable(tr)
	if tr.frames then
		return tr
	end
	-- uniform samples along the closed path
	local pts = tr.path
	local L = 0
	local seg = {}
	for i = 1, #pts do
		local a, b = pts[i], pts[i % #pts + 1]
		local l = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
		seg[i] = { a, b, l, L }
		L += l
	end
	local count = max(20, math.floor(L / 0.19 + 0.5))
	local M = count * 6
	local frames = table.create(M)
	local k = 1
	for i = 0, M - 1 do
		local s = i / M * L
		while k < #seg and s > seg[k][4] + seg[k][3] do
			k += 1
		end
		local q = seg[k]
		local t = clamp((s - q[4]) / max(q[3], 1e-6), 0, 1)
		local z, y = q[1][1] + (q[2][1] - q[1][1]) * t, q[1][2] + (q[2][2] - q[1][2]) * t
		local a = math.atan2(q[2][2] - q[1][2], q[2][1] - q[1][1])
		frames[i + 1] = CFrame.new(tr.x * S, y * S, z * S) * angles(-a, 0, 0)
	end
	-- which way round is "forward": the bottom run must move aft
	local low, dir = 1e9, 1
	for i = 1, #pts do
		local a, b = pts[i], pts[i % #pts + 1]
		if a[2] + b[2] < low and abs(b[1] - a[1]) > 0.3 then
			low, dir = a[2] + b[2], if b[1] > a[1] then 1 else -1
		end
	end
	tr.frames, tr.count, tr.L, tr.dir, tr.M = frames, count, L * S, dir, M
	return tr
end

function V:trackLinks(on: boolean)
	if on == (self.linked == true) then
		return
	end
	self.linked = on
	for _, name in { "cleatsL", "cleatsR" } do
		self:hide(name, on)
	end
	if on then
		if not linkBase then
			linkBase = Instance.new("Part")
			linkBase.Anchored, linkBase.CanCollide, linkBase.CanQuery, linkBase.CanTouch, linkBase.CastShadow = true, false, false, false, false
			linkBase.Material = Enum.Material.SmoothPlastic
			linkBase.Color = Color3.fromRGB(78, 76, 80)
		end
		for _, side in { "L", "R" } do
			local tr = trackTable(self.template.tracks[side])
			for _ = 1, tr.count do
				local p = linkBase:Clone()
				p.Size = Vector3.new(tr.w * S, tr.th * 2.1 * S, tr.L / tr.count * 0.72)
				p.Parent = self.holder
				if self.lost and self.lost["track" .. side] then
					p.Transparency = 1
				end
				table.insert(self.links, p)
			end
		end
	else
		for _, l in self.links do
			l:Destroy()
		end
		table.clear(self.links)
	end
end

-- per-frame ---------------------------------------------------------------------------------
local bulkP, bulkC = {}, {}
local count = 0
local wheelRay = RaycastParams.new()
wheelRay.FilterType = Enum.RaycastFilterType.Exclude
wheelRay.CollisionGroup = "Vehicle"
wheelRay.IgnoreWater = true

function V:frame(dt: number, cam: Vector3, look: Vector3)
	local root = self.root
	if not root or not root.Parent then
		return
	end
	local d, pose = self.d, self.pose
	local cf = root.CFrame
	local vel = root.AssemblyLinearVelocity
	if self.vel and dt > 0 then -- felt load factor, for vapour and rigs on other people's jets
		local a = (vel - self.vel) / dt
		self.g += (cf.UpVector:Dot(a) / Config.AIR_GRAVITY + cf.UpVector.Y - self.g) * min(1, dt * 5)
	end
	self.cf, self.pos, self.vel = cf, cf.Position, vel
	local lv = cf:VectorToObjectSpace(vel)
	local speed = vel.Magnitude
	self.dist = (cam - self.pos).Magnitude
	self.dead = self.model:GetAttribute("Dead") == true
	self.down = self.dead or self.model:GetAttribute("Doomed") == true
	local flags = pose.flags or 0
	-- smoothing towards the last network pose
	local k = if self.own then 1 else min(1, dt * 12)
	local dy = (pose.yaw - self.yaw + math.pi) % (2 * math.pi) - math.pi
	self.yaw = (self.yaw + dy * k + math.pi) % (2 * math.pi) - math.pi
	self.elev += (pose.elev - self.elev) * k
	local ks = min(1, dt * 11)
	self.pitch += (pose.pitch - self.pitch) * ks
	self.roll += (pose.roll - self.roll) * ks
	self.rudder += (pose.rudder - self.rudder) * ks
	self.throttle += (pose.throttle - self.throttle) * ks
	self.rpm += (pose.rpm - self.rpm) * min(1, dt * 5)
	self.recoil = max(0, self.recoil - dt * 2.6)
	if d.class == "jet" then
		self.alpha = if speed > 25 then math.atan2(-lv.Y, max(-lv.Z, 1)) else 0
		local g = if bit32.btest(flags, Net.FLAG.gear) then 1 else 0
		self.gear += clamp(g - self.gear, -dt * 0.45, dt * 0.45)
		local fl = if bit32.btest(flags, Net.FLAG.flaps) then 1 else 0
		self.flaps += clamp(fl - self.flaps, -dt * 0.6, dt * 0.6)
		self.slats += (clamp(self.alpha * 3.2 + fl * 0.6, 0, 1) - self.slats) * ks
		self.brake += ((if bit32.btest(flags, Net.FLAG.brake) then 1 else 0) - self.brake) * min(1, dt * 4)
	elseif d.class == "heli" then
		self.spin = (self.spin + dt * 27 * self.rpm) % (math.pi * 200)
		local g = if bit32.btest(flags, Net.FLAG.gear) then 1 else 0
		self.gear += clamp(g - self.gear, -dt * 0.45, dt * 0.45)
	else
		self.steer += (pose.roll - self.steer) * min(1, dt * 7)
		local w = cf:VectorToObjectSpace(root.AssemblyAngularVelocity).Y
		local f = -lv.Z
		local half = 1.4 * S
		self.runL += (f - w * half) * dt
		self.runR += (f + w * half) * dt
	end
	if not self.ready then
		return
	end
	-- Only pay for what is on screen. Anything behind the camera waits; distant machines
	-- refresh every other frame.
	local to = self.pos - cam
	local seen = self.own or self.dist < 90 or to:Dot(look) > self.dist * 0.3
	self.seen = seen
	self.beat = (self.beat or 0) + 1
	if self.world[1] ~= ID and (not seen or (self.dist > 1100 and self.beat % 2 == 0)) then
		return
	end
	local q = Settings.q()
	local near = self.dist < q.far or self.own
	if near ~= self.lastNear then
		self.lastNear = near
		for _, it in self.items do
			if it.small then
				it.part.Parent = if not near then nil elseif self.hidden[it.name] then self.holder else it.home
			end
		end
	end
	-- suspension: own vehicle uses its simulation, close neighbours cast their own rays
	local rig = self.rig
	if not d.air then
		if self.sim and self.sim.info.compress then
			for i, c in self.sim.info.compress do
				self.comp[i] += (c - self.comp[i]) * min(1, dt * 26)
			end
		elseif self.dist < 240 then
			wheelRay.FilterDescendantsInstances = { self.model }
			self.tick = ((self.tick or 0) + 1) % 2
			for i, w in rig.wheels do
				if i % 2 == self.tick then
					local h = workspace:Raycast(cf:PointToWorldSpace(w.pos), -cf.UpVector * (w.r + w.travel), wheelRay)
					self.aim = self.aim or {}
					self.aim[i] = if h then clamp((w.r + w.travel - h.Distance) / w.travel, 0, 1.2) else 0
				end
				local a = self.aim and self.aim[i] or 0.4
				self.comp[i] += (a - self.comp[i]) * min(1, dt * 14)
			end
		end
	end
	-- node transforms
	local world = self.world
	local base = cf * CFrame.new(rig.offset)
	for i, p in self.program do
		local parent = if p.parent > 0 then world[p.parent] else base
		local c = parent * p.rel
		if p.wheel then
			local w = rig.wheels[p.wheel]
			local roll = (if p.side > 0 then self.runR else self.runL) / w.r
			c *= CFrame.new(0, (self.comp[p.wheel] - 0.4) * w.travel, 0) * angles(0, -self.steer * rad(d.steer or 0) * (w.steer or 0), 0) * angles(-roll, 0, 0)
		elseif p.fn then
			c *= p.fn(self, p.n, p.side)
		end
		world[i] = c
	end
	-- rotor blur
	if d.class == "heli" then
		local blur = clamp((self.rpm - 0.25) / 0.5, 0, 1)
		if abs(blur - (self.blur or -1)) > 0.02 then
			self.blur = blur
			for _, it in self.items do
				local tr = if it.mat == "rotorDisc" then 1 - (1 - it.base) * blur elseif it.mat == "rotor" or it.mat == "bladeTip" then 0.45 * blur else nil
				if tr then
					Factory.each(it.part, function(p)
						p.Transparency = tr
					end)
				end
			end
		end
	elseif d.class == "jet" then
		local stowed = self.gear < 0.02
		if stowed ~= self.stowed then
			self.stowed = stowed
			for _, n in { "gearN", "gearR", "gearL" } do
				self:hide(n, stowed)
			end
		end
	end
	local solid = not Factory.meshes
	for _, it in self.items do
		if near or not it.small then
			if solid then -- welded groups follow their root's CFrame
				it.part.CFrame = world[it.node] * it.offset
			else
				count += 1
				bulkP[count], bulkC[count] = it.part, world[it.node] * it.offset
			end
		end
	end
	if d.tracked and self.template.tracks then
		self:trackLinks(self.dist < q.links)
		if self.linked then
			local li = 0
			for _, side in { "L", "R" } do
				local tr = self.template.tracks[side]
				local run = if side == "L" then self.runL else self.runR
				local o = (run / tr.L * tr.dir) % 1
				for j = 0, tr.count - 1 do
					li += 1
					count += 1
					local fr = tr.frames[math.floor((j / tr.count + o) % 1 * tr.M) + 1]
					bulkP[count], bulkC[count] = self.links[li], base * fr
				end
			end
		end
	end
end

-- Dark outlines around the nearest vehicles. Each one costs a little, so there is a limit.
local ringAt = 0
local function outlines()
	local limit = if Settings.get("outlines") then Settings.q().outlines else 0
	local list = {}
	for v in V.list do
		if v.ready and v.seen ~= false and (v.dist or 1e9) < 420 and not v.bare and not v.burnt then
			table.insert(list, v)
		elseif v.ring then
			v.ring.Enabled = false
		end
	end
	table.sort(list, function(a, b)
		return a.dist < b.dist
	end)
	for i, v in list do
		if i <= limit and not v.ring then
			local h = Instance.new("Highlight")
			h.FillTransparency, h.OutlineTransparency = 1, 0.1
			h.OutlineColor = Color3.fromRGB(22, 26, 38)
			h.DepthMode = Enum.HighlightDepthMode.Occluded
			h.Adornee = v.shell
			h.Parent = v.holder
			v.ring = h
		end
		if v.ring then
			v.ring.Enabled = i <= limit
		end
	end
end

function V.updateAll(dt: number, cam: Vector3)
	if os.clock() > ringAt then
		ringAt = os.clock() + 0.25
		outlines()
	end
	local look = workspace.CurrentCamera.CFrame.LookVector
	count = 0
	for v in V.list do
		v:frame(dt, cam, look)
	end
	for i = count + 1, #bulkP do
		bulkP[i], bulkC[i] = nil, nil
	end
	if count > 0 then
		workspace:BulkMoveTo(bulkP, bulkC, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function V.byId(id: number)
	for v in V.list do
		if v.id == id and v.id ~= 0 then
			return v
		end
	end
	return nil
end

function V.readPoses(b)
	for o = 0, buffer.len(b) - Net.POSE, Net.POSE do
		local id, p = Net.readPose(b, o)
		local v = V.byId(id)
		if v and not v.own then
			v.pose = p
		end
	end
end

-- What can come off, by class. Damage picks from the list; repairs put it back.
local LOOSE = {
	jet = { "aileron", "flap", "slat", "elevon", "stab", "rudder", "canard", "airbrake" },
	heli = { "tailRotor", "gearDoor", "gear" },
	boat = { "radar" },
	ground = { "wheel" },
}
-- throws one part off, preferably from the given side (-1 left, 1 right). Returns its node name.
function V:shed(side: number?, vel: Vector3?): string?
	if not self.items or not self.program or self.dist and self.dist > 900 then
		return nil
	end
	self.lost = self.lost or {}
	local kinds = LOOSE[self.d.class] or LOOSE.ground
	local list = {}
	for i, p in self.program do
		if p.fn or p.wheel then
			if table.find(kinds, p.base) and not self.lost[p.name] and (not side or p.side == side) and not (p.base == "wheel" and self.d.tracked and #self.rig.wheels < 6) then
				table.insert(list, i)
			end
		end
	end
	if #list == 0 then
		return nil
	end
	local at = list[math.random(#list)]
	local p = self.program[at]
	self.lost[p.name] = true
	local out = {}
	local cf = self.world[at]
	for _, it in self.items do
		if it.node == at and it.part.Parent then
			local c = it.part:Clone()
			c.CFrame = cf * it.offset
			table.insert(out, c)
		end
	end
	local out2 = (cf.Position - self.pos)
	local push = (if out2.Magnitude > 0.1 then out2.Unit else Vector3.yAxis) * (10 + math.random() * 14) + Vector3.new(0, 14 + math.random() * 12, 0)
	Fx.piece(out, cf, (vel or self.vel) * 0.75 + push, 9)
	self:hide(p.name, true)
	return p.name
end

-- Breaks off a whole section: the named nodes and everything mounted on them, in one piece.
function V:snap(names: { string }, push: Vector3)
	if not self.items or not self.program or not self.world then
		return
	end
	self.lost = self.lost or {}
	local gone, first = {}, nil
	for i, p in self.program do
		if table.find(names, p.name) or (p.parent > 0 and gone[p.parent]) then
			gone[i] = true
			first = first or i
		end
	end
	if not first then
		return
	end
	local out = {}
	local far = self.dist and self.dist > 1500
	for _, it in self.items do
		if gone[it.node] and it.part.Parent and not self.lost[it.name] and it.mat ~= "rotorDisc" and not far then
			local c = it.part:Clone()
			c.CFrame = self.world[it.node] * it.offset
			table.insert(out, c)
		end
	end
	-- the biggest piece carries the rest
	table.sort(out, function(p, q)
		return p.Size.Magnitude > q.Size.Magnitude
	end)
	local cf = if out[1] then out[1].CFrame else self.world[first]
	if #out > 0 then
		Fx.piece(out, cf, self.vel * 0.86 + push, 12)
	end
	for i in gone do
		self.lost[self.program[i].name] = true
		self:hide(self.program[i].name, true)
	end
	self.wounds = self.wounds or {}
	table.insert(self.wounds, self.cf:PointToObjectSpace(self.world[first].Position))
end

-- which nodes make up a section
function V:section(m: string): { string }
	local d, out = self.d, {}
	local side = string.sub(m, -1)
	if m == "wingL" or m == "wingR" then
		table.insert(out, m)
		local w = self.template.index[m]
		local root = w and abs(self.template.nodes[w].pivot.X) or 0
		for _, p in self.program do -- stores hang below the wing without being mounted on it
			if p.base == "store" and p.side == (if side == "R" then 1 else -1) then
				local x = 0
				for _, q in p.n.parts do
					x = max(x, abs((q.offset.Position + p.n.pivot).X))
				end
				if x > root then
					table.insert(out, p.name)
				end
			end
		end
	elseif m == "tail" then
		for _, p in self.program do
			if p.base == "fin" or p.base == "stab" or p.base == "rudder" or p.name == "boom" or string.match(p.name, "^tailRotor") then
				table.insert(out, p.name)
			end
		end
	elseif m == "rotor" then
		out = { "rotor", "rotorDisc", "rotor2", "rotor2Disc" }
	elseif d.tracked then
		out = { "track" .. side, "cleats" .. side }
	end
	return out
end

-- keeps the missing parts in step with the state of the modules
local MODS = { { "wingL", -1 }, { "wingR", 1 }, { "tail", nil }, { "trackL", -1 }, { "trackR", 1 }, { "rotor", nil } }
function V:tear()
	self.torn = self.torn or {}
	for _, m in MODS do
		local name, side = m[1], m[2]
		local v = self.model:GetAttribute(name) or 1
		local stage = if v <= 0.02 then 2 elseif v < 0.5 then 1 else 0
		local old = self.torn[name] or 0
		if stage > old then
			self.torn[name] = stage
			if stage == 2 and (self.d.air or self.d.tracked) then
				local out = if side then self.cf.RightVector * side else self.cf.UpVector
				local up = self.cf.UpVector
				self:snap(self:section(name), if self.d.air then out * (14 + math.random() * 12) + up * (8 + math.random() * 14) else out * 5 + up * 3)
				if name == "trackL" or name == "trackR" then
					self.wounds = nil
					for i, l in self.links do
						if (i > #self.links / 2) == (name == "trackR") then
							l.Transparency = 1
						end
					end
				else
					Fx.burst("metal", self.cf, 1.6, 2)
				end
			else
				self:shed(side)
			end
		elseif v > 0.6 and old > 0 then
			self.torn[name] = nil
			if self.lost then
				local lost = self.lost
				self.lost, self.wounds = {}, nil
				for n in lost do
					self:hide(n, false)
				end
				self:trackLinks(false)
			end
		end
	end
end

-- wreck look: scorch everything once
function V:scorch()
	if self.burnt or not self.items then
		return
	end
	self.burnt = true
	for _, it in self.items do
		if it.mat == "glass" or it.mat == "burner" then
			Factory.each(it.part, function(p)
				p.Transparency = 1
			end)
		else
			local sa = it.part:FindFirstChildOfClass("SurfaceAppearance")
			if sa then
				sa.Color = Color3.fromRGB(52, 46, 42)
			end
			Factory.each(it.part, function(p)
				p.Color = p.Color:Lerp(Color3.fromRGB(26, 23, 21), 0.85)
			end)
		end
	end
end

return V
