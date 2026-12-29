--!nonstrict
-- The show at the machine that everybody nearby sees when somebody fuses: the two creatures
-- shake in their glass pods, fly into the reactor, and the new one lands on the pad.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local W = require(ReplicatedStorage.Config.WorldConfig)
local CreatureConfig = require(ReplicatedStorage.Config.CreatureConfig)
local MutationConfig = require(ReplicatedStorage.Config.MutationConfig)
local Rig = require(ReplicatedStorage.Shared.Rig)
local Audio = require(script.Parent.Audio)
local Ui = require(script.Parent.Ui)
local WorldController = require(script.Parent.WorldController)
local F = {}
local queue = {}
local busy = false
local TURN = CFrame.Angles(0, math.pi, 0) -- the machine looks towards +Z

local function spark(parent, color: Color3, n: number, speed: number)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.LightEmission, e.Rate = "rbxasset://textures/particles/sparkles_main.dds", 0.7, 0
	e.Color, e.Size = ColorSequence.new(color), NumberSequence.new(2.2, 0)
	e.Speed, e.SpreadAngle, e.Lifetime = NumberRange.new(speed * 0.5, speed), Vector2.new(180, 180), NumberRange.new(0.7, 1.5)
	e.Parent = parent
	e:Emit(n)
end

-- "" stands for no finish
local function real(skins, i: number): string?
	local s = skins and skins[i]
	return if MutationConfig.isSkin(s) then s else nil
end

local function play(who: string, a: string, b: string, out: string, skins)
	local f = Instance.new("Folder")
	f.Name = "FusionShow"
	f.Parent = workspace
	local at = W.LAB
	local pods = { at * CFrame.new(W.POD_A) * TURN, at * CFrame.new(W.POD_B) * TURN }
	local core = at * CFrame.new(0, 18, -8)
	local rigs = { Rig.new(a, f, 1.25, MutationConfig.paint(skins[1])), Rig.new(b, f, 1.25, MutationConfig.paint(skins[2])) }
	local result
	local t = 0
	local flash = Instance.new("Part")
	flash.Shape, flash.Material, flash.Color = Enum.PartType.Ball, Enum.Material.Neon, Color3.new(1, 1, 1)
	flash.Anchored, flash.CanCollide, flash.CanQuery, flash.CanTouch, flash.CastShadow, flash.Transparency = true, false, false, false, false, 1
	flash.Size, flash.CFrame = Vector3.one, core
	flash.Parent = f
	Audio.play("charge", 1, 0.8)
	while t < 8 do
		local dt = RunService.Heartbeat:Wait()
		t += dt
		if t < 2.6 then
			WorldController.reactor = 0.5 + t * 5
			for i, r in rigs do
				local shake = math.min(t, 1.4) * 0.35
				local cf = pods[i] * CFrame.new(math.sin(t * 41 + i) * shake * 0.4, 0, 0)
				if t > 1.5 then -- up and into the ring
					local k = math.min(1, (t - 1.5) / 1)
					k = k * k * (3 - 2 * k)
					local mid = pods[i].Position:Lerp(core.Position, k) + Vector3.new(0, math.sin(k * math.pi) * 12, 0)
					cf = CFrame.new(mid) * CFrame.Angles(0, k * 14 * (if i == 1 then 1 else -1), k * 3)
				end
				r:show(cf, t * 3, dt)
			end
		elseif not result then
			for _, r in rigs do
				for _, p in r.parts do
					p:Destroy()
				end
			end
			result = Rig.new(out, f, 1.9, MutationConfig.paint(MutationConfig.keep(skins[1], skins[2])))
			result:act()
			Audio.play("boom")
			Audio.fanfare(8)
			spark(flash, CreatureConfig.COLOR[CreatureConfig[out].Rarity], 60, 46)
			local g = Ui.make("BillboardGui", { Name = "Result", Adornee = flash, AlwaysOnTop = true, Size = UDim2.fromOffset(420, 70), StudsOffsetWorldSpace = Vector3.new(0, 7, 0), MaxDistance = 260, LightInfluence = 0, Parent = f })
			Ui.text({ Text = MutationConfig.title(CreatureConfig[out].Name, MutationConfig.keep(skins[1], skins[2])), FontFace = Ui.HEAD, TextSize = 40, TextColor3 = CreatureConfig.COLOR[CreatureConfig[out].Rarity], TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 42), Parent = g })
			Ui.text({ Text = "made by " .. who, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 0, 22), Parent = g, outline = true })
		end
		if result then
			local s = t - 2.6
			WorldController.reactor = math.max(0.5, 13 - s * 8)
			local k = math.min(1, s / 0.7)
			flash.Size = Vector3.one * (4 + math.min(s * 90, 46))
			flash.Transparency = math.min(1, s * 1.7)
			local land = (at * CFrame.new(W.CORE)).Position
			local p = core.Position:Lerp(land, k * k)
			result:show(CFrame.new(p) * TURN * CFrame.Angles(0, math.sin(s * 1.3) * 0.6, 0), t, dt)
		end
	end
	WorldController.reactor = nil
	f:Destroy()
end

function F.start()
	ReplicatedStorage.Remotes.Notify.OnClientEvent:Connect(function(kind: string, _, who: string, a: string, b: string, out: string, skins)
		if kind ~= "Fusion" or #queue > 2 then
			return
		end
		if (workspace.CurrentCamera.CFrame.Position - W.LAB.Position).Magnitude > 400 then
			return
		end
		table.insert(queue, { who, a, b, out, { [1] = real(skins, 1), [2] = real(skins, 2) } })
		if busy then
			return
		end
		busy = true
		while queue[1] do
			local q = table.remove(queue, 1)
			play(q[1], q[2], q[3], q[4], q[5])
		end
		busy = false
	end)
end

return F
