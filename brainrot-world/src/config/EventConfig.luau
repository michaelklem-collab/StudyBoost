--!nonstrict
-- What happens to the whole server every ten minutes. The EventService runs these; everybody can
-- read what is going on from the attributes of ReplicatedStorage.Event.
local rgb = Color3.fromRGB
local E = {}
E.FIRST, E.EVERY = 150, 600 -- seconds until the first one, and from one to the next
E.LIST = {
	{ Id = "Giant", Name = "GIANT INVASION", Time = 120, Color = rgb(255, 92, 100), Text = "A giant is bathing in the fountain! Bonk it together and win a Star Egg." },
	{ Id = "Rainbow", Name = "RAINBOW WORLD", Time = 100, Color = rgb(255, 140, 200), Text = "Stars are falling on the plaza. Catch 15 for a Star Egg!" },
	{ Id = "Glitch", Name = "GLITCH STORM", Time = 120, Color = rgb(170, 90, 255), Text = "Shiny creatures are everywhere. Go and find them!" },
	{ Id = "Festival", Name = "FUSION FESTIVAL", Time = 120, Color = rgb(255, 150, 52), Text = "Every fusion costs half the coins." },
	{ Id = "Parade", Name = "COSMIC PARADE", Time = 100, Color = rgb(90, 130, 255), Text = "The best creatures walk round the plaza. Parks earn double!" },
}
for _, e in E.LIST do
	E[e.Id] = e
end

-- the giant
E.GIANTS = { "Catloaf", "Capydonut", "Duckosaurus", "Cupfroggo", "Eruptosaur" }
E.GIANT_SCALE = 7.5
E.HP = 170 -- for every player on the server
E.BONK_REACH = 62
E.WAVE_FIRST, E.WAVE_EVERY, E.WAVE_SPEED, E.WAVE_REACH = 9, 6.5, 34, 84 -- rings to jump over
E.ENOUGH = 8 -- bonks that count as helping
function E.giantPay(level: number, won: boolean)
	local k = if won then 1 else 0.4
	return { Coins = math.floor((180 + 45 * level) * k), Stardust = if won then 3 else 1, Goo = 4, XP = if won then 90 else 30 }
end
-- the stars
E.STARS = 44
function E.starPay(i: number, level: number)
	return { Coins = 8 + 3 * level, Spark = if i % 3 == 0 then 1 else 0, Stardust = if i % 11 == 0 then 1 else 0, XP = 2 }
end
function E.starAt(i: number): number -- seconds after the start
	return 3 + i * 1.7
end
E.GLITCH_CHANCE = 0.4 -- shiny ones among the creatures that turn up in a storm
E.FESTIVAL = 0.5
E.WALKERS = 8

local box = game:GetService("ReplicatedStorage"):FindFirstChild("Event")
-- what is on right now, or nil
function E.now(): any
	local id = box and box:GetAttribute("Id")
	return if id and id ~= "" then E[id] else nil
end
function E.cost(r): number -- what a fusion costs at this moment
	local e = E.now()
	return if e and e.Id == "Festival" then math.ceil(r.CoinCost * E.FESTIVAL) else r.CoinCost
end
return E
