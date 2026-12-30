--!nonstrict
-- The page for coming back: today's reward, the missions of the day and the week, achievements,
-- and the leaderboards of all servers. Everything on it is counted and paid by the server
-- (server/Career, server/Boards); this only draws it and asks for the daily reward.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Rules = require(Shared.Defs.Career)
local Net = require(Shared.Net)
local Gear = require(Shared.Defs.Gear)
local Progress = require(Shared.Defs.Progress)
local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local Wallet = require(script.Parent.Wallet)
local Audio = require(script.Parent.Audio)
local Controls = require(script.Parent.Controls)
local C = {} :: any
local me = Players.LocalPlayer
local make, text, button = Ui.make, Ui.text, Ui.button
local INK, LINE, BONE, DIM, AMBER, GREEN = Ui.INK, Ui.LINE, Ui.BONE, Ui.DIM, Ui.AMBER, Ui.GREEN
local compact = Ui.touch
C.window = nil :: any -- Menu's window(title, w, h)
C.notice = nil :: any
C.lists = nil :: any -- leaderboards, as the server last sent them

local TABS = { { "rewards", "DAILY" }, { "feats", "ACHIEVEMENTS" }, { "boards", "LEADERBOARDS" } }
local page, body, tab, seen, clocks = nil, nil, "rewards", -1, {}
local board = "week"

local function now(): number
	return math.floor(workspace:GetServerTimeNow())
