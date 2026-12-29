--!nonstrict
-- The fusion laboratory: creature + creature = exactly this one. The result, what it costs and
-- what is still missing are always shown before anybody can confirm.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = ReplicatedStorage.Config
local CreatureConfig = require(Config.CreatureConfig)
local EconomyConfig = require(Config.EconomyConfig)
local FusionConfig = require(Config.FusionConfig)
local EventConfig = require(Config.EventConfig)
local MutationConfig = require(Config.MutationConfig)
local client = script.Parent.Parent
local Audio = require(client.Audio)
local Preview = require(client.Preview)
local State = require(client.State)
local Ui = require(client.Ui)
local Card = require(script.Parent.Card)
local M: any = { note = nil, extra = nil }
local at, make = Ui.at, Ui.make
local MID = Enum.TextXAlignment.Center
local T = Ui.touch

local gui, stage = Ui.screen("FusionUI", 30)
gui.Enabled = false
local function k(phone: number, pc: number): number
	return if T then phone else pc
end
local W, H = k(1096, 1236), k(500, 690)
-- the room: dark violet with slowly turning rays behind the result
make("TextButton", { Name = "Back", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(26, 16, 62), BackgroundTransparency = 0.06, Parent = stage })
local root = make("Frame", { Name = "Lab", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(W, H), Parent = stage })
Ui.text({ Text = "FUSION LAB", FontFace = Ui.HEAD, TextSize = k(38, 46), TextColor3 = Ui.YELLOW, Position = at(4, 0), Size = at(300, 48), Parent = root })
local hint = Ui.text({ Name = "Hint", Text = "", TextSize = k(17, 20), TextColor3 = Ui.DIM, Position = at(k(236, 290), 2), Size = at(620, 44), Parent = root })

local TOP, ROW = k(54, 64), k(272, 440)
local POD, OUT = k(186, 224), k(252, 310)
local PLUS, EQ, GAP = k(40, 48), k(44, 54), 14
local INFO = W - POD * 2 - PLUS - EQ - OUT - GAP
local CLEAR = Color3.fromRGB(120, 236, 255)

-- a glass pod with a picture and a name plate
local function pod(x: number, w: number, color: Color3)
	local f = Ui.frame({ Position = at(x, TOP), Size = at(w, ROW), BackgroundColor3 = color:Lerp(Ui.DEEP, 0.35), ClipsDescendants = true, Parent = root }, 26, 5)
	Ui.frame({ Position = at(10, 10), Size = at(w - 20, ROW - 64), BackgroundColor3 = color:Lerp(Ui.WHITE, 0.5), BackgroundTransparency = 0.1, Parent = f }, 18)
	return f
end
local xB, xOut = POD + PLUS, POD * 2 + PLUS + EQ
local pods = {}
for i, q in { { 0, Ui.PINK }, { xB, Ui.BLUE } } do
	local f = pod(q[1], POD, q[2])
	f.Name = if i == 1 then "PodA" else "PodB"
	local v = Preview.new({ Position = at(6, 10), Size = at(POD - 12, ROW - 66), ZIndex = 2, Parent = f }, { alive = true, yaw = if i == 1 then -24 else 24 })
	local mark = Ui.text({ Name = "Mark", Text = "?", FontFace = Ui.HEAD, TextSize = 90, TextColor3 = q[2], TextXAlignment = MID, Position = at(0, 10), Size = at(POD, ROW - 70), ZIndex = 2, Parent = f })
	local name = Ui.text({ Name = "Name", Text = "", FontFace = Ui.HEAD, TextSize = k(20, 23), TextXAlignment = MID, Position = at(0, ROW - 50), Size = at(POD, 44), Parent = f })
	local shine = Ui.frame({ Position = at(20, 24), Size = at(12, ROW - 130), BackgroundColor3 = Ui.WHITE, BackgroundTransparency = 0.55, ZIndex = 3, Parent = f }, 6)
	pods[i] = { frame = f, x = q[1], view = v, mark = mark, name = name, uid = nil }
	Ui.button({ Name = "Take", Position = at(POD - 46, 16), Size = at(34, 34), TextSize = 16, ZIndex = 6, Visible = false, Parent = f }, "X", Ui.RED, function()
		pods[i].uid = nil
		M.show()
	end)
	_ = shine
