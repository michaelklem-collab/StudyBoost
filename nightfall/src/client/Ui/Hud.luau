--!strict
-- What's on screen while you play. As little as possible: it comes, says its piece, goes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Goals = require(Shared.Config.Goals)
local State = require(Client.State)
local Audio = require(Client.Audio)
local Feel = require(Client.Feel)
local Kit = require(script.Parent.Kit)

local Hud = {}

local color = Kit.color
local root: any
local cover: any
local black: any
local whisper: any
local vignette: { any } = {}
local objective: any
local objectiveText: any
local hintText: any
local itemsText: any
local subtitles: any
local top: any
local toasts: any
local stamina: any
local crew: any
local touch: any
local dot: any

-- Full-screen things ------------------------------------------------------------------------

-- 1 is black, 0 is clear.
function Hud.black(amount: number, seconds: number)
	if seconds <= 0 then
		Kit.fade(black, 0.001, { BackgroundTransparency = 1 - amount })
		black.BackgroundTransparency = 1 - amount
	else
		Kit.fade(black, seconds, { BackgroundTransparency = 1 - amount })
	end
end

function Hud.whisper(text: string?)
	if text then
		whisper.Text = text
		whisper.TextTransparency = 1
		Kit.fade(whisper, 0.9, { TextTransparency = 0.1 })
	else
		Kit.fade(whisper, 0.4, { TextTransparency = 1 })
	end
end

-- The objective ---------------------------------------------------------------------------------

local shownAt = 0
local want = { text = "", hint = "", items = {} :: { string } }

local function drawObjective(fresh: boolean)
	local blind = State.run and State.run.challenges and State.run.challenges.alone
	objective.Visible = want.text ~= "" and not blind and not State.menu
	objectiveText.Text = want.text
	hintText.Text = want.hint
	hintText.Visible = want.hint ~= ""
	itemsText.Text = if #want.items > 0 then "Carrying: " .. table.concat(want.items, ", ") else ""
	itemsText.Visible = #want.items > 0
	if fresh then
		shownAt = os.clock()
		objectiveText.MaxVisibleGraphemes = 0
		hintText.TextTransparency, itemsText.TextTransparency = 1, 0.15
		objectiveText.TextTransparency = 0
		local now = want.text
		task.spawn(function()
			for i = 1, #now do
				if want.text ~= now then
					return
				end
				objectiveText.MaxVisibleGraphemes = i
				task.wait(0.022)
			end
			objectiveText.MaxVisibleGraphemes = -1
			Kit.fade(hintText, 0.6, { TextTransparency = 0.1 })
		end)
	end
end

-- Bring it back when somebody asks.
function Hud.remind()
	if want.text ~= "" then
		shownAt = os.clock()
		Kit.fade(objectiveText, 0.3, { TextTransparency = 0 })
		Kit.fade(hintText, 0.3, { TextTransparency = 0.1 })
		Kit.fade(itemsText, 0.3, { TextTransparency = 0.15 })
	end
end

-- Subtitles -----------------------------------------------------------------------------------------

local TINT: { [string]: Color3 } = {
	RADIO = color.screen,
	BROADCAST = color.screen,
	["VAN RADIO"] = color.screen,
	IT = color.red,
	HALE = color.amber,
	MARROW = color.amber,
}

local lines: { { label: any, ends: number } } = {}

local function line(text: string, seconds: number, tint: Color3, size: number, order: number)
	local label = Kit.over({
		Text = text,
		TextColor3 = tint,
		TextSize = size,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, 0, 0, 0),
		LayoutOrder = order,
		Parent = subtitles,
	})
	table.insert(lines, { label = label, ends = os.clock() + seconds })
	while #lines > 4 do
		(table.remove(lines, 1) :: any).label:Destroy()
	end
end

