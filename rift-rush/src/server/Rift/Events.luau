--!strict
-- Server half of the rift events. Anything that pushes or shrinks a player's view
-- happens on their own client (client/World/EventFx); this side owns loot, creatures
-- and timing.
--
-- Each event starts and returns: a payload for clients, an optional update called ten
-- times a second, and a stop that puts everything back.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local MapLayout = require(Shared.Lib.MapLayout)
local Characters = require(script.Parent.Parent.Services.Characters)
local Core = require(script.Parent.Core)

export type Running = { payload: any, update: ((number) -> ())?, stop: () -> () }
type Start = (Core.Rift, number) -> Running

local Events: { [string]: Start } = {}

local function nothing() end

-- The islets people are on, so the fun happens where someone will see it.
local function busy(rift: Core.Rift): { MapLayout.Islet }
	local seen: { [number]: boolean } = {}
	local list: { MapLayout.Islet } = {}
	for _, member in rift.members do
		if not seen[member.islet] and not rift.gone[member.islet] then
			seen[member.islet] = true
			table.insert(list, rift.layout.islets[member.islet])
		end
	end
	return if #list > 0 then list else { rift.layout.islets[1] }
end

local function nearestMember(rift: Core.Rift, to: Vector3): (Core.Member?, BasePart?)
	local best, bestRoot: BasePart?, bestDistance = nil, nil, math.huge
	for player, member in rift.members do
		local root = Characters.root(player)
		if root and not member.bubbleUntil then
			local distance = (root.Position - to).Magnitude
			if distance < bestDistance then
				best, bestRoot, bestDistance = member, root, distance
			end
		end
	end
	return best, bestRoot
end

function Events.wave(rift, _seconds)
	local angle = rift.rng:NextNumber(0, 2 * math.pi)
	local across = Vector3.new(math.cos(angle), 0, math.sin(angle))
	-- Coins to snatch if you surf high enough.
	local items = {}
	for _, islet in busy(rift) do
		for i = -2, 2 do
			table.insert(items, { kind = if i == 0 then "gem" else "coin", pos = rift.origin + islet.pos + across * i * 7 + Vector3.new(0, 20 - math.abs(i) * 2, 0) })
		end
	end
	Core.addLoot(rift, items)
	return {
		payload = { direction = across, startAt = Core.now() + 1, speed = 55, reach = 260, origin = rift.origin },
		stop = nothing,
	}
end

function Events.tiny(rift, _seconds)
	for _, islet in busy(rift) do
		local items = {}
		for i = 1, 12 do
			table.insert(items, { kind = if i % 6 == 0 then "gem" else "coin", pos = Core.spotOn(rift, islet) + Vector3.new(0, 1.2, 0) })
		end
		Core.addLoot(rift, items)
	end
	local function scale(to: number)
		for player in rift.members do
			Characters.scale(player, to)
		end
	end
	scale(0.35)
	return {
		payload = {},
		update = function()
			scale(0.35) -- catches anyone who joined or respawned
		end,
		stop = function()
			scale(1)
		end,
	}
end

function Events.slimefloor(rift, _seconds)
	for _, islet in busy(rift) do
		local items = {}
		for i = 1, 8 do
			table.insert(items, { kind = if i % 4 == 0 then "gem" else "coin", pos = Core.spotOn(rift, islet) + Vector3.new(0, 11 + i % 3 * 2, 0) })
		end
		Core.addLoot(rift, items)
	end
	return { payload = {}, stop = nothing }
end

