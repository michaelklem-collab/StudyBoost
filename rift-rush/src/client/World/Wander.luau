--!strict
-- What there is to do in the Wilds, as each player sees it: echoes, the day's wild
-- creatures and chests, race gates, and the offers for whatever you're standing next to.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Config = require(Shared.Config.Wilds)
local Creatures = require(Shared.Config.Creatures)
local Story = require(Shared.Config.Story)
local Vehicles = require(Shared.Config.Vehicles)
local Courses = require(Shared.Lib.Courses)
local Finds = require(Shared.Lib.Finds)
local Land = require(Shared.Lib.Land)
local Landmarks = require(Shared.Lib.Landmarks)
local Signal = require(Shared.Lib.Signal)
local State = require(script.Parent.Parent.State)
local Audio = require(script.Parent.Parent.Audio)
local Actors = require(script.Parent.Actors)
local Ambience = require(script.Parent.Ambience)
local Driving = require(script.Parent.Driving)
local Fx = require(script.Parent.Fx)
local Movement = require(script.Parent.Movement)
local Town = require(script.Parent.Town)

local Wander = {}

export type Run = { course: Courses.Course, passed: number, goAt: number, going: boolean }
Wander.race = nil :: Run?
Wander.raceChanged = Signal.new() :: Signal.Signal<any>
Wander.heard = Signal.new() :: Signal.Signal<string>

local MINT, SUN, PINK, SKY = Color3.fromRGB(64, 240, 206), Color3.fromRGB(255, 206, 92), Color3.fromRGB(255, 96, 150), Color3.fromRGB(82, 160, 255)

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- Echoes -------------------------------------------------------------------------------------

type Orb = { id: string, at: Vector3, parts: { BasePart }, asking: boolean }
local orbs: { [string]: Orb } = {}
local friend: Actors.Actor? = nil

function Wander.echoes(): number
	local profile, count = State.profile, 0
	for _, echo in Story.echoes do
		count += if profile and profile.wilds.echoes[echo.id] then 1 else 0
	end
	return count
end

local function listenFor()
	local profile = State.profile
	if not profile then
		return
	end
	local list = table.clone(Story.echoes)
	table.insert(list, Story.finale)
	for _, echo in list do
		local heard = profile.wilds.echoes[echo.id] == true
		local shown = not heard and (echo ~= Story.finale or Wander.echoes() == #Story.echoes)
		local orb = orbs[echo.id]
		if shown and not orb then
			local at = Landmarks.echoAt(echo.id)
			local color = if echo == Story.finale then Color3.fromRGB(196, 178, 255) else MINT
			local parts: { BasePart } = {}
			for i = 0, 2 do
				local p = Fx.part(Vector3.one * (1.5 - i * 0.4), CFrame.new(at), color, true, Enum.PartType.Ball)
				p.Transparency = 0.15 + i * 0.1
				table.insert(parts, p)
			end
			for _ = 1, 10 do
				table.insert(parts, Fx.part(Vector3.new(0.14, 0.14, 0.9), CFrame.new(at), color, true))
			end
			local glow = Instance.new("PointLight")
			glow.Color = color
			glow.Range = 26
			glow.Brightness = 2.4
			glow.Parent = parts[1]
			orbs[echo.id] = { id = echo.id, at = at, parts = parts, asking = false }
		elseif orb and not shown then
			for _, p in orb.parts do
				p:Destroy()
			end
			orbs[echo.id] = nil
		end
	end
	-- Once it has been asked, the quiet one stays.
	if profile.wilds.echoes[Story.finale.id] and not friend then
		friend = Actors.add("whoopsie", Landmarks.echoAt("ninth") - Vector3.new(0, 4.6, 0), { scale = 0.8, yaw = 1.2 })
	end
end

local function stepEchoes(here: Vector3, now: number, parts: { BasePart }, frames: { CFrame })
	for _, orb in orbs do
		local away = (orb.at - here).Magnitude
		if away < 420 then
			local at = orb.at + Vector3.new(0, math.sin(now * 1.3) * 0.5, 0)
			for i, p in orb.parts do
				table.insert(parts, p)
				if i <= 3 then
					local a = now * (1.1 + i * 0.4) + i * 2.1
					table.insert(frames, CFrame.new(at + Vector3.new(math.cos(a), math.sin(a * 1.3) * 0.6, math.sin(a)) * (i - 1) * 0.9))
				else
					-- A ring that breathes in eight beats and rests on the ninth.
					local beat = now * 1.6 % 9
					local wide = 2.6 + (if beat < 8 then math.abs(math.sin(beat * math.pi)) * 0.8 else 0)
					local a = (i - 4) / 10 * 2 * math.pi + now * 0.25
					table.insert(frames, CFrame.new(at) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -wide))
				end
			end
			if away < 10 and not orb.asking then
				orb.asking = true
				task.spawn(function()
					local ok = State.ask("TakeEcho", orb.id)
					if ok then
						Fx.burst(orb.at, orb.parts[1].Color, 34, 20)
						Audio.play("win", if orb.id == "ninth" then 0.6 else 0.85)
						Wander.heard:fire(orb.id)
					else
						task.wait(3)
						orb.asking = false
					end
				end)
			end
		end
	end
