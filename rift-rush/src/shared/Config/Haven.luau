--!strict
-- The plan of Skyhaven, the open town in the middle of everyone's islands.
-- Positions are relative to its centre, which floats at the same height as the islands.

local Game = require(script.Parent.Game)

local rad = math.rad

local Haven = {
	center = CFrame.new(0, Game.IslandHeight, 0),
	plaza = 66,
	-- Everyone's islands start further out than this.
	reach = 200,
	spawn = CFrame.new(0, 4, 27),
	stalls = 8,
	stallRing = 46,
	ringHeight = 74,
	ringRadius = 38,
	quarters = {
		{ id = "hushlight", name = "The Hushlight", pos = Vector3.new(0, 0, -132), radius = 32 },
		{ id = "boutique", name = "Velvet's Boutique", pos = Vector3.new(132, 0, 0), radius = 30 },
		{ id = "gate", name = "The Rift Gate", pos = Vector3.new(0, 0, 132), radius = 32 },
		{ id = "garden", name = "Blossom Garden", pos = Vector3.new(-132, 0, 0), radius = 34 },
	},
	lookout = { pos = Vector3.new(92, 44, -96), radius = 15 },
	-- Walk into this to open the rift menu.
	portal = Vector3.new(0, 0, 148),
	ferry = Vector3.new(20, 0, 124),
	-- Where the townsfolk stand, and which way they look (degrees, 0 faces -Z).
	folk = {
		tilly = { pos = Vector3.new(9, 0, -114), yaw = 180 },
		barnaby = { pos = Vector3.new(17, 0, 12), yaw = 215 },
		velvet = { pos = Vector3.new(118, 0, 9), yaw = 90 },
		snore = { pos = Vector3.new(-138, 0, -10), yaw = 250 },
		nyoom = { pos = Vector3.new(14, 0, 119), yaw = 30 },
		sprocket = { pos = Vector3.new(-11, 0, 139), yaw = 20 },
	},
	-- Lost notes hide here. Five of these are out each day, the same five for everybody.
	noteSpots = {
		Vector3.new(0, 11.5, 0),
		Vector3.new(-54, 3, -22),
		Vector3.new(22, 3, -56),
		Vector3.new(57, 3, 22),
		Vector3.new(-22, 3, 57),
		Vector3.new(15, 3, -146),
		Vector3.new(-18, 3, -140),
		Vector3.new(146, 3, -14),
		Vector3.new(138, 3, 19),
		Vector3.new(-24, 3, 142),
		Vector3.new(24, 3, 146),
		Vector3.new(-152, 3, 12),
		Vector3.new(-122, 3, -22),
		Vector3.new(97, 47, -101),
		Vector3.new(0, 3, 82),
		Vector3.new(-82, 3, 0),
	},
	notesPerDay = 5,
	noteCoins = 40,
	noteDust = 1,
	noteReach = 7,
}

-- A stall's own frame: on the ring, with its counter facing the fountain.
function Haven.stall(index: number): CFrame
	local a = rad(22.5 + (index - 1) * 360 / Haven.stalls)
	local at = Vector3.new(math.cos(a), 0, math.sin(a)) * Haven.stallRing
	return Haven.center * CFrame.lookAt(at, Vector3.zero)
end

-- Where somebody arriving from this direction touches down.
function Haven.landing(from: Vector3): Vector3
	local flat = Vector3.new(from.X, 0, from.Z)
	local direction = if flat.Magnitude > 1 then flat.Unit else Vector3.zAxis
	return Haven.center.Position + direction * 33
end

-- Which note spots are in use on this day. Fixed by the date, so nothing to look up.
function Haven.notes(day: number): { number }
	local rng = Random.new(day * 7717 + 3)
	local left: { number } = {}
	for i = 1, #Haven.noteSpots do
		left[i] = i
	end
	local chosen = {}
	for _ = 1, Haven.notesPerDay do
		table.insert(chosen, table.remove(left, rng:NextInteger(1, #left)) :: number)
	end
	return chosen
end

function Haven.near(at: Vector3): boolean
	local offset = at - Haven.center.Position
	return Vector3.new(offset.X, 0, offset.Z).Magnitude < Haven.reach and offset.Y > -45 and offset.Y < 140 -- not the village far below
end

return Haven
