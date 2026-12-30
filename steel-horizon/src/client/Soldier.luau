--!nonstrict
-- Infantry on the client: first-person rifleman, everyone's kit, parachutes.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local WDefs = require(Shared.Defs.Weapons) :: any
local Kits = require(Shared.Defs.Kits)
local Gear = require(Shared.Defs.Gear)
local Streaks = require(Shared.Defs.Streaks)
local Config = require(Shared.Config)
local Emotes = require(script.Parent.Emotes)
local Build = require(Shared.Defs.Build)
local Net = require(Shared.Net)
local Rig = require(Shared.Physics.Rig)
local Controls = require(script.Parent.Controls)
local Camera = require(script.Parent.CameraRig)
local Factory = require(script.Parent.Factory)
local Armoury = require(script.Parent.Armoury)
local Fx = require(script.Parent.Fx)
local Audio = require(script.Parent.Audio)
local Hud = require(script.Parent.Hud)
local View = require(script.Parent.View)
local Settings = require(script.Parent.Settings)
local Touch = require(script.Parent.Touch)
local Wallet = require(script.Parent.Wallet)
local Motion = require(script.Parent.Motion)
local Handling = require(script.Parent.Handling)
local Scenery = require(script.Parent.Scenery)
local I = {}
local me = Players.LocalPlayer
-- what I carry; the server decides: {arms, held (as the server names them), w (with attachments), melee, boom, supplies}
local kit = { arms = { "AK74" }, held = { "AK74" }, w = { WDefs.AK74 }, melee = "Knife", blade = WDefs.Knife, boom = "Frag", supplies = 100 } :: any
local yaw, pitch = 0, 0
local slot = 1
local cool, kick, sway, ads = 0, 0, Vector3.zero, 0
local reloadT, loadFrom, dry = 0, 0, false -- seconds left, rounds at the start, was it empty
local charm, charmV = Vector3.zero, Vector3.zero
local match = ReplicatedStorage:WaitForChild("Match")
local steady = 1
local tapAt = 0 -- when the trigger was last pulled
local climb, spray, queue = 0, 0, 0 -- recoil still to settle, shots in a row, rounds left of a burst
local held, heldParts = nil, {}
local current = nil
local throwAt, trigger, throwing, drawT = -10, false, "Frag", 0
local state = { weapon = kit.w[1], mag = 30, reserve = 0, health = 100, bloom = 0, lock = 0, frags = 0, smokes = 0, arms = {} } :: any
local rgb = Color3.fromRGB

