--!nonstrict
-- The big events on this screen: the giant in the fountain and its shock waves, falling stars,
-- the parade, fireworks. What is going on is read from the attributes of ReplicatedStorage.Event.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local W = require(ReplicatedStorage.Config.WorldConfig)
local CreatureConfig = require(ReplicatedStorage.Config.CreatureConfig)
local EventConfig = require(ReplicatedStorage.Config.EventConfig)
local MutationConfig = require(ReplicatedStorage.Config.MutationConfig)
local Rig = require(ReplicatedStorage.Shared.Rig)
local Audio = require(script.Parent.Audio)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local E: any = { note = nil, gain = nil }
local player = Players.LocalPlayer
local box = ReplicatedStorage:WaitForChild("Event")
local V3, CF = Vector3.new, CFrame.new
local at = Ui.at
local MID = Enum.TextXAlignment.Center

local function root()
	local c = player.Character
	return c and c.PrimaryPart
end
local function foot(r): number -- how high the middle of the body is over the ground
	local h = r.Parent:FindFirstChildOfClass("Humanoid")
	return (if h then h.HipHeight else 2) + r.Size.Y / 2
end
function E.left(): number
	return math.max(0, (box:GetAttribute("Ends") or 0) - workspace:GetServerTimeNow())
end
function E.untilNext(): number
	return math.max(0, (box:GetAttribute("Next") or 0) - workspace:GetServerTimeNow())
end

-- life of the giant and the button -------------------------------------------------------------------
local _, stage = Ui.screen("EventUI", 11)
local bar = Ui.frame({ Name = "Boss", Visible = false, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 92), Size = at(520, 34), BackgroundColor3 = Ui.INK, Parent = stage }, 17, 4)
local fill = Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.RED, Parent = bar }, 17)
Ui.shine(fill)
local barText = Ui.text({ Name = "T", Text = "", TextSize = 19, TextXAlignment = MID, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = bar, outline = true })
local dizzy = 0
local mine = 0
local bonk = Ui.button({ Name = "Bonk", Visible = false, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if Ui.touch then -92 else -102), Size = at(200, 70), TextSize = 36, Parent = stage }, "BONK!", Ui.RED, function()
	E.bonk()
end)
local shake = 0
function E.bonk()
	local e = EventConfig.now()
	if not e or e.Id ~= "Giant" then
		return
	end
	if os.clock() < dizzy then
		E.note("You are dizzy! Jump over the rings.", Ui.ORANGE)
		return
	end
	local ok, res = State.ask("Bonk")
	if ok then
		mine += 1
		shake = 1
		Audio.play("bounce", 1.5 + math.random() * 0.4, 0.5)
		E.pow(res)
	elseif res ~= "Slow down a little." then
		E.note(res, Ui.RED)
	end
end

local folder: any = nil
local thing: any = nil -- what is on now: {id, step = function(dt, t), stop}
local function emitter(parent, color: ColorSequence, props)
	local e = Instance.new("ParticleEmitter") :: any
	e.Texture, e.LightEmission, e.Color, e.Rate = "rbxasset://textures/particles/sparkles_main.dds", 0.7, color, 0
	for k, v in props do
		e[k] = v
	end
	e.Parent = parent
	return e
end
local function part(shape, size: Vector3, color: Color3, neon: boolean?)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.Color, p.Material = shape, size, color, if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = folder
	return p
end
local WORDS = { "BONK!", "POW!", "BOING!", "SPLAT!", "BOOP!", "WHAM!" }

