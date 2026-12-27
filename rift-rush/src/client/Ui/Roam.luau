--!strict
-- The dashboard while driving, the clock while racing, and the card for echoes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Story = require(Shared.Config.Story)
local Courses = require(Shared.Lib.Courses)
local State = require(script.Parent.Parent.State)
local Audio = require(script.Parent.Parent.Audio)
local World = script.Parent.Parent.World
local Ambience = require(World.Ambience)
local Driving = require(World.Driving)
local Movement = require(World.Movement)
local Wander = require(World.Wander)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Panels = require(script.Parent.Panels)
local Screen = require(script.Parent.Screen)

local Roam = {}

local layer: Frame
local dash: Frame
local speedText: TextLabel
local setBoost: (number) -> ()
local lifts: Frame
local clock: Frame
local clockText: TextLabel
local gateText: TextLabel
local card: Frame? = nil
local wasDriving = false
local toldGlide, toldDrive = false, false
local hintUntil = 0
local counted = 0

local MEDALS = {
	{ name = "Bronze", color = Color3.fromRGB(214, 140, 86) },
	{ name = "Silver", color = Color3.fromRGB(210, 218, 230) },
	{ name = "Gold", color = Color3.fromRGB(255, 206, 80) },
}
Roam.medals = MEDALS

function Roam.time(seconds: number): string
	return string.format("%d:%05.2f", seconds // 60, seconds % 60)
end

-- A button that counts for as long as it is held.
local function hold(props: { [string]: any }, change: (boolean) -> (), children: { Instance }?): TextButton
	local button = Kit.button(props, function() end, children)
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			change(true)
		end
	end)
	button.InputEnded:Connect(function()
		change(false)
	end)
	return button
end

local function buildDash()
	dash = Kit.box({ Size = UDim2.fromScale(1, 1), Visible = false, Parent = layer })
	local dial = Kit.box({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(300, 96),
		BackgroundColor3 = Color3.fromRGB(24, 26, 32),
		BackgroundTransparency = 0.25,
		Parent = dash,
	}, { Kit.corner(24) })
	speedText = Kit.text({ Text = "0", TextSize = 58, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(18, 6), Size = UDim2.fromOffset(134, 60), Parent = dial })
	Kit.text({ Text = "km/h", TextSize = 22, TextColor3 = Color3.fromRGB(190, 196, 208), Position = UDim2.fromOffset(162, 32), Size = UDim2.fromOffset(100, 28), Parent = dial })
	local bar, set = Kit.bar({ Position = UDim2.fromOffset(20, 70), Size = UDim2.fromOffset(260, 14), BackgroundColor3 = Color3.fromRGB(52, 56, 66) }, Kit.color.sun)
	bar.Parent = dial
	setBoost = set

	hold({
		Name = "Boost",
		Text = "BOOST",
		TextSize = 26,
		BackgroundColor3 = Kit.color.sun,
		Radius = 56,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -24, 1, -170),
		Size = UDim2.fromOffset(112, 112),
		Parent = dash,
	}, function(down)
		Driving.touch.boost = down
	end)
	Kit.button({
		Name = "HopOut",
		Text = "Hop out",
		TextSize = 24,
		BackgroundColor3 = Kit.color.grey,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 230, 1, -34),
		Size = UDim2.fromOffset(128, 56),
		Parent = dash,
	}, function()
		State.ask("HopOut")
	end)
	lifts = Kit.box({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -156, 1, -170), Size = UDim2.fromOffset(104, 220), Parent = dash })
	for i, item in { { name = "UP", way = 1 }, { name = "DOWN", way = -1 } } do
		hold({
			Name = item.name,
			Text = item.name,
			TextSize = 24,
			BackgroundColor3 = Kit.color.sky,
			Radius = 30,
			Position = UDim2.fromOffset(0, (i - 1) * 116),
			Size = UDim2.fromOffset(104, 104),
			Parent = lifts,
		}, function(down)
			Driving.touch.lift = if down then item.way else 0
		end)
	end
end

local function buildClock()
	clock = Kit.box({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromOffset(420, 92),
		BackgroundColor3 = Color3.fromRGB(24, 26, 32),
		BackgroundTransparency = 0.25,
		Visible = false,
		Parent = layer,
	}, { Kit.corner(24) })
	clockText = Kit.text({ TextSize = 46, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, -110, 0, 52), Parent = clock })
	gateText = Kit.text({
		Font = Kit.body,
		TextSize = 18,
		TextColor3 = Color3.fromRGB(200, 206, 218),
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(0, 56),
		Size = UDim2.new(1, -110, 0, 26),
		Parent = clock,
	})
	Kit.button({
		Text = "Give up",
		TextSize = 20,
		BackgroundColor3 = Kit.color.grey,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(96, 52),
		Parent = clock,
	}, function()
		State.ask("QuitRace")
	end)
end

-- Echoes ----------------------------------------------------------------------------------

function Roam.closeEcho()
	if card then
		card:Destroy()
		card = nil
		Hud.reading = false
	end
end

