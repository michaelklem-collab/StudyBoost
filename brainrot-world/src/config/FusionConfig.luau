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
	{ RecipeId = "turtlecake", InputCreatureA = "Turtle", InputCreatureB = "Cupcake", OutputCreature = "Turtlecake", RequiredLevel = 3, RequiredMaterials = { Goo = 8, Spark = 3 }, CoinCost = 300, ResultDescription = "A turtle that carries its own party." },
	{ RecipeId = "cupfroggo", InputCreatureA = "Frog", InputCreatureB = "Cupcake", OutputCreature = "Cupfroggo", RequiredLevel = 4, RequiredMaterials = { Goo = 8 }, CoinCost = 300, ResultDescription = "A frog with icing and a cherry on top." },
	{ RecipeId = "capydonut", InputCreatureA = "Capybara", InputCreatureB = "Donut", OutputCreature = "Capydonut", RequiredLevel = 4, RequiredMaterials = { Goo = 9 }, CoinCost = 350, ResultDescription = "A capybara with a donut to swim in." },
	{ RecipeId = "duckosaurus", InputCreatureA = "Duck", InputCreatureB = "Dino", OutputCreature = "Duckosaurus", RequiredLevel = 4, RequiredMaterials = { Goo = 9 }, CoinCost = 350, ResultDescription = "A duck with a very old temper." },
	{ RecipeId = "sharkbet", InputCreatureA = "Shark", InputCreatureB = "IceCream", OutputCreature = "Sharkbet", RequiredLevel = 5, RequiredMaterials = { Goo = 6, Spark = 8 }, CoinCost = 700, ResultDescription = "A frozen shark on a stick." },
	{ RecipeId = "pengelato", InputCreatureA = "Penguin", InputCreatureB = "IceCream", OutputCreature = "Pengelato", RequiredLevel = 5, RequiredMaterials = { Goo = 8, Spark = 6 }, CoinCost = 700, ResultDescription = "One scoop of penguin, please." },
	{ RecipeId = "djquack", InputCreatureA = "Duck", InputCreatureB = "Boombox", OutputCreature = "DJQuack", RequiredLevel = 6, RequiredMaterials = { Spark = 10, Stardust = 2 }, CoinCost = 900, ResultDescription = "A duck with two turntables." },
	{ RecipeId = "axobot", InputCreatureA = "Axolotl", InputCreatureB = "Robot", OutputCreature = "Axobot", RequiredLevel = 6, RequiredMaterials = { Spark = 12, Stardust = 2 }, CoinCost = 900, ResultDescription = "An axolotl with neon gills." },
	{ RecipeId = "ufrog", InputCreatureA = "Frog", InputCreatureB = "Spaceship", OutputCreature = "UFrog", RequiredLevel = 6, RequiredMaterials = { Goo = 8, Stardust = 3 }, CoinCost = 1100, ResultDescription = "A frog that is its own spaceship." },
	{ RecipeId = "meowicorn", InputCreatureA = "Cat", InputCreatureB = "Unicorn", OutputCreature = "Meowicorn", RequiredLevel = 7, RequiredMaterials = { Goo = 8, Stardust = 3 }, CoinCost = 1200, ResultDescription = "A cat with a horn and a rainbow tail." },
	{ RecipeId = "bassbear", InputCreatureA = "Bear", InputCreatureB = "Boombox", OutputCreature = "Bassbear", RequiredLevel = 7, RequiredMaterials = { Spark = 12, Stardust = 3 }, CoinCost = 1200, ResultDescription = "A bear with a speaker for a tummy." },
	{ RecipeId = "pizzacorn", InputCreatureA = "Pizza", InputCreatureB = "Unicorn", OutputCreature = "Pizzacorn", RequiredLevel = 8, RequiredMaterials = { Goo = 14, Stardust = 4 }, CoinCost = 2000, ResultDescription = "A magical slice with a rainbow crust." },
	{ RecipeId = "boobox", InputCreatureA = "Ghost", InputCreatureB = "Boombox", OutputCreature = "BooBox", RequiredLevel = 8, RequiredMaterials = { Spark = 14, Stardust = 4 }, CoinCost = 2200, ResultDescription = "A ghost that lives in the speakers." },
	{ RecipeId = "starjelly", InputCreatureA = "Jelly", InputCreatureB = "Star", OutputCreature = "Starjelly", RequiredLevel = 9, RequiredMaterials = { Goo = 14, Stardust = 5 }, CoinCost = 2800, ResultDescription = "A jelly with a real star inside." },
	{ RecipeId = "dragonana", InputCreatureA = "Dragon", InputCreatureB = "Banana", OutputCreature = "Dragonana", RequiredLevel = 9, RequiredMaterials = { Goo = 16, Stardust = 6 }, CoinCost = 3200, ResultDescription = "A dragon that peels its own wings." },
	{ RecipeId = "magmadrake", InputCreatureA = "Dragon", InputCreatureB = "Volcano", OutputCreature = "Magmadrake", RequiredLevel = 11, RequiredMaterials = { Goo = 20, Stardust = 9 }, CoinCost = 7000, ResultDescription = "Black scales, glowing cracks, very hot." },
	{ RecipeId = "mechadrake", InputCreatureA = "Dragon", InputCreatureB = "Robot", OutputCreature = "MechaDrake", RequiredLevel = 11, RequiredMaterials = { Spark = 22, Stardust = 9 }, CoinCost = 7000, ResultDescription = "A dragon of steel with blades of light." },
	{ RecipeId = "galaxicorn", InputCreatureA = "Unicorn", InputCreatureB = "Star", OutputCreature = "Galaxicorn", RequiredLevel = 12, RequiredMaterials = { Spark = 15, Goo = 15, Stardust = 12 }, CoinCost = 9000, ResultDescription = "A unicorn made of the night sky." },
	{ RecipeId = "camperella", InputCreatureA = "Lumaca", InputCreatureB = "Turtle", OutputCreature = "Camperella", RequiredLevel = 5, RequiredMaterials = { Goo = 8, Spark = 8 }, CoinCost = 900, ResultDescription = "A turtle with a kitchen and flower boxes." },
	{ RecipeId = "magufo", InputCreatureA = "Gufetto", InputCreatureB = "Ghost", OutputCreature = "Magufo", RequiredLevel = 8, RequiredMaterials = { Goo = 12, Stardust = 4 }, CoinCost = 2200, ResultDescription = "An owl ghost with a hat full of stars." },
	{ RecipeId = "gelatotto", InputCreatureA = "Fenicotto", InputCreatureB = "IceCream", OutputCreature = "Gelatotto", RequiredLevel = 9, RequiredMaterials = { Goo = 14, Stardust = 5 }, CoinCost = 2800, ResultDescription = "A flamingo in a glass, with cream on top." },
	{ RecipeId = "cometella", InputCreatureA = "Volpina", InputCreatureB = "Star", OutputCreature = "Cometella", RequiredLevel = 11, RequiredMaterials = { Spark = 18, Stardust = 9 }, CoinCost = 6500, ResultDescription = "A fox with five tails full of stars." },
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
