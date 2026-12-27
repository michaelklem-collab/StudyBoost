--!strict
-- Pure game maths. No Roblox services, so all of it can be tested outside Studio.

local Game = require(script.Parent.Parent.Config.Game)
local Rarities = require(script.Parent.Parent.Config.Rarities)
local Creatures = require(script.Parent.Parent.Config.Creatures)
local Types = require(script.Parent.Parent.Types)

local Formulas = {}

-- XP to go from `level` to the next one. Level 2 arrives during the first real run.
function Formulas.xpForLevel(level: number): number
	return math.floor(50 * level ^ 1.4)
end

function Formulas.xpForRank(rank: number): number
	return math.floor(80 * rank ^ 1.5)
end

-- Adds xp and rolls over any levels gained.
function Formulas.addXp(level: number, xp: number, gained: number, need: (number) -> number): (number, number)
	xp += gained
	while xp >= need(level) do
		xp -= need(level)
		level += 1
	end
	return level, xp
end

-- Loot multiplier for staying longer.
function Formulas.heat(elapsed: number): number
	return math.min(Game.HeatMax, 1 + math.floor(elapsed / Game.HeatEvery) * Game.HeatStep)
end

export type Share = { coins: number, dust: number, total: number, party: number, friends: number, solo: number }

-- What a player banks when they escape.
function Formulas.escapeShare(coins: number, dust: number, heat: number, others: number, hasFriend: boolean, gateBonus: boolean): Share
	local party = math.min(Game.PartyBonusMax, others * Game.PartyBonusEach)
	local friends = if hasFriend then Game.FriendBonus else 0
	local solo = if others == 0 then Game.SoloBonus else 0
	local total = heat * (1 + party + friends + solo) * (if gateBonus then 1.5 else 1)
	return {
		coins = math.floor(coins * total + 0.5),
		dust = math.floor(dust * total + 0.5),
		total = total,
		party = party,
		friends = friends,
		solo = solo,
	}
end

export type EvolveCost = { friends: number, coins: number, dust: number }

local friendsForStage = {
	[2] = { 4, 3, 3, 2, 2, 2, 2 },
	[3] = { 12, 9, 7, 5, 4, 3, 3 },
}

-- Cost to reach stage 2 or 3; nil when fully evolved. Rarer creatures need fewer
-- repeat meetings, because you meet them less.
function Formulas.evolveCost(id: string, stage: number): EvolveCost?
	local creature = Creatures.byId[id]
	local nextStage = stage + 1
	if not creature or not friendsForStage[nextStage] then
		return nil
	end
	local order = Rarities.byId[creature.rarity].order
	if nextStage == 2 then
		return { friends = friendsForStage[2][order], coins = 120 * order, dust = 4 * order }
	end
	return { friends = friendsForStage[3][order], coins = 700 * order, dust = 20 * order }
end

-- The companion's bonus for one kind of passive, as a fraction (0.06 for 6%).
function Formulas.passive(profile: Types.Profile, kind: string): number
	local creature = Creatures.byId[profile.companion.id]
	local entry = profile.creatures[profile.companion.id]
	if not creature or not entry or creature.passive ~= kind then
		return 0
	end
	return Creatures.passives[kind].values[entry.stage] / 100
end

function Formulas.passiveText(id: string, stage: number): string
	local creature = Creatures.byId[id]
	local passive = Creatures.passives[creature.passive]
	return string.format(passive.text, passive.values[stage])
end

-- Coins per hour a creature living on your island puts in the jar.
function Formulas.income(id: string, stage: number): number
	return Rarities.byId[Creatures.byId[id].rarity].income * stage
end

-- Coins waiting in the island jar.
function Formulas.jar(profile: Types.Profile, now: number): number
	local hours = math.clamp((now - profile.island.jarAt) / 3600, 0, Game.JarHours)
	local perHour = 0
	for _, ref in profile.display do
		local entry = profile.creatures[ref.id]
		if entry then
			perHour += Formulas.income(ref.id, entry.stage)
		end
	end
	return math.floor(perHour * hours)
end

function Formulas.speciesCount(profile: Types.Profile): number
	local count = 0
	for _ in profile.creatures do
		count += 1
	end
	return count
end

export type Arc = { velocity: Vector3, seconds: number }

-- The jump arc from one point to another that clears both by `clearance` studs.
function Formulas.arc(from: Vector3, to: Vector3, gravity: number, clearance: number): Arc
	local apex = math.max(from.Y, to.Y) + clearance
	local up = math.sqrt(2 * gravity * (apex - from.Y))
	local seconds = up / gravity + math.sqrt(2 * (apex - to.Y) / gravity)
	return {
		velocity = Vector3.new((to.X - from.X) / seconds, up, (to.Z - from.Z) / seconds),
		seconds = seconds,
	}
end

function Formulas.arcAt(from: Vector3, arc: Arc, gravity: number, t: number): (Vector3, Vector3)
	local position = from + arc.velocity * t - Vector3.new(0, 0.5 * gravity * t * t, 0)
	local velocity = arc.velocity - Vector3.new(0, gravity * t, 0)
	return position, velocity
end

function Formulas.day(now: number): number
	return math.floor(now / 86400)
end

function Formulas.short(n: number): string
	if n >= 1e6 then
		return string.format("%.1fM", math.floor(n / 1e5) / 10)
	elseif n >= 1e4 then
		return string.format("%.1fK", math.floor(n / 100) / 10)
	end
	return tostring(math.floor(n))
end

return Formulas
