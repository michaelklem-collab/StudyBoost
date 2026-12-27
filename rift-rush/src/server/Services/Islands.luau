--!strict
-- Home islands: one slot per player in a ring, built from the profile.
--
-- Clients learn about islands from ReplicatedStorage.Islands (attributes), not from
-- the parts, because parts can be streamed out.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared.Types)
local Game = require(Shared.Config.Game)
local Config = require(Shared.Config.Islands)
local Creatures = require(Shared.Config.Creatures)
local Haven = require(Shared.Config.Haven)
local Wilds = require(Shared.Config.Wilds)
local Shop = require(Shared.Config.Shop)
local Formulas = require(Shared.Lib.Formulas)
local Scenery = require(Shared.Lib.Scenery)
local Data = require(script.Parent.Data)
local Rewards = require(script.Parent.Rewards)
local Characters = require(script.Parent.Characters)

local Islands = {}

type Island = { slot: number, owner: Player, center: CFrame, model: Model, base: Folder, deco: Folder, info: Configuration }

local slots: { [number]: Island } = {}
local islands: { [Player]: Island } = {}
local worldFolder: Folder
local infoFolder: Folder

-- Decorations keep clear of the fixed furniture.
local PORTAL, SPAWN, JAR, GIFT = Config.spots.portal, Config.spots.spawn, Config.spots.jar, Config.spots.gift
local HOUSE, SKY = Config.spots.house, Config.spots.sky
local KEEP_CLEAR = { { PORTAL, 9 }, { SPAWN, 5 }, { JAR, 4 }, { GIFT, 4 }, { HOUSE, 10 }, { SKY, 5 } }

local function centerOf(slot: number): CFrame
	local count = math.max(12, Players.MaxPlayers + 1)
	local radius = math.max(Game.IslandRingRadius, count * 150 / (2 * math.pi))
	local a = slot / count * 2 * math.pi
	local position = Vector3.new(math.cos(a) * radius, Game.IslandHeight, math.sin(a) * radius)
	return CFrame.lookAt(position, Vector3.new(0, Game.IslandHeight, 0))
end

local function publish(island: Island, profile: Types.Profile)
	local display: { string } = {}
	for _, ref in profile.display do
		local entry = profile.creatures[ref.id]
		table.insert(display, `{ref.id}:{ref.mut}:{if entry then entry.stage else 1}`)
	end
	local info = island.info
	info:SetAttribute("Display", table.concat(display, ","))
	info:SetAttribute("Theme", profile.island.theme)
	info:SetAttribute("Radius", Config.tiers[profile.island.tier].radius)
	info:SetAttribute("Tier", profile.island.tier)
end

