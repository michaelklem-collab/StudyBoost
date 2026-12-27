--!strict
-- The life of Skyhaven: townsfolk, what's on the market stalls, the Great Ring that
-- lights up as you read the journal, the day's lost notes, and fireworks.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Plan = require(Shared.Config.Haven)
local Story = require(Shared.Config.Story)
local Creatures = require(Shared.Config.Creatures)
local Mutations = require(Shared.Config.Mutations)
local Rarities = require(Shared.Config.Rarities)
local State = require(script.Parent.Parent.State)
local Audio = require(script.Parent.Parent.Audio)
local Actors = require(script.Parent.Actors)
local Folk = require(script.Parent.Folk)
local Fx = require(script.Parent.Fx)
local Movement = require(script.Parent.Movement)

local Town = {}

export type Action = { key: string, label: string, color: Color3, run: () -> () }

-- Set by the interface at start-up, so this module needs to know nothing about windows.
Town.openPanel = function(_name: string, _arg: any?) end
Town.talk = function(_person: Story.Townsfolk) end

type Person = { info: Story.Townsfolk, actor: Actors.Actor, at: Vector3, yaw: number }
type Stand = { info: Configuration, frame: CFrame, look: string, goods: { Actors.Actor }, sign: BillboardGui, owner: TextLabel, wish: TextLabel }
type Note = { spot: number, at: Vector3, parts: { BasePart }, offsets: { CFrame }, taken: boolean }

local people: { Person } = {}
local stands: { Stand } = {}
local notes: { Note } = {}
local notesFor = ""
local ring: { BasePart } = {}
local ringHomes: { CFrame } = {}
local ringLit = -1
local insidePortal = false
local shows: { { kind: string, untilTime: number, nextAt: number } } = {}

local INK = Color3.fromRGB(38, 24, 72)

local function label(parent: Instance, y: number, height: number, size: number, color: Color3): TextLabel
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Position = UDim2.fromOffset(0, y)
	text.Size = UDim2.new(1, 0, 0, height)
	text.Font = Enum.Font.FredokaOne
	text.TextSize = size
	text.TextColor3 = color
	text.Text = ""
	text.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = INK
	stroke.Parent = text
	return text
end

local function board(at: Vector3, distance: number): BillboardGui
	local anchor = Fx.part(Vector3.one * 0.2, CFrame.new(at), INK)
	anchor.Transparency = 1
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(260, 56)
	gui.MaxDistance = distance
	gui.Parent = anchor
	return gui
end

-- Townsfolk --------------------------------------------------------------------------

local function settle()
	for _, info in Story.folk do
		local place = (Plan.folk :: any)[info.id]
		local at = (Plan.center * CFrame.new(place.pos)).Position
		local yaw = math.rad(place.yaw)
		local actor = Actors.add(info.creature, at, { mut = info.mut, stage = info.stage, yaw = yaw, hat = info.hat, scale = 1.05 })
		table.insert(people, { info = info, actor = actor, at = at, yaw = yaw })
		local gui = board(at + Vector3.new(0, 8.2, 0), 75)
		label(gui, 0, 30, 26, Color3.fromRGB(255, 226, 120)).Text = info.name
		label(gui, 28, 22, 18, Color3.new(1, 1, 1)).Text = info.role
	end
end

-- Stalls -----------------------------------------------------------------------------

