--!strict
-- The state of one running rift and the basic things that can happen in it.
-- Rift.luau runs the clock; Events.luau adds the chaos. Both build on this.
--
-- Creatures and treasure are plain tables here, never parts. Clients draw them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared.Types)
local Net = require(Shared.Net)
local Game = require(Shared.Config.Game)
local Rarities = require(Shared.Config.Rarities)
local Creatures = require(Shared.Config.Creatures)
local Worlds = require(Shared.Config.Worlds)
local Modifiers = require(Shared.Config.Modifiers)
local Boosts = require(Shared.Config.Boosts)
local MapLayout = require(Shared.Lib.MapLayout)
local Odds = require(Shared.Lib.Odds)
local Formulas = require(Shared.Lib.Formulas)
local MovePacket = require(Shared.Lib.MovePacket)
local Services = script.Parent.Parent.Services
local Data = require(Services.Data)
local Rewards = require(Services.Rewards)
local Missions = require(Services.Missions)
local Characters = require(Services.Characters)
local Analytics = require(Services.Analytics)
local Scenery = require(Shared.Lib.Scenery)
local Realms = require(Shared.Lib.Realms)

local Core = {}

export type Member = {
	player: Player,
	joinedAt: number,
	coins: number,
	dust: number,
	xp: number,
	caught: { { id: string, mut: string, new: boolean } },
	taken: { [number]: boolean },
	gate: number,
	bubbleUntil: number?,
	boopAt: number,
	hitAt: number,
	islet: number,
	safe: Vector3,
	-- Anti-teleport: how far this player may still plausibly travel.
	lastPos: Vector3?,
	travel: number,
	distrustUntil: number,
	trail: { { t: number, pos: Vector3 } },
	events: number,
	page: Vector3?, -- where this player's journal page is waiting
}

export type Critter = {
	id: number,
	kind: string, -- "wild" | "giant" | "copycat" | "melon"
	creature: string,
	mut: string,
	hearts: number,
	max: number,
	pos: Vector3,
	yaw: number,
	islet: number,
	goal: Vector3?,
	waitUntil: number,
	scaredUntil: number,
	moving: boolean,
	helpers: { [Player]: boolean },
	expires: number?,
	owner: Player?,
}

export type Loot = Types.Pickup & { value: number }

export type Rift = {
	id: number,
	slot: number,
	origin: Vector3,
	world: Worlds.World,
	depth: Worlds.Depth,
	depthIndex: number,
	tutorial: boolean,
	layout: MapLayout.Layout,
	model: Model,
	isletModels: { [number]: Model },
	gone: { [number]: boolean },
	chests: { { pos: Vector3, kind: string, model: Model, open: boolean, islet: number } },
	members: { [Player]: Member },
	everJoined: number,
	critters: { [number]: Critter },
	loot: { Loot },
	nextId: number,
	startedAt: number,
	seconds: number,
	gate: Vector3,
	gateModel: Model?,
	gateBonusUntil: number,
	gateOpen: boolean,
	rng: Random,
	modifier: Modifiers.Modifier,
	visitor: string,
	boosts: { [string]: number },
	event: { id: string, stop: () -> (), update: ((number) -> ())?, endsAt: number, payload: any }?,
	bag: { string },
	nextEventAt: number,
	warned: string?,
	challenge: { phase: string, lit: number, hits: number, need: number, deadline: number },
	secretFound: { [Player]: boolean },
	nextSpawnAt: number,
	nextStateAt: number,
	nextCrumbleAt: number,
	over: boolean,
}

-- Server time shared with clients, so both sides agree when things happen.
function Core.now(): number
	return Workspace:GetServerTimeNow()
end

function Core.broadcast(rift: Rift, name: string, ...: any)
	local remote = Net.event(name)
	for player in rift.members do
		remote:FireClient(player, ...)
	end
end

function Core.world(rift: Rift, at: Vector3): Vector3
	return rift.origin + at
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
Core.flat = flat

-- Loot ----------------------------------------------------------------------------

local VALUES = { coin = 5, gem = 25, dust = 1 }

-- `at` is in world space. `lands` is when falling loot can first be picked up.
function Core.addLoot(rift: Rift, items: { { kind: string, pos: Vector3, lands: number? } })
	local sent: { Types.Pickup } = {}
	for _, item in items do
		rift.nextId += 1
		local loot: Loot = { id = rift.nextId, kind = item.kind, pos = item.pos, lands = item.lands, value = VALUES[item.kind] }
		table.insert(rift.loot, loot)
		table.insert(sent, { id = loot.id, kind = loot.kind, pos = loot.pos, lands = loot.lands })
	end
	if #sent > 0 then
		Core.broadcast(rift, "Pickups", sent)
	end
end

