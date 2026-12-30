--!nonstrict
-- Draws every creature in the world: wild ones, the ones in the parks and the statues. Only the
-- nearest are built, one a frame at most, and far ones are animated less often.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local W = require(ReplicatedStorage.Config.WorldConfig)
local CreatureConfig = require(ReplicatedStorage.Config.CreatureConfig)
local EconomyConfig = require(ReplicatedStorage.Config.EconomyConfig)
local FindConfig = require(ReplicatedStorage.Config.FindConfig)
local MutationConfig = require(ReplicatedStorage.Config.MutationConfig)
local Rig = require(ReplicatedStorage.Shared.Rig)
local Creatures = require(ReplicatedStorage.Shared.Creatures)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local V: any = {}
local function most(): number
	local fast = State.data and State.data.prefs.nice == false
	return if State.touch then (if fast then 9 else 14) else (if fast then 14 else 28)
end
local NEAR, FAR = if State.touch then 170 else 240, 1.15
local CLOSE = 85
local units = {} -- [part] = unit
V.units = units
V.onPrompt = nil -- function(unit) when somebody made friends with a wild one
V.onBuy = nil -- function(unit) when somebody wants the one on the catwalk

-- one model for all of them, so that a single highlight can draw the dark line round everybody
local folder = Instance.new("Model")
folder.Name = "Creatures"
folder.Parent = workspace
if not State.touch then
	local line = Instance.new("Highlight")
	line.FillTransparency, line.OutlineColor, line.OutlineTransparency = 1, Color3.fromRGB(38, 26, 70), 0.25
	line.DepthMode = Enum.HighlightDepthMode.Occluded
	line.Parent = folder
	State.onChange(function(d)
		line.Enabled = d.prefs.nice ~= false
	end)
end

-- sparkles for the rare and the shiny
local function aura(u, info)
	local skin = u.skin and MutationConfig[u.skin]
	local rank = CreatureConfig.RANK[info.Rarity]
	if not skin and rank < 3 then
		return
	end
	local color = if skin then skin.Color else CreatureConfig.COLOR[info.Rarity]
	local e = Instance.new("ParticleEmitter")
	e.Name, e.Texture, e.LightEmission = "Aura", "rbxasset://textures/particles/sparkles_main.dds", 0.8
	e.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.35), color)
	e.Size, e.Lifetime, e.Speed = NumberSequence.new(if skin then 1.1 else 0.7, 0), NumberRange.new(0.9, 1.7), NumberRange.new(2.5, 5)
	e.SpreadAngle, e.Rate = Vector2.new(25, 25), (if skin then 12 else 0) + math.max(0, rank - 2) * 4
	e.Parent = u.anchor
	u.anchor.Size = Vector3.new(5, 1, 5) * u.scale
end

local function tag(u, height: number, title: string, sub: string, color: Color3)
	local g = Instance.new("BillboardGui")
	g.Name = "Name_"
	g.Size, g.StudsOffsetWorldSpace, g.MaxDistance, g.LightInfluence = UDim2.fromOffset(190, 46), Vector3.new(0, height + 1.8, 0), 75, 0
	g.Adornee = u.anchor
	Ui.text({ Text = title, FontFace = Ui.HEAD, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 26), Parent = g })
	Ui.text({ Text = sub, TextSize = 15, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(0, 25), Size = UDim2.new(1, 0, 0, 20), Parent = g, outline = true })
	g.Parent = u.model
end
local function drop(u)
	if u.model then
		u.model:Destroy()
		u.model, u.rig, u.anchor = nil, nil, nil
	end
