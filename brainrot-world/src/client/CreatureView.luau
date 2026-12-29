--!nonstrict
-- Draws every creature in the world: wild ones, the ones in the parks and the statues. Only the
-- nearest are built, one a frame at most, and far ones are animated less often.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local W = require(ReplicatedStorage.Config.WorldConfig)
local CreatureConfig = require(ReplicatedStorage.Config.CreatureConfig)
local EconomyConfig = require(ReplicatedStorage.Config.EconomyConfig)
local Rig = require(ReplicatedStorage.Shared.Rig)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local V: any = {}
local MOST = if State.touch then 14 else 26
local NEAR, FAR = if State.touch then 170 else 240, 1.15
local units = {} -- [part] = unit
V.units = units
V.onPrompt = nil -- function(unit) when somebody made friends with a wild one

local folder = Instance.new("Folder")
folder.Name = "Creatures"
folder.Parent = workspace

local function tag(u, height: number, title: string, sub: string, color: Color3)
	local g = Instance.new("BillboardGui")
	g.Name = "Name"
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
	u.rig = Rig.new(u.id, u.model, u.scale)
	u.rig.phase = u.phase
	u.anchor = Instance.new("Part")
	u.anchor.Name, u.anchor.Size, u.anchor.Transparency = "Anchor", Vector3.one, 1
	u.anchor.Anchored, u.anchor.CanCollide, u.anchor.CanQuery, u.anchor.CanTouch, u.anchor.CastShadow = true, false, false, false, false
	u.anchor.CFrame = u.at()
	u.anchor.Parent = u.model
	tag(u, u.rig.height, info.Name, if u.kind == "Wild" then string.upper(info.Rarity) else info.Rarity .. "  +" .. info.Coins .. "/s", CreatureConfig.COLOR[info.Rarity])
	if u.kind == "Wild" then
		local q = Instance.new("ProximityPrompt")
		q.Name, q.ObjectText, q.ActionText = "Friend", info.Name, "Make friends"
		q.HoldDuration, q.MaxActivationDistance, q.RequiresLineOfSight = EconomyConfig.HOLD[info.Rarity], 15, false
		q.Triggered:Connect(function()
			if V.onPrompt then
				V.onPrompt(u)
			end
		end)
		q.Parent = u.anchor
		u.prompt = q
	end
	u.model.Parent = folder
end

local function track(kind: string, part)
	local u = { kind = kind, part = part, phase = math.random() * 10, scale = if kind == "Statue" then 1.7 else 1.15, due = 0, act = 3 + math.random() * 8 }
	units[part] = u
	local function read()
		local id = part:GetAttribute("Creature")
		drop(u)
		u.id, u.gone, u.seed, u.uid = id, false, part:GetAttribute("Seed") or 0, part:GetAttribute("Uid")
	end
	if kind == "Wild" then
		u.at = function()
			local cf, hop = W.wander(part.Position, u.seed, workspace:GetServerTimeNow())
			return cf, hop
		end
		part:GetAttributeChangedSignal("Uid"):Connect(read)
	else
		-- statues look at the spawn, creatures in a park at its gate
		local cf = if kind == "Statue" then CFrame.lookAt(part.Position, Vector3.new(W.SPAWN.X, part.Position.Y, W.SPAWN.Z)) else part.CFrame
		u.at = function()
			return cf
		end
		part:GetAttributeChangedSignal("Creature"):Connect(read)
	end
	read()
end

function V.start()
	for _, kind in { "Wild", "Spot", "Statue" } do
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
					u.far = (u.part.Position - eye).Magnitude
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
			for i = MOST + 1, #order do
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
			if not u.rig and not built then
				built = true
				build(u)
			end
			if u.rig then
				u.due += dt
				local every = if u.far < 70 then 1 elseif u.far < 140 then 2 else 4
				if (frame + i) % every == 0 then
					u.act -= u.due
					if u.act <= 0 then
						u.act = 7 + math.random() * 8
						u.rig:act()
					end
					local cf, hop = u.at()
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
