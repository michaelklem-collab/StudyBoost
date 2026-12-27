--!strict

export type Tier = { radius: number, display: number, deco: number, coins: number, dust: number, level: number, name: string }
export type Deco = { id: string, name: string, coins: number, radius: number }
export type Theme = {
	id: string,
	name: string,
	coins: number,
	product: string?,
	clock: number,
	ambient: Color3,
	sky: Color3,
	haze: number,
	song: string,
}

-- Fixed furniture in island space (facing the middle of the ring is -Z).
local spots = {
	portal = Vector3.new(0, 0, -24),
	spawn = Vector3.new(0, 0, 12),
	jar = Vector3.new(18, 0, -10),
	gift = Vector3.new(-18, 0, -10),
	-- Your cottage, and the pad that flies you to Skyhaven.
	house = Vector3.new(-20, 0, 13),
	sky = Vector3.new(22, 0, 14),
}

local tiers: { Tier } = {
	{ name = "Pebble", radius = 36, display = 4, deco = 15, coins = 0, dust = 0, level = 1 },
	{ name = "Hideaway", radius = 48, display = 8, deco = 35, coins = 1500, dust = 10, level = 3 },
	{ name = "Kingdom", radius = 62, display = 14, deco = 70, coins = 8000, dust = 60, level = 8 },
}

-- Each id is built by the function of the same name in server/Scenery.
local decos: { Deco } = {
	{ id = "flowers", name = "Flower Patch", coins = 40, radius = 2 },
	{ id = "fern", name = "Fern", coins = 40, radius = 2 },
	{ id = "rock", name = "Good Rock", coins = 60, radius = 3 },
	{ id = "lantern", name = "Glow Lantern", coins = 90, radius = 1.5 },
	{ id = "tree", name = "Puff Tree", coins = 120, radius = 4 },
	{ id = "palm", name = "Lazy Palm", coins = 140, radius = 3 },
	{ id = "bench", name = "Sitting Log", coins = 120, radius = 3 },
	{ id = "mushroom", name = "Boing Shroom", coins = 200, radius = 4 },
	{ id = "step", name = "Course Step", coins = 80, radius = 3 },
	{ id = "beam", name = "Wobble Beam", coins = 140, radius = 5 },
	{ id = "arch", name = "Finish Arch", coins = 260, radius = 5 },
	{ id = "pond", name = "Tiny Pond", coins = 300, radius = 5 },
	{ id = "nest", name = "Creature Nest", coins = 220, radius = 4 },
	{ id = "blossom", name = "Blossom Tree", coins = 220, radius = 4 },
	{ id = "crystals", name = "Song Crystals", coins = 260, radius = 2.5 },
	{ id = "ruin", name = "Everhum Pillar", coins = 340, radius = 3 },
	{ id = "windmill", name = "Wee Windmill", coins = 1200, radius = 4 },
	{ id = "trophy", name = "Rift Trophy", coins = 900, radius = 3 },
}

local themes: { Theme } = {
	{ id = "sunny", name = "Sunny", coins = 0, clock = 14, ambient = Color3.fromRGB(140, 132, 172), sky = Color3.fromRGB(150, 214, 255), haze = 0.9, song = "home" },
	{ id = "peach", name = "Peach Sunset", coins = 600, clock = 17.6, ambient = Color3.fromRGB(176, 120, 132), sky = Color3.fromRGB(255, 176, 140), haze = 1.6, song = "home" },
	{ id = "midnight", name = "Glow Midnight", coins = 1200, clock = 0, ambient = Color3.fromRGB(92, 88, 160), sky = Color3.fromRGB(66, 58, 140), haze = 1.2, song = "night" },
	{ id = "candy", name = "Candy Fog", coins = 0, product = "theme_candy", clock = 9, ambient = Color3.fromRGB(190, 140, 180), sky = Color3.fromRGB(255, 190, 230), haze = 2.2, song = "home" },
	{ id = "aurora", name = "VIP Aurora", coins = 0, product = "theme_aurora", clock = 3, ambient = Color3.fromRGB(80, 140, 150), sky = Color3.fromRGB(60, 200, 180), haze = 1.8, song = "night" },
}

local decoById: { [string]: Deco } = {}
for _, deco in decos do
	decoById[deco.id] = deco
end
local themeById: { [string]: Theme } = {}
for _, theme in themes do
	themeById[theme.id] = theme
end

return { spots = spots, tiers = tiers, decos = decos, decoById = decoById, themes = themes, themeById = themeById }
