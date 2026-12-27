--!strict
-- Pick a world and depth, see today's twist, or join someone else's rift.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Creatures = require(Shared.Config.Creatures)
local Mutations = require(Shared.Config.Mutations)
local Rarities = require(Shared.Config.Rarities)
local Worlds = require(Shared.Config.Worlds)
local Formulas = require(Shared.Lib.Formulas)
local Odds = require(Shared.Lib.Odds)
local State = require(script.Parent.Parent.State)
local Kit = require(script.Parent.Kit)
local Panels = require(script.Parent.Panels)

local RiftPanel = {}

local function percent(chance: number): string
	return if chance >= 0.1 then string.format("%.0f%%", chance * 100) elseif chance >= 0.01 then string.format("%.1f%%", chance * 100) else string.format("%.2f%%", chance * 100)
end

-- The world on show. Remembered between visits.
local chosen = "jungle"

local function go(depth: number)
	Panels.close()
	State.ask("StartRift", chosen, depth)
end

local function build(body: Frame): () -> ()
	local profile = State.profile
	if not profile then
		return function() end
	end
	local today = State.today()

	-- Worlds, down the left. Tap one to see its depths.
	local world = Worlds.byId[chosen]
	local worlds = Kit.box({ Size = UDim2.new(0, 250, 1, 0), Parent = body }, { Kit.list(Enum.FillDirection.Vertical, 12) })
	for i, other in Worlds.list do
		local picked = other.id == chosen
		local unlocked = profile.rank >= other.depths[1].rank
		local met = 0
		for _, id in other.creatures do
			if profile.creatures[id] then
				met += 1
			end
		end
		Kit.button({
			Name = `World_{other.id}`,
			BackgroundColor3 = if unlocked then other.color else other.color:Lerp(Kit.color.cardDeep, 0.6),
			Size = UDim2.new(1, 0, 0, if picked then 206 else 120),
			LayoutOrder = i,
			ClipsDescendants = true,
			Radius = 22,
			Edge = if picked then { 5, Color3.new(1, 1, 1) } else nil,
			Parent = worlds,
		}, function()
			if chosen ~= other.id then
				chosen = other.id
				Panels.refresh()
			end
		end, {
			Kit.creature(
				other.teaser,
				{ silhouette = not profile.creatures[other.teaser] },
				{ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -2), Size = if picked then UDim2.fromOffset(134, 134) else UDim2.fromOffset(84, 84) }
			),
			Kit.outlined({ Text = other.name, TextSize = 27, Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -20, 0, 32) }),
			Kit.outlined({
				Text = if unlocked then `{met} of {#other.creatures} met` else `Portal Rank {other.depths[1].rank}`,
				TextSize = 18,
				Position = UDim2.fromOffset(16, 42),
				Size = UDim2.new(1, -20, 0, 24),
			}, 2),
			Kit.outlined({
				Text = other.tagline,
				Font = Kit.body,
				TextSize = 17,
				TextWrapped = true,
				Visible = picked,
				TextYAlignment = Enum.TextYAlignment.Top,
				Position = UDim2.fromOffset(16, 72),
				Size = UDim2.fromOffset(120, 110),
			}, 2),
		})
	end

	local right = Kit.box({ Position = UDim2.fromOffset(270, 0), Size = UDim2.new(1, -270, 1, 0), Parent = body })
	local visitor = Creatures.byId[today.visitors[chosen]]
	Kit.box({ BackgroundColor3 = Kit.color.cardDeep, Size = UDim2.new(1, 0, 0, 104), Parent = right }, {
		Kit.corner(20),
		Kit.text({ Text = `Today: {today.modifier.name}`, TextSize = 26, TextColor3 = Kit.color.sun, Position = UDim2.fromOffset(20, 14), Size = UDim2.new(1, -140, 0, 30) }),
		Kit.text({
			Text = `{today.modifier.text}. {visitor.name} is visiting {world.name}, so you'll meet more of them.`,
			Font = Kit.body,
			TextSize = 18,
			TextColor3 = Kit.color.soft,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(20, 48),
			Size = UDim2.new(1, -150, 0, 46),
		}),
		Kit.creature(visitor.id, {}, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(100, 100) }),
	})

	local depths = Kit.box({ Position = UDim2.fromOffset(0, 118), Size = UDim2.new(1, 0, 0, 150), Parent = right }, { Kit.list(Enum.FillDirection.Horizontal, 12) })
	local colors = { Kit.color.mint, Kit.color.sun, Kit.color.pink }
	for i, depth in world.depths do
		local unlocked = profile.rank >= depth.rank
		local children: { Instance } = {
			Kit.outlined({ Text = depth.name, TextSize = 29, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 34) }),
		}
		if unlocked then
			table.insert(
				children,
				Kit.outlined({
					Text = if depth.luck == 1 then "A gentle start" else string.format("Coins x%.1f\nRares x%.1f", depth.coins, depth.luck),
					TextSize = 21,
					TextXAlignment = Enum.TextXAlignment.Center,
					Position = UDim2.fromOffset(0, 48),
					Size = UDim2.new(1, 0, 0, 48),
				}, 2)
			)
			table.insert(children, Kit.outlined({ Text = "GO!", TextSize = 34, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 98), Size = UDim2.new(1, 0, 0, 38) }, 4))
		else
			table.insert(children, Kit.icon("lock", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 44), Size = UDim2.fromOffset(60, 60) }))
			table.insert(
				children,
				Kit.outlined({ Text = `Portal Rank {depth.rank}`, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 108), Size = UDim2.new(1, 0, 0, 26) }, 2)
			)
		end
		Kit.button({ BackgroundColor3 = if unlocked then colors[i] else Kit.color.grey, Size = UDim2.new(1 / 3, -8, 1, 0), LayoutOrder = i, Radius = 22, Parent = depths }, function()
			if unlocked then
				go(i)
			else
				State.toast:fire(`You're Portal Rank {profile.rank}. Escape rifts to climb`, "info")
			end
		end, children)
	end

	local bar, setBar = Kit.bar({ Position = UDim2.fromOffset(170, 286), Size = UDim2.new(1, -330, 0, 18) }, Kit.color.pink)
	bar.Parent = right
	setBar(profile.rankXp / Formulas.xpForRank(profile.rank))
	Kit.text({ Text = `Portal Rank {profile.rank}`, TextSize = 22, Position = UDim2.fromOffset(4, 280), Size = UDim2.fromOffset(160, 30), Parent = right })
	Kit.button({
		Text = "See the odds",
		TextSize = 19,
		BackgroundColor3 = Kit.color.card,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 276),
		Size = UDim2.fromOffset(144, 40),
		Parent = right,
	}, function()
		Panels.show("Odds")
	end)

	-- Rifts other players have open right now.
	local listing = ReplicatedStorage:FindFirstChild("Rifts")
	local holder = Kit.scroll({ Position = UDim2.fromOffset(0, 328), Size = UDim2.new(1, 0, 1, -328), Parent = right }, { Kit.list(Enum.FillDirection.Vertical, 8) })
	local alive = true
	local shown = ""
	local function refresh()
		local open: { Configuration } = {}
		local all: { Instance } = if listing then listing:GetChildren() else {}
		for _, info in all do
			if info:IsA("Configuration") and info:GetAttribute("Open") then
				table.insert(open, info)
			end
		end
		local key = ""
		for _, info in open do
			key ..= `{info.Name}:{info:GetAttribute("Members")},`
		end
		if key == shown and #holder:GetChildren() > 1 then
			return
		end
		shown = key
		Kit.clear(holder)
		if #open == 0 then
			Kit.text({
				Text = "Nobody has a rift open right now. Start one and friends can join you.",
				Font = Kit.body,
				TextSize = 18,
				TextColor3 = Kit.color.soft,
				TextWrapped = true,
				Size = UDim2.new(1, 0, 0, 50),
				Parent = holder,
			})
		end
		for _, info in open do
			local where = Worlds.byId[info:GetAttribute("World") :: string]
			Kit.box({ BackgroundColor3 = Kit.color.card, Size = UDim2.new(1, -12, 0, 60), Parent = holder }, {
				Kit.corner(18),
				Kit.text({
					Text = `{info:GetAttribute("Host")}'s {where.name} rift  ({info:GetAttribute("Members")} inside)`,
					TextColor3 = where.color:Lerp(Kit.color.text, 0.45),
					TextSize = 22,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Position = UDim2.fromOffset(18, 0),
					Size = UDim2.new(1, -160, 1, 0),
				}),
				Kit.button({ Text = "JOIN", BackgroundColor3 = Kit.color.mint, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(120, 46) }, function()
					Panels.close()
					State.ask("JoinRift", tonumber(info.Name))
				end),
			})
		end
	end
	task.spawn(function()
		while alive do
			refresh()
			task.wait(1)
		end
	end)
	return function()
		alive = false
	end
