--!strict
-- What stays on screen while playing. Two modes: at home, and in a rift.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Boosts = require(Shared.Config.Boosts)
local Events = require(Shared.Config.Events)
local Missions = require(Shared.Config.Missions)
local Formulas = require(Shared.Lib.Formulas)
local World = script.Parent.Parent.World
local EventFx = require(World.EventFx)
local Loot = require(World.Loot)
local Ambience = require(World.Ambience)
local Folk = require(World.Folk)
local State = require(script.Parent.Parent.State)
local Kit = require(script.Parent.Kit)
local Journal = require(script.Parent.Journal)
local Panels = require(script.Parent.Panels)
local Screen = require(script.Parent.Screen)

local Hud = {}

-- Something to point at: a place and a word. Used for the exit and by the tutorial.
Hud.pointer = nil :: { at: Vector3, text: string, color: Color3 }?
-- Somewhere picked on the map. Shown when nothing more pressing is, until you get there.
Hud.guide = nil :: { at: Vector3, text: string, color: Color3 }?
Hud.driving = false
Hud.reading = false -- an echo is open
-- What the DRIVE button does. Set by Main, so the pieces don't need each other.
Hud.drive = function() end

local layer: Frame
local homeBar: Frame
local stats: Frame
local rift: Frame
local backHome: TextButton
local boop: TextButton
local hint: Frame
local hintText: TextLabel
local arrow: Frame
local arrowText: TextLabel
local banner: Frame
local bannerTitle: TextLabel
local bannerHint: TextLabel
local eventEnds = 0
local riftState: any = nil
local parts: { [string]: any } = {}

local function menuButton(name: string, icon: string, panel: string, color: Color3, order: number): TextButton
	local button = Kit.button({ Name = name, BackgroundColor3 = color, Size = UDim2.fromOffset(112, 104), LayoutOrder = order, Radius = 22 }, function()
		Panels.toggle(panel)
	end, {
		Kit.icon(icon, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(68, 68) }),
		Kit.outlined({ Text = name, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -5), Size = UDim2.new(1, 0, 0, 26) }),
	})
	return button
end

local function badge(parent: GuiObject): Frame
	return Kit.box({
		BackgroundColor3 = Color3.fromRGB(255, 72, 92),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 8, 0, -8),
		Size = UDim2.fromOffset(30, 30),
		Visible = false,
		ZIndex = 4,
		Parent = parent,
	}, {
		Kit.corner(15),
		Kit.stroke(3),
		Kit.text({ Text = "!", TextSize = 22, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), ZIndex = 5 }),
	})
end

