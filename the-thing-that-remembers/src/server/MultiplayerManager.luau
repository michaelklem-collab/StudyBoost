--!nonstrict
-- One to four players: menu, joining, bodies, hiding, running, light, and being taken.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Cuts = require(Shared.Story.Cuts)
local Rules = require(Shared.Rules)
local ShopData = require(Shared.ShopData)
local G = require(script.Parent.Game)
local Chapters = require(script.Parent.ChapterManager)
local Save = require(script.Parent.SaveManager)
local M = {}

local function human(p)
	return p.Character and p.Character:FindFirstChildOfClass("Humanoid")
end
local function anchor(p, on)
	local r = G.root(p)
	if r then
		r.Anchored = on
	end
end
function G.place(p, cf)
	local c = p.Character
	if c and c.PrimaryPart then
		c:PivotTo(cf)
		local s = G.who[p]
		s.last, s.lastFar, s.still = cf.Position, cf.Position, 0
		s.grace = os.clock() + 1.5
		G.tell(p, "turn", cf.LookVector)
	end
end
local function dress(p)
	local c, d = p.Character, Save.data(p)
	if not c or not d then
		return
	end
	for _, q in c:GetChildren() do
		if q.Name == "SiteJacket" then
			q:Destroy()
		end
	end
	local i = ShopData.ITEM[d.wear.jacket]
	if i and i.color then
		for _, name in { "UpperTorso", "LowerTorso", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm" } do
			local b = c:FindFirstChild(name)
			if b then
				local q = Instance.new("Part")
				q.Name, q.Size, q.CFrame = "SiteJacket", b.Size * Vector3.new(1.12, if name == "LowerTorso" then 1.3 else 1.02, 1.16), b.CFrame
				q.Color, q.Material = Color3.fromHex(string.format("%06x", if name == "LowerTorso" then i.trim else i.color)), Enum.Material.Fabric
				q.CanCollide, q.CanQuery, q.CanTouch, q.Massless = false, false, false, true
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1, w.Parent = b, q, q
				q.Parent = c
			end
		end
	end
end
M.dress = dress
function M.body(p) -- a fresh character, standing at the checkpoint
	local s = G.who[p]
	s.loading = (s.loading or 0) + 1
	local n = s.loading
	pcall(p.LoadCharacterAsync, p)
	local c = p.Character
	local t0 = os.clock()
	while (not c or not c:FindFirstChild("HumanoidRootPart")) and os.clock() - t0 < 10 do
		task.wait(0.1)
		c = p.Character
	end
	if G.who[p] ~= s or s.loading ~= n or not c then
		return
	end
	local h = human(p)
	if h then
		h.WalkSpeed, h.DisplayDistanceType, h.HealthDisplayType = Rules.WALK, Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
		h.Died:Connect(function() -- should not happen; nobody stays dead here
			task.wait(2)
			if G.who[p] == s and s.phase == "play" then
				M.body(p)
			end
		end)
	end
	dress(p)
	s.hidden, s.taken = nil, false
	p:SetAttribute("Hidden", nil)
	if G.spawn then
		G.place(p, G.spawn * CFrame.new((table.find(G.players(), p) or 1) * 1.2 - 1.2, 0, 0))
	end
	anchor(p, G.held == true)
end
function G.enter(p) -- into the chapter that has just been built
	local s = G.who[p]
	s.seen, s.hidden, s.taken, s.panel = {}, nil, false, nil
	p:SetAttribute("Hidden", nil)
	if p.Character and human(p) and human(p).Health > 0 then
		G.place(p, G.spawn * CFrame.new((table.find(G.players(), p) or 1) * 1.2 - 1.2, 0, 0))
		anchor(p, false)
	else
		task.spawn(M.body, p)
	end
end
function G.hold(on) -- everybody stands still while a scene runs
	G.held = on
	for _, p in G.players() do
		if not G.who[p].hidden then
			anchor(p, on)
		end
	end
end
function G.hide(p, id)
	local s = G.who[p]
	if s.hidden == id then
		return
	end
	local old = s.hidden and G.W and G.W.things[s.hidden]
	if s.hidden then
		G.taken_[s.hidden] = nil
	end
	s.hidden = nil
	if old then -- step out in front of it
		local cf = old.prop.cf
		local side = old.prop.name ~= "locker" and old.prop.name ~= "bed"
		local out = cf * CFrame.new(0, 0, -(old.prop.prop.d * 2 + 1.8))
		_ = side
		local Nav, Layout = require(Shared.World.Nav), require(Shared.World.Layout)
		local x, z = Nav.free(G.W.plan, out.Position)
		anchor(p, false)
		if x then
			G.place(p, CFrame.new(Layout.center(x, z) + Vector3.new(0, 3.2, 0)) * cf.Rotation)
		end
	end
	if id then
		if G.taken_[id] then
			G.tell(p, "toast", "Somebody is already in there.")
			return
		end
		local t = G.W.things[id]
		G.taken_[id] = p
		s.hidden, s.hides, s.hidAt = id, (s.hides or 0) + 1, os.clock()
		s.sneaked = not G.watched(p) -- did it see where the player went?
		local cf = t.prop.cf
		G.place(p, if t.prop.name == "locker" then cf * CFrame.new(0, 3.1, 0.6) else cf * CFrame.new(0, 1.2, 0))
		anchor(p, true)
	end
	p:SetAttribute("Hidden", id and G.W.things[id].prop.name or nil)
end
G.taken_ = {}

-- caught: no loss, only a scene and a way back
function G.take(p)
	local s = G.who[p]
	if s.taken or s.phase ~= "play" or G.phase ~= "play" then
		return
	end
	s.taken = true
	local run = G.run
	if s.hidden then
		G.taken_[s.hidden] = nil
		s.hidden = nil
		p:SetAttribute("Hidden", nil)
	end
	anchor(p, true)
	Save.change(p, function(d)
		d.stats.taken += 1
	end)
	G.tell(p, "taken")
	task.delay(Cuts.length("taken") + 0.3, function()
		if G.who[p] ~= s then
			return
		end
		s.taken = false
		s.stamina, s.grace = 1, os.clock() + 3
		s.safe = os.clock() + 8
		if G.run == run and s.phase == "play" then
			anchor(p, G.held == true)
			G.place(p, G.spawn)
		end
	end)
end

-- the menu ------------------------------------------------------------------------------------------
local function state()
	local names = {}
	for _, p in G.players() do
		table.insert(names, p.DisplayName)
	end
	G.session:SetAttribute("Playing", table.concat(names, ", "))
	G.session:SetAttribute("Host", G.host and G.host.DisplayName or nil)
	G.show()
end
local function enter(p)
	local s = G.who[p]
	s.phase = "play"
	s.battery, s.spares, s.stamina = 1, math.max(s.spares or 0, 1), 1
	p:SetAttribute("Playing", true)
	p:SetAttribute("Battery", 1)
	p:SetAttribute("Spares", s.spares)
end
function M.play(p, chapter, continue): (boolean, string?)
	local s, d = G.who[p], Save.data(p)
	if not s or not d or s.phase == "play" then
		return false, "One moment."
	end
	if G.phase ~= "menu" then
		return false, "A story is already running here. Join it."
	end
	local step, seed = 1, nil
	if continue then
		if d.chapter < 1 then
			return false, "There is nothing to continue."
		end
		chapter, step, seed = d.chapter, d.step, d.seed
	else
		chapter = if type(chapter) == "number" and chapter == chapter then math.floor(chapter) else 1
		if chapter < 1 or chapter > 12 or chapter > math.max(d.best, 1) then
			return false, "You have not been there yet."
		end
	end
	G.host = p
	G.seed = nil
	Save.change(p, function(q)
		q.stats.runs += 1
	end)
	enter(p)
	G.phase = "play"
	state()
	Chapters.start(chapter, step, seed)
	return true
end
function M.join(p): (boolean, string?)
	local s = G.who[p]
	if not s or not Save.data(p) or s.phase == "play" then
		return false, "One moment."
	end
	if G.phase == "menu" or not G.W then
		return false, "Nobody is playing yet."
	end
	enter(p)
	G.enter(p)
	state()
	G.tell(p, "title", G.chapter, G.W.def.title, G.W.def.place, true)
	Chapters.remember()
	for _, q in G.players() do
		if q ~= p then
			G.tell(q, "toast", p.DisplayName .. " remembers the way here.")
		end
	end
	return true
end
function M.leave(p) -- to the menu
	local s = G.who[p]
	if not s or s.phase ~= "play" then
		return
	end
	if s.hidden then
		G.taken_[s.hidden] = nil
	end
	s.phase, s.hidden, s.taken = "menu", nil, false
	p:SetAttribute("Playing", nil)
	p:SetAttribute("Hidden", nil)
	if p.Character then
		p.Character:Destroy()
		p.Character = nil
	end
	G.tell(p, "menu")
	local left = G.players()
	if #left == 0 then
		if G.phase ~= "menu" then
			G.phase = "menu"
			Chapters.clear()
			G.fresh()
		end
		G.host = nil
	elseif G.host == p then
		G.host = left[1]
	end
	state()
end
function G.toMenu()
	for _, p in G.players() do
		M.leave(p)
	end
end

function M.look(p, dir, torch, run, crouch) -- ten times a second from every client
	local s = G.who[p]
	if not s or s.phase ~= "play" or typeof(dir) ~= "Vector3" or dir ~= dir or dir.Magnitude < 0.5 or dir.Magnitude > 2 then
		return
	end
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude > 0.05 then
		s.look = flat.Unit
	end
	s.up = dir.Unit.Y
	s.torch, s.wantRun, s.crouch = torch == true and (G.items.torch or 0) > 0, run == true, crouch == true
end
function M.tick(dt)
	for p, s in G.who do
		if s.phase == "play" and p.Character and not s.taken then
			local h, at = human(p), G.at(p)
			local moving = false
			if at and G.phase == "play" then
				local d = if s.lastTick then ((at - s.lastTick) * Vector3.new(1, 0, 1)).Magnitude else 0
				moving = d > dt * 2
				s.moving = moving
				s.lastTick = at
			end
			-- breath
			s.stamina = s.stamina or 1
			if s.winded and s.stamina > 0.35 then
				s.winded = false
			end
			s.run = s.wantRun == true and moving and not s.crouch and not s.winded and not s.hidden
			s.stamina = math.clamp(s.stamina + (if s.run then -dt / Rules.STAMINA else dt * Rules.REST / Rules.STAMINA), 0, 1)
			if s.stamina <= 0 then
				s.winded, s.run = true, false
			end
			if h then
				local v = if s.crouch then Rules.CROUCH elseif s.wantRun and not s.winded then Rules.RUN else Rules.WALK
				if h.WalkSpeed ~= v then
					h.WalkSpeed = v
				end
			end
			-- light
			if s.torch and G.phase == "play" then
				s.battery = math.max(0, s.battery - dt / Rules.BATTERY)
			end
			local b, st = math.floor(s.battery * 50 + 0.5) / 50, math.floor(s.stamina * 25 + 0.5) / 25
			p:SetAttribute("Battery", b)
			p:SetAttribute("Breath", st)
			p:SetAttribute("Light", s.torch)
			p:SetAttribute("Crouch", s.crouch)
			-- somebody much faster than legs allow, or outside of the building, is put back
			if at and G.W and not s.hidden and G.phase == "play" and os.clock() > (s.grace or 0) then
				local from = s.lastFar or at
				local limit = Rules.RUN * 1.5 * dt + 3
				local go = ((at - from) * Vector3.new(1, 0, 1)).Magnitude
				s.excess = math.max(0, (s.excess or 0) + go - limit)
				if s.excess > 14 or at.Y < -12 or at.Y > 40 then
					s.excess = 0
					G.place(p, if s.last then CFrame.new(s.last + Vector3.new(0, 1, 0)) else G.spawn)
				else
					s.lastFar = at
				end
			else
				s.lastFar = at
			end
			local d = Save.data(p)
			if d and G.phase == "play" then
				d.stats.secs += dt
			end
		end
	end
end
function M.add(p)
	G.who[p] = { phase = "menu", look = Vector3.new(0, 0, -1), up = 0, spares = 0, battery = 1, stamina = 1 }
	state()
	Save.add(p)
end
function M.remove(p)
	if G.who[p] and G.who[p].phase == "play" then
		M.leave(p)
	end
	G.who[p] = nil
	Save.remove(p)
	state()
end
function M.start()
	Players.CharacterAutoLoads = false
	Players.PlayerAdded:Connect(M.add)
	Players.PlayerRemoving:Connect(M.remove)
	for _, p in Players:GetPlayers() do
		task.spawn(M.add, p)
	end
end
return M
