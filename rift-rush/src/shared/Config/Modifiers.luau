--!strict
-- One world modifier is featured each day.

export type Modifier = {
	id: string,
	name: string,
	text: string,
	gravity: number,
	coins: number,
	bounce: number,
	events: number,
	mutation: number,
}

local list: { Modifier } = {
	{ id = "floaty", name = "Floaty Day", text = "Gravity is taking it easy", gravity = 0.7, coins = 1, bounce = 1, events = 1, mutation = 1 },
	{ id = "goldrush", name = "Gold Rush", text = "Coins are worth 50% more", gravity = 1, coins = 1.5, bounce = 1, events = 1, mutation = 1 },
	{ id = "springy", name = "Extra Springy", text = "Mushrooms bounce much higher", gravity = 1, coins = 1.1, bounce = 1.35, events = 1, mutation = 1 },
	{ id = "chaos", name = "Chaos Hour", text = "Events come much faster", gravity = 1, coins = 1.2, bounce = 1, events = 0.5, mutation = 1 },
	{ id = "strange", name = "Strange Air", text = "Mutations are twice as likely", gravity = 1, coins = 1, bounce = 1, events = 1, mutation = 2 },
}

return { list = list }
