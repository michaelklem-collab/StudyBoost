--!strict
-- Frightening your friends on purpose. The server decides whether it's allowed: only
-- people in your own crew, only if they haven't turned it off, never while something down
-- there is after them, and never twice in a minute.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Pranks = require(Shared.Config.Pranks)
local Data = require(script.Parent.Data)
local Crews = require(script.Parent.Crews)
local Bodies = require(script.Parent.Bodies)

local Tricks = {}

local sentAt: { [Player]: number } = {}
local gotAt: { [Player]: number } = {}
local shotAt: { [Player]: number } = {}
local startledAt: { [Player]: number } = {}

local function owns(player: Player, id: any, kind: string): boolean
	local item = if type(id) == "string" then Pranks.byId[id] else nil
	local profile: any = Data.get(player)
	return item ~= nil and item.kind == kind and profile ~= nil and (item.product == nil or profile.owned[id] == true)
end

-- Is anything close enough to them that being surprised would be unfair?
local function hunted(run: any, at: Vector3): boolean
	for _, monster in run.monsters do
		if monster.at and (monster.at.Position - at).Magnitude < 45 then
			return true
		end
	end
	return false
end

function Tricks.scream(player: Player, userId: any, id: any): (boolean, string?)
	local now = os.clock()
	local victim = if type(userId) == "number" then Players:GetPlayerByUserId(userId) else nil
	if not owns(player, id, "scream") then
		return false, "You don't have that one."
	elseif not victim or victim == player then
		return false, "They've gone."
	end
	local crew = Crews.of(player)
	local theirs: any = Data.get(victim)
	if not crew or Crews.of(victim) ~= crew or not theirs then
		return false, "Only people in your crew."
	elseif not theirs.settings.pranks then
		return false, `{victim.DisplayName} has turned pranks off.`
	end
	local left = Pranks.SENDER_WAIT - (now - (sentAt[player] or -1000))
	if left > 0 then
		return false, `Not yet. {math.ceil(left)} seconds.`
	elseif now - (gotAt[victim] or -1000) < Pranks.VICTIM_WAIT then
		return false, `{victim.DisplayName} is still getting over the last one.`
	end
	local run = crew.run
	if run then
		local member = run.members[victim]
		local at = member and run:position(member)
		if run.challenges.speedrun then
			return false, "Not during a speedrun."
		elseif not at or run.result or member.out or member.hidden or now < member.safeUntil then
			return false, "Not right now."
		elseif hunted(run, at) then
			return false, "Something has already got their attention."
		end
	end
	sentAt[player], gotAt[victim] = now, now
	Net.event("Prank"):FireClient(victim, id, player.DisplayName)
	return true, nil
end

-- Takes a gun out, or puts it away with nil.
function Tricks.draw(player: Player, id: any): boolean
	local profile: any = Data.get(player)
	if id == nil then
		player:SetAttribute("Gun", nil)
		return true
	elseif not owns(player, id, "gun") then
		return false
	end
	profile.gun = id
	player:SetAttribute("Gun", id)
	Data.push(player, "gun")
	return true
end

-- Whoever it's pointed at, near enough and in plain sight.
local function aimed(player: Player, run: any, root: BasePart, reach: number): Player?
	local crew = Crews.of(player)
	if not crew then
		return nil
	end
	local from = root.Position + Vector3.new(0, 1.5, 0)
	local pitch = (player:GetAttribute("Pitch") :: number?) or 0
	local way = (root.CFrame * CFrame.Angles(pitch, 0, 0)).LookVector
	local best: Player?, nearest = nil, reach
	for _, other in crew.members do
		local body = Bodies.root(other)
		if other == player or not body then
			continue
		end
		local member = run and run.members[other]
		if run and (not member or member.out or member.hidden) then
			continue
		end
		local to = body.Position + Vector3.new(0, 0.5, 0) - from
		if to.Magnitude < nearest and to.Magnitude > 0.5 and to.Unit:Dot(way) > 0.94 and (not run or run:clear(from, body.Position)) then
			best, nearest = other, to.Magnitude
		end
	end
	return best
end

function Tricks.fire(player: Player)
	local id = player:GetAttribute("Gun")
	local gun = if type(id) == "string" then Pranks.guns[id] else nil
	local root = Bodies.root(player)
	local now = os.clock()
	if not gun or not root or now - (shotAt[player] or -1000) < gun.wait then
		return
	end
	local run = Crews.runOf(player)
	local me = run and run.members[player]
	if run and (not me or me.out or me.hidden or run.result) then
		return
	end
	shotAt[player] = now
	local victim = aimed(player, run, root, gun.reach)
	if victim then
		if now - (startledAt[victim] or -1000) < gun.rest then
			victim = nil
		else
			startledAt[victim] = now
		end
	end
	for _, other in if run then run:players() else Players:GetPlayers() do
		if run or not Crews.runOf(other) then
			Net.event("Shot"):FireClient(other, player, id, victim)
		end
	end
end

function Tricks.start()
	Net.event("Fire").OnServerEvent:Connect(function(player)
		Tricks.fire(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		for _, list in { sentAt, gotAt, shotAt, startledAt } do
			list[player] = nil
		end
	end)
end

return Tricks
