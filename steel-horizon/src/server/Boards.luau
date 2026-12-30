--!nonstrict
-- The best of all servers: ordered data stores for eliminations, wins and experience, and one for
-- the eliminations of this week. Read every two minutes, written when somebody leaves and every
-- five minutes; players ask for the finished list and never touch a store.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Net = require(Shared.Net)
local Career = require(Shared.Defs.Career)
local Profile = require(script.Parent.Profile)
local B = {}
B.KINDS = { "week", "kills", "wins", "xp" }
B.EVERY = 120 -- seconds between two looks at the stores
local TOP = 25
B.lists = {} -- [kind] = { {name, value, userId} }
B.onRead = nil :: any
local stores, names, written = {}, {}, {}
local working = true

local function store(kind: string)
	local id = if kind == "week" then "SH_week_" .. (select(2, Career.now(os.time()))) else "SH_" .. kind
	if stores[kind] == nil or stores[kind].id ~= id then
		local ok, s = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, id)
		stores[kind] = { id = id, s = if ok then s else nil }
	end
	return stores[kind].s
end
local function nameOf(id: number): string
	if not names[id] then
		local p = Players:GetPlayerByUserId(id)
		local ok, name = true, p and p.Name
		if not name then
			ok, name = pcall(Players.GetNameFromUserIdAsync, Players, id)
		end
		names[id] = if ok and name then name else nil
	end
	return names[id] or "Player"
end

local function read(kind: string)
	local s = store(kind)
	if not s then
		return
	end
	local ok, page = pcall(function()
		return s:GetSortedAsync(false, TOP):GetCurrentPage()
	end)
	if ok then
		local list = {}
		for i, e in page do
			local id = tonumber(e.key) or 0
			list[i] = { nameOf(id), e.value, id }
		end
		B.lists[kind] = list
	else
		working = false
	end
end
-- the figures of one player, as far as they have moved
local function write(player, values)
	local was = written[player.UserId] or {}
	written[player.UserId] = was
	for _, kind in B.KINDS do
		local v = values[kind] or 0
		if v > 0 and v ~= was[kind] then
			local s = store(kind)
			if s and pcall(s.SetAsync, s, tostring(player.UserId), v) then
				was[kind] = v
			end
		end
	end
end
B.write = write

function B.ask(player)
	Net.Event:FireClient(player, "Boards", B.lists)
end

function B.start()
	task.spawn(function()
		while true do
			working = true
			for _, kind in B.KINDS do
				read(kind)
			end
			if B.onRead then
				B.onRead(B.lists)
			end
			task.wait(if working then B.EVERY else 300)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(300)
			for _, p in Players:GetPlayers() do
				local v = Profile.figures(p)
				if v then
					write(p, v)
				end
			end
		end
	end)
	Profile.onLeave = write
end
return B