local function dressStall(stand: Stand)
	local owner = stand.info:GetAttribute("OwnerName") :: string
	local goods = stand.info:GetAttribute("Goods") :: string
	local wish = stand.info:GetAttribute("Wish") :: string
	stand.owner.Text = if owner ~= "" then `{owner}'s stall` else "Free stall"
	stand.owner.TextColor3 = if owner ~= "" then Color3.fromRGB(255, 226, 120) else Color3.fromRGB(190, 236, 210)
	stand.sign.MaxDistance = if owner ~= "" then 90 else 42 -- a square full of "free" signs is clutter
	local wanted = Creatures.byId[wish]
	stand.wish.Text = if wanted then `Looking for: {wanted.name}` else ""
	if goods == stand.look then
		return
	end
	stand.look = goods
	for _, actor in stand.goods do
		Actors.vanish(actor)
	end
	stand.goods = {}
	local list = if goods == "" then {} else string.split(goods, ",")
	for i, text in list do
		local id, mut, stage = Folk.parse(text)
		if id then
			local at = stand.frame * CFrame.new((i - (#list + 1) / 2) * 2.4, 3, -1.5)
			local _, yaw = stand.frame:ToOrientation()
			table.insert(stand.goods, Actors.add(id, at.Position, { mut = mut, stage = stage, scale = 0.42, yaw = yaw }))
		end
	end
end

local function openMarket()
	local folder = ReplicatedStorage:WaitForChild("Stalls")
	for i = 1, Plan.stalls do
		local info = folder:WaitForChild(tostring(i)) :: Configuration
		local frame = Plan.stall(i)
		local gui = board((frame * CFrame.new(0, 10.4, -1.5)).Position, 95)
		local stand: Stand = {
			info = info,
			frame = frame,
			look = "",
			goods = {},
			sign = gui,
			owner = label(gui, 0, 30, 25, Color3.new(1, 1, 1)),
			wish = label(gui, 28, 24, 18, Color3.new(1, 1, 1)),
		}
		stands[i] = stand
		dressStall(stand)
		info.AttributeChanged:Connect(function()
			dressStall(stand)
		end)
	end
end

-- The Great Ring ------------------------------------------------------------------------

local function raiseRing()
	local count = #Story.pages
	for i = 1, count do
		local a = i / count * 2 * math.pi
		local size = Vector3.new(Plan.ringRadius * 0.29, 5.4 + i % 3, 5)
		ring[i] = Fx.part(size, CFrame.new(0, -300, 0), Color3.fromRGB(120, 110, 150))
		ring[i].Material = Enum.Material.Slate
		ringHomes[i] = CFrame.new(math.cos(a) * Plan.ringRadius, math.sin(a) * Plan.ringRadius, 0) * CFrame.Angles(0, 0, a + math.pi / 2)
	end
end

local function lightRing(found: number)
	if found == ringLit then
		return
	end
	local before = ringLit
	ringLit = found
	for i, stone in ring do
		local lit = i <= found
		stone.Material = if lit then Enum.Material.Neon else Enum.Material.Slate
		stone.Color = if lit then Color3.fromHSV((0.42 + i / #ring * 0.5) % 1, 0.45, 1) else Color3.fromRGB(120, 110, 150)
	end
	if before >= 0 and found > before then
		Audio.play("win", 0.7)
	end
end

-- Lost notes -----------------------------------------------------------------------------

local function layNotes()
	local profile = State.profile
	if not profile then
		return
	end
	local day = State.today().day
	local key = `{day}:{if profile.daily.day == day then #profile.daily.notes else 0}`
	if key == notesFor then
		return
	end
	notesFor = key
	for _, note in notes do
		for _, p in note.parts do
			p:Destroy()
		end
	end
	notes = {}
	for i, spot in Plan.notes(day) do
		if profile.daily.day ~= day or not table.find(profile.daily.notes, spot) then
			local color = Color3.fromHSV(i / 6, 0.5, 1)
			local at = (Plan.center * CFrame.new(Plan.noteSpots[spot])).Position
			local note: Note = { spot = spot, at = at, parts = {}, offsets = {}, taken = false }
			local function add(size: Vector3, offset: CFrame, shape: Enum.PartType?)
				table.insert(note.parts, Fx.part(size, CFrame.new(at), color, true, shape))
				table.insert(note.offsets, offset)
			end
			add(Vector3.one * 1.2, CFrame.new(-0.7, -0.8, 0), Enum.PartType.Ball)
			add(Vector3.one * 1.2, CFrame.new(0.9, -0.5, 0), Enum.PartType.Ball)
			add(Vector3.new(0.25, 2.4, 0.25), CFrame.new(-0.2, 0.3, 0))
			add(Vector3.new(0.25, 2.4, 0.25), CFrame.new(1.4, 0.6, 0))
			add(Vector3.new(1.85, 0.5, 0.3), CFrame.new(0.6, 1.65, 0) * CFrame.Angles(0, 0, 0.18))
			table.insert(notes, note)
		end
	end
end

local function take(note: Note)
	note.taken = true
	task.spawn(function()
		local ok, found = State.ask("TakeNote", note.spot)
		if ok then
			Fx.burst(note.at, note.parts[1].Color, 26, 18)
			Fx.say(note.at + Vector3.new(0, 3, 0), `Lost note {found} of {Plan.notesPerDay}`, Color3.fromRGB(255, 240, 170), 30)
			Audio.play("gem", 0.8 + (tonumber(found) or 1) * 0.12)
		else
			task.wait(2)
			note.taken = false
		end
	end)
end

-- Fireworks --------------------------------------------------------------------------------

local function firework(center: Vector3)
	local spread = if State.rift then 90 else 120
	local at = center + Vector3.new((math.random() - 0.5) * spread, 62 + math.random() * 40, (math.random() - 0.5) * spread)
	local color = Color3.fromHSV(math.random(), 0.6, 1)
	local rocket = Fx.part(Vector3.new(0.6, 3, 0.6), CFrame.new(at - Vector3.new(0, 60, 0)), color, true)
	Fx.tween(rocket, 0.8, { CFrame = CFrame.new(at) }, Enum.EasingStyle.Quad)
	task.delay(0.8, function()
		rocket:Destroy()
		Fx.burst(at, color, 60, 46)
		Fx.burst(at, Color3.new(1, 1, 1), 16, 24)
		local flash = Fx.part(Vector3.one * 2, CFrame.new(at), color, true, Enum.PartType.Ball)
		flash.Transparency = 0.3
		Fx.tween(flash, 0.4, { Size = Vector3.one * 15, Transparency = 1 })
		task.delay(0.45, function()
			flash:Destroy()
		end)
		Audio.play("bounce", 0.4 + math.random() * 0.2)
	end)
end

-- What can be done here ------------------------------------------------------------------

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local PINK, MINT, SUN = Color3.fromRGB(255, 96, 150), Color3.fromRGB(52, 214, 176), Color3.fromRGB(255, 198, 60)

-- The one most useful thing to offer the player where they're standing, or nil.
function Town.nearby(): Action?
	local root = Movement.root()
	local profile = State.profile
	local me = Players.LocalPlayer
	if not root or not profile or profile.tutorial == 0 or State.rift or me:GetAttribute("Trading") then
		return nil
	end
	local at = root.Position
	if Plan.near(at) then
		for i, stand in stands do
			local front = (stand.frame * CFrame.new(0, 0, -5.5)).Position
			if flat(at, front) < 6.5 or flat(at, stand.frame.Position) < 6.5 then
				local owner = stand.info:GetAttribute("Owner") :: number
				if owner == 0 then
					return {
						key = `free{i}`,
						label = "Set up my stall",
						color = MINT,
						run = function()
							if State.ask("ClaimStall", i) then
								Town.openPanel("Trade", "stall")
							end
						end,
					}
				elseif owner == me.UserId then
					return {
						key = `mine{i}`,
						label = "Arrange my stall",
						color = MINT,
						run = function()
							Town.openPanel("Trade", "stall")
						end,
					}
				end
				return {
					key = `shop{owner}`,
					label = `Trade with {stand.info:GetAttribute("OwnerName")}`,
					color = SUN,
					run = function()
						State.ask("TradeAsk", owner)
					end,
				}
			end
		end
		for _, person in people do
			if flat(at, person.at) < 10 then
				return {
					key = person.info.id,
					label = `Talk to {person.info.name}`,
					color = PINK,
					run = function()
						person.actor.pop = 1
						Audio.play("boop", Creatures.byId[person.info.creature].pitch)
						Town.talk(person.info)
					end,
				}
			end
		end
	end
	local best: Player? = nil
	local nearest = 9
	for _, other in Players:GetPlayers() do
		if other ~= me and other:GetAttribute("Rift") == nil and not other:GetAttribute("Trading") then
			local character = other.Character
			local theirs = character and character:FindFirstChild("HumanoidRootPart")
			if theirs and theirs:IsA("BasePart") and (theirs.Position - at).Magnitude < nearest then
				nearest = (theirs.Position - at).Magnitude
				best = other
			end
		end
	end
	if best then
		local other = best
		return {
			key = `player{other.UserId}`,
			label = `Trade with {other.DisplayName}`,
			color = SUN,
			run = function()
				State.ask("TradeAsk", other.UserId)
			end,
		}
	end
	return nil
end

-- "Crystal Moonmoth", for lists and labels.
function Town.nameOf(id: string, mut: string): (string, Color3)
	local creature = Creatures.byId[id]
	local mutation = Mutations.byId[mut]
	return if mutation then `{mutation.name} {creature.name}` else creature.name, if mutation then mutation.color else Rarities.byId[creature.rarity].color
end

function Town.step()
	local root = Movement.root()
	local now = os.clock()
	for i = #shows, 1, -1 do
		local show = shows[i]
		if now > show.untilTime then
			table.remove(shows, i)
		elseif now > show.nextAt and root then
			show.nextAt = now + 0.35 + math.random() * 0.7
			firework(root.Position)
		end
	end
	local camera = Workspace.CurrentCamera
	if State.rift or not camera then
		insidePortal = false
		return
	end
	local parts: { BasePart }, frames: { CFrame } = {}, {}

	-- The ring is in sight from every island, so it always turns. Unlit stones hang
	-- loose, a little out of place.
	local hub = Plan.center * CFrame.new(0, Plan.ringHeight, 0) * CFrame.Angles(0, now * 0.05, 0) * CFrame.Angles(0.24, 0, now * 0.03)
	for i, stone in ring do
		local home = ringHomes[i]
		if i > ringLit then
			home *= CFrame.new(math.sin(now * 0.7 + i) * 0.8, -2.4 - i % 3 * 1.6, math.cos(now * 0.5 + i * 2) * 1.6) * CFrame.Angles(math.sin(i) * 0.3, math.cos(i * 3) * 0.3, 0.12)
		end
		table.insert(parts, stone)
		table.insert(frames, hub * home)
	end

	if root and Plan.near(root.Position) then
		layNotes()
		for _, note in notes do
			local base = CFrame.new(note.at + Vector3.new(0, math.sin(now * 2 + note.spot) * 0.5, 0)) * CFrame.Angles(0, now * 1.6, 0)
			for i, p in note.parts do
				table.insert(parts, p)
				table.insert(frames, base * note.offsets[i])
			end
			if not note.taken and (root.Position - note.at).Magnitude < Plan.noteReach then
				take(note)
			end
		end
		for _, person in people do
			-- They turn to face you when you come over.
			local toward = root.Position - person.at
			person.actor.goalYaw = if flat(root.Position, person.at) < 16 then math.atan2(-toward.X, -toward.Z) else person.yaw
		end
		local near = flat(root.Position, (Plan.center * CFrame.new(Plan.portal)).Position) < 7 and math.abs(root.Position.Y - Plan.center.Y) < 12
		if near and not insidePortal then
			Town.openPanel("Rifts")
		end
		insidePortal = near
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function Town.start()
	settle()
	raiseRing()
	task.spawn(openMarket)
	State.watch({ "story" }, function(profile)
		lightRing(profile.story.page)
	end)
	Net.event("Show").OnClientEvent:Connect(function(kind: string, name: string, seconds: number)
		State.toast:fire(`{name} lit the sky for everybody!`, "good")
		table.insert(shows, { kind = kind, untilTime = os.clock() + seconds, nextAt = 0 })
	end)
end

return Town
