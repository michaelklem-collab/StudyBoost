--!nonstrict
-- The seven theatres. Everything is authored on a 7168 x 7168 stud field with
-- RED (key Volk) based at +Z and BLUE (key Sokol) at -Z. World.luau turns this into terrain.
-- pads: {x, z, halfX, halfZ, y, blend}; zones: capture points; towns/bases: structure clusters
local M = {}

local function bases(y1, y2, x1, x2)
	return {
		{ team = "Volk", x = x1 or 0, z = 2700, y = y1, dir = 1 },
		{ team = "Sokol", x = x2 or 0, z = -2700, y = y2, dir = -1 },
	}
end

M.Countryside = {
	name = "Zelyonaya Dolina", sub = "Russian countryside", biome = "temperate", seed = 11, amp = 95, freq = 1 / 1500, detail = 9, sea = -26, river = { amp = 620, freq = 1 / 1700, width = 95, depth = 60, z = 120 },
	bases = bases(26, 30, -300, 260),
	zones = { { id = "A", name = "Sosnovka", x = -1350, z = 640, kind = "village", size = 330 }, { id = "B", name = "Grain Station", x = 1250, z = 820, kind = "factory", size = 260 }, { id = "C", name = "River Bridge", x = 0, z = 150, kind = "bridge", size = 200 }, { id = "D", name = "Berezovo", x = 1350, z = -700, kind = "village", size = 340 }, { id = "E", name = "Radar Hill", x = -1250, z = -900, kind = "radar", size = 200 } },
	fields = true, forest = 0.55, trees = { "birch", "spruce", "oak" },
	sky = { clock = 17.35, clouds = 0.52, density = 0.55, haze = 1.4, tint = { 255, 236, 210 } }, weather = { "clear", "clear", "rain", "fog" },
}
M.Siberia = {
	name = "Taiga-12", sub = "Snowy Siberian military base", biome = "snow", seed = 23, amp = 150, freq = 1 / 1700, detail = 14, sea = -40, lake = true,
	bases = bases(40, 44, 200, -240),
	zones = { { id = "A", name = "Missile Silos", x = -1250, z = 800, kind = "silo", size = 260 }, { id = "B", name = "Lumber Camp", x = 1450, z = 520, kind = "village", size = 260 }, { id = "C", name = "Garrison", x = 0, z = -30, kind = "garrison", size = 380 }, { id = "D", name = "Fuel Depot", x = 1150, z = -900, kind = "depot", size = 240 }, { id = "E", name = "Early Warning Radar", x = -1350, z = -740, kind = "radar", size = 220 } },
	forest = 0.72, trees = { "spruceSnow" },
	sky = { clock = 9.1, clouds = 0.66, density = 0.4, haze = 2.2, tint = { 214, 228, 244 } }, weather = { "snow", "clear", "blizzard", "snow" },
}
M.City = {
	name = "Novy Grad", sub = "Eastern European city", biome = "temperate", seed = 37, amp = 48, freq = 1 / 1900, detail = 6, sea = -24, river = { amp = 260, freq = 1 / 2100, width = 110, depth = 46, z = 0 }, urban = true,
	bases = bases(16, 16, 0, 0),
	zones = { { id = "A", name = "Railway Works", x = -1400, z = 900, kind = "factory", size = 320 }, { id = "B", name = "Lenina Prospekt", x = 500, z = 760, kind = "city", size = 700 }, { id = "C", name = "Central Bridge", x = -40, z = 0, kind = "bridge", size = 220 }, { id = "D", name = "Old Town", x = -480, z = -780, kind = "city", size = 700 }, { id = "E", name = "Power Station", x = 1500, z = -900, kind = "powerplant", size = 320 } },
	forest = 0.25, trees = { "oak", "birch" },
	sky = { clock = 15.4, clouds = 0.6, density = 0.6, haze = 1.9, tint = { 236, 234, 230 } }, weather = { "clear", "rain", "fog", "storm" },
}
M.Mountains = {
	name = "Orlinyy Pereval", sub = "Mountain range", biome = "alpine", seed = 53, amp = 760, freq = 1 / 2300, detail = 26, ridge = true, sea = -60, valley = 0.62,
	bases = bases(60, 60, 0, 0),
	zones = { { id = "A", name = "Mountain Village", x = -1150, z = 760, kind = "village", size = 270, y = 150 }, { id = "B", name = "Tunnel Depot", x = 1080, z = 880, kind = "depot", size = 230, y = 170 }, { id = "C", name = "The Pass", x = 0, z = 0, kind = "outpost", size = 260, y = 250 }, { id = "D", name = "Observatory", x = 1200, z = -700, kind = "radar", size = 220, y = 330 }, { id = "E", name = "Quarry", x = -1150, z = -900, kind = "factory", size = 260, y = 160 } },
	forest = 0.6, trees = { "spruce" },
	sky = { clock = 7.1, clouds = 0.48, density = 0.5, haze = 1.7, tint = { 255, 226, 204 } }, weather = { "clear", "fog", "snow", "clear" },
}
M.Airbase = {
	name = "Severny Airbase", sub = "Large military airbase", biome = "steppe", seed = 71, amp = 40, freq = 1 / 2200, detail = 5, sea = -120,
	bases = bases(12, 12, 0, 0),
	zones = { { id = "A", name = "West Hangars", x = -1500, z = 300, kind = "hangars", size = 320, y = 12 }, { id = "B", name = "Control Tower", x = -200, z = 340, kind = "tower", size = 260, y = 12 }, { id = "C", name = "Main Runway", x = 0, z = 0, kind = "runway", size = 240, y = 12 }, { id = "D", name = "Bomber Apron", x = 1350, z = 340, kind = "apron", size = 300, y = 12 }, { id = "E", name = "Munitions Bunkers", x = 500, z = -820, kind = "silo", size = 280, y = 12 } },
	extraPads = { { 0, 160, 2100, 560, 12, 420 } },
	forest = 0.18, trees = { "birch", "spruce" },
	sky = { clock = 18.05, clouds = 0.42, density = 0.45, haze = 1.6, tint = { 255, 222, 188 } }, weather = { "clear", "clear", "storm", "fog" },
}
M.Desert = {
	name = "Polygon-9", sub = "Desert military testing grounds", biome = "desert", seed = 89, amp = 120, freq = 1 / 1600, detail = 12, dunes = true, sea = -240,
	bases = bases(30, 30, 260, -260),
	zones = { { id = "A", name = "Ground Zero", x = -1150, z = 640, kind = "testsite", size = 300 }, { id = "B", name = "Launch Complex", x = 1150, z = 760, kind = "silo", size = 280 }, { id = "C", name = "Target Town", x = 0, z = 0, kind = "village", size = 330 }, { id = "D", name = "Tracking Station", x = 1250, z = -760, kind = "radar", size = 220 }, { id = "E", name = "Pumping Station", x = -1250, z = -740, kind = "depot", size = 250 } },
	forest = 0.05, trees = { "shrub" },
	sky = { clock = 13.2, clouds = 0.16, density = 0.25, haze = 2.0, tint = { 255, 240, 214 } }, weather = { "clear", "dust", "clear", "sandstorm" },
}
M.Coast = {
	name = "Morskoy Port", sub = "Coastal military installation", biome = "temperate", seed = 97, amp = 130, freq = 1 / 1500, detail = 10, lift = 62, sea = 0, coast = { x = 1100, slope = 0.085, wobble = 520 },
	bases = bases(30, 30, -1500, -1500),
	zones = { { id = "A", name = "Naval Barracks", x = -500, z = 1080, kind = "garrison", size = 300, y = 24 }, { id = "B", name = "Harbour", x = 900, z = 380, kind = "harbour", size = 340, y = 9 }, { id = "C", name = "Fishing Village", x = -100, z = 0, kind = "village", size = 300, y = 26 }, { id = "D", name = "Lighthouse Point", x = 1000, z = -840, kind = "lighthouse", size = 220, y = 34 }, { id = "E", name = "Coastal Battery", x = -900, z = -940, kind = "outpost", size = 260 } },
	forest = 0.4, trees = { "spruce", "birch" },
	sky = { clock = 6.55, clouds = 0.5, density = 0.55, haze = 1.5, tint = { 255, 216, 196 } }, weather = { "clear", "rain", "storm", "fog" },
}
M.ORDER = { "Countryside", "Siberia", "City", "Mountains", "Airbase", "Desert", "Coast" }
for _, id in M.ORDER do
	M[id].id = id
end
return M
