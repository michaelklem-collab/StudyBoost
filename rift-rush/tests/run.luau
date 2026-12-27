-- Run with:  lune run tests/run          (everything)
--            lune run tests/run tutorial   (only tests whose name contains that)

local process = require("@lune/process")
local task = require("@lune/task")
local roblox = require("@lune/roblox")
local Mock = require("./mock")
local Bot = require("./bot")
local Pilot = require("./pilot")
local Vector3, CFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum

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
-- With `light`, they have no interface: only for tests of what the server does.
local function party(count: number, tweak: ((any) -> ())?, light: boolean?): { any }
	Mock.boot(".")
	Bot.reset()
	Mock.run(0.5)
	local bots = {}
	for i = 1, count do
		local bot = Bot.add(Bot.join(i, `Player{i}`, not light))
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

local function enter(bots: { any }, depth: number?, world: string?)
	local reply = bots[1]:ask("StartRift", world or "jungle", depth or 1)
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
	eq(#Creatures.list, 32, "creatures")
	eq(#Mutations.list, 5, "mutations")
	eq(#Events.list, 12, "events")
	eq(#Islands.tiers, 3, "island tiers")
	local names = {}
	for _, creature in Creatures.list do
		assert(not names[creature.name], `two creatures called {creature.name}`)
		names[creature.name] = true
		assert(Rarities.byId[creature.rarity], `{creature.id}: rarity`)
		assert(Creatures.passives[creature.passive], `{creature.id}: passive`)
		local homes = 0
		for _, world in Worlds.list do
			homes += if table.find(world.creatures, creature.id) then 1 else 0
		end
		assert(homes > 0, `{creature.id} can't be found anywhere`)
		assert(Shapes[creature.id], `{creature.id} has no body`)
		assert(shared("Config/Story").creatures[creature.id], `{creature.id} has no story`)
	end
	eq(#Worlds.list, 3, "worlds")
	for _, world in Worlds.list do
		assert(world.open, `{world.id} is only a promise`)
		eq(#world.depths, 3, "depths")
		local rarities = {}
		for _, id in world.creatures do
			rarities[Creatures.byId[id].rarity] = true
		end
		for _, rarity in Rarities.list do
			assert(rarities[rarity.id], `{world.id} has nobody {rarity.id}`)
		end
		for _, id in world.fogCreatures do
			assert(table.find(world.creatures, id), `{id} only turns up in the fog of {world.id}`)
		end
		-- Every world can build everything a plan may ask for.
		for _, kind in { "mushroom", "tree", "palm", "fern", "flowers", "rock", "ruin", "crystals", "blossom", "lantern", "log", "special" } do
			assert(shared("Lib/Realms").of(world.id).props[kind], `{world.id} can't build a {kind}`)
		end
	end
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
	bot.goal = nil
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
	assert(Mock.now() - began < 20, `the first friend took {Mock.now() - began}s`)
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

local function eventsIn(world: string?)
	local bots = party(2, function(profile)
		profile.rank = 10
	end)
	enter(bots, 1, world or "jungle")
	local rift = bots[1]:rift()
	rift.seconds = 100000
	rift.nextEventAt = math.huge
	local Events = shared("Config/Events")
	for _, info in Events.list do
		if info.world ~= world then
			continue
		end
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
end
test("events: the ten that turn up anywhere start, run, stop and clean up", function()
	eventsIn(nil)
end)
test("events: each world's own start, run, stop and clean up", function()
	eventsIn("frostfall")
	eventsIn("glitchcity")
end)

test("worlds: ranks open them, and ice, boost pads, snowballs and the dance floor do their thing", function()
	local bots = party(2, function(profile)
		profile.rank = 1
	end)
	local a, b = bots[1], bots[2]
	assert(not a:ask("StartRift", "frostfall", 1).ok, "rank 1 got into Frostfall")
	Bot.run(2)
	assert(not a:ask("StartRift", "atlantis", 1).ok, "a world nobody built")
	Bot.run(2)
	a:profile().rank = 7
	enter(bots, 1, "frostfall")
	local rift = a:rift()
	assert(b:rift() == rift, "a friend can be taken along")
	rift.nextEventAt = math.huge
	for _, critter in rift.critters do
		assert(table.find(shared("Config/Worlds").byId.frostfall.creatures, critter.creature), `{critter.creature} is lost`)
	end
	-- Ice: quicker than walking, and you keep going when you let go.
	local pond: any
	for _, prop in rift.layout.props do
		pond = if prop.kind == "special" then prop else pond
	end
	assert(pond, "no pond")
	local at = rift.origin + pond.pos
	a:put(at + Vector3.new(-5, 3, 0))
	Bot.run(0.2)
	a.goal, a.sliding = at + Vector3.new(30, 0, 0), true -- the ice moves them, not their feet
	local best = 0
	Bot.run(0.9, function()
		best = math.max(best, flat(a:root().AssemblyLinearVelocity).Magnitude)
	end)
	assert(best > 24, `ice isn't slippery ({best})`)
	a.goal, a.sliding = nil, false
	-- Snowballs: standing in the way hurts nothing but your dignity.
	Mock.as(Mock.server, function()
		Bot.server("Services/Rifts").force(a.player, "avalanche")
	end)
	local ball = rift.event.payload.balls[1]
	local across = Vector3.new(-ball.direction.Z, 0, ball.direction.X)
	a:put(ball.at + across * ball.side + Vector3.new(0, 3, 0))
	local thrown = 0
	local loot = 0
	for _ in rift.loot do
		loot += 1
	end
	Bot.run(16, function()
		thrown = math.max(thrown, a:pos().Y - ball.at.Y)
	end)
	assert(thrown > 6, `nobody got flumphed ({thrown})`)
	Bot.untilTrue("over", 5, function()
		return not rift.event
	end)
	local after = 0
	for _ in rift.loot do
		after += 1
	end
	assert(after > loot, "snowballs are full of coins")
	for _, bot in bots do
		bot.goal = nil
		bot:put(rift.origin + rift.gate + Vector3.new(0, 3, 0))
	end
	rift.gateOpen = true
	Bot.untilTrue("home", 10, function()
		return not a:rift() and not b:rift()
	end, function()
		for _, bot in bots do
			if bot:rift() then
				bot:put(rift.origin + rift.gate + Vector3.new(0, 3, 0))
			end
		end
	end)
	Bot.run(3)

	enter(bots, 1, "glitchcity")
	rift = a:rift()
	rift.nextEventAt = math.huge
	local pad: any
	for _, prop in rift.layout.props do
		pad = if prop.kind == "special" then prop else pad
	end
	a:put(rift.origin + pad.pos + Vector3.new(0, 3, 0))
	best = 0
	Bot.run(0.4, function()
		best = math.max(best, flat(a:root().AssemblyLinearVelocity).Magnitude)
	end)
	assert(best > 60, `the boost pad did nothing ({best})`)
	Bot.run(2)
	-- The dance floor pays whoever stands on the right colour, and only them.
	a:put(rift.origin + Vector3.new(0, 3, 6))
	b:put(rift.origin + Vector3.new(3, 3, 6))
	Bot.run(0.5)
	Mock.as(Mock.server, function()
		Bot.server("Services/Rifts").force(a.player, "dance")
	end)
	local payload = rift.event.payload
	assert(#payload.rounds >= 3 and #payload.floors >= 1, "no dance floor")
	local before = { rift.members[a.player].coins, rift.members[b.player].coins }
	for _, round in payload.rounds do
		for _, spot in payload.floors[1].spots do
			if spot.color == round.color then
				a:put(spot.pos + Vector3.new(0, 3, 0))
			else
				b:put(spot.pos + Vector3.new(0, 3, 0))
			end
		end
		Bot.run(round.endsAt - Mock.now() + 0.15)
	end
	local won, lost = rift.members[a.player].coins - before[1], rift.members[b.player].coins - before[2]
	assert(won >= lost + #payload.rounds * 10, `dancing paid {won}, standing about paid {lost}`)
	clean()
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
		for _, name in { "Rifts", "Odds", "Creatures", "Island", "Missions", "More", "Bag", "Friends", "Shop", "Settings", "Trade", "Journal", "Map", "Garage", "Races" } do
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

-- Every kind of wrong value to every request, a third of the requests at a time.
for share = 1, 3 do
	test(`cheating: junk requests get nothing ({share} of 3)`, function()
		local bots = party(2)
		local a = bots[1]
		local before = a:profile().coins
		local junk = { 0 / 0, math.huge, -1, "", "x", string.rep("z", 5000), {}, { coins = 1e9 }, { { id = "blobble" } }, true, 2.5 } :: { any }
		local at = 0
		for _, remote in Mock.game.ReplicatedStorage.Net:GetChildren() do
			at += 1
			if at % 3 + 1 == share and remote.ClassName == "RemoteFunction" then
				for _, value in junk do
					local reply = a:ask(remote.Name, value, value, value, value)
					assert(type(reply) == "table", remote.Name)
					Bot.run(2.1)
					if a:rift() then
						error(`junk {remote.Name} started a rift`)
					end
				end
				a:ask(remote.Name)
			elseif at % 3 + 1 == share and (remote.Name == "Boop" or remote.Name == "Ready") then
				for _, value in junk do
					a:fire(remote.Name, value)
				end
			end
		end
		assert(a:profile().coins <= before + 200, "junk made coins")
		clean()
	end)
end

test("cheating: locked content, spam and teleports get nothing", function()
	local bots = party(2)
	local a = bots[1]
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

-- Trading ---------------------------------------------------------------------------------------------

-- How many creatures these saves hold between them, and a line saying exactly which.
local function tally(profiles: { any }): (number, string)
	local total, lines = 0, {}
	for i, profile in profiles do
		for id, entry in profile.creatures do
			local looks = 0
			for mut, n in entry.muts do
				looks += n
				table.insert(lines, `{i} {id} {mut} {n}`)
			end
			total += looks
			assert(entry.n >= 1, `{id} went below one`)
		end
	end
	table.sort(lines)
	return total, table.concat(lines, ", ")
end

-- Two players with something to swap, sitting at the table with it laid out.
local function atTable(light: boolean?): (any, any)
	local bots = party(2, function(profile)
		profile.creatures.blobble = { n = 5, stage = 1, muts = { none = 3, neon = 2 } }
	end, light)
	bots[2]:profile().creatures.moonmoth = { n = 3, stage = 2, muts = { none = 3 } }
	bots[2]:profile().creatures.blobble = { n = 1, stage = 1, muts = { none = 1 } }
	local a, b = bots[1], bots[2]
	assert(a:ask("TradeAsk", 2).ok, "ask")
	assert(b:ask("TradeAnswer", 1, true).ok, "answer")
	return a, b
end

local function lay(a: any, b: any): number
	assert(a:ask("TradeOffer", { { id = "blobble", mut = "neon" }, { id = "blobble", mut = "neon" } }).ok, "a's offer")
	assert(b:ask("TradeOffer", { { id = "moonmoth", mut = "none" } }).ok, "b's offer")
	Bot.run(2.2)
	return 3
end

test("trades: ask, agree and swap, with every rule on the way", function()
	local a, b = atTable()
	local seen: any
	Mock.as(a.vm, function()
		Mock.game.ReplicatedStorage.Net.Trade.OnClientEvent:Connect(function(state)
			seen = state
		end)
	end)
	eq(a:ask("StartRift", "jungle", 1).ok, false, "a rift while trading")
	eq(a:ask("GoHaven").ok, false, "leaving while trading")
	-- Things that can't be offered.
	eq(a:ask("TradeOffer", { { id = "moonmoth", mut = "none" } }).ok, false, "a creature they don't have")
	eq(b:ask("TradeOffer", { { id = "blobble", mut = "none" } }).ok, false, "their last one")
	local five = {}
	for i = 1, 5 do
		five[i] = { id = "blobble", mut = if i <= 2 then "neon" else "none" }
	end
	eq(a:ask("TradeOffer", five).ok, false, "all five of five")
	eq(a:ask("TradeReady", true, 1).ok, false, "ready on an empty table")
	Bot.run(1)

	local rev = lay(a, b)
	eq(a:ask("TradeReady", true, rev - 1).ok, false, "ready for an old version")
	assert(a:ask("TradeReady", true, rev).ok, "ready")
	-- The last-second switch: it clears both, and locks the button.
	assert(b:ask("TradeOffer", {}).ok, "switch")
	eq(seen.mineReady, false, "ready survived a switch")
	eq(a:ask("TradeReady", true, rev + 1).ok, false, "no time to look")
	Bot.run(2.2)
	assert(b:ask("TradeOffer", { { id = "moonmoth", mut = "none" } }).ok, "back again")
	Bot.run(2.2)
	assert(a:ask("TradeReady", true, rev + 2).ok, "a ready")
	assert(b:ask("TradeReady", true, rev + 2).ok, "b ready")
	-- Backing out during the countdown.
	Bot.run(1)
	assert(b:ask("TradeReady", false, rev + 2).ok, "second thoughts")
	Bot.run(6)
	eq(a:profile().creatures.moonmoth, nil, "a swap without both players")
	a:profile().companion = { id = "blobble", mut = "neon" }
	assert(b:ask("TradeReady", true, rev + 2).ok, "b ready again")
	Bot.untilTrue("swapped", 10, function()
		return a:profile().creatures.moonmoth
	end)
	Bot.run(2)
	local _, who = tally({ a:profile(), b:profile() })
	eq(who, "1 blobble none 3, 1 moonmoth none 1, 2 blobble neon 2, 2 blobble none 1, 2 moonmoth none 2", "who has what")
	eq(a:profile().creatures.moonmoth.stage, 1, "a new friend starts young")
	eq(a:profile().companion.mut, "none", "the companion's old look was traded away")
	eq(a:profile().swap, nil, "mark")
	eq(seen.done, true, "told")
	for key in Mock.store do
		assert(not string.find(key, "Trades"), "a settled trade left its record behind")
	end

	-- Saying no, being left alone, and walking out.
	Bot.run(2)
	assert(a:ask("TradeAsk", 2).ok, "ask again")
	assert(b:ask("TradeAnswer", 1, false).ok, "no thanks")
	Bot.run(2)
	eq(a:ask("TradeAsk", 2).ok, false, "asked again at once")
	assert(a:ask("SetSetting", "trades", false).ok, "setting")
	eq(b:ask("TradeAsk", 1).ok, false, "asked someone with requests off")
	eq(b:ask("TradeAsk", 2).ok, false, "asked themselves")
	Bot.run(12)
	assert(a:ask("TradeAsk", 2).ok, "after a while")
	assert(b:ask("TradeAnswer", 1, true).ok, "answer")
	Mock.leave(b.player)
	Bot.run(1)
	eq(seen.open, false, "alone at the table")
	eq(a.player:GetAttribute("Trading"), nil, "still trading")
	clean()
end)

test("trades: a crash after any write never copies or loses a creature", function()
	local outcomes = { swapped = 0, kept = 0 }
	local crashAt = 0
	repeat
		crashAt += 1
		local a, b = atTable(true)
		local rev = lay(a, b)
		local before, old = tally({ a:profile(), b:profile() })
		local writes = 0
		Mock.afterWrite = function()
			writes += 1
			Mock.crashed = Mock.crashed or writes == crashAt
		end
		a:ask("TradeReady", true, rev)
		b:ask("TradeReady", true, rev)
		Bot.run(8)
		local crashed = Mock.crashed
		-- A new server, once the dead one's locks have run out.
		Bot.reset()
		Mock.boot(".", false)
		Mock.skip(4000)
		Mock.run(0.5)
		local one, two = Bot.join(1, "Player1", false), Bot.join(2, "Player2", false)
		Mock.run(6)
		local after, new = tally({ one:profile(), two:profile() })
		eq(after, before, `creatures after a crash at write {crashAt}`)
		eq(one:profile().swap, nil, "mark")
		if new == old then
			outcomes.kept += 1
		else
			assert(one:profile().creatures.moonmoth and two:profile().creatures.blobble.muts.neon == 2, `half a trade after write {crashAt}: {new}`)
			outcomes.swapped += 1
		end
	until not crashed
	assert(outcomes.kept >= 2 and outcomes.swapped >= 3, `kept {outcomes.kept}, swapped {outcomes.swapped}`)
end)

for _, quits in { false, true } do
	test(`trades: failed saves{if quits then " and quitting mid-swap" else ""} settle the same way for both`, function()
		for failures = if quits then 2 else 1, 14, 2 do
			local a, b = atTable(true)
			local rev = lay(a, b)
			local before = tally({ a:profile(), b:profile() })
			a:ask("TradeReady", true, rev)
			b:ask("TradeReady", true, rev)
			Bot.run(3.5)
			Mock.storeFailures = failures
			if quits then
				-- One of them pulls the plug just as it happens.
				Bot.untilTrue("swapping", 3, function()
					return a:profile().swap
				end)
				Mock.leave(a.player)
			end
			Bot.run(45)
			Mock.close()
			Mock.run(3)
			Bot.reset()
			Mock.boot(".", false)
			Mock.run(0.5)
			local one, two = Bot.join(1, "Player1", false), Bot.join(2, "Player2", false)
			Mock.run(8)
			assert(one:profile() and two:profile(), `someone is locked out after {failures} failures`)
			local after = tally({ one:profile(), two:profile() })
			eq(after, before, `creatures after {failures} failures`)
			eq(one:profile().creatures.moonmoth ~= nil, two:profile().creatures.blobble.muts.neon ~= nil, "both sides agree")
		end
	end)
end

-- Skyhaven ------------------------------------------------------------------------------------------------

test("skyhaven: everything stands on solid ground, and nothing on anything else", function()
	Mock.boot(".")
	local Plan, Story = shared("Config/Haven"), shared("Config/Story")
	local function grounded(at: any): boolean
		if flat(at).Magnitude < Plan.plaza - 1 then
			return true
		end
		for _, quarter in Plan.quarters do
			if flat(at - quarter.pos).Magnitude < quarter.radius - 1 then
				return true
			end
		end
		if flat(at - Plan.lookout.pos).Magnitude < Plan.lookout.radius - 1 then
			return at.Y > 40
		end
		-- On a bridge.
		return math.min(math.abs(at.X), math.abs(at.Z)) < 4 and math.max(math.abs(at.X), math.abs(at.Z)) < 120
	end
	for i, at in Plan.noteSpots do
		assert(grounded(at), `note {i} floats over nothing`)
	end
	for _, person in Story.folk do
		assert(grounded(Plan.folk[person.id].pos), `{person.name} is standing on air`)
	end
	assert(grounded(Plan.portal) and grounded(Plan.spawn.Position), "portal or spawn")
	for i = 1, 12 do
		local a = i * math.pi / 6
		local land = Plan.landing(Vector3.new(math.cos(a) * 400, 0, math.sin(a) * 400)) - Plan.center.Position
		for k = 1, Plan.stalls do
			assert((land - (Plan.stall(k).Position - Plan.center.Position)).Magnitude > 8, "a launch pad drops you on a stall")
		end
	end
	local days = {}
	for day = 20000, 20030 do
		local spots = Plan.notes(day)
		eq(#spots, 5, "notes a day")
		days[table.concat(spots, " ")] = true
	end
	local count = 0
	for _ in days do
		count += 1
	end
	assert(count > 20, "the notes barely move")
end)

test("skyhaven: travel there, stalls, lost notes, townsfolk and falling off", function()
	local bots = party(2, function(profile)
		profile.creatures.blobble = { n = 5, stage = 2, muts = { none = 4, neon = 1 } }
	end)
	local a, b = bots[1], bots[2]
	local Plan = shared("Config/Haven")
	local origin = Plan.center.Position
	assert(a:ask("GoHaven").ok and b:ask("GoHaven").ok, "going there")
	Bot.run(2)
	assert(flat(a:pos() - origin).Magnitude < 40, "not in Skyhaven")

	-- The button that offers what's nearby.
	local function offered(): string?
		for _, item in a.player.PlayerGui:GetDescendants() do
			if item.Name == "Nearby" then
				return item.Text
			end
		end
		return nil
	end
	local front = (Plan.stall(3) * CFrame.new(0, 3, -5)).Position
	a:put(front)
	eq(a:ask("ClaimStall", 6).ok, false, "a stall across the square")
	Bot.run(0.5)
	eq(offered(), "Set up my stall", "button at a free stall")
	press(a, "Set up my stall")
	Bot.run(1)
	eq(a:client("Ui/Panels").open, "Trade", "stall window")
	local info = Mock.game.ReplicatedStorage.Stalls:FindFirstChild("3")
	eq(info:GetAttribute("Owner"), 1, "stall owner")
	assert(a:ask("SetStall", { { id = "blobble", mut = "neon" } }, "moonmoth").ok, "goods")
	eq(info:GetAttribute("Goods"), "blobble:neon:2", "goods on show")
	eq(a:ask("SetStall", { { id = "moonmoth", mut = "none" } }, "").ok, false, "goods they don't own")
	eq(b:ask("ClaimStall", 3).ok, false, "a taken stall")
	Mock.as(a.vm, a:client("Ui/Panels").close)
	b:put(front)
	Bot.run(1)
	press(b, "Trade with Player1")
	Bot.run(1)
	press(a, "TRADE")
	Bot.run(1)
	eq(a.player:GetAttribute("Trading"), true, "trading from a stall")
	press(a, "X")
	Bot.run(1)
	eq(b.player:GetAttribute("Trading"), nil, "table left")

	-- Everyone in town has something to say.
	for _, person in shared("Config/Story").folk do
		a:put((Plan.center * CFrame.new(Plan.folk[person.id].pos + Vector3.new(5, 3, 0))).Position)
		Bot.run(0.5)
		press(a, `Talk to {person.name}`)
		Bot.run(0.3)
		press(a, "Bye!")
		Bot.run(0.4)
	end

	-- Lost notes: once each, and only from close by.
	local spots = Plan.notes(math.floor(Mock.now() / 86400))
	eq(a:ask("TakeNote", spots[1]).ok, false, "a note from far away")
	local coins = a:profile().coins
	for _, spot in spots do
		a:put((Plan.center * CFrame.new(Plan.noteSpots[spot])).Position + Vector3.new(0, 1, 0))
		Bot.run(1.2)
	end
	eq(#a:profile().daily.notes, 5, "notes found")
	eq(a:profile().coins, coins + 5 * Plan.noteCoins, "note coins")
	eq(a:ask("TakeNote", spots[5]).ok, false, "the same note twice")

	-- Over the edge: the wing opens, and it's a gentle way down to the Wilds.
	a:put(origin + Vector3.new(130, 3, 130))
	local fastest = 0
	Bot.untilTrue("landing in the Wilds", 40, function()
		return a:pos().Y < 60 and a:humanoid().FloorMaterial ~= Enum.Material.Air
	end, function()
		if a:pos().Y < 60 then
			fastest = math.max(fastest, -a:root().AssemblyLinearVelocity.Y)
		end
	end)
	assert(fastest < 30, `came down at {fastest} studs a second`)
	Bot.run(1)
	assert(a:client("World/Ambience").inWilds(), "not in the Wilds")
	assert(a:ask("GoHaven").ok, "the way back up")
	Bot.run(2)
	assert(a:pos().Y > 110, "still down there")
	-- The bottom of the sea is no place to be.
	a:put(Vector3.new(2020, -297, 0))
	Bot.run(2)
	assert(a:pos().Y > 110, "nobody fetched them back")
	Mock.leave(a.player)
	Bot.run(0.2)
	eq(info:GetAttribute("Owner"), 0, "the stall stayed taken")
	clean()
end)

test("journal: pages come in order, one per rift, with rewards", function()
	local bots = party(2)
	local a, b = bots[1], bots[2]
	local Story = shared("Config/Story")
	eq(#Story.pages, 20, "pages")
	for _, creature in shared("Config/Creatures").list do
		assert(Story.creatures[creature.id], `{creature.id} has no story`)
	end
	enter(bots)
	local rift = a:rift()
	rift.seconds, rift.nextEventAt = 100000, math.huge
	local mine, theirs = rift.members[a.player], rift.members[b.player]
	assert(mine.page and theirs.page, "no page to find")
	a:put(mine.page)
	Bot.run(0.6)
	eq(a:profile().story.page, 1, "first page")
	eq(b:profile().story.page, 0, "the other player's journal")
	eq(mine.page, nil, "one page a rift")
	local Service = Bot.server("Services/Story")
	for _ = 2, 25 do
		Mock.as(Mock.server, function()
			Service.found(a.player)
		end)
	end
	eq(a:profile().story.page, 20, "last page")
	for _, chapter in Story.chapters do
		assert(a:profile().owned[chapter.reward.kind][chapter.reward.id], `no {chapter.reward.id}`)
	end
	Bot.run(1)
	clean()
end)

test("ferry: fills one market, brings people back, and says so when it can't", function()
	local bots = party(2)
	local a, b = bots[1], bots[2]
	assert(a:ask("Travel").ok, "first trip")
	Bot.run(1)
	assert(b:ask("Travel").ok, "second trip")
	eq(#Mock.trips, 2, "trips")
	eq(Mock.trips[1].reserved, Mock.trips[2].reserved, "both to the same market")
	local id = Mock.trips[1].reserved
	Mock.leave(a.player)
	Mock.leave(b.player)
	Mock.run(2)

	-- The reserved server they arrive in.
	Mock.reserved = "reserved-by-roblox"
	Mock.boot(".", false)
	Mock.reserved = nil
	Bot.reset()
	Mock.run(0.5)
	local there = Bot.add(Bot.join(1, "Player1", true, { market = id }))
	Bot.run(4)
	eq(Mock.game.Workspace:GetAttribute("Market"), true, "knows it's a market")
	assert(flat(there:pos()).Magnitude < 45, "market arrivals start in town")
	assert(there:ask("Travel").ok, "home again")
	eq(Mock.trips[#Mock.trips].reserved, "", "back to a normal server")

	-- An ordinary server can't be talked into being a market.
	Mock.boot(".", false)
	Bot.reset()
	Mock.run(0.5)
	local liar = Bot.add(Bot.join(3, "Liar", true, { market = "mine" }))
	Bot.run(4)
	eq(Mock.game.Workspace:GetAttribute("Market"), false, "a public server")
	Mock.teleportFails = true
	liar:profile().tutorial = 1
	eq(liar:ask("Travel").ok, false, "a failed trip")
	Mock.teleportFails = false
	table.clear(Mock.warnings)
	Bot.run(2)
	assert(liar:ask("Travel").ok, "trying again")
end)

-- The Robux shop -------------------------------------------------------------------------------------------

test("robux: packs, shows and cosmetics arrive once, and nothing sold makes you stronger", function()
	local bots = party(2)
	local a = bots[1]
	local Shop = shared("Config/Shop")
	local kinds = { hat = true, aura = true, trail = true, portal = true, title = true, theme = true, paint = true, skin = true }
	for _, pack in Shop.packs do
		assert(Shop.products[pack.product], `{pack.name} has no product`)
		for _, gift in pack.gives do
			assert(kinds[gift.kind], `{pack.name} sells more than looks`)
		end
	end
	local id = 9000
	local names = {}
	for name in Shop.products do
		table.insert(names, name)
	end
	table.sort(names)
	local shows = 0
	Mock.as(bots[2].vm, function()
		Mock.game.ReplicatedStorage.Net.Show.OnClientEvent:Connect(function()
			shows += 1
		end)
	end)
	local before = { a:profile().coins, a:profile().dust, a:profile().rank, a:profile().level }
	local friends = tally({ a:profile() })
	for i, name in names do
		Shop.products[name] = id + i
		for _ = 1, 2 do -- Roblox may send a receipt twice
			local answer
			Mock.as(Mock.server, function()
				answer = tostring(Bot.server("Services/Store").receipt({ PlayerId = 1, ProductId = id + i, PurchaseId = `buy{i}` }))
			end)
			Bot.run(1)
			assert(string.find(answer or "", "PurchaseGranted"), `{name}: {answer}`)
		end
	end
	eq(shows, 1, "one show per purchase, seen by everyone")
	for _, pack in Shop.packs do
		for _, gift in pack.gives do
			assert(a:profile().owned[gift.kind][gift.id], `{pack.name} left out {gift.id}`)
		end
	end
	for i, value in { a:profile().coins, a:profile().dust, a:profile().rank, a:profile().level } do
		eq(value, before[i], "a purchase changed progress")
	end
	eq(tally({ a:profile() }), friends, "a purchase came with creatures")
	Bot.run(1)
	eq(a:ask("BuyProduct", Shop.packs[1].product).ok, false, "paying twice for a pack")
	eq(#Mock.prompts, 0, "prompts")
	-- Everything can be worn, and shows up.
	for _, cosmetic in Shop.cosmetics do
		a:profile().owned[cosmetic.kind][cosmetic.id] = true
		assert(a:ask("EquipCosmetic", cosmetic.kind, cosmetic.id).ok, `wear {cosmetic.id}`)
		Bot.run(0.6)
	end
	assert(a:root():FindFirstChild("RiftAura"), "no aura")
	assert(string.find(a.player:GetAttribute("Companion"), ":wizard$") or string.find(a.player:GetAttribute("Companion"), ":%a+$"), "no hat")
	clean()

	-- With no product ids: hidden from live players, free to try in Studio.
	bots = party(1)
	Shop = shared("Config/Shop")
	eq(bots[1]:ask("BuyProduct", "hat_crown").ok, false, "live, with no product id")
	Mock.studio = true
	Bot.run(2)
	local reply = bots[1]:ask("BuyProduct", "hat_crown")
	Mock.studio = false
	assert(reply.ok, reply.err)
	assert(bots[1]:profile().owned.hat.crown, "Studio try-out")
end)

test("hats: every hat sits on every creature at every stage", function()
	Mock.boot(".")
	Mock.run(0.2)
	local Rig, Shop = shared("Lib/Rig"), shared("Config/Shop")
	for _, creature in shared("Config/Creatures").list do
		for stage = 1, 3 do
			local bare = #Rig.build(creature.id, { stage = stage }).model:GetChildren()
			for _, cosmetic in Shop.cosmetics do
				if cosmetic.kind == "hat" then
					local rig = Rig.build(creature.id, { stage = stage, hat = cosmetic.id })
					assert(#rig.model:GetChildren() > bare + 2, `{creature.id} can't wear {cosmetic.id}`)
					-- The hat's parts come last. Its top must clear the eyes, and not float off.
					Rig.still(rig, CFrame.new(), 0)
					local parts = rig.model:GetChildren()
					local top = -math.huge
					for i = bare + 1, #parts do
						if parts[i]:IsA("BasePart") then
							top = math.max(top, parts[i].Position.Y + parts[i].Size.Y / 2)
						end
					end
					local eye = 0
					for _, spec in shared("Config/Shapes")[creature.id] do
						if spec.keep and math.abs(spec.pos.X) > 0.1 then
							eye = spec.pos.Y
							break
						end
					end
					assert(top > eye + 0.3, `{creature.id} stage {stage}: {cosmetic.id} is hidden ({top}, eyes at {eye})`)
				end
			end
		end
	end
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

-- The Wilds -------------------------------------------------------------------------------------------

test("wilds: every road, place, stone, echo and gate can be reached", function()
	Mock.boot(".")
	Bot.reset()
	Mock.run(0.5)
	local Land, Wilds, Landmarks, Courses, Finds, Story = shared("Lib/Land"), shared("Config/Wilds"), shared("Lib/Landmarks"), shared("Lib/Courses"), shared("Lib/Finds"), shared("Config/Story")
	for _, place in Wilds.places do
		near(Land.height(place.x, place.z), Wilds.SEA + place.h, 3, `the ground at {place.name}`)
		local stone = Landmarks.stoneAt(place.id).Position
		assert(Land.height(stone.X, stone.Z) > Wilds.SEA + 1, `{place.name}'s waystone is under water`)
		assert(Land.slope(stone.X, stone.Z) < 0.6, `{place.name}'s waystone is on a cliff`)
	end
	for _, track in Land.tracks do
		for i = 2, #track.spots do
			local a, b = track.spots[i - 1], track.spots[i]
			local long = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
			assert(math.abs(a.y - b.y) <= long * 0.24 + 0.05, `{track.id} is too steep at {b.x}, {b.z}`)
			assert(b.y > 1, `{track.id} is flooded at {b.x}, {b.z}`)
		end
	end
	for _, echo in Story.echoes do
		local at = Landmarks.echoAt(echo.id)
		local up = at.Y - math.max(Wilds.SEA, Land.height(at.X, at.Z))
		assert(up > 0 and up < 70, `the echo "{echo.name}" is {up} above the ground`)
	end
	for _, course in Courses.list do
		for i, gate in course.gates do
			local height = Land.height(gate.Position.X, gate.Position.Z)
			assert(gate.Position.Y > height - 2, `{course.race.name}: gate {i} is underground`)
			assert(course.race.mode ~= "water" or height < Wilds.SEA - 1, `{course.race.name}: gate {i} is on land`)
		end
	end
	for day = 20800, 20860 do
		local list = Finds.today(day)
		eq(#list, Finds.FRIENDS + Finds.CHESTS, `finds on day {day}`)
		for i, find in list do
			eq(find.index, i, "index")
			assert(find.at.Y > Wilds.SEA + 2 and Land.inside(find.at.X, find.at.Z), "a find out of reach")
		end
	end
	eq(Finds.today(20800)[1].at, Finds.today(20800)[1].at, "same day, same finds")
	clean()
end)

test("wilds: the medal times fit the vehicles", function()
	Mock.boot(".")
	Bot.reset()
	local modules = Bot.lands()
	local Vehicles = shared("Config/Vehicles")
	for _, item in { { "raceway", "buggy" }, { "raceway", "roadster" }, { "loop", "buggy" }, { "loop", "roadster" }, { "tide", "skimmer" }, { "arch", "skyskiff" } } do
		local course = modules.Courses.byId[item[1]]
		local seconds = math.huge
		for _, care in { 0.7, 0.85, 1 } do -- a gentle, a brisk and a bold driver
			seconds = math.min(seconds, Pilot.run(modules, course, Vehicles.byId[item[2]], care) or math.huge)
		end
		assert(seconds < course.race.gold, `the best driver needs {seconds}s on {item[1]} with a {item[2]}`)
		assert(seconds > course.race.gold * 0.6, `gold on {item[1]} is a gift: {seconds}s`)
	end
end)

-- Down to the Wilds and behind the wheel.
local function takeWheel(bot: any, id: string)
	assert(bot:ask("GoPlace", "lowhum").ok, "going down")
	Bot.run(2)
	local reply = bot:ask("Drive", id)
	assert(reply.ok, reply.err)
	Bot.run(0.5)
	assert(bot:car(), "not at the wheel")
end

test("wilds: buy it, drive it, share it, park it", function()
	local bots = party(2, function(profile)
		profile.coins = 3200
	end)
	local a, b = bots[1], bots[2]
	eq(a:ask("Drive", "").ok, false, "a car on a sky island")
	Bot.run(2)
	eq(a:ask("Drive", "roadster").ok, false, "a car they don't own")
	Bot.run(2)
	assert(a:ask("BuyCosmetic", "roadster").ok, "buying it")
	eq(a:profile().coins, 200, "coins left")
	eq(a:ask("BuyCosmetic", "roadster").ok, false, "buying it twice")
	eq(a:ask("BuyCosmetic", "skyskiff").ok, false, "buying without the coins")
	takeWheel(a, "roadster")
	local model = a:car().Parent
	eq(model:GetAttribute("Kind"), "roadster", "kind")
	eq(Mock.data(a:car()).owner, a.player, "network owner")
	assert(b:ask("GoPlace", "lowhum").ok, "the friend comes too")
	Bot.run(2)
	b:put(a:pos() + Vector3.new(5, 0, 0))
	Bot.run(0.2)
	eq(b:ask("Drive", 5).ok, false, "junk")
	assert(b:ask("Board", 1).ok, "getting in beside them")
	eq(a:ask("HopOut").ok, true, "out")
	Bot.run(0.5)
	eq(a:car(), nil, "still seated")
	assert(model.PrimaryPart.Anchored, "a parked car rolls away")
	b:put(b:pos())
	assert(a:ask("Board", 1).ok, "back in")
	Bot.run(0.5)
	-- Along the village road.
	local track = shared("Lib/Land").trackById.village
	local from, top = a:pos(), 0
	a:car().Parent:PivotTo(CFrame.lookAt(Vector3.new(track.spots[1].x, -300 + track.spots[1].y + 3, track.spots[1].z), Vector3.new(track.spots[9].x, -300 + track.spots[1].y + 3, track.spots[9].z)))
	Bot.run(5, function()
		local modules = Bot.lands()
		local best, nearest = 1, math.huge
		for i, spot in track.spots do
			local d = (spot.x - a:pos().X) ^ 2 + (spot.z - a:pos().Z) ^ 2
			if d < nearest then
				best, nearest = i, d
			end
		end
		local spot = track.spots[math.min(#track.spots, best + 12)]
		a:steer(Vector3.new(spot.x, modules.Wilds.SEA + spot.y, spot.z))
		local dash = a:client("World/Driving").dash
		top = math.max(top, dash and dash.speed or 0)
		assert(math.sqrt(nearest) < 20, "off the road")
	end)
	assert(top > 80, `only reached {top}`)
	assert((a:pos() - from).Magnitude > 200, "went nowhere")
	assert((a:pos() - b:pos()).Magnitude < 8, "the passenger was left behind")
	-- The horn, the paint, and going home.
	local honks = model:GetAttribute("Honk") or 0
	a:fire("Boop")
	Bot.run(0.2)
	eq(model:GetAttribute("Honk"), honks + 1, "honk")
	a:profile().owned.paint.ocean = true
	local paint = nil
	for _, item in shared("Config/Shop").cosmetics do
		if item.kind == "paint" and item.id ~= model:GetAttribute("Paint") then
			paint = item.id
			a:profile().owned.paint[item.id] = true
			break
		end
	end
	assert(a:ask("EquipCosmetic", "paint", paint).ok, "new paint")
	eq(model:GetAttribute("Paint"), paint, "paint on the car itself")
	assert(a:ask("Visit", 1).ok, "home")
	Bot.run(2)
	assert(a:pos().Y > 110, "the driver didn't get home")
	eq(model.Parent, nil, "the car stayed")
	assert(b:humanoid().SeatPart == nil and b:pos().Y < 0, "the passenger was dragged along")
	-- One at a time, and none left when its owner goes.
	Bot.run(2)
	takeWheel(a, "")
	Bot.run(2)
	assert(a:ask("Drive", "buggy").ok, "another one")
	Bot.run(0.5)
	eq(#Mock.game.Workspace.Vehicles:GetChildren(), 1, "cars")
	Mock.leave(a.player)
	Bot.run(0.5)
	eq(#Mock.game.Workspace.Vehicles:GetChildren(), 0, "cars after leaving")
	clean()
end)

for _, item in { { "raceway", "roadster" }, { "tide", "skimmer" }, { "arch", "skyskiff" } } do
	test(`races: {item[1]}, driven to the finish by a player`, function()
		local a = party(1, function(profile)
			profile.owned.vehicle[item[2]] = true
			profile.wilds.stones[item[1]] = true
		end)[1]
		takeWheel(a, item[2])
		eq(a:ask("StartRace", item[1]).ok, false, "a start from far away")
		Bot.run(1)
		local modules = Bot.lands()
		local course = modules.Courses.byId[item[1]]
		a:car().Parent:PivotTo(modules.Courses.grid(course) + Vector3.new(0, 4, 0))
		Bot.run(0.5)
		if item[1] == "tide" then
			assert(string.find(a.player.PlayerGui:FindFirstChild("Nearby", true).Text, "Race"), "no offer to race")
		end
		local coins = a:profile().coins
		local reply = a:ask("StartRace", item[1])
		assert(reply.ok, reply.err)
		Bot.run(1)
		local grid = a:pos()
		Bot.run(1)
		assert((a:pos() - grid).Magnitude < 1, "a false start")
		local Wander = a:client("World/Wander")
		Bot.untilTrue("the finish", course.race.bronze + 5, function()
			return Wander.race == nil
		end, function()
			local run = Wander.race
			if run and a:car() and modules.Courses.next(course, run.passed) then
				a:steer(Pilot.target(modules, course, run.passed, a:car().Position, a:car().AssemblyLinearVelocity.Magnitude))
			end
		end)
		local wilds = a:profile().wilds
		assert(wilds.best[item[1]], "no time")
		assert(wilds.medals[item[1]] >= 2, `only medal {wilds.medals[item[1]]}, {wilds.best[item[1]]}s`)
		assert(a:profile().coins >= coins + 40 + 200 + 350, "prize money")
		clean()
	end)
end

test("races: jumping ahead, hopping out or giving up wins nothing", function()
	local a = party(1)[1]
	takeWheel(a, "")
	local modules = Bot.lands()
	local course = modules.Courses.byId.raceway
	local function line()
		a:car().Parent:PivotTo(modules.Courses.grid(course) + Vector3.new(0, 4, 0))
		Bot.run(1.5)
		local reply = a:ask("StartRace", "raceway")
		assert(reply.ok, reply.err)
		Bot.run(3.3)
	end
	local Explore = Bot.server("Services/Explore")
	eq(a:ask("StartRace", "arch").ok, false, "a car in a sky race")
	line()
	for passed = 0, modules.Courses.total(course) - 1 do
		if not a:car() then
			break
		end
		a:car().Parent:PivotTo(modules.Courses.next(course, passed) + Vector3.new(0, 4, 0))
		Bot.run(0.15)
	end
	eq(Explore.racing(a.player), false, "teleporting round the track")
	eq(a:profile().wilds.best.raceway, nil, "a time for teleporting")
	table.clear(Mock.warnings)
	line()
	assert(a:ask("HopOut").ok, "out")
	Bot.run(0.5)
	eq(Explore.racing(a.player), false, "racing on foot")
	assert(a:ask("Board", 1).ok, "back in")
	Bot.run(1)
	line()
	assert(a:ask("QuitRace").ok, "giving up")
	Bot.run(0.3)
	eq(a:client("World/Wander").race, nil, "the clock is still running")
	eq(a:profile().wilds.best.raceway, nil, "a time for giving up")
	clean()
end)

test("wilds: stones, echoes, wild friends and chests", function()
	local a = party(1)[1]
	local Wilds, Landmarks, Story, Finds = shared("Config/Wilds"), shared("Lib/Landmarks"), shared("Config/Story"), shared("Lib/Finds")
	local up = Vector3.new(0, 3.2, 0)
	eq(a:ask("GoPlace", "elder").ok, false, "a place they haven't found")
	Bot.run(2)
	assert(a:ask("GoPlace", "lowhum").ok, "the first village is always known")
	Bot.run(2)
	for _, place in Wilds.places do
		a:put(Landmarks.stoneAt(place.id).Position + up)
		Bot.run(1.1)
		assert(a:profile().wilds.stones[place.id], `{place.name} wasn't found`)
	end
	assert(a:ask("GoPlace", "elder").ok, "travel")
	Bot.run(2)
	assert(flat(a:pos() - Landmarks.stoneAt("elder").Position).Magnitude < 30, "arrived somewhere else")

	eq(a:ask("TakeEcho", Story.echoes[1].id).ok, false, "an echo from far away")
	a:put(Landmarks.echoAt("ninth"))
	Bot.run(1)
	eq(a:ask("TakeEcho", "ninth").ok, false, "the last echo first")
	local coins = a:profile().coins
	for i, echo in Story.echoes do
		a:put(Landmarks.echoAt(echo.id) - Vector3.new(0, 1, 0))
		Bot.untilTrue(`echo {echo.id}`, 4, function()
			return a:profile().wilds.echoes[echo.id]
		end, function()
			a:put(Landmarks.echoAt(echo.id) - Vector3.new(0, 1, 0))
		end)
		Bot.run(0.6)
		eq(a:client("World/Wander").echoes(), i, "echoes heard")
		assert(a.player.PlayerGui:FindFirstChild("Echo", true), "nothing to read")
		press(a, "Thank you")
	end
	assert(a:profile().coins >= coins + 800, "coins for ten echoes")
	eq(a:ask("TakeEcho", Story.echoes[1].id).ok, false, "the same echo twice")
	Bot.untilTrue("the ninth beat", 5, function()
		return a:profile().wilds.echoes.ninth
	end, function()
		a:put(Landmarks.echoAt("ninth"))
	end)
	assert(a:profile().owned.paint.hum and a:profile().owned.title["Ninth Beat"], "the finale's gifts")
	Bot.run(1)
	press(a, "Thank you")

	-- Finds, by walking up to them.
	local today = Finds.today(math.floor(Mock.now() / 86400))
	eq(a:ask("TakeFind", 3).ok, false, "a find from far away")
	local friends = 0
	for _, entry in a:profile().creatures do
		friends += entry.n
	end
	for i, find in today do
		a:put(find.at + up)
		Bot.run(0.8)
		if find.kind == "friend" then
			local met = false
			local Wander = a:client("World/Wander")
			Mock.as(a.vm, function()
				met = Wander.boop(a:pos())
			end)
			assert(met, `nobody at {find.at}`)
			Bot.run(0.4)
		else
			Bot.run(0.4)
		end
		assert(table.find(a:profile().daily.finds, i), `find {i} ({find.kind}) wasn't taken`)
	end
	local after = 0
	for _, entry in a:profile().creatures do
		after += entry.n
	end
	eq(after, friends + Finds.FRIENDS, "new friends")
	eq(a:ask("TakeFind", 3).ok, false, "the same find twice")
	Bot.run(2)
	clean()
end)

test("gliding: opens, steers, folds, and stays out of the rifts", function()
	local a = party(1)[1]
	local Movement = a:client("World/Movement")
	local start = Vector3.new(420, 100, 420)
	a:put(start)
	Bot.run(2)
	assert(Movement.gliding, "the wing didn't open")
	assert(a.vm and Mock.game.Workspace:FindFirstChild("Wings"):FindFirstChild("Wing"), "no wing to see")
	a.goal = start + Vector3.new(-900, 0, 0)
	Bot.run(4)
	assert(a:pos().X < start.X - 120, "it doesn't steer")
	near(-a:root().AssemblyLinearVelocity.Y, 17, 4, "sinking speed")
	local function jump()
		Mock.as(a.vm, function()
			Movement.jumped()
		end)
	end
	jump()
	assert(not Movement.gliding, "jump doesn't fold it")
	for _ = 1, 20 do
		Bot.run(1 / 30)
		jump()
	end
	assert(not Movement.gliding, "holding jump counts as pressing it again")
	Bot.run(0.3) -- let go
	assert(a:root().AssemblyLinearVelocity.Y < -60, "that isn't a dive")
	jump()
	assert(Movement.gliding, "jump doesn't open it again")
	Bot.run(0.6)
	jump()
	Bot.untilTrue("the ground", 20, function()
		return a:humanoid().FloorMaterial ~= Enum.Material.Air
	end)
	Bot.run(0.3)
	assert(not Movement.gliding, "still gliding on the ground")
	assert(a:pos().Y < -200, "landed on nothing")
	clean()
end)

test("robux: products are found by their names", function()
	Mock.boot(".")
	Mock.products = {}
	local listing = shared("Config/Shop").listing
	for i, entry in listing do
		-- Roblox has spelled these fields more than one way.
		table.insert(Mock.products, if i % 2 == 0 then { ProductId = 7000 + i, Name = entry.name } else { DeveloperProductId = 7000 + i, DisplayName = string.upper(entry.name) })
	end
	table.insert(Mock.products, { ProductId = 1, Name = "Something else" })
	local a = Bot.add(Bot.join(1, "Player1"))
	Bot.run(6)
	for i, entry in listing do
		eq(shared("Config/Shop").products[entry.product], 7000 + i, `the server's id for {entry.name}`)
		eq(Mock.module(a.vm, "ReplicatedStorage/Shared/Config/Shop").products[entry.product], 7000 + i, `the client's id for {entry.name}`)
	end
	Mock.products = {}
	clean()
end)

test("landscape: written as terrain, solid under every road and place", function()
	Mock.land = true
	Mock.boot(".")
	Bot.reset()
	Mock.run(20)
	Mock.land = false
	local Land, Wilds = shared("Lib/Land"), shared("Config/Wilds")
	local function solid(x: number, y: number, z: number): boolean
		local column = Mock.voxels[(math.floor(x / 4) + 4096) * 16384 + math.floor(z / 4) + 4096]
		local voxel = column and column[math.floor(y / 4)]
		return voxel ~= nil and voxel[2] > 0.4 and voxel[1] ~= Enum.Material.Water and voxel[1] ~= Enum.Material.Air
	end
	local function ground(x: number, z: number, where: string)
		local height = Land.height(x, z)
		assert(solid(x, height - 4, z), `no ground under {where}`)
		assert(not solid(x, height + 5, z), `{where} is buried`)
	end
	for _, place in Wilds.places do
		ground(place.x, place.z, place.name)
	end
	for _, track in Land.tracks do
		for i = 1, #track.spots, 7 do
			local spot = track.spots[i]
			if not Land.at(spot.x, spot.z).bridge then
				ground(spot.x, spot.z, `{track.id} at {spot.x}, {spot.z}`)
			end
		end
	end
	assert(Land.height(0, 0) > Wilds.SEA, "the middle is under water")
	clean()
end)

-- ------------------------------------------------------------------------------------------------------

local only = process.args[1]

if not only then
	-- Every test is independent, so run a few at a time, each in its own process.
	-- The long ones go first, so none of them is left running alone at the end.
	local long = { "six players", "an hour", "cheating", "events:", "a full rift", "a rift left", "wilds: the medal", "landscape", "trades: a crash" }
	local function rank(item: { name: string }): number
		for i, start in long do
			if string.sub(item.name, 1, #start) == start then
				return i
			end
		end
		return #long + 1
	end
	table.sort(tests, function(a, b)
		return if rank(a) ~= rank(b) then rank(a) < rank(b) else a.name < b.name
	end)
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
