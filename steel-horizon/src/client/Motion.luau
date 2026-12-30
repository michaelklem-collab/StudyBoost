--!nonstrict
-- How a soldier moves on his own machine: he gathers speed and comes to a stop, crouches, slides
-- out of a sprint, keeps his pace in the air, and feels the ground when he lands. The server only
-- checks that nobody is faster than legs allow (Guard).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Block = require(Shared.Voxel.Settings)
local Net = require(Shared.Net)
local Controls = require(script.Parent.Controls)
local Settings = require(script.Parent.Settings)
local Audio = require(script.Parent.Audio)
local Fx = require(script.Parent.Fx)
local M = {}
local me = Players.LocalPlayer
-- the block maps are small and quick, the big maps have more ground to cover
local ARENA = { walk = Block.WALK, sprint = Block.SPRINT, aim = Block.AIM, crouch = Block.CROUCH, slide = Block.SLIDE, jump = Block.JUMP }
local FIELD = { walk = 17, sprint = 25, aim = 10, crouch = 8, slide = 34, jump = 42 }
local COYOTE = 0.1 -- a jump still counts so long after the edge

M.low = 0 -- 0 upright, 1 crouched, seen by the camera
M.dip = 0 -- the knees after a landing
M.bob = Vector3.zero
M.speed, M.sprinting, M.sliding, M.grounded, M.lean = 0, false, false, true, 0
local want = false -- he wants to be down
local slideAt, slideDir = -10, Vector3.zero
local pace, stride, fall, airAt, lastGround = 0, 0, 0, 0, 0
local heading = Vector3.zero
local told = nil :: number?
local jumpAt, jumped = -10, -10

Controls.on("Crouch", function(d)
	if not Controls.enabled or me:GetAttribute("Vehicle") ~= nil then
		return
	end
	-- held on a keyboard, switched on and off with a thumb
	if Controls.device == "keyboard" and not Settings.touch then
		want = d
	elseif d then
		want = not want
	end
	if d and want and M.sprinting and M.grounded and os.clock() - slideAt > Block.SLIDE_TIME + Block.SLIDE_REST then
		slideAt = os.clock()
		slideDir = if heading.Magnitude > 0.1 then heading.Unit else Vector3.zero
		M.sliding = slideDir ~= Vector3.zero
		if M.sliding then
			Audio.ui("slide", 0.5)
		end
	end
end)

function M.reset()
	M.low, M.dip, M.lean, pace, stride, fall, want = 0, 0, 0, 0, 0, 0, false
	M.sliding, M.sprinting, slideAt, told = false, false, -10, nil
end

local function under(root): boolean -- a ceiling right above a crouching man
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = { root.Parent }
	p.CollisionGroup = "Character"
	return workspace:Raycast(root.Position, Vector3.new(0, 3.6, 0), p) ~= nil
end

