--!nonstrict
-- Infantry on the client: first-person rifleman, everyone's kit, parachutes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local WDefs = require(Shared.Defs.Weapons)
local Kits = require(Shared.Defs.Kits)
local Net = require(Shared.Net)
local Controls = require(script.Parent.Controls)
local Camera = require(script.Parent.CameraRig)
local Factory = require(script.Parent.Factory)
local Armoury = require(script.Parent.Armoury)
local Fx = require(script.Parent.Fx)
local Audio = require(script.Parent.Audio)
local Hud = require(script.Parent.Hud)
local View = require(script.Parent.View)
local Settings = require(script.Parent.Settings)
local I = {}
local me = Players.LocalPlayer
local kit = Kits[Kits.DEFAULT] -- what I carry; the server decides
local yaw, pitch = 0, 0
local slot = 1
local cool, kick, sway, ads = 0, 0, Vector3.zero, 0
local reloadT = 0
local held, heldParts = nil, {}
local current = nil
local throwAt, trigger, throwing, drawT = -10, false, "Frag", 0
local state = { weapon = WDefs[kit.arms[1]], mag = 30, reserve = 0, health = 100, bloom = 0, lock = 0, frags = 0, smokes = 0, arms = {} } :: any
local rgb = Color3.fromRGB

-- kit meshes, metres, -Z forward ---------------------------------------------------------
local RECIPE = {
	helmet = function(M, _, V)
		M:mat("canvas"):lathe(V(0, 0.02, 0), V(0, 1, 0), { { 0, 0.236 }, { 0.05, 0.232 }, { 0.13, 0.2 }, { 0.19, 0.13 }, { 0.215, 0.02 } }, 16)
		M:mat("dark"):box(V(0, 0.09, -0.225), V(0.07, 0.06, 0.03)):cyl(V(-0.235, 0.0, 0.01), V(-0.18, 0.0, 0.01), 0.055, 0.06, 10):cyl(V(0.18, 0.0, 0.01), V(0.235, 0.0, 0.01), 0.06, 0.055, 10)
	end,
	vest = function(M, _, V)
		M:mat("canvas"):box(V(0, 0, -0.19), V(0.52, 0.56, 0.09)):box(V(0, 0.02, 0.2), V(0.54, 0.6, 0.12))
		M:mat("fabric")
		for i = -1, 1 do
			M:box(V(i * 0.16, -0.14, -0.26), V(0.13, 0.2, 0.07))
		end
		M:box(V(-0.16, 0.14, -0.25), V(0.14, 0.12, 0.05)):box(V(0, 0.05, 0.3), V(0.4, 0.44, 0.12))
		M:mat("dark"):cyl(V(0.2, 0.1, -0.24), V(0.2, 0.42, -0.24), 0.006, 0.004, 5):box(V(0.2, 0.08, -0.25), V(0.07, 0.14, 0.05))
	end,
	canopy = function(M, _, V)
		-- round canopy with alternating gores and rigging lines
		local n = 24
		for i = 0, n - 1 do
			local a0, a1 = i / n * math.pi * 2, (i + 1) / n * math.pi * 2
			local prev0, prev1
			M:mat(if i % 2 == 0 then "canvas" else "white")
			for k = 0, 6 do
				local t = k / 6 * math.rad(76)
				local r, y = math.sin(t) * 4.4, math.cos(t) * 3.1
				local p0, p1 = V(math.cos(a0) * r, 7 + y, math.sin(a0) * r), V(math.cos(a1) * r, 7 + y, math.sin(a1) * r)
				if prev0 then
					M:emit({ prev0, p1, prev1, prev0, p0, p1 }, true)
					M:emit({ prev0, prev1, p1, prev0, p1, p0 }, true)
				end
				prev0, prev1 = p0, p1
			end
			if i % 3 == 0 then
				M:mat("dark"):cyl(V(0, 1.2, 0), prev0, 0.012, 0.012, 4)
			end
		end
	end,
}
-- a weapon as others see it, without the arms that belong to the first-person view
function I.model(id: string)
	return Factory.prop("tp_" .. id, function(M, P, V)
		M.bare = true
		Armoury.RECIPE[id](M, P, V)
	end)
