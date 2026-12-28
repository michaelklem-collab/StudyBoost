--!strict
-- Prop guns: what they look like in your hand and in everybody else's, and the bang.
-- They fire blanks. All the damage is to somebody's nerves.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Pranks = require(Shared.Config.Pranks)
local State = require(Client.State)
local Audio = require(Client.Audio)
local Hud = require(Client.Ui.Hud)
local Scares = require(script.Parent.Scares)
local Scenery = require(script.Parent.Scenery)

local Guns = {}

local V, C = Vector3.new, CFrame.new
local rgb = Color3.fromRGB
local M = Enum.Material
local player = Players.LocalPlayer

local STEEL, DARK, WOOD = rgb(74, 78, 80), rgb(26, 27, 29), rgb(92, 58, 34)

-- Barrel along -Z, hand at the origin. { size, where, color, material, tube? }
local PARTS: { [string]: { { any } } } = {
	gun_pistol = {
		{ V(0.2, 0.62, 0.3), C(0, -0.12, 0.1) * CFrame.Angles(-0.32, 0, 0), WOOD, M.Wood },
		{ V(0.16, 0.26, 0.86), C(0, 0.3, -0.24), STEEL, M.Metal },
		{ V(0.4, 0.34, 0.34), C(0, 0.27, -0.2) * CFrame.Angles(0, math.pi / 2, 0), DARK, M.Metal, true },
		{ V(0.9, 0.17, 0.17), C(0, 0.36, -0.98) * CFrame.Angles(0, math.pi / 2, 0), STEEL, M.Metal, true },
		{ V(0.05, 0.1, 0.12), C(0, 0.49, -1.36), DARK, M.Metal },
		{ V(0.08, 0.2, 0.1), C(0, 0.48, 0.2) * CFrame.Angles(0.5, 0, 0), DARK, M.Metal },
		{ V(0.05, 0.05, 0.34), C(0, 0.02, -0.26), DARK, M.Metal },
	},
	gun_shotgun = {
		{ V(0.2, 0.44, 1.2), C(0, -0.06, 0.62) * CFrame.Angles(0.16, 0, 0), WOOD, M.Wood },
		{ V(0.24, 0.36, 0.8), C(0, 0.18, -0.22), DARK, M.Metal },
		{ V(2.5, 0.2, 0.2), C(0, 0.3, -1.8) * CFrame.Angles(0, math.pi / 2, 0), STEEL, M.Metal, true },
		{ V(2.1, 0.17, 0.17), C(0, 0.12, -1.6) * CFrame.Angles(0, math.pi / 2, 0), DARK, M.Metal, true },
		{ V(0.8, 0.32, 0.32), C(0, 0.1, -1.4) * CFrame.Angles(0, math.pi / 2, 0), WOOD, M.Wood, true },
		{ V(0.05, 0.05, 0.36), C(0, -0.08, -0.16), DARK, M.Metal },
	},
	gun_joke = {
		{ V(0.22, 0.6, 0.3), C(0, -0.12, 0.1) * CFrame.Angles(-0.3, 0, 0), rgb(176, 60, 44), M.Plastic },
		{ V(0.22, 0.3, 0.9), C(0, 0.3, -0.24), rgb(196, 160, 60), M.Plastic },
		{ V(0.5, 0.34, 0.34), C(0, 0.3, -0.9) * CFrame.Angles(0, math.pi / 2, 0), rgb(176, 60, 44), M.Plastic, true },
		{ V(0.05, 0.05, 0.34), C(0, 0.02, -0.26), DARK, M.Plastic },
	},
	-- Danny made it out of what was on his desk.
	gun_scream = {
		{ V(0.22, 0.6, 0.3), C(0, -0.12, 0.1) * CFrame.Angles(-0.3, 0, 0), DARK, M.Plastic },
		{ V(0.44, 0.6, 1), C(0, 0.42, -0.3), rgb(96, 90, 76), M.Metal },
		{ V(0.06, 0.4, 0.4), C(-0.25, 0.5, -0.12), rgb(150, 144, 126), M.Metal, true },
		{ V(0.06, 0.4, 0.4), C(-0.25, 0.5, -0.54), rgb(150, 144, 126), M.Metal, true },
		{ V(0.3, 0.4, 0.4), C(0, 0.42, -0.94) * CFrame.Angles(0, math.pi / 2, 0), DARK, M.Metal, true },
		{ V(0.16, 0.74, 0.74), C(0, 0.42, -1.14) * CFrame.Angles(0, math.pi / 2, 0), rgb(120, 112, 90), M.Metal, true },
		{ V(0.18, 0.5, 0.5), C(0, 0.42, -1.15) * CFrame.Angles(0, math.pi / 2, 0), rgb(4, 4, 4), M.Neon, true },
		{ V(0.06, 0.06, 0.04), C(0.12, 0.66, 0.22), rgb(200, 40, 30), M.Neon },
	},
}
local MUZZLE: { [string]: CFrame } = {
	gun_pistol = C(0, 0.36, -1.5),
	gun_shotgun = C(0, 0.3, -3.1),
	gun_joke = C(0, 0.3, -1.2),
	gun_scream = C(0, 0.42, -1.3),
}

