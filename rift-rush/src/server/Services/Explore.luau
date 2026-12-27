--!strict
-- Things to do in the Wilds: waystones, echoes, the day's wild friends and chests, and
-- races. The server watches where people really are; clients only ever ask.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Config = require(Shared.Config.Wilds)
local Garage = require(Shared.Config.Vehicles)
local Story = require(Shared.Config.Story)
local Courses = require(Shared.Lib.Courses)
local Finds = require(Shared.Lib.Finds)
local Formulas = require(Shared.Lib.Formulas)
local Landmarks = require(Shared.Lib.Landmarks)
local Data = require(script.Parent.Data)
local Rewards = require(script.Parent.Rewards)
local Missions = require(script.Parent.Missions)
local Characters = require(script.Parent.Characters)
local Vehicles = require(script.Parent.Vehicles)
local Analytics = require(script.Parent.Analytics)

local Explore = {}

local STONE_REACH = 15
local ECHO_REACH = 14
local COUNTDOWN = 3
local PRIZES = { 200, 350, 600 } -- coins the first time you win each medal
local MEDALS = { "Bronze", "Silver", "Gold" }
local FINISH_COINS = 40

local function near(player: Player, at: Vector3, reach: number): boolean
	local root = Characters.root(player)
	return root ~= nil and player:GetAttribute("Rift") == nil and (root.Position - at).Magnitude < reach
end

-- Waystones ----------------------------------------------------------------------------------

local function touchStones(player: Player)
	local profile, root = Data.get(player), Characters.root(player)
	if not profile or not root or player:GetAttribute("Rift") ~= nil then
		return
	end
	for _, place in Config.places do
		if not profile.wilds.stones[place.id] and near(player, Landmarks.stoneAt(place.id).Position + Vector3.new(0, 3, 0), STONE_REACH) then
			profile.wilds.stones[place.id] = true
			Data.push(player, "wilds")
			Rewards.coins(player, 50, "Waystone")
			Rewards.xp(player, 25)
			Rewards.toast(player, `{place.name} found! You can travel here from the map now`, "good")
			Analytics.event(player, "WaystoneFound")
		end
	end
end

function Explore.travel(player: Player, id: string): string?
	local profile = Data.get(player)
	if not profile or not Config.byId[id] then
		return "Nowhere like that"
	elseif not profile.wilds.stones[id] then
		return "Find its waystone first"
	elseif player:GetAttribute("Rift") ~= nil then
		return "Escape the rift first"
	elseif player:GetAttribute("Trading") then
		return "Finish your trade first"
	end
	local stone = Landmarks.stoneAt(id)
	task.spawn(Characters.teleport, player, stone * CFrame.new(math.random(-3, 3), 4, -7))
	return nil
end

-- Echoes -------------------------------------------------------------------------------------

function Explore.echoes(player: Player): number
	local profile = Data.get(player)
	local count = 0
	if profile then
		for _, echo in Story.echoes do
			count += if profile.wilds.echoes[echo.id] then 1 else 0
		end
	end
	return count
end

function Explore.takeEcho(player: Player, id: string): (string?, any)
	local profile = Data.get(player)
	if not profile or not Story.echoById[id] then
		return "Nothing there", nil
	elseif profile.wilds.echoes[id] then
		return "You've heard this one", nil
	elseif id == Story.finale.id and Explore.echoes(player) < #Story.echoes then
		return "It's quiet here. Perhaps it's waiting for the others", nil
	elseif not near(player, Landmarks.echoAt(id), ECHO_REACH) then
		return "Too far away", nil
	end
	profile.wilds.echoes[id] = true
	Data.push(player, "wilds")
	Analytics.event(player, "EchoHeard", Explore.echoes(player))
	if id == Story.finale.id then
		Rewards.unlock(player, "paint", "hum")
		Rewards.unlock(player, "title", "Ninth Beat")
		Rewards.dust(player, 25, "Echo")
		Rewards.toast(player, "Paint: The Hum. Title: Ninth Beat. And a friend, always", "good")
	else
		Rewards.coins(player, 80, "Echo")
		Rewards.dust(player, 2, "Echo")
		Rewards.xp(player, 30)
		if Explore.echoes(player) == #Story.echoes then
			Rewards.toast(player, "That's every echo. Something has changed at the Quiet Stones", "good")
		end
	end
	return nil, Explore.echoes(player)
end

-- Wild friends and chests -----------------------------------------------------------------------

function Explore.takeFind(player: Player, index: number): (string?, any)
	local profile = Data.get(player)
	if not profile then
		return "Nothing there", nil
	end
	Missions.refresh(player, profile)
	local find = Finds.today(Formulas.day(os.time()))[index]
	if not find or table.find(profile.daily.finds, index) then
		return "Nothing there", nil
	end
	-- Wild creatures wander a little, so there's room for that and for lag.
	if not near(player, find.at + Vector3.new(0, 3, 0), if find.kind == "friend" then Finds.ROAM + Finds.BOOP + 8 else Finds.OPEN + 8) then
		return "Too far away", nil
	end
	table.insert(profile.daily.finds, index)
	Data.push(player, "daily")
	Missions.progress(player, "find", 1)
	if find.kind == "friend" then
		Rewards.befriend(player, find.creature, "none")
		Rewards.coins(player, Finds.FRIEND_COINS, "WildFriend")
		Rewards.xp(player, 12)
		Missions.progress(player, "catch", 1)
	else
		Rewards.coins(player, Finds.CHEST_COINS, "WildChest")
		Rewards.dust(player, 1, "WildChest")
		Rewards.xp(player, 8)
		Missions.progress(player, "chest", 1)
	end
	if #profile.daily.finds == Finds.FRIENDS + Finds.CHESTS then
		Rewards.dust(player, 30, "WildAll")
		Rewards.toast(player, "Everything in the Wilds, in one day! +30 dust", "good")
	end
	return nil, find.kind
