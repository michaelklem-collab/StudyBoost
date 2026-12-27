--!strict
-- The smaller windows: island, missions, bag, friends, shop, settings.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared.Types)
local Boosts = require(Shared.Config.Boosts)
local Islands = require(Shared.Config.Islands)
local Missions = require(Shared.Config.Missions)
local Shop = require(Shared.Config.Shop)
local Story = require(Shared.Config.Story)
local Vehicles = require(Shared.Config.Vehicles)
local Formulas = require(Shared.Lib.Formulas)
local State = require(script.Parent.Parent.State)
local Atlas = require(script.Parent.Atlas)
local BuildMode = require(script.Parent.BuildMode)
local Kit = require(script.Parent.Kit)
local Panels = require(script.Parent.Panels)

local HomePanels = {}

-- Where each reward cosmetic comes from, for its card in the shop.
local earned: { [string]: string } = {}
for i, chapter in Story.chapters do
	earned[chapter.reward.id] = `Finish journal chapter {i}`
end
for _, milestone in Shop.milestones do
	earned[milestone.id] = `Meet {milestone.species} species`
end

earned.hum = "Hear every echo in the Wilds"
earned.sunset = "Yours from the start"

local GREEN = Color3.fromRGB(76, 190, 104)
local ORANGE = Color3.fromRGB(255, 150, 60)

local function price(coins: number, dust: number, size: number): Frame
	local row = Kit.box({ Size = UDim2.new(1, 0, 0, size) }, { Kit.list(Enum.FillDirection.Horizontal, 12, Enum.HorizontalAlignment.Center) })
	Kit.amount("coin", Formulas.short(coins), size, { LayoutOrder = 1 }).Parent = row
	if dust > 0 then
		Kit.amount("dust", tostring(dust), size, { LayoutOrder = 2 }).Parent = row
	end
	return row
end

-- Island ------------------------------------------------------------------------------

