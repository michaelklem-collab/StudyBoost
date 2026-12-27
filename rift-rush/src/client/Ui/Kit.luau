--!strict
-- The look of the interface in one place: colours, type, buttons, cards, 3D pictures.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rig = require(Shared.Lib.Rig)
local Audio = require(script.Parent.Parent.Audio)
local Icons = require(script.Parent.Icons)

local Kit = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

Kit.color = {
	ink = rgb(38, 24, 72), -- outlines and dark text
	panel = rgb(74, 50, 128),
	card = rgb(98, 70, 160),
	cardDeep = rgb(58, 38, 106),
	text = rgb(255, 255, 255),
	soft = rgb(212, 198, 244),
	pink = rgb(255, 96, 150),
	mint = rgb(52, 214, 176),
	sun = rgb(255, 198, 60),
	sky = rgb(82, 160, 255),
	grey = rgb(130, 112, 170),
}

Kit.font = Enum.Font.FredokaOne
Kit.body = Enum.Font.GothamMedium
Kit.story = Enum.Font.Merriweather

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

function Kit.corner(radius: number): UICorner
	return new("UICorner", { CornerRadius = UDim.new(0, radius) })
end

function Kit.stroke(thickness: number, color: Color3?): UIStroke
	return new("UIStroke", { Thickness = thickness, Color = color or Kit.color.ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

function Kit.pad(all: number): UIPadding
	local u = UDim.new(0, all)
	return new("UIPadding", { PaddingTop = u, PaddingBottom = u, PaddingLeft = u, PaddingRight = u })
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

function Kit.box(props: Props, children: { Instance }?): Frame
	props.BorderSizePixel = 0
	if props.BackgroundColor3 == nil then
		props.BackgroundTransparency = props.BackgroundTransparency or 1
	end
	return new("Frame", props, children)
end

-- A soft light from above, for windows and cards.
function Kit.shine(): UIGradient
	return new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.35, rgb(236, 228, 250)),
			ColorSequenceKeypoint.new(1, rgb(176, 160, 214)),
		}),
	})
end

-- The coloured strip along the top of a window, with a few bubbles in the corner.
function Kit.banner(title: string, color: Color3): Frame
	local strip = Kit.box({ BackgroundColor3 = color, Size = UDim2.new(1, 0, 0, 62) }, {
		Kit.corner(26),
		Kit.box({ BackgroundColor3 = color, Position = UDim2.new(0, 0, 1, -26), Size = UDim2.new(1, 0, 0, 26) }),
		Kit.box({ BackgroundColor3 = Kit.color.ink, BackgroundTransparency = 0.72, Position = UDim2.new(0, 0, 1, -5), Size = UDim2.new(1, 0, 0, 5), ZIndex = 2 }),
		Kit.outlined({ Text = title, TextSize = 34, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -240, 1, 0), ZIndex = 2 }),
	})
	for _, dot in { { 96, 30, 18 }, { 132, 14, 11 }, { 156, 38, 14 }, { 190, 22, 8 } } do
		Kit.box(
			{ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.72, Position = UDim2.new(1, -dot[1], 0, dot[2] - dot[3] / 2), Size = UDim2.fromOffset(dot[3], dot[3]), Parent = strip },
			{ Kit.corner(20) }
		)
	end
	return strip
end

-- Heading text by default; pass Font = Kit.body for longer copy.
function Kit.text(props: Props, children: { Instance }?): TextLabel
	props.BackgroundTransparency = 1
	props.Font = props.Font or Kit.font
	props.TextColor3 = props.TextColor3 or Kit.color.text
	props.TextSize = props.TextSize or 22
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return new("TextLabel", props, children)
end

-- Text with an outline, for reading over the 3D world.
function Kit.outlined(props: Props, thickness: number?): TextLabel
	return Kit.text(props, { new("UIStroke", { Thickness = thickness or 3, Color = Kit.color.ink }) })
end

