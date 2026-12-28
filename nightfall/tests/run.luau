-- Run with:  lune run tests/run          (everything, four at a time)
--            lune run tests/run ending   (only tests whose name contains that)

local fs = require("@lune/fs")
local process = require("@lune/process")
local task = require("@lune/task")
local roblox = require("@lune/roblox")
local Mock = require("./mock")
local Bot = require("./bot")
local Play = require("./play")
local Layout = require("./layout")
local V3, CF = roblox.Vector3, roblox.CFrame

local ROOT = "."
local tests: { { name: string, fn: () -> () } } = {}
local function test(name: string, fn: () -> ())
	table.insert(tests, { name = name, fn = fn })
end

local function clean()
	if #Mock.errors > 0 then
		error(`the game raised errors:\n    {table.concat(Mock.errors, "\n    ")}`, 2)
	end
	if #Mock.warnings > 0 then
		error(`the game warned:\n    {table.concat(Mock.warnings, "\n    ")}`, 2)
	end
end

local function eq(got: any, want: any, what: string)
	if got ~= want then
		error(`{what}: expected {want}, got {got}`, 2)
	end
end

local function server(path: string): any
	return Mock.module(Mock.server, "ServerScriptService/Server/" .. path)
end
local function shared(path: string): any
	return Mock.module(Mock.server, "ReplicatedStorage/Shared/" .. path)
end
local function client(bot: any, path: string): any
	return Mock.module(bot.vm, "StarterPlayer/Client/" .. path)
end

local function waitFor(what: string, seconds: number, done: () -> any)
	local stop = Mock.now() + seconds
	while Mock.now() < stop do
		if done() then
			return
		end
		Mock.run(0.1)
	end
	if not done() then
		error(`never happened: {what}`, 2)
	end
end

-- A server and some people. With `screens` they have the whole interface too.
local function party(count: number, screens: boolean?, tweak: ((any) -> ())?): { any }
	Mock.boot(ROOT)
	Bot.install()
	local bots = {}
	for i = 1, count do
		table.insert(bots, Bot.new(Mock.join(i, ({ "Ada", "Ben", "Cy", "Dot", "Eve" })[i], screens == true)))
	end
	local Data = server("Services/Data")
	waitFor("everyone is loaded", 12, function()
		for _, bot in bots do
			if not Data.get(bot.player) or not bot:root() then
				return false
			end
		end
		return true
	end)
	for _, bot in bots do
		Play.listen(bot)
		local profile = Data.get(bot.player)
		profile.chapter = 6
		if tweak then
			tweak(profile)
		end
	end
	Mock.run(0.5)
	return bots
end

-- Puts panels down after a moment, as somebody would who has read them.
local function hands(bot: any)
	local State, Panels = client(bot, "State"), client(bot, "Ui/Panels")
	local open = 0
	bot.panels = {}
	Mock.game.RunService.Heartbeat:Connect(function(dt)
		if State.panel then
			bot.panels[State.panel] = true
			open += dt
			if open > 1.2 or State.panel == "dial" then
				open = 0
				Mock.as(bot.vm, Panels.close)
			end
		end
	end)
end

local function begin(bots: { any }, chapter: number, challenges: any?)
	if chapter == 7 then
		shared("Config/Chapters").shiftOpen = function()
			return true
		end
	end
	for i = 2, #bots do
		local crew = server("Services/Crews").of(bots[1].player)
		if not crew then
			bots[1]:ask("JoinCrew", 0)
			crew = server("Services/Crews").of(bots[1].player)
		end
		eq(bots[i]:ask("JoinCrew", crew.id), true, "joining the crew")
	end
	eq(bots[1]:ask("Start", chapter, challenges or {}), true, "starting")
	for _, bot in bots do
		assert(Play.started(bot, chapter), "the chapter didn't start")
	end
end

-- Nothing random in the way of a test that is about something else.
local function calm(bot: any)
	local run = bot:run()
	run.director.on = false
	for _, monster in table.clone(run.monsters) do
		run:banish(monster)
	end
end

local function put(bot: any, room: string, x: number, z: number, turn: number?)
	bot:move(bot:level():at(room, x, z, turn or 0) * CF.new(0, 3, 0))
end

-- The levels ---------------------------------------------------------------------------------------

-- Everything usable can be walked up to, every room can be stood in, and a phone can draw it.
local function reachable(level: any, from: any, chapter: number)
	local space = Bot.space(level.model, true)
	local function door(box: any): boolean
		local leaf = box.item.Parent
		-- Doors open sooner or later, and so do the stones in The Source.
		return (leaf ~= nil and leaf.Name == "Leaf") or (level.stones ~= nil and table.find(level.stones, box.item) ~= nil)
	end
	local b = { x0 = math.huge, x1 = -math.huge, z0 = math.huge, z1 = -math.huge, y = level.origin.Y }
	for _, room in level.order do
		b.x0, b.x1 = math.min(b.x0, level.origin.X + room.x), math.max(b.x1, level.origin.X + room.x + room.w)
		b.z0, b.z1 = math.min(b.z0, level.origin.Z + room.z), math.max(b.z1, level.origin.Z + room.z + room.d)
	end
	local missing = {}
	for id, use in level.uses do
		local at = use.anchor.Position
		-- Past the fork you are put down by the ladder, not walked there.
		local room = level:roomAt(at)
		if not (chapter == 3 and room and room.id == "shaft") then
			local reach = use.prompt.MaxActivationDistance
			if not space:path(from, V3.new(at.X, level.origin.Y + 3, at.Z), reach - 1, door, b) then
				table.insert(missing, `{id} in {room and room.id}`)
			end
		end
	end
	for _, room in level.order do
		if not room.pit and not (chapter == 3 and room.id == "shaft") and not space:path(from, room.center + V3.new(0, 3, 0), math.min(room.w, room.d) / 2, door, b) then
			table.insert(missing, `the room {room.id}`)
		end
	end
	eq(table.concat(missing, "; "), "", "out of reach")
	-- And it isn't too much for a phone.
	local parts, lights = 0, 0
	for _, item in level.model:GetDescendants() do
		parts += if item:IsA("BasePart") then 1 else 0
		lights += if item:IsA("Light") then 1 else 0
	end
	assert(parts < 4500, `{parts} parts`)
	assert(lights < 50, `{lights} lights`)
end

for chapter = 1, 7 do
	test(`level {chapter} has nothing out of reach`, function()
		local bots = party(1)
		begin(bots, chapter)
		local level = bots[1]:level()
		reachable(level, level.start.Position, chapter)
		clean()
	end)
end

test("level lobby has nothing out of reach, and no way out", function()
	local bots = party(1)
	local level = server("World/Lobby").level
	for i = 1, 4 do
		local seat = server("World/Lobby").seat({ UserId = i })
		reachable(level, seat.Position, 0)
	end
	-- Walk out in every direction, from everywhere outside. You can't get past the edge.
	local space = Bot.space(level.model, true)
	local b = { x0 = -110, x1 = 170, z0 = -90, z1 = 90, y = level.origin.Y }
	for _, to in { V3.new(-80, 3, 0), V3.new(0, 3, -75), V3.new(0, 3, 60), V3.new(60, 3, 30), V3.new(60, 3, -52), V3.new(110, 3, 0), V3.new(60, 3, 60) } do
		eq(space:path(bots[1]:root().Position, to, 3, nil, b) == nil, true, `kept in, on the way to {to}`)
	end
	clean()
end)

for chapter = 1, 5 do
	test(`story chapter {chapter} from start to finish`, function()
		local bots = party(1, true)
		hands(bots[1])
		begin(bots, chapter)
		bots[1]:torch(true)
		Play[chapter](bots[1])
		assert(Play.over(bots[1], chapter), "it didn't finish")
		-- And the next one opens by itself.
		waitFor("the next chapter", 40, function()
			local run = bots[1]:run()
			return run and run.chapter == chapter + 1 and run.level
		end)
		local profile = server("Services/Data").get(bots[1].player)
		eq(profile.resume, chapter + 1, "where Continue goes")
		assert(profile.best[tostring(chapter)], "a time was kept")
		Mock.run(12)
		eq(client(bots[1], "State").held, false, "back in control")
		eq(client(bots[1], "Feel").taken(), nil, "the camera is yours")
		clean()
	end)
end

test("story night shift, held until six", function()
	local bots = party(1, true)
	hands(bots[1])
	begin(bots, 7)
	Play[7](bots[1])
	waitFor("home", 40, function()
		return bots[1]:run() == nil
	end)
	eq(server("Services/Data").get(bots[1].player).achievements.shift, true, "Six A.M.")
	Mock.run(4)
	eq(client(bots[1], "State").free(), true, "back in the lobby, on your feet")
	clean()
end)

