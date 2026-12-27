--!strict
-- The races, as gates to pass through in order. Shared by the server, which decides
-- whether you really did, and by clients, which draw them.

local Config = require(script.Parent.Parent.Config.Wilds)
local Land = require(script.Parent.Land)

local Courses = {}

export type Course = { race: Config.Race, gates: { CFrame }, reach: number, long: number }

local GAP = 105 -- studs between gates on a road

local function along(points: { Vector3 }): { CFrame }
	local gates = {}
	for i, at in points do
		local ahead = points[i % #points + 1]
		local behind = points[(i - 2) % #points + 1]
		local way = (ahead - behind) * Vector3.new(1, 0, 1)
		gates[i] = CFrame.lookAt(at, at + way)
	end
	return gates
end

local function make(race: Config.Race): Course
	local gates: { CFrame } = {}
	local reach = 24
	if race.road then
		local track = Land.trackById[race.road]
		local count = math.round(track.long / GAP)
		for i = 0, count - 1 do
			local spot = track.spots[math.floor(i / count * #track.spots) + 1]
			local at = Vector3.new(spot.x, Config.SEA + spot.y, spot.z)
			table.insert(gates, CFrame.lookAt(at, at + Vector3.new(spot.dx, 0, spot.dz)))
		end
		reach = track.wide / 2 + 11
	else
		local points = {}
		for _, ring in race.rings or {} do
			table.insert(points, Vector3.new(ring[1], math.max(Land.height(ring[1], ring[2]), Config.SEA) + ring[3], ring[2]))
		end
		gates = along(points)
	end
	local long = 0
	for i, gate in gates do
		long += (gates[i % #gates + 1].Position - gate.Position).Magnitude
	end
	return { race = race, gates = gates, reach = reach, long = long * race.laps }
end

Courses.list = {} :: { Course }
Courses.byId = {} :: { [string]: Course }
for _, race in Config.races do
	local course = make(race)
	table.insert(Courses.list, course)
	Courses.byId[race.id] = course
end

-- Where to wait for the lights: a little behind the first gate.
function Courses.grid(course: Course): CFrame
	return course.gates[1] * CFrame.new(0, 0, 14)
end

-- The gate to reach after passing `passed` of them, or nil at the finish. The line at the
-- end of the last lap is the first gate again.
function Courses.next(course: Course, passed: number): CFrame?
	local all = #course.gates * course.race.laps + 1
	return if passed < all then course.gates[passed % #course.gates + 1] else nil
end

function Courses.total(course: Course): number
	return #course.gates * course.race.laps + 1
end

function Courses.medal(race: Config.Race, seconds: number): number
	return if seconds <= race.gold then 3 elseif seconds <= race.silver then 2 elseif seconds <= race.bronze then 1 else 0
end

return Courses
