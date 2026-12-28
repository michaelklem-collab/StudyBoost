--!strict
-- The lobby. A lay-by with a fire, a gate at the end of the track, and beside it Blackwater
-- Halt: a night-bus station with four buses waiting. Walk onto one and you're in its crew.
-- It's the safe place. There is one more sleeping bag than there should be.

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Goals = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Goals)
local Lore = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Lore)
local Build = require(script.Parent.Build)

local rgb = Color3.fromRGB
local M = Enum.Material
local V, C = Vector3.new, CFrame.new

local Lobby = {}

Lobby.BAYS = 4
Lobby.level = nil :: any

local ORIGIN = V(0, 0, 0)
local BRICK, CREAM, GREEN, DARK, STEEL = rgb(98, 62, 48), rgb(176, 166, 136), rgb(40, 66, 58), rgb(34, 36, 36), rgb(112, 116, 110)
local AMBER = rgb(255, 184, 92)

-- Draws boxes measured from one place.
local function pen(b: any, parent: Instance, at: CFrame)
	return function(sx: number, sy: number, sz: number, x: number, y: number, z: number, color: Color3, material: Enum.Material, solid: boolean?): Part
		return b:part(parent, V(sx, sy, sz), at * C(x, y, z), color, material, solid)
	end
end

-- Words the server changes later. Their size is chosen here and stays.
local function live(b: any, parent: Instance, at: CFrame, w: number, h: number, size: number, extra: any): TextLabel
	local sheet = b:text(parent, at, w, h, "", extra)
	local label = sheet:FindFirstChildWhichIsA("TextLabel", true) :: TextLabel
	label.TextSize = size
	return label
end

-- The lay-by ----------------------------------------------------------------------------------------

local function layby(b: any)
	b:room("layby", -70, -60, 110, 110, "wood", { open = true, h = 60, name = "The Lay-by" })
	local model = b.rooms.layby.model
	local function part(size: Vector3, x: number, y: number, z: number, color: Color3, material: Enum.Material, turn: number?)
		return b:part(model, size, C(ORIGIN + V(x, y, z)) * CFrame.Angles(0, math.rad(turn or 0), 0), color, material)
	end
	-- Where the ground goes on without you.
	part(V(90, 1, 140), 85, -0.54, 0, rgb(38, 44, 32), M.Grass)
	-- The road, and the bit beside it where people stop.
	part(V(260, 0.1, 22), 20, 0.02, 36, rgb(40, 42, 44), M.Asphalt)
	part(V(64, 0.12, 16), 6, 0.03, 20, rgb(52, 52, 50), M.Asphalt)
	for i = -9, 12 do
		part(V(6, 0.14, 0.4), i * 12, 0.03, 36, rgb(150, 148, 134), M.SmoothPlastic)
	end
	part(V(9, 0.1, 44), -22, 0.02, -24, rgb(66, 58, 46), M.Ground, 4)
	-- A path from the fire to the door.
	for i = 0, 6 do
		part(V(4.4, 0.12, 6 + i % 2), 9.5 + i * 4.7, 0.02, 0.6 + i * 0.25, rgb(74, 74, 70):Lerp(DARK, (i % 3) * 0.12), M.Concrete, i * 7 % 5 - 2)
	end
	b:put("van", "layby", 92, 82, 96)
	b:put("campfire", "layby", 70, 56, 0)
	-- A bag for each of the four of you. And that one.
	for i, p in { { 60, 50, 60 }, { 63, 64, 130 }, { 78, 65, -130 }, { 82, 54, -80 }, { 71, 44, 4 } } do
		b:put("sleepingbag", "layby", p[1], p[2], p[3], { color = ({ rgb(60, 80, 90), rgb(96, 60, 44), rgb(70, 84, 56), rgb(84, 66, 88), rgb(150, 60, 44) })[i] })
		b:put("mug", "layby", p[1] + 2.4, p[2] + 1, p[3])
	end
	b:put("crate", "layby", 87, 71, 24, { s = 2 })
	b:put("gate", "layby", 46, 16, 4, { words = "BLACKWATER STATION" })
	b:put("sign", "layby", 32, 24, 30, { y = 4.6, words = "PRIVATE ROAD\nNO THROUGH ROUTE\nNO SIGNAL BEYOND THIS POINT", w = 6, h = 3, size = 26, paper = rgb(150, 142, 112), color = rgb(60, 24, 20) })
	part(V(0.3, 4.6, 0.3), -38, 2.3, -35.8, rgb(70, 70, 66), M.Metal)
	b:lamp("layby", 50, 90, "post", "layby", "flicker", { y = 15, turn = 180 })
	b:lamp("layby", 100, 88, "post", "layby", "on", { y = 15, turn = 180 })
	b:lamp("layby", 34, 18, "post", "layby", "on", { y = 13, turn = 90 })
	local seed = Random.new(1997)
	for i = 0, 74 do
		local x, z = seed:NextNumber(-104, 104), seed:NextNumber(-96, 74)
		local clear = (math.abs(x) < 34 and z > -18 and z < 26) or (z > 20 and z < 52) or (math.abs(x + 22) < 9 and z < 4 and z > -52) or (x > 24 and z > -52 and z < 30) -- the Halt
		if not clear then
			b:put("tree", "layby", x + 70, z + 60, i * 47, { h = seed:NextNumber(20, 40) })
		end
	end
