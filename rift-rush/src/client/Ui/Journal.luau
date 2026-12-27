--!strict
-- Pim's journal: the story so far, one page at a time.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Story = require(Shared.Config.Story)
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
	local current: number = math.clamp(if type(arg) == "number" then arg else found, 1, #Story.pages)

	local chapters = Kit.box({ Size = UDim2.new(0, 318, 1, 0), Parent = body }, { Kit.list(Enum.FillDirection.Vertical, 10) })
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
	function view.draw(have: number)
		Kit.clear(chapters)
		Kit.clear(book)
		local first = 1
		for i, chapter in Story.chapters do
			local last = first + #chapter.pages - 1
			local got = math.clamp(have - first + 1, 0, #chapter.pages)
			local start = first
			local open = got > 0
			local here = Story.pages[current].chapter == i
			local button = Kit.button({
				BackgroundColor3 = if here then Kit.color.pink elseif open then Kit.color.card else Kit.color.cardDeep,
				Size = UDim2.new(1, 0, 0, 86),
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
		Kit.text({
			Text = Story.chapters[page.chapter].name,
			TextSize = 30,
			TextColor3 = INK,
			TextXAlignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(20, 22),
			Size = UDim2.new(1, -40, 0, 38),
			Parent = book,
		})
		Kit.box({ BackgroundColor3 = SEPIA, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 66), Size = UDim2.fromOffset(180, 3), Parent = book }, { Kit.corner(2) })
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
