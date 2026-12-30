--!nonstrict
-- Each player's saved progress: credits, unlocked vehicles, purchases.
-- Rules that keep it safe:
--   * nothing is saved until loading has succeeded, so a data store outage can never wipe anyone
--   * one server owns a profile at a time (session lock); a server that lost the lock cannot save
--   * a Robux purchase is written to the store before Roblox is told it was delivered
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Defs = require(Shared.Defs.Vehicles)
local Shop = require(Shared.Defs.Shop)
local Gear = require(Shared.Defs.Gear)
local Kits = require(Shared.Defs.Kits)
local Progress = require(Shared.Defs.Progress)
local Store = require(script.Parent.Store)
local Career = require(script.Parent.Career)
local CareerRules = require(Shared.Defs.Career)
local P = {}

local LOCK_TTL = 150 -- seconds a silent server keeps its claim
local SAVE_EVERY = 60
local KEEP_RECEIPTS = 80
local session = game.JobId
if session == nil or session == "" then
	session = "studio-" .. tostring(math.random(1, 1e9))
end
local store
local live = {} -- [player] = {data, ready, temp, dirty, order, bonus, passes}
P.live = live

local function getStore()
	if not store then
		local ok, s = pcall(DataStoreService.GetDataStore, DataStoreService, "SteelHorizon_v1")
		store = if ok then s else nil
	end
	return store
end
local function key(player): string
	return "p_" .. player.UserId
end
local function fresh()
	return { v = 1, credits = Shop.START, owned = {}, tokens = {}, perks = {}, receipts = {}, xp = 0, gear = {}, loadout = Gear.fresh(), up = {}, stats = {}, arms = {}, prefs = {}, career = Career.clean(nil), wk = { 0, 0 } }
end
-- career figures that are kept
local STATS = { "kills", "deaths", "assists", "headshots", "melee", "vehicles", "objectives", "battles", "wins", "streaks", "best", "built", "minutes", "blocks", "missions", "mastery", "days" }
local ISSTAT = {}
for _, k in STATS do
	ISSTAT[k] = true
end
local function int(n): number
	return if type(n) == "number" and n == n then math.clamp(math.floor(n), 0, 1e9) else 0
end
-- whatever is in the store becomes a complete, sane profile
local function clean(raw): any
	if type(raw) ~= "table" then
		return fresh()
	end
	local d = fresh()
	d.credits = if raw.credits == nil then Shop.START else int(raw.credits)
	for id, v in if type(raw.owned) == "table" then raw.owned else {} do
		if v == true and type(id) == "string" then
			d.owned[id] = true
		end
	end
	for t, n in if type(raw.tokens) == "table" then raw.tokens else {} do
		d.tokens[tostring(t)] = int(n)
	end
	for id, v in if type(raw.perks) == "table" then raw.perks else {} do
		if v == true and type(id) == "string" then
			d.perks[id] = true
		end
	end
	for _, r in if type(raw.receipts) == "table" then raw.receipts else {} do
		if type(r) == "string" then
			table.insert(d.receipts, r)
		end
	end
	d.xp = int(raw.xp)
	for id, v in if type(raw.gear) == "table" then raw.gear else {} do
		if v == true and type(id) == "string" then
			d.gear[id] = true
		end
	end
	d.loadout = Gear.clean(raw.loadout)
	for id, v in if type(raw.up) == "table" then raw.up else {} do
		if type(id) == "string" and type(v) == "string" and string.match(v, "^[0-3][0-3][0-3]$") then
			d.up[id] = v
		end
	end
	for id, n in if type(raw.stats) == "table" then raw.stats else {} do
		if ISSTAT[id] then
			d.stats[id] = int(n)
		end
	end
	for id, n in if type(raw.arms) == "table" then raw.arms else {} do -- eliminations by weapon
		if type(id) == "string" and #id < 40 then
			d.arms[id] = int(n)
		end
	end
	d.prefs = P.cleanPrefs(raw.prefs)
	d.career = Career.clean(raw.career)
	if type(raw.wk) == "table" then -- eliminations of one week: {week, how many}
		d.wk = { int(raw.wk[1]), int(raw.wk[2]) }
	end
	return d
