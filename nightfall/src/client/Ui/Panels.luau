--!strict
-- Things that stop you walking while you look at them: paper, keypads, dials, screens,
-- the journal, the settings. One at a time, and always a way out.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Lore = require(Shared.Config.Lore)
local Chapters = require(Shared.Config.Chapters)
local State = require(Client.State)
local Audio = require(Client.Audio)
local Feel = require(Client.Feel)
local Bodies = require(Client.World.Bodies)
local Rooms = require(Client.World.Rooms)
local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)

local Panels = {}

local color = Kit.color
local root: any
local current: any = nil
local closing: (() -> ())? = nil
local openAt = 0

function Panels.close()
	if not current then
		return
	end
	local panel, after = current, closing
	current, closing = nil, nil
	Kit.focus(nil)
	panel:Destroy()
	State.set("panel", nil)
	if after then
		(after :: any)()
	end
end

-- A dark sheet over everything. `free` also lets the mouse go.
local function begin(name: string, shade: number, after: (() -> ())?): any
	Panels.close()
	local panel = Kit.new("TextButton", {
		Name = name,
		Text = "",
		AutoButtonColor = false,
		Modal = true, -- frees the mouse in first person
		Selectable = false,
		BackgroundColor3 = Color3.new(),
		BackgroundTransparency = shade,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Parent = root,
	})
	current, closing = panel, after
	openAt = os.clock()
	State.set("panel", name)
	return panel
end

local function leave(panel: any, words: string?)
	return Kit.button({
		Name = "Close",
		Text = words or "Close",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -18),
		Size = UDim2.fromOffset(150, 46),
		TextSize = 21,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = panel,
	}, Panels.close)
end

local function ask(id: string, value: any): any
	local ok, answer = pcall(function()
		return Net.request("Answer"):InvokeServer(id, value)
	end)
	return if ok then answer else false
end

Panels.begin, Panels.leave = begin, leave

-- Paper --------------------------------------------------------------------------------------------

local PAPER: { [string]: any } = {
	note = { back = color.paper, ink = color.ink, font = Kit.type, tilt = -0.8 },
	paper = { back = Color3.fromRGB(196, 194, 178), ink = Color3.fromRGB(34, 36, 34), font = Kit.mono, tilt = 0.6 },
	diary = { back = Color3.fromRGB(206, 192, 158), ink = Color3.fromRGB(38, 34, 60), font = Kit.hand, tilt = -1.2 },
	photo = { back = Color3.fromRGB(208, 202, 186), ink = Color3.fromRGB(44, 40, 34), font = Kit.type, tilt = 1.6 },
	tape = { back = Color3.fromRGB(14, 18, 17), ink = color.screen, font = Kit.mono, tilt = 0 },
	mark = { back = Color3.fromRGB(8, 10, 10), ink = color.glow, font = Kit.hand, tilt = 0 },
}

function Panels.read(id: string, fresh: boolean?, back: (() -> ())?)
	local item = Lore.byId[id]
	if not item then
		return
	end
	local look = PAPER[item.kind]
	local hiss: Sound? = nil
	local panel = begin("read", 0.3, function()
		if hiss then
			hiss:Destroy()
		end
		if back then
			(back :: any)()
		end
	end)
	local tape = item.kind == "tape"
	if tape then
		hiss = Audio.loop("static", "voice", 0.05)
	end
	local sheet = Kit.box({
		Name = "Sheet",
		BackgroundColor3 = look.back,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, -26),
		Size = UDim2.new(0.62, 0, 0.8, 0),
		Rotation = look.tilt,
		Parent = panel,
	}, { Kit.new("UISizeConstraint", { MaxSize = Vector2.new(640, 640) }), Kit.pad(38, 28) })
	if not tape and item.kind ~= "mark" then
		-- Old paper is darker at one end.
		Kit.new("UIGradient", { Rotation = 62, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(196, 184, 160)), Parent = sheet })
	end
	Kit.text({
		Text = item.title,
		Font = if item.kind == "diary" then Kit.hand else Kit.type,
		TextColor3 = look.ink,
		TextSize = 28,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.new(1, 0, 0, 34),
		Parent = sheet,
	})
	Kit.text({
		Text = item.by .. (if fresh then "      NEW EVIDENCE" else ""),
		Font = Kit.mono,
		TextColor3 = look.ink,
		TextTransparency = 0.35,
		TextSize = 13,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(0, 36),
		Size = UDim2.new(1, 0, 0, 18),
		Parent = sheet,
	})
	Kit.rule({ BackgroundColor3 = look.ink, BackgroundTransparency = 0.7, Position = UDim2.fromOffset(0, 62), Parent = sheet })
	local page = Kit.scroll({ Name = "Page", Position = UDim2.fromOffset(0, 74), Size = UDim2.new(1, 0, 1, -74), Parent = sheet })
	local words = Kit.text({
		Text = item.text,
		Font = look.font,
		TextColor3 = look.ink,
		TextSize = if item.kind == "diary" then 25 elseif item.kind == "mark" then 27 else 18,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		LineHeight = 1.18,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, -12, 0, 0),
		Parent = page,
	})
	if tape then
		-- As fast as somebody says it.
		words.MaxVisibleGraphemes = 0
		task.spawn(function()
			local total = utf8.len(item.text) or #item.text
			for i = 1, total, 2 do
				if current ~= panel then
					return
				end
				words.MaxVisibleGraphemes = i
				task.wait(0.05)
			end
			words.MaxVisibleGraphemes = -1
		end)
		Kit.button({
			Text = "Skip",
			Font = Kit.mono,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Center,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromOffset(70, 44),
			Parent = sheet,
		}, function()
			words.MaxVisibleGraphemes = -1
		end)
	end
	Kit.focus(leave(panel, if back then "Back" else "Put it down"))
