--!strict
-- What rooms are made of. The station is two-tone institution paint over concrete:
-- sick greens and creams above, colder and rougher the deeper you go.

local M = Enum.Material
local rgb = Color3.fromRGB

local Looks: { [string]: any } = {}

local PIPE = rgb(92, 84, 72)

local function pipes(b: any, room: any, count: number, rusty: boolean?)
	-- Along the longer side, up in the corner, with a flange every few studs.
	local long = room.w >= room.d
	local length = if long then room.w else room.d
	for i = 1, count do
		local size = if i % 3 == 1 then 0.8 elseif i % 3 == 2 then 0.45 else 0.3
		local side = 0.7 + (i - 1) * 0.95
		local at = room.center + (if long then Vector3.new(0, room.h - 0.75, -room.d / 2 + side) else Vector3.new(-room.w / 2 + side, room.h - 0.75, 0))
		local turn = if long then CFrame.identity else CFrame.Angles(0, math.pi / 2, 0)
		local color = if i % 3 == 2 then rgb(116, 58, 40) else PIPE
		local pipe = b:part(room.model, Vector3.new(length, size, size), CFrame.new(at) * turn, color, if rusty then M.CorrodedMetal else M.Metal)
		pipe.Shape = Enum.PartType.Cylinder
		pipe.CastShadow = false
		if i % 3 == 1 then
			for k = 4, length - 2, 9 do
				local ring = b:part(room.model, Vector3.new(0.35, size + 0.3, size + 0.3), CFrame.new(at) * turn * CFrame.new(k - length / 2, 0, 0), PIPE:Lerp(Color3.new(), 0.3), M.Metal)
				ring.Shape = Enum.PartType.Cylinder
				ring.CastShadow = false
			end
		end
	end
end

local function beams(b: any, room: any, gap: number, size: number, color: Color3, material: Enum.Material)
	local long = room.w >= room.d
	local length = if long then room.w else room.d
	for k = gap / 2, length, gap do
		local off = k - length / 2
		local at = room.center + (if long then Vector3.new(off, room.h - size / 2, 0) else Vector3.new(0, room.h - size / 2, off))
		b:part(room.model, if long then Vector3.new(size * 0.8, size, room.d) else Vector3.new(room.w, size, size * 0.8), CFrame.new(at), color, material)
	end
end

