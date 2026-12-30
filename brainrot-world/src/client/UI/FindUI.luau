--!nonstrict
-- Every way to get creatures in one window: where to go, the eggs that are being carried and
-- the trophies to win. The chances of the eggs are written on them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CreatureConfig = require(ReplicatedStorage.Config.CreatureConfig)
local FindConfig = require(ReplicatedStorage.Config.FindConfig)
local client = script.Parent.Parent
local Audio = require(client.Audio)
local Preview = require(client.Preview)
local State = require(client.State)
local Ui = require(client.Ui)
local M: any = { note = nil, reveal = nil, travel = nil }
local player = Players.LocalPlayer
local at = Ui.at
local MID, TOP = Enum.TextXAlignment.Center, Enum.TextYAlignment.Top
local T = Ui.touch

local _, stage = Ui.screen("FindUI", 24)
local W, H = if T then 1070 else 1164, if T then 440 else 610
local win = Ui.window(stage, "HOW TO GET PETS", W, H)
M.win = win
local LEFT = if T then 330 else 372
local h = win.h

-- places to go ---------------------------------------------------------------------------------------
local WAYS = {
	{ "Catwalk", "CATWALK", Ui.RED, "Creatures walk by with a price. Buy them with Meme Coins!" },
	{ "Pond", "FISHING", Ui.BLUE, "One catch in 5 is a creature, and every 8th for sure." },
	{ "Meadow", "EGG NESTS", Ui.GREEN, "Three nests in each world. A new egg every 8 minutes." },
	{ "Lab", "FUSION LAB", Ui.PINK, "Mix two creatures. You see the result before you do it." },
}
local rowH = (h - 14) / #WAYS
for i, q in WAYS do
	local f = Ui.frame({ Name = q[1], Position = at(16, 12 + (i - 1) * rowH), Size = at(LEFT - 24, rowH - 9), BackgroundColor3 = Ui.DEEP, Parent = win.body }, 16, 3)
	Ui.frame({ Position = at(0, 0), Size = UDim2.new(0, 10, 1, 0), BackgroundColor3 = q[3], Parent = f }, 5)
	Ui.text({ Text = q[2], FontFace = Ui.HEAD, TextSize = if T then 20 else 25, TextColor3 = q[3]:Lerp(Ui.WHITE, 0.45), Position = at(22, if T then 5 else 11), Size = at(200, 26), Parent = f })
	Ui.text({ Text = q[4], TextSize = if T then 14 else 16, TextWrapped = true, TextYAlignment = TOP, Position = at(22, if T then 31 else 42), Size = at(LEFT - (if T then 126 else 136), rowH - 40), Parent = f })
	Ui.button({ Name = "Go", Position = at(LEFT - 24 - (if T then 74 else 84), rowH / 2 - 28), Size = at(if T then 62 else 70, 46), TextSize = 21, Parent = f }, "GO", q[3], function()
		win.close()
		M.travel(q[1])
	end)
end

-- eggs --------------------------------------------------------------------------------------------------
local RX, RW = LEFT + 2, W - LEFT - 18
local eggH = math.floor(h * (if T then 0.44 else 0.43))
Ui.text({ Text = "YOUR EGGS", FontFace = Ui.HEAD, TextSize = 24, TextColor3 = Ui.YELLOW, Position = at(RX + 4, 10), Size = at(200, 26), Parent = win.body })
Ui.text({ Text = "They hatch while you walk or ride.", TextSize = 16, TextColor3 = Ui.DIM, TextXAlignment = Enum.TextXAlignment.Right, Position = at(RX + RW - 330, 11), Size = at(326, 26), Parent = win.body })
local gap = 10
local ew = (RW - gap * 2) / 3
local eh = eggH - 42
local pic = if T then 74 else 100
local eggs = {}
for i = 1, FindConfig.EGGS_MAX do
	local f = Ui.frame({ Name = "Egg" .. i, Position = at(RX + (i - 1) * (ew + gap), 40), Size = at(ew, eh), BackgroundColor3 = Ui.DEEP, Parent = win.body }, 16, 3)
	local back = Ui.frame({ Position = at(8, 8), Size = at(pic, eh - 62), BackgroundColor3 = Ui.SOFT, Parent = f }, 12)
	local view = Preview.new({ Size = UDim2.fromScale(1, 1), Parent = back }, { alive = true, sway = 8, yaw = 0 })
	local x = pic + 16
	local name = Ui.text({ Name = "Name", Text = "", FontFace = Ui.HEAD, TextSize = if T then 18 else 20, Position = at(x, 8), Size = at(ew - x - 4, 22), Parent = f })
	local odds = Ui.text({ Name = "Odds", Text = "", TextSize = if T then 12 else 14, TextWrapped = true, TextYAlignment = TOP, Position = at(x, 31), Size = at(ew - x - 6, eh - 90), Parent = f })
	local bar = Ui.frame({ Position = at(10, eh - 40), Size = at(ew - 20, 26), BackgroundColor3 = Ui.INK, Parent = f }, 13, 2)
	local fill = Ui.frame({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.GREEN, Parent = bar }, 13)
	Ui.shine(fill)
	local n = Ui.text({ Name = "N", Text = "", TextSize = 15, TextXAlignment = MID, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = bar, outline = true })
	local b = Ui.button({ Name = "Hatch", Visible = false, Position = at(10, eh - 50), Size = at(ew - 20, 42), TextSize = 21, Parent = f }, "HATCH!", Ui.GREEN, function()
		M.hatch(i)
	end)
	eggs[i] = { frame = f, back = back, view = view, name = name, odds = odds, bar = bar, fill = fill, n = n, button = b }