local spoken = 0
function Hud.say(who: string, text: string, seconds: number)
	local setting = State.settings.subtitles
	if setting == 0 and who ~= "" then
		return -- things you notice yourself are always shown; voices only if you want them
	end
	spoken += 1
	local size = if setting == 2 then 24 else 19
	if who == "" then
		line(text, seconds, color.dim, size - 1, spoken)
	else
		line(`{string.upper(who)}   {text}`, seconds, TINT[who] or color.bone, size, spoken)
	end
end

-- For anyone who can't hear it: what it was, and which way.
local CAPTIONS: { [string]: string } = {
	knock = "knocking",
	phone = "a phone, ringing",
	giggle = "a child laughing",
	far_scream = "a scream, far away",
	drag = "something being dragged",
	whisper = "whispering",
	whisper_long = "whispering",
	crawler_breath = "wet breathing",
	crawl = "movement in the ducts",
	vent_bang = "a bang in the ducts",
	door_slam = "a door slams",
	bang_near = "a bang, close",
	siren = "a siren",
	chime = "a chime",
	bones = "clicking",
	mimic_hiss = "tape hiss",
	sob = "someone crying",
	tuning = "a radio tuning",
}
local captionAt: { [string]: number } = {}

local function caption(name: string, at: Vector3?)
	local text = CAPTIONS[name]
	local now = os.clock()
	if not text or State.settings.subtitles == 0 or now - (captionAt[name] or -100) < 6 then
		return
	end
	captionAt[name] = now
	local way = ""
	if at then
		local p = Workspace.CurrentCamera.CFrame:PointToObjectSpace(at)
		if p.Magnitude > 3 then
			way = if math.abs(p.X) > math.abs(p.Z) then (if p.X > 0 then ", right" else ", left") elseif p.Z > 0 then ", behind you" else ", ahead"
		end
	end
	spoken += 1
	line(`[ {text}{way} ]`, 2.6, color.dim, if State.settings.subtitles == 2 then 19 else 15, spoken)
end

-- The top of the screen: clocks and countdowns ----------------------------------------------------------

local timerEnds, timerWords = 0, ""
local clockText, clockHot = nil :: string?, false
local shiftText: string? = nil

function Hud.timer(data: any)
	timerEnds = if data then os.clock() + data.seconds else 0
	timerWords = if data then data.words else ""
end

function Hud.clock(text: string?, hot: boolean)
	clockText, clockHot = text, hot
end

function Hud.shift(data: any)
	if not data then
		shiftText = nil
	else
		local marks = {}
		for i = 1, data.limit do
			marks[i] = if i <= data.wrong then "X" else "-"
		end
		shiftText = `WRONG  {table.concat(marks, " ")}     PUT RIGHT  {data.fixed}`
	end
end

local function drawTop()
	local rows = {}
	local hot = false
	if State.run and not State.menu then
		if clockText then
			table.insert(rows, clockText)
			hot = clockHot
		end
		if shiftText then
			table.insert(rows, shiftText)
		end
		local left = timerEnds - os.clock()
		if left > 0 then
			table.insert(rows, `{timerWords}  {string.format("%.1f", left)}`)
			hot = hot or left < 8
		end
		if State.run.challenges and State.run.challenges.speedrun and State.run.startedAt then
			local t = math.max(0, Workspace:GetServerTimeNow() - State.run.startedAt)
			table.insert(rows, string.format("%d:%04.1f", t // 60, t % 60))
		end
	end
	top.Text = table.concat(rows, "\n")
	top.TextColor3 = if hot then color.red else color.bone
end

-- Notes at the side ---------------------------------------------------------------------------------------

function Hud.toast(title: string, body: string, tint: Color3?, sound: string?)
	if sound then
		Audio.play(sound)
	end
	local card = Kit.box({ BackgroundColor3 = color.panel, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 62), Parent = toasts }, {
		Kit.box({ BackgroundColor3 = tint or color.amber, Size = UDim2.new(0, 2, 1, 0) }),
		Kit.text({ Text = title, Font = Kit.mono, TextSize = 13, TextColor3 = tint or color.amber, Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -24, 0, 16) }),
		Kit.text({ Text = body, TextSize = 19, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(16, 28), Size = UDim2.new(1, -24, 0, 24) }),
	})
	Kit.fade(card, 0.4, { BackgroundTransparency = 0.2 })
	task.delay(5, function()
		for _, item in card:GetChildren() do
			if item:IsA("TextLabel") then
				Kit.fade(item, 0.5, { TextTransparency = 1 })
			else
				Kit.fade(item, 0.5, { BackgroundTransparency = 1 })
			end
		end
		Kit.fade(card, 0.5, { BackgroundTransparency = 1 })
		task.wait(0.55)
		card:Destroy()
	end)
