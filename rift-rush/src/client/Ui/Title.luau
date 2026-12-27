--!strict
-- The name of the game over a dusk sky, while the save loads. It never holds anyone up:
-- it goes as soon as there is something to see.

local TweenService = game:GetService("TweenService")

local State = require(script.Parent.Parent.State)
local Kit = require(script.Parent.Kit)
local Screen = require(script.Parent.Screen)

local Title = {}

local LETTERS = { "R", "I", "F", "T", " ", "R", "U", "S", "H" }

function Title.start()
	local layer = Screen.layer("Title", 40)
	local sky = Kit.box(
		{ BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 1, 160), Active = true, Parent = layer },
		{
			Kit.new("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(58, 32, 128)),
					ColorSequenceKeypoint.new(0.55, Color3.fromRGB(196, 84, 178)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 184, 132)),
				}),
			}),
		}
	)
	for i = 1, 26 do -- stars
		local size = 3 + i % 4 * 2
		Kit.box({
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.25 + i % 3 * 0.2,
			Position = UDim2.fromScale((i * 0.381) % 1, (i * 0.227) % 0.5 + 0.04),
			Size = UDim2.fromOffset(size, size),
			Parent = sky,
		}, { Kit.corner(6) })
	end
	Kit.portal({ Kit.color.mint, Kit.color.pink, Kit.color.sun }, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.43), Size = UDim2.fromOffset(400, 400), Parent = sky })
	local word = Kit.box({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(900, 150), Parent = sky }, {
		Kit.list(Enum.FillDirection.Horizontal, 2, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center),
	})
	for i, letter in LETTERS do
		local color = if i <= 4 then Color3.new(1, 1, 1) else Kit.color.sun
		local label = Kit.outlined({
			Text = letter,
			TextSize = 132,
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Center,
			Rotation = if i % 2 == 0 then 4 else -4,
			Size = UDim2.fromOffset(if letter == " " then 34 elseif letter == "I" then 48 else 90, 140),
			LayoutOrder = i,
			Parent = word,
		}, 9)
		local pop = Kit.new("UIScale", { Scale = 0.2, Parent = label })
		task.delay(i * 0.05, function()
			TweenService:Create(pop, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end)
	end
	Kit.outlined({
		Text = "Collect. Escape. Evolve.",
		TextSize = 34,
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.68),
		Size = UDim2.fromOffset(600, 44),
		Parent = sky,
	}, 4)

	task.spawn(function()
		local since = os.clock()
		while not State.profile or os.clock() - since < 1.4 do
			task.wait(0.1)
			if os.clock() - since > 45 then
				break
			end
		end
		TweenService:Create(sky, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(0.5, -0.8) }):Play()
		task.wait(0.5)
		local gui = layer.Parent
		if gui then
			gui:Destroy()
		end
	end)
end

return Title
