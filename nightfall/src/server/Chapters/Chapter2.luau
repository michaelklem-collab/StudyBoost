--!strict
-- THE EXPERIMENTS. The sleep laboratory, and what's in its ducts.
-- Teaches: noise. Everything that goes well here goes well because somebody was quiet.

local Build = require(script.Parent.Parent.World.Build)

local rgb = Color3.fromRGB

local Chapter = {}

local CELLS = { { "cellA", -34, "4" }, { "cellB", -24, "6" }, { "cellC", -14, "9" } }

function Chapter.build(parent: Instance, origin: Vector3, _run: any): any
	local b = Build.new(parent, origin, "Experiments")
	b.bed = "labs"
	b:room("landing", -8, 60, 16, 14, "service", { h = 12, name = "Stairwell" })
	b:room("spine", -4, -20, 8, 79, "hall", { h = 10, name = "Sub-level 1" })
	b:room("nurses", -20, 40, 15, 19, "office", { name = "Night Nurse" })
	b:room("cold", -34, 40, 13, 19, "lab", { name = "Cold Storage" })
	b:room("observation", -34, 30, 29, 9, "hall", { name = "Observation" })
	for _, c in CELLS do
		b:room(c[1], c[2], 15, 9, 14, "cell", { h = 10, name = "Sleeper " .. c[3] })
	end
	b:room("canteen", -34, -12, 29, 26, "lobby", { h = 12, name = "Canteen" })
	b:room("lab", 5, 30, 28, 22, "lab", { h = 12, name = "Recording Lab" })
	b:room("records", 5, 8, 20, 21, "office", { name = "Records" })
	b:room("crane", 26, 8, 14, 21, "office", { name = "Dr. Crane" })
	b:room("wash", 5, -12, 20, 19, "lab", { name = "Washroom" })
	b:room("lift", -8, -35, 16, 14, "service", { h = 12, name = "Goods Lift" })

	b:door("landing", "landing", "spine", 0, "steel")
	b:door("nurses", "spine", "nurses", 50, "office")
	b:door("cold", "nurses", "cold", 46, "lab")
	b:door("observation", "spine", "observation", 34.5, "lab")
	for _, c in CELLS do
		b:door(c[1], "observation", c[1], (c[2] :: number) + 2.4, "lab", { w = 3.4 })
		b:window("observation", c[1] :: string, (c[2] :: number) + 6.4, 3.8, 3, 8)
	end
	b:door("canteen", "spine", "canteen", 1, "office", { w = 6.4 })
	b:door("lab", "spine", "lab", 41, "lab", { w = 6.4 })
	b:door("records", "spine", "records", 18, "office")
	b:door("crane", "records", "crane", 14, "wood", { locked = true, label = "Another keypad. Four digits." })
	b:door("wash", "spine", "wash", -3, "lab")
	b:door("lift", "spine", "lift", 0, "shutter", { w = 6, h = 8.4, locked = true, label = "The lift hall is locked down. It wants a key." })
	b:window("lab", "records", 15, 8, 3.4, 8)

	b:put("stairs", "landing", 8, 13, 0, { at = b:at("landing", 8, 9.5, 180, 5.4), w = 8, n = 7 })
	b:part(b.rooms.landing.model, Vector3.new(16, 12, 0.6), b:at("landing", 8, 13.4, 0, 6), rgb(14, 14, 14), Enum.Material.Concrete, true)
	b:put("sign", "landing", 0, 0, 0, { at = b:onWall("landing", "n", 13, 6.4), words = "SUB-LEVEL 1\nSLEEP", w = 3.6, h = 1.8, size = 30 })
	b:put("barrel", "landing", 2, 3, 0)

	for i = 0, 2 do
		b:put("bench", "spine", 7, ({ 7, 30, 50 })[i + 1], -90, { w = 5 })
	end
	b:put("gurney", "spine", 1.6, 41, 0, { loose = true })
	b:put("gurney", "spine", 6.2, 71, 4, { loose = true })
	b:put("sign", "spine", 0, 0, 0, { at = b:onWall("spine", "e", 56, 7.4), words = "RECORDING >", w = 4, h = 0.9, size = 24 })
	b:put("sign", "spine", 0, 0, 0, { at = b:onWall("spine", "w", 60, 7.4), words = "< OBSERVATION", w = 4.4, h = 0.9, size = 24 })
	b:put("sign", "spine", 0, 0, 0, { at = b:onWall("spine", "w", 14, 7.4), words = "QUIET PLEASE.\nPEOPLE ARE SLEEPING.", w = 4.4, h = 1.6, size = 24 })
	b:put("clock", "spine", 0, 0, 0, { at = b:onWall("spine", "e", 45, 8) })

	b:put("desk", "nurses", 11, 5, 0, { lamp = true, crt = "WARD QUIET\n\n03:17\n\nWARD QUIET" })
	b:put("swivel", "nurses", 11, 2.4, 180, { loose = true })
	b:put("phone", "nurses", 9.4, 5, 0, { y = 2.95 })
	b:put("bed", "nurses", 2.4, 14.5, 180, { made = true })
	b:put("cabinet", "nurses", 12, 17.6, 180, { n = 2 })
	b:put("plant", "nurses", 13.6, 1.6, 0, { loose = true })
	b:put("locker", "nurses", 6, 17.6, 180, { hide = "hide:nurses" })

	b:put("shelf", "cold", 1.4, 6, 90, { w = 8 })
	b:put("shelf", "cold", 1.4, 14, 90, { w = 6 })
	b:put("fridge", "cold", 11, 17.8, 180)
	b:put("fridge", "cold", 7.4, 17.8, 180)
	b:put("trolley", "cold", 8, 10, 30, { loose = true })

	for i = 0, 2 do
		b:put("desk", "observation", 5 + i * 9, 7.2, 0, { crt = if i == 1 then "NO ACTIVITY" else "ONSET 23:10\n\nSETTLED" })
		b:put("swivel", "observation", 5 + i * 9, 4.6, 180, { loose = true })
	end
	for i, c in CELLS do
		b:put("bed", c[1] :: string, 6.6, 9.6, 180, { wires = true, made = i == 3 })
		b:put("monitorrack", c[1] :: string, 1.4, 7, 90, { words = if i == 1 then "4\n~  ~  ~" elseif i == 2 then "6\n_|_|_|_" else "9\n________" })
		b:put("drip", c[1] :: string, 4.4, 5, 0, { loose = true })
		b:put("vent", c[1] :: string, 0, 0, 0, { at = b:onWall(c[1] :: string, "n", 2.6, 1.5), mouth = i ~= 2 })
	end

	-- Forty-two places. Nobody owns up to it.
	for row = 0, 2 do
		for col = 0, 1 do
			b:put("table", "canteen", 8 + col * 13, 6 + row * 7.6, 0, { w = 11, d = 3.4, meal = true })
			for i = 0, 6 do
				local side = i % 2
				b:put("chair", "canteen", 3.4 + col * 13 + i * 1.5, 6 + row * 7.6 + (if side == 0 then -2.6 else 2.6), if side == 0 then 0 else 180, { loose = i % 3 == 0 })
			end
		end
	end
	b:put("counter", "canteen", 14, 24.4, 180, { w = 16, glass = true })
	b:put("clock", "canteen", 0, 0, 0, { at = b:onWall("canteen", "w", 13, 9) })
	b:put("phone", "canteen", 2, 24, 180, { y = 3 })
	b:put("counter", "canteen", 2.2, 24.4, 180, { w = 3 })

	b:put("console", "lab", 14, 3, 0, { w = 14 })
	b:put("server", "lab", 26.4, 6, -90, { reels = true })
	b:put("server", "lab", 26.4, 10, -90)
	b:put("server", "lab", 26.4, 14, -90, { reels = true })
	b:put("counter", "lab", 9, 20.6, 180, { w = 12, glass = true, sink = 3 })
	b:put("table", "lab", 14, 12, 0, { w = 9, d = 4, steel = true })
	b:put("gurney", "lab", 21, 17, 40, { loose = true })
	b:put("swivel", "lab", 12, 6, 190, { loose = true })
	b:put("locker", "lab", 24, 20.7, 180, { hide = "hide:lab" })
	b:put("board", "lab", 0, 0, 0, { at = b:onWall("lab", "s", 20, 6), words = "4   slow\n6   spikes\n9   ??? change leads again" })

	for i = 0, 2 do
		b:put("shelf", "records", 5 + i * 5.4, 8, 0, { w = 4.6, tapes = true })
		b:put("shelf", "records", 5 + i * 5.4, 14, 0, { w = 4.6 })
	end
	b:put("cabinet", "records", 10, 1.4, 0, { n = 6 })
	b:put("desk", "records", 14.6, 18.6, 180)
	b:put("swivel", "records", 14.6, 16.2, 0, { loose = true })
	b:put("keypad", "records", 0, 0, 0, { at = b:onWall("records", "e", 9.8, 4.4) })
	b:use("keypad", b:onWall("records", "e", 9.8, 4.4, 0.6), "Enter code")

	b:put("desk", "crane", 7, 7, 0, { lamp = true })
	b:put("swivel", "crane", 7, 4.2, 180, { loose = true })
	for i = 0, 4 do
		-- A waiting room for one man who only wanted to be seen.
		b:put("chair", "crane", 2 + i * 2.5, 19, 180, { loose = true })
	end
	b:put("shelf", "crane", 12.8, 14, -90, { w = 7, tapes = true })
	b:put("photo", "crane", 0, 0, 0, { at = b:onWall("crane", "n", 7, 6.4), w = 3, h = 3.6 })
	b:part(b.rooms.crane.model, Vector3.new(0.7, 0.12, 0.3), b:at("crane", 5.4, 7, 20, 3), rgb(190, 60, 44), Enum.Material.Metal)
	b:use("key", b:at("crane", 5.4, 7, 0, 3.3), "Take lift key", { once = true })

	for i = 0, 3 do
		b:put("counter", "wash", 4 + i * 4, 1.4, 0, { w = 3.6, sink = 0, color = rgb(160, 166, 156) })
	end
	for i = 0, 2 do
		b:put("locker", "wash", 18.4, 6 + i * 3, -90, if i == 1 then { hide = "hide:wash" } else nil)
	end
	b:put("bench", "wash", 8, 13, 0, { w = 7 })
	b:put("trolley", "wash", 4, 16, 70, { loose = true })

	b:put("lift", "lift", 8, 2.6, 0)
	b:put("crate", "lift", 2.4, 11, 12, { words = "TAPE" })
	b:put("locker", "lift", 14.6, 8, -90, { hide = "hide:lift" })
	b:use("call", b:at("lift", 12.4, 2, 0, 4), "Call the lift", { hold = 0.8 })
	b:use("panel", b:onWall("spine", "n", 7.3, 4.2, 0.5), "Use lift key")
	b:put("keypad", "spine", 0, 0, 0, { at = b:onWall("spine", "n", 7.3, 4.2) })
	b:use("eeg", b:at("lab", 14, 5, 0, 3.6), "Set the patterns", { reach = 8 })
	b:use("phone", b:at("nurses", 9.4, 5, 0, 3.6), "Ring the canteen")

	b:lampGrid("spine", 1, 8, "tube", "spine", { "on", "flicker", "off", "on", "off", "flicker", "on", "off" })
	b:lampGrid("landing", 1, 1, "cage", "spine", { "on" })
	b:lampGrid("nurses", 1, 1, "warm", "safe", { "on" })
	b:lampGrid("cold", 1, 1, "cold", "cold", { "on" })
	b:lampGrid("observation", 3, 1, "tube", "obs", { "off", "flicker", "off" }, { turn = 90 })
	for i, c in CELLS do
		b:lampGrid(c[1] :: string, 1, 1, "cold", "cells", { if i == 3 then "off" else "on" })
	end
	b:lampGrid("canteen", 2, 2, "warm", "canteen", { "on", "flicker", "off", "on" })
	b:lampGrid("lab", 2, 2, "tube", "lab", { "on", "off", "flicker", "on" })
	b:lampGrid("records", 1, 2, "tube", "records", { "flicker", "off" })
	b:lampGrid("crane", 1, 1, "warm", "crane", { "off" })
	b:lampGrid("wash", 2, 1, "tube", "wash", { "flicker", "off" })
	b:lampGrid("lift", 1, 1, "red", "lift", { "on" })

	for _, p in
		{
			{ "spine", 4, 4, 0 },
			{ "spine", 4, 74, 180 },
			{ "observation", 2, 2, 90 },
			{ "observation", 27, 2, -90 },
			{ "canteen", 26.6, 20, -90 },
			{ "canteen", 1.4, 16, 90 },
			{ "lab", 2, 17, 90 },
			{ "lab", 25, 2.4, -90 },
			{ "cellC", 3.4, 3, 0 },
			{ "wash", 17.4, 16.6, -90 },
		}
	do
		b:spot("watch", p[1], p[2], p[3], p[4])
	end
	b:put("vent", "spine", 0, 0, 0, { at = b:onWall("spine", "w", 26, 1.5), mouth = true })
	b:put("vent", "spine", 0, 0, 0, { at = b:onWall("spine", "e", 74, 1.5), mouth = true })
	b:put("vent", "lab", 0, 0, 0, { at = b:onWall("lab", "e", 19, 1.5), mouth = true })
	b:put("vent", "canteen", 0, 0, 0, { at = b:onWall("canteen", "n", 6, 1.5), mouth = true })
	b:put("vent", "wash", 0, 0, 0, { at = b:onWall("wash", "s", 10, 1.5), mouth = true })
	b:put("vent", "records", 0, 0, 0, { at = b:onWall("records", "s", 6, 1.5), mouth = true })
	b:put("vent", "lift", 0, 0, 0, { at = b:onWall("lift", "w", 6, 1.5), mouth = true })

	b:evidence("chartA", b:at("cellA", 6.4, 7.4, 180, 2.5))
	b:evidence("chartB", b:at("cellB", 6.4, 7.4, 180, 2.5))
	b:evidence("chartC", b:at("cellC", 6.4, 7.4, 180, 2.5))
	b:evidence("crane1", b:at("crane", 9.4, 7, 0, 3.02))
	b:evidence("okafor1", b:at("cold", 8, 9.8, 0, 3))
	b:evidence("canteen", b:at("canteen", 16, 24.3, 180, 3.1))
	b:evidence("sleepers", b:at("observation", 6.6, 7, 0, 3.02))
	b:evidence("core2", b:at("records", 12.4, 18.8, 180, 3.02))
	b:evidence("mirror", b:at("observation", 24.6, 7, 0, 3.02))
	b:evidence("markO", b:onWall("cold", "n", 4, 5, 0.2))
	b.start = b:at("landing", 8, 5, 0)
	return b:finish()