function Events.bigboy(rift, seconds)
	-- The nearest calm creature to someone becomes enormous.
	local _, root = nearestMember(rift, rift.origin)
	local near = if root then root.Position else rift.origin
	local chosen: Core.Critter? = nil
	for _, critter in rift.critters do
		if critter.kind == "wild" and not critter.expires and (not chosen or (critter.pos - near).Magnitude < (chosen.pos - near).Magnitude) then
			chosen = critter
		end
	end
	local giant = chosen or Core.addCritter(rift, { kind = "wild", creature = "blobble", islet = 1, pos = Core.spotOn(rift, rift.layout.islets[1]) })
	local hearts, max = giant.hearts, giant.max
	giant.kind = "giant"
	giant.hearts, giant.max = 16, 16
	return {
		payload = { critter = giant.id, scale = 6, seconds = seconds },
		stop = function()
			if rift.critters[giant.id] then
				giant.kind = "wild"
				giant.hearts, giant.max = math.min(hearts, 1), max -- worn out: one boop will do
			end
		end,
	}
end

function Events.gravity(rift, _seconds)
	for _, islet in busy(rift) do
		local items = {}
		for i = 1, 14 do
			local a = i / 14 * 4 * math.pi
			local r = islet.radius * 0.45
			table.insert(items, { kind = if i % 5 == 0 then "gem" else "coin", pos = rift.origin + islet.pos + Vector3.new(math.cos(a) * r, 6 + i * 1.8, math.sin(a) * r) })
		end
		Core.addLoot(rift, items)
	end
	local angle = rift.rng:NextNumber(0, 2 * math.pi)
	return { payload = { drift = Vector3.new(math.cos(angle), 0, math.sin(angle)) }, stop = nothing }
end

function Events.rain(rift, seconds)
	local nextDrop = 0
	local stopAt = Core.now() + seconds - 1.5
	return {
		payload = {},
		update = function()
			local now = Core.now()
			if now < nextDrop or now > stopAt then
				return
			end
			nextDrop = now + 0.45
			local items = {}
			for _, islet in busy(rift) do
				for _ = 1, 2 do
					local roll = rift.rng:NextNumber()
					local kind = if roll < 0.08 then "dust" elseif roll < 0.3 then "gem" else "coin"
					table.insert(items, { kind = kind, pos = Core.spotOn(rift, islet) + Vector3.new(0, 2.5, 0), lands = now + 1.4 })
				end
			end
			Core.addLoot(rift, items)
		end,
		stop = nothing,
	}
end

