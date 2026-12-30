--!nonstrict
-- DESERT FORTRESS: two sandstone fortresses with walls to walk on, watchtowers at the corners and a
-- stepped temple between them that has a tunnel through its foot.
local B = require(script.Parent.Parent.Blocks)
return function(K)
	local k = K.new()
	k:ground(B.Sand, B.Sand)
	-- camp
	for _, x in { 10, 30, 52 } do
		k:fill(x, 3, 2, x + 7, 3, 2, B.Plank):fill(x, 3, 6, x, 5, 6, B.Log):fill(x + 7, 3, 6, x + 7, 5, 6, B.Log):fill(x, 3, 2, x, 5, 2, B.Log):fill(x + 7, 3, 2, x + 7, 5, 2, B.Log)
		k:fill(x, 6, 2, x + 7, 6, 6, B.RedCloth)
	end
	-- the fortress wall: three blocks thick, six high, a walkway with battlements
	k:fill(0, 3, 21, 71, 8, 23, B.Sandstone):fill(0, 8, 21, 71, 8, 23, B.Clay)
	k:fill(0, 9, 23, 71, 9, 23, B.Sandstone):fill(0, 9, 21, 71, 9, 21, B.Clay)
	for x = 2, 69, 3 do
		k:cut(x, 9, 23, x, 9, 23)
	end
	for x = 1, 70, 7 do
		k:cut(x, 9, 21, x + 4, 9, 21)
	end
	for x = 4, 68, 8 do -- arrow slits at the height of a man
		k:cut(x, 4, 21, x, 5, 23)
	end
	-- the gate, two breaches
	k:cut(33, 3, 21, 38, 6, 23):fill(32, 3, 20, 32, 9, 24, B.Clay):fill(39, 3, 20, 39, 9, 24, B.Clay):put(32, 10, 22, B.RedNeon):put(39, 10, 22, B.RedNeon)
	k:cut(14, 3, 21, 16, 6, 23):cut(55, 3, 21, 57, 6, 23):cut(15, 7, 21, 15, 7, 23)
	k:put(13, 3, 24, B.Sandstone):put(17, 3, 24, B.Sandstone):put(16, 3, 25, B.Clay):put(54, 3, 24, B.Sandstone):put(58, 3, 25, B.Clay)
	-- ways up on the wall
	k:stairs(22, 3, 15, 1, 6, 2, "Stone", B.Sandstone):stairs(48, 3, 15, 1, 6, 2, "Stone", B.Sandstone)
	k:cut(22, 9, 21, 23, 9, 21):cut(48, 9, 21, 49, 9, 21)
	-- corner towers
	k:tower(2, 18, 3, B.Sandstone, B.Clay):tower(63, 18, 3, B.Sandstone, B.Clay)
	k:cut(8, 9, 21, 9, 10, 22):cut(62, 9, 21, 63, 10, 22)
	for _, x in { 5, 66 } do
		k:fill(x, 15, 21, x, 20, 21, B.Log):fill(x + 1, 19, 21, x + 2, 20, 21, B.RedCloth)
	end
	-- barracks inside the walls
	k:house({ x = 11, z = 9, w = 9, d = 9, floors = 2, wall = B.Clay, trim = B.Sandstone, floor = B.Plank, win = 0, doors = { "n", "s" }, stair = "Stone" })
	k:house({ x = 52, z = 9, w = 9, d = 9, floors = 2, wall = B.Clay, trim = B.Sandstone, floor = B.Plank, win = 0, doors = { "n", "s" }, stair = "Stone" })
	k:fill(34, 3, 12, 37, 3, 15, B.Sandstone):fill(35, 3, 13, 36, 3, 14, B.Water) -- a well
	k:fill(34, 4, 12, 34, 5, 12, B.Log):fill(37, 4, 15, 37, 5, 15, B.Log):fill(34, 6, 12, 37, 6, 15, B.Plank)
	k:crates(27, 12):crates(43, 13):crates(6, 12):fill(64, 3, 11, 66, 4, 12, B.Hay)
	-- dunes and ruins before the wall
	k:mound(3, 27, 13, 36, 3, B.Sand, B.Sand):mound(58, 28, 69, 38, 3, B.Sand, B.Sand):mound(24, 25, 30, 30, 2, B.Sand, B.Sand)
	k:frame(44, 3, 28, 52, 6, 36, B.Sandstone):cut(47, 3, 28, 49, 5, 28):cut(47, 3, 36, 48, 5, 36):cut(44, 3, 31, 44, 5, 33):cut(52, 5, 30, 52, 6, 36):cut(48, 6, 28, 52, 6, 28):cut(46, 6, 36, 52, 6, 36)
	k:fill(47, 3, 32, 48, 3, 33, B.Clay)
	for _, p in { { 16, 30, 4 }, { 20, 34, 2 }, { 20, 28, 5 }, { 55, 27, 3 }, { 33, 28, 2 }, { 39, 28, 4 } } do -- columns
		k:fill(p[1], 3, p[2], p[1], 2 + p[3], p[2], B.Sandstone):put(p[1], 3, p[2], B.Clay)
	end
	for _, p in { { 28, 34, 3 }, { 12, 40, 4 }, { 66, 26, 3 }, { 56, 40, 3 }, { 41, 25, 2 }, { 1, 38, 3 } } do
		k:fill(p[1], 3, p[2], p[1], 2 + p[3], p[2], B.Cactus):put(p[1] + 1, 4, p[2], B.Cactus)
	end
	k:palm(31, 9, 6):palm(41, 9, 5):palm(24, 38, 6)
	-- the temple
	for i = 0, 2 do
		k:fill(25 + i * 3, 3 + i * 2, 33 + i * 3, 46 - i * 3, 4 + i * 2, 54 - i * 3, if i % 2 == 0 then B.Sandstone else B.Clay)
		k:frame(25 + i * 3, 4 + i * 2, 33 + i * 3, 46 - i * 3, 4 + i * 2, 54 - i * 3, if i % 2 == 0 then B.Clay else B.Sandstone)
	end
	k:stairs(34, 3, 32, 1, 2, 4, "Stone", B.Clay):stairs(34, 5, 35, 1, 2, 4, "Stone", B.Clay):stairs(34, 7, 38, 1, 2, 4, "Stone", B.Clay)
	k:cut(34, 5, 33, 37, 7, 34)
	k:stairs(24, 3, 42, 0, 2, 4, "Stone", B.Clay):stairs(27, 5, 42, 0, 2, 4, "Stone", B.Clay):stairs(47, 3, 42, 2, 2, 4, "Stone", B.Clay):stairs(44, 5, 42, 2, 2, 4, "Stone", B.Clay)
	k:cut(25, 3, 37, 46, 4, 38):fill(25, 5, 37, 33, 5, 38, B.Clay):fill(38, 5, 37, 46, 5, 38, B.Clay) -- the tunnel
	k:put(30, 4, 36, B.Lamp):put(41, 4, 36, B.Lamp)
	for _, x in { 32, 39 } do
		k:fill(x, 9, 40, x, 12, 40, B.Clay)
	end
	k:fill(32, 13, 40, 39, 13, 47, B.Sandstone):fill(35, 13, 43, 36, 14, 44, B.Neon)
	for _, x in { 5, 12, 15, 25, 33, 37, 45, 54, 58, 67 } do
		k:spawn(x, 4)
	end
	for _, p in { { 21, 10 }, { 50, 12 }, { 36, 18 }, { 20, 31 }, { 40, 27 }, { 60, 25 }, { 16, 41 }, { 53, 41 }, { 4, 25 } } do
		k:any(p[1], p[2])
	end
	k.flag, k.point, k.middle, k.flank = { 36, 3, 9 }, { 36, 3, 26 }, { 34, 9, 42 }, { 15, 3, 38 }
	k.names = { A = "Red Gate", B = "East Dunes", C = "The Temple", D = "West Dunes", E = "Blue Gate" }
	return k:finish({ around = "dunes", ground = B.Sand })
end