end
local function build(u)
	local info = CreatureConfig[u.id]
	u.model = Instance.new("Model")
	u.model.Name = u.id
	-- the small things on them only from close by, and never on phones
	u.lite = State.touch or (u.far or 0) > CLOSE
	u.rig = Rig.new(u.id, u.model, u.scale, MutationConfig.paint(u.skin), u.lite)
	u.rig.phase = u.phase
	u.anchor = Instance.new("Part")
	u.anchor.Name, u.anchor.Size, u.anchor.Transparency = "Anchor", Vector3.one, 1
	u.anchor.Anchored, u.anchor.CanCollide, u.anchor.CanQuery, u.anchor.CanTouch, u.anchor.CastShadow = true, false, false, false, false
	u.anchor.CFrame = u.at(0)
	u.anchor.Parent = u.model
	aura(u, info)
	if u.kind == "Buddy" then
		if not u.riding then
			tag(u, u.rig.height, MutationConfig.title(info.Name, u.skin), u.owner.DisplayName .. "'s buddy", CreatureConfig.COLOR[info.Rarity])
		end
	else
		tag(u, u.rig.height, MutationConfig.title(info.Name, u.skin), if u.kind == "Wild" then (if u.skin then "SHINY " else "") .. string.upper(info.Rarity) else info.Rarity .. "  +" .. info.Coins .. "/s", if u.skin then MutationConfig[u.skin].Color else CreatureConfig.COLOR[info.Rarity])
	end
	if u.kind == "Walker" then -- the price tag
		local price = FindConfig.price(u.id)
		local g = u.model.Name_
		g.Size, g.StudsOffsetWorldSpace, g.MaxDistance = UDim2.fromOffset(200, 84), Vector3.new(0, u.rig.height + 2.6, 0), 130
		local f = Ui.frame({ Name = "Price", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 48), Size = UDim2.fromOffset(136, 32), BackgroundColor3 = Ui.INK, Parent = g }, 12, 3)
		u.price = Ui.text({ Name = "N", Text = State.short(price) .. " COINS", FontFace = Ui.HEAD, TextSize = 20, TextColor3 = if State.get("Coins") >= price then Ui.GREEN else Ui.RED, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), Parent = f })
	end
	if u.kind == "Wild" or u.kind == "Walker" then
		local wild = u.kind == "Wild"
		local q = Instance.new("ProximityPrompt")
		q.Name, q.ObjectText, q.ActionText = if wild then "Friend" else "Buy", info.Name, if wild then "Make friends" else "Buy for " .. State.short(FindConfig.price(u.id)) .. " coins"
		q.HoldDuration, q.MaxActivationDistance, q.RequiresLineOfSight = if wild then EconomyConfig.HOLD[info.Rarity] else 0.5, 15, false
		q.Triggered:Connect(function()
			local f = if wild then V.onPrompt else V.onBuy
			if f then
				f(u)
			end
		end)
		q.Parent = u.anchor
		u.prompt = q
	end
	u.model.Parent = folder
end

local function track(kind: string, part)
	local u: any = { kind = kind, part = part, phase = math.random() * 10, scale = if kind == "Statue" then 1.7 else 1.15, due = 0, act = 3 + math.random() * 8 }
	units[part] = u
	local function read()
		local id = part:GetAttribute("Creature")
		drop(u)
		u.skin = part:GetAttribute("Skin")
		u.id, u.gone, u.seed, u.uid = id, false, part:GetAttribute("Seed") or 0, part:GetAttribute("Uid")
	end
	if kind == "Wild" then
		u.at = function()
			local cf, hop = W.wander(part.Position, u.seed, workspace:GetServerTimeNow())
			return cf, hop
		end
		part:GetAttributeChangedSignal("Uid"):Connect(read)
	elseif kind == "Walker" then
		u.scale = 1.25
		u.at = function()
			local t = workspace:GetServerTimeNow() - (part:GetAttribute("Born") or 0)
			if t > W.CATWALK_T then
				u.gone = true
				drop(u)
			end
			local cf, hop = W.catwalk(math.clamp(t, 0, W.CATWALK_T))
			if not hop and not u.posed and u.rig then -- in the middle: a pose for the audience
				u.posed = true
				u.rig:act()
			end
			return cf, hop
		end
		part:GetAttributeChangedSignal("Uid"):Connect(function()
			u.posed = false
			read()
		end)
	else
		-- statues look at the spawn, creatures in a park at its gate
		local cf = if kind == "Statue" then CFrame.lookAt(part.Position, Vector3.new(W.SPAWN.X, part.Position.Y, W.SPAWN.Z)) else part.CFrame
		u.at = function()
			return cf
		end
		part:GetAttributeChangedSignal("Creature"):Connect(read)
		part:GetAttributeChangedSignal("Skin"):Connect(read)
	end
	u.where = function()
		if kind == "Walker" then
			return W.catwalk(math.clamp(workspace:GetServerTimeNow() - (part:GetAttribute("Born") or 0), 0, W.CATWALK_T)).Position
		end
		return part.Position
	end
	read()
