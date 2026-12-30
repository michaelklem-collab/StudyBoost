--!nonstrict
-- A creature in a little window. Still ones are posed once and cost nothing; moving ones are
-- animated as long as they can be seen.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rig = require(ReplicatedStorage.Shared.Rig)
local MutationConfig = require(ReplicatedStorage.Config.MutationConfig)
local Ui = require(script.Parent.Ui)
local P = {}
local moving = {} -- [view] = true
local DARK = Color3.fromRGB(46, 38, 92)

-- opts: alive (animated), shadow (only the outline of an unknown one), sway (degrees to each side), yaw, zoom (> 1: further away)
function P.new(props, opts)
	opts = opts or {}
	props.BackgroundTransparency = 1
	props.Ambient, props.LightColor, props.LightDirection = Color3.fromRGB(196, 196, 214), Color3.fromRGB(255, 246, 230), Vector3.new(-0.5, -0.8, 0.9)
	local frame = Ui.make("ViewportFrame", props)
	local cam = Instance.new("Camera")
	cam.FieldOfView = 32
	cam.Parent = frame
	frame.CurrentCamera = cam
	local v: any = { frame = frame, id = nil, rig = nil, t = 0, sway = opts.sway or 14, yaw = opts.yaw or 24, alive = opts.alive, nextAct = 2 }
	function v.set(id: string?, shadow: boolean?, skin: string?)
		if v.id == id and v.shadow == shadow and v.skin == skin then
			return
		end
		v.id, v.shadow, v.skin = id, shadow, skin
		if v.model then
			v.model:Destroy()
			v.model, v.rig = nil, nil
		end
		if not id then
			return
		end
		v.model = Instance.new("Model")
		v.rig = Rig.new(id, v.model, 1, if shadow then function()
			return DARK, "SmoothPlastic", 0
		end else MutationConfig.paint(skin), shadow or (Ui.touch and not opts.alive))
		v.model.Parent = frame
		local h = v.rig.height
		local d = math.max(h, 5.6, v.rig.recipe.wide * 1.7) * (opts.zoom or 1) / 1.2 * (if opts.alive then 3.05 else 2.7)
		cam.CFrame = CFrame.lookAt(Vector3.new(0, h * 0.5 + d * 0.14, -d), Vector3.new(0, h * 0.48, 0))
		v.rig:show(CFrame.Angles(0, math.rad(-v.yaw), 0), 0.6, 0)
	end
	function v.act()
		if v.rig then
			v.rig:act()
		end
	end
	if opts.alive then
		moving[v] = true
		frame.Destroying:Connect(function()
			moving[v] = nil
		end)
	end
	return v
end

local function seen(o): boolean
	while o and o:IsA("GuiObject") do
		if not o.Visible then
			return false
		end
		o = o.Parent
	end
	return o ~= nil and o:IsA("ScreenGui") and o.Enabled
end
RunService.Heartbeat:Connect(function(dt)
	for v in moving do
		if v.rig and seen(v.frame) then
			v.t += dt
			v.nextAct -= dt
			if v.nextAct <= 0 then
				v.nextAct = 4.5
				v.act()
			end
			v.rig:show(CFrame.Angles(0, math.rad(-v.yaw + math.sin(v.t * 0.8) * v.sway), 0), v.t, dt)
		end
	end
end)

return P
