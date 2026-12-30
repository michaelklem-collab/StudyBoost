--!nonstrict
-- Soldiers: spawning on foot, bailing out, parachutes and ragdolls.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Net = require(Shared.Net)
local Rig = require(Shared.Physics.Rig)
local Config = require(Shared.Config)
local Gear = require(Shared.Defs.Gear)
local Block = require(Shared.Voxel.Settings)
local Weapons = require(script.Parent.WeaponService)
local Profile = require(script.Parent.Profile)
local I = {}
I.onDied = nil -- (player, humanoid)

function I.ragdoll(char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum:ChangeState(Enum.HumanoidStateType.Physics)
	end
	local root = char.PrimaryPart
	if root then -- everybody falls a little differently, and one in thirty goes for a tumble
		root.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * (if math.random(30) == 1 then 34 else 7)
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

-- look: a loadout (Defs/Gear) with outfit and hat
function I.dress(char, team: string, look)
	local suit = Gear.ITEMS["outfit:" .. (look and look.outfit or "field")]
	local shirt = suit.shirt[team] or suit.shirt.Volk
	for _, c in char:GetChildren() do
		if c:IsA("Accessory") or c:IsA("Shirt") or c:IsA("Pants") or c:IsA("ShirtGraphic") then
			c:Destroy()
		elseif c:IsA("BasePart") then
			c.CollisionGroup = "Character"
			local head = c.Name == "Head"
			local boots = string.find(c.Name, "Foot") or string.find(c.Name, "Hand")
			if not head then
				c.Color = if boots then suit.boots elseif string.find(c.Name, "Leg") then shirt:Lerp(Color3.new(), 0.12) else shirt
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
	char:SetAttribute("Hat", look and look.hat or "helmet")
	local owner = look and Players:GetPlayerFromCharacter(char)
	if owner then -- for the podium at the end
		owner:SetAttribute("Outfit", look.outfit)
		owner:SetAttribute("Hat", look.hat)
	end
	char:SetAttribute("Side", team) -- clients add helmet, vest and rifle meshes
end

-- opts: velocity, chute, kit, near = the place is around the player already, arena = a block map
function I.spawn(player: Player, cf: CFrame, opts)
	opts = opts or {}
	if not opts.near then
		pcall(function()
			player:RequestStreamAroundAsync(cf.Position, 4)
		end)
	end
	player:LoadCharacterAsync()
	player.ReplicationFocus = nil
	local char = player.Character
	local hum = char and char:WaitForChild("Humanoid", 5)
	local root = char and char:WaitForChild("HumanoidRootPart", 5)
	if not (char and hum and root) then
		return nil
	end
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	hum.WalkSpeed = if opts.arena then Block.WALK else 17
	hum.JumpPower = if opts.arena then Block.JUMP else 42
	hum.UseJumpPower = true
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	I.dress(char, player:GetAttribute("Side") :: any, Profile.loadoutOf(player))
	Weapons.shield(player, if opts.near then nil elseif opts.arena then Block.SHIELD else Config.SHIELD)
	char:PivotTo(cf + Vector3.new(0, 3.4, 0))
	if opts.velocity then
		root.AssemblyLinearVelocity = opts.velocity
	end
	-- Roblox itself puts a new character somewhere in the middle of the map; if its move came last, move again
	task.delay(0.35, function()
		if player.Character == char and root.Parent and hum.Health > 0 and (root.Position - cf.Position).Magnitude > 250 then
			char:PivotTo(cf + Vector3.new(0, 3.4, 0))
		end
	end)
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
	if opts.arena then
		Net.Event:FireAllClients("Back", cf.Position + Vector3.new(0, 3, 0), player:GetAttribute("Side"), player.UserId)
	end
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

-- A free place to stand beside a machine: left, right, behind, in front, and if it is
-- boxed in completely, on top of it. Solid ground is preferred to water.
function I.beside(rec): Vector3
	local root, hull = rec.root, Rig.get(rec.type, rec.d).hull[1][2]
	local cf = root.CFrame
	local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
	right = if right.Magnitude > 0.1 then right.Unit else Vector3.xAxis
	local ahead = Vector3.yAxis:Cross(right)
	local rays = RaycastParams.new()
	rays.FilterType, rays.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { rec.model }
	rays.CollisionGroup, rays.IgnoreWater = "Character", true
	local room = OverlapParams.new()
	room.CollisionGroup = "Character"
	room.RespectCanCollide = true
	local wet
	for _, more in { 0, 6, 14 } do
		local x, z = hull.X / 2 + 4 + more, hull.Z / 2 + 5 + more
		for _, off in { -right * x, right * x, -right * x - ahead * z * 0.6, right * x - ahead * z * 0.6, -ahead * z, ahead * z } do
			local p = root.Position + off
			-- nothing between the hatch and there
			local hit = workspace:Raycast(p + Vector3.new(0, 7, 0), Vector3.new(0, -26, 0), rays)
			local blocked = workspace:Raycast(root.Position + Vector3.new(0, 3, 0), off, rays) ~= nil
			local at = if hit then hit.Position else Vector3.new(p.X, root.Position.Y - 1, p.Z)
			if not blocked and #workspace:GetPartBoundsInBox(CFrame.new(at + Vector3.new(0, 4, 0)), Vector3.new(3, 5, 3), room) == 0 then
				if hit then
					return at
				end
				wet = wet or at
			end
		end
	end
	return wet or root.Position + Vector3.new(0, hull.Y / 2 + 3, 0)
end

-- step out beside a vehicle, or punch out of an aircraft in flight
function I.bail(player: Player, rec, world)
	local root = rec.root
	local pos, vel = root.Position, root.AssemblyLinearVelocity
	local ground = math.max(world:height(pos.X, pos.Z), world.sea)
	if rec.d.air and pos.Y - ground > 34 then
		Net.Event:FireAllClients("Eject", rec.id, player.UserId)
		local up = root.CFrame.UpVector
		return I.spawn(player, CFrame.new(pos + up * 16 + Vector3.new(0, 6, 0)), { near = true, chute = true, velocity = vel * 0.4 + up * 70 + Vector3.new(0, 25, 0) })
	end
	return I.spawn(player, CFrame.new(I.beside(rec)) * CFrame.Angles(0, math.atan2(-root.CFrame.LookVector.X, -root.CFrame.LookVector.Z), 0), { near = true, velocity = vel * 0.3 })
end

Players.PlayerRemoving:Connect(function(p)
	if p.Character then
		p.Character:Destroy()
	end
end)

return I
