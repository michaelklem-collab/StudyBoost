--!nonstrict
-- INDUSTRIAL WARZONE: a steelworks. Containers and tanks outside, a hall with a gallery in the
-- middle, and walkways overhead that lead from one side to the other.
local B = require(script.Parent.Parent.Blocks)
return function(K)
	local k = K.new()
	k:ground(B.Concrete, B.Dirt)
	k:fill(0, 2, 20, 71, 2, 22, B.Road):fill(33, 2, 0, 38, 2, 43, B.Road)
	for z = 1, 30, 4 do
		k:fill(35, 2, z, 36, 2, z + 1, B.Line)
	end
	-- offices and store
	k:house({ x = 5, z = 8, w = 13, d = 10, floors = 2, wall = B.Dark, trim = B.Hazard, floor = B.Concrete, roof = B.Metal, doors = { "n", "s", "e" }, stair = "Steel" })
	k:house({ x = 52, z = 8, w = 15, d = 11, floors = 3, wall = B.Rust, trim = B.Dark, floor = B.Metal, roof = B.Metal, doors = { "n", "s", "w" }, stair = "Steel" })
	-- containers
	k:container(21, 9, "x", B.RedWall):container(21, 9, "x", B.Teal, 6):container(22, 14, "z", B.Hazard):container(42, 8, "z", B.Teal):container(45, 14, "x", B.RedWall):container(27, 13, "z", B.Rust):container(41, 15, "z", B.Purple)
	k:fill(21, 3, 12, 21, 3, 12, B.Crate):fill(20, 3, 12, 20, 4, 12, B.Crate):fill(20, 3, 11, 20, 5, 11, B.Crate)
	-- tanks
	k:tank(9, 28, 4, 8, B.Metal, B.Rust):tank(18, 26, 3, 6, B.Cream, B.Metal):tank(62, 29, 4, 9, B.Metal, B.Rust):tank(52, 26, 3, 5, B.Hazard, B.Metal)
	k:fill(13, 5, 28, 15, 5, 28, B.Rust):fill(55, 5, 28, 58, 5, 28, B.Rust)
	-- chimneys
	for _, p in { { 3, 21, 18 }, { 67, 23, 20 } } do
		k:fill(p[1], 3, p[2], p[1] + 1, p[3], p[2] + 1, B.Brick):fill(p[1], p[3] - 1, p[2], p[1] + 1, p[3] - 1, p[2] + 1, B.Cream):fill(p[1], p[3] - 3, p[2], p[1] + 1, p[3] - 3, p[2] + 1, B.Cream)
	end
	-- the hall: x 22..49, z 31..56, open at the ends, a gallery round the inside
	k:fill(22, 2, 31, 49, 2, 56, B.Pave)
	k:frame(22, 3, 31, 49, 14, 56, B.Rust):fill(22, 14, 31, 49, 14, 56, B.Metal):cut(23, 3, 32, 48, 13, 55)
	k:cut(33, 3, 31, 38, 7, 31):fill(32, 8, 31, 39, 8, 31, B.Hazard):cut(25, 3, 31, 26, 5, 31):cut(45, 3, 31, 46, 5, 31)
	k:cut(22, 3, 36, 22, 6, 39):cut(49, 3, 36, 49, 6, 39)
	for x = 24, 46, 4 do
		k:fill(x, 10, 31, x + 1, 12, 31, B.Glass)
	end
	for z = 34, 43, 4 do
		k:fill(22, 10, z, 22, 12, z + 1, B.Glass):fill(49, 10, z, 49, 12, z + 1, B.Glass)
	end
	for _, z in { 35, 42 } do -- openings in the roof
		k:cut(28, 14, z, 43, 14, z + 1)
	end
	k:fill(23, 8, 32, 48, 8, 34, B.Metal):fill(23, 8, 32, 25, 8, 43, B.Metal):fill(46, 8, 32, 48, 8, 43, B.Metal)
	k:fill(26, 9, 34, 45, 9, 34, B.Hazard):fill(25, 9, 35, 25, 9, 43, B.Hazard):fill(46, 9, 35, 46, 9, 43, B.Hazard):cut(35, 9, 34, 36, 9, 34):cut(25, 9, 40, 25, 9, 41):cut(46, 9, 42, 46, 9, 43)
	k:stairs(28, 3, 32, 0, 5, 2, "Steel", B.Dark):cut(29, 8, 32, 32, 8, 33):cut(28, 9, 34, 33, 9, 34):cut(33, 9, 32, 33, 9, 33)
	k:stairs(24, 3, 38, 3, 5, 2, "Steel", B.Dark):cut(24, 8, 35, 25, 8, 37)
	-- machines
	k:fill(29, 3, 37, 32, 5, 40, B.Metal):fill(30, 6, 38, 31, 7, 39, B.Rust):put(29, 5, 38, B.Neon):fill(40, 3, 37, 43, 4, 39, B.Dark):fill(41, 5, 38, 42, 6, 38, B.Hazard)
	k:fill(33, 3, 42, 38, 3, 45, B.Hazard):fill(34, 3, 43, 37, 3, 44, B.Metal)
	k:fill(35, 13, 38, 36, 13, 49, B.Hazard):fill(35, 10, 43, 35, 12, 43, B.Dark) -- the crane
	-- walkways outside, from the store to the hall
	k:bridge(49, 32, 58, 34, 10, B.Metal, B.Hazard):cut(48, 9, 33, 49, 12, 33)
	k:stairs(47, 9, 33, 0, 2, 1, "Steel", B.Metal)
	k:bridge(56, 19, 58, 34, 10, B.Metal, B.Hazard):cut(57, 11, 18, 57, 13, 19):cut(56, 11, 33, 56, 12, 33):cut(57, 11, 34, 57, 11, 34)
	k:fill(57, 3, 34, 57, 9, 34, B.Dark):fill(56, 3, 27, 56, 9, 27, B.Dark)
	k:bridge(13, 19, 15, 33, 10, B.Metal, B.Hazard):cut(14, 11, 18, 14, 12, 19):bridge(15, 32, 22, 34, 10, B.Metal, B.Hazard):cut(15, 11, 33, 15, 12, 33):cut(14, 11, 32, 14, 12, 33):cut(22, 9, 33, 23, 12, 33):fill(14, 3, 33, 14, 9, 33, B.Dark)
	k:stairs(24, 9, 33, 2, 2, 1, "Steel", B.Metal)
	-- cover in the yard
	k:crates(28, 24):crates(42, 25):wall(31, 27, 33, 27, 2, B.Hazard):wall(39, 27, 41, 27, 2, B.Hazard):crates(4, 36):crates(66, 38):wall(12, 38, 16, 38, 2, B.Concrete, 2):wall(56, 39, 60, 39, 2, B.Concrete, 2):container(3, 40, "z", B.Rust):container(17, 41, "x", B.Hazard)
	k:lamp(20, 19):lamp(50, 20):lamp(30, 21):lamp(41, 21)
	k:wall(28, 5, 32, 5, 2, B.RedWall, 2):wall(39, 5, 43, 5, 2, B.RedWall, 2)
	for _, x in { 4, 8, 14, 22, 30, 36, 44, 50, 56, 66 } do
		k:spawn(x, 2)
	end
	for _, p in { { 36, 18 }, { 35, 28 }, { 24, 24 }, { 47, 23 }, { 5, 34 }, { 60, 37 }, { 34, 36 }, { 20, 7 }, { 12, 41 } } do
		k:any(p[1], p[2])
	end
	k.flag, k.point, k.middle, k.flank = { 36, 3, 6 }, { 36, 3, 23 }, { 34, 4, 43 }, { 14, 3, 40 }
	k.names = { A = "Red Yard", B = "East Tanks", C = "Rolling Hall", D = "West Tanks", E = "Blue Yard" }
	return k:finish({ around = "works", ground = B.Concrete })
end
