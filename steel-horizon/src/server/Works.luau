--!nonstrict
-- The hammer: soldiers build cover and forts, mend vehicles and walls, and knock heads.
-- Built pieces are ordinary structures in the Map folder, so shells, ramming and debris work
-- on them exactly as on every other building.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Build = require(Shared.Defs.Build)
local Kits = require(Shared.Defs.Kits)
local WDefs = require(Shared.Defs.Weapons) :: any
local Net = require(Shared.Net)
local Builder = require(script.Parent.MapBuilder)
local Destruction = require(script.Parent.Destruction)
local Damage = require(script.Parent.Damage)
local Vehicles = require(script.Parent.VehicleService)
local Weapons = require(script.Parent.WeaponService)
local Match = require(script.Parent.MatchService)
local Profile = require(script.Parent.Profile)
local Turrets = require(script.Parent.Turrets)
local K = {}
local built = {} -- list of {piece, b, cf, side, owner, name, crate time}
K.built = built
local cool = {}

local function toast(player, s: string)
	Net.Event:FireClient(player, "Toast", s)
end

local function ready(player, gap: number): boolean
	local now = os.clock()
	if now < (cool[player] or 0) then
		return false
	end
	cool[player] = now + gap
	return true
end

local function most(player): number
	local kit = Kits[player:GetAttribute("Kit") or ""] or Kits[Kits.DEFAULT]
	return kit.supplies
end

function K.reset()
	table.clear(built)
	Turrets.reset()
end

local function whole(e): boolean
	return e.b.model.Parent ~= nil and next(e.b.floors[1].parts) ~= nil
end

-- the box a piece fills, slightly smaller than drawn so neighbours may touch
local boxes = OverlapParams.new()
boxes.FilterType = Enum.RaycastFilterType.Include
local function inside(cf: CFrame, size: Vector3, at: Vector3, slack: number): boolean
	local l = cf:PointToObjectSpace(at)
	return math.abs(l.X) < size.X / 2 + slack and math.abs(l.Z) < size.Z / 2 + slack and l.Y > -3 and l.Y < size.Y + 3
end

