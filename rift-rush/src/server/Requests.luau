--!strict
-- The door between clients and the server. Every message a client can send is listed
-- here with the exact argument types it must have. Anything else is dropped before any
-- game code sees it, and every player is rate limited.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared.Types)
local Net = require(Shared.Net)
local Creatures = require(Shared.Config.Creatures)
local Formulas = require(Shared.Lib.Formulas)
local Services = script.Parent.Services
local Data = require(Services.Data)
local Rewards = require(Services.Rewards)
local Missions = require(Services.Missions)
local Characters = require(Services.Characters)
local Islands = require(Services.Islands)
local Rifts = require(Services.Rifts)
local Store = require(Services.Store)
local Haven = require(Services.Haven)
local Trades = require(Services.Trades)
local Ferry = require(Services.Ferry)
local Vehicles = require(Services.Vehicles)
local Explore = require(Services.Explore)
local Swap = require(Shared.Lib.Swap)
local Analytics = require(Services.Analytics)

local Requests = {}

type Check = (any) -> boolean

local function text(value: any): boolean
	return type(value) == "string" and #value <= 40
end
local function number(value: any): boolean
	-- value == value rejects NaN, which would poison any maths it reached.
	return type(value) == "number" and value == value and math.abs(value) < 1e9
end
local function whole(value: any): boolean
	return number(value) and value % 1 == 0
end
-- User ids passed a billion long ago, so they need more room than other numbers.
local function person(value: any): boolean
	return type(value) == "number" and value % 1 == 0 and math.abs(value) < 2 ^ 53
end
local function flag(value: any): boolean
	return type(value) == "boolean"
end

-- A list of creatures, as sent for a trade or a stall: only ids we know, nothing extra.
local function creatureList(value: any): boolean
	if type(value) ~= "table" then
		return false
	end
	local count = 0
	for key, ref in value do
		count += 1
		if count > Swap.SLOTS or type(key) ~= "number" or type(ref) ~= "table" then
			return false
		elseif not text(ref.id) or not text(ref.mut) or not Creatures.byId[ref.id] then
			return false
		end
	end
	return count == #value
end
-- Copies out only the two fields we use.
local function clean(list: { any }): { Types.CreatureRef }
	local copy = {}
	for i, ref in list do
		copy[i] = { id = ref.id, mut = ref.mut }
	end
	return copy
end

-- A bucket of calls that refills over time, one per player per message.
local buckets: { [Player]: { [string]: { left: number, at: number } } } = {}

local function allowed(player: Player, name: string, perSecond: number): boolean
	local mine = buckets[player]
	if not mine then
		mine = {}
		buckets[player] = mine
	end
	local now = os.clock()
	local bucket = mine[name]
	if not bucket then
		bucket = { left = perSecond * 2, at = now }
		mine[name] = bucket
	end
	bucket.left = math.min(perSecond * 2, bucket.left + (now - bucket.at) * perSecond)
	bucket.at = now
	if bucket.left < 1 then
		return false
	end
	bucket.left -= 1
	return true
end

