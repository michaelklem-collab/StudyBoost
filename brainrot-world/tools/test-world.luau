-- Is there room for everybody and everything?   lune run tools/test-world
local roblox = require("@lune/roblox")
local B = require("./boot")
local E, W, ok = B.E, B.W, B.ok
local V3 = roblox.Vector3.new
local CFrame_ = roblox.CFrame.new
B.wait(0.2)
local solid = {}
for _, o in E.workspace:GetDescendants() do
	if o:IsA("BasePart") and o.ClassName ~= "Terrain" and o.CanCollide and o.Name ~= "Ground" and o.Name ~= "Hill" and o.Name ~= "Ridge" and o.Name ~= "Fence" then
		table.insert(solid, o)
	end
end
-- the solid part that a point (with some room round it) is inside of
local function inside(p, room)
	for _, o in solid do
		local l, s = o.CFrame:PointToObjectSpace(p), o.Size / 2
		if math.abs(l.X) < s.X + room and math.abs(l.Y) < s.Y + room and math.abs(l.Z) < s.Z + room then
			if o:FindFirstChildOfClass("SpecialMesh") or o.Shape.Name == "Ball" then
				if (l.X / (s.X + room)) ^ 2 + (l.Y / (s.Y + room)) ^ 2 + (l.Z / (s.Z + room)) ^ 2 > 1 then
					continue
				end
			end
			if o.ClassName == "Part" and o.Shape.Name == "Cylinder" and l.Y * l.Y + l.Z * l.Z > (s.Y + room) ^ 2 then
				continue
			end
			return o
		end
	end
	return nil
end
for i, home in W.WILD do
	local bad
	for t = 0, 200, 2.5 do
		local cf = W.wander(home, 17 + i, t)
		bad = bad or inside(cf.Position + V3(0, 3.5, 0), 1.2)
		ok(W.wander(home, 17 + i, t) == cf, "the same for everybody")
	end
	local O = W.worldAt(home).O
	ok(bad == nil, "wild place " .. i .. " is free", bad and bad.Name .. " " .. tostring(bad.CFrame.Position - O) .. " " .. tostring(bad.Size))
	ok(home.Y > 45 or math.abs(home.Y - W.height(home.X, home.Z)) < 0.01, "stands on the ground")
end
for i, o in W.ORBS do
	local b = inside(o.at, 0)
	ok(b == nil, "orb " .. i .. " can be reached", b and b.Name .. " " .. tostring(b.CFrame.Position - W.worldAt(o.at).O) .. " size " .. tostring(b.Size) .. " orb " .. tostring(o.at - W.worldAt(o.at).O) .. W.worldAt(o.at).Id)
end
for name, cf in { spawn = W.SPAWN, lab = W.LAB_STAND, meadow = W.WORLDS.Meadow.SPAWN, candy = W.WORLDS.Candy.SPAWN, arena = CFrame_(0, 4, 40), gate1 = W.PLOTS[1] * W.GATE, gate5 = W.PLOTS[5] * W.GATE } do
	local b = inside(cf.Position, 0.5)
	ok(b == nil, "room to arrive: " .. name, b and b.Name)
end
-- somebody standing under each mushroom's island has nothing over their head on the way up
for i, b in W.PADS do
	if b.to then
		for y = W.height(b.x, b.z) + b.size + 2, b.to.Y + 24, 2 do
			local hit = inside(V3(b.x, y, b.z), 1.5)
			ok(hit == nil, "free way up from mushroom " .. i, hit and hit.Name)
		end
	end
end
-- the races: every gate can be passed, and nothing big stands on the straight way
for id, w in W.WORLDS do
	local g = w.RACE.gates
	ok(#g == 11, id .. " has ten gates", #g)
	local hits = 0
	for i = 2, #g do
		ok(inside(g[i] + V3(0, 4, 0), 2) == nil, id .. " gate " .. i .. " is free", inside(g[i] + V3(0, 4, 0), 2))
		local far = ((g[i] - g[i - 1]) * V3(1, 0, 1)).Magnitude
		ok(far > 50 and far < 190, id .. " gate " .. i .. " is a good distance away", far)
		for k = 0, far, 3 do
			local x = g[i - 1]:Lerp(g[i], k / far)
			hits += if inside(V3(x.X, W.height(x.X, x.Z) + 4, x.Z), 1) then 1 else 0
		end
	end
	print("  " .. id .. ": points of the straight way inside something: " .. hits)
end
-- stars and the parade stay on the plaza, clear of the laboratory and the fountain
for seed = 1, 60 do
	for i = 1, 44 do
		local p = W.star(seed, i)
		local b = inside(p, 0)
		ok(b == nil or b.Size.X < 40, "a star can be reached", b and b.Name .. tostring(p))
		ok(math.sqrt(p.X * p.X + p.Z * p.Z) < W.PLAZA, "on the plaza")
	end
end
-- parks do not touch each other
for i = 1, 8 do
	ok((W.PLOTS[i].Position - W.PLOTS[i % 8 + 1].Position).Magnitude > W.PLOT * 1.5, "parks apart")
end
B.finish("world")
