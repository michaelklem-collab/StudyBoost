--!strict
-- Loads, keeps and saves player profiles.
--
-- Rules that protect a save:
--   * One server owns a profile at a time (a lock inside the record). Two servers can
--     never write over each other, which is also what stops item duplication.
--   * Every write goes through UpdateAsync and re-checks the lock.
--   * A trade touches two saves, which can't be written as one. So each trade has one
--     small record of its own in a second store, written exactly once: either "done" or
--     "void". Both saves are marked before that record is written and settled after it.
--     Whatever crashes in between, the next load reads the record and finishes the job
--     the same way for both players, so nothing is ever copied or lost.
--   * If a profile can't be loaded the player is asked to rejoin. They never play on
--     a blank profile that could then overwrite the real one.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared.Types)
local Net = require(Shared.Net)
local Creatures = require(Shared.Config.Creatures)
local Signal = require(Shared.Lib.Signal)
local Swap = require(Shared.Lib.Swap)

local STORE = "RiftRush_Players_v1"
local LEDGER = "RiftRush_Trades_v1"
local VERSION = 1
local AUTOSAVE = 90
local LOCK_STALE = 240 -- a lock this old belongs to a server that died
local LOCK_TRIES = 8
local LOCK_WAIT = 4

type Record = { lock: { job: string, at: number }?, data: any }
-- One trade, decided once. A void one has no other fields.
export type Deal = { void: boolean?, a: number?, b: number?, giveA: { Types.CreatureRef }?, giveB: { Types.CreatureRef }? }
type Session = { profile: Types.Profile, lost: boolean, saving: boolean }

local Data = {}
Data.loaded = Signal.new() :: Signal.Signal<Player, Types.Profile>
Data.leaving = Signal.new() :: Signal.Signal<Player, Types.Profile>

local sessions: { [Player]: Session } = {}
local job = HttpService:GenerateGUID(false)
local store: DataStore? = nil
local ledger: DataStore? = nil
local memoryLedger: { [string]: Deal } = {}
-- Players whose last save here is still being written. If they rejoin this same server,
-- the new session waits for it.
local closing: { [number]: boolean } = {}
local memory: { [string]: Record } = {} -- only used in Studio without API access

local function template(now: number): Types.Profile
	return {
		v = VERSION,
		coins = 50,
		dust = 0,
		xp = 0,
		level = 1,
		rank = 1,
		rankXp = 0,
		creatures = { blobble = { n = 1, stage = 1, muts = { none = 1 } } },
		companion = { id = "blobble", mut = "none" },
		display = { { id = "blobble", mut = "none" } },
		island = { tier = 1, theme = "sunny", deco = {}, jarAt = now },
		owned = { deco = {}, theme = { sunny = true }, trail = {}, portal = {}, title = {}, hat = {}, aura = {}, vehicle = { buggy = true }, paint = { sunset = true }, skin = {} },
		equipped = { trail = "", portal = "", title = "", hat = "", aura = "", vehicle = "buggy", paint = "sunset", skin = "" },
		boosts = { popper = 1 },
		daily = { day = 0, missions = {}, bonus = false, notes = {}, finds = {} },
		stats = {},
		milestones = {},
		sinceNew = 0,
		tutorial = 0,
		story = { page = 0 },
		wilds = { stones = { lowhum = true }, echoes = {}, best = {}, medals = {} },
		settings = { music = true, sfx = true, lowfx = false, trades = true },
		receipts = {},
	}
end

-- Adds anything a newer version of the game expects and an older save lacks.
local function fill(target: any, from: any)
	for key, value in from do
		if target[key] == nil then
			target[key] = value
		elseif type(value) == "table" and type(target[key]) == "table" and #value == 0 then
			fill(target[key], value)
		end
	end
end

