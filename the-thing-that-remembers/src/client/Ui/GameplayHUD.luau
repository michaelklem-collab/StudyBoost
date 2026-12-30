--!nonstrict
-- What is on the screen while playing: as little as possible.
local HttpService = game:GetService("HttpService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Chapters = require(Shared.Story.Chapters)
local Audio = require(script.Parent.Parent.AudioController)
local Camera = require(script.Parent.Parent.CameraController)
local U = require(script.Parent.Parent.State)
local K = require(script.Parent.Kit)
local H: any = { prompt = nil }
local gui = K.screen("HUD", 20)
local root = K.root(gui)
local dot = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, 4), BackgroundColor3 = K.BONE, BackgroundTransparency = 0.5, BorderSizePixel = 0, Parent = root })
-- the task
local goal = K.new("Frame", { Position = UDim2.fromOffset(34, 34), Size = UDim2.fromOffset(430, 90), BackgroundTransparency = 1, Parent = root })
local goalText = K.label(goal, "", 20, K.BONE, { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -14, 0, 52), TextStrokeTransparency = 0.5 })
local goalHint = K.label(goal, "", 15, K.DIM, { Position = UDim2.fromOffset(14, 54), Size = UDim2.new(1, -14, 0, 60), TextStrokeTransparency = 0.5 })
local bar = K.new("Frame", { Size = UDim2.new(0, 2, 0, 46), BackgroundColor3 = K.RED, BorderSizePixel = 0, Parent = goal })
-- battery and breath
local low = K.new("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -34, 1, -30), Size = UDim2.fromOffset(180, 46), BackgroundTransparency = 1, Parent = root })
local cells = {}
for i = 1, 5 do
	cells[i] = K.new("Frame", { Position = UDim2.fromOffset(92 + (i - 1) * 17, 22), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = K.BONE, BorderSizePixel = 0, Parent = low })
end
local spare = K.label(low, "", 14, K.DIM, { Position = UDim2.fromOffset(0, 20), Size = UDim2.fromOffset(84, 20), TextXAlignment = Enum.TextXAlignment.Right, Font = K.MONO })
local breath = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -34), Size = UDim2.fromOffset(0, 2), BackgroundColor3 = K.BONE, BackgroundTransparency = 0.3, BorderSizePixel = 0, Parent = root })
-- prompt
local ask = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 46), Size = UDim2.fromOffset(420, 60), BackgroundTransparency = 1, Visible = false, Parent = root })
local keyBox = K.new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(30, 26), BackgroundColor3 = K.BG, BackgroundTransparency = 0.25, BorderSizePixel = 0, Font = K.MONO, TextSize = 15, TextColor3 = K.BONE, Text = "E", Parent = ask })
K.stroke(keyBox, K.DIM)
local hold = K.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(0, 0, 0, 3), BackgroundColor3 = K.RED, BorderSizePixel = 0, Parent = keyBox })
local askText = K.label(ask, "", 17, K.BONE, { Position = UDim2.fromOffset(0, 31), TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.4 })
-- messages
local toasts = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 100), Size = UDim2.fromOffset(560, 120), BackgroundTransparency = 1, Parent = root })
K.list(toasts, 4, false, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
-- chapter title
local title = K.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = root })
local t1 = K.label(title, "", 17, K.DIM, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -44), Size = UDim2.fromOffset(700, 24), TextXAlignment = Enum.TextXAlignment.Center })
local t2 = K.label(title, "", 46, K.BONE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(960, 56), TextXAlignment = Enum.TextXAlignment.Center })
local t3 = K.label(title, "", 16, K.DIM, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 48), Size = UDim2.fromOffset(700, 24), TextXAlignment = Enum.TextXAlignment.Center })

function H.toast(text: string)
	local l = K.label(toasts, text, 17, K.BONE, { Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.4, AutomaticSize = Enum.AutomaticSize.Y })
	task.delay(3.6 + #text / 40, function()
		for i = 1, 8 do
			l.TextTransparency, l.TextStrokeTransparency = i / 8, 0.4 + i * 0.075
			task.wait(0.04)
		end
		l:Destroy()
	end)
	while #toasts:GetChildren() > 5 do
		local old = toasts:FindFirstChildWhichIsA("TextLabel")
		if not old then
			break
		end
		old:Destroy()
	end
end
U.on("toast", H.toast)
local visibleUntil, hintOn = 0, false
local function refresh(new)
	local g, h = U.session:GetAttribute("Goal"), U.session:GetAttribute("Hint")
	goalText.Text = g or ""
	goalHint.Text = if hintOn and h then h else ""
	if new and g then
		visibleUntil = os.clock() + 9
		Audio.play("tick", nil, 0.5)
	end
end
U.session:GetAttributeChangedSignal("Goal"):Connect(function()
	hintOn = false
	H.nudged = false
	H.since = os.clock()
	refresh(true)
end)
U.session:GetAttributeChangedSignal("Loop"):Connect(function()
	local n = U.session:GetAttribute("Loop")
	if n and n > 0 then
		H.toast(string.format("%d of 5", n))
	end
end)
function H.hint()
	hintOn = true
	visibleUntil = os.clock() + 14
	refresh(false)
end
function H.showGoal()
	visibleUntil = os.clock() + 7
	refresh(false)