end

-- settings and key bindings: small, flat, and nothing but plain values
function P.cleanPrefs(raw)
	local out, n = {}, 0
	for k, v in if type(raw) == "table" then raw else {} do
		if type(k) == "string" and #k <= 32 and utf8.len(k) and n < 90 and (type(v) == "boolean" or (type(v) == "number" and v == v and math.abs(v) < 1e6) or (type(v) == "string" and #v <= 24 and utf8.len(v))) then
			out[k] = v
			n += 1
		end
	end
	return out
end

-- The one person who gets everything for nothing (Config.FREE_ACCESS).
function P.free(player): boolean
	return Config.FREE_ACCESS[string.lower(player.Name)] == true
end
-- a one-time purchase, whether it was sold as a game pass or as a product
local function perk(s, id: string): boolean
	return s.passes[id] == true or s.data.perks[id] == true
end

-- what the owner's screen needs, and nobody else's
function P.push(player)
	local s = live[player]
	if not s or not player.Parent then
		return
	end
	local owned = {}
	for id in s.data.owned do
		table.insert(owned, id)
	end
	local gear = {}
	for id in s.data.gear do
		table.insert(gear, id)
	end
	Net.Event:FireClient(player, "Profile", { credits = s.data.credits, owned = owned, tokens = s.data.tokens, ready = s.ready, temp = s.temp, vip = perk(s, "vip") or P.free(player), arsenal = perk(s, "arsenal"), style = perk(s, "style"), free = P.free(player), xp = s.data.xp, gear = gear, loadout = P.loadoutOf(player), up = s.data.up, stats = s.data.stats, arms = s.data.arms, prefs = s.data.prefs, career = s.data.career })
	local level = Progress.at(s.data.xp)
	if player:GetAttribute("Level") ~= level then
		player:SetAttribute("Level", level)
	end
end

function P.owns(player, id: string): boolean
	local d = Defs[id]
	if type(d) ~= "table" or not d.tier then
		return false
	end
	if Shop.STARTER[id] or P.free(player) then
		return true
	end
	local s = live[player]
	return s ~= nil and (perk(s, "arsenal") or s.data.owned[id] == true)
end

-- the armoury -------------------------------------------------------------------------------
-- a weapon that is part of a soldier kit comes with it
local KITS_WITH = {} :: { [string]: { string } }
for _, id in Kits.ORDER do
	for _, w in Kits[id].arms do
		KITS_WITH[w] = KITS_WITH[w] or {}
		table.insert(KITS_WITH[w], id)
	end
end
-- has this player got an item of Defs/Gear ("weapon:AK74", "skin:gold")?
function P.has(player, k: string): boolean
	local it = Gear.ITEMS[k]
	if not it then
		return false
	elseif P.free(player) or it.price == 0 then
		return true
	end
	local s = live[player]
	if not s then
		return false
	end
	if s.data.gear[k] or (it.level and Progress.at(s.data.xp) >= it.level) or (Gear.STYLE[it.kind] and perk(s, "style")) or Career.has(s, it.feat) then
		return true
	end
	if it.kind == "weapon" then
		for _, kit in KITS_WITH[it.id] or {} do
			if s.data.owned[kit] then
				return true
			end
		end
	end
	return false
end
function P.loadoutOf(player): any
	local s = live[player]
	return Gear.clean(s and s.data.loadout, function(k)
		return P.has(player, k)
	end)
end
-- upgrade steps of one of this player's vehicles, "000" to "333"
function P.upgrades(player, id: string): string
	local s = live[player]
	return s and s.data.up[id] or "000"
end
function P.paint(player, id: string): string?
	return P.loadoutOf(player).paints[id]
end

