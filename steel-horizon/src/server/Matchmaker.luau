--!nonstrict
-- Lobby servers and battle servers. Both are this same place; what a server does is decided once:
--   lobby   an ordinary public server of the published game: the hall and the queues, no battle
--   battle  a reserved server a lobby has opened: battles, one after the other, no hall
--   both    everything in one server: Studio, private servers, or when teleporting does not work
-- A queue leaves when its countdown is over: into a battle of that mode that has room, otherwise
-- into a new one. Which battles exist is kept in memory stores, written by the servers themselves;
-- players never carry anything that decides something.
local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Modes = require(Shared.Defs.Modes)
local Net = require(Shared.Net)
local Q = {}
Q.WAIT = 20 -- seconds from the first player in a queue until it leaves
Q.FULL = 5 -- so many when a queue has FEW players or more
Q.FEW = 8
Q.LATE = 30 -- still here after so long: the teleport has failed
local BEAT = 10 -- how often a battle server says that it is there
local folder
Q.onAlone = nil :: any -- (mode): teleporting does not work, play it here

local function role(): string
	if RunService:IsStudio() or not Config.MATCHMAKING then
		return "both"
	elseif game.PrivateServerId ~= "" then
		return if game.PrivateServerOwnerId == 0 then "battle" else "both" -- else somebody's own private server
	end
	return "lobby"
end
Q.role = role()

local function now(): number
	return workspace:GetServerTimeNow()
end
local function max(): number
	return math.min(Config.TEAM_SIZE * 2, math.max(Players.MaxPlayers, 1))
end
local function rooms(mode: string)
	return MemoryStoreService:GetSortedMap("SH_rooms_" .. mode)
end
local function taken(v): number -- people there and people on their way
	return v.n + (if now() - (v.claimAt or 0) < 30 then v.claim or 0 else 0)
end

-- queues -----------------------------------------------------------------------------------
local queue = {} -- [player] = mode
local leaves = {} -- [mode] = server time
local travelling = {} -- [player] = {mode, since, tries}
local broken = 0 -- teleports that failed in a row

function Q.join(player, mode: string)
	if queue[player] == mode or travelling[player] then
		return
	end
	queue[player] = mode
	player:SetAttribute("ModePick", mode)
	Q.publish()
end
function Q.leave(player)
	queue[player] = nil
	if not travelling[player] then
		player:SetAttribute("ModePick", nil)
	end
	Q.publish()
end
function Q.gone(player)
	queue[player], travelling[player] = nil, nil
	Q.publish()
end
local function waiting(mode: string): { Player }
	local list = {}
	for p, m in queue do
		if m == mode and p.Parent then
			table.insert(list, p)
		end
	end
	return list
end
function Q.publish()
	for _, mode in Modes.ORDER do
		local n = #waiting(mode)
		if n == 0 then
			leaves[mode] = nil
		else
			leaves[mode] = math.min(leaves[mode] or math.huge, now() + (if n >= Q.FEW then Q.FULL else Q.WAIT))
		end
		folder:SetAttribute("Wait" .. mode, n)
		folder:SetAttribute("Go" .. mode, leaves[mode])
	end
end

-- a battle of this mode with room for so many; the places are claimed in the same step
local function find(mode: string, n: number): string?
	local map = rooms(mode)
	local ok, list = pcall(map.GetRangeAsync, map, Enum.SortDirection.Descending, 30)
	if not ok then
		return nil
	end
	table.sort(list, function(a, b) -- the fullest first
		return taken(a.value) > taken(b.value)
	end)
	for _, e in list do
		if taken(e.value) + n <= e.value.max then
			local good, v = pcall(map.UpdateAsync, map, e.key, function(old, sort)
				if type(old) ~= "table" or taken(old) + n > old.max then
					return nil
				end
				old.claim = (if now() - (old.claimAt or 0) < 30 then old.claim or 0 else 0) + n
				old.claimAt = now()
				return old, sort
			end, 45)
			if good and type(v) == "table" then
				return e.key
			end
		end
	end
	return nil
