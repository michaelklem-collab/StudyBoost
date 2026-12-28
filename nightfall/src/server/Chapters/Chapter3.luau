--!strict
-- THE LOWER LEVEL. Black water, forty-one pairs of shoes, and a man who makes no sound.
-- Teaches: looking. And that the lit way isn't the right way.

local Players = game:GetService("Players")
local Build = require(script.Parent.Parent.World.Build)
local Services = script.Parent.Parent.Services
local Bodies = require(Services.Bodies)
local Net = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Net)

local rgb = Color3.fromRGB

local Chapter = {}

function Chapter.build(parent: Instance, origin: Vector3, _run: any): any
	local b = Build.new(parent, origin, "LowerLevel")
	b.bed = "tunnels"
	b:room("lift", -8, 70, 16, 12, "service", { h = 12, name = "Goods Lift" })
	b:room("tunnel", -4, 30, 8, 39, "tunnel", { name = "Access Tunnel" })
	b:room("pumps", -20, -2, 40, 31, "tunnel", { h = 17, name = "Pump Hall" })
	b:room("west", -37, 8, 16, 16, "tunnel", { name = "West Valve" })
	b:room("east", 21, 8, 16, 16, "tunnel", { name = "East Valve" })
	b:room("stores", -37, 25, 16, 20, "service", { name = "Stores" })
	b:room("generator", 21, 25, 16, 18, "service", { h = 12, name = "Generator" })
	b:room("dormitory", -28, -35, 56, 32, "cell", { h = 12, name = "Dormitory" })
	b:room("fork", -10, -56, 20, 20, "tunnel", { h = 12, name = "" })
	b:room("wayw", -35, -50, 24, 8, "tunnel", { h = 9, name = "" })
	b:room("waye", 11, -50, 24, 8, "tunnel", { h = 9, name = "" })
	b:room("shaft", -10, -92, 20, 20, "service", { h = 26, name = "Old Shaft" })

	b:door("lift", "lift", "tunnel", 0, "open", { w = 6, h = 8.6 })
	b:door("tunnel", "tunnel", "pumps", 0, "rust", { w = 6 })
	b:door("west", "pumps", "west", 16, "rust")
	b:door("east", "pumps", "east", 16, "rust")
	b:door("stores", "west", "stores", -29, "steel")
	b:door("generator", "east", "generator", 29, "steel")
	b:door("dormitory", "pumps", "dormitory", 0, "shutter", { w = 8, h = 9, locked = true, label = "No power. And there's water behind it." })
	b:door("fork", "dormitory", "fork", 0, "rust", { w = 6 })
	b:door("wayw", "fork", "wayw", -46, "open", { w = 6, h = 8, frame = "rust" })
	b:door("waye", "fork", "waye", -46, "open", { w = 6, h = 8, frame = "rust" })

	b:put("lift", "lift", 8, 11, 180)
	b:put("barrel", "lift", 2, 2, 0)
	b:put("sign", "tunnel", 0, 0, 0, { at = b:onWall("tunnel", "w", 34, 6), words = "SUB-LEVEL 2\nPUMPS\nSTORES\nDORMITORY", w = 4, h = 3, size = 26 })
	b:put("barrel", "tunnel", 1.4, 9, 0)
	b:put("trolley", "tunnel", 6.6, 21, 86, { loose = true })

	-- The hall is ankle deep until the valves are turned.
	local hall = b.rooms.pumps.model
	b.water = b:part(hall, Vector3.new(40, 0.9, 31), b:at("pumps", 20, 15.5, 0, 0.35), rgb(8, 10, 12), Enum.Material.Glass)
	b.water.Transparency = 0.12
	b.water.Reflectance = 0.25
	b.water.CastShadow = false
	b.water.Name = "Water"
	for i = 0, 3 do
		local x = 7 + i * 8.7
		local tank = b:part(hall, Vector3.new(11, 5, 5), b:at("pumps", x, if i % 2 == 0 then 8 else 23, 0, 5.5) * CFrame.Angles(0, 0, math.pi / 2), rgb(84, 90, 78), Enum.Material.CorrodedMetal, true)
		tank.Shape = Enum.PartType.Cylinder
		for _, y in { 2.4, 8.6 } do
			local ring = b:part(hall, Vector3.new(0.5, 5.5, 5.5), b:at("pumps", x, if i % 2 == 0 then 8 else 23, 0, y) * CFrame.Angles(0, 0, math.pi / 2), rgb(54, 56, 50), Enum.Material.Metal)
			ring.Shape = Enum.PartType.Cylinder
		end
		b:part(hall, Vector3.new(0.9, 6, 0.9), b:at("pumps", x, if i % 2 == 0 then 8 else 23, 0, 14), rgb(92, 84, 72), Enum.Material.CorrodedMetal)
	end
	b:put("locker", "pumps", 1.6, 26, 90, { hide = "hide:pumpsw" })
	b:put("locker", "pumps", 38.4, 3, -90, { hide = "hide:pumpse" })
	b:put("console", "pumps", 30, 29.4, 180, { w = 8 })

	for _, r in { "west", "east" } do
		b:put("valve", r, 0, 0, 0, { at = b:onWall(r, "n", 8, 4) })
		b:use("valve:" .. r, b:onWall(r, "n", 8, 4, 1.4), "Turn the valve", { hold = 1.6 })
		b:put("barrel", r, 13.8, 14, 0)
	end
	b:put("crate", "west", 13.4, 2.8, 8, { loose = true })
	b:put("shelf", "east", 14.9, 7, -90, { w = 7 })

	-- Forty-one pairs of shoes, and one more.
	b:put("shoes", "stores", 0.9, 8, 90, { n = 11 })
	b:put("shoes", "stores", 8, 0.9, 0, { n = 0 })
	b:put("shoes", "stores", 15, 11, -90, { n = 14 })
	b:put("shoes", "stores", 8, 19.2, 180, { n = 15 })
	b:put("shoes", "stores", 4, 4, 40, { n = 1 })
	b:put("shelf", "stores", 6, 10, 0, { w = 7 })
	b:put("shelf", "stores", 6, 13, 180, { w = 7 })
	b:put("crate", "stores", 11.6, 16.4, 20, { words = "41 PR." })
	b:part(b.rooms.stores.model, Vector3.new(1, 1.4, 0.6), b:at("stores", 9.4, 10, 10, 3.55), rgb(150, 40, 30), Enum.Material.Metal)
	b:use("fuel", b:at("stores", 9.4, 10, 0, 3.6), "Take fuel can", { once = true, reach = 7 })

	b:put("generator", "generator", 8, 12, 180)
	b:put("barrel", "generator", 2, 3, 0, { color = rgb(130, 60, 36) })
	b:put("barrel", "generator", 4.6, 2.2, 0, { color = rgb(130, 60, 36) })
	b:use("generator", b:at("generator", 8, 8.4, 0, 3.4), "Start the generator", { hold = 1.4 })
	b:put("locker", "generator", 14.6, 5, -90, { hide = "hide:generator" })

	-- Forty-two beds. One has been slept in less than the others.
	for i = 0, 41 do
		local x, z = 2 + (i % 14) * 3.5 + (if i % 14 > 6 then 6.5 else 0), 7.4 + (i // 14) * 9.6
		local last = i == 41
		local pick = (i * 7) % 3
		b:put("bed", "dormitory", x, z, 180, { made = last or pick == 0, blanket = if last then rgb(150, 60, 44) else nil })
	end
	b:put("clock", "dormitory", 0, 0, 0, { at = b:onWall("dormitory", "w", 16, 9) })
	b:put("sign", "dormitory", 0, 0, 0, { at = b:onWall("dormitory", "n", 36, 8), words = "PROJECT NIGHTFALL\nSLEEP WELL", w = 9, h = 2.4, size = 40 })
	b:put("locker", "dormitory", 54.4, 12.2, -90, { hide = "hide:dorm" })
	b:put("locker", "dormitory", 1.6, 21.8, 90, { hide = "hide:dormw" })

	b:put("sign", "fork", 0, 0, 0, { at = b:onWall("fork", "n", 10, 7), words = "<   WAY OUT   >", w = 8, h = 1.4, size = 34, tilt = -3 })
	b:put("barrel", "fork", 2, 2.4, 0)
	b:put("barrel", "fork", 18, 17.4, 0, { color = rgb(116, 60, 40) })

	b:put("crate", "shaft", 16.4, 16.4, 20)
	b:put("crate", "shaft", 3, 16, 60, { s = 2 })
	local shaft = b.rooms.shaft.model
	for _, x in { 8.8, 11.2 } do
		b:part(shaft, Vector3.new(0.25, 26, 0.25), b:at("shaft", x, 1, 0, 11), rgb(120, 100, 60), Enum.Material.CorrodedMetal)
	end
	for y = 0.6, 24, 1.3 do
		b:part(shaft, Vector3.new(2.4, 0.18, 0.18), b:at("shaft", 10, 1, 0, y), rgb(120, 100, 60), Enum.Material.CorrodedMetal)
	end
	b:part(shaft, Vector3.new(7, 0.2, 5), b:at("shaft", 10, 3.4, 0, 0.12), rgb(6, 6, 6), Enum.Material.SmoothPlastic)
	b:use("ladder", b:at("shaft", 10, 2.6, 0, 3.4), "Climb down", { hold = 0.6 })

	b:lampGrid("lift", 1, 1, "cage", "lift", { "on" })
	b:lampGrid("tunnel", 1, 4, "cage", "tunnel", { "on", "off", "flicker", "on" })
	b:lampGrid("pumps", 3, 2, "cage", "hall", { "off", "flicker", "off", "off", "off", "on" }, { range = 30 })
	b:lampGrid("west", 1, 1, "cage", "hall", { "flicker" })
	b:lampGrid("east", 1, 1, "cage", "hall", { "on" })
	b:lampGrid("stores", 1, 2, "tube", "stores", { "off", "on" })
	b:lampGrid("generator", 1, 1, "red", "generator", { "on" })
	b:lampGrid("dormitory", 5, 2, "cold", "dorm", { "off" })
	b:lampGrid("fork", 1, 1, "cage", "fork", { "flicker" }, { bright = 0.8 })
	b:lampGrid("wayw", 3, 1, "warm", "forkw", { "fork" }, { turn = 90 })
	b:lampGrid("waye", 3, 1, "warm", "forke", { "fork" }, { turn = 90 })
	b:lampGrid("shaft", 1, 1, "cage", "shaft", { "on" }, { y = 14, range = 30 })

	for _, p in
		{
			{ "tunnel", 4, 37, 180 },
			{ "tunnel", 4, 2, 0 },
			{ "pumps", 37, 14, -90 },
			{ "pumps", 3, 14, 90 },
			{ "pumps", 20, 27, 180 },
			{ "stores", 13, 3, 0 },
			{ "generator", 13, 9, 180 },
			{ "dormitory", 28, 3, 0 },
			{ "dormitory", 4, 21.8, 90 },
			{ "dormitory", 50, 12.2, -90 },
		}
	do
		b:spot("watch", p[1], p[2], p[3], p[4])
	end
	for _, p in
		{
			{ "pumps", 36, 26 },
			{ "pumps", 4, 4 },
			{ "pumps", 20, 3 },
			{ "west", 3, 13 },
			{ "east", 13, 3 },
			{ "tunnel", 4, 36 },
			{ "tunnel", 4, 3 },
			{ "stores", 13, 17 },
			{ "generator", 3, 8 },
			{ "dormitory", 4, 10 },
			{ "dormitory", 52, 10 },
			{ "dormitory", 28, 21 },
		}
	do
		b:spot("silent", p[1], p[2], p[3])
	end

	b:evidence("pump", b:at("pumps", 30, 29.2, 180, 3.3))
	b:evidence("shoes", b:at("stores", 11.6, 16.4, 20, 2.64))
	b:evidence("hale2", b:at("tunnel", 6.6, 21, 0, 3.02))
	b:evidence("crane2", b:at("west", 13.4, 2.8, 0, 2.64))
	b:evidence("beds", b:at("dormitory", 21, 1.2, 0, 3.05))
	b:put("counter", "dormitory", 22, 1.4, 0, { w = 5 })
	b:evidence("lights", b:at("dormitory", 23, 1.3, 0, 3.05))
	b:evidence("warm", b:at("generator", 11, 4, 0, 2.64))
	b:put("crate", "generator", 11, 4, 0)
	b:evidence("core3", b:at("dormitory", 53.4, 25, 0, 2.5))
	b:evidence("markR", b:onWall("stores", "e", 3, 3, 0.2))
	b.start = b:at("lift", 8, 6, 0)
	return b:finish()
end

function Chapter.play(run: any, level: any)
	local seed: Random = run.seed
	run.director:calm(20)
	run:goal("Find another way down", "The lift won't move. Follow the tunnel.")
	run:sound("power_down", level.rooms.lift.center)
	run:power("lift", "flicker")
	local him = run:monster("watcher", { gap = 1.5, close = true, first = 35 })

	run:waitRoom("pumps")
	run:save("tunnel", 4, 6, 0)
	run:goal("Drain the pump hall", "The shutter needs power, and both valves. The generator is out of fuel.")
	local crane = run:monster("silent", { first = 40, gap = 1.3 })

	-- Power ----------------------------------------------------------------------------------
	run:on("fuel", function()
		run:give("Fuel can")
		run:goal("Fill the generator", "Through the east valve room.")
	end)
	local powered = false
	run:on("generator", function(player)
		if powered then
			return
		end
		if not run:spend("Fuel can") then
			run:sound("switch", level.uses.generator.anchor.Position)
			run:say("", "It's dry. There must be fuel in the stores, on the west side.", 4, player)
			return
		end
		powered = true
	end)

	-- The valves spring back unless the other one is open too.
	local open: { [string]: number } = {}
	local grace = if run:size() > 1 then 14 else 32
	for _, side in { "west", "east" } do
		local id = "valve:" .. side
		run:on(id, function(player)
			open[side] = os.clock()
			local at = level.uses[id].anchor.Position
			run:sound("valve", at)
			run:noise(at, 40, player)
			local other = if side == "west" then "east" else "west"
			if not open[other] or os.clock() - open[other] > grace then
				run:say("", `The {side} valve is turning back. You have {grace} seconds to reach the other one.`, 4)
				run:tell("Scare", "timer", { seconds = grace, words = "VALVE CLOSING" })
			end
		end)
	end
	run:waitFor(function()
		return powered
	end)
	run:offer("generator", false)
	run:sound("generator", level.uses.generator.anchor.Position)
	run.director:calm(12)
	run:wait(2)
	run:power("hall", "on")
	run:power("stores", "on")
	run:power("tunnel", "on")
	run:save("east", 5, 8, -90)
	run:goal("Open both valves together", if run:size() > 1 then "One of you at each. They spring back." else "They spring back. Be quick.")
	run:waitFor(function()
		local a, c = open.west or -1e9, open.east or 1e9
		return math.abs(a - c) < grace
	end)
	run:offer("valve:west", false)
	run:offer("valve:east", false)
	run:tell("Scare", "timer", nil)
	run:sound("water_down", level.rooms.pumps.center)
	run:tell("Scare", "drain", { part = level.water, down = 1.2, seconds = 6 })
	run:wait(5)
	level.rooms.pumps.look = "service" -- nothing left to splash in
	level.rooms.pumps.model:SetAttribute("Step", "concrete")
	run:unlock("dormitory", true)
	run:goal("Go through the dormitory")

	-- The beds -------------------------------------------------------------------------------
	run:waitRoom("dormitory")
	run:save("pumps", 20, 6, 0)
	run:power("dorm", "flicker")
	run:goal("Go through the dormitory", "Forty-one people slept here. Count the beds.")
	run:waitFor(function()
		for _, member in run:awake() do
			local at = run:position(member)
			if member.room and member.room.id == "dormitory" and at and at.Z < level.origin.Z - 14 then
				return true
			end
		end
		return false
	end)
	run:power("dorm", "off")
	run:sound("power_down", level.rooms.dormitory.center)
	if crane.state ~= "here" then
		crane:arrive(level:at("dormitory", 28, 30, 180))
	end
	run:say("", "Everything has gone quiet. Don't look away from him.", 5)

	-- Which way ------------------------------------------------------------------------------
	run:waitRoom("fork")
	run:save("fork", 10, 16, 0)
	run:power("dorm", "flicker")
	crane:leave()
	crane.options.still = true
	him.options.still = true
	run:goal("Find the way out", "Somebody wrote it down: the lit way goes round and round.")
	local NEED = 4
	local streak: { [Player]: number } = {}
	local through = false
	local function turn(player: Player)
		player:SetAttribute("Fork", if seed:NextNumber() < 0.5 then "forkw" else "forke")
	end
	for player in run.members do
		turn(player)
	end
	run:spawn(function()
		while true do
			task.wait(0.1)
			for player, member in run.members do
				if player:GetAttribute("Fork") == nil then
					turn(player)
				end
				local at = run:position(member)
				if not at or member.out or not member.room then
					continue
				end
				local x = at.X - level.origin.X
				local went = if member.room.id == "wayw" and x < -29 then "forkw" elseif member.room.id == "waye" and x > 29 then "forke" else nil
				if went then
					local lit = player:GetAttribute("Fork") == went
					streak[player] = if lit then 0 else (streak[player] or 0) + 1
					local n = streak[player]
					Net.event("Scare"):FireClient(player, "blink", { seconds = 0.5 })
					member.last = nil
					if n >= NEED then
						through = true
						Bodies.place(player, level:at("shaft", 10, 15, 0) * CFrame.new(0, 3, 0))
						run:sound("right", nil, { volume = 0.5, pitch = 0.6 }, player)
					else
						Bodies.place(player, level:at("fork", 10, 17.4, 0) * CFrame.new(0, 3, 0))
						if lit then
							-- He tried to tell you.
							run:sound("whisper_long", nil, nil, player)
							run:say("", if seed:NextNumber() < 0.5 then "You've been here before." else "The same barrel. The same sign.", 3, player)
						else
							run:sound("groan", nil, { volume = 0.6, pitch = 1 - n * 0.1 }, player)
						end
						turn(player)
						-- He stands in the way you shouldn't take.
						if seed:NextNumber() < 0.6 then
							local side = if player:GetAttribute("Fork") == "forkw" then "wayw" else "waye"
							him:place(level:at(side, if side == "wayw" then 8 else 16, 4, if side == "wayw" then 90 else -90), 9)
						end
					end
				end
			end
		end
	end)
	run:waitFor(function()
		return through
	end)
	run:save("shaft", 10, 13, 0)
	run:goal("Climb down", "There's an old shaft. The ladder still holds.")
	run:waitUse("ladder")
	for _, player in Players:GetPlayers() do
		if run.members[player] then
			player:SetAttribute("Fork", nil)
		end
	end
	run:say("", "Three hundred rungs. You count them. You get a different number from everyone else.", 5)
	run:wait(2)
end

return Chapter