local function repair(profile: Types.Profile)
	-- A creature removed from the game must not break anyone who had it out.
	if not Creatures.byId[profile.companion.id] or not profile.creatures[profile.companion.id] then
		profile.companion = { id = "blobble", mut = "none" }
	end
	for i = #profile.display, 1, -1 do
		if not Creatures.byId[profile.display[i].id] then
			table.remove(profile.display, i)
		end
	end
	for id in profile.creatures do
		if not Creatures.byId[id] then
			profile.creatures[id] = nil
		end
	end
end

local function retry<T>(tries: number, what: string, fn: () -> T): (boolean, T?)
	local wait = 1
	for attempt = 1, tries do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn(`[Data] {what} failed (try {attempt} of {tries}): {result}`)
		if attempt < tries then
			task.wait(wait)
			wait *= 2
		end
	end
	return false, nil
end

local function update(key: string, userId: number, change: (Record?) -> Record?)
	local live = store
	if live then
		live:UpdateAsync(key, function(old)
			local new = change(old :: any)
			if new == nil then
				return nil :: any
			end
			return new, { userId }
		end)
	else
		local copy = if memory[key] then HttpService:JSONDecode(HttpService:JSONEncode(memory[key])) else nil
		local new = change(copy)
		if new then
			memory[key] = HttpService:JSONDecode(HttpService:JSONEncode(new))
		end
	end
end

local function keyOf(player: Player): string
	return `p_{player.UserId}`
end

-- Records what happened to a trade, unless that is already on record. Returns what the
-- record says, which may not be what was asked for; nil means the store can't be reached.
function Data.decide(id: string, deal: Deal, users: { number }): Deal?
	local result: Deal? = nil
	local ok = retry(4, `trade {id}`, function()
		local live = ledger
		if live then
			live:UpdateAsync(`t_{id}`, function(old)
				result = (old or deal) :: any
				return result, users
			end)
		else
			memoryLedger[id] = memoryLedger[id] or deal
			result = memoryLedger[id]
		end
		return true
	end)
	return if ok then result else nil
end

-- Tidies up a record once both saves have settled it.
function Data.forget(id: string)
	local live = ledger
	if live then
		pcall(function()
			live:RemoveAsync(`t_{id}`)
		end)
	else
		memoryLedger[id] = nil
	end
end

-- Finishes this player's side of a decided trade. Returns the species new to them.
function Data.settle(userId: number, profile: Types.Profile, deal: Deal): { Types.CreatureRef }
	profile.swap = nil
	if deal.void or (deal.a ~= userId and deal.b ~= userId) then
		return {}
	end
	local giveA, giveB = deal.giveA or {}, deal.giveB or {}
	return if deal.a == userId then Swap.apply(profile, giveA, giveB) else Swap.apply(profile, giveB, giveA)
end

local function load(player: Player): Types.Profile?
	for attempt = 1, LOCK_TRIES do
		local found: any = nil
		local locked = false
		local ok = retry(4, `load {player.UserId}`, function()
			locked = false
			update(keyOf(player), player.UserId, function(old)
				local now = os.time()
				if old and old.lock and old.lock.job ~= job and now - old.lock.at < LOCK_STALE then
					locked = true
					return nil
				end
				local record: Record = old or { lock = nil, data = template(now) }
				record.lock = { job = job, at = now }
				found = record.data
				return record
			end)
			return true
		end)
		if not ok then
			return nil
		end
		if not locked and found then
			local profile = found :: Types.Profile
			fill(profile, template(os.time()))
			repair(profile)
			local swap = profile.swap
			if swap then
				-- The last server stopped mid-trade. If nothing was decided, nothing happened.
				local deal = Data.decide(swap, { void = true }, { player.UserId })
				if not deal then
					-- Can't tell yet, so hand the save back untouched and ask them to try again.
					sessions[player] = { profile = profile, lost = false, saving = false }
					Data.save(player, true)
					sessions[player] = nil
					return nil
				end
				Data.settle(player.UserId, profile, deal)
			end
			return profile
		end
		if attempt < LOCK_TRIES and player.Parent then
			task.wait(LOCK_WAIT)
		end
	end
	return nil
