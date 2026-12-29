--!nonstrict
-- Every recipe of the fusion machine. The result is fixed and always shown before anybody
-- confirms: there is no chance involved, and nothing here can be bought with Robux.
local F = {}

F.LIST = {
	{ RecipeId = "catloaf", InputCreatureA = "Cat", InputCreatureB = "Toaster", OutputCreature = "Catloaf", RequiredLevel = 1, RequiredMaterials = { Goo = 3 }, CoinCost = 60, ResultDescription = "A cat, baked golden brown." },
	{ RecipeId = "dinoster", InputCreatureA = "Dino", InputCreatureB = "Toaster", OutputCreature = "Dinoster", RequiredLevel = 1, RequiredMaterials = { Goo = 3 }, CoinCost = 60, ResultDescription = "A dino with two slots on its back." },
	{ RecipeId = "robojelly", InputCreatureA = "Jelly", InputCreatureB = "Robot", OutputCreature = "RoboJelly", RequiredLevel = 2, RequiredMaterials = { Goo = 5, Spark = 3 }, CoinCost = 200, ResultDescription = "Clockwork under glass, with cable legs." },
	{ RecipeId = "pengutron", InputCreatureA = "Penguin", InputCreatureB = "Robot", OutputCreature = "Pengutron", RequiredLevel = 2, RequiredMaterials = { Goo = 3, Spark = 5 }, CoinCost = 200, ResultDescription = "A penguin that finally has a propeller." },
	{ RecipeId = "sharkvision", InputCreatureA = "Shark", InputCreatureB = "Television", OutputCreature = "SharkVision", RequiredLevel = 3, RequiredMaterials = { Goo = 6, Spark = 6 }, CoinCost = 350, ResultDescription = "Teeth on every channel." },
	{ RecipeId = "cosmicbanana", InputCreatureA = "Alien", InputCreatureB = "Banana", OutputCreature = "CosmicBanana", RequiredLevel = 4, RequiredMaterials = { Goo = 6, Stardust = 2 }, CoinCost = 600, ResultDescription = "A peeled galaxy with its own ring." },
	{ RecipeId = "astrocat", InputCreatureA = "Cat", InputCreatureB = "Spaceship", OutputCreature = "AstroCat", RequiredLevel = 4, RequiredMaterials = { Spark = 6, Stardust = 2 }, CoinCost = 600, ResultDescription = "A cat with a helmet and a jetpack." },
	{ RecipeId = "phantompizza", InputCreatureA = "Ghost", InputCreatureB = "Pizza", OutputCreature = "PhantomPizza", RequiredLevel = 5, RequiredMaterials = { Goo = 10, Stardust = 3 }, CoinCost = 900, ResultDescription = "A slice from the other side." },
	{ RecipeId = "staticspook", InputCreatureA = "Ghost", InputCreatureB = "Television", OutputCreature = "StaticSpook", RequiredLevel = 5, RequiredMaterials = { Spark = 10, Stardust = 3 }, CoinCost = 900, ResultDescription = "Something is climbing out of the screen." },
	{ RecipeId = "lavapenguin", InputCreatureA = "Penguin", InputCreatureB = "Volcano", OutputCreature = "LavaPenguin", RequiredLevel = 7, RequiredMaterials = { Goo = 12, Spark = 8, Stardust = 5 }, CoinCost = 2000, ResultDescription = "Black rock, hot belly, icy beak." },
	{ RecipeId = "thundertorto", InputCreatureA = "Turtle", InputCreatureB = "Lightning", OutputCreature = "ThunderTorto", RequiredLevel = 8, RequiredMaterials = { Spark = 15, Stardust = 6 }, CoinCost = 2500, ResultDescription = "A turtle that carries a storm." },
	{ RecipeId = "eruptosaur", InputCreatureA = "Dino", InputCreatureB = "Volcano", OutputCreature = "Eruptosaur", RequiredLevel = 8, RequiredMaterials = { Goo = 15, Stardust = 6 }, CoinCost = 2500, ResultDescription = "A long-neck with a volcano on its back." },
}

local byPair, byOutput = {}, {}
F.PARTNERS = {} -- [creature] = {recipe, ...}
local function key(a: string, b: string): string
	return if a < b then a .. "+" .. b else b .. "+" .. a
end
for _, r in F.LIST do
	local k = key(r.InputCreatureA, r.InputCreatureB)
	assert(not byPair[k], "two recipes for " .. k)
	byPair[k], byOutput[r.OutputCreature], F[r.RecipeId] = r, r, r
	for _, c in { r.InputCreatureA, r.InputCreatureB } do
		F.PARTNERS[c] = F.PARTNERS[c] or {}
		table.insert(F.PARTNERS[c], r)
	end
end

-- the recipe for two creatures, in either order
function F.find(a: string, b: string)
	return byPair[key(a, b)]
end
function F.of(output: string)
	return byOutput[output]
end
function F.partner(recipe, creature: string): string
	return if recipe.InputCreatureA == creature then recipe.InputCreatureB else recipe.InputCreatureA
end

return F
