--!nonstrict
-- The fusion encyclopedia: every creature and recipe, found or still to be found.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CreatureConfig = require(ReplicatedStorage.Config.CreatureConfig)
local EconomyConfig = require(ReplicatedStorage.Config.EconomyConfig)
local FusionConfig = require(ReplicatedStorage.Config.FusionConfig)
local MutationConfig = require(ReplicatedStorage.Config.MutationConfig)
local FindConfig = require(ReplicatedStorage.Config.FindConfig)
local client = script.Parent.Parent
local Preview = require(client.Preview)
local State = require(client.State)
local Ui = require(client.Ui)
local Card = require(script.Parent.Card)
local M: any = {}
local at = Ui.at
local MID = Enum.TextXAlignment.Center

local _, stage = Ui.screen("EncyclopediaUI", 21)
local W, H = if Ui.touch then 1070 else 1164, if Ui.touch then 424 else 600
local win = Ui.window(stage, "FUSION INDEX", W, H)
M.win = win
local SIDE = 316

-- how far you are, and the next reward
local bar = Ui.frame({ Name = "Progress", Position = at(290, 14), Size = at(W - 366, 30), BackgroundColor3 = Ui.INK, Parent = win.root }, 15, 2)
local fill = Ui.frame({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.GREEN, Parent = bar }, 15)
local barText = Ui.text({ Name = "T", Text = "", TextSize = 16, TextXAlignment = MID, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = bar, outline = true })

local filter, search = "All", ""
local FILTERS = { { "All", "ALL", 62 }, { "Wild", "WILD", 72 }, { "Fusion", "FUSIONS", 94 }, { "Brainrot", "BRAINROTS", 116 }, { "Found", "FOUND", 78 }, { "Missing", "MISSING", 92 } }
local chips = {}
local x = 16
for _, q in FILTERS do
	chips[q[1]] = Ui.button({ Name = "Filter" .. q[1], Position = at(x, 12), Size = at(q[3], 38), TextSize = 15, Parent = win.body }, q[2], Ui.SOFT, function()
		filter = q[1]
		M.show()
	end)
	x += q[3] + 7
end
local box = Ui.make("TextBox", { Name = "Search", Text = "", PlaceholderText = "Search...", ClearTextOnFocus = false, FontFace = Ui.BOLD, TextSize = 18, TextColor3 = Ui.INK, PlaceholderColor3 = Ui.GREY, BackgroundColor3 = Ui.CREAM, TextXAlignment = Enum.TextXAlignment.Left, Position = at(x + 2, 12), Size = at(W - SIDE - 30 - x - 2, 34), Parent = win.body }, { Ui.corner(12), Ui.line(3), Ui.make("UIPadding", { PaddingLeft = UDim.new(0, 12) }) })
box:GetPropertyChangedSignal("Text"):Connect(function()
	search = string.lower(string.sub(box.Text, 1, 30))
	M.show()
end)
local grid = Ui.scroll({ Name = "Grid", Position = at(16, 58), Size = at(W - SIDE - 44, win.h - 70), Parent = win.body })
local cols = (W - SIDE - 60) // (Card.W + 10)
local gap = (W - SIDE - 62 - cols * Card.W) // cols

local side = Ui.frame({ Name = "Side", Position = at(W - SIDE - 14, 14), Size = at(SIDE, win.h - 28), BackgroundColor3 = Ui.DEEP, Parent = win.body }, 18, 3)
local picH = if Ui.touch then 124 else 220
local pic = Ui.frame({ Position = at(12, 12), Size = at(SIDE - 24, picH), BackgroundColor3 = Ui.SOFT, Parent = side }, 14)
local view = Preview.new({ Size = UDim2.fromScale(1, 1), Parent = pic }, { alive = true })
local y = picH + 16
-- one dot for every shiny finish; the ones you have had can be looked at
local dots = {}
local look: string? = nil
for i, m in MutationConfig.LIST do
	dots[m.Id] = Ui.button({ Name = m.Id, Position = at(7 + (i - 1) * 35, picH - 32), Size = at(29, 27), TextSize = 15, ZIndex = 4, Parent = pic }, "", m.Color, function()
		look = if look == m.Id then nil else m.Id
		M.show()
	end)
end
local name = Ui.text({ Name = "Name", Text = "", FontFace = Ui.HEAD, TextSize = 26, Position = at(14, y), Size = at(SIDE - 28, 28), Parent = side })
local line = Ui.text({ Name = "Line", Text = "", TextSize = 16, Position = at(14, y + 28), Size = at(SIDE - 28, 20), Parent = side, outline = true })
local about = Ui.text({ Name = "About", Text = "", TextSize = 15, TextColor3 = Ui.DIM, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = at(14, y + 50), Size = at(SIDE - 28, 38), Parent = side })
local recipeTitle = Ui.text({ Name = "RecipeTitle", Text = "", TextSize = 16, TextColor3 = Ui.YELLOW, Position = at(14, y + 90), Size = at(SIDE - 28, 20), Parent = side })
local recipeText = Ui.text({ Name = "Recipe", Text = "", TextSize = 15, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = at(14, y + 111), Size = at(SIDE - 28, win.h - 28 - y - 116), Parent = side })

