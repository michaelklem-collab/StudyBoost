--!strict
-- Spawning, teleporting and walking speed. CharacterAutoLoads is off, so nobody
-- appears before their save has loaded.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Game = require(Shared.Config.Game)
local Formulas = require(Shared.Lib.Formulas)
local Shop = require(Shared.Config.Shop)
local Data = require(script.Parent.Data)

local Characters = {}

-- Set by the services that own places. Returns where this player should be.
Characters.home = nil :: ((Player) -> CFrame)?
Characters.rift = nil :: ((Player) -> CFrame?)?
-- Called just before a player is moved far away, to get them out of any vehicle.
Characters.beforeMoving = nil :: ((Player) -> ())?

function Characters.root(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Applies companion passives and any speed snack.
function Characters.stats(player: Player)
	local profile = Data.get(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if profile and humanoid then
		local snack = (player:GetAttribute("SpeedBoost") :: number?) or 1
		humanoid.WalkSpeed = Game.WalkSpeed * (1 + Formulas.passive(profile, "speed")) * snack
		humanoid.UseJumpPower = false
		humanoid.JumpHeight = Game.JumpHeight * (1 + Formulas.passive(profile, "jump"))
	end
end

function Characters.scale(player: Player, scale: number)
	local character = player.Character
	if character and math.abs(character:GetScale() - scale) > 0.01 then
		character:ScaleTo(scale)
	end
end

-- Moves a player somewhere far away. The client fades, the area streams in, and the
-- character is held still until there is ground to stand on. Yields.
function Characters.teleport(player: Player, to: CFrame)
	Net.event("Teleporting"):FireClient(player, to.Position)
	task.wait(0.25)
	local character = player.Character
	local root = Characters.root(player)
	if not character or not root then
		return
	end
	if Characters.beforeMoving then
		Characters.beforeMoving(player)
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Sit then
		humanoid.Sit = false
	end
	root.Anchored = true
	character:PivotTo(to)
	pcall(function()
		player:RequestStreamAroundAsync(to.Position, 3)
	end)
	task.wait(0.2)
	if root.Parent then
		root.Anchored = false
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

-- The ribbon behind a player, if they wear one.
local function wearTrail(player: Player, id: string)
	local root = Characters.root(player)
	if not root then
		return
	end
	for _, name in { "RiftTrail", "RiftTrailTop", "RiftTrailBottom" } do
		local old = root:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local cosmetic = Shop.byId[id]
	if not cosmetic or cosmetic.kind ~= "trail" then
		return
	end
	local function attachment(name: string, y: number): Attachment
		local a = Instance.new("Attachment")
		a.Name = name
		a.Position = Vector3.new(0, y, 0.6)
		a.Parent = root
		return a
	end
	local keys = {}
	for i, color in cosmetic.colors do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#cosmetic.colors - 1), color))
	end
	local trail = Instance.new("Trail")
	trail.Name = "RiftTrail"
	trail.Attachment0 = attachment("RiftTrailTop", 0.7)
	trail.Attachment1 = attachment("RiftTrailBottom", -0.9)
	trail.Color = ColorSequence.new(keys)
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.Lifetime = 0.5
	trail.LightEmission = 0.5
	trail.Parent = root
end

-- Little lights around a player, if they wear them.
local AURAS: { [string]: { texture: string, rate: number, size: number, rise: number, life: number, spin: number } } = {
	petals = { texture = "rbxasset://textures/particles/sparkles_main.dds", rate = 9, size = 0.6, rise = -1.5, life = 2, spin = 120 },
	bubbles = { texture = "rbxasset://textures/particles/sparkles_main.dds", rate = 8, size = 0.8, rise = 3, life = 1.6, spin = 0 },
	fireflies = { texture = "rbxasset://textures/particles/sparkles_main.dds", rate = 7, size = 0.45, rise = 0.6, life = 2.4, spin = 0 },
	starlight = { texture = "rbxasset://textures/particles/sparkles_main.dds", rate = 14, size = 0.8, rise = 1.4, life = 1.5, spin = 90 },
	hearts = { texture = "rbxasset://textures/particles/sparkles_main.dds", rate = 9, size = 0.7, rise = 2.2, life = 1.5, spin = 0 },
}

local function wearAura(player: Player, id: string)
	local root = Characters.root(player)
	if not root then
		return
	end
	local old = root:FindFirstChild("RiftAura")
	if old then
		old:Destroy()
	end
	local cosmetic, look = Shop.byId[id], AURAS[id]
	if not cosmetic or not look then
		return
	end
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "RiftAura"
	emitter.Texture = look.texture
	emitter.Color = ColorSequence.new(cosmetic.colors[1], cosmetic.colors[2])
	emitter.LightEmission = 0.7
	emitter.Rate = look.rate
	emitter.Lifetime = NumberRange.new(look.life * 0.7, look.life)
	emitter.Speed = NumberRange.new(0.6, 1.6)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, look.rise, 0)
	emitter.RotSpeed = NumberRange.new(-look.spin, look.spin)
	emitter.Shape = Enum.ParticleEmitterShape.Sphere
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, look.size), NumberSequenceKeypoint.new(1, 0) })
	emitter.Parent = root
end

local function spawnCharacter(player: Player)
	if not player.Parent or not Data.get(player) then
		return
	end
	player:LoadCharacterAsync()
	local character = player.Character
	if not character then
		return
	end
	local rift = Characters.rift
	local home = Characters.home
	local to = (if rift then rift(player) else nil) or (if home then home(player) else nil)
	if to then
		pcall(function()
			player:RequestStreamAroundAsync(to.Position, 3)
		end)
		character:PivotTo(to)
	end
	Characters.stats(player)
	Characters.publish(player)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Died:Once(function()
			task.wait(1.5)
			spawnCharacter(player)
		end)
	end
end
Characters.spawn = spawnCharacter

function Characters.publish(player: Player)
	local profile = Data.get(player)
	if not profile then
		return
	end
	local entry = profile.creatures[profile.companion.id]
	player:SetAttribute("Companion", `{profile.companion.id}:{profile.companion.mut}:{if entry then entry.stage else 1}:{profile.equipped.hat}`)
	wearTrail(player, profile.equipped.trail)
	wearAura(player, profile.equipped.aura)
	player:SetAttribute("Title", profile.equipped.title)
	player:SetAttribute("Level", profile.level)
end

function Characters.start()
	Players.PlayerRemoving:Connect(function(player)
		if player.Character then
			player.Character:Destroy()
		end
	end)
end

return Characters
