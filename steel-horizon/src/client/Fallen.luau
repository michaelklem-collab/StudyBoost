--!nonstrict
-- After a death on a block map: who it was, with what and how close it was, the figures of this
-- battle, and the seconds until the next try. Out of lives: watch the others.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Modes = require(Shared.Defs.Modes)
local Net = require(Shared.Net)
local Ui = require(script.Parent.Ui)
local Audio = require(script.Parent.Audio)
local Camera = require(script.Parent.CameraRig)
local Controls = require(script.Parent.Controls)
local F = {}
local me = Players.LocalPlayer
local match = ReplicatedStorage:WaitForChild("Match")
local make, text, button = Ui.make, Ui.text, Ui.button
local compact = Ui.touch
local INK, BONE, AMBER, RED, DIM = Ui.INK, Ui.BONE, Ui.AMBER, Ui.RED, Ui.DIM
F.choosing = false -- he wants the deploy screen: the server waits for him
F.duels = {} -- [name] = { he got me, I got him }
local info = nil :: any
local shownAt, beep = 0, 0

local gui, stage = Ui.screen("Fallen", 7)
gui.Enabled = false
local shade = make("Frame", { BackgroundColor3 = INK, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 0, Parent = stage })
local w, h = if compact then 470 else 640, if compact then 214 else 300
local card = make("Frame", { Name = "Card", BackgroundColor3 = INK, BackgroundTransparency = 0.18, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if compact then 84 else 130), Size = UDim2.fromOffset(w, h), Parent = stage }, { make("UICorner", { CornerRadius = UDim.new(0, 14) }) })
local edge = make("Frame", { BackgroundColor3 = RED, Size = UDim2.new(1, 0, 0, if compact then 5 else 7), Parent = card }, { make("UICorner", { CornerRadius = UDim.new(0, 14) }) })
local function center(props)
	props.TextXAlignment = Enum.TextXAlignment.Center
	props.Parent = card
	return text(props)
end
local k = if compact then 0.72 else 1
local function px(n: number): number
	return math.floor(n * k + 0.5)
end
local small = center({ Text = "", TextSize = px(20), TextColor3 = DIM, Position = UDim2.fromOffset(0, px(18)), Size = UDim2.new(1, 0, 0, px(24)) })
local name = center({ Text = "", FontFace = Ui.HEAD, TextSize = px(54), TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(12, px(42)), Size = UDim2.new(1, -24, 0, px(56)) })
local how = center({ Text = "", FontFace = Ui.BOLD, TextSize = px(21), TextColor3 = AMBER, Position = UDim2.fromOffset(0, px(102)), Size = UDim2.new(1, 0, 0, px(26)) })
local rival = center({ Text = "", TextSize = px(18), TextColor3 = BONE, Position = UDim2.fromOffset(0, px(130)), Size = UDim2.new(1, 0, 0, px(24)) })
local cells = {}
for i, n in { "SCORE", "KILLS", "DEATHS", "ASSISTS", "STREAK" } do
	local f = make("Frame", { BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.25, Position = UDim2.new((i - 1) / 5, px(10), 0, px(166)), Size = UDim2.new(0.2, -px(14), 0, px(64)), Parent = card }, { make("UICorner", { CornerRadius = UDim.new(0, 8) }) })
	text({ Text = n, TextSize = px(14), TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, px(6)), Size = UDim2.new(1, 0, 0, px(16)), Parent = f })
	cells[i] = text({ Text = "0", FontFace = Ui.HEAD, TextSize = px(30), TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, px(24)), Size = UDim2.new(1, 0, 0, px(34)), Parent = f })