local function buildHome()
	stats = Kit.box({ Position = UDim2.fromOffset(16, 10), Size = UDim2.fromOffset(300, 120), Parent = layer }, { Kit.list(Enum.FillDirection.Vertical, 8) })
	local bar, setBar = Kit.bar({ Position = UDim2.fromOffset(40, 10), Size = UDim2.fromOffset(170, 24) }, Kit.color.sky)
	parts.setXp = setBar
	parts.level = Kit.outlined({ Text = "1", TextSize = 28, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1) })
	Kit.box({ Size = UDim2.fromOffset(230, 46), LayoutOrder = 1, Parent = stats }, {
		bar,
		Kit.box({ BackgroundColor3 = Kit.color.sky, Size = UDim2.fromOffset(46, 46) }, { Kit.corner(23), Kit.stroke(4), parts.level }),
	})
	local coins = Kit.amount("coin", "0", 34, { LayoutOrder = 1 })
	local dust = Kit.amount("dust", "0", 34, { LayoutOrder = 2 })
	parts.coins, parts.dust = coins:FindFirstChild("Value"), dust:FindFirstChild("Value")
	for _, label in { parts.coins, parts.dust } do
		Kit.new("UIStroke", { Thickness = 3, Color = Kit.color.ink, Parent = label })
	end
	Kit.box({ Size = UDim2.fromOffset(300, 36), LayoutOrder = 2, Parent = stats }, { Kit.list(Enum.FillDirection.Horizontal, 18), coins, dust })

	homeBar = Kit.box({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(640, 130), Parent = layer }, {
		Kit.list(Enum.FillDirection.Horizontal, 12, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Bottom),
		menuButton("Creatures", "creatures", "Creatures", Kit.color.sky, 1),
		menuButton("Island", "island", "Island", Color3.fromRGB(76, 190, 104), 2),
	})
	Kit.button({ Name = "Rifts", BackgroundColor3 = Kit.color.pink, Size = UDim2.fromOffset(150, 130), LayoutOrder = 3, Radius = 28, Parent = homeBar }, function()
		Panels.toggle("Rifts")
	end, {
		Kit.icon("rift", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(92, 92) }),
		Kit.outlined(
			{ Text = "RIFTS", TextSize = 32, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -6), Size = UDim2.new(1, 0, 0, 34) },
			4
		),
	})
	local missions = menuButton("Missions", "missions", "Missions", Color3.fromRGB(255, 150, 60), 4)
	missions.Parent = homeBar
	parts.missionBadge = badge(missions)
	menuButton("More", "more", "More", Kit.color.grey, 5).Parent = homeBar

	-- Places to go, top right.
	parts.places = Kit.box({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 10), Size = UDim2.fromOffset(380, 100), Parent = layer }, {
		Kit.list(Enum.FillDirection.Horizontal, 12, Enum.HorizontalAlignment.Right),
	})
	local journal = menuButton("Journal", "journal", "Journal", Color3.fromRGB(196, 118, 72), 1)
	journal.Size = UDim2.fromOffset(108, 98)
	journal.Parent = parts.places
	local unread = badge(journal)
	Journal.unread:connect(function(waiting)
		unread.Visible = waiting
	end)
	local atlas = menuButton("Map", "map", "Map", Color3.fromRGB(116, 140, 86), 2)
	atlas.Size = UDim2.fromOffset(108, 98)
	atlas.Parent = parts.places
	parts.mapBadge = badge(atlas) -- until you've been down there and looked around
	atlas.Activated:Connect(function()
		parts.mapBadge:Destroy()
	end)
	parts.drive = Kit.button({ Name = "Drive", BackgroundColor3 = Kit.color.sun, Size = UDim2.fromOffset(118, 98), LayoutOrder = 3, Radius = 22, Visible = false, Parent = parts.places }, function()
		Hud.drive()
	end, {
		Kit.icon("car", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(66, 66) }),
		Kit.outlined({
			Text = "Drive",
			TextSize = 22,
			TextXAlignment = Enum.TextXAlignment.Center,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, -5),
			Size = UDim2.new(1, 0, 0, 26),
		}),
	})
	parts.haven = Kit.button({ Name = "Skyhaven", BackgroundColor3 = Kit.color.sky, Size = UDim2.fromOffset(118, 98), LayoutOrder = 3, Radius = 22, Parent = parts.places }, function()
		if State.ask("GoHaven") then
			Panels.close()
		end
	end, {
		Kit.icon("haven", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(66, 66) }),
		Kit.outlined({
			Text = "Skyhaven",
			TextSize = 20,
			TextXAlignment = Enum.TextXAlignment.Center,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, -5),
			Size = UDim2.new(1, 0, 0, 26),
		}),
	})

	backHome = Kit.button({
		Text = "Back to my island",
		TextSize = 24,
		BackgroundColor3 = Kit.color.mint,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 14),
		Size = UDim2.fromOffset(260, 52),
		Visible = false,
		Parent = layer,
	}, function()
		State.ask("Visit", Players.LocalPlayer.UserId)
	end)
end

