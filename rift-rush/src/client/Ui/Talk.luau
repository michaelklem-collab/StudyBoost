--!strict
-- The button that offers whatever is nearby, and the speech card for townsfolk.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Story = require(Shared.Config.Story)
local Town = require(script.Parent.Parent.World.Town)
local Wander = require(script.Parent.Parent.World.Wander)
local State = require(script.Parent.Parent.State)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Panels = require(script.Parent.Panels)
local Screen = require(script.Parent.Screen)

local Talk = {}

local layer: Frame
local offer: TextButton? = nil
local offering = ""
local card: Frame? = nil
local cardAt = Vector3.zero
local heard: { [string]: number } = {}
local nextLook = 0

local function close()
	if card then
		card:Destroy()
		card = nil
	end
end

local function say(person: Story.Townsfolk)
	close()
	local profile = State.profile
	if not profile then
		return
	end
	local lines = Story.lines(person, profile.story.page)
	heard[person.id] = (heard[person.id] or 0) % #lines + 1
	local root = Kit.box({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.fromOffset(700, 190),
		BackgroundColor3 = Kit.color.panel,
		Active = true,
		Parent = layer,
	}, {
		Kit.corner(28),
		Kit.stroke(5),
		Kit.shine(),
		Kit.box({ BackgroundColor3 = Kit.color.cardDeep, Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(158, 158) }, {
			Kit.corner(24),
			Kit.creature(person.creature, { mut = person.mut, stage = person.stage, hat = person.hat }, { Size = UDim2.fromScale(1, 1) }),
		}),
		Kit.text({ Text = person.name, TextSize = 28, TextColor3 = Kit.color.sun, Position = UDim2.fromOffset(192, 12), Size = UDim2.fromOffset(300, 34) }),
		Kit.text({ Text = person.role, Font = Kit.body, TextSize = 16, TextColor3 = Kit.color.soft, Position = UDim2.fromOffset(192, 42), Size = UDim2.fromOffset(300, 22) }),
		Kit.text({
			Text = lines[heard[person.id]],
			Font = Kit.body,
			TextSize = 19,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(192, 70),
			Size = UDim2.fromOffset(490, 60),
		}),
	})
	card = root
	local buttons = Kit.box(
		{ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -12), Size = UDim2.fromOffset(492, 44), Parent = root },
		{ Kit.list(Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Right) }
	)
	if #lines > 1 then
		Kit.button({ Text = "Go on...", TextSize = 20, BackgroundColor3 = Kit.color.grey, Size = UDim2.fromOffset(120, 44), LayoutOrder = 1, Parent = buttons }, function()
			say(person)
		end)
	end
	local opens, action = person.opens, person.action
	if opens and action then
		Kit.button({ Text = action, TextSize = 20, BackgroundColor3 = Kit.color.mint, Size = UDim2.fromOffset(210, 44), LayoutOrder = 2, Parent = buttons }, function()
			close()
			if opens == "Travel" then
				State.ask("Travel")
			else
				Panels.show(opens)
			end
		end)
	end
	Kit.button({ Text = "Bye!", TextSize = 20, BackgroundColor3 = Kit.color.pink, Size = UDim2.fromOffset(100, 44), LayoutOrder = 3, Parent = buttons }, close)
end

function Talk.step(position: Vector3?)
	if card and (Panels.open or not position or (position - cardAt).Magnitude > 16) then
		close() -- walked away
	end
	local now = os.clock()
	if now < nextLook then
		return
	end
	nextLook = now + 0.15
	local action = if Panels.open or card or Hud.building or Hud.reading then nil else Wander.nearby() or Town.nearby()
	local key = if action then action.key .. action.label else ""
	if key == offering then
		return
	end
	offering = key
	if offer then
		offer:Destroy()
		offer = nil
	end
	if action then
		offer = Kit.button({
			Name = "Nearby",
			Text = action.label,
			TextSize = 26,
			TextTruncate = Enum.TextTruncate.AtEnd,
			BackgroundColor3 = action.color,
			Radius = 30,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -158),
			Size = UDim2.fromOffset(340, 60),
			Parent = layer,
		}, function()
			cardAt = position or Vector3.zero
			action.run()
		end)
	end
end

function Talk.start()
	layer = Screen.layer("Talk", 3)
	Town.talk = say
	Town.openPanel = function(name: string, arg: any?)
		if not Panels.open and not Hud.building then
			Panels.show(name, arg)
		end
	end
end

return Talk
