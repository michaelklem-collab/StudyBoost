--!strict
-- Server start-up. Order matters: remotes first, so no client ever waits on nothing.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared").Net)
Net.setup()

local Server = script.Parent
local Data = require(Server.Services.Data)
local Missions = require(Server.Services.Missions)
local Rewards = require(Server.Services.Rewards)
local Characters = require(Server.Services.Characters)
local Islands = require(Server.Services.Islands)
local Rifts = require(Server.Services.Rifts)
local Store = require(Server.Services.Store)
local Haven = require(Server.Services.Haven)
local Trades = require(Server.Services.Trades)
local Ferry = require(Server.Services.Ferry)
local Wilds = require(Server.Services.Wilds)
local Vehicles = require(Server.Services.Vehicles)
local Explore = require(Server.Services.Explore)
local Analytics = require(Server.Services.Analytics)
local Requests = require(Server.Requests)

-- Clients say when their listeners are ready; until then their first messages wait.
local ready: { [Player]: boolean } = {}

local function greet(player: Player)
	if ready[player] and Data.get(player) then
		Data.pushAll(player)
	end
end

Net.event("Ready").OnServerEvent:Connect(function(player)
	if not ready[player] then
		ready[player] = true
		greet(player)
	end
end)

-- Remember who is friends with whom, for the friend bonus. Asked once per pair.
local function noteFriends(player: Player)
	for _, other in Players:GetPlayers() do
		if other ~= player then
			local ok, friends = pcall(function()
				return player:IsFriendsWithAsync(other.UserId)
			end)
			if ok and friends then
				player:SetAttribute(`Friend{other.UserId}`, true)
				other:SetAttribute(`Friend{player.UserId}`, true)
			end
		end
	end
end

Data.loaded:connect(function(player, profile)
	Missions.refresh(player, profile)
	Rewards.welcome(player, {}) -- a trade settled while they were away may have earned something
	Islands.add(player, profile)
	Characters.publish(player)
	greet(player)
	Characters.spawn(player)
	Analytics.onboarding(player, "Spawned")
	noteFriends(player)
end)

Data.leaving:connect(function(player)
	Trades.leaving(player)
	Rifts.leaving(player)
	Islands.remove(player)
	ready[player] = nil
end)

Characters.start()
Islands.start()
Haven.start()
Wilds.start()
Vehicles.start()
Explore.start()
Ferry.start()
-- On a trading server everybody lives in town.
Characters.home = function(player: Player): CFrame
	local profile = Data.get(player)
	return if Ferry.isMarket() and profile and profile.tutorial > 0 then Haven.spawnFrame() else Islands.spawnFrame(player)
end
Rifts.init()
Store.start()
Requests.start()
Data.start()
