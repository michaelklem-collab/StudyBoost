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
	{ id = "royal", name = "Royal Rift", kind = "portal", coins = 0, product = "portal_royal", colors = { rgb(255, 205, 80), rgb(160, 60, 255) } },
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
}

local kinds: { [string]: string } = { hat = "Companion hat", aura = "Aura", trail = "Trail", portal = "Portal", title = "Title", theme = "Island theme" }

local byId: { [string]: Cosmetic } = {}
for _, cosmetic in cosmetics do
	byId[cosmetic.id] = cosmetic
end

return { products = products, cosmetics = cosmetics, byId = byId, packs = packs, shows = shows, milestones = milestones, kinds = kinds }
