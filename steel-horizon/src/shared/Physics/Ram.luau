--!nonstrict
-- What happens when a moving vehicle meets something solid. The owner of a vehicle uses
-- sweep() to see what is about to be hit; energy decides whether the wall or the vehicle wins.
local Rig = require(script.Parent.Rig)
local Ram = {}

-- energy it takes to knock one building part out, in tonne * studs^2 / s^2
local COST = { glass = 40, lamp = 60, deco = 480, fuel = 700, roof = 2000, wall = 2700, slab = 6200 }
-- share of a vehicle's own hit points lost for every wall it goes through
local TOLL = { car = 0.11, apc = 0.035, ifv = 0.02, tank = 0.008, boat = 0.03, heli = 0.5, jet = 1 }
local TOUGH = { car = 1, apc = 1.6, ifv = 1.9, tank = 2.6, boat = 1.5 }
Ram.COST = COST

function Ram.cost(part): number?
	local c = COST[part.Name]
	if not c then
		return nil
	end
	local s = part.Size
	return c * math.clamp(s.X * s.Y * s.Z / 70, 0.25, 2.2)
end

function Ram.toll(d, spent: number): number
	return d.hp * (TOLL[d.class] or 0.05) * spent / COST.wall
end

-- hit points lost when the velocity changes by dv studs/s in one blow
function Ram.crash(d, dv: Vector3): number
	local e = math.sqrt(dv.X * dv.X + dv.Z * dv.Z + (dv.Y * 0.45) ^ 2) - 13
	if e <= 0 then
		return 0
	end
	return d.hp * 0.5 * (e / 42) ^ 1.6 / (TOUGH[d.class] or 1)
end

local params = OverlapParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.MaxParts = 24

-- Returns the parts the hull is about to run through, the speed factor left afterwards, and
-- the one part that will stop it (with how badly it is cracked), if any.
function Ram.sweep(id: string, d, cf: CFrame, vel: Vector3, dt: number)
	local speed = vel.Magnitude
	if speed < 9 then
		return nil
	end
	local map = workspace:FindFirstChild("Map")
	if not map then
		return nil
	end
	params.FilterDescendantsInstances = { map }
	local hull = Rig.get(id, d).hull[1]
	local dir = vel / speed
	local reach = speed * math.max(dt, 1 / 30) * 1.6 + 1.2
	local box = cf * CFrame.new(hull[1])
	local found = workspace:GetPartBoundsInBox(box + dir * reach * 0.5, hull[2] + Vector3.new(0.6, 0, reach), params)
	if #found == 0 then
		return nil
	end
	local floorY = box.Position.Y - hull[2].Y * 0.5 * math.abs(cf.UpVector.Y)
	local list = {}
	for _, p in found do
		local cost = p.CanCollide and Ram.cost(p)
		if cost then
			local s, c = p.Size / 2, p.CFrame
			local top = c.Position.Y + math.abs(c.RightVector.Y) * s.X + math.abs(c.UpVector.Y) * s.Y + math.abs(c.LookVector.Y) * s.Z
			local l = c:PointToObjectSpace(box.Position)
			local near = c:PointToWorldSpace(Vector3.new(math.clamp(l.X, -s.X, s.X), math.clamp(l.Y, -s.Y, s.Y), math.clamp(l.Z, -s.Z, s.Z)))
			local ahead = (near - box.Position):Dot(dir)
			if top > floorY + 1.2 and ahead > 0 then -- not what we are driving on, not behind us
				table.insert(list, { p, cost, ahead })
			end
		end
	end
	if #list == 0 then
		return nil
	end
	table.sort(list, function(a, b)
		return a[3] < b[3]
	end)
	local m = d.mass / 10
	local energy = 0.5 * m * speed * speed
	local start = energy
	local through, stopper, crack = {}, nil, 0
	for _, e in list do
		if energy > e[2] then
			energy -= e[2]
			table.insert(through, e[1])
		else
			stopper, crack = e[1], energy / e[2]
			break
		end
	end
	return through, math.sqrt(energy / start), stopper, crack
end

return Ram