end

-- The Halt, from outside -------------------------------------------------------------------------------

local function outside(b: any)
	local model = b.rooms.hall.model
	local function rect(z0: number, z1: number, low: number, high: number)
		if z1 - z0 > 0.02 and high - low > 0.02 then
			b:part(model, V(0.5, high - low, z1 - z0), C(ORIGIN + V(40.25, (low + high) / 2, (z0 + z1) / 2)), BRICK, M.Brick, true)
		end
	end
	-- The front, round the same holes the inside wall has.
	local reached, TOP = -43.5, 16.4
	for _, hole in b.rooms.hall.holes.w do
		rect(reached, hole.from, 0, TOP)
		rect(hole.from, hole.to, 0, hole.low)
		rect(hole.from, hole.to, hole.high, TOP)
		reached = hole.to
	end
	rect(reached, 14.5, 0, TOP)
	b:part(model, V(62, TOP, 0.5), C(ORIGIN + V(71, TOP / 2, 14.75)), BRICK, M.Brick, true)
	b:part(model, V(1.2, 0.5, 58.6), C(ORIGIN + V(40.2, TOP, -14.5)), rgb(58, 54, 48), M.Concrete)
	b:part(model, V(0.3, 1.2, 58), C(ORIGIN + V(39.95, 1, -14.5)), rgb(58, 40, 34), M.Brick)
	-- The building stands in the way; either side of it, something turns you back.
	for _, gap in { { -60, -43.5 }, { 14.5, 50 } } do
		local stop = b:part(model, V(1, 60, gap[2] - gap[1]), C(ORIGIN + V(40.5, 30, (gap[1] + gap[2]) / 2)), DARK, M.SmoothPlastic, true)
		stop.Transparency = 1
		stop.CanQuery = false
		stop.CastShadow = false
	end
	-- A canopy over the door, lit underneath, on two posts.
	local p = pen(b, model, C(ORIGIN + V(36.6, 0, 2)))
	p(7, 0.6, 18, 0, 10.4, 0, rgb(58, 60, 56), M.Metal)
	p(0.2, 1.1, 18.2, -3.6, 10.4, 0, GREEN, M.Metal)
	p(1.2, 0.1, 13, 0, 10.05, 0, AMBER, M.Neon)
	for _, z in { -8, 8 } do
		p(0.5, 10.2, 0.5, -2.8, 5.1, z, DARK, M.Metal, true)
	end
	p(7, 0.14, 18, 0, 0.05, 0, rgb(86, 84, 78), M.Concrete)
	b:lamp("layby", 107, 58, "cage", "halt", "on", { y = 10.1, range = 26 })
	b:lamp("layby", 107, 66, "cage", "halt", "on", { y = 10.1, range = 26 })
	-- The name. One letter has been going for years.
	local face = C(ORIGIN + V(39.6, 13.4, 2)) * CFrame.Angles(0, math.pi / 2, 0)
	b:part(model, V(25, 3, 0.4), face * C(0, 0, 0.1), DARK, M.Metal)
	b:text(model, face * C(0, 0, -0.14), 24, 2.8, "BLACKWATER HALT", { size = 92, color = rgb(255, 170, 84), lit = 0, reach = 260 })
	b:text(model, C(ORIGIN + V(32.95, 10.4, 2)) * CFrame.Angles(0, math.pi / 2, 0), 17, 0.9, "NIGHT BUSES  /  LOST PROPERTY  /  ARCHIVE", { size = 26, color = rgb(214, 206, 180), reach = 160 })
	b:lamp("layby", 107, 62, "screen", "halt", "flicker", { y = 13.4, range = 22, bright = 1.1 })