end

-- buddies: they walk behind their owner, or carry them ------------------------------------------------
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
local function buddy(player)
	local u: any = { kind = "Buddy", owner = player, phase = math.random() * 10, scale = 1, due = 0, act = 4, walk = 0 }
	units[player] = u
	local function root()
		local c = player.Character
		return c and c.PrimaryPart, c and c:FindFirstChildOfClass("Humanoid")
	end
	u.where = function()
		local r = root()
		return if r then r.Position else Vector3.new(0, -5000, 0)
	end
	u.at = function(dt: number)
		local r, h = root()
		if not r or not h then
			return CFrame.new(0, -500, 0)
		end
		local feet = r.Position.Y - h.HipHeight - r.Size.Y / 2
		local _, yaw = r.CFrame:ToOrientation()
		if u.riding then
			local v = r.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
			local ground = h.FloorMaterial ~= Enum.Material.Air
			if v.Magnitude > 2 and ground then
				u.walk += dt * v.Magnitude / 9
			end
			-- the owner sits on its back or its head, wherever there is room
			return CFrame.new(r.Position.X, feet, r.Position.Z) * CFrame.Angles(if ground then 0 else math.clamp(r.AssemblyLinearVelocity.Y / 160, -0.3, 0.3), yaw, 0) * CFrame.new(0, 0, -Creatures.seat(u.id).Z * u.scale), if v.Magnitude > 2 and ground then u.walk else nil
		end
		local goal = r.Position + CFrame.Angles(0, yaw, 0) * Vector3.new(4.5, 0, 6)
		local p = u.pos or goal
		local way = (goal - p) * Vector3.new(1, 0, 1)
		if way.Magnitude > 60 then
			p, way = goal, Vector3.zero
		end
		local speed = math.clamp(way.Magnitude * 3.2, 0, 60)
		local moving = way.Magnitude > 1.2
		if moving then
			p += way.Unit * math.min(way.Magnitude, speed * dt)
			u.walk += dt * math.max(speed, 9) / 9
			local want = math.atan2(-way.X, -way.Z)
			u.yaw = (u.yaw or want) + ((want - (u.yaw or want) + math.pi) % (2 * math.pi) - math.pi) * math.min(1, dt * 9)
		end
		-- its own feet on its own ground
		local skip = { folder }
		for _, q in Players:GetPlayers() do
			table.insert(skip, q.Character)
		end
		ray.FilterDescendantsInstances = skip
		local hit = workspace:Raycast(Vector3.new(p.X, feet + 9, p.Z), Vector3.new(0, -40, 0), ray)
		local y = if hit then hit.Position.Y else feet
		u.pos = Vector3.new(p.X, y, p.Z)
		u.y = (u.y or y) + (y - (u.y or y)) * math.min(1, dt * 14)
		return CFrame.new(p.X, u.y, p.Z) * CFrame.Angles(0, u.yaw or yaw, 0), if moving then u.walk else nil
	end
	local function read()
		drop(u)
		u.id, u.skin, u.riding = player:GetAttribute("Buddy"), player:GetAttribute("BuddySkin"), player:GetAttribute("Riding") == true
		u.scale = if u.riding then EconomyConfig.RIDE_SCALE else 1
	end
	for _, n in { "Buddy", "BuddySkin", "Riding" } do
		player:GetAttributeChangedSignal(n):Connect(read)
	end
	read()
