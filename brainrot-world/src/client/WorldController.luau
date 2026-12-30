--!nonstrict
-- The living parts of the world on this screen: orbs to pick up, bouncy mushrooms, the portal,
-- the spinning reactor, the piggy banks and the prompts.
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local W = require(ReplicatedStorage.Config.WorldConfig)
local EconomyConfig = require(ReplicatedStorage.Config.EconomyConfig)
local CreatureConfig = require(ReplicatedStorage.Config.CreatureConfig)
local Audio = require(script.Parent.Audio)
local CreatureView = require(script.Parent.CreatureView)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local RaceView = require(script.Parent.RaceView)
local FindView = require(script.Parent.FindView)
local player = Players.LocalPlayer
local M: any = { note = nil, reveal = nil, openFusion = nil, fade = nil }
local V3, CF = Vector3.new, CFrame.new

local function root()
	local c = player.Character
	return c and c.PrimaryPart
end

-- travelling -------------------------------------------------------------------------------------
local going = false
function M.travel(where: string): boolean
	if going then
		return false
	end
	going = true
	Audio.play("travel")
	M.fade(true)
	task.wait(0.25)
	local ok, why = State.ask("Travel", where)
	if not ok then
		M.note(why, Ui.RED)
	end
	task.wait(0.35)
	M.fade(false)
	going = false
	return ok
end

-- orbs -------------------------------------------------------------------------------------------
local orbs = {} -- [index] = {part, back}
local function buildOrbs()
	local f = Instance.new("Folder")
	f.Name = "Orbs"
	f.Parent = workspace
	for i, o in W.ORBS do
		local p = Instance.new("Part")
		local kind = EconomyConfig.MATERIAL[o.kind]
		p.Shape = if o.kind == "Goo" then Enum.PartType.Ball else Enum.PartType.Block
		p.Size = Vector3.one * (if o.kind == "Stardust" then 2.4 else 1.9)
		p.Color, p.Material = kind.Color, Enum.Material.Neon
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.CFrame = CF(o.at)
		p.Parent = f
		orbs[i] = { part = p, at = o.at, back = 0, kind = o.kind, world = W.worldAt(o.at).Id }
	end
end
local function pickUp(i: number, o)
	o.back = math.huge
	o.part.Transparency = 1
	local ok, res = State.ask("Orb", i)
	if ok then
		o.back = os.clock() + res.back
		Audio.play("orb", if o.kind == "Stardust" then 1.4 elseif o.kind == "Spark" then 1.2 else 1)
		M.note("+1 " .. EconomyConfig.MATERIAL[o.kind].Name, EconomyConfig.MATERIAL[o.kind].Color)
	else
		o.back = os.clock() + 3
	end
end

-- bouncing ---------------------------------------------------------------------------------------
-- first straight up beside the island, then over its edge and down onto it
function M.foot(r): number -- how high the middle of the body is over the ground; more on a creature
	local h = r.Parent and r.Parent:FindFirstChildOfClass("Humanoid")
	return (if h then h.HipHeight else 2) + r.Size.Y / 2
end
local flight -- {from = {x, z}, to = {x, y, z}?, left}
local function bounce(i: number)
	local r = root()
	if not r or flight then
		return
	end
	local q = W.PADS[i]
	local to = q.to
	local rise = if to then to.Y + 24 - r.Position.Y else 46
	local up = math.sqrt(2 * workspace.Gravity * rise)
	flight = { x = q.x, z = q.z, to = to, foot = M.foot(r), left = if to then up / workspace.Gravity + 0.8 else 0.3 }
	r.AssemblyLinearVelocity = V3(0, up, 0)
	Audio.play("bounce")
end
local function fly(r, dt: number)
	local f = flight
	f.left -= dt
	local v, p, to = r.AssemblyLinearVelocity, r.Position, f.to
	if f.left <= 0 or (to and v.Y < 0 and p.Y < to.Y + f.foot + 1) then
		flight = nil
		if to then
			for k, q in M.islands do
				if (q - to).Magnitude < 1 then
					task.delay(0.4, State.ask, "Landed", k)
				end
			end
		end
	elseif to and p.Y > to.Y + 5 then -- the time that is left until the feet touch the ground
		local g = workspace.Gravity
		local time_ = (v.Y + math.sqrt(math.max(1, v.Y * v.Y + 2 * g * (p.Y - to.Y - f.foot)))) / g
		r.AssemblyLinearVelocity = V3((to.X - p.X) / math.max(time_, 0.1), v.Y, (to.Z - p.Z) / math.max(time_, 0.1))
	elseif to then
		r.AssemblyLinearVelocity = V3((f.x - p.X) * 6, v.Y, (f.z - p.Z) * 6)
	end
