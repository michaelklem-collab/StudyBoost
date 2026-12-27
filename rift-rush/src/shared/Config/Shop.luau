--!strict
-- Cosmetics only. Nothing here changes how a run plays, and nothing is random.
--
-- `products` maps our names to Developer Product ids from the Creator Dashboard.
-- While an id is 0 the item is hidden from the shop and cannot be bought.

export type Cosmetic = { id: string, name: string, kind: string, coins: number, product: string?, colors: { Color3 } }

local products: { [string]: number } = {
	theme_candy = 0,
	theme_aurora = 0,
	trail_confetti = 0,
	portal_royal = 0,
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local cosmetics: { Cosmetic } = {
	{ id = "mint", name = "Mint Streak", kind = "trail", coins = 500, colors = { rgb(120, 255, 200), rgb(60, 190, 220) } },
	{ id = "ember", name = "Ember Streak", kind = "trail", coins = 500, colors = { rgb(255, 210, 90), rgb(255, 90, 70) } },
	{ id = "berry", name = "Berry Streak", kind = "trail", coins = 900, colors = { rgb(255, 120, 200), rgb(130, 90, 255) } },
	{ id = "stardust", name = "Stardust", kind = "trail", coins = 0, colors = { rgb(255, 250, 200), rgb(120, 110, 255) } }, -- 10 species
	{ id = "confetti", name = "Confetti", kind = "trail", coins = 0, product = "trail_confetti", colors = { rgb(255, 90, 120), rgb(255, 220, 80), rgb(80, 220, 255) } },
	{ id = "sunburst", name = "Sunburst Rift", kind = "portal", coins = 800, colors = { rgb(255, 220, 90), rgb(255, 130, 60) } },
	{ id = "deepsea", name = "Deep Sea Rift", kind = "portal", coins = 800, colors = { rgb(70, 220, 255), rgb(40, 80, 220) } },
	{ id = "voidling", name = "Voidling Rift", kind = "portal", coins = 0, colors = { rgb(70, 40, 120), rgb(64, 255, 214) } }, -- 15 species
	{ id = "royal", name = "Royal Rift", kind = "portal", coins = 0, product = "portal_royal", colors = { rgb(255, 205, 80), rgb(160, 60, 255) } },
}

-- Rewards for filling the collection. `theme`, `trail` and `portal` are cosmetic ids.
local milestones: { { species: number, kind: string, id: string, text: string } } = {
	{ species = 3, kind = "title", id = "Creature Greeter", text = "Title: Creature Greeter" },
	{ species = 6, kind = "theme", id = "peach", text = "Island theme: Peach Sunset" },
	{ species = 10, kind = "trail", id = "stardust", text = "Trail: Stardust" },
	{ species = 15, kind = "portal", id = "voidling", text = "Portal: Voidling Rift" },
	{ species = 20, kind = "title", id = "Friend of Everyone", text = "Title: Friend of Everyone" },
}

local byId: { [string]: Cosmetic } = {}
for _, cosmetic in cosmetics do
	byId[cosmetic.id] = cosmetic
end

return { products = products, cosmetics = cosmetics, byId = byId, milestones = milestones }
