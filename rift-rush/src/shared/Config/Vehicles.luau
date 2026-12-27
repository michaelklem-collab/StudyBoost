--!strict
-- What you can drive in the Wilds. The first one is free and the rest are earned with
-- coins. Anything sold for Robux only changes how a vehicle looks, never how it drives.

export type Vehicle = {
	id: string,
	name: string,
	blurb: string,
	mode: string, -- "land", "water" or "air"
	coins: number,
	top: number, -- studs per second flat out
	accel: number,
	turn: number, -- how fast it comes round, radians per second
	grip: number, -- how quickly a slide is caught
	water: number, -- top speed when afloat
	ride: number, -- height of its middle above the ground
	size: Vector3, -- the solid box
	seat: Vector3, -- where the driver sits
	guest: Vector3, -- and a friend
	wheel: number, -- radius, 0 for none
	wheels: { Vector3 }, -- also the skids that hold it up when parked
	bars: { number }, -- speed, grip, water, for its card
}

local function V(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local list: { Vehicle } = {
	{
		id = "buggy",
		name = "Dune Buggy",
		blurb = "Goes anywhere. Minds nothing.",
		mode = "land",
		coins = 0,
		top = 92,
		accel = 64,
		turn = 2.5,
		grip = 5,
		water = 26,
		ride = 3,
		size = V(6.4, 2, 11.5),
		seat = V(-1.35, -0.1, 0.9),
		guest = V(1.35, -0.1, 0.9),
		wheel = 1.75,
		wheels = { V(-3.3, -1.25, -4), V(3.3, -1.25, -4), V(-3.4, -1.25, 4), V(3.4, -1.25, 4) },
		bars = { 0.6, 0.7, 0.2 },
	},
	{
		id = "roadster",
		name = "Redrock Roadster",
		blurb = "Low, loud, and allergic to grass.",
		mode = "land",
		coins = 3000,
		top = 122,
		accel = 78,
		turn = 2.3,
		grip = 7,
		water = 18,
		ride = 2.2,
		size = V(6.6, 1.8, 14),
		seat = V(-1.4, -0.35, 1.3),
		guest = V(1.4, -0.35, 1.3),
		wheel = 1.4,
		wheels = { V(-2.95, -0.8, -4.7), V(2.95, -0.8, -4.7), V(-3.05, -0.8, 4.6), V(3.05, -0.8, 4.6) },
		bars = { 0.9, 0.9, 0.1 },
	},
	{
		id = "skimmer",
		name = "Tide Skimmer",
		blurb = "Rides on a cushion of air, over land or sea.",
		mode = "water",
		coins = 2200,
		top = 84,
		accel = 50,
		turn = 2.1,
		grip = 1.7,
		water = 116,
		ride = 2.1,
		size = V(6.6, 2, 13),
		seat = V(0, 0.5, -0.6),
		guest = V(0, 0.5, 2.6),
		wheel = 0,
		wheels = { V(-2.2, -1.1, -4), V(2.2, -1.1, -4), V(-2.2, -1.1, 4), V(2.2, -1.1, 4) },
		bars = { 0.5, 0.3, 1 },
	},
	{
		id = "skyskiff",
		name = "Skyskiff",
		blurb = "A small boat that never got used to the sea leaving.",
		mode = "air",
		coins = 6000,
		top = 108,
		accel = 46,
		turn = 1.5,
		grip = 2.4,
		water = 60,
		ride = 2.8,
		size = V(4.6, 2.4, 14),
		seat = V(0, 0.1, 1.2),
		guest = V(0, 0.1, -2.6),
		wheel = 0,
		wheels = { V(-1.5, -1.7, -3), V(1.5, -1.7, -3), V(-1.5, -1.7, 3), V(1.5, -1.7, 3) },
		bars = { 0.8, 0.5, 0.5 },
	},
}

local byId: { [string]: Vehicle } = {}
for _, vehicle in list do
	byId[vehicle.id] = vehicle
end

return {
	list = list,
	byId = byId,
	CEILING = 250, -- as high as a Skyskiff climbs, in world height
	SUMMON_BELOW = 60, -- vehicles are for the Wilds, not for the islands
	BOOST_SECONDS = 2.6, -- a full tank
	BOOST_FILL = 9, -- seconds to fill it by itself
	BOOST_TOP = 1.32,
}