end
local plus = Ui.text({ Text = "+", FontFace = Ui.HEAD, TextSize = 60, TextColor3 = Ui.YELLOW, TextXAlignment = MID, Position = at(POD, TOP), Size = at(PLUS, ROW - 30), Parent = root })
local equals = Ui.text({ Text = "=", FontFace = Ui.HEAD, TextSize = 60, TextColor3 = Ui.YELLOW, TextXAlignment = MID, Position = at(xOut - EQ, TOP), Size = at(EQ, ROW - 30), Parent = root })

local out = pod(xOut, OUT, Ui.SOFT)
out.Name = "Result"
local rays = make("Frame", { Name = "Rays", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = at(OUT / 2, (ROW - 50) / 2), Size = at(10, 10), Parent = out })
local ray = {}
for i = 1, 6 do
	ray[i] = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(26, ROW * 1.7), Rotation = i * 30, BackgroundColor3 = Ui.WHITE, BackgroundTransparency = 0.72, Parent = rays })
end
local outView = Preview.new({ Position = at(4, 6), Size = at(OUT - 8, ROW - 60), ZIndex = 3, Parent = out }, { alive = true, sway = 34, yaw = 0 })
local outMark = Ui.text({ Name = "Mark", Text = "?", FontFace = Ui.HEAD, TextSize = 130, TextXAlignment = MID, Position = at(0, 0), Size = at(OUT, ROW - 50), ZIndex = 3, Parent = out })
local outName = Ui.text({ Name = "Name", Text = "", FontFace = Ui.HEAD, TextSize = k(25, 31), TextXAlignment = MID, Position = at(0, ROW - 51), Size = at(OUT, 44), ZIndex = 4, Parent = out })
local outNew, newChip = Ui.chip(out, 12, 14, 108, "NEW RECIPE", Ui.RED, 14)
newChip.ZIndex = 6
_ = outNew

-- facts and price
local info = Ui.frame({ Name = "Info", Position = at(W - INFO, TOP), Size = at(INFO, ROW), BackgroundColor3 = Ui.DEEP, Parent = root }, 22, 4)
local rarity, rarityChip = Ui.chip(info, 14, 14, 112, "", Ui.BLUE, 16)
local earn = Ui.text({ Name = "Earn", Text = "", TextSize = 18, TextColor3 = Ui.YELLOW, Position = at(138, 14), Size = at(INFO - 150, 27), Parent = info })
local story = Ui.text({ Name = "Story", Text = "", TextSize = k(16, 18), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = at(14, 50), Size = at(INFO - 28, k(40, 64)), Parent = info })
local needs = {}
for i = 1, 5 do
	local f = make("Frame", { Name = "Need" .. i, BackgroundTransparency = 1, Position = at(14, k(94, 128) + (i - 1) * k(23, 32)), Size = at(INFO - 28, k(22, 30)), Parent = info })
	local dot = Ui.frame({ Position = at(0, k(4, 7)), Size = at(14, 14), BackgroundColor3 = Ui.GREEN, Parent = f }, 7, 2)
	local a = Ui.text({ Name = "What", Text = "", TextSize = k(16, 18), Position = at(24, 0), Size = UDim2.new(1, -24, 1, 0), Parent = f })
	local b = Ui.text({ Name = "Have", Text = "", TextSize = k(16, 18), TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromScale(1, 1), Parent = f })
	needs[i] = { frame = f, dot = dot, what = a, have = b }
