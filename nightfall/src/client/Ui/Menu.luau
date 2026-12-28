--!strict
-- The way in. The lay-by at three in the morning, a title, and a few words to press. The
-- same pages open one at a time at the desks in the lobby.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Goals = require(Shared.Config.Goals)
local Chapters = require(Shared.Config.Chapters)
local Lore = require(Shared.Config.Lore)
local State = require(Client.State)
local Feel = require(Client.Feel)
local Bodies = require(Client.World.Bodies)
local Kit = require(script.Parent.Kit)
local Panels = require(script.Parent.Panels)
local Shop = require(script.Parent.Shop)

local Menu = {}

local color = Kit.color
local V = Vector3.new
local root: any
local side: any
local page: any
local note: any
local now = "home"
local picked = 1
local challenges: { [string]: boolean } = {}
local firstButton: any
local visiting = false -- a page is open at a desk, without the rest of the menu
local pages: { [string]: (any) -> any } = {}

local function profile(): any
	return State.profile or { chapter = 1, resume = 1, evidence = {}, endings = {}, achievements = {}, owned = {}, best = {}, stats = {} }
end

local function count(set: any): number
	local n = 0
	for _ in set do
		n += 1
	end
	return n
end

local function clock(seconds: number): string
	return string.format("%d:%04.1f", seconds // 60, seconds % 60)
end

local noteAt = 0
local function tell(text: string)
	noteAt = os.clock()
	note.Text = text
	note.TextTransparency = 0
	local mine = noteAt
	task.delay(5, function()
		if noteAt == mine then
			Kit.fade(note, 0.6, { TextTransparency = 1 })
		end
	end)
end

local function myCrew(): any
	for _, crew in State.crews do
		if crew.mine then
			return crew
		end
	end
	return nil
end

local starting = false
local function start(chapter: number, with: any)
	if starting then
		return
	end
	starting = true
	local ok, went, why = pcall(function()
		return Net.request("Start"):InvokeServer(chapter, with)
	end)
	starting = false
	if not ok or not went then
		tell(if ok and why then why else "That didn't go through. Try again.")
	elseif visiting then
		Panels.close()
	end
end

-- Pages ------------------------------------------------------------------------------------------

function Menu.go(name: string)
	now = name
	Kit.clear(page)
	local fn: any = pages[name]
	page.Visible = fn ~= nil
	if fn ~= nil then
		local holder = Kit.box({ Name = name, Size = UDim2.fromScale(1, 1), Parent = page })
		local first = (fn :: any)(holder)
		Kit.focus(first)
	else
		Kit.focus(firstButton)
	end
end

local function heading(parent: any, text: string, under: string?): number
	Kit.text({ Text = text, TextSize = 28, Size = UDim2.new(1, 0, 0, 34), Parent = parent })
	if under then
		Kit.text({
			Text = under,
			TextSize = 16,
			TextColor3 = color.dim,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(0, 38),
			Size = UDim2.new(1, 0, 0, 22),
			Parent = parent,
		})
	end
	return if under then 70 else 46
end

local function listing(parent: any, y: number, bottom: number?): any
	return Kit.scroll(
		{ Name = "List", Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 1, -y - (bottom or 0)), Parent = parent },
		{ Kit.list(Enum.FillDirection.Vertical, 4), Kit.pad(14, 2) }
	)
end

