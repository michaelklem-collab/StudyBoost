--!strict
-- Screamers and prop guns: the page that sells them, and the panel that uses them.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Pranks = require(Shared.Config.Pranks)
local State = require(Client.State)
local Scares = require(Client.World.Scares)
local Guns = require(Client.World.Guns)
local Kit = require(script.Parent.Kit)
local Panels = require(script.Parent.Panels)
local Hud = require(script.Parent.Hud)

local Shop = {}

local color = Kit.color
local prices: { [string]: string } = {}

local function idOf(product: string): number
	return (ReplicatedStorage:GetAttribute(`Product_{product}`) :: number?) or 0
end

-- Until a price is set, Studio hands things over so they can be tried, and players see
-- that it isn't for sale.
local function price(product: string): (string, boolean)
	if idOf(product) == 0 then
		if RunService:IsStudio() then
			return "Free test", true
		end
		return "Not yet", false
	end
	return prices[product] or "Robux", true
end

local function loadPrices(done: () -> ())
	task.spawn(function()
		local changed = false
		for product in Pranks.products do
			local id = idOf(product)
			if id ~= 0 and not prices[product] then
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(id, Enum.InfoType.Product)
				end)
				if ok and info and info.PriceInRobux then
					prices[product] = `{info.PriceInRobux} Robux`
					changed = true
				end
			end
		end
		if changed then
			done()
		end
	end)
end

local function owned(item: any): boolean
	local me = State.profile
	return item.product == nil or (me ~= nil and me.owned ~= nil and me.owned[item.id] == true)
end

local function ask(name: string, ...: any): (boolean, string?)
	local args = table.pack(...)
	local ok, went, why = pcall(function()
		return Net.request(name):InvokeServer(table.unpack(args, 1, args.n))
	end)
	if not ok then
		return false, "That didn't go through. Try again."
	end
	return went == true, why
end

-- For sale --------------------------------------------------------------------------------------------

function Shop.page(parent: any, tell: (string) -> ()): any
	Kit.text({
		Text = "Yours for good once bought. Friends can turn pranks off. Guns fire blanks: no harm to anyone, and no help down there.",
		TextSize = 15,
		TextColor3 = color.dim,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Size = UDim2.new(1, 0, 0, 38),
		Parent = parent,
	})
	local list = Kit.scroll({ Name = "List", Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 1, -42), Parent = parent }, { Kit.list(Enum.FillDirection.Vertical, 4), Kit.pad(14, 2) })
	local first: any
	local n = 0
	local more = if Kit.touch() then 18 else 0 -- narrower, so the words need another line
	local labels: { [string]: any } = {}
	local function button(row: any, name: string, words: string, x: number, wide: number, tint: Color3?, press: () -> ()): any
		return Kit.button({
			Name = name,
			Text = words,
			TextSize = 17,
			TextColor3 = tint,
			TextXAlignment = Enum.TextXAlignment.Center,
			Boxed = true,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -x, 0.5, 0),
			Size = UDim2.fromOffset(wide, 44),
			Parent = row,
		}, press)
	end
	local function row(title: string, about: string, has: boolean): any
		n += 1
		return Kit.box({ Size = UDim2.new(1, -8, 0, 62 + more), LayoutOrder = n, Parent = list }, {
			Kit.box({ BackgroundColor3 = if has then color.amber else color.line, Position = UDim2.fromOffset(-14, 9), Size = UDim2.new(0, 2, 1, -18) }),
			Kit.text({ Text = title, TextSize = 20, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, -224, 0, 24) }),
			Kit.text({
				Text = about,
				TextSize = 14,
				TextColor3 = color.dim,
				TextWrapped = true,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextYAlignment = Enum.TextYAlignment.Top,
				Position = UDim2.fromOffset(0, 28),
				Size = UDim2.new(1, -224, 0, 32 + more),
			}),
		})
	end
	local function sell(box: any, product: string)
		local words, can = price(product)
		local item = button(box, `Buy_{product}`, words, 0, 118, if can then color.amber else color.dim, function()
			local ok, why = ask("Buy", product)
			if not ok then
				tell(why or "That isn't for sale.")
			end
		end)
		labels[product] = item
		first = first or item
	end
	for _, kind in { "scream", "gun" } do
		n += 1
		Kit.text({
			Text = if kind == "scream" then "SCREAMERS  /  for people in your crew" else "PROP GUNS  /  blanks only",
			Font = Kit.mono,
			TextSize = 14,
			TextColor3 = color.amber,
			TextYAlignment = Enum.TextYAlignment.Bottom,
			Size = UDim2.new(1, 0, 0, 30),
			LayoutOrder = n,
			Parent = list,
		})
		local have, total = 0, 0
		for _, item in Pranks.items do
			if item.kind ~= kind then
				continue
			end
			local has = owned(item)
			if item.product then
				total += 1
				have += if has then 1 else 0
			end
			local box = row(item.name, item.about, has)
			if kind == "scream" then
				local try = button(box, `Try_{item.id}`, "Try it", 126, 90, nil, function()
					if not State.held then
						Scares.play("prank", { id = item.id })
					end
				end)
				first = first or try
			end
			if has then
				if kind == "gun" then
					local using = State.profile.gun == item.id
					button(box, `Use_{item.id}`, if using then "In use" else "Use", 0, 118, if using then color.amber else nil, function()
						Net.request("Draw"):InvokeServer(item.id)
					end)
				else
					button(box, `Have_{item.id}`, if item.product then "Yours" else "Free", 0, 118, color.dim, function()
						tell("Use it from the pranks panel, on somebody in your crew.")
					end)
				end
			else
				sell(box, item.product :: string)
			end
		end
		for _, pack in Pranks.packs do
			if pack.kind == kind and have < total then
				sell(row(pack.name, if have > 0 then `{pack.about} You already have {have} of {total}.` else pack.about, false), pack.product)
			end
		end
	end
	loadPrices(function()
		for product, item in labels do
			if item.Parent then
				item.Text = price(product)
			end
		end
	end)
	return first