local function giant()
	local id = box:GetAttribute("Giant")
	local rig = Rig.new(id, folder, EventConfig.GIANT_SCALE)
	local start = box:GetAttribute("Start")
	local anchor = part(Enum.PartType.Block, V3(30, 4, 30), Ui.WHITE)
	anchor.Transparency, anchor.CFrame = 1, CF(W.ARENA + V3(0, rig.height * 0.5, 0))
	local dust = emitter(anchor, ColorSequence.new(Ui.WHITE, Ui.BLUE), { Speed = NumberRange.new(30, 60), Size = NumberSequence.new(5, 0), Lifetime = NumberRange.new(0.8, 1.6), SpreadAngle = Vector2.new(180, 60) })
	-- a crown of names over its head
	local sign = Ui.make("BillboardGui", { Name = "Boss", Adornee = anchor, Size = UDim2.fromOffset(460, 60), StudsOffsetWorldSpace = V3(0, rig.height * 0.62, 0), MaxDistance = 700, LightInfluence = 0, AlwaysOnTop = true, Parent = folder })
	Ui.text({ Text = "GIANT " .. string.upper(CreatureConfig[id].Name), FontFace = Ui.HEAD, TextSize = 34, TextColor3 = Ui.YELLOW, TextXAlignment = MID, Size = UDim2.fromScale(1, 1), Parent = sign })
	local N = 40
	local rings = {}
	for i = 1, 2 do
		local q = { parts = {}, cfs = {}, wave = 0 }
		for k = 1, N do
			q.parts[k] = part(Enum.PartType.Block, V3(1, 2.2, 1.6), if k % 2 == 0 then Ui.YELLOW else Ui.ORANGE, true)
			q.parts[k].Name = "Wave"
			q.cfs[k] = CF(0, -500, 0)
		end
		rings[i] = q
	end
	local landed, met, nextAct = false, 0, 3
	mine = 0
	function E.pow(n: number)
		local sign2 = Ui.make("BillboardGui", { Name = "Pow", Adornee = anchor, AlwaysOnTop = true, Size = UDim2.fromOffset(220, 60), LightInfluence = 0, StudsOffsetWorldSpace = V3((math.random() - 0.5) * 34, (math.random() - 0.3) * 26, -18), Parent = folder })
		local t = Ui.text({ Text = WORDS[math.random(#WORDS)] .. (if n > 1 then "  x" .. n else ""), FontFace = Ui.HEAD, TextSize = 34, TextColor3 = ({ Ui.YELLOW, Ui.WHITE, Ui.PINK, Ui.GREEN })[math.random(4)], TextXAlignment = MID, Rotation = math.random(-14, 14), Size = UDim2.fromScale(1, 1), Parent = sign2 })
		Ui.animate(t, 0.7, function(k)
			t.Position = at(0, -50 * k)
			t.TextTransparency = math.max(0, k * 2 - 1)
		end, function()
			sign2:Destroy()
		end)
	end
	return function(dt: number)
		local t = workspace:GetServerTimeNow() - start
		-- falls from the sky, then bathes
		local fall = math.clamp(1 - t / 2, 0, 1)
		local y = W.ARENA.Y + 1 + fall * fall * 320
		if fall == 0 and not landed then
			landed = true
			dust:Emit(60)
			Audio.play("boom", 0.6, 1.4)
			rig:act()
		end
		nextAct -= dt
		if nextAct <= 0 and landed then
			nextAct = 6
			rig:act()
		end
		shake = math.max(0, shake - dt * 4)
		local squash = CFrame.Angles(math.sin(t * 40) * shake * 0.05, 0, math.sin(t * 47) * shake * 0.06)
		local r = root()
		local look = if r and (r.Position - W.ARENA).Magnitude < 200 then r.Position else V3(0, 0, -100)
		local yaw = CFrame.lookAt(V3(W.ARENA.X, 0, W.ARENA.Z), V3(look.X, 0, look.Z))
		local list = rig:pose(CF(W.ARENA.X, y, W.ARENA.Z) * yaw.Rotation * squash, t, dt)
		workspace:BulkMoveTo(rig.parts, list, Enum.BulkMoveMode.FireCFrameChanged)
		-- rings run outwards; whoever stays on the ground is swept off their feet
		local k = (t - EventConfig.WAVE_FIRST) / EventConfig.WAVE_EVERY
		for i, q in rings do
			local n = math.floor(k) - (i - 1)
			local radius = (t - EventConfig.WAVE_FIRST - n * EventConfig.WAVE_EVERY) * EventConfig.WAVE_SPEED
			local on = n >= 0 and radius < EventConfig.WAVE_REACH and radius > 14
			if on or q.on then
				q.on = on
				local long = 2 * math.pi * radius / N * 1.05
				for s = 1, N do
					if on then
						q.parts[s].Size = V3(math.max(0.5, long), 2.2, 1.6)
					end
					q.cfs[s] = if on then CF(W.ARENA) * CFrame.Angles(0, s / N * 2 * math.pi, 0) * CF(0, 1.1, radius) else CF(0, -500, 0)
				end
				workspace:BulkMoveTo(q.parts, q.cfs, Enum.BulkMoveMode.FireCFrameChanged)
			end
			if on and r and n + 1 > met then
				local d = (r.Position - W.ARENA) * V3(1, 0, 1)
				if radius >= d.Magnitude then
					met = n + 1
					local h = player.Character:FindFirstChildOfClass("Humanoid")
					local feet = r.Position.Y - (if h then h.HipHeight else 2) - r.Size.Y / 2
					if feet < W.ARENA.Y + 2.2 and d.Magnitude < EventConfig.WAVE_REACH and d.Magnitude > 1 then
						dizzy = os.clock() + 1.6
						r.AssemblyLinearVelocity = d.Unit * 46 + V3(0, 52, 0)
						Audio.play("bounce", 0.8)
						E.note("Whoops! Jump over the rings!", Ui.ORANGE)
					end
				end
			end
		end
	end
end

local function rainbow()
	local seed, start = box:GetAttribute("Seed"), box:GetAttribute("Start")
	local stars = {}
	for i = 1, EventConfig.STARS do
		local a = part(Enum.PartType.Block, V3(2.6, 2.6, 0.9), Color3.fromHSV(i * 0.13 % 1, 0.45, 1), true)
		local b = part(Enum.PartType.Block, V3(2.6, 2.6, 0.9), a.Color, true)
		local beam = part(Enum.PartType.Cylinder, V3(70, 1.6, 1.6), a.Color, true)
		beam.Transparency = 0.75
		a.Name, b.Name, beam.Name = "FallingStar", "FallingStar", "Beam"
		stars[i] = { a = a, b = b, beam = beam, at = W.star(seed, i), t = EventConfig.starAt(i) }
		for _, p in { a, b, beam } do
			p.CFrame = CF(0, -500, 0)
		end
	end
	return function(_)
		local t = workspace:GetServerTimeNow() - start
		local r = root()
		for i, s in stars do
			local age = t - s.t
			if s.got or age < -2 then
				continue
			end
			local fall = math.clamp(-age / 2, 0, 1)
			local p = s.at + V3(fall * 60, fall * 150 + math.sin(t * 3 + i) * 0.4, fall * 30)
			s.a.CFrame = CF(p) * CFrame.Angles(0, t * 2 + i, 0)
			s.b.CFrame = s.a.CFrame * CFrame.Angles(0, 0, math.pi / 4)
			s.beam.CFrame = if fall == 0 then CF(s.at + V3(0, 34, 0)) * CFrame.Angles(0, 0, math.pi / 2) else CF(0, -500, 0)
			if fall == 0 and r and not s.asking and (r.Position - V3(0, foot(r) - 3, 0) - s.at).Magnitude < 10 then
				s.asking = true
				task.spawn(function()
					local ok, res = State.ask("Star", i)
					if ok then
						s.got = true
						Audio.play("orb", 1.3 + i % 5 * 0.1)
						E.gain(res)
						for _, q in { s.a, s.b, s.beam } do
							q.CFrame = CF(0, -500, 0)
						end
					else
						task.wait(0.6)
						s.asking = false
					end
				end)
			end
		end
	end
end

local function parade()
	local start = box:GetAttribute("Start")
	local list = {}
	for i = 1, EventConfig.WALKERS do
		local id, skin, who = string.match(box:GetAttribute("W" .. i) or "", "^(%w+)|(%w*)|(.*)$")
		if id and CreatureConfig[id] then
			local s = if MutationConfig.isSkin(skin) then skin else nil
			local rig = Rig.new(id, folder, 1.9, MutationConfig.paint(s))
			local anchor = part(Enum.PartType.Block, V3(5, 1, 5), Ui.WHITE)
			anchor.Transparency = 1
			local sign = Ui.make("BillboardGui", { Name = "Walker", Adornee = anchor, Size = UDim2.fromOffset(260, 50), StudsOffsetWorldSpace = V3(0, rig.height + 2, 0), MaxDistance = 160, LightInfluence = 0, Parent = folder })
			Ui.text({ Text = MutationConfig.title(CreatureConfig[id].Name, s), FontFace = Ui.HEAD, TextSize = 22, TextColor3 = CreatureConfig.COLOR[CreatureConfig[id].Rarity], TextXAlignment = MID, Size = UDim2.new(1, 0, 0, 26), Parent = sign })
			Ui.text({ Text = if who ~= "" then who .. "'s star" else "Famous guest", TextSize = 16, TextXAlignment = MID, Position = at(0, 25), Size = UDim2.new(1, 0, 0, 20), Parent = sign, outline = true })
			local c = CreatureConfig.COLOR[CreatureConfig[id].Rarity]
			emitter(anchor, ColorSequence.new(c, Ui.WHITE), { Rate = 10, Speed = NumberRange.new(2, 5), Size = NumberSequence.new(0.9, 0), Lifetime = NumberRange.new(0.8, 1.6), SpreadAngle = Vector2.new(60, 60) })
			table.insert(list, { rig = rig, anchor = anchor, k = i })
		end
	end
	return function(dt: number)
		local t = workspace:GetServerTimeNow() - start
		local parts, cfs = {}, {}
		for _, q in list do
			local cf, hop = W.parade(q.k, t)
			table.insert(parts, q.anchor)
			table.insert(cfs, cf)
			for i, c in q.rig:pose(cf, t + q.k, dt, hop) do
				table.insert(parts, q.rig.parts[i])
				table.insert(cfs, c)
			end
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- fireworks over the laboratory
local function festival()
	local guns = {}
	for i = 1, 5 do
		local p = part(Enum.PartType.Block, Vector3.one, Ui.WHITE)
		p.Transparency = 1
		local c = ({ Ui.PINK, Ui.YELLOW, Ui.BLUE, Ui.GREEN, Ui.ORANGE })[i]
		guns[i] = { p = p, e = emitter(p, ColorSequence.new(Ui.WHITE, c), { Speed = NumberRange.new(26, 40), Size = NumberSequence.new(3.4, 0), Lifetime = NumberRange.new(1, 2), Drag = 1.6, Acceleration = V3(0, -9, 0), SpreadAngle = Vector2.new(180, 180) }), due = i * 0.5 }
	end
	return function(dt: number)
		for i, g in guns do
			g.due -= dt
			if g.due <= 0 then
				g.due = 1.6 + math.random() * 2
				g.p.CFrame = W.LAB * CF((i - 3) * 26 + math.random(-8, 8), 58 + math.random(0, 26), -10)
				g.e:Emit(70)
			end
		end
	end
end

local MAKE = { Giant = giant, Rainbow = rainbow, Parade = parade, Festival = festival }
local function change()
	local e = EventConfig.now()
	if folder then
		folder:Destroy()
		folder = nil
	end
	thing = nil
	bar.Visible, bonk.Visible = false, false
	if not e then
		return
	end
	folder = Instance.new("Folder")
	folder.Name = "EventShow"
	folder.Parent = workspace
	thing = { id = e.Id, step = if MAKE[e.Id] then MAKE[e.Id]() else nil }
	Audio.fanfare(6)
	E.note(e.Name .. "!  " .. e.Text, e.Color)
end

function E.start()
	box:GetAttributeChangedSignal("Id"):Connect(change)
	if EventConfig.now() then
		change()
	end
	ReplicatedStorage.Remotes.Notify.OnClientEvent:Connect(function(kind: string, res)
		if kind == "Giant" then
			Audio.fanfare(if res.won then 10 else 3)
			E.note(if res.won then "THE GIANT IS BEATEN! You bonked it " .. res.hits .. " times." else "The giant went home. Try again next time!", if res.won then Ui.GREEN else Ui.ORANGE)
			E.gain(res)
		end
	end)
	RunService.Heartbeat:Connect(function(dt)
		if not thing then
			return
		end
		local eye = workspace.CurrentCamera.CFrame.Position
		local near = eye.Magnitude < 700
		if thing.step and near then
			thing.step(dt)
		end
		if thing.id == "Giant" then
			local r = root()
			local d = if r then (r.Position - W.ARENA).Magnitude else 1e9
			local hp, max = box:GetAttribute("Hp") or 0, math.max(1, box:GetAttribute("HpMax") or 1)
			bar.Visible, bonk.Visible = d < 260, d < EventConfig.BONK_REACH
			fill.Size = UDim2.fromScale(math.clamp(hp / max, 0, 1), 1)
			barText.Text = "GIANT " .. string.upper(CreatureConfig[box:GetAttribute("Giant")].Name) .. "   " .. math.ceil(hp) .. " / " .. max
			bonk.Face.Text = if os.clock() < dizzy then "DIZZY..." else "BONK!"
		end
	end)
end
E.bar, E.button = bar, bonk

return E
