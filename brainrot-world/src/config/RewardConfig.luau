--!nonstrict
-- Reasons to come back: three quests at a time, a gift for every day and gifts for playing.
local R = {}

-- Kind is what counts (see RewardService.bump); Need how often; Level from when it can turn up
R.QUESTS = {
	{ Id = "friends", Kind = "catch", Need = 5, Text = "Make friends with 5 creatures", Coins = 120, XP = 40, Goo = 3 },
	{ Id = "manyfriends", Kind = "catch", Need = 12, Level = 4, Text = "Make friends with 12 creatures", Coins = 260, XP = 90, Spark = 5 },
	{ Id = "rare", Kind = "rare", Need = 2, Level = 2, Text = "Find 2 Rare or better creatures", Coins = 180, XP = 60, Spark = 3 },
	{ Id = "candy", Kind = "candy", Need = 4, Level = 5, Text = "Make 4 friends in Candy Catastrophe", Coins = 240, XP = 80, Stardust = 1 },
	{ Id = "shiny", Kind = "shiny", Need = 1, Level = 3, Text = "Find a shiny creature", Coins = 400, XP = 120, Stardust = 2 },
	{ Id = "fuse", Kind = "fuse", Need = 1, Text = "Fuse two creatures", Coins = 150, XP = 50, Goo = 4 },
	{ Id = "fuse3", Kind = "fuse", Need = 3, Level = 4, Text = "Fuse three times", Coins = 380, XP = 120, Stardust = 2 },
	{ Id = "discover", Kind = "discover", Need = 1, Level = 2, Text = "Discover a new creature in the machine", Coins = 300, XP = 100, Spark = 4 },
	{ Id = "orbs", Kind = "orb", Need = 15, Text = "Collect 15 glowing balls", Coins = 110, XP = 35, Goo = 3 },
	{ Id = "stardust", Kind = "stardust", Need = 3, Level = 3, Text = "Collect 3 Stardust on islands and hills", Coins = 220, XP = 70, Stardust = 1 },
	{ Id = "bank", Kind = "collect", Need = 2, Level = 2, Text = "Empty your piggy bank 2 times", Coins = 140, XP = 40, Spark = 3 },
	{ Id = "race", Kind = "race", Need = 1, Level = 2, Text = "Finish a race", Coins = 180, XP = 60, Spark = 3 },
	{ Id = "medal", Kind = "medal", Need = 1, Level = 3, Text = "Win a silver or gold medal", Coins = 320, XP = 100, Stardust = 1 },
	{ Id = "event", Kind = "event", Need = 1, Level = 2, Text = "Help beat a giant or catch 5 falling stars", Coins = 260, XP = 90, Stardust = 1 },
	{ Id = "bounce", Kind = "bounce", Need = 3, Text = "Fly up to the islands 3 times", Coins = 100, XP = 35, Goo = 3 },
	{ Id = "hatch", Kind = "hatch", Need = 1, Level = 2, Text = "Hatch an egg", Coins = 220, XP = 80, Spark = 4 },
	{ Id = "fish", Kind = "fish", Need = 5, Level = 2, Text = "Pull 5 things out of a lake", Coins = 160, XP = 60, Goo = 4 },
	{ Id = "buy", Kind = "buy", Need = 1, Level = 3, Text = "Buy a creature on the catwalk", Coins = 200, XP = 70, Spark = 4 },
}
R.QUEST = {}
for _, q in R.QUESTS do
	q.Level = q.Level or 1
	R.QUEST[q.Id] = q
end
R.START = { "friends", "orbs", "fuse" }
function R.pay(base: number, level: number): number -- coins grow with the level
	return math.floor(base * (1 + (level - 1) * 0.2) / 5) * 5
end

-- one a day; missing a day starts again at the first
R.DAILY = {
	{ Coins = 150 }, { Goo = 10, Spark = 5 }, { Coins = 400, Creature = "Penguin", Skin = "Frozen" }, { Stardust = 4 },
	{ Coins = 900 }, { Goo = 20, Spark = 15 }, { Coins = 1500, Stardust = 8, Creature = "Star", Skin = "Rainbow" },
}
-- for minutes played today
R.GIFTS = {
	{ At = 3, Coins = 100 }, { At = 8, Goo = 6, Spark = 4 }, { At = 15, Coins = 400 }, { At = 25, Stardust = 3 }, { At = 40, Coins = 1200, Stardust = 4 },
}

-- races: metres of track a second for each medal. Walking makes bronze, silver needs a buddy
R.MEDALS = { { Id = "Gold", Speed = 36, Coins = 220, Color = Color3.fromRGB(255, 206, 60) }, { Id = "Silver", Speed = 29, Coins = 130, Color = Color3.fromRGB(206, 220, 240) }, { Id = "Bronze", Speed = 21, Coins = 80, Color = Color3.fromRGB(224, 150, 90) } }
R.FINISH = 40
R.TOP_SPEED = 80 -- nobody is faster than this between two gates
R.RACE_TIME = 240
function R.track(gates): number
	local n = 0
	for i = 2, #gates do
		n += (Vector3.new(gates[i].X, 0, gates[i].Z) - Vector3.new(gates[i - 1].X, 0, gates[i - 1].Z)).Magnitude
	end
	return n
end
function R.medal(gates, time: number)
	local n = R.track(gates)
	for _, m in R.MEDALS do
		if time <= n / m.Speed then
			return m
		end
	end
	return nil
end

return R