function pages.chapters(parent)
	local me = profile()
	local y = heading(parent, "CHAPTERS")
	local bottom = 188
	local list = listing(parent, y, bottom)
	local first: any
	local open = Chapters.shiftOpen(Workspace:GetServerTimeNow() // 1)
	if picked ~= 7 and picked > me.chapter then
		picked = math.clamp(me.resume, 1, 6)
	end
	local all = table.clone(Chapters.list)
	table.insert(all, Chapters.shift)
	for i, info in all do
		local can = if info.id == 7 then open else info.id <= me.chapter
		local best = me.best[tostring(info.id)]
		local tint = if not can then color.line elseif info.id == picked then color.amber else color.bone
		local row = Kit.button({
			Name = `Chapter{info.id}`,
			Text = `{if info.id == 7 then "*" else tostring(info.id)}   {if can or info.id == 7 then info.name else "- - -"}`,
			TextSize = 21,
			TextColor3 = tint,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, -8, 0, 40),
			LayoutOrder = i,
			Parent = list,
		}, function()
			if can then
				picked = info.id
				Menu.go("chapters")
			elseif info.id == 7 then
				tell("The Night Shift opens Friday to Sunday, all through October, and 1 to 9 November.")
			else
				tell("You haven't got that far.")
			end
		end, {
			Kit.text({
				Text = if best then clock(best) else "",
				Font = Kit.mono,
				TextSize = 14,
				TextColor3 = color.dim,
				TextXAlignment = Enum.TextXAlignment.Right,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Size = UDim2.new(0, 90, 1, 0),
			}),
		})
		if info.id == picked then
			first = row
		end
	end
	-- The one that's chosen, how it'll be played, and go.
	local info = Chapters.of(picked)
	local foot = Kit.box({ Name = "Foot", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, bottom - 8), Parent = parent }, { Kit.rule({}) })
	Kit.text({ Text = info.about, TextSize = 17, TextColor3 = color.dim, TextWrapped = true, Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 40), Parent = foot })
	local about =
		Kit.text({ Text = "Optional challenges:", TextSize = 15, TextColor3 = color.dim, TextWrapped = true, Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 0, 34), Parent = foot })
	for i, item in Goals.challenges do
		local button
		button = Kit.button({
			Name = item.id,
			Text = item.name,
			TextSize = 16,
			Boxed = true,
			BackgroundColor3 = if challenges[item.id] then color.red else color.panel,
			Position = UDim2.new((i - 1) / 4, 0, 0, 84),
			Size = UDim2.new(0.25, -8, 0, 40),
			Parent = foot,
		}, function()
			challenges[item.id] = not challenges[item.id] or nil :: any
			button.BackgroundColor3 = if challenges[item.id] then color.red else color.panel
			about.Text = item.about
		end)
	end
	Kit.button({
		Name = "Go",
		Text = "Go down",
		TextSize = 24,
		TextColor3 = color.amber,
		Boxed = true,
		Position = UDim2.fromOffset(0, 132),
		Size = UDim2.new(1, -8, 0, 46),
		Parent = foot,
	}, function()
		start(picked, challenges)
	end)
	return first
end