local function island(body: Frame): () -> ()
	local top = Kit.box({ BackgroundColor3 = Kit.color.cardDeep, Size = UDim2.new(1, 0, 0, 108), Parent = body }, { Kit.corner(20) })
	local left = Kit.box({ Position = UDim2.fromOffset(0, 122), Size = UDim2.new(1, -270, 1, -122), Parent = body })
	local themes = Kit.box(
		{ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 122), Size = UDim2.new(0, 254, 1, -122), BackgroundColor3 = Kit.color.cardDeep, Parent = body },
		{ Kit.corner(20) }
	)
	Kit.text({ Text = "Decorations", TextSize = 24, Size = UDim2.new(1, -170, 0, 38), Parent = left })
	Kit.button({
		Text = "Pick things up",
		TextSize = 19,
		BackgroundColor3 = Kit.color.sky,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 0),
		Size = UDim2.fromOffset(160, 38),
		Parent = left,
	}, function()
		BuildMode.start(nil)
	end)
	local grid = Kit.scroll({ Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 1, -46), Parent = left }, {
		Kit.pad(5),
		Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(206, 128), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	return State.watch({ "island", "owned", "level", "coins", "dust" }, function(profile: Types.Profile)
		Kit.clear(top)
		local tier = Islands.tiers[profile.island.tier]
		local nextTier = Islands.tiers[profile.island.tier + 1]
		Kit.text({ Text = `{tier.name} island`, TextSize = 28, Position = UDim2.fromOffset(20, 14), Size = UDim2.new(1, -300, 0, 34), Parent = top })
		Kit.text({
			Text = `Room for {tier.display} creatures and {tier.deco} decorations. {#profile.island.deco} placed.`,
			Font = Kit.body,
			TextSize = 18,
			TextColor3 = Kit.color.soft,
			TextWrapped = true,
			Position = UDim2.fromOffset(20, 50),
			Size = UDim2.new(1, -320, 0, 44),
			Parent = top,
		})
		if nextTier then
			local locked = profile.level < nextTier.level
			Kit.button({
				BackgroundColor3 = if locked then Kit.color.grey else Kit.color.sun,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -16, 0.5, 0),
				Size = UDim2.fromOffset(260, 78),
				Radius = 20,
				Parent = top,
			}, function()
				if State.ask("UpgradeIsland") then
					State.toast:fire("Your island grew!", "good")
				end
			end, {
				Kit.outlined({
					Text = if locked then `Level {nextTier.level} to grow` else `Grow to {nextTier.name}`,
					TextSize = 24,
					TextXAlignment = Enum.TextXAlignment.Center,
					Position = UDim2.fromOffset(0, 8),
					Size = UDim2.new(1, 0, 0, 30),
				}),
				Kit.box({ Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 0, 28) }, { price(nextTier.coins, nextTier.dust, 26) }),
			})
		end

		Kit.clear(grid)
		for i, deco in Islands.decos do
			local have = profile.owned.deco[deco.id] or 0
			local card = Kit.box({ BackgroundColor3 = Kit.color.card, LayoutOrder = i, Parent = grid }, {
				Kit.corner(18),
				Kit.text({ Text = deco.name, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 24) }),
			})
			Kit.box({ Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 22), Parent = card }, { price(deco.coins, 0, 20) })
			Kit.button({
				Text = "Buy",
				TextSize = 19,
				BackgroundColor3 = if profile.coins >= deco.coins then Kit.color.sun else Kit.color.grey,
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 8, 1, -8),
				Size = UDim2.new(0.5, -12, 0, 60),
				Radius = 12,
				Parent = card,
			}, function()
				State.ask("BuyDeco", deco.id)
			end)
			Kit.button({
				Text = if have > 0 then `Place {have}` else "Place",
				TextSize = 18,
				BackgroundColor3 = if have > 0 then Kit.color.mint else Kit.color.grey,
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, -8, 1, -8),
				Size = UDim2.new(0.5, -12, 0, 60),
				Radius = 12,
				Parent = card,
			}, function()
				if have > 0 then
					BuildMode.start(deco.id)
				else
					State.toast:fire("Buy one first", "info")
				end
			end)
		end

		Kit.clear(themes)
		local column = Kit.scroll({ Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 1, -20), Parent = themes }, { Kit.list(Enum.FillDirection.Vertical, 9) })
		Kit.text({ Text = "Sky and music", TextSize = 24, Size = UDim2.new(1, 0, 0, 30), Parent = column })
		for i, theme in Islands.themes do
			local owned = profile.owned.theme[theme.id] == true
			local forSale = theme.product == nil or (Shop.products[theme.product] or 0) ~= 0
			if owned or forSale then
				local using = profile.island.theme == theme.id
				local label = if using then `{theme.name} (on)` elseif owned then theme.name elseif theme.product then `{theme.name}  R$` else `{theme.name}  {theme.coins}`
				Kit.button({ Text = label, TextSize = 19, BackgroundColor3 = theme.sky:Lerp(Kit.color.ink, 0.35), Size = UDim2.new(1, -10, 0, 48), LayoutOrder = i, Parent = column }, function()
					if not owned and theme.product then
						State.ask("BuyProduct", theme.product)
					else
						State.ask("SetTheme", theme.id)
					end
				end)
			end
		end
	end)
end

-- Missions ------------------------------------------------------------------------------

