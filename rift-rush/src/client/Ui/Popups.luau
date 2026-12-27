--!strict
-- Toasts, new-friend celebrations, rift invites and the end-of-rift results.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Creatures = require(Shared.Config.Creatures)
local Mutations = require(Shared.Config.Mutations)
local Rarities = require(Shared.Config.Rarities)
local Formulas = require(Shared.Lib.Formulas)
local State = require(script.Parent.Parent.State)
local Audio = require(script.Parent.Parent.Audio)
local Kit = require(script.Parent.Kit)
local Screen = require(script.Parent.Screen)
local Panels = require(script.Parent.Panels)

local Popups = {}

local layer: Frame
local toasts: Frame
local queue: { { id: string, mut: string, new: boolean } } = {}
local celebrating = false

local function tween(target: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(target, TweenInfo.new(seconds, style or Enum.EasingStyle.Back), goal):Play()
end

local tones: { [string]: Color3 } = { good = Kit.color.mint, bad = Color3.fromRGB(255, 84, 104), info = Kit.color.sky }

function Popups.toast(text: string, kind: string)
	-- Three at most. More than that is noise.
	local showing: { GuiObject } = {}
	for _, child in toasts:GetChildren() do
		if child:IsA("GuiObject") then
			table.insert(showing, child)
		end
	end
	if #showing >= 3 then
		showing[1]:Destroy()
	end
	local toast = Kit.box(
		{ BackgroundColor3 = tones[kind] or tones.info, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 44), LayoutOrder = math.floor(os.clock() * 100) % 1000000 },
		{
			Kit.corner(22),
			Kit.stroke(3),
			Kit.new("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }),
			Kit.text({ Text = text, TextSize = 22, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0) }),
		}
	)
	toast.Parent = toasts
	if kind == "bad" then
		Audio.play("nope")
	end
	task.delay(3.2, function()
		toast:Destroy()
	end)
end

-- A card at the side of the screen: big enough to enjoy, never in the way of play.
local function celebrate()
	if celebrating then
		return
	end
	celebrating = true
	while #queue > 0 do
		local item = table.remove(queue, 1) :: any
		local creature = Creatures.byId[item.id]
		local rarity = Rarities.byId[creature.rarity]
		local mutation = Mutations.byId[item.mut]
		local color = if mutation then mutation.color else rarity.color
		local card = Kit.box({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 380, 0.4, 0),
			Size = UDim2.fromOffset(300, 330),
			BackgroundColor3 = Kit.color.panel,
			Parent = layer,
		}, {
			Kit.corner(26),
			Kit.stroke(6, color),
			Kit.outlined({
				Text = if item.new then "NEW FRIEND!" else "NEW MUTATION!",
				TextColor3 = Kit.color.sun,
				TextSize = 32,
				TextXAlignment = Enum.TextXAlignment.Center,
				Position = UDim2.fromOffset(0, 12),
				Size = UDim2.new(1, 0, 0, 40),
			}),
			Kit.creature(item.id, { mut = item.mut }, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 48), Size = UDim2.fromOffset(190, 190) }),
			Kit.outlined({
				Text = if mutation then `{mutation.name} {creature.name}` else creature.name,
				TextSize = 30,
				TextXAlignment = Enum.TextXAlignment.Center,
				Position = UDim2.fromOffset(0, 236),
				Size = UDim2.new(1, 0, 0, 36),
			}),
			Kit.text({
				Text = creature.rarity,
				TextSize = 22,
				TextColor3 = rarity.color,
				TextXAlignment = Enum.TextXAlignment.Center,
				Position = UDim2.fromOffset(0, 272),
				Size = UDim2.new(1, 0, 0, 26),
			}),
		})
		Audio.play("win", if rarity.order >= 4 then 0.8 else 1)
		tween(card, 0.45, { Position = UDim2.new(1, -24, 0.4, 0) })
		task.wait(if rarity.order >= 4 then 3.2 else 2.2)
		tween(card, 0.25, { Position = UDim2.new(1, 380, 0.4, 0) }, Enum.EasingStyle.Quad)
		task.wait(0.3)
		card:Destroy()
	end
	celebrating = false
end