end

-- a pointer to the next thing worth doing
local arrow = Ui.make("BillboardGui", { Name = "Arrow", AlwaysOnTop = true, Size = UDim2.fromOffset(130, 74), Enabled = false, ResetOnSpawn = false, LightInfluence = 0, Parent = player:WaitForChild("PlayerGui") })
local arrowPart = Instance.new("Part")
arrowPart.Anchored, arrowPart.CanCollide, arrowPart.CanQuery, arrowPart.CanTouch, arrowPart.Transparency = true, false, false, false, 1
arrowPart.Size = Vector3.one
arrowPart.Name = "ArrowPoint"
arrowPart.Parent = workspace
arrow.Adornee = arrowPart
local arrowText = Ui.text({ Name = "Far", Text = "", TextSize = 18, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 22), Parent = arrow, outline = true })
Ui.text({ Text = "▼", TextSize = 44, TextColor3 = Ui.YELLOW, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 46), Parent = arrow, outline = true })
local target: Vector3? = nil
function M.point(at: Vector3?)
	target = at
end
function M.world() -- the dimension we are in, or nil
	local r = root()
	return r and W.worldAt(r.Position)
end
M.islands = {}
for _, id in W.WORLD_ORDER do
	for _, q in W.WORLDS[id].ISLANDS do
		table.insert(M.islands, W.WORLDS[id].O + V3(q[1], q[2], q[3]))
	end
end

