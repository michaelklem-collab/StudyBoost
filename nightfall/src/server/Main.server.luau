--!strict
-- Boots the server.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared").Net)
Net.setup()

-- People don't block each other in corridors.
PhysicsService:RegisterCollisionGroup("Crew")
PhysicsService:CollisionGroupSetCollidable("Crew", "Crew", false)

local Services = script.Parent.Services
local Bodies = require(Services.Bodies)
local Crews = require(Services.Crews)
local Data = require(Services.Data)
local Halt = require(Services.Halt)
local Requests = require(Services.Requests)
local Store = require(Services.Store)
local Tricks = require(Services.Tricks)
local Lobby = require(script.Parent.World.Lobby)

local lobby = Lobby.build()
Bodies.home = function(player: Player): CFrame
	local run = Crews.runOf(player)
	return if run and run.level then run:seat(player) else Lobby.seat(player)
end
Bodies.start()
Crews.begin()
Halt.start(lobby)
Requests.start()
Tricks.start()
Store.start()

local ready: { [Player]: boolean } = {}
Net.event("Ready").OnServerEvent:Connect(function(player)
	if not ready[player] then
		ready[player] = true
		Data.pushAll(player)
		Crews.publish()
	end
end)
Players.PlayerRemoving:Connect(function(player)
	ready[player] = nil
end)

Data.loaded:connect(function(player, profile)
	player:SetAttribute("Beam", profile.beam)
	player:SetAttribute("Badge", profile.badge)
	player:SetAttribute("Torch", false)
	if ready[player] then
		Data.pushAll(player)
		Crews.publish()
	end
	Bodies.spawn(player)
end)
Data.start()
