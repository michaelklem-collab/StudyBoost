--!nonstrict
-- Infantry on the client: first-person rifleman, everyone's kit, parachutes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local WDefs = require(Shared.Defs.Weapons)
local Net = require(Shared.Net)
local Controls = require(script.Parent.Controls)
local Camera = require(script.Parent.CameraRig)
local Factory = require(script.Parent.Factory)
local Fx = require(script.Parent.Fx)
local Audio = require(script.Parent.Audio)
local Hud = require(script.Parent.Hud)
local View = require(script.Parent.View)
local Settings = require(script.Parent.Settings)
local I = {}
local me = Players.LocalPlayer
local ARMS = { "AK74", "RPG7" }
local yaw, pitch = 0, 0
local slot = 1
local cool, kick, sway, ads = 0, 0, Vector3.zero, 0
local reloadT = 0
local held, heldParts = nil, {}
local current = nil
local state = { weapon = WDefs.AK74, mag = 30, reserve = 0, health = 100, bloom = 0 } :: any
local rgb = Color3.fromRGB

-- kit meshes, metres, -Z forward ---------------------------------------------------------
local RECIPE = {
	AK74 = function(M, _, V)
		M:mat("gunmetal"):box(V(0, 0, 0), V(0.034, 0.062, 0.26)):box(V(0, 0.036, 0.01), V(0.03, 0.022, 0.22))
		M:cyl(V(0, 0.012, -0.12), V(0, 0.012, -0.52), 0.009, 0.008, 10):cyl(V(0, 0.04, -0.12), V(0, 0.04, -0.34), 0.0085, 0.0085, 8):cyl(V(0, 0.012, -0.5), V(0, 0.012, -0.58), 0.013, 0.013, 10)
		M:box(V(0, 0.046, -0.47), V(0.008, 0.05, 0.02)):box(V(0, 0.058, -0.12), V(0.016, 0.02, 0.06))
		M:mat("dark"):box(V(0, 0.012, -0.24), V(0.044, 0.046, 0.2), { 0.8, 0.94 }):box(V(0, 0.044, -0.24), V(0.034, 0.024, 0.17))
		for i = 0, 3 do -- curved magazine
			M:at(V(0, -0.055 - i * 0.038, -0.06 - i * i * 0.006), { 8 + i * 9, 0, 0 }, function()
				M:box(V(0, 0, 0), V(0.024, 0.044, 0.062))
			end)
		end
		M:at(V(0, -0.066, 0.095), { -22, 0, 0 }, function()
			M:box(V(0, 0, 0), V(0.028, 0.1, 0.042))
		end)
		M:box(V(0, -0.008, 0.24), V(0.03, 0.05, 0.22)):box(V(0, -0.035, 0.34), V(0.032, 0.12, 0.03))
		M:mat("fabric"):cyl(V(0.05, -0.1, 0.12), V(0.22, -0.32, 0.5), 0.045, 0.06, 9):cyl(V(-0.03, -0.045, -0.22), V(-0.26, -0.3, 0.36), 0.045, 0.06, 9)
		M:mat("dark"):ball(V(0.03, -0.075, 0.1), 0.045, 0.05, 0.055, 9):ball(V(-0.01, -0.03, -0.24), 0.045, 0.045, 0.06, 9)
	end,
	RPG7 = function(M, _, V)
		M:mat("gunmetal"):cyl(V(0, 0, 0.45), V(0, 0, -0.36), 0.024, 0.024, 12, "both"):lathe(V(0, 0, 0.42), V(0, 0, 1), { { 0, 0.026 }, { 0.05, 0.05 }, { 0.12, 0.058 } }, 12)
		M:mat("wood"):cyl(V(0, 0, 0.22), V(0, 0, -0.06), 0.036, 0.036, 12)
		M:mat("dark"):box(V(0, -0.075, -0.14), V(0.026, 0.1, 0.036)):box(V(0, -0.075, 0.03), V(0.026, 0.1, 0.036)):box(V(-0.05, 0.05, -0.06), V(0.03, 0.09, 0.09))
		M:mat("fabric"):cyl(V(0.04, -0.12, 0.05), V(0.22, -0.34, 0.46), 0.045, 0.06, 9):cyl(V(-0.02, -0.1, -0.14), V(-0.26, -0.32, 0.34), 0.045, 0.06, 9)
		M:mat("dark"):ball(V(0.02, -0.09, 0.03), 0.045, 0.05, 0.05, 9):ball(V(0, -0.09, -0.14), 0.045, 0.05, 0.05, 9)
		M:node("round", V(0, 0, 0))
		M:mat("bomb"):lathe(V(0, 0, -0.72), V(0, 0, 1), { { 0, 0.006 }, { 0.03, 0.014 }, { 0.16, 0.046 }, { 0.24, 0.046 }, { 0.33, 0.022 }, { 0.4, 0.02 } }, 12)
	end,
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
RECIPE.rifle = function(M, _, V)
	M:mat("gunmetal"):box(V(0, 0, 0), V(0.04, 0.07, 0.3)):cyl(V(0, 0.012, -0.12), V(0, 0.012, -0.58), 0.011, 0.01, 7)
	M:mat("dark"):box(V(0, 0.012, -0.24), V(0.046, 0.05, 0.2)):box(V(0, -0.1, -0.07), V(0.026, 0.15, 0.06)):box(V(0, -0.02, 0.27), V(0.032, 0.09, 0.24)):box(V(0, -0.07, 0.1), V(0.03, 0.1, 0.045))
end

local function attach(prop, to, off: CFrame, parent)
	for _, q in Factory.clone(prop, parent) do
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
end

local function kit(char)
	local head, torso, hand = char:WaitForChild("Head", 6), char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso"), char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	if not (head and torso) or char:GetAttribute("Kitted") then
		return
	end
	char:SetAttribute("Kitted", true)
	attach(Factory.prop("helmet", RECIPE.helmet), head, CFrame.new(0, 0.12, 0), char)
	attach(Factory.prop("vest", RECIPE.vest), torso, CFrame.new(), char)
	if hand then
		attach(Factory.prop("rifle", RECIPE.rifle), hand, CFrame.new(0, -0.2, -0.5) * CFrame.Angles(math.rad(-90), 0, 0), char)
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
			task.spawn(kit, char)
		end
		char:GetAttributeChangedSignal("Side"):Connect(function()
			kit(char)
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
		heldParts = Factory.clone(Factory.prop("fp_" .. id, RECIPE[id]), workspace.CurrentCamera)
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

local function reload()
	if I.active() and reloadT <= 0 and state.mag < WDefs[ARMS[slot]].mag and state.reserve > 0 then
		reloadT = WDefs[ARMS[slot]].reload
		Net.Action:FireServer("Reload", slot)
		Audio.ui("click", 0.6, 0.7)
	end
end
Controls.on("Reload", function(d)
	if d and Controls.enabled then
		reload()
	end
end)
for i = 1, 2 do
	Controls.on("Weapon" .. i, function(d)
		if d and I.active() and Controls.enabled then
			slot = i
			reloadT = 0
		end
	end)
end
Controls.on("NextWeapon", function(d)
	if d and I.active() then
		slot = 3 - slot
		reloadT = 0
	end
end)
Controls.on("Enter", function(d)
	if d and I.active() and state.near then
		Net.Action:FireServer("Enter", state.near.id)
	end
end)

local function shoot(w, cam: CFrame)
	Net.Fire:FireServer(slot, cam.Position, cam.LookVector)
	local sp = w.spread * (if ads > 0.6 then 0.4 else 1)
	local dir = (cam.LookVector + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * sp * 2).Unit
	local muzzle = cam * CFrame.new(0.35 * (1 - ads), -0.3 * (1 - ads) - 0.1, -2.6)
	Fx.tracer(w, cam.Position, dir * w.speed, { me.Character }, muzzle.Position)
	Fx.burst("muzzle", Fx.facing(muzzle.Position, cam.LookVector), 0.4, 0.5)
	Fx.flash(muzzle.Position, 14, rgb(255, 200, 120), 0.05, 6)
	Audio.gun(w.sound, cam.Position, if slot == 1 then 0.8 else 1.2, if slot == 1 then 1 else 0.8)
	kick = math.min(kick + (if slot == 1 then 0.32 else 1.4), 1.8)
	state.bloom = math.min(state.bloom + 0.12, 1)
	pitch += (if slot == 1 then 0.0062 else 0.04) * (if ads > 0.6 then 0.65 else 1)
	yaw += (math.random() - 0.5) * 0.006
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
		slot, reloadT, kick = 1, 0, 0
		Camera.cut()
	end
	local d = Controls.take()
	if Settings.get("invertY") then
		d = Vector2.new(d.X, -d.Y)
	end
	local w = WDefs[ARMS[slot]]
	ads += ((if Controls.zoom and reloadT <= 0 then 1 else 0) - ads) * math.min(1, dt * 12)
	d *= 1 - ads * 0.45
	yaw -= d.X
	pitch = math.clamp(pitch - d.Y, -1.45, 1.45)
	hum.AutoRotate = false
	root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
	local sprint = Controls.lift > 0.5 and hum.MoveDirection.Magnitude > 0.1 and ads < 0.2
	hum.WalkSpeed = if sprint then 25 elseif ads > 0.5 then 10 else 17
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
	Camera.foot(root.Position + Vector3.new(0, 2.15, 0), yaw, pitch, dt, ads > 0.5, bob, if slot == 1 then 40 else 50)
	local cam = workspace.CurrentCamera.CFrame
	reloadT = math.max(0, reloadT - dt)
	state.weapon, state.zoom, state.health = w, ads > 0.6, hum.Health
	state.mag, state.reserve = me:GetAttribute("Mag" .. slot) or 0, me:GetAttribute("Reserve" .. slot) or 0
	state.reloading = reloadT > 0
	state.bloom = math.max(0, state.bloom - dt * 2.2)
	kick = math.max(0, kick - dt * (3 + kick * 6))
	cool -= dt
	if Controls.fire and cool <= 0 and reloadT <= 0 and not state.chute then
		if state.mag > 0 and not (slot == 2 and state.shotAt and os.clock() - state.shotAt < 0.4) then
			cool = 60 / w.rpm
			state.shotAt = os.clock()
			shoot(w, cam)
			if slot == 2 then
				task.delay(0.35, reload)
			end
		elseif state.mag <= 0 then
			cool = 0.3
			reload()
		end
	end
	-- weapon in hand
	hold(if state.chute then nil else ARMS[slot])
	sway = sway:Lerp(Vector3.new(math.clamp(d.X * 6, -0.12, 0.12), math.clamp(d.Y * 6, -0.1, 0.1), 0), math.min(1, dt * 9))
	local dip = if reloadT > 0 then math.sin(math.clamp(1 - reloadT / w.reload, 0, 1) * math.pi) else 0
	local hip = if slot == 1 then Vector3.new(0.62, -0.66, -1.95) else Vector3.new(0.55, -0.42, -1.6)
	local eye = if slot == 1 then Vector3.new(0, -0.222, -1.35) else Vector3.new(0.18, -0.14, -0.9)
	local run = if sprint then 1 else 0
	local pos = hip:Lerp(eye, ads) + Vector3.new(-sway.X, sway.Y - dip * 0.5, kick * 0.13) + bob * 0.5
	local off = CFrame.new(pos) * CFrame.Angles(kick * 0.05 * (1 - ads * 0.7) - dip * 0.7 - run * 0.35, -sway.X * 0.5 + run * 0.5, sway.X * 0.4 + dip * 0.4)
	for _, p in heldParts do
		p.part.CFrame = cam * off * p.offset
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
				p.part.Size = Vector3.new(p.base.X * open, p.base.Y, p.base.Z * open)
				p.part.CFrame = cf * CFrame.new(p.offset.X * open, p.offset.Y, p.offset.Z * open)
			end
		end
	end
end

return I
