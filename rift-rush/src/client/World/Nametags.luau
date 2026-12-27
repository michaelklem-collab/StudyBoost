--!strict
-- A small title above players who wear one.

local Players = game:GetService("Players")

local Nametags = {}

local function dress(player: Player)
	local character = player.Character
	local title = player:GetAttribute("Title") :: string?
	if not character then
		return
	end
	task.spawn(function()
		local head = character:WaitForChild("Head", 8)
		if not head then
			return
		end
		local old = head:FindFirstChild("RiftTitle")
		if old then
			old:Destroy()
		end
		if not title or title == "" then
			return
		end
		local gui = Instance.new("BillboardGui")
		gui.Name = "RiftTitle"
		gui.Size = UDim2.fromOffset(220, 26)
		gui.StudsOffset = Vector3.new(0, 3.2, 0)
		gui.MaxDistance = 70
		gui.Parent = head
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.FredokaOne
		label.TextSize = 20
		label.TextColor3 = Color3.fromRGB(255, 214, 92)
		label.Text = title
		label.Parent = gui
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2.5
		stroke.Color = Color3.fromRGB(42, 26, 74)
		stroke.Parent = label
	end)
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function()
		dress(player)
	end)
	player:GetAttributeChangedSignal("Title"):Connect(function()
		dress(player)
	end)
	dress(player)
end

function Nametags.start()
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerAdded:Connect(watch)
end

return Nametags
