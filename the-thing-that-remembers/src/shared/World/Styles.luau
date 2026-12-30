-- How the rooms of each kind look, and what stands in them by itself.
-- wall: upper colour, low: the painted band below it. lamp: {colour, range, power}
local M = Enum.Material
local FLU = { 0xdfeee6, 30, 1.05 }
local S = {
	home = { wall = 0x8c7f6a, low = 0x6a5a48, wm = M.SmoothPlastic, floor = 0x5c4330, fm = M.WoodPlanks, ceil = 0x8f897b, cm = M.SmoothPlastic, high = 10.5, lamp = { 0xffc98a, 26, 0.85 } },
	forest = { sky = true, floor = 0x232a20, fm = M.Grass, decor = { spruce = 0.2, rock = 0.03 } },
	yard = { sky = true, floor = 0x3a3d3b, fm = M.Asphalt, decor = { crates = 2, barrel = 2, rock = 1 } },
	concrete = { wall = 0x6d716c, low = 0x4b5a52, wm = M.Concrete, floor = 0x4c4f4d, fm = M.Concrete, ceil = 0x555955, cm = M.Concrete, high = 12, lamp = FLU, decor = { pipes = 3, vent = 1, sign = 0 } },
	hall = { wall = 0xa3a38f, low = 0x52665c, wm = M.Concrete, floor = 0x6b6d62, fm = M.Marble, ceil = 0x85867a, cm = M.Concrete, high = 11, lamp = FLU, decor = { vent = 1, pipes = 2, board = 1, clock = 1 } },
	office = { wall = 0xa19b83, low = 0x6b6148, wm = M.SmoothPlastic, floor = 0x4d4a3e, fm = M.Carpet, ceil = 0x8b897c, cm = M.Plaster, high = 11, lamp = FLU, decor = { desk = 2, cabinet = 2, shelf = 2, chair = 2, plant = 1, board = 1, clock = 1 } },
	canteen = { wall = 0xa39d86, low = 0x7b5a3a, wm = M.CeramicTiles, floor = 0x6f6b5c, fm = M.CeramicTiles, ceil = 0x8b897c, cm = M.Plaster, high = 12, lamp = FLU, decor = { vending = 2, kitchen = 1, chair = 6, clock = 1 } },
	quarters = { wall = 0x8f8a78, low = 0x5a5448, wm = M.SmoothPlastic, floor = 0x4a4137, fm = M.WoodPlanks, ceil = 0x85806f, cm = M.Plaster, high = 10.5, lamp = { 0xffd6a0, 24, 0.8 }, decor = { bed = 1, locker = 1, sideboard = 1, photo = 2, chair = 1, lampstand = 1 } },
	medical = { wall = 0xb3bbb0, low = 0x6f8f82, wm = M.CeramicTiles, floor = 0x8b9189, fm = M.CeramicTiles, ceil = 0x9aa098, cm = M.Plaster, high = 11.5, lamp = { 0xd8f4ea, 30, 1.1 }, decor = { gurney = 2, medcart = 1, drip = 2, sink = 1, cabinet = 2, curtain = 1, clock = 1 } },
	lab = { wall = 0x8d9794, low = 0x3f5256, wm = M.Metal, floor = 0x565d5c, fm = M.Concrete, ceil = 0x4f5655, cm = M.Metal, high = 14, lamp = { 0xcfe6ff, 34, 1 }, decor = { console = 1, rack = 2, medcart = 1, pipes = 2 } },
	security = { wall = 0x656a66, low = 0x3b4245, wm = M.Concrete, floor = 0x3f4342, fm = M.Rubber, ceil = 0x4a4e4c, cm = M.Metal, high = 11, lamp = { 0xffe9c4, 28, 0.9 }, decor = { locker = 2, desk = 1, cabinet = 2, board = 1, camera = 1, chair = 1, clock = 1 } },
	tunnel = { wall = 0x4e4a43, low = 0x3f3c37, wm = M.Slate, floor = 0x3d3a35, fm = M.Pebble, ceil = 0x3c3934, cm = M.Slate, high = 14, lamp = { 0xffc070, 30, 0.9 }, decor = { pipes = 5, barrel = 2, crates = 2 } },
	archive = { wall = 0x5f5b50, low = 0x47443c, wm = M.Concrete, floor = 0x45423a, fm = M.Concrete, ceil = 0x3f3d37, cm = M.Concrete, high = 13, lamp = { 0xffdca8, 28, 0.85 }, decor = {} },
	dream = { wall = 0xd9d9d2, low = 0xcfcfc8, wm = M.SmoothPlastic, floor = 0xb5b5ac, fm = M.Marble, ceil = 0xd2d2ca, cm = M.SmoothPlastic, high = 11, lamp = { 0xf4f6ee, 30, 1.15 } },
	black = { wall = 0x0a0a0c, low = 0x0a0a0c, wm = M.SmoothPlastic, floor = 0x17181b, fm = M.Glass, ceil = 0x040405, cm = M.SmoothPlastic, high = 24, lamp = { 0xe8eef4, 40, 1.1 } },
	lift = { wall = 0x6a6f6b, low = 0x555b58, wm = M.DiamondPlate, floor = 0x3d4140, fm = M.DiamondPlate, ceil = 0x4c514f, cm = M.Metal, high = 10, lamp = { 0xffe2b0, 18, 1 } },
}
return S