end

-- trophies ------------------------------------------------------------------------------------------------
local ty = eggH + 8
Ui.text({ Text = "TROPHY PETS", FontFace = Ui.HEAD, TextSize = 24, TextColor3 = Ui.YELLOW, Position = at(RX + 4, ty), Size = at(240, 26), Parent = win.body })
Ui.text({ Text = "No luck needed. Do it and it is yours.", TextSize = 16, TextColor3 = Ui.DIM, TextXAlignment = Enum.TextXAlignment.Right, Position = at(RX + RW - 380, ty + 1), Size = at(376, 26), Parent = win.body })
local tw = (RW - gap * 3) / 4
local th = h - ty - 42
local ph = th - (if T then 100 else 118)
local trophies = {}
for i, q in FindConfig.TROPHIES do
	local info = CreatureConfig[q.Id]
	local color = CreatureConfig.COLOR[info.Rarity]
	local f = Ui.frame({ Name = q.Id, Position = at(RX + (i - 1) * (tw + gap), ty + 30), Size = at(tw, th), BackgroundColor3 = Ui.DEEP, Parent = win.body }, 16, 3)
	local back = Ui.frame({ Position = at(8, 8), Size = at(tw - 16, ph), BackgroundColor3 = color:Lerp(Ui.WHITE, 0.55), Parent = f }, 12)
	local view = Preview.new({ Size = UDim2.fromScale(1, 1), Parent = back }, { alive = not T })
	view.set(q.Id)
	Ui.text({ Text = info.Name, TextSize = if T then 15 else 16, TextColor3 = color:Lerp(Ui.WHITE, 0.3), TextXAlignment = MID, Position = at(0, ph + 10), Size = at(tw, 20), Parent = f, outline = true })
	Ui.text({ Text = q.Text, TextSize = if T then 13 else 14, TextWrapped = true, TextXAlignment = MID, TextYAlignment = TOP, Position = at(6, ph + 31), Size = at(tw - 12, 34), Parent = f })
	local bar = Ui.frame({ Position = at(10, th - 34), Size = at(tw - 20, 24), BackgroundColor3 = Ui.INK, Parent = f }, 12, 2)
	local fill = Ui.frame({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.ORANGE, Parent = bar }, 12)
	Ui.shine(fill)
	local n = Ui.text({ Name = "N", Text = "", TextSize = 14, TextXAlignment = MID, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = bar, outline = true })
	local b = Ui.button({ Name = "Claim", Visible = false, Position = at(10, th - 42), Size = at(tw - 20, 38), TextSize = 18, Parent = f }, "TAKE IT!", Ui.GREEN, function()
		local ok, res = State.ask("Trophy", q.Id)
		if ok then
			win.close()
			M.reveal(res)
		else
			Audio.play("no")
			M.note(res, Ui.RED)
		end
	end)
	trophies[i] = { info = q, bar = bar, fill = fill, n = n, button = b }
end

-- hatching ---------------------------------------------------------------------------------------------------
local _, show = Ui.screen("HatchUI", 60)
local dark = Ui.make("Frame", { Name = "Dark", Visible = false, BackgroundColor3 = Ui.DEEP, BackgroundTransparency = 0.25, Size = UDim2.fromScale(1, 1), Parent = show })
local rays = {}
for i = 1, 6 do
	rays[i] = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(1700, 74), BackgroundColor3 = Ui.YELLOW, BackgroundTransparency = 0.72, Rotation = i * 30, Parent = dark })
