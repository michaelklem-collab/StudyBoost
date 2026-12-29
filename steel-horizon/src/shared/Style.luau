--!nonstrict
-- The look of the game in one place: clean surfaces, bold colours, bright skies. Models and
-- maps are authored in natural colours; everything passes through here on its way to the screen.
local Style = {}
local clamp, max, min, floor = math.clamp, math.max, math.min, math.floor

-- richer and lighter, with the hue left alone. gain scales the effect (1 = normal)
function Style.bold(r: number, g: number, b: number, gain: number?): (number, number, number)
	local k = gain or 1
	local v = max(r, g, b)
	if v <= 0 then
		return 0, 0, 0
	end
	local s = 1 - min(r, g, b) / v
	local grey = s < 0.07 -- real greys stay grey
	local s2 = if grey then s else clamp(s * (1 + 0.36 * k) + 0.03 * k, 0, 0.82)
	local v2 = clamp(v * (1 + 0.2 * k) + 12 * k * (1 - v / 255), 0, 250)
	local q = if s > 0 then s2 / s else 1
	return clamp(v2 * (1 - (1 - r / v) * q), 0, 255), clamp(v2 * (1 - (1 - g / v) * q), 0, 255), clamp(v2 * (1 - (1 - b / v) * q), 0, 255)
end
function Style.triple(c, gain: number?)
	local r, g, b = Style.bold(c[1], c[2], c[3], gain)
	return { r, g, b }
end
function Style.color(r: number, g: number, b: number, gain: number?): Color3
	local x, y, z = Style.bold(r, g, b, gain)
	return Color3.fromRGB(floor(x + 0.5), floor(y + 0.5), floor(z + 0.5))
end

-- photographic surfaces become flat ones; what glows or lets light through stays as it is
local KEEP = { Glass = true, Neon = true, ForceField = true }
function Style.surface(mat: string): string
	return if KEEP[mat] then mat else "SmoothPlastic"
end
Style.GLASS = { 112, 196, 232 }

-- voxel ground and the far landscape use the same palette
local BASE = {
	Grass = { 126, 178, 84 }, LeafyGrass = { 98, 156, 76 }, Ground = { 184, 142, 92 }, Mud = { 148, 112, 78 }, Sand = { 242, 214, 156 }, Sandstone = { 226, 164, 104 }, Rock = { 150, 148, 154 }, Slate = { 126, 132, 146 },
	Snow = { 242, 248, 255 }, Ice = { 168, 222, 246 }, Asphalt = { 92, 97, 108 }, Concrete = { 192, 192, 190 }, Cobblestone = { 160, 156, 152 }, Salt = { 236, 236, 232 }, Limestone = { 214, 206, 180 }, Pavement = { 168, 168, 166 },
}
local BIOME = {
	steppe = { Grass = { 172, 184, 82 }, LeafyGrass = { 142, 166, 72 } },
	alpine = { Grass = { 104, 168, 84 }, LeafyGrass = { 78, 144, 72 }, Rock = { 146, 150, 162 } },
	snow = { Grass = { 150, 178, 140 }, LeafyGrass = { 126, 160, 126 }, Rock = { 140, 150, 168 }, Slate = { 120, 132, 154 } },
	desert = { Rock = { 206, 150, 104 }, Slate = { 184, 136, 104 }, Ground = { 222, 176, 112 } },
}
function Style.ground(biome: string): { [string]: { number } }
	local t = table.clone(BASE)
	for k, v in BIOME[biome] or {} do
		t[k] = v
	end
	return t
end
Style.WATER = { 46, 156, 208 }
Style.LEAF = { alpine = { 58, 132, 78 }, snow = { 74, 132, 104 }, steppe = { 148, 170, 66 }, desert = { 150, 160, 82 }, temperate = { 92, 168, 62 }, needle = { 52, 126, 74 } }

return Style
