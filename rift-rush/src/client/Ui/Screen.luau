--!strict
-- Screen layers. Everything is laid out for an 1180 x 640 screen and scaled to fit, so
-- a phone shows the same interface as a monitor, just sized for it.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Kit = require(script.Parent.Kit)

local Screen = {}

local scales: { { scale: UIScale, root: Frame } } = {}

local function fit()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local view = camera.ViewportSize
	local scale = math.clamp(math.min(view.X / 1180, view.Y / 640), 0.52, 1.4)
	for _, layer in scales do
		layer.scale.Scale = scale
		layer.root.Size = UDim2.fromScale(1 / scale, 1 / scale)
	end
end

local function gui(name: string, order: number): ScreenGui
	return Kit.new("ScreenGui", {
		Name = name,
		DisplayOrder = order,
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
end

-- A scaled full-screen frame.
function Screen.layer(name: string, order: number): Frame
	local scale = Kit.new("UIScale", {})
	local root = Kit.box({ Name = "Root", Size = UDim2.fromScale(1, 1), Parent = gui(name, order) }, { scale })
	table.insert(scales, { scale = scale, root = root })
	fit()
	return root
end

-- An unscaled layer, for things that must line up with Roblox's own touch buttons.
function Screen.raw(name: string, order: number): ScreenGui
	return gui(name, order)
end

function Screen.start()
	local function hook()
		local camera = Workspace.CurrentCamera
		if camera then
			camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
		end
		fit()
	end
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hook)
	hook()
end

return Screen