end
-- a new battle server: it starts by itself when the first player is sent to an id nobody has used
local function open(mode: string, n: number): string?
	local id = HttpService:GenerateGUID(false)
	local list = Modes[mode].maps
	local info = MemoryStoreService:GetHashMap("SH_info")
	local ok, err = pcall(info.SetAsync, info, id, { mode = mode, map = list[math.random(#list)] }, 24 * 3600)
	if not ok then -- the new server would not know what to play
		warn("Could not open a battle server: " .. tostring(err))
		return nil
	end
	local map = rooms(mode)
	pcall(map.SetAsync, map, id, { n = 0, max = max(), claim = n, claimAt = now() }, 60, now())
	return id
end

local function back(player, why: string?)
	travelling[player] = nil
	if player.Parent then
		player:SetAttribute("Travel", nil)
		player:SetAttribute("ModePick", nil)
		if why then
			Net.Event:FireClient(player, "Toast", why)
		end
	end
end
local function alone(mode: string)
	Q.role = "both"
	folder:SetAttribute("Role", "both")
	for p in table.clone(travelling) do
		back(p)
	end
	table.clear(queue)
	Q.publish()
	Q.onAlone(mode)
end
local function depart(mode: string, group: { Player })
	for _, p in group do
		queue[p] = nil
		travelling[p] = { mode = mode, since = now() }
		p:SetAttribute("Travel", true)
	end
	Q.publish()
	local id = find(mode, #group) or open(mode, #group)
	local ok, err = id ~= nil, "no server"
	if id then
		local here = {}
		for _, p in group do
			if p.Parent then
				table.insert(here, p)
			end
		end
		if #here == 0 then
			return
		end
		local o = Instance.new("TeleportOptions")
		o.ReservedServerId = id
		o:SetTeleportData({ room = id })
		ok, err = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, here, o)
	end
	if not ok then
		warn("Matchmaking: " .. tostring(err))
		broken += 1
		if broken >= 2 then
			alone(mode)
			return
		end
		for _, p in group do -- once more, from the front
			back(p)
			if p.Parent then
				Q.join(p, mode)
			end
		end
		leaves[mode] = now() + 3
		Q.publish()
	end
end

local function second()
	Q.publish()
	for _, mode in Modes.ORDER do
		if leaves[mode] and now() >= leaves[mode] then
			local all = waiting(mode)
			local most = max()
			leaves[mode] = nil
			for i = 1, #all, most do
				task.spawn(depart, mode, table.move(all, i, math.min(#all, i + most - 1), 1, {}))
			end
		end
	end
	for p, t in table.clone(travelling) do
		if now() - t.since > Q.LATE then
			broken += 1
			if broken >= 2 then
				alone(t.mode)
				return
			end
			back(p, "That battle could not be reached. Please choose again.")
		end
	end
end

-- from a battle back into any lobby
function Q.home(player)
	if player:GetAttribute("Travel") then
		return
	end
	player:SetAttribute("Travel", true)
	task.spawn(function()
		local o = Instance.new("TeleportOptions")
		o.ForcePublicServer = true
		local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, { player }, o)
		if not ok then
			warn("Way back to the lobby: " .. tostring(err))
		end
		task.wait(if ok then Q.LATE else 0)
		if player.Parent then
			player:SetAttribute("Travel", nil)
			Net.Event:FireClient(player, "Toast", "The lobby could not be reached. Try again in a moment.")
		end
	end)
end

-- What this battle server was opened for. Its number is the id the lobby made up; should Roblox
-- ever number it differently, the first player brings the id along. It only opens a note that a
-- lobby server has written, so a made-up one is worth nothing.
function Q.order(): (string?, string?)
	local info = MemoryStoreService:GetHashMap("SH_info")
	for _ = 1, 8 do
		local ids = { game.PrivateServerId }
		for _, p in Players:GetPlayers() do
			local ok, d = pcall(p.GetJoinData, p)
			local room = ok and type(d) == "table" and type(d.TeleportData) == "table" and d.TeleportData.room
			if type(room) == "string" and #room < 60 then
				table.insert(ids, room)
			end
		end
		for _, id in ids do
			local ok, room = pcall(info.GetAsync, info, id)
			if ok and type(room) == "table" and Modes[room.mode] then
				Q.id = id
				return room.mode, room.map
			end
		end
		task.wait(1)
	end
	return nil, nil
end
-- a battle server says what is being played here and how many places are left
local told = nil
function Q.beat(mode: string)
	if not Q.id then
		return
	end
	if told and told ~= mode then -- another mode has been voted for
		local old = rooms(told)
		pcall(old.RemoveAsync, old, Q.id)
	end
	told = mode
	local map = rooms(mode)
	pcall(map.UpdateAsync, map, Q.id, function(old)
		local v = if type(old) == "table" then old else { claim = 0, claimAt = 0 }
		v.n, v.max = #Players:GetPlayers(), max()
		return v, now()
	end, 45)
end

function Q.start(match, modeNow: () -> string)
	folder = match
	folder:SetAttribute("Role", Q.role)
	if Q.role == "lobby" then
		TeleportService.TeleportInitFailed:Connect(function(player, result, message)
			local t = travelling[player]
			if t then
				warn("Teleport failed: " .. tostring(result) .. " " .. tostring(message))
				back(player, "That battle is full or closed. Looking for another one.")
				Q.join(player, t.mode)
			end
		end)
		task.spawn(function()
			while Q.role == "lobby" do
				second()
				task.wait(1)
			end
		end)
	elseif Q.role == "battle" then
		task.spawn(function()
			while true do
				Q.beat(modeNow())
				task.wait(BEAT)
			end
		end)
		game:BindToClose(function()
			if told then
				local map = rooms(told)
				pcall(map.RemoveAsync, map, Q.id)
			end
		end)
	end
end
return Q
