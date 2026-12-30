--!nonstrict
-- Eggs in their nests and fishing, as this player sees them.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local FindConfig = require(ReplicatedStorage.Config.FindConfig)
local CreatureConfig = require(ReplicatedStorage.Config.CreatureConfig)
local MutationConfig = require(ReplicatedStorage.Config.MutationConfig)
local W = require(ReplicatedStorage.Config.WorldConfig)
local Rig = require(ReplicatedStorage.Shared.Rig)
local Audio = require(script.Parent.Audio)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local F: any = { note = nil, gain = nil, reveal = nil }
local player = Players.LocalPlayer
local V3, CF, at = Vector3.new, CFrame.new, Ui.at
local MID = Enum.TextXAlignment.Center

local function root()
	local c = player.Character
	return c and c.PrimaryPart
end
local folder = Instance.new("Folder")
folder.Name = "Finds"
folder.Parent = workspace

-- nests --------------------------------------------------------------------------------------------
-- seconds until nest i has an egg for this player
function F.nestWait(i: number): number
	local back = State.data and State.data.nests[tostring(i)] or 0
	local left = back - workspace:GetServerTimeNow()
	return if left > 0 and left <= FindConfig.NEST_WAIT + 5 then left else 0
end
local nests = {} -- [i] = {rig, sign}
local function dropNest(n)
	if n.model then
		n.model:Destroy()
		n.model, n.rig, n.sign = nil, nil, nil
	end
end
local function showNests(eye: Vector3)
	for i, q in W.NESTS do
		local n = nests[i] or { t = i }
		nests[i] = n
		local far = (q.at - eye).Magnitude
		local left = F.nestWait(i)
		local full = left == 0
		if far > (if State.touch then 190 else 300) or n.full ~= full then
			dropNest(n)
		end
		n.full = full
		if far <= (if State.touch then 170 else 270) and not n.model and State.data then
			n.model = Instance.new("Model")
			n.model.Name = "Nest" .. i
			local hold = Instance.new("Part")
			hold.Anchored, hold.CanCollide, hold.CanQuery, hold.CanTouch, hold.Transparency = true, false, false, false, 1
			hold.Size, hold.CFrame = Vector3.one, CF(q.at + V3(0, if full then 9.6 else 5, 0))
			hold.Parent = n.model
			local g = Ui.make("BillboardGui", { Name = "Sign", Adornee = hold, Size = UDim2.fromOffset(190, 50), MaxDistance = 150, LightInfluence = 0, Parent = n.model })
			local egg = FindConfig.EGG[q.world]
			Ui.text({ Text = if full then egg.Name else "Empty nest", FontFace = Ui.HEAD, TextSize = 22, TextColor3 = if full then Ui.YELLOW else Ui.WHITE, TextXAlignment = MID, Size = UDim2.new(1, 0, 0, 26), Parent = g })
			n.sign = Ui.text({ Name = "Time", Text = if full then "for you!" else "", TextSize = 16, TextXAlignment = MID, Position = at(0, 25), Size = UDim2.new(1, 0, 0, 20), Parent = g, outline = true })
			if full then
				n.rig = Rig.new(egg.Shape, n.model, 1.15, nil, State.touch)
				n.rig.phase = i
			end
			n.model.Parent = folder
		end
		if n.sign and not full then
			n.sign.Text = string.format("new egg in %d:%02d", left // 60, left % 60)
		end
	end
	for _, p in CollectionService:GetTagged("Nest") do
		local n = nests[p:GetAttribute("Nest")]
		local q = p:FindFirstChildOfClass("ProximityPrompt")
		if n and q then
			q.Enabled = n.full == true
		end
	end
end
function F.take(i: number)
	local ok, res = State.ask("Nest", i)
	if ok then
		Audio.fanfare(5)
		F.note("You found a " .. FindConfig.EGG[res.kind].Name .. "! Walk to hatch it.", Ui.YELLOW)
	else
		Audio.play("no")
		F.note(res, Ui.RED)
	end
end

-- fishing --------------------------------------------------------------------------------------------
local _, stage = Ui.screen("FishUI", 12)
local pull = Ui.button({ Name = "Pull", Visible = false, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if Ui.touch then -84 else -100), Size = at(280, 84), TextSize = 34, Parent = stage }, "WAIT...", Ui.SOFT, function()
	F.pull()
end)
local hint = Ui.text({ Name = "Hint", Visible = false, Text = "", TextSize = 19, TextXAlignment = MID, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if Ui.touch then -174 else -192), Size = at(560, 26), Parent = stage, outline = true })
local line: any = nil -- {world, at, bite, parts}
F.line = function()
	return line
