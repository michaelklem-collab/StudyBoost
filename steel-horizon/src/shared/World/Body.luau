--!nonstrict
local SKIN = { Color3.fromRGB(255, 205, 160), Color3.fromRGB(224, 160, 112), Color3.fromRGB(160, 104, 70), Color3.fromRGB(112, 74, 52) }
-- a blocky six-part figure; the clients dress it and swing its arms and legs
return function(name: string)
	local m = Instance.new("Model")
	m.Name = name
	local function part(n, size, color)
		local p = Instance.new("Part")
		p.Name, p.Size, p.Color = n, size, color
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.CollisionGroup = "Character"
		p.Parent = m
		return p
	end
	local function joint(n, a, b, c0, c1)
		local j = Instance.new("Motor6D")
		j.Name, j.Part0, j.Part1, j.C0, j.C1 = n, a, b, c0, c1
		b.CFrame = a.CFrame * c0 * c1:Inverse()
		j.Parent = a
	end
	local skin = SKIN[math.random(#SKIN)]
	local root = part("HumanoidRootPart", Vector3.new(2, 2, 1), skin)
	root.Transparency, root.CanCollide = 1, false
	local torso = part("Torso", Vector3.new(2, 2, 1), skin)
	local head = part("Head", Vector3.new(2, 1, 1), skin)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType, mesh.Scale = Enum.MeshType.Head, Vector3.new(1.5, 1.5, 1.5)
	mesh.Parent = head
	local face = Instance.new("Decal")
	face.Texture, face.Face = "rbxasset://textures/face.png", Enum.NormalId.Front
	face.Parent = head
	joint("RootJoint", root, torso, CFrame.new(), CFrame.new())
	joint("Neck", torso, head, CFrame.new(0, 1.6, 0), CFrame.new())
	for _, s in { { "Right", 1 }, { "Left", -1 } } do
		local arm = part(s[1] .. " Arm", Vector3.new(1, 2, 1), skin)
		arm.CanCollide = false
		joint(s[1] .. " Shoulder", torso, arm, CFrame.new(1.5 * s[2], 0.5, 0), CFrame.new(0, 0.5, 0))
		local leg = part(s[1] .. " Leg", Vector3.new(1, 2, 1), skin)
		leg.CanCollide = false
		joint(s[1] .. " Hip", torso, leg, CFrame.new(0.5 * s[2], -1, 0), CFrame.new(0, 1, 0))
	end
	m.PrimaryPart = root
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R6
	hum.MaxHealth, hum.Health = 100, 100
	hum.BreakJointsOnDeath, hum.RequiresNeck = false, false
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.WalkSpeed = 17
	hum.UseJumpPower, hum.JumpPower = true, 42
	hum.Parent = m
	return m, hum, root, head
end
