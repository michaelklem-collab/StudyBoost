--!strict
-- The words that float by things you can use, and the key or thumb that uses them.

local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Client = script.Parent.Parent
local State = require(Client.State)
local Kit = require(Client.Ui.Kit)

local Interact = {}

local color = Kit.color
local shown: { [ProximityPrompt]: { gui: any, bar: any, key: any, began: number? } } = {}

local function show(prompt: ProximityPrompt, kind: Enum.ProximityPromptInputType)
	local gui = Kit.new("BillboardGui", {
		Name = "Prompt",
		AlwaysOnTop = true,
		Size = UDim2.fromOffset(260, 58),
		StudsOffset = Vector3.new(0, 0.4, 0),
		LightInfluence = 0,
		Active = true,
		ResetOnSpawn = false,
		Adornee = prompt.Parent,
	})
	local words = prompt.ActionText
	local thumb = kind == Enum.ProximityPromptInputType.Touch
	local key = if thumb then "" elseif kind == Enum.ProximityPromptInputType.Gamepad then "X" else "E"
	local size = Kit.scaleNow()
	local row = Kit.new("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		Selectable = false,
		BackgroundColor3 = color.black,
		BackgroundTransparency = 0.35,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, (if thumb then 50 else 36) * size),
		Parent = gui,
	}, {
		Kit.list(Enum.FillDirection.Horizontal, 9, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center),
		Kit.pad(12, 0),
	})
	local letter: any = nil
	if key ~= "" then
		letter = Kit.text({
			Text = key,
			Font = Kit.mono,
			TextSize = 16 * size,
			TextColor3 = color.black,
			TextXAlignment = Enum.TextXAlignment.Center,
			Size = UDim2.fromOffset(24 * size, 22 * size),
			LayoutOrder = 1,
			Parent = row,
		})
		letter.BackgroundTransparency = 0
		letter.BackgroundColor3 = color.bone
		letter.BorderSizePixel = 0
	end
	Kit.text({ Text = words, TextSize = 19 * size, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), LayoutOrder = 2, Parent = row })
	local bar = Kit.box({
		BackgroundColor3 = color.amber,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, (if thumb then 28 else 21) * size),
		Size = UDim2.fromOffset(0, 3),
		Parent = gui,
	})
	-- Fingers press the words themselves.
	row.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			prompt:InputHoldBegin()
		end
	end)
	row.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			prompt:InputHoldEnd()
		end
	end)
	shown[prompt] = { gui = gui, bar = bar, key = letter, began = nil }
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local changed = prompt:GetPropertyChangedSignal("ActionText"):Connect(function()
		for _, item in row:GetChildren() do
			if item:IsA("TextLabel") and item ~= letter then
				item.Text = prompt.ActionText
			end
		end
	end)
	prompt.PromptHidden:Once(function()
		changed:Disconnect()
		shown[prompt] = nil
		gui:Destroy()
	end)
end

function Interact.start()
	ProximityPromptService.MaxPromptsVisible = 1
	ProximityPromptService.PromptShown:Connect(function(prompt, kind)
		if prompt.Style == Enum.ProximityPromptStyle.Custom then
			show(prompt, kind)
		end
	end)
	ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
		if shown[prompt] then
			shown[prompt].began = os.clock()
		end
	end)
	ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
		if shown[prompt] then
			shown[prompt].began = nil
		end
	end)
	RunService.Heartbeat:Connect(function()
		for prompt, item in shown do
			local k = if item.began and prompt.HoldDuration > 0 then math.clamp((os.clock() - item.began) / prompt.HoldDuration, 0, 1) else 0
			item.bar.Size = UDim2.fromOffset(120 * k, 3)
		end
	end)
	-- Nothing to press while something else has your attention.
	local function read()
		ProximityPromptService.Enabled = State.free()
	end
	State.changed:connect(read)
	read()
end

return Interact