end

-- The hall ---------------------------------------------------------------------------------------------------

local function hall(b: any)
	local model = b.rooms.hall.model
	-- Seats in rows, facing the board.
	for _, z in { 6.5, 13.5 } do
		for _, x in { 17, 25 } do
			b:put("bench", "hall", x, z, -90 + 180, { w = 5 })
		end
	end
	-- The information desk, by the door.
	b:put("counter", "hall", 9, 6, 0, { w = 9, color = rgb(74, 50, 36) })
	b:put("crt", "hall", 6.4, 6, 0, { y = 3.1, s = 1.6, words = "FIND A CREW\n\nWHO IS GOING\nWHERE" })
	b:put("phone", "hall", 11.4, 6, 170, { y = 3.1 })
	b:put("sign", "hall", 9, 6, 0, { y = 9.4, w = 7, h = 1.3, size = 40, lit = 0.35, words = "INFORMATION" })
	b:use("crew", b:at("hall", 9, 7.6, 0, 3.6), "Find people to go with", { reach = 8 })
	b:put("clock", "hall", 0, 0, 0, { at = b:onWall("hall", "w", 28, 11.4) })
	b:put("plant", "hall", 1.8, 22, 0)
	b:put("plant", "hall", 1.8, 34, 0)
	-- By the south wall: a photograph, a hot drink, a phone.
	b:put("vending", "hall", 6, 38.4, 180)
	b:put("notices", "hall", 0, 0, 0, { at = b:onWall("hall", "s", 12, 6) })
	b:put("speaker", "hall", 0, 0, 0, { at = b:onWall("hall", "s", 21, 12) })
	b:put("speaker", "hall", 0, 0, 0, { at = b:onWall("hall", "n", 21, 12) })

	local box = pen(b, model, b:at("hall", 22, 37.4, 180))
	box(7, 7.6, 0.3, 0, 3.8, 2.2, GREEN, M.Metal, true)
	box(0.3, 7.6, 4.6, -3.4, 3.8, 0, GREEN, M.Metal, true)
	box(0.3, 7.6, 4.6, 3.4, 3.8, 0, GREEN, M.Metal, true)
	box(7.1, 0.3, 4.7, 0, 7.6, 0, GREEN, M.Metal)
	box(0.3, 7.6, 4.6, 0.7, 3.8, 0, CREAM, M.Metal, true)
	for i = 0, 5 do
		box(0.42, 4.6, 0.16 + (i % 2) * 0.12, -3 + i * 0.6, 5, -2.1, rgb(120, 34, 30), M.Fabric)
	end
	box(1.3, 0.4, 1.3, -1.6, 1.9, 0.6, DARK, M.Metal, true)
	box(0.3, 1.8, 0.3, -1.6, 0.9, 0.6, STEEL, M.Metal)
	box(2.4, 5.6, 0.1, 2.1, 4, -2.24, rgb(20, 22, 22), M.Glass)
	b:text(model, b:at("hall", 22, 37.4, 180) * C(0, 7.1, -2.5), 6.6, 0.9, "PHOTOGRAPHS", { size = 32, color = AMBER, paper = DARK, lit = 0.4 })
	b:text(model, b:at("hall", 22, 37.4, 180) * C(2.1, 5.4, -2.32), 2.2, 1.6, "KEEP STILL.\nDO NOT LOOK\nBEHIND YOU.", { size = 16, color = CREAM })
	b:use("booth", b:at("hall", 23.6, 34.6, 180, 3.6), "Have your picture taken", { reach = 6 })

	local call = pen(b, model, b:onWall("hall", "s", 32, 0))
	call(2.6, 3.6, 0.3, 0, 5, -0.15, GREEN, M.Metal)
	for _, x in { -1.3, 1.3 } do
		call(0.12, 3.6, 1.6, x, 5, -0.8, rgb(150, 172, 168), M.Glass).Transparency = 0.6
	end
	call(1.3, 1.9, 0.6, 0, 5, -0.5, DARK, M.Metal)
	call(0.34, 1.3, 0.4, -0.42, 5, -0.95, rgb(16, 16, 18), M.SmoothPlastic)
	call(0.5, 0.6, 0.1, 0.25, 5.1, -0.83, STEEL, M.Metal)
	b:text(model, b:onWall("hall", "s", 32, 7.2), 2.6, 0.6, "TELEPHONE", { size = 20, color = AMBER, paper = DARK })
	b:use("phone", b:onWall("hall", "s", 32, 4.8, 1), "Pick up", { reach = 6 })

	-- Live boards.
	b.live.shift = live(b, model, b:onWall("hall", "s", 39, 9.6, 0.12), 7.4, 3.6, 30, { paper = DARK, color = rgb(255, 120, 84), lit = 0, font = Enum.Font.RobotoMono, pixels = 50 })
	b.live.board = live(
		b,
		model,
		b:onWall("hall", "e", 19.5, 12.05, 0.2),
		24,
		5.3,
		44,
		{ paper = rgb(14, 16, 16), color = rgb(255, 190, 96), lit = 0, font = Enum.Font.RobotoMono, pixels = 60, align = Enum.TextXAlignment.Left, reach = 120 }
	)
	b.live.board.TextWrapped = false
	local frame = pen(b, model, b:onWall("hall", "e", 19.5, 12.05))
	frame(25, 5.6, 0.2, 0, 0, -0.06, DARK, M.Metal)

	b:lampGrid("hall", 3, 3, "warm", "hall", { "on", "on", "on", "on", "flicker", "on", "on", "on", "on" }, { range = 34, bright = 2.6 })
	-- What comes back off the walls.
	for _, x in { 11, 33 } do
		for _, z in { 9, 31 } do
			b:lamp("hall", x, z, "fill", "hall", "on", { y = 10, range = 30, bright = 0.8 })
		end
	end
	b:lamp("hall", 38, 9.5, "fill", "hall", "on", { y = 7, range = 20, bright = 0.9 })
	b:lamp("hall", 38, 29.5, "fill", "hall", "on", { y = 7, range = 20, bright = 0.9 })
	b:put("camera", "hall", 0, 0, 0, { at = b:onWall("hall", "n", 1.2, 13) })