local picked = "Dino"
-- an unknown partner stays a question mark until you have met it
local function known(id: string): string
	return if State.data.seen[id] then CreatureConfig[id].Name else "???"
end
local function recipes(id: string): (string, string)
	local d = State.data
	local r = FusionConfig.of(id)
	if r then
		if d.recipes[r.RecipeId] then
			return "RECIPE (level " .. r.RequiredLevel .. ")", known(r.InputCreatureA) .. " + " .. known(r.InputCreatureB)
		end
		-- a hint: the first of the two you already know
		local first = if d.seen[r.InputCreatureA] then r.InputCreatureA else r.InputCreatureB
		return "NOT DISCOVERED YET", "Hint: " .. known(first) .. " + ???   (level " .. r.RequiredLevel .. ")"
	end
	local list = {}
	for _, q in FusionConfig.PARTNERS[id] or {} do
		table.insert(list, if d.recipes[q.RecipeId] then "+ " .. known(FusionConfig.partner(q, id)) .. " = " .. CreatureConfig[q.OutputCreature].Name else "+ ??? = ???   (level " .. q.RequiredLevel .. ")")
	end
	-- how to get it, and then everything it can be mixed with
	local title, how = FindConfig.how(id)
	if #list > 0 then
		table.insert(list, 1, "Fuses with:")
	end
	table.insert(list, 1, how)
	return title, table.concat(list, "\n")
end

local cards = {}
local laid = ""
local turn = 0
function M.show()
	local d = State.data
	if not (d and win.isOpen) then
		return
	end
	for id, b in chips do
		Ui.setButton(b, b.Face.Text, if id == filter then Ui.PINK else Ui.SOFT)
	end
	-- the cards are only made again when the list has changed, and a few at a time
	local list, key = {}, {}
	for _, info in CreatureConfig.LIST do
		local found = d.seen[info.Id] ~= nil
		local fits = filter == "All" or filter == info.Kind or (filter == "Brainrot" and info.Brainrot) or (filter == "Found" and found) or (filter == "Missing" and not found)
		if search ~= "" then
			fits = fits and ((found and string.find(string.lower(info.Name), search, 1, true) ~= nil) or string.find(string.lower(info.Rarity), search, 1, true) ~= nil)
		end
		if fits then
			table.insert(list, info)
			table.insert(key, info.Id .. (if found then "+" else "-"))
		end
	end
	local now = table.concat(key)
	if now ~= laid then
		laid = now
		turn += 1
		local mine = turn
		for _, c in cards do
			c:Destroy()
		end
		cards = {}
		grid.CanvasSize = at(0, math.ceil(#list / cols) * (Card.H + 10) + 14)
		task.spawn(function()
			for n, info in list do
				if n % 6 == 0 then
					task.wait()
				end
				if turn ~= mine then
					return
				end
				local found = d.seen[info.Id] ~= nil
				local px, py = Card.place(n, cols, gap)
				cards[info.Id] = Card.new(grid, px + 8, py + 8, info.Id, { shadow = not found, sub = if found then info.Rarity else nil, picked = info.Id == picked }, function()
					picked, look = info.Id, nil
					M.show()
				end)
			end
		end)
	end
	for id, c in cards do
		c.UIStroke.Color, c.UIStroke.Thickness = if id == picked then Ui.YELLOW else Ui.INK, if id == picked then 5 else 3
	end
	local kinds = State.count(d.seen)
	local goal = EconomyConfig.MILESTONES[d.miles + 1]
	fill.Size = UDim2.fromScale(math.clamp(kinds / #CreatureConfig.LIST, 0, 1), 1)
	barText.Text = kinds .. " / " .. #CreatureConfig.LIST .. " discovered" .. (if goal then "   •   at " .. goal.at .. ": " .. State.short(goal.Coins) .. " coins + " .. goal.Stardust .. " Stardust" else "   •   complete!")
	local info = CreatureConfig[picked]
	local found = d.seen[picked] ~= nil
	local color = CreatureConfig.COLOR[info.Rarity]
	for id, b in dots do
		local had = d.shiny[picked .. "_" .. id] ~= nil
		Ui.setButton(b, if had then (if look == id then "•" else "") else "?", if had then MutationConfig[id].Color else Ui.GREY)
	end
	if look and not d.shiny[picked .. "_" .. look] then
		look = nil
	end
	view.set(picked, not found, look)
	pic.BackgroundColor3 = if found then color:Lerp(Ui.WHITE, 0.55) else Ui.SOFT
	name.Text = if found then MutationConfig.title(info.Name, look) else "???"
	name.TextSize = if #name.Text > 17 then 21 else 26
	line.Text = if found then info.Rarity .. "  •  +" .. info.Coins .. "/s  •  " .. info.Personality else info.Rarity .. "  •  " .. (if info.Brainrot then "a brainrot" else "a creature")
	line.TextColor3 = color
	about.Text = if found then info.Description else "You have not met this one yet."
	recipeTitle.Text, recipeText.Text = recipes(picked)
end
win.onOpen = M.show
State.onChange(M.show)

return M
