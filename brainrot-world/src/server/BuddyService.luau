--!nonstrict
-- The creature that walks behind you, and riding it. What everybody has to see is in attributes of
-- the player (Buddy, BuddySkin, Riding); the clients draw it. Speed is set here, by rarity.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = ReplicatedStorage.Config
local CreatureConfig = require(Config.CreatureConfig)
local EconomyConfig = require(Config.EconomyConfig)
local Creatures = require(ReplicatedStorage.Shared.Creatures)
local Data = require(script.Parent.PlayerDataService)
local Security = require(script.Parent.SecurityService)
local B = {}
local hips = setmetatable({}, { __mode = "k" }) -- [humanoid] = its own height

local function body(player)
	local char = player.Character
	local h = char and char:FindFirstChildOfClass("Humanoid")
	return if h and h.Health > 0 then h else nil
end
local function apply(player)
	local h = body(player)
	if not h then
		return
	end
	hips[h] = hips[h] or h.HipHeight
	local id = player:GetAttribute("Riding") and player:GetAttribute("Buddy")
	if id then
		h.HipHeight = Creatures.seat(id).Y * EconomyConfig.RIDE_SCALE - 0.35
		h.WalkSpeed, h.JumpHeight = EconomyConfig.RIDE[CreatureConfig[id].Rarity], EconomyConfig.RIDE_JUMP
	else
		h.HipHeight, h.WalkSpeed, h.JumpHeight = hips[h], EconomyConfig.WALK, EconomyConfig.JUMP
	end
end
local function show(player, d)
	local c = d.creatures[d.buddy]
	local id = if c then c.id else nil
	if player:GetAttribute("Buddy") == id and player:GetAttribute("BuddySkin") == (if c then c.skin else nil) then
		return
	end
	player:SetAttribute("BuddySkin", if c then c.skin else nil)
	player:SetAttribute("Buddy", id)
	if not id then
		player:SetAttribute("Riding", nil)
	end
	apply(player)
end

local function choose(player, uid: string?)
	return Data.transact(player, nil, function(d)
		if uid and not d.creatures[uid] then
			return false, "That creature is not yours."
		end
		d.buddy = uid or ""
		return true
	end)
end
local function ride(player, on: boolean)
	if on and not player:GetAttribute("Buddy") then
		return false, "Choose a buddy in your bag first."
	elseif not body(player) then
		return false, "One moment."
	end
	player:SetAttribute("Riding", if on then true else nil)
	apply(player)
	return true
end

function B.start()
	local function character(player)
		player.CharacterAdded:Connect(function(char)
			player:SetAttribute("Riding", nil)
			char:WaitForChild("Humanoid", 10)
		end)
	end
	Players.PlayerAdded:Connect(character)
	for _, p in Players:GetPlayers() do
		character(p)
	end
	table.insert(Data.onReady, show)
	table.insert(Data.onChange, show)
	Security.on("Buddy", { "uid?" }, choose, 2, 4)
	Security.on("Ride", { "bool" }, ride, 3, 5)
end

return B
