--!nonstrict
-- The catwalk, eggs, fishing and trophies. The numbers and chances are in FindConfig. The clients
-- only ever say what they want to do; what comes of it is decided and checked here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = ReplicatedStorage.Config
local CreatureConfig = require(Config.CreatureConfig)
local EconomyConfig = require(Config.EconomyConfig)
local FindConfig = require(Config.FindConfig)
local MutationConfig = require(Config.MutationConfig)
local W = require(Config.WorldConfig)
local Creatures = require(script.Parent.CreatureService)
local Data = require(script.Parent.PlayerDataService)
local Rewards = require(script.Parent.RewardService)
local Security = require(script.Parent.SecurityService)
local F = {}
local FULL = "Your bag is full. Fuse some or let some go."

local function clock(): number
	return workspace:GetServerTimeNow()
end
local function notify(player, ...)
	ReplicatedStorage.Remotes.Notify:FireClient(player, ...)
end
-- hands over a creature inside a transaction and returns what the client shows
local function give(d, id: string, skin: string?)
	local uid = Data.give(d, id, skin)
	local r = Creatures.gained(d, id, EconomyConfig.CATCH_XP[CreatureConfig[id].Rarity], skin)
	r.uid = uid
	return r
end

-- the catwalk --------------------------------------------------------------------------------------
local slots = {} -- [i] = {part, uid, id, born, taken = {[player] = true}}
F.slots = slots
local serial, turn = 0, 0
local pool = {} -- [rarity] = {own = {ids}, all = {ids}}
for _, c in CreatureConfig.LIST do
	if c.Kind == "Wild" or c.Kind == "Catwalk" then
		local p = pool[c.Rarity] or { own = {}, all = {} }
		pool[c.Rarity] = p
		table.insert(if c.Kind == "Wild" then p.all else p.own, c.Id)
	end
