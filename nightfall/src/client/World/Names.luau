--!strict
-- Names over heads in the lobby. Down there, nobody has one: you have to ask.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Goals = require(ReplicatedStorage:WaitForChild("Shared").Config.Goals)
local Client = script.Parent.Parent
local Kit = require(Client.Ui.Kit)
local State = require(Client.State)

local Names = {}

local tags: { [Player]: { gui: any, badge: any, head: Instance } } = {}

local function drop(player: Player)
	local tag = tags[player]
	if tag then
		tags[player] = nil
		tag.gui:Destroy()
	end
end

local function refresh()
	for _, player in Players:GetPlayers() do
		local head = player.Character and player.Character:FindFirstChild("Head")
		if player == Players.LocalPlayer or not head then
			drop(player)
			continue
		end
		local tag = tags[player]
		if not tag or tag.head ~= head then
			drop(player)
			local gui =
				Kit.new("BillboardGui", { Name = "Tag", Adornee = head, Size = UDim2.fromOffset(200, 44), StudsOffset = Vector3.new(0, 2.6, 0), MaxDistance = 60, LightInfluence = 0, Parent = head })
			Kit.over({ Text = player.DisplayName, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 22), Parent = gui })
			local badge = Kit.over({
				Font = Kit.mono,
				TextSize = 12,
				TextColor3 = Kit.color.amber,
				TextXAlignment = Enum.TextXAlignment.Center,
				Position = UDim2.fromOffset(0, 23),
				Size = UDim2.new(1, 0, 0, 16),
				Parent = gui,
			})
			tag = { gui = gui, badge = badge, head = head }
			tags[player] = tag
		end
		local item = Goals.cosmeticById[(player:GetAttribute("Badge") :: string?) or "visitor"]
		tag.badge.Text = if item then item.name else ""
		tag.gui.Enabled = State.run == nil and not State.menu
	end
end

function Names.start()
	local slow = 0
	RunService.Heartbeat:Connect(function(dt)
		slow += dt
		if slow > 0.4 then
			slow = 0
			refresh()
		end
	end)
	Players.PlayerRemoving:Connect(drop)
end

return Names
