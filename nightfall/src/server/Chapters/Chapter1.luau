--!strict
-- THE ENTRANCE. A gate, a yard, a dark reception, and somebody on the cameras.
-- Teaches: torch, doors, fuses, keypads, cameras. Nothing here can hurt you.

local World = script.Parent.Parent.World
local Build = require(World.Build)
local Ground = require(World.Ground)
local Progress = require(script.Parent.Parent.Services.Progress)

local Chapter = {}

function Chapter.build(parent: Instance, origin: Vector3, _run: any): any
	local b = Build.new(parent, origin, "Entrance")
	b.bed = "yard"
	Ground.build(b, { yard = true })
	Ground.yard(b)
	b.start = b:at("yard", 45, 56, 180)
	b.doors.front.key = "Booth keys"
	b.doors.stairs.key = "Staff pass"

	b:use("keys", b:at("yard", 25.2, 48.6, 0, 3.7), "Take keys", { once = true, reach = 7 })
	b:part(b.rooms.yard.model, Vector3.new(0.5, 0.08, 0.3), b:at("yard", 25.2, 48.6, 0, 3.62), Color3.fromRGB(180, 150, 80), Enum.Material.Metal)
	b:put("keypad", "hall", 0, 0, 0, { at = b:onWall("hall", "n", 31.6, 4.4) })
	b:use("keypad", b:onWall("hall", "n", 31.6, 4.4, 0.6), "Enter code")
	b:put("fuse", "breakroom", 0, 0, 0, { at = b:at("breakroom", 14, 3.6, 0, 3) })
	b:use("fuse1", b:at("breakroom", 14, 3.4, 0, 3.2), "Take fuse", { once = true })
	b:put("fuse", "marrow", 0, 0, 0, { at = b:at("marrow", 7.4, 6.4, 0, 3.05) })
	b:use("fuse2", b:at("marrow", 7.4, 6.8, 0, 3.4), "Take fuse", { once = true })
	b:use("breaker", b:onWall("utility", "e", 5, 4.2, 1), "Restore power", { hold = 1.2 })
	b:use("cams", b:at("security", 3.6, 8, 0, 3.6), "Watch cameras", { off = true })
	b:use("pass", b:at("security", 3.6, 4.6, 0, 3.4), "Take staff pass", { off = true, once = true })
	b:part(b.rooms.security.model, Vector3.new(0.6, 0.04, 0.9), b:at("security", 2.4, 4.9, 20, 2.86), Color3.fromRGB(206, 200, 180), Enum.Material.SmoothPlastic)

	b:evidence("gatelog", b:at("yard", 23.8, 51.4, 90, 3.6))
	b:evidence("answer", b:at("reception", 29.4, 21, -90, 2.95))
	b:evidence("memo", b:at("hall", 24, 6.6, 0, 2.9))
	b:evidence("coach", b:at("records", 13.6, 5, -90, 3.02))
	b:evidence("hale1", b:at("security", 2.6, 11, 90, 2.86))
	b:evidence("drawing", b:at("breakroom", 10.6, 1.8, 0, 3.12))
	b:evidence("core1", b:at("marrow", 10.6, 6.6, 180, 3.02))
	b:evidence("markM", b:onWall("cloaks", "w", 13.4, 5, 0.2))
	return b:finish()
end

