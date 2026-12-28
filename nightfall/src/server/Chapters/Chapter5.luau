--!strict
-- THE SOURCE. What's under the station remembers the station. Nearly.
-- Three rooms to look at hard, and two ways on, one of them beautifully lit.

local World = script.Parent.Parent.World
local Build = require(World.Build)
local Anomalies = require(World.Anomalies)

local rgb = Color3.fromRGB

local Chapter = {}

local ROOMS = { "memory1", "memory2", "memory3" }

function Chapter.build(parent: Instance, origin: Vector3, _run: any): any
	local b = Build.new(parent, origin, "Source")
	b.bed = "source"
	b:room("landing", -8, 60, 16, 14, "deep", { h = 14, name = "317 Metres" })
	b:room("passage", -5, 30, 10, 29, "deep", { h = 12, name = "" })
	b:room("cavern", -30, -30, 60, 59, "deep", { h = 26, name = "" })
	b:room("memory1", -57, 4, 26, 22, "office", { name = "Staff Room?" })
	b:room("memory2", 31, 2, 26, 22, "lab", { name = "Recording Lab?" })
	b:room("memory3", -57, -28, 26, 22, "lobby", { h = 12, name = "Reception?" })
	b:room("lit", -20, -62, 12, 31, "deep", { h = 11, name = "" })
	b:room("dark", 8, -62, 12, 31, "deep", { h = 11, name = "" })
	b:room("source", -30, -118, 60, 55, "deep", { h = 34, name = "" })

	b:door("landing", "landing", "passage", 0, "open", { w = 6, frame = "rust" })
	b:door("passage", "passage", "cavern", 0, "open", { w = 7, h = 9, frame = "rust" })
	b:door("memory1", "cavern", "memory1", 15, "office")
	b:door("memory2", "cavern", "memory2", 13, "lab")
	b:door("memory3", "cavern", "memory3", -17, "wood")
	b:door("lit", "cavern", "lit", -14, "open", { w = 8, h = 9, frame = "rust" })
	b:door("dark", "cavern", "dark", 14, "open", { w = 8, h = 9, frame = "rust" })
	b:door("source", "dark", "source", 14, "open", { w = 8, h = 9, frame = "rust" })

	b:put("lift", "landing", 8, 12.6, 180)
	-- The rock hasn't decided to be a doorway yet.
	b.stones = {}
	for _, x in { -14, 14 } do
		local stone = b:part(b.rooms.cavern.model, Vector3.new(10, 12, 3), CFrame.new(origin + Vector3.new(x, 5.4, -30.4)), rgb(22, 24, 30), Enum.Material.Basalt, true)
		stone.Name = "Stone"
		table.insert(b.stones, stone)
	end

	local cavern = b.rooms.cavern.model
	local water = b:part(cavern, Vector3.new(60, 0.5, 59), CFrame.new(b.rooms.cavern.center + Vector3.new(0, 0.12, 0)), rgb(4, 5, 8), Enum.Material.Glass)
	water.Reflectance = 0.35
	water.Transparency = 0.08
	water.CastShadow = false
	-- Bits of upstairs, half remembered, standing in the water.
	b:put("desk", "cavern", 22, 20, 40, {})
	b:put("chair", "cavern", 38, 34, 200, {})
	b:put("gurney", "cavern", 44, 18, 70, {})
	b:put("reception", "cavern", 20, 42, 150, {})
	b:put("cabinet", "cavern", 30, 26, 10, { n = 2 })
	-- Something runs through the rock down here, and gives off a little light.
	local function seam(room: string, x: number, z: number, y: number, turn: number, bright: number)
		local at = b:at(room, x, z, turn, y)
		local seed = Random.new(math.floor(x * 13 + z * 7 + y))
		for i = 1, 5 do
			local long = seed:NextNumber(1.6, 3.6)
			local lean = seed:NextNumber(-0.7, 0.7)
			local bit = b:part(b.rooms[room].model, Vector3.new(0.14, long, 0.3), at * CFrame.new(math.sin(i) * 0.5, long / 2, 0) * CFrame.Angles(0, 0, lean), rgb(96, 150, 190), Enum.Material.Neon)
			bit.CastShadow = false
			if i == 3 then
				local light = Instance.new("PointLight")
				light.Color, light.Range, light.Brightness, light.Shadows = rgb(110, 164, 210), 30, bright, false
				light.Parent = bit
			end
			at = at * CFrame.new(-math.sin(lean) * long, long * math.cos(lean), 0)
		end
	end
	seam("cavern", 0.2, 30, 1, 90, 0.9)
	seam("cavern", 59.8, 24, 2, -90, 0.9)
	seam("cavern", 30, 0.2, 7, 0, 0.8)
	seam("dark", 0.2, 14, 1, 90, 0.35)
	seam("source", 0.2, 26, 2, 90, 0.9)
	seam("source", 59.8, 30, 4, -90, 0.9)
	seam("source", 14, 0.2, 5, 0, 0.9)
	seam("source", 47, 0.2, 2, 0, 0.9)
	b:put("clock", "cavern", 0, 0, 0, { at = CFrame.new(origin + Vector3.new(0, 9, 2)) * CFrame.Angles(0.2, 0.3, 0.1) })
	for i = 0, 4 do
		local at = CFrame.new(origin + Vector3.new(-18 + i * 9, 0, -16 + (i % 2) * 8))
		b:part(cavern, Vector3.new(4, 0.2, 7), at * CFrame.new(0, 10 + i, 0) * CFrame.Angles(0.3 * i, i, 0.2), rgb(86, 62, 44), Enum.Material.Wood)
	end

	-- Memory 1: where they had tea.
	b:put("counter", "memory1", 8, 1.5, 0, { w = 12, sink = 2 })
	b:put("fridge", "memory1", 17, 1.6, 0)
	b:put("table", "memory1", 8, 11, 0, { w = 8, d = 4, meal = true })
	b:put("table", "memory1", 19, 13, 0, { w = 8, d = 4, meal = true })
	for i, p in { { 6, 8.2, 0 }, { 10, 8.2, 0 }, { 6, 13.8, 180 }, { 10, 13.8, 180 }, { 17, 10.2, 0 }, { 21, 10.2, 0 }, { 17, 15.8, 180 } } do
		b:put("chair", "memory1", p[1], p[2], p[3] + i, { loose = true })
	end
	b:put("plant", "memory1", 2, 20, 0, { loose = true })
	b:put("plant", "memory1", 24, 2, 0, { loose = true })
	-- Memory 2: the lab.
	b:put("counter", "memory2", 9, 1.5, 0, { w = 12, glass = true })
	b:put("server", "memory2", 24, 8, -90, { reels = true })
	b:put("server", "memory2", 24, 13, -90)
	b:put("table", "memory2", 12, 11, 0, { w = 9, d = 4, steel = true })
	b:put("gurney", "memory2", 6, 17, 80, { loose = true })
	b:put("drip", "memory2", 11, 17.6, 0, { loose = true })
	b:put("swivel", "memory2", 12, 8, 0, { loose = true })
	b:put("swivel", "memory2", 15, 14.2, 180, { loose = true })
	b:put("trolley", "memory2", 19, 18, 10, { loose = true })
	-- Memory 3: the way in.
	b:put("reception", "memory3", 12, 6, 0)
	b:put("swivel", "memory3", 12, 2.4, 180, { loose = true })
	b:put("bench", "memory3", 4, 20.4, 180, { w = 6 })
	b:put("chair", "memory3", 17, 15, 150, { loose = true })
	b:put("chair", "memory3", 20, 15, 210, { loose = true })
	b:put("plant", "memory3", 2, 2, 0, { loose = true })
	b:put("plant", "memory3", 24, 20, 0, { loose = true })
	b:put("plant", "memory3", 24, 2, 0, { loose = true })

	-- The lit way: lamps on poles, one after another, so considerate.
	for i = 0, 4 do
		local at = b:at("lit", if i % 2 == 0 then 2.4 else 9.6, 27 - i * 6, 0)
		b:part(b.rooms.lit.model, Vector3.new(0.3, 7, 0.3), at * CFrame.new(0, 3.5, 0), rgb(60, 56, 50), Enum.Material.Metal)
		b:lamp("lit", if i % 2 == 0 then 2.4 else 9.6, 27 - i * 6, "cage", "lit", "off", { y = 7.6, bright = 2, range = 24 })
	end

	-- Everyone it kept, listening.
	local floor = b.rooms.source.model
	local pool = b:part(floor, Vector3.new(0.4, 26, 26), CFrame.new(b.rooms.source.center + Vector3.new(0, 0.25, -8)) * CFrame.Angles(0, 0, math.pi / 2), rgb(0, 0, 0), Enum.Material.Glass)
	pool.Shape = Enum.PartType.Cylinder
	pool.Reflectance = 0.5
	pool.Name = "Pool"
	b.pool = pool
	-- What it keeps, going down. One thread for each of them.
	local heart = CFrame.new(b.rooms.source.center + Vector3.new(0, 0.5, -8))
	for i = 1, 41 do
		local a, r = i * 2.4, 0.9 * math.sqrt(i)
		local thread = b:part(floor, Vector3.new(0.05, 32, 0.05), heart * CFrame.new(math.cos(a) * r, 16, math.sin(a) * r), rgb(150, 196, 226), Enum.Material.Neon)
		thread.Transparency = 0.45
		thread.CastShadow = false
	end
	for i = 1, 4 do
		local ring = b:part(floor, Vector3.new(0.02, i * 6, i * 6), heart * CFrame.new(0, -0.03 - i * 0.005, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(120, 176, 214), Enum.Material.Neon)
		ring.Shape = Enum.PartType.Cylinder
		ring.Transparency = 0.86
		ring.CastShadow = false
	end
	local well = b:part(floor, Vector3.new(1, 1, 1), heart * CFrame.new(0, 3, 0), rgb(0, 0, 0))
	well.Transparency = 1
	local shine = Instance.new("PointLight")
	shine.Color, shine.Range, shine.Brightness, shine.Shadows = rgb(130, 184, 224), 44, 2.2, true
	shine.Parent = well
	for i = 0, 40 do
		local a = i / 41 * math.pi * 2
		local ring = 16.5 + (i % 2) * 3
		local at = b.rooms.source.center + Vector3.new(math.cos(a) * ring, 0, -8 + math.sin(a) * ring)
		if math.sin(a) < 0.93 then -- a gap to walk in by
			b:put("kept", "source", 0, 0, 0, { at = CFrame.lookAt(at, b.rooms.source.center + Vector3.new(0, 0, -8)) })
		end
	end
	b:use("listen", CFrame.new(b.rooms.source.center + Vector3.new(0, 3, 4.6)), "Listen", { hold = 2, reach = 10, off = true })

	b:lampGrid("landing", 1, 1, "cage", "landing", { "on" })
	b:lamp("passage", 5, 8, "cage", "landing", "flicker", { y = 9 })
	b:lamp("cavern", 30, 30, "cold", "cavern", "on", { y = 22, range = 60, bright = 0.9 })
	b:lamp("cavern", 4, 14, "cage", "cavern", "on", { y = 10 })
	b:lamp("cavern", 56, 43, "cage", "cavern", "on", { y = 10 })
	b:lamp("cavern", 4, 45, "cage", "cavern", "on", { y = 10 })
	b:lampGrid("memory1", 2, 1, "warm", "memory1", { "on" })
	b:lampGrid("memory2", 2, 1, "tube", "memory2", { "on" })
	b:lampGrid("memory3", 2, 1, "warm", "memory3", { "on" })
	b:lamp("source", 30, 20, "cold", "source", "on", { y = 28, range = 60, bright = 1.1 })

	for _, p in { { "cavern", 30, 4, 0 }, { "cavern", 55, 6, -90 }, { "cavern", 5, 30, 90 }, { "cavern", 54, 54, -90 }, { "passage", 5, 27, 180 } } do
		b:spot("watch", p[1], p[2], p[3], p[4])
	end
	for _, p in
		{ { "cavern", 44, 5, 0 }, { "cavern", 30, 14, 0 }, { "cavern", 50, 30, -90 }, { "cavern", 10, 36, 90 }, { "memory1", 22, 18, -90 }, { "memory2", 4, 6, 90 }, { "memory3", 22, 10, -90 } }
	do
		b:spot("friend", p[1], p[2], p[3], p[4])
	end
	for _, p in { { "cavern", 8, 8 }, { "cavern", 52, 52 }, { "cavern", 52, 10 } } do
		b:spot("silent", p[1], p[2], p[3])
	end

	b:evidence("minutes", b:at("cavern", 22, 20, 40, 3.02))
	b:evidence("okafor2", b:at("cavern", 30.4, 26, 10, 4.7))
	b:evidence("voss3", b:at("memory2", 12, 11, 0, 2.95))
	b:evidence("friend1", b:at("landing", 3, 5, 0, 1.4))
	b:put("crate", "landing", 3, 5, 20, { s = 1.4 })
	b:evidence("wren", b:at("dark", 6, 14, 0, 1.3))
	b:put("crate", "dark", 6, 14, 10, { s = 1.3 })
	b:evidence("core5", b:at("memory1", 5, 1.4, 0, 3.12))
	b:evidence("markA", b:onWall("dark", "w", 9, 5, 2.6))
	b.start = b:at("landing", 8, 7, 0)
	return b:finish()
end

-- Some things in a room are wrong. Everything can be pointed at; only the wrong ones count.
function Chapter.puzzle(run: any, level: any, id: string, count: number, done: (string) -> ())
	local seed: Random = run.seed
	local room = level.rooms[id]
	local wrongs: { any } = {}
	local skip: { [string]: boolean } = {}
	local spots: { Vector3 } = {}
	for _ = 1, count do
		local kind, wrong = Anomalies.make(level, room, seed, skip)
		if kind and wrong then
			skip[kind] = true
			table.insert(wrongs, wrong)
			table.insert(spots, wrong.at)
		end
	end
	local left = #wrongs
	level.wrongs = level.wrongs or {}
	level.wrongs[id] = left
	for i, wrong in wrongs do
		local use = `wrong:{id}:{i}`
		run:addUse(use, CFrame.new(wrong.at), "This is wrong", { reach = 6.5, once = true })
		run:on(use, function()
			run:sound("right", wrong.at, { pitch = 0.7 })
			run:tell("Scare", "blink", { seconds = 0.4, room = id })
			wrong.undo()
			run:dropUse(use)
			left -= 1
			level.wrongs[id] = left
			if left == 0 then
				for k = 1, 8 do
					run:dropUse(`right:{id}:{k}`)
				end
				done(id)
			end
		end)
	end
	-- Ordinary things, for guessing at.
	local n = 0
	for _, item in level.loose do
		if item.room == id and not item.wrong and n < 5 then
			local at = Vector3.new(item.home.X, level.origin.Y + 3, item.home.Z)
			local near = false
			for _, spot in spots do
				near = near or (spot - at).Magnitude < 5
			end
			if not near then
				n += 1
				table.insert(spots, at)
				local use = `right:{id}:{n}`
				run:addUse(use, CFrame.new(at), "This is wrong", { reach = 5 })
				run:on(use, function(player)
					run:sound("wrong", at, { volume = 0.7 })
					run:sound("whisper", at, nil, player)
					run:dim(id, 3)
					run:say("", "No. That's how it was.", 2.5, player)
					run.penalty = (run.penalty or 0) + 1
				end)
			end
		end
	end
end

function Chapter.play(run: any, level: any)
	run.director:calm(25)
	run:goal("Go on", "There's a light down here. There shouldn't be.")
	local him = run:monster("watcher", { gap = 1.6, first = 50, close = true })
	local friend = run:monster("friend", { first = 45 })
	run:waitRoom("cavern")
	run:save("passage", 5, 6, 0)
	run:goal("Find what it got wrong", "Three rooms, remembered from upstairs. Three mistakes in each.")
	local finished = 0
	for _, id in ROOMS do
		Chapter.puzzle(run, level, id, 3, function(room)
			finished += 1
			run:dim(room, 2)
			run:sound("groan", level.rooms[room].center, { volume = 1.2 })
			run:save("cavern", 30, 48, 0)
			local lines = {
				"Oh. Yes. It was the other way.",
				"Thank you. Nobody ever tells me.",
				"That is all of it. That is everything I had wrong.",
			}
			run:say("IT", lines[math.min(finished, 3)], 5)
			if finished < 3 then
				run:goal("Find what it got wrong", `{3 - finished} {if finished == 2 then "room" else "rooms"} to go. The doors stand in the rock around the water.`)
			end
		end)
	end
	-- A little of the Silent Man, once they're halfway.
	run:waitFor(function()
		return finished >= 2
	end)
	local crane = run:monster("silent", { first = 25, gap = 1.6 })
	run:waitFor(function()
		return finished >= 3
	end)
	crane.options.still = true
	if crane.state == "here" then
		crane:leave()
	end
	run:wait(4)

	-- Two ways --------------------------------------------------------------------------------
	run:sound("rock", level.rooms.cavern.center + Vector3.new(0, 6, -28))
	run:scare("shake", { power = 1 })
	for _, stone in level.stones do
		stone:Destroy()
	end
	run:power("lit", "on")
	run:power("cavern", "off")
	run:goal("Go to it", "It has put the lights on for you.")
	him.options.still = true
	him:place(level:at("lit", 6, 3, 0), 1e9)
	-- The friend, for once, stands where you should go.
	friend.options.still = true
	friend:leave()
	run:later(3, function()
		local who = run:awake()[1]
		if who then
			friend.options.everyone = true
			friend:appear(level:at("dark", 6, 27, 0), who)
			friend.state = "guide"
			friend:pose("beckon")
		end
	end)
	run:spawn(function()
		while true do
			task.wait(0.15)
			for _, member in run:awake() do
				local at = run:position(member) :: Vector3
				local deep = member.room and member.room.id == "lit" and at.Z < level.origin.Z - 47
				if deep and os.clock() > member.safeUntil then
					run:take(member, "lights")
					run:goal("Go to it", "Do not follow the lights.")
				end
				if friend.at and (at - friend.at.Position).Magnitude < 9 then
					run:say(friend:name(), "Count us.", 3)
					friend:hideAway()
				end
			end
		end
	end)
	run:waitRoom("source")
	run:save("dark", 6, 6, 0)
	run:goal("Listen", "They are all here. They're all listening.")
	run:offer("listen", true)
	run:waitUse("listen")
	run:bed("night")
	run:say("IT", "Hello. I know you. There were more of you.", 5)
	run:wait(5)
	run:say("IT", "Would you like to see where I keep them?", 4)
	run:wait(3.5)
end

return Chapter
