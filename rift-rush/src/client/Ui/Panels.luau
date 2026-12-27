--!strict
-- One window at a time, in the middle of the screen, with a big close button.

local Kit = require(script.Parent.Kit)
local Screen = require(script.Parent.Screen)

local Panels = {}

type Build = (Frame, any) -> (() -> ())?
local builders: { [string]: { title: string, color: Color3, build: Build } } = {}
local layer: Frame
local window: Frame? = nil
local cleanup: (() -> ())? = nil
Panels.open = nil :: string?

function Panels.add(name: string, title: string, color: Color3, build: Build)
	builders[name] = { title = title, color = color, build = build }
end

function Panels.close()
	if cleanup then
		cleanup()
		cleanup = nil
	end
	if window then
		window:Destroy()
		window = nil
	end
	Panels.open = nil
end

-- `arg` is handed to the panel, e.g. which creature to show first.
function Panels.show(name: string, arg: any?)
	Panels.close()
	local panel = builders[name]
	Panels.open = name
	local body = Kit.box({ Name = "Body", Position = UDim2.fromOffset(20, 78), Size = UDim2.new(1, -40, 1, -98) })
	window = Kit.box({
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.49),
		Size = UDim2.fromOffset(980, 580),
		BackgroundColor3 = Kit.color.panel,
		Active = true,
		Parent = layer,
	}, {
		Kit.corner(26),
		Kit.stroke(5),
		Kit.box({ BackgroundColor3 = panel.color, Size = UDim2.new(1, 0, 0, 62) }, {
			Kit.corner(26),
			Kit.box({ BackgroundColor3 = panel.color, Position = UDim2.new(0, 0, 1, -26), Size = UDim2.new(1, 0, 0, 26) }),
			Kit.outlined({ Text = panel.title, TextSize = 34, Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -120, 1, 0), ZIndex = 2 }),
		}),
		Kit.button({
			Text = "X",
			TextSize = 30,
			BackgroundColor3 = Color3.fromRGB(255, 84, 104),
			Radius = 18,
			ZIndex = 5,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 14, 0, -14),
			Size = UDim2.fromOffset(70, 70),
		}, Panels.close),
		body,
	})
	cleanup = panel.build(body, arg)
end

function Panels.toggle(name: string)
	if Panels.open == name then
		Panels.close()
	else
		Panels.show(name)
	end
end

function Panels.start()
	layer = Screen.layer("Panels", 5)
end

return Panels