local function missions(body: Frame): () -> ()
	local gift = Kit.box({ BackgroundColor3 = Kit.color.cardDeep, Size = UDim2.new(1, 0, 0, 86), Parent = body }, { Kit.corner(20) })
	local list = Kit.box({ Position = UDim2.fromOffset(0, 98), Size = UDim2.new(1, 0, 1, -98), Parent = body }, { Kit.list(Enum.FillDirection.Vertical, 9) })
	return State.watch({ "daily" }, function(profile)
		Kit.clear(gift)
		Kit.icon("gift", { Position = UDim2.fromOffset(12, 6), Size = UDim2.fromOffset(74, 74), Parent = gift })
		Kit.text({ Text = "Daily gift", TextSize = 25, Position = UDim2.fromOffset(100, 12), Size = UDim2.new(1, -300, 0, 30), Parent = gift })
		Kit.text({
			Text = "One a day. Miss a day and nothing is lost.",
			Font = Kit.body,
			TextSize = 17,
			TextColor3 = Kit.color.soft,
			Position = UDim2.fromOffset(100, 44),
			Size = UDim2.new(1, -300, 0, 26),
			Parent = gift,
		})
		Kit.button({
			Text = if profile.daily.bonus then "Opened" else "OPEN",
			BackgroundColor3 = if profile.daily.bonus then Kit.color.grey else Kit.color.sun,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -16, 0.5, 0),
			Size = UDim2.fromOffset(160, 58),
			Parent = gift,
		}, function()
			if not profile.daily.bonus and State.ask("ClaimDaily") then
				State.toast:fire("A little something from your island", "good")
			end
		end)

		Kit.clear(list)
		for i, state in profile.daily.missions do
			local mission = Missions.byId[state.id]
			if mission then
				local done = state.progress >= mission.goal
				local bar, setBar = Kit.bar({ Position = UDim2.fromOffset(18, 50), Size = UDim2.new(1, -420, 0, 20) }, if done then Kit.color.mint else Kit.color.sky)
				setBar(state.progress / mission.goal)
				local boost = if mission.boost then Boosts.byId[mission.boost] else nil
				local card = Kit.box({ BackgroundColor3 = Kit.color.card, Size = UDim2.new(1, 0, 0, 87), LayoutOrder = i, Parent = list }, {
					Kit.corner(18),
					Kit.text({
						Text = mission.text .. (if i == 4 then "  (with others, optional)" else ""),
						TextSize = 22,
						TextTruncate = Enum.TextTruncate.AtEnd,
						Position = UDim2.fromOffset(18, 12),
						Size = UDim2.new(1, -350, 0, 28),
					}),
					bar,
					Kit.text({ Text = `{state.progress}/{mission.goal}`, TextSize = 18, TextColor3 = Kit.color.soft, Position = UDim2.new(1, -394, 0, 48), Size = UDim2.fromOffset(70, 24) }),
				})
				-- Nothing to press until it's finished; the bar says how far there is to go.
				if state.claimed then
					Kit.text({
						Text = "Done!",
						TextSize = 24,
						TextColor3 = Kit.color.mint,
						TextXAlignment = Enum.TextXAlignment.Center,
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -14, 0.5, 0),
						Size = UDim2.fromOffset(130, 56),
						Parent = card,
					})
				elseif done then
					Kit.button({
						Text = "CLAIM",
						BackgroundColor3 = Kit.color.mint,
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -14, 0.5, 0),
						Size = UDim2.fromOffset(130, 56),
						Parent = card,
					}, function()
						State.ask("ClaimMission", state.id)
					end)
				end
				local prize = Kit.box(
					{ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -156, 0.5, 0), Size = UDim2.fromOffset(160, 60), Parent = card },
					{ Kit.list(Enum.FillDirection.Vertical, 2, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center) }
				)
				price(mission.coins, mission.dust, 24).Parent = prize
				if boost then
					Kit.text({
						Text = `+ {boost.name}`,
						TextSize = 17,
						TextColor3 = boost.color,
						TextXAlignment = Enum.TextXAlignment.Center,
						Size = UDim2.new(1, 0, 0, 22),
						LayoutOrder = 3,
						Parent = prize,
					})
				end
			end
		end
	end)
end

-- More, bag, friends, shop, settings -----------------------------------------------------

local function more(body: Frame): () -> ()
	Kit.list(Enum.FillDirection.Horizontal, 14, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center).Parent = body
	local entries = { { "Trade", "trade", ORANGE }, { "Friends", "friends", Kit.color.sky }, { "Bag", "bag", GREEN }, { "Shop", "shop", Kit.color.pink }, { "Settings", "settings", Kit.color.grey } }
	for i, entry in entries do
		local name, icon, color = entry[1] :: string, entry[2] :: string, entry[3] :: Color3
		Kit.button({ BackgroundColor3 = color, Size = UDim2.fromOffset(174, 260), LayoutOrder = i, Radius = 28, Parent = body }, function()
			Panels.show(name)
		end, {
			Kit.icon(icon, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 24), Size = UDim2.fromOffset(136, 136) }),
			Kit.outlined(
				{ Text = name, TextSize = 31, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -22), Size = UDim2.new(1, 0, 0, 40) },
				4
			),
		})
	end
	return function() end
end

