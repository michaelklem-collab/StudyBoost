--!strict
-- Worlds and their depths. A world with `open = false` shows as a teaser and
-- cannot be entered; the server checks this too.

export type Depth = { name: string, rank: number, luck: number, coins: number, critters: number, eventGap: number }
export type World = {
	id: string,
	name: string,
	tagline: string,
	open: boolean,
	color: Color3,
	creatures: { string },
	-- The wildlife you can only meet in thick fog.
	fogCreatures: { string },
	teaser: string,
	depths: { Depth },
}

local list: { World } = {
	{
		id = "jungle",
		name = "Bounce Jungle",
		tagline = "Everything here is springy. Including the floor.",
		open = true,
		color = Color3.fromRGB(86, 208, 120),
		teaser = "whoopsie",
		creatures = {
			"blobble",
			"rockroach",
			"fernip",
			"puddlop",
			"nutterfly",
			"snorkle",
			"zoomling",
			"cloudcat",
			"toucanoe",
			"twigglet",
			"bongopher",
			"moonmoth",
			"glitchpup",
			"pangolump",
			"mangobo",
			"orchidrake",
			"jellyphant",
			"kingslime",
			"slothunder",
			"whoopsie",
		},
		fogCreatures = { "moonmoth", "glitchpup", "orchidrake", "jellyphant" },
		-- `luck` multiplies the weight of everything Rare and above.
		depths = {
			{ name = "Shallows", rank = 1, luck = 1, coins = 1, critters = 16, eventGap = 1 },
			{ name = "Tangle", rank = 3, luck = 1.6, coins = 1.4, critters = 18, eventGap = 0.8 },
			{ name = "Heartwood", rank = 6, luck = 2.4, coins = 1.9, critters = 20, eventGap = 0.6 },
		},
	},
	{
		id = "frostfall",
		name = "Frostfall",
		tagline = "Slippery when frozen. Always frozen.",
		open = false,
		color = Color3.fromRGB(128, 206, 255),
		teaser = "cloudcat",
		creatures = {},
		fogCreatures = {},
		depths = {},
	},
	{
		id = "glitchcity",
		name = "Glitch City",
		tagline = "Have you tried turning it off?",
		open = false,
		color = Color3.fromRGB(255, 92, 214),
		teaser = "glitchpup",
		creatures = {},
		fogCreatures = {},
		depths = {},
	},
}

local byId: { [string]: World } = {}
for _, world in list do
	byId[world.id] = world
end

return { list = list, byId = byId }