-- saving ---------------------------------------------------------------------------------------
-- release: give up the lock as well (the player is leaving)
local function save(player, s, release: boolean?): boolean
	if s.temp then
		return true
	end
	if not s.ready or s.lost then
		return false
	end
	while s.saving do
		task.wait(0.1)
	end
	s.saving = true
	s.dirty = false
	local copy = clean(s.data)
	local mine = true
	local ok = pcall(function()
		getStore():UpdateAsync(key(player), function(old)
			if type(old) == "table" and type(old.lock) == "table" and old.lock.job ~= session then
				mine = false
				return nil -- another server has taken over: leave its data alone
			end
			mine = true
			copy.lock = if release then nil else { job = session, t = os.time() }
			return copy
		end)
	end)
	s.saving = false
	if not mine then
		s.lost = true
	end
	if not ok then
		s.dirty = true
	end
	return ok and mine
end

local function load(player)
	local s = { data = fresh(), ready = false, temp = false, dirty = false, bonus = 0, bonusXp = 0, battle = { credits = 0, xp = 0, from = 0 }, passes = {}, saved = os.clock() }
	live[player] = s
	P.push(player)
	local tries = 0
	while player.Parent and live[player] == s and not s.ready do
		tries += 1
		local got, busy
		local ok, err = pcall(function()
			local st = getStore()
			assert(st, "no data store")
			st:UpdateAsync(key(player), function(old)
				busy = false
				if type(old) == "table" and type(old.lock) == "table" and old.lock.job ~= session and os.time() - (tonumber(old.lock.t) or 0) < LOCK_TTL and tries < 7 then
					busy = true -- the previous server is still saving; try again in a moment
					return nil
				end
				got = clean(old)
				local out = clean(old)
				out.lock = { job = session, t = os.time() }
				return out
			end)
		end)
		if ok and got and not busy then
			got.credits = math.min(got.credits + s.bonus, 1e9)
			s.data, s.ready, s.bonus = got, true, 0
			if s.battle then
				s.battle.from = got.xp
				s.battle.xp -= math.floor(s.bonusXp) -- counted already
			end
			P.xp(player, s.bonusXp)
			s.bonusXp = 0
			break
		end
		if not ok and RunService:IsStudio() then
			-- Studio without "Enable Studio Access to API Services": play on, save nothing
			s.temp, s.ready = true, true
			warn("Progress is not being saved in this test session: " .. tostring(err))
			break
		end
		if tries == 3 and not busy then
			Net.Event:FireClient(player, "Toast", "Your saved progress is taking a while to load. Free vehicles are ready to use.")
		end
		task.wait(if tries < 8 then 4 else 20)
	end
	if live[player] ~= s then
		if s.ready then
			save(player, s, true) -- left while loading: hand the lock back
		end
		return
	end
	Career.catchUp(player, s)
	P.push(player)
	for _, pass in Shop.PASSES do
		if pass.pass > 0 then
			task.spawn(function()
				for _ = 1, 3 do
					local ok, has = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.pass)
					if ok then
						if has then
							s.passes[pass.id] = true
							P.push(player)
						end
						return
					end
					task.wait(5)
				end
			end)
		end
	end
end

local function pushSoon(player, s)
	if not s.pushing then
		s.pushing = true
		task.delay(0.5, function()
			s.pushing = false
			P.push(player)
		end)
	end
end

-- what this battle has brought so far, for the last screen
function P.begin(player)
	local s = live[player]
	if s then
		s.battle = { credits = 0, xp = 0, from = s.data.xp }
	end
end
function P.summary(player, won: boolean)
	local s = live[player]
	local b = s and s.battle or { credits = 0, xp = 0, from = 0 }
	return { won = won, credits = b.credits, xp = b.xp, from = b.from }
end

-- earning ----------------------------------------------------------------------------------------
function P.earn(player, amount: number)
	local s = live[player]
	if not s or amount <= 0 then
		return 0
	end
	amount = math.floor(amount * (if perk(s, "vip") or P.free(player) then 2 else 1) * Progress.multiplier((Progress.at(s.data.xp))) + 1e-6)
	if s.battle then
		s.battle.credits += amount
	end
	if s.ready then
		s.data.credits = math.min(s.data.credits + amount, 1e9)
		s.dirty = true
	else
		s.bonus += amount -- added once the profile has loaded
	end
	pushSoon(player, s)
	return amount
