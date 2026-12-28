-- How each chapter is played, start to finish, by one bot or several.

local roblox = require("@lune/roblox")
local V3 = roblox.Vector3
local Mock = require("./mock")
local Bot = require("./bot")

local Play = {}

local function must(ok: boolean, bot: any, what: string)
	if not ok then
		local run = bot:run()
		error(
			`{what} | {table.concat(bot.log, " ; ")} | at {bot:root() and bot:level() and bot:root().Position - bot:level().origin} lost {bot.lost} anchored {bot:root() and bot:root().Anchored} | objective: {run and run.objective and run.objective.text} | errors: {table.concat(
				Mock.errors,
				"\n"
			)}`,
			0
		)
	end
end

local function use(bot: any, id: string, seconds: number?)
	must(bot:use(id, seconds), bot, `use {id}`)
end

local function goto(bot: any, room: string, x: number, z: number, seconds: number?, near: number?)
	must(bot:go(bot:level():at(room, x, z).Position, near or 2, seconds or 120), bot, `go to {room} {x},{z}`)
end
Play.goto = goto
Play.use = use

function Play.started(bot: any, chapter: number): boolean
	return bot:play(30, function()
		local run = bot:run()
		return run ~= nil and run.chapter == chapter and run.level ~= nil and bot:root() ~= nil and not bot:root().Anchored
	end)
end

function Play.over(bot: any, chapter: number): boolean
	return bot:play(40, function()
		local run = bot:run()
		return run == nil or run.result ~= nil or run.chapter ~= chapter
	end)
end

-- Everything there is to pick up in this level, that can be reached now.
function Play.collect(bot: any, ids: { string })
	for _, id in ids do
		use(bot, "ev:" .. id, 200)
	end
end

Play[1] = function(bot: any)
	use(bot, "keys")
	use(bot, "door:front")
	goto(bot, "reception", 20, 14)
	use(bot, "keypad")
	must(bot:answer("marrow", "1111") == false, bot, "wrong code refused")
	must(bot:answer("marrow", "0317") == true, bot, "right code taken")
	use(bot, "fuse2")
	use(bot, "fuse1")
	use(bot, "breaker")
	Mock.run(4)
	goto(bot, "hall", 30, 4)
	use(bot, "cams", 200)
	use(bot, "pass", 200)
	use(bot, "door:stairs")
	-- Down into the dark: the walker doesn't do stairs, so help it over the edge.
	goto(bot, "stairs", 8, 9.6)
	Mock.run(0.5, function()
		if bot:run() and bot:run().chapter == 1 then
			bot:root().CFrame = bot:level():at("stairs", 8, 3, 180, -2)
		end
	end)
end

Play[2] = function(bot: any)
	goto(bot, "observation", 14, 2)
	local run = bot:run()
	use(bot, "eeg")
	-- Read the order off what the machine shows, as a person would.
	local opened = bot.opened
	must(opened ~= nil and opened.kind == "pattern", bot, "the pattern machine opens")
	local key = { ["SLEEPER 4"] = 1, ["SLEEPER 6"] = 2, ["SLEEPER 9"] = 3 }
	local answer = {}
	for i, row in opened.data.rows do
		answer[i] = key[row]
	end
	must(bot:answer("eeg", { answer[2], answer[1], answer[3] }) == false, bot, "wrong pattern refused")
	must(bot:answer("eeg", answer) == true, bot, "right pattern taken")
	use(bot, "keypad", 240)
	must(bot:answer("crane", "4142") == true, bot, "crane's code")
	use(bot, "key", 240)
	use(bot, "panel", 240)
	use(bot, "call", 240)
	bot:play(80, function()
		return bot:level().uses.board ~= nil
	end)
	use(bot, "board", 240)
	local _ = run
end

Play[3] = function(bot: any)
	goto(bot, "pumps", 20, 28, 120)
	use(bot, "fuel", 300)
	use(bot, "generator", 300)
	Mock.run(3)
	for _ = 1, 6 do
		local run = bot:run()
		if not run.level.doors.dormitory.locked then
			break
		end
		bot.speed = 15
		use(bot, "valve:west", 200)
		use(bot, "valve:east", 200)
		bot.speed = 9
		Mock.run(9)
	end
	goto(bot, "dormitory", 28, 12, 400)
	goto(bot, "fork", 10, 12, 400)
	-- Always the dark one.
	local ok = bot:play(300, function()
		local run = bot:run()
		local at = bot:root().Position - run.level.origin
		return at.Z < -70
	end, function(dt)
		local lit = bot.player:GetAttribute("Fork")
		if lit then
			local side = if lit == "forkw" then "waye" else "wayw"
			bot:step(bot:level():at(side, if side == "waye" then 21 else 3, 4).Position, 1.5, dt)
		end
	end)
	must(ok, bot, "out of the fork")
	use(bot, "ladder")
