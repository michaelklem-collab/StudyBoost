--!strict
-- The Wilds: the old land far below the sky islands. This is the map as a list of
-- places and roads; Lib/Land turns it into hills, rivers and beaches.
--
-- x is east, z is south. Heights are above the sea.

export type Place = {
	id: string,
	name: string,
	x: number,
	z: number,
	r: number, -- how far the flattened ground reaches
	h: number, -- height of that ground above the sea
	blurb: string,
}
export type Road = { id: string, wide: number, paved: boolean, closed: boolean, points: { { number } } }
-- `road` races follow one of the roads above; the others list their own rings as
-- { x, z, height above the ground or sea }. The first ring is the start.
export type Race = { id: string, name: string, mode: string, road: string?, rings: { { number } }?, laps: number, gold: number, silver: number, bronze: number, blurb: string }

local Wilds = {
	SEA = -300, -- height of the water in the world. A multiple of 4, like all voxels.
	HALF = 1280, -- the land fits in a square this far each way from the middle
	OCEAN = 2048, -- and the water carries on to here
	DAY_MINUTES = 16,
}

local places: { Place } = {
	{ id = "lowhum", name = "Lowhum", x = -40, z = 30, r = 100, h = 18, blurb = "The first village. Everybody waves." },
	{ id = "lake", name = "Hushlake", x = 306, z = 262, r = 34, h = 7, blurb = "So still you can hear yourself blink." },
	{ id = "bell", name = "The Old Bell", x = -130, z = -760, r = 46, h = 158, blurb = "It rang the dawn, once." },
	{ id = "ember", name = "Emberhorn", x = 520, z = -470, r = 40, h = 72, blurb = "Warm feet guaranteed." },
	{ id = "raceway", name = "Redrock Raceway", x = 700, z = 150, r = 60, h = 26, blurb = "Three laps. No brakes. Some brakes." },
	{ id = "arch", name = "The Long Arch", x = 930, z = -110, r = 44, h = 34, blurb = "Fly through it. Everyone does." },
	{ id = "choir", name = "The Sunken Choir", x = -170, z = 985, r = 40, h = 4, blurb = "Ruins that sing when the tide turns." },
	{ id = "harbour", name = "Driftwood Harbour", x = 330, z = 940, r = 56, h = 7, blurb = "Boats, gulls, and a very old anchor." },
	{ id = "elder", name = "The Elderwood", x = -740, z = 90, r = 70, h = 34, blurb = "One tree. A thousand years. Still growing." },
	{ id = "stones", name = "The Quiet Stones", x = -520, z = -440, r = 48, h = 58, blurb = "Eight stones, and room for one more." },
}

local roads: { Road } = {
	-- The Great Loop: past nearly everything.
	{
		id = "loop",
		wide = 15,
		paved = true,
		closed = true,
		points = {
			{ -40, 150 },
			{ 90, 170 },
			{ 215, 370 },
			{ 330, 560 },
			{ 420, 720 },
			{ 600, 610 },
			{ 690, 400 },
			{ 640, 240 },
			{ 560, 60 },
			{ 500, -140 },
			{ 420, -330 },
			{ 220, -390 },
			{ 40, -430 },
			{ -170, -470 },
			{ -390, -380 },
			{ -560, -290 },
			{ -690, -120 },
			{ -640, 170 },
			{ -610, 400 },
			{ -430, 610 },
			{ -200, 700 },
			{ -110, 520 },
			{ -120, 320 },
		},
	},
	{ id = "village", wide = 12, paved = true, closed = false, points = { { -40, 150 }, { -40, 95 }, { -40, 30 }, { -60, -60 }, { -90, -200 }, { -60, -330 }, { 40, -430 } } },
	{
		id = "bellroad",
		wide = 12,
		paved = false,
		closed = false,
		points = { { -170, -470 }, { -280, -500 }, { -400, -560 }, { -450, -660 }, { -370, -740 }, { -260, -700 }, { -200, -720 }, { -130, -745 } },
	},
	{ id = "emberroad", wide = 12, paved = false, closed = false, points = { { 420, -330 }, { 380, -400 }, { 410, -480 }, { 470, -510 }, { 515, -480 } } },
	{ id = "elderroad", wide = 11, paved = false, closed = false, points = { { -690, -120 }, { -725, -40 }, { -738, 50 } } },
	{ id = "archroad", wide = 12, paved = false, closed = false, points = { { 560, 60 }, { 700, 0 }, { 830, -70 }, { 915, -108 } } },
	{ id = "choirroad", wide = 11, paved = false, closed = false, points = { { -200, 700 }, { -220, 800 }, { -180, 890 }, { -170, 955 } } },
	{ id = "harbourroad", wide = 12, paved = true, closed = false, points = { { 420, 720 }, { 400, 800 }, { 340, 860 }, { 330, 905 } } },
	{ id = "lakeroad", wide = 11, paved = false, closed = false, points = { { 215, 370 }, { 262, 330 }, { 300, 280 } } },
	-- Redrock Raceway: a proper circuit.
	{
		id = "circuit",
		wide = 22,
		paved = true,
		closed = true,
		points = {
			{ 720, 210 },
			{ 830, 215 },
			{ 930, 190 },
			{ 985, 110 },
			{ 960, 20 },
			{ 880, 0 },
			{ 850, 60 },
			{ 880, 120 },
			{ 820, 140 },
			{ 770, 80 },
			{ 700, 70 },
			{ 640, 120 },
			{ 650, 190 },
		},
	},
}

