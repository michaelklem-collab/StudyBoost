--!nonstrict
-- ISLAND BATTLE: two green islands with beaches, a channel with an islet between them, bridges high
-- and low, huts on stilts and a lookout on each hill.
local B = require(script.Parent.Parent.Blocks)
return function(K)
	local k = K.new()
	k:fill(0, 0, 0, 71, 0, 87, B.Bedrock):fill(0, 1, 0, 71, 1, 87, B.Sand):fill(0, 2, 0, 71, 2, 87, B.Water)
	-- beach with a ragged edge, grass behind it
	for x = 0, 71 do
		local e = 33 + math.floor(math.sin(x * 0.21) * 2 + math.sin(x * 0.5 + 1) * 1.4 + 0.5)
		if x > 3 and x < 68 then
			k:fill(x, 2, 0, x, 2, e, B.Sand)
			if x > 6 and x < 65 then
				k:fill(x, 2, 0, x, 2, e - 6, B.Grass)
			end
		end
	end
	-- the hill, with a path of stairs and a lookout on top
	k:mound(24, 10, 47, 25, 4, B.Grass, B.Dirt)
	k:stairs(35, 3, 10, 1, 4, 2, "Wood", B.Dirt):stairs(35, 3, 25, 3, 4, 2, "Wood", B.Dirt)
	k:stairs(24, 3, 17, 0, 4, 2, "Wood", B.Dirt):stairs(47, 3, 17, 2, 4, 2, "Wood", B.Dirt)
	k:tower(32, 14, 2, B.Plank, B.Log, 7)
	k:fill(31, 6, 13, 39, 6, 21, B.Grass):fill(33, 6, 15, 37, 6, 19, B.Plank)
	-- the summit is a tunnel below: a cave from beach to village
	k:cut(28, 3, 12, 29, 5, 23):fill(28, 6, 13, 29, 6, 22, B.Grass):cut(28, 3, 10, 29, 5, 12):cut(28, 3, 23, 29, 5, 25):put(27, 4, 17, B.Lamp)
	-- village
	k:house({ x = 9, z = 8, w = 11, d = 9, floors = 2, wall = B.Plank, trim = B.Log, floor = B.Plank, roof = B.Hay, doors = { "n", "s", "e" } })
	k:house({ x = 52, z = 8, w = 11, d = 9, floors = 2, wall = B.RedWall, trim = B.Log, floor = B.Plank, roof = B.Hay, doors = { "n", "s", "w" } })
	k:house({ x = 11, z = 21, w = 9, d = 8, floors = 1, wall = B.Cream, trim = B.Log, floor = B.Plank, roof = B.Hay, doors = { "n", "s" } })
	k:house({ x = 52, z = 20, w = 10, d = 9, floors = 1, wall = B.Teal, trim = B.Log, floor = B.Plank, roof = B.Hay, doors = { "n", "s" } })
	-- high bridges on piles
	for _, x in { 13, 56 } do
		k:bridge(x, 29, x + 2, 43, 6, B.Plank, B.Log):cut(x + 1, 7, 29, x + 1, 8, 29)
		for z = 32, 42, 5 do
			k:fill(x, 2, z, x, 5, z, B.Log):fill(x + 2, 2, z, x + 2, 5, z, B.Log)
		end
	end
	k:cut(12, 7, 27, 17, 9, 29):fill(12, 6, 27, 17, 6, 29, B.Plank):stairs(18, 3, 30, 2, 4, 1, "Wood", B.Log):fill(14, 6, 30, 14, 6, 30, B.Plank):cut(15, 7, 30, 15, 7, 30)
	k:cut(55, 7, 27, 60, 9, 29):fill(55, 6, 27, 60, 6, 29, B.Plank):stairs(53, 3, 30, 0, 4, 1, "Wood", B.Log):fill(57, 6, 30, 57, 6, 30, B.Plank):cut(56, 7, 30, 56, 7, 30)
	-- the islet with its ruined fort
	for z = 37, 43 do
		local r = math.floor(11.5 * math.sqrt(math.max(0, 1 - ((43.5 - z) / 7) ^ 2)))
		k:fill(36 - r, 2, z, 35 + r, 2, z, B.Sand)
	end
	k:fill(35, 2, 33, 36, 2, 38, B.Plank):fill(35, 2, 30, 36, 2, 33, B.Sand) -- the low bridge
	k:frame(31, 3, 39, 40, 5, 48, B.Sandstone):cut(34, 3, 39, 37, 5, 39):cut(31, 3, 42, 31, 5, 45):cut(40, 3, 42, 40, 5, 45):cut(33, 5, 39, 40, 5, 39)
	k:fill(32, 3, 40, 39, 3, 47, B.Sandstone):stairs(35, 3, 39, 1, 1, 2, "Stone"):stairs(31, 3, 43, 0, 1, 2, "Stone"):stairs(40, 3, 43, 2, 1, 2, "Stone")
	k:fill(33, 4, 41, 34, 5, 42, B.Sandstone):fill(35, 4, 43, 36, 8, 44, B.Clay):fill(34, 9, 42, 37, 9, 45, B.Neon)
	-- a wreck in the shallows
	k:fill(22, 2, 37, 26, 3, 39, B.Plank):fill(23, 4, 37, 26, 4, 37, B.Plank):fill(26, 4, 38, 26, 5, 39, B.Plank):cut(23, 3, 38, 25, 3, 38):fill(24, 4, 38, 24, 8, 38, B.Log):fill(22, 6, 38, 26, 7, 38, B.RedCloth)
	k:fill(46, 1, 36, 49, 3, 38, B.Sandstone):fill(47, 4, 37, 48, 4, 38, B.Sandstone) -- rocks
	k:fill(5, 2, 40, 7, 3, 42, B.Sandstone):fill(64, 2, 38, 67, 4, 40, B.Sandstone)
	-- palms, cover
	k:fill(43, 2, 33, 48, 2, 34, B.Sand):fill(23, 2, 32, 28, 2, 33, B.Sand)
	for _, p in { { 8, 28, 6 }, { 22, 30, 5 }, { 43, 30, 6 }, { 50, 32, 5 }, { 63, 29, 6 }, { 22, 7, 6 }, { 49, 6, 5 }, { 7, 20, 6 }, { 64, 17, 5 }, { 30, 41, 5 } } do
		k:palm(p[1], p[2], p[3])
	end
	k:crates(27, 28):crates(45, 28):crates(21, 18):crates(49, 13):wall(32, 28, 34, 28, 2, B.Hay):wall(37, 28, 39, 28, 2, B.Hay):wall(24, 32, 27, 32, 2, B.Sandstone):wall(44, 33, 47, 33, 2, B.Sandstone):wall(32, 6, 39, 6, 1, B.RedWall)
	for _, x in { 8, 12, 17, 26, 32, 38, 44, 50, 55, 61 } do
		k:spawn(x, 3)
	end
	for _, p in { { 21, 12 }, { 50, 18 }, { 36, 29 }, { 10, 31 }, { 62, 32 }, { 28, 18 }, { 34, 5 }, { 28, 42 }, { 58, 18 } } do
		k:any(p[1], p[2])
	end
	k.flag, k.point, k.middle, k.flank = { 36, 3, 8 }, { 36, 3, 27 }, { 34, 4, 43 }, { 14, 7, 38 }
	k.names = { A = "Red Beach", B = "East Bridge", C = "The Old Fort", D = "West Bridge", E = "Blue Beach" }
	return k:finish({ around = "sea", ground = B.Water, water = true })
end