function M.start()
	buildOrbs()
	-- buttons on things can be reached from the back of a creature too
	local function reach(q)
		if q:IsA("ProximityPrompt") then
			local base = q:GetAttribute("Reach") or q.MaxActivationDistance
			q:SetAttribute("Reach", base)
			q.MaxActivationDistance = base + (if player:GetAttribute("Riding") then 9 else 0)
		end
	end
	local function all()
		for _, q in workspace:GetDescendants() do
			reach(q)
		end
	end
	workspace.DescendantAdded:Connect(reach)
	player:GetAttributeChangedSignal("Riding"):Connect(all)
	all()
	CreatureView.onPrompt = function(u)
		if u.asking then
			return
		end
		u.asking = true
		local ok, res = State.ask("Catch", u.uid)
		u.asking = false
		if ok then
			CreatureView.leave(u)
			M.reveal(res)
		else
			Audio.play("no")
			M.note(res, Ui.RED)
		end
	end
	CreatureView.onBuy = function(u)
		if u.asking then
			return
		end
		u.asking = true
		local ok, res = State.ask("Buy", u.uid)
		u.asking = false
		if ok then
			Audio.play("coin")
			CreatureView.leave(u)
			M.reveal(res)
		else
			Audio.play("no")
			M.note(res, Ui.RED)
		end
	end
	ProximityPromptService.PromptTriggered:Connect(function(q)
		if q.Name == "Fuse" then
			M.openFusion()
		elseif q.Name == "Race" then
			RaceView.begin(q.Parent:GetAttribute("World"))
		elseif q.Name == "Nest" then
			FindView.take(q.Parent:GetAttribute("Nest"))
		elseif q.Name == "Fish" then
			FindView.cast(q.Parent:GetAttribute("World"))
		elseif q.Name == "Collect" then
			if q.Parent:GetAttribute("Plot") ~= player:GetAttribute("Plot") then
				M.note("That is somebody else's piggy bank!", Ui.RED)
				return
			end
			local ok, res = State.ask("Collect")
			if ok then
				Audio.play("coin")
				Audio.fanfare(4)
				M.note("+" .. State.short(res) .. " Meme Coins", Ui.YELLOW)
			else
				M.note(res, Ui.RED)
			end
		end
	end)

	local spin = 0
	local ring, energy, base, disc
	local t, slow = 0, 0
	local stay = 0
	RunService.Heartbeat:Connect(function(dt)
		t += dt
		slow += dt
		local r = root()
		local eye = workspace.CurrentCamera.CFrame.Position
		-- the reactor
		if not (ring and energy) then
			local lab = workspace:FindFirstChild("FusionLaboratory")
			ring = lab and lab:FindFirstChild("Ring")
			energy = lab and lab:FindFirstChild("Energy")
			base = W.LAB * CF(0, 18, -8)
		elseif energy and (eye - base.Position).Magnitude < 420 then
			spin += dt * (M.reactor or 0.5)
			ring:PivotTo(base * CFrame.Angles(0, 0, spin))
			energy.Size = Vector3.one * (11 + math.sin(t * 4 * (M.reactor or 0.5) * 2) * 1.1)
		end
		-- thrown by a mushroom: keep the course until we are over the island
		if flight and r then
			fly(r, dt)
		end
		if not r then
			return
		end
		local at = r.Position
		local here = W.worldAt(at)
		if here then
			local feet = at.Y - M.foot(r)
			for i, q in W.PADS do
				local far = math.sqrt((at.X - q.x) ^ 2 + (at.Z - q.z) ^ 2)
				if far > q.size then
					continue
				end
				local top = W.height(q.x, q.z) + q.size * 0.8
				if far < q.size * 0.42 and feet > top - 4 and feet < top + 2 and r.AssemblyLinearVelocity.Y < 5 then
					bounce(i)
				end
			end
			for i, o in orbs do
				local d = (o.at - V3(at.X, feet + 3, at.Z)).Magnitude
				if o.back > os.clock() or o.world ~= here.Id then
					continue
				end
				if o.part.Transparency == 1 then
					o.part.Transparency = 0
				end
				if d < 6 + M.foot(r) / 3 then
					task.spawn(pickUp, i, o)
				elseif (o.at - eye).Magnitude < 160 then
					o.part.CFrame = CF(o.at + V3(0, math.sin(t * 2.4 + i) * 0.5, 0)) * CFrame.Angles(t * 1.3 + i, t * 1.7, 0)
				end
			end
		end
		-- portals: stand in the light for a moment
		disc = nil
		for _, d in CollectionService:GetTagged("Portal") do
			if (d.Position - V3(at.X, d.Position.Y, at.Z)).Magnitude < 6 and math.abs(d.Position.Y - at.Y) < 14 then
				disc = d
			end
		end
		stay = if disc then stay + dt else 0
		if disc and stay > 0.15 and not going then
			stay = -2
			task.spawn(M.travel, disc:GetAttribute("To"))
		end
		if slow > 0.2 then
			slow = 0
			local to = RaceView.target or target
			arrow.Enabled = to ~= nil and (to - at).Magnitude > 16 and (to - at).Magnitude < 900
			if to then
				arrowPart.CFrame = CF(to)
				arrowText.Text = math.floor((to - at).Magnitude / 3) .. " m"
			end
		end
		if RaceView.target or target then
			arrow.StudsOffsetWorldSpace = V3(0, 3 + math.abs(math.sin(t * 4)) * 1.6, 0)
		end
	end)

	-- the amount above the own piggy bank
	local bill
	State.watch({ "Bank", "BankMax", "Plot" }, function()
		local i = player:GetAttribute("Plot")
		if not i then
			return
		end
		if not bill then
			local hold = Instance.new("Part")
			hold.Name, hold.Anchored, hold.CanCollide, hold.CanQuery, hold.CanTouch, hold.Transparency = "BankPoint", true, false, false, false, 1
			hold.Size, hold.CFrame = Vector3.one, CF((W.PLOTS[i] * W.BANK).Position + V3(0, 10.5, 0))
			hold.Parent = workspace
			bill = Ui.make("BillboardGui", { Name = "BankSign", ResetOnSpawn = false, Adornee = hold, Size = UDim2.fromOffset(170, 50), MaxDistance = 130, LightInfluence = 0, Parent = player.PlayerGui })
			Ui.text({ Name = "N", Text = "", FontFace = Ui.HEAD, TextSize = 30, TextColor3 = Ui.YELLOW, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 32), Parent = bill })
			Ui.text({ Name = "S", Text = "", TextSize = 14, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 31), Size = UDim2.new(1, 0, 0, 18), Parent = bill, outline = true })
		end
		local b, m = State.get("Bank"), State.get("BankMax")
		bill.N.Text = State.short(b)
		bill.S.Text = if b >= m and m > 0 then "FULL - collect me!" else "Meme Coins to collect"
	end)
	_ = CreatureConfig
end

return M