end

Play[4] = function(bot: any)
	for i = 1, 3 do
		local id = "dial" .. i
		use(bot, id, 400)
		-- Listen, and turn towards where it's clearer.
		local at, step = 88, 1
		local best, top = 88, -1
		while at <= 108 do
			local clear = bot:answer(id, at)
			if type(clear) == "number" and clear > top then
				best, top = at, clear
			end
			Mock.run(0.15)
			at += step
		end
		local done = false
		for fine = best - 1, best + 1, 0.25 do
			local clear = bot:answer(id, fine)
			Mock.run(0.15)
			if type(clear) == "number" and clear >= 0.93 then
				for _ = 1, 8 do
					if bot:answer(id, fine) == true then
						done = true
						break
					end
					Mock.run(0.15)
				end
			end
			if done then
				break
			end
		end
		must(done, bot, `tune {id}`)
	end
	Mock.run(4)
	use(bot, "cams", 400)
	-- The empty one.
	local safe
	for i = 1, 3 do
		local busy = false
		for _, monster in bot:run().monsters do
			local room = monster.at and bot:level():roomAt(monster.at.Position)
			if room and room.id == "way" .. i then
				busy = true
			end
		end
		if not busy then
			safe = i
		end
	end
	must(safe ~= nil, bot, "one passage is empty")
	must(bot:answer("cams", "way" .. safe) == true, bot, "open the safe passage")
	use(bot, "board", 500)
end

Play[5] = function(bot: any)
	goto(bot, "cavern", 30, 50, 200)
	for i = 1, 3 do
		local id = "memory" .. i
		goto(bot, id, if i == 2 then 5 else 21, 11, 300, 4)
		for k = 1, 3 do
			local use_ = `wrong:{id}:{k}`
			if bot:level().uses[use_] then
				use(bot, use_, 200)
			end
		end
		Mock.run(1)
		must(bot:level().wrongs[id] == 0, bot, `{id} put right`)
	end
	bot:play(30, function()
		return #bot:level().stones > 0 and Mock.data(bot:level().stones[1]).destroyed
	end)
	goto(bot, "source", 46, 46, 400, 3)
	use(bot, "listen", 200)
end

-- Collects the three parts and fits them. The choice is left to the caller.
Play[6] = function(bot: any)
	use(bot, "tape", 300)
	use(bot, "clock1", 200)
	use(bot, "valve", 300)
	use(bot, "key", 300)
	use(bot, "transmitter", 300)
	Mock.run(1)
end

Play[7] = function(bot: any)
	-- Go round putting right whatever is wrong.
	local target
	return bot:play(420, function()
		local run = bot:run()
		return run == nil or run.result ~= nil
	end, function(dt)
		local level = bot:level()
		if not level then
			return
		end
		if not target or not level.uses[target] then
			target = nil
			local best = math.huge
			for id in level.active or {} do
				local use_ = level.uses[id]
				if use_ and bot:root() then
					local d = (use_.anchor.Position - bot:root().Position).Magnitude
					if d < best then
						best, target = d, id
					end
				end
			end
		end
		if target and bot:step(level.uses[target].anchor.Position, 5, dt) then
			bot:press(target)
		end
	end)
end

-- Remembers the last thing the server opened for this player, as the client would.
function Play.listen(bot: any)
	Mock.as(bot.vm, function()
		Mock.game.ReplicatedStorage.Net.Open.OnClientEvent:Connect(function(kind, data)
			bot.opened = { kind = kind, data = data }
		end)
		Mock.game.ReplicatedStorage.Net.Say.OnClientEvent:Connect(function(who, text)
			bot.said = bot.said or {}
			table.insert(bot.said, `{who}: {text}`)
		end)
		Mock.game.ReplicatedStorage.Net.Scare.OnClientEvent:Connect(function(kind)
			bot.scares = bot.scares or {}
			bot.scares[kind] = (bot.scares[kind] or 0) + 1
		end)
		Mock.game.ReplicatedStorage.Net.Taken.OnClientEvent:Connect(function(kind)
			if kind then
				bot.taken = bot.taken or {}
				table.insert(bot.taken, kind)
			end
		end)
		Mock.game.ReplicatedStorage.Net.Ending.OnClientEvent:Connect(function(id)
			bot.ending = id
		end)
	end)
end

Play.V3 = V3
return Play
