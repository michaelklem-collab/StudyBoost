--!strict
-- The look of the interface: typewriter and terminal type, bone on black, one amber, one
-- dull red. Thin lines, no boxes unless something is on paper.

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Audio = require(script.Parent.Parent.Audio)

local Kit = {}

local rgb = Color3.fromRGB

Kit.color = {
	black = rgb(8, 9, 9),
	panel = rgb(15, 16, 16),
	line = rgb(64, 62, 56),
	bone = rgb(222, 214, 194),
	dim = rgb(150, 144, 130),
	amber = rgb(226, 170, 82),
	red = rgb(196, 70, 54),
	glow = rgb(130, 255, 214),
	paper = rgb(214, 204, 176),
	ink = rgb(38, 32, 26),
	screen = rgb(150, 220, 190),
}
Kit.type = Enum.Font.SpecialElite
Kit.mono = Enum.Font.RobotoMono
Kit.hand = Enum.Font.IndieFlower

type Props = { [string]: any }

function Kit.new(class: string, props: Props, children: { Instance }?): any
	local instance = Instance.new(class :: any) :: any
	for key, value in props do
		if key ~= "Parent" then
			instance[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	if props.Parent then
		instance.Parent = props.Parent
	end
	return instance
end
local new = Kit.new

function Kit.box(props: Props, children: { Instance }?): any
	props.BorderSizePixel = 0
	if props.BackgroundColor3 == nil then
		props.BackgroundTransparency = props.BackgroundTransparency or 1
	end
	return new("Frame", props, children)
end

function Kit.text(props: Props, children: { Instance }?): any
	props.BackgroundTransparency = 1
	props.Font = props.Font or Kit.type
	props.TextColor3 = props.TextColor3 or Kit.color.bone
	props.TextSize = props.TextSize or 20
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return new("TextLabel", props, children)
end

-- For words over the world: a soft dark edge.
function Kit.over(props: Props): any
	return Kit.text(props, { new("UIStroke", { Thickness = 2, Color = Kit.color.black, Transparency = 0.35 }) })
end

function Kit.list(direction: Enum.FillDirection, gap: number, align: Enum.HorizontalAlignment?, valign: Enum.VerticalAlignment?): UIListLayout
	return new("UIListLayout", {
		FillDirection = direction,
		Padding = UDim.new(0, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left,
		VerticalAlignment = valign or Enum.VerticalAlignment.Top,
	})
end

function Kit.pad(x: number, y: number?): UIPadding
	local h, v = UDim.new(0, x), UDim.new(0, y or x)
	return new("UIPadding", { PaddingTop = v, PaddingBottom = v, PaddingLeft = h, PaddingRight = h })
end

function Kit.stroke(color: Color3?, thickness: number?): UIStroke
	return new("UIStroke", { Color = color or Kit.color.line, Thickness = thickness or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

function Kit.rule(props: Props): any
	props.BackgroundColor3 = props.BackgroundColor3 or Kit.color.line
	props.Size = props.Size or UDim2.new(1, 0, 0, 1)
	return Kit.box(props)
end

function Kit.scroll(props: Props, children: { Instance }?): any
	props.BackgroundTransparency = 1
	props.BorderSizePixel = 0
	props.ScrollBarThickness = props.ScrollBarThickness or 4
	props.ScrollBarImageColor3 = Kit.color.dim
	props.CanvasSize = UDim2.new()
	props.AutomaticCanvasSize = props.AutomaticCanvasSize or Enum.AutomaticSize.Y
	props.ScrollingDirection = props.ScrollingDirection or Enum.ScrollingDirection.Y
	props.Selectable = false
	return new("ScrollingFrame", props, children)
end

-- Words you can press. A line grows beside them when you're on them.
-- `Boxed` gives it an edge, for keys and choices.
function Kit.button(props: Props, press: () -> (), children: { Instance }?): any
	local base: Color3 = props.TextColor3 or Kit.color.bone
	local boxed, quiet = props.Boxed, props.Quiet
	props.Boxed, props.Quiet = nil, nil
	props.TextColor3 = base
	props.AutoButtonColor = false
	props.BorderSizePixel = 0
	props.Font = props.Font or Kit.type
	props.TextSize = props.TextSize or 22
	props.Text = props.Text or ""
	props.BackgroundColor3 = props.BackgroundColor3 or Kit.color.panel
	props.BackgroundTransparency = props.BackgroundTransparency or (if boxed then 0.25 else 1)
	local button = new("TextButton", props, children)
	local edge: any = if boxed then Kit.stroke() else nil
	if edge then
		edge.Parent = button
	end
	local mark = Kit.box({
		Name = "Mark",
		BackgroundColor3 = Kit.color.amber,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, if boxed then 0 else -12, 0.5, 0),
		Size = UDim2.new(0, 2, 0, 0),
		Parent = button,
	})
	local function lit(on: boolean)
		local info = TweenInfo.new(0.16)
		TweenService:Create(button, info, { TextColor3 = if on then Kit.color.amber else base }):Play()
		TweenService:Create(mark, info, { Size = UDim2.new(0, 2, if on then 0.7 else 0, 0) }):Play()
		if edge then
			TweenService:Create(edge, info, { Color = if on then Kit.color.amber else Kit.color.line }):Play()
		end
		if on then
			Audio.play("ui_move")
		end
	end
	button.MouseEnter:Connect(function()
		lit(true)
	end)
	button.MouseLeave:Connect(function()
		lit(false)
	end)
	button.SelectionGained:Connect(function()
		lit(true)
	end)
	button.SelectionLost:Connect(function()
		lit(false)
	end)
	button.Activated:Connect(function()
		if not quiet then
			Audio.play("ui_pick")
		end
		press()
	end)
	return button
end

function Kit.clear(parent: Instance)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

function Kit.fade(item: any, seconds: number, goal: Props)
	TweenService:Create(item, TweenInfo.new(seconds, Enum.EasingStyle.Sine), goal):Play()
end

-- Screens -------------------------------------------------------------------------------------

local scales: { UIScale } = {}
local roots: { any } = {}

function Kit.scaleNow(): number
	local size = Workspace.CurrentCamera.ViewportSize
	return math.clamp(math.min(size.X / 1180, size.Y / 660), 0.72, 1.8)
end

local function fit()
	local k = Kit.scaleNow()
	for i, scale in scales do
		scale.Scale = k
		roots[i].Size = UDim2.fromScale(1 / k, 1 / k)
	end
end

-- A layer. Everything in it is drawn as if the screen were about 1180 by 660.
function Kit.screen(name: string, order: number, full: boolean?): (any, any)
	local gui = new("ScreenGui", { Name = name, DisplayOrder = order, ResetOnSpawn = false, IgnoreGuiInset = full == true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	local scale = new("UIScale", {})
	local root = Kit.box({ Name = "Root", Size = UDim2.fromScale(1, 1), Parent = gui }, { scale })
	table.insert(scales, scale)
	table.insert(roots, root)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	fit()
	return root, gui
end

function Kit.start()
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end

function Kit.touch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

function Kit.gamepad(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end

-- On a gamepad, start somewhere.
function Kit.focus(item: any?)
	if item == nil or Kit.gamepad() then
		GuiService.SelectedObject = item
	end
end

-- The name of a control on whatever they're holding.
function Kit.key(keyboard: string, gamepad: string): string
	return if Kit.gamepad() then gamepad else keyboard
end

return Kit
