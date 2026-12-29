--!nonstrict
-- Interface kit: one palette, two typefaces and a handful of parts that everything is built from.
-- Fat outlines, round corners and buttons with a lip, like stickers.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Audio = require(script.Parent.Audio)
local State = require(script.Parent.State)
local U = {}
local rgb, V2 = Color3.fromRGB, Vector2.new
U.INK, U.DEEP, U.PANEL, U.SOFT, U.CREAM, U.WHITE, U.DIM = rgb(34, 28, 62), rgb(58, 40, 122), rgb(98, 70, 196), rgb(128, 100, 226), rgb(255, 248, 232), rgb(255, 255, 255), rgb(206, 194, 250)
U.YELLOW, U.GREEN, U.RED, U.PINK, U.BLUE, U.GREY, U.ORANGE = rgb(255, 212, 58), rgb(92, 214, 92), rgb(255, 92, 100), rgb(255, 104, 190), rgb(70, 160, 255), rgb(150, 142, 184), rgb(255, 150, 52)
U.HEAD = Font.new("rbxasset://fonts/families/LuckiestGuy.json", Enum.FontWeight.Regular)
U.BOLD = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Regular)
U.touch = State.touch
U.W, U.H = if State.touch then 1120 else 1280, if State.touch then 520 else 720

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
function U.corner(r: number)
	return make("UICorner", { CornerRadius = UDim.new(0, r) })
end
function U.line(t: number, color: Color3?)
	return make("UIStroke", { Color = color or U.INK, Thickness = t, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round })
end
function U.at(x: number, y: number)
	return UDim2.fromOffset(x, y)
end

-- one ScreenGui each, with a stage in reference units scaled to the window
function U.screen(name: string, order: number)
	local gui = make("ScreenGui", { Name = name, IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = order, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	local stage = make("Frame", { Name = "Stage", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = gui })
	local scale = make("UIScale", { Parent = stage })
	local function fit()
		local s = gui.AbsoluteSize
		if s.X > 0 and s.Y > 0 then
			local k = math.clamp(math.min(s.X / U.W, s.Y / U.H), 0.4, 3)
			scale.Scale = k
			stage.Size = UDim2.fromScale(1 / k, 1 / k)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return gui, stage
end

-- text; o.outline draws the dark edge, on by default for headlines
function U.text(props)
	local edge = props.outline
	props.outline = nil
	props.BackgroundTransparency = 1
	props.FontFace = props.FontFace or U.BOLD
	props.TextColor3 = props.TextColor3 or U.WHITE
	props.TextSize = props.TextSize or 18
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	local t = make("TextLabel", props)
	if edge or (edge == nil and props.FontFace == U.HEAD) then
		make("UIStroke", { Color = U.INK, Thickness = math.clamp(props.TextSize / 11, 1.5, 4), LineJoinMode = Enum.LineJoinMode.Round, Parent = t })
	end
	return t
end
function U.frame(props, r: number?, stroke: number?)
	local f = make("Frame", props)
	if r then
		U.corner(r).Parent = f
	end
	if stroke then
		U.line(stroke).Parent = f
	end
	return f
end

-- light from above on anything coloured
function U.shine(o, dark: number?)
	local k = dark or 0.76
	return make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(k, k, math.min(1, k + 0.06))), Parent = o })
end

-- a button with a lip that goes down when pressed. props: Position, Size (offsets), Parent ...
function U.button(props, text: string, color: Color3, onClick)
	local size = props.TextSize or 20
	props.TextSize = nil
	props.Text, props.AutoButtonColor, props.BackgroundColor3 = "", false, color:Lerp(U.INK, 0.45)
	local b = make("TextButton", props, { U.corner(12), U.line(3) })
	local face = U.text({ Name = "Face", Text = text, TextSize = size, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 1, -5), Parent = b, outline = true })
	face.BackgroundTransparency, face.BackgroundColor3 = 0, color
	U.corner(12).Parent = face
	U.shine(face, 0.8)
	b.MouseEnter:Connect(function()
		Audio.play("hover")
		face.BackgroundColor3 = b.BackgroundColor3:Lerp(U.WHITE, 0.55)
	end)
	local function rest()
		face.Position = UDim2.new()
		face.BackgroundColor3 = b:GetAttribute("Color") or color
	end
	b.MouseLeave:Connect(rest)
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			face.Position = U.at(0, 4)
		end
	end)
	b.InputEnded:Connect(rest)
	b.Activated:Connect(function()
		Audio.play("click")
		onClick(b)
	end)
	return b
