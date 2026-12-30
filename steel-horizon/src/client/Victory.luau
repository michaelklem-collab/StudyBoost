--!nonstrict
-- The end of a battle: the three best soldiers of the winning side on a podium, fireworks, and a
-- camera that comes in from far above.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Body = require(Shared.World.Body)
local Gear = require(Shared.Defs.Gear)
local Camera = require(script.Parent.CameraRig)
local Soldier = require(script.Parent.Soldier)
local Emotes = require(script.Parent.Emotes)
local Fx = require(script.Parent.Fx)
local Audio = require(script.Parent.Audio)
local Stage = require(script.Parent.Stage)
local V = {}
local match = ReplicatedStorage:WaitForChild("Match")
V.world = nil :: any
V.spawns = nil :: any
local scene = nil :: any

-- a figure to look at: look = {outfit, hat, held}. Its root is fixed; Emotes can move it.
function V.figure(side: string, look, cf: CFrame, parent)
	local m = Body("Figure")
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			p.Anchored = p.Name == "HumanoidRootPart"
		end
	end
	local suit = Gear.ITEMS["outfit:" .. (look.outfit or "field")] or Gear.ITEMS["outfit:field"]
	local shirt = suit.shirt[side] or suit.shirt.Volk
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "Head" then
			p.Color = if string.find(p.Name, "Leg") then shirt:Lerp(Color3.new(), 0.12) else shirt
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.EvaluateStateMachine = false
	end
	m:SetAttribute("Hat", look.hat or "helmet")
	m:SetAttribute("Held", look.held or "AK74")
	m:SetAttribute("Side", side)
	m:PivotTo(cf)
	m.Parent = parent or workspace
	task.spawn(Soldier.equip, m)
	return m
end

-- the table the server has sent, bots included: { name, side, score, kills, deaths, player }
function V.ranks(): { any }
	local list = {}
	for _, row in string.split(match:GetAttribute("Ranks") or "", "|") do
		local q = string.split(row, ";")
		if #q == 5 then
			local e = { name = q[1], side = q[2], score = tonumber(q[3]), kills = tonumber(q[4]), deaths = tonumber(q[5]) } :: any
			for _, p in Players:GetPlayers() do
				if p.DisplayName == e.name and p:GetAttribute("Side") == e.side then
					e.player = p
				end
			end
			table.insert(list, e)
		end
	end
	return list
end
-- the three for the podium: of the winning side, or simply the first three
local function best(side: string): { any }
	local list = {}
	for _, e in V.ranks() do
		if e.side == side or string.sub(side, 1, 5) == "Solo_" then
			table.insert(list, e)
		end
	end
	return list
end
V.best = best

function V.stop()
	if scene then
		scene.model:Destroy()
		scene = nil
		Stage.hide()
	end
end

function V.start()
	V.stop()
	local win = match:GetAttribute("Winner")
	local side = if win and win ~= "Draw" then win else (Players.LocalPlayer:GetAttribute("Side") or "Volk")
	if not V.spawns then
		return
	end
	local at
	if V.world and V.world.voxel then
		Stage.show(V.world.def.biome)
		at = Stage.AT
	else
		at = V.spawns[side].jet[5] * CFrame.Angles(0, math.pi, 0)
	end
	local model = Instance.new("Model")
	model.Name = "Podium"
	local function block(size, cf, color, material)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.Size, p.CFrame, p.Color, p.Material = true, false, false, size, at * cf, color, material or Enum.Material.SmoothPlastic
		p.Parent = model
		return p
	end
	local col = Config.TEAMS[side].color
	local PLACES = { { 0, 4.4 }, { -6.2, 3.1 }, { 6.2, 2.2 } }
	for _, q in PLACES do
		block(Vector3.new(6, q[2], 5.4), CFrame.new(q[1], q[2] / 2, 0), col)
		block(Vector3.new(6.1, 0.4, 5.5), CFrame.new(q[1], q[2] - 0.2, 0), Color3.fromRGB(255, 202, 40))
	end
	for x = -1, 1, 2 do -- banners
		block(Vector3.new(0.5, 21, 0.5), CFrame.new(x * 13, 10.5, 3), Color3.fromRGB(210, 214, 220), Enum.Material.Metal)
		block(Vector3.new(5.2, 13, 0.25), CFrame.new(x * 10.1, 13.4, 3), col, Enum.Material.Fabric)
		block(Vector3.new(5.2, 1, 0.3), CFrame.new(x * 10.1, 7.4, 3), Color3.fromRGB(255, 202, 40), Enum.Material.Fabric)
	end
	model.Parent = workspace
	scene = { model = model, at = at, t = 0, figures = {}, side = side, burst = 0.8 }
	local list = best(side)
	local moves = { "cheer", "salute", "wave" }
	for i, q in PLACES do
		local e = list[i]
		local p = e and e.player
		if e or i == 1 then
			local held = p and p:GetAttribute("Arms")
			local look = { outfit = p and p:GetAttribute("Outfit") or "field", hat = p and p:GetAttribute("Hat") or "helmet", held = if held and held ~= "" then string.split(held, ";")[1] else "AK74" }
			local f = V.figure(if e then e.side else side, look, at * CFrame.new(q[1], q[2] + 3, 0), model)
			table.insert(scene.figures, { model = f, move = moves[i], player = p })
		end
	end
	Camera.cut()
end

function V.on(): boolean
	return scene ~= nil
end

-- drives the camera while the result is on screen
function V.render(dt: number)
	local s = scene
	if not s then
		return
	end
	s.t += dt
	local k = 1 - (1 - math.clamp(s.t / 4.5, 0, 1)) ^ 3
	local far = 95 - 71 * k
	local a = 1.1 * (1 - k) + math.sin(s.t * 0.22) * 0.22
	local target = s.at * CFrame.new(0, 7, 0)
	local from = (target * CFrame.new(math.sin(a) * far, 62 * (1 - k) + 1.5, -math.cos(a) * far)).Position
	Camera.fixed(CFrame.lookAt(from, target.Position), 46, dt)
	for _, f in s.figures do
		if f.model.Parent then
			Emotes.play(f.model, f.move)
		end
	end
	s.burst -= dt
	if s.burst <= 0 then -- fireworks
		s.burst = 0.35 + math.random() * 0.5
		local p = (s.at * CFrame.new(math.random(-60, 60), math.random(34, 64), math.random(26, 70))).Position
		Fx.firework(p, if math.random() < 0.5 then Config.TEAMS[s.side].color else Color3.fromHSV(math.random(), 0.7, 1))
		Audio.at("explosion_far", p, 0.35, 2 + math.random() * 0.6, 900)
	end
end
return V
