--!strict
-- Spawning and moving players. CharacterAutoLoads is off, so nobody appears before their
-- save has loaded and there is somewhere to stand.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared").Net)

local Bodies = {}

-- Where this player belongs right now. Set by Main.
Bodies.home = nil :: ((Player) -> CFrame)?
Bodies.moved = {} :: { [Player]: number } -- when we last moved them ourselves

function Bodies.root(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

function Bodies.humanoid(player: Player): Humanoid?
	local character = player.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

function Bodies.place(player: Player, to: CFrame)
	local character = player.Character
	local root = Bodies.root(player)
	if not character or not root then
		return
	end
	Bodies.moved[player] = os.clock()
	character:PivotTo(to)
	root.AssemblyLinearVelocity = Vector3.zero
end

-- Moves someone far away behind a fade, holding them still until the place has arrived.
function Bodies.teleport(player: Player, to: CFrame, quiet: boolean?)
	if not quiet then
		Net.event("Fade"):FireClient(player, true)
		task.wait(0.35)
	end
	local root = Bodies.root(player)
	if root then
		root.Anchored = true
		Bodies.place(player, to)
		pcall(function()
			player:RequestStreamAroundAsync(to.Position, 4)
		end)
		task.wait(0.15)
		if root.Parent then
			root.Anchored = false
			root.AssemblyLinearVelocity = Vector3.zero
		end
	end
	if not quiet then
		Net.event("Fade"):FireClient(player, false)
	end
end

function Bodies.spawn(player: Player)
	local ok, err = pcall(function()
		player:LoadCharacterAsync()
	end)
	if not ok then
		warn(`[Bodies] {player.Name}: {err}`)
	end
end

local function dress(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not humanoid or not humanoid:IsA("Humanoid") or not root then
		return
	end
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = "Crew"
		end
	end
	character.Archivable = true -- something down there likes to borrow people's faces
	humanoid.BreakJointsOnDeath = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.WalkSpeed = 9
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = 3
	if Bodies.home then
		Bodies.place(player, Bodies.home(player))
	end
	humanoid.Died:Connect(function()
		task.wait(1.5)
		if player.Parent then
			Bodies.spawn(player)
		end
	end)
end

function Bodies.start()
	local function hook(player: Player)
		player.CharacterAdded:Connect(function(character)
			dress(player, character)
		end)
	end
	Players.PlayerAdded:Connect(hook)
	for _, player in Players:GetPlayers() do
		hook(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		Bodies.moved[player] = nil
	end)
end

return Bodies