function pages.crew(parent)
	local mine = myCrew()
	local y = heading(parent, "CREW", "Up to four. Friends can drop in at any time.")
	local list = listing(parent, y, 58)
	local n = 0
	local function add(item: any)
		n += 1
		item.LayoutOrder = n
		item.Parent = list
	end
	local function join(id: number)
		local ok, went, why = pcall(function()
			return Net.request("JoinCrew"):InvokeServer(id)
		end)
		if not ok or not went then
			tell(if ok and why then why else "That didn't go through. Try again.")
		end
	end
	if #State.crews == 0 then
		add(Kit.text({ Text = "Nobody has started one yet.", TextSize = 19, TextColor3 = color.dim, Size = UDim2.new(1, 0, 0, 40) }))
	end
	local first: any
	for _, crew in State.crews do
		local where = if crew.running then `in {Chapters.of(crew.chapter).name}` else "in the lobby"
		local row = Kit.box({ Name = `Crew{crew.id}`, Size = UDim2.new(1, -8, 0, 62) }, {
			Kit.text({
				Text = `{crew.leader}'s crew, {where}`,
				TextSize = 19,
				TextColor3 = if crew.mine then color.amber else color.bone,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Position = UDim2.fromOffset(0, 4),
				Size = UDim2.new(1, -120, 0, 26),
			}),
			Kit.text({
				Text = table.concat(crew.names, ", "),
				Font = Kit.mono,
				TextSize = 13,
				TextColor3 = color.dim,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Position = UDim2.fromOffset(0, 32),
				Size = UDim2.new(1, -120, 0, 20),
			}),
			Kit.rule({ Position = UDim2.new(0, 0, 1, -1) }),
		})
		if not crew.mine then
			local shut = crew.private and not (crew.known and crew.running)
			local button = Kit.button({
				Name = "Join",
				Text = if crew.full then "Full" elseif shut then "Private" elseif crew.known and crew.running then "Go back" else "Join",
				TextSize = 19,
				TextColor3 = if crew.full or shut then color.line else nil,
				TextXAlignment = Enum.TextXAlignment.Center,
				Boxed = true,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.fromScale(1, 0.5),
				Size = UDim2.fromOffset(106, 44),
				Parent = row,
			}, function()
				join(crew.id)
			end)
			first = first or button
		end
		add(row)
	end
	local foot = Kit.box({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 48), Parent = parent }, { Kit.list(Enum.FillDirection.Horizontal, 10) })
	local other = Kit.button({ Name = "Mine", Text = if mine then "Leave my crew" else "Start a crew", TextSize = 19, Boxed = true, Size = UDim2.fromOffset(190, 46), Parent = foot }, function()
		if mine then
			Net.request("LeaveCrew"):InvokeServer()
		else
			join(0)
		end
	end)
	Kit.button({ Name = "Invite", Text = "Invite friends", TextSize = 19, Boxed = true, Size = UDim2.fromOffset(190, 46), Parent = foot }, function()
		local ok, can = pcall(function()
			return SocialService:CanSendGameInviteAsync(Players.LocalPlayer)
		end)
		if ok and can then
			pcall(function()
				SocialService:PromptGameInvite(Players.LocalPlayer)
			end)
		else
			tell("Roblox won't let this account send invites from here.")
		end
	end)
	return first or other
end

function pages.evidence(parent)
	heading(parent, "EVIDENCE")
	local desk = visiting
	local holder = Kit.box({ Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 1, -46), Parent = parent })
	return Panels.evidence(holder, function()
		if desk then
			Menu.visit("evidence")
		else
			Menu.go("evidence")
		end
	end)
end

function pages.settings(parent)
	heading(parent, "SETTINGS")
	local holder = Kit.box({ Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 1, -46), Parent = parent })
	return Panels.settings(holder)
end

function pages.shop(parent)
	heading(parent, "SCREAMERS AND PROP GUNS")
	local holder = Kit.box({ Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 1, -42), Parent = parent })
	return Shop.page(holder, tell)
end