local function buildBase(island: Island, profile: Types.Profile)
	island.base:ClearAllChildren()
	local radius = Config.tiers[profile.island.tier].radius
	Scenery.islet(island.base, island.center, radius)

	local cosmetic = Shop.byId[profile.equipped.portal]
	local colors = if cosmetic then cosmetic.colors else { Scenery.colors.rift, Scenery.colors.riftHot }
	Scenery.portal(island.base, island.center * CFrame.new(PORTAL), 5, colors)

	Scenery.path(island.base, island.center * CFrame.new(SPAWN), (island.center * CFrame.new(PORTAL)).Position)

	-- The jar your creatures fill, and the daily gift.
	local jarAt = island.center * CFrame.new(JAR)
	Scenery.part(island.base, Vector3.new(4.5, 1, 4.5), jarAt * CFrame.new(0, 0.5, 0), Scenery.colors.bark)
	Scenery.part(
		island.base,
		Vector3.new(3.4, 3.2, 3.2),
		jarAt * CFrame.new(0, 2.6, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Scenery.colors.water,
		{ shape = Enum.PartType.Cylinder, clear = 0.55, name = "Jar" }
	)
	Scenery.part(island.base, Vector3.new(0.7, 2.8, 2.8), jarAt * CFrame.new(0, 4.5, 0) * CFrame.Angles(0, 0, math.pi / 2), Scenery.colors.gold, { shape = Enum.PartType.Cylinder })
	local gift = Scenery.chest(island.base, island.center * CFrame.new(GIFT) * CFrame.Angles(0, math.pi, 0), false)
	gift.Name = "Gift"

	-- Your cottage, looking across the lawn, with a path to the door.
	local house = island.center * CFrame.new(HOUSE) * CFrame.Angles(0, math.rad(-122), 0)
	local tier = profile.island.tier
	Scenery.cottage(island.base, house, tier)
	Scenery.path(island.base, house * CFrame.new(0, 0, -6), (island.center * CFrame.new(-3, 0, 10)).Position)
	Scenery.board(island.base, house * CFrame.new(5.4, 2.6, -7), Vector3.new(4.6, 1.7, 0.3), island.owner.DisplayName)
	for _, x in { -1.8, 1.8 } do
		Scenery.part(island.base, Vector3.new(0.3, 2.6, 0.3), house * CFrame.new(5.4 + x, 1.3, -6.8), Scenery.colors.bark, { mat = Enum.Material.Wood, solid = false })
	end

	-- The pad to Skyhaven, with a lantern either side so it's easy to spot.
	local sky = island.center * CFrame.new(SKY)
	Scenery.launchPad(island.base, sky, Haven.landing(island.center.Position), false)
	Scenery.board(island.base, sky * CFrame.new(0, 5.4, 4.6), Vector3.new(6, 1.6, 0.3), "Skyhaven", Color3.fromRGB(62, 78, 92), Color3.new(1, 1, 1))
	for _, x in { -2.6, 2.6 } do
		Scenery.part(island.base, Vector3.new(0.4, 5.6, 0.4), sky * CFrame.new(x, 2.8, 4.8), Scenery.colors.barkDark, { mat = Enum.Material.Wood, solid = false })
	end

	-- A stream off the back edge, a tree or two, lamps by the portal, and a fence.
	local back = island.center * CFrame.Angles(0, math.rad(152), 0) * CFrame.new(0, 0, -radius)
	Scenery.falls(island.base, back, 5, 26)
	for i, spot in { { 196, "tree" }, { 122, "blossom" }, { 236, "tree" }, { 66, "palm" } } do
		if i <= tier + 1 then
			local kind = spot[2] :: string
			Scenery.props[kind](island.base, island.center * CFrame.Angles(0, math.rad(spot[1] :: number), 0) * CFrame.new(0, 0, 6 - radius), 0.95 + i * 0.06)
		end
	end
	for _, x in { -8.5, 8.5 } do
		Scenery.props.lantern(island.base, island.center * CFrame.new(x, 0, PORTAL.Z + 5) * CFrame.Angles(0, if x < 0 then -math.pi / 2 else math.pi / 2, 0), 1)
	end
	if tier >= 2 then
		Scenery.fence(island.base, island.center, radius - 1.6, math.rad(-62), math.rad(-14))
		Scenery.fence(island.base, island.center, radius - 1.6, math.rad(194), math.rad(242))
	end

	-- A few plants round the rim so a new island never looks bare.
	local rng = Random.new(island.slot * 31 + profile.island.tier)
	for i = 1, 7 + profile.island.tier * 3 do
		local a = (i / (7 + profile.island.tier * 3)) * 2 * math.pi
		local at = Vector3.new(math.cos(a), 0, math.sin(a)) * (radius - 3)
		local clear = true
		for _, zone in KEEP_CLEAR do
			clear = clear and (at - (zone[1] :: Vector3)).Magnitude > (zone[2] :: number) + 2
		end
		if clear then
			local kind = if i % 3 == 0 then "flowers" else "fern"
			Scenery.props[kind](island.base, island.center * CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), rng:NextNumber(0.9, 1.3))
		end
	end
end

local function decoFrame(island: Island, deco: Types.Decoration): CFrame
	return island.center * CFrame.new(deco.x, 0, deco.z) * CFrame.Angles(0, math.rad(deco.r), 0)
end

local function buildDeco(island: Island, profile: Types.Profile)
	island.deco:ClearAllChildren()
	for index, deco in profile.island.deco do
		if Config.decoById[deco.k] and Scenery.props[deco.k] then
			local model = Instance.new("Model")
			model.Name = deco.k
			model:SetAttribute("Index", index)
			Scenery.props[deco.k](model, decoFrame(island, deco), 1)
			model.Parent = island.deco
		end
	end
