--!strict
-- Skyhaven: the open town everybody shares. Builds it, runs the market stalls and the
-- daily lost notes, and catches anyone who falls off the world.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared.Types)
local Game = require(Shared.Config.Game)
local Plan = require(Shared.Config.Haven)
local Creatures = require(Shared.Config.Creatures)
local Scenery = require(Shared.Lib.Scenery)
local Data = require(script.Parent.Data)
local Missions = require(script.Parent.Missions)
local Rewards = require(script.Parent.Rewards)
local Characters = require(script.Parent.Characters)

local Haven = {}

Haven.SHOWN = 4 -- creatures on one counter

local stalls: { Configuration } = {}
local C = Scenery.colors

-- Building ----------------------------------------------------------------------------

local function build()
	local town = Instance.new("Model")
	town.Name = "Skyhaven"
	local center = Plan.center

	local function group(name: string): Model
		local model = Instance.new("Model")
		model.Name = name
		model.Parent = town
		return model
	end

	local plaza = group("Plaza")
	Scenery.islet(plaza, center, Plan.plaza, "plaza")
	Scenery.fountain(plaza, center)
	for i = 1, 8 do
		local a = math.rad(i * 45 - 22.5)
		local at = center * CFrame.new(math.cos(a) * 61, 0, math.sin(a) * 61)
		Scenery.lamp(plaza, CFrame.lookAt(at.Position, center.Position))
		-- Flags from lamp to lamp.
		local b = math.rad(i * 45 + 22.5)
		Scenery.bunting(plaza, (at * CFrame.new(0, 9.2, 0)).Position, (center * CFrame.new(math.cos(b) * 61, 9.2, math.sin(b) * 61)).Position)
		-- Planters between the stalls.
		local c = math.rad(i * 45)
		if i % 2 == 1 then
			local bed = center * CFrame.new(math.cos(c) * 54, 0, math.sin(c) * 54)
			Scenery.part(plaza, Vector3.new(1.2, 8, 8), bed * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.pi / 2), C.cream, { shape = Enum.PartType.Cylinder, mat = Enum.Material.Marble })
			Scenery.props.blossom(plaza, bed * CFrame.new(0, 1.1, 0), 0.95)
			Scenery.props.flowers(plaza, bed * CFrame.new(1.6, 1.1, 1.6), 1)
		end
		Scenery.props.bench(plaza, CFrame.lookAt((center * CFrame.new(math.cos(a) * 17, 0, math.sin(a) * 17)).Position, center.Position), 0.9)
	end
	for i = 1, Plan.stalls do
		local model = group(`Stall{i}`)
		Scenery.stall(model, Plan.stall(i), i)
	end

	for _, quarter in Plan.quarters do
		local model = group(quarter.id)
		local at = center * CFrame.new(quarter.pos)
		local inward = CFrame.lookAt(at.Position, center.Position)
		Scenery.islet(model, at, quarter.radius, if quarter.id == "gate" then "temple" else "garden")
		local out = quarter.pos.Unit
		Scenery.bridge(model, center.Position + out * (Plan.plaza - 1.5), at.Position - out * (quarter.radius - 1.5), 11)
		-- A gateway where the bridge lands.
		local gate = inward * CFrame.new(0, 0, -(quarter.radius - 5))
		for _, x in { -6.4, 6.4 } do
			Scenery.part(model, Vector3.new(1.4, 11, 1.4), gate * CFrame.new(x, 5.5, 0), C.bark, { mat = Enum.Material.Wood })
			Scenery.props.flowers(model, gate * CFrame.new(x, 0, 2.4), 1.1)
		end
		Scenery.board(model, gate * CFrame.new(0, 10.6, 0), Vector3.new(15, 2.6, 0.8), quarter.name, Color3.fromRGB(110, 80, 190), Color3.new(1, 1, 1))
		Scenery.falls(model, CFrame.lookAt(at.Position + out * quarter.radius, at.Position + out * (quarter.radius + 1)), 7, 34)

		if quarter.id == "hushlight" then
			Scenery.lighthouse(model, at * CFrame.new(0, 0, -8) * CFrame.Angles(0, math.pi, 0))
			for i = 1, 6 do
				local a = math.rad(20 + i * 20)
				Scenery.props.ruin(model, at * CFrame.new(math.cos(a) * 24, 0, math.sin(a) * 20), 0.8)
			end
			Scenery.props.crystals(model, at * CFrame.new(-19, 0, -10), 1.4)
			Scenery.props.crystals(model, at * CFrame.new(19, 0, -14), 1.1)
			Scenery.launchPad(model, at * CFrame.new(22, 0, 2), (center * CFrame.new(Plan.lookout.pos + Vector3.new(0, 0, 4))).Position, false)
			Scenery.props.tree(model, at * CFrame.new(-23, 0, 4), 1.1)
		elseif quarter.id == "boutique" then
			Scenery.boutique(model, inward * CFrame.new(0, 0, 9))
			Scenery.props.blossom(model, at * CFrame.new(10, 0, -20), 1.1)
			Scenery.props.blossom(model, at * CFrame.new(10, 0, 20), 1)
			Scenery.props.lantern(model, at * CFrame.new(-14, 0, -12), 1.1)
			Scenery.props.lantern(model, at * CFrame.new(-14, 0, 14), 1.1)
			for i = 1, 5 do
				Scenery.props.flowers(model, at * CFrame.new(-4 - i, 0, -16 + i * 1.2), 1.2)
				Scenery.props.flowers(model, at * CFrame.new(-4 - i, 0, 16 - i * 1.2), 1.2)
			end
		elseif quarter.id == "gate" then
			Scenery.portal(model, center * CFrame.new(Plan.portal), 9, { C.rift, C.riftHot, C.lilac })
			for i = 1, 6 do
				local a = math.rad(i * 60)
				Scenery.props.ruin(model, at * CFrame.new(math.cos(a) * 26, 0, math.sin(a) * 26), 1.1)
			end
			-- Captain Nyoom's little sky boat.
			local dock = center * CFrame.new(Plan.ferry) * CFrame.Angles(0, math.rad(-50), 0)
			local boat = dock * CFrame.new(0, 1.6, -3)
			local function hull(size: Vector3, offset: CFrame, color: Color3, mat: Enum.Material)
				Scenery.part(model, size, boat * offset, color, { mat = mat, solid = false })
			end
			hull(Vector3.new(4.6, 1.8, 9), CFrame.new(0, 0, 0), C.bark, Enum.Material.WoodPlanks)
			hull(Vector3.new(5.2, 0.5, 9.8), CFrame.new(0, 1, 0), C.gold, Enum.Material.Foil)
			hull(Vector3.new(3, 1.6, 2.6), CFrame.new(0, 0.2, -5.4) * CFrame.Angles(0.3, 0, 0), C.barkDark, Enum.Material.WoodPlanks)
			hull(Vector3.new(0.4, 8, 0.4), CFrame.new(0, 5, 0.4), C.barkDark, Enum.Material.Wood)
			hull(Vector3.new(0.25, 5.4, 5), CFrame.new(0, 6, -2.2), C.white, Enum.Material.Fabric)
			hull(Vector3.new(0.3, 1, 5), CFrame.new(0, 6, -2.2), C.cap, Enum.Material.Fabric)
			Scenery.board(model, dock * CFrame.new(5, 3.4, 2), Vector3.new(5, 1.8, 0.3), "Sky Ferry", C.cream)
			Scenery.part(model, Vector3.new(0.4, 3, 0.4), dock * CFrame.new(5, 1.5, 2.2), C.bark, { mat = Enum.Material.Wood, solid = false })
		elseif quarter.id == "garden" then
			Scenery.gazebo(model, at * CFrame.new(-4, 0, 16))
			Scenery.props.pond(model, at * CFrame.new(4, 0, -8), 1.7)
			Scenery.props.nest(model, at * CFrame.new(-10, 0, -14), 1.3)
			for i, spot in { { -24, -8 }, { -22, 6 }, { 14, -24 }, { 18, 18 }, { -10, -27 } } do
				Scenery.props.blossom(model, at * CFrame.new(spot[1], 0, spot[2]), 0.95 + i * 0.07)
			end
			for i = 1, 8 do
				local a = i * 0.78
				Scenery.props.flowers(model, at * CFrame.new(math.cos(a) * 27, 0, math.sin(a) * 27), 1.2)
			end
			Scenery.props.bench(model, CFrame.lookAt((at * CFrame.new(14, 0, 4)).Position, at.Position), 1)
			Scenery.props.windmill(model, at * CFrame.new(-20, 0, 21) * CFrame.Angles(0, math.rad(-120), 0), 1.1)
		end
	end

	-- The lookout: bounce up from the Hushlight, float back down to the fountain.
	local lookout = group("Lookout")
	local top = center * CFrame.new(Plan.lookout.pos)
	Scenery.islet(lookout, top, Plan.lookout.radius, "secret")
	Scenery.launchPad(lookout, top * CFrame.new(-8, 0, 4), (center * CFrame.new(0, 0, 33)).Position, false)
	Scenery.props.crystals(lookout, top * CFrame.new(6, 0, -8), 1.3)
	Scenery.props.bench(lookout, CFrame.lookAt((top * CFrame.new(3, 0, 7)).Position, center.Position + Vector3.new(0, 46, 0)), 1)
	Scenery.props.lantern(lookout, top * CFrame.new(9, 0, 2), 1)

	town.Parent = Workspace
