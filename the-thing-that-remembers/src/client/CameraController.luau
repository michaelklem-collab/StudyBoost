--!nonstrict
-- The player's head: walking sway, breath, crouching, running, and telling the server where they look.
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Audio = require(script.Parent.AudioController)
local Rules = require(Shared.Rules)
local U = require(script.Parent.State)
local C: any = { shake = 0, run = false, crouch = false, torch = true, walked = 0, moving = false }
local cam = workspace.CurrentCamera
local sent, low, sway, foot = 0, 0, 0, 0

function C.turn(look: Vector3)
	local at = cam.CFrame.Position
	cam.CFrame = CFrame.lookAt(at, at + Vector3.new(look.X, 0, look.Z))
end
local function footstep(vol)
	local r = U.root()
	local style = C.style
	local pitch = if style == "forest" or style == "yard" then 0.6 elseif style == "home" or style == "quarters" or style == "office" then 0.75 elseif style == "tunnel" or style == "concrete" then 0.92 elseif style == "black" then 0.5 else 1.06
	Audio.play("step", r.Position - Vector3.new(0, 2.8, 0), vol, pitch)
	if C.follow and os.clock() < C.follow then -- somebody keeps pace, a little too late
		local at = r.Position - cam.CFrame.LookVector * Vector3.new(13, 0, 13)
		task.delay(0.24, Audio.play, "step", at, 0.9, 0.62)
	end
end
function C.update(dt)
	local root = U.root()
	local h = root and root.Parent:FindFirstChildOfClass("Humanoid")
	if not h or U.mode ~= "play" then
		return
	end
	local v = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local speed = if root.Anchored then 0 else v.Magnitude
	local was = C.moving
	C.moving = speed > 1.5
	if was and not C.moving and C.follow and os.clock() < C.follow then
		for i = 1, 2 do -- the other one needs two more steps to stop
			task.delay(i * 0.42, Audio.play, "step", root.Position - cam.CFrame.LookVector * Vector3.new(12 - i, 0, 12 - i), 1, 0.62)
		end
		C.follow = nil
	end
	low += ((if C.crouch then -1.7 else 0) - low) * math.min(1, dt * 9)
	local reduced = U.prefs.reduced
	if C.moving then
		C.walked += speed * dt
		if C.walked - foot > (if speed > 13 then 6.4 elseif speed < 7 then 3.4 else 4.6) then
			foot = C.walked
			footstep(if speed > 13 then 1 elseif speed < 7 then 0.22 else 0.55)
		end
	end
	sway += ((if C.moving then 1 else 0) - sway) * math.min(1, dt * 6)
	local a = C.walked * 0.68
	local k = sway * (if reduced or not U.prefs.camera then 0.2 else 1)
	C.shake = math.max(0, C.shake - dt * 0.8)
	local s = C.shake * (if reduced then 0.25 else 1)
	h.CameraOffset = Vector3.new(math.sin(a) * 0.07 * k + (math.random() - 0.5) * s, low + math.abs(math.cos(a)) * 0.1 * k + math.sin(os.clock() * 1.3) * 0.015 + (math.random() - 0.5) * s, -0.3)
	local fov = if speed > 13 and U.prefs.camera and not reduced then 76 elseif U.me:GetAttribute("Hidden") then 62 else 71
	cam.FieldOfView += (fov - cam.FieldOfView) * math.min(1, dt * 5)
	UserInputService.MouseDeltaSensitivity = 0.25 + U.prefs.sens * 1.5
	sent += dt
	if sent > 0.1 then
		sent = 0
		U.remotes.Look:FireServer(cam.CFrame.LookVector, C.torch, C.run and U.modal == nil, C.crouch)
	end
	_ = Rules
end
return C
