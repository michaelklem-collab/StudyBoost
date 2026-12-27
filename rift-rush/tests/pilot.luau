-- A computer driver with sensible manners, for setting medal times and testing races.
-- It looks ahead, steers at that point and slows down when the bend is too tight.

local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local Pilot = {}

function Pilot.input(car: any, frame: any, velocity: any, target: any, care: number?): any
	local to = frame:PointToObjectSpace(target)
	local angle = math.atan2(to.X, -to.Z)
	local d = math.max(8, Vector3.new(to.X, 0, to.Z).Magnitude)
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local bend = 2 * math.abs(math.sin(math.clamp(angle, -1.5, 1.5))) / d
	local limit = math.max(24, (car.turn * 0.62 * (care or 1)) / math.max(bend, 1e-3))
	return {
		throttle = if speed > limit * 1.15 then -1 elseif speed > limit then 0 else 1,
		steer = math.clamp(angle * 2.6, -1, 1),
		lift = math.clamp((target.Y - frame.Position.Y) / 14, -1, 1),
		boost = limit > car.top * 1.6,
	}
end

-- The point to steer at: on the road for road races, else cutting towards the next gate.
function Pilot.target(modules: any, course: any, passed: number, at: any, speed: number): any
	local gate = modules.Courses.next(course, passed)
	local after = modules.Courses.next(course, passed + 1)
	if course.race.road then
		local track = modules.Land.trackById[course.race.road]
		local best, nearest = 1, math.huge
		for i, spot in track.spots do
			local q = (spot.x - at.X) ^ 2 + (spot.z - at.Z) ^ 2
			if q < nearest then
				best, nearest = i, q
			end
		end
		local step = track.long / #track.spots
		local spot = track.spots[(best + math.round((24 + speed * 0.3) / step)) % #track.spots + 1]
		return Vector3.new(spot.x, modules.Wilds.SEA + spot.y, spot.z)
	end
	local d = ((gate.Position - at) * Vector3.new(1, 0, 1)).Magnitude
	return if after and d < 50 then gate.Position:Lerp(after.Position, 0.35 * (1 - d / 50)) else gate.Position
end

-- What a wheel would find at this spot: height, whether it's water, and the ground there.
function Pilot.surface(modules: any, x: number, z: number): (number, boolean, any)
	local SEA = modules.Wilds.SEA
	local land = modules.Land.at(x, z)
	if land.bridge then
		local nearest, height = math.huge, 0
		for _, spot in modules.Land.tracks[land.track].spots do
			local q = (spot.x - x) ^ 2 + (spot.z - z) ^ 2
			if q < nearest then
				nearest, height = q, spot.y
			end
		end
		return SEA + height, false, land
	end
	return math.max(land.h, SEA), land.h < SEA, land
end

-- Drives a whole course on the bare land, without the server. Returns the seconds taken.
function Pilot.run(modules: any, course: any, car: any, care: number?): (number?, any)
	local Land = modules.Land
	local state = { frame = modules.Courses.grid(course) + Vector3.new(0, car.ride, 0), velocity = Vector3.zero, boost = 1, air = 0 }
	local passed, t, dt = 0, 0, 1 / 60
	local notes = { top = 0, air = 0, lean = 1 }
	while t < 300 do
		if not modules.Courses.next(course, passed) then
			return t, notes
		end
		local at = state.frame.Position
		if ((modules.Courses.next(course, passed).Position - at) * Vector3.new(1, 0, 1)).Magnitude < course.reach then
			passed += 1
			continue
		end
		local target = Pilot.target(modules, course, passed, at, state.velocity.Magnitude)
		local height, wet, land = Pilot.surface(modules, at.X, at.Z)
		local ground = { height = height, up = if wet or land.bridge then Vector3.yAxis else Land.up(at.X, at.Z), water = wet, rough = land.road > 11 }
		local result = modules.Drive.step(car, state, Pilot.input(car, state.frame, state.velocity, target, care), ground, dt)
		local velocity = result.velocity - Vector3.new(0, if car.mode == "air" then 0 else 196.2 * dt, 0)
		local turned = state.frame.Rotation
		if result.spin.Magnitude > 1e-4 then
			turned = CFrame.fromAxisAngle(result.spin.Unit, result.spin.Magnitude * dt) * turned
		end
		local to = at + velocity * dt
		to = Vector3.new(to.X, math.max(to.Y, height + car.size.Y / 2), to.Z)
		state = { frame = CFrame.new(to) * turned, velocity = velocity, boost = result.boost, air = result.air }
		notes.top = math.max(notes.top, result.speed)
		notes.air += if result.grounded then 0 else dt
		notes.lean = math.min(notes.lean, state.frame.UpVector.Y)
		t += dt
	end
	return nil, notes
end

return Pilot
