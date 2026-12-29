--!strict
-- Which nation built what, how good it is, and what it costs.
--
-- One simple vehicle of every class and one soldier kit are free (Shop.STARTER), so that
-- everybody can play. All the rest is unlocked with credits earned by playing, or bought with
-- Robux. Nothing is Robux-only, and there are no random boxes.
--
-- TO SELL FOR ROBUX nothing has to be typed in here. Create developer products with the
-- names in Shop.ITEMS on create.roblox.com (README, "Robux shop") and the game finds them
-- by itself when a server starts. An id written below (not 0) wins over the search.
local Shop = {}

Shop.TIERS = {
	{ name = "I", price = 800, product = 0, robux = 25 },
	{ name = "II", price = 2000, product = 0, robux = 49 },
	{ name = "III", price = 6000, product = 0, robux = 99 },
	{ name = "IV", price = 14000, product = 0, robux = 179 },
	{ name = "V", price = 30000, product = 0, robux = 299 },
} :: { { name: string, price: number, product: number, robux: number } }

-- what a new player starts with: one of each class
Shop.STARTER = { ["MiG-15"] = true, ["UH-1"] = true, ["T-55A"] = true, ["BMP-1"] = true, ["BTR-60"] = true, ["UAZ-469"] = true, PBR = true, Rifleman = true, Custom = true } :: { [string]: boolean }

-- credit packs (developer products)
Shop.PACKS = {
	{ name = "Crate of credits", credits = 5000, product = 0, robux = 75 },
	{ name = "Truck of credits", credits = 15000, product = 0, robux = 199 },
	{ name = "Train of credits", credits = 40000, product = 0, robux = 449 },
} :: { { name: string, credits: number, product: number, robux: number } }

-- bought once, kept for ever: developer products like the rest, or real game passes (pass id)
Shop.PASSES = {
	{ id = "vip", name = "VIP", text = "Double credits from every battle, for ever", product = 0, pass = 0, robux = 249 },
	{ id = "arsenal", name = "Full arsenal", text = "Unlocks every vehicle, now and in every later update", product = 0, pass = 0, robux = 1299 },
	{ id = "style", name = "Style pack", text = "Every skin, paint, uniform, hat and emote, now and later. Looks only", product = 0, pass = 0, robux = 349 },
} :: { { id: string, name: string, text: string, product: number, pass: number, robux: number } }

-- Everything that is for sale. key: how the game calls it; name: what the product has to be
-- called on Roblox (capitals, spaces and commas do not matter); robux: the suggested price.
Shop.ITEMS = {} :: { { key: string, name: string, robux: number, product: number, pass: number } }
for i = 1, #Shop.TIERS do
	local t = Shop.TIERS[i]
	table.insert(Shop.ITEMS, { key = "tier" .. i, name = "Tier " .. t.name .. " vehicle", robux = t.robux, product = t.product, pass = 0 })
end
for i, p in Shop.PACKS do
	table.insert(Shop.ITEMS, { key = "pack" .. i, name = p.name, robux = p.robux, product = p.product, pass = 0 })
end
for _, p in Shop.PASSES do
	table.insert(Shop.ITEMS, { key = p.id, name = p.name, robux = p.robux, product = p.product, pass = p.pass })
end

-- earning
Shop.START = 1000 -- enough for a first tier I vehicle straight away
Shop.CREDITS_PER_POINT = 1 -- score from kills, sectors and flags turns into credits
Shop.WIN, Shop.LOSS = 600, 300 -- when a battle ends
Shop.MINUTE = 25 -- for every minute spent fighting

Shop.NATIONS = { "USA", "GER", "PRC", "SOV", "RUS" }
Shop.NATION_NAME = { USA = "UNITED STATES", GER = "GERMANY", PRC = "CHINA", SOV = "SOVIET UNION", RUS = "RUSSIA" } :: { [string]: string }