local tab = "Endings"
local boardOf = 1
function pages.records(parent)
	local me = profile()
	heading(parent, "RECORDS")
	local tabs = Kit.box({ Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 0, 42), Parent = parent }, { Kit.list(Enum.FillDirection.Horizontal, 26, nil, Enum.VerticalAlignment.Center) })
	local first: any
	for i, name in { "Endings", "Achievements", "Keepsakes", "Best times" } do
		local button = Kit.button({
			Name = name,
			Text = name,
			TextSize = 19,
			TextColor3 = if tab == name then color.amber else color.dim,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 40),
			LayoutOrder = i,
			Parent = tabs,
		}, function()
			tab = name
			Menu.go("records")
		end)
		if tab == name then
			first = button
		end
	end
	local list = listing(parent, 92)
	local n = 0
	local function row(title: string, under: string, done: boolean, right: string?): any
		n += 1
		local box = Kit.box({ Size = UDim2.new(1, -8, 0, 56), LayoutOrder = n, Parent = list }, {
			Kit.box({ BackgroundColor3 = if done then color.amber else color.line, Position = UDim2.fromOffset(-14, 8), Size = UDim2.new(0, 2, 1, -16) }),
			Kit.text({
				Text = title,
				TextSize = 20,
				TextColor3 = if done then color.bone else color.dim,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Position = UDim2.fromOffset(0, 4),
				Size = UDim2.new(1, -130, 0, 26),
			}),
			Kit.text({ Text = under, TextSize = 15, TextColor3 = color.dim, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(0, 31), Size = UDim2.new(1, -130, 0, 20) }),
			Kit.text({
				Text = right or "",
				Font = Kit.mono,
				TextSize = 15,
				TextColor3 = color.dim,
				TextXAlignment = Enum.TextXAlignment.Right,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Size = UDim2.new(0, 120, 1, 0),
			}),
		})
		return box
	end
	if tab == "Endings" then
		for i, item in Goals.endings do
			local done = me.endings[item.id] == true
			row(if done then item.name else "- - -", item.hint, done, `{i} of {#Goals.endings}`)
		end
	elseif tab == "Achievements" then
		for _, item in Goals.achievements do
			local done = me.achievements[item.id] == true
			local secret = (item :: any).hidden and not done
			row(if secret then "- - -" else item.name, if secret then "Nobody's telling." else item.about, done, Goals.cosmeticById[item.reward].name)
		end
	elseif tab == "Keepsakes" then
		row("Torch beams and name tags", "Earned, never sold. None of them make you any harder to catch.", false)
		for _, item: any in Goals.cosmetics do
			local has = me.owned[item.id] == true
			local worn = me.beam == item.id or me.badge == item.id
			local from = ""
			for _, goal in Goals.achievements do
				if goal.reward == item.id then
					from = if (goal :: any).hidden and not has then "Nobody's telling." else goal.about
				end
			end
			local box = row(item.name, if item.kind == "beam" then `Torch beam. {from}` else `Name tag. {from}`, has)
			if item.color then
				Kit.box({ BackgroundColor3 = item.color, BackgroundTransparency = if has then 0 else 0.7, Position = UDim2.fromOffset(-14, 8), Size = UDim2.new(0, 6, 1, -16), Parent = box })
			end
			if has then
				Kit.button({
					Name = `Use{item.id}`,
					Text = if worn then "In use" else "Use",
					TextSize = 18,
					TextColor3 = if worn then color.amber else nil,
					TextXAlignment = Enum.TextXAlignment.Center,
					Boxed = true,
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.fromScale(1, 0.5),
					Size = UDim2.fromOffset(100, 44),
					Parent = box,
				}, function()
					Net.request("Equip"):InvokeServer(item.id)
				end)
			end
		end
	else
		local pick = Kit.box({ Size = UDim2.new(1, -8, 0, 46), LayoutOrder = 0, Parent = list }, { Kit.list(Enum.FillDirection.Horizontal, 8) })
		for i = 1, 7 do
			Kit.button({
				Name = `Board{i}`,
				Text = if i == 7 then "*" else tostring(i),
				Font = Kit.mono,
				TextSize = 18,
				TextColor3 = if boardOf == i then color.amber else nil,
				Boxed = true,
				Size = UDim2.fromOffset(54, 44),
				LayoutOrder = i,
				Parent = pick,
			}, function()
				boardOf = i
				Menu.go("records")
			end)
		end
		local info = Chapters.of(boardOf)
		local best = me.best[tostring(boardOf)]
		row(info.name, `Par {clock(info.par)}`, best ~= nil and best <= info.par, if best then `you {clock(best)}` else "")
		local wait = row("Asking...", "", false)
		local which = boardOf
		task.spawn(function()
			local ok, rows = pcall(function()
				return Net.request("Board"):InvokeServer(which)
			end)
			if now ~= "records" or tab ~= "Best times" or boardOf ~= which or not wait.Parent then
				return
			end
			wait:Destroy()
			if not ok or type(rows) ~= "table" or #rows == 0 then
				row("No times yet", "Finish it from the start and yours could be the first.", false)
				return
			end
			for i, item in rows do
				row(`{i}   {item.name}`, "", i == 1, clock(item.ms / 1000))
			end
		end)
	end
	return first
end

-- The first page ----------------------------------------------------------------------------------------

local buttons: { [string]: any } = {}

