--!nonstrict
-- What a soldier can put up with the hammer, and where it goes. The client uses aim() for the
-- see-through preview and the server uses the same aim() for the real thing, so they agree.
-- Walls, floors and ramps snap to a grid of 5 studs and stack in storeys of 10.
local Structures = require(script.Parent.Parent.World.Structures)
local B = {}
B.REACH = 24
B.STOREY = 10
B.MAX_OWN = 30 -- pieces one player can have standing
B.MAX_SIDE = 130
B.MAX_GUNS, B.MAX_GUNS_SIDE = 2, 6 -- turrets: one player, one side

local WOOD, DARK, STEEL, SAND, YELLOW = { 206, 166, 116 }, { 142, 102, 68 }, { 128, 136, 148 }, { 202, 178, 128 }, { 246, 190, 44 }
local CROSS = { 236, 72, 62 }

-- size: the space it needs (studs). free: stands anywhere, else it snaps to the grid.
-- ahead: how far in front of the aiming point its middle goes
local LIST = {
	{ id = "Sandbags", name = "Sandbags", cost = 8, size = Vector3.new(9, 4, 3), free = true, make = function(st)
		for i = -1, 1 do
			st.box("wall", i * 3, 0.9, 0, 3.1, 2.4, 2.8, "Fabric", SAND, 1, { 0, i * 4, 0 })
		end
		st.box("wall", -1.5, 2.9, 0, 3, 1.7, 2.4, "Fabric", { 214, 190, 142 }, 1, { 0, 3, 0 }).box("wall", 1.5, 2.9, 0, 3, 1.7, 2.4, "Fabric", { 192, 166, 118 }, 1, { 0, -3, 0 })
	end, hp = 2.4 },
	{ id = "Wall", name = "Wood wall", cost = 10, size = Vector3.new(10, 10, 1), make = function(st)
		st.box("wall", 0, 4.25, 0, 10, 11.5, 0.7, "WoodPlanks", WOOD)
		st.box("deco", 0, 2.4, 0, 10.02, 0.9, 1.1, "Wood", DARK).box("deco", 0, 7.8, 0, 10.02, 0.9, 1.1, "Wood", DARK)
	end, hp = 1.6 },
	{ id = "Window", name = "Window wall", cost = 10, size = Vector3.new(10, 10, 1), make = function(st)
		st.box("wall", 0, 1, 0, 10, 5, 0.7, "WoodPlanks", WOOD).box("wall", 0, 8.75, 0, 10, 2.5, 0.7, "WoodPlanks", WOOD)
		st.box("wall", -3.75, 5.5, 0, 2.5, 4, 0.7, "WoodPlanks", WOOD).box("wall", 3.75, 5.5, 0, 2.5, 4, 0.7, "WoodPlanks", WOOD)
		st.box("deco", 0, 3.5, 0, 5.6, 0.5, 1.4, "Wood", DARK)
	end, hp = 1.6 },
	{ id = "Door", name = "Doorway", cost = 8, size = Vector3.new(10, 10, 1), make = function(st)
		st.box("wall", -3.5, 4.25, 0, 3, 11.5, 0.7, "WoodPlanks", WOOD).box("wall", 3.5, 4.25, 0, 3, 11.5, 0.7, "WoodPlanks", WOOD).box("wall", 0, 9, 0, 4, 2, 0.7, "WoodPlanks", WOOD)
		st.box("deco", 0, 7.9, 0, 4.4, 0.4, 1.2, "Wood", DARK)
	end, hp = 1.6 },
	{ id = "Floor", name = "Floor / roof", cost = 10, size = Vector3.new(10, 1, 10), ahead = 5, make = function(st)
		st.box("wall", 0, 0, 0, 10, 0.8, 10, "WoodPlanks", WOOD)
		st.box("deco", -4.6, -0.5, 0, 0.7, 0.6, 9.9, "Wood", DARK).box("deco", 4.6, -0.5, 0, 0.7, 0.6, 9.9, "Wood", DARK)
	end, hp = 1.6 },
	{ id = "Ramp", name = "Ramp", cost = 10, size = Vector3.new(10, 10, 10), ahead = 5, make = function(st)
		st.box("wall", 0, 4.75, 0, 9.6, 0.8, 14.4, "WoodPlanks", WOOD, 1, { 45, 0, 0 })
		st.box("deco", -4.5, 4.4, 0, 0.6, 0.9, 14, "Wood", DARK, 1, { 45, 0, 0 }).box("deco", 4.5, 4.4, 0, 0.6, 0.9, 14, "Wood", DARK, 1, { 45, 0, 0 })
	end, hp = 1.6 },
	{ id = "Steel", name = "Steel wall", cost = 28, size = Vector3.new(10, 10, 1), make = function(st)
		st.box("wall", 0, 4.25, 0, 10, 11.5, 0.9, "DiamondPlate", STEEL)
		st.box("deco", -4.5, 4.4, 0, 0.8, 11.4, 1.4, "Metal", { 92, 100, 114 }).box("deco", 4.5, 4.4, 0, 0.8, 11.4, 1.4, "Metal", { 92, 100, 114 }).box("deco", 0, 9.3, 0, 8, 0.8, 1.2, "Metal", YELLOW)
	end, hp = 9 },
	{ id = "Hedgehog", name = "Tank stopper", cost = 14, size = Vector3.new(6, 6, 6), free = true, make = function(st)
		for i = 0, 2 do
			st.box("wall", 0, 2.6, 0, 0.9, 8.4, 0.9, "Metal", if i == 0 then YELLOW else { 150, 86, 62 }, 1, { 45, i * 120, 35 })
		end
	end, hp = 12 },
	{ id = "Wire", name = "Barbed wire", cost = 8, size = Vector3.new(10, 4, 3), free = true, make = function(st)
		for i = -1, 1 do
			st.box("deco", i * 4.4, 1.4, 0, 0.5, 4.4, 0.5, "Wood", DARK, 1, { 32, 0, 0 }).box("wall", i * 4.4, 1.4, 0, 0.5, 4.4, 0.5, "Wood", DARK, 1, { -32, 0, 0 })
		end
		for i = 0, 3 do
			st.box("deco", 0, 0.7 + i * 0.85, if i % 2 == 0 then 0.8 else -0.8, 10, 0.16, 0.16, "Metal", STEEL)
		end
	end, hp = 1 },
	{ id = "Tower", name = "Watchtower", cost = 45, size = Vector3.new(9, 21, 9), free = true, ahead = 3, make = function(st)
		for i = 0, 3 do
			local x, z = if i % 2 == 0 then -3.8 else 3.8, if i < 2 then -3.8 else 3.8
			st.box("wall", x, 8, z, 0.9, 20, 0.9, "Wood", DARK).box("deco", x, 18.6, z, 0.6, 6, 0.6, "Wood", DARK)
		end
		-- the platform leaves a gap at the back for the ladder
		st.box("wall", 0, 14.4, -1.3, 9.4, 0.8, 6.8, "WoodPlanks", WOOD).box("wall", -3, 14.4, 3.4, 3.4, 0.8, 2.6, "WoodPlanks", WOOD).box("wall", 3, 14.4, 3.4, 3.4, 0.8, 2.6, "WoodPlanks", WOOD)
		st.box("wall", 0, 16.4, -4.4, 9.4, 3, 0.6, "WoodPlanks", WOOD).box("wall", -4.4, 16.4, 0, 0.6, 3, 8.6, "WoodPlanks", WOOD).box("wall", 4.4, 16.4, 0, 0.6, 3, 8.6, "WoodPlanks", WOOD)
		st.box("deco", 0, 21.8, 0, 10.4, 0.7, 10.4, "WoodPlanks", CROSS)
		st.box("deco", 0, 7.8, 4.4, 2, 16, 2, "Wood", YELLOW, 1, nil, "Truss")
	end, hp = 1.8 },
	{ id = "Bunker", name = "Steel bunker", cost = 80, size = Vector3.new(14, 9, 12), free = true, ahead = 6, make = function(st)
		local c, d = { 164, 168, 160 }, { 132, 138, 134 }
		st.box("wall", 0, 1, -5.4, 14, 5, 1.4, "Concrete", c).box("wall", 0, 7.4, -5.4, 14, 2, 1.4, "Concrete", c) -- a firing slit between them
		st.box("wall", -6.3, 3.4, 0, 1.4, 10, 12, "Concrete", c).box("wall", 6.3, 3.4, 0, 1.4, 10, 12, "Concrete", c)
		st.box("wall", -4.4, 3.4, 5.4, 4, 10, 1.4, "Concrete", c).box("wall", 4.4, 3.4, 5.4, 4, 10, 1.4, "Concrete", c)
		st.box("wall", 0, 9, 0, 15.4, 1.4, 13.4, "Concrete", d).box("deco", 0, 9.9, 0, 12, 0.6, 10, "Concrete", { 122, 160, 88 })
	end, hp = 7 },
	{ id = "Crate", name = "Supply crate", cost = 40, size = Vector3.new(4, 4, 4), free = true, make = function(st)
		st.box("wall", 0, 1.5, 0, 4.4, 3.4, 3.4, "WoodPlanks", { 118, 146, 82 })
		st.box("deco", 0, 3.3, 0, 4.6, 0.5, 3.6, "Wood", DARK).box("deco", 0, 1.7, 1.74, 1.9, 0.7, 0.1, "SmoothPlastic", { 250, 250, 246 }).box("deco", 0, 1.7, 1.75, 0.7, 1.9, 0.1, "SmoothPlastic", { 250, 250, 246 })
	end, hp = 1.2 },
	{ id = "Sentry", name = "Sentry gun", cost = 90, size = Vector3.new(5, 7, 5), free = true, turret = "gun", text = "Shoots at enemy soldiers and light vehicles by itself", make = function(st)
		for i = 0, 2 do
			local a = i * math.pi * 2 / 3
			st.box("wall", math.sin(a) * 1.3, 1.1, math.cos(a) * 1.3, 0.5, 3.4, 0.5, "Metal", { 92, 100, 114 }, 1, { math.deg(math.cos(a) * -0.6), 0, math.deg(math.sin(a) * 0.6) })
		end
		st.cyl("wall", 0, 2.9, 0, 0.6, 1.4, "Metal", STEEL)
		local function head(...)
			st.box(...)
			st.parts[#st.parts].head = true
		end
		head("wall", 0, 4.4, 0, 2.2, 1.9, 2.6, "Metal", { 112, 126, 74 })
		head("deco", 0, 5.5, 0.2, 1.4, 0.4, 1.6, "Metal", YELLOW)
		head("deco", -0.45, 4.4, -2.6, 0.34, 0.34, 3, "Metal", { 52, 56, 64 })
		head("deco", 0.45, 4.4, -2.6, 0.34, 0.34, 3, "Metal", { 52, 56, 64 })
		head("deco", 1.5, 4.2, 0.1, 0.9, 1.4, 1.7, "Metal", { 74, 86, 54 })
		head("deco", -1.25, 4.9, -0.7, 0.4, 0.6, 0.9, "Neon", { 255, 70, 56 })
	end, hp = 1.5 },
	{ id = "AATurret", name = "Missile turret", cost = 100, size = Vector3.new(6, 8, 6), free = true, turret = "missile", text = "Heat-seeking missiles against aircraft", make = function(st)
		st.box("wall", 0, 0.7, 0, 5.4, 1.8, 5.4, "Metal", { 92, 100, 114 }).cyl("wall", 0, 2.4, 0, 1.1, 2, "Metal", STEEL)
		local function head(...)
			st.box(...)
			st.parts[#st.parts].head = true
		end
		head("wall", 0, 4.6, 0, 1.6, 2.6, 2.2, "Metal", { 112, 126, 74 })
		for _, x in { -1.8, 1.8 } do
			for _, y in { 4, 5.5 } do
				head("deco", x, y, -0.3, 1.3, 1.3, 4.6, "Metal", { 226, 230, 236 })
				head("deco", x, y, -2.7, 1, 1, 0.5, "Metal", CROSS)
			end
		end
		head("deco", 0, 6.3, 0, 1.2, 0.8, 1.2, "Neon", { 90, 200, 255 })
	end, hp = 2 },
	{ id = "Mine", name = "Anti-tank mine", cost = 30, size = Vector3.new(3, 1, 3), free = true, make = function(st)
		st.cyl("deco", 0, 0.3, 0, 1.5, 0.8, "Metal", { 104, 118, 70 }).cyl("deco", 0, 0.8, 0, 0.6, 0.3, "Metal", CROSS)
	end, hp = 0.3 },
}
B.LIST = LIST
for i, p in LIST do
	p.index = i
	B[p.id] = p
end

local shapes = {}
function B.shape(id: string)
	local s = shapes[id]
	if not s then
		s = Structures.new(B[id].name, B[id].hp)
		B[id].make(s)
		shapes[id] = s
	end
	return s
end

-- the built piece a part belongs to
function B.of(part: Instance?)
	local m = part and part:FindFirstAncestorOfClass("Model")
	return if m and m:GetAttribute("Built") then m else nil
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.IgnoreWater = false

-- Where piece p goes when looking along dir from origin. turns: steps of 45 degrees.
-- Returns its frame, or nil and what is wrong.
function B.aim(p, origin: Vector3, dir: Vector3, turns: number, ignore: { Instance }): (CFrame?, string?)
	params.FilterDescendantsInstances = ignore
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude < 0.02 then
		return nil, "Look where you want to build."
	end
	flat = flat.Unit
	local hit = workspace:Raycast(origin, dir * B.REACH, params)
	local pos
	if hit then
		pos = hit.Position
	else -- nothing in reach: the ground below the far end
		hit = workspace:Raycast(origin + dir * (B.REACH * 0.8), Vector3.new(0, -30, 0), params)
		if not hit then
			return nil, "Too far away."
		end
		pos = hit.Position
	end
	local part = hit.Instance
	if hit.Material == Enum.Material.Water then
		return nil, "You cannot build on water."
	end
	local m = part:FindFirstAncestorOfClass("Model")
	if m and (m.Name == "Runway" or m.Name == "Helipad") then
		return nil, "Keep the runway free."
	elseif m and (m:FindFirstChildOfClass("Humanoid") or m:GetAttribute("Type")) then
		return nil, "Something is in the way."
	end
	local built = B.of(part)
	pos += flat * (p.ahead or 0)
	local yaw = math.atan2(-flat.X, -flat.Z)
	local y = pos.Y
	if p.free then
		if hit.Normal.Y < 0.6 then
			return nil, "This needs flat ground."
		end
		yaw = math.floor(yaw / math.rad(15) + 0.5) * math.rad(15) + turns * math.pi / 4
	else
		yaw = (math.floor(yaw / (math.pi / 2) + 0.5) + turns) * math.pi / 2
		pos = Vector3.new(math.floor(pos.X / 5 + 0.5) * 5, y, math.floor(pos.Z / 5 + 0.5) * 5)
		if built and not B[built:GetAttribute("Built")].free then -- in line with its neighbour, storey by storey
			local base = built:GetAttribute("Base")
			y = base + math.floor((hit.Position.Y - base) / B.STOREY + 0.5) * B.STOREY
		else
			y = math.floor(y * 2 + 0.5) / 2
		end
	end
	return CFrame.new(pos.X, y, pos.Z) * CFrame.Angles(0, yaw, 0), nil
end

return B
