--!strict
-- The map of the Wilds, the garage, and the list of races.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.Wilds)
local Shop = require(Shared.Config.Shop)
local Story = require(Shared.Config.Story)
local Types = require(Shared.Types)
local Vehicles = require(Shared.Config.Vehicles)
local Courses = require(Shared.Lib.Courses)
local Finds = require(Shared.Lib.Finds)
local Land = require(Shared.Lib.Land)
local State = require(script.Parent.Parent.State)
local World = script.Parent.Parent.World
local Ambience = require(World.Ambience)
local Coachwork = require(World.Coachwork)
local Movement = require(World.Movement)
local Wander = require(World.Wander)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Panels = require(script.Parent.Panels)
local Roam = require(script.Parent.Roam)

local Atlas = {}

-- The map -----------------------------------------------------------------------------------

local CELLS = 104
local INKS = {
	Color3.fromRGB(150, 168, 104),
	Color3.fromRGB(104, 132, 80),
	Color3.fromRGB(214, 160, 110),
	Color3.fromRGB(190, 188, 184),
	Color3.fromRGB(232, 214, 170),
	Color3.fromRGB(104, 88, 84),
}
local SEA, SNOW = Color3.fromRGB(116, 164, 178), Color3.fromRGB(240, 242, 244)

type Strip = { x: number, y: number, w: number, color: Color3 }
local strips: { Strip }? = nil

-- The land as rows of colour, joined up where neighbours match, so it takes few frames.
local function survey(): { Strip }
	if strips then
		return strips
	end
	local list: { Strip } = {}
	local step = Config.HALF * 2 / CELLS
	for row = 0, CELLS - 1 do
		local last: Strip? = nil
		for column = 0, CELLS - 1 do
			local x, z = -Config.HALF + (column + 0.5) * step, -Config.HALF + (row + 0.5) * step
			local g = Land.at(x, z)
			local high = g.h - Config.SEA
			local color: Color3? = nil
			if high > 0.5 then
				color = if g.biome == 4 and high > 110 then SNOW else INKS[g.biome]
			end
			if color and last and last.color == color and last.x + last.w == column then
				last.w += 1
			elseif color then
				last = { x = column, y = row, w = 1, color = color }
				table.insert(list, last)
			else
				last = nil
			end
		end
	end
	strips = list
	return list
end

local function spot(x: number, z: number): UDim2
	return UDim2.fromScale((x + Config.HALF) / (Config.HALF * 2), (z + Config.HALF) / (Config.HALF * 2))
end