end

-- Keypad ---------------------------------------------------------------------------------------------

local kinds: { [string]: (any) -> () } = {}

function kinds.keypad(data)
	local panel = begin("keypad", 0.45)
	local box = Kit.box(
		{ Name = "Pad", BackgroundColor3 = color.panel, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -26), Size = UDim2.fromOffset(300, 400), Parent = panel },
		{ Kit.stroke() }
	)
	Kit.text({
		Text = data.title or "ENTER CODE",
		Font = Kit.mono,
		TextSize = 14,
		TextColor3 = color.dim,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(0, 12),
		Size = UDim2.new(1, 0, 0, 18),
		Parent = box,
	})
	local screen = Kit.text(
		{ Font = Kit.mono, TextSize = 36, TextColor3 = color.screen, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(20, 38), Size = UDim2.new(1, -40, 0, 54), Parent = box },
		{ Kit.stroke() }
	)
	local typed, busy = "", false
	local function draw()
		screen.Text = typed .. string.rep("_", data.digits - #typed)
	end
	draw()
	local function press(key: string)
		if busy or current ~= panel then
			return
		end
		Audio.play("button")
		if key == "C" then
			typed = ""
		elseif #typed < data.digits then
			typed ..= key
		end
		draw()
		if #typed == data.digits then
			busy = true
			local right = ask(data.id, typed)
			if current ~= panel then
				return
			end
			screen.Text = if right then "OPEN" else "ERROR"
			screen.TextColor3 = if right then color.screen else color.red
			task.wait(0.7)
			if current == panel then
				if right then
					Panels.close()
				else
					typed, busy = "", false
					screen.TextColor3 = color.screen
					draw()
				end
			end
		end
	end
	local grid = Kit.box({ Position = UDim2.fromOffset(20, 108), Size = UDim2.fromOffset(260, 280), Parent = box }, {
		Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(80, 62), CellPadding = UDim2.fromOffset(10, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local first: any
	for i, key in { "1", "2", "3", "4", "5", "6", "7", "8", "9", "C", "0" } do
		local button = Kit.button({ Name = key, Text = key, Font = Kit.mono, TextSize = 26, Boxed = true, Quiet = true, LayoutOrder = i, Parent = grid }, function()
			press(key)
		end)
		first = first or button
	end
	-- And the real keyboard.
	local typing = UserInputService.InputBegan:Connect(function(input)
		local digit = string.match(input.KeyCode.Name, "^(%a+)$")
		local names = { Zero = "0", One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6", Seven = "7", Eight = "8", Nine = "9" } :: { [string]: string }
		if digit then
			local key = names[(string.gsub(digit, "^Keypad", ""))]
			if key then
				press(key)
			elseif digit == "Backspace" then
				press("C")
			end
		end
	end)
	closing = function()
		typing:Disconnect()
	end
	leave(panel)
	Kit.focus(first)
end

-- The three traces -----------------------------------------------------------------------------------------

function kinds.pattern(data)
	local panel = begin("pattern", 0.4)
	local box = Kit.box({
		Name = "Terminal",
		BackgroundColor3 = Color3.fromRGB(10, 16, 14),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, -26),
		Size = UDim2.fromOffset(640, 330),
		Parent = panel,
	}, { Kit.stroke(Color3.fromRGB(50, 80, 68)) })
	Kit.text({
		Text = "MATCH EACH SLEEPER TO THEIR PATTERN",
		Font = Kit.mono,
		TextSize = 16,
		TextColor3 = color.screen,
		Position = UDim2.fromOffset(24, 16),
		Size = UDim2.new(1, -48, 0, 22),
		Parent = box,
	})
	local chosen: { [number]: string } = {}
	local words: any
	local first: any
	for i, name in data.rows do
		local y = 60 + (i - 1) * 62
		Kit.text({ Text = name, Font = Kit.mono, TextSize = 18, TextColor3 = color.screen, Position = UDim2.fromOffset(24, y), Size = UDim2.fromOffset(160, 50), Parent = box })
		local buttons: { any } = {}
		for k, choice in data.choices do
			local button
			button = Kit.button({
				Name = `{i}{choice}`,
				Text = choice,
				Font = Kit.mono,
				TextSize = 17,
				Boxed = true,
				Position = UDim2.fromOffset(190 + (k - 1) * 146, y),
				Size = UDim2.fromOffset(136, 50),
				Parent = box,
			}, function()
				chosen[i] = choice
				for _, other in buttons do
					other.BackgroundColor3 = if other == button then Color3.fromRGB(60, 92, 78) else color.panel
				end
			end)
			table.insert(buttons, button)
			first = first or button
		end
	end
	words = Kit.text({ Text = "", Font = Kit.mono, TextSize = 16, TextColor3 = color.dim, Position = UDim2.new(0, 24, 1, -66), Size = UDim2.fromOffset(330, 50), Parent = box })
	Kit.button({
		Name = "Send",
		Text = "SEND",
		Font = Kit.mono,
		TextSize = 20,
		Boxed = true,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -24, 1, -16),
		Size = UDim2.fromOffset(160, 50),
		Parent = box,
	}, function()
		if not (chosen[1] and chosen[2] and chosen[3]) then
			words.Text = "THREE ANSWERS, PLEASE."
			return
		end
		if ask(data.id, { chosen[1], chosen[2], chosen[3] }) then
			words.Text = "THANK YOU. SLEEP WELL."
			task.wait(0.8)
			if current == panel then
				Panels.close()
			end
		else
			words.Text = "THAT IS NOT WHAT THEY DREAMED."
			words.TextColor3 = color.red
		end
	end)
	leave(panel)
	Kit.focus(first)
end

-- The dial --------------------------------------------------------------------------------------------------

function kinds.dial(data)
	local noise: Sound, voice: Sound
	local panel = begin("dial", 0.4)
	noise = Audio.loop("static", "effects", 0.4)
	voice = Audio.loop("tuning", "voice", 0)
	local low, high = data.low, data.high
	local value = (low + high) / 2
	local box = Kit.box({
		Name = "Receiver",
		BackgroundColor3 = Color3.fromRGB(28, 25, 20),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, -26),
		Size = UDim2.fromOffset(680, 300),
		Parent = panel,
	}, { Kit.stroke(Color3.fromRGB(90, 76, 52)) })
	Kit.text({ Text = data.title, Font = Kit.mono, TextSize = 15, TextColor3 = color.dim, Position = UDim2.fromOffset(28, 14), Size = UDim2.fromOffset(300, 20), Parent = box })
	local number = Kit.text({
		Font = Kit.mono,
		TextSize = 34,
		TextColor3 = color.amber,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -28, 0, 8),
		Size = UDim2.fromOffset(220, 40),
		Parent = box,
	})
	local band = Kit.new("TextButton", {
		Name = "Band",
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		BackgroundColor3 = Color3.fromRGB(56, 44, 24),
		Position = UDim2.fromOffset(28, 60),
		Size = UDim2.new(1, -56, 0, 84),
		Parent = box,
	})
	for i = 0, 20 do
		local tall = i % 5 == 0
		Kit.box({
			BackgroundColor3 = color.amber,
			BackgroundTransparency = 0.3,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(i / 20, 0),
			Size = UDim2.fromOffset(2, if tall then 30 else 16),
			Parent = band,
		})
		if tall then
			Kit.text({
				Text = tostring(low + (high - low) * i / 20),
				Font = Kit.mono,
				TextSize = 14,
				TextColor3 = color.amber,
				TextXAlignment = Enum.TextXAlignment.Center,
				AnchorPoint = Vector2.new(if i == 0 then 0 elseif i == 20 then 1 else 0.5, 0),
				Position = UDim2.new(i / 20, 0, 0, 36),
				Size = UDim2.fromOffset(40, 18),
				Parent = band,
			})
		end
	end
	local needle = Kit.box({ BackgroundColor3 = color.red, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.new(0, 3, 1, 0), Parent = band })
	local meter = Kit.box({ BackgroundColor3 = Color3.fromRGB(16, 15, 13), Position = UDim2.fromOffset(28, 160), Size = UDim2.new(1, -56, 0, 14), Parent = box })
	local fill = Kit.box({ BackgroundColor3 = color.screen, Size = UDim2.fromScale(0, 1), Parent = meter })
	local words = Kit.text({
		Text = "Listen. Hold it where it's clearest.",
		TextSize = 18,
		TextColor3 = color.dim,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.new(0, 0, 0, 262),
		Size = UDim2.new(1, 0, 0, 24),
		Parent = box,
	})
	local clear, done = 0, false
	local function set(v: number)
		value = math.clamp(math.round(v * 10) / 10, low, high)
		number.Text = string.format("%.1f", value)
		needle.Position = UDim2.fromScale((value - low) / (high - low), 0)
	end
	set(value)
	local dragging = false
	local function drag(input: InputObject)
		set(low + (high - low) * (input.Position.X - band.AbsolutePosition.X) / math.max(1, band.AbsoluteSize.X))
	end
	band.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			drag(input)
		end
	end)
	local moved = UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			drag(input)
		end
	end)
	local ended = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	local first: any
	for i, item in { { "-1", -1 }, { "-0.1", -0.1 }, { "+0.1", 0.1 }, { "+1", 1 } } :: { { any } } do
		local button = Kit.button({
			Name = item[1],
			Text = item[1],
			Font = Kit.mono,
			TextSize = 19,
			Boxed = true,
			Quiet = true,
			Position = UDim2.new((i - 1) / 4, 28 - (i - 1) * 8, 0, 192),
			Size = UDim2.new(0.25, -32, 0, 56),
			Parent = box,
		}, function()
			set(value + item[2])
			Audio.play("click", nil, { volume = 0.5 })
		end)
		first = first or button
	end
	-- Only the server knows the station. It says how clear this is, and no more.
	task.spawn(function()
		while current == panel and not done do
			local answer = ask(data.id, value)
			if current ~= panel then
				return
			end
			if answer == true then
				done, clear = true, 1
				words.Text = "There."
				task.wait(0.9)
				if current == panel then
					Panels.close()
				end
				return
			end
			clear = if type(answer) == "number" then answer else 0
			task.wait(0.16)
		end
	end)
	local shown = 0
	local beat = RunService.Heartbeat:Connect(function(dt)
		shown += (clear - shown) * (1 - math.exp(-dt * 8))
		fill.Size = UDim2.fromScale(shown, 1)
		noise.Volume = 0.42 * (1 - shown) + 0.03
		voice.Volume = 0.55 * shown * shown
	end)
	closing = function()
		moved:Disconnect()
		ended:Disconnect()
		beat:Disconnect()
		noise:Destroy()
		voice:Destroy()
	end
	leave(panel)
	Kit.focus(first)
