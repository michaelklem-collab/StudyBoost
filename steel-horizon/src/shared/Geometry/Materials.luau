--!nonstrict
-- Authored in natural colours; the end of this file turns them into the look of the game.
-- name = {r, g, b, Roblox material, transparency, reflectance, emissive}
local M = {
	metal = { 128, 130, 133, "Metal", 0, 0.05 }, steel = { 158, 161, 165, "Metal", 0, 0.12 }, gunmetal = { 48, 50, 54, "Metal", 0, 0.05 },
	nozzle = { 74, 68, 64, "Metal", 0, 0.08 }, dark = { 34, 36, 39, "SmoothPlastic", 0, 0 }, black = { 10, 10, 11, "SmoothPlastic", 0, 0 },
	duct = { 120, 124, 128, "SmoothPlastic", 0, 0 }, burner = { 255, 150, 70, "Neon", 0.85, 0, 1 }, rubber = { 26, 26, 27, "Rubber", 0, 0 },
	gearGreen = { 112, 122, 112, "Metal", 0, 0 }, glass = { 118, 134, 140, "Glass", 0.62, 0.22 }, hudGlass = { 130, 210, 160, "Glass", 0.82, 0.1 },
	lens = { 40, 58, 72, "Glass", 0.15, 0.35 }, cockpit = { 62, 88, 92, "SmoothPlastic", 0, 0 }, screen = { 20, 62, 44, "Neon", 0.1, 0, 0.5 },
	lamp = { 235, 240, 245, "Glass", 0, 0.2 }, lampAmber = { 255, 176, 60, "Neon", 0, 0, 1 }, lampRed = { 255, 50, 40, "Neon", 0, 0, 1 }, lampGreen = { 60, 255, 110, "Neon", 0, 0, 1 }, lampWhite = { 255, 250, 235, "Neon", 0, 0, 1 },
	fabric = { 72, 82, 58, "Fabric", 0, 0 }, canvas = { 88, 92, 66, "Fabric", 0, 0 }, white = { 226, 228, 228, "SmoothPlastic", 0, 0 }, visor = { 22, 26, 34, "Glass", 0, 0.35 },
	red = { 168, 38, 34, "SmoothPlastic", 0, 0 }, yellow = { 214, 170, 40, "SmoothPlastic", 0, 0 }, radome = { 196, 200, 200, "SmoothPlastic", 0, 0 },
	radomeGrey = { 118, 128, 136, "SmoothPlastic", 0, 0 }, radomeDark = { 58, 62, 66, "SmoothPlastic", 0, 0 },
	missile = { 222, 224, 224, "SmoothPlastic", 0, 0.03 }, missileGrey = { 150, 156, 162, "SmoothPlastic", 0, 0.03 }, bandRed = { 170, 44, 38, "SmoothPlastic", 0, 0 },
	bomb = { 96, 104, 92, "SmoothPlastic", 0, 0 }, podGrey = { 142, 148, 152, "Metal", 0, 0 }, rotorDisc = { 60, 62, 66, "SmoothPlastic", 0.86, 0 }, rotor = { 40, 42, 45, "SmoothPlastic", 0, 0 }, track = { 60, 60, 64, "CorrodedMetal", 0, 0 },
	wood = { 118, 90, 60, "WoodPlanks", 0, 0 }, era = { 86, 92, 66, "SmoothPlastic", 0, 0 }, interior = { 176, 188, 176, "SmoothPlastic", 0, 0 }, bladeTip = { 212, 176, 60, "SmoothPlastic", 0, 0 },
	deck = { 92, 97, 100, "DiamondPlate", 0, 0 }, hullRed = { 118, 44, 36, "SmoothPlastic", 0, 0 }, orange = { 226, 98, 34, "SmoothPlastic", 0, 0 },
	-- hand weapons and the hands that hold them: light enough to read against anything
	gunBody = { 116, 121, 126, "SmoothPlastic", 0, 0.04 }, gunTop = { 82, 85, 88, "SmoothPlastic", 0, 0.04 }, gunDark = { 62, 64, 66, "SmoothPlastic", 0, 0 }, gunBlack = { 30, 31, 32, "SmoothPlastic", 0, 0 }, gunPale = { 172, 178, 188, "SmoothPlastic", 0, 0.06 },
	gunTan = { 178, 158, 124, "SmoothPlastic", 0, 0 }, gunOlive = { 104, 118, 66, "SmoothPlastic", 0, 0 }, gunWood = { 138, 88, 54, "SmoothPlastic", 0, 0 },
	gunAccent = { 236, 132, 36, "SmoothPlastic", 0, 0 }, gunSky = { 60, 150, 214, "SmoothPlastic", 0, 0 }, gunLime = { 122, 190, 60, "SmoothPlastic", 0, 0 }, gunRed = { 206, 56, 46, "SmoothPlastic", 0, 0 },
	glove = { 92, 88, 84, "SmoothPlastic", 0, 0 }, gloveTrim = { 50, 50, 54, "SmoothPlastic", 0, 0 }, sleeve = { 112, 122, 76, "SmoothPlastic", 0, 0 },
	-- foliage used by the client scatter
	leaf = { 74, 98, 48, "Grass", 0, 0 }, needle = { 48, 74, 48, "Grass", 0, 0 }, needleSnow = { 196, 208, 214, "Snow", 0, 0 }, bark = { 92, 74, 58, "Wood", 0, 0 }, birch = { 208, 206, 198, "Wood", 0, 0 }, rock = { 118, 114, 106, "Slate", 0, 0 },
}
-- clean, bold versions of all of them
local Style = require(script.Parent.Parent.Style)
for _, m in M do
	m[1], m[2], m[3] = Style.bold(m[1], m[2], m[3], if m[4] == "Neon" then 0 else 0.8)
	m[4] = Style.surface(m[4])
	m[6] = math.min(m[6], 0.12)
end
return M
