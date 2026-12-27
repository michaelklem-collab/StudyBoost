--!strict
-- THE SIGNAL. The radio floor. Three receivers to find the broadcast with, and something
-- in the dark that has everybody's voice.

local Build = require(script.Parent.Parent.World.Build)

local rgb = Color3.fromRGB

local Chapter = {}

function Chapter.build(parent: Instance, origin: Vector3, run: any): any
	local b = Build.new(parent, origin, "Signal")
	b.bed = "radio"
	b:room("ladder", -8, 40, 16, 12, "service", { h = 14, name = "Old Shaft" })
	b:room("hub", -4, -30, 8, 69, "radio", { h = 10, name = "Sub-level 3" })
	b:room("archive", -30, 14, 25, 24, "radio", { h = 11, name = "Tape Archive" })
	b:room("cameras", -30, -8, 25, 21, "server", { h = 11, name = "Camera Room" })
	b:room("nightdesk", -30, -30, 25, 21, "office", { name = "Night Desk" })
	b:room("studio", 5, 12, 26, 26, "radio", { h = 13, name = "Studio A" })
	b:room("servers", 5, -20, 30, 31, "server", { h = 13, name = "Machine Hall" })
	b:room("gates", -16, -46, 32, 15, "service", { h = 12, name = "Cable Heads" })
	for i = 1, 3 do
		b:room("way" .. i, -16 + (i - 1) * 11, -70, 10, 23, "tunnel", { h = 9, name = "Passage " .. i })
	end
	b:room("lift", -16, -84, 32, 13, "service", { h = 14, name = "Bore Head" })

	b:door("ladder", "ladder", "hub", 0, "steel")
	b:door("archive", "hub", "archive", 30, "wood")
	b:door("cameras", "hub", "cameras", 2, "steel")
	b:door("nightdesk", "hub", "nightdesk", -20, "office")
	b:door("studio", "hub", "studio", 22, "wood", { w = 6.4 })
	b:door("servers", "hub", "servers", -6, "steel", { w = 6.4 })
	b:door("gates", "hub", "gates", 0, "steel")
	for i = 1, 3 do
		local x = -11 + (i - 1) * 11
		b:door("way" .. i, "gates", "way" .. i, x, "shutter", { w = 7, h = 8, locked = true, label = "It opens from the camera room." })
		b:door("out" .. i, "way" .. i, "lift", x, "open", { w = 7, h = 8, frame = "rust" })
	end

	b:put("barrel", "ladder", 14, 10, 0)
	for _, x in { 6.8, 9.2 } do
		b:part(b.rooms.ladder.model, Vector3.new(0.25, 14, 0.25), b:at("ladder", x, 11, 0, 7), rgb(120, 100, 60), Enum.Material.CorrodedMetal)
	end
	for y = 0.6, 13.6, 1.3 do
		b:part(b.rooms.ladder.model, Vector3.new(2.4, 0.18, 0.18), b:at("ladder", 8, 11, 0, y), rgb(120, 100, 60), Enum.Material.CorrodedMetal)
	end
	b:put("sign", "hub", 0, 0, 0, { at = b:onWall("hub", "w", 64, 6.8), words = "SUB-LEVEL 3\nSIGNALS", w = 4, h = 1.8, size = 30 })
	b:put("sign", "hub", 0, 0, 0, { at = b:onWall("hub", "e", 47, 8.6), words = "ON AIR", w = 3, h = 0.9, size = 30, paper = rgb(120, 20, 14), color = rgb(255, 200, 180) })
	b:put("bench", "hub", 1.2, 44, 90, { w = 5 })
	b:put("speaker", "hub", 0, 0, 0, { at = b:onWall("hub", "e", 16, 8) })
	b:put("speaker", "hub", 0, 0, 0, { at = b:onWall("hub", "w", 38, 8) })

	for i = 0, 3 do
		b:put("shelf", "archive", 5 + i * 5, 7, 0, { w = 4.4, tapes = true, h = 8 })
		b:put("shelf", "archive", 5 + i * 5, 14, 180, { w = 4.4, tapes = true, h = 8 })
	end
	b:put("table", "archive", 6, 20.6, 0, { w = 7, d = 3 })
	b:put("reels", "archive", 0, 0, 0, { at = b:at("archive", 4.6, 20.8, 180, 2.95) })
	b:put("chair", "archive", 6, 17.8, 0, { loose = true })

	b:put("monitors", "cameras", 1.8, 10, 90)
	b:put("swivel", "cameras", 5.6, 10, -90, { loose = true })
	b:put("server", "cameras", 12, 1.6, 0)
	b:put("server", "cameras", 16, 1.6, 0, { reels = true })
	b:put("locker", "cameras", 22, 1.6, 0, { hide = "hide:cameras" })
	b:use("cams", b:at("cameras", 3.8, 10, 0, 3.6), "Watch cameras")

	b:put("desk", "nightdesk", 8, 8, 180, { lamp = true, crt = "LOG:\n03:15 VOSS\n03:16 VOSS\n03:16 VOSS\n03:17 VOSS" })
	b:put("swivel", "nightdesk", 8, 5.6, 0, { loose = true })
	b:put("recorder", "nightdesk", 0, 0, 0, { at = b:at("nightdesk", 5.8, 8, 180, 2.95) })
	b:put("shelf", "nightdesk", 16, 1.2, 0, { w = 7, tapes = true })
	b:put("bed", "nightdesk", 21, 15, -90)
	b:put("locker", "nightdesk", 2, 19.6, 180, { hide = "hide:desk" })
	b:put("board", "nightdesk", 0, 0, 0, { at = b:onWall("nightdesk", "s", 13, 6), words = "ruth   ok\nabel   ???\ntom    (looking)\nME     ME    ME" })

	-- Studio A, with one microphone too many.
	b:put("console", "studio", 13, 5, 180, { w = 12 })
	b:put("swivel", "studio", 11, 2.4, 0, { loose = true })
	for i, x in { 9, 17 } do
		b:part(b.rooms.studio.model, Vector3.new(0.14, 4.4, 0.14), b:at("studio", x, 18, 0, 2.2), rgb(40, 40, 40), Enum.Material.Metal)
		b:part(b.rooms.studio.model, Vector3.new(0.5, 0.9, 0.5), b:at("studio", x, 18, 0, 4.7), rgb(150, 146, 134), Enum.Material.Metal)
		b:put("chair", "studio", x, 21, 180, { loose = true })
		if i == 2 then
			b:part(b.rooms.studio.model, Vector3.new(0.16, 0.16, 0.16), b:at("studio", x, 17.7, 0, 5.3), rgb(255, 40, 30), Enum.Material.Neon)
		end
	end
	b:put("speaker", "studio", 0, 0, 0, { at = b:onWall("studio", "s", 5, 8) })
	b:put("speaker", "studio", 0, 0, 0, { at = b:onWall("studio", "s", 21, 8) })
	b:put("reels", "studio", 0, 0, 0, { at = b:at("studio", 23.6, 8, -90, 2.95) })
	b:put("table", "studio", 23.6, 8, 90, { w = 5, d = 2.6 })

	for row = 0, 2 do
		for i = 0, 3 do
			b:put("server", "servers", 5 + i * 5.2, 6 + row * 8.4, if row == 1 then 180 else 0, { reels = (i + row) % 3 == 0 })
		end
	end
	b:put("console", "servers", 15, 29.2, 180, { w = 10 })
	b:put("locker", "servers", 28.4, 26, -90, { hide = "hide:servers" })
	b:put("crate", "servers", 27, 3, 20, { loose = true })

	b:put("panel", "gates", 0, 0, 0, { at = b:onWall("gates", "w", 8, 4.6) })
	b:put("crate", "gates", 29, 12, 14, { words = "CABLE" })
	b:put("barrel", "gates", 3, 12.6, 0)
	for i = 1, 3 do
		local id = "way" .. i
		b:put("sign", "gates", 0, 0, 0, { at = b:onWall("gates", "n", 5 + (i - 1) * 11, 9.6), words = tostring(i), w = 1.6, h = 1.6, size = 52 })
		b:put("camera", id, 0, 0, 0, { at = b:onWall(id, "s", 1.4, 8.2) * CFrame.Angles(0, -0.18, 0), id = id, name = `CAM {i}  PASSAGE {i}`, down = -14 })
		b:put("barrel", id, 1.6, 15, 0)
	end
	b:put("camera", "hub", 0, 0, 0, { at = b:onWall("hub", "s", 6.6, 9), id = "hub", name = "CAM 4  CORRIDOR", down = -8 })

	b:put("lift", "lift", 16, 2.6, 0)
	b:put("crate", "lift", 4, 9, 30, { words = "317 M" })
	b:put("sign", "lift", 0, 0, 0, { at = b:onWall("lift", "n", 24, 7), words = "BORE\n317 METRES", w = 5, h = 2.4, size = 32 })
	b:use("board", b:at("lift", 16, 4, 0, 4), "Take the bore lift down", { hold = 0.8, reach = 9 })

	-- One receiver in each of the three big rooms.
	for i, p in { { "archive", 8.4, 20.6, 180 }, { "studio", 13, 5.2, 0 }, { "servers", 15, 29, 180 } } do
		b:use("dial" .. i, b:at(p[1], p[2], p[3], p[4], 3.9), "Tune the receiver", { reach = 7.5 })
		if i == 1 then
			b:put("recorder", "archive", 0, 0, 0, { at = b:at("archive", 8.4, 20.6, 180, 2.95) })
		end
	end

	b:lampGrid("ladder", 1, 1, "cage", "hub", { "on" })
	b:lampGrid("hub", 1, 7, "warm", "hub", { "on", "off", "flicker", "off", "on", "off", "on" }, { bright = 1.1 })
	b:lampGrid("archive", 2, 1, "warm", "archive", { "flicker", "off" })
	b:lampGrid("cameras", 2, 1, "cold", "cameras", { "on", "off" })
	b:lampGrid("nightdesk", 1, 1, "warm", "desk", { "on" })
	b:lampGrid("studio", 2, 1, "red", "studio", { "on", "off" })
	b:lampGrid("servers", 2, 2, "cold", "servers", { "off", "flicker", "on", "off" })
	b:lampGrid("gates", 2, 1, "cage", "gates", { "on", "flicker" })
	for i = 1, 3 do
		b:lampGrid("way" .. i, 1, 2, "cage", "way" .. i, { "on", "flicker" }, { bright = 1.1 })
	end
	b:lampGrid("lift", 2, 1, "red", "lift", { "on" })

	for _, p in
		{
			{ "hub", 4, 3, 0 },
			{ "hub", 4, 66, 180 },
			{ "archive", 23, 21, -90 },
			{ "cameras", 21, 17, -90 },
			{ "nightdesk", 22, 4, -90 },
			{ "studio", 23, 23, -90 },
			{ "studio", 3, 23, 90 },
			{ "servers", 28, 11, -90 },
			{ "servers", 2, 11, 90 },
			{ "gates", 29, 4, -90 },
		}
	do
		b:spot("watch", p[1], p[2], p[3], p[4])
	end
	for _, p in
		{
			{ "archive", 23, 2.6, 180 },
			{ "archive", 2.6, 10.6, 90 },
			{ "studio", 23, 23, -45 },
			{ "studio", 3, 22, 45 },
			{ "servers", 27, 9, -90 },
			{ "servers", 2.4, 18, 90 },
			{ "servers", 27, 18, -90 },
			{ "nightdesk", 22, 3.4, -90 },
			{ "gates", 29.4, 3, -90 },
		}
	do
		b:spot("mimic", p[1], p[2], p[3], p[4])
	end
	for _, p in { { "hub", 4, 64 }, { "hub", 4, 4 }, { "servers", 15, 3 }, { "studio", 13, 24 }, { "cameras", 21, 18 } } do
		b:spot("silent", p[1], p[2], p[3])
	end

	b:evidence("voss1", b:at("nightdesk", 9.4, 8.2, 180, 3.02))
	b:evidence("voss2", b:at("nightdesk", 6.8, 9, 180, 3.02))
	b:evidence("dates", b:at("servers", 12, 29.3, 180, 3.3))
	b:evidence("studio", b:at("studio", 23.6, 6, 0, 3))
	b:evidence("city", b:at("gates", 29, 12, 0, 2.64))
	b:evidence("crew", b:at("hub", 1.4, 44, 90, 1.75))
	b:evidence("core4", b:at("archive", 11, 7, 0, 3.3))
	b:evidence("markG", b:onWall("cameras", "e", 18, 5, 0.2))
	b.start = b:at("ladder", 8, 6, 0)
	local _ = run
	return b:finish()
