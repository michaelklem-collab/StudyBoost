--!nonstrict
-- Every number of the economy in one place.
local E = {}

E.START_COINS = 100
E.MATERIALS = { "Goo", "Spark", "Stardust" }
E.MATERIAL = {
	Goo = { Name = "Meme Goo", Color = Color3.fromRGB(120, 230, 90) },
	Spark = { Name = "Sparks", Color = Color3.fromRGB(255, 206, 50) },
	Stardust = { Name = "Stardust", Color = Color3.fromRGB(206, 120, 255) },
}
E.BAG = 60 -- creatures one player can own
E.ORB_WAIT = 75 -- seconds until the same orb is back for the same player

-- the park
E.SLOTS_START, E.SLOTS_MAX = 6, 12
E.EXPAND = { [6] = 400, [8] = 1500, [10] = 5000 } -- two more places each time, by places now
E.BANK_MINUTES, E.BANK_MIN = 20, 100 -- the piggy bank holds this many minutes of income

-- experience
E.CATCH_XP = { Common = 10, Rare = 25, Epic = 60, Legendary = 150, Mythic = 250 }
E.FUSE_XP = { Common = 20, Rare = 40, Epic = 90, Legendary = 200, Mythic = 350 }
E.NEW_BONUS = 2 -- the first one of its kind counts double
E.MAX_LEVEL = 50
function E.need(level: number): number -- experience from this level to the next
	return math.floor(60 * level ^ 1.35 / 5) * 5
end
function E.level(xp: number): (number, number, number) -- level, experience into it, needed for the next
	local l = 1
	while l < E.MAX_LEVEL and xp >= E.need(l) do
		xp -= E.need(l)
		l += 1
	end
	return l, xp, E.need(l)
end
function E.levelPay(level: number): number
	return 40 * level
end
E.RELEASE = { Common = 5, Rare = 20, Epic = 60, Legendary = 200, Mythic = 400 } -- coins for letting one go
E.HOLD = { Common = 0.5, Rare = 1, Epic = 1.8, Legendary = 2.6 } -- seconds to make friends

-- encyclopedia: rewards for how many kinds have been discovered
E.MILESTONES = {
	{ at = 5, Coins = 150, Stardust = 1 },
	{ at = 10, Coins = 500, Stardust = 2 },
	{ at = 16, Coins = 1500, Stardust = 4 },
	{ at = 22, Coins = 4000, Stardust = 6 },
	{ at = 28, Coins = 12000, Stardust = 12 },
}

return E
