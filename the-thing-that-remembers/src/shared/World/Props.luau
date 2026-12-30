--!nonstrict
-- Every piece of furniture. A prop stands on the floor with its back to +Z and its front to -Z.
-- w, d: how many cells of 4 studs it takes. spot: where something can lie on it. wall: needs a wall.
local Kit = require(script.Parent.Kit)
local M = Enum.Material
local WOOD, DARKWOOD, STEEL, DARK, PAPER, CREAM, BLACK, RUST, GLASS = 0x6b4a32, 0x3d2a1e, 0x7f878a, 0x34393d, 0xcfc6ac, 0xb9b096, 0x0b0c0e, 0x6d3d24, 0x8fb0b4
local A = CFrame.Angles
local R = math.rad
local P = {}
local function prop(name, w, d, o, build)
	o = o or {}
	o.w, o.d, o.build = w, d, build
	P[name] = o
end
local function legs(b, w, h, d, c, m)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			b(0.18, h, 0.18, x * (w / 2 - 0.15), h / 2, z * (d / 2 - 0.15), c, m)
		end
	end
end
local function paper(b, x, y, z, turn)
	return b(0.8, 0.03, 1.05, x, y, z, PAPER, M.SmoothPlastic, nil, A(0, R(turn), 0))
end
local function crt(b, x, y, z, lit)
	b(1.7, 1.45, 1.1, x, y + 0.85, z - 0.1, CREAM)
	b(1.2, 1.1, 0.8, x, y + 0.85, z + 0.75, 0xa39b83)
	b(1, 0.2, 1, x, y + 0.1, z, 0xa39b83)
	local s = b(1.35, 1.05, 0.06, x, y + 0.9, z - 0.66, if lit then 0x16301f else 0x101513, M.Glass)
	s.Name = "Screen"
	b(1.7, 0.12, 0.65, x, y + 0.07, z - 1.25, 0xa39b83)
	return s
end