-- A wool glove round the grip, and the sleeve it comes out of.
local WOOL, COAT = rgb(52, 50, 46), rgb(38, 44, 42)
local GLOVE: { { any } } = {
	{ V(0.4, 0.46, 0.5), C(0, -0.14, 0.16), WOOL },
	{ V(0.42, 0.15, 0.4), C(0, 0.04, -0.02), WOOL },
	{ V(0.42, 0.15, 0.4), C(0, -0.1, 0), WOOL },
	{ V(0.42, 0.15, 0.38), C(0, -0.24, 0.03), WOOL },
	{ V(0.14, 0.16, 0.5), C(0.17, 0.1, 0.02), WOOL },
	{ V(0.42, 0.42, 0.7), C(-0.03, -0.3, 0.45) * CFrame.Angles(0.5, 0, 0), WOOL },
	{ V(0.62, 0.62, 2.2), C(-0.1, -0.78, 1.3) * CFrame.Angles(0.5, 0.08, 0), COAT },
}

type Held = {
	id: string,
	model: Model,
	parts: { BasePart },
	at: { CFrame },
	frames: { CFrame },
	flash: { BasePart },
	light: PointLight,
	kick: number,
	aim: CFrame,
	arm: Motor6D?,
	rest: CFrame?,
	character: Model?,
	shown: boolean,
}
local held: { [Player]: Held } = {}

