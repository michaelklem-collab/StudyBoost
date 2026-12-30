--!nonstrict
-- If the game cannot start, this says why, instead of leaving the player in an empty world.
-- It needs none of the other scripts.
local LogService = game:GetService("LogService")
local pgui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local first
LogService.MessageOut:Connect(function(text, kind)
	if kind == Enum.MessageType.MessageError and not first then
		first = text
	end
end)
task.wait(12)
local session = game:GetService("ReplicatedStorage"):FindFirstChild("Session")
local server = session and session:GetAttribute("Phase") ~= nil
if pgui:FindFirstChild("Menu") and server then
	return
end
if not first then
	for _, m in LogService:GetLogHistory() do
		if m.messageType == Enum.MessageType.MessageError then
			first = m.message
			break
		end
	end
end
local g = Instance.new("ScreenGui")
g.Name, g.DisplayOrder, g.ResetOnSpawn = "StartGuard", 100, false
local t = Instance.new("TextLabel")
t.AnchorPoint, t.Position, t.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.8, 0.5)
t.BackgroundColor3, t.TextColor3, t.TextSize, t.TextWrapped, t.Font = Color3.new(0, 0, 0), Color3.new(1, 1, 1), 18, true, Enum.Font.RobotoMono
t.Text = "The game could not start (" .. (if server then "player side" else "server side") .. ").\nPlease send a picture of this to the developer.\n\n" .. (first or "No error message. Look at View > Output in Studio.")
t.Parent, g.Parent = g, pgui
