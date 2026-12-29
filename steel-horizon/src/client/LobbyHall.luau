--!nonstrict
-- The briefing hall on screen: free third-person camera, first a card for every game mode, then
-- two team buttons with live head counts, and a top jet for each side on its plinth.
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
local Ui = require(script.Parent.Ui)
local View = require(script.Parent.View)
local ViewFx = require(script.Parent.ViewFx)
local Settings = require(script.Parent.Settings)
local Menu = require(script.Parent.Menu)
local Wallet = require(script.Parent.Wallet)
local Controls = require(script.Parent.Controls)
local L = {}
local me = Players.LocalPlayer
local match = ReplicatedStorage:WaitForChild("Match")
local OTHER = { Volk = "Sokol", Sokol = "Volk" }
local AT = CFrame.new(Config.LOBBY)
local compact = Ui.touch
local make, text, button = Ui.make, Ui.text, Ui.button

local gui, stage = Ui.screen("Lobby", 8)
gui.Enabled = false
local bw, bh, gap = if compact then 210 else 300, if compact then 74 else 104, if compact then 12 else 20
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
button({ Text = "CHANGE MODE", FontFace = Ui.HEAD, TextSize = if compact then 18 else 24, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, (if compact then 74 else 98) + bh), Size = UDim2.fromOffset(if compact then 170 else 220, if compact then 34 else 44), Parent = panel }, function()
	changing = true
end)

-- step one: the modes
local LOOK = { Conquest = Color3.fromRGB(226, 142, 36), TeamBattle = Color3.fromRGB(204, 62, 58), CombinedArms = Color3.fromRGB(128, 92, 196), AirSuperiority = Color3.fromRGB(46, 142, 214), TankBattle = Color3.fromRGB(104, 138, 58), CTF = Color3.fromRGB(214, 84, 146), FreeRoam = Color3.fromRGB(38, 158, 138) }
local cw, ch, cg = if compact then 250 else 268, if compact then 98 else 116, if compact then 10 else 16
local top = if compact then 38 else 60
local modes = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if compact then 50 else 90), Size = UDim2.fromOffset(cw * 4 + cg * 3, top + ch * 2 + cg + 40), Visible = false, Parent = stage })
text({ Text = "CHOOSE A GAME MODE", FontFace = Ui.HEAD, TextSize = if compact then 34 else 58, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, if compact then 32 else 48), Parent = modes })
local cards = {}
for i, id in Modes.ORDER do
	local row, col = (i - 1) // 4, (i - 1) % 4
	local shift = if row == 1 then (cw + cg) / 2 else 0 -- three in the second row, centred
	local b = button({ Text = "", BackgroundColor3 = LOOK[id], Position = UDim2.fromOffset(shift + col * (cw + cg), top + row * (ch + cg)), Size = UDim2.fromOffset(cw, ch), Parent = modes }, function()
		changing = false
		Net.Action:FireServer("Mode", id)
	end)
	text({ Text = Modes[id].name, FontFace = Ui.HEAD, TextSize = if compact then 25 else 30, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, if compact then 26 else 30), Parent = b })
	text({ Text = Modes[id].desc, TextSize = if compact then 14 else 15, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(10, if compact then 36 else 42), Size = UDim2.new(1, -20, 0, if compact then 36 else 40), Parent = b })
	cards[id] = { b = b, note = text({ Text = "", FontFace = Ui.BOLD, TextSize = if compact then 14 else 15, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, if compact then -4 else -7), Size = UDim2.new(1, 0, 0, if compact then 16 else 18), Parent = b }) }
end
local hint = text({ Text = "", TextSize = if compact then 14 else 18, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, top + ch * 2 + cg + 12), Size = UDim2.new(1, 0, 0, 26), Parent = modes })
hint.BackgroundColor3, hint.BackgroundTransparency = Ui.PANEL, 0.15
make("UICorner", { CornerRadius = UDim.new(0, 8), Parent = hint })

local links = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, if compact then -22 else -40, 0, if compact then 14 else 40), Size = UDim2.fromOffset(300, 34), Parent = stage }, { Ui.list("Horizontal", 18, { HorizontalAlignment = Enum.HorizontalAlignment.Right }) })
local function link(label, fn, order)
	return button({ Text = label, TextSize = if compact then 15 else 18, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 34), LayoutOrder = order, Parent = links }, fn)
