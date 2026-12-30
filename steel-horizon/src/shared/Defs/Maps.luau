--!nonstrict
-- The nine theatres and the five block arenas (at the end). Every theatre is authored on a 5120 x 5120 stud field with
-- RED (key Volk) based at +Z and BLUE (key Sokol) at -Z. World.luau turns this into terrain.
-- pads: {x, z, halfX, halfZ, y, blend}; zones: capture points; towns/bases: structure clusters
local M = {}

local function bases(y1, y2, x1, x2)
	return {
		{ team = "Volk", x = x1 or 0, z = 1880, y = y1, dir = 1 },
		{ team = "Sokol", x = x2 or 0, z = -1880, y = y2, dir = -1 },
	}
end

M.Countryside = {
	name = "Zelyonaya Dolina", sub = "Russian countryside", biome = "temperate", seed = 11, amp = 95, freq = 1 / 1500, detail = 9, sea = -26, river = { amp = 330, freq = 1 / 900, width = 110, depth = 60, z = 80 },
	bases = bases(26, 30, -300, 260),
	zones = { { id = "A", name = "Sosnovka", x = -1000, z = 560, kind = "village", size = 330 }, { id = "B", name = "Grain Station", x = 930, z = 640, kind = "factory", size = 260 }, { id = "C", name = "River Bridge", x = 0, z = 110, kind = "bridge", size = 200 }, { id = "D", name = "Berezovo", x = 1000, z = -600, kind = "village", size = 340 }, { id = "E", name = "Radar Hill", x = -930, z = -700, kind = "radar", size = 200 } },
	fields = true, forest = 0.55, trees = { "birch", "spruce", "oak" },
	sky = { clock = 17.35, clouds = 0.52, density = 0.55, haze = 1.4, tint = { 255, 236, 210 } }, weather = { "clear", "clear", "rain", "fog" },
}
M.Siberia = {
	name = "Taiga-12", sub = "Snowy Siberian military base", biome = "snow", seed = 23, amp = 150, freq = 1 / 1700, detail = 14, sea = -40, lake = { x = 1480, z = -60, r = 200 },
	bases = bases(40, 44, 200, -240),
	zones = { { id = "A", name = "Missile Silos", x = -920, z = 600, kind = "silo", size = 260 }, { id = "B", name = "Lumber Camp", x = 1060, z = 560, kind = "village", size = 260 }, { id = "C", name = "Garrison", x = 0, z = -20, kind = "garrison", size = 380 }, { id = "D", name = "Fuel Depot", x = 960, z = -700, kind = "depot", size = 240 }, { id = "E", name = "Early Warning Radar", x = -980, z = -560, kind = "radar", size = 220 } },
	forest = 0.72, trees = { "spruceSnow" },
	sky = { clock = 9.1, clouds = 0.66, density = 0.4, haze = 2.2, tint = { 214, 228, 244 } }, weather = { "snow", "clear", "blizzard", "snow" },
}
M.City = {
	name = "Novy Grad", sub = "Eastern European city", biome = "temperate", seed = 37, amp = 48, freq = 1 / 1900, detail = 6, sea = -24, river = { amp = 200, freq = 1 / 900, width = 110, depth = 46, z = 0 }, urban = true,
	bases = bases(16, 16, 0, 0),
	zones = { { id = "A", name = "Railway Works", x = -1080, z = 680, kind = "factory", size = 320 }, { id = "B", name = "Lenina Prospekt", x = 500, z = 770, kind = "city", size = 700, y = 16 }, { id = "C", name = "Central Bridge", x = -40, z = 0, kind = "bridge", size = 220 }, { id = "D", name = "Old Town", x = -480, z = -770, kind = "city", size = 700, y = 16 }, { id = "E", name = "Power Station", x = 1080, z = -700, kind = "powerplant", size = 320 } },
	forest = 0.25, trees = { "oak", "birch" },
	sky = { clock = 15.4, clouds = 0.6, density = 0.6, haze = 1.9, tint = { 236, 234, 230 } }, weather = { "clear", "rain", "fog", "storm" },
}
M.Mountains = {
	name = "Orlinyy Pereval", sub = "Mountain range", biome = "alpine", seed = 53, amp = 620, freq = 1 / 1900, detail = 26, ridge = true, sea = -60, valley = 0.62,
	bases = bases(60, 60, 0, 0),
	zones = { { id = "A", name = "Mountain Village", x = -840, z = 600, kind = "village", size = 270, y = 130 }, { id = "B", name = "Tunnel Depot", x = 800, z = 680, kind = "depot", size = 230, y = 145 }, { id = "C", name = "The Pass", x = 0, z = 0, kind = "outpost", size = 260, y = 200 }, { id = "D", name = "Observatory", x = 880, z = -560, kind = "radar", size = 220, y = 270 }, { id = "E", name = "Quarry", x = -840, z = -700, kind = "factory", size = 260, y = 140 } },
	forest = 0.6, trees = { "spruce" },
	sky = { clock = 7.1, clouds = 0.48, density = 0.5, haze = 1.7, tint = { 255, 226, 204 } }, weather = { "clear", "fog", "snow", "clear" },
}
M.Airbase = {
	name = "Severny Airbase", sub = "Large military airbase", biome = "steppe", seed = 71, amp = 40, freq = 1 / 2200, detail = 5, sea = -120,
	bases = bases(12, 12, 0, 0),
	zones = { { id = "A", name = "West Hangars", x = -1180, z = 300, kind = "hangars", size = 320, y = 12 }, { id = "B", name = "Control Tower", x = -200, z = 340, kind = "tower", size = 260, y = 12 }, { id = "C", name = "Main Runway", x = 0, z = 0, kind = "runway", size = 240, y = 12 }, { id = "D", name = "Bomber Apron", x = 1040, z = 340, kind = "apron", size = 300, y = 12 }, { id = "E", name = "Munitions Bunkers", x = 480, z = -700, kind = "silo", size = 280, y = 12 } },
	extraPads = { { 0, 160, 1640, 480, 12, 380 } },
	forest = 0.18, trees = { "birch", "spruce" },
	sky = { clock = 18.05, clouds = 0.42, density = 0.45, haze = 1.6, tint = { 255, 222, 188 } }, weather = { "clear", "clear", "storm", "fog" },
}
M.Desert = {
	name = "Polygon-9", sub = "Desert military testing grounds", biome = "desert", seed = 89, amp = 120, freq = 1 / 1600, detail = 12, dunes = true, sea = -240,
	bases = bases(30, 30, 260, -260),
	zones = { { id = "A", name = "Ground Zero", x = -880, z = 520, kind = "testsite", size = 300 }, { id = "B", name = "Launch Complex", x = 880, z = 600, kind = "silo", size = 280 }, { id = "C", name = "Target Town", x = 0, z = 0, kind = "village", size = 330 }, { id = "D", name = "Tracking Station", x = 940, z = -600, kind = "radar", size = 220 }, { id = "E", name = "Pumping Station", x = -940, z = -580, kind = "depot", size = 250 } },
	forest = 0.05, trees = { "shrub" },
	sky = { clock = 13.2, clouds = 0.16, density = 0.25, haze = 2.0, tint = { 255, 240, 214 } }, weather = { "clear", "dust", "clear", "sandstorm" },
}
M.Coast = {
	name = "Morskoy Port", sub = "Coastal military installation", biome = "temperate", seed = 97, amp = 130, freq = 1 / 1500, detail = 10, lift = 62, sea = 0, coast = { x = 820, slope = 0.085, wobble = 520 },
	bases = bases(30, 30, -1080, -1080),
	zones = { { id = "A", name = "Naval Barracks", x = -380, z = 820, kind = "garrison", size = 300, y = 24 }, { id = "B", name = "Harbour", x = 620, z = 340, kind = "harbour", size = 340, y = 9 }, { id = "C", name = "Fishing Village", x = -160, z = 0, kind = "village", size = 300, y = 26 }, { id = "D", name = "Lighthouse Point", x = 700, z = -660, kind = "lighthouse", size = 220, y = 34 }, { id = "E", name = "Coastal Battery", x = -820, z = -700, kind = "outpost", size = 260 } },
	forest = 0.4, trees = { "spruce", "birch" },
	sky = { clock = 6.55, clouds = 0.5, density = 0.55, haze = 1.5, tint = { 255, 216, 196 } }, weather = { "clear", "rain", "storm", "fog" },
}
M.Forest = {
	name = "Chernyy Bor", sub = "Deep forest with a logging town", biome = "temperate", seed = 131, amp = 110, freq = 1 / 1300, detail = 12, sea = -44, lake = { x = -1420, z = 80, r = 190 },
	bases = bases(34, 34, -220, 220),
	zones = { { id = "A", name = "Sawmill", x = -900, z = 580, kind = "factory", size = 270 }, { id = "B", name = "Lesnoye", x = 900, z = 640, kind = "village", size = 320 }, { id = "C", name = "Old Fort", x = 0, z = 0, kind = "garrison", size = 340 }, { id = "D", name = "Ranger Station", x = -960, z = -620, kind = "outpost", size = 240 }, { id = "E", name = "Listening Post", x = 920, z = -600, kind = "radar", size = 220 } },
	forest = 1, trees = { "spruce", "oak", "spruce", "birch" },
	sky = { clock = 10.4, clouds = 0.45, density = 0.6, haze = 1.8, tint = { 236, 246, 226 } }, weather = { "clear", "fog", "rain", "clear" },
}
M.Industrial = {
	name = "Stalnoy Kombinat", sub = "Steelworks and refinery", biome = "steppe", seed = 149, amp = 44, freq = 1 / 2000, detail = 5, sea = -90, urban = true,
	bases = bases(14, 14, 160, -160),
	zones = { { id = "A", name = "Blast Furnace", x = -980, z = 620, kind = "powerplant", size = 340, y = 14 }, { id = "B", name = "Refinery", x = 860, z = 660, kind = "depot", size = 280, y = 14 }, { id = "C", name = "Rolling Mill", x = 0, z = 0, kind = "factory", size = 360, y = 14 }, { id = "D", name = "Workers' Town", x = -760, z = -720, kind = "city", size = 560, y = 14 }, { id = "E", name = "Wagon Sheds", x = 980, z = -640, kind = "hangars", size = 320, y = 14 } },
	forest = 0.14, trees = { "birch", "oak" },
	sky = { clock = 16.7, clouds = 0.62, density = 0.62, haze = 2.3, tint = { 250, 226, 200 } }, weather = { "clear", "fog", "storm", "rain" },
}
M.FIELDS = { "Countryside", "Siberia", "City", "Mountains", "Airbase", "Desert", "Coast", "Forest", "Industrial" }

