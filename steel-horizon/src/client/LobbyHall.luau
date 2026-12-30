--!nonstrict
-- The briefing hall on screen: the main menu (PLAY, ARMORY, STORE, SETTINGS), then a card for
-- every game mode, then two team buttons with live head counts. Behind it a free third-person
-- camera, and a top jet for each side on its plinth.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Defs = require(Shared.Defs.Vehicles)
local Modes = require(Shared.Defs.Modes)
local Maps = require(Shared.Defs.Maps)
local Rig = require(Shared.Physics.Rig)
local Progress = require(Shared.Defs.Progress)
local Ui = require(script.Parent.Ui)
local Dummy = require(script.Parent.Dummy)
local Settings = require(script.Parent.Settings)
local Menu = require(script.Parent.Menu)
local Wallet = require(script.Parent.Wallet)
local Controls = require(script.Parent.Controls)
local Career = require(script.Parent.Career)
local Audio = require(script.Parent.Audio)
local L = {} :: any
local me = Players.LocalPlayer
local match = ReplicatedStorage:WaitForChild("Match")
local OTHER = { Volk = "Sokol", Sokol = "Volk" }
local AT = CFrame.new(Config.LOBBY)
local compact = Ui.touch
local make, text, button = Ui.make, Ui.text, Ui.button

local gui, stage = Ui.screen("Lobby", 8)
gui.Enabled = false
local bw, bh, gap = if compact then 210 else 300, if compact then 74 else 104, if compact then 12 else 20
local home = true -- the main menu is showing
local panel = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if compact then 12 else 34), Size = UDim2.fromOffset(bw * 2 + gap, bh + 110), Visible = false, Parent = stage })
text({ Text = "CHOOSE YOUR TEAM", FontFace = Ui.HEAD, TextSize = if compact then 36 else 58, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, if compact then 32 else 48), Parent = panel })
local buttons = {}
for i, side in { "Volk", "Sokol" } do
	local team = Config.TEAMS[side]
	local b = button({ Text = "", BackgroundColor3 = team.color, Position = UDim2.fromOffset((i - 1) * (bw + gap), if compact then 38 else 58), Size = UDim2.fromOffset(bw, bh), Parent = panel }, function()
		Net.Action:FireServer("Team", side)
	end)
	buttons[side] = {
		b = b,
		name = text({ Text = "JOIN " .. team.name, FontFace = Ui.HEAD, TextSize = if compact then 40 else 60, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, if compact then 8 else 12), Size = UDim2.new(1, 0, 0, if compact then 34 else 50), Parent = b }),
		note = text({ Text = "", TextSize = if compact then 14 else 18, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, if compact then 44 else 66), Size = UDim2.new(1, 0, 0, 22), Parent = b }),
	}
end
local line = text({ Text = "", TextSize = if compact then 14 else 18, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, (if compact then 42 else 64) + bh), Size = UDim2.new(1, 0, 0, 24), Parent = panel })
line.BackgroundColor3, line.BackgroundTransparency = Ui.PANEL, 0.15
make("UICorner", { CornerRadius = UDim.new(0, 8), Parent = line })
local changing = false -- looking at the modes again after having chosen one
button({ Name = "ChangeMode", Text = "CHANGE MODE", FontFace = Ui.HEAD, TextSize = if compact then 18 else 24, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, (if compact then 74 else 98) + bh), Size = UDim2.fromOffset(if compact then 170 else 220, if compact then 34 else 44), Parent = panel }, function()
	changing = true
end)

-- on a lobby server: the queue he stands in (server/Matchmaker)
local line2 = make("Frame", { BackgroundColor3 = Ui.PANEL, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if compact then 12 else 34), Size = UDim2.fromOffset(if compact then 420 else 620, if compact then 150 else 232), Visible = false, Parent = stage }, { make("UICorner", { CornerRadius = UDim.new(0, 16) }), make("UIStroke", { Color = Ui.INK, Thickness = 4 }) })
local function middle(y: number, h: number, size: number, color)
	return text({ Text = "", FontFace = Ui.HEAD, TextSize = size, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, h), Parent = line2 })
end
local qMode = middle(if compact then 8 else 14, if compact then 32 else 48, if compact then 34 else 54, Ui.BONE)
local qTime = middle(if compact then 42 else 66, if compact then 34 else 54, if compact then 34 else 58, Ui.AMBER)
local qNote = middle(if compact then 78 else 126, 24, if compact then 14 else 19, Ui.DIM)
qNote.FontFace = Ui.BOLD
local qLeave = button({ Name = "LeaveQueue", Text = "LEAVE QUEUE", FontFace = Ui.HEAD, TextSize = if compact then 18 else 26, BackgroundColor3 = Ui.LINE, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if compact then -10 else -16), Size = UDim2.fromOffset(if compact then 190 else 260, if compact then 34 else 50), Parent = line2 }, function()
	Net.Action:FireServer("Mode", "")