end

-- The cameras -------------------------------------------------------------------------------------------------

function kinds.cameras(data)
	local feeds: { any } = data.feeds
	local at = 1
	local seen: any = nil
	local figure: any = nil
	local lines: { any } = {}
	local function clear()
		if figure then
			figure:destroy()
			figure = nil
		end
	end
	local panel = begin("cameras", 1, function()
		clear()
		Feel.take("cams", nil)
	end)
	panel.BackgroundColor3 = Color3.fromRGB(150, 210, 180)
	panel.BackgroundTransparency = 0.93
	local name = Kit.over({ Font = Kit.mono, TextSize = 22, TextColor3 = color.screen, Position = UDim2.fromOffset(30, 24), Size = UDim2.new(0.6, 0, 0, 26), Parent = panel })
	local clock = Kit.over({
		Text = "REC  03:17:00",
		Font = Kit.mono,
		TextSize = 18,
		TextColor3 = color.screen,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -30, 0, 26),
		Size = UDim2.fromOffset(260, 22),
		Parent = panel,
	})
	-- Scan lines, and a band of noise that rolls through.
	for i = 0, 27 do
		Kit.box({ BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.86, Position = UDim2.fromScale(0, i / 28), Size = UDim2.new(1, 0, 0, 5), Parent = panel })
	end
	local band = Kit.box({ BackgroundColor3 = Color3.fromRGB(190, 240, 220), BackgroundTransparency = 0.9, Size = UDim2.new(1, 0, 0, 46), Parent = panel })
	local snow = Kit.box({ BackgroundColor3 = Color3.fromRGB(20, 26, 24), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = panel })
	for i = 1, 26 do
		lines[i] = Kit.box({ BackgroundColor3 = Color3.fromRGB(160, 190, 176), BackgroundTransparency = 1, ZIndex = 3, Parent = snow })
	end
	local open: any = nil
	local snowUntil = 0
	local function static(seconds: number)
		snowUntil = os.clock() + seconds
		Audio.play("static", nil, { volume = 0.4, length = seconds + 0.1 })
	end
	local function show(i: number)
		at = (i - 1) % #feeds + 1
		seen = feeds[at]
		name.Text = seen.name or `CAM {at}`
		clear()
		static(0.28)
		-- Now and then he's on the screen. He isn't in the room; go and look.
		if State.settings.intensity > 0 and math.random() < 0.13 then
			local eye: CFrame = seen.at
			local flat = Vector3.new(eye.LookVector.X, 0, eye.LookVector.Z)
			local room = Rooms.at(eye.Position + eye.LookVector * 3)
			if room and flat.Magnitude > 0.1 then
				local spot = eye.Position + flat.Unit * math.min(15, (room.to - room.from).Magnitude * 0.45)
				spot = Vector3.new(math.clamp(spot.X, room.from.X + 1.5, room.to.X - 1.5), room.from.Y, math.clamp(spot.Z, room.from.Z + 1.5, room.to.Z - 1.5))
				local body = Bodies.make("watcher")
				figure = body
				body:step(0, CFrame.lookAt(spot, Vector3.new(eye.X, spot.Y, eye.Z)), true)
				task.delay(1.5, function()
					if figure == body then
						static(0.35)
						task.wait(0.15)
						if figure == body then
							clear()
						end
					end
				end)
			end
		end
		if open then
			local can = data.open and data.open[at]
			open.Visible = can ~= nil
		end
	end
	Feel.take("cams", function(t: number)
		local cf: CFrame = if seen then seen.at else CFrame.identity
		return cf * CFrame.Angles(0, math.sin(t * 0.35) * 0.2, 0), 74
	end)
	local row = Kit.box(
		{ Name = "Buttons", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(620, 50), ZIndex = 5, Parent = panel },
		{ Kit.list(Enum.FillDirection.Horizontal, 14, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center) }
	)
	local function button(words: string, wide: number, press: () -> ()): any
		return Kit.button({ Name = words, Text = words, Font = Kit.mono, TextSize = 18, TextColor3 = color.screen, Boxed = true, Size = UDim2.fromOffset(wide, 50), Parent = row }, press)
	end
	local first = button("<", 64, function()
		show(at - 1)
	end)
	button(">", 64, function()
		show(at + 1)
	end)
	if data.open then
		open = button("OPEN THIS PASSAGE", 230, function()
			if ask("cams", data.open[at]) then
				Panels.close()
			end
		end)
	end
	button("LEAVE", 110, Panels.close)
	local started = os.clock()
	local beat = RunService.Heartbeat:Connect(function()
		local now = os.clock()
		local t = now - started
		band.Position = UDim2.new(0, 0, (t * 0.12) % 1.2 - 0.1, 0)
		clock.Text = `REC  03:17:{string.format("%02d", (t // 1) % 60)}`
		local on = now < snowUntil
		snow.BackgroundTransparency = if on then 0.1 else 1
		for i, line in lines do
			line.BackgroundTransparency = if on then math.random() * 0.6 + 0.3 else 1
			if on and State.settings.flashes then
				line.Position, line.Size = UDim2.fromScale(math.random() * 0.8 - 0.1, math.random()), UDim2.new(math.random() * 0.8, 0, 0, math.random(2, 9))
			elseif on then
				line.Position, line.Size = UDim2.fromScale(0, i / 26), UDim2.new(1, 0, 0, 3)
			end
		end
	end)
	local after = closing
	closing = function()
		beat:Disconnect()
		if after then
			(after :: any)()
		end
	end
	show(1)
	Kit.focus(first)
