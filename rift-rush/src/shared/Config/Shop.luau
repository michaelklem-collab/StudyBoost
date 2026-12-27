--!strict
-- Cosmetics only. Nothing here changes how a run plays, nothing is random, and nothing
-- sold for Robux can be traded.
--
-- `products` maps our names to Developer Product ids from the Creator Dashboard.
-- While an id is 0 the item is hidden from the live shop and cannot be bought. In Studio
-- it shows as a free test, so you can see everything before setting prices.

export type Cosmetic = { id: string, name: string, kind: string, coins: number, product: string?, colors: { Color3 } }
export type Gift = { kind: string, id: string }
export type Pack = { product: string, name: string, text: string, gives: { Gift }, colors: { Color3 } }

local products: { [string]: number } = {
	pack_founder = 0,
	pack_starlight = 0,
	show_fireworks = 0,
	hat_crown = 0,
	hat_wizard = 0,
	aura_starlight = 0,
	aura_hearts = 0,
	trail_confetti = 0,
	portal_royal = 0,
	theme_candy = 0,
	theme_aurora = 0,
	pack_driver = 0,
	skin_comet = 0,
	skin_heritage = 0,
	paint_galaxy = 0,
	paint_goldleaf = 0,
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local cosmetics: { Cosmetic } = {
	-- Hats for your companion
	{ id = "party", name = "Party Hat", kind = "hat", coins = 300, colors = { rgb(255, 96, 150), rgb(255, 220, 90) } },
	{ id = "flowercrown", name = "Flower Crown", kind = "hat", coins = 600, colors = { rgb(255, 176, 208), rgb(120, 214, 110) } },
	{ id = "tophat", name = "Top Hat", kind = "hat", coins = 900, colors = { rgb(60, 44, 92), rgb(255, 96, 124) } },
	{ id = "nightcap", name = "Nightcap", kind = "hat", coins = 700, colors = { rgb(110, 130, 240), rgb(255, 255, 255) } },
	{ id = "captain", name = "Captain's Cap", kind = "hat", coins = 1400, colors = { rgb(255, 255, 255), rgb(60, 90, 190) } },
	{ id = "keeper", name = "Keeper's Hood", kind = "hat", coins = 0, colors = { rgb(120, 90, 210), rgb(64, 255, 214) } }, -- story, chapter 3
	{ id = "crown", name = "Royal Crown", kind = "hat", coins = 0, product = "hat_crown", colors = { rgb(255, 205, 80), rgb(255, 92, 120) } },
	{ id = "wizard", name = "Star Wizard Hat", kind = "hat", coins = 0, product = "hat_wizard", colors = { rgb(84, 70, 200), rgb(255, 224, 110) } },
	-- Auras around you
	{ id = "petals", name = "Petals", kind = "aura", coins = 1200, colors = { rgb(255, 190, 216), rgb(255, 130, 180) } },
	{ id = "bubbles", name = "Bubbles", kind = "aura", coins = 1200, colors = { rgb(190, 240, 255), rgb(110, 190, 255) } },
	{ id = "fireflies", name = "Fireflies", kind = "aura", coins = 0, colors = { rgb(255, 240, 150), rgb(180, 255, 140) } }, -- story, chapter 2
	{ id = "starlight", name = "Starlight", kind = "aura", coins = 0, product = "aura_starlight", colors = { rgb(255, 250, 210), rgb(150, 140, 255) } },
	{ id = "snowfall", name = "Snowfall", kind = "aura", coins = 0, colors = { rgb(255, 255, 255), rgb(170, 214, 255) } }, -- 26 species
	{ id = "hearts", name = "Heartglow", kind = "aura", coins = 0, product = "aura_hearts", colors = { rgb(255, 120, 160), rgb(255, 200, 214) } },
	-- Trails behind you
	{ id = "mint", name = "Mint Streak", kind = "trail", coins = 500, colors = { rgb(120, 255, 200), rgb(60, 190, 220) } },
	{ id = "ember", name = "Ember Streak", kind = "trail", coins = 500, colors = { rgb(255, 210, 90), rgb(255, 90, 70) } },
	{ id = "berry", name = "Berry Streak", kind = "trail", coins = 900, colors = { rgb(255, 120, 200), rgb(130, 90, 255) } },
	{ id = "stardust", name = "Stardust", kind = "trail", coins = 0, colors = { rgb(255, 250, 200), rgb(120, 110, 255) } }, -- 10 species
	{ id = "starsong", name = "Starsong", kind = "trail", coins = 0, colors = { rgb(64, 255, 214), rgb(255, 255, 255), rgb(178, 150, 255) } }, -- story, chapter 4
	{ id = "confetti", name = "Confetti", kind = "trail", coins = 0, product = "trail_confetti", colors = { rgb(255, 90, 120), rgb(255, 220, 80), rgb(80, 220, 255) } },
	-- Colours for your portal
	{ id = "sunburst", name = "Sunburst Rift", kind = "portal", coins = 800, colors = { rgb(255, 220, 90), rgb(255, 130, 60) } },
	{ id = "deepsea", name = "Deep Sea Rift", kind = "portal", coins = 800, colors = { rgb(70, 220, 255), rgb(40, 80, 220) } },
	{ id = "voidling", name = "Voidling Rift", kind = "portal", coins = 0, colors = { rgb(70, 40, 120), rgb(64, 255, 214) } }, -- 15 species
	{ id = "everhum", name = "Everhum Rift", kind = "portal", coins = 0, colors = { rgb(255, 236, 170), rgb(120, 255, 200), rgb(200, 170, 255) } }, -- the whole story
	{ id = "threeworlds", name = "Three Worlds", kind = "portal", coins = 0, colors = { rgb(86, 208, 120), rgb(128, 206, 255), rgb(255, 92, 214) } }, -- every species
	{ id = "royal", name = "Royal Rift", kind = "portal", coins = 0, product = "portal_royal", colors = { rgb(255, 205, 80), rgb(160, 60, 255) } },
	-- Paint for whatever you drive: body first, then trim
	{ id = "sunset", name = "Sunset", kind = "paint", coins = 0, colors = { rgb(196, 74, 40), rgb(232, 206, 158) } }, -- everybody starts with it
	{ id = "racing", name = "Racing Green", kind = "paint", coins = 400, colors = { rgb(24, 74, 50), rgb(226, 214, 186) } },
	{ id = "lagoon", name = "Lagoon", kind = "paint", coins = 400, colors = { rgb(26, 112, 134), rgb(236, 232, 220) } },
	{ id = "midnight", name = "Midnight", kind = "paint", coins = 700, colors = { rgb(24, 30, 54), rgb(176, 184, 200) } },
	{ id = "poppy", name = "Poppy", kind = "paint", coins = 700, colors = { rgb(176, 24, 30), rgb(30, 30, 34) } },
	{ id = "cream", name = "Clotted Cream", kind = "paint", coins = 900, colors = { rgb(232, 220, 190), rgb(120, 66, 46) } },
	{ id = "hum", name = "The Hum", kind = "paint", coins = 0, colors = { rgb(38, 40, 58), rgb(64, 240, 206) } }, -- all the echoes
	{ id = "galaxy", name = "Galaxy", kind = "paint", coins = 0, product = "paint_galaxy", colors = { rgb(66, 38, 120), rgb(232, 120, 200) } },
	{ id = "goldleaf", name = "Gold Leaf", kind = "paint", coins = 0, product = "paint_goldleaf", colors = { rgb(206, 158, 60), rgb(250, 240, 214) } },
	-- New bodywork for any land car. It drives exactly as before.
	{ id = "comet", name = "Comet", kind = "skin", coins = 0, product = "skin_comet", colors = { rgb(120, 180, 220), rgb(236, 240, 244) } },
	{ id = "heritage", name = "Grand Tourer", kind = "skin", coins = 0, product = "skin_heritage", colors = { rgb(54, 78, 62), rgb(214, 176, 96) } },
}

-- Bundles. The card lists exactly what is inside.
local packs: { Pack } = {
	{
		product = "pack_founder",
		name = "Founder's Pack",
		text = "Title Rift Founder, Royal Crown hat, Royal Rift portal",
		gives = { { kind = "title", id = "Rift Founder" }, { kind = "hat", id = "crown" }, { kind = "portal", id = "royal" } },
		colors = { rgb(255, 205, 80), rgb(255, 92, 206) },
	},
	{
		product = "pack_starlight",
		name = "Starlight Pack",
		text = "Star Wizard Hat, Starlight aura, VIP Aurora island theme",
		gives = { { kind = "hat", id = "wizard" }, { kind = "aura", id = "starlight" }, { kind = "theme", id = "aurora" } },
		colors = { rgb(84, 70, 200), rgb(64, 255, 214) },
	},
	{
		product = "pack_driver",
		name = "Driver's Pack",
		text = "Comet bodywork, Galaxy paint, title Wild Driver",
		gives = { { kind = "skin", id = "comet" }, { kind = "paint", id = "galaxy" }, { kind = "title", id = "Wild Driver" } },
		colors = { rgb(120, 180, 220), rgb(232, 120, 200) },
	},
}

-- What each product is called on the Creator Dashboard, and a fair starting price. The
-- game finds products by these exact names, so ids never have to be copied by hand.
local listing: { { product: string, name: string, text: string, robux: number } } = {
	{ product = "pack_founder", name = "Founder's Pack", text = "Title Rift Founder, Royal Crown hat and Royal Rift portal. Looks only.", robux = 399 },
	{ product = "pack_starlight", name = "Starlight Pack", text = "Star Wizard Hat, Starlight aura and VIP Aurora island theme. Looks only.", robux = 299 },
	{ product = "pack_driver", name = "Driver's Pack", text = "Comet bodywork, Galaxy paint and the title Wild Driver. Looks only.", robux = 299 },
	{ product = "show_fireworks", name = "Sky Fireworks", text = "A minute of fireworks for everybody on the server.", robux = 49 },
	{ product = "hat_crown", name = "Royal Crown", text = "A hat for your companion. Looks only.", robux = 149 },
	{ product = "hat_wizard", name = "Star Wizard Hat", text = "A hat for your companion. Looks only.", robux = 99 },
	{ product = "aura_starlight", name = "Starlight Aura", text = "Stars that drift around you. Looks only.", robux = 129 },
	{ product = "aura_hearts", name = "Heartglow Aura", text = "Hearts that drift around you. Looks only.", robux = 99 },
	{ product = "trail_confetti", name = "Confetti Trail", text = "A ribbon of colour behind you. Looks only.", robux = 79 },
	{ product = "portal_royal", name = "Royal Rift", text = "Gold and violet for your portal. Looks only.", robux = 129 },
	{ product = "theme_candy", name = "Candy Island Theme", text = "New skies and colours for your island. Looks only.", robux = 149 },
	{ product = "theme_aurora", name = "Aurora Island Theme", text = "New skies and colours for your island. Looks only.", robux = 149 },
	{ product = "skin_comet", name = "Comet Bodywork", text = "A finned chrome look for any land car. It drives the same.", robux = 199 },
	{ product = "skin_heritage", name = "Grand Tourer Bodywork", text = "A grand old look for any land car. It drives the same.", robux = 199 },
	{ product = "paint_galaxy", name = "Galaxy Paint", text = "Paint for your vehicles. Looks only.", robux = 79 },
	{ product = "paint_goldleaf", name = "Gold Leaf Paint", text = "Paint for your vehicles. Looks only.", robux = 99 },
}

-- Used once, enjoyed by everybody on the server.
local shows: { [string]: { name: string, text: string, seconds: number } } = {
	show_fireworks = { name = "Sky Fireworks", text = "A minute of fireworks for the whole server, with your name on it", seconds = 60 },
}

-- Rewards for filling the collection.
local milestones: { { species: number, kind: string, id: string, text: string } } = {
	{ species = 3, kind = "title", id = "Creature Greeter", text = "Title: Creature Greeter" },
	{ species = 6, kind = "theme", id = "peach", text = "Island theme: Peach Sunset" },
	{ species = 10, kind = "trail", id = "stardust", text = "Trail: Stardust" },
	{ species = 15, kind = "portal", id = "voidling", text = "Portal: Voidling Rift" },
	{ species = 20, kind = "title", id = "Friend of Everyone", text = "Title: Friend of Everyone" },
	{ species = 26, kind = "aura", id = "snowfall", text = "Aura: Snowfall" },
	{ species = 32, kind = "portal", id = "threeworlds", text = "Portal: Three Worlds" },
}

local kinds: { [string]: string } =
	{ hat = "Companion hat", aura = "Aura", trail = "Trail", portal = "Portal", title = "Title", theme = "Island theme", paint = "Paint", skin = "Bodywork", vehicle = "Vehicle" }

local byId: { [string]: Cosmetic } = {}
for _, cosmetic in cosmetics do
	byId[cosmetic.id] = cosmetic
end

return { products = products, cosmetics = cosmetics, byId = byId, packs = packs, shows = shows, milestones = milestones, kinds = kinds, listing = listing }
