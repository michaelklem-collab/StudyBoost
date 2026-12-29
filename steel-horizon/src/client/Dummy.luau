--!nonstrict
-- A vehicle that exists only on this screen: for displays, for the armoury, and for the
-- aircraft of an airstrike. Move it through .core.CFrame.
local View = require(script.Parent.View)
local ViewFx = require(script.Parent.ViewFx)

return function(id: string, side: string, at: CFrame, more)
	local model = Instance.new("Model")
	for k, v in { Type = id, Team = side, Pilot = 0, Health = 1, MaxHealth = 1 } do
		model:SetAttribute(k, v)
	end
	for k, v in more or {} do
		model:SetAttribute(k, v)
	end
	local core = Instance.new("Part")
	core.Name = "Core"
	core.Anchored, core.CanCollide, core.CanQuery, core.CanTouch, core.Transparency = true, false, false, false, 1
	core.Size, core.CFrame = Vector3.one, at
	core.Parent = model
	model.PrimaryPart = core
	model.Parent = workspace
	local d = { model = model, core = core, view = View.new(model) }
	function d.destroy()
		ViewFx.stop(d.view)
		d.view:destroy()
		model:Destroy()
	end
	return d
end
