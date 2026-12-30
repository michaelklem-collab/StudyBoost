--!nonstrict
-- Building blocks of the interface: bone-coloured type on near-black, nothing round, nothing shiny.
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local U = require(script.Parent.Parent.State)
local K = {}
function K.rgb(h)
	return Color3.fromRGB(h // 65536, h // 256 % 256, h % 256)
end
K.BONE, K.DIM, K.RED, K.BG, K.LINE, K.PAPER, K.INK, K.GREEN = K.rgb(0xd9d4c3), K.rgb(0x9a9484), K.rgb(0xb0392a), K.rgb(0x0a0b0b), K.rgb(0x3a3934), K.rgb(0xcfc6ac), K.rgb(0x221d17), K.rgb(0x7fd39a)
K.TYPE, K.MONO = Enum.Font.SpecialElite, Enum.Font.RobotoMono
K.touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

function K.new(class: string, props)
	local o = Instance.new(class)
	local parent = props.Parent
	for k, v in props do
		if k ~= "Parent" then
			o[k] = v
		end
	end
	o.Parent = parent
	return o
end
function K.screen(name: string, order: number)
	local g = K.new("ScreenGui", { Name = name, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = order, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = U.me:WaitForChild("PlayerGui") })
	return g
end
-- everything is drawn for a 720 pixel high screen and scaled with it
function K.root(gui, props)
	local f = K.new("Frame", { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = gui })
	for k, v in props or {} do
		f[k] = v
	end
	local s = K.new("UIScale", { Parent = f })
	local function fit()
		local v = workspace.CurrentCamera.ViewportSize
		local k = math.clamp(math.min(v.Y / 720, v.X / 1000), 0.5, 2.4)
		s.Scale = k
		f.Size = UDim2.fromScale(1 / k, 1 / k)
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	return f
end
function K.frame(parent, x, y, w, h, color, alpha)
	return K.new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or K.BG, BackgroundTransparency = alpha or 0, BorderSizePixel = 0, Parent = parent })
end
function K.label(parent, text, size, color, props)
	local l = K.new("TextLabel", { BackgroundTransparency = 1, Text = text, TextSize = size, TextColor3 = color or K.BONE, Font = K.TYPE, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Size = UDim2.new(1, 0, 0, size + 6) })
	for k, v in props or {} do
		l[k] = v
	end
	l.Parent = parent
	return l
end
function K.stroke(o, color, thick)
	return K.new("UIStroke", { Color = color or K.LINE, Thickness = thick or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = o })
end
function K.list(parent, pad, horizontal, props)
	local l = K.new("UIListLayout", { Padding = UDim.new(0, pad or 8), FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder, Parent = parent })
	for k, v in props or {} do
		l[k] = v
	end
	return l
end
K.click = function() end -- the sound, set by the client
-- a line of text one can press. kind: "menu" (text only), "box", "red"
function K.button(parent, text, size, kind, f, props)
	local b = K.new("TextButton", { AutoButtonColor = false, BackgroundColor3 = if kind == "red" then K.rgb(0x5a1d16) else K.rgb(0x171816), BackgroundTransparency = if kind == "menu" then 1 else 0.1, BorderSizePixel = 0, Text = text, TextSize = size, Font = K.TYPE, TextColor3 = K.BONE, Size = UDim2.fromOffset(220, size + 22), Selectable = true })
	for k, v in props or {} do
		b[k] = v
	end
	local st = if kind ~= "menu" then K.stroke(b) else nil
	local function hot(on)
		b.TextColor3 = if on and kind == "menu" then K.RED else K.BONE
		if st then
			st.Color = if on then K.BONE else K.LINE
		end
	end
	b.MouseEnter:Connect(function()
		hot(true)
	end)
	b.MouseLeave:Connect(function()
		hot(false)
	end)
	b.SelectionGained:Connect(function()
		hot(true)
	end)
	b.SelectionLost:Connect(function()
		hot(false)
	end)
	b.Activated:Connect(function()
		K.click()
		f(b)
	end)
	b.Parent = parent
	return b
end
function K.scroll(parent, props)
	local s = K.new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = K.DIM, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Selectable = false })
	for k, v in props or {} do
		s[k] = v
	end
	s.Parent = parent
	return s
end
function K.clear(o)
	for _, c in o:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end
-- windows: one at a time. A window frees the mouse, and Escape or B closes it
local open = {}
function K.window(name, frame, onClose)
	open[name] = { frame = frame, close = onClose }
	frame.Visible = false
	K.new("TextButton", { Name = "Free", Modal = true, Text = "", BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 1), Selectable = false, Parent = frame })
end
function K.open(name, first)
	K.close()
	U.modal = name
	open[name].frame.Visible = true
	U.fire("modal", name)
	if U.input == "pad" then
		GuiService.SelectedObject = first or open[name].frame:FindFirstChildWhichIsA("TextButton", true)
	end
end
function K.close()
	local n = U.modal
	if n then
		U.modal = nil
		open[n].frame.Visible = false
		GuiService.SelectedObject = nil
		if open[n].close then
			open[n].close()
		end
		U.fire("modal", nil)
	end
end
-- the usual window: dark sheet with a title and a way out
function K.sheet(gui, name, title, w, h, onClose)
	local back = K.new("Frame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, BorderSizePixel = 0, Parent = gui })
	local root = K.root(back)
	local s = K.new("Frame", { Name = "Sheet", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h), BackgroundColor3 = K.BG, BackgroundTransparency = 0.04, BorderSizePixel = 0, Parent = root })
	K.stroke(s)
	K.label(s, title, 24, K.BONE, { Name = "Title", Position = UDim2.fromOffset(26, 20), Size = UDim2.new(1, -160, 0, 30) })
	K.new("Frame", { Position = UDim2.fromOffset(26, 56), Size = UDim2.new(1, -52, 0, 1), BackgroundColor3 = K.LINE, BorderSizePixel = 0, Parent = s })
	K.button(s, "CLOSE", 14, "box", K.close, { Name = "Close", Position = UDim2.new(1, -112, 0, 14), Size = UDim2.fromOffset(86, 32) })
	K.window(name, back, onClose)
	return s
end
return K