-- A chunky button. `props` are for the button; content goes in `children`.
function Kit.button(props: Props, onClick: () -> (), children: { Instance }?): TextButton
	local color: Color3 = props.BackgroundColor3 or Kit.color.pink
	props.BackgroundColor3 = color
	props.AutoButtonColor = false
	props.BorderSizePixel = 0
	props.Font = props.Font or Kit.font
	props.Text = props.Text or ""
	-- White on yellow is hard to read outdoors, so yellow buttons get dark text.
	props.TextColor3 = props.TextColor3 or (if color == Kit.color.sun then Kit.color.ink else Kit.color.text)
	props.TextSize = props.TextSize or 24
	local radius = props.Radius or 16
	props.Radius = nil
	local edge: { any } = props.Edge or { 3 } -- thickness, colour
	props.Edge = nil
	local scale = new("UIScale", { Name = "Press" })
	local button: TextButton = new("TextButton", props, children)
	Kit.corner(radius).Parent = button
	Kit.stroke(edge[1], edge[2]).Parent = button
	scale.Parent = button
	-- A lighter top half gives the button some body.
	new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.5, rgb(240, 236, 250)),
			ColorSequenceKeypoint.new(0.8, rgb(228, 220, 242)),
			ColorSequenceKeypoint.new(0.82, rgb(192, 178, 216)),
			ColorSequenceKeypoint.new(1, rgb(192, 178, 216)),
		}),
		Parent = button,
	})
	local function press(to: number)
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Scale = to }):Play()
	end
	button.MouseEnter:Connect(function()
		press(1.04)
	end)
	button.MouseLeave:Connect(function()
		press(1)
	end)
	-- The same for a gamepad moving over it.
	button.SelectionGained:Connect(function()
		press(1.06)
	end)
	button.SelectionLost:Connect(function()
		press(1)
	end)
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			press(0.93)
		end
	end)
	button.InputEnded:Connect(function()
		press(1)
	end)
	button.Activated:Connect(function()
		Audio.play("tap")
		onClick()
	end)
	return button
end

local function picture(rig: Rig.Rig, props: Props, yaw: number, pitch: number, low: Vector3, high: Vector3): ViewportFrame
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Ambient = props.Ambient or rgb(196, 186, 214)
	props.LightColor = props.LightColor or rgb(255, 250, 240)
	props.LightDirection = Vector3.new(0.6, -1, 1)
	local frame: ViewportFrame = new("ViewportFrame", props)
	Rig.still(rig, CFrame.Angles(0, yaw, 0), 0.35)
	rig.model.Parent = frame
	local camera = Instance.new("Camera")
	camera.FieldOfView = 25
	local middle = (low + high) / 2
	local reach = math.max((high - low).X, (high - low).Y, (high - low).Z * 0.7)
	local distance = reach * 0.5 / math.tan(math.rad(12.5)) * 1.16 + (high - low).Z * 0.4
	local from = middle + (CFrame.Angles(pitch, 0, 0) * CFrame.new(0, 0, -distance)).Position
	camera.CFrame = CFrame.lookAt(from, middle)
	camera.Parent = frame
	frame.CurrentCamera = camera
	return frame
end

local function bounds(rig: Rig.Rig, yaw: number): (Vector3, Vector3)
	Rig.still(rig, CFrame.Angles(0, yaw, 0), 0.35)
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, part in rig.parts do
		local half = part.Size * 0.5
		local r = part.CFrame.Rotation
		-- World half-extents of a turned box.
		local x, y, z = r.XVector * half.X, r.YVector * half.Y, r.ZVector * half.Z
		local reach = Vector3.new(math.abs(x.X) + math.abs(y.X) + math.abs(z.X), math.abs(x.Y) + math.abs(y.Y) + math.abs(z.Y), math.abs(x.Z) + math.abs(y.Z) + math.abs(z.Z)) * 0.86
		low = low:Min(part.Position - reach)
		high = high:Max(part.Position + reach)
	end
	return low, high
end

-- A creature's portrait. With `silhouette` it is a dark mystery shape.
function Kit.creature(id: string, look: Rig.Look, props: Props): ViewportFrame
	look.particles = false
	local rig = Rig.build(id, look)
	if look.silhouette then
		props.Ambient = rgb(255, 255, 255)
		props.LightColor = Color3.new(0, 0, 0)
	end
	local yaw = math.rad(24)
	local low, high = bounds(rig, yaw)
	return picture(rig, props, yaw, math.rad(9), low, high)
end

function Kit.icon(name: string, props: Props): ViewportFrame
	local rig = Rig.fromSpecs(Icons[name], "none", name, {})
	return picture(rig, props, math.rad(12), math.rad(10), Vector3.new(-2.3, -2.3, -1), Vector3.new(2.3, 2.3, 1))
end