local function bag(body: Frame): () -> ()
	local list = Kit.box({ Size = UDim2.fromScale(1, 1), Parent = body }, { Kit.list(Enum.FillDirection.Vertical, 12) })
	return State.watch({ "boosts" }, function(profile)
		Kit.clear(list)
		for i, boost in Boosts.list do
			local count = profile.boosts[boost.id] or 0
			Kit.box({ BackgroundColor3 = Kit.color.card, Size = UDim2.new(1, 0, 0, 110), LayoutOrder = i, Parent = list }, {
				Kit.corner(20),
				Kit.icon(boost.id, { Position = UDim2.fromOffset(16, 10), Size = UDim2.fromOffset(90, 90) }),
				Kit.text({ Text = boost.name, TextSize = 28, TextColor3 = boost.color, Position = UDim2.fromOffset(124, 18), Size = UDim2.new(1, -260, 0, 34) }),
				Kit.text({ Text = boost.text, Font = Kit.body, TextSize = 19, TextColor3 = Kit.color.soft, Position = UDim2.fromOffset(124, 56), Size = UDim2.new(1, -260, 0, 28) }),
				Kit.text({ Text = `x{count}`, TextSize = 40, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -140, 0, 0), Size = UDim2.new(0, 116, 1, 0) }),
			})
		end
		Kit.text({
			Text = "Snacks come from missions and every third level. Use them inside a rift, from the buttons at the top right.",
			Font = Kit.body,
			TextSize = 18,
			TextColor3 = Kit.color.soft,
			TextWrapped = true,
			Size = UDim2.new(1, 0, 0, 50),
			LayoutOrder = 9,
			Parent = list,
		})
	end)
end

local function friends(body: Frame): () -> ()
	local me = Players.LocalPlayer
	Kit.text({
		Text = "Escape together for up to +30% loot, and +10% more with Roblox friends.",
		Font = Kit.body,
		TextSize = 18,
		TextColor3 = Kit.color.soft,
		TextWrapped = true,
		Size = UDim2.new(1, -250, 0, 54),
		Parent = body,
	})
	Kit.button(
		{ Text = "Invite friends", BackgroundColor3 = Kit.color.mint, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(230, 54), Parent = body },
		function()
			local ok, can = pcall(function()
				return SocialService:CanSendGameInviteAsync(me)
			end)
			if ok and can then
				pcall(function()
					SocialService:PromptGameInvite(me)
				end)
			else
				State.toast:fire("Invites aren't available on this account", "info")
			end
		end
	)
	local list = Kit.scroll({ Position = UDim2.fromOffset(0, 68), Size = UDim2.new(1, 0, 1, -68), Parent = body }, { Kit.list(Enum.FillDirection.Vertical, 8) })
	local function draw()
		Kit.clear(list)
		local others = 0
		for _, player in Players:GetPlayers() do
			if player ~= me then
				others += 1
				Kit.box({ BackgroundColor3 = Kit.color.card, Size = UDim2.new(1, -12, 0, 66), Parent = list }, {
					Kit.corner(18),
					Kit.text({
						Text = `{player.DisplayName}  ·  level {player:GetAttribute("Level") or 1}`,
						TextSize = 24,
						TextTruncate = Enum.TextTruncate.AtEnd,
						Position = UDim2.fromOffset(20, 0),
						Size = UDim2.new(1, -220, 1, 0),
					}),
					Kit.button(
						{ Text = "Visit island", TextSize = 21, BackgroundColor3 = GREEN, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(170, 48) },
						function()
							if State.ask("Visit", player.UserId) then
								Panels.close()
							end
						end
					),
				})
			end
		end
		if others == 0 then
			Kit.text({
				Text = "Just you here so far. Invite someone to show off your island!",
				TextSize = 22,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextWrapped = true,
				Size = UDim2.new(1, 0, 0, 120),
				Parent = list,
			})
		end
	end
	draw()
	local added = Players.PlayerAdded:Connect(draw)
	local removed = Players.PlayerRemoving:Connect(function()
		task.defer(draw)
	end)
	return function()
		added:Disconnect()
		removed:Disconnect()
	end
end