end
local go = Ui.button({ Name = "Go", Position = at(12, ROW - k(58, 72)), Size = at(INFO - 24, k(48, 60)), TextSize = k(24, 30), Parent = info }, "FUSE!", Ui.PINK, function()
	M.confirm()
end)

-- the creatures to choose from
local strip = Ui.scroll({ Name = "Strip", Position = at(0, TOP + ROW + 14), Size = at(W, H - TOP - ROW - 14), ScrollingDirection = Enum.ScrollingDirection.X, Parent = root })
local none = Ui.text({ Text = "You have no creatures yet. Visit Meme Meadows first!", TextSize = 22, TextColor3 = Ui.DIM, TextXAlignment = MID, Size = UDim2.new(1, 0, 0, 100), Parent = strip })

-- the question before it happens
local ask = Ui.frame({ Name = "Confirm", Visible = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(560, 270), BackgroundColor3 = Ui.PANEL, ZIndex = 40, Active = true, Parent = stage }, 24, 5)
Ui.text({ Text = "ARE YOU SURE?", FontFace = Ui.HEAD, TextSize = 36, TextColor3 = Ui.YELLOW, TextXAlignment = MID, Position = at(0, 18), Size = at(560, 40), Parent = ask })
local askText = Ui.text({ Name = "Text", Text = "", TextSize = 20, TextWrapped = true, TextXAlignment = MID, TextYAlignment = Enum.TextYAlignment.Top, Position = at(30, 70), Size = at(500, 110), Parent = ask })
local flash = make("Frame", { Name = "Flash", BackgroundColor3 = Ui.WHITE, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 60, Visible = false, Parent = stage })

local working = false
local recipe
local function lacks(r): string? -- the first thing that is missing, in words
	if State.get("Level") < r.RequiredLevel then
		return "You need level " .. r.RequiredLevel .. "."
	end
	for m, n in r.RequiredMaterials do
		if State.get(m) < n then
			return "You need " .. (n - State.get(m)) .. " more " .. EconomyConfig.MATERIAL[m].Name .. "."
		end
	end
	if State.get("Coins") < EventConfig.cost(r) then
		return "You need " .. State.short(EventConfig.cost(r) - State.get("Coins")) .. " more Meme Coins."
	end
	return nil
end
local function need(i: number, what: string, have: number, want: number, prefix: string?)
	local q = needs[i]
	q.frame.Visible = true
	q.what.Text = what
	q.have.Text = (prefix or "") .. State.short(have) .. " / " .. State.short(want)
	local ok = have >= want
	q.dot.BackgroundColor3 = if ok then Ui.GREEN else Ui.RED
	q.have.TextColor3 = if ok then Ui.GREEN else Ui.RED
end

