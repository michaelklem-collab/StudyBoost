--!strict
-- What is out in the Wilds today: wild creatures to make friends with and old chests.
-- Worked out from the day alone, so every server and every player agree.

local Config = require(script.Parent.Parent.Config.Wilds)
local Land = require(script.Parent.Land)

local Finds = {}

export type Find = { index: number, kind: string, at: Vector3, creature: string, yaw: number }

Finds.FRIENDS = 26
Finds.CHESTS = 14
Finds.BOOP = 17 -- how close to stand to a wild creature
Finds.OPEN = 9
Finds.ROAM = 11 -- how far a creature wanders from its spot
Finds.CHEST_COINS = 60
Finds.FRIEND_COINS = 20

-- Who lives where. Nothing here is above Rare: the finest things are still in the rifts.
local HOMES: { { string } } = {
	{ "blobble", "fernip", "nutterfly", "bongopher", "cloudcat" }, -- meadow
	{ "nutterfly", "twigglet", "snorkle", "moonmoth", "mangobo" }, -- forest
	{ "rockroach", "zoomling", "bongopher", "pangolump" }, -- desert
	{ "cloudcat", "snorkle", "rockroach", "moonmoth" }, -- mountain
	{ "puddlop", "toucanoe", "blobble" }, -- beach
	{ "rockroach", "pangolump", "zoomling" }, -- ember
}

local made: { [number]: { Find } } = {}

function Finds.today(day: number): { Find }
	if made[day] then
		return made[day]
	end
	local rng = Random.new(day * 104729 + 5)
	local list: { Find } = {}
	local total = Finds.FRIENDS + Finds.CHESTS
	for _ = 1, 4000 do
		if #list == total then
			break
		end
		local x, z = rng:NextNumber(-1, 1) * (Config.HALF - 200), rng:NextNumber(-1, 1) * (Config.HALF - 200)
		local ground = Land.at(x, z)
		local ok = ground.h > Config.SEA + 3 and ground.road > 24 and Land.slope(x, z) < 0.34
		for _, place in Config.places do
			ok = ok and math.abs(place.x - x) + math.abs(place.z - z) > place.r * 1.2
		end
		for _, other in list do
			ok = ok and (Vector3.new(x, other.at.Y, z) - other.at).Magnitude > 130
		end
		if ok then
			local homes = HOMES[ground.biome]
			table.insert(list, {
				index = #list + 1,
				kind = if #list < Finds.FRIENDS then "friend" else "chest",
				at = Vector3.new(x, ground.h, z),
				creature = homes[rng:NextInteger(1, #homes)],
				yaw = rng:NextNumber(0, 2 * math.pi),
			})
		end
	end
	made = { [day] = list }
	return list
end

return Finds
