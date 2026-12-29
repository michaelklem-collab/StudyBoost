--!nonstrict
-- Interface kit: one palette, three typefaces, a handful of parts everything is built from.
-- Round corners, thick dark edges and fat outlined headlines, as in a comic.
local Players = game:GetService("Players")
local Audio = require(script.Parent.Audio)
local Settings = require(script.Parent.Settings)
local U = {}
local rgb = Color3.fromRGB
U.INK, U.PANEL, U.LINE, U.BONE, U.DIM, U.AMBER, U.RED, U.GREEN = rgb(18, 24, 50), rgb(38, 52, 98), rgb(84, 106, 170), rgb(255, 255, 255), rgb(184, 198, 232), rgb(255, 202, 40), rgb(255, 92, 78), rgb(110, 226, 96)
U.HEAD = Font.new("rbxasset://fonts/families/LuckiestGuy.json", Enum.FontWeight.Regular)
U.BODY = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.SemiBold)
U.BOLD = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Regular)
-- layouts are drawn for a narrow face; these run wider, so they are set a little smaller
local WIDTH = { [U.HEAD] = 0.64, [U.BOLD] = 0.9, [U.BODY] = 0.95 }
U.MONO = Font.new("rbxasset://fonts/families/RobotoMono.json", Enum.FontWeight.Medium)
U.touch = Settings.touch
U.REF = if Settings.touch then Vector2.new(1120, 520) else Vector2.new(1600, 900)

function U.make(class: string, props, children)
	local o = Instance.new(class) :: any
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
	end
	local parent
	local face = props.FontFace
	if face and WIDTH[face] and props.TextSize then
		props.TextSize *= WIDTH[face]
	end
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
	if face == U.HEAD and props.TextColor3 ~= U.INK then -- light headlines carry a dark outline
		local s = Instance.new("UIStroke")
		s.Color, s.Thickness, s.LineJoinMode = U.INK, math.clamp(props.TextSize / 11, 1, 4), Enum.LineJoinMode.Round
		s.Parent = o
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
	if (props.BackgroundTransparency or 0) < 1 then
		local h = props.Size and props.Size.Y.Offset or 0
		make("UICorner", { CornerRadius = UDim.new(0, if h > 44 or h == 0 then 12 else 8), Parent = b })
		make("UIStroke", { Color = U.INK, Thickness = if h > 44 or h == 0 then 3 else 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b })
	end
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
	local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, math.min(h, U.REF.Y - 40)), BackgroundColor3 = U.PANEL, ZIndex = 51, Parent = shade }, {
		make("UICorner", { CornerRadius = UDim.new(0, 18) }),
		make("UIStroke", { Color = U.INK, Thickness = 5 }),
	})
	U.text({ Text = title, FontFace = U.HEAD, TextSize = 40, TextColor3 = U.AMBER, Position = UDim2.fromOffset(28, 18), Size = UDim2.new(1, -100, 0, 36), ZIndex = 52, Parent = box })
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