end
-- text and colour of a button made above; off = greyed out (it can still be pressed to hear why)
function U.setButton(b, text: string, color: Color3)
	b.Face.Text, b.Face.BackgroundColor3 = text, color
	b.BackgroundColor3 = color:Lerp(U.INK, 0.45)
	b:SetAttribute("Color", color)
end
-- a small rounded label
function U.chip(parent, x: number, y: number, w: number, text: string, color: Color3, size: number?)
	local f = U.frame({ Position = U.at(x, y), Size = U.at(w, (size or 15) + 11), BackgroundColor3 = color, Parent = parent }, 9, 2)
	return U.text({ Name = "T", Text = text, TextSize = size or 15, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), Parent = f, outline = true }), f
end

-- animation: f(0..1) eased, over so many seconds. A new one on the same key replaces the old one
local running = {}
RunService.Heartbeat:Connect(function(dt)
	for key, a in table.clone(running) do
		a.t = math.min(1, a.t + dt / a.time)
		local e = 1 - (1 - a.t) ^ 3
		if a.back then
			e = 1 + 2.7 * (a.t - 1) ^ 3 + 1.7 * (a.t - 1) ^ 2
		end
		if a.t >= 1 then
			running[key] = nil
			e = 1
		end
		a.f(e)
		if a.t >= 1 and a.done then
			a.done()
		end
	end
end)
function U.animate(key, time_: number, f, done, back: boolean?)
	running[key] = { t = 0, time = time_, f = f, done = done, back = back }
	f(0)
end

-- a window in the middle of the screen. Returns {root, body, open, close, isOpen}
function U.window(stage, title: string, w: number, h: number, color: Color3?)
	local win: any = { isOpen = false }
	local root = U.frame({ Name = "Window", Visible = false, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = U.at(w, h), BackgroundColor3 = color or U.PANEL, Active = true, Parent = stage }, 24, 5)
	U.shine(root, 0.72)
	U.frame({ Position = U.at(0, 0), Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = U.DEEP, Parent = root }, 24)
	U.frame({ Position = U.at(0, 34), Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = U.DEEP, Parent = root })
	U.text({ Name = "Title", Text = title, FontFace = U.HEAD, TextSize = 36, TextColor3 = U.YELLOW, Position = U.at(24, 10), Size = U.at(w - 120, 42), Parent = root })
	win.root, win.body = root, make("Frame", { Name = "Body", BackgroundTransparency = 1, Position = U.at(0, 58), Size = UDim2.new(1, 0, 1, -58), Parent = root })
	win.w, win.h = w, h - 58
	function win.open()
		if win.isOpen then
			return
		end
		win.isOpen, root.Visible = true, true
		U.animate(root, 0.28, function(k)
			root.Position = UDim2.new(0.5, 0, 0.5, (1 - k) * 60)
		end, nil, true)
		if win.onOpen then
			win.onOpen()
		end
	end
	function win.close()
		if win.isOpen then
			win.isOpen, root.Visible = false, false
			if win.onClose then
				win.onClose()
			end
		end
	end
	U.button({ Name = "Close", Position = UDim2.new(1, -56, 0, 8), Size = U.at(44, 42), TextSize = 22, Parent = root }, "X", U.RED, function()
		win.close()
	end)
	return win
end
function U.scroll(props)
	props.BackgroundTransparency = 1
	props.ScrollBarThickness, props.ScrollBarImageColor3 = if U.touch then 6 else 9, U.DIM
	props.ScrollingDirection = props.ScrollingDirection or Enum.ScrollingDirection.Y
	props.CanvasSize = UDim2.new()
	props.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
	return make("ScrollingFrame", props)
end

return U