local function map(body: Frame): () -> ()
	local sheet = Kit.box({ BackgroundColor3 = SEA, ClipsDescendants = true, Size = UDim2.new(0, 482, 1, 0), Parent = body }, { Kit.corner(18), Kit.stroke(4, Color3.fromRGB(96, 74, 52)) })
	for _, strip in survey() do
		Kit.box({
			BackgroundColor3 = strip.color,
			Position = UDim2.fromScale(strip.x / CELLS, strip.y / CELLS),
			Size = UDim2.new(strip.w / CELLS, 1, 1 / CELLS, 1), -- a pixel over, so no seams show
			Parent = sheet,
		})
	end
	for _, track in Land.tracks do
		for i = 1, #track.spots, 5 do
			local s = track.spots[i]
			Kit.box(
				{ BackgroundColor3 = Color3.fromRGB(250, 240, 214), AnchorPoint = Vector2.new(0.5, 0.5), Position = spot(s.x, s.z), Size = UDim2.fromOffset(4, 4), ZIndex = 2, Parent = sheet },
				{ Kit.corner(2) }
			)
		end
	end
	local side = Kit.box({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(1, -500, 1, 0), Parent = body })
	local chosen = ""
	local pins = Kit.box({ Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = sheet })

	local view: { draw: (Types.Profile) -> () } = { draw = function() end }
	function view.draw(profile: Types.Profile)
		Kit.clear(pins)
		Kit.clear(side)
		local stones = 0
		for _, place in Config.places do
			local found = profile.wilds.stones[place.id] == true
			stones += if found then 1 else 0
			local big = chosen == place.id
			Kit.button({
				Name = `Pin_{place.id}`,
				Text = if found then "" else "?",
				TextSize = 20,
				BackgroundColor3 = if big then Kit.color.pink elseif found then Kit.color.mint else Color3.fromRGB(120, 112, 124),
				Radius = 20,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = spot(place.x, place.z),
				Size = UDim2.fromOffset(if big then 40 else 32, if big then 40 else 32),
				ZIndex = 4,
				Parent = pins,
			}, function()
				chosen = place.id
				view.draw(State.profile :: Types.Profile)
			end)
			if found then
				Kit.outlined({
					Text = place.name,
					TextSize = 16,
					TextXAlignment = Enum.TextXAlignment.Center,
					AnchorPoint = Vector2.new(0.5, 0),
					Position = spot(place.x, place.z) + UDim2.fromOffset(0, 17),
					Size = UDim2.fromOffset(170, 20),
					ZIndex = 5,
					Parent = pins,
				}, 2)
			end
		end
		local root = Movement.root()
		if root and Land.inside(root.Position.X, root.Position.Z) then
			Kit.box({
				BackgroundColor3 = Kit.color.sun,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = spot(root.Position.X, root.Position.Z),
				Rotation = 45,
				Size = UDim2.fromOffset(18, 18),
				ZIndex = 6,
				Parent = pins,
			}, { Kit.stroke(3) })
		end

		local place = Config.byId[chosen]
		local found = place ~= nil and profile.wilds.stones[place.id] == true
		Kit.text({
			Text = if place then (if found then place.name else "Somewhere new") else "The Wilds",
			TextSize = 34,
			Size = UDim2.new(1, 0, 0, 40),
			Parent = side,
		})
		Kit.text({
			Text = if place
				then (if found then place.blurb else "Nobody has told you about this place. Find its waystone and you can travel here any time.")
				else "What stayed behind when the land let go. Step off any island and glide down, or start from Lowhum.",
			Font = Kit.body,
			TextSize = 18,
			TextColor3 = Kit.color.soft,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(0, 44),
			Size = UDim2.new(1, 0, 0, 72),
			Parent = side,
		})
		local buttons = Kit.box({ Position = UDim2.fromOffset(0, 122), Size = UDim2.new(1, 0, 0, 130), Parent = side }, { Kit.list(Enum.FillDirection.Vertical, 10) })
		local function add(text: string, color: Color3, order: number, run: () -> ())
			Kit.button({ Text = text, TextSize = 24, BackgroundColor3 = color, Size = UDim2.new(1, 0, 0, 56), LayoutOrder = order, Parent = buttons }, run)
		end
		if place and found then
			add(`Travel to {place.name}`, Kit.color.mint, 1, function()
				if State.ask("GoPlace", place.id) then
					Panels.close()
				end
			end)
		elseif not place then
			add(if Ambience.inWilds() then "Back to Lowhum" else "Go down to Lowhum", Kit.color.mint, 1, function()
				if State.ask("GoPlace", "lowhum") then
					Panels.close()
				end
			end)
			add("Races", Kit.color.pink, 2, function()
				Panels.show("Races")
			end)
		end
		if place then
			add("Show me the way", Kit.color.sky, 2, function()
				Hud.guide = { at = Land.place(place.id).Position + Vector3.new(0, 26, 0), text = if found then place.name else "?", color = Kit.color.sun }
				Panels.close()
			end)
		end

		local today = if profile.daily.day == State.today().day then #profile.daily.finds else 0
		local echoes = Wander.echoes()
		for i, row in
			{
				{ name = "Waystones", have = stones, of = #Config.places, color = Kit.color.mint },
				{ name = "Echoes", have = echoes, of = #Story.echoes, color = Color3.fromRGB(180, 160, 255) },
				{ name = "Found today", have = today, of = Finds.FRIENDS + Finds.CHESTS, color = Kit.color.sun },
			}
		do
			local line = Kit.box({ BackgroundColor3 = Kit.color.cardDeep, Position = UDim2.fromOffset(0, 268 + (i - 1) * 74), Size = UDim2.new(1, 0, 0, 64), Parent = side }, { Kit.corner(16) })
			Kit.text({ Text = row.name, TextSize = 21, Position = UDim2.fromOffset(16, 6), Size = UDim2.new(1, -110, 0, 28), Parent = line })
			Kit.text({ Text = `{row.have} of {row.of}`, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, -16, 0, 28), Parent = line })
			local bar, set = Kit.bar({ Position = UDim2.fromOffset(16, 40), Size = UDim2.new(1, -32, 0, 12) }, row.color)
			bar.Parent = line
			set(row.have / row.of)
		end
	end
	return State.watch({ "wilds", "daily" }, view.draw)
end

-- The garage -------------------------------------------------------------------------------------

-- A still picture of a vehicle. Its meshes may take a moment, so it fades in when ready.
function Atlas.picture(id: string, skin: string, paint: string, props: { [string]: any }): ViewportFrame
	props.BackgroundTransparency = 1
	props.Ambient = Color3.fromRGB(196, 198, 206)
	props.LightColor = Color3.fromRGB(255, 250, 240)
	props.LightDirection = Vector3.new(-0.6, -1, 0.7)
	local frame: ViewportFrame = Kit.new("ViewportFrame", props)
	local info = Vehicles.byId[id]
	local camera = Instance.new("Camera")
	camera.FieldOfView = 24
	local far = if info.mode == "air" then 44 elseif info.mode == "water" then 34 else 32
	camera.CFrame = CFrame.lookAt(Vector3.new(0.62, 0.36, -0.8).Unit * far, Vector3.new(0, if info.mode == "air" then 1.6 else 0.4, 0))
	camera.Parent = frame
	frame.CurrentCamera = camera
	task.defer(function() -- by then the caller has put the frame somewhere
		local shell = Coachwork.build(id, skin, paint)
		if not frame.Parent then
			shell.folder:Destroy()
			return
		end
		local parts: { BasePart }, frames: { CFrame } = {}, {}
		Coachwork.pose(shell, id, CFrame.identity, CFrame.identity, 0.3, -0.5, nil, parts, frames)
		for i, part in parts do
			part.CFrame = frames[i]
		end
		shell.folder.Parent = frame
	end)
	return frame
end

local looking = ""

local function garage(body: Frame): () -> ()
	local left = Kit.box({ Size = UDim2.new(0, 560, 1, 0), Parent = body })
	local right = Kit.box({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(1, -580, 1, 0), Parent = body })
	local view: { draw: (Types.Profile) -> () } = { draw = function() end }
	function view.draw(profile: Types.Profile)
		Kit.clear(left)
		Kit.clear(right)
		local id = if Vehicles.byId[looking] then looking else profile.equipped.vehicle
		local info = Vehicles.byId[id] or Vehicles.list[1]
		local owned = profile.owned.vehicle[info.id] == true

		local stage = Kit.box({ BackgroundColor3 = Color3.fromRGB(58, 62, 72), Size = UDim2.new(1, 0, 0, 262), Parent = left }, {
			Kit.corner(22),
			Kit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 122, 134)) }),
		})
		Atlas.picture(info.id, profile.equipped.skin, profile.equipped.paint, { Size = UDim2.fromScale(1, 1), Parent = stage })
		local tabs = Kit.box({ Position = UDim2.fromOffset(0, 274), Size = UDim2.new(1, 0, 0, 72), Parent = left }, { Kit.list(Enum.FillDirection.Horizontal, 8) })
		for i, other in Vehicles.list do
			local have = profile.owned.vehicle[other.id] == true
			Kit.button({
				Name = `Car_{other.id}`,
				BackgroundColor3 = if other == info then Kit.color.pink elseif have then Kit.color.card else Kit.color.cardDeep,
				Size = UDim2.fromOffset(134, 68),
				LayoutOrder = i,
				Parent = tabs,
			}, function()
				looking = other.id
				view.draw(State.profile :: Types.Profile)
			end, {
				Kit.text({ Text = other.name, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(4, 10), Size = UDim2.new(1, -8, 0, 22) }),
				Kit.text({
					Text = if have then "Yours" else `{other.coins} coins`,
					Font = Kit.body,
					TextSize = 14,
					TextColor3 = Kit.color.soft,
					TextXAlignment = Enum.TextXAlignment.Center,
					Position = UDim2.fromOffset(4, 32),
					Size = UDim2.new(1, -8, 0, 20),
				}),
			})
		end
		-- Paint, and for land cars bodywork.
		local row = Kit.scroll(
			{ Position = UDim2.fromOffset(0, 356), Size = UDim2.new(1, 0, 1, -356), ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X, Parent = left },
			{
				Kit.pad(5),
				Kit.list(Enum.FillDirection.Horizontal, 10),
			}
		)
		for i, item in Shop.cosmetics do
			local list: { [string]: boolean }? = if item.kind == "paint" then profile.owned.paint elseif item.kind == "skin" then profile.owned.skin else nil
			if list then
				local have, worn = list[item.id] == true, (profile.equipped :: any)[item.kind] == item.id
				Kit.button({
					Name = `Look_{item.id}`,
					BackgroundColor3 = item.colors[1],
					Size = UDim2.fromOffset(94, 88),
					LayoutOrder = (if have then 0 else 100) + (if item.kind == "skin" then 50 else 0) + i,
					Parent = row,
				}, function()
					if have then
						State.ask("EquipCosmetic", item.kind, if worn and item.kind == "skin" then "" else item.id)
					elseif item.coins > 0 then
						State.ask("BuyCosmetic", item.id)
					elseif item.product then
						Panels.show("Shop", item.kind)
					else
						State.toast:fire("Hear every echo in the Wilds to earn this one", "info")
					end
				end, {
					Kit.box({ BackgroundColor3 = item.colors[2], Position = UDim2.fromScale(0.62, 0.12), Size = UDim2.fromScale(0.26, 0.28) }, { Kit.corner(14) }),
					Kit.outlined({
						Text = item.name,
						TextSize = 14,
						TextWrapped = true,
						TextXAlignment = Enum.TextXAlignment.Center,
						Position = UDim2.new(0, 3, 0, 34),
						Size = UDim2.new(1, -6, 0, 32),
					}, 2),
					Kit.outlined({
						Text = if worn then "On" elseif have then "Use" elseif item.coins > 0 then tostring(item.coins) elseif item.product then "Special" else "Earn it",
						TextSize = 14,
						TextColor3 = Kit.color.sun,
						TextXAlignment = Enum.TextXAlignment.Center,
						Position = UDim2.new(0, 3, 0, 65),
						Size = UDim2.new(1, -6, 0, 18),
					}, 2),
				})
			end
		end

		Kit.text({ Text = info.name, TextSize = 32, Size = UDim2.new(1, 0, 0, 40), Parent = right })
		Kit.text({
			Text = `{info.blurb}\n{Wander.modes[info.mode]}.`,
			Font = Kit.body,
			TextSize = 18,
			TextColor3 = Kit.color.soft,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(0, 44),
			Size = UDim2.new(1, 0, 0, 72),
			Parent = right,
		})
		for i, name in { "Speed", "Grip", "Afloat" } do
			Kit.text({ Text = name, TextSize = 19, Position = UDim2.fromOffset(0, 126 + (i - 1) * 38), Size = UDim2.fromOffset(90, 28), Parent = right })
			local bar, set = Kit.bar({ Position = UDim2.fromOffset(96, 133 + (i - 1) * 38), Size = UDim2.new(1, -100, 0, 16) }, Kit.color.sun)
			bar.Parent = right
			set(info.bars[i])
		end
		Kit.button({
			Name = "TakeIt",
			Text = if not owned then `Buy for {info.coins} coins` elseif Ambience.inWilds() then "Drive" else "Choose",
			TextSize = 26,
			BackgroundColor3 = if owned then Kit.color.mint else Kit.color.sun,
			Position = UDim2.fromOffset(0, 256),
			Size = UDim2.new(1, 0, 0, 66),
			Parent = right,
		}, function()
			if not owned then
				State.ask("BuyCosmetic", info.id)
			elseif Ambience.inWilds() then
				if State.ask("Drive", info.id) then
					Panels.close()
				end
			elseif State.ask("EquipCosmetic", "vehicle", info.id) then
				State.toast:fire(`{info.name} will be waiting in the Wilds`, "good")
			end
		end)
		Kit.button({ Text = "Races", TextSize = 24, BackgroundColor3 = Kit.color.sky, Position = UDim2.fromOffset(0, 334), Size = UDim2.new(1, 0, 0, 56), Parent = right }, function()
			Panels.show("Races")
		end)
		Kit.text({
			Text = "Every look drives the same. Speed is only ever earned.",
			Font = Kit.body,
			TextSize = 15,
			TextColor3 = Kit.color.soft,
			TextWrapped = true,
			Position = UDim2.fromOffset(0, 400),
			Size = UDim2.new(1, 0, 0, 40),
			Parent = right,
		})
	end
	return State.watch({ "owned", "equipped", "coins" }, view.draw)