-- o: {arena, ads, run (the weapon's weight), dash (a light blade), stop (a gesture)}
function M.step(dt: number, root, hum, o)
	local k = if o.arena then ARENA else FIELD
	local now = os.clock()
	local v = root.AssemblyLinearVelocity
	local flat = Vector3.new(v.X, 0, v.Z)
	local ground = hum.FloorMaterial ~= Enum.Material.Air
	local dir = hum.MoveDirection
	heading = if dir.Magnitude > 0.1 then dir else flat

	-- in the air and back
	if ground then
		if not M.grounded then
			local hard = math.clamp((-fall - 14) / 60, 0, 1)
			if now - airAt > 0.16 then
				M.dip = math.max(M.dip, 0.25 + hard * 0.75)
				Audio.ui("land", 0.25 + hard * 0.6, 1.1 - hard * 0.3)
				if hard > 0.3 then
					Fx.burst("concrete", Fx.facing(root.Position - Vector3.new(0, 2.8, 0)), 0.8, 0.6)
				end
			end
			stride = 0
		end
		lastGround = now
	elseif M.grounded then
		airAt, fall = now, 0
		if v.Y > 15 then
			Audio.ui("jump", 0.35, 0.95 + math.random() * 0.1)
		end
	end
	if not ground then
		fall = math.min(fall, v.Y)
	end
	M.grounded = ground

	-- jumping: a press a little early or a little late still counts
	if Controls.jump and jumpAt < 0 then
		jumpAt = now
	elseif not Controls.jump then
		jumpAt = -1
	end
	if jumpAt > 0 and now - jumpAt < 0.14 and now - lastGround < COYOTE and now - jumped > 0.3 and not o.stop then
		jumped = now
		hum.JumpPower = k.jump
		hum.Jump = true
		if M.low > 0.5 and Controls.device ~= "keyboard" then
			want = false
		end
	end

	-- sliding wears off; a jump out of it keeps the pace
	local slid = (now - slideAt) / Block.SLIDE_TIME
	if M.sliding and (slid >= 1 or not want or (not ground and now - lastGround > 0.25)) then
		M.sliding = false
	end
	local low = want or (M.low > 0.6 and under(root))
	M.sprinting = Controls.lift > 0.5 and dir.Magnitude > 0.1 and o.ads < 0.2 and not low and not o.stop
	local aim = if low then k.crouch elseif M.sprinting then k.sprint * (o.dash or 1) elseif o.ads > 0.5 then k.aim else k.walk
	aim *= o.run or 1
	if M.sliding then
		pace = k.slide + (k.crouch - k.slide) * slid * slid
		hum:Move(slideDir, false)
	elseif not ground then
		pace = math.max(pace - dt * 6, math.min(aim, math.max(pace, k.walk * 0.8))) -- nobody runs faster in the air than he took off
	elseif dir.Magnitude > 0.1 then
		pace = math.max(pace, aim * 0.45)
		pace += (aim - pace) * math.min(1, dt * (if aim > pace then 9 else 11))
	else
		pace = math.max(0, pace - dt * 150) -- two or three steps to a stop
		if pace > 3 and flat.Magnitude > 3 then
			hum:Move(flat.Unit, false)
		end
	end
	if o.hold then
		pace = 0
		hum:Move(Vector3.zero, false)
	end
	hum.WalkSpeed = if o.hold then 0 else math.max(pace, 1)
	M.speed = flat.Magnitude

	-- what the eye feels of it
	M.low += ((if M.sliding then 1.15 elseif low then 1 else 0) - M.low) * math.min(1, dt * 13)
	M.dip = math.max(0, M.dip - dt * (2.4 + M.dip * 3))
	local side = CFrame.Angles(0, o.yaw, 0):VectorToObjectSpace(flat).X / k.sprint
	M.lean += ((if M.sliding then -0.07 else -side * 0.018) - M.lean) * math.min(1, dt * 9)
	local share = if ground and not M.sliding then math.clamp(M.speed / k.walk, 0, 1.5) else 0
	if share > 0.12 then
		local before = stride
		stride += M.speed * dt
		local step = if M.sprinting then 8.4 else 6.6
		if math.floor(before / step) ~= math.floor(stride / step) then
			Audio.ui("step", (if low then 0.1 elseif M.sprinting then 0.34 else 0.22) * (0.85 + math.random() * 0.3), 0.92 + math.random() * 0.16)
		end
		local a = stride / step * math.pi
		M.bob = M.bob:Lerp(Vector3.new(math.sin(a) * 0.07, -math.abs(math.sin(a)) * 0.1, 0) * share * (1 - o.ads * 0.85) * (if Settings.get("bob") == false then 0.15 else 1), math.min(1, dt * 18))
	else
		M.bob = M.bob:Lerp(Vector3.new(math.sin(now * 1.3) * 0.006, math.sin(now * 2.1) * 0.008, 0), math.min(1, dt * 7)) -- breathing
	end

	-- the others see him go down
	local say = if M.sliding then 2 elseif low then 1 else 0
	if say ~= told then
		if told ~= nil or say ~= 0 then
			Net.Action:FireServer("Low", say)
		end
		told = say
	end
end

-- how much lower the eye is
function M.eye(): number
	return M.low * 1.25 + M.dip * 0.55
end

-- other people's feet: heard when they are close
local walks = setmetatable({}, { __mode = "k" }) :: any
function M.others(char, root, speed: number, ear: Vector3, dt: number)
	local d = (root.Position - ear).Magnitude
	if d > 95 or speed < 6 or math.abs(root.AssemblyLinearVelocity.Y) > 6 or char:GetAttribute("Low") then
		return
	end
	local was = walks[char] or math.random() * 6
	local now = was + speed * dt
	walks[char] = now
	if math.floor(was / 7.6) ~= math.floor(now / 7.6) then
		Audio.at("step", root.Position - Vector3.new(0, 2.5, 0), if speed > 23 then 0.75 else 0.45, 1, 95)
	end
end

return M