end

function Chapter.play(run: any, level: any)
	local seed: Random = run.seed
	run.director:calm(20)
	run:goal("Find where the broadcast comes from", "Three receivers. Tune each one: archive, studio, machine hall.")
	run:monster("watcher", { gap = 2, close = true, first = 60 })
	local danny = run:monster("mimic", { first = 14, tone = true })
	run:later(12, function()
		run:say("", "A voice you know isn't always who you think. Shine a light on it.", 6)
	end)

	-- Each has its own number. You find it by ear; the server knows it, the dial doesn't.
	local targets, tuned = {}, 0
	local asked: { [Player]: number } = {}
	for i = 1, 3 do
		local id = "dial" .. i
		targets[i] = seed:NextInteger(890, 1070) / 10
		local held = 0
		run:on(id, function(player)
			run:sound("switch", level.uses[id].anchor.Position)
			run:open(player, "dial", { id = id, low = 88, high = 108, title = `RECEIVER {i}` })
		end)
		run:ask(id, function(player: Player, value: any): any
			if type(value) ~= "number" or value ~= value or targets[i] == 0 then
				return targets[i] == 0
			end
			local now = os.clock()
			if now - (asked[player] or 0) < 0.12 then
				return 0
			end
			asked[player] = now
			local off = math.abs(value - targets[i])
			held = if off < 0.35 then held + 1 else 0
			if held >= 5 then
				targets[i] = 0
				tuned += 1
				run:offer(id, false)
				run:sound("right", level.uses[id].anchor.Position)
				run:noise(level.uses[id].anchor.Position, 40, player)
				return true
			end
			-- How clearly it comes through, from 0 to 1.
			return math.floor(math.clamp(1 - off / 5, 0, 1) * 100) / 100
		end)
	end
	local lines = {
		"- can hear this, do not -",
		"- follow the lights. If you can hear -",
		"Bearing one: down. Bearing two: down. Bearing three: down.",
	}
	local saved = { { "archive", 12, 21 }, { "studio", 13, 12 }, { "servers", 15, 25 } }
	for n = 1, 3 do
		run:waitFor(function()
			return tuned >= n
		end)
		run:say("BROADCAST", lines[n], 4.5)
		if n < 3 then
			run:goal(`Tune the other {if n == 1 then "two receivers" else "receiver"}`, "Archive, studio, machine hall.")
		end
		for i = 1, 3 do
			if targets[i] == 0 and saved[i] then
				run:save(saved[i][1], saved[i][2], saved[i][3], 0)
				saved[i] = nil :: any
			end
		end
	end
	run:wait(3)
	run:bed("radio")
	run:power("studio", "flicker")
	run:goal("Find a safe way through", "Three passages. Look at them from the camera room before you open one.")

	-- Two of the three aren't empty ------------------------------------------------------------
	local safe = seed:NextInteger(1, 3)
	local others = {}
	for i = 1, 3 do
		if i ~= safe then
			table.insert(others, i)
		end
	end
	local waiting = run:monster("mimic", { first = 1e9 })
	waiting:settle({ at = level:at("way" .. others[1], 5, 5, 0) })
	waiting.stay = 1e9
	waiting.nextCall = 1e9
	local still = run:monster("silent", { still = true })
	still:show(level:at("way" .. others[2], 5, 4, 0), "stand")
	still.state = "guard"
	run:on("cams", function(player)
		run:open(player, "cameras", { feeds = level.feeds, open = { "way1", "way2", "way3" } })
	end)
	local opened: { [string]: boolean } = {}
	run:ask("cams", function(player, id)
		if type(id) ~= "string" or string.sub(id, 1, 3) ~= "way" or not level.doors[id] or opened[id] then
			return false
		end
		opened[id] = true
		run:unlock(id, true)
		run:noise(level.doors[id].at, 60, player)
		if id == "way" .. others[2] and still.state == "guard" then
			still:arrive(still.at)
			still.stay = 120
		end
		run:goal("Go through", `Passage {string.sub(id, 4)} is open, past the end of the corridor.`)
		return true
	end)
	run:waitRoom("lift")
	run:save("lift", 16, 9, 0)
	if danny.state ~= "away" then
		danny:hideAway()
		danny.state = "away"
		danny.wait = 1e9
	end
	run:goal("Take the bore lift", "Three hundred and seventeen metres.")
	run:waitUse("board")
	run:sound("elevator", level.rooms.lift.center + Vector3.new(0, 4, -4))
	local who = run:players()[1]
	run:say(if who then who.DisplayName else "RADIO", "Is this thing on? If you can hear this... oh. Oh, that's us.", 5)
	run:wait(3)
end

return Chapter
