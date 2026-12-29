--!nonstrict
-- Meme Coins: creatures in the park fill the piggy bank, the owner empties it, and coins make
-- the park bigger.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = ReplicatedStorage.Config
local EconomyConfig = require(Config.EconomyConfig)
local W = require(Config.WorldConfig)
local Data = require(script.Parent.PlayerDataService)
local Park = require(script.Parent.ParkService)
local Security = require(script.Parent.SecurityService)
local Quests = require(script.Parent.RewardService)
local EventConfig = require(Config.EventConfig)
local E = {}

function E.limit(income: number): number
	return math.max(EconomyConfig.BANK_MIN, income * 60 * EconomyConfig.BANK_MINUTES)
end

local function collect(player)
	local i = Park.of(player)
	if not i then
		return false, "You have no park here."
	end
	if Security.distance(player, (W.PLOTS[i] * W.BANK).Position) > 26 then
		return false, "Go to your piggy bank."
	end
	return Data.transact(player, nil, function(d)
		local n = math.floor(d.bank)
		if n < 1 then
			return false, "The piggy bank is empty. Put creatures in your park!"
		end
		d.bank -= n
		d.coins += n
		d.stats.earned += n
		Quests.bump(d, "collect")
		return true, n
	end)
end

local function expand(player)
	return Data.transact(player, nil, function(d)
		local price = EconomyConfig.EXPAND[d.slots]
		if not price then
			return false, "Your park is as big as it gets for now."
		end
		if d.coins < price then
			return false, string.format("You need %d more Meme Coins.", price - d.coins)
		end
		d.coins -= price
		d.slots += 2
		return true, d.slots
	end)
end

local PREF = { music = true, sound = true, nice = true }
local function pref(player, name: string, on: boolean)
	if not PREF[name] then
		return false, "Bad request."
	end
	return Data.transact(player, nil, function(d)
		d.prefs[name] = on
		return true
	end)
end

function E.start()
	Security.on("Collect", {}, collect)
	Security.on("Expand", {}, expand, 1, 2)
	Security.on("Pref", { "id", "bool" }, pref)
	task.spawn(function()
		while true do
			local dt = task.wait(1)
			for _, player in Players:GetPlayers() do
				local d = Data.data(player)
				if d then
					local e = EventConfig.now()
					local income = Park.income(d) * (if e and e.Id == "Parade" then 2 else 1)
					Data.fill(player, income * dt, E.limit(income))
					d = Data.data(player)
					player:SetAttribute("Income", income)
					player:SetAttribute("Bank", math.floor(d.bank))
					player:SetAttribute("BankMax", E.limit(income))
				end
			end
		end
	end)
end

return E
