--!strict
-- How vehicles move. Pure maths: where it is and what the driver wants go in, a speed and
-- a spin come out. The driver's own device runs it, so steering answers at once, and the
-- tests and the medal times run exactly the same code.

local Config = require(script.Parent.Parent.Config.Vehicles)

local Drive = {}

export type State = { frame: CFrame, velocity: Vector3, boost: number, air: number }
export type Input = { throttle: number, steer: number, lift: number, boost: boolean }
-- What is under it: surface height at its middle, which way is up there, and whether that
-- surface is water or loose ground.
export type Ground = { height: number, up: Vector3, water: boolean, rough: boolean }
export type Result = { velocity: Vector3, spin: Vector3, boost: number, air: number, boosting: boolean, sliding: number, grounded: boolean, speed: number }

local UP = Vector3.yAxis
local GRAVITY = 196.2
local FALL = 0.5 -- falling at half weight makes jumps worth taking

local function toward(value: number, goal: number, step: number): number
	return if value < goal then math.min(goal, value + step) else math.max(goal, value - step)
end

local function level(v: Vector3, up: Vector3): Vector3
	local flat = v - up * v:Dot(up)
	return if flat.Magnitude > 1e-3 then flat.Unit else UP:Cross(Vector3.xAxis)
end

-- The spin that turns `from` onto `to`.
local function turnTo(from: Vector3, to: Vector3, eager: number): Vector3
	local axis = from:Cross(to)
	-- Upside down, any way round will do.
	if axis.Magnitude < 0.05 and from:Dot(to) < 0 then
		return Vector3.zAxis * eager
	end
	return axis * eager
end

function Drive.step(car: Config.Vehicle, state: State, input: Input, ground: Ground?, dt: number): Result
	local frame, velocity = state.frame, state.velocity
	local throttle, steer = math.clamp(input.throttle, -1, 1), math.clamp(input.steer, -1, 1)
	local boosting = input.boost and state.boost > 0.02 and throttle > 0
	local boost = if boosting then state.boost - dt / Config.BOOST_SECONDS else state.boost + dt / Config.BOOST_FILL
	local gap = if ground then frame.Position.Y - ground.height else math.huge
	local extra = if boosting then Config.BOOST_TOP else 1

	if car.mode == "air" then
		local facing = level(frame.LookVector, UP)
		local right = facing:Cross(UP)
		local top = car.top * extra
		local speed = toward(velocity:Dot(facing), top * throttle * (if throttle < 0 then 0.4 else 1), car.accel * extra * dt)
		local side = velocity:Dot(right) * math.exp(-car.grip * dt)
		local climb = velocity.Y + (input.lift * car.top * 0.34 - velocity.Y) * (1 - math.exp(-4 * dt))
		if gap < car.ride + 1.5 then
			climb = math.max(climb, (car.ride + 1.5 - gap) * 6)
		end
		if frame.Position.Y > Config.CEILING then
			climb = math.min(climb, (Config.CEILING - frame.Position.Y) * 2)
		end
		-- Lean into turns and climbs.
		local lean = (UP + right * steer * 0.42 * math.clamp(math.abs(speed) / 60, 0.15, 1) - facing * climb * 0.008 + facing * throttle * 0.05).Unit
		return {
			velocity = facing * speed + right * side + UP * climb,
			spin = UP * -steer * car.turn + turnTo(frame.UpVector, lean, 4),
			boost = math.clamp(boost, 0, 1),
			air = 0,
			boosting = boosting,
			sliding = 0,
			grounded = gap < car.ride + 2.5,
			speed = speed,
		}
	end

	if not ground or gap > car.ride + 1.1 then
		-- In the air: fall softly, keep level, and still turn a little.
		local lift = GRAVITY * (1 - FALL) * dt
		return {
			velocity = velocity + UP * lift,
			spin = UP * -steer * 0.9 + turnTo(frame.UpVector, UP, 2.5),
			boost = math.clamp(boost + dt * 0.25, 0, 1), -- jumps fill the tank
			air = state.air + dt,
			boosting = false,
			sliding = 0,
			grounded = false,
			speed = velocity:Dot(frame.LookVector),
		}
	end

	local up = ground.up
	local facing = level(frame.LookVector, up)
	local right = facing:Cross(up)
	local speed, side = velocity:Dot(facing), velocity:Dot(right)
	local top = (if ground.water then car.water elseif ground.rough and car.mode == "land" then car.top * (if car.id == "buggy" then 0.94 else 0.76) else car.top) * extra
	local goal = if throttle >= 0 then top * throttle else top * 0.42 * throttle
	local accel = car.accel * extra
	if throttle == 0 then
		accel = 22 -- rolling to a stop
	elseif goal * speed < 0 then
		accel = car.accel * 2.4 -- braking
	elseif math.abs(speed) > math.abs(goal) then
		accel = 46
	else
		accel *= 1.15 - 0.6 * math.abs(speed) / top -- strong off the line, gentle near the top
	end
	speed = toward(speed, goal, accel * dt)
	speed -= facing.Y * GRAVITY * 0.16 * dt -- hills are felt, not suffered

	-- Hard cornering at speed lets the tail out.
	local quick = math.clamp(math.abs(speed) / car.top, 0, 1)
	local grip = car.grip * (1 - 0.62 * math.abs(steer) * quick)
	side *= math.exp(-grip * dt)
	local sliding = math.clamp((math.abs(side) - 7) / 22, 0, 1)
	boost += sliding * dt * 0.3

	local yaw = -steer * car.turn * math.clamp(speed / 26, -1, 1) / (1 + quick * 0.55)
	-- A spring under the middle. It only pushes, so crests throw you into the air.
	local rise = velocity:Dot(up)
	local wanted = (car.ride - gap) * 11
	rise = if gap < car.ride then math.max(wanted, math.min(rise, wanted + 14)) else math.min(rise, wanted + 2)
	return {
		velocity = facing * speed + right * side + up * rise,
		spin = up * yaw + turnTo(frame.UpVector, (up + right * steer * quick * 0.05).Unit, 11),
		boost = math.clamp(boost, 0, 1),
		air = 0,
		boosting = boosting,
		sliding = sliding,
		grounded = true,
		speed = speed,
	}
end

return Drive
