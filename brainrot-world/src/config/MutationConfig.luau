--!nonstrict
-- Shiny finishes. Some wild creatures turn up in one. They only change how a creature looks and
-- never what it earns. When two creatures are fused, the new one always keeps the rarer finish of
-- the two, and the machine shows that before anybody confirms. Nothing here is sold.
local M = {}
local rgb = Color3.fromRGB
local WHITE, INK = rgb(255, 255, 255), rgb(24, 18, 44)

M.CHANCE = 1 / 24 -- of a wild creature
-- Weight: how often among the shiny ones. Bonus: Meme Coins for the first one of its kind
M.LIST = {
	{ Id = "Gold", Name = "Golden", Weight = 30, Bonus = 150, Color = rgb(255, 206, 60) },
	{ Id = "Frozen", Name = "Frozen", Weight = 22, Bonus = 200, Color = rgb(150, 226, 255) },
	{ Id = "Neon", Name = "Neon", Weight = 16, Bonus = 250, Color = rgb(120, 255, 150) },
	{ Id = "Shadow", Name = "Shadow", Weight = 12, Bonus = 300, Color = rgb(150, 100, 240) },
	{ Id = "Diamond", Name = "Diamond", Weight = 8, Bonus = 450, Color = rgb(196, 240, 255) },
	{ Id = "Glitch", Name = "Glitch", Weight = 6, Bonus = 600, Color = rgb(255, 80, 200) },
	{ Id = "Rainbow", Name = "Rainbow", Weight = 4, Bonus = 900, Color = rgb(255, 140, 180) },
	{ Id = "Galaxy", Name = "Galaxy", Weight = 2, Bonus = 1500, Color = rgb(150, 110, 255) },
}
local total = 0
for i, m in M.LIST do
	m.Rank = i
	M[m.Id] = m
	total += m.Weight
end

function M.pick(chance: number): string?
	if math.random() >= chance then
		return nil
	end
	local x = math.random() * total
	for _, m in M.LIST do
		x -= m.Weight
		if x <= 0 then
			return m.Id
		end
	end
	return "Gold"
end
-- the finish a fusion keeps
function M.keep(a: string?, b: string?): string?
	if a and b then
		return if M[a].Rank >= M[b].Rank then a else b
	end
	return a or b
end
function M.isSkin(s: any): boolean
	return type(s) == "string" and type(M[s]) == "table" and M[s].Bonus ~= nil
end
function M.title(name: string, skin: string?): string
	return if skin then M[skin].Name .. " " .. name else name
end

-- how a finish repaints one piece of a creature: color, material, transparency, shine
local function light(c: Color3): number
	return c.R * 0.3 + c.G * 0.59 + c.B * 0.11
end
local function where(q, recipe): number -- 0 at the feet, 1 at the top
	return math.clamp(q.cf.Position.Y / math.max(recipe.height or 6, 1), 0, 1)
end
local PAINT = {
	Gold = function(q)
		return rgb(150, 84, 10):Lerp(rgb(255, 224, 96), math.clamp(light(q.color) * 0.8 + 0.42, 0, 1)), "SmoothPlastic", q.t, 0.22
	end,
	Frozen = function(q)
		return rgb(74, 150, 230):Lerp(rgb(236, 252, 255), math.clamp(light(q.color) * 0.9 + 0.2, 0, 1)), "Ice", math.max(q.t, 0.08), 0.12
	end,
	Neon = function(q)
		local h, s = q.color:ToHSV()
		return Color3.fromHSV(h, math.clamp(s * 1.3 + 0.12, 0, 0.85), 1), if q.soft then "SmoothPlastic" else "Neon", if q.soft then 1 else q.t, 0
	end,
	Shadow = function(q)
		return INK:Lerp(rgb(112, 74, 190), light(q.color) * 0.55), if q.material == "Neon" then "Neon" else "SmoothPlastic", q.t, 0.05
	end,
	Diamond = function(q)
		local p = q.cf.Position
		local n = math.floor(p.X * 1.3 + 40) + math.floor(p.Y * 1.9) + math.floor(p.Z + 40)
		return ({ rgb(150, 236, 255), rgb(206, 190, 255), rgb(170, 255, 236) })[n % 3 + 1]:Lerp(WHITE, math.clamp(light(q.color) * 0.5, 0, 0.6)), "Glass", math.max(q.t, if q.soft then 0.5 else 0.12), 0.3
	end,
	Glitch = function(q)
		local p = q.cf.Position
		local n = math.floor(p.X * 1.7 + 40) + math.floor(p.Y * 2.3) * 3 + math.floor(p.Z * 1.3 + 40)
		return ({ rgb(255, 60, 190), rgb(60, 240, 255), rgb(36, 28, 66), rgb(150, 70, 255) })[n % 4 + 1], if n % 4 == 1 then "Neon" else "SmoothPlastic", q.t, 0
	end,
	Rainbow = function(q, recipe)
		local c = Color3.fromHSV((where(q, recipe) * 0.86 + 0.96) % 1, 0.62, 1)
		return c:Lerp(q.color, if q.soft then 0 else 0.1):Lerp(if light(q.color) > 0.85 then WHITE else c, 0.35), "SmoothPlastic", q.t, 0.08
	end,
	Galaxy = function(q, recipe)
		local c = rgb(46, 26, 120):Lerp(rgb(236, 96, 220), where(q, recipe) ^ 1.6)
		if light(q.color) > 0.75 then
			c = c:Lerp(rgb(150, 220, 255), 0.45)
		end
		return if q.soft then c:Lerp(WHITE, 0.08) else c, if q.material == "Neon" then "Neon" else "SmoothPlastic", q.t, 0.14
	end,
}
function M.paint(skin: string?)
	local f = skin and PAINT[skin]
	if not f then
		return nil
	end
	return function(q, recipe)
		if q.keep then
			return q.color, q.material, q.t, 0
		end
		return f(q, recipe)
	end
end

return M