end

-- Experience. Reaching a level pays credits, sometimes a vehicle voucher, and opens gear.
function P.xp(player, amount: number)
	local s = live[player]
	if not s or not (amount > 0) then
		return
	end
	if s.battle then
		s.battle.xp += math.floor(amount)
	end
	if not s.ready then
		s.bonusXp += amount
		return
	end
	local before = Progress.at(s.data.xp)
	s.data.xp = math.min(s.data.xp + math.floor(amount), 1e9)
	s.dirty = true
	local level = Progress.at(s.data.xp)
	for l = before + 1, level do
		local pay = Progress.reward(l)
		s.data.credits = math.min(s.data.credits + pay, 1e9)
		local tier = Progress.VEHICLE[l]
		if tier then
			local t = tostring(tier)
			s.data.tokens[t] = (s.data.tokens[t] or 0) + 1
		end
		local new = {}
		for k, it in Gear.ITEMS do
			if it.level == l and it.price > 0 and not s.data.gear[k] then
				table.insert(new, k)
			end
		end
		Net.Event:FireClient(player, "Level", l, pay, tier, new)
	end
	pushSoon(player, s)
end

-- fixed sums, for missions and the like: no bonus on top
Career.pay = function(player, credits: number, xp: number)
	local s = live[player]
	if s then
		s.data.credits = math.min(s.data.credits + credits, 1e9)
		if s.battle then
			s.battle.credits += credits
		end
		s.dirty = true
		P.xp(player, xp)
		pushSoon(player, s)
	end
end
function P.claim(player)
	local s = live[player]
	if s and s.ready and Career.claim(player, s) then
		pushSoon(player, s)
	end
end
-- the figures for the leaderboards
local function figures(s)
	if not s.ready or s.temp then
		return nil
	end
	local _, week = CareerRules.now(os.time())
	return { kills = s.data.stats.kills or 0, wins = s.data.stats.wins or 0, xp = s.data.xp, week = if s.data.wk[1] == week then s.data.wk[2] else 0 }
end
function P.figures(player)
	return live[player] and figures(live[player])
end
P.onLeave = nil :: any

-- career figures; "best" keeps the highest, everything else adds up
function P.stat(player, id: string, n: number?)
	local s = live[player]
	if s and ISSTAT[id] then
		local was = s.data.stats[id] or 0
		s.data.stats[id] = if id == "best" then math.max(was, n or 0) else was + (n or 1)
		s.dirty = true
		if id == "kills" then
			local _, week = CareerRules.now(os.time())
			s.data.wk = { week, (if s.data.wk[1] == week then s.data.wk[2] else 0) + 1 }
		end
		Career.count(player, s, id, n or 1)
	end
end
function P.weaponKill(player, name: string)
	local s = live[player]
	if s and #name < 40 then
		s.data.arms[name] = (s.data.arms[name] or 0) + 1
		Career.kill(player, s, name)
	end
end

local function toast(player, msg)
	Net.Event:FireClient(player, "Toast", msg)
end

local function ready(player)
	local s = live[player]
	if not s or not s.ready then
		toast(player, "Your saved progress is still loading. Try again in a moment.")
		return nil
	end
	return s
end

-- spend credits, or an unlock already paid for
function P.buy(player, id)
	local d = type(id) == "string" and Defs[id]
	if type(d) ~= "table" or not d.tier or P.owns(player, id) then
		return
	end
	local s = ready(player)
	if not s then
		return
	end
	local t = tostring(d.tier)
	if d.class ~= "infantry" and (s.data.tokens[t] or 0) > 0 then
		s.data.tokens[t] -= 1
	else
		local price = Shop.price(d)
		if s.data.credits < price then
			toast(player, string.format("You need %d more credits for the %s.", price - s.data.credits, d.name))
			return
		end
		s.data.credits -= price
	end
	s.data.owned[id] = true
	s.dirty = true
	Net.Event:FireClient(player, "Unlocked", id)
	P.push(player)
