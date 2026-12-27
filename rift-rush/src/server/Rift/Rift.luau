--!strict
-- Runs one rift from start to collapse.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Game = require(Shared.Config.Game)
local Worlds = require(Shared.Config.Worlds)
local EventList = require(Shared.Config.Events)
local Creatures = require(Shared.Config.Creatures)
local Rarities = require(Shared.Config.Rarities)
local MapLayout = require(Shared.Lib.MapLayout)
local Formulas = require(Shared.Lib.Formulas)
local Odds = require(Shared.Lib.Odds)
local Services = script.Parent.Parent.Services
local Data = require(Services.Data)
local Rewards = require(Services.Rewards)
local Missions = require(Services.Missions)
local Characters = require(Services.Characters)
local Story = require(Services.Story)
local Analytics = require(Services.Analytics)
local Scenery = require(Shared.Lib.Scenery)
local Realms = require(Shared.Lib.Realms)
local Core = require(script.Parent.Core)
local Events = require(script.Parent.Events)

local Rift = {}

-- Building --------------------------------------------------------------------------

function Rift.create(id: number, slot: number, seed: number, worldId: string, depthIndex: number, tutorial: boolean): Core.Rift
	local world = Worlds.byId[worldId]
	local today = Missions.today()
	local origin = Vector3.new(Game.RiftOriginX + slot * Game.RiftSpacing, Game.RiftHeight, 0)
	local layout = MapLayout.generate(seed, tutorial)
	local now = Core.now()

	local model = Instance.new("Model")
	model.Name = `Rift{id}`
	local rift: Core.Rift = {
		id = id,
		slot = slot,
		origin = origin,
		world = world,
		depth = world.depths[depthIndex],
		depthIndex = depthIndex,
		tutorial = tutorial,
		layout = layout,
		model = model,
		isletModels = {},
		gone = {},
		chests = {},
		members = {},
		everJoined = 0,
		critters = {},
		loot = {},
		nextId = 0,
		startedAt = now,
		seconds = if tutorial then 100 else Game.RiftSeconds,
		gate = layout.gate,
		gateModel = nil,
		gateBonusUntil = 0,
		gateOpen = false,
		rng = Random.new(seed + 1),
		modifier = today.modifier,
		visitor = today.visitors[worldId],
		boosts = {},
		event = nil,
		bag = {},
		nextEventAt = now + (if tutorial then 14 else Game.FirstEventAt),
		warned = nil,
		challenge = { phase = "idle", lit = 0, hits = 0, need = 0, deadline = 0 },
		secretFound = {},
		nextSpawnAt = 0,
		nextStateAt = 0,
		nextCrumbleAt = 0,
		over = false,
	}

	local realm = Realms.of(worldId)
	for _, islet in layout.islets do
		local piece = Instance.new("Model")
		piece.Name = `{islet.kind}{islet.id}`
		piece:SetAttribute("Islet", islet.id)
		Scenery.islet(piece, CFrame.new(origin + islet.pos), islet.radius, islet.kind, worldId)
		piece.Parent = model
		rift.isletModels[islet.id] = piece
	end
	for _, bridge in layout.bridges do
		-- Bridges belong to the outer end, so they go when it goes.
		Scenery.bridge(rift.isletModels[bridge.to], origin + bridge.a, origin + bridge.b, nil, worldId)
	end
	for _, pad in layout.pads do
		Scenery.launchPad(rift.isletModels[pad.islet], CFrame.new(origin + pad.from), origin + pad.to, pad.hidden)
	end
	for _, prop in layout.props do
		realm.props[prop.kind](rift.isletModels[prop.islet], CFrame.new(origin + prop.pos) * CFrame.Angles(0, prop.yaw, 0), prop.scale)
	end
	for _, chest in layout.chests do
		local at = origin + chest.pos
		table.insert(rift.chests, { pos = at, kind = chest.kind, open = false, islet = chest.islet, model = Scenery.chest(rift.isletModels[chest.islet], CFrame.new(at), chest.kind == "big") })
	end
	if layout.temple then
		local temple = layout.islets[layout.temple]
		Scenery.drum(rift.isletModels[temple.id], CFrame.new(origin + temple.pos), 0)
		for i, drum in layout.drums do
			Scenery.drum(rift.isletModels[temple.id], CFrame.new(origin + drum), i)
		end
	end
	-- One stream per larger islet, pouring off wherever nothing else meets the edge.
	for _, islet in layout.islets do
		if islet.kind == "hub" or islet.kind == "grove" then
			local best, room = 0, -1
			for i = 0, 15 do
				local a = i / 16 * 2 * math.pi
				local rim = islet.pos + Vector3.new(math.cos(a), 0, math.sin(a)) * (islet.radius - 3)
				local nearest = math.huge
				for _, bridge in layout.bridges do
					nearest = math.min(nearest, (bridge.a - rim).Magnitude, (bridge.b - rim).Magnitude)
				end
				for _, pad in layout.pads do
					nearest = math.min(nearest, (pad.from - rim).Magnitude)
				end
				for _, prop in layout.props do
					nearest = math.min(nearest, (prop.pos - rim).Magnitude)
				end
				if nearest > room then
					best, room = a, nearest
				end
			end
			if room > 8 then
				local out = Vector3.new(math.cos(best), 0, math.sin(best))
				local rim = origin + islet.pos + out * islet.radius
				Scenery.falls(rift.isletModels[islet.id], CFrame.lookAt(rim, rim + out), 4.4, 30, worldId)
			end
		end
	end
	Core.gateModel(rift, layout.gate)
	model.Parent = Workspace

	local loot = {}
	for _, item in layout.loot do
		table.insert(loot, { kind = item.kind, pos = origin + item.pos })
	end
	Core.addLoot(rift, loot)
	if tutorial then
		-- The silhouette on the portal, straight ahead with nothing to cross on the way.
		Core.addCritter(rift, { kind = "wild", creature = "moonmoth", islet = layout.islets[1].id, pos = origin + layout.friend })
	end
	return rift