end

-- Wild friends and chests -----------------------------------------------------------------------

type Spot = { find: Finds.Find, actor: Actors.Actor?, chest: Folder?, asking: boolean, nextStep: number }
local spots: { Spot } = {}
local spotsDay = -1

local function chest(find: Finds.Find): Folder
	local folder = Instance.new("Folder")
	folder.Name = "Chest"
	local base = CFrame.new(find.at) * CFrame.Angles(0, find.yaw, 0)
	local function add(size: Vector3, at: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType?)
		local p = Fx.part(size, base * at, color, material == Enum.Material.Neon, shape)
		p.Material = material
		p.CastShadow = true
		p.Parent = folder
	end
	local wood, band = Color3.fromRGB(112, 72, 44), Color3.fromRGB(178, 138, 66)
	add(Vector3.new(4.4, 2.2, 3), CFrame.new(0, 1, 0), wood, Enum.Material.WoodPlanks)
	add(Vector3.new(4.4, 3, 3), CFrame.new(0, 2.1, 0), wood, Enum.Material.WoodPlanks, Enum.PartType.Cylinder)
	for _, x in { -1.7, 0, 1.7 } do
		add(Vector3.new(0.4, 2.3, 3.1), CFrame.new(x, 1, 0), band, Enum.Material.Metal)
		add(Vector3.new(0.4, 3.15, 3.15), CFrame.new(x, 2.1, 0), band, Enum.Material.Metal, Enum.PartType.Cylinder)
	end
	add(Vector3.new(0.9, 1, 0.3), CFrame.new(0, 1.9, -1.6), Color3.fromRGB(240, 200, 100), Enum.Material.Metal)
	add(Vector3.new(0.3, 26, 26), CFrame.new(0, -200, 0), SUN, Enum.Material.Neon, Enum.PartType.Cylinder)
	folder.Parent = Workspace
	return folder
end

local function forget(spot: Spot, gently: boolean)
	if spot.actor then
		if gently then
			Actors.vanish(spot.actor)
		else
			Actors.remove(spot.actor)
		end
		spot.actor = nil
	end
	if spot.chest then
		spot.chest:Destroy()
		spot.chest = nil
	end
end

local function lookForFinds(here: Vector3, wild: boolean)
	local profile = State.profile
	if not profile then
		return
	end
	local day = State.today().day
	if wild and spotsDay ~= day then
		for _, spot in spots do
			forget(spot, false)
		end
		spots = {}
		spotsDay = day
		for i, find in Finds.today(day) do
			spots[i] = { find = find, actor = nil, chest = nil, asking = false, nextStep = 0 }
		end
	end
	for i, spot in spots do
		local taken = profile.daily.day == day and table.find(profile.daily.finds, i) ~= nil
		local shown = wild and not taken and (spot.find.at - here).Magnitude < 330
		if not shown then
			forget(spot, taken)
		elseif spot.find.kind == "friend" and not spot.actor then
			spot.actor = Actors.add(spot.find.creature, spot.find.at, { yaw = spot.find.yaw, speed = 1.4, scale = 1.15 })
		elseif spot.find.kind == "chest" and not spot.chest then
			spot.chest = chest(spot.find)
		end
	end
end