test("story night shift, lost", function()
	local bots = party(1, true)
	begin(bots, 7)
	-- Do nothing at all, and too much goes wrong.
	waitFor("home", 420, function()
		return bots[1]:run() == nil
	end)
	eq(server("Services/Data").get(bots[1].player).achievements.shift, nil, "no reward for it")
	clean()
end)

test("night shift opens on the right days", function()
	party(1)
	local open = shared("Config/Chapters").shiftOpen
	local function at(y: number, m: number, d: number): boolean
		return open(os.time({ year = y, month = m, day = d, hour = 12 }))
	end
	eq(at(2026, 6, 10), false, "a Wednesday in June")
	eq(at(2026, 6, 12), true, "a Friday")
	eq(at(2026, 6, 14), true, "a Sunday")
	eq(at(2026, 10, 14), true, "a Wednesday in October")
	eq(at(2026, 11, 9), true, "9 November")
	eq(at(2026, 11, 11), false, "11 November")
end)

-- Endings ----------------------------------------------------------------------------------------------

for _, id in { "escape", "truth", "wrong", "secret", "stay" } do
	test(`ending {id}`, function()
		local Lore
		local bots = party(1, true, function(profile)
			Lore = shared("Config/Lore")
			for _, each in if id == "truth" then Lore.cores elseif id == "secret" then Lore.marks else {} do
				profile.evidence[each] = true
			end
		end)
		local bot = bots[1]
		hands(bot)
		begin(bots, 6)
		Play[6](bot)
		Play.use(bot, "choose:" .. id, 200)
		if id == "secret" then
			eq(bot:answer("speak", "HALE"), false, "the wrong name")
			eq(bot:answer("speak", "morgan"), true, "the right one")
		end
		waitFor("the ending", 30, function()
			return bot.ending
		end)
		eq(bot.ending, id, "which ending")
		local Scenes = client(bot, "Scenes")
		waitFor("it plays", 5, function()
			return Scenes.playing
		end)
		waitFor("it finishes", 120, function()
			return not Scenes.playing
		end)
		waitFor("the lobby", 5, function()
			return client(bot, "State").free()
		end)
		eq(server("Services/Data").get(bot.player).endings[id], true, "it's remembered")
		eq(server("Services/Data").get(bot.player).achievements.endings1, true, "and rewarded")
		eq(client(bot, "Feel").taken(), nil, "nothing left holding the camera")
		clean()
	end)
end

test("ending truth and secret need what you found", function()
	local bots = party(1)
	local bot = bots[1]
	begin(bots, 6)
	Play[6](bot)
	Play.use(bot, "choose:truth", 200)
	Mock.run(2)
	eq(bot:run().result, nil, "truth without tapes")
	Play.use(bot, "choose:secret", 200)
	eq(bot:answer("speak", "MORGAN"), false, "the name without the letters")
	Mock.run(2)
	eq(bot:run().result, nil, "still deciding")
	clean()
end)

test("ending by vote, with a crew", function()
	local bots = party(3)
	begin(bots, 6)
	calm(bots[1])
	Play[6](bots[1])
	calm(bots[1])
	Play.use(bots[1], "choose:escape", 200)
	Mock.run(0.5)
	eq(bots[2].opened.kind, "vote", "the others are asked")
	eq(bots[1]:run().result, nil, "one isn't enough")
	bots[2]:answer("vote", false)
	bots[3]:answer("vote", false)
	Mock.run(1)
	eq(bots[1]:run().result, nil, "two said no")
	Play.use(bots[1], "choose:wrong", 200)
	Mock.run(0.3)
	bots[2]:answer("vote", true)
	waitFor("two of three is enough", 5, function()
		return bots[3].ending
	end)
	eq(bots[3].ending, "wrong", "everyone gets it")
	clean()
end)

test("ending vote survives somebody leaving", function()
	local bots = party(2)
	begin(bots, 6)
	calm(bots[1])
	Play[6](bots[1])
	calm(bots[1])
	Play.use(bots[1], "choose:stay", 200)
	Mock.run(0.3)
	Mock.leave(bots[2].player)
	waitFor("the one who's left decides", 5, function()
		return bots[1].ending
	end)
	eq(bots[1].ending, "stay", "ending")
	clean()
end)

-- What's down there ------------------------------------------------------------------------------------------

test("crawler hears running and takes you", function()
	local bots = party(1, true)
	local bot = bots[1]
	begin(bots, 2)
	Mock.run(9)
	calm(bot)
	put(bot, "spine", 4, 20)
	local crawler = bot:run():monster("crawler", { first = 0 })
	bot.speed = 15
	local back = false
	local held = false
	Mock.game.RunService.Heartbeat:Connect(function()
		held = held or (bot.taken ~= nil and client(bot, "State").held)
	end)
	waitFor("it gets you", 140, function()
		local z = if back then 12 else 60
		if bot:go(bot:level():at("spine", 4, z).Position, 2, 6) then
			back = not back
		end
		return bot.taken
	end)
	eq(bot.taken[1], "crawler", "by what")
	Mock.run(1)
	eq(held, true, "the scene has you")
	waitFor("you wake", 8, function()
		return not client(bot, "State").held
	end)
	local member = bot:run().members[bot.player]
	eq(member.out, false, "back in it")
	assert(member.safeUntil > Mock.clock(), "with some grace")
	assert(crawler ~= nil)
	clean()
end)

test("crawler doesn't find somebody who keeps still in a locker", function()
	local bots = party(1, true)
	local bot = bots[1]
	begin(bots, 2)
	Mock.run(9)
	calm(bot)
	local id = next(bot:level().hides)
	local place = bot:level().hides[id]
	bot:move(place.out)
	eq(bot:press(id), true, "get in")
	Mock.run(1)
	assert(client(bot, "State").hidden, "the client knows")
	eq(client(bot, "Feel").taken(), "hide", "looking through the slats")
	bot:run():monster("crawler", { first = 0 })
	Mock.run(60)
	eq(bot.taken, nil, "never taken")
	Mock.as(bot.vm, function()
		Mock.game.ReplicatedStorage.Net.Unhide:FireServer()
	end)
	Mock.run(0.5)
	eq(client(bot, "State").hidden, nil, "out again")
	eq(bot:root().Anchored, false, "and free to walk")
	clean()
end)

test("silent man only moves when nobody looks", function()
	local bots = party(1, true)
	local bot = bots[1]
	begin(bots, 3)
	Mock.run(9)
	calm(bot)
	put(bot, "dormitory", 28, 12, -90)
	local run = bot:run()
	local him = run:monster("silent", { first = 1e9 })
	Mock.as(Mock.server, function()
		him:arrive(run.level:at("dormitory", 6, 12, 90))
	end)
	him.stay = 60
	him.grace = 0
	local to = him.at.Position
	local root = bot:root()
	root.CFrame = CF.lookAt(root.Position, V3.new(to.X, root.Position.Y, to.Z))
	Mock.run(6)
	eq((him.at.Position - to).Magnitude < 0.01, true, "watched, he stays put")
	eq(bot.player:GetAttribute("Hush"), true, "and everything is quiet")
	root.CFrame = CF.lookAt(root.Position, root.Position * 2 - V3.new(to.X, root.Position.Y, to.Z))
	Mock.run(0.6)
	assert((him.at.Position - to).Magnitude > 2, "turn your back and he comes")
	waitFor("and takes you", 10, function()
		return bot.taken
	end)
	eq(bot.taken[1], "silent", "by what")
	Mock.run(0.5)
	eq(bot.player:GetAttribute("Hush"), nil, "the sound comes back")
	Mock.run(6)
	clean()
end)

test("watcher stands, and is gone when you get near", function()
	local bots = party(1, true)
	local bot = bots[1]
	begin(bots, 1)
	Mock.run(9)
	calm(bot)
	put(bot, "hall", 4, 4, 90)
	local run = bot:run()
	local him = run:monster("watcher", { first = 1e9 })
	Mock.as(Mock.server, function()
		him:appear(run.level:at("hall", 44, 4, -90), nil)
	end)
	Mock.run(1)
	local bodies = 0
	for _, item in Mock.game.Workspace:GetChildren() do
		bodies += if item.Name == "Figure" then 1 else 0
	end
	eq(bodies, 1, "the client drew him")
	put(bot, "hall", 34, 4, 90)
	Mock.run(1.5)
	eq(him.at, nil, "gone")
	bodies = 0
	for _, item in Mock.game.Workspace:GetChildren() do
		bodies += if item.Name == "Figure" then 1 else 0
	end
	eq(bodies, 0, "and nothing left behind")
	eq(bot.taken, nil, "he never touches you")
	clean()
end)

