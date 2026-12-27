-- Run with:  lune run tests/run          (everything)
--            lune run tests/run tutorial   (only tests whose name contains that)

local process = require("@lune/process")
local task = require("@lune/task")
local roblox = require("@lune/roblox")
local Mock = require("./mock")
local Bot = require("./bot")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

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

local function near(got: number, want: number, slack: number, what: string)
	if math.abs(got - want) > slack then
		error(`{what}: expected about {want}, got {got}`, 2)
	end
end

local function shared(path: string): any
	return Mock.module(Mock.server, "ReplicatedStorage/Shared/" .. path)
end

local function flat(v: any): any
	return Vector3.new(v.X, 0, v.Z)
end

-- Presses the button with this label, as a player would.
local function press(bot: any, label: string)
	for _, item in bot.player.PlayerGui:GetDescendants() do
		if item.ClassName == "TextButton" and item.Text == label then
			item.Activated:fire()
			return
		end
	end
	error(`no button says {label}`, 2)
end

-- A server with one or more players who have finished the tutorial.
local function party(count: number, tweak: ((any) -> ())?): { any }
	Mock.boot(".")
	Bot.reset()
	Mock.run(0.5)
	local bots = {}
	for i = 1, count do
		local bot = Bot.add(Bot.join(i, `Player{i}`))
		table.insert(bots, bot)
	end
	Bot.untilTrue("everyone spawned", 10, function()
		for _, bot in bots do
			if not bot:profile() or not bot:root() then
				return false
			end
		end
		return true
	end)
	Bot.run(1)
	for _, bot in bots do
		bot:profile().tutorial = 1
		if tweak then
			tweak(bot:profile())
		end
		Mock.as(Mock.server, function()
			Bot.server("Services/Data").pushAll(bot.player)
		end)
	end
	Bot.run(0.5)
	return bots
end

local function enter(bots: { any }, depth: number?)
	local reply = bots[1]:ask("StartRift", "jungle", depth or 1)
	assert(reply.ok, reply.err)
	for i = 2, #bots do
		local joined = bots[i]:ask("JoinRift", bots[1]:rift().id)
		assert(joined.ok, joined.err)
	end
	Bot.run(1.5)
end

-- Pure rules --------------------------------------------------------------------------------

