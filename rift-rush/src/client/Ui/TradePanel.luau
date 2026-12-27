--!strict
-- Trading: the menu that finds someone to trade with, the table itself, and your stall.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared.Types)
local Net = require(Shared.Net)
local Creatures = require(Shared.Config.Creatures)
local Mutations = require(Shared.Config.Mutations)
local Swap = require(Shared.Lib.Swap)
local Town = require(script.Parent.Parent.World.Town)
local State = require(script.Parent.Parent.State)
local Audio = require(script.Parent.Parent.Audio)
local Kit = require(script.Parent.Kit)
local Panels = require(script.Parent.Panels)
local Screen = require(script.Parent.Screen)

local TradePanel = {}

type Refs = { Types.CreatureRef }

local ORANGE = Color3.fromRGB(255, 150, 60)
local layer: Frame
local window: Frame? = nil
local deal: any = nil
local readyButton: TextButton? = nil
local asking: Frame? = nil

-- Every different look the player owns, rarest last in the list first.
local function looks(profile: Types.Profile): Refs
	local list: Refs = {}
	for i = #Creatures.list, 1, -1 do
		local id = Creatures.list[i].id
		local entry = profile.creatures[id]
		if entry then
			for m = #Mutations.list, 1, -1 do
				local mut = Mutations.list[m].id
				if entry.muts[mut] then
					table.insert(list, { id = id, mut = mut })
				end
			end
			if entry.muts.none then
				table.insert(list, { id = id, mut = "none" })
			end
		end
	end
	return list
end

-- A creature with its name under it.
local function tile(parent: Instance, ref: Types.CreatureRef?, order: number, size: UDim2, corner: string?, onClick: (() -> ())?)
	local children: { Instance } = {}
	local color = Kit.color.card
	if ref then
		local name, tone = Town.nameOf(ref.id, ref.mut)
		color = tone:Lerp(Kit.color.card, 0.55)
		local shown: { Instance } = {
			Kit.creature(
				ref.id,
				{ mut = ref.mut },
				{ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 1), Size = UDim2.new(1, 0, 1, -24), SizeConstraint = Enum.SizeConstraint.RelativeXY }
			),
			Kit.text({
				Text = name,
				TextSize = if #name > 13 then 12 else 15,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextTruncate = Enum.TextTruncate.AtEnd,
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 5, 1, -7),
				Size = UDim2.new(1, -10, 0, 18),
			}),
		}
		children = shown
		if corner then
			table.insert(
				children,
				Kit.outlined({
					Text = corner,
					TextSize = 19,
					TextXAlignment = Enum.TextXAlignment.Right,
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -8, 0, 3),
					Size = UDim2.fromOffset(50, 22),
					ZIndex = 3,
				})
			)
		end
	end
	if onClick then
		Kit.button({ BackgroundColor3 = color, Size = size, LayoutOrder = order, Radius = 14, Parent = parent }, onClick, children)
	else
		table.insert(children, Kit.corner(14))
		Kit.box({ BackgroundColor3 = color, BackgroundTransparency = if ref then 0 else 0.55, Size = size, LayoutOrder = order, Parent = parent }, children)
	end
end

