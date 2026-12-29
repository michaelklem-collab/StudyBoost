--!nonstrict
-- The deploy screen backdrop: the selected machine standing on your own flight line.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Defs = require(Shared.Defs.Vehicles)
local Layout = require(Shared.World.Layout)
local Rig = require(Shared.Physics.Rig)
local View = require(script.Parent.View)
local ViewFx = require(script.Parent.ViewFx)
local Factory = require(script.Parent.Factory)
local Camera = require(script.Parent.CameraRig)
local Soldier = require(script.Parent.Soldier)
local S = {}
local me = Players.LocalPlayer
local spawns = nil
local world = nil
local view, model = nil, nil
local rack = nil :: any -- soldier kits hang on a board
local key = ""
local t = 2.6
S.drag = 0

function S.load(w)
	world = w
	spawns = Layout.build(w).spawns
	key = ""
end

local function drop()
	if rack then
		rack.model:Destroy()
		rack = nil
	end
	if view then
		ViewFx.stop(view)
		view:destroy()
		model:Destroy()
		view, model = nil, nil
	end
end

-- a board with the kit's weapons on it
local function hang(d, at: CFrame)
	local m = Instance.new("Model")
	local function plank(size, cf, color, material)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery = true, false, false
		p.Size, p.CFrame, p.Color, p.Material = size, at * cf, color, material
		p.Parent = m
	end
	local dark, steel = Color3.fromRGB(196, 178, 142), Color3.fromRGB(120, 122, 118)
	plank(Vector3.new(7.4, 4.6, 0.2), CFrame.new(), dark, Enum.Material.Wood)
	local lamp = Instance.new("SurfaceLight") -- the board may face away from the sun
	lamp.Face, lamp.Angle, lamp.Range, lamp.Brightness, lamp.Color = Enum.NormalId.Back, 120, 16, 2.2, Color3.fromRGB(255, 236, 208)
	local bar = Instance.new("Part")
	bar.Anchored, bar.CanCollide, bar.CanQuery, bar.Transparency, bar.Size, bar.CFrame = true, false, false, 1, Vector3.new(8, 5, 0.2), at * CFrame.new(0, 0.6, -7)
	bar.Parent = m
	lamp.Parent = bar
	for _, s in { -1, 1 } do
		plank(Vector3.new(0.24, 8.4, 0.3), CFrame.new(s * 3.8, -1.5, 0), steel, Enum.Material.Metal)
	end
	for _, y in { -2.4, 2.4 } do
		plank(Vector3.new(7.8, 0.2, 0.36), CFrame.new(0, y, 0), steel, Enum.Material.Metal)
	end
	local function put(id, x, y)
		for _, q in Factory.clone(Soldier.model(id), m) do
			q.part.Anchored = true
			q.part.CFrame = at * CFrame.new(x, y, -0.36) * CFrame.Angles(0, math.rad(90), 0) * q.offset
		end
	end
	local y = 1.4
	for i, id in d.arms do
		local last = i == #d.arms -- the sidearm shares the bottom row with the grenades
		put(id, if last then 2.2 else 0.2, if last then -1.5 else y)
		y -= 1.45
	end
	for i = 1, d.frags do
		put("Frag", -2.9 + (i - 1) * 0.42, -1.5)
	end
	for i = 1, d.smokes do
		put("Smoke", -2.9 + (d.frags + i - 0.6) * 0.42, -1.5)
	end
	m.Parent = workspace
	return { model = m, at = at }
end

function S.show(id: string?)
	local side = me:GetAttribute("Side")
	local d = id and Defs[id]
	local want = tostring(id) .. tostring(side)
	if want == key or not spawns or not side then
		return
	end
	key = want
	drop()
	if not d or type(d) ~= "table" then
		return
	end
	local list = spawns[side]
	if d.class == "infantry" then
		rack = hang(d, list.jet[5] * CFrame.new(0, 5.4, 0))
		return
	end
	local spot = if d.class == "heli" then list.heli[2] elseif d.boat and list.boat[1] then list.boat[1] else list.jet[5] -- out in the open, in good light
	local rig = Rig.get(id, d)
	model = Instance.new("Model")
	model:SetAttribute("Type", id)
	model:SetAttribute("Team", side)
	model:SetAttribute("Pilot", 0)
	model:SetAttribute("Health", 1)
	model:SetAttribute("MaxHealth", 1)
	local core = Instance.new("Part")
	core.Name = "Core"
	core.Anchored, core.CanCollide, core.CanQuery, core.CanTouch, core.Transparency = true, false, false, false, 1
	core.Size = Vector3.one
	core.CFrame = spot * CFrame.new(0, rig.rideHeight - 0.4 + (if d.boat and not list.boat[1] then d.draft * Config.STUDS_PER_M else 0), 0)
	core.Parent = model
	model.PrimaryPart = core
	model.Parent = workspace
	view = View.new(model)
	view.own = true
	Factory.sharpen(view.template)
end

function S.hide()
	drop()
	key = ""
end

function S.ready(): boolean
	return rack ~= nil or view ~= nil and view.ready == true
end

function S.render(dt: number)
	S.drag *= 0.93
	t += dt * 0.055 + S.drag
	if rack then
		local from = rack.at * CFrame.new(math.sin(t * 2) * 3.4, 0.7, -11)
		Camera.fixed(CFrame.lookAt(from.Position, rack.at.Position) * CFrame.new(-1.6, -0.9, 0), 50, dt)
	elseif view then
		local b = view.template.bounds
		local L = if b then math.max(b.z1 - b.z0, (b.x1 or 0) - (b.x0 or 0)) * Config.STUDS_PER_M else 60
		local shift = -L * 0.02
		Camera.orbit(view.root.Position - Vector3.new(0, L * 0.09, 0), L * 1.62, t, L * 0.27, shift, dt)
	elseif spawns then
		local side = me:GetAttribute("Side") or "Volk"
		local p = spawns[side].infantry[1] or spawns[side].ground[1]
		Camera.orbit(p.Position + Vector3.new(0, 10, 0), 120, t * 0.6, 34, 0, dt)
	end
	_ = world
end

return S
