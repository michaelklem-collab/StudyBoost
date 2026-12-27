--!strict
-- THE NIGHT SHIFT. Not part of the story. Midnight to six in Hale's chair: watch the
-- cameras, notice what has changed, go and put it right. Five things wrong at once and the
-- place stops being the place.

local World = script.Parent.Parent.World
local Build = require(World.Build)
local Ground = require(World.Ground)
local Anomalies = require(World.Anomalies)

local Chapter = {}

local HOUR = 60
local LIMIT = 5
local ROOMS = { "reception", "hall", "records", "marrow", "breakroom", "cloaks" }

function Chapter.build(parent: Instance, origin: Vector3, _run: any): any
	local b = Build.new(parent, origin, "NightShift")
	b.bed = "nightnow"
	Ground.build(b, { lamps = { "on" }, locked = false })
	for i, id in { "records", "marrow", "breakroom", "cloaks" } do
		b:put("camera", id, 0, 0, 0, {
			at = b:onWall(id, if id == "cloaks" then "e" else "w", 2.4, 9) * CFrame.Angles(0, if id == "cloaks" then 0.5 else -0.5, 0),
			id = id,
			name = `CAM {i + 2}  {string.upper(b.rooms[id].name)}`,
		})
	end
	b:use("cams", b:at("security", 3.6, 8, 0, 3.6), "Watch cameras")
	b.start = b:at("security", 9, 8, 90)
	return b:finish()
end

function Chapter.play(run: any, level: any)
	local seed: Random = run.seed
	run:on("cams", function(player)
		run:open(player, "cameras", { feeds = level.feeds })
	end)
	run:goal("Hold the station until six", "Learn what every room looks like. Then watch the cameras.")
	run:say("HALE", "They'll change things. Small things. When you see it, go and put it right. Don't let it get to five.", 8)
	run:monster("watcher", { gap = 1.4, first = 70 })

	local active: { [string]: any } = {}
	local count, serial, fixed = 0, 0, 0
	level.active = active
	local function wrongIn(room: string): boolean
		for _, wrong in active do
			if wrong.room == room then
				return true
			end
		end
		return false
	end
	local function add(): boolean
		local options = {}
		for _, id in ROOMS do
			local busy = wrongIn(id)
			for _, member in run:awake() do
				busy = busy or (member.room and member.room.id == id)
			end
			if not busy then
				table.insert(options, id)
			end
		end
		if #options == 0 then
			return false
		end
		local id = options[seed:NextInteger(1, #options)]
		local _, wrong = Anomalies.make(level, level.rooms[id], seed, {})
		if not wrong then
			return false
		end
		serial += 1
		count += 1
		local use = "wrong:" .. serial
		active[use] = { room = id, wrong = wrong }
		run:addUse(use, CFrame.new(wrong.at), "Put it right", { hold = 0.8, reach = 8 })
		run:on(use, function()
			if not active[use] then
				return
			end
			active[use] = nil
			count -= 1
			fixed += 1
			wrong.undo()
			run:sound("right", wrong.at)
			run:dropUse(use)
			run:tell("Scare", "shift", { wrong = count, limit = LIMIT, fixed = fixed })
		end)
		if count >= 3 then
			run:sound("groan", nil, { volume = 0.8 })
			run:say("HALE", if count == 3 then "That's three." else "That's four. One more and it isn't here any more.", 4)
		end
		run:tell("Scare", "shift", { wrong = count, limit = LIMIT, fixed = fixed })
		return true
	end

	local began = os.clock()
	local nextOne = began + 24
	local hour = -1
	while true do
		task.wait(0.25)
		local now = os.clock() - began
		local at = math.floor(now / HOUR)
		if at ~= hour then
			hour = at
			if hour >= 6 then
				break
			end
			run:tell("Scare", "hour", { hour = hour })
			run:sound("chime", nil, { volume = 0.5 })
			if hour == 2 then
				run:say("HALE", "Ruth's awake. Keep your voices down.", 4)
				run:monster("crawler", { first = 15 })
			elseif hour == 4 then
				run:say("HALE", "Abel will be about. Look at him, if you can.", 4)
				run:monster("silent", { first = 12, gap = 1.4 })
			end
		end
		if os.clock() > nextOne then
			if add() then
				local quick = 34 - hour * 2.6 - (if run:size() > 1 then run:size() * 2 else 0)
				nextOne = os.clock() + seed:NextNumber(quick * 0.8, quick * 1.2)
			else
				nextOne = os.clock() + 4
			end
		end
		if count >= LIMIT then
			run:sound("power_down", nil)
			run:power("ground", "off")
			run:say("HALE", "No. This isn't it. I don't know where this is.", 5)
			run:scare("gathering", { center = level.rooms.hall.center, w = level.rooms.hall.w, d = level.rooms.hall.d })
			task.wait(3)
			run.result = { next = "lost" }
			return
		end
	end
	run:sound("bell", nil)
	run:bed("dawn")
	run:goal("Six o'clock")
	run:say("HALE", "Six. You can go home. If you still know where it is.", 6)
	run:wait(5)
end

return Chapter
