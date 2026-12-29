--!nonstrict
-- The bag: every creature you own, and what you can do with it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CreatureConfig = require(ReplicatedStorage.Config.CreatureConfig)
local EconomyConfig = require(ReplicatedStorage.Config.EconomyConfig)
local FusionConfig = require(ReplicatedStorage.Config.FusionConfig)
local MutationConfig = require(ReplicatedStorage.Config.MutationConfig)
local client = script.Parent.Parent
local Audio = require(client.Audio)
local Preview = require(client.Preview)
local State = require(client.State)
local Ui = require(client.Ui)
local Card = require(script.Parent.Card)
local M: any = { fuse = nil, note = nil }
local at = Ui.at
local MID = Enum.TextXAlignment.Center

local _, stage = Ui.screen("CollectionUI", 20)
local W, H = if Ui.touch then 1070 else 1164, if Ui.touch then 424 else 600
local win = Ui.window(stage, "YOUR CREATURES", W, H)
win.root.Position = UDim2.fromScale(0.5, 0.5)
M.win = win
local SIDE = 316
local count = Ui.text({ Name = "Count", Text = "", TextSize = 18, TextColor3 = Ui.DIM, TextXAlignment = Enum.TextXAlignment.Right, Position = at(W - 620, 14), Size = at(540, 30), Parent = win.root })
local grid = Ui.scroll({ Name = "Grid", Position = at(16, 14), Size = at(W - SIDE - 44, win.h - 26), Parent = win.body })
local cols = (W - SIDE - 60) // (Card.W + 10)
local gap = (W - SIDE - 62 - cols * Card.W) // cols
local empty = Ui.text({ Text = "Nobody here yet.\nGo to Meme Meadows and make some friends!", TextSize = 22, TextColor3 = Ui.DIM, TextXAlignment = MID, Size = UDim2.fromScale(1, 0.8), Parent = grid })

local side = Ui.frame({ Name = "Side", Position = at(W - SIDE - 14, 14), Size = at(SIDE, win.h - 28), BackgroundColor3 = Ui.DEEP, Parent = win.body }, 18, 3)
local picH = if Ui.touch then 128 else 210
local pic = Ui.frame({ Position = at(12, 12), Size = at(SIDE - 24, picH), BackgroundColor3 = Ui.SOFT, Parent = side }, 14)
local view = Preview.new({ Size = UDim2.fromScale(1, 1), Parent = pic }, { alive = true })
local y = picH + 18
local name = Ui.text({ Name = "Name", Text = "", FontFace = Ui.HEAD, TextSize = 26, Position = at(14, y), Size = at(SIDE - 28, 28), Parent = side })
local line = Ui.text({ Name = "Line", Text = "", TextSize = 16, Position = at(14, y + 29), Size = at(SIDE - 28, 20), Parent = side, outline = true })
local about = Ui.text({ Name = "About", Text = "", TextSize = 15, TextColor3 = Ui.DIM, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = at(14, y + 52), Size = at(SIDE - 28, 40), Parent = side })

local picked: string? = nil
local sure: string? = nil
local bw = (SIDE - 40) / 3
local function tell(ok: boolean, why)
	if not ok then
		Audio.play("no")
		M.note(why, Ui.RED)
	end
end
local base = win.h - 28 - 108
local place = Ui.button({ Name = "Place", Position = at(12, base), Size = at(bw, 46), TextSize = 15, Parent = side }, "", Ui.GREEN, function()
	if picked then
		local inPark = State.spotOf(picked)
		local ok, why = State.ask(if inPark then "Unplace" else "Place", picked)
		tell(ok, why)
		if ok and not inPark then
			Audio.fanfare(3)
			M.note("It moved into your park!", Ui.GREEN)
		end
	end
end)
local buddy = Ui.button({ Name = "Buddy", Position = at(20 + bw, base), Size = at(bw, 46), TextSize = 16, Parent = side }, "", Ui.BLUE, function()
	if picked then
		local on = State.data.buddy ~= picked
		local ok, why = State.ask("Buddy", if on then picked else nil)
		tell(ok, why)
		if ok and on then
			Audio.fanfare(4)
			M.note(CreatureConfig[State.data.creatures[picked].id].Name .. (if Ui.touch then " is your buddy! Press RIDE." else " is your buddy! Press R to ride."), Ui.BLUE)
		end
	end
end)
local fuse = Ui.button({ Name = "Fuse", Position = at(28 + bw * 2, base), Size = at(bw, 46), TextSize = 17, Parent = side }, "FUSE", Ui.PINK, function()
	if picked then
		M.fuse(picked)
	end
end)
local lock = Ui.button({ Name = "Lock", Position = at(12, base + 52), Size = at((SIDE - 36) / 2, 44), TextSize = 16, Parent = side }, "", Ui.ORANGE, function()
	local c = picked and State.data.creatures[picked]
	if c then
		tell(State.ask("Lock", picked, c.lock ~= true))
	end
end)
local free = Ui.button({ Name = "Release", Position = at(24 + (SIDE - 36) / 2, base + 52), Size = at((SIDE - 36) / 2, 44), TextSize = 16, Parent = side }, "", Ui.GREY, function()
	if not picked then
		return
	end
	if sure ~= picked then -- asked twice, because it cannot be undone
		sure = picked
		M.show()
		return
	end
	local ok, res = State.ask("Release", picked)
	sure = nil
	tell(ok, res)
	if ok then
		M.note("Bye bye! +" .. res .. " Meme Coins", Ui.YELLOW)
	end
end)
local grow = Ui.button({ Name = "Expand", Position = at(16, win.h - 62), Size = at(W - SIDE - 48, 46), TextSize = 18, Parent = win.body }, "", Ui.BLUE, function()
	local ok, res = State.ask("Expand")
	tell(ok, res)
	if ok then
		Audio.fanfare(6)
		M.note("Your park has " .. res .. " places now!", Ui.BLUE)
	end
end)