end

-- Writes the profile. `release` also gives up the lock. Returns whether it was saved.
function Data.save(player: Player, release: boolean?): boolean
	local session = sessions[player]
	if not session or session.lost then
		return false
	end
	while session.saving do
		task.wait()
	end
	if sessions[player] ~= session then
		return false -- they left meanwhile, and that save already gave up the lock
	end
	session.saving = true
	local written = false
	local ok = retry(if release then 5 else 3, `save {player.UserId}`, function()
		written = false
		update(keyOf(player), player.UserId, function(old)
			if old and old.lock and old.lock.job ~= job then
				session.lost = true
				return nil
			end
			written = true
			return { lock = if release then nil else { job = job, at = os.time() }, data = session.profile }
		end)
		return true
	end)
	session.saving = false
	if session.lost then
		warn(`[Data] {player.UserId} is owned by another server; not saving here`)
		player:Kick("You joined from somewhere else, so this session was closed. Your progress is safe.")
	end
	return ok and written
end

function Data.get(player: Player): Types.Profile?
	local session = sessions[player]
	return if session then session.profile else nil
end

-- Tells the player's client about changed top-level fields, e.g. push(p, "coins").
function Data.push(player: Player, ...: string)
	local profile = Data.get(player)
	if not profile then
		return
	end
	local changes: { [string]: any } = {}
	for _, key in { ... } do
		changes[key] = (profile :: any)[key]
	end
	Net.event("Profile"):FireClient(player, changes)
end

function Data.pushAll(player: Player)
	local profile = Data.get(player)
	if profile then
		local all = table.clone(profile :: any)
		all.receipts = nil
		Net.event("Profile"):FireClient(player, all)
	end
end

local function join(player: Player)
	while closing[player.UserId] do
		task.wait(0.1)
	end
	local profile = load(player)
	if not player.Parent then
		-- Left while loading. Hand the lock straight back.
		if profile then
			sessions[player] = { profile = profile, lost = false, saving = false }
			Data.save(player, true)
			sessions[player] = nil
		end
		return
	end
	if not profile then
		player:Kick("Rift Rush couldn't load your save just now. Nothing is lost. Please rejoin in a minute.")
		return
	end
	sessions[player] = { profile = profile, lost = false, saving = false }
	Data.loaded:fire(player, profile)
end

local function leave(player: Player)
	local session = sessions[player]
	if session then
		-- Listeners settle anything in progress first. They must not yield.
		closing[player.UserId] = true
		Data.leaving:fire(player, session.profile)
		Data.save(player, true)
		sessions[player] = nil
		closing[player.UserId] = nil
	end
end

function Data.start()
	local ok, result = pcall(function()
		local live = DataStoreService:GetDataStore(STORE)
		if RunService:IsStudio() then
			live:GetAsync("probe") -- throws when Studio has no API access
		end
		return live
	end)
	if ok then
		store = result
		ledger = DataStoreService:GetDataStore(LEDGER)
	elseif RunService:IsStudio() then
		warn("[Data] Studio has no DataStore access, so progress is kept in memory only.")
	else
		-- Live servers keep `store` nil only if the service itself is down at boot.
		error(`[Data] DataStoreService is unavailable: {result}`)
	end

	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(leave)
	for _, player in Players:GetPlayers() do
		task.spawn(join, player)
	end

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for player in table.clone(sessions) do
				task.spawn(Data.save, player, false)
				task.wait(0.5) -- spread writes out to stay under the request budget
			end
		end
	end)

	game:BindToClose(function()
		local waiting = 0
		for player in table.clone(sessions) do
			waiting += 1
			task.spawn(function()
				leave(player)
				waiting -= 1
			end)
		end
		local deadline = os.clock() + 25
		while waiting > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return Data