end

-- Deciding together ---------------------------------------------------------------------------------------------

local CHOICE = {
	escape = "leave, now, while the lift still works.",
	truth = "play it all six of Marrow's tapes.",
	wrong = "open the channel and let it answer.",
	secret = "say the name.",
	stay = "lie down in the forty-second bed.",
} :: { [string]: string }

function kinds.vote(data)
	local panel = begin("vote", 0.45)
	local box = Kit.box({ Name = "Vote", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(620, 210), Parent = panel })
	Kit.text({ Text = `{data.by} wants to`, TextSize = 22, TextColor3 = color.dim, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 28), Parent = box })
	Kit.text({
		Text = CHOICE[data.choice] or data.choice,
		TextSize = 30,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(0, 34),
		Size = UDim2.new(1, 0, 0, 76),
		Parent = box,
	})
	local bar = Kit.rule({ BackgroundColor3 = color.amber, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 122), Size = UDim2.new(1, 0, 0, 2), Parent = box })
	Kit.fade(bar, data.seconds, { Size = UDim2.new(0, 0, 0, 2) })
	local first: any
	for i, item in { { "Together", true }, { "No", false } } :: { { any } } do
		local button = Kit.button({
			Name = item[1],
			Text = item[1],
			TextSize = 24,
			Boxed = true,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(if i == 1 then 0.27 else 0.73, 0, 0, 142),
			Size = UDim2.fromOffset(250, 56),
			Parent = box,
		}, function()
			Panels.close()
			ask(data.id, item[2])
		end)
		first = first or button
	end
	task.delay(data.seconds, function()
		if current == panel then
			Panels.close()
		end
	end)
	Kit.focus(first)