end

-- something from the armoury, before its level is reached
function P.gear(player, k)
	local it = type(k) == "string" and Gear.ITEMS[k]
	if not it or P.has(player, k) then
		return
	end
	local s = ready(player)
	if not s then
		return
	end
	if s.data.credits < it.price then
		toast(player, string.format("You need %d more credits for %s.", it.price - s.data.credits, it.name))
		return
	end
	s.data.credits -= it.price
	s.data.gear[k] = true
	s.dirty = true
	Net.Event:FireClient(player, "Gear", k)
	P.push(player)
end

-- the loadout as the armoury screen wants it; whatever is not theirs is left out
P.onLoadout = nil :: any
function P.setLoadout(player, raw)
	local s = live[player]
	if not s or type(raw) ~= "table" then
		return
	end
	s.data.loadout = Gear.clean(raw, function(k)
		return P.has(player, k)
	end)
	s.dirty = true
	if P.onLoadout then
		P.onLoadout(player)
	end
	pushSoon(player, s)
end

-- one more step of armour, engine or loading gear for one vehicle
function P.upgrade(player, id, what)
	local i = if what == "armour" then 1 elseif what == "engine" then 2 elseif what == "gun" then 3 else nil
	local d = type(id) == "string" and Defs[id]
	if not i or type(d) ~= "table" or not d.tier or d.class == "infantry" then
		return
	end
	if not P.owns(player, id) then
		toast(player, "Unlock the " .. d.name .. " first.")
		return
	end
	local s = ready(player)
	if not s then
		return
	end
	local now = s.data.up[id] or "000"
	local n = (tonumber(string.sub(now, i, i)) or 0) + 1
	if n > Gear.STEPS then
		return
	end
	local price = if P.free(player) then 0 else Gear.upgradePrice(Shop.price(d), n)
	if s.data.credits < price then
		toast(player, string.format("You need %d more credits for this upgrade.", price - s.data.credits))
		return
	end
	s.data.credits -= price
	s.data.up[id] = string.sub(now, 1, i - 1) .. n .. string.sub(now, i + 1)
	s.dirty = true
	Net.Event:FireClient(player, "Upgraded", id, what, n)
	P.push(player)
end

function P.setPrefs(player, raw)
	local s = live[player]
	if s and s.ready then
		s.data.prefs = P.cleanPrefs(raw)
		s.dirty = true
	end
end

-- Robux --------------------------------------------------------------------------------------------
-- kind: "vehicle" (id), "pack" (index), "pass" (id)
function P.order(player, kind, id)
	local s = ready(player)
	if not s then
		return
	end
	-- item: a key of Shop.ITEMS
	local function prompt(item: string)
		local product = Store.id(item)
		local how = MarketplaceService.PromptProductPurchase
		if product <= 0 then
			product, how = Store.pass(item), MarketplaceService.PromptGamePassPurchase
		end
		if product <= 0 then
			toast(player, "This is not on sale yet.")
			return
		end
		local ok, err = pcall(how, MarketplaceService, player, product)
		if not ok then
			warn("Could not open the purchase window for " .. item .. ": " .. tostring(err))
			toast(player, "Roblox could not open the purchase window. Try again in a moment.")
		end
	end
	if kind == "vehicle" and type(id) == "string" and type(Defs[id]) == "table" and Defs[id].tier and Defs[id].class ~= "infantry" then
		if not P.owns(player, id) then
			s.order = id
			prompt("tier" .. Defs[id].tier)
		end
	elseif kind == "pack" and type(id) == "number" and Shop.PACKS[id] then
		prompt("pack" .. id)
	elseif kind == "pass" then
		for _, p in Shop.PASSES do
			if p.id == id and not perk(s, p.id) then
				prompt(p.id)
			end
		end
	end
end