end
local function piece(shape, size: Vector3, color: Color3)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.Color, p.Material = shape, size, color, Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = line.model
	return p
end
local function stop()
	if line then
		line.model:Destroy()
		line = nil
	end
	pull.Visible, hint.Visible = false, false
	for _, p in CollectionService:GetTagged("Pier") do
		p:FindFirstChildOfClass("ProximityPrompt").Enabled = true
	end
end
F.stop = stop
function F.cast(world: string)
	if line then
		return
	end
	local model = Instance.new("Model")
	model.Name = "Fishing"
	line = { world = world, at = W.WORLDS[world].FLOAT, t = 0, model = model }
	local ok, why = State.ask("Cast", world)
	if not ok then
		stop()
		Audio.play("no")
		F.note(why, Ui.RED)
		return
	elseif not line then
		return
	end
	for _, p in CollectionService:GetTagged("Pier") do
		p:FindFirstChildOfClass("ProximityPrompt").Enabled = false
	end
	Audio.play("open")
	line.rod = piece(Enum.PartType.Cylinder, V3(7, 0.34, 0.34), Color3.fromRGB(150, 92, 52))
	line.grip = piece(Enum.PartType.Cylinder, V3(1.6, 0.56, 0.56), Ui.RED)
	line.cord = piece(Enum.PartType.Block, V3(0.08, 0.08, 1), Ui.WHITE)
	line.top = piece(Enum.PartType.Ball, V3(1.7, 1.7, 1.7), Ui.RED)
	line.low = piece(Enum.PartType.Ball, V3(1.55, 1.55, 1.55), Ui.WHITE)
	line.ring = piece(Enum.PartType.Cylinder, V3(0.1, 3, 3), Ui.WHITE)
	line.ring.Transparency = 0.6
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Rate, e.LightEmission = "rbxasset://textures/particles/sparkles_main.dds", 0, 0.3
	e.Color, e.Size = ColorSequence.new(Color3.fromRGB(210, 244, 255)), NumberSequence.new(1, 0)
	e.Speed, e.Lifetime, e.SpreadAngle, e.Acceleration = NumberRange.new(8, 15), NumberRange.new(0.4, 0.8), Vector2.new(50, 50), V3(0, -30, 0)
	e.Parent = line.ring
	line.splash = e
	local g = Ui.make("BillboardGui", { Name = "Bang", Adornee = line.top, Size = UDim2.fromOffset(80, 80), StudsOffsetWorldSpace = V3(0, 4, 0), Enabled = false, LightInfluence = 0, AlwaysOnTop = true, Parent = model })
	Ui.text({ Text = "!", FontFace = Ui.HEAD, TextSize = 70, TextColor3 = Ui.YELLOW, TextXAlignment = MID, Size = UDim2.fromScale(1, 1), Parent = g })
	line.bang = g
	model.Parent = folder
	pull.Visible, hint.Visible = true, true
	Ui.setButton(pull, "WAIT...", Ui.SOFT)
	hint.Text = "Wait until something bites. Then pull, fast!"
end
local function bite()
	if not line or line.bite then
		return
	end
	line.bite = os.clock()
	line.bang.Enabled = true
	line.splash:Emit(18)
	Ui.setButton(pull, "PULL!", Ui.GREEN)
	hint.Text = if Ui.touch then "NOW!" else "NOW! Click PULL or press E."
	Audio.play("orb", 1.6)
	Audio.play("bounce", 1.6, 0.6)
end
function F.pull()
	if not line or line.asked then
		return
	end
	line.asked = true
	local ok, res = State.ask("Reel")
	if line and ok then
		line.splash:Emit(30)
	end
	stop()
	if not ok then
		Audio.play("no")
		F.note(res, Ui.ORANGE)
	elseif res.id then
		F.reveal(res)
	else
		Audio.fanfare(2)
		F.note(res.loot .. "!", Ui.WHITE)
		F.gain(res)
	end
