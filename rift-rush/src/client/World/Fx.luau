--!strict
-- Small shared visual helpers: bursts, floating text, screen shake, local parts.

local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Fx = {}

local folder: Folder
local shake = 0

function Fx.part(size: Vector3, cf: CFrame, color: Color3, glow: boolean?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Parent = folder
	return p
end

function Fx.tween(target: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?, direction: Enum.EasingDirection?): Tween
	local tween = TweenService:Create(target, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	tween:Play()
	return tween
end

-- A quick puff of sparkles.
function Fx.burst(at: Vector3, color: Color3, count: number, speed: number?)
	local p = Fx.part(Vector3.one * 0.2, CFrame.new(at), color)
	p.Transparency = 1
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 0.7
	emitter.Enabled = false
	emitter.Lifetime = NumberRange.new(0.4, 0.8)
	emitter.Speed = NumberRange.new((speed or 14) * 0.5, speed or 14)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Drag = 3
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0) })
	emitter.Parent = p
	emitter:Emit(count)
	Debris:AddItem(p, 1.2)
end

-- An expanding ring on the ground.
function Fx.ring(at: Vector3, color: Color3, radius: number, seconds: number)
	local p = Fx.part(Vector3.new(0.3, 1, 1), CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2), color, true, Enum.PartType.Cylinder)
	p.Transparency = 0.45
	Fx.tween(p, seconds, { Size = Vector3.new(0.1, radius * 2, radius * 2), Transparency = 1 })
	Debris:AddItem(p, seconds + 0.1)
end

-- Text that pops up in the world and drifts away.
function Fx.say(at: Vector3, text: string, color: Color3, size: number?)
	local anchor = Fx.part(Vector3.one * 0.2, CFrame.new(at), color)
	anchor.Transparency = 1
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(240, 50)
	gui.StudsOffset = Vector3.new(0, 1, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 120
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextSize = size or 26
	label.TextColor3 = color
	label.Text = text
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(42, 26, 74)
	stroke.Parent = label
	Fx.tween(gui, 1.1, { StudsOffset = Vector3.new(0, 4.5, 0) })
	Fx.tween(label, 1.1, { TextTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	Fx.tween(stroke, 1.1, { Transparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	Debris:AddItem(anchor, 1.2)
end

function Fx.shake(amount: number)
	shake = math.max(shake, amount)
end

-- Runs after the camera has moved for the frame.
function Fx.step(dt: number)
	if shake > 0.01 then
		local camera = Workspace.CurrentCamera
		if camera then
			camera.CFrame *= CFrame.Angles((math.random() - 0.5) * shake * 0.03, (math.random() - 0.5) * shake * 0.03, 0)
		end
		shake *= math.exp(-4 * dt)
	end
end

function Fx.start()
	folder = Instance.new("Folder")
	folder.Name = "Effects"
	folder.Parent = Workspace
end

return Fx