function Chapter.play(run: any, level: any)
	local seed: Random = run.seed
	run:on("bell", function(player)
		run:sound("bell", level.uses.bell.anchor.Position)
		run:noise(level.uses.bell.anchor.Position, 40, player)
		if Progress.stat(player, "bell", 1) >= 42 then
			Progress.award(player, "bell")
		end
	end)

	-- Outside --------------------------------------------------------------------------------
	run.director:calm(45)
	run:goal("Find a way inside", "Follow the drive. The guard booth on the left may have keys.")
	run:later(5, function()
		run:sound("radio_burst", nil)
		run:say("VAN RADIO", "If you can hear this, do not follow the lights.", 5)
	end)
	local him = run:monster("watcher", { still = true })
	run:waitUse("keys")
	run:give("Booth keys")
	-- In the reception window, for as long as it takes to be sure of it.
	him:place(level:at("reception", 33, 24, 0) * CFrame.new(0, 0, 0), 5)
	run:power("yard", "flicker")
	run:sound("light_buzz", level:at("yard", 45, 2, 0, 10).Position, { length = 3 })
	run:goal("Unlock the front doors")

	run:waitRoom("reception")
	run:wait(2.5)
	run:bed("entrance")
	run:goal("Get the lights on", "The plant room is at the east end of the corridor.")
	run:later(7, function()
		-- The doors behind you, once everybody is through them.
		for _, member in run:awake() do
			if not member.room or member.room.id == "yard" then
				return
			end
		end
		run:lock("front", "It won't open. It isn't locked. It just won't.")
		run:sound("door_slam", level.doors.front.at + Vector3.new(0, 4, 0))
	end)
	him.options.still = nil
	him.wait = 30

	-- The fuses ------------------------------------------------------------------------------
	local fuses = 0
	for i = 1, 2 do
		run:on(`fuse{i}`, function()
			fuses += 1
			run:give(if fuses == 1 then "Fuse" else "Second fuse")
			run:goal(if fuses == 1 then "Find another fuse" else "Put the fuses in the breaker")
		end)
	end
	run:keypad("keypad", "marrow", "0317", "DR. I. MARROW")
	local told = false
	while true do
		run:waitUse("breaker")
		if fuses >= 2 then
			break
		end
		run.used.breaker = nil
		run:sound("fuse", level.uses.breaker.anchor.Position, { volume = 0.5 })
		if not told then
			told = true
			run:goal("Find two fuses", "One is in the staff room. Dr. Marrow keeps spares, and a code.")
		else
			run:say("", if fuses == 1 then "One fuse still missing." else "Two fuses are missing.", 2.5)
		end
	end
	run:offer("breaker", false)
	run:spend("Fuse")
	run:spend("Second fuse")
	run:sound("fuse", level.uses.breaker.anchor.Position)
	run.director:calm(30)
	run:wait(0.8)
	run:sound("power_up", level.uses.breaker.anchor.Position)
	run:wait(2)
	run:power("ground", "on")
	run:sound("switch", level.rooms.hall.center + Vector3.new(0, 9, 0))
	run:goal("Look for a way down", "Security will have cameras, and a pass for the stairs.")

	-- Everything is on and everything looks all right. That's when.
	run:waitFor(function()
		for _, member in run:awake() do
			if member.room and member.room.id == "hall" then
				return true
			end
		end
		return false
	end)
	him.options.still = true
	him:place(CFrame.lookAt(level:at("hall", 3, 4, 90).Position, level.rooms.hall.center * Vector3.new(1, 0, 1) + Vector3.new(0, level.origin.Y, 0)), 12)
	run:sound("sting_soft", nil)
	run:waitFor(function()
		return him.state == "away"
	end)
	for _, lamp in level.lamps do
		if lamp.room == "hall" and lamp.at.X < level.origin.X - 2 then
			lamp.model:SetAttribute("Mode", "dead")
		end
	end

	-- The cameras ----------------------------------------------------------------------------
	run:offer("cams", true)
	local watched = false
	run:on("cams", function(player)
		if not watched then
			watched = true
			-- On the screen he is standing where you came in.
			him:place(level:at("reception", 20, 6, 0), 16)
		end
		run:open(player, "cameras", { feeds = level.feeds })
	end)
	run:waitFor(function()
		return watched
	end)
	run:wait(6)
	run:offer("pass", true)
	run:goal("Take the staff pass")
	run:waitUse("pass")
	run:give("Staff pass")
	run:goal("Go down", "The stairs are at the west end of the corridor.")
	him.options.still = nil
	him.wait = 20
	run.director.loudAt = os.clock() + 6

	run:waitFor(function()
		return level.doors.stairs.open
	end)
	-- One light after another goes out behind you.
	run:spawn(function()
		for _, room in { "breakroom", "marrow", "records", "cloaks", "security", "reception", "hall" } do
			for _, lamp in level.lamps do
				if lamp.room == room and lamp.model:GetAttribute("Mode") == "on" then
					lamp.model:SetAttribute("Mode", "off")
				end
			end
			run:sound("fuse", level.rooms[room].center + Vector3.new(0, 8, 0), { volume = 0.7 })
			task.wait(0.7)
		end
		him.options.still = true
		him:place(level:at("hall", 40, 4, -90), 30)
	end)
	run:goal("Go down")
	run:waitFor(function()
		for _, member in run:awake() do
			local at = run:position(member)
			if at and at.Y < level.origin.Y - 1.5 then
				return true
			end
		end
		return false
	end)
	run:sound("radio_burst", nil)
	run:say("RADIO", if seed:NextNumber() < 0.5 then "Forty-two. That makes forty-two." else "Oh, you followed them. Everybody follows them.", 4)
	run:wait(1.5)
end

return Chapter