local function draw()
	local me = profile()
	local mine = myCrew()
	local begun = me.chapter > 1 or count(me.evidence) > 0
	if buttons.Continue then
		buttons.Continue.Visible = begun
		buttons.Continue.Text = `Continue   {Chapters.of(math.clamp(me.resume, 1, 6)).name}`
	end
	if buttons.New then
		buttons.New.Text = if begun then "From the beginning" else "Begin"
	end
	if buttons.Crew then
		buttons.Crew.Text = if mine and #mine.names > 1 then `Crew   {#mine.names}` else "Crew"
	end
	if buttons.Evidence then
		buttons.Evidence.Text = `Evidence   {count(me.evidence)} / {#Lore.list}`
	end
	firstButton = buttons.Lobby
end

-- Behind it all --------------------------------------------------------------------------------------------

local SHOTS = {
	{ V(7, 4.6, 17), V(12, 4.2, 14), V(41, 7.4, -1), 15 },
	{ V(9, 4, 13), V(6, 4.4, 9), V(-13, 3.6, -10), 16 },
	{ V(-17, 3, -14), V(-19, 3.6, -20), V(-24, 5, -44), 14 },
	{ V(9, 4.4, -14), V(6, 3.6, -15), V(5, 1, -2), 13 },
	{ V(-12, 4.4, 26), V(-4, 4.8, 27), V(20, 3, 22), 16 },
} :: { { any } }

local figure: any = nil
local function behind(t: number): (CFrame, number)
	local total = 0
	for _, shot in SHOTS do
		total += shot[4]
	end
	local at = t % total
	local which = 1
	for i, shot in SHOTS do
		if at < shot[4] then
			which = i
			break
		end
		at -= shot[4]
	end
	local shot = SHOTS[which]
	-- Behind the gate, on the second time round, there is somebody.
	local there = which == 3 and t > total
	if there and not figure then
		figure = Bodies.make("watcher")
		figure:step(0, CFrame.lookAt(V(-24, 0, -56 + math.min(8, t / total * 2)), V(-18, 0, -14)), true)
	elseif not there and figure then
		figure:destroy()
		figure = nil
	end
	local k = at / shot[4]
	return CFrame.lookAt(shot[1]:Lerp(shot[2], k), shot[3]) * CFrame.Angles(math.sin(t * 0.7) * 0.003, math.sin(t * 0.5) * 0.004, 0), 60
end

function Menu.show(on: boolean)
	root.Visible = on
	if on then
		Feel.take("menu", behind)
		Menu.go("home")
		draw()
	else
		Feel.take("menu", nil)
		if figure then
			figure:destroy()
			figure = nil
		end
		Kit.focus(nil)
	end
end

local function sheet(parent: any, clear: number): any
	return Kit.box(
		{ Name = "Page", BackgroundColor3 = color.black, BackgroundTransparency = clear, Visible = false, Parent = parent },
		{ Kit.pad(24, 18), Kit.stroke(), Kit.new("UISizeConstraint", { MaxSize = Vector2.new(760, 660) }) }
	)
end

local function slip(parent: any): any
	return Kit.over({
		Name = "Note",
		Text = "",
		TextSize = 19,
		TextColor3 = color.amber,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(0.6, 0, 0, 46),
		ZIndex = 5,
		Parent = parent,
	})
end

-- One page on its own, for the desks in the lobby. Uses the menu's page if that's open.
function Menu.visit(name: string)
	if State.menu then
		Menu.go(name)
		return
	end
	local homePage, homeNote = page, note
	local panel = Panels.begin("desk", 0.35, function()
		page, note = homePage, homeNote
		visiting = false
		now = "home"
	end)
	visiting = true
	page, note = sheet(panel, 0.06), slip(panel)
	page.AnchorPoint = Vector2.new(0.5, 0)
	page.Position, page.Size = UDim2.new(0.5, 0, 0, 14), UDim2.new(0.86, 0, 1, -84)
	note.Position = UDim2.new(0.5, 0, 1, -66)
	Panels.leave(panel)
	Menu.go(name)