end

-- Stalls --------------------------------------------------------------------------------

function Haven.stallOf(player: Player): Configuration?
	for _, stall in stalls do
		if stall:GetAttribute("Owner") == player.UserId then
			return stall
		end
	end
	return nil
end

function Haven.leaveStall(player: Player): string?
	local stall = Haven.stallOf(player)
	if not stall then
		return "You don't have a stall"
	end
	stall:SetAttribute("Owner", 0)
	stall:SetAttribute("OwnerName", "")
	stall:SetAttribute("Goods", "")
	stall:SetAttribute("Wish", "")
	return nil
end

local function closeTo(player: Player, at: Vector3, reach: number): boolean
	local root = Characters.root(player)
	return root ~= nil and (root.Position - at).Magnitude < reach
end

function Haven.claimStall(player: Player, index: number): string?
	local stall = stalls[index]
	if not stall then
		return "No such stall"
	elseif not closeTo(player, Plan.stall(index).Position, 24) then
		return "Walk up to the stall first"
	elseif (stall:GetAttribute("Owner") :: number) ~= 0 then
		return "Somebody's already here"
	end
	Haven.leaveStall(player)
	stall:SetAttribute("Owner", player.UserId)
	stall:SetAttribute("OwnerName", player.DisplayName)
	return nil