local cards = {}
function M.show()
	local d = State.data
	if not (d and gui.Enabled) or working then
		return
	end
	-- whoever has gone from the bag also leaves the pod
	for i, p in pods do
		local c = p.uid and d.creatures[p.uid]
		if not c or c.lock then
			p.uid, c = nil, nil
		end
		p.view.set(c and c.id, false, c and c.skin)
		p.view.frame.Position, p.view.frame.Visible = at(6, 10), true
		p.mark.Visible, p.frame.Take.Visible = c == nil, c ~= nil
		p.name.Text = if c then CreatureConfig[c.id].Name else "Pick one"
		_ = i
	end
	local a, b = pods[1].uid and d.creatures[pods[1].uid], pods[2].uid and d.creatures[pods[2].uid]
	recipe = if a and b then FusionConfig.find(a.id, b.id) else nil
	local one = a or b
	hint.Text = if recipe then "This is exactly what you will get." elseif a and b then "These two do not mix. Try a creature marked MATCH." elseif one then "Now pick a partner marked MATCH." else "Pick two creatures. You always see the result first."
	outMark.Visible = recipe == nil
	outMark.Text = if a and b then "X" else "?"
	outMark.TextColor3 = if a and b then Ui.RED else Ui.WHITE
	local skin = if recipe then MutationConfig.keep(a.skin, b.skin) else nil
	outView.set(recipe and recipe.OutputCreature, false, skin)
	info.Visible = recipe ~= nil
	rays.Visible = recipe ~= nil
	newChip.Visible = recipe ~= nil and not d.recipes[recipe.RecipeId]
	if recipe then
		local o = CreatureConfig[recipe.OutputCreature]
		local color = CreatureConfig.COLOR[o.Rarity]
		outName.Text = o.Name
		out.BackgroundColor3 = color
		for _, r in ray do
			r.BackgroundColor3 = color:Lerp(Ui.WHITE, 0.3)
		end
		rarity.Text, rarityChip.BackgroundColor3 = o.Rarity, color
		earn.Text = "+" .. o.Coins .. " coins/s"
		if skin then
			earn.Text ..= "   " .. MutationConfig[skin].Name .. " finish!"
		end
		story.Text = recipe.ResultDescription .. " " .. (if T then "" else o.Personality .. ". ")
		for _, q in needs do
			q.frame.Visible = false
		end
		need(1, "Level", State.get("Level"), recipe.RequiredLevel)
		need(2, if EventConfig.cost(recipe) < recipe.CoinCost then "Coins (HALF!)" else "Meme Coins", State.get("Coins"), EventConfig.cost(recipe))
		local i = 2
		for _, m in EconomyConfig.MATERIALS do
			if recipe.RequiredMaterials[m] then
				i += 1
				need(i, EconomyConfig.MATERIAL[m].Name, State.get(m), recipe.RequiredMaterials[m])
			end
		end
		Ui.setButton(go, "FUSE!", if lacks(recipe) then Ui.GREY else Ui.PINK)
	else
		outName.Text = if a and b then "No match" else "???"
		out.BackgroundColor3 = Ui.SOFT
	end
	-- partners first, then everything that has a partner at all
	local list = State.bag()
	local match = {}
	if one and not (a and b) then
		for _, r in FusionConfig.PARTNERS[one.id] or {} do
			match[FusionConfig.partner(r, one.id)] = true
		end
	end
	local function rank(c): number
		if c.uid == pods[1].uid or c.uid == pods[2].uid then
			return 0
		elseif c.lock or not FusionConfig.PARTNERS[c.id] then
			return 3
		end
		return if match[c.id] then 1 else 2
	end
	for i, c in list do
		c.rank, c.i = rank(c), i
	end
	table.sort(list, function(p, q)
		return p.rank < q.rank or (p.rank == q.rank and p.i < q.i)
	end)
	for _, c in cards do
		c:Destroy()
	end
	cards = {}
	for i, c in list do
		local chosen = c.rank == 0
		table.insert(cards, Card.new(strip, 6 + (i - 1) * (Card.W + 9), 8, c.id, {
			skin = c.skin,
			badge = if match[c.id] and not chosen and not c.lock then "MATCH" elseif c.spot then "PARK" else nil,
			badgeColor = if match[c.id] then Ui.GREEN else Ui.BLUE,
			picked = chosen,
			lock = c.lock,
			dim = c.rank == 3 or (one ~= nil and not (a and b) and c.rank == 2),
		}, function()
			M.pick(c.uid)
		end))
	end
	none.Visible = #list == 0
	strip.CanvasSize = at(#list * (Card.W + 9) + 12, 0)
end
function M.pick(uid: string)
	local c = State.data.creatures[uid]
	if working or not c then
		return
	end
	if c.lock then
		M.note("It is locked. Unlock it in your bag first.", Ui.RED)
		return
	end
	if pods[1].uid == uid then
		pods[1].uid = nil
	elseif pods[2].uid == uid then
		pods[2].uid = nil
	elseif not FusionConfig.PARTNERS[c.id] then
		M.note("This one cannot be fused any further yet.", Ui.RED)
		return
	elseif not pods[1].uid then
		pods[1].uid = uid
	else
		pods[2].uid = uid
	end
	Audio.play("pop")
	strip.CanvasPosition = Vector2.zero
	M.show()
end

-- the big moment --------------------------------------------------------------------------------------
local function celebrate(res)
	local id = res.id
	local o = CreatureConfig[id]
	local color = CreatureConfig.COLOR[o.Rarity]
	local f = make("TextButton", { Name = "Won", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = color:Lerp(Ui.INK, 0.62), ZIndex = 50, ClipsDescendants = true, Parent = stage })
	local sun = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = at(10, 10), Parent = f })
	for i = 1, 9 do
		make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(74, 2200), Rotation = i * 20, BackgroundColor3 = color, BackgroundTransparency = 0.6, Parent = sun })
	end
	local v = Preview.new({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, k(-24, -40)), Size = at(k(700, 1000), k(440, 640)), ZIndex = 51, Parent = f }, { alive = true, sway = 38, yaw = 0, zoom = 1.35 })
	v.set(id, false, res.skin)
	v.nextAct = 1.6
	Ui.text({ Text = if res.new then "NEW CREATURE!" else "FUSION COMPLETE!", FontFace = Ui.HEAD, TextSize = k(40, 54), TextColor3 = Ui.YELLOW, TextXAlignment = MID, Position = UDim2.new(0, 0, 0, k(18, 34)), Size = UDim2.new(1, 0, 0, 60), ZIndex = 52, Parent = f })
	Ui.text({ Text = MutationConfig.title(o.Name, res.skin), FontFace = Ui.HEAD, TextSize = k(48, 66), TextXAlignment = MID, Position = UDim2.new(0, 0, 1, k(-160, -214)), Size = UDim2.new(1, 0, 0, 66), ZIndex = 52, Parent = f })
	Ui.text({ Text = o.Rarity .. "  •  +" .. o.Coins .. " coins/s  •  +" .. res.xp .. " XP", TextSize = k(20, 24), TextColor3 = color:Lerp(Ui.WHITE, 0.4), TextXAlignment = MID, Position = UDim2.new(0, 0, 1, k(-100, -142)), Size = UDim2.new(1, 0, 0, 28), ZIndex = 52, Parent = f, outline = true })
	local function shut()
		f:Destroy()
	end
	Ui.button({ Name = "ToPark", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0.5, -8, 1, k(-16, -36)), Size = at(210, 50), TextSize = 20, ZIndex = 53, Parent = f }, "PUT IN PARK", Ui.GREEN, function()
		local ok, why = State.ask("Place", res.uid)
		M.note(if ok then "It moved into your park!" else why, if ok then Ui.GREEN else Ui.RED)
		if ok then
			shut()
		end
	end)
	Ui.button({ Name = "Done", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.5, 8, 1, k(-16, -36)), Size = at(210, 50), TextSize = 20, ZIndex = 53, Parent = f }, "AWESOME!", Ui.PINK, shut)
	local t = 0
	while f.Parent do
		local dt = RunService.Heartbeat:Wait()
		t += dt
		sun.Rotation = t * 14
	end