end

-- Who's here. Now and then it counts one too many.
local extraUntil = 0
function Hud.extra(seconds: number)
	extraUntil = os.clock() + seconds
end

local function drawCrew()
	local names = {}
	local run = State.run
	if run and not State.menu then
		for _, other in Players:GetPlayers() do
			if other:GetAttribute("Run") == run.slot then
				table.insert(names, string.upper(other.DisplayName))
			end
		end
		local extra = os.clock() < extraUntil
		if extra then
			table.insert(names, "██████")
		elseif #names < 2 then
			names = {}
		end
	end
	crew.Text = table.concat(names, "\n")
end

-- For thumbs ----------------------------------------------------------------------------------------------------

Hud.menuPressed = nil :: (() -> ())?
Hud.journalPressed = nil :: (() -> ())?
Hud.pranksPressed = nil :: (() -> ())?
Hud.firePressed = nil :: (() -> ())?
local trigger: any

local function thumbs()
	local function make(name: string, words: string, x: number, y: number, size: number, press: () -> ()): any
		return Kit.button({
			Name = name,
			Text = words,
			Font = Kit.mono,
			TextSize = 13,
			Boxed = true,
			Quiet = true,
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -x, 1, -y),
			Size = UDim2.fromOffset(size, size),
			Parent = touch,
		}, press)
	end
	make("Torch", "TORCH", 212, 34, 74, function()
		Feel.torch(not State.torch)
	end)
	local run
	run = make("Run", "RUN", 212, 122, 74, function()
		Feel.wantRun = not Feel.wantRun
		run.Text = if Feel.wantRun then "WALK" else "RUN"
	end)
	make("Crouch", "CROUCH", 126, 176, 74, function()
		Feel.crouch(not Feel.crouched)
	end)
	-- Only there while you're holding something to fire.
	trigger = make("Fire", "FIRE", 40, 262, 74, function()
		local press: any = Hud.firePressed
		if press ~= nil then
			local _ = (press :: any)()
		end
	end)
	trigger.Visible = false
	for i, item in { { "Menu", "MENU" }, { "Journal", "JOURNAL" }, { "Pranks", "PRANKS" } } do
		Kit.button({
			Name = item[1],
			Text = item[2],
			Font = Kit.mono,
			TextSize = 13,
			Boxed = true,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -20 - (i - 1) * 92, 0, 10),
			Size = UDim2.fromOffset(84, 44),
			Parent = touch,
		}, function()
			local press: any = if i == 1 then Hud.menuPressed elseif i == 2 then Hud.journalPressed else Hud.pranksPressed
			if press ~= nil then
				local _ = (press :: any)()
			end
		end)
	end
end

local hinted = false
local keys: any = nil
-- The keys, once, the first time you're down there.
function Hud.teach()
	if hinted or Kit.touch() then
		return
	end
	hinted = true
	local rows = if Kit.gamepad() then "Y  torch      L2  run      B  crouch      X  use" else "F  torch      SHIFT  run      C  crouch      E  use      J  journal      H  pranks      M  menu"
	local label = Kit.over({
		Text = rows,
		Font = Kit.mono,
		TextSize = 15,
		TextTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -22),
		Size = UDim2.new(1, -40, 0, 20),
		Parent = root,
	})
	keys = label
	Kit.fade(label, 1, { TextTransparency = 0.15 })
	task.delay(12, function()
		Kit.fade(label, 1.5, { TextTransparency = 1 })
		task.wait(1.6)
		keys = nil
		label:Destroy()
	end)