local function grid(props: { [string]: any }, cell: UDim2): Frame
	return Kit.box(props, { Kit.new("UIGridLayout", { CellSize = cell, CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
end

-- The trading table -----------------------------------------------------------------------

local function shut()
	if window then
		window:Destroy()
		window = nil
	end
	readyButton = nil
end

local function send(offer: Refs)
	State.ask("TradeOffer", offer)
end

local function without(offer: Refs, index: number): Refs
	local copy = table.clone(offer)
	table.remove(copy, index)
	return copy
end

local function draw()
	local profile = State.profile
	shut()
	if not deal or not profile then
		return
	end
	local mine: Refs, theirs: Refs = deal.mine, deal.theirs
	local swapping = deal.phase == "swapping"
	local body = Kit.box({ Position = UDim2.fromOffset(20, 74), Size = UDim2.new(1, -40, 1, -92) })
	window = Kit.box({
		Name = "Table",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.49),
		Size = UDim2.fromOffset(980, 580),
		BackgroundColor3 = Kit.color.panel,
		Active = true,
		Parent = layer,
	}, {
		Kit.corner(26),
		Kit.stroke(5),
		Kit.shine(),
		Kit.banner(`Trading with {deal.with}`, ORANGE),
		Kit.button({
			Text = "X",
			TextSize = 30,
			BackgroundColor3 = Color3.fromRGB(255, 84, 104),
			Radius = 18,
			ZIndex = 5,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 14, 0, -14),
			Size = UDim2.fromOffset(70, 70),
		}, function()
			State.ask("TradeCancel")
		end),
		body,
	})

	local function side(x: number, title: string, offer: Refs, ready: boolean, editable: boolean)
		local color = if ready then Kit.color.mint else Kit.color.soft
		local box = Kit.box({ BackgroundColor3 = Kit.color.cardDeep, Position = UDim2.new(x, if x > 0 then 6 else 0, 0, 0), Size = UDim2.new(0.5, -6, 0, 246), Parent = body }, {
			Kit.corner(20),
			Kit.stroke(4, if ready then Kit.color.mint else Kit.color.ink),
			Kit.text({ Text = title, TextSize = 22, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(16, 6), Size = UDim2.new(1, -140, 0, 30) }),
			Kit.text({
				Text = if ready then "READY" else "choosing",
				TextSize = 18,
				TextColor3 = color,
				TextXAlignment = Enum.TextXAlignment.Right,
				Position = UDim2.new(1, -126, 0, 6),
				Size = UDim2.fromOffset(110, 30),
			}),
		})
		local slots = grid({ Position = UDim2.fromOffset(12, 40), Size = UDim2.new(1, -24, 1, -48), Parent = box }, UDim2.fromOffset(138, 94))
		for i = 1, Swap.SLOTS do
			local ref = offer[i]
			tile(
				slots,
				ref,
				i,
				UDim2.fromOffset(138, 94),
				nil,
				if ref
						and editable
						and not swapping
					then function()
						send(without(mine, i))
					end
					else nil
			)
		end
	end
	side(0, "You give", mine, deal.mineReady, true)
	side(0.5, `{deal.with} gives`, theirs, deal.theirsReady, false)

	-- What you could add.
	Kit.text({ Text = "Your spares", TextSize = 21, Position = UDim2.fromOffset(4, 252), Size = UDim2.fromOffset(200, 28), Parent = body })
	Kit.text({
		Text = "You always keep one of each",
		Font = Kit.body,
		TextSize = 15,
		TextColor3 = Kit.color.soft,
		TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.fromOffset(300, 252),
		Size = UDim2.fromOffset(300, 28),
		Parent = body,
	})
	local spares = Kit.scroll({ Position = UDim2.fromOffset(0, 282), Size = UDim2.new(0, 620, 1, -282), Parent = body }, {
		Kit.pad(4),
		Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(112, 98), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local any = false
	for i, ref in looks(profile) do
		local left = Swap.spare(profile, mine, ref.id, ref.mut)
		if left > 0 then
			any = true
			tile(spares, ref, i, UDim2.fromOffset(112, 98), `x{left}`, function()
				if #mine >= Swap.SLOTS then
					State.toast:fire("The table is full. Tap one to take it back", "info")
				elseif not swapping then
					local copy = table.clone(mine)
					table.insert(copy, ref)
					send(copy)
				end
			end)
		end
	end
	if not any then
		Kit.text({
			Text = "No spares yet. Befriend the same creature twice and the second one can be traded.",
			Font = Kit.body,
			TextSize = 18,
			TextColor3 = Kit.color.soft,
			TextWrapped = true,
			Position = UDim2.fromOffset(10, 300),
			Size = UDim2.fromOffset(580, 60),
			Parent = body,
		})
	end

	-- Ready, with a warning if it looks one-sided.
	local give, get = Swap.worth(mine), Swap.worth(theirs)
	local lopsided = give > 0 and give > get * 3
	local side2 = Kit.box({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 256), Size = UDim2.new(1, -636, 1, -256), Parent = body })
	Kit.text({
		TextSize = 18,
		Font = Kit.body,
		TextColor3 = if lopsided then Kit.color.sun else Kit.color.soft,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, 0, 1, -88),
		Text = if lopsided then "You're giving a lot more than you're getting. Are you sure?" else "Check both sides. Any change clears Ready for you both.",
		Parent = side2,
	})
	readyButton = Kit.button({
		Name = "Ready",
		Text = "",
		TextSize = 32,
		BackgroundColor3 = if deal.mineReady then Kit.color.grey else Kit.color.mint,
		Radius = 22,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -4),
		Size = UDim2.new(1, 0, 0, 76),
		Parent = side2,
	}, function()
		if deal then
			State.ask("TradeReady", not deal.mineReady, deal.rev)
		end
	end)
	TradePanel.step()
end

-- Keeps the countdown and the "have a look first" lock honest.
function TradePanel.step()
	local button = readyButton
	if not deal or not button then
		return
	end
	local now = Workspace:GetServerTimeNow()
	local lock = deal.lockUntil - now
	local text
	if deal.phase == "swapping" then
		text = "Swapping..."
	elseif deal.phase == "count" then
		text = `Wait! ({math.max(1, math.ceil(deal.countEnds - now))})`
	elseif lock > 0 then
		text = `Look first ({math.ceil(lock)})`
	else
		text = if deal.mineReady then "Not ready" else "READY"
	end
	if button.Text ~= text then
		button.Text = text
	end
end

-- Being asked -----------------------------------------------------------------------------

local function asked(userId: number, name: string, seconds: number)
	if asking then
		asking:Destroy()
	end
	local box = Kit.box({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 122),
		Size = UDim2.fromOffset(330, 108),
		BackgroundColor3 = Kit.color.panel,
		Parent = layer,
	}, {
		Kit.corner(20),
		Kit.stroke(4, Kit.color.sun),
		Kit.shine(),
		Kit.text({ Text = `{name} wants to trade`, TextSize = 21, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 0, 30) }),
	})
	asking = box
	local function answer(yes: boolean)
		box:Destroy()
		State.ask("TradeAnswer", userId, yes)
	end
	Kit.button({ Text = "No thanks", TextSize = 20, BackgroundColor3 = Kit.color.grey, Position = UDim2.fromOffset(16, 50), Size = UDim2.fromOffset(140, 46), Parent = box }, function()
		answer(false)
	end)
	Kit.button({ Text = "TRADE", BackgroundColor3 = Kit.color.mint, Position = UDim2.fromOffset(168, 50), Size = UDim2.fromOffset(146, 46), Parent = box }, function()
		answer(true)
	end)
	Audio.play("gem", 0.9)
	task.delay(seconds, function()
		if box.Parent then
			box:Destroy()
		end
	end)