end

function M.fuse()
	local r = recipe
	if working or not r or not pods[1].uid or not pods[2].uid then
		return
	end
	working = true
	ask.Visible = false
	-- one number per fusion: if the answer gets lost, the same number asks again and nothing happens twice
	local nonce = HttpService:GenerateGUID(false)
	local a, b = pods[1].uid, pods[2].uid
	local ok, res, done = false, "No answer from the machine.", false
	task.spawn(function()
		for _ = 1, 3 do
			ok, res = State.ask("Fuse", a, b, r.RecipeId, nonce)
			if ok or res ~= "No connection. Please try again." then
				break
			end
			task.wait(1)
		end
		done = true
	end)
	Audio.play("charge")
	pods[1].view.act()
	pods[2].view.act()
	local t = 0
	while t < 1.5 or not done do -- they shake until the server has said yes
		local dt = RunService.Heartbeat:Wait()
		t += dt
		local s = math.min(1, t) * 9
		for i, p in pods do
			p.view.frame.Position = at(6 + math.sin(t * 47 + i * 2) * s, 10 + math.cos(t * 39 + i) * s * 0.6)
		end
		plus.Rotation, equals.Rotation = t * t * 260, math.sin(t * 30) * 9
		out.Position = at(xOut + math.sin(t * 60) * s * 0.4, TOP)
	end
	for i, p in pods do
		p.view.frame.Position = at(6, 10)
		if ok then
			p.uid = nil
		end
		_ = i
	end
	plus.Rotation, equals.Rotation, out.Position = 0, 0, at(xOut, TOP)
	if ok then
		flash.Visible = true
		Audio.play("boom")
		Audio.fanfare(9)
		Ui.animate(flash, 0.9, function(q)
			flash.BackgroundTransparency = q
		end, function()
			flash.Visible = false
		end)
		M.extra(res)
	else
		Audio.play("no")
		M.note(res, Ui.RED)
	end
	working = false
	M.show()
	if ok then
		celebrate(res)
	end
