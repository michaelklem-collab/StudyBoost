--!strict
-- The Sky Ferry: moves players between normal servers and trading servers.
--
-- A trading server is this same game in a reserved server where everyone starts in
-- Skyhaven. Each one lists itself in a memory store with its player count, so the ferry
-- can fill one busy market instead of opening many empty ones.

local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Data = require(script.Parent.Data)
local Rewards = require(script.Parent.Rewards)

local Ferry = {}

local LIST = "RiftRush_Markets_v1"
local LISTED = 75 -- seconds a server stays listed after its last word
local BEAT = 25
local KEEP_FREE = 2 -- places left for friends of whoever is there

local myId: string? = nil
local leaving: { [Player]: boolean } = {}

function Ferry.isMarket(): boolean
	return Workspace:GetAttribute("Market") == true
end

local function list(): MemoryStoreSortedMap
	return MemoryStoreService:GetSortedMap(LIST)
end

local function beat()
	local id = myId
	if id then
		pcall(function()
			list():SetAsync(id, { players = #Players:GetPlayers() }, LISTED)
		end)
	end
end

-- The first traveller to arrive tells a reserved server which listing it is. Only a
-- reserved server listens, so nobody can turn a public one into a market.
local function arrived(player: Player)
	if myId or game.PrivateServerId == "" or game.PrivateServerOwnerId ~= 0 then
		return
	end
	local ok, joined = pcall(function()
		return player:GetJoinData()
	end)
	local data: any = if ok and joined then joined.TeleportData else nil
	local id = if type(data) == "table" then data.market else nil
	if type(id) == "string" and #id <= 40 then
		myId = id
		Workspace:SetAttribute("Market", true)
		beat()
	end
end

local function findMarket(): string
	local best: string? = nil
	local most = -1
	local ok, entries = pcall(function()
		return list():GetRangeAsync(Enum.SortDirection.Ascending, 100)
	end)
	if ok and entries then
		for _, entry in entries do
			local count = if type(entry.value) == "table" then tonumber(entry.value.players) or 0 else 0
			if count > most and count < Players.MaxPlayers - KEEP_FREE then
				best, most = entry.key, count
			end
		end
	end
	if best then
		return best
	end
	local id = HttpService:GenerateGUID(false)
	pcall(function()
		-- List it straight away, so others setting off now go to the same place.
		list():SetAsync(id, { players = 1 }, LISTED)
	end)
	return id
end

-- To a trading server, or back to a normal one. Yields.
function Ferry.travel(player: Player): string?
	if RunService:IsStudio() then
		return "The ferry flies once the game is published. You can trade right here for now"
	elseif player:GetAttribute("Rift") ~= nil then
		return "Escape the rift first"
	elseif player:GetAttribute("Trading") then
		return "Finish your trade first"
	elseif leaving[player] then
		return "The ferry is on its way"
	end
	leaving[player] = true
	local options = Instance.new("TeleportOptions")
	if not Ferry.isMarket() then
		local id = findMarket()
		options.ReservedServerId = id
		options:SetTeleportData({ market = id })
	end
	-- Save first. Leaving saves again and hands the lock over to the next server.
	Data.save(player)
	local ok, problem = pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, { player }, options)
	end)
	if not ok then
		leaving[player] = nil
		warn(`[Ferry] {problem}`)
		return "The ferry couldn't take off. Try again in a moment"
	end
	Net.event("Teleporting"):FireClient(player, Vector3.zero)
	task.delay(20, function()
		leaving[player] = nil
	end)
	return nil
end

function Ferry.start()
	Workspace:SetAttribute("Market", false)
	for _, player in Players:GetPlayers() do
		arrived(player)
	end
	Players.PlayerAdded:Connect(arrived)
	Players.PlayerRemoving:Connect(function(player)
		leaving[player] = nil
	end)
	TeleportService.TeleportInitFailed:Connect(function(player: Player)
		leaving[player] = nil
		if player.Parent then
			Rewards.toast(player, "The ferry couldn't take off. Try again in a moment", "bad")
		end
	end)
	task.spawn(function()
		while true do
			task.wait(BEAT)
			beat()
		end
	end)
end

return Ferry