end

function Chapter.play(run: any, level: any)
	local seed: Random = run.seed
	local him = run:monster("watcher", { still = true, close = true, gap = 1.8 })
	run.director:calm(25)
	run:goal("Find out what they were doing here", "Observation is on the left. Look at the sleepers.")
	run:on("phone", function(player)
		-- Somewhere else for it to be.
		run:sound("phone_up", level.uses.phone.anchor.Position)
		local at = level.rooms.canteen.center + Vector3.new(0, 3, 0)
		run:spawn(function()
			for _ = 1, 3 do
				run:sound("phone", at)
				run:noise(at, 90)
				task.wait(5)
			end
		end)
		run:say("", "It's ringing. You can hear it down the corridor.", 3, player)
	end)

	-- The machine wants the three patterns in its own order.
	local order = { 1, 2, 3 }
	for i = 3, 2, -1 do
		local j = seed:NextInteger(1, i)
		order[i], order[j] = order[j], order[i]
	end
	local solved = false
	local names = { "SLEEPER 4", "SLEEPER 6", "SLEEPER 9" }
	run:on("eeg", function(player)
		run:open(player, "pattern", { id = "eeg", rows = { names[order[1]], names[order[2]], names[order[3]] }, choices = { "SLOW", "SPIKES", "FLAT" } })
	end)
	run:ask("eeg", function(player, given)
		local at = level.uses.eeg.anchor.Position
		if type(given) ~= "table" then
			return false
		end
		for i = 1, 3 do
			if given[i] ~= order[i] then
				run:sound("wrong", at, { volume = 1.3 })
				run:noise(at, 70, player)
				return false
			end
		end
		solved = true
		run:offer("eeg", false)
		run:sound("right", at)
		return true
	end)

	run:waitFor(function()
		for _, id in { "observation", "lab" } do
			for _, member in run:awake() do
				if member.room and member.room.id == id then
					return true
				end
			end
		end
		return false
	end)
	run:goal("Match the three sleepers in the recording lab", "Each sleeper's chart is on their bed. The lab is across the corridor.")
	local crawler = run:monster("crawler", { first = 55 })
	him.options.still = nil

	-- First time anybody goes in with a sleeper, somebody is on the other side of the glass.
	run:spawn(function()
		local inside = run:waitFor(function()
			for _, member in run:awake() do
				if member.room and string.sub(member.room.id, 1, 4) == "cell" then
					return member
				end
			end
			return false
		end)
		task.wait(3)
		local at = run:position(inside)
		if at and inside.room and string.sub(inside.room.id, 1, 4) == "cell" then
			local x = inside.room.x + 6.4 - level.rooms.observation.x
			run:power("obs", "off")
			run:sound("scratch", level:at("observation", x, 2, 0, 5).Position)
			him:place(level:at("observation", x, 3, 180), 7)
		end
	end)

	run:waitFor(function()
		return solved
	end)
	run:save("lab", 5, 17, 90)
	run:sound("tape_on", level.uses.eeg.anchor.Position)
	run:wait(1.5)
	run:say("PRINTER", "SUBJECTS ON RECORD: 41.   PATTERNS RECEIVED: 42.", 6)
	run:goal("Get into Dr. Crane's office", "Through Records. The code is four digits. Forty-one, then the one that shouldn't be there.")
	run:keypad("keypad", "crane", "4142", "DR. A. CRANE")
	run:later(6, function()
		-- Meet Ruth, from a long way off.
		if crawler.state == "away" then
			local vent = crawler:vent(level.rooms.spine.center + Vector3.new(0, 0, 30))
			run:sound("crawl", vent.high.Position, { volume = 1.3 })
			run:say("", "Something is moving in the ducts. It can't see you. It can hear you.", 6)
			crawler.last = vent.at.Position
			crawler:emerge(vent)
		end
	end)
	run:waitUse("key")
	run:give("Lift key")
	run:power("crane", "flicker")
	run:save("records", 14, 11, 180)
	run:goal("Take the goods lift down", "It's at the north end of the corridor. Walk.")

	run:waitFor(function()
		if run.used.panel then
			if run:spend("Lift key") then
				return true
			end
			run.used.panel = nil
		end
		return false
	end)
	run:offer("panel", false)
	run:sound("right", level.uses.panel.anchor.Position)
	run:unlock("lift", true)
	run:waitUse("call")
	run:offer("call", false)
	run:save("lift", 5, 9, 0)

	-- Forty seconds of the loudest thing on this floor.
	local wait = if run.challenges.speedrun then 20 else 34 - run.mercy * 3
	run:goal("Wait for the lift. Be quiet", "Shut the doors. Hide, or stand still.")
	run:bed("chase")
	run:sound("elevator_far", level.rooms.lift.center + Vector3.new(0, 10, -6))
	run:unlock("lift", false)
	local began = os.clock()
	while os.clock() - began < wait do
		task.wait(5)
		run:sound("groan", level.rooms.lift.center + Vector3.new(0, 14, -6), { volume = 0.9 })
		crawler.heat = math.max(crawler.heat, 40)
		crawler.rest = math.min(crawler.rest, 2)
		crawler.last = crawler.last or level.rooms.spine.center
	end
	run:sound("elevator", level.rooms.lift.center + Vector3.new(0, 4, -5))
	run:power("lift", "flicker")
	local board = run:addUse("board", level:at("lift", 8, 4, 0, 4), "Get in the lift", { reach = 9 })
	run:goal("Get in the lift")
	assert(board)
	run:waitUse("board")
	run:sound("door_long", level.rooms.lift.center)
	run:say("RADIO", "Sub-level two. Mind the- mind the- mind the-", 3.5)
	run:wait(1.5)
end

return Chapter