end

-- Saying something ------------------------------------------------------------------------------------------------

function kinds.speak(data)
	local panel = begin("speak", 0.35)
	local letters = {}
	local found = State.profile and State.profile.evidence or {}
	for i, id in Lore.marks do
		letters[i] = if found[id] then Lore.byId[id].letter :: string else "_"
	end
	Kit.text({
		Text = "It is listening. Who do you say?",
		TextSize = 28,
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.2),
		Size = UDim2.new(0.8, 0, 0, 40),
		Parent = panel,
	})
	Kit.text({
		Text = table.concat(letters, "   "),
		Font = Kit.hand,
		TextSize = 44,
		TextColor3 = color.glow,
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.33),
		Size = UDim2.new(0.8, 0, 0, 60),
		Parent = panel,
	})
	Kit.text({
		Text = `Letters found between you: {data.known} of 6`,
		Font = Kit.mono,
		TextSize = 14,
		TextColor3 = color.dim,
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.new(0.8, 0, 0, 20),
		Parent = panel,
	})
	local typed = ""
	local line = Kit.text({
		Font = Kit.type,
		TextSize = 40,
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.new(0.8, 0, 0, 50),
		Parent = panel,
	})
	local function draw()
		line.Text = if typed == "" then ". . ." else typed
	end
	draw()
	local function press(key: string)
		if key == "<" then
			typed = string.sub(typed, 1, -2)
		elseif #typed < 12 then
			typed ..= key
		end
		Audio.play("button", nil, { volume = 0.6 })
		draw()
	end
	-- Its own letters, so it works the same with a keyboard, a thumb or a gamepad, and
	-- nobody types anything that other players could see.
	local grid = Kit.box({ Name = "Letters", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromOffset(690, 158), Parent = panel }, {
		Kit.new(
			"UIGridLayout",
			{ CellSize = UDim2.fromOffset(64, 46), CellPadding = UDim2.fromOffset(5, 8), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }
		),
	})
	local first: any
	for i = 0, 25 do
		local key = string.char(65 + i)
		local button = Kit.button({ Name = key, Text = key, TextSize = 22, Boxed = true, Quiet = true, LayoutOrder = i, Parent = grid }, function()
			press(key)
		end)
		first = first or button
	end
	Kit.button({ Name = "Back", Text = "<", Font = Kit.mono, TextSize = 22, Boxed = true, Quiet = true, LayoutOrder = 27, Parent = grid }, function()
		press("<")
	end)
	local function send()
		local said = typed
		if said ~= "" then
			Panels.close()
			ask(data.id, said)
		end
	end
	Kit.button({ Name = "Say", Text = "SAY", TextSize = 20, TextColor3 = color.amber, Boxed = true, LayoutOrder = 28, Parent = grid }, send)
	local typing = UserInputService.InputBegan:Connect(function(input)
		local key = input.KeyCode.Name
		if #key == 1 and string.match(key, "%u") then
			press(key)
		elseif key == "Backspace" then
			press("<")
		elseif key == "Return" then
			send()
		end
	end)
	closing = function()
		typing:Disconnect()
	end
	leave(panel, "Say nothing")
	Kit.focus(first)
