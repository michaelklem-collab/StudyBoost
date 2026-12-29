--!nonstrict
-- Keyboard shortcuts. Phones and tablets use the buttons on the screen.
local UserInputService = game:GetService("UserInputService")
local UIController = require(script.Parent.UIController)
local Hud = require(script.Parent.UI.MainHUD)
local I = {}
local KEYS = { B = "Collection", F = "Fusion", N = "Encyclopedia", G = "Travel", Q = "Rewards" }

function I.start()
	UserInputService.InputBegan:Connect(function(i, processed)
		if processed or UserInputService:GetFocusedTextBox() then
			return
		end
		local name = KEYS[i.KeyCode.Name]
		if name then
			UIController.toggle(name)
		elseif i.KeyCode == Enum.KeyCode.R then
			Hud.ride()
		elseif i.KeyCode == Enum.KeyCode.X then
			UIController.closeAll()
		end
	end)
end

return I