end
local function fish(r, dt: number)
	line.t += dt
	if not line.rod then
		return
	end
	-- walked away, or slept through it
	if (r.Position - W.WORLDS[line.world].PIER_AT).Magnitude > FindConfig.PIER_REACH + 6 or (line.bite and os.clock() - line.bite > FindConfig.WINDOW + 0.5) then
		if not line.asked then
			F.note(if line.bite then "Too late! It got away." else "You left the pier.", Ui.ORANGE)
			stop()
		end
		return
	end
	local t = line.t
	local wild = line.bite ~= nil
	local hand = r.CFrame * CF(1.2, 0.2, -1.2)
	local rod = CFrame.lookAt(hand.Position, V3(line.at.X, hand.Position.Y, line.at.Z)) * CFrame.Angles(math.rad(if wild then 34 + math.sin(t * 40) * 5 else 40), 0, 0)
	line.rod.CFrame = rod * CF(0, 0, -3.4) * CFrame.Angles(0, math.pi / 2, 0)
	line.grip.CFrame = rod * CF(0, 0, -0.4) * CFrame.Angles(0, math.pi / 2, 0)
	local tip = (rod * CF(0, 0, -6.9)).Position
	local go = math.clamp(t / 0.5, 0, 1) -- the throw
	local to = line.at + V3(0, if wild then -0.7 + math.sin(t * 26) * 0.45 else math.sin(t * 2.6) * 0.16, 0)
	local p = tip:Lerp(to, go) + V3(0, math.sin(go * math.pi) * 5, 0)
	line.top.CFrame, line.low.CFrame = CF(p + V3(0, 0.25, 0)), CF(p - V3(0, 0.25, 0))
	local mid = (tip + p) / 2
	line.cord.Size = V3(0.08, 0.08, math.max(0.2, (tip - p).Magnitude))
	line.cord.CFrame = CFrame.lookAt(mid, p)
	local k = if wild then t * 3 % 1 else t * 0.6 % 1
	line.ring.Size = V3(0.1, 2 + k * 5, 2 + k * 5)
	line.ring.CFrame = CF(line.at - V3(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	line.ring.Transparency = if go < 1 then 1 else 0.4 + k * 0.6
end

function F.start()
	ReplicatedStorage.Remotes.Notify.OnClientEvent:Connect(function(kind: string, id, skin)
		if kind == "Bite" then
			bite()
		elseif kind == "Catwalk" and CreatureConfig[id] and not W.worldAt(workspace.CurrentCamera.CFrame.Position) then
			F.note(MutationConfig.title(CreatureConfig[id].Name, skin) .. " is on the catwalk!", CreatureConfig.COLOR.Legendary)
		end
	end)
	-- an egg is ready
	for i = 1, FindConfig.EGGS_MAX do
		local was: any = nil
		player:GetAttributeChangedSignal("Egg" .. i):Connect(function()
			local e = State.data and State.data.eggs[i]
			local m = player:GetAttribute("Egg" .. i)
			if e and m and was and was < m and m >= FindConfig.EGG[e.k].Need then
				Audio.fanfare(6)
				F.note("Your " .. FindConfig.EGG[e.k].Name .. " is ready to hatch! Open PETS.", Ui.YELLOW)
			end
			was = m
		end)
	end
	local slow = 1
	RunService.Heartbeat:Connect(function(dt)
		slow += dt
		if slow > 0.5 then
			slow = 0
			showNests(workspace.CurrentCamera.CFrame.Position)
		end
		local t = workspace:GetServerTimeNow() % 10000
		for i, n in nests do
			if n.rig then
				if math.random() < dt / 5 then
					n.rig:act()
				end
				local list = n.rig:pose(CF(W.NESTS[i].at + V3(0, 1.7, 0)), t, dt)
				workspace:BulkMoveTo(n.rig.parts, list, Enum.BulkMoveMode.FireCFrameChanged)
			end
		end
		local r = root()
		if line and r then
			fish(r, dt)
		end
	end)
end

return F