end

function kinds.close()
	Panels.close()
end

-- The journal ----------------------------------------------------------------------------------------------------------

local WORD = { note = "NOTE", diary = "DIARY", tape = "TAPE", photo = "PHOTOGRAPH", paper = "PAPER", mark = "LETTER" } :: { [string]: string }

-- All the evidence, by where it came from. Used in the menu and with J.
function Panels.evidence(parent: any, back: () -> ())
	local found = State.profile and State.profile.evidence or {}
	local list = Kit.scroll({ Name = "Evidence", Size = UDim2.fromScale(1, 1), Parent = parent }, { Kit.list(Enum.FillDirection.Vertical, 4), Kit.pad(14, 4) })
	local n, order, first = 0, 0, nil :: any
	for _, item in Lore.list do
		n += if found[item.id] then 1 else 0
	end
	local function place(item: any): any
		order += 1
		item.LayoutOrder = order
		item.Parent = list
		return item
	end
	place(Kit.text({ Text = `{n} of {#Lore.list} found`, Font = Kit.mono, TextSize = 15, TextColor3 = color.dim, Size = UDim2.new(1, 0, 0, 24) }))
	local letters, tapes = {}, 0
	for i, id in Lore.marks do
		letters[i] = if found[id] then Lore.byId[id].letter :: string else "_"
	end
	for _, id in Lore.cores do
		tapes += if found[id] then 1 else 0
	end
	place(Kit.text({ Text = `Marrow's account   {tapes} of 6 tapes`, TextSize = 19, Size = UDim2.new(1, 0, 0, 26) }))
	place(Kit.text({ Text = `Painted letters   {table.concat(letters, " ")}`, TextSize = 19, TextColor3 = color.glow, Size = UDim2.new(1, 0, 0, 30) }))
	for _, chapter in Chapters.list do
		place(
			Kit.text({ Text = `{chapter.id}   {chapter.name}`, Font = Kit.mono, TextSize = 14, TextColor3 = color.amber, TextYAlignment = Enum.TextYAlignment.Bottom, Size = UDim2.new(1, 0, 0, 36) })
		)
		for _, item in Lore.list do
			if item.chapter == chapter.id then
				if found[item.id] then
					local row = place(
						Kit.button(
							{ Name = item.id, Text = item.title, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -10, 0, 40) },
							function()
								Panels.read(item.id, false, back)
							end,
							{
								Kit.text({
									Text = WORD[item.kind],
									Font = Kit.mono,
									TextSize = 12,
									TextColor3 = color.dim,
									TextXAlignment = Enum.TextXAlignment.Right,
									AnchorPoint = Vector2.new(1, 0),
									Position = UDim2.fromScale(1, 0),
									Size = UDim2.new(0, 110, 1, 0),
								}),
							}
						)
					)
					first = first or row
				else
					place(Kit.text({ Text = "- - -", TextSize = 18, TextColor3 = color.line, Size = UDim2.new(1, 0, 0, 30) }))
				end
			end
		end
	end
	return first
end

function Panels.journal()
	local panel = begin("journal", 0.2)
	local box = Kit.box(
		{ Name = "Journal", BackgroundColor3 = color.panel, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -30), Size = UDim2.new(0.7, 0, 0.8, 0), Parent = panel },
		{ Kit.stroke(), Kit.pad(26, 20), Kit.new("UISizeConstraint", { MaxSize = Vector2.new(820, 640) }) }
	)
	Kit.text({ Text = "JOURNAL", TextSize = 28, Size = UDim2.new(1, 0, 0, 34), Parent = box })
	local holder = Kit.box({ Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 1, -44), Parent = box })
	local first = Panels.evidence(holder, Panels.journal)
	local out = leave(panel)
	Kit.focus(first or out)
end

-- Settings ---------------------------------------------------------------------------------------------------------------

