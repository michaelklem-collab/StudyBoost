--!strict
-- What a player has done, kept for good: evidence, endings, achievements, best times.
-- Everything here is decided by the server from what it saw happen.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Lore = require(Shared.Config.Lore)
local Goals = require(Shared.Config.Goals)
local Chapters = require(Shared.Config.Chapters)
local Data = require(script.Parent.Data)

local Progress = {}

function Progress.award(player: Player, id: string)
	local profile = Data.get(player)
	local goal = Goals.achievementById[id]
	if not profile or not goal or profile.achievements[id] then
		return
	end
	profile.achievements[id] = true
	profile.owned[goal.reward] = true
	Data.push(player, "achievements", "owned")
	Net.event("Toast"):FireClient(player, "achievement", id)
end

function Progress.count(set: { [string]: boolean }): number
	local n = 0
	for _ in set do
		n += 1
	end
	return n
end

function Progress.stat(player: Player, name: string, amount: number): number
	local profile = Data.get(player)
	if not profile then
		return 0
	end
	profile.stats[name] = (profile.stats[name] or 0) + amount
	return profile.stats[name]
end

-- Returns whether it was new to them.
function Progress.evidence(player: Player, id: string): boolean
	local profile = Data.get(player)
	if not profile or not Lore.byId[id] then
		return false
	end
	local new = not profile.evidence[id]
	if new then
		profile.evidence[id] = true
		Data.push(player, "evidence")
		local n = Progress.count(profile.evidence)
		if n >= 10 then
			Progress.award(player, "evidence10")
		end
		if n >= 30 then
			Progress.award(player, "evidence30")
		end
		if n >= #Lore.list then
			Progress.award(player, "evidenceAll")
		end
		local marks = true
		for _, mark in Lore.marks do
			marks = marks and profile.evidence[mark] == true
		end
		if marks then
			Progress.award(player, "marks")
		end
	end
	Net.event("Evidence"):FireClient(player, id, new)
	return new
end

-- How many of `ids` the crew has found between them, ever.
function Progress.shared(players: { Player }, ids: { string }): number
	local n = 0
	for _, id in ids do
		for _, player in players do
			local profile = Data.get(player)
			if profile and profile.evidence[id] then
				n += 1
				break
			end
		end
	end
	return n
end

function Progress.ending(player: Player, id: string)
	local profile = Data.get(player)
	if not profile or not Goals.endingById[id] then
		return
	end
	profile.endings[id] = true
	profile.resume = 1
	Data.push(player, "endings", "resume")
	Progress.award(player, "endings1")
	local n = Progress.count(profile.endings)
	if n >= 4 then
		Progress.award(player, "endings4")
	end
	if n >= 5 then
		Progress.award(player, "endings5")
	end
end

-- Leaderboards ------------------------------------------------------------------------------

local boards: { [number]: OrderedDataStore } = {}
local cache: { [number]: { at: number, rows: any } } = {}

local function board(chapter: number): OrderedDataStore?
	if not boards[chapter] then
		local ok, store = pcall(function()
			return DataStoreService:GetOrderedDataStore(`Nightfall_Best_v1_{chapter}`)
		end)
		if not ok then
			return nil
		end
		boards[chapter] = store
	end
	return boards[chapter]
end

local names: { [number]: string } = {}
local function nameOf(id: number): string
	if not names[id] then
		local ok, name = pcall(function()
			return Players:GetNameFromUserIdAsync(id)
		end)
		names[id] = if ok then name else "Unknown"
	end
	return names[id]
end

-- The ten quickest, at most a minute old.
function Progress.board(chapter: number): { { name: string, ms: number } }
	local kept = cache[chapter]
	if kept and os.clock() - kept.at < 60 then
		return kept.rows
	end
	local rows = {}
	local store = board(chapter)
	if store then
		pcall(function()
			for _, row in store:GetSortedAsync(true, 10):GetCurrentPage() do
				table.insert(rows, { name = nameOf(tonumber(row.key) :: number), ms = row.value })
			end
		end)
	end
	cache[chapter] = { at = os.clock(), rows = rows }
	return rows
end

-- `run` says how it went: seconds, takes, crew, challenges, ran.
function Progress.finished(player: Player, chapter: number, how: any): boolean
	local profile = Data.get(player)
	if not profile then
		return false
	end
	Progress.stat(player, "chapters", 1)
	local key = tostring(chapter)
	local record = profile.best[key] == nil or how.seconds < profile.best[key]
	if record then
		profile.best[key] = how.seconds
		if how.whole then
			task.spawn(function()
				local store = board(chapter)
				if store then
					pcall(function()
						store:SetAsync(tostring(player.UserId), math.floor(how.seconds * 1000))
					end)
				end
			end)
		end
	end
	if chapter < 6 then
		profile.chapter = math.max(profile.chapter, chapter + 1)
		profile.resume = chapter + 1
	end
	Data.push(player, "best", "chapter", "resume", "stats")
	local firsts = { "signedin", "experiments", "lower", "signal", "source" }
	if firsts[chapter] then
		Progress.award(player, firsts[chapter])
	end
	if chapter == 7 then
		Progress.award(player, "shift")
	elseif chapter >= 2 and how.takes == 0 and how.whole then
		Progress.award(player, "untaken")
	end
	if how.challenges.nightmare then
		Progress.award(player, "nightmare")
	end
	if how.challenges.blackout then
		Progress.award(player, "blackout")
	end
	if chapter == 2 and not how.ran and how.whole then
		Progress.award(player, "quiet")
	end
	if how.crew >= 4 then
		Progress.award(player, "together")
	end
	local quick = true
	for _, info in Chapters.list do
		local best = profile.best[tostring(info.id)]
		quick = quick and best ~= nil and best <= info.par
	end
	if quick then
		Progress.award(player, "hurry")
	end
	return record
end

return Progress