-- put the goods into the profile; returns false for a product this game does not know
local function deliver(player, s, product: number): boolean
	local item = Store.sold(product)
	if not item then
		return false
	end
	for i, pack in Shop.PACKS do
		if item == "pack" .. i then
			s.data.credits = math.min(s.data.credits + pack.credits, 1e9)
			toast(player, string.format("%d credits added. Thank you!", pack.credits))
			return true
		end
	end
	for _, p in Shop.PASSES do
		if item == p.id then
			if s.data.perks[p.id] then -- bought twice, on two servers at once: pay it back in credits
				s.data.credits = math.min(s.data.credits + p.robux * 50, 1e9)
			end
			s.data.perks[p.id] = true
			toast(player, p.name .. " is active. Thank you!")
			return true
		end
	end
	for tier, t in Shop.TIERS do
		if item == "tier" .. tier then
			local id = s.order
			s.order = nil
			if id and Defs[id].tier == tier and not P.owns(player, id) then
				s.data.owned[id] = true
				Net.Event:FireClient(player, "Unlocked", id)
			else
				-- we no longer know which vehicle was meant: keep a voucher for any of that tier
				local k = tostring(tier)
				s.data.tokens[k] = (s.data.tokens[k] or 0) + 1
				toast(player, "You have a free tier " .. t.name .. " unlock. Pick any vehicle.")
			end
			return true
		end
	end
	return false
end

local Decision = Enum.ProductPurchaseDecision
function P.receipt(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not player then
		return Decision.NotProcessedYet
	end
	local t0 = os.clock()
	while not (live[player] and live[player].ready and Store.ready) and os.clock() - t0 < 25 do
		task.wait(0.5)
	end
	local s = live[player]
	if not s or not s.ready or s.lost then
		return Decision.NotProcessedYet -- Roblox asks again later
	end
	local id = tostring(info.PurchaseId)
	if not table.find(s.data.receipts, id) then
		if not deliver(player, s, info.ProductId) then
			warn("Unknown product " .. tostring(info.ProductId))
			return Decision.NotProcessedYet
		end
		table.insert(s.data.receipts, id)
		while #s.data.receipts > KEEP_RECEIPTS do
			table.remove(s.data.receipts, 1)
		end
		P.push(player)
	end
	-- only now is it certain that the purchase survives a crash
	return if save(player, s) then Decision.PurchaseGranted else Decision.NotProcessedYet
end

function P.start()
	Store.start()
	MarketplaceService.ProcessReceipt = P.receipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, id, bought)
		local s = live[player]
		if s and bought then
			for _, p in Shop.PASSES do
				if p.pass == id and id > 0 then
					s.passes[p.id] = true
					toast(player, p.name .. " is active. Thank you!")
					P.push(player)
				end
			end
		end
	end)
	for _, p in Players:GetPlayers() do
		task.spawn(load, p)
	end
	Players.PlayerAdded:Connect(load)
	Players.PlayerRemoving:Connect(function(player)
		local s = live[player]
		live[player] = nil
		local v = s and figures(s)
		if v and P.onLeave then
			task.spawn(P.onLeave, player, v)
		end
		if s then
			for i = 1, 4 do
				if save(player, s, true) or s.lost or not s.ready then
					break
				end
				task.wait(2 * i)
			end
		end
	end)
	-- autosave, one profile at a time; an idle profile only refreshes its lock
	task.spawn(function()
		while true do
			task.wait(5)
			for player, s in table.clone(live) do
				if s.ready and not s.temp and os.clock() - s.saved > SAVE_EVERY then
					s.saved = os.clock()
					save(player, s)
				end
			end
		end
	end)
	game:BindToClose(function()
		local left = 0
		for player, s in table.clone(live) do
			left += 1
			live[player] = nil
			task.spawn(function()
				save(player, s, true)
				left -= 1
			end)
		end
		local t0 = os.clock()
		while left > 0 and os.clock() - t0 < 25 do
			task.wait(0.1)
		end
	end)
end

return P