end

-- Races ----------------------------------------------------------------------------------------------

local function races(body: Frame): () -> ()
	local list = Kit.box({ Size = UDim2.fromScale(1, 1), Parent = body }, { Kit.list(Enum.FillDirection.Vertical, 12) })
	return State.watch({ "wilds" }, function(profile)
		Kit.clear(list)
		for i, race in Config.races do
			local best, medal = profile.wilds.best[race.id], profile.wilds.medals[race.id] or 0
			local row = Kit.box({ BackgroundColor3 = Kit.color.card, Size = UDim2.new(1, 0, 0, 106), LayoutOrder = i, Parent = list }, {
				Kit.corner(20),
				Kit.text({ Text = race.name, TextSize = 27, Position = UDim2.fromOffset(104, 12), Size = UDim2.new(1, -420, 0, 32) }),
				Kit.text({ Text = race.blurb, Font = Kit.body, TextSize = 17, TextColor3 = Kit.color.soft, Position = UDim2.fromOffset(104, 44), Size = UDim2.new(1, -420, 0, 22) }),
				Kit.text({
					Text = `Gold {race.gold}s   Silver {race.silver}s   Bronze {race.bronze}s`,
					TextSize = 17,
					TextColor3 = Kit.color.sun,
					Position = UDim2.fromOffset(104, 68),
					Size = UDim2.new(1, -420, 0, 24),
				}),
				Kit.text({
					Text = if best then `Best {Roam.time(best)}` else "Not raced yet",
					TextSize = 21,
					TextXAlignment = Enum.TextXAlignment.Right,
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -196, 0, 0),
					Size = UDim2.new(0, 170, 1, 0),
				}),
			})
			Kit.box({
				BackgroundColor3 = if medal > 0 then Roam.medals[medal].color else Kit.color.cardDeep,
				Position = UDim2.fromOffset(20, 19),
				Size = UDim2.fromOffset(68, 68),
				Parent = row,
			}, {
				Kit.corner(34),
				Kit.stroke(4),
				Kit.outlined({
					Text = if medal > 0 then string.sub(Roam.medals[medal].name, 1, 1) else "",
					TextSize = 32,
					TextXAlignment = Enum.TextXAlignment.Center,
					Size = UDim2.fromScale(1, 1),
				}),
			})
			Kit.button({
				Text = "Show me",
				TextSize = 22,
				BackgroundColor3 = Kit.color.sky,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -18, 0.5, 0),
				Size = UDim2.fromOffset(150, 60),
				Parent = row,
			}, function()
				Hud.guide = { at = Courses.byId[race.id].gates[1].Position + Vector3.new(0, 16, 0), text = "START", color = Kit.color.sun }
				Panels.close()
			end)
		end
	end)
end

function Atlas.start()
	Panels.add("Map", "The Wilds", Color3.fromRGB(116, 140, 86), map)
	Panels.add("Garage", "Nyoom & Daughter Motors", Color3.fromRGB(176, 88, 58), garage)
	Panels.add("Races", "Races", Kit.color.pink, races)
	-- Kept out of the way of the first visit: the survey takes a moment.
	task.delay(6, survey)
	Players.LocalPlayer:GetAttributeChangedSignal("Rift"):Connect(function()
		Hud.guide = nil
	end)
end

return Atlas