-- Water runs from the mountains through the lake and out to sea.
local river = { { 60, -640 }, { 130, -520 }, { 110, -300 }, { 180, -120 }, { 150, 40 }, { 210, 190 }, { 130, 300 }, { 20, 420 }, { 60, 600 }, { 110, 760 }, { 90, 900 }, { 90, 1080 } }
local lake = { x = 210, z = 200, r = 96 }

local byId: { [string]: Place } = {}
for _, place in places do
	byId[place.id] = place
end

local races: { Race } = {
	{ id = "raceway", name = "Redrock Raceway", mode = "land", road = "circuit", laps = 3, gold = 46, silver = 60, bronze = 90, blurb = "Three laps of the red canyon." },
	{ id = "loop", name = "The Great Loop", mode = "land", road = "loop", laps = 1, gold = 64, silver = 82, bronze = 120, blurb = "Once round the whole of the Wilds." },
	{
		id = "tide",
		name = "Tide Run",
		mode = "water",
		rings = {
			{ 400, 1090, 3 },
			{ 300, 1130, 3 },
			{ 170, 1110, 3 },
			{ 40, 1150, 3 },
			{ -110, 1120, 3 },
			{ -250, 1160, 3 },
			{ -330, 1210, 3 },
			{ -230, 1250, 3 },
			{ -80, 1220, 3 },
			{ 80, 1250, 3 },
			{ 220, 1210, 3 },
			{ 360, 1220, 3 },
			{ 460, 1160, 3 },
		},
		laps = 1,
		gold = 46,
		silver = 58,
		bronze = 85,
		blurb = "Skim the southern shore, past the drowned choir.",
	},
	{
		id = "arch",
		name = "Through the Arch",
		mode = "air",
		rings = {
			{ 930, -30, 30 },
			{ 930, -110, 24 },
			{ 900, -240, 60 },
			{ 760, -330, 90 },
			{ 700, -520, 120 },
			{ 600, -690, 120 },
			{ 420, -680, 110 },
			{ 240, -600, 90 },
			{ 200, -430, 60 },
			{ 310, -300, 40 },
			{ 420, -160, 40 },
			{ 560, -60, 60 },
			{ 720, 40, 50 },
			{ 860, 40, 40 },
		},
		laps = 1,
		gold = 34,
		silver = 44,
		bronze = 65,
		blurb = "Thread the Long Arch, round the volcano and home.",
	},
}
local raceById: { [string]: Race } = {}
for _, race in races do
	raceById[race.id] = race
end

return {
	SEA = Wilds.SEA,
	HALF = Wilds.HALF,
	OCEAN = Wilds.OCEAN,
	DAY_MINUTES = Wilds.DAY_MINUTES,
	places = places,
	byId = byId,
	roads = roads,
	river = river,
	lake = lake,
	races = races,
	raceById = raceById,
}
