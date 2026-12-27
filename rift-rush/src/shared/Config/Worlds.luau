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
		open = true,
		color = Color3.fromRGB(128, 206, 255),
		teaser = "foxicle",
		creatures = {
			"snowbun",
			"penglider",
			"puddlop",
			"chillipede",
			"snorkle",
			"foxicle",
			"cloudcat",
			"moonmoth",
			"yakicle",
			"jellyphant",
			"yetiny",
			"slothunder",
			"whoopsie",
		},
		fogCreatures = { "foxicle", "moonmoth", "yakicle", "jellyphant" },
		depths = {
			{ name = "Snowline", rank = 2, luck = 1.2, coins = 1.2, critters = 16, eventGap = 0.95 },
			{ name = "Blue Hollow", rank = 4, luck = 1.8, coins = 1.6, critters = 18, eventGap = 0.75 },
			{ name = "Aurora Deep", rank = 7, luck = 2.6, coins = 2.1, critters = 20, eventGap = 0.6 },
		},
	},
	{
		id = "glitchcity",
		name = "Glitch City",
		tagline = "Have you tried turning it off?",
		open = true,
		color = Color3.fromRGB(255, 92, 214),
		teaser = "cathode",
		creatures = {
			"bytefly",
			"toastbot",
			"zoomling",
			"trashcoon",
			"bongopher",
			"cathode",
			"glitchpup",
			"discodile",
			"orchidrake",
			"slothunder",
			"bossum",
			"whoopsie",
		},
		fogCreatures = { "cathode", "glitchpup", "discodile", "orchidrake" },
		depths = {
			{ name = "Login Lane", rank = 3, luck = 1.4, coins = 1.4, critters = 16, eventGap = 0.85 },
			{ name = "Downtown", rank = 5, luck = 2.1, coins = 1.8, critters = 18, eventGap = 0.7 },
			{ name = "The Mainframe", rank = 8, luck = 3, coins = 2.4, critters = 20, eventGap = 0.55 },
		},
	},
}

local byId: { [string]: World } = {}
for _, world in list do
	byId[world.id] = world
end

return { list = list, byId = byId }