-- `run` returns an error to show the player, or nil if it worked, then any data.
local function on(name: string, perSecond: number, checks: { Check }, run: (Player, ...any) -> (string?, any))
	Net.request(name).OnServerInvoke = function(player: Player, ...: any): Types.Reply
		local args = { ... }
		if not allowed(player, name, perSecond) then
			return { ok = false, err = "Slow down a little" }
		end
		for i, check in checks do
			if not check(args[i]) then
				return { ok = false, err = "That didn't make sense" }
			end
		end
		if not Data.get(player) then
			return { ok = false, err = "Still loading" }
		end
		local ok, err, data = xpcall(run, function(problem)
			warn(`[Requests] {name}: {problem}\n{debug.traceback()}`)
			return problem
		end, player, table.unpack(args, 1, #checks))
		if not ok then
			return { ok = false, err = "Something went wrong. Nothing was charged." }
		end
		return { ok = err == nil, err = err, data = data }
	end
end

local function evolve(player: Player, id: string): string?
	local profile = Data.get(player)
	local entry = if profile then profile.creatures[id] else nil
	if not profile or not entry or not Creatures.byId[id] then
		return "You haven't met that one"
	end
	local cost = Formulas.evolveCost(id, entry.stage)
	if not cost then
		return "Already fully evolved"
	elseif entry.n < cost.friends then
		return `Befriend {cost.friends - entry.n} more first`
	elseif profile.coins < cost.coins or profile.dust < cost.dust then
		return "Not enough coins or dust"
	end
	Islands.settleJar(player)
	Rewards.pay(player, cost.coins, cost.dust, "Evolve")
	entry.stage += 1
	Data.push(player, "creatures")
	Characters.publish(player)
	Characters.stats(player)
	Islands.refresh(player)
	Analytics.event(player, "Evolved", entry.stage)
	return nil
end

function Requests.start()
	Net.event("Boop").OnServerEvent:Connect(function(player)
		if allowed(player, "Boop", 4) and not Vehicles.honk(player) then
			Rifts.boop(player)
		end
	end)

	on("StartRift", 1, { text, whole }, function(player, world, depth)
		if player:GetAttribute("Trading") then
			return "Finish your trade first"
		end
		return Rifts.start(player, world, depth)
	end)
	on("JoinRift", 1, { whole }, function(player, id)
		if player:GetAttribute("Trading") then
			return "Finish your trade first"
		end
		return Rifts.join(player, id)
	end)
	on("UseBoost", 2, { text }, Rifts.useBoost)

	on("Evolve", 3, { text }, evolve)
	on("SetCompanion", 3, { text, text }, function(player, id, mut)
		local profile = Data.get(player) :: Types.Profile
		local entry = profile.creatures[id]
		if not entry or not entry.muts[mut] or not Creatures.byId[id] then
			return "You haven't met that one"
		end
		profile.companion = { id = id, mut = mut }
		Data.push(player, "companion")
		Characters.publish(player)
		Characters.stats(player)
		return nil
	end)
	on("SetDisplay", 3, { text, text, flag }, Islands.setDisplay)

	on("UpgradeIsland", 1, {}, function(player)
		return Islands.upgrade(player)
	end)
	on("BuyDeco", 5, { text }, Islands.buyDeco)
	on("PlaceDeco", 5, { text, number, number, number }, Islands.placeDeco)
	on("RemoveDeco", 5, { whole }, Islands.removeDeco)
	on("SetTheme", 2, { text }, Islands.setTheme)
	on("CollectJar", 1, {}, function(player)
		return Islands.collectJar(player)
	end)

	on("BuyCosmetic", 2, { text }, Store.buyWithCoins)
	on("BuyProduct", 1, { text }, Store.prompt)
	on("EquipCosmetic", 3, { text, text }, Store.equip)

	on("ClaimMission", 3, { text }, Missions.claim)
	on("ClaimDaily", 1, {}, function(player)
		return Missions.claimBonus(player)
	end)

	on("Visit", 0.5, { person }, function(player, userId)
		local host = Players:GetPlayerByUserId(userId)
		if not host or not Data.get(host) then
			return "They aren't here right now"
		elseif Rifts.of(player) then
			return "Escape the rift first"
		elseif player:GetAttribute("Trading") then
			return "Finish your trade first"
		end
		if host ~= player then
			Missions.progress(player, "visit", 1)
			Rewards.toast(host, `{player.DisplayName} is visiting your island!`, "info")
		end
		task.spawn(Characters.teleport, player, Islands.spawnFrame(host))
		return nil
	end)

	on("GoHaven", 0.5, {}, function(player)
		if Rifts.of(player) then
			return "Escape the rift first"
		elseif player:GetAttribute("Trading") then
			return "Finish your trade first"
		end
		task.spawn(Characters.teleport, player, Haven.spawnFrame())
		return nil
	end)
	on("TakeNote", 3, { whole }, Haven.takeNote)
	on("ClaimStall", 1, { whole }, Haven.claimStall)
	on("LeaveStall", 1, {}, Haven.leaveStall)
	on("SetStall", 2, { creatureList, text }, function(player, goods, wish)
		return Haven.setStall(player, clean(goods), wish)
	end)

	on("TradeAsk", 1, { person }, Trades.ask)
	on("TradeAnswer", 2, { person, flag }, Trades.answer)
	on("TradeOffer", 5, { creatureList }, function(player, offer)
		return Trades.offer(player, clean(offer))
	end)
	on("TradeReady", 3, { flag, whole }, Trades.ready)
	on("TradeCancel", 2, {}, Trades.cancel)
	on("Travel", 0.5, {}, Ferry.travel)

	on("Drive", 1, { text }, Vehicles.summon)
	on("Board", 1, { person }, Vehicles.board)
	on("HopOut", 2, {}, Vehicles.leave)
	on("StartRace", 1, { text }, Explore.startRace)
	on("QuitRace", 1, {}, Explore.quitRace)
	on("TakeEcho", 2, { text }, Explore.takeEcho)
	on("TakeFind", 3, { whole }, Explore.takeFind)
	on("GoPlace", 0.5, { text }, Explore.travel)

	on("SetSetting", 5, { text, flag }, function(player, key, value)
		local profile = Data.get(player) :: Types.Profile
		if key ~= "music" and key ~= "sfx" and key ~= "lowfx" and key ~= "trades" then
			return "No such setting"
		end
		(profile.settings :: any)[key] = value
		Data.push(player, "settings")
		return nil
	end)

	Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)
end

return Requests