-- What a cosmetic looks like, on its card.
local function preview(kind: string, id: string, colors: { Color3 }, profile: Types.Profile): Instance
	local frame = { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(112, 104) }
	if kind == "hat" then
		local entry = profile.creatures[profile.companion.id]
		return Kit.creature(profile.companion.id, { mut = profile.companion.mut, stage = if entry then entry.stage else 1, hat = id }, frame)
	elseif kind == "portal" then
		return Kit.portal(colors, frame)
	elseif kind == "aura" then
		return Kit.sparkles(colors, frame)
	elseif kind == "paint" then
		-- A swatch: the body colour with a band of the trim.
		local tin = Kit.box({
			BackgroundColor3 = colors[1],
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.84, 0.84),
			ClipsDescendants = true,
			Parent = Kit.box(frame),
		}, {
			Kit.corner(16),
			Kit.stroke(3),
			Kit.box({ BackgroundColor3 = colors[2], AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.74), Size = UDim2.fromScale(1, 0.16) }),
			Kit.box({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.72, Position = UDim2.fromScale(0.07, 0.12), Size = UDim2.fromScale(0.86, 0.17) }, { Kit.corner(10) }),
		})
		return tin.Parent :: GuiObject
	elseif kind == "skin" then
		-- Shown on the car it would go on.
		local mine = profile.equipped.vehicle
		frame.Size = UDim2.fromOffset(180, 108)
		return Atlas.picture(if Vehicles.byId[mine].mode == "land" then mine else "buggy", id, profile.equipped.paint, frame)
	end
	local keys = {}
	for i, c in colors do
		table.insert(keys, ColorSequenceKeypoint.new(if #colors > 1 then (i - 1) / (#colors - 1) else 0, c))
	end
	if #keys == 1 then
		table.insert(keys, ColorSequenceKeypoint.new(1, colors[1]))
	end
	local ribbon = Kit.box({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 44), Size = UDim2.new(1, -36, 0, 34), BackgroundColor3 = Color3.new(1, 1, 1), Rotation = -4 }, {
		Kit.corner(17),
		Kit.stroke(3),
		Kit.new("UIGradient", { Color = ColorSequence.new(keys) }),
	})
	if kind == "title" then
		Kit.outlined({ Text = id, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), Parent = ribbon })
	end
	return ribbon
end

-- Real prices, straight from Roblox, so the card always says what you'd pay.
local prices: { [string]: string } = {}

local function robux(product: string): string
	return prices[product] or (if (Shop.products[product] or 0) == 0 then "Free test" else "Robux")
end

