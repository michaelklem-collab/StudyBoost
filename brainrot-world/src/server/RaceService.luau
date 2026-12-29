--!nonstrict
-- Races round every dimension. The client says "I am at gate 4"; the server knows where gate 4 is,
-- where the player is, which gate comes next and how fast anybody can be. It also keeps the time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = ReplicatedStorage.Config
local EconomyConfig = require(Config.EconomyConfig)
local RewardConfig = require(Config.RewardConfig)
local W = require(Config.WorldConfig)
local Data = require(script.Parent.PlayerDataService)
local Rewards = require(script.Parent.RewardService)
local Security = require(script.Parent.SecurityService)
local R = {}
local running = {} -- [player] = {world, next, t0, at}

local function flat(player, p: Vector3): number
	local char = player.Character
	local root = char and char.PrimaryPart
	return if root and math.abs(root.Position.Y - p.Y) < 60 then (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(p.X, 0, p.Z)).Magnitude else math.huge
end
function R.clock(ms: number): string
	return string.format("%d:%05.2f", ms // 60000, ms % 60000 / 1000)
end
local function board()
	for _, id in W.WORLD_ORDER do
		local list = {}
		for _, p in Players:GetPlayers() do
			local d = Data.data(p)
			if d and d.race[id] then
				table.insert(list, { d.race[id], p.DisplayName })
			end
		end
		table.sort(list, function(a, b)
			return a[1] < b[1]
		end)
		local lines = {}
		for i = 1, math.min(5, #list) do
			lines[i] = i .. ".  " .. string.sub(list[i][2], 1, 12) .. "  " .. R.clock(list[i][1])
		end
		local world = workspace:FindFirstChild(if id == "Candy" then "CandyCatastrophe" else "MemeMeadows")
		local sign = world and world:FindFirstChild("Best" .. id)
		if sign then
			sign.SurfaceGui.TextLabel.Text = if #lines > 0 then table.concat(lines, "\n") else "Nobody yet.\nBe the first!"
		end
	end
end

local function start(player, id: string)
	local w = W.WORLDS[id]
	if not w or flat(player, w.RACE.gates[1]) > 26 then
		return false, "Go to the start of the race."
	end
	running[player] = { world = w, next = 2, t0 = os.clock(), at = os.clock() }
	return true, { gates = #w.RACE.gates, best = Data.data(player) and Data.data(player).race[id] }
end
local function gate(player, i: number)
	local r = running[player]
	local now = os.clock()
	if not r or i ~= r.next then
		return false, "Wrong gate."
	end
	local g = r.world.RACE.gates
	if now - r.t0 > RewardConfig.RACE_TIME then
		running[player] = nil
		return false, "Out of time."
	end
	local far = (Vector3.new(g[i].X, 0, g[i].Z) - Vector3.new(g[i - 1].X, 0, g[i - 1].Z)).Magnitude - 2 * W.GATE_R
	if flat(player, g[i]) > W.GATE_R + 14 or now - r.at < far / RewardConfig.TOP_SPEED then
		return false, "Wrong gate."
	end
	r.next, r.at = i + 1, now
	if i < #g then
		return true, { next = i + 1 }
	end
	running[player] = nil
	local time = now - r.t0
	local medal = RewardConfig.medal(g, time)
	local ok, res = Data.transact(player, nil, function(d)
		local ms = math.floor(time * 1000)
		local best = d.race[r.world.Id]
		local pay = Rewards.pay(d, { Coins = RewardConfig.pay(if medal then medal.Coins else RewardConfig.FINISH, (EconomyConfig.level(d.xp))), XP = 25, Spark = if medal then 2 else 0 })
		pay.ms, pay.medal, pay.best = ms, medal and medal.Id, not best or ms < best
		if pay.best then
			d.race[r.world.Id] = ms
		end
		d.stats.races += 1
		Rewards.bump(d, "race")
		if medal and medal.Id ~= "Bronze" then
			Rewards.bump(d, "medal")
		end
		return true, pay
	end)
	if ok then
		task.defer(board)
	end
	return ok, res
end
-- flying up to an island counts for a quest; being up there is the proof
local function landed(player, k: number)
	local n = 0
	for _, id in W.WORLD_ORDER do
		for _, q in W.WORLDS[id].ISLANDS do
			n += 1
			if n == k then
				local at = W.WORLDS[id].O + Vector3.new(q[1], q[2], q[3])
				if Security.distance(player, at) > q[4] + 10 then
					return false, "Not there."
				end
				return Data.transact(player, nil, function(d)
					Rewards.bump(d, "bounce")
					return true
				end)
			end
		end
	end
	return false, "Bad request."
end

function R.start()
	Security.on("RaceStart", { "id" }, start, 0.5, 2)
	Security.on("Gate", { "int" }, gate, 4, 6)
	Security.on("Landed", { "int" }, landed, 0.3, 2)
	table.insert(Data.onReady, function()
		task.defer(board)
	end)
	Players.PlayerRemoving:Connect(function(player)
		running[player] = nil
		task.defer(board)
	end)
end

return R
