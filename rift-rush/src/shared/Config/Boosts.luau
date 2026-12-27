--!strict
-- Snacks you use inside a rift. The whole party gets the effect.

export type Boost = { id: string, name: string, text: string, seconds: number, coins: number, speed: number, luck: number, color: Color3 }

local list: { Boost } = {
	{ id = "popper", name = "Party Popper", text = "+25% coins for your whole party, 90s", seconds = 90, coins = 1.25, speed = 1, luck = 1, color = Color3.fromRGB(255, 120, 170) },
	{ id = "juice", name = "Zoom Juice", text = "+20% speed for your whole party, 60s", seconds = 60, coins = 1, speed = 1.2, luck = 1, color = Color3.fromRGB(255, 196, 60) },
	{ id = "clover", name = "Lucky Clover", text = "Rares 50% more likely for your party, 90s", seconds = 90, coins = 1, speed = 1, luck = 1.5, color = Color3.fromRGB(110, 220, 120) },
}

local byId: { [string]: Boost } = {}
for _, boost in list do
	byId[boost.id] = boost
end

return { list = list, byId = byId }
