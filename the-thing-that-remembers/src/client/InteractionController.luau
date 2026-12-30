--!nonstrict
-- Keys and buttons, prompts in the world, and the small panels: keypad, wiring, order, tuner,
-- catalogue, comparing, a voice behind a wall, and the wall of monitors.
local ContextActionService = game:GetService("ContextActionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Puzzle = require(Shared.Story.Puzzle)
local Audio = require(script.Parent.AudioController)
local Camera = require(script.Parent.CameraController)
local Effects = require(script.Parent.HorrorEffects)
local U = require(script.Parent.State)
local K = require(script.Parent.Ui.Kit)
local HUD = require(script.Parent.Ui.GameplayHUD)
local I: any = {}

-- prompts: Roblox tells which one is near; the look decides between several
local near = {}
ProximityPromptService.PromptShown:Connect(function(p)
	near[p] = true
	HUD.setPrompt(p)
end)
ProximityPromptService.PromptHidden:Connect(function(p)
	near[p] = nil
	if HUD.prompt == p then
		HUD.setPrompt(next(near))
	end
end)
local held
ProximityPromptService.PromptButtonHoldBegan:Connect(function(p)
	held = { p, os.clock() }
end)
ProximityPromptService.PromptButtonHoldEnded:Connect(function()
	held = nil
	HUD.setHold(0)
end)
ProximityPromptService.PromptTriggered:Connect(function()
	Audio.play("tick", nil, 0.4)
end)
U.on("modal", function(name)
	ProximityPromptService.Enabled = name == nil and U.mode == "play" and U.me:GetAttribute("Hidden") == nil
end)
U.me:GetAttributeChangedSignal("Hidden"):Connect(function()
	ProximityPromptService.Enabled = U.free() and U.me:GetAttribute("Hidden") == nil
end)

-- keys -----------------------------------------------------------------------------------------------
local KEY = {}
function KEY.torch()
	if HUD.items().torch then
		Camera.torch = not Camera.torch
		Audio.play("torch", nil, 0.8)
	end
end
function KEY.crouch()
	Camera.crouch = not Camera.crouch
end
function KEY.battery()
	if U.ask("battery") then
		Audio.play("pick", nil, 0.8)
		HUD.toast("New battery")
	end
end
function KEY.hint()
	HUD.hint()
end
function KEY.out()
	if U.me:GetAttribute("Hidden") then
		U.ask("unhide")
	end
end
I.KEY = KEY
local MAP = {
	[Enum.KeyCode.F] = "torch", [Enum.KeyCode.ButtonY] = "torch", [Enum.KeyCode.C] = "crouch", [Enum.KeyCode.LeftControl] = "crouch", [Enum.KeyCode.ButtonB] = "crouch",
	[Enum.KeyCode.R] = "battery", [Enum.KeyCode.DPadUp] = "battery", [Enum.KeyCode.H] = "hint", [Enum.KeyCode.DPadLeft] = "hint",
	[Enum.KeyCode.Tab] = "bag", [Enum.KeyCode.DPadDown] = "bag", [Enum.KeyCode.P] = "pause", [Enum.KeyCode.M] = "pause", [Enum.KeyCode.ButtonSelect] = "pause", [Enum.KeyCode.E] = "out", [Enum.KeyCode.ButtonX] = "out",
}
local function key(name)
	if name == "bag" or name == "pause" then
		if U.modal == "document" or U.modal == nil and U.mode == "play" then
			K.close()
			U.fire("window", name)
		elseif U.modal then
			K.close()
		end
	elseif U.free() and KEY[name] then
		KEY[name]()
	end
end
U.on("key", key)
local function device(i)
	local t = i.UserInputType
	local d = if t == Enum.UserInputType.Touch then "touch" elseif string.find(tostring(t), "Gamepad") then "pad" elseif t == Enum.UserInputType.Keyboard or t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.MouseButton1 then "keys" else nil
	if d and d ~= U.input then
		U.input = d
		U.fire("device", d)
	end
end
UserInputService.InputBegan:Connect(function(i, processed)
	device(i)
	if i.KeyCode == Enum.KeyCode.ButtonB and U.modal then
		K.close()
		return
	end
	if i.KeyCode == Enum.KeyCode.LeftShift then
		Camera.run = true
	elseif i.KeyCode == Enum.KeyCode.ButtonL3 then
		Camera.run = not Camera.run
	end
	if U.mode == "cut" and (i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA) then
		U.fire("skip")
	end
	local m = MAP[i.KeyCode]
	if m and (not processed or m == "pause" or m == "bag") and not UserInputService:GetFocusedTextBox() then
		if (m == "bag" or m == "pause") and U.modal and U.modal ~= "bag" and U.modal ~= "pause" and U.modal ~= "document" then
			K.close()
		else
			key(m)
		end
	end
end)
UserInputService.InputEnded:Connect(function(i)
	if i.KeyCode == Enum.KeyCode.LeftShift then
		Camera.run = false
	end
end)
if K.touch then
	U.input = "touch"
	HUD.useButton.Activated:Connect(KEY.out)
end
_ = ContextActionService

-- panels ----------------------------------------------------------------------------------------------
local gui = K.screen("Panels", 45)
local sheet = K.sheet(gui, "panel", "", 560, 560, function()
	I.live = nil
end)
local area = K.new("Frame", { Name = "Area", Position = UDim2.fromOffset(26, 70), Size = UDim2.new(1, -52, 1, -92), BackgroundTransparency = 1, Parent = sheet })
local note = K.label(sheet, "", 16, K.DIM, { Position = UDim2.new(0, 26, 1, -44), Size = UDim2.new(1, -52, 0, 24), TextXAlignment = Enum.TextXAlignment.Center })
local function begin(title, w, h, text)
	K.clear(area)
	sheet.Title.Text, note.Text = title, text or ""
	sheet.Size = UDim2.fromOffset(w, h)
end
local function solved(id)
	note.Text, note.TextColor3 = "It works.", K.GREEN
	Audio.play("solved")
	task.delay(0.9, function()
		if I.live == id then
			K.close()
		end
	end)
end
U.on("solved", function(id) -- somebody else has solved it
	if I.live == id then
		solved(id)
	end
end)

U.on("keypad", function(id, text)
	begin("CODE", 340, 470, text)
	note.TextColor3 = K.DIM
	I.live = id
	local typed = ""
	local show = K.label(area, "_ _ _ _", 34, K.GREEN, { Font = K.MONO, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 44) })
	local busy = false
	local function press(d)
		if busy then
			return
		end
		Audio.play("tick", nil, 0.8)
		typed = if d == "C" then "" else typed .. d
		local s = {}
		for i = 1, 4 do
			s[i] = if i <= #typed then string.sub(typed, i, i) else "_"
		end
		show.Text = table.concat(s, " ")
		if #typed == 4 then
			busy = true
			if U.ask("code", id, typed) then
				solved(id)
			else
				note.Text, note.TextColor3 = "No.", K.RED
				Audio.play("wrong", nil, 0.6)
				task.wait(0.6)
				typed, show.Text = "", "_ _ _ _"
			end
			busy = false
		end
	end
	I.press = press
	local grid = K.new("Frame", { Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 0, 260), BackgroundTransparency = 1, Parent = area })
	for i, d in { "1", "2", "3", "4", "5", "6", "7", "8", "9", "C", "0" } do
		K.button(grid, d, 22, "box", function()
			press(d)
		end, { Font = K.MONO, Position = UDim2.fromOffset(24 + ((i - 1) % 3) * 82, ((i - 1) // 3) * 64), Size = UDim2.fromOffset(74, 56) })
	end
	K.open("panel")
end)

local SHOW = {}
function SHOW.route(v)
	begin(v.title, 520, 610, "Turn the pieces until the current runs from left to right.")
	local n = v.board.n
	local size = math.floor(380 / n)
	local x0 = (468 - size * n) / 2
	local tiles = {}
	local function paint(b)
		local lit, ok = Puzzle.lit(b)
		for i, t in tiles do
			for side, f in t.arms do
				f.Visible = bit32.btest(b.tiles[i], side)
				f.BackgroundColor3 = if lit[i] then K.rgb(0xe0b04a) else K.rgb(0x55584f)
			end
			t.mid.BackgroundColor3 = if lit[i] then K.rgb(0xe0b04a) else K.rgb(0x55584f)
		end
		return ok
	end
	for i = 1, n * n do
		local x, y = (i - 1) % n, (i - 1) // n
		local t = { arms = {} }
		local b = K.button(area, "", 10, "box", function()
			if I.busy then
				return
			end
			I.busy = true
			Audio.play("tick", nil, 0.7)
			local ok, _, now = U.ask("puzzle", v.id, i)
			I.busy = false
			if now and I.live == v.id then
				v = now
				paint(v.board)
			end
			if ok == true then
				solved(v.id)
			end
		end, { Position = UDim2.fromOffset(x0 + x * size, 10 + y * size), Size = UDim2.fromOffset(size - 4, size - 4) })
		local w = math.floor(size * 0.16)
		local m = (size - 4) / 2
		for side, q in { [1] = { m - w / 2, 0, w, m }, [2] = { m, m - w / 2, m, w }, [4] = { m - w / 2, m, w, m }, [8] = { 0, m - w / 2, m, w } } do
			t.arms[side] = K.frame(b, q[1], q[2], q[3], q[4], K.DIM)
		end
		t.mid = K.frame(b, m - w * 0.8, m - w * 0.8, w * 1.6, w * 1.6, K.DIM)
		tiles[i] = t
	end
	for _, q in { { v.board.from, x0 - 24, "IN" }, { v.board.to, x0 + n * size, "OUT" } } do
		K.frame(area, q[2], 10 + (q[1] - 0.5) * size - 6, 20, 8, K.rgb(0xe0b04a))
		K.label(area, q[3], 12, K.DIM, { Position = UDim2.fromOffset(q[2] - 6, 10 + (q[1] - 0.5) * size + 6), Size = UDim2.fromOffset(40, 16), Font = K.MONO })
	end
	paint(v.board)
end
function SHOW.order(v)
	begin(v.title, 520, 150 + #v.cards * 62 + 70, "")
	local cards, pick = table.clone(v.cards), nil
	K.label(area, v.ends[1], 13, K.DIM, { Font = K.MONO })
	local rows = {}
	local function paint()
		for i, b in rows do
			b.Text = i .. ".   " .. cards[i]
			b.BackgroundColor3 = if pick == i then K.rgb(0x5a1d16) else K.rgb(0x171816)
		end
	end
	for i in cards do
		rows[i] = K.button(area, "", 18, "box", function()
			if not pick then
				pick = i
			else
				cards[pick], cards[i] = cards[i], cards[pick]
				pick = nil
				Audio.play("page", nil, 0.7)
			end
			paint()
		end, { Position = UDim2.fromOffset(0, 24 + (i - 1) * 56), Size = UDim2.new(1, 0, 0, 48) })
	end
	K.label(area, v.ends[2], 13, K.DIM, { Position = UDim2.fromOffset(0, 26 + #cards * 56), Font = K.MONO })
	K.button(area, "THIS IS HOW IT WAS", 16, "red", function()
		local ok, text = U.ask("puzzle", v.id, cards)
		if ok == true then
			solved(v.id)
		else
			note.Text, note.TextColor3 = text or "No.", K.RED
			Audio.play("wrong", nil, 0.5)
		end
	end, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 36 + #cards * 56), Size = UDim2.fromOffset(260, 40) })
	note.Text, note.TextColor3 = "Choose two to change their places.", K.DIM
	paint()
end
function SHOW.tune(v)
	begin(v.title, 560, 330, "Static.")
	local f = 88 + math.random() * 3
	local show = K.label(area, "", 48, K.GREEN, { Font = K.MONO, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 60) })
	local line = K.frame(area, 10, 84, 488, 2, K.LINE)
	local pin = K.frame(area, 0, 72, 3, 26, K.RED)
	local function set(q)
		f = math.clamp(q, 88, 99)
		show.Text = string.format("%.1f", f)
		pin.Position = UDim2.fromOffset(10 + (f - 88) / 11 * 488, 72)
		Audio.play("static", nil, 0.5)
		local ok = U.ask("puzzle", v.id, f)
		if ok == true then
			solved(v.id)
		else
			local d = math.abs(f - 94)
			note.Text = if d < 0.8 then "Breathing. Very close." elseif d < 2 then "Somebody is counting." else "Static."
		end
	end
	for i, d in { -1, -0.1, 0.1, 1 } do
		K.button(area, string.format("%+.1f", d), 18, "box", function()
			set(f + d)
		end, { Font = K.MONO, Position = UDim2.fromOffset(10 + (i - 1) * 124, 118), Size = UDim2.fromOffset(114, 48) })
	end
	show.Text = string.format("%.1f", f)
	pin.Position = UDim2.fromOffset(10 + (f - 88) / 11 * 488, 72)
	I.tune = set
	_ = line
end
function SHOW.catalog(v)
	begin(v.title, 560, 600, "Whom are you looking for?")
	local s = K.scroll(area, { Size = UDim2.new(1, 0, 1, -40) })
	K.list(s, 6)
	for i, n in v.names do
		local b
		b = K.button(s, "", 16, "box", function()
			local _, text, now = U.ask("puzzle", v.id, n)
			v = now or v
			b.Text = n .. "     " .. (if v.found and v.found[n] then "SHELF " .. v.found[n] else "LENT OUT")
			note.Text = text or ""
			Audio.play("tick", nil, 0.7)
		end, { LayoutOrder = i, Size = UDim2.new(1, -14, 0, 38), Font = K.MONO })
		b.Text = n .. (if v.found and v.found[n] then "     SHELF " .. v.found[n] else "")
	end
end
U.on("puzzle", function(v)
	if not SHOW[v.type] then
		return
	end
	note.TextColor3 = K.DIM
	SHOW[v.type](v)
	I.live = v.id
	K.open("panel")
end)
U.on("suspect", function(id, what, text)
	begin(string.upper(what), 520, 300, "")
	I.live = id
	K.label(area, text, 19, K.BONE, { Size = UDim2.new(1, 0, 0, 90) })
	K.button(area, "THIS IS WRONG", 16, "red", function()
		if U.ask("mark", id) == true then
			solved(id)
		else
			K.close()
			HUD.toast("No. This one was right.")
		end
	end, { Position = UDim2.fromOffset(0, 110), Size = UDim2.fromOffset(220, 46) })
	K.button(area, "IT FITS", 16, "box", K.close, { Position = UDim2.fromOffset(236, 110), Size = UDim2.fromOffset(220, 46) })
	K.open("panel")
end)
U.on("voice", function(id, at)
	local r = U.root()
	at = at + Vector3.new(0, 5, 0)
	local lines = { { "HALE", "Please. I know you're there." }, { "HALE", "Open the door." }, { "SELF", "I know you're there." } }
	Audio.prepare(lines)
	for i, l in lines do
		Audio.play("knock", at, 0.8)
		U.fire("caption", l[1], l[2])
		Audio.speak(l[1], l[2], at)
		task.wait(3.8)
		_ = i
	end
	if U.modal or U.mode ~= "play" or not r then
		return
	end
	begin("BEHIND THE WALL", 520, 270, "")
	I.live = id
	K.label(area, "The last sentence was in your own voice.", 19, K.BONE)
	K.button(area, "OPEN", 16, "red", function()
		K.close()
		U.ask("voice", id, true)
	end, { Position = UDim2.fromOffset(0, 80), Size = UDim2.fromOffset(220, 46) })
	K.button(area, "SAY NOTHING", 16, "box", function()
		K.close()
		U.ask("voice", id, false)
	end, { Position = UDim2.fromOffset(236, 80), Size = UDim2.fromOffset(220, 46) })
	K.open("panel")
end)

-- the wall of monitors ------------------------------------------------------------------------------
local wall = K.new("Frame", { Name = "cams", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui })
local wroot = K.root(wall)
local label = K.label(wroot, "", 22, K.BONE, { Font = K.MONO, Position = UDim2.fromOffset(40, 34), Size = UDim2.fromOffset(600, 60), TextStrokeTransparency = 0.5 })
local message = K.label(wroot, "", 34, K.BONE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(900, 50), TextXAlignment = Enum.TextXAlignment.Center, Font = K.MONO })
local row = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30), Size = UDim2.fromOffset(960, 46), BackgroundTransparency = 1, Parent = wroot })
K.list(row, 8, true, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
local feed
K.window("cams", wall, function()
	feed = nil
	Effects.vhs = false
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
end)
local figures = {}
local function watch(f)
	feed = f
	local at, high, size = f[3], f[4], f[5]
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local corner = at + Vector3.new(-size.X / 2 + 1.4, math.min(high, 14) - 1.2, -size.Z / 2 + 1.4)
	cam.CFrame = CFrame.lookAt(corner, at + Vector3.new(size.X * 0.18, 2, size.Z * 0.2))
	cam.FieldOfView = 84
	label.Text = f[1] .. "\n" .. string.upper(f[2])
	Audio.play("static", nil, 0.4)
	I.watched = (I.watched or 0) + 1
	-- looked at too long, they stop showing what is and begin to show what it remembers
	message.Text = ""
	for _, q in figures do
		q:destroy()
	end
	figures = {}
	if I.watched > 7 and I.watched % 4 == 0 then
		Effects.glitch(0.5)
		local Figure = require(Shared.World.Figure)
		local p = at + Vector3.new(0, 0, size.Z * 0.12)
		local you = I.watched % 8 == 0
		local q = if you then Figure.you(workspace) else Figure.new("remnant", workspace, 2)
		q:pose(CFrame.lookAt(p, Vector3.new(corner.X, p.Y, corner.Z)), "stand")
		table.insert(figures, q)
		label.Text = f[1] .. "\n" .. (if you then "TOMORROW" else "17 OCT 1994")
		task.delay(1.6, function()
			if table.find(figures, q) then
				table.clear(figures)
				q:destroy()
				Effects.glitch(0.3)
			end
		end)
	elseif I.watched == 20 then
		message.Text = "THERE IS NO CAMERA HERE."
	end
end
I.watch = watch
U.on("cams", function(feeds)
	K.clear(row)
	for i, f in feeds do
		K.button(row, f[1], 14, "box", function()
			watch(f)
		end, { LayoutOrder = i, Size = UDim2.fromOffset(118, 42), Font = K.MONO })
	end
	K.button(row, "LEAVE", 14, "red", K.close, { LayoutOrder = 9, Size = UDim2.fromOffset(90, 42) })
	Effects.vhs = true
	K.open("cams")
	watch(feeds[1])
end)
function I.update()
	if held and held[1].HoldDuration > 0 then
		HUD.setHold(math.clamp((os.clock() - held[2]) / held[1].HoldDuration, 0, 1))
	end
	if feed and U.mode ~= "play" then
		K.close()
	end
	-- the server takes the prompt away together with its thing
	if HUD.prompt and (not HUD.prompt.Parent or not HUD.prompt.Enabled) then
		near[HUD.prompt] = nil
		HUD.setPrompt(next(near))
	elseif HUD.prompt and next(near, (next(near))) then -- several: the one closest to the middle of the view
		local cam, best, who = workspace.CurrentCamera, -2, nil
		for p in near do
			local h = p.Parent
			if h and p.Enabled then
				local d = (h.Position - cam.CFrame.Position).Unit:Dot(cam.CFrame.LookVector)
				if d > best then
					best, who = d, p
				end
			end
		end
		if who and who ~= HUD.prompt then
			HUD.setPrompt(who)
		end
	end
end
return I
