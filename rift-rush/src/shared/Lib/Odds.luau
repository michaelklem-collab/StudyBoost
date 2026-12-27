--!strict
-- Every random roll that players care about. The odds screen in the game reads the
-- same functions the server rolls with, so what is shown is what happens.

local Rarities = require(script.Parent.Parent.Config.Rarities)
local Creatures = require(script.Parent.Parent.Config.Creatures)
local Mutations = require(script.Parent.Parent.Config.Mutations)

local Odds = {}

export type Chance = { id: string, chance: number }

-- Chance of each rarity. `luck` multiplies the weight of Rare and above.
function Odds.rarities(ids: { string }, luck: number): { Chance }
	local present: { [string]: boolean } = {}
	for _, id in ids do
		present[Creatures.byId[id].rarity] = true
	end
	local total = 0
	local chances: { Chance } = {}
	for _, rarity in Rarities.list do
		if present[rarity.id] then
			local weight = rarity.weight * (if rarity.order >= 3 then luck else 1)
			total += weight
			table.insert(chances, { id = rarity.id, chance = weight })
		end
	end
	for _, entry in chances do
		entry.chance /= total
	end
	return chances
end

-- Chance of each creature. Inside a rarity all are equal, except today's visitor,
-- which counts as five.
function Odds.creatures(ids: { string }, luck: number, visitor: string?): { Chance }
	local shares: { [string]: number } = {}
	for _, id in ids do
		local rarity = Creatures.byId[id].rarity
		shares[rarity] = (shares[rarity] or 0) + (if id == visitor then 5 else 1)
	end
	local rarityChance: { [string]: number } = {}
	for _, entry in Odds.rarities(ids, luck) do
		rarityChance[entry.id] = entry.chance
	end
	local chances: { Chance } = {}
	for _, id in ids do
		local rarity = Creatures.byId[id].rarity
		local share = (if id == visitor then 5 else 1) / shares[rarity]
		table.insert(chances, { id = id, chance = rarityChance[rarity] * share })
	end
	return chances
end

function Odds.pick(chances: { Chance }, roll: number): string
	local passed = 0
	for _, entry in chances do
		passed += entry.chance
		if roll < passed then
			return entry.id
		end
	end
	return chances[#chances].id
end

-- "none" or a mutation id. `boost` is the daily modifier's multiplier.
function Odds.mutation(roll: number, boost: number): string
	local passed = 0
	for _, mutation in Mutations.list do
		passed += boost / mutation.oneIn
		if roll < passed then
			return mutation.id
		end
	end
	return "none"
end

return Odds