end

function V.start()
	Players.PlayerAdded:Connect(buddy)
	Players.PlayerRemoving:Connect(function(p)
		if units[p] then
			drop(units[p])
			units[p] = nil
		end
	end)
	for _, p in Players:GetPlayers() do
		buddy(p)
	end
	for _, kind in { "Wild", "Spot", "Statue", "Walker" } do
		CollectionService:GetInstanceAddedSignal(kind):Connect(function(p)
			track(kind, p)
		end)
		CollectionService:GetInstanceRemovedSignal(kind):Connect(function(p)
			if units[p] then
				drop(units[p])
				units[p] = nil
			end
		end)
		for _, p in CollectionService:GetTagged(kind) do
			track(kind, p)
		end
	end
	State.watch({ "Coins" }, function()
		for _, u in units do
			if u.kind == "Walker" and u.rig and u.price then
				u.price.TextColor3 = if State.get("Coins") >= FindConfig.price(u.id) then Ui.GREEN else Ui.RED
			end
		end
	end)
	local order = {}
	local since = 1
	local frame = 0
	local parts, cfs = {}, {}
	RunService.Heartbeat:Connect(function(dt)
		frame += 1
		since += dt
		local eye = workspace.CurrentCamera.CFrame.Position
		if since > 0.3 then -- who is worth drawing
			since = 0
			table.clear(order)
			for _, u in units do
				if u.id and not u.gone then
					u.far = (u.where() - eye).Magnitude
					if u.far < NEAR * (if u.rig then FAR else 1) then
						table.insert(order, u)
					else
						drop(u)
					end
				end
			end
			table.sort(order, function(a, b)
				return a.far < b.far
			end)
			for i = #order, most() + 1, -1 do
				drop(order[i])
				order[i] = nil
			end
		end
		table.clear(parts)
		table.clear(cfs)
		local built = false
		for i, u in order do
			if u.gone or not u.id then
				continue
			end
			if not built and (not u.rig or (u.lite and not State.touch and u.far < CLOSE - 10)) then
				built = true
				local act = u.rig and u.rig.special
				drop(u)
				build(u)
				u.rig.special = act
			end
			if u.rig then
				u.due += dt
				local every = if u.far < 70 or u.riding then 1 elseif u.far < 140 then 2 else 4
				if (frame + i) % every == 0 then
					u.act -= u.due
					if u.act <= 0 then
						u.act = 7 + math.random() * 8
						u.rig:act()
					end
					local cf, hop = u.at(u.due)
					if not u.rig then -- its walk is over
						u.due = 0
						continue
					end
					table.insert(parts, u.anchor)
					table.insert(cfs, cf)
					local list = u.rig:pose(cf, workspace:GetServerTimeNow() % 10000, u.due, hop)
					u.due = 0
					for k, p in u.rig.parts do
						table.insert(parts, p)
						table.insert(cfs, list[k])
					end
				end
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

-- a wild one has become a friend: it jumps for joy and pops out of sight until a new one comes
function V.leave(u)
	if not u.rig then
		u.gone = true
		return
	end
	local uid = u.uid
	if u.prompt then
		u.prompt.Enabled = false
	end
	u.rig:act()
	local at = u.anchor
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.LightEmission, e.Rate = "rbxasset://textures/particles/sparkles_main.dds", 0.6, 0
	e.Color, e.Size = ColorSequence.new(CreatureConfig.COLOR[CreatureConfig[u.id].Rarity]), NumberSequence.new(1.2, 0)
	e.Speed, e.SpreadAngle, e.Lifetime = NumberRange.new(9, 16), Vector2.new(180, 180), NumberRange.new(0.6, 1.1)
	e.Parent = at
	e:Emit(24)
	task.delay(1.1, function()
		if u.uid == uid then
			u.gone = true
			drop(u)
		end
	end)
end

return V
