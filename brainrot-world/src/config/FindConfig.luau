--!nonstrict
-- The ways to get creatures besides catching and fusing them: the catwalk, eggs, fishing and
-- trophies. Every chance in here is shown to the players, and nothing in here costs Robux.
local CreatureConfig = require(script.Parent.CreatureConfig)
local WorldConfig = require(script.Parent.WorldConfig)
local F = {}
local rgb = Color3.fromRGB

-- the catwalk: creatures walk by with a price in Meme Coins. What you see is what you get
F.GAP = 9 -- seconds from one to the next
F.SLOTS = 5 -- how many can be on their way at once
F.RARITY = { { "Common", 36 }, { "Rare", 36 }, { "Epic", 20 }, { "Legendary", 8 } } -- in percent
F.OWN = 0.6 -- how often it is one that only the catwalk has, if there is one of that rarity
F.PRICE = { Common = 100, Rare = 170, Epic = 270, Legendary = 420 } -- times what it earns a second
F.REACH = 20
function F.price(id: string): number
	local c = CreatureConfig[id]
	return math.floor(c.Coins * (F.PRICE[c.Rarity] or 600) / 10) * 10
end

-- eggs: found in nests or won, never sold. They hatch while their owner walks
F.EGGS_MAX = 3
F.NEST_WAIT = 480 -- seconds until a nest has a new egg for the same player
F.NEST_REACH = 16
F.EGGS = {
	{ Id = "Meadow", Name = "Meadow Egg", Shape = "EggMeadow", Need = 600, Color = rgb(120, 214, 100), Odds = { { "Pulcino", 48 }, { "Gufetto", 36 }, { "Volpina", 13 }, { "Pavone", 3 } } },
	{ Id = "Candy", Name = "Candy Egg", Shape = "EggCandy", Need = 1200, Color = rgb(255, 140, 200), Odds = { { "Pulcino", 25 }, { "Gufetto", 35 }, { "Volpina", 32 }, { "Pavone", 8 } } },
	{ Id = "Star", Name = "Star Egg", Shape = "EggStar", Need = 2000, Color = rgb(150, 110, 255), Odds = { { "Volpina", 65 }, { "Pavone", 35 } } },
}
F.EGG = {}
for _, e in F.EGGS do
	F.EGG[e.Id] = e
end
F.METRE = 3 -- studs in one metre on the screen
F.STARS = 15 -- falling stars to catch in one Rainbow World for a Star Egg

-- fishing: wait for the bite, then pull in time
F.BITE_MIN, F.BITE_MAX = 2.5, 6.5 -- seconds
F.WINDOW = 1.5 -- seconds to pull
F.PIER_REACH = 14
F.CHANCE = 0.2 -- of a creature with every catch ...
F.SURE = 8 -- ... and at the latest every so many catches
F.PONDS = {
	Meadow = { { "Granchio", 50 }, { "Balena", 36 }, { "Calamaro", 12 }, { "Cavalluccio", 2 } },
	Candy = { { "Granchio", 26 }, { "Balena", 34 }, { "Calamaro", 30 }, { "Cavalluccio", 10 } },
}
F.LOOT = {
	{ Name = "An old sock", Weight = 18, Coins = 10 },
	{ Name = "A goo jelly", Weight = 28, Goo = 3 },
	{ Name = "A spark eel", Weight = 26, Spark = 3 },
	{ Name = "A lost purse", Weight = 18, Coins = 60 },
	{ Name = "A starfish", Weight = 10, Stardust = 1 },
}

-- trophies: one of each, for doing something. No luck needed. Stat is a number in stats, or "kinds"
F.TROPHIES = {
	{ Id = "Castoro", Stat = "bonks", Need = 100, Text = "Bonk giants 100 times" },
	{ Id = "Ghepardo", Stat = "races", Need = 8, Text = "Finish 8 races" },
	{ Id = "Procione", Stat = "kinds", Need = 40, Text = "Discover 40 kinds of creatures" },
	{ Id = "Fenice", Stat = "fused", Need = 30, Text = "Fuse 30 times" },
}
F.TROPHY = {}
for _, t in F.TROPHIES do
	F.TROPHY[t.Id] = t
end
function F.progress(t, stats, seen): number
	if t.Stat == "kinds" then
		local n = 0
		for _ in seen do
			n += 1
		end
		return math.min(n, t.Need)
	end
	return math.min(stats[t.Stat] or 0, t.Need)
end

-- one of a list of {id, percent}; the percents add up to 100
function F.pick(odds): string
	local x = math.random() * 100
	for _, q in odds do
		x -= q[2]
		if x <= 0 then
			return q[1]
		end
	end
	return odds[1][1]
end
function F.chances(odds, id: string): any
	for _, q in odds do
		if q[1] == id then
			return q[2]
		end
	end
	return nil
end

-- in words, for the index: a headline and a sentence
function F.how(id: string): (string, string)
	local c = CreatureConfig[id]
	if c.Kind == "Wild" then
		return "WILD", "Lives in " .. WorldConfig.WORLDS[c.World].Name .. "."
	elseif c.Kind == "Catwalk" then
		return "ON THE CATWALK", "Walks by on the plaza. Price: " .. F.price(id) .. " coins."
	elseif c.Kind == "Egg" then
		local out = {}
		for _, e in F.EGGS do
			local n = F.chances(e.Odds, id)
			if n then
				table.insert(out, e.Name .. " " .. n .. "%")
			end
		end
		return "OUT OF AN EGG", table.concat(out, ", ")
	elseif c.Kind == "Fish" then
		return "GO FISHING", "Bites in Meme Meadows (" .. F.chances(F.PONDS.Meadow, id) .. "%) and Candy land (" .. F.chances(F.PONDS.Candy, id) .. "%)."
	elseif c.Kind == "Trophy" then
		return "TROPHY", F.TROPHY[id].Text .. "."
	end
	return "FUSION", "Made in the fusion machine."
end

return F