end)
local counted = nil
local function queue(mode)
	local go = match:GetAttribute("Go" .. mode.id)
	local n = match:GetAttribute("Wait" .. mode.id) or 0
	local travel = me:GetAttribute("Travel") == true
	local left = if go then math.max(0, math.ceil(go - workspace:GetServerTimeNow())) else 0
	qMode.Text = string.upper(mode.name)
	qTime.Text = if travel then "OFF TO BATTLE" elseif left > 0 then "STARTS IN " .. left else "HERE WE GO"
	qNote.Text = if travel then "Taking you to the battle server" else n .. (if n == 1 then " player" else " players") .. " waiting.  Bots fill the empty places."
	qLeave.Visible = not travel
	if left ~= counted and left <= 5 and left > 0 and not travel then
		Audio.ui("count", 0.5, if left == 1 then 1.4 else 1)
	end
	counted = left
end

-- step one: the modes
local cw, ch, cg = if compact then 250 else 268, if compact then 80 else 116, if compact then 8 else 16
local top = if compact then 38 else 60
local ROWS = math.ceil(#Modes.ORDER / 4)
local modes = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if compact then 50 else 90), Size = UDim2.fromOffset(cw * 4 + cg * 3, top + ROWS * (ch + cg) + 30), Visible = false, Parent = stage })
text({ Text = "CHOOSE A GAME MODE", FontFace = Ui.HEAD, TextSize = if compact then 34 else 58, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, if compact then 32 else 48), Parent = modes })
local cards = {}
for i, id in Modes.ORDER do
	local row, col = (i - 1) // 4, (i - 1) % 4
	local last = #Modes.ORDER - (ROWS - 1) * 4
	local shift = if row == ROWS - 1 then (4 - last) * (cw + cg) / 2 else 0 -- the last row is centred
	local b = button({ Text = "", BackgroundColor3 = Modes[id].color, Position = UDim2.fromOffset(shift + col * (cw + cg), top + row * (ch + cg)), Size = UDim2.fromOffset(cw, ch), Parent = modes }, function()
		changing = false
		Net.Action:FireServer("Mode", id)
	end)
	text({ Text = Modes[id].name, FontFace = Ui.HEAD, TextSize = if compact then 22 else 30, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, if compact then 4 else 8), Size = UDim2.new(1, 0, 0, if compact then 24 else 30), Parent = b })
	text({ Text = Modes[id].desc, TextSize = if compact then 13 else 15, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(10, if compact then 28 else 42), Size = UDim2.new(1, -20, 0, if compact then 32 else 40), Parent = b })
	cards[id] = { b = b, note = text({ Text = "", FontFace = Ui.BOLD, TextSize = if compact then 14 else 15, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, if compact then -4 else -7), Size = UDim2.new(1, 0, 0, if compact then 16 else 18), Parent = b }) }
end
local hint = text({ Text = "", TextSize = if compact then 14 else 18, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, top + ROWS * (ch + cg) + (if compact then 0 else 2)), Size = UDim2.new(1, 0, 0, 26), Parent = modes })
hint.BackgroundColor3, hint.BackgroundTransparency = Ui.PANEL, 0.15
make("UICorner", { CornerRadius = UDim.new(0, 8), Parent = hint })

local links = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, if compact then -22 else -40, 0, if compact then 14 else 40), Size = UDim2.fromOffset(300, 34), Parent = stage }, { Ui.list("Horizontal", 18, { HorizontalAlignment = Enum.HorizontalAlignment.Right }) })
local function link(label, fn, order)
	return button({ Text = label, TextSize = if compact then 15 else 18, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 34), LayoutOrder = order, Parent = links }, fn)
end
link("MAIN MENU", function()
	home = true
end, 1)
link("ARMORY", function()
	Menu.armory()
end, 2)
link("SETTINGS", Menu.settings, 3)