-- kit meshes, metres, -Z forward ---------------------------------------------------------
local RECIPE = {
	helmet = function(M, _, V)
		M:mat("canvas"):lathe(V(0, 0.02, 0), V(0, 1, 0), { { 0, 0.236 }, { 0.05, 0.232 }, { 0.13, 0.2 }, { 0.19, 0.13 }, { 0.215, 0.02 } }, 16)
		M:mat("dark"):box(V(0, 0.09, -0.225), V(0.07, 0.06, 0.03)):cyl(V(-0.235, 0.0, 0.01), V(-0.18, 0.0, 0.01), 0.055, 0.06, 10):cyl(V(0.18, 0.0, 0.01), V(0.235, 0.0, 0.01), 0.06, 0.055, 10)
	end,
	beret = function(M, _, V)
		M:mat("canvas"):lathe(V(0, 0.07, 0), V(0, 1, 0), { { 0, 0.215 }, { 0.03, 0.222 }, { 0.05, 0.235 }, { 0.09, 0.21 }, { 0.115, 0.1 }, { 0.12, 0.01 } }, 18)
		M:ball(V(0.09, 0.11, 0.03), 0.17, 0.045, 0.16, 14)
		M:mat("dark"):cyl(V(0, 0.062, 0), V(0, 0.09, 0), 0.223, 0.221, 18)
		M:mat("yellow"):box(V(-0.09, 0.115, -0.205), V(0.05, 0.05, 0.02))
	end,
	boonie = function(M, _, V)
		M:mat("canvas"):lathe(V(0, 0.05, 0), V(0, 1, 0), { { 0, 0.36 }, { 0.012, 0.36 }, { 0.03, 0.225 }, { 0.13, 0.205 }, { 0.165, 0.16 }, { 0.175, 0.01 } }, 20)
		M:mat("dark"):cyl(V(0, 0.08, 0), V(0, 0.105, 0), 0.226, 0.222, 18)
	end,
	cap = function(M, _, V)
		M:mat("canvas"):lathe(V(0, 0.05, 0), V(0, 1, 0), { { 0, 0.222 }, { 0.06, 0.22 }, { 0.13, 0.175 }, { 0.165, 0.09 }, { 0.17, 0.01 } }, 18)
		M:prism({ { -0.17, -0.12 }, { 0.17, -0.12 }, { 0.15, -0.34 }, { 0.07, -0.385 }, { -0.07, -0.385 }, { -0.15, -0.34 } }, "y", 0.05, 0.066)
		M:mat("white"):box(V(0, 0.125, -0.208), V(0.08, 0.055, 0.02))
	end,
	ushanka = function(M, _, V)
		M:mat("canvas"):lathe(V(0, 0.05, 0), V(0, 1, 0), { { 0, 0.225 }, { 0.13, 0.225 }, { 0.17, 0.17 }, { 0.18, 0.01 } }, 18)
		M:mat("wood"):cyl(V(0, 0.045, 0), V(0, 0.15, 0), 0.245, 0.24, 18)
		M:ball(V(-0.225, -0.02, 0.02), 0.05, 0.13, 0.1, 12):ball(V(0.225, -0.02, 0.02), 0.05, 0.13, 0.1, 12)
		M:mat("red"):box(V(0, 0.105, -0.24), V(0.06, 0.06, 0.025))
	end,
	mask = function(M, _, V)
		M:mat("canvas"):lathe(V(0, -0.02, 0), V(0, 1, 0), { { 0, 0.225 }, { 0.09, 0.23 }, { 0.17, 0.2 }, { 0.23, 0.13 }, { 0.255, 0.02 } }, 16)
		M:mat("dark"):ball(V(0, -0.06, -0.13), 0.17, 0.17, 0.13, 14):cyl(V(-0.07, -0.13, -0.2), V(-0.13, -0.16, -0.29), 0.055, 0.055, 12):cyl(V(0.07, -0.13, -0.2), V(0.13, -0.16, -0.29), 0.055, 0.055, 12)
		M:mat("lens"):cyl(V(-0.08, 0.0, -0.22), V(-0.085, 0.0, -0.255), 0.055, 0.055, 14):cyl(V(0.08, 0.0, -0.22), V(0.085, 0.0, -0.255), 0.055, 0.055, 14)
	end,
	crown = function(M, _, V)
		M:mat("yellow"):cyl(V(0, 0.1, 0), V(0, 0.17, 0), 0.215, 0.225, 20)
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			local x, z = math.cos(a) * 0.212, math.sin(a) * 0.212
			M:mat("yellow"):cyl(V(x, 0.16, z), V(x * 1.08, 0.29, z * 1.08), 0.062, 0.008, 6)
			M:mat(if i % 2 == 0 then "red" else "lampGreen"):ball(V(x * 1.08, 0.295, z * 1.08), 0.02, 0.02, 0.02, 8)
		end
	end,
	goggles = function(M, _, V)
		M:mat("dark"):box(V(0, 0.15, -0.24), V(0.09, 0.05, 0.08)):cyl(V(-0.06, 0.19, -0.25), V(-0.06, 0.19, -0.4), 0.045, 0.04, 12):cyl(V(0.06, 0.19, -0.25), V(0.06, 0.19, -0.4), 0.045, 0.04, 12):box(V(0, 0.12, 0.23), V(0.16, 0.08, 0.06))
		M:mat("lampGreen"):cyl(V(-0.06, 0.19, -0.4), V(-0.06, 0.19, -0.41), 0.033, 0.033, 12):cyl(V(0.06, 0.19, -0.4), V(0.06, 0.19, -0.41), 0.033, 0.033, 12)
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
function I.model(packed: string)
	local k = Armoury.of(packed) or Armoury.of("AK74")
	return Factory.prop("tp_" .. k.key, function(M, P, V)
		M.bare = true
		k.recipe(M, P, V)
	end, k.colors)
end

local function attach(prop, to, off: CFrame, parent, scale: number?)
	local made = Factory.clone(prop, parent)
	for _, q in made do
		q.part.Anchored = false
		q.part.Massless = true
		if scale then
			q.part.Size *= scale
			q.offset = CFrame.new(q.offset.Position * scale) * q.offset.Rotation
		end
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
	-- made for a head of 1.2 studs; what is drawn may be bigger than the part
	local mesh = head:FindFirstChildOfClass("SpecialMesh")
	local hum = char:FindFirstChildOfClass("Humanoid")
	local grown = hum and hum:FindFirstChild("HeadScale")
	local wide = if grown then 1.2 * grown.Value else head.Size.Y * (if mesh then mesh.Scale.Y else 1)
	local k = math.clamp(wide / 1.2, 0.8, 1.7)
	local hat = char:GetAttribute("Hat") or "helmet"
	for _, id in (if hat == "nvg" then { "helmet", "goggles" } else { if RECIPE[hat] then hat else "helmet" }) :: { string } do
		for _, q in attach(Factory.prop(id, RECIPE[id]), head, CFrame.new(0, 0.12 * k, 0), char, k) do
			q.part.Name = "Helmet"
		end
	end
	-- whatever the uniform, an armband says which side he is on
	local arm = char:FindFirstChild("LeftUpperArm") or char:FindFirstChild("Left Arm")
	local team = Config.TEAMS[char:GetAttribute("Side") or ""]
	if arm and team then
		local band = Instance.new("Part")
		band.Name, band.Color, band.Material = "Armband", team.color, Enum.Material.SmoothPlastic
		band.Size = Vector3.new(arm.Size.X * 1.12, 0.36, arm.Size.Z * 1.12)
		band.CanCollide, band.CanQuery, band.CanTouch, band.Massless = false, false, false, true
		band.CFrame = arm.CFrame * CFrame.new(0, if arm.Name == "Left Arm" then 0.35 else 0, 0)
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = arm, band
		w.Parent = band
		if char == me.Character then
			band.LocalTransparencyModifier = 1
		end
		band.Parent = char
	end
	attach(Factory.prop("vest", RECIPE.vest), torso, CFrame.new(), char)
	if hand then
		local shown, parts = nil, {}
		local function swap()
			local id = char:GetAttribute("Held") or "AK74"
			local k = Armoury.of(id)
			if id == shown or not k or not char.Parent then
				return
			end
			shown = id
			local made = I.model(id) -- may take a moment
			if shown ~= id or not char.Parent then
				return
			end
			for _, q in parts do
				q.part:Destroy()
			end
			local tube = WDefs[k.id].hold == "tube"
			local grip = if hand.Name == "Right Arm" then CFrame.new(-0.35, -1.05, -0.25) else CFrame.new(0, -0.2, if tube then -0.9 else -0.5)
			parts = attach(made, hand, grip * CFrame.Angles(math.rad(-90), 0, 0), char)
		end
		char:GetAttributeChangedSignal("Held"):Connect(swap)
		swap()
	end
end

I.equip = equip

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
local function watch(p)
	p.CharacterAdded:Connect(added)
	if p.Character then
		task.spawn(added, p.Character)
	end
end
for _, p in Players:GetPlayers() do
	watch(p)
end
Players.PlayerAdded:Connect(watch)

-- soldiers without a player: same kit, and their arms and legs are swung here
local puppets = {}
local function puppet(char)
	task.spawn(added, char)
	local root = char:WaitForChild("HumanoidRootPart", 6)
	local torso = root and char:WaitForChild("Torso", 6)
	if not torso then
		return
	end
	local j = { root = root, hum = char:FindFirstChildOfClass("Humanoid"), t = math.random() * 6, gait = 0 }
	for _, n in { "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip", "Neck" } do
		j[n] = torso:WaitForChild(n, 6)
	end
	puppets[char] = j
end
for _, m in CollectionService:GetTagged("SoldierBot") do
	task.spawn(puppet, m)
end
CollectionService:GetInstanceAddedSignal("SoldierBot"):Connect(puppet)
CollectionService:GetInstanceRemovedSignal("SoldierBot"):Connect(function(m)
	puppets[m] = nil
end)

-- drawn edges round the nearest soldiers, in the dark shade of their side. Walls still hide them.
local EDGE = { Volk = rgb(104, 14, 22), Sokol = rgb(14, 34, 110) }
local rings = {}
task.spawn(function()
	while task.wait(0.3) do
		local limit = if Settings.get("outlines") then Settings.q().outlines else 0
		local cam = workspace.CurrentCamera.CFrame.Position
		local near = {}
		local function add(char)
			local root = char and char.Parent and char ~= me.Character and char:FindFirstChild("HumanoidRootPart")
			local d = if root then (root.Position - cam).Magnitude else 1e9
			if d < 320 then
				table.insert(near, { char = char, d = d })
			end
		end
		if limit > 0 then
			for _, p in Players:GetPlayers() do
				add(p.Character)
			end
			for char in puppets do
				add(char)
			end
			table.sort(near, function(a, b)
				return a.d < b.d
			end)
		end
		local keep = {}
		for i = 1, math.min(limit, #near) do
			local char = near[i].char
			keep[char] = true
			if not rings[char] then
				local h = Instance.new("Highlight")
				h.FillTransparency, h.OutlineTransparency = 1, 0
				h.OutlineColor = EDGE[char:GetAttribute("Side") or ""] or rgb(120, 66, 8)
				h.DepthMode = Enum.HighlightDepthMode.Occluded
				h.Adornee = char
				h.Parent = Fx.folder
				rings[char] = h
			end
		end
		for char, h in rings do
			if not keep[char] then
				h:Destroy()
				rings[char] = nil
			end
		end
	end
end)

-- players: a blow with the knife, a gesture, or simply both hands on the weapon
local swings = {} -- [userId] = when
function I.swing(id: number)
	swings[id] = os.clock()
	local p = Players:GetPlayerByUserId(id)
	local at = p and p.Character and p.Character.PrimaryPart
	if at and p ~= me then
		Audio.at("flyby", at.Position, 0.3, 2.6, 90)
	end
end
RunService.PreSimulation:Connect(function(dt)
	local cam = workspace.CurrentCamera.CFrame.Position
	for _, p in Players:GetPlayers() do
		local char = p.Character
		local root = char and char.PrimaryPart
		local hum = root and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 and p ~= me and not p:GetAttribute("Vehicle") and not p:GetAttribute("Lobby") then
			local v = root.AssemblyLinearVelocity
			Motion.others(char, root, Vector3.new(v.X, 0, v.Z).Magnitude, cam, dt)
		end
		if hum and hum.Health > 0 and char:GetAttribute("Side") and not p:GetAttribute("Vehicle") and (root.Position - cam).Magnitude < 450 then
			local emote = char:GetAttribute("Emote")
			local blow = os.clock() - (swings[p.UserId] or -9)
			if emote then
				Emotes.play(char, emote)
			else
				Emotes.carry(char, if blow < 0.4 then blow / 0.4 else nil, char:GetAttribute("Chute") == true)
			end
		end
	end
end)

local X = CFrame.Angles
RunService.PreSimulation:Connect(function(dt)
	local cam = workspace.CurrentCamera.CFrame.Position
	for char, j in puppets do
		if not char.Parent or not j.hum or j.hum.Health <= 0 or not j["Left Hip"] then
			puppets[char] = nil
		elseif (j.root.Position - cam).Magnitude < 700 then
			local v = j.root.AssemblyLinearVelocity
			local speed = math.min(Vector3.new(v.X, 0, v.Z).Magnitude, 24)
			j.gait += (speed / 17 - j.gait) * math.min(1, dt * 10)
			j.t += dt * (5 + speed * 0.42)
			local s = math.sin(j.t) * 0.85 * j.gait
			local air = math.abs(v.Y) > 14
			j["Right Hip"].Transform = X(if air then 0.5 else s, 0, 0)
			j["Left Hip"].Transform = X(if air then -0.4 else -s, 0, 0)
			-- both hands on the weapon, which bobs with every step
			local bob = math.abs(math.cos(j.t)) * 0.12 * j.gait
			local load_ = if char:GetAttribute("Loading") then 0.4 + math.sin(j.t * 1.4) * 0.35 else 0
			j["Right Shoulder"].Transform = X(1.45 + bob, 0, -0.12)
			j["Left Shoulder"].Transform = X(1.35 + bob - load_, 0, 0.55)
			Motion.others(char, j.root, Vector3.new(v.X, 0, v.Z).Magnitude, cam, dt)
			j["Neck"].Transform = X(bob * 0.5, 0, 0)
		end
	end
end)

local function hold(id: string?)
	if held == id then
		return
	end
	for _, p in heldParts do
		p.part:Destroy()
	end
	heldParts = {}
	held = id
	local k = id and Armoury.of(id)
	if not k then
		return
	end
	local function show()
		local prop = Factory.prop("fp_" .. k.key, k.recipe, k.colors)
		if held ~= id then
			return
		end
		heldParts = Factory.clone(prop, workspace.CurrentCamera)
		for _, p in heldParts do
			p.part.CastShadow = false
			p.part.LocalTransparencyModifier = 1 -- until it is in its place
		end
	end
	if Factory.has("fp_" .. k.key) then
		show()
	else
		task.spawn(show)
	end
end
-- the server has handed out a kit: read it, and build its models before they are drawn
local function issue()
	local list = string.split(me:GetAttribute("Arms") or "", ";")
	if list[1] == "" then
		return
	end
	local new = { arms = {}, held = {}, w = {}, boom = me:GetAttribute("Boom") or "Frag" } :: any
	for i, packed in list do
		local id, mods = Gear.unpack(packed)
		if WDefs[id] then
			new.arms[i], new.held[i], new.w[i] = id, packed, Gear.tune(id, mods)
		end
	end
	new.melee = me:GetAttribute("Melee") or "Knife"
	new.blade = WDefs[(Gear.unpack(new.melee))] or WDefs.Knife
	new.supplies = (Kits[me:GetAttribute("Kit") or ""] or Kits.Custom).supplies
	kit, slot = new, 1
	task.spawn(function()
		for _, packed in { new.held[1], new.held[2], new.held[3], new.melee } do
			local k = Armoury.of(packed)
			if k and kit == new then
				Factory.prop("fp_" .. k.key, k.recipe, k.colors)
			end
		end
	end)
end
for _, n in { "Arms", "Melee", "Boom", "Kit" } do
	me:GetAttributeChangedSignal(n):Connect(function()
		task.defer(issue)
	end)
end
issue()

function I.active(): boolean
	local char = me.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0 and not me:GetAttribute("Lobby") and me:GetAttribute("Vehicle") == nil and char.PrimaryPart ~= nil
end

local HAMMER = 4 -- its slot; everybody has one
local function weapon()
	return if slot == HAMMER then WDefs.Hammer else kit.w[slot] or kit.w[1]
end
local function look() -- the model of what is in the hands
	return Armoury.of(if slot == HAMMER then "Hammer" else kit.held[slot] or kit.held[1])
end

-- melee: whatever is in the hands, the blade comes out for a moment
local struckAt = -10
local function strike()
	if not I.active() or not Controls.enabled or state.chute or os.clock() - struckAt < kit.blade.swing then
		return
	end
	struckAt, reloadT = os.clock(), 0
	Audio.ui("click", 0.5, 0.5)
	task.delay(0.09, function()
		local cam = workspace.CurrentCamera.CFrame
		if I.active() then
			Net.Action:FireServer("Melee", cam.Position, cam.LookVector)
			Audio.at("flyby", cam.Position, 0.35, 2.4, 90)
		end
	end)
end

-- gestures: one key opens the row and steps through it, the choice plays by itself
local function gestures(): { string }
	return (Wallet.loadout or Gear.fresh()).emotes
end
local function emote(id: string?)
	state.emotes = nil
	Net.Action:FireServer("Emote", id)
end
local function gesture()
	if not I.active() or not Controls.enabled or state.chute then
		return
	end
	local list = gestures()
	if state.emotes then
		state.emotes.index = state.emotes.index % #list + 1
	else
		state.emotes = { list = list, index = 1 }
	end
	state.emotes.at = os.clock()
	Audio.ui("click", 0.4, 1.5)
end

-- killstreaks: choose with the key, mark the place, fire to call it
local aimRay = RaycastParams.new()
aimRay.FilterType = Enum.RaycastFilterType.Exclude
aimRay.IgnoreWater = false
local function rewards(): { any }
	local out = {}
	for _, id in string.split(me:GetAttribute("Rewards") or "", ",") do
		if Streaks.BY[id] then
			table.insert(out, Streaks.BY[id])
		end
	end
	return out
end
local function mark(): Vector3?
	local cam = workspace.CurrentCamera.CFrame
	aimRay.FilterDescendantsInstances = { me.Character or workspace.Terrain, Fx.folder, workspace.CurrentCamera }
	local hit = workspace:Raycast(cam.Position, cam.LookVector * Streaks.REACH, aimRay)
	return hit and hit.Position
end
local function call(d)
	local at = nil
	if d.aimed then
		at = mark()
		if not at then
			Hud.toast("Aim at the ground, closer to you.")
			return
		end
	end
	state.strike = nil
	Audio.ui("radio_static", 0.7, 1.2)
	Net.Action:FireServer("Streak", d.id, at)
end
Controls.on("Streak", function(d)
	if not d or not Controls.enabled then
		return
	end
	local list = rewards()
	local riding = me:GetAttribute("Vehicle") ~= nil
	if riding and Controls.device == "gamepad" then
		return -- the same button closes the throttle
	end
	if #list == 0 then
		Hud.toast("No killstreak yet. Three eliminations in a row earn the first one.")
	elseif riding then
		call(list[#list])
	elseif I.active() and not state.chute then
		local i = #list
		if state.strike then
			i = (table.find(list, state.strike) or 1) - 1
		end
		state.strike = list[i] -- after the first one the key puts it away again
		Audio.ui("click", 0.5, 1.4)
	end
end)
Controls.on("Flares", function(d)
	if d and me:GetAttribute("Vehicle") == nil then
		strike()
	end
end)

local function reload()
	local w = weapon()
	if slot ~= HAMMER and I.active() and reloadT <= 0 and queue <= 0 and state.mag < w.mag and state.reserve > 0 then
		loadFrom, dry = state.mag, state.mag <= 0
		reloadT = if w.load == "shell" then w.reload / (w.mag + 1) * (math.min(w.mag - state.mag, state.reserve) + 1) else w.reload
		Handling.quiet()
		Net.Action:FireServer("Reload", slot)
		Audio.ui("click", 0.5, 0.7)
	end
end
-- the hammer: which piece, how far it is turned, and the see-through preview
local works = { piece = 1, turns = 0, swing = -10, ok = false } :: any
local function pick(d: number)
	works.piece = (works.piece + d - 1) % #Build.LIST + 1
	Audio.ui("click", 0.4, 1.5)
end
local function preview(p, cf: CFrame?, ok: boolean)
	if works.shown ~= p and works.ghost then
		works.ghost:Destroy()
		works.ghost = nil
	end
	works.shown = p
	if not p or not cf then
		if works.ghost then
			works.ghost.Parent = nil
		end
		return
	end
	if not works.ghost then
		local m = Instance.new("Model")
		works.offsets = {}
		for _, q in Build.shape(p.id).parts do
			local part = Instance.new(if q.shape == "Truss" then "TrussPart" else "Part")
			if q.shape == "Cylinder" then
				part.Shape = Enum.PartType.Cylinder
			end
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
			part.Material, part.Transparency = Enum.Material.SmoothPlastic, 0.5
			part.Size = q.size
			part.Parent = m
			table.insert(works.offsets, { part, q.cf })
		end
		works.ghost = m
	end
	for _, o in works.offsets do
		o[1].CFrame = cf * o[2]
		o[1].Color = if ok then rgb(96, 214, 255) else rgb(255, 88, 76)
	end
	works.ghost.Parent = Fx.folder
end

Controls.on("Reload", function(d)
	if d and Controls.enabled then
		if slot == HAMMER and I.active() then
			works.turns = (works.turns + 1) % 8
			Audio.ui("click", 0.4, 1.2)
		else
			reload()
		end
	end
end)
Controls.on("Lock", function(d)
	if d and I.active() and Controls.enabled then
		if slot == HAMMER then
			pick(1)
		else
			gesture()
		end
	end
end)
Controls.on("Exit", function(d)
	if d and slot == HAMMER and I.active() and Controls.enabled then
		local cam = workspace.CurrentCamera.CFrame
		works.swing = os.clock()
		Net.Action:FireServer("Unbuild", cam.Position, cam.LookVector)
	end
end)
local function draw(i: number)
	if (kit.arms[i] or i == HAMMER) and i ~= slot then
		slot, reloadT, state.lock, state.target = i, 0, 0, nil -- the server breaks a reload off as well
		queue, spray, state.shotAt = 0, 0, nil
		drawT, cool = 1, 0 -- the launcher's slow cycle must not hold up the pistol
		Net.Action:FireServer("Hold", i)
		Audio.ui("click", 0.4, 1.3)
	end
end
for i = 1, 4 do
	Controls.on("Weapon" .. i, function(d)
		if d and I.active() and Controls.enabled then
			if state.emotes then
				emote(state.emotes.list[i])
				return
			end
			draw(i)
		end
	end)
end
Controls.on("NextWeapon", function(d)
	if d and I.active() then
		draw(if slot == HAMMER then 1 elseif slot >= #kit.arms then HAMMER else slot + 1)
	end
end)
-- G throws a fragmentation grenade, H a smoke grenade, whatever is in the hands
local function throw(kind: string)
	local left = me:GetAttribute(if kind == "Frag" then "Frags" else "Smokes") or 0
	if kind == "Frag" and (me:GetAttribute("Charges") or 0) > 0 then
		left = 1 -- the same key sets the charges off
	end
	if not I.active() or not Controls.enabled or state.chute or os.clock() - throwAt < 0.95 then
		return
	end
	if left <= 0 then
		Hud.toast(if kind == "Frag" then "No grenades left." else "No smoke left.")
		return
	end
	throwAt, reloadT = os.clock(), 0
	throwing = if kind == "Frag" then kit.boom else "Smoke"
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
	if d and I.active() and Controls.enabled then
		if state.near and state.prompt then
			Net.Action:FireServer("Enter", state.near.id)
		else
			throw("Frag") -- nothing to get into: the same key throws
		end
	end
end)

local heldAt = Armoury.HIP.long -- where the weapon was drawn last, seen from the eye
local function shoot(w, cam: CFrame)
	local muzzle = cam * heldAt * CFrame.new(0, 0.036, look().barrel * 3 - 0.15)
	if w.kind == "missile" then
		Net.Action:FireServer("Launch", slot, cam.Position, cam.LookVector, state.target and state.target.id)
		state.lock = 0
	else
		Net.Fire:FireServer(slot, cam.Position, cam.LookVector)
		local sp = w.spread * (if ads > 0.6 or w.pellets then 1 else 1.4) * steady
		for _ = 1, w.pellets or 1 do
			local dir = (cam.LookVector + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * sp * 2).Unit
			Fx.tracer(w, cam.Position, dir * w.speed, { me.Character }, muzzle.Position)
		end
	end
	local tube = w.hold == "tube"
	if ads < 0.6 and not w.quiet then -- nothing between the sights and the target
		Fx.fire(w, muzzle.Position, cam.LookVector)
	end
	if tube then -- backblast, behind the shooter
		Fx.burst("launch", Fx.facing(cam.Position - cam.LookVector * 7, -cam.LookVector), 1, 0.6)
	end
	Audio.gun(w.sound, cam.Position, if w.quiet then 0.28 elseif tube then 1.2 elseif w.kick > 2 then 1 else 0.8, (w.pitch or 0.8) * (if w.quiet then 1.5 else 1))
	kick = math.min(kick + 0.32 * w.kick, 1.8)
	state.bloom = math.min(state.bloom + 0.12 * w.kick, 1)
	-- every weapon climbs in its own way: up at first, then from side to side. Part of it settles.
	spray += 1
	local steady = (if ads > 0.6 then 0.65 else 1) * (1 - 0.22 * math.min(Motion.low, 1))
	local rise = 0.0062 * math.min(w.kick, 5) * steady * (if spray < 8 then 1 else 0.6)
	pitch += rise
	climb = math.min(climb + rise * 0.5, 0.09)
	local swing = math.sin(spray * 0.55 + (w.pitch or 1) * 7) * math.min(spray / 8, 1)
	yaw += (swing * 0.0034 + (math.random() - 0.5) * 0.004) * math.min(w.kick, 3) * steady
end

-- shoulder missiles: hold the sight on an enemy aircraft until the tone is steady
local function seek(w, cam: CFrame, dt: number)
	local best, bestDot = nil, math.cos(math.rad(w.cone or 1))
	if w.kind == "missile" and ads > 0.6 and reloadT <= 0 and state.mag > 0 then
		for v in View.list do
			if v.id ~= 0 and (v.d.air == true) ~= (w.ground == true) and not v.dead and v.team ~= me:GetAttribute("Side") then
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

-- hammer in hand: mend what is damaged, hit an enemy, otherwise put up the chosen piece
local toolRay = RaycastParams.new()
toolRay.FilterType = Enum.RaycastFilterType.Exclude
toolRay.IgnoreWater = true
local function tool(char, cam: CFrame, pull: boolean)
	if Controls.wheel ~= 0 then
		pick(if Controls.wheel > 0 then -1 else 1)
	end
	local side = me:GetAttribute("Side")
	local p = Build.LIST[works.piece]
	toolRay.FilterDescendantsInstances = { char, Fx.folder, workspace.CurrentCamera }
	local hit = workspace:Raycast(cam.Position, cam.LookVector * 13, toolRay)
	local act = nil
	if hit then
		local m = hit.Instance:FindFirstAncestorOfClass("Model")
		if m and m:GetAttribute("Type") then
			act = if m:GetAttribute("Team") ~= side then "HIT IT" elseif (m:GetAttribute("Health") or 0) < (m:GetAttribute("MaxHealth") or 0) then "REPAIR" else nil
		elseif m and m:FindFirstChildOfClass("Humanoid") then
			act = if m:GetAttribute("Side") ~= side then "HIT" else nil
		end
	end
	local cf, why
	local have = me:GetAttribute("Supplies") or 0
	if not act then
		cf, why = Build.aim(p, cam.Position, cam.LookVector, works.turns, { char, Fx.folder, workspace.CurrentCamera })
		if cf and have < p.cost then
			why = "Not enough supplies"
		end
	end
	preview(p, cf, why == nil)
	state.build = { list = Build.LIST, index = works.piece, piece = p, supplies = have, max = kit.supplies, why = why, act = act }
	if pull and os.clock() - works.swing > 60 / WDefs.Hammer.rpm then
		works.swing = os.clock()
		if act then
			Net.Action:FireServer("Hammer", cam.Position, cam.LookVector)
		elseif cf and not why then
			Net.Action:FireServer("Build", p.id, cam.Position, cam.LookVector, works.turns)
		else
			Audio.ui("click", 0.5, 0.6)
			Net.Action:FireServer("Hammer", cam.Position, cam.LookVector)
		end
	end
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
		queue, spray, climb, state.shotAt = 0, 0, 0, nil
		preview(nil, nil, false)
		Motion.reset()
		Camera.cut()
	end
	local d = Controls.take()
	if Settings.get("invertY") then
		d = Vector2.new(d.X, -d.Y)
	end
	local w = weapon()
	local stab = os.clock() - struckAt
	local frozen = (match:GetAttribute("StartsAt") or 0) > workspace:GetServerTimeNow() -- the countdown before a battle
	local busy = os.clock() - throwAt < 0.75 or stab < 0.42 or frozen
	-- a gesture is over as soon as he does something else
	local gesturing = char:GetAttribute("Emote")
	if gesturing and (Controls.fire or Controls.zoom or Controls.jump or hum.MoveDirection.Magnitude > 0.1) and os.clock() - (state.stopped or -1) > 0.5 then
		state.stopped = os.clock()
		emote(nil)
	end
	if state.emotes and os.clock() - state.emotes.at > 1 then
		emote(state.emotes.list[state.emotes.index])
	end
	ads += ((if Controls.zoom and reloadT <= 0 and not busy and slot ~= HAMMER then 1 else 0) - ads) * math.min(1, dt * (if w.heavy then 7 else 12))
	d *= 1 - ads * (1 - math.clamp(w.zoom / 72, 0.12, 0.6))
	yaw -= d.X
	pitch = math.clamp(pitch - d.Y, -1.45, 1.45)
	hum.AutoRotate = false
	if not gesturing then
		root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
	end
	Motion.step(dt, root, hum, { arena = Scenery.world and Scenery.world.voxel == true, ads = ads, run = w.run or 1, dash = kit.blade.dash or 1, stop = gesturing ~= nil or frozen, hold = frozen, yaw = yaw })
	local sprint = Motion.sprinting
	for _, p in char:GetChildren() do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = if gesturing then 0 else 1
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
	local bob = Motion.bob
	if gesturing then -- step out and look at yourself
		Camera.behind(root.Position + Vector3.new(0, 1.4, 0), yaw + math.pi * 0.9, math.clamp(pitch - 0.12, -0.9, 0.3), 11, dt, { char })
	else
		Camera.foot(root.Position + Vector3.new(0, 2.15 - Motion.eye(), 0), yaw, pitch, dt, ads > 0.5, bob, w.zoom, Motion.lean)
	end
	local cam = workspace.CurrentCamera.CFrame
	reloadT = math.max(0, reloadT - dt)
	state.weapon, state.zoom, state.health = w, ads > 0.6, hum.Health
	state.mag, state.reserve = me:GetAttribute("Mag" .. slot) or 0, me:GetAttribute("Reserve" .. slot) or 0
	state.reloading = reloadT > 0
	if reloadT > 0 and w.load == "shell" then
		if state.mag ~= state.magWas and state.mag > loadFrom then
			Audio.ui("shell", 0.7, 0.94 + math.random() * 0.12)
		end
		if state.mag >= w.mag or state.reserve <= 0 then
			reloadT = math.min(reloadT, 0.12)
		end
	end
	state.magWas = state.mag
	local whole = if w.load == "shell" then w.reload / (w.mag + 1) * (w.mag - loadFrom + 1) else w.reload
	state.progress = if reloadT > 0 then math.clamp(1 - reloadT / whole, 0, 1) else 0
	state.style = Handling.style(w)
	state.frags, state.smokes = me:GetAttribute("Frags") or 0, me:GetAttribute("Smokes") or 0
	state.arms, state.w, state.slot = kit.arms, kit.w, slot
	state.boom, state.charges = kit.boom, me:GetAttribute("Charges") or 0
	state.shield = math.max(0, (me:GetAttribute("Shield") or 0) - workspace:GetServerTimeNow())
	state.rewards = rewards()
	if state.strike and not table.find(state.rewards, state.strike) then
		state.strike = nil
	end
	state.mark = if state.strike and state.strike.aimed then mark() else nil
	state.scoped = w.scope == true and ads > 0.86
	seek(w, cam, dt)
	drawT = math.max(0, drawT - dt * 3.2)
	state.bloom = math.max(0, state.bloom - dt * 2.2)
	local loose = if not Motion.grounded then 1.9 else (if Motion.speed > 24 then 1.6 elseif Motion.speed > 5 then 1.15 else 1) * (if Motion.low > 0.5 then 0.7 else 1) -- as WeaponService.steady
	steady += (loose - steady) * math.min(1, dt * 11)
	state.steady = steady
	kick = math.max(0, kick - dt * (3 + kick * 6))
	cool -= dt
	local fresh = Controls.fire and not trigger
	if fresh then
		tapAt = os.clock()
	end
	-- a click that comes a moment too early still counts
	local pull = if w.semi then os.clock() - tapAt < 0.2 else Controls.fire
	if w.burst then
		if fresh and queue <= 0 and cool <= 0 then
			queue = w.burst
		end
		pull = queue > 0 and state.mag > 0
		queue = if state.mag > 0 then queue else 0
	end
	-- the muzzle comes back down when the finger is off the trigger
	if os.clock() - (state.shotAt or 0) > 0.12 then
		local back = math.min(climb, dt * (0.05 + climb * 5))
		climb -= back
		pitch -= back
		if os.clock() - (state.shotAt or 0) > 0.3 then
			spray = 0
		end
	end
	if fresh and w.load == "shell" and reloadT > 0 and state.mag > 0 and slot ~= HAMMER then
		reloadT = 0 -- what is in the tube is ready to go
		cool = math.max(cool, 0.12)
	end
	if state.strike then
		if Controls.zoom then
			state.strike = nil
		elseif Controls.fire and not trigger then
			call(state.strike)
		end
		pull, cool = false, math.max(cool, 0.25)
	end
	trigger = Controls.fire
	Touch.tool = slot == HAMMER
	if slot == HAMMER and not state.chute then
		tool(char, cam, pull and drawT < 0.3 and not busy)
	else
		preview(nil, nil, false)
		state.build = nil
	end
	if slot ~= HAMMER and pull and cool <= 0 and reloadT <= 0 and drawT < 0.3 and not busy and not state.chute then
		if state.mag > 0 and not (w.mag == 1 and state.shotAt and os.clock() - state.shotAt < 0.4) then
			if w.kind == "missile" and state.lock < 1 then
				Hud.toast(if w.ground then "Aim at an enemy vehicle and wait for the lock." else "Aim at an enemy aircraft and wait for the lock.")
				cool = 1
			else
				queue = math.max(0, queue - 1)
				cool = math.max(cool, -0.02) + 60 / w.rpm + (if w.burst and queue == 0 then w.pause else 0)
				state.shotAt = os.clock()
				tapAt = 0
				shoot(w, cam)
				if w.mag == 1 then
					task.delay(0.35, reload)
				end
			end
		elseif state.mag <= 0 then
			cool = 0.3
			if state.reserve <= 0 then
				Audio.ui("click", 0.5, 1.9)
				Hud.toast("Out of ammunition. Switch weapons with 1, 2, 3.")
			end
			reload()
		end
	end
	if slot ~= HAMMER and state.mag <= 0 and w.mag > 1 and reloadT <= 0 and os.clock() - (state.shotAt or 0) > 0.35 and drawT <= 0 and not busy then
		reload() -- an empty weapon is loaded without being asked
	end
	-- weapon in hand; a thrown grenade borrows the hands for a moment
	local tossing = os.clock() - throwAt < 0.3
	hold(if state.chute or gesturing then nil elseif stab < 0.42 then kit.melee elseif tossing then throwing else look().key)
	sway = sway:Lerp(Vector3.new(math.clamp(d.X * 6, -0.12, 0.12), math.clamp(d.Y * 6, -0.1, 0.1), 0), math.min(1, dt * 9))
	local model = look()
	local act, dip, nodes, there = CFrame.identity, 0, nil :: any, true
	if slot ~= HAMMER then
		if reloadT > 0 then
			act, dip, nodes, there = Handling.reload(w, model, state.progress, dry)
		else
			act, nodes = Handling.shot(w, os.clock() - (state.shotAt or 0), state.mag)
		end
	end
	dip = math.max(dip, drawT, if busy and not tossing then 1 - (os.clock() - throwAt - 0.3) / 0.45 else 0)
	local tube, pistol = w.hold == "tube", w.hold == "pistol"
	local carry = Armoury.HIP[if slot == HAMMER then "hammer" elseif tube then "tube" elseif pistol then "pistol" else "long"]
	local hip = carry.Position
	local sight = model.sight * 3
	local eye = if tube then Vector3.new(model.side * 3, -sight, -1.1) elseif pistol then Vector3.new(0, -sight - 0.01, -1.6) else Vector3.new(0, -sight, -1.35)
	local run = if sprint and not tossing then 1 else 0
	local pos = hip:Lerp(eye, ads) + Vector3.new(-sway.X, sway.Y - dip * 0.5, kick * 0.13) + bob * 0.55 - Vector3.new(0, Motion.dip * 0.16 + math.max(0, Motion.low - 1) * 0.6, 0)
	local off = CFrame.new(pos) * CFrame.Angles(kick * 0.05 * (1 - ads * 0.7) - dip * 0.7 - run * 0.35, -sway.X * 0.5 + run * 0.5, sway.X * 0.4 + dip * 0.4) * CFrame.identity:Lerp(carry.Rotation, 1 - ads) * act
	if tossing then
		local a = (os.clock() - throwAt) / 0.3
		off = CFrame.new(0.5 - a * 0.2, -0.75 + a * 0.95, -1.5 + math.sin(a * math.pi) * 0.7) * CFrame.Angles(-a * 1.2, 0, 0.3)
	end
	local blow = (os.clock() - works.swing) / 0.38
	if slot == HAMMER and blow < 1 then -- over the shoulder and down
		local a = if blow < 0.3 then blow / 0.3 * 0.5 elseif blow < 0.5 then 0.5 - (blow - 0.3) / 0.2 * 1.9 else -1.4 * (1 - (blow - 0.5) / 0.5)
		off *= CFrame.new(-0.2 * math.sin(blow * math.pi), 0.25 * math.sin(blow * math.pi), 0) * CFrame.Angles(a, 0, 0.12)
	end
	if stab < 0.42 then -- across from the right, and back
		local a = stab / 0.42
		local sweep = if a < 0.45 then a / 0.45 else 1 - (a - 0.45) / 0.55
		off = CFrame.new(0.85 - sweep * 1.15, -0.62 + sweep * 0.2, -1.75 - sweep * 0.5) * CFrame.Angles(-0.7 - sweep * 0.75, 0.9 * sweep, 0.2 + sweep * 0.9)
	end
	heldAt = off
	-- the charm lags behind: a little pendulum, pushed by turning, running and firing
	local push = Vector3.new(-sway.Y * 5 + kick * 0.5 + Motion.speed * 0.006, 0, sway.X * 6 + bob.X * 3)
	charmV += ((push - charm) * 90 - charmV * 5) * math.min(dt, 1 / 30)
	charm += charmV * math.min(dt, 1 / 30)
	local swing = CFrame.Angles(math.clamp(charm.X, -0.9, 0.9), 0, math.clamp(charm.Z, -0.5, 0.7))
	for _, p in heldParts do
		local own = nodes and stab > 0.42 and not tossing and nodes[p.node]
		if p.node == "charm" and model.hang then
			own = CFrame.new(model.hang) * swing * CFrame.new(-model.hang)
		end
		p.part.CFrame = cam * off * (if own then own * p.offset else p.offset)
		p.part.LocalTransparencyModifier = if (state.scoped and stab > 0.42) or (p.node == "round" and state.mag <= 0 and (reloadT <= 0 or not there)) then 1 else 0
	end
	-- nearest ride
	state.near, state.prompt = nil, nil
	local best = 1
	for v in View.list do
		if v.id ~= 0 and v.team == me:GetAttribute("Side") and not v.dead and v.vel.Magnitude < 20 then
			local dist = (v.pos - root.Position).Magnitude / Rig.reach(v.type, v.d)
			if dist < best then
				best = dist
				state.near = v
			end
		end
	end
	local ride = state.near
	state.ride = false -- may I get in?
	if ride then
		local key = "[" .. (if Settings.touch then "BOARD" else Controls.LABEL.Enter) .. "]  "
		local waits, driver = ride.model:GetAttribute("For"), ride.model:GetAttribute("Pilot") or 0
		if waits and waits ~= me.UserId then
			state.prompt = "THIS " .. ride.d.name .. " IS TAKEN"
		elseif driver ~= 0 then
			state.ride = ride.d.seats > 1
			state.prompt = if ride.d.seats > 1 then key .. "RIDE ALONG IN THE " .. ride.d.name else nil
		elseif Wallet.owns(ride.type) then
			state.ride = true
			state.prompt = key .. (if ride.d.class == "jet" or ride.d.class == "heli" then "FLY THE " else "DRIVE THE ") .. ride.d.name
		else
			state.prompt = ride.d.name .. ":  UNLOCK IT ON THE DEPLOY SCREEN FIRST"
		end
	end
	Hud.soldier = state
end

function I.stop()
	if current then
		Audio.tone("rwr_search", false)
		Audio.tone("rwr_lock", false)
	end
	hold(nil)
	preview(nil, nil, false)
	current = nil
	state.strike, state.emotes = nil, nil
	Motion.sliding, Motion.sprinting = false, false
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
