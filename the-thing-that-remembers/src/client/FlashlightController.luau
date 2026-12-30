--!nonstrict
-- The torch: a wide soft light and a narrow bright one, following the head a little late. It gets
-- weak with the battery but never quite dark, and it does not like the Remnant.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Kit = require(Shared.World.Kit)
local ShopData = require(Shared.ShopData)
local Camera = require(script.Parent.CameraController)
local U = require(script.Parent.State)
local F = { fear = 0 }
local cam = workspace.CurrentCamera
local function lamp(parent)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = "Torch", true, false, false, false, 1, Vector3.one * 0.1
	local wide, core = Instance.new("SpotLight"), Instance.new("SpotLight")
	wide.Angle, wide.Range, wide.Face, wide.Shadows = 78, 46, Enum.NormalId.Front, true
	core.Angle, core.Range, core.Face, core.Shadows = 34, 60, Enum.NormalId.Front, false
	wide.Parent, core.Parent, p.Parent = p, p, parent
	return { part = p, wide = wide, core = core, cf = CFrame.new() }
end
local own = lamp(workspace)
local others = {}
F.own = own
local flick, nextFlick = 1, 0
local function light(l, player, power)
	local i = ShopData.ITEM[player:GetAttribute("Torch") or "torch_std"] or ShopData.ITEM.torch_std
	local c = Kit.rgb(i.color)
	local on = player:GetAttribute("Light") == true and U.mode == "play" and not player:GetAttribute("Hidden")
	if player == U.me then
		on = on and Camera.torch
	end
	l.wide.Enabled, l.core.Enabled = on, on
	l.wide.Color, l.core.Color = c, c
	l.wide.Brightness, l.core.Brightness = 1.5 * power, 2.6 * power
end
function F.update(dt)
	local cf = cam.CFrame * CFrame.new(0.5, -0.55, -0.2)
	own.cf = CFrame.new(cf.Position) * own.cf.Rotation:Lerp(cam.CFrame.Rotation, math.min(1, dt * 14))
	own.part.CFrame = own.cf
	local b = U.me:GetAttribute("Battery") or 1
	local weak = 0.32 + 0.68 * math.min(1, b * 5)
	if os.clock() > nextFlick then -- short dips, never a strobe
		if flick < 1 then
			flick, nextFlick = 1, os.clock() + (if F.fear > 0.3 then 0.5 + math.random() * 1.2 elseif b < 0.12 then 2 + math.random() * 4 else 25 + math.random() * 60)
		else
			flick, nextFlick = if U.prefs.reduced then 0.8 else 0.35, os.clock() + 0.07 + math.random() * 0.1
		end
	end
	light(own, U.me, weak * flick * (0.7 + U.prefs.torch * 0.6))
	for _, p in Players:GetPlayers() do -- the light of the others
		if p ~= U.me then
			local r = p.Character and p.Character:FindFirstChild("Head")
			if r and p:GetAttribute("Playing") then
				local l = others[p] or lamp(workspace)
				others[p] = l
				l.part.CFrame = r.CFrame * CFrame.new(0.6, -1, -0.7)
				light(l, p, 0.8)
				l.wide.Shadows = false
			elseif others[p] then
				others[p].part:Destroy()
				others[p] = nil
			end
		end
	end
	for p, l in others do
		if not p.Parent then
			l.part:Destroy()
			others[p] = nil
		end
	end
end
return F