end

function Menu.start()
	root = (Kit.screen("Menu", 5))
	root.Visible = false
	-- Darker on the left, where the words are. It also lets go of the mouse.
	Kit.new("TextButton", {
		Name = "Mouse",
		Text = "",
		Modal = true,
		Selectable = false,
		AutoButtonColor = false,
		BorderSizePixel = 0,
		BackgroundColor3 = Color3.new(),
		BackgroundTransparency = 0,
		Position = UDim2.new(0, -200, 0, -200),
		Size = UDim2.new(1, 400, 1, 400),
		Parent = root,
	}, {
		Kit.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.36, 0.62), NumberSequenceKeypoint.new(1, 0.98) }) }),
	})
	side = Kit.box({ Name = "Side", Position = UDim2.fromOffset(56, 20), Size = UDim2.new(0, 330, 1, -30), Parent = root })
	Kit.text({ Text = "NIGHTFALL", TextSize = 54, Size = UDim2.new(1, 0, 0, 56), Parent = side })
	local place =
		Kit.text({ Text = "BLACKWATER STATION, 1997", Font = Kit.mono, TextSize = 14, TextColor3 = color.dim, Position = UDim2.fromOffset(3, 58), Size = UDim2.new(1, 0, 0, 20), Parent = side })
	local column = Kit.box({ Name = "Column", Position = UDim2.fromOffset(4, 92), Size = UDim2.new(1, 0, 1, -92), Parent = side }, { Kit.list(Enum.FillDirection.Vertical, 1) })
	-- A phone on its side has no room for the address as well.
	local function fit()
		local short = Workspace.CurrentCamera.ViewportSize.Y / Kit.scaleNow() < 580
		place.Visible = not short
		column.Position = UDim2.fromOffset(4, if short then 60 else 92)
		column.Size = UDim2.new(1, 0, 1, if short then -60 else -92)
	end
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
	local function item(key: string, words: string, order: number, press: () -> ())
		buttons[key] = Kit.button({
			Name = key,
			Text = words,
			TextSize = 23,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Size = UDim2.new(1, 0, 0, 42),
			LayoutOrder = order,
			Parent = column,
		}, press)
	end
	local function open(name: string): () -> ()
		return function()
			Menu.go(if now == name then "home" else name)
		end
	end
	item("Lobby", "Enter the lobby", 0, function()
		State.set("menu", false)
	end)
	item("Continue", "Continue", 1, function()
		start(math.clamp(profile().resume, 1, 6), {})
	end)
	item("New", "Begin", 2, function()
		start(1, {})
	end)
	item("Chapters", "Chapters", 3, open("chapters"))
	item("Crew", "Crew", 4, open("crew"))
	item("Evidence", "Evidence", 5, open("evidence"))
	item("Records", "Records", 6, open("records"))
	item("Shop", "Scare your friends", 7, open("shop"))
	item("Settings", "Settings", 8, open("settings"))
	page = sheet(root, 0.18)
	page.Position, page.Size = UDim2.fromOffset(420, 22), UDim2.new(1, -450, 1, -44)
	note = slip(root)
	Panels.kinds.desk = Menu.visit
	State.changed:connect(function(what: string)
		if what == "menu" then
			Menu.show(State.menu)
		elseif what == "held" and State.menu then
			root.Visible = not State.held -- nothing in the way of a face
		elseif what == "profile" then
			draw()
			if (State.menu and State.panel == nil or visiting) and (now == "records" or now == "evidence" or now == "shop") then
				Menu.go(now)
			end
		elseif what == "crews" then
			draw()
			if (State.menu or visiting) and now == "crew" then
				Menu.go("crew")
			end
		end
	end)
	UserInputService.InputBegan:Connect(function(input)
		if State.menu and State.panel == nil and input.KeyCode == Enum.KeyCode.ButtonB and now ~= "home" then
			Menu.go("home")
		end
	end)
end

return Menu