-- A fountain of loot around a point.
function Core.burst(rift: Rift, at: Vector3, kinds: { string }, spread: number)
	local items = {}
	local lands = Core.now() + 0.5
	for i, kind in kinds do
		local a = i / #kinds * 2 * math.pi + rift.rng:NextNumber(0, 0.6)
		local d = spread * rift.rng:NextNumber(0.5, 1)
		table.insert(items, { kind = kind, pos = at + Vector3.new(math.cos(a) * d, 2.5, math.sin(a) * d), lands = lands })
	end
	Core.addLoot(rift, items)
end

function Core.boost(rift: Rift, field: string): number
	local total = 1
	local now = Core.now()
	for id, untilTime in rift.boosts do
		if untilTime > now then
			total *= (Boosts.byId[id] :: any)[field]
		end
	end
	return total
end

function Core.gain(rift: Rift, member: Member, kind: string, value: number)
	if kind == "dust" then
		member.dust += value
	else
		local profile = Data.get(member.player)
		local bonus = if profile then 1 + Formulas.passive(profile, "coins") else 1
		member.coins += value * bonus * rift.depth.coins * rift.modifier.coins * Core.boost(rift, "coins")
	end
end

function Core.sendCarried(member: Member, taken: { number })
	Net.event("PickupTaken"):FireClient(member.player, taken, math.floor(member.coins), member.dust)
end

-- Creatures -----------------------------------------------------------------------

function Core.luck(rift: Rift): number
	-- The luckiest companion in the party counts for everyone.
	local best = 0
	for player in rift.members do
		local profile = Data.get(player)
		if profile then
			best = math.max(best, Formulas.passive(profile, "luck"))
		end
	end
	return rift.depth.luck * (1 + best) * Core.boost(rift, "luck")
end

function Core.critterView(critter: Critter): any
	return {
		id = critter.id,
		kind = critter.kind,
		creature = critter.creature,
		mut = critter.mut,
		hearts = critter.hearts,
		max = critter.max,
		pos = critter.pos,
		yaw = critter.yaw,
	}
end

function Core.addCritter(rift: Rift, fields: { kind: string, creature: string, mut: string?, islet: number, pos: Vector3, expires: number?, owner: Player? }): Critter
	rift.nextId += 1
	local hearts = Rarities.byId[Creatures.byId[fields.creature].rarity].hearts
	local critter: Critter = {
		id = rift.nextId,
		kind = fields.kind,
		creature = fields.creature,
		mut = fields.mut or "none",
		hearts = hearts,
		max = hearts,
		pos = fields.pos,
		yaw = rift.rng:NextNumber(0, 6),
		islet = fields.islet,
		goal = nil,
		waitUntil = 0,
		scaredUntil = 0,
		moving = false,
		helpers = {},
		expires = fields.expires,
		owner = fields.owner,
	}
	rift.critters[critter.id] = critter
	Core.broadcast(rift, "Critters", { Core.critterView(critter) })
	return critter
end

function Core.removeCritter(rift: Rift, critter: Critter, reason: string)
	if rift.critters[critter.id] then
		rift.critters[critter.id] = nil
		Core.broadcast(rift, "CritterGone", critter.id, reason)
	end
end

-- A random point on an islet, in world space.
function Core.spotOn(rift: Rift, islet: MapLayout.Islet): Vector3
	local a = rift.rng:NextNumber(0, 2 * math.pi)
	local d = math.sqrt(rift.rng:NextNumber()) * math.max(islet.radius - 4, 1)
	return rift.origin + islet.pos + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
end

function Core.livingIslets(rift: Rift, kinds: { string }): { MapLayout.Islet }
	local list = {}
	for _, islet in rift.layout.islets do
		if not rift.gone[islet.id] and table.find(kinds, islet.kind) then
			table.insert(list, islet)
		end
	end
	return list
end