end

-- What's on the counter and what they're hoping for. A shop window, not a promise: the
-- trade itself still goes through both players.
function Haven.setStall(player: Player, goods: { Types.CreatureRef }, wish: string): string?
	local stall, profile = Haven.stallOf(player), Data.get(player)
	if not stall or not profile then
		return "Set up a stall first"
	elseif #goods > Haven.SHOWN or (wish ~= "" and not Creatures.byId[wish]) then
		return "That won't fit"
	end
	local texts = {}
	for _, ref in goods do
		local entry = profile.creatures[ref.id]
		if not entry or not entry.muts[ref.mut] then
			return "You don't have that one"
		end
		table.insert(texts, `{ref.id}:{ref.mut}:{entry.stage}`)
	end
	stall:SetAttribute("Goods", table.concat(texts, ","))
	stall:SetAttribute("Wish", wish)
	return nil
end

-- Lost notes ----------------------------------------------------------------------------

function Haven.takeNote(player: Player, spot: number): (string?, any)
	local profile = Data.get(player)
	local at = Plan.noteSpots[spot]
	if not profile or not at then
		return "Nothing there", nil
	end
	Missions.refresh(player, profile)
	if not table.find(Plan.notes(profile.daily.day), spot) or table.find(profile.daily.notes, spot) then
		return "Nothing there", nil
	elseif not closeTo(player, (Plan.center * CFrame.new(at)).Position, Plan.noteReach + 6) then
		return "Too far away", nil
	end
	table.insert(profile.daily.notes, spot)
	Data.push(player, "daily")
	Rewards.coins(player, Plan.noteCoins, "LostNote")
	Rewards.dust(player, Plan.noteDust, "LostNote")
	local found = #profile.daily.notes
	if found >= Plan.notesPerDay then
		Rewards.dust(player, 5, "LostNote")
		Rewards.toast(player, "All five lost notes! +5 dust. New ones tomorrow", "good")
	end
	return nil, found
end

-- Getting there --------------------------------------------------------------------------

function Haven.spawnFrame(): CFrame
	-- Spread arrivals out so nobody lands on anybody's head.
	return Plan.center * CFrame.Angles(0, math.random() * 2 * math.pi, 0) * Plan.spawn
end

function Haven.isStanding(player: Player): boolean
	local root = Characters.root(player)
	return root ~= nil and Plan.near(root.Position)
end

local rescuing: { [Player]: boolean } = {}

function Haven.start()
	local folder = Instance.new("Folder")
	folder.Name = "Stalls"
	for i = 1, Plan.stalls do
		local info = Instance.new("Configuration")
		info.Name = tostring(i)
		info:SetAttribute("Owner", 0)
		info:SetAttribute("OwnerName", "")
		info:SetAttribute("Goods", "")
		info:SetAttribute("Wish", "")
		info.Parent = folder
		stalls[i] = info
	end
	folder.Parent = ReplicatedStorage
	build()

	Players.PlayerRemoving:Connect(function(player)
		Haven.leaveStall(player)
		rescuing[player] = nil
	end)

	-- Fall off the town or an island and you're put back, instead of dropping for ages.
	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, player in Players:GetPlayers() do
				local root = Characters.root(player)
				if
					root
					and not rescuing[player]
					and player:GetAttribute("Rift") == nil
					and Data.get(player)
					and root.Position.Y < Game.IslandHeight - 70
					and root.Position.X < Game.RiftOriginX - 1500
				then
					rescuing[player] = true
					task.spawn(function()
						local home = Characters.home
						local flat = (root.Position - Plan.center.Position) * Vector3.new(1, 0, 1)
						Characters.teleport(player, if flat.Magnitude < Plan.reach + 40 or not home then Haven.spawnFrame() else home(player))
						rescuing[player] = nil
					end)
				end
			end
		end
	end)
end

return Haven