end

-- The buses -----------------------------------------------------------------------------------------------------

local function bus(b: any, i: number)
	local id = `bay{i}`
	b:room(id, 86, -26 + (i - 1) * 10, 15, 9, "bus", { h = 8.5, name = `Bay {i}`, bare = true })
	b:door(id, "hall", id, -26 + (i - 1) * 10 + 4.5, "shutter", { w = 6, h = 7.5 })
	local model = b.rooms[id].model
	b:put("bench", id, 6, 1.1, 0, { w = 8 })
	b:put("bench", id, 6, 7.9, 180, { w = 8 })
	-- Windows with nothing in them, on both sides and in front.
	for _, side in { "n", "s" } do
		for k = 0, 2 do
			local pane = b:part(model, V(2.8, 2.6, 0.08), b:onWall(id, side, 3.2 + k * 3.4, 5.4, 0.06), rgb(12, 16, 20), M.Glass)
			pane.Reflectance = 0.12
		end
	end
	local front = pen(b, model, b:onWall(id, "e", 4.5, 0))
	front(7.6, 3.4, 0.1, 0, 5.4, -0.1, rgb(10, 13, 17), M.Glass).Reflectance = 0.1
	front(8.6, 2.6, 1.4, 0, 1.3, -0.7, DARK, M.Metal, true)
	front(2.6, 0.5, 0.1, 1.6, 2.4, -1.45, rgb(120, 220, 170), M.Neon)
	for _, spot in { { 3.2, 2.5 }, { 3.2, 6.5 }, { 9.6, 2.5 } } do
		local pole = b:part(model, V(8.4, 0.16, 0.16), b:at(id, spot[1], spot[2], 0, 4.25) * CFrame.Angles(0, 0, math.pi / 2), rgb(190, 150, 60), M.Metal)
		pole.Shape = Enum.PartType.Cylinder
	end
	-- He doesn't turn round.
	b:put("kept", id, 13, 2.6, 90, { coat = rgb(38, 46, 58), nod = 4 })
	-- What tells him where to go.
	local machine = pen(b, model, b:at(id, 12, 6.9, -90))
	machine(1.1, 3.4, 1, 0, 1.7, 0, STEEL, M.Metal, true)
	machine(1, 0.8, 0.2, 0, 3.7, -0.2, DARK, M.Metal)
	b:text(model, b:at(id, 12, 6.9, -90, 3.7) * C(0, 0, -0.33), 0.96, 0.76, "WHERE\nTO?", { size = 14, color = rgb(120, 255, 180), lit = 0 })
	b:use(`go:{i}`, b:at(id, 11.2, 6.9, -90, 3.8), "Choose where to go", { reach = 7 })
	local plate = b:part(model, V(0.7, 0.9, 0.1), b:onWall(id, "s", 0.9, 4.2, 0.08), DARK, M.Metal)
	plate.Name = "Plate"
	b:part(model, V(0.34, 0.34, 0.1), b:onWall(id, "s", 0.9, 4.3, 0.14), rgb(190, 50, 38), M.Neon)
	b:use(`lock:{i}`, b:onWall(id, "s", 0.9, 4.2, 0.4), "Keep others out", { reach = 4 })
	b:lamp(id, 5, 4.5, "warm", id, "on", { range = 16, bright = 1.3 })
	b:lamp(id, 13.4, 5.6, "screen", id, "on", { y = 3.4, range = 8 })

	-- Over the door, in the hall: which it is and who's on it.
	local along = (i - 1) * 10 + 4.5
	b:put("sign", "hall", 0, 0, 0, { at = b:onWall("hall", "e", along, 8.5, 0.1), lit = 0.35, w = 8, h = 1.5, words = "", paper = GREEN })
	b:text(b.rooms.hall.model, b:onWall("hall", "e", along - 2.9, 8.5, 0.24), 2, 1.4, tostring(i), { size = 54, color = AMBER, lit = 0.3 })
	b.live.bays[i] = live(b, b.rooms.hall.model, b:onWall("hall", "e", along + 0.9, 8.5, 0.24), 5.8, 1.4, 21, { color = CREAM, lit = 0.3 })
	for k = 0, 2 do
		b:part(b.rooms.hall.model, V(0.35, 0.03, 5.6), b:at("hall", 42.8 - k * 0.8, along, 0, 0.02), rgb(196, 150, 50), M.SmoothPlastic)
	end