end

function Islands.spawnFrame(player: Player): CFrame
	local island = islands[player]
	return if island then island.center * CFrame.new(SPAWN + Vector3.new(0, 4, 0)) else CFrame.new(0, Game.IslandHeight + 10, 0)
end

function Islands.refresh(player: Player)
	local island, profile = islands[player], Data.get(player)
	if island and profile then
		publish(island, profile)
	end
end

function Islands.rebuild(player: Player)
	local island, profile = islands[player], Data.get(player)
	if island and profile then
		buildBase(island, profile)
		buildDeco(island, profile)
		publish(island, profile)
	end
end

function Islands.add(player: Player, profile: Types.Profile)
	local slot = 1
	while slots[slot] do
		slot += 1
	end
	local model = Instance.new("Model")
	model.Name = `Island{slot}`
	local base = Instance.new("Folder")
	base.Name = "Base"
	base.Parent = model
	local deco = Instance.new("Folder")
	deco.Name = "Deco"
	deco.Parent = model
	local info = Instance.new("Configuration")
	info.Name = tostring(slot)
	local center = centerOf(slot)
	info:SetAttribute("Owner", player.UserId)
	info:SetAttribute("OwnerName", player.DisplayName)
	info:SetAttribute("Center", center)

	local island: Island = { slot = slot, owner = player, center = center, model = model, base = base, deco = deco, info = info }
	slots[slot] = island
	islands[player] = island
	buildBase(island, profile)
	buildDeco(island, profile)
	publish(island, profile)
	model.Parent = worldFolder
	info.Parent = infoFolder
end

function Islands.remove(player: Player)
	local island = islands[player]
	if island then
		island.model:Destroy()
		Scenery.sink(island.center.Position, island.info:GetAttribute("Radius") :: number)
		island.info:Destroy()
		slots[island.slot] = nil
		islands[player] = nil
	end
end

-- Requests. Each returns an error to show, or nil when it worked. -----------------

function Islands.upgrade(player: Player): string?
	local profile = Data.get(player)
	if not profile then
		return "Not ready yet"
	end
	local tier = Config.tiers[profile.island.tier + 1]
	if not tier then
		return "Your island is as big as they come"
	elseif profile.level < tier.level then
		return `Reach level {tier.level} first`
	elseif not Rewards.pay(player, tier.coins, tier.dust, "Island") then
		return "Not enough coins or dust"
	end
	profile.island.tier += 1
	Data.push(player, "island")
	Islands.rebuild(player)
	return nil
end

function Islands.buyDeco(player: Player, id: string): string?
	local profile, deco = Data.get(player), Config.decoById[id]
	if not profile or not deco then
		return "That isn't for sale"
	elseif not Rewards.pay(player, deco.coins, 0, "Decoration") then
		return "Not enough coins"
	end
	profile.owned.deco[id] = (profile.owned.deco[id] or 0) + 1
	Data.push(player, "owned")
	return nil
end

function Islands.placeDeco(player: Player, id: string, x: number, z: number, r: number): string?
	local island, profile, deco = islands[player], Data.get(player), Config.decoById[id]
	if not island or not profile or not deco then
		return "Can't place that"
	elseif (profile.owned.deco[id] or 0) < 1 then
		return "You don't have one of those"
	end
	local tier = Config.tiers[profile.island.tier]
	if #profile.island.deco >= tier.deco then
		return `This island holds {tier.deco} decorations`
	end
	-- Snap to a one-stud grid and quarter-ish turns, so saves stay small and tidy.
	x, z, r = math.round(x), math.round(z), math.round(r / 15) * 15 % 360
	local at = Vector3.new(x, 0, z)
	if at.Magnitude + deco.radius > tier.radius then
		return "Too close to the edge"
	end
	for _, zone in KEEP_CLEAR do
		if (at - (zone[1] :: Vector3)).Magnitude < (zone[2] :: number) + deco.radius then
			return "Something important is there"
		end
	end
	profile.owned.deco[id] -= 1
	table.insert(profile.island.deco, { k = id, x = x, z = z, r = r })
	Data.push(player, "owned", "island")
	buildDeco(island, profile)
	return nil
