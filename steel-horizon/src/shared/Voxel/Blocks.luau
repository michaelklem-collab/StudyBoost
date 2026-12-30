--!strict
-- Every kind of block. Hp is how much damage it takes, 0 means it never breaks. Look says how the
-- shades of a kind are spread, so that big walls still read as blocks.
export type Block = { Id: number, Name: string, Hp: number, Colors: { Color3 }, Look: string, Mat: Enum.Material, Sound: string, Clear: number, Solid: boolean, Dir: number?, Red: number?, }
local rgb = Color3.fromRGB
local M = Enum.Material
local B: any = { LIST = {} }
local function add(name: string, hp: number, look: string, mat: Enum.Material, sound: string, colors: { Color3 }, more: any?)
	local b: any = { Id = #B.LIST + 1, Name = name, Hp = hp, Look = look, Mat = mat, Sound = sound, Colors = colors, Clear = 0, Solid = true }
	for k, v in more or {} do
		b[k] = v
	end
	table.insert(B.LIST, b)
	B[name] = b.Id
end
local P = M.SmoothPlastic
-- ground
add("Bedrock", 0, "patch", P, "stone", { rgb(74, 76, 88), rgb(66, 68, 80) })
add("Dirt", 70, "patch", P, "dirt", { rgb(142, 98, 66), rgb(130, 88, 58) })
add("Grass", 70, "patch", P, "dirt", { rgb(108, 186, 82), rgb(98, 174, 74), rgb(120, 196, 90) })
add("Sand", 55, "patch", P, "dirt", { rgb(240, 212, 148), rgb(232, 202, 136), rgb(246, 220, 160) })
add("Snow", 45, "patch", P, "dirt", { rgb(244, 249, 255), rgb(232, 241, 252), rgb(250, 253, 255) })
add("Road", 150, "patch", P, "stone", { rgb(84, 90, 104), rgb(78, 84, 98) })
add("Pave", 130, "check", P, "stone", { rgb(198, 200, 206), rgb(184, 187, 196) })
add("Line", 150, "plain", P, "stone", { rgb(250, 236, 170) })
-- walls
add("Brick", 150, "rows", P, "stone", { rgb(204, 98, 76), rgb(188, 84, 66) })
add("Cream", 140, "rows", P, "stone", { rgb(246, 226, 188), rgb(236, 212, 170) })
add("Teal", 140, "rows", P, "stone", { rgb(86, 188, 184), rgb(74, 172, 170) })
add("Purple", 140, "rows", P, "stone", { rgb(150, 122, 214), rgb(136, 108, 200) })
add("Concrete", 220, "rows", P, "stone", { rgb(168, 176, 190), rgb(156, 164, 180) })
add("Dark", 220, "rows", P, "stone", { rgb(76, 84, 104), rgb(68, 76, 96) })
add("Sandstone", 170, "rows", P, "stone", { rgb(222, 178, 112), rgb(210, 164, 98), rgb(230, 188, 124) })
add("Clay", 150, "rows", P, "stone", { rgb(206, 124, 78), rgb(192, 110, 66) })
add("Ice", 80, "patch", M.Glass, "glass", { rgb(150, 216, 248), rgb(130, 200, 240) })
add("Metal", 420, "rows", M.Metal, "metal", { rgb(142, 156, 178), rgb(128, 142, 166) })
add("Rust", 320, "rows", M.Metal, "metal", { rgb(196, 112, 62), rgb(178, 98, 54) })
add("Hazard", 320, "stripe", P, "metal", { rgb(255, 204, 48), rgb(48, 50, 60) })
-- wood and plants
add("Plank", 90, "rows", P, "wood", { rgb(196, 142, 84), rgb(180, 126, 72) })
add("Log", 130, "plain", P, "wood", { rgb(122, 84, 56) })
add("Leaf", 18, "speck", P, "leaf", { rgb(82, 164, 70), rgb(104, 186, 84) })
add("Pine", 18, "speck", P, "leaf", { rgb(48, 124, 92), rgb(236, 246, 255) })
add("Palm", 18, "speck", P, "leaf", { rgb(70, 176, 92), rgb(96, 198, 104) })
add("Cactus", 40, "speck", P, "leaf", { rgb(82, 158, 84), rgb(236, 120, 170) })
add("Crate", 80, "check", P, "wood", { rgb(224, 164, 88), rgb(196, 136, 66) })
add("Hay", 40, "rows", P, "leaf", { rgb(244, 206, 92), rgb(230, 188, 74) })
-- light and glass
add("Glass", 1, "plain", M.Glass, "glass", { rgb(176, 226, 250) }, { Clear = 0.55 })
add("Lamp", 30, "plain", M.Neon, "glass", { rgb(255, 236, 170) })
add("Neon", 40, "plain", M.Neon, "glass", { rgb(90, 240, 255) })
add("Lava", 0, "patch", M.Neon, "stone", { rgb(255, 128, 40), rgb(255, 160, 60) })
add("Water", 0, "plain", M.Glass, "dirt", { rgb(64, 170, 230) }, { Clear = 0.45, Solid = false })
-- team colours; the other half of the map gets the other one
add("RedWall", 200, "rows", P, "stone", { rgb(232, 84, 78), rgb(214, 70, 66) })
add("BlueWall", 200, "rows", P, "stone", { rgb(72, 146, 240), rgb(58, 130, 224) })
add("RedNeon", 60, "plain", M.Neon, "glass", { rgb(255, 96, 86) })
add("BlueNeon", 60, "plain", M.Neon, "glass", { rgb(92, 170, 255) })
add("RedCloth", 30, "stripe", P, "leaf", { rgb(236, 82, 76), rgb(250, 240, 226) })
add("BlueCloth", 30, "stripe", P, "leaf", { rgb(66, 140, 236), rgb(236, 244, 252) })
-- stairs: they climb towards 0 = +x, 1 = +z, 2 = -x, 3 = -z
local STAIRS = {
	{ name = "Stone", hp = 150, color = rgb(182, 186, 198), sound = "stone" },
	{ name = "Wood", hp = 90, color = rgb(206, 154, 94), sound = "wood" },
	{ name = "Steel", hp = 320, color = rgb(120, 134, 158), sound = "metal" },
}
for _, q in STAIRS do
	for d = 0, 3 do
		add(q.name .. "Stair" .. d, q.hp, "plain", P, q.sound, { q.color }, { Dir = d })
	end
end
-- the other half of a map: team colours change there, stairs turn round
B.TEAM = { [B.RedWall] = B.BlueWall, [B.BlueWall] = B.RedWall, [B.RedNeon] = B.BlueNeon, [B.BlueNeon] = B.RedNeon, [B.RedCloth] = B.BlueCloth, [B.BlueCloth] = B.RedCloth }
B.TURN = {}
for _, n in { "Stone", "Wood", "Steel" } do
	for d = 0, 3 do
		B.TURN[B[n .. "Stair" .. d]] = B[n .. "Stair" .. (d + 2) % 4]
	end
end
return B