end
local function choose(): string
	local p = pool[FindConfig.pick(FindConfig.RARITY)]
	local list = if #p.own > 0 and (#p.all == 0 or math.random() < FindConfig.OWN) then p.own else p.all
	return list[math.random(#list)]
end
function F.send(id: string?, skin: string?) -- the next one steps out
	turn = turn % FindConfig.SLOTS + 1
	local s = slots[turn]
	serial += 1
	s.uid, s.id, s.born, s.taken = serial, id or choose(), clock(), {}
	s.skin = skin or (if id then nil else MutationConfig.pick(MutationConfig.CHANCE))
	local mine = serial
	s.part:SetAttribute("Creature", s.id)
	s.part:SetAttribute("Skin", s.skin)
	s.part:SetAttribute("Born", s.born)
	s.part:SetAttribute("Uid", s.uid) -- last: clients rebuild when this changes
	if CreatureConfig[s.id].Rarity == "Legendary" then
		ReplicatedStorage.Remotes.Notify:FireAllClients("Catwalk", s.id, s.skin)
	end
	task.delay(W.CATWALK_T, function()
		if s.uid == mine then
			s.uid, s.id = nil, nil
			s.part:SetAttribute("Creature", nil)
			s.part:SetAttribute("Uid", nil)
		end
	end)
	return s
end
local function buy(player, uid: number)
	local s
	for _, q in slots do
		if q.uid == uid then
			s = q
		end
	end
	if not s or s.taken[player] then
		return false, "Too late, it has left the catwalk."
	elseif Security.distance(player, W.catwalk(clock() - s.born).Position) > FindConfig.REACH then
		return false, "Get a little closer."
	end
	local ok, res = Data.transact(player, nil, function(d)
		if Data.count(d.creatures) >= EconomyConfig.BAG then
			return false, FULL
		end
		local price = FindConfig.price(s.id)
		if d.coins < price then
			return false, string.format("You need %d more Meme Coins.", price - d.coins)
		end
		d.coins -= price
		d.stats.bought += 1
		Rewards.bump(d, "buy")
		return true, give(d, s.id, s.skin)
	end)
	if ok then
		s.taken[player] = true
		Data.saveSoon(player)
	end
	return ok, res
end

-- eggs -------------------------------------------------------------------------------------------------
local function nest(player, i: number)
	local n = W.NESTS[i]
	if not n then
		return false, "Bad request."
	elseif Security.distance(player, n.at) > FindConfig.NEST_REACH then
		return false, "Get a little closer."
	end
	return Data.transact(player, nil, function(d)
		local now = math.floor(clock())
		local back = d.nests[tostring(i)] or 0
		if back > now and back <= now + FindConfig.NEST_WAIT then
			return false, "This nest is still empty."
		elseif not Data.egg(d, n.world) then
			return false, "You can carry " .. FindConfig.EGGS_MAX .. " eggs. Hatch one first."
		end
		d.nests[tostring(i)] = now + FindConfig.NEST_WAIT
		return true, { kind = n.world }
	end)
end
local function hatch(player, i: number)
	local ok, res = Data.transact(player, nil, function(d)
		local e = d.eggs[i]
		if not e then
			return false, "There is no egg."
		elseif e.m < FindConfig.EGG[e.k].Need then
			return false, "Not yet. Keep walking!"
		elseif Data.count(d.creatures) >= EconomyConfig.BAG then
			return false, FULL
		end
		table.remove(d.eggs, i)
		d.stats.hatched += 1
		Rewards.bump(d, "hatch")
		local r = give(d, FindConfig.pick(FindConfig.EGG[e.k].Odds), MutationConfig.pick(MutationConfig.CHANCE))
		r.egg = e.k
		return true, r
	end)
	if ok then
		Data.saveSoon(player)
	end
	return ok, res
end
-- how far everybody really moves, seen from here. Jumps across the map do not count
local last = {} -- [player] = position
local TOP = EconomyConfig.RIDE.Mythic * 1.3
local function walk(dt: number)
	for _, player in Players:GetPlayers() do
		local char = player.Character
		local root = char and char.PrimaryPart
		if root then
			local at = root.Position * Vector3.new(1, 0, 1)
			local far = if last[player] then (at - last[player]).Magnitude else 0
			last[player] = at
			if far > 0.5 and far <= TOP * dt then
				Data.walked(player, far / FindConfig.METRE)
			end
		else
			last[player] = nil
		end
	end
end

-- fishing ------------------------------------------------------------------------------------------------
local lines = {} -- [player] = {world, bite}
local function cast(player, id: string)
	local w = W.WORLDS[id]
	if not w then
		return false, "There is no lake."
	elseif Security.distance(player, w.PIER_AT) > FindConfig.PIER_REACH then
		return false, "Stand at the end of the pier."
	end
	local now = clock()
	local l = lines[player]
	if l and now < l.bite + FindConfig.WINDOW then
		return false, "Your line is already in the water."
	end
	local wait_ = FindConfig.BITE_MIN + math.random() * (FindConfig.BITE_MAX - FindConfig.BITE_MIN)
	l = { world = id, bite = now + wait_ }
	lines[player] = l
	task.delay(wait_, function()
		if lines[player] == l then
			notify(player, "Bite")
		end
	end)
	return true
end
local LATE = 0.6 -- for the way there and back
local function reel(player)
	local l = lines[player]
	lines[player] = nil
	if not l then
		return false, "Your line is not in the water."
	end
	local late = clock() - l.bite
	if late < 0 then
		return false, "Too early! It swam away."
	elseif late > FindConfig.WINDOW + LATE then
		return false, "Too late! It got away."
	elseif Security.distance(player, W.WORLDS[l.world].PIER_AT) > FindConfig.PIER_REACH + 6 then
		return false, "Stay on the pier."
	end
	return Data.transact(player, nil, function(d)
		d.stats.fished += 1
		Rewards.bump(d, "fish")
		if (d.dry + 1 >= FindConfig.SURE or math.random() < FindConfig.CHANCE) and Data.count(d.creatures) < EconomyConfig.BAG then
			d.dry = 0
			return true, give(d, FindConfig.pick(FindConfig.PONDS[l.world]), MutationConfig.pick(MutationConfig.CHANCE))
		end
		d.dry = math.min(d.dry + 1, FindConfig.SURE)
		local x, loot = math.random() * 100, FindConfig.LOOT[1]
		for _, q in FindConfig.LOOT do
			loot = q
			x -= q.Weight
			if x <= 0 then
				break
			end
		end
		local pay = Rewards.pay(d, { Coins = loot.Coins, Goo = loot.Goo, Spark = loot.Spark, Stardust = loot.Stardust, XP = 4 })
		pay.loot = loot.Name
		return true, pay
	end)
end

-- trophies -------------------------------------------------------------------------------------------------
local function trophy(player, id: string)
	local t = FindConfig.TROPHY[id]
	if not t then
		return false, "Bad request."
	end
	local ok, res = Data.transact(player, nil, function(d)
		if d.trophies[id] then
			return false, "You already have this one."
		elseif FindConfig.progress(t, d.stats, d.seen) < t.Need then
			return false, t.Text .. " first."
		elseif Data.count(d.creatures) >= EconomyConfig.BAG then
			return false, FULL
		end
		d.trophies[id] = true
		return true, give(d, id)
	end)
	if ok then
		Data.saveSoon(player)
	end
	return ok, res
end

function F.start()
	local folder = Instance.new("Folder")
	folder.Name = "Walkers"
	folder.Parent = workspace
	for i = 1, FindConfig.SLOTS do
		local p = Instance.new("Part")
		p.Name, p.Size, p.Transparency = "Walker" .. i, Vector3.one, 1
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.CFrame = CFrame.new(W.CATWALK)
		p:AddTag("Walker")
		p.Parent = folder
		slots[i] = { part = p, taken = {} }
	end
	task.spawn(function()
		while true do
			F.send()
			task.wait(FindConfig.GAP)
		end
	end)
	task.spawn(function()
		while true do
			walk(task.wait(1))
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		last[player], lines[player] = nil, nil
		for _, s in slots do
			s.taken[player] = nil
		end
	end)
	Security.on("Buy", { "int" }, buy, 2, 4)
	Security.on("Nest", { "int" }, nest, 1, 3)
	Security.on("Hatch", { "int" }, hatch, 1, 3)
	Security.on("Cast", { "id" }, cast, 0.6, 3)
	Security.on("Reel", {}, reel, 1, 3)
	Security.on("Trophy", { "id" }, trophy, 1, 3)
end

return F