end

local function build()
	local gui
	root, gui = Kit.screen("Hud", 1)
	cover = (Kit.screen("Cover", 20, true))
	-- Darkness at the edges, in four soft strips.
	for i, side in
		{
			{ UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.34), 90 },
			{ UDim2.fromScale(0, 0.66), UDim2.fromScale(1, 0.34), -90 },
			{ UDim2.fromScale(0, 0), UDim2.fromScale(0.26, 1), 0 },
			{ UDim2.fromScale(0.74, 0), UDim2.fromScale(0.26, 1), 180 },
		} :: { { any } }
	do
		vignette[i] = Kit.box({ Name = "Edge", BackgroundColor3 = Color3.new(), Position = side[1], Size = side[2], Active = false, Parent = nil }, {
			Kit.new("UIGradient", {
				Rotation = side[3],
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.45, 0.75), NumberSequenceKeypoint.new(1, 1) }),
			}),
		})
	end
	local edges = (Kit.screen("Edges", 0, true))
	for _, edge in vignette do
		edge.Parent = edges
	end
	black = Kit.box({ Name = "Black", BackgroundColor3 = Color3.new(), BackgroundTransparency = 0, Size = UDim2.fromScale(1, 1), Parent = cover })
	whisper = Kit.text({
		Text = "",
		TextSize = 26,
		TextColor3 = color.bone,
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.8, 0, 0, 40),
		ZIndex = 3,
		Parent = cover,
	})
	objective = Kit.box({ Name = "Objective", Position = UDim2.fromOffset(26, 18), Size = UDim2.new(0.5, 0, 0, 110), Parent = root }, { Kit.list(Enum.FillDirection.Vertical, 5) })
	objectiveText = Kit.over({ TextSize = 23, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 1, Parent = objective })
	hintText = Kit.over({ TextSize = 16, TextColor3 = color.dim, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 2, Parent = objective })
	itemsText = Kit.over({ TextSize = 15, TextColor3 = color.amber, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 3, Parent = objective })
	subtitles = Kit.box({ Name = "Subtitles", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -70), Size = UDim2.new(0.56, 0, 0, 170), Parent = root }, {
		Kit.list(Enum.FillDirection.Vertical, 6, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Bottom),
	})
	top = Kit.over({
		Name = "Top",
		Text = "",
		Font = Kit.mono,
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Top,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 62),
		Size = UDim2.new(0.5, 0, 0, 90),
		Parent = root,
	})
	toasts = Kit.box(
		{ Name = "Toasts", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, 66), Size = UDim2.new(0, 300, 0, 280), Parent = root },
		{ Kit.list(Enum.FillDirection.Vertical, 8) }
	)
	stamina = Kit.box({ Name = "Stamina", BackgroundColor3 = color.bone, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -48), Size = UDim2.fromOffset(0, 2), Parent = root })
	crew = Kit.over({
		Name = "Crew",
		Text = "",
		Font = Kit.mono,
		TextSize = 13,
		TextColor3 = color.dim,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 26, 1, -24),
		Size = UDim2.fromOffset(200, 100),
		Parent = root,
	})
	dot = Kit.box({
		Name = "Dot",
		BackgroundColor3 = color.bone,
		BackgroundTransparency = 0.45,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(4, 4),
		Parent = edges,
	}, { Kit.new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	touch = Kit.box({ Name = "Thumbs", Size = UDim2.fromScale(1, 1), Parent = root })
	thumbs()
	Hud.gui = gui
end
Hud.gui = nil :: any

-- Whether the picture is up (used by the title card, which draws over the black).
function Hud.cover(): any
	return cover
end

function Hud.start()
	build()
	Net.event("Say").OnClientEvent:Connect(Hud.say)
	Net.event("Sound").OnClientEvent:Connect(function(name, at, extra)
		Audio.play(name, at, extra)
		caption(name, at)
	end)
	Net.event("Objective").OnClientEvent:Connect(function(text, hint, items)
		local fresh = text ~= nil and text ~= want.text
		local more = #(items or {}) > #want.items
		want = { text = text or "", hint = hint or "", items = items or {} }
		drawObjective(fresh)
		if fresh and text then
			Audio.play("goal")
		elseif more then
			Audio.play("ui_pick")
			Hud.remind()
		end
	end)
	Net.event("Fade").OnClientEvent:Connect(function(on)
		Hud.black(if on then 1 else 0, 0.5)
	end)
	Net.event("Toast").OnClientEvent:Connect(function(kind, value)
		if kind == "achievement" then
			local item = Goals.achievementById[value]
			if item then
				local reward = Goals.cosmeticById[item.reward]
				Hud.toast("ACHIEVEMENT", if reward then `{item.name}  /  {reward.name}` else item.name, color.amber, "found")
			end
		elseif kind == "bought" then
			Hud.toast("THANK YOU", "It's yours now, for good.", color.amber, "found")
		elseif kind == "taken" then
			Hud.toast("TAKEN", value, color.red)
		elseif kind == "again" then
			Hud.say("", "It remembers all of you now. Again, from the start.", 5)
		elseif kind == "lost" then
			Hud.say("", "Too much was wrong. Nobody would have known the place.", 6)
		end
	end)
	State.changed:connect(function(what: string)
		if what == "run" or what == "menu" then
			drawObjective(false)
		elseif what == "notorch" then
			Hud.say("", "It clicks. Nothing. Not tonight.", 2.5)
		end
	end)
	local slow = 0
	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		for i = #lines, 1, -1 do
			local item = lines[i]
			if now > item.ends then
				table.remove(lines, i)
				Kit.fade(item.label, 0.4, { TextTransparency = 1 })
				task.delay(0.45, function()
					item.label:Destroy()
				end)
			end
		end
		local playing = State.run ~= nil and not State.menu
		-- The objective steps back once you've read it.
		if shownAt > 0 and now - shownAt > 9 then
			shownAt = 0
			Kit.fade(objectiveText, 2, { TextTransparency = 0.55 })
			Kit.fade(hintText, 2, { TextTransparency = 1 })
			Kit.fade(itemsText, 2, { TextTransparency = 0.6 })
		end
		local tired = playing and Feel.stamina < 0.995
		stamina.Size = UDim2.fromOffset(200 * Feel.stamina, 2)
		stamina.BackgroundTransparency += ((if tired then 0.25 else 1) - stamina.BackgroundTransparency) * math.min(1, dt * 6)
		stamina.BackgroundColor3 = if Feel.stamina < 0.3 then color.red else color.bone
		local pulse = if State.settings.flashes then math.sin(now * (4 + Feel.fear * 5)) * 0.12 * Feel.fear else 0
		local edge = if State.menu then 0.1 else 0.5 - Feel.fear * 0.42 - pulse
		for _, side in vignette do
			side.BackgroundTransparency = math.clamp(edge, 0, 1)
		end
		slow += dt
		if slow > 0.1 then
			slow = 0
			drawTop()
			drawCrew()
			local free = State.panel == nil and State.hidden == nil and not State.held
			dot.Visible = playing and free
			-- Nothing behind whatever you're reading.
			local clear = State.panel == nil
			objective.Visible = clear
			crew.Visible = clear
			if keys then
				keys.Visible = clear
			end
			-- Between the thumbs, on a phone.
			subtitles.Size = UDim2.new(if Kit.touch() then 0.44 else 0.56, 0, 0, 170)
			trigger.Visible = Players.LocalPlayer:GetAttribute("Gun") ~= nil
			touch.Visible = Kit.touch() and not State.menu and State.panel == nil and not State.held
		end
	end)
end

return Hud
