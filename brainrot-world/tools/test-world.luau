-- Is there room for everybody and everything?   lune run tools/test-world
local roblox = require("@lune/roblox")
local B = require("./boot")
local E, W, ok = B.E, B.W, B.ok
local V3 = roblox.Vector3.new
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
	ok(bad == nil, "wild place " .. i .. " is free", bad and bad.Name .. " " .. tostring(bad.CFrame.Position - W.MEADOW) .. " " .. tostring(bad.Size))
	ok(home.Y > 45 or math.abs(home.Y - W.height(home.X, home.Z)) < 0.01, "stands on the ground")
end
for i, o in W.ORBS do
	local b = inside(o.at, 0)
	ok(b == nil, "orb " .. i .. " can be reached", b and b.Name .. " " .. tostring(b.CFrame.Position - W.MEADOW))
end
for name, cf in { spawn = W.SPAWN, lab = W.LAB_STAND, meadow = W.MEADOW_SPAWN, gate1 = W.PLOTS[1] * W.GATE, gate5 = W.PLOTS[5] * W.GATE } do
	local b = inside(cf.Position, 0.5)
	ok(b == nil, "room to arrive: " .. name, b and b.Name)
end
-- somebody standing under each mushroom's island has nothing over their head on the way up
for i, q in W.ISLANDS do
	local b = W.BOUNCERS[i]
	for y = W.height(W.MEADOW.X + b[1], W.MEADOW.Z + b[2]) + b[3] + 2, q[2] + 24, 2 do
		local hit = inside(W.MEADOW + V3(b[1], y, b[2]), 1.5)
		ok(hit == nil, "free way up to island " .. i, hit and hit.Name)
	end
end
-- parks do not touch each other
for i = 1, 8 do
	ok((W.PLOTS[i].Position - W.PLOTS[i % 8 + 1].Position).Magnitude > W.PLOT * 1.5, "parks apart")
end
B.finish("world")