-- One wild creature somewhere sensible, using the published odds.
function Core.spawnWild(rift: Rift, creature: string?, near: Vector3?, expires: number?): Critter?
	local islets = Core.livingIslets(rift, { "hub", "grove", "grove", "temple" })
	if #islets == 0 then
		return nil
	end
	local islet = islets[rift.rng:NextInteger(1, #islets)]
	if near then
		for _, other in islets do
			if flat(rift.origin + other.pos - near).Magnitude < flat(rift.origin + islet.pos - near).Magnitude then
				islet = other
			end
		end
	end
	local id = creature or Odds.pick(Odds.creatures(rift.world.creatures, Core.luck(rift), rift.visitor), rift.rng:NextNumber())
	return Core.addCritter(rift, {
		kind = "wild",
		creature = id,
		mut = Odds.mutation(rift.rng:NextNumber(), rift.modifier.mutation),
		islet = islet.id,
		pos = Core.spotOn(rift, islet),
		expires = expires,
	})
end

local function befriend(rift: Rift, critter: Critter)
	local rarity = Rarities.byId[Creatures.byId[critter.creature].rarity]
	for player in critter.helpers do
		local member = rift.members[player]
		if member then
			local new = Rewards.befriend(player, critter.creature, critter.mut)
			table.insert(member.caught, { id = critter.creature, mut = critter.mut, new = new })
			member.xp += rarity.xp * (if new then 2 else 1)
			member.dust += if critter.mut ~= "none" then 5 elseif rarity.order >= 3 then 1 else 0
			Missions.progress(player, "catch", 1)
			if rarity.order >= 3 then
				Missions.progress(player, "catchRare", 1)
			end
			Core.sendCarried(member, {})
			if rift.tutorial then
				Analytics.onboarding(player, "FirstFriend")
			end
		end
	end
	Core.removeCritter(rift, critter, "caught")
end

-- Bubbles ---------------------------------------------------------------------------

function Core.pop(rift: Rift, member: Member, helper: Player?)
	if not member.bubbleUntil then
		return
	end
	member.bubbleUntil = nil
	local root = Characters.root(member.player)
	if root then
		root.Anchored = false
		member.lastPos = root.Position
	end
	Core.broadcast(rift, "Bubble", member.player, false)
	if helper then
		Rewards.toast(member.player, `{helper.DisplayName} popped you free!`, "good")
		Missions.progress(helper, "rescue", 1)
		local other = rift.members[helper]
		if other then
			Core.gain(rift, other, "coin", 15)
			Core.sendCarried(other, {})
		end
	end
end

function Core.bubble(rift: Rift, member: Member)
	if member.bubbleUntil then
		return
	end
	local profile = Data.get(member.player)
	local count = 0
	for _ in rift.members do
		count += 1
	end
	local seconds = if count > 1 then Game.BubbleSecondsParty else Game.BubbleSecondsSolo
	if profile then
		seconds *= 1 - Formulas.passive(profile, "bubble")
	end
	member.bubbleUntil = Core.now() + seconds
	member.coins *= 1 - Game.BubbleCoinLoss
	member.lastPos = nil

	-- Back over the last safe islet, or the hub if that one has crumbled.
	local islet = if rift.gone[member.islet] then rift.layout.islets[1] else rift.layout.islets[member.islet]
	local at = if rift.gone[member.islet] then rift.origin + rift.layout.spawn else member.safe
	local inward = flat(rift.origin + islet.pos - at)
	if inward.Magnitude > 6 then
		at += inward.Unit * 6
	end
	local character = member.player.Character
	local root = Characters.root(member.player)
	if character and root then
		root.AssemblyLinearVelocity = Vector3.zero
		root.Anchored = true
		character:PivotTo(CFrame.new(at + Vector3.new(0, 7, 0)))
	end
	Core.sendCarried(member, {})
	Core.broadcast(rift, "Bubble", member.player, true, seconds)
end

-- Boops -------------------------------------------------------------------------------

local function openChest(rift: Rift, chest: any)
	chest.open = true
	local bonus = 0
	for player in rift.members do
		local profile = Data.get(player)
		if profile then
			bonus = math.max(bonus, Formulas.passive(profile, "chest"))
		end
	end
	local kinds: { string } = {}
	local big = chest.kind == "big"
	for _ = 1, math.floor((if big then 9 else 5) * (1 + bonus) + 0.5) do
		table.insert(kinds, "gem")
	end
	for _ = 1, if big then 4 else 1 do
		table.insert(kinds, "dust")
	end
	Core.burst(rift, chest.pos, kinds, 6)
	chest.model:SetAttribute("Open", true)
end

-- The one button. Everything within reach that can be booped, is.
function Core.boop(rift: Rift, player: Player)
	local member = rift.members[player]
	local root = Characters.root(player)
	local profile = Data.get(player)
	local now = Core.now()
	if not member or not root or not profile or member.bubbleUntil or now < member.distrustUntil then
		return
	end
	if now - member.boopAt < Game.BoopCooldown * 0.85 then
		return
	end
	member.boopAt = now
	local reach = Game.BoopRadius * (1 + Formulas.passive(profile, "reach")) + Game.BoopLagAllowance
	local at = root.Position
	Missions.progress(player, "boop", 1)

	for other, theirs in rift.members do
		local otherRoot = Characters.root(other)
		if other ~= player and otherRoot and (otherRoot.Position - at).Magnitude < reach then
			if theirs.bubbleUntil then
				Core.pop(rift, theirs, player)
			elseif now - theirs.hitAt > 1 then
				theirs.hitAt = now
				Net.event("Knock"):FireClient(other, Vector3.new(0, 45, 0), "boop")
			end
		end
	end

	for _, chest in rift.chests do
		if not chest.open and (chest.pos - at).Magnitude < reach then
			openChest(rift, chest)
			for other in rift.members do
				Missions.progress(other, "chest", 1)
			end
		end
	end

	local nearest: Critter? = nil
	local best = reach
	for _, critter in rift.critters do
		if critter.kind ~= "melon" then
			local offset = critter.pos - at
			-- Giants are booped by the ankle.
			local distance = if critter.kind == "giant" then math.max(0, flat(offset).Magnitude - 12) else Vector3.new(offset.X, offset.Y * 0.6, offset.Z).Magnitude
			if distance < best then
				best = distance
				nearest = critter
			end
		end
	end
	if not nearest then
		Core.broadcast(rift, "Booped", player, nil, 0, 0)
		return
	end
	if nearest.kind == "wild" then
		nearest.helpers[player] = true
		nearest.hearts -= 1
		nearest.scaredUntil = now + 1.3
		nearest.waitUntil = 0
		nearest.goal = nil
	elseif nearest.kind == "giant" then
		-- hearts counts how many more coin bursts it has in it
		if nearest.hearts > 0 then
			nearest.hearts -= 1
			Core.burst(rift, nearest.pos, { "coin", "coin", if rift.rng:NextNumber() < 0.25 then "gem" else "coin" }, 15)
		end
	end
	Core.broadcast(rift, "Booped", player, nearest.id, nearest.hearts, nearest.max)
	if nearest.kind == "wild" and nearest.hearts <= 0 then
		befriend(rift, nearest)
	end
end

-- Movement ----------------------------------------------------------------------------

function Core.stepCritters(rift: Rift, dt: number)
	local now = Core.now()
	local moves: { MovePacket.Move } = {}
	for _, critter in table.clone(rift.critters) do
		if critter.expires and now > critter.expires then
			Core.removeCritter(rift, critter, "left")
			continue
		end
		if critter.kind == "wild" or critter.kind == "giant" then
			local islet = rift.layout.islets[critter.islet]
			local center = rift.origin + islet.pos
			local speed = Creatures.byId[critter.creature].speed * (if critter.kind == "giant" then 0.5 else 1)
			if now < critter.scaredUntil and not critter.goal then
				-- Skip away from the nearest player, but never off the edge.
				local from: Vector3? = nil
				for player in rift.members do
					local root = Characters.root(player)
					if root and (not from or (root.Position - critter.pos).Magnitude < (from - critter.pos).Magnitude) then
						from = root.Position
					end
				end
				local away = if from then flat(critter.pos - from) else Vector3.xAxis
				away = if away.Magnitude > 0.1 then away.Unit else Vector3.xAxis
				local goal = critter.pos + away * 11
				local offset = flat(goal - center)
				if offset.Magnitude > islet.radius - 3 then
					goal = center + offset.Unit * (islet.radius - 3)
				end
				critter.goal = Vector3.new(goal.X, center.Y, goal.Z)
			elseif not critter.goal and now > critter.waitUntil and not rift.tutorial then
				-- In the first minute nobody wanders off: the new friend waits to be met,
				-- skips away when booped, and waits again.
				critter.goal = Core.spotOn(rift, islet)
			end
			local goal = critter.goal
			critter.moving = goal ~= nil
			if goal then
				local offset = flat(goal - critter.pos)
				local step = speed * (if now < critter.scaredUntil then 1.15 else 0.6) * dt
				if offset.Magnitude <= step then
					critter.pos = Vector3.new(goal.X, center.Y, goal.Z)
					critter.goal = nil
					critter.waitUntil = now + rift.rng:NextNumber(0.6, 3)
				else
					critter.pos += offset.Unit * step
					critter.pos = Vector3.new(critter.pos.X, center.Y, critter.pos.Z)
					critter.yaw = math.atan2(-offset.X, -offset.Z)
				end
			end
		end
		table.insert(moves, { id = critter.id, pos = critter.pos, yaw = critter.yaw, moving = critter.moving })
	end
	if #moves > 0 then
		local packet = MovePacket.write(rift.origin, moves)
		local remote = Net.unreliable("Move")
		for player in rift.members do
			remote:FireClient(player, packet)
		end
	end
end

-- Which islet a world position is standing over, if any.
function Core.isletAt(rift: Rift, pos: Vector3): MapLayout.Islet?
	for _, islet in rift.layout.islets do
		local offset = pos - (rift.origin + islet.pos)
		if not rift.gone[islet.id] and flat(offset).Magnitude < islet.radius and offset.Y > -2 and offset.Y < 14 then
			return islet
		end
	end
	return nil
end

function Core.gateModel(rift: Rift, at: Vector3)
	if rift.gateModel then
		rift.gateModel:Destroy()
	end
	rift.gate = at
	rift.gateModel = Scenery.portal(rift.model, CFrame.new(rift.origin + at), 6, Realms.of(rift.world.id).gate)
end

return Core