local cards = {}
local shown = ""
function M.show()
	local d = State.data
	if not (d and win.isOpen) then
		return
	end
	local bag = State.bag()
	if not (picked and d.creatures[picked]) then
		picked = bag[1] and bag[1].uid or nil
	end
	if sure ~= picked then
		sure = nil
	end
	local price = EconomyConfig.EXPAND[d.slots]
	count.Text = #bag .. " / " .. EconomyConfig.BAG .. " in your bag     " .. State.count(d.spots) .. " / " .. d.slots .. " in your park"
	grow.Visible = price ~= nil
	grid.Size = at(W - SIDE - 44, win.h - 26 - (if price then 58 else 0))
	if price then
		Ui.setButton(grow, "BIGGER PARK: 2 MORE PLACES FOR " .. State.short(price) .. " COINS", if State.get("Coins") >= price then Ui.BLUE else Ui.GREY)
	end
	-- the cards are only made again when the bag itself has changed
	local key = {}
	for _, c in bag do
		table.insert(key, c.uid .. (if c.lock then "L" else "") .. (if c.spot then "P" else "") .. (if d.buddy == c.uid then "B" else ""))
	end
	local now = table.concat(key, ",")
	if now ~= shown then
		shown = now
		for _, c in cards do
			c:Destroy()
		end
		cards = {}
		for i, c in bag do
			local px, py = Card.place(i, cols, gap)
			cards[c.uid] = Card.new(grid, px + 8, py + 8, c.id, { skin = c.skin, badge = if d.buddy == c.uid then "BUDDY" elseif c.spot then "PARK" else nil, badgeColor = if d.buddy == c.uid then Ui.BLUE else nil, lock = c.lock }, function()
				picked = c.uid
				M.show()
			end)
		end
		grid.CanvasSize = at(0, math.ceil(#bag / cols) * (Card.H + 10) + 14)
	end
	for uid, c in cards do
		c.UIStroke.Color, c.UIStroke.Thickness = if uid == picked then Ui.YELLOW else Ui.INK, if uid == picked then 5 else 3
	end
	empty.Visible, side.Visible = #bag == 0, picked ~= nil
	if picked then
		local c = d.creatures[picked]
		local info = CreatureConfig[c.id]
		view.set(c.id, false, c.skin)
		pic.BackgroundColor3 = CreatureConfig.COLOR[info.Rarity]:Lerp(Ui.WHITE, 0.55)
		local full = MutationConfig.title(info.Name, c.skin)
		name.Text, about.Text = full, info.Description
		name.TextSize = if #full > 17 then 21 else 26
		line.Text, line.TextColor3 = info.Rarity .. "  •  +" .. info.Coins .. "/s  •  " .. info.Personality, CreatureConfig.COLOR[info.Rarity]
		Ui.setButton(place, if State.spotOf(picked) then "TAKE OUT" else "TO PARK", if State.spotOf(picked) then Ui.SOFT else Ui.GREEN)
		Ui.setButton(buddy, if d.buddy == picked then "GO HOME" else "BUDDY", if d.buddy == picked then Ui.SOFT else Ui.BLUE)
		Ui.setButton(lock, if c.lock then "UNLOCK" else "LOCK", Ui.ORANGE)
		Ui.setButton(free, if sure == picked then "SURE?" else "LET GO +" .. EconomyConfig.RELEASE[info.Rarity], if sure == picked then Ui.RED else Ui.GREY)
		Ui.setButton(fuse, "FUSE", if FusionConfig.PARTNERS[c.id] and not c.lock then Ui.PINK else Ui.GREY)
	end
end
win.onOpen = M.show
State.onChange(M.show)

return M