end
local big = Preview.new({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(400, 400), ZIndex = 3, Parent = dark }, { alive = true, yaw = 0, sway = 0, zoom = 1.25 })
local flash = Ui.make("Frame", { BackgroundColor3 = Ui.WHITE, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = dark })
local busy = false
function M.hatch(i: number)
	if busy then
		return
	end
	local e = State.data and State.data.eggs[i]
	if not e then
		return
	end
	busy = true
	local ok, res = State.ask("Hatch", i)
	if not ok then
		busy = false
		Audio.play("no")
		M.note(res, Ui.RED)
		return
	end
	win.close()
	dark.Visible, flash.BackgroundTransparency = true, 1
	big.set(FindConfig.EGG[e.k].Shape)
	big.nextAct = 0
	Audio.play("charge")
	Ui.animate(dark, 1.5, function(k)
		big.nextAct = if k < 0.97 and big.nextAct > 1.2 then 0 else big.nextAct
		big.frame.Size = at(400 + k * 90, 400 + k * 90)
		for n, r in rays do
			r.Rotation = n * 30 + k * 60
		end
	end)
	task.wait(1.3)
	Audio.play("boom", 1.3)
	Ui.animate(flash, 0.22, function(k)
		flash.BackgroundTransparency = 1 - k
	end)
	task.wait(0.25)
	big.set(res.id, false, res.skin)
	big.nextAct = 0.1
	Ui.animate(flash, 0.5, function(k)
		flash.BackgroundTransparency = k
	end)
	M.reveal(res)
	task.wait(2.6)
	dark.Visible = false
	big.set(nil)
	busy = false
end

-- how many things are waiting to be taken
function M.waiting(): number
	local d = State.data
	if not d then
		return 0
	end
	local n = 0
	for i, e in d.eggs do
		n += if (player:GetAttribute("Egg" .. i) or 0) >= FindConfig.EGG[e.k].Need then 1 else 0
	end
	for _, t in FindConfig.TROPHIES do
		n += if not d.trophies[t.Id] and FindConfig.progress(t, d.stats, d.seen) >= t.Need then 1 else 0
	end
	return n
end
function M.show()
	local d = State.data
	if not (d and win.isOpen) then
		return
	end
	for i, q in eggs do
		local e = d.eggs[i]
		q.bar.Visible, q.button.Visible = e ~= nil, false
		if e then
			local info = FindConfig.EGG[e.k]
			local m = player:GetAttribute("Egg" .. i) or 0
			q.view.set(info.Shape)
			q.name.Text, q.name.TextColor3 = info.Name, info.Color:Lerp(Ui.WHITE, 0.4)
			local out = {}
			for _, o in info.Odds do
				table.insert(out, o[2] .. "%  " .. (if d.seen[o[1]] then CreatureConfig[o[1]].Name else "??? (" .. CreatureConfig[o[1]].Rarity .. ")"))
			end
			q.odds.Text = table.concat(out, "\n")
			q.fill.Size = UDim2.fromScale(math.clamp(m / info.Need, 0, 1), 1)
			q.n.Text = m .. " / " .. info.Need .. " m"
			q.bar.Visible, q.button.Visible = m < info.Need, m >= info.Need
			q.back.BackgroundColor3 = info.Color:Lerp(Ui.WHITE, 0.35)
		else
			q.view.set(nil)
			q.name.Text, q.name.TextColor3 = "Empty", Ui.DIM
			q.odds.Text = if i == 3 then "Win a Star Egg by beating a giant." else "Find an egg in a nest."
			q.back.BackgroundColor3 = Ui.SOFT
		end
	end
	for _, q in trophies do
		local n = FindConfig.progress(q.info, d.stats, d.seen)
		local got = d.trophies[q.info.Id] == true
		q.fill.Size = UDim2.fromScale(n / q.info.Need, 1)
		q.fill.BackgroundColor3 = if got then Ui.GREEN else Ui.ORANGE
		q.n.Text = if got then "YOU HAVE IT!" else n .. " / " .. q.info.Need
		q.button.Visible = not got and n >= q.info.Need
		q.bar.Visible = not q.button.Visible
	end
end
win.onOpen = M.show
State.onChange(M.show)
State.watch({ "Egg1", "Egg2", "Egg3" }, M.show)

return M
