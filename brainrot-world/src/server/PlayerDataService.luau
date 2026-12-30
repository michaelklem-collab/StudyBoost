--!nonstrict
-- Everything a player owns, in one document. The rules that keep it safe:
--   * every change is a transaction: it is made on a copy, the copy is checked, and only then does
--     it replace the real one. A change is either there completely or not at all.
--   * one transaction at a time per player, and a repeated request (same nonce) gets the first
--     answer again instead of happening twice.
--   * nothing is saved until loading has succeeded, so an outage can never wipe anybody.
--   * one server owns a document at a time (session lock); a server that lost it cannot save.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = ReplicatedStorage.Config
local CreatureConfig = require(Config.CreatureConfig)
local EconomyConfig = require(Config.EconomyConfig)
local FindConfig = require(Config.FindConfig)
local FusionConfig = require(Config.FusionConfig)
local MutationConfig = require(Config.MutationConfig)
local RewardConfig = require(Config.RewardConfig)
local WorldConfig = require(Config.WorldConfig)
local P = {}

local STORE, VERSION = "BrainrotWorld_v1", 1
local LOCK_TTL = 100 -- seconds a silent server keeps its claim
local SAVE_EVERY = 60
local TRIES = 5
local WAITS = 13 -- how often we ask for a document another server still holds: longer than LOCK_TTL
local KEEP_NONCES = 24
local session = if game.JobId ~= nil and game.JobId ~= "" then game.JobId else "studio-" .. tostring(math.random(1, 1e9))
local live = {} -- [player] = {data, ready, temp, dirty, busy, done, order}
P.live = live
P.onReady = {} -- functions(player, data)
P.onChange = {} -- functions(player, data), after every transaction

local store
local function getStore()
	if not store then
		local ok, s = pcall(DataStoreService.GetDataStore, DataStoreService, STORE)
		store = if ok then s else nil
	end
	return store
end
local function key(player): string
	return "p_" .. player.UserId
end

-- shape -----------------------------------------------------------------------------------------
local function fresh()
	return {
		v = VERSION,
		coins = EconomyConfig.START_COINS,
		xp = 0,
		mats = { Goo = 0, Spark = 0, Stardust = 0 },
		serial = 0, -- the last creature number given out; never goes back
		creatures = {}, -- ["c12"] = {id, stage, skin?, lock?}
		seen = {}, -- [creature id] = how many ever
		recipes = {}, -- [RecipeId] = how often
		slots = EconomyConfig.SLOTS_START,
		spots = {}, -- ["3"] = "c12"
		bank = 0,
		miles = 0, -- encyclopedia rewards received
		buddy = "", -- "c12": the creature that walks behind its owner
		shiny = {}, -- ["Cat_Gold"] = how many ever
		race = {}, -- [world] = best time in milliseconds
		quests = {}, -- three of {id, n}
		daily = { day = 0, streak = 0 }, -- the last day a gift was taken, days since 1970
		gifts = { day = 0, secs = 0, got = 0 }, -- today: seconds played, gifts taken
		eggs = {}, -- up to three of {k = kind, m = metres walked with it}
		nests = {}, -- ["2"] = when that nest has an egg again
		trophies = {}, -- [creature id] = true
		dry = 0, -- things fished since the last creature
		stats = { caught = 0, fused = 0, orbs = 0, earned = 0, quests = 0, races = 0, bonks = 0, stars = 0, bought = 0, hatched = 0, fished = 0 },
		prefs = { music = true, sound = true, nice = true },
	}
end
P.fresh = fresh
local function int(n, lo: number?, hi: number?): number
	return if type(n) == "number" and n == n then math.clamp(math.floor(n), lo or 0, hi or 1e12) else (lo or 0)
end
local function deep(v)
	if type(v) ~= "table" then
		return v
	end
	local o = {}
	for k, x in v do
		o[k] = deep(x)
	end
	return o
