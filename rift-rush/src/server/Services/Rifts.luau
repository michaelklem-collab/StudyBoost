--!strict
-- Opens, lists, joins and closes rifts.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Game = require(Shared.Config.Game)
local Worlds = require(Shared.Config.Worlds)
local Boosts = require(Shared.Config.Boosts)
local Core = require(script.Parent.Parent.Rift.Core)
local Rift = require(script.Parent.Parent.Rift.Rift)
local Data = require(script.Parent.Data)
local Characters = require(script.Parent.Characters)
local Analytics = require(script.Parent.Analytics)

local Rifts = {}

local TICK = 0.1
local open: { [number]: { rift: Core.Rift, info: Configuration } } = {}
local slots: { [number]: boolean } = {}
local busy: { [Player]: boolean } = {} -- mid-teleport
local nextId = 0
local listing: Folder

function Rifts.of(player: Player): Core.Rift?
	for _, entry in open do
		if entry.rift.members[player] then
			return entry.rift
		end
	end
	return nil
end

local function count(rift: Core.Rift): number
	local n = 0
	for _ in rift.members do
		n += 1
	end
	return n
end

local function publish(entry: { rift: Core.Rift, info: Configuration })
	local rift, info = entry.rift, entry.info
	local joinable = not rift.tutorial and count(rift) < Game.MaxParty and Core.now() - rift.startedAt < Game.JoinWindow
	info:SetAttribute("Open", joinable)
	info:SetAttribute("Members", count(rift))
end

function Rifts.start(player: Player, worldId: string, depth: number): string?
	local profile = Data.get(player)
	if not profile or busy[player] or Rifts.of(player) then
		return "You're already on your way"
	end
	local tutorial = profile.tutorial == 0
	if tutorial then
		worldId, depth = "jungle", 1
	end
	local world = Worlds.byId[worldId]
	if not world or not world.open or not world.depths[depth] then
		return "That world isn't open yet"
	elseif profile.rank < world.depths[depth].rank then
		return `Reach Portal Rank {world.depths[depth].rank} first`
	end

	busy[player] = true
	nextId += 1
	local slot = 0
	while slots[slot] do
		slot += 1
	end
	slots[slot] = true
	local id = nextId
	local rift = Rift.create(id, slot, Random.new():NextInteger(1, 2 ^ 31 - 1), worldId, depth, tutorial)
	local info = Instance.new("Configuration")
	info.Name = tostring(id)
	info:SetAttribute("Host", player.DisplayName)
	info:SetAttribute("World", worldId)
	info:SetAttribute("Depth", depth)
	info:SetAttribute("ClosesAt", rift.startedAt + Game.JoinWindow)
	local entry = { rift = rift, info = info }
	Analytics.onboarding(player, if tutorial then "EnteredRift" else "FirstRealRift")
	Analytics.event(player, "RiftStarted", depth)

	task.spawn(function()
		Rift.join(rift, player)
		busy[player] = nil
	end)
	open[id] = entry
	publish(entry)
	info.Parent = listing

	if not tutorial then
		for _, other in Players:GetPlayers() do
			if other ~= player and not Rifts.of(other) then
				Net.event("Invite"):FireClient(other, id, player.DisplayName, world.name)
			end
		end
	end
	return nil
end

function Rifts.join(player: Player, id: number): string?
	local entry = open[id]
	local profile = Data.get(player)
	if not entry or not profile then
		return "That rift has closed"
	elseif busy[player] or Rifts.of(player) then
		return "You're already on your way"
	elseif profile.tutorial == 0 then
		return "Try your own portal first"
	end
	publish(entry)
	if not entry.info:GetAttribute("Open") then
		return "That rift is full or closed"
	end
	busy[player] = true
	task.spawn(function()
		Rift.join(entry.rift, player)
		busy[player] = nil
	end)
	publish(entry)
	return nil
end

function Rifts.useBoost(player: Player, id: string): string?
	local profile, boost, rift = Data.get(player), Boosts.byId[id], Rifts.of(player)
	if not profile or not boost then
		return "No such snack"
	elseif not rift then
		return "Snacks only work inside a rift"
	elseif (profile.boosts[id] or 0) < 1 then
		return "You don't have one of those"
	elseif (rift.boosts[id] or 0) > Core.now() then
		return "That one is already working"
	end
	profile.boosts[id] -= 1
	Data.push(player, "boosts")
	Rift.useBoost(rift, player, id, boost.seconds, boost.speed)
	Core.broadcast(rift, "Toast", `{player.DisplayName} shared a {boost.name}!`, "good")
	return nil
end

function Rifts.boop(player: Player)
	local rift = Rifts.of(player)
	if rift then
		Core.boop(rift, player)
	end
end

function Rifts.leaving(player: Player)
	busy[player] = nil
	local rift = Rifts.of(player)
	if rift then
		Rift.leave(rift, player, "left")
	end
end

-- Used by tests and by developers in Studio to force an event.
function Rifts.force(player: Player, event: string)
	local rift = Rifts.of(player)
	if rift then
		Rift.startEvent(rift, event)
	end
end

function Rifts.step(dt: number)
	for id, entry in table.clone(open) do
		-- One broken rift must not stop the others.
		local ok, problem: any = xpcall(function(): any
			Rift.step(entry.rift, dt)
			return nil
		end, debug.traceback)
		if not ok then
			warn(`[Rift {id}] {problem}`)
		end
		publish(entry)
		if count(entry.rift) == 0 and Core.now() - entry.rift.startedAt > 1 then
			open[id] = nil
			entry.info:Destroy()
			Rift.destroy(entry.rift)
			slots[entry.rift.slot] = nil
		end
	end
end

function Rifts.init()
	listing = Instance.new("Folder")
	listing.Name = "Rifts"
	listing.Parent = ReplicatedStorage
	listing:SetAttribute("Session", HttpService:GenerateGUID(false))
	Characters.rift = function(player)
		local rift = Rifts.of(player)
		return if rift then CFrame.new(rift.origin + rift.layout.spawn + Vector3.new(0, 4, 0)) else nil
	end
	local waited = 0
	RunService.Heartbeat:Connect(function(dt)
		waited += dt
		if waited >= TICK then
			local step = math.min(waited, 0.5)
			waited = 0
			Rifts.step(step)
		end
	end)
end

return Rifts