end

-- Members ---------------------------------------------------------------------------

function Rift.join(rift: Core.Rift, player: Player)
	local spawnAt = rift.origin + rift.layout.spawn + Vector3.new(rift.everJoined % 3 * 4 - 4, 0, 0)
	local member: Core.Member = {
		player = player,
		joinedAt = Core.now(),
		coins = 0,
		dust = 0,
		xp = 0,
		caught = {},
		taken = {},
		gate = 0,
		bubbleUntil = nil,
		boopAt = 0,
		hitAt = 0,
		islet = 1,
		safe = spawnAt,
		lastPos = nil,
		travel = 0,
		distrustUntil = 0,
		trail = {},
		events = 0,
		page = nil,
	}
	-- The next page of the journal is somewhere out there, for this player only.
	if not rift.tutorial and Story.next(player) and #rift.layout.gates > 0 then
		member.page = rift.origin + rift.layout.gates[rift.rng:NextInteger(1, #rift.layout.gates)] + Vector3.new(0, 3.5, 0)
	end
	rift.members[player] = member
	rift.everJoined += 1
	player:SetAttribute("Rift", rift.id)

	-- Someone who keeps meeting old friends is due a new one.
	local profile = Data.get(player)
	if profile and not rift.tutorial and profile.sinceNew >= Game.NewSpeciesGuarantee then
		local due: string? = nil
		for _, id in rift.world.creatures do
			if not profile.creatures[id] and (not due or Rarities.byId[Creatures.byId[id].rarity].order < Rarities.byId[Creatures.byId[due].rarity].order) then
				due = id
			end
		end
		if due then
			Core.spawnWild(rift, due)
		end
	end

	local critters = {}
	for _, critter in rift.critters do
		table.insert(critters, Core.critterView(critter))
	end
	local pickups = {}
	for _, loot in rift.loot do
		table.insert(pickups, { id = loot.id, kind = loot.kind, pos = loot.pos, lands = loot.lands })
	end
	local event = rift.event
	Net.event("RiftJoined"):FireClient(player, {
		id = rift.id,
		origin = rift.origin,
		world = rift.world.id,
		depth = rift.depthIndex,
		tutorial = rift.tutorial,
		gravity = rift.modifier.gravity,
		bounce = rift.modifier.bounce,
		modifier = rift.modifier.id,
		critters = critters,
		pickups = pickups,
		page = member.page,
		event = if event then { id = event.id, endsAt = event.endsAt, payload = event.payload } else nil,
	})
	rift.nextStateAt = 0
	Characters.teleport(player, CFrame.new(spawnAt + Vector3.new(0, 4, 0)))
	member.lastPos = spawnAt
end

-- Takes a player out and settles up. `how` is "escape", "collapse" or "left".
function Rift.leave(rift: Core.Rift, player: Player, how: string)
	local member = rift.members[player]
	if not member then
		return
	end
	local now = Core.now()
	local others = 0
	local hasFriend = false
	for other, theirs in rift.members do
		if other ~= player and now - theirs.joinedAt > 20 then
			others += 1
			hasFriend = hasFriend or (other:GetAttribute(`Friend{player.UserId}`) == true)
		end
	end
	-- Friends who escaped just ahead of you still count as company.
	others = math.max(others, if now - member.joinedAt > 20 then rift.everJoined - 1 else 0)

	rift.members[player] = nil
	player:SetAttribute("Rift", nil)
	player:SetAttribute("SpeedBoost", nil)
	for _, critter in rift.critters do
		critter.helpers[player] = nil
	end
	Characters.scale(player, 1)
	Characters.stats(player)
	local root = Characters.root(player)
	if root and member.bubbleUntil then
		root.Anchored = false
	end

	local profile = Data.get(player)
	if not profile then
		return
	end
	local elapsed = now - rift.startedAt
	local heat = Formulas.heat(elapsed)
	local escaped = how == "escape"
	local share = Formulas.escapeShare(member.coins, member.dust, heat, others, hasFriend, now < rift.gateBonusUntil)
	if not escaped then
		share = { coins = math.floor(member.coins * Game.EjectKeep), dust = math.floor(member.dust * Game.EjectKeep), total = Game.EjectKeep, party = 0, friends = 0, solo = 0 }
	end
	local xp = member.xp + member.events * 10 + (if escaped then 30 else 10)
	xp *= 1 + Formulas.passive(profile, "xp")

	Rewards.coins(player, share.coins, "Rift")
	Rewards.dust(player, share.dust, "Rift")
	Rewards.xp(player, xp)
	Rewards.rankXp(player, (if escaped then 40 else 15) * rift.depthIndex + member.events * 5)

	local foundNew = false
	for _, caught in member.caught do
		foundNew = foundNew or caught.new
	end
	if not rift.tutorial then
		profile.sinceNew = if foundNew then 0 else profile.sinceNew + 1
	end
	Missions.progress(player, "runs", 1)
	Missions.progress(player, "coins", share.coins)
	if escaped then
		Missions.progress(player, "escape", 1)
		if others > 0 then
			Missions.progress(player, "partyEscape", 1)
		end
		if heat >= 1.6 then
			Missions.progress(player, "hotEscape", 1)
		end
	end
	Analytics.event(player, if escaped then "RiftEscaped" elseif how == "collapse" then "RiftCollapsed" else "RiftLeft", math.floor(elapsed))
	if rift.tutorial and profile.tutorial == 0 and how ~= "left" then
		profile.tutorial = 1
		Data.push(player, "tutorial")
		Story.found(player) -- the first page is on us
		Analytics.onboarding(player, "Escaped")
	end

	if how ~= "left" then
		Net.event("Results"):FireClient(player, {
			escaped = escaped,
			coins = share.coins,
			dust = share.dust,
			xp = math.floor(xp),
			heat = heat,
			party = share.party,
			friends = share.friends,
			solo = share.solo,
			gateBonus = escaped and now < rift.gateBonusUntil,
			caught = member.caught,
			events = member.events,
			tutorial = rift.tutorial,
		})
		Net.event("RiftLeft"):FireClient(player)
		local home = Characters.home
		if home then
			task.spawn(Characters.teleport, player, home(player))
		end
	end
end

-- The Drum Temple -------------------------------------------------------------------

local function stepChallenge(rift: Core.Rift, now: number)
	local challenge = rift.challenge
	local templeId = rift.layout.temple
	if not templeId or challenge.phase == "done" or rift.gone[templeId] then
		return
	end
	local temple = rift.origin + rift.layout.islets[templeId].pos

	local function standingOn(at: Vector3): Player?
		for player, member in rift.members do
			local root = Characters.root(player)
			if root and not member.bubbleUntil then
				local offset = root.Position - at
				if Core.flat(offset).Magnitude < 5.2 and offset.Y > 2 and offset.Y < 11 then
					return player
				end
			end
		end
		return nil
	end
	local function light(index: number)
		challenge.lit = index
		-- Gets quicker, but never quicker than a brisk run across the temple.
		challenge.deadline = now + math.max(3.2, 5 - challenge.hits * 0.2)
		Core.broadcast(rift, "Challenge", { phase = "drum", lit = index, hits = challenge.hits, need = challenge.need, deadline = challenge.deadline })
	end
	local function another(): number
		local index = rift.rng:NextInteger(1, #rift.layout.drums - 1)
		return if index >= challenge.lit and challenge.lit > 0 then index + 1 else index
	end

	if challenge.phase == "idle" then
		if now > challenge.deadline and standingOn(temple) then
			challenge.phase = "drum"
			challenge.hits = 0
			challenge.need = 8
			challenge.lit = 0
			light(another())
		end
	elseif challenge.phase == "drum" then
		local drummer = standingOn(rift.origin + rift.layout.drums[challenge.lit])
		if drummer then
			challenge.hits += 1
			if challenge.hits < challenge.need then
				light(another())
				return
			end
			challenge.phase = "done"
			Core.broadcast(rift, "Challenge", { phase = "won", lit = 0, hits = challenge.hits, need = challenge.need })
			local prize: { string } = {}
			for i = 1, 16 do
				table.insert(prize, if i % 4 == 0 then "dust" else "gem")
			end
			Core.burst(rift, temple, prize, 14)
			-- The drums wake something Epic or better. Same odds as the wild, within those tiers.
			local rare: { string } = {}
			for _, id in rift.world.creatures do
				if Rarities.byId[Creatures.byId[id].rarity].order >= 4 then
					table.insert(rare, id)
				end
			end
			local chosen = Odds.pick(Odds.creatures(rare, 1, nil), rift.rng:NextNumber())
			Core.addCritter(rift, { kind = "wild", creature = chosen, islet = templeId, pos = temple + Vector3.new(0, 0, 9) })
			for player in rift.members do
				local root = Characters.root(player)
				if root and (root.Position - temple).Magnitude < 60 then
					Missions.progress(player, "challenge", 1)
					Analytics.event(player, "DrumTemple")
				end
			end
		elseif now > challenge.deadline then
			challenge.phase = "idle"
			challenge.deadline = now + 3
			Core.broadcast(rift, "Challenge", { phase = "lost", lit = 0, hits = challenge.hits, need = challenge.need })
		end
	end
end

-- Members, ten times a second -----------------------------------------------------------

local function stepMember(rift: Core.Rift, player: Player, member: Core.Member, now: number, dt: number)
	local root = Characters.root(player)
	if not root then
		return
	end
	if member.bubbleUntil then
		if now > member.bubbleUntil then
			Core.pop(rift, member, nil)
		end
		return
	end
	local pos = root.Position
	if (pos - rift.origin).Magnitude > 700 then
		return -- still being teleported in
	end

	-- Clients own their character's position, so treat big jumps as suspect: no loot
	-- and no boops until it settles. Nobody is kicked for lag.
	local last = member.lastPos
	member.travel = math.min(member.travel + 170 * dt, 260)
	if last then
		member.travel -= Core.flat(pos - last).Magnitude
		if member.travel < 0 then
			member.travel = 0
			member.distrustUntil = now + 2
		end
	end
	member.lastPos = pos

	table.insert(member.trail, { t = now, pos = pos })
	while member.trail[1] and member.trail[1].t < now - 0.8 do
		table.remove(member.trail, 1)
	end

	if pos.Y < rift.origin.Y - 45 then
		Core.bubble(rift, member)
		return
	end
	local islet = Core.isletAt(rift, pos)
	if islet then
		member.islet = islet.id
		if pos.Y - (rift.origin.Y + islet.pos.Y) < 5 then
			member.safe = Vector3.new(pos.X, rift.origin.Y + islet.pos.Y, pos.Z)
		end
		if islet.kind == "secret" and not rift.secretFound[player] then
			rift.secretFound[player] = true
			Core.gain(rift, member, "coin", 50)
			Core.sendCarried(member, {})
			Missions.progress(player, "secret", 1)
			Rewards.toast(player, "You found the secret hideout!", "good")
		end
	end

	if now >= member.distrustUntil then
		local profile = Data.get(player)
		local reach = Game.PickupRadius * (1 + (if profile then Formulas.passive(profile, "magnet") else 0))
		local taken: { number } = {}
		for _, loot in rift.loot do
			if not member.taken[loot.id] and (not loot.lands or now >= loot.lands) and (loot.pos - pos).Magnitude < reach then
				member.taken[loot.id] = true
				Core.gain(rift, member, loot.kind, loot.value)
				table.insert(taken, loot.id)
			end
		end
		if #taken > 0 then
			Core.sendCarried(member, taken)
		end
		if member.page and (member.page - pos).Magnitude < Game.PickupRadius + 1 then
			member.page = nil
			Story.found(player)
		end
	end

	-- Standing in the exit fills a ring; stepping out empties it. No menu, no mistakes.
	local toGate = pos - (rift.origin + rift.gate)
	local inside = rift.gateOpen and now >= member.distrustUntil and Core.flat(toGate).Magnitude < Game.GateRadius and math.abs(toGate.Y) < 14
	member.gate = if inside then member.gate + dt else 0
	local shown = math.round(math.clamp(member.gate / Game.GateChannel, 0, 1) * 10) / 10
	if player:GetAttribute("Gate") ~= shown then
		player:SetAttribute("Gate", shown)
	end
	if member.gate >= Game.GateChannel then
		player:SetAttribute("Gate", 0)
		Rift.leave(rift, player, "escape")
	end
end

-- Events ------------------------------------------------------------------------------

local function stopEvent(rift: Core.Rift)
	local event = rift.event
	if event then
		rift.event = nil
		event.stop()
		Core.broadcast(rift, "EventStop", event.id)
		for player, member in rift.members do
			member.events += 1
			Missions.progress(player, "event", 1)
			if rift.tutorial then
				Analytics.onboarding(player, "FirstEvent")
			end
		end
	end
end

function Rift.startEvent(rift: Core.Rift, id: string)
	stopEvent(rift)
	local info = EventList.byId[id]
	local running = Events[id](rift, info.seconds)
	local endsAt = Core.now() + info.seconds
	rift.event = { id = id, stop = running.stop, update = running.update, endsAt = endsAt, payload = running.payload }
	Core.broadcast(rift, "EventStart", id, endsAt, running.payload)
end

local function stepEvents(rift: Core.Rift, now: number, dt: number, remaining: number)
	local event = rift.event
	if event then
		if event.update then
			event.update(dt)
		end
		if now >= event.endsAt then
			stopEvent(rift)
			-- The tutorial has exactly one event.
			rift.nextEventAt = if rift.tutorial then math.huge else now + Game.EventGap * rift.depth.eventGap * rift.modifier.events
		end
		return
	end
	-- Nothing new in the last moments: the collapse is its own event.
	if remaining < Game.CollapseSeconds and not rift.tutorial then
		return
	end
	if not rift.warned and now >= rift.nextEventAt - Game.EventWarning then
		if #rift.bag == 0 then
			-- Every event once, in a random order, before any repeats.
			for _, info in EventList.list do
				if info.world and info.world ~= rift.world.id then
					continue
				end
				table.insert(rift.bag, rift.rng:NextInteger(1, #rift.bag + 1), info.id)
			end
		end
		local id = if rift.tutorial then "slimefloor" else table.remove(rift.bag) :: string
		rift.warned = id
		Core.broadcast(rift, "EventWarn", id)
	elseif rift.warned and now >= rift.nextEventAt then
		local id = rift.warned
		rift.warned = nil
		Rift.startEvent(rift, id)
	end
end

-- Islets furthest from the exit fall first, never the hub or the one with the exit.
local function crumble(rift: Core.Rift)
	local gateIslet = Core.isletAt(rift, rift.origin + rift.gate + Vector3.new(0, 1, 0))
	local furthest: MapLayout.Islet? = nil
	for _, islet in rift.layout.islets do
		if islet.id ~= 1 and not rift.gone[islet.id] and islet ~= gateIslet then
			if not furthest or (islet.pos - rift.gate).Magnitude > (furthest.pos - rift.gate).Magnitude then
				furthest = islet
			end
		end
	end
	if not furthest then
		return
	end
	local id, at, radius = furthest.id, rift.origin + furthest.pos, furthest.radius
	Core.broadcast(rift, "Islet", id)
	local model = rift.isletModels[id]
	model:SetAttribute("Crumbling", true)
	task.delay(2.5, function()
		if rift.over then
			return
		end
		rift.gone[id] = true
		model:Destroy()
		Scenery.sink(at, radius)
		for _, critter in table.clone(rift.critters) do
			if critter.islet == id then
				Core.removeCritter(rift, critter, "left")
			end
		end
	end)
end

-- One tick, about ten a second.
function Rift.step(rift: Core.Rift, dt: number)
	local now = Core.now()
	local elapsed = now - rift.startedAt
	local remaining = rift.seconds - elapsed

	if remaining <= 0 then
		for player in table.clone(rift.members) do
			Rift.leave(rift, player, "collapse")
		end
		return
	end
	if not rift.gateOpen and elapsed >= (if rift.tutorial then 22 else Game.GateOpensAt) then
		rift.gateOpen = true
		rift.nextStateAt = 0
	end

	for player, member in table.clone(rift.members) do
		stepMember(rift, player, member, now, dt)
	end
	stepEvents(rift, now, dt, remaining)
	stepChallenge(rift, now)
	Core.stepCritters(rift, dt)

	if not rift.tutorial then
		if now >= rift.nextSpawnAt then
			-- Fill up quickly at the start, then trickle.
			rift.nextSpawnAt = now + (if elapsed < 2 then 0 else 3)
			local wild = 0
			for _, critter in rift.critters do
				if critter.kind == "wild" and not critter.expires then
					wild += 1
				end
			end
			if wild < rift.depth.critters then
				Core.spawnWild(rift)
			end
		end
		if remaining < Game.CollapseSeconds and now >= rift.nextCrumbleAt then
			rift.nextCrumbleAt = now + 2.4
			crumble(rift)
		end
	end

	if now >= rift.nextStateAt then
		rift.nextStateAt = now + 1
		local names = {}
		for player in rift.members do
			table.insert(names, player.DisplayName)
		end
		Core.broadcast(rift, "RiftState", {
			endsAt = rift.startedAt + rift.seconds,
			startedAt = rift.startedAt,
			seconds = rift.seconds,
			gate = rift.origin + rift.gate,
			gateOpen = rift.gateOpen,
			gateBonusUntil = rift.gateBonusUntil,
			party = names,
			boosts = rift.boosts,
		})
	end
end

function Rift.useBoost(rift: Core.Rift, player: Player, id: string, seconds: number, speed: number)
	rift.boosts[id] = Core.now() + seconds
	for member in rift.members do
		if speed ~= 1 then
			member:SetAttribute("SpeedBoost", speed)
			Characters.stats(member)
			task.delay(seconds, function()
				if member.Parent and (rift.boosts[id] or 0) <= Core.now() + 0.5 then
					member:SetAttribute("SpeedBoost", nil)
					Characters.stats(member)
				end
			end)
		end
	end
	rift.nextStateAt = 0
end

function Rift.destroy(rift: Core.Rift)
	rift.over = true
	stopEvent(rift)
	rift.model:Destroy()
	for _, islet in rift.layout.islets do
		if not rift.gone[islet.id] then
			Scenery.sink(rift.origin + islet.pos, islet.radius)
		end
	end
end

return Rift