end
-- older documents are brought up to date step by step: MIGRATE[1] turns version 1 into 2
local MIGRATE = {}
-- whatever is in the store becomes a complete, sane document
local function clean(raw)
	local d = fresh()
	raw = if type(raw) == "table" then deep(raw) else {}
	while MIGRATE[raw.v or 1] do
		raw = MIGRATE[raw.v or 1](raw)
	end
	local function tab(k)
		return if type(raw[k]) == "table" then raw[k] else {}
	end
	d.coins = if raw.coins == nil then d.coins else int(raw.coins)
	d.xp, d.serial = int(raw.xp), int(raw.serial)
	for _, m in EconomyConfig.MATERIALS do
		d.mats[m] = int(tab("mats")[m], 0, 1e6)
	end
	for uid, c in tab("creatures") do
		local n = type(uid) == "string" and tonumber(string.match(uid, "^c(%d+)$"))
		if n and type(c) == "table" and CreatureConfig[c.id] and CreatureConfig[c.id].Id then
			d.creatures[uid] = { id = c.id, stage = int(c.stage, 1, 3), skin = if MutationConfig.isSkin(c.skin) then c.skin else nil, lock = if c.lock == true then true else nil }
			d.serial = math.max(d.serial, n)
		end
	end
	for id, n in tab("seen") do
		if CreatureConfig[id] and CreatureConfig[id].Id then
			d.seen[id] = int(n, 1)
		end
	end
	for id, n in tab("recipes") do
		if FusionConfig[id] and type(FusionConfig[id]) == "table" and FusionConfig[id].RecipeId then
			d.recipes[id] = int(n, 1)
		end
	end
	d.slots = int(raw.slots, EconomyConfig.SLOTS_START, EconomyConfig.SLOTS_MAX)
	local used = {}
	for i = 1, d.slots do
		local uid = tab("spots")[tostring(i)]
		if type(uid) == "string" and d.creatures[uid] and not used[uid] then
			used[uid] = true
			d.spots[tostring(i)] = uid
		end
	end
	d.bank = math.max(0, if type(raw.bank) == "number" and raw.bank == raw.bank then math.min(raw.bank, 1e12) else 0)
	d.miles = int(raw.miles, 0, #EconomyConfig.MILESTONES)
	d.buddy = if type(raw.buddy) == "string" and d.creatures[raw.buddy] then raw.buddy else ""
	for k, n in tab("shiny") do
		local id, skin = string.match(tostring(k), "^(%w+)_(%w+)$")
		if id and CreatureConfig[id] and CreatureConfig[id].Id and MutationConfig.isSkin(skin) then
			d.shiny[k] = int(n, 1)
		end
	end
	for _, w in { "Meadow", "Candy" } do
		local ms = tab("race")[w]
		if type(ms) == "number" and ms > 1000 then
			d.race[w] = int(ms)
		end
	end
	for _, q in tab("quests") do
		if type(q) == "table" and RewardConfig.QUEST[q.id] and #d.quests < 3 then
			table.insert(d.quests, { id = q.id, n = int(q.n, 0, RewardConfig.QUEST[q.id].Need) })
		end
	end
	for i, id in RewardConfig.START do
		if #d.quests < i then
			table.insert(d.quests, { id = id, n = 0 })
		end
	end
	d.daily = { day = int(tab("daily").day), streak = int(tab("daily").streak) }
	d.gifts = { day = int(tab("gifts").day), secs = int(tab("gifts").secs), got = int(tab("gifts").got, 0, #RewardConfig.GIFTS) }
	for _, e in tab("eggs") do
		if type(e) == "table" and FindConfig.EGG[e.k] and #d.eggs < FindConfig.EGGS_MAX then
			table.insert(d.eggs, { k = e.k, m = if type(e.m) == "number" and e.m == e.m then math.clamp(e.m, 0, FindConfig.EGG[e.k].Need) else 0 })
		end
	end
	for i = 1, #WorldConfig.NESTS do
		local t = tab("nests")[tostring(i)]
		if t then
			d.nests[tostring(i)] = int(t)
		end
	end
	for id in FindConfig.TROPHY do
		if tab("trophies")[id] == true then
			d.trophies[id] = true
		end
	end
	d.dry = int(raw.dry, 0, FindConfig.SURE)
	for k in d.stats do
		d.stats[k] = int(tab("stats")[k])
	end
	for k in d.prefs do
		d.prefs[k] = tab("prefs")[k] ~= false
	end
	return d
end
P.clean = clean

-- what must be true of every document. Returns what is wrong, or nil.
local function wrong(d, before): string?
	if not (d.coins >= 0 and d.coins % 1 == 0) then
		return "coins"
	end
	for _, m in EconomyConfig.MATERIALS do
		if not (d.mats[m] >= 0) then
			return m
		end
	end
	local n = 0
	for uid, c in d.creatures do
		n += 1
		if before and not before.creatures[uid] and tonumber(string.sub(uid, 2)) <= before.serial then
			return "creature number used twice"
		end
		if not CreatureConfig[c.id] then
			return "unknown creature"
		end
	end
	if n > EconomyConfig.BAG then
		return "too many creatures"
	end
	if d.buddy ~= "" and not d.creatures[d.buddy] then
		return "buddy"
	end
	if #d.eggs > FindConfig.EGGS_MAX then
		return "too many eggs"
	end
	local used = {}
	for i, uid in d.spots do
		if used[uid] or not d.creatures[uid] or tonumber(i) > d.slots then
			return "park place"
		end
		used[uid] = true
	end
	return nil
end
P.wrong = wrong

-- changing it ---------------------------------------------------------------------------------------
-- change(draft) returns ok, result-or-reason and must not wait for anything. The draft becomes the
-- real document only if it said ok and the document still makes sense.
function P.transact(player, nonce: string?, change): (boolean, any)
	local s = live[player]
	if not s or not s.ready then
		return false, "Your park is still loading."
	end
	if nonce and s.done[nonce] then
		return table.unpack(s.done[nonce])
	end
	if s.busy then
		return false, "One thing at a time."
	end
	s.busy = true
	local before = s.data
	local draft = deep(before)
	local ran, ok, result = pcall(change, draft)
	s.busy = false
	if not ran then
		warn("transaction failed: " .. tostring(ok))
		return false, "Something went wrong. Nothing was changed."
	end
	if not ok then
		return false, result
	end
	local why = wrong(draft, before)
	if why or live[player] ~= s or s.data ~= before then
		warn("transaction refused: " .. tostring(why))
		return false, "Something went wrong. Nothing was changed."
	end
	s.data = draft
	s.dirty = true
	if nonce then
		s.done[nonce] = { true, result }
		table.insert(s.order, nonce)
		if #s.order > KEEP_NONCES then
			s.done[table.remove(s.order, 1)] = nil
		end
	end
	P.push(player)
	for _, f in P.onChange do
		task.spawn(f, player, draft)
	end
	return true, result
end

-- helpers for use inside a transaction
function P.give(d, id: string, skin: string?): string -- a new creature with a number nobody ever had
	d.serial += 1
	local uid = "c" .. d.serial
	d.creatures[uid] = { id = id, stage = 1, skin = skin }
	d.seen[id] = (d.seen[id] or 0) + 1
	if skin then
		local k = id .. "_" .. skin
		d.shiny[k] = (d.shiny[k] or 0) + 1
	end
	return uid
end
function P.take(d, uid: string) -- out of the bag and out of the park
	d.creatures[uid] = nil
	if d.buddy == uid then
		d.buddy = ""
	end
	for i, u in d.spots do
		if u == uid then
			d.spots[i] = nil
		end
	end
end
function P.egg(d, kind: string): boolean -- one more egg, if there is room for it
	if #d.eggs >= FindConfig.EGGS_MAX then
		return false
	end
	table.insert(d.eggs, { k = kind, m = 0 })
	return true
end
function P.count(t): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end
-- experience, with coins for every level reached. Returns the new level if there is one
function P.xp(d, amount: number): number?
	local old = EconomyConfig.level(d.xp)
	d.xp += amount
	local new = EconomyConfig.level(d.xp)
	for l = old + 1, new do
		d.coins += EconomyConfig.levelPay(l)
	end
	return if new > old then new else nil
end

-- showing it -----------------------------------------------------------------------------------------
function P.push(player)
	local s = live[player]
	if not s or not s.ready then
		return
	end
	local d = s.data
	local level, into, need = EconomyConfig.level(d.xp)
	player:SetAttribute("Coins", d.coins)
	player:SetAttribute("Level", level)
	player:SetAttribute("XP", into)
	player:SetAttribute("XPNeed", need)
	for _, m in EconomyConfig.MATERIALS do
		player:SetAttribute(m, d.mats[m])
	end
	for i = 1, FindConfig.EGGS_MAX do
		player:SetAttribute("Egg" .. i, d.eggs[i] and math.floor(d.eggs[i].m))
	end
	-- the bigger lists only when something in them has changed
	if s.shown ~= d then
		s.shown = d
		ReplicatedStorage.Remotes.Sync:FireClient(player, { creatures = d.creatures, seen = d.seen, recipes = d.recipes, slots = d.slots, spots = d.spots, miles = d.miles, stats = d.stats, prefs = d.prefs, buddy = d.buddy, shiny = d.shiny, race = d.race, quests = d.quests, daily = d.daily, giftsGot = d.gifts.got, eggs = d.eggs, nests = d.nests, trophies = d.trophies, dry = d.dry, temp = s.temp })
	end
end
function P.data(player)
	local s = live[player]
	return if s and s.ready then s.data else nil
end
-- the piggy bank fills on the server's own clock; too small and too often for a transaction
function P.fill(player, amount: number, limit: number)
	local s = live[player]
	if s and s.ready and not s.busy and amount > 0 and s.data.bank < limit then
		s.data.bank = math.min(limit, s.data.bank + amount)
		s.dirty = true
	end
end

-- metres walked: every egg gets them
function P.walked(player, metres: number)
	local s = live[player]
	if not (s and s.ready and not s.busy) or metres <= 0 then
		return
	end
	for i, e in s.data.eggs do
		local need = FindConfig.EGG[e.k].Need
		if e.m < need then
			e.m = math.min(need, e.m + metres)
			s.dirty = true
			player:SetAttribute("Egg" .. i, math.floor(e.m))
		end
	end
end

-- seconds played today, counted the same way
function P.played(player, seconds: number, today: number): number
	local s = live[player]
	if not (s and s.ready and not s.busy) then
		return 0
	end
	local g = s.data.gifts
	if today > g.day then
		g.day, g.secs, g.got = today, 0, 0
		s.shown = nil
		P.push(player)
	end
	g.secs += seconds
	s.dirty = true
	return g.secs
end

-- loading and saving ------------------------------------------------------------------------------------
local function load(player, s)
	local st = getStore()
	local wait_ = 1
	for try = 1, WAITS do
		if not st then
			break
		end
		local taken = false
		local ok, doc = pcall(function()
			return st:UpdateAsync(key(player), function(old)
				old = if type(old) == "table" then old else {}
				local lock = old.lock
				if type(lock) == "table" and lock.id ~= session and os.time() - (lock.at or 0) < LOCK_TTL then
					taken = true
					return nil -- another server still has it: leave it alone
				end
				taken = false
				old.lock = { id = session, at = os.time() }
				return old
			end)
		end)
		if live[player] ~= s then -- left while loading: give the claim back
			if ok and not taken then
				pcall(function()
					st:UpdateAsync(key(player), function(old)
						if type(old) ~= "table" or type(old.lock) ~= "table" or old.lock.id ~= session or live[player] then
							return nil
						end
						old.lock = nil
						return old
					end)
				end)
			end
			return
		end
		if ok and not taken then
			s.data, s.temp = clean(if type(doc) == "table" then doc.data else nil), false
			break
		end
		if try >= TRIES and not taken then
			break
		end
		task.wait(wait_)
		wait_ = math.min(wait_ * 2, 12)
	end
	if live[player] ~= s then
		return
	end
	if not s.data then -- play on, but never write over what could not be read
		s.data, s.temp = clean(nil), true
		warn("no saved data for " .. player.Name .. "; this visit is not saved")
	end
	s.ready = true
	for _, f in P.onReady do
		f(player, s.data)
	end
	P.push(player)
end

function P.save(player, s, leaving: boolean?): boolean
	if not s.ready or s.temp or s.lost then
		return false
	end
	if not s.dirty and not leaving then
		-- nothing new: only keep the claim alive
		if os.clock() - (s.savedAt or 0) < LOCK_TTL / 2 then
			return true
		end
	end
	if s.saving then
		if not leaving then
			return false
		end
		while s.saving do
			task.wait(0.1)
		end
	end
	s.saving = true
	local st = getStore()
	local wait_ = 0.5
	local done = false
	for _ = 1, TRIES do
		local lost = false
		local data = s.data -- a finished document; a transaction replaces it and never changes it halfway
		s.dirty = false
		local ok = st ~= nil and pcall(function()
			st:UpdateAsync(key(player), function(old)
				old = if type(old) == "table" then old else {}
				if type(old.lock) == "table" and old.lock.id ~= session then
					lost = true
					return nil
				end
				lost = false
				old.data = deep(data)
				old.lock = if leaving then nil else { id = session, at = os.time() }
				return old
			end)
		end)
		if lost then
			s.lost = true
			warn("another server has taken over " .. player.Name)
			break
		end
		if ok then
			done, s.savedAt = true, os.clock()
			break
		end
		s.dirty = true
		task.wait(wait_)
		wait_ *= 2
	end
	s.saving = false
	return done
end
-- for the moments that matter, such as a fusion: do not wait for the next round
function P.saveSoon(player)
	local s = live[player]
	if s and not s.soon then
		s.soon = true
		task.delay(2, function()
			s.soon = false
			if live[player] == s then
				P.save(player, s)
			end
		end)
	end
end

local leaving = 0 -- final saves still on their way
local function add(player)
	if live[player] then
		return
	end
	local s = { ready = false, dirty = false, busy = false, done = {}, order = {} }
	live[player] = s
	load(player, s)
end
local function remove(player)
	local s = live[player]
	if s then
		live[player] = nil
		leaving += 1
		pcall(P.save, player, s, true)
		leaving -= 1
	end
end

function P.start()
	Players.PlayerAdded:Connect(add)
	Players.PlayerRemoving:Connect(remove)
	for _, p in Players:GetPlayers() do
		task.spawn(add, p)
	end
	task.spawn(function()
		while true do
			task.wait(SAVE_EVERY)
			for player, s in table.clone(live) do
				task.spawn(P.save, player, s)
			end
		end
	end)
	game:BindToClose(function()
		for player in table.clone(live) do
			task.spawn(remove, player)
		end
		local t0 = os.clock()
		while leaving > 0 and os.clock() - t0 < 25 do
			task.wait(0.1)
		end
	end)
	_ = RunService
end

return P
