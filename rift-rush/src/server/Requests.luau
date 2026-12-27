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
local function flag(value: any): boolean
	return type(value) == "boolean"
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
		if allowed(player, "Boop", 4) then
			Rifts.boop(player)
		end
	end)

	on("StartRift", 1, { text, whole }, function(player, world, depth)
		return Rifts.start(player, world, depth)
	end)
	on("JoinRift", 1, { whole }, Rifts.join)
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

	on("Visit", 0.5, { whole }, function(player, userId)
		local host = Players:GetPlayerByUserId(userId)
		if not host or not Data.get(host) then
			return "They aren't here right now"
		elseif Rifts.of(player) then
			return "Escape the rift first"
		end
		if host ~= player then
			Missions.progress(player, "visit", 1)
			Rewards.toast(host, `{player.DisplayName} is visiting your island!`, "info")
		end
		task.spawn(Characters.teleport, player, Islands.spawnFrame(host))
		return nil
	end)

	on("SetSetting", 5, { text, flag }, function(player, key, value)
		local profile = Data.get(player) :: Types.Profile
		if key ~= "music" and key ~= "sfx" and key ~= "lowfx" then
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