local function piece(parent: Instance, size: Vector3, color: Color3, material: Enum.Material, tube: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Size, p.Color, p.Material = size, color, material
	if tube then
		p.Shape = Enum.PartType.Cylinder
	end
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function egg(parent: Instance, size: Vector3, color: Color3, material: Enum.Material): Part
	local p = piece(parent, size, color, material)
	local round = Instance.new("SpecialMesh")
	round.MeshType = Enum.MeshType.Sphere
	round.Parent = p
	return p
end

local function drop(owner: Player)
	local gun = held[owner]
	if gun then
		held[owner] = nil
		if gun.arm and gun.rest and gun.arm.Parent then
			gun.arm.C0 = gun.rest
		end
		gun.model:Destroy()
	end
end

function Guns.make(id: string): (Model, { BasePart }, { CFrame })
	local model = Instance.new("Model")
	model.Name = "Prop"
	local parts, at = {}, {}
	for _, item in PARTS[id] do
		table.insert(parts, piece(model, item[1], item[3], item[4], item[5]))
		table.insert(at, item[2])
	end
	return model, parts, at
end

local function take(owner: Player, id: string)
	local model, parts, at = Guns.make(id)
	local flash: { BasePart } = {}
	-- A core, a tongue, and three spikes across it.
	for i, size in { V(0.34, 0.34, 0.5), V(0.24, 0.24, 1.5), V(1.5, 0.1, 0.16), V(1.2, 0.1, 0.16), V(1.3, 0.1, 0.16) } do
		local lick = egg(model, size, if i == 1 then rgb(255, 246, 220) else rgb(255, 176, 84), M.Neon)
		lick.Name = "Flash"
		lick.Transparency = 1
		table.insert(flash, lick)
		table.insert(parts, lick)
		table.insert(at, MUZZLE[id] * (if i == 2 then C(0, 0, -0.6) else CFrame.Angles(0, 0, i * 1.05 + 0.3)))
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Enabled = rgb(255, 190, 120), 26, 3, false
	light.Parent = flash[1]
	if owner == player then
		-- Your own hand. Other people have an arm for this.
		for _, item in GLOVE do
			table.insert(parts, egg(model, item[1], item[3], M.Fabric))
			table.insert(at, item[2])
		end
	end
	model.Parent = Workspace
	held[owner] = { id = id, model = model, parts = parts, at = at, frames = {}, flash = flash, light = light, kick = 0, aim = CFrame.identity, shown = true }
	if owner == player then
		held[owner].aim = Workspace.CurrentCamera.CFrame
	end
end

local function show(gun: Held, on: boolean)
	if gun.shown ~= on then
		gun.shown = on
		for _, part in gun.parts do
			part.LocalTransparencyModifier = if on then 0 else 1
		end
	end
end

-- Lifts their left arm to it. The right one has the torch.
local function raise(owner: Player, gun: Held, pitch: number)
	local character = owner.Character
	if gun.character ~= character then
		gun.character = character
		gun.arm, gun.rest = nil, nil
		if character then
			local joint = character:FindFirstChild("LeftShoulder", true) or character:FindFirstChild("Left Shoulder", true)
			if joint and joint:IsA("Motor6D") then
				gun.arm, gun.rest = joint, joint.C0
			end
		end
	end
	if gun.arm and gun.rest then
		local up = math.pi / 2 + pitch
		-- R6 shoulders are turned on their side.
		gun.arm.C0 = gun.rest * (if gun.arm.Name == "LeftShoulder" then CFrame.Angles(up, 0, 0) else CFrame.Angles(0, 0, -up))
	end
end

local function step(dt: number)
	for owner, gun in held do
		gun.kick *= math.exp(-dt * 7)
		local at: CFrame
		if owner == player then
			-- A moment behind your eyes, like the torch, and on the other side.
			gun.aim = gun.aim:Lerp(Workspace.CurrentCamera.CFrame, 1 - math.exp(-dt * 18))
			at = C((Workspace.CurrentCamera.CFrame * C(-0.85, -1.05, -1.7)).Position) * gun.aim.Rotation
			show(gun, State.free())
		else
			local root = owner.Character and owner.Character:FindFirstChild("HumanoidRootPart")
			if not root or not root:IsA("BasePart") then
				show(gun, false)
				continue
			end
			local pitch = math.clamp((owner:GetAttribute("Pitch") :: number?) or 0, -1, 1)
			raise(owner, gun, pitch)
			at = root.CFrame * C(-1.1, 0.75, 0) * CFrame.Angles(pitch, 0, 0) * C(0, 0, -2)
			show(gun, not root.Anchored)
		end
		at *= C(0, gun.kick * 0.12, gun.kick * 0.5) * CFrame.Angles(gun.kick * 0.5, 0, 0)
		for i, offset in gun.at do
			gun.frames[i] = at * offset
		end
		Workspace:BulkMoveTo(gun.parts, gun.frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- The bang -------------------------------------------------------------------------------------------

local flashedAt = 0
local function flash(gun: Held)
	-- Never more than two of these a second, whoever is firing, and none at all if you'd rather not.
	if not State.settings.flashes or os.clock() - flashedAt < 0.5 then
		return
	end
	flashedAt = os.clock()
	for _, lick in gun.flash do
		lick.Transparency = 0
	end
	gun.light.Enabled = true
	task.wait(0.07)
	for _, lick in gun.flash do
		lick.Transparency = 1
	end
	gun.light.Enabled = false
end

-- A little stick, a little flag. Both of you can read it.
local function flag(gun: Held)
	local stick = piece(gun.model, V(0.05, 0.05, 1.2), WOOD, M.Wood)
	local cloth = piece(gun.model, V(1.5, 0.75, 0.04), rgb(196, 60, 46), M.Fabric)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 80
		gui.LightInfluence = 0.4
		local words = Instance.new("TextLabel")
		words.BackgroundTransparency = 1
		words.Size = UDim2.fromScale(1, 1)
		words.Font = Enum.Font.SpecialElite
		words.TextSize = 40
		words.TextColor3 = rgb(236, 226, 200)
		words.Text = "BANG"
		words.Parent = gui
		gui.Parent = cloth
	end
	for i, part in { stick, cloth } do
		table.insert(gun.parts, part)
		table.insert(gun.at, MUZZLE[gun.id] * (if i == 1 then C(0, 0, -0.6) else C(0, 0.32, -1.15)))
	end
	task.wait(2.2)
	for _, part in { stick, cloth } do
		local i = table.find(gun.parts, part)
		if i then
			table.remove(gun.parts, i)
			table.remove(gun.at, i)
			gun.frames = {}
		end
		part:Destroy()
	end
end

local KINDS = { "watcher", "crawler", "mimic" }

function Guns.shot(owner: Player, id: string, victim: Player?)
	local info = Pranks.guns[id]
	local gun = held[owner]
	if not info or (owner ~= player and not State.settings.pranks) then
		return
	end
	local root = owner.Character and owner.Character:FindFirstChild("HumanoidRootPart")
	local at: Vector3? = if owner == player then nil elseif root and root:IsA("BasePart") then root.Position else nil
	if owner ~= player and not at then
		return
	end
	local level = State.settings.intensity
	if gun then
		gun.kick = info.kick
	end
	if id == "gun_joke" then
		Audio.play("gun_pop", at)
		Audio.play("gun_flag", at)
		if gun then
			task.spawn(flag, gun)
		end
	elseif id == "gun_scream" then
		Audio.play(({ "scream_watcher", "scream_crawler", "scream_mimic" })[math.random(1, 3)], at, { volume = 0.6, length = 1.1 })
	else
		Audio.play(id, at)
		if gun then
			task.spawn(flash, gun)
		end
		if id == "gun_shotgun" then
			task.delay(0.7, function()
				Audio.play("gun_pump", at)
			end)
		end
	end
	if info.shake > 0 then
		Scares.play("shake", { power = info.shake * (if owner == player then 0.5 else 1), at = at })
	end
	if victim == player and State.free() then
		if id == "gun_scream" then
			Scares.play("glimpse", { kind = KINDS[math.random(1, #KINDS)] })
		elseif id ~= "gun_joke" then
			Audio.play(if level == 2 then "sting" else "sting_soft", nil, { volume = 0.7 })
			Audio.play("breath_scared", nil, { bus = "voice" })
			Scenery.pulse(-0.7, 0.3, 3)
		end
	end
end

-- Yours ---------------------------------------------------------------------------------------------------

function Guns.drawn(): string?
	return player:GetAttribute("Gun") :: string?
end

-- Out, away, or a different one.
function Guns.draw(id: string?)
	if id then
		Audio.play("gun_draw")
	end
	task.spawn(function()
		Net.request("Draw"):InvokeServer(id)
	end)
end

function Guns.toggle()
	local mine = State.profile and State.profile.gun
	if Guns.drawn() then
		Guns.draw(nil)
	elseif mine and mine ~= "" then
		Guns.draw(mine)
	end
end

local firedAt = 0
function Guns.fire()
	local id = Guns.drawn()
	if not id or not State.free() then
		return
	end
	local now = os.clock()
	if now - firedAt < Pranks.guns[id].wait then
		return
	end
	firedAt = now
	Net.event("Fire"):FireServer()
end

function Guns.start()
	local function watch(owner: Player)
		local function look()
			local id = owner:GetAttribute("Gun") :: string?
			drop(owner)
			if id and PARTS[id] then
				take(owner, id)
			end
		end
		owner:GetAttributeChangedSignal("Gun"):Connect(look)
		look()
	end
	for _, owner in Players:GetPlayers() do
		watch(owner)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(drop)
	Net.event("Shot").OnClientEvent:Connect(Guns.shot)
	RunService.PreRender:Connect(step)
	Hud.firePressed = Guns.fire
	UserInputService.InputBegan:Connect(function(input, used)
		if used or not State.free() then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
			Guns.fire()
		elseif input.KeyCode == Enum.KeyCode.G then
			Guns.toggle()
		end
	end)
end

return Guns