local function results(data: any)
	Panels.close()
	local caught: { any } = data.caught
	local lines: { Instance } = {
		Kit.list(Enum.FillDirection.Vertical, 6),
	}
	local function line(label: string, value: string, color: Color3?)
		table.insert(
			lines,
			Kit.box({ Size = UDim2.new(1, 0, 0, 28), LayoutOrder = #lines }, {
				Kit.text({ Text = label, TextSize = 21, TextColor3 = Kit.color.soft, Size = UDim2.fromScale(1, 1) }),
				Kit.text({ Text = value, TextSize = 23, TextColor3 = color or Kit.color.text, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromScale(1, 1) }),
			})
		)
	end
	if data.escaped then
		line("Heat", string.format("x%.1f", data.heat), Kit.color.sun)
		if data.party > 0 then
			line("Party bonus", `+{math.round(data.party * 100)}%`, Kit.color.mint)
		end
		if data.friends > 0 then
			line("Friend bonus", `+{math.round(data.friends * 100)}%`, Kit.color.mint)
		end
		if data.solo > 0 then
			line("Lone explorer bonus", `+{math.round(data.solo * 100)}%`, Kit.color.mint)
		end
		if data.gateBonus then
			line("Caught the runaway exit", "x1.5", Kit.color.mint)
		end
	else
		line("The rift burped you out", "kept 60%", Kit.color.pink)
	end
	line("Events survived", tostring(data.events))
	line("XP", `+{data.xp}`)

	local faces: { Instance } = { Kit.list(Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center) }
	for i = 1, math.min(#caught, 6) do
		local item = caught[i]
		table.insert(
			faces,
			Kit.box({ BackgroundColor3 = Kit.color.cardDeep, Size = UDim2.fromOffset(78, 78), LayoutOrder = if item.new then i - 100 else i }, {
				Kit.corner(16),
				Kit.stroke(3, Rarities.byId[Creatures.byId[item.id].rarity].color),
				Kit.creature(item.id, { mut = item.mut }, { Size = UDim2.fromScale(1, 1) }),
			})
		)
	end

	local shade = Kit.box({ BackgroundColor3 = Kit.color.ink, BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), Active = true, Parent = layer })
	local card = Kit.box({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 1.6),
		Size = UDim2.fromOffset(620, 520),
		BackgroundColor3 = Kit.color.panel,
		Parent = shade,
	}, {
		Kit.corner(30),
		Kit.stroke(6, if data.escaped then Kit.color.mint else Kit.color.pink),
		Kit.outlined({
			Text = if data.escaped then "ESCAPED!" else "BURPED OUT!",
			TextSize = 50,
			TextColor3 = if data.escaped then Kit.color.mint else Kit.color.pink,
			TextXAlignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(0, 16),
			Size = UDim2.new(1, 0, 0, 56),
		}, 4),
		Kit.box({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 82), Size = UDim2.fromOffset(500, 52) }, {
			Kit.list(Enum.FillDirection.Horizontal, 34, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center),
			Kit.amount("coin", `+{Formulas.short(data.coins)}`, 46, { LayoutOrder = 1 }),
			Kit.amount("dust", `+{data.dust}`, 46, { LayoutOrder = 2 }),
		}),
		Kit.box({ Position = UDim2.fromOffset(20, 148), Size = UDim2.new(1, -40, 0, 82) }, faces),
		Kit.box({ Position = UDim2.fromOffset(70, 246), Size = UDim2.new(1, -140, 0, 180) }, lines),
	})
	if #caught > 6 then
		Kit.text({
			Text = `and {#caught - 6} more`,
			TextSize = 18,
			TextColor3 = Kit.color.soft,
			TextXAlignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(0, 226),
			Size = UDim2.new(1, 0, 0, 20),
			Parent = card,
		})
	end
	Kit.button({
		Text = if data.tutorial then "PUT IT ON MY ISLAND!" else "NICE!",
		TextSize = 32,
		BackgroundColor3 = Kit.color.mint,
		Radius = 22,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -18),
		Size = UDim2.fromOffset(400, 68),
		Parent = card,
	}, function()
		shade:Destroy()
		if data.tutorial and #caught > 0 then
			State.ask("SetDisplay", caught[1].id, caught[1].mut, true)
			Popups.toast("Bounce Jungle unlocked! Open RIFTS to go", "good")
		end
	end)
	tween(card, 0.5, { Position = UDim2.fromScale(0.5, 0.5) })
	Audio.play(if data.escaped then "win" else "splat")
end

local invite: Frame? = nil

local function invited(id: number, host: string, world: string)
	if not State.profile or State.profile.tutorial == 0 or State.rift then
		return
	end
	if invite then
		invite:Destroy()
	end
	local card = Kit.box({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 122),
		Size = UDim2.fromOffset(330, 104),
		BackgroundColor3 = Kit.color.panel,
		Parent = layer,
	}, {
		Kit.corner(20),
		Kit.stroke(4, Kit.color.mint),
		Kit.text({ Text = `{host} opened a rift`, TextSize = 21, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -32, 0, 28) }),
		Kit.text({ Text = world, TextSize = 18, TextColor3 = Kit.color.soft, Position = UDim2.fromOffset(16, 34), Size = UDim2.new(1, -32, 0, 22) }),
	})
	invite = card
	local function dismiss()
		card:Destroy()
		if invite == card then
			invite = nil
		end
	end
	Kit.button({ Text = "JOIN", BackgroundColor3 = Kit.color.mint, Position = UDim2.fromOffset(196, 54), Size = UDim2.fromOffset(120, 42) }, function()
		dismiss()
		State.ask("JoinRift", id)
	end).Parent =
		card
	Kit.button({ Text = "Later", TextSize = 20, BackgroundColor3 = Kit.color.grey, Position = UDim2.fromOffset(92, 54), Size = UDim2.fromOffset(96, 42) }, dismiss).Parent = card
	task.delay(12, dismiss)
end

function Popups.start()
	layer = Screen.layer("Popups", 10)
	toasts = Kit.box({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 176), Size = UDim2.fromOffset(700, 160), Parent = layer }, {
		Kit.list(Enum.FillDirection.Vertical, 8, Enum.HorizontalAlignment.Center),
	})
	State.toast:connect(Popups.toast)
	Net.event("Discovery").OnClientEvent:Connect(function(id: string, mut: string, new: boolean)
		table.insert(queue, { id = id, mut = mut, new = new })
		celebrate()
	end)
	Net.event("Results").OnClientEvent:Connect(function(data: any)
		task.wait(0.5) -- let the teleport land first
		results(data)
	end)
	Net.event("Invite").OnClientEvent:Connect(invited)

	-- A soft swirl covers every teleport.
	Net.event("Teleporting").OnClientEvent:Connect(function()
		local cover = Kit.box({ BackgroundColor3 = Color3.fromRGB(72, 36, 140), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 50, Parent = layer })
		tween(cover, 0.2, { BackgroundTransparency = 0 }, Enum.EasingStyle.Quad)
		Audio.play("swoosh")
		task.wait(0.75)
		tween(cover, 0.45, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
		task.wait(0.5)
		cover:Destroy()
	end)
end

return Popups