function Events.fog(rift, seconds)
	local ends = Core.now() + seconds
	for _, islet in busy(rift) do
		local near = rift.origin + islet.pos
		for _ = 1, 2 do
			Core.spawnWild(rift, rift.world.fogCreatures[rift.rng:NextInteger(1, #rift.world.fogCreatures)], near, ends)
		end
	end
	return { payload = {}, stop = nothing }
end

function Events.melon(rift, _seconds)
	local islet = busy(rift)[1]
	local melon = Core.addCritter(rift, {
		kind = "melon",
		creature = "blobble",
		islet = islet.id,
		pos = rift.origin + islet.pos + Vector3.new(islet.radius + 20, 30, 0),
	})
	local born = Core.now()
	return {
		payload = { critter = melon.id },
		update = function(dt)
			local member, root = nearestMember(rift, melon.pos)
			if not member or not root then
				return
			end
			local now = Core.now()
			local offset = Core.flat(root.Position - melon.pos)
			-- A touch slower than a run, and it bounces, so it always almost gets you.
			local step = math.min(17 * dt, offset.Magnitude)
			local ground = rift.origin.Y + rift.layout.islets[member.islet].pos.Y
			local settle = melon.pos.Y - math.abs(math.sin((now - dt - born) * 3)) * 5
			local y = settle + (ground - settle) * math.min(1, dt * 2.5) + math.abs(math.sin((now - born) * 3)) * 5
			local flat = Core.flat(melon.pos)
			if offset.Magnitude > 0.5 then
				flat += offset.Unit * step
				melon.yaw = math.atan2(-offset.X, -offset.Z)
			end
			melon.pos = Vector3.new(flat.X, y, flat.Z)
			melon.moving = true
			for player, other in rift.members do
				local theirs = Characters.root(player)
				if theirs and not other.bubbleUntil and now - other.hitAt > 2 and (theirs.Position - melon.pos - Vector3.new(0, 6, 0)).Magnitude < 9 then
					other.hitAt = now
					local away = Core.flat(theirs.Position - melon.pos)
					away = if away.Magnitude > 0.1 then away.Unit else Vector3.xAxis
					Net.event("Knock"):FireClient(player, away * 45 + Vector3.new(0, 70, 0), "melon")
					-- A few coins pop out. Anyone can grab them, including you.
					local lost = math.min(other.coins, 10)
					other.coins -= lost
					if lost >= 5 then
						Core.burst(rift, theirs.Position - Vector3.new(0, 3, 0), { "coin", "coin", "coin" }, 9)
					end
					Core.sendCarried(other, {})
				end
			end
		end,
		stop = function()
			Core.burst(rift, melon.pos, { "gem", "gem", "coin", "coin", "coin", "coin" }, 8)
			Core.removeCritter(rift, melon, "splat")
		end,
	}
end

function Events.gateshift(rift, seconds)
	local spots: { Vector3 } = {}
	for _, spot in rift.layout.gates do
		local islet = Core.isletAt(rift, rift.origin + spot + Vector3.new(0, 1, 0))
		if islet and (spot - rift.gate).Magnitude > 20 then
			table.insert(spots, spot)
		end
	end
	if #spots > 0 then
		Core.gateModel(rift, spots[rift.rng:NextInteger(1, #spots)])
	end
	rift.gateOpen = true
	rift.gateBonusUntil = Core.now() + seconds
	rift.nextStateAt = 0
	return {
		payload = { gate = rift.origin + rift.gate },
		stop = function()
			rift.gateBonusUntil = 0
		end,
	}
end

function Events.copycat(rift, seconds)
	local ends = Core.now() + seconds
	local cats: { [Player]: Core.Critter } = {}
	local jumped: { [Player]: number } = {}
	return {
		payload = {},
		update = function()
			local now = Core.now()
			for player, member in rift.members do
				local cat = cats[player]
				if not cat then
					cat = Core.addCritter(rift, { kind = "copycat", creature = "mangobo", islet = member.islet, pos = member.safe, expires = ends, owner = player })
					cats[player] = cat
				end
				-- Do whatever they did most of a second ago, one step to the side.
				local past = member.trail[1]
				local latest = member.trail[#member.trail]
				if past and latest and not member.bubbleUntil then
					local ground = rift.origin.Y + rift.layout.islets[member.islet].pos.Y
					local to = past.pos + Vector3.new(6, -3, 0)
					local delta = Core.flat(to - cat.pos)
					cat.moving = delta.Magnitude > 0.3
					if cat.moving then
						cat.yaw = math.atan2(-delta.X, -delta.Z)
					end
					cat.pos = Vector3.new(to.X, math.max(to.Y, ground), to.Z)
					if latest.pos.Y > ground + 7 and now - (jumped[player] or 0) > 1.1 then
						jumped[player] = now
						Core.burst(rift, Vector3.new(cat.pos.X, ground, cat.pos.Z), { "coin", "coin" }, 3)
					end
				end
			end
		end,
		stop = function()
			for _, cat in cats do
				Core.removeCritter(rift, cat, "left")
			end
		end,
	}
end

-- Frostfall only: snowballs the size of sheds roll across, one after another. Clients work
-- out where each one is from the same numbers, and whether it got them.
function Events.avalanche(rift, seconds)
	local balls: { { at: Vector3, direction: Vector3, side: number, startAt: number, reach: number, speed: number } } = {}
	local now = Core.now()
	for _, islet in busy(rift) do
		local angle = rift.rng:NextNumber(0, 2 * math.pi)
		for i = 1, 7 do
			local a = angle + rift.rng:NextNumber(-0.35, 0.35)
			table.insert(balls, {
				at = rift.origin + islet.pos,
				direction = Vector3.new(math.cos(a), 0, math.sin(a)),
				side = rift.rng:NextNumber(-0.7, 0.7) * islet.radius,
				startAt = now + 0.6 + i * 1.7,
				reach = islet.radius + 14,
				speed = 34,
			})
		end
		if #balls >= 21 then
			break
		end
	end
	local pending = table.clone(balls)
	return {
		payload = { balls = balls, radius = 5 },
		update = function()
			local t = Core.now()
			for i = #pending, 1, -1 do
				local ball = pending[i]
				-- It falls apart three quarters of the way over.
				if t >= ball.startAt + ball.reach * 1.5 / ball.speed then
					table.remove(pending, i)
					local across = Vector3.new(-ball.direction.Z, 0, ball.direction.X)
					local out = ball.direction * ball.reach * 0.5 + across * ball.side
					local most = ball.reach - 20
					if out.Magnitude > most then
						out = out.Unit * most
					end
					Core.burst(rift, ball.at + out, { "coin", "coin", "coin", if i % 2 == 0 then "gem" else "coin" }, 6)
				end
			end
		end,
		stop = nothing,
	}
end

-- Glitch City only: be on the right colour when the music stops.
function Events.dance(rift, seconds)
	type Spot = { pos: Vector3, color: number }
	local floors: { { center: Vector3, reach: number, spots: { Spot } } } = {}
	local used: { [number]: boolean } = {}
	for _, islet in busy(rift) do
		local reach = islet.radius * 0.52
		local spots: { Spot } = {}
		for i = 1, 10 do
			local a = i / 10 * 2 * math.pi
			local pos = islet.pos + Vector3.new(math.cos(a), 0, math.sin(a)) * reach
			local free = (pos - rift.gate).Magnitude > 13
			for _, prop in rift.layout.props do
				free = free and (prop.islet ~= islet.id or (prop.pos - pos).Magnitude > 6)
			end
			for _, pad in rift.layout.pads do
				free = free and (pad.from - pos).Magnitude > 8
			end
			if free then
				local color = #spots % 4 + 1
				used[color] = true
				table.insert(spots, { pos = rift.origin + pos, color = color })
			end
		end
		if #spots >= 2 then
			table.insert(floors, { center = rift.origin + islet.pos, reach = reach, spots = spots })
		end
		if #floors >= 3 then
			break
		end
	end
	local rounds: { { color: number, endsAt: number } } = {}
	local colors: { number } = {}
	for color = 1, 4 do
		-- Only colours that every floor has.
		local everywhere = #floors > 0
		for _, floor in floors do
			local here = false
			for _, spot in floor.spots do
				here = here or spot.color == color
			end
			everywhere = everywhere and here
		end
		if everywhere then
			table.insert(colors, color)
		end
	end
	local at = Core.now() + 1
	while #colors > 0 and at + 4.5 < Core.now() + seconds do
		at += 4.5 - #rounds * 0.25
		table.insert(rounds, { color = colors[rift.rng:NextInteger(1, #colors)], endsAt = at })
	end
	local round = 1
	return {
		payload = { floors = floors, rounds = rounds, radius = 4.6 },
		update = function()
			local call = rounds[round]
			if not call or Core.now() < call.endsAt then
				return
			end
			round += 1
			for player, member in rift.members do
				local root = Characters.root(player)
				if not root or member.bubbleUntil then
					continue
				end
				for _, floor in floors do
					local offset = root.Position - floor.center
					if Core.flat(offset).Magnitude > floor.reach + 8 or math.abs(offset.Y) > 16 then
						continue
					end
					local right = false
					for _, spot in floor.spots do
						right = right or (spot.color == call.color and Core.flat(root.Position - spot.pos).Magnitude < 5.4)
					end
					if right and Core.now() >= member.distrustUntil then
						Core.gain(rift, member, "gem", 12)
						Core.sendCarried(member, {})
					elseif not right then
						Net.event("Knock"):FireClient(player, Vector3.new(0, 58, 0), "dance")
					end
				end
			end
		end,
		stop = nothing,
	}
end

return Events