end
local function span(s: number): string
	s = math.max(0, s)
	return if s >= 86400 then string.format("%d d %d h", s // 86400, s % 86400 // 3600) elseif s >= 3600 then string.format("%d h %02d min", s // 3600, s % 3600 // 60) else string.format("%d min %02d s", s // 60, s % 60)
end
-- how far the missions are; a new day starts empty even before the server says so
local function progress(kind: string): { number }
	local c = Wallet.career
	local day, week = Rules.now(now())
	if kind == "day" then
		return if c.day == day and c.dp then c.dp else { 0, 0, 0 }
	end
	return if c.week == week and c.wp then c.wp else { 0, 0, 0 }
end
-- is there a reward to fetch?
function C.waiting(): boolean
	local login = Wallet.career.login or { 0, 0 }
	return Wallet.ready and login[1] < (Rules.now(now()))
end

local order = 0
local function add(props)
	order += 1
	props.LayoutOrder, props.ZIndex, props.Parent = order, 52, body
	return props
end
local function head(s: string, note: string?)
	local f = make("Frame", add({ BackgroundTransparency = 1, Size = UDim2.new(1, -14, 0, 34) }))
	text({ Text = s, FontFace = Ui.HEAD, TextSize = 24, TextColor3 = AMBER, Size = UDim2.new(0.6, 0, 1, 0), ZIndex = 52, Parent = f })
	return text({ Text = note or "", TextSize = 16, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromScale(1, 1), ZIndex = 52, Parent = f })
end
-- one line with a bar: what, how far, what it brings
local function line(name: string, note: string, value: number, goal: number, state: string, done: boolean)
	local f = make("Frame", add({ BackgroundColor3 = INK, BackgroundTransparency = 0.45, Size = UDim2.new(1, -14, 0, 58) }), { make("UICorner", { CornerRadius = UDim.new(0, 10) }) })
	text({ Text = name, FontFace = Ui.BOLD, TextSize = 19, TextColor3 = if done then GREEN else BONE, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(14, 5), Size = UDim2.new(1, -200, 0, 24), ZIndex = 53, Parent = f })
	text({ Text = state, FontFace = Ui.BOLD, TextSize = 17, TextColor3 = if done then GREEN else AMBER, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, -14, 0, 24), ZIndex = 53, Parent = f })
	local bar = make("Frame", { BackgroundColor3 = LINE, Position = UDim2.fromOffset(14, 38), Size = UDim2.new(1, -200, 0, 9), ZIndex = 53, Parent = f }, { make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local k = math.clamp(value / math.max(goal, 1), 0, 1)
	if k > 0 then
		make("Frame", { BackgroundColor3 = if done then GREEN else AMBER, Size = UDim2.fromScale(math.max(k, 0.02), 1), ZIndex = 54, Parent = bar }, { make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	end
	text({ Text = note, TextSize = 15, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(0, 31), Size = UDim2.new(1, -14, 0, 22), ZIndex = 53, Parent = f })
end

local PAGE = {}
function PAGE.rewards()
	local login = Wallet.career.login or { 0, 0 }
	local day = Rules.now(now())
	local can = C.waiting()
	local run = if can then Rules.run(day, login[1], login[2]) else login[2]
	head("DAILY REWARD", if can then "Day " .. run .. " in a row" else "Come back tomorrow for day " .. run + 1)
	local grid = make("Frame", add({ BackgroundTransparency = 1, Size = UDim2.new(1, -14, 0, 104) }))
	local at = (math.max(run, 1) - 1) % #Rules.LOGIN + 1
	for i, p in Rules.LOGIN do
		local today, past = i == at, i < at or (i == at and not can)
		local f = make("Frame", { BackgroundColor3 = if today and can then AMBER elseif past then GREEN:Lerp(INK, 0.55) else INK, BackgroundTransparency = if today or past then 0 else 0.4, Position = UDim2.new((i - 1) / 7, 3, 0, 0), Size = UDim2.new(1 / 7, -6, 1, 0), ZIndex = 53, Parent = grid }, { make("UICorner", { CornerRadius = UDim.new(0, 10) }) })
		local dark = today and can
		text({ Text = "DAY " .. i, FontFace = Ui.BOLD, TextSize = 15, TextColor3 = if dark then INK else DIM, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 20), ZIndex = 54, Parent = f })
		text({ Text = Wallet.comma(p.credits), FontFace = Ui.HEAD, TextSize = 27, TextColor3 = if dark then INK else BONE, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 30), ZIndex = 54, Parent = f })
		text({ Text = if past then "DONE" elseif p.xp > 0 then "+" .. p.xp .. " XP" else "credits", FontFace = Ui.BOLD, TextSize = 14, TextColor3 = if dark then INK elseif past then GREEN else DIM, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 70), Size = UDim2.new(1, 0, 0, 20), ZIndex = 54, Parent = f })
	end
	if can then
		local b = button(add({ Name = "Claim", Text = "CLAIM TODAY'S REWARD", FontFace = Ui.HEAD, TextSize = 28, TextColor3 = INK, BackgroundColor3 = AMBER, Size = UDim2.new(1, -14, 0, 54) }), function()
			Net.Action:FireServer("Daily")
		end)
		if Controls.device == "gamepad" then
			game:GetService("GuiService").SelectedObject = b
		end
	end
	for _, kind in { "day", "week" } do
		local note = head(if kind == "day" then "TODAY'S MISSIONS" else "THIS WEEK'S CHALLENGES")
		table.insert(clocks, function()
			note.Text = "New ones in " .. span(Rules.left(now(), kind))
		end)
		local d, w = Rules.now(now())
		local have = progress(kind)
		for i, m in Rules.pick(kind, if kind == "day" then d else w, me.UserId) do
			local done = have[i] >= m.n
			line(m.text, Wallet.comma(have[i]) .. " / " .. Wallet.comma(m.n), have[i], m.n, if done then "DONE" else "+" .. Wallet.comma(m.pay) .. "   +" .. Wallet.comma(m.xp) .. " XP", done)
		end
	end
	text(add({ Text = "Missions pay by themselves the moment they are done.", TextSize = 15, TextColor3 = DIM, Size = UDim2.new(1, -14, 0, 26) }))
end

function PAGE.feats()
	local total, all = 0, 0
	for _, f in Rules.FEATS do
		total += (Wallet.career.feats or {})[f.id] or 0
		all += #f.steps
	end
	head("ACHIEVEMENTS", total .. " of " .. all)
	for _, f in Rules.FEATS do
		local step = (Wallet.career.feats or {})[f.id] or 0
		local v = Wallet.stats[f.stat] or 0
		local full = step >= #f.steps
		local goal = f.steps[math.min(step + 1, #f.steps)]
		local gift = nil
		for _, it in Gear.ITEMS do
			if it.feat and it.feat[1] == f.id and step < it.feat[2] then
				gift = it.name .. " at " .. string.rep("I", it.feat[2])
			end
		end
		line(f.name .. "   " .. string.rep("I", step), Wallet.comma(v) .. " / " .. Wallet.comma(goal) .. " " .. f.text, v, goal, if full then "COMPLETE" else "+" .. Wallet.comma(Rules.FEAT_PAY[step + 1]) .. (if gift then "   " .. gift else ""), full)
	end
	head("WEAPON MASTERY", "Every weapon has ten levels, paid in credits. See the ARMORY")
end

local BOARDS = { { "week", "THIS WEEK" }, { "kills", "ELIMINATIONS" }, { "wins", "WINS" }, { "xp", "LEVEL" } }
function PAGE.boards()
	local bar = make("Frame", add({ BackgroundTransparency = 1, Size = UDim2.new(1, -14, 0, 40) }))
	for i, b in BOARDS do
		button({ Name = "Board" .. b[1], Text = b[2], TextSize = 16, BackgroundColor3 = if board == b[1] then AMBER else LINE, TextColor3 = if board == b[1] then INK else BONE, Position = UDim2.new((i - 1) / 4, 3, 0, 0), Size = UDim2.new(1 / 4, -6, 0, 36), ZIndex = 53, Parent = bar }, function()
			board = b[1]
			C.build()
		end)
	end
	local list = C.lists and C.lists[board]
	if not list or #list == 0 then
		text(add({ Text = if C.lists == nil then "Asking the server..." elseif Wallet.temp then "Leaderboards work in the published game." else "Nobody here yet. Be the first!", TextSize = 18, TextColor3 = DIM, Size = UDim2.new(1, -14, 0, 60) }))
		return
	end
	for i, e in list do
		local mine = e[3] == me.UserId
		local f = make("Frame", add({ BackgroundColor3 = if mine then AMBER else INK, BackgroundTransparency = if mine then 0 elseif i % 2 == 0 then 0.6 else 0.35, Size = UDim2.new(1, -14, 0, 34) }), { make("UICorner", { CornerRadius = UDim.new(0, 8) }) })
		local color = if mine then INK elseif i == 1 then AMBER elseif i <= 3 then Color3.fromRGB(196, 214, 240) else BONE
		text({ Text = tostring(i), FontFace = Ui.HEAD, TextSize = 20, TextColor3 = color, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0, 40, 1, 0), ZIndex = 53, Parent = f })
		text({ Text = e[1], FontFace = Ui.BOLD, TextSize = 18, TextColor3 = color, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(60, 0), Size = UDim2.new(1, -240, 1, 0), ZIndex = 53, Parent = f })
		local v = if board == "xp" then "Level " .. Progress.at(e[2]) else Wallet.comma(e[2])
		text({ Text = v, FontFace = Ui.BOLD, TextSize = 18, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(1, -14, 1, 0), ZIndex = 53, Parent = f })
	end
end

function C.build()
	if not page or not page.Parent then
		return
	end
	local at = body.CanvasPosition
	for _, c in body:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	order, seen = 0, Wallet.version
	table.clear(clocks)
	local bar = make("Frame", add({ BackgroundTransparency = 1, Size = UDim2.new(1, -14, 0, 44) }))
	for i, t in TABS do
		button({ Name = "Page" .. t[1], Text = t[2], FontFace = Ui.HEAD, TextSize = 20, BackgroundColor3 = if tab == t[1] then AMBER else LINE, TextColor3 = if tab == t[1] then INK else BONE, Position = UDim2.new((i - 1) / 3, 3, 0, 0), Size = UDim2.new(1 / 3, -6, 0, 40), ZIndex = 53, Parent = bar }, function()
			tab = t[1]
			if tab == "boards" then
				Net.Action:FireServer("Boards")
			end
			body.CanvasPosition = Vector2.zero
			C.build()
		end)
	end
	PAGE[tab]()
	for _, f in clocks do
		f()
	end
	body.CanvasPosition = at
end
function C.open(which: string?)
	tab = which or "rewards"
	body = C.window("Career", if compact then 800 else 860, 800)
	page = body
	if tab == "boards" then
		Net.Action:FireServer("Boards")
	end
	C.build()
end
function C.boards(lists)
	C.lists = lists
	if tab == "boards" then
		C.build()
	end
end

-- something has been reached: a banner in battle, a line in the menus
local ROMAN = { "I", "II", "III", "IV", "V" }
function C.reached(kind: string, a, b)
	local title, note
	if kind == "feat" then
		local f = Rules.FEAT[a]
		title, note = string.upper(f.name) .. " " .. ROMAN[b], "Achievement.  +" .. Wallet.comma(Rules.FEAT_PAY[b]) .. " credits"
		for _, it in Gear.ITEMS do
			if it.feat and it.feat[1] == a and it.feat[2] == b then
				note ..= " and the " .. (if it.kind == "charm" then "charm " else "effect ") .. it.name
			end
		end
	elseif kind == "mastery" then
		title, note = "MASTERY " .. b, a .. ".  +" .. Wallet.comma(Rules.masteryPay(b)) .. " credits"
	elseif kind == "login" then
		local p = Rules.prize(a)
		title, note = "DAY " .. a, "+" .. Wallet.comma(p.credits) .. " credits" .. (if p.xp > 0 then ", +" .. Wallet.comma(p.xp) .. " XP" else "")
	else
		local d, w = Rules.now(now())
		local m = Rules.pick(kind, if kind == "day" then d else w, me.UserId)[a]
		title, note = if kind == "day" then "MISSION DONE" else "CHALLENGE DONE", m.text .. ".  +" .. Wallet.comma(m.pay) .. " credits"
	end
	Hud.news(title, note)
	if C.notice then
		C.notice(title .. ":  " .. note)
	end
	Audio.ui("reward", 0.7, if kind == "mastery" then 1.25 else 1)
end

local acc = 0
function C.update(dt: number)
	if not page or not page.Parent then
		page = nil
		return
	end
	if Wallet.version ~= seen then
		C.build()
	end
	acc += dt
	if acc > 1 then
		acc = 0
		for _, f in clocks do
			f()
		end
	end
end
return C