function K.build(player, id, origin, dir, turns)
	local p = type(id) == "string" and Build[id]
	local s, char = Weapons.soldier(player, origin, dir)
	if type(p) ~= "table" or not p.make or not s or type(turns) ~= "number" or turns ~= turns or math.abs(turns) > 1e4 or not ready(player, 0.18) then
		return
	end
	local side = player:GetAttribute("Side")
	local supplies = player:GetAttribute("Supplies") or 0
	if supplies < p.cost then
		toast(player, "Not enough building supplies. They fill up again by themselves.")
		return
	end
	local cf, why = Build.aim(p, origin, dir.Unit, math.floor(turns) % 8, { char })
	if not cf then
		toast(player, why)
		return
	end
	local pos = cf.Position
	local own, all = 0, 0
	for _, e in built do
		if e.side == side then
			all += 1
			own += if e.owner == player then 1 else 0
		end
		if e.piece == p and (e.cf.Position - pos).Magnitude < 1.5 and math.abs(e.cf.LookVector:Dot(cf.LookVector)) > 0.9 then
			return -- already there
		end
	end
	if own >= Build.MAX_OWN then
		toast(player, "You have " .. own .. " pieces standing, that is the most. Take one away with [X].")
		return
	elseif all >= Build.MAX_SIDE then
		toast(player, "Your team has built enough for now.")
		return
	end
	if p.turret then
		local mine, theirs = Turrets.count(player, side)
		if mine >= Build.MAX_GUNS then
			toast(player, "You have " .. mine .. " turrets standing, that is the most.")
			return
		elseif theirs >= Build.MAX_GUNS_SIDE then
			toast(player, "Your team has enough turrets.")
			return
		end
	end
	for _, list in Builder.layout.spawns do
		for class, spots in list do
			for _, at in spots do
				if (at.Position - pos).Magnitude < (if class == "infantry" or class == "deck" then 14 else 48) then
					toast(player, "Not so close to the spawn points.")
					return
				end
			end
		end
	end
	for _, z in Match.stands() do
		if (z - pos).Magnitude < 16 then
			toast(player, "Keep the flag free.")
			return
		end
	end
	for _, rec in Vehicles.list do
		if inside(cf, p.size, rec.root.Position, math.max(rec.root.Size.X, rec.root.Size.Z) * 0.5) then
			toast(player, "A vehicle is in the way.")
			return
		end
	end
	if p.id ~= "Floor" and p.id ~= "Mine" and p.id ~= "Wire" then
		local people = {}
		for _, q in Players:GetPlayers() do
			table.insert(people, q.Character)
		end
		for c in Weapons.soldiers do
			table.insert(people, c)
		end
		for _, c in people do
			local root = c.PrimaryPart
			if root and inside(cf, p.size, root.Position - Vector3.new(0, 3, 0), if p.id == "Bunker" or p.id == "Tower" then -1 else 0.6) then
				toast(player, "Somebody is standing there.")
				return
			end
		end
	end
	local map = workspace:FindFirstChild("Map")
	if not map then
		return
	end
	player:SetAttribute("Supplies", supplies - p.cost)
	local b = Builder.structure({ shape = Build.shape(p.id), cf = cf }, map)
	b.built = true -- breaks piece by piece, not block by block
	b.model:SetAttribute("Built", p.id)
	b.model:SetAttribute("Base", pos.Y)
	b.model:SetAttribute("Side", side)
	b.model:SetAttribute("Owner", player.UserId)
	Weapons.shield(player)
	table.insert(built, { piece = p, b = b, cf = cf, side = side, owner = player, at = os.clock(), full = {} })
	if p.turret then
		Turrets.add(built[#built])
	end
	if not Match.mode.free then
		Profile.stat(player, "built")
	end
	for part in b.floors[1].parts do
		built[#built].full[part] = Builder.parts[part].hp
	end
	Net.Event:FireAllClients("Built", pos + Vector3.new(0, 2, 0), p.id, b.model)
end

local function drop(e)
	for part in table.clone(e.b.floors[1].parts) do
		Builder.parts[part] = nil
	end
	e.b.model:Destroy()
end

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
ray.IgnoreWater = true
local function touch(player, origin, dir)
	local s, char = Weapons.soldier(player, origin, dir)
	if not s then
		return nil
	end
	ray.FilterDescendantsInstances = { char }
	return workspace:Raycast(origin, dir.Unit * 13, ray), char
end

-- takes down your own piece and gives most of the supplies back
function K.unbuild(player, origin, dir)
	local hit = touch(player, origin, dir)
	local m = hit and Build.of(hit.Instance)
	if not m or not ready(player, 0.18) then
		return
	end
	for i, e in built do
		if e.b.model == m then
			if e.owner ~= player then
				toast(player, "Only the builder can take this away.")
				return
			end
			table.remove(built, i)
			drop(e)
			player:SetAttribute("Supplies", math.min(most(player), (player:GetAttribute("Supplies") or 0) + math.floor(e.piece.cost * 0.75)))
			Net.Event:FireAllClients("Built", hit.Position, "")
			return
		end
	end
end

-- a blow: mends friendly machines and walls, hurts everything else
function K.hammer(player, origin, dir)
	local hit = touch(player, origin, dir)
	if not hit or not ready(player, 60 / WDefs.Hammer.rpm * 0.85) then
		return
	end
	local side = player:GetAttribute("Side")
	local rec = Vehicles.fromPart(hit.Instance)
	if rec then
		if rec.dead or rec.down then
			return
		elseif rec.team == side then
			local d = rec.d
			rec.hp = math.min(d.hp, rec.hp + d.hp * 0.025)
			rec.model:SetAttribute("Health", math.floor(rec.hp))
			local now = os.clock()
			if now - (rec.mended or 0) > 1 then
				rec.mended = now
				Damage.heal(rec, false)
			end
		else
			Vehicles.damage(rec, 14, { pos = hit.Position, dir = dir.Unit, pen = 5, killer = { player = player, team = side }, weapon = "Hammer" })
		end
		Net.Event:FireAllClients("Clang", hit.Position, true)
		return
	end
	Weapons.shield(player)
	local char = hit.Instance:FindFirstAncestorOfClass("Model")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		local victim = Weapons.soldiers[char] or Players:GetPlayerFromCharacter(char)
		local team = if (victim ~= nil and typeof(victim) ~= "Instance") then victim.team else victim and victim:GetAttribute("Side")
		if team ~= side and not (typeof(victim) == "Instance" and Weapons.shielded(victim)) then
			Weapons.blame(hum, "Hammer", { player = player, team = side })
			hum:TakeDamage(WDefs.Hammer.dmg)
			Net.Event:FireClient(player, "Hit", WDefs.Hammer.dmg, "flesh", hum.Health <= 0)
			Net.Event:FireAllClients("Clang", hit.Position, false)
		end
		return
	end
	local thing = Weapons.byPart[hit.Instance]
	if thing then
		if thing.team == side and thing.mend then
			thing:mend(45)
		else
			Weapons.strike(hit.Instance, WDefs.Hammer.dmg * 2, { player = player, team = side }, hit.Position, nil)
		end
		Net.Event:FireAllClients("Clang", hit.Position, true)
		return
	end
	local m = Build.of(hit.Instance)
	if m and m:GetAttribute("Side") == side then
		for _, e in built do
			if e.b.model == m then
				if e.turret then
					Turrets.refill(e)
				end
				for part in e.b.floors[1].parts do
					local info = Builder.parts[part]
					info.hp = math.min(e.full[part] or info.hp, info.hp + (e.full[part] or 0) * 0.25)
				end
			end
		end
	else
		Destruction.hit(hit.Instance, 45, dir.Unit * 10, hit.Position)
	end
	Net.Event:FireAllClients("Clang", hit.Position, false)
end

-- pieces that lost what they stood on come down as well
local function near(a, b): boolean
	local d = b.cf.Position - a.cf.Position
	local reach = (math.max(a.piece.size.X, a.piece.size.Z) + math.max(b.piece.size.X, b.piece.size.Z)) / 2 + 1.5
	return math.abs(d.Y) < math.max(a.piece.size.Y, b.piece.size.Y) + 1.5 and Vector3.new(d.X, 0, d.Z).Magnitude < reach
end
local function settle()
	local firm, open = {}, {}
	for _, e in built do
		local p = e.cf.Position
		if e.solid or p.Y < Builder.world:height(p.X, p.Z) + 4 then
			firm[e] = true
			table.insert(open, e)
		end
	end
	while #open > 0 do
		local e = table.remove(open)
		for _, o in built do
			if not firm[o] and near(e, o) then
				firm[o] = true
				table.insert(open, o)
			end
		end
	end
	for i = #built, 1, -1 do
		local e = built[i]
		if not firm[e] then
			table.remove(built, i)
			Destruction.collapse(e.b, 1)
		end
	end
end

-- once a second: supplies grow, crates hand out, broken pieces are forgotten
function K.second(dt: number)
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Alive") then
			local max = most(p)
			local have = p:GetAttribute("Supplies") or max
			if have < max then
				p:SetAttribute("Supplies", math.min(max, have + math.floor((if max > 150 then 6 else 3) * dt + 0.5)))
			end
		end
	end
	local lost = false
	for i = #built, 1, -1 do
		local e = built[i]
		if e.broken and e.b.model.Parent then
			table.remove(built, i)
			Destruction.collapse(e.b, 1)
			lost = true
		elseif not whole(e) then
			table.remove(built, i)
			e.b.model:Destroy()
			lost = true
		elseif e.piece.id == "Crate" then
			e.turn = ((e.turn or 0) + 1) % 4
			for _, p in Players:GetPlayers() do
				local root = p.Character and p.Character.PrimaryPart
				local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if root and hum and hum.Health > 0 and p:GetAttribute("Side") == e.side and not Vehicles.byPlayer[p] and (root.Position - e.cf.Position).Magnitude < 16 then
					hum.Health = math.min(hum.MaxHealth, hum.Health + 8)
					if e.turn == 0 then
						Weapons.resupply(p)
					end
				end
			end
		end
	end
	if lost then
		settle()
	end
end

-- mines and wire, ten times a second
function K.tick(dt: number)
	Turrets.tick(dt)
	for i = #built, 1, -1 do
		local e = built[i]
		if e.piece.id == "Mine" and os.clock() - e.at > 2 then
			for _, rec in Vehicles.list do
				if rec.team ~= e.side and not rec.dead and not rec.d.air and not rec.d.boat then
					local l = rec.root.CFrame:PointToObjectSpace(e.cf.Position)
					if math.abs(l.X) < rec.root.Size.X / 2 + 1 and math.abs(l.Z) < rec.root.Size.Z / 2 + 1 and math.abs(l.Y) < 9 then
						table.remove(built, i)
						drop(e)
						local owner = if e.owner.Parent then e.owner else nil
						Weapons.explode(e.cf.Position + Vector3.new(0, 1, 0), WDefs.Mine, { player = owner, team = e.side }, Vector3.yAxis, rec)
						Vehicles.damage(rec, WDefs.Mine.dmg, { pos = e.cf.Position, dir = Vector3.yAxis, pen = WDefs.Mine.pen, killer = { player = owner, team = e.side }, weapon = WDefs.Mine.name })
						break
					end
				end
			end
		end
	end
end

Players.PlayerRemoving:Connect(function(p)
	cool[p] = nil
end)

return K