end
U.on("title", function(n, name, place, again)
	if again then
		H.toast("Chapter " .. n .. ": " .. name)
		return
	end
	title.Visible = true
	t1.Text, t2.Text, t3.Text = "CHAPTER " .. n, name, place
	Audio.play("near", nil, 0.6)
	for i = 0, 10 do
		for _, l in { t1, t2, t3 } do
			l.TextTransparency = 1 - i / 10
		end
		task.wait(0.05)
	end
	task.wait(3)
	for i = 0, 14 do
		for _, l in { t1, t2, t3 } do
			l.TextTransparency = i / 14
		end
		task.wait(0.05)
	end
	title.Visible = false
end)

-- touch buttons
local pad
if K.touch then
	pad = K.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = root })
	local function b(text, x, y, w, f, name)
		return K.button(pad, text, 14, "box", f, { Name = name or text, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, x, 1, y), Size = UDim2.fromOffset(w, 58), BackgroundTransparency = 0.45 })
	end
	low.Position = UDim2.new(1, -34, 1, -8)
	H.useButton = b("USE", -34, -120, 110, function() end, "Use")
	b("LIGHT", -156, -60, 76, function()
		U.fire("key", "torch")
	end)
	H.runButton = b("RUN", -34, -190, 76, function()
		Camera.run = not Camera.run
	end)
	b("CROUCH", -156, -130, 76, function()
		U.fire("key", "crouch")
	end)
	b("BAG", -34, -262, 76, function()
		U.fire("key", "bag")
	end)
	b("II", -34, -334, 50, function()
		U.fire("key", "pause")
	end)
	H.useButton.MouseButton1Down:Connect(function()
		if H.prompt then
			H.prompt:InputHoldBegin()
		end
	end)
	H.useButton.MouseButton1Up:Connect(function()
		if H.prompt then
			H.prompt:InputHoldEnd()
		end
	end)
end
function H.setPrompt(p, holdSecs)
	H.prompt = p
	ask.Visible = p ~= nil
	hold.Size = UDim2.new(0, 0, 0, 3)
	if p then
		askText.Text = p.ActionText .. (if p.ObjectText ~= "" then "   " .. p.ObjectText else "")
		keyBox.Text = if U.input == "pad" then "X" elseif U.input == "touch" then "+" else "E"
	end
	_ = holdSecs
end
function H.setHold(k: number)
	hold.Size = UDim2.new(k, 0, 0, 3)
end
function H.items()
	local ok, t = pcall(HttpService.JSONDecode, HttpService, U.session:GetAttribute("Items") or "{}")
	return if ok and type(t) == "table" then t else {}
end
function H.side() -- the side tasks of this chapter: {text, done}
	local def = Chapters[U.session:GetAttribute("Chapter") or 0]
	local ok, t = pcall(HttpService.JSONDecode, HttpService, U.session:GetAttribute("Side") or "{}")
	local out = {}
	for _, s in def and def.side or {} do
		table.insert(out, { s.text, ok and type(t) == "table" and t[s.id] == true })
	end
	return out
end
function H.update(dt)
	local on = U.mode == "play"
	gui.Enabled = on
	if not on then
		return
	end
	local now = os.clock()
	local hidden = U.me:GetAttribute("Hidden") ~= nil
	dot.Visible = U.modal == nil and not hidden
	H.a = math.clamp((H.a or 0) + (if now < visibleUntil and U.modal == nil then dt * 3 else -dt * 1.5), 0, 1)
	goalText.TextTransparency, goalHint.TextTransparency, bar.BackgroundTransparency = 1 - H.a, 1 - H.a, 1 - H.a
	goalText.TextStrokeTransparency, goalHint.TextStrokeTransparency = 1 - H.a * 0.5, 1 - H.a * 0.5
	-- whoever is lost for a while is told that there is help
	if H.since and not H.nudged and now - H.since > 100 and not U.session:GetAttribute("Hunt") then
		H.nudged = true
		H.toast(if U.input == "touch" then "Lost? Open the bag for a hint." elseif U.input == "pad" then "Lost? Press D-pad left for a hint." else "Lost? Press H for a hint.")
	end
	local b = U.me:GetAttribute("Battery") or 1
	local torch = H.items().torch ~= nil
	low.Visible = torch
	for i, c in cells do
		c.BackgroundTransparency = if b * 5 > i - 0.95 then 0.15 else 0.85
		c.BackgroundColor3 = if b < 0.2 then K.RED else K.BONE
	end
	spare.Text = "+" .. (U.me:GetAttribute("Spares") or 0)
	if torch and b <= 0.04 and (U.me:GetAttribute("Spares") or 0) > 0 and now > (H.warned or 0) then
		H.warned = now + 60
		H.toast(if U.input == "touch" then "Battery empty: open the bag" elseif U.input == "pad" then "Battery empty: D-pad up" else "Battery empty: press R")
	end
	local br = U.me:GetAttribute("Breath") or 1
	breath.Size = UDim2.fromOffset(220 * br, 2)
	breath.Visible = br < 0.98
	breath.BackgroundColor3 = if br < 0.3 then K.RED else K.BONE
	if hidden and not H.prompt and not (H.hid == true) then
		H.hid = true
		H.toast(if U.input == "touch" then "USE to step out" elseif U.input == "pad" then "X to step out" else "E to step out")
	elseif not hidden then
		H.hid = false
	end
	if H.runButton then
		H.runButton.BackgroundColor3 = if Camera.run then K.rgb(0x5a1d16) else K.rgb(0x171816)
		H.useButton.TextTransparency = if H.prompt or hidden then 0 else 0.6
	end
end
return H
