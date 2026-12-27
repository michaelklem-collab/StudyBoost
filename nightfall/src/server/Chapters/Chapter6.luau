--!strict
-- THE FINAL NIGHT. The ground floor again, twice: as it was at three in the morning on the
-- ninth of November 1997, and as you left it. The clocks go between the two.

local World = script.Parent.Parent.World
local Build = require(World.Build)
local Ground = require(World.Ground)
local Services = script.Parent.Parent.Services
local Progress = require(Services.Progress)
local Lore = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Lore)
local Net = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Net)

local rgb = Color3.fromRGB

local Chapter = {}

function Chapter.build(parent: Instance, origin: Vector3, _run: any): any
	local b = Build.new(parent, origin, "FinalNight")
	b.bed = "night"
	b.era = "97"
	Ground.build(b, { look = "97", lamps = { "on" }, locked = false })
	b.start = b:at("stairs", 8, 12.6, 0)

	-- The party. Everyone who was there, there.
	for _, p in
		{
			{ "reception", 12, 10, 60 },
			{ "reception", 15, 11, -70 },
			{ "reception", 24, 7, 200 },
			{ "records", 9, 10, 90 },
			{ "breakroom", 11.5, 6, 0 },
			{ "breakroom", 13, 7.6, 220 },
			{ "hall", 38, 5.6, 100 },
			{ "marrow", 14, 14, 30 },
		}
	do
		b:put("kept", p[1], p[2], p[3], p[4], { tag = "97", nod = 4 })
	end
	b:put("table", "reception", 17, 20, 0, { w = 9, d = 3.4, meal = true, tag = "97" })
	-- And what is left, now.
	b:put("crate", "reception", 13, 20, 24, { tag = "now" })
	b:put("barrel", "reception", 24, 9, 0, { tag = "now" })
	b:put("trolley", "records", 10, 10, 70, { tag = "now" })
	b:put("gurney", "hall", 44, 2, 90, { tag = "now" })
	b:put("chair", "marrow", 13, 14, 10, { tag = "now" })

	-- Three clocks that still move.
	for i, p in { { "hall", "s", 42 }, { "records", "s", 15 }, { "security", "s", 12 } } do
		b:use("clock" .. i, b:onWall(p[1] :: string, p[2] :: string, p[3] :: number, 5, 0.8), "Turn the clock", { hold = 0.7, reach = 7.5 })
	end

	-- What each of them had on them.
	local function item(id: string, room: string, x: number, z: number, y: number, words: string, tag: string, color: Color3)
		local model = Instance.new("Model")
		model.Name = id
		b:part(model, Vector3.new(0.9, 0.3, 0.6), b:at(room, x, z, 20, y), color, Enum.Material.Metal)
		b:use(id, b:at(room, x, z, 0, y + 0.3), words, { once = true, parent = model, reach = 7, off = tag ~= "97" })
		model:SetAttribute("Era", tag)
		model.Parent = b.rooms[room].model
		game:GetService("CollectionService"):AddTag(model, "Era")
	end
	item("tape", "marrow", 7, 6.4, 3.1, "Take the master tape", "97", rgb(40, 40, 44))
	item("valve", "utility", 11.4, 9, 2.8, "Take the transmitter valve", "now", rgb(190, 150, 80))
	item("key", "cloaks", 9, 10, 1.9, "Take the night key", "now", rgb(180, 60, 44))

	-- Reception, where it ends.
	b:put("console", "reception", 18, 26, 180, { w = 9 })
	b:put("reels", "reception", 0, 0, 0, { at = b:at("reception", 15, 26, 180, 3.3) })
	b:part(b.rooms.reception.model, Vector3.new(0.14, 1.6, 0.14), b:at("reception", 20.6, 25.4, 0, 3.9), rgb(40, 40, 40), Enum.Material.Metal)
	b:part(b.rooms.reception.model, Vector3.new(0.4, 0.7, 0.4), b:at("reception", 20.6, 25.4, 0, 4.9), rgb(160, 150, 130), Enum.Material.Metal)
	b:use("transmitter", b:at("reception", 18, 23.6, 0, 3.6), "Fit the parts", { hold = 1, reach = 7 })
	b:use("choose:truth", b:at("reception", 14.6, 23.4, 0, 4), "Play it the whole account", { hold = 1.2, reach = 5, off = true })
	b:use("choose:wrong", b:at("reception", 18, 23.4, 0, 4), "Open the channel", { hold = 1.2, reach = 5, off = true })
	b:use("choose:secret", b:at("reception", 21.6, 23.4, 0, 4), "Speak into the microphone", { hold = 1.2, reach = 5, off = true })
	b:put("sign", "reception", 0, 0, 0, { at = b:onWall("reception", "e", 6, 7), words = "WAY OUT", w = 5, h = 1.4, size = 38, paper = rgb(20, 70, 44), color = rgb(210, 255, 226) })
	-- The front doors, from inside.
	for _, s in { -1, 1 } do
		b:part(b.rooms.reception.model, Vector3.new(0.3, 9, 4), b:at("reception", 39.7, 11 + s * 2.05, 0, 4.5), rgb(78, 88, 86), Enum.Material.Metal)
	end
	b:use("choose:escape", b:at("reception", 38, 11, 0, 4), "Leave", { hold = 1.2, reach = 6, off = true })
	b:put("bed", "breakroom", 18.6, 4.6, 0, { made = true, blanket = rgb(150, 60, 44) })
	b:put("sign", "breakroom", 0, 0, 0, { at = b:onWall("breakroom", "n", 18.6, 6), words = "42", w = 1.6, h = 1.2, size = 40 })
	b:use("choose:stay", b:at("breakroom", 18.6, 4.6, 0, 3), "Lie down", { hold = 1.2, reach = 6, off = true })

	b:evidence("roster", b:at("reception", 29.4, 21, -90, 2.95))
	b:evidence("invoice", b:at("cloaks", 7, 10, 0, 1.7))
	b:evidence("hale3", b:at("security", 2.6, 11, 90, 2.86))
	b:evidence("friend2", b:at("records", 13.6, 5, -90, 3.02))
	b:evidence("core6", b:at("marrow", 10.6, 6.6, 180, 3.02))
	b:evidence("markN", b:onWall("utility", "n", 11, 5.5, 0.2))
	return b:finish()
