--!nonstrict
-- Interface kit: one palette, three typefaces, a handful of parts everything is built from.
local Players = game:GetService("Players")
local Audio = require(script.Parent.Audio)
local Settings = require(script.Parent.Settings)
local U = {}
local rgb = Color3.fromRGB
U.INK, U.PANEL, U.LINE, U.BONE, U.DIM, U.AMBER, U.RED, U.GREEN = rgb(13, 16, 15), rgb(23, 27, 25), rgb(64, 70, 64), rgb(232, 228, 214), rgb(150, 154, 144), rgb(232, 163, 61), rgb(224, 82, 62), rgb(126, 214, 146)
U.HEAD = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.SemiBold)
U.BODY = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Regular)
U.BOLD = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)
U.MONO = Font.new("rbxasset://fonts/families/RobotoMono.json", Enum.FontWeight.Medium)
U.touch = Settings.touch
U.REF = if Settings.touch then Vector2.new(1120, 520) else Vector2.new(1600, 900)

function U.make(class: string, props, children)
	local o = Instance.new(class) :: any
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
	end
	local parent
	for k, v in props do
		if k == "Parent" then
			parent = v
		else
			o[k] = v
		end
	end
	for _, c in children or {} do
		c.Parent = o
	end
	o.Parent = parent
	return o
end
local make = U.make

function U.screen(name: string, order: number)
	local gui = make("ScreenGui", { Name = name, IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = order, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	-- a stage laid out in reference units and scaled to the window
	local stage = make("Frame", { Name = "Stage", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = gui })
	local scale = make("UIScale", { Parent = stage })
	local function fit()
		local s = gui.AbsoluteSize
		if s.X > 0 and s.Y > 0 then
			local k = math.clamp(math.min(s.X / U.REF.X, s.Y / U.REF.Y), 0.45, 2.2)
			scale.Scale = k
			stage.Size = UDim2.fromScale(1 / k, 1 / k)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return gui, stage
end

function U.text(props)
	props.BackgroundTransparency = 1
	props.FontFace = props.FontFace or U.BODY
	props.TextColor3 = props.TextColor3 or U.BONE
	props.TextSize = props.TextSize or 16
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return make("TextLabel", props)
end

function U.button(props, onClick)
	props.AutoButtonColor = false
	props.FontFace = props.FontFace or U.BOLD
	props.TextColor3 = props.TextColor3 or U.BONE
	props.TextSize = props.TextSize or 17
	props.BackgroundColor3 = props.BackgroundColor3 or U.PANEL
	local b = make("TextButton", props)
	b.MouseEnter:Connect(function()
		Audio.ui("click", 0.12, 1.8)
		b:SetAttribute("Hover", true)
	end)
	b.MouseLeave:Connect(function()
		b:SetAttribute("Hover", nil)
	end)
	b.Activated:Connect(function()
		Audio.ui("click", 0.5, 1)
		onClick(b)
	end)
	return b
end

function U.list(dir, pad: number, props)
	props = props or {}
	props.FillDirection = Enum.FillDirection[dir]
	props.Padding = UDim.new(0, pad)
	props.SortOrder = Enum.SortOrder.LayoutOrder
	return make("UIListLayout", props)
end
function U.pad(l, t, r, b)
	return make("UIPadding", { PaddingLeft = UDim.new(0, l), PaddingTop = UDim.new(0, t or l), PaddingRight = UDim.new(0, r or l), PaddingBottom = UDim.new(0, b or t or l) })
end

-- modal window with a title bar; returns gui body and close()
function U.modal(stage, title: string, w: number, h: number, onClose)
	local shade = make("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = U.INK, BackgroundTransparency = 0.35, Size = UDim2.fromScale(1, 1), ZIndex = 50, Parent = stage })
	local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, math.min(h, U.REF.Y - 40)), BackgroundColor3 = U.PANEL, ZIndex = 51, Parent = shade })
	make("Frame", { BackgroundColor3 = U.AMBER, Size = UDim2.new(0, 56, 0, 3), ZIndex = 52, Parent = box })
	U.text({ Text = title, FontFace = U.HEAD, TextSize = 28, Position = UDim2.fromOffset(28, 18), Size = UDim2.new(1, -100, 0, 36), ZIndex = 52, Parent = box })
	local function close()
		shade:Destroy()
		if onClose then
			onClose()
		end
	end
	U.button({ Text = "CLOSE", TextSize = 15, TextColor3 = U.DIM, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 18), Size = UDim2.fromOffset(70, 36), ZIndex = 52, Parent = box }, close)
	local body = make("ScrollingFrame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(28, 68), Size = UDim2.new(1, -44, 1, -84), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = U.LINE, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 52, Parent = box }, { U.list("Vertical", 6) })
	return body, close
end

return U