end

local function attach(prop, to, off: CFrame, parent)
	local made = Factory.clone(prop, parent)
	for _, q in made do
		q.part.Anchored = false
		q.part.Massless = true
		q.part.CFrame = to.CFrame * off * q.offset
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = to, q.part
		w.Parent = q.part
		if to:IsDescendantOf(me.Character or workspace.Terrain) then
			q.part.LocalTransparencyModifier = 1
		end
	end
	return made
end

local function equip(char)
	local head, torso, hand = char:WaitForChild("Head", 6), char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso"), char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	if not (head and torso) or char:GetAttribute("Kitted") then
		return
	end
	char:SetAttribute("Kitted", true)
	attach(Factory.prop("helmet", RECIPE.helmet), head, CFrame.new(0, 0.12, 0), char)
	attach(Factory.prop("vest", RECIPE.vest), torso, CFrame.new(), char)
	if hand then
		local shown, parts = nil, {}
		local function swap()
			local id = char:GetAttribute("Held") or "AK74"
			if id == shown or not Armoury.RECIPE[id] or not char.Parent then
				return
			end
			shown = id
			for _, q in parts do
				q.part:Destroy()
			end
			local tube = WDefs[id].hold == "tube"
			parts = attach(I.model(id), hand, CFrame.new(0, -0.2, if tube then -0.9 else -0.5) * CFrame.Angles(math.rad(-90), 0, 0), char)
		end
		char:GetAttributeChangedSignal("Held"):Connect(swap)
		swap()
	end
end

local chutes = {}
local function chute(char)
	local on = char:GetAttribute("Chute")
	if on and not chutes[char] then
		chutes[char] = { parts = Factory.clone(Factory.prop("canopy", RECIPE.canopy), Fx.folder), t = 0 }
	elseif not on and chutes[char] then
		for _, p in chutes[char].parts do
			p.part:Destroy()
		end
		chutes[char] = nil
	end
end

local function watch(p)
	local function added(char)
		if char:GetAttribute("Side") then
			task.spawn(equip, char)
		end
		char:GetAttributeChangedSignal("Side"):Connect(function()
			equip(char)
		end)
		char:GetAttributeChangedSignal("Chute"):Connect(function()
			chute(char)
		end)
		chute(char)
		char.Destroying:Connect(function()
			char:SetAttribute("Chute", nil)
			chute(char)
		end)
	end
	p.CharacterAdded:Connect(added)
	if p.Character then
		task.spawn(added, p.Character)
	end
end
for _, p in Players:GetPlayers() do
	watch(p)
end
Players.PlayerAdded:Connect(watch)

local function hold(id: string?)
	if held == id then
		return
	end
	for _, p in heldParts do
		p.part:Destroy()
	end
	heldParts = {}
	held = id
	if id then
		heldParts = Factory.clone(Factory.prop("fp_" .. id, Armoury.RECIPE[id]), workspace.CurrentCamera)
		for _, p in heldParts do
			p.part.CastShadow = false
		end
	end
end

function I.active(): boolean
	local char = me.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0 and not me:GetAttribute("Lobby") and me:GetAttribute("Vehicle") == nil and char.PrimaryPart ~= nil
end

local function weapon()
	return WDefs[kit.arms[slot] or kit.arms[1]]
end

local function reload()
	local w = weapon()
	if I.active() and reloadT <= 0 and state.mag < w.mag and state.reserve > 0 then
		reloadT = w.reload
		Net.Action:FireServer("Reload", slot)
		Audio.ui("click", 0.6, 0.7)
	end
end
Controls.on("Reload", function(d)
	if d and Controls.enabled then
		reload()
	end
end)
local function draw(i: number)
	if kit.arms[i] and i ~= slot then
		slot, reloadT, state.lock, state.target = i, 0, 0, nil
		drawT, cool = 1, 0 -- the launcher's slow cycle must not hold up the pistol
		Net.Action:FireServer("Hold", i)
		Audio.ui("click", 0.4, 1.3)
	end
end
for i = 1, 3 do
	Controls.on("Weapon" .. i, function(d)
		if d and I.active() and Controls.enabled then
			draw(i)
		end
	end)