prop("desk", 1, 1, { spot = CFrame.new(-1.1, 2.75, -0.6), wall = true }, function(b, k)
	b(3.7, 0.18, 2.3, 0, 2.6, 0.4, WOOD, M.WoodPlanks)
	b(1.1, 2.5, 2.1, 1.25, 1.25, 0.4, DARKWOOD, M.Wood)
	for i = 0, 2 do
		b(0.9, 0.65, 0.05, 1.25, 0.55 + i * 0.75, -0.68, WOOD, M.Wood)
		b(0.35, 0.06, 0.08, 1.25, 0.6 + i * 0.75, -0.73, STEEL, M.Metal)
	end
	b(0.15, 2.5, 2.1, -1.75, 1.25, 0.4, DARKWOOD, M.Wood)
	local s = crt(b, 0.7, 2.68, 0.7, k(1, 3) == 1)
	Kit.text(s, "C:\\>_", 0x58c07a, 0.16, Enum.Font.Code, nil, true)
	paper(b, -0.6, 2.71, 0.2, k(-20, 20))
	paper(b, -1, 2.73, 0.6, k(-40, 40))
	b(0.35, 0.42, 0.35, -1.4, 2.9, 1, 0x8c8472, M.SmoothPlastic, "c", A(0, 0, R(90)))
end)
prop("table", 1, 1, { spot = CFrame.new(0, 2.65, 0) }, function(b)
	b(3.4, 0.16, 2.6, 0, 2.5, 0, WOOD, M.Wood)
	legs(b, 3.3, 2.4, 2.5, DARKWOOD, M.Wood)
end)
prop("longtable", 3, 1, { spot = CFrame.new(-3.4, 2.65, 0) }, function(b)
	b(11, 0.16, 2.8, 0, 2.5, 0, CREAM, M.SmoothPlastic)
	b(11.1, 0.1, 2.9, 0, 2.4, 0, STEEL, M.Metal)
	for _, x in { -4.8, 0, 4.8 } do
		b(0.2, 2.4, 2.2, x, 1.2, 0, STEEL, M.Metal)
	end
	for i = -2, 2 do
		b(1, 0.06, 1, i * 2.1, 2.62, 0.5, 0xd8d4c6, M.SmoothPlastic, "c", A(0, 0, R(90))).Size = Vector3.new(0.06, 1, 1)
	end
end)
prop("chair", 1, 1, { soft = true }, function(b, k)
	local t = A(0, R(k(-35, 35)), 0)
	local q = function(w, h, d, x, y, z, c, m)
		local at = t * CFrame.new(x, y, z)
		b(w, h, d, at.X, at.Y, at.Z, c, m, nil, t)
	end
	q(1.5, 0.16, 1.5, 0, 1.6, 0, 0x4c5a55, M.Fabric)
	q(1.5, 1.6, 0.14, 0, 2.6, 0.72, 0x4c5a55, M.Fabric)
	for _, x in { -0.65, 0.65 } do
		q(0.12, 1.6, 0.12, x, 0.8, -0.65, STEEL, M.Metal)
		q(0.12, 3.2, 0.12, x, 1.6, 0.68, STEEL, M.Metal)
	end
end)
prop("cabinet", 1, 1, { spot = CFrame.new(0, 4.5, 0.9), wall = true }, function(b, k)
	for i = 0, 1 do
		local x = i * 1.75 - 0.88
		b(1.65, 4.4, 2, x, 2.2, 0.95, 0x5d6660, M.Metal)
		for j = 0, 3 do
			local out = if k(1, 7) == 1 then 0.6 else 0
			b(1.45, 0.95, 0.1 + out, x, 0.6 + j * 1.05, -0.09 - out / 2, 0x6b756e, M.Metal)
			b(0.5, 0.08, 0.1, x, 0.75 + j * 1.05, -0.2 - out, 0x9aa09c, M.Metal)
			b(0.5, 0.22, 0.03, x, 0.45 + j * 1.05, -0.16 - out, PAPER)
		end
	end
	b(1, 0.5, 1.2, -0.9, 4.66, 0.9, 0x8a6f4b, M.Cardboard)
end)
prop("shelf", 1, 1, { spot = CFrame.new(0.9, 3.25, 0.7), wall = true }, function(b, k)
	for _, x in { -1.8, 1.8 } do
		b(0.12, 7, 1.5, x, 3.5, 1.05, STEEL, M.Metal)
	end
	for j = 0, 3 do
		b(3.6, 0.1, 1.5, 0, 0.5 + j * 1.9, 1.05, STEEL, M.Metal)
		local x = -1.6
		while x < 1.2 and not (j == 1 and x > -0.3) do
			local w = k(3, 9) / 10
			b(w, k(9, 15) / 10, 1.1, x + w / 2, 0.55 + j * 1.9 + 0.6, 1.1, ({ 0x8a6f4b, 0x5a4636, 0x3f4a52, 0x7b7260 })[k(1, 4)], M.Cardboard)
			x += w + 0.08
		end
	end
end)
prop("tapes", 1, 1, { spot = CFrame.new(0, 3.35, 0.7), wall = true }, function(b, k)
	b(3.9, 9, 0.12, 0, 4.5, 1.9, DARK, M.Metal)
	for _, x in { -1.9, 1.9 } do
		b(0.12, 9, 1.5, x, 4.5, 1.15, DARK, M.Metal)
	end
	for j = 0, 5 do
		b(3.8, 0.08, 1.5, 0, 0.3 + j * 1.5, 1.15, DARK, M.Metal)
		b(3.6, 1, 0.9, 0, 0.9 + j * 1.5, 1.3, 0x17191b, M.SmoothPlastic)
		for i = 0, 5 do
			if k(1, 5) > 1 then
				b(0.5, 0.35, 0.03, -1.5 + i * 0.6, 0.95 + j * 1.5, 0.83, ({ PAPER, 0xb8a98a, 0x9c4438, 0xcfc6ac })[k(1, 4)])
			end
		end
	end
end)
prop("locker", 1, 1, { hide = true, wall = true }, function(b, k)
	b(2.6, 7.4, 0.12, 0, 3.7, 1.75, 0x4b5a5c, M.Metal)
	b(0.12, 7.4, 2.4, -1.3, 3.7, 0.6, 0x4b5a5c, M.Metal)
	b(0.12, 7.4, 2.4, 1.3, 3.7, 0.6, 0x4b5a5c, M.Metal)
	b(2.7, 0.12, 2.5, 0, 7.4, 0.6, 0x4b5a5c, M.Metal)
	b(2.5, 7.2, 0.12, 0, 3.7, -0.6, 0x566769, M.Metal).Name = "Leaf"
	for i = 0, 4 do
		b(1.4, 0.08, 0.05, 0, 5.6 + i * 0.22, -0.68, BLACK)
	end
	b(0.14, 0.6, 0.16, 0.95, 3.8, -0.72, 0xa9b0ac, M.Metal)
	Kit.text(b(0.9, 0.35, 0.03, 0, 6.9, -0.69, PAPER), string.format("%03d", k(1, 240)), 0x222222, 0.28)
end)
prop("bed", 1, 2, { hide = true, wall = true, spot = CFrame.new(0.4, 2.15, 1.6), floor = 0.4 }, function(b, k)
	b(3.4, 0.25, 7.2, 0, 1.4, 0, DARKWOOD, M.Wood)
	b(3.4, 3.4, 0.25, 0, 1.7, 3.6, DARKWOOD, M.Wood)
	b(3.4, 2, 0.25, 0, 1, -3.6, DARKWOOD, M.Wood)
	b(3.2, 0.6, 7, 0, 1.8, 0, 0xbdb7a6, M.Fabric)
	b(3.3, 0.3, 4.6, 0, 2.1, -1.1, ({ 0x5d3a38, 0x3c4c5c, 0x4c5a44 })[k(1, 3)], M.Fabric)
	b(2.2, 0.4, 1.3, 0, 2.25, 2.6, 0xcfcabb, M.Fabric)
end)
prop("gurney", 1, 2, { hide = true, spot = CFrame.new(0, 3.05, -1.5) }, function(b)
	b(3, 0.2, 7, 0, 2.5, 0, STEEL, M.Metal)
	b(2.8, 0.4, 6.8, 0, 2.8, 0, 0xa9b0a4, M.Fabric)
	b(2.2, 0.35, 1.2, 0, 3.1, 2.6, 0xc9cdc2, M.Fabric)
	for _, x in { -1.4, 1.4 } do
		b(0.12, 0.12, 5, x, 3.6, 0, 0x9aa09c, M.Metal)
		for _, z in { -3, 3 } do
			b(0.14, 2.2, 0.14, x, 1.4, z, STEEL, M.Metal)
			b(0.2, 0.6, 0.6, x, 0.3, z, BLACK, M.SmoothPlastic, "c")
		end
	end
	b(2.86, 1.7, 0.05, 0, 1.6, -2.2, 0x8b9389, M.Fabric)
end)
prop("drip", 1, 1, { soft = true }, function(b)
	b(0.12, 6.6, 0.12, 0, 3.4, 0, STEEL, M.Metal)
	b(1.4, 0.1, 0.1, 0, 6.6, 0, STEEL, M.Metal)
	b(1.6, 0.12, 0.2, 0, 0.2, 0, STEEL, M.Metal)
	b(0.2, 0.12, 1.6, 0, 0.2, 0, STEEL, M.Metal)
	b(0.6, 1.1, 0.25, 0.6, 5.9, 0, 0x9db39a, M.Glass).Transparency = 0.35
end)
prop("medcart", 1, 1, { spot = CFrame.new(0, 3.15, 0), wall = true }, function(b, k)
	b(3, 0.12, 1.8, 0, 3, 0.6, 0xa7aeab, M.Metal)
	b(3, 0.12, 1.8, 0, 1.2, 0.6, 0xa7aeab, M.Metal)
	for _, x in { -1.4, 1.4 } do
		b(0.12, 3, 0.12, x, 1.5, -0.2, STEEL, M.Metal)
		b(0.12, 3, 0.12, x, 1.5, 1.4, STEEL, M.Metal)
	end
	for i = 0, 3 do
		b(0.28, 0.5 + k(0, 3) / 10, 0.28, -1.1 + i * 0.4, 3.35, 1, ({ 0x6e3f2a, 0x93a59a, 0x3e5a4a })[k(1, 3)], M.Glass)
	end
end)
prop("curtain", 1, 1, { soft = true }, function(b)
	b(4, 0.1, 0.1, 0, 7.4, 0, STEEL, M.Metal)
	for i = 0, 7 do
		b(0.5, 6.3, 0.16, -1.8 + i * 0.5, 4.1, if i % 2 == 0 then 0.1 else -0.1, 0x8d9a8c, M.Fabric)
	end
end)
prop("vending", 1, 1, { wall = true }, function(b)
	b(3.4, 7.6, 2.6, 0, 3.8, 0.6, 0x6b2622, M.Metal)
	b(2.2, 4.6, 0.1, -0.45, 4.9, -0.72, 0x11181a, M.Glass)
	Kit.text(b(3.2, 0.9, 0.08, 0, 7.1, -0.74, 0x3a1412), "KAFFE  BRUS", 0xd8b27a, 0.55)
	for i = 0, 2 do
		b(2, 0.08, 0.1, -0.45, 3.6 + i * 1.3, -0.78, STEEL, M.Metal)
	end
	b(0.7, 1.4, 0.1, 1.2, 4.6, -0.74, DARK, M.Metal)
	b(2, 0.8, 0.12, -0.45, 1.3, -0.74, BLACK)
end)
prop("sofa", 2, 1, { spot = CFrame.new(1.8, 2.05, -0.2), wall = true }, function(b)
	b(7, 1, 3, 0, 1, 0.3, 0x4a3b33, M.Fabric)
	b(7, 2.4, 0.8, 0, 2.2, 1.5, 0x4a3b33, M.Fabric)
	for _, x in { -3.4, 3.4 } do
		b(0.7, 1.9, 3, x, 1.45, 0.3, 0x41332c, M.Fabric)
	end
	for _, x in { -1.6, 1.6 } do
		b(3, 0.5, 2.3, x, 1.65, 0, 0x574840, M.Fabric)
	end
end)
prop("tv", 1, 1, { wall = true }, function(b)
	b(3, 1.6, 1.8, 0, 0.8, 0.7, DARKWOOD, M.Wood)
	b(2.8, 2.3, 1.8, 0, 2.8, 0.7, 0x2b2320, M.Wood)
	local s = b(2, 1.7, 0.08, -0.3, 2.85, -0.24, 0x1a2426, M.Glass)
	s.Name = "Screen"
	b(0.35, 0.35, 0.1, 1.05, 3.3, -0.24, 0x8c8472, M.Metal, "c", A(0, R(90), 0))
	b(0.35, 0.35, 0.1, 1.05, 2.8, -0.24, 0x8c8472, M.Metal, "c", A(0, R(90), 0))
	b(0.06, 1.8, 0.06, -0.4, 4.7, 0.8, STEEL, M.Metal, nil, A(0, 0, R(25)))
	b(0.06, 1.8, 0.06, 0.4, 4.7, 0.8, STEEL, M.Metal, nil, A(0, 0, R(-25)))
end)
prop("kitchen", 2, 1, { spot = CFrame.new(-2, 3.35, 0), wall = true }, function(b, k)
	b(7.8, 3, 2.3, 0, 1.5, 0.75, 0x7c8274, M.Wood)
	b(8, 0.2, 2.5, 0, 3.1, 0.7, 0x4a4640, M.Marble)
	b(1.8, 0.1, 1.3, 1.6, 3.2, 0.6, STEEL, M.Metal)
	b(0.12, 0.9, 0.12, 1.6, 3.6, 1.4, 0xa9b0ac, M.Metal)
	b(7.8, 2.4, 1.2, 0, 7, 1.3, 0x7c8274, M.Wood)
	for i = 0, 3 do
		b(1.75, 2.5, 0.06, -2.9 + i * 1.94, 1.55, -0.43, 0x878d7e, M.Wood)
		b(1.75, 2.1, 0.06, -2.9 + i * 1.94, 7, 0.68, 0x878d7e, M.Wood)
	end
	b(0.4, 0.55, 0.4, -0.4, 3.5, 0.9, ({ 0x8a3b30, 0x4a5c6b })[k(1, 2)])
end)
prop("fridge", 1, 1, { wall = true }, function(b)
	b(3, 7, 2.6, 0, 3.5, 0.6, 0xb6b4a6, M.SmoothPlastic)
	b(3, 0.06, 0.06, 0, 5, -0.72, 0x5a5a54)
	b(0.12, 1.4, 0.2, 1.2, 4, -0.8, STEEL, M.Metal)
	b(0.12, 0.9, 0.2, 1.2, 5.8, -0.8, STEEL, M.Metal)
	paper(b, -0.4, 6, -0.74, 0).CFrame *= A(R(90), 0, 0)
end)
prop("sideboard", 1, 1, { spot = CFrame.new(-0.9, 3.15, 0.8), wall = true }, function(b)
	b(3.6, 3, 1.7, 0, 1.5, 1, DARKWOOD, M.Wood)
	b(1.65, 2.3, 0.06, -0.88, 1.5, 0.12, WOOD, M.Wood)
	b(1.65, 2.3, 0.06, 0.88, 1.5, 0.12, WOOD, M.Wood)
	b(0.5, 0.9, 0.5, 1.2, 3.5, 1, 0x596b62, M.Glass)
end)
prop("lampstand", 1, 1, { wall = true }, function(b)
	b(1.2, 0.15, 1.2, 0, 0.1, 0.9, BLACK, M.Metal)
	b(0.14, 5.4, 0.14, 0, 2.8, 0.9, 0x8a7a50, M.Metal)
	local s = b(1.6, 1.3, 1.6, 0, 5.9, 0.9, 0xd9b878, M.Fabric)
	s.Name = "Shade"
	Kit.lamp(s, 0xffc27a, 22, 0.9)
end)
prop("plant", 1, 1, { wall = true, soft = true }, function(b, k)
	b(1.1, 1.3, 1.1, 0, 0.65, 0.8, 0x7a4632, M.Slate)
	for i = 1, 7 do
		b(0.1, k(16, 30) / 10, 0.4, 0, 2.2, 0.8, 0x4d4a2c, M.Fabric, nil, A(R(k(-35, 35)), R(i * 51), R(k(10, 40))))
	end
end)
prop("rack", 1, 1, { wall = true }, function(b, k)
	b(3, 7.8, 2.4, 0, 3.9, 0.7, 0x1c2023, M.Metal)
	for j = 0, 8 do
		b(2.7, 0.65, 0.08, 0, 0.7 + j * 0.8, -0.52, 0x2a3034, M.Metal)
		for i = 0, 3 do
			local on = k(1, 3)
			b(0.1, 0.1, 0.05, -1.1 + i * 0.25, 0.75 + j * 0.8, -0.58, if on == 1 then 0x4fd06f elseif on == 2 then 0xc7472f else 0x30302e, if on < 3 then M.Neon else nil)
		end
	end
end)
prop("console", 2, 1, { spot = CFrame.new(-2.8, 3.15, -0.6), wall = true }, function(b, k)
	b(7.6, 2.8, 2.6, 0, 1.4, 0.4, 0x4f5a58, M.Metal)
	b(7.6, 0.14, 1.9, 0, 3, -0.3, 0x3d4644, M.Metal, nil, A(R(-14), 0, 0))
	b(7.6, 2.6, 0.7, 0, 4.2, 1.3, 0x4f5a58, M.Metal)
	for i = 0, 2 do
		local s = b(1.8, 1.4, 0.08, -2.4 + i * 2.4, 4.4, 0.9, 0x14231a, M.Glass)
		s.Name = if i == 1 then "Screen" else "Dial"
	end
	for i = 0, 11 do
		b(0.24, 0.16, 0.24, -3.2 + i * 0.58, 3.2 + (if i % 2 == 0 then 0.12 else 0), if i % 2 == 0 then 0.1 else -0.6, ({ 0xa33a2a, 0xc0a040, 0x3c7a55, 0xb9b096 })[k(1, 4)], M.SmoothPlastic)
	end
end)
prop("monitors", 2, 1, { wall = true }, function(b, k)
	b(7.8, 2.8, 2.2, 0, 1.4, 0.6, 0x3b4245, M.Metal)
	b(7.8, 5.6, 1.1, 0, 5.6, 1.3, 0x24292b, M.Metal)
	for j = 0, 2 do
		for i = 0, 3 do
			local s = b(1.65, 1.4, 0.08, -2.8 + i * 1.88, 3.8 + j * 1.75, 0.72, 0x18241f, M.Glass)
			s.Name = if j == 1 and i == 1 then "Screen" else "Dial"
			if k(1, 4) == 1 then
				Kit.text(s, "NO SIGNAL", 0x6fa88a, 0.2, Enum.Font.Code, nil, true)
			end
		end
	end
	b(2.2, 0.15, 0.9, 0, 2.9, -0.1, DARK)
end)
prop("pod", 1, 2, { spot = CFrame.new(1.6, 2.4, -3) }, function(b)
	b(3.4, 1.8, 7.4, 0, 0.9, 0, 0x5b6664, M.Metal)
	b(2.6, 0.4, 6.4, 0, 2, 0, 0x8c948a, M.Fabric)
	b(7, 3, 3, 0, 2, 0, 0x9cc0bc, M.Glass, "c", A(0, R(90), 0)).Transparency = 0.72
	b(3.6, 2.6, 0.8, 0, 2.2, 3.5, 0x4a5452, M.Metal)
	for i = -2, 2 do
		b(0.12, 0.12, 2.2, i * 0.5, 3.6, 3.9, BLACK, M.SmoothPlastic, nil, A(R(-30), 0, 0))
	end
end)
prop("generator", 2, 2, { }, function(b)
	b(7, 0.5, 5, 0, 0.25, 0, DARK, M.DiamondPlate)
	b(4, 3.6, 3.6, -1, 2.3, 0, 0x4d6450, M.Metal)
	b(2.6, 3, 3, 2.1, 2.2, 0, 0x5b6664, M.Metal, "c")
	b(0.6, 7.6, 0.6, -2, 7.6, 1, RUST, M.CorrodedMetal, "c", A(0, 0, R(90)))
	b(1.6, 2.2, 0.3, -1, 2.6, -1.9, 0x2f3638, M.Metal).Name = "Screen"
	for i = 0, 5 do
		b(0.1, 2.6, 3.7, -2.7 + i * 0.6, 2.3, 0, 0x415544, M.Metal)
	end
end)
prop("breaker", 1, 1, { wall = true, slim = true }, function(b)
	b(2.8, 4, 0.8, 0, 4.4, 1.5, 0x6d756f, M.Metal)
	b(2.4, 3.6, 0.06, 0, 4.4, 1.08, 0x525a55, M.Metal).Name = "Screen"
	for i = 0, 3 do
		b(0.2, 0.7, 0.3, -0.75 + i * 0.5, 4.7, 0.95, 0x25282a)
	end
	Kit.text(b(2.4, 0.5, 0.05, 0, 6.1, 1.06, 0xb99a2c), "HØYSPENNING", 0x111111, 0.32)
	b(0.5, 5.6, 0.5, 0, 9.2, 1.6, RUST, M.CorrodedMetal)
end)
prop("lever", 1, 1, { wall = true, slim = true }, function(b)
	b(1.8, 2.6, 0.5, 0, 4.2, 1.65, 0x8a2f24, M.Metal)
	b(0.25, 1.6, 0.25, 0, 4.7, 1.2, STEEL, M.Metal, nil, A(R(-25), 0, 0)).Name = "Handle"
	b(0.4, 0.4, 0.4, 0, 5.4, 0.85, BLACK, M.SmoothPlastic, "s").Name = "Knob"
	b(0.5, 0.5, 0.1, 0, 3.4, 1.38, 0x3a1410, M.Neon, "s").Name = "Bulb"
end)
prop("board", 1, 1, { wall = true, slim = true }, function(b, k)
	b(3.8, 3.4, 0.2, 0, 5, 1.85, 0x5a4430, M.Wood)
	b(3.5, 3.1, 0.06, 0, 5, 1.73, 0x87694a, M.Fabric).Name = "Screen"
	for i = 0, 5 do
		b(k(6, 10) / 10, k(7, 11) / 10, 0.04, -1.2 + (i % 3) * 1.2, 5.8 - (i // 3) * 1.5, 1.68, ({ PAPER, 0xb8ab8c, 0xd8d2be })[k(1, 3)], nil, nil, A(0, 0, R(k(-9, 9))))
	end
end)
prop("photo", 1, 1, { wall = true, slim = true }, function(b, _, people)
	b(2.8, 2.1, 0.16, 0, 5.4, 1.88, DARKWOOD, M.Wood)
	b(2.5, 1.8, 0.05, 0, 5.4, 1.78, 0x8f866e)
	for i = 0, (people or 6) - 1 do
		local x, y = -0.95 + (i % 6) * 0.38, if i > 5 then 0.42 else 0
		b(0.26, 0.6, 0.03, x + y * 0.3, 5.1 + y, 1.745 + y * 0.02, if i % 2 == 0 then 0x45403a else 0x57503f)
		b(0.2, 0.2, 0.05, x + y * 0.3, 5.52 + y, 1.745 + y * 0.02, 0xb09f86, nil, "s")
	end
	local x = b(0.24, 1.25, 0.04, 1.08, 5.35, 1.735, 0x0d0d0e) -- one too many
	x.Name, x.Transparency = "Thirteenth", 1
end)
prop("clock", 1, 1, { wall = true, slim = true }, function(b)
	b(0.2, 1.6, 1.6, 0, 7, 1.85, 0x2c2c2c, M.Metal, "c", A(0, R(90), 0))
	b(0.22, 1.4, 1.4, 0, 7, 1.84, 0xd8d2be, nil, "c", A(0, R(90), 0))
	local h = b(0.09, 0.42, 0.04, 0, 0, 0, BLACK)
	h.CFrame *= CFrame.new(0, 7, 1.7) * A(0, 0, R(67)) * CFrame.new(0, 0.2, 0)
	h.Name = "Hour"
	local m = b(0.06, 0.6, 0.04, 0, 0, 0, BLACK)
	m.CFrame *= CFrame.new(0, 7, 1.69) * A(0, 0, R(78)) * CFrame.new(0, 0.28, 0)
	m.Name = "Minute"
end)
prop("sign", 1, 1, { wall = true, slim = true }, function(b, _, text)
	b(3.8, 1.5, 0.14, 0, 6.6, 1.88, 0x2b3a34, M.Metal)
	Kit.text(b(3.6, 1.3, 0.05, 0, 6.6, 1.79, 0x33453d, M.Metal), text or "SITE 09", 0xc9c3a8, 0.42)
end)
prop("scrawl", 1, 1, { wall = true, slim = true }, function(b, _, text)
	local p = b(3.8, 5, 0.05, 0, 5, 1.94, 0xffffff)
	p.Transparency = 1
	Kit.text(p, text or "IT REMEMBERS", 0x4a1712, 0.62, Enum.Font.PermanentMarker)
end)
prop("speaker", 1, 1, { wall = true, slim = true }, function(b)
	b(1.4, 1.1, 0.7, 0, 8.6, 1.6, 0x5c625e, M.Metal)
	for i = 0, 3 do
		b(1.1, 0.07, 0.04, 0, 8.25 + i * 0.22, 1.24, BLACK)
	end
end)
prop("vent", 1, 1, { wall = true, slim = true }, function(b)
	b(2.6, 1.8, 0.2, 0, 1.6, 1.85, 0x5c625e, M.Metal)
	for i = 0, 5 do
		b(2.2, 0.1, 0.08, 0, 1 + i * 0.25, 1.72, 0x1d2022, M.Metal, nil, A(R(30), 0, 0))
	end
end)
prop("camera", 1, 1, { wall = true, slim = true }, function(b)
	b(0.3, 0.8, 0.8, 0, 9.4, 1.6, DARK, M.Metal)
	b(0.6, 0.6, 1.3, 0, 9.1, 0.8, 0x8a8f8c, M.Metal, nil, A(R(-22), 0, 0))
	b(0.12, 0.12, 0.12, 0.2, 9.15, 0.1, 0xd03020, M.Neon)
end)
prop("window", 1, 1, { wall = true, slim = true }, function(b)
	b(3.6, 4.4, 0.2, 0, 5.4, 1.85, DARKWOOD, M.Wood)
	b(3.2, 4, 0.06, 0, 5.4, 1.74, 0x0c1420, M.Glass).Reflectance = 0.12
	b(0.12, 4, 0.12, 0, 5.4, 1.7, DARKWOOD, M.Wood)
	b(3.2, 0.12, 0.12, 0, 5.9, 1.7, DARKWOOD, M.Wood)
	for _, x in { -1.9, 1.9 } do
		b(0.8, 6, 0.3, x, 5, 1.6, 0x57312c, M.Fabric)
	end
end)
prop("phone", 1, 1, { wall = true, slim = true }, function(b)
	b(1.1, 1.7, 0.5, 0, 4.6, 1.65, 0x1d1d1f)
	b(0.45, 1.6, 0.4, -0.5, 4.6, 1.25, 0x121214).Name = "Handset"
	b(0.12, 0.7, 0.7, 0.2, 4.5, 1.38, 0x8c8472, nil, "c", A(0, R(90), 0))
	b(0.06, 1.8, 0.06, -0.5, 3, 1.5, 0x121214)
end)
prop("crates", 1, 1, { spot = CFrame.new(-0.4, 2.55, 0) }, function(b, k)
	b(2.5, 2.4, 2.5, -0.4, 1.2, 0.3, 0x5e4a33, M.WoodPlanks)
	b(1.8, 1.7, 1.8, 0.8, 0.85, -1, 0x4f5a48, M.Metal)
	if k(1, 2) == 1 then
		b(1.6, 1.5, 1.6, -0.7, 3.2, 0.8, 0x6b563c, M.WoodPlanks)
	end
end)
prop("barrel", 1, 1, {}, function(b, k)
	local c = ({ 0x3f5a50, 0x6d3d24, 0x7b6a2c })[k(1, 3)]
	b(3.2, 2.2, 2.2, 0, 1.6, 0, c, M.CorrodedMetal, "c", A(0, 0, R(90)))
	b(0.12, 2.35, 2.35, 0, 2.3, 0, c, M.Metal, "c", A(0, 0, R(90)))
	b(0.12, 2.35, 2.35, 0, 0.9, 0, c, M.Metal, "c", A(0, 0, R(90)))
end)
prop("pipes", 1, 1, { wall = true, slim = true }, function(b)
	for i = 0, 2 do
		b(4, 0.5 - i * 0.1, 0.5 - i * 0.1, 0, 9.6 - i * 0.7, 1.6, if i == 1 then RUST else 0x565d5c, if i == 1 then M.CorrodedMetal else M.Metal, "c")
	end
	b(0.2, 2, 0.9, -1.2, 9, 1.6, DARK, M.Metal)
end)
prop("sink", 1, 1, { wall = true }, function(b)
	b(2.4, 0.9, 1.7, 0, 3, 1, 0xb3b5aa)
	b(0.9, 2.6, 0.9, 0, 1.3, 1.2, 0xa8aa9f)
	b(2.2, 2.6, 0.08, 0, 6, 1.9, 0x62706f, M.Glass).Reflectance = 0.35
	b(0.12, 0.6, 0.5, 0, 3.7, 1.3, STEEL, M.Metal)
end)
prop("wheelchair", 1, 1, { soft = true }, function(b)
	b(1.9, 0.2, 1.8, 0, 1.9, 0, 0x2b3340, M.Fabric)
	b(1.9, 2, 0.2, 0, 2.9, 0.9, 0x2b3340, M.Fabric)
	for _, x in { -1.1, 1.1 } do
		b(0.14, 2.6, 2.6, x, 1.3, 0.4, BLACK, M.SmoothPlastic, "c")
		b(0.18, 2.2, 2.2, x, 1.3, 0.4, STEEL, M.Metal, "c")
		b(0.12, 0.12, 1.8, x, 2.9, 0, STEEL, M.Metal)
	end
end)
prop("railcar", 2, 3, {}, function(b)
	b(7, 0.8, 11.5, 0, 1.4, 0, 0x7a5a24, M.Metal)
	for _, x in { -3.4, 3.4 } do
		b(0.3, 2.4, 11.5, x, 3, 0, 0x8a6a2c, M.CorrodedMetal)
		for _, z in { -4, 4 } do
			b(0.4, 1.4, 1.4, x * 0.8, 0.7, z, DARK, M.Metal, "c")
		end
	end
	b(6.6, 2.4, 0.3, 0, 3, 5.6, 0x8a6a2c, M.CorrodedMetal)
	b(5, 0.4, 1.4, 0, 2.6, 3, 0x3a332c, M.Fabric)
	b(1.4, 1.6, 0.8, 0, 3.4, -5, DARK, M.Metal).Name = "Screen"
	Kit.lamp(b(0.8, 0.8, 0.2, 2, 3.2, -5.8, 0xffe8b0, M.Neon), 0xffdca0, 40, 1.4)
end)
prop("rails", 1, 1, { flat = true }, function(b)
	for _, x in { -1.2, 1.2 } do
		b(0.25, 0.3, 4, x, 0.2, 0, STEEL, M.Metal)
	end
	b(3.6, 0.16, 0.8, 0, 0.08, 0, 0x33291f, M.Wood)
end)
prop("dreamdoor", 1, 1, { wall = true, slim = true }, function(b)
	b(3.6, 8, 0.2, 0, 4, 1.85, 0x0a0a0b)
	b(4, 8.4, 0.08, 0, 4.1, 1.93, 0x1a1a1c)
end)
prop("blackchair", 1, 1, { hero = true }, function(b)
	b(1.8, 0.2, 1.8, 0, 1.7, 0, 0x2a2623, M.Wood)
	b(1.8, 2.6, 0.2, 0, 3, 0.8, 0x2a2623, M.Wood)
	legs(b, 1.8, 1.7, 1.8, 0x1d1a18, M.Wood)
end)
prop("player", 1, 1, { spot = CFrame.new(1.2, 2.65, 0) }, function(b)
	b(3.2, 0.14, 2.2, 0, 2.5, 0, DARKWOOD, M.Wood)
	legs(b, 3, 2.4, 2, DARKWOOD, M.Wood)
	b(2, 0.55, 1.3, -0.3, 2.85, 0, 0x26282a)
	b(1.1, 0.06, 0.6, -0.3, 3.14, -0.1, 0x4a4e50)
	for i = 0, 4 do
		b(0.26, 0.12, 0.25, -1 + i * 0.32, 3.15, -0.5, if i == 0 then 0xa33a2a else 0x8c9090)
	end
end)
prop("radio", 1, 1, { wall = true, spot = CFrame.new(-1.2, 3.15, 0.8) }, function(b)
	b(3.4, 3, 1.8, 0, 1.5, 0.9, 0x4a4f4c, M.Metal)
	b(2.2, 1.4, 1.2, 0.4, 3.7, 1, 0x3b4a3e, M.Metal)
	b(1.3, 0.5, 0.05, 0.1, 4, 0.38, 0xc9a24a, M.Neon).Name = "Screen"
	b(0.5, 0.5, 0.2, 1.2, 3.6, 0.35, BLACK, nil, "s")
	b(0.05, 3, 0.05, 1.3, 5.8, 1.4, STEEL, M.Metal)
end)
prop("shelfsign", 1, 1, { slim = true }, function(b, _, text)
	local s = b(2, 1.4, 0.15, 0, 9.4, 0, 0x33453d, M.Metal)
	Kit.text(s, text or "A1", 0xe0d6b0, 1.1, nil, nil, true)
	Kit.text(s, text or "A1", 0xe0d6b0, 1.1, nil, Enum.NormalId.Back, true)
	b(0.1, 3, 0.1, 0, 11.2, 0, STEEL, M.Metal)
end)
prop("terminal", 1, 1, {}, function(b)
	b(1.4, 3.4, 1, 0, 1.7, 0, 0x4f5654, M.Metal)
	b(1.8, 1.5, 0.9, 0, 4, 0.1, 0x3b4240, M.Metal, nil, A(R(-15), 0, 0))
	Kit.text(b(1.4, 1, 0.06, 0, 4.05, -0.42, 0x14231a, M.Glass, nil, A(R(-15), 0, 0)), "SITE 09\nCARD", 0x6fdc94, 0.3, Enum.Font.Code, nil, true)
	b(1, 0.12, 0.3, 0, 3.1, -0.6, 0x111111)
end)
prop("projector", 1, 1, {}, function(b)
	b(2.4, 3, 1.8, 0, 1.5, 0, DARK, M.Metal)
	b(1.4, 1.2, 1.6, 0, 3.6, 0, 0x5a5f5c, M.Metal)
	b(0.8, 0.5, 0.5, 0, 3.6, -1, BLACK, nil, "c", A(0, R(90), 0))
	b(0.15, 1.3, 1.3, 0.8, 4.6, 0.4, STEEL, M.Metal, "c")
	b(0.15, 1.3, 1.3, 0.8, 4.6, -0.7, STEEL, M.Metal, "c")
end)
-- outside
prop("spruce", 1, 1, { slab = true }, function(b, k)
	local h = k(26, 44)
	b(h, 1.5, 1.5, 0, h / 2, 0, 0x2a211a, M.Wood, "c", A(0, 0, R(90)))
	-- branches: two crossed layers a step, smaller and smaller, each hanging a little differently
	local turn, wide = k(0, 89), k(85, 118) / 100
	for i = 0, 9 do
		local w = (10.5 - i * 0.98) * wide
		local y = 4.5 + i * (h - 5) / 10
		for j = 0, 1 do
			b(w * (1 - j * 0.14), 1.1 + (9 - i) * 0.07, w * 0.42, 0, y + j * 0.9, 0, if (i + j) % 3 == 0 then 0x2b3b2f else 0x223026, M.Grass, nil, A(R(k(-6, 6)), R(turn + i * 37 + j * 90), R(k(-7, 7)))).CanCollide = false
		end
	end
end)
prop("rock", 1, 1, {}, function(b, k)
	b(3.4, 2.4, 3, 0, 0.8, 0, 0x3d4140, M.Slate, nil, A(R(k(-20, 20)), R(k(0, 90)), R(k(-15, 15))))
	b(1.8, 1.6, 1.8, 1.2, 0.5, -1, 0x353938, M.Slate, nil, A(R(k(-20, 20)), R(k(0, 90)), 0))
end)
prop("fence", 1, 1, { wall = true, slim = true }, function(b)
	for _, x in { -1.9, 1.9 } do
		b(0.25, 9, 0.25, x, 4.5, 1.8, RUST, M.CorrodedMetal)
	end
	local n = b(4, 8, 0.1, 0, 4.2, 1.8, 0x5a615f, M.DiamondPlate)
	n.Transparency, n.CanCollide = 0.6, true
	b(4, 0.1, 0.1, 0, 8.6, 1.5, STEEL, M.Metal)
	b(4, 0.1, 0.1, 0, 9, 1.8, STEEL, M.Metal)
end)
prop("car", 2, 3, { }, function(b)
	local body = 0x46525c
	b(6, 1.2, 11.4, 0, 1.7, 0, body, M.Metal)
	b(5.8, 0.6, 3.4, 0, 2.55, -3.9, body, M.Metal, nil, A(R(3), 0, 0))
	b(5.8, 0.6, 2, 0, 2.55, 4.6, body, M.Metal)
	b(6.1, 0.35, 0.5, 0, 1.3, -5.8, 0x8f9694, M.Metal)
	b(6.1, 0.35, 0.5, 0, 1.3, 5.8, 0x8f9694, M.Metal)
	b(2.6, 0.5, 0.1, 0, 1.9, -5.72, 0x15181a)
	for _, x in { -2.62, 2.62 } do -- posts, windows, lights at the back
		b(0.2, 1.8, 0.22, x, 3.5, -2, body, M.Metal, nil, A(R(28), 0, 0))
		b(0.2, 1.7, 0.22, x, 3.5, 0.9, body, M.Metal)
		b(0.2, 1.8, 0.22, x, 3.5, 3.5, body, M.Metal, nil, A(R(-24), 0, 0))
		b(0.12, 1.5, 5.4, x, 3.5, 0.8, 0x1c2428, M.Glass).Transparency = 0.55
		b(0.9, 0.45, 0.1, x * 0.88, 2.2, 5.74, 0x8a1e14, M.Neon)
	end
	b(5, 1.9, 0.08, 0, 3.5, -2.05, 0x1c2428, M.Glass, nil, A(R(28), 0, 0)).Transparency = 0.72
	b(5, 1.9, 0.08, 0, 3.5, 3.55, 0x1c2428, M.Glass, nil, A(R(-24), 0, 0)).Transparency = 0.6
	b(5.4, 0.2, 4.2, 0, 4.4, 0.8, body, M.Metal)
	b(5, 0.5, 0.9, 0, 2.95, -1.9, 0x1a1b1c)
	b(0.12, 1.2, 1.2, -1.3, 3.1, -1.2, 0x101112, nil, "c", A(0, R(90), R(20)))
	b(0.9, 0.3, 0.05, 0.4, 3, -1.42, 0x5f8a62, M.Neon)
	for _, x in { -1.4, 1.4 } do
		b(1.9, 0.5, 1.8, x, 2.4, 0.6, 0x3a332c, M.Fabric)
		b(1.9, 1.9, 0.4, x, 3.2, 1.6, 0x3a332c, M.Fabric)
	end
	for _, x in { -2.8, 2.8 } do
		for _, z in { -3.6, 3.6 } do
			b(0.8, 2.2, 2.2, x, 1.1, z, BLACK, M.SmoothPlastic, "c")
		end
		local s = Instance.new("SpotLight")
		s.Angle, s.Range, s.Brightness, s.Color, s.Shadows = 74, 60, 3, Kit.rgb(0xffe6b4), x > 0
		s.Parent = b(1, 0.6, 0.1, x * 0.72, 2.1, -5.75, 0xfff0c8, M.Neon)
	end
end)
prop("lamppost", 1, 1, {}, function(b)
	b(0.4, 14, 0.4, 0, 7, 0, 0x33393a, M.Metal)
	b(0.3, 0.3, 3, 0, 13.8, -1.4, 0x33393a, M.Metal)
	Kit.lamp(b(0.8, 0.25, 1.6, 0, 13.6, -2.4, 0xffd9a0, M.Neon), 0xffcf90, 48, 1.3)
end)
prop("bunker", 3, 2, { hero = true }, function(b)
	b(12, 11, 1, 0, 5.5, 3.4, 0x4a4f4d, M.Concrete)
	b(3.6, 11, 7, -4.2, 5.5, 0, 0x4a4f4d, M.Concrete)
	b(3.6, 11, 7, 4.2, 5.5, 0, 0x4a4f4d, M.Concrete)
	b(13, 1.4, 8.4, 0, 11.4, -0.3, 0x3f4442, M.Concrete)
	Kit.text(b(4.6, 1.4, 0.1, 0, 10, -3.6, 0x3a3f3d, M.Metal), "SITE 09", 0xb9a24a, 1)
	b(4.8, 9, 0.4, 0, 4.5, -1.4, 0x5a5f5a, M.DiamondPlate).Name = "Screen"
	Kit.lamp(b(1.4, 0.3, 0.5, 0, 9, -2.2, 0xffb070, M.Neon), 0xffa860, 30, 1.2)
end)
P.PALETTE = { WOOD = WOOD, PAPER = PAPER, GLASS = GLASS }
return P