end

local MINUTE = 20 -- seconds

function Chapter.play(run: any, level: any)
	run.director:calm(30)
	run:turn("97")
	run:say("", "Warm light. A radio. People talking in the next room, who stop when you come in.", 6)

	-- The clocks -------------------------------------------------------------------------------
	local LOCKS: { [string]: { [string]: string } } = {
		-- Which doors are shut in which year.
		["97"] = { utility = "NIGHT STAFF ONLY. It wasn't locked, later.", cloakslobby = "Locked. The coats are in there.", cloakshall = "Locked. The coats are in there." },
		now = { marrow = "The frame has dropped. It won't move, now." },
	}
	local era = "97"
	local function turn(to: string)
		era = to
		for _, id in { "utility", "cloakslobby", "cloakshall", "marrow" } do
			local why = LOCKS[to][id]
			if why then
				run:lock(id, why)
			else
				run:unlock(id)
			end
		end
		run:power("ground", if to == "97" then "on" else "off")
		run:power("plant", if to == "97" then "on" else "flicker")
		run:turn(to)
		run:bed(if to == "97" then "night" else "nightnow")
	end
	for i = 1, 3 do
		run:on("clock" .. i, function(player)
			run:sound("chime", level.uses["clock" .. i].anchor.Position)
			run:noise(level.uses["clock" .. i].anchor.Position, 40, player)
			-- Nobody left inside something that wasn't there a moment ago.
			turn(if era == "97" then "now" else "97")
		end)
	end
	turn("97")

	local parts = 0
	local function goal()
		run:goal(
			if parts >= 3 then "Fit the parts to the transmitter in reception" else `Find the three parts ({parts}/3)`,
			if parts >= 3 then nil else "Some doors were only open then. Some are only open now. The clocks still turn."
		)
	end
	for id, name in { tape = "Master tape", valve = "Transmitter valve", key = "Night key" } :: { [string]: string } do
		run:on(id, function()
			parts += 1
			run:give(name)
			goal()
		end)
	end
	goal()
	local him = run:monster("watcher", { gap = 1.2, first = 40, close = true })
	local crawler = run:monster("crawler", { first = 60 })
	local friend = run:monster("friend", { first = 70 })
	assert(friend)

	-- 03:00 to 03:17, over and over ----------------------------------------------------------
	local minute = 0
	local ready = false
	run:spawn(function()
		while not ready do
			run:tell("Scare", "clock", { minute = minute })
			task.wait(MINUTE)
			minute += 1
			if minute >= 17 and not ready then
				run:tell("Scare", "clock", { minute = 17 })
				run:sound("chime", nil)
				run:say("IT", "Seventeen minutes past three. That's all I have. We'll go again.", 5)
				run:tell("Fade", true)
				task.wait(1.6)
				for _, member in run:awake() do
					run:unhide(member.player)
					member.last = nil
					require(Services.Bodies).place(member.player, run:seat(member.player))
				end
				turn("97")
				run:tell("Fade", false)
				minute = 0
			elseif minute == 13 then
				run:sound("siren", level.rooms.hall.center + Vector3.new(0, 8, 0), { volume = 0.6 })
				run:say("", "Four minutes.", 3)
			end
		end
	end)

	run:waitFor(function()
		if run.used.transmitter then
			if parts >= 3 then
				return true
			end
			run.used.transmitter = nil
			run:say("", `Three empty sockets. You have {parts}.`, 3)
		end
		return false
	end)
	ready = true
	run:offer("transmitter", false)
	for _, name in { "Master tape", "Transmitter valve", "Night key" } do
		run:spend(name)
	end
	run:save("reception", 18, 16, 180)
	run:sound("power_up", level.uses.transmitter.anchor.Position)
	run:tell("Scare", "clock", { minute = 16 })
	for i = 1, 3 do
		run:offer("clock" .. i, false)
	end
	turn("now")
	for _, id in { "marrow", "utility", "cloakslobby", "cloakshall" } do
		run:unlock(id)
	end
	run:bed("chase")
	run:power("ground", "flicker")
	if crawler.state ~= "away" then
		crawler:hideAway()
		crawler:become("away")
	end
	crawler.rest = 1e9
	him.options.gap = 0.5
	run:monster("silent", { first = 30 })
	run:say("IT", "You came back for them. Nobody comes back for them. What would you like me to do?", 7)
	run:goal("Decide", "Leave. Play it the tapes. Open the channel. Say something. Or lie down.")

	-- What they do about it ------------------------------------------------------------------
	local ending: string? = nil
	local vote: any = nil
	local function start(id: string, player: Player)
		if vote or ending then
			return
		end
		if run:size() == 1 then
			ending = id
			return
		end
		vote = { id = id, by = { [player] = true }, at = os.clock() }
		for other in run.members do
			if other ~= player then
				run:open(other, "vote", { id = "vote", choice = id, by = player.DisplayName, seconds = 20 })
			end
		end
		run:say("", `{player.DisplayName} is waiting for the rest of you.`, 4)
	end
	run:ask("vote", function(player, yes)
		if not vote then
			return false
		end
		vote.by[player] = yes == true
		return true
	end)
	for _, id in { "escape", "truth", "wrong", "secret", "stay" } do
		run:offer("choose:" .. id, true)
	end
	for _, id in { "escape", "wrong", "stay" } do
		run:on("choose:" .. id, function(player)
			start(id, player)
		end)
	end
	run:on("choose:truth", function(player)
		local n = Progress.shared(run:players(), Lore.cores)
		if n < #Lore.cores then
			run:say("", `It is listening. You have {n} of Marrow's six tapes. It would only be part of the truth.`, 5, player)
			return
		end
		start("truth", player)
	end)
	run:on("choose:secret", function(player)
		run:open(player, "speak", { id = "speak", known = Progress.shared(run:players(), Lore.marks) })
	end)
	run:ask("speak", function(player, words)
		if type(words) ~= "string" or #words > 40 then
			return false
		end
		if string.upper((string.gsub(words, "%s", ""))) ~= Lore.name then
			run:say("IT", "That isn't anyone I have.", 3, player)
			return false
		end
		if Progress.shared(run:players(), Lore.marks) < #Lore.marks then
			-- Said it, but only because they were told to.
			run:say("IT", "You say it as if you'd read it somewhere. You don't remember them. Find where they wrote it down.", 6, player)
			return false
		end
		start("secret", player)
		return true
	end)
	run:waitFor(function()
		if vote then
			local yes, no = 0, 0
			for player in run.members do
				if vote.by[player] == true then
					yes += 1
				elseif vote.by[player] == false then
					no += 1
				end
			end
			local size = run:size()
			if yes * 2 > size or (yes * 2 == size and os.clock() - vote.at > 20) then
				ending = vote.id
			elseif no * 2 >= size or os.clock() - vote.at > 21 then
				vote = nil
				run:say("", "Not everybody agrees.", 3)
			end
		end
		return ending
	end)
	for player in run.members do
		Net.event("Open"):FireClient(player, "close")
	end
	run.result = { next = "end", ending = ending }
end

return Chapter