-- Small pictures of a portal and an aura in given colours, for the shop.
local function specs(build: ((shape: string, pos: Vector3, size: Vector3, color: Color3, turn: number, glow: boolean) -> ()) -> ()): { any }
	local list = {}
	build(function(shape, pos, size, color, turn, glow)
		table.insert(list, { shape = shape, pos = pos, size = size, rot = Vector3.new(0, 0, turn), color = color, tag = nil, pivot = nil, stage = 1, glow = glow, keep = true, clear = 0 })
	end)
	return list
end

function Kit.portal(colors: { Color3 }, props: Props): ViewportFrame
	local rig = Rig.fromSpecs(
		specs(function(add)
			for i = 1, 14 do
				local a = i / 14 * 2 * math.pi
				local color = colors[(i // 2) % #colors + 1]
				add(
					"box",
					Vector3.new(math.cos(a) * 1.75, math.sin(a) * 1.75, 0),
					Vector3.new(0.84, 0.5, 0.7),
					if i % 2 == 0 then color else color:Lerp(Kit.color.ink, 0.45),
					math.deg(a) + 90,
					i % 2 == 0
				)
			end
			add("ball", Vector3.new(0, 0, 0.1), Vector3.new(3.2, 3.2, 0.3), colors[1], 0, true)
			add("ball", Vector3.new(0.1, 0.1, -0.1), Vector3.new(2, 2, 0.3), colors[2 % #colors + 1]:Lerp(Color3.new(1, 1, 1), 0.2), 0, true)
			add("ball", Vector3.new(0, 0.1, -0.3), Vector3.new(0.9, 0.9, 0.3), Color3.new(1, 1, 1), 0, true)
		end),
		"none",
		"portal",
		{}
	)
	return picture(rig, props, math.rad(12), math.rad(6), Vector3.new(-2.2, -2.2, -1), Vector3.new(2.2, 2.2, 1))
end

function Kit.sparkles(colors: { Color3 }, props: Props): ViewportFrame
	local rig = Rig.fromSpecs(
		specs(function(add)
			for i = 1, 16 do
				local a, d = i * 2.4, 0.5 + i * 0.1
				local size = 0.24 + i % 3 * 0.16
				add("box", Vector3.new(math.cos(a) * d, math.sin(a) * d, 0), Vector3.new(size, size, 0.1), colors[i % #colors + 1], 45, true)
			end
		end),
		"none",
		"aura",
		{}
	)
	return picture(rig, props, 0, 0, Vector3.new(-2.2, -2.2, -1), Vector3.new(2.2, 2.2, 1))
end

-- A bar that fills from the left. Returns the frame and a setter from 0 to 1.
function Kit.bar(props: Props, color: Color3): (Frame, (number) -> ())
	props.BackgroundColor3 = props.BackgroundColor3 or Kit.color.ink
	local fill = Kit.box({ BackgroundColor3 = color, Size = UDim2.fromScale(0, 1) }, { Kit.corner(99) })
	local frame = Kit.box(props, { Kit.corner(99), fill })
	return frame, function(amount: number)
		fill.Size = UDim2.fromScale(math.clamp(amount, 0, 1), 1)
		fill.Visible = amount > 0.01
	end
end

-- An icon followed by a number, e.g. a price.
function Kit.amount(icon: string, value: string, size: number, props: Props): Frame
	props.AutomaticSize = Enum.AutomaticSize.X
	props.Size = props.Size or UDim2.fromOffset(0, size)
	return Kit.box(props, {
		Kit.list(Enum.FillDirection.Horizontal, 4, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center),
		Kit.icon(icon, { Size = UDim2.fromOffset(size, size), LayoutOrder = 1 }),
		Kit.text({ Name = "Value", Text = value, TextSize = size * 0.82, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), LayoutOrder = 2 }),
	})
end

function Kit.clear(parent: Instance)
	for _, child in parent:GetChildren() do
		if not child:IsA("UIComponent") then
			child:Destroy()
		end
	end
end

-- A scrolling area that grows with its content.
function Kit.scroll(props: Props, children: { Instance }?): ScrollingFrame
	props.BackgroundTransparency = 1
	props.BorderSizePixel = 0
	props.ScrollBarThickness = 8
	props.ScrollBarImageColor3 = Kit.color.soft
	props.CanvasSize = UDim2.new()
	props.AutomaticCanvasSize = props.AutomaticCanvasSize or Enum.AutomaticSize.Y
	return new("ScrollingFrame", props, children)
end

return Kit