end

-- Races -------------------------------------------------------------------------------------------

type Run = { course: Courses.Course, car: Vehicles.Car, passed: number, goAt: number, lastAt: number, from: Vector3, going: boolean }
local runs: { [Player]: Run } = {}

local function tell(player: Player, phase: string, run: Run, extra: any?)
	Net.event("Race"):FireClient(player, { phase = phase, id = run.course.race.id, passed = run.passed, goAt = run.goAt, extra = extra })
end

function Explore.racing(player: Player): boolean
	return runs[player] ~= nil
end

function Explore.quitRace(player: Player): string?
	local run = runs[player]
	if run then
		runs[player] = nil
		if not run.going and Vehicles.driving(player) == run.car then
			Vehicles.drop(run.car)
		end
		tell(player, "off", run)
	end
	return nil
end

function Explore.startRace(player: Player, id: string): string?
	local course = Courses.byId[id]
	local car = Vehicles.driving(player)
	if not course then
		return "No such race"
	elseif not car then
		return "Hop into a vehicle first"
	elseif car.info.mode ~= course.race.mode then
		return if course.race.mode == "air" then "You need a Skyskiff for this one" elseif course.race.mode == "water" then "You need a Tide Skimmer for this one" else "You need wheels for this one"
	end
	local grid = Courses.grid(course)
	if not near(player, grid.Position, 90) then
		return "Drive to the start first"
	end
	Explore.quitRace(player)
	local floor = if course.race.mode == "air" then grid.Position else Vehicles.floor(grid.Position + Vector3.new(0, 4, 0)) + Vector3.new(0, car.info.ride, 0)
	Vehicles.hold(car, grid.Rotation + floor)
	local goAt = Workspace:GetServerTimeNow() + COUNTDOWN
	local run: Run = { course = course, car = car, passed = 0, goAt = goAt, lastAt = goAt, from = floor, going = false }
	runs[player] = run
	tell(player, "count", run)
	task.delay(COUNTDOWN, function()
		if runs[player] == run then
			run.going = true
			if Vehicles.driving(player) == car then
				Vehicles.drop(car)
			end
			tell(player, "go", run)
		end
	end)
	return nil
end

local function finish(player: Player, run: Run, now: number)
	runs[player] = nil
	local profile = Data.get(player)
	if not profile then
		return
	end
	local race = run.course.race
	local seconds = math.round((now - run.goAt) * 100) / 100
	local medal = Courses.medal(race, seconds)
	local before = profile.wilds.medals[race.id] or 0
	local coins = FINISH_COINS
	for m = before + 1, medal do
		coins += PRIZES[m]
	end
	if medal > before then
		profile.wilds.medals[race.id] = medal
	end
	local best = profile.wilds.best[race.id]
	local record = best == nil or seconds < best
	if record then
		profile.wilds.best[race.id] = seconds
	end
	Data.push(player, "wilds")
	Rewards.coins(player, coins, "Race")
	Rewards.xp(player, 30)
	Missions.progress(player, "race", 1)
	Analytics.event(player, "RaceFinished", medal)
	tell(player, "done", run, { seconds = seconds, medal = medal, coins = coins, record = record })
	if medal > before and medal >= 2 then
		for _, other in Players:GetPlayers() do
			if other ~= player then
				Rewards.toast(other, `{player.DisplayName} took {MEDALS[medal]} in {race.name}: {string.format("%.1f", seconds)}s`, "info")
			end
		end
	end
end

local function stepRace(player: Player, run: Run)
	local now = Workspace:GetServerTimeNow()
	if Vehicles.driving(player) ~= run.car or now - run.goAt > 420 then
		Explore.quitRace(player)
		return
	elseif not run.going then
		return
	end
	local gate = Courses.next(run.course, run.passed)
	if not gate then
		return
	end
	local at = run.car.chassis.Position
	local offset = at - gate.Position
	local flat = offset * Vector3.new(1, 0, 1)
	if flat.Magnitude > run.course.reach or math.abs(offset.Y) > (if run.course.race.mode == "air" then run.course.reach else 40) then
		return
	end
	-- Nobody gets from one gate to the next faster than the vehicle can go.
	local straight = (gate.Position - run.from).Magnitude - run.course.reach * 2
	local fastest = math.max(run.car.info.top, run.car.info.water) * Garage.BOOST_TOP * 1.25
	if now - run.lastAt < straight / fastest then
		Rewards.toast(player, "That was a bit too quick. Try again from the start", "bad")
		Explore.quitRace(player)
		return
	end
	run.passed += 1
	run.lastAt = now
	run.from = at
	if Courses.next(run.course, run.passed) then
		tell(player, "gate", run)
	else
		finish(player, run, now)
	end
end

function Explore.start()
	Players.PlayerRemoving:Connect(function(player)
		runs[player] = nil
	end)
	local nextLook, nextRace = 0, 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now > nextRace then
			nextRace = now + 0.08
			for player, run in table.clone(runs) do
				stepRace(player, run)
			end
		end
		if now > nextLook then
			nextLook = now + 0.5
			for _, player in Players:GetPlayers() do
				touchStones(player)
			end
		end
	end)
end

return Explore
