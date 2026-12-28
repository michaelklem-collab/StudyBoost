--!strict
-- Things for frightening your friends with, and what they cost. Bought once, kept for good.
--
-- Nothing here helps anyone get through a chapter. The guns fire blanks: no harm to
-- anybody, and nothing that lives down there so much as turns its head. Keep it that way.

local Pranks = {}

export type Item = { id: string, kind: string, name: string, about: string, product: string? }

-- `product` is the name below. The first one is free, so everybody has something.
Pranks.items = {
	{ id = "scream_whisper", kind = "scream", name = "Breath", about = "Something breathes in, right behind them." },
	{ id = "scream_stare", kind = "scream", name = "The Tall Man", about = "Their torch dies. It goes quiet. Then the Watcher.", product = "stare" },
	{ id = "scream_vent", kind = "scream", name = "Out of the Vent", about = "It crawls round them, closer each time. Then it's there.", product = "vent" },
	{ id = "scream_mirror", kind = "scream", name = "Their Own Face", about = "A voice asks for them by name. It is wearing them.", product = "mirror" },
	{ id = "scream_call", kind = "scream", name = "Wrong Number", about = "A phone rings beside them. They shouldn't have waited.", product = "call" },
	{ id = "scream_all", kind = "scream", name = "Everybody", about = "Lights out. All forty-one of them, stood round your friend.", product = "all" },
	{ id = "gun_joke", kind = "gun", name = "Joke Pistol", about = "A long, long wait. Then a little flag.", product = "joke" },
	{ id = "gun_pistol", kind = "gun", name = "Guard's Revolver", about = "Blanks. Very loud in a corridor.", product = "pistol" },
	{ id = "gun_shotgun", kind = "gun", name = "Station Shotgun", about = "Blanks. Shakes the floor.", product = "shotgun" },
	{ id = "gun_scream", kind = "gun", name = "Danny's Tape Gun", about = "It doesn't go bang. It screams, and they see why.", product = "tapegun" },
} :: { Item }

Pranks.byId = {} :: { [string]: Item }
for _, item in Pranks.items do
	Pranks.byId[item.id] = item
end

-- How each gun behaves. `wait` is the least time between two shots.
Pranks.guns = {
	gun_joke = { wait = 3, kick = 0.2, shake = 0, reach = 40, rest = 10 },
	gun_pistol = { wait = 1.2, kick = 0.6, shake = 0.8, reach = 45, rest = 10 },
	gun_shotgun = { wait = 2.4, kick = 1, shake = 1.3, reach = 45, rest = 10 },
	gun_scream = { wait = 6, kick = 0.3, shake = 0.6, reach = 35, rest = 40 },
} :: { [string]: { wait: number, kick: number, shake: number, reach: number, rest: number } }

Pranks.SENDER_WAIT = 25 -- between one person's screamers
Pranks.VICTIM_WAIT = 60 -- nobody is got twice in this long

-- Both packs hold everything of their kind that is for sale.
Pranks.packs = {
	{ product = "screampack", kind = "scream", name = "All Five Screamers", about = "Every screamer on this page." },
	{ product = "gunpack", kind = "gun", name = "All Four Guns", about = "Every gun on this page." },
}

-- The game finds these on Roblox by name. tools/products.py makes them from this list.
Pranks.listing = {
	{ product = "stare", name = "Screamer: The Tall Man", text = "Scare a friend in your crew. Bought once, yours for good.", robux = 29 },
	{ product = "vent", name = "Screamer: Out of the Vent", text = "Scare a friend in your crew. Bought once, yours for good.", robux = 29 },
	{ product = "mirror", name = "Screamer: Their Own Face", text = "Scare a friend in your crew. Bought once, yours for good.", robux = 49 },
	{ product = "call", name = "Screamer: Wrong Number", text = "Scare a friend in your crew. Bought once, yours for good.", robux = 49 },
	{ product = "all", name = "Screamer: Everybody", text = "Scare a friend in your crew. Bought once, yours for good.", robux = 79 },
	{ product = "joke", name = "Prop Gun: Joke Pistol", text = "A prop for scaring friends. Does no harm to anyone or anything.", robux = 25 },
	{ product = "pistol", name = "Prop Gun: Guards Revolver", text = "A prop that fires blanks. Does no harm to anyone or anything.", robux = 75 },
	{ product = "shotgun", name = "Prop Gun: Station Shotgun", text = "A prop that fires blanks. Does no harm to anyone or anything.", robux = 99 },
	{ product = "tapegun", name = "Prop Gun: Dannys Tape Gun", text = "A prop that screams. Does no harm to anyone or anything.", robux = 149 },
	{ product = "screampack", name = "Pack: All Five Screamers", text = "All five paid screamers. Yours for good.", robux = 149 },
	{ product = "gunpack", name = "Pack: All Four Prop Guns", text = "All four prop guns. None of them does any harm.", robux = 249 },
}

-- An id written here wins over looking it up by name.
Pranks.products = {} :: { [string]: number }
for _, item in Pranks.listing do
	Pranks.products[item.product] = 0
end

-- What buying a product hands over.
function Pranks.gives(product: string): { string }
	local list = {}
	for _, item in Pranks.items do
		if item.product == product then
			table.insert(list, item.id)
		end
	end
	for _, pack in Pranks.packs do
		if pack.product == product then
			for _, item in Pranks.items do
				if item.kind == pack.kind and item.product then
					table.insert(list, item.id)
				end
			end
		end
	end
	return list
end

return Pranks