local function buildRift()
	rift = Kit.box({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(520, 110), Visible = false, Parent = layer })
	local bar, setBar = Kit.bar({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(440, 30) }, Kit.color.mint)
	Kit.stroke(4).Parent = bar
	bar.Parent = rift
	parts.setTime = setBar
	parts.timeFill = bar:FindFirstChildOfClass("Frame")
	parts.time = Kit.outlined({ Text = "", TextSize = 22, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = bar })
	local carried = Kit.amount("coin", "0", 38, { LayoutOrder = 2 })
	local carriedDust = Kit.amount("dust", "0", 38, { LayoutOrder = 3 })
	parts.carried, parts.carriedDust = carried:FindFirstChild("Value"), carriedDust:FindFirstChild("Value")
	for _, label in { parts.carried, parts.carriedDust } do
		Kit.new("UIStroke", { Thickness = 3, Color = Kit.color.ink, Parent = label })
	end
	parts.heat = Kit.outlined({ Text = "x1.0", TextSize = 34, TextColor3 = Kit.color.sun, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), LayoutOrder = 1 }, 4)
	Kit.box({ Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 0, 42), Parent = rift }, {
		Kit.list(Enum.FillDirection.Horizontal, 22, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center),
		parts.heat,
		carried,
		carriedDust,
	})
	parts.eventChip = Kit.outlined({ Text = "", TextSize = 22, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 80), Size = UDim2.new(1, 0, 0, 26), Parent = rift })

	-- Snacks, only while you have some.
	parts.snacks = Kit.box({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 10), Size = UDim2.fromOffset(240, 76), Visible = false, Parent = layer }, {
		Kit.list(Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Right),
	})
	State.watch({ "boosts" }, function(profile)
		Kit.clear(parts.snacks)
		for i, boost in Boosts.list do
			local count = profile.boosts[boost.id] or 0
			if count > 0 then
				Kit.button({ BackgroundColor3 = boost.color, Size = UDim2.fromOffset(72, 72), LayoutOrder = i, Radius = 20, Parent = parts.snacks }, function()
					State.ask("UseBoost", boost.id)
				end, {
					Kit.icon(boost.id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(56, 56) }),
					Kit.outlined({
						Text = tostring(count),
						TextSize = 22,
						TextXAlignment = Enum.TextXAlignment.Right,
						AnchorPoint = Vector2.new(1, 1),
						Position = UDim2.new(1, -7, 1, -3),
						Size = UDim2.fromOffset(40, 24),
					}),
				})
			end
		end
	end)

	-- The exit ring, filling while you stand in the portal.
	parts.gate = Kit.box({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.68), Size = UDim2.fromOffset(360, 66), Visible = false, Parent = layer })
	Kit.outlined({ Text = "ESCAPING...", TextSize = 28, TextColor3 = Kit.color.mint, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 32), Parent = parts.gate })
	local gateBar, setGate = Kit.bar({ Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 0, 26) }, Kit.color.mint)
	Kit.stroke(4).Parent = gateBar
	gateBar.Parent = parts.gate
	local me = Players.LocalPlayer
	me:GetAttributeChangedSignal("Gate"):Connect(function()
		local amount = (me:GetAttribute("Gate") :: number?) or 0
		parts.gate.Visible = amount > 0
		setGate(amount)
	end)
end

local function buildBanner()
	banner = Kit.box({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(900, 130), Visible = false, Parent = layer })
	Kit.new("UIScale", { Name = "Pop", Parent = banner })
	bannerTitle = Kit.outlined({ TextSize = 68, TextXAlignment = Enum.TextXAlignment.Center, Rotation = -2, Size = UDim2.new(1, 0, 0, 80), Parent = banner }, 6)
	bannerHint = Kit.outlined({ TextSize = 30, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 84), Size = UDim2.new(1, 0, 0, 36), Parent = banner }, 4)
end

local bannerTurn = 0
function Hud.shout(title: string, sub: string, color: Color3, seconds: number)
	bannerTurn += 1
	local turn = bannerTurn
	bannerTitle.Text = title
	bannerTitle.TextColor3 = color
	bannerHint.Text = sub
	banner.Visible = true
	local pop = banner:FindFirstChild("Pop") :: UIScale
	pop.Scale = 0.3
	TweenService:Create(pop, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(seconds, function()
		if bannerTurn == turn then
			banner.Visible = false
		end
	end)
end

-- One short line at the bottom, for the tutorial and build mode. Nil hides it.
function Hud.hint(text: string?)
	hint.Visible = text ~= nil
	hintText.Text = text or ""
end

local function buildPointer()
	arrow = Kit.box({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(170, 64), Visible = false, Parent = layer })
	arrowText = Kit.outlined({ TextSize = 24, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 30), Parent = arrow }, 4)
	parts.arrowTip = Kit.outlined({
		Text = "▼",
		TextSize = 30,
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 46),
		Size = UDim2.fromOffset(40, 34),
		Parent = arrow,
	}, 4)
	hint = Kit.box({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -170),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 58),
		BackgroundColor3 = Kit.color.panel,
		Visible = false,
		Parent = layer,
	}, {
		Kit.corner(29),
		Kit.stroke(4),
		Kit.new("UIPadding", { PaddingLeft = UDim.new(0, 28), PaddingRight = UDim.new(0, 28) }),
	})
	hintText = Kit.text({ TextSize = 28, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), Parent = hint })
