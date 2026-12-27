--!strict
-- The collection: everyone you've met, everyone you haven't, and evolving them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared.Types)
local Creatures = require(Shared.Config.Creatures)
local Mutations = require(Shared.Config.Mutations)
local Rarities = require(Shared.Config.Rarities)
local Shop = require(Shared.Config.Shop)
local Story = require(Shared.Config.Story)
local Formulas = require(Shared.Lib.Formulas)
local State = require(script.Parent.Parent.State)
local Audio = require(script.Parent.Parent.Audio)
local Kit = require(script.Parent.Kit)
local Panels = require(script.Parent.Panels)

local CreaturePanel = {}

local function build(body: Frame, arg: any): () -> ()
	local selected: string = arg or "blobble"
	local mut = "none"
	local telling = false -- showing its story instead of its personality

	local header = Kit.box({ Size = UDim2.new(1, 0, 0, 34), Parent = body })
	local count = Kit.text({ TextSize = 24, Size = UDim2.new(0, 170, 1, 0), Parent = header })
	local bar, setBar = Kit.bar({ Position = UDim2.fromOffset(170, 7), Size = UDim2.fromOffset(190, 20) }, Kit.color.sun)
	bar.Parent = header
	local reward =
		Kit.text({ TextSize = 18, TextColor3 = Kit.color.soft, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(374, 0), Size = UDim2.new(1, -374, 1, 0), Parent = header })

	local grid = Kit.scroll({ Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, -330, 1, -42), Parent = body }, {
		Kit.pad(5),
		Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(110, 128), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local detail = Kit.box(
		{ BackgroundColor3 = Kit.color.cardDeep, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 316, 1, 0), Parent = body },
		{ Kit.corner(22) }
	)

	-- Set below; the grid's cards call it.
	local view: { detail: (Types.Profile) -> () } = { detail = function() end }

	local function drawGrid(profile: Types.Profile)
		Kit.clear(grid)
		local species = Formulas.speciesCount(profile)
		count.Text = `{species} / {#Creatures.list} met`
		setBar(species / #Creatures.list)
		reward.Text = "You've met everyone!"
		for _, milestone in Shop.milestones do
			if species < milestone.species then
				reward.Text = `At {milestone.species}: {milestone.text}`
				break
			end
		end
		for i, creature in Creatures.list do
			local entry = profile.creatures[creature.id]
			local color = Rarities.byId[creature.rarity].color
			local best = "none"
			if entry then
				for id in entry.muts do
					best = if id ~= "none" then id else best
				end
			end
			local children: { Instance } = {
				Kit.creature(
					creature.id,
					{ silhouette = entry == nil, stage = if entry then entry.stage else 1, mut = if entry then best else nil },
					{ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(94, 94) }
				),
				Kit.text({
					Text = if entry then creature.name else "???",
					TextSize = 17,
					TextXAlignment = Enum.TextXAlignment.Center,
					TextTruncate = Enum.TextTruncate.AtEnd,
					AnchorPoint = Vector2.new(0, 1),
					Position = UDim2.new(0, 4, 1, -7),
					Size = UDim2.new(1, -8, 0, 22),
				}),
			}
			if entry and entry.stage > 1 then
				table.insert(
					children,
					Kit.outlined({
						Text = string.rep("★", entry.stage - 1),
						TextSize = 20,
						TextColor3 = Kit.color.sun,
						Position = UDim2.fromOffset(8, 4),
						Size = UDim2.fromOffset(60, 22),
						ZIndex = 3,
					})
				)
			end
			local card = Kit.button({ BackgroundColor3 = if entry then color:Lerp(Kit.color.card, 0.45) else Kit.color.cardDeep, LayoutOrder = i, Radius = 18, Parent = grid }, function()
				selected = creature.id
				mut = "none"
				telling = false
				view.detail(State.profile :: any)
			end, children)
			card.Name = creature.id
		end
	end

	function view.detail(profile: Types.Profile)
		Kit.clear(detail)
		local creature = Creatures.byId[selected]
		local rarity = Rarities.byId[creature.rarity]
		local entry = profile.creatures[selected]
		local y = 8
		local function centered(text: string, size: number, color: Color3?, height: number, font: Enum.Font?)
			Kit.text({
				Text = text,
				TextSize = size,
				TextColor3 = color,
				Font = font,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Center,
				Position = UDim2.fromOffset(14, y),
				Size = UDim2.new(1, -28, 0, height),
				Parent = detail,
			})
			y += height
		end
		Kit.creature(
			selected,
			{ silhouette = entry == nil, stage = if entry then entry.stage else 1, mut = mut },
			{ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(122, 122), Parent = detail }
		)
		y = 122
		if not entry then
			centered("???", 30, nil, 34)
			centered(creature.rarity, 20, rarity.color, 26)
			centered("You haven't met yet. It's out there in the Bounce Jungle.", 18, Kit.color.soft, 70, Kit.body)
			return
		end
		Kit.button({
			Text = if telling then "Back" else "Story",
			TextSize = 17,
			BackgroundColor3 = Color3.fromRGB(196, 118, 72),
			Radius = 14,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 12),
			Size = UDim2.fromOffset(74, 44),
			Parent = detail,
		}, function()
			telling = not telling
			view.detail(State.profile :: any)
		end)
		centered(creature.stages[entry.stage], 28, nil, 32)
		centered(`{creature.rarity}  ·  met {entry.n} times`, 18, rarity.color, 24)
		centered(if telling then Story.creatures[selected] else creature.personality, 15, if telling then Kit.color.sun else Kit.color.soft, 58, Kit.body)
		centered(Formulas.passiveText(selected, entry.stage), 19, Kit.color.mint, 28)

		-- Which look to use: the plain one, or any mutation you've found.
		local looks = Kit.box({ Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -28, 0, 42), Parent = detail }, { Kit.list(Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center) })
		y += 52
		local options = { "none" }
		for _, mutation in Mutations.list do
			table.insert(options, mutation.id)
		end
		for i, id in options do
			local have = entry.muts[id] ~= nil
			local color = if id == "none" then Color3.fromRGB(255, 255, 255) else Mutations.byId[id].color
			Kit.button({
				Text = if have then "" else "?",
				TextSize = 18,
				BackgroundColor3 = if have then color else Kit.color.panel,
				Size = UDim2.fromOffset(42, 42),
				Radius = 21,
				LayoutOrder = i,
				Parent = looks,
			}, function()
				if have then
					mut = id
					view.detail(State.profile :: any)
				else
					State.toast:fire(`{if id == "none" then "The plain one" else Mutations.byId[id].name}: not found yet`, "info")
				end
			end)
		end

		local cost = Formulas.evolveCost(selected, entry.stage)
		if cost then
			local ready = entry.n >= cost.friends
			Kit.button({ BackgroundColor3 = if ready then Kit.color.sun else Kit.color.grey, Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -28, 0, 58), Parent = detail }, function()
				if State.ask("Evolve", selected) then
					Audio.play("win", 0.9)
					State.toast:fire(`{creature.name} evolved!`, "good")
				end
			end, {
				Kit.outlined({
					Text = if ready then "EVOLVE" else `Meet {cost.friends - entry.n} more to evolve`,
					TextSize = if ready then 24 else 20,
					TextXAlignment = Enum.TextXAlignment.Center,
					Position = UDim2.fromOffset(0, 3),
					Size = UDim2.new(1, 0, 0, 28),
				}),
				Kit.box({ Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 24) }, {
					Kit.list(Enum.FillDirection.Horizontal, 14, Enum.HorizontalAlignment.Center),
					Kit.amount("coin", Formulas.short(cost.coins), 22, { LayoutOrder = 1 }),
					Kit.amount("dust", tostring(cost.dust), 22, { LayoutOrder = 2 }),
				}),
			})
		else
			Kit.text({
				Text = "Fully evolved!",
				TextSize = 24,
				TextColor3 = Kit.color.sun,
				TextXAlignment = Enum.TextXAlignment.Center,
				Position = UDim2.fromOffset(14, y),
				Size = UDim2.new(1, -28, 0, 58),
				Parent = detail,
			})
		end

		local following = profile.companion.id == selected and profile.companion.mut == mut
		local living = false
		for _, ref in profile.display do
			living = living or (ref.id == selected and ref.mut == mut)
		end
		Kit.button({
			Text = if following then "With you" else "Follow me",
			TextSize = 20,
			BackgroundColor3 = if following then Kit.color.grey else Kit.color.pink,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 14, 1, -12),
			Size = UDim2.new(0.5, -18, 0, 52),
			Parent = detail,
		}, function()
			if not following then
				State.ask("SetCompanion", selected, mut)
			end
		end)
		Kit.button({
			Text = if living then "Leave island" else "Live on island",
			TextSize = 20,
			BackgroundColor3 = if living then Kit.color.grey else Color3.fromRGB(76, 190, 104),
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -14, 1, -12),
			Size = UDim2.new(0.5, -18, 0, 52),
			Parent = detail,
		}, function()
			State.ask("SetDisplay", selected, mut, not living)
		end)
	end

	local stopGrid = State.watch({ "creatures" }, drawGrid)
	local stopDetail = State.watch({ "creatures", "companion", "display" }, view.detail)
	return function()
		stopGrid()
		stopDetail()
	end
end

function CreaturePanel.start()
	Panels.add("Creatures", "Creatures", Kit.color.sky, build)
end

return CreaturePanel
