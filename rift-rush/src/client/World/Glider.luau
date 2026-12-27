--!strict
-- The canvas wing that opens when you step off something high. Every client works out
-- from how a player is falling whether their wing is out, so nothing needs sending.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Movement = require(script.Parent.Movement)

local Glider = {}

type Wing = { folder: Folder, parts: { BasePart }, offsets: { CFrame }, open: number, since: number, last: Vector3, tilt: number }
local wings: { [Player]: Wing } = {}
local stage: Folder

local CLOTH = { Color3.fromRGB(178, 74, 48), Color3.fromRGB(44, 98, 112), Color3.fromRGB(196, 146, 58), Color3.fromRGB(72, 98, 62), Color3.fromRGB(98, 66, 104) }
local PALE, POLE = Color3.fromRGB(230, 218, 190), Color3.fromRGB(96, 68, 44)

local function make(player: Player): Wing
	local folder = Instance.new("Folder")
	folder.Name = "Wing"
	local wing: Wing = { folder = folder, parts = {}, offsets = {}, open = 0, since = 0, last = Vector3.zero, tilt = 0 }
	local color = CLOTH[player.UserId % #CLOTH + 1]
	local function add(shape: Enum.PartType, size: Vector3, at: CFrame, tone: Color3, material: Enum.Material)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Shape = shape
		p.Size = size
		p.Color = tone
		p.Material = material
		p.Parent = folder
		table.insert(wing.parts, p)
		table.insert(wing.offsets, at)
	end
	for _, s in { -1, 1 } do
		-- Four panels a side, each lifted and swept a little more than the last.
		for i = 0, 3 do
			local x = 0.9 + i * 1.75
			local long = 4.6 - i * 0.78
			add(
				Enum.PartType.Block,
				Vector3.new(1.9, 0.1, long),
				CFrame.new(s * x, 4.5 + i * 0.12 - i * i * 0.09, 0.2 + i * 0.36) * CFrame.Angles(0.06, -s * 0.1, s * (0.12 - i * 0.12)),
				if i % 2 == 0 then color else PALE,
				Enum.Material.Fabric
			)
		end
		add(Enum.PartType.Cylinder, Vector3.new(7.2, 0.16, 0.16), CFrame.new(s * 3.4, 4.5, -1.7) * CFrame.Angles(0, -s * 0.2, -s * 0.03), POLE, Enum.Material.Wood)
		add(Enum.PartType.Cylinder, Vector3.new(4, 0.12, 0.12), CFrame.new(s * 1.4, 2.9, -0.7) * CFrame.Angles(0, 0, s * 1.05), POLE, Enum.Material.Wood)
	end
	add(Enum.PartType.Cylinder, Vector3.new(5.6, 0.18, 0.18), CFrame.new(0, 4.6, 0.3) * CFrame.Angles(0, math.pi / 2, 0), POLE, Enum.Material.Wood)
	add(Enum.PartType.Cylinder, Vector3.new(1.7, 0.18, 0.18), CFrame.new(0, 1.25, -0.8), POLE, Enum.Material.Wood)
	folder.Parent = stage
	return wing
end

function Glider.step(dt: number)
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local wing = wings[player]
		if root and root:IsA("BasePart") and player:GetAttribute("Rift") == nil then
			local out: boolean
			if player == Players.LocalPlayer then
				out = Movement.gliding
			else
				local v = root.AssemblyLinearVelocity
				out = v.Y < -7 and v.Y > -26 and (v * Vector3.new(1, 0, 1)).Magnitude > 32
				local humanoid = (character :: Model):FindFirstChildOfClass("Humanoid")
				out = out and humanoid ~= nil and not humanoid.Sit
			end
			if out and not wing then
				wing = make(player)
				wings[player] = wing
			end
			if wing then
				wing.since = if out then wing.since + dt else 0
				wing.open += ((if out then 1 else 0) - wing.open) * (1 - math.exp(-11 * dt))
				if not out and wing.open < 0.03 then
					wing.folder:Destroy()
					wings[player] = nil
				else
					wing.tilt += (math.clamp(-root.AssemblyAngularVelocity.Y * 0.2, -0.5, 0.5) - wing.tilt) * (1 - math.exp(-6 * dt))
					local base = root.CFrame * CFrame.Angles(-0.1, 0, wing.tilt)
					for i, p in wing.parts do
						local at = wing.offsets[i]
						-- Folded, everything lies along the player's back.
						local x = at.X * wing.open
						table.insert(parts, p)
						table.insert(frames, base * (CFrame.new(x, at.Y * (0.3 + 0.7 * wing.open), at.Z) * at.Rotation))
					end
				end
			end
		elseif wing then
			wing.folder:Destroy()
			wings[player] = nil
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Glider.start()
	stage = Instance.new("Folder")
	stage.Name = "Wings"
	stage.Parent = Workspace
	Players.PlayerRemoving:Connect(function(player)
		if wings[player] then
			wings[player].folder:Destroy()
			wings[player] = nil
		end
	end)
end

return Glider