end
local back = center({ Text = "", FontFace = Ui.HEAD, TextSize = px(26), Position = UDim2.fromOffset(0, px(240)), Size = UDim2.new(1, 0, 0, px(32)) })
local rail = make("Frame", { BackgroundColor3 = Ui.LINE, Position = UDim2.new(0, px(20), 1, -px(20)), Size = UDim2.new(1, -px(40), 0, px(8)), Parent = card }, { make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
local fill = make("Frame", { BackgroundColor3 = AMBER, Size = UDim2.fromScale(0, 1), Parent = rail }, { make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
local kitButton = button({ Name = "Kit", Text = "CHANGE KIT", FontFace = Ui.HEAD, TextSize = px(26), BackgroundColor3 = Ui.PANEL, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, (if compact then 84 else 130) + h + px(12)), Size = UDim2.fromOffset(px(240), px(50)), Parent = stage }, function()
	F.choosing = true
end)

function F.death(d)
	info = d
	shownAt = os.clock()
	if d.name and not d.self then
		F.duels[d.name] = F.duels[d.name] or { 0, 0 }
		F.duels[d.name][1] += 1
	end
end
function F.got(victim: string) -- I have got somebody
	F.duels[victim] = F.duels[victim] or { 0, 0 }
	F.duels[victim][2] += 1
end
function F.clear()
	table.clear(F.duels)
	info, F.choosing = nil, false
end

-- somebody still fighting, to look at while out of lives
local watched, yaw = nil :: any, 0
local function alive(m): boolean
	local hum = m and m.Parent and m:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0 and m.PrimaryPart ~= nil
end
local function fighters(): { any }
	local list, own = {}, me:GetAttribute("Side")
	for _, p in Players:GetPlayers() do
		if p ~= me and p:GetAttribute("Alive") and alive(p.Character) then
			table.insert(list, { m = p.Character, name = p.DisplayName, own = p:GetAttribute("Side") == own })
		end
	end
	for _, m in CollectionService:GetTagged("SoldierBot") do
		if alive(m) then
			table.insert(list, { m = m, name = m.Name, own = m:GetAttribute("Side") == own })
		end
	end
	table.sort(list, function(a, b)
		return if a.own ~= b.own then a.own else a.name < b.name
	end)
	return list
end
local function nextOne()
	local list = fighters()
	for i, e in list do
		if watched and e.m == watched.m then
			watched = list[i % #list + 1]
			return
		end
	end
	watched = list[1]
end
Controls.on("Fire", function(d)
	if d and gui.Enabled and me:GetAttribute("Out") then
		nextOne()
	end
end)
make("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = -1, Parent = stage }).Activated:Connect(function()
	if me:GetAttribute("Out") then
		nextOne()
	end
end)

-- the camera while out; false when there is nobody to look at
function F.watch(dt: number): boolean
	if not watched or not alive(watched.m) then
		nextOne()
	end
	if not watched then
		return false
	end
	yaw += dt * 0.16
	Camera.behind(watched.m.PrimaryPart.Position + Vector3.new(0, 2, 0), yaw, -0.32, 15, dt, { watched.m })
	return true
end

-- on: the moments after a death, while nothing else is on screen
function F.update(on: boolean)
	local out = me:GetAttribute("Out") == true
	on = on and (info ~= nil or out)
	gui.Enabled = on
	if not on then
		return
	end
	local side = info and info.side
	local color = if side == "Volk" or side == "Sokol" then Config.TEAMS[side].color else if side then AMBER else RED
	edge.BackgroundColor3 = color
	shade.BackgroundTransparency = if out then 1 else 0.9
	card.Position = UDim2.new(0.5, 0, if out then 1 else 0, if out then -h - px(20) else if compact then 84 else 130)
	kitButton.Visible = not out
	if out then
		small.Text = "YOUR SIDE IS OUT OF LIVES"
		name.Text = if watched then "WATCHING " .. watched.name else "WATCHING"
		name.TextColor3 = BONE
		how.Text = if compact then "Tap to see somebody else" else "Click to see somebody else"
		rival.Text = ""
	elseif info.self or not info.name then
		small.Text = if info.self then "THAT WAS YOU" else "YOU ARE DOWN"
		name.Text = if info.self then "OWN GOAL" else "LOST"
		name.TextColor3 = BONE
		how.Text = info.weapon or ""
		rival.Text = ""
	else
		small.Text = "ELIMINATED BY"
		name.Text = info.name .. (if info.level then "   LV " .. info.level else "")
		name.TextColor3 = color:Lerp(BONE, 0.35)
		how.Text = (info.weapon or "") .. (if info.far then string.format("   %d m", math.max(1, info.far / 3)) else "") .. (if info.head then "   HEADSHOT" else "")
		local q = F.duels[info.name] or { 0, 0 }
		rival.Text = (if info.health then info.health .. " health left.   " else "") .. "You " .. q[2] .. " : " .. q[1] .. " " .. info.name
	end
	for i, n in { "Score", "Kills", "Deaths", "Assists" } do
		cells[i].Text = tostring(me:GetAttribute(n) or 0)
	end
	cells[5].Text = tostring(me:GetAttribute("LastStreak") or 0)
	local mode = Modes.on(match:GetAttribute("Mode") or "Conquest", match:GetAttribute("Map"))
	local wait = (me:GetAttribute("RespawnAt") or 0) - workspace:GetServerTimeNow()
	local all = (mode and mode.respawn) or Config.RESPAWN
	if out then
		back.Text = ""
	else
		back.Text = if wait > 0 then "BACK IN " .. math.ceil(wait) else "HERE YOU GO"
	end
	rail.Visible = not out
	fill.Size = UDim2.fromScale(math.clamp(1 - wait / all, 0, 1), 1)
	local n = math.ceil(wait)
	if n ~= beep and not out then
		beep = n
		if n >= 0 and n <= 3 then
			Audio.ui("tick", 0.5, if n == 0 then 1.9 else 1.1)
		end
	end
	_ = shownAt
	_ = Net
end
return F
