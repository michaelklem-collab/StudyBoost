--!strict
-- Pim's journal: the story so far, one page at a time.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Story = require(Shared.Config.Story)
local Wilds = require(Shared.Config.Wilds)
local State = require(script.Parent.Parent.State)
local Audio = require(script.Parent.Parent.Audio)
local Signal = require(Shared.Lib.Signal)
local Kit = require(script.Parent.Kit)
local Panels = require(script.Parent.Panels)

local Journal = {}

-- Fires with whether there is a page the player hasn't opened yet.
Journal.unread = Signal.new() :: Signal.Signal<boolean>

local PAPER = Color3.fromRGB(255, 244, 218)
local INK = Color3.fromRGB(84, 52, 96)
local SEPIA = Color3.fromRGB(150, 112, 130)

local function build(body: Frame, arg: any): () -> ()
	Journal.unread:fire(false)
	local found = if State.profile then State.profile.story.page else 0
	local echoes = arg == "echoes" -- which half of the book is open
	local listening = 1
	local current: number = math.clamp(if type(arg) == "number" then arg else found, 1, #Story.pages)

	local chapters = Kit.box({ Size = UDim2.new(0, 318, 1, 0), Parent = body }, { Kit.list(Enum.FillDirection.Vertical, 8) })
	local book = Kit.box({ BackgroundColor3 = PAPER, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(1, -338, 1, 0), Parent = body }, {
		Kit.corner(20),
		Kit.stroke(5, Color3.fromRGB(150, 96, 84)),
		Kit.new("UIGradient", {
			Rotation = 0,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(232, 214, 190)),
				ColorSequenceKeypoint.new(0.07, Color3.new(1, 1, 1)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(250, 238, 220)),
			}),
		}),
	})

	local view: { draw: (number) -> () } = { draw = function() end }

	local function heading(title: string, under: string?)
		Kit.text({
			Text = title,
			TextSize = 30,
			TextColor3 = INK,
			TextXAlignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(20, 20),
			Size = UDim2.new(1, -40, 0, 38),
			Parent = book,
		})
		if under then
			Kit.text({
				Text = under,
				Font = Kit.body,
				TextSize = 17,
				TextColor3 = SEPIA,
				TextXAlignment = Enum.TextXAlignment.Center,
				Position = UDim2.fromOffset(20, 72),
				Size = UDim2.new(1, -40, 0, 24),
				Parent = book,
			})
		end
		Kit.box({ BackgroundColor3 = SEPIA, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 64), Size = UDim2.fromOffset(180, 3), Parent = book }, { Kit.corner(2) })
	end
	local function writing(text: string, faded: boolean, top: number)
		Kit.text({
			Text = text,
			Font = Kit.story,
			TextSize = 23,
			LineHeight = 1.2,
			TextColor3 = if faded then SEPIA else INK,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(46, top),
			Size = UDim2.new(1, -92, 1, -top - 92),
			Parent = book,
		})
	end

	-- What the people below remember, in the order they're listed. The last stays secret.
	local function drawEchoes()
		local heard: { [string]: boolean } = if State.profile then State.profile.wilds.echoes else {}
		local list = table.clone(Story.echoes)
		if heard[Story.finale.id] then
			table.insert(list, Story.finale)
		end
		local rows = Kit.scroll({ Size = UDim2.new(1, 0, 1, -54), LayoutOrder = 2, Parent = chapters }, { Kit.pad(3), Kit.list(Enum.FillDirection.Vertical, 7) })
		for i, echo in list do
			Kit.button({
				Name = `Echo{i}`,
				Text = if heard[echo.id] then echo.name else "Not heard yet",
				TextSize = 18,
				BackgroundColor3 = if i == listening then Kit.color.pink elseif heard[echo.id] then Kit.color.card else Kit.color.cardDeep,
				Size = UDim2.new(1, -14, 0, 46),
				LayoutOrder = i,
				Radius = 14,
				Parent = rows,
			}, function()
				listening = i
				Audio.play("swoosh", 1.6)
				view.draw(found)
			end)
		end
		local echo = list[listening] or list[1]
		if heard[echo.id] then
			heading(echo.name, echo.who)
			writing(echo.text, false, 112)
		else
			heading("An echo")
			local place = Wilds.byId[echo.id]
			local known = State.profile and State.profile.wilds.stones[echo.id]
			local where = if place and known then `This one is near {place.name}.` else "This one is somewhere you haven't been yet."
			writing(`{where}\n\nThe people who stayed in the Wilds left their voices behind. Look for a ring of pale green light, and stand still for a moment.`, true, 100)
		end
	end

	function view.draw(have: number)
		Kit.clear(chapters)
		Kit.clear(book)
		found = have
		local tabs = Kit.box({ Size = UDim2.new(1, 0, 0, 46), Parent = chapters }, { Kit.list(Enum.FillDirection.Horizontal, 8) })
		for i, name in { "Journal", "Echoes" } do
			local mine = (i == 2) == echoes
			Kit.button(
				{ Text = name, TextSize = 21, BackgroundColor3 = if mine then Kit.color.sun else Kit.color.cardDeep, Size = UDim2.new(0.5, -4, 1, 0), LayoutOrder = i, Radius = 14, Parent = tabs },
				function()
					echoes = i == 2
					view.draw(found)
				end
			)
		end
		if echoes then
			drawEchoes()
			return
		end
		local first = 1
		for i, chapter in Story.chapters do
			local last = first + #chapter.pages - 1
			local got = math.clamp(have - first + 1, 0, #chapter.pages)
			local start = first
			local open = got > 0
			local here = Story.pages[current].chapter == i
			local button = Kit.button({
				BackgroundColor3 = if here then Kit.color.pink elseif open then Kit.color.card else Kit.color.cardDeep,
				Size = UDim2.new(1, 0, 0, 76),
				LayoutOrder = i,
				Radius = 18,
				Parent = chapters,
			}, function()
				if open then
					current = start
					Audio.play("swoosh", 1.6)
					view.draw(have)
				else
					State.toast:fire("Find more pages inside rifts", "info")
				end
			end, {
				Kit.text({ Text = if open then chapter.name else "???", TextSize = 23, Position = UDim2.fromOffset(18, 8), Size = UDim2.new(1, -90, 0, 28) }),
				Kit.text({
					Text = if got == #chapter.pages then "Complete!" else chapter.reward.text,
					Font = Kit.body,
					TextSize = 15,
					TextColor3 = if got == #chapter.pages then Kit.color.mint else Kit.color.soft,
					TextWrapped = true,
					TextYAlignment = Enum.TextYAlignment.Top,
					Position = UDim2.fromOffset(18, 36),
					Size = UDim2.new(1, -84, 0, 36),
				}),
				Kit.text({
					Text = `{got}/{#chapter.pages}`,
					TextSize = 24,
					TextColor3 = Kit.color.sun,
					TextXAlignment = Enum.TextXAlignment.Right,
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -16, 0, 0),
					Size = UDim2.new(0, 60, 1, -8),
				}),
			})
			button.Name = `Chapter{i}`
			first = last + 1
		end

		local page = Story.pages[current]
		local readable = current <= have
		heading(Story.chapters[page.chapter].name)
		Kit.text({
			Text = if readable then page.text else "This page is still out there somewhere. One is hidden in every rift. Look for the gold light.",
			Font = Kit.story,
			TextSize = 25,
			LineHeight = 1.2,
			TextColor3 = if readable then INK else SEPIA,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(46, 84),
			Size = UDim2.new(1, -92, 1, -176),
			Parent = book,
		})
		Kit.text({
			Text = `{current} of {#Story.pages}`,
			TextSize = 19,
			TextColor3 = SEPIA,
			TextXAlignment = Enum.TextXAlignment.Center,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, -34),
			Size = UDim2.new(1, 0, 0, 24),
			Parent = book,
		})
		for _, side in { -1, 1 } do
			local to = current + side
			if to >= 1 and to <= math.min(#Story.pages, have + 1) then
				Kit.button({
					Text = if side < 0 then "Back" else "Next",
					TextSize = 24,
					BackgroundColor3 = Kit.color.mint,
					AnchorPoint = Vector2.new(if side < 0 then 0 else 1, 1),
					Position = UDim2.new(if side < 0 then 0 else 1, if side < 0 then 22 else -22, 1, -18),
					Size = UDim2.fromOffset(130, 56),
					Parent = book,
				}, function()
					current = to
					Audio.play("swoosh", 1.6)
					view.draw(have)
				end)
			end
		end
	end
	return State.watch({ "story" }, function(profile)
		view.draw(profile.story.page)
	end)
end

function Journal.start()
	Panels.add("Journal", "Pim's journal", Color3.fromRGB(196, 118, 72), build)
	Net.event("Page").OnClientEvent:Connect(function(number: number)
		Journal.unread:fire(true)
		State.toast:fire(`Journal page {number} found! {if State.rift then "Read it back home" else "Tap the journal to read it"}`, "good")
		Audio.play("win", 1.2)
	end)
end

return Journal