local function loadPrices(done: () -> ())
	task.spawn(function()
		local changed = false
		for product, id in Shop.products do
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

local function onSale(product: string?): boolean
	return product ~= nil and ((Shop.products[product] or 0) ~= 0 or RunService:IsStudio())
end

local shopTab = "hat"

local function shop(body: Frame, arg: any): () -> ()
	local tabs: { { id: string, name: string } } = {}
	for _, pack in Shop.packs do
		if onSale(pack.product) then
			tabs = { { id = "special", name = "Special" } }
		end
	end
	for _, tab in
		{
			{ id = "hat", name = "Hats" },
			{ id = "aura", name = "Auras" },
			{ id = "trail", name = "Trails" },
			{ id = "portal", name = "Portals" },
			{ id = "title", name = "Titles" },
			{ id = "paint", name = "Paint" },
			{ id = "skin", name = "Bodies" },
		}
	do
		table.insert(tabs, tab)
	end
	local tab: string = if type(arg) == "string" then arg else shopTab
	local bar = Kit.box({ Size = UDim2.new(1, 0, 0, 52), Parent = body }, { Kit.list(Enum.FillDirection.Horizontal, 10) })
	local scroll = Kit.scroll({ Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 1, -90), Parent = body }, {
		Kit.pad(5),
		Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(217, 210), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	Kit.text({
		Text = "Looks only. Nothing here makes you stronger, and nothing is random.",
		Font = Kit.body,
		TextSize = 17,
		TextColor3 = Kit.color.soft,
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 24),
		Parent = body,
	})

	local function card(order: number, name: string, line: string, picture: Instance, label: string, color: Color3, fn: () -> ())
		Kit.box({ BackgroundColor3 = Kit.color.card, LayoutOrder = order, Parent = scroll }, {
			Kit.corner(22),
			Kit.shine(),
			picture,
			Kit.text({
				Text = name,
				TextSize = 20,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Position = UDim2.fromOffset(8, 112),
				Size = UDim2.new(1, -16, 0, 26),
			}),
			Kit.text({
				Text = line,
				Font = Kit.body,
				TextSize = 13,
				TextColor3 = Kit.color.soft,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Position = UDim2.fromOffset(8, 136),
				Size = UDim2.new(1, -16, 0, 18),
			}),
			Kit.button({ Text = label, TextSize = 20, BackgroundColor3 = color, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, -28, 0, 44) }, fn),
		})
	end

	local view: { draw: (Types.Profile) -> () } = { draw = function() end }
	-- The hat it comes with, or the car it dresses up.
	local function packPreview(pack: Shop.Pack, profile: Types.Profile): Instance
		local hat, skin, paint = "", "", "sunset"
		for _, gift in pack.gives do
			if gift.kind == "hat" then
				hat = gift.id
			elseif gift.kind == "skin" then
				skin = gift.id
			elseif gift.kind == "paint" then
				paint = gift.id
			end
		end
		if skin ~= "" then
			return Atlas.picture("roadster", skin, paint, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(220, 116) })
		end
		return preview("hat", hat, pack.colors, profile)
	end

	local function special(profile: Types.Profile)
		-- Bundles say exactly what is in them, in full, before anyone taps.
		for i, pack in Shop.packs do
			if onSale(pack.product) then
				local all = true
				for _, gift in pack.gives do
					all = all and (profile.owned :: any)[gift.kind][gift.id] == true
				end
				Kit.box({ BackgroundColor3 = pack.colors[1]:Lerp(Kit.color.card, 0.5), LayoutOrder = i, Parent = scroll }, {
					Kit.corner(24),
					Kit.stroke(4, pack.colors[1]),
					Kit.shine(),
					packPreview(pack, profile),
					Kit.text({ Text = pack.name, TextSize = 27, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(8, 114), Size = UDim2.new(1, -16, 0, 32) }),
					Kit.text({
						Text = pack.text,
						Font = Kit.body,
						TextSize = 16,
						TextWrapped = true,
						TextXAlignment = Enum.TextXAlignment.Center,
						Position = UDim2.fromOffset(16, 148),
						Size = UDim2.new(1, -32, 0, 66),
					}),
					Kit.button({
						Text = if all then "Yours!" else robux(pack.product),
						BackgroundColor3 = if all then Kit.color.grey else Kit.color.sun,
						AnchorPoint = Vector2.new(0.5, 1),
						Position = UDim2.new(0.5, 0, 1, -14),
						Size = UDim2.new(1, -36, 0, 54),
					}, function()
						if not all then
							State.ask("BuyProduct", pack.product)
						end
					end),
				})
			end
		end
		for product, show in Shop.shows do
			if onSale(product) then
				Kit.box({ BackgroundColor3 = Kit.color.card, LayoutOrder = 50, Parent = scroll }, {
					Kit.corner(24),
					Kit.stroke(4, Kit.color.pink),
					Kit.shine(),
					Kit.icon("popper", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(104, 104) }),
					Kit.text({ Text = show.name, TextSize = 27, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(8, 114), Size = UDim2.new(1, -16, 0, 32) }),
					Kit.text({
						Text = show.text,
						Font = Kit.body,
						TextSize = 16,
						TextWrapped = true,
						TextXAlignment = Enum.TextXAlignment.Center,
						Position = UDim2.fromOffset(16, 148),
						Size = UDim2.new(1, -32, 0, 66),
					}),
					Kit.button(
						{ Text = robux(product), BackgroundColor3 = Kit.color.sun, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.new(1, -36, 0, 54) },
						function()
							State.ask("BuyProduct", product)
						end
					),
				})
			end
		end
	end

	function view.draw(profile: Types.Profile)
		Kit.clear(bar)
		Kit.clear(scroll)
		local layout = scroll:FindFirstChildOfClass("UIGridLayout") :: UIGridLayout
		layout.CellSize = if tab == "special" then UDim2.fromOffset(298, 290) else UDim2.fromOffset(217, 210)
		for i, entry in tabs do
			Kit.button({
				Text = entry.name,
				TextSize = 22,
				BackgroundColor3 = if entry.id == tab then Kit.color.pink elseif entry.id == "special" then Kit.color.sun else Kit.color.cardDeep,
				Size = UDim2.fromOffset(108, 48),
				LayoutOrder = i,
				Parent = bar,
			}, function()
				tab = entry.id
				shopTab = tab
				view.draw(State.profile :: Types.Profile)
			end)
		end
		if tab == "special" then
			special(profile)
			return
		end
		for i, cosmetic in Shop.cosmetics do
			if cosmetic.kind == tab then
				local owned = (profile.owned :: any)[cosmetic.kind][cosmetic.id] == true
				local worn = (profile.equipped :: any)[cosmetic.kind] == cosmetic.id
				local sale = onSale(cosmetic.product)
				if owned or cosmetic.coins > 0 or sale or cosmetic.product == nil then
					local label = if worn
						then (if tab == "paint" then "On your car" else "Take off")
						elseif owned then "Wear"
						elseif cosmetic.coins > 0 then `{cosmetic.coins} coins`
						elseif sale then robux(cosmetic.product :: string)
						else "Earn it"
					local color = if worn then Kit.color.grey elseif owned then Kit.color.mint elseif cosmetic.coins > 0 or sale then Kit.color.sun else Kit.color.cardDeep
					local how = if cosmetic.product then "Special" elseif cosmetic.coins > 0 then Shop.kinds[cosmetic.kind] else earned[cosmetic.id] or "A reward"
					card(i, cosmetic.name, how, preview(cosmetic.kind, cosmetic.id, cosmetic.colors, profile), label, color, function()
						if worn and tab == "paint" then
							State.toast:fire("Pick another colour to change it", "info")
						elseif owned then
							State.ask("EquipCosmetic", cosmetic.kind, if worn then "" else cosmetic.id)
						elseif cosmetic.coins > 0 then
							State.ask("BuyCosmetic", cosmetic.id)
						elseif sale then
							State.ask("BuyProduct", cosmetic.product)
						else
							State.toast:fire(how, "info")
						end
					end)
				end
			end
		end
		if tab == "title" then
			local titles: { string } = {}
			for title in profile.owned.title do
				table.insert(titles, title)
			end
			table.sort(titles)
			for i, title in titles do
				local worn = profile.equipped.title == title
				card(
					i,
					title,
					"Worn above your head",
					preview("title", title, { Kit.color.sun, Kit.color.pink }, profile),
					if worn then "Take off" else "Wear",
					if worn then Kit.color.grey else Kit.color.mint,
					function()
						State.ask("EquipCosmetic", "title", if worn then "" else title)
					end
				)
			end
			if #titles == 0 then
				card(1, "No titles yet", "Meet creatures and read pages", preview("title", "", { Kit.color.grey, Kit.color.soft }, profile), "How?", Kit.color.cardDeep, function()
					State.toast:fire("Meet 3 species, or finish a journal chapter", "info")
				end)
			end
		end
	end
	loadPrices(function()
		if scroll.Parent and State.profile then
			view.draw(State.profile)
		end
	end)
	return State.watch({ "owned", "equipped", "companion" }, view.draw)