-- {id, nation, tier}, in the order the hangar lists them
Shop.LIST = {
	-- jets
	{ "MiG-15", "SOV", 1 }, { "F-5E", "USA", 1 }, { "J-7E", "PRC", 1 },
	{ "MiG-21bis", "SOV", 2 }, { "F-4E", "USA", 2 }, { "MiG-23", "SOV", 2 }, { "Su-25", "SOV", 2 },
	{ "A-10C", "USA", 3 }, { "Tornado", "GER", 3 }, { "MiG-29", "SOV", 3 }, { "F-16C", "USA", 3 }, { "Su-27", "SOV", 3 }, { "Su-33", "RUS", 3 },
	{ "F-15C", "USA", 4 }, { "J-10C", "PRC", 4 }, { "MiG-31", "SOV", 4 }, { "MiG-35", "RUS", 4 }, { "Su-30SM", "RUS", 4 }, { "Su-34", "RUS", 4 },
	{ "F-22A", "USA", 5 }, { "Eurofighter", "GER", 5 }, { "J-20", "PRC", 5 }, { "Su-35S", "RUS", 5 }, { "Su-57", "RUS", 5 },
	-- helicopters
	{ "UH-1", "USA", 1 }, { "Bo-105", "GER", 1 }, { "Mi-8", "SOV", 1 },
	{ "UH-60", "USA", 2 }, { "Z-20", "PRC", 2 }, { "Mi-24", "SOV", 2 }, { "Mi-17", "RUS", 2 },
	{ "Z-10", "PRC", 3 }, { "Mi-28", "RUS", 4 }, { "Ka-52", "RUS", 4 },
	{ "AH-64", "USA", 5 }, { "Tiger", "GER", 5 },
	-- tanks
	{ "T-34-85", "SOV", 1 }, { "T-55A", "SOV", 1 }, { "Type59", "PRC", 1 },
	{ "T-62", "SOV", 2 }, { "M60A3", "USA", 2 }, { "Leopard1", "GER", 2 },
	{ "T-72B3", "RUS", 3 }, { "T-80BVM", "RUS", 4 }, { "T-90M", "RUS", 4 }, { "ZTZ-99A", "PRC", 4 },
	{ "M1A2", "USA", 5 }, { "Leopard2", "GER", 5 }, { "T-14", "RUS", 5 },
	-- infantry fighting vehicles
	{ "BMP-1", "SOV", 1 }, { "BMP-2", "SOV", 2 }, { "Marder", "GER", 2 },
	{ "M2A2", "USA", 3 }, { "BMD-4", "RUS", 3 }, { "ZBD-04A", "PRC", 4 }, { "BMP-3", "RUS", 4 }, { "Puma", "GER", 5 },
	-- wheeled carriers
	{ "BTR-60", "SOV", 1 }, { "BTR-80", "SOV", 2 }, { "Stryker", "USA", 2 }, { "Boxer", "GER", 3 }, { "BTR-82A", "RUS", 3 }, { "ZBL-08", "PRC", 4 },
	-- light vehicles
	{ "UAZ-469", "SOV", 1 }, { "HMMWV", "USA", 1 }, { "Wolf", "GER", 1 }, { "GAZ-66", "SOV", 1 }, { "Ural-4320", "SOV", 1 },
	{ "Mengshi", "PRC", 2 }, { "KamAZ-6350", "RUS", 2 },
	-- boats
	{ "PBR", "USA", 1 }, { "Grif", "SOV", 1 }, { "Buster", "GER", 2 }, { "Type062", "PRC", 2 },
	{ "Shmel", "SOV", 3 }, { "MkVI", "USA", 3 }, { "S-100", "GER", 4 }, { "Raptor", "RUS", 4 }, { "Type22", "PRC", 5 },
} :: { { any } }

-- light classes cost less than jets and tanks of the same tier
local SHARE: { [string]: number } = { jet = 1, tank = 1, heli = 0.9, ifv = 0.6, apc = 0.5, car = 0.25, infantry = 0.2, boat = 0.7 }

function Shop.price(d): number
	return math.floor(Shop.TIERS[d.tier].price * (SHARE[d.class] or 1) / 50 + 0.5) * 50
end

return Shop