end
function M.confirm()
	if working or not recipe then
		return
	end
	local why = lacks(recipe)
	if why then
		Audio.play("no")
		M.note(why, Ui.RED)
		return
	end
	local d = State.data
	local a, b = CreatureConfig[d.creatures[pods[1].uid].id], CreatureConfig[d.creatures[pods[2].uid].id]
	local list = { State.short(EventConfig.cost(recipe)) .. " Meme Coins" }
	for _, m in EconomyConfig.MATERIALS do
		if recipe.RequiredMaterials[m] then
			table.insert(list, recipe.RequiredMaterials[m] .. " " .. EconomyConfig.MATERIAL[m].Name)
		end
	end
	askText.Text = a.Name .. " and " .. b.Name .. " become one " .. MutationConfig.title(CreatureConfig[recipe.OutputCreature].Name, MutationConfig.keep(d.creatures[pods[1].uid].skin, d.creatures[pods[2].uid].skin)) .. ". The two are used up, and so are " .. table.concat(list, ", ") .. ". This cannot be undone."
	ask.Visible = true
end
Ui.button({ Name = "Yes", Position = at(290, 196), Size = at(240, 54), TextSize = 24, Parent = ask }, "YES, FUSE!", Ui.PINK, function()
	M.fuse()
end)
Ui.button({ Name = "No", Position = at(30, 196), Size = at(240, 54), TextSize = 24, Parent = ask }, "NOT YET", Ui.SOFT, function()
	ask.Visible = false
end)

function M.open(first: string?)
	gui.Enabled = true
	M.onOpen()
	ask.Visible = false
	if first and not working then
		pods[1].uid, pods[2].uid = first, nil
	end
	M.show()
end
function M.close()
	if not working and gui.Enabled then
		gui.Enabled = false
		M.onClose()
	end
end
function M.isOpen(): boolean
	return gui.Enabled
end
Ui.button({ Name = "Close", Position = at(W - 50, 0), Size = at(48, 46), TextSize = 24, Parent = root }, "X", Ui.RED, function()
	M.close()
end)
State.onChange(M.show)
State.watch({ "Coins", "Goo", "Spark", "Stardust", "Level" }, function()
	if recipe and not working then
		M.show()
	end
end)
game:GetService("ReplicatedStorage").Event:GetAttributeChangedSignal("Id"):Connect(function()
	ask.Visible = false -- the price may have changed
	M.show()
end)
local turn = 0
RunService.Heartbeat:Connect(function(dt)
	if gui.Enabled and rays.Visible then
		turn += dt
		rays.Rotation = turn * 16
	end
end)
_ = CLEAR

return M