-- The arenas: small, bright and made of blocks that all break, for soldiers only. voxel names the
-- module in Shared/Voxel/Maps that draws them; their bases and zones come from there.
local function arena(id, name, sub, voxel, biome, clock, tint, weather)
	M[id] = { name = name, sub = sub, voxel = voxel, biome = biome, sea = -60, bases = {}, zones = {}, forest = 0, trees = {}, sky = { clock = clock, clouds = 0.35, density = 0.4, haze = 0.7, tint = tint }, weather = weather }
end
arena("CityWarfare", "City Warfare", "Streets, rooftops and footbridges", "City", "temperate", 14.2, { 240, 240, 236 }, { "clear", "clear", "rain" })
arena("DesertFortress", "Desert Fortress", "Walls, towers and a temple in the sand", "Desert", "desert", 15.6, { 255, 236, 200 }, { "clear", "clear", "dust" })
arena("SnowBase", "Snow Base", "Bunkers and corridors round a frozen lake", "Snow", "snow", 10.6, { 222, 236, 250 }, { "clear", "snow", "clear" })
arena("IndustrialWarzone", "Industrial Warzone", "Containers, tanks and a rolling hall", "Factory", "steppe", 16.4, { 250, 232, 210 }, { "clear", "clear", "fog" })
arena("IslandBattle", "Island Battle", "Beaches, bridges and a hill to hold", "Island", "temperate", 13.4, { 226, 244, 255 }, { "clear", "clear", "clear" })
M.ARENAS = { "CityWarfare", "DesertFortress", "SnowBase", "IndustrialWarzone", "IslandBattle" }
M.ORDER = table.clone(M.ARENAS)
table.move(M.FIELDS, 1, #M.FIELDS, #M.ORDER + 1, M.ORDER)
for _, id in M.ORDER do
	M[id].id = id
end
return M