end

local function settings(body: Frame): () -> ()
	local list = Kit.box({ Size = UDim2.fromScale(1, 1), Parent = body }, { Kit.list(Enum.FillDirection.Vertical, 12) })
	local rows = {
		{ key = "music", name = "Music", text = "The little music box" },
		{ key = "sfx", name = "Sounds", text = "Boops, coins and bounces" },
		{ key = "trades", name = "Trade requests", text = "Let other players ask you to trade" },
		{ key = "lowfx", name = "Smoother play", text = "Fewer effects and shorter views, for older phones" },
	}
	return State.watch({ "settings" }, function(profile)
		Kit.clear(list)
		for i, row in rows do
			local on = (profile.settings :: any)[row.key] == true
			Kit.box({ BackgroundColor3 = Kit.color.card, Size = UDim2.new(1, 0, 0, 90), LayoutOrder = i, Parent = list }, {
				Kit.corner(20),
				Kit.text({ Text = row.name, TextSize = 28, Position = UDim2.fromOffset(24, 14), Size = UDim2.new(1, -220, 0, 34) }),
				Kit.text({ Text = row.text, Font = Kit.body, TextSize = 18, TextColor3 = Kit.color.soft, Position = UDim2.fromOffset(24, 48), Size = UDim2.new(1, -220, 0, 26) }),
				Kit.button({
					Text = if on then "ON" else "OFF",
					BackgroundColor3 = if on then Kit.color.mint else Kit.color.grey,
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -20, 0.5, 0),
					Size = UDim2.fromOffset(140, 58),
				}, function()
					State.ask("SetSetting", row.key, not on)
				end),
			})
		end
	end)
end

function HomePanels.start()
	Panels.add("Island", "My island", GREEN, island)
	Panels.add("Missions", "Today's missions", ORANGE, missions)
	Panels.add("More", "More", Kit.color.grey, more)
	Panels.add("Bag", "Bag", ORANGE, bag)
	Panels.add("Friends", "Friends", Kit.color.sky, friends)
	Panels.add("Shop", "Shop", Kit.color.pink, shop)
	Panels.add("Settings", "Settings", Kit.color.grey, settings)
end

return HomePanels
