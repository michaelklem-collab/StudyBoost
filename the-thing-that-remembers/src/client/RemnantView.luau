--!nonstrict
-- Draws the Remnant where the server says it is. It is never quite still and never quite clear.
local Shared = game:GetService("ReplicatedStorage").Shared
local Figure = require(Shared.World.Figure)
local Audio = require(script.Parent.AudioController)
local Flashlight = require(script.Parent.FlashlightController)
local U = require(script.Parent.State)
local R = { near = 0 }
local cam = workspace.CurrentCamera
local fig, stage, want, at, state, show, gait, flash = nil, 0, nil, nil, "Dormant", 0, 0, 0

U.remotes.Shape.OnClientEvent:Connect(function(cf, st, n)
	want, state = cf, st
	if cf and (not fig or stage ~= n) then
		if fig then
			fig:destroy()
		end
		fig, stage = Figure.new("remnant", workspace, n), n
		fig:show(0)
		show, at, flash = 0, cf, 0
		R.flashed = false
	elseif cf and (not at or (cf.Position - at.Position).Magnitude > 14) then
		at, show = cf, 0
		R.flashed = false
	end
end)
function R.clear()
	want = nil
	if fig then
		fig:destroy()
		fig = nil
	end
end
function R.update(dt)
	if not fig or not at then
		R.near = 0
		Flashlight.fear = 0
		return
	end
	local on = want ~= nil and U.mode == "play"
	show = math.clamp(show + (if on then dt * 5 else -dt * 4), 0, 1)
	if want then
		at = at:Lerp(want, math.min(1, dt * 12))
	end
	fig:show(show)
	if show == 0 and not on then
		R.near = 0
		Flashlight.fear = 0
		return
	end
	local d = (at.Position - cam.CFrame.Position).Magnitude
	R.near = if on then math.clamp(1 - d / 75, 0, 1) else 0
	Flashlight.fear = R.near
	local t = os.clock()
	-- its head follows the camera a little too exactly
	local to = at:PointToObjectSpace(cam.CFrame.Position)
	local yaw = math.clamp(math.atan2(-to.X, -to.Z), -1.2, 1.2)
	local extra
	local fast = state == "Hunting"
	if (fast or state == "Investigating") and want and (want.Position - at.Position).Magnitude > 0.05 then
		gait += dt * (if fast then 9 else 4.4)
		extra = Figure.walk(gait, if fast then 0.8 else 0.4)
		extra.torso = { if fast then -0.35 else -0.1 }
		if fast then
			extra.armL, extra.armR = { 0.9 + math.sin(gait) * 0.3, 0.2 }, { 0.9 - math.sin(gait) * 0.3, -0.2 }
		end
	else
		extra = { torso = { math.sin(t * 0.7) * 0.015 }, armL = { math.sin(t * 0.5) * 0.02 }, armR = { math.sin(t * 0.55 + 1) * 0.02 } }
	end
	extra.head = { if fast then 0.3 else 0, 0.16 + math.sin(t * 0.31) * 0.08, yaw }
	fig:pose(at, "stand", extra)
	-- somebody's face, for a tenth of a second, once
	if on and not R.flashed and d < 42 and R.near > 0 then
		local v = (at.Position + Vector3.new(0, 7, 0) - cam.CFrame.Position).Unit
		if v:Dot(cam.CFrame.LookVector) > 0.9 then
			R.seen = (R.seen or 0) + dt
			if R.seen > 0.7 then
				R.flashed, R.seen, flash = true, 0, 0.13
			end
		end
	end
	flash = math.max(0, flash - dt)
	fig:face(if flash > 0 then 1 else 0)
	_ = Audio
end
return R
