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
local S = {}
local me = Players.LocalPlayer
local spawns = nil
local world = nil
local view, model = nil, nil
local key = ""
local t = 2.6
S.drag = 0

function S.load(w)
	world = w
	spawns = Layout.build(w).spawns
	key = ""
end

local function drop()
	if view then
		ViewFx.stop(view)
		view:destroy()
		model:Destroy()
		view, model = nil, nil
	end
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
	local spot = if d.class == "jet" then list.jet[5] elseif d.class == "heli" then list.heli[2] else list.ground[3]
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
	core.CFrame = spot * CFrame.new(0, rig.rideHeight - 0.4, 0)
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
	return view ~= nil and view.ready == true
end

function S.render(dt: number)
	S.drag *= 0.93
	t += dt * 0.055 + S.drag
	if view then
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
