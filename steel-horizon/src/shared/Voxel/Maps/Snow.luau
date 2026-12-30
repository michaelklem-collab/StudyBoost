--!nonstrict
-- SNOW BASE: two bunkers joined by covered corridors along the edges; between them a frozen lake with
-- a listening station. The corridors are for close fights, the lake for long ones.
local B = require(script.Parent.Parent.Blocks)
return function(K)
	local k = K.new()
	k:ground(B.Snow, B.Dirt)
	k:fill(30, 2, 0, 41, 2, 24, B.Pave)
	-- the bunker
	k:house({ x = 16, z = 9, w = 16, d = 12, floors = 2, wall = B.Concrete, trim = B.Dark, floor = B.Pave, roof = B.Snow, win = B.Glass, doors = { "n", "s", "e", "w" }, stair = "Steel" })
	k:house({ x = 40, z = 9, w = 16, d = 12, floors = 2, wall = B.Concrete, trim = B.Dark, floor = B.Pave, roof = B.Snow, win = B.Glass, doors = { "n", "s", "e", "w" }, stair = "Steel" })
	k:fill(32, 10, 12, 39, 10, 17, B.Metal):cut(31, 11, 13, 32, 13, 16):cut(39, 11, 13, 40, 13, 16):fill(32, 11, 12, 39, 11, 12, B.Hazard):fill(32, 11, 17, 39, 11, 17, B.Hazard):cut(35, 11, 17, 36, 11, 17)
	k:fill(20, 11, 12, 22, 12, 13, B.Metal):fill(48, 11, 16, 50, 12, 17, B.Metal)
	-- covered corridors
	for _, x in { 3, 63 } do
		k:fill(x, 2, 12, x + 5, 2, 43, B.Metal)
		k:fill(x, 3, 12, x, 6, 43, B.Metal):fill(x + 5, 3, 12, x + 5, 6, 43, B.Metal):fill(x, 7, 12, x + 5, 7, 43, B.Snow)
		k:cut(x + 1, 3, 12, x + 4, 6, 43)
		for z = 14, 42, 5 do
			k:fill(x, 4, z, x, 5, z + 1, B.Ice):fill(x + 5, 4, z, x + 5, 5, z + 1, B.Ice):put(x + 2, 7, z, B.Lamp)
		end
		local side = if x == 3 then x + 5 else x
		k:cut(side, 3, 15, side, 5, 16):cut(side, 3, 28, side, 5, 29):cut(side, 3, 38, side, 5, 39)
		k:fill(x + 1, 3, 23, x + 2, 4, 23, B.Crate):fill(x + 3, 3, 33, x + 4, 4, 33, B.Crate):fill(x + 1, 3, 43, x + 1, 4, 43, B.Crate)
		-- up to the roof of the corridor
		local s = if x == 3 then 9 else 61
		k:stairs(s, 3, 18, 1, 5, 2, "Steel", B.Dark):cut(side, 8, 22, side, 9, 23)
	end
	-- barracks
	k:house({ x = 14, z = 25, w = 11, d = 9, floors = 2, wall = B.RedWall, trim = B.Snow, floor = B.Plank, roof = B.Snow, doors = { "s", "n", "e" } })
	k:house({ x = 47, z = 25, w = 11, d = 9, floors = 1, wall = B.Plank, trim = B.Log, floor = B.Plank, roof = B.Snow, doors = { "s", "n", "w" } })
	-- drifts, ice walls, pines
	k:mound(27, 25, 34, 31, 2, B.Snow, B.Snow):mound(38, 27, 44, 33, 3, B.Snow, B.Snow):mound(11, 36, 19, 43, 3, B.Snow, B.Snow):mound(53, 37, 60, 43, 2, B.Snow, B.Snow)
	k:wall(24, 22, 28, 22, 2, B.Ice, 2):wall(43, 23, 47, 23, 2, B.Ice, 2):wall(34, 25, 37, 25, 2, B.Ice)
	for _, p in { { 11, 6, 5 }, { 26, 5, 4 }, { 45, 5, 5 }, { 60, 7, 4 }, { 12, 23, 5 }, { 28, 35, 4 }, { 45, 35, 5 }, { 59, 34, 4 }, { 60, 25, 5 }, { 1, 30, 4 }, { 70, 20, 5 }, { 1, 8, 5 }, { 70, 38, 4 } } do
		k:pine(p[1], p[2], p[3])
	end
	-- the lake
	for z = 34, 43 do
		local r = math.floor(15.5 * math.sqrt(math.max(0, 1 - ((43.5 - z) / 10.5) ^ 2)))
		k:fill(36 - r, 2, z, 35 + r, 2, z, B.Ice)
	end
	k:fill(24, 3, 41, 25, 4, 42, B.Ice):fill(47, 3, 39, 48, 5, 40, B.Ice):fill(29, 3, 37, 30, 3, 38, B.Ice):fill(42, 3, 42, 43, 3, 43, B.Ice):crates(38, 36)
	-- the listening station
	k:fill(31, 3, 39, 40, 3, 48, B.Dark):stairs(34, 3, 38, 1, 1, 4, "Steel"):stairs(30, 3, 42, 0, 1, 4, "Steel"):stairs(41, 3, 42, 2, 1, 4, "Steel")
	for _, p in { { 32, 40 }, { 39, 40 } } do
		k:fill(p[1], 4, p[2], p[1], 7, p[2], B.Metal)
	end
	k:fill(32, 8, 40, 39, 8, 47, B.Metal):frame(32, 9, 40, 39, 9, 47, B.Hazard):cut(35, 9, 40, 36, 9, 40)
	k:stairs(33, 4, 40, 0, 4, 1, "Steel", B.Dark):cut(34, 8, 40, 36, 8, 40):fill(37, 8, 40, 37, 8, 40, B.Metal)
	k:fill(35, 9, 43, 36, 14, 44, B.Metal):fill(33, 15, 43, 38, 15, 44, B.Cream):fill(34, 16, 43, 37, 16, 44, B.Cream):put(35, 17, 43, B.RedNeon)
	k:crates(16, 4):crates(50, 4):wall(33, 6, 38, 6, 2, B.RedWall, 2)
	for _, x in { 5, 9, 21, 24, 32, 34, 37, 42, 53, 65 } do
		k:spawn(x, 2)
	end
	for _, p in { { 36, 23 }, { 5, 26 }, { 65, 36 }, { 10, 33 }, { 30, 33 }, { 50, 38 }, { 36, 8 }, { 58, 22 }, { 26, 23 } } do
		k:any(p[1], p[2])
	end
	k.flag, k.point, k.middle, k.flank = { 36, 3, 4 }, { 36, 3, 23 }, { 34, 4, 42 }, { 10, 3, 34 }
	k.names = { A = "Red Bunker", B = "East Ridge", C = "Listening Station", D = "West Ridge", E = "Blue Bunker" }
	return k:finish({ around = "ice", ground = B.Snow })
end