end

-- Keeps the pointer on its target, or at the screen edge nearest to it.
local function stepPointer()
	local pointer = Hud.pointer
	local camera = Workspace.CurrentCamera
	local guide = Hud.guide
	if not pointer and guide and camera and not State.rift then
		if ((guide.at - camera.CFrame.Position) * Vector3.new(1, 0, 1)).Magnitude < 60 then
			Hud.guide = nil
		else
			pointer = guide
		end
	end
	-- A banner owns the middle of the screen while it is up.
	if not pointer or not camera or banner.Visible then
		arrow.Visible = false
		return
	end
	local view = camera.ViewportSize
	local spot = camera:WorldToScreenPoint(pointer.at)
	local x, y = spot.X, spot.Y
	if spot.Z < 0 then
		-- Behind the camera: mirror it and push it to the bottom.
		x, y = view.X - x, view.Y
	end
	local margin = 110 -- room for the label beside the edge
	local cx, cy = math.clamp(x, margin, view.X - margin), math.clamp(y, 150, view.Y - 170)
	local outside = math.abs(cx - x) > 1 or math.abs(cy - y) > 1
	local origin = layer.AbsolutePosition
	local ui = (layer:FindFirstChildOfClass("UIScale") :: UIScale).Scale
	arrow.Position = UDim2.fromOffset((cx - origin.X) / ui, (cy - origin.Y) / ui)
	arrow.Visible = true
	local distance = math.floor((pointer.at - camera.CFrame.Position).Magnitude / 3)
	arrowText.Text = if pointer.text == "" then "" elseif distance > 12 then `{pointer.text} {distance}m` else pointer.text
	arrowText.TextColor3 = pointer.color
	parts.arrowTip.TextColor3 = pointer.color
	parts.arrowTip.Rotation = if outside then math.deg(math.atan2(y - cy, x - cx)) - 90 else 0
end

local function buildBoop(onBoop: () -> ())
	local gui = Screen.raw("Boop", 2)
	boop = Kit.button({ Name = "Boop", BackgroundColor3 = Kit.color.sun, AnchorPoint = Vector2.new(1, 1), Radius = 60, Parent = gui }, onBoop, {
		Kit.icon("boop", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.72, 0.72) }),
		Kit.outlined({
			Name = "Label",
			Text = "BOOP",
			TextSize = 20,
			TextXAlignment = Enum.TextXAlignment.Center,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, -6),
			Size = UDim2.new(1, 0, 0, 22),
		}),
	})
	-- Sits just left of Roblox's own jump button on touch screens.
	local function place()
		local camera = Workspace.CurrentCamera
		local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
		if UserInputService.TouchEnabled and math.min(view.X, view.Y) <= 500 then
			boop.Size = UDim2.fromOffset(84, 84)
			boop.Position = UDim2.new(1, -108, 1, -12)
		elseif UserInputService.TouchEnabled then
			boop.Size = UDim2.fromOffset(120, 120)
			boop.Position = UDim2.new(1, -190, 1, -84)
		else
			boop.Size = UDim2.fromOffset(104, 104)
			boop.Position = UDim2.new(1, -24, 1, -24)
		end
	end
	place()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(place)
	end
end

local function refreshMode()
	local profile = State.profile
	local inRift = State.rift ~= nil
	local learning = profile == nil or profile.tutorial == 0
	homeBar.Visible = not inRift and not learning and not Hud.building and not Hud.driving
	stats.Visible = not inRift and profile ~= nil and not Hud.driving
	parts.places.Visible = homeBar.Visible
	local label = boop and boop:FindFirstChild("Label")
	if label then
		(label :: TextLabel).Text = if Hud.driving then "HONK" else "BOOP"
	end
	rift.Visible = inRift
	parts.snacks.Visible = inRift and not (State.rift and State.rift.tutorial)
end
Hud.building = false
Hud.refreshMode = refreshMode