-- the main menu
local main = make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, if compact then 26 else 80, 0, 0), Size = UDim2.new(0, if compact then 420 else 640, 1, 0), Parent = stage })
do
	local y = if compact then 22 else 90
	text({ Text = Config.TITLE, FontFace = Ui.HEAD, TextSize = if compact then 66 else 118, TextColor3 = Ui.AMBER, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 200, 0, if compact then 60 else 104), Parent = main })
	local w = if compact then 372 else 540
	local function page(fn, ...)
		local arg = { ... }
		return function()
			fn(table.unpack(arg))
		end
	end
	-- PLAY across the whole width, everything else two in a row
	local items = {
		{ "PLAY", function()
			home = false
		end },
		{ "ARMORY", page(Menu.armory, "weapons") },
		{ "INVENTORY", page(Menu.armory, "inventory") },
		{ "DAILY REWARDS", page(Menu.career, "rewards") },
		{ "STATISTICS", page(Menu.armory, "record") },
		{ "LEADERBOARDS", page(Menu.career, "boards") },
		{ "SHOP", Menu.shop },
		{ "SETTINGS", Menu.settings },
		{ "HOW TO PLAY", Menu.manual },
	}
	local at = y + (if compact then 128 else 214)
	local gapX = if compact then 9 else 14
	for i, e in items do
		local h = if i == 1 then (if compact then 72 else 112) else if compact then 46 else 68
		local right = i > 1 and i % 2 == 1
		local b = button({ Name = "Main" .. i, Text = e[1], FontFace = Ui.HEAD, TextSize = if i == 1 then (if compact then 54 else 88) else if compact then 22 else 32, TextColor3 = if i == 1 then Ui.INK else Ui.BONE, BackgroundColor3 = if i == 1 then Ui.AMBER else Ui.PANEL, Position = UDim2.fromOffset(if right then (w + gapX) / 2 else 0, at), Size = UDim2.fromOffset(if i == 1 then w else (w - gapX) / 2, h), Parent = main }, e[2])
		if i == 1 then
			L.play = b
		elseif e[1] == "DAILY REWARDS" then -- something to fetch
			L.gift = make("Frame", { BackgroundColor3 = Ui.RED, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(if compact then 16 else 24, if compact then 16 else 24), Visible = false, Parent = b }, { make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		end
		if i == 1 or right then
			at += h + gapX
		end
	end
	local card = make("Frame", { BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.2, Position = UDim2.fromOffset(0, y + (if compact then 66 else 120)), Size = UDim2.fromOffset(w, if compact then 52 else 78), Parent = main }, { make("UICorner", { CornerRadius = UDim.new(0, 12) }) })
	L.level = text({ Text = "", FontFace = Ui.BOLD, TextSize = if compact then 17 else 25, Position = UDim2.fromOffset(14, if compact then 6 else 9), Size = UDim2.new(1, -28, 0, if compact then 20 else 28), Parent = card })
	L.purse = text({ Text = "", FontFace = Ui.BOLD, TextSize = if compact then 15 else 21, TextColor3 = Ui.AMBER, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(14, if compact then 6 else 9), Size = UDim2.new(1, -28, 0, if compact then 20 else 28), Parent = card })
	local bar = make("Frame", { BackgroundColor3 = Ui.LINE, Position = UDim2.new(0, 14, 1, if compact then -20 else -29), Size = UDim2.new(1, -28, 0, if compact then 9 else 14), Parent = card })
	L.xp = make("Frame", { BackgroundColor3 = Ui.AMBER, Size = UDim2.fromScale(0, 1), Parent = bar })
end

-- display aircraft -------------------------------------------------------------------------------
local shown = {}
local function display(id, side, x)
	local d = Dummy(id, side, AT * CFrame.new(x, 1.2 + Rig.get(id, Defs[id]).rideHeight - 0.4, -56) * CFrame.Angles(0, math.pi + (if x < 0 then 0.55 else -0.55), 0))
	d.view.own = true
	d.view.pose.flags = Net.FLAG.gear -- standing on its wheels
	table.insert(shown, d)
end

local active, body = false, nil
local rooted = nil -- how fast somebody walked before the main menu held them in place
local function hold(hum, on: boolean)
	if on and not rooted then
		rooted = { hum, hum.WalkSpeed, hum.JumpPower }
		hum.WalkSpeed, hum.JumpPower = 0, 0
	elseif not on and rooted then
		if rooted[1].Parent then
			rooted[1].WalkSpeed, rooted[1].JumpPower = rooted[2], rooted[3]
		end
		rooted = nil
	end
end
local acc = 1
-- away: the armory is open, which has its own screen and camera
function L.update(dt: number, on: boolean, away: boolean?)
	if on ~= active then
		active = on
		gui.Enabled = on
		body, changing, home = nil, false, true
		if not on and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
			GuiService.SelectedObject = nil
		end
		if on and Settings.get("quality") > 1 then
			display("Su-57", "Volk", -50)
			display("F-22A", "Sokol", 50)
		elseif not on then
			for _, s in shown do
				s.destroy()
			end
			table.clear(shown)
		end
	end
	if not on then
		hold(nil, false)
		return
	end
	gui.Enabled = not away
	if away then
		body = nil
		return
	end
	-- camera: the two jets behind the main menu, then Roblox's own once the character stands there
	local cam = workspace.CurrentCamera
	local char = me.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if rooted and rooted[1] ~= hum then
		rooted = nil
	end
	hold(hum, home and hum ~= nil)
	if home then
		body = nil
		local t = os.clock() * 0.12
		local eye = (AT * CFrame.new(8 + math.sin(t) * 16, 9 + math.cos(t * 0.7) * 3, 2)).Position
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 60
		cam.CFrame = CFrame.lookAt(eye, (AT * CFrame.new(30, 9, -56)).Position) -- the buttons cover the left side
		cam.Focus = cam.CFrame * CFrame.new(0, 0, -20)
	elseif hum then
		if body ~= hum then
			body = hum
			cam.CameraType = Enum.CameraType.Custom
			cam.CameraSubject = hum
			cam.FieldOfView = 70
		end
	else
		body = nil
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = AT * CFrame.new(0, 14, 88) * CFrame.Angles(-0.04, 0, 0)
		cam.Focus = cam.CFrame * CFrame.new(0, 0, -20)
	end
	local picked = me:GetAttribute("ModePick")
	local first = changing or picked == nil
	main.Visible, links.Visible = home, not home
	local hub = match:GetAttribute("Role") == "lobby"
	modes.Visible, panel.Visible, line2.Visible = first and not home, not first and not home and not hub, not first and not home and hub
	if line2.Visible then
		queue(Modes[picked])
	end
	if Controls.device == "gamepad" then -- the stick moves between the cards, then walks again
		local at = GuiService.SelectedObject
		if Menu.modal then
			at = nil -- the open window looks after itself
		elseif home and not (at and at:IsDescendantOf(main)) then
			GuiService.SelectedObject = L.play
		elseif not home and first and not (at and (at:IsDescendantOf(modes) or at:IsDescendantOf(links))) then
			GuiService.SelectedObject = cards[Modes.ORDER[1]].b
		elseif not home and not first and at and (at:IsDescendantOf(modes) or at:IsDescendantOf(main)) then
			GuiService.SelectedObject = nil
		end
	end
	acc += dt
	if acc < 0.25 then
		return
	end
	acc = 0
	local running = match:GetAttribute("Mode")
	for id, c in cards do
		local votes = match:GetAttribute("Pick" .. id) or 0
		local now = if id == running then "ON NOW" else ""
		if hub then
			local n, go = match:GetAttribute("Wait" .. id) or 0, match:GetAttribute("Go" .. id)
			if n > 0 and go then
				c.note.TextTransparency = 0
				c.note.Text = n .. " WAITING   " .. math.max(0, math.ceil(go - workspace:GetServerTimeNow())) .. " s"
				continue
			end
		end
		if now == "" and votes == 0 then
			c.note.Text = if Modes[id].block then "BLOCK MAPS" else "BIG MAPS, VEHICLES"
			c.note.TextTransparency = 0.3
			continue
		end
		c.note.TextTransparency = 0
		c.note.Text = now .. (if now ~= "" and votes > 0 then "   " else "") .. (if votes > 0 then votes .. (if votes == 1 then " VOTE" else " VOTES") else "")
	end
	local n = { Volk = 0, Sokol = 0 }
	for _, p in Players:GetPlayers() do
		local s = p:GetAttribute("Corner")
		if s and n[s] then
			n[s] += 1
		end
	end
	for side, b in buttons do
		local full = n[side] >= Config.TEAM_SIZE
		local open = n[side] <= n[OTHER[side]] and not full
		b.note.Text = if full then "TEAM FULL" elseif open then n[side] .. (if n[side] == 1 then " player" else " players") else n[side] .. " players   FULL, join " .. Config.TEAMS[OTHER[side]].name
		b.b.BackgroundColor3 = if open then Config.TEAMS[side].color else Config.TEAMS[side].color:Lerp(Ui.PANEL, 0.72)
		b.name.TextTransparency = if open then 0 else 0.5
	end
	local mode, map = Modes[running or ""], Maps[match:GetAttribute("Map") or ""]
	local here = if mode and map then mode.name .. " in " .. map.name else ""
	hint.Text = (if here ~= "" then "On now: " .. here .. ".  " else "") .. (if hub then "Pick what you want to play, or walk through a portal" else "Pick what you want to play")
	local want = Modes[picked or ""]
	if want and picked ~= running then
		line.Text = if match:GetAttribute("NextMode") == picked or n.Volk + n.Sokol == 0 then want.name .. " starts in a moment. Pick a team" else "On now: " .. here .. ".  " .. want.name .. " starts when most players choose it"
	else
		line.Text = (if here ~= "" then here .. ".  " else "") .. (if compact then "Tap a team or walk through a gate" else "Click a team or walk through a gate")
	end
	local lv, into, need = Progress.at(Wallet.xp)
	L.level.Text = "LEVEL " .. lv .. (if compact then "" else "   " .. Progress.rank(lv))
	L.purse.Text = Wallet.comma(Wallet.credits) .. " CREDITS"
	L.gift.Visible = Career.waiting()
	L.xp.Size = UDim2.fromScale(if lv >= Progress.MAX then 1 else into / need, 1)
end

return L
