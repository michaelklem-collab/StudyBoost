--!nonstrict
-- Quests, the gift of the day and the gifts for playing, in one window.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EconomyConfig = require(ReplicatedStorage.Config.EconomyConfig)
local RewardConfig = require(ReplicatedStorage.Config.RewardConfig)
local client = script.Parent.Parent
local Audio = require(client.Audio)
local Preview = require(client.Preview)
local State = require(client.State)
local Ui = require(client.Ui)
local M: any = { note = nil, gain = nil, reveal = nil }
local at = Ui.at
local MID = Enum.TextXAlignment.Center
local T = Ui.touch

local _, stage = Ui.screen("RewardsUI", 23)
local W, H = if T then 1070 else 1130, if T then 424 else 580
local win = Ui.window(stage, "QUESTS AND GIFTS", W, H)
M.win = win
local LEFT = math.floor(W * 0.5)
local h = win.h

local function worth(gift, level: number?): string
	local out = {}
	if gift.Coins then
		table.insert(out, State.short(if level then RewardConfig.pay(gift.Coins, level) else gift.Coins) .. " coins")
	end
	for _, m in EconomyConfig.MATERIALS do
		if gift[m] then
			table.insert(out, gift[m] .. " " .. EconomyConfig.MATERIAL[m].Name)
		end
	end
	if gift.XP then
		table.insert(out, gift.XP .. " XP")
	end
	return table.concat(out, "  +  ")
end
local function take(...)
	local ok, res = State.ask(...)
	if ok then
		Audio.fanfare(7)
		if type(res) == "table" then
			M.gain(res)
			if res.friend then
				M.reveal(res.friend)
			end
		end
	else
		Audio.play("no")
		M.note(res, Ui.RED)
	end
	M.show()
end

-- quests
local rowH = (h - 20) / 3
local rows = {}
for i = 1, 3 do
	local f = Ui.frame({ Name = "Quest" .. i, Position = at(16, 12 + (i - 1) * rowH), Size = at(LEFT - 26, rowH - 10), BackgroundColor3 = Ui.DEEP, Parent = win.body }, 18, 3)
	local w = LEFT - 26
	local text = Ui.text({ Name = "Text", Text = "", TextSize = if T then 19 else 21, TextWrapped = true, Position = at(18, 8), Size = at(w - 170, rowH * 0.36), Parent = f })
	local pay = Ui.text({ Name = "Pay", Text = "", TextSize = if T then 14 else 16, TextColor3 = Ui.YELLOW, Position = at(18, rowH * 0.41), Size = at(w - 36, 22), Parent = f })
	local bar = Ui.frame({ Position = at(18, rowH - 48), Size = at(w - 178, 22), BackgroundColor3 = Ui.INK, Parent = f }, 11, 2)
	local fill = Ui.frame({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.GREEN, Parent = bar }, 11)
	Ui.shine(fill)
	local n = Ui.text({ Name = "N", Text = "", TextSize = 15, TextXAlignment = MID, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = bar, outline = true })
	local b
	b = Ui.button({ Name = "Take", Position = at(w - 146, rowH - 62), Size = at(132, 44), TextSize = 19, Parent = f }, "", Ui.GREEN, function()
		local q = State.data.quests[i]
		if q.n >= RewardConfig.QUEST[q.id].Need then
			take("Quest", i)
		else
			take("SwapQuest", i)
		end
	end)
	rows[i] = { text = text, pay = pay, fill = fill, n = n, button = b }
end

-- a gift every day
local RX, RW = LEFT + 6, W - LEFT - 22
local cut = math.floor(h * 0.55)
local day = Ui.frame({ Name = "Daily", Position = at(RX, 12), Size = at(RW, cut - 16), BackgroundColor3 = Ui.DEEP, Parent = win.body }, 18, 3)
Ui.text({ Text = "GIFT OF THE DAY", FontFace = Ui.HEAD, TextSize = 24, TextColor3 = Ui.YELLOW, Position = at(16, 10), Size = at(300, 28), Parent = day })
local streak = Ui.text({ Name = "Streak", Text = "", TextSize = 16, TextColor3 = Ui.DIM, TextXAlignment = Enum.TextXAlignment.Right, Position = at(RW - 256, 10), Size = at(240, 28), Parent = day })
local tiles = {}
local gap = 8
local tw = (RW - 24 - gap * 6) / 7
local th = cut - 16 - 44 - 60
local function tile(parent, x: number, y: number, w: number, hh: number, name: string)
	local f = Ui.frame({ Name = name, Position = at(x, y), Size = at(w, hh), BackgroundColor3 = Ui.SOFT, Parent = parent }, 12, 3)
	local top = Ui.text({ Name = "Top", Text = "", TextSize = 13, TextXAlignment = MID, Position = at(0, 3), Size = UDim2.new(1, 0, 0, 16), Parent = f, outline = true })
	local mid = Ui.text({ Name = "What", Text = "", TextSize = if T then 12 else 13, TextWrapped = true, TextXAlignment = MID, Position = at(2, 18), Size = UDim2.new(1, -4, 1, -20), Parent = f })
	return { frame = f, top = top, what = mid }
end
local SHORT = { Goo = "Goo", Spark = "Sparks", Stardust = "Stars" }
local function brief(g): string
	local out = {}
	if g.Coins then
		table.insert(out, State.short(g.Coins) .. "\ncoins")
	end
	for _, m in EconomyConfig.MATERIALS do
		if g[m] then
			table.insert(out, g[m] .. " " .. SHORT[m])
		end
	end
	return table.concat(out, "\n")
