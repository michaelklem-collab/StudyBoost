--!nonstrict
-- Soldiers: spawning on foot, bailing out, parachutes and ragdolls.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Net = require(Shared.Net)
local Weapons = require(script.Parent.WeaponService)
local I = {}
I.onDied = nil -- (player, humanoid)

local UNIFORM = { Volk = { Color3.fromRGB(118, 134, 72), Color3.fromRGB(80, 90, 54) }, Sokol = { Color3.fromRGB(196, 170, 112), Color3.fromRGB(96, 104, 116) } }

function I.ragdoll(char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum:ChangeState(Enum.HumanoidStateType.Physics)
	end
	for _, m in char:GetDescendants() do
		if m:IsA("Motor6D") and m.Part0 and m.Part1 and m.Name ~= "Root" and m.Name ~= "RootJoint" then
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.CFrame, a1.CFrame = m.C0, m.C1
			a0.Parent, a1.Parent = m.Part0, m.Part1
			local s = Instance.new("BallSocketConstraint")
			s.Attachment0, s.Attachment1 = a0, a1
			s.LimitsEnabled, s.TwistLimitsEnabled = true, true
			s.UpperAngle = if string.find(m.Name, "Neck") then 35 elseif string.find(m.Name, "Knee") or string.find(m.Name, "Elbow") then 70 else 95
			s.TwistLowerAngle, s.TwistUpperAngle = -45, 45
			s.Parent = m.Part1
			m.Enabled = false
			if m.Part1.Name ~= "HumanoidRootPart" then
				m.Part1.CanCollide = true
			end
		end
	end
end

function I.dress(char, team: string)
	local u = UNIFORM[team] or UNIFORM.Volk
	for _, c in char:GetChildren() do
		if c:IsA("Accessory") or c:IsA("Shirt") or c:IsA("Pants") or c:IsA("ShirtGraphic") then
			c:Destroy()
		elseif c:IsA("BasePart") then
			c.CollisionGroup = "Character"
			local head = c.Name == "Head"
			local boots = string.find(c.Name, "Foot") or string.find(c.Name, "Hand")
			if not head then
				c.Color = if boots then Color3.fromRGB(34, 32, 30) elseif string.find(c.Name, "Leg") then u[1]:Lerp(Color3.new(), 0.12) else u[1]
				c.Material = Enum.Material.SmoothPlastic
			end
		end
	end
	-- big heads, short round bodies: everybody looks like a toy soldier
	local hum = char:FindFirstChildOfClass("Humanoid")
	for name, v in { HeadScale = 1.35, BodyHeightScale = 0.95, BodyWidthScale = 1.08, BodyDepthScale = 1.08 } do
		local s = hum and hum:FindFirstChild(name)
		if s then
			s.Value = v
		end
	end
	char:SetAttribute("Side", team) -- clients add helmet, vest and rifle meshes
end

-- opts: velocity, chute
function I.spawn(player: Player, cf: CFrame, opts)
	opts = opts or {}
	player.ReplicationFocus = nil
	pcall(function()
		player:RequestStreamAroundAsync(cf.Position, 4)
	end)
	player:LoadCharacterAsync()
	local char = player.Character
	local hum = char and char:WaitForChild("Humanoid", 5)
	local root = char and char:WaitForChild("HumanoidRootPart", 5)
	if not (char and hum and root) then
		return nil
	end
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	hum.WalkSpeed = 17
	hum.JumpPower = 42
	hum.UseJumpPower = true
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	I.dress(char, player:GetAttribute("Side") :: any)
	char:PivotTo(cf + Vector3.new(0, 3.4, 0))
	if opts.velocity then
		root.AssemblyLinearVelocity = opts.velocity
	end
	if opts.chute then
		char:SetAttribute("Chute", true)
		task.spawn(function()
			task.wait(1.5)
			while char.Parent and hum.Health > 0 do
				if hum.FloorMaterial ~= Enum.Material.Air or hum:GetState() == Enum.HumanoidStateType.Swimming then
					break
				end
				task.wait(0.15)
			end
			char:SetAttribute("Chute", nil)
		end)
	end
	Weapons.arm(player, opts.kit)
	Weapons.holding(player, 1)
	player:SetAttribute("Alive", true)
	hum.Died:Once(function()
		I.ragdoll(char)
		player:SetAttribute("Alive", false)
		if I.onDied then
			I.onDied(player, hum)
		end
		task.delay(9, function()
			if player.Character == char then
				player.Character = nil
			end
			char:Destroy()
		end)
	end)
	return char
end

function I.remove(player: Player)
	local char = player.Character
	player.Character = nil
	if char then
		char:Destroy()
	end
end

-- step out beside a vehicle, or punch out of an aircraft in flight
function I.bail(player: Player, rec, world)
	local root = rec.root
	local pos, vel = root.Position, root.AssemblyLinearVelocity
	local ground = math.max(world:height(pos.X, pos.Z), world.sea)
	local side = root.CFrame.RightVector
	if rec.d.air and pos.Y - ground > 34 then
		Net.Event:FireAllClients("Eject", rec.id, player.UserId)
		local up = root.CFrame.UpVector
		return I.spawn(player, CFrame.new(pos + up * 16 + Vector3.new(0, 6, 0)), { chute = true, velocity = vel * 0.4 + up * 70 + Vector3.new(0, 25, 0) })
	end
	local flat = Vector3.new(side.X, 0, side.Z)
	flat = if flat.Magnitude > 0.1 then flat.Unit else Vector3.xAxis
	local out = pos - flat * (rec.d.air and 14 or 11)
	out = Vector3.new(out.X, math.max(world:height(out.X, out.Z), pos.Y - 4), out.Z)
	return I.spawn(player, CFrame.new(out), { velocity = vel * 0.3 })
end

Players.PlayerRemoving:Connect(function(p)
	if p.Character then
		p.Character:Destroy()
	end
end)

return I