-- A drop ceiling: thin lines making panels, a few panels gone or stained.
local function panels(b: any, room: any)
	local line = rgb(104, 102, 92)
	for x = 4, room.w - 1, 4 do
		b:part(room.model, Vector3.new(0.12, 0.08, room.d), CFrame.new(room.center + Vector3.new(x - room.w / 2, room.h - 0.03, 0)), line, M.Metal).CastShadow = false
	end
	for z = 4, room.d - 1, 4 do
		b:part(room.model, Vector3.new(room.w, 0.08, 0.12), CFrame.new(room.center + Vector3.new(0, room.h - 0.03, z - room.d / 2)), line, M.Metal).CastShadow = false
	end
	local seed = Random.new(math.floor(room.x * 7 + room.z * 13 + 991))
	for _ = 1, math.floor(room.w * room.d / 130) do
		local x, z = seed:NextInteger(0, math.max(0, room.w // 4 - 1)) * 4 + 2, seed:NextInteger(0, math.max(0, room.d // 4 - 1)) * 4 + 2
		local dark = seed:NextNumber() < 0.45
		b:part(
			room.model,
			Vector3.new(3.8, 0.04, 3.8),
			CFrame.new(room.center + Vector3.new(x - room.w / 2, room.h - 0.02, z - room.d / 2)),
			if dark then rgb(12, 12, 12) else rgb(112, 92, 62),
			M.Plaster
		).CastShadow =
			false
	end
end

-- Scuffs and stains low on the floor, so no two stretches look the same.
local function wear(b: any, room: any, color: Color3, amount: number)
	local seed = Random.new(math.floor(room.x * 31 + room.z * 17 + 77))
	for _ = 1, math.floor(room.w * room.d / 110 * amount) do
		local size = seed:NextNumber(1.2, 4.2)
		local at = room.center + Vector3.new((seed:NextNumber() - 0.5) * (room.w - size), 0.015, (seed:NextNumber() - 0.5) * (room.d - size))
		local spot = b:part(room.model, Vector3.new(0.03, size, size * seed:NextNumber(0.5, 1)), CFrame.new(at) * CFrame.Angles(0, seed:NextNumber() * 6, math.pi / 2), color, M.Slate)
		spot.Shape = Enum.PartType.Cylinder
		spot.Transparency = 0.55
		spot.CastShadow = false
	end
end

Looks.lobby = {
	floor = { M.Marble, rgb(96, 94, 84), 0.06 },
	low = { M.WoodPlanks, rgb(66, 46, 34) },
	high = { M.Plaster, rgb(132, 126, 104) },
	ceil = { M.Plaster, rgb(118, 114, 100) },
	band = 3.6,
	rail = rgb(44, 32, 24),
	skirt = rgb(30, 24, 20),
	cornice = rgb(88, 78, 60),
	reverb = "Hallway",
	step = "tile",
	dress = function(b: any, room: any)
		panels(b, room)
		wear(b, room, rgb(40, 38, 32), 1)
	end,
}

Looks.office = {
	floor = { M.Fabric, rgb(74, 66, 52) },
	high = { M.Plaster, rgb(138, 128, 102) },
	ceil = { M.Plaster, rgb(116, 112, 98) },
	skirt = rgb(48, 38, 30),
	cornice = rgb(96, 86, 68),
	reverb = "Room",
	step = "carpet",
	dress = function(b: any, room: any)
		panels(b, room)
		wear(b, room, rgb(34, 28, 22), 1)
	end,
}

Looks.hall = {
	floor = { M.CeramicTiles, rgb(92, 98, 86), 0.05 },
	low = { M.Concrete, rgb(48, 74, 68) },
	high = { M.Plaster, rgb(126, 128, 106) },
	ceil = { M.Plaster, rgb(104, 104, 92) },
	band = 4,
	rail = rgb(26, 40, 38),
	skirt = rgb(24, 28, 28),
	reverb = "Hallway",
	step = "tile",
	dress = function(b: any, room: any)
		pipes(b, room, 2)
		wear(b, room, rgb(36, 40, 34), 1.4)
	end,
}

Looks.lab = {
	floor = { M.CeramicTiles, rgb(128, 136, 126), 0.1 },
	low = { M.CeramicTiles, rgb(98, 128, 118) },
	high = { M.Plaster, rgb(146, 152, 138) },
	ceil = { M.Plaster, rgb(120, 124, 114) },
	band = 5,
	rail = rgb(52, 78, 72),
	skirt = rgb(48, 58, 54),
	reverb = "Bathroom",
	step = "tile",
	dress = function(b: any, room: any)
		panels(b, room)
		wear(b, room, rgb(74, 66, 44), 1)
	end,
}

Looks.cell = {
	floor = { M.Concrete, rgb(104, 106, 96) },
	low = { M.Concrete, rgb(120, 112, 84) },
	high = { M.Plaster, rgb(142, 138, 118) },
	ceil = { M.Concrete, rgb(110, 108, 96) },
	band = 3,
	rail = rgb(82, 74, 52),
	skirt = rgb(40, 38, 32),
	reverb = "Room",
	step = "concrete",
	dress = function(b: any, room: any)
		wear(b, room, rgb(46, 42, 34), 1)
	end,
}

Looks.service = {
	floor = { M.Concrete, rgb(70, 72, 68) },
	high = { M.Brick, rgb(82, 78, 70) },
	ceil = { M.Concrete, rgb(66, 66, 62) },
	skirt = rgb(150, 112, 34),
	reverb = "SewerPipe",
	step = "concrete",
	dress = function(b: any, room: any)
		pipes(b, room, 4, true)
		beams(b, room, 9, 0.9, rgb(58, 56, 52), M.Concrete)
		wear(b, room, rgb(28, 24, 18), 1.6)
	end,
}

Looks.tunnel = {
	floor = { M.Concrete, rgb(50, 52, 50), 0.12 },
	high = { M.Concrete, rgb(62, 64, 60) },
	ceil = { M.Concrete, rgb(48, 50, 48) },
	skirt = rgb(34, 38, 36),
	reverb = "SewerPipe",
	step = "wet",
	dress = function(b: any, room: any)
		pipes(b, room, 4, true)
		beams(b, room, 11, 1.3, rgb(50, 52, 50), M.Concrete)
		wear(b, room, rgb(16, 20, 20), 2)
	end,
}

Looks.radio = {
	floor = { M.WoodPlanks, rgb(66, 50, 38) },
	low = { M.WoodPlanks, rgb(74, 52, 36) },
	high = { M.Fabric, rgb(82, 40, 36) },
	ceil = { M.Plaster, rgb(62, 58, 52) },
	band = 3.2,
	rail = rgb(38, 28, 22),
	skirt = rgb(26, 20, 18),
	reverb = "CarpettedHallway",
	step = "wood",
	dress = function(b: any, room: any)
		beams(b, room, 10, 0.6, rgb(46, 40, 34), M.Wood)
	end,
}

Looks.server = {
	floor = { M.DiamondPlate, rgb(72, 76, 78) },
	high = { M.Metal, rgb(72, 80, 82) },
	ceil = { M.Metal, rgb(48, 52, 54) },
	skirt = rgb(30, 34, 36),
	reverb = "Hangar",
	step = "metal",
	dress = function(b: any, room: any)
		beams(b, room, 7, 0.6, rgb(40, 44, 46), M.Metal)
		pipes(b, room, 3)
	end,
}

-- What the place under the station looks like where nobody ever built anything.
Looks.deep = {
	floor = { M.Slate, rgb(24, 26, 30), 0.25 },
	high = { M.Basalt, rgb(30, 32, 38) },
	ceil = { M.Basalt, rgb(20, 22, 26) },
	reverb = "Cave",
	step = "water",
	dress = function(b: any, room: any)
		-- Broken teeth of rock round the edge, above and below.
		local seed = Random.new(math.floor(room.x * 3 + room.z * 5 + 4242))
		local around = 2 * (room.w + room.d)
		for k = 0, around, 5.5 do
			local x: number, z: number
			if k < room.w then
				x, z = k, 0
			elseif k < room.w + room.d then
				x, z = room.w, k - room.w
			elseif k < 2 * room.w + room.d then
				x, z = k - room.w - room.d, room.d
			else
				x, z = 0, k - 2 * room.w - room.d
			end
			local at = room.center + Vector3.new(x - room.w / 2, 0, z - room.d / 2)
			local tall = room.h * seed:NextNumber(0.35, 1)
			local rock = b:part(
				room.model,
				Vector3.new(seed:NextNumber(4, 7), tall, seed:NextNumber(3, 5)),
				CFrame.new(at + Vector3.new(0, tall / 2 - 1, 0)) * CFrame.Angles(seed:NextNumber(-0.12, 0.12), seed:NextNumber() * 6, seed:NextNumber(-0.12, 0.12)),
				rgb(26, 28, 34),
				M.Basalt
			)
			rock.CastShadow = false
		end
		for _ = 1, math.floor(room.w * room.d / 260) do
			local at = room.center + Vector3.new((seed:NextNumber() - 0.5) * room.w, room.h, (seed:NextNumber() - 0.5) * room.d)
			local long = seed:NextNumber(3, room.h * 0.45)
			local tip = b:part(
				room.model,
				Vector3.new(long, seed:NextNumber(1, 2.6), seed:NextNumber(1, 2.6)),
				CFrame.new(at - Vector3.new(0, long / 2, 0)) * CFrame.Angles(0, seed:NextNumber() * 6, math.pi / 2),
				rgb(24, 26, 32),
				M.Basalt
			)
			tip.Shape = Enum.PartType.Cylinder
			tip.CastShadow = false
		end
	end,
}

local function fence(b: any, room: any, side: string)
	local across = side == "n" or side == "s"
	local length = if across then room.w else room.d
	local wire = rgb(88, 94, 92)
	local at = room.center
		+ (
			if side == "n"
				then Vector3.new(0, 0, -room.d / 2)
				elseif side == "s" then Vector3.new(0, 0, room.d / 2)
				elseif side == "w" then Vector3.new(-room.w / 2, 0, 0)
				else Vector3.new(room.w / 2, 0, 0)
		)
	local turn = if across then CFrame.identity else CFrame.Angles(0, math.pi / 2, 0)
	-- Something solid you can see through.
	local first = if across then room.x else room.z
	local function block(from: number, to: number)
		if to - from < 0.1 then
			return
		end
		local off = (from + to) / 2 - first - length / 2
		local shift = if across then Vector3.new(off, 15, 0) else Vector3.new(0, 15, off)
		local stop = b:part(room.model, Vector3.new(to - from, 30, 0.4), CFrame.new(at + shift) * turn, wire, M.Metal, true)
		stop.Transparency = 1
		stop.CanQuery = false
		stop.CastShadow = false
	end
	local holes = table.clone(room.holes[side])
	table.sort(holes, function(p: any, q: any)
		return p.from < q.from
	end)
	local reached = first
	for _, hole: any in holes do
		block(reached, hole.from)
		reached = hole.to
	end
	block(reached, first + length)
	if #room.holes[side] > 0 then
		return
	end
	for k = 0, length, 8 do
		b:part(room.model, Vector3.new(0.3, 9, 0.3), CFrame.new(at + Vector3.new(0, 4.5, 0)) * turn * CFrame.new(k - length / 2, 0, 0), wire, M.Metal)
		b:part(room.model, Vector3.new(0.2, 1.6, 0.2), CFrame.new(at + Vector3.new(0, 9.5, 0)) * turn * CFrame.new(k - length / 2, 0, -0.45) * CFrame.Angles(0.6, 0, 0), wire, M.Metal)
	end
	for _, y in { 0.4, 4.5, 8.9 } do
		b:part(room.model, Vector3.new(length, 0.14, 0.14), CFrame.new(at + Vector3.new(0, y, 0)) * turn, wire, M.Metal)
	end
	for _, y in { 9.6, 10 } do
		b:part(room.model, Vector3.new(length, 0.08, 0.08), CFrame.new(at + Vector3.new(0, y, 0)) * turn * CFrame.new(0, 0, -0.4 - (y - 9.6)), rgb(110, 110, 104), M.Metal)
	end
	local mesh = b:part(room.model, Vector3.new(length, 8.5, 0.08), CFrame.new(at + Vector3.new(0, 4.6, 0)) * turn, wire, M.DiamondPlate)
	mesh.Transparency = 0.72
	mesh.CastShadow = false
end

-- Nothing at the edge but trees, and something that turns you back.
Looks.wood = {
	floor = { M.Grass, rgb(38, 44, 32) },
	high = { M.Concrete, rgb(80, 80, 74) },
	fence = function(b: any, room: any, side: string)
		local across = side == "n" or side == "s"
		local off = if side == "n"
			then Vector3.new(0, 30, -room.d / 2)
			elseif side == "s" then Vector3.new(0, 30, room.d / 2)
			elseif side == "w" then Vector3.new(-room.w / 2, 30, 0)
			else Vector3.new(room.w / 2, 30, 0)
		if #room.holes[side] > 0 then
			return -- something else stands on this side
		end
		local stop = b:part(room.model, if across then Vector3.new(room.w, 60, 1) else Vector3.new(1, 60, room.d), CFrame.new(room.center + off), rgb(0, 0, 0), M.SmoothPlastic, true)
		stop.Transparency = 1
		stop.CanQuery = false
		stop.CastShadow = false
	end,
	reverb = "Forest",
	step = "dirt",
}

-- Blackwater Halt: green tiles, cream paint, forty years of cigarettes.
Looks.halt = {
	floor = { M.CeramicTiles, rgb(112, 100, 80), 0.06 },
	low = { M.CeramicTiles, rgb(46, 78, 68) },
	high = { M.Plaster, rgb(164, 150, 116) },
	ceil = { M.Plaster, rgb(126, 116, 94) },
	band = 4.4,
	rail = rgb(92, 40, 32),
	skirt = rgb(30, 28, 26),
	cornice = rgb(92, 78, 56),
	reverb = "Hallway",
	step = "tile",
	dress = function(b: any, room: any)
		beams(b, room, 11, 0.7, rgb(82, 72, 56), M.Wood)
		wear(b, room, rgb(48, 40, 30), 0.8)
	end,
}

Looks.bus = {
	floor = { M.Rubber, rgb(44, 46, 48) },
	low = { M.Metal, rgb(48, 78, 70) },
	high = { M.Metal, rgb(170, 160, 128) },
	ceil = { M.Metal, rgb(150, 144, 122) },
	band = 3.6,
	rail = rgb(150, 116, 50),
	skirt = rgb(26, 26, 28),
	reverb = "Room",
	step = "metal",
}

Looks.yard = {
	floor = { M.Ground, rgb(58, 58, 48) },
	high = { M.Concrete, rgb(80, 80, 74) },
	fence = fence,
	reverb = "Plain",
	step = "dirt",
}

-- The same rooms the way they were, that last evening.
local function warm(look: any): any
	local new = table.clone(look)
	for _, key in { "floor", "low", "high", "ceil" } do
		if new[key] then
			new[key] = { new[key][1], new[key][2]:Lerp(rgb(236, 214, 170), 0.28), 0.08 }
		end
	end
	return new
end
Looks.lobby97 = warm(Looks.lobby)
Looks.office97 = warm(Looks.office)
Looks.hall97 = warm(Looks.hall)
for _, id in { "lobby", "office", "hall" } do
	Looks[id .. "97"].dress = function(b: any, room: any)
		panels(b, room)
	end
end

return Looks