local ROWS: { any } = {
	{ "SOUND" },
	{ "Music", "music", "bar" },
	{ "Effects", "effects", "bar" },
	{ "Voices", "voices", "bar" },
	{ "Sudden sounds", "scares", "bar", about = "Screams and stings only. At zero, nothing will ever be loud without warning." },
	{ "WHAT YOU SEE" },
	{ "Scares", "intensity", { "Gentle", "Reduced", "Full" }, about = "Gentle never puts a face in yours. Reduced does, briefly and without shaking." },
	{ "Flashing lights", "flashes", { "Off", "On" }, about = "Off turns every flicker into a slow, soft pulse." },
	{ "Screen shake", "shake", { "Off", "On" } },
	{ "Head movement", "bob", { "Off", "On" } },
	{ "Brightness in the dark", "gamma", "bar" },
	{ "Graphics", "quality", { "Automatic", "Low", "Medium", "High" } },
	{ "Pranks from my crew", "pranks", { "Off", "On" }, about = "Whether friends may set screamers off on you. Off also silences their prop guns." },
	{ "READING AND CONTROLS" },
	{ "Subtitles", "subtitles", { "Off", "Normal", "Large" }, about = "Includes captions for sounds, and which way they came from." },
	{ "Mouse look speed", "look", "bar" },
}

function Panels.settings(parent: any): any
	local list = Kit.scroll({ Name = "Settings", Size = UDim2.fromScale(1, 1), Parent = parent }, { Kit.list(Enum.FillDirection.Vertical, 6), Kit.pad(14, 4) })
	local first: any
	for i, row in ROWS do
		if not row[2] then
			Kit.text({
				Text = row[1],
				Font = Kit.mono,
				TextSize = 14,
				TextColor3 = color.amber,
				TextYAlignment = Enum.TextYAlignment.Bottom,
				Size = UDim2.new(1, 0, 0, 34),
				LayoutOrder = i,
				Parent = list,
			})
			continue
		end
		local key: string = row[2]
		local holder = Kit.box({ Name = key, Size = UDim2.new(1, -8, 0, if row.about then 72 else 48), LayoutOrder = i, Parent = list })
		Kit.text({ Text = row[1], TextSize = 20, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(0.5, 0, 0, 46), Parent = holder })
		if row.about then
			Kit.text({
				Text = row.about,
				TextSize = 14,
				TextColor3 = color.dim,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Position = UDim2.fromOffset(0, 46),
				Size = UDim2.new(1, 0, 0, 20),
				Parent = holder,
			})
		end
		local bar = row[3] == "bar"
		local function text(): string
			local value: any = State.settings[key]
			if bar then
				return `{math.round(value * 100)}%`
			elseif type(value) == "boolean" then
				return if value then "On" else "Off"
			end
			return row[3][value + 1]
		end
		local label = Kit.text({
			Name = "Value",
			Text = text(),
			Font = Kit.mono,
			TextSize = 17,
			TextXAlignment = Enum.TextXAlignment.Center,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -52, 0, 0),
			Size = UDim2.fromOffset(140, 46),
			Parent = holder,
		})
		local track: any = nil
		if bar then
			track = Kit.box(
				{ BackgroundColor3 = color.line, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(1, -122, 0, 42), Size = UDim2.fromOffset(110, 2), Parent = holder },
				{ Kit.box({ Name = "Fill", BackgroundColor3 = color.amber, Size = UDim2.fromScale(State.settings[key], 1) }) }
			)
		end
		local function change(by: number)
			local value: any = State.settings[key]
			if bar then
				value = math.clamp(math.round((value + by * 0.1) * 10) / 10, if key == "look" then 0.1 else 0, 1)
			elseif type(value) == "boolean" then
				value = not value
			else
				value = (value + by) % #row[3]
			end
			State.setting(key, value)
			label.Text = text()
			if track then
				track.Fill.Size = UDim2.fromScale(value, 1)
			end
			if key == "scares" then
				Audio.play("sting_soft", nil, { length = 1 })
			elseif key == "voices" then
				Audio.play("whisper", nil, { length = 1.4 })
			end
		end
		for k, by in { -1, 1 } do
			local button = Kit.button({
				Name = if by < 0 then "Less" else "More",
				Text = if by < 0 then "<" else ">",
				Font = Kit.mono,
				TextSize = 20,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, if k == 1 then -192 else 0, 0, 1),
				Size = UDim2.fromOffset(48, 44),
				Parent = holder,
			}, function()
				change(by)
			end)
			first = first or button
		end
	end
	return first
end