end
local shop = link("SHOP", Menu.shop, 1)
link("HOW TO PLAY", Menu.manual, 2)
link("SETTINGS", Menu.settings, 3)

-- display aircraft -------------------------------------------------------------------------------
local shown = {}
local function display(id, side, x)
	local model = Instance.new("Model")
	for k, v in { Type = id, Team = side, Pilot = 0, Health = 1, MaxHealth = 1 } do
		model:SetAttribute(k, v)
	end
	local core = Instance.new("Part")
	core.Name = "Core"
	core.Anchored, core.CanCollide, core.CanQuery, core.CanTouch, core.Transparency = true, false, false, false, 1
	core.Size = Vector3.one
	core.CFrame = AT * CFrame.new(x, 1.2 + Rig.get(id, Defs[id]).rideHeight - 0.4, -56) * CFrame.Angles(0, math.pi + (if x < 0 then 0.55 else -0.55), 0)
	core.Parent = model
	model.PrimaryPart = core
	model.Parent = workspace
	local v = View.new(model)
	v.own = true
	v.pose.flags = Net.FLAG.gear -- standing on its wheels
	table.insert(shown, { view = v, model = model })
end

local active, body = false, nil
local acc = 1
function L.update(dt: number, on: boolean)
	if on ~= active then
		active = on
		gui.Enabled = on
		body, changing = nil, false
		if not on and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
			GuiService.SelectedObject = nil
		end
		if on and Settings.get("quality") > 1 then
			display("Su-57", "Volk", -50)
			display("F-22A", "Sokol", 50)
		elseif not on then
			for _, s in shown do
				ViewFx.stop(s.view)
				s.view:destroy()
				s.model:Destroy()
			end
			table.clear(shown)
		end
	end
	if not on then
		return
	end
	-- camera: Roblox's own once the character stands there, a fixed view of the hall before
	local cam = workspace.CurrentCamera
	local char = me.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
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
	modes.Visible, panel.Visible = first, not first
	if Controls.device == "gamepad" then -- the stick moves between the cards, then walks again
		local at = GuiService.SelectedObject
		if first and not at then
			GuiService.SelectedObject = cards[Modes.ORDER[1]].b
		elseif not first and at and at:IsDescendantOf(modes) then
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
		c.note.Text = now .. (if now ~= "" and votes > 0 then "   " else "") .. (if votes > 0 then votes .. (if votes == 1 then " VOTE" else " VOTES") else "")
	end
	local n = { Volk = 0, Sokol = 0 }
	for _, p in Players:GetPlayers() do
		local s = p:GetAttribute("Side")
		if s then
			n[s] += 1
		end
	end
	for side, b in buttons do
		local open = n[side] <= n[OTHER[side]]
		b.note.Text = if open then n[side] .. (if n[side] == 1 then " player" else " players") else n[side] .. " players   FULL, join " .. Config.TEAMS[OTHER[side]].name
		b.b.BackgroundColor3 = if open then Config.TEAMS[side].color else Config.TEAMS[side].color:Lerp(Ui.PANEL, 0.72)
		b.name.TextTransparency = if open then 0 else 0.5
	end
	local mode, map = Modes[running or ""], Maps[match:GetAttribute("Map") or ""]
	local here = if mode and map then mode.name .. " in " .. map.name else ""
	hint.Text = (if here ~= "" then "On now: " .. here .. ".  " else "") .. "Pick what you want to play"
	local want = Modes[picked or ""]
	if want and picked ~= running then
		line.Text = if match:GetAttribute("NextMode") == picked or n.Volk + n.Sokol == 0 then want.name .. " starts in a moment. Pick a team" else "On now: " .. here .. ".  " .. want.name .. " starts when most players choose it"
	else
		line.Text = (if here ~= "" then here .. ".  " else "") .. (if compact then "Tap a team or walk through a gate" else "Click a team or walk through a gate")
	end
	shop.Text = "SHOP  " .. Wallet.comma(Wallet.credits)
end

return L
