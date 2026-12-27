--!strict
-- Everything that rotates by day, worked out from the day number alone so every
-- server agrees without talking to each other.

local Missions = require(script.Parent.Parent.Config.Missions)
local Modifiers = require(script.Parent.Parent.Config.Modifiers)
local Creatures = require(script.Parent.Parent.Config.Creatures)
local Worlds = require(script.Parent.Parent.Config.Worlds)

local Daily = {}

export type Day = { day: number, missions: { string }, modifier: Modifiers.Modifier, visitor: string, visitors: { [string]: string } }

function Daily.of(day: number): Day
	local rng = Random.new(day * 7919 + 17)
	local order: { string } = {}
	for _, mission in Missions.pool do
		table.insert(order, mission.id)
	end
	for i = #order, 2, -1 do
		local j = rng:NextInteger(1, i)
		order[i], order[j] = order[j], order[i]
	end
	local missions = { order[1], order[2], order[3], Missions.social[rng:NextInteger(1, #Missions.social)].id }

	-- One visitor per world. Uncommon to Epic: exciting, but never the rarest things.
	local visitors: { [string]: string } = {}
	for _, world in Worlds.list do
		local able: { string } = {}
		for _, id in world.creatures do
			local rarity = Creatures.byId[id].rarity
			if rarity == "Uncommon" or rarity == "Rare" or rarity == "Epic" then
				table.insert(able, id)
			end
		end
		visitors[world.id] = able[rng:NextInteger(1, #able)]
	end
	return {
		day = day,
		missions = missions,
		modifier = Modifiers.list[(day % #Modifiers.list) + 1],
		visitor = visitors.jungle,
		visitors = visitors,
	}
end

return Daily