function Roam.showEcho(id: string)
	Roam.closeEcho()
	local echo = Story.echoById[id]
	local last = echo == Story.finale
	local count = Wander.echoes()
	local paper = Kit.box({
		Name = "Echo",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.48),
		Size = UDim2.fromOffset(760, 430),
		BackgroundColor3 = if last then Color3.fromRGB(34, 30, 52) else Color3.fromRGB(246, 236, 212),
		Active = true,
		Parent = layer,
	}, { Kit.corner(22), Kit.stroke(3, if last then Color3.fromRGB(150, 132, 220) else Color3.fromRGB(150, 116, 78)) })
	card = paper
	Hud.reading = true
	local ink = if last then Color3.fromRGB(226, 218, 255) else Color3.fromRGB(70, 52, 44)
	local faded = if last then Color3.fromRGB(164, 150, 214) else Color3.fromRGB(144, 112, 84)
	Kit.text({
		Text = echo.name,
		Font = Kit.story,
		TextSize = 36,
		TextColor3 = ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(30, 26),
		Size = UDim2.new(1, -60, 0, 44),
		Parent = paper,
	})
	Kit.text({
		Text = echo.who,
		Font = Kit.body,
		TextSize = 19,
		TextColor3 = faded,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(30, 72),
		Size = UDim2.new(1, -60, 0, 26),
		Parent = paper,
	})
	Kit.text({
		Text = echo.text,
		Font = Kit.story,
		TextSize = 23,
		LineHeight = 1.22,
		TextColor3 = ink,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(52, 116),
		Size = UDim2.new(1, -104, 1, -200),
		Parent = paper,
	})
	Kit.text({
		Text = if last then "The Wilds are quiet, and it's a good quiet." else `Echo {count} of {#Story.echoes}`,
		Font = Kit.body,
		TextSize = 18,
		TextColor3 = faded,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 52, 1, -34),
		Size = UDim2.new(1, -260, 0, 26),
		Parent = paper,
	})
	Kit.button({
		Text = "Thank you",
		TextSize = 24,
		BackgroundColor3 = Kit.color.mint,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -30, 1, -22),
		Size = UDim2.fromOffset(168, 56),
		Parent = paper,
	}, Roam.closeEcho)
end

-- Every frame ----------------------------------------------------------------------------------

function Roam.step()
	local now = os.clock()
	local here = Driving.dash
	local driving = here ~= nil
	dash.Visible = driving and card == nil and Panels.open == nil
	if driving ~= wasDriving then
		wasDriving = driving
		Driving.touch.lift, Driving.touch.boost = 0, false
		Hud.driving = driving
		Hud.refreshMode()
		if here and here.info.mode == "air" then
			Hud.hint(if UserInputService.TouchEnabled then "Hold UP and DOWN to climb and dive" else "E climbs, Q dives, Shift boosts")
			hintUntil = now + 6
		elseif here and not toldDrive then
			toldDrive = true
			Hud.hint(if UserInputService.TouchEnabled then "Steer with the stick. Hold BOOST on a straight" else "WASD to drive, hold Shift to boost, E to honk")
			hintUntil = now + 6
		end
	end
	if here then
		speedText.Text = tostring(math.floor(here.speed * 1.2 + 0.5))
		setBoost(here.boost)
		lifts.Visible = here.info.mode == "air"
	end

	local run = Wander.race
	clock.Visible = run ~= nil
	if run then
		local time = Workspace:GetServerTimeNow() - run.goAt
		clockText.Text = Roam.time(math.max(0, time))
		local gates = #run.course.gates
		local laps = run.course.race.laps
		gateText.Text = if laps > 1
			then `Lap {math.min(laps, math.max(0, run.passed - 1) // gates + 1)} of {laps}   gate {run.passed} of {Courses.total(run.course)}`
			else `Gate {run.passed} of {Courses.total(run.course)}`
		local gate = Courses.next(run.course, run.passed)
		if gate then
			Hud.pointer = { at = gate.Position + Vector3.new(0, 9, 0), text = "", color = Kit.color.sun }
		end
		local left = math.ceil(-time)
		if left ~= counted and left > 0 and left <= 3 then
			counted = left
			Hud.shout(tostring(left), run.course.race.name, Kit.color.sun, 0.9)
			Audio.play("coin", 0.7)
		end
	elseif counted ~= 0 then
		counted = 0
		Hud.pointer = nil
	end

	if hintUntil > 0 and now > hintUntil then
		hintUntil = 0
		if State.profile and State.profile.tutorial > 0 and not Hud.building then
			Hud.hint(nil)
		end
	end
	if Panels.open and card then
		Roam.closeEcho()
	end
end

function Roam.start()
	layer = Screen.layer("Roam", 2)
	buildDash()
	buildClock()
	Wander.heard:connect(Roam.showEcho)
	Movement.glideStarted:connect(function()
		if not toldGlide then
			toldGlide = true
			Hud.hint("Steer to glide. Jump to fold your wing and dive")
			hintUntil = os.clock() + 7
		end
	end)
	Wander.raceChanged:connect(function(state: any)
		if state.phase == "go" then
			Hud.shout("GO!", "", Kit.color.mint, 1)
		elseif state.phase == "done" then
			local medal = MEDALS[state.extra.medal]
			local best = if state.extra.record then "New personal best!  " else ""
			Hud.shout(
				if medal then `{string.upper(medal.name)}!` else "Finished!",
				`{best}{Roam.time(state.extra.seconds)}   +{state.extra.coins} coins`,
				if medal then medal.color else Kit.color.sky,
				5
			)
		end
	end)
end

-- For the button in the corner: bring my car, or say why not.
function Roam.drive()
	if Ambience.inWilds() then
		State.ask("Drive", "")
	else
		Panels.show("Garage")
	end
end

return Roam