end
Controls.on("NextWeapon", function(d)
	if d and I.active() then
		draw(slot % #kit.arms + 1)
	end
end)
-- G throws a fragmentation grenade, H a smoke grenade, whatever is in the hands
local function throw(kind: string)
	local left = me:GetAttribute(if kind == "Frag" then "Frags" else "Smokes") or 0
	if not I.active() or not Controls.enabled or state.chute or os.clock() - throwAt < 0.95 then
		return
	end
	if left <= 0 then
		Hud.toast(if kind == "Frag" then "No grenades left." else "No smoke left.")
		return
	end
	throwAt, reloadT = os.clock(), 0
	throwing = kind
	Audio.ui("click", 0.7, 1.6) -- the pin
	task.delay(0.28, function()
		local cam = workspace.CurrentCamera.CFrame
		if I.active() then
			Net.Action:FireServer("Throw", kind, cam.Position, cam.LookVector)
			Audio.at("flyby", cam.Position, 0.25, 2.2, 120)
		end
	end)
end
Controls.on("Gear", function(d)
	if d then
		throw("Frag")
	end
end)
Controls.on("Flaps", function(d)
	if d then
		throw("Smoke")
	end
end)
Controls.on("Enter", function(d)
	if d and I.active() and state.near then
		Net.Action:FireServer("Enter", state.near.id)
	end
end)

local function shoot(w, cam: CFrame)
	local muzzle = cam * CFrame.new(0.35 * (1 - ads), -0.3 * (1 - ads) - 0.1, -2.6)
	if w.kind == "missile" then
		Net.Action:FireServer("Launch", slot, cam.Position, cam.LookVector, state.target and state.target.id)
		state.lock = 0
	else
		Net.Fire:FireServer(slot, cam.Position, cam.LookVector)
		local sp = w.spread * (if ads > 0.6 or w.pellets then 1 else 1.4)
		for _ = 1, w.pellets or 1 do
			local dir = (cam.LookVector + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * sp * 2).Unit
			Fx.tracer(w, cam.Position, dir * w.speed, { me.Character }, muzzle.Position)
		end
	end
	local tube = w.hold == "tube"
	Fx.burst("muzzle", Fx.facing(muzzle.Position, cam.LookVector), if tube then 0.9 else 0.4, 0.5)
	if tube then -- backblast
		Fx.burst("muzzle", Fx.facing(cam.Position - cam.LookVector * 4, -cam.LookVector), 1.4, 1)
	end
	Fx.flash(muzzle.Position, 14, rgb(255, 200, 120), 0.05, 6)
	Audio.gun(w.sound, cam.Position, if tube then 1.2 elseif w.kick > 2 then 1 else 0.8, w.pitch or 0.8)
	kick = math.min(kick + 0.32 * w.kick, 1.8)
	state.bloom = math.min(state.bloom + 0.12 * w.kick, 1)
	pitch += 0.0062 * math.min(w.kick, 5) * (if ads > 0.6 then 0.65 else 1)
	yaw += (math.random() - 0.5) * 0.006 * math.min(w.kick, 3)
end

-- shoulder missiles: hold the sight on an enemy aircraft until the tone is steady
local function seek(w, cam: CFrame, dt: number)
	local best, bestDot = nil, math.cos(math.rad(w.cone or 1))
	if w.kind == "missile" and ads > 0.6 and reloadT <= 0 and state.mag > 0 then
		for v in View.list do
			if v.id ~= 0 and v.d.air and not v.dead and v.team ~= me:GetAttribute("Side") then
				local to = v.pos - cam.Position
				local dot = cam.LookVector:Dot(to.Unit)
				if to.Magnitude < w.range * 0.95 and dot > bestDot then
					best, bestDot = v, dot
				end
			end
		end
	end
	if best and best == state.target then
		state.lock = math.min(1, state.lock + dt / w.lock)
	else
		state.lock = 0
	end
	state.target = best
	Audio.tone("rwr_search", best ~= nil and state.lock < 1, 0.3, 1.4)
	Audio.tone("rwr_lock", state.lock >= 1, 0.4, 1.5)
end

function I.render(dt: number)
	local char = me.Character
	local root = char and char.PrimaryPart
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then
		hold(nil)
		return
	end
	if current ~= char then
		current = char
		local l = root.CFrame.LookVector
		yaw, pitch = math.atan2(-l.X, -l.Z), 0
		slot, reloadT, kick, drawT, cool = 1, 0, 0, 1, 0
		Camera.cut()
	end
	local d = Controls.take()
	if Settings.get("invertY") then
		d = Vector2.new(d.X, -d.Y)
	end
	local mine = Kits[me:GetAttribute("Kit") or Kits.DEFAULT] or Kits[Kits.DEFAULT]
	if mine ~= kit then
		kit, slot = mine, 1
	end
	local w = weapon()
	local busy = os.clock() - throwAt < 0.75
	ads += ((if Controls.zoom and reloadT <= 0 and not busy then 1 else 0) - ads) * math.min(1, dt * (if w.heavy then 7 else 12))
	d *= 1 - ads * (1 - math.clamp(w.zoom / 72, 0.12, 0.6))
	yaw -= d.X
	pitch = math.clamp(pitch - d.Y, -1.45, 1.45)
	hum.AutoRotate = false
	root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
	local sprint = Controls.lift > 0.5 and hum.MoveDirection.Magnitude > 0.1 and ads < 0.2
	local load_ = if w.heavy then 0.84 else 1
	hum.WalkSpeed = (if sprint then 25 elseif ads > 0.5 then 10 else 17) * load_
	for _, p in char:GetChildren() do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = 1
		end
	end
	state.chute = char:GetAttribute("Chute") == true
	if state.chute then
		-- drag, then steer the canopy with the movement keys
		local v = root.AssemblyLinearVelocity
		local flat = (CFrame.Angles(0, yaw, 0):VectorToWorldSpace(Vector3.new(Controls.move.X, 0, -Controls.move.Y))) * 34
		local h = Vector3.new(v.X, 0, v.Z):Lerp(flat, math.min(1, dt * 0.9))
		root.AssemblyLinearVelocity = Vector3.new(h.X, math.max(v.Y, -21), h.Z)
	end
	local speed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
	local grounded = hum.FloorMaterial ~= Enum.Material.Air
	local t = os.clock() * (if sprint then 12 else 9)
	local k = if grounded then math.clamp(speed / 17, 0, 1.4) else 0
	local bob = Vector3.new(math.sin(t * 0.5) * 0.05, math.abs(math.cos(t * 0.5)) * 0.07, 0) * k * (1 - ads * 0.8)
	Camera.foot(root.Position + Vector3.new(0, 2.15, 0), yaw, pitch, dt, ads > 0.5, bob, w.zoom)
	local cam = workspace.CurrentCamera.CFrame
	reloadT = math.max(0, reloadT - dt)
	state.weapon, state.zoom, state.health = w, ads > 0.6, hum.Health
	state.mag, state.reserve = me:GetAttribute("Mag" .. slot) or 0, me:GetAttribute("Reserve" .. slot) or 0
	state.reloading = reloadT > 0
	state.frags, state.smokes = me:GetAttribute("Frags") or 0, me:GetAttribute("Smokes") or 0
	state.arms, state.slot = kit.arms, slot
	state.scoped = w.scope == true and ads > 0.86
	seek(w, cam, dt)
	drawT = math.max(0, drawT - dt * 3.2)
	state.bloom = math.max(0, state.bloom - dt * 2.2)
	kick = math.max(0, kick - dt * (3 + kick * 6))
	cool -= dt
	local pull = Controls.fire and (not w.semi or not trigger)
	trigger = Controls.fire
	if pull and cool <= 0 and reloadT <= 0 and drawT < 0.3 and not busy and not state.chute then
		if state.mag > 0 and not (w.mag == 1 and state.shotAt and os.clock() - state.shotAt < 0.4) then
			if w.kind == "missile" and state.lock < 1 then
				Hud.toast("Aim at an enemy aircraft and wait for the lock.")
				cool = 1
			else
				cool = 60 / w.rpm
				state.shotAt = os.clock()
				shoot(w, cam)
				if w.mag == 1 then
					task.delay(0.35, reload)
				end
			end
		elseif state.mag <= 0 then
			cool = 0.3
			reload()
		end
	end
	-- weapon in hand; a thrown grenade borrows the hands for a moment
	local tossing = os.clock() - throwAt < 0.3
	hold(if state.chute then nil elseif tossing then throwing else kit.arms[slot])
	sway = sway:Lerp(Vector3.new(math.clamp(d.X * 6, -0.12, 0.12), math.clamp(d.Y * 6, -0.1, 0.1), 0), math.min(1, dt * 9))
	local dip = if reloadT > 0 then math.sin(math.clamp(1 - reloadT / w.reload, 0, 1) * math.pi) else 0
	dip = math.max(dip, drawT, if busy and not tossing then 1 - (os.clock() - throwAt - 0.3) / 0.45 else 0)
	local tube, pistol = w.hold == "tube", w.hold == "pistol"
	local hip = if tube then Vector3.new(0.55, -0.42, -1.6) elseif pistol then Vector3.new(0.42, -0.46, -1.75) else Vector3.new(0.62, -0.66, -1.95)
	local sight = (Armoury.SIGHT[kit.arms[slot]] or 0.074) * 3
	local eye = if tube then Vector3.new((Armoury.SIDE[kit.arms[slot]] or 0) * 3, -sight, -1.1) elseif pistol then Vector3.new(0, -sight - 0.01, -1.6) else Vector3.new(0, -sight, -1.35)
	local run = if sprint and not tossing then 1 else 0
	local pos = hip:Lerp(eye, ads) + Vector3.new(-sway.X, sway.Y - dip * 0.5, kick * 0.13) + bob * 0.5
	local off = CFrame.new(pos) * CFrame.Angles(kick * 0.05 * (1 - ads * 0.7) - dip * 0.7 - run * 0.35, -sway.X * 0.5 + run * 0.5, sway.X * 0.4 + dip * 0.4)
	if tossing then
		local a = (os.clock() - throwAt) / 0.3
		off = CFrame.new(0.5 - a * 0.2, -0.75 + a * 0.95, -1.5 + math.sin(a * math.pi) * 0.7) * CFrame.Angles(-a * 1.2, 0, 0.3)
	end
	for _, p in heldParts do
		p.part.CFrame = cam * off * p.offset
		p.part.LocalTransparencyModifier = if state.scoped or (p.node == "round" and state.mag <= 0) then 1 else 0
	end
	-- nearest ride
	state.near, state.prompt = nil, nil
	local best = 30
	for v in View.list do
		if v.id ~= 0 and v.team == me:GetAttribute("Side") and not v.dead and v.vel.Magnitude < 20 then
			local dist = (v.pos - root.Position).Magnitude
			if dist < best then
				best = dist
				state.near = v
			end
		end
	end
	if state.near then
		state.prompt = string.format("[%s]  BOARD %s", Controls.LABEL.Enter, state.near.d.name)
	end
	Hud.soldier = state
end

function I.stop()
	if current then
		Audio.tone("rwr_search", false)
		Audio.tone("rwr_lock", false)
	end
	hold(nil)
	current = nil
	Hud.soldier = nil
end

function I.update(dt: number)
	for char, c in chutes do
		local root = char.PrimaryPart
		if not root or not char.Parent then
			for _, p in c.parts do
				p.part:Destroy()
			end
			chutes[char] = nil
		else
			c.t += dt
			local open = math.clamp(c.t / 1.1, 0.12, 1)
			local v = root.AssemblyLinearVelocity
			local cf = CFrame.new(root.Position) * CFrame.Angles(math.clamp(v.Z * 0.004, -0.3, 0.3) + math.sin(c.t * 1.3) * 0.05, 0, math.clamp(-v.X * 0.004, -0.3, 0.3) + math.cos(c.t * 1.1) * 0.05)
			for _, p in c.parts do
				p.base = p.base or p.part.Size
				if Factory.meshes then
					p.part.Size = Vector3.new(p.base.X * open, p.base.Y, p.base.Z * open)
				end
				p.part.CFrame = cf * CFrame.new(p.offset.X * open, p.offset.Y, p.offset.Z * open)
			end
		end
	end
end

return I