test("friend wears somebody else's face, for one of you", function()
	local bots = party(2, true)
	begin(bots, 5)
	Mock.run(9)
	calm(bots[1])
	local run = bots[1]:run()
	local level = run.level
	local spot = level.spots.friend[1]
	local it = run:monster("friend", { first = 1e9 })
	Mock.as(Mock.server, function()
		it:appear(spot.at, run.members[bots[1].player])
	end)
	Mock.run(0.5)
	eq(it.part:GetAttribute("Face"), 2, "Ben's face")
	eq(it.part:GetAttribute("For"), 1, "only Ada sees it")
	local drawn = 0
	for _, item in Mock.game.Workspace:GetChildren() do
		drawn += if item.Name == "Figure" then 1 else 0
	end
	eq(drawn, 1, "one body, on one screen")
	-- Walk up to it.
	local near = spot.at.Position + V3.new(0, 3, 0) + spot.at.LookVector * 6
	bots[1]:move(CF.lookAt(near, V3.new(spot.at.Position.X, near.Y, spot.at.Position.Z)))
	Mock.run(4)
	eq(it.state, "away", "it has gone")
	eq(bots[1].taken, nil, "nobody was hurt")
	clean()
end)

test("mimic takes whoever comes too close in the dark", function()
	local bots = party(1, true)
	local bot = bots[1]
	begin(bots, 4)
	Mock.run(9)
	calm(bot)
	local run = bot:run()
	local it = run:monster("mimic", { first = 1e9 })
	local at = run.level:at("archive", 8, 16, 0)
	Mock.as(Mock.server, function()
		it:settle({ at = at })
	end)
	it.stay = 1e9
	Mock.run(0.5)
	local stand = at.Position + V3.new(4, 3, 0)
	bot:move(CF.lookAt(stand, at.Position + V3.new(0, 3, 0)))
	waitFor("it takes you", 12, function()
		return bot.taken
	end)
	eq(bot.taken[1], "mimic", "by what")
	Mock.run(6)
	clean()
end)

test("director's events all work", function()
	local bots = party(2, true)
	begin(bots, 4)
	Mock.run(9)
	local run = bots[1]:run()
	calm(bots[1])
	local Director = server("Run/Director")
	put(bots[1], "hub", 4, 20)
	Mock.run(1)
	local done = {}
	for _, event in Director.events do
		for _ = 1, 6 do
			local fired = false
			Mock.as(Mock.server, function()
				fired = run.director:fire(event, run.members[bots[1].player])
			end)
			Mock.run(4)
			if fired then
				done[event.id] = true
				break
			end
		end
	end
	local n = 0
	for _ in done do
		n += 1
	end
	assert(n >= 16, `only {n} of {#Director.events} could happen here`)
	Mock.run(12)
	clean()
end)

-- Playing together -------------------------------------------------------------------------------------------------

test("crew: joining late, leaving, coming back", function()
	local bots = party(3, true)
	begin({ bots[1], bots[2] }, 3)
	local Crews = server("Services/Crews")
	local crew = Crews.of(bots[1].player)
	eq(bots[3]:ask("JoinCrew", crew.id), true, "dropping in")
	assert(Play.started(bots[3], 3), "they arrive")
	Mock.run(1.5)
	eq(bots[1]:run():size(), 3, "three of them")
	assert((bots[3]:root().Position - bots[1]:level().origin).Magnitude < 400, "in the same place")
	-- The one who started it goes.
	Mock.leave(bots[1].player)
	Mock.run(1)
	eq(crew.leader, bots[2].player, "somebody else leads")
	assert(bots[2]:run() and not bots[2]:run().over, "and it goes on")
	-- And comes back.
	local again = Bot.new(Mock.join(1, "Ada", true))
	waitFor("loaded", 15, function()
		return server("Services/Data").get(again.player) and again:root()
	end)
	eq(again:ask("JoinCrew", crew.id), true, "back in")
	assert(Play.started(again, 3), "down there again")
	eq(bots[2]:ask("LeaveRun"), true, "one goes home")
	Mock.run(3)
	eq(client(bots[2], "State").free(), true, "to the lobby")
	eq(again:run():size(), 2, "two left")
	clean()
end)

test("crew: four can play, five can't", function()
	local bots = party(5)
	begin({ bots[1], bots[2], bots[3], bots[4] }, 1)
	local crew = server("Services/Crews").of(bots[1].player)
	eq(bots[5]:ask("JoinCrew", crew.id), false, "full")
	eq(bots[5]:ask("Start", 1, {}), true, "so they start their own")
	assert(Play.started(bots[5], 1))
	assert((bots[5]:level().origin - bots[1]:level().origin).Magnitude > 1000, "somewhere else")
	clean()
end)

test("crew: everyone leaving clears the place away", function()
	local bots = party(2)
	begin(bots, 2)
	local folder = bots[1]:run().folder
	Mock.leave(bots[1].player)
	Mock.leave(bots[2].player)
	Mock.run(2)
	eq(Mock.data(folder).destroyed, true, "nothing left running")
	clean()
end)

-- Challenges ------------------------------------------------------------------------------------------------------------

test("challenge nightmare starts the chapter again after three", function()
	local bots = party(1, true)
	begin(bots, 2, { nightmare = true })
	local run = bots[1]:run()
	local first = run.level
	for _ = 1, 3 do
		local member = run.members[bots[1].player]
		member.safeUntil = 0
		Mock.as(Mock.server, function()
			run:take(member, "crawler")
		end)
		Mock.run(5)
	end
	waitFor("again", 20, function()
		return run.level and run.level ~= first and run.chapter == 2 and run.takes == 0
	end)
	Mock.run(10)
	eq(client(bots[1], "State").held, false, "in control")
	clean()
end)

test("challenge no torch means no torch", function()
	local bots = party(1, true)
	begin(bots, 1, { blackout = true })
	Mock.run(9)
	Mock.as(bots[1].vm, function()
		client(bots[1], "Feel").torch(true)
	end)
	Mock.run(0.5)
	eq(bots[1].player:GetAttribute("Torch"), false, "server side")
	eq(client(bots[1], "State").torch, false, "on screen")
	-- And asking the server directly doesn't get round it.
	bots[1]:torch(true)
	eq(bots[1].player:GetAttribute("Torch"), false, "still")
	clean()
end)

-- Screamers and prop guns ---------------------------------------------------------------------------------------------

local function press(bot: any, name: string)
	for _, item in bot.player.PlayerGui:GetDescendants() do
		if item.ClassName == "TextButton" and item.Name == name then
			item.Activated:fire()
			Mock.run(0.5)
			return
		end
	end
	error(`no button called {name}`, 2)
end

-- Everything a screamer or a gun could wrongly touch.
local function state(run: any): string
	local list = {}
	for _, monster in run.monsters do
		table.insert(list, `{monster.kind} {monster.state}`)
	end
	return table.concat(list, ", ")
end

