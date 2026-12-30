--!nonstrict
-- CITY WARFARE: two avenues, three rows of houses, flat roofs joined by footbridges, a square with a
-- monument in the middle. Open streets for long shots, alleys and rooms for short ones.
local B = require(script.Parent.Parent.Blocks)
return function(K)
	local k = K.new()
	k:ground(B.Pave, B.Dirt)
	-- streets
	for _, x in { 22, 44 } do
		k:fill(x, 2, 0, x + 5, 2, 43, B.Road)
		for z = 1, 43, 4 do
			k:fill(x + (if x == 22 then 3 else 2), 2, z, x + (if x == 22 then 3 else 2), 2, z + 1, B.Line)
		end
	end
	k:fill(0, 2, 19, 71, 2, 21, B.Road):fill(0, 2, 37, 71, 2, 43, B.Road)
	for x = 1, 70, 4 do
		k:fill(x, 2, 40, x + 1, 2, 40, B.Line)
	end
	for _, x in { 22, 44 } do -- crossings
		for i = 0, 5, 2 do
			k:fill(x + i, 2, 35, x + i, 2, 36, B.Line)
		end
	end
	-- the start: a small park behind a wall
	k:fill(29, 2, 0, 42, 2, 7, B.Grass):fill(4, 2, 0, 18, 2, 7, B.Grass):fill(53, 2, 0, 67, 2, 7, B.Grass)
	k:tree(6, 3, 4):tree(15, 5, 3):tree(56, 4, 3):tree(66, 3, 4):tree(31, 6, 3):tree(40, 6, 3)
	k:wall(8, 8, 13, 8, 2, B.RedWall, 2):wall(58, 8, 63, 8, 2, B.RedWall, 2):wall(32, 8, 39, 8, 1, B.RedWall)
	k:lamp(20, 6):lamp(51, 6)
	-- first row
	k:house({ x = 4, z = 9, w = 15, d = 10, floors = 2, wall = B.Brick, trim = B.Cream, doors = { "n", "s", "e" } })
	k:house({ x = 29, z = 10, w = 14, d = 9, floors = 3, wall = B.Teal, trim = B.Cream, doors = { "n", "s" } })
	k:house({ x = 53, z = 9, w = 15, d = 10, floors = 2, wall = B.Cream, trim = B.Brick, doors = { "n", "s", "w" } })
	-- second row
	k:house({ x = 3, z = 23, w = 17, d = 12, floors = 3, wall = B.Purple, trim = B.Cream, doors = { "n", "s", "e" } })
	k:house({ x = 30, z = 24, w = 12, d = 10, floors = 2, wall = B.Concrete, trim = B.Dark, doors = { "n", "s", "e", "w" } })
	k:house({ x = 53, z = 23, w = 16, d = 12, floors = 2, wall = B.Brick, trim = B.Dark, doors = { "n", "s", "w" } })
	-- footbridges from roof to roof; the ends open the low walls
	k:bridge(19, 13, 28, 15, 10, B.Metal, B.Hazard):cut(18, 11, 14, 19, 12, 14):cut(28, 11, 14, 30, 13, 14)
	k:bridge(43, 13, 52, 15, 10, B.Metal, B.Hazard):cut(41, 11, 14, 43, 13, 14):cut(52, 11, 14, 53, 12, 14)
	k:bridge(42, 27, 52, 29, 10, B.Plank, B.Dark):cut(41, 11, 28, 42, 12, 28):cut(52, 11, 28, 53, 12, 28)
	k:bridge(20, 27, 29, 29, 10, B.Plank, B.Dark):cut(18, 11, 28, 20, 13, 28):cut(29, 11, 28, 30, 12, 28)
	-- roofs
	k:fill(57, 11, 26, 60, 11, 27, B.Metal):fill(8, 11, 12, 10, 12, 13, B.Metal):fill(63, 11, 30, 64, 12, 31, B.Rust):crates(34, 28, 11)
	k:fill(14, 15, 30, 16, 16, 31, B.Metal):put(6, 15, 25, B.Neon):fill(33, 15, 12, 38, 15, 12, B.Concrete)
	-- shop signs and awnings
	k:fill(6, 6, 8, 16, 6, 8, B.RedCloth):fill(55, 6, 8, 65, 6, 8, B.RedCloth):fill(54, 6, 35, 66, 6, 35, B.RedCloth):fill(31, 7, 9, 40, 7, 9, B.RedNeon)
	-- cars, a bus, barriers
	k:car(23, 11, "z", B.Neon):car(46, 23, "z", B.Hazard):car(24, 30, "z", B.RedWall):car(5, 41, "x", B.Teal):car(56, 41, "x", B.Purple):car(47, 6, "z", B.Cream)
	k:fill(44, 3, 32, 45, 5, 38, B.RedWall):fill(44, 4, 33, 45, 4, 37, B.Glass)
	k:wall(23, 20, 26, 20, 2, B.Concrete):wall(45, 18, 48, 18, 2, B.Concrete):wall(17, 37, 20, 37, 2, B.Concrete, 2):wall(62, 37, 66, 37, 2, B.Concrete, 2)
	k:wall(0, 27, 1, 27, 2, B.Crate):crates(1, 20):crates(68, 20):crates(48, 40):crates(20, 41)
	k:lamp(29, 22):lamp(43, 36):lamp(21, 36):lamp(29, 36):lamp(51, 22)
	-- the square: a stepped monument that can be climbed from every side
	k:fill(29, 2, 37, 42, 2, 50, B.Pave)
	k:fill(31, 3, 39, 40, 3, 48, B.Concrete):fill(33, 4, 41, 38, 4, 46, B.Cream)
	k:stairs(35, 3, 38, 1, 1, 2, "Stone"):stairs(30, 3, 43, 0, 1, 2, "Stone"):stairs(41, 3, 43, 2, 1, 2, "Stone")
	k:fill(35, 5, 43, 36, 10, 44, B.Dark):fill(34, 11, 42, 37, 11, 45, B.Neon)
	k:put(31, 4, 39, B.Lamp):put(40, 4, 39, B.Lamp)
	for _, x in { 7, 11, 24, 26, 33, 38, 46, 48, 61, 65 } do
		k:spawn(x, 1)
	end
	for _, p in { { 34, 21 }, { 11, 21 }, { 60, 21 }, { 24, 39 }, { 4, 41 }, { 66, 39 }, { 36, 3 }, { 21, 25 }, { 51, 32 } } do
		k:any(p[1], p[2])
	end
	k.flag, k.point, k.middle, k.flank = { 36, 3, 6 }, { 36, 3, 22 }, { 34, 5, 42 }, { 12, 3, 38 }
	k.names = { A = "Red Market", B = "East Avenue", C = "The Monument", D = "West Avenue", E = "Blue Market" }
	return k:finish({ around = "city", ground = B.Road })
end