-- Paused, sort of. Nothing down there stops for you.
function Panels.pause()
	local panel = begin("pause", 0.25)
	local box = Kit.box(
		{ Name = "Pause", BackgroundColor3 = color.panel, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -30), Size = UDim2.new(0.78, 0, 0.82, 0), Parent = panel },
		{ Kit.stroke(), Kit.pad(26, 20), Kit.new("UISizeConstraint", { MaxSize = Vector2.new(940, 640) }) }
	)
	local side = Kit.box({ Size = UDim2.new(0, 210, 1, 0), Parent = box }, { Kit.list(Enum.FillDirection.Vertical, 6) })
	Kit.text({ Text = "It hasn't stopped.", TextSize = 21, TextColor3 = color.dim, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 0, Parent = side })
	local function item(words: string, order: number, tint: Color3?, press: () -> ()): any
		return Kit.button(
			{ Name = words, Text = words, TextSize = 22, TextColor3 = tint, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 46), LayoutOrder = order, Parent = side },
			press
		)
	end
	local first = item("Go on", 1, nil, Panels.close)
	item("Journal", 2, nil, Panels.journal)
	item("Remind me", 3, nil, function()
		Panels.close()
		Hud.remind()
	end)
	local sure = false
	local quit
	quit = item("Leave the station", 4, color.red, function()
		if not sure then
			sure = true
			quit.Text = "Leave them here?"
			return
		end
		Panels.close()
		Hud.black(1, 0.4)
		Net.request("LeaveRun"):InvokeServer()
	end)
	local holder = Kit.box({ Position = UDim2.fromOffset(236, 0), Size = UDim2.new(1, -236, 1, 0), Parent = box })
	Panels.settings(holder)
	leave(panel)
	Kit.focus(first)
end

function Panels.showing(): string?
	return State.panel
end

function Panels.start()
	root = (Kit.screen("Panels", 8))
	-- The shade has to cover the edges the inset leaves; panels are children of this one.
	Net.event("Open").OnClientEvent:Connect(function(kind, data)
		local fn: any = kinds[kind]
		if fn ~= nil then
			local _ = (fn :: any)(data)
		end
	end)
	Net.event("Evidence").OnClientEvent:Connect(function(id, fresh)
		if fresh then
			Audio.play("found")
		end
		Panels.read(id, fresh)
	end)
	Net.event("Hidden").OnClientEvent:Connect(function(at)
		Panels.hide(at)
	end)
	Net.event("Taken").OnClientEvent:Connect(function(kind)
		if kind then
			Panels.close()
		end
	end)
	Hud.menuPressed = function()
		if State.run then
			Panels.pause()
		else
			State.set("menu", true)
		end
	end
	Hud.journalPressed = Panels.journal
	UserInputService.InputBegan:Connect(function(input, used)
		local key = input.KeyCode
		if State.panel then
			local back = key == Enum.KeyCode.ButtonB or key == Enum.KeyCode.Backspace and State.panel ~= "keypad" and State.panel ~= "speak"
			local same = (key == Enum.KeyCode.E and State.panel == "desk")
				or (key == Enum.KeyCode.J and State.panel == "journal")
				or (key == Enum.KeyCode.M and State.panel == "pause")
				or (key == Enum.KeyCode.E and State.panel == "read")
			-- The press that opened it doesn't also close it.
			if (back or same) and os.clock() - openAt > 0.25 then
				Panels.close()
			end
			return
		end
		if used or State.menu or State.held then
			return
		end
		if State.hidden then
			if key == Enum.KeyCode.E or key == Enum.KeyCode.ButtonX or key == Enum.KeyCode.ButtonB then
				Net.event("Unhide"):FireServer()
			end
		elseif key == Enum.KeyCode.H or key == Enum.KeyCode.DPadRight then
			(Hud.pranksPressed :: any)()
		elseif key == Enum.KeyCode.J or key == Enum.KeyCode.DPadDown then
			Panels.journal()
		elseif key == Enum.KeyCode.M or key == Enum.KeyCode.P or key == Enum.KeyCode.DPadUp then
			(Hud.menuPressed :: any)()
		elseif key == Enum.KeyCode.Tab or key == Enum.KeyCode.DPadLeft then
			Hud.remind()
		end
	end)
end

-- Inside a locker ------------------------------------------------------------------------------------------------------------

local slats: any = nil
function Panels.hide(at: CFrame?)
	State.set("hidden", at)
	if slats then
		slats:Destroy()
		slats = nil
	end
	if not at then
		Feel.take("hide", nil)
		return
	end
	local yaw, pitch = 0, 0
	local base = at :: CFrame
	Feel.take("hide", function(t: number, dt: number)
		-- You can turn your head, a little.
		local delta = UserInputService:GetMouseDelta()
		yaw = math.clamp(yaw - delta.X * 0.004, -0.5, 0.5)
		pitch = math.clamp(pitch - delta.Y * 0.004, -0.25, 0.25)
		local _ = dt
		return base * CFrame.new(0, 2.1, -1.35) * CFrame.Angles(pitch + math.sin(t * 1.7) * 0.004, yaw, 0), 66
	end)
	slats = Kit.box({ Name = "Slats", Size = UDim2.fromScale(1, 1), ZIndex = 0, Parent = root })
	for i = 0, 5 do
		Kit.box({ BackgroundColor3 = Color3.fromRGB(5, 7, 7), Position = UDim2.new(-0.1, 0, i / 5 * 0.86 - 0.04, 0), Size = UDim2.new(1.2, 0, 0.105, 0), Parent = slats })
	end
	Kit.button({
		Name = "Out",
		Text = if Kit.touch() then "Get out" else `{Kit.key("E", "X")}   Get out`,
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Center,
		Boxed = true,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -20),
		Size = UDim2.fromOffset(170, 50),
		ZIndex = 2,
		Parent = slats,
	}, function()
		Net.event("Unhide"):FireServer()
	end)
end

Panels.kinds = kinds

return Panels
