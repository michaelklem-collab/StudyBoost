--!nonstrict
-- The eggs. They are built and moved like the creatures, so they can be shown wherever those can.
local rgb = Color3.fromRGB
local WHITE, GOLD = rgb(255, 255, 255), rgb(255, 214, 70)
local C = {}

local function egg(shell, look)
	return {
		make = function(b)
			b:ball(4.2, 5.2, 4.2, 0, 2.6, 0, shell):ball(3.7, 3.4, 3.7, 0, 3.55, 0, shell:Lerp(WHITE, 0.12))
			look(b)
			b:ball(0.7, 1.1, 0.3, 1, 4.1, -1.55, WHITE, { t = 0.25, r = { 24, -26, -24 } })
		end,
		idle = { bob = { 0.08, 2.2 }, body = { "z", 5, 2.2 } },
		special = { time = 1.2, body = { turn = { 0, 0, 16 }, beats = 7 } }, -- somebody is knocking
	}
end
C.EggMeadow = egg(rgb(222, 246, 196), function(b)
	for i, q in { { 0, 12 }, { 52, -22 }, { 98, 22 }, { 150, -8 }, { 205, 26 }, { 250, -24 }, { 305, 6 }, { 330, -34 }, { 20, 52 }, { 190, 56 } } do
		b:dot("body", q[1], q[2], 0.9 + i % 3 * 0.24, 0.9 + i % 3 * 0.24, if i % 2 == 0 then rgb(120, 206, 96) else rgb(84, 178, 92))
	end
	b:tuft("body", 0, 88, 0.7, rgb(84, 178, 92))
end)
C.EggCandy = egg(rgb(255, 196, 226), function(b)
	for i = 0, 2 do
		local y = 1.5 + i * 1.15
		for k = 0, 13 do -- wavy icing
			local a = k / 14 * 2 * math.pi
			local r = 2.1 * math.sqrt(math.max(0.02, 1 - ((y - 2.6) / 2.6) ^ 2)) + 0.03
			b:ball(1, 0.5, 0.5, math.sin(a) * r, y + math.sin(k * math.pi) * 0.1 + (k % 2) * 0.22, -math.cos(a) * r, ({ rgb(255, 112, 170), WHITE, rgb(130, 220, 255) })[i + 1], { spin = -math.deg(a), fine = i == 1 })
		end
	end
	b:ball(1, 0.9, 1, 0, 5.4, 0, rgb(255, 82, 100))
end)
C.EggStar = egg(rgb(92, 66, 200), function(b)
	for i, q in { { 0, 14 }, { 60, -16 }, { 120, 20 }, { 180, -10 }, { 240, 24 }, { 300, -20 }, { 30, 50 }, { 210, 54 } } do
		b:pad("body", q[1], q[2], 0.8, 0.8, 0.16, GOLD, { m = "Neon", roll = 0 }):pad("body", q[1], q[2], 0.8, 0.8, 0.18, GOLD, { m = "Neon", roll = 45 })
		_ = i
	end
	for i = 0, 11 do
		b:dot("body", i * 47 % 360, i * 31 % 90 - 45, 0.24, 0.24, WHITE, { m = "Neon" })
	end
	b:at("ring", 0, 2.6, 0)
	for i = 0, 9 do
		local a = i / 10 * 2 * math.pi
		b:ball(0.4, 0.4, 0.4, math.sin(a) * 3, 2.6 + math.sin(a) * 0.7, -math.cos(a) * 3, if i % 2 == 0 then rgb(255, 150, 226) else rgb(120, 240, 255), { m = "Neon" })
	end
end)
C.EggStar.idle.ring = { spin = 60 }

return C