end

-- To use --------------------------------------------------------------------------------------------------

local chosen = 1

-- Who can be got: the rest of your crew.
local function friends(): { Player }
	local names: { [string]: boolean } = {}
	for _, crew in State.crews do
		if crew.mine then
			for _, id in crew.ids or {} do
				names[tostring(id)] = true
			end
		end
	end
	local list = {}
	for _, other in Players:GetPlayers() do
		if other ~= Players.LocalPlayer and names[tostring(other.UserId)] then
			table.insert(list, other)
		end
	end
	table.sort(list, function(a: Player, b: Player)
		return a.UserId < b.UserId
	end)
	return list
end

function Shop.panel()
	local panel = Panels.begin("pranks", 0.35)
	local box = Kit.box(
		{ Name = "Pranks", BackgroundColor3 = color.panel, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -30), Size = UDim2.new(0.74, 0, 0.8, 0), Parent = panel },
		{ Kit.stroke(), Kit.pad(26, 18), Kit.new("UISizeConstraint", { MaxSize = Vector2.new(820, 600) }) }
	)
	local others = friends()
	Kit.text({ Text = "PRANKS", TextSize = 26, Size = UDim2.new(0.4, 0, 0, 34), Parent = box })
	local note = Kit.text({
		Text = if #others == 0 then "Nobody else is in your crew. Screamers need a friend." else "Who?",
		TextSize = 16,
		TextColor3 = color.dim,
		TextWrapped = true,
		Position = UDim2.fromOffset(0, 36),
		Size = UDim2.new(1, 0, 0, 26),
		Parent = box,
	})
	chosen = math.clamp(chosen, 1, math.max(1, #others))
	local who = Kit.box({ Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 0, if #others > 0 then 48 else 0), Parent = box })
	local people = {}
	local function mark()
		for i, item in people do
			item.BackgroundColor3 = if i == chosen then color.red else color.panel
		end
	end
	local first: any
	for i, other in others do
		people[i] = Kit.button({
			Name = `Friend{i}`,
			Text = other.DisplayName,
			TextSize = 17,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Boxed = true,
			Position = UDim2.new((i - 1) / 3, 0, 0, 0),
			Size = UDim2.new(1 / 3, -8, 0, 46),
			Parent = who,
		}, function()
			chosen = i
			mark()
		end)
		first = first or people[i]
	end
	mark()
	local top = if #others > 0 then 122 else 70
	local list = Kit.scroll({ Name = "List", Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 1, -top), Parent = box }, { Kit.list(Enum.FillDirection.Vertical, 4), Kit.pad(14, 2) })
	local n = 0
	local more = false
	local function line(name: string, title: string, about: string, words: string, press: () -> ())
		n += 1
		local row = Kit.box({ Size = UDim2.new(1, -8, 0, 54), LayoutOrder = n, Parent = list }, {
			Kit.text({ Text = title, TextSize = 19, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, -150, 0, 24) }),
			Kit.text({ Text = about, TextSize = 14, TextColor3 = color.dim, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(0, 29), Size = UDim2.new(1, -150, 0, 18) }),
		})
		local item = Kit.button({
			Name = name,
			Text = words,
			TextSize = 18,
			TextXAlignment = Enum.TextXAlignment.Center,
			Boxed = true,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(1, 0.5),
			Size = UDim2.fromOffset(130, 44),
			Parent = row,
		}, press)
		first = first or item
	end
	for _, item in Pranks.items do
		if not owned(item) then
			more = true
		elseif item.kind == "gun" then
			local out = Guns.drawn() == item.id
			line(item.id, item.name, item.about, if out then "Put away" else "Take out", function()
				Guns.draw(if out then nil else item.id)
				Panels.close()
				if not out then
					Hud.say("", if Kit.touch() then "Press FIRE. It only sounds real." elseif Kit.gamepad() then "R2 fires. It only sounds real." else "Click to fire. G puts it away.", 4)
				end
			end)
		elseif #others > 0 then
			line(item.id, item.name, item.about, "Scare", function()
				local other = others[chosen]
				local ok, why = ask("Scream", other.UserId, item.id)
				if ok then
					Panels.close()
					Hud.say("", `{other.DisplayName} has no idea.`, 3)
				elseif note.Parent then
					note.Text = why or "Not right now."
					note.TextColor3 = color.amber
				end
			end)
		end
	end
	if more then
		n += 1
		Kit.text({
			Text = "There are more in the main menu, under Scare your friends.",
			TextSize = 15,
			TextColor3 = color.dim,
			TextWrapped = true,
			Size = UDim2.new(1, -8, 0, 36),
			LayoutOrder = n,
			Parent = list,
		})
	end
	Panels.leave(panel)
	Kit.focus(first)
end

function Shop.start()
	Hud.pranksPressed = Shop.panel
end

return Shop
