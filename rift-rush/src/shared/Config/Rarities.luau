--!strict
-- `weight` is the spawn weight before any luck. `hearts` is how many boops it
-- takes to befriend one.

export type Rarity = {
	id: string,
	order: number,
	weight: number,
	hearts: number,
	xp: number,
	income: number,
	color: Color3,
}

local list: { Rarity } = {
	{ id = "Common", order = 1, weight = 520, hearts = 1, xp = 8, income = 6, color = Color3.fromRGB(148, 214, 120) },
	{ id = "Uncommon", order = 2, weight = 270, hearts = 2, xp = 14, income = 10, color = Color3.fromRGB(84, 196, 222) },
	{ id = "Rare", order = 3, weight = 135, hearts = 3, xp = 26, income = 16, color = Color3.fromRGB(94, 128, 255) },
	{ id = "Epic", order = 4, weight = 52, hearts = 4, xp = 50, income = 26, color = Color3.fromRGB(186, 98, 255) },
	{ id = "Legendary", order = 5, weight = 16, hearts = 6, xp = 100, income = 42, color = Color3.fromRGB(255, 184, 46) },
	{ id = "Mythic", order = 6, weight = 6, hearts = 7, xp = 200, income = 64, color = Color3.fromRGB(255, 84, 122) },
	{ id = "Riftborn", order = 7, weight = 1, hearts = 8, xp = 400, income = 100, color = Color3.fromRGB(64, 255, 214) },
}

local byId: { [string]: Rarity } = {}
for _, rarity in list do
	byId[rarity.id] = rarity
end

return { list = list, byId = byId }