end

function Islands.removeDeco(player: Player, index: number): string?
	local island, profile = islands[player], Data.get(player)
	local deco = if profile then profile.island.deco[index] else nil
	if not island or not profile or not deco then
		return "Nothing to pick up"
	end
	table.remove(profile.island.deco, index)
	profile.owned.deco[deco.k] = (profile.owned.deco[deco.k] or 0) + 1
	Data.push(player, "owned", "island")
	buildDeco(island, profile)
	return nil
end

function Islands.setTheme(player: Player, id: string): string?
	local profile, theme = Data.get(player), Config.themeById[id]
	if not profile or not theme then
		return "No such theme"
	end
	if not profile.owned.theme[id] then
		if theme.product or theme.coins <= 0 then
			return "You don't own that theme yet"
		elseif not Rewards.pay(player, theme.coins, 0, "Theme") then
			return "Not enough coins"
		end
		profile.owned.theme[id] = true
	end
	profile.island.theme = id
	Data.push(player, "owned", "island")
	Islands.refresh(player)
	return nil
end

function Islands.setDisplay(player: Player, id: string, mut: string, show: boolean): string?
	local profile = Data.get(player)
	local entry = if profile then profile.creatures[id] else nil
	if not profile or not entry or not Creatures.byId[id] or not entry.muts[mut] then
		return "You haven't met that one"
	end
	-- Bank the jar first, so swapping creatures can't rewrite past earnings.
	Islands.settleJar(player)
	for i, ref in profile.display do
		if ref.id == id then
			if show then
				ref.mut = mut
			else
				table.remove(profile.display, i)
			end
			Data.push(player, "display")
			Islands.refresh(player)
			return nil
		end
	end
	if show then
		local room = Config.tiers[profile.island.tier].display
		if #profile.display >= room then
			return `Your island has room for {room} creatures`
		end
		table.insert(profile.display, { id = id, mut = mut })
		Data.push(player, "display")
		Islands.refresh(player)
	end
	return nil
end

function Islands.collectJar(player: Player): (string?, number)
	local profile = Data.get(player)
	if not profile then
		return "Not ready yet", 0
	end
	local now = os.time()
	local coins = Formulas.jar(profile, now)
	if coins < 1 then
		return "The jar is still empty", 0
	end
	profile.island.jarAt = now
	Rewards.coins(player, coins, "Jar")
	Data.push(player, "island")
	return nil, coins
end

-- Collects and restarts the clock, even when nothing is due. Called before anything
-- that changes how fast the jar fills.
function Islands.settleJar(player: Player)
	Islands.collectJar(player)
	local profile = Data.get(player)
	if profile then
		profile.island.jarAt = os.time()
		Data.push(player, "island")
	end
end

function Islands.lost(player: Player, at: Vector3): boolean
	if player:GetAttribute("Rift") ~= nil or at.X > Game.RiftOriginX - 1500 then
		return false
	end
	local profile = Data.get(player)
	local new = profile ~= nil and profile.tutorial == 0
	return at.Y < (if new then Game.IslandHeight - 70 else Wilds.SEA - 90) or math.max(math.abs(at.X), math.abs(at.Z)) > Wilds.OCEAN - 60
end

function Islands.start()
	worldFolder = Instance.new("Folder")
	worldFolder.Name = "Islands"
	worldFolder.Parent = Workspace
	infoFolder = Instance.new("Folder")
	infoFolder.Name = "Islands"
	infoFolder.Parent = ReplicatedStorage
	Characters.home = Islands.spawnFrame

	-- Falling off an island is a way down to the Wilds, except on your very first visit.
	-- Only the sea floor and the edge of the map send you home.
	local rescuing: { [Player]: boolean } = {}
	task.spawn(function()
		while true do
			task.wait(0.5)
			for player in table.clone(islands) do
				local root = Characters.root(player)
				local home = Characters.home
				if root and home and not rescuing[player] and not root.Anchored and Islands.lost(player, root.Position) then
					rescuing[player] = true
					task.spawn(function()
						Characters.teleport(player, home(player))
						rescuing[player] = nil
					end)
				end
			end
		end
	end)
end

return Islands