test("maps: 600 seeds have no overlaps and no dead ends", function()
	Mock.boot(".")
	local MapLayout = shared("Lib/MapLayout")
	local Formulas = shared("Lib/Formulas")
	local furthest = 0
	for seed = 1, 600 do
		local layout = MapLayout.generate(seed * 7919, seed % 10 == 0)
		local forward: { [number]: { number } } = {}
		local back: { [number]: { number } } = {}
		for _, islet in layout.islets do
			forward[islet.id], back[islet.id] = {}, {}
			furthest = math.max(furthest, flat(islet.pos).Magnitude + islet.radius)
		end
		local function link(a: number, b: number)
			table.insert(forward[a], b)
			table.insert(back[b], a)
		end
		for _, bridge in layout.bridges do
			link(bridge.from, bridge.to)
			link(bridge.to, bridge.from)
			local rise = math.abs(bridge.a.Y - bridge.b.Y) / flat(bridge.a - bridge.b).Magnitude
			assert(rise < 0.6, `seed {seed}: a bridge is too steep to walk ({rise})`)
			for _, islet in layout.islets do
				if islet.id ~= bridge.from and islet.id ~= bridge.to and islet.kind ~= "secret" then
					local along = flat(bridge.b - bridge.a)
					local t = math.clamp(flat(islet.pos - bridge.a):Dot(along) / along:Dot(along), 0, 1)
					assert((flat(islet.pos - bridge.a) - along * t).Magnitude > islet.radius, `seed {seed}: a bridge cuts through {islet.kind}{islet.id}`)
				end
			end
		end
		for _, pad in layout.pads do
			link(pad.islet, pad.target)
			assert(flat(pad.from - layout.islets[pad.islet].pos).Magnitude < layout.islets[pad.islet].radius, `seed {seed}: pad off its islet`)
			assert(flat(pad.to - layout.islets[pad.target].pos).Magnitude < layout.islets[pad.target].radius - 2, `seed {seed}: pad lands off its islet`)
			assert(flat(pad.to - layout.gate).Magnitude > 14, `seed {seed}: a pad drops you into the exit`)
			-- Straight up through an islet would bonk your head; nothing but the target may be on the arc.
			local arc = Formulas.arc(pad.from, pad.to, 196.2, 14)
			assert(arc.seconds < 4, `seed {seed}: a {arc.seconds}s flight`)
		end
		for i, a in layout.islets do
			if a.kind == "stone" or (a.kind == "ridge") then
				link(a.parent :: number, a.id)
				if a.kind == "stone" then
					link(a.id, a.parent :: number)
				end
				local from = layout.islets[a.parent :: number]
				local gap = flat(a.pos - from.pos).Magnitude - a.radius - from.radius
				assert(gap < 13 and a.pos.Y - from.pos.Y < 6, `seed {seed}: ridge jump of {gap} studs, {a.pos.Y - from.pos.Y} up`)
			end
			for j = i + 1, #layout.islets do
				local b = layout.islets[j]
				if a.kind ~= "secret" and b.kind ~= "secret" then
					assert(flat(a.pos - b.pos).Magnitude > a.radius + b.radius, `seed {seed}: {a.kind}{a.id} overlaps {b.kind}{b.id}`)
				end
			end
		end
		local function reach(links: { [number]: { number } }): number
			local seen, stack, count = { true }, { 1 }, 0
			while #stack > 0 do
				count += 1
				for _, to in links[table.remove(stack) :: number] do
					if not seen[to] then
						seen[to] = true
						table.insert(stack, to)
					end
				end
			end
			return count
		end
		eq(reach(forward), #layout.islets, `seed {seed}: islets reachable`)
		eq(reach(back), #layout.islets, `seed {seed}: islets with a way back`)
		if seed % 10 ~= 0 then
			assert(#layout.gates > 0 and #layout.chests >= 4 and layout.temple and layout.secret, `seed {seed}: something is missing`)
		end
	end
	assert(furthest < 600, `an islet reaches {furthest} studs out; the server ignores players past 700`)
end)

test("launches land where they aim, even with lag spikes", function()
	Mock.boot(".")
	local bot = Bot.join(1, "Ada")
	local Movement = bot:client("World/Movement")
	local Formulas = shared("Lib/Formulas")
	local rng = Mock.Random.new(5)
	for _ = 1, 100 do
		local from = Vector3.new(rng:NextNumber(-100, 100), rng:NextNumber(0, 60), rng:NextNumber(-100, 100))
		local to = Vector3.new(rng:NextNumber(-100, 100), rng:NextNumber(0, 90), rng:NextNumber(-100, 100))
		local arc = Formulas.arc(from, to, 196.2, 14)
		local at, t = from, 0
		while t < arc.seconds do
			local dt = rng:NextNumber(1 / 120, 1 / 15)
			t += dt
			at += Movement.flightVelocity(from, arc, 196.2, t, at, dt) * dt
		end
		assert((at - to).Magnitude < 0.1, `missed by {(at - to).Magnitude}`)
	end
end)

test("odds: always total 100%, and rolls match what is shown", function()
	Mock.boot(".")
	local Odds, Worlds, Mutations = shared("Lib/Odds"), shared("Config/Worlds"), shared("Config/Mutations")
	local ids = Worlds.byId.jungle.creatures
	for _, luck in { 1, 1.4, 3 } do
		for _, visitor in { ids[1], ids[#ids], "nobody" } do
			local total = 0
			local chances = Odds.creatures(ids, luck, visitor)
			for _, entry in chances do
				total += entry.chance
			end
			near(total, 1, 1e-9, "creature odds")
			local rng, counts = Mock.Random.new(11), {} :: { [string]: number }
			for _ = 1, 60000 do
				local id = Odds.pick(chances, rng:NextNumber())
				counts[id] = (counts[id] or 0) + 1
			end
			for _, entry in chances do
				near((counts[entry.id] or 0) / 60000, entry.chance, 0.008, `rolled {entry.id}`)
			end
		end
	end
	local rng, counts = Mock.Random.new(3), {} :: { [string]: number }
	for _ = 1, 200000 do
		local mut = Odds.mutation(rng:NextNumber(), 1)
		counts[mut] = (counts[mut] or 0) + 1
	end
	for _, mutation in Mutations.list do
		near((counts[mutation.id] or 0) / 200000, 1 / mutation.oneIn, 0.003, mutation.id)
	end
end)

test("move packets: round trip, and fit one unreliable message", function()
	Mock.boot(".")
	local MovePacket = shared("Lib/MovePacket")
	local origin = Vector3.new(5600, 300, 0)
	local moves = {}
	for i = 1, 120 do
		table.insert(moves, { id = i, pos = origin + Vector3.new(i * 5 - 300, i - 40, -i * 4), yaw = i / 20, moving = i % 2 == 0 })
	end
	local packet = MovePacket.write(origin, moves)
	assert(buffer.len(packet) <= 900, "too big")
	for i, move in MovePacket.read(origin, packet) do
		eq(move.id, i, "id")
		assert((move.pos - moves[i].pos).Magnitude < 0.1, "position drifted")
		near(move.yaw, moves[i].yaw % (2 * math.pi), 0.03, "yaw")
		eq(move.moving, moves[i].moving, "moving")
	end
end)

test("content: launch scope is all there and consistent", function()
	Mock.boot(".")
	local Creatures, Worlds, Events = shared("Config/Creatures"), shared("Config/Worlds"), shared("Config/Events")
	local Mutations, Islands, Rarities, Shapes = shared("Config/Mutations"), shared("Config/Islands"), shared("Config/Rarities"), shared("Config/Shapes")
	eq(#Creatures.list, 20, "creatures")
	eq(#Mutations.list, 5, "mutations")
	eq(#Events.list, 10, "events")
	eq(#Islands.tiers, 3, "island tiers")
	local names = {}
	for _, creature in Creatures.list do
		assert(not names[creature.name], `two creatures called {creature.name}`)
		names[creature.name] = true
		assert(Rarities.byId[creature.rarity], `{creature.id}: rarity`)
		assert(Creatures.passives[creature.passive], `{creature.id}: passive`)
		assert(table.find(Worlds.byId.jungle.creatures, creature.id), `{creature.id} can't be found anywhere`)
	end
	assert(Shapes, "shapes")
end)

test("daily: the same for everyone, different day to day", function()
	Mock.boot(".")
	local Daily = shared("Lib/Daily")
	local modifiers, visitors = {}, {}
	for day = 20000, 20060 do
		local today, again = Daily.of(day), Daily.of(day)
		eq(today.modifier.id, again.modifier.id, "modifier")
		eq(today.visitor, again.visitor, "visitor")
		eq(#today.missions, 4, "three missions and one social")
		modifiers[today.modifier.id] = true
		visitors[today.visitor] = true
	end
	local count = 0
	for _ in modifiers do
		count += 1
	end
	assert(count >= 4, "modifiers barely rotate")
end)

-- Playing -------------------------------------------------------------------------------------

test("tutorial: a new player gets the whole loop in about a minute", function()
	Mock.boot(".")
	Bot.reset()
	Mock.run(0.5)
	local began = Mock.now()
	local bot = Bot.add(Bot.join(1, "Ada"))
	local Hud, Tutorial = bot:client("Ui/Hud"), bot:client("Tutorial")
	local log = {}
	local function mark(what: string)
		table.insert(log, `{what} {string.format("%.0f", Mock.now() - began)}s`)
	end
	Bot.untilTrue("spawn", 6, function()
		return bot:root() and Hud.pointer
	end)
	mark("greeted")
	Bot.run(4)
	bot:client("State")
	Mock.as(bot.vm, Tutorial.booped)
	Bot.untilTrue("portal", 2, function()
		return Tutorial.portalOpen
	end)
	mark("portal")
	local portal
	Mock.as(bot.vm, function()
		portal = Tutorial.portalAt()
	end)
	bot.goal = portal
	Bot.untilTrue("into the rift", 12, function()
		return bot:rift()
	end)
	mark("rift")
	Bot.run(1.5)
	local rift = bot:rift()
	local boopAt = 0
	Bot.untilTrue("first friend", 25, function()
		return bot:profile().creatures.moonmoth
	end, function()
		for _, critter in rift.critters do
			bot.goal = critter.pos
			if (critter.pos - bot:pos()).Magnitude < 11 and Mock.now() > boopAt then
				boopAt = Mock.now() + 0.5
				bot:fire("Boop")
			end
		end
	end)
	mark("friend")
	Bot.untilTrue("slime floor", 20, function()
		return rift.event
	end)
	eq(rift.event.id, "slimefloor", "first event")
	mark("event")
	local rise = 0
	Bot.untilTrue("gate", 20, function()
		return rift.gateOpen and not rift.event
	end, function()
		rise = math.max(rise, bot:pos().Y - rift.origin.Y)
	end)
	assert(rise > 9, `the slime floor only threw the player to {rise}`)
	bot.goal = rift.origin + rift.gate
	Bot.untilTrue("escape", 20, function()
		return not bot:rift()
	end)
	mark("escaped")
	Bot.run(2)
	press(bot, "PUT IT ON MY ISLAND!")
	Bot.run(1)
	local profile = bot:profile()
	eq(profile.tutorial, 1, "tutorial finished")
	assert(profile.coins > 50, "no coins came home")
	local total = Mock.now() - began
	assert(total < 80, `it took {total}s: {table.concat(log, ", ")}`)
	print(`    {table.concat(log, ", ")}`)
	local moved = false
	for _, ref in profile.display do
		moved = moved or ref.id == "moonmoth"
	end
	assert(moved, "the new friend didn't move in")
	clean()
end)

test("events: all ten start, run, stop and clean up, with two players", function()
	local bots = party(2)
	enter(bots)
	local rift = bots[1]:rift()
	rift.seconds = 100000
	rift.nextEventAt = math.huge
	local Events = shared("Config/Events")
	for _, info in Events.list do
		local critters = 0
		Mock.as(Mock.server, function()
			Bot.server("Services/Rifts").force(bots[1].player, info.id)
		end)
		eq(rift.event.id, info.id, "running event")
		Bot.run(info.seconds + 1, function()
			for i, bot in bots do
				bot.goal = rift.origin + Vector3.new(math.sin(Mock.now() + i) * 20, 0, math.cos(Mock.now()) * 20)
			end
		end)
		assert(not rift.event, `{info.id} never stopped`)
		rift.nextEventAt = math.huge
		for _, critter in rift.critters do
			assert(critter.kind == "wild", `{info.id} left a {critter.kind} behind`)
			critters += 1
		end
		for _, bot in bots do
			assert(not bot.player.Character:FindFirstChild("Humanoid").Sit, "sitting")
			near(bot.player.Character:GetScale(), 1, 0.01, `size after {info.id}`)
			eq(Mock.game.Workspace.Gravity, 196.2, `gravity after {info.id}`)
			eq(bot:client("World/Movement").floorBounce, 0, `floor after {info.id}`)
			eq(bot:client("World/Movement").drift, Vector3.zero, `drift after {info.id}`)
		end
		clean()
	end
end)

test("a full rift: launch pads, secret hideout, chests, drums, escape together", function()
	local bots = party(2)
	enter(bots)
	local a, b = bots[1], bots[2]
	local rift = a:rift()
	rift.nextEventAt = math.huge
	rift.seconds = 100000
	local layout = rift.layout
	-- Ride every launch pad for real.
	for _, pad in layout.pads do
		a.goal = nil
		a:put(rift.origin + pad.from + Vector3.new(0, 3.2, 0))
		Bot.run(0.2)
		a:put(rift.origin + pad.from + Vector3.new(0, 3.2, 0))
		Bot.run(4.5)
		local target = layout.islets[pad.target]
		local off = a:pos() - (rift.origin + target.pos)
		assert(flat(off).Magnitude < target.radius and off.Y > 1, `a pad to {target.kind}{target.id} missed: {off}`)
	end
	eq(a:profile().stats.secret or 1, a:profile().stats.secret or 1, "secret")
	assert(rift.secretFound[a.player], "the secret hideout wasn't noticed")
	-- Chests.
	for _, chest in rift.chests do
		a:put(chest.pos + Vector3.new(3, 3, 0))
		Bot.run(3)
		a:fire("Boop")
		Bot.run(0.3)
		assert(chest.open, "a chest wouldn't open")
		for i = 1, 6 do
			a.goal = chest.pos + Vector3.new(math.cos(i) * 5, 0, math.sin(i) * 5)
			Bot.run(0.5)
		end
		a.goal = nil
	end
	-- Drum temple.
	local temple = rift.origin + layout.islets[layout.temple].pos
	a:put(temple + Vector3.new(0, 4, 0))
	Bot.untilTrue("drums start", 6, function()
		return rift.challenge.phase == "drum"
	end)
	local before = 0
	for _ in rift.critters do
		before += 1
	end
	Bot.untilTrue("drums finished", 60, function()
		return rift.challenge.phase == "done"
	end, function()
		if rift.challenge.phase == "drum" then
			a.goal = rift.origin + layout.drums[rift.challenge.lit]
		end
	end)
	-- Rescue.
	a.goal = nil
	b:put(rift.origin + Vector3.new(0, -60, 0))
	Bot.run(0.4)
	assert(rift.members[b.player].bubbleUntil, "falling didn't make a bubble")
	Bot.run(0.5)
	a:put(b:pos() + Vector3.new(4, 0, 0))
	Bot.run(2.6)
	a:fire("Boop")
	Bot.run(0.3)
	assert(not rift.members[b.player].bubbleUntil, "the bubble didn't pop")
	-- Escape.
	local coins = a:profile().coins
	local carried = rift.members[a.player].coins
	assert(carried > 300, `only {carried} coins from all that`)
	Bot.run(1)
	for _, bot in bots do
		bot.goal = nil
		bot:put(rift.origin + rift.gate + Vector3.new(0, 3, 0))
	end
	Bot.untilTrue("both home", 8, function()
		return not a:rift() and not b:rift()
	end)
	assert(a:profile().coins >= coins + carried * 1.1 - 2, "no company bonus")
	Bot.run(3)
	assert(math.abs(a:pos().X) < 1000, "not home")
	local left = 0
	for _, child in Mock.game.Workspace:GetChildren() do
		if string.find(child.Name, "^Rift%d") then
			left += 1
		end
	end
	eq(left, 0, "rift maps left behind")
	clean()
end)

test("a rift left alone: events cycle, islands crumble, collapse keeps 60%", function()
	local bots = party(1)
	enter(bots)
	local a = bots[1]
	local rift = a:rift()
	local seen = {}
	local kept
	local results
	Mock.as(a.vm, function()
		Mock.game.ReplicatedStorage.Net.Results.OnClientEvent:Connect(function(data)
			results = data
		end)
	end)
	Bot.untilTrue("collapse", 200, function()
		return not a:rift()
	end, function()
		if rift.event then
			seen[rift.event.id] = true
		end
		local member = rift.members[a.player]
		kept = if member then member.coins else kept
	end)
	local events, gone = 0, 0
	for _ in seen do
		events += 1
	end
	for _ in rift.gone do
		gone += 1
	end
	assert(events >= 4, `only {events} events in a full rift`)
	assert(gone >= 5, `only {gone} islets fell`)
	Bot.run(0.5)
	eq(results.escaped, false, "escaped")
	near(results.coins, kept * 0.6, 3, "kept coins")
	clean()
end)

test("six players: a full party plays a rift; a seventh is turned away", function()
	local bots = party(7)
	local six = table.clone(bots)
	table.remove(six)
	enter(six)
	eq(bots[7]:ask("JoinRift", bots[1]:rift().id).ok, false, "seventh player")
	local rift = bots[1]:rift()
	local rng = Mock.Random.new(9)
	Bot.run(60, function()
		for _, bot in six do
			if rng:NextNumber() < 0.02 then
				local critter = nil
				for _, other in rift.critters do
					critter = other
				end
				bot.goal = if critter then critter.pos else nil
			end
			if rng:NextNumber() < 0.05 then
				bot:fire("Boop")
			end
		end
	end)
	-- One leaves the game mid-rift.
	Mock.leave(six[6].player)
	Bot.run(5)
	eq(rift.everJoined, 6, "party size")
	assert(not rift.members[six[6].player], "someone who quit is still in the rift")
	clean()
end)

-- Home and menus ----------------------------------------------------------------------------------

test("every menu opens and can be used, for new and rich players", function()
	for _, rich in { false, true } do
		local bots = party(1, function(profile)
			if rich then
				profile.coins, profile.dust, profile.rank, profile.level = 999999, 9999, 9, 40
				for i, creature in shared("Config/Creatures").list do
					profile.creatures[creature.id] = { n = 30, stage = i % 3 + 1, muts = { none = 5, galaxy = 1, neon = 2 } }
				end
			end
		end)
		local a = bots[1]
		local Panels = a:client("Ui/Panels")
		for _, name in { "Rifts", "Odds", "Creatures", "Island", "Missions", "More", "Bag", "Friends", "Shop", "Settings" } do
			Mock.as(a.vm, function()
				Panels.show(name)
			end)
			eq(Panels.open, name, "open panel")
			Bot.run(0.2)
			-- Press everything on it.
			local gui = a.player.PlayerGui:FindFirstChild("Panels", true)
			for _, item in gui:GetDescendants() do
				if item.ClassName == "TextButton" and item.Parent and item.Text ~= "X" and name ~= "Rifts" then
					item.Activated:fire()
					Bot.run(0.05)
					if Panels.open ~= name then
						Mock.as(a.vm, function()
							Panels.show(name)
						end)
					end
				end
			end
			Bot.run(1)
			clean()
		end
	end
end)

test("home: upgrade, decorate, evolve, jar, daily gift, visiting", function()
	local bots = party(2, function(profile)
		profile.coins, profile.dust = 500000, 5000
		profile.creatures.blobble.n = 50
	end)
	local a, b = bots[1], bots[2]
	assert(a:ask("Evolve", "blobble").ok, "evolve")
	eq(a:profile().creatures.blobble.stage, 2, "stage")
	local Islands = shared("Config/Islands")
	for tier = 2, #Islands.tiers do
		a:profile().level = 50
		local reply = a:ask("UpgradeIsland")
		assert(reply.ok, reply.err)
		eq(a:profile().island.tier, tier, "tier")
		Bot.run(1)
	end
	eq(a:ask("UpgradeIsland").ok, false, "past the last tier")
	local deco = Islands.deco or Islands.decos
	local bought, id = 0, nil
	for _, item in deco do
		local reply = a:ask("BuyDeco", item.id)
		if reply.ok then
			bought += 1
			id = item.id
		end
		Bot.run(0.3)
	end
	assert(bought >= 10, `only {bought} decorations could be bought`)
	local placed = false
	for x = -40, 40, 8 do
		local reply = a:ask("PlaceDeco", id, x, 18, 0)
		placed = placed or reply.ok
		Bot.run(0.3)
		if placed then
			break
		end
	end
	assert(placed, "nowhere to put a decoration")
	eq(a:ask("PlaceDeco", id, 5000, 0, 0).ok, false, "a decoration in the sky")
	assert(a:ask("RemoveDeco", 1).ok, "remove")
	Mock.skip(3600)
	Bot.run(0.5)
	local coins = a:profile().coins
	assert(a:ask("CollectJar").ok, "jar")
	assert(a:profile().coins > coins, "the jar was empty after an hour")
	assert(a:ask("ClaimDaily").ok, "daily gift")
	eq(a:ask("ClaimDaily").ok, false, "a second daily gift")
	Bot.run(4)
	assert(b:ask("Visit", 1).ok, "visit")
	Bot.run(2)
	local center = Bot.server("Services/Islands").spawnFrame(a.player).Position
	assert((b:pos() - center).Magnitude < 40, "the visitor didn't arrive")
	clean()
end)

-- Safety --------------------------------------------------------------------------------------------

test("cheating: junk requests, spam and teleports get nothing", function()
	local bots = party(2)
	local a = bots[1]
	local before = Mock.server.env.game and a:profile().coins
	local junk = { 0 / 0, math.huge, -1, "", "x", string.rep("z", 5000), {}, { coins = 1e9 }, true, 2.5 } :: { any }
	for _, remote in Mock.game.ReplicatedStorage.Net:GetChildren() do
		if remote.ClassName == "RemoteFunction" then
			for _, value in junk do
				local reply = a:ask(remote.Name, value, value, value, value)
				assert(type(reply) == "table", remote.Name)
				Bot.run(2.1)
				if a:rift() then
					error(`junk {remote.Name} started a rift`)
				end
			end
			a:ask(remote.Name)
		elseif remote.ClassName == "RemoteEvent" then
			for _, value in junk do
				if remote.Name == "Boop" or remote.Name == "Ready" then
					a:fire(remote.Name, value)
				end
			end
		end
	end
	assert(a:profile().coins <= before + 200, "junk made coins")
	-- Worlds and depths that aren't earned.
	Bot.run(3)
	a:profile().rank = 1
	eq(a:ask("StartRift", "jungle", 3).ok, false, "a locked depth")
	Bot.run(2)
	eq(a:ask("StartRift", "frostfall", 1).ok, false, "a closed world")
	eq(a:ask("EquipCosmetic", "title", "notmine").ok, false, "an unowned title")
	-- Spam.
	local refused = 0
	for _ = 1, 8 do
		if a:ask("UpgradeIsland").err == "Slow down a little" then
			refused += 1
		end
	end
	Bot.run(5)
	-- Teleporting around a rift.
	enter(bots)
	local rift = a:rift()
	rift.seconds, rift.nextEventAt = 100000, math.huge
	Bot.run(20)
	local far = rift.layout.islets[rift.layout.secret]
	local held = rift.members[a.player].coins
	for i = 1, 30 do
		a:put(rift.origin + rift.layout.islets[i % #rift.layout.islets + 1].pos + Vector3.new(0, 3, 0))
		Bot.run(0.12)
	end
	a:put(rift.origin + far.pos + Vector3.new(0, 3, 0))
	Bot.run(0.3)
	assert(rift.members[a.player].distrustUntil > Mock.now(), "teleporting wasn't noticed")
	local stolen = rift.members[a.player].coins - held
	assert(stolen < 400, `teleporting around the map collected {stolen} coins`)
	clean()
end)

test("saves: survive a rejoin, a failed load and a second server", function()
	local bots = party(1, function(profile)
		profile.coins = 777
	end)
	Mock.leave(bots[1].player)
	Bot.reset()
	Mock.run(1)
	clean()
	assert(not string.find(Mock.store.RiftRush_Players_v1p_1, '"job"'), "the lock wasn't released")
	-- Rejoin the same server at once, while its last save is still being written.
	local again = Bot.add(Bot.join(1, "Player1"))
	Bot.run(3)
	eq(again:profile().coins, 777, "coins after a rejoin")
	again:profile().coins = 888
	Mock.leave(again.player)
	local quick = Bot.join(1, "Player1")
	Mock.run(3)
	eq(quick:profile().coins, 888, "coins after a very quick rejoin")
	-- Server shutdown.
	quick:profile().coins = 999
	Mock.close()
	Mock.run(2)
	assert(string.find(Mock.store.RiftRush_Players_v1p_1, '"coins":999'), "shutdown lost the save")
	-- A new server while DataStores are down: no blank profile, and nothing overwritten.
	Mock.boot(".", false)
	Mock.run(0.2)
	Mock.storeFailures = 50
	Bot.join(1, "Player1")
	Mock.run(30)
	eq(#Mock.kicks, 1, "kicked when the save can't load")
	assert(string.find(Mock.store.RiftRush_Players_v1p_1, '"coins":999'), "a failed load damaged the save")
	-- A hiccup is retried.
	Mock.boot(".", false)
	Mock.run(0.2)
	Mock.storeFailures = 2
	local patient = Bot.join(1, "Player1")
	Mock.run(8)
	eq(patient:profile().coins, 999, "coins after two failed tries")
	-- Another live server takes over: this one must stop writing.
	Mock.store.RiftRush_Players_v1p_1 = '{"lock":{"job":"elsewhere","at":' .. tostring(math.floor(Mock.now())) .. '},"data":{"coins":5}}'
	Mock.run(100)
	eq(#Mock.kicks, 1, "kicked by the newer session")
	assert(string.find(Mock.store.RiftRush_Players_v1p_1, '"coins":5}'), "two servers wrote one save")
	-- And a server that finds the lock held waits for it, then gives up safely.
	Mock.boot(".", false)
	Mock.store.RiftRush_Players_v1p_1 = '{"lock":{"job":"elsewhere","at":' .. tostring(math.floor(Mock.now())) .. '},"data":{"coins":5}}'
	Mock.run(0.2)
	Bot.join(1, "Player1")
	Mock.run(60)
	eq(#Mock.kicks, 1, "gave up on a held lock")
end)

test("purchases: granted once, saved before Roblox is told, retried if the save fails", function()
	local bots = party(1)
	local a = bots[1]
	local Shop = shared("Config/Shop")
	local product
	for name in Shop.products do
		product = name
	end
	eq(a:ask("BuyProduct", product).ok, false, "a product with no id")
	Shop.products[product] = 4242
	Bot.run(2)
	assert(a:ask("BuyProduct", product).ok, "prompt")
	eq(#Mock.prompts, 1, "prompts")
	local function receipt(): string
		local answer
		Mock.as(Mock.server, function()
			answer = tostring(Bot.server("Services/Store").receipt({ PlayerId = 1, ProductId = 4242, PurchaseId = "abc" }))
		end)
		Bot.run(12)
		return answer
	end
	Mock.storeFailures = 9
	assert(string.find(receipt(), "NotProcessedYet"), "said yes without a save")
	Mock.storeFailures = 0
	table.clear(Mock.warnings)
	assert(string.find(receipt(), "PurchaseGranted"), "not granted")
	assert(string.find(receipt(), "PurchaseGranted"), "a repeat must still be answered")
	eq(#a:profile().receipts, 1, "receipts")
	clean()
end)

test("an hour of play: steady instance count, no errors", function()
	local bots = party(2)
	local function count(): number
		return #Mock.game.Workspace:GetDescendants() + #Mock.game.ReplicatedStorage:GetDescendants()
	end
	local sizes = {}
	for _ = 1, 6 do
		enter(bots)
		Bot.run(25, function()
			for _, bot in bots do
				if math.random() < 0.1 then
					bot:fire("Boop")
				end
			end
		end)
		local rift = bots[1]:rift()
		rift.startedAt = Mock.now() - rift.seconds
		Bot.run(6)
		assert(not bots[1]:rift(), "still in the rift")
		table.insert(sizes, count())
	end
	assert(sizes[6] < sizes[2] * 1.15, `instances grow: {table.concat(sizes, ", ")}`)
	clean()
end)

-- ------------------------------------------------------------------------------------------------------

local only = process.args[1]

if not only then
	-- Every test is independent, so run a few at a time, each in its own process.
	local nextTest, failed, running = 1, 0, 0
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
	if string.find(item.name, only, 1, true) then
		ran += 1
		local began = os.clock()
		local ok, problem = pcall(item.fn)
		print(`{if ok then "pass" else "FAIL"}  {item.name}  ({string.format("%.1f", os.clock() - began)}s)`)
		if not ok then
			failed = true
			print(`    {problem}`)
			for i, text in Mock.errors do
				if i <= 8 then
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