test("buying: given once, saved before Roblox is told, never sold twice", function()
	local bot = party(1)[1]
	local Pranks, Store = shared("Config/Pranks"), server("Services/Store")
	local profile = server("Services/Data").get(bot.player)
	eq(bot:ask("Buy", "stare"), false, "nothing to sell until it's on Roblox")
	eq(profile.owned.scream_stare, nil, "and not given away either")
	for _, bad in { "nonsense", 5, {}, "scream_stare" } :: { any } do
		eq(bot:ask("Buy", bad), false, `buying {tostring(bad)}`)
	end
	-- Found by name, wherever they are in the list.
	Mock.products = {}
	for i, item in Pranks.listing do
		table.insert(Mock.products, { ProductId = 100 + i, Name = string.upper(item.name) })
	end
	table.insert(Mock.products, 1, { ProductId = 9, Name = "Something else" })
	Mock.as(Mock.server, Store.link)
	Mock.run(3)
	for product, id in Pranks.products do
		assert(id > 100, `{product} wasn't found`)
		eq(Mock.game.ReplicatedStorage:GetAttribute(`Product_{product}`), id, "told to clients")
		assert(#Pranks.gives(product) > 0, `{product} gives nothing`)
	end
	eq(bot:ask("Buy", "stare"), true, "now it can be bought")
	eq(#Mock.prompts, 1, "Roblox asks them")
	eq(Mock.prompts[1].id, Pranks.products.stare, "about the right thing")
	eq(profile.owned.scream_stare, nil, "but asking isn't paying")
	local function receipt(product: number, purchase: string, who: number?): string
		local answer = ""
		Mock.as(Mock.server, function()
			answer = tostring(Store.receipt({ PlayerId = who or 1, ProductId = product, PurchaseId = purchase }))
		end)
		Mock.run(12)
		return answer
	end
	Mock.storeFailures = 9
	assert(string.find(receipt(Pranks.products.stare, "a"), "NotProcessedYet"), "said yes without a save")
	Mock.storeFailures = 0
	table.clear(Mock.warnings)
	assert(string.find(receipt(Pranks.products.stare, "a"), "PurchaseGranted"), "paid and given")
	assert(string.find(receipt(Pranks.products.stare, "a"), "PurchaseGranted"), "a repeat still gets its answer")
	eq(#profile.receipts, 1, "but counts once")
	eq(profile.owned.scream_stare, true, "theirs")
	eq(bot:ask("Buy", "stare"), false, "not sold to them twice")
	assert(string.find(receipt(9, "b"), "NotProcessedYet"), "a product nobody knows")
	assert(string.find(receipt(Pranks.products.vent, "c", 77), "NotProcessedYet"), "somebody who has left")
	table.clear(Mock.warnings)
	receipt(Pranks.products.gunpack, "d")
	for _, item in Pranks.items do
		eq(profile.owned[item.id] == true, item.kind == "gun" or item.id == "scream_stare", item.id)
	end
	assert(Pranks.guns[profile.gun], "and one is ready to take out")
	clean()
end)

-- The lobby ----------------------------------------------------------------------------------------------

-- Stand somebody in one of its rooms.
local function stand(bot: any, room: string, x: number, z: number, turn: number?)
	bot:move(server("World/Lobby").level:at(room, x, z, turn or 0) * CF.new(0, 3, 0))
	Mock.run(0.6)
end
local function use(bot: any, id: string)
	server("World/Lobby").level.uses[id].prompt.Triggered:fire(bot.player)
	Mock.run(0.3)
end

test("lobby: a bus makes a crew, takes it, and comes back", function()
	local bots = party(4, true)
	local Halt, Crews, Lobby = server("Services/Halt"), server("Services/Crews"), server("World/Lobby").level
	for _, bot in bots do
		server("Services/Data").get(bot.player).chapter = 3
		Mock.as(Mock.server, function()
			server("Services/Data").pushAll(bot.player)
		end)
		client(bot, "State").set("menu", false)
		eq(Lobby:roomAt(bot:root().Position).id, "hall", "you start in the Halt")
	end
	stand(bots[1], "bay2", 4, 4.5)
	local crew = Crews.of(bots[1].player)
	assert(crew and crew.leader == bots[1].player, "the first on a bus leads")
	eq(Halt.bays[2].crew, crew.id, "and it's their bus")
	stand(bots[2], "bay2", 5, 4)
	stand(bots[3], "bay2", 5, 5)
	eq(#crew.members, 3, "getting on joins")
	Mock.run(1)
	assert(string.find(Lobby.live.board.Text, "3 / 4"), "the board counts them")
	assert(string.find(Lobby.live.bays[2].Text, "3 / 4"), "so does the one over the door")

	-- Walking off again leaves.
	stand(bots[3], "hall", 30, 20)
	eq(#crew.members, 2, "getting off leaves")
	eq(Crews.of(bots[3].player), nil, "with no crew")

	-- Shut the door on people.
	stand(bots[2], "bay2", 2, 7)
	use(bots[2], "lock:2")
	eq(crew.private, nil, "only the leader can")
	stand(bots[1], "bay2", 2, 7)
	use(bots[1], "lock:2")
	eq(crew.private, true, "private")
	stand(bots[3], "bay2", 5, 5)
	eq(#crew.members, 2, "nobody else gets on")
	eq(Lobby:roomAt(bots[3]:root().Position).id, "hall", "and they're put off")
	eq(bots[3]:ask("JoinCrew", crew.id), false, "nor from the desk")
	use(bots[1], "lock:2")
	stand(bots[3], "bay2", 5, 5)
	eq(#crew.members, 3, "open again")

	-- Only the leader works the machine, and only from there.
	local opened: any = {}
	for _, bot in bots do
		opened[bot] = function()
			return client(bot, "State").panel
		end
	end
	use(bots[2], "go:2")
	eq(opened[bots[2]](), nil, "not for the others")
	use(bots[4], "go:2")
	eq(opened[bots[4]](), nil, "not from across the hall")
	use(bots[1], "go:2")
	eq(opened[bots[1]](), "desk", "the leader chooses")
	press(bots[1], "Chapter3")
	press(bots[1], "Go")
	Mock.run(0.6)
	eq(opened[bots[1]](), nil, "and it closes")
	eq(Halt.bays[2].leaving, true, "off it goes")
	eq(Lobby.doors.bay2.open, false, "doors shut")
	eq(bots[1]:ask("Start", 1, {}), false, "no changing your mind")
	stand(bots[4], "bay2", 5, 5)
	eq(Crews.of(bots[4].player), nil, "too late to get on")
	Mock.run(Halt.LEAVE + 1)
	assert(Play.started(bots[1], 3), "they're there")
	for i = 1, 3 do
		eq(bots[i]:run(), crew.run, "all three")
	end
	eq(bots[4]:run(), nil, "and not the fourth")
	Mock.run(4)
	eq(Lobby.doors.bay2.open, true, "the next one's in")
	eq(Halt.bays[2].crew, nil, "empty")
	assert(string.find(Lobby.live.board.Text, "3 IN 1 CREW"), "the board knows they're down there")

	-- And home again.
	Mock.run(8)
	for i = 1, 3 do
		eq(bots[i]:ask("LeaveRun"), true, "leaving")
	end
	Mock.run(3)
	for i = 1, 3 do
		eq(Lobby:roomAt(bots[i]:root().Position).id, "hall", "back in the Halt")
		eq(client(bots[i], "State").free(), true, "and free to walk")
	end
	clean()
end)

test("lobby: buses when people come and go", function()
	local bots = party(4)
	local Halt, Crews, Lobby = server("Services/Halt"), server("Services/Crews"), server("World/Lobby").level
	-- The leader gets off: whoever's left leads.
	stand(bots[1], "bay1", 4, 4.5)
	stand(bots[2], "bay1", 5, 4)
	local crew = Crews.of(bots[1].player)
	stand(bots[1], "hall", 30, 20)
	eq(crew.leader, bots[2].player, "somebody else has the seat")
	stand(bots[2], "hall", 30, 22)
	Mock.run(1)
	eq(Halt.bays[1].crew, nil, "the bus is empty")
	eq(next(Crews.all()), nil, "and the crew's gone")

	-- Leaving from the menu while you're sat on it.
	stand(bots[3], "bay1", 4, 4.5)
	stand(bots[4], "bay1", 5, 4)
	local sat = Crews.of(bots[3].player)
	eq(bots[4]:ask("LeaveCrew"), true, "left")
	Mock.run(0.6)
	eq(Lobby:roomAt(bots[4]:root().Position).id, "hall", "put off")
	eq(Halt.bays[1].crew, sat.id, "the other stays")
	stand(bots[3], "hall", 30, 20)

	-- A crew made at the desk stays one when somebody only looks at a bus.
	eq(bots[1]:ask("JoinCrew", 0), true, "made")
	local desk = Crews.of(bots[1].player)
	eq(bots[2]:ask("JoinCrew", desk.id), true, "joined")
	stand(bots[1], "bay3", 4, 4.5)
	eq(Halt.bays[3].crew, desk.id, "it's that crew's bus")
	stand(bots[1], "hall", 30, 20)
	eq(Crews.of(bots[1].player), desk, "still in it")

	-- Two buses, one crew: the second is somebody new's.
	stand(bots[1], "bay3", 4, 4.5)
	stand(bots[2], "bay4", 4, 4.5)
	assert(Crews.of(bots[2].player) ~= desk, "a different bus is a different crew")

	-- Somebody leaves the game as it's leaving.
	stand(bots[3], "bay4", 5, 4)
	local other = Crews.of(bots[2].player)
	eq(bots[2]:ask("Start", 1, {}), true, "going")
	Mock.run(1)
	Mock.leave(bots[2].player)
	Mock.run(Halt.LEAVE + 1)
	assert(Play.started(bots[3], 1), "it goes anyway")
	eq(other.leader, bots[3].player, "with the other one driving, so to speak")

	-- Everybody leaves the game as it's leaving.
	eq(bots[1]:ask("Start", 1, {}), true, "going")
	Mock.run(1)
	Mock.leave(bots[1].player)
	Mock.run(Halt.LEAVE + 4)
	eq(Lobby.doors.bay3.open, true, "open again")
	eq(Halt.bays[3].leaving, false, "not leaving")
	eq(Halt.bays[3].crew, nil, "nobody's")
	-- A chapter they haven't reached doesn't shut the doors.
	server("Services/Data").get(bots[4].player).chapter = 1
	stand(bots[4], "bay3", 4, 4.5)
	eq(bots[4]:ask("Start", 5, {}), false, "not that far yet")
	eq(Lobby.doors.bay3.open, true, "stays open")
	clean()
end)

test("lobby: every desk opens, and nothing's out of reach", function()
	local bots = party(1, true)
	local bot = bots[1]
	local Lobby, State = server("World/Lobby").level, client(bot, "State")
	State.set("menu", false)
	for id, page in { crew = "CREW", shop = "SCREAMERS AND PROP GUNS", evidence = "EVIDENCE", records = "RECORDS" } :: { [string]: string } do
		local at = Lobby.uses[id].anchor.Position
		bot:move(CF.new(at.X, 3, at.Z))
		Mock.run(0.5)
		use(bot, id)
		eq(State.panel, "desk", id)
		local shown = false
		for _, item in bot.player.PlayerGui.Panels:GetDescendants() do
			shown = shown or (item:IsA("TextLabel") and item.Text == page)
		end
		assert(shown, `{id} shows {page}`)
		press(bot, "Close")
		eq(State.free(), true, "and you can walk away")
	end
	-- Not from the other end of the building.
	stand(bot, "bay1", 4, 4)
	use(bot, "shop")
	eq(State.panel, nil, "too far")
	-- The phone, when it rings and when it doesn't.
	stand(bot, "hall", 32, 36)
	use(bot, "phone")
	assert(string.find(bot.said[#bot.said], "No tone"), "nobody there")
	Mock.as(Mock.server, function()
		Mock.server.env.task.spawn(server("Services/Halt").ring)
	end)
	Mock.run(1)
	use(bot, "phone")
	assert(string.find(bot.said[#bot.said], "TELEPHONE"), "somebody there")
	-- The booth: three pictures, one fright, and your camera back.
	stand(bot, "hall", 23.6, 33)
	use(bot, "booth")
	local held = false
	for _ = 1, 200 do
		Mock.run(0.05)
		held = held or State.held
	end
	eq(held, true, "something was in the picture")
	eq(State.free(), true, "and it's over")
	-- Your own evidence and endings on the walls.
	local profile = server("Services/Data").get(bot.player)
	local Lore, Goals = shared("Config/Lore"), shared("Config/Goals")
	profile.evidence[Lore.list[1].id] = true
	profile.endings[Goals.endings[1].id] = true
	Mock.as(Mock.server, function()
		server("Services/Data").pushAll(bot.player)
	end)
	Mock.run(0.5)
	local pinned, framed = 0, 0
	for _, card in Mock.game:GetService("CollectionService"):GetTagged("Pin") do
		pinned += if card.Transparency == 0 then 1 else 0
	end
	for _, sheet in Mock.game:GetService("CollectionService"):GetTagged("Frame") do
		framed += if sheet:FindFirstChildWhichIsA("TextLabel", true).Text == Goals.endings[1].name then 1 else 0
	end
	eq(pinned, 1, "one card up")
	eq(framed, 1, "one ending framed")
	clean()
end)

test("screamers: your crew only, only if they'll have it, and not when it's unfair", function()
	local bots = party(3, true)
	local a, b, c = bots[1], bots[2], bots[3]
	local Tricks, Data = server("Services/Tricks"), server("Services/Data")
	local got = {}
	for i, bot in bots do
		got[i] = 0
		local Scares = client(bot, "World/Scares")
		local real = Scares.play
		Scares.play = function(kind, data)
			if kind == "prank" then
				got[i] += 1
			end
			return real(kind, data)
		end
	end
	begin({ a, b }, 1)
	Mock.run(9)
	calm(a)
	local run = a:run()
	local clock = 0
	local function scream(who: any, id: any): (boolean, string)
		local ok, why
		Mock.as(Mock.server, function()
			ok, why = Tricks.scream(a.player, who, id)
		end)
		return ok, why
	end
	local function rest()
		clock += 1
		Mock.run(61)
	end
	eq(scream(2, "scream_stare"), false, "one they haven't bought")
	for _, bad in { "nonsense", 4, {}, "gun_pistol", "watcher" } :: { any } do
		eq(scream(2, bad), false, `a screamer called {tostring(bad)}`)
	end
	eq(scream(1, "scream_whisper"), false, "on yourself")
	eq(scream(3, "scream_whisper"), false, "on somebody not in your crew")
	eq(scream("2", "scream_whisper"), false, "on nobody")
	Data.get(a.player).owned.scream_stare = true
	b:ask("SetSetting", "pranks", false)
	eq(scream(2, "scream_stare"), false, "on somebody who said no")
	b:ask("SetSetting", "pranks", true)
	local them = run.members[b.player]
	them.hidden = "locker"
	eq(scream(2, "scream_stare"), false, "on somebody hiding")
	them.hidden = nil
	them.out = true
	eq(scream(2, "scream_stare"), false, "on somebody who was caught")
	them.out = false
	table.insert(run.monsters, { kind = "crawler", at = b:root().CFrame * CF.new(0, 0, 20), state = "chase", step = function() end, destroy = function() end })
	eq(scream(2, "scream_stare"), false, "on somebody being chased")
	table.remove(run.monsters)
	-- Now for real, all the way to their screen.
	local before, room, stats = b:root().Position, them.room, table.clone(Data.get(b.player).stats)
	local Feel = client(b, "Feel")
	local sawFace = false
	eq(a:ask("Scream", 2, "scream_stare"), true, "and got")
	Mock.run(8, function()
		sawFace = sawFace or Feel.taken() == "scare"
	end)
	eq(got[2], 1, "it reached them")
	eq(got[1], 0, "and not whoever sent it")
	eq(got[3], 0, "nor anyone else")
	eq(sawFace, true, "with a face")
	eq(Feel.taken(), nil, "and then they can go on")
	assert((b:root().Position - before).Magnitude < 1, "they weren't moved")
	eq(them.out, false, "or hurt")
	eq(them.room, room, "or anything")
	eq(Data.get(b.player).stats.caught, stats.caught, "or counted as caught")
	eq(scream(2, "scream_whisper"), false, "not again straight away")
	Mock.run(30)
	eq(scream(2, "scream_whisper"), false, "nor to the same person in the same minute")
	Mock.run(35)
	eq(scream(2, "scream_whisper"), true, "later is fine")
	clean()
end)

test("screamers work at the fire too, from the buttons", function()
	local bots = party(2, true)
	bots[1]:ask("JoinCrew", 0)
	local crew = server("Services/Crews").of(bots[1].player)
	eq(bots[2]:ask("JoinCrew", crew.id), true, "in a crew")
	Mock.run(1)
	local a = bots[1]
	Mock.as(a.vm, client(a, "Ui/Shop").panel)
	Mock.run(0.5)
	press(a, "Friend1")
	press(a, "scream_whisper")
	Mock.run(4)
	eq(client(a, "State").panel, nil, "the panel puts itself away")
	clean()
end)

test("prop guns: loud, visible, and harmless", function()
	local bots = party(3, true)
	local a, b, c = bots[1], bots[2], bots[3]
	local Pranks, Data = shared("Config/Pranks"), server("Services/Data")
	eq(a:ask("Draw", "gun_pistol"), false, "one they don't own")
	eq(a:ask("Draw", "scream_whisper"), false, "one that isn't a gun")
	eq(a:ask("Draw", {}), false, "one that isn't anything")
	eq(a.player:GetAttribute("Gun"), nil, "empty handed")
	for id in Pranks.guns do
		Data.get(a.player).owned[id] = true
	end
	begin({ a, b }, 2)
	Mock.run(9)
	local run = a:run()
	run.director.on = false
	put(a, run.level.spawn and run.level.spawn.room or a:run().members[a.player].room.id, 6, 6, 0)
	b:move(a:root().CFrame * CF.new(0, 0, -10) * CF.Angles(0, math.pi, 0))
	Mock.run(1)
	local shots = { 0, 0, 0 }
	for i, bot in bots do
		local Guns = client(bot, "World/Guns")
		local played = client(bot, "Audio")
		local real = played.play
		played.play = function(name, ...)
			if name == "gun_pistol" or name == "gun_shotgun" or name == "gun_pop" or string.find(name, "^scream_") then
				shots[i] += 1
			end
			return real(name, ...)
		end
		assert(Guns, "guns")
	end
	local heard = 0
	local noise = run.noise
	run.noise = function(...)
		heard += 1
		return noise(...)
	end
	local before = state(run)
	local out, here = run.members[b.player].out, b:root().Position
	local n = 0
	for id, gun in Pranks.guns do
		eq(a:ask("Draw", id), true, `taking out {id}`)
		Mock.run(gun.wait) -- swapping guns doesn't get you a quicker one
		local seen = 0
		for _, item in Mock.game.Workspace:GetChildren() do
			seen += if item.Name == "Prop" then 1 else 0
		end
		eq(seen, #bots, "one gun on each screen, however often it changes")
		local was = shots[2]
		Mock.as(a.vm, function()
			for _ = 1, 20 do
				Mock.game.ReplicatedStorage.Net.Fire:FireServer() -- as fast as a cheat could
			end
		end)
		Mock.run(gun.wait + 0.3)
		n += 1
		eq(shots[2], was + 1, `{id} heard once`)
		eq(shots[1], n, "by both")
	end
	eq(shots[3], 0, "and not up at the fire")
	eq(heard, 0, "nothing down there is told")
	eq(state(run), before, "and nothing changed its mind")
	eq(run.members[b.player].out, out, "nobody is hurt")
	assert((b:root().Position - here).Magnitude < 1, "or pushed")
	-- Somebody who has turned pranks off hears nothing.
	b:ask("SetSetting", "pranks", false)
	client(b, "State").settings.pranks = false
	local was = shots[2]
	Mock.run(4)
	Mock.as(a.vm, client(a, "World/Guns").fire)
	Mock.run(1)
	eq(shots[2], was, "silence")
	eq(a:ask("Draw"), true, "put away")
	Mock.run(0.3)
	eq(a.player:GetAttribute("Gun"), nil, "gone")
	for _, item in Mock.game.Workspace:GetChildren() do
		assert(item.Name ~= "Prop", "and nothing left floating")
	end
	clean()
end)

test("the shop's buttons do what they say", function()
	local bot = party(1, true)[1]
	local State, Menu = client(bot, "State"), client(bot, "Ui/Menu")
	press(bot, "Shop")
	press(bot, "Try_scream_stare")
	local Feel, face = client(bot, "Feel"), false
	Mock.run(8, function()
		face = face or Feel.taken() == "scare"
	end)
	eq(face, true, "you can try one on yourself first")
	eq(State.held, false, "and carry on")
	press(bot, "Buy_stare")
	eq(#Mock.prompts, 0, "nothing is charged for before it's for sale")
	Mock.as(Mock.server, function()
		server("Services/Data").get(bot.player).owned.gun_pistol = true
		server("Services/Data").push(bot.player, "owned")
	end)
	Mock.run(1)
	press(bot, "Use_gun_pistol")
	eq(bot.player:GetAttribute("Gun"), "gun_pistol", "in hand")
	assert(Menu, "menu")
	clean()
end)

-- Saves and cheats ------------------------------------------------------------------------------------------------------------

test("save keeps everything between visits", function()
	local bots = party(1)
	local profile = server("Services/Data").get(bots[1].player)
	begin(bots, 1)
	Play.collect(bots[1], { "gatelog" })
	bots[1]:ask("SetSetting", "music", 0.35)
	eq(profile.evidence.gatelog, true, "found")
	Mock.leave(bots[1].player)
	Mock.run(3)
	Mock.close()
	Mock.run(3)
	Mock.boot(ROOT, false)
	Bot.install()
	local vm = Mock.join(1, "Ada", false)
	local Data = server("Services/Data")
	waitFor("loaded", 40, function()
		return Data.get(vm.player)
	end)
	local after = Data.get(vm.player)
	eq(after.evidence.gatelog, true, "evidence")
	eq(after.settings.music, 0.35, "settings")
	eq(after.chapter, 6, "chapter")
	clean()
end)

test("cheating with nonsense gets you nothing", function()
	local bots = party(2, false, function(profile)
		profile.chapter = 2
	end)
	local bot = bots[1]
	for _, bad in { 3, 9, -1, 1.5, 0 / 0, math.huge, "2", {}, true } :: { any } do
		eq(bot:ask("Start", bad, {}), false, `starting chapter {tostring(bad)}`)
	end
	eq(bot:ask("Equip", "red"), false, "a beam they don't own")
	eq(bot:ask("Equip", {}), false, "a beam that isn't one")
	eq(bot:ask("SetSetting", "chapter", 6), false, "a setting that isn't one")
	eq(bot:ask("SetSetting", "music", 0 / 0), false, "not a number")
	bot:ask("SetSetting", "music", 99)
	eq(server("Services/Data").get(bot.player).settings.music, 1, "kept in range")
	eq(bot:ask("JoinCrew", "x"), false, "a crew that isn't one")
	eq(bot:ask("JoinCrew", 999), false, "a crew that isn't there")
	Mock.run(4)
	begin({ bot }, 2)
	local run = bot:run()
	for _, bad in { "", "nope", 7, {} } :: { any } do
		eq(bot:answer(bad, "x"), false, "answering a question nobody asked")
	end
	eq(bot:answer("eeg", { 1, 2, 3, 4 }), false, "the wrong kind of answer")
	eq(bot:answer("eeg", "SLOW"), false, "the wrong shape")
	-- Pressing something from across the building.
	run:use("key", bot.player)
	eq(run:has("Crane's key"), false, "too far away")
	eq(run.used.key, nil, "not used")
	-- Somebody who isn't in this run.
	run:use("eeg", bots[2].player)
	eq(run.used.eeg, nil, "not theirs to use")
	Mock.run(1)
	clean()
end)

test("cheating by moving too fast puts you back", function()
	local bots = party(1)
	local bot = bots[1]
	begin(bots, 1)
	calm(bot)
	Mock.run(3)
	local start = bot:root().Position
	-- Sixty studs a second, for a second.
	Mock.run(1.2, function(dt)
		bot:root().CFrame += V3.new(0, 0, -60 * dt)
	end)
	Mock.run(0.5)
	assert((bot:root().Position - start).Magnitude < 45, "they got away with it")
	clean()
end)

test("cheating by asking too often is slowed down", function()
	local bots = party(1)
	local yes, no = 0, 0
	for _ = 1, 80 do
		Mock.as(bots[1].vm, function()
			if Mock.game.ReplicatedStorage.Net.SetSetting:InvokeServer("music", 0.5) then
				yes += 1
			else
				no += 1
			end
		end)
	end
	Mock.run(1)
	assert(no > 5, `{yes} yes, {no} no`)
	clean()
end)

-- The lore ----------------------------------------------------------------------------------------------------------------------

test("evidence: every piece is somewhere, and can be read", function()
	local bots = party(1, true)
	local Lore = shared("Config/Lore")
	local found = {}
	for chapter = 1, 6 do
		begin(bots, chapter)
		for id in bots[1]:level().evidenceAt or {} do
			eq(Lore.byId[id].chapter, chapter, `{id} is where it says it is`)
			found[id] = true
		end
		for id in bots[1]:level().uses do
			if string.sub(id, 1, 3) == "ev:" then
				found[string.sub(id, 4)] = true
			end
		end
		bots[1]:ask("LeaveRun")
		Mock.run(3)
	end
	local lost = {}
	for _, item in Lore.list do
		if not found[item.id] then
			table.insert(lost, item.id)
		end
	end
	eq(table.concat(lost, " "), "", "nowhere to be found")
	local letters = {}
	for _, id in Lore.marks do
		table.insert(letters, Lore.byId[id].letter)
	end
	eq(table.concat(letters), Lore.name, "what the letters spell")
	eq(#Lore.cores, 6, "six tapes")
	local Panels = client(bots[1], "Ui/Panels")
	for _, item in Lore.list do
		Mock.as(bots[1].vm, function()
			Panels.read(item.id, true)
		end)
		Mock.run(0.1)
		eq(client(bots[1], "State").panel, "read", item.id)
	end
	Mock.as(bots[1].vm, Panels.close)
	clean()
end)

-- What you see and hear -------------------------------------------------------------------------------------------------------------

for intensity = 0, 2 do
	test(`scares at intensity {intensity} all play and all end`, function()
		local bots = party(1, true)
		local bot = bots[1]
		begin(bots, 1)
		Mock.run(9)
		calm(bot)
		local State, Scares, Feel = client(bot, "State"), client(bot, "World/Scares"), client(bot, "Feel")
		State.settings.intensity = intensity
		State.settings.flashes = intensity == 2
		put(bot, "hall", 10, 4, 90)
		Mock.run(0.5)
		local at = bot:root().CFrame
		local saw = false
		local list = {
			{ "gathering", { center = at.Position, w = 30, d = 20 } },
			{ "shake", { power = 1, at = at.Position } },
			{ "near", { at = at.Position } },
			{ "torch", { seconds = 1 } },
			{ "behind", { kind = "watcher" } },
			{ "behind", { kind = "staff", wait = true } },
			{ "peek", { at = at * CF.new(0, -3, -24), width = 4.4 } },
			{ "ceiling" },
			{ "slats", { kind = "silent" } },
			{ "extra", { seconds = 2 } },
			{ "cross", { kind = "friend", at = at * CF.new(0, -3, -20), face = 1, still = 1 } },
			{ "timer", { seconds = 2, words = "TEST" } },
			{ "blink", { seconds = 0.4 } },
			{ "clock", { minute = 7 } },
			{ "hour", { hour = 3 } },
			{ "shift", { wrong = 2, limit = 5, fixed = 1 } },
			{ "era", { era = "97" } },
			{ "era", { era = "now" } },
			{ "bed", { bed = "chase" } },
		} :: { any }
		for _, kind in { "watcher", "crawler", "mimic", "silent", "friend" } do
			table.insert(list, { "face", { kind = kind, face = 1 } })
			table.insert(list, { "glimpse", { kind = kind } })
			table.insert(list, { "cross", { kind = kind, at = at * CF.new(0, -3, -24) } })
		end
		for _, item in shared("Config/Pranks").items do
			if item.kind == "scream" then
				assert(Scares.tricks[item.id], `{item.id} does nothing`)
				table.insert(list, { "prank", { id = item.id, by = "Ben" } })
			end
		end
		for _, item in list do
			Mock.as(bot.vm, function()
				Scares.play(item[1], item[2])
			end)
			Mock.run(if item[1] == "prank" or item[1] == "behind" or item[1] == "peek" then 12 else 2.6, function()
				saw = saw or Feel.taken() == "scare"
			end)
		end
		for _, kind in { "crawler", "mimic", "silent", "lights" } do
			Mock.as(bot.vm, function()
				Mock.game.ReplicatedStorage.Net.Taken.OnClientEvent:fire(kind)
			end)
			Mock.run(3.4, function()
				saw = saw or Feel.taken() == "scare"
			end)
			Mock.as(bot.vm, function()
				Mock.game.ReplicatedStorage.Net.Taken.OnClientEvent:fire(nil)
			end)
			Mock.run(2)
		end
		eq(saw, intensity > 0, "a face in yours")
		eq(State.held, false, "in control")
		eq(Feel.taken(), nil, "the camera is yours")
		for _, item in Mock.game.Workspace:GetChildren() do
			assert(item.Name ~= "Figure", "a body was left lying around")
		end
		clean()
	end)
end

test("flashing lights can be turned off", function()
	local bots = party(1, true)
	local level = client(bots[1], "World/Lights").level
	for _, mode in { "on", "flicker", "dying" } do
		local fast, slow = 0, 0
		local wasFast, wasSlow = level(mode, 0, 7, true), level(mode, 0, 7, false)
		for t = 0, 60, 1 / 30 do
			local a, b = level(mode, t, 7, true), level(mode, t, 7, false)
			fast = math.max(fast, math.abs(a - wasFast))
			slow = math.max(slow, math.abs(b - wasSlow))
			wasFast, wasSlow = a, b
		end
		assert(slow < 0.04, `{mode} still jumps by {slow}`)
		assert(mode == "on" or fast > 0.5, `{mode} never flickers`)
	end
end)

test("sounds asked for by name all exist", function()
	party(1)
	local Sounds = shared("Config/Sounds")
	local missing = {}
	local function search(folder: string)
		for _, name in fs.readDir(folder) do
			local path = `{folder}/{name}`
			if fs.isDir(path) then
				search(path)
			else
				local text = fs.readFile(path)
				for _, pattern in { 'Audio%.play%("([%w_]+)"', 'Audio%.loop%("([%w_]+)"', ':sound%("([%w_]+)"', 'sound = "([%w_]+)"' } do
					for id in string.gmatch(text, pattern) do
						if not Sounds.effects[id] then
							table.insert(missing, `{id} ({name})`)
						end
					end
				end
				for id in string.gmatch(text, '[:%.]bed%(?%s*=?%s*"([%w_]+)"') do
					if not Sounds.beds[id] then
						table.insert(missing, `bed {id} ({name})`)
					end
				end
			end
		end
	end
	search("src")
	eq(table.concat(missing, ", "), "", "no such sound")
end)

-- Screens ------------------------------------------------------------------------------------------------------------------------------

local SCREENS = { { 812, 340, "phone" }, { 667, 340, "small phone" }, { 1024, 730, "tablet" }, { 1280, 684, "laptop" }, { 1920, 1044, "television" } }

-- Everything readable, inside its parent, and big enough to press.
local function inspect(gui: any, w: number, h: number, touch: boolean, where: string, problems: { string })
	local top = Layout.screen(gui, w, h)
	local function visit(one: any, left: number, up: number, right: number, down: number, scrolls: boolean)
		local node = one.node
		if node:IsA("GuiObject") and not node.Visible then
			return
		end
		local label = `{where}: {node.Name} "{if node:IsA("TextLabel") or node:IsA("TextButton") then string.sub(node.Text, 1, 28) else ""}"`
		local isText = (node:IsA("TextLabel") or node:IsA("TextButton")) and node.Text ~= ""
		if isText or (node:IsA("TextButton") and not node.Modal) then
			if one.x < left - 3 or one.x + one.w > right + 3 or (not scrolls and (one.y < up - 3 or one.y + one.h > down + 3)) then
				table.insert(
					problems,
					`{label} sticks out ({math.round(one.x)},{math.round(one.y)} {math.round(one.w)}x{math.round(one.h)} in {math.round(left)},{math.round(up)}-{math.round(right)},{math.round(down)})`
				)
			end
		end
		if isText then
			local size = node.TextSize * one.scale
			if size < 8.5 then
				table.insert(problems, `{label} is too small to read ({size})`)
			end
			if node.TextWrapped then
				local need = Layout.textLines(node.Text, size, one.w) * size * node.LineHeight
				if need > one.h + size * 0.5 then
					table.insert(problems, `{label} needs {math.round(need)} high, has {math.round(one.h)}`)
				end
			elseif tostring(node.TextTruncate):find("None") and Layout.textWidth(node.Text, size) > one.w + 6 then
				table.insert(problems, `{label} needs {math.round(Layout.textWidth(node.Text, size))} wide, has {math.round(one.w)}`)
			end
		end
		if touch and node:IsA("TextButton") and not node.Modal and (one.h < 26 or one.w < 26) then
			table.insert(problems, `{label} is too small for a thumb ({math.round(one.w)}x{math.round(one.h)})`)
		end
		local inside = node.ClassName == "ScrollingFrame"
		for _, child in one.children do
			if inside then
				visit(child, one.x, one.y, one.x + one.w, one.y + one.h, true)
			else
				visit(child, left, up, right, down, scrolls)
			end
		end
	end
	for _, child in top.children do
		visit(child, 0, 0, w, h, false)
	end
end

for _, screen in SCREENS do
	test(`screens fit on a {screen[3]}`, function()
		local touch = screen[1] < 1100
		Mock.preferred = if touch then "Touch" else "KeyboardAndMouse"
		local bots = party(1, true, function(profile)
			local Goals = shared("Config/Goals")
			for _, item in Goals.cosmetics do
				profile.owned[item.id] = true
			end
			for i, item in shared("Config/Lore").list do
				if i % 3 ~= 0 then
					profile.evidence[item.id] = true
				end
			end
			for i = 1, 5 do
				profile.best[tostring(i)] = 312.4 + i * 70
			end
			profile.resume = 2
		end)
		local bot = bots[1]
		Mock.as(Mock.server, function()
			server("Services/Data").pushAll(bot.player)
		end)
		local Kit = client(bot, "Ui/Kit")
		local real = Kit.scaleNow
		Mock.view(screen[1], screen[2])
		Mock.run(3)
		assert(math.abs(real() - math.clamp(math.min(screen[1] / 1180, screen[2] / 660), 0.72, 1.8)) < 0.01, "scaled")
		local Menu, Panels, Hud, State = client(bot, "Ui/Menu"), client(bot, "Ui/Panels"), client(bot, "Ui/Hud"), client(bot, "State")
		local problems = {}
		local function gui(name: string): any
			for _, item in bot.player.PlayerGui:GetChildren() do
				if item.Name == name then
					return item
				end
			end
			error(`no screen called {name}`)
		end
		State.crews = {
			{
				id = 1,
				leader = "SomebodyWithALongName",
				names = { "SomebodyWithALongName", "AnotherOneLikeThat", "Cy", "Dot" },
				chapter = 3,
				running = true,
				full = true,
				mine = false,
				lead = false,
				known = false,
			},
			{ id = 2, leader = "Ada", names = { "Ada" }, chapter = 1, running = false, full = false, mine = true, lead = true, known = true },
			{ id = 3, leader = "Ben", names = { "Ben" }, chapter = 1, running = true, full = false, mine = false, lead = false, known = true },
		}
		for _, name in { "home", "chapters", "crew", "evidence", "records", "shop", "settings" } do
			Mock.as(bot.vm, function()
				Menu.go(name)
			end)
			Mock.run(0.3)
			inspect(gui("Menu"), screen[1], screen[2], touch, `menu {name}`, problems)
		end
		-- The same pages at the desks in the lobby.
		State.set("menu", false)
		for _, name in { "chapters", "crew", "evidence", "records", "shop" } do
			Mock.as(bot.vm, function()
				Menu.visit(name)
			end)
			Mock.run(0.3)
			inspect(gui("Panels"), screen[1], screen[2], touch, `desk {name}`, problems)
		end
		Mock.as(bot.vm, Panels.close)
		State.set("menu", true)
		Mock.as(bot.vm, function()
			Menu.go("records")
		end)
		Mock.run(0.3)
		for _, tab in { "Achievements", "Keepsakes", "Best times" } do
			for _, item in bot.player.PlayerGui:GetDescendants() do
				if item.ClassName == "TextButton" and item.Text == tab then
					item.Activated:fire()
					break
				end
			end
			Mock.run(0.6)
			inspect(gui("Menu"), screen[1], screen[2], touch, `records {tab}`, problems)
			for _, item in bot.player.PlayerGui:GetDescendants() do
				if item.ClassName == "TextButton" and item.Text == "Records" then
					item.Activated:fire()
					item.Activated:fire()
					break
				end
			end
		end
		begin(bots, 1)
		Mock.run(9)
		calm(bot)
		local feeds = bot:level().feeds
		local kinds = Panels.kinds
		local cases: { any } = {
			{ "keypad", { id = "x", digits = 4, title = "DR. MARROW" } },
			{ "pattern", { id = "x", rows = { "SLEEPER 4", "SLEEPER 6", "SLEEPER 9" }, choices = { "SLOW", "SPIKES", "FLAT" } } },
			{ "dial", { id = "x", low = 88, high = 108, title = "RECEIVER 1" } },
			{ "cameras", { feeds = feeds, open = { "way1", "way2", "way3" } } },
			{ "vote", { id = "vote", choice = "truth", by = "SomebodyWithALongName", seconds = 20 } },
			{ "speak", { id = "speak", known = 4 } },
		}
		for _, case in cases do
			Mock.as(bot.vm, function()
				kinds[case[1]](case[2])
			end)
			Mock.run(0.3)
			inspect(gui("Panels"), screen[1], screen[2], touch, case[1], problems)
		end
		bot.player:SetAttribute("Gun", "gun_pistol") -- so FIRE is on screen too
		State.crews = { { id = 1, mine = true, ids = { 1, 2, 3, 4 }, names = {}, leader = "Ada" } }
		for i, long in { "SomebodyWithALongName", "AnotherOneLikeThat", "Dot" } do
			Mock.join(i + 1, long, false)
		end
		Mock.run(1)
		State.crews = { { id = 1, mine = true, ids = { 1, 2, 3, 4 }, names = {}, leader = "Ada" } }
		Mock.as(bot.vm, client(bot, "Ui/Shop").panel)
		Mock.run(0.3)
		assert(bot.player.PlayerGui:FindFirstChild("Friend3", true), "all three friends can be picked")
		inspect(gui("Panels"), screen[1], screen[2], touch, "pranks", problems)
		for _, name in { "journal", "pause" } do
			Mock.as(bot.vm, Panels[name])
			Mock.run(0.2)
			inspect(gui("Panels"), screen[1], screen[2], touch, name, problems)
		end
		for _, id in { "gatelog", "core1", "markM", "drawing", "hale1" } do
			Mock.as(bot.vm, function()
				Panels.read(id, true)
			end)
			Mock.run(0.2)
			inspect(gui("Panels"), screen[1], screen[2], touch, `reading {id}`, problems)
		end
		Mock.as(bot.vm, Panels.close)
		-- The most there could ever be on screen at once.
		Mock.as(bot.vm, function()
			Hud.say("BROADCAST", "Bearing one: down. Bearing two: down. Bearing three: down.", 9)
			Hud.say("IT", "You say it as if you'd read it somewhere. You don't remember them. Find where they wrote it down.", 9)
			Hud.toast("ACHIEVEMENT", "Took the Dark One  /  Sodium", nil, "found")
			Hud.timer({ seconds = 30, words = "VALVE CLOSING" })
			Hud.clock("03:14", true)
			Hud.shift({ wrong = 3, limit = 5, fixed = 4 })
			Hud.extra(9)
			State.setting("subtitles", 2)
		end)
		Mock.run(1)
		inspect(gui("Hud"), screen[1], screen[2], touch, "in play", problems)
		local lines = {}
		for i, text in problems do
			if i <= 14 then
				table.insert(lines, text)
			end
		end
		Mock.preferred = "KeyboardAndMouse"
		eq(#problems, 0, `{#problems} problems:\n    {table.concat(lines, "\n    ")}\n`)
		clean()
	end)
end

test("thumb buttons work on a phone", function()
	Mock.preferred = "Touch"
	local bot = party(1, true)[1]
	Mock.view(812, 375)
	assert(bot:ask("Start", 1, {}) == true, "started")
	assert(Play.started(bot, 1), "down there")
	Mock.run(9)
	local State, Feel = client(bot, "State"), client(bot, "Feel")
	local thumbs = bot.player.PlayerGui:FindFirstChild("Thumbs", true)
	assert(thumbs and thumbs.Visible, "the thumb buttons are there")
	local function press(name: string)
		thumbs[name].Activated:fire()
		Mock.run(0.4)
	end
	local torch = State.torch
	press("Torch")
	eq(State.torch, not torch, "torch")
	press("Run")
	eq(Feel.wantRun, true, "run")
	press("Run")
	eq(Feel.wantRun, false, "walk")
	press("Crouch")
	eq(Feel.crouched, true, "crouch")
	press("Crouch")
	press("Journal")
	assert(State.panel ~= nil, "the journal opens")
	eq(thumbs.Visible, false, "and the buttons get out of its way")
end)

test("menu buttons do what they say", function()
	local bots = party(1, true, function(profile)
		profile.resume = 2
	end)
	local bot = bots[1]
	Mock.as(Mock.server, function()
		server("Services/Data").pushAll(bot.player)
	end)
	Mock.run(1)
	local State = client(bot, "State")
	local function press(name: string)
		for _, item in bot.player.PlayerGui:GetDescendants() do
			if item.ClassName == "TextButton" and item.Name == name then
				item.Activated:fire()
				Mock.run(0.5)
				return
			end
		end
		error(`no button called {name}`, 2)
	end
	press("Settings")
	local before = State.settings.shake
	for _, item in bot.player.PlayerGui:GetDescendants() do
		if item.Name == "shake" then
			item.More.Activated:fire()
			break
		end
	end
	Mock.run(0.5)
	eq(State.settings.shake, not before, "a setting")
	eq(server("Services/Data").get(bot.player).settings.shake, not before, "and it's kept")
	press("Crew")
	press("Mine")
	assert(server("Services/Crews").of(bot.player), "a crew was started")
	press("Mine")
	eq(server("Services/Crews").of(bot.player), nil, "and left")
	press("Chapters")
	press("Chapter3")
	press("speedrun")
	press("Go")
	assert(Play.started(bot, 3), "Go goes")
	eq(bot:run().challenges.speedrun, true, "with the challenge")
	Mock.run(6)
	eq(State.menu, false, "the menu is gone")
	Mock.as(bot.vm, client(bot, "Ui/Panels").pause)
	press("Leave the station")
	press("Leave the station")
	Mock.run(3)
	eq(bot:run(), nil, "left")
	eq(State.menu, false, "back in the lobby, not at the title")
	Mock.as(bot.vm, function()
		State.set("menu", true)
	end)
	press("Lobby")
	eq(State.menu, false, "in you go")
	Mock.as(bot.vm, function()
		State.set("menu", true)
	end)
	press("Continue")
	assert(Play.started(bot, 2), "Continue goes on")
	clean()
end)

-- Running them ------------------------------------------------------------------------------------------------------------------------------

local only = process.args[1]
if not only then
	local nextTest, running, failed = 1, 0, 0
	local function worker()
		running += 1
		while tests[nextTest] do
			local item = tests[nextTest]
			nextTest += 1
			local result = process.exec("lune", { "run", "tests/run", item.name })
			print((string.gsub(result.stdout, "%s+$", "")) .. result.stderr)
			if not result.ok then
				failed += 1
			end
		end
		running -= 1
	end
	for _ = 1, 4 do
		task.spawn(worker)
	end
	while running > 0 do
		task.wait(0.05)
	end
	print(if failed == 0 then `\nAll {#tests} tests pass.` else `\n{failed} of {#tests} tests failed.`)
	process.exit(if failed == 0 then 0 else 1)
end

local failed, ran = false, 0
for _, item in tests do
	if string.find(item.name, only :: string, 1, true) then
		ran += 1
		local began = os.clock()
		local ok, problem = pcall(item.fn)
		print(`{if ok then "pass" else "FAIL"}  {item.name}  ({string.format("%.1f", os.clock() - began)}s)`)
		if not ok then
			failed = true
			print(`    {problem}`)
			for i, text in Mock.errors do
				if i <= 6 then
					print(`      {text}`)
				end
			end
		end
	end
end
if ran == 0 then
	print(`No test is called "{only}"`)
end
process.exit(if failed or ran == 0 then 1 else 0)