end

-- Lost Property ---------------------------------------------------------------------------------------------------

local function lost(b: any)
	local model = b.rooms.lost.model
	b:put("counter", "lost", 10.5, 8.6, 0, { w = 14, color = rgb(78, 56, 42) })
	b:put("shelf", "lost", 3.4, 1.2, 0, { w = 6 })
	b:put("shelf", "lost", 17.6, 1.2, 0, { w = 6 })
	b:put("coats", "lost", 0, 0, 0, { at = b:at("lost", 1.1, 6, 90), n = 4 })
	b:put("shoes", "lost", 19.4, 12.4, -90, { n = 7 })
	b:put("crate", "lost", 2.4, 13.4, 20, { s = 2, words = "UNCLAIMED" })
	-- The guns, behind the counter where you can see them. Clients hang them here.
	for i, item in { "gun_joke", "gun_pistol", "gun_shotgun", "gun_scream" } do
		local at = b:onWall("lost", "n", 7.7 + ((i - 1) % 2) * 5, 7.4 - ((i - 1) // 2) * 2.4, 0.1)
		b:part(model, V(4.6, 2.1, 0.12), at, rgb(70, 60, 48), M.Wood)
		local peg = b:part(model, V(0.2, 0.2, 0.2), at * C(0, 0, -0.5), DARK, M.Metal)
		peg.Transparency = 1
		peg:SetAttribute("Gun", item)
		CollectionService:AddTag(peg, "GunStand")
	end
	-- Whoever works here.
	local clerk = b:part(model, V(1, 0.2, 1), b:at("lost", 5.2, 5, 0, 0.1), DARK, M.Metal)
	clerk.Transparency = 1
	CollectionService:AddTag(clerk, "Clerk")
	b:put("sign", "hall", 0, 0, 0, { at = b:onWall("hall", "n", 10.5, 10.4), w = 9, h = 1.5, size = 42, lit = 0.35, words = "LOST PROPERTY" })
	b:put("sign", "lost", 0, 0, 0, { at = b:onWall("lost", "w", 11, 6.6), w = 4.4, h = 2, size = 22, words = "SCREAMERS & PROP GUNS\nFOR FRIGHTENING FRIENDS\nHARMLESS" })
	b:use("shop", b:at("lost", 10.5, 10.4, 0, 3.7), "See what's been left behind", { reach = 8 })
	b:lampGrid("lost", 2, 1, "warm", "hall", { "on", "flicker" }, { bright = 2.2 })
	b:lamp("lost", 10.5, 4, "fill", "hall", "on", { y = 8.4, range = 17, bright = 1.5 })
end

-- The archive -------------------------------------------------------------------------------------------------------

local function archive(b: any)
	local model = b.rooms.archive.model
	-- Five endings. Each player sees the ones they've reached.
	for i, item in Goals.endings do
		local at = b:onWall("archive", "n", 2.6 + (i - 1) * 4.2, 6.4, 0.1)
		b:part(model, V(3.6, 4.4, 0.14), at, rgb(52, 38, 28), M.Wood)
		local sheet = b:text(model, at * C(0, 0, -0.1), 3.2, 4, "?", { size = 40, paper = rgb(20, 22, 22), color = STEEL, pixels = 50, lit = 0.5 })
		sheet:SetAttribute("Ending", item.id)
		CollectionService:AddTag(sheet, "Frame")
	end
	b:text(model, b:onWall("archive", "n", 11, 9.7), 10, 0.9, "HOW IT ENDED", { size = 34, color = CREAM, lit = 0.35 })
	-- Forty-eight pins, one for each thing there is to find.
	local cork = b:onWall("archive", "e", 8, 6, 0.1)
	b:part(model, V(11.6, 7.2, 0.14), cork, rgb(130, 96, 62), M.Cardboard)
	local seed = Random.new(48)
	for i, item in Lore.list do
		local col, row = (i - 1) % 8, (i - 1) // 8
		local card =
			b:part(model, V(1.05, 0.88, 0.04), cork * C(-4.95 + col * 1.41, 2.9 - row * 1.16, -0.1) * CFrame.Angles(0, 0, math.rad(seed:NextNumber(-6, 6))), rgb(206, 196, 168), M.SmoothPlastic)
		card:SetAttribute("Id", item.id)
		CollectionService:AddTag(card, "Pin")
	end
	b:text(model, b:onWall("archive", "e", 8, 10.1), 8, 0.8, "WHAT YOU HAVE FOUND", { size = 30, color = CREAM, lit = 0.35 })
	b:use("evidence", b:onWall("archive", "e", 8, 4, 1.4), "Read what you've found", { reach = 7 })
	b.live.times =
		live(b, model, b:onWall("archive", "w", 8, 6, 0.12), 10, 7.4, 25, { paper = rgb(14, 16, 16), color = rgb(120, 230, 170), lit = 0, font = Enum.Font.RobotoMono, pixels = 50, reach = 60 })
	b.live.times.TextWrapped = false
	b:part(model, V(10.6, 8, 0.1), b:onWall("archive", "w", 8, 6, 0.04), DARK, M.Metal)
	b:use("records", b:onWall("archive", "w", 8, 4, 1.4), "Records and keepsakes", { reach = 7 })
	b:put("table", "archive", 11, 8.5, 0, { w = 7, d = 3.6 })
	b:put("reels", "archive", 0, 0, 0, { at = b:at("archive", 11, 8.5, 0, 3.1) })
	b:put("sign", "hall", 0, 0, 0, { at = b:onWall("hall", "n", 33, 10.4), w = 7, h = 1.5, size = 42, lit = 0.35, words = "ARCHIVE" })
	b:lampGrid("archive", 2, 1, "warm", "hall", { "on" }, { bright = 2.2 })
	b:lamp("archive", 11, 8, "fill", "hall", "on", { y = 8, range = 22, bright = 1 })
end

function Lobby.build(): any
	local b = Build.new(Workspace, ORIGIN, "LayBy")
	b.bed = "layby"
	b.live = { bays = {} }
	layby(b)
	b:room("hall", 41, -26, 44, 40, "halt", { h = 15, name = "Blackwater Halt" })
	b:room("lost", 41, -43, 21, 16, "halt", { h = 11, name = "Lost Property" })
	b:room("archive", 63, -43, 22, 16, "halt", { h = 11, name = "The Archive" })
	b:door("front", "layby", "hall", 2, "open", { w = 9, h = 9 })
	b:window("hall", "layby", -14, 12, 2.6, 8.6)
	b:window("hall", "layby", 10.4, 5, 2.6, 8.6)
	b:door("lost", "hall", "lost", 51.5, "open", { w = 8, h = 9 })
	b:door("archive", "hall", "archive", 74, "open", { w = 8, h = 9 })
	for i = 1, Lobby.BAYS do
		bus(b, i)
	end
	hall(b)
	lost(b)
	archive(b)
	b:finish() -- sorts the holes, which the brickwork outside follows
	outside(b)
	-- They're all waiting.
	for i = 1, Lobby.BAYS do
		b:swing(`bay{i}`, true)
	end
	Lobby.level = b
	return b
end

-- Just inside the door, facing the buses.
function Lobby.seat(player: Player): CFrame
	local i = player.UserId % 15
	return CFrame.lookAt(ORIGIN + V(45 + (i % 3) * 2.6, 3, -2.4 + (i // 3) * 2.2), ORIGIN + V(85, 3, 1))
end

return Lobby