end

-- The exact numbers the server rolls with, from the same functions.
local function odds(body: Frame): () -> ()
	local today = State.today()
	local world = Worlds.byId[chosen]
	local columns = Kit.box({ Size = UDim2.new(1, 0, 1, -44), Parent = body }, { Kit.list(Enum.FillDirection.Horizontal, 14) })
	for i, depth in world.depths do
		local column = Kit.box(
			{ BackgroundColor3 = Kit.color.cardDeep, Size = UDim2.new(0.25, -11, 1, 0), LayoutOrder = i, Parent = columns },
			{ Kit.corner(18), Kit.pad(14), Kit.list(Enum.FillDirection.Vertical, 8) }
		)
		Kit.text({ Text = depth.name, TextSize = 24, TextColor3 = Kit.color.sun, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 0, Parent = column })
		for j, entry in Odds.rarities(world.creatures, depth.luck) do
			Kit.box({ Size = UDim2.new(1, 0, 0, 30), LayoutOrder = j, Parent = column }, {
				Kit.text({ Text = entry.id, TextSize = 20, TextColor3 = Rarities.byId[entry.id].color, Size = UDim2.fromScale(1, 1) }),
				Kit.text({ Text = percent(entry.chance), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromScale(1, 1) }),
			})
		end
	end
	local column = Kit.box(
		{ BackgroundColor3 = Kit.color.cardDeep, Size = UDim2.new(0.25, -11, 1, 0), LayoutOrder = 9, Parent = columns },
		{ Kit.corner(18), Kit.pad(14), Kit.list(Enum.FillDirection.Vertical, 8) }
	)
	Kit.text({ Text = "Mutations", TextSize = 24, TextColor3 = Kit.color.sun, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 0, Parent = column })
	for j, mutation in Mutations.list do
		Kit.box({ Size = UDim2.new(1, 0, 0, 30), LayoutOrder = j, Parent = column }, {
			Kit.text({ Text = mutation.name, TextSize = 20, TextColor3 = mutation.color:Lerp(Kit.color.text, 0.4), Size = UDim2.fromScale(1, 1) }),
			Kit.text({ Text = `1 in {math.round(mutation.oneIn / today.modifier.mutation)}`, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromScale(1, 1) }),
		})
	end
	Kit.text({
		Text = `In {world.name}, per wild creature, before lucky companions or clovers. After 3 rifts with nobody new, someone you haven't met will show up. Odds are never for sale.`,
		Font = Kit.body,
		TextSize = 16,
		TextColor3 = Kit.color.soft,
		TextWrapped = true,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 38),
		Parent = body,
	})
	return function() end
end

function RiftPanel.start()
	Panels.add("Rifts", "Rifts", Kit.color.pink, build)
	Panels.add("Odds", "The odds", Kit.color.sky, odds)
end

return RiftPanel
