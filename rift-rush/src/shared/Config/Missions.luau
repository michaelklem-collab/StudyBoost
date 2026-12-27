--!strict
-- Daily missions. Three are drawn each UTC day (the same three for everyone, so
-- friends can do them together) plus one optional social one. Missing a day costs
-- nothing: there are no streaks.

export type Mission = {
	id: string,
	stat: string,
	goal: number,
	text: string,
	coins: number,
	dust: number,
	boost: string?,
}

local pool: { Mission } = {
	{ id = "catch8", stat = "catch", goal = 8, text = "Befriend 8 creatures", coins = 180, dust = 2 },
	{ id = "catchrare", stat = "catchRare", goal = 2, text = "Befriend 2 Rare or better creatures", coins = 260, dust = 4 },
	{ id = "escape3", stat = "escape", goal = 3, text = "Escape 3 rifts", coins = 220, dust = 3 },
	{ id = "coins600", stat = "coins", goal = 600, text = "Carry home 600 coins", coins = 200, dust = 3 },
	{ id = "events6", stat = "event", goal = 6, text = "Get through 6 rift events", coins = 220, dust = 3, boost = "popper" },
	{ id = "chests4", stat = "chest", goal = 4, text = "Open 4 chests", coins = 200, dust = 3 },
	{ id = "drum1", stat = "challenge", goal = 1, text = "Beat the Drum Temple", coins = 260, dust = 5, boost = "clover" },
	{ id = "secret1", stat = "secret", goal = 1, text = "Find a secret hideout", coins = 260, dust = 5 },
	{ id = "hot1", stat = "hotEscape", goal = 1, text = "Escape with heat at x1.6 or more", coins = 240, dust = 4, boost = "juice" },
	{ id = "boop40", stat = "boop", goal = 40, text = "Boop 40 times. Anything counts", coins = 160, dust = 2 },
	{ id = "race2", stat = "race", goal = 2, text = "Finish 2 races in the Wilds", coins = 240, dust = 4 },
	{ id = "finds5", stat = "find", goal = 5, text = "Find 5 wild friends or chests", coins = 220, dust = 3, boost = "juice" },
}

local social: { Mission } = {
	{ id = "party1", stat = "partyEscape", goal = 1, text = "Escape a rift with someone", coins = 200, dust = 4, boost = "popper" },
	{ id = "pop2", stat = "rescue", goal = 2, text = "Pop 2 teammates out of bubbles", coins = 200, dust = 4, boost = "juice" },
	{ id = "visit1", stat = "visit", goal = 1, text = "Visit someone's island", coins = 120, dust = 2, boost = "clover" },
}

local byId: { [string]: Mission } = {}
for _, mission in pool do
	byId[mission.id] = mission
end
for _, mission in social do
	byId[mission.id] = mission
end

return { pool = pool, social = social, byId = byId }