function Hud.step()
	stepPointer()
	local now = Workspace:GetServerTimeNow()
	if State.rift and riftState then
		local left = math.max(0, riftState.endsAt - now)
		parts.setTime(left / riftState.seconds)
		parts.time.Text = if left < 25 then `COLLAPSING! {math.ceil(left)}` else string.format("%d:%02d", left // 60, math.floor(left % 60))
		parts.timeFill.BackgroundColor3 = if left < 25 then Color3.fromRGB(255, 84, 104) elseif left < 70 then Kit.color.sun else Kit.color.mint
		parts.heat.Text = string.format("HEAT x%.1f", Formulas.heat(now - riftState.startedAt))
		if eventEnds > now then
			parts.eventChip.Visible = not banner.Visible
			parts.eventChip.Text = `{parts.eventName}  {math.ceil(eventEnds - now)}`
		else
			parts.eventChip.Visible = false
		end
		if riftState.gateOpen and not State.rift.tutorial then
			local bonus = riftState.gateBonusUntil > now
			Hud.pointer = { at = riftState.gate + Vector3.new(0, 15, 0), text = if bonus then "BONUS EXIT" else "EXIT", color = if bonus then Kit.color.sun else Kit.color.mint }
		end
	end
	if boop then
		backHome.Visible = not State.rift and State.profile ~= nil and State.profile.tutorial > 0 and not Hud.driving and not Folk.atHome()
		local wild = Ambience.inWilds()
		parts.haven.Visible = not wild and not Ambience.inHaven()
		parts.drive.Visible = wild
	end
end

function Hud.start(onBoop: () -> ())
	layer = Screen.layer("Hud", 1)
	buildHome()
	buildRift()
	buildBanner()
	buildPointer()
	buildBoop(onBoop)

	State.watch({ "coins", "dust", "xp", "level", "tutorial", "daily", "wilds" }, function(profile)
		local places = 0
		for _ in profile.wilds.stones do
			places += 1
		end
		parts.mapBadge.Visible = places <= 1
		parts.coins.Text = Formulas.short(profile.coins)
		parts.dust.Text = Formulas.short(profile.dust)
		parts.level.Text = tostring(profile.level)
		parts.setXp(profile.xp / Formulas.xpForLevel(profile.level))
		local waiting = not profile.daily.bonus
		for _, state in profile.daily.missions do
			local mission = Missions.byId[state.id]
			waiting = waiting or (mission ~= nil and not state.claimed and state.progress >= mission.goal)
		end
		parts.missionBadge.Visible = waiting
		refreshMode()
	end)
	State.riftChanged:connect(function()
		riftState = nil
		eventEnds = 0
		banner.Visible = false
		Hud.pointer = nil
		refreshMode()
	end)
	Net.event("RiftState").OnClientEvent:Connect(function(state: any)
		if State.rift then
			riftState = state
		end
	end)
	Loot.carried:connect(function(coins, dust)
		parts.carried.Text = Formulas.short(coins)
		parts.carriedDust.Text = tostring(dust)
	end)
	EventFx.warned:connect(function(id)
		local event = Events.byId[id]
		Hud.shout("UH OH...", "Something is coming!", event.color, 2.3)
	end)
	EventFx.began:connect(function(id, endsAt)
		local event = Events.byId[id]
		eventEnds = endsAt
		parts.eventName = event.shout
		parts.eventChip.TextColor3 = event.color
		Hud.shout(event.shout, event.hint, event.color, 3.2)
	end)
	EventFx.ended:connect(function()
		eventEnds = 0
	end)
	Net.event("Challenge").OnClientEvent:Connect(function(state: any)
		if state.phase == "won" then
			Hud.shout("BOOM! DRUM MASTER!", "Something woke up...", Kit.color.sun, 3.5)
		elseif state.phase == "lost" then
			Hud.shout("So close!", "Hop on the middle drum to try again", Kit.color.pink, 2.5)
		else
			Hud.shout(`{state.hits} / {state.need}`, "Get on the glowing drum!", Kit.color.sun, 1.4)
		end
	end)
	Net.event("Bubble").OnClientEvent:Connect(function(player: Player, on: boolean)
		if on and player == Players.LocalPlayer then
			Hud.shout("Bubbled!", "It pops by itself, or a friend can boop it", Kit.color.sky, 2.2)
		end
	end)
end

return Hud