end

-- The menu, and your stall ------------------------------------------------------------------

local function myStall(): Configuration?
	local folder = ReplicatedStorage:FindFirstChild("Stalls")
	if folder then
		for _, stall in folder:GetChildren() do
			if stall:IsA("Configuration") and stall:GetAttribute("Owner") == Players.LocalPlayer.UserId then
				return stall
			end
		end
	end
	return nil
end

local function readGoods(stall: Configuration): Refs
	local goods: Refs = {}
	for _, text in string.split((stall:GetAttribute("Goods") :: string?) or "", ",") do
		local bits = string.split(text, ":")
		if #bits == 3 and Creatures.byId[bits[1]] then
			table.insert(goods, { id = bits[1], mut = bits[2] })
		end
	end
	return goods
end

local function menu(body: Frame, arg: any): () -> ()
	local left = Kit.box({ Size = UDim2.new(0, 400, 1, 0), Parent = body })
	local right = Kit.box(
		{ BackgroundColor3 = Kit.color.cardDeep, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(1, -418, 1, 0), Parent = body },
		{ Kit.corner(22) }
	)
	Kit.text({ Text = "Who's here", TextSize = 25, Size = UDim2.new(1, 0, 0, 32), Parent = left })
	local list = Kit.scroll({ Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 1, -112), Parent = left }, { Kit.pad(4), Kit.list(Enum.FillDirection.Vertical, 8) })
	local market = Workspace:GetAttribute("Market") == true
	Kit.button({
		Text = if market then "Ferry to a normal server" else "Ferry to a trading server",
		TextSize = 22,
		BackgroundColor3 = Kit.color.sky,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 58),
		Parent = left,
	}, function()
		State.ask("Travel")
	end)

	local me = Players.LocalPlayer
	local function people()
		Kit.clear(list)
		local others = 0
		for _, player in Players:GetPlayers() do
			if player ~= me then
				others += 1
				local away = player:GetAttribute("Rift") ~= nil
				Kit.box({ BackgroundColor3 = Kit.color.card, Size = UDim2.new(1, -14, 0, 62), Parent = list }, {
					Kit.corner(16),
					Kit.text({ Text = player.DisplayName, TextSize = 22, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -150, 1, 0) }),
					Kit.button({
						Text = if away then "In a rift" else "Trade",
						TextSize = 20,
						BackgroundColor3 = if away then Kit.color.grey else Kit.color.mint,
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -8, 0.5, 0),
						Size = UDim2.fromOffset(116, 46),
					}, function()
						State.ask("TradeAsk", player.UserId)
					end),
				})
			end
		end
		if others == 0 then
			Kit.text({
				Text = "Nobody else is on this server. Take the ferry to find traders!",
				Font = Kit.body,
				TextSize = 19,
				TextColor3 = Kit.color.soft,
				TextWrapped = true,
				Size = UDim2.new(1, -14, 0, 80),
				Parent = list,
			})
		end
	end
	people()

	local wishing = arg == "wish"
	local view: { stall: () -> () } = { stall = function() end }
	function view.stall()
		Kit.clear(right)
		local stall, profile = myStall(), State.profile
		if not profile then
			return
		end
		if not stall then
			Kit.icon("shop", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 26), Size = UDim2.fromOffset(150, 150), Parent = right })
			Kit.text({ Text = "Your own stall", TextSize = 28, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 182), Size = UDim2.new(1, 0, 0, 36), Parent = right })
			Kit.text({
				Text = "Walk up to a free stall in Skyhaven to set up shop. Put four creatures on show and say who you're looking for.\n\nOnly creatures can be traded, and only spares. Things bought with Robux stay yours.",
				Font = Kit.body,
				TextSize = 18,
				TextColor3 = Kit.color.soft,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextYAlignment = Enum.TextYAlignment.Top,
				Position = UDim2.fromOffset(40, 226),
				Size = UDim2.new(1, -80, 0, 150),
				Parent = right,
			})
			Kit.button({
				Text = "Go to Skyhaven",
				BackgroundColor3 = Kit.color.mint,
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -18),
				Size = UDim2.fromOffset(280, 60),
				Parent = right,
			}, function()
				if State.ask("GoHaven") then
					Panels.close()
				end
			end)
			return
		end
		local goods = readGoods(stall)
		local wish = (stall:GetAttribute("Wish") :: string?) or ""
		for i, name in { "On show", "Looking for" } do
			local on = (i == 2) == wishing
			Kit.button({
				Text = name,
				TextSize = 21,
				BackgroundColor3 = if on then Kit.color.pink else Kit.color.card,
				Position = UDim2.fromOffset(16 + (i - 1) * 160, 14),
				Size = UDim2.fromOffset(150, 46),
				Parent = right,
			}, function()
				wishing = i == 2
				view.stall()
			end)
		end
		Kit.button({
			Text = "Pack up",
			TextSize = 21,
			BackgroundColor3 = Kit.color.grey,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -16, 0, 14),
			Size = UDim2.fromOffset(120, 46),
			Parent = right,
		}, function()
			State.ask("LeaveStall")
		end)
		Kit.text({
			Text = if wishing then "Pick the one creature you want most" else `Pick up to 4 to show off ({#goods} of 4)`,
			Font = Kit.body,
			TextSize = 17,
			TextColor3 = Kit.color.soft,
			Position = UDim2.fromOffset(18, 66),
			Size = UDim2.new(1, -36, 0, 26),
			Parent = right,
		})
		local choices = Kit.scroll({ Position = UDim2.fromOffset(12, 96), Size = UDim2.new(1, -20, 1, -108), Parent = right }, {
			Kit.pad(4),
			Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(112, 98), CellPadding = UDim2.fromOffset(9, 9), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		if wishing then
			for i, creature in Creatures.list do
				tile(choices, { id = creature.id, mut = "none" }, i, UDim2.fromOffset(112, 98), if wish == creature.id then "★" else nil, function()
					State.ask("SetStall", goods, if wish == creature.id then "" else creature.id)
				end)
			end
		else
			for i, ref in looks(profile) do
				local at: number? = nil
				for k, shown in goods do
					if shown.id == ref.id and shown.mut == ref.mut then
						at = k
					end
				end
				tile(choices, ref, i, UDim2.fromOffset(112, 98), if at then "★" else nil, function()
					local copy = table.clone(goods)
					if at then
						table.remove(copy, at)
					elseif #goods >= 4 then
						State.toast:fire("Four is plenty. Tap one to take it down", "info")
						return
					else
						table.insert(copy, ref)
					end
					State.ask("SetStall", copy, wish)
				end)
			end
		end
	end
	view.stall()

	local connections = {
		Players.PlayerAdded:Connect(people),
		Players.PlayerRemoving:Connect(function()
			task.defer(people)
		end),
	}
	local folder = ReplicatedStorage:FindFirstChild("Stalls")
	if folder then
		for _, stall in folder:GetChildren() do
			local pending = false
			table.insert(
				connections,
				stall.AttributeChanged:Connect(function()
					-- Several attributes change together; redraw once.
					if not pending then
						pending = true
						task.defer(function()
							pending = false
							if right.Parent then
								view.stall()
							end
						end)
					end
				end)
			)
		end
	end
	return function()
		for _, connection in connections do
			connection:Disconnect()
		end
	end
end

function TradePanel.start()
	layer = Screen.layer("Trading", 6)
	Panels.add("Trade", "Trade", ORANGE, menu)
	Net.event("TradeAsked").OnClientEvent:Connect(asked)
	Net.event("Trade").OnClientEvent:Connect(function(state: any)
		if state.open then
			if not deal then
				Panels.close()
				if asking then
					asking:Destroy()
				end
			end
			deal = state
		else
			deal = nil
			if state.why ~= "" then
				State.toast:fire(state.why, if state.done then "good" else "info")
			end
			if state.done then
				Audio.play("win")
			end
		end
		draw()
	end)
end

return TradePanel