end
for i, g in RewardConfig.DAILY do
	local q = tile(day, 12 + (i - 1) * (tw + gap), 44, tw, th, "Day" .. i)
	q.top.Text = "DAY " .. i
	q.what.Text = brief(g)
	if g.Creature then -- show who is in it
		local v = Preview.new({ Position = at(0, 14), Size = at(tw, th * 0.52), Parent = q.frame })
		v.set(g.Creature, false, g.Skin)
		q.what.Position, q.what.Size = at(2, 12 + th * 0.5), UDim2.new(1, -4, 0.5, -14)
		q.what.Text = "+ " .. State.short(g.Coins) .. "\ncoins"
	end
	tiles[i] = q
end
local takeDay = Ui.button({ Name = "Take", Position = at(12, cut - 16 - 54), Size = at(RW - 24, 44), TextSize = 20, Parent = day }, "", Ui.GREEN, function()
	take("Daily")
end)

-- gifts for the time you play
local play = Ui.frame({ Name = "Playing", Position = at(RX, cut + 4), Size = at(RW, h - cut - 18), BackgroundColor3 = Ui.DEEP, Parent = win.body }, 18, 3)
Ui.text({ Text = "GIFTS FOR PLAYING", FontFace = Ui.HEAD, TextSize = 24, TextColor3 = Ui.YELLOW, Position = at(16, 8), Size = at(300, 28), Parent = play })
local timer = Ui.text({ Name = "Timer", Text = "", TextSize = 16, TextColor3 = Ui.DIM, TextXAlignment = Enum.TextXAlignment.Right, Position = at(RW - 256, 8), Size = at(240, 28), Parent = play })
local gifts = {}
local gw = (RW - 24 - gap * 4) / 5
local gh = h - cut - 18 - 38 - 58
for i, g in RewardConfig.GIFTS do
	local q = tile(play, 12 + (i - 1) * (gw + gap), 38, gw, gh, "Gift" .. i)
	q.top.Text = g.At .. " MIN"
	q.what.Text = brief(g)
	gifts[i] = q
end
local takeGift = Ui.button({ Name = "Take", Position = at(12, h - cut - 18 - 52), Size = at(RW - 24, 42), TextSize = 19, Parent = play }, "", Ui.GREEN, function()
	take("Gift")
end)

local function dayState(d): (boolean, number) -- can it be taken, and which of the seven
	local today = State.get("Today")
	local open = today > 0 and d.daily.day < today
	local s = if d.daily.day >= today - 1 then d.daily.streak else 0
	return open, (s - (if open then 0 else 1)) % 7 + 1
end
-- how many things are waiting
function M.waiting(): number
	local d = State.data
	if not d then
		return 0
	end
	local n = 0
	for _, q in d.quests do
		n += if q.n >= RewardConfig.QUEST[q.id].Need then 1 else 0
	end
	local g = RewardConfig.GIFTS[d.giftsGot + 1]
	return n + (if dayState(d) then 1 else 0) + (if g and State.get("Played") >= g.At * 60 then 1 else 0)
end
function M.show()
	local d = State.data
	if not (d and win.isOpen) then
		return
	end
	local level = State.get("Level")
	for i, r in rows do
		local q = d.quests[i]
		local info = RewardConfig.QUEST[q.id]
		local done = q.n >= info.Need
		r.text.Text, r.pay.Text, r.n.Text = info.Text, worth(info, level), q.n .. " / " .. info.Need
		r.fill.Size = UDim2.fromScale(math.clamp(q.n / info.Need, 0, 1), 1)
		Ui.setButton(r.button, if done then "TAKE IT!" else "SWAP", if done then Ui.GREEN else Ui.SOFT)
	end
	local open, now = dayState(d)
	for i, q in tiles do
		local done = i < now or (i == now and not open)
		q.frame.BackgroundColor3 = if done then Ui.GREEN:Lerp(Ui.DEEP, 0.45) elseif i == now then Ui.ORANGE else Ui.SOFT
		q.frame.UIStroke.Color = if i == now and open then Ui.YELLOW else Ui.INK
		q.top.Text = if done then "DONE" else "DAY " .. i
	end
	streak.Text = if d.daily.streak > 1 and d.daily.day >= State.get("Today") - 1 then d.daily.streak .. " days in a row" else "Come every day!"
	Ui.setButton(takeDay, if open then "TAKE THE GIFT OF DAY " .. now else "COME BACK TOMORROW", if open then Ui.GREEN else Ui.GREY)
	local played = State.get("Played")
	local g = RewardConfig.GIFTS[d.giftsGot + 1]
	for i, q in gifts do
		q.frame.BackgroundColor3 = if i <= d.giftsGot then Ui.GREEN:Lerp(Ui.DEEP, 0.45) elseif played >= RewardConfig.GIFTS[i].At * 60 then Ui.ORANGE else Ui.SOFT
	end
	timer.Text = "Played today: " .. played // 60 .. " min"
	local left = if g then g.At * 60 - played else 0
	Ui.setButton(takeGift, if not g then "ALL TAKEN FOR TODAY" elseif left <= 0 then "TAKE GIFT " .. (d.giftsGot + 1) else string.format("NEXT GIFT IN %d:%02d", left // 60, left % 60), if g and left <= 0 then Ui.GREEN else Ui.GREY)
end
win.onOpen = M.show
State.onChange(M.show)
State.watch({ "Played" }, M.show)

return M