local function take(spot: Spot)
	spot.asking = true
	task.spawn(function()
		local at = if spot.actor then spot.actor.pos else spot.find.at
		local ok = State.ask("TakeFind", spot.find.index)
		if ok then
			local profile = State.profile
			local count = if profile then #profile.daily.finds else 0
			if spot.find.kind == "friend" then
				local creature = Creatures.byId[spot.find.creature]
				Fx.say(at + Vector3.new(0, 5, 0), creature.says[math.random(1, #creature.says)], Color3.new(1, 1, 1), 30)
				Fx.burst(at + Vector3.new(0, 3, 0), Color3.fromRGB(255, 130, 170), 24, 16)
				Audio.play("boop", creature.pitch)
				State.toast:fire(`{creature.name} is your friend now! Today: {count} of {Finds.FRIENDS + Finds.CHESTS}`, "good")
			else
				Fx.say(at + Vector3.new(0, 5, 0), `+{Finds.CHEST_COINS} coins`, SUN, 34)
				Fx.burst(at + Vector3.new(0, 3, 0), SUN, 34, 20)
				Audio.play("gem")
			end
		else
			task.wait(1.5)
			spot.asking = false
		end
	end)
end

-- The nearest wild creature within reach says hello. Returns whether there was one.
function Wander.boop(at: Vector3): boolean
	for _, spot in spots do
		if spot.actor and not spot.asking and (spot.actor.pos - at).Magnitude < Finds.BOOP then
			spot.actor.pop = 1
			take(spot)
			return true
		end
	end
	return false
end

local function stepFinds(here: Vector3, now: number)
	for _, spot in spots do
		local actor = spot.actor
		if actor then
			-- They stroll about, but stop to look at you.
			if (actor.pos - here).Magnitude < 26 then
				local toward = here - actor.pos
				actor.moving = false
				actor.goal = actor.pos
				actor.goalYaw = math.atan2(-toward.X, -toward.Z)
			elseif now > spot.nextStep then
				spot.nextStep = now + 2.5 + math.random() * 4
				local a, d = math.random() * 2 * math.pi, math.random() * Finds.ROAM
				local x, z = spot.find.at.X + math.cos(a) * d, spot.find.at.Z + math.sin(a) * d
				actor.goal = Vector3.new(x, Land.height(x, z), z)
				local step = actor.goal - actor.pos
				actor.goalYaw = math.atan2(-step.X, -step.Z)
			else
				actor.moving = (actor.goal - actor.pos).Magnitude > 1
			end
		elseif spot.chest and not spot.asking and (spot.find.at - here).Magnitude < Finds.OPEN then
			take(spot)
		end
	end
end

-- Races ---------------------------------------------------------------------------------------------

type Hoop = { parts: { BasePart } }
local hoops: { Hoop } = {}
local PIECES = 20

local function placeHoops(parts: { BasePart }, frames: { CFrame }, now: number)
	local run = Wander.race
	if not run then
		for _, hoop in hoops do
			for _, p in hoop.parts do
				p:Destroy()
			end
		end
		hoops = {}
		return
	end
	local race = run.course.race
	for i = 1, 2 do
		local gate = Courses.next(run.course, run.passed + i - 1)
		local hoop = hoops[i]
		if not hoop then
			hoop = { parts = {} }
			hoops[i] = hoop
			for _ = 1, PIECES do
				table.insert(hoop.parts, Fx.part(Vector3.one, CFrame.new(0, -900, 0), SUN, true))
			end
		end
		local radius = run.course.reach * (if race.mode == "land" then 0.86 else 0.72)
		local last = run.passed + i == Courses.total(run.course)
		for k, p in hoop.parts do
			p.Color = if last then (if k % 2 == 0 then Color3.new(1, 1, 1) else Color3.fromRGB(40, 40, 44)) elseif i == 1 then SUN else MINT
			p.Transparency = if i == 1 then 0.05 else 0.55
			table.insert(parts, p)
			if gate then
				local a = k / PIECES * 2 * math.pi + (if i == 1 then now * 0.5 else 0)
				p.Size = Vector3.new(radius * 2 * math.pi / PIECES * 0.72, 1.1, 0.7)
				table.insert(frames, gate * CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, a) * CFrame.new(0, radius, 0))
			else
				table.insert(frames, CFrame.new(0, -900, 0))
			end
		end
	end
end

-- What can be done here ----------------------------------------------------------------------------

local GARAGE = Vector3.new(38, 0, 64)

function Wander.nearby(): Town.Action?
	local root = Movement.root()
	local profile = State.profile
	if not root or not profile or State.rift or Wander.race or not Ambience.inWilds() then
		return nil
	end
	local at = root.Position
	local dash = Driving.dash
	for _, course in Courses.list do
		local race = course.race
		if flat(at, course.gates[1].Position) < 46 and (race.mode ~= "air" or at.Y > course.gates[1].Position.Y - 60) then
			local fits = dash ~= nil and dash.info.mode == race.mode
			return {
				key = `race{race.id}{tostring(fits)}`,
				label = if fits then `Race: {race.name}` else `{race.name}: bring {if race.mode == "land" then "wheels" elseif race.mode == "water" then "a Skimmer" else "a Skyskiff"}`,
				color = if fits then PINK else SKY,
				run = function()
					if fits then
						State.ask("StartRace", race.id)
					else
						Town.openPanel("Garage")
					end
				end,
			}
		end
	end
	if dash then
		return nil
	end
	local folder = Workspace:FindFirstChild("Vehicles")
	if folder then
		for _, model in folder:GetChildren() do
			local chassis = if model:IsA("Model") then model.PrimaryPart else nil
			if chassis and (chassis.Position - at).Magnitude < 13 then
				local owner = model:GetAttribute("Owner") :: number
				local mine = owner == Players.LocalPlayer.UserId
				local seat = model:FindFirstChild(if mine then "Wheel" else "Guest")
				if seat and (seat:IsA("Seat") or seat:IsA("VehicleSeat")) and seat.Occupant == nil then
					return {
						key = `board{owner}`,
						label = if mine then "Hop in" else `Ride with {model:GetAttribute("OwnerName")}`,
						color = MINT,
						run = function()
							State.ask("Board", owner)
						end,
					}
				end
			end
		end
	end
	local village = Land.place("lowhum").Position
	if flat(at, village + GARAGE) < 20 then
		return {
			key = "garage",
			label = "Look round the garage",
			color = SUN,
			run = function()
				Town.openPanel("Garage")
			end,
		}
	end
	for _, place in Config.places do
		if flat(at, Landmarks.stoneAt(place.id).Position) < 11 and profile.wilds.stones[place.id] then
			return {
				key = `stone{place.id}`,
				label = "Open the map",
				color = SKY,
				run = function()
					Town.openPanel("Map")
				end,
			}
		end
	end
	return nil
end

local nextLook = 0

function Wander.step()
	local root = Movement.root()
	local now = os.clock()
	local here = if root then root.Position else Vector3.new(0, 1e5, 0)
	local wild = Wander.race ~= nil or Ambience.inWilds() or (State.rift == nil and here.Y < 100)
	if now > nextLook then
		nextLook = now + 0.4
		lookForFinds(here, wild)
		if wild then
			listenFor()
		end
	end
	if not wild then
		return
	end
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	stepEchoes(here, now, parts, frames)
	stepFinds(here, now)
	placeHoops(parts, frames, now)
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Wander.start()
	Net.event("Race").OnClientEvent:Connect(function(state: any)
		local course = Courses.byId[state.id]
		if state.phase == "count" then
			Wander.race = { course = course, passed = 0, goAt = state.goAt, going = false }
		elseif state.phase == "off" or state.phase == "done" then
			Wander.race = nil
			placeHoops({}, {}, 0)
			if state.phase == "done" then
				Audio.play(if state.extra.medal > 0 then "win" else "gem")
			end
		elseif Wander.race then
			Wander.race.passed = state.passed
			Wander.race.going = true
			Audio.play(if state.phase == "go" then "win" else "coin", if state.phase == "go" then 1.4 else 1 + state.passed % 8 * 0.06)
		end
		Wander.raceChanged:fire(state)
	end)
end

-- So the garage can say what each vehicle is for.
Wander.modes = { land = "Road and trail", water = "Land and sea", air = "Sky" } :: { [string]: string }
Wander.vehicles = Vehicles

return Wander
