--!nonstrict
-- One scriptable camera: chase, cockpit, gunner sight, on foot, orbit and spectate.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Settings = require(script.Parent.Settings)
local Fx = require(script.Parent.Fx)
local M = {}
local S = Config.STUDS_PER_M
local cam = workspace.CurrentCamera
M.mode = "orbit"
M.fp = false
M.fov = 70
local pos, look, up = nil, nil, Vector3.yAxis
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
ray.IgnoreWater = false
ray.CollisionGroup = "Projectile"

local function damp(rate: number, dt: number): number
	return 1 - math.exp(-rate * dt)
end

local function apply(cf: CFrame, fov: number, dt: number, instant: boolean?)
	M.fov += (fov - M.fov) * (if instant then 1 else damp(9, dt))
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = math.clamp(M.fov, 6, 100)
	cam.CFrame = cf * Fx.cameraShake()
	cam.Focus = cf * CFrame.new(0, 0, -12)
end

function M.cut()
	pos, look = nil, nil
end

local function clear(from: Vector3, to: Vector3, ignore): Vector3
	ray.FilterDescendantsInstances = ignore
	local d = to - from
	local h = workspace:Raycast(from, d, ray)
	if h then
		return from + d.Unit * math.max(h.Distance - 1.2, 1)
	end
	return to
end

-- aircraft from outside: sits behind the flight path and looks where the pilot aims
function M.chaseAir(view, aim: Vector3, dt: number, zoom: boolean)
	local b = view.template.bounds
	local L = if b then (b.z1 - b.z0) * S else 60
	local speed = view.vel.Magnitude
	local dir = if look then look:Lerp(aim, damp(9, dt)).Unit else aim
	look = dir
	local upv = if math.abs(dir.Y) > 0.97 then view.cf.UpVector else Vector3.yAxis
	up = up:Lerp(upv, damp(5, dt))
	local stretch = 1 + math.clamp(speed / 900, 0, 0.5)
	local want = view.pos - dir * L * (1.05 * stretch) + up * L * 0.24
	local at = clear(view.pos + up * 5, want, { view.model })
	pos = at
	apply(CFrame.lookAt(at, at + dir, up), if zoom then 32 else Settings.get("fov") + math.clamp(speed / 60, 0, 12), dt)
end

-- eye point with head sway from acceleration
local sway = Vector3.zero
function M.cockpit(view, headYaw: number, headPitch: number, dt: number, zoom: boolean)
	local eye = view:point("eye")
	if not eye then
		return
	end
	local g = Vector3.new(0, -(math.clamp(view.g, -3, 9) - 1) * 0.018, math.clamp(view.throttle - 0.5, -1, 1) * 0.03)
	sway = sway:Lerp(g, damp(5, dt))
	local base = CFrame.fromMatrix(eye.Position, view.cf.RightVector, view.cf.UpVector)
	apply(base * CFrame.new(sway) * CFrame.Angles(0, headYaw, 0) * CFrame.Angles(headPitch, 0, 0), if zoom then 30 else Settings.get("fov") + 6, dt)
end

function M.chaseGround(view, yaw: number, pitch: number, dist: number, dt: number, zoom: boolean)
	local rot = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	local base = view.pos + Vector3.new(0, if view.d.boat then 5 + view.d.turretY * 3.4 else 8.5, 0)
	pos = if pos then pos:Lerp(base, damp(22, dt)) else base
	if (pos - base).Magnitude > 30 then
		pos = base
	end
	local want = pos + rot:VectorToWorldSpace(Vector3.new(0, 1.5, dist))
	local at = clear(pos, want, { view.model })
	apply(CFrame.new(at) * rot, if zoom then 34 else Settings.get("fov"), dt)
end

function M.sight(at: Vector3, dir: Vector3, upv: Vector3, fov: number, dt: number)
	apply(CFrame.lookAt(at, at + dir, upv), fov, dt)
end

function M.foot(head: Vector3, yaw: number, pitch: number, dt: number, zoom: boolean, bob: Vector3, zoomFov: number?, lean: number?)
	apply(CFrame.new(head) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0) * CFrame.new(bob) * CFrame.Angles(0, 0, lean or 0), if zoom then (zoomFov or 42) else Settings.get("fov") + 4, dt)
end

function M.behind(target: Vector3, yaw: number, pitch: number, dist: number, dt: number, ignore)
	local rot = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	pos = if pos then pos:Lerp(target, damp(14, dt)) else target
	apply(CFrame.new(clear(pos, pos + rot:VectorToWorldSpace(Vector3.new(0, 0, dist)), ignore)) * rot, Settings.get("fov"), dt)
end

-- hangar beauty shot
function M.orbit(target: Vector3, radius: number, t: number, height: number, shift: number, dt: number)
	local a = t
	local from = target + Vector3.new(math.sin(a) * radius, height, math.cos(a) * radius)
	local cf = CFrame.lookAt(from, target)
	apply(cf * CFrame.new(shift, 0, 0), 46, dt, true)
end

function M.fixed(cf: CFrame, fov: number, dt: number)
	apply(cf, fov, dt)
end

-- world point -> screen, plus whether it is in front
function M.project(p: Vector3): (Vector2, boolean)
	local v = cam:WorldToViewportPoint(p)
	return Vector2.new(v.X, v.Y), v.Z > 0
end

function M.toWorld(v: Vector2): Ray
	return cam:ViewportPointToRay(v.X, v.Y)
end

return M
