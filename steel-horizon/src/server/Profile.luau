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
local Net = require(Shared.Net)
local Defs = require(Shared.Defs.Vehicles)
local Shop = require(Shared.Defs.Shop)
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
	return { v = 1, credits = Shop.START, owned = {}, tokens = {}, receipts = {} }
end
local function int(n): number
	return if type(n) == "number" and n == n then math.clamp(math.floor(n), 0, 1e9) else 0
end
-- whatever is in the store becomes a complete, sane profile
local function clean(raw)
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
	for _, r in if type(raw.receipts) == "table" then raw.receipts else {} do
		if type(r) == "string" then
			table.insert(d.receipts, r)
		end
	end
	return d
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
	Net.Event:FireClient(player, "Profile", { credits = s.data.credits, owned = owned, tokens = s.data.tokens, ready = s.ready, temp = s.temp, vip = s.passes.vip == true, arsenal = s.passes.arsenal == true })
end

function P.owns(player, id: string): boolean
	local d = Defs[id]
	if type(d) ~= "table" or not d.tier then
		return false
	end
	if d.tier <= 1 then
		return true
	end
	local s = live[player]
	return s ~= nil and (s.passes.arsenal == true or s.data.owned[id] == true)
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
	local s = { data = fresh(), ready = false, temp = false, dirty = false, bonus = 0, passes = {}, saved = os.clock() }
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

-- earning ----------------------------------------------------------------------------------------
function P.earn(player, amount: number)
	local s = live[player]
	if not s or amount <= 0 then
		return 0
	end
	amount = math.floor(amount * (if s.passes.vip then 2 else 1))
	if s.ready then
		s.data.credits = math.min(s.data.credits + amount, 1e9)
		s.dirty = true
	else
		s.bonus += amount -- added once the profile has loaded
	end
	if not s.pushing then
		s.pushing = true
		task.delay(0.5, function()
			s.pushing = false
			P.push(player)
		end)
	end
	return amount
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

-- Robux --------------------------------------------------------------------------------------------
-- kind: "vehicle" (id), "pack" (index), "pass" (id)
function P.order(player, kind, id)
	local s = ready(player)
	if not s then
		return
	end
	local function prompt(product, how)
		if not product or product <= 0 then
			toast(player, "This is not on sale yet.")
			return
		end
		pcall(how, MarketplaceService, player, product)
	end
	if kind == "vehicle" and type(id) == "string" and type(Defs[id]) == "table" and Defs[id].tier and Defs[id].tier > 1 and Defs[id].class ~= "infantry" then
		if not P.owns(player, id) then
			s.order = id
			prompt(Shop.TIERS[Defs[id].tier].product, MarketplaceService.PromptProductPurchase)
		end
	elseif kind == "pack" and type(id) == "number" and Shop.PACKS[id] then
		prompt(Shop.PACKS[id].product, MarketplaceService.PromptProductPurchase)
	elseif kind == "pass" then
		for _, p in Shop.PASSES do
			if p.id == id and not s.passes[p.id] then
				prompt(p.pass, MarketplaceService.PromptGamePassPurchase)
			end
		end
	end
end

-- put the goods into the profile; returns false for a product this game does not know
local function deliver(player, s, product: number): boolean
	for _, pack in Shop.PACKS do
		if pack.product == product then
			s.data.credits = math.min(s.data.credits + pack.credits, 1e9)
			toast(player, string.format("%d credits added. Thank you!", pack.credits))
			return true
		end
	end
	for tier, t in Shop.TIERS do
		if t.product > 0 and t.product == product then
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
	while not (live[player] and live[player].ready) and os.clock() - t0 < 25 do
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

-- the game's owner may hand themselves credits to try things out (host console)
function P.isOwner(player): boolean
	if RunService:IsStudio() then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User then
		return game.CreatorId == player.UserId
	end
	local ok, rank = pcall(player.GetRankInGroup, player, game.CreatorId)
	return ok and rank == 255
end
function P.gift(player, credits: number)
	local s = live[player]
	if s and s.ready and P.isOwner(player) then
		s.data.credits = math.min(s.data.credits + credits, 1e9)
		s.dirty = true
		P.push(player)
	end
end

function P.start()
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
