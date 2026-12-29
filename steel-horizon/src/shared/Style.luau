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
	local s2 = if grey then s else clamp(s * (1 + 0.5 * k) + 0.05 * k, 0, 0.86)
	local v2 = clamp(v * (1 + 0.24 * k) + 16 * k * (1 - v / 255), 0, 250)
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
	Grass = { 128, 204, 76 }, LeafyGrass = { 94, 180, 66 }, Ground = { 206, 152, 92 }, Mud = { 160, 114, 74 }, Sand = { 255, 224, 150 }, Sandstone = { 240, 168, 96 }, Rock = { 150, 148, 154 }, Slate = { 126, 132, 146 },
	Snow = { 242, 248, 255 }, Ice = { 168, 222, 246 }, Asphalt = { 92, 97, 108 }, Concrete = { 192, 192, 190 }, Cobblestone = { 160, 156, 152 }, Salt = { 236, 236, 232 }, Limestone = { 214, 206, 180 }, Pavement = { 168, 168, 166 },
}
local BIOME = {
	steppe = { Grass = { 190, 206, 74 }, LeafyGrass = { 150, 186, 64 } },
	alpine = { Grass = { 104, 194, 80 }, LeafyGrass = { 72, 166, 70 }, Rock = { 146, 150, 162 } },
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
Style.WATER = { 38, 174, 236 }
Style.LEAF = { alpine = { 48, 156, 82 }, snow = { 66, 156, 118 }, steppe = { 164, 196, 54 }, desert = { 150, 182, 70 }, temperate = { 88, 196, 54 }, needle = { 42, 150, 80 } }

return Style
