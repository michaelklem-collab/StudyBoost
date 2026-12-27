--!strict
-- Mutations are cosmetic. `oneIn` is the chance on any wild creature, shown to
-- players exactly as written here (the same numbers drive the roll).

export type Mutation = {
	id: string,
	name: string,
	oneIn: number,
	color: Color3,
	animSpeed: number,
	pitch: number,
	blurb: string,
}

local list: { Mutation } = {
	{ id = "neon", name = "Neon", oneIn = 60, color = Color3.fromRGB(70, 255, 160), animSpeed = 1.35, pitch = 1.25, blurb = "Switched on. Cannot find the switch." },
	{ id = "crystal", name = "Crystal", oneIn = 90, color = Color3.fromRGB(150, 232, 255), animSpeed = 0.8, pitch = 1.5, blurb = "Very shiny. Do not drop." },
	{ id = "shadow", name = "Shadow", oneIn = 130, color = Color3.fromRGB(120, 70, 190), animSpeed = 0.65, pitch = 0.6, blurb = "Moody, but in a nice way." },
	{ id = "rainbow", name = "Rainbow", oneIn = 220, color = Color3.fromRGB(255, 110, 180), animSpeed = 1.15, pitch = 1.1, blurb = "All of the colours, one at a time." },
	{ id = "galaxy", name = "Galaxy", oneIn = 400, color = Color3.fromRGB(90, 80, 255), animSpeed = 0.9, pitch = 0.8, blurb = "Contains at least four stars." },
}

local byId: { [string]: Mutation } = {}
for _, mutation in list do
	byId[mutation.id] = mutation
end

return { list = list, byId = byId }
